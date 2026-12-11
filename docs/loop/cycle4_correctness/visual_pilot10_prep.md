# Cycle 4 Phase A — Lane V prep: pilot-10 capture/compare inventory

**Scope.** Read-only inventory for the Lane V pilot-10 captures. No capture
was run for this file (one accident disclosed in §0). Every command below is
copied from live source on current `HEAD`; wall times are estimates from
`visual_parity_plan.md` §7, **not measured this lane**.

**HEAD note.** The brief said `38d5e042`; live `git rev-parse HEAD` is
`16a2a860599021b11ca57ade67938be03f5109ef` (short `16a2a860`), with
`tools/re/offline_dump/dump2/{drive.sh,live_actors.py}` modified and the
`docs/loop/cycle4_correctness/*` docs untracked. All citations below are
against `16a2a860` + that dirty tree.

## 0. Incident disclosure (honesty)

Probing `bash build/qa/capture_e2e_parity.sh --help` **launched a real
capture**: that wrapper has no `--help` guard — it ignores every argument
except `--strict` (`capture_e2e_parity.sh:10-15`) and falls through to the
Godot run (`:36-38`). The run crashed with signal 11 after S07
(`build/qa/e2e_parity/capture_e2e_parity.log` tail: `handle_crash: Program
crashed with signal 11`), wrote gitignored PNGs under
`build/qa/e2e_parity/`, and its Xvfb `:99` was killed and lock removed.
Nothing was committed; no scored claim is taken from that partial run.
This is tooling gap **G10** below — fix the guard before the pilot.

## 1. Machine counts (verified by `find`/`git ls-files`/`ls`, this lane)

| Corpus | Count | Locations |
|---|---|---|
| Tracked reference JPGs | **359** (`git ls-files docs/reference/ \| grep -ci jpg` = 359; `find docs/reference -iname '*.jpg'` = 359 — tracked == on-disk) | `clip_20261203_steam_full/` 220 (110 `clean/` KF001–KF110 + 110 `annotated/`), `clip_1795033698901/` 60 (30 clean + 30 annotated), `clip_20261203_port/` 60 (29 `clean/` PCKF01–29 + 31 `scan/`), `clip_20261203_steam/` 19 `clean/` |
| `build/qa/` scripts | **46 `.gd`, 48 `.sh`, 23 `.py`** (`ls build/qa`) | of which `capture_*.gd` = 21, `capture_*.sh` = 7 |
| Tracked PNGs under `build/qa/` | **0** (`git ls-files 'build/qa/*.png' \| wc -l` = 0) | on-disk `build/qa/e2e_parity/*.png` = 30 (gitignored) |
| Lane F on-disk shots | F1–F9 under `/tmp/opencode/huntF/F*/shot_*.png` (7–22 per run) | **ephemeral** — plan §10: `/tmp` is not evidence; pilot must recapture/archive |

All pilot references below live in
`docs/reference/clip_20261203_steam_full/clean/` (110 JPGs, verified on disk
for every KF cited: KF001, KF003, KF007, KF012, KF013, KF018, KF025–027,
KF028–031, KF033).

## 2. Existing tooling inventory (verify-don't-trust)

### 2.1 Godot capture harnesses (`build/qa/`)

