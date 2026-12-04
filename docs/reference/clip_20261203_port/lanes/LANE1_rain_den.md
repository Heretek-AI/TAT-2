# LANE 1 — weather + Den atmosphere (rain-fidelity, den-atmosphere)

Branch `feat/playtest-1203-parity-sweep`. Hunt + one minimal consumer fix.
No commits/pushes. No Godot runs (headless/GPU forbidden this lane turn);
verification is pytest-on-`tools/` plus static probe-condition checks only.

Keyframes resolved via each dir's `KEYFRAME_INDEX.md` (exact filenames below).

---

## Fix applied (1 file)

**`game/src/core/weather_visuals.gd` — rain streak width to the authored aspect**

- `make_rain()`: streak quad `Vector2(0.035, 0.7)` → `Vector2(0.019, 0.7)`.
  Length kept at the established 0.7 m; width narrowed so the quad aspect
  (0.7/0.019 = 36.8) matches the authored `RainParticlesSizeRatio (1.5, 55.0)`
  aspect (55.0/1.5 = 36.67). Header mapping comment updated to cite the source.
- Why this is the defect root (not tuning): the old aspect-20 quad is ~1.8x too
  wide per the authored ratio, and with flat far-band alpha it renders as the
  discrete light-blue bars seen in PCKF01/PCKF24/PCKF25, where Steam KF01 shows
  streaks-not-resolvable. `SizeMin/Max 0.6–1.6` scale both axes, so aspect is
  the invariant across the random range.
- Probe safety (static, Godot not run): `probe_rain_streaks.gd` pins columns=16,
  transform-align, gravity, `size.y > size.x*8` (0.7 > 0.152 ✓), unshaded,
  no-material-billboard, additive — all untouched. `probe_weather.gd` pins
  grid/count/occlusion/lens/fog — untouched (amount, lifetime, gravity,
  emission, alpha, lens params all unchanged).

## Evidence (frame timestamp + keyframe + code file:line + extracted-data ref)

1. **Menu rain as sparse thick bars (FIXED root cause).**
   `00:02.00` + `PCKF01_00m02s_main_menu.jpg`
   (`docs/reference/clip_20261203_port/KEYFRAME_INDEX.md:48-49,79`) vs Steam
   `00:02.00` + `KF01_00m02s_startscreen.jpg`
   (`docs/reference/clip_20261203_steam/KEYFRAME_INDEX.md:37`: wet-cobble
   reflections, magenta mist, streaks not resolvable).
   Code `game/src/core/weather_visuals.gd:501-513` (quad size/alpha).
   Extracted `game/data/generated/vfx/niagara_overrides.json`
   `Art/Environment/Weather/BP_WeatherPreset_HeavyRain.json` →
   `RainNiagaraComponent` params: `RainParticlesSizeRatio {x:1.5, y:55.0}`,
   `SizeMin 0.6 / SizeMax 1.6`, `CloseBrightness 0.01–0.05`,
   `FarBrightness 0.3–0.5` (decoded producer output of
   `extracted/json/Art/VFX/Environment/Weather/BP_WeatherPreset_HeavyRain.json`;
   independently pinned by `game/tests/probe_niagara.gd:243-247`: 100 / 350 /
   0.6 / 1.6). Authored materials
   `extracted/json/Art/VFX/Environment/RainStorm/MI_RainDrops_Additive*.json`:
   `BLEND_Additive`, `MSM_Unlit`.

2. **Street rain PCKF16/PCKF24/PCKF25 sparse bars share the same builder.**
   `03:20.00` + `PCKF16_03m20s_courtyard_sign.jpg` (`KEYFRAME_INDEX.md:94`),
   `05:00.00` + `PCKF24_05m00s_rain_street.jpg` (`:102`),
   `05:08.00` + `PCKF25_05m08s_roof_rain_clocktower.jpg` (`:103`).
   Code `game/src/missions/mission_controller.gd:1007-1009` builds the same
   `WeatherVisuals.make_rain` volume from the `gloomy` preset
   (`game/data/generated/weather/gloomy.json`: `rain.enabled true`,
   `intensity 1.0`, `ground_wetness 1.0`; `map_weather.json`: guildhall→gloomy).
   Same aspect fix applies; no separate street code path exists.

