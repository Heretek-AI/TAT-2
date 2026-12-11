# Cycle 4 Correctness — Visual Parity Plan (Lane V)

**Scope.** Read-only plan. No Godot, capture, or gate was run for this file;
every fact below is from live source/manifest reads on current `HEAD` plus the
Cycle-3 driver docs. This is the harness design for Phase D / Cycle 4: how to
turn the owner's "insane amounts of visual/UI bugs" into scored, reproducible
parity defects instead of prose. It does **not** claim any screen currently
matches the shipped game.

## 0. Why this exists (the gap in one paragraph)

Cycle audits prove *self-consistency* (122 gates PASS, headless probes green).
They do not prove *UE visual parity*. Of 359 tracked reference JPGs under
`docs/reference/`, exactly **1** is wired into an automated gate — KF27, and
only as a *reference-only* calibration (`met=9/9` on the reference itself, no
port image involved). The port-vs-reference scorer (`build/qa/parity_score.py`)
exists but is manual-only, threshold-free, and maps only 6 of 24 e2e-parity
shots. There is **no SSIM/PSNR/perceptual code anywhere** (repo-wide grep: 0
hits in `build/qa`, `tools/`, `Makefile`, `game/`). Most screens have a
reference frame and a capture script but no scored comparison — that is the
structural hole this plan closes.

## 1. Inventory — what has a reference, what is scored, what is missing

Counts below are *screen/state groups*, not individual frames. A group counts
once even if it has several states (e.g. "HUD combat/alert" has 6 alert
states but needs per-state rows in §3).

### 1.1 Reference corpus (tracked, `docs/reference/`)

| Clip | clean/ frames | Annotated dupes | Role |
|---|---|---|---|
| `clip_20261203_steam_full/` (Steam, build 1.5.148559, 37m35s) | 110 JPG `KF001–KF110` | 110 | **Primary** full-mission ground truth |
| `clip_1795033698901/` (Steam, 03:45, 3840×2160) | 30 JPG `KF01–KF30` | 30 | Baseline; KF27 gate fixture lives here |
| `clip_20261203_steam/` (Steam short, 02:19) | 19 JPG `KF01–KF19` | — | Secondary |
| `clip_20261203_port/` (Godot port run) | 29 JPG `PCKF01–PCKF29` + 31 `scan/` | — | Port-side self-reference (regression, **not** parity) |

KF numbering collides across clips (KF27 = foyer beam in `clip_1795…`, =
settings-audio in `steam_full`). Every harness row must carry the full clip
path, never a bare `KFnn`.

### 1.2 Screens/states WITH a reference frame (steam_full unless noted)

29 groups have ≥1 usable frame. "Scored?" = a port capture is automatically
compared to it today.

