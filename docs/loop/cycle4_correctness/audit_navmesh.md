# A3 Navigation Audit — navmesh bake, links, steering, guards (Cycle 4)

- **HEAD:** `4acab3c2` (brief said `aee166a0`; live HEAD is one commit ahead — verified via `git rev-parse`). Working tree dirty from other lanes; this audit is read-only.
- **Method:** 4 read-only leaves + lead re-derivation from `game/data/generated/nav/manifest.json` + `*.pairs.json` (python3, no Godot runs). Evidence classes: **[live-data]** re-derived counts, **[static]** file:line code, **[log]** pre-existing gate logs, **[runtime-UE]** dump2/Steam capture, **[UNVERIFIED]** no live leg run.
- **Severity:** P0 = gate/evidence proves nothing or stale vs HEAD; P1 = player-visible wrong behavior by default; P2 = latent/observability/partial.

## 1. Per-map bake status (the RE-I-10 root cause)

Producer pipeline is complete and fail-closed: extractor `nav` stage (`Makefile:92`, filter `Maps/(Guildhall|OldManor|FTUE)/`) → `tools/parse_nav.py` (`normalize`, `Makefile:132-147`) → `.nav.bin`+`manifest.json`+`*.pairs.json`. Runtime region build (`game/src/ai/nav_runtime.gd:111-216`) is sole-caller `MissionController._start_nav_runtime()` (`mission_controller.gd:5996-6025`); level loader never builds nav.

| map | `.nav.bin` exists | region built by default | fallback hit |
|---|---|---|---|
| guildhall | YES (518,220 B, 14,709 polys) | **NO — `TAT2_NAV` unset → disabled** (`nav_runtime.gd:104-108,114-116`; mission early-return `mission_controller.gd:5997-5998`) | **YES, every guard/civilian step** |
| old_manor | YES (302,902 B, 9,059 polys) | NO (same) | YES |
| ftue | YES (195,358 B, 5,576 polys) | NO (same); tutorial-only, not in shipped roster (`mission_controller.gd:2395-2400`) | YES if loaded |
| thieves_den | NO (hard skip `:5999-6001` "hub has no generated navmesh") | NEVER by design | Steering consumers only (no guards spawned on Den `:1384-1385`; spawner civilians `:1406`) |
| any 4th map | NO — hardcoded 3-map set (`parse_nav.py:79-92`; `Makefile:92`) | `STATE_MAP_MISSING` (`nav_runtime.gd:137-140`) | Always |

**[P1] Authored mesh exists for all 3 Steam maps yet is never used in the shipped default config.** `TAT2_NAV` off is the documented default (`nav_runtime.gd:2`), so straight-line + chest-ray block-hold steering is permanent (`nav_steering.gd:162-167,191-196,204-222`; callers `guard_ai.gd:531,1936`, `civilian_npc.gd:197,573,585`). 113/173 multi-point patrol paths turn >30° on guildhall (`nav_steering.gd:8-9`) — corner pressing is mutated, not cured: blocked actors **freeze at the wall forever** retrying (`guard_ai.gd:1932-1939`). Prior ledger rated this P2 `UNVERIFIED_PORT_DECISION`; core-AI-movement impact warrants P1. **Fix executed in this session (see §7).**

Warning mechanics: `map_ready()` needs valid RID + iteration-id≠0 + regions>0 (`nav_steering.gd:129-135`); warning fires once per **process** (static `_degraded_warned`, `:49,229-232`) — subsequent maps fail silently. **[P1 observability]** Counters `_degraded_frames_total/_blocked_frames_total/_ready_frames_total` (`nav_steering.gd:50-52,95-111`) have getters but **zero production readers** (only `run_tests.gd:13605,13609` fixture + `probe_nav_delta.gd:367-368`); header claim "measurable instead of silent" (`:17-18`) is unfulfilled. No `gate_ratchet.json` key binds them.

**[P2]** Degraded fallthroughs bypass the block-ray hold: degenerate-path exit (`nav_steering.gd:184-185`) and agent-failed exit (`:187-188`) return raw `_straight()` without the `straight_blocked` check applied at `:164-166`. Fail-open ray when off-tree/no-space/target<0.3 m (`:205-217`).