3. **Menu rain layer itself is authored (no intensity fix made).**
   `game/src/ui/main_menu.gd:19-23,352-361` (`MENU_RAIN_INTENSITY 1.0`,
   documented APPROXIMATE). Extracted
   `extracted/json/Maps/Menus/MainMenu/BeautifulCorner_Startscreen_P.json`:
   `NiagaraActor_8` label `NS_Rain_BC` (+ `NS_RainStorm_Debris_BC`,
   3× `NS_ChimneySmoke_Huge_BC_*`) — the lobby preset
   (`midnight_clear_mission_lobby.json`: `rain.enabled false`,
   `intensity 1e-06`) is correctly bypassed for the 3D layer. 1.0 stands:
   the placed actor's cooked scalars are not recoverable.

4. **Lens-drop shader already matches authored (verified, no change).**
   `game/src/core/tat_lens_rain.gdshader:2-7` cites
   `AnimationSpeed .25 / MaskEdge .2 / MaskFalloff .1 / Tiling 2.0 /
   NormalStrength .05`. Extracted
   `extracted/json/Art/VFX/Environment/RainStorm/PostProcessMaterial/PPMI_RainDropsOnLens.json`
   `ScalarParameterValues`: exactly `0.25 / 0.2 / 0.1 / 0.05 / 2.0`.
   (Parent `PPM_RainDropsOnLens.json` material defaults differ; the MI
   instance values are the ground truth and they match.)

5. **Menu street renders dry — REPORT ONLY (needs `level_loader.gd`, forbidden).**
   Steam KF01 `00:02` shows wet-cobble reflections; port PCKF01 street reads
   flat/dry. Code `game/src/core/level_loader.gd:1083-1092`
   (`_ground_wet_for_map` fails closed to `0.0` on `map_hint == ""`) and
   `:8122-8134` (`_map_hint_from_paths` returns `""` for
   `Menus/MainMenu/BeautifulCorner_*` paths: only guildhall/old_manor/
   thieves_den/ftue match). `game/src/ui/main_menu.gd:187-191` loads the
   startscreen sublevels with no map hint, so the authored lobby
   `ground_wetness 0.5`
   (`game/data/generated/weather/midnight_clear_mission_lobby.json`) never
   applies. Fix belongs to the level-loader owner: recognise a menu hint or
   accept an explicit hint at the `load_sublevels` call site. Not touched.

6. **Den overexposure (blown whites) — REPORT ONLY (needs missions-lane file).**
   Port `00:13.00` + `PCKF02_00m13s_den_hub.jpg` (`KEYFRAME_INDEX.md:80`):
   white-blown map token + right-side pane; `00:37.00` +
   `PCKF04_00m37s_den_corner_ledger.jpg` (`:82`): five blown item lamps —
   vs Steam `00:14.00` + `KF02_00m14s_den_moonshaft.jpg`
   (`steam KEYFRAME_INDEX.md:38`, balanced teal shaft/frosted panes) and
   `00:40.00` + `KF05_00m40s_den_gramophone.jpg` (`:41`, readable kit, no
   blowout). Code
   `game/src/missions/mission_controller.gd:1175-1176`
   (`_setup_thieves_den_env` forces `tonemap_exposure = 1.9`) overrides the
   authored Den preset bias `0.5` → exposure `1.5`
   (`game/data/generated/weather/midnight_clear_thieves_den.json`
   `postprocess.auto_exposure_bias 0.5`; `weather_profile.gd:844-848`
   `tonemap_exposure = 1.0 + bias`). The +27% lift plus Den glow stack is the
   prime suspect for the PCKF02/PCKF04 clipping. Missions lane to confirm
   against `thieves_den` captures with Godot (forbidden here). Not touched.

