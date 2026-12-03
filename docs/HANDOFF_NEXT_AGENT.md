# Handoff — Thick As Thieves Godot 4.7.2 Port

## 1. Current Baseline & Live Truth Pointers

- **Branch / PR-gated `main`**: `origin/main` at `e895750` includes `#326` (`c0af8f7`, spawner `RequireVariant` producer + loader gating) and `#325` (`e895750`, menu/loading silence + countdown token fixes). The logless-gate recovery consolidation is work on this PR branch, not present at the `e895750` merge base. Never push directly to `main`; ship every change via PR with zero unresolved review threads.
- **Live numeric truth**: Read `tools/gate_ratchet.json` (gate floors, `measured_on` SHA, wave report pointer) and `tools/audit_baseline.json` (content/coverage/producer SHA-256 baseline) directly rather than trusting prose counts.
- **Engine**: Native Godot `4.7.2.stable` via `tools/godot` (`godot` is not on `$PATH`).
- **Fidelity & wave reports**: Tracked open parity deltas live in `docs/FIDELITY_GAPS.md`; historical milestone reports live under `docs/reports/`.
- **Recently verified fixed (suites `144`–`147`)**: `#310` (`#319`, `11b7fa1`, street sky), `#311` (`#320`, `628e031`, rain streaks), `#312` (`#318`, `b74fd59`, wet ground), `#314` (`#322`, `cffb47f`, street fog density).

## 2. Read-Only Ground-Truth Paths

- **UE 5.5 Steam build (read-only)**: `$HOME/.steam/steam/steamapps/common/Thick As Thieves/`
- **UE 5.5 reference recordings (read-only)**: `$HOME/Videos/tat2_ref_20261127/` (`review/` stills + `route_lossless*.mkv`)
- **Annotated keyframe baseline (tracked)**: `docs/reference/clip_1795033698901/`
- **Extracted UE 5.5 JSON corpus (gitignored)**: `extracted/json/`
- **Generated runtime payloads (gitignored)**: `game/data/generated/` (never hand-edit; regenerate via `tools/parse_*.py` / `make normalize`)
- **Tracked `tat-2` expansions (preserve)**: `game/data/expansion/`

## 3. Verification Workflow

### Daily / PR Loop (Fast)

```bash
make check-fast                 # script compile + run_tests.gd + make audit
make test-producers             # stdlib-only Python producer + hygiene unit tests
make runtime-smoke              # live free-play boot + ERROR scan (no outer flock)
make gate-ratchet               # validates tools/gate_ratchet.json, runner bindings, wave report
```

### Milestone / Baseline Wave Loop (Full Serial)

```bash
tools/godot --headless --path game --import          # rebuild gitignored .godot/ cache if needed
build/qa/run_final_gates.sh                          # serial suite -> gitignored docs/reports/logs/final/; NO outer flock
build/qa/poststamp_gate_ratchet.sh                   # regenerate poststamp after updating tools/gate_ratchet.json + report
python3 tools/check_gate_ratchet.py --require-logs   # strict local check including final/*.log
```

**Operational traps**:
- `docs/reports/logs/final/` is local and gitignored; CI runs `make gate-ratchet` loglessly against `tools/gate_ratchet.json`, runner bindings, and the wave report.
- Never wrap `build/qa/run_final_gates.sh`, `build/qa/nav_runtime_probe.sh`, or `build/qa/runtime_smoke.sh` in an outer `flock` (self-deadlock), and never run two Godot/Vulkan processes concurrently.
- If a producer (`tools/parse_*.py`) legitimately changes, run `python3 tools/parse_tables.py` / `make normalize` and `make audit-refresh-stamps REASON='...' APPROVED_BY='reviewer:<name>'`.

## 4. Triaged Open Issues Backlog (20 Open)

### P1 — Gameplay, Traversal & Hub Blockers (4)

- **`#254`**: Zipwire mid-air release strands player; invisible ceiling on Guildhall stairs; map table animates only one map (mantle duration fixed in `#324`; remaining items open).
- **`#98`**: Den station chain gaps (`READ LEDGER` / `ENTER MATCH` prompts missing). Note: `62fed6bc69` diagnosed wardrobe LOS failure at `game/src/missions/mission_controller.gd:1624` (`ward_area.set_meta("interaction_point", wardrobe_pos + Vector3.UP * 1.2)` places the interaction point inside the wardrobe collision solid).
- **`#276`**: Port 58 missing authored abilities; reconcile 4 invented port tools (batch 1 merged in `#295`; 53 remain).
- **`#278`**: ~175 gameplay-bearing `TimelineComponents` unported (135 goo pipes, 12 vault doors, 10 secret bookcases).

### P2 — Visual, Lighting, Audio & RE Parity (10)

- **`#313`**: Searchlight beams render as opaque white bars on street.
- **`#239`**: `SM_LightBeam` cards render as opaque white slabs in the parlor.
- **`#91`**: Black voids in Guildhall (35x16m / 356x8m bubbles with zero lights at 160-light budget).
- **`#284`**: Per-scene lighting deltas vs UE 5.5 (foyer/parlor +28.4%, safe room +87.3%, cooler/desaturated).
- **`#282`**: Audio parity (menu/loading mute + countdown tokens landed in `#325`; `game/src/missions/mission_controller.gd:1053-1056` countdown replay / caller follow-up remains open unless verified/closed).
- **`#277`**: 205 of 213 authored montages never play; 317 notifies unused.
- **`#279`**: Niagara gaps (84/120 systems unplaced, additive billboards, 89 override incidences ignored).
- **`#262`**: Unconsumed components: 821 security-lockdown, 1,711 ambient action nodes, 2,679 spawner overrides, 2 door pivots (`RequireVariant` partial landed in `#326`).
- **`#264`**: Media payloads: 6 silent plugin events, 3 dead RTPCs, 8 unbound videos, 2,248 unnamed bank events.
- **`#258`**: `level_loader.gd` hardening: per-instance items merged, global batch drops identity, unguarded authored indexing.

### P3 — Tracking, Watches & Deferred (6)

- **`#225`**: `TAT2-AV-UIPIXEL` crank gem nearly dark and prompt clipping.
- **`#285`**: `[REF4]` Reference capture coverage (18 KF moments unverifiable).
- **`#81`**: `[tracking]` M2.3 1P tool-in-camera check measures host frame pacing (`--fixed-fps 10` policy).
- **`#87`**: `[watch][P3]` Godot >4.7.2 migration watch.
- **`#88`**: `[watch][P3]` SkiaSharp CVE watch.
- **`#13`**: `[Deferred]` Cleanout Heist live reference capture (owner-only).

## 5. CI Gates, Worktrees & Runtime Defaults

- **Required PR gates**: `hygiene / No machine-local paths`, `hygiene / Workflow syntax and security`, `GDScript ratchet (non-Sonar)`, `SonarCloud scan`, `CodeQL`, `OpenCodeReview`, and 100% resolved review threads (`keep summer safe` ruleset on `main`).
- **Worktree isolation**: Symlink `game/assets`, `game/data/generated`, `extracted`, `tools/bin`, and `tools/ue4ss/output` read-only from the main checkout, copy `game/.godot` (or run `tools/godot --headless --path game --import`), and never mutate symlinked `game/data` from a worker worktree.
- **Default feature flags**: `TAT2_AEM=fixed`, `TAT2_IBL=off`, `TAT2_NAV=off`, `TAT2_STATETREE=off`; see `AGENTS.md` for full non-negotiable engineering rules.

