# B5 — Performance / Memory Audit (Cycle 4, expanded)

HEAD `4acab3c2` (2026-12-11). Read-only: no Godot runs; all counts below are
recounts from data on disk or lines in existing logs
(`docs/reports/logs/final/`, 2026-12-09 serial; `final-parallel/`,
2026-12-11). Dirty tree preserved untouched.

Verdict up front: the texture-cap **floor is exact** (810 recounts true),
the light budget **holds in every logged load**, and the FTUE collider raise
is **measured demand, not silent escalation**. The real defects are
elsewhere: (1) a 1024 px one-size cap with no authored-tier mapping, (2)
12,889 surface draws with merge off and a measured-regressed merge lever,
(3) teardown leaks that are *allowlisted* in the gate but *unchecked* in
most standalone probes, and (4) a perf gate that proves markers, not frame
times.

---

## B5-01 — Texture cap floor 810 recounts exact; target set drifted +9, floor is not the weak point [P2, verified]

- Recount (IHDR walk, same target definition as `tools/prebake_texture_cap.py`):
  materials.json 1533 + code 108 + scenes 1 → **1588 unique targets**,
  777 within cap, **810 over-cap non-alpha with valid sidecars,
  1 alpha-exempt, 0 offenders, 0 missing sidecars** — matches
  `docs/reports/logs/final-parallel/texture_cap.log` (`capped: 810`,
  `targets: 1588`) line for line.
- Serial `final/texture_cap.log` (2026-12-09) read `capped: 803` /
  `targets: 1579`; the +7 is real target growth (materials/code additions),
  and the ratchet floor followed it (802→810, `tools/gate_ratchet.json`
  `gates.texture_cap.capped=810`, `alpha_kept=1`, `offenders=0`).
  `tools/check_gate_ratchet.py:1761-1762` enforces `offenders==0` exactly;
  capped is a `>=` floor.
- Soft spot: the floor only counts. A future target that drops *below*
  1024 px (e.g. a 2048 texture replaced by a 1024 one) lowers the true
  capped count without failing anything, and the two dangling literals
  (`T_portrait_%s.png` format string in `game/src/ui/ledger_ui.gd:24` /
  `wardrobe_ui.gd:504`; `T_LootableKeys_SecretChestKey_Wide.png` in
  `game/src/core/xray_overlay.gd:46`, a path that does not exist on disk)
  are skipped silently in non-verbose mode (`prebake_texture_cap.py`
  `_collect_targets`). The xray icon is a dead-path defect the cap gate
  can never see. Fix: pin `dangling` count in the gate (currently 2) and
  fail on any *new* dangling literal.

## B5-02 — Downgrade tiers: one 1024 cap everywhere; authored scalability has 5 levels, port has 3+custom [P1]

- Authored: `extracted/raw/TAT/Config/DefaultScalability.ini` defines
  10 groups × 4 levels (`sg.*.NumLevels=4`, `DefaultEngine.ini:843-853`);
  `PerfIndexValues_ResolutionQuality="50 67 71 75 100"`, and
  `[TextureQuality@…]` sections are **entirely absent** (UE defaults:
  full texture pool, streaming). There is no authored 1024 px cap.
- Port: a single hard 1024 long-edge cap applied three times over —
  import sidecars (`prebake_texture_cap.py:116`), runtime loader
  (`game/src/core/level_loader.gd:310,740-744,810-835`), mobile project
  (`tools/prepare_mobile_project.py:199`, `--texture-cap` default 1024,
  choices 256/512/1024/2048). `game/project.godot` has **no**
  `[importer_defaults]` texture section, so a fresh import of any
  not-yet-capped texture is uncapped until the prebake tool runs.
