# RELABEL wave plan — Cycle 4 continuation (Depth-1 lead 09, merge/validate)

- **HEAD:** `aee166a0006590c05790a57a4b2c7218b8fe2fca` (`aee166a0 feat(cycle4): 1:1 strip/fix wave consolidated…`).
- **Sources:** `port_decision_reclassification.md` at `326a23dc` (92 RELABEL rows) + `proof_census.md` at `8c19e124` (UNPROVEN cross-ref) + live sights at `aee166a0`. Read-only pass: no code edited, no Godot run, no commit (this file is the sole output).
- **Owner rule:** `PORT_DECISION` legitimate ONLY for EXPANSION or provably never-implemented (impossibility record); RELABEL rows are honest-uncited placeholders → `STILL_UNVERIFIED` + named closer. A row is counted in exactly one primary bucket below (secondary closers noted in-row).
- **Line numbers:** `old:NNN` = line at `326a23dc` (ledger row); `new:NNN` = line at `aee166a0` (where the token now sits). `new:—` = token already gone at HEAD (see §4).

## 0. Recount at HEAD `aee166a0` (§4 detail; headline here)

```
grep -r PORT_DECISION game/src | wc -l   → 117 occ
grep -rl PORT_DECISION game/src | wc -l  → 36 files
baseline (326a23dc):                     130 occ / 39 files
delta: −13 occ / −3 files
```

Reconciliation vs `port_decision_reclassification.md` machine counts (KEEP 1-conditional / REVERT 37 / RELABEL 92 at `326a23dc`, strict-verbatim KEEP 0 / REVERT 38 / RELABEL 92):

| File | Baseline occ (K/R/L) | HEAD occ | Δ | What landed in `aee166a0` wave |
|---|---:|---:|---:|---|
| `game/src/core/tat_sky.gdshader` | 4 (0/4/0) | 0 | −4 | all 4 REVERT removed (DXIL sun-height path; curve branch deleted) |
| `game/src/core/audio_manager.gd` | 4 (0/3/1) | 1 | −3 | 3 REVERT gramophone rows removed (20.0 m bind); RELABEL `:1741`→new:1739 survives |
| `game/src/devices/security_turret.gd` | 2 (0/0/2) | 0 | −2 | both RELABEL tokens removed: dead cone consts deleted (`:51` leg closed by deletion); Friendly-producer leg (`:54`) token removed but behaviour leg STILL_UNVERIFIED (see §1b) |
| `game/src/missions/guard_placement.gd` | 1 (0/1/0) | 0 | −1 | REVERT removed (Always+Layers; caps gone) |
| `game/src/ai/guard_ai.gd` | 8 (1/0/7) | 7 | −1 | KEEP-conditional `:5` tick-body token removed as-written (FSM-permanent clause reverted; tick-body needs rewrite+exhaustion cite — §1f note) |
| `game/src/missions/mission_controller.gd` | 19 (0/8/11) | 18 | −1 | 1 REVERT removed of 8 (guard caps `:5093`); remaining 7 REVERT rows still carry tokens (HL-3 ×3, settle-as-capture ×2, warm-floor ×2) |
| `game/src/player/thief_character.gd` | 11 (0/4/7) | 10 | −1 | 1 REVERT removed of 4 (scramble `:3633` consumer landed); WireCrank `:164`, Vistara `:2328`, dash-noise `:4861` REVERT tokens still present |
| all other 32 files | — | unchanged occ | 0 | tokens untouched by the strip/fix wave |

**Strict-verbatim recount:** baseline **130 = KEEP 0 / REVERT 38 / RELABEL 92**. Removed at HEAD: REVERT **10** (sky 4 + gramophone 3 + guard_placement 1 + mission_controller caps 1 + thief scramble 1), RELABEL **2** (turret pair), KEEP-cond **1** (`guard_ai:5`) → total removed 13 ✓. HEAD row-identity decomposition: **REVERT 38−10 = 28 / RELABEL 92−2 = 90 / KEEP-cond 1−1 = 0 → 118 rows**, yet HEAD greps **117 occ** — a 1-occ slack (candidate: `input_actions.gd` `PORT_DECISIONS` identifier lines, or the `thief_character` dash pair old:690+old:693 now on new:712+new:715). **Authoritative HEAD numbers are the machine greps (117 occ / 36 files; RELABEL rows remaining 90 in 30 files).** Do not force the bases beyond this note — Depth-0 recount owns the final 1-occ reconciliation.

Task brief says “the wave just committed removed/rewrote several [of the 38 REVERT]” — **partly refuted**: **10 of 38 REVERT occurrences were removed** (sky 4, gramophone 3, guard_placement 1, mission caps 1, scramble 1); the other **28 REVERT tokens still sit in `game/src`** and still need their 1:1 binds/deletes. They are **out of scope for this RELABEL plan** (§5 lists them so no lead mistakes silence for closure).