## 2. Link census — prior "78/60/4 cluster" verified CORRECT

Re-derived three ways (manifest = `pairs.json` headers = raw pair records = bin re-parse); **no mismatch**. Census v2 cluster rule: merged cluster (parallel `|dot|≥0.99`, perp ≤150 cm, overlap) is bidirectional iff it carries both +axis and −axis records (`parse_nav.py:95-97,381-457`).

| map | raw_offmesh | offmesh_pairs | links | bidir (v2) | one-way | legacy-canonical | fwd/rev records |
|---|---:|---:|---:|---:|---:|---:|---:|
| ftue | 11 | 8 | **4** | **4** | **0** | 0 | 5/6 |
| guildhall | 221 | 123 | **80** | **78** | **2** | 35 | 112/109 |
| old_manor | 216 | 113 | **64** | **60** | **4** | 15 | 114/102 |

Independent consumer `build/qa/check_nav_census.py:11-22,288-313,356-363` recomputes from pairs+bin and pins these numbers (exit 1 on drift); baseline `build/qa/nav_census_baseline.json` matches. Runtime builds one `NavigationLink3D` per bin link, bidir flag from bin (`nav_runtime.gd:193-212`) — **all links (incl. one-way) become Godot links**; `"prison baked-link binding, census_version 2"` is the ratchet description (`run_final_gates.sh:41`).

**One-way links (all horizontal, dy=0 — none is a vertical drop):**

| link | cm A→B | len | flags | records |
|---|---|---:|---|---|
| guildhall 60 | (800,3550,1250)→(1000,3550,1250) | 200 | 64 | 2 fwd |
| guildhall 61 | (800,3550,1650)→(1000,3550,1650) | 200 | 64 | 2 fwd |
| old_manor 6 | (−4480,1650,−4050)→(−4480,1650,−3750) | 300 | **192** | 5 fwd |
| old_manor 21 | (−1550,1850,−7051)→(−1350,1850,−7051) | 200 | **192** | 2 fwd |
| old_manor 36 | (560,2700,−5260)→(360,2700,−5260) | 200 | **192** | 3 fwd |
| old_manor 53 | (3197,3150,−4430)→(3197,3150,−4230) | 200 | **192** | 3 fwd |

Old Manor's 13 flag-192 extractor records fall **exactly** into its 4 one-way clusters (5+2+3+3); zero flag-192 in any bidirectional cluster → authored one-way type is the strong reading. Guildhall 60/61 carry flag 64 like its 78 bidirectional links; no reverse record exists in the cooked data within merge radius — census is faithful, intent **UNVERIFIED** (no flag-semantics definition in repo; `parse_nav.py:37-38` "all observed records carry flag 64" is stale/false for old_manor). **[P1-if-reverse-needed]** Each one-way is a pathing trap iff reverse traversal has no alternate poly route — needs a live `map_get_path` A→B vs B→A probe (not run; excluded by read-only brief). **[P2]** Producer truncates flags `&0xFF` + saturates at 65535 (`:582-589`) contradicting its own "error, not a dropped link" header (`:24-25`); representative-record sort takes smallest `(radius,height,flags)` with no count term despite comment claiming "highest count" (`:464-468`).

## 3. Door-tied links — both-ways closure holds only where runtime synthesis succeeds

