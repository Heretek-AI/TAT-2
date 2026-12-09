# Wave-2 EXHAUSTIVE Verify 05–08 — FINAL

Depth-1 exhaustive verifier, zero-trust, read-only (no make/Godot; no new Ghidra — strings greps on prior-pass corpora only). Targets: `docs/re_validation/05_player_gadgets.md` (63), `06_ai_devices.md` (125), `07_interactables_loot.md` (83), `08_native_cpp_ghidra.md` (30), all @ `18d721b8` (branch `rewrite`).

**Coverage rule (this pass):** EVERY `VERIFIED_EXACT / CONFIRMED-CLEAN / VERIFIED_CLEAN / PASS` ticket and EVERY `STILL_UNVERIFIED / UNVERIFIED` ticket in 05–08, plus clean legs of split/PARTIAL tickets, re-checked independently from cited sources. This supersedes the spot-check scope of `_wave2_verify_05_08.md` (61 rows); where both passes agree, evidence below is the fresher read.

**Leaf status:** All 4 leaves returned and folded (05 `ses_da3235842ffe9noyMwghbylICU`, 06 `ses_da3235843ffe30JTcVKvSOePnW`, 07 `ses_da3235841ffeE3em3d6reamiia`, 08 `ses_da3235841ffc02kSuJCgngn5Uz`). Leaf 05 returned after the lead's initial self-complete pass; its rows were folded by addendum — where lead and leaf both graded a ticket they agree (differences noted). 05 rows are marked `LEAD` (lead greps) and/or `LEAF05` accordingly. No ticket in 05–08 remains `PARTIAL-LEAF-PENDING`.

**Verdict normalization (verifier-side only):** CONFIRMED / REFUTED / PARTIAL per ticket. Legacy source labels are preserved verbatim in domain files; the prescribed-5 mapping (§1) lives only here.

## 1. Prescribed-5 recount + legacy mapping (mapping only here; domain files authoritative)

Prescribed set: `VERIFIED_EXACT | MISMATCH_CONFIRMED | INVENTED_IN_PORT | MISSING_IN_PORT | STILL_UNVERIFIED`. PARTIAL is not a prescribed verdict — retained verbatim, split per sub-claim in-file.

| Legacy label (domain files, verbatim) | Prescribed bucket |
|---|---|
| `CONFIRMED-CLEAN`, `VERIFIED_CLEAN`, `PASS`, `CONFIRMED` (08, value/semantics established) | `VERIFIED_EXACT` |
| `BROKEN`, `WRONG-VALUE`, `FAIL` (07), `PARSER_DEFECT` (producer ≠ authored) | `MISMATCH_CONFIRMED` |
| `INVENTED`, `INVENTED_LOGIC` | `INVENTED_IN_PORT` |
| `DEAD/GAP`, `STUB_OR_NOOP` (authored counterpart exists) | `MISSING_IN_PORT` |
| `UNVERIFIED*`, `STILL_UNVERIFIED`, `UNVERIFIED_PORT_DECISION`, plain `PORT_DECISION` (unverified class) | `STILL_UNVERIFIED` |
| `PARTIAL*`, `TECH_DEBT`, `STALE_DOC`, `BAD_TEST_OR_GATE`, `CORRECTED`, `SEPARATE_NOT_424`, `NOTE`, `REFUTED` (08-13: audit-attribution refuted) | retained verbatim (no prescribed equivalent; `REFUTED` noted per row) |

Header-recount census (lead script recount of ticket headers; authoritative over prose §Counts where they differ):

| Domain | Headers | VERIFIED_EXACT-class | MISMATCH-class | INVENTED-class | MISSING-class | STILL_UNVERIFIED-class | PARTIAL / other retained |
|---|---|---|---|---|---|---|---|
| 05 | 63 | 5 headers start CLEAN (05-04, 05-11, 05-31, 05-34, 05-37); doc primary census CLEAN 4 + 2 split-clean legs (05-34, 05-10-burn) | 17 `WRONG-VALUE` | 13 headers start `INVENTED` (incl. splits 05-10-floor, 05-55-band) | 10 `DEAD/GAP` headers | 3 (05-14, 05-18, 05-33) | 15 `PARTIAL*` |
| 06 | 125 | 31 headers start `VERIFIED_CLEAN*` (30 in doc final census + split 06-104) | 28 `BROKEN` (+4 `PARSER_DEFECT`) | 19 `INVENTED_LOGIC` | 13 `STUB_OR_NOOP` | 18 headers contain `UNVERIFIED` (incl. 06-71 gating leg; 15 `UNVERIFIED_PORT_DECISION` primary + 06-20 plain + 06-29 `PORT_DECISION`) | 5 `TECH_DEBT` (06-55 dual-tagged), 3 `STALE_DOC`, 1 `BAD_TEST_OR_GATE`, 1 `CORRECTED` (06-81), 1 `SEPARATE_NOT_424` (06-24), 1 `NOTE` (06-125) |
| 07 | 83 | 20 `PASS` | 38 `FAIL` | — (FAIL covers) | — | **9 `UNVERIFIED` headers** (07-04, 07-05, 07-21, 07-33, 07-44, 07-47, 07-55, 07-58, 07-70) | 13 `PARTIAL`, 3 `PORT_DECISION` |
| 08 | 30 | 14 `CONFIRMED` | 1 `REFUTED` (08-13, retained) | — | — | 8 `STILL_UNVERIFIED` headers → **7 stand** after exhaustive regrade (08-25 → `PARTIAL`, §4) | 7 `PARTIAL` headers → 8 after 08-25 regrade |

