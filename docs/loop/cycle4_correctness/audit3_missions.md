# Cycle-4 Correctness — Depth-1 Lead C5 Missions/Objectives/Scripting Audit

- Lead: C5 (missions/objectives/scripting) · Domain: authored missions,
  QuestGraph scripting, payout legs, FTUE, Den loop
- HEAD audited: `4acab3c2` (verified live; "tutorial step-graph decode").
  Working tree dirty from parallel lanes — findings on dirty files are
  flagged `DIRTY`; baseline claims are `git show HEAD:<path>`.
- Method: READ-ONLY. 3 Depth-2 leaves: QG (quest graphs/scripting),
  MF (mission flow+payout), FD (FTUE+Den loop). No Godot runs, no
  producers run, no edits to game code; dirty tree preserved untouched.
- Ground truth: `extracted/json/Gameplay/Quests/*.json` (authored tables +
  `QG_*.json`), `docs/reference/clip_20261203_steam_full/clean/`
  (KF104 payout keyframe; no tables there), `docs/loop/dump2/REPORT.md`
  (D2E10/D2E11, step-graph decode at HEAD). Port side verified file:line.

## 1. Headline counts (machine-counted)

| Surface | Authored | Port coverage | Verdict |
|---|---|---|---|
| Mission rows (`CDT_Missions`) | 11 (+ DT mirrors 3/3/3/1/1) | 3 full / 4 partial / 4 absent | §2 |
| Contracts (`DT_Contracts_1_to_16`) | 16 | 16/16 deployable; 0 order-gated | §2 |
| Quest graphs (`QG_*`) | 18 (9 graph + 9 module) | 3/18 fully covered; 6 real mission graphs partial | §3 |
| Quest nodes | 218 (201 reachable, 17 dead) | 72/218 handled-type (33.0%); 62/201 reachable (30.8%) | §3 |
| Clue sets Spider | 4 sets / 8 clues (`CLS_Personal_Spider_01..04`) | EXPANSION FSM substitute; `BP_PersonalQuest` 0 hits in both pak listings | §3 |
| FTUE steps (`DA_Tutorial_ThievesDen`) | 14 | 0 covered / 7 partial-surface / 7 absent; no runner | §4 |
| Den legs | 6 (board, prep, loadout, launch, persistence, gates) | 4 covered / 1 covered-code-only / 1 partial | §5 |

## 2. Mission map — every authored row → port flow (leaf MF)

Authored census (verbatim counts): `CDT_Missions nrows=11`;
`DT_Missions_Example/Guildhall/OldManor` 3 each; `DT_Missions_Tutorial`
1; `DT_Missions_ThievesDen_Tutorial` 1; `DT_Contracts_1_to_16` 16;
`CDT_Contracts` 16. Generated mirrors match extracted row-for-row.

| Row | QG | Durations [0/1/2] | Reward | Port bucket |
|---|---|---|---|---|
| Example.Multi / .Vault | *(none)* | 5400/3600/2700 | £0 | **absent** — no QG, `map_id=example` never deployable |
| Example.Clue | `QG_Localization_Map` | 5400/3600/2700 | £0 | **absent** — dev localization graph only |
| Guildhall.VaultHeist | `QG_Guildhall` | 7200/2700/1800 | £1000 | **full** |
| Guildhall.Set | `QG_Guildhall_Set` | 7200/2700/1800 | £1000 | partial — QG set objective shadowed by contract single-item objective on deploy (`mission_controller.gd:3806`ff HEAD) |
| Guildhall.LootTheRoom | `QG_Guildhall_LootTheRoom` | 3300/1200/1200 | £1000 | **full** (free-play default `game_state.gd:66`) |
| Tutorial.Single | `QG_FTUE_Single` | 0/0/0 | £1000 | partial at HEAD — victory never persists ftue-complete; `DIRTY` `_mark_ftue_complete_if_tutorial` fixes, unshipped |
| Tutorial.ThievesDen | `QG_ThievesDen_Intro` | 5400/3600/2700 | £0 | **absent** as a run — hub tour; `_setup_mission_objectives:3682` sets zero objectives, no run clock |
| OldManor.Vault | `QG_OldManor` | 7200/2700/1800 | £1000 | **full** |
| OldManor.Set | `QG_OldManor_Set` | 7200/2700/1800 | £1000 | partial (same Set shadowing) |
| OldManor.LootTheRoom | `QG_OldManor_LootTheRoom` | 4500/1800/1500 | £1000 | partial — wired, no UI entry (cleanout staging hardcodes guildhall, `contract_table_ui.gd:689`ff) |

