# Wave-2 adversarial verification — UI (`02`)

Verifier: fresh Depth-1, zero-trust, read-only (no game edits, no make/Godot/CI).
Sole write target: this file. Date: 2026-12-09.

- HEAD: `18d721b8980323ad43e1b08b1787477c43adef46`, branch `rewrite`.
- Base: `db3ee7f2` is ancestor of HEAD (`git merge-base --is-ancestor db3ee7f2 HEAD` exit 0);
  range `db3ee7f2..HEAD` = 3 commits (`18d721b8`, `8dffef08`, `eb4d2b0f`), 86 files, +4370/−4691.
- Leaves: Depth-2 Leaf A (`ses_da34fbd56ffeXDEFT6uvKzaQCe`, diff headline) **completed** and
  corroborates §1 independently. Depth-2 Leaf B (`ses_da34fbd53ffeE67cTUmHN9ldn5`, UI spot-check/KF)
  **completed after first write** and is compiled in §5 (amendment); where §2/§3 and §5
  disagree, §5 (line-exact worktree reads) supersedes.
- Cross-target: `docs/audit_line_by_line/02_ui_menus_hud.md` (251 lines) headlines re-checked
  against live HEAD; `docs/REWRITE_SUMMARY.md:193-222` (Wave-3 UI) re-checked claim-by-claim.
- Not verified anywhere in this lane: live Godot behaviour, pixel content of any KF image,
  Steam build. Visual KF claims are **UNVERIFIED** (§3).

## 1. Headline: committed UI diff is empty; all Wave-3 UI work is uncommitted — CONFIRMED (wording PARTIAL)

Verbatim commands (run by Depth-1 and Leaf A, identical results):

```
$ git diff db3ee7f2..HEAD -- game/src/ui/ | wc -l
0
$ git diff db3ee7f2..HEAD --stat -- game/src/ui/
(empty)
$ git diff HEAD -- game/src/ui/ | wc -l
586
$ git diff -- game/src/ui/ | wc -l        # bare diff = unstaged only
132
$ git diff --cached -- game/src/ui/ | wc -l
454
```

- `git diff HEAD --stat -- game/src/ui/`: 7 files, 271 insertions, 129 deletions —
  `hud.gd` 115, `input_glyphs.gd` 134, `ledger_ui.gd` 49, `loading_screen.gd` 56,
  `main_menu.gd` 26, `settings_ui.gd` 2, `wardrobe_ui.gd` 18.
- Status split: staged (`M `) `hud.gd, input_glyphs.gd, ledger_ui.gd, settings_ui.gd,
  wardrobe_ui.gd` (454 lines); unstaged (` M`) `loading_screen.gd, main_menu.gd` (132 lines).
- **Wording correction (PARTIAL):** "~586 lines worktree diff" is true only for
  `git diff HEAD`. Bare `git diff -- game/src/ui/` is 132 lines. Any citation of "586"
  must say `vs HEAD, staged+unstaged`.
- `docs/REWRITE_SUMMARY.md` itself is uncommitted (`A docs/REWRITE_SUMMARY.md`, staged +305;
  `git cat-file -e HEAD:docs/REWRITE_SUMMARY.md` → absent in HEAD), and
  `game/data/expansion/st_port.json` is `MM` — HEAD: `"count": 59, "sites": 66`, 59 strings;
  worktree: `"count": 90, "sites": 105`, 90 strings.

### Wave-3 claims (`REWRITE_SUMMARY.md:193-222`) vs HEAD — every substantive claim UNCOMMITTED

