# Serial GPU visual adjudication — 2026-12-01 (HEAD `bb1fc88`)

Defaults: Xvfb Vulkan 1920x1080, `TAT2_AEM=fixed TAT2_IBL=off TAT2_NAV=off TAT2_STATETREE=off`.
One Godot at a time under `/tmp/opencode/tat2-godot.lock` (`p0b_capture.sh` self-locks;
P5 via `flock … xvfb-run …` argv form). No code changes, no shader tuning.
Levels: 107 `*.tatlevel.json` present (P0 restore done).

## 1. KF27 (C_55-clear wide vs pinned)

Run: `build/qa/p0b_capture.sh --poses=foyer_beam,foyer_beam_wide --tag=kf27_adjud` (exit 0, wall 91 s)

| pose | file (gitignored) | P0B_KF27 | note |
|---|---|---|---|
| `foyer_beam` (pinned) | `build/qa/p0b/captures/kf27_adjud/foyer_beam.png` (mean601 34.71) | **5/9** `emitter_box=false emitter_at_kf27=false beam_row_band=false one_band=true row_excess_ge_2=true glow_falloff=false core_neutral=true no_cream_slab_10pct=true cream_reference_like_2pct=true` | pinned, unchanged |
| `foyer_beam_wide` (C_55-clear, eye 29.4,29.67,-52.25) | `build/qa/p0b/captures/kf27_adjud/foyer_beam_wide.png` (mean601 37.74) | **8/9** `emitter_box=true emitter_at_kf27=true beam_row_band=true one_band=true row_excess_ge_2=true glow_falloff=false core_neutral=true no_cream_slab_10pct=true cream_reference_like_2pct=true` | matches `kf27_side/score.txt` 8/9 |

Material terms (record only, NOT tuned):
- `core_neutral=true` both poses (wide `core_sat_p95=0` vs ref 35, tolerance 60).
- `glow_falloff=false` both poses (wide `glow_1pct=(+148.55,+134.61)` vs excess 168.02; pinned `(+79.74,+76.23)` vs 82.45). Authored fake-glow width path;
  `game/src/core/tat_beam.gdshader` header records the 1.0 m side lobe masked by
  `T_Noise2`/`T_Noise_01` which the shader does not sample — producer item, no shader change.

Evidence: `docs/reports/logs/p0b/kf27_adjud/{manifest.json,capture.log,capture.log.gpu_before,capture.log.gpu_after,score.txt}`;
full scorer output: `docs/reports/logs/gpu-adjud-20261201/kf27_{wide,pinned}_score.txt`.

## 2. Exposure (gate dark / foyer bright split, defaults)

Run: `TAT2_AEM=fixed TAT2_IBL=off build/qa/p0b_capture.sh --poses=gate,upper_foyer,yaw180 --settle-seconds=25 --tag=exposure_adjud` (exit 0, wall 163 s).
Manifest `P0B_START … settle_s=25.00`, log confirms `exposure=1.150`, `ambient_energy=0.16`.

| pose | median mean601 | lt8 | peak |
|---|---|---|---|
| gate | 23.28 | 24.8% | 248.5 |
| upper_foyer | 39.74 | 4.6% | 255.0 |
| yaw180 | 39.01 | 3.5% | 255.0 |

Split confirmed: gate ~16 points darker than the foyer pair (street-side approach vs interior).
ROI stats: `docs/reports/logs/gpu-adjud-20261201/exposure_stats.txt`.

Cited (not re-measured this run, defaults unchanged):
- AEM: authored `AEM_Basic` target EV100 **-4.864** → converged `tonemap_exposure` **0.2617**,
  **2.14 EV darker than fixed 1.15** (`docs/reports/phase3-gpu-20261128.md` §7). Meter stays off.
- IBL: `ibl_ambient/capture.log` ambient path `energy=0.001540 color=(1.7585,0.8483,0.2696)`
  vs off-path flat `0.16`; ambient run is 1.0–1.6 EV darker interior. Default stays off.

