#!/usr/bin/env python3
"""Producer test for tools/parse_ping_system.py against a synthetic DA fixture.

Builds a minimal extracted tree (DA_PingSystemInfo + DA_TATRadialSettings
in the shipped dump shape, plus one unhandled field) in a temp dir, runs
the producer, and asserts the generated ping_system/radial_settings JSON:
schema, counts, ShowInMenu filtering to menu tags, authored colour/tag
pass-through, deadzone, indexed page-input ordering, and unknown-field
recording instead of copying.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PARSER = ROOT / "tools" / "parse_ping_system.py"


def _context(
    tag: str, name: str, show: bool, hex_code: str, extra: dict | None = None
) -> dict:
    value = {
        "Name": {
            "TableId": "/Game/StringTables/ST_Social.ST_Social",
            "Key": "Ping.Test",
            "SourceString": name,
            "LocalizedString": name,
        },
        "EventHighwayText": {"Key": "Ping.TestHW", "SourceString": name},
        "UseSprite": True,
        "SourceSprite": {
            "ObjectName": f"PaperSprite'S_{tag}'",
            "ObjectPath": "/Game/X.1",
        },
        "SourceTexture": None,
        "Material": None,
        "AudioSwitch": "Moving",
        "Color": {"R": 1.0, "G": 0.0, "B": 0.0, "A": 1.0, "Hex": hex_code},
        "AllowFocus": True,
        "Responses": [{"TagName": "PingSystem.Response.Affirmative"}],
        "DefaultResponse": {"TagName": "PingSystem.Response.Affirmative"},
        "ShowInMenu": show,
        "NumSimultaneousAllowed": 1,
        "OverridePingActorClass": None,
        "traceProfile": {"Name": "Ping"},
        "MaxRange": 9999999.0,
        "Priority": 1,
    }
    if extra:
        value.update(extra)
    return {"Key": {"TagName": tag}, "Value": value}


def main() -> int:
    failures: list[str] = []
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        extracted = base / "extracted"
        ping_dir = extracted / "json" / "UI" / "PingSystem"
        radial_dir = extracted / "json" / "UI" / "Radial"
        ping_dir.mkdir(parents=True)
        radial_dir.mkdir(parents=True)
        ping_doc = [
            {
                "Type": "OSEPingSystemInfoAsset",
                "Name": "DA_PingSystemInfo",
                "Package": "/Game/UI/PingSystem/DA_PingSystemInfo",
                "Properties": {
                    "DefaultSingleInputPingTag": {
                        "TagName": "PingSystem.Context.Going"
                    },
                    "DefaultDoubleInputPingTag": {
                        "TagName": "PingSystem.Context.Enemy"
                    },
                    "DefaultPingActorClass": {
                        "ObjectName": "BP_C",
                        "ObjectPath": "/Game/BP.0",
                    },
                    "PingInfo": [
                        _context("PingSystem.Context.Go", "Here", True, "FFFFFF"),
                        _context(
                            "PingSystem.Context.Hidden",
                            "Hidden",
                            False,
                            "000000",
                            {"BogusField": 42},
                        ),
                    ],
                    "SprayPages": [
                        {
                            "SprayInfo": [
                                _context(
                                    "PingSystem.Context.Spray.X",
                                    "Going here",
                                    True,
                                    "000000",
                                )
                            ],
                            "PageRequirements": [None],
                        }
                    ],
                    "PingResponseInfo": [
                        {
                            "Key": {"TagName": "PingSystem.Response.Affirmative"},
                            "Value": {
                                "Name": {"Key": "Ping.Yes", "SourceString": "Yes"},
                                "EventHighwayText": {
                                    "Key": "Ping.Yes",
                                    "SourceString": "Yes",
                                },
                                "SourceSprite": {
                                    "ObjectName": "S_Y",
                                    "ObjectPath": "/Game/Y.1",
                                },
                                "AudioSwitch": "Affirmative",
                            },
                        }
                    ],
                    "SpriteTextures": [
                        {"ObjectName": "T_A", "ObjectPath": "/Game/A.0"}
                    ],
                },
            }
        ]
        radial_doc = [
            {
                "Type": "OSERadialSettingsAsset",
                "Name": "DA_TATRadialSettings",
                "Package": "/Game/UI/Radial/DA_TATRadialSettings",
                "Properties": {
                    "RadialSettings": {
                        "DirectionalInput": {
                            "ObjectName": "IA_Dir",
                            "ObjectPath": "/Game/D.0",
                        },
                        "CancelInput": {
                            "ObjectName": "IA_Cancel",
                            "ObjectPath": "/Game/C.0",
                        },
                        "RadialActionInputs[1]": {
                            "ObjectName": "IA_Prev",
                            "ObjectPath": "/Game/P.0",
                        },
                        "RadialActionInputs": {
                            "ObjectName": "IA_Next",
                            "ObjectPath": "/Game/N.0",
                        },
                        "GamepadAnalogStickRetractionDeadzone": 0.25,
                    }
                },
            }
        ]
        (ping_dir / "DA_PingSystemInfo.json").write_text(
            json.dumps(ping_doc), encoding="utf-8"
        )
        (radial_dir / "DA_TATRadialSettings.json").write_text(
            json.dumps(radial_doc), encoding="utf-8"
        )
        out = base / "out"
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
            print(
                "FAIL: parse_ping_system exited", proc.returncode, proc.stderr.strip()
            )
            return 1
        check = subprocess.run(
            [sys.executable, str(PARSER), "--out", str(out), "--check"],
            cwd=str(ROOT),
            capture_output=True,
            text=True,
        )
        if check.returncode != 0:
            failures.append(f"--check failed: {check.stdout} {check.stderr}")

        ping = json.loads((out / "ping_system.json").read_text(encoding="utf-8"))
        radial = json.loads((out / "radial_settings.json").read_text(encoding="utf-8"))
        if ping.get("schema") != "tat2.ping_system/1":
            failures.append(f"ping schema={ping.get('schema')!r}")
        if radial.get("schema") != "tat2.radial_settings/1":
            failures.append(f"radial schema={radial.get('schema')!r}")
        if ping.get("counts") != {
            "ping_info": 2,
            "show_in_menu": 1,
            "spray_pages": 1,
            "spray_info": 1,
            "ping_responses": 1,
            "sprite_textures": 1,
        }:
            failures.append(f"counts={ping.get('counts')}")
        if ping.get("menu_context_tags") != ["PingSystem.Context.Go"]:
            failures.append(f"menu_context_tags={ping.get('menu_context_tags')}")
        first = (ping.get("contexts") or [{}])[0]
        if (first.get("color") or {}).get("hex") != "FFFFFF":
            failures.append(
                f"first context colour not passed through: {first.get('color')}"
            )
        if (first.get("name") or {}).get("source_string") != "Here":
            failures.append(f"first context name lost: {first.get('name')}")
        hidden = (ping.get("contexts") or [{}, {}])[1]
        if hidden.get("unknown_fields") != ["BogusField"]:
            failures.append(
                f"unknown field not recorded: {hidden.get('unknown_fields')}"
            )
        if "BogusField" in json.dumps(first):
            failures.append("unknown field value leaked into output")
        settings = radial.get("settings") or {}
        if settings.get("gamepad_analog_stick_retraction_deadzone") != 0.25:
            failures.append(
                f"deadzone={settings.get('gamepad_analog_stick_retraction_deadzone')}"
            )
        page_names = [
            (p or {}).get("object_name") for p in settings.get("page_inputs") or []
        ]
        if page_names != ["IA_Next", "IA_Prev"]:
            failures.append(f"page input order={page_names}")

    if failures:
        for f in failures:
            print("FAIL:", f)
        return 1
    print("parse_ping_system producer test: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
