# Visual-parity capture loop — stood up and proven (2026-12-08)

Queue item 5 / blueprint §2 **G-A**: the loop that turns "the port looks wrong" into a
number. Until this existed, every rendering claim was unverifiable prose.

## What already existed vs what was missing

- **Capture half — already present.** `build/qa/capture_e2e_parity.sh` runs Godot under
  Xvfb (`:99`, 1280x720) with the Vulkan driver and `build/qa/capture_e2e_parity.gd`
  captures shots S01–S16 (21 PNGs) with per-shot luma/err checks.
- **Scoring half — did not exist.** Nothing compared a port capture against
  `docs/reference/clip_20261203_steam_full/clean/` (110 Steam keyframes). That is what was
  added.

## The scorer — `build/qa/parity_score.py`

Decodes both images through ffmpeg to raw RGB at a common size (so JPEG references and
PNG captures need no extra dependency), then reports measurements rather than a verdict:

| Metric | Meaning |
|---|---|
| `luma_mean` / `luma_stddev` | brightness and contrast of each frame |
| `hist_intersection` | 32-bin luma histogram overlap, 0..1 |
| `mean_abs_diff` | per-pixel \|Δluma\| normalised to 0..1 |
| `structure_corr` | Pearson correlation of the luma images |
| `score` | composite: 0.40·hist + 0.35·corr + 0.15·(1−mad) + 0.10·brightness |

Modes: single pair, `--batch <dir>` (uses an explicit `SHOT_MAP`), and `--self-test`.

**Self-test proves the scorer discriminates** rather than rubber-stamping:

```
PARITY_SCORE SELF_TEST PASS same=1.000 other=0.485
```

Identical frames score 1.000; two different keyframes score 0.485.

## Live run (verbatim)

