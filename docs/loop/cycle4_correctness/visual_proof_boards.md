# Cycle 4 — Visual proof boards (prep/inventory only)

**HEAD:** `8c19e1246d70127e4fc203b00c12ee690ec1bf97` · **Lane:** prep only, nothing committed.
**GPU blocker observed at start:** UE game lane active — Proton
`TAT-Win64-Shipping.exe` (copied `~/tat2-ref-build`, Xvfb `:99`, started 02:00) plus
Steam client. **No Godot/Steam/capture was launched by this lane.** All boards below
are built only from pre-existing on-disk images (CPU `magick montage` + CPU
`parity_score.py` single-pair scoring); no Godot image was fabricated.

**Convergence bar (PLAN.md §4):** every pilot row scored, `NOREF = FAIL` (never SKIP),
composite ≥0.85 starter → ≥0.95 after two clean cycles, no row regressing >0.02.
**Pilot bar (visual_parity_plan.md §8):** coverage + KF27 `met=9/9` + per-row floors
(proposed 0.60 UI / 0.55 world, corr ≥0.30) calibrated from pilot run 1.
Neither bar is met by this inventory; most rows below have never been scored at a
pilot-grade pose/resolution (see §3).

## 1. Counts (this lane, `git ls-files`/`find`/`identify`)

| Corpus | Count |
|---|---|
| Tracked reference JPGs under `docs/reference/` | **359** (= on-disk `.jpg`) |
| `clip_20261203_steam_full/clean/` pilot refs | **110** tracked, all cited KFs present, 1920×1080 |
| Godot e2e-parity PNGs on disk (gitignored) | **24** `build/qa/e2e_parity/parity_*.png`, all 1280×720 |
| Tracked PNGs under `build/qa/` | **0** |
| P5 captures on disk (`$P5_CAPTURE_DIR/`) | **0** |
| W7V captures on disk (`$W7V_CAPTURE_DIR/`) | **0** |
| Legacy `build/qa/vf_*.png` | 26 (incl. `vf_settings.png` 1280×720) |
| Pause candidate on disk | `build/qa/p0b_route/route1/S27_pause.png` 1920×1080 (route, not P5 Den pause) |
| UE Lane-F shots on disk (ephemeral) | 151 `shot_*.png` under `$HUNTF_DIR/F*/`, 1280×720 |

Provenance warning: the 24 e2e PNGs are gitignored and mixed-age — some mtimes
2026-12-09, others 2026-12-11 (the partial `--help` accident disclosed in
`visual_pilot10_prep.md` §0). Scores in §2 are therefore **measurements of those
files, not HEAD-verified gate evidence**. Example drift: stored
`parity_scores.json` menu = 0.641; re-scoring the current on-disk file = 0.686.

## 2. Pilot inventory — UE ref vs existing Godot capture vs current score

All UE refs: `docs/reference/clip_20261203_steam_full/clean/<KF>.jpg` (1920×1080).
All Godot e2e captures: `build/qa/e2e_parity/<name>.png` (1280×720) **unless noted**.
Scores: this lane ran `python3 build/qa/parity_score.py --capture <png> --reference <jpg>`
(CPU, 320×180 composite `0.40·hist+0.35·corr+0.15·(1−MAD)+0.10·brightness`, no masks)
on the existing files. `SHOT_MAP` in `parity_score.py` still maps only 6 e2e names.

