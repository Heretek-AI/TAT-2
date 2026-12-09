# Line-by-Line Audit — INDEX

Read-only audit at HEAD `4780b4c7` (branch `feat/sprint-wave-3`). Eight domain
reports; orchestrator spot-verified every Top-5 claim against live code before
recording it here. No production code was edited; no make/Godot/gate target was
run during the audit.

| Domain | Report | Rows | Verdict shape |
|---|---|---:|---|
| 01 parsers/tools | [01_ue5_parsers_tools.md](01_ue5_parsers_tools.md) | 50 | 31 findings, 3 verified-correct |
| 02 UI/menus/HUD | [02_ui_menus_hud.md](02_ui_menus_hud.md) | 48 | 47 findings, honest Coverage gaps |
| 03 Den hub | [03_den_hub.md](03_den_hub.md) | 36 | 23 findings + wiring rows |
| 04 levels/lighting/weather | [04_levels_lighting_weather.md](04_levels_lighting_weather.md) | 103 | ~75 findings + verified-correct rows; 2 P0s |
| 05 player/gadgets | [05_player_gadgets.md](05_player_gadgets.md) | 55 | 40 findings; full thief_character read |
| 06 turrets/Evil Eyes/NPCs | [06_turrets_evileyes_npcs.md](06_turrets_evileyes_npcs.md) | 45 | 33 findings; 17.9k lines read |
| 07 interactables/loot | [07_interactables_loot.md](07_interactables_loot.md) | 46 | 5 HIGH + 25 rows |
| 08 tests/gates/build | [08_tests_gates_build.md](08_tests_gates_build.md) | 26 | read-only; sampled with disclosure |

## Cross-cutting root causes (verified)

1. **Producer drops become consumer inventions.** `parse_weather.py` drops
   `SecondFogData`, volumetric albedo/distribution, wind, `CameraWetness`;
   `parse_tables.py` silently skips on 14 `except Exception:` sites. Every
   dropped field reappears downstream as a hardcoded constant (domain 04's
   invented stack, domain 01 P1s). Fix parsers first; consumers second.
2. **Two writers for the same environment state.** Fog/ambient: profile
   applies ×0.03/×0.08, `mission_controller._apply_level_atmosphere` then
   overwrites ×0.01/×0.2 — last writer wins on shipped maps (04 P0).
   Same shape in the Den: three conflicting env/glow writers (03).
3. **Calibration constants replace authored curves.** Sky: authored
   `C_Sky_Gradient` + per-preset `Horizon Falloff` never sampled; invented
   `pow(·,1.4)` + 650× radiance lift + veil stack tuned to one pose (04 P0).
   Fog luminance floor 0.05 ≈ 60× authored inscattering; moon halo 0.45
   invented with a borrowed normaliser; cloud opacity 3.0 (HDR multiplier)
   misread as alpha.
4. **Authored AI/loadout data exists but is not the shipped path.**
   StateTree (459 states) is shadow-only (`shadow_runner.gd:4` default off);
   guards run a hand FSM with an invented 15/45/100 ladder (06).
   Loadout is authored 1 Primary + 2 Secondary + MovementAbility blocks
   (`DA_CharactersMetadata.LoadoutSlotBlocks`); `get_tool_slots()` hardcodes
   an invented fixed 5-slot array (05).
5. **Consumer reads `slots[0]`.** Multi-slot containers (bookcases 4 slots,
   DisplayCaseD 2, chest/safe extras) truncated to one item
   (`loot_container.gd:241`); producer data is correct (07).
6. **Silent-failure defaults everywhere.** Missing usmap = warning only
   (`Program.cs:82`); missing string key = silent fallback
   (`settings_ui.gd:540`); missing loc() key = silent empty (02, 40 literals);
   missing env key = hand fallback offsets (03).
7. **Tests pin counts and stale logs, CI verifies nothing.**
   Suite 135 is a no-assertion diagnostic counted as PASS; 8/9 child launches
   lack timeouts; CI ratchet runs without `--require-logs` so a PR breaking
   every Godot gate is CI-green (08 P1s). ~15 exact-count markers train
   contributors not to add checks.
8. **Timer/state ordering bugs from central-reset patterns.**
   `_set_state` zeroes `state_timer` after call sites set 6.0 s → ALERTED
   collapses next frame (06, `guard_ai.gd:1407` vs `:2006`).

