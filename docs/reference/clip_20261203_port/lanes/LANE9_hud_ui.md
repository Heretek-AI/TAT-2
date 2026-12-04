# LANE 9 — HUD/UI parity (hud-ui) — findings + fixes

- Branch: `feat/playtest-1203-parity-sweep` (repo `heretek-ai/tat-2`)
- Scope tag: `hud-ui`. Entry points: `game/src/ui/hud.gd` (only file touched).
- Evidence: port `docs/reference/clip_20261203_port/clean/PCKF{10,11,15,29}_*.jpg`,
  steam `docs/reference/clip_20261203_steam/clean/KF{10,11}_*.jpg`,
  `clip_20261203_steam/{BREAKDOWN,KEYFRAME_INDEX}.md`,
  `clip_20261203_port/{BREAKDOWN,KEYFRAME_INDEX}.md`.
- Verification: **static review only** — lane forbids Godot runs; no `tools/*.py`
  references HUD strings, so no pytest target covers this lane. Locking suites
  cited below were read, not run.

## 1. Show/hide rule for the red HP bar (learned from steam)

- Steam `KF10` (`01:12`, spawn rooftop): **no HP bar anywhere in frame**, quest
  list + `Johnny Cipher`/`4` + hotbar + compass all live. `hud.gd:3821`.
- Steam `KF11` (`01:21`, street after the rooftop drop): **red bar FULL**,
  ornate blue frame, left curl + right pointed tip, no fringe.
  `hud.gd:3821` + `game/src/ui/hud.gd:3821`.
- Port `PCKF10` (`01:54`, gate): bar hidden (full HP). Port `PCKF15` (`03:10`,
  turret): bar shown full-width (post-damage state).
- Rule already in HEAD and predates the video: `_hp_container.visible =
  (not is_hub) and hp_frac < 0.999` (`game/src/ui/hud.gd:3821`, since
  `5093dc8`, 2026-11-19; video recorded 2026-12-03). **Hidden at full HP,
  shown once damaged — this mirrors steam KF10→KF11.** No code change needed
  for visibility; KF11's full-looking bar implies a sub-1 % chip (e.g. fall
  damage on the 01:12→01:20 rooftop drop — no damage event is visible in the
  steam run, so this is inference, see §5).
- The `PCKF15` "FULL-WIDTH artifact" is therefore rendering, not visibility:
  (a) thin full-width cyan stamina line under the red bar — steam never shows
  one (§3 fix); (b) red fill edge fringe from `STRETCH_SCALE` squash while
  `size.x` tracks HP — **structurally unfixable in-lane**: `hp_fill.size.x`
  scaling is pinned by `test_jam_damage.gd:209-214`, `test_t05_ui_contract.gd:342`
  (H11), `e2e_tier1_features.gd:1452-1458` (T1-13-E). A clip-crop rewrite would
  require editing those tests (forbidden). Recorded as open (§5).

## 2. Verbatim-string + layout diffs port-vs-steam (per element)

