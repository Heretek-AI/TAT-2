#!/usr/bin/env python3
"""Build game/data/generated/materials.json from extracted material JSONs and PNGs.

Material assets are discovered by name (``MI_*``/``M_*``, ``*_MI``/``*_MI8``)
and by path (``MaterialLibrary``/``Developers``), then accepted only when the
dump's ``Type`` is ``Material``, ``MaterialInstanceConstant`` or
``MaterialInstance``.

UE -> Godot (StandardMaterial3D) parameter mapping used here and in
``game/src/core/level_loader.gd::get_material_for_ue()``:

- Scalar ``Roughness`` (fallbacks: ``FlatRoughness``, average of
  ``Roughness Low``/``Roughness High``, average of ``RoughnessMin``/
  ``RoughnessMax``) -> ``roughness``, clamped to 0..1.
- Scalar ``Metallic`` (fallbacks: ``Metalness``, ``FlatMetallic``,
  average of ``MetallicMin``/``MetallicMax``) -> ``metallic``, clamped.
- Scalar ``Specular`` (fallback ``Spec``) -> ``metallic_specular``, clamped.
- Vector ``EmissiveColor`` (fallbacks ``Emissive``, ``EmissiveTint``,
  ``EmisColor``) -> ``emission`` colour; multiplied in energy by the first
  present emissive scalar (``EmissiveStrength``, ``EmissiveIntensity``,
  ``EmissiveMultiplier``, ``EmissiveMultiply``, ``EmisMultiply``,
  ``EmissiveMult``, ``EmissivePower``, ``EmissiveBrightness``,
  ``EmissiveBrillance``).
- ``TwoSided`` (top level or ``BasePropertyOverrides.TwoSided``) ->
  ``cull_mode = CULL_DISABLED``.
- Albedo: an MI that would inherit the master's painterly ``T_PaintStrokesD``
  fallback instead binds its own authored ``Diffuse`` cache reference (when the
  cached Normal agrees) or the ``_D`` companion of its normal/ORM family
  (``T_BrickNewClean_N`` -> ``T_BrickNewClean_D``). Carpet/rug brush-layer
  materials and ``MI_AppleInterior`` are allowlisted as genuinely painterly.
  Long-form base-colour stems (``_base_color``/``_basecolor``/``_albedo``/
  ``_diffuse``/``_color`` + optional digits) count as albedo only where the
  material itself references them, never in the generic guess pool.
- ``BaseColorOpacity`` / ``BaseColorOpacity Map`` is the authored packed base
  colour (RGB) + opacity (alpha) map of the character masters and is bound as
  albedo, not as an opacity mask. ``Source Color Texture`` is the master's
  colour default and is used only when the record authors no albedo of its own
  (PantsC: Pants_D wins over the inherited male ``T_Civ_M_01_Top_D``).
- A material that only authors an emissive colour (no albedo slot of its own)
  does not get a fallback-ranked albedo guess: the tier is dropped to ``none``.
- ``BasePropertyOverrides`` blend/shading/two-sided values are honoured unless
  their ``bOverride_*`` flag is explicitly false; the two forms are never both
  present in one record.
- ``BlendMode`` (top level, else ``BasePropertyOverrides.BlendMode``) ->
  ``TRANSPARENCY_ALPHA`` when it contains ``Translucent`` or
  ``AlphaComposite``; ``BLEND_Masked`` -> ``TRANSPARENCY_ALPHA_SCISSOR`` with
  ``alpha_scissor_threshold`` from ``BasePropertyOverrides`` /
  ``OpacityMaskClipValue`` (default 0.5). ``BasePropertyOverrides`` is honoured
  only when its ``bOverride_BlendMode`` flag is absent or true (T08 FIX 1).
- ``PhysMaterial`` name is stored for debugging; Godot has no equivalent.
- NOT mapped (kept in the JSON for future work): shading model
  (``MSM_Unlit`` etc. would map to ``SHADING_MODE_UNSHADED`` but current
  art direction relies on shaded+emission materials), ``Opacity`` scalars
  (layer-paint opacities, not alpha), ``Spec``ular colour vectors,
  ``Refraction``/``RefractionDepthBias`` (Godot screen-space refraction is a
  separate pipeline), rain/puddle/grunge/noise/tiling switches and scalars
  (weathering system, no Godot equivalent), mask/channel selector vectors.
"""

import json
import re
import struct
from pathlib import Path

import producer_cli

ROOT = Path(__file__).resolve().parent.parent
EX_JSON = ROOT / "extracted" / "json"
EX_ASSETS = ROOT / "extracted" / "assets"
OUT = ROOT / "game" / "data" / "generated" / "materials.json"
OUT_MESH_MATS = ROOT / "game" / "data" / "generated" / "mesh_materials.json"
OUT_PROV = ROOT / "game" / "data" / "generated" / "mesh_materials_provenance.json"

# Parser-coverage accounting (#287): authored param names that this producer
# does not classify are recorded here and written to
# game/data/generated/parser_coverage/parse_materials.json.
COVERAGE: dict = {}
_CURRENT_MATERIAL: str = ""


def _record_coverage(param: str, asset: str, slot_hint: str) -> None:
    if not param:
        return
    entry = COVERAGE.get(param)
    if entry is None:
        COVERAGE[param] = {
            "param": param,
            "occurrences": 1,
            "example_asset": asset,
            "slot_hint": slot_hint,
        }
    else:
        entry["occurrences"] += 1


_CHUNK_JSON = 0x4E4F534A
_CHUNK_BIN = 0x004E4942
_GLTF_COMPONENT = {5121: ("<B", 1), 5123: ("<H", 2), 5125: ("<I", 4)}


def _short_mat_name(value: str) -> str:
    return str(value).replace("\\", "/").rsplit("/", 1)[-1].split(".")[0]


def build_tex_by_stem(ex_assets: Path) -> dict:
    """stem.lower() -> res:// path for every PNG under ex_assets.

    A1-L1-04: scan is sorted() so first-wins on colliding stems (80 live)
    is lexicographic and checkout-independent, not filesystem-order.
    """
    tex_by_stem = {}
    for png in sorted(ex_assets.rglob("*.png")):
        rel = png.relative_to(ex_assets)
        s = str(rel)
        res = (
            ("res://assets/ue/Content/" + s[len("TAT/Content/") :])
            if s.startswith("TAT/Content/")
            else ("res://assets/ue/Raw/" + s)
        )
        tex_by_stem.setdefault(png.stem.lower(), res)
    return tex_by_stem


def _norm_mat_name(value: str) -> str:
    name = _short_mat_name(value).lower()
    while "." in name and name.rsplit(".", 1)[-1].isdigit():
        name = name.rsplit(".", 1)[0]
    return name


def _resolve_glb_slot_materials(
    glb_names: list, sidecar_paths_by_name: dict, sidecar_index: dict
) -> list:
    """Map each GLB primitive material name to its authored sidecar path.

    glTF flattens a material reference to its leaf name, so two authored
    materials that share a leaf but live in different folders arrive on the
    primitives as identical names. SK_VistaraDiamond is the canonical case:
    slot 0 is ThirdParty/GemShader/Materials/MI_VistaraDiamond (gem) and slot 1
    is Art/Gameplay/Gear/VistaraDiamond/MI_VistaraDiamond (tongs). A name-keyed
    index keeps only the first path, so the second primitive re-bound the gem
    and the authored tongs slot was shadowed (A2-WHITE saw the same collapse
    on s1). Consume same-name authored paths in slot order so ordinal identity
    survives the flattening; unique names keep the previous single-path map.
    """
    cursor: dict = {}
    resolved: list = []
    for gname in glb_names:
        key = _norm_mat_name(gname)
        candidates = sidecar_paths_by_name.get(key) or []
        idx = cursor.get(key, 0)
        if idx < len(candidates):
            resolved.append(candidates[idx])
            cursor[key] = idx + 1
        else:
            resolved.append(sidecar_index.get(key, ""))
    return resolved


def _find_glb_for_ue_mesh(ue_mesh: str):
    if not ue_mesh.startswith("/Game/"):
        return None
    rel = ue_mesh[len("/Game/") :]
    candidates = [
        ROOT / "game" / "assets" / "ue" / "Content" / (rel + ".glb"),
        ROOT / "game" / "assets" / "ue" / "Raw" / "TAT" / "Content" / (rel + ".glb"),
        ROOT / "extracted" / "assets" / "TAT" / "Content" / (rel + ".glb"),
        # P1-1: Engine carriers (BasicShapes/EngineMaterials) ship outside
        # TAT/Content; the Raw mirror (game/assets/ue/Raw -> extracted/assets)
        # resolves them at runtime, so order by their real GLB here.
        ROOT / "extracted" / "assets" / (rel + ".glb"),
    ]
    for c in candidates:
        if c.is_file():
            return c
    return None


