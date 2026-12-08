# TAT-2 Port Completion Blueprint & Roadmap (2026-12-08)

Status: synthesis of three read-only investigations (remaining-work inventory, UE5→Godot
semantics strategy, parser-completeness census) plus the UE→Godot tooling survey.
All figures are as read at `4e94b0ec` / `feat/sprint-wave-3`; anything not re-measured is
marked **doc-sourced** or **not verified**.

---

## 1. Where the port actually stands

Measured floors at `00c1e58b` (`tools/gate_ratchet.json`): compile 343 / broken 0,
run_tests 427 PASS, manifest 205/167/38/0, string 397 routed / 292 authored / invented
ceiling 112, Niagara 3695/3695 (107 files, 37 systems), e2e 311/311.

Content coverage (measured): 107/107 level maps, 2,065 mesh GLBs, 1,992 collision meshes
with 8,601 authored elements, 1,629 resolved materials, 2,529 textures, 995 animation
clips with 3,594 notifies, 5,018 audio media conversions, 120 Niagara systems with 3,695
placements, 2,095 device records with 6,005 trigger edges.

The gap is no longer "can we extract it". It is four things: **logic we never parse**
(Blueprint graphs, Niagara VM graphs, GA/GE payloads, timelines), **systems we parse but
never consume** (UMG layouts, 1,132 material params, 14 device families, 16 StateTrees),
**visual parity we cannot score** (no GPU capture loop), and **owner-only inputs**.

---

## 2. The five things that gate everything else

Ranked by how much they block. Each is a *precondition*, not a task.

| # | Gate | Why it blocks | Current state |
|---|---|---|---|
| **G-A** | **A scored GPU capture loop** — one serialized Xvfb/P5 job at fixed poses, diffed against `clean/` KF frames, with perf cost recorded | Without it every rendering claim is unverifiable: #284 lighting deltas, #225 crank gem, KF069 guard silhouette, #91 fog voids, and any exposure/IBL/GI default flip | blocked — needs an owner-scheduled GPU session |
| **G-B** | **Producer truth for logic payloads** — GA/GE CDO bags, TimelineComponent curves, AnimNotify payloads, Niagara placement bindings | Otherwise #276 (58 abilities), #278 (175 timelines), #279 (full renderer kinds), #277 (montage playback) can only ever approximate | partly available in the dumps (see §5) |
| **G-C** | **Dedicated QueryOnly collision layer + sight-mask audit** | The whole remaining content of #254, plus the courtyard purse; touches loader, guard/civilian rays, and player mask together | not started — 5 intrusions pinned by `probe_stairs_headroom.gd` |
| **G-D** | **Guard targeting/knowledge/alarm event bus** | 16 of 17 authored StateTrees have no possible emitter; AI parity is permanently FSM-shaped without it | missing |
| **G-E** | **A UMG layout consumer** | 225 authored layouts parsed, **zero** runtime consumers; the largest untouched UI surface | missing |

Owner-only inputs that no engineering can close: #13 Cleanout capture, #285's 18
unverifiable keyframes, #412's body-carry video frames.

---

## 3. Roadmap

Six phases. Each phase ends with a gate that must be green before the next starts.
Ordering is chosen so each phase removes a *class* of defect rather than a single bug.

### P0 — Make the truth machine trustworthy (1 sprint)

- One clean `run_final_gates.sh` on merged HEAD, `poststamp_gate_ratchet.sh`,
  `check_gate_ratchet.py --require-logs`, `make run` with a human watching.