| Element | Steam ground truth (KF10/KF11) | Port (PCKF10/11/15) | Verdict / fix |
|---|---|---|---|
| Objective header | `Mission: Steal the components of the Staff of Edinburgh[0/3]` — square brackets, **no space** before `[` (`KEYFRAME_INDEX.md` KF10 row) | `Mission: Into the Lion's Den (0/1) (19:26)` — parens + space | **FIXED**: removed the space → `%s: %s[%d/%d]` (`hud.gd:3417`, legacy path `hud.gd:2678`). Parens-vs-brackets kept: `(0/1)` is the VaultHeist-plan shape, `[0/3]` the Set-plan shape (both producers emit; steam shows the Set shape). |
| Sub-lines | 3 lines `Steal Gem of Arcana / Strength / Fire`, feather glyph prefix | `Steal the Vistara Files`, `❧`/`✓` prefix | Content differs by contract (expected). `❧` kept: no steam glyph texture identified; free-play branch already omits `❧` per `probe_p5_ui.gd:418` (P5.21). |
| Timer suffix | **None** in any steam mission frame | `(19:26)`/`(18:10)` inline after progress | KEPT (W7E endgame/main-phase countdown, `phase_countdown_text()` pinned by `test_w7e_endgame.gd:500`). Steam run never reaches endgame (truncated 02:19), so absence is not disproof. **FIXED clipping**: stack 360→480 px, `obj_lbl` word-wrap on (`hud.gd:1502,1611-1612`). |
| Loot counter | `£ 0` per KEYFRAME_INDEX — at 1080p the glyph reads `(£) 0`, identical to port | `(£) 0` | **No diff at pixel level; NOT changed.** `(£)` form is pinned by `run_tests.gd:5097,5102` (w60) and `e2e_tier4:420`. |
| HP bar | Hidden at full (KF10); clean full red in blue frame (KF11) | Hidden at full (PCKF10 ✓); shown full-width w/ cyan stamina line under it (PCKF15) | Visibility ✓ (§1). **FIXED**: stamina bar now hidden at full, mirroring HP (`hud.gd:3846-3848`). Red-fill squash fringe: open, test-locked (§1). |
| Compass | Single heading (`NW`/`N`) centered over thin rule + tick | Same architecture (`NE` + diamond PoI in PCKF10) | No diff. |
| Hotbar | Slots `1/2/4`, no counts; footer `TAB MAP [HOLD] PING MENU` | Same slots; `TAB MAP MMB [HOLD] PING MENU` + `LAUNCH [LMB]` / `[HOLD] CRANK [LMB]` right hints | No verbatim diff (`[HOLD] PING MENU` pinned by `test_t05:296`). **FIXED**: anchor 330→380 px so `…PING MENU` cannot clip at the anchor edge (`hud.gd:1885`); PCKF10's `PIN/MENU` crowding was the 310 px anchor. |
| Portrait plate | `Johnny Cipher` + level badge `4` | `The Spider` + badge `1` | Identity differs by profile (expected). Layout identical. |
| Pause modal | **No steam evidence** — steam run never pauses (truncated) | 4-button modal `RESUME/SETTINGS/RETURN TO THIEF'S DEN/QUIT TO DESKTOP` + `[ESC] RESUME` over blurred/dimmed world (PCKF29) | Modal structure kept (matches KF30 contract in T05 H12–H16). |
| Pause footer | No steam evidence | `1.5.148559 Novice 2752755…` — last glyphs clipped at bottom edge (PCKF29) | **FIXED layout only**: label raised `-30`→`-38`, min size `(640,24)`, `clip_text=false`, wrap off (`hud.gd:2616-2620`). String function untouched (pinned by `run_tests.gd:5115`: `"1.5.148559   Novice   424242"`). |

## 3. Fixes applied (all `game/src/ui/hud.gd`, 7 hunks)

1. `3417` + `2678` — objective header: `%s [%d/%d]` → `%s[%d/%d]`
   (steam `[0/3]` no-space; matches free-play branch `:3389` and e2e `tier4:420`).
2. `1502`, `1611-1612` — `TopLeftStack`/obj_lbl widened to 480 px + `AUTOWRAP_WORD_SMART`
   (unclips long `Mission: …[d/t]  (MM:SS)` headers; PCKF15 `(0/1)` class).
3. `3846-3848` — stamina bar + bg hidden at full (`st_frac < 0.999`), mirroring the
   HP rule; kills the PCKF15 full-width cyan line. No test asserts stam visibility.
4. `2616-2620` — pause footer geometry: `(16,-38)`, min `(640,24)`, no clip, no wrap
   (unclips `…2752755…` descenders in PCKF29). Footer *string* unchanged (test-pinned).
5. `1885` — hotbar anchor `330→380` px / min `310→360` px so the
   `TAB MAP MMB [HOLD] PING MENU` row cannot clip (T1-14-A `x<500` unaffected).

## 4. Report-back

- **Files changed:** `game/src/ui/hud.gd` only (7 hunks, +20/−7).
  (Working tree also shows other lanes' concurrent edits —
  `game/src/player/thief_character.gd` (Lane 8), `game/src/ui/contract_table_ui.gd` —
  not mine, not touched.)
- **Regen needed?** No. No generated data, producers, or gate JSON touched.
- **Commit/push/branch:** none (per lane rules).
- **Live verification:** NOT run — Godot execution forbidden in this lane;
  correctness argued from frame evidence + cited locking tests.

## 5. Open questions (need another lane or a future capture)

1. **KF11 full-bar cause:** no damage event is visible 01:12→01:20, yet the bar is
   shown FULL. Current read: sub-1 % fall chip from the rooftop drop. A
   damage-event lane (player/health) could confirm via `health` trace; HUD-side
   the hide-rule already matches either way.
2. **Red-fill edge fringe (PCKF15 green-left/yellow-tip):** `STRETCH_SCALE` squash
   while `size.x` tracks HP. Proper fix = fixed-size fill + shrinking clip rect,
   but that contradicts 3 test suites (§1) — needs a test-contract renegotiation,
   out of lane scope; untouched.
3. **Timer-in-main-phase:** steam shows no objective timer, but the run never hits
   endgame and W7E pins the countdown — kept. A full-mission steam capture with a
   visible door-collapse timer would settle placement/format.
4. **Pause modal vs steam:** zero steam pause frames exist in this clip pair, so
   the modal itself is verified only against the KF30/T05 contract, not UE 5.5.