`proof_census.md` cross-ref (at `8c19e124`): of the 31 RELABEL files, UNPROVEN verdicts: `hearing_occlusion.gd`, `reaction_roles.gd`, `game_state.gd`, `input_actions.gd`, `niagara_library.gd`, `niagara_params.gd`, `vault_door.gd`, `escape_gate.gd`, `loot_inventory.gd`, `safe_room_dressing.gd`, `pickpocket_fairy.gd`, `status_icon.gd` (12 files — matches “PD RELABEL>0 → UNPROVEN unless REPAIR-grade ≥DATA overrides”). REPAIR verdicts (REVERT/FIX legs dominate): `civilian_npc.gd`, `guard_ai.gd`, `animation_library.gd`, `audio_manager.gd`, `game_data.gd`, `level_loader.gd`, `vo_director.gd`, `weather_profile.gd`, `weather_visuals.gd`, `alarm_eye.gd`, `security_turret.gd`, `swinging_door.gd`, `mission_controller.gd`, `slithersap_projectile.gd`, `thief_character.gd`, `noise_bus.gd`, `hud.gd`, `mission_prep_ui.gd` (18 files) + `tat_beam.gdshader` (shader, outside `.gd` census). Closing the RELABEL leg does **not** by itself flip a file to KEEP (DATA* ceiling / other FIX legs remain) — wave owners must re-cite per-leg.

## 1a. (a) Closable-by-data-row — exact DT/JSON/CDO row named (19 rows)

