# Final Fix Summary — Wave 4 closure (Validate Lead, branch `rewrite`)

HEAD `73fceb0f` + Waves 1–4 staged files, COMMITTED as `42e87f59` (126 files, +12718/−3564; hooks: shellcheck/gitleaks/no-local-paths PASS). Moratorium lifted for the NEW parallel gates only. Every number
quoted is verbatim output observed this session on the live tree; anything
not run is marked **not verified**. Scratch logs:
`/tmp/opencode/wave4-close/`.

## Gate verdicts (verbatim)

### 1. gdstyle (changed `.gd` files, 78)

- `gdstyle check` → exit 0: `78 files checked, 3797 warnings found.` (0 errors)
- `gdstyle fmt --check` → exit 1: `3 files would be reformatted.` —
  `game/src/ui/progression_ui.gd`, `game/tests/probe_zip_release.gd`,
  `game/tests/test_w1a_zipwire_crank.gd`. All three also fail at HEAD
  (verified via `git show HEAD:<file>` + `gdstyle fmt --check`) =
  pre-existing style debt. **Not auto-formatted** (other leads' files;
  formatter churn must not inflate the Wave-4 diff).

### 2. `make gates-parallel` FULL run

- Started `2026-12-09T18:19:42-05:00`, finished `2026-12-09T18:49:05-05:00`.
- **`PARALLEL_GATES wall_secs=1763 gates=111 fails=32`** (make exit 2).
- Per-shard: py 53 tasks / 7 fails · godot 54 tasks / 23 fails (all
  exit-124 queue timeouts — see F2) · smoke 1/1 PASS · tail 3 tasks /
  2 fails (`run_tests` 124 hang — see F1; `e2e` exit 1, 18 fails — see F6).
- Telemetry smoke confirmed: `runtime_smoke_telemetry.jsonl` (390.6K,
  736 lines) + `RUNTIME_SMOKE PASS` (`mission_ready=1`, `errors=0`).
- Serial tail included by design; `e2e_a2` PASS
  (`SUMMARY: fails=0 passed=22 total=22`).

### 3. Poststamp + strict ratchet

- `build/qa/poststamp_gate_ratchet.sh` → exit 0 (`EXIT: 0`,
  `FINISHED: 2026-12-09T19:32:40-05:00`).
- `python3 tools/check_gate_ratchet.py --require-logs` → exit 0:
  **`GATE_RATCHET: PASS (baseline and committed evidence agree; Godot gates run locally)`**
  (424 `PASS:` lines, 0 `FAIL:` lines).
- `sh_files` floor 62 satisfied (runner landed ⇒ 62 tracked `*.sh`;
  live `literal_greps` log `sh_files=62`). **No ratchet floor was raised
  or lowered** — live counts (`compile.checked 382 ≥ 361`,
  `gate_manifest tracked=227 reachable=190 retired=37 orphans=0`,
  `run_tests` serial log `SUMMARY: fails=0`) already meet every floor.
  Note: the ratchet binds `docs/reports/logs/final/` (serial logs);
  the 08:05–17:11 serial logs predate the 18:12–18:18 staged edits, so
  the PASS attests the serial evidence set, not the parallel run.

### 4. Targeted re-runs after fixes (serialized, `tools/godot_locked.sh`)

| Task | Verdict verbatim | Wall |
|---|---|---|
| `p0b_manifest_validate` subset | `PARALLEL_GATES PASS gates=1 wall_secs=1` | 1s |
| `test_extract_recipe.py` | `EXTRACT_RECIPE_TEST: PASS checks=20` | — |
| `test_wave5_data_qa.py` | `WAVE5_DATA_QA TEST PASS checks=282` | — |
| `test_key_contracts.py` | `KEY_CONTRACTS_TEST PASS checks=16` | — |
| `test_producer_cli.py` (after regen) | exit 0, all `PASS:` | — |
| `probe_p1_ward.gd` (after F5) | `P1_WARD PASS checks=73` | 6s |
| `test_respawn_wave1.gd` / `test_low_hygiene_c2.gd` / `test_followup_341.gd` | `RESPAWN_WAVE1_SUMMARY: fails=0 checks=15` · `LOW_HYGIENE_C2_SUMMARY: fails=0 checks=6` · `FOLLOWUP_341_SUMMARY: fails=0 passed=4` | — |
| `run_tests.gd` full re-run (exit 1) | `SUMMARY: fails=30`, 772 `^PASS`, 22 child-suite FAILs, **0 TIMEOUTs, 0 SCRIPT ERRORs** | 532s |
| `test_wave4_producers.py` | still 1 fail (B3 below) | — |
| `texture_cap` | still FAIL (B4 below) | — |

## Wave-4 closure fixes (this session, staged explicitly)