- Mobile tiers (`game/src/core/mobile_profile.gd:178-253`) cover lights
  (12/24/32), shadows (1/2/4), render scale (0.7/0.85/1.0), LOD bias,
  glow, rain — but **not texture size**. A Performance-tier phone gets
  the same 1024 textures as Quality. The one measured justification
  (`level_loader.gd:305-307`: Guildhall 631 unique textures = 5.95 GB
  RGBA8 at 2048 vs 2.04 GB at 1024, frame 125.7→58.2 ms) is a desktop
  1080p number; no tiered texture budget (e.g. 512 Performance / 1024
  Balanced / 2048 Quality, the UE 50/67/71/75/100 resolution-quality
  analogue) was ever measured or implemented.
- Also verified: runtime `_cap_image` re-derives mipmaps after resize
  (`:830-831`) and the import cap forces `mipmaps/generate=true`, so the
  capped chain is mipped; the tiny-texture guard (`<32px`, `:281-293`)
  stays mip-free by design. The 810 capped targets' source long edges
  span 1025…6400 (max seen 6400); 378 targets sit exactly at 1024 and
  323 at 512 — the cap mostly bites the 2048² class.
- Out-of-scope inventory is honest but permanent: 248 over-cap PNGs in
  `extracted/assets` (75 UI) are never capped and never fail the gate
  (`prebake_texture_cap.py` `_out_of_scope_over_cap`, informational
  only). Correct today (nothing references them), but any future code
  literal pointing at one loads uncapped on desktop until prebake reruns.
  The runtime loader cap is the backstop — which is precisely why the
  import-side cap matters only for load time, not VRAM.

## B5-03 — Draw/mesh census: 64,682 applied of 64,953 authored; 12,889 surface draws; merge is off and was a measured regression [P1]

Guildhall full load (identical in both gate dirs, 21× each):

```
MESH_RECON authored=64953 applied=64682 duplicate=130 name_skipped=30
wardbox=41 moonshape=70 clamp=206 clamp_worst=500.00x mirrored=3329
... mirrored_mesh_bytes=31097388 mirrored_mesh_count=103 mirrored_unbaked=0
PERF_CENSUS meshes=7268 instances=66477 chunk_nodes=6987 plain=3335
multimesh=3933 surface_draws=12889 lights=203 shadow_lights=7-8
occluders=768 collision_shapes=30857 periph_surface_draws=6524
merge_mode=off merge_candidates=0 merge_nodes=0
```

(`final-parallel/e2e.log:2621,2623`; serial twin at `final/e2e.log:217,219`.)

- Shortfall 271 = duplicate 130 + name_skipped 30 + wardbox 41 +
  moonshape 70 — every authored record is accounted for in one of the
  four named buckets; `origin_markers_skipped=0`, `graph_missing=0`.
  Old Manor (24,819→24,180, dup 547) and FTUE (35,742→35,670, dup 68)
  reconcile the same way. No silent mesh loss.
- **Mirrored-waste is the real cost.** 3,329 Guildhall instances have
  negative-determinant bases. They force 103 baked mirrored ArrayMesh
  variants totalling **31,097,388 bytes** plus 464 split batches
  (`level_loader.gd:245-279,3018-3087`): every mirrored MultiMesh batch
  splits in two, and the bake duplicates vertex data per unique mesh.
  `mirrored_unbaked=0` everywhere — correctness holds, but 31 MB of
  duplicate geometry and ~5% more batch nodes is the price of authored
  mirrored placements. The cull-front fast path (312 instances) avoids
  bakes only for single-surface BaseMaterial3D; multi-surface meshes
  always bake. No measured attempt exists to dedupe baked variants
  across levels (cache is per-loader-instance, `:266`).
- **Merge-cell efficiency: the lever is dead and it lost anyway.**
  `merge_mode=off` in 100% of gate logs (candidates/nodes/surfaces all
  0). The only measured run (`docs/reports/perf-structural-wave.md`,
  2026-11-24): surface draws −6.1% (10,642→9,994) but runtime draws
  *rose* ~300 and p50 regressed 55.40→48.81 FPS (door_approach
  20.28→30.91 ms) because merged AABBs overdraw. The report's own
  conclusion — "Do not enable it" — stands. What remains is the cost
  with no offset: 6,987 chunk nodes, 3,335 plain `MeshInstance3D`
  (unbatchable singles) vs 3,933 MultiMesh nodes, and PeripheryA alone
  contributes 12,378 of 64,660 source instances (19%) with
  `periph_range=0` (no cull) in every gate log. HLOD/occlusion is the
  named next step; it has not been attempted.
