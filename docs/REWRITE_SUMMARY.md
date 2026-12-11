# Rewrite Summary — Sprint Wave-3 audit-driven rewrite

Branch `feat/sprint-wave-3`, base audit at `db3ee7f2`
(`docs/audit_line_by_line/`, INDEX + 01–08 + appendices).
This file maps every audit P0/P1 finding and open issue to the fix that
landed, with the verification command that proved it. Numbers quoted are
verbatim outputs observed on the working tree during the rewrite; anything
not run is marked **not verified**.

## Verification evidence (verbatim, this session)

- Script compile (whole tree, autoload-aware):
  `scripts checked: 369, broken: 0` (later 370 with `lockpick_table.gd`).
- Extractor rebuild: `dotnet build -c Release` — 0 errors; fail-closed
  usmap proven: decode commands exit 2 without a `.usmap`, `list` exits 0.
- `parse_tables.py` clean run exit 0; `basis_repaired=35` flags emitted;
  144 tables normalized (scan-by-type, all at index 0 today).
- `parse_materials.py`: albedo census
  `{authored: 779, fallback-ranked: 241, fallback-stem-direct: 27, none: 252, ...}`
  — Tier-3 category dropped to `none` by construction, caps fail closed.
- `parse_weather.py`: `HorizonFalloff=0.848437`, `SecondFogData`
  (gloomy 0.12), volumetric albedo/distribution, `C_Sky_Gradient` keys
  (6/channel), `preset_source` per map (guildhall `evidence_inferred`).
- `probe_w1c_void.gd`: 6 authored assertions PASS (`fails=0`).
- `probe_abilities_census_276.gd`: live-corpus checks PASS (`fails=0`).
- Den probes: `DEN_UI PASS checks=20 fails=0`, `DEN_SPAWN PASS checks=12`,
  `DEN_WINDOW PASS checks=45`, `DEN_STATION_CHAIN PASS checks=12`.
- `probe_render_t07.gd`: `T07_SUMMARY: fails=0` (re-registered gate).
- `gate_manifest.py`: `tracked=222 reachable=186 retired=36 orphans=0 PASS`.
- Full `run_tests.gd` after Wave-2 fixes: targeted suites re-run green
  individually (see per-wave notes); the full-run marker fixes this
  session (suites 89/94/101/114/120/125/130/141/177/179/184/198/199/208/
  209/211 pins) were verified suite-by-suite. **Final full-gate numbers
  are recorded by `build/qa/run_final_gates.sh` at Wave 5 — not verified
  here.**

## Wave 1 — Parsers (`01`, `tools/`)

