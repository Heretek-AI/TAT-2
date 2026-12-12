#!/usr/bin/env python3
"""AI/anim graph producer: BehaviorTree / BlackboardData / EnvQuery /
AnimBlueprint dumps -> ``game/data/generated/ai/ai_graphs.json``.

Input: the raw extracted dumps under ``extracted/json/**``, read DIRECTLY
(no ``/tmp`` intermediate). The dump2 standalone extraction
(``tools/re/offline_dump/dump2/extract_ai_graphs.py``, schema
``tat2.dump2.ai_graphs/1``) is inlined here as :func:`scan_dump2` so a
fresh checkout can regenerate with a plain ``make normalize`` run; the
result is then joined against the same raw entries for the node/test
parameters the dump2 summary drops (BT children, EQS generator/test
params).

Output: ``game/data/generated/ai/ai_graphs.json`` (schema
``tat2.ai_graphs/1``). Wired into ``Makefile`` NORMALIZERS (RE-5 Top-1,
2026-12-11), so ``make normalize`` refreshes it alongside every other
producer. ``--check`` rebuilds the payload in memory and byte-compares
it against the file on disk (exit 1 on missing/drift).

Fail-closed: a missing ``extracted/json`` tree, count drift away from
the pinned 1/1/11/50 inventory, any recorded extraction error, an
untyped blackboard key, or an EQS with no options all REFUSE with
SystemExit. Nothing is ever emitted silently-empty.

The ``port_join`` section lists, for each EQS/BB question the port
already answers with a hand-rolled constant or selection rule, the
invented symbol + live file:line -- those rows are the C7 handoff for
replacing the invention with this runtime. Nothing here edits guard
code.

Usage:
  parse_ai_graphs.py [--repo DIR] [--out FILE] [--check] [--src FILE]
Defaults: --repo = repo root, --out = game/data/generated/ai/ai_graphs.json.
``--src`` is a legacy override: feed a pre-extracted dump2
``tat2.dump2.ai_graphs/1`` file instead of scanning ``extracted/json``
(tests use it to prove count/key drift still refuses).
"""

import argparse
import json
import sys
from pathlib import Path

EXPECTED_COUNTS = {
    "behavior_trees": 1,
    "blackboards": 1,
    "env_queries": 11,
    "anim_blueprints": 50,
}
SRC_SCHEMA = "tat2.dump2.ai_graphs/1"
OUT_SCHEMA = "tat2.ai_graphs/1"
GENERATED_REL = "game/data/generated/ai/ai_graphs.json"
BUCKETS = ("behavior_trees", "blackboards", "env_queries", "anim_blueprints")

# EQS questions the port answers today without the EQS runtime. Each row is
# re-verified against the live source line at build time (``verified``);
# a stale citation refuses rather than shipping a wrong pointer. ``kind``
# distinguishes a value invented outright from an authored value merely
# transcribed as a constant, and from a selection rule standing in for
# generator+filter+scorer evaluation.
HANDOFF_ROWS = [
    {
        "symbol": "WANDER_RADIUS_M",
        "file": "game/src/ai/civilian_npc.gd",
        "needle": "WANDER_RADIUS_M",
        "kind": "invented",
        "substitutes_for": "EQS_FindCivilianCowerPoint",
        "note": "civilian _pick_new_target rolls a random point in a +-6 m "
        "box; the authored query is a contextual-locations generator "
        "filtered by distance and trace, not a uniform box roll.",
    },
    {
        "symbol": "investigation_point",
        "file": "game/src/ai/hearing_data.gd",
        "needle": "static func investigation_point(",
        "kind": "invented_selection",
        "substitutes_for": "EQS_FindInitialInvestigationLocation",
        "note": "hearing picks the band-midpoint on the stim->listener ray; "
        "the authored query generates an AI-dependent donut around the "
        "target location and scores by distance/pathfinding.",
    },
    {
        "symbol": "EQS_MIN_RANGE_M",
        "file": "game/src/ai/ranged_attack.gd",
        "needle": "const EQS_MIN_RANGE_M",
        "kind": "authored_value_transcribed",
        "substitutes_for": "EQS_FindRangedAttackLocation",
        "note": "2..10 m band transcribed from EnvQueryTest_Distance "
        "FloatValueMin/Max (200..1000 cm); the grid generator + trace "
        "filter are not evaluated, only the band edges are spent.",
    },
]


def fail(message):
    raise SystemExit(f"parse_ai_graphs: REFUSING: {message}")


def load_entries(path):
    raw = json.loads(Path(path).read_text())
    if isinstance(raw, dict):
        return [raw]
    if isinstance(raw, list):
        return [e for e in raw if isinstance(e, dict)]
    return []


