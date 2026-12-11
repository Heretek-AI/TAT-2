# B5 fix report — perf/memory (audit2_perf.md follow-up)

HEAD `4acab3c2` + dirty tree preserved (incl. dump2's files untouched).
No commits. Godot serialized via `tools/godot_locked.sh`.

## B5-06 P1 — DONE (code-closed)

`build/qa/run_perf_matrix.sh` now parses `PERF_SUMMARY` frame times and
fails closed (exit 10) when any percentile exceeds its ceiling or is
unparseable, in addition to the existing marker/thermal/RSS checks.
Defaults derived from the canonical host high/1080p baselines on disk
(`build/qa/perf/perf_*_high_1080.log`, `docs/reports/perf-structural-wave.md`):
worst legitimate aggregate p50 19.612 ms / p95 28.652 ms / p99 33.582 ms /
1% low 27.14 FPS → ceilings **p50 ≤ 22 ms, p95 ≤ 30 ms, p99 ≤ 38 ms,
1% low ≥ 25 FPS** (regression ceilings, not a 60 FPS claim). New
`--perf-budget-check=<log>` synthetic mode mirrors `--rss-check`.
Test-first: pre-fix the flag was `unknown argument` (exit 2) and a 200 ms
fixture passed the marker-only logic; post-fix:

```
PERF_BUDGET_CHECK ... p50_ms=200.000 ... result=fail ...  -> exit 10
PERF_BUDGET_CHECK ... p50_ms=18.050 p95_ms=23.155 p99_ms=26.249 one_percent_low_fps=35.31 samples=2345 ... result=ok -> exit 0
PERF_BUDGET_CHECK ... unparseable: Expecting value ... result=fail -> exit 10
build/qa/perf/perf_merge_high_1080.log -> FAIL p95 33.177 > 30, p99 42.153 > 38, 1% low 20.64 < 25 (exit 10)
build/qa/perf/perf_baseline2_high_1080.log -> ok (exit 0)
PERF_GUARD_TEST PASS checks=96 fails=0   (was 87; +9 budget fixtures)
```

Also fixed the mislabelled duplicate grep at `test_perf_guard.sh:112`
(labelled "disables swap", grepped `MemoryMax=$MEM_MAX`) → now greps the
real `--property=MemorySwapMax=0` probe.

## B5-04 P1 — DONE (attribution) + guard; one class spec'd

`test_vo_director` worst-suite attribution: **not reproducible at HEAD**.
4× `--verbose` + 3× plain runs all exit clean (0 leaked lines); the
parallel log (12-11) is likewise clean. The serial log's `20/10` is from
2026-12-09, predating the audio-manager teardown hardening wave
(`cleanup_on_exit()` frees voice players with `player.free()`, not
`queue_free()` — audio_manager.gd:560-632). The suite's own shapes are
innocent: `VoDirector`/`AudioWwise` are `RefCounted` (no ObjectDB leak),
`FakePlayer`×2 are `queue_free()`d with 4-frame waits (:693-700), and
`_finish()` pumps 8 frames after `cleanup_on_exit()` (:703-710).
`run_tests --verbose` could not be completed within the 600 s budget
(reached suite 189/251, exit 124) — the 6 teardown classes
(JoltShape×1, DummyMaterial×1, DummyShader×1, DummyMesh×2, VariantPools)
remain intermittent and owner-unattributed; treat as diffuse
in-process-body teardown noise (7 objects per the Cycle-2 Phase D
attribution in `e2e_errscan.sh`).

Closable slice landed: leak lines now **fail the gate** instead of
passing on markers. `run_final_gates.sh` gains `gate_no_leaks` (wired
after `probe_leak` and `test_vo_director`); `run_gates_parallel.sh`
`run_one` fails (rc=5) for the measured set (probe_leak[_env],
test_vo_director, probe_p1_safe/ward/doors, turret_tracking,
turret_120_122, blackjack_race, den_spawn, route_npcs, wave2_probes).
`run_tests`/`e2e*` stay under `e2e_errscan` measured maxima (not zero) —
deleting those rows needs a full 0-measure run (allowlist rule).

Per-suite attribution table (follow-up tickets, do not mass-fix blind):

| Suite | ObjDB/Resources (logs on disk) | Owning file (hypothesis) |
|---|---|---|
| test_vo_director | 20/10 serial (12-09), 0 now | fixed upstream; guarded |
| probe_blackjack_race | 12/4 | probe body teardown |
| probe_turret_tracking | 12/6 | probe body teardown |
| probe_p1_ward | 10/4 | probe body teardown |
| probe_turret_120_122 | 10/3 | probe body teardown |
| probe_p1_safe | 8/4 | probe body teardown |
| probe_den_spawn / probe_p1_doors / probe_route_npcs | 4 each | probe body teardown |
| wave2_probes | 3-4 ×2 runs | probe body teardown |
| run_tests | 7/3 + 6 RID classes (intermittent) | diffuse; Phase D attribution stands |

## B5-02 P1 — DONE (runtime tiers); importer leg spec-only

Authored truth (from dump): `extracted/raw/TAT/Config/DefaultScalability.ini`
defines 10 groups × 4 levels (`sg.*.NumLevels=4`, DefaultEngine.ini:843-853)
but ships **no `[TextureQuality@N]` sections** — UE defaults are full pool +
streaming, no px cap. The port's 1024 cap is a measured desktop PG-1 number
(level_loader.gd:305-307), never tiered.

Landed: `MobileProfile.texture_cap()`/`texture_cap_for_tier()` —
PERFORMANCE 512 / BALANCED 1024 / QUALITY 2048, desktop always 1024;
`level_loader._resolve_texture_budget()` falls back to the tier cap
(`TAT2_TEX_CAP` still wins); `prepare_mobile_project.py` records
`texture_caps_by_tier` in the manifest. Test-first in
`test_perf_structural.gd` (`_test_texture_tiers`, RED `Nonexistent
function 'texture_cap'` → PASS ×4 verbatim). Importer leg is spec-only:
Godot importer defaults are per-project (`process/size_limit`), so a
per-tier clamp cannot be expressed headless-verifiably beyond the runtime
cap; recommend a follow-up that bakes three import variants or pins one
import cap (512) with the runtime tier handling Quality (≤2048 textures
downscaled at load). `game/project.godot` still has no `[importer_defaults]`
texture section (桌面 uncapped until prebake; runtime cap is the backstop).

## B5-03 P1 — BLOCKER (no regression; lever measured-bad, stays off)

Merge gate: `TAT2_MERGE_CELLS` is env-only QA (level_loader.gd:384,766-775,
accepts exactly `"plain"`), **off by default by design** — introduced off in
`649758d5` (W1p prototype), never defaulted on. No flag/default regressed:
gate logs showing `merge_mode=off` are the shipped config, and the one
measured on-run regressed (surface draws −6.1% but p50 55.40→48.81 FPS,
door_approach 20.28→30.91 ms — `docs/reports/perf-structural-wave.md`).
Enabling it would reintroduce that regression, so no code change (never
weaken a ceiling to go green). The suite (`test_perf_structural.gd` merge
cases) passes its cleanups. PeripheryA culling is the same class:
`TAT2_PERIPH_RANGE` env-only QA lever (accepts 0/100/120/150), measured
"not a proven win" in the same report; shipped config keeps range 0.
Next real step remains HLOD/occlusion (preserves per-item culling), not
merge. Mirrored bakes (31 MB / 103 variants) unchanged — correctness holds
(`mirrored_unbaked=0`); dedupe across levels is a follow-up ticket.

## B5-01 P2 — DONE

`xray_overlay.gd:46` dead literal `.../Icons/T_LootableKeys_SecretChestKey_Wide.png`
(path does not exist) → corrected to the real extracted location
`.../Icons/Rewards/Misc/T_LootableKeys_SecretChestKey_Wide.png` (exists,
2048x1024). `_belt_key_texture()` (`ResourceLoader.exists` guard) now
resolves the authored key texture instead of always falling through to the
glyph. `probe_xray_wave2.gd`: `XRAY_WAVE2 PASS checks=29`, belt-key icon
checks OK. (The audit's other dangling literal, `T_portrait_%s.png` format
string in ledger/wardrobe UI, is out of B5-01's named scope — follow-up.)

## B5-05 P2 — DONE

Stale FTUE comment (level_loader.gd:371-373) rewritten with measured
numbers: FTUE emits **37,630 shapes** (34,680 placed instances, coverage
0.869, dropped=0) under the raised 40,000 building cap (~2,370 headroom);
the old "34,201 authored meshes / dropping 6,201" conflated mesh count
with shape demand. Shape-cap pin added to `probe_collision_authored.gd`:
ftue `shapes > 44_000` fails (the raised total cap) — a future growth past
the cap now fails loudly instead of degrading coverage silently.
Re-run verbatim: `COL_MAP map=ftue ... shapes=37630 ... COL_MAPS PASS
maps=3 min_coverage=0.869 dropped=0`.

## Verification tails (verbatim)

- `test_perf_guard.sh`: `PERF_GUARD_TEST PASS checks=96 fails=0`
- `test_perf_structural.gd`: `PERF_STRUCTURAL_SUMMARY: fails=0` (texture tiers PASS ×4)
- `test_vo_director.gd`: `VO_DIRECTOR_SUMMARY: fails=0 checks=64`, no leak lines (7 runs)
- `probe_xray_wave2.gd`: `XRAY_WAVE2 SUMMARY: fails=0 checks=29`
- `probe_collision_authored.gd`: `COL_MAPS PASS maps=3 ... dropped=0` (ftue shapes=37630)
- `run_tests.gd --verbose`: **killed at 600 s (exit 124)** at suite 189/251 — not verified to completion.
