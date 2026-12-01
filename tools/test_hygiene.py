#!/usr/bin/env python3
"""Producer hygiene gate: no machine-local absolute paths in tracked producers.

GAMMA-SEC-05 (P3): committed evidence still carries /home/... paths in
docs/reports/logs/ (990 matches / 330 files at audit HEAD 694bcc2), but
producers must not emit new ones. This gate scans only the producer/script
tree (build/qa/** + tools/**, tracked *.sh/*.py/*.gd) for posix/windows home
and removable-mount absolutes, with the same placeholder allowlist as the
Gamma audit scanner (/home/user, <repo-root>, etc. are not machine paths).
Historical logs under docs/reports/logs/ are explicitly out of scope: they
are evidence, not producers, and scrubbing 330 files is not this wave.

Run: python3 tools/test_hygiene.py (also picked up by `make test-producers`).
"""
from __future__ import annotations
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PATH_RULES = [
    ("posix_home", re.compile(r"/(?:home|Users|var/home|root)/([A-Za-z0-9._-]+)/[^\s\"'`<>]*")),
    ("windows_home", re.compile(r"[A-Za-z]:\\Users\\([A-Za-z0-9._-]+)\\[^\s\"'`<>]*")),
    ("removable_mount", re.compile(r"/(?:mnt|media)/[A-Za-z0-9._-]+/[^\s\"'`<>]*")),
]
PLACEHOLDER_USERS = {"...", "user", "username", "your_user", "$user", "example"}

def main() -> int:
    try:
        out = subprocess.run(
            ["git", "-C", str(ROOT), "ls-files", "*.sh", "*.py", "*.gd"],
            capture_output=True, text=True, check=True,
        ).stdout
    except Exception as exc:
        print(f"HYGIENE_PRODUCERS FAIL cannot list tracked files ({exc})")
        return 1
    files = [ROOT / n for n in out.splitlines() if n]
    prods = [p for p in files if str(p.relative_to(ROOT)).startswith(("build/qa/", "tools/"))]
    hits = []
    for path in prods:
        try:
            data = path.read_text(encoding="utf-8", errors="replace")
        except OSError as exc:
            print(f"HYGIENE_PRODUCERS FAIL {path.relative_to(ROOT)} unreadable ({exc})")
            return 1
        rel = str(path.relative_to(ROOT))
        for lineno, line in enumerate(data.splitlines(), 1):
            for rule, rx in PATH_RULES:
                for m in rx.finditer(line):
                    if rule in ("posix_home", "windows_home") and m.group(1).lower() in PLACEHOLDER_USERS:
                        continue
                    hits.append((rel, lineno, rule, m.group(0)[:120]))
    if hits:
        for rel, lineno, rule, val in hits[:20]:
            print(f"HYGIENE_PRODUCERS FAIL {rel}:{lineno} rule={rule} value={val!r}")
        print(f"HYGIENE_PRODUCERS FAIL hits={len(hits)} files={len(set(h[0] for h in hits))} scanned={len(prods)}")
        return 1
    print(f"HYGIENE_PRODUCERS PASS hits=0 files=0 scanned={len(prods)}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
