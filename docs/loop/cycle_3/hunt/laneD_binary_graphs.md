# Lane D (cycle 3 FINALE) — STATIC BINARY / BEHAVIOUR-GRAPH COMPLETENESS

**Branch/head:** `rewrite-2 @1a67a246` · **Date:** 2026-12-10 ·
**Writes (Depth-0):** this file + `tools/re/offline_dump/laneD/batch_cycle3/` only.
No `game/` edits, no Godot, no launch, no commits by this lane.
**Prior-session artifacts reused:** extended converter
`tools/re/offline_dump/laneD/stguard_to_mermaid.py` (committed `1a67a246`),
`ST_Guard.behaviour.md`, `fairy_try_pickpocket.md`, interim
`docs/loop/offline_dump/laneD_static_binary.md`. (`/tmp/opencode/huntD/` absent
this session — `ls: No such file or directory`; everything below re-derived
live, nothing carried on trust.)

> Verdict up front: **graphs 22/22 converted, 0 failures, 0 dangling refs ·
> Ghidra 0/2 used (NEEDS-GHIDRA, project absent again) · citation refutations
> 0 · native gaps 7 named (0 runtime-only that is not also Ghidra) ·
> irreducible live set 6.**

## 1. Behaviour-graph completeness — ALL assets, not a sample

**Enumeration (live this session).** Corpus = `extracted/json/**/*.json`
filtered by export `Type`, not by filename prefix (filename `ST_*` matches
79 files incl. StringTables/structs — rejected):

```text
$ grep -rl '"Type": "StateTree"' extracted/json --include="*.json" | wc -l
21
$ grep -rl '"Type": "BehaviorTree"' extracted/json --include="*.json"
extracted/json/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json   (1)
```

The 21 StateTrees are exactly `extracted/json/AI/StateTrees/{ST_Civilian,
ST_Guard,ST_OffNavLink}.json` (3) + `SubTrees/` (18). False friends verified
non-StateTree: `ST_HauntstableTrailPoint` = `UserDefinedStruct`,
`ST_LootInfo`/`ST_Missions_OldManor_Clues` = `StringTable`.

**Batch run (verbatim tail):**

```bash
$ python3 tools/re/offline_dump/laneD/stguard_to_mermaid.py --all /tmp/opencode/laneD_batch
OK ST_Civilian: states=73 trans=82 nodes=90 flags=['NO-PARAMETERS']
OK ST_Guard: states=126 trans=148 nodes=160 flags=[]
OK ST_OffNavLink: states=3 trans=2 nodes=2 flags=['NO-PARAMETERS', 'NO-SHARED-INSTANCE-DATA']
OK ST_ClueGiving: states=9 trans=4 nodes=12 flags=[]
OK ST_InvestigateStims_Civilian: states=6 trans=3 nodes=10 flags=[]
OK ST_InvestigateStims_Guard: states=17 trans=22 nodes=17 flags=[]
OK ST_Patrol: states=23 trans=22 nodes=28 flags=[]
OK ST_SmartObject_DefensiveSpot: states=3 trans=2 nodes=3 flags=['NO-PARAMETERS']
OK ST_Standby_Guards: states=4 trans=4 nodes=4 flags=['NO-SHARED-INSTANCE-DATA']
OK ST_Subtree_Combat: states=52 trans=57 nodes=73 flags=[]
OK ST_Subtree_Combat_ActivateAttack: states=4 trans=4 nodes=6 flags=[]
OK ST_Subtree_Combat_Hauntstable: states=22 trans=21 nodes=27 flags=[]
OK ST_Subtree_Flee: states=32 trans=26 nodes=51 flags=[]
OK ST_Subtree_GeneralInvestigateStim: states=23 trans=26 nodes=20 flags=[]
OK ST_Subtree_IntruderNoLongerSuspicious: states=4 trans=3 nodes=3 flags=['NO-SHARED-INSTANCE-DATA']
OK ST_Subtree_Lockdown: states=13 trans=12 nodes=9 flags=['NO-SHARED-INSTANCE-DATA']
OK ST_Subtree_ReviveNPC: states=16 trans=15 nodes=16 flags=[]
OK ST_Subtree_SpottedIntruderReaction: states=4 trans=3 nodes=3 flags=['NO-SHARED-INSTANCE-DATA']
OK ST_Subtree_SpottedIntruderReaction_Hauntstable: states=4 trans=3 nodes=3 flags=['NO-SHARED-INSTANCE-DATA']
OK ST_Subtree_TryActivateAlarm: states=4 trans=3 nodes=2 flags=['NO-PARAMETERS', 'NO-SHARED-INSTANCE-DATA']
OK ST_TriggerFlee_Civilian: states=17 trans=5 nodes=27 flags=[]
OK BT_WaitInfinite: states=0 trans=0 nodes=3 flags=[]
batch: 22 converted, 0 failures -> /tmp/opencode/laneD_batch
```