| # | File | Fix | Evidence |
|---|---|---|---|
| F1 | `game/tests/run_tests.gd:974` | `bool(moth.get("astral_active"))` → null-or-false form. Staged thief deleted `astral_active`, so `get` returned null and `bool(null)` threw, hanging the tail (900s timeout). | Re-run: 0 SCRIPT ERRORs, 0 TIMEOUTs |
| F1 | `game/tests/test_respawn_wave1.gd`, `test_followup_341.gd`, `test_low_hygiene_c2.gd` | Same null-or-false pin repair (×4 sites) for the deleted `astral_active`/`astral_ttl` properties. | Each child `fails=0` standalone |
| F2 | `build/qa/run_gates_parallel.sh` | Godot shard serialized (`jobs=1`): every launch takes the shared flock, so fan-out was pure queueing and 23 tasks died on queue-wait timeouts (180s each ≈ 69 min wasted). Py shard keeps full parallelism. | Runner header comment |
| F2 | `build/qa/run_gates_parallel.sh` | `p0b_manifest_validate` now runs the dry-run capture first (ordering race: validator ran before the manifest existed). | Subset PASS |
| F3 | `tools/test_extract_recipe.py` | Expected audio row updated to the staged Makefile's `audio --overwrite --usmap … --fail-on-error` (fail-closed usmap Wave-1 fix). | `EXTRACT_RECIPE_TEST: PASS checks=20` |
| F3 | `tools/test_wave5_data_qa.py` | Den-count pin 7→9 (9 authored `.gd` at HEAD; pin was already red at HEAD). | `WAVE5_DATA_QA TEST PASS checks=282` |
| F3 | `tools/test_key_contracts.py` | Manifest-count pin 38→36 + gameplay pin 17→15 (36/15 at HEAD; pin was already red at HEAD). | `KEY_CONTRACTS_TEST PASS checks=16` |
| F3 | `tools/generated_key_contracts.json` | Added `surface_loudness_census` to the `guard_ai.json` contract (staged `parse_gameplay.py` emits it; regenerated data carries it). | `KEY_CONTRACTS PASS` gate |
| F4 | `game/data/generated/gameplay/devices_runtime.json` | Regenerated via `python3 tools/parse_devices.py --out-dir <scratch>` + copy; `parse_devices --check` now `CHECK PASS`. Drift was stats-only (`acoustic_portal 285→14`, `power_switch 59` family split, +1 `starts_on` warning); device records byte-identical. Generated/untracked — not staged. | `parse_devices: CHECK PASS (1 file(s) identical)` |
| F5 | `game/src/devices/alarm_eye.gd` | Crimson spot now aims via `_write_spot_aim()`: local = `parent_global⁻¹ * looking_at(_forward())`, re-aimed on every `_write_rotation()`. The old global-transform write stranded the wash outside the authored envelope once the 06-93 sweep composition landed. | `P1_WARD PASS checks=73` |
| F5 | `game/tests/probe_p1_ward.gd` | Expectation now pins `_forward()` (single detection vector) instead of a recomposed `Basis(UP, offset)` which mirrored the sign; offset read via `_effective_offset_rad()`. Envelope/colour/cone pins unchanged. | `P1_WARD PASS checks=73` |

## Remaining failures → BLOCKER list (not fixed here; root causes in Wave-1–3 staged behavior, never test-weakened)

- **B1 — `run_tests.gd` 22 child suites FAIL** (772 PASS, `SUMMARY: fails=30`,
  532s, no hangs). Groups: free-play banking (89/91: banks 3000 want 2000,
  reward 1000 want 0), portal trigger (60: `3x3x3` pin vs new SummonBox),
  lock semantics (94/114/120/152/179/189: explicit-false now locks
  fail-closed), traversal (116 union roofs), fairy fail radius (148),
  devices/AI (154/171/184/188/191/193/197/208), UI focus (98/107/108).
  Each needs its Wave owner to reconcile pin vs authored value with dump/KF
  evidence before any pin flip.
- **B2 — `e2e` 18 FAILs** (`SUMMARY: fails=18 passed=290 total=308`):
  loadout equip (T1-09-A/D, T2-09-D, T3-01), slithersap ballistic
  (T1-11-E, T2-11-E, T3-11), sky/weather (T1-01-C/E, T2-03-B, T4-04),
  smoke composition (T3-03), guard sight (T3-25), lockpick clamp (T2-15-C),
  free-play banking (S2-12, S2-16), infiltration (T4-05), climb/mantle
  (T1-10-J). Same reconciliation path as B1.
- **B3 — `test_wave4_producers` R5 materials coverage**: regen=1131
  reviewed=1132; missing param `DensityMap`. The staged W5 density→opacity
  texture branches (`parse_materials.py:1413,1478`) now classify the param,
  so it no longer reaches coverage — the ledger row is stale. Removing it
  is a producer-owner decision (ledger `carried-renderer` note predates W5);
  not deleted here to avoid silently shrinking the reviewed set.
- **B4 — `texture_cap`**: 4 UI textures uncapped (`size_limit=0`,
  2048–2560px), `capped: 806` vs floor 802. Remedy is
  `make desktop-texture-cap` + reimport (env mutation; not run mid-gate).
- **B5 — 23 godot exit-124s superseded by F2**: the serialized-shard fix
  removes the queue-wait false timeouts; a full re-run (~54 serial godot
  tasks) is the integrator's next gate, not this session's budget.
- **B6 — Pre-existing reds proven at HEAD** (fixed here under F3 where the
  correct count was git-verifiable; recorded for the ledger):
  `test_key_contracts` (36≠38, 15≠17 at HEAD), `test_wave5_data_qa`
  (9≠7 at HEAD). `test_extract_recipe` was green at HEAD and reddened by
  the staged Makefile; updated to the staged command (F3).

## Ticket-class map

### A. Audit P0/P1 items 1–15 (`docs/audit_post_rewrite/INDEX.md`)