def _glb_primitive_material_names(glb_path):
    """GLB primitive material names in primitive order, degenerate filtered.

    Parses the 12-byte GLB header plus JSON chunk, mapping
    primitives[].material -> materials[].name per mesh. Primitives Godot
    drops (fewer than 3 distinct indices or 0 triangles) are filtered so the
    emitted count matches the imported ArrayMesh surface count. Returns None
    when the GLB is missing or unparseable so the caller falls back to
    sidecar order.

    P1-4: also returns a detail dict so the provenance sidecar can mark
    every entry with its slot_order_source plus how many authored
    primitives were filtered (previously invisible slot loss).
    Returns (names_or_None, detail: dict).
    """
    if glb_path is None:
        return None, {
            "glb_found": False,
            "authored_primitives": 0,
            "degenerate_filtered": 0,
        }
    try:
        raw = glb_path.read_bytes()
    except OSError:
        return None, {
            "glb_found": False,
            "authored_primitives": 0,
            "degenerate_filtered": 0,
        }
    try:
        if len(raw) < 12:
            return None, {
                "glb_found": True,
                "authored_primitives": 0,
                "degenerate_filtered": 0,
                "glb_parse_error": True,
            }
        magic, _version, _declared = struct.unpack_from("<4sII", raw, 0)
        if magic != b"glTF":
            return None, {
                "glb_found": True,
                "authored_primitives": 0,
                "degenerate_filtered": 0,
                "glb_parse_error": True,
            }
        off = 12
        json_chunk = None
        bin_chunk = b""
        while off + 8 <= len(raw):
            clen, ctype = struct.unpack_from("<II", raw, off)
            off += 8
            chunk = raw[off : off + clen]
            if len(chunk) != clen:
                return None, {
                    "glb_found": True,
                    "authored_primitives": 0,
                    "degenerate_filtered": 0,
                    "glb_parse_error": True,
                }
            if ctype == _CHUNK_JSON and json_chunk is None:
                json_chunk = chunk
            elif ctype == _CHUNK_BIN and len(bin_chunk) == 0:
                bin_chunk = chunk
            off += clen
        if json_chunk is None:
            return None, {
                "glb_found": True,
                "authored_primitives": 0,
                "degenerate_filtered": 0,
                "glb_parse_error": True,
            }
        gltf = json.loads(json_chunk.rstrip(b" \t\r\n\0").decode("utf-8"))
        materials = gltf.get("materials") or []
        mat_names = [
            (m.get("name") if isinstance(m, dict) else "") or f"material_{i}"
            for i, m in enumerate(materials)
        ]
        accessors = gltf.get("accessors") or []
        buffer_views = gltf.get("bufferViews") or []

        def _is_degenerate(prim: dict) -> bool:
            try:
                mode = int(prim.get("mode", 4))
                attrs = prim.get("attributes") or {}
                pos_acc = attrs.get("POSITION")
                vert_count = None
                if pos_acc is not None:
                    try:
                        vert_count = int(accessors[int(pos_acc)]["count"])
                    except (ValueError, TypeError, IndexError, KeyError):
                        vert_count = None
                if "indices" in prim:
                    try:
                        acc = accessors[int(prim["indices"])]
                    except (ValueError, TypeError, IndexError):
                        return False
                    if acc.get("sparse"):
                        return False
                    try:
                        count = int(acc["count"])
                    except (ValueError, TypeError, KeyError):
                        return False
                    if count <= 0:
                        return True
                    bv_index = acc.get("bufferView")
                    if bv_index is None:
                        return True
                    try:
                        ctype = int(acc["componentType"])
                    except (ValueError, TypeError):
                        return False
                    if ctype not in _GLTF_COMPONENT:
                        return False
                    fmt, elem = _GLTF_COMPONENT[ctype]
                    try:
                        view = buffer_views[int(bv_index)]
                    except (TypeError, IndexError):
                        return False
                    base = int(view.get("byteOffset", 0)) + int(
                        acc.get("byteOffset", 0)
                    )
                    stride = int(view.get("byteStride", elem))
                    end = base + (count - 1) * stride + elem if count else base
                    if end > len(bin_chunk):
                        return False
                    seen = set()
                    for i in range(count):
                        v = struct.unpack_from(fmt, bin_chunk, base + i * stride)[0]
                        seen.add(v)
                        if len(seen) >= 3:
                            break
                    distinct = len(seen)
                    # Full distinct set when fewer than 3 found early is
                    # already complete; otherwise at least 3 exist.
                    if distinct < 3:
                        full = set()
                        for i in range(count):
                            full.add(
                                struct.unpack_from(fmt, bin_chunk, base + i * stride)[0]
                            )
                        distinct = len(full)
                    if mode == 4:
                        triangles = count // 3
                    elif mode in (5, 6):
                        triangles = max(0, count - 2)
                    else:
                        triangles = count
                    return distinct < 3 or triangles == 0
                else:
                    if vert_count is None:
                        return True
                    if mode == 4:
                        triangles = vert_count // 3
                    elif mode in (5, 6):
                        triangles = max(0, vert_count - 2)
                    else:
                        triangles = vert_count
                    return vert_count < 3 or triangles == 0
            except (ValueError, TypeError, KeyError, IndexError, struct.error):
                return False

        names: list = []
        degenerate_filtered: int = 0
        authored_primitives: int = 0
        meshes = gltf.get("meshes") or []
        if not meshes:
            return None, {
                "glb_found": True,
                "authored_primitives": 0,
                "degenerate_filtered": 0,
            }
        for mesh in meshes:
            prims = (mesh.get("primitives") if isinstance(mesh, dict) else None) or []
            for prim in prims:
                if not isinstance(prim, dict):
                    continue
                authored_primitives += 1
                if _is_degenerate(prim):
                    degenerate_filtered += 1
                    continue
                mat_idx = prim.get("material")
                if mat_idx is None:
                    continue
                try:
                    idx = int(mat_idx)
                except (ValueError, TypeError):
                    continue
                if 0 <= idx < len(mat_names):
                    names.append(mat_names[idx])
                else:
                    names.append("")
        detail = {
            "glb_found": True,
            "authored_primitives": authored_primitives,
            "degenerate_filtered": degenerate_filtered,
        }
        if not names:
            return None, detail
        return names, detail
    except (ValueError, TypeError, KeyError, IndexError, struct.error, OverflowError):
        return None, {
            "glb_found": True,
            "authored_primitives": 0,
            "degenerate_filtered": 0,
            "glb_parse_error": True,
        }


def ue_to_res_png(obj_path: str) -> str:
    if not obj_path or not isinstance(obj_path, str):
        return ""
    clean = obj_path.split(".")[0]
    clean = clean.removeprefix("/Game/")
    # Engine packages live under Engine/Content/... on disk; UE object paths
    # omit Content (e.g. /Engine/EngineMaterials/T_Default_Material_Grid_M).
    if clean.startswith("/Engine/"):
        clean = "Engine/Content/" + clean[len("/Engine/") :]
    if (EX_ASSETS / (clean + ".png")).exists():
        return "res://assets/ue/Raw/" + clean + ".png"
    if (EX_ASSETS / "TAT" / "Content" / (clean + ".png")).exists():
        return "res://assets/ue/Content/" + clean + ".png"
    return ""


DIFFUSE_SUFFIXES = ("_d", "_da", "_bc", "_bco", "_c", "_alb", "_basecolor", "_diffuse")

MATERIAL_TYPES = ("Material", "MaterialInstanceConstant", "MaterialInstance")

# Strong family words anchor a candidate even when its stem is named differently
# (e.g. /Glass/WindowPanel_D belongs to the glass family).
STRONG_FAMILIES = (
    "glass",
    "metal",
    "brass",
    "bronze",
    "iron",
    "steel",
    "wood",
    "plank",
    "board",
    "stone",
    "rock",
    "marble",
    "plaster",
    "ceramic",
    "brick",
    "fabric",
    "roof",
)

# Material-package categories used when no strong family word applies.
PATH_CATEGORIES = (
    "Wood",
    "Stone",
    "Metal",
    "Plaster",
    "Brick",
    "Roof",
    "Glass",
    "Fabric",
    "Character",
)


def _is_material_candidate(jf: Path) -> bool:
    """Cheap pre-filter so huge level JSONs are never parsed as materials."""
    name = jf.stem
    if name.startswith(("MI_", "M_")):
        return True
    if name.endswith(("_MI", "_MI8")):
        return True
    return "MaterialLibrary" in str(jf.parent) or "Developers" in str(jf.parent)


def _is_ui_or_map_stem(low: str) -> bool:
    """UI/map art must never dress 3D geometry."""
    return (
        "mapbuilding" in low
        or low.startswith("t_map")
        or "poster" in low
        or "icon" in low
        or "glyph" in low
        or "logo" in low
        or "ui_" in low
        or "hud_" in low
    )


def _is_eye_stem(low: str) -> bool:
    return low.startswith("t_eye")


def _is_character_context(mat_name: str, pkg: str) -> bool:
    return (
        "/character/" in pkg.lower()
        or "eyelibrary" in pkg.lower()
        or "eye" in mat_name.lower()
    )


def _family_words(mat_name: str) -> list:
    low: str = mat_name.lower()
    return [w for w in STRONG_FAMILIES if w in low]


def _path_category(pkg: str) -> str:
    parts = {p.lower() for p in pkg.split("/")}
    for cat in PATH_CATEGORIES:
        if cat.lower() in parts:
            return cat
    return ""


def _candidate_score(
    res_path: str, tokens: list, family_words: list, path_category: str
) -> tuple:
    """Comparable (family_hit, path_hit, token_score, -stem_len).

    ``family_hit`` and ``path_hit`` inspect the full res path so a texture's
    folder (``/Glass/``) anchors it even when its stem has no family word.
    """
    stem: str = Path(res_path).stem.lower()
    hay: str = res_path.lower()
    family_hit: int = 1 if any(w in hay for w in family_words) else 0
    path_hit: int = 1 if path_category and path_category.lower() in hay else 0
    token_score: int = sum(len(tok) for tok in tokens if tok in stem)
    return (family_hit, path_hit, token_score, -len(stem))


# Long-form base-colour suffixes the third-party (Stylized Forest 2) and
# shipped VFX families use instead of the _D/_BC short forms:
# T_sf2_birch_bark_base_color2, T_sf2_plants_base_color, T_Goo_Decal_BaseColor1,
# SimpleCobweb_Color. Only these six extracted stems newly qualify (T08 FIX 3);
# every one is a colour map, not a mask.
_LONG_ALBEDO_SUFFIX = re.compile(r"_(base_color|basecolor|albedo|diffuse|color)\d*$")


def _is_albedo_stem(
    low: str, allow_ui_map: bool = False, allow_long_form: bool = True
) -> bool:
    # Numbered diffuse variants (T_Plaster_D04, T_Wood_BC2) are authored
    # albedo textures; the old endswith("-D") test dropped them.
    if not (
        low.endswith(DIFFUSE_SUFFIXES)
        or re.search(r"_(d|da|bc|bco|c|alb)\d+$", low)
        or (allow_long_form and _LONG_ALBEDO_SUFFIX.search(low))
    ):
        return False
    if not allow_ui_map and _is_ui_or_map_stem(low):
        return False
    if low.endswith(("_ma", "_mask", "_ao", "_e")):
        return False
    return not any(
        k in low
        for k in ("paintstroke", "grunge", "noise", "default", "black", "white")
    )


def _best_albedo_candidate(
    res_paths,
    tokens: list,
    family_words: list,
    path_category: str,
    is_character: bool,
    allow_unsignalled: bool = False,
    allow_ui_map: bool = False,
    allow_long_form: bool = True,
) -> str:
    needs_anchor: bool = bool(family_words) or (
        path_category != "" and path_category != "Character"
    )
    best: str = ""
    best_score: tuple | None = None
    for res in res_paths:
        low: str = Path(res).stem.lower()
        if not _is_albedo_stem(low, allow_ui_map, allow_long_form):
            continue
        if _is_eye_stem(low) and not is_character:
            continue
        score: tuple = _candidate_score(res, tokens, family_words, path_category)
        if not allow_unsignalled:
            if score[0] == 0 and score[1] == 0 and score[2] <= 0:
                continue
            # F2: a categorised material must not borrow a cross-category
            # texture; leave it untextured instead of inventing a binding.
            if needs_anchor and score[0] == 0 and score[1] == 0:
                continue
        if best_score is None or score > best_score:
            best = res
            best_score = score
    return best


def _best_texture_candidate(
    res_paths,
    suffixes: tuple,
    tokens: list,
    family_words: list,
    path_category: str,
    is_character: bool,
    allow_ui_map: bool = False,
) -> str:
    """Best normal/ORM candidate, falling back to the first when unsignalled."""
    first: str = ""
    best: str = ""
    best_score: tuple | None = None
    for res in res_paths:
        low: str = Path(res).stem.lower()
        if not low.endswith(suffixes):
            continue
        if not allow_ui_map and _is_ui_or_map_stem(low):
            continue
        if _is_eye_stem(low) and not is_character:
            continue
        if first == "":
            first = res
        score: tuple = _candidate_score(res, tokens, family_words, path_category)
        if score[0] == 0 and score[1] == 0 and score[2] <= 0:
            continue
        if best_score is None or score > best_score:
            best = res
            best_score = score
    return best if best != "" else first


# Category -> candidate texture stems (lowercase, verified against extracted Raw set).
CATEGORY_FALLBACK_STEMS = {
    "brick": [
        "t_civicbricka_d",
        "t_oldbricksa_d",
        "t_oldbricksb_d",
        "t_brickgrounda_d",
        "t_roadbricksa_d",
    ],
    "stone": [
        "t_wallstonea_d",
        "t_civicstonea_d",
        "t_modularstonea_d",
        "t_stonewalld_da",
        "t_granitefloora_d",
    ],
    "wood": [
        "t_woodfloora_d",
        "t_manorwood_d",
        "t_woodboardsa_d",
        "t_woodvarnisha_d",
        "t_manorpanels_d",
    ],
    "plaster": [
        "t_plaster_d",
        "t_plastera_bco",
        "t_plasterb_d",
        "t_plasterc_d",
        "t_ceilingplaster_da",
    ],
    "roof": [
        "t_roofslatea_d",
        "t_roofslatee_d",
        "t_roofbitumena_da",
        "t_roofslatec_da",
    ],
    "metal": [
        "t_trimmetala_d",
        "t_metalstripsa_bco",
        "t_basicmetalsurfacetrimA_d".lower(),
        "t_metaltilepipes_d",
        "t_grate_d",
    ],
    "dirt": [
        "t_grounddirta_d",
        "t_grounddirta_bco",
        "t_grounddirtb_d",
        "t_dirtmossa_bc",
    ],
}