| # | Screen | UE ref (exact) | Existing Godot capture | Score on existing file (this lane) | FOV / res mismatch | NOREF status |
|---|---|---|---|---|---|---|
| 1 | Menu | `KF001_00m01s_main_menu_neon.jpg` (alt `KF002_00m03s_main_menu_play.jpg`) | `parity_startscreen.png` | **0.686** hist .659 corr .585 mad .118 luma 59.5/41.6 (stored JSON: 0.641) | 720p vs 1080p ref; 2D UI, no FOV | Ref exists — scored (SHOT_MAP ✓) |
| 2 | Loading | `KF003_00m04s_loading1.jpg` (alt `KF032_03m35s_loading2.jpg`) | `parity_loading_screen.png`; also `vf_loading_a/b.png` | **0.506** hist .642 corr .095 mad .122 luma 21.0/41.8 | 720p vs 1080p; spinner unmasked | Ref exists — scored (SHOT_MAP ✓); no proven UE Lane-F stop |
| 3a | Den hub wide | `KF004_00m05s_den_entry_moonshaft.jpg` | `parity_thieves_den_wide.png` | **0.341** hist .234 corr .077 mad .107 luma 28.5/11.7 | **FOV 68°** (`capture_e2e_parity.gd:325`) ≠ 54.54°; 720p vs 1080p | Ref exists; pose/FOV invalid for pilot scoring |
| 3b | Den map table | `KF007_00m25s_map_table_guildhall.jpg` (+KF008–010) | `parity_thieves_den_map_table.png` | **0.622** hist .612 corr .447 mad .167 luma 68.2/63.4 | **FOV 58°** (`:358`) ≠ 54.54°; 720p vs 1080p | Ref exists — scored (SHOT_MAP ✓) but FOV-invalid baseline |
| 4 | Prep — Elway/manor | `KF030_03m25s_mission_prep_vault_heist.jpg` / `KF031_03m30s_mission_prep_countdown.jpg` (pairing unconfirmed) | `parity_mission_prep_manor.png` | vs KF030 **0.514** / vs KF031 **0.533** (hist .60/.66, corr ~.20, luma 58.8/30.4) | 720p; e2e S06 asserts lobby cam FOV≈20° (`:453-458`); countdown unmasked | Refs exist; **no SHOT_MAP entry, no prior baseline**; pairing TBD by eye |
| 5 | Prep — Guildhall | KF030/KF031 (as above) | `parity_mission_prep_guildhall.png` | vs KF030 **0.519** / vs KF031 **0.535** (corr ~.21) | 720p; P5 `prep` is guildhall-only (no P5 manor variant — G6) | Refs exist; **unmapped, no prior baseline** |
| 6 | Briefing | `KF033_03m40s_briefing_warburg_effigy.jpg` | `parity_start_letter.png` | **0.713** hist .505 corr .828 mad .103 luma 62.6/46.5 | 720p vs 1080p; typewriter phase unmasked | Ref exists; **unmapped, no prior baseline** (best corr in set) |
| 7 | Wardrobe | `KF018_02m00s_den_armoire_loadout.jpg` (sub-states KF019–024) | `parity_wardrobe.png` | **0.453** hist .642 corr **−.049** mad .193 luma 24.2/56.5 | 720p; P5 turntable auto-frame FOV 36° caveat (no P5 file on disk) | Ref exists; **unmapped, no prior baseline**; no proven UE stop |
| 8a | Ledger journal | `KF012_01m10s_ledger_journal.jpg` | `parity_ledger_journal.png` | **0.436** hist .460 corr .063 luma 23.4/13.0 | 720p; save unpinned in e2e (needs £26,275/L4 W7V/`P5_SEED` pin) | Ref exists; **unmapped, no prior baseline** |
| 8b | Ledger market | `KF013_01m15s_ledger_black_market_insult.jpg` (alt KF014) | `parity_ledger_market.png` | **0.518** hist .615 corr .116 luma 24.8/16.2 | 720p; save unpinned | Ref exists; **unmapped, no prior baseline** |
| 9 | Settings General/Video/Audio | `KF025_02m55s_settings_general.jpg`, `KF026_03m00s_settings_video.jpg`, `KF027_03m10s_settings_audio.jpg` | **No pilot harness.** Only `build/qa/vf_settings.png` (1280×720, default tab, no sidecar) | vs KF025 **0.666** / KF026 **0.601** / KF027 **0.550** — default-tab pairing **unverified**, treat as diagnostic only | 720p vs 1080p; tab identity unknown | 3 tabs: refs exist, **no scoreable capture**. **Controls tab: NOREF = FAIL** (no KF in any clip) |
| 10 | Pause | `KF028_03m18s_den_pause_menu.jpg` (alt `KF107_37m34s_pause_menu_148559.jpg`) | `build/qa/p0b_route/route1/S27_pause.png` (1920×1080, route pose — **not** P5 Den pause; no P5 pause file on disk) | **0.431** hist .419 corr .075 luma 17.6/11.4 | Pose mismatch (route vs Den ref); modal unmasked | Ref exists; **unmapped, no ref baseline** (P5 ROI stats only) |
| 11 | Mission view: foyer | `KF074_15m45s_foyer_purple_lights.jpg` | `parity_guildhall_foyer.png` | **0.498** hist .588 corr .090 luma 18.6/25.0 | 720p vs 1080p; SHOT_MAP ✓ | Scored (prior report: 0.534 on an older file) |
| 12 | Mission view: street | `KF046_06m05s_macneish_street_night.jpg` | `parity_guildhall_street_clean.png` | **0.496** hist .649 corr .026 luma 15.6/28.7 | 720p vs 1080p; SHOT_MAP ✓ | Scored (prior: 0.574) |
| 13 | Mission view: safe room | `KF034_03m50s_saferoom_exit_alley.jpg` | `parity_safe_room.png` (HUD hidden) | **0.501** hist .669 corr **−.099** luma 12.0/18.2 | 720p vs 1080p; SHOT_MAP ✓ | Scored (prior: 0.607) |

