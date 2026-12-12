#!/usr/bin/env python3
"""
Parse UE5 TAT Niagara systems into Godot-friendly structured VFX data.

Reads every extracted `NS_*.json`/`NE_*.json` under `extracted/json/`
(A1-L5-10: the 2 `NE_*` dumps carry `NiagaraSystem` exports — standalone
emitters the consumer doc at `niagara_library.gd` already names) and
writes:
  - `game/data/generated/vfx/systems.json`: one entry per system with
    emitters, renderers (with sprite textures resolved via materials.json),
    compiled variable names/types, exposed parameter names, curve LUT counts,
    referenced meshes/textures, and a `complexity` classification.
  - `game/data/generated/vfx/catalogue.md`: per-system renderer/material/class
    table for art review.

No numbers are invented: fields absent from the source JSON become null.
Niagara compiled graphs are NOT translated. Exposed-parameter defaults are
decoded from the plainly structured `ExposedParameters` store
(`SortedParameterOffsets` = byte offset/name/type per parameter,
`ParameterData` = little-endian byte list) for the plain scalar/vector
types in ``PLAIN_PARAM_TYPES``; reference/data-interface types (Object,
MaterialInterface, Texture, StaticMesh, NiagaraDataInterface*) occupy no
ParameterData bytes and are recorded with ``default`` null /
``default_decoded`` false, never invented. Measured census (122 systems =
120 NS_ + 2 NE_, A1-L5-10; live evidence: extracted/json NS=120/NE=2,
game/data/generated/vfx/systems.json system_count=122):
295 offset entries: 277 decoded, 18 reference-typed undecodable.
"""

import json
import struct
from collections import Counter
from pathlib import Path

import producer_cli

ROOT = Path(__file__).resolve().parent.parent
EX_ROOT = ROOT / "extracted" / "json"
MATERIALS_JSON = ROOT / "game" / "data" / "generated" / "materials.json"
OUT_DIR = ROOT / "game" / "data" / "generated" / "vfx"

# Heuristic cutoffs for the `graph_heavy` class. Deduped per-system counts
# across the 122 systems (120 NS_ + 2 NE_): scripts range 2-48 (bulk <= 16), LUTs range 0-586
# (bulk <= 62). Cutoffs sit above the bulk at roughly the top decile.
GRAPH_HEAVY_MIN_SCRIPTS = 18
GRAPH_HEAVY_MIN_LUTS = 72

LUT_TYPES = {
    "NiagaraDataInterfaceCurve": "curve",
    "NiagaraDataInterfaceVectorCurve": "vector",
    "NiagaraDataInterfaceVector2DCurve": "vector2d",
    "NiagaraDataInterfaceColorCurve": "color",
}

NON_SPRITE_RENDERERS = {
    "NiagaraMeshRendererProperties",
    "NiagaraRibbonRendererProperties",
    "NiagaraLightRendererProperties",
    "NiagaraDecalRendererProperties",
    "NiagaraComponentRendererProperties",
}

RENDERER_KIND = {
    "NiagaraSpriteRendererProperties": "sprite",
    "NiagaraMeshRendererProperties": "mesh",
    "NiagaraRibbonRendererProperties": "ribbon",
    "NiagaraLightRendererProperties": "light",
    "NiagaraDecalRendererProperties": "decal",
    "NiagaraComponentRendererProperties": "component",
}

# Preferred materials.json texture slot for a sprite texture, in order.
TEX_PREFERENCE = ("opacity", "albedo", "emissive", "normal", "orm")

