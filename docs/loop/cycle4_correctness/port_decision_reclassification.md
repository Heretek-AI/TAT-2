# PORT_DECISION reclassification — Cycle 4 Phase A (read-only audit)

- **HEAD:** `326a23dc` (`326a23dc fix(cycle3): Wave 2 — HUD jam single-owner routing…`).
  Tree otherwise dirty only with untracked `docs/loop/cycle4_correctness/` +
  `tools/re/offline_dump/dump2/` (pre-existing; not touched by this pass).
- **Scope:** `PORT_DECISION` substring occurrences in `game/src` only
  (`.gd` + `.gdshader`). `PORT_APPROX` / `PARITY_APPROX` / bare `EXPANSION`
  tokens are out of scope except where cited as evidence.
- **Recount (this pass, verbatim commands):**
  `grep -r PORT_DECISION game/src | wc -l` → **130**;
  `grep -rl PORT_DECISION game/src | wc -l` → **39 files**.
  Matches PLAN.md §2 (130 / 39; heaviest mission_controller 19,
  thief_character 11, guard_ai 8 — all reproduced exactly).
- **No code edited, no Godot run, no commit.** `AGENTS.md` rule-6 sentence
  deliberately **not** landed here (Depth-0 lands it in the fix wave).
  Runtime/visual claims below are therefore *not verified* by execution;
  every verdict rests on HEAD `file:line` sights + extracted/generated data
  rows quoted in-line.

## Owner rule applied (memory `m_c6fafc34583d`, PLAN.md §2)

> `PORT_DECISION` legitimate **only** for EXPANSION content or provably
> never-implemented shipped features (needs impossibility record).
> Everything else is 1:1 RE; unproven shipped behaviour =
> STILL_UNVERIFIED + named closer, never relabelled `PORT_DECISION`.

Operational buckets used for every occurrence (one verdict each):

| Verdict | Meaning | Fix-wave action |
|---|---|---|
| **KEEP** | EXPANSION-proven (registered in `parity_governance.gd` / `game/data/expansion/*`, no shipped counterpart) **or** never-implemented-proven with an impossibility record on file (exhaustive dump search + absent proof). Token may survive. | Keep marker (rewrite if noted). |
| **REVERT-TO-RE** | Authored shipped value/mechanism **exists** at HEAD and the port diverges/substitutes, **or** RE proves the leg wrong/invented with a prescribed bind/delete/fail-closed. | Open 1:1 RE gap; bind authored value or delete leg. Closer named per row. |
| **RELABEL** | Honest placeholder: no authored replacement yet known; value/mechanism still unknown. | Rename marker to `STILL_UNVERIFIED` (+ closer). Behaviour may stay provisionally; legitimacy does not. |

## Machine counts (reconciled)

```
TOTAL        130 occ / 39 files
KEEP           1   (conditional — see guard_ai.gd:5 note; verbatim-strict base: KEEP 0 / REVERT 38)
REVERT-TO-RE  37
RELABEL       92
1 + 37 + 92 = 130  ✓
```

Proof `KEEP = 1` is conditional, not verbatim: the sole survivable residue
is the StateTree **tick-body** impossibility sentence (`guard_ai.gd:5`),
and only if rewritten tick-body-only (see §StateTree below). The
as-written “hand FSM permanent brain” clause in the same block reverts.
If Depth-0 counts tokens strictly as-written: **KEEP 0 / REVERT 38 /
RELABEL 92** (sum still 130). No occurrence in `game/src` at HEAD
self-certifies as registered EXPANSION content: the expansion registry
(`prep_skyline`, `personal_spider`, `briefing_overrides`,
`coop_provenance`, `candle_flame`, `ability` binding —
`parity_governance.gd:39-84`, all `tat2_expansion` rules in
`content_overrides.json`: 11 `parity_restoration` / 0 `tat2_expansion`
rules by live count) governs `EXPANSION`-token lines, none of which carry
a `PORT_DECISION` claim in the 130.

Per-file subtotals (occ = KEEP/REVERT/RELABEL):

| File | occ | K/R/L |
|---|---|---|
| `game/src/ai/civilian_npc.gd` | 2 | 0/0/2 |
| `game/src/ai/guard_ai.gd` | 8 | 1/0/7 |
| `game/src/ai/hearing_data.gd` | 1 | 0/1/0 |
| `game/src/ai/hearing_occlusion.gd` | 2 | 0/0/2 |
| `game/src/ai/reaction_roles.gd` | 1 | 0/0/1 |
| `game/src/core/animation_library.gd` | 5 | 0/4/1 |
| `game/src/core/audio_manager.gd` | 4 | 0/3/1 |
| `game/src/core/game_data.gd` | 4 | 0/0/4 |
| `game/src/core/game_state.gd` | 5 | 0/0/5 |
| `game/src/core/input_actions.gd` | 7 | 0/0/7 |
| `game/src/core/level_loader.gd` | 6 | 0/0/6 |
| `game/src/core/net_manager.gd` | 1 | 0/1/0 |
| `game/src/core/tat_beam.gdshader` | 2 | 0/0/2 |
| `game/src/core/tat_sky.gdshader` | 4 | 0/4/0 |
| `game/src/core/vfx/niagara_library.gd` | 3 | 0/0/3 |
| `game/src/core/vfx/niagara_params.gd` | 1 | 0/0/1 |
| `game/src/core/vo_director.gd` | 1 | 0/0/1 |
| `game/src/core/weather_profile.gd` | 5 | 0/0/5 |
| `game/src/core/weather_visuals.gd` | 7 | 0/4/3 |
| `game/src/devices/alarm_eye.gd` | 1 | 0/0/1 |
| `game/src/devices/security_turret.gd` | 2 | 0/0/2 |
| `game/src/devices/vault_door.gd` | 3 | 0/0/3 |
| `game/src/devices/vine_lock.gd` | 2 | 0/2/0 |
| `game/src/interact/escape_gate.gd` | 1 | 0/0/1 |
| `game/src/interact/loot_inventory.gd` | 1 | 0/0/1 |
| `game/src/interact/swinging_door.gd` | 1 | 0/0/1 |
| `game/src/interact/world_pickup.gd` | 1 | 0/1/0 |
| `game/src/missions/guard_placement.gd` | 1 | 0/1/0 |
| `game/src/missions/mission_controller.gd` | 19 | 0/8/11 |
| `game/src/missions/safe_room_dressing.gd` | 1 | 0/0/1 |
| `game/src/player/pickpocket_fairy.gd` | 3 | 0/0/3 |
| `game/src/player/slithersap_projectile.gd` | 2 | 0/0/2 |
| `game/src/player/thief_character.gd` | 11 | 0/4/7 |
| `game/src/stealth/noise_bus.gd` | 2 | 0/0/2 |
| `game/src/ui/hud.gd` | 5 | 0/2/3 |
| `game/src/ui/main_menu.gd` | 1 | 0/1/0 |
| `game/src/ui/map_clues_overlay.gd` | 1 | 0/1/0 |
| `game/src/ui/mission_prep_ui.gd` | 1 | 0/0/1 |
| `game/src/ui/status_icon.gd` | 2 | 0/0/2 |
| **Total** | **130** | **1/37/92** |

