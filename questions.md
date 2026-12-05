# questions.md — w4-tests-integrity (audit-20261204-wave4)

## Q1 (cross-lane dependency, NOT blocking this lane's commit): M2 private-method removal needs public API on another lane's files

`test_m2_player.gd` still drives 20+ private ticks directly (`_try_spider_grapple`,
`_begin/_tick/_end_wire_crank` incl. test-only `force_holding=true`, 9× `_tick_wall_climb`,
`_use_smoke_bomb`, `_update_smoke_trajectory`, `_tick_sustained_systems` ×2,
`_tp_crank_body_skel`, `_tp_takedown_atk_start/_stop`, `_tick_shock` ×2,
`_on_sap_armed` ×2 incl. stale-seq `(-999, Vector3.ZERO)`,
`_on_failsafe_timeout`, `_on_body_entered`).

What this lane did (owned files only, all assertions intact, suite green):
- Header pin: no `--fixed-fps` dependency (H-C06 verified live: no literal in
  the suite or runners; wall-clock settle gate; `run_final_gates.sh` note).
- `player.call("_update_fp_anim_state")` → `await process_frame` (`_process`
  calls it every frame in production; M2.3 checks unchanged, green).
- `player.call("_physics_process", 0.1)` → two real physics frames (hang-hold
  path identical; M2.5b release assertions unchanged, green).

What remains needs `thief_character.gd` / `smoke_projectile.gd` (owned by
`w4-interact-devices`, not this lane — editing would collide):
- `_tick_wire_crank(delta, force_holding=true)` and the stale-seq
  `_on_sap_armed(-999, …)` have NO production equivalent (production passes
  `force_holding=false`; the stale seq is timer-internal). Input simulation
  (`primary_action` hold + real frames) can cover grapple/crank/wall-climb/
  smoke qualitatively but cannot reproduce the exact-tick assertions
  (`is_equal_approx` stamina/shock/crank values) without weakening them —
  forbidden. Options for the Sentinel: (a) interact-devices lane adds a
  documented test seam (public wrappers or an input-faithful driver), then a
  follow-up swaps the calls; (b) explicitly carry the remainder with an issue.
- No assertion was weakened, skipped, or deleted; `M2_SUMMARY: fails=0` holds
  on the current head (verbatim output in summary.md).