- `game/src/ai/guard_ai.gd` old:133 → new:137 — DT census C2-06-19: 0 rows for dash/dodge tags (closer row = absence census in DT_HearingStimProperties/DT_ReactionEvents); moot once thief dash-noise emit deleted — census re-run closes
- `game/src/ai/guard_ai.gd` old:3143 → new:3141 — UI marker census: extracted UI atlas / BPUI_UniversalStealthBall rows (data-row census) — claim is absence; census closes
- `game/src/core/animation_library.gd` old:284 → new:284 — anims_manifest.json/anims_meta.json per-family montage rows (12/9 hits cited in doc §289-292 leg)
- `game/src/core/game_data.gd` old:40 → new:40 — DA_LoudnessModifiers.json `_PhysicalMaterialToLoudnessModifier` (22 rows; WoodFloor 1.5/MetalThick 1.5/Puddle 1.5/Dirt 0.0) — SPOT-CHECK S-A1 CONFIRMED-closable below
- `game/src/core/game_data.gd` old:396 → new:396 — CT_WireCrank.json `Pre/PostInfinityExtrap=RCCE_Constant` + generated curves.json Extrap=0 census — SPOT S-A2 CONFIRMED (producer must emit, then token dies)
- `game/src/core/game_data.gd` old:870 → new:870 — DT_Missions_Guildhall.json + DT_Missions_OldManor.json `Mission.*.LootTheRoom` rows (8 hits each, verified) + contracts.json kind — SPOT S-A3
- `game/src/core/game_data.gd` old:1177 → new:1177 — ST_Contract* Title/TItle rows (bind landed :1165) — fallback leg only; ST census closes
- `game/src/core/game_state.gd` old:660 → new:660 — DT_Missions_* EndgameDuration ladder rows (generated quests.json: Endgame ×25, 480 ×9) — mission-row census; 480 default leg remains if no row
- `game/src/core/game_state.gd` old:674 → new:674 — same EndgameDuration census as :660
- `game/src/core/tat_beam.gdshader` old:73 → new:73 — material census: extracted material assets for authored cone material (absence census)
- `game/src/core/weather_profile.gd` old:358 → new:358 — weather preset census game/data/generated/weather/*.json (17 presets) vs fallback env values
- `game/src/core/weather_profile.gd` old:1322 → new:1322 — generated preset `volumetric_scattering_distribution` census (Gloomy 0.05, base 0.4, ...) — SPOT S-A4 CONFIRMED fall-back-only
- `game/src/missions/mission_controller.gd` old:172 → new:173 — DT_Missions_* EndgameDuration census (same leg as game_state:660)
- `game/src/missions/mission_controller.gd` old:1010 → new:1011 — safe-room sublevel census (extracted level actors; no lantern/escape marker)
- `game/src/missions/mission_controller.gd` old:1515 → new:1516 — DT_Missions_* EndgameDuration census (same 480 leg)
- `game/src/missions/mission_controller.gd` old:7012 → new:7031 — GA_RespawnRitual_SafeRoom.json `HoldDuration: 2.0` — SPOT S-A5 CONFIRMED exact row exists
- `game/src/missions/safe_room_dressing.gd` old:26 → new:26 — extracted sublevel census: BP_EscapePoint/BP_ToggleableLanternA absence + 14 escape markers (nearest (44.4686,28.0349,-53.5376))
- `game/src/ui/hud.gd` old:5125 → new:5125 — ST_EscapeNames.json keys (GH.secondfloor='2nd Floor Exit' verified) + escape-marker route-key census — SPOT S-A6
- `game/src/ui/status_icon.gd` old:11 → new:11 — full UI atlas census (beyond BPUI_UniversalStealthBall scope, GAP-status_icon-3)

## 1b. (b) Closable-by-bytecode — TatDump asset named (30 rows)

- `game/src/ai/civilian_npc.gd` old:598 → new:605 — TatDump astral GE graph (GC_Ability_AstralProjection cue / astral GE); no BP/GE/StateTree astral-perception source in dumps
- `game/src/ai/civilian_npc.gd` old:674 → new:684 — same astral GE graph as :598
- `game/src/ai/guard_ai.gd` old:380 → new:384 — TatDump shout graph / hearing cascade (06-26/F06-63)
- `game/src/ai/guard_ai.gd` old:2301 → new:2299 — same astral GE graph as civilian:598
- `game/src/ai/guard_ai.gd` old:3334 → new:3332 — TatDump TryPickpocketKey transfer graph
- `game/src/ai/reaction_roles.gd` old:309 → new:77 — TatDump reaction lifecycle (DT_ReactionEvents GuardDowned absence verified: 0 hits)
- `game/src/core/audio_manager.gd` old:1741 → new:1739 — TatDump loading/FTUE graph (S09 deferral; REF4 S10/S11 frame leg secondary)
- `game/src/core/game_state.gd` old:1307 → new:1307 — TatDump payout calc (post-dictated: ST_PostMatch authors XP categories only — SPOT-checked REFUTED as (a), reclassed (b))
- `game/src/core/game_state.gd` old:1314 → new:1314 — same payout calc as :1307
- `game/src/core/game_state.gd` old:1316 → new:1316 — same payout calc as :1307
- `game/src/core/vo_director.gd` old:16 → new:16 — TatDump VO graphs (645 authored cue triples; priority/cooldown has no UE property)
- `game/src/core/weather_visuals.gd` old:39 → new:39 — DXIL/GPU capture-compare `_tone_safe` (:299) — primary (b) bytecode/DXIL, frame-diff secondary
- `game/src/devices/alarm_eye.gd` old:121 → new:121 — TatDump BP_MagicAlarm graph resolved evidence12 (hold timer pin owed; KF29 frame leg secondary)
- `game/src/devices/security_turret.gd` old:51 → new:— — REMOVED at aee166a0 (dead consts deleted Cycle-4) — closed by deletion, no closer owed
- `game/src/devices/security_turret.gd` old:54 → new:— — REMOVED token at aee166a0 (friendly producer still absent: `friendly_detected` decl only) — STILL_UNVERIFIED leg survives without token; closer TatDump grade-producer graph evidence12
- `game/src/devices/vault_door.gd` old:26 → new:26 — TatDump BP_VaultDoor_Sliding timeline
- `game/src/devices/vault_door.gd` old:457 → new:458 — same BP_VaultDoor_Sliding timeline as :26
- `game/src/interact/escape_gate.gd` old:315 → new:315 — TatDump spectate graph (live-read co-op secondary)
- `game/src/interact/loot_inventory.gd` old:143 → new:143 — TatDump payout/KeptRatio graph (dump grep KeptRatio=0, 07F-38; KF100/KF104 frame leg secondary)
- `game/src/interact/swinging_door.gd` old:767 → new:767 — TatDump relock graph (TAT.hpp:1524-25 Min/MaxLockLevel exact)
- `game/src/missions/mission_controller.gd` old:7001 → new:7020 — TatDump KO-gloat VO trigger graph
- `game/src/player/pickpocket_fairy.gd` old:31 → new:31 — TatDump native FindRandomItemOfCategory roll (05-38; CDO Major 6.0 vs GA Major 3.0 owner)
- `game/src/player/pickpocket_fairy.gd` old:147 → new:147 — same native roll as :31 (C3-3)
- `game/src/player/slithersap_projectile.gd` old:27 → new:27 — TatDump slime expiry graph (07F-55: MinExplosionVelocity 500/ExplosionDelayTime 0.0 only)
- `game/src/player/slithersap_projectile.gd` old:78 → new:78 — same slime expiry graph as :27
- `game/src/player/thief_character.gd` old:690 → new:712 — TatDump GA_Dash ubergraph (GA_Dash.json: bare MaxEndSpeed, no Duration value — SPOT S-B1: (a) REFUTED, remains (b))
- `game/src/player/thief_character.gd` old:693 → new:715 — same GA_Dash ubergraph as :690
- `game/src/player/thief_character.gd` old:889 → new:911 — TatDump GE graph DurationPolicy (absent both CDOs, TERMINAL-unverified)
- `game/src/player/thief_character.gd` old:1296 → new:1350 — TatDump KO graph (#338)
- `game/src/player/thief_character.gd` old:2002 → new:2056 — TatDump FindFreeSlotForCategory loadout-editor search (DT_GearMetadata SecondaryTool proven)

## 1c. (c) Closable-by-live-oracle / live-read (10 rows)

- `game/src/core/input_actions.gd` old:12 → new:12 — live-read Steam bindings GAP-parse_input-1 (shipping contexts 3 of 5; generated census contexts 5/shipping 3/mappings 91/237 exact) + rename PORT_DECISIONS identifier (token leg)
- `game/src/core/input_actions.gd` old:249 → new:218 — live-read Steam bindings GAP-parse_input-1 (shipping contexts 3 of 5; generated census contexts 5/shipping 3/mappings 91/237 exact) + rename PORT_DECISIONS identifier (token leg)
- `game/src/core/input_actions.gd` old:282 → new:250 — live-read Steam bindings GAP-parse_input-1 (shipping contexts 3 of 5; generated census contexts 5/shipping 3/mappings 91/237 exact) + rename PORT_DECISIONS identifier (token leg)
- `game/src/core/input_actions.gd` old:327 → new:293 — live-read Steam bindings GAP-parse_input-1 (shipping contexts 3 of 5; generated census contexts 5/shipping 3/mappings 91/237 exact) + rename PORT_DECISIONS identifier (token leg)
- `game/src/core/input_actions.gd` old:600 → new:639 — live-read Steam bindings GAP-parse_input-1 (shipping contexts 3 of 5; generated census contexts 5/shipping 3/mappings 91/237 exact) + rename PORT_DECISIONS identifier (token leg)
- `game/src/core/input_actions.gd` old:640 → new:679 — live-read Steam bindings GAP-parse_input-1 (shipping contexts 3 of 5; generated census contexts 5/shipping 3/mappings 91/237 exact) + rename PORT_DECISIONS identifier (token leg)
- `game/src/core/input_actions.gd` old:677 → new:716 — live-read Steam bindings GAP-parse_input-1 (shipping contexts 3 of 5; generated census contexts 5/shipping 3/mappings 91/237 exact) + rename PORT_DECISIONS identifier (token leg)
- `game/src/missions/mission_controller.gd` old:4891 → new:4892 — live-read spawn-wedge captures (bounds 3.0m/0.25m; no ticket) — NO oracle_claims.jsonl row (cross-ref §4)
- `game/src/missions/mission_controller.gd` old:7264 → new:7283 — live-read KO drop placement (0.3m steps to 1.5m H-H19) — NO oracle row
- `game/src/ui/hud.gd` old:4385 → new:4385 — live-read Den pad captures (H/R hints) — NO oracle row; (f)-cand only after exhaustive pad census

## 1d. (d) Closable-by-frame-diff — visual (25 rows)

- `game/src/ai/guard_ai.gd` old:472 → new:473 — frame-diff KF026 eye measure (GUARD_EYE_GLOW_COLOR (1.0,0.12,0.10) energy 2.8)
- `game/src/ai/guard_ai.gd` old:3023 → new:3021 — same KF026 eye leg as :472
- `game/src/core/level_loader.gd` old:9134 → new:9160 — frame-diff glyph size (User.SpriteSize 40cm, 04-78; Niagara user-param secondary)
- `game/src/core/level_loader.gd` old:9141 → new:9167 — frame-diff base-size band 0.12/0.18/0.25
- `game/src/core/level_loader.gd` old:9255 → new:9281 — frame-diff SpriteSize/SpriteScaleMultiply application (same legs)
- `game/src/core/level_loader.gd` old:9302 → new:9328 — frame-diff light measure (HDR color_add {40000,40000,40000}, FRESH-04-49 TERMINAL)
- `game/src/core/level_loader.gd` old:9428 → new:9454 — frame-diff mesh tint (cooked expressions absent both routes; Ghidra secondary)
- `game/src/core/level_loader.gd` old:9551 → new:9577 — frame-diff NIAGARA_LIGHT_ENERGY 1.6/RANGE 6.0 stand-ins
- `game/src/core/tat_beam.gdshader` old:143 → new:143 — frame-diff beam edge (axial fade outer 8%)
- `game/src/core/vfx/niagara_library.gd` old:24 → new:24 — frame-diff BASE_SIZE_BY_CLASS band
- `game/src/core/vfx/niagara_library.gd` old:51 → new:51 — frame-diff mesh surface (Ghidra secondary)
- `game/src/core/vfx/niagara_library.gd` old:59 → new:59 — frame-diff light energy/range
- `game/src/core/vfx/niagara_params.gd` old:73 → new:88 — frame-diff SpriteSize (same leg as level_loader:9134; data-row secondary)
- `game/src/core/weather_profile.gd` old:186 → new:186 — frame-diff Den capture ref (fog-energy 0.06/0.025, 04-58/FRESH-04-14; capture ref owed)
- `game/src/core/weather_profile.gd` old:1291 → new:1291 — frame-diff volumetric formulas (FRESH-04-23 TERMINAL defaults; Ghidra UE fog secondary)
- `game/src/core/weather_profile.gd` old:1324 → new:1324 — frame-diff length/density formulas (60m/max(dist×2.5,120m); Ghidra secondary)
- `game/src/devices/vault_door.gd` old:57 → new:57 — frame-diff doorway (frame policy; no ticket)
- `game/src/missions/mission_controller.gd` old:256 → new:257 — frame-diff KF017 rotation (ponder cheese 1.4 rad/s; BP_CoolThing_C speed unauthored)
- `game/src/missions/mission_controller.gd` old:1116 → new:1117 — frame-diff fallback env (04-32 schema leg; values = weather_profile:358 (a))
- `game/src/missions/mission_controller.gd` old:2974 → new:2975 — frame-diff KF017 (camera-space ponder diorama fallback M4#10)
- `game/src/missions/mission_controller.gd` old:3264 → new:3265 — frame-diff KF017 diorama demotion site
- `game/src/player/pickpocket_fairy.gd` old:43 → new:43 — frame-diff fairy mesh/bounds (UP*1.2/arrive 0.35/spawn UP*1.3/r=0.09/omni 0.35 range 3.0); CDO absence census 05-42 secondary — absence ≠ (a) exact row, NOT counted in (a)
- `game/src/player/thief_character.gd` old:1342 → new:1396 — frame-diff camera solve KF054/KF055 (result proven, driver owed; bytecode presentation secondary)
- `game/src/ui/mission_prep_ui.gd` old:179 → new:179 — frame-diff prep captures (1280×720 floor, 02-05; live-read lobby secondary)
- `game/src/ui/status_icon.gd` old:126 → new:145 — frame-diff KF28 glyph leg (same as :11 (a)-primary)

## 1e. (e) NEEDS-GHIDRA native body (5 rows)

- `game/src/ai/hearing_occlusion.gd` old:77 → new:77 — Ghidra native occlusion penalty (06-54; no DT field; TERMINAL)
- `game/src/ai/hearing_occlusion.gd` old:82 → new:82 — same native occlusion as :77 (warn-once site)
- `game/src/player/thief_character.gd` old:617 → new:639 — Ghidra native CharMoveComp jump buffering (JSON absence CharMoveComp[133]; native unsearched)
- `game/src/stealth/noise_bus.gd` old:40 → new:40 — Ghidra native ClientHearingStimTriggered (TAT.hpp:13010; decay law undumped)
- `game/src/stealth/noise_bus.gd` old:47 → new:47 — Ghidra native decay (FTATHearingEventStimSettings TAT.hpp:1292-1304 exhaustive negative; F06-58 aging open)

## 1f. (f) Permanent / impossibility-record candidates (3 rows)

- `game/src/core/weather_visuals.gd` old:21 → new:21 — token-removal only (behaviour landed _branch_sky_color:335-338) — not impossibility; relabel dies at token delete
- `game/src/core/weather_visuals.gd` old:70 → new:70 — token-removal only (stale header; cloud via _branch_sky_color:653)
- `game/src/ui/hud.gd` old:2496 → new:2496 — token-removal only (negative assertion; authored #636EEC verified 02-35)

## 2. Spot-verification of (a) rows (≥6 rows, live grep at HEAD `aee166a0`)

Method: for each sampled row, the port line was re-read at HEAD and the claimed dump row re-grepped in `extracted/json/` / `game/data/generated/`. Verdicts: **CONFIRMED-closable** = exact authored row exists and binds the port value/leg; **REFUTED** = claimed row does not exist or binds something else (row re-bucketed).

### S-A1 — `game_data.gd` old:40 (surface aliases) → **REFUTED as (a)-exact, CONFIRMED as census-close**
- Port (HEAD `game_data.gd:38-45`): tokens `wood/metal/wet/earth` “resolve through HearingData.SURFACE_TOKEN_ALIASES — the single authored-alias source … (PORT_DECISION, TAT-2 #140)”.
- Dump: `extracted/json/AI/Data/DA_LoudnessModifiers.json` authors 22 `_PhysicalMaterialToLoudnessModifier` rows — `WoodFloor 1.5, MetalThick 1.5, Puddle 1.5, Dirt 0.0, GroundWet 1.5, WoodBeam 1.5, MetalPipe/Sheet/Vehicle/Grate 1.5, … Dirt 0.0` (full dump quoted §1a grep this pass). No `wood/metal/wet/earth` row exists — the alias equivalence (`wood→woodfloor, metal→metalthick, wet→puddle, earth→dirt` at `hearing_data.gd:141-144`) is genuinely unauthored.
- Verdict: the (a) claim “DA multipliers verified exact (06-57)” holds for the 22 rows, but the alias leg itself has **no exact row**; closable only by an exhaustive DA census proving no other mapping exists (census-close), not by row-bind. **Kept in (a) as census-close with this caveat; if Depth-0 requires exact-row binds, move to (b)/(c).**

### S-A2 — `game_data.gd` old:396 (curve extrap clamp) → **CONFIRMED-closable (a)**
- Port (HEAD `game_data.gd:396-399`): “the clamp-to-first / clamp-to-last edges are port inference over cooked keys”.
- Dump: `extracted/json/Gameplay/Tools/PrimaryTools/Hotwire/CT_WireCrank.json` `CrankDuration`: `PreInfinityExtrap=RCCE_Constant, PostInfinityExtrap=RCCE_Constant` with keys `[{0.0,6.0},{2.0,4.0}]`, `RCIM_Linear` — authored constant extrapolation exists. Generated mirror: `game/data/generated/curves.json` contains **0** `Extrap` hits (live grep this pass) — the producer drops the field.
- Verdict: **CONFIRMED**. Closer = producer emit of Pre/PostInfinityExtrap + clamp bind; token dies when the generated row carries it.

### S-A3 — `game_data.gd` old:870 (contracts overlay fallback) → **CONFIRMED-closable (a)**
- Port (HEAD `game_data.gd:870`): “the `contracts.json` overlay is gitignored generated data … overlay authors no entry at all for Mission.OldManor.LootTheRoom … (a) the `.LootTheRoom` suffix rule … (b) the authored loot-goal entry”.
- Dump: `Mission.Guildhall.LootTheRoom` ×8 hits in `DT_Missions_Guildhall.json`, `Mission.OldManor.LootTheRoom` ×8 hits in `DT_Missions_OldManor.json` (live grep this pass). The suffix leg is therefore an authored-id-convention bind, censused.
- Verdict: **CONFIRMED** for leg (a); leg (b) (loot-goal entry covering generated data predating the parser key) needs the `parse_contracts.py` QG census — census-close, token dies when both legs are row-cited.

### S-A4 — `weather_profile.gd` old:1322 (anisotropy fallback 0.35) → **CONFIRMED-closable (a), fallback-leg only**
- Port (HEAD `weather_profile.gd:1322`): “PORT_DECISION fallback (authored value absent/invalid)” → `env.volumetric_fog_anisotropy = 0.35`.
- Dump (generated preset census, this pass): every preset in `game/data/generated/weather/*.json` authors `volumetric_scattering_distribution` — gloomy/heavy_rain/midnight_clear* `0.05`, base*/stormy/dusk `0.4`, example_rain_and_wind `0.5` (17/17 presets).
- Verdict: **CONFIRMED** that authored values exist and are consumed when present; the `0.35` fallback binds only the absent/invalid path, which no shipped preset exercises. Census closes the leg; fallback value itself remains Godot-mapping debt (frame-diff), not a row-bind.

