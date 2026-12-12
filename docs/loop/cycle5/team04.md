# T04 — Missions, Contracts, FTUE (Cycle 5 Wave 1 dossier)

- HEAD: `970f1cccd9f3ceb5c230cd5d9426f17a896f9e02` (docs(dump2): Ghidra Q1+Q2… `970f1ccc`)
- D2E113 check: **2026-12-12T01:17:11Z** (second agent's run `ftue-fname-travel-v2` still in flight,
  at `snapshot s210` start; no `fname_s210.json`/`actors_s210.json` yet in `/tmp/opencode/dump2/D2E113/`)
- Depth-2 re-check: **2026-12-12T01:19:57Z** — D2E113 completed (`fname_s210.json` GU `numobj=72243`,
  `actors_s210.json` `TutorialFairy`×0); see Appendix. HEAD moved to `f6860a14` by concurrent work;
  dossier body above was authored at `970f1ccc`.
- Method: read-only. No game/Ghidra/Godot/drive.sh run by this lane; r2 disassembly of the Steam exe
  (`-e scr.color=0`) + file reads/greps only. Anything not executed here is marked `not verified`.

## Headline

**FTUE_P (`/Game/Maps/FTUE/FTUE_P`) has NOT been entered** — not in D2E112, not in D2E113 as of the
check above. D2E113's direct-FName attempt reproduced the old null-name failure
(`fnames pkg=0/0 asset=0/0`), and this lane found **two concrete defects in
`gdb_fname_travel.sh`** (swapped ctor args + untagged string pointer) that fully explain `0/0`
(T04-01). Everything else in T04 is port-side: the tutorial *step engine* is missing (only a
StringTable browser exists), the mission_controller label sweep is mostly done already (5 hits left,
not 17), and the contract-save offsets verify exactly against `TAT.hpp`.

---

## T04-01 FTUE_P ENTRY PLAN + STATE — **REWRITE `gdb_fname_travel.sh` (2 defects); entry NOT achieved**

### Assembled recipe (from Q1/Q2 ABI + drive.sh wiring)

1. `live_actors.py --find-object TATTravelMgr` → travel-mgr instance; `--find-ufunction
   ServerInitiateTravelToWorld` → UFunction (D2E112 `ft_ufn.json`: `parms_size: 49`,
   `func_ptr: 0x14501d7e0`, addr `0x7fffde71e600`).
2. `gdb_fname_travel.sh <pid> <mgr> <ufn> 0x141137140 /Game/Maps/FTUE/FTUE_P FTUE_P 0`
   — wired in `tools/re/offline_dump/dump2/drive.sh:732-760` (`GDB_FNAME_TRAVEL_AT` block;
   defaults `drive.sh:66-72`: pkg `/Game/Maps/FTUE/FTUE_P`, asset `FTUE_P`, type 0).
3. Script builds both FNames via `FUN_141137140`, packs the 49-byte parms
   (`contextObj@0, PackageName@8, AssetName@16, SubPathString@24, weak@40, TravelType@48`,
   `gdb_fname_travel.sh:52-62`), calls `ProcessEvent@0x14135d0b0`.

### State evidence

- **D2E112** (`map=ftue-fname-travel`): `gdbfnametravel.log` = only
  `Python Exception <class 'gdb.error'>: No symbol "undefined4" in current context.`
  (script died before any call). s210 census stayed Den-baseline: `GU numobj=72243`
  (`fname_s210.json`/`census_s210.json`, pid 193484), `actors_s210.json` = 2,751 actors with FTUE
  hits only `BP_ThievesDenFTUELoader_C` (×4 mentions, 0 `TutorialFairy` — expected: the run poked
  `FtueState=2`, `ftuepoke_40.json` `ftue_state_before/requested/after: 2`). **`fname_s210.json`
  `find` = `{}`** (no FTUE names resolved). Not entered.
- **D2E113** (`map=ftue-fname-travel-v2`, pid 198031, checked 2026-12-12T01:17:11Z, in flight):
  `run_D2E113.log` + `gdbfnametravel.log` verbatim:
  `gdb-fname-travel mgr=0x7fffdea16820 ufn=0x7fffde71e600 pkg=/Game/Maps/FTUE/FTUE_P asset=FTUE_P`
  → `fnames pkg=0/0 asset=0/0` → `parms built, calling ServerInitiateTravelToWorld` →
  `travel_world_done`. Travel executed with **null FNames** — same signature as the D2E82–84
  Conv_StringToName failure (`REPORT.md:79`). `ftuepoke_40.json`: state already 2, write 2→2.
  No s210 census yet; GU at settle = 64109 (Den). **Not entered.**

### Root cause of `0/0` (r2, this lane — the script's ABI reading is wrong twice)

`FUN_141137140` disassembly (Steam exe, this session):