# Plain exposed-parameter types whose ParameterData layout is a fixed-size
# little-endian scalar/vector at the SortedParameterOffsets byte offset.
# Sizes are pinned by the census: every one of the 295 offset entries at
# the measured tree (287 NS_ + 8 NE_) either matches one of these sizes exactly or is a
# zero-byte reference/data-interface type (18 entries). A plain type at a
# duplicated offset (two plain types sharing one offset) is NOT decoded:
# the bytes cannot be attributed to both.
PLAIN_PARAM_TYPES = {
    "NiagaraFloat": ("float", 4),
    "NiagaraInt32": ("int", 4),
    "NiagaraBool": ("bool", 4),
    "Vector2f": ("vec", 8),
    "Vector3f": ("vec", 12),
    "NiagaraPosition": ("vec", 12),
    "Vector4f": ("vec", 16),
    "LinearColor": ("vec", 16),
}


def _decode_plain_default(kind, raw: bytes):
    if kind == "float":
        return round(struct.unpack("<f", raw)[0], 6)
    if kind == "int":
        return struct.unpack("<i", raw)[0]
    if kind == "bool":
        return struct.unpack("<i", raw)[0] != 0
    return [
        round(struct.unpack_from("<f", raw, i)[0], 6) for i in range(0, len(raw) - 3, 4)
    ]


def _exposed_defaults(exposed):
    """Decode ExposedParameters defaults.

    Returns ``(by_name, summary)`` where ``by_name[name] = (decoded, value)``
    keyed by the full offset-entry name (``User.X``) and ``summary`` counts
    offset entries as ``{"decoded": n, "undecodable": m}``. Reference and
    data-interface types, truncated entries, and plain types sharing an
    offset with another plain type are undecodable (value ``None``).
    A reference type sharing offset 0 with a plain type does not block the
    plain type: references occupy no ParameterData bytes (measured: the
    NS_Firefly_Target MaterialInterface entries at offsets 0/1).
    """
    pd = exposed.get("ParameterData") or []
    if not isinstance(pd, list) or not all(
        isinstance(b, int) and 0 <= b <= 255 for b in pd
    ):
        pd = []
    raw = bytes(pd)
    offsets = exposed.get("SortedParameterOffsets") or []
    plain_offset_counts = Counter()
    parsed = []
    for entry in offsets:
        if not isinstance(entry, dict):
            continue
        name = entry.get("Name")
        type_name = _type_name(entry.get("TypeDef"))
        offset = entry.get("Offset")
        parsed.append((name, type_name, offset))
        if type_name in PLAIN_PARAM_TYPES and isinstance(offset, int):
            plain_offset_counts[offset] += 1
    by_name = {}
    decoded = undecodable = 0
    for name, type_name, offset in parsed:
        if not isinstance(name, str) or not name:
            continue
        spec = PLAIN_PARAM_TYPES.get(type_name)
        if (
            spec is None
            or not isinstance(offset, int)
            or plain_offset_counts[offset] > 1
            or offset < 0
            or offset + spec[1] > len(raw)
        ):
            by_name[name] = (False, None)
            undecodable += 1
            continue
        kind, size = spec
        by_name[name] = (True, _decode_plain_default(kind, raw[offset : offset + size]))
        decoded += 1
    return by_name, {"decoded": decoded, "undecodable": undecodable}


def _ref_path(v):
    """UE object reference dict -> asset path without subobject suffix, or None."""
    if isinstance(v, dict):
        p = v.get("ObjectPath") or v.get("AssetPathName")
        if isinstance(p, str) and p:
            return p.split(".")[0]
    return None


def _type_name(typedef):
    """Niagara TypeDef dict -> short class name (e.g. Class'NiagaraFloat' -> NiagaraFloat)."""
    if not isinstance(typedef, dict):
        return None
    cls = (typedef.get("ClassStructOrEnum") or {}).get("ObjectName")
    if isinstance(cls, str) and "'" in cls:
        return cls.split("'")[1]
    return cls


def _dedupe(exports):
    """The extractor emits some exports twice (identical Type/Name/Outer);
    dedupe those, but keep same-named exports that belong to different
    emitters (distinguished by Outer) — they carry different materials."""
    seen = set()
    out = []
    for e in exports:
        key = (e.get("Type"), e.get("Name"), (e.get("Outer") or {}).get("ObjectName"))
        if key in seen:
            continue
        seen.add(key)
        out.append(e)
    return out


