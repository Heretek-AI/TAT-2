# C10 — Settings / accessibility / persistence-of-preferences audit (cycle 4, audit3)

- **HEAD verified:** `4acab3c22161d2bd4781433b538641b4edb4e4a5` (`git rev-parse HEAD`, this session). Dirty tree preserved read-only; no edits, no Godot run — runtime legs are code-inspection, marked **not verified** where applicable.
- **Fleet:** C10 lead + 3 leaves (video/audio/a11y · input+rebind · defaults-vs-authored-ini). B2 cross-ref: `docs/loop/cycle4_correctness/audit2_input.md` (B2-11g/22/23/29/30/32/33 re-verified live by leaf 2).
- Lead independently re-grepped the two load-bearing placebo claims (`grep -rn reduced_camera_bounce game/src/`, `grep -rn subtitle_shown game/src/ game/tests/`, `sed` of `DefaultGameUserSettings.ini`) — all confirmed verbatim below.

## 0. Coverage counts (machine-counted)

| Universe | Count | Source |
|---|---|---|
| Authored settings rows (ST_Settings + BPUI widgets) | 25 surfaced-universe keys: Video 13, General 8, Audio 4 | `ST_Settings.json` (76 entries total incl. non-settings), `BPUI_Settings_{Video,General,Audio}.json` widget lists (leaf 3) |
| Port settings UI rows shown | 14 (13 in-scope video/audio/a11y + `locale`) + CONTROLS tab: 15 rebind cells + 8 input scalars | `settings_ui.gd` tabs GENERAL/VIDEO/AUDIO/CONTROLS `:31` |
| Persisted keys (`settings` dict) | 13/13 surfaced + 5 persisted-not-surfaced in-scope (`display_monitor`, `motion_blur`, `ambience_volume`, `ui_volume`, `fullscreen` mirror) | `save_system.gd:476-518` defaults; file `user://tat2_save.json` `:8`, atomic tmp+rename |
| Applied with real effect site | 12/13 surfaced (caveats §4) | leaf 1 effect map |
| **Placebo legs** | **§2 list (2 surfaced + 3 partial + 2 dead-signal/key)** | file:line both sides |

Authored ground truth is small and complete for defaults: `extracted/raw/TAT/Config/DefaultGameUserSettings.ini` (20 lines, gitignored, absent at HEAD) — quoted in §3. `DefaultGame.ini` has **no** subtitle/colorblind/contrast/UI-scale keys.

## 1. Complete settings map: authored → port UI → persistence → effect

Persistence model (all rows): `SaveSystem.data["settings"]` → `user://tat2_save.json` (`save_system.gd:8`); boot/live applier `apply_saved_settings()` (`save_system.gd:287`, called `_ready:257`); settings modal `settings_ui.gd`, opened from main menu (`main_menu.gd:910-914`) and HUD pause (`hud.gd:3399-3410`) — **openable mid-mission**.

### Video (authored 13 widget rows → port 8 shown + 2 collapsed)