```
0x141137152  mov rdi, rcx          ; arg1 saved as descriptor
0x141137155  mov rbx, rdx          ; arg2 saved as out
0x141137158  mov rcx, qword [rcx]  ; descriptor ptr @+0x0
0x14113715b  test rcx, rcx
0x14113715e  js  0x14113717b       ; string path ONLY if ptr sign bit set
0x141137160  mov eax, dword [rdi + 8]   ; copy path: out.num = desc.len
0x141137163  mov dword [rdx + 4], eax
0x141137169  mov dword [rdx], ecx       ; out.idx = low32(desc word0)
…string path…
0x141137185  and rcx, 0x7fffffffffffffff  ; untag
0x141137188  cmp byte [rdi + 0xc], 0      ; wide flag @+0xC (0=narrow, !=0=wide)
```

1. **Args swapped.** Callee reads `rcx`=descriptor `{TCHAR*@0, len@8, wide@0xC}`, `rdx`=out
   `{idx@0, num@4}`. The script calls `ctor(out, desc)`
   (`gdb_fname_travel.sh:47-48`, comment "FUN_141137140(FName* out, Desc* desc)" — the Ghidra
   pseudocode ordering). Passing the zeroed `out` buffer as descriptor (`ptr@0 = 0`) takes the
   copy path and writes `0/0` into the script's `desc` buffer; the script then reads its untouched
   `out` = `0/0`. Exactly the D2E113 output.
2. **String pointer must be tagged.** Even with order fixed, an untagged heap pointer (bit63
   clear) takes the copy path at `0x141137160` and copies the pointer's low dword as the index.
   The string path is entered only via the `js` branch (`0x14113715e`), which then masks bit63
   (`0x141137185`) before dereferencing (`movzx word [rcx]` wide loop `0x1411371a0`, narrow strlen
   `0x141137243`). So `desc.ptr = bufaddr | 0x8000000000000000` is required.