- GC layer dupes are *not* a waste source: `probe_gc_destruction.log`
  shows 336 authored GC components → 375 placements (336 + 39 merged
  LevelInstance copies), 95 broken layers + 79 leaves on Guildhall_Loot,
  0 collision nodes, and the `A2_MEASURE gc layers=174 leaves=80`
  runtime census (`game/tests/e2e/e2e_a2_playtest.gd:808`) matches
  `level_loader.gd:10229-10334` counting. The 20 static bookcase leaves
  are bound one-to-one from the static batch (`:10286-10323`), not
  duplicated. Spline-family rigid dupes (216 collapsed of 432 records,
  `probe_geometry_placement.gd:222`) are a census note, not geometry:
  distinct-position counting, instances still emit.
- Historical double-free hazard (`docs/reports/audit-20261204-*.md`
  H-H03: async merge failure ignoring `merged_instances < 0`) is **fixed
  at HEAD**: both paths clear the visual skip via `_record_merge_failure`
  (`level_loader.gd:7431-7432` sync, `:10044-10047` async). With merge
  off this is latent, but the contract is now symmetric.

## B5-04 — Leak attribution: run_tests teardown is the only *gate-checked* leak; ~15 suites leak unchecked [P1]

Errscan ceilings (`build/qa/e2e_errscan.sh:134`, allowlist
`build/qa/e2e_errscan_allowlist.txt:64-78`): e2e 26, e2e_a2 2,
run_tests 14. Only these three logs are scanned. Everything else is
free text.

| Suite / log | ObjectDB leaked | Resources in use | RID classes | Gate-checked? |
|---|---|---|---|---|
| `final/run_tests.log` (serial 12-09) | — | — | — | 5 ERROR lines, all save_system; **6 teardown classes absent** |
| `final-parallel/run_tests.log:12013-12022` (12-11) | 7 | 3 | JoltShape×1, DummyMaterial×1, DummyShader×1, DummyMesh×2, VariantPools | Yes — exactly the 6 pinned classes |
| `e2e.log` (both dirs) | 3 | — | SceneCull Instance×3 | Yes (pinned max 1 line) |
| `e2e_a2.log` serial | 8 | 4 | — | Yes (resources ≤2 by line count) |
| `probe_leak.log` / `probe_leak_env.log` | **0** | **0** | — | Marker-only (`PROBE start`), see B5-06 |
| `test_vo_director.log:98` (serial only) | **20** | **10** | — | **No** |
| `probe_blackjack_race.log:82` | 12 | 4 | — | **No** |
| `probe_turret_tracking.log` | 12 | 6 | — | **No** |
| `probe_p1_ward.log:419` | 10 | 4 | — | **No** |
| `probe_turret_120_122.log:75` | 10 | 3 | — | **No** |
| `probe_p1_safe.log` | 8 | 4 | — | **No** |
| `probe_den_spawn.log`, `probe_p1_doors.log`, `probe_route_npcs.log` | 4 each | 1–2 | — | **No** |
| `wave2_probes.log` | 3–4 ×2 runs | 1–2 | — | **No** |

- The `--verbose` attribution on disk (recorded in
  `e2e_errscan.sh:51-56` and `tools/gate_ratchet.json` note, Cycle-2
  Phase D): 7 objects = 1 orphan `Node` (`path=''`), 2 `ArrayMesh`,
  1 `StandardMaterial3D`, 1 `BoxShape3D`, 1 `GDScript`,
  1 `GDScriptNativeClass`. Standalone probes (suites 181, spider-only,
  248 SceneCull-only, 177/182 + collision clean) show no single owner →
  diffuse in-process-body teardown. That attribution has never been
  re-run at HEAD `4acab3c2`; `build/qa/perf/pg1_den_verbose.log` is the
  only `*verbose*` log on disk and contains no leak lines.