Entry chain (HEAD): `mission_controller.gd:1130 start_contract(order)` →
`:3678 _setup_mission_objectives` → `:1489 _apply_run_clock`. Contract
deploy substitutes the canonical per-map contract row
(`_resolve_deploy_mission_row:3648`). Objective kinds handled:
`loot_amount`→cleanout (`:3725`), `set`→`set_main`+per-item (`:3744`),
`single/multiple`→`vault_main` (`:3769`).

**End legs:**

| Leg | Verdict | Evidence (HEAD) |
|---|---|---|
| Success (escape+objectives) | wired | `mc:6869` objectives_done; `:6915` victory; `loot_inventory.gd:522` reward gate; `record_contract_complete` escape-only (`save_system.gd:1469`) |
| Fail (timeout/collapse) | wired | non-escape → failed (`mc:6917`); kept_ratio 0.0 (`loot_inventory.gd:148-153`) |
| Escape-incomplete | **partial** | state=`escaped`, reward 0, but haul banks at kept=1.0 — KF104 proves only the complete case |
| KO/capture | by design | KO = drop-all+respawn (`mc:7030`ff), never terminates |
| Quit/abandon | PORT_DECISION | HUD settle-as-capture (`hud.gd:6644`ff); hub order≤1 exempt banks 0 |
| **Payout KF104 free play** | **wired** | `save_system.gd:1830-1841` banks full haul (£4,635 = 2845+790+1000, KF104 keyframe `26375−5000+4635`); gate `game_state.gd:844` |
| **Original = gross-ever** | **partial — defect** | monotonic `gross_ever_collected` (`gs:121-127`); `add_loot:1195` adds on every pickup incl. post-KO re-collect, drop (`:529`) never subtracts → re-collected loot double-counts; header `:117-119` "must not double-count" contradicted by its own comment. Test pins only drop-survival (`test_steam_parity_333.gd:156`) |
| Idempotency | wired w/ caveat | state guard + `_payout_applied` (`mc:6857,6878`); `bank_payout` dedupe (`ss:1819`), blank-id reject (`ss:1802`); 128-id ring eviction can re-bank evicted id (warned+counted, `ss:763-771`) |

**Contract modifiers:** authored modifiers to drop = **0** (no modifier
fields in any contract row key union; `BonusRewards=[]` on 11/11 mission
rows). Rewards: missions £1000 on 7/11, £0 on 4/11. All 16 extracted
contract rows author £1000, but `parse_contracts.py:135 money_reward()`
reads the map mission row → generated C1 `reward_money=0` (ThievesDen
£0), C2–C16 £1000; runtime pays consistently by map (`li:165-172`).
Port-only modifiers self-labelled (HEAD: PORT_DECISION; dirty tree
relabels STILL_UNVERIFIED): kept ratios 1.0/0.0, Ghost 1.25/Shadow 1.10
stealth (`gs:1311`), difficulty loot multiplier 1/2/3 (`li:493`) —
`DifficultyToLootMultiplier` authored source **not verified**.
Contracts 16/16 deployable; `Contract.Main.15 ContractOrder=0` shipped
bug preserved/repaired by producer. `OutroFlow::Fairy` (C13/14/16)
carried in data, port consumption **not verified**. No contract
order-gating/locking in `contract_table_ui.gd` at HEAD (grep = 0 hits).
C7 `MinNumberToSteal=1`, `Override=false` — port requires all 3 items
(`mc:3756`); authored semantics unverified.