Per-asset outputs copied to `tools/re/offline_dump/laneD/batch_cycle3/`
(22 `*.behaviour.md` + `summary.json`/`summary.csv`). Regenerate:
`python3 tools/re/offline_dump/laneD/stguard_to_mermaid.py --all <outdir>`.

### Per-asset table

| Asset | Kind | States | Trans | Nodes | Tasks | Conds | Flags (converter) |
|---|---|---:|---:|---:|---:|---:|---|
| ST_Guard | StateTree | 126 | 148 | 160 | 79 | 80 | — |
| ST_Subtree_Combat | StateTree | 52 | 57 | 73 | 36 | 37 | — |
| ST_Civilian | StateTree | 73 | 82 | 90 | 47 | 43 | NO-PARAMETERS |
| ST_Subtree_Flee | StateTree | 32 | 26 | 51 | 32 | 19 | — |
| ST_Patrol | StateTree (SubTrees/) | 23 | 22 | 28 | 19 | 9 | — |
| ST_Subtree_GeneralInvestigateStim | StateTree | 23 | 26 | 20 | 19 | 1 | — |
| ST_Subtree_Combat_Hauntstable | StateTree | 22 | 21 | 27 | 15 | 12 | — |
| ST_InvestigateStims_Guard | StateTree | 17 | 22 | 17 | 7 | 10 | — |
| ST_TriggerFlee_Civilian | StateTree | 17 | 5 | 27 | 19 | 8 | — |
| ST_Subtree_ReviveNPC | StateTree | 16 | 15 | 16 | 11 | 5 | — |
| ST_Subtree_Lockdown | StateTree | 13 | 12 | 9 | 9 | 0 | NO-SHARED-INSTANCE-DATA |
| ST_ClueGiving | StateTree | 9 | 4 | 12 | 8 | 4 | — |
| ST_InvestigateStims_Civilian | StateTree | 6 | 3 | 10 | 2 | 8 | — |
| ST_Subtree_Combat_ActivateAttack | StateTree | 4 | 4 | 6 | 4 | 2 | — |
| ST_Standby_Guards | StateTree | 4 | 4 | 4 | 4 | 0 | NO-SHARED-INSTANCE-DATA |
| ST_Subtree_IntruderNoLongerSuspicious | StateTree | 4 | 3 | 3 | 3 | 0 | NO-SHARED-INSTANCE-DATA |
| ST_Subtree_SpottedIntruderReaction | StateTree | 4 | 3 | 3 | 3 | 0 | NO-SHARED-INSTANCE-DATA |
| ST_Subtree_SpottedIntruderReaction_Hauntstable | StateTree | 4 | 3 | 3 | 3 | 0 | NO-SHARED-INSTANCE-DATA |
| ST_OffNavLink | StateTree | 3 | 2 | 2 | 2 | 0 | NO-PARAMETERS; NO-SHARED-INSTANCE-DATA |
| ST_SmartObject_DefensiveSpot | StateTree | 3 | 2 | 3 | 2 | 1 | NO-PARAMETERS |
| ST_Subtree_TryActivateAlarm | StateTree | 4 | 3 | 2 | 2 | 0 | NO-PARAMETERS; NO-SHARED-INSTANCE-DATA |
| BT_WaitInfinite | BehaviorTree | 0 | 0 | 3 | 1 | 0 | — |

**Totals:** 22 converted / 0 failed / 22 total · 459 states (ST only) ·
467 transitions · 569 nodes (327 tasks + 239 conditions + BT exports) ·
46 linked-subtree references.

