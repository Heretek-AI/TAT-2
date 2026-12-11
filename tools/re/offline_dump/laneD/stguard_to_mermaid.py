#!/usr/bin/env python3
"""Lane D: StateTree/BehaviourTree JSON (TatDump) -> Mermaid graph + constants tables.

Generalized cycle-3: works on ALL StateTree assets in the static corpus
(extracted/json/AI/StateTrees/** Type==StateTree) + the one BehaviourTree
(BT_WaitInfinite), not only ST_Guard. Original single-file CLI preserved.

Usage:
  stguard_to_mermaid.py <asset.json> <out.md>           # single asset (ST or BT)
  stguard_to_mermaid.py --all <outdir>                  # batch: every ST + BT -> <outdir>/*.behaviour.md + summary.json/.csv
  stguard_to_mermaid.py --all <outdir> --corpus extracted/json

Decoding (verified live on ST_Guard; generalized):
  States[i].TransitionsBegin/Num -> owning state for Transitions[]
  Transitions[t].State.Index     -> target state (65534 = subtree EXIT on complete, 65533 = FAIL/parent-fail on OnStateFailed, 65535 = invalid)
  Nodes[] InstanceDataHandle.StateHandle.Index -> state owning the task/condition node
  Nodes[].InstanceTemplateIndex.Value -> DefaultInstanceData...Structs[idx] (constants)
  SharedInstanceData...Structs[SharedInstanceData Index] -> condition payload (e.g. TagToMatch)
  Assets lacking SharedInstanceData/Parameters (ST_OffNavLink, small subtrees) convert with empty tables.
Flags (never silent): MISSING-ASSET (LinkedAsset/EQS ref absent from corpus),
TEMPLATE-OOR, CONDITION-NO-PAYLOAD, TARGET-SENTINEL, NO-SCHEMA.
"""

import json, pathlib, re, sys, collections, csv, glob

EXIT_SENTINEL = 65534  # OnStateCompleted -> return to parent (subtree exit)
FAIL_SENTINEL = (
    65533  # OnStateFailed/OnTick -> fail to parent (observed 15x in subtrees)
)
INVALID_HANDLE = 65535


def corpus_index(corpus_root):
    """Set of '/Game/...' logical paths present as extracted/json/**/*.json."""
    idx = set()
    root = pathlib.Path(corpus_root)
    for f in root.rglob("*.json"):
        rel = f.relative_to(root).as_posix()[:-5]  # strip .json
        idx.add("/Game/" + rel)
    return idx


def linked_logical(la):
    if not la:
        return None
    p = la.get("ObjectPath") or ""
    return p.rsplit(".", 1)[0] if p else None


def sid(s):
    return "S%d" % s