**Producer gaps:** `mission_durations` keys = 8 (2 `*.Set` rows + 3
Example rows absent from `contracts.json`); loot-goal ladders = 2
(`[4000,6000,8000]`, `parse_contracts.py:157`).

Test pins (HEAD): `test_payout_guards_07.gd` — blank match_id rejected
+3 counted (`:120-162`), zero-value settle apply-and-clear (`:181-222`),
kept-ratio constants (`:229-243`); `test_batch2_b2_endgame_postmatch.gd`
— XP breakdown (`:256-272`), free-play +110 XP no completion row
(`:287-291`), endgame idempotent + authored toast (`:401-409`).

## 3. Quest scripting runtime (leaf QG)

**There is no QuestGraph interpreter in the port.** Sole dispatch is a
flat scan in `GameData.get_mission_plan()` (`game/src/core/game_data.gd:1691-1789`,
dispatch `:1732-1751`) over the top graph's reachable nodes only
(`:1729-1730` skips dead). No Root→children walker exists.

Node-type census (recomputed from `extracted/json/**/QG_*.json`, agrees
exactly with generated `quests.json` stats 18/218/201/17):

| Type | Total | Reach. | Dead | Runtime |
|---|---:|---:|---:|---|
| SceneVariantNode | 95 | 89 | 6 | **dropped** (never read) |
| ClueSetForSpawnNode | 21 | 18 | 3 | refs consumed |
| ClueSetNode | 20 | 17 | 3 | refs consumed |
| RootNode | 18 | 18 | 0 | structural |
| ObjectiveNode | 17 | 13 | 4 | handled (`gd:1732-1733`) |
| SubgraphNode | 16 | 16 | 0 | **dropped — no recursion** |
| PropertyNode | 14 | 14 | 0 | 2 subtypes only (`gd:1746-1751`) |
| TextReplacementNode | 9 | 8 | 1 | **dropped** (`format_params` 0 hits) |
| CondenseNode | 6 | 6 | 0 | **dropped** (0 hits) |
| LockCombinationNode | 2 | 2 | 0 | **dropped** (0 hits) |
| **Total** | **218** | **201** | **17** | 4/10 types handled |

Dropped semantics (parsed-then-ignored): `SubgraphNode` — parser
validates recursively (`parse_quests.py:1307-1334`), runtime does not
recurse; 8 module-internal `ClueSetNode`s never enter a plan.
`SceneVariantNode` (95 = 43.6% of all nodes) — `mission_controller.gd:1180-1182`
passes `requested=[]`; variant selection is map/seed/context only.
Edge semantics `AlwaysTakePathIfConditionsMatch` / `ChanceToTakePath` /
`QuestTagQuery` / `SelectCount` emitted by parser
(`parse_quests.py:630-641,763-764`), unread in `game/src` — only
`Difficulty.Novice/Thief/MasterThief` world-tags consumed
(`gd:1839-1878`). `{Item}` briefing substitution carried gap
(`parse_quests.py:103-112`).

Deep samples: `QG_Guildhall` (8 nodes: Root, EndgameDuration 300,
Objective, 5× Subgraph → all clue sets inside submodules; top-level
reachable clue refs = 0; VaultHeist plan = 1 objective, 0 clue refs).
`QG_FTUE_Single` (3 nodes) + `QG_Localization_Map` (5 nodes) — the only
shapes fully consumed. No Spider/personal `QG_*` exists in the dump;
the personal quest is a hand FSM (`personal_quest.gd:2,17-27`) over
tracked `personal_spider.json` (8 beats). Fully covered graphs 3/18;
all 6 real mission graphs partial (OldManor Vault plan carries 10
unhandled reachable nodes).