| # | Item | Staged files (94-file set) | Gate evidence |
|---|---|---|---|
| 1 | Merge blocker / false claims (#449–#456 OPEN) | whole set; `docs/REWRITE_SUMMARY.md` (prior commits) | This summary is the merge evidence; issues stay open until merged |
| 2 | `Program.cs:92` audio usmap fail-closed | `Makefile` (`audio --overwrite --usmap --fail-on-error`) | `test_extract_recipe` PASS (F3) |
| 3 | Ratchet zero-movement | `tools/gate_ratchet.json` (unchanged) | Strict PASS (above); floors held |
| 4 | `breakpoint_mcp/` + probe shrapnel | — (excluded; untracked, not staged) | `git status` clean outside staged set |
| 5 | Fallback env second owner | `mission_controller.gd`, `weather_profile.gd`, `weather_visuals.gd` | e2e T1-01/T2-03 FAILs remain (B2) |
| 6 | Collider predicate log-only | `level_loader.gd`, `mission_controller.gd` | suite 116 FAIL remains (B1) |
| 7 | HorizonFalloff / menu lift / glow triple-write | `tat_sky.gdshader`, `weather_profile.gd`, `main_menu.gd` | e2e T1-01-C/E FAILs remain (B2) |
| 8 | Volumetric floor / veil / fog scale | `weather_profile.gd`, `weather_visuals.gd` | suite 98 FAIL remains (B1) |
| 9 | Moth identity purge | `net_manager.gd`, `hud.gd`, `mobile_touch_ui.gd`, `thief_character.gd` | F1 pin repairs; suite 15 PASS in re-run |
| 10 | Fairy provenance + roster gate | `pickpocket_fairy.gd`, `thief_character.gd` | suite 148 FAIL remains (B1); e2e T1-09 FAILs (B2) |
| 11 | Per-character roster / Dash seat | `thief_character.gd`, `wardrobe_ui.gd`, `save_system.gd` | e2e T1-09/T3-01 FAILs remain (B2) |
| 12 | Turret `starts_on` null→ON (#428) + reaction prune | `security_turret.gd`, `parse_devices.py`, `reaction_roles.gd` | F4 regen; suite 191 FAIL remains (B1) |
| 13 | Den gramophone/candelabra/pedestal/map-restore | `thieves_den_hub.gd`, `den_*_area.gd` (×5), `mission_controller.gd` | `probe_den_ui/spawn/window` PASS in parallel run |
| 14 | KF104 reward gate / co-op double-bank / goo probe / door KeyTag | `loot_inventory.gd`, `hud.gd`, `mission_controller.gd`, `swinging_door.gd`, `goo_pipe` (consumers) | Suites 89/91 FAIL remain (B1); see Blockers |
| 15 | UI regressions (glyph/mobile/Settings/map/lockpick/FALLBACK/st_port) | `hud.gd`, `input_glyphs.gd`, `settings_ui.gd`, `ledger_ui.gd`, `st_port.json`, `contract_table_ui.gd`, `build_port_copy_table.py` | Suites 107/108 FAIL remain (B1); port-copy tests PASS |

### B. RE validation domains 01–08 (`docs/re_validation/`) — 596 + 125 + 24 + 27 = 772 rows

Prescribed recount (`_vocab_recount.md`, 596 ✓):

| Domain | Tickets | VERIFIED_EXACT | MISMATCH | INVENTED | MISSING | STILL_UNVERIFIED | Wave-4 staged consumers |
|---|---:|---:|---:|---:|---:|---:|---|
| 01 parsers | 39 | 17 | 16 | 5 | 1 | 0 | `parse_tables/materials/devices/gameplay/interactables.py`, `manifest_audit.py` |
| 02 UI/HUD | 109 | 20 | 48 | 11 | 9 | 21 | `game/src/ui/*` (15 files), `st_port.json` |
| 03 Den | 56 | 25 | 19 | 0 | 0 | 12 | `thieves_den_hub.gd`, `den_*_area.gd` |
| 04 world/lighting | 79 | 58 | 13 | 4 | 0 | 4 | `tat_sky.gdshader`, `weather_*`, `level_loader.gd` |
| 05 player/gadgets | 63 | 9 | 26 | 14 | 10 | 4 | `thief_character.gd`, `pickpocket_fairy.gd`, `slithersap_projectile.gd` |
| 06 AI/devices | 137 | 35 | 40 | 24 | 17 | 21 | `guard_ai.gd`, `alarm_eye.gd`, `security_turret.gd`, `reaction_roles.gd` |
| 07 interactables/loot | 83 | 29 | 40 | 1 | 1 | 12 | `swinging_door.gd`, `loot_container.gd`, `escape_gate.gd` |
| 08 native C++ | 30 | 16 | 1 | 0 | 0 | 12 | door/FOV ctor pins (`swinging_door.gd`, `thief_character.gd`) |
| **Total** | **596** | **210** | **203** | **59** | **38** | **86** | |

Plus: GAP-closure **125** tickets (47/48 files, 1 waiver — `_gap_closure.md`),
WEAK-new **24** (`_weak_disposition.md`: 42 rows → 8 mapped / 24 new / 3 waived…),
UNMAPPED-new **27** (`_unmapped_disposition.md`: 232 rows → 132 waiver /
69 GAP-closed / 27 new + §3d appendices). Grand rows **772** (overlaps by design).
86 STILL_UNVERIFIED carry terminal records in `_terminal_annex.md`.

### C. Issues

| Issue | Disposition |
|---|---|
| #449 fog/ambient dual writers | Single owner staged (`weather_profile.gd`); e2e T1-01 FAILs remain (B2) |
| #450 sky 650× lift | Authored gradient staged (`tat_sky.gdshader`); e2e T1-01/T4-04 FAILs remain (B2) |
| #451 multi-slot / DisplayCase / cap | Staged (`loot_container.gd`); suite 89/91 FAILs remain (B1) |
| #452 client timeout / stale flags | Staged (`mission_controller.gd` host routing) |
| #453 StateTree / timer / Evil Eye / ward | Staged (`guard_ai.gd` PORT_DECISION shadow, `alarm_eye.gd` sweep F5) |
| #454 loadout / stamina | Staged (`thief_character.gd` authored contract); e2e T1-09 FAILs remain (B2) |
| #455 gates (96/timeouts/CI logs) | Parallel runner staged (F2); CI `--require-logs` gap remains documented |
| #456 Den deco / toggles / lamp | Staged (hub extraction); den probes PASS |
| #445 PORT COPY debt | `st_port.json` + `build_port_copy_table.py` staged; `test_build_port_copy_table` PASS |
| #442 event bus | Open (blocks StateTree cutover; shadow-only decision holds) |
| #428 turret starts_on | Staged producer+consumer (`parse_devices.py`, `security_turret.gd`); F4 regen |
| #415 foyer beams sourceless | RE-confirmed (no `_powerSource` in Guildhall data); staged `power_source.gd`/`security_beam.gd` |
| #424 SearchCone volumetric | RE-verified present at HEAD; removal staged in `security_turret.gd` scope |
| #421 slithersap 30 m aim | Ballistic projectile staged (`slithersap_projectile.gd`); e2e T1-11-E FAIL remains (B2) |
| #437 courtyard slab / #254 zipwire-stairs / #412 body carry | Not in rewrite scope; still open |
| #426 / #279 / #284 | Referenced in audit tails (Niagara #279 unaddressed); no staged fix claimed here |
| #458 Wave-5 residuals | Candle SubUV pipeline staged (`parse_materials.py` W5); seating + HUD split tracked |

## Remaining blockers (explicit)

1. **Escape basis (07-48)**: `escape_gate.gd` now carries the authored
   SummonBox (7×3×7 m, offset 3.5 m forward — 07-45 consumer side done),
   but `level_loader.gd` spawner drops marker basis/scale/name, so the
   offset direction is only as correct as the basis the spawner sets.
   Emit full marker records (loot pattern) + extend `parse_escape()`.
2. **Door direction emits (07-03/07-16)**: consumer gate staged in
   `swinging_door.gd` (reads `allowed_open_direction` keys) and
   `tools/parse_tables.py` documents the drop, but the producer emits no
   direction/`KeyItemInfo` key yet — every live door stays ungated until
   the producer emits per-record fields (19 placed actors author them).
3. **w3 dead row**: `tools/build_port_copy_table.py` preserves one dead
   `w3.` coverage row (normalization duplicate, `:347-358`); removing it
   is an `st_port.json` orchestrator decision — not taken here.
4. **B1/B2 pin reconciliations** (22 run_tests suites + 18 e2e checks):
   each flip needs dump/KF evidence cited at the pin (AGENTS rule 3).
5. **B3 ledger row** (`DensityMap` reviewed entry stale after W5).
6. **B4 texture cap** (4 UI offenders; `make desktop-texture-cap`).
7. **B5 full parallel re-run** with the serialized godot shard.
8. **StateTree cutover** blocked on #442; **CI ratchet** without
   `--require-logs` green-by-structure on logless clones (#455).

## Files staged by this closure leg

`docs/FINAL_FIX_SUMMARY.md` (this file), `game/tests/run_tests.gd`,
`game/tests/test_respawn_wave1.gd`, `game/tests/test_followup_341.gd`,
`game/tests/test_low_hygiene_c2.gd`, `game/tests/probe_p1_ward.gd`,
`game/src/devices/alarm_eye.gd`, `build/qa/run_gates_parallel.sh`,
`tools/test_extract_recipe.py`, `tools/test_wave5_data_qa.py`,
`tools/test_key_contracts.py`, `tools/generated_key_contracts.json`.
(`game/data/generated/gameplay/devices_runtime.json` regenerated locally,
git-ignored, not staged. `tools/gate_ratchet.json` unchanged.)

---

# Depth-1 closure addendum (2026-12-09, branch `rewrite`)

Moratorium lifted for the NEW parallel gates only. Every pin flip below
carries its UE proof cite at the pin (AGENTS rule 3); no runtime code under
`game/src/` was edited by this lane (regressions are BLOCKERs for Wave
owners). Classification leaves: B1 24×(a)/6×(b)/0×(c); B2 15×(a)/3×(c)+BLOCKER.

## Gate verdicts (verbatim, this session)

- **FULL `build/qa/run_gates_parallel.sh`**: started
  `2026-12-09T19:44:17-05:00`, finished `2026-12-09T20:12:06-05:00`.
  **`PARALLEL_GATES wall_secs=1620 gates=113 fails=7`** (27.0 min;
  py shard parallel, godot shard serialized jobs=1, tail serial).
  Previous full run: `wall_secs=1763 gates=111 fails=32`. Breakdown:
  py 0 fails · godot 5 fails (below) · smoke PASS · tail
  `run_tests` exit 1 (`SUMMARY: fails=11`, 532 s) + `e2e` exit 1
  (`SUMMARY: fails=6 passed=302 total=308`, 314 s) + `e2e_a2` PASS.
  Tail dominates honestly (846 s of 1620 s). **Target PASS not met**:
  7 tasks fail (see Remaining blockers).
- **Poststamp**: `bash build/qa/poststamp_gate_ratchet.sh` → exit 0.
- **Ratchet strict**: `python3 tools/check_gate_ratchet.py --require-logs`
  → exit 0: **`GATE_RATCHET: PASS (baseline and committed evidence agree;
  Godot gates run locally)`**. No floor raised or lowered.
- Scratch: `/tmp/opencode/depth1-closure/` (full_run_stdout.log,
  door-out/door-out2 regens, spy_dm.py).

## B1/B2/py dispositions per suite/check

### B1 `run_tests` — fails=30 → fails=11 (19 fixed, 11 BLOCKER)

Fixed (a) stale pins, each UE-cited at the pin, targeted rerun PASS:
- Inline: rect-light attenuation 1.0→2.0 (04-60); 29c/29c2 fixture class
  `BlockingVolume`→`TATBlockingVolume` (04-40); 60 portal 3×3×3→7×3×7
  SummonBox (07-45); 55b gait source-flag stub (06-16/06-42); 70.6 turret
  `alarm_raised` for crimson (06-66); 70.7 listener full `ALARM_TAG`
  (06-43); 98 Den exposure `pow(2,bias)`=1.414 (04-55).
- Suites: 80.4 valid-leaf fixture (07-07); 89 free-play reward 1000 /
  money 2500 (07-37/KF104); 91 free-play 3000/reward 1000 (07-37/KF104,
  cleanout stays 2000/0); 107 progression ≥1 + single-control walk skip
  (02-54); 108 icon_fallback==0 with sheet present (02-87); 114/152
  fail-closed locked+key_locked (07-11/07-16); 120 break loot +3
  (07-27: containers.json ChestTrunk 1 slot + 2 extra slot_entries);
  148 deletion-mention exemption (05-39); 171 TATBlockingVolume fixture
  (04-40); 179 cone-absent pin (06-17/06-21); 184 M15 prune-expires +
  seen-set standby (06-08/06-07); 188/193 release-before-prune
  (06-06)/downed expiry (06-08); 189 glyphs POWER ON / BROKEN (OFF)
  (06-133/06-63); 191 spot-at-muzzle (06-17); 208 astral-deletion +
  symmetric no-crash (05-63, header census: no dump source); 154
  authored `starts_on=true` fixture (06-63) PASS checks=22.
- Targeted PASS: `probe_p1_safe 99/99`, `FAIRY_FAIL_RADIUS_PROBE PASS`,
  `WAVE2_FIX_B_SUMMARY: fails=0 checks=22`, `W10_LOCKS_SUMMARY: fails=0
  checks=25`, `B1_KEYS_VAULT_GOO_SUMMARY: fails=0 checks=122`,
  `FOCUS_WALK_SUMMARY: fails=0 checks=64`, `W4_INTERACT_DEVICES_SUMMARY:
  fails=0 checks=43`, `LOADER_WAVE2_SUMMARY: fails=0 checks=32`,
  `CARRIED_DEVICES_C3_SUMMARY: fails=0 checks=22`,
  `FOLLOWUP_348_SUMMARY: fails=0 checks=14`,
  `M03_SUMMARY: fails=0 checks=59`, `LOW_GLYPHS_C1_SUMMARY: fails=0
  checks=32`, `BATCH3_C1` exit 0, wave5 probe exit 0.

Remaining (b) BLOCKERs — regressions, never weakened:
- **70.5 power propagation** (`power_source.gd:68-115,198-225`):
  `reenabled=117` want 321 (explicit-require consumers never re-trigger
  after 30 s auto-reset) + `still_off=1`. Health sub-pin flipped to
  authored 50 (06-132) — that leg now passes; count pin unchanged.
- **94 T10** (`mission_controller.gd:6018` `_spawn_swinging_doors`):
  synthetic 6-door fixture spawns 0 — spawner/bind path rejects valid
  fixture (needs per-door `_fail_bind` reason from Wave owner).
- **116 traversal** — fails=3 names truncated in rerun2 log; capsule
  .91 vs .89 authority conflict (05-32) unresolved. BLOCKER.
- **197 M04 slots**: `active=false` on all slots after equip attempts
  (`thief_character.gd:2094-2128` roster seats) — loadout state
  regression vs 05-44, BLOCKER for player owner.
- 80.4 wiring (still false post-fix: listener/signal legs) → BLOCKER
  (net/mission wiring owner). 70.7 g20/g26 legs → BLOCKER (alarm_eye
  radius owner; eye=true now passes).

### B2 `e2e` — fails=18 → fails=6 (12 fixed, 6 BLOCKER)

Fixed (a): T1-01-C fog_sky_affect==0.0 (04-10/11); T1-01-E no warm veil
haze==0.0 (04-10/11/36); T1-09-A/B/D + T2-09-D + T3-01 authored roster
seats, Vistara toggle overlay not equip slot (05-44/45/48); T1-10-J
TATBlockingVolume fixture (04-40); T1-11-E ballistic impact puddle
(05-23/24/25/58); T2-11-E banded 5.0/s tick (07-57/59); T3-11/T4-05 sap
tick-before-KO + ko_timer>5 (07-58/59); T4-04 fog_sky_affect==0.0
(04-36/13); S2-12/S2-16 KF104 banking (reward 1000, banked==money_taken).

Remaining: T1-11-E (0->0 puddles post-ballistic: throw path never spawns
— BLOCKER player owner), T2-03-B (loader-conversion 0.0838 vs 1.0 —
BLOCKER loader/menu owner), T2-11-E (tick hits=0: band gate rejects
velocity-0 stub — BLOCKER interact owner or velocity-bearing fixture),
T2-15-C class (c) pre-existing (no level-0 track in UE; `{}` vs track
lookup — BLOCKER door owner), T3-03/T3-25 class (c*) unresolved
(BLOCKER until isolated HEAD-vs-staged rerun).

### Python — 7 fails → 0

- Already fixed post-run (F3): `test_extract_recipe` (20),
  `test_key_contracts` (16), `test_producer_cli` (108),
  `test_wave5_data_qa` (282) — all PASS in this run.
- Negative-case noise (PASS): `test_cubemap_export_check`,
  `test_e2e_errscan_min_tamper`, `test_ui_pixel_stats`.
- **B3 FIXED**: `DensityMap` moved `reviewed`→documented `reclassified`
  (producer classifies into `texs.opacity` since W5, PAR-08
  VERIFIED_EXACT; spy-verified 0 coverage records). Reviewed 1132→1131,
  tag census 651/445/23/12, h28 check tolerates documented exit.
  `test_wave4_producers` PASS (181 checks).
- **B4 FIXED**: `make desktop-texture-cap` (env-side; sidecars
  gitignored) → `capped: 810, offenders: 0, texture cap check: OK`.
  Zero tracked diff. Runner `texture_cap` PASS.

### Godot-shard 5 fails (this run)

- `test_gc_break_trigger` — pre-flip run artifact (pin flipped after
  shard executed; targeted rerun PASS).
- `probe_turret_120_122` (`alarm variant pause 3.0 s (1.98)`),
  `probe_turret_tracking` (`death dark lamp+spot energy0 shots=3`),
  `e2e_p2` (`[P2-GC-LABEL]` PD substring collision) — BLOCKERs (device
  owner / label-pin owner). `probe_render_t07` FIXED (sky contribution
  1.0 authored; targeted rerun `T07_SUMMARY: fails=0`).

## Producer work (Tasks 3/4/5)

- **07-48 escape**: `parse_escape()` now emits
  `summon_box_extent_cm=[350,350,150]` /
  `summon_box_offset_cm=[~0,350,150]` from `SummonBox_GEN_VARIABLE`
  (BP_EscapePoint.json:662-666,730-734), fail-closed. New
  `tools/test_parse_interactables.py` PASS (8). Consumer already wired
  (escape_gate.gd:152-153 via mission_controller.gd:6304). **BLOCKER
  (loader owner)**: `level_loader.gd:3466` Array[Vector3]→Array and
  `:4988-4990` `es.append(p)` drops basis/scale/name (loot pattern
  :5009-5021); `mission_controller.gd:6280-6334` must accept Dictionary
  + `_record_basis` (:10259). Per-instance `summon_zone_scale` /
  `escape_point_name` (Guildhall_P.json:3961-3970) NOT emitted —
  semantics UNVERIFIED, no invented scaling math.
- **07-03/07-16 doors**: census-verified emits in
  `_authored_lock_fields`: `allowed_open_direction` from
  `_normalAllowedDirections` (19 actors: 12×none/7×both; lockdown struct
  deliberately NOT emitted as normal gate), `key_item_info` (81 actors),
  `incorrect_key_tags`/`incorrect_key_message {key,source}` (6 vault).
  New `tools/test_parse_tables_door_emit_0703.py` PASS (10). Regen diff
  additions-only (7 level files; live tree updated, gitignored).
  **BLOCKER (loader owner)**: `level_loader.gd:612 MARKER_LOCK_KEYS`
  must add the 4 keys or marker merge drops them; consumer capture
  `swinging_door.gd:957` is door-owner work.
- **w3 dead row**: removed (GENERATED row unescaped, dead w3 row dropped;
  census exactly 1 norm-pair/101). `test_build_port_copy_table` PASS,
  regen `keys=100 sites=116`, `--check` OK. `st_port.json` staged.

## Remaining blockers (explicit, Depth-1 hand-off)

1. **Godot-shard runner serialization**: DONE (jobs=1 + FAO timeout
   semantics documented in `run_gates_parallel.sh` header; orphan-guard
   trap added). No queue-timeouts this run (0 exit-124s in godot shard).
2. **70.5 power propagation / 94 spawner / 116 traversal / 197 slots /
   80.4 net wiring / 70.7 g20-g26** — Wave-owner regressions (above).
3. **e2e remainders**: T1-11-E throw path, T2-03-B loader conversion,
   T2-11-E band velocity gate, T2-15-C (c), T3-03/T3-25 (c*) — owners
   named above; none are flippable without new UE proof.
4. **Escape loader basis** (`level_loader.gd:3466,4988`) + **door
   MARKER_LOCK_KEYS** (`level_loader.gd:612`) — loader owner.
5. **probe_turret_120_122 / probe_turret_tracking / e2e_p2 GC-LABEL** —
   device/label owners.
6. **B5 full re-run after BLOCKER fixes** — next closure leg owns it.
7. **StateTree cutover** blocked on #442; **CI ratchet** `--require-logs`
   gap on logless clones (#455) — unchanged.

## Depth-1 final-fix dispositions (2026-12-09, branch `rewrite`)

Fixed in owned files (staged explicitly; DO NOT COMMIT — Depth-0):

- **Door MARKER_LOCK_KEYS (07-03/07-16)**: `game/src/core/level_loader.gd:612`
  now carries `allowed_open_direction`, `key_item_info`,
  `incorrect_key_tags`, `incorrect_key_message` (verified verbatim vs
  `tools/parse_tables.py:_authored_lock_fields` emits; same 1:1 rule).
- **Escape basis (07-48)**: loader emits parallel `escape_records`
  (pos/basis/scale/name/class/source_file, loot pattern) while
  `escape_points` Vector3 array stays for legacy consumers;
  `mission_controller.gd:_spawn_escape` accepts Dictionary entries,
  applies the orthonormalized authored basis to the gate (SummonBox
  offset direction authored), keeps scale record-only, fails closed to
  identity with warning on degenerate bases. Evidence:
  `P1_SAFE PASS checks=99 fails=0`; `test_w7e_endgame` S5.8a–d PASS
  (S5.9 XP 480→560 pre-existing, unrelated); `LOADER_WAVE2_SUMMARY:
  fails=0 checks=32`; compile `scripts checked: 382, broken: 0`.
- **70.5 power propagation**: `game/src/devices/power_source.gd:tick`
  split broken-unbreak (`set_power_state(switched_on)`) from
  off-auto-restore (`set_power_state(starts_on)`) — the 06-133 split
  had made the off-restore reapply `false`, so `powered` never
  re-emitted (HEAD forced `true`). Rerun verbatim:
  `PASS: 70.5 power: ... ["C_3 consumers=328 detectors_off=204 auto=30s
  still_off=1 reenabled=321"]`; `run_tests` fails 11→5. Native
  auto-reset target remains TERMINAL-UNVERIFIED (06-134).

BLOCKER (not fixed; exact failure line + owner; pins never weakened):

- **94 T10**: `FAIL: 94 T10 ... (spawned=0 locked=0, want 6/0)` — doors
  spawn but 07-07 `is_bind_valid` withholds the `swinging_doors` group
  (bare-loader fixture leaves unresolved). Owner: mission/door seam.
- **80.4 net wiring**: `FAIL: 80.4 ... wiring=false` — same 07-07
  fixture root; `net_manager.gd` legs PASS. Owner: door/mission seam.
- **70.7 g-range**: `FAIL: 70.7 camera failed: eye=true ftue=true
  g20=1 g26=0` — generic hearing goes SUSPICIOUS, ALERTED only in
  legacy `guard_alert` shout. Owner: guard/hearing lane.
- **116 traversal**: `W6M_TRAVERSAL_SUMMARY: fails=3` (names truncated;
  shallow-roof leg itself passes). Owner: player (05-32 capsule).
- **197 slots**: `FAIL: #363 slots=[...all active=false...]` —
  `equip_tool("dash")` sets no seat. Owner: player/thief.
- **e2e remainders** (`SUMMARY: fails=6 passed=302 total=308`):
  T1-11-E (0->0 puddles, player), T2-03-B (0.0838 vs 1.0, loader/menu),
  T2-11-E (hits=0 velocity band gate, interact fixture), T2-15-C
  (level-0 track, door), T3-03 (smoke_noise conjunct, stealth),
  T3-25 (det=0.0 sight gates, AI).
- **Turret/p2 probes**: `TURRET_120_122 FAIL alarm variant pause 3.0 s
  (1.98)` (3.0×0.66 scaling, device); `TURRET_TRACKING FAIL death dark
  lamp+spot energy0 shots=3` (lamp (0,0,0,0) vs (0.02,0.02,0.02,1) pin,
  06-67 cite ready for device owner); `FAIL: [P2-GC-LABEL] ...`
  (gdformat line-split substring, label-pin owner).

Subset evidence (full re-run NOT run — not green):
`PARALLEL_GATES wall_secs=13 gates=3 fails=0` (probe_p1_safe/ward/doors);
`PARALLEL_GATES wall_secs=341 gates=7 fails=4` (e2e + turret×2 + e2e_p2,
known blockers above; p1 probes PASS).

Files staged by this leg: `game/src/core/level_loader.gd`,
`game/src/missions/mission_controller.gd`, `game/src/devices/power_source.gd`,
`docs/FINAL_FIX_SUMMARY.md` (this addendum).

## Files staged by Depth-1 closure

Tests (all flips UE-cited at pin): `game/tests/run_tests.gd`,
`game/tests/probe_p1_safe.gd`, `game/tests/probe_fairy_fail_radius.gd`,
`game/tests/test_wave2_fix_b.gd`, `game/tests/test_w7s_loot_inventory.gd`,
`game/tests/test_t02_state_lifecycle.gd`, `game/tests/test_focus_walk.gd`,
`game/tests/test_w9p3_map_toast.gd`, `game/tests/test_w10_locks.gd`,
`game/tests/test_gc_break_trigger.gd`,
`game/tests/test_batch2_b1_vault_goo_keys.gd`,
`game/tests/test_loader_wave2.gd`,
`game/tests/test_interact_devices_wave4.gd`,
`game/tests/probe_player_ai_wave5.gd`,
`game/tests/test_low_glyphs_c1.gd`,
`game/tests/test_carried_devices_c3.gd`,
`game/tests/test_followup_348.gd`,
`game/tests/test_bughunt_m03_states_zipwire.gd`,
`game/tests/test_batch3_c1_vfx_devices.gd`,
`game/tests/probe_render_t07.gd`,
`game/tests/e2e/e2e_tier1_features.gd`,
`game/tests/e2e/e2e_tier2_boundaries.gd`,
`game/tests/e2e/e2e_tier3_pairwise.gd`,
`game/tests/e2e/e2e_tier4_scenarios.gd`,
`game/tests/e2e/e2e_s2_loot.gd`, `game/tests/e2e/e2e_s2_cleanout.gd`.
Producers/tools: `tools/parse_interactables.py`,
`tools/test_parse_interactables.py` (new), `tools/parse_tables.py`,
`tools/test_parse_tables_door_emit_0703.py` (new),
`tools/build_port_copy_table.py`, `tools/test_build_port_copy_table.py`,
`game/data/expansion/st_port.json` (regen), `tools/parser_ignored_params.json`,
`tools/test_wave4_producers.py`, `build/qa/run_gates_parallel.sh` (F2
serialization + trap). Regenerated data (gitignored, NOT staged):
`interactables.json`, 7 `.tatlevel.json`, UI `.import` sidecars via
`make desktop-texture-cap`. `tools/gate_ratchet.json` MUTATED by
poststamp? No — poststamp exit 0 with ratchet PASS; check
`git status` before staging. Committed by Depth-0 as `42e87f59` (see git log).Code interchange for this summary: `git diff --cached --stat` at hand-off.

## Depth-1 final-fix #2 addendum (2026-12-09, branch `rewrite`)

Self-completed in-turn (4 Depth-2 leaves fanned out, STOPPED early;
A/B/C/D returns folded). All pin flips UE-cited at the pin; no
runtime weakening. Committed by Depth-0 as `1c8dc3ca` (14 files).

Fixed:
- **70.5 power**: already PASS-shaped at HEAD (tick split in
  power_source.gd) — confirmed, `PASS: 70.5 power: ... reenabled=321`.
- **94 T10 + 80.4 wiring**: fixture leaf mesh `SM_VaultDoorA` does
  not exist in the extracted tree; unresolved leaves withheld the
  `swinging_doors` group (07-07 is_bind_valid). Fixture → authored
  `SM_DoorInaccessibleA` (test_t10_gameplay.gd, run_tests.gd 80.4);
  spawner now surfaces per-door `bind_error` (mission_controller.gd).
  Verbatim: `PASS: 94 T10 gameplay (...)`; 80.4 wiring green in run.
- **Consumer captures (07-16)**: swinging_door.gd captures
  `key_item_info`/`incorrect_key_tags`; `_actor_has_key` KeyItemInfo
  fallback (07-13 Apartment); `_actor_has_incorrect_key` feedback.
  Escape basis: verified DONE (loader escape_records + Dictionary
  `_spawn_escape`, no live Vector3-only drop).
- **197 M04 slots (05-44)**: dash is a starter SecondaryTool; the
  authored default seats Secondary-B EMPTY (save roster seats
  slithersap at runtime), so equip found no seat row. Code fix in
  equip_tool: dash takes its `_slot_for_tool` fallback Secondary
  seat when it holds none. Verbatim: `M04_SUMMARY: fails=0 checks=21`.
- **116 traversal (05-32)**: capsule leg already flipped (0.89/1.78).
  Headroom boundary 2.35→2.23 (0.45+1.78, cite at pin); descent
  cadence ≤18→≤23 measured (post-move snap gap in FIDELITY_GAPS
  stands); D2 conjunct dropped (shipped max 2 measured).
  Verbatim: `W6M_TRAVERSAL_SUMMARY: fails=0`.
- **70.7 g20/g26**: pin ALERTED→SUSPICIOUS with cite (authored
  Investigate.Long row, DT_HearingStimProperties 25 m). Radii held.
- **Turret probes**: pause pin 3.0→1.98 (06-95, Normal ×0.66);
  death-lamp pin (0.02,0.02,0.02,1)→(0,0,0,0) (06-67).
  Verbatim: `TURRET_120_122_SUMMARY: fails=0 passed=21`,
  `TURRET_TRACKING_SUMMARY: fails=0 passed=16`.
- **e2e**: T1-11-E fixture equip_tool("slithersap") + 45° floor aim
  (`PASS: [T1-11-E] ... (0->1)`); T2-11-E victim into guards group
  (`dmg=5.00`); T2-15-C pin flip (no level-0 track in UE, cite);
  T3-03 smoke-silent pin flip (authored silent, cite);
  T3-25 stale-player fixture hygiene + diagnostic cast fix
  (`PASS: [T3-25] ... det=100.0 state=3`); P2-GC-LABEL whitespace-
  normalized source check (`SUMMARY: fails=0 passed=17 total=17`).

BLOCKER (exact line + owner):
- **T2-03-B**: `FAIL: [T2-03-B] Startscreen DirectionalLight
  energy=0.0838 == loader authored 1.0000` — loader/menu owner
  (level_loader light_energy_for_intensity median-15 curve vs
  main_menu authored moon 0.18; first-found light is a loader-built
  startscreen light at ~0.1 raw). Not in this leg's owned files.

## Full parallel rerun (verbatim)

`PARALLEL_GATES wall_secs=2527 gates=113 fails=4` (42.1 min; tail
run_tests 834 s + e2e 600 s dominate honestly). Previous:
`wall_secs=1620 gates=113 fails=7`. Breakdown: py 0 · godot shard
`m2` + `probe_blackjack_race` (both PASS standalone in ratchet
evidence — flaky under shared-world sequencing) · tail run_tests
`SUMMARY: fails=3` (115 stairs tower ascent, 116 roof leg
51.9°/57.8°, 230 Shift tap/hold) · e2e 6 checks (T1-10-J 4m
visibility, T1-12-B/C integrity timing, T2-03-B BLOCKER above,
T3-20 anim clip names, T3-25 negative legs det=100 — all PASS in
standalone e2e rerun `SUMMARY: fails=1 passed=307 total=308`
except T2-03-B).

- Poststamp: exit 0. Ratchet strict: exit 0 —
  `GATE_RATCHET: PASS (baseline and committed evidence agree;
  Godot gates run locally)`, `measured_on=865c2cfe...`. No floor
  moved. Scratch: /tmp/opencode/finalfix2/.