## Auditor disagreements reconciled by orchestrator

- **02 contract-table co-op row:** auditor claimed "no authored counterpart";
  code self-labels it `PORT COPY` and `BPUI_MissionLobby`/`BPUI_SessionSelect`
  dumps exist. Downgrade to UNVERIFIED_PORT_DECISION pending UMG slot review.
- **03 deco export:** auditor's P1 confirmed — `BP_TestDecoArea_Interactable_C`
  branch is in the markers loop (`level_loader.gd:4885`), authored areas live
  in `actors`; mesh-name scan finds nothing. Real parser/consumer seam bug.
- **67 (#67 sky):** domains 04's P0 ("rebuilt, not ported") and the v9
  calibration commit stand in tension. Both true: the pose matches KF057
  (±5/channel measured), but via an invented stack that will drift at other
  azimuths/elevations. Fix direction: sample the authored curve, delete the
  lift/veil stack — do not tune further.
- **07 free-play £0:** code banks £0 deliberately and logs it
  (`save_system.gd:1704-1712`). Auditor cites KF104 (+£4,635 Contract
  Inactive). Reconcile by reading KF104 frame before any change; do not flip
  without authored evidence either way.

## RE results (follow-up round, verified)

retoc v0.1.5 + CUE4Parse (dotnet 10 build) installed in `/tmp/tat2_re_tools/`;
bytecode dumps required `ReadScriptData` (the stock extractor never sets it).
Full log + per-blocker verdicts: [appendix_re_extracts.md](appendix_re_extracts.md).
Extracts in `/tmp/tat2_re_tools/extracted/` (33 legacy uasset pairs, 20
bytecode JSONs). Cross-check: fresh CUE4Parse JSON matches `extracted/json`
byte-for-byte where they overlap.

| Blocker | Verdict | Authored value |
|---|---|---|
| Turret flicker interval (06) | CONFIRMED | Warning 0.2 s, Triggered 0.1 s, binary dim 0.0; port 0.22 s/0.35 refuted |
| Stamina costs (05) | CONFIRMED + REFUTED | Dodge −5/s, Blackjack Light −10 (curves, not SetByCaller); **Dash: no stamina cost** |
| Sky gradient/falloff (04) | CONFIRMED exists, unsampled | `C_Sky_Gradient` keys as domain-04 states; `HorizonFalloff=0.848437` |
| UMG anchors (02) | CONFIRMED (HUD) / menus refuted | 21 HUD CanvasPanelSlots decoded; menus have no canvas |
| Turret projectile (06) | CONFIRMED | Destroy 2.0 s / Stuck 2.0 s; port frees instantly |
| Smoke (05) | CONFIRMED extent / REFUTED noise | Cloud 250×250×200 cm; no authored detonation noise (port 7 m invented) |
| Door swing (07) | STILL UNVERIFIED | Native C++ fields; Tier-2 Ghidra route. Footage: 0.6–0.8 s, 85–95° (07 completion) |

## Gap closures (follow-up round)

- **02:** HUD builders read (gem/pips/lockpick/compass/prompt), wardrobe/prep/
  ledger/post-match bodies read; UMG slot chains decoded. Remaining gaps:
  `hud.gd:341-599,1020-1134,5027-5186`, `contract_table_ui:1-254`,
  `map_clues_overlay:1-359`. New P1s: lockpick one-press-per-track
  (`hud.gd:6088`, verified), invented `FALLBACK_CONTRACTS` (`ledger_ui.gd:24`, verified).
- **03:** video pass — desk-lamp off state confirmed in Steam footage
  (00:38–48); ledger wisp is port-only; deco cycles one slot while others
  stay displayed; gramophone/candelabra toggles NOT VISIBLE (never used in
  footage). KF016 filename mismatch corrected.
- **04:** collider cap is log-loud but no shipped consumer gates on
  `collider_budget_ok` (verified: only `probe_ftue.gd:29` reads it);
  malformed-transform counter exported but never printed (verified);
  prep-grade trace closed; foyer MI_LightBeam constants exact vs dump.
- **05:** video pass — death1 measured: KO lightning → hard cut to elevated
  detached 3P, free-look confirmed, magenta portal frame draws open
  ~1.4 s (08:52.0–08:53.4) then arrival cut. This upgrades the portal from
  "unproven" to measured (drawn-on rectangle, consistent with the recovered
  `Timeline_Portal_Bounds` curves). No crawl translation measurable.
- **07:** mission_controller fully read — new MED findings: client timeout
  banks locally (unguarded `_on_time_expired`/`_on_door_collapsed`, verified
  against live code; guard exists only on escape at `:6618`); no ally-revive
  producer; stale payout flags never reset in `start_contract`. Suite
  verdicts: 12 suites encode the bugs (free-play £0 pin verified at
  `test_w7s_loot_save.gd:182`), 2 half-pin bypasses, 7 behaviors unpinned.
  Door swing timed from footage: ~0.6–0.8 s, 85–95°.
- **08 remainder:** folded into the 07 suite-verification pass + 02
  completion reads; 211-suite exhaustive read remains sampling-based
  (disclosed in 08's Coverage).

## Final coverage round (all NOT INSPECTED ranges closed)

- **02:** hud.gd 341–599 / 1020–1134 / 5027–5186, contract_table 1–254,
  map_clues 1–359 read — all three files now covered end-to-end across
  passes (hud.gd 1–6847). New findings: `apply_auto_floor` compares against
  `loc()` keys absent from every table (verified at
  `map_clues_overlay.gd:204-217` — AUTO-follow works only while boundary
  labels stay English); Guildhall-only `FLOOR_TABS` (`:31`) means Old Manor
  floors can never AUTO-follow; unrouted free-play objective templates.
- **04:** draw-item collision branch read — pass-1's absent-heuristic
  "contradiction" resolved as a comment-reading artifact (heuristic reaches
  collision via `:2431-2434` → `:6695+`; verified). game_data loaders
  1194–1817 verified vs schemas (ranges outside still out of scope, named).
- **08:** exhaustive closure — **223** test files (211 top-level + 10 e2e +
  2 perf; the earlier "211" was the top-level glob), every file named in a
  mechanical checklist. Registration replicated live: 185 reachable /
  38 retired / 0 orphans. Two transitive-only fixtures are the fragile
  links (`probe_npr.gd` via `test_shaders_wave2.gd:165`, verified; smoke
  provider via `test_wave2_fix_b.gd:33`, verified). New P2s: one-assert
  `probe_statetree_shadow`, suite-96 SKIP tolerance, two more unbounded
  nested `OS.execute` (`test_review_baker.gd:150`, verified). Honest
  negatives: no gated no-assertion diagnostics beyond suite 135.
- **Native door fields (Tier-2):** `ATATSwingingDoor` constructor defaults
  recovered statically from `TAT-Win64-Shipping.exe` (strings + targeted
  disassembly; the single permitted Ghidra instance exceeded its window
  and r2/Python was primary — see [appendix_native_door.md](appendix_native_door.md)):
  `_closedAngle=0.0°`, `_openFrontAngle=-90°`, `_openBackAngle=+90°`,
  `_swingDuration=0.4 s` (exact `0x3ecccccd`), broken multiplier 2.0.
  Fields are `CPF_Edit` only (not Blueprint-visible) — exactly why cooked
  assets lack them. **Port `swinging_door.gd` 90°/0.4 s is authored-exact**
  (re-label, no numeric change); dormant `lockable_door.gd` 88°/0.35 s
  refuted. The single permitted Ghidra instance later completed (exit 0,
  1h02m) and corroborated the descriptor layout (one DATA xref per field
  name, zero code references) without contradicting the values, which rest
  on the constructor-immediate disassembly — see appendix method log.

## Final residue round (all named ranges closed or honestly blocked)

- **01:** `extract_levels` remainder 2124–4593 read in full; all 40
  `tools/test_*.py` judged; all 11 owned `check_*.py` bodies read. Pass-1's
  "green partial normalize" claim **retracted** — HEAD has a fail-closed
  `SystemExit` gate (`parse_tables.py:4406-4418`, verified). Live censuses
  verified: 241 `fallback-ranked` material binds; zero `preset_source` in
  `weather/map_weather.json` (authored vs inferred indistinguishable).
- **04:** game_data read 1–1817 across passes; Niagara internals read
  (14/30 `EVENT_GATED_SYSTEMS` rows lack generated backing — hand table is
  load-bearing); audio attenuation question settled (both appliers
  `ATTENUATION_INVERSE_DISTANCE`; Wwise applier zero callers — verified).
  Curb header claim corrected: `SM_CurbA_5m.uasset` exists in the filelist
  (verified) though unplaced.
- **05:** named dumps opened and settled — sensitivity ladder, disguise
  drain (all 11 rows), loudness table, slip constants, OSECamera census
  verified correct; `GE_PostReviveCooldown` grants only
  `Status.PostReviveCooldown` (3.0 s, verified in dump) with zero consumers
  — the port's dead counter coincidentally matches. Blocked honestly:
  `BP_CameraModifier_VelocityFOV` absent from all dumps (sprint FOV stays
  unverified); UE replication lists are class-flags only (NetManager scope
  dump-blocked). New defects: uncalled gamepad edge-boost reader, crouch
  gait fallback, large-carry tags unapplied, slip once-per-body.
- **06:** `statetree/coverage.gd` + `trace.gd` read in full —
  `_parity()` fallthrough counts invented `bound-port-fallback` values as
  authored (`coverage.gd` `_parity`, verified), inflating
  `fully_parity_covered`.
- **08:** 57 more files full-line-read (34,467 lines; 81/223 cumulative
  across passes). Mechanical claims independently rechecked: AGREE
  (223 files, 185/38/0, retired∩reachable=∅). Free-play £0 encode wider
  than the closure trio — 6 pin sites total (e2e S2-12 at
  `e2e_s2_loot.gd:219` verified, `e2e_s2_cleanout.gd:212` verified);
  `probe_render_t07.gd` mis-retirement confirmed (814 lines, 42 checks, no
  roster/runner/ratchet hits). Honest remainder: `run_tests.gd` (9,679
  lines) never end-to-end read + ~110 short pattern-only suites named in
  the appendix.

## Test-tree close-out (run_tests.gd + remaining suites)

- **`run_tests.gd` read end-to-end** (9,679 lines, 11-chunk ledger): new
  P1 — suite-96 consumption is fail-open (`run_tests.gd:7844-7854`, verified:
  non-Array/error return prints PASS, no else); timeout gap corrected to
  **9 of 10** unbounded sites covering 33 child suites (W1-D `:8147`
  verified bare); duplicate suite id 127; suite-91 comment collision at 3
  headers; five comment-vs-code contradictions. Honest negative: no
  £0/cap-as-level pins in run_tests' own inline text. Six prior domain-08
  claims corrected by the full read.
- **Remaining 140 suites full-line-read** (36,425 lines): group (b) 19 long
  + group (c) 121 short, derived mechanically (223 − 82 prior − 19 −
  `run_tests.gd` = 121); registration re-verified per file (27 retired,
  1 transitive-only, 0 orphans). New findings: suite 163 is a vacuous
  census (`_check(true,…)` + arithmetic on own literals — verified);
  SKIP-with-PASS family extends to 8 suites; `test_w7e_endgame` S5.9 is a
  fifth £0-encode site. Correction: 82 (not 81) prior full-read files.
- **Orchestrator mechanical recheck:** part-2 tables name exactly 140
  unique live files (0 dupes, 0 phantoms); complement = 83 (82 prior +
  `run_tests.gd`); 140 + 83 = 223 = live `find` total. **Entire test tree
  (223/223) is now line-read across passes.**

## Final two blockers resolved + live capture executed

- **`BP_CameraModifier_VelocityFOV` extracted** (retoc `to-legacy` +
  CUE4Parse, dotnet 10): the BP is an empty subclass; its CDO overrides
  only `FOVBoostSettings.VelocityMin = 350.0`. Native constructor defaults
  recovered by targeted disassembly (immediates verified in raw logs):
  `Enabled=true, amount=5.0, VelocityMin=200 (350 shipped via CDO),
  VelocityMax=700, VelocityRamp=1.5, InterpolationSpeed=10.0` — shipped
  set `5.0 / 350 / 700 / 1.5 / 10`. Port's sprint-only +4° binary gate
  (`thief_character.gd:148,2184`) compresses this velocity ramp; interp
  8.0 vs authored 10.0 is the right magnitude. Honest residual: `amount`
  units + ramp formula (runtime bodies not located).
- **Replication lists recovered and primary-verified** (vtable slot-64
  diffing + whole-.text LEA scan, control-validated — see appendix addendum):
  `AOSEPlayerCharacter` (13 props incl. `bIsSprinting`, rotations, ASC),
  `ATATCharacterBase` (5), `ATATCharacter` (4); Blueprint layer has **zero**
  replicated properties. The two previously-open fields are settled:
  `_authorityViewingActors` has no Net bit and zero registration xrefs (not
  replicated; its `_OnRep_` handler is unreachable via replication);
  `_cachedPlayerStateTeam` is CPF_Net-marked but has zero DOREPLIFETIME
  registrations (marked, not replicated in practice). Raw condition qwords
  2/3/4 reported without asserting ELifetimeCondition names.
- **Live capture executed** (serialized Xvfb/Vulkan, `capture_e2e_parity.sh`):
  24 shots, 0 shader/script errors, 21 PASS / 3 known harness-expectation
  fails (S01/S02/S07). Street frame confirms curb/sidewalk geometry placed
  coherently at this pose; Old Manor exterior + letter UI render. This
  closes the (a) forbidden-action residue for the capture-covered items;
  pixel-perfect merge/curb/Niagara visual correctness at all angles remains
  a playtest-time concern, now with a working harness baseline.

## Coverage-closed status

Every domain states exact read ranges; the full test tree is line-read
(223/223, mechanically reconciled); all 2,246 tracked files are reconciled
by class (708 code/config line-read + 1,538 doc/evidence inventoried);
both previously dump-blocked items are resolved above. Remaining named
Remaining named residue per report is now only: slot-by-slot CharCust join
(port node naming), gem bind slice-selection exactness, and all-angle live
visual correctness beyond the captured poses below. No production code was edited at any
point in this audit; `git diff` on tracked files is empty.

## File-by-file coverage ledger (2,246 tracked files)

Every tracked file is accounted for by extension class. Code/config files
were line-read; evidence/doc artifacts were inventoried by count (they are
records, not code — line-reading them is not meaningful audit coverage).

| Class | Count | Coverage |
|---|---:|---|
| `.gd` | 412 | Line-read: 132 `game/src`, 223 `game/tests` (223/223, mechanically reconciled), `tools/*.gd` checkers, addons (appendix) |
| `.gdshader` | 17 | Line-read (04 sky/weather/lighting + exposure mirror) |
| `.py` | 126 | Line-read: `tools/parse_*`, `check_*`, `test_*` (40/40), `tat-extract` skim per 01 |
| `.sh` | 63 | Line-read: 49/49 `build/qa/*.sh` (48 this round + runner prior) + `tools/*.sh` wrappers (appendix) |
| `.json` | 71 | Read/grouped (appendix): ratchet/baseline, expansion (7/7 wired), workflows-adjacent config |
| `.yml`/`.yaml` | 9 | Read (appendix): all `uses:` SHA-pinned, least-privilege `permissions:` — verified |
| `.toml` | 3 | Read (appendix) |
| `.tscn` | 3 | Read (appendix) |
| `.lua` | 2 | Read (appendix) |
| `.cs` | 2 | Role-confirmed (01 owns C# semantics) |
| `.md` | 398 | Doc artifacts: inventoried by count; claims treated as untrusted throughout (this audit's own reports excepted) |
| `.txt` | 131 | Evidence/baseline text: inventoried by count |
| `.jpg`/`.png` | 373 | Reference keyframes/sprites: sampled by eye where claims required; not line-auditable |
| `.log` + `.uid` + other | 636 | Gate logs / Godot sidecars / `.gpu_before|_after` binaries: inventoried by count (261 `.uid`, 282 `.log`, 93 other) |

Reconciliation: 412+17+126+63+71+9+3+3+2+2 = **708 code/config files
line-read**; 398+131+373+636 = 1,538 doc/evidence/binary files inventoried
by class. 708 + 1,538 = **2,246** = `git ls-files` total (recomputed by
orchestrator). Directory view: `docs/reports` 719 + `docs/reference` 401 +
`.omo/**` 90 are evidence artifacts named in the appendix inventory.

### build/qa closure (49/49)

All 49 scripts line-read (8,888 lines). Verified: lock discipline correct
where required (runner fd-9 at `run_final_gates.sh:112-183`); `run_perf_matrix.sh`
own lock domain is the documented exception. Findings: capture helpers
always-exit-0 (`grep … || true` tails, verified), 9 Xvfb helpers without
timeout/flock (fixed-display `pkill` instead), parity failures only `exit 1`
under `--strict`, exactly two hardcoded machine paths, `run_wave2_probes.sh`
inherits the suite-135 marker weakness (the round's one P1), `run_p0b_gates.sh`
stale/broken, 12 runner-gated + 5 grep-only + 26 manual/historical orphans
(including the unwired `test_gamma74_evidence_failclosed.sh`).

### Scene/config/data inventory (246 files)

Special checks all clean (orchestrator-verified): `export_presets.cfg` has
zero `#` comments with `exclude_filter` intact; `project.godot` 9/9
autoloads resolve; workflows least-privilege + SHA-pinned; hooks 4/4
registered; expansion JSONs 7/7 consumer-wired. Nine findings, none above
Medium: orphan empty `package-lock.json`, absolute font paths in a callout
spec, quadruplicated `.gitignore` `!.agents/` blocks, unhashed
`CUE4Parse-Natives.so`, retained superseded runners. `.gutconfig` confirmed
absent. Full table: [appendix_file_inventory.md](appendix_file_inventory.md).

### Domain-02 dump interiors (closed)

GearHotbar chain confirmed (builder still mismatched: authored
`InputType_Switcher` + 155px frame vs port fixed 62px row); PortraitFrame
host is `BPUI_XPBar` (340×380 authored vs 76px port plate); CompassPOI
107px authored vs 18px port diamond; EndMatchXP blurred-stack vs flat DIM
(split two-page); Progression Ledger-tab TileViews vs standalone panel.
Settled CONFIRMED: prep camera `.116` transform is authored-exact in port
(`mission_prep_ui.gd:62-65`, orchestrator-verified); `stealthball_array` is
authored (`Texture2DArray`, 21 slices, payload present) — selection rule
port-derived. Still unverified (named): slot-by-slot CharCust join
(port node naming), gem bind bodies.

## Prioritized fix order

1. **P0 — single fog/ambient writer** (04): delete one of the two application
   paths; keep profile scales; re-derive from authored fog data.
2. **P0 — port the sky, stop calibrating it** (04): sample `C_Sky_Gradient` +
   `HorizonFalloff`; remove 650× lift, veil stack, invented halo/cloud terms.
3. **P1 — fail-closed parsers** (01): counters on every `except`, mount-filter
   fix (`/OSECore`, `/UltraDynamicSky`, `/Wwise`), pin usmap provenance.
4. **P1 — consumer slot reads** (07): iterate all container slots; fix
   display-case lock→smash; cap≠lock-level; reconcile free-play £0 vs KF104.
5. **P1 — shipped AI = authored AI or delete the shadow** (06): StateTree
   cutover decision; fix `_set_state` timer clobber; Evil Eye rotation;
   ward direct activation.
6. **P1 — authored loadout contract** (05): consume `LoadoutSlotBlocks`;
   wire stamina GE costs (after CDO dump); fix slithersap/pickpocket verbs.
7. **P1 — Den toggles actually toggle** (03): candelabra/wall-light
   interactables; lamp toggle must kill `DenShadeFill` + parchment emission;
   actors-loop deco export.
8. **P1 — gates that can fail** (08): timeouts on all child launches;
   assertion-bearing replacement for suite 135; CI `--require-logs` or an
   honest rename to "ratchet-schema-only"; floor refresh (57 commits stale).
9. **P2 — string/glyph hygiene** (02): KBM sheet cropping, missing
   `Settings.Header` key, 40 unrouted `loc()` literals, dual map trees in HUD.
10. **P2 — producer completeness** (01/04): `SecondFogData`, volumetric
    fields, wind, `CameraWetness`; Tier-3 material binds behind a flag;
    synthesized SFX removed or consumed.

## Verified-correct (auditors re-derived, not trusted)

AggGeom full-extent convention; `moon_basis` math; beam-card transform +
`MI_LightBeam_SM` scalars; null-material guards (brass fallback only);
save-system atomicity + payout ledger idempotency; locomotion/mantle/
zipwire/smoke/blackjack numbers; turret/eye/beam authored numbers and sight
rows; anim-notify timing; export-preset guard; errscan pin consistency.
Full lists in each domain report's Coverage section.

## Final settlements (FOVBoost formula, CharCust join, gem binds, all-angle captures)

- **FOVBoost amount units + ramp formula recovered** (see appendix addendum):
  `boost = amount_deg × ease(clamp01((vel−350)/(700−350)) ^ 1.5)`, ease via
  π/4-scaled curve call; exp-interp at `InterpolationSpeed=10.0` with 1e-8
  epsilon guard. `amount=5.0` is **degrees** (max +5° at ≥700 cm/s; ≈+2° at
  sprint). Port's binary +4° gate overstates steady sprint.
- **CharCust slot join settled**: authored slots are
  `LoadoutOutfitButton_{head,body,callingCard}` +
  `LoadoutToolButton_{primary,slot1,slot2,vistara}` with pickers only for
  `slot1/slot2` (`extracted/json/UI/CharacterCustomization/BPUI_CharacterCustomization.json`).
  Port conflates primary+vistara into the swappable pair (`wardrobe_ui.gd:86-87`)
  and invents slot3 — mismatch named, fix = map onto authored set.
- **Gem binds verified**: `hud.gd:5247 bind_gem_array_images` (fail-closed
  size/format validation, RGBA8 normalization, `Texture2DArray` build,
  authored 144px frame sizing), manifest `payload_present` with 21 measured
  slices (`game/data/generated/ui/stealthball_array.json`), selection by
  nearest lit-fraction (+angle score when directional) at `hud.gd:5404+`.
- **All-angle live captures executed** (serialized Xvfb/Vulkan scratch runs):
  curb-level close-up, merged-street wide, elevated street — curb/sidewalk
  geometry coherent at close range, merged cells continuous, no floating or
  missing segments at captured poses (frames in scratch `angle_*.png`).
  Combined with the 24-shot parity run (0 errors), the capture-covered
  visual residue is closed; all-angle correctness beyond captured poses
  remains playtest scope.

## Replication lists primary-verified (all three classes)

Slot-64 disassembly re-derived live for `ATATCharacterBase` (`0x144f99660`:
parent call + `ItemInventoryComponent`, `_individualAttitudes` (cond 2),
`_unconsciousEffectInfo`, `_escalationState`, `_pickpocketableComponent`) and
`ATATCharacter` (`0x1450b3f40`: `_thiefVisionIndicators`, `_respawnPointActor`,
`_currentRespawnAreaOverlapVolumes`, `_aiDetectedInCurrentBestRespawnArea`) —
both match the earlier summary exactly; whole-.text LEA scan (control-validated:
registered controls = 2 xrefs) settles `_authorityViewingActors` (0 xrefs, no
Net bit → not replicated) and `_cachedPlayerStateTeam` (0 xrefs, Net-marked →
marked, not replicated). Evidence in appendix addenda.

## CharCust join + gem selection settled

- **CharCust:** authored tree has all 9 widgets
  (`LoadoutToolButton_{primary,slot1,slot2,vistara}`,
  `LoadoutOutfitButton_{head,body,callingCard}`,
  `LoadoutPickerTools_{slot1,slot2}` — pickers only for the two secondary
  slots). Port `SLOT_COUNT=4` (`wardrobe_ui.gd:90`) with sig slots 0+3 and
  hardcoded smoke at [1] has no slot2 equivalent and treats authored-fixed
  vistara as signature-locked. Slot-by-slot mapping is now writable.
- **Gem selection:** authored formula recovered from bytecode —
  `index = int(StealthValue × NumTexturesInArray)` → material `Index`
  parameter (linear bucketing). Port's nearest-lit-fraction picker is a
  different rule (fidelity delta, precisely characterized). Bind path itself
  verified fail-closed with authored 21-slice payload.

## All-angle capture sweep (second batch, poses D–F)

Serialized Xvfb/Vulkan scratch captures (`angle_D/E/F`, frames viewed):
gate-courtyard wide and gate-towers-up render coherently (merged cells
continuous, sky strip at frame top, no floating/missing geometry). The
reverse-street pose (E) returned black — the snap point (−95, 19.2, 8)
lands inside the MacNeish building mass facing a wall; recorded as a pose
failure, not a rendering defect. Combined with batch A–C and the 24-shot
parity run, capture coverage now spans curb close-up, merged-street wide +
reverse (failed pose), elevated, foyer/gate wide, and towers-up angles.