Parser (`tools/parse_quests.py`, 1763 lines): fail-closed verified —
missing/empty `en.csv` → `SystemExit` (`:229-244`), validate-before-write
(`:1735-1741`), 5 validation checks (`:1364-1618`); counters agree with
live recount. `test_parse_quests.py` exists (157 lines, 5 checks) but
stubs every loader (`:54-84`) — asserts fail-closed wiring only, zero
census/node assertions.

Clues/`BP_PersonalQuest`: `CLS_Personal_Spider_01..04` exist (4 files,
3/1/2/2 clues, 8 total in `clues.json`). `BP_PersonalQuest` absence
**verified live**: 0 hits in both `extracted/filelist.txt` and Steam
`Manifest_UFSFiles_Win64.txt` (same listings: 4 hits `CLS_Personal_Spider`).
Port disposition = EXPANSION substitute FSM, gated inert under
parity-only (`personal_quest.gd:24-29`) — parity-unverifiable by
construction. Owl loot row has no quest spawner (warned ambient,
`parse_quests.py:1654-1662`). Prior verdicts agree
(`docs/loop/cycle_3/hunt/laneA_static_census.md:479-485`).

## 4. FTUE — `DA_Tutorial_ThievesDen` 14 steps (leaf FD)

**A6-02 at HEAD: OPEN. No tutorial step runner exists in shipped
`game/src`.** Authored decode: `extracted/json/Gameplay/Tutorial/DA_Tutorial_ThievesDen.json`
script export [56], Steps[0..13]; corroborated `REPORT.md:55` ("the
`note for ye` prompt is step 2 Complete Contract, ExitCondition
`Contract.Main.1 == Complete`") and `:34-35` (D2E10 7 waypoints + modal;
D2E11 prompts live). `BP_ThievesDenFTUELoader` gates on
`GetFtueState()==1` → loads `ThievesDenTest_FTUE`; port Den load list
(`mission_controller.gd:1743-1745`) **never loads it** and has no
`GetFtueState` gate. `FTUE_TutorialRunner` appears only as a geometry
sublevel name (`gd:703-714`, loaded `mc:1747-1752`).

| Step | Authored exit/action (gist) | Port at HEAD | Verdict |
|---|---|---|---|
| S0 Initial | `ResetThievesDenSave` + Wait 0.1 | no reset action; fresh default only (`ss:453`) | absent |
| S1 Initial Screens | `NoOpenScreens`; fairy VO + `Tut_TD_Intro` modal | copy only in browser `tutorial_ui.gd:40`; hub grep ftue = 0 | absent |
| S2 Complete Contract | `Contract.Main.1==Complete`; SetContractState→Outro, fairy, `Tut_TD_Contract_Intro` prompt | no contract-state machine / prompt / VO / fairy | absent |
| S3 Wait For Screens | `NoOpenScreens_2` exit | no runner/screen condition | absent |
| S4 Get Next Contract | `Main.2==Objective`; fairy, electrogram prompt+VO | free-form list only; no gate/prompt/VO | absent |
| S5 Wait For Screens | `NoOpenScreens_1` | as S3 | absent |
| S6 Go to Ledger | `IsWidgetActive BPUI_Ledger`; prompt+VO+fairy | surface only (`den_ledger_area.gd:8-17`) | partial* |
| S7 Intro to Ledger | `IsWidgetActive BPUI_BlackMarket`; `SwallowBackAction` | surface only (`ledger_ui.gd:593,855`) | partial* |
| S8 Intro to Black Market | `IsContentUnlocked [Zipwire, Guildhall, SmokeBomb]`; glow+prompt+VO | buy/gates generic (`ss:2043`, `unlock_catalog.gd:272`); starters pre-owned (`ss:122-125`) | partial* |
| S9 Wait for Ledger Close | `NoOpenScreens_3`; exit prompt | surface only (`ledger_ui.gd:1132`) | partial* |
| S10 Mark Tutorial Complete | `SetSavedFtueState Complete` | `ss:1767-1769` definition-only, **zero production callers**; own comment `ss:1755-1762` admits "No transition is wired here" | **absent at HEAD** |
| S11 And now the mirror | `IsInVolume TriggerBox_2`; fairy+prompt+VO | surface only (`den_wardrobe_area.gd:8-14`) | partial* |
| S12 Mirror Introduction | `IsWidgetActive BPUI_CharacterCustomization` enter/exit; prompt+VO | surface only (`wardrobe_ui.gd:178,1834,1904-1917`) | partial* |
| S13 Okay That's it | `IsInVolume TriggerBox_0`; `UnlockContent Map.Guildhall`, fairy despawn VO/prompt | surface only (`den_map_table_area.gd:11-17`); guildhall pre-owned | partial* |