## 3. Landscape gap_view A/B (discard vs raw vs off)

Runs (each exit 0, ~45 s):
`TAT2_LANDSCAPE_MASK=discard|raw|off build/qa/p0b_capture.sh --poses=gap_view --tag=landscape_adjud_{discard,raw,off}`.
Logs confirm `mode=discard … discard=1 raw=0`, `mode=raw … discard=0 raw=1`, `mode=off … sample=0 discard=0 raw=0`.
All three frames report `mean601=26.74 lt8=9.7 peak=248.5` (global tonemap does not move).

Full-res RGB RMSE via `tools/png_rgba.py` (`docs/reports/logs/gpu-adjud-20261201/landscape_rmse.txt`):

| pair | RMSE8 | RMSE/255 | RMSE16 | diff px | maxdiff |
|---|---|---|---|---|---|
| discard↔raw | 0.0914 | 0.000358 | 23.492 | 15898/2073600 0.7667% | 46 |
| off↔raw | 0.0623 | 0.000244 | 16.022 | 54/2073600 0.0026% | 46 |
| discard↔off | 0.0669 | 0.000262 | 17.191 | 15878/2073600 0.7657% | 7 |

Prior (2026-11-28, same pose/decoder): discard↔raw **1.0077**, off↔raw **0.0769**.
At this HEAD the discard↔raw gap measures **~11× smaller** (0.09 vs 1.01); off↔raw
is comparable (0.06 vs 0.08). Subject remains small; numbers only, no look claim.
`mean601` also moved 30.31 → 26.74 vs the November run (scene/HEAD drift, recorded not explained).

## 4. P5 pixel score (21 slices present, mapping recorded not invented)

Run: `flock /tmp/opencode/tat2-godot.lock xvfb-run -a -s "-screen 0 1920x1080x24" env … tools/godot … --script …/build/qa/capture_p5_ui.gd`
with `P5_OUT=/tmp/opencode/p5-ui-captures/20261201T050402Z P5_SIZE=both` → `P5_CAPTURE_DONE captures=28 failures=0`.
Scorer: `python3 build/qa/ui_pixel_stats.py --dir …` → `UI_PIXEL_STATS PASS rows=28` (non-strict).

- `GEM_PAYLOAD present=true: layers=21` (sidecars: `hud.gem=path:authored_array bound:true layers:21 kind:directional …`).
  `game/data/generated/ui/stealthball_array.json`: `slices=21`, `mapping.kind=directional`,
  `derivation.selection=derived-approx` — recorded as-is, no mapping invented.
- Prompt rows (Rec.709 text p98 vs background median; floor 4.5 for reference only):
  crank `roi.prompt` 4.79 (720) / 4.91 (1080); doors `roi.prompt` 8.30 / 9.94,
  `prompt_secondary` 10.20 / 9.91; key `key_row` 3.71 / 3.90; prep `roi.prompt` 8.20 / 7.92.
  (November: crank 3.73/4.32, doors 3.03/3.68 — both now measure higher at this HEAD; recorded, not judged.)
- Controls unchanged: `den_hud` compass rule 52/80 px; `contract_table` legend 7.11/5.54;
  `pause` dim 0.2989/0.3081 modal 5.85; briefing 11/10 lines `overflow=False`;
  crank gem concealed (`amount:0.000`, `GEM_ANGLE` printed not gated).

Evidence: `docs/reports/logs/gpu-adjud-20261201/{ui_pixel_stats.log,ui_pixel_stats.json,sidecars/*.txt}` (28 sidecars).
Frames stay in `/tmp/opencode/p5-ui-captures/20261201T050402Z/` (ephemeral, gitignored).

## Dedupe

- KF27/exposure: re-measures #26/#76 poses; does not replace the live-reference 120-row baseline (#13, pending, no GPU run here).
- No fixes, no code changes, no thresholds changed.