def by_name(entries):
    return {e.get("Name"): e for e in entries if e.get("Name")}


def ref_name(ref):
    if not isinstance(ref, dict):
        return None
    s = ref.get("ObjectName") or ""
    return s.split("'")[1] if "'" in s else (s or None)


def ref_class(ref):
    if not isinstance(ref, dict):
        return None
    s = ref.get("ObjectName") or ""
    return s.split("'")[0] or None


def dv(props, key):
    """UE DefaultValue wrapper -> bare value; anything else verbatim."""
    v = (props or {}).get(key)
    if isinstance(v, dict) and "DefaultValue" in v:
        return v["DefaultValue"]
    return v


def scalar_params(props):
    """Every scalar / DefaultValue-scalar property, verbatim.

    Struct and ref properties are excluded here -- refs surface via the
    ``context``/``sub_generators`` fields instead, so nothing authored is
    silently dropped from the runtime's view.
    """
    out = {}
    for key, value in (props or {}).items():
        bare = (
            value.get("DefaultValue")
            if isinstance(value, dict) and "DefaultValue" in value
            else value
        )
        if isinstance(bare, (str, int, float, bool)):
            out[key] = bare
    return out


def context_class(props, key):
    ref = (props or {}).get(key)
    return ref_class(ref) if isinstance(ref, dict) else None


# --- dump2 scan, inlined from tools/re/offline_dump/dump2/extract_ai_graphs.py
# Behaviour is byte-compatible with that standalone producer: lenient
# per-file load, bucket by first-entry Type (ABP by generated-class /
# AnimGraphNode_* sniff), per-asset exceptions recorded in ``errors``.
# The pinned EXPECTED_COUNTS check in build() is what makes a silently
# skipped malformed bucket file fail closed instead of shrinking output.


def _scan_load_entries(path):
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


def _quoted_name(s):
    """'BlackboardKeyType_Object\\'BB_NPC_Base:...\\'' -> 'BlackboardKeyType_Object'."""
    if not isinstance(s, str):
        return None
    if "'" in s:
        return s.split("'")[0] or None
    return s.rsplit("/", 1)[-1].rsplit(".", 1)[-1] or None


def _key_type_name(o):
    return _quoted_name((o or {}).get("ObjectName")) if isinstance(o, dict) else None


def _ref_path_name(r):
    if not isinstance(r, dict):
        return None
    s = r.get("ObjectName") or r.get("ObjectPath") or ""
    if "'" in s:
        return s.split("'")[1]
    return s or None


def _extract_blackboard(o):
    keys = []
    for k in (o.get("Properties") or {}).get("Keys") or []:
        if not isinstance(k, dict):
            continue
        keys.append(
            {
                "name": k.get("EntryName"),
                "type": _key_type_name(k.get("KeyType")),
                "instance_synced": k.get("bInstanceSynced"),
            }
        )
    return {"keys": keys}


def _extract_bt(o):
    p = o.get("Properties") or {}
    return {
        "root_node": _ref_path_name(p.get("RootNode")),
        "blackboard": _ref_path_name(p.get("BlackboardAsset")),
    }


def _extract_eqs(o):
    p = o.get("Properties") or {}
    opts = [_ref_path_name(x) for x in p.get("Options") or []]
    return {"query_name": p.get("QueryName"), "options": [x for x in opts if x]}


def _extract_abp(entries):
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


def _is_abp(entries):
    for e in entries:
        p = e.get("Properties") or {}
        if e.get("Type") == "AnimBlueprintGeneratedClass":
            return True
        if any(k.startswith("AnimGraphNode_") for k in p):
            return True
    return False