**Dangling references: 0.** Every `LinkedAsset` ObjectPath resolves inside
the corpus index (`/Game/...` from `extracted/json/**/*.json`:
`total linked missing assets 0 total linked 46`); BT blackboard present.
Zero `MISSING-ASSET` / `MISSING-CONST-ASSET` / `TEMPLATE-OOR` /
`CONDITION-NO-PAYLOAD` / `TARGET-SENTINEL` / `NODE-STATEHANDLE-OOR` flags.
The only flags are schema-absence notes (`NO-PARAMETERS` ×4,
`NO-SHARED-INSTANCE-DATA` ×8 — small subtrees legitimately lack those
blocks; converter emits empty tables, verified in `summary.json`).
Sentinel targets `65534` (EXIT) / `65533` (FAIL) decode normally and are
not dangling refs. **Authored graph structure is 100% statically covered;
only engine tick *execution* is runtime (see §5).**

## 2. Native-gap census (CXXHeaderDump bodies that decide ported behaviour)

All header cites re-read live this session from
`tools/ue4ss/output/CXXHeaderDump/TAT.hpp` (14341 lines) unless noted.
Classification: **static-decidable** = header/CDO/DT/ini already decides it ·
**Ghidra-needed** = native body required · **runtime-only** = no static trace
at all (feeds §5). Headline: **7 gaps — 0 static-decidable as behaviour
(the *shape* is static, the *rule* is not), 7 Ghidra-needed, 1 of the 7 has
an additional runtime-only sub-leg (§5 #2).**

| # | Native function (header:line) | Decides (port mirror) | Class |
|---|---|---|---|
| N1 | `UTATLootInventoryComponent::GetRandomLootItem(ETATLootType&,int32&,float,float)` `TAT.hpp:10829` | Fairy percent semantics: percent-vs-weight, minor/major precedence, empty-bucket. Port assumes `randf()*100<=chance` (`game/src/player/pickpocket_fairy.gd:154-163`, `MINOR=1.0/MAJOR=6.0` `:30-35`). BP side closed (`fairy_try_pickpocket.md`: fairy CDO 1.0/6.0 owner, GA 3.0 dead). | **Ghidra-needed** |
| N2 | `UTATAISense_Hearing::ReportNoiseEventWithLoudness` `TAT.hpp:8128` (+`ReportNoiseEvent:8129`, `SpeedOfSoundSq@0x88:8125`, queue `NoiseEvents@0x78:8124`, event struct `FTATAINoiseEvent:271-278`) | Hearing decay/resolution: how loudness × DT row (MaxRange/Severity) × `SpeedOfSoundSq` delay resolves per listener. Port mirrors in `hearing_data.gd:363 resolve_stim` + `guard_ai.gd`/`civilian_npc.gd` gating; live `SpeedOfSoundSq=0.0` (Lane C) has **no authored value anywhere** — static lane cannot even state the expected constant. | **Ghidra-needed** (+ runtime sub-leg §5) |
| N3 | `UTATAlertnessComponent` decay accessors `TAT.hpp:8363-8369` (`IsAlertnessCoolingDown`, `GetTotalSecondsForAlertnessDecay`, `GetNormalizedAlertnessDecayValue`, `GetAlertnessDecayMultiplier`; state `FTATAlertnessDecayState:420-427`, settings `FTATDetectionDecaySettings:961-969`) | Hearing/alertness decay *timing rule* (gates `MinSeconds…BeforeDecay`, `DetectionDecaySeconds`, `DecayMultiplierIfNPCColliding…`, distance curve). Port: `guard_ai.gd:1659-1696` (`DECAY_SECONDS_BY_STATE`, in-file comment admits 6s/4s/7s legs are inference). Duration *values* are static (`DA_AlertnessSettings.json` 1/5/10/10, §4); the *order/curve* is body-only. | **Ghidra-needed** |
| N4 | `UTATStateTreeAIComponent`/`UStateTreeComponent` tick dispatch — `GameplayStateTreeModule.hpp:82-104` (`UStateTreeComponent:92`, `StateTreeRef@0x120:96`, `SendStateTreeEvent:102`), TAT override `TAT.hpp:12796-12801` | StateTree tick dispatch: condition-eval order, transition priority/fallback, task Enter/Tick/Exit sequencing for all 21 ST graphs. Port is hand-FSM + shadow interpreter (`#442` PORT_DECISION). Prior rounds proved **no tick body exists in the binary** (85-slot table, registrar-only) — this gap is TERMINAL-static. | **Ghidra-needed shape / runtime-only execution** → §5 #1 |
| N5 | Glyph winner: `UTATGlyphComponent` `TAT.hpp:10133-10155` (`SetGlyphVisibility:10146`, `GetGlyphTextureDefaultValue:10153`, `_glyphSpawnDelaySeconds` on loot comp `:10809`, `ATATTransientGlyphActor:6692-6696`) | Which glyph wins when stimuli compete (priority/suppress rule; `ReportNoiseEvent…suppressGlyphIndicator` param `:8128`). Port has no UE glyph-winner mirror (HUD glyph code is input/safe-room icons, `hud.gd` grep: no winner logic). | **Ghidra-needed** |
| N6 | Fairy percent semantics — same body as N1, listed separately because the *port claim* is independent: `pickpocket_fairy.gd:8,30-35` labels 1.0/6.0 "(roll thresholds)" / "%" while the native signature (`:10829`) takes bare `float`s with no unit in the header. Companion natives: `FindRandomItemOfCategory` `TAT.hpp:10385` (deterministic key fallback — behaviour static via BP), `AuthorityMoveLootToOtherInventory:10849`, `IsLootIdentifierValid:10951`. | Whether 1.0/6.0 are percents, weights, or permille — port's `randf()*100` is an assumption (its own in-code comment `:33-35` flags STATE UNVERIFIED). | **Ghidra-needed** (= N1 body) |
| N7 | Quest-capacity charge: `UTATLootInventoryComponent` fields `UseInventorySlotMaxCapacity@0x15C:10791`, `InventorySlotMaxCapacity@0x160:10792`, `AuthorityOnQuestLootChanged:10777`, `HasInventorySlotLimits:10824`, `IsInventoryFull:10821`, `GetInventorySlotMaxCapacity:10842`; settings `DefaultLootSlotSize@0xE8:10921` | Whether quest pickups charge `InventorySlotMaxCapacity` or a separate quest path. Port: `loot_inventory.gd:34 SLOTS=12`, `:37 SLOT_COST`, `:290-297` charges by authored type (bare `quest`→major fallback). Data level closed (§4: quest rows cost by `lootType`); charge *path* is body-only (`cycle2_07` G-B1/G-B2). | **Ghidra-needed** |
| N8 | Civilian hearing resolution: same `ReportNoiseEvent*` (`TAT.hpp:8128-8129`) via `UTATAISenseConfig_Hearing.HearingRange@0x48:8100`; reaction routing `FTATAIReactionTargetConfig:290-297` (`TargetHearingStimType/Severity`) | Civilian-specific resolution (Heavy-only flee gate in port, `civilian_npc.gd` `_on_noise_record`; `ST_Civilian` 73-state graph is static, §1 — but which stim→reaction edges fire is native+ST-task bodies). | **Ghidra-needed** |

Mirrors verified by grep this session (`GetRandomLootItem`, `SpeedOfSoundSq`,
`ReportNoise*`, glyph-winner=0 port hits, quest-capacity call sites above).
`SpawnChancePercent` (`TAT.hpp:12726`) / `UTATSpawnModifier.Percent:12689`
are **not** in this census as gaps: spawner percent semantics are the same
class of question but no cycle-2 P1 ticket asserts a port mirror for them —
recorded here so the census is not mistaken for exhaustive over every
`Percent` field in the dump.

## 3. Ghidra budget — 0/2 used, NEEDS-GHIDRA (project absent again)

**Re-checked live this session:**

```text
$ find /tmp "$HOME" tools/re -iname "*.gpr" -o -iname "*DoorProject*" | grep -v Trash
<owner-local RE-breaker output>/2026-06-10-Warhammer/ghidra-projects/TWW3-*.gpr  (unrelated)
<owner-local RE-breaker output>/JSRF-Decompilation/ghidra/projects/JSRF-Decompilation.gpr  (unrelated)
/home/john/w3.gpr    0 B, Jun 11 12:00   (empty stub; w3.rep has no program DB)
$ ls /tmp/tat2_re_tools/   → No such file or directory
$ find / -maxdepth 4 -iname "*ghidra*"  → ~/.config/ghidra, ~/.local/ghidra, /var/tmp/john-ghidra (tool only)
```

**No `DoorProject.gpr`/`.rep` exists on this host.** The prior interim
(`docs/loop/offline_dump/laneD_static_binary.md:11,17-24`) recorded the same
absence; `/tmp` is tmpfs (32G, 2% used) — the 2.2G project lived under
`/tmp/tat2_re_tools/ghidra_door/` (per `docs/re_validation/_cache_inventory.md:15`,
`08_native_cpp_ghidra.md:5`) and did not survive. Ghidra itself is present
(`~/.local/ghidra/support/analyzeHeadless`, Ghidra 12.1.2/12.2) and
`tools/re/ghidra_scripts/*.java` (21 scripts incl. `DecompileAddrs.java`,
`NativeBatch08.java`, `HearingLaw.java`) are in-tree — but a `-noanalysis
-readOnly` query against a non-existent project is impossible, and a fresh
full analysis (~1 h precedent: 3619 s, `08_native_cpp_ghidra.md` H1) exceeds
this lane's ≤2-query budget. **Queries spent: 0. No decompilation claimed.**

**NEEDS-GHIDRA — exact restore steps (owner/08 lane, one full analysis):**

```bash
mkdir -p /tmp/tat2_re_tools/ghidra_door/project /tmp/tat2_re_tools/ghidra_door/logs
GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless \
  /tmp/tat2_re_tools/ghidra_door/project DoorProject \
  -import "$HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe" \
  -scriptPath tools/re/ghidra_scripts \
  -postScript DoorRefs.java -max-cpu 32 \
  -log /tmp/tat2_re_tools/ghidra_door/logs/ghidra_headless.log   # ~1 h, ONCE; exe 156.6 MB, ImageBase 0x140000000
# then the 2 budgeted readOnly queries (batch 20-50 decompilations each):
GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless \
  /tmp/tat2_re_tools/ghidra_door/project DoorProject \
  -process TAT-Win64-Shipping.exe -noanalysis -readOnly \
  -Dtat.re.logs=/tmp/tat2_re_tools/ghidra_door/logs \
  -scriptPath tools/re/ghidra_scripts -postScript DecompileAddrs.java <anchors…>
```

Planned spend (highest-value first, anchors from prior file-scans —
`fairy_try_pickpocket.md:43-47`, interim `:34-48`):
1. **Loot roll + quest charge (N1/N6/N7):** class-registration anchor for
   `UTATLootInventoryComponent` (UTF-16 `TATItemInventoryComponent` @VA
   `0x1481b208a`; `GetRandomLootItem` string @VA `0x1481bec68`/off `0x81be068`;
   `FindRandomItemOfCategory` @VA `0x1481adeb0`/off `0x81ad2b0`; **0 qword
   refs to either string** — anchor must come from registration stub → exec
   slot, not string xref). Decompile `GetRandomLootItem`,
   `FindRandomItemOfCategory`, `AuthorityMoveLootToOtherInventory`,
   `IsValidLootIndex`, `GetInventorySlotMaxCapacity`. Closes `C2-05-02`
   semantics + `cycle2_07` G-B1/G-B2.
2. **Hearing/decay (N2/N3/N8):** `ReportNoiseEventWithLoudness` exec +
   `UTATAlertnessComponent` decay accessors via the hearing registrar
   (`@0x1480ccb40` descriptor, Lane C verbatim) / `HearingLaw.java`.
   Do **not** re-spend on StateTree tick bodies (TERMINAL, §2 N4) or turret
   RTTI (752 `.?AV`, 0 TAT — `_fresh_closure_08_v3.md`).

## 4. Citation sweep completion — ALL P1 numeric constants (02/03/05/06/07)

Method: every numeric UE constant asserted by a P1 ticket in
`docs/re_validation/cycle2_{02,03,05,06,07}_*.md` re-read at the cited
`file:line` this session. **Refutations: 0.** (Line-drift notes where the
cited line is ±few lines off but the value is present — counted as
confirmed-with-drift, not refutations, and flagged honestly below.)

| Ticket(s) | Constant claim | Cited source DOES contain it? (re-read) | Verdict |
|---|---|---|---|
| 02 `C2-02-01` (UIH-05) | `FMatchPersistentData{Original:0x30, Kept:0x34, MoneyTaken:0x40}` — three distinct fields | `TAT.hpp:90` `OriginalCarriedLootValue //0x0030`, `:91 Kept…//0x0034`, `:94 MoneyTaken //0x0040` ✔; holder `_persistentData:11053`, feeder `ClientStashMatchData:5533` ✔ | CONFIRMED |
| 02 `C2-02-02` (UIH-06) | FTUE XP banked array: `XPGained:105`, `XPGainedArray:106`, `IsFTUEMatch:110`; `FTATFinishedMatchXPGained{AmountXP,CategoryTag}` | `TAT.hpp:105-110` verbatim in `FMatchPersistentData` (size `0xC0:113`) ✔; `FTATFinishedMatchXPGained:1183-1188` (`AmountXP@0x0:1185`, `CategoryTag@0x4:1186`) ✔; authority `AuthorityGrantXPWhenMatchEnds:5690`, `_persistentXPGainedData:11055` ✔; label `ST_PostMatch.json` `XP.Breakdown.FinishedTutorial` (cited, not re-grepped — string-table census, low risk) | CONFIRMED |
| 02 `C2-02-04` (UIH-02) | `ATATWorldMapBoundary` offsets `MapLabel@0x02B0:7005-7022`, anchors `@0x0350/0x0360`, `MapRenderTextureHeightOffset@0x039C`; Guildhall anchors `315,621→1712,1679`, offset `7500` | `TAT.hpp:7007 MapLabel //0x02B0`, `:7013/:7014` anchors `//0x0350/0x0360`, `:7021 …HeightOffset //0x039C` ✔ (drift: `_boxComponent@0x03B0` is at `:7024`, ticket range ends 7022 — value present 2 lines past cited range); `Guildhall_P.json` `MapTextureAnchorTopLeft{X:315,Y:621}`, `…BottomRight{X:1712,Y:1679}`, `MapRenderTextureHeightOffset:7500.0` — re-grepped live ✔. Sub-leg (100 cm BoxExtent default) correctly recorded NEEDS-DUMP, no value asserted | CONFIRMED (drift noted) |
| 02 `C2-02-06/07` (UIH-03/04) | Spectator actions only (no numeric); `ETATSavedFtueState{0,1,2}` | `ATATSpectatorPawn:6132-6144` (`_cycleNext:6142`, `_cyclePrev:6143`, `_finishEscaping:6144`) ✔; `TAT_enums.hpp:780-784` `Unstarted=0/InThievesDen=1/Complete=2` ✔; `SetFtueState:12312`/`GetFtueState:12334` ✔ | CONFIRMED |
| 03 payout lifecycle (P1 `C2-03-01..08` basis) | Struct offsets above + `UTATMatchPersistence…:11050-11053`; `_matchPhase`, EOF; enums `EMatchCompletionState{Unset,Escaped,Captured}`, `ETATEndgameReason{Mission,Timer,Loot}` (no quit leg) | `TAT.hpp:85-113,11050-11060,5028-5088` ✔; `TAT_enums.hpp:54-59` ✔, `:388-393` ✔ — exactly as cited. Searched-impossibility (`PendingPayout|…` = 0) is a *negative* claim, not a numeric constant; consistent with header grep this session (no pending/settle symbols in the cited classes) | CONFIRMED |
| 03 `C2-03-03` | Handles `AuthorityOnEarlyDisconnect:4642`, `_AuthorityOnPlayerControllerRemoved:5086` | `TAT.hpp:4642`, `:5086` verbatim ✔; BP twins `BP_Player_Base.hpp` (`AuthorityOnEarlyDisconnect`), `BP_TATGameInstance.hpp:31-32` (`QuitToMainMenuFromGame/ReturnToThievesDen`) present ✔ | CONFIRMED |
| 03 `C2-03-04/05` | Spawner handles `ATATActorSpawner:4463`, `ATATCharacterSpawner:4764`, `UTATSpawnerComponent:12715`, `FTATSpawnPlan:2762,11043`, `AuthorityOnNotSpawn:4473,12723` | All re-read verbatim: `:4463`, `:4473`, `:4764`, `:12715`, `:12723 AuthorityOnNotSpawn`, `:2762 struct FTATSpawnPlan`, `:11043 _spawnPlan //0x0190` ✔ | CONFIRMED |
| 03 `C2-03-06` | `ATATThievesDenManager._authoritySelectedMap 0x02F8:6369`, `GetSelectedMap:6374`, `_OnRep…:6377` | `TAT.hpp:6369 //0x02F8`, `:6374`, `:6377` verbatim ✔ | CONFIRMED |
| 03 KF104 amounts | `£2,845 + £790 + £1,000 = £4,635`, assets `£25,910` | `BREAKDOWN.md:219` verbatim (re-grepped: `Cash in Hand: £2,845`, `Stashed Cash: £790`, `Total Haul: £4,635`, `Your Total Assets: £25,910`) ✔; corroborated `CALLOUT_LEGENDS.md:842-847`, `KEYFRAME_INDEX.md:196`, `SEGMENTS.md:55` ✔ | CONFIRMED |
| 05 `C2-05-01/02/17` (fairy) | **1.0 / 6.0** (fairy CDO Minor/Major), GA **3.0** dead | `BP_PickpocketFairy_FollowActor.json:629-630` `"Minor Loot Chance": 1.0`, `"Major Loot Chance": 6.0` ✔; `GA_Pickpocket_AcquireTarget.json:2859-2860` `1.0 / 3.0`, 0 `GetRandomLootItem` calls in GA bytecode (prior lane grep, `fairy_try_pickpocket.md:8-9`) ✔. Port constants `pickpocket_fairy.gd:30-35` (1.0/6.0) match owner ✔. Semantics (percent) correctly left STILL_UNVERIFIED → N1/N6 | CONFIRMED (values); semantics open |
| 05 `C2-05-08` | Player CDO `DashSpeed250/Dur0.1`, `Jump Impulse(500,0,200)`, ST13 `WallClimbSpeed125/Deflection25/Min45/Max135/MinCorner70/cancelCD=1.0` | Cited BP/CDO dumps (`BP_Player_Base[133]`, ST13 defaults) — **not re-derived this session** (out of Lane D's five named constant groups; values are BP-graph data, already lead-verified in cycle 2). Recorded as *not re-checked here*, not as confirmed | NOT RE-CHECKED (scope) |
| 06 `C2-06-1` (CR457 #49 break) | `DT_HearingStimProperties.HearBrokenObject` Heavy, **MaxRange 2500** (25 m), tag `AI.Stim.Hearing.BreakObject.Default` | `DT_HearingStimProperties.json` row re-read live: `Tag:AI.Stim.Hearing.BreakObject.Default`, `Severity:EStimSeverity::Heavy`, `MaxRange:2500.0`, `Inner:200/Outer:800`, `Behavior:Investigate.Long`, `HeardBy{Hostiles:true,Neutrals:true,Friendlies:false}` ✔ (54 rows total ✔) | CONFIRMED |
| 06 `C2-06-2/20` (gramophone) | `Phonograph` Light, **MaxRange 2000** (20 m) | Row re-read: `Tag:AI.Stim.Hearing.Device.Phonograph`, `Severity:Light`, `MaxRange:2000.0`, `Inner:50/Outer:100`, `QueryBitmask:86` ✔ | CONFIRMED |
| 06 `C2-06-22` (decay, VERIFIED_EXACT) | `DecayTimeSeconds` Neutral 1.0 / Suspicious 5.0 / Alerted 10.0 / Combat 10.0 | `DA_AlertnessSettings.json` `DecaySettings.DecayTimeSeconds` rows re-read: `Neutral=1.0, Suspicious=5.0, Alerted=10.0, Combat=10.0` ✔ — matches port `DECAY_SECONDS_BY_STATE` (`guard_ai.gd:201-206`). Sub-legs 6.0/4.0/7.0 correctly labelled inference in ticket | CONFIRMED |
| 07 `C2-07-20` (L51-4) + `C2-07-17/18` | Slot sizes **1 / 3**: `DefaultLootSlotSize[0]=1/[1]=1/[2]=3`; `ETATLootType{None0,Minor1,Major2}`; quest DT Major×30/Minor×15, all `UseSlotSizeOverride=false, SlotSizeOverride=1` | `DefaultGame.ini:652-654` (`[0]=1,[1]=1,[2]=3`) ✔; `TAT_enums.hpp:600-605` ✔; `TAT.hpp:10921 DefaultLootSlotSize //0x00E8 (size:0xC)`, `:1659-1665 FTATLootInfo{lootType,UseSlotSizeOverride,SlotSizeOverride}` ✔; `DT_LootInfo_Quest.json` re-derived live: **45 rows, Major×30/Minor×15, {(False,1):45}**; Minor table 30×Minor, Major table 24×Major ✔. Port `loot_inventory.gd:37 {minor:1,major:3}`, `SLOTS=12` (cap claim `BP_TATPlayerState.InventorySlotMaxCapacity=12` — CDO value not re-read this session; header field `:10792` confirmed, value is INI/CDO-side) | CONFIRMED |

**Refutation count: 0 / 15 constant groups checked** (1 group,
`C2-05-08` player tuning, explicitly not re-checked — scope discipline, not
a pass). Line-drift: 1 benign instance (`_boxComponent`, §4 row 3).
Interim claim "0 refuted citations" **stands, now extended to all five
files** as briefed. No P1 numeric constant in 02/03/05(fairy)/06/07 was
found absent from its cited dump/header/ini.

## 5. Irreducible live-verify set (no static trace — exact closing observation)

For Hunt B/C/E lanes. Each item: behaviour with **no** static trace (not
merely Ghidra-pending — N1/N3/N5/N7/N8 have static bodies waiting on §3;
those are *not* listed here). **6 items.**

| # | Behaviour (no static trace) | Exact live observation that closes it | Lane |
|---|---|---|---|
| L1 | StateTree tick *execution* semantics (N4): condition-eval order, transition priority, Enter/Tick/Exit sequencing at runtime | `st_dumper.py` poll (Lane C pipeline, `tools/re/st_dumper.py`) over a ticking guard in a loaded mission: capture `run` status + `StateChangeCount` transitions aligned to authored §1 graph edges (which edge fires, in what order, per tick). Need: mission world with ≥1 guard (Den idle ceiling = 8 STC CDOs, all `run=4 Unset` — proven insufficient, Lane C §1 stage 3) | B/C |
| L2 | `SpeedOfSoundSq` authored value + hearing propagation delay (N2 sub-leg): live CDO reads `0.0`, no static expected value exists | GDB read of `UTATAISense_Hearing` CDO `+0x88` **after** sense init in a mission world (Lane C descriptor walk route, `gdb_desc` pipeline) + timed stim-arrival probe: emit `ReportNoiseEvent` at known distance, observe alertness onset delay vs `dist/sqrt(SpeedOfSoundSq)` | C |
| L3 | GPU/Wwise live outcomes (occlusion curve, glyph fade `_opacityFadeSeconds:10137`, transient-glyph winner *presentation*) | Rendered capture (Xvfb serial, Lane E driver route) of competing glyph stimuli + occluded phonograph with `DA_LoudnessModifiers` sweep; screenshot-diff vs static params. Static headers give fields only, no curve values | B/E |
| L4 | Physics live outcomes (fairy flight collision, loot drop scatter `DropOnGroundBySource`, door swing with partner pivot) | Mission-world interaction capture: fairy steal success/fail from authored blocking angle (30°), dropped-loot landing positions, double-door partner swing video — none derivable from CDO scalars | B/E |
| L5 | Runtime RNG stream behaviour around N1 (distribution *as executed*, incl. seeding/sequence) | Only if §3 query 1 fails to anchor: bounded sampling — N fairy steals against known inventories, record (type,index) outcomes, fit percent-vs-weight. Deterministic Ghidra preferred (interim §Runtime cross-check); sampling is fallback, needs ≥hundreds of trials for 1%/6% rates | B |
| L6 | BP tick/ubergraph *timing* (e.g. `BP_Phonograph` `AiStimPeriod=2.0` cadence as executed, turret memory `MaxAge/AutoSuccess` as executed) | Mission-world timed probe: phonograph on → guard investigate onset/expiry timestamps; turret lose-sight → memory-aim window timestamps. CDO scalars are static (§4); executed cadence is not | E |

Explicitly **excluded** (static-decidable once §3 runs, not irreducible):
N1/N6 loot-roll rule, N3 decay order, N5 glyph winner logic, N7 quest
charge path, N8 civilian resolution rule — all have native bodies in the
binary; they are NEEDS-GHIDRA, not runtime-only.

## 6. Method / repro (exact commands)

```bash
# 1) Graph batch (22 assets, ~seconds, no GPU):
python3 tools/re/offline_dump/laneD/stguard_to_mermaid.py --all tools/re/offline_dump/laneD/batch_cycle3
# 2) Fairy BP decode (prior prototype, re-verified constants in §4):
cat tools/re/offline_dump/laneD/fairy_try_pickpocket.md
# 3) Ghidra restore: §3 block (one ~1 h full analysis, then ≤2 readOnly queries)
# 4) Citation re-checks: §4 table cites (TAT.hpp / TAT_enums.hpp / DT JSONs / DefaultGame.ini:652-654)
```

**Not verified by this lane:** `C2-05-08` player-tuning constants (scope,
§4); `ST_PostMatch.json` label string (cited, not re-grepped); cap value
`12` (header field confirmed, CDO value not re-read); any runtime/live
behaviour (no launch this lane — §5 is the handoff to B/C/E).