| # | Screen/state | Ref frame(s) | Port capture exists? | Scored vs ref today? |
|---|---|---|---|---|
| 1 | Main menu / startscreen | KF001, KF002 | `capture_e2e_parity` S01, P5, VF | **Yes** — `parity_score` SHOT_MAP → KF001 (0.641, 2026-12-08) |
| 2 | Loading (full-art) | KF003, KF032 | e2e S07, `capture_loading` | **Yes** → KF003 (0.504; luma 21.1 vs 41.8) |
| 3 | Den entry / moonshaft | KF004 | `denfix_capture`, P5 `den_hud` | No |
| 4 | Den gramophone | KF005, KF009 | `denfix_capture` | No |
| 5 | Wanted poster wall | KF006 | W7V `den_poster` | No |
| 6 | Map table (node select) | KF007–KF010 | e2e S03, P5 `contract_table` | **Yes** → KF007 (0.611) |
| 7 | Map confirm modal | KF029 | P5 (via contract_table flow) | No |
| 8 | Den ledger prompt / desk | KF011 | P5 `den_hud` backdrop | No |
| 9 | Ledger — Journal tab | KF012 | P5, e2e S05a, W7V | No |
| 10 | Ledger — Black Market tab | KF013–KF015 | P5, e2e S05b, W7V | No |
| 11 | Telescope ponder (13° scope) | KF005/KF017 (`1795`) | **No named shot** | No |
| 12 | Wardrobe / loadout | KF018–KF024 | P5, e2e S04, W7V, VF | No |
| 13 | Vistara diamond (equip state) | KF022, KF057 | e2e S13 (`parity_1p_vistara_*`) | No |
| 14 | Settings — General/Video/Audio | KF025/KF026/KF027 | VF ad-hoc (`vf_settings.png`) only; **not** P5/e2e | No |
| 15 | Settings — Controls | — (see below) | VF only | No |
| 16 | Den pause menu | KF028, KF107 | P5 `pause` (+backdrop) | ROI stats only, no ref score |
| 17 | Mission prep / lobby | KF030, KF031, KF011 (`1795`) | P5, e2e S06a/b, W7V, VF | No |
| 18 | Mission briefing letter | KF033, KF013 (`1795`) | P5, e2e S08, W7V | No |
| 19 | Safe-room spawn + HUD | KF034, KF035 | P5 `safe_room`, e2e S09/S10d | **Yes** (S10d → KF034, 0.607) |
| 20 | Guildhall street / gate / neon | KF036, KF044–046, KF048 | e2e S10/S10c, `capture_void`, `capture_w1_trim_neon` | **Yes** (S10c → KF046, 0.574) |
| 21 | Foyer (purple lights) | KF074, KF087, KF093 | e2e S10b | **Yes** → KF074 (0.534; +22% luma) |
| 22 | HUD base (gem/compass/prompts) | KF014–KF017, KF024–28 | P5 `safe_room/crank/doors/key` | No (UI ROI only) |
| 23 | Crank prompt + ring | KF017, KF049 (`1795` zipwire aim) | P5 `crank`, e2e zipwire | No |
| 24 | Doors `[F] OPEN` / `[F][HOLD] LOCK` | KF024 | P5 `doors` | No |
| 25 | Key row (Guildhall Key) | KF027 (`1795` beam — *not* key; steam_full KF094 vault key) | P5 `key` | No |
| 26 | Smoke bomb equip/plume | KF019, KF020, KF041, KF042 | e2e S11 | No |
| 27 | Guard takedown / pickpocket prompts | KF025, KF026, KF043, KF047 | e2e (guard shots) | No |
| 28 | Turret beam / red alert | KF050, KF051, KF061 | e2e + `probe_guard_capture` | No |
| 29 | Guard alert confrontation | KF052 | e2e S14 `parity_guard_lantern_alert` | No |
| 30 | Downed / respawn timer + HOLD RESPAWN | KF053–056, KF067–070, KF073, KF084, KF099 | **No named capture** | No |
| 31 | Clue reader (note) | KF077, KF085 | **No capture** | No |
| 32 | Tactical map + clues overlay | KF037–039, KF092 | e2e S15c `parity_map_overlay` | No |
| 33 | Ping radial wheel | KF040 | e2e S15d `parity_ping_radial` | No |
| 34 | Lockpick keyhole (2 tumblers) | KF108, KF109 | e2e S15b `parity_lockpick_ui` | No |
| 35 | Stash deposit toast | KF083 | **No capture** | No |
| 36 | Requires-vault-key door state | KF082, KF095, KF096 | e2e door shots (partial) | No |
| 37 | Carry/drop `[LT] DROP` bottle | KF091 | (carry path exists; no parity shot) | No |
| 38 | Goo-pipe splat | KF110 | (device is data-only marker) | No |
| 39 | 2ND FLOOR EXIT portal | KF098, KF102 | (no dedicated shot) | No |
| 40 | Spectate transition | KF103 | **No capture** | No |
| 41 | Post-match haul (page 1) | KF104 | **No capture** | No |
| 42 | Post-match XP breakdown (page 2) | KF105 | **No capture** | No |
| 43 | Den return (post-match) | KF106 | (covered by Den shots) | No |
| 44 | Wardrobe sub-states (zipwire/smoke/insult-fairy/eyepatch/calling-card) | KF019–024 | W7V partial | No |

**Scored today: 6 rows** (startscreen, loading, map-table, foyer, street,
safe-room) — all manual, all below any plausible pass floor (0.504–0.641,
2026-12-08). The other ~38 groups have frames but no automatic comparison.

### 1.3 Screens/states with NO reference frame at all

| # | Screen/state | Port file | Notes |
|---|---|---|---|
| 1 | Tutorial browser (FTUE index) + FTUE in-mission | `game/src/ui/tutorial_ui.gd`, FTUE map set | No KF in any clip. Shipped scope is data-only (`ST_Tutorial*`); harness must capture UE-side via Lane F ladder (FTUE node) or record "no reference — capture UE once" as the first task. |
| 2 | Credits modal | `main_menu.gd` `_on_credits_pressed` | No KF, no capture. |
| 3 | Quit-confirm arm (relabelled row) | `main_menu.gd` `_on_quit_pressed` | No KF, no capture. Low traffic; still user-visible. |
| 4 | Settings — Controls tab rebind rows | `game/src/ui/settings_ui.gd` | KF025–27 cover General/Video/Audio only. Controls tab has no frame. |
| 5 | Pause — in-mission variant | `hud.gd` `_build_pause_menu` | KF028/KF107 are Den/pause-menu frames; in-mission blur/dim over live world is measured by P5 but never scored vs a ref. |
| 6 | HUD combat states (per-state) | `hud.gd` pips/arcs/vignettes | KF052/KF021/KF022 are single moments; suspicious/search/knocked-out pips have no dedicated frames. |
| 7 | Locked/insufficient-funds/buy modals (ledger) | `ledger_ui.gd` | KF015 covers one buy modal; locked/insufficient variants unframed. |
| 8 | Mobile touch controls | `game/src/ui/mobile_touch_ui.gd` | Desktop-only reference corpus; no KF, no capture. Out of pilot scope, in inventory. |
| 9 | Progression panel (standalone) | `game/src/ui/progression_ui.gd` | EXPANSION surface instantiated by ledger; no capture, no dedicated KF (KF07 header only). |
| 10 | NPC clue dialogue panel | `game/src/quests/npc_clue_dialogue.gd` | No capture, no KF. |
| 11 | Review Mode (dev-only) | `game/scenes/review_mode.tscn` | Excluded from parity (not shipped flow); listed for completeness. |