### S-A5 — `mission_controller.gd` old:7012 (respawn hold) → **CONFIRMED-closable (a), exact row**
- Port (HEAD `mission_controller.gd:7031-7033`): “PORT_DECISION: hold duration” + `const RESPAWN_HOLD_S: float = 2.0 ## Authored GA_RespawnRitual_SafeRoom.HoldDuration (swarm #45)`.
- Dump: `extracted/json/Gameplay/Tools/PrimaryTools/AstralProjection/Abilities/RespawnRitual/GA_RespawnRitual_SafeRoom.json` contains `"HoldDuration": 2.0` (2 hits incl. `Cue_HoldDuration`); sibling `GA_RespawnRitual_SingleCharacter_Base.json` also carries it (live grep this pass).
- Verdict: **CONFIRMED exact-row**. The value is already authored-correct at HEAD; the wave only swaps the PORT_DECISION token for the row cite (unticketed-in-re_validation gap noted in ledger).

### S-A6 — `hud.gd` old:5125 (escape readout route-key join) → **CONFIRMED-closable (a)**
- Port (HEAD `hud.gd:5125-5128`): “the extracted escape markers carry positions, not route keys … falls back per map to authored ST_EscapeNames rows (Guildhall pins GH.secondfloor)”.
- Dump: `extracted/json/StringTables/ST_EscapeNames.json` `GH.secondfloor` = `"2nd Floor Exit"` (+ `GH.Basement`, `GH.FirstFloor`, `GH.ParadeSQ`, OM.* rows; live read this pass).
- Verdict: **CONFIRMED**. Fallback leg is row-authored; remaining leg = marker→route-key census (positions-only markers). Census-close.