| Harness | Entry / CLI | Res / FOV | Inputs → outputs | Determinism |
|---|---|---|---|---|
| **P5 UI** `capture_p5_ui.gd` (841 ln) | No `.sh` wrapper. `DISPLAY=:99 XDG_DATA_HOME=/tmp/opencode/p5-ui-data tools/godot --path game --rendering-driver vulkan --script build/qa/capture_p5_ui.gd` (header `:27-31`). Env: `P5_OUT` (default `/tmp/opencode/p5-ui-captures/<run_id>`), `P5_TAG` (default `p5`), `P5_SIZE=both\|1080\|720` (default both: 1280×720 then 1920×1080, `:36,68`), `P5_ONLY=<csv>` (`:37`), `P5_RUN_ID`, `P5_SEED` (`:40`, default `0`=authored) | 720p+1080p; `SHIPPED_FOV=54.54` KEEP_HEIGHT (`:46,261-262`); wardrobe turntable auto-frame `fov=36` (sidecar `:386`) | 14 shots (`:58-63`): startscreen, den_hud, wardrobe, ledger, ledger_market, contract_table, prep, briefing, safe_room, crank, doors, key, pause_backdrop, pause → `<shot>_<tag>_<w>x<h>.png` + `.txt` sidecar (engine/size/save-profile/camera/HUD-state/ROI stats). **No settings shot, no loading shot, prep = guildhall only.** | Frozen rig: `player.set_process(false)` + `set_physics_process(false)` (`:292-293`); `_stage_hud()` = `hud.set_process(false)` for crank/doors/key (`:497-500`); standalone `main_menu.gd`/`mission_prep_ui.gd` for startscreen/prep. Save pin: if `P5_SEED` is *set* (any value), profile forced level 4 / xp 94 / currency 26275 (`:756ff`). **Map seed is NOT applied** — `_mission()` (`:218-255`) never sets `active_map_seed` (gap G-seed) |
| **E2E parity** `capture_e2e_parity.sh/.gd` (96/880 ln) | `bash build/qa/capture_e2e_parity.sh [--strict]` — the *only* flag; `--help` launches a capture (§0). Wrapper: Xvfb `:99` 1280×720 → `tools/godot --path game --rendering-driver vulkan --script ../build/qa/capture_e2e_parity.gd` (`:23,36-38`) | 1280×720 only (`TARGET_SIZE`, `.gd:9`); **mixed FOV**: S02 den_cam 68° (`.gd:325`), S03 map_cam 58° (`.gd:358`), S06 lobby asserts cam FOV≈20° (`.gd:453-458`) — all violate the 54.54° pilot rule (plan §3.2) | 24 EXPECTED shots (`sh:44-69`): startscreen, den_wide, map_table, wardrobe, ledger_journal, ledger_market, prep_manor, prep_guildhall, loading_screen, start_letter, spawn_hud, macneish_ssr, foyer, street_clean, safe_room, zipwire_crank, smokebomb_arc, vistara, guard_alert, slithersap, lockpick, map_overlay, ping_radial, old_manor → `build/qa/e2e_parity/parity_*.png`. No per-shot filter — full suite or nothing | HUD hidden only for S10b/c/d (`(gh_hud as CanvasLayer).visible=false`, `.gd:598`); seed/save unpinned (only `difficulty/thief_id/contract_order` set) |
| **W7V UI** `capture_w7v_ui.gd` (420 ln) | `DISPLAY=:99 XDG_DATA_HOME=/tmp/opencode/w7v-data tools/godot --path game --rendering-driver vulkan --script build/qa/capture_w7v_ui.gd`. Env: `W7V_OUT` (default `/tmp/opencode/w7v-captures`), `W7V_TAG` (default `after`), `W7V_SIZE=1080\|720` (default 1080, `:18-19`), `W7V_ONLY=<csv>` (shots: prep, wardrobe_kf03, wardrobe_kf04, wardrobe_chameleon, ledger_kf07, ledger_kf08, briefing, den_poster) | 1080p default (720 optional); 54.54 via inherited cams where applicable | PNG + `.txt` sidecar (engine/size/camera/weather/save-profile/ROI luma) | **Save pinned in code**: `KF08_CURRENCY=26275, KF08_XP=1500, KF08_LEVEL=4` (`:33-35`), spider/contract 2 (`_run`) — the £26,275/L4 snapshot the ledger refs need |
| **P0B poses** `p0b_capture.sh/.gd` (424/1234 ln) | `build/qa/p0b_capture.sh [--poses=<csv>] [--seed=<int\|derived>] [--tag=<t>] [--beam-card=on\|off] [--ao=on\|off] [--settle-seconds=<0\|>=25>] [--dry-run\|--self-test] [-h\|--help]` (usage `:5-11,63`; `--help` verified working) | 1920×1080, 54.54° KEEP_HEIGHT (`gd:47-48`); 9 poses (`gd:59`: gate, upper_foyer, yaw180, foyer_beam, foyer_beam_wide, lounge, lounge_beam, beam_close, gap_view) | `build/qa/p0b/captures/<run>/<pose>.png` + tracked `docs/reports/logs/p0b/<run>/manifest.json` + `capture.log` (`sh:14-16`); run id `<UTC>_<short12HEAD>_b<on\|off>` (`sh:173`) | Settle 60 frames + capture 5, median-mean frame (`gd:33-35`); `OFFICIAL_CLIP_SEED=1025051536` (`gd:57`); shared flock `/tmp/opencode/tat2-godot.lock` held only around Godot (`sh:386-387`) |
| **P0B route** `p0b_route.sh/.gd` (382/2306 ln) | `build/qa/p0b_route.sh [--seed=..] [--tag=..] [--dry-run\|--self-test] [-h\|--help]` (verified) | 1920×1080, 54.54° (`gd:45-46,612-613`) | `build/qa/p0b_route/<run>/<beat>_<frame>.png` + tracked manifest/log; every mode exports `TAT2_PARITY_ONLY=1` | Staged (`route_claim=none`, `sh` header); seed via `--seed` → `active_map_seed` (`gd:1137-1143`) |
| **Denfix** `denfix_capture.gd` (214 ln) | Direct: `DISPLAY=:95 TAT2_DEN_CAPTURE_DIR=<dir> tools/godot --path game --rendering-driver vulkan --script build/qa/denfix_capture.gd` (header `:3-5`; env `TAT2_DEN_CAPTURE_DIR`, contained to repo or `/tmp/opencode`) | 1280×720; FOV 74/62/62/58 per shot (KF02/KF06/KF09/KF10) — **pilot-unsuitable FOVs** | 4 PNGs: `KF02_wide_entry.png`, `KF06_window.png`, `KF09_candles.png`, `KF10_map_table.png` → default `/tmp/opencode/denfix` | HUD hidden (`(hud as CanvasLayer).visible=false`); `set_den_selected_map("guildhall")` pinned |
| **Loading (legacy)** `capture_loading.gd` (31 ln) | Direct godot `--script build/qa/capture_loading.gd` (no wrapper, no flags) | 1280×720 (`:16`) | `vf_loading_a.png` / `vf_loading_b.png` in `build/qa/` — no sidecar | None |
| **VF (legacy)** `capture_vf.gd/.sh` | `bash build/qa/capture_vf.sh` (Xvfb:99 → vulkan `--script capture_vf.gd`) | 1280×720 | `vf_startscreen.png`, **`vf_settings.png`** (settings_ui as CanvasLayer, 6-frame wait, default tab only, `gd:39-43`), `vf_mission_prep.png`, `vf_guildhall*.png`, `vf_old_manor.png` — no sidecars, no tabs | None |
| **Live-reference prep** `p0b_live_capture.sh` (713 ln) | Subcommands only: `preflight\|copy\|verify-copy\|stage\|capture-cmd\|verify\|steps` (header `:24-30`). **Never launches anything** — `capture-cmd` prints the owner's 1440p command | n/a (played route, owner-run) | Copied prefix `/tmp/opencode/tat2-ref-prefix`; hashes frames in `$HOME/Videos/tat2_ref_<date>/` | Ethics boundary for the Steam install (plan §2.3) |

