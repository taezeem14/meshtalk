#!/usr/bin/env python3
"""Generate a Markdown size report for Android APK and AAB build artifacts.

Checks per-ABI APKs against the 25 MB size budget (warns by default, or fails
with exit code 1 when ``--enforce`` is supplied).

Usage:
    python3 tools/apk_size_report.py dist/
    python3 tools/apk_size_report.py dist/ --budget-mb 25 --enforce
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

BYTES_PER_MB = 1024 * 1024
DEFAULT_BUDGET_MB = 25.0


def classify_artifact(path: Path) -> tuple[str, bool]:
    """Return (human_type, subject_to_per_abi_budget)."""
    lower_name = path.name.lower()
    if lower_name.endswith(".aab"):
        return ("Android App Bundle (AAB)", False)
    if "universal" in lower_name:
        return ("Universal APK", False)
    return ("Per-ABI APK", True)


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Report APK/AAB artifact sizes as Markdown and check per-ABI budget."
    )
    parser.add_argument(
        "directory",
        nargs="?",
        type=Path,
        default=Path("dist"),
        help="Directory containing .apk and/or .aab files (default: dist).",
    )
    parser.add_argument(
        "--budget-mb",
        type=float,
        default=DEFAULT_BUDGET_MB,
        help=f"Per-ABI APK size budget in MiB (default: {DEFAULT_BUDGET_MB}).",
    )
    parser.add_argument(
        "--enforce",
        action="store_true",
        help="Exit with code 1 if any per-ABI APK exceeds the size budget.",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(sys.argv[1:] if argv is None else argv)
    target_dir: Path = args.directory

    if not target_dir.is_dir():
        print(f"Error: artifact directory not found: {target_dir}", file=sys.stderr)
        return 1

    artifacts = sorted(
        p
        for p in target_dir.iterdir()
        if p.is_file() and p.suffix.lower() in {".apk", ".aab"}
    )

    if not artifacts:
        print(f"Error: no .apk or .aab files found in {target_dir}", file=sys.stderr)
        return 1

    over_budget: list[tuple[Path, float]] = []

    print("## Android Artifact Size Report")
    print("")
    print("| Artifact | Type | Size (MiB) | Budget | Status |")
    print("| --- | --- | ---: | ---: | --- |")

    for artifact in artifacts:
        size_mb = artifact.stat().st_size / BYTES_PER_MB
        kind, check_budget = classify_artifact(artifact)

        if check_budget:
            budget_col = f"<= {args.budget_mb:.1f} MiB"
            if size_mb > args.budget_mb:
                status = "OVER BUDGET"
                over_budget.append((artifact, size_mb))
            else:
                status = "PASS"
        else:
            budget_col = "Informational"
            status = "INFO"

        print(
            f"| `{artifact.name}` | {kind} | {size_mb:.2f} | {budget_col} | {status} |"
        )

    print("")

    if over_budget:
        for artifact, size_mb in over_budget:
            print(
                f"WARNING: {artifact.name} ({size_mb:.2f} MiB) exceeds "
                f"per-ABI budget of {args.budget_mb:.1f} MiB.",
                file=sys.stderr,
            )
        if args.enforce:
            return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