| Authored row | Port UI | Persistence | Effect site | Verdict |
|---|---|---|---|---|
| WindowMode (`GUS:12` `WindowedFullscreen`) | `settings_ui.gd:635` (items `:1056`) | `window_mode` `save_system.gd:491` | `:1123-1129` `DisplayServer.window_set_mode`; boot `:338-347` | LIVE |
| Resolution | `:636` | `resolution="1920x1080"` `:513` | `:1130-1132` + `:345-347` — **windowed branch only** | PARTIAL placebo in fullscreen (§2.3) |
| VSync (widget, no INI value) | `:637` | `vsync=true` `:483` | `:348-349` `window_set_vsync_mode` | LIVE |
| FPSLimit (30/Unlimited) | `:638` | `fps_limit="unlimited"` `:514` | `:1120` + `:317-318` `Engine.max_fps` | LIVE desktop; mobile stomped (§2.4) |
| FOV (`GUS:13` 85H) | `:639` (label hFOV `:1138`) | `fov=54.54` v `:481` | `thief_character.gd:1613-1616`, per-frame `:2680-2682` | LIVE, =85H@16:9 |
| OverallQuality + 11 GraphicsQuality sub-rows (AA/Effects/Foliage/GI/Landscape/PP/Reflections/Shading/Shadows/Textures/ViewDistance) | collapsed: Quality Preset `:644` + Graphics Quality dropdown `:647/:730-760` (2 controls, 1 key) | `graphics_quality="high"` `:503` | `weather_profile.gd:380-381` → consumed only at env build `:1277-1278` | **DEFERRED** to next mission/env load (admitted `:727-729`) |
| ResolutionQuality (range 25–100) | `:645` (0.60–1.00) | `render_scale=1.0` `:502` | `:352` root `scaling_3d_scale` | LIVE desktop; mobile overwritten (§2.4); menu backdrop hardcodes 0.75 (`main_menu.gd:266`) |
| MotionBlur (`GUS:14` `True`) | **no row** (`:633-634` design comment) | `motion_blur=false` `:499` | **none** — documented no-op `:353-354,495-497` | PLACEBO persisted-only (§2.5) |
| DisplayMonitor (widget) | **no row** | `display_monitor=-1` `:498` | boot consumer `:326-329` exists, unreachable from UI | DEAD-UI |
| MobileQuality (port-only EXPANSION) | `:683` (CONTROLS tab) | `mobile_quality="balanced"` `:505` | `mobile_profile.gd:114,134` → `render_scale():205-212`, fps, glow/rain/LOD | LIVE + immediate persist (`:137-138`) |

### Audio (authored 4 → port 4 shown + 2 un-surfaced port buses)

| Setting | Port UI | Persistence | Effect site | Verdict |
|---|---|---|---|---|
| MasterVolume (`GUS:17` 100) | `:654` | `master_volume=0.8` `:484` | `save_system.gd:298-300`; `audio_manager.gd:1168` | LIVE (default MISMATCH §3) |
| MusicVolume `:18` | `:655` | `music_volume=0.8` `:485` | `audio_manager.gd:1169`; player `:1523` | LIVE |
| EffectsVolume→SFX `:19` | `:656` | `sfx_volume=0.8` `:486` | `:1170`; footsteps `:2123,2137`, cues `:3040s`, `_play_at:3172-3182` | LIVE |
| DialogueVolume `:20` | `:657` | `dialogue_volume=0.8` `:489` | `:1173`; VO `:793-795` `BUS_DIALOGUE` | LIVE |
| (port-only) Ambience/UI buses | **no sliders** | `ambience_volume`/`ui_volume=0.8` `:487-488` | `:1171-1172`; beds `:1390,2478`, UI cues `:2318,2330` | REAL but unsettable; inherit `sfx_volume` at backfill `:833-835` |

### General / gameplay / accessibility (authored 8 → port 7 shown)