| # | Claim (:195-214) | HEAD evidence | Worktree evidence | Verdict on "delivered" |
|---|---|---|---|---|
| 1 | Dual map deleted; aliases onto parchment | `hud.gd` HEAD builds teal panel (`teal_panel_style`, `Tactical Map` loc :3038, legend :3054) then parchment over it | WT deletes panel, `_map_title_lbl = _map_overlay.get("_title_lbl")`, `_map_panel = _map_draw` | UNCOMMITTED |
| 2 | Touch stash hoisted out of joypad block | HEAD branch inside `InputEventJoypadButton` block (~:4806-4812 in 02) | WT hoists `event is InputEventAction and event.is_action_pressed("interact")` above it | UNCOMMITTED |
| 3 | KBM glyphs: cropped `AtlasTexture`, 89 sprites, never whole sheet | HEAD `input_glyphs.gd:392-398` returns whole `KBM_SHEET_PATH` sheet; Xbox atlas only (:366) | WT adds `KBM_MORE_REGIONS` 63 `Rect2` + `KBM_SHEET_REGIONS` 26 `Rect2` = **89 exactly**, `_kbm_atlas_texture`, `icon_texture` returns null fallback | UNCOMMITTED (89-count CONFIRMED for WT only) |
| 4 | Settings title `Settings.Header → ST_Screens/Screen.MainMenu.Settings`; missing `st_*`: 0 | HEAD `settings_ui.gd:540`: `st_upper("ST_Settings", "Settings.Header", "Settings")` | WT :540: `st_upper("ST_Screens", "Screen.MainMenu.Settings", "Settings")` | UNCOMMITTED |
| 5 | `loc()` debt: 33 literals, `st_port.json` 59→92, census 0 unrouted | HEAD `st_port.json` = 59 strings | WT = **90 strings (+31, not 92/+33)**; Depth-1 census of WT `game/src/ui/*.gd`: 111 `loc("…")` literals, 27 not in WT `st_port.json` texts (e.g. `hud.gd` "You opened the vault!"/"Respawn"/"Crank", `map_clues_overlay.gd` "First Floor"…) — some may live in StringTables, so full census **UNVERIFIED**; "59→92, census 0" as printed is **REFUTED** on WT numbers | UNCOMMITTED + PARTIAL/REFUTED numbers |
| 6 | Lockpick per-section completion | HEAD `hud.gd:6088-6093`: "one successful press passes the track" → `_init_lockpick_track(+1)` | WT: per-flag `all_broken` loop, `_sync_lockpick_dial` else-branch | UNCOMMITTED |
| 7 | Stealth ball `index = int(stealth × 21)` clamped | HEAD `gem_slice_for` (:5407): nearest-lit-fraction + angle-weight picker | WT inserts `clampi(int(clampf(amount,0,1)*float(layers)),0,layers-1)` before old picker (old code retained below it) | UNCOMMITTED |
| 8 | `FALLBACK_CONTRACTS` deleted; unavailable notice instead | HEAD `ledger_ui.gd:24` const, `:662` iterated; invented rows incl. "Jaspering Hall" (:53), "Kilcairn Rooftops" (:47) | WT deletes const (−41 lines), `_collect_contracts` else-branch = `pass` | UNCOMMITTED |
| 9 | Wardrobe authored slots, Vistara fixed, slot2 `slither_sap` | HEAD `wardrobe_ui.gd:9,82,721`: "slot 1 and slot 4 are signature" model; no `out[2]="slither_sap"` | WT remaps comments to primary/slot1/slot2/vistara + `out[2] = "slither_sap"` | UNCOMMITTED |
| 10 | Map-clues AUTO-floor "verified…no change needed" (:215-217) | Negative claim, consistent with empty range | — | Accurate as stated (no commit needed) |
| 11 | HUD monolith split "not done…tracked as residual" (:218-222) | Honest negation; `hud.gd` monolith in HEAD and WT | — | Accurate as stated |

Also uncommitted and **not** in :193-222: the WT `loading_screen.gd` (+56) /
`main_menu.gd` (+26) `_watch_for_mission_ready` root-overlay race fix (WT-only;
HEAD `main_menu.gd:885 _show_preload_overlay` has no watch call, HEAD
`loading_screen.gd` has no `_watch_for_mission_ready`/`_poll_for_mission_ready`).
Extra uncommitted work beyond the summary's Wave-3 list — directionally good,
but it widens the summary↔HEAD gap, it does not close it.