def convert_state_tree(path, corpus_idx):
    d = json.loads(pathlib.Path(path).read_text())
    hits = [x for x in d if x.get("Type") == "StateTree"]
    if not hits:
        raise ValueError("no StateTree export")
    e = hits[0]
    p = e["Properties"]
    states = p.get("States") or []
    trans = p.get("Transitions") or []
    nodes = ((p.get("Nodes") or {}).get("Structs")) or []
    shared = (
        ((p.get("SharedInstanceData") or {}).get("Data") or {}).get("InstanceStructs")
        or {}
    ).get("Structs") or []
    defaults = (
        ((p.get("DefaultInstanceData") or {}).get("Data") or {}).get("InstanceStructs")
        or {}
    ).get("Structs") or []
    params = [
        x.get("Name") for x in ((p.get("Parameters") or {}).get("PropertyDescs") or [])
    ]

    flags = []
    if "SharedInstanceData" not in p:
        flags.append("NO-SHARED-INSTANCE-DATA")
    if "Parameters" not in p:
        flags.append("NO-PARAMETERS")

    def label(s):
        return states[s]["Name"] if 0 <= s < len(states) else f"#{s}"

    owner = {}
    for i, s in enumerate(states):
        for j in range(s.get("TransitionsNum", 0)):
            t = s.get("TransitionsBegin", 0) + j
            if t in owner:
                flags.append(f"DUP-TRANSITION-OWNER T{t}")
            owner[t] = i

    tasks_by_state = collections.defaultdict(list)
    conds = {}
    for ni, n in enumerate(nodes):
        h = n.get("InstanceDataHandle") or {}
        sh = (h.get("StateHandle") or {}).get("Index")
        src_t = h.get("Source", "") or ""
        if sh is not None and sh != INVALID_HANDLE and "InstanceData" in src_t:
            if sh >= len(states):
                flags.append(f"NODE-STATEHANDLE-OOR N{ni} S{sh}")
            else:
                tasks_by_state[sh].append(n)
        if "SharedInstanceData" in src_t or "SharedInstanceDataObject" in src_t:
            idx = h.get("Index")
            tmpl = (n.get("InstanceTemplateIndex") or {}).get("Value")
            if idx is None or idx >= len(shared):
                flags.append(f"CONDITION-NO-PAYLOAD N{ni}")
                payload = {}
            else:
                payload = shared[idx]
            conds[ni] = (n.get("Name"), payload, tmpl, ni)
        tmpl = (n.get("InstanceTemplateIndex") or {}).get("Value")
        if tmpl is not None and defaults and tmpl >= len(defaults):
            flags.append(f"TEMPLATE-OOR N{ni} tmpl={tmpl}/{len(defaults)}")

    def cond_str(t):
        parts = []
        for k in range(t.get("ConditionsNum", 0)):
            ci = t.get("ConditionsBegin", 0) + k
            if ci in conds:
                nm, pl, _, ni2 = conds[ci]
                tag = (
                    ((pl.get("TagToMatch") or {}).get("TagName"))
                    or ((pl.get("RequiredGameplayTag") or {}).get("TagName"))
                    or ((pl.get("RequiredTag") or {}).get("TagName"))
                    or ""
                )
                parts.append(f"N{ni2} {nm}" + (f"[{tag}]" if tag else ""))
            else:
                parts.append(f"N{ci} <unresolved>")
        return " + ".join(parts)

    def task_str(si):
        ts = []
        for n in tasks_by_state.get(si, []):
            tmpl = (n.get("InstanceTemplateIndex") or {}).get("Value")
            c = defaults[tmpl] if tmpl is not None and tmpl < len(defaults) else {}
            bits = []
            for kk in (
                "Duration",
                "Time",
                "Delay",
                "AlertnessLevel",
                "TargetLocation",
                "EQSQuery",
            ):
                if kk in c:
                    bits.append(f"{kk}={c[kk]}")
            ts.append(n.get("Name") + ("(" + ",".join(bits) + ")" if bits else ""))
        return "; ".join(ts)

    linked = []
    for i, s in enumerate(states):
        la = s.get("LinkedAsset")
        if la:
            log = linked_logical(la)
            present = log in corpus_idx
            linked.append(
                {
                    "state": i,
                    "name": label(i),
                    "path": la.get("ObjectPath"),
                    "present": present,
                }
            )
            if not present:
                flags.append(f"MISSING-ASSET S{i} {la.get('ObjectPath')}")

    # EQS / object refs inside default constants -> missing-asset flags
    eqs_refs = []

    def walk(o, where):
        if isinstance(o, dict):
            op = o.get("ObjectPath")
            if op and isinstance(op, str) and op.startswith("/Game/"):
                log = op.rsplit(".", 1)[0]
                if log not in corpus_idx:
                    eqs_refs.append((where, op))
            for v in o.values():
                walk(v, where)
        elif isinstance(o, list):
            for v in o:
                walk(v, where)

    walk(defaults, "defaults")
    for w, op in eqs_refs[:20]:
        flags.append(f"MISSING-CONST-ASSET {w} {op}")

    L = []
    L.append(f"# {pathlib.Path(path).stem} — human-readable behaviour graph (Lane D)")
    L.append("")
    L.append(
        f"Source: `{path}` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`"
    )
    L.append(
        f"Counts: states={len(states)} transitions={len(trans)} nodes={len(nodes)} "
        f"(tasks={sum(len(v) for v in tasks_by_state.values())} conditions={len(conds)}) · Params={params}"
    )
    L.append(f"Flags: {sorted(set(flags)) if flags else 'none'}")
    L.append("")
    L.append("## Mermaid stateDiagram (hierarchy flattened)")
    L.append("")
    L.append("```mermaid")
    L.append("stateDiagram-v2")
    for i, s in enumerate(states):
        nm = label(i)
        note = task_str(i)
        la = s.get("LinkedAsset")
        linked_name = (
            la.get("ObjectPath", "").split("/")[-1].split(".")[0] if la else ""
        )
        desc = (
            nm
            + (" → " + linked_name if linked_name else "")
            + (f" :: {note}" if note else "")
        )
        desc = desc.replace('"', "'").replace("[", "(").replace("]", ")")
        L.append(f'    state "{desc}" as {sid(i)}')
    L.append("")
    for ti, t in enumerate(trans):
        o = owner.get(ti)
        tgt = (t.get("State") or {}).get("Index")
        if o is None or tgt is None:
            continue
        if tgt == EXIT_SENTINEL:
            tgt_sid = "[*] exit"
        elif tgt == FAIL_SENTINEL:
            tgt_sid = "[*] fail"
        elif tgt >= len(states) or tgt == INVALID_HANDLE:
            flags.append(f"TARGET-SENTINEL T{ti} -> {tgt}")
            continue
        else:
            tgt_sid = sid(tgt)
        trig = (t.get("Trigger") or "").split("::")[-1]
        ev = ((t.get("RequiredEvent") or {}).get("Tag") or {}).get("TagName", "None")
        cs = cond_str(t)
        lbl = f"{trig}:{ev}" + (f" | {cs}" if cs else "")
        lbl = lbl.replace('"', "'").replace("[", "(").replace("]", ")")[:110]
        L.append(f'    {sid(o)} --> {tgt_sid} : "{lbl}"')
    L.append("```")
    L.append("")
    L.append("## Transition table (owner → target · trigger · event · conditions)")
    L.append("")
    L.append("| # | Owner | → Target | Trigger | Event | Conditions |")
    L.append("|---|---|---|---|---|---|")
    for ti, t in enumerate(trans):
        o = owner.get(ti)
        tgt = (t.get("State") or {}).get("Index")
        tgt_s = (
            "EXIT(65534)"
            if tgt == EXIT_SENTINEL
            else (
                "FAIL(65533)"
                if tgt == FAIL_SENTINEL
                else (
                    label(tgt)
                    if tgt is not None and 0 <= tgt < len(states)
                    else str(tgt)
                )
            )
        )
        cs = cond_str(t) or "—"
        L.append(
            f"| T{ti} | {label(o) if o is not None else '?'} | {tgt_s} | {(t.get('Trigger') or '').split('::')[-1]} | {((t.get('RequiredEvent') or {}).get('Tag') or {}).get('TagName')} | {cs.replace('|', '/')} |"
        )
    L.append("")
    L.append(
        "## Node/constants table (task/condition · owning state · template constants)"
    )
    L.append("")
    L.append(
        "| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |"
    )
    L.append("|---|---|---|---|---|")
    for ni, n in enumerate(nodes):
        h = n.get("InstanceDataHandle") or {}
        sh = (h.get("StateHandle") or {}).get("Index")
        tmpl = (n.get("InstanceTemplateIndex") or {}).get("Value")
        c = defaults[tmpl] if tmpl is not None and tmpl < len(defaults) else {}
        cs = json.dumps(c)[:220].replace("|", "\\|")
        st = (
            label(sh)
            if sh is not None and sh != INVALID_HANDLE and sh < len(states)
            else ("global/cond" if sh == INVALID_HANDLE else str(sh))
        )
        L.append(f"| N{ni} | {n.get('Name')} | {st} | {tmpl} | `{cs}` |")
    L.append("")
    L.append("## Linked subtrees")
    L.append("")
    for lk in linked:
        L.append(
            f"- S{lk['state']} `{lk['name']}` → `{lk['path']}` present={lk['present']}"
        )
    if not linked:
        L.append("- (none)")
    L.append("")
    summary = {
        "asset": pathlib.Path(path).stem,
        "kind": "StateTree",
        "source": str(path),
        "states": len(states),
        "transitions": len(trans),
        "nodes": len(nodes),
        "tasks": sum(len(v) for v in tasks_by_state.values()),
        "conditions": len(conds),
        "linked": linked,
        "flags": sorted(set(flags)),
        "params": params,
    }
    return "\n".join(L) + "\n", summary


