#!/usr/bin/env python3
"""Animation mapping producer: dump2 33-class scan -> ``anim_maps.json``.

Inlines the standalone dump2 producer
(``tools/re/offline_dump/dump2/extract_class_assets.py``, schema
``tat2.dump2.class_assets/1``) so a fresh checkout can regenerate with a
plain ``make normalize`` run: scan ``extracted/json/**`` DIRECTLY (no
``/tmp`` intermediate), select entries whose ``Type`` is one of the 33
TARGETS, and emit a typed subset for the animation-mapping families the
port consumes at runtime::

  interact   InteractMontageMappingAsset          (4)
  mantle     OSEMantleAnimSet                      (7)
  ledge      OSELedgeAnimSet                       (4)
  character_bindings  TATCharacterAnimationMappingAsset (4)
  anim_sets  TATAnimSetMapping                     (6)
  anim_set_triggers  TATAnimSetTagTriggerSet       (1)
  synced     SyncedAnimationCharacterMontagesAsset (4)
  synced_data  OSESyncedAnimationDataAsset         (10)
  blendspaces  BlendSpace / BlendSpace1D / AimOffsetBlendSpace (14)

The one-shot ``/tmp/opencode/dump2/static_extract/class_assets.json``
snapshot carries bounded-depth copies (``"<deep>"`` sentinels where the
dump2 ``bound()`` cap fired, e.g. synced ``SourceMontages``); this
producer reads the RAW extracted entries instead, so nothing authored
is truncated. Counts are pinned per class (EXPECTED_COUNTS): any drift
REFUSES with SystemExit instead of emitting silently-shrunk output.

BlendSpace rows keep the authored ``SampleData`` (clip, SampleValue,
RateScale), ``BlendParameters``/``BlendParameters[1]``, ``DimensionIndices``,
``bInterpolateUsingGrid`` and the raw ``BlendSpaceData`` Triangles/Segments
(vertex coords included) plus ``GridSamples`` -- the evaluator's
triangle-barycentric path consumes those verbatim; no interpolation is
precomputed here. Synced-data rows keep the alignment/constraint/task
refs and the timeline action class names resolved from the sibling
exports in the same package (ApplyEffect ownership stays as authored;
``bEnabled`` is emitted only where the dump authors it).

Output: ``game/data/generated/anim_maps.json`` (schema
``tat2.anim_maps/1``), wired into ``Makefile`` NORMALIZERS (T08 W2).
``--check`` rebuilds in memory and byte-compares (read-only).
Fail-closed: missing ``extracted/json``, count drift, malformed rows,
or an Interact spelling split that disappears all REFUSE.

Usage:
  parse_class_assets.py [--repo DIR] [--out-dir DIR] [--check]
Defaults: --repo = repo root, --out-dir = game/data/generated.
"""

import argparse
import json
import sys
from pathlib import Path

import producer_cli

ROOT = Path(__file__).resolve().parent.parent
EX_JSON = ROOT / "extracted" / "json"
OUT_DIR = ROOT / "game" / "data" / "generated"
OUT_NAME = "anim_maps.json"

SCHEMA = "tat2.anim_maps/1"
SRC_SCHEMA = "tat2.dump2.class_assets/1"

# The 33 dump2 TARGETS (tools/re/offline_dump/dump2/extract_class_assets.py).
TARGETS = [
    "AimOffsetBlendSpace",
    "BlendSpace",
    "BlendSpace1D",
    "InteractMontageMappingAsset",
    "OSEGameplayAbilitySet",
    "OSEGameplayEffectSet",
    "OSELedgeAnimSet",
    "OSEMantleAnimSet",
    "OSEPingSystemInfoAsset",
    "OSERadialSettingsAsset",
    "OSESyncedAnimationDataAsset",
    "SyncedAnimationCharacterMontagesAsset",
    "TATAICombatCombosAsset",
    "TATAlertnessSettingsAsset",
    "TATAnimSetMapping",
    "TATAnimSetTagTriggerSet",
    "TATCameraBobConfig",
    "TATCameraDipConfig",
    "TATCharacterAnimationMappingAsset",
    "TATEscalationDataAsset",
    "TATLocationLagConfig",
    "TATMapSpriteDataAsset",
    "TATMatchQuestDescription",
    "TATPeriodicChirpEmitterToolSettings",
    "TATPitchOffsetConfig",
    "TATPlayerGlobalMaterialParameterConfig",
    "TATPostMatchFeedbackTipDataAsset",
    "TATRotationLagConfig",
    "TATTransientMapActorDataAsset",
    "TATTutorialScript",
    "TATUIColorsData",
    "UtilityBehaviorSet",
    "UtilityStateEvaluator",
]