def _resolve_sprite_texture(material_path, materials):
    """UE material path -> (texture, slot, resolved) via materials.json.

    Returns (None, None, False) for engine-default materials and paths with
    no materials.json entry; (None, None, True) when the material resolves
    but carries no texture (procedural/unlit materials).
    """
    if not material_path:
        return None, None, False
    if material_path.startswith("/Niagara/"):
        return None, None, False
    entry = materials.get(material_path)
    if entry is None:
        return None, None, False
    texs = entry.get("texs") or {}
    for slot in TEX_PREFERENCE:
        if texs.get(slot):
            return texs[slot], slot, True
    for slot in sorted(texs):
        if texs[slot]:
            return texs[slot], slot, True
    return None, None, True


def _parse_renderer(export, materials):
    props = export.get("Properties") or {}
    kind = RENDERER_KIND[export.get("Type")]
    rec = {"type": kind, "export": export.get("Name"), "material": None}
    if kind in ("sprite", "ribbon", "decal"):
        mat = _ref_path(props.get("Material"))
        rec["material"] = mat
        tex, slot, resolved = _resolve_sprite_texture(mat, materials)
        rec["sprite_texture"] = tex
        rec["texture_slot"] = slot
        rec["material_resolved"] = resolved
    if kind == "sprite":
        rec["alignment"] = props.get("Alignment")
        rec["facing_mode"] = props.get("FacingMode")
        rec["subimage_blend"] = props.get("bSubImageBlend")
    if kind == "mesh":
        meshes = []
        for m in props.get("Meshes", []) or []:
            meshes.append(
                {
                    "mesh": _ref_path((m or {}).get("Mesh")),
                    "lod_mode": (m or {}).get("LODMode"),
                    "scale": (m or {}).get("Scale"),
                }
            )
        rec["meshes"] = meshes
        rec["override_materials"] = [
            _ref_path((om or {}).get("ExplicitMat"))
            for om in props.get("OverrideMaterials", []) or []
        ]
        rec["facing_mode"] = props.get("FacingMode")
        for om_path in rec["override_materials"]:
            tex, slot, resolved = _resolve_sprite_texture(om_path, materials)
            if tex and not rec.get("sprite_texture"):
                rec["sprite_texture"] = tex
                rec["texture_slot"] = slot
        rec["override_materials_resolved"] = [
            (p in materials) if p else False for p in rec["override_materials"]
        ]
    if kind == "ribbon":
        uv0 = props.get("UV0Settings") or {}
        rec["uv_distribution"] = uv0.get("DistributionMode")
    if kind == "light":
        rec["color_add"] = props.get("ColorAdd")
    return rec


def _net_cull_distances(ex_root):
    """NET_* effect type -> authored cull distance in metres (or None).

    Reads SystemScalabilitySettings.Settings[*].MaxDistance (UE centimetres)
    for settings with bCullByDistance true. The FIRST such setting wins
    (NET_MagicMarker_Footsteps authors a 500/1500/3000 ladder — recorded in
    full as ``cull_distance_ladder_m``; the first rung is the near cull).
    NET_Fireplace authors bCullByDistance=false everywhere -> None (no
    distance culling authored). Never invented: absent NET dump -> absent key.
    """
    out = {}
    if not ex_root.is_dir():
        return out
    for path in sorted(ex_root.rglob("NET_*.json")):
        try:
            exports = json.loads(path.read_text())
        except (OSError, ValueError):
            continue
        for e in exports:
            if e.get("Type") != "NiagaraEffectType":
                continue
            name = e.get("Name") or ""
            props = e.get("Properties") or {}
            settings = (props.get("SystemScalabilitySettings") or {}).get(
                "Settings"
            ) or []
            ladder_cm = [
                float(s["MaxDistance"])
                for s in settings
                if isinstance(s, dict)
                and s.get("bCullByDistance")
                and isinstance(s.get("MaxDistance"), (int, float))
            ]
            out[name] = {
                "cull_distance_m": (ladder_cm[0] / 100.0) if ladder_cm else None,
                "cull_distance_ladder_m": [v / 100.0 for v in ladder_cm],
                "update_frequency": props.get("UpdateFrequency"),
                "cull_reaction": props.get("CullReaction"),
            }
    return out