def convert_behavior_tree(path, corpus_idx):
    d = json.loads(pathlib.Path(path).read_text())
    bt = next((x for x in d if x.get("Type") == "BehaviorTree"), None)
    if not bt:
        raise ValueError("no BehaviorTree export")
    props = bt.get("Properties") or {}
    root = props.get("RootNode") or {}
    bb = (props.get("BlackboardAsset") or {}).get("ObjectPath", "")
    bb_present = (bb.rsplit(".", 1)[0] in corpus_idx) if bb else False
    L = []
    L.append(f"# {pathlib.Path(path).stem} — behaviour graph (Lane D, BehaviourTree)")
    L.append("")
    L.append(
        f"Source: `{path}` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`"
    )
    L.append(
        f"RootNode: `{root.get('ObjectPath')}` · BlackboardAsset: `{bb}` present={bb_present}"
    )
    L.append("")
    L.append("## Tree")
    L.append("")
    L.append("```mermaid")
    L.append("graph TD")
    for e in d:
        t, nm = e.get("Type", "?"), e.get("Name", "?")
        pr = e.get("Properties") or {}
        if t == "BTComposite_Selector":
            L.append(f'    root["{nm} Selector"]')
            for ch in pr.get("Children") or []:
                ct = (ch.get("ChildTask") or {}).get("ObjectName", "?")
                L.append(f'    task["{ct}"]')
                L.append("    root --> task")
        elif t == "BTTask_Wait":
            L.append(
                f'    wait["{nm} WaitTime={((pr.get("WaitTime") or {}).get("DefaultValue"))}"]'
            )
    L.append("```")
    L.append("")
    L.append("| Export | Type | Properties |")
    L.append("|---|---|---|")
    for e in d:
        L.append(
            f"| {e.get('Name')} | {e.get('Type')} | `{json.dumps(e.get('Properties'))[:300]}` |"
        )
    L.append("")
    flags = [] if bb_present else [f"MISSING-ASSET blackboard {bb}"]
    summary = {
        "asset": pathlib.Path(path).stem,
        "kind": "BehaviorTree",
        "source": str(path),
        "states": 0,
        "transitions": 0,
        "nodes": len(d),
        "tasks": 1,
        "conditions": 0,
        "linked": [
            {"state": 0, "name": "BlackboardAsset", "path": bb, "present": bb_present}
        ],
        "flags": flags,
        "params": [],
    }
    return "\n".join(L) + "\n", summary