# Pinned inventory, measured from the dump2 census
# (/tmp/opencode/dump2/static_extract/class_assets.json counts, missing=[]).
# Drift refuses: a silently dropped class must fail normalize, not shrink.
EXPECTED_COUNTS = {
    "AimOffsetBlendSpace": 1,
    "BlendSpace": 8,
    "BlendSpace1D": 5,
    "InteractMontageMappingAsset": 4,
    "OSEGameplayAbilitySet": 39,
    "OSEGameplayEffectSet": 11,
    "OSELedgeAnimSet": 4,
    "OSEMantleAnimSet": 7,
    "OSEPingSystemInfoAsset": 1,
    "OSERadialSettingsAsset": 1,
    "OSESyncedAnimationDataAsset": 10,
    "SyncedAnimationCharacterMontagesAsset": 4,
    "TATAICombatCombosAsset": 1,
    "TATAlertnessSettingsAsset": 1,
    "TATAnimSetMapping": 6,
    "TATAnimSetTagTriggerSet": 1,
    "TATCameraBobConfig": 1,
    "TATCameraDipConfig": 1,
    "TATCharacterAnimationMappingAsset": 4,
    "TATEscalationDataAsset": 4,
    "TATLocationLagConfig": 1,
    "TATMapSpriteDataAsset": 1,
    "TATMatchQuestDescription": 2,
    "TATPeriodicChirpEmitterToolSettings": 2,
    "TATPitchOffsetConfig": 1,
    "TATPlayerGlobalMaterialParameterConfig": 1,
    "TATPostMatchFeedbackTipDataAsset": 1,
    "TATRotationLagConfig": 1,
    "TATTransientMapActorDataAsset": 1,
    "TATTutorialScript": 7,
    "TATUIColorsData": 1,
    "UtilityBehaviorSet": 1,
    "UtilityStateEvaluator": 1,
}

# Families emitted typed below. Every other TARGET class is counted in
# ``counts`` (drift-pinned) but not emitted: its consumer lane owns the
# emission (e.g. OSEGameplayAbilitySet -> parse_gas.py).
EMITTED = {
    "InteractMontageMappingAsset",
    "OSEMantleAnimSet",
    "OSELedgeAnimSet",
    "TATCharacterAnimationMappingAsset",
    "TATAnimSetMapping",
    "TATAnimSetTagTriggerSet",
    "SyncedAnimationCharacterMontagesAsset",
    "OSESyncedAnimationDataAsset",
    "BlendSpace",
    "BlendSpace1D",
    "AimOffsetBlendSpace",
}


def fail(message):
    raise SystemExit(f"parse_class_assets: REFUSING: {message}")


def ref_name(ref):
    """UObject ref -> quoted object name, or None (packaged paths verbatim
    in ``path`` fields where the dump authors them)."""
    if not isinstance(ref, dict):
        return None
    s = ref.get("ObjectName") or ""
    if "'" in s:
        return s.split("'")[1] or None
    return s or None


def ref_class(ref):
    if not isinstance(ref, dict):
        return None
    s = ref.get("ObjectName") or ""
    return s.split("'")[0] or None


def tag_of(node):
    if isinstance(node, dict):
        tag = node.get("TagName") or (node.get("Key") or {}).get("TagName")
        return tag
    return None


def num(value, default=None):
    if isinstance(value, bool):
        return default
    if isinstance(value, (int, float)):
        return float(value)
    return default


def load_entries(path):
    raw = json.loads(Path(path).read_text())
    if isinstance(raw, dict):
        return [raw]
    if isinstance(raw, list):
        return [e for e in raw if isinstance(e, dict)]
    return []