7. **Den moon shaft + telescope vista present (no geometry fix made).**
   PCKF02 shows the west-window shaft landing mid-room; Steam KF02/KF04
   (`00:23.00` + `KF04_00m23s_telescope_cheese_moon.jpg`, `steam
   KEYFRAME_INDEX.md:40`) correspond to the ponder vista path
   (`mission_controller.gd:167-183,1402-1428`: `DEN_WEST_WINDOW_ANCHOR`,
   `DenMoonBeam`, `spawn_window_godray`, `_spawn_den_window_vista`).
   Hunt only: shaft reads thinner/whiter than Steam's teal volumetric wash —
   likely the same exposure stack as claim 6, same owner.

## Regen needed?

No. No generated data edited; producer `tools/parse_weather.py` untouched
(its gloomy `enable_rain` derivation and HeavyRain scalar decode were verified
read-only). The fix consumes already-generated authored numbers.

## Verification run (no Godot per lane rule)

- `python3 tools/test_check_consumers.py` → `PASS: 28 checks` (exit 0).
- `python3 tools/test_manifest_audit.py` → `PASS: 18 control groups` (exit 0).
- `python3 tools/check_consumers.py` → `CONSUMER AUDIT PASS`
  (442 generated files; runtime-read 163 / allowlisted 279), exit 0.
  (Repo `tools/test_*.py` suites are standalone `python3` scripts, not
  pytest-collectible; `pytest tools/ -k ...` collects nothing / hits two
  pre-existing collection errors in `test_census.py` / `test_parse_umg.py`
  (`NameError: PY`), untouched by this lane.)
- Static checks (python, no engine): edited file intact; `quad.size`
  assigned once as `Vector2(0.019, 0.7)`; old `0.035` literal gone;
  probe-144/145/146/147 pinned literals (`TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY`,
  `BLEND_MODE_ADD`, `BILLBOARD_DISABLED`, streak-ratio `0.7 > 0.019*8` ✓,
  `FOG_SKY_AFFECT_FLOOR`, `ground_wetness`) all still present and unmodified.
- Godot suites 144 (`probe_street_sky`), 145 (`probe_rain_streaks`), 146
  (`probe_wet_ground`), 147 (`probe_fog_street`) — NOT run (lane forbids
  headless/GPU). The edit preserves every condition those probes assert;
  a serial gate run must confirm before merge.
- NOTE: the shared tree carries other lanes' concurrent edits
  (`mission_controller.gd`, `thief_character.gd`, `contract_table_ui.gd`,
  `hud.gd`, untracked `ladder_truck.gd` / `test_ladder_truck.py` /
  `test_anim_consumer_pins.py`). Untouched; my diff is `weather_visuals.gd`
  only. `docs/reference/clip_*` JPEGs/KEYFRAME_INDEX work is untracked
  ingest shared across lanes.

## Open questions (need Godot / other lanes)

- Q1 (render, needs Godot): single flat alpha 0.38 vs authored
  close 0.01–0.05 / far 0.3–0.5 bands. Thinner streaks reduce the bar read,
  but a true fix is a camera-distance fade (near drops → close band). Needs
  capture iteration; blind tuning here would invent the compromise value.
- Q2 (render, needs Godot): authored `NS_Rain_BC`/`NS_Rain_WeatherSystem`
  run 3 layers (CPU drops + GPU drops + `RainSplashes`); the port builds one
  drop layer and no splash/mist layer. Splashes + fine-mist density are the
  likely remainder of "missing dense streaks + mist response" after aspect.
- Q3 (level-loader owner): menu wet hint (claim 5) — expose an explicit hint
  or recognise the startscreen paths so lobby `ground_wetness 0.5` applies.
- Q4 (missions owner): Den 1.9 vs authored 1.5 exposure (claim 6) and whether
  `_tone_down_den_shelf_gear` misses the PCKF04 wardrobe-lamp instances.
- Q5 (unchanged behaviour, noted): menu builds 3D rain but no lens layer;
  matches authored placements (no post-proc volume in the startscreen dump),
  so no action unless a reference shows otherwise.
