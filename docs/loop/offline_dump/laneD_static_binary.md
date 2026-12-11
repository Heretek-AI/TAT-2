# Lane D — Static Binary (UE5.5 shipped binary, no launch in this lane)

HEAD `06bd3526` (branch `rewrite`). Binary: `TAT-Win64-Shipping.exe`
sha256 `a774ee8f…5164` (matches caches; 156.6 MB, ImageBase `0x140000000`).
Writes only: this file + `tools/re/offline_dump/laneD/*`. No `game/` edits, no Godot.

## Inventory (verified live this lane)

| Source | State | Proof |
|---|---|---|
| Ghidra `DoorProject.gpr` | **ABSENT → NEEDS-GHIDRA** | `find /home/john /tmp -name DoorProject* / *.gpr`: only empty `~/w3.gpr` (0 B) + unrelated Warhammer/JSRF projects. `/tmp/tat2_re_tools/` = `No such file or directory`. `/tmp/john-ghidra/` empty. Ghidra 12.2 present (`/home/linuxbrew/.linuxbrew/share/ghidra/12.2`, `analyzeHeadless`), `tools/re/ghidra_scripts/*.java` present (11 scripts incl. `DecompileAddrs.java`, `NativeBatch08.java`, `HearingLaw.java`, `StepHeightCtor.java`, `FinalEvidence*ST.java`). |
| TatDump (`tools/re/tat_dump`, prebuilt `bin/Debug/net10.0/TatDump`) | **WORKS** | Fresh run exit 0, `mounted 22005 files`: fairy BP (54 exp, 642,054 B) + GA (25 exp, 608,889 B). Lane-A fresh dumps also present (`/tmp/opencode/laneA_fresh/`, 8 assets; DT+ST_Guard byte-identical to baseline). |
| `extracted/json` baseline | **WORKS** | 12,545 JSON; ST_Guard 1,066,377 B / 37 exp. |
| CXXHeaderDump (`tools/ue4ss/output/`, 1050 .hpp) | **WORKS as layout only** | `UTATLootInventoryComponent` @ `TAT.hpp:10772` (size `0x2B0`); `UTATItemInventoryComponent` @ `TAT.hpp:10346`. No bodies/immediates. |
| `tools/re/native/pe_slots.py`, `st_dumper.py` | present, not run | Offline PE walk (slots) not needed here; `st_dumper.py` needs live PID (runtime lane). |

## Ghidra budget: 0/2 used — NEEDS-GHIDRA (never fake decompilation)

No `-noanalysis -readOnly` query was spent: the shared project does not exist on this host,
so any `analyzeHeadless` run would need a **fresh full analysis** (prior precedent: 3,619 s,
`_fresh_08` Appendix) — outside this lane's ≤2-query budget. Prior invocations (closure08
inv1/inv2, evidence2–12) already exhausted the StateTree tick route (85-slot table, 0 tick
bodies) and the turret RTTI route (752 `.?AV`, 0 TAT) — re-spending queries there would
re-prove TERMINAL records (`docs/re_validation/INDEX.md` permanent legs).

**Exact setup to restore (owner/08 lane):**
```bash
mkdir -p /tmp/tat2_re_tools/ghidra_door/project /tmp/tat2_re_tools/ghidra_door/logs
analyzeHeadless /tmp/tat2_re_tools/ghidra_door/project DoorProject \
  -import "$HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe" \
  -scriptPath tools/re/ghidra_scripts   # full analysis ONCE (~1 h precedent), then -readOnly queries
```
Then the 2 budgeted queries (batch 20–50 decompilations each, `-noanalysis -readOnly`):
1. **Native loot roll** — class-registration anchor for `UTATLootInventoryComponent`
   (UTF-16 `TATItemInventoryComponent` @VA `0x1481b208a`; `GetRandomLootItem` string
   @VA `0x1481bec68` / off `0x81be068`; `FindRandomItemOfCategory` @VA `0x1481adeb0` /
   off `0x81ad2b0`; 0 qword refs to either string — file-scan verified this lane, so the
   anchor must come from the registration stub → exec slot, not string xref).
   Decompile: `GetRandomLootItem`, `FindRandomItemOfCategory`,
   `AuthorityMoveLootToOtherInventory`, `IsValidLootIndex`, `GetInventorySlotMaxCapacity`.
   Unblocks: `05-38` percent semantics (STILL_UNVERIFIED), `C2-05-02` semantics leg,
   `07F-38`-adjacent capacity charge (`cycle2_07` G-B1/G-B2).
2. **Native StateTree/hearing helpers already mostly TERMINAL** — only spend if (1) leaves
   headroom: `TATStateTreeTaskSetIndividualKnowledge` exec (strings @VA `0x1480a2ce8` /
   `0x1480a36c8`) and `UOSECharacterMovement` ctor (`MaxStepHeight`/`GravityScale` defaults,
   `05-33`/M7 TERMINAL). Justification: StateTree *tick* is proven runtime-dispatch
   (evidence12: registrar `FUN_144c3f9f0` decompiled, no tick body in binary) — do **not**
   re-query tick bodies; query only the named task/ctor bodies above.

## Static findings this lane (no launch needed)