**Totals:** ~44 groups inventoried. **29–31 with a reference frame, 6 scored,
1 gate-wired (reference-only), 10–11 with no reference at all.** The binding
constraint is not frames — it is *scoring*. Only KF27's criteria gate CI, and
they gate the reference against itself.

## 2. Existing tooling (what the harness must reuse, not reinvent)

### 2.1 Captures that already exist (Godot side)

| Harness | Res / FOV | Shots | Masks/determinism | Gate-wired? |
|---|---|---|---|---|
| `build/qa/p0b_capture.sh/.gd` + `p0b_roi_stats.py` | 1920×1080, 54.54° KEEP_HEIGHT | 9 fixed poses (gate/foyer/lounge/beam…) | settle 60 + capture 5, median frame; seed pinned `1025051536`; **no HUD masking** | Dry-run/self-test/manifest + KF27 ref-only in serial **and** parallel + ratchet |
| `build/qa/capture_e2e_parity.sh/.gd` | 1280×720, mixed FOV (68/58/player rig) | 24 shots S01–S16 | S10b/c/d hide HUD; non-black guard only; `--strict` off by default | No (manual; counted `PARITY_CHECK` lines) |
| `build/qa/capture_p5_ui.gd` + `ui_pixel_stats.py` | 1280×720 **and** 1920×1080, 54.54° | 12 screens + `pause_backdrop` | HUD frozen (`set_process(false)`); sidecar HUD-state lines; strict: prompt contrast ≥4.5, pause dim ≤0.90, blur ≤0.60 | Only the headless filter test; pixels never gate |
| `build/qa/capture_w7v_ui.gd` | 1920×1080 (or 720) | prep/wardrobe×3/ledger×2/briefing/poster | HUD hidden for poster; ROI in sidecar | No |
| `build/qa/denfix_capture.gd` | 1280×720, FOV 74/62/62/58 | 4 Den views (KF02/06/09/10) | HUD hidden | No |
| `build/qa/w9_capture`, `w9_grade_probe`, `w9_room_grade_sweep` | 1920×1080, 54.54° | grade/ablation matrices | Room sweep has the only in-engine pixel RMSE (480px gray; bleed RMSE ≤1.0%, AE ≤0.1%) | No (diagnostic) |
| ~15 legacy `capture_*.gd` (`vf`, `ui`, `loading`, `freeplay`, `zipwire_hang`, …) | mostly 1280×720 | one-offs | ad-hoc | No |

No script named `run_*capture*` exists; wrappers are per-harness `.sh` files.

### 2.2 Diff tooling that already exists

| Tool | Metric | Threshold today | Masks |
|---|---|---|---|
| `build/qa/parity_score.py` | 320×180 luma: hist-intersection + Pearson corr + MAD + brightness → composite 0..1 | **None** (always exit 0; self-test same>0.99) | None — whole frame |
| `build/qa/p0b_roi_stats.py` | KF27 9 criteria + 16×9 cream/brightness cellmap vs ref JPG | 9/9 required (reference-only gate); cream cell: port≥5% & ref<1% = unexplained; \|Δmean\|≥12 = brighter/darker | `--allow-cells` manual exceptions only |
| `build/qa/ui_pixel_stats.py` | per-ROI ink/contrast/clip; gem angle; compass; pause dim/blur pair | `--strict`: contrast≥4.5, dim≤0.90, blur≤0.60; briefing overflow = fail | Modal rect excluded from pause world-diff |
| `build/qa/w9_frame_stats.py` / `pixel_stats*.py/.sh` | mean/p50/p95/%dark; ImageMagick `compare -metric RMSE` (port-vs-port) | None (report tables) | Crops (game viewport box) |
| `build/qa/w9_room_grade_sweep.gd` | in-engine 480px RMSE/AE | C1–C8 pre-registered (bleed RMSE≤1.0%, AE≤0.1%) | n/a (same-scene A/B) |

