# CYCLE 6 — reap summary (2026-12-12, coordinator-measured)

All 9 scopes merged to `dump2` (through `69535650`), each gated:
RE dossier → programmer → independent validator → coordinator
spot-checks (anchors, consumer censuses, compile quotes reproduced).

## Measured deltas (pre-reap → post-reap, same counting method)

| Metric | Before | After |
|---|---|---|
| Lines (`game/src`) | 122,468 | 122,064 |
| Functions | 4,400 | 4,379 |
| Steam-anchored funcs | 969 (22.0%) | 1,073 (24.5%) |
| Port-only-marked | 3,512 | 3,429 |
| `audio_manager` anchored | 4/151 | 21/160 |
| `audio_wwise` anchored | 0/79 | 17/82 |
| `vfx_manager` lines | 1,975 | 1,334 |
| `level_loader` anchored | 27/231 | 32/228 |
| `mission_controller` anchored | 13/190 | 20/188 |
| `thief_character` anchored | 72/293 | 85/271 |

Line count barely moved because the reap **rewrote** far more than it
deleted: proven stores/systems replaced invented ones (attitudes,
knowledge, warp rows, focus semantics). Deleted file-level: 
`blendspace_evaluator.gd` (574L, zero consumers), `umg_layout_builder.gd`
(160L, zero consumers), `tat_alarm.gdshader` (orphaned by its only
builder's cut). Fabricated behaviours removed across scopes: invented
focus ring/grid, dual-clock dash, attenuation unit-fit + 60 m default,
occlusion constants, mastering-chain invention, default exterior sends,
7 dead VFX spawns, inert StateTree patrol mode, 9 no-producer scoring
branches, mixed-invented weather floors/formulas, 27 zero-caller
functions in the three mega-files, dead ENet signals/counters.

## Process failures (on record, fixed in flight)

- Three coordinator messages misrouted to wrong lead sessions (all caught
  and re-sent; one — UI fmt — briefly confused soundings, corrected with
  verbatim evidence).
- VFX validator never spawned (lead sequencing error); stood down after
  spawning; its late edits (empty_shell propagation, honest APPROX
  labels) were coordinator-kept, fmt+compile verified, committed as
  align follow-up `2e883da0`.
- One claim of mine refuted on evidence (audio `play_ui` "deletion" —
  APIs were kept); one team claim of theirs refuted by me (focus-nav
  "zero consumers"; "7 Hostile instances" wrong container).
- One merge conflict (thief_character comment block) + one stray-marker
  compile break, fixed in `c908ed09`; compile re-verified 395/0.

## Honestly still open (not reap-complete claims)

- **Hearing closed-portal multiplier**: sentinel 0.0 stays; value is
  code-initialized, recoverable only via the Ghidra lane (second
  session; `dump_shipping/` still empty at reap close).
- **FTUE_P live entry**: unproven (dump2 lane).
- **`make audit`**: 51–56 stamp drifts await owner `APPROVED_BY`.
- **Plugin OPEN-RE-GAPs** (16 in PLUGIN_AUDIT.md): SmartObjects runtime
  (leaves UNKNOWN), UtilityAI goal/token law (not found in evidence),
  MotionWarping displacement evaluation (native body), ContextualAnimation
  scenes (0 assets), AnimWarping evaluation, Pragma/Steam/Iris backend
  (dispositioned; ENet substitute labelled), Electra 9 keep-blocked
  clips, Wwise convolution (unavailable in Godot), Niagara GPU sim
  (APPROX_SHADER), OSEMetrics emission, StateTree cutover (#442: 6/17
  tags emitted measured).
- **§f align debt (VFX)**: footstep lifetime/colour params, LootAura
  tint params, empty_shell loader skip wiring beyond the flag.
- Remaining mass: `level_loader` (12,045L), `mission_controller`
  (8,009L), `thief_character` (8,356L) still carry most Port-only
  functions — anchor coverage there is 14–31%, the next reap frontier.

Compile at reap close: `scripts checked: 395, broken: 0` (syntax-only;
tests/gates were deleted by owner directive in cycle 5).