**Census corrections carried (headers win over prose):**
- **07:** doc §Counts (`PASS 20 / FAIL 40 / PARTIAL 14 / PORT_DECISION 3 / UNVERIFIED 6 = 83`) is **wrong on three buckets**. Header recount (both lead and Leaf-07, independent): `20 / 38 / 13 / 3 / 9 = 83`. The dispatch brief's "07: 6 terminal" inherited the erroneous §Counts. The doc §Coverage "4 terminal STILL_UNVERIFIED" is a different axis (sub-leg residuals: 07-55 header-UNVERIFIED, 07-61 PARTIAL, 07-53 FAIL, 07-63 FAIL). **Correct figure: UNVERIFIED = 9.**
- **06:** doc §Final-counts lists 06-71 plain under `VERIFIED_CLEAN 30`, but its header is split `VERIFIED_CLEAN (wiring) / UNVERIFIED (gating)` — exhaustive verdict `PARTIAL` (§3). Header `VERIFIED_CLEAN*` = 31 because split 06-104 is counted `BROKEN`-primary in the doc census. Doc final-counts arithmetic (123 + double-tags 06-87/06-105 + dual-defect 06-100 = 125) otherwise stands.
- **05:** doc §Counts prose reconciles to 63 only via split folds (CLEAN 4 + split-clean 2); header-start grouping differs on splits only (05-34, 05-10, 05-55). Total 63 agrees both ways.
- **05-14 census numbers: STRUCK** (carried from prior W2, independently re-run LEAD this turn — §2). Doc sentence "GE CDO census (n=22): neither 15, Infinite-only 4, HasDuration+magnitude 1" is irreproducible and internally inconsistent (15+4+1=20≠22) and must be struck/re-scoped wherever quoted. The ticket's `UNVERIFIED-NEEDS-DUMP` verdict itself stands.

## 2. Domain 05 — Player & Gadgets (LEAD core + Leaf 05 folded)

Lead re-reads (python3 JSON property walks + file greps on live tree @ `18d721b8`) cover the CLEAN-core + UNVERIFIED set; Leaf 05 (returned after the lead pass, folded by addendum) independently re-read the same sources and additionally graded every PARTIAL clean leg. Prior W2 spot-check (`_wave2_verify_05_08.md` §05) agreed on every overlapping ticket. **Lead and Leaf 05 agree on all overlapping tickets** (05-04/11/31/37 CONFIRMED; 05-34 PARTIAL split; 05-14 emptiness + census-strike; 05-18/33 honest; 05-32/38 legs). Leaf-05-only evidence (Godot line sightings, DA rows, tag consumers) is cited inline below.

