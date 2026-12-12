#!/usr/bin/env python3
"""Emit ``cloth_simulation.json``: Chaos cloth configs for the tarp meshes.

Why this exists (T05-10): ``/Game/ClothSimulation/BP_PhysicalCloth`` places
12 ``BP_PhysicalCloth_C`` actors in the main-menu backdrop level
(``BeautifulCorner_Startscreen_P``, generated ``actors[]``), each carrying a
``SkeletalMeshComponent`` (``TarpMesh`` -> SKM_TarpA, ``TickInterval`` 0.04).
The ``SKM_TarpA/B/C`` skeletons each carry a ``ChaosClothConfig`` +
``ChaosClothSharedSimConfig`` via their ``ClothingAssetCommon`` export. The
Exporter ``Tables()`` allow-list skipped the ``ClothSimulation/`` root, so
the configs were never normalised; no Godot consumer existed either.

What this emits (schema ``tat2.cloth_simulation/1``)::

    {
      "schema": "tat2.cloth_simulation/1",
      "generated_by": "tools/parse_cloth_simulation.py",
      "source": "extracted/json/ClothSimulation/**",
      "units": "centimetres, UE asset space (mesh local space)",
      "counts": {"blueprints": 1, "skeletal_meshes": 3, "skeletons: 3 (+3 AnimCurveMetaData sub-objects, not counted)},
      "blueprints": [
        {"package": "/Game/ClothSimulation/BP_PhysicalCloth",
         "class": "BP_PhysicalCloth_C",
         "components": [
           {"variable_name": "TarpMesh",
            "component_class": "SkeletalMeshComponent",
            "skeletal_mesh": "/Game/ClothSimulation/SKM_TarpA",
            "tick_interval": 0.04,
            "tick_group": "ETickingGroup::TG_PostPhysics", ...},
           {"variable_name": "DefaultSceneRoot",
            "component_class": "SceneComponent", ...}]},
      ],
      "meshes": {
        "/Game/ClothSimulation/SKM_TarpA": {
          "cloth_config": {"bUseGeodesicDistance": false,
                           "CollisionThickness": 0.0,
                           "SelfCollisionThickness": 1.0},
          "shared_sim_config": {"MaxIterationCount": 1},
          "skeleton_package": "/Game/ClothSimulation/SK_TarpA",
          "used_bone_names": ["SM_TarpA"],
          "lod_map": [0, -1],
          "physical_vertex_count": 599,
          "physical_mesh": {"vertices": [[112.31, 1.86, 62.73], ...],
                            "indices": [0, 1, 2, ...],
                            "inverse_masses": [0.0, ...],
                            "self_collision_vertex_set": []},
          "asset_guid": "98821FED-..."
        }, ...
      }
    }

Field policy (fail-closed, mirroring ``parse_collision.py``): only authored
fields are emitted, verbatim. ``ChaosClothConfig`` / ``ChaosClothSharedSimConfig``
exports are copied whole (their keys vary per mesh -- densities etc. -- and a
new field must not vanish silently). ``ClothingAssetCommon`` exports emit the
metadata above plus ``physical_mesh`` (``LODData[0].PhysicalMeshData``
vertices/indices/inverse masses/self-collision vertex set, verbatim);
``physical_vertex_count`` is kept for compat. Unknown export types under
``ClothSimulation/`` fail the run.

Consumer decision (T05-10): main-menu placements only. The 12
``BP_PhysicalCloth_C`` actors live in the menu backdrop; missions use
``SM_Tarp*`` statics (225 placements) and must NOT gain cloth sims.
``game/src/ui/main_menu.gd`` binds the config through the verlet consumer
in ``game/src/ui/menu_cloth.gd``: authored pinning (every ``InverseMasses``
entry is 0.0 in SKM_TarpA/B/C) makes the shipped meshes static drapes,
while the authored tick interval (0.04, TG_PostPhysics) and shared-sim
iteration count (``MaxIterationCount`` 1) bound the solver when data ever
frees particles. No gravity/wind/collision defaults are invented.

CLI: ``python3 tools/parse_cloth_simulation.py [--extracted DIR]
[--out-dir DIR] [--quiet]``. Deterministic: sorted keys, source order kept,
no timestamps, floats unrounded.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
SCHEMA = "tat2.cloth_simulation/1"
GENERATED_BY = "tools/parse_cloth_simulation.py"
SOURCE = "extracted/json/ClothSimulation/**"
OUT_NAME = "cloth_simulation.json"
UNITS = "centimetres, UE asset space (mesh local space)"

CLOTH_DIR_NAME = "ClothSimulation"
BLUEPRINT_TYPES = ("BlueprintGeneratedClass",)
COMPONENT_TYPES = ("SkeletalMeshComponent", "SceneComponent")
MESH_TYPES = ("SkeletalMesh",)
CLOTHING_TYPES = (
    "ChaosClothConfig",
    "ChaosClothSharedSimConfig",
    "ClothingAssetCommon",
)
SCS_TYPES = ("SCS_Node", "SimpleConstructionScript")
SKELETON_TYPES = ("Skeleton",)
# AnimCurveMetaData rides inside each SK_Tarp* skeleton package; tolerated
# as a known type but not counted in counts.skeletons (3 Skeleton exports).
SUB_OBJECT_TYPES = ("AnimCurveMetaData",)
KNOWN_TYPES = frozenset(
    BLUEPRINT_TYPES
    + COMPONENT_TYPES
    + MESH_TYPES
    + CLOTHING_TYPES
    + SCS_TYPES
    + SKELETON_TYPES
    + SUB_OBJECT_TYPES
)
# The default-object export carries the generated class as its Type
# ("BP_PhysicalCloth_C"); the BP record keys off the BlueprintGeneratedClass
# export, and cdo Type values are tolerated here (they are the cdo's own
# class name, hence package-local by construction).
KNOWN_CDO_SUFFIX = "_C"
GENERATED_SUFFIX = "_GEN_VARIABLE"


class ClothError(ValueError):
    """A malformed or unexpected cloth-simulation dump."""


def _load(path: Path) -> list[dict[str, Any]]:
    try:
        document = json.loads(path.read_text(encoding="utf-8", errors="replace"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ClothError(f"{path}: {exc}") from exc
    if not isinstance(document, list):
        raise ClothError(f"{path}: expected a list of exports")
    return document


def _package_of(path: Path) -> str:
    return "/Game/ClothSimulation/" + path.stem


def _obj_path(value: Any) -> str | None:
    if isinstance(value, dict):
        raw = value.get("ObjectPath")
        if isinstance(raw, str):
            return raw
    return None


def _without_index(object_path: str) -> str:
    return object_path.rsplit(".", 1)[0]


def _by_name(exports: list[dict[str, Any]]) -> dict[str, dict[str, Any]]:
    out: dict[str, dict[str, Any]] = {}
    for export in exports:
        name = export.get("Name")
        if not isinstance(name, str) or not name:
            raise ClothError("export without Name")
        if name in out:
            raise ClothError(f"duplicate export Name {name!r}")
        out[name] = export
    return out


def _component_record(
    export: dict[str, Any], node_names: dict[str, str]
) -> dict[str, Any]:
    """One SCS component template -> consumer record (authored fields only)."""
    props = export.get("Properties") or {}
    variable = export["Name"]
    if variable.endswith(GENERATED_SUFFIX):
        variable = variable[: -len(GENERATED_SUFFIX)]
    record: dict[str, Any] = {
        "variable_name": node_names.get(export["Name"], variable),
        "component_class": export.get("Type"),
    }
    if "SkeletalMesh" in props:
        mesh_path = _obj_path(props["SkeletalMesh"])
        if mesh_path is None:
            raise ClothError(f"{export['Name']}: SkeletalMesh has no ObjectPath")
        record["skeletal_mesh"] = _without_index(mesh_path)
    if "SkinnedAsset" in props and "skeletal_mesh" not in record:
        mesh_path = _obj_path(props["SkinnedAsset"])
        if mesh_path is not None:
            record["skeletal_mesh"] = _without_index(mesh_path)
    tick = props.get("PrimaryComponentTick")
    if isinstance(tick, dict):
        if "TickInterval" in tick:
            record["tick_interval"] = tick["TickInterval"]
        if "TickGroup" in tick:
            record["tick_group"] = tick["TickGroup"]
    for key in (
        "bResetAfterTeleport",
        "bApplyImpulseOnDamage",
        "bReplicatePhysicsToAutonomousProxy",
    ):
        if key in props:
            record[key] = props[key]
    return record


def _blueprint_record(
    exports: list[dict[str, Any]], package: str
) -> dict[str, Any] | None:
    """BP_PhysicalCloth export set -> blueprint record (None if no BP class)."""
    by_name = _by_name(exports)
    bp_class = None
    for export in exports:
        if export.get("Type") in BLUEPRINT_TYPES:
            bp_class = export.get("Name")
            break
    if bp_class is None:
        return None
    # SCS_Node InternalVariableName -> component template export Name.
    node_names: dict[str, str] = {}
    for export in exports:
        if export.get("Type") != "SCS_Node":
            continue
        template = _obj_path((export.get("Properties") or {}).get("ComponentTemplate"))
        internal = (export.get("Properties") or {}).get("InternalVariableName")
        if template and isinstance(internal, str):
            node_names[_without_index(template).rsplit(":", 1)[-1]] = internal
    components = [
        _component_record(export, node_names)
        for export in exports
        if export.get("Type") in COMPONENT_TYPES
    ]
    components.sort(key=lambda c: c["variable_name"])
    return {"package": package, "class": bp_class, "components": components}


def _mesh_record(exports: list[dict[str, Any]], package: str) -> dict[str, Any] | None:
    """One SKM_Tarp* export set -> mesh record (None without its mesh export)."""
    clothing = None
    configs: dict[str, Any] = {}
    shared: dict[str, Any] = {}
    for export in exports:
        kind = export.get("Type")
        if kind == "ChaosClothConfig":
            configs = dict(export.get("Properties") or {})
        elif kind == "ChaosClothSharedSimConfig":
            shared = dict(export.get("Properties") or {})
        elif kind == "ClothingAssetCommon":
            clothing = export.get("Properties") or {}
    mesh = None
    for export in exports:
        if export.get("Type") in MESH_TYPES:
            mesh = export
            break
    if mesh is None:
        return None
    props = mesh.get("Properties") or {}
    record: dict[str, Any] = {}
    if configs:
        record["cloth_config"] = configs
    if shared:
        record["shared_sim_config"] = shared
    skeleton = _obj_path(props.get("Skeleton"))
    if skeleton is not None:
        record["skeleton_package"] = _without_index(skeleton)
    if clothing is not None:
        if "UsedBoneNames" in clothing:
            record["used_bone_names"] = clothing["UsedBoneNames"]
        if "LodMap" in clothing:
            record["lod_map"] = clothing["LodMap"]
        if "AssetGuid" in clothing:
            record["asset_guid"] = clothing["AssetGuid"]
        lod_data = clothing.get("LODData") or []
        if lod_data and isinstance(lod_data[0], dict):
            physical = lod_data[0].get("PhysicalMeshData") or {}
            vertices = physical.get("Vertices") or []
            record["physical_vertex_count"] = len(vertices)
            record["physical_mesh"] = {
                "vertices": [
                    (
                        [
                            v.get("X", 0.0),
                            v.get("Y", 0.0),
                            v.get("Z", 0.0),
                        ]
                        if isinstance(v, dict)
                        else v
                    )
                    for v in vertices
                ],
                "indices": list(physical.get("Indices") or []),
                "inverse_masses": list(physical.get("InverseMasses") or []),
                "self_collision_vertex_set": list(
                    physical.get("SelfCollisionVertexSet") or []
                ),
            }
    return record


def collect(cloth_dir: Path) -> dict[str, Any]:
    if not cloth_dir.is_dir():
        raise ClothError(f"missing cloth dump directory {cloth_dir}")
    blueprints: list[dict[str, Any]] = []
    meshes: dict[str, dict[str, Any]] = {}
    skeletons = 0
    for path in sorted(cloth_dir.glob("*.json")):
        exports = _load(path)
        package = _package_of(path)
        for export in exports:
            kind = export.get("Type")
            if kind not in KNOWN_TYPES and not (
                isinstance(kind, str) and kind.endswith(KNOWN_CDO_SUFFIX)
            ):
                raise ClothError(f"{path}: unknown export Type {kind!r}")
        bp = _blueprint_record(exports, package)
        if bp is not None:
            blueprints.append(bp)
        mesh = _mesh_record(exports, package)
        if mesh is not None:
            meshes[package] = mesh
        skeletons += sum(1 for e in exports if e.get("Type") in SKELETON_TYPES)
    blueprints.sort(key=lambda b: b["package"])
    return {
        "schema": SCHEMA,
        "generated_by": GENERATED_BY,
        "source": SOURCE,
        "units": UNITS,
        "counts": {
            "blueprints": len(blueprints),
            "skeletal_meshes": len(meshes),
            "skeletons": skeletons,
        },
        "blueprints": blueprints,
        "meshes": {key: meshes[key] for key in sorted(meshes)},
    }


def _parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Emit cloth_simulation.json from ClothSimulation dumps."
    )
    parser.add_argument(
        "--extracted",
        type=Path,
        default=ROOT / "extracted",
        help="extracted tree root (default: <repo>/extracted)",
    )
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=ROOT / "game" / "data" / "generated",
        help="output directory (default: <repo>/game/data/generated)",
    )
    parser.add_argument("--quiet", action="store_true", help="no stdout summary")
    parser.add_argument(
        "--check",
        action="store_true",
        help="regenerate into a temp dir and diff against the committed output (fail on drift)",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    cloth_dir = args.extracted / "json" / CLOTH_DIR_NAME
    try:
        payload = collect(cloth_dir)
    except ClothError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1
    if payload["counts"]["skeletal_meshes"] == 0:
        print(f"error: no skeletal meshes under {cloth_dir}", file=sys.stderr)
        return 1
    if args.check:
        import tempfile

        expected = json.dumps(payload, indent=2, sort_keys=True) + "\n"
        out = args.out_dir / OUT_NAME
        try:
            actual = out.read_text(encoding="utf-8")
        except OSError:
            actual = None
        if actual != expected:
            print(
                f"parse_cloth_simulation: CHECK FAILED: {OUT_NAME} drifted",
                file=sys.stderr,
            )
            return 1
        print(f"parse_cloth_simulation: CHECK PASS ({OUT_NAME})")
        return 0
    out = args.out_dir / OUT_NAME
    try:
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(
            json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8"
        )
    except OSError as exc:
        print(f"error: cannot write {out}: {exc}", file=sys.stderr)
        return 1
    if not args.quiet:
        counts = payload["counts"]
        print(
            f"wrote {out} ({counts['blueprints']} blueprint(s), "
            f"{counts['skeletal_meshes']} skeletal mesh(es), "
            f"{counts['skeletons']} skeleton(s))"
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
