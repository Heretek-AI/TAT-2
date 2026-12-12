#!/usr/bin/env python3
"""Producer test for tools/parse_ui_colors.py against a synthetic DA fixture.

Builds a minimal extracted tree (DA_UIColorsData in the shipped dump
shape, plus one unhandled palette field) in a temp dir, runs the
producer, and asserts the generated ui_colors.json: schema, palette
count/order, Light+Dark RGBA/Hex pass-through, the STILL_UNVERIFIED
selection note, and unknown-field recording instead of copying.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PARSER = ROOT / "tools" / "parse_ui_colors.py"


def _color(r: float, g: float, b: float, hex_code: str) -> dict:
    return {"R": r, "G": g, "B": b, "A": 1.0, "Hex": hex_code}


def main() -> int:
    failures: list[str] = []
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        extracted = base / "extracted"
        data_dir = extracted / "json" / "UI" / "Data"
        data_dir.mkdir(parents=True)
        doc = [
            {
                "Type": "TATUIColorsData",
                "Name": "DA_UIColorsData",
                "Package": "/Game/UI/Data/DA_UIColorsData",
                "Properties": {
                    "SemanticColorPalettes": [
                        {
                            "Key": {"TagName": "UI.ColorPalettes.Success"},
                            "Value": {
                                "LightColor": _color(0.258681, 1.0, 0.288367, "8BFF92"),
                                "DarkColor": _color(
                                    0.074443, 0.309375, 0.089185, "4D9754"
                                ),
                                "BogusField": 7,
                            },
                        },
                        {
                            "Key": {"TagName": "UI.ColorPalettes.Error"},
                            "Value": {
                                "LightColor": _color(1.0, 0.241505, 0.171784, "FF8773"),
                                "DarkColor": _color(
                                    0.426042, 0.055089, 0.042372, "AF423A"
                                ),
                            },
                        },
                    ]
                },
            }
        ]
        (data_dir / "DA_UIColorsData.json").write_text(
            json.dumps(doc), encoding="utf-8"
        )
        out = base / "ui_colors.json"
        proc = subprocess.run(
            [
                sys.executable,
                str(PARSER),
                "--extracted",
                str(extracted),
                "--out",
                str(out),
            ],
            cwd=str(ROOT),
            capture_output=True,
            text=True,
        )
        if proc.returncode != 0:
            print("FAIL: parse_ui_colors exited", proc.returncode, proc.stderr.strip())
            return 1
        check = subprocess.run(
            [sys.executable, str(PARSER), "--out", str(out), "--check"],
            cwd=str(ROOT),
            capture_output=True,
            text=True,
        )
        if check.returncode != 0:
            failures.append(f"--check failed: {check.stdout} {check.stderr}")

        generated = json.loads(out.read_text(encoding="utf-8"))
        if generated.get("schema") != "tat2.ui_colors/1":
            failures.append(f"schema={generated.get('schema')!r}")
        if (generated.get("counts") or {}).get("palettes") != 2:
            failures.append(f"counts={generated.get('counts')}")
        if generated.get("palette_order") != [
            "UI.ColorPalettes.Success",
            "UI.ColorPalettes.Error",
        ]:
            failures.append(f"palette_order={generated.get('palette_order')}")
        success = (generated.get("palettes") or {}).get(
            "UI.ColorPalettes.Success"
        ) or {}
        if (success.get("light") or {}).get("hex") != "8BFF92":
            failures.append(f"success light lost: {success.get('light')}")
        if (success.get("dark") or {}).get("hex") != "4D9754":
            failures.append(f"success dark lost: {success.get('dark')}")
        if "STILL_UNVERIFIED" not in str(generated.get("light_dark_selection", "")):
            failures.append("light/dark selection note missing STILL_UNVERIFIED")
        unknown = (generated.get("unknown_fields") or {}).get("palette_values") or {}
        if unknown.get("UI.ColorPalettes.Success") != ["BogusField"]:
            failures.append(f"unknown palette field not recorded: {unknown}")

    if failures:
        for f in failures:
            print("FAIL:", f)
        return 1
    print("parse_ui_colors producer test: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