def _canon_blend_mode(value) -> str:
    """Canonical ``EBlendMode::...`` form of a UE blend-mode string.

    The cooked dump already writes the enum-qualified form in both places, but
    the loader matches on substrings and older/other dumps emit the bare short
    form (``BLEND_Masked``). Normalise to the prefix the existing entries use so
    the JSON never mixes forms (T08 FIX 1).
    """
    s = str(value or "").strip()
    if s == "":
        return ""
    if "::" in s:
        s = s.split("::")[-1]
    if s.startswith("EBlendMode"):
        return s
    return "EBlendMode::" + s


def _canon_shading_model(value) -> str:
    """Canonical ``EMaterialShadingModel::...`` form (see _canon_blend_mode)."""
    s = str(value or "").strip()
    if s == "":
        return ""
    if "::" in s:
        s = s.split("::")[-1]
    if s.startswith("EMaterialShadingModel"):
        return s
    return "EMaterialShadingModel::" + s


# BasePropertyOverrides -> its bOverride_ flag. The flags are only emitted for
# the few records that actually override (28 blend / 17 shading / 27 two-sided
# over 1,637 dumped materials); a dump that omits the flag but carries a value
# is treated as overriding, which is what every such record means: the two
# places are mutually exclusive (0 records carry both a top-level and a BPO
# value), so an unflagged BPO value can only be an override.
_BPO_OVERRIDE_FLAGS = {
    "BlendMode": "bOverride_BlendMode",
    "ShadingModel": "bOverride_ShadingModel",
    "TwoSided": "bOverride_TwoSided",
}


def _bpo_overrides(props: dict, field: str) -> bool:
    bpo = props.get("BasePropertyOverrides")
    if not isinstance(bpo, dict):
        return False
    if bpo.get(_BPO_OVERRIDE_FLAGS[field]) is False:
        return False
    if field == "TwoSided":
        return bpo.get("TwoSided") is True
    return bpo.get(field) not in (None, "")


def _extract_real_params(props: dict) -> tuple:
    """Flatten real UE material data: scalars, vectors, switches, render flags."""
    params: dict = {}
    for sv in props.get("ScalarParameterValues") or []:
        nm = ((sv.get("ParameterInfo") or {}).get("Name")) or ""
        val = sv.get("ParameterValue")
        if nm != "" and isinstance(val, (int, float)):
            params[nm] = round(float(val), 4)
    vectors: dict = {}
    for vv in props.get("VectorParameterValues") or []:
        nm = ((vv.get("ParameterInfo") or {}).get("Name")) or ""
        val = vv.get("ParameterValue") or {}
        if nm != "" and "R" in val:
            vectors[nm] = [
                round(float(val.get("R", 0.0)), 4),
                round(float(val.get("G", 0.0)), 4),
                round(float(val.get("B", 0.0)), 4),
                round(float(val.get("A", 1.0)), 4),
            ]
    switches: dict = {}
    for sw in (props.get("StaticParametersRuntime") or {}).get(
        "StaticSwitchParameters"
    ) or []:
        nm = ((sw.get("ParameterInfo") or {}).get("Name")) or ""
        if nm != "" and isinstance(sw.get("Value"), bool):
            switches[nm] = sw["Value"]
    render: dict = {}
    # Blend mode and shading model are authored on the instance itself or, for
    # the 5 blend / 31 shading records below, only in BasePropertyOverrides.
    # Reading the top-level key alone left those materials inheriting nothing
    # (UI/PP materials lost MSM_Unlit, foliage instances lost BLEND_Masked).
    blend = props.get("BlendMode")
    if not blend and _bpo_overrides(props, "BlendMode"):
        blend = props["BasePropertyOverrides"].get("BlendMode")
    if blend:
        render["blend_mode"] = _canon_blend_mode(blend)
    # Two-sided can be authored either on the material itself or in the
    # instance's BasePropertyOverrides (21 shipped MIs use the latter:
    # MI_TrimMetalC_Rusty gates/fences, MI_TrimMetalA_brass doors/chandeliers,
    # MI_TrimMetalSurfaceA vaults, MI_TrimMetalA_brass_dark signs). Reading
    # only the top-level flag dropped them and single-sided leaves vanished.
    if props.get("TwoSided") is True or _bpo_overrides(props, "TwoSided"):
        render["two_sided"] = True
    shading = props.get("ShadingModel")
    if not shading and _bpo_overrides(props, "ShadingModel"):
        shading = props["BasePropertyOverrides"].get("ShadingModel")
    if shading:
        render["shading_model"] = _canon_shading_model(shading)
    clip = (props.get("BasePropertyOverrides") or {}).get("OpacityMaskClipValue")
    if clip is None:
        clip = props.get("OpacityMaskClipValue")
    if clip is None and isinstance(props.get("bOpacityMaskClipValue"), (int, float)):
        clip = props["bOpacityMaskClipValue"]
    if isinstance(clip, (int, float)):
        render["opacity_mask_clip"] = round(float(clip), 4)
    phys = ""
    pm = props.get("PhysMaterial") or {}
    if isinstance(pm, dict):
        op = pm.get("ObjectPath") or ""
        if op:
            phys = op.split(".")[0].rstrip("/").split("/")[-1]
        if not phys:
            on = pm.get("ObjectName") or ""
            m = re.search(r"'([^']+)'", on)
            phys = m.group(1) if m else on
    return params, vectors, switches, render, phys


def _static_switch(props: dict, switch_name: str):
    for sw in (props.get("StaticParametersRuntime") or {}).get(
        "StaticSwitchParameters"
    ) or []:
        if not isinstance(sw, dict):
            continue
        nm = ((sw.get("ParameterInfo") or {}).get("Name")) or ""
        if nm == switch_name and isinstance(sw.get("Value"), bool):
            return sw["Value"]
    return None


def _extract_cached_defaults(exp: dict) -> tuple:
    """Authored defaults for a base UMaterial.

    Cooked ``Material`` exports have no ScalarParameterValues/VectorParameterValues;
    the authored defaults live in ``CachedExpressionData`` as parallel arrays.
    RuntimeEntries group 0 = scalar names, 1 = vector names, 3 = texture names,
    8 = static-switch names (verified on M_Train/M_Solid/M_DefaultEmissive_*).
    Base Material values are authored truth, not a guess; instances still
    override them through Parent inheritance.
    """
    cached = exp.get("CachedExpressionData") or {}
    if not isinstance(cached, dict):
        return {}, {}, {}, {}, []
    groups: dict = {}
    for key, val in cached.items():
        if not isinstance(val, dict):
            continue
        if key == "RuntimeEntries":
            idx = 0
        elif key.startswith("RuntimeEntries[") and key.endswith("]"):
            try:
                idx = int(key[len("RuntimeEntries[") : -1])
            except ValueError:
                continue
        else:
            continue
        names = [
            (p.get("Name") or "")
            for p in (val.get("ParameterInfoSet") or [])
            if isinstance(p, dict)
        ]
        groups[idx] = names

    # Only cached defaults that the Godot material path actually maps:
    # PBR scalars + base-colour/emissive vectors. Master-material blend
    # defaults such as Overlay/Multiply/Desaturation are deliberately excluded;
    # inheriting them into instances halves authored HDR tints (MI_JeweledKnife
    # regressed from x2.0 to x1.0 in suite 37).
    def _scalar_kept(nm: str) -> bool:
        n = re.sub(r"[^a-z0-9]", "", nm.lower())
        # RC-A1: the old allow-list (metal/rough/specular/emissive/flat) dropped
        # 1,131 master-default names / 40,321 occurrences including every
        # M_Sky scalar. Keep scalars unless they are obvious blend-mode
        # artefacts (overlay/multiply/desaturation blend factors are not
        # PBR scalars; authored master values such as MI_JeweledKnife's
        # x2.0 tint multiply are vectors, handled by _vector_kept below).
        return not any(
            k in n for k in ("overlay", "multiplyblend", "desaturationblend")
        )

    def _vector_kept(nm: str) -> bool:
        n = re.sub(r"[^a-z0-9]", "", nm.lower())
        return any(
            k in n
            for k in (
                "basecolor",
                "albedo",
                "diffuse",
                "color",
                "colour",
                "param",
                "emissive",
                "tint",
            )
        )

    params: dict = {}
    for i, name in enumerate(groups.get(0, [])):
        scalars = cached.get("ScalarValues") or []
        if not name or i >= len(scalars) or not isinstance(scalars[i], (int, float)):
            continue
        if _scalar_kept(name):
            params[name] = round(float(scalars[i]), 4)
        else:
            _record_coverage(name, _CURRENT_MATERIAL, "cached_scalar")
    vectors: dict = {}
    raw_vectors = cached.get("VectorValues") or []
    for i, name in enumerate(groups.get(1, [])):
        if not name or i >= len(raw_vectors):
            continue
        val = raw_vectors[i]
        if not _vector_kept(name):
            _record_coverage(name, _CURRENT_MATERIAL, "cached_vector")
            continue
        if isinstance(val, dict) and "R" in val:
            vectors[name] = [
                round(float(val.get("R", 0.0)), 4),
                round(float(val.get("G", 0.0)), 4),
                round(float(val.get("B", 0.0)), 4),
                round(float(val.get("A", 1.0)), 4),
            ]
    switches: dict = {}
    raw_switches = cached.get("StaticSwitchValues") or []
    for i, name in enumerate(groups.get(8, [])):
        if name and i < len(raw_switches) and isinstance(raw_switches[i], bool):
            switches[name] = raw_switches[i]
    # Base Material texture defaults (group 3) are authored path values too.
    textures: dict = {}
    raw_textures = cached.get("TextureValues") or []
    for i, name in enumerate(groups.get(3, [])):
        if not name or i >= len(raw_textures):
            continue
        tv = raw_textures[i]
        if isinstance(tv, dict):
            ap = tv.get("AssetPathName") or tv.get("ObjectPath") or ""
            if ap:
                textures[name] = ap
    # Authored material-function paths (Leaf 8-1): CachedExpressionData.
    # FunctionInfos carries the master graph's function instances as
    # Function.ObjectPath values (verified on M_AntiStealth_Tripwire).
    # The evaluator's function-class branch reads this list as
    # `graph_functions`; without it the documented unknown_class_count
    # contract never fires on live data.
    graph_functions: list[str] = []
    seen_gf: set[str] = set()
    for fi in cached.get("FunctionInfos") or []:
        if not isinstance(fi, dict):
            continue
        op = (fi.get("Function") or {}).get("ObjectPath")
        if not op or op in seen_gf:
            continue
        seen_gf.add(op)
        graph_functions.append(str(op))
    return params, vectors, switches, textures, graph_functions


def _norm_param_name(name) -> str:
    return re.sub(r"[^a-z0-9]", "", str(name).lower())


_FLAT_COLOUR_NAMES = ("flatcolor", "flatcolour")
# Emissive vector names, longest first so "EmissiveColor" also matches the
# "emissive" prefix test below.
_EMISSIVE_VECTOR_NAMES = ("emissivecolor", "emissivetint", "emissive", "emiscolor")


def _flat_colour(vectors: dict):
    """The authored ``Flat Color`` base colour, or None.

    Loot masters carry both an HDR interaction-shine ``Color`` and the real
    flat base colour under this name; it is a distinct, deliberately non-HDR
    parameter (T08 FIX 5). Near-black values are rejected so a black
    dimmer-style flat colour never becomes the base tint.
    """
    for name, val in vectors.items():
        if not isinstance(val, list) or len(val) < 3:
            continue
        if _norm_param_name(name) not in _FLAT_COLOUR_NAMES:
            continue
        r, g, b = float(val[0]), float(val[1]), float(val[2])
        a = float(val[3]) if len(val) >= 4 else 1.0
        if a <= 0.01 or max(r, g, b) < 0.02:
            continue
        return [round(r, 3), round(g, 3), round(b, 3), round(a, 3)]
    return None


