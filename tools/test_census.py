#!/usr/bin/env python3
"""Producer test for the AssetRegistry census coverage check."""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CHECK = ROOT / "tools" / "check_census.py"


def main() -> int:
    failures: list[str] = []
    if not CHECK.is_file():
        print("FAIL: missing tools/check_census.py")
        return 1
    proc = subprocess.run(
        [sys.executable, str(CHECK)],
        cwd=str(ROOT),
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        failures.append(f"check_census exited {proc.returncode}")
        print(proc.stdout)
        print(proc.stderr)
    # sanity: floor constants present
    src = CHECK.read_text(encoding="utf-8")
    for token in ("FLOOR_DUMPS = 12451", "CEIL_MISSING_NON_TEST = 47",
                  "CEIL_UNPARSED_CLASSES = 93"):
        if token not in src:
            failures.append(f"missing constant {token}")
    if failures:
        for f in failures:
            print("FAIL:", f)
        return 1
    print("CENSUS_CHECK_TEST PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
PY