def scan(repo):
    """Scan ``<repo>/extracted/json`` -> {class: [(rel, entry, siblings)]}.

    ``siblings`` is the by-Name map of the same package (synced timeline
    task/action resolution). Fail-closed on a missing tree; a malformed
    file is recorded and refused in build() via the pinned counts.
    """
    root = Path(repo) / "extracted" / "json"
    if not root.is_dir():
        fail(f"extracted json tree missing: {root}")
    wanted = set(TARGETS)
    found = {c: [] for c in TARGETS}
    errors = []
    for path in sorted(root.rglob("*.json")):
        try:
            entries = load_entries(path)
        except (OSError, json.JSONDecodeError) as e:
            errors.append(f"{path.relative_to(root)}: {e}")
            continue
        by_name = {}
        for e in entries:
            if e.get("Name"):
                by_name[e["Name"]] = e
        rel = str(path.relative_to(root))
        for e in entries:
            t = e.get("Type")
            if t in wanted:
                found[t].append((rel, e, by_name))
    return found, errors


# --- per-family typed extractors (verbatim fields, no interpretation) ---


def enum_tail(value):
    """'EOSEMantleAnimMovement::MovingOnGround' -> 'MovingOnGround'."""
    if isinstance(value, str) and "::" in value:
        return value.rsplit("::", 1)[-1]
    return value


def extract_mantle(props):
    mode = enum_tail(props.get("RequiredMode") or "")
    anims = []
    for a in props.get("Animations") or []:
        if not isinstance(a, dict):
            fail(f"mantle Animations row is not an object: {a!r}")
        height = num(a.get("Height"))
        if height is None:
            fail(f"mantle row without Height: {a!r}")
        anims.append({"height_cm": height, "montage": ref_name(a.get("Montage"))})
    anims.sort(key=lambda r: r["height_cm"])
    return {
        "required_mode": mode,
        "required_speed_cm_s": num(props.get("RequiredSpeed")),
        "animations": anims,
    }


def extract_ledge(props):
    mode = enum_tail(props.get("RequiredMode") or "")
    anims = []
    for a in props.get("Animations") or []:
        if not isinstance(a, dict):
            fail(f"ledge Animations row is not an object: {a!r}")
        hr = a.get("HeightRange") or {}
        anims.append(
            {
                "height_offset_cm": num(a.get("HeightOffset")),
                "height_range_cm": {
                    "min": num(hr.get("min")),
                    "max": num(hr.get("max")),
                },
                "auto_eject": a.get("AutoEject") is True,
                "root_target_offset_cm": a.get("RootTargetOffset"),
                "montage": ref_name(a.get("Montage")),
            }
        )
    return {"required_mode": mode, "animations": anims}


def extract_interact(props):
    instant = {}
    for e in props.get("_instantInteractMontages") or []:
        if not isinstance(e, dict):
            fail(f"interact instant row is not an object: {e!r}")
        tag = tag_of(e)
        if not tag:
            fail(f"interact instant row without TagName: {e!r}")
        instant[tag] = ref_name(e.get("Value"))
    hold = {}
    for e in props.get("_holdInteractMontages") or []:
        if not isinstance(e, dict):
            fail(f"interact hold row is not an object: {e!r}")
        tag = tag_of(e)
        if not tag:
            fail(f"interact hold row without TagName: {e!r}")
        value = e.get("Value") or {}
        # Hold values are FSoftObjectPath-shaped ({AssetPathName,
        # SubPathString}); keep the authored path verbatim + the clip
        # name derived from its last segment (no invented clip).
        asset_path = value.get("AssetPathName") or ""
        hold[tag] = {
            "montage": asset_path.rsplit(".", 1)[-1] or None,
            "asset_path": asset_path,
            "sub_path": value.get("SubPathString") or "",
        }
    return {
        "instant": instant,
        "fallback_instant": ref_name(props.get("_fallbackInstantInteractMontage")),
        "hold": hold,
    }


def extract_character_mapping(props):
    out = {}
    for e in props.get("AnimationTagToMontage") or []:
        if not isinstance(e, dict):
            fail(f"character-binding row is not an object: {e!r}")
        tag = tag_of(e)
        if not tag:
            fail(f"character-binding row without TagName: {e!r}")
        out[tag] = ref_name(e.get("Value"))
    return out