def _has_hdr_generic_colour(vectors: dict) -> bool:
    """True when a generic (non-explicit) colour vector is HDR (>1.0)."""
    for name, val in vectors.items():
        if not isinstance(val, list) or len(val) < 3:
            continue
        norm = _norm_param_name(name)
        if any(k in norm for k in ("mask", "channel", "emissive", "emis", "fresnel")):
            continue
        if any(k in norm for k in ("basecolor", "albedo", "diffuse")):
            continue
        generic = norm == "color" or norm == "param" or norm.endswith("tint")
        if generic and max(float(val[0]), float(val[1]), float(val[2])) > 1.0:
            return True
    return False


def _emissive_vector(vectors: dict):
    """First non-zero authored emissive vector, or None (T08 FIX 4)."""
    for name, val in vectors.items():
        if not isinstance(val, list) or len(val) < 3:
            continue
        norm = _norm_param_name(name)
        if not any(norm == e or norm.startswith(e) for e in _EMISSIVE_VECTOR_NAMES):
            continue
        if max(float(val[0]), float(val[1]), float(val[2])) > 0.0:
            return name
    return None


def _pick_tint(vectors: dict, flat_tint=None):
    """Pick the authored base-colour vector from merged parameter values.

    Explicit BaseColor/Albedo/Diffuse names win even when A=0 (MI_Solid_Blue's
    "Base Color"; MI_DefaultRig_DarkGrey's "DefaultBaseColor"). Generic
    Color/Param/Tint names keep the old channel-selector guard: A=0 and pure
    RGB masks are rejected. Emissive tints are never treated as albedo.

    T08 FIX 5: a generic name that is HDR (>1.0, the loot family's interaction
    shine) is not a base colour; the authored "Flat Color" takes its place, and
    only when neither exists does the HDR generic value win (MI_Neon,
    M_Hotwire_Glow, MI_DoorWard_Glyph_DoubleSided have no flat colour). Explicit
    BaseColor/Albedo/Diffuse are never filtered, so MI_LightBeam_SM keeps its
    HDR BaseColor. Near-black generic colours are ignored while any other
    candidate qualifies (they are dimmers/masks, not base colours).

    The flat colour only substitutes for an HDR generic pick. Firing it whenever
    the scored set is empty added a 0.5-grey tint to 20 world-aligned/gradient
    masters that merely carry ``Flat Color`` as a master default; measured on
    the 1,629-material corpus, that was the whole difference between 4 and 24
    changed tints.
    """
    selected = _scored_tint(vectors, allow_hdr_generic=False, allow_near_black=False)
    if selected is not None:
        return selected
    # The flat colour is authoring truth for the same material *or* an ancestor
    # master, hence the inherited `flat_tint`. Requiring that an HDR generic
    # candidate existed keeps this from inventing a 0.5-grey tint on every
    # world-aligned master that merely declares a Flat Color default.
    if flat_tint is not None and _has_hdr_generic_colour(vectors):
        return flat_tint
    return _scored_tint(vectors, allow_hdr_generic=True, allow_near_black=True)


def _scored_tint(vectors: dict, allow_hdr_generic: bool, allow_near_black: bool):
    best_score = 0
    best = None
    for name, val in vectors.items():
        if not isinstance(val, list) or len(val) < 3:
            continue
        norm = _norm_param_name(name)
        if any(k in norm for k in ("mask", "channel", "emissive", "emis", "fresnel")):
            continue
        explicit_hard = "basecolor" in norm  # includes DefaultBaseColor
        explicit = any(k in norm for k in ("basecolor", "albedo", "diffuse"))
        generic = norm == "color" or norm == "param" or norm.endswith("tint")
        if not (explicit or generic):
            continue
        r, g, b = float(val[0]), float(val[1]), float(val[2])
        a = float(val[3]) if len(val) >= 4 else 1.0
        if not explicit_hard and a <= 0.01:
            continue
        if not explicit and (
            max(r, g, b) >= 0.99 and min(r, g, b) == 0.0 and (r + g + b) <= 1.01
        ):
            continue
        if not explicit and max(r, g, b) > 1.0 and not allow_hdr_generic:
            continue
        if generic and max(r, g, b) < 0.02 and not allow_near_black:
            continue
        score = 2 if explicit else 1
        if score > best_score:
            best_score = score
            best = [round(r, 3), round(g, 3), round(b, 3), round(a, 3)]
    return best


def _strip_material_base(mat_name: str) -> str:
    base: str = mat_name.lower()
    base = re.sub(r"^(mi_|m_)", "", base)
    base = re.sub(r"(_inst.*|_instance.*)$", "", base)
    base = base.strip("_")
    return base


TOKEN_DROP = {
    "mi",
    "m",
    "ml",
    "inst",
    "instance",
    "d",
    "da",
    "bc",
    "bco",
    "c",
    "alb",
    "default",
    "base",
    "black",
    "white",
    "blue",
    "red",
    "green",
    "yellow",
    "orange",
    "purple",
    "teal",
    "cream",
    "grey",
    "gray",
    "pink",
    "cyan",
    "magenta",
    "dark",
    "light",
    "bright",
    "old",
    "new",
    "smooth",
    "rough",
    "dirty",
    "clean",
    "worn",
    "alt",
    "variant",
    "var",
}


def _diffuse_tokens(mat_name: str) -> list:
    """Family tokens from the material stem, for scoring diffuse candidates.

    Combines underscore-separated tokens with CamelCase words so
    ``MI_PlasterSmoothD`` yields ``plaster`` while modifier words such as
    ``dark``/``old``/``smooth`` never vote for an unrelated texture family.
    """
    base: str = _strip_material_base(mat_name)
    underscored: list = re.split(r"[^a-z0-9]+", base)
    camel: str = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", mat_name)
    camel = re.sub(r"(?<=[A-Z])(?=[A-Z][a-z])", " ", camel)
    camel_words: list = re.split(r"[^A-Za-z0-9]+", camel.lower())
    tokens: list = []
    for tok in underscored + camel_words:
        if len(tok) < 4 or tok in TOKEN_DROP or tok in tokens:
            continue
        tokens.append(tok)
    return tokens


# Materials where the master's T_PaintStrokesD albedo is genuinely the authored
# look, not an un-overridden master fallback. Carpet/rug instances use the
# paint-stroke layer as their dye texture (their normal is T_CarpetDetail_N and
# no sibling _D map exists); the masters themselves are the brush-layer art.
PAINTERLY_ALBEDO_ALLOWLIST = (
    "mi_patterncarpet",
    "mi_manor_rug",
    # No same-family diffuse sibling exists; the inherited brush layer is no
    # worse than the master metal fallback (MI_AppleInterior's normal is the
    # M_EnvBasic TrimMetalB_N default, not an apple-flesh map).
    "mi_apple",
    "m_envbasic",
    "m_envcarpet",
    "m_envalphamask",
    "m_envtrim",
    "m_basicworldaligned",
    "mi_envbasic_worldaligned",
)

PAINTERLY_ALBEDO_MARKERS = ("paintstroke", "paint_stroke")


def _is_painterly_albedo(res_path: str) -> bool:
    """True when an albedo is a master brush/painterly fallback texture."""
    low: str = Path(str(res_path)).stem.lower()
    return any(m in low for m in PAINTERLY_ALBEDO_MARKERS)


def _painterly_albedo_allowed(pkg: str) -> bool:
    name: str = str(pkg).rsplit("/", 1)[-1].lower()
    return any(name.startswith(prefix) for prefix in PAINTERLY_ALBEDO_ALLOWLIST)


def _texture_family(stem: str) -> str:
    """Family stem of a texture: suffix and trailing variant number removed.

    ``t_bricknewclean_d`` and ``t_bricknewclean_n`` share ``t_bricknewclean``;
    ``t_plaster_d04`` maps to ``t_plaster``.
    """
    base: str = str(stem).lower()
    for suffix in (
        "_ormm",
        "_basecolor",
        "_diffuse",
        "_opacity",
        "_orm",
        "_arm",
        "_alb",
        "_da",
        "_bc",
        "_bco",
        "_nm",
        "_n",
        "_d",
        "_c",
        "_e",
        "_o",
    ):
        if base.endswith(suffix):
            base = base[: -len(suffix)]
            break
    base = re.sub(r"\d+$", "", base)
    return base


def _companion_diffuse(res_path: str, tex_by_stem: dict) -> str:
    """Sibling albedo for a normal/ORM map family (T_X_N -> T_X_D).

    Only same-family companion maps count, so a material whose normal has no
    authored diffuse sibling (T_NormalFlat_N, T_CarpetDetail_N) keeps its
    painterly/dyed albedo instead of borrowing an unrelated surface.
    """
    if not res_path:
        return ""
    stem: str = Path(str(res_path)).stem.lower()
    base: str = ""
    for suffix in ("_nm", "_n", "_ormm", "_orm", "_arm", "_rma", "_mro"):
        if stem.endswith(suffix):
            base = stem[: -len(suffix)]
            break
    if base == "":
        return ""
    for suffix in ("_d", "_da", "_bc", "_bco", "_c", "_alb"):
        for prefix in ("", "t_"):
            if prefix + base + suffix in tex_by_stem:
                return tex_by_stem[prefix + base + suffix]
    numbered = re.compile(r"^(t_)?" + re.escape(base) + r"_(d|da|bc|bco|c)\d+$")
    for cand_stem, cand_res in tex_by_stem.items():
        if numbered.match(cand_stem):
            return cand_res
    return ""


def _stem_fallback_albedo(
    mat_name: str, pkg: str, parent: str, tex_by_stem: dict
) -> tuple[str, str]:
    """Tiered albedo guess. Returns (res_path, tier) where tier is one of
    "stem-direct" (Tier 1 exact-stem hit), "ranked" (Tier 2 scored
    candidate), "category" (Tier 3 generic family guess), or "" (no bind).
    P1-3: the tier is recorded per material as albedo_source so a generic
    category bind is never mistaken for authored truth downstream."""
    base: str = _strip_material_base(mat_name)
    if base == "":
        return "", ""
    is_character: bool = _is_character_context(mat_name, pkg)
    tokens: list = _diffuse_tokens(mat_name)
    family_words: list = _family_words(mat_name)
    path_category: str = _path_category(pkg)
    allow_ui_map: bool = "/ui/" in pkg.lower() or "/map/" in pkg.lower()
    # 1) Direct stem match: look for diffuse textures whose stem mentions the base.
    # Long-form base-colour suffixes are excluded from this guess pool (see
    # _is_albedo_stem): a stem such as SimpleCobweb_color shares the generic
    # token "simple" with every M_SimpleGradient/Glow material and would turn a
    # flat UI gradient into a cobweb-textured surface. A long-form name is only
    # trusted when the material's own reference lists name it.
    best: str = ""
    best_len: int = 10_000
    for tstem, res in tex_by_stem.items():
        low: str = tstem.lower()
        if not _is_albedo_stem(low, allow_ui_map, allow_long_form=False):
            continue
        if _is_eye_stem(low) and not is_character:
            continue
        if base in low or low in ("t_" + base + "_d", "t_" + base + "_bc"):
            if len(low) < best_len:
                best = res
                best_len = len(low)
    if best != "":
        return best, "stem-direct"
    # 2) Rank every diffuse candidate by family anchor, path category, tokens
    # and stem specificity. Candidates with no signal at all are rejected.
    best_res: str = _best_albedo_candidate(
        tex_by_stem.values(),
        tokens,
        family_words,
        path_category,
        is_character,
        allow_ui_map=allow_ui_map,
        allow_long_form=False,
    )
    if best_res != "":
        return best_res, "ranked"
    # 3) Sprint Wave-3 W1 (audit 01): the Tier-3 category guess is DROPPED.
    # Binding a generic Brick/Stone/Wood texture because the material NAME
    # contains the word was invented art shipped to the runtime (the audit
    # censused the family). CATEGORY_FALLBACK_STEMS is kept as documentation
    # of what used to bind; the function now returns no bind so the material
    # renders tint-only (or the loader's counted tier-3 flat path) instead of
    # plausible-wrong art. The category cap gate below stays at 0.
    return "", ""