def convert_file(path, corpus_idx):
    text = pathlib.Path(path).read_text()
    if (
        '"BehaviorTree"' in text
        and '"StateTree"' not in text.split('"BehaviorTree"')[0]
    ):
        # cheap pre-check; authoritative check inside converters
        pass
    try:
        return convert_state_tree(path, corpus_idx)
    except ValueError:
        return convert_behavior_tree(path, corpus_idx)


def main():
    args = sys.argv[1:]
    if args and args[0] == "--all":
        outdir = pathlib.Path(args[1])
        corpus = "extracted/json"
        if "--corpus" in args:
            corpus = args[args.index("--corpus") + 1]
        outdir.mkdir(parents=True, exist_ok=True)
        idx = corpus_index(corpus)
        assets = (
            sorted(glob.glob("extracted/json/AI/StateTrees/ST_*.json"))
            + sorted(glob.glob("extracted/json/AI/StateTrees/SubTrees/ST_*.json"))
            + sorted(
                glob.glob("extracted/json/AI/BehaviorTrees/**/*.json", recursive=True)
            )
        )
        summaries, failures = [], []
        for f in assets:
            try:
                md, s = convert_file(f, idx)
                (outdir / f"{pathlib.Path(f).stem}.behaviour.md").write_text(md)
                summaries.append(s)
                print(
                    f"OK {s['asset']}: states={s['states']} trans={s['transitions']} nodes={s['nodes']} flags={s['flags']}"
                )
            except Exception as ex:
                failures.append({"asset": f, "error": repr(ex)})
                print(f"FAIL {f}: {ex!r}")
        (outdir / "summary.json").write_text(
            json.dumps({"assets": summaries, "failures": failures}, indent=1) + "\n"
        )
        with open(outdir / "summary.csv", "w", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(
                [
                    "asset",
                    "kind",
                    "states",
                    "transitions",
                    "nodes",
                    "tasks",
                    "conditions",
                    "flags",
                ]
            )
            for s in summaries:
                w.writerow(
                    [
                        s["asset"],
                        s["kind"],
                        s["states"],
                        s["transitions"],
                        s["nodes"],
                        s["tasks"],
                        s["conditions"],
                        ";".join(s["flags"]),
                    ]
                )
        print(
            f"batch: {len(summaries)} converted, {len(failures)} failures -> {outdir}"
        )
        return
    src, out = args[0], args[1]
    idx = corpus_index("extracted/json")
    md, s = convert_file(src, idx)
    pathlib.Path(out).write_text(md)
    print(
        f"wrote {out}: states={s['states']} trans={s['transitions']} nodes={s['nodes']} flags={s['flags']}"
    )


if __name__ == "__main__":
    main()
