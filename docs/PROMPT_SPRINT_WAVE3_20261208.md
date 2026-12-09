# TAT-2 Sprint Wave-3 — Orchestrator Prompt (2026-12-08)

Paste the fenced block below into a fresh session. The goal message lives in
`docs/GOAL_SPRINT_WAVE3_20261208.md` (< 4000 characters, references this file).

## Inputs this prompt is built from

- `docs/reports/bughunt-evidence-20261208.md` — 35 claims, 22 CONFIRMED, 6 P1s
  (re-verified live on `main` at `00c1e58b` before this prompt was written).
- `docs/reports/sprint-wave3-plan-20261208.md` — issue triage + lane plan.
- `GOALS.md` G1–G10 (post-#412 body-carry correction), `AGENTS.md` rules.
- Live gate floors: re-read `tools/gate_ratchet.json`; do not trust prose.

## Verified base state (checked live on 2026-12-08)

- PR #411 MERGED; `origin/main` = `00c1e58b`.
- Floors: compile 343/0, run_tests 427/0, manifest 205/167/38/0,
  string 397/292 (invented ceiling 112), niagara 3695/3695/107/37, e2e 311/311.
- P1 claims re-verified in code at `00c1e58b`:
  - `thief_character.gd::_is_carrying()` true when `GameState.carried_loot` is
    non-empty; `_use_dash`/`_do_dodge` early-return on it.
  - `_tick_wire_crank` refunds `+1` grapple after `_crank_elapsed >= dur`;
    `can_crank` is true grounded when cooldown>0 or charges<max.
  - 3 guildhall `BP_Detector_LightBeam_C_17/_18/_20` are
    `{require:true, source:null, edges:0}` with 8 actions each.
  - 4 device files coerce null power `require` to `true` (alarm_eye,
    noise_alarm, pressure_plate, security_beam); turret/ward coerce to `false`;
    vault ignores power. Census: alarm 181, noise 136 null-require.
  - `security_turret.gd:806` fires a per-shot cyan arc while the file itself
    records `fire_vfx.binding="unplaced"` and KF053 cyan = guard baton.
  - `game_state.gd` 480 s endgame fallback is sourceless but reachable only when
    both authored sources are missing.

---

```text
TAT-2 Sprint Wave-3 — adversarial remediation + bounded parity lanes.

BASE: branch from origin/main at 00c1e58b (PR #411 merged). Read AGENTS.md first,
then GOALS.md, then docs/PROMPT_SPRINT_WAVE3_20261208.md (this spec),
docs/reports/bughunt-evidence-20261208.md and
docs/reports/sprint-wave3-plan-20261208.md. Re-read tools/gate_ratchet.json live —
never trust floor prose (today: compile 343, run_tests 427, manifest 205/167/38/0,
string 397/292/<=112, niagara 3695, e2e 311/311).

STANCE: broken until proven live. Every fix needs fail-pre evidence (a regression
test or probe that fails on pre-fix code) and pass-post evidence. Parser truth over
invention: extracted values flow verbatim; anything port-chosen is tagged
PORT_DECISION/EXPANSION with a cite. No test weakening, no NOSONAR, no skips.
Never edit game/ while a Godot process runs; one headless job at a time.

SCOPE — four file-disjoint lanes + one serial lane. Lanes run targeted checks only
(make check-fast + their affected suites); NO run_final_gates.sh, NO GPU captures,
NO normalize (orchestrator-owned). Never wrap a gate runner in an outer flock.

LANE A — traversal + carry gating (branch feat/w3-traversal)
  Owned: game/src/player/thief_character.gd, game/src/core/level_loader.gd,
         game/tests/test_w1a_zipwire_crank.gd, game/tests/probe_zip_release.gd,
         game/tests/probe_wire_crank_curve.gd,
         game/tests/probe_stairs_headroom.gd (new),
         game/tests/test_carry_gating.gd (new)
  Fix 1 (P1, H1-1): _is_carrying() (thief_character.gd:3933-3939) ORs
    carried_prop with GameState.carried_loot, so ANY pickup blocks dash
    (_use_dash :3952) and dodge (:3985) for the rest of the heist. Authored
    large-carry is slow-not-blocked (loot_inventory.gd carry_speed_multiplier
    0.6 / carry_climb_multiplier 0.3). Gate dash/dodge on carried_prop only;
    keep large-carry penalties. Fail-pre: bag with one loot entry, no prop ->
    dash must fire.
  Fix 2 (P1, H1-4): grounded crank mints a grapple charge. can_crank (:1694) is
    true grounded when cooldown>0 or charges<max; _tick_wire_crank (:2387-2389)
    refunds +1 on any path. Refund only when is_wire_hanging (cable travel).
    Fail-pre: no anchor, hold primary 6 s -> charges unchanged.
  Fix 3 (#254 remainder): Guildhall stairs invisible ceiling — authored
    SM_sf2_bush_03 QueryOnly boxes over SM_StairsCity6x2m (FIDELITY_GAPS #254).
    New probe_stairs_headroom.gd: >=1.82 m capsule clearance over stair runs, no
    layer-1 QueryOnly shapes inside stair volumes. If the root-cause fix needs
    files outside this set (sight masks, AI, physics layers), STOP, record
    measurements, Refs #254 — do not sprawl. Map-table needs no change; do not
    regress _spawn_map_table_miniatures.
  Done: all three fail-pre->pass-post; lane check-fast green.

LANE B — devices power + turret VFX (branch feat/w3-devices)
  Owned: game/src/devices/security_beam.gd, alarm_eye.gd, noise_alarm.gd,
         pressure_plate.gd, security_turret.gd,
         game/tests/test_devices_power_defaults.gd (new),
         game/tests/test_wave2_fix_c_turret_devices.gd
  Fix 1 (P1, H4-F1 + report section 6.3): one power policy port-wide. Authored
    CDO truth: detectors (LightBeam/Plate) author _requirePowerToTrigger=true;
    turret and vault author _requirePowerSource=false; alarm_eye/noise_alarm
    CDOs author NO flag. Current 4 files coerce null->true (alarm_eye.gd:133,
    noise_alarm.gd:49, pressure_plate.gd:86, security_beam.gd:95), turret/ward
    null->false, vault ignores power. Adopt "only explicit require=true gates;
    null is ungated" for every consumer family, pin it in a comment + the new
    suite, and record the census (alarm 181, noise 136 null->ungated). Do NOT
    change authored true. Fail-pre: unpowered alarm_eye/noise_alarm with null
    require must still detect.
  Fix 2 (P1, H2-1): 3 guildhall beams BP_Detector_LightBeam_C_17/_18/_20 are
    {require:true, source:null, edges:0} with 8 wake targets each ->
    can_trigger() false forever (security_beam.gd:94-98, :262-263). First search
    extracted data for the intended source (detector graph/action lists). If none
    exists: do NOT invent a source id — record the data gap in a test + tracking
    issue, and keep authored require=true semantics. Allow fail-open with a
    PORT_DECISION only if a KF090 frame proves those exact foyer beams live.
  Fix 3 (P1, H2-2): per-shot cyan electric arc is invented (security_turret.gd:806;
    :42 admits fire_vfx binding="unplaced" and KF053 cyan = guard baton). KEEP the
    KF051-authored yellow-white muzzle flash; remove or gate the arc behind a
    documented PORT_DECISION default-off. Fail-pre: turret shot emits no cyan arc;
    flash still fires.
  Done: 3 fixes fail-pre->pass-post; lane check-fast + device suites green.

LANE C — crank gem capture-repro (#225) (branch feat/w3-hud-gem)
  Owned: game/src/ui/hud.gd, game/src/stealth/light_probe.gd,
         game/tests/test_hud_gem_compass.gd, game/tests/probe_crank_gem.gd (new)
  Repro FIRST, fix only if reproduced: P5 measured gem lit=0.002 and prompt
  clipping (hud.gd:5171-5202 gem path, :2275-2285 prompt layout,
  light_probe.gd:151-152). Build probe_crank_gem.gd reproducing the conditions
  headlessly. If not reproducible -> report not-verified, change no HUD code.
  If reproduced -> minimal fix + pins; all strings via UIStrings on one source
  line (ratchet invented <=112).
  Done: probe verdict (reproduced+fixed OR not-verified) + affected suites green.

LANE D — Niagara slice (#279) + ability-gap probe (#276) (branch feat/w3-vfx-abilities)
  Owned: game/src/core/vfx/niagara_library.gd, sprite_tokens.gd,
         niagara_params.gd (only if needed), game/src/core/level_niagara.gdshader,
         game/tests/test_r1_niagara_status.gd, game/tests/probe_niagara.gd,
         tools/parse_gameplay.py, game/src/core/game_data.gd,
         game/tests/probe_abilities_gap.gd (new)   [<=8 files: drop the optional one]
  Slice: honour at most 2 non-sprite renderer kinds end-to-end (suggest mesh,
    then ribbon). light/decal/component stay out of scope with their recorded
    RENDERER_FALLBACK reasons. The niagara probe floor 3695/3695/107/37 must not
    drop; niagara_fallback_<kind> census must stay exact. NO new invented VFX.
  Probe: probe_abilities_gap.gd enumerates 58 missing / 4 invented abilities
    strictly from extracted truth (AbilitySet_Player_Tools.json,
    DT_GearMetadata.json) vs generated player_tools.json vs runtime registry.
    Reconcile the 4 invented tools only (PORT_DECISION cite or removal where
    extracted truth forbids). No new ability implementations this wave.
  Producer rule: if parse_gameplay.py changes, the ORCHESTRATOR runs
    make normalize + audit-refresh-stamps on the main checkout (never in a
    symlinked worktree); lane reports the exact producer list.
  Done: slice honoured + fallback census exact + probe pinned; lane check-fast green.

SERIAL LANE — orchestrator only (no worker edits)
  1. H3-2 (P1): sourceless 480 s endgame fallback (game_state.gd:628-633,
     mission_controller.gd:164). Keep behaviour, tag PORT_DECISION with the
     QG/ladder precedence cite, warn once, and pin the precedence order in a
     test. Do not invent a new window value.
  2. H3-8: settings default "windowed" (settings_ui.gd:295) vs save default
     "windowed_fullscreen" (save_system.gd:478) — align to the save default.
  3. Verify-close #81: run make check-fast + tools/godot --headless --path game
     --script res://tests/test_m2_player.gd (uncapped; expect M2 22/22,
     M2_SUMMARY: fails=0) and attach tails. Verify-close #258: run
     res://tests/test_loader_hardening_258.gd (expect checks=17 fails=0) +
     make check-fast. Close with evidence, no code change.
  4. File the bug-hunt report's NEW issues (23 items) deduped against live #s —
     P1s and P2s now, P3s if time; do not file #412, human-capture items, or
     H4-F9/#282 duplicates.
  5. Own game/tests/run_tests.gd registration, docs/**, gate_ratchet.json,
     audit_baseline.json, build/qa/**.
  6. Pre-merge: exactly ONE serial build/qa/run_final_gates.sh at merged HEAD
     (no outer flock), then build/qa/poststamp_gate_ratchet.sh +
     python3 tools/check_gate_ratchet.py --require-logs. Floors must not drop.

PR LINKAGE
  Closes #81, Closes #258 (verify-close evidence).
  Closes #254 only if the stairs headroom probe proves the fix end-to-end;
  otherwise Refs #254 with the measured remainder.
  Refs #225, #276, #279 (bounded slices — never Closes on a slice).
  Closes any NEW P1 issue the lane actually fixes, cited in the body.

NON-GOALS (do not touch)
  Body-carry implementation (#412 — evidence first, Refs only).
  Lighting remeasurement (#284), Cleanout capture (#13) and reference coverage
  (#285) — GPU/owner-blocked. Upstream watches (#87/#88). Bulk #277 playback,
  bulk #278 timelines, full #279 honouring, #276 ability batches, #262 axes,
  #264 payloads, #282 caller replay. The PARTIAL bug-hunt items (H1-2, H1-3,
  H2-3, H3-1, H3-3..H3-7, H4-F7) are not defects — do not "fix" them.

REPORTING (per lane, single reply)
  commit SHA; per-fix root cause + file:line + fail-pre output + pass-post output;
  exact files touched; PORT_DECISIONs; deferred items (explicitly not verified);
  producer list if any; lane check-fast tail. Orchestrator then commits the
  integration branch, runs the single 72-gate suite, updates docs/FIDELITY_GAPS.md
  + HANDOFF_NEXT_AGENT.md + a wave report with verbatim output, opens the PR, and
  re-checks review threads to zero before merge.
```

---

## Why this differs from `sprint-wave3-plan-20261208.md`

1. **Base commit** — the plan pins `5187690d` with PR #411 OPEN; it is merged at
   `00c1e58b`. Lanes branch from `origin/main`.
2. **P1 ownership** — the plan's four lanes covered #254/#225/#279/#276 only.
   The bug-hunt P1s now have owners: H1-1/H1-4 -> Lane A, H2-1/H2-2/H4-F1 ->
   Lane B (new), H3-2/H3-8 -> serial lane.
3. **H2-2 precision** — the authored KF051 muzzle flash is kept; only the
   invented cyan arc is removed/gated.
4. **H4-F1 breadth** — one policy for every consumer family ("only explicit
   `require=true` gates"), not just the 317 alarm/noise records.
5. **H2-1** — source ids are never invented; the gap is recorded, with fail-open
   permitted only on KF090 frame proof.
6. **Producer/normalize** — pinned to the orchestrator on the main checkout.