## Known mis-filed five — verified at HEAD (authored values quoted)

### 1. Gramophone 10.0 m — REVERT (authored 20.0 m row exists)

Port: `GRAMOPHONE_AISTIM_LOUDNESS_M = 10.0` (`audio_manager.gd:439`),
justified in-code by “DT Phonograph row magnitude is 0.0/0” (`:438`) and
“maps to no authored hearing row yet” (`:434-435`). Both premises are
stale at HEAD: `hearing_data.gd:103` now maps `"gramophone"` →
`AI.Stim.Hearing.Device.Phonograph`, and the authored row is not a
magnitude field at all — range lives on the stim row:

- `extracted/json/AI/Data/DT_HearingStimProperties.json` `Phonograph`:
  `MaxRange 2000.0` (cm), `InnerInvestigationRange 50.0`,
  `OuterInvestigationRange 100.0`, Severity `Light`,
  `PropogateThroughOpenPortals`, HeardBy all true, QueryBitmask 86.
- Generated mirror `game/data/generated/gameplay/hearing.json`
  `stimuli[32]`: `"row": "Phonograph"`, `"max_range_cm": 2000.0`,
  `"metric": {"max_range_m": 20.0, "inner_investigation_range_m": 0.5,
  "outer_investigation_range_m": 1.0}`.
- `DT_ReactionEvents.json` `Phonograph` (the row the comment cites):
  no magnitude field exists; roles Investigator/Standby, grace 0.0 —
  the “0.0/0” is a *role/cap* shape, not a metres value.

Closer: **data-row** (bind the 20.0 m stim row through the authored-tag
path; delete the 10.0 m legacy magnitude). Occurrences: `:433, :438, :1146`.

### 2. Guard caps 4/6/8 — REVERT (class error vs authored gating)

Port: `GUARD_LIMIT_NOVICE/THIEF/MASTER_THIEF = 4/6/8`
(`mission_controller.gd:5093ff`, comment admits “no authored concurrency
cap … port tuning”) + one-per-layer pick (`guard_placement.gd:18-21`).
Verified authored mechanism (live census this pass):

- `DA_Guildhall_SpawnData.json`: **90** `SpawnGroups`
  (`FTATSpawnGroup{SpawnGroupTag, SpawnCount{FInt32Interval}, Modifiers}`,
  `TAT.hpp:2754-2760`); nonzero examples `Throwables 75–100`,
  `HealthPickup 4–5`, `EscapeRoutes 1–1`, `Guildhall.FirstFloor.Library 2–3`.
  `DA_OldManor_SpawnData`: **83** groups, `DA_FTUE_SpawnData`: **5** groups.
- But guards carry **no group**: all **116** Guildhall
  `BP_MissionSpawner_Character` VariationSpawners are
  `SpawnType=Always`, `SpawnGroup=None`, `AlwaysSpawn`×116 (census in
  `cycle3_guards_sky.md` C3-12 / GAP-guard_placement-3, re-sighted via
  `Guildhall_Gameplay.json`); difficulty/scene gating rides `Layers`
  (`SV_*` / `require_variant`). No guard-tagged SpawnGroup exists
  (sole “Guard” substring hit is the item group
  `Guildhall.SlithersapValves.GH_SlithersapValves_CeremonialGuardpost 1–1`).

So SpawnGroups govern item groups, spawners always-spawn per eligible
marker, and the 4/6/8 concurrency cap + per-layer pick contradict that
proven mechanism. Cap *value* has no authored field; closer is
**live-read** (Contract-02 concurrent-guard count) after replacing pick
with Always+Layers gating (**data-row** `require_variant`, already
emitted by `parse_tables.py`). Occurrences: `guard_placement.gd:21`,
`mission_controller.gd:5093`. (Adjacent untokened leg, GAP-guard_placement-2:
the 10–120 m annulus + 2 m grounding skip likewise have no spawner field
— `TAT.hpp:12715-12749` — noted for the fix wave, not counted here.)

### 3. Sky-curve view-up remap — REVERT (sun-height evaluation proven)

Port curve branch (`tat_sky.gdshader:257-260`):
`gt = clamp((up + 1.0) * 0.5, 0.0, 1.0)`;
`ct = mix(-0.788811, 0.813163, gt)`; `col = mix(z_scaled, curve_rgb, w)`.
Own header (`:245-256`) admits “no UE counterpart … remains an RE ticket”.
Authored truth (DXIL evidence11, single funnel PS 3297/3299/3300):
BP `RefreshMaterial` stmt30 evaluates sun/moon height →
stmts 31/34/37 write **absolute** Horizon/Zenith/Cloud colours; no
curve-vs-flat graph branch; the `-0.788811..0.813163` numbers are authored
`C_Sky_Gradient` key *times*, the view-up→time remap is invented.
Flat branch is **landed** (DXIL funnel `tat_sky.gdshader:235-243`,
`HorizonFalloff` Base 3.0 / Gloomy 0.848437) — the token at `:49` survives
only as part of this same curve leg. Closer: **bytecode**
(RefreshMaterial/UpdateSunDirection sun-height bind) + **Ghidra**
native-caller liveness (C3-8: BP bytecode alone cannot decide whether a
native caller drives the curve path). Occurrences: `:49, :227, :245, :258`.

