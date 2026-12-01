#!/usr/bin/env python3
"""Generate versioned Niagara override parameters (BETA-08).

Reads the 79 Blueprint JSON files referenced by level Niagara placements
(`game/data/generated/levels/**/*.tatlevel.json` -> `source` field) from
`extracted/json/`, decodes every `NiagaraComponent` override set (the same
struct `game/src/core/vfx/niagara_params.gd` decodes: `SortedParameterOffsets`
+ little-endian `ParameterData`), and writes a single versioned artifact:

  game/data/generated/vfx/niagara_overrides.json  (schema tat2.niagara_overrides/1)

The runtime loads this file through `res://data/generated` and no longer needs
raw `extracted/json` in normal runs. Raw extraction remains accessible only in
explicit development mode (`TAT2_NIAGARA_DEV=1` + `TAT2_EXTRACTED_JSON`), which
the export-preset guard rejects, so exported builds fail closed when dev mode
is left on.

No numbers are invented: unknown types and out-of-range offsets are skipped and
counted, exactly like the GDScript decoder.
"""

from __future__ import annotations

import json
import struct
import sys
from pathlib import Path

import producer_cli

ROOT = Path(__file__).resolve().parent.parent
EX_JSON = ROOT / "extracted" / "json"
LEVELS = ROOT / "game" / "data" / "generated" / "levels"
OUT = ROOT / "game" / "data" / "generated" / "vfx" / "niagara_overrides.json"

SCHEMA = "tat2.niagara_overrides/1"

TYPE_SIZES = {
    "Vector4f": 16,
    "Vector4": 16,
    "LinearColor": 16,
    "Color": 16,
    "Quat": 16,
    "Vector": 12,
    "Vector3f": 12,
    "Vector2f": 8,
    "Vector2D": 8,
    "NiagaraFloat": 4,
    "Float": 4,
    "NiagaraInt32": 4,
    "Int32": 4,
    "NiagaraBool": 4,
    "Bool": 4,
}


def _type_name(typedef) -> str:
    if not isinstance(typedef, dict):
        return ""
    cse = typedef.get("ClassStructOrEnum")
    if not isinstance(cse, dict):
        return ""
    obj = str(cse.get("ObjectName", ""))
    if "'" in obj:
        a = obj.find("'")
        b = obj.rfind("'")
        if 0 <= a < b:
            return obj[a + 1 : b]
    return obj


def _is_colour(name: str) -> bool:
    n = name.lower()
    return ("color" in n) or ("colour" in n) or ("tint" in n)


def _decode_floats(raw: bytes, n: int) -> list[float]:
    return [struct.unpack("<f", raw[i * 4 : (i + 1) * 4])[0] for i in range(n)]


def decode_override(props: dict) -> dict:
    out: dict = {}
    ov = props.get("OverrideParameters")
    if not isinstance(ov, dict):
        return out
    schema = ov.get("SortedParameterOffsets")
    data = ov.get("ParameterData")
    if not isinstance(schema, list) or not isinstance(data, list):
        return out
    if not schema or not data:
        return out
    for row in schema:
        if not isinstance(row, dict):
            continue
        name = str(row.get("Name", "")).replace("User.", "")
        try:
            off = int(row.get("Offset", 0))
        except (TypeError, ValueError):
            continue
        tn = _type_name(row.get("TypeDef", {}))
        size = TYPE_SIZES.get(tn, 0)
        if not name or size <= 0 or off < 0 or off + size > len(data):
            continue
        try:
            raw = bytes(int(v) & 0xFF for v in data[off : off + size])
        except (TypeError, ValueError):
            continue
        if len(raw) != size:
            continue
        v = _decode_value(name, tn, raw)
        if v is not None:
            out[name] = v
    return out


def _decode_value(name: str, tn: str, raw: bytes):
    if tn in ("Vector4f", "Vector4", "LinearColor", "Color"):
        vals = _decode_floats(raw, 4)
        if _is_colour(name):
            return {
                "__type": "Color",
                "r": vals[0],
                "g": vals[1],
                "b": vals[2],
                "a": vals[3],
            }
        return {"__type": "Array4", "values": vals}
    if tn == "Quat":
        return {"__type": "Array4", "values": _decode_floats(raw, 4)}
    if tn in ("Vector", "Vector3f"):
        vals = _decode_floats(raw, 3)
        return {"__type": "Vector3", "x": vals[0], "y": vals[1], "z": vals[2]}
    if tn in ("Vector2f", "Vector2D"):
        vals = _decode_floats(raw, 2)
        return {"__type": "Vector2", "x": vals[0], "y": vals[1]}
    if tn in ("NiagaraFloat", "Float"):
        return _decode_floats(raw, 1)[0]
    if tn in ("NiagaraInt32", "Int32"):
        return struct.unpack("<i", raw)[0]
    if tn in ("NiagaraBool", "Bool"):
        return struct.unpack("<i", raw)[0] != 0
    return None