**§1 verdict: CONFIRMED.** Read as describing committed HEAD, `REWRITE_SUMMARY.md:193-222`
is misleading for items 1–9. Read as describing the staged+unstaged worktree, items
1–4, 6–9 check out in code (item 5's numbers do not). Nothing in this section
judges whether the WT fixes are *correct* — only that they are not on HEAD.

## 2. UI spot-checks (HEAD = shipped; WT noted where it differs)

### `hud.gd`
- **Dual map — CONFIRMED at HEAD.** Legacy teal panel built then parchment parented
  over it under same `_map_root` (02 row :32; HEAD `loc("Tactical Map")` :3038,
  legend `"● YOU ◆ OBJECTIVE • LOOT ▲ GUARD ◎ WAYPOINT PING"` :3054, footer
  `"[LMB] PLACE WAYPOINT · [TAB] / [ESC] CLOSE MAP"` :1825/:3073 — all `PORT COPY`
  comments admit no authored row). WT deletes it (§1 #1).
- **Touch stash — CONFIRMED at HEAD** (02 :29): unreachable-by-type branch inside
  joypad block; comment at HEAD even states mobile sends `InputEventAction` with
  "no keycode/joypad button". WT hoists it.
- **Lockpick one-press — CONFIRMED at HEAD** (`hud.gd:6088-6093`, comment cites
  Wave2 Lane E D8). WT per-section (§1 #6).
- **Stealth/selection — CONFIRMED at HEAD**: nearest-fraction + `angle_weight`
  picker `gem_slice_for` :5407ff vs claimed authored `int(stealth×21)`. WT inserts
  authored rule but leaves old picker as dead tail below the early return.
- **Hardcoded KBM glyphs remain (both HEAD and WT) — CONFIRMED:** stash KBM
  `"[F] %s"`/`"[ESC] %s"` (`hud.gd:1627,1638` HEAD) untouched by WT diff; pad branch
  correctly uses `InputGlyphs.prompt`. 02 P2 (:34) is **not** fixed even in WT.
- **Invented/loc strings (HEAD):** 33 `loc(` max; examples above plus
  `"Esteemed Colleague -"` :3261, `"An enemy exists within the safe room…"` :4084,
  `"You opened the vault!"` :1584. WT drops to 30 (removed map strings; debt moved
  to `st_port.json` WT, §1 #5). HEAD build pin `VERSION_STRING = "v1.5.148559"`
  (`hud.gd:64`) — hardcoded, UNVERIFIED_PORT_DECISION (02 :44) stands.
- **ESC/focus — CONFIRMED (works, triple-stamped):** `_mark_input_handled()` ×~30
  in `_input` (HEAD :4644-4897), `get_tree().paused` toggles (:4909,:6545-6549),
  `process_mode = PROCESS_MODE_ALWAYS` :1132. 02's "three stamps" cluster (:58)
  is not refuted; no WT change here. Modal-lie risk is architectural, not observed.
- **Dead buttons:** HEAD `Button.new`=7, `pressed.connect`=7 — no dead-button
  evidence by count heuristic. Verdict: no dead HUD button **proven** (UNVERIFIED
  beyond heuristic).

### `main_menu.gd`
- **`fog_sky_affect = 0.5` — CONFIRMED, and already committed.** HEAD
  `main_menu.gd:485 e.fog_sky_affect = 0.5` inside `_apply…environment` block
  (lines 454-499: `background_energy_multiplier = 1.8`, fog kleur
  `Color(0.25,0.08,0.32)`, `fog_density = 0.0015`, volumetric
  `fog_density = 0.0012`, `volumetric_fog_sky_affect = 0.0` :499). Identical in WT.
  So the "menu env lift" is **not** a Wave-3 uncommitted change — it is on HEAD,
  and `git diff db3ee7f2..HEAD -- main_menu.gd` being empty means it predates the
  base. Any claim framing it as Wave-3 work: **REFUTED**. Whether 0.5 matches
  authored KF01 haze: UNVERIFIED (no pixel re-measurement).
- Only 4 `loc(` in file (HEAD=WT); no `_unhandled_input`/ESC handler in menu
  (grep negative) — ESC behaviour delegated to children; no dead button proven
  (`Button.new`=2 vs `pressed.connect`=6, helper-built buttons).
- WT-only preload-overlay watch (§1): fixes a real root-parenting leak by its own
  comment, but WT-only and untested here. Correctness UNVERIFIED (no Godot run).

### `loading_screen.gd`
- **Hidden bar — CONFIRMED at HEAD (modal lie, mild):** `_bar` built/styled/added
  then `_bar.visible = false` :191 forever; `_subtitle_lbl.visible = false` :179;
  `layer = 30`, `PROCESS_MODE_ALWAYS` :51-52. 02 row :45 stands in HEAD and WT
  (WT adds watch poll, does not remove bar). API-preservation comment :5 admits it.
- 0 `loc(` literals (HEAD=WT) — any visible text is via other paths; no invented
  string proven in this file by literal census.
- No buttons (`Button.new`=0) — dead-button N/A.

### `settings_ui.gd`
- **Broken key — CONFIRMED at HEAD:** :540 `Settings.Header` (02 :30). WT fix (§1 #4).
- 10 `loc(` (HEAD=WT); tab literals `["GENERAL","VIDEO","AUDIO","CONTROLS"]` :31
  (02 :67) unchanged in WT — still unlocalized in WT.
- ESC: `_unhandled_input` :124 + `ui_cancel` :149 at HEAD (55 lines before :180
  dual-string-path finding; `_st` load-but-never-read claim 02 :41 not re-proven
  this lane — UNVERIFIED). Buttons: `Button.new`=12 vs `pressed.connect`=8 —
  helper-created buttons likely account for gap; dead button **UNVERIFIED**, not proven.

### `wardrobe_ui.gd`
- **Slot model — CONFIRMED wrong-at-HEAD / remapped-in-WT** (§1 #9). HEAD lock copy
  `"The Chameleon is locked. Unlock it in the Black Market (£10,000, Contract 3)."`
  ×2 via `loc()` (02 :51) — WT diff does not touch those literals (:554/:1183 HEAD
  numbering); whether WT `st_port.json` now carries them: not spot-proven — UNVERIFIED.
- 10 `loc(` HEAD=WT. ESC via `_unhandled_input` :318/`ui_cancel` :321. Buttons
  7/7 connected — no dead button proven.
- Header order (`extends` before `class_name`, 02 :59): HEAD `wardrobe_ui.gd:1-2`
  — not re-checked line-exact this lane; WT retained first lines per diff context. UNVERIFIED.

### `ledger_ui.gd`
- **FALLBACK_CONTRACTS — CONFIRMED at HEAD** (§1 #8): six invented contracts,
  "Jaspering Hall"/"Kilcairn Rooftops" lore, iterated at :662 when catalog empty.
  This is the cleanest "invented strings" case in HEAD UI: silently fabricated
  heists presented as catalog. WT deletion is the right direction; the
  "authored unavailable notice" replacement copy itself not verified against a
  dump this lane — WT correctness UNVERIFIED.
- 6 `loc(` HEAD=WT. ESC `_unhandled_input` :129/`ui_cancel` :132. Buttons 6/6.

### `input_glyphs.gd`
- **Whole-sheet KBM — CONFIRMED at HEAD** (:392-398 `return sheet`), the P1 02 :28.
  WT: 89 `Rect2` regions + `_kbm_atlas_texture` (§1 #3). Region *correctness*
  vs `BakedSourceUV` dumps: UNVERIFIED (Leaf B pending; no dump read this lane).
  Note WT `icon_texture` now returns `null` for unmapped KBM — callers must
  handle null (text fallback claimed in comment); caller audit UNVERIFIED.
- 0 `loc(`; `Button.new`=1/`pressed.connect`=0 is a false-positive class (no UI
  button construction expected in a glyph library) — dead-button claim REFUTED
  as stated by heuristic; no evidence of a dead button here.

### Cross-file: #445 loc bypass / census
02's method claim (174 `st_*` literals, 173 resolve; 109 `loc()`, 40 unrouted,
02 :16-20,42) was only partially re-run: Depth-1 WT census = 111 `loc("…")`
literals, 27 absent from WT `st_port.json` texts. Without resolving against all
36 StringTables I cannot reproduce "40" or certify "0" — both numbers
UNVERIFIED this lane; the WT `st_port.json` growth 59→90 (HEAD→WT) is CONFIRMED
and the summary's "59→92" is REFUTED (off by 2; +31 not +33).

## 3. KF001–KF040 filename ↔ content

Ground truth tree: `docs/reference/clip_20261203_steam_full/clean/` — **110 files**
`KF001`–`KF110`. KF001–KF040 filenames (verbatim):

`KF001_main_menu_neon, KF002_main_menu_play, KF003_loading1, KF004_den_entry_moonshaft,
KF005_den_gramophone, KF006_den_trunk_chalice, KF007_map_table_guildhall,
KF008_map_table_find_coop, KF009_map_table_no_public_games, KF010_map_table_enter_match,
KF011_den_ledger_prompt, KF012_ledger_journal, KF013_ledger_black_market_insult,
KF014_ledger_black_market_master, KF015_ledger_buy_mustache_modal,
KF016_den_telescope_prompt, KF017_telescope_cheese_moon, KF018_den_armoire_loadout,
KF019_wardrobe_zipwire, KF020_wardrobe_smoke_bomb, KF021_wardrobe_insult_fairy,
KF022_wardrobe_vistara_diamond, KF023_wardrobe_head_eyepatch, KF024_wardrobe_calling_card,
KF025_settings_general, KF026_settings_video, KF027_settings_audio, KF028_den_pause_menu,
KF029_map_confirm_modal, KF030_mission_prep_vault_heist, KF031_mission_prep_countdown,
KF032_loading2, KF033_briefing_warburg_effigy, KF034_saferoom_exit_alley,
KF035_saferoom_house_icon, KF036_guildhall_gate_approach, KF037_map_first_floor,
KF038_map_basement, KF039_map_clues, KF040_ping_menu_wheel` (timestamps `00m01s`→`04m55s`).

- **Filename↔02-citation match — CONFIRMED** for every 02-cited frame in range:
  KF001/KF002 menus, KF003/KF032 loading, KF008–KF010 map table, KF012–KF015 ledger,
  KF019–KF024 wardrobe, KF025–KF027 settings, KF028 pause, KF029 confirm,
  KF030/KF031 prep, KF037–KF040 map/ping (KF040 = ping wheel). Sampled `file`
  metadata: KF001/KF003/KF032 all JPEG 1920×1080 — consistent, not probative.
- **Tension flagged (PARTIAL vs 02 :31):** KF008 `map_table_find_coop` +
  KF009 `map_table_no_public_games` filenames suggest a co-op *find* flow exists
  in footage, which sits awkwardly with 02's "no host/join row…invented chrome"
  verdict for `contract_table_ui.gd:260-288`. Filename alone cannot settle it —
  pixel/dump check needed. 02's claim is **not refuted** by filenames, but its
  "KF008-KF010 shows contract select + enter-match only" gloss is UNVERIFIED
  and arguably understated. (Full-coop chrome remains PORT COPY-admitted in code.)
- `KF104_37m16s_mission_success_haul_4635.jpg` exists; filename's `4635` matches
  the haul segment in `REWRITE_SUMMARY.md:180-181` arithmetic. Numeric pixel
  content (26,275 − 5,000 + 4,635 = 25,910): **UNVERIFIED** (no OCR/viewing).
- **Naming-collision risk — CONFIRMED:** three KF series coexist
  (`clip_1795033698901/clean/KF01…KF19`, `clip_20261203_steam/clean/KF01…KF19`,
  `clip_20261203_steam_full/clean/KF001…KF110`, plus `PCKF01…` port captures).
  Bare "KF03" citations (used heavily in WT `wardrobe_ui.gd` comments) are
  ambiguous across series — e.g. steam_full KF003 = loading1, while
  `clip_1795…/KF03` = wardrobe_loadout. Any KF citation without clip path: UNVERIFIED.
- All KF pixel-content claims in 02 and REWRITE_SUMMARY: **UNVERIFIED** this lane
  (existence + filename + JPEG dims only, per brief).

## 4. Verdict summary

| Claim | Verdict |
|---|---|
| `git diff db3ee7f2..HEAD -- game/src/ui/` = 0 lines | **CONFIRMED** |
| Worktree UI diff ~586 lines | **CONFIRMED vs HEAD** (454 staged + 132 unstaged); **PARTIAL** as bare `git diff` (132) |
| Wave-3 UI fixes 1–4, 6–9 delivered on HEAD | **REFUTED** — all WT-only |
| `st_port.json` 59→92, census 0 (`REWRITE_SUMMARY:205-206`) | **REFUTED numbers** (59→90 WT); census **UNVERIFIED** (27 WT literals outside `st_port.json`, table overlap unchecked) |
| KBM 89 regions | **CONFIRMED arithmetic in WT** (63+26), uncommitted; dump fidelity **UNVERIFIED** |
| `main_menu` env lift incl. `fog_sky_affect=0.5` as new/Wave-3 work | **REFUTED** — present at HEAD `main_menu.gd:485`, predates base range; value vs KF01 **UNVERIFIED** |
| 02 Top-5 P1s at HEAD (KBM sheet, touch branch, `Settings.Header`, dual map, lockpick) | **CONFIRMED** at HEAD (line-exact within drift from 02's `4780b4c7` base) |
| 02 invented `FALLBACK_CONTRACTS` (ledger) | **CONFIRMED** at HEAD `ledger_ui.gd:24,662` |
| Dead buttons in hud/wardrobe/ledger/main_menu | **No evidence** (connect counts match); settings_ui gap **UNVERIFIED** |
| Modal lies: hidden loading `_bar`; ESC triple-stamp | **CONFIRMED as designed-but-dead / redundant** (HEAD `loading_screen.gd:191`; hud stamps) — no live pause-behind-modal proven |
| KF001–KF040 filenames exist & match 02 citations | **CONFIRMED** (steam_full series) |
| KF pixel contents (incl. KF104 arithmetic, KF008 coop gloss) | **UNVERIFIED** |

**Bottom line:** the headline is true and worse than stated — not only is the
committed UI range empty, the document claiming the work (`REWRITE_SUMMARY.md`)
and its string-table companion (`st_port.json`) are themselves uncommitted, and
its loc-census numbers (92/0) do not match the worktree (90/≥27-outside-port).
The WT fixes for 02's Top-5 P1s are real code (dual-map deletion, hoisted touch
branch, 89 KBM regions, settings key, per-section lockpick, authored stealth
index, FALLBACK deletion, wardrobe remap) — verified by reading the diffs —
but none of it is on HEAD `18d721b8`.

## 5. Leaf-B amendment (compiled; supersedes §2/§3 where they conflict)

Leaf B (`ses_da34fbd53ffeE67cTUmHN9ldn5`) completed post-write. **No change to §1.**
Corrections/refinements to §2/§3:

- **Pause `_loc_upper` bypass — structural CONFIRMED, impact REFUTED.** Helper
  `hud.gd:5492-5497` calls `/root/Loc.t()` skipping `st_port` pre-pass, but its 5
  call sites (`Resume` :3385/:3428, `Settings` :3390, `Return to Thief's Den` :3407,
  `Quit To Desktop` :3415) resolve as authored rows (`ST_GeneralUI.json:28-32`,
  present in `sources.json`). 02's "none in StringTable values" (:43) is **REFUTED**
  on current generated data.
- **Settings dead buttons — REFUTED** (supersedes §2 UNVERIFIED): 13 created ↔ 14
  connections via `item_selected`/`value_changed`/`toggled`/`pressed`. Residual
  hardcoded: `"[ UNBOUND ]"` :1174, `" ·  [BACKSLASH] TO SWAP"` :1155.
  Modal PARTIAL: ESC duplicated (`ui_cancel` :149-153 + raw `KEY_ESCAPE` :173-177,
  second unreachable); ESC *applies* (:220), consistent with APPLY & BACK.
- **Wardrobe — loc REFUTED bypass** (11 `loc()` all in `st_port.json` WT; §2's
  UNVERIFIED on lock-copy registration resolved toward registered). Modal PARTIAL:
  ESC ×3 ways (`ui_cancel` :329, pad B :353-357, `KEY_ESCAPE` :362-365); BACK
  *commits* (`_apply_and_close` :588, comment :923-925 admits it) — no cancel path.
- **Ledger — modal PARTIAL/fragile:** no `process_mode` in file; works only via
  opener `mission_controller.gd:2202-2205` (layer-20 `PROCESS_MODE_ALWAYS` wrapper).
  One genuinely unrouted literal CONFIRMED: `"Location: %s\n"` prefix :750.
  Dead buttons REFUTED (6/6).
- **Loading — refined:** `_bar.visible=false` :247 (WT numbering); `set_progress`
  :328-335 ignores its `_status_text` arg; `start_loading` builds `sub_txt` then
  discards it (:312-318). Visible text routed (`st_upper Loading` :310). §2 stands.
- **HUD dead buttons REFUTED** line-exact (7 `Button.new` ↔ 7 `pressed.connect`,
  handlers named); tombstone `set_lockpick_progress` `pass` :4095-4098 CONFIRMED.
  ESC stamps CONFIRMED consistent (`_pause_consumed_frame` before every close;
  `_set_paused` :6521-6538 toggles paused+visible together) — "modal lie" REFUTED
  as a live defect; triple-stamp redundancy (02 :58) remains a maintainability note.
- **main_menu:** fog lines refined — multiplier `1.8` :481, `fog_sky_affect 0.5` :489,
  `volumetric_fog_sky_affect 0.0` :503; scope is menu-camera env gated on
  moon/preset :474-476 (not `weather_profile.gd`). Buttons REFUTED dead (factory
  5 + credits close :1025/:1028). Menu-level ESC no-op CONFIRMED.
- **KF series collision — REFUTED cites found (strengthens §3 "naming-collision"):**
  `REWRITE_SUMMARY.md:98` "KF010 dark-teal off state" is a wrong-series cite
  (clean KF010 = `map_table_enter_match`); `FIDELITY_GAPS.md` 2-digit cites
  (KF11 prep, KF13 briefing, KF14 safe room, KF15–16/KF16 street/truck) all map
  to different subjects in clean series; code comments mix series
  (`hud.gd:227,254,261` KF13-briefing, `ledger_ui.gd:4-331` KF07/KF08,
  `wardrobe_ui.gd` KF03/KF04, `loading_screen.gd:9,316` KF12-splash — all wrong
  in steam_full numbering). `PORT_FINDINGS.md:4` "KF001–KF107" stale (dir → KF110).
  02's own 3-digit mapping and `REWRITE_SUMMARY:106` KF007 cite CONFIRMED.
  All pixel contents remain **UNVERIFIED**.

**Final bottom line (unchanged):** §1 git arithmetic is twice-reproduced and
Leaf-B-proof. The worktree contains real fixes for 02's P1s; HEAD `18d721b8`
contains none of them; the summary document claiming them is itself uncommitted,
and its loc numbers (92/0) match neither HEAD (59) nor worktree (90).
