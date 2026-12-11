#!/usr/bin/env python3
"""Parse authored UMG widget blueprints (BPUI_*) into generated layout JSON.

Reads ``extracted/json/UI/**/BPUI_*.json`` (UE 5.5 property dumps) and writes
one layout JSON per widget under ``game/data/generated/ui/layouts/``. The
extracted ``WidgetTree`` is resolved into a nested tree of widget nodes; slot
layout data (anchors/offsets/padding/alignment), brushes, text bindings, fonts,
colors and visibility are copied verbatim from the JSON. No value is invented:
any property the parser does not explicitly handle is recorded by name in
``unknown_fields`` (widget) / ``unknown_slot_fields`` (slot) and its value is
NOT copied, so the output never carries an unlabelled authored value.

Usage::

    python3 tools/parse_umg.py
    python3 tools/parse_umg.py --extracted extracted --out /tmp/scratchpad/umg_out
    python3 tools/parse_umg.py --widget extracted/json/UI/HUD/BPUI_HUD.json
    python3 tools/parse_umg.py --check   # validate outputs against schema

Schema: ``tat2.umg/1`` (registered in tools/generated_schemas.json allowed list).
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXTRACTED_DEFAULT = ROOT / "extracted"
OUT_DEFAULT = ROOT / "game" / "data" / "generated" / "ui" / "layouts"
SCHEMA = "tat2.umg/1"

# --------------------------------------------------------------------------- #
# Known field sets. Anything not listed here is reported as unknown and dropped.
# --------------------------------------------------------------------------- #

WIDGET_KNOWN = {
    "bIsVariable",
    "Visibility",
    "RenderOpacity",
    "RenderTransform",
    "RenderTransformPivot",
    "Slots",
    "Slot",
    "Brush",
    "Text",
    "Font",
    "ColorAndOpacity",
    "ShadowOffset",
    "ShadowColor",
    "bUsesDropShadow",
    "Style",
    "WidthOverride",
    "HeightOverride",
    "Percent",
    "Value",
    "MinValue",
    "MaxValue",
    "ToolTipText",
    "Cursor",
    "IsEnabled",
    "FlowDirectionPreference",
    "Navigation",
    "Clipping",
}

SLOT_KNOWN = {
    "LayoutData",
    "Offsets",
    "Anchors",
    "Alignment",
    "Padding",
    "Size",
    "Parent",
    "Content",
    "ZOrder",
    "bAutoSize",
    "AutoSize",
    "HorizontalAlignment",
    "VerticalAlignment",
    "Row",
    "Column",
    "RowSpan",
    "ColumnSpan",
    "WidthOverride",
    "HeightOverride",
}

BRUSH_KEYS = (
    "ImageSize",
    "ResourceObject",
    "ImageType",
    "TintColor",
    "Margin",
    "DrawAs",
    "Tiling",
    "Mirroring",
)
TEXT_KEYS = (
    "TableId",
    "Key",
    "SourceString",
    "LocalizedString",
    "CultureInvariantString",
)
FONT_KEYS = ("FontObject", "TypefaceFontName", "Size", "FontMaterial")


def _obj_name(ref) -> str | None:
    if isinstance(ref, dict):
        return ref.get("ObjectName")
    return None


def _obj_path(ref) -> str | None:
    if isinstance(ref, dict):
        return ref.get("ObjectPath")
    return None


def _extract_brush(brush) -> dict | None:
    if not isinstance(brush, dict):
        return None
    out: dict = {}
    for k in BRUSH_KEYS:
        if k in brush:
            v = brush[k]
            if k == "ResourceObject":
                out["resource_object"] = _obj_name(v)
                out["resource_object_path"] = _obj_path(v)
            elif k == "ImageSize":
                if isinstance(v, dict):
                    out["image_size"] = {"x": v.get("X"), "y": v.get("Y")}
            else:
                out[k.lower()] = v
    # TintColor nested SpecifiedColor
    tc = brush.get("TintColor")
    if isinstance(tc, dict) and "SpecifiedColor" in tc:
        sc = tc["SpecifiedColor"]
        if isinstance(sc, dict):
            out["tint_color"] = {
                "r": sc.get("R"),
                "g": sc.get("G"),
                "b": sc.get("B"),
                "a": sc.get("A"),
                "hex": sc.get("Hex"),
            }
    if "Margin" in brush and isinstance(brush["Margin"], dict):
        m = brush["Margin"]
        out["margin"] = {
            k.lower(): m.get(k) for k in ("Left", "Top", "Right", "Bottom") if k in m
        }
    return out if out else None


def _extract_text(text) -> dict | None:
    if not isinstance(text, dict):
        return None
    out: dict = {}
    for k in TEXT_KEYS:
        if k in text:
            out[k.lower()] = text[k]
    return out if out else None


def _extract_font(font) -> dict | None:
    if not isinstance(font, dict):
        return None
    out: dict = {}
    fo = font.get("FontObject")
    if isinstance(fo, dict):
        out["font_object"] = _obj_name(fo)
        out["font_object_path"] = _obj_path(fo)
    for k in ("TypefaceFontName", "Size"):
        if k in font:
            out[k.lower()] = font[k]
    # FontMaterial
    fm = font.get("FontMaterial")
    if isinstance(fm, dict):
        out["font_material"] = _obj_name(fm)
    return out if out else None


def _extract_color(co) -> dict | None:
    if not isinstance(co, dict):
        return None
    sc = co.get("SpecifiedColor")
    if isinstance(sc, dict):
        return {
            "r": sc.get("R"),
            "g": sc.get("G"),
            "b": sc.get("B"),
            "a": sc.get("A"),
            "hex": sc.get("Hex"),
        }
    return None


def _extract_slot(slot_entry: dict) -> dict:
    props = slot_entry.get("Properties", {}) or {}
    out: dict = {
        "type": slot_entry.get("Type"),
        "name": slot_entry.get("Name"),
        "unknown_fields": [],
    }
    # LayoutData
    ld = props.get("LayoutData")
    if isinstance(ld, dict):
        offsets = ld.get("Offsets")
        if isinstance(offsets, dict):
            off = {}
            for k in ("Left", "Top", "Right", "Bottom"):
                if k in offsets:
                    off[k.lower()] = offsets[k]
            if off:
                out["offsets"] = off
        anchors = ld.get("Anchors")
        if isinstance(anchors, dict):
            an_out = {}
            for an in ("Minimum", "Maximum"):
                v = anchors.get(an)
                if isinstance(v, dict):
                    an_out[an.lower()] = {"x": v.get("X"), "y": v.get("Y")}
            if an_out:
                out["anchors"] = an_out
        alignment = ld.get("Alignment")
        if isinstance(alignment, dict):
            out["alignment"] = {"x": alignment.get("X"), "y": alignment.get("Y")}
    # Padding
    padding = props.get("Padding")
    if isinstance(padding, dict):
        pad = {}
        for k in ("Left", "Top", "Right", "Bottom"):
            if k in padding:
                pad[k.lower()] = padding[k]
        if pad:
            out["padding"] = pad
    # Size
    size = props.get("Size")
    if isinstance(size, dict):
        out["size"] = size
    # other known scalars
    scalar_map = {
        "ZOrder": "z_order",
        "bAutoSize": "auto_size",
        "AutoSize": "auto_size",
        "HorizontalAlignment": "horizontal_alignment",
        "VerticalAlignment": "vertical_alignment",
        "Row": "row",
        "Column": "column",
        "RowSpan": "row_span",
        "ColumnSpan": "column_span",
    }
    for src, dst in scalar_map.items():
        if src in props:
            out[dst] = props[src]
    for k in ("WidthOverride", "HeightOverride"):
        if k in props:
            out[k.lower()] = props[k]

    for k in props:
        if k not in SLOT_KNOWN:
            out["unknown_fields"].append(k)
    if not out["unknown_fields"]:
        del out["unknown_fields"]
    return out


def _extract_widget(entry: dict) -> dict:
    props = entry.get("Properties", {}) or {}
    out: dict = {
        "type": entry.get("Type"),
        "name": entry.get("Name"),
        "object_path": entry.get("ObjectPath"),
        "unknown_fields": [],
    }
    # common
    if "bIsVariable" in props:
        out["is_variable"] = props["bIsVariable"]
    if "Visibility" in props:
        out["visibility"] = props["Visibility"]
    if "RenderOpacity" in props:
        out["render_opacity"] = props["RenderOpacity"]
    if "RenderTransform" in props:
        out["render_transform"] = props["RenderTransform"]
    if "RenderTransformPivot" in props:
        out["render_transform_pivot"] = props["RenderTransformPivot"]
    if "IsEnabled" in props:
        out["is_enabled"] = props["IsEnabled"]
    if "ToolTipText" in props:
        out["tooltip_text"] = props["ToolTipText"]
    if "WidthOverride" in props:
        out["width_override"] = props["WidthOverride"]
    if "HeightOverride" in props:
        out["height_override"] = props["HeightOverride"]
    if "Percent" in props:
        out["percent"] = props["Percent"]
    if "Value" in props:
        out["value"] = props["Value"]
    if "MinValue" in props:
        out["min_value"] = props["MinValue"]
    if "MaxValue" in props:
        out["max_value"] = props["MaxValue"]

    # Cursor / flow / navigation / clipping (authored values preserved verbatim)
    if "Cursor" in props:
        out["cursor"] = props["Cursor"]
    if "FlowDirectionPreference" in props:
        out["flow_direction_preference"] = props["FlowDirectionPreference"]
    if "Navigation" in props:
        out["navigation"] = props["Navigation"]
    if "Clipping" in props:
        out["clipping"] = props["Clipping"]

    # Brush
    brush = _extract_brush(props.get("Brush"))
    if brush is not None:
        out["brush"] = brush
    # Text
    text = _extract_text(props.get("Text"))
    if text is not None:
        out["text"] = text
    # Font
    font = _extract_font(props.get("Font"))
    if font is not None:
        out["font"] = font
    # ColorAndOpacity
    color = _extract_color(props.get("ColorAndOpacity"))
    if color is not None:
        out["color_and_opacity"] = color
    # Shadow
    if "ShadowOffset" in props:
        so = props["ShadowOffset"]
        if isinstance(so, dict):
            out["shadow_offset"] = {"x": so.get("X"), "y": so.get("Y")}
    if "ShadowColor" in props:
        sc_val = props["ShadowColor"]
        # Detect an already-wrapped value ({"SpecifiedColor": {...}}) and pass it
        # through in the shape _extract_color expects; otherwise wrap the raw
        # color struct.
        if isinstance(sc_val, dict) and "SpecifiedColor" in sc_val:
            sc = _extract_color(sc_val)
        elif isinstance(sc_val, dict) and "R" in sc_val:
            sc = _extract_color({"SpecifiedColor": sc_val})
        else:
            sc = _extract_color({"SpecifiedColor": sc_val})
        if sc is not None:
            out["shadow_color"] = sc
    if "bUsesDropShadow" in props:
        out["uses_drop_shadow"] = props["bUsesDropShadow"]
    # Style reference
    style = props.get("Style")
    if isinstance(style, dict):
        out["style"] = {"name": _obj_name(style), "path": _obj_path(style)}
    # Cursor
    # Slots list (children) handled by caller via slots

    # unknown fields
    for k in props:
        if k not in WIDGET_KNOWN:
            out["unknown_fields"].append(k)
    if not out["unknown_fields"]:
        del out["unknown_fields"]

    # children resolved by caller
    out["children"] = []
    return out


def _resolve(index: dict, ref) -> dict | None:
    op = _obj_path(ref)
    if op is None:
        return None
    # ObjectPath ends with ".<n>" referring to the n-th export in this dump
    try:
        suffix = int(str(op).rsplit(".", 1)[-1])
    except (ValueError, IndexError):
        return None
    return index.get(suffix)


def _resolve_keyed(index: dict, ref):
    """Resolve a ref to (entry, identity key).

    The dumps do not populate each export's top-level `ObjectPath` (it is null
    for every entry), so keying the cycle guard on it made every node after the
    first look like a cycle and collapsed every widget tree to depth 1 (225
    layouts held only 602 widgets). The export index from the ref's own
    `.<n>` suffix is the stable identity; fall back to the ObjectName.
    """
    op = _obj_path(ref)
    if op is None:
        return None, None
    try:
        suffix = int(str(op).rsplit(".", 1)[-1])
    except (ValueError, IndexError):
        return None, None
    entry = index.get(suffix)
    if entry is None:
        return None, None
    return entry, ("export", suffix)


def _build_tree(root_ref, index: dict, visited: set) -> dict | None:
    entry, key = _resolve_keyed(index, root_ref)
    if entry is None:
        return None
    if key in visited:
        return {
            "type": entry.get("Type"),
            "name": entry.get("Name"),
            "cycle": True,
            "children": [],
        }
    visited = visited | {key}
    node = _extract_widget(entry)
    # slot info for this node comes from its parent; here attach slots children
    props = entry.get("Properties", {}) or {}
    slot_refs = props.get("Slots", [])
    if isinstance(slot_refs, list):
        for sr in slot_refs:
            slot_entry = _resolve(index, sr)
            if slot_entry is None:
                continue
            child_ref = (slot_entry.get("Properties") or {}).get("Content")
            slot_info = _extract_slot(slot_entry)
            child_node = _build_tree(child_ref, index, visited)
            if child_node is not None:
                child_node["slot"] = slot_info
                node["children"].append(child_node)
            else:
                # slot with no resolvable content: record slot only
                node.setdefault("slots_unresolved", []).append(slot_info)
    # Also handle single Slot property (some widgets have Slot referencing parent slot; skip)
    return node


## #441: per-layout disposition. A layout is `consumable` when every widget type
## in its tree is one a Godot Control can be built from directly; otherwise it
## is `reference_only` with the exact unsupported types recorded, so the gap is
## named rather than silently unread.
UMG_BUILDABLE_TYPES: set[str] = {
    "CanvasPanel",
    "Overlay",
    "VerticalBox",
    "HorizontalBox",
    "SizeBox",
    "Border",
    "Image",
    "TextBlock",
    "CommonTextBlock",
    "ScaleBox",
    "Spacer",
    "WidgetSwitcher",
    "GridPanel",
    "UniformGridPanel",
    "RichTextBlock",
}


def widget_types(tree: dict) -> list[str]:
    out: list[str] = []

    def walk(n):
        if not isinstance(n, dict):
            return
        t = str(n.get("type", ""))
        if t and t not in out:
            out.append(t)
        for c in n.get("children") or []:
            walk(c)

    walk(tree)
    return out


def unknown_field_census(tree: dict) -> dict:
    """field name -> count over a layout tree (widgets + slots).

    A1-L3-12: unknown fields were counted per widget then deleted from the
    emitted node; the aggregate now lands in the dispositions census so the
    drop is gated data, not silence.
    """
    counts: dict[str, int] = {}

    def walk(n):
        if not isinstance(n, dict):
            return
        for f in n.get("unknown_fields") or []:
            counts[str(f)] = counts.get(str(f), 0) + 1
        slot = n.get("slot")
        if isinstance(slot, dict):
            for f in slot.get("unknown_fields") or []:
                counts[str(f)] = counts.get(str(f), 0) + 1
        for c in n.get("children") or []:
            walk(c)

    walk(tree or {})
    return counts


def disposition(tree: dict) -> dict:
    types = widget_types(tree)
    if not types:
        # Base/template widgets whose cooked package carries no WidgetTree root
        # (e.g. BPUI_Reticle_Base, BPUI_Setting_Discrete). There is nothing to
        # build from, and that is a documented absence, not a parse miss.
        return {
            "disposition": "reference_only",
            "reason": "no WidgetTree root in the cook",
            "unsupported_types": [],
            "widget_types": [],
        }
    unsupported = [t for t in types if t not in UMG_BUILDABLE_TYPES]
    if not unsupported:
        return {"disposition": "consumable", "widget_types": types}
    return {
        "disposition": "reference_only",
        "reason": "unsupported widget types: " + ", ".join(sorted(unsupported)),
        "unsupported_types": sorted(unsupported),
        "widget_types": types,
    }


def parse_widget(path: Path, extracted_root: Path) -> dict:
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, list):
        raise ValueError(f"{path}: top-level is not a list")
    index = {i: e for i, e in enumerate(data)}

    # find WidgetTree
    root_ref = None
    for e in data:
        if e.get("Type") == "WidgetTree":
            root_ref = e.get("Properties", {}).get("RootWidget")
            break
    # generated class entry
    gen_entry = None
    for e in data:
        t = e.get("Type", "")
        if t.endswith("GeneratedClass") or "WidgetBlueprintGeneratedClass" in t:
            gen_entry = e
            break
    animations = []
    if gen_entry:
        for a in gen_entry.get("Properties", {}).get("Animations", []) or []:
            nm = a.get("Name") if isinstance(a, dict) else None
            if nm:
                animations.append(nm)
        # sometimes Animations is list of refs
        if not animations:
            for a in gen_entry.get("Properties", {}).get("Animations", []) or []:
                if isinstance(a, dict):
                    on = a.get("ObjectName")
                    if on:
                        animations.append(on)

    tree = _build_tree(root_ref, index, set()) if root_ref else None

    # widget stem
    return {
        "schema": SCHEMA,
        "source": str(path.relative_to(extracted_root))
        if extracted_root in path.parents
        else str(path),
        "widget": path.stem,
        "animations": animations,
        "tree": tree,
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--extracted", default=str(EXTRACTED_DEFAULT))
    ap.add_argument("--out", default=str(OUT_DEFAULT))
    ap.add_argument("--widget", help="parse a single widget JSON file")
    ap.add_argument("--check", action="store_true", help="validate generated outputs")
    args = ap.parse_args()
    extracted = Path(args.extracted).resolve()
    out = Path(args.out).resolve()

    if args.check:
        # validate: every output has schema, tree present
        if not out.exists():
            print(
                f"parse_umg --check: not generated yet ({out}); run make normalize first"
            )
            return 0
        failures = []
        files = sorted(out.rglob("*.json"))
        if not files:
            print(f"FAIL: no output files in {out}")
            return 1
        for f in files:
            try:
                doc = json.loads(f.read_text(encoding="utf-8"))
            except Exception as exc:
                failures.append(f"{f}: bad json {exc}")
                continue
            if doc.get("schema") != SCHEMA:
                failures.append(f"{f}: schema={doc.get('schema')!r}")
            if "tree" not in doc:
                failures.append(f"{f}: missing tree")
        if failures:
            for x in failures[:20]:
                print("FAIL:", x)
            return 1
        print(f"UMG_CHECK: files={len(files)} ok")
        return 0

    targets: list[Path] = []
    if args.widget:
        targets = [Path(args.widget).resolve()]
    else:
        ui_root = extracted / "json" / "UI"
        if not ui_root.exists():
            print(f"ERROR: UI json root missing: {ui_root}", file=sys.stderr)
            return 2
        for p in sorted(ui_root.rglob("BPUI_*.json")):
            targets.append(p)

    if not targets:
        print("no widgets found", file=sys.stderr)
        return 1

    written = 0
    dispositions: dict[str, dict] = {}
    for t in targets:
        try:
            doc = parse_widget(t, extracted)
        except Exception as exc:
            print(f"ERROR parsing {t}: {exc}", file=sys.stderr)
            return 1
        # output path mirrors UI relative path
        try:
            rel = t.relative_to(extracted / "json" / "UI")
        except ValueError:
            try:
                rel = t.relative_to(extracted / "json")
            except ValueError:
                rel = Path(t.name)
        dest = out / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(
            json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )
        written += 1
        _dispo = disposition(doc.get("tree") or {})
        _dispo["file"] = str(rel).replace("\\", "/")
        # A1-L3-12: per-widget unknown-field list rides the disposition so
        # the aggregate census below is built from the same pass (no re-parse).
        _dispo["unknown_fields"] = unknown_field_census(doc.get("tree") or {})
        dispositions[str(doc.get("widget", rel.stem))] = _dispo

    consumable = sum(
        1 for d in dispositions.values() if d["disposition"] == "consumable"
    )
    reference = written - consumable
    # A1-L3-12: aggregate unknown-field drops into the census (counted data
    # with a gate consumer in test_parse_umg.py), instead of deleting the
    # per-widget lists into silence.
    unknown_fields: dict[str, int] = {}
    for _d in dispositions.values():
        for _f, _n in (_d.get("unknown_fields") or {}).items():
            unknown_fields[_f] = unknown_fields.get(_f, 0) + int(_n)
    census = {
        "layouts": written,
        "consumable": consumable,
        "reference_only": reference,
        "unknown_fields": dict(sorted(unknown_fields.items())),
        "layouts": written,
        "consumable": consumable,
        "reference_only": reference,
        "widget_types": len(
            {t for d in dispositions.values() for t in d.get("widget_types", [])}
        ),
    }
    # Keep the census OUT of the layouts tree: producer tests count every
    # JSON under ui/layouts/ as a layout (225), so a sibling file would read as
    # a 226th layout.
    dispo_path = out.parent / "layout_dispositions.json"
    dispo_path.write_text(
        json.dumps(
            {
                "schema": "tat2.umg_dispositions/1",
                "generated_by": "tools/parse_umg.py",
                "census": census,
                "buildable_types": sorted(UMG_BUILDABLE_TYPES),
                "by_widget": dict(sorted(dispositions.items())),
            },
            indent=2,
            ensure_ascii=False,
        )
        + "\n",
        encoding="utf-8",
    )

    print(
        f"parse_umg: widgets={written} out={out} consumable={consumable} reference_only={reference}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