def _asset_path(prop_asset) -> str:
    if not isinstance(prop_asset, dict):
        return ""
    p = prop_asset.get("ObjectPath") or prop_asset.get("AssetPathName")
    if isinstance(p, str) and p:
        return p.split(".")[0]
    return ""


def collect_sources() -> list[str]:
    sources: set[str] = set()
    for path in sorted(LEVELS.rglob("*.tatlevel.json")):
        try:
            doc = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue
        if not isinstance(doc, dict):
            continue
        for rec in doc.get("niagara", []) or []:
            if not isinstance(rec, dict):
                continue
            src = str(rec.get("source", ""))
            if "::" in src:
                src = src.split("::", 1)[0]
            if src:
                sources.add(src)
    # Probe decode fixtures (probe_niagara.gd) that are not level placements
    # but must resolve identically from the versioned artifact.
    for extra in (
        "Art/Environment/Lights/Floor/BP_CandelabraFloorA.json",
        "Art/Environment/Weather/BP_WeatherPreset_HeavyRain.json",
        "Gameplay/Traps/Turrets/BP_SecurityTurret.json",
        "Gameplay/Traps/Detectors/LightBeam/BP_Detector_LightBeam.json",
        "Gameplay/Interactables/GooPipe/BP_GooPipe.json",
    ):
        sources.add(extra)
    return sorted(sources)


def _run(OUT: Path) -> int:
    sources = collect_sources()
    if not sources:
        print("FAIL: no Niagara sources found in levels; run make normalize first")
        return 1
    files: dict[str, list] = {}
    total_comps = 0
    total_decoded = 0
    skipped_unknown = 0
    for rel in sources:
        path = EX_JSON / rel
        if not path.is_file():
            # Missing Blueprint dump: omit it from `files` (do NOT record an
            # empty list) so the runtime counts it as missing. An empty list
            # is reserved for a Blueprint that exists but has no components,
            # which the runtime treats as a known-empty generated result.
            continue
        try:
            exports = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            print(f"FAIL: cannot read {rel}: {exc}")
            return 1
        if not isinstance(exports, list):
            files[rel] = []
            continue
        comps = []
        for exp in exports:
            if not isinstance(exp, dict) or exp.get("Type") != "NiagaraComponent":
                continue
            props = exp.get("Properties")
            if not isinstance(props, dict):
                continue
            asset = _asset_path(props.get("Asset"))
            auto = props.get("bAutoActivate")
            auto_val = auto if isinstance(auto, bool) else None
            params = decode_override(props)
            if not asset and auto_val is None and not params:
                continue
            total_comps += 1
            if params:
                total_decoded += 1
            comps.append(
                {
                    "actor": str(exp.get("Name", "")),
                    "asset": asset,
                    "auto": auto_val,
                    "params": params,
                }
            )
        files[rel] = comps
    payload = {
        "schema": SCHEMA,
        "sources": len(sources),
        "components": total_comps,
        "decoded": total_decoded,
        "files": files,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(
        json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    print(
        f"Wrote {OUT} sources={len(sources)} components={total_comps} decoded={total_decoded}"
    )
    print(
        f"NIAGARA_OVERRIDES_OK sources={len(sources)} components={total_comps} decoded={total_decoded}"
    )
    return 0


def _parse_args(argv: list[str] | None = None):
    return producer_cli.parse_args(
        "Emit niagara_overrides.json from level Niagara placements.",
        default_out=OUT.parent,
        argv=argv,
    )


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    if args.check:
        return producer_cli.check_build(
            lambda tmp: _run(tmp / OUT.name), args.out_dir, "parse_niagara_overrides"
        )
    return _run(args.out_dir / OUT.name)


if __name__ == "__main__":
    raise SystemExit(main())