### ST_Guard is fully readable offline — prototype built
`tools/re/offline_dump/laneD/ST_Guard.behaviour.md` (626 lines): Mermaid `stateDiagram-v2`
(126 states, 148 edges) + transition table + node/constants table (160 nodes).
Decode (verified): `Transitions[t].State.Index`=target; `States[s].TransitionsBegin/Num`=owner;
task→state via `Nodes[].InstanceDataHandle.StateHandle.Index`;
`Transitions[t].ConditionsBegin` indexes **condition nodes 82..159** (payload in
`SharedInstanceData.Structs[handle.Index]`); constants via `InstanceTemplateIndex` →
`DefaultInstanceData.Structs[idx]`. Forced-state roots proven: `Root(S0) --GameplayTagChange-->
In Smoke(S121)` [N82 `Status.InSmoke` + N83 `Condition.Negative`(invert)], `Unconcious(S118)`
[N84 `Condition.Negative.Unconscious`], `Cower(S115)` [N85 `Status.Cowering` + N86],
`Forced Agro(S124)` [N87 `AI.Targeting.Actor.ForcedAgroTarget`]. This is the readable format
the port's hand FSM (`guard_ai.gd`, StateTree shadow-only #442) can be diffed against —
authored structure is 100% static; only the engine tick dispatch is runtime.

### Fairy percent-roll: BP side closed, native body is the named gap
Fresh TatDump decode (`tools/re/offline_dump/laneD/fairy_try_pickpocket.md`): 32-stmt
`TryPickpocketLoot` — `GetRandomLootItem(outType,outIndex,Minor=1.0,Major=6.0)` (fairy CDO
owner) → `IsLootIdentifierValid` → `AuthorityMoveLootToOtherInventory(...,true)` only on
success → else deterministic `TryPickpocketKey(Item.Key)`. GA CDO Major=3.0 is dead
(0 `GetRandomLootItem` calls in fresh GA bytecode). Remaining unknown is exactly the native
body's distribution rule — Ghidra query 1 above, or a bounded runtime cross-check (below).

## Coverage census (by logic kind)

| Kind | Statically recoverable | Runtime-only remainder |
|---|---|---|
| Data tables / CDO defaults / constants | ~100% (12,545 JSON + fresh TatDump; DT/CDO/GE/DA) | — |
| BP control/data flow | ~100% for assets with ScriptBytecode (JSON decode; `.bytecode.txt` drops names — use JSON) | — |
| StateTree/BT structure (states, transitions, conditions, task constants, linked subtrees) | ~100% authored graph (21 ST assets decoded; ST_Guard 126/148/160) | tick *execution* semantics (engine `UBrainComponent` dispatch; proven no static body) |
| Native class layouts / fields / enums | ~100% (CXXHeaderDump 1050 hpp + usmap) | — |
| Native function bodies (loot roll, hearing decay, turret ctor defaults, FOV math) | Partial: anchored bodies decompiled in prior rounds (door/FOV ctors, slot-64 chains); loot/hearing/turret bodies anchorless (0-hit RTTI/string-xref proofs) | Live values under execution (GDB `st_dumper` route exists, prior rounds) |
| Render/material/animation runtime | Static graphs stripped from shipped pkgs (proven); DXIL semantics TERMINAL | GPU/Wwise live behaviour only |
| **Overall** | **~80–85% of logic is statically recoverable** (all authored data/graphs/layouts); the residue is native bodies + runtime dispatch/render, each with a named owner above. | |

## Runtime cross-check: SKIPPED (named-gap rule)

No Steam launch this lane. The only runtime-decidable gap is `GetRandomLootItem`'s
distribution rule, and it is also statically decidable once query 1 runs — launching the
game to sample its RNG output would spend the lane's only budgeted runtime on a question
Ghidra answers deterministically. (Lane B's `launch_headless.sh` + `st_dumper.py` remain
the sanctioned route if query 1 fails to anchor.)

## Exact unattended pipeline (static-first; one command per stage)

```bash
# 1) Fresh cooked dumps (no launch, ~30 s)
timeout 600 tools/re/offline_dump/laneA/batch_export.sh /tmp/opencode/laneA_fresh
# 2) Readable graphs (this lane)
python3 tools/re/offline_dump/laneD/stguard_to_mermaid.py \
  extracted/json/AI/StateTrees/ST_Guard.json tools/re/offline_dump/laneD/ST_Guard.behaviour.md
# 3) NEEDS-GHIDRA restore (once, ~1 h) then query 1 (≤2 readOnly invocations, batched)
analyzeHeadless /tmp/tat2_re_tools/ghidra_door/project DoorProject \
  -process TAT-Win64-Shipping.exe -noanalysis -readOnly \
  -Dtat.re.logs=/tmp/tat2_re_tools/ghidra_door/logs \
  -scriptPath tools/re/ghidra_scripts -postScript DecompileAddrs.java <anchors…>
# 4) Only if (3) fails to anchor: Lane-B bounded runtime (≤300 s, timeout-wrapped, auto-kill)
tools/re/offline_dump/laneB/launch_headless.sh --seconds 180 --probe
```

## Remaining runtime-only gaps (precise)
- `GetRandomLootItem` distribution (percent vs weight, minor/major precedence, empty-bucket) — static via query 1; runtime sampling only as fallback.
- StateTree tick *timing*/condition-eval order — engine dispatch, no static body (TERMINAL-static; `st_dumper` capture semantics already recorded in prior rounds).
- Hearing decay constants + turret swivel/lead values — CDO-owned where serialized; native immediates anchorless (0-hit proofs stand).
- GPU/Wwise/physics live outcomes — out of scope for a static lane by definition.