| Setting | Port UI | Persistence | Effect site | Verdict |
|---|---|---|---|---|
| Language | `:623`, row `:766-833` | `locale="en"` `:506` | `Loc.set_locale` `:504-505,:828-831`; boot `:361-368` | LIVE, immediate persist `:832-833` |
| MouseSensitivity `Normal` (`GUS:4`) | `:615` (5-step) | `mouse_look_sensitivity` (`save_system.gd:515` step; scalar `0.0025` `:477` overwritten live) | `mouse_rad_per_px(step)` → `thief_character.gd:1601,1659-1661` | LIVE |
| GamepadSensitivity `Normal` (`GUS:6`) | `:925` (5-step) | `gamepad_look_sensitivity` `:516` | `thief_character.gd:1602,1864-1866` | LIVE (edge-boost reader dead, B2-23) |
| MouseInvertYAxis False (`GUS:5`) | `:616` | `invert_y` `:478` | pitch sign `:1643,1661`; **touch double-negates** (`mobile_touch_ui.gd:577-578` × `:2375`) | LIVE kb/pad; **touch no-op** |
| GamepadInvertYAxis False (`GUS:7`) | `:927` | `gamepad_invert_y` `:501` | `:1606,1863-1866` | LIVE |
| SprintToggle **True** (`GUS:2`) | `:621` | `sprint_toggle` `:479` default false | `:1609-1610,1676,2605-2612` | LIVE (default MISMATCH §3) |
| ReducedCameraBounce False (`GUS:3`) | `:622` | written `:439`, loaded `thief_character.gd:1611-1612` | **never read**; bob `:6943-6953` ignores flag | **PLACEBO** (§2.1) |
| Analytics (widget, no INI value) | absent | absent | — | ABSENT-PORT (authored row exists) |
| ShowTutorials (orphan ST key) | absent | absent | — | ABSENT both (no widget) |
| TouchSensitivity (port-only, mobile) | `:680` | `touch_sensitivity=2.5` | `mobile_touch_ui.gd:574-579`; compounded with `mouse_sens` `:2376` | LIVE |

### Input / rebinds (authored 91 shipping mappings / 52 IAs → port table 41 ids)

Full table in leaf 2 (reproduced key rows): 15 rebind cells (`primary_action, jump, crouch, crouch_hold⚠, sprint, move×4, tool_1..4, ping_menu, map_toggle`) at `settings_ui.gd:901-911` (rows `:939-963`, device toggle `:891-897`); persistence `settings.bindings={<port_id>:{kb:[UEkey…],pad:[UEkey…]}}` + `bindings_schema` (`input_rebinder.gd:11-24,76-78`; defaults `save_system.gd:511-512`) — UE key **names**, never Godot enums. Restore-on-boot: autoloads SaveSystem→InputContext (`project.godot:20,22`) → `input_context.gd:80-81` → `overrides_from_settings` (`input_rebinder.gd:38-72`) → `reload_bindings()`/`apply_to_input_map` (`input_context.gd:136-137`; `input_actions.gd:1173-1187`). Details + B2 findings in §5.

## 2. Placebo legs (save/show, no real effect) — file:line both sides