**Absent everywhere:** SSIM, PSNR, perceptual hash, per-pixel diff %, and any
dynamic-element mask for timers/cursors/RNG particles. The landscape scripts
document why: whole-frame RMSE is dominated by HUD timer text (`119:36` vs
`119:43`); the workaround was a ground-band crop. Cursor is unhandled (Xvfb
has no visible cursor; nothing masks it). Particle/RNG states are unseeded
except the p0b family (map seed pinned; particles settle-only).

### 2.3 UE-side capture (the missing half)

`tools/re/offline_dump/laneF/drive_mission_f.sh` (extends Lane E
`drive_mission.sh`) already proves **unattended** entry on the copied install
(`~/tat2-ref-build`, own prefix `/tmp/opencode/tat2-lanef-prefix`, Xvfb :98,
1280×720, ffmpeg x11grab):

- PLAY click (920,465) → Den → CityMap `[F] ENTER MATCH` → `[SPACE] PREPARE
  FOR MISSION` → MissionLobby `[F] READY` → briefing `[SPACE] CONTINUE` →
  Elway Manor mission (GU 72,290 → 128,103, 550 ticking StateTree rows).
- Input surface: `xdotool mousemove_relative --sync -- dx dy` (mouse-look),
  `keydown w` (locomotion), `f` interact, `space` confirm. Console is dead in
  Shipping (`grave`/`open`/`-ExecCmds` all inert — never rely on it).
- Hard guards: refuses while another lane's prefix tree lives (exit 4),
  owner-playing hard stop (exit 5), ≤300 s cap, `leftover_game_procs: 0`
  proof, owner exe/appmanifest untouched.

`build/qa/p0b_live_capture.sh` is the *preparation* helper for a **played**
1440p reference route — it never launches anything; the owner runs the printed
`capture-cmd`. That remains the correct ethics boundary for the Steam install:
the unattended driver runs only against the copied `~/tat2-ref-build`.

## 3. The harness — deterministic capture list

### 3.1 Principles

1. **One row = one screen × state × resolution.** FOV is fixed per row family
   (54.54° KEEP_HEIGHT for world/UI at 1080p; 1280×720 rows must declare their
   FOV explicitly — the e2e-parity mixed FOVs (68/58) are a known defect to
   normalise, not a precedent).
2. **Poses are authored, not guessed.** Reuse the three existing pose sources:
   anchored camera constants (`capture_p5_ui.gd` SAFE_ROOM/FOYER/DEN eyes,
   `p0b_capture.gd` POSES, `denfix_capture.gd` FOVs) and only add a pose when a
   row has none (parlor is the standing example — no anchor, stays unmeasured).
