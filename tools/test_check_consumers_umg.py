#!/usr/bin/env python3
"""Red-first proof that tools/check_consumers.py enumerates ui/layouts/ targets.

Run with: ``python3 tools/test_check_consumers_umg.py``

Before the fix, ``collect_targets`` only scanned ``tables/``, top-level,
``gameplay/``, ``weather/`` and ``vfx/``, so a generated
``ui/layouts/<Widget>.json`` was invisible to the audit: an allowlist rule for
``ui/layouts/**`` matched nothing (STALE RULE) and an unresolved file was not
counted. This test fails on that tree and passes once ``ui/layouts/`` is
scanned (issue #246).
"""

from __future__ import annotations

import importlib.util
import io
import json
import sys
import tempfile
from contextlib import redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CHECKER = ROOT / "tools" / "check_consumers.py"

failures: list[str] = []
checks = 0


def check(name: str, condition: bool, detail: str = "") -> None:
    global checks
    checks += 1
    if condition:
        print(f"ok {name}")
    else:
        failures.append(f"{name}: {detail}" if detail else name)
        print(f"FAIL {name} {detail}")


def load_checker():
    spec = importlib.util.spec_from_file_location("check_consumers_umg_under_test", CHECKER)
    module = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


GAME_DATA_GD = """
func _load_curves() -> void:
\t_load_tables_from_dir("res://data/generated/tables/AI/Data", false)


func _load_tables_from_dir(base_dir: String, recursive: bool) -> void:
\tpass
"""


def build(base: Path) -> dict:
    generated = base / "game" / "data" / "generated"
    src = base / "game" / "src"
    tests = base / "game" / "tests"
    write(generated / "ui/layouts/BPUI_Test.json", "{}")
    write(generated / "ui/layouts/Buttons/BPUI_Button.json", "{}")
    write(src / "core/game_data.gd", GAME_DATA_GD)
    allowlist = base / "tools" / "consumer_allowlist.json"
    return {
        "generated": generated,
        "src": src,
        "tests": tests,
        "allowlist": allowlist,
        "base": base,
    }


def run_checker(module, fixture: dict, rules: list[dict]) -> tuple[int, str]:
    write(
        fixture["allowlist"],
        json.dumps({"schema": "tat2.consumer_allowlist/1", "rules": rules}),
    )
    module.ROOT = fixture["base"]
    buffer = io.StringIO()
    with redirect_stdout(buffer):
        status = module.audit(
            fixture["generated"],
            fixture["src"],
            fixture["tests"],
            fixture["allowlist"],
            False,
        )
    return status, buffer.getvalue()


def main() -> int:
    module = load_checker()
    with tempfile.TemporaryDirectory(prefix="tat2-consumers-umg-test-") as td:
        base = Path(td)
        fixture = build(base)

        # --- Unresolved ui/layouts rows must be counted (enumerated). -------
        status, out = run_checker(module, fixture, [])
        check("unresolved ui/layouts file fails the audit", status == 1, out)
        check("ui/layouts target is enumerated (UNCONSUMED)", "UNCONSUMED ui/layouts/BPUI_Test.json" in out, out)
        check(
            "nested ui/layouts target is enumerated (UNCONSUMED)",
            "UNCONSUMED ui/layouts/Buttons/BPUI_Button.json" in out,
            out,
        )
        check("target count includes ui/layouts (>= 2)", "consumer audit: 2 generated files" in out or "consumer audit: 3 generated files" in out, out)

        # --- A blocked_on_team rule covers them once enumerated. ----------
        rule = {
            "glob": "ui/layouts/**",
            "kind": "blocked_on_team",
            "owner": "ui",
            "reason": "test rule",
        }
        status, out = run_checker(module, fixture, [rule])
        check("allowlist rule covers ui/layouts (pass)", status == 0, out)
        check("blocked owner ui is reported", "ui 2" in out, out)

        # --- collect_targets directly enumerates them. -------------------
        targets = module.collect_targets(fixture["generated"])
        rels = [t[0] for t in targets]
        check("collect_targets includes top-level layout", "ui/layouts/BPUI_Test.json" in rels, str(rels))
        check("collect_targets includes nested layout", "ui/layouts/Buttons/BPUI_Button.json" in rels, str(rels))

    if failures:
        print(f"FAIL: {len(failures)} failure(s)")
        for item in failures:
            print(f"  {item}")
        return 1
    print(f"PASS: {checks} checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