def extract_animset_mapping(props):
    by_tag = {}
    for e in props.get("AnimSetsByTag") or []:
        if not isinstance(e, dict):
            fail(f"animset-by-tag row is not an object: {e!r}")
        tag = tag_of(e)
        if not tag:
            fail(f"animset-by-tag row without TagName: {e!r}")
        by_tag[tag] = ref_name(e.get("Value"))
    return {
        "default_anim_set": ref_name(props.get("DefaultAnimSet")),
        "by_tag": by_tag,
    }


def extract_animset_triggers(props):
    out = []
    for t in props.get("AnimSetTriggers") or []:
        if not isinstance(t, dict):
            fail(f"animset-trigger row is not an object: {t!r}")
        out.append(
            {
                "required_tag": tag_of(t.get("RequiredTag") or {}),
                "anim_set_tag": tag_of(t.get("AnimSetTag") or {}),
                "priority": num(t.get("Priority")),
            }
        )
    return out


def extract_synced(props):
    sets = []
    for s in props.get("CharacterMontageSets") or []:
        if not isinstance(s, dict):
            fail(f"synced CharacterMontageSets row is not an object: {s!r}")
        sets.append(
            {
                "animation_type_tag": tag_of(s.get("AnimationTypeTag") or {}),
                "source_montages": [ref_name(m) for m in s.get("SourceMontages") or []],
                "target_montages": [ref_name(m) for m in s.get("TargetMontages") or []],
            }
        )
    return sets


def _ref_local_name(ref):
    """'Class\\'Asset:Sub_1\\'' ref -> exported object 'Sub_1'."""
    name = ref_name(ref)
    if not name:
        return None
    return name.split(":", 1)[-1].split(".", 1)[0] or None


def extract_synced_data(props, siblings):
    sad = props.get("SyncedAnimationData") or {}
    if not isinstance(sad, dict):
        fail(f"synced-data SyncedAnimationData is not an object: {sad!r}")
    alignment = sad.get("Alignment") or {}
    constraints = [
        {"class": ref_class(c), "name": _ref_local_name(c)}
        for c in sad.get("Constraints") or []
        if isinstance(c, dict)
    ]

    def action_classes(refs):
        out = []
        for ref in refs or []:
            if not isinstance(ref, dict):
                continue
            local = _ref_local_name(ref)
            obj = siblings.get(local) if local else None
            out.append(
                {
                    "class": (obj or {}).get("Type") or ref_class(ref),
                    "name": local,
                }
            )
        return out

    row = {
        "animation_type_tag": tag_of(sad.get("AnimationTypeTag") or {}),
        "alignment": {
            "relative_position_cm": alignment.get("RelativePosition"),
            "relative_rotation_deg": alignment.get("RelativeRotation"),
            "duration_s": num(alignment.get("duration")),
            "avatar_scale_mode": enum_tail(alignment.get("AvatarScaleMode") or ""),
        },
        "constraints": constraints,
        "target_timeline_task": _ref_local_name(sad.get("TargetTimelineTask") or {}),
        "target_end_actions": action_classes(sad.get("TargetEndAbilityActions")),
        "source_timeline_task": _ref_local_name(sad.get("SourceTimelineTask") or {}),
        "source_activate_actions": action_classes(
            sad.get("SourceActivateAbilityActions")
        ),
        "source_animation_complete_actions": action_classes(
            sad.get("SourceAnimationCompleteActions")
        ),
    }
    # bEnabled / IsPlayerInvulnerableForDuration / SnapControlRotation /
    # SourceForceCrouchState / SetSourceMovementMode+SourceMovementMode
    # are authored on only some rows; emit verbatim when present so the
    # shipped-disabled rows (Directional Front/Left/Right) stay disabled.
    for key, out_key in (
        ("bEnabled", "enabled"),
        ("IsPlayerInvulnerableForDuration", "player_invulnerable_for_duration"),
        ("SnapControlRotation", "snap_control_rotation"),
        ("SourceForceCrouchState", "source_force_crouch_state"),
        ("SetSourceMovementMode", "set_source_movement_mode"),
        ("SourceMovementMode", "source_movement_mode"),
    ):
        if key in sad:
            row[out_key] = sad[key]
    return row