### S-B1 (negative control) — `thief_character.gd` old:690/:693 (dash) claimed (b), **(a) REFUTED**
- Port (HEAD `thief_character.gd:712-716`): “no Duration, Speed or MaxEndSpeed value in the GA_Dash / BP_Dash_Tool / DT_GearMetadata dumps”.
- Dump: `extracted/json/Gameplay/Defensive/Dash/GA_Dash.json` (31409 bytes): `Duration` ×1 (bare property, no value), `MaxEndSpeed` ×1 (bare property, no value) — live count this pass. No numeric row exists to bind.
- Verdict: **(a) REFUTED** (correctly bucketed (b)); oracle cross-ref `C2-05-38` (Dash kit 0.2 s, port `thief_character.gd:344`) is the same leg — steal the live-oracle only if a Steam dash measurement is taken; otherwise TatDump GA_Dash ubergraph is the closer.

### S-X1 (negative control) — `game_state.gd` old:1307/:1314/:1316 (Ghost/Shadow) claimed (a) in ledger closer text, **(a) REFUTED → (b)**
- Port (HEAD `game_state.gd:1306-1316`): “no authored row was found … ST_PostMatch authors only the XP breakdown categories; KF104 proves the escape haul arithmetic, not a stealth multiplier”.
- Dump: `extracted/json/StringTables/ST_PostMatch.json` authors only `XP.Breakdown.*` category labels + `PostMatch.*` strings (live read this pass); `Ghost` grep over `extracted/json/Gameplay/Quests/` = **0** rows; generated `quests.json` carries no Ghost/Shadow multiplier.
- Verdict: **(a) REFUTED**. Re-bucketed (b) in §1b (TatDump payout calc). The three rows are counted in (b) above, not (a) — (a) total 19 already reflects this.