- **Serial vs parallel divergence is the live finding.** The ratchet
  note (Cycle-4 Lane D, `326a23dc`, 2026-12-11 00:46) records both
  `run_tests.log`s measuring exactly 5 ERROR lines with "the 6 teardown
  classes fixed in Cycle-3 Wave-1", and `run_tests_min` was lowered
  11→5 on that basis. But `final-parallel/run_tests.log` on disk
  (2026-12-11 01:43, `SUMMARY: fails=1`, EXIT 1) carries all 6 classes
  again (lines 12015–12022), and `final-parallel/e2e_errscan.log`
  (01:51) **fails** — not on leaks but because both parallel logs are
  red (`fails=1`: suite-171 wall-aware + a ratchet-marker self-count).
  So: the teardown classes are *intermittent*, the min-5 pin now
  passes whether they appear or not (ceiling 14 absorbs them), and the
  Cycle-3 "fix" claim is unproven — nobody re-measured 0 for a full
  run, which is the allowlist's own deletion rule
  (`e2e_errscan_allowlist.txt:57-59`).
- `probe_leak.gd` is well-built (frees Den + Guildhall missions, waits
  8 frames for audio threads, clears VFX/weather/theme/animation static
  caches, `game/probe_leak.gd:28-50`) and both its logs end clean — but
  the gate binding is only the `PROBE start` marker
  (`run_final_gates.sh:584`, `run_gates_parallel.sh:181,192`). A
  returned `ObjectDB leaked` warning would not fail it. The dirtiest
  suite on disk, `test_vo_director` (20 ObjectDB / 10 resources),
  appears in the serial dir only and is bound by nothing but its own
  `fails=0`.

## B5-05 — Budgets: light holds everywhere; FTUE collider raise is measured demand [verified, P2 note]

- **Light budget enforcement: clean.** Every `TAT-2 gate lights:` line
  in both dirs satisfies `generic ≤ budget` exactly (Guildhall
  191+1 rect = 192 total against `budget=191` generic / 193 total,
  forced=8, hero_shadows=6; Den/ward probes 96/96; fixtures 6/6, 7/8).
  The 160→193 raise (`mobile_profile.gd:18-27`) is owner-decided with
  the arithmetic recorded (187 bubbles − 3 forced-lit + 8 forced + 1
  rect = 193) and `probe_render_t07.log` confirms 914 authored records
  → 192 instanced, 187/189 bubbles covered, 6 hero shadows kept. This
  is a *spending* budget, correctly enforced (water-filled per bubble,
  not an energy-rank cut).