Fix (for the driving agent's next run; **not verified live** — this lane may not run the game):
call `FUN_141137140(desc, out)` with `desc = {buf|1<<63 @0, nchars @8, 1 @0xC}` (wide) and expect
non-zero `idx/num` in the `fnames` line before trusting the travel call.

### Travel semantics confirmed by r2 (matches Q2, `REPORT.md:386-401`)

- `FUN_14501d6b0` is the VM exec stub; the native body is `FUN_145018490(ctx, map, travelType)`
  — wait, r2 shows entry `rdi=rcx, ebx=r8b` (`0x1450184a4/4a7`), loading-screen call
  `FUN_145010e60` only for type 0/1 (`0x1450184cb-4d5`), bit-flip on `*([rsi+0x158]+0x330)`
  (`0x1450184dd-4ff`), controller-teardown loop, then the real request:
  `0x145018589 lea rdx,[rdi+0x50]; xor r8d,r8d; xor r9d,r9d; mov rcx,rsi; call 0x143e59330`
  — i.e. `FUN_143e59330(world=rsi, map=rdi+0x50, 0, 0)`. ✔ Q2 exact.
- Prior no-op theory stands as the fallback explanation if names come back non-zero but the world
  doesn't change: the soft path's weak pointer resolves only while its package is loaded
  (`REPORT.md:396-401`); with FName-built names the name→package resolution is the remaining risk.

### Next lever if the fixed script still no-ops

1. **Package load first**: force-load `/Game/Maps/FTUE/FTUE_P` (or its package) in-process before
   `ServerInitiateTravelToWorld`, so the weak pointer can resolve (Q2 theory).
2. **Direct `FUN_143e59330(world, map, 0, 0)`**: `world` = the `rsi` equivalent (via
   `FUN_145141d50` vtable `+0x198→+0x1d8` chain per Q2, `REPORT.md:388-389`), `map` = the
   `this+0x50` struct built in-process (FString-shaped). Skips the loading-screen/contoller
   teardown prelude entirely. Entry criterion: `GU numobj` leaves the Den baseline 72243 and
   `actors_s210` contains FTUE_Gameplay classes — neither seen in D2E112/D2E113 so far.

**Verdict: REWRITE (script) / entry BLOCKED on the two ABI defects above. Closer: fixed call →
non-zero fnames → world change in a D2E114-style run (driving agent owns execution).**

---

## T04-02 Tutorial scripts `DA_Tutorial_*` ×7 vs `tutorial_ui.gd` — **PORT-MISSING (step engine); KEEP browser**

Shipped shape (`extracted/json/Gameplay/Tutorial/DA_Tutorial_*.json`, 7 assets, each one
`TATTutorialScript` object with `Steps[] = {StepName, EnterCondition, ExitCondition,
SkipCondition, CheckpointBehavior, Actions[]}`):

| Asset | Steps | Sub-objects | Notable actions/conditions |
|---|---|---|---|
| `DA_Tutorial_Test` | 69 | 293 | `MoveFairy`×54, `IsInVolume`×52, `SetObjectiveText`×28, `PlayFairyVO`×27, `ShowPrompt`×20, `SpawnReadableClue`×4, tool/key/loot gates |
| `DA_Tutorial_ThievesDen` | 14 | 57 | `ContractInState`×2 (step 2 `Complete Contract` exists on `Contract.Main.1==Complete`), `SetSavedFtueState`, `SetContractState`, `EnableBlackMarketTutorialGlow` |
| `DA_Tutorial_AlertGuard` | 1 | 15 | `Slomo`, `NPCAlertness`, `NPCHeadOnscreen` |
| `DA_Tutorial_DifficultyUnlock` | 2 | 6 | `Wait` + two infographics |
| `DA_Tutorial_Ammo` / `_Lightswitch` / `_Throwable` | 1 each | 6 each | `AllOf(IsTargetingInteractableClass, NoOpenScreens)` enter-gate |

Port side: `game/src/ui/tutorial_ui.gd` (515 lines) is **not a step engine** — it is an authored
StringTable browser (`:5-8`: `ST_Tutorial` 75 rows, `ST_Tutorial_Infographics` 22,
`ST_Tutorial_ThievesDen` 12, rendered via `TutorialText.render()`). Field-level gap vs shipped:
no `Steps`, no Enter/Exit/Skip conditions, no `CheckpointBehavior`, none of the condition types
(`IsInVolume`, `HasTool`, `ToolEquipped`, `HasKey`, `HasLoot`, `DoorIsOpen`, `ContractInState`,
…) and none of the action types (`MoveFairy`, `PlayFairyVO`, `ShowPrompt/ModalPopup/Infographic`,
`SetObjectiveText`, `SpawnActor`, `SetRespawnPoint`, `Wait`, `Slomo`, …) are executed anywhere.
Only three indirect consumptions exist: `tools/parse_clues.py:570-608` lifts
`SpawnReadableClue` actions from `DA_Tutorial_Test` into generated `clues.json`;
`game/src/missions/mission_controller.gd:7054-7063` + `game/src/core/save_system.gd:1956` hardcode
the `SetSavedFtueState(Complete)` effect; `game_data.gd:745-753,1382` routes the FTUE map set.
`TATTutorialScript` is listed as NEEDS-PRODUCER in
`tools/re/offline_dump/dump2/extract_class_assets.py:63`, but no generated tutorial-script JSON
exists under `game/data/generated/` (grep `DA_Tutorial` hits only `clues.json`).
`start_tutorial_requested` (`tutorial_ui.gd:24,485-487`) delegates FTUE start to the caller —
there is no runner behind it.

**Verdict: PORT-MISSING. Closer (Wave 2): producer emitting `tutorial_scripts.json` (steps with
typed conditions/actions verbatim) + a runner consumed by FTUE/Den; `tutorial_ui.gd` KEEP as-is
(it is the authored help browser, a different surface).**

## T04-03 mission_controller PORT_DECISION sweep — **REWRITE 2 labels; KEEP 3 (sweep 17→5 already landed)**

Brief premise is stale: `18d7f9df` already downgraded mission_controller 17→5 (12 relabelled
`STILL_UNVERIFIED` with closers; see `mission_controller.gd:79,180,188,267,349,355,1034,1642,1649,
4987,6269,6368,7146,7416`). Remaining 5 hits (`grep -c` = 5), classified per owner rule
(program doc §Source truth: expansion/never-implemented only):

| Line | Hit | Class | Action |
|---|---|---|---|
| `:371` | warning string `"…(C3-02 PORT_DECISION)"` | **Downgrade** — header `:349-355` already says `STILL_UNVERIFIED RE gap` (native `AuthorityOnEarlyDisconnect` body unproven). String contradicts its own doc. | Relabel string to `STILL_UNVERIFIED` |
| `:1142` | `## Single owner (04-32 PORT_DECISION): delegates to WeatherProfile.apply_fallback_environment` | **Keep (legit)** — code-structure single-owner decision, no shipped-behaviour claim; values live in WeatherProfile (T10 lane owns the value audit). | Keep |
| `:1608` | warning `"endgame window: PORT_DECISION 480 s fallback (no KF13 override, ladder, or QG EndgameDuration resolved…)"` | **Downgrade** — header `:180-189` already `STILL_UNVERIFIED`; a silent fallback where shipped resolves via KF13/ladder/QG is unproven shipped behaviour, not an expansion. | Relabel string |
| `:3069` | `# PORT_DECISION (M4 #10 fallback, engine-bridge render fallback — no gameplay value claim)` (ponder vista diorama) | **Keep (legit)** — render-only fallback when no world-space `DenWindowVista`; explicitly no gameplay claim. | Keep |
| `:3360` | `# fallback only (PORT_DECISION, labelled below)` (same ponder path) | **Keep (legit)** — same engine-bridge fallback. | Keep |

**Verdict: 2× downgrade (strings only, zero behaviour change), 3× KEEP. Closer: label edits +
`test_endgame_precedence` pin check in Wave 2.**

## T04-04 QG variant trait-gated union — **KEEP**

`mission_controller.gd:1199-1251`: (1) seeded map selection runs first with `requested=[]`
(trait-filtered defaults, context `{quest_active, difficulty}` at `:1202-1205`); (2) QG plan picks
via `GameData.pick_scene_variant_requests(plan, seed)` (`game_data.gd:1954-1985`, weighted per
node); (3) union append only if the record exists **and** passes
`LevelLoaderScript._sv_trait_allows` (`level_loader.gd:3750-3767`: `QuestOnly` requires
`quest_active`, `Difficulty.*` requires matching difficulty). The A/B justification is in-file at
`:1210-1213` — passing picks as `requested` would bypass trait filters and starve
`RequireVariant` spawns (pool 113→74, guards 42→28). Generated-data cross-check:
`QG_FTUE_Single` in `game/data/generated/gameplay/quests.json` is 3 nodes (root → EndgameDuration
480s property → single jewel objective `Loot.Quest.Tutorial.Jewel`) with **no scene-variant
requests**, so FTUE is unaffected by the union either way. **Verdict: KEEP; closer = none
(regression coverage in Wave-3 rerun).**

## T04-05 Contract save offsets — **KEEP (verify exact); one stale comment in RE tooling**

Binary layout from `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`:
`FTATContractWithStatus {FGameplayTag@0x0, ETATContractState@0x8}` size `0xC` (`:919-925`);
`FTATPlayerProgression {Contracts TArray@0x28, LastActiveContract@0x38}` (`:2120-2125`);
`FTATPlayerSaveData {PlayerProgression@0x08, FtueState@0x80}` (`:2132-2137`);
`UTATSaveGame._playerSaveData@0xE0` (`:12301`). Arithmetic: Contracts `0xE0+0x08+0x28 = 0x110` ✔,
LastActiveContract `0xE0+0x08+0x38 = 0x120` ✔, FtueState `0xE0+0x80 = 0x160` ✔ — exactly the
`live_actors.py:873-876,974-976` constants (`CONTRACTS_OFF=0x110`, `ACTIVE_OFF=0x120`,
`FTUE_OFF=0x160`, stride `0xC`, state byte at entry `+0x8`). One stale comment:
`live_actors.py:874` says "LastActiveContract tag @save+0x118" while the code uses `0x120` (correct).
Port side has no binary offsets by design: `save_system.gd` is a JSON schema
(`completed_contracts` dict `:523,1679-1690`; `ftue_state` `:1956` + `set_ftue_state` clamp 0..2);
`progression.gd` carries only XP weights/contract-bonus (`:217-235,503-508`). Unverified mapping:
port's integer contract order ↔ shipped `FGameplayTag` + `ETATContractState` enum values (the
`3→2` poke semantics in REPORT are live-tooling only). **Verdict: KEEP. Closer: fix the `0x118`
comment; enum mapping stays an RE gap if a binary-save reader is ever needed.**