3. **States are staged deterministically.** Freeze HUD where the row is a UI
   surface (P5 pattern: `hud.set_process(false)`, frozen player rig); pin seed
   (`1025051536` for p0b-family rows, `0`=authored otherwise); pin save/profile
   snapshot in the sidecar (W7V's £26,275/L4 pattern). A staged frame must say
   `staged=` in its sidecar so it can never be read as a played claim.
4. **UE-side rows use the Lane F ladder verbatim.** Menu/Den/prep/briefing/
   mission shots come from `drive_mission_f.sh` with `SHOT_TIMES` stops; the
   Guildhall node (far node) and Elway node (near node) are distinct rows.
   No console, no teleport, no positional map arg — all three are proven inert.
5. **Every row names its reference by full clip path** (§1.1 numbering trap).

### 3.2 Capture matrix (pilot = §6; full list = pilot + §3.3)

| Row id | Screen × state | Res | FOV | Godot capture | UE capture (Lane F) | Ref (full path) |
|---|---|---|---|---|---|---|
| V01 | Main menu (idle, no focus) | 1920×1080 + 1280×720 | n/a (2D over backdrop) | P5 `startscreen` | menu stop `shot_s30` | `steam_full/clean/KF001_…jpg` |
| V02 | Loading (full-art + spinner) | both | n/a | e2e S07, `capture_loading` | travel stop | `steam_full/clean/KF003_…jpg` |
| V03 | Den hub wide + look-at card (map table) | both | 54.54° | P5 `den_hud`, e2e S03 | Den stop after PLAY click | `steam_full/clean/KF007_…jpg` |
| V04 | Contract table + confirm modal | 1920×1080 | n/a | P5 `contract_table` | CityMap `[F] ENTER MATCH` → modal | `steam_full/clean/KF010_…jpg`, `KF029_…jpg` |
| V05 | Mission prep (both lobbies) | both | authored lobby cam | P5 `prep`, e2e S06a/b | MissionLobby stop | `steam_full/clean/KF030_…jpg`, KF031 |
| V06 | Briefing letter | 1920×1080 | n/a | P5 `briefing`, e2e S08 | briefing stop `[SPACE] CONTINUE` | `steam_full/clean/KF033_…jpg` |
| V07 | Wardrobe (loadout + turntable) | both | n/a | P5 `wardrobe`, e2e S04 | Den wardrobe interact | `steam_full/clean/KF018_…jpg` (+KF019–24 sub-states) |
| V08 | Ledger Journal + Black Market | both | n/a | P5 `ledger(_market)`, e2e S05a/b | Den ledger interact | `steam_full/clean/KF012_…jpg`, KF013 |
| V09 | Settings General/Video/Audio | 1920×1080 | n/a | **new** P5-style shots (3 rows) | Den pause → Settings | `steam_full/clean/KF025/26/27_…jpg` |
| V10 | Pause (Den + in-mission) | 1920×1080 | 54.54° backdrop | P5 `pause`+`pause_backdrop` | ESC stop | `steam_full/clean/KF028_…jpg`, KF107 |
| V11 | Safe-room spawn HUD (lantern pose) | both | 54.54° | P5 `safe_room`, e2e S10d | mission spawn stop | `steam_full/clean/KF034_…jpg` |
| V12 | Foyer (clean, HUD-free) | 1920×1080 | 54.54° | e2e S10b | mission walk to foyer anchor | `steam_full/clean/KF074_…jpg` |
| V13 | Street/gate (clean, HUD-free) | 1920×1080 | 54.54° | e2e S10c | mission street stop | `steam_full/clean/KF046_…jpg` |
| V14 | Door prompts (open + lock hold) | 1920×1080 | 54.54° | P5 `doors` | mission door interact | `steam_full/clean/KF024_…jpg` |
| V15 | Crank prompt | 1920×1080 | 54.54° | P5 `crank` | zipwire crank stop | `steam_full` KF017/KF049 refs |
| V16 | Key row + lockpick dial | 1920×1080 | 54.54° | P5 `key`, e2e S15b | chest pick-lock stop | `steam_full/clean/KF108_…jpg`, KF109 |
| V17 | Map overlay (floor 1 + clues) | 1920×1080 | n/a | e2e S15c | TAB stop in mission | `steam_full/clean/KF037_…jpg`, KF039 |
| V18 | Ping radial | 1920×1080 | n/a | e2e S15d | MMB-hold stop | `steam_full/clean/KF040_…jpg` |
| V19 | Downed / respawn (timer + HOLD) | 1920×1080 | 54.54° | **new** staged shot | mission KO stop (scripted guard) | `steam_full/clean/KF053–56_…jpg` |
| V20 | Spectate + LOADING interstitial | 1920×1080 | n/a | **new** staged shot | escape-gate stop | `steam_full/clean/KF103_…jpg` |
| V21 | Post-match haul p1 + XP p2 | both | n/a | **new** staged shots (2 rows) | post-escape stops | `steam_full/clean/KF104_…jpg`, KF105 |
| V22 | Clue reader | 1920×1080 | n/a | **new** staged shot | clue interact stop | `steam_full/clean/KF077_…jpg` |
| V23 | Stash confirm + toast | 1920×1080 | n/a | **new** staged shot | stash interact stop | `steam_full/clean/KF083_…jpg` |
| V24 | Tutorial browser | 1920×1080 | n/a | **new** staged shot | FTUE node ladder (unproven) | **none — capture UE first** |
| V25 | Credits modal + quit-arm | 1920×1080 | n/a | **new** staged shots | menu stops | **none — capture UE first** |
| V26 | HUD combat/alert (6 states) | 1920×1080 | 54.54° | e2e S14 + **new** per-state rows | scripted guard encounters | KF052 (+ per-state UE captures) |
| V27 | Mobile touch | 1280×720 (device) | n/a | `mobile_touch_ui` on mobile profile | n/a (no desktop ref) | **none** |

FOV normalisation rule: any existing shot with FOV ≠ 54.54° at 1080p (e2e
S02 68°, S03 58°, `denfix` 74/62) is **re-captured at 54.54°** for the parity
row; the old shot stays as a diagnostic but cannot score. The reference frames
were captured on the shipped 85°H/54.54°V lens (§AGENTS lens contract).

### 3.3 Resolutions

- **Primary: 1920×1080**, FOV 54.54° KEEP_HEIGHT (matches `steam_full` source
  geometry and the p0b/P5 1080 arms).
- **Secondary: 1280×720** for UI-fit rows only (V01/V03/V05/V07/V08/V11/V21) —
  layout/scaling defects hide at 1080. The UE driver is 1280×720 (Xvfb :98);
  UE-side 1080p rows require a second ladder run at 1920×1080 Xvfb — costed in
  §5, done once per row family, not per fix.
- No other aspect ratios in the pilot. Ultrawide/4:3 are expansion rows for a
  later cycle (they would need their own UE captures; inventing a crop is not
  parity).

## 4. Diff metrics + tolerances (structural vs shading noise)

### 4.1 Metric stack (all three, per row)

1. **Composite parity score** — extend `parity_score.py` `SHOT_MAP` to every
   row in §3.2 and keep its weights (0.40 hist + 0.35 corr + 0.15 MAD +
   0.10 brightness) so 2026-12-08 measurements stay comparable. Add
   **`--mask-out` rects** (§4.3) applied before scoring; without masks the
   score is not gateable.
2. **Cellmap** — generalise `p0b_roi_stats.py`'s 16×9 luma/cream cellmap to all
   rows (it is currently KF27-only in practice). Cell classes: `ok`,
   `brighter|darker` (|Δmean| ≥ 12, existing constant), `cream_unexplained`
   (port ≥5% & ref <1%), `allowed` (`--allow-cells`, documented per row).
   A row with >2 unexplained cells fails regardless of composite (§7).
3. **UI ROI** — `ui_pixel_stats.py` thresholds where the row is a UI surface:
   prompt contrast ≥4.5, pause dim ≤0.90 / blur ≤0.60, briefing overflow =
   hard fail, gem-angle error reported (tolerance 45° is a *report* bound,
   not a pass bound — tighten per-row after pilot calibration).

A future SSIM implementation is welcome but **not required** to start: the
composite + cellmap already separates structure (corr) from shading (hist/
brightness). Do not block the pilot on adding SSIM.

### 4.2 What counts as shading noise (tolerated)

- JPEG-vs-PNG decode differences at 320×180 (the scorer's working size):
  already absorbed by the composite's histogram term.
- ±1 frame of particle/VFX phase: median-of-5 selection (p0b pattern) at
  capture time; rows with live particles capture 5 frames and score the
  median-mean frame only.
- Exposure/brightness drift **within** the cellmap bound: |Δmean| < 12 per
  cell and composite brightness term ≥0.90. The foyer ablation is the worked
  example: `TAT2_AEM=meter` moved foyer luma +28% → +12.4% (score 0.505 →
  0.538) — a real lever effect, scored as *improvement*, not noise, because
  it is monotonic across the ablation ladder.
- Run-to-run GPU noise floor: measure once per row family with the
  `pixel_stats_landscape_noisefloor.sh` method (same-code run1→run2 RMSE).
  A port-vs-ref delta below 2× the noise floor is recorded as `noise` and
  does not open a ticket.

### 4.3 Dynamic-element masks (new; required for gateability)

Per-row mask rects, in normalised 0..1 coords, stored in the row table:

- **Timers/clocks:** mission clock, respawn countdown digits, prep countdown
  — mask the digit bbox (values differ by capture instant; shape must match,
  digits must not). Alternatively stage the row at a pinned time
  (`--seed`/frozen HUD) — preferred where the harness can freeze (P5 rows).
- **Cursor:** mask a 32×32 px box at the captured cursor position, or hide
  the cursor for capture (Xvfb default is hidden; assert `MOUSE_MODE_HIDDEN`
  in sidecar — currently unasserted anywhere).
- **RNG particles:** rain/VFX rows either (a) settle + median-of-5, or
  (b) mask the particle band. Never score raw single frames of niagara
  weather.
- **Typewriter/animated text:** briefing letter mid-type — capture after the
  typewriter completes (bounded wait), mask the caret cell if present.
- **Co-op/live values:** player counts, ping markers, spectate index —
  stage solo/offline deterministically.

### 4.4 Structural vs shading verdict per row

A row's verdict is one of: `PASS` (all three metric layers pass, §7),
`SHADING` (composite passes on hist/brightness but corr < floor → composition
or pose mismatch, *not* a lighting ticket), `STRUCTURAL` (corr passes but
hist/cream fails → palette/exposure/emissive defect), `FAIL` (both), `NOREF`
(§1.3 rows — blocks the gate until a UE frame exists; never silently skipped).

## 5. Triage workflow (diff → ticket → fix → recapture)

1. **Capture** both sides in one serialised GPU window (Godot via §2.1
   harnesses under `flock /tmp/opencode/tat2-godot.lock`; UE via Lane F ladder
   against `~/tat2-ref-build` only — never the Steam install, never concurrent
   with another lane, owner-playing hard stop honoured).
2. **Score** with `parity_score.py --batch` + cellmap + UI ROI per §4.1.
   Output: one JSON summary per run + per-row verdicts (§4.4).
3. **Diff inspection:** for every non-PASS row, emit a side-by-side composite
   (ref | port | cellmap heat) — `make_side_by_side.sh` pattern in
   `docs/reference/clip_1795033698901/tools/`. The human looks at the composite,
   not at numbers alone.
4. **Ticket:** each failing row opens/updates one RE ticket carrying: ref path,
   port PNG path, sidecar path, composite + cellmap counts, verdict class,
   and the named lever if known (e.g. foyer → `auto_exposure.gd` fixed-anchor
   1.15 vs meter). Shader/material/light fixes cite the authored record;
   invented bridges are labelled `PORT_DECISION` per repo rules.
5. **Fix → recapture:** the fix lane re-runs *only its rows* (per-row capture
   filters already exist: `P5_ONLY`, `--poses=`, denfix envs). A row is closed
   only when a recapture scores PASS at the same pose/state/resolution.
6. **Ratchet:** passing rows' scores are recorded in the tracked summary (§6
   storage). A later regression below the recorded score −0.02 reopens the
   ticket automatically (the regression , not a new absolute floor, is the
   durable guard).

## 6. Storage

Current rules (verified `.gitignore` lines 21–47, 64):

- `build/qa/*` ignored except `*.gd/*.sh/*.py` sources and named fixtures
  (`kf27_beam_reference.json`, ratchet JSONs). **All capture PNGs are ignored**
  — correct, keep it.
- `docs/reports/logs/*` ignored (line 64), but 515 historical files under
  `docs/reports/logs/p0b/` are tracked from before/in-spite of that rule.
  `docs/reports/logs/final/` and `final-parallel/` are ignored.
- `docs/reports/*.md` reports are tracked.

Plan:

| Artifact | Location | Tracked? |
|---|---|---|
| Capture PNGs (Godot + UE screenshots) | `build/qa/<harness>/captures/<run>/` or `/tmp/opencode/huntF/<run>/` | **No** (existing ignore covers it) |
| Sidecars + manifests | same dirs | **No** |
| Per-run score JSON + cellmaps | `docs/reports/logs/visual-parity/<run>.json` | **No** (line 64) — regenerate on demand |
| Tracked summary (scores per row, verdicts, ref paths, run id, HEAD) | `docs/reports/visual-parity-summary.md` (regenerated table) | **Yes** — the only tracked parity artifact besides code |
| ≤320px thumbnails for failing rows (for PR bodies) | `docs/reports/visual-parity-thumbs/<row>.png` | **Yes, with explicit `!.gitignore` exception** — requires a `.gitignore` edit in the implementation lane (one line, next to the KF27 fixture exception at line 35). Cap: one thumb per currently-failing row, ≤40 KB each. |
| UE reference frames for §1.3 rows (new) | `docs/reference/clip_20261203_steam_full/clean/` (new KF ids) or a new `docs/reference/clip_20261211_ue_capture/clean/` | **Yes** — same status as existing clips; provenance header in that clip's `KEYFRAME_INDEX.md` |

Rule: no full-res capture ever enters git. If a thumbnail is proposed instead
of the summary table, the table still wins — numbers + ref paths are the
auditable record; thumbnails are an inspection aid.

## 7. Runtime cost per full pass

Estimates from landed evidence (no new measurement this lane):

| Phase | Cost | Basis |
|---|---|---|
| Godot 1080p captures (27 rows, one process, staged) | ~10–15 min | p0b 9 poses ≈ minutes under flock; P5 12 screens × 2 sizes is the bulk |
| Godot 720p UI-fit rows (7 rows) | ~3 min | P5 `P5_SIZE=720` arm |
| UE ladder (menu→Den→prep→briefing→mission, 1280×720) | ~300 s + census overhead avoided (screenshots only) | Lane F F9 one-command rerun ≈300 s |
| UE ladder at 1920×1080 (row families needing it) | ~300 s each | second Xvfb ladder; only for §3.3 primary rows lacking a 720p-equivalent ref |
| Scoring (ffmpeg decode + cellmap + UI ROI) | <1 min | `parity_score.py` batch is seconds for 24 shots |
| **Full pass total** | **~25–35 min serial GPU** | one GPU job at a time (repo rule); never concurrent with Phase D gates |
| Per-fix recapture (1–3 rows) | ~1–3 min | per-row filters exist |

The UE side is the long pole and is **not** in CI: it runs on the copied
install under the Lane F guards, at most once per row family per cycle. The
Godot side could join the parallel gate runner's GPU shard later, but the
pilot (§8) keeps it manual/integrator-run like `p0b_capture` today.

## 8. Gate definition (exact pass threshold for Phase D / Cycle 4)

Proposed new gate: **`visual_parity`** (parallel-runner GPU shard, serialised;
pilot phase: manual run + tracked summary, gate added once calibration lands).

**Pilot gate (Cycle 4, first two cycles) — coverage + no-regression:**

```
PASS iff all of:
  1. coverage: every pilot row (§9) has a scored verdict — NOREF/UNMAPPED = FAIL
     (a missing comparison is a failing comparison; it is never a SKIP-pass)
  2. calibration: KF27 reference-only still met=9/9 (existing gate, unchanged)
  3. per-row floor (calibrated from pilot run 1, then frozen):
       composite ≥ row_floor     (initial proposal: 0.60 UI rows, 0.55 world rows)
       structure_corr ≥ 0.30     (composition genuinely matched)
       unexplained cream cells ≤ 2 of 144
       UI rows: ui_pixel_stats --strict passes (contrast/dim/blur/overflow)
  4. no regression: no pilot row drops >0.02 composite vs its last recorded
     score in docs/reports/visual-parity-summary.md
```

**Steady-state gate (from the cycle after calibration):** floors ratchet up
per row as fixes land (target composite ≥0.75 UI / ≥0.70 world by end of
Cycle 4); a row may be *deliberately* left below floor only with a tracked
`PORT_DECISION`/`EXPANSION` label and a named owner — the label is part of the
row record, visible in the summary, and counts as `PASS-WITH-DECISION` (not
silent pass).

Calibration honesty: the 2026-12-08 scores (0.504–0.641) sit below the
proposed floors — that is the point. The floors are set from UE-frame overlap
(the self-test same=1.000 vs other=0.485 band), not from current port scores.
If pilot run 1 shows a floor is unattainable for a row for a *pose* reason
(wrong camera, not wrong rendering), the fix is a better pose or a Lane F
recapture — never a lowered floor without a PORT_FINDINGS-style evidence note.

Fail-closed properties (repo rules): missing PNG, missing sidecar, missing
mask file, or unmapped row = gate FAIL with the row named. No threshold is
ever inferred from a single number — the composite is always reported with
its hist/corr/MAD components and the cellmap counts.

## 9. Pilot scope — the 10 highest-traffic screens

First pass, in traffic order (menu → Den → prep → mission → pause). Each row
already has a Godot harness and a `steam_full` reference except where noted;
UE captures reuse the Lane F ladder stops.

| Pilot # | Row (§3.2) | Why first | First action |
|---|---|---|---|
| 1 | V01 Main menu | Every session starts here; already scored 0.641 (corr 0.283 = layout defect) | Extend SHOT_MAP is done; add masks (animated rain/backdrop), recapture 720+1080 |
| 2 | V03 Den hub + look-at card | The hub every player lives in; 0.611 map-table is the best corr so far (0.438) | Pose-match via denfix anchors; score cellmap |
| 3 | V05 Mission prep (both lobbies) | Gateway to every mission; two distinct frames exist | Lane F lobby stops (Guildhall 55m + Elway 75m variants) |
| 4 | V06 Briefing letter | First mission screen; overflow/contrast are hard-fail classes | P5 briefing + UI ROI strict |
| 5 | V07+V08 Wardrobe + Ledger (counted as one pilot slot, two rows) | Loadout is authored-contract-critical (1P+2S+Movement, Vistara overlay) | P5/W7V shots; pin save snapshot |
| 6 | V09 Settings (3 tabs) | KF025–27 exist; Godot harness is the only missing piece | New P5-style shots (General/Video/Audio); Controls tab → **NOREF** ticket |
| 7 | V02 Loading | Already scored 0.504 with luma 21.1 vs 41.8 — known defect, cheapest win | Mask spinner ring; score both sizes |
| 8 | V10 Pause (Den) | Blur/dim measured but never scored vs ref | P5 pause pair + cellmap vs KF028 |
| 9 | V04 Contract table + confirm | Den→mission hinge; modal states unmeasured | P5 contract_table + Lane F modal stop |
| 10 | V11 Safe-room HUD spawn | In-mission HUD anchor; gem/compass/prompts all live here | P5 safe_room + UI ROI; seed pinned |

Pilot exit criteria: 11 rows (12 with the wardrobe/ledger split) scored with
masks, floors calibrated and frozen in the tracked summary, ≥1 structural and
≥1 shading ticket opened from real composites, and the UE 720p ladder stops
archived for V01/V03/V04/V05/V06. Everything else (§3.2 rows 12–27) is Cycle 4
wave 2 — spectate/post-match/clue/stash/down originals are fully specified
above so wave 2 needs no redesign.

## 10. Non-goals / honesty notes

- This plan does not run anything: pass/fail of any row today is **not
  verified** beyond the 2026-12-08 manual scores cited.
- `P5`/`W7V`/`e2e-parity` screenshots already on disk under `/tmp/opencode/…`
  are **not** evidence — `/tmp` is ephemeral (the GOTCHA in repo docs). The
  harness writes captures under the repo-adjacent ignored dirs in §6 so a
  rerun is reproducible.
- The parlor still has no authored anchor pose (Old Manor extract labels a
  "Lounge" with no placed marker) — it stays unmeasured by design, listed
  here so nobody guesses a pose.
- Mobile touch has no reference corpus and no desktop analogue; it is
  inventoried (§1.3) and excluded from the pilot, not silently dropped.