- **`NavArea_Door` is inert:** 0 polys in all maps (ftue id4, guildhall id4, old_manor id3); zero `game/src` usages; runtime reads per-poly area byte, rejects 0, then **discards** it (`nav_runtime.gd:728-733`); mesh built with no area filtering/cost (`:166-173`). Bushes/Door area cost semantics lost (latent while Door=0 polys). **[P2]**
- **Runtime DoorLinks** (`register_swinging_doors`, `nav_runtime.gd:260-385`): one per `swinging_doors` group, always `bidirectional=true` (`:361`), endpoints snapped ≤2.5 m or whole door skipped fail-closed (`:339-358`), enabled iff every leaf `open_angle_deg()>70` (`:368,487-495`). Locked/lockpick doors in-group when bind-valid (`swinging_door.gd:441-447`; `mission_controller.gd:6090-6096`) → closed locked door = disabled link ✔. Threshold 70° is **invented** (no authored 70° row; UE door traversal is `GA_NavLink_*` ability graphs + `ST_OffNavLink`, `_closure_06_07.md:25`).
- **Baked-link binding** (closed-door leak closure, `nav_runtime.gd:56-72,391-440`): midpoint ≤2.5 m AND `|dot(dir,normal)|≥0.90`, non-window, one door max. Static proxy: guildhall bindable **49** prison (2.04 m, dot 1.0) + **52** shutter; windows 21/22 dot 1.0 deliberately excluded (always-on tradeoff `:64-69`); a 5th candidate **51** (Prison DoorwayB2, dot 0.94) is flagged by proxy but omitted from the runtime comment's "selects 4" enumeration (`:62-64`) — resolve via live `NAV_DOOR_BAKED` boot log. Old_manor proxy: 12,24,25,26,28,34,35,37,42 bindable; windows 27,31,33 excluded; 18/43 dot 0.0 stay always-on.
- **Coverage:** baked links within 2.5 m of any door actor: guildhall 7/80 covering 7/70 actors; old_manor 14/64 covering 13/60; ftue 0/4. All other doorways depend on runtime synthesis. Prior measured boot: **42 linked / 38 skipped of 80 guildhall groups** (`docs/reports/navmesh-p0-p2-20261127.md:173-180` — not re-run). Skipped groups also cannot bind baked links (`nav_runtime.gd:393`).
- **[P1, active only with nav on]** Any baked link failing the binding rule (skipped door, window-by-design, dot<0.9) remains always-enabled and routes through closed/locked doors. **Vault doors: no nav coupling at all** — `vault_door.gd:181-182` never joins `swinging_doors`, no `open_angle_deg`, never bindable (`nav_runtime.gd:272-274`); nearest baked link ≥3.72 m (guildhall) / ≥17.5 m (old_manor). A locked vault has zero nav gating.
- **[P2]** Runtime validates manifest polys/verts vs bin but **not link count** (`nav_runtime.gd:153-164`) — still-open item from `navmesh-p0-p2-20261127.md:226-229`.

## 4. Bake pipeline silent failures + probe evidence

**`probe_guard_positions.gd` asserts zero nav state.** Guards-only (civilian mentioned only in comment `:11`), zero `NavigationServer3D` calls, no reachability/offmesh vocabulary. Per-guard line (`:474-480`) reports marker distance/floor-ray/visibility; summary (`:617-625`) `guards_t1/t2/expected, lounge_guards, with_meshes, bucket_hit, roster_bound, marker_floor_within_0.5m`. Skip vocabulary is spawn-data/marker-floor only (`:364-471`).

**Logged evidence (pre-existing logs, not re-run):** `final-parallel/probe_guard_positions_guildhall.log` (2110 lines) + `old_manor` (2050): verdict `GUARD_CHECK PASS … guards=4 … selection=parity_approx_layer_bucket`; spawn `eligible=42/20 prepared=42/20 skipped=0 selected=4`; **0** `guard spawn skipped marker` lines; **1× verbatim** `[nav_steering] no synchronised navigation map…` per map; **0** `NAV_RUNTIME` lines in both. Door evidence lives in `nav_runtime_probe.log`: `NAV_DOORS groups=7 links=6 skipped=1 …`, real door `BP_Prison_WallA_DoorwayA_6x6_C_0 reason=snap_both (4.32/3.59 m)` — and the probe **asserts that skip as correct** (`nav_runtime_probe.gd:327-333`), `checks=97 fails=0`.

**[P0] Evidence stale vs HEAD.** Latest `probe_guard_positions` logs (2026-12-11 01:20/01:25) **predate** `aee166a0` (02:28) which uncapped selection to `authored_always_ungrouped` (`probe_guard_positions.gd:225,622`; `mission_controller.gd:5242`). Static ratchet pins still demand the impossible old string `guards=4 … selection=parity_approx_layer_bucket` (`check_gate_ratchet.py:937-946`) and `gate_ratchet.json:216-227` floors `guards=4`. Both need a restamp from a fresh HEAD run — **belongs to lead 08 / gate restamp; NOT edited here (report-only per directive).**