def scan_dump2(repo):
    """Scan ``<repo>/extracted/json`` into the dump2-shaped summary dict.

    Fail-closed on a missing extraction tree; per-asset extraction
    exceptions are recorded in ``errors`` (build() refuses on any).
    """
    root = Path(repo) / "extracted" / "json"
    if not root.is_dir():
        fail(f"extracted json tree missing: {root}")
    out = {
        "schema": SRC_SCHEMA,
        "source_root": "extracted/json",
        **{b: {} for b in BUCKETS},
        "errors": [],
    }
    counts = {b: 0 for b in BUCKETS}
    for path in sorted(root.rglob("*.json")):
        entries = _scan_load_entries(path)
        if not entries:
            continue
        rel = str(path.relative_to(root))
        try:
            if _is_abp(entries):
                out["anim_blueprints"][rel] = _extract_abp(entries)
                counts["anim_blueprints"] += 1
                continue
            o = entries[0]
            typ = o.get("Type")
            fn = {
                "BehaviorTree": _extract_bt,
                "BlackboardData": _extract_blackboard,
                "EnvQuery": _extract_eqs,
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
        except Exception as e:  # noqa: BLE001 - recorded, build() refuses on any
            out["errors"].append(f"{rel}: {e}")
    out["counts"] = counts
    return out


def enrich_bt(root, rel, summary):
    entries = by_name(load_entries(root / "extracted" / "json" / rel))
    root_ref = summary.get("root_node") or ""
    root_local = root_ref.split(":")[-1]
    root_entry = entries.get(root_local) or {}
    children = []
    for child in (root_entry.get("Properties") or {}).get("Children") or []:
        task_ref = (child or {}).get("ChildTask")
        task_local = (ref_name(task_ref) or "").split(":")[-1]
        task_entry = entries.get(task_local) or {}
        children.append(
            {
                "decorators": [
                    ref_class(d) for d in (child or {}).get("Decorators") or []
                ],
                "task": {
                    "class": (task_entry.get("Type") or ref_class(task_ref)),
                    "name": task_local,
                    "params": {
                        k: dv(task_entry.get("Properties") or {}, k)
                        for k in ("WaitTime",)
                        if dv(task_entry.get("Properties") or {}, k) is not None
                    },
                },
            }
        )
    return {
        "name": rel.rsplit("/", 1)[-1].removesuffix(".json"),
        "blackboard": summary.get("blackboard"),
        "root": {
            "class": root_entry.get("Type") or ref_class({"ObjectName": root_ref}),
            "name": root_local,
            "children": children,
        },
    }


def enrich_eqs(root, rel, summary):
    entries = by_name(load_entries(root / "extracted" / "json" / rel))
    options = []
    for opt_ref in summary.get("options") or []:
        opt_local = opt_ref.split(":")[-1]
        opt_entry = entries.get(opt_local) or {}
        opt_props = opt_entry.get("Properties") or {}
        gen_ref = opt_props.get("Generator")
        gen_local = (ref_name(gen_ref) or "").split(":")[-1]
        gen_entry = entries.get(gen_local) or {}
        gen_props = gen_entry.get("Properties") or {}
        subs = [
            ref_class(s)
            for s in gen_props.get("Generators") or []
            if isinstance(s, dict)
        ]
        tests = []
        for test_ref in opt_props.get("Tests") or []:
            test_local = (ref_name(test_ref) or "").split(":")[-1]
            t_entry = entries.get(test_local) or {}
            t_props = t_entry.get("Properties") or {}
            tests.append(
                {
                    "class": t_entry.get("Type") or ref_class(test_ref),
                    "name": test_local,
                    "params": scalar_params(t_props),
                    "context": {
                        k: context_class(t_props, k)
                        for k in ("DistanceTo", "Context")
                        if context_class(t_props, k)
                    },
                }
            )
        options.append(
            {
                "name": opt_local,
                "generator": {
                    "class": gen_entry.get("Type") or ref_class(gen_ref),
                    "name": gen_local,
                    "params": scalar_params(gen_props),
                    "sub_generators": subs,
                },
                "tests": tests,
            }
        )
    return {"query_name": summary.get("query_name"), "options": options}


def verify_handoff(root):
    rows = []
    for row in HANDOFF_ROWS:
        path = root / row["file"]
        if not path.exists():
            fail(f"handoff source missing: {row['file']} ({row['symbol']})")
        lines = path.read_text().splitlines()
        line_no = next((i + 1 for i, l in enumerate(lines) if row["needle"] in l), None)
        if line_no is None:
            fail(
                f"handoff citation stale: {row['needle']!r} not found in "
                f"{row['file']} ({row['symbol']})"
            )
        rows.append(
            {
                "symbol": row["symbol"],
                "file": row["file"],
                "line": line_no,
                "kind": row["kind"],
                "substitutes_for": row["substitutes_for"],
                "note": row["note"],
                "verified": True,
            }
        )
    return rows


def blackboard_join(root, bb_keys):
    names = [k["name"] for k in bb_keys]
    referenced = set()
    for rel in (
        "game/src/ai/guard_ai.gd",
        "game/src/ai/civilian_npc.gd",
        "game/src/ai/hearing_data.gd",
        "game/src/ai/sight_model.gd",
    ):
        text = (root / rel).read_text() if (root / rel).exists() else ""
        for name in names:
            if f'"{name}"' in text or name in text:
                referenced.add(name)
    return {
        "blackboard_key_refs": sorted(referenced),
        "blackboard_keys_unreferenced": sorted(set(names) - referenced),
    }


def _load_src(src_path):
    src = Path(src_path)
    if not src.exists():
        fail(f"source missing: {src}")
    try:
        data = json.loads(src.read_text())
    except (OSError, json.JSONDecodeError) as e:
        fail(f"source malformed ({src}): {e}")
    if not isinstance(data, dict) or data.get("schema") != SRC_SCHEMA:
        fail(
            f"source schema is not {SRC_SCHEMA!r}: "
            f"{(data or {}).get('schema') if isinstance(data, dict) else type(data)}"
        )
    return data


def build(repo, src_path=None):
    root = Path(repo)
    data = _load_src(src_path) if src_path is not None else scan_dump2(root)
    counts = data.get("counts") or {}
    if counts != EXPECTED_COUNTS:
        fail(f"count drift: expected {EXPECTED_COUNTS}, got {counts}")
    for bucket, expected in EXPECTED_COUNTS.items():
        actual = len(data.get(bucket) or {})
        if actual != expected:
            fail(f"bucket {bucket}: expected {expected} entries, got {actual}")
    errors = data.get("errors") or []
    if errors:
        fail(f"source carries {len(errors)} extraction errors: {errors[:3]}")

    blackboards = {}
    all_typed = True
    for rel, summary in (data.get("blackboards") or {}).items():
        keys = summary.get("keys") or []
        for key in keys:
            if not key.get("name") or not key.get("type"):
                fail(f"blackboard key without name/type in {rel}: {key}")
            if not isinstance(key.get("instance_synced"), bool):
                fail(f"blackboard key without instance_synced in {rel}: {key}")
        blackboards[rel] = {
            "name": rel.rsplit("/", 1)[-1].removesuffix(".json"),
            "keys": keys,
        }
    if data.get("blackboards") and not blackboards:
        all_typed = False

    env_queries = {}
    for rel, summary in (data.get("env_queries") or {}).items():
        if not summary.get("options"):
            fail(f"EQS with no options: {rel}")
        env_queries[rel] = enrich_eqs(root, rel, summary)

    behavior_trees = {
        rel: enrich_bt(root, rel, summary)
        for rel, summary in (data.get("behavior_trees") or {}).items()
    }

    bb_keys = []
    for bb in blackboards.values():
        bb_keys.extend(bb["keys"])

    out = {
        "schema": OUT_SCHEMA,
        "source": {
            "producer": "tools/parse_ai_graphs.py (scan inlined from "
            "tools/re/offline_dump/dump2/extract_ai_graphs.py)",
            "dump2_schema": SRC_SCHEMA,
            "counts": counts,
            "errors_counted": len(errors),
        },
        "counts": counts,
        "behavior_trees": behavior_trees,
        "blackboards": blackboards,
        "env_queries": env_queries,
        "anim_blueprints": data.get("anim_blueprints") or {},
        "port_join": {
            "handoff_rows": verify_handoff(root),
            **blackboard_join(root, bb_keys),
        },
        "validation": {
            "counts_ok": counts == EXPECTED_COUNTS,
            "all_bb_keys_typed": all_typed,
            "all_eqs_have_options": all(q["options"] for q in env_queries.values()),
        },
    }
    return out


def serialize(out):
    return json.dumps(out, indent=1, sort_keys=True) + "\n"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--repo",
        default=str(Path(__file__).resolve().parent.parent),
    )
    ap.add_argument(
        "--src",
        default=None,
        help="legacy override: pre-extracted dump2 ai_graphs JSON "
        "instead of scanning extracted/json directly",
    )
    ap.add_argument("--out", default=GENERATED_REL)
    ap.add_argument(
        "--check",
        action="store_true",
        help="rebuild in memory and byte-compare against --out; "
        "exit 1 on missing/drift (writes nothing)",
    )
    args = ap.parse_args(argv)
    out = build(args.repo, args.src)
    dest = (
        Path(args.repo) / args.out
        if not Path(args.out).is_absolute()
        else Path(args.out)
    )
    if args.check:
        expected = serialize(out)
        if not dest.is_file():
            print(
                f"parse_ai_graphs --check: FAIL missing {dest}; "
                "regenerate with `python3 tools/parse_ai_graphs.py`",
                file=sys.stderr,
            )
            return 1
        if dest.read_text() != expected:
            print(
                f"parse_ai_graphs --check: FAIL drift at {dest} "
                "(output does not match a fresh rebuild from extracted/json)",
                file=sys.stderr,
            )
            return 1
        print(f"parse_ai_graphs --check PASS counts={out['counts']} -> {dest}")
        return 0
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(serialize(out))
    print(f"wrote {dest}")
    print("counts:", out["counts"], "errors:", out["source"]["errors_counted"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