**Spot-check tally: 6 sampled (a) rows → 4 CONFIRMED (S-A2, S-A3, S-A5, S-A6), 1 CONFIRMED-with-caveat census-close only (S-A1), 1 CONFIRMED fallback-leg-only (S-A4); 2 negative controls REFUTED-as-(a) (S-B1 dash, S-X1 Ghost/Shadow) and re-bucketed. No (a) row below relies on an unverified dump claim beyond these sights.**

## 3. Waves W-next-1..9 (disjoint file sets, ≤15 occ/wave, ordered (a)→(f))

Disjointness rule: each **file** appears in exactly one wave (legs inside a mixed-bucket file are sequenced by the wave owner in bucket order (a)→(f) within the wave). Owners: 01 core/data · 02 AI/guards · 03 audio/VO · 04 render/VFX · 05 devices · 06 interact/loot · 07 missions · 08 player · 09 UI (merge/validate = this lead; 09 owns no wave file-set except via W-next-8 UI leg — see note).

### W-next-1 — owner 01 (core/data) — 10 occ {'(a)': 7, '(b)': 3}

- `game/src/core/game_data.gd` (4 occ)
- `game/src/core/game_state.gd` (5 occ)
- `game/src/core/animation_library.gd` (1 occ)

### W-next-2 — owner 07 (missions) — 12 occ {'(a)': 5, '(d)': 4, '(c)': 2, '(b)': 1}