## T04-06 `C_Ranking_EscapeOrderBonus` curve — **PORT-MISSING (producer + consumer)**

Shipped: `/Game/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus`, class `CurveFloat`, listed in
`extracted/census.json:114` missing; `docs/loop/dump2/static_gaps.json` dispositions it
`REAL-CONTENT-UNEXTRACTED`: "TatDump OK exports=1, FloatCurve keys (0,100),(1,50),(2,25),(3,15);
only path string in `game/data/generated/project_settings.json:660` (`parse_project_ini.py:101,922`);
curve values never parsed (no JSON dump: `Matchmaking/` skipped by Exporter roots); grep
`game/src` EscapeOrder=0". Confirmed this lane: no `extracted/json` file (find `*EscapeOrder*` =
none), `grep EscapeOrder game/src` = 0, audit allowlist marks it `gameplay_asset`
(`tools/audit_allowlists.json:117,158`). Lead for the consumer:
`EscapeOrderPlacement` field in `extracted/json/UI/PostMatch/BPUI_PostMatchRackup_AllPlayers.json:277`
(and `BPUI_EndMatchXPScreen.json:404`), currently `-1` in dumps. Interpolation mode/tangents of the
curve are unparsed (keys only). **Verdict: PORT-MISSING. Producer spec: add `Matchmaking/` to the
Exporter `Tables()` roots (`Makefile:85-108`, program doc) or targeted TatDump → `escape_order_curve`
in generated data; consumer = post-match ranking bonus by escape order (0→100, 1→50, 2→25, 3→15).**

## T04-07 KF104/banked-£ + B4 ledger dedupe — **KEEP**

