#!/usr/bin/env python3
"""dump2 Rung-4 producer: AI/anim graph extraction (standalone, no game/ edits).

Lane A called BehaviorTree / BlackboardData / EnvQuery / AnimBlueprint
"exported but unparsed" (86-class list). This producer turns those TatDump
JSONs into one RE-usable file so a consumer can be written against it:

  BehaviorTree   -> blackboard asset + root composite
  BlackboardData -> keys (name, key type, instance-synced)
  EnvQuery       -> query name + option objects
  AnimBlueprint  -> target skeleton, graph-node classes, saved-pose groups

Why standalone rather than wired into `make normalize`: every repo producer
writes `game/data/generated/**` (Makefile NORMALIZERS), and the dump2 lane is
chartered **no game/ edits**. Output lands in the dump tree; wiring it into
the pipeline is a fix-lane ticket with this script as input.

Usage:
  extract_ai_graphs.py [--repo DIR] [--out FILE]
Defaults: --repo = cwd, --out = /tmp/opencode/dump2/static_extract/ai_graphs.json
"""

import argparse
import json
from pathlib import Path

BUCKETS = ("behavior_trees", "blackboards", "env_queries", "anim_blueprints")


def load_entries(path):
    try:
        raw = json.loads(Path(path).read_text())
    except (OSError, json.JSONDecodeError):
        return []
    if isinstance(raw, dict):
        return [raw]
    if not isinstance(raw, list):
        return []
    out = []
    for e in raw:
        if isinstance(e, dict):
            out.append(e)
        elif isinstance(e, list):
            out.extend(x for x in e if isinstance(x, dict))
    return out


def quoted_name(s):
    """'BlackboardKeyType_Object\\'BB_NPC_Base:...\\'' -> 'BlackboardKeyType_Object'."""
    if not isinstance(s, str):
        return None
    if "'" in s:
        return s.split("'")[0] or None
    return s.rsplit("/", 1)[-1].rsplit(".", 1)[-1] or None


def key_type_name(o):
    return quoted_name((o or {}).get("ObjectName")) if isinstance(o, dict) else None


def ref_path_name(r):
    if not isinstance(r, dict):
        return None
    s = r.get("ObjectName") or r.get("ObjectPath") or ""
    if "'" in s:
        return s.split("'")[1]
    return s or None


def extract_blackboard(o):
    keys = []
    for k in (o.get("Properties") or {}).get("Keys") or []:
        if not isinstance(k, dict):
            continue
        keys.append(
            {
                "name": k.get("EntryName"),
                "type": key_type_name(k.get("KeyType")),
                "instance_synced": k.get("bInstanceSynced"),
            }
        )
    return {"keys": keys}


def extract_bt(o):
    p = o.get("Properties") or {}
    return {
        "root_node": ref_path_name(p.get("RootNode")),
        "blackboard": ref_path_name(p.get("BlackboardAsset")),
    }


def extract_eqs(o):
    p = o.get("Properties") or {}
    opts = [ref_path_name(x) for x in p.get("Options") or []]
    return {"query_name": p.get("QueryName"), "options": [x for x in opts if x]}


def extract_abp(entries):
    node_keys, skel, pose_groups = [], None, []
    for e in entries:
        p = e.get("Properties") or {}
        if e.get("Type") == "AnimBlueprintGeneratedClass":
            s = p.get("TargetSkeleton")
            if isinstance(s, dict):
                name = s.get("ObjectName") or ""
                skel = name.split("'")[1] if "'" in name else None
            pose_groups = [
                g.get("Key")
                for g in p.get("OrderedSavedPoseIndicesMap") or []
                if isinstance(g, dict) and g.get("Key")
            ]
        node_keys += [k for k in p if k.startswith("AnimGraphNode_")]
    return {
        "target_skeleton": skel,
        "graph_node_classes": sorted({k.rsplit("_", 1)[0] for k in node_keys}),
        "graph_node_count": len(node_keys),
        "saved_pose_groups": pose_groups[:40],
    }


def is_abp(entries):
    for e in entries:
        p = e.get("Properties") or {}
        if e.get("Type") == "AnimBlueprintGeneratedClass":
            return True
        if any(k.startswith("AnimGraphNode_") for k in p):
            return True
    return False


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--repo", default=".")
    ap.add_argument(
        "--out", default="/tmp/opencode/dump2/static_extract/ai_graphs.json"
    )
    args = ap.parse_args()
    root = Path(args.repo) / "extracted" / "json"
    out = {
        "schema": "tat2.dump2.ai_graphs/1",
        "source_root": "extracted/json",
        **{b: {} for b in BUCKETS},
        "errors": [],
    }
    counts = {b: 0 for b in BUCKETS}
    for path in sorted(root.rglob("*.json")):
        entries = load_entries(path)
        if not entries:
            continue
        rel = str(path.relative_to(root))
        try:
            if is_abp(entries):
                out["anim_blueprints"][rel] = extract_abp(entries)
                counts["anim_blueprints"] += 1
                continue
            o = entries[0]
            typ = o.get("Type")
            fn = {
                "BehaviorTree": extract_bt,
                "BlackboardData": extract_blackboard,
                "EnvQuery": extract_eqs,
            }.get(typ)
            if fn is None:
                continue
            bucket = {
                "BehaviorTree": "behavior_trees",
                "BlackboardData": "blackboards",
                "EnvQuery": "env_queries",
            }[typ]
            out[bucket][rel] = fn(o)
            counts[bucket] += 1
        except Exception as e:  # noqa: BLE001 - fail soft per asset, record it
            out["errors"].append(f"{rel}: {e}")
    out["counts"] = counts
    dest = Path(args.out)
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(out, indent=1))
    print(f"wrote {dest}")
    print("counts:", counts, "errors:", len(out["errors"]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
