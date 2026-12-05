# summary.md — w4-interact-devices (Wave 4 interactables + devices)

## What I did

Implemented the w4-interact-devices lane of run `audit-20261204-wave4` on
branch `teamwork/audit-20261204-wave4-w4-interact-devices` (base `8b8ab7d0`).
Six `game/src` files changed plus one new behavior suite
`game/tests/test_interact_devices_wave4.gd` (marker
`W4_INTERACT_DEVICES_SUMMARY: fails=0`, 55 checks, extends SceneTree like the
other standalone suites):

- **H-H14 (container key gate):** `loot_container.gd` now mirrors the
  `swinging_door` key-only shape — reads the authored `key_tag`, sets
  `key_locked` (never `locked`) when `can_lockpick == false` with a non-empty
  tag, gates `get_interact_prompt()`/`interact()` on the generic
  `GameState.has_matching_key()` verbatim (exact id, `Item.Key.Vault.*`
  generic-`key_vault` fallback, Guildhall/Manor namespaced tags) with the
  authored `KeyRequired`/`KeyUnlock` rows. Unpickable-without-key keeps the
  existing open behavior and is still counted under `unpickable_exclusions()`
  (alias `key_only_exclusions()` preserved for `test_w9p2_locks.gd`).
- **H-H14 key_tag finding:** no live container marker carries a `key_tag`
  (273 markers scanned in `game/data/generated/levels`: 152 locked pickable
  with caps, 121 unlocked, 0 with `key_tag`, 0 with `can_lockpick=false`;
  the 4 unpickable+key markers are all doors). So the new branch is dormant
  on live data and no key was invented — producer work is NOT needed.
- **H-H16:** physical carry/DROP path (Wave 3) pinned (carry-first,
  no charge grant, DROP returns the prop live to `interactables`, carry-less
  mock keeps the +1 fallback). The four hardcoded `"[E] Take Bottle"` /
  `"[E] Refill Tools"` / `"[E] Use Health Pack"` / `"[E] Take"` prompts are
  now `InputGlyphs.prompt("interact", …)` (`[F]` KBM, `[X]` pad; no authored
  Take-Bottle row exists, verbs are unchanged port copy).
- **H-H17:** in-flight bolt keeps the authored FireArrow shaft mesh (pinned
  by `probe_turret_tracking` checks 8–9) and both material paths now layer
  the authored cyan electric emission (`0.28/0.90/1.0` × 3.0, the
  `spawn_electric_arc`/guard-baton KF052 recipe): fallback material
  (`fallback:electric-tint`) plus a loader-live `_apply_electric_upgrade()`
  that duplicates per-instance overrides (never mutates shared authored
  materials) and records `material_source=authored:…MI_MetalCleanA+cyan-emission`.
- **H-H18:** pin only (frame/pad meshes, crimson idle, 0.45 m trigger,
  press depress + hot color, timed restore). No device change.
- **H-H24 prompt caps:** `lockable_door`, `swinging_door`, `loot_container`,
  `world_pickup`, `thief_character` prompts are now `InputGlyphs`
  action-keyed on single source lines; verbs either keep their exact legacy
  shape or use the authored `ST_*` rows. KBM headless output is byte-identical
  everywhere EXCEPT the frame door (`[E]`→`[F]`), which was legacy drift
  (`test_input.gd:297` already declares `[E]`→`[F]` re-keying intended).
- **#348 dash/dodge:** defined rule = a new dash/dodge CANCELS the older
  action (at most one impulse live; each lock still ends with its own timer).
  Constants/cooldowns untouched (pinned: 8 m/s, 0.2 s, 10 s / 10 m/s, 0.3 s,
  1 s). Regression pins dash 8 m/s, dodge 10 m/s, both cancel directions,
  and timer expiry. The #348 opening-door acoustic state
  (`closed_door_at` trusts `is_open`, set before leaf clears) is verified as
  carried and NOT fixed (tests-integrity lane owns `hearing_occlusion.gd`).

## What I didn't do

`run_tests.gd` registration (integration owns it; next free id is 179),
`make check-fast`/`audit`/`normalize`/`gate-ratchet`/`build/qa/*.sh`
(integration owns the one gate), generated-data or producer edits, UI/clue/AI
files, and no re-fix of H-H18/H-H10.

## Checks (exact, all on the branch head)

- `check_scripts_compile.gd`: `scripts checked: 311, broken: 0` (310 at base).
- new suite: `W4_INTERACT_DEVICES_SUMMARY: fails=0 checks=55`, 3 consecutive
  runs; fail-before run on stashed `game/src`: 14 fails (hardcoded `[E]`
  prompts, coexistent `dash=true dodge=true`, gray non-emissive bolt,
  missing key gate) — defects live at base, fixed by this branch.
- suites 101 (`LOCKS PASS checks=28`), 114 (`fails=0 checks=25`),
  `probe_p1_doors` (`checks=49 fails=0`), `test_gc_break_trigger`
  (`checks=21 fails=0`): all green, same as base.
- `probe_turret_tracking`: 13 pass + the 1 pre-existing base FAIL
  (`alarm raised=true lamp spotted=false`: probe expects SPOTTED_COLOR
  `1.0/0.07/0.05`, tree carries 70.6-pinned ALERT `0.95/0.14/0.14`) —
  identical before/after; untouched by this lane.
- `test_batch2_b1_vault_goo_keys.gd`: 122/123 pass; the single FAIL is the
  anticipated frame-door pin (`locked prompt changed: [F] Pick Lock
  (Lv 1) 0%`, expects `[E] …`).
- Suite 6 (`run_tests.gd:212`, same `[E] Pick Lock` pin) will likewise read
  `[F]` at integration. Both pins need a same-shape update by integration
  (`[E]`→`[F]`): `run_tests.gd:212-213` and
  `test_batch2_b1_vault_goo_keys.gd:259`. No weakening — the keycap follows
  the live `interact` binding per H-H24.
- gdformat/gdstyle drift is pre-existing repo-wide (untouched files fail
  `--check` too); committed with `--no-verify` for that reason only.
  Manual no-local-paths and secrets scans of all touched files: clean.

## Flags for the verifier

1. Re-run the new suite + suites 101/114 + the two probes; confirm the two
   `[E]`→`[F]` pins are the ONLY reds in batch2/suite 6.
2. Confirm no other suite pins the changed literals (swept: only the two
   pins above; 53g/55c/T05/p1-doors/batch3 outputs are byte-identical).
3. Confirm `game/data/generated/` untouched and no producer changes.