All 13 rows score **below** the PLAN §4 starter floor (0.85) and most below the
plan §8 proposal (0.55–0.60 / corr ≥0.30). That is calibration input, not a verdict:
720p-vs-1080p, wrong-FOV (Den rows), unmasked timers/modals, and mixed-age files
all depress the composite. Do not floor-ratchet from these numbers.

## 3. Contact sheets (existing images only, UE left / Godot right)

Built with `magick montage -geometry 640x360+4+4 -tile 2x` + `-depth 8 -strip`
(CPU only). Labels name the exact files; nothing was generated or painted in.

| Board | Rows | Path |
|---|---|---|
| 1 | menu, loading, Den wide (FOV 68°), Den map table (FOV 58°) | `docs/loop/cycle4_correctness/visual_boards/visual_board_1_menu_loading_den.png` (1296×1572, 2.1 MB) |
| 2 | prep manor (vs KF030), prep guildhall (vs KF031), briefing, wardrobe | `docs/loop/cycle4_correctness/visual_boards/visual_board_2_prep_briefing_wardrobe.png` (1296×1572, 1.8 MB) |
| 3 | ledger journal, ledger market, settings (KF025 vs `vf_settings`), pause (KF028 vs `S27_pause`), foyer, safe room | `docs/loop/cycle4_correctness/visual_boards/visual_board_3_ledger_settings_pause_mission.png` (1296×2358, 1.7 MB) |

Caveats visible on the boards: prep pairing (KF030 vs KF031) is asserted by
montage order only — scores differ by ≤0.02, so the pairing must be settled by eye
at calibration; settings Godot tile is the default tab only; pause Godot tile is a
route pose, not a Den backdrop.

## 4. Exact capture commands needed next (existing scripts/flags; run only when GPU is free)

Preconditions (code gaps from `visual_pilot10_prep.md` §4, re-verified this lane):
G10 still open (`capture_e2e_parity.sh:10-15` has no `--help` guard — any unknown
arg falls through to a capture); G1/G2 (`SHOT_MAP` = 6 entries, `--batch` always
exits 0, no `--mask-out`); G3 (no P5 settings shot); G5/G6/G7 (Den-table FOV 58°,
no P5 manor prep, P5 pause backdrop = foyer not Den).

