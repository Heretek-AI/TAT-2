# Agent 099 — footage-only parity audit, 32:00–37:36 (end)

Source: `STEAM Full Mission 2026-12-03 18-33-13.mp4` (2255.75 s, 3840×2160@60).
Frames: `/tmp/opencode/parity-audit/agent_099/f_0001.jpg…f_0112.jpg` (1 per 3 s from 32:00;
frame N = 32:00 + (N−1)×3 s) + `contact.jpg`. No audio analysis (no whisper available).
Port cross-check is by theme file:line only; all inferences from frames alone are
marked `STILL_UNVERIFIED`.

## Timeline (finale / extraction / end state)

- **32:00 (f_0001)** — Pre-Effigy: HUD `Mission: Steal Warburg Effigy`, £1,355,
  diamond objective marker top-centre, `Guildhall Key` + `Vault Key` held,
  teammate card “Johnny Cipher” (Lv4) top-right. Warburg bust on pedestal ahead.
- **~33:27–33:42 (f_0030, f_0035)** — Cellar/vault looting: `CRANK` prompt,
  opened chest containing a glowing **cheese wheel** (`[HOLD] TAKE CHEESE WHEEL`)
  — a visible humor-prop quirk in shipped loot tables.
- **~33:57 (f_0040)** — **Johnny Cipher took the Warburg Effigy!** broadcast +
  `Quest objective is complete! (for now)`; HUD flips to
  `Find the exit and escape with your loot!` + red `2ND FLOOR EXIT 19:58`
  (⇒ 20:00 countdown started at the take). Haul display jumps £1,355 → £4,855
  (exact make-up STILL_UNVERIFIED from frames).
- **34:27–34:57 (f_0050, f_0060)** — Still £4,855; purple portal glow visible
  ahead through a doorway at 19:28; player routes through cellar at 18:58,
  diamond (Effigy) marker still tracked top-right.
- **~35:27 (f_0070)** — **Knockout/respawn event**: broadcasts
  `Johnny Cipher was knocked out by the guards` + `Johnny Cipher has respawned`;
  HUD haul now **£0**, objective line reverts to `Mission: Steal Warburg Effigy`
  while `An exit has opened. Get out while you can!` + `2ND FLOOR EXIT 18:28`
  persist; a purple flame-wall exit gate is now open between the two busts.
  Cause of the £0/reset (this player downed, haul dropped, respawn reset)
  is STILL_UNVERIFIED from stills.
- **~35:57 (f_0080)** — Player looting again at £100 (`[HOLD] TAKE CHALICE`),
  17:58 on the exit timer; both objective lines co-present (quirk, see below).
- **~36:27 (f_0090)** — £2,845, 17:28; guard silhouette washed out inside smoke
  with `[HOLD] TAKEDOWN` prompt — guard readability in smoke is poor (visible
  shipped quirk/error); health bar partially depleted.
- **~36:57–37:03 (f_0100)** — £2,845, 16:58; player inside/passing the purple
  portal wall (full-screen violet slit); `Vault Key` no longer listed
  (use/consumption STILL_UNVERIFIED).
- **~37:06 (f_0103)** — Page 1 first frame: `MISSION SUCCESS!` over blurred Den,
  `Total Haul: £0 / Your Total Assets: £0` — a transient zero frame before the
  count-up settles (visible shipped quirk; see cross-check).
- **~37:15 (f_0106)** — Page 1 settled: `MISSION — You got out with the Warburg
  Effigy! +£1,000`; `CONTRACT — Contract Inactive`; `ILL-GOTTEN GAINS — Cash in
  Hand £2,845 / Stashed Cash £790`; `Total Haul: £4,635` (= 1000+2845+790 ✓);
  `Your Total Assets: £25,910`; `[A] CONTINUE`.
- **~37:27 (f_0110)** — Page 2 `XP BREAKDOWN`: Level 4, 244/500 bar; left column
  Getaway Successful 100, Mission Successful 20, No Contract 0, Difficulty
  Multiplier 0; right column Major Loot 12, Minor Loot 18, Matchmaking Bonus 0,
  Co-op Bonus 0. Inapplicable rows show 0 (not blank) at 854p — blank-vs-0
  STILL_UNVERIFIED at this resolution.
- **~37:33–37:36 end (f_0112)** — Player opens pause over the XP page
  (`RESUME / SETTINGS / RETURN TO MAIN MENU / QUIT TO DESKTOP`); video ends
  there. **Den return is NOT shown in this window** — end state is “paused on
  XP breakdown page”, no Continue/return transition captured.

## Visible errors / quirks (shipped footage)

1. §35:27 objective lines contradict: `Mission: Steal Warburg Effigy` reappears
   after the Effigy was taken, alongside the open-exit line. STILL_UNVERIFIED
   whether this is a respawn-local objective reset or a spectate-HUD artifact.
2. §35:27 haul £4,855 → £0 across the knockout/respawn broadcasts (carried haul
   lost, stashed kept is the port’s reading — inference STILL_UNVERIFIED here).
3. §37:06 post-match Page 1 renders a £0/£0 frame before counting up.
4. §36:27 guard inside smoke is a near-invisible pale silhouette under the
   takedown prompt.
5. Cheese-wheel loot prop in a vault chest (§33:42) — shipped humor loot.

## Port cross-check (theme file:line)

- Flow contract matches `GOALS.md:87-88` (Effigy +£2,500 & toast, 20:00 red
  `2ND FLOOR EXIT`, +£1,000 at extraction, portal → spectate → LOADING →
  Page 1 `MISSION SUCCESS!` → Page 2 `XP BREAKDOWN` → Den, idempotent payouts).
  Footage confirms every element except LOADING/spectate/Den-return, which fall
  outside the captured window or between 3 s frames (STILL_UNVERIFIED here).
- Countdown derivation: `game/src/missions/mission_controller.gd:1578-1584`
  (1200 s ladder at default difficulty; KF098 reads 19:57, footage 19:58 ✓).
- Escape → spectate handoff: `mission_controller.gd:7356-7369,7419-7450`;
  gate/spectate seam `game/src/interact/escape_gate.gd:23,327-391` (portal
  shader + `Port-only` spectate glue, honestly labelled).
- Knockout payout axis: `mission_controller.gd:355,7475` (“stashed kept,
  carried lost”) — consistent with the §35:27 £4,855→£0 then re-loot to £2,845.
- Post-match Page 1/2: `game/src/ui/post_match_ui.gd:253,297,375,465-475`
  (success header, page split, XP BREAKDOWN button); haul composition
  `post_match_ui.gd:511-514,540-548` (Cash in Hand + Stashed + Mission Bonus =
  footage £2,845+£790+£1,000=£4,635 ✓); XP rows `post_match_ui.gd:800-873`;
  animated level bar `post_match_ui.gd:168,611-650` (the footage’s £0 transient
  at §37:06 is a rack-up-then-count quirk — port animates the bar; whether the
  port reproduces the one-frame £0 haul flash is STILL_UNVERIFIED).
- Contract axis: footage `Contract Inactive` + XP `No Contract 0` matches the
  separate-axis reading at `mission_controller.gd:7356` (campaign credit gated
  on mission success, contract independent).

## Not verified

Audio/VO, exact £ arithmetic at the Effigy take, respawn-haul-loss cause,
spectate/LOADING/Den-return transitions, and 0-vs-blank XP cells (resolution).
No r2/Ghidra used, per brief.
