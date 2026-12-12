# CYCLE 5 SYNTHESIS — rewrite queue + removal list (living doc, updated as dossiers land)

Coordinator synthesis of the 10×10 dossiers in `docs/loop/cycle5/teamNN.md`.
Verdicts are only entered here once a lane worker has returned file:line
evidence. Wave-1 = read-only; code lands Wave 2 on sibling worktrees with
fail-pre/pass-post regression tests.

## Confirmed verdicts so far

| Lane | Verdict | Evidence (short) |
|---|---|---|
| T01-02 | PORT-MISSING | 5 ProceduralCamera DAs zero consumers; VelocityFOV hardcode faithful `thief_character.gd:3154-3164` |
| T01-03 | REWRITE | mode-blind mantle ladder `thief_character.gd:4137-4155` vs per-DAM RequiredMode/Speed gates |
| T01-04 | REWRITE | zipwire: shipped = `GetHotwireRange` curve alone; port `min(DA Range, curve)` invented at :4990-4991, arrival threshold hardcoded |
| T01-07 | PORT-MISSING | `GA_OpenToolRadialMenu` + `GA_Map_Primary/SecondaryAction` zero port consumers (select/cycle faithful) |
| T01-01 | KEEP | movement constants faithful |
| T01-02 | PORT-MISSING | 5 ProceduralCamera DAs zero consumers (see below) |
| T01-05 | KEEP | sprint storage-write adoption faithful |
| T01-06 | REWRITE | lean: port invented head-offset/roll vs shipped AN_LeanL/R montage ability + Status.Leaning suppression; no AN_Lean playback in `game/src` |
| T01-08 | REWRITE | authored projectile values match; smoke failsafe 25s vs shipped 10s; slithersap 18 m/s throw + settle-despawn PORT_DECISION unproven (downgrade); radii/masses invented |
| T01-09 | KEEP | Deployed gate faithful (Infinite GE + blocked-tags `:5901/:5937/:5944-45`); label hygiene only (illegitimate PORT_DECISION `:50-52`, dead `FAIRY_STEAL_RADIUS`); N1 semantics open |
| T01-10 | KEEP | DA_CharactersMetadata transcription faithful (caveats honest `:662-663/:659`); 7 minor divergences |
| T04-01 | NOT ENTERED | D2E113: `fnames pkg=0/0`, GU 72243 = D2E112 Den baseline, `TutorialFairy`×0; script bugs r2-confirmed (args swapped + pointer untagged) |
| T04-02 | PORT-MISSING | tutorial runner (89 steps, 22 conditions/28 actions); StringTable browser KEEP |
| T04-03 | REWRITE labels | 2 strings → STILL_UNVERIFIED (`:371,:1608`); 3 KEEP legit (`:1142,:3069,:3360`) |
| T04-05 | KEEP offsets | 0x110/0x120/0x160 stride 0xC exact; port schema lossy (no `last_active_contract`, states 0–4 unrepresentable) |
| T04-06 | PORT-MISSING | `C_Ranking_EscapeOrderBonus` producer+consumer (keys only; tangents unknown) |
| T04-08 | KEEP / REWRITE deco | hub+9 interactables KEEP; deco → inventory-driven `BP_ThievesDenLootDecoMgr` |
| T04-09 | PORT-MISSING | runtime use of SpawnData counts + generated `guard_buckets` (0/static fallback today) |
| T02-01..10 | mixed KEEP/REWRITE | dossier landed (`team02.md`): KEEP numbers/roster/caps/test; REWRITE FSM→ST cutover, EQS wiring, nav-link consumption; PORT-MISSING combat combos/drowsy evaluator/targeting consumer; suite-97 = 803 ms grace timing anchor; DELETE refused for targeting (assets live in shipped trees) |
| T02-05 (corr.) | PORT-MISSING evaluator only | UBS consumer LIVE via `DA_Escalation_Drowsy` (`AIC_GuardBase:1511`/`AIC_Civilian:722`) — DELETE refused; 15 s is cooldown GE, Infinite Asleep magnitude inert |
| T02-01 (corr.) | REWRITE control / KEEP numbers | FSM→ST cutover; speed consts `:63-65` (not `:101`); 7 live PORT_DECISION + 1 downgrade note `:237` |
| T02-03 (corr.) | BT/BB KEEP, EQS REWRITE | producer drops 2/13 authored EQS (`entries[0]` bucketing; `EQS_FindHidingSpot` + unique `SharedTargetPartners` gen) and pins loss as `EXPECTED=11` |
| T02-06 (corr.) | PORT-MISSING consumer | all 9 targeting DAs live in `ST_Guard`(7)/`ST_Civilian`(4)/`ST_ClueGiving`(1); producer emits len=9, port scoring=0; DELETE refused |
| T02-04/05/06 (W2) | LANDED cycle5-w2-t02 | combos producer+consumer (`parse_guard_combat.py`→`guard_combat.json`, `guard_combat.gd` step in melee); drowsy evaluator (`drowsy_evaluator.gd`, 15s cooldown gate at KO recovery; conscious-Drowsy grantor STILL_UNVERIFIED); targeting skeleton (`targeting_scoring.gd` + `guard_bindings.targeting_score`, len=9, producer class="" → kind from input name). Fresh probe 25/25 PASS exit 0 (pre: module FAILs); compile 690/0; gdstyle fmt on new files, warn-only; in-game run not verified. FSM→ST out of scope |
| T02-02 (corr.) | KEEP interp / REWRITE bindings | patrol writer + 11 tags PORT-MISSING; Den file = 160 ST rows `run=4` + 128 non-ST rows (not all run=4); stale "one emitter" headers vs 6 in `EMITTERS` |
| T02-07 | KEEP / PORT-MISSING | roster KEEP (7/7 classes verbatim; `guard_buckets` producer absent), carried KEEP; civilian subtrees PORT-MISSING |
| T02-09 (corr.) | KEEP test / REWRITE clock | flip is claim1→claim2 ≥1 ms (not claim3); stray "803ms" dropped; `emitted_ms` (`noise_bus:184`) unused |
| T05-01 | **RECOVERED → REWRITE roll** | N1 native body `0x145079700` (stub `0x1450952f0`, table VA `0x1481cc300`): relative-weight tier pick (absent tier w=0), `rand@0x147000cf8`=1/32767, uniform index; port percent-roll (`pickpocket_fairy.gd:188,216`) wrong model. Full proof: `N1_NATIVE.md`. Hearing stubs `0x144f46920/0x144f46ad0` → shared native `0x144f38f20` |
| T05-02 | STILL_UNVERIFIED (honest) | quest-charges-cap is labelled port fallback (`loot_inventory.gd:100-110`); shipped proves cap 12 + costs 1/3 + quest rows Major×30/Minor×15; no field proves quest charges/exempt |
| T05-03 | PARTIAL-DIVERGENT | £45/0.3s steal-time faithful (live 2s was driver over-hold); container pick invented position-hash `loot_container.gd:166-175`; stash 1-use invented policy `loot_stash.gd:10`; `[HOLD]` gated on flag not steal-time |
| T05-04 | PARTIAL-DIVERGENT | lockpick producer faithful (24 variations/48 tracks); facade truncates `tracks[0]`; facade↔HUD `lvl-1` vs `lvl` split; jam Lv5/6=80/160 invented vs shipped constant 40 |
| T05-10 | PORT-MISSING (BP only) | `BP_PhysicalCloth` producer spec (Exporter `Tables()` skip + `ChaosClothConfig` → `cloth_simulation.json`); `SKM_TarpA/B/C` consumed mesh-side (.glb); 12 placements all main-menu; no cloth consumer in `game/src` (grep 0) |
| T06-06 | REWRITE (proven) | junction: PowerNetworkComponent + surge absent from port; 1444/1444 edges wall-direct; earlier `T117` label refuted → UNVERIFIED only |
| T07-01 | PORT-MISSING (loader drops) | core arrays consumed; dropped: `spawn_elements` (22 files/3,389 records), `sky_atmospheres` (2/2), `actors[].lockdown_binds` (478), 409/477 actor classes, diagnostic meta keys in all 107 levels |
| T07-02 | PORT-MISSING | nav sidecars unconsumed (TLinks 1,487 + doorlinks 225 on disk); areas/radius dropped; exact-weld only (765 dump2 components) |
| T07-03 | KEEP | authored collision complete |
| T07-04 | PORT-MISSING | vault island still `path_polys=0` in-runtime |
| T07-05 | REWRITE | scene-variant selection ignores SC/SS graph |
| T07-06 | PORT-MISSING | SpawnData groups; item SpawnGroup min/max unenforced (spawns every marker) |
| T07-08 | REWRITE | `safe_room_dressing` fabricates unproven co-location (prove KF14 or delete) |
| T07-09 | NOT-CONSUMED-PROVEN (not DELETE) | cubemap/MapBuildDataRegistry has no port consumer, but delete needs rule-4 absence proof (shipped assets exist) — stays port-scope exclusion, not a deletion |
| T07-10 | SPLIT | foliage KEEP-via-FISC; grass PORT-MISSING (`SM_Grass` blades); LGT type-defs are the only delete leg in T07 |
| T08-final | (team08.md @ `b5ee979c`) | T08-01 recount 43 (not 44) zero-hit ABPs; T08-02 inverse-distance 2D flaw + 6/14 unimplemented; T08-05 HelpUp ApplyEffect present (ownership unresolved); counts in dossier |
| T10-01 | PORT-MISSING (KEEP evaluator) | GAS v1 dash-only prod wiring (`thief_character.gd:5459-5467` loads gas.json, `:5539` discards try_activate, float `dash_cooldown` drives); EffectSet NEEDS-PRODUCER **stale** — 11/11 on disk 1:1 (`parse_gas.py:447-491`); `parser_ignored_params.json:3147` falsely claims unread |
| T10-02 | REWRITE | save_system port-shaped schema; UE field axes missing |
| T10-03 | REWRITE wiring | Exporter `Tables()` roots fix is the lever (not parsers) |
| T10-09 | COURT: 77 hits / 27 files live (105/28 stale) | LEGIT-EXPANSION 0 · LEGIT-NEVER-IMPLEMENTED 0 proven · DOWNGRADE 67 lines (closers named per file) |
| T10-10 | pending worker | dead-code court running (T10-05 VO + T10-10 outstanding at last merge) |
| T03-08 | SPLIT | device significance bands match shipped BP tables exactly; tick DA (≤15/30/60/100m → 0/0.03/0.05/0.1s) NOT-CONSUMED for guard movement (sole referencer `BP_Guard_Base.json:686`) |
| T03-05 | KEEP | stealthball producer→generated→HUD live (21 slices, 256², PF_DXT5); light_probe raycast chain live; dead layer: producer directional mapping bypassed by authored linear bucketing `hud.gd:5520-5527` |
| Infra corr. | `TAT.hpp` EXISTS | `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` (775K, verified): `UTATStealthScoreComponent:13002`, `Source_StealthDetectionScore:2088`, `SpeedOfSoundSq@0x88:8125`, `ReportNoiseEventWithLoudness:8128`, `GetRandomLootItem(ETATLootType&,int32&,float,float):10829`, `UTATTravelMgr:13410` (`ServerInitiateTravelToWorld(contextObj, TSoftObjectPtr<UWorld>&, ETATTravelType):13414`) — native-anchor shortcut; leads forward to T03-02/T05-01 (grandchild sessions not directly addressable) |
| T07-07 | REWRITE + data fix | `LANDSCAPE_LAYER_TEX` sole source (`level_loader.gd:71-77`, use `:10966`); authority `M_Landscape` ReferencedTextures; GroundA→`T_GroundDirtA_D` absent from shipped material (only `T_GroundDirtC_D`) |
| T07-10 | PORT-MISSING | vegetation/grass/foliage systems authored in shipped data, no port consumer (full proof in worker block) |
| T09-10 | KEEP / bespoke PORT | StringTables PASS 54/54 identical (parse_tables/parse_locres, no parse_localization.py); LevelSequence×3 zero-consumer → bespoke beat, do NOT delete |
| T08-10 | CONFIRMED | recount: 38 strict-zero + 2 comment-only = 40 no-code-consumer DAMs, 40/40 shipped present → DELETE=0 proven (rule-4 absence leg fails) |
| T06-02 | KEEP-file / PORT-MISSING gate | `MaxDistanceToFireBeam` proven unread (0 hits; 50m CDO + 50 overrides dropped); remainder faithful incl. fail-closed |
| T06-03 | KEEP + 3 mandatory fixes | turret: `AutoSuccess 5.0 UU`=0.05 m but port uses 5.0 m (100×, `:131/:758`); `pov_backward_m` misread as UP height (`:281/:798`; alarm_eye fixed, turret didn't); swivel direct-vs-map precedence wrong (`:320` STILL_UNVERIFIED) |
| T09-08 | PORT-MISSING | both map-sprite DAs absent (23 glyphs + PlayerKO transient); procedural HUD markers instead |
| T09-04 | KEEP×3 / PORT-MISSING×1 | contract_table/ledger data-driven KEEP; mission_prep fallback divergence; post-match tip (`DA_PostMatchFeedbackTips` 1 tip) zero port hits |
| T09-02 | PARTIAL / REWRITE | menu structure+labels re-aligned; quit-confirm missing (two-press relabel `:892`, file's sole PORT_DECISION); PLAY boots contract#1 not ThievesDen; video/general settings rows missing/collapsed; `mobile_touch_ui` wholly port-invention (no shipped counterpart) |
| T04-04 | KEEP | QG variant union; caveat: A/B 74/28 numbers unpinned |
| T04-07 | KEEP | KF104/B4; stale "banks nothing" comment |
| T04-10 | PORT-MISSING (producer) | only 2 MQD assets exist (filelist-proven); facts path KEEP |
| T05-06 | KEEP port / fix nav | clue wedge = dump2 servo artifact (`live_actors.py:1276-1350`); real gap: doorlinks skip non-swinging doors `nav_runtime.gd:370-381` |
| T05-08 | mixed | `escape_gate` invented re-arm shell; `ladder_truck`/`street_car` authored; `world_pickup` ammo STILL_UNVERIFIED/invented |
| T05-07 | DIVERGENT | port nav never consumes dump2 doorlinks (225 links/54 doors on disk; REPORT 284/63 stale); vault island reproduced by omission; `CanBeLockpicked=false` 12/12 vault records |
| T06-05 | CONFIRMED inert carrier; powered-gate PORT-MISSING | `ErrorMagneticallyLocked`/`_closeWhenUnusable` no reader in `vault_door.gd` (grep-proof) |
| T06-08 | KEEP | binary portal model over 285 portals; 2 FTUE_Geometry placements missed; `authored_scale` unread |
| T06-09 | PORT-MISSING CONFIRMED | DA values verbatim (6.0/30.0, tick 2.0, crank 3.0×4); `consumer_hits=0`; native tick law not verified |
| T08 (W1) | REWRITE×3, PORT-MISSING×6 | BlendspaceEvaluator test-only; 38 DAM assets zero-consumer (proof in team08.md) |
| T09 (W1) | REWRITE×3, PORT-MISSING×5 | ping hardcode vs 19 contexts; 0 VideoStreamPlayer; 225 UMG layouts/probe-only |

## Wave-2 integration (2026-12-12, `dump2` HEAD `38da83d3`)

Merged: turret AutoSuccess/POV (`d23abbb0`), T10 labels 77→10 (`79750711`),
T03 HearingLaw2+seam+donut (`7883b0d1`), T05 N1 relative-weight roll
(`0f406047`), T04 FTUE FName-ABI script + ranking curve (`fa0a3729`,
`38da83d3`). Compile syntax: `687 checked, broken: 0` (not correctness).
Pending leads: T01 (auditor running), T02 (recovered in w2-t02, auditor),
T06 vault (auditor running), T07 loader (fail-pre probe 4 FAILs quoted;
GroundA→DirtC + spawn/lockdown/sky/boundaries consumption in progress),
T08 producers, T09 (2 auditors running). HearingLaw2 ran 2026-12-12
(used 4/8): offsets proven (+0x88/+0x134), loudness gate ≤1e-8; multiplier
CDO value + travel-time leg still unrecovered — see `HEARINGLAW2.md`.

## Wave-2 queue (draft order, pending full dossiers)

1. T01-03 mantle gates + T08-03/04 DAM producers (same data dependency).
2. T06-05 magnetic powered-gate in vault_door; T06-09 cuckoo chirp producer+logic.
3. T04-01 FTUE_P entry (blocked on D2E113 next lever; second agent owns live).
4. T10-09/T10-10 courts → PORT_DECISION downgrades + proven dead-code deletions.
5. T03-02 hearing law (serialized Ghidra `HearingLaw.java`, budget ≤6) → N2.
6. T05-01 N1 loot weights (r2/Ghidra anchor `0x145058910` reg-struct) → data.

## Blockers (named, not fabricated)

- `make audit`: 51 stamp drifts need `APPROVED_BY` attestation (owner).
- `oracle_gate` 241 UNRESIDENT; `visual_gate` odiff binary missing (env).
- FTUE_P entry: D2E113 `fnames 0/0`, GU 72243 (Den) — not entered.

## Tree-state warning

Sibling cleanup commit `b5ee979c` (2026-12-11) deleted the mass `docs/`+`audit/`
files and renamed `AGENTS.md→AGENTS.md.bak`; coordinator verified
`git diff 970f1ccc..HEAD -- game/` is empty (`game/` untouched). NOT this
program's work. Coordinator commits use explicit paths only.
