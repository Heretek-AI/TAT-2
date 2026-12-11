#!/usr/bin/env python3
"""Lane D prototype: ST_Guard.json (TatDump) -> Mermaid stateDiagram + constants tables.
Usage: stguard_to_mermaid.py <ST_Guard.json> <out.md>
Decoding (verified live on this asset):
  States[i].TransitionsBegin/Num -> owning state for Transitions[]
  Transitions[t].State.Index     -> target state index
  Nodes[] InstanceDataHandle.StateHandle.Index -> state owning the task/condition node
  Nodes[].InstanceTemplateIndex.Value -> DefaultInstanceData...Structs[idx] (constants)
  SharedInstanceData...Structs[SharedInstanceData Index] -> condition payload (e.g. TagToMatch)
"""

import json, pathlib, re, sys, collections

src, out = sys.argv[1], sys.argv[2]
d = json.loads(pathlib.Path(src).read_text())
e = next(x for x in d if x.get("Type") == "StateTree")
p = e["Properties"]
states = p["States"]
trans = p["Transitions"]
nodes = p["Nodes"]["Structs"]
shared = p["SharedInstanceData"]["Data"]["InstanceStructs"]["Structs"]
defaults = p["DefaultInstanceData"]["Data"]["InstanceStructs"]["Structs"]


def sid(s):
    return "S%d" % s


def label(s):
    return states[s]["Name"]


owner = {}
for i, s in enumerate(states):
    for j in range(s.get("TransitionsNum", 0)):
        owner[s["TransitionsBegin"] + j] = i
tasks_by_state = collections.defaultdict(list)
conds = {}
for ni, n in enumerate(nodes):
    h = n.get("InstanceDataHandle", {}) or {}
    sh = (h.get("StateHandle") or {}).get("Index")
    src_t = h.get("Source", "")
    if sh is not None and sh != 65535 and "InstanceData" in src_t:
        tasks_by_state[sh].append(n)
    if "SharedInstanceData" in src_t:
        idx = h.get("Index")
        tmpl = (n.get("InstanceTemplateIndex") or {}).get("Value")
        payload = shared[idx] if idx is not None and idx < len(shared) else {}
        conds[ni] = (n.get("Name"), payload, tmpl, ni)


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
    return " + ".join(parts) if parts else ""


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


L = []
L.append("# ST_Guard — human-readable behaviour graph (Lane D prototype)")
L.append("")
L.append(
    "Source: `extracted/json/AI/StateTrees/ST_Guard.json` (TatDump, byte-identical to fresh Lane-A re-export) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`"
)
L.append(
    f"Counts: states={len(states)} transitions={len(trans)} nodes={len(nodes)} (tasks/conditions/evaluators) · Params={[x.get('Name') for x in p['Parameters']['PropertyDescs']]}"
)
L.append("")
L.append("## Mermaid stateDiagram (hierarchy flattened; `[*]` = enterable via event)")
L.append("")
L.append("```mermaid")
L.append("stateDiagram-v2")
L.append("    classDef forced fill:#f8d7da,stroke:#842029")
L.append("    classDef combat fill:#fff3cd,stroke:#664d03")
for i, s in enumerate(states):
    nm = label(i)
    note = task_str(i)
    linked = (s.get("LinkedAsset") or {}).get("ObjectName", "")
    desc = (
        nm
        + (" → " + linked.split("'")[1] if linked else "")
        + (f" :: {note}" if note else "")
    )
    desc = desc.replace('"', "'").replace("[", "(").replace("]", ")")
    L.append(f'    state "{desc}" as {sid(i)}')
L.append("")
TG = collections.Counter(t["Trigger"].split("::")[-1] for t in trans)
for ti, t in enumerate(trans):
    o = owner.get(ti)
    tgt = t["State"]["Index"]
    if o is None or tgt >= len(states):
        continue
    trig = t["Trigger"].split("::")[-1]
    ev = ((t.get("RequiredEvent") or {}).get("Tag") or {}).get("TagName", "None")
    cs = cond_str(t)
    lbl = f"{trig}:{ev}" + (f" | {cs}" if cs else "")
    lbl = lbl.replace('"', "'").replace("[", "(").replace("]", ")")[:110]
    L.append(f'    {sid(o)} --> {sid(tgt)} : "{lbl}"')
L.append("```")
L.append("")
L.append("## Transition table (owner → target · trigger · event · conditions)")
L.append("")
L.append(
    "| # | Owner | → Target | Trigger | Event | Conditions (SharedInstanceData[idx]) |"
)
L.append("|---|---|---|---|---|---|")
for ti, t in enumerate(trans):
    o = owner.get(ti)
    tgt = t["State"]["Index"]
    cs = (
        "; ".join(
            f"[{t.get('ConditionsBegin', 0) + k}] {cond_str({'ConditionsNum': 1, 'ConditionsBegin': t.get('ConditionsBegin', 0) + k})}"
            for k in range(t.get("ConditionsNum", 0))
        )
        or "—"
    )
    L.append(
        f"| T{ti} | {label(o) if o is not None else '?'} | {label(tgt) if tgt < len(states) else tgt} | {t['Trigger'].split('::')[-1]} | {((t.get('RequiredEvent') or {}).get('Tag') or {}).get('TagName')} | {cs} |"
    )
L.append("")
L.append("## Node/constants table (task/condition · owning state · template constants)")
L.append("")
L.append(
    "| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |"
)
L.append("|---|---|---|---|---|")
for ni, n in enumerate(nodes):
    h = n.get("InstanceDataHandle", {}) or {}
    sh = (h.get("StateHandle") or {}).get("Index")
    tmpl = (n.get("InstanceTemplateIndex") or {}).get("Value")
    c = defaults[tmpl] if tmpl is not None and tmpl < len(defaults) else {}
    cs = json.dumps(c)[:220].replace("|", "\\|")
    st = (
        label(sh)
        if sh is not None and sh != 65535 and sh < len(states)
        else ("global/cond" if sh == 65535 else str(sh))
    )
    L.append(f"| N{ni} | {n.get('Name')} | {st} | {tmpl} | `{cs}` |")
L.append("")
L.append("## Linked subtrees")
L.append("")
for i, s in enumerate(states):
    la = s.get("LinkedAsset")
    if la:
        L.append(f"- S{i} `{label(i)}` → `{la.get('ObjectPath')}`")
L.append("")
pathlib.Path(out).write_text("\n".join(L) + "\n")
print(f"wrote {out}: states={len(states)} trans={len(trans)} nodes={len(nodes)}")