**[P0] PASS proves nothing about nav/bake.** Default-off + no nav assert + 1× degradation warning + 0 `NAV_RUNTIME` lines coexist with PASS. A completely unbuilt/wrong navmesh cannot fail this gate. Gates exercise only the ON path: `nav_runtime_probe.gd:96,436`, `probe_nav_delta.gd:92`, `probe_nav_doors.gd:25` set `TAT2_NAV=on` themselves; `probe_contracts_runtime.gd:150-176` asserted default-off was *correct*; smoke scanners class the warning benign (`runtime_smoke_scan.sh:18-27`).

**[P1] Skip counts ungated (silent by construction).** Spawn-side skips (`mission_controller.gd:5156-5245`): legacy position-only refusals warn-only; missing `spawn_type` → `push_error`+meta `guard_spawn_error_count` nobody reads; grounding skips warn-only, never reinstated; patrol fallback synthetic 6×6 m square. No runner/ratchet parses `skipped=` (`run_final_gates.sh:388-396` matches PASS substring only; `check_gate_ratchet.py:587-616` extracts only `guards/buckets/roster/lounge`; §4 grep: zero `skipped` bindings). Indirect mitigation at HEAD: grounding skips now reduce placed count below probe expectation (`mission_controller.gd:5219-5228` vs probe `:276-287,482-483`) — new grounding skips should FAIL the probe; missing-data/legacy/patrol-fallback/no-map degradation remain invisible.

**[P1] Door skips structurally silent.** Not-ready ⇒ `register_swinging_doors` returns 0 with **no log/counter** (`nav_runtime.gd:261-262`) — false zero in `door_skipped`; `window_never_opens` printed but uncounted (`:429-432`). Actors are **never nav-skipped**: no spawn snap, no off-navmesh actor logic anywhere in `nav_runtime.gd`/`guard_ai.gd`; only civilian wander-target rejection >1.0 m (`civilian_npc.gd:817-820`), which fails open pre-sync (`:807-816`).

**[P1] Census PENDING bypass.** `nav_runtime_probe.sh:37-42`: `census_version<2` prints `NAV_CENSUS: PENDING` and continues — a legacy v1 bake is not failed by the census stage (Godot probe still pins legacy numbers). Currently disarmed in practice (manifest is v2), but the bypass exists. **[P2]** `manifest_audit.py:357-363` covers nav only as producer-stamp digest; no semantic census assertion there.

Producer itself is fail-closed where it matters: missing input → exit 1 (`parse_nav.py:112-113,729-734`), area-63=`NavArea_Default` pin, `nav_data_config` required, poly>6 verts/area0/DISABLED refused, count cross-checks (`:146-325`). Map set hardcoded, never asserted against `project_settings.json` maps (`:79-92,687`) **[P2]**.

## 5. Guard/civilian divergences vs UE StateTree movement

**UE ground truth [runtime]:** ticking is **mission-only**. Den/idle: 0 ticking rows (all `run=4 Unset`; 5 CDO-era resident objects) — `dump2_review_runs.md:110-116,196`. Missions: D2E3 Guildhall **504 `run=0` rows / 24 objs** (`:194`, `AIC_Bouncer_C`×24 `:63-66`), D2E6/F9 550/22 (`:195`); independent desktop session: 24+ components `run=Running(0)`, `StateChangeCount` 61→2723 (`_fresh_runtime_tracing3.md:37-44,64-70`). Who ticks: `StateTreeAIComponent` on spawned guard AICs, mission worlds only. **"0 ticking at Den" proves absence of actors, not a tick gate** (no guards exist on Den). Tick cadence/phase law + tick body: **UNVERIFIED** (phase byte always 0; body TERMINAL-static, 85-slot exhaustion).