\* partial = underlying Den UI reachable by free exploration; the
authored step semantics (condition, prompt, VO, fairy) are absent in
every case. FTUE mission-map prompts likewise absent (A6-03): all nine
Den VO ids grep HEAD `game/src` = 0 hits.

**A6-01 at HEAD: OPEN.** `ftue_state` never transitions in production
(`ss:1767` setter, zero callers); menu collapses Play at state 0
(`main_menu.gd:945-946,962-963`) → fresh-profile advance stalls.
`DIRTY` worktree adds `_mark_ftue_complete_if_tutorial`
(`mc:6958-6964`) + `test_cycle4_ftue_transition.gd` — not in HEAD, not
run/verified, and its trigger (FTUE-map victory) diverges from authored
S2→S10 Den-step order. Provenance note: `A6-01/A6-02` live in staged
`docs/loop/cycle4_correctness/audit_ui.md:21-25,157` (not in HEAD;
absent from `docs/audit_line_by_line/`), corroborated against HEAD
greps by leaf FD.

## 5. Den loop chain (leaf FD)

| Leg | Chain at HEAD | Verdict |
|---|---|---|
| Contract board | `den_map_table_area.gd:11-17` → `mc:3552-3602 open_contract_table_ui` → `contract_table_ui.gd:98,310,321,363`; roster 16 (`gd:693,696-698`); KF007–KF010/KF029 evidence | covered (free-explore; FTUE prompts absent) |
| Prep | `contract_table_ui.gd:649,714` → `mission_prep_ui.gd:259,1473,1508,421`; KF030/031 | covered |
| Loadout | wardrobe separate screen (`wardrobe_ui.gd:178,1210,1228,1834,1912`); 1 Primary + 2 Secondary, Vistara toggle overlay, MovementAbility seat authored-empty (`thief_character.gd:533-556,866-903,1770-1776,2249`); KF018–024 | covered |
| Mission launch | `contract_table_ui.gd:740-756` → `mc:3572-3601` → `gs:332 reset_run`, `:772 begin_free_play`, `:799 begin_cleanout`; FTUE entry `main_menu.gd:1020-1030` | covered (FTUE map geometry-only) |
| Ledger persistence | journal `ledger_ui.gd:672,654-659`; save `ss:1209 load_save`, `:1342 write_save` (atomic tmp+rename, refused post-load-failure), defaults `:438-458`; banking `:1791`, completion `:1499-1510`; KF011–015, KF104 | covered in code; **restart survival UNVERIFIED** (no Godot run) |
| Unlock gates | items `unlock_catalog.gd:272,298-300,319`; thief `ss:2051`, `wardrobe_ui.gd:1201`; **contract-board gating: none** — grep unlock/locked/complete over board+prep = 0 hits, all 16 selectable; curated starters defer authored adoption (`ss:1685-1692 adopted=false`); KF013/014/021 | **partial** — item/thief gates covered; contract/map progression gates absent |

Selectable Den maps only `old_manor|guildhall` (`mc:2395-2400`); hub
self-labels deco content `EXPANSION stand-in` (`thieves_den_hub.gd:15-18`),
board/ledger/wardrobe live in `mission_controller.gd` areas.

## 6. REF — duplicates of prior ledgers (not new)

- A6-01/A6-02/A6-03 (FTUE runner, ftue_state stall, FTUE prompts):
  `docs/loop/cycle4_correctness/audit_ui.md:21-25,157` (staged, not HEAD).
