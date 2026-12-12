#!/usr/bin/env python3
"""Parse the authored semantic UI color palettes into generated JSON.

Reads ``extracted/json/UI/Data/DA_UIColorsData.json`` (``TATUIColorsData``,
UE 5.5 property dump) -- its only property is ``SemanticColorPalettes``, a
map from gameplay tag (``UI.ColorPalettes.Success`` / ``.Error`` /
``.Caution`` / ``.Processing``) to a Light/Dark ``FColor`` pair -- and
writes ``game/data/generated/ui/ui_colors.json`` (``tat2.ui_colors/1``)
with every palette's Light and Dark RGBA floats + authored Hex verbatim.

No value is invented: palette-entry properties other than
``LightColor``/``DarkColor`` (and top-level properties other than
``SemanticColorPalettes``) are recorded by name in ``unknown_fields`` and
their values are NOT copied, following ``tools/parse_umg.py``.

The DA carries **no Light/Dark selector** -- which variant a screen shows
is decided by shipped code not present in the dump, so the selection rule
is ``STILL_UNVERIFIED`` (recorded in the output) and the runtime defaults
to Light, with callers on dark surfaces opting into Dark explicitly
(``ArtNouveauTheme.semantic(tag, dark)``).

The extracted root resolves as: ``--extracted`` > ``$EXTRACTED`` >
``<repo>/extracted`` > ``<repo>/../TAT-2/extracted`` (worktree layout).
Output defaults to ``game/data/generated/ui/ui_colors.json`` (gitignored
build output; regenerate with ``make normalize``).

Usage::

    python3 tools/parse_ui_colors.py
    python3 tools/parse_ui_colors.py --extracted /path/to/TAT-2/extracted
    python3 tools/parse_ui_colors.py --check   # validate generated output
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DEFAULT = ROOT / "game" / "data" / "generated" / "ui" / "ui_colors.json"
REL = Path("json") / "UI" / "Data" / "DA_UIColorsData.json"
SCHEMA = "tat2.ui_colors/1"
TOP_KNOWN = {"SemanticColorPalettes"}
VALUE_KNOWN = {"LightColor", "DarkColor"}


def resolve_extracted(arg: str | None) -> Path:
    """--extracted > $EXTRACTED > <repo>/extracted > ../TAT-2/extracted."""
    if arg:
        return Path(arg).resolve()
    env = os.environ.get("EXTRACTED", "").strip()
    if env:
        return Path(env).expanduser().resolve()
    local = ROOT / "extracted"
    if (local / REL).is_file():
        return local.resolve()
    sibling = ROOT.parent / "TAT-2" / "extracted"
    if (sibling / REL).is_file():
        return sibling.resolve()
    return local.resolve()


def _color(obj) -> dict | None:
    if not isinstance(obj, dict):
        return None
    out: dict = {}
    for src, dst in (("R", "r"), ("G", "g"), ("B", "b"), ("A", "a"), ("Hex", "hex")):
        if src in obj:
            out[dst] = obj[src]
    return out or None


def build(extracted: Path) -> dict:
    path = extracted / REL
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, list):
        raise ValueError(f"{path}: top-level is not a list")
    asset = None
    for entry in data:
        if not isinstance(entry, dict):
            continue
        if entry.get("Type") == "TATUIColorsData" and "SemanticColorPalettes" in (
            entry.get("Properties") or {}
        ):
            asset = entry
            break
    if asset is None:
        raise ValueError(
            f"{path}: no TATUIColorsData export carrying SemanticColorPalettes"
        )
    props = asset.get("Properties") or {}

    palettes: dict = {}
    order: list[str] = []
    unknown_value_fields: dict[str, list[str]] = {}
    for entry in props.get("SemanticColorPalettes") or []:
        if not isinstance(entry, dict):
            continue
        key_obj = entry.get("Key") or {}
        tag = key_obj.get("TagName") if isinstance(key_obj, dict) else None
        if not tag:
            continue
        value = entry.get("Value") or {}
        if not isinstance(value, dict):
            value = {}
        palettes[tag] = {
            "light": _color(value.get("LightColor")),
            "dark": _color(value.get("DarkColor")),
        }
        order.append(tag)
        unknown = sorted(k for k in value if k not in VALUE_KNOWN)
        if unknown:
            unknown_value_fields[tag] = unknown

    try:
        source = path.relative_to(extracted).as_posix()
    except ValueError:
        source = str(path)
    return {
        "schema": SCHEMA,
        "source": source,
        "asset": asset.get("Name"),
        "class": asset.get("Type"),
        "package": asset.get("Package"),
        "counts": {"palettes": len(palettes)},
        "palette_order": order,
        "palettes": palettes,
        "light_dark_selection": (
            "STILL_UNVERIFIED: DA_UIColorsData carries no selector field; "
            "the runtime defaults to Light and dark surfaces opt in "
            "explicitly (ArtNouveauTheme.semantic)"
        ),
        "unknown_fields": {
            "top_level": sorted(k for k in props if k not in TOP_KNOWN),
            "palette_values": unknown_value_fields,
        },
    }


def _check(path: Path) -> int:
    if not path.is_file():
        print(
            f"parse_ui_colors --check: not generated yet ({path}); run make normalize first"
        )
        return 0
    try:
        doc = json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        print(f"FAIL: {path}: bad json {exc}")
        return 1
    failures: list[str] = []
    if doc.get("schema") != SCHEMA:
        failures.append(f"{path}: schema={doc.get('schema')!r}")
    palettes = doc.get("palettes") or {}
    if (doc.get("counts") or {}).get("palettes") != len(palettes):
        failures.append("ui_colors counts.palettes != len(palettes)")
    for tag, variants in palettes.items():
        for slot in ("light", "dark"):
            color = (variants or {}).get(slot)
            if not isinstance(color, dict) or not {"r", "g", "b", "a"} <= set(color):
                failures.append(f"{tag}.{slot}: missing RGBA components")
    if failures:
        for f in failures:
            print("FAIL:", f)
        return 1
    print(f"UI_COLORS_CHECK: ok palettes={len(palettes)} tags={sorted(palettes)}")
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
        "--out", default=str(OUT_DEFAULT), help="output file (default: %(default)s)"
    )
    ap.add_argument("--check", action="store_true", help="validate generated output")
    args = ap.parse_args()
    out = Path(args.out).resolve()

    if args.check:
        return _check(out)

    extracted = resolve_extracted(args.extracted)
    src = extracted / REL
    if not src.is_file():
        print(
            f"ERROR: DA_UIColorsData dump missing: {src}; run make extract "
            "in the main checkout or pass --extracted / set $EXTRACTED",
            file=sys.stderr,
        )
        return 2
    try:
        doc = build(extracted)
    except Exception as exc:  # noqa: BLE001
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(
        json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(
        f"parse_ui_colors: palettes={doc['counts']['palettes']} "
        f"tags={doc['palette_order']} out={out}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
