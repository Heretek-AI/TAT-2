# Cycle 4 Correctness Plan — proving the port is right, not just green

Synthesis of five correctness lanes (2026-12-11, at `326a23dc` + dirty tree):
`bug_census.md` · `citation_strength_audit.md` · `runtime_oracle_plan.md` ·
`visual_parity_plan.md` · `gate_hardening_plan.md`.
Owner rules folded in: (1) SonarQube/reliability skipped for merge;
(2) **PORT_DECISION is legitimate ONLY for EXPANSION content or provably
never-implemented shipped features — everything else is 1:1 RE, and
unproven shipped behaviour stays an open RE gap** (memory `m_c6fafc34583d`);
(3) Godot-side capture is allowed as a first-class bug/visual source.

## 0. Diagnosis: why green gates shipped a visibly broken game

Three independent measurements converge:

1. **Self-referential evidence.** Citation audit: 88 VE lines → ~20 survive
   as true bytecode/data-value proofs; 55–60 are port-internal consistency.
   `LIVE_READ = 0` across both cycles — no claim has ever been checked
   against a running UE process. 7/30 hand-checked citations refuted
   (line-rot + semantic overclaim; **0 fabricated values** — the problem
   is strength inflation, not invention).
2. **No gated visual truth.** 359 tracked reference JPGs exist, but only 6
   are scored and 1 is gate-wired (reference-only self-calibration). No
   SSIM/PSNR anywhere; existing composites score 0.504–0.641 report-only.
   Real GPU capture is not a gate (dry-run/self-test only). 11 screen/state
   groups have **no reference at all**.
3. **Visible-defect debt is large and mostly undetected.** Bug census:
   **134 deduped defects** (S1×7) by root cause — consumer logic 45 ·
   invented value 23 · parser data 22 · missing UE counterpart 22 ·
   visual-layout 17 · engine-noise 5 — across **15 blind-spot classes**
   with no detection path today (real-renderer pixels, full-map truth,
   traversals, acoustics, actual audio, input timing, quit/co-op payout
   runtime, perf/thermal, live oracle, string completeness, …).
   Zero strict TODO/FIXME markers in `game/src` — known shortcuts are
   invisible to grep. 130 `PORT_DECISION` occurrences / 39 files.

Spot-verified drifts the audits missed (Lane O static pilot, 23/30 match):
`guard_ai.gd:88` LOSE_SIGHT=30.0 is the *Bouncer* value (GuardBase=25.0);
turret tracking constants (`22/110/0.33`) **absent** from port;
ST13 wall-climb gates lost in producer vs `BP_Player_Base.json[133]`;
LockPick tick 4.0≠3.0 m (`swinging_door.gd:1060`); gramophone 10.0≠20.0 m
(`audio_manager.gd:439`, under a PORT_DECISION comment); ping TTL 15.0≠5.0
(`hud.gd:6326`); guard caps 4/6/8 are a class error vs authored SpawnGroups.

## 1. The proof stack (what "correct" now means)

A claim counts as verified only at one of these grades, strongest first:
`LIVE` (read from running UE, Lane F named-object dumps) >
`BYTECODE` (TatDump-decoded logic/constants) >
`DATA` (DT/JSON row read from dump) >
`HEADER` (existence only — never sufficient for a value/behaviour claim).
`PORT`/`INFERRED` are not verification; they are debt labels.

New gate layer (Lane G design, existing 122 stay as self-consistency):
- **G1 Change-impact captures** — 27 frames (9 P0b poses + 14 P5 screens
  + 4 route beats), tracked summary + ≤320px failing thumbs, GPU shard.
  **Godot capture is a first-class source** (owner-approved 2026-12-11):
  Godot-side captures per screen/state at 720p + 1080p (FOV 54.54°),
  seed/save pinned, frozen-HUD staged shots; UE-side references via
  Lane F ladder (menu→Den→prep→briefing→mission, ~300 s/run).
- **G2 Oracle gates O1–O5** — `ORACLE_*: checks=N contradictions=0`
  markers, Lane F/dump2 named dumps replayed headless in tail (O3/O5 on
  GPU shard). Any live-vs-port value contradiction = P1 by default.
- **G3 Anti-vacuity** — static lint (assert-density, substring-pin ratio,
  mock-path usage) + mutation spot-checks (≥80% kill after 2 cycles) +
  discriminating-input lint (F06-90 default-input signature).
- **G4 Convergence** (tail-last) and **G5 hygiene** (existing checks).