- Fix the T4-14 e2e control (done test-side this wave: it staged a contract deploy with
  incomplete objectives, so the completion row could never be written post-#383/#401).
- Retire stale prose: docs claiming a "missing usmap" are wrong (one exists at
  `tools/ue4ss/output/TAT-5.5.4-….usmap`); the A5 landscape-spline note is stale
  (33 splines parsed and consumed).
- **Exit gate:** 72/72 gates, no carried "not verified" in the handoff for anything the
  suite already covers.

### P1 — Parser truth for the payloads that unlock gameplay (2 sprints)

Ordered by unblocked value per unit of work. Detail in §5.

1. **TimelineComponent emitter** → 135 goo pipes, 12 vault doors, 10 secret bookcases,
   4 gates, 2 ladders, 14 vents (#278). Data verified present in dumps.
2. **Foliage/grass** → 11 maps with `InstancedFoliageActor`, **0** emitted today.
3. **GA/GE CDO payload producer** → cost/cooldown/duration/tags per ability and modifier
   structs per effect; fail-closed, no invented magnitudes (#276).
4. **AnimNotify consumption map** → 14 named classes are parsed but unconsumed
   (1,734 name-only); unlocks #277 playback.
5. **Decal reconciliation** → 675 parsed, 347 spawned, **216 unaccounted**.
6. **Niagara placement binding** → 84/120 systems never placed.

- **Exit gate:** each item ships a census assertion (counts pinned in a probe), never a
  hand-edited generated file.

### P2 — Collision and world integrity (1–2 sprints)

1. **Landscape hole collision (#437)** — root cause confirmed and *loader-only*: the
   shader already discards authored holes (`vis > 0.5`), but `_build_one_landscape` hands
   every quad to `ConcavePolygonShape3D`. Gate collision faces by the same mask. This is
   the courtyard invisible walkable slab; ~0.5 m above the stair walk surface, hence
   head-block and grapple attach.
2. **QueryOnly layer (#254)** — one layer const table; bushes move to the query layer;
   player physics ignores it, trace masks include it. Then the guard/civilian sight audit.
3. **AggGeom residuals** — audit the 16 coalesced meshes by name; assert no stair or door
   frame is ever `reduced`; add capsule-height and scale-baked assertions.
4. **Decal/dressing spawn remainder**, **patrol paths** (90 of 210 unparsed).

### P3 — Gameplay systems (2–3 sprints)

1. **Guard AI event bus (G-D)** then StateTree emission per tree, retiring
   `shadow_runner.gd` behind a per-tree parity diff.
2. **Device families** — 7 of 21 run; promote the other 14 from already-emitted
   `devices_runtime` records (no new extraction needed).
3. **Ability runtime** — one declarative executor over the existing B1/B2 API rather than
   hand-rolled per-ability scripts; port batches B3–B10 against it.
4. **Economy/UI** — calling cards + guild-perk gates (5 structured-vs-copy mismatches),
   sequential post-match flow.

### P4 — Visual parity (needs G-A)

1. Stand up the capture loop and score it before touching anything.
2. Niagara: budgeted light-flash renderer, ribbon emitter path, decal path — each with a
   renderer-kind census assertion and light-budget accounting (no budget-exempt nodes).
3. Lighting: #284 per-scene deltas, #91 fog/void reality, exposure/IBL/GI default review —
   all gated on measured frames, not inference.
4. Localization: 8 locales, ~60% non-English coverage, 112 port-copy rows to retire.

### P5 — Close-out

- UMG consumer, material-param consumption (1,132 parsed, unconsumed), texture-cap raise
  (796 → 1,567 with a per-class budget), perf matrix / 60 FPS gate, Linux export +
  `linux-stamp-verify`.

---

## 4. Engine-semantics strategy (UE5.5 → Godot 4.7.2)

Grounded in live source this session; `[E]` = read, `[NV]` = not verified.

| Gap | Long-term correct | Cheap intermediate | Failure mode to avoid | Headless verification |
|---|---|---|---|---|
| **Landscape holes** | Per-quad hole test drives *both* visual and collision emission, from one shared mask helper | Gate collision faces by the existing shader mask (no producer change) | Fixing visuals but not collision (current #437); or per-quad shape explosion | Assert collision triangle count `== 2 × (quads² − hole quads)` per component + point queries at a known hole and solid ground |
| **AggGeom → shapes** | Keep the RE-backed conversion; per-element shapes above the cost cap; correct capsule `Length`, box full-extent, sphere offsets | Documented coalesce (`MAX_ELEMENT_SHAPE_COST=250`) with every reduced mesh named | Scaling a shared shape via `cs.scale` (Jolt); treating `half_extent` as half (2× small); assuming capsule `Length` includes caps | `probe_collision_authored.gd` + `probe_collision_ceiling.gd`: per-path counts, scale-baked counter, point probes |
| **Channels/profiles** | One const layer table (world / player / query-only / interactable / nav-blocker); UE least-blocking precomputed into masks | Move only the 27+ bushes to the query layer first; keep world on layer 1 | Query-only left on layer 1 → invisible solid walls; symmetric-bitmask assumption where UE is asymmetric | Raycast hits only when the mask includes the query layer; player `move_and_slide` passes through |
| **Niagara renderers** | Per-renderer emitters: quad + ribbon particles, budgeted light flashes, pooled decals | Current billboard + recorded `RENDERER_FALLBACK` reasons, *plus* a counted light-flash path | Budget-exempt lights blowing the 160-light planner; billboarding a ribbon (reads as a floating card) | Renderer-kind census vs `systems.json`; assert light placements ≤ budget and none spawn at load |
| **GAS abilities** | Data-driven executor reading generated effect blocks (grant, cost, cooldown, tags) | Port batches over the existing B1/B2 API; keep the 47 pending names counted, not stubbed | A stub that passes a name check while doing nothing; inventing magnitudes absent from the DT rows | Census probe + per-ability behaviour (cost deducted, cooldown starts, tag applied) |
| **StateTree** | Keep `interpreter.gd` as the real evaluator; delete `shadow_runner.gd` once parity is proven state-by-state | Ship `coverage.gd` with unbound states named; `TAT2_STATETREE=<name>` selector | A hand-written FSM diverging from the authored tree; shadow drift hiding gaps | N-tick diff: zero state mismatches, per-tree coverage printed |
| **Nanite / Lumen** | Authored LOD chain where the GLB carries it; keep baked GI | `lod_bias` + `visibility_range` (live) and the `LumenSkylightLeaking` approximation, labelled | Claiming "Nanite parity" from one LOD; globally raising `lod_bias` to hide popping | Perf census line + `build/qa/test_perf_guard.sh` |

---

## 5. Parser backlog (the user's first priority)

Coverage is already high: 12,545 package dumps of 13,055 uassets + 107 umaps (the 18
excluded are `/Game/Test/` ClothSim, by design). The gaps are specific and recoverable.

| Priority | Item | Extracted | Emitted | Recoverable? |
|---|---|---|---|---|
| **P1-1** | TimelineComponents | 67 `TimelineTemplate` files / ~175 records | **0** | **Yes** — `TimelineLength`, `FloatTracks[{PropertyName, CurveFloat}]`, `DirectionPropertyName`, `Update/FinishedFunctionName` all present |
| **P1-2** | Foliage/grass | 11 maps with `InstancedFoliageActor` | **0** | Yes — instance transforms + mesh refs |
| **P1-3** | GA/GE payloads | 181 `GA_` + 180 `GE_` | **0** (ledger only) | **Partly** — CDO property bags + function signatures; EventGraph bytecode absent (0 `ScriptBytecode` hits) |
| **P1-4** | AnimNotify consumption | 17 classes | 1 used (95 hitboxes) | Yes |
| **P1-5** | Decals | 675 | 347 spawned (+112 skipped, 216 unaccounted) | Yes |
| **P1-6** | Niagara placements | 120 systems | 84 never placed | Yes (params only; VM rates no) |
| **P1-7** | Device families | 21 families / 4,118 actors | 7 families run | Yes — data already emitted |
| **P2-1** | Blueprint logic | 981 `BP_` + 225 `BPUI_` | 0 graphs | **Only** via an extractor spike emitting `UFunction` script bytes |
| **P2-2** | Level streaming | `streaming_levels: []` on every map | — | Verify authored-empty vs parser drop |
| **P2-3** | VFX materials | 148 | 143 resolved, 35 texture-less, 23/29 atlases opaque | Partly (atlas decode) |
| **P2-4** | Texture cap | 2,171 `T_` | 796/1,567 capped | Yes |
| **P2-5** | Collision extras | — | 41 no-collision, 293 complex-as-simple | Partly; nav area costs unparsed |
| **P3** | UMG consumer, localization rows, Niagara VM bytecode, audio HARD_LIMITs | — | — | UMG yes; VM bytecode = separate project; audio boundaries are permanent |

Hard ceilings (do not chase): UE material *graphs*, Niagara *graphs*, Blueprint
*EventGraph* node layout — cooked data does not carry them. Recovered logic is
reconstruction, not extraction, and must be labelled as such.

---

## 6. Tooling reference for the next parser push

Verified current in 2025–26; accuracy hierarchy matters more than tool choice.

1. **AES key** for the shipping build (AESDumpster) → decrypt `.pak`/IoStore index.
2. **`.usmap` from the same build** (Dumper-7 / UE4SS) — TAT-2 already has one. Without it
   property names/types are guesses; a stale map silently corrupts JSON interpretation.
3. **CUE4Parse** (the library under FModel) is the accuracy reference: direct IoStore
   reads with `EGame.GAME_UE5_5` + `.usmap`. `retoc to-legacy` is a *convenience* for
   UAssetGUI, and is lossy by comparison — do not treat converted packages as ground truth.
4. **FModel** (dec-2025) adds Nanite preview + Blueprint pseudo-C++ decompilation (no graph
   recovery). Useful for reading logic, not for faithful re-export.
5. **umodel** as an independent mesh cross-check.

Rule: property values, defaults, transforms, curves, string tables and bytecode logic are
authored-runtime truth. Reconstructed graphs, material/Niagara node trees and source
meshes are **never** recovered.

---

## 7. Definition of done

1. All 72 gates green on merged HEAD, with `poststamp_gate_ratchet.sh` and
   `check_gate_ratchet.py --require-logs` PASS.
2. No item in §5 P1/P2 still marked "parsed but unconsumed" without a recorded reason.
3. `#254` closed only when the QueryOnly layer + sight audit lands and the headroom probe
   asserts clearance rather than pinning intrusions.
4. `#279` closed only when every placed renderer kind is honoured or has a recorded,
   counted fallback with a budget story.
5. Visual parity scored against `clean/` KF frames by the capture loop, not asserted in prose.
6. Every remaining "not verified" in `docs/HANDOFF_NEXT_AGENT.md` either verified or
   explicitly owned.

---

## Not verified in this blueprint

- The 84/120 unplaced Niagara systems, 216 decals, 90 patrol paths, 307/250 material
  albedos and 1,567 texture target are **doc-sourced**, not re-measured in this pass.
- No GPU capture, `make run`, or full gate suite was executed while writing this document.
- Whether `streaming_levels: []` is authored-empty is an open question, not a conclusion.
