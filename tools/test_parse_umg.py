#!/usr/bin/env python3
"""Producer test for tools/parse_umg.py against representative widgets."""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PARSER = ROOT / "tools" / "parse_umg.py"
EXTRACTED = ROOT / "extracted"
OUT = Path("/tmp/scratchpad/umg_test_rep")

REPS = [
    "extracted/json/UI/Lockpick/BPUI_LockpickScreen.json",
    "extracted/json/UI/Settings/BPUI_Settings_Audio.json",
    "extracted/json/UI/Progression/BPUI_Ledger.json",
    "extracted/json/UI/HUD/BPUI_HUD.json",
]


def main() -> int:
    failures: list[str] = []
    # run parser on each representative
    for rel in REPS:
        src = ROOT / rel
        if not src.is_file():
            failures.append(f"missing source {rel}")
            continue
        proc = subprocess.run(
            [sys.executable, str(PARSER), "--widget", str(src), "--out", str(OUT)],
            cwd=str(ROOT),
            capture_output=True,
            text=True,
        )
        if proc.returncode != 0:
            failures.append(f"parse_umg failed on {rel}: {proc.stderr}")
            continue
    if failures:
        for f in failures:
            print("FAIL:", f)
        return 1

    # validate outputs
    checks = {
        "Lockpick/BPUI_LockpickScreen.json": lambda d: (
            isinstance(d.get("tree"), dict)
            and d["tree"].get("type") == "CanvasPanel"
            and len(d["tree"].get("children", [])) >= 3
        ),
        "Settings/BPUI_Settings_Audio.json": lambda d: isinstance(d.get("tree"), dict),
        "Progression/BPUI_Ledger.json": lambda d: isinstance(d.get("tree"), dict),
        "HUD/BPUI_HUD.json": lambda d: (
            isinstance(d.get("tree"), dict) and len(d["tree"].get("children", [])) >= 1
        ),
    }
    for rel_out, pred in checks.items():
        p = OUT / rel_out
        if not p.is_file():
            failures.append(f"missing output {rel_out}")
            continue
        try:
            d = json.loads(p.read_text(encoding="utf-8"))
        except Exception as exc:
            failures.append(f"bad json {rel_out}: {exc}")
            continue
        if d.get("schema") != "tat2.umg/1":
            failures.append(f"wrong schema {rel_out}: {d.get('schema')}")
        if not pred(d):
            failures.append(f"structure check failed {rel_out}")

    # unknown fields are recorded as lists, never silently dropped
    for rel_out in checks:
        p = OUT / rel_out
        if p.is_file():
            d = json.loads(p.read_text(encoding="utf-8"))

            # walk tree and ensure unknown_fields, when present, is a list
            def walk(n):
                if not isinstance(n, dict):
                    return
                if "unknown_fields" in n:
                    assert isinstance(n["unknown_fields"], list), n
                for c in n.get("children", []) or []:
                    walk(c)
                if isinstance(n.get("slot"), dict) and "unknown_fields" in n["slot"]:
                    assert isinstance(n["slot"]["unknown_fields"], list)

            try:
                walk(d.get("tree") or {})
            except AssertionError as exc:
                failures.append(f"unknown_fields not list in {rel_out}: {exc}")

            # extracted fields must not leak into unknown_fields
            def walk2(n):
                if not isinstance(n, dict):
                    return
                uf = n.get("unknown_fields") or []
                for f in (
                    "Cursor",
                    "FlowDirectionPreference",
                    "Navigation",
                    "Clipping",
                ):
                    if f in uf:
                        failures.append(f"{f} leaked to unknown_fields in {rel_out}")
                for c in n.get("children", []) or []:
                    walk2(c)

            walk2(d.get("tree") or {})

            # shadow_color, when present, must have non-null RGBA
            def walk3(n):
                if not isinstance(n, dict):
                    return
                sc = n.get("shadow_color")
                if isinstance(sc, dict) and "r" in sc:
                    if (
                        sc.get("r") is None
                        and sc.get("g") is None
                        and sc.get("b") is None
                    ):
                        failures.append(f"all-null shadow_color in {rel_out}")
                for c in n.get("children", []) or []:
                    walk3(c)

            walk3(d.get("tree") or {})

    # ---- A1-L3-12: unknown-field census in dispositions (counted) ----
    dispo_path = OUT / "layout_dispositions.json"
    # --check run writes layouts under OUT; dispositions sit beside them.
    import importlib.util as _ilu

    _spec = _ilu.spec_from_file_location("parse_umg_a1", PARSER)
    _mod = _ilu.module_from_spec(_spec)
    _spec.loader.exec_module(_mod)
    census = _mod.unknown_field_census
    synthetic = {
        "type": "TextBlock",
        "name": "T",
        "unknown_fields": ["FooField"],
        "children": [
            {
                "type": "Image",
                "name": "I",
                "slot": {"type": "CanvasPanelSlot", "unknown_fields": ["BarField"]},
                "children": [],
            }
        ],
    }
    got = census(synthetic)
    if got != {"FooField": 1, "BarField": 1}:
        failures.append(f"A1-L3-12: unknown_field_census wrong: {got}")
    # Producer-side dispositions leg: full-mode run into a temp tree with
    # ONE representative widget must write layout_dispositions.json carrying
    # census.unknown_fields (the --widget single mode exits before census).
    import tempfile as _tf

    with _tf.TemporaryDirectory() as _td:
        _ex = Path(_td) / "extracted"
        _ui = _ex / "json" / "UI" / "HUD"
        _ui.mkdir(parents=True)
        _src = ROOT / "extracted/json/UI/HUD/BPUI_HUD.json"
        if _src.is_file():
            (_ui / "BPUI_HUD.json").write_bytes(_src.read_bytes())
            _proc = subprocess.run(
                [
                    sys.executable,
                    str(PARSER),
                    "--extracted",
                    str(_ex),
                    "--out",
                    str(Path(_td) / "layouts"),
                ],
                cwd=str(ROOT),
                capture_output=True,
                text=True,
            )
            _dp = Path(_td) / "layout_dispositions.json"
            if _proc.returncode != 0 or not _dp.is_file():
                failures.append(
                    f"A1-L3-12: full-mode dispositions missing (rc={_proc.returncode} {_proc.stderr[-200:]})"
                )
            else:
                _doc = json.loads(_dp.read_text(encoding="utf-8"))
                _unk = _doc.get("census", {}).get("unknown_fields")
                if not isinstance(_unk, dict):
                    failures.append(
                        "A1-L3-12: full-mode census lacks unknown_fields dict"
                    )
                else:
                    print(
                        f"A1-L3-12 unknown_fields census keys={len(_unk)} total={sum(_unk.values())}"
                    )
        else:
            failures.append("A1-L3-12: BPUI_HUD source missing for full-mode leg")

    if failures:
        for f in failures:
            print("FAIL:", f)
        return 1
    print("PARSE_UMG_TEST PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
PY
