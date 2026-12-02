#!/usr/bin/env python3
"""Red-first proof that tools/check_consumers.py enumerates ui/layouts/ targets.

Run with: ``python3 tools/test_check_consumers_umg.py``

Before the fix, ``collect_targets`` only scanned ``tables/``, top-level,
``gameplay/``, ``weather/`` and ``vfx/``, so a generated
``ui/layouts/<Widget>.json`` was invisible to the audit: an allowlist rule for
``ui/layouts/**`` matched nothing (STALE RULE) and an unresolved file was not
counted. This test fails on that tree and passes once ``ui/layouts/`` is
scanned (issue #246).

Shared harness (build/run_checker/check) is reused from test_check_consumers.py
to keep this file free of duplicated scaffolding.
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import test_check_consumers as tcc  # noqa: E402

CHECKER = ROOT / "tools" / "check_consumers.py"
module = tcc.load_checker()

GAME_DATA_GD = tcc.GAME_DATA_GD


def build(base):
    generated = base / "game" / "data" / "generated"
    src = base / "game" / "src"
    tests = base / "game" / "tests"
    tcc.write(generated / "ui/layouts/BPUI_Test.json", "{}")
    tcc.write(generated / "ui/layouts/Buttons/BPUI_Button.json", "{}")
    tcc.write(src / "core/game_data.gd", GAME_DATA_GD)
    allowlist = base / "tools" / "consumer_allowlist.json"
    return {
        "generated": generated,
        "src": src,
        "tests": tests,
        "allowlist": allowlist,
        "base": base,
    }


def main() -> int:
    import tempfile
    with tempfile.TemporaryDirectory(prefix="tat2-consumers-umg-test-") as td:
        base = Path(td)
        fixture = build(base)

        # Unresolved ui/layouts rows must be counted (enumerated).
        status, out = tcc.run_checker(module, fixture, [])
        tcc.check("unresolved ui/layouts file fails the audit", status == 1, out)
        tcc.check("ui/layouts target is enumerated (UNCONSUMED)", "UNCONSUMED ui/layouts/BPUI_Test.json" in out, out)
        tcc.check("nested ui/layouts target is enumerated (UNCONSUMED)", "UNCONSUMED ui/layouts/Buttons/BPUI_Button.json" in out, out)

        # A blocked_on_team rule covers them once enumerated.
        rule = {
            "glob": "ui/layouts/**",
            "kind": "blocked_on_team",
            "owner": "ui",
            "reason": "test rule",
        }
        status, out = tcc.run_checker(module, fixture, [rule])
        tcc.check("allowlist rule covers ui/layouts (pass)", status == 0, out)
        tcc.check("blocked owner ui is reported", "ui 2" in out, out)

        # collect_targets directly enumerates them.
        targets = module.collect_targets(fixture["generated"])
        rels = [t[0] for t in targets]
        tcc.check("collect_targets includes top-level layout", "ui/layouts/BPUI_Test.json" in rels, str(rels))
        tcc.check("collect_targets includes nested layout", "ui/layouts/Buttons/BPUI_Button.json" in rels, str(rels))

    if tcc.failures:
        print(f"FAIL: {len(tcc.failures)} failure(s)")
        for item in tcc.failures:
            print(f"  {item}")
        return 1
    print(f"PASS: {tcc.checks} checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
