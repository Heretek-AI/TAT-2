#!/usr/bin/env python3
"""Parse the authored ping-system data assets into generated JSON.

Reads (UE 5.5 property dumps under the extracted tree)::

    extracted/json/UI/PingSystem/DA_PingSystemInfo.json   OSEPingSystemInfoAsset
    extracted/json/UI/Radial/DA_TATRadialSettings.json     OSERadialSettingsAsset

and writes, under ``game/data/generated/ui/``:

* ``ping_system.json``    (``tat2.ping_system/1``) -- every ``PingInfo``
  context (19) with its gameplay tag, ``ST_Social`` name/highway text,
  sprite/texture/material refs, authored ``Color`` (RGBA floats + Hex
  verbatim), audio switch, response tags, ``NumSimultaneousAllowed``,
  ``MaxRange``, ``Priority`` and ``ShowInMenu`` flag; the
  ``DefaultSingleInputPingTag`` / ``DefaultDoubleInputPingTag`` /
  ``DefaultPingActorClass`` defaults; ``SprayPages`` (same entry shape),
  ``PingResponseInfo`` and ``SpriteTextures``.
* ``radial_settings.json`` (``tat2.radial_settings/1``) -- the
  ``DA_TATRadialSettings.RadialSettings`` struct: directional/cancel/page
  input actions and ``GamepadAnalogStickRetractionDeadzone``.

No value is invented: properties the parser does not explicitly handle are
recorded by name in ``unknown_fields`` (per entry) / ``unknown_top_level``
and their values are NOT copied, following ``tools/parse_umg.py``. The one
verbatim exception is ``SprayPages[].PageRequirements`` (authored
``[null]``), copied as-is because its shape is a single opaque list.

The extracted root resolves as: ``--extracted`` > ``$EXTRACTED`` >
``<repo>/extracted`` > ``<repo>/../TAT-2/extracted`` (the worktree layout,
where the sibling main checkout carries the extract). Output defaults to
``game/data/generated/ui`` (gitignored build output; regenerate with
``make normalize``).

Usage::

    python3 tools/parse_ping_system.py
    python3 tools/parse_ping_system.py --extracted /path/to/TAT-2/extracted
    python3 tools/parse_ping_system.py --check   # validate generated outputs
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DEFAULT = ROOT / "game" / "data" / "generated" / "ui"
PING_REL = Path("json") / "UI" / "PingSystem" / "DA_PingSystemInfo.json"
RADIAL_REL = Path("json") / "UI" / "Radial" / "DA_TATRadialSettings.json"
PING_SCHEMA = "tat2.ping_system/1"
RADIAL_SCHEMA = "tat2.radial_settings/1"

PING_TOP_KNOWN = {
    "DefaultSingleInputPingTag",
    "DefaultDoubleInputPingTag",
    "DefaultPingActorClass",
    "PingInfo",
    "SprayPages",
    "PingResponseInfo",
    "SpriteTextures",
}
CONTEXT_KNOWN = {
    "Name",
    "EventHighwayText",
    "UseSprite",
    "SourceSprite",
    "SourceTexture",
    "Material",
    "AudioSwitch",
    "Color",
    "AllowFocus",
    "Responses",
    "DefaultResponse",
    "ShowInMenu",
    "NumSimultaneousAllowed",
    "OverridePingActorClass",
    "traceProfile",
    "MaxRange",
    "Priority",
}
RESPONSE_KNOWN = {"Name", "EventHighwayText", "SourceSprite", "AudioSwitch"}


def resolve_extracted(arg: str | None) -> Path:
    """--extracted > $EXTRACTED > <repo>/extracted > ../TAT-2/extracted."""
    if arg:
        return Path(arg).resolve()
    env = os.environ.get("EXTRACTED", "").strip()
    if env:
        return Path(env).expanduser().resolve()
    local = ROOT / "extracted"
    if (local / PING_REL).is_file():
        return local.resolve()
    sibling = ROOT.parent / "TAT-2" / "extracted"
    if (sibling / PING_REL).is_file():
        return sibling.resolve()
    return local.resolve()


def _find_asset(path: Path, want_type: str, want_key: str) -> dict:
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, list):
        raise ValueError(f"{path}: top-level is not a list")
    for entry in data:
        if not isinstance(entry, dict):
            continue
        props = entry.get("Properties") or {}
        if entry.get("Type") == want_type and want_key in props:
            return entry
    raise ValueError(f"{path}: no {want_type} export carrying {want_key}")


def _tag(ref) -> str | None:
    if isinstance(ref, dict):
        name = ref.get("TagName")
        if isinstance(name, str) and name:
            return name
    return None


def _ref(ref) -> dict | None:
    if not isinstance(ref, dict):
        return None
    name = ref.get("ObjectName")
    path = ref.get("ObjectPath")
    if name is None and path is None:
        return None
    return {"object_name": name, "object_path": path}


def _text_obj(obj) -> dict | None:
    if not isinstance(obj, dict):
        return None
    out: dict = {}
    for src, dst in (
        ("TableId", "table_id"),
        ("Namespace", "namespace"),
        ("Key", "key"),
        ("SourceString", "source_string"),
        ("LocalizedString", "localized_string"),
        ("CultureInvariantString", "culture_invariant_string"),
    ):
        if src in obj:
            out[dst] = obj[src]
    return out or None


def _color(obj) -> dict | None:
    if not isinstance(obj, dict):
        return None
    out: dict = {}
    for src, dst in (("R", "r"), ("G", "g"), ("B", "b"), ("A", "a"), ("Hex", "hex")):
        if src in obj:
            out[dst] = obj[src]
    return out or None


def _context(entry: dict) -> dict:
    """One {Key, Value} PingInfo/SprayInfo map entry -> generated context."""
    value = entry.get("Value") or {}
    if not isinstance(value, dict):
        value = {}
    trace = value.get("traceProfile")
    out: dict = {
        "tag": _tag(entry.get("Key")),
        "name": _text_obj(value.get("Name")),
        "event_highway_text": _text_obj(value.get("EventHighwayText")),
        "use_sprite": bool(value.get("UseSprite", False)),
        "source_sprite": _ref(value.get("SourceSprite")),
        "source_texture": _ref(value.get("SourceTexture")),
        "material": _ref(value.get("Material")),
        "audio_switch": value.get("AudioSwitch"),
        "color": _color(value.get("Color")),
        "allow_focus": bool(value.get("AllowFocus", False)),
        "responses": [t for t in (_tag(r) for r in value.get("Responses") or []) if t],
        "default_response": _tag(value.get("DefaultResponse")),
        "show_in_menu": bool(value.get("ShowInMenu", False)),
        "num_simultaneous_allowed": value.get("NumSimultaneousAllowed"),
        "override_ping_actor_class": _ref(value.get("OverridePingActorClass")),
        "trace_profile": trace.get("Name") if isinstance(trace, dict) else trace,
        "max_range": value.get("MaxRange"),
        "priority": value.get("Priority"),
    }
    unknown = sorted(k for k in value if k not in CONTEXT_KNOWN)
    if unknown:
        out["unknown_fields"] = unknown
    return out


def _response(entry: dict) -> dict:
    value = entry.get("Value") or {}
    if not isinstance(value, dict):
        value = {}
    out: dict = {
        "tag": _tag(entry.get("Key")),
        "name": _text_obj(value.get("Name")),
        "event_highway_text": _text_obj(value.get("EventHighwayText")),
        "source_sprite": _ref(value.get("SourceSprite")),
        "audio_switch": value.get("AudioSwitch"),
    }
    unknown = sorted(k for k in value if k not in RESPONSE_KNOWN)
    if unknown:
        out["unknown_fields"] = unknown
    return out


def _radial_settings(props: dict) -> tuple[dict, list[str]]:
    settings = props.get("RadialSettings") or {}
    if not isinstance(settings, dict):
        settings = {}
    page_inputs: list[tuple[int, dict | None]] = []
    unknown: list[str] = []
    known = {
        "DirectionalInput",
        "CancelInput",
        "GamepadAnalogStickRetractionDeadzone",
    }
    for key, val in settings.items():
        m = re.fullmatch(r"RadialActionInputs(?:\[(\d+)\])?", key)
        if m:
            page_inputs.append((int(m.group(1) or 0), _ref(val)))
        elif key not in known:
            unknown.append(key)
    page_inputs.sort(key=lambda kv: kv[0])
    out = {
        "directional_input": _ref(settings.get("DirectionalInput")),
        "cancel_input": _ref(settings.get("CancelInput")),
        "page_inputs": [ref for _i, ref in page_inputs],
        "gamepad_analog_stick_retraction_deadzone": settings.get(
            "GamepadAnalogStickRetractionDeadzone"
        ),
    }
    return out, sorted(unknown)


def build(extracted: Path) -> tuple[dict, dict]:
    ping_path = extracted / PING_REL
    radial_path = extracted / RADIAL_REL
    ping_asset = _find_asset(ping_path, "OSEPingSystemInfoAsset", "PingInfo")
    radial_asset = _find_asset(radial_path, "OSERadialSettingsAsset", "RadialSettings")
    pprops = ping_asset.get("Properties") or {}
    rprops = radial_asset.get("Properties") or {}

    contexts = [
        _context(e) for e in pprops.get("PingInfo") or [] if isinstance(e, dict)
    ]
    menu_tags = [c["tag"] for c in contexts if c["show_in_menu"] and c["tag"]]
    spray_pages: list[dict] = []
    spray_total = 0
    for page in pprops.get("SprayPages") or []:
        if not isinstance(page, dict):
            continue
        infos = [
            _context(e) for e in page.get("SprayInfo") or [] if isinstance(e, dict)
        ]
        spray_total += len(infos)
        spray_pages.append(
            {
                "spray_info": infos,
                # Verbatim authored value ([null] in the shipped dump); the
                # requirement shape is opaque to this parser, so it is
                # carried untouched rather than reinterpreted.
                "page_requirements": page.get("PageRequirements"),
            }
        )
    responses = [
        _response(e)
        for e in pprops.get("PingResponseInfo") or []
        if isinstance(e, dict)
    ]
    sprite_textures = [
        r
        for r in (_ref(e) for e in pprops.get("SpriteTextures") or [])
        if r is not None
    ]

    def _rel(path: Path) -> str:
        try:
            return path.relative_to(extracted).as_posix()
        except ValueError:
            return str(path)

    ping_doc = {
        "schema": PING_SCHEMA,
        "source": _rel(ping_path),
        "asset": ping_asset.get("Name"),
        "class": ping_asset.get("Type"),
        "package": ping_asset.get("Package"),
        "counts": {
            "ping_info": len(contexts),
            "show_in_menu": len(menu_tags),
            "spray_pages": len(spray_pages),
            "spray_info": spray_total,
            "ping_responses": len(responses),
            "sprite_textures": len(sprite_textures),
        },
        "defaults": {
            "default_single_input_ping_tag": _tag(
                pprops.get("DefaultSingleInputPingTag")
            ),
            "default_double_input_ping_tag": _tag(
                pprops.get("DefaultDoubleInputPingTag")
            ),
            "default_ping_actor_class": _ref(pprops.get("DefaultPingActorClass")),
        },
        "menu_context_tags": menu_tags,
        "contexts": contexts,
        "spray_pages": spray_pages,
        "ping_responses": responses,
        "sprite_textures": sprite_textures,
        "unknown_top_level": sorted(k for k in pprops if k not in PING_TOP_KNOWN),
    }

    settings, radial_unknown = _radial_settings(rprops)
    radial_doc = {
        "schema": RADIAL_SCHEMA,
        "source": _rel(radial_path),
        "asset": radial_asset.get("Name"),
        "class": radial_asset.get("Type"),
        "package": radial_asset.get("Package"),
        "settings": settings,
        "unknown_fields": radial_unknown,
    }
    return ping_doc, radial_doc


def _write(path: Path, doc: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )


def _check(out: Path) -> int:
    failures: list[str] = []
    ping_path = out / "ping_system.json"
    radial_path = out / "radial_settings.json"
    for path, schema in (
        (ping_path, PING_SCHEMA),
        (radial_path, RADIAL_SCHEMA),
    ):
        if not path.is_file():
            print(
                f"parse_ping_system --check: not generated yet ({path}); run make normalize first"
            )
            return 0
        try:
            doc = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            failures.append(f"{path}: bad json {exc}")
            continue
        if doc.get("schema") != schema:
            failures.append(f"{path}: schema={doc.get('schema')!r}")
    if not failures:
        ping_doc = json.loads(ping_path.read_text(encoding="utf-8"))
        radial_doc = json.loads(radial_path.read_text(encoding="utf-8"))
        counts = ping_doc.get("counts") or {}
        if counts.get("ping_info") != len(ping_doc.get("contexts") or []):
            failures.append("ping_system counts.ping_info != len(contexts)")
        if counts.get("show_in_menu") != len(ping_doc.get("menu_context_tags") or []):
            failures.append("ping_system counts.show_in_menu != len(menu_context_tags)")
        deadzone = (radial_doc.get("settings") or {}).get(
            "gamepad_analog_stick_retraction_deadzone"
        )
        if not isinstance(deadzone, (int, float)):
            failures.append("radial_settings deadzone missing/not numeric")
    if failures:
        for f in failures:
            print("FAIL:", f)
        return 1
    print(
        "PING_SYSTEM_CHECK: ok ping_system.json + radial_settings.json "
        f"(contexts={counts.get('ping_info')} show_in_menu={counts.get('show_in_menu')} "
        f"deadzone={deadzone})"
    )
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument(
        "--extracted",
        default=None,
        help="extracted asset root (default: $EXTRACTED, <repo>/extracted, "
        "or ../TAT-2/extracted in a worktree)",
    )
    ap.add_argument(
        "--out", default=str(OUT_DEFAULT), help="output dir (default: %(default)s)"
    )
    ap.add_argument("--check", action="store_true", help="validate generated outputs")
    args = ap.parse_args()
    out = Path(args.out).resolve()

    if args.check:
        return _check(out)

    extracted = resolve_extracted(args.extracted)
    ping_path = extracted / PING_REL
    radial_path = extracted / RADIAL_REL
    if not ping_path.is_file() or not radial_path.is_file():
        print(
            f"ERROR: ping/radial DA dumps missing under {extracted} "
            f"(need {PING_REL} and {RADIAL_REL}); run make extract in the main "
            "checkout or pass --extracted / set $EXTRACTED",
            file=sys.stderr,
        )
        return 2
    try:
        ping_doc, radial_doc = build(extracted)
    except Exception as exc:  # noqa: BLE001
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    _write(out / "ping_system.json", ping_doc)
    _write(out / "radial_settings.json", radial_doc)
    counts = ping_doc["counts"]
    deadzone = radial_doc["settings"]["gamepad_analog_stick_retraction_deadzone"]
    print(
        "parse_ping_system: "
        f"contexts={counts['ping_info']} show_in_menu={counts['show_in_menu']} "
        f"spray_pages={counts['spray_pages']} spray_info={counts['spray_info']} "
        f"responses={counts['ping_responses']} sprite_textures={counts['sprite_textures']} "
        f"deadzone={deadzone} out={out}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