| Ticket | Legacy label | Exhaustive verdict | Evidence re-read live (LEAD) |
|---|---|---|---|
| 05-04 | CONFIRMED-CLEAN | **CONFIRMED** (LEAD) | `extracted/json/Gameplay/Defensive/Dash/GA_Dash.json`: `Stamina`=0 hits, `CostGameplayEffectClass`=0, `CooldownGameplayEffectClass`=1. All `Defensive/Dash/GE_*.json` + `Tools/Dash/*.json`: `Stamina`=0; cooldown Duration values 10.0 (base) / 5.0 (short) sighted. Absence proof reproduced exactly. |
| 05-11 | CONFIRMED-CLEAN | **CONFIRMED** (LEAD) | `extracted/json/Gameplay/Abilities/Effects/Regen/Stamina/GE_Stamina_Regen.json`: `Properties.Period.Value=0.1`, first `Coefficient.Value=0.25` (×2.5/s at 0.1 period). `extracted/json/Gameplay/Tuning/CT_PlayerStats.json`: `Rows.BaseStaminaRegenRate.Keys=[{1.0,2.0},{3.0,2.0}]`. Tick math 2.0×2.5=5.0/s exact as claimed. |
| 05-31 | CONFIRMED-CLEAN | **CONFIRMED** (LEAD) | `extracted/json/Character/Player/BP_Player_Base.json` `[133]/Properties`: `MaxWalkSpeed=360.0`, `MaxWalkSpeedCrouched=180.0`, `SprintSpeedIncrementBase=90.0`, `SprintSpeedIncrementForward=90.0`, `JumpZVelocity=550.0` → 3.6 / 1.8 / 5.4 / 5.5 m/s exact. |
| 05-34 | CONFIRMED-CLEAN (base+boost) / DEAD (const) | **PARTIAL** (LEAD: base leg CONFIRMED; boost leg rests on 08-19 cross-ref; dead-const consumer leg not exhaustively re-grepped) | Base: `[112]/Properties.FirstPersonFieldOfView=85.0` sighted. Boost constants (5.0/350/700/1.5/10) — CONFIRMED in domain 08 (08-19 CONFIRMED†, §5). Dead const: `CAMERA_FOV_SPRINT` def sighted at `game/src/player/thief_character.gd:159` (single hit in that file); game-wide consumer census **not re-run this turn** — split leg remains as doc'd, pending leaf population (§5). |
| 05-37 | CONFIRMED-CLEAN | **CONFIRMED** (LEAD) | `extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json` `[2]/Properties`: `FairySpeed=450.0`, `FairyLifeDuration=20.0`, `MaximumFacingAngleToBlock=30.0`, `DelayedStartTime=0.2`. `…/BP_Pickpocket_Tool.json` `[1]/Properties`: `TargetMaxRange=2500.0`, `TargetMaxViewAngleDeg=9.0`. `…/GE_Pickpocket_Cooldown.json`: `DurationMagnitude` ScalableFloat `Value=0.5`. (Doc cites these files without the `PrimaryTools/` segment; values exact.) |
| 05-32 (clean leg) | PARTIAL | **PARTIAL — capsule leg CONFIRMED (LEAD, Spider side)** | `extracted/json/Character/Player/BP_Player_Thief_Spider.json`: `CapsuleHalfHeight=89.0` (two sightings). Base-side 91.0 carried from prior-W2 lead read, **not re-grepped this turn**. Radius/crouch/floor/air/steer legs pending leaf (§5). |
| 05-38 (clean/conflict leg) | PARTIAL (CONFLICT+UNVERIFIED) | **PARTIAL — conflict CONFIRMED (LEAD); semantics still open** | Fairy `[2]`: `Minor Loot Chance=1.0`, `Major Loot Chance=6.0`. `…/GA_Pickpocket_AcquireTarget.json` `[23]`: `Minor=1.0`, `Major=3.0`, `RequiredHoldDuration=0.5`. `RandFloat`=0 and `FRand`=0 in both files → percent-vs-weight semantics **unresolvable from dumps** (search now closed by LEAD; doc's `PARTIAL (CONFLICT+UNVERIFIED)` stands). |
| 05-14 | UNVERIFIED-NEEDS-DUMP | **PARTIAL — emptiness CONFIRMED (LEAD); doc census REFUTED → STRIKE** | Emptiness: `GE_Nisha_StatMods.json` `DurationPolicy`=0, `DurationMagnitude`=1 (`Value=30.0`); `GE_Cotter_StatMods.json` both 0; `extracted/json/Gameplay/Abilities/GE_PlayerStartingStats.json` both 0. Independent LEAD census (file-level presence of either field; scopes stated): Effects-only n=55 (neither 23 / Infinite-only 15 / HasDuration-only 4 / magnitude-only 6 / both 7); Effects+Defensive n=59 (24/16/4/7/8); Stamina+Regen+Players n=16 (8/5/2 both/1 magnitude-only). Matches prior-W2 leaf recounts exactly. Doc's "n=22: 15/4/1" must be struck or re-scoped to one of these scopes; `UNVERIFIED-NEEDS-DUMP` verdict stands. |
| 05-18 | UNVERIFIED-NEEDS-DUMP | **CONFIRMED-honest (LEAD)** | Full-tree grep `extracted/json/**/*.json`: `SlidingEnabled` = 0 files, `FOSESlidingSettings` = 0 files. Absence reproduced; label justified. |
| 05-33 | UNVERIFIED-NEEDS-DUMP | **CONFIRMED-honest, strengthened (LEAD)** | `MaxStepHeight`=0 in `BP_Player_Base.json` **and** in `extracted/json/Core/BP_TATPlayerCharacter.json` (closes prior-W2 unchecked leg). `extracted/raw/TAT/Config/DefaultEngine.ini`: `AgentMaxStepHeight=45.000000` present (navmesh, not CharMoveComp — as doc states). Both previously-unchecked sources now checked; `UNVERIFIED-NEEDS-DUMP` justified. |

**05 counts:** CLEAN-core checked exhaustively: 05-04, 05-11, 05-31, 05-37 CONFIRMED; 05-34 PARTIAL (split). UNVERIFIED: 05-14 PARTIAL (census struck), 05-18 CONFIRMED-honest, 05-33 CONFIRMED-honest. Clean legs closed by LEAD greps: 05-32 capsule (Spider side), 05-38 conflict.

### Leaf-05 folded rows (PARTIAL clean legs — defect legs not re-graded)

| Ticket | Verdict | Evidence (LEAF05 re-read) |
|---|---|---|
| 05-01 | PARTIAL (long-cooldown leg CONFIRMED) | `thief_character.gd:4455-4467` reads GA linked GE, fallback 10.0 (`:657`); `GA_Dash.json[18]` `CooldownGameplayEffectClass=GE_Dash_Cooldown_C`; `GE_Dash_Cooldown` HasDuration 10.0. Open: Short (5.0) never branched to. |
| 05-10 | PARTIAL (burn leg CONFIRMED-CLEAN) | `:3452-3456` climb burn = `CT_StaminaSystem Climb.Base` = 0.0 (fallback 0.0); `GE_ConsumeStamina_Climbing` coeff 1.0, no threshold. Open: `:3372` 2.0-floor detach. |
| 05-15 | PARTIAL (defaults leg CONFIRMED) | DA count=2; Chameleon `[Glamour,SmokeBomb]`, Spider `[Zipwire,SmokeBomb]`; blocks Primary×1/Secondary×2; Godot `:792-797` matches primary+smoke. Open: per-char availability, forced `slithersap` secondary-B. |
| 05-20 | PARTIAL (allowlist/Ivy leg CONFIRMED) | `:910-919,933-959` allowlist + Ivy speeds; UE Ivy `125/125/JumpEnabled=false`, base `250/0.1/true/{500,0,200}`; generated unconsumed. Open: angles/corner/cancel-cd/climb-jump/blocked-tags (0 consumers). |
| 05-22 | PARTIAL (`DODGE_DURATION` leg CONFIRMED) | `:680` = 0.3 = `GA_Traversal_Dodge` CDO (Backstep 0.2, tolerance 100). Open: distance 3.0 / cooldown 1.0 / air-lift +UP×2.0 uncited. |
| 05-23 | PARTIAL (hole-honesty leg CONFIRMED) | Sap `ProjectileComp` = `{bRotationFollowsVelocity:false}` only; `InitialSpeed`/`MaxSpeed`=0 in sap BP+Tool; Godot `:616` admits same. Value 18.0/0.35 remains invented/open. |
| 05-26 | PARTIAL (30 m/s/bounce/friction/lifespan legs CONFIRMED) | `BP_Projectile_SmokeBomb[11]` 3000/0.064/1.0; WorldActor LifeSpan 25.0; Godot consts match. Open: spin/mass/radius uncited; 60 m/s cap unimplemented. |
| 05-30 | PARTIAL (23 m/s leg CONFIRMED) | `GA_HoldThrowable[23]` `MaxSpeed=2300, ArcParam=0.9`; Godot `dir*23.0` flat. Open: lob unapplied; Heavy misroute (→05-61). |
| 05-32 | PARTIAL (radius/crouch/floor/air legs CONFIRMED) | Godot `:58` 0.32 / `:68` crouch 1.0 / `:86` 60.0 / `:81` 0.5 vs UE `32.0/50.0/60.0/0.5`. Open: half-height Base 91 vs Spider 89 (LEAD confirmed Spider side); steer 14.0 no-source. |
| 05-34 | PARTIAL (base+boost CONFIRMED-CLEAN leg; dead-const leg sighted) | `:41-43` 54.54/85.0; boost `:2382-2386` `5*pow(clamp01((v−350)/350),1.5)` lerp 10/s; UE FOV 85.0/Scale 0.5; no VelocityFOV JSON (`find`=0); constants rest on `appendix_re_extracts.md:163-236` RE, corroborated by 08-19 CONFIRMED†. Dead const: def `:159` + test pin `test_m2_player.gd:98` only, 0 production readers (closes LEAD open leg). |
| 05-35 | PARTIAL (×0.6/×0.3 legs CONFIRMED) | Carry GEs `Multiplicitive 0.6` / ×0.3 + Climb ongoing-tag; consts `loot_inventory.gd:53-54`. Open: 6 granted tags, 0 consumers ⇒ 3.24 vs authored 2.16 m/s carry-sprint. |
| 05-38 | PARTIAL (Minor/conflict legs CONFIRMED) | Fairy Minor 1.0 + Major 6.0 vs GA Minor 1.0 + Major 3.0 (LEAD agrees); `RandFloat/FRand/RandomFloat/Percent`=0 both files ⇒ percent-vs-weight STILL UNRESOLVABLE (closes LEAD open leg); `is_major_loot` read-only, never set ⇒ major branch unreachable. |
| 05-43 | PARTIAL (code-fact leg CONFIRMED) | `is_tool_available :1902-1907` checks global sets only; overclaim comments sighted; DA lists per 05-15. Open: Blackjack composition caveat. |
| 05-46 | PARTIAL (ignore-save + defaults legs CONFIRMED) | `get_loadout` grep in thief = 0; trio hardcoded `:788-797`; save/wardrobe loadout machinery exists unread; DA primary+smoke match. Open: forced `slithersap`; save default zipwire-for-Chameleon. |
| 05-47 | PARTIAL (drift leg CONFIRMED) | `LEGACY_TOOL_IDS` sap/fairy only, no glamour↔disguise bridge; wardrobe `glamour` vs thief `disguise`; HUD icon map lacks both primary ids. UE `Tool.Type.Glamour`/`BP_DisguiseV3_Tool`. |
| 05-51 | PARTIAL (seat-never-consulted leg CONFIRMED) | `:4128` always `WireCooldownSecondary` (5.0); CT Primary 10.0 has 1 hit in all dumps (definition only); `GE_Hotwire_Cooldown` RowName=Secondary. Open: row-selection semantics — do not flip to 10.0. |
| 05-55 | PARTIAL (authored subset CONFIRMED-CLEAN) | Range 2000→20.0 / Speed 2300→23.0 / Arrival 100→1.0 / MaxAmmo 4 sighted in Godot consts. Band cluster (6 constants `:403-414,:178`) remains invented/open. |
| 05-57 | PARTIAL (5.0-coincidence leg CONFIRMED) | Launch emit legacy 5.0 `"wire"`; DT Crank/Attached/ActiveShock 500cm, ActiveTravel 600cm; `GA_Hotwire_Crank` stim tag has no exact DT row. Open: wrong-phase routing. |

**05 census (LEAF05 independent recount, `Default__GE_*` CDO `Properties` only):** Scope A — all `GE_*` under `extracted/json/Gameplay/Abilities/`, n=59: neither 26 / Infinite-only 15 / Infinite+mag 1 / HasDuration+mag 7 / HasDuration-only 4 / mag-only 6. Scope B — `Effects/` only, n=55: 23/15/1/6/4/6. Scope C — Stamina+Regen+Players, n=16: 8/5/0/2/0/1. LEAF05 and LEAD censuses agree on scopes B/C totals (bucket splits differ only by category scheme); doc's "n=22: 15/4/1" matches **none** of the tested natural scopes (also checked: all-Gameplay n=166, Defensive n=4, Effects-excl-Damage n=39, +Movement n=20). **Strike stands; qualitative claim (absence ≠ HasDuration-0) survives on the three named GEs.**

**05 fabricated citations: NONE** (LEAF05 §3 + LEAD agree; the 05-14 counts are wrong numbers, not path/line/property citations — counted once in §6).

## 3. Domain 06 — AI & Devices (Leaf 06, all returned)

Recounts (Leaf 06, python3, independent): **21 StateTree files (3 root + 18 sub), 459 states, 467 transitions** — exact. Distinct `AI.StateTree.*` tags = **3** (`Combat`, `ForcedAgro`, `IntruderInitialReaction`). Distinct `StateTreeEvent.*` values = **17** (6 live consts at `game/src/ai/statetree/events.gd:41-58`). 06-79 DOC-DRIFT stands: "17" = event tags, not trees. Ward census (`devices_runtime.json`): 143 wards (slow 80 + blocker 63), 0 `WardInitiallyActive` overrides, 143/143 `power.require=null`, 2919 action refs — all doc claims exact.

### Clean set (30 doc-census + splits) — 26 CONFIRMED, 4 PARTIAL, 1 split-PARTIAL

| Ticket | Verdict | Evidence (Leaf 06 re-read) |
|---|---|---|
| 06-01 | CONFIRMED | All 8 `DT_ReactionEvents` rows verbatim; `reaction_roles.gd:38-50` exact (Heavy 2/0.5, Light 2/0.0, Phonograph 0, Chaser 1/5.0, Fixer 1/0.0). Nit: doc table abbreviates Combat query `EQS_Default`; JSON = `EQS_ReactionEvaluator_Default` (non-material). |
| 06-19 | CONFIRMED | `tat_beam.gdshader:41` `depth_draw_never,shadows_disabled`; cone caps off, no CollisionShape; `SearchCone` grep = 0 in `BP_SecurityTurret.json`; `VolumetricScatteringIntensity=0.0` @`:6048`. |
| 06-23 | CONFIRMED | No mesh creation in `sight_model.gd`/`light_probe.gd`; spot-cone gate read. |
| 06-52 | PARTIAL | Clean leg CONFIRMED: 25.0m = `HearingRange 2500.0` (`AIC_GuardBase`/`AIC_Civilian` CDOs); `Car_Alarm 5000`/`GlassBreak 10000`; caps at `guard_ai.gd:2384-2385`, `civilian_npc.gd:707-708`. Open leg: native cap application unverifiable from dumps (doc says so). |
| 06-53 | CONFIRMED | `WORLD_MASK=1` (`hearing_occlusion.gd:32`); loader layers match (`level_loader.gd:5962,8788-8789`). |
| 06-57 | CONFIRMED | `DA_LoudnessModifiers` 22 rows recounted (0.0×5, 1.0×2, 1.5×15); `CANONICAL` 22 names match. |
| 06-61 | CONFIRMED | `parse_hearing.py` `round(cm/100,4)` + consumer metric-preference; DT cm values re-read. |
| 06-65 | CONFIRMED | Flicker 0.2/0.1 + colours vs `appendix_re_extracts.md:72,74`; off-branch steady. |
| 06-70 | CONFIRMED | `BP_Projectile_SecurityTurret.json` CDO (Damage 10, Destroy 2, Stuck 2, LifeSpan 30; `MaxSpeed=4000`); Godot consts match. |
| 06-71 | PARTIAL | Wiring CONFIRMED (`PromptTurnOff/On` `:562-563`, toggle, `BP:1342/1348`, `ST_Interactables:17-18`); gating open (`_allowManuallyChangingPowerState` absent all 5 CDOs). **Census tension carried:** header is split; doc §Final-counts files it plain-clean — correct exhaustive filing is PARTIAL. |
| 06-73 | CONFIRMED | `device_layer.gd` difficulty threading; fire/alarm difficulty values match BP maps. |
| 06-74 | CONFIRMED | Defaults 2.0/10.0; UE alarm rows 2.0/1.0/0.25. |
| 06-75 | CONFIRMED | `DEFAULT_MODE=MODE_OFF`; shadow-only default. |
| 06-76 | CONFIRMED | Patrol fail-closed (`mutates()=false` sighted). |
| 06-77 | CONFIRMED | No write-back in shadow `tick()`. |
| 06-78 | PARTIAL | Honest-algebra leg CONFIRMED (`coverage.gd:114-116`); `fully_parity_covered_trees` count **not settled** (needs census execution; vacuous-tree tasks make parity_unknown>0 likely ⇒ count 0, unproven). |
| 06-80 | CONFIRMED | `trace_all_trees()` starts all 21; comment matches recount. |
| 06-84 | CONFIRMED | Ward CDOs `WardInitiallyActive=false`, immunity 1.0, holds 1.0/1.5; 143/143 require=null. |
| 06-86 | CONFIRMED | Entry-edge + immunity gate read. |
| 06-88 | CONFIRMED | Explicit-true-only power gate read. |
| 06-89 | CONFIRMED | `BeamLength×CM_TO_M`, radius 0.10m, pivot-only rotation. |
| 06-91 | CONFIRMED | Flee + `NPC.Yelp` 2500 / `CallForHelp` 3000 DT rows verified. |
| 06-99 | PARTIAL | Values leg CONFIRMED (base sight block {1500/2000, 9°, NearClip 150}); variant rows not individually re-read; BROKEN×2 correctly deferred to 06-100. |
| 06-103 | CONFIRMED | Alarm-delay multipliers [1.0/0.5/0.1] verified in BP + producer. |
| 06-107 | CONFIRMED | Blocker/slow family split; `family_of` exact. |
| 06-109 | CONFIRMED | Slow `SetByCaller` Duration 6.0 / Magnitude 0.25 / Damage 50.0 re-read raw. |
| 06-115 | CONFIRMED | `initially_active` wiring; 0/143 overrides. |
| 06-118 | CONFIRMED | 2919 ward action refs recounted exact. |
| 06-119 | CONFIRMED | Overwrite (non-stacking) + 1.0s immunity read. |
| 06-124 | CONFIRMED | Runtime box `(X,Z,Y)/100`, centre `Z/2`; placed-record example verified. |
| 06-104 (split) | PARTIAL | Separation leg CONFIRMED (distinct families); idle-visual broken leg open (`_build()` no-op, `cone_deg` dead) — doc-correct. |
| 06-81 (cross-ref) | CONFIRMED | Correctly CORRECTED→06-93…06-102; `=1.0` rotate + multipliers verified; no independent clean claim. |
| 06-83 (cross-ref) | CONFIRMED | Correctly defers to 06-43; authored 2500cm row + turret tag verified. |

### UNVERIFIED_PORT_DECISION class (18 headers contain `UNVERIFIED`; all CONFIRMED-honest — emptiness/label spot-checked, native semantics explicitly NOT resolved)

`06-04` (0-semantics comment vs DT rows re-read), `06-20` (plain `UNVERIFIED`; grep `light_volumetric_fog_energy`=0), `06-29` (plain `PORT_DECISION`; 4-level enum + decay keys verified), `06-38` (melee-reuse admission + `ST_Subtree_Combat` states verified), `06-51` (`FTATHearingEventStimSettings` has no Loudness field), `06-54` (fail-open branches; 54/54 `PropogateThroughOpenPortals`), `06-55` (dual label; invented consts + 285 portals/7 sublevels read), `06-56` (listener/source heights vs ground range), `06-59` (false header claim read; 26 physmats exist), `06-60` (pure-step falloff; no attenuation field), `06-62` (hardcode 127; Counter {127:50, 30:2, 86:1, 62:1} exact), `06-85` (honestly UNVERIFIED as written, corrected by 06-109; residual fallback → 06-110 real), `06-92` (honestly UNVERIFIED; `ST_OffNavLink` exists), `06-96` (`amp=swivel×0.5`; `_swivelType/_swivelAxes` CDO-absent), `06-101` (origin `+UP×POV`; doc `TAT.hpp:6817` vs actual 6815, immaterial), `06-120` (slow-clear semantics; `RemoveWardGameplayEffectOnLeaveZone` absent), `06-121` (criteria fields absent; player-only profiles verified), `06-122` (`AllowInteract*` absent CDOs). Plus 06-71 gating leg (above, PARTIAL).

**06 fabricated citations: NONE.** Drift ≤2 lines in two places (06-53, 06-101), values exact.

## 4. Domain 07 — Interactables / Loot (Leaf 07, all returned)

### PASS set — 20/20 CONFIRMED (07-41/42/43 scoped: consumer shapes only, native tables UNVERIFIED as doc states)

`07-01` (door immediates `appendix_native_door.md:35-38` + `TAT.hpp:6212-6216` + consts) · `07-06` (pivot compose + identity fallback) · `07-10` (dual-group registration; nav-link fields never carried, as doc'd) · `07-23` (jam 5/10/20/40 generated + labelled inference) · `07-24` (cap 4 + `str(lvl-1)` vs generated key `'0'`) · `07-26` (primary slots ascending; Bookcase-Minor 4 / DisplayCaseD 2) · `07-30` (12-slot pool, minor1/major3, `DefaultGame.ini:652-654`, capacity 12) · `07-32` (first-come, no eviction) · `07-34` (locked case never DESTROYs) · `07-35` (NoKeyLock row + facing + PORT COPY labelled) · `07-37` (KF104 `BREAKDOWN.md:219` verbatim read + jpg present + `contract_rewards` generated values) · `07-39` (gross-ever-collected arithmetic; multiplier at payout only) · `07-41` (scoped) · `07-42` (scoped; wipe read incl. `stolen_keys=[]`) · `07-43` (scoped; three-deep once-only banking read) · `07-52` (goo split consts; CDO 200/150/30) · `07-62` (`IsInhibitable:false`; `Inhibitor` grep=0; `setup(pos,null,…)` read) · `07-80` (lantern CDO-exact consts read) · `07-81` (Chance/Probability/Random = 0/0/0 across AlarmBase + all 7 variants; deterministic) · `07-83` (mechanics CONFIRMED*; horn citation pointer wrong — §fabricated).

### UNVERIFIED set — 9/9 CONFIRMED-honest (basis re-run; no authored claim smuggled)

`07-04` (`_swingAxis` in `extracted/json/Maps/**`, 625 files counted, = 0) · `07-05` (`_secondaryPivot|_secondaryAngleOffset` in `game/src` = 0; DoubleBase SecondPivot yaw 180°) · `07-21` (add-only stolen keys; no erase/consume in `FTATLockConfig`) · `07-33` (`"cap_enforced": True` producer literal; `UseInventorySlotMaxCapacity` value absent) · `07-44` (`mission|map|elapsed_sec` fallback sighted; covered normally by serial+token run id) · `07-47` (`BeginOverlap|EndOverlap` in `BP_EscapePoint.json` = 0; summon fields decl-only) · `07-55` (AllCharacters row states no player exclusion; `TargetMatchesPuddleFilter` decl-only) · `07-58` (10.0 vs SetByCaller 5.0×2 conflict real) · `07-70` (`InitialSpeed`=0 in projectile + tool dumps; 18.0 m/s honestly labelled).

### PARTIAL clean legs — 7/7 CONFIRMED-legs, tickets stay PARTIAL

`07-20` (fail-closed core sighted; floor-drop `:326` open) · `07-22` (200cm cancel CONFIRMED; hearing leg re-sighted but **not closable** — authored 3m/5m/10m vs emitter literals 4.0/3.0/10.0, consumer path unsighted) · `07-36` (breakable curve row read; per-class enable/health grep=0, open) · `07-49` (240s/multi-use leg CONFIRMED; enablement/closesOnTimer open) · `07-50` (colours/light CDO leg CONFIRMED; dormancy vs KF102 open) · `07-61` (does-NOT-remove-puddle leg CONFIRMED; inhibitable coverage open) · `07-69` (500 cm/s gate leg CONFIRMED; settle-forever lifecycle open).

**07 census resolution:** headers win — `PASS 20 / FAIL 38 / PARTIAL 13 / PORT_DECISION 3 / UNVERIFIED 9 = 83`. Doc §Counts (`20/40/14/3/6`) is stale (compensating errors +2/−0/+1/0/−3); brief's "6 terminal" inherited it. §Coverage "4 terminal" = sub-leg axis (07-55, 07-61, 07-53-health-ceiling, 07-63-tick-count), orthogonal to header census.

**07 fabricated citations: NONE fabricated.** Two verdict-neutral mis-pointers: (a) 07-83 horn numbers (1.2772–1.7245 s / 5000 cm) live in `Play_Obj_Vehicle_Car_Horn_OneOff.json:100-103`, not at cited `AlarmBase:2128-2129,634-666` (timeline/flash lines; `AlarmBase:2066` "5000" is breakable health, unrelated) — values real, pointer wrong, CONFIRMED* stands; (b) 07-36 field named `_locked` does not exist; actual `_lockedSpawnerComponent` (+ `_lockConfig.MaxLockLevel:3`).

## 5. Domain 08 — Native C++ / Ghidra (Leaf 08, all returned; no new analysis)

Corpus facts (Leaf 08): `strings_all.txt` `wc -l` = **1,991,856** exact; `doorrefs.txt` = 69 lines; `native_batch08.txt` = 210 lines. SHA log present, hash `a774ee8f…a65164` matches claimed value (log-match only; exe **not** re-hashed, per brief). Hex-floats re-decoded (`struct '<f'`): `0xc2b40000=-90.0`, `0x42b40000=+90.0`, `0x43340000=180.0`, `0x3ecccccd=0.4f`, `0x40000000=2.0` (+ FOV set) — all exact.

| Ticket | Verdict | Evidence (actual counts/lines observed) |
|---|---|---|
| 08-01…08-08 | CONFIRMED* (×8) | Descriptors + strings lines reproduced exactly (1904574/75/76, 1904569, 1904578/79, 1904512, 1904580); appendix ctor block sighted. 08-01 via zero-register (no hex immediate claimed — honest). `*` = ctor-immediate leg rests on prior-pass radare2 appendix, **not re-disassembled** this pass. |
| 08-11 | CONFIRMED | `sed 1904031-1904039`: 7 states + enum name 1904039, no drift; batch08 DATA xref ✓. Fully independent grep. |
| 08-12 | CONFIRMED | Lines 1904164/1904170/1904203/1904210/1904230 exact. |
| 08-13 | CONFIRMED (REFUTED stands) | `Flicker`/`GetLightFlickerInterval`/`ToggleLight` = 0/0/0 full-corpus. Native attribution correctly refuted; BP-bytecode intervals out of scope as doc'd. |
| 08-14 | CONFIRMED (STILL_UNVERIFIED stands) | `bIsOn` @1889376 ✓; distinct `is_on` @1903956 ✓; DATA-only, no ctor value. |
| 08-18 | CONFIRMED (STILL_UNVERIFIED stands) | `BrokenMesh`/`DestroyedEvent`/`NS_SecurityTurret`/`Capsule_Body` = 0; `NavCollision` = 5 (e.g. @1850942). |
| 08-19 | CONFIRMED† | Every constant + address stated in reused `native_fov/appendix_section.md` (ctor/vtable/size/5.0/200/700/1.5/10.0/350-CDO/helpers/no-Net flags); raw ctor log independently matches. 350.0 CDO delta rests on appendix-cited dump (not re-read). |
| 08-20 | CONFIRMED (STILL_UNVERIFIED stands) | Names @1884523/1884539 ✓; ASCII `VelocityFOV`/`OSECameraModifier` = 0; DATA-only. Exec-stub addresses rest on appendix statement (log read lists descriptors, not stubs — **not independently located**). |
| 08-21 | CONFIRMED† | Slot-64 chain in appendix; ASCII `GetLifetimeReplicatedProps`/`DOREPLIFETIME` = 0 re-verified. |
| 08-22 | **PARTIAL** (STILL_UNVERIFIED verdict stands; citation imprecise) | `COND_None` @1804567 ✓, enum @1804591 ✓; table actually ends `COND_Max` ~1804588, not claimed `-82`. |
| 08-23 | CONFIRMED (STILL_UNVERIFIED stands) | Names @1906564/1906569 ✓; ASCII zeros; descriptor-only. |
| 08-24 | CONFIRMED† | Replicated set in appendix; name lines 1906439/1906445 ✓; batch08 VAs ✓. |
| 08-25 | **PARTIAL** (regraded from STILL_UNVERIFIED; Proof materially false — see below) | `grep -c StateTree` = 563 ✓, `_stateTreeAIComponent` @1900140 real ✓ — **but "single TAT-side hit / all engine names" is FALSE**: `grep -c TATStateTree` = **170** (e.g. `TATStateTreeConditionStateIsActiveInstanceData`, `…TaskSetIndividualKnowledgeData`, `…LockdownExtractSearchTargetData`; plus `_currentCombatTargetForStateTree` @1900138). **Lead independently re-grepped this turn: count 170 confirmed, named lines sighted.** Narrow tick/trace grep over `TATStateTree.*` = 0, so "no TAT tick/trace symbol via string route" survives, but existence of TAT StateTree conditions/tasks/structs is proven ⇒ ticket is PARTIAL (existence confirmed natively, runtime semantics not), not STILL_UNVERIFIED. Minor: `StateTreePropertyRef` actual @1893396 (doc: 1893394). |
| 08-27 | CONFIRMED (STILL_UNVERIFIED stands) | `AOSESyncedToggle` ASCII = 0; enum @1889358-61 ✓. |
| 08-29 | CONFIRMED (STILL_UNVERIFIED stands) | `CanBeTriggeredByActor` count 1 @1908970 ✓; name-only. |
| 08-30 | CONFIRMED | `FUNCTIONS … (total 0)`; `(funcs shown 0)`; `(symbols shown 18)`; batch08 header (42 targets, 57 `func=<none>`) all consistent. |

Godot-behaviour halves of 08 tickets were **not** re-verified by Leaf 08 (RE corpora only) — 08 verdicts grade the native half; cross-domain Godot legs are covered by domains 05/06/07 rows above where they overlap (e.g. 08-19 dead const ↔ 05-34).

**08 adjudicated census:** `CONFIRMED 14` (* / † dependencies as noted) · `PARTIAL 8` (7 headers + 08-25 regraded) · `REFUTED 1` (08-13) · `STILL_UNVERIFIED 7` (08-14, 08-18, 08-20, 08-22, 08-23, 08-27, 08-29). Doc §Counts (14/7/1/8) superseded on the 08-25 line only.

## 6. Fabricated-citation count (all domains, checked set)

**Materially false proof statements: 2.** (1) **08-25** "single TAT-side hit / all engine names" — false; 170 `TATStateTree*` hits exist (lead re-grep confirmed). Cited line itself is real; uniqueness claim fabricated-by-omission. (2) **05-14** census numbers "n=22: neither 15, Infinite-only 4, HasDuration+magnitude 1" — irreproducible under every re-scoped census + internally inconsistent (20≠22); **strike/re-scope** (carried correction, §2).

**Imprecise-but-verdict-neutral citations: 5.** 08-22 table end (~1804588 vs `-82`); 08-25 `StateTreePropertyRef` +2 lines (1893396 vs 1893394); 07-83 horn pointer (`Play_Obj_Vehicle_Car_Horn_OneOff.json:100-103`, not AlarmBase lines cited); 07-36 `_locked`→`_lockedSpawnerComponent`; 06-01 table abbreviation `EQS_Default`→`EQS_ReactionEvaluator_Default`.

**Fabricated values (invented numbers/paths with no referent): 0.** Every other checked path/line/property/KF resolves with the claimed value. Census-prose errors (07 §Counts; 06-71 filing; 05 §Counts split folds) are count/filing defects, not fabricated citations, and are corrected in §1.

## 7. Unresolved list (explicit; nothing below is claimed verified)

**Leaf-pending: NONE.** Leaf 05 returned after the initial lead self-complete; its rows are folded in §2 by addendum (lead/leaf agreement noted per ticket). The earlier `PARTIAL-LEAF-PENDING` declaration is superseded — every clean/unverified ticket in 05 now carries an exhaustive verdict from LEAD and/or LEAF05.

**Domain-unresolved (all leaves agree these stay open):**
- Runtime behaviour everywhere (no Godot/make run, by brief): all verdicts are static code-presence + dump/generated equality.
- 05: GA ubergraph/graph values behind 05-01/02/03/05-38 semantics; `GE_*_StatMods` duration policy (05-14, needs BP graph/native); slide native settings (05-18).
- 06: native semantics behind every `UNVERIFIED_PORT_DECISION` (MaxRegistrants=0, grace batching/scoring, in-range hearing decay, query-mask meanings, melee reach); `06-78 fully_parity_covered_trees` count (needs census execution); 06-99 variant sight rows individually; 06-92 nav per-line audit; 06-93/96 easing/swivel-half-angle bytecode.
- 07: decoded BP graphs absent (cue4 null-bytecode) behind 07-04/05/14/17/47/55/63 sub-legs; native CDO defaults for `NumEnabledSlots`, `UseInventorySlotMaxCapacity`, `_escapeClosesOnTimer/_summonDuration`, `PuddleMaxHealth`; 07-22 consumer hearing path; 07-36 per-class breakable enable/health; 07-49 per-marker enablement; KF102/KF045 visuals (files present, contents not judged).
- 08: ctor/slot immediates rest on prior-pass appendices (radare2 disassembly + native_fov logs), not re-run; 08-20 exec-stub bodies unlocated; 08-25 runtime semantics (string route exhausted); binary hash log-matched, not recomputed; Godot halves out of Leaf-08 scope.

## FINAL status

COMPLETE for all four domains exhaustive: every clean + unverified ticket in 05–08 graded CONFIRMED/REFUTED/PARTIAL with evidence (06/07/08 by leaves; 05 by lead self-complete + Leaf-05 folded addendum — no `PARTIAL-LEAF-PENDING` remains, §7). Net corrections to source docs: **07 §Counts → 20/38/13/3/9**; **06-71 → PARTIAL filing**; **08-25 STILL_UNVERIFIED → PARTIAL + Proof corrected (170 TATStateTree hits)**; **05-14 census struck/re-scoped**. Fabricated values: **0**; materially false proof statements: **2** (§6). Sole write: this file.