- **FTUE collider budget: port escalation, but an honest one.** The
  warning (`level_loader.gd:4341-4349`) fires because the default
  partition (31,400 building / 600 curb / 32,000 total, `:354-376`)
  cannot hold FTUE. Measured reality in
  `final-parallel/probe_collision_authored.log:6209`: FTUE emits
  **37,630 shapes** (34,680 placed instances, coverage 0.869,
  dropped=0) — under the raised 40,000/44,000 caps with ~2,370 building
  shapes of headroom. The in-code rationale (`:371-373`, "34,201
  authored meshes… dropping 6,201 shapes") is stale arithmetic
  (34,201 was a mesh count; the shape demand is 37,630 and the Guildhall
  precedent at `:362-369` shows how the split was measured), but the
  mechanism is logged, map-scoped (`/FTUE/` path match), and the probe
  asserts `dropped==0` per map. Not authored — UE5 has no such budget —
  but not silent either. P2: update the stale comment numbers and add a
  ratchet pin that FTUE `shapes=` stays ≤ 40,000 (today only
  `dropped==0` is asserted; a future map growth past 40k would degrade
  coverage silently).
- Guildhall collider demand (30,857 shapes, `PERF_CENSUS`) sits 543
  under the 31,400 building cap — the same headroom class as FTUE.
  Both budgets are one content addition away from the cliff, and only
  the log warning stands between "over budget" and "dropped colliders".

## B5-06 — Perf guards: the contract gate proves markers and machinery, never a frame time [P1]

`build/qa/test_perf_guard.sh` (87 checks, `PERF_GUARD_TEST PASS`) is a
strong *contract* test and a weak *performance* test:

- What it proves: thermal/RSS decision exits (8/9/2) on synthetic
  readings, arg validation, and — by static grep — that
  `run_perf_matrix.sh` *contains* the sampler, `VmHWM` reads,
  `MemoryMax`/`MemorySwapMax=0` scope lines, and stamp verification.
  It starts no game and touches no GPU (its own header says so).
- What the wrapper enforces on a real run (`run_perf_matrix.sh:972-985`):
  presence of the three marker lines (`PERF_CONFIG `, `PERF_SUMMARY `,
  `PERF_DONE `), thermal abort, and RSS ceiling. It does **not** parse
  `PERF_SUMMARY`'s p50/p95/1%-low values against any threshold.
  `perf_matrix_runner.gd:453` emits real percentiles; nothing compares
  them to a budget. A run at 200 ms/frame exits 0 exactly like one at
  16 ms.
- Consequences already visible: `docs/reports/perf-structural-wave.md`
  could state "Performance preset is not 60 FPS" (p50 58.77 but 1% low
  27.53) only as prose — the harness that produced those numbers has no
  pass/fail vocabulary for them. And the two measured regressions on
  record (merge cells, PeripheryA range) were caught by a human reading
  pose JSON, not by a gate.
- Smaller holes: the duplicate assertion
  `expect_grep "memory scope disables swap" 'MemoryMax=$MEM_MAX'`
  (`test_perf_guard.sh:112`) greps the wrong pattern for its label (the
  real `MemorySwapMax=0` check is the next line, `:114`) — harmless
  today, but it means one of the 87 checks does not test what it claims.
  The `--guard-check`/`--rss-check` synthetic paths exercise the
  decision functions, not the sampler process; a broken sampler that
  still prints `PERF_THERMAL_SAMPLE` passes the contract.
- Fix shape: add a `--perf-budget` mode (or a ratchet-bound JSON
  consumer of `PERF_SUMMARY`) pinning p50 ≤ 16.67 ms and 1%-low ≥ 30
  FPS for the shipped high/1080p config, wall-clock warm-up excluded,
  on the host compositor only (Xvfb numbers are documented
  non-comparable, `perf-structural-wave.md`). Until then every
  "perf" claim in this repo is marker-only.

---

## Summary table

| ID | Sev | Finding | Evidence |
|---|---|---|---|
| B5-01 | P2 | Cap floor exact (810); dangling literals invisible to gate | recount 1588/777/810/1/0; `texture_cap.log` both dirs |
| B5-02 | P1 | Single 1024 cap; no texture tiers vs authored 4-level scalability; mobile tiers skip textures | `DefaultScalability.ini`; `mobile_profile.gd:178-253`; `project.godot` no importer defaults |
| B5-03 | P1 | 12,889 surface draws, merge off (measured regression), 31 MB mirrored bakes, periph uncullled | `MESH_RECON`/`PERF_CENSUS` e2e.log; `perf-structural-wave.md` |
| B5-04 | P1 | Teardown leaks gate-checked in 3 logs only; ~15 suites leak unchecked (worst 20 ObjectDB); Cycle-3 "fix" unproven, classes recur in parallel log | errscan allowlist:64-78; per-suite table above |
| B5-05 | P2 | Light budget holds; FTUE raise measured (37,630 shapes) but comment stale, no cap pin | gate-lights lines; `probe_collision_authored.log:6209` |
| B5-06 | P1 | Perf gate = markers + static greps; no frame-time threshold anywhere | `test_perf_guard.sh`; `run_perf_matrix.sh:972-985` |

Not verified (no Godot run permitted): current-HEAD verbose leak
attribution, any frame-time number, `prepare_mobile_project.py` import
output (manifest `build/mobile_manifest.json` on disk is stale:
`assets_copied=2963`, 2.2 GB source, no tier field).