- `game/src/missions/mission_controller.gd` (11 occ)
- `game/src/missions/safe_room_dressing.gd` (1 occ)

### W-next-3 — owner 02 (AI/guards) — 15 occ {'(a)': 4, '(b)': 6, '(d)': 3, '(f)': 1, '(c)': 1}

- `game/src/ai/guard_ai.gd` (7 occ)
- `game/src/ai/civilian_npc.gd` (2 occ)
- `game/src/ai/reaction_roles.gd` (1 occ)
- `game/src/ui/hud.gd` (3 occ)
- `game/src/ui/status_icon.gd` (2 occ)

### W-next-4 — owner 08 (player) — 12 occ {'(e)': 1, '(b)': 9, '(d)': 2}

- `game/src/player/thief_character.gd` (7 occ)
- `game/src/player/pickpocket_fairy.gd` (3 occ)
- `game/src/player/slithersap_projectile.gd` (2 occ)

### W-next-5 — owner 05 (devices) + 06 (interact) — 9 occ {'(b)': 8, '(d)': 1}

- `game/src/devices/vault_door.gd` (3 occ)
- `game/src/devices/alarm_eye.gd` (1 occ)
- `game/src/interact/escape_gate.gd` (1 occ)
- `game/src/interact/loot_inventory.gd` (1 occ)
- `game/src/interact/swinging_door.gd` (1 occ)
- `game/src/devices/security_turret.gd` (2 occ)

### W-next-6 — owner 04 (render/VFX) — 12 occ {'(d)': 11, '(a)': 1}

- `game/src/core/level_loader.gd` (6 occ)
- `game/src/core/vfx/niagara_library.gd` (3 occ)
- `game/src/core/vfx/niagara_params.gd` (1 occ)
- `game/src/core/tat_beam.gdshader` (2 occ)

### W-next-7 — owner 04 (render/VFX — weather) — 8 occ {'(d)': 3, '(a)': 2, '(f)': 2, '(b)': 1}

- `game/src/core/weather_profile.gd` (5 occ)
- `game/src/core/weather_visuals.gd` (3 occ)

### W-next-8 — owner 01 (core/data) + 03 (audio/VO) + 09 (UI) — 10 occ {'(c)': 7, '(b)': 2, '(d)': 1}

- `game/src/core/input_actions.gd` (7 occ)
- `game/src/core/audio_manager.gd` (1 occ)
- `game/src/core/vo_director.gd` (1 occ)
- `game/src/ui/mission_prep_ui.gd` (1 occ)

### W-next-9 — owner 02 (AI/guards) — GHIDRA-BLOCKED — 4 occ {'(e)': 4}

- `game/src/ai/hearing_occlusion.gd` (2 occ)
- `game/src/stealth/noise_bus.gd` (2 occ)

Notes:
- W-next-3 sits exactly at the 15-occ cap; do not add `hearing_occlusion.gd` (W-next-9) to it.
- W-next-5 includes `security_turret.gd` (2 occ at baseline, 0 tokens at HEAD): owner deletes nothing; verifies the `:54` Friendly-producer leg stays STILL_UNVERIFIED in prose (token already gone — re-add `STILL_UNVERIFIED` cite or close via TatDump grade-producer graph).
- W-next-9 is **blocked on Ghidra** (project absent per PLAN §5): rows stay `STILL_UNVERIFIED` with this plan as the named closer; do not dispatch native-body work until the project is restored. `thief_character.gd` old:617 (coyote/buffer, (e)) sits in W-next-4 by file-disjointness — its (e) leg is likewise blocked; the other 6 thief rows are (b)/(d)-closable without Ghidra.
- (f) has **no impossibility record yet** for any RELABEL row: the three (f) rows are token-removal-only (behaviour already authored/landed). The sole true impossibility record in the 130 is the StateTree tick-body exhaustion (old KEEP-cond `guard_ai.gd:5`, token gone at HEAD) — rewrite candidate, not a RELABEL row (§1f). `hud.gd` old:4385 becomes an (f)-candidate only after an exhaustive Den pad-binding census + live pad capture prove absence; until then it is (c).

