# _fresh_closure_08 — Native C++ / Ghidra closure pass (Depth-1 Lead 08)

- HEAD `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
  Binary `TAT-Win64-Shipping.exe` SHA-256
  `a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164` (matches Steam,
  re-hashed this pass over the installed Steam binary). ImageBase `0x140000000`.
  Shared read-only project only: `/tmp/tat2_re_tools/ghidra_door/project/DoorProject.gpr`
  (prior full analysis, reused). Heap `GHIDRA_HEADLESS_MAXMEM=8G`, flags
  `-noanalysis -readOnly`. STRICT scope: read-only except this file; no `make`, no
  Godot, no gates, no game-data regeneration. TURBINE HALT binding honoured: inv1
  (bare-script attempt, uncompiled attempt, then the successful run) + ONE final
  batched run (inv2, this pass's last permitted run) = STOP, no further analysis
  attempts after inv2 regardless of outcome. Corroboration inputs this closure:
  `docs/re_validation/_fresh_08_native_cpp_ghidra.md` (30 tickets, read fresh),
  `/tmp/tat2_re_tools/ghidra_door/logs/freshclosure08_inv1.txt` (1089 lines,
  read fresh, line-cited below), `freshclosure08_inv2.txt` (59 lines, produced
  this pass), `tools/ue4ss/output/CXXHeaderDump/*` (layout/ordinal evidence
  only, no ctor immediates claimed from headers), Godot files cited below are
  live-verified (line numbers re-grepped this pass), KF corpus = 110 JPG files
  `docs/reference/clip_20261203_steam_full/clean/KF001_*.jpg` … `KF110_*.jpg`
  (re-counted this pass: 110 files; all five pixel-viewed files exist, see §KF).

## 08 ticket dispositions (all open tickets — F08-03/04/05/06/07/09/12/16/18/24/25/29 TERMINAL, F08-19/20/27/28 PARTIAL)

Format: `F08-<num> — symbol | VERDICT | Godot behaviour (live file:line) | Proof | Action`.

F08-03 — `SecurityTurretState.bIsOn` native default (08-14) | TERMINAL-STILL_UNVERIFIED | Godot: fail-closed OFF when null everywhere (`game/src/devices/security_turret.gd:144` `var starts_on: bool = false`; chain `:283`-region "06-63 fail-closed resolution: per-instance bool starts_on wins; then per-instance State.bIsOn … falls through … resolves OFF (never coalesced ON) plus one fail-loud warning", warning string at `:294`) | Proof: inv1 §B — UTF-16 `ATATSecurityTurret` hit `0x1480a46b0` xref ONLY from DATA `0x1480a5460` (`func=<none>`); all `VisionPerceptionDevice` short hits xref-less; symbols probe (inv1 §E) 0 hits for SecurityTurret/VisionPerception/TATSwingingDoor; header `FOSEToggleState.bIsOn // 0x0004` (`tools/ue4ss/output/CXXHeaderDump/OSEInteraction.hpp:56`) proves storage offset only, never an authored default | Action: settle from BP CDO census (06 lane owns); until then null must never mean ON in port (current Godot behaviour already correct).

F08-04 — turret ctor anchoring, NEW attempt via vtable/RTTI strings (08-14/15/16/17 common blocker) | TERMINAL-STILL_UNVERIFIED | Godot: turret defaults come from generated variant metrics, not a native ctor | Proof: inv1 CLOSED the anchoring question definitively — all four qword candidates after the `ATATSecurityTurret` UTF-16 name were DECOMPILED this closure pass and proven NON-turret: `0x1446cde00` (size 47) lazy init-stub calling `FUN_141350320(&DAT_14965bd18,&PTR_FUN_147d56c90)`; `0x144ee9930` (size 47) lazy init-stub for the `/Script/TAT` package anchor returning via `FUN_141350bd0`; `0x144f0fe70` (size 47) lazy init-stub calling `FUN_141350320(&DAT_14967df40,&PTR_FUN_1480a4500)`; `0x144f199d0` (size 174) registration stub for the UNRELATED class **`TATHearingStimLoudnessModifiers`** (string in body, ctor arg `FUN_144f3b020`, size `0x80` — the hearing-stimulus class, NOT the turret). UTF-16 base-chain search now completed in inv1 §B: `ATATVisionPerceptionDevice` hits `0x1481812c0` (DATA xref `0x1481830a0`, no func), `0x1481a9962/0x1481a99f2/0x1481a9ad2` (no xrefs); short `VisionPerceptionDevice` ×6 all xref-less. STRUCT anchor worked (see §Corroborations #1). The one residual candidate `FUN_144f0f500` IS now decompiled (inv2, this pass): it is a 47-byte lazy init-stub (`if (_DAT_14967dc98 == 0) { FUN_141350d60(&DAT_14967dc98,&PTR_FUN_1492a4100); }`) — the same lazy-helper SHAPE as the other init-stubs (variant `FUN_141350d60`, not the reg-stub `FUN_1412243b0`), no class fields, no turret path. It is the struct's **registration target name-callback** anchor, NOT a class ctor and NOT a turret path. With all four name-adjacent candidates decompiled-and-disproven + base chain xref-less + the struct pointer resolving to a lazy-init stub, there is NO remaining untested native candidate for `ATATSecurityTurret` anchoring: TURBINE HALT consumed, anchoring question CLOSED as **no native ctor reachable by these routes; defaults are CDO/BP-owned permanently** | Action: do not re-attempt RTTI/name anchoring for turret defaults — proven empty across ASCII (0), UTF-16 xref-less, 4/4 qword candidates disproven, symbol table 0 hits; CDO values via 06 lane only.

F08-05 — `SecurityTurret._targetLeadingAmount/_targetDistanceUncertainty/_trackingRestrictions/_trackingAngleRestriction{Pitch,Yaw,Roll}` (08-15) | TERMINAL-STILL_UNVERIFIED | Godot: aims at current position; lead/restrictions values are metric-driven, native defaults unrecovered | Proof: header layout (fresh_08 reads, corroborated): `ATATSecurityTurret` (`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6060`, size `0x5A0`) `_targetDistanceUncertainty // 0x0584`, `_targetLeadingAmount // 0x0588`; base `ATATVisionPerceptionDevice` (`TAT.hpp:6801`, size `0x4A8`) `_trackingRestrictions // 0x0405`, `_trackingAngleRestrictionPitch/Yaw/Roll // 0x0408/0x040C/0x0410` — offsets only, no values; inv1 §C descriptor dumps are the only numeric bytes near turret names (`GetProjectileType` desc `@0x1480a3090` is a name-table string run, not field values); `GetFiringPosition/GetProjectileVelocityForTarget/GetTargetForFiring/UseMultiplierInsteadOfSeconds` name strings all `(no xrefs)` inv1 §C — no turret method body anchored | Action: implement lead/restrictions from CDO values (06 lane owns); native strings/header prove existence+layout only.

F08-06 — `SecurityTurret._difficultyToSwivelSettingsMap/_swivelSeconds/_swivelPauseSeconds/_swivelResetTime/_swivelAngle/_swivelType/_swivelAxes + TATSecurityTurretDifficultySettings` (08-16) | TERMINAL-STILL_UNVERIFIED on values; struct-registration FACT resolved (see corroboration below) | Godot: difficulty swivel table applied only for 360-variants with seconds≤0 (`game/src/devices/security_turret.gd:265` `var swivel_rows_v: Variant = defaults.get("_difficultyToSwivelSettingsMap", [])`, gated `swivel_seconds <= 0.0 and swivel_type.find("ThreeSixty") >= 0`; swivel fields `:133`, `:139`, `:140`; interval/alarm `:241-242`) | Proof: header splits ownership the corpus conflates — `_difficultyToSwivelSettingsMap // 0x0388` lives on base `ATATVisionPerceptionDevice` (`TAT.hpp:6801`) while turret (`TAT.hpp:6060`) carries `_difficultyToTuningMap // 0x0530`; `_swivelSeconds/PauseSeconds/ResetTime/Angle/Type // 0x03D8..0x03E8`, `_swivelAxes // 0x0404`. STRUCT REGISTRATION NOW ANCHORED: inv1 §B + inv2 — UTF-16 `TATSecurityTurretDifficultySettings` hit `0x1480a2900` xref from `0x144f10108` inside `FUN_144f100f0` (55 bytes): calls `FUN_144ee9930()` (the `/Script/TAT` package-getter stub) then `FUN_141357390(FUN_144f0f500, uVar1, L"TATSecurityTurretDifficultySettings")` — i.e. native STRUCT registration exists and is importable by name. Table VALUES remain CDO/BP-owned (no immediates in either body; `FUN_144f0f500` decompiled inv2 is only the lazy registration target, see F08-04) | Action: overlay authored difficulty tables for all variants at producer (06-68/69 stands); cite struct registration as native-anchored, values still cited from CDO, not native.

F08-07 — `SecurityTurret._significanceThresholds/_oscillationState/PerceptionDeviceTick + AutoSuccessRangeFromLastSeenLocation/LoseSightRadius` (08-17) | TERMINAL-STILL_UNVERIFIED | Godot: flat-rate tick + live-position memory window; authored qualifier names now consumed as metric keys in places | Proof: header layout (`TAT.hpp:6801`): `_significanceThresholds // 0x0418`, `_oscillationState // 0x0428`, `_deviceState // 0x0378` — tick semantics/values not recovered; `PerceptionDeviceTick` name exists in corpus but no tick body anchored in inv1/inv2 (UTF-16 short hits xref-less, no func) | Action: significance-band ticking or labelled PORT_DECISION; native leg terminal.

F08-09 — turret destruction/collision natives (`BrokenMesh`, `DestroyedEvent`, `NS_SecurityTurret_*`, `Capsule_Body`) (08-18) | TERMINAL-STILL_UNVERIFIED | Godot: death path swaps no broken mesh, plays no destruction cue | Proof: full-corpus absence re-grepped in fresh_08 (`BrokenMesh`=0, `DestroyedEvent`=0, `NS_SecurityTurret`=0, `Capsule_Body`=0 in 1,991,856-line corpus); BP-ownership-consistent, does not refute the assets (Godot DOES reference `NS_SecurityTurret_Shooting`/`NS_SecurityTurret_Desactivated` as VFX request names — `game/src/devices/security_turret.gd:545`, `:1005-1011` — strings that never appear in the native corpus: proof they live in BP asset space, exactly the split this ticket records) | Action: settle from BP/CDO asset dumps (06 lane); native-string absence stated with searches, terminal for this route.

F08-12 — `UpdateFieldOfViewBoost/UpdateFieldOfViewBoostForCamera` runtime math + `amount` units (08-20) | TERMINAL-STILL_UNVERIFIED on units/direction leg; exec-wrapper EXISTENCE now decompiled (see corroboration #2) | Godot: applies degrees-form ramp (`game/src/player/thief_character.gd:2527` `clampf((_vel_cm_s - 350.0) / 350.0, 0.0, 1.0)`, `:2528` `5.0 * pow(_fov_t, 1.5)`, `:2530` lerp `delta * 10.0`; comment at `:2521-2526` cites CDO VelocityMin 350 vs native 200) | Proof: inv1 §D followed BOTH FOV descriptors: slot bodies `FUN_1447c7ec0` (len 2129) and `FUN_1447c8040` (len 2686) DECOMPILED — both are UE exec wrapper functions which (a) unmarshal their arguments via `FUN_141368dc0/141368d90` and entry checks, (b) BOTH end by calling `FUN_1447bae30(...)` and writing its return to `*param_3`. inv2 (this pass): `FUN_1447bae30` DECOMPILED — it is a **scalar lerp-with-snap helper**, NOT the VelocityFOV float math: it reads a multiply factor `*(float *)(param_1 + 0x14)`, clamps delta against `DAT_146fef0a0`, scales `param_3`, clamps result to `DAT_146fdc0d0` / zero floor, and returns `(uint)(param_3 * fVar2 + param_4)` — i.e. an interpolation/step-limit primitive used by the wrappers. Precise adjudication: (i) wrapper bodies EXIST and are now readable (input marshalling + `Enabled`-flag check `*param_1` + param slot order) — THAT leg is RESOLVED; (ii) the degrees-entry input (`*(float*)(param_1+0x14)` multiply factor) is an authored amount-like factor read at runtime, and the ramp `pow` / velocity-band maths the port implements (`(velocity-350)/350`, `pow 1.5`, `amount 5.0`) does NOT appear in `FUN_1447bae30` or either wrapper tail — it must live in the Blueprint-called `UpdateFieldOfViewBoost` node graph or in the `UOSECameraUtils` static whose exec slots these descriptors point INTO. So degrees-vs-fraction units remain NOT decidable from these three bodies; units leg stays TERMINAL (mathematically the factor is applied as a straight multiplier of the delta×interp product, suggesting a degrees-style amount, but the actual velocity→boost formula is outside these bodies and is NOT claimed) | Action: label ramp units PORT_DECISION-adjacent (status quo); if units are ever required, the target is the `UOSECameraUtils` exec-static bodies or the BP node graph, not these wrappers/helpers — do NOT re-decompile `1447bae30`/wrappers.

F08-16 — DOREPLIFETIME sites for `_authorityViewingActors` + `_cachedPlayerStateTeam` (08-23, per-field values leg) | TERMINAL-STILL_UNVERIFIED | Godot: n/a (single-player port replicates nothing for pawn) | Proof: field descriptors dumped in prior inv1 §C (cited in fresh_08 F08-16): `_authorityViewingActors` desc `0x1481d5a30` `+0x10=0x0040000000002000`, `+0x30=0x0000000011280001`, `+0x38=0`; `_cachedPlayerStateTeam` desc `0x1481d5bc0` `+0x10=0x0040000000000020`, `+0x30=0x0000000011500001` — flag semantics undecoded, condition values unrecovered; inv1/inv2 added no new slot-64 hits for these names | Action: needs reflection/runtime dump; do not adjudicate replication from descriptors alone.

F08-18 — StateTree native runtime tick/trace semantics (08-25) | TERMINAL-STILL_UNVERIFIED | Godot: hand FSM ships, StateTree shadow-only (`PORT_DECISION` #442) | Proof: no tick/trace body anchored in any invocation (inv1/inv2 added none: turret/device UTF-16 chains resolved to stubs/xref-less DATA, all StateTree xrefs `func=<none>`); header carries declarations only | Action: verify interpreter decisions against UE5.5 StateTree source (06 lane); native route needs function-anchored decompilation of engine bodies, out of scope here and outside this closure's cap.

F08-19 — Scramble native fields (`_scrambleSettings`, `_scrambleEnabled`, `_surfaceScrambleSettingOverrides`, `_wantsToScramble`, `GetScrambleEnabled/GetWantsToScramble`, `OSEScrambleSettings`) (08-26 scramble leg) | PARTIAL (unchanged) | Godot: scramble NOT implemented, honestly scoped out (`game/src/player/thief_character.gd:3513` PORT_DECISION comment "the scramble system is NOT implemented in the port (BP_Player_Base ScrambleSpeed 100, duration 0.25…)", 05-17) | Proof: inv1 §D descriptor dumps (record-only, DO NOT yield values — descriptors undecoded): `_scrambleSettings-desc 147dba590`: `+0x0=0x147dbd0f0`, `+0x10=0x0040000000000005`, `+0x18=0x0000004500000019`, `+0x30=0x000000000fe00001`, `+0x38=0x000000014484ab10`, `+0x40=0x0000000147dc8868`, `+0x50=0x0010000000000080`, `+0x58=0x000000450000004c`; `_scrambleEnabled-desc 147dba550`: `+0x0=0x147dbd0d8`, `+0x10=0x0040000000000005`, `+0x18=0x000000450000004c`, `+0x30=0x000020a000010001`, `+0x38=0x000000014145a950`, `+0x40=0x0000000147dbd0f0`, `+0x50=0x0040000000000005`, `+0x58=0x0000004500000019`. The `0x45…` qwords (ASCII 'E' flag bytes in packed-prop descriptors) and `+0x38` pointer slots are recorded verbatim; scramble SETTINGS values (surface speeds/duration) remain in BP/GE dumps, NOT in these descriptors | Action: implement from dump values or keep scoped-out PORT_DECISION; never cite native for scramble tuning numbers.

F08-20 — Slide fields (`SlidingEnabled`, `FOSESlidingSettings`) (08-26 slide leg) | PARTIAL (unchanged) | Godot: slide enabled-ness follows generated movement data; shipped CDO value not native-decided | Proof: inv1 §D descriptor dump (record-only, undecoded): `SlidingEnabled-desc 147dba330`: `+0x0=0x147dbd0b8`, `+0x10=0x0020080000010015`, `+0x18=0x000000450000004c`, `+0x30=0x000020a000010001`, `+0x38=0x0000000144784f70`, `+0x40=0x00000001470b9988`, `+0x50=0x0010000000000580`, `+0x58=0x000000450000004c`. Serialized shipped `SlidingEnabled` value lives in CDO/dumps (05-18), not in this descriptor | Action: extract shipped `SlidingEnabled` CDO value before claiming slide state; native leg partial-terminal.

F08-24 — `CanBeTriggeredByActor` predicate semantics (08-29 semantics leg) | TERMINAL-STILL_UNVERIFIED | Godot: player-only plate is a PORT_DECISION until predicate recovered (`game/src/devices/pressure_plate.gd:235` `_resolve_player()`, `:240` `_player_on_plate(target)`, funcs `:289`, `:296` — player-group-only resolution) | Proof: prior ctor `FUN_14514f6a0` (inv2 §A, cited in fresh_08 F08-24) registers name count=1 only — empty body, no class/tag filter immediates; inv1/inv2 added no plate body; which actor classes/tags pass lives in BP/component logic | Action: read BP graph/dump for the filter; keep player-only labelled PORT_DECISION meanwhile.

F08-25 — `_usableInEscapeSpawner` + `LimitSlotsUsedForSpawning/NumEnabledSlots` values (08-28) | TERMINAL-STILL_UNVERIFIED (fields exist) | Godot: all escape markers activate; container slot limits producer-owned | Proof: field names exist in corpus (fresh_08 F08-25, 1 hit each re-grepped there); inv1/inv2 dumped no slot-value descriptors for these fields — per-instance VALUES are CDO/dump territory | Action: emit per-marker/per-spawner values at producer; native pass proves fields authored, not values.

F08-27 — Fresh-audit turret `starts_on` consumer/producer split (06-63) | PARTIAL (unchanged) | Godot: consumer FIXED fail-closed (`security_turret.gd:144` default false; chain `:283`-region params→`State.bIsOn`→variant→OFF+warn, warning `:294`); producer base variant still `null` in generated data | Proof: wave2 recount (cited in fresh_08 F08-27): params starts_on absent 439/true 17/false 22 of 478; variant metrics base `None`; native-default leg = F08-03 TERMINAL (unchanged by inv1/inv2 — `FOSEToggleState` ctor stores no default immediate, F08-22 negative stands) — open leg is producer emission, not native recovery | Action: producer counts nulls fail-closed at census (06 lane); do not backfill ON from native (none exists per F08-22).

F08-28 — Fresh-audit FOV dead-const + wiring debt (05-34/05-36/05-62) | PARTIAL (unchanged) | Godot: base FOV + ramp VERIFIED_EXACT in shape; `CAMERA_FOV_SPRINT` dead const persists (`game/src/player/thief_character.gd:157` `const CAMERA_FOV_SPRINT: float = CAMERA_FOV + 4.0`); ramp `:2527`/`:2528`/`:2530` | Proof: native constants leg closed by F08-11 (inv1 FOV ctor cited in fresh_08 F08-11); F08-12 now splits: exec-wrapper existence/resolution leg RESOLVED via inv1/inv2 decompilations (stored below as a new corroboration), units leg TERMINAL; wiring debt (dead const, hardcoded literals beside generated producer) is producer/consumer binding, outside native binary scope | Action: delete dead const; bind literals to `character_movement.json` or drift-guard; native constants cite inv1.

F08-29 — Fresh step-height / gravity native defaults (05-33, M7 addendum) | TERMINAL-STILL_UNVERIFIED | Godot: `STEP_UP_MAX_M 0.45` claims engine-default; gravity `9.8` applied uncited | Proof: strings re-grepped in fresh_08 (`MaxStepHeight` = 2 hits engine property names only; `GravityScale` = 7 hits); no `UCharacterMovementComponent` ctor anchor exists in inv1/inv2 (no movement-component body decompiled in either; the only new bodies are turret-adjacent stubs, the struct registration, and FOV helpers) and header carries layout only — native ctor defaults unrecovered | Action: relabel both PORT_DECISION/engine-default-claim (05 lane owns); extract only via a named future ctor-anchored pass.

## New corroborations (this closure pass — facts anchored, NONE yields values)

1. **Struct registration anchored (NEW).** UTF-16 `TATSecurityTurretDifficultySettings` (VA `0x1480a2900`) is xref'd from DATA `0x144f10108` inside `FUN_144f100f0` (size 55, len 309 decompilation): it calls `FUN_144ee9930()` (the `/Script/TAT` package class-getter lazy stub, inv1 §A) and then `FUN_141357390(FUN_144f0f500, uVar1, L"TATSecurityTurretDifficultySettings")` — the thin native struct-registration stub. **Plainly: this yields NO field values** (no table immediates, no ctor, no defaults); it proves only that the struct registration exists natively and is name-importable. `FUN_144f0f500` (the callback arg) was followed in inv2 and is a 47-byte lazy init-stub (see F08-04) — no turret ctor behind it.
2. **FOV exec slot identities resolved (NEW).** inv1 §D: both FOV descriptors were followed and their exec-wrapper slots decompiled: `UpdateFieldOfViewBoost-desc 147ddfd30` slot `+0x8 = 0x1447c7ec0` (exec wrapper, len 2129) and slot `+0x18 = 0x1447c8040` (exec wrapper for the camera variant, len 2686; also `147ddfd40+0x8`); both wrappers unmarshal via `FUN_141368dc0/141368d90` and terminate in the shared helper `FUN_1447bae30` (decompiled inv2: scalar multiply-clamp-lerp primitive reading `*(float*)(param_1+0x14)`). **Plainly: these bodies give NO authored velocity-band values** — no `200/350/700`, no `pow`, no ramp exist in any of the three bodies; they prove the exec plumbing + slot identity only. (Zero ctor immediates anywhere in this section.)
3. **Descriptor qword dumps recorded, undecoded (record-only).** inv1 §D recorded `bIsOn-desc 147e7e3c0` (`+0x38 = 0x00000001414088f0`, which is not a function (`NO function containing/at` in inv1 §A) and yields no default), `_scrambleSettings`, `_scrambleEnabled`, `SlidingEnabled` dumps quoted verbatim in F08-03/F08-19/F08-20. **Plainly: undecoded packed-prop descriptor bytes are NOT values** — no default (true/false, speed, enable) was read out of any of them, and none is claimed.

## KF pixel sweep (verified this closure pass)

5 frames were pixel-viewed this closure pass (read as images, this pass), each re-confirmed
to exist under `docs/reference/clip_20261203_steam_full/clean/` (exact filenames below;
corpus re-counted: 110 JPG files, 0 cited files missing):

- `KF001_00m01s_main_menu_neon.jpg` — main menu (THICK AS THIEVES + PLAY/SETTINGS/CREDITS/QUIT), menu-direct, no login/tutorial row (02-48 sub-leg corroborated only).
- `KF002_00m03s_main_menu_play.jpg` — main menu with cursor over the street scene, menu-direct, no login/tutorial row (02-48 sub-leg corroborated only).
- `KF010_00m45s_map_table_enter_match.jpg` — map table, Elway Manor marked selected (taller building cluster + glow) with ENTER MATCH prompt; pixels alone cannot decide mechanism/magnitude/desk-strength — 03 grow + desk legs stay STILL_UNVERIFIED.
- `KF083_21m10s_stash_deposit_790.jpg` — stash deposit prompt only ("Cash-in-Hand: 790 / Stashed Cash: 0 / X TO DEPOSIT ALL LOOT"), no toast — 02-42 stays STILL_UNVERIFIED.
- `KF105_37m26s_mission_success_xp_244.jpg` — mission-success XP breakdown only (Level 4, 244/500, XP BREAKDOWN table), no haul rows — 02-58 sub-leg only.

All 5 corroborate the doc claims cited above; **0 tickets closed by pixels** (pixels never close a ticket in
this corpus — the open legs exercise code paths a still frame cannot reach). 22 doc-accounted already-viewed
frames were NOT re-viewed in this closure pass (they remain accounted in their source docs; listing them again
would be churn, not evidence). `KF017_01m45s_telescope_cheese_moon.jpg` exists but was not re-viewed by
design (out of this closure's 08 scope). No cited KF file is missing: 110-file corpus KF001–KF110 intact.

## Counts

- Tickets total: **30** (F08-01…F08-30, from `docs/re_validation/_fresh_08_native_cpp_ghidra.md`).
- Before this closure: **14 RESOLVED-prescribed · 4 PARTIAL · 12 TERMINAL-STILL_UNVERIFIED**.
- After this closure: **14 RESOLVED-prescribed · 4 PARTIAL · 12 TERMINAL-STILL_UNVERIFIED** — UNCHANGED.
  Recompute, honestly: the only candidates for upgrade were (a) struct-existence (F08-06 values leg
  untouched) and (b) FOV exec-wrapper existence (F08-12 units leg untouched) — both legs recorded above as
  corroborations inside otherwise-terminal tickets. RESOLVED-prescribed upgrades require address/decomp
  evidence for the FULL ticket; neither candidate supplies values for its ticket's open leg, so NO ticket was
  upgraded. F08-04's anchoring question is closed definitively (proof completed, verdict remains
  TERMINAL-STILL_UNVERIFIED on values because the closing evidence is negative — all candidates disproven).

## Invocation record (complete, honest)

- **HEAD this pass:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **inv1 attempt A (prior session):** bare script name `Closure08Turret.java` as postScript
  argument → `Bad argument`, exit 1, wall 1.8 s, ok/fail n/a (no script output). Recorded
  honestly per parent brief.
- **inv1 attempt B (prior session):** same uncompiled attempt (class not yet built) → class-not-found,
  exit 0 reported by the harness shell but no script output (5.6 s). Recorded honestly.
- **inv1 successful run (prior session):** `cd /tmp/tat2_re_tools/ghidra_door && time
  GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject
  -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts
  -log logs/freshclosure08_inv1_stdout.log -postScript Closure08Turret2.java`-shape
  equivalent with `Closure08Turret.java` → EXIT 0, wall 14 s, `ok=20/fail=1`, output
  `logs/freshclosure08_inv1.txt` (1089 lines). One fail was `bIsOn-desc+0x38-1414088f0`
  ("NO function containing/at") — a recorded negative, not an error.
- **inv2 (this pass — the ONE final batched run allowed under TURBINE HALT):**
  `cd /tmp/tat2_re_tools/ghidra_door && time GHIDRA_HEADLESS_MAXMEM=8G
  ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe
  -noanalysis -readOnly -scriptPath scripts -log logs/freshclosure08_inv2_stdout.log
  -postScript Closure08Turret2.java` → EXIT 0, wall 5.969 s (real), script output
  `Closure08Turret2 done -> /tmp/tat2_re_tools/ghidra_door/logs/freshclosure08_inv2.txt ok=2 fail=0`;
  script summary `decompOk=2 decompFail=0 distinctFuncs=2 budget=12`. Decompiled exactly the two
  named new candidates: `FUN_144f0f500` (struct registration lazy stub, size 47, len 234) and
  `FUN_1447bae30` (FOV lerp helper, size 139, len 574). NOTE, recorded honestly: the stdout log
  shows two pre-existing compile errors from an unrelated stale `scripts/Fresh08.java` on the
  script path ("error: cannot find symbol … getAddress … skipping …/Fresh08.java") — harmless
  (that script was skipped, `Closure08Turret2.java` ran unaffected, exit 0, both target bodies
  decompiled). No compile errors in `Closure08Turret2.java` itself (compiled cleanly
  `javac … -d scripts scripts/Closure08Turret2.java`, exit 0).
- **No new full analysis:** every invocation this closure used `-noanalysis -readOnly` against the
  shared prior-analysis project `/tmp/tat2_re_tools/ghidra_door/project/DoorProject.gpr`; no
  analysis was run or saved. TURBINE HALT now binds with zero remaining permitted runs.
  Nothing was injected, rebuilt, or written to the exe/project.
- **Write scope compliance:** sole tracked-file write this pass is
  `docs/re_validation/_fresh_closure_08.md` (this file). Scratch writes were confined to
  `/tmp/tat2_re_tools/ghidra_door/scripts/Closure08Turret2.java` (+ compiled `.class` sibling) and
  `/tmp/tat2_re_tools/ghidra_door/logs/freshclosure08_inv2.txt` /
  `freshclosure08_inv2_stdout.log`. Zero `make`/Godot/gate runs; zero game-code edits.
- **Godot citations live-verified this pass** via `sed`/`grep -n` reads (not paraphrased):
  `security_turret.gd:144` (starts_on default), `:133/:139/:140` (swivel fields), `:241-242`
  (difficulty interval/alarm), `:265` (`_difficultyToSwivelSettingsMap` consume), `:294`
  (fail-closed warning), `:545`/`:1005-1011` (NS_SecurityTurret VFX requests);
  `pressure_plate.gd:235/:240/:289/:296`; `thief_character.gd:157` (dead
  `CAMERA_FOV_SPRINT`), `:2527/:2528/:2530` (ramp), `:3513` (scramble PORT_DECISION).

## Summary line

30 tickets: 14 RESOLVED-prescribed · 4 PARTIAL · 12 TERMINAL-STILL_UNVERIFIED = 30 (unchanged by this
closure; two existence legs anchored as corroborations, zero value legs upgraded, F08-04 anchoring closed
negatively). Invocations this closure: inv1 (exit 0, 14 s, ok=20/fail=1) + inv2 (exit 0, 5.969 s, ok=2/fail=0);
both `-noanalysis -readOnly` on the shared DoorProject; no new full analysis; TURBINE HALT exhausted.