def _blend_param(props, suffix):
    bp = props.get("BlendParameters" + suffix)
    if not isinstance(bp, dict):
        return None
    return {
        "display_name": bp.get("DisplayName"),
        "min": num(bp.get("min")),
        "max": num(bp.get("max")),
        "grid_num": bp.get("GridNum"),
        "snap_to_grid": bp.get("bSnapToGrid"),
    }


def extract_blendspace(props):
    samples = []
    for s in props.get("SampleData") or []:
        if not isinstance(s, dict):
            fail(f"blendspace SampleData row is not an object: {s!r}")
        value = s.get("SampleValue") or {}
        samples.append(
            {
                "animation": ref_name(s.get("Animation")),
                "sample_value": {
                    "x": num(value.get("X")),
                    "y": num(value.get("Y")),
                    "z": num(value.get("Z")),
                },
                "rate_scale": num(s.get("RateScale"), 1.0),
            }
        )
    bsd = props.get("BlendSpaceData") or {}
    triangles = []
    for t in bsd.get("Triangles") or []:
        if not isinstance(t, dict):
            fail(f"blendspace triangle row is not an object: {t!r}")
        verts = []
        for suffix in ("", "[1]", "[2]"):
            v = t.get("Vertices" + suffix) or {}
            verts.append({"x": num(v.get("X")), "y": num(v.get("Y"))})
        triangles.append(
            {
                "sample_indices": [
                    t.get("SampleIndices"),
                    t.get("SampleIndices[1]"),
                    t.get("SampleIndices[2]"),
                ],
                "vertices": verts,
            }
        )
    segments = []
    for seg in bsd.get("Segments") or []:
        if not isinstance(seg, dict):
            fail(f"blendspace segment row is not an object: {seg!r}")
        segments.append(
            {
                "sample_indices": [
                    seg.get("SampleIndices"),
                    seg.get("SampleIndices[1]"),
                ],
                "vertices_uv": [
                    seg.get("Vertices"),
                    seg.get("Vertices[1]"),
                ],
            }
        )
    grid_samples = [
        {
            "indices": [g.get("Indices"), g.get("Indices[1]"), g.get("Indices[2]")],
            "weights": [g.get("Weights"), g.get("Weights[1]"), g.get("Weights[2]")],
        }
        for g in (props.get("GridSamples") or [])
        if isinstance(g, dict)
    ]
    return {
        "blend_parameters": [
            _blend_param(props, ""),
            _blend_param(props, "[1]"),
        ],
        "dimension_indices": props.get("DimensionIndices"),
        "interpolate_using_grid": props.get("bInterpolateUsingGrid"),
        "target_weight_interpolation_speed_per_sec": num(
            props.get("TargetWeightInterpolationSpeedPerSec")
        ),
        "samples": samples,
        "triangles": triangles,
        "segments": segments,
        "grid_samples": grid_samples,
        "skeleton": ref_name(props.get("Skeleton") or {}),
    }


EXTRACTORS = {
    "OSEMantleAnimSet": extract_mantle,
    "OSELedgeAnimSet": extract_ledge,
    "InteractMontageMappingAsset": extract_interact,
    "TATCharacterAnimationMappingAsset": extract_character_mapping,
    "TATAnimSetMapping": extract_animset_mapping,
    "TATAnimSetTagTriggerSet": extract_animset_triggers,
    "SyncedAnimationCharacterMontagesAsset": extract_synced,
    "BlendSpace": extract_blendspace,
    "BlendSpace1D": extract_blendspace,
    "AimOffsetBlendSpace": extract_blendspace,
}