### 4. Scramble substitute — REVERT (full authored system proven)

Port: “the scramble system is NOT implemented … this wall-climb tick
substitutes for the whole system” (`thief_character.gd:3633-3636`).
Authored system verified live in
`extracted/json/Character/Player/BP_Player_Base.json` CharMoveComp:
`TryToAutoMantleDuringScramble = true`, `_scrambleEnabled = true`,
`_scrambleSettings {ScrambleSpeed 100.0, ScrambleSpeedBaseRatio 1.0,
StartBoostHeight 50.0, duration 0.25, MaxAngleFacing 40.0,
JumpEnabled false}`, overrides `SurfaceType12 {ScrambleSpeed 250.0,
MinStartSpeed -800.0, MinStopSpeed 100.0, MinCeilingClearance 225.0,
duration 120.0, ExpirationDelay 0.05, …}`, `SurfaceType13 {ScrambleSpeed
125.0, …}` (lines 10608-10670). Closer: **data-row** (implement scramble
consumer from these values; 05-17 MISSING_IN_PORT). Occurrence: `:3633`.

### 5. StateTree shadow-only (#442) — KEEP only narrowed to tick-body

As written (`guard_ai.gd:5-12`): “hand FSM is the permanent guard brain;
authored 21-tree StateTree (459 states) runs shadow-only … Issue #442” —
the shipped StateTree **does tick live** (runtime tracing: running guards
cycle state changes continuously; semantics-leg RESOLVED by capture,
`_fresh_runtime_tracing3.md` F08-18/25), so “permanent FSM” as a
legitimacy claim is **reverted** (closer: **live-read** + UE5.5 StateTree
source). What *is* impossibility-proven is narrower: no static tick/trace
**body** exists to decompile — 85-slot / 35-distinct exhaustion, 0 tick
bodies (`_fresh_final_evidence6.md` Task 2, evidence9; INDEX:98 “tick is
runtime `UBrainComponent` dispatch; no static body exists in the shipped
binary”). That slot-exhaustion record **is** an impossibility record.

Verdict for the single token at `guard_ai.gd:5`: **KEEP (conditional)** —
survives only rewritten to the tick-body sentence (“no static tick body;
0/85 slots; semantics verified live only”) citing that record, with the
FSM-permanent clause split out as REVERT-to-RE (#442 event-bus gap:
16/17 trees cannot emit as written at HEAD `events.gd` census — 6 live
emitters registered — so the fix wave must re-measure, not restate).
Counted KEEP=1 above; verbatim-strict base KEEP 0 / REVERT 38.

## Per-occurrence ledger (130 sights)

Format: `file:line — claimed decision → VERDICT (evidence / closer)`.
Tickets short-hand as in-repo (`NN-NN` = `docs/re_validation/*`).

### game/src/ai/civilian_npc.gd (2) — RELABEL 2
- `:598` — astral-projected thieves invisible to civilian sight →
  **RELABEL** (no BP/GE/StateTree astral-perception source in dumps; gate
  inert, `astral_active` never set; closer **bytecode** astral GE graph /
  **live-read**).
- `:674` — astral silence to civilians → **RELABEL** (same dump finding;
  authored hearing stack otherwise consumed; closer **bytecode/live-read**).