## 2. PORT_DECISION reclassification (owner rule, immediate)

Audit all 130 occurrences / 39 files (heaviest: mission_controller 19,
thief_character 11, guard_ai 8) into three buckets:
- **KEEP** — proven EXPANSION content, or shipped feature provably never
  implemented (needs impossibility record: searched dumps + absent proof).
- **REVERT-TO-RE** — shipped behaviour merely unproven → open RE gap with
  named closer (bytecode / data-row / live-read / Ghidra / frame-diff).
  Examples already proven mis-filed: gramophone 10.0 m (authored 20.0),
  guard caps 4/6/8 (authored SpawnGroups, no cap), sky-curve remap,
  scramble substitute, StateTree shadow-only (#442 may survive ONLY as
  proven-never-implemented tick body with the impossibility record).
- **RELABEL** — honest-uncited placeholders → STILL_UNVERIFIED with closer.

Deliverable: `docs/loop/cycle4_correctness/port_decision_reclassification.md`
(per-occurrence verdict + evidence path), then code comment updates per
RE outcomes. AGENTS.md rule 6 gets the exclusivity sentence in the same wave.

## 3. Execution sequence

**Phase D′ (in flight):** full parallel gates at `326a23dc` → restamp
`measured_on`/floors from that run only → checker PASS → merge PR #459.
(This proves self-consistency of the Cycle-3 tree; it is no longer the
definition of "done".)

**Cycle 4 Phase A — correctness census closure (read-only):**
1. Lane O live pilot: one Lane F ladder run + `oracle_row_dump.py` →
   `oracle_diff.py` over the ~214-ticket numeric corpus; contradictions
   filed as P1 tickets with both values quoted.
2. Lane V pilot-10 captures (both engines): main menu, loading, Den hub,
   prep ×2, briefing, wardrobe, ledger, settings, pause — score with
   existing composite + masks; publish baseline table (no threshold yet).
3. Lane C relabel: apply grade taxonomy to cycle2/cycle3 corpus;
   downgrade list (12 groups) becomes RE backlog.
4. Lane B triage: 134 census rows → fix-or-rebut per row; S1×7 first
   (incl. guessed-material flood: 8,494 non-authored albedo lines).
5. PORT_DECISION reclassification (§2) + AGENTS.md rule-6 edit.

**Cycle 4 Phase B — RE & fix:** per-cluster tickets from census/oracle/
frame-diff (consumer-logic 45 first — largest class), each fix ships
before/after captures of affected screens (G1) and oracle assertions
for its constants (G2). Test-first, fail-before/pass-after, RE cite at pin.

**Cycle 4 Phase C/D — gates:** implement G1–G4 in runner/ratchet
(numeric floors mandatory; the 57 marker-only `()` bindings are the hole
to close for correctness gates), full rerun, restamp from that run only.

**Cycle 5 adversarial pass** with fresh verifiers armed with frame-diff
results + oracle tables, tasked to refute with *observed* evidence.

## 4. Convergence criteria (measurable, replaces "tests pass")

`FINAL_CONVERGENCE` requires ALL of:
- 0 P0/P1 in a fresh adversarial pass (code + visual + oracle evidence)
- Oracle contradictions = 0 over the harvested numeric corpus
- Frame-diff: every pilot row scored (NOREF = FAIL, never SKIP),
  per-row composite ≥0.85 starter → ≥0.95 after two clean cycles,
  no row regressing >0.02 vs last recorded score
- Full 122-gate PASS + errscan within ceilings (26/2/14)
- Ratchet PASS bound to HEAD (`measured_on` == HEAD, poststamp real)
- PORT_DECISION audit clean: every remaining marker is EXPANSION or
  proven-never-implemented with impossibility record on file

## 5. Costs & honesty notes

- Full visual pass: ~25–35 min serial GPU; per-fix recapture 1–3 min.
- Pixel perfection is unattainable (Godot Vulkan ≠ UE deferred): the
  target is *structural* parity — layout, strings, values, states —
  with shading-noise tolerance. Colour/luma deltas (loading 0.504,
  luma 21.1 vs 41.8) are defects, not noise.
- FNamePool is resolved (VA `0x1493bf640`; 6,279 live UClasses, only 28
  absent from headers) — live-read verification is executable today,
  unattended, in-mission (GU 128,103, ticking StateTrees proven).
- Ghidra remains NEEDS-GHIDRA (project absent; restore steps recorded);
  native-body claims stay STILL_UNVERIFIED until then — never promoted
  to PORT_DECISION under the new rule.