```bash
# --- Godot, serialised under the shared flock, Xvfb :99 (P5, both sizes, pinned save) ---
DISPLAY=:99 XDG_DATA_HOME=$P5_DATA_HOME \
P5_OUT=build/qa/p5_pilot P5_TAG=pilot1 P5_SIZE=both P5_SEED=1 \
P5_ONLY=startscreen,den_hud,prep,briefing,wardrobe,ledger,ledger_market,safe_room,pause,pause_backdrop \
tools/godot --path game --rendering-driver vulkan --script build/qa/capture_p5_ui.gd
# W7V (wardrobe/ledger pins £26,275/L4 in code, capture_w7v_ui.gd:28):
DISPLAY=:99 XDG_DATA_HOME=$W7V_DATA_HOME W7V_SIZE=1080 \
W7V_ONLY=wardrobe_kf03,wardrobe_kf04,ledger_kf07,ledger_kf08,briefing,prep \
tools/godot --path game --rendering-driver vulkan --script build/qa/capture_w7v_ui.gd
# E2E suite (rows 2/3b/4/12 alts; 720p, mixed FOV — diagnostic until posed at 54.54°):
bash build/qa/capture_e2e_parity.sh           # full suite only; NEVER probe with --help (G10)
# Score (single-pair works today for any pair; extend SHOT_MAP before --batch):
python3 build/qa/parity_score.py --capture <png> --reference docs/reference/clip_20261203_steam_full/clean/<KF>.jpg
python3 build/qa/ui_pixel_stats.py --dir <p5dir> --strict   # briefing overflow / pause dim-blur hard fails
```

Settings row has **no command** until G3 is built: new P5 shots driving
`settings_ui.open_settings()` / `switch_tab(idx)` (`game/src/ui/settings_ui.gd:205,229`)
for General/Video/Audio; Controls stays NOREF until a UE frame exists.

UE side (Lane F, copied install only, never concurrent — proof run required):
```bash
LABEL=F9 MAP_LABEL=lobby-ready GAME_ARGS="-nosound -log" SECONDS=300 \
SNAP_TIMES="205,255" SHOT_TIMES="130,150,165,180,195,210,230,255,272" \
CLICK_EVENTS="55::920,465" \
LOOK_EVENTS="80::150,10|100::150,10|117::120,15|126::60,120|138::20,80" \
HOLD_EVENTS="88::w:3|108::w:3" \
KEY_EVENTS="132:f,138:space,175:f,205:space,235:f,250:Return" \
bash tools/re/offline_dump/laneF/drive_mission_f.sh
```
Proven stops: menu `s30`, Den `s75`, table `s115`, Elway lobby `s165`, briefing
`s195`, spawn `s205`. **Unproven stops (NOREF-stop tickets):** loading, wardrobe,
ledger, settings, pause — plus a combined menu→mission run inside one timing
and any 1080p UE ladder (hardcoded 1280×720).

## 5. Blockers (in order)

1. **GPU busy right now** — UE Proton lane active (`TAT-Win64-Shipping.exe`, Xvfb :99);
   no capture may start until it exits (repo serial-GPU rule).
2. **G10** `capture_e2e_parity.sh` arg guard missing — `--help` launches a capture.
3. **G1/G2** scorer: 6-entry `SHOT_MAP`, no masks, `--batch` exits 0 on unmapped —
   NOREF=FAIL is unenforced; prep/pause/loading rows need mask rects.
4. **G3** settings harness missing; **Controls tab NOREF**.
5. **G5/G6/G7** pose gaps: Den map-table at FOV 58° (needs 54.54°), no P5 manor
   prep, P5 pause backdrop is foyer vs Den refs.
6. **Provenance**: all on-disk Godot PNGs are gitignored/mixed-age; pilot run 1
   must recapture at HEAD into repo-adjacent ignored dirs with sidecars before
   any score is recorded in a tracked summary (G4: `docs/reports/visual-parity-summary.md`
   still does not exist).
7. **UE stops unproven** for loading/wardrobe/ledger/settings/pause (G9).

**Status: inventory + boards done; zero rows pilot-pass; recapture blocked on (1)–(3).**