1. **P1 — Reduced Camera Bounce (fully placebo, lead-verified).** UI `settings_ui.gd:622`; save `:439` + `save_system.gd:480`; load `thief_character.gd:1611-1612` (decl `:414`). Consumer never reads it: the bob (`thief_character.gd:6943-6953`, `bob_amp` by sprint/crouch/idle) never references the flag. Lead grep `grep -rn reduced_camera_bounce game/src/` = 10 hits, all decl/load/UI/save — zero effect reads. Authored side has it (`DefaultGameUserSettings.ini:3 ReducedCameraBounce=False`, label `Settings.Gameplay.ReducedCameraBounce`) → port effect-site gap, not an invented setting.
2. **P1 — Subtitles: signal with no UI consumer and no setting at all.** Emitted `audio_manager.gd:518` (`signal subtitle_shown`), `:798`, `:2861`; comment `:38` admits "never presented as" subtitles. Consumers in `game/src`: **none** (lead grep: only `game/tests/test_vo_director.gd:673-674` connects). No subtitle on/off/size setting in UI/save/`project.godot`; HUD fonts hardcoded (`hud.gd:1216` etc.). VO descriptor is invisible in the shipped UI. (Faithful-absence note: authored side also has no subtitle setting — §3 — but the port **emits and discards** where UE's engine base has `bSubtitlesEnabled`, `Engine.hpp:14495`.)
3. **P2 — Resolution row inert in fullscreen/windowed-fullscreen.** Saved `:513`, shown `:636`; both effect sites apply size only in the windowed branch (`settings_ui.gd:1128-1132`, `save_system.gd:343-347`). Default is `windowed_fullscreen`, so the out-of-box path makes Resolution a no-op row.
4. **P2 — Mobile `render_scale`/`fps_limit` rows stomped.** VIDEO tab built unconditionally (`settings_ui.gd:626-647`), but `mission_controller.gd:283 → MobileProfile.apply_runtime` overwrites root `scaling_3d_scale` and `Engine.max_fps` from tier (`mobile_profile.gd:263-269`) at mission load. Desktop paths are real.
5. **P3 — Persisted-only no-ops / unreachable keys.** `motion_blur` (documented no-op, `save_system.gd:353-354`; authored default `True`); `display_monitor` (boot consumer `:326-329`, no UI can set it); `ambience_volume`/`ui_volume` (real buses, no sliders, inherit SFX at backfill `:833-835`); `gamepad_sensitivity=0.0025` (`save_system.gd:500`, zero readers — superseded by step keys); `fullscreen` legacy mirror (`settings_ui.gd:451`) + orphan `_fullscreen_check` (`:75,403-404,1358-1359`, never instantiated).
6. **P2 — `crouch_hold` rebind placebo** (input leaf): binds+persists, zero polls in `game/src` (admitted `input_actions.gd:271`). Plus 14 more bound-but-dead actions (B2 cross-ref §5) — binds that can never do anything.

## 3. Defaults: port vs authored (table)

Authored source `GUS` = `extracted/raw/TAT/Config/DefaultGameUserSettings.ini` (complete 20 lines, lead-verified verbatim):

```
[Settings.General] SprintToggle=True / ReducedCameraBounce=False / MouseSensitivity=Normal /
MouseInvertYAxis=False / GamepadSensitivity=Normal / GamepadInvertYAxis=False /
MouseSensitivityRel=0.862345 / GamepadSensitivityRel=0.866665
[Settings.Video] WindowMode=WindowedFullscreen / FOV=85 / MotionBlur=True
[Settings.Audio] MasterVolume=100 / MusicVolume=100 / EffectsVolume=100 / DialogueVolume=100
```

| Setting | Authored default | Port default | Verdict |
|---|---|---|---|
| Master/Music/SFX/Dialogue volumes | 100 (`GUS:17-20`) | 0.8 (`save_system.gd:484-489`) | **MISMATCH ×4** (100≡1.0 scale; port ships 20% quieter) |
| FOV | 85 horizontal (`GUS:13`), widget 80–100 | 54.54 vertical (`save_system.gd:53,481`) = 85H@16:9; range 50–105 (`settings_ui.gd:23-24`) | MATCH (converted); range mismatch |
| Mouse sensitivity | `Normal` (`GUS:4`), ladder Normal=1.0 (`DefaultGame.ini:484`) | `Normal` step; base 0.0025 rad/px explicitly "NOT authored" (`input_actions.gd:146-151`) | MATCH (step) / ABSENT-AUTHORED (absolute unit) |
| Gamepad sensitivity | `Normal` (`GUS:6`); ladder `DefaultGame.ini:485` | `Normal` step | MATCH |
| Mouse / gamepad invert-Y | False (`GUS:5,7`) | false (`:478,:501`) | MATCH ×2 |
| **SprintToggle** | **True** (`GUS:2`) | **false** (`save_system.gd:479`) | **MISMATCH** — every fresh profile plays hold-to-sprint where UE ships toggle |
| ReducedCameraBounce | False (`GUS:3`) | false (`:480`) | MATCH (but placebo §2.1) |
| WindowMode | `WindowedFullscreen` (`GUS:12`) | `windowed_fullscreen` (`:491`) | MATCH |
| MotionBlur | **True** (`GUS:14`) | false, no UI (`:499`) | **MISMATCH** (no-op either way) |
| Resolution scale | widget 25–100, no INI default | 1.0, range 0.60–1.00 | ABSENT-AUTHORED value; range mismatch |
| Resolution / VSync / FPS limit / Language / Quality tier | widget-only, **no INI default** (CDO-side, NEEDS-DUMP §6) | `1920x1080` / true / unlimited / `en` / `high` | ABSENT-AUTHORED |
| Subtitles, colorblind, flashing, UI-scale setting, Analytics row | absent / widget-only (Analytics) | absent | see §4 |

KF025–27 transcript values (Master 14, Music 4, 1920×1440, FOV 86 — `BREAKDOWN.md:114`) are a live user's modified state, **not defaults** — excluded.

### `UTATUserSettings` NEEDS-DUMP disposition (leaf 3, grep-proven)

r2's claim ("ABSENT from CXX dump") is **true only for the exact bare name, misleading as stated**:

- `grep -w UTATUserSettings` over `tools/ue4ss/output/CXXHeaderDump` (1050 files): **0 files / 0 hits**. The class exists under its real name: `class UTATGameUserSettings : public UGameUserSettings` at `TAT.hpp:9892`, `TArray<UTATUserSettingsCollection*> Collections` at `:9900`; 7 substring hits are only suffixed variants (`UTATUserSettingsCollection{,_Audio,_General,_Video}` `TAT.hpp:14021-14038`, `UTATUserSettingsInputAnyKey` `:14042`). Binding: `GameUserSettingsClassName=/Script/TAT.TATGameUserSettings` (`DefaultEngine.ini:801`).
- Per-tree counts: `docs/reference/clip_20261203_steam_full/clean` 0/0 (110 files, all `.jpg` — text grep vacuous); `docs/reference` (all) 1 file/1 hit — the staged `oracle_live_dump.jsonl:2` residency census ("UTATUserSettings not resident…UNRESIDENT"), **absent at HEAD**, not a dump; `extracted` 0/0 (binary-inclusive too); `tools/re` 0/0.
- **Genuinely NEEDS-DUMP:** CDO/collection-instance defaults for non-INI keys (VSync, Resolution, FPSLimit, QualityPreset, DisplayMonitor, Analytics, Language) — settings live in `TMap<FGameplayTag, FTATUserSetting>` (`TAT.hpp:4140,14024`) on collection instances; **no collection asset is extracted** (`grep -rilI UserSettingsCollection extracted/json extracted/raw` = 0 files). INI-covered defaults above are proven, not pending.

## 4. Accessibility (presence/absence proven by grep, not assumed)

Leaf 1 grep commands (`grep -rni … game/src | wc -l`, plus authored trees):

```
colorblind=0 colourblind=0 high_contrast=0 photosens=0 epilep=0 dalton=0
deuteran=0 protan=0 tritan=0 ui_scale=0 font_scale=0 text_scale=0   (game/src *.gd)
subtitle=20 (all audio_manager VO plumbing + test; 0 UI consumers) caption=1 (touch comment)
accessibility=1 (comment, thief_character.gd:1837)
Authored: extracted/raw/TAT/Config = 0 for colorblind/high_contrast/photosens/flashing/epilep/
dalton/subtitle/accessibility; docs/reference whole tree = 0 for colorblind/subtitle/accessibility/photosens;
CXX TAT.hpp subtitle grep = 0 (only engine-base bSubtitlesEnabled, Engine.hpp:14495)
```

| Feature | Authored? | Port? | Evidence |
|---|---|---|---|
| Subtitle toggle | **ABSENT** (complete 20-line GUS, ST_Settings keys, 25 widgets, CXX grep 0) | **ABSENT as setting**; VO signal emitted+discarded (§2.2) | grep above |
| Subtitle size | ABSENT | ABSENT (HUD fonts hardcoded `hud.gd:1216`) | grep above |
| UI scale (user setting) | ABSENT (engine-only `UIScaleCurve`/DesignScreenSize 3480×2140/HighDPI `DefaultEngine.ini:810-814`) | ABSENT (fixed stretch `project.godot:31-32`, `allow_hidpi=false` `:30`) | grep above |
| Colorblind modes | **ABSENT-proven** (INI + Settings JSON + CXX all 0) | **ABSENT-proven** (`game/src` grep 0) | faithful absence, not a gap |
| High-contrast | ABSENT-proven (same greps) | ABSENT-proven | faithful absence |
| Flashing/photosensitivity reduction | ABSENT-proven (only hits: street-car headlight comments `street_car.gd:8`, `mission_controller.gd:600`) | ABSENT-proven | faithful absence |
| Reduced camera bounce (a11y-adjacent) | PRESENT (`GUS:3`) | PRESENT+placebo (§2.1) | the one authored a11y-adjacent toggle the port ships wired to nothing |

**Verdict:** every missing a11y feature is a **faithful absence** except ReducedCameraBounce (authored, surfaced, placebo) and the subtitle signal dead-end (authored-absent as a *setting*, but the port builds the emission plumbing and presents nothing). Port-only EXPANSION candidates were not in scope to design — flagged, not proposed here.

## 5. Input + rebind persistence (B2 cross-ref, leaf 2)

- **Single global profile, per-device-type not per-device-instance:** `user://tat2_save.json`; `bindings={<port_id>:{kb:[UEkey…],pad:[UEkey…]}}` + `bindings_schema=1` (written, never read by any loader). Both kb+pad bound simultaneously (`input_actions.gd:1173-1187`) → **switching input device loses nothing**; what is lost: the Settings device-page selection (`_controls_device` resets KB every open `settings_ui.gd:63`, glyph-device toggle `:1153-1156` never restored on close `:217-226` — B2-11g), and authored multi-key defaults (a rebind replaces that device's whole list with one key, `input_rebinder.gd:221`; `map_toggle` loses `M`).
- **Restore-on-boot:** SaveSystem→InputContext (`project.godot:20,22`) → `input_context.gd:80-81` → `overrides_from_settings` (validates known action/key/device, drops unknowns, `input_rebinder.gd:38-72`) → `apply_to_input_map`. Sensitivity/invert restore is **distributed**, not in `apply_saved_settings` (`save_system.gd:287-368` = volumes/display/locale only): player at spawn (`thief_character.gd:1571`), every mouse-motion (`:1642`), physics tick (`:2595`), settings `_apply_live`→player group (`settings_ui.gd:493-496`). Stale `@export mouse_sens=0.0024` (`:299`) until first apply.
- **Conflicts:** interactive rebind **refuses** (never steals) with the authored sentence (`input_rebinder.gd:207-217`, per-device only `:204-206`; Escape cancels `settings_ui.gd:134-136`). **Load-time overrides are not cross-action conflict-sanitized** — a hand-edited save can double-bind one key (B2-30, confirmed). Pad rebind offered beyond authored scope (all 17 authored mappable rows kb/mouse; port shows same 15 cells on pad page — B2-33).
- **⚠ False-success persist (B2-29):** `persist()` returns `true` whenever `write_save` exists, ignoring its `Error` (`input_rebinder.gd:100-102`) — incl. corrupt-save refusal `ERR_FILE_CORRUPT` (`save_system.gd:1342-1345`). Rebind then lives in-memory only for that boot while UI reports success. `bindings_schema` written but never read.
- **Reset legs:** per-row ↺ resets current device only (`settings_ui.gd:955-961,1228-1242` → `input_rebinder.gd:232-238`); "Reset Bindings" clears all (`:929-935,1245-1257` → `input_context.gd:167-170`). `reset_defaults()` (`settings_ui.gd:313-343`) resets scalars+bindings but has **no UI caller** (button wired to Revert instead, `:697-704`) — dead reset leg. Revert restores open-snapshot incl. bindings (`:348-374`).
- **Bound-but-dead actions (15):** `secondary_interact, traversal, tool_select_next/prev, melee_toggle, mission_panel, attack, block, ranged_attack, ranged_reload, display_input_cycle, display_input_debug, crouch_hold, prevent_look_gamepad, prevent_move_gamepad` (+`tool_5` press→`pass` `thief_character.gd:1773-1780`). Authored-vs-port counts: authored 91 shipping mappings/52 IAs (3 contexts), 17 `player_mappable`; port 41 ids, `project.godot [input]` 39 (`look_mouse` metadata-only, `tool_5` runtime-registered). 12 shipping IAs coverage-only (`id==""`). Legacy `BackCancel/ToggleDevToolUI/Turn*` absent from port (0 hits).
- Runtime legs **not verified** (no Godot run this audit) — B2-29/30 are code-inspection-confirmed.

## 6. Apply-timing & mid-mission safety

- **Live-apply on change, persist on close** (default path): sliders `:1308-1315`, options `:1036-1040`, checks `:1347` → `_apply_live(false)`; persist only via `close_settings:223 → _apply_live(true) → write_save:506-507` (ESC `:150-152` and APPLY & BACK `:713` both route through close). Revert restores open-snapshot (`:348-374`). **Immediate-persist exceptions:** Graphics Quality dropdown (`:757-760`), Language (`:832-833`), rebinds (`:1225`), Mobile Quality (`mobile_profile.gd:137-138`) — these four survive a crash mid-session where a volume change would not. (Inconsistency, not a bug per se; flagged P3.)
- **Deferred:** `graphics_quality` takes effect only at next env build (§1) — mid-mission change looks like a no-op with no "applies next mission" warning. `display_monitor` is boot-only but unreachable from UI.
- **Restart-required:** none. Boot reapply `SaveSystem._ready:257`. No authored restart evidence available (collections NEEDS-DUMP, §3) — **not verified** authored-side.
- **Mid-mission safety:** settings openable from HUD pause (`hud.gd:3399`); window-mode/resolution/FPS/`render_scale`/volumes/FOV all apply immediately while paused — no restart prompt. No crash path found in code (headless-guarded `settings_ui.gd:1121-1122`); a fullscreen switch mid-mission is user-visible disruption by design. Resolution in fullscreen is inert (§2.3), so the default `windowed_fullscreen` + mid-mission open makes the two most visible rows (Resolution, Quality) the two that silently do nothing.

## 7. Top-5 findings

1. **P1 — Reduced Camera Bounce placebo** (§2.1): authored, surfaced, saved, loaded, never read. Lead-verified.
2. **P1 — Subtitle signal dead-end** (§2.2): `subtitle_shown` emitted, zero UI consumers, no toggle/size setting anywhere (authored-absent as setting; port plumbing presents nothing).
3. **P1 — Defaults drift:** volumes 0.8 vs authored 100 (×4), SprintToggle false vs authored **True**, MotionBlur false vs authored True (§3). Fresh profiles differ from UE out of the box on 6 keys.
4. **P1 — Rebind false-success persist** (B2-29, §5): `persist()` ignores `write_save` Error; corrupt-save refusal silently drops rebinds for the boot while UI shows success. `bindings_schema` never read.
5. **P2 — Silent no-op rows in the default path:** Resolution inert in (windowed-)fullscreen (§2.3) + `graphics_quality` deferred with no warning (§1/§6) + mobile rows stomped by tier (§2.4) — the VIDEO tab's most prominent controls do nothing in the configurations users actually run.

## 8. BLOCKERs / needs-dump

- **BLOCKER (evidence):** collection-instance defaults NEEDS-DUMP (§3) — no `UTATUserSettingsCollection` asset extracted; VSync/Resolution/FPSLimit/Quality/DisplayMonitor/Analytics/Language authored values unprovable from INI alone. INI-covered keys are proven and must not be re-flagged as dump-pending.
- **BLOCKER (persistence integrity):** B2-29 false-success `persist()` (§5) — a corrupt save makes rebinds appear saved while they are boot-only. Fix belongs to `input_rebinder.gd:100-102` (propagate `write_save` Error) — root-cause site cited, not fixed here (read-only audit).
- No other blocker: all other counts machine-derived from live greps on HEAD `4acab3c2`; `clean/` transcript values correctly excluded as non-defaults.