- KF104 free-play banking: `save_system.gd:2029-2038` — free play banks the full haul
  (`bank = maxi(money_taken,0)`), citing KF104 evidence verbatim ("Total Haul £4,635 = Cash-in-Hand
  £2,845 + Stashed £790 + Reward £1,000", assets 26,275−5,000+4,635=25,910); the old deliberate-zero
  is deleted. XP side: `:1631-1661,1717,1782-1783,1826` KF104-KF105 No Contract rows.
- B4/F-ALPHA-01 dedupe: bounded ledger `APPLIED_MATCH_LEDGER_CAP=128` (`:19-29`, ring eviction
  `:838-848`); `bank_payout` consults the normalised ledger **before** staging and rejects
  duplicates (`:2016-2026`), rejects blank `match_id` loudly (`:1997-2013`, would pay in full every
  call); two-write stage→apply with rollback on dual failure (`:2040-2063`+). `mission_controller`
  `_finish_run` gates on `_payout_applied` and mirrors the banked record, never the pre-bank dict
  (`:6960-6994`).
- Tests pinning it (read, not run): `game/tests/test_w7e_endgame.gd:559-572` (S5.9: £625 =
  500 × 1.25 ghost, no contract row, No Contract XP), `test_cycle4_c6_economy.gd:410-453` (KF104
  exact-sum composition), `test_payout_guards_07.gd`, `test_audio_save_wave2.gd:247-298`.
  **`not verified` this lane** (read-only; no suite executed). **Verdict: KEEP.**

## T04-08 Thieves Den hub + 9 den_interactables — **KEEP; 1 content REWRITE owed (deco manager)**

`thieves_den_hub.gd` (203 lines) owns prop spawn order: 4 deco pedestals at authored
`BP_TestDecoArea_Interactable_C` anchors (`level_loader.gd:4678,5019-5039` collects
`deco_positions`; hub fail-closed: empty→counted fallback, count≠4→**zero** pedestals,
`thieves_den_hub.gd:76-98`), gramophone at authored `phonograph_positions[0]` (counted fallback
`:133-156`), 2 candelabra fixtures + wall light at hardcoded authored positions cited from
`ThievesDen_Geo` (`:36-45`). Live proof: D2E33 `CHANGE DECORATION` activation changed the ornament
(`REPORT.md:99,151`). The 9 interactables (`game/src/missions/den_interactables/`, 725 lines):
candelabra 161, wall_light 169, desk_lamp 160, decoration_pedestal 113, gramophone 52,
telescope 22, ledger 17, map_table 17, wardrobe 14 — all Area3D toggle/prompt closures over
authored fixtures/prompts. Ledger/map-table/wardrobe/telescope/desk-lamp Areas are still spawned
from `mission_controller.gd` (hub header `:16-20` admits the split; e.g. ledger
`mission_controller.gd:2082`). One owed rewrite: `den_decoration_pedestal.gd:13-19` — the pedestal
cycles a fixed 3-item tableau (`faberge_egg/owl_statue/emerald`) as a **labelled EXPANSION
stand-in** instead of the authored inventory-driven `BP_ThievesDenLootDecoMgr`
(`extracted/json/Gameplay/ThievesDen/BP_ThievesDenLootDecoMgr.json` exists). **Verdict: KEEP
hub+interactables/structure; REWRITE deco content source when saved-loot display wiring lands.**

## T04-09 guard_placement vs spawn buckets / SpawnData — **KEEP placement; PORT-MISSING SpawnData runtime use**

Brief premise partially stale. `guard_placement.gd:20-28` (BC-72): guards spawn from authored
membership — `SpawnType=Always` + `SpawnGroup=None` (`is_always_ungrouped`, `:92-95`), every
member in authored order, no cap/dedupe; this cites the Guildhall census (116
`BP_MissionSpawner_Character`, all Always/None) and states `DA_*_SpawnData` SpawnGroups govern
**item** groups only (`FTATSpawnGroup{Tag,Count,Modifiers}`, `TAT.hpp:2754-2760`).
`mission_controller.gd:5193-5288` enforces it fail-closed (records missing
`spawn_type/spawn_group` skipped + counted error). Buckets: `DA_SpawnBucket_*` ×22 in
`extracted/json/Missions/Spawners/Buckets/` → `guard_roster.gd:49-118` + `spawners.json`.
`DA_OldManor_SpawnData` (83 groups) / `DA_Guildhall_SpawnData` (90) / `DA_FTUE_SpawnData` (5) are
**not unread**: `tools/parse_spawners.py:498,535-569` (`collect_spawn_data`, R-16) emits them into
generated `spawners.json` `spawn_data` (verified: FTUE 5 groups @ `:147`, Guildhall 90 @ `:186`,
OldManor 83 @ `:1941`; e.g. OldManor Throwables 125–150, HealthPickup 4–5, EscapeRoutes 1–1).
But `grep spawn_data game/src` = **0 runtime consumers** (only the two explanatory comments) —
the per-map item-group counts ship generated-but-unused; marker-level `SpawnGroup` category is
consumed by `level_loader.gd:3703-3831` for scene-variant categorisation, not the counts.
**Verdict: KEEP guard_placement + bucket chain; PORT-MISSING = runtime consumption of
SpawnDataAsset group counts (item spawn selection). Closer: wire `spawners.json:spawn_data` into
the loot/item spawner or prove marker-level data already encodes it.**

## T04-10 `MQD_*` match-quest descriptions vs quests.json — **KEEP facts path; MQD producer PORT-MISSING**

Shipped `extracted/json/Gameplay/Clues/ClueSets/Match/` contains only the Vault subtree:
`MQD_Vault_Example.json` + `MQD_Vault_Example_Manor.json` (byte-identical shape:
`Choices[{NumToChoose 1..1, Options: 3× SceneVariant SV_POI_Example_Vault{A,B,C}_Quest,
AddedChoiceTags/LockCombinations/FormatParamSources all empty}]`) and an empty
`CLS_Vault_Example` compound set. `find extracted -iname "MQD_*"` = these 2 files only.
The port's match-quest data comes from a different source entirely:
`game/data/generated/gameplay/quests.json` `match_quest_facts_old_manor` = 12 rows from the
StringTable `ST_MatchQuest_Facts_OldManor` (`tools/parse_quests.py:90,988-1132,1660,1735`;
stats `match_quest_facts_old_manor: 12`). `TATMatchQuestDescription` is a NEEDS-PRODUCER class
(`extract_class_assets.py:56`) with no generated output (`MQD_Vault` grep in generated+src = 0).
Whether shipped contains MQD assets beyond the two Vault *examples* was **not verified** this lane
(filelist-wide grep owed before any DELETE). **Verdict: KEEP StringTable facts path;
PORT-MISSING producer = parse `Choices[].Options[].SceneVariant` + `NumToChoose` into
`quests.json` `match_quest_descriptions[]` once the filelist census proves the full MQD set.**

---

## Summary table

| Lane | Verdict |
|---|---|
| T04-01 FTUE_P entry | **REWRITE** `gdb_fname_travel.sh` (swapped ctor args + untagged ptr); entry **not achieved** (D2E112/D2E113) |
| T04-02 Tutorial scripts | **PORT-MISSING** step engine; KEEP StringTable browser |
| T04-03 PORT_DECISION sweep | **REWRITE** 2 strings (`:371`, `:1608`); KEEP 3 (`:1142`, `:3069`, `:3360`) |
| T04-04 QG trait union | **KEEP** |
| T04-05 Save offsets | **KEEP** (0x110/0x120/0x160 exact vs TAT.hpp; fix `0x118` comment) |
| T04-06 EscapeOrderBonus | **PORT-MISSING** producer+consumer |
| T04-07 KF104/B4 dedupe | **KEEP** (suites not run: `not verified`) |
| T04-08 Den hub/interactables | **KEEP**; deco-manager content **REWRITE** owed |
| T04-09 Guard placement/SpawnData | **KEEP** placement; **PORT-MISSING** SpawnData runtime use |
| T04-10 MQD vs quests.json | **KEEP** facts; **PORT-MISSING** MQD producer pending census |

---

## Wave-2 (cycle5-w2-t04, 2026-12-12)

- **T04-01 FIXED**: `gdb_fname_travel.sh` — ctor call reordered to
  `FUN_141137140(desc, out)` (rcx=descriptor `{TCHAR*@0, len@8, wide@0xC}`,
  rdx=out, r2 @0x141137152/155/158) and descriptor ptr tagged
  `| 0x8000000000000000` in both wide/narrow branches (string path via `js`
  @0x14113715e, untag @0x141137185, wide@+0xC @0x141137188). Either defect
  alone produced D2E113 `fnames pkg=0/0 asset=0/0`. `bash -n` clean; the
  `$(js)` heredoc-substitution trap in my first draft was caught by the
  auditor grep and removed. Live run **not verified** (dump2 lane owns it);
  closer unchanged: non-zero fnames → world change, else force-load package
  / direct `FUN_143e59330`.
- **T04-03 DONE (coordinated)**: checked `cycle5-w2-t10` — touches only
  `security_turret.gd` + tests, zero `mission_controller.gd` overlap, so
  the 2 downgrades landed here: `:371` C3-02 string and `:1608` endgame
  string `PORT_DECISION` → `STILL_UNVERIFIED` (string-only, zero behaviour
  change; headers already STILL_UNVERIFIED). Remaining PORT_DECISION hits
  (1142/3069/3360) KEEP per dossier. Stale test label strings in
  `game/tests/` left untouched (tests untrusted/quarantine lane).
- **T04-06 producer+consumer landed**: `tools/parse_curves.py` synthesises
  the probed EscapeOrderBonus export (keys (0,100)(1,50)(2,25)(3,15) from
  `static_gaps.json`) only when the dump is absent (real dump wins);
  emitted table JSON carries `provenance.interp = STILL_UNVERIFIED …`
  (tags/tangents unprobed — evaluator legacy lerp). Generated JSON
  committed at `game/data/generated/tables/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus.json`
  (force-added; tree is gitignored). `Exporter.cs` `Tables()` now keeps
  the `Matchmaking/` root so the next dump replaces the synthesis.
  Consumer: `Progression.escape_order_bonus(placement)` stub reading
  `GameData.eval_standalone_curve` (per-function Steam proof comment);
  mission_controller wiring deliberately not done (no escape-order source
  in port today — closer: post-match `EscapeOrderPlacement` field).
  Auditor probe: disposable `/tmp/opencode/t04_probe` run — keys +
  provenance asserted, `PROBE_PASS`; `py_compile` clean. gdstyle warnings
  pre-existing; `gdformat` debt unchanged vs HEAD (verified via stash).
- **T04-06 consumer wired (cycle5-w2-t04)**: real dump now on disk
  (`extracted/json/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus.json`:
  RCIM_Linear, zero tangents — verified; tracked generated table still the
  keys-only synthesis, regeneration = curves-producer follow-up).
  `mission_controller._finish_run` registers the escaping peer before
  `build_payout` and stamps its index in `GameState.extracted_players` as
  `escape_order_placement` (-1 = none, fail-closed) on the payout +
  `contract_info` (client-resolved path copies the host's verbatim);
  `_normalise_payout` whitelists/clamps it (-1..3).
  `SaveSystem._escape_order_bonus()` credits it flat (outside the
  difficulty multiplier, like coop/FTUE) as the Matchmaking XP row —
  gated to an observed co-op run, so solo stays 0/blank per KF105;
  £ payout composition untouched. `PostMatchUI._escape_order_text()`
  renders the credited value only (placement 0..3 + bonus > 0), else the
  authored blank cell. Probe `game/tests/test_w2t04_escape_order_bonus.gd`:
  pre-fix 15 FAILs (bonus unused) -> post-fix 21/21 PASS
  (placement 0..3 -> 100/50/25/15 via record->detail->UI row; -1/solo 0).
  Regressions green: batch2_b2 (96), m05_save_xp_ko (36), w9_progression,
  cycle4_c6_economy (36), w7e_endgame; compile 688/0. `test_t02_save_integrity`
  fails identically on HEAD (pre-existing `GameData` identifier at
  save_system.gd:1899 — not this lane). gdstyle check + fmt clean on all
  touched files (two pre-existing fmt drifts in save_system/loot_inventory
  formatted mechanically to pass the pre-commit hook; probe + compile
  re-verified after).

Top divergences: (1) FTUE step engine absent — port has a help browser where shipped has a
69-step gated runner (69+14+1+2+1+1+1 steps); (2) EscapeOrderBonus curve generated-but-unconsumed
with zero src references; (3) SpawnData group counts generated-but-unread at runtime;
(4) deco pedestal cycles invented tableau instead of inventory-driven manager display.

---

## Appendix — depth-2 lane-worker verification (10 blocks, 2026-12-12)

Independent read-only re-verification of every lane above (no files edited by workers, nothing run).
Corrections/concordance notes are folded into the lane verdicts; discrepancies vs the body are
listed here so the body text above is not silently rewritten.

- **T04-01 REWRITE `gdb_fname_travel.sh`; FTUE_P NOT entered (D2E113 completed).** Worker check
  `2026-12-12T01:18:46Z`: `D2E113/gdbfnametravel.log` = `fnames pkg=0/0 asset=0/0` →
  `travel_world_done` (travel executed with null names); `fname_s210.json` GU `numobj=72243`
  (pid 198031) — identical s210 baseline to D2E112 (pid 193484); `actors_s210.json`
  `FTUE_P`=0, `TutorialFairy`=0, `Fairy`×4 = only `BP_CompleteContractFairy_Interactable_C` +
  `BP_ThievesDenFTUELoader_C` (Den actors); playerpos unchanged Den
  `[555.16,27301.22,4102.83]` (`BP_Player_Thief_Spider_C`). Both ABI defects independently
  r2-confirmed (`0x141137152/155/158` rcx=descriptor/rdx=out; `0x14113715e js` sign-bit string
  path → `0x141137185` untag → `0x141137188` wide@+0xC): script calls `ctor(out,desc)` swapped
  AND passes untagged pointer — either alone yields `0/0`. Travel chain r2-verified
  (`0x145018596 call 0x143e59330`, `rcx=rsi,rdx=rdi+0x50,r8=r9=0`); note `REPORT.md:388`
  "world+0x330" phrasing vs r2 (arg1=mgr/context; `+0x330` flip is on `*([rsi+0x158]+0x330)`).
  Closer: fix `ctor(desc,out)` + `ptr|1<<63`, gate on non-zero fnames; if still unchanged →
  force-load FTUE package, else direct `FUN_143e59330(world, this+0x50, 0, 0)`. Live rerun
  `not verified` by either lane.
- **T04-02 PORT-MISSING confirmed, richer counts.** 89 steps total (Test 69/293 entries,
  ThievesDen 14/57, AlertGuard 1/15, DifficultyUnlock 2/6, Ammo/Lightswitch/Throwable 1/6 ea);
  Enter≠null 48/89, Exit 43/89, Skip 2/89, Checkpoint `UseCurrent`×88/`RollbackToPrevious`×1
  (Test `Sneak Past Guard Intro`); 22 condition types, 28 action types (full typed inventory in
  worker block; e.g. `IsInVolume`×54, `MoveFairy`×59, `PlayFairyVO`×41, `SetObjectiveText`×28).
  `DA_Tutorial_Test.AuxiliaryTutorials=[Throwable,AlertGuard,Lightswitch,Ammo]`. Producer caveat:
  `extract_class_assets.py:70-90` `bound(depth=4, max_items=50)` truncates Test's 69 steps to
  50+marker — producer must be uncapped. Closer: `tutorial_scripts.json` (uncapped, file-ordered,
  ObjectPath-joined) + `TutorialRunner` (22 evaluators/28 executors); browser KEEP.
- **T04-03 CONFIRMED (2 downgrade / 3 keep).** Counts: `PORT_DECISION`=5, `STILL_UNVERIFIED`=14
  lines/12 sites. Caveat: `:1142` is the weakest keep (structural delegation, neither expansion
  nor never-implemented; stripping the label ≠ `STILL_UNVERIFIED` as there is no RE gap).
- **T04-04 KEEP confirmed, one caveat:** only QG picks from `TATQuestGraphSceneVariantNode`
  (`game_data.gd:1796-1815`); 13/18 graphs carry SceneVariant nodes (95 `scene_variants` keys).
  "A/B-proven pool 113→74/guards 42→28" (`mission_controller.gd:1213`) is comment-only — no test
  pins 74/28 (113 pinned at `probe_guard_cap_434.gd:104-106`; 42 is a different anchor at
  `probe_guard_positions.gd:264-266`). Closer: pin 113/42-vs-74/28 in Wave 3 or downgrade wording.
- **T04-05 constants CORRECT; sharper port-side divergence.** Stale `live_actors.py:872-874`
  comment is 8B low on **both** offsets (says contracts@save+0x108, LastActive@+0x118; correct
  0x110/0x120) and cites wrong line (`12291` delegate vs `12301` `_playerSaveData`). Port schema
  is lossy/non-1:1: `completed_contracts` dict (`save_system.gd:523,1678-1690`) stores only
  `{best_score,ghost}` keyed by `str(order)`; presence≡Complete; UE states 0..4
  (`TAT_enums.hpp:265-271` Unstarted/Intro/Objective/Outro/Complete) unrepresentable; **no
  `last_active_contract` anywhere** in `save_system.gd`/`progression.gd`; port `ftue_state:int`
  (`save_system.gd:538`) drops UE Version byte (CDO default self-flagged unproven `:533-536`).
  Closer: fix comment; port needs explicit `last_active`+per-contract state or documented lossy label.
- **T04-06 PORT-MISSING confirmed.** Root cause sharpened: Exporter `Tables()` deny-list skips
  `Matchmaking/` (`tools/tat-extract/Exporter.cs:184,213,217-233`), `Makefile:85` runs only
  `tables`. Tangents/interpolation **unknown** (probe = keys only; do not assume linear/step).
  Sibling scoring accessors exist in `progression.gd:500-536` but no escape-order accessor.
- **T04-07 KEEP confirmed; tests `not verified`.** New find: stale comment
  `mission_controller.gd:6948-6949` "Free play … banks nothing" contradicts the KF104 code path it
  introduces (`save_system.gd:2029-2036`). Line drift only (`_finish_run` starts 6958).
- **T04-08 KEEP/REWRITE confirmed, counts exact (13 port Areas = 8 hub + 5 mission_controller).**
  Extra divergences: ledger/wardrobe empty-export invented offsets with **no error/count**
  (`mission_controller.gd:2084,2142`), telescope hardcoded (`:2113`), candelabra/wall/desk
  hardcoded consts (exact vs `ThievesDen_Geo` but unvalidated vs loader), map-table prompt is
  PORT COPY (`den_map_table_area.gd:6-12`), candelabra VfxManager scoped→system-wide fallback
  (`den_candelabra_area.gd:159-161`). Authored anchors verified in generated ThievesDenTest_P
  (deco×4, `MinorLootPlace`×13, phonograph×1, mgr×1 @(-3.7,40.5,269.5), telescope×1).
- **T04-09 KEEP placement; SpawnData generated-but-unused confirmed + NEW bucket-chain divergence:**
  generated `spawners.json` `buckets`=8 entries (4 kinds only), `guard_buckets`=0, so
  `guard_roster.gd:159-189,230-240` falls back to its static contract transcription
  (`source="contract"`, header `:10-22` admits producer half BLOCKED-ON T01). No guard-tagged
  SpawnGroups (Guildhall sole hit = Slithersap valve post). Closers: wire `spawn_data` counts
  into item spawner **and** emit `guard_buckets` in `parse_spawners.py`.
- **T04-10 CONFIRMED; owed grep now closed.** Filelist-proven complete MQD set = exactly 2
  (`extracted/filelist.txt:17479-17480`); `census.json` MQD grep=0. Both examples identical
  (3 SceneVariant options, all other fields empty). Port divergence stands (choice→SceneVariant
  dropped entirely).