def _parse_system(path, materials, net_cull=None):
    exports = _dedupe(json.loads(path.read_text()))
    by_type = {}
    for e in exports:
        by_type.setdefault(e.get("Type"), []).append(e)
    systems = by_type.get("NiagaraSystem", [])
    if not systems:
        return None
    sys_export = systems[0]
    props = sys_export.get("Properties") or {}

    emitters = []
    for h in props.get("EmitterHandles", []) or []:
        vi = h.get("VersionedInstance") or {}
        emitters.append(
            {
                "name": h.get("Name"),
                "id": h.get("ID"),
                "enabled": bool(h.get("bIsEnabled")),
                "mode": h.get("EmitterMode"),
                # Always a same-package subobject (ObjectPath '<pkg>.<N>')
                # or null when the handle is disabled/unresolved.
                "emitter_asset": _ref_path(vi.get("Emitter")),
                "stateless": h.get("StatelessEmitter") is not None,
            }
        )

    renderers = [
        _parse_renderer(e, materials)
        for t, es in by_type.items()
        if t in RENDERER_KIND
        for e in es
    ]

    compiled = (props.get("SystemCompiledData") or {}).get(
        "DataSetCompiledData", {}
    ) or {}
    variables = [
        {"name": v.get("Name"), "type": _type_name(v.get("TypeDef"))}
        for v in compiled.get("Variables", []) or []
    ]

    exposed = props.get("ExposedParameters") or {}
    params = []
    seen_params = set()
    for src in (
        exposed.get("UserParameterRedirects", []) or [],
        exposed.get("SortedParameterOffsets", []) or [],
    ):
        for item in src:
            key = item.get("Key") if "Key" in item else item
            if not isinstance(key, dict):
                continue
            name = key.get("Name")
            if not name or name in seen_params:
                continue
            seen_params.add(name)
            params.append({"name": name, "type": _type_name(key.get("TypeDef"))})
    # Exposed-parameter defaults decoded from ParameterData (see
    # _exposed_defaults): full offset names are "User.X" while redirect
    # keys are short "X", so look up both spellings.
    defaults_by_name, defaults_summary = _exposed_defaults(exposed)
    for p in params:
        hit = defaults_by_name.get(p["name"]) or defaults_by_name.get(
            "User." + p["name"]
        )
        if hit is None:
            p["default"] = None
            p["default_decoded"] = False
        else:
            decoded_flag, value = hit
            p["default"] = value
            p["default_decoded"] = decoded_flag
    exposed_refs = []
    for ref in (exposed.get("UObjects", []) or []) + (
        exposed.get("DataInterfaces", []) or []
    ):
        p = _ref_path(ref)
        # Skip nulls and references to the system's own package (subobjects
        # of the system itself, e.g. embedded data-interface instances).
        if p and p != sys_export.get("Package"):
            exposed_refs.append(p)

    lut_counts = {v: 0 for v in LUT_TYPES.values()}
    lut_names = []
    for ue_type, short in LUT_TYPES.items():
        for e in by_type.get(ue_type, []):
            lut_counts[short] += 1
            lut_names.append(e.get("Name"))
    lut_total = sum(lut_counts.values())

    scripts = by_type.get("NiagaraScript", [])

    vector_fields = sorted(
        {
            p
            for e in by_type.get("NiagaraDataInterfaceVectorField", [])
            for p in [_ref_path((e.get("Properties") or {}).get("Field"))]
            if p
        }
    )
    skeletal = by_type.get("NiagaraDataInterfaceSkeletalMesh", [])
    skeletal_modes = sorted(
        {
            (e.get("Properties") or {}).get("SourceMode")
            for e in skeletal
            if (e.get("Properties") or {}).get("SourceMode")
        }
    )
    skeletal_bones = sorted(
        {
            b
            for e in skeletal
            for b in ((e.get("Properties") or {}).get("FilteredBones") or [])
        }
    )
    texture_params = sorted(
        {
            (
                ((e.get("Properties") or {}).get("TextureUserParameter") or {}).get(
                    "Parameter", {}
                )
            ).get("Name")
            for e in by_type.get("NiagaraDataInterfaceTexture", [])
        }
        - {None, ""}
    )
    other_dis = sorted(
        {
            t
            for t in by_type
            if t.startswith("NiagaraDataInterface")
            and t
            not in set(LUT_TYPES)
            | {
                "NiagaraDataInterfaceSkeletalMesh",
                "NiagaraDataInterfaceVectorField",
                "NiagaraDataInterfaceTexture",
            }
        }
    )

    meshes = sorted(
        {
            m["mesh"]
            for r in renderers
            if r["type"] == "mesh"
            for m in r.get("meshes", [])
            if m["mesh"]
        }
    )
    textures = sorted(
        {r["sprite_texture"] for r in renderers if r.get("sprite_texture")}
    )

    # Loop duration is never a plain number in these dumps: SystemStateData
    # carries only a ParameterBinding named "None", so it is not resolvable.
    loop_resolvable = isinstance(
        ((props.get("SystemStateData") or {}).get("LoopDuration")), (int, float)
    )

    enabled = [e for e in emitters if e["enabled"]]
    renderer_kinds = sorted({r["type"] for r in renderers})
    has_non_sprite = any(
        kind in ("mesh", "ribbon", "light", "decal", "component")
        for kind in renderer_kinds
    )
    has_skeletal = len(skeletal) > 0
    has_vectorfield = len(vector_fields) > 0 or any(
        (e.get("Properties") or {}).get("Field")
        for e in by_type.get("NiagaraDataInterfaceVectorField", [])
    )
    empty_shell = not enabled and not renderers

    reasons = []
    if empty_shell:
        complexity = "sprite_only"
        reasons.append("no enabled emitters and no renderer data (placeholder shell)")
    elif has_non_sprite:
        complexity = "mesh_or_ribbon"
        reasons.append("non-sprite renderer present: %s" % ", ".join(renderer_kinds))
    elif (
        len(scripts) >= GRAPH_HEAVY_MIN_SCRIPTS
        or lut_total >= GRAPH_HEAVY_MIN_LUTS
        or has_skeletal
        or has_vectorfield
    ):
        complexity = "graph_heavy"
        if len(scripts) >= GRAPH_HEAVY_MIN_SCRIPTS:
            reasons.append("%d scripts >= %d" % (len(scripts), GRAPH_HEAVY_MIN_SCRIPTS))
        if lut_total >= GRAPH_HEAVY_MIN_LUTS:
            reasons.append("%d curve LUTs >= %d" % (lut_total, GRAPH_HEAVY_MIN_LUTS))
        if has_skeletal:
            reasons.append("skeletal-mesh dependency")
        if has_vectorfield:
            reasons.append("vector-field dependency")
    else:
        complexity = "sprite_only"
        reasons.append(
            "sprite renderer(s) only, no mesh/ribbon, no skeletal/vector-field deps"
        )

    # NET_* effect type (authored Properties.EffectType) -> cull distance.
    # Absent key stays absent (95/122 systems carry no EffectType); a NET
    # with bCullByDistance=false everywhere yields null (no culling authored).
    effect_path = _ref_path(props.get("EffectType"))
    net_name = effect_path.split("/")[-1].split(".")[0] if effect_path else None
    net_rec = (net_cull or {}).get(net_name) if net_name else None
    # HDR light magnitude: first light renderer's authored ColorAdd verbatim
    # (40000 flat for NS_KnockoutGas/NS_Stamina_Bomb/NS_AVAlarm; null authored
    # for NE_Lightning_Projectile). Runtime surfaces it; no mapping invented.
    light_color_add = None
    for r in renderers:
        if r.get("type") == "light":
            light_color_add = r.get("color_add")
            break

    rel = str(path.relative_to(ROOT))
    folder = str(path.parent.relative_to(EX_ROOT))
    return {
        "name": sys_export.get("Name"),
        "source": rel,
        "folder": folder,
        "package": sys_export.get("Package"),
        "loop_duration": None,
        "loop_resolvable": loop_resolvable,
        "determinism": props.get("bDeterminism"),
        "emitters": emitters,
        "enabled_emitter_count": len(enabled),
        "renderers": renderers,
        "renderer_kinds": renderer_kinds,
        "compiled_variables": variables,
        "compiled_variable_count": len(variables),
        "exposed_parameters": params,
        # ParameterData defaults: plain scalar/vector types decoded
        # (277/295 offset entries at the measured census: 269 NS_ + 8 NE_); reference and
        # data-interface types carry no ParameterData bytes and stay
        # undecodable (18). Per-param values live on exposed_parameters[].
        "parameter_defaults": {
            **defaults_summary,
            "note": "plain types decoded from ParameterData; "
            "reference/data-interface types undecodable (no bytes)",
        },
        "exposed_object_refs": sorted(set(exposed_refs)),
        "curve_luts": {**lut_counts, "total": lut_total},
        "curve_lut_names": sorted(set(lut_names)),
        "script_count": len(scripts),
        "dependencies": {
            "skeletal_mesh": has_skeletal,
            "skeletal_modes": skeletal_modes,
            "skeletal_bones": skeletal_bones,
            "vector_field": has_vectorfield,
            "vector_fields": vector_fields,
            "texture_user_parameters": texture_params,
            "other_data_interfaces": other_dis,
        },
        "referenced_meshes": meshes,
        "referenced_textures": textures,
        "complexity": complexity,
        "complexity_reasons": reasons,
        "empty_shell": empty_shell,
        "effect_type": net_name,
        "cull_distance_m": net_rec["cull_distance_m"] if net_rec else None,
        "cull_distance_ladder_m": (
            net_rec["cull_distance_ladder_m"] if net_rec else []
        ),
        "light_color_add": light_color_add,
    }


