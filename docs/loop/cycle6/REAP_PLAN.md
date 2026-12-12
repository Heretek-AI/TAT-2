# CYCLE 6 — codebase reap (2026-12-12, owner directive)

Nothing is sacred. The port carries fabricated/unproven mass (inventory
below); shipped systems were missed while invented ones shipped. This cycle
cuts or rewrites by subsystem, using `docs/PLUGIN_AUDIT.md` (70-plugin
audit) + `docs/loop/cycle5/r2wave/` (100-agent native RE) + `TAT.hpp` +
`extracted/json/**` as the only evidence sources.

## Inventory (coordinator-measured, HEAD pre-reap)

122,468 lines / 149 files (`game/src`) / 4,400 funcs; **969 Steam-marked
(22%)**, 3,512 Port-only-marked. Concentration: `core` 44,935 lines
(92% Port-only), `ui` 27,280 (73%), `ai` 14,884 (73%), `player` 9,525,
`missions` 9,377 (87%). Worst files: `level_loader.gd` 12,086 lines
27/231 Steam-marked; `thief_character.gd` 8,486 (72/293);
`mission_controller.gd` 8,026 (13/190); `audio_manager.gd` 3,941 (4/151);
`audio_wwise.gd` 1,841 (**0/79**); `vfx_manager.gd` 1,975 (1/49);
`save_system.gd` 2,670 (9/94); `game_data.gd` 2,359 (3/90).

Verified shipped anchors (coordinator greps): `UTATSmartObjectComponent`
TAT.hpp:12583; `_individualKnowledgeComponent` :4398;
`_motionWarpingComponent` :4696; `_individualAttitudeComponent` :4708;
`UTATActivatableWidget` :8301.

## Rules (every team)

1. **Evidence standard.** Every kept/rewritten function cites a shipped
   anchor: `TAT.hpp:<line>`, `extracted/json/<path>`, or r2wave shard
   `agent_NNN <addr>`. No anchor → `## Port-only:` + listed in the team
   reap notes as cut-candidate. Fabricated behaviour (invented scoring,
   fake-success leaves, inert dead code, guessed focus order) is
   **deleted**, not kept-and-labelled, unless deletion breaks a proven
   consumer (then documented).
2. **Cut > keep.** Git history preserves everything; unproven ≠ keep.
3. **No invention.** Unknowns stay UNKNOWN/STILL_UNVERIFIED. Hearing
   occlusion multiplier stays sentinel (Ghidra lane, second session).
   No StateTree cutover claim unless event-bus gap #442 is evidenced fixed.
4. **Mechanics.** Worktree per team, disjoint scopes (below). `gdstyle fmt`
   touched `.gd`; compile check (`tools/check_scripts_compile.gd`, fresh
   worktree needs `--import` first) quoted in return; signoff commits,
   explicit paths only. Validator subagent re-checks ≥10 anchors/file-group
   against sources before commit. Coordinator spot-verifies + merges.

## Wave R1 teams (lead = RE agent + programmer + validator)

| Team | Scope (disjoint) | Audit gaps attacked | Cut candidates named upfront |
|---|---|---|---|
| REAP-AI | `game/src/ai/**`, `game/src/stealth/**` | SmartObjects cluster (stub→system or honest UNKNOWN), OSEIndividualAttitudes/Knowledge stores, StateTree leaves, UtilityAI runtime, LightDetection registry | `shadow_runner` inert patrol path, fabricated `targeting_scoring` skeleton parts without data |
| REAP-MOTION | `game/src/player/**`, `game/src/core/anim/**`, `core/animation_library.gd`, `core/gas/**` | MotionWarping (TAT.hpp:4696), ContextualAnimation tasks, AnimationWarping/Locomotion usage hunt in AnimBP JSONs, GAS beyond depth-1 `GA_Dash` slice (GA_* data + r2 agent_060 GAS stubs) | ad-hoc root-motion approximations contradicting AnimBP data |
| REAP-UI | `game/src/ui/**`, `core/foyer_dressing.gd` (signs only) | CommonUI stack (`UTATActivatableWidget` TAT.hpp:8301, `UTATActionRouter`), MVVM progression, Text3D signs, Electra playback consumer or explicit keep-blocked proof | `focus_nav` reconstruction guesses, fabricated widget behaviour without BP evidence |
| REAP-AUDIO | `core/audio_manager.gd`, `core/audio_wwise.gd`, `core/audio_control.gd`, `core/vo_director.gd`, `tools/parse_wwise.py`, `tools/convert_wwise.py` | Wwise graph fidelity vs 1,298 audio-meta dumps, convolution/occlusion disposition w/ evidence, per-room beds (T09 block verify), VO knowledge-conditional layer consumer | invented fallback mixing not in dumps; `audio_wwise` 0-anchor functions |

Later waves (scope after R1 merges): VFX/Niagara per-system fidelity
(`APPROX_SHADER` audit vs catalogue), Net/Backend (OSS-usage RE pass →
disposition, cut dead ENet claims), World (DynamicIvyGen placed params,
UDS content-only verify, HairStrands/VirtualHeightfield usage hunts),
cheap closures (OSEMetrics/OSEScheduler/TATVersionV2/TATEnvironmentConfig
data RE), `level_loader`/`mission_controller`/`thief_character` line-mass
reduction against map/mission JSON evidence.

## Merge protocol

Team branch → coordinator: diff-stat + cut/kept/rewritten counts,
≥5 anchor spot-checks in r2/TAT.hpp/JSON, compile evidence quoted,
gdstyle clean → merge `--no-ff`, push. Unverified team claims never merge.