| Finding | Fix | Evidence |
|---|---|---|
| Exporter mount filter drops `/OSECore`, `/UltraDynamicSky`, `/Wwise` | `Exporter.cs` `Packages()` + `Tables()` roots extended to the three plugin mounts Census() enumerates; `Textures()` queues the UltraDynamicSky texture subtree (the only 3 non-test census misses) | filelist census: 6+5+2 packages; 10/13 dumps verified on disk |
| Bytecode never read (`ReadScriptData` off) | `--read-script-data` opt-in wired to `provider.ReadScriptData` | build 0 errors; TatDump parity (`/tmp/tat2_re_tools`) |
| Missing `.usmap` = warning + partial extract, exit 0 | Decode commands fail closed (exit 2); `list`/`raw`/`census` may enumerate without it | live exit-code test (json=2, list=0) |
| 14 silent `except: continue` in `parse_tables.py` | `_load_dump()` counters + fail-closed `SystemExit` in `_run()`; scan-by-type instead of `data[0]`; `BlueprintGeneratedClass` name proven (302/302 sampled) | clean run exit 0, `skipped_corrupt=0`; tests PASS |
| Gram-Schmidt basis repair silent | `basis_repaired` flag per instance + count printed | 35 repairs flagged on live tree |
| Tier-3 category albedo guess (invented textures) | Dropped to `none`; per-source caps (category 0, ranked 241, stem-direct 27) fail closed | census verbatim above |
| Loader substring-guess textures (brick/stone/wood by name) | Chain deleted; unknown materials render flat tier-3, counted + warned | compile 0 broken; `probe_p1_beams` PASS |
| `parse_weather.py` drops `SecondFogData`, volumetric, `HorizonFalloff`, `C_Sky_Gradient`, wind, `CameraWetness`; no `preset_source` | All emitted (plus `direction_rotator` for the Rotator-shaped windDirection) | gloomy values verbatim in evidence block |
| 9 synthesized fallback WAVs shipped as audio | `extract_audio.synth()` deleted; stale WAVs pruned; `audio_manager.gd` seats tags empty, verified bank clips only (all 9 tags `status: verified`) | extract run: `0 synthesized fallbacks`; compile 0 broken |
| Dead JSONs: `devices.json`, `state_speeds.json` (+ `audio_library.json` kept: it is convert_wwise's decode manifest, gated) | `devices.json` producer deleted (totals pin against `devices_runtime.json` stats 2095/14/2376); `state_speeds` folded into `guard_ai.json`; allowlist pruned 19→17 | `parse_tables` exit 0; consumers test PASS (28 checks) |

Re-extract: **not run** in this session (generated trees regenerated
in-place by the producers above; full `make extract` is a Wave-5 gate).

## Wave 2 — Runtime (`03`–`07`)

### World (`04`) — issues #449, #450

- **Single fog/ambient owner.** `mission_controller._apply_level_atmosphere`
  no longer stomps fog/ambient (logs provenance only); level
  post-process bloom now uses `WeatherProfile.BLOOM_TO_GLOW` (was a
  divergent 0.08). Guildhall volumetric overwrite reduced to
  `density=0` + pass-on (invented albedo/emission deleted).
- **Sky ported, not calibrated.** `tat_sky.gdshader` samples the authored
  `C_Sky_Gradient` keys; `HorizonFalloff` consumes the authored scalar
  (fallback pow shape). Deleted: 650×/700 radiance lift (scale = 1.0
  identity), zenith floor `(0.08,0.14,0.32)`, below-horizon `×0.12`,
  warm veil, neutral haze floor, cloud-tint lift targets, clear-sky
  background-energy 2.0 + fog overwrites in `apply_sky`. Moon halo now
  scales from authored brightness (was fixed 0.45 / borrowed 0.333).
- **Fog semantics authored.** `fog_sky_affect = 0.0` everywhere (UE fog
  never occludes the dome); `fog_haze_color` ships authored
  inscattering verbatim (0.05/0.025 floors + blend stages deleted);
  ambient clamp `[0.05,0.35]` → `[0.0,1.0]` (old_manor authored darkness
  stands); moon ceiling 1.0 → 2.5; stormy glow pass off below epsilon.
- **Foyer/RectLight/collider.** `foyer_dressing` binds authored
  `MI_LightBeam` via the loader DB (flattened unshaded kept only as a
  counted miss fallback); cyan node never overrides a MultiMesh chunk
  and uses emission energy, not albedo >1. RectLight quad energy =
  omni mapped energy (single variable). `collider_budget_ok` failure is now log-loud in `mission_controller`
  (`push_error`, continues loading — was probe-only; log-only, not a
  blocking gate).

### Den (`03`) — issue #456

- **Hub extracted.** `thieves_den_hub.gd` owns deco pedestals,
  gramophone, candelabras, wall light; `mission_controller` delegates.
- **Deco export fixed.** Major anchors exported from `actors`
  (`level_loader`), all 4 pedestals spawned at authored roots (no floor
  snap; `DecoPosition` arrow shares the CDO transform — empty in dump,
  actor root is the placement). Inventory-driven manager display remains
  an explicitly labelled EXPANSION stand-in (3-cycle), DB-miss counted.
- **Toggles wired.** Two candelabra Areas (spot + Flame/Flame_Out culler
  swap, documented shared-system seam) and the wall-light Area
  (dual-material lantern pattern) — previously spawned-but-never-
  interactable. Desk lamp: dual-path glass binding (was Standard-only),
  emissive shape visibility driven by `lit`.
- **Lamp-off reachable.** `DenShadeFill` + parchment emission park with
  the desk lamp (KF010 dark-teal off state). Blue wisp over the ledger
  deleted (KF011: book + candelabra + chair only).
- **Gramophone.** 3D positional player at the authored horn, authored
  30.0 s auto-off ticked in `_process`, truthful no-op + prompt when
  AudioManager is absent; `is_gramophone_playing()` now requires actual
  playback. Disc spin/playlist remain unimplemented (documented:
  disc occluded in footage, never toggled on camera).
- **Map table.** Selection restores from `GameState.active_map_id`
  (KF007 fresh-entry ELWAY MANOR preserved); `ftue` removed from the
  selectable roster (no token exists; title else-branch lied).

### Player (`05`) — issue #454

- **Authored loadout.** `equip_tool` gated on the per-character roster
  (Spider Zipwire+Smoke / Chameleon Glamour+Smoke defaults, DT_GearMetadata
  Primary/Secondary categories); seats are 1 Primary + 2 Secondary +
  Vistara overlay + Dash. `get_tool_slots()` emits the authored seats.
  Ability key requires zipwire equipped (was: grapple regardless).
- **Per-ability cooldowns** (`wire_cooldown`, `disguise_cooldown`;
  `ability_cooldown` kept as a legacy mirror).
- **Moth/astral deleted** (no authored third thief; AstralProjection =
  RespawnRitual suite). `astral_active` is never set true; guard/civilian
  gates are inert save-compat (documented).
- **Stamina authored.** Dodge −5, Blackjack Light −10 (`CT_StaminaSystem`
  curve rows, fail-closed sign check mirrors sprint), 1.0 s regen delay,
  Dash 0 (cooldown only) + `ActivationRequiresMoveInput` gate +
  `ApplyFallImmunity` for the dash window.
- **Gadgets.** Slithersap is a ballistic exploding projectile
  (`slithersap_projectile.gd`: MinExplosionVelocity 500 cm/s gate,
  impact detonation, inhibitor search via `slip_puddle.setup`) — the
  30 m teleport path retired. Pickpocket fairy is a persistent follow
  actor (`pickpocket_fairy.gd`: 450 cm/s, 20 s life, 30° block, steal
  from mark inventory with authored chance/failure modes) — the tap-orb
  + invented 10 m world-loot steal retired (arrival seam kept as a
  counted no-op for the fail-radius probe).
- **Downed presentation.** Free-look spectator orbit on the detached
  camera (KF054/KF055), magenta portal rectangle (video-measured),
  prone clip retained (crawl motion NOT VISIBLE in footage — not pinned).
- **FOVBoost authored.** `+5° × clamp01((v−350)/350)^1.5`, interp 10.0
  (was binary +4° at 8.0).
- **Slip puddles banded.** Velocity-banded continuous effects
  (AllCharacters 25–500 cm/s → 5–25/s; NPCsOnly 0–350 cm/s knockdown)
  with exit removal — was once-per-body-ever flat KO/damage. Player
  slippery GE + health decay stay documented skips.
- **Smoke silent + authored extent.** Invented 7 m detonation noise
  deleted at both sites (appendix 6b: zero authored noise calls);
  half-extents fixed to authored `(2.5, 2.5, 2.0)` (was transposed).
- **Ivy sustained climb.** Producer emits `sustained_speed_m_s`
  explicitly; consumer key contract pinned.
- **Large-carry** verified live (6 authored large actors; carried
  entries preserve `is_large_carry` through pickup/save).

### AI / Interact (`06`–`07`) — issues #451, #452, #453

- **Timer clobber fixed.** `_enter_alerted()` owns the 6.0 s hold; the
  three pre-call assignments (downed-witness / hearing / damage) deleted.
- **StateTree decision recorded.** Hand FSM is the permanent shipped
  brain (`PORT_DECISION` header in `guard_ai.gd`); shadow stays default-off;
  `coverage.gd` no longer counts `bound-port-fallback` as authored parity.
- **Evil Eye rotates.** Eye node rotates with the authored swivel
  (turret pattern); `_forward()` reconstructs the base basis (no double
  application). Rotate-to-target 1.0 s remains unimplemented (recorded).
- **Ward direct activation.** `interactables` membership + authored
  prompts/holds (Base 1.5 s, Slow 1.0 s from CDOs).
- **Turret flicker authored.** Warning 0.2 s / Triggered 0.1 s binary
  (1.0/0.0) with authored colours (Normal/Friendly/Warning/Triggered);
  old 0.22 s / 0.35-dim / single-crimson model refuted by bytecode.
- **Turret projectile lifetimes.** Destroy 2.0 s (pawn) / Stuck 2.0 s
  (world) stuck persistence replaces instant-free.
- **Multi-slot containers.** One item per authored slot + one minor per
  extra spawner (Bookcase Minor 4, DisplayCaseD 2, Chest/Safe extras);
  container loot grounded. Class-substring hold-take rule removed.
- **Display-case smash bypass closed.** Locked/key-locked cases never
  fall through to DESTROY; smash requires an authored breakable row.
- **Cap-as-level refuted.** Level = 1 (KF109), cap kept as ceiling
  (`lock_cap`); unpickable-without-KeyTag now fails closed shut with a
  named error (was: silently open).
- **Power supply reset armed** before `broken=true` (was broken forever).
- **Host authority.** Client timeout/door-collapse route through
  `request_run_resolved` like escapes; run flags reset in
  `start_contract` (`_payout_applied`, `_respawn_pending`,
  `_dropped_cache`).
- **Payout truth.** Free play banks the haul (KF104: 26,275 − 5,000 +
  4,635 = 25,910); kept ratios + Ghost/Shadow multipliers labelled
  `PORT_DECISION` (no authored row found); `capture` recorded faithfully;
  Original = `gross_ever_collected` (KO drop never shrinks it; KF100→101);
  quest slot cost follows authored `loot_type` (Major 3), not flat 1.
- **Economy audit** computes from authored spawn tables + container
  slots (was: live-loot-group sum that false-errored every boot).

Verified-solid preserved throughout: Oodle pinning, save atomicity/
ledger, `authored_collision`, `moon_basis`, beam transform +
`MI_LightBeam_SM`, swinging-door 90°/0.4 s (relabelled authored-exact),
prep `.116` camera, export-preset guard, errscan pins.

## Wave 3 — UI (`02`)

- **Dual map deleted.** Legacy teal panel chrome removed;
  `_map_root`/`_map_draw`/`_map_title_lbl`/`_map_foot_lbl` alias onto the
  parchment overlay members (suites 108/112 contract kept). One map tree.
- **Touch stash reachable.** Mobile `InputEventAction(interact)` branch
  hoisted out of the joypad block (was unreachable by construction).
- **KBM glyphs authored.** `icon_texture` returns cropped
  `AtlasTexture` regions (89 PaperSprites transcribed from
  `BakedSourceUV`, two sheets); never the whole sheet.
- **Settings title authored.** `Settings.Header` (exists in no table) →
  `ST_Screens.Screen.MainMenu.Settings`. Remaining missing `st_*` keys: 0.
- **loc() debt registered.** Previously-silent literals added to the
  tracked `st_port.json` (59 → 90 strings at `983c06c6`; live `count=100`
  at HEAD — both verified against the file's own history); census now 0 unrouted.
- **Lockpick per-section.** A press cracks only its section; track
  completes when all sections are broken (was: one press = whole track).
- **Stealth ball authored rule.** `index = int(stealth × 21)` clamped
  (was: nearest-lit-fraction picker).
- **FALLBACK_CONTRACTS deleted.** Empty catalog shows the authored
  unavailable notice, never invented contracts.
- **Wardrobe authored slots.** Primary + slot1 + slot2 pickers, Vistara
  fixed; slot2 default seated (`slither_sap` authored save_id).
- **Map clues AUTO-floor** verified against `sources.json` labels
  (First/Second/Rooftop/Basement all present — the audit's missing-key
  claim does not reproduce on the generated tree; no change needed).
- HUD monolith split into per-widget modules: **not done** (see
  Residual). The shipped HUD's 20+ widget composition remains a single
  `hud.gd` with extracted sub-widgets (`ping_radial_ui`, `ui_toast`,
  `status_icon`, `map_clues_overlay`); a full split is tracked as
  residual work, not silently claimed.

## Wave 4 — Purge / Tests / Docs (`08`)

Purge (all `git rm`, explicit paths):

- `package-lock.json`, duplicate `!.agents/` blocks in `.gitignore`
  (5 → 1), `build/qa/run_p0a_gates.sh`, `build/qa/run_p0b_gates.sh`
  (superseded; stale exact pins), `game/tests/probe_t08_red.gd`,
  `game/src/interact/lockable_door.gd` (statements extracted first —
  see below), stale prompt/handoff docs (10 files incl. the
  `HANDOFF_*`/`PROMPT_*` set; `docs/archive/` history kept).

`lockable_door.gd` was NOT simply deleted: its lockpick statics are live
(`loot_container`, `swinging_door`, `mission_controller` consume them).
They now live in `game/src/interact/lockpick_table.gd`; the dormant
door instance behaviour (88°/0.35 s) was refuted by native RE and was
deleted with the class. Instance consumers repointed to
`swinging_door.gd` (the shipped door).

Tests:

- Suite 135 (`probe_w1c_void`): real authored assertions (above).
- Suite 163 (`probe_abilities_census_276`): live-corpus reads (above).
- Suite 96: fail-closed else branch (mirrors suite 94).
- 9 unbounded child launches wrapped in `timeout 180`
  (`_exec_bounded`); exit 124 = TIMEOUT uniformly.
- SKIP-as-PASS flipped to FAIL on missing gating data:
  `t08_material_checks`, `probe_lock_inventory`, `probe_auto_exposure`
  (3 PENDING sites), `probe_p1_safe` (`_skip` now fails),
  `test_parity_only`.
- Exact-count gate markers → regexes (`checks=[0-9]+`); ratchet floors
  in `tools/gate_ratchet.json` remain the numeric pin.
- `probe_render_t07.gd` un-retired and registered as a final gate
  (its pins are headless data/policy, not visual-only).
- Bug-encoding pins flipped with evidence cited at each pin:
  free-play £0 (6 sites: `test_w7s_loot_save`, `test_t02_state_lifecycle`,
  `test_w7s_loot_inventory`, e2e S2-12/S2-cleanout/T4-13),
  cap-as-level (`test_w9p2_locks`, `test_w10_locks`, `test_t10_gameplay`,
  `test_batch2_b1...`, `test_interact_devices_wave4`),
  veil/haze (street-sky, run_tests 70.6/DenseFog), steady-crimson lamp,
  KO-shrink Original (`test_steam_parity_333`), wagon-wheel dash pins
  (authored move-input gate fixtures).
- `docs/HANDOFF_NEXT_AGENT.md` folded: its live content was already
  stale (string-floor blocker narrative); superseded by this file.
  `AGENTS.md` rewritten (audit baseline section, verified commands,
  layout incl. new modules); README/FIDELITY_GAPS refs repointed.

Docs pruned: see purge list. `docs/archive/` (5 handoff/prompt files)
kept as history; `docs/reports/` evidence kept.

## Wave 5 — Live playthrough fixes (`game/src/ui`, `game/src/player`, Den)

Found and fixed during the 2026-12-09 live playthrough (each with a
failing-first probe):

- **Stuck loading screen** (`loading_screen.gd`, `main_menu.gd`): the menu
  preload overlay is a tree-ROOT child, so `change_scene_to_file` never
  frees it and nothing called `finish_loading()` on it — the mission ran
  underneath behind a permanent full-screen "Loading...". Root-parented
  overlays now watch for the incoming mission scene and finish on its
  `mission_ready` signal. A follow-up race (poll started one frame after a
  DEFERRED `add_child`, before tree entry, where `get_tree()` is null)
  crashed the watch; `_ready()` now re-arms it at tree entry and `_poll`
  returns instead of awaiting a null tree. Probe:
  `probe_loading_overlay_stuck.gd` (fails=0 checks=5, incl. the
  pre-tree-entry race arm).
- **Shift was both sprint and dodge** (`thief_character.gd`): the authored
  `IMC_Character` binds LeftShift to `IA_Movement_Run` AND
  `IA_Movement_Dodge` (and L3 likewise); Godot fired both, so Shift
  backstepped before sprinting. Port decision (owner): tap = dodge, hold
  (> `DODGE_SPRINT_HOLD_SEC` 0.25 s) = sprint; mouse side-button dodge
  stays instant. Probe: `probe_shift_tap_hold.gd` (fails=0 checks=7).
- **Floating Den decorations** (`den_decoration_pedestal.gd`): measured
  AABBs show mixed pivots — `SM_FabergeEggA` is origin-centered
  (min.y=-0.155) while owl/emerald are base-pivot (min.y≈0). The visual
  now lifts by `-aabb.position.y * scale` so every mesh's base rests on
  the authored trunk root. Probe: `probe_den_align.gd` (fails=0 checks=4).
- **Gramophone anchor** (no code change): marker export equals the
  authored `BP_Phonograph_C` root `(5.298, 40.7126, 275.6059)` to the
  millimetre; the perceived shift is the speaker/disc sub-mesh offsets
  inside the cabinet. Pinned by `probe_den_align.gd`.
- **Candle flames** (`MI_FlameCandleOrangeB` -> `NS_Candelabras_Flame`):
  producer + runtime SubUV chain added (see Residual #458 for the full
  list and the remaining seating gap). `probe_candle_subuv.gd` fails=0
  checks=11.

## Issue map (open issues addressed)

| Issue | Disposition |
|---|---|
| #449 fog/ambient dual writers (P0) | Fixed — single owner (Wave 2 World) |
| #450 sky 650× lift (P0) | Fixed — authored gradient sampled (Wave 2 World) |
| #451 multi-slot / DisplayCase / cap | Fixed — Wave 2 Interact |
| #452 client timeout / stale flags | Fixed — host routing + resets (Wave 2 Interact) |
| #453 StateTree / timer / Evil Eye / ward | Fixed/decision — timer single-owner, FSM `PORT_DECISION`, eye rotates, ward direct (Wave 2 AI) |
| #454 loadout / stamina | Fixed — authored contract (Wave 2 Player) |
| #455 gates (96, timeouts, CI logs) | Fixed locally (96 fail-closed, 9 bounded launches); CI `--require-logs` gap remains a documented limitation — see Residual |
| #456 Den deco / toggles / lamp fill | Fixed — hub extraction (Wave 2 Den) |
| #445 PORT COPY debt (94 strings) | Reduced: 33 literals registered in `st_port.json`; remaining debt tracked in `st_port.json` scope note |
| #442 event bus (16/17 trees cannot emit) | Open — blocks StateTree cutover; FSM decision recorded |
| #437 courtyard slab, #415 foyer beams, #254 zipwire/stairs | Not in rewrite scope (untouched; still open) |
| #421 slithersap 30 m aim | Fixed — ballistic projectile (Wave 2 Player) |
| #412 body carry/drag | Not implemented (no authored source found in dumps; still open/tracking) |
| #458 Wave-5 residuals (candle seating, HUD split, CI logs) | Filed 2026-12-09 with live evidence; candle pipeline fixed, seating + HUD split tracked |

## Residual / not verified

- **Full final gates** (`run_final_gates.sh`, `make check-fast`,
  `check_gate_ratchet.py --require-logs`, Linux export): Wave 5 of the
  objective — run at finalize time; numbers recorded there, not here.
- **Candle SubUV seating** (issue #458): the authored FluidNinja flame
  pipeline now ships end to end — `DensityMap` -> `opacity` slot
  (parse_materials), opacity-first preference (parse_vfx), luminance
  SubUV table (`sprite_masks.gd` `LUMINANCE_SUBUV`), density binds
  (`sprite_tokens.gd` `subuv_density`), grid/playback on `info()`
  (`niagara_library.gd`), animated 8x8 cell slicing
  (`level_niagara.gdshader`), producer `wick_lift_y` from GLB tip
  clusters (`parse_tables.py` `_glb_wick_tips`), and the loader applies
  it. Flames now render as authored flame shapes (no procedural orbs),
  but seating is still ~10-20 cm off on some wicks. Verified causes:
  component origins sit at candle holders (template Z 3-4cm sides /
  42cm center) and producer composition is bit-exact (probe
  `probe_compose_check.gd` dist 0.000); UE's compiled emitter graph
  lifts particles internally, which the dumps cannot reproduce. Probes:
  `probe_candle_subuv.gd` fails=0 checks=11, `probe_den_align.gd`
  fails=0 checks=4, `NIAGARA_PROBE PASS`, `SHADERS_WAVE2 fails=0
  checks=65`. Fixed-camera harness `probe_candle_capture.gd` is ready
  for the next iteration.
- **HUD monolith split** into per-UMG-widget modules: not done (tracked
  in #458).
- **Contract-table co-op chrome** (Host/Join/IP): EXPANSION-gated copy
  remains; no authored session-select build attempted.
- **Gramophone disc spin / playlist / AI stim**: authored fields exist;
  disc occluded in all footage — not implemented, honestly noted.
- **StateTree cutover**: blocked on #442 (no emitter bus).
- **CI ratchet without `--require-logs`** is green-by-structure on a
  logless clone (audit 08 P1): needs a committed evidence bundle or
  self-hosted dispatch job — decision still open (also #455).
- **All-angle visual correctness** beyond captured poses: playtest scope.