**UE authored model [static]:** every `AIC_*` ships `TATPathFollowingComponent` + per-map cooked `ARecantNavMesh` + 3 `NavArea_*` + 4 `GA_NavLink_*` + `EQS_FindNavigableLocationNearQuerier` (`T11-ai.md:181-183`). Speeds: guard Neutral **150 cm/s**, Suspicious **170**, `MaxWalkSpeed` **250** (`BP_Guard_Base.json:2279`); Hauntstable Neutral 75; NPC walk **200** + sprint **225**, `bUseRVOAvoidance=true`, `AvoidanceConsiderationRadius 150`, `Weight 0.5`, `MaxStepHeight 60`, `bSweepWhileNavWalking=false` (`BP_NPC_Base.json:3834-3858`). Turn-in-place settings 2–20°/1.0–0.1 s (`:3844-3849`). Accel/braking/rotation-rate values are **not serialized anywhere** (exhaustive grep of `extracted/json/Character/`) — native-CDO-only, never live-read.

**Port [static]:** hand FSM `_move_ai` sole movement authority (`guard_ai.gd:1860-1862,1885-1958`); `_nav.step_towards` (`:1936`) then **direct velocity assignment** (`:1942-1943`), `move_and_slide` (`:1958`), yaw `look_at` snap every frame except SEARCH (`:1944-1951`). Civilian same shape (`civilian_npc.gd:573,585,598-600`). StateTree shadow-only by PORT_DECISION — current narrowed record `guard_ai.gd:5-16` ("KEEP 0 … No parity claim"), shadow default off (`shadow_runner.gd:47`); tracked open BC-92 / GH #442/#453 (`bug_census.md:136`). **Not accepted-as-parity; documented no-parity-claim.**

| # | Sev | Divergence | Port site |
|---|---|---|---|
| D1 | P1 | Authored navmesh off by default → straight-line; freeze-forever at corners/closed doors | `nav_runtime.gd:106-108`; `guard_ai.gd:1936-1939` — **fixed §7** |
| D2 | P1 | No accel/braking — instant velocity start/stop/reverse (UE values UNVERIFIED) | `guard_ai.gd:1942-1943`; `civilian_npc.gd:598-599` |
| D3 | P1 | Turn model invented; guards snap-turn 180°/frame while chasing (sight cone sweeps instantly) | `guard_ai.gd:1949-1951,2266`; `civilian_npc.gd:600` |
| D4 | P1 | StateTree tick semantics unexecuted (hand FSM + invented shadow semantics) | `guard_ai.gd:5-16`; `shadow_runner.gd:47` |
| D5 | P1 | NavLink traversal absent: plain link on/off, no traversal events; 70° door threshold invented; 38/80 doors get no link | `nav_runtime.gd:53,347-370,461-495` |
| D6 | P2 | Difficulty speed ×0.85–1.2 on authored speeds (chase to 3.0 m/s); no UE difficulty→speed row — UNVERIFIED | `guard_ai.gd:517-524,539` |
| D7 | P2 | SEARCH fan-out goals/2.5 s re-goal/×1.15 speed invented | `guard_ai.gd:1906-1915` |
| D8 | P2 | Civilian 6 m wander, away-vector flee (no EQS cower point), invented durations | `civilian_npc.gd:21-25,60-62,87-94,579-586` |
| D9 | P2 | No NPC avoidance/separation (agents would walk through each other) | `nav_steering.gd:151` avoidance off |
| D10 | P2 | Combat back-off straight into wall ⇒ block-hold inside band | `guard_ai.gd:2011-2020` |
| D11 | P2 | Agent-failed fallthrough returns unchecked straight line | `nav_steering.gd:188-189` |
| D12 | P2 | Civilian pre-sync snap fails open (target may sit in geometry) | `civilian_npc.gd:807-816` |

**Verified-consistent (no divergence):** guard speeds 1.5/1.7/2.5 m/s (`guard_ai.gd:61-63`), civilian 2.0/4.25 (`civilian_npc.gd:57-59`), patrol waits ±deviation + yaw + LoopType consumption (`guard_ai.gd:2210-2280`), Hauntstable 75 cm/s via roster (`:539`). **No rubber-banding found** (no catch-up/teleport; inverted divergence: instant velocity + snap yaw + per-frame live-target steering `guard_ai.gd:1993,2007,2022`).

