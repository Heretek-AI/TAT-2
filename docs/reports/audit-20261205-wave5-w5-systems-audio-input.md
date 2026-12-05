# Wave 5 worker note — w5-systems-audio-input (M06-open, M07, M08, M09-open, M10, M11)

Scope: `game/src/core/save_system.gd`, `audio_manager.gd`, `input_context.gd`
(+ test pin `game/tests/test_w5_systems_audio_input.gd`, suite 182 in
`run_tests.gd`) and TRACKED `game/data/expansion/audio_mix.json`.
`game/data/generated/**` never touched. Verify-then-fix against HEAD `e6410f47`.

## Fixed with code

- **H-M07** (`audio_manager.gd:2752-2759`, was `:2631-2639` in the audit):
  `_horn_second_blast` captured `tree` then awaited and re-checked via bare
  `get_tree()`. Now the captured tree is used after the await, with a null
  guard before it:
  `var tree: SceneTree = get_tree()` / `if tree == null: return` /
  `await tree.create_timer(0.15).timeout` /
  `if horn != null and is_instance_valid(tree) and tree.current_scene == scene`.
- **H-M10a** (`input_context.gd:308-324`): `_tick_cancel_distance` mutated
  `_modals` mid-iteration (`pop_modal` + `return`). The cancel is now decided
  during the walk and applied after it (`break`, then one `pop_modal` +
  `modal_cancel_requested.emit` past the loop). One cancel per tick, same as
  before.
- **H-M06-open, display_monitor** (`save_system.gd`): new `settings`
  defaults `display_monitor: 0` + boot application via
  `DisplayServer.window_set_current_screen(clampi(...))` before the mode/size
  calls (non-headless only, clamped to `get_screen_count()`).
- **H-M08, loading-silence census** (`audio_mix.json`): `mix_states.
  loading_silence.mute_buses` was stale (`[Ambience, SFX, Music]`); the live
  `begin_loading_silence()/end_loading_silence()` mute all five content buses
  per S10 (-240 dBFS with UI/Dialogue unmuted). Now mirrors the code list
  `[Ambience, SFX, Music, UI, Dialogue]` with the S10 evidence.

## Proven fixed already (no re-fix, pinned)

- **H-M06 window_mode** (`save_system.gd:322-348`): `window_mode` (+ legacy
  `fullscreen` bool) applied non-headless, `resolution` for windowed,
  `Engine.max_fps`, vsync, `render_scale`, locale. Mirrored live by
  `settings_ui.gd:1071-1085` (`_apply_display_mode`).
- **H-M09 owns_compositor guard** (`auto_exposure_controller.gd:140-146`):
  `_exit_tree` only clears `camera.compositor` when `_owns_compositor`, so a
  shared compositor survives this controller's exit.
- **H-M11** (`progression.gd:429-439` readers live; called by
  `save_system.gd:1539-1540` in `unlock_adoption_report`; pinned by
  `test_w9_progression.gd:708-740` W9.8a-8d and re-pinned by suite 182).

## Carries with authored evidence (not bugs)

- **H-M06 motion_blur**: `ST_Settings.json` rows 28 (`DisplayMonitor`) and 75
  (`MotionBlur`) prove the shipped labels, but no option rows or backing
  values were extracted, and Godot 4 has no motion-blur renderer effect.
  The key is accepted/persisted (`settings.motion_blur`, default `false`)
  and a documented no-op until a port effect exists.
- **H-M06 FOV mapping**: storage stays vertical (suite 54 / thief `base_fov`
  contract); the vertical→horizontal mapping IS implemented as the authored
  label math — `SettingsUI._horizontal_fov(54.54)` = 85.00 (KF026 reads 85).
  Gameplay cameras take save fov at rig build (`thief_character.gd:1138-1139`);
  staged cameras keep scene framing (e.g. `main_menu.gd:237`
  `STARTSCREEN_CAM_VFOV = 48.03`), so boot never rewrites them.
- **H-M08 title/loading/census**: `title_music_enabled()` reads the
  `music.title_music.enabled` switch (default `true`, authored
  `MainMenu_C.MusicEvent_Play = Play_Mus_MainTitleScreen`; set `false` to
  match the silent-menu recording per the overlay's conflict note);
  `_sync_loading_silence()` polls at `LOADING_SYNC_MS = 250`
  (`audio_manager.gd:472,2490`); the census numbers equal the live corpus
  (`audio_events.json` counts.events = 1296; `audio_control.json`
  events_with_control = 180, switch 14/23, state 4/8, RTPC 14/48) — coverage
  facts pinned by suite 161, reconciled at JSON level by suite 182.
- **H-M09 AEM/IBL defaults**: `TAT2_AEM` unset → `fixed`
  (`auto_exposure.gd:57-64`), `TAT2_IBL` unset → `off`
  (`cubemap_loader.gd` mode()); env overrides exist for integrators; pinned
  by suites 123/124 defaults checks, re-pinned by suite 182.
- **H-M10b (NOT implemented — contradicts authored data)**: the audit asks
  for `primary_action` / `secondary_action` / `secondary_interact` in
  `LOCKPICK_DISABLED`, but `extracted/json/Gameplay/Interactables/Locks/
  GA_Lockpick.json` grants exactly `Status.MovementDisabled`,
  `Status.LookDisabled`, `Status.InteractionDisabled`,
  `Status.ToolEquippingDisabled` (+ `Status.Lockpicking`) — no attack/tag
  that maps to primary/secondary actions — and `test_input.gd:400` pins
  "lockpick keeps the strike input (primary fire is not in the authored tag
  set)". Per AGENTS.md Rule 3 the existing pin stands; the list keeps the
  authored four-tag mapping. Revisit only with shipped evidence that
  lockpick suppresses attacks.

## Tests

New `game/tests/test_w5_systems_audio_input.gd`, registered as suite 182 in
`run_tests.gd` (`W5_SYSTEMS_SUMMARY: fails=0`): 44/44 PASS headless, zero
ERROR output. Regression: `test_input.gd` fails=0 checks=174,
`test_audio_parity_282_264.gd` fails=0 passed=49, `test_audio_mix.gd`
fails=0 passed=62, `check_scripts_compile.gd` exit 0 with 0 script errors.
`test_t02_save_integrity.gd` is a `RefCounted` run_tests-hosted helper, not a
standalone script (direct invocation never applied). No existing assertion
weakened; no generated/extracted/asset/log file touched.
