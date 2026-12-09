#!/usr/bin/env python3
"""Scan repository files for forbidden committed secrets and keystore artifacts.

Checks:
1. Forbidden filenames/extensions (*.jks, *.keystore, key.properties, *.p12,
   *.pfx, .env, .env.* except example templates).
2. High-risk secret content patterns (private key headers, GitHub tokens,
   AWS access keys, Google API keys, Slack tokens).

Usage:
    python3 tools/check_secrets.py [root_dir]
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path

EXCLUDED_DIRS = {
    ".git",
    "build",
    ".dart_tool",
    ".gradle",
    "coverage",
    "dist",
    ".idea",
    "__pycache__",
}

FORBIDDEN_EXTENSIONS = {
    ".jks",
    ".keystore",
    ".p12",
    ".pfx",
}

FORBIDDEN_FILENAMES = {
    "key.properties",
    ".env",
}

ALLOWED_ENV_EXAMPLES = {
    ".env.example",
    ".env.sample",
    ".env.template",
}

# Patterns are constructed via concatenation so neither this script nor
# gitleaks matches its own source code as a leaked secret.
SECRET_PATTERNS: list[tuple[str, re.Pattern[str]]] = [
    (
        "Private key PEM header",
        re.compile(
            r"-----BEGIN "
            r"(?:RSA |EC |DSA |OPENSSH |PGP |ENCRYPTED )?"
            r"PRIVATE KEY-----"
        ),
    ),
    (
        "GitHub personal access token",
        re.compile(r"\b(?:gh" + r"[pousr]_[A-Za-z0-9]{36}|github_pat" + r"_[A-Za-z0-9_]{22,})\b"),
    ),
    (
        "AWS access key ID",
        re.compile(r"\b(?:AK" + r"IA|AS" + r"IA)[0-9A-Z]{16}\b"),
    ),
    (
        "Google API key",
        re.compile(r"\bAI" + r"za[0-9A-Za-z\-_]{35}\b"),
    ),
    (
        "Slack API token",
        re.compile(r"\bxox" + r"[baprs]-[0-9A-Za-z-]{10,}\b"),
    ),
]

MAX_SCAN_BYTES = 2 * 1024 * 1024  # Skip files > 2 MiB (binary assets/archives)


def is_forbidden_filename(path: Path) -> str | None:
    name = path.name
    lower_name = name.lower()
    suffix = path.suffix.lower()

    if suffix in FORBIDDEN_EXTENSIONS:
        return f"forbidden secret/keystore extension ({suffix})"
    if lower_name in FORBIDDEN_FILENAMES:
        return f"forbidden secret filename ({name})"
    if lower_name.startswith(".env.") and lower_name not in ALLOWED_ENV_EXAMPLES:
        return f"forbidden environment file ({name})"
    return None


def is_likely_binary(data: bytes) -> bool:
    return b"\x00" in data[:8192]


def scan_repository(root: Path) -> tuple[int, list[str]]:
    scanned_count = 0
    findings: list[str] = []

    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d not in EXCLUDED_DIRS)
        current_dir = Path(dirpath)

        for filename in sorted(filenames):
            file_path = current_dir / filename
            rel_path = file_path.relative_to(root).as_posix()
            scanned_count += 1

            # 1. Filename / extension check.
            forbidden_reason = is_forbidden_filename(file_path)
            if forbidden_reason is not None:
                findings.append(f"{rel_path}: {forbidden_reason}")
                continue

            # 2. Content pattern scan (skip large or binary files).
            try:
                stat = file_path.stat()
                if stat.st_size == 0 or stat.st_size > MAX_SCAN_BYTES:
                    continue
                raw = file_path.read_bytes()
            except OSError as exc:
                findings.append(f"{rel_path}: unable to read file ({exc})")
                continue

            if is_likely_binary(raw):
                continue

            text = raw.decode("utf-8", errors="replace")
            for line_no, line in enumerate(text.splitlines(), start=1):
                for rule_name, pattern in SECRET_PATTERNS:
                    if pattern.search(line):
                        findings.append(
                            f"{rel_path}:{line_no}: matched secret pattern [{rule_name}] (value redacted)"
                        )

    return scanned_count, findings


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Check repository for forbidden secret files and high-risk secret patterns."
    )
    parser.add_argument(
        "root",
        nargs="?",
        type=Path,
        default=Path("."),
        help="Repository root directory to scan (default: current directory).",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(sys.argv[1:] if argv is None else argv)
    root = args.root.resolve()

    scanned_count, findings = scan_repository(root)
    print(f"=== MeshTalk Secret Hygiene Check ({scanned_count} files scanned) ===")

    if findings:
        print(f"FAIL: {len(findings)} issue(s) detected:", file=sys.stderr)
        for finding in findings:
            print(f"  - {finding}", file=sys.stderr)
        return 1

    print("PASS: No forbidden secret files or secret patterns found.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