# T08 FIX 2: authored master-texture slots the five legacy name families never
# classified (128 distinct names / 315 references were dropped on the floor).
# Only names that are unambiguously a surface slot are mapped; brush, noise,
# distortion and mask-atlas layers stay unmapped so no art is invented.
_GROUP3_ALBEDO_NAMES = ("maintexture", "runestexture", "glyphtexture")
_GROUP3_EMISSIVE_NAMES = ("emistexture",)
_GROUP3_OPACITY_NAMES = ("masktexture",)
# A "MaskTexture" is only a silhouette mask when it actually gates coverage.
# The glass masters point it at their fresnel/dirt mask (T_GlassDirt_Ma, mean
# luma 0.49), which the loader would apply as a 0.49 alpha multiplier on every
# lit window; that is a shading mask, not a silhouette, so it stays out of the
# opacity slot (T08 FIX 2 note).
_GROUP3_OPACITY_NON_MASK_MARKERS = ("dirt", "fresnel")
# A "MainTexture" that points at a brush/noise layer is a VFX utility texture
# (M_AttackTrailLight_01 -> T_vfx_Noise_02), not surface albedo.
_GROUP3_NON_ART_MARKERS = (
    "noise",
    "paintstroke",
    "paint_stroke",
    "grunge",
    "brush",
    "stroke",
    "wobble",
)
# Slot names that already promise albedo art (FIX 4's condition (b)). "texture"
# is a deliberate catch-all: a record whose slots are all *Texture is still
# naming texture art, so the emissive-only drop must not touch it.
_ALBEDO_SLOT_MARKERS = (
    "albedo",
    "diffuse",
    "basecolor",
    "maintexture",
    "glyphtexture",
    "runestexture",
    "texture",
)


def _is_albedo_slot_name(name: str) -> bool:
    n = _norm_param_name(name)
    return any(k in n for k in _ALBEDO_SLOT_MARKERS)


