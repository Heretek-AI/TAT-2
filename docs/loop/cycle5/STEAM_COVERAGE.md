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