def build(repo):
    found, errors = scan(repo)
    if errors:
        fail(f"{len(errors)} malformed extracted files: {errors[:3]}")
    counts = {c: len(found.get(c) or []) for c in TARGETS}
    if counts != EXPECTED_COUNTS:
        fail(
            "count drift: expected "
            f"{json.dumps(EXPECTED_COUNTS, sort_keys=True)}, got "
            f"{json.dumps(counts, sort_keys=True)}"
        )

    def by_asset(cls):
        out = {}
        for _rel, entry, siblings in found.get(cls) or []:
            name = entry.get("Name")
            if not name:
                fail(f"{cls} entry without Name")
            props = entry.get("Properties") or {}
            if cls == "OSESyncedAnimationDataAsset":
                out[name] = extract_synced_data(props, siblings)
            else:
                out[name] = EXTRACTORS[cls](props)
        return out

    interact = by_asset("InteractMontageMappingAsset")
    mantle = by_asset("OSEMantleAnimSet")
    ledge = by_asset("OSELedgeAnimSet")
    blendspaces = {}
    blendspace_kind = {}
    for cls in ("BlendSpace", "BlendSpace1D", "AimOffsetBlendSpace"):
        for name, row in by_asset(cls).items():
            blendspaces[name] = row
            blendspace_kind[name] = cls

    # Pins from the census dossier (team08 T08-03/04/09): the Interact
    # Instance./Instant. spelling split and the AnimSetTriggers row are
    # shipped divergences; if a re-extract "fixes" them, refuse rather
    # than silently shipping a different contract.
    spellings = set()
    for row in interact.values():
        spellings.update(row["instant"].keys())
        spellings.update(row["hold"].keys())
    if not any("Instance.TriggerAlarm" in s for s in spellings):
        fail("Interact Instance.TriggerAlarm spelling vanished from census")
    if not any("Instant.TakeItem" in s for s in spellings):
        fail("Interact Instant.TakeItem spelling vanished from census")

    payload = {
        "schema": SCHEMA,
        "source": {
            "producer": "tools/parse_class_assets.py (scan inlined from "
            "tools/re/offline_dump/dump2/extract_class_assets.py)",
            "dump2_schema": SRC_SCHEMA,
            "targets": TARGETS,
            "counts": counts,
            "errors_counted": len(errors),
        },
        "counts": counts,
        "interact": interact,
        "mantle": mantle,
        "ledge": ledge,
        "character_bindings": by_asset("TATCharacterAnimationMappingAsset"),
        "anim_sets": by_asset("TATAnimSetMapping"),
        "anim_set_triggers": by_asset("TATAnimSetTagTriggerSet"),
        "synced": by_asset("SyncedAnimationCharacterMontagesAsset"),
        "synced_data": by_asset("OSESyncedAnimationDataAsset"),
        "blendspaces": blendspaces,
        "blendspace_kind": blendspace_kind,
        "validation": {
            "counts_ok": counts == EXPECTED_COUNTS,
            "all_targets_present": all(v > 0 for v in counts.values()),
            "interact_spelling_split_preserved": bool(spellings),
            "mantle_assets": len(mantle),
            "ledge_assets": len(ledge),
            "interact_assets": len(interact),
            "blendspace_assets": len(blendspaces),
            "blendspace_samples": sum(len(r["samples"]) for r in blendspaces.values()),
        },
    }
    return payload


def serialize(out):
    return json.dumps(out, indent=1, sort_keys=True) + "\n"


def _run(out_dir: Path) -> int:
    payload = build(ROOT)
    dest = Path(out_dir) / OUT_NAME
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(serialize(payload), encoding="utf-8")
    print("Wrote %s" % producer_cli.display(dest))
    print(
        "counts: mantle=%d ledge=%d interact=%d blendspaces=%d samples=%d"
        % (
            payload["validation"]["mantle_assets"],
            payload["validation"]["ledge_assets"],
            payload["validation"]["interact_assets"],
            payload["validation"]["blendspace_assets"],
            payload["validation"]["blendspace_samples"],
        )
    )
    return 0


def main(argv=None) -> int:
    global ROOT
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo",
        default=str(ROOT),
        help="repo root holding extracted/json (default: this checkout)",
    )
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=OUT_DIR,
        help=f"output directory (default: {OUT_DIR})",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="read-only: rebuild in memory and byte-compare against --out-dir",
    )
    args = parser.parse_args(argv)
    ROOT = Path(args.repo)
    if args.check:
        return producer_cli.check_build(
            lambda tmp: _run(tmp), args.out_dir, "parse_class_assets"
        )
    return _run(args.out_dir)


if __name__ == "__main__":
    sys.exit(main())
