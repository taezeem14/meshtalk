#!/usr/bin/env python3
"""Verify that android.permission.INTERNET is absent from MeshTalk manifests.

MeshTalk enforces a hard security invariant: release builds MUST NOT declare
or transitively merge ``android.permission.INTERNET``.

Usage:
    python3 tools/check_no_internet_permission.py
    python3 tools/check_no_internet_permission.py path/to/merged/AndroidManifest.xml
    python3 tools/check_no_internet_permission.py --skip-merged
"""

from __future__ import annotations

import argparse
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ANDROID_NS = "http://schemas.android.com/apk/res/android"
TOOLS_NS = "http://schemas.android.com/tools"
FORBIDDEN_PERMISSION = "android.permission.INTERNET"

DEFAULT_SOURCE_MANIFEST = Path("android/app/src/main/AndroidManifest.xml")
MERGED_MANIFEST_GLOBS = (
    "build/app/intermediates/merged_manifest/release/**/AndroidManifest.xml",
    "build/app/intermediates/merged_manifests/release/**/AndroidManifest.xml",
    "android/app/build/intermediates/merged_manifest/release/**/AndroidManifest.xml",
    "android/app/build/intermediates/merged_manifests/release/**/AndroidManifest.xml",
)

XML_COMMENT_RE = re.compile(r"<!--.*?-->", re.DOTALL)


def strip_xml_comments(content: str) -> str:
    """Remove XML comments while preserving line count for diagnostics."""

    def _replace(match: re.Match[str]) -> str:
        return "\n" * match.group(0).count("\n")

    return XML_COMMENT_RE.sub(_replace, content)


def discover_merged_manifests(repo_root: Path) -> list[Path]:
    """Auto-discover Gradle merged release AndroidManifest.xml files."""
    found: dict[Path, Path] = {}
    for pattern in MERGED_MANIFEST_GLOBS:
        for candidate in sorted(repo_root.glob(pattern)):
            if candidate.is_file():
                found[candidate.resolve()] = candidate
    return list(found.values())


def check_manifest(path: Path, *, allow_tools_remove: bool) -> list[str]:
    """Return a list of violation descriptions for a single manifest file."""
    violations: list[str] = []
    if not path.is_file():
        return [f"Manifest file not found: {path}"]

    raw_text = path.read_text(encoding="utf-8", errors="replace")
    stripped_text = strip_xml_comments(raw_text)

    # 1. Structured XML inspection.
    try:
        root = ET.fromstring(raw_text)
    except ET.ParseError as exc:
        return [f"{path}: failed to parse XML ({exc})"]

    removed_elements = 0
    for elem in root.iter():
        tag_local = elem.tag.rsplit("}", 1)[-1]
        android_name = elem.attrib.get(f"{{{ANDROID_NS}}}name") or elem.attrib.get(
            "name"
        )
        tools_node = elem.attrib.get(f"{{{TOOLS_NS}}}node")

        if android_name == FORBIDDEN_PERMISSION:
            if allow_tools_remove and tools_node == "remove":
                removed_elements += 1
                continue
            violations.append(
                f"{path}: forbidden <{tag_local} android:name=\"{FORBIDDEN_PERMISSION}\"> found"
            )
            continue

        for attr_key, attr_val in elem.attrib.items():
            if FORBIDDEN_PERMISSION in attr_val:
                if allow_tools_remove and tools_node == "remove":
                    removed_elements += 1
                    continue
                violations.append(
                    f"{path}: forbidden reference to {FORBIDDEN_PERMISSION} in "
                    f"<{tag_local} {attr_key}=\"{attr_val}\">"
                )

    # 2. Comment-stripped raw text check (belt-and-suspenders guard against
    #    unusual XML constructs, CDATA, or non-standard attributes).
    text_hits: list[int] = []
    for line_no, line in enumerate(stripped_text.splitlines(), start=1):
        if FORBIDDEN_PERMISSION in line:
            text_hits.append(line_no)

    if not allow_tools_remove and text_hits:
        line_list = ", ".join(str(n) for n in text_hits)
        if not violations:
            violations.append(
                f"{path}: {FORBIDDEN_PERMISSION} found outside XML comments on line(s): {line_list}"
            )
    elif allow_tools_remove and len(text_hits) > removed_elements and not violations:
        line_list = ", ".join(str(n) for n in text_hits)
        violations.append(
            f"{path}: unexpected {FORBIDDEN_PERMISSION} occurrence(s) on line(s): {line_list}"
        )

    return violations


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Verify android.permission.INTERNET is absent from source and "
            "merged release AndroidManifest.xml files."
        )
    )
    parser.add_argument(
        "manifests",
        nargs="*",
        type=Path,
        help="Optional explicit path(s) to merged release AndroidManifest.xml.",
    )
    parser.add_argument(
        "--source-manifest",
        type=Path,
        default=DEFAULT_SOURCE_MANIFEST,
        help=f"Path to source manifest (default: {DEFAULT_SOURCE_MANIFEST}).",
    )
    parser.add_argument(
        "--skip-merged",
        action="store_true",
        help="Only check the source manifest (skip auto-discovery of merged release manifests).",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(sys.argv[1:] if argv is None else argv)
    repo_root = Path.cwd()

    all_violations: list[str] = []
    checked_files: list[tuple[str, Path, bool]] = []

    # Check source manifest (allows tools:node="remove" if ever needed to strip
    # a transitive permission, while forbidding any declaration).
    source_path = args.source_manifest
    source_violations = check_manifest(source_path, allow_tools_remove=True)
    checked_files.append(("source", source_path, len(source_violations) == 0))
    all_violations.extend(source_violations)

    # Check merged release manifest(s) — zero tolerance for INTERNET anywhere.
    merged_paths: list[Path] = []
    if args.manifests:
        merged_paths = list(args.manifests)
    elif not args.skip_merged:
        merged_paths = discover_merged_manifests(repo_root)
        if not merged_paths:
            all_violations.append(
                "No merged release AndroidManifest.xml found under "
                "build/app/intermediates/merged_manifest/release/ or "
                "android/app/build/intermediates/merged_manifest/release/. "
                "Run ':app:processReleaseMainManifest' or 'flutter build apk --release' first, "
                "or pass an explicit manifest path."
            )

    for merged_path in merged_paths:
        merged_violations = check_manifest(merged_path, allow_tools_remove=False)
        checked_files.append(("merged-release", merged_path, len(merged_violations) == 0))
        all_violations.extend(merged_violations)

    print("=== MeshTalk No-INTERNET Permission Check ===")
    for kind, path, passed in checked_files:
        status = "PASS" if passed else "FAIL"
        print(f"  [{status}] ({kind}) {path}")

    if all_violations:
        print("\nFAIL: android.permission.INTERNET invariant violated:", file=sys.stderr)
        for violation in all_violations:
            print(f"  - {violation}", file=sys.stderr)
        return 1

    print("\nPASS: Zero android.permission.INTERNET declarations found.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