def _run(GEN_DIR: Path) -> int:
    global COVERAGE
    COVERAGE = {}
    # Output names only; every read (extracted dumps, GLB assets) stays on
    # its real path, never the redirect.
    out_path = GEN_DIR / "materials.json"
    out_mesh_mats_path = GEN_DIR / "mesh_materials.json"
    out_prov_path = GEN_DIR / "mesh_materials_provenance.json"
    tex_by_stem = build_tex_by_stem(EX_ASSETS)

    # The extractor writes an explicit index of material packages. When present
    # it is authoritative: parse exactly those dumps and never mistake a level
    # or table JSON for a material. Fall back to the legacy name/path filter
    # only for trees produced before the index existed.
    index_path = EX_JSON.parent / "materials_index.json"
    material_index = None
    if index_path.is_file():
        try:
            loaded = json.loads(index_path.read_text())
            if isinstance(loaded, list):
                material_index = {str(x).replace("\\", "/") for x in loaded}
        except (OSError, ValueError) as e:
            # Sprint Wave-3 W1 (audit 01): a corrupt index must not silently
            # widen to the legacy name filter. Fail closed.
            raise SystemExit(f"parse_materials: corrupt materials_index.json: {e}")
    print(
        f"material index: {len(material_index)} packages"
        if material_index is not None
        else "material index: absent, using legacy name/path filter"
    )

    raw_mats = {}
    skipped_corrupt: list[str] = []
    skipped_no_exp = 0
    for jf in sorted(EX_JSON.rglob("*.json")):
        if material_index is not None:
            if str(jf.relative_to(EX_JSON)).replace("\\", "/") not in material_index:
                continue
        elif not _is_material_candidate(jf):
            continue
        try:
            exps = json.loads(jf.read_text())
        except (OSError, ValueError) as e:
            skipped_corrupt.append(f"{jf}: {type(e).__name__}: {e}")
            continue
        if not isinstance(exps, list) or not exps:
            continue
        # Sprint Wave-3 W1 (audit 01): select by Type scan, not index 0.
        # Verified live: 0/2565 indexed dumps have the material export away
        # from index 0 today; a multi-export dump must not vanish silently.
        exp = next(
            (
                e
                for e in exps
                if isinstance(e, dict) and e.get("Type") in MATERIAL_TYPES
            ),
            None,
        )
        if exp is None:
            skipped_no_exp += 1
            continue
        name = jf.stem
        props = exp.get("Properties") or {}
        pkg = exp.get("Package") or (
            "/Game/" + str(jf.relative_to(EX_JSON).with_suffix(""))
        )
        parent = ((props.get("Parent") or {}).get("ObjectPath") or "").split(".")[0]
        global _CURRENT_MATERIAL
        _CURRENT_MATERIAL = name
        COVERAGE.clear() if False else None
        (
            cached_scalars,
            cached_vectors,
            cached_switches,
            cached_textures,
            cached_graphfns,
        ) = _extract_cached_defaults(exp)
        texs = {}
        # Master-level `Source Color Texture` candidate; only used when the
        # instance authors no base colour of its own (W10-P2).
        source_albedo: dict[str, str] = {}
        for tv in props.get("TextureParameterValues") or []:
            pinfo = tv.get("ParameterInfo") or {}
            pname_raw = pinfo.get("Name") or ""
            pname = pname_raw.lower()
            assoc = pinfo.get("Association") or ""
            tpath = ue_to_res_png(
                (tv.get("ParameterValue") or {}).get("ObjectPath") or ""
            )
            # An explicit Emissive parameter with a null value or a black
            # texture is an authored "no emission" signal. Record an empty
            # bind so the parent master's stray default (e.g. M_EnvProp's
            # T_LightWallCastleSm_E, M_BasicChar_Tintable's T_TrimMetalB_DA)
            # cannot be inherited into the instance.
            if "emissive" in pname:
                stem0 = Path(tpath).stem.lower() if tpath else ""
                if not tpath or "black" in stem0:
                    texs["emissive"] = ""
                    continue
            stem = Path(tpath).stem.lower() if tpath else ""
            # An explicitly named Albedo/Diffuse/Base Color parameter is authored
            # truth. The old stem-suffix filter rejected valid textures such as
            # T_TeleScope_A (ends "_a") and Web_Fogy_diff (not a "_d" suffix).
            explicit_albedo = any(
                k in pname
                for k in (
                    "albedo",
                    "diffuse",
                    "basecolor",
                    "base color",
                    "base_color",
                )
            )
            is_mask = (
                "blendparameter" in assoc.lower()
                or stem.endswith(("_ma", "_mask", "_m", "_r", "_g", "_b", "_a", "_ao"))
                or any(
                    k in pname
                    for k in (
                        "mask",
                        "blend",
                        "grunge",
                        "noise",
                        "stroke",
                        "pattern",
                        "detail",
                        "cavity",
                        "height",
                    )
                )
            )
            # W10-P2 pants fix: `BaseColorOpacity` / `BaseColorOpacity Map` is
            # the authored packed base-colour + opacity map (UE's
            # M_BasicChar_Tintable family). The old name test hit `"opacity" in
            # pname` first and filed it as an opacity mask, so PantsC bound a
            # male top texture as its albedo while its own Pants_D sat unused in
            # the opacity slot. The map's RGB is the base colour; its alpha is
            # the mask, which Godot consumes through the albedo texture's alpha.
            if "basecolor" in pname and "opacity" in pname:
                if tpath:
                    texs.setdefault("albedo", tpath)
                continue
            # `Source Color Texture` is a master-level default (the civilian
            # masters carry the male UpperClass top here); it is authored albedo
            # only when the instance does not author its own BaseColorOpacity.
            if _norm_param_name(pname) == "sourcecolortexture":
                if tpath:
                    source_albedo.setdefault("tex", tpath)
                continue
            if any(k in pname for k in ("normal", "norm")) or stem.endswith(
                ("_n", "_nm")
            ):
                if tpath:
                    texs.setdefault("normal", tpath)
            elif (
                "orm" in pname
                or "roughness" in pname
                or "arm" in pname
                or "rma" in pname
                or "mro" in pname
                or stem.endswith(("_orm", "_ormm", "_arm", "_rma", "_mro"))
            ):
                if tpath:
                    texs.setdefault("orm", tpath)
            elif "emissive" in pname or stem.endswith("_e"):
                if "black" not in stem and not name.startswith("M_Env"):
                    if tpath:
                        texs.setdefault("emissive", tpath)
            elif "opacity" in pname or stem.endswith(("_o", "_opacity")):
                if tpath:
                    texs.setdefault("opacity", tpath)
            elif "density" in pname:
                # Sprint Wave-3 W5 (live playthrough): FluidNinja atlas-player
                # materials (M_AtlasPlayAdvanced_v2 family) authors the flame
                # shape in the DensityMap texture parameter — luminance-coded
                # SubUV atlas, alpha opaque. Without this branch the param
                # fell to the coverage record, the instance carried only a
                # fallback-ranked albedo guess, and candle flames rendered
                # as procedural radial blobs. Density is the mask channel.
                if tpath:
                    texs.setdefault("opacity", tpath)
            elif explicit_albedo or (
                not is_mask
                and (
                    any(
                        k in pname
                        for k in (
                            "color",
                            "bc",
                            "base texture",
                        )
                    )
                    or pname == "texture"
                    or stem.endswith(("_d", "_da", "_bc", "_bco", "_c", "_alb"))
                )
            ):
                if tpath:
                    texs.setdefault("albedo", tpath)
            else:
                _record_coverage(pname_raw, name, "texture_param")
            if not tpath:
                continue

        # Authored base-Material texture defaults (CachedExpressionData group 3).
        # BaseMaterial's Albedo = Web_diff2 exists only here, not in
        # TextureParameterValues or TextureStreamingData. Instances also carry
        # inherited layer defaults here (T_Plaster_D), but their own
        # TextureStreamingData is the authoritative used-texture list; applying
        # both would let the inherited default mask the real texture.
        for cname, cpath in (
            cached_textures.items() if exp.get("Type") == "Material" else ()
        ):
            tp = ue_to_res_png(str(cpath))
            if not tp:
                continue
            norm_name = _norm_param_name(cname)
            if norm_name in _GROUP3_ALBEDO_NAMES:
                if not any(k in Path(tp).stem.lower() for k in _GROUP3_NON_ART_MARKERS):
                    texs.setdefault("albedo", tp)
            elif norm_name in _GROUP3_EMISSIVE_NAMES:
                texs.setdefault("emissive", tp)
            elif norm_name in _GROUP3_OPACITY_NAMES:
                if not any(
                    k in Path(tp).stem.lower() for k in _GROUP3_OPACITY_NON_MASK_MARKERS
                ):
                    texs.setdefault("opacity", tp)
            elif any(
                k in norm_name for k in ("albedo", "diffuse", "basecolor", "color")
            ):
                texs.setdefault("albedo", tp)
            elif "normal" in norm_name or norm_name.endswith("norm"):
                texs.setdefault("normal", tp)
            elif any(k in norm_name for k in ("orm", "roughness", "arm", "rma", "mro")):
                texs.setdefault("orm", tp)
            elif "emissive" in norm_name:
                texs.setdefault("emissive", tp)
            elif "opacity" in norm_name or "density" in norm_name:
                # W5: cached-expression DensityMap defaults are the same
                # FluidNinja mask channel as the instance parameter above.
                texs.setdefault("opacity", tp)
            else:
                _record_coverage(cname, name, "cached_texture")

        # W10-P2: `Source Color Texture` is the master's colour default, used
        # only when this record authors no albedo of its own (BaseColorOpacity,
        # Albedo/Diffuse, a group-3 BaseColor slot). It is deliberately ranked
        # below those authored binds and above every guessed stream/stem pick.
        if "albedo" not in texs and "tex" in source_albedo:
            texs["albedo"] = source_albedo["tex"]

        # Fallback: UE5 MaterialLayers store used textures in TextureStreamingData and CachedExpressionData.ReferencedTextures
        stream_paths = []
        for tsd in props.get("TextureStreamingData") or []:
            tn = (tsd.get("TextureName") or "").lower()
            if tn and tn in tex_by_stem:
                stream_paths.append(tex_by_stem[tn])
        ref_paths = []
        for rt in (exp.get("CachedExpressionData") or {}).get(
            "ReferencedTextures"
        ) or []:
            if isinstance(rt, dict):
                tp = ue_to_res_png(rt.get("ObjectPath") or "")
                if tp:
                    ref_paths.append(tp)
        # Engine WorldGridMaterial has no parameter values; its authored look is
        # exactly the two referenced grid textures. Bind them by name instead of
        # guessing a diffuse family.
        if name == "WorldGridMaterial":
            for rp in ref_paths:
                stem = Path(rp).stem.lower()
                if stem.endswith(("_grid_m", "_grid")):
                    texs.setdefault("albedo", rp)
                elif stem.endswith("_grid_n"):
                    texs.setdefault("normal", rp)
        tokens: list = _diffuse_tokens(name)
        family_words: list = _family_words(name)
        path_category: str = _path_category(pkg)
        is_character: bool = _is_character_context(name, pkg)
        allow_ui_map: bool = "/ui/" in pkg.lower() or "/map/" in pkg.lower()
        extra_paths = stream_paths + ref_paths
        if "normal" not in texs:
            normal_pick: str = _best_texture_candidate(
                extra_paths,
                ("_n", "_nm"),
                tokens,
                family_words,
                path_category,
                is_character,
                allow_ui_map,
            )
            if normal_pick != "":
                texs["normal"] = normal_pick
        if "orm" not in texs:
            orm_pick: str = _best_texture_candidate(
                extra_paths,
                ("_orm", "_ormm", "_arm", "_rma", "_mro"),
                tokens,
                family_words,
                path_category,
                is_character,
                allow_ui_map,
            )
            if orm_pick != "":
                texs["orm"] = orm_pick
        if "opacity" not in texs:
            opacity_pick: str = _best_texture_candidate(
                extra_paths,
                ("_o", "_opacity"),
                tokens,
                family_words,
                path_category,
                is_character,
                allow_ui_map,
            )
            if opacity_pick != "":
                texs["opacity"] = opacity_pick
        # UE window/storefront masters carry their emissive E map only in
        # TextureStreamingData/ReferencedTextures (MI_WindowDecoOpaque has
        # T_WindowDecoOpaque_E, Emissive On?=true, but no explicit parameter).
        if (
            "emissive" not in texs
            and _static_switch(props, "Emissive On?") is not False
        ):
            emissive_pick: str = _best_texture_candidate(
                extra_paths,
                ("_e",),
                tokens,
                family_words,
                path_category,
                is_character,
                allow_ui_map,
            )
            if emissive_pick != "":
                texs["emissive"] = emissive_pick
        # Paint-stroke albedo recovery (P1-4): many MIs inherit the master
        # M_EnvBasic* albedo T_PaintStrokesD even though their own
        # CachedExpressionData names the real Diffuse (MI_BrickNewClean_XYZ ->
        # T_BrickNewClean_D) and/or their normal/ORM family has a sibling _D
        # (T_FloorTileA_N -> T_FloorTileA_D). Record that child-authored
        # albedo; resolve() only uses it when the inherited master albedo is
        # the painterly fallback, so authored parent binds still win.
        albedo_recovery: str = ""
        albedo_recovery_source: str = ""
        if exp.get("Type") != "Material" and "albedo" not in texs:
            # The group-3 slot order is only trustworthy for master-material
            # layers: a "Diffuse" cached value is the child's real override
            # only when the same record's "Normal" slot matches the normal we
            # bound from the instance's own references. Without that guard,
            # non-layer masters mis-map the slot and bind unrelated art
            # (MI_Apartment_StoneTrim's Diffuse slot held T_Aluminum_01_BC).
            cached_normal: str = ""
            for nname, npath in cached_textures.items():
                if re.sub(r"[^a-z0-9]", "", nname.lower()) == "normal":
                    cached_normal = ue_to_res_png(str(npath))
                    break
            bound_normal: str = str(texs.get("normal", ""))
            diffuse_trusted: bool = bound_normal == "" or cached_normal == bound_normal
            if diffuse_trusted:
                for cname, cpath in cached_textures.items():
                    norm_name = re.sub(r"[^a-z0-9]", "", cname.lower())
                    if not any(
                        k in norm_name for k in ("diffuse", "albedo", "basecolor")
                    ):
                        continue
                    tp = ue_to_res_png(str(cpath))
                    if (
                        tp
                        and _is_albedo_stem(Path(tp).stem.lower(), allow_ui_map)
                        and not _is_painterly_albedo(tp)
                        and _texture_family(Path(tp).stem)
                        == _texture_family(
                            Path(bound_normal).stem if bound_normal else ""
                        )
                    ):
                        albedo_recovery = tp
                        albedo_recovery_source = "instance-diffuse"
                        break
            if albedo_recovery == "":
                for slot in ("normal", "orm"):
                    cand = _companion_diffuse(str(texs.get(slot, "")), tex_by_stem)
                    if cand and not _is_painterly_albedo(cand):
                        albedo_recovery = cand
                        albedo_recovery_source = "companion-diffuse"
                        break
        # Albedo: TextureStreamingData is a used-texture list, not array-first.
        if "albedo" not in texs:
            # Rank every candidate by family anchor, path category, tokens and
            # stem specificity. A signal-less stream pick is ignored (F4) except
            # for Character materials, whose cooked metal/glass TSDs are
            # authored truth. Long-form base-colour names (FIX 3) are not ranked
            # here: a sole authored stream diffuse is trusted by the
            # unique-stream check below, and the new suffixes must not widen an
            # unranked guess.
            stream_pick: str = _best_albedo_candidate(
                stream_paths,
                tokens,
                family_words,
                path_category,
                is_character,
                allow_unsignalled=(path_category == "Character"),
                allow_ui_map=allow_ui_map,
                allow_long_form=False,
            )
            stream_single: bool = False
            if stream_pick == "":
                # A single authored stream diffuse is not an arbitrary pick;
                # trust it even when its name shares no token with the material.
                unique_stream: list = []
                for res in stream_paths:
                    low: str = Path(res).stem.lower()
                    if not _is_albedo_stem(low, allow_ui_map):
                        continue
                    if _is_eye_stem(low) and not is_character:
                        continue
                    if res not in unique_stream:
                        unique_stream.append(res)
                if len(unique_stream) == 1:
                    stream_pick = unique_stream[0]
                    stream_single = True
            # M/MI_Storefront_Decal carry their authored texture only in
            # TextureStreamingData/ReferencedTextures. Its suffix-less stem is
            # rejected by _is_albedo_stem, so the generic fallback binds
            # T_StorefrontTrimA_D (wood) and loses the authored glass-decal
            # art plus its preserved 1-bit alpha.
            if (
                pkg
                in (
                    "/Game/Art/Environment/Storefront/GlassDecals/M_Storefront_Decal",
                    "/Game/Art/Environment/Storefront/GlassDecals/MI_Storefront_Decal",
                )
                and stream_pick == ""
            ):
                for rp in stream_paths + ref_paths:
                    if Path(rp).stem.lower() == "t_storefront_glassdecalsa":
                        stream_pick = rp
                        stream_single = True
                        break
            # RC-A1: the stem/ranked fallback guesses are stripped (RC-A1
            # audit: stem-guessing bound T_SkyboxSmokestacks_D as M_Sky's
            # albedo and 241 ranked guesses shipped as art). The producer
            # keeps the function for reference but never binds from it;
            # unbound albedos emit "none" downstream.
            fb, fb_tier = "", ""
            ref_pick: str = _best_albedo_candidate(
                ref_paths,
                tokens,
                family_words,
                path_category,
                is_character,
                allow_ui_map=allow_ui_map,
            )
            # RC-A1: reference-ranked binds are also stripped (same census
            # rationale as fb above; cap was already 0, the tier just was
            # not wired off). Unbound albedos emit "none".
            pick: str = stream_pick or fb
            if pick != "":
                texs["albedo"] = pick
            # C4 materials-binding (TEXVAL0): MaterialLayer instances
            # (ML/Ml_* masters) author their Diffuse ONLY as the layer-0
            # CachedExpressionData TextureValues entry (RuntimeEntries[3]
            # "Diffuse"/Index 0): MI_Newspaper's TPV holds only Custom Noise,
            # its Diffuse lives in MLl_Newspaper's TPV and in its own
            # TextureValues[1]. The dict from _extract_cached_defaults keys
            # by name and keeps the LAST layer, so it cannot be used here.
            # Promote only that Index-0 entry, guarded by the bound normal's
            # family: same texture as the pick -> relabel authored; different
            # texture sharing the normal family -> rebind as authored (the
            # PlasterOldA case: stream picked generic T_Plaster_D04 while the
            # layer authors T_PlasterOldA_D beside T_PlasterOldA_N); family
            # mismatch -> keep the counted guess, never silence it.
            texval0: str = ""
            if exp.get("Type") != "Material":
                _ced = exp.get("CachedExpressionData") or {}
                _re3 = (_ced.get("RuntimeEntries[3]") or {}).get(
                    "ParameterInfoSet"
                ) or []
                _tvals = _ced.get("TextureValues") or []
                for _ti, _te in enumerate(_re3):
                    if (
                        isinstance(_te, dict)
                        and _te.get("Name") == "Diffuse"
                        and _te.get("Index") == 0
                        and _ti < len(_tvals)
                        and isinstance(_tvals[_ti], dict)
                    ):
                        texval0 = ue_to_res_png(_tvals[_ti].get("AssetPathName") or "")
                        break
            texval_authored: bool = False
            if (
                texval0
                and _is_albedo_stem(Path(texval0).stem.lower(), allow_ui_map)
                and not _is_painterly_albedo(texval0)
            ):
                _norm_bound = str(texs.get("normal", "") or texs.get("orm", ""))
                _fam_ok = bool(_norm_bound) and _texture_family(
                    Path(texval0).stem
                ) == _texture_family(Path(_norm_bound).stem)
                # Same texture as the pick promotes only when no conflicting
                # normal family is bound; a matching family rebinds.
                if texval0 == pick and (not _norm_bound or _fam_ok):
                    texval_authored = True
                elif _fam_ok:
                    texs["albedo"] = texval0
                    pick = texval0
                    texval_authored = True
            # P1-3 sentinel: record HOW the albedo was bound. "authored"
            # (UE parameter, or the layer-0 cached Diffuse above) >
            # stream-ranked/single > stem-direct > ranked >
            # reference-ranked > category (generic family guess). Anything
            # reading materials.json must be able to tell a guess from truth.
            if texval_authored:
                albedo_source = "authored"
            elif stream_pick != "" and pick == stream_pick:
                albedo_source = "stream-single" if stream_single else "stream-ranked"
            elif fb != "" and pick == fb:
                albedo_source = "fallback-" + fb_tier
            elif ref_pick != "" and pick == ref_pick:
                albedo_source = "reference-ranked"
            else:
                albedo_source = "none"
        else:
            albedo_source = "authored"
        p_scalars, p_vectors, p_switches, p_render, p_phys = _extract_real_params(props)
        # Base UMaterial authored defaults live only in CachedExpressionData.
        # They are inherited by instances through the normal Parent resolution;
        # an instance value with the same name still wins here.
        merged_scalars = dict(cached_scalars)
        merged_scalars.update(p_scalars)
        merged_vectors = dict(cached_vectors)
        merged_vectors.update(p_vectors)
        merged_switches = dict(cached_switches)
        merged_switches.update(p_switches)
        p_scalars = merged_scalars
        p_vectors = merged_vectors
        p_switches = merged_switches
        tint = _pick_tint(p_vectors)
        # T08 FIX 4: remember whether this record promises albedo art itself.
        # The fallback-albedo drop below is only safe for a material that names
        # no albedo slot anywhere and whose look is an authored emissive.
        flat = _flat_colour(p_vectors)
        own_albedo_tpv = any(
            _is_albedo_slot_name(((tv.get("ParameterInfo") or {}).get("Name")) or "")
            for tv in (props.get("TextureParameterValues") or [])
        )
        own_albedo_g3 = any(_is_albedo_slot_name(cname) for cname in cached_textures)
        # An authored colour with no authored texture signal is a flat PBR
        # material (M_BasicGrey, BasicShapeMaterial, M_Solid). Binding a
        # ranked guess such as T_BasicBrick_D would turn authored grey into
        # brick; the tint is the truth, so drop only fallback-tier binds.
        if (
            tint is not None
            and str(albedo_source).startswith("fallback-")
            and not stream_paths
            and not ref_paths
            and not (props.get("TextureParameterValues") or [])
        ):
            texs.pop("albedo", None)
            albedo_source = "none"
        raw_mats[pkg] = {
            "parent": parent,
            "texs": texs,
            "tint": tint,
            "flat": flat,
            "own_albedo_tpv": own_albedo_tpv,
            "own_albedo_g3": own_albedo_g3,
            "params": p_scalars,
            "vectors": p_vectors,
            "switches": p_switches,
            "render": p_render,
            "phys_material": p_phys,
            "albedo_source": albedo_source,
            "albedo_recovery": albedo_recovery,
            "albedo_recovery_source": albedo_recovery_source,
            "graph_functions": cached_graphfns,
        }

    # PAR-09: fail closed on corrupt material dumps BEFORE any output write.
    # The mesh-sidecar loop below appends to skipped_corrupt too and is still
    # guarded by the late raise before `return 0`.
    if skipped_corrupt:
        listing = "; ".join(skipped_corrupt[:20])
        raise SystemExit(
            f"parse_materials: REFUSING to succeed with {len(skipped_corrupt)} "
            f"corrupt dump(s): {listing}"
        )

    # Resolve parent inheritance
    resolved = {}

    def resolve(pkg, depth=0):
        if pkg in resolved:
            return resolved[pkg]
        if depth > 8 or pkg not in raw_mats:
            return {
                "texs": {},
                "tint": None,
                "parent": "",
                "params": {},
                "vectors": {},
                "switches": {},
                "render": {},
                "phys_material": "",
                "albedo_source": "none",
                "graph_functions": [],
            }
        cur = raw_mats[pkg]
        base = (
            resolve(cur["parent"], depth + 1)
            if cur["parent"]
            else {
                "texs": {},
                "tint": None,
                "params": {},
                "vectors": {},
                "switches": {},
                "render": {},
                "phys_material": "",
                "albedo_source": "none",
                "graph_functions": [],
            }
        )
        texs = dict(base["texs"])
        texs.update(cur["texs"])
        # W1-E: a child MIC that authors no emissive texture/colour must not
        # inherit the parent master's default emissive texture (phantom
        # T_FloorLamp_Glow). An explicit empty bind ("emissive" in cur texs)
        # already overrides via the update above and is preserved.
        if (
            "emissive" not in cur["texs"]
            and _emissive_vector(cur["vectors"]) is None
            and _emissive_vector(base.get("vectors") or {}) is None
        ):
            texs.pop("emissive", None)
        # T08 FIX 5: the flat base colour is inherited like the tint itself, so
        # MI_CatStatueA (which only overrides the HDR shine `Color`) still finds
        # M_EnvLoot's authored `Flat Color`.
        flat = cur.get("flat")
        if flat is None:
            flat = base.get("flat")
        cur_tint = _pick_tint(cur["vectors"], flat)
        tint = cur_tint if cur_tint is not None else base["tint"]
        params = dict(base["params"])
        params.update(cur["params"])
        vectors = dict(base["vectors"])
        vectors.update(cur["vectors"])
        switches = dict(base["switches"])
        switches.update(cur["switches"])
        # An inherited master emissive default is not authored appearance when
        # the material's own switch/strength says emission is off. Drop it at
        # the data layer too; the runtime gate is not the only consumer.
        if switches.get("Emissive On?") is False:
            texs.pop("emissive", None)
        render = dict(base["render"])
        render.update(cur["render"])
        phys = cur["phys_material"] or base["phys_material"]
        # P1-3: an authored albedo on the child wins with the child's source.
        # A child fallback-ranked guess must never replace an authored parent
        # bind (MI_IvyNanite_Root_NoWPO: the guess picked the leaf atlas and
        # turned the bark root into an opaque backlit leaf card). P1-4: when
        # the parent bind is only the painterly T_PaintStrokesD fallback, the
        # child's own Diffuse reference / normal-family companion _D wins.
        inherited_albedo: str = str(base["texs"].get("albedo", ""))
        recovery: str = str(cur.get("albedo_recovery", ""))
        if (
            recovery == ""
            and _is_painterly_albedo(inherited_albedo)
            and not _painterly_albedo_allowed(pkg)
        ):
            # No instance cache: the normal may itself be inherited from the
            # master (MI_Turret_DetectTrap -> TrimMetalB_N). Resolve the
            # companion _D from the merged normal/ORM instead.
            inherited_normal: str = str(texs.get("normal", "") or texs.get("orm", ""))
            recovery = _companion_diffuse(inherited_normal, tex_by_stem)
            if recovery != "":
                cur["albedo_recovery"] = recovery
                cur["albedo_recovery_source"] = "companion-diffuse"
        recovery_wins: bool = (
            recovery != ""
            and _is_painterly_albedo(inherited_albedo)
            and not _painterly_albedo_allowed(pkg)
            and (
                "albedo" not in cur["texs"]
                or str(cur["albedo_source"]).startswith("fallback-")
                or _is_painterly_albedo(str(cur["texs"].get("albedo", "")))
            )
        )
        if (
            "albedo" in cur["texs"]
            and not recovery_wins
            and not _is_painterly_albedo(str(cur["texs"].get("albedo", "")))
            and not str(cur["albedo_source"]).startswith("fallback-")
        ):
            # A real authored/stream child bind is the child's appearance.
            albedo_source = cur["albedo_source"]
        elif recovery_wins:
            texs["albedo"] = recovery
            albedo_source = str(cur.get("albedo_recovery_source", "instance-diffuse"))
        elif "albedo" in cur["texs"]:
            if "albedo" in base["texs"]:
                albedo_source = base["albedo_source"]
                texs["albedo"] = base["texs"]["albedo"]
            else:
                albedo_source = cur["albedo_source"]
        else:
            albedo_source = base["albedo_source"]
        # T08 FIX 4: an unlit material whose authored look is an emissive colour
        # plus a procedural distortion has no albedo at all. The ranked guess
        # invented one (M_BlockerWard bound the Thieves-Den *wardrobe* diffuse
        # over 376 level instances). Drop only a guess, and only when the record
        # names no albedo slot of its own and does author an emissive. The
        # emissive test runs on the resolved vectors: MIs inherit the master's
        # EmissiveColor, and MI_BlockerWard's only own texture is BasePattern.
        if (
            str(albedo_source).startswith("fallback-")
            and not cur.get("own_albedo_tpv")
            and not cur.get("own_albedo_g3")
            and _emissive_vector(vectors) is not None
        ):
            texs.pop("albedo", None)
            albedo_source = "none"
        resolved[pkg] = {
            "texs": texs,
            "tint": tint,
            "flat": flat,
            "parent": cur["parent"] or base.get("parent", ""),
            "params": params,
            "vectors": vectors,
            "switches": switches,
            "render": render,
            "phys_material": phys,
            "albedo_source": albedo_source,
            # Leaf 8-1: author the parent master's function set plus this
            # record's own, deduped in authored order — the same Parent
            # inheritance as params/vectors above.
            "graph_functions": list(
                dict.fromkeys(
                    list(base.get("graph_functions") or [])
                    + list(cur.get("graph_functions") or [])
                )
            ),
        }
        return resolved[pkg]

    for k in raw_mats:
        resolve(k)

    # Keep only entries that have at least one texture, tint, or real parameter.
    out = {}
    for k, v in resolved.items():
        if (
            v["texs"]
            or v["tint"]
            or v["params"]
            or v["vectors"]
            or v["switches"]
            or v["render"]
            or v["phys_material"]
            or v.get("graph_functions")
        ):
            entry = {
                "path": k,
                "texs": v["texs"],
                "tint": v["tint"],
                "parent": v.get("parent", ""),
                "params": v["params"],
                "vectors": v["vectors"],
                "switches": v["switches"],
                # P1-3: HOW the albedo was bound (authored vs guess tier).
                "albedo_source": v.get("albedo_source", "none"),
            }
            if v["render"]:
                entry["render"] = v["render"]
            if v["phys_material"]:
                entry["phys_material"] = v["phys_material"]
            # Leaf 8-1: forwarded authored function paths; the evaluator
            # counts any class it does not implement (unknown_class_count).
            if v.get("graph_functions"):
                entry["graph_functions"] = v["graph_functions"]
            out[k] = entry
    # PAR-05/PAR-06: per-source caps are checked BEFORE the write below so a
    # failing run cannot persist an over-cap materials.json. The caps are
    # pinned at the 2026-12-09 census measured on this checkout (241 ranked /
    # 27 stem-direct / 289 stream-ranked / 26 stream-single / 10
    # instance-diffuse / 5 companion-diffuse / 0 reference-ranked of 1629
    # materials); a re-extract that widens any guess pool fails here instead
    # of shipping wider invention silently.
    # C4 TEXVAL0: the caps are ceilings, not targets. Lowering a count
    # (healing a guess into authored) stays legal and is the point: the
    # layer-0 Diffuse promotion cuts stream-ranked 289 -> 82, stream-single
    # 26 -> 16, instance-diffuse 10 -> 0 measured on-disk 2026-12-11 (see
    # docs/loop/cycle4_correctness/materials_binding_diagnosis.md). Caps
    # stay at the census maxima so any NEW guessing still fails closed.
    # C2-01-001 (Cycle-2 Phase C): `reference-ranked` joins the counted guess
    # pool at cap 0. It was assigned at the rank site but omitted from this
    # gate, so a re-extract that started ranking from ReferencedTextures
    # would have shipped uncapped guess art. Pinned to the census value 0;
    # raising it needs a census re-measure, not a guess.
    from collections import Counter as _Counter

    src_counts = _Counter(v.get("albedo_source", "none") for v in out.values())
    print(f"albedo_source counts: {dict(sorted(src_counts.items()))}")
    MAX_CATEGORY_FALLBACK_ALBEDOS = 0
    MAX_REFERENCE_RANKED_ALBEDOS = 0
    caps = {
        "fallback-category": MAX_CATEGORY_FALLBACK_ALBEDOS,
        # RC-A1: fallback-ranked guessed albedos are stripped entirely
        # (was capped at 241); the tier now emits "none" like the other
        # zero-cap fallback tiers. Raising this needs census proof, not a guess.
        "fallback-ranked": 0,
        "fallback-stem-direct": 27,
        "stream-ranked": 289,
        "stream-single": 26,
        "instance-diffuse": 10,
        "companion-diffuse": 5,
        "reference-ranked": MAX_REFERENCE_RANKED_ALBEDOS,
    }
    for src, cap in caps.items():
        n_src = src_counts.get(src, 0)
        if n_src > cap:
            raise SystemExit(
                f"{src} albedos grew to {n_src} (cap {cap}); new guessing crept in"
            )
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(out, indent=2, sort_keys=True))
    n_params = sum(
        1 for v in out.values() if v["params"] or v["vectors"] or v["switches"]
    )
    print(
        f"Resolved {len(out)} materials ({n_params} with real params) "
        f"(skipped_no_exp={skipped_no_exp}) -> {out_path}"
    )

    mesh_mats = {}
    mesh_mats_prov: dict = {}
    glb_ordered = 0
    sidecar_fallback = 0
    for mf in sorted(EX_ASSETS.rglob("*.materials.json")):
        rel = str(mf.relative_to(EX_ASSETS)).replace(".materials.json", "")
        rel = rel.removeprefix("TAT/Content/")
        ue_mesh = "/Game/" + rel
        try:
            slots = json.loads(mf.read_text())
        except (OSError, ValueError) as e:
            skipped_corrupt.append(f"{mf}: {type(e).__name__}: {e}")
            continue
        sidecar_list = [s for s in slots if isinstance(s, dict)]
        authored_mats: list = [
            (s.get("material") or "").split(".")[0] for s in sidecar_list
        ]
        sidecar_index: dict = {}
        # Same-leaf materials in different folders (SK_VistaraDiamond slots
        # 0/1) need their authored paths kept in slot order; the name-keyed
        # index alone collapses them to the first path.
        sidecar_paths_by_name: dict = {}
        for s in sidecar_list:
            full = (s.get("material") or "").split(".")[0]
            if not full:
                continue
            key = _norm_mat_name(full)
            if not key:
                continue
            sidecar_paths_by_name.setdefault(key, []).append(full)
            if key not in sidecar_index:
                sidecar_index[key] = full
        glb_names, glb_detail = _glb_primitive_material_names(
            _find_glb_for_ue_mesh(ue_mesh)
        )
        # P1-4 sentinel: per-entry slot_order_source. mesh_materials.json
        # values stay plain slot lists (level_loader.gd binds them positionally
        # and cannot be touched from here); the HOW lives in the sidecar.
        prov: dict = {
            "slot_order_source": "glb" if glb_names is not None else "sidecar",
            "glb_found": glb_detail.get("glb_found", False),
            "authored_primitives": glb_detail.get("authored_primitives", 0),
            "degenerate_filtered": glb_detail.get("degenerate_filtered", 0),
            "emitted_slots": 0,
            "authored_slot_count": len(authored_mats),
        }
        if glb_detail.get("glb_parse_error"):
            prov["glb_parse_error"] = True
        if glb_names is not None:
            resolved: list = _resolve_glb_slot_materials(
                glb_names, sidecar_paths_by_name, sidecar_index
            )
            # Authored-slot -> GLB-surface identity map. Match by material
            # path (not by position) so a dropped/degenerate primitive or a
            # reordered GLB cannot shift later slots.
            authored_to_surface: list = [-1] * len(authored_mats)
            surface_to_authored: list = [-1] * len(resolved)
            used_surfaces: set = set()
            for i, amat in enumerate(authored_mats):
                if not amat:
                    continue
                for j in range(len(resolved)):
                    if j in used_surfaces:
                        continue
                    if resolved[j] == amat:
                        authored_to_surface[i] = j
                        surface_to_authored[j] = i
                        used_surfaces.add(j)
                        break
            dropped_authored: list = []
            # A surface is only truly unbound when the GLB primitive carries no
            # material (the emitted slot is ""). When the emitted slot list
            # *does* carry a material, the loader binds it positionally, so the
            # map must not veto it: a -1 there leaves the glTF-default white
            # StandardMaterial3D visible (A2-WHITE caught this on
            # SM_ManorIntWall_4x8m s1, both SM_RoofUrbanB_Ext_End* s4 and
            # SK_VistaraDiamond s1). A repeated authored material resolves to
            # the first sidecar path, so the second occurrence cannot match by
            # path; fall back to the same index, which is section-ordered.
            positional_fallbacks: list = []
            for j in range(len(resolved)):
                if surface_to_authored[j] != -1 or not resolved[j]:
                    continue
                if j >= len(authored_mats) or authored_to_surface[j] != -1:
                    continue
                amat: str = authored_mats[j]
                reason: str = ""
                if amat and _norm_mat_name(amat) == _norm_mat_name(resolved[j]):
                    # Same material, second occurrence: the sidecar recorded a
                    # different path variant, so the exact pass could not match.
                    reason = "same_material_identity"
                elif amat and _norm_mat_name(amat) == "worldgridmaterial":
                    # UE's default placeholder is not an authored material; the
                    # GLB primitive carries the real one for this section.
                    reason = "authored_worldgrid_placeholder"
                if not reason:
                    # Authored slot j names a *different* real material while the
                    # GLB primitive at j carries another: binding it would hide
                    # the missing authored material, so leave it unmapped and
                    # report it as shadowed below.
                    continue
                authored_to_surface[j] = j
                surface_to_authored[j] = j
                positional_fallbacks.append(
                    {
                        "surface": j,
                        "material": resolved[j],
                        "authored": amat,
                        "reason": reason,
                    }
                )
            if positional_fallbacks:
                prov["positional_material_fallbacks"] = positional_fallbacks
            for i, amat in enumerate(authored_mats):
                if authored_to_surface[i] == -1:
                    if amat:
                        drop_reason: str = "no_glb_primitive"
                        if (
                            i < len(resolved)
                            and resolved[i]
                            and _norm_mat_name(resolved[i]) != _norm_mat_name(amat)
                        ):
                            drop_reason = "authored_slot_shadowed_by_glb_material"
                        dropped_authored.append(
                            {"slot": i, "material": amat, "reason": drop_reason}
                        )
                    else:
                        dropped_authored.append(
                            {"slot": i, "material": "", "reason": "authored_null_slot"}
                        )
            # SM_ThievesDen: authored slot 6 (MI_OldManorPanels) is dropped
            # because its GLB primitive is absent; bind it onto the surviving
            # placeholder quad (surface 6) instead of leaving WorldGrid there.
            if ue_mesh.endswith("SM_ThievesDen"):
                panels_path = ""
                for am in authored_mats:
                    if "MI_OldManorPanels" in am:
                        panels_path = am
                        break
                if panels_path and len(resolved) > 6 and resolved[6] != panels_path:
                    # find authored slot for panels
                    panels_slot = -1
                    for i, am in enumerate(authored_mats):
                        if am == panels_path:
                            panels_slot = i
                            break
                    resolved[6] = panels_path
                    if panels_slot >= 0:
                        # unmap previous authored slot at surface 6 if any
                        prev = surface_to_authored[6]
                        if prev >= 0 and prev != panels_slot:
                            authored_to_surface[prev] = -1
                            dropped_authored.append(
                                {
                                    "slot": prev,
                                    "material": authored_mats[prev],
                                    "reason": "overridden_by_slot_fix",
                                }
                            )
                        surface_to_authored[6] = panels_slot
                        authored_to_surface[panels_slot] = 6
                        # drop list: remove panels if present
                        dropped_authored = [
                            d for d in dropped_authored if d["material"] != panels_path
                        ]
                        # WorldGrid authored slot is displaced by the panels fix.
                        for i, am in enumerate(authored_mats):
                            if (
                                "WorldGridMaterial" in am
                                and authored_to_surface[i] == 6
                            ):
                                dropped_authored.append(
                                    {
                                        "slot": i,
                                        "material": am,
                                        "reason": "overridden_by_slot_fix",
                                    }
                                )
                                authored_to_surface[i] = -1
            mesh_mats[ue_mesh] = resolved
            prov["emitted_slots"] = len(resolved)
            prov["surface_count"] = len(resolved)
            prov["authored_to_surface"] = authored_to_surface
            prov["surface_to_authored"] = surface_to_authored
            prov["dropped_authored"] = dropped_authored
            glb_ordered += 1
        else:
            mesh_mats[ue_mesh] = [
                (s.get("material") or "").split(".")[0] for s in sidecar_list
            ]
            prov["emitted_slots"] = len(mesh_mats[ue_mesh])
            prov["authored_primitives"] = len(sidecar_list)
            prov["surface_count"] = len(mesh_mats[ue_mesh])
            prov["authored_to_surface"] = list(range(len(mesh_mats[ue_mesh])))
            prov["surface_to_authored"] = list(range(len(mesh_mats[ue_mesh])))
            prov["dropped_authored"] = []
            sidecar_fallback += 1
        mesh_mats_prov[ue_mesh] = prov
    out_mesh_mats_path.write_text(json.dumps(mesh_mats, indent=2, sort_keys=True))
    print(
        f"Mapped {len(mesh_mats)} mesh material slot lists "
        f"({glb_ordered} GLB-ordered, {sidecar_fallback} sidecar-fallback) -> {out_mesh_mats_path}"
    )
    # P1-4: degenerate primitives Godot drops are invisible slot loss unless
    # counted. Name every sidecar-fallback mesh (no GLB to order by) and
    # every mesh that lost primitives to the degenerate filter.
    n_degen = sum(1 for p in mesh_mats_prov.values() if p["degenerate_filtered"] > 0)
    n_degen_slots = sum(p["degenerate_filtered"] for p in mesh_mats_prov.values())
    print(
        f"meshes with degenerate-filtered primitives: {n_degen} ({n_degen_slots} primitives)"
    )
    for ue_mesh in sorted(mesh_mats_prov):
        if mesh_mats_prov[ue_mesh]["slot_order_source"] == "sidecar":
            print(f"[slot-order-sidecar] {ue_mesh}")
    out_prov_path.write_text(json.dumps(mesh_mats_prov, indent=2, sort_keys=True))
    print(
        f"wrote slot-order provenance ({len(mesh_mats_prov)} entries) -> {out_prov_path}"
    )
    # Parser coverage report (#287).
    coverage_dir = GEN_DIR / "parser_coverage"
    coverage_dir.mkdir(parents=True, exist_ok=True)
    report = sorted(COVERAGE.values(), key=lambda e: e["param"])
    (coverage_dir / "parse_materials.json").write_text(
        json.dumps(report, indent=2) + "\n", encoding="utf-8"
    )
    print(
        f"wrote parser coverage ({len(report)} unclassified) -> {coverage_dir / 'parse_materials.json'}"
    )
    # Sprint Wave-3 W1 (audit 01) + PAR-09 backstop: fail closed on corrupt
    # dumps recorded above. Material-dump corruption raises earlier (before
    # any output write); this guards the mesh-sidecar collection and stays
    # before exit 0 so the run cannot report success with a silently shrunk
    # material set.
    if skipped_corrupt:
        listing = "; ".join(skipped_corrupt[:20])
        raise SystemExit(
            f"parse_materials: REFUSING to succeed with {len(skipped_corrupt)} "
            f"corrupt dump(s): {listing}"
        )
    return 0


def _parse_args(argv: list[str] | None = None):
    return producer_cli.parse_args(
        "Emit materials.json + mesh_materials.json + provenance.",
        default_out=OUT.parent,
        argv=argv,
    )


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    if args.check:
        return producer_cli.check_build(_run, args.out_dir, "parse_materials")
    return _run(args.out_dir)


if __name__ == "__main__":
    raise SystemExit(main())