Capture (existing harness, this machine's RTX 4070 via Xvfb):

```
PARITY_GD_DONE: shots_saved=21 image_failures=0 parity_passes=18 parity_fails=3
EXIT=0 SHADER_ERRORS=0 SCRIPT_ERRORS=0 MISSING_OR_EMPTY=0
PARITY_SUMMARY: shots=21 parity_passes=18 parity_fails=3 shader_errors=0 script_errors=0
```

Scored pairs:

```
PARITY_BATCH parity_loading_screen.png vs KF003_00m04s_loading1.jpg score=0.504 hist=0.640 corr=0.094 mad=0.123 luma=21.1/41.8
PARITY_BATCH parity_startscreen.png vs KF001_00m01s_main_menu_neon.jpg score=0.641 hist=0.773 corr=0.283 mad=0.105 luma=39.3/41.6
PARITY_BATCH_SUMMARY scored=2 unmapped=19 mean_score=0.572 shots=21
```

Read as measurements, not pass/fail:

- **Startscreen** is close in brightness (39.3 vs 41.6) and histogram (0.773) but low in
  structure (0.283) — layout/composition differs while the palette matches.
- **Loading screen** is markedly darker than the reference (21.1 vs 41.8) — a concrete
  lead for #284/#282 rather than a guess.

## Deliberate limitation

Only two shots are mapped. The other **19 are reported as unmapped**, not scored against a
guessed frame — a wrong pairing produces a meaningless number, which is worse than a
recorded gap. Extending `SHOT_MAP` requires matching each shot's pose to a specific KF,
which is owner/capture work.

## Not verified

- No threshold is enforced yet: the scorer reports, it does not gate. Deciding the pass
  floor per screen needs a few more mapped pairs and a human look at the frames.
- `make run` with a human watching is still not verified.

## #284 per-scene re-measure (2026-12-08, after the mesh/light waves)

Same scorer, same crop method (ffmpeg decode to a common size, 32-bin luma
histogram, structure correlation). `SHOT_MAP` gained one genuinely comparable
pair after inspecting both images:

```
PARITY_BATCH parity_thieves_den_map_table.png vs KF007_00m25s_map_table_guildhall.jpg
  score=0.611 hist=0.594 corr=0.438 mad=0.169 luma=69.2/63.4
PARITY_BATCH_SUMMARY scored=3 unmapped=18 mean_score=0.585 shots=21
```

- **Den map table: +9.1 % brighter than the reference** (69.2 vs 63.4 luma),
  with the closest structure correlation of any pair so far (0.438) because the
  composition is genuinely matched (map, castle pieces, ENTER MATCH, prep
  card); the selected mission differs (Constables' Guildhall vs Elway Manor).
- Named values behind the Den scene: preset `midnight_clear_thieves_den`
  (`fog.density = 0.3`, `sky.horizon_color = [1.9796, 2.5866, 3.0]`,
  `sky.cloud_opacity = 2.0`, `sky.stars_brightness = 3.0`,
  `sky.intensity = 1.0`), and the Den fog-energy compensation is capped at
  `DEN_FOG_ENERGY_COMP_MAX = 2.0` (`weather_profile.gd:179,202-203`). The
  +9.1 % is consistent with a fog/ambient contribution on top of the authored
  map-table lamp, but the lever has not been ablated yet — that needs one GPU
  capture per lever.
- **Foyer, parlor, street, safe room remain unmeasured on this head**: the
  existing capture harness has no clean (HUD-free) pose for those rooms —
  `parity_thieves_den_wide.png` is the mission-prep overlay, not a den shot —
  so mapping them would be a false comparison. They need new capture poses
  (foyer anchor `mission_controller.FOYER_VINE_POS = (30.70, 28.0, -47.1)`,
  street `(-76.5, 19.2, 24.5)`, safe room via `_safe_room_center()`, parlor
  TBD) and one GPU pass per lever.

This is a measurement, not a fix: the +9.1 % is now traceable to the named
preset fields above, and the remaining scenes are explicitly unmeasured rather
than assumed.

## #284 clean scene poses (S10b/c/d), measured

Added three HUD-free poses to the capture harness and mapped them to the closest
reference frames. Capture is green:

```
PARITY_GD_DONE: shots_saved=24 image_failures=0 parity_passes=21 parity_fails=3
EXIT=0 SHADER_ERRORS=0 SCRIPT_ERRORS=0 MISSING_OR_EMPTY=0
PARITY_SUMMARY: shots=24 parity_passes=21 parity_fails=3
```

Scores (same method):

| Scene | Pair | score | hist | corr | luma port/ref | delta |
|---|---|---|---|---|---|---|
| Foyer | S10b vs `KF074_15m45s_foyer_purple_lights` | 0.534 | 0.684 | 0.082 | 30.5 / 25.0 | **+22.0 %** |
| Street | S10c vs `KF046_06m05s_macneish_street_night` | 0.574 | 0.829 | 0.024 | 23.7 / 28.7 | **−17.4 %** |
| Safe room | S10d vs `KF034_03m50s_saferoom_exit_alley` | 0.607 | 0.925 | −0.043 | 17.2 / 18.2 | **−5.5 %** |

Read honestly:

- **Foyer +22 %**: same direction as the previously reported +28.4 % foyer delta, so the
  foyer over-brightness reproduces with an independent pose/capture. The lever is not yet
  ablated; candidates are the foyer's warm floor, the ward/door emissive and the gloomy
  preset exposure (1.15)/ambient (0.16) stack.
- **Street −17 %** and **safe room −5.5 %** do not reproduce the old table's signs
  (street +25.4 %, safe room +87.3 %). The old numbers came from centre-50 % crops of
  different poses; these poses are approximate (corr ≈ 0), so the *luma* delta is
  indicative while the composition is not matched. The high histogram overlaps
  (0.829 / 0.925) say the brightness distribution is close even where structure differs.
- **Parlor remains unmeasured**: no clean pose yet (the parlor has no authored marker in
  the Guildhall/OldManor extracts beyond `OldManor_Contract08`).

Next measurement step is one-lever ablation on the foyer pose (exposure, ambient, fog) —
one GPU capture per lever, scored with the same command.

## #284 foyer one-lever ablation (measured)

Same foyer pose, same reference (`KF074_15m45s_foyer_purple_lights`), one runtime
switch per run (`build/qa/ablate_foyer.sh` -> `capture_foyer_ablation.gd`):

| Lever | luma port | delta vs ref 25.0 | score |
|---|---|---|---|
| baseline (`TAT2_AEM=fixed`, default) | 32.0 | **+28.0 %** | 0.505 |
| `TAT2_GI=off` (no SSIL) | 32.2 | +28.8 % | 0.501 |
| `TAT2_AO=off` | 32.0 | +28.0 % | 0.503 |
| `TAT2_IBL=ambient` | 15.7 | −37.2 % | 0.409 |
| `TAT2_AEM=model` | 31.9 | +27.6 % | 0.505 |
| `TAT2_AEM=meter` | **28.1** | **+12.4 %** | 0.538 |

Attribution:

- **SSIL and AO are not the cause** (no measurable change), and IBL-off is already
  correct: turning it on over-corrects the foyer to −37 %.
- **Exposure is the named lever**: the metered path drops the scene 32.0 → 28.1,
  removing about 56 % of the excess (+28 % → +12.4 %). The port's default is the
  `fixed` anchor 1.15 (`auto_exposure.gd`), which is the #26 look decision; flipping
  the default is therefore an owner decision, not a silent fix.
- The remaining ~12 % is content/lighting (foyer warm floor, ward and door emissives)
  and needs the next lever (per-light energy or fog), not exposure.

Parlor remains unmeasured: the Old Manor extracts label a "Lounge" area but carry no
placed anchor for it, so a clean parlor pose needs geometry work rather than a guess.

## #284 parlor red fire glow — traced to authored FlameColor

The acceptance item "trace the parlor's lost red fire glow to a specific authored
light/emissive (or record it as unavailable)" is answered by the material data:

```
/Game/Art/Effects/Fireplace/M_FireMesh          FlameColor = [1.65, 0.1604, 0.0, 1.0]
/Game/Art/Effects/Fireplace/MI_FireBarrelCenter FlameColor = [0.8,  0.0778, 0.0, 1.0]
```

`niagara_library.material_tint()` reads `FlameColor` explicitly (its R1 note cites these
two rows), so the parlor fire glow has an authored source and is not missing data.

The parlor *scene* itself still has no matched capture pose (the Old Manor extracts label
a "Lounge" area but carry no placed anchor), so its luma delta stays unmeasured rather
than guessed.