def _run(OUT_DIR: Path) -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    # A1-L5-13: guard the materials dependency (was an unhandled traceback
    # on standalone/pre-materials runs).
    if not MATERIALS_JSON.is_file():
        raise SystemExit(
            f"parse_vfx: REFUSING to run without {MATERIALS_JSON} "
            "(missing materials.json); run tools/parse_materials.py first (A1-L5-13)"
        )
    try:
        materials = json.loads(MATERIALS_JSON.read_text())
    except (OSError, ValueError) as exc:
        raise SystemExit(
            f"parse_vfx: cannot read materials.json ({exc}) (A1-L5-13)"
        ) from exc

    # A1-L5-10: NE_*.json dumps (2) carry NiagaraSystem exports like the
    # NS_* sweep; NET_*/NPC_* are effect-type/parameter-collection classes,
    # never systems, and stay outside (cited in the emitted notes).
    files = sorted(EX_ROOT.rglob("NS_*.json")) + sorted(EX_ROOT.rglob("NE_*.json"))
    if not files:
        raise SystemExit("no NS_*.json/NE_*.json found under %s" % EX_ROOT)

    net_cull = _net_cull_distances(EX_ROOT)

    systems = []
    dropped_system_files = []
    for path in files:
        try:
            rec = _parse_system(path, materials, net_cull)
        except (OSError, ValueError, KeyError, TypeError) as exc:
            # FX-PARSE: fail closed -- counted in the emitted census below,
            # never silently dropped. A broken dump must surface as a
            # dropped_system_files entry, not a vanished system.
            print("WARN: cannot parse %s (%s); counted as dropped" % (path, exc))
            dropped_system_files.append(str(path.relative_to(ROOT)))
            continue
        if rec is None:
            print("WARN: no NiagaraSystem export in %s; counted as dropped" % path)
            dropped_system_files.append(str(path.relative_to(ROOT)))
            continue
        systems.append(rec)
    systems.sort(key=lambda s: s["name"])
    print("Parsed %d Niagara systems" % len(systems))

    # P2-5 drift review: the GRAPH_HEAVY cutoffs are constants pinned by the
    # suite (21/72/29), so they are NOT recomputed here. Instead each run
    # prints the live p90 of the bulk distribution and warns when the bulk
    # has drifted past the constants (re-extract changed the corpus shape).
    def _p90(vals: list) -> float:
        s = sorted(vals)
        return float(s[min(len(s) - 1, int(len(s) * 0.9))]) if s else 0.0

    p90_scripts = _p90([s["script_count"] for s in systems])
    p90_luts = _p90([s["curve_luts"]["total"] for s in systems])
    print(
        "cutoff review: p90 scripts=%.0f (const %d), p90 LUTs=%.0f (const %d)"
        % (p90_scripts, GRAPH_HEAVY_MIN_SCRIPTS, p90_luts, GRAPH_HEAVY_MIN_LUTS)
    )
    if p90_scripts > GRAPH_HEAVY_MIN_SCRIPTS or p90_luts > GRAPH_HEAVY_MIN_LUTS:
        print(
            "WARN: bulk distribution drifted past GRAPH_HEAVY constants; "
            "review cutoffs (suite pins 21/72/29 — update both together)"
        )

    by_class = Counter(s["complexity"] for s in systems)
    by_folder = Counter(s["folder"] for s in systems)

    mat_paths = set()
    for s in systems:
        for r in s["renderers"]:
            if r.get("material"):
                mat_paths.add(r["material"])
            for p in r.get("override_materials", []) or []:
                if p:
                    mat_paths.add(p)
    resolved = sorted(p for p in mat_paths if p in materials)
    missing = sorted(p for p in mat_paths if p not in materials)
    resolved_no_tex = sorted(
        p for p in resolved if not (materials[p].get("texs") or {})
    )
    with_texture = sum(
        1 for s in systems for r in s["renderers"] if r.get("sprite_texture")
    )

    param_decoded = sum(int(s["parameter_defaults"].get("decoded", 0)) for s in systems)
    param_undecodable = sum(
        int(s["parameter_defaults"].get("undecodable", 0)) for s in systems
    )
    data = {
        "generated_by": "tools/parse_vfx.py",
        "system_count": len(systems),
        # FX-PARSE fail-closed census: dump files that produced no system
        # record. Live census is 122 files (120 NS_ + 2 NE_) -> 122 systems,
        # 0 dropped; any future drop is counted here instead of vanishing.
        "dropped_systems": len(dropped_system_files),
        "dropped_system_files": sorted(dropped_system_files),
        "parameter_default_census": {
            "decoded": param_decoded,
            "undecodable": param_undecodable,
            "total": param_decoded + param_undecodable,
        },
        "classes": dict(sorted(by_class.items())),
        "by_folder": dict(sorted(by_folder.items())),
        "material_resolution": {
            "distinct_materials": len(mat_paths),
            "resolved": len(resolved),
            "missing": missing,
            "resolved_without_texture": resolved_no_tex,
            "renderer_entries_with_texture": with_texture,
        },
        "notes": [
            "loop_duration is null for every system: SystemStateData carries "
            "only an unbound ParameterBinding, so no duration is resolvable "
            "from the extracted JSON.",
            "Exposed parameters carry names/types plus decoded defaults for "
            "the plain scalar/vector types (NiagaraFloat/Int32/Bool, "
            "Vector2f/3f/4f, NiagaraPosition, LinearColor) read as "
            "little-endian values at their SortedParameterOffsets byte "
            "offsets in ParameterData; reference/data-interface types "
            "(18 of 295 offset entries) have no ParameterData bytes and "
            "are left undecodable with default null.",
            "Sweep covers NS_*.json and NE_*.json (both carry NiagaraSystem "
            "exports). NET_*.json (NiagaraEffectType, 13 dumps) and NPC_*.json "
            "(NiagaraParameterCollection, 8 dumps) are not systems and stay "
            "outside this producer (A1-L5-10/R-13).",
            "Niagara compiled graphs are not translated; curve LUTs are counted, "
            "not resampled.",
            "complexity sprite_only means convertible to a plain sprite pipeline; "
            "mesh_or_ribbon means a non-sprite renderer (mesh, ribbon, light, "
            "decal or component) is present; graph_heavy means >= %d scripts or "
            ">= %d curve LUTs or a skeletal-mesh/vector-field dependency."
            % (GRAPH_HEAVY_MIN_SCRIPTS, GRAPH_HEAVY_MIN_LUTS),
            "empty_shell systems have no enabled emitters and no renderer data; "
            "they are classed sprite_only (nothing to convert) and flagged.",
        ],
        "systems": systems,
    }
    # A1-L5-24: sort_keys for byte-stable output (renderer order inside
    # records still follows dump export order; keys are now canonical).
    (OUT_DIR / "systems.json").write_text(
        json.dumps(data, indent=2, sort_keys=True) + "\n"
    )
    print("Wrote %s" % (OUT_DIR / "systems.json"))
    print("classes: %s" % ", ".join("%s=%d" % kv for kv in sorted(by_class.items())))
    print(
        "materials: %d distinct, %d resolved, %d missing"
        % (len(mat_paths), len(resolved), len(missing))
    )

    lines = [
        "# VFX catalogue",
        "",
        "Every extracted Niagara system with its renderers, materials and "
        "auto-conversion class. Generated by `tools/parse_vfx.py` — do not edit.",
        "",
        "| System | Folder | Renderers | Material(s) | Sprite texture | Class |",
        "| --- | --- | --- | --- | --- | --- |",
    ]
    for s in systems:
        kinds = ", ".join(s["renderer_kinds"]) if s["renderer_kinds"] else "—"
        mats = sorted(
            {
                m
                for r in s["renderers"]
                for m in ([r.get("material")] + (r.get("override_materials") or []))
                if m
            }
        )
        mat_cell = "<br>".join(m.split("/")[-1] for m in mats) if mats else "—"
        texs = sorted(
            {r["sprite_texture"] for r in s["renderers"] if r.get("sprite_texture")}
        )
        tex_cell = "<br>".join(t.split("/")[-1] for t in texs) if texs else "—"
        lines.append(
            "| %s | %s | %s | %s | %s | %s |"
            % (s["name"], s["folder"], kinds, mat_cell, tex_cell, s["complexity"])
        )
    (OUT_DIR / "catalogue.md").write_text("\n".join(lines) + "\n")
    print("Wrote %s" % (OUT_DIR / "catalogue.md"))
    return 0


def _parse_args(argv: list[str] | None = None):
    return producer_cli.parse_args(
        "Emit vfx/systems.json + catalogue.md from Niagara dumps.",
        default_out=OUT_DIR,
        argv=argv,
    )


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    if args.check:
        return producer_cli.check_build(_run, args.out_dir, "parse_vfx")
    return _run(args.out_dir)


if __name__ == "__main__":
    raise SystemExit(main())