### game/src/ai/guard_ai.gd (8) — KEEP 1 / RELABEL 7
- `:5` — hand FSM permanent brain, StateTree shadow-only (#442) →
  **KEEP (conditional, tick-body only)** — 85-slot exhaustion record
  (`_fresh_final_evidence6/9`, INDEX:98); FSM-permanent clause REVERTs
  (closer **live-read** tick semantics; see §5 above).
- `:133` — dash/dodge fail-closed, invented tags, no DT row → **RELABEL**
  (0 DT rows C2-06-19 census; closer **data-row** — moot if thief `:4801`
  emit deleted).
- `:380` — shout re-emission breaker shape (radii unchanged) →
  **RELABEL** (no DT/hearing row authors breaker, 06-26/F06-63; closer
  **bytecode** shout graph / **live-read** cascade).
- `:472` — eye glow additive mesh pair beside MI_Eye_Base_Brown slot →
  **RELABEL** (`GUARD_EYE_GLOW_COLOR (1.0,0.12,0.10)`, energy 2.8, no RE
  ticket; closer **frame-diff** KF026 eye measure).
- `:2301` — astral invisibility to guards → **RELABEL** (same astral leg
  as civilian `:598`; inert gate; closer **bytecode/live-read**).
- `:3023` — crimson eye-glow spheres, authored slot never mutated →
  **RELABEL** (same leg as `:472`; closer **frame-diff**).
- `:3143` — three-bar alert fan quads beside Label3D glyphs →
  **RELABEL** (“no authored marker mesh in dump”, no RE ticket; closer
  **frame-diff** + **data-row** UI marker census).
- `:3334` — held key pocket = duplicate refusal (port keys value 150) →
  **RELABEL** (no RE ticket on duplicate-key rule; closer **bytecode**
  TryPickpocketKey transfer graph).

### game/src/ai/hearing_data.gd (1) — REVERT 1
- `:108` — crouch footsteps → Walking stim row → **REVERT-TO-RE**
  (authored 54-row census: `Footstep.Walking 400 cm`,
  `Footstep.Running 2000 cm`, no Crouch row — 05-59 MISMATCH_CONFIRMED;
  equivalence invented over shipped rows; closer **bytecode** native
  gait→stim resolution / **live-read** crouched audibility).

### game/src/ai/hearing_occlusion.gd (2) — RELABEL 2
- `:77` — fail-open `clear=true` when segment test cannot run →
  **RELABEL** (portal direction verified, all 54 rows
  `PropogateThroughOpenPortals` 06-54; penalty TERMINAL, no DT field;
  closer **Ghidra** native occlusion).
- `:82` — warn-once fail-open message site → **RELABEL** (same leg;
  closer **Ghidra**).

### game/src/ai/reaction_roles.gd (1) — RELABEL 1
- `:309` — downed-body events retained in prune until release →
  **RELABEL** (DT GuardDowned severity only; DT_ReactionEvents has no
  GuardDowned row/expiry — C2-06-3; closer **bytecode** reaction
  lifecycle / **live-read** witness cap).

### game/src/core/animation_library.gd (5) — REVERT 4 / RELABEL 1
- `:284` — sequence-play stand-ins recorded as PORT_DECISION (header rule) →
  **RELABEL** (labelling schema itself; closer **data-row** per-family).
- `:289` — Disguise plays `AN_Disguise_ApplySelf` sequence, not montage →
  **REVERT-TO-RE** (authored `*_Montage` assets present in
  `anims_manifest.json`/`anims_meta.json`, live grep 12/9 hits for the
  three named families; sections/notifies dropped — GAP-animation_library-2;
  closer **data-row** anims_meta + **bytecode** montage slots).
- `:290` — Pickpocket plays `AN_Pickpocket_Deploy` sequence → **REVERT-TO-RE**
  (same montage leg; closer **data-row/bytecode**).
- `:291` — Mantle/Climb plays `AN_Mantle_*CM`/climb sequences → **REVERT-TO-RE**
  (same leg; adjacent GAP-1 climb loop mismatch; closer **data-row/bytecode**).
- `:292` — SmokeBomb throw plays `AN_SmokeBomb__Throw` sequence →
  **REVERT-TO-RE** (same leg; closer **data-row/bytecode**).

### game/src/core/audio_manager.gd (4) — REVERT 3 / RELABEL 1
- `:433` — gramophone AiStim magnitude 10.0 m (combat_hit scale) →
  **REVERT-TO-RE** (authored Phonograph `MaxRange 2000 cm = 20.0 m`,
  Inner 50 / Outer 100 cm, Light — `DT_HearingStimProperties.json` +
  `hearing.json stimuli[32]`; closer **data-row** bind 20.0 m).
- `:438` — `GRAMOPHONE_AISTIM_LOUDNESS_M = 10.0` (“DT magnitude 0.0/0”) →
  **REVERT-TO-RE** (premise refuted: ReactionEvents row has no magnitude
  field; stim MaxRange is 20.0 m; closer **data-row**).
- `:1146` — AiStim emission site notes magnitude PORT_DECISION →
  **REVERT-TO-RE** (tag/period authored 2.0 s; magnitude leg as `:433`;
  closer **data-row**).
- `:1741` — FTUE intro VO deferred past loading silence (#282) →
  **RELABEL** (no RE ticket adjudicates S09 deferral; closer **bytecode**
  loading/FTUE graph / **frame-diff** REF4 S10/S11).

### game/src/core/game_data.gd (4) — RELABEL 4
- `:40` — surface alias tokens (`wood/metal/wet/earth`) single source in
  hearing_data → **RELABEL** (DA multipliers verified exact 06-57; alias
  equivalence invented; closer **data-row** DA census / **live-read**).
- `:396` — curve clamp-to-first/last edges are port inference →
  **RELABEL** (producer drops extrap fields: live grep
  `game/data/generated/curves.json` Extrap = 0, while extracted
  `CT_WireCrank.json` carries `Pre/PostInfinityExtrap = RCCE_Constant`;
  closer **data-row** census + producer emit).
- `:870` — `contracts.json` overlay fallbacks (`.LootTheRoom` suffix +
  loot goals) → **RELABEL** (overlay gitignored/absent-tolerant glue;
  closer **data-row** `DT_Missions_*` census).
- `:1177` — display-title fallback to quest/location when no ST row →
  **RELABEL** (authored `Title`/`TItle` bind landed above at `:1165`,
  C3-7; fallback leg only; closer **data-row** ST census; token removal).

### game/src/core/game_state.gd (5) — RELABEL 5
- `:660` — single-owner 480 s endgame fallback const, value sourceless →
  **RELABEL** (authored precedence KF13 1200 > ladder [1200/600/300] >
  QG 480/300 binds when resolvable, 01-52; mission-less default unproven;
  closer **data-row** mission-row census / **live-read**).
- `:674` — 480 s window applied only when every authored source missed →
  **RELABEL** (same leg; closer **data-row/live-read**).
- `:1307` — Ghost 1.25 / Shadow 1.10 multipliers, “no authored row found” →
  **RELABEL** (ST_PostMatch authors XP categories only; closer
  **data-row** payout tables / **bytecode** payout calc).
- `:1314` — Ghost `+0.25` site → **RELABEL** (same leg; closer as `:1307`).
- `:1316` — Shadow `+0.10` site → **RELABEL** (same leg; closer as `:1307`).

### game/src/core/input_actions.gd (7) — RELABEL 7
All seven are the Godot-schema adaptation table/mechanism over
authored-exact scalars (deadzones/keys/hold from generated rows;
GAP-input_actions-1 VERIFIED_EXACT; generated census live:
`contexts 5, shipping_contexts 3, shipping_mappings 91/237`). Token
illegitimate under owner rule (neither expansion nor never-implemented);
rename table/mechanism, keep values. Closer for the hand-listed shipping
contexts: **live-read** Steam bindings (GAP-parse_input-1).
- `:12` — table adapts where producer has no 1:1 → **RELABEL**
- `:249` — `IA_Move` split / legacy `Pause` note → **RELABEL**
- `:282` — consumers registry note → **RELABEL**
- `:327` — `const PORT_DECISIONS` definition → **RELABEL** (rename identifier)
- `:600` — split application loop → **RELABEL**
- `:640` — legacy Pause append loop → **RELABEL**
- `:677` — pick lookup loop → **RELABEL**

### game/src/core/level_loader.gd (6) — RELABEL 6
- `:9134` — `User.SpriteSize` read as UE cm (fairy 40 → 40 cm) →
  **RELABEL** (no authored billboard size serialized, 04-78; closer
  **frame-diff** glyph size / **data-row** Niagara user-param semantics).
- `:9141` — no-size fallback = guessed base-size band → **RELABEL**
  (band 0.12/0.18/0.25 m invented-but-labelled; closer **frame-diff**).
- `:9255` — SpriteSize/SpriteScaleMultiply application site → **RELABEL**
  (same legs; closer **frame-diff**).
- `:9302` — Niagara light energy/range stand-ins (HDR `color_add`) →
  **RELABEL** (authored hue only, e.g. `{40000,40000,40000}` has no Godot
  unit — FRESH-04-49 TERMINAL; closer **frame-diff** light measure).
- `:9428` — mesh keeps system tint (VFX graph not reproducible) →
  **RELABEL** (cooked expressions absent both dump routes; closer
  **frame-diff** / **Ghidra** material graph).
- `:9551` — `NIAGARA_LIGHT_ENERGY 1.6 / RANGE 6.0` stand-ins → **RELABEL**
  (same leg; closer **frame-diff**).

### game/src/core/net_manager.gd (1) — REVERT 1
- `:24` — `server_disconnected` settles run as capture → **REVERT-TO-RE**
  (shipped native `AuthorityOnEarlyDisconnect` declaration only,
  `TAT.hpp:4642` per in-code cite; body unrecovered; closer **Ghidra**
  native body).

### game/src/core/tat_beam.gdshader (2) — RELABEL 2
- `:73` — volumetric profile shape stand-in, “no authored cone material” →
  **RELABEL** (header claim, zero tat_beam tickets; closer **data-row**
  material census / **frame-diff**).
- `:143` — axial fade outer 8% each end (84% full) → **RELABEL**
  (no authored axial term found; closer **frame-diff** beam edge).

### game/src/core/tat_sky.gdshader (4) — REVERT 4
- `:49` — enabled branch “labelled approximation, not authored equivalence” →
  **REVERT-TO-RE** (flat funnel DXIL-proven; curve branch still remap;
  closer **bytecode** sun-height + **Ghidra** native caller, C3-8/C3-9).
- `:227` — “PORT_DECISION view-up remap, times −0.789..0.813” →
  **REVERT-TO-RE** (times authored curve keys; remap invented; closer
  **bytecode/Ghidra**).
- `:245` — curve-vs-flat branch site, downgraded claim → **REVERT-TO-RE**
  (UE single funnel DXIL 3297/3299/3300, evidence11; closer **bytecode**).
- `:258` — `mix(-0.788811, 0.813163, gt)` PORT_DECISION_LITERAL →
  **REVERT-TO-RE** (literal endpoints authored times, `gt` view-up invented;
  closer **bytecode/Ghidra**).

### game/src/core/vfx/niagara_library.gd (3) — RELABEL 3
- `:24` — `BASE_SIZE_BY_CLASS {sprite_only 0.12, graph_heavy 0.18,
  mesh_or_ribbon 0.25}` guessed band → **RELABEL** (closer **frame-diff**).
- `:51` — mesh-kind keeps tint material; unresolvable = counted billboard →
  **RELABEL** (shape/scale authored, surface undecidable; closer
  **frame-diff/Ghidra**).
- `:59` — light-kind one OmniLight, energy/range stand-ins → **RELABEL**
  (HDR color_add no Godot equivalent; closer **frame-diff**).

### game/src/core/vfx/niagara_params.gd (1) — RELABEL 1
- `:73` — SpriteSize single float as UE cm (40 → 0.40 m) → **RELABEL**
  (same leg as level_loader `:9134`; closer **frame-diff/data-row**).

### game/src/core/vo_director.gd (1) — RELABEL 1
- `:16` — cue→triple mapping table (priorities/cooldowns invented) →
  **RELABEL** (645 triples authored; priority/cooldown/`PRIORITY_HOLD_S 2.0`
  have no UE property anywhere, GAP-vo_director-2 STILL_UNVERIFIED; closer
  **bytecode** VO graphs / **live-read** bark timing).

### game/src/core/weather_profile.gd (5) — RELABEL 5
- `:186` — Den fog-energy targets `0.06 / 0.025` pinned tuning →
  **RELABEL** (invented-but-bounded, 04-58/FRESH-04-14; no capture ref in
  repo; closer **frame-diff** Den capture ref required).
- `:358` — single-owner fallback env replicates mission_controller values
  byte-identically → **RELABEL** (values hand-tuned; closer **data-row**
  preset census / **frame-diff**).
- `:1291` — volumetric density/length formulas, no authored Godot mapping →
  **RELABEL** (authored fields consumed 1:1 when present; defaults
  TERMINAL FRESH-04-23; closer **frame-diff/Ghidra** UE fog defaults).
- `:1322` — anisotropy fallback `0.35` absent/invalid → **RELABEL**
  (authored e.g. Gloomy 0.05 consumed when present, 01-51; closer
  **data-row** preset census).
- `:1324` — length `60 m / max(dist×2.5, 120 m)`, density clamp formulas →
  **RELABEL** (same leg; closer **frame-diff/Ghidra**).

### game/src/core/weather_visuals.gd (7) — REVERT 4 / RELABEL 3
- `:21` — “Overall applied unconditionally” header → **RELABEL**
  (behaviour landed: `_branch_sky_color` curve→verbatim / flat→×overall
  at `:335-338`; token removal only. Residual `_tone_safe` max-norm leg
  is `:39` below.)
- `:24` — missing-horizon fallback zenith ×0.55 cross-fade → **REVERT-TO-RE**
  (×0.55 at `:356` proven INVENTED 04-9[fallback]; prescribed fail-closed
  black; closer **data-row** preset census — shipped presets author colours).
- `:29` — missing-zenith fallback horizon ×0.6 → **REVERT-TO-RE**
  (×0.6 at `:380`, same ticket; closer **data-row**).
- `:39` — no-overall fallback normalises HDR by max channel → **RELABEL**
  (`_tone_safe` at `:299` not DXIL-proven, C3-7 wording leg; closer
  **frame-diff** GPU capture-compare).
- `:70` — cloud tint follows Overall multiplier (header) → **RELABEL**
  (stale: cloud colour now via `_branch_sky_color` at `:653`; token removal).
- `:342` — ×0.55 cross-fade site doc → **REVERT-TO-RE** (same leg as `:24`).
- `:366` — ×0.6 cross-fade site doc → **REVERT-TO-RE** (same leg as `:29`).

### game/src/devices/alarm_eye.gd (1) — RELABEL 1
- `:121` — lockdown alarm hold longer than camera 2 s reset → **RELABEL**
  (hold value `6.0` at `:694`; BP_MagicAlarm graph resolved in bytecode
  evidence12 but no ticket pins hold; closer **bytecode** hold timer /
  **frame-diff** KF29 wash duration 03:38.20–03:39.60).

### game/src/devices/security_turret.gd (2) — RELABEL 2
- `:51` — `CONE_IDLE_COLOR / ALERT_COLOR` stand-ins beside authored lamp →
  **RELABEL** (cone deleted, `VolumetricScatteringIntensity 0.0` 06-17/06-21;
  consts `(1.0,0.96,0.84,0.20)` / `(0.95,0.14,0.14)` at `:105-106` describe
  dead behaviour; delete; closer **data-row** CDO already proven).
- `:54` — Friendly-grade trigger mapping, no production producer →
  **RELABEL** (tuples bound: Friendly `(0,0.875,0,1)`, Warning
  `(1.0,0.749,0.125,1)`; `friendly_detected` decl `:207`, consumer `:966`,
  producer zero; closer **bytecode** grade-producer graph, evidence12).

### game/src/devices/vault_door.gd (3) — RELABEL 3
- `:26` — Close SFX fires as leaf seats open (no closing timeline) →
  **RELABEL** (no ticket on closing timeline; closer **bytecode**
  BP_VaultDoor_Sliding timeline).
- `:57` — runtime builds leaves+blocker only; static frames stay in batch →
  **RELABEL** (no ticket on frame policy; closer **frame-diff** doorway).
- `:457` — Close event at seat-open completion (#368) → **RELABEL**
  (same leg as `:26`; closer **bytecode**).

### game/src/devices/vine_lock.gd (2) — REVERT 2
- `:41` — contact-dwell shatter for unrecoverable Kismet trigger (HL-3) →
  **REVERT-TO-RE** (authored tracker values verified live:
  `BP_OneWayBarrier.json` `RequiredTimeInsideOfShape 0.0` (:880),
  `ExitGracePeriod 10.0` (:397); port dwell `0.35` s; semantics unresolved
  GAP-vine_lock-3; closer **bytecode** DetectionBox/SetEnabled semantics).
- `:64` — `IMPACT_DWELL_SECONDS = 0.35` → **REVERT-TO-RE** (same leg).

### game/src/interact/escape_gate.gd (1) — RELABEL 1
- `:315` — spectate roster = live player-node count + peers → **RELABEL**
  (“no authored spectator roster ships”, no ticket; closer **live-read**
  co-op spectate / **bytecode** spectate graph).

### game/src/interact/loot_inventory.gd (1) — RELABEL 1
- `:143` — kept ratios escape 1.0 / capture 0.0 → **RELABEL**
  (dump-wide KeptRatio grep = 0, 07F-38 STILL_UNVERIFIED; KF104 proves
  escape arithmetic `2845+790+1000=4635` only as outcome; closer
  **frame-diff** KF100/KF104 payout captures + **bytecode** payout).

### game/src/interact/swinging_door.gd (1) — RELABEL 1
- `:767` — relock uses authored band floor, not cap → **RELABEL**
  (`Min/MaxLockLevel` verified exact, `TAT.hpp:1524-25`; no authored
  single “the level”, 07-19 split; closer **bytecode** relock graph).

### game/src/interact/world_pickup.gd (1) — REVERT 1
- `:25` — ammo refill restores every tool to authored maximum →
  **REVERT-TO-RE** (refill-all proven mismatch 07-74: sap 4 / smoke 1 /
  grapple 4 hardcoded; `BP_AmmoRefill_Pickup` amounts unserialized in JSON;
  closer **bytecode** BP_AmmoRefill graph via TatDump/evidence12 method).

### game/src/missions/guard_placement.gd (1) — REVERT 1
- `:21` — 4/6/8 difficulty count is labelled PORT_DECISION →
  **REVERT-TO-RE** (authored Always×116 + Layers gating, SpawnGroups
  item-only 90/83/5; closer **live-read** Contract-02 count + **data-row**
  `require_variant` gating; see §2 above).

### game/src/missions/mission_controller.gd (19) — REVERT 8 / RELABEL 11
- `:79` — HL-3 foyer dwell alias to VineLock const → **REVERT-TO-RE**
  (authored `0.0 / 10.0` tracker values vs port `0.35`; closer **bytecode**).
- `:172` — 480 s fallback header + precedence cite → **RELABEL**
  (same leg as game_state `:660`; precedence ladder-over-QG itself
  UNPROVEN per GOALS G6; closer **data-row/live-read**).
- `:256` — ponder cheese spin `1.4` rad/s loot convention → **RELABEL**
  (vista port-authored per header; `BP_CoolThing_C` cheese exists, speed
  unauthored, no ticket; closer **frame-diff** KF017 rotation).
- `:336` — C3-02 settle-as-capture on co-op disconnect → **REVERT-TO-RE**
  (native `AuthorityOnEarlyDisconnect` STILL_UNVERIFIED, declaration
  `TAT.hpp:4642`; closer **Ghidra** native body).
- `:347` — settle-as-capture warning site → **REVERT-TO-RE** (same leg).
- `:1010` — safe-room dressing transform is PORT_DECISION → **RELABEL**
  (extract authors no lantern/escape marker in room; closer **data-row**
  safe-room sublevel census + **frame-diff** KF14).
- `:1116` — fallback env single-owner delegation (04-32) → **RELABEL**
  (schema line; values leg weather_profile `:358`; closer **frame-diff**).
- `:1515` — “PORT_DECISION 480 s fallback” warning → **RELABEL**
  (same 480 leg; closer **data-row/live-read**).
- `:1549` — warm amber ambient floor replaces cool authored skylight →
  **REVERT-TO-RE** (authored `MidnightClear_ThievesDen` overall ≈
  `(0.001,0.001,0.001)`, cool `light_color`; port floor
  `Color(0.10,0.07,0.05)` energy `0.12` at `:1556` hand-tuned; closer
  **frame-diff** Den captures + **data-row** preset bind).
- `:1555` — “authored data carries no warm skylight” value note →
  **REVERT-TO-RE** (same leg).
- `:2974` — camera-space ponder diorama fallback (M4 #10) → **RELABEL**
  (world `DenWindowVista`/KF017 is authored primary; fallback glue;
  closer **frame-diff** KF017).
- `:3264` — diorama demoted to fallback site → **RELABEL** (same leg).
- `:4891` — spawn standable bounds `3.0 m / 0.25 m` → **RELABEL**
  (no ticket; measured-enclosure rationale only; closer **live-read**
  spawn-wedge captures).
- `:5093` — `GUARD_LIMIT_* 4/6/8`, “no authored concurrency cap” →
  **REVERT-TO-RE** (116 AlwaysSpawn markers, SpawnGroup=None; closer
  **live-read** count + **data-row** gating; see §2).
- `:6147` — lockdown barrier break by contact dwell → **REVERT-TO-RE**
  (HL-3 vine leg; closer **bytecode**).
- `:6245` — foyer lockdown tick uses body-contact dwell (HL-3) →
  **REVERT-TO-RE** (same leg; KF walk-up 03:37.7–03:38.2 is frame outcome,
  not driver proof; closer **bytecode/frame-diff**).
- `:7001` — nearest hunting guard voices downing attribution → **RELABEL**
  (no ticket; `GUARD_DAMAGE_SOURCES [melee, guard_ranged]`; closer
  **bytecode** KO-gloat VO trigger graph).
- `:7012` — respawn hold duration labelled port-side → **RELABEL**
  (`RESPAWN_HOLD_S 2.0` cites `GA_RespawnRitual_SafeRoom.HoldDuration`
  swarm #45 + Steam 5 s countdown, unticketed in re_validation; closer
  **data-row** locate/verify GA dump verbatim).
- `:7264` — dropped-loot search `0.3 m` steps to `1.5 m` (H-H19) →
  **RELABEL** (no ticket; closer **live-read** KO drop placement).

### game/src/missions/safe_room_dressing.gd (1) — RELABEL 1
- `:26` — composition PORT_DECISION, every number authored-cited →
  **RELABEL** (extract authors no `BP_EscapePoint`/`BP_ToggleableLanternA`
  in room — 14 escape markers vault/basement, nearest
  `(44.4686, 28.0349, -53.5376)`; closer **data-row** sublevel census +
  **frame-diff** KF14 pixel placement).

### game/src/player/pickpocket_fairy.gd (3) — RELABEL 3
- `:31` — chance owner undecided (CDO Major 6.0 vs GA Major 3.0) →
  **RELABEL** (header already `STATE UNVERIFIED`; no RandFloat in graphs,
  roll in native `FindRandomItemOfCategory`, 05-38; closer **bytecode**
  native roll / **live-read**).
- `:43` — presentation values `UP*1.2`, arrive `0.35`, spawn `UP*1.3`,
  sphere `r=0.09`, omni `0.35` range `3.0` → **RELABEL** (05-42 CDO
  absence census; closer **frame-diff** fairy mesh/bounds + **data-row** CDO).
- `:147` — Minor 1.0 / Major 6.0 percent semantics still PORT_DECISION →
  **RELABEL** (C3-3; same owner leg as `:31`; closer **bytecode/live-read**).

### game/src/player/slithersap_projectile.gd (2) — RELABEL 2
- `:27` — unfused settled projectile despawns after `2.0` s → **RELABEL**
  (authored gate `MinExplosionVelocity 500`, `ExplosionDelayTime 0.0` only,
  07F-55; settle fate unproven, no authored despawn to bind; closer
  **bytecode** slime expiry / **live-read** footage).
- `:78` — settle-despawn application site → **RELABEL** (same leg).

### game/src/player/thief_character.gd (11) — REVERT 4 / RELABEL 7
- `:164` — WireCrank pinned rank-0 `6.0` s, no rank tracking → **REVERT-TO-RE**
  (authored `CT_WireCrank.CrankDuration` keys `[{0.0,6.0},{2.0,4.0}]`
  RCIM_Linear verified in extracted dump → ranks 6.0/5.0/4.0; closer
  **data-row** curve bind + rank source in GA_Hotwire_Crank **bytecode**).
- `:617` — coyote + jump-buffer `0.10` s windows (M2) → **RELABEL**
  (JSON absence: CharMoveComp[133] has neither field; native buffering
  unsearched, so not never-implemented-proven; closer **Ghidra** native
  CharMoveComp jump / **live-read** input timing).
- `:690` — `DASH_DURATION 0.2` s INVENTED (05-02) → **RELABEL**
  (whole-file GA_Dash absence; closer **bytecode** GA ubergraph /
  **frame-diff** Steam measurement).
- `:693` — `DASH_SPEED_BOOST 8.0` m/s retained pending dump (05-03) →
  **RELABEL** (bare `MaxEndSpeed` property, no value; closer **bytecode/frame-diff**).
- `:889` — per-thief GE mods permanent, no 30 s expiry invented (05-14) →
  **RELABEL** (DurationPolicy absent both CDOs, TERMINAL-unverified;
  closer **bytecode** GE graph / **live-read** duration).
- `:1296` — held prop dropped at KO presentation (#338) → **RELABEL**
  (no ticket; closer **bytecode** KO graph / **frame-diff**).
- `:1342` — downed camera offset/orbit + prone/crawl hold ambiguous →
  **RELABEL** (KF054/KF055 frames prove result, not driver; closer
  **frame-diff** camera solve / **bytecode** presentation graph).
- `:2002` — dash prefer-B seating order invented (C2-05-15) → **RELABEL**
  (category proven `DT_GearMetadata` SecondaryTool; `FindFreeSlotForCategory`
  direction/refusal absent in dumps; closer **bytecode** loadout-editor search —
  direction + refusal branch named in-code as G2 candidate).
- `:2274` — Vistara hint kept `THIEF VISION [4]`, not UE `THROW [LMB]` →
  **REVERT-TO-RE** (authored `IA_ToolSelect_EquipVistaraDiamond` verified
  `DT_GearMetadata.json:1137` → GA_Toggle → GE infinite; shipped THROW
  legend observed KF20/21 per C2-09-35; closer **frame-diff** KF20/21 +
  **bytecode** toggle primary leg).
- `:3633` — scramble scoped out, wall-climb substitutes → **REVERT-TO-RE**
  (authored speeds `100 / ST12 250 / ST13 125`, duration `0.25/120` verified;
  closer **data-row** implement consumer; see §4).
- `:4801` — dash noise `3.0` m emit invented → **REVERT-TO-RE**
  (DT census Dash = no row, GA/BP Noise grep = 0, 05-05/05-56; prescribed
  delete; closer **data-row** done + **bytecode** confirm absent).

### game/src/stealth/noise_bus.gd (2) — RELABEL 2
- `:40` — authored-tag loudness discarded, stim MaxRange governs (06-51) →
  **RELABEL** (emission law proven live; decay law in undumped native
  `ClientHearingStimTriggered`, `TAT.hpp:13010`; closer **Ghidra**).
- `:47` — pure step falloff consumers (06-60) → **RELABEL**
  (no attenuation field in `FTATHearingEventStimSettings`
  `TAT.hpp:1292-1304`, exhaustive negative; closer **Ghidra/live-read**
  decay capture, F06-58 SpeedOfSoundSq aging open).

### game/src/ui/hud.gd (5) — REVERT 2 / RELABEL 3
- `:2496` — “so no PORT_DECISION is introduced” (negative assertion) →
  **RELABEL** (token-removal: authored `#636EEC` = `(0.388235, 0.431373,
  0.925490)` sRGB + shadow offsets `(1,3)` verified 02-35; no decision exists).
- `:4385` — Den H/R hints keep letter badges, no authored pad binding →
  **RELABEL** (no ticket; closer **live-read** Den pad captures).
- `:4903` — WM-close settle-as-capture site → **REVERT-TO-RE**
  (same C3-02 leg; closer **Ghidra** native bodies).
- `:5125` — escape readout route-key join absent, prefer active gate →
  **RELABEL** (markers carry positions not route keys per comment; fallback
  authored `ST_EscapeNames GH.secondfloor`; closer **data-row** marker
  route-key census).
- `:6668` — Quit-To-Desktop settle-as-capture (pending native dump) →
  **REVERT-TO-RE** (BP quit leg DestroySession-only, zero
  UpdateMoney/StashMatchData; native `ReturnToThievesDen TAT.hpp:9866` +
  `AuthorityOnEarlyDisconnect :4642` declarations; closer **Ghidra**).

### game/src/ui/main_menu.gd (1) — REVERT 1
- `:844` — QUIT row self-carries confirmation, no window widget →
  **REVERT-TO-RE** (authored TitleScreen Quit → `BPUI_ConfirmationWindow`
  + `OnQuitGameConfirmed` VERIFIED_EXACT, 02-30; which shipped graph the
  port menu binds TERMINAL; closer **bytecode** quit graph).

### game/src/ui/map_clues_overlay.gd (1) — REVERT 1
- `:11` — AUTO floor-follow keys off MapBoundaries labels → **REVERT-TO-RE**
  (shipped AUTO proven: KF037 rail `AUTO→ROOFTOP→SECOND→FIRST→BASEMENT`
  02-94; port realisation MISMATCH_CONFIRMED 02-54; closer **frame-diff**
  KF037 + **data-row** labels already consumed).

### game/src/ui/mission_prep_ui.gd (1) — RELABEL 1
- `:179` — `1280×720` render floor, no BPUI_MissionLobby pin → **RELABEL**
  (Godot SSIL-error workaround, 02-05 invented-literals rider; closer
  **frame-diff** prep captures / **live-read** lobby viewport).

### game/src/ui/status_icon.gd (2) — RELABEL 2
- `:11` — unconscious head procedural HUD chrome, no authored row →
  **RELABEL** (absence census scoped to `BPUI_UniversalStealthBall` only,
  GAP-status_icon-3; shipped KF28 icon exists; closer **data-row** full UI
  atlas census + **frame-diff** KF28).
- `:126` — KF28 unconscious glyph drawn lines-only → **RELABEL** (same leg).

## Fix-wave handoff notes (no code changed here)

1. **Token-removal-only RELABELs** (behaviour already authored/landed):
   `hud.gd:2496`, `weather_visuals.gd:21`, `weather_visuals.gd:70`,
   `game_data.gd:1177` (bind landed), `security_turret.gd:51` (delete dead
   cone consts). Fix wave deletes tokens, changes no numbers.
2. **Identifier/mechanism RELABELs**: `input_actions.gd` ×7 (rename
   `PORT_DECISIONS` → adaptation table), single-owner alias lines
   (`game_state.gd:660`, `weather_profile.gd:358`,
   `mission_controller.gd:79/1116` value legs judged separately above).
3. **Exact-bind REVERTs** (authored value in hand): gramophone `20.0`,
   scramble `100/250/125`, wire-crank keys `6.0→4.0`, vine tracker
   `0.0/10.0`, turret tuples already bound (producer leg RELABEL `:54`).
4. **Ghidra closers** (`touch native bodies:` settle-as-capture ×3 sites
   `net_manager:24`, `mission_controller:336/347`, `hud:4903/6668`; noise
   decay `noise_bus:40/47`; hearing penalty `hearing_occlusion:77/82`;
   StateTree tick-body is exhaustion-closed statically — do not re-dispatch,
   per evidence9): PLAN §5 records Ghidra as NEEDS-GHIDRA (project absent),
   so these stay STILL_UNVERIFIED until the project is restored. Recorded
   here as named closers, not as blockers for this read-only audit.
5. `AGENTS.md` rule 6 exclusivity sentence: **not edited** (Depth-0, fix wave).

## BLOCKER

None for this deliverable. (Execution blockers for *closers* only:
Ghidra project absent — PLAN §5; live-read not run — read-only task.)