Other `capture_*` one-offs on disk (21 `.gd` total): `capture_fogoff`,
`capture_foyer_ablation/once`, `capture_freeplay`, `capture_guildhall_door/gate`,
`capture_mp_only`, `capture_pg1_cost/teardown`, `capture_review`,
`capture_saferoom_once`, `capture_track_c`, `capture_ui` (startscreen/prep/
wardrobe 720p, no sidecar), `capture_void`, `capture_w1_trim_neon`,
`capture_zipwire_hang` — none is a pilot vehicle; P5/W7V/e2e-parity cover
every pilot screen except settings (gap G3).

### 2.2 Scorers (the composite + friends)

| Tool | Metrics | Thresholds / exit | Masks |
|---|---|---|---|
| **`build/qa/parity_score.py`** (269 ln) — the composite scorer | ffmpeg-decode both to 320×180 (`:234-235` default), ITU-601 luma; composite = `0.40·hist + 0.35·max(0,corr) + 0.15·(1−MAD) + 0.10·brightness` (`:121-126`); reports hist_intersection (32-bin), structure_corr (Pearson), mean_abs_diff, luma mean/stddev per side. Modes: `--capture/--reference [--json]`, `--batch <dir>`, `--self-test` (`--help` verified) | **None.** Single-pair exit 0; missing file exit 2 (`:249-252`); batch **always returns 0** even with unmapped shots (`:227`) — NOREF=FAIL is not enforced anywhere today (gap G2). Self-test: same>0.99 (`:154`) | **None** — whole frame. No `--mask-out` flag exists (plan §4.1 proposal is unbuilt) |
| `build/qa/p0b_roi_stats.py` (1033 ln) | KF27 9 criteria (`kf27_beam_reference.json`) + 16×9 cellmap: cream = luma≥170 & sat≤46; `cream_unexplained` port≥5% & ref<1%; \|Δmean\|≥12 brighter/darker (`:19-22`). Poses: 9 (`--pose` enum); `POSE_REFS` maps 7 poses to KF27, gate→KF16 (`:143-152`) | Reference-only gate `met=9/9` (the repo's only wired reference check); `--allow-cells` manual exceptions only | Cell exceptions only; pose-bound to KF27 — generalising to pilot rows is unbuilt (gap G12) |
| `build/qa/ui_pixel_stats.py` (751 ln) | P5 sidecar-correlated ROI metrics: gem lit-frac/angle, compass rule, prompt contrast+clip, pause dim+blur pair, briefing line/overflow (`:11-27`); CLI `--dir [--json] [--size 720\|1080] [--shots] [--require] [--strict]` (header `:32-38`) | `--strict`: prompt contrast ≥4.5 (`:67`), pause dim ≤0.90 / blur ≤0.60 (`:68-69`), briefing overflow fail, clipped text fail; default report-only | ROI rects from sidecars (modal rect excluded from pause world-diff) |

SSIM/PSNR/perceptual-hash: **absent repo-wide** (plan §0; not required for pilot).

### 2.3 Pilot-10 scored baselines today (grep-verified)

`SHOT_MAP` (`parity_score.py:165-176`) maps exactly **6** e2e shots:
startscreen→KF001, loading→KF003, map_table→KF007, foyer→KF074,
street_clean→KF046, safe_room→KF034. Verbatim scored lines
(`docs/reports/visual-parity-loop-20261208.md`):

> `PARITY_BATCH parity_loading_screen.png vs KF003_00m04s_loading1.jpg score=0.504 hist=0.640 corr=0.094 mad=0.123 luma=21.1/41.8` (`:51`)
> `PARITY_BATCH parity_startscreen.png vs KF001_00m01s_main_menu_neon.jpg score=0.641 hist=0.773 corr=0.283 mad=0.105 luma=39.3/41.6` (`:52`)
> `PARITY_BATCH_SUMMARY scored=2 unmapped=19 mean_score=0.572 shots=21` (`:53`)
> `PARITY_BATCH_SUMMARY scored=3 unmapped=18 mean_score=0.585 shots=21` (`:85`, after map-table 0.611 `:83-84`)
> Foyer 0.534 / Street 0.574 / Safe room 0.607 (`:127-129`)

Pilot consequence: **main menu, loading, Den map-table have a scored
baseline; prep×2, briefing, wardrobe, ledger, settings, pause have none
anywhere** (no `PARITY_BATCH` line, no `SHOT_MAP` entry, no summary file —
`docs/reports/visual-parity-summary.md` does not exist, verified by `ls`).

### 2.4 UE-side reference path — Lane F ladder

`tools/re/offline_dump/laneF/drive_mission_f.sh` (513 ln) **does capture
frames**: `shot()` = `ffmpeg -y -f x11grab -video_size 1280x720 -i :98
-frames:v 1 "$OUT/shot_$1.png"` (`:268`), `OUT=/tmp/opencode/huntF/$LABEL`
(`:56`). Stops: `shot settle` after settle poll; end of every
`snapshot()` (census tags); `SHOT_TIMES` shot-only stops (`:485-495`);
post-event shots `shot key_<k>`, `click_<at>`, `type_<at>`, `look_<at>`,
`hold_<k>`. Guards: copied `~/tat2-ref-build` only, own prefix
`/tmp/opencode/tat2-lanef-prefix`, Xvfb `:98` 1280×720 (`:169`), owner-playing
hard stop exit 5, other-lane wait-poll exit 4, `SECONDS≤300` hard cap
(`:48-51`). Console/teleport are proven inert — entry is xdotool only.

Proven F9 ladder (verbatim, `docs/loop/cycle_3/hunt/laneF_fname_mission.md:199-204`):

```
LABEL=F9 MAP_LABEL=lobby-ready GAME_ARGS="-nosound -log" SECONDS=300 \
SNAP_TIMES="205,255" SHOT_TIMES="130,150,165,180,195,210,230,255,272" \
CLICK_EVENTS="55::920,465" \
LOOK_EVENTS="80::150,10|100::150,10|117::120,15|126::60,120|138::20,80" \
HOLD_EVENTS="88::w:3|108::w:3" \
KEY_EVENTS="132:f,138:space,175:f,205:space,235:f,250:Return" \
bash tools/re/offline_dump/laneF/drive_mission_f.sh
```

Stop→screen evidence (`laneF_fname_mission.md:161-168`): `s30` menu idle
(F1), `s75` Den attic (F1), `s115` CityMap tabletop (F4), `s130`
ELWAY `[F] ENTER MATCH` prompt (F6), `s145` confirm modal (F6), `s160`
Guildhall MissionLobby 55m (F7), `s165` Elway MissionLobby 75m (F9),
`s195` briefing letter (F9), `s205` mission spawn/climb (F9). **Not proven
as stops in any run: loading/travel interstitial, wardrobe, ledger,
settings, pause (ESC)** — blind Den locomotion wedges into walls (F2/F3),
so reaching the wardrobe/ledger armoires needs new guided look/hold
sequences. UE capture is 720p-only (hardcoded `:169,:268`); a 1080p ladder
variant does not exist (gap G9).

## 3. Pilot-10 table

Conventions: P5 run dir default `/tmp/opencode/p5-ui-captures/<run_id>`
(override `P5_OUT` to a repo-adjacent ignored dir per plan §6); P5 output
names `<shot>_p5_<w>x<h>.png`. Scorer single-pair form (works today for any
pair, no `SHOT_MAP` needed):
`python3 build/qa/parity_score.py --capture <png> --reference <jpg> --json <out>.json`
Batch form (`--batch <e2e_parity dir>`) scores only the 6 mapped shots.
**NOREF=FAIL today:** the plan §8 rule (unmapped = FAIL) is unenforced —
`parity_score.py --batch` exits 0 with unmapped shots (`:227`). Pilot
handling per row below therefore means: *ref JPG exists → score vs it;
ref missing → row verdict NOREF = FAIL, ticket opened, capture UE first;
wrapper must check `unmapped=0` (gap G2).*

| # | Screen (plan row) | Godot capture (exact) | UE reference source | Scorer invocation | NOREF handling | Wall (est.) |
|---|---|---|---|---|---|---|
| 1 | **Main menu** (V01) | `DISPLAY=:99 XDG_DATA_HOME=/tmp/opencode/p5-ui-data P5_SIZE=both P5_ONLY=startscreen P5_TAG=pilot1 tools/godot --path game --rendering-driver vulkan --script build/qa/capture_p5_ui.gd` → `startscreen_pilot1_1920x1080.png` + `_1280x720` | JPG exists: `docs/reference/clip_20261203_steam_full/clean/KF001_00m01s_main_menu_neon.jpg` (alt KF002). Lane F stop: menu idle `shot_s30.png` (F1-proven; needs short menu-only run or rebased F9) | Single-pair vs KF001 at both sizes; e2e equivalent `parity_startscreen.png` also batch-mapped. Baseline today 0.641 (corr 0.283) | Ref exists → scored; no NOREF risk | P5 filtered ~1 min; UE menu run ≤300 s cap |
| 2 | **Loading** (V02) | `bash build/qa/capture_e2e_parity.sh` (full suite; S07 → `parity_loading_screen.png`, 720p). Legacy alt: `capture_loading.gd` (720p, no sidecar — diagnostic only) | JPG exists: `.../clean/KF003_00m04s_loading1.jpg` (alt KF032 loading2). Lane F: **no proven loading stop** (travel window between READY `f`@175 and briefing s195; F9 `shot_s180.png` exists on disk but content unverified) | Single-pair vs KF003 (batch-mapped via e2e name). Baseline 0.504, luma 21.1/41.8 | JPG ref → scored vs JPG. If pilot demands a fresh UE frame: NOREF-stop = FAIL until a travel stop is proven (gap G9) | E2E full suite, minutes (unmeasured); UE travel stop unproven |
| 3 | **Den hub** (V03) | P5 wide: `P5_ONLY=den_hud` (both sizes, 54.54°) → `den_hud_pilot1_*.png`. Map-table look-at pose: today only e2e S03 (FOV 58° — diagnostic, plan §3.2 forbids scoring) or denfix KF10 (FOV 58°) → **needs FOV-54.54 recapture pose** (gap G5) | JPGs: hub wide `KF004_00m05s_den_entry_moonshaft.jpg`; map table `KF007_00m25s_map_table_guildhall.jpg` (+KF008–KF010 states). Lane F: `s75` Den attic (F1), `s115` tabletop (F4) | Wide: single-pair den_hud→KF004. Table: single-pair→KF007 (baseline 0.611 is FOV-58 e2e S03 — recalibrate at 54.54°) | Refs exist → scored; pose/FOV mismatch is a calibration ticket, not NOREF | P5 filtered ~1–2 min; UE F1-style run ≤300 s |
| 4 | **Prep ×2 — Elway** (V05a) | `bash build/qa/capture_e2e_parity.sh` → S06a `parity_mission_prep_manor.png` (720p). P5 `prep` is guildhall-only — **no P5 manor variant** (gap G6) | JPG: `KF030_03m25s_mission_prep_vault_heist.jpg` primary / `KF031_03m30s_mission_prep_countdown.jpg` secondary (pairing to confirm by eye, plan §8). Lane F: F9 `shot_s165.png` Elway lobby 75m | Single-pair vs KF030 (countdown digits unmasked — report hist/corr, mask gap G2). **No baseline today** | JPGs exist → scored; countdown-timer digits will depress corr until masks land | E2E suite minutes; UE F9 run 300 s |
| 5 | **Prep ×2 — Guildhall** (V05b) | `P5_ONLY=prep` both sizes (`open_prep guildhall`) → `prep_pilot1_*.png`; e2e alt S06b `parity_mission_prep_guildhall.png` | JPG: KF030/KF031 as row 4. Lane F: F7 `shot_s160.png` Guildhall lobby 55m “Contract Inactive” (separate ladder/run from Elway) | Single-pair vs KF030/KF031 (confirm pairing at calibration). **No baseline today** | As row 4 | P5 filtered ~1 min; UE F7-style run 300 s (second run — one match per run) |
| 6 | **Briefing** (V06) | `P5_ONLY=briefing` both sizes (guildhall free-play letter) → `briefing_pilot1_*.png`; e2e alt S08 `parity_start_letter.png` | JPG: `KF033_03m40s_briefing_warburg_effigy.jpg`. Lane F: F9 `shot_s195.png` (`[SPACE] CONTINUE`) | Single-pair vs KF033 **plus** `ui_pixel_stats --strict` (briefing overflow = hard fail) on the P5 dir | Ref exists → scored; typewriter-animation phase is a mask/wait item (P5 waits for letter-open + 24 frames) | P5 filtered ~1–2 min (letter-open poll ≤300 frames); UE in F9 run |
| 7 | **Wardrobe** (V07) | P5: `P5_ONLY=wardrobe` both sizes → `wardrobe_pilot1_*.png` (turntable auto-frame fov=36 — framing caveat). Preferred pin: W7V `W7V_SIZE=1080 W7V_ONLY=wardrobe_kf03,wardrobe_kf04 tools/godot … --script build/qa/capture_w7v_ui.gd` (£26,275/L4 pinned in code). E2E alt S04 | JPG: `KF018_02m00s_den_armoire_loadout.jpg` (sub-states KF019–KF024 = wave 2). Lane F: **no proven wardrobe stop** (Den armoire interact unproven) | Single-pair vs KF018. **No baseline today** | JPG ref → scored vs JPG; fresh UE frame = NOREF-stop FAIL until guided Den walk to armoire is proven (gap G9) | P5/W7V filtered ~1–2 min |
| 8 | **Ledger** (V08) — journal + market (2 capture rows) | Journal: `P5_ONLY=ledger` (or W7V `ledger_kf07`); Market: `P5_ONLY=ledger_market` (or W7V `ledger_kf08`, selects `zipwire` item). Save pin: W7V in-code £26,275/L4, or P5 with `P5_SEED=1` (profile pin only, §2.1). E2E alts S05a/S05b | JPGs: journal `KF012_01m10s_ledger_journal.jpg`; market `KF013_01m15s_ledger_black_market_insult.jpg` (alt KF014 master list; KF015 buy modal = wave 2). Lane F: **no proven ledger stop** | Single-pair each vs KF012/KF013. **No baseline today** | JPG refs → scored; UE fresh = NOREF-stop FAIL as row 7 | P5/W7V filtered ~1 min per tab |
| 9 | **Settings** (V09) — General/Video/Audio (+Controls) | **GAP — no pilot-grade harness.** Today only: `bash build/qa/capture_vf.sh` → `vf_settings.png` 720p, default tab, no sidecar (diagnostic). Pilot-ready = new P5 shots `settings_general/video/audio` driving `settings_ui.open_settings()` + `switch_tab(idx)` (`game/src/ui/settings_ui.gd:205,229`) with sidecars | JPGs exist for 3 tabs: `KF025_02m55s_settings_general.jpg`, `KF026_03m00s_settings_video.jpg`, `KF027_03m10s_settings_audio.jpg`. **Controls tab: no KF in any clip → NOREF.** Lane F: Den-pause→Settings stop unproven | Single-pair each vs KF025/26/27 (once harness exists). **No baseline today** | General/Video/Audio: scored vs JPG. **Controls: NOREF = FAIL** — ticket “capture UE first” (plan §9 #6); never SKIP-pass | Harness build needed first; then P5-filtered ~1 min. UE stop unproven |
| 10 | **Pause** (V10) | `P5_ONLY=pause,pause_backdrop` both sizes → `pause_pilot1_*` + `pause_backdrop_pilot1_*` (foyer pose, `toggle_pause`). **Caveat:** P5 pause backdrop is the foyer, refs are Den-pause frames — Den-backdrop pause pose missing (gap G7) | JPGs: `KF028_03m18s_den_pause_menu.jpg`, alt `KF107_37m34s_pause_menu_148559.jpg`. Lane F: ESC stop unproven | `ui_pixel_stats --strict` (dim ≤0.90, blur ≤0.60 vs own backdrop pair) **plus** single-pair vs KF028 — modal covers centre frame, so composite is report-only until `--mask-out` lands (gap G2). **No ref baseline today** (ROI stats only) | JPG refs exist → scored (with mask caveat recorded, not waived); pose mismatch (foyer vs Den) = calibration ticket | P5 filtered ~1–2 min |
| 11* | *Safe-room spawn HUD* (V11 — pilot #10 in plan §9; brief list swaps it out, kept here as bonus)* | `P5_ONLY=safe_room` both sizes (lantern lit, frozen rig) or e2e S10d `parity_safe_room.png` (HUD hidden) | JPG: `KF034_03m50s_saferoom_exit_alley.jpg` | Single-pair vs KF034 (batch-mapped via e2e name). Baseline 0.607 | Ref exists → scored | P5 filtered ~1 min; UE F9 `s205` |

\* Row 11 is not in the brief's pilot-10 enumeration (which counts prep×2
and settings/pause separately and omits safe-room); plan §9 pilot #10 is
V11 safe-room with wardrobe+ledger as one slot. Either way it is one extra
filtered P5 shot — include it, it is already mapped and scored.

**Pilot scoring set today:** rows 1, 2, 3(table, wrong-FOV), 11 have
numbers; rows 4–8, 10 need first single-pair scores; row 9 needs a harness
before any score exists. UE-side fresh frames: proven stops cover rows
1/3/4/5/6 (+11); rows 2/7/8/9/10 have JPG refs but no proven Lane F stop.

## 4. Tooling gaps (must be built before captures run)

- **G1 — `SHOT_MAP` covers 6/24 shots, P5 names unmapped.** `parity_score.py:165-176`
  keys only e2e `parity_*.png` names; P5 outputs (`startscreen_pilot1_1920x1080.png`)
  score only via single-pair `--capture/--reference`. Extend the map (or a
  pilot manifest) to the 11 rows × sizes before batch scoring is usable.
- **G2 — No masks, no NOREF enforcement.** `--mask-out` does not exist;
  `--batch` exits 0 with `unmapped>0` (`parity_score.py:227`). Pilot needs:
  per-row mask rects (prep countdown digits, pause modal, loading spinner,
  cursor) + a wrapper that FAILs on unmapped/missing/no-ref. Until then
  NOREF=FAIL is a manual checklist item, not a gate.
- **G3 — Settings harness missing.** No P5/e2e settings shot; `capture_vf.gd`
  is 720p/default-tab/no-sidecar. Build `settings_general/video/audio`
  P5 shots (`open_settings`/`switch_tab`, `settings_ui.gd:205,229`); Controls
  tab is NOREF (no KF025–27 coverage) → UE capture ticket.
- **G4 — Summary home missing.** `docs/reports/visual-parity-summary.md`
  (plan §6 tracked artifact) does not exist; `.gitignore` thumb exception
  undecided. Create the summary format with pilot run 1.
- **G5 — Den map-table pose at wrong FOV.** The scored pose (e2e S03,
  FOV 58°) and denfix KF10 (58°) violate the 54.54° rule (plan §3.2);
  P5 `den_hud` is the entry-wide pose, not the look-at table pose. Add a
  54.54° map-table shot (reuse e2e S03 position `2.75,42.18,269.45` →
  table pos, FOV corrected) before row 3 can claim a clean baseline.
- **G6 — Prep parity split.** P5 prep = guildhall only; manor prep exists
  only as e2e S06a (720p, lobby-FOV-20 assert). Add P5 manor variant or
  accept e2e 720p for row 4's first calibration.
- **G7 — Pause pose mismatch.** P5 pause backdrop = foyer; refs KF028/KF107
  are Den pause. Add a Den-backdrop pause shot (or accept foyer-vs-Den as
  a recorded calibration defect — do not silently pair them).
- **G8 — Loading harness thin.** E2E S07 works and is mapped, but there is
  no P5 loading shot and `capture_loading.gd` has no sidecar; spinner-ring
  mask (plan §9 #7) unbuilt. E2E S07 suffices for pilot run 1.
- **G9 — UE stops unproven for 5 screens + 1080p.** Loading/wardrobe/
  ledger/settings/pause have JPG refs but no proven Lane F stop (Den
  locomotion wedges, F2/F3; ESC-pause and armoire interact keys unproven).
  Ladder is hardcoded 1280×720 (`:169,268`) — 1080p primary rows need a
  second ladder variant. One F9-style run (300 s cap) covers menu-stop
  rebasing risk too: s30/s75/s115/s145 stops were proven in F1/F4/F6 runs,
  not inside the F9 timing; a combined menu→mission run is **not yet
  proven** and pilot run 1 must budget a proof run.
- **G10 — `capture_e2e_parity.sh --help` launches a capture** (§0 incident).
  Add a usage guard (unknown arg → exit 2) before any pilot GPU window;
  same audit for `capture_vf.sh` (also guard-free, verified by read).
- **G11 — Seed/pin honesty.** P5 `P5_SEED` header claims “map seed” but
  code only pins the save profile; map seed stays authored-default.
  W7V pins profile in code. Decide per row (p0b-family pin
  `1025051536` via `--seed`) and record the actual pin in each sidecar;
  HUD timer/cursor masking asserted nowhere (`MOUSE_MODE_HIDDEN` unchecked).
- **G12 — Cellmap generalisation unbuilt.** `p0b_roi_stats.py` cellmap is
  bound to KF27/KF16 poses (`POSE_REFS` `:143-152`); pilot rows get
  composite + UI-ROI only until the 16×9 cellmap is generalised (plan §4.1).
  Side-by-side composites exist: `docs/reference/clip_1795033698901/tools/make_side_by_side.sh`.

## 5. Recommended pilot run order (when authorised)

1. Fix G10 guard; extend `SHOT_MAP`/manifest (G1) + NOREF wrapper (G2).
2. Godot window (serialised, flock): P5 filtered run
   (`P5_ONLY=startscreen,den_hud,prep,briefing,wardrobe,ledger,ledger_market,safe_room,pause,pause_backdrop`,
   both sizes) + W7V ledger/wardrobe pins + one e2e-parity suite run
   (rows 2/4/5-720p alts). Estimate ~15–25 min GPU (plan §7 basis).
3. Score single-pair vs the JPGs in §3 + `ui_pixel_stats --strict`;
   publish pilot baseline table (no floors yet — PLAN Phase A §2).
4. UE window: F9-verbatim run (300 s) for s165/s195/s205 archival +
   F1-style short menu/Den run; Guildhall lobby needs the F7 ladder
   (second 300 s run). Wardrobe/ledger/settings/pause/loading UE stops
   stay NOREF-stop tickets until G9 proof runs land.