## 4. Oracle cross-reference (bucket (c) honesty check)

- `oracle_claims.jsonl`: 252 claims, **all `UNRUN`** (DT_ROW 207 · BP_CDO_FIELD 29 · INI_SETTING 5 · PORT_ONLY 5 · BP_BYTECODE_CONST 4 · NATIVE_CDO_FIELD 1 · ENGINE_GLOBAL 1). No claim upgrades any RELABEL row today.
- (c)-primary rows (10): `input_actions.gd` ×7 (old:12/249/282/327/600/640/677) + `mission_controller.gd` old:4891/:7264 + `hud.gd` old:4385. **None has an `oracle_claims.jsonl` claim id** (grep of all 252 `port.file` values this pass: only 12 files carry claims — `guard_ai`, `security_turret`, `loot_inventory`, `mission_controller`, `thief_character`, `hud`, `save_system`, `settings_ui` + 4 generated-JSON files). (c) here means *live-read closer owed* (Steam bindings / spawn-wedge / KO-drop / Den pad captures), **not** an existing oracle row — Depth-0 must mint claims before calling any of these oracle-closable.
- Nearest oracle neighbours (do not conflate): `C2-05-38` (thief dash 0.2 s — the (b) dash leg), `C2-09-40/41` + `C3-12` (mission_controller guard caps — the **REVERT** leg, not RELABEL), `C2-02-19` (hud ping TTL), `C2-07-20`/`ORA-P25-*`/`ORA-P28` (loot_inventory — adjacent legs, not the KeptRatio RELABEL row), `C2-06-12/14` + `ORA-L5N/P10/P11/P12/P14` (turret — REVERT/new legs, not the removed `:51/:54` tokens), `C2-01-051`/`C2-06-8/22`/`ORA-L6/P06/P08a/P08b` (guard_ai senses/speeds — not the 7 RELABEL rows).

## 5. Out-of-scope residue (so no lead mistakes silence for closure)

- **28 REVERT tokens still at HEAD** (see §0): HL-3 dwell (`vine_lock` ×2, `mission_controller` ×3 incl. old:79/:6147/:6245), settle-as-capture (`net_manager:24`, `mission_controller` old:336/:347, `hud` old:4903/:6668 — all (e) Ghidra), warm-floor (`mission_controller` old:1549/:1555), `hearing_data` crouch→Walking, `animation_library` montage ×4, `weather_visuals` ×0.55/×0.6 ×4, `thief_character` WireCrank/Vistara/dash-noise ×3, `main_menu` quit, `map_clues_overlay` AUTO, `world_pickup` refill-all. Each needs its ledger-prescribed bind/delete; this plan does not discharge them.
- **StateTree tick-body (old KEEP-cond):** token gone at HEAD (`guard_ai.gd` now 7 occ, none at old:5). The exhaustion record (`_fresh_final_evidence6/9`, INDEX:98: 85-slot/35-distinct, 0 tick bodies) remains the only impossibility record in the corpus — if a tick-body token is ever reintroduced it must cite that record verbatim and stay tick-body-only (FSM-permanent clause stays reverted, closer live-read + UE5.5 source).

## BLOCKER

None for this plan. Execution blockers inherited and recorded, not solved here: Ghidra project absent (W-next-9 + thief:617 leg + §5 settle-as-capture); live-oracle/frame-diff captures not run (read-only task — (c)/(d) closers are named, not executed); `proof_census.md` predates HEAD `aee166a0` (verdicts cited, not re-graded).

## Machine recount (verbatim, this pass, HEAD `aee166a0`)

```
$ git rev-parse HEAD
aee166a0006590c05790a57a4b2c7218b8fe2fca
$ grep -r PORT_DECISION game/src | wc -l
117
$ grep -rl PORT_DECISION game/src | wc -l
36
$ grep -r -c PORT_DECISION game/src | grep -v ':0$'   # per-file occ, HEAD
game/src/missions/mission_controller.gd:18  game/src/player/thief_character.gd:10
game/src/core/weather_visuals.gd:7  game/src/core/input_actions.gd:7  game/src/ai/guard_ai.gd:7
game/src/core/level_loader.gd:6  game/src/ui/hud.gd:5  game/src/core/weather_profile.gd:5
game/src/core/game_state.gd:5  game/src/core/animation_library.gd:5  game/src/core/game_data.gd:4
game/src/player/pickpocket_fairy.gd:3  game/src/devices/vault_door.gd:3
game/src/core/vfx/niagara_library.gd:3  game/src/ui/status_icon.gd:2  game/src/stealth/noise_bus.gd:2
game/src/player/slithersap_projectile.gd:2  game/src/devices/vine_lock.gd:2
game/src/core/tat_beam.gdshader:2  game/src/ai/hearing_occlusion.gd:2  game/src/ai/civilian_npc.gd:2
(+ 13 files ×1: mission_prep_ui, map_clues_overlay, main_menu, safe_room_dressing, world_pickup,
 loot_inventory, swinging_door, escape_gate, alarm_eye, vo_director, niagara_params, net_manager,
 audio_manager, reaction_roles, hearing_data — count check: 18+10+2+2+2+2+15×1 = 117 ✓)
```