- `BP_PersonalQuest` absence + Spider FSM disposition:
  `docs/loop/cycle_3/hunt/laneA_static_census.md:479-485`,
  `docs/loop/cycle_3/audit/INDEX.md:87`.
- `02_ui_menus_hud.md:64` video-stub and `03_den_hub.md:59` ftue-token
  pins (audit_line_by_line) — adjacent, not duplicative of A6-01/02.
- KF104 free-play banking: `clean/BREAKDOWN.md:219`,
  `KEYFRAME_INDEX.md:196` — ground truth re-verified in code §2.

## 7. BLOCKERs

1. **No QuestGraph walker / no subgraph recursion** (`gd:1720-1751` vs
   recursive validation `parse_quests.py:1307-1334`): module clue
   sets/objectives silently absent from mission plans; VaultHeist
   top-level clue refs = 0.
2. **`SceneVariantNode` disconnected** (95/218 nodes, 43.6%):
   `mission_controller.gd:1180-1182` requests `[]`; QG-authored
   variant/weight choice never consulted.
3. **Branching semantics uninterpreted**: Chance/QuestTag/AlwaysTake/
   SelectCount parsed, unread; only `Difficulty.*` world-tags consumed.
4. **LockCombination / TextReplacement.format_params / Condense
   dropped** at runtime; `{Item}` briefing gap carried
   (`parse_quests.py:103-112`); `test_parse_quests.py` pins wiring only.
5. **A6-02 [P0, HEAD open]: Den FTUE runner missing** — 0/14 steps
   covered; `ThievesDenTest_FTUE` never loaded; no loader gate,
   prompts, VO, or fairy motion. Feature port, not a patch.
6. **A6-01 [P0, HEAD open]: `ftue_state` never transitions** —
   fresh-profile Play deadlock (`ss:1767` zero callers,
   `main_menu.gd:962-963`). `DIRTY` fix exists, unshipped/unverified.
7. **Gross-Original double-counts KO re-collected loot**
   (`gs:1195` add vs `:529` drop; internal comment contradiction
   `:117-127`). Breaks KF100→KF101 leg.
8. **Set-mission QG objectives shadowed on contract deploy**
   (`mc:3806`ff); incomplete-escape banking unverified (full carried
   at kept=1.0, reward 0); no contract order gating (16/16 selectable).
9. **Starter-state divergence masks nothing testable** — fresh profiles
   pre-own guildhall/zipwire/smoke (`ss:122-125`), so authored S8
   purchase + S13 `UnlockContent` are pre-satisfied no-ops; authored
   adoption explicitly deferred (`ss:1685-1692`).
10. **Personal quest parity-unverifiable by construction** —
    `BP_PersonalQuest` proven absent from pak (0/0 listings); port
    EXPANSION FSM over `CLS_Personal_Spider_01..04` has no authored
    graph to interpret against.

## 8. Leaf coverage ledger

| Leaf | Scope | Status |
|---|---|---|
| QG | QuestGraph census, 3 deep samples, interpreter coverage, parser+test, Spider clues/`BP_PersonalQuest` | complete; counts recomputed live, cross-checked vs `quests.json` stats |
| MF | 11 mission rows + 16 contracts, per-leg verdicts, KF104 payout, modifiers, idempotency | complete (HEAD baseline via `git show`; dirty deltas flagged); runtime legs code-read only |
| FD | `DA_Tutorial_ThievesDen` 14 steps vs port, Den loop 6 legs, A6-01/02 status at HEAD | complete; PNG pixels not re-inspected (REPORT text used); restart persistence UNVERIFIED |

**Not verified (read-only audit, no Godot run):** live execution of
`get_mission_plan`/clue spawning, FTUE-map playability, restart
persistence of ledger/save, `OutroFlow` Fairy consumption,
`DifficultyToLootMultiplier` authored source, C7 min-to-steal
semantics, dump2 PNG pixel parity, dirty-tree FTUE/payout fixes.
