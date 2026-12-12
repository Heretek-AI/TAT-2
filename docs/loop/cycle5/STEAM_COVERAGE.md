# CYCLE 5 — per-function Steam-comment coverage audit (2026-12-12)

Method: `grep -c '## Steam:'` vs `func` count per `.gd` under
`game/src/**` + `game/*.gd` + `game/debug/*.gd` (150 files).

## Numbers (pre-annotation-wave)

- Files: 150. Files with ≥1 `## Steam:` comment: 23.
- Functions (`func`/`static func`): 4,414. `## Steam:` comments: 141.
- Zero-comment files with ≥10 functions: 100+ (full list in audit run;
  largest: `audio_manager.gd` 151 funcs, `audio_wwise.gd` 79,
  `wardrobe_ui.gd` 77, `weather_profile.gd` 73, `settings_ui.gd` 63,
  `game_state.gd` 60, `swinging_door.gd` 60).

## Annotation standard (no fabrication)

Per function, exactly one of:

1. `## Steam: <Class>::<Func> @0x<addr> (TAT.hpp:<line>)` — native-verified.
2. `## Steam: <BP/CDO path> (extracted/json/<path>)` — data-verified.
3. `## Steam: UFunction <Name> stub @0x<stub> -> native @0x<native>` — Ghidra-derived.
4. `## Port-only: <reason>` — no shipped counterpart (deletion-review list).

File headers already carrying provenance count for the file-level leg;
per-function lines are required on rewritten/ported functions and
public seams. Auditors spot-check anchors against `TAT.hpp` /
`extracted/json` — a fabricated address fails the lane.

## Final census (2026-12-12, post ANN→ANN3 waves, merged)

Method: function whose preceding 8 lines lack `## Steam:` and
`## Port-only:` counts as unmarked. All annotation lanes were
comment-only (coordinator token-proof: 0 non-comma code-token diffs).

- First-party (`game/src/**` + `game/debug` + `tat2_review`):
  157 files, 4,489 functions, **0 unmarked** (970 Steam-adjacent,
  3,600 Port-only-adjacent; a function may carry both in-window).
- Whole tracked tree: 397 `.gd` files, 6,681 regex `func` matches,
  **0 real unmarked**. The 4 residual regex hits are `func` lines
  inside triple-quoted string templates in gdUnit4
  (`TEST_FUNC_TEMPLATE`, `_RESOLVE_SCRIPT_TEMPLATE`,
  `EXPRESSION_TEMPLATE`, `CLASS_TEMPLATE`) — string contents, not
  functions; annotating them would corrupt the templates.
- Vendored gdUnit4 (238 files): `gdstyle fmt` applied (124 files
  reformatted) + 1,552 mechanical `## Port-only:` disposition
  markers (exactness-asserted insertions). Reapply on upstream sync.
- `tools/*.gd`: remainder annotated `## Port-only:` (compile-check +
  review-bake drivers); disposable `tools/probe_t03_w2.gd` deleted
  (recoverable in git history).
- `gdstyle fmt --check`: clean on all 397 tracked `.gd`.
- Compile (post-format + post-annotation):
  `scripts checked: 395, broken: 0` (exit 0).
