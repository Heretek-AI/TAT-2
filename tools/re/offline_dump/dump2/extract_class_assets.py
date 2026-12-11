#!/usr/bin/env python3
"""dump2 Rung-4 producer: the remaining NEEDS-PRODUCER classes (offline).

Companion to extract_ai_graphs.py (BehaviorTree/BlackboardData/EnvQuery/
AnimBlueprint). This producer covers the other 33 classes Lane A flagged as
"exported but unparsed": animation sets/mappings, OSE ability/effect sets,
procedural-camera configs, alertness/escalation assets, UI colour data,
tutorial scripts, utility-AI assets, etc.

For each class it:
  * finds every dumped package containing an entry of that Type (the class
    entry is not always the first entry in the file),
  * copies that entry's Properties with bounded depth/array caps (RE-usable,
    no interpretation added),
  * records object counts and the path list,
  * greps game/src/**/*.gd for the class name and records hit counts (consumer
    proof / absence evidence, never a substitute for code review).

Why standalone (no `make normalize` wiring): producers write
`game/data/generated/**`, and the dump2 lane is chartered **no game/ edits**.

Usage:
  extract_class_assets.py [--repo DIR] [--out FILE]
Default out: /tmp/opencode/dump2/static_extract/class_assets.json
Schema: tat2.dump2.class_assets/1
"""

import argparse
import json
import subprocess
from pathlib import Path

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


def bound(value, depth=4, max_items=50):
    if depth <= 0:
        return (
            value
            if isinstance(value, (str, int, float, bool)) or value is None
            else "<deep>"
        )
    if isinstance(value, dict):
        out = {}
        for i, (k, v) in enumerate(value.items()):
            if i >= max_items:
                out["..."] = f"({len(value)} keys)"
                break
            out[k] = bound(v, depth - 1, max_items)
        return out
    if isinstance(value, list):
        out = [bound(v, depth - 1, max_items) for v in value[:max_items]]
        if len(value) > max_items:
            out.append(f"... ({len(value)} items)")
        return out
    return value


def consumer_hits(repo: Path, name: str) -> dict:
    src = repo / "game" / "src"
    if not src.is_dir():
        return {"error": "no game/src"}
    try:
        r = subprocess.run(
            ["grep", "-rIl", "--include=*.gd", name, str(src)],
            capture_output=True,
            text=True,
            timeout=30,
        )
        files = [f for f in r.stdout.splitlines() if f]
        return {
            "files": len(files),
            "sample": [str(Path(f).relative_to(repo)) for f in files[:5]],
        }
    except (subprocess.SubprocessError, OSError) as e:  # noqa: BLE001
        return {"error": str(e)}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--repo", default=".")
    ap.add_argument(
        "--out", default="/tmp/opencode/dump2/static_extract/class_assets.json"
    )
    args = ap.parse_args()
    repo = Path(args.repo)
    root = repo / "extracted" / "json"
    wanted = set(TARGETS)
    found = {c: [] for c in TARGETS}
    for path in sorted(root.rglob("*.json")):
        try:
            data = json.loads(path.read_text())
        except (OSError, json.JSONDecodeError):
            continue
        entries = data if isinstance(data, list) else [data]
        rel = str(path.relative_to(root))
        for e in entries:
            if not isinstance(e, dict):
                continue
            t = e.get("Type")
            if t in wanted:
                found[t].append((rel, e))
    out = {
        "schema": "tat2.dump2.class_assets/1",
        "source_root": "extracted/json",
        "targets": TARGETS,
        "classes": {},
        "missing": [],
        "counts": {},
        "consumer_hits": {},
    }
    for cls in TARGETS:
        rows = found[cls]
        out["counts"][cls] = len(rows)
        out["consumer_hits"][cls] = consumer_hits(repo, cls)
        if not rows:
            out["missing"].append(cls)
            continue
        out["classes"][cls] = [
            {
                "path": rel,
                "name": e.get("Name"),
                "properties": bound(e.get("Properties") or {}),
            }
            for rel, e in rows
        ]
    dest = Path(args.out)
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(out, indent=1))
    print(f"wrote {dest}")
    print("counts:", json.dumps(out["counts"], sort_keys=True))
    print("missing:", out["missing"])
    total = sum(out["counts"].values())
    print(f"classes_with_data={len(out['classes'])}/{len(TARGETS)} packages={total}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