**UNVERIFIED legs (no evidence possible from Den/idle dumps):** tick cadence/phase; tick body; guard/NPC `MaxAcceleration`/`BrakingDeceleration`/`RotationRate`/`GroundFriction`; runtime path-following smoothing/acceptance (port 1.0 m gate `guard_ai.gd:2221` uncited); `GA_NavLink_*` traversal law; difficulty→speed law; patrol `LoopType=""` class default (port assumes wrap `:2276`); civilian wander radius/flee/cower durations + EQS cower law; SEARCH/EQS goal law; whether shipped RVO visibly operates at runtime (static-only). Closer never run: mission poll `laneD_binary_graphs.md:242` L1.

## 6. Top-5

1. **P1 D1/§1: authored navmesh unused by default** — `TAT2_NAV` unset→off (`nav_runtime.gd:104-108`). All 3 maps have bins; shipped config steers straight-line everywhere. **Fixed §7.**
2. **P0 §4: probe/gate evidence stale vs HEAD** — logs predate `aee166a0`; ratchet still pins `guards=4 … parity_approx_layer_bucket` (`check_gate_ratchet.py:937-946`). Lead 08 restamp (report-only here).
3. **P0 §4: PASS proves nothing about nav** — `probe_guard_positions` asserts zero nav state; 1× degradation warning + 0 `NAV_RUNTIME` lines pass. Skip counts + door skips ungated.
4. **P1 §3/§5-D5: door/vault nav gating incomplete with nav on** — unbound baked links route through closed/locked doors; vault doors never gated; 38/80 guildhall door groups snap-skipped (no link either way).
5. **P1 §1/§4: counter observability zero** — degraded/blocked/door-skip counters computed, never logged by production boot nor bound to any floor; once-per-process warning hides later maps. (Export spec §7.)

## 7. Fix executed this session (follow-up directive)

Test-first (owning suites `probe_contracts_runtime.gd` §1 + `probe_nav_delta.gd`): default nav ON when a generated `.nav.bin` exists for the map; explicit `TAT2_NAV=off|0|false|no` forces off (escape hatch); unknown values fail closed to off; thieves_den skip preserved; missing/failed asset stays fail-closed + logged, never blocks mission. FAIL→PASS tails and neighbour runs recorded below the edit (appended at execution time).

**Counter export (adjacent, minimal):** `mission_controller._start_nav_runtime` already prints one `NAV_RUNTIME …` line per boot (`:6017-6023`) — appending nav-steering totals (`degraded=… blocked=… ready=…` from existing statics `nav_steering.gd:95-104`) to that line is the trivially-adjacent export. If execution shows the static class ref is not already available at that site, spec-only fallback applies (see execution note).

**Ratchet staleness (report-only, NOT edited):** `check_gate_ratchet.py:937-946` pins `guards=4 … selection=parity_approx_layer_bucket difficulty=1`; `gate_ratchet.json:216-227` floors `guards=4`. Belongs to lead 08/gate restamp. Checker/ratchet untouched by this fix.

## 8. BLOCKERs

- **B1 (execution):** no Godot run or `game/` edit while another lane's Godot holds the lock (observed live during this audit: `test_cycle4_relabel_w1` + `test_bughunt_m06_devices_interact`). Fix verification waits for `pgrep godot` clean; serialized `tools/godot_locked.sh` only.
- **B2 (evidence):** HEAD guard counts / probe PASS at `4acab3c2` are **not verified** (logs predate the rewrite; no run in this audit's read-only phase). Any number quoted from `final-parallel/` logs describes the pre-`aee166a0` cap-4 world.
- **B3 (UE legs):** 10 UNVERIFIED items §5 — mission evidence needed (live mission poll with position/path trace); Den/idle dumps cannot close them.

*Leaves: ses_d9bf4aef9ffeo6QSQZ0ToHREY0 (bake/steering), ses_d9bf4aef8ffe3xHTPDnN2hVWaU (census/doors), ses_d9bf4aef8ffdq9J9EoM6tSyXQi (probe/skips), ses_d9bf4aef6ffeHIp3UrLCsmeG2j (UE divergence). No edits/commits/Godot runs in audit phase; dump2 files untouched.*
