# Agent 095 — Footage 16:00–20:00: alarms / combat / escape pressure

Source: `STEAM Full Mission 2026-12-03 18-33-13.mp4` (3840×2160, 2255.75 s).
Frames: 1 fps, 240 frames, `/tmp/opencode/parity-audit/agent_095/f_0001.jpg`–`f_0240.jpg`
(`f_0001`≈16:00, `f_0100`≈17:39, `f_0150`≈18:29, `f_0240`≈19:59). Visual only; no audio reviewed.
No r2/Ghidra used. Port cross-checks by theme file:line.

Headline: **no escape/endgame occurs in this window.** Mission text reads
"Steal Warburg Effigy" throughout (16:00–20:00); loot counter rises 45 → 420 (~17:49) →
645 (~19:00) → 745 (~19:30). Pressure is stealth + security-device avoidance + one
takedown initiation at the window's end, not extraction.

## Timeline (frame-cited)

- **16:00–16:24** (`f_0001`–`f_0025`): purple-lit interior, player holds crank tool
  ("[HOLD] CRANK RT / LAUNCH RT"), looks up at ceiling light. No guards visible.
- **16:40–17:15** (`f_0050`–`f_0075`): crouched behind chair/desk in office (gramophone,
  book stacks); "[HOLD] CRANK" tool in hand. Hiding, not fighting.
- **17:40–17:49** (`f_0100`, `f_0110`): lockbox "PICK LOCK — Lock Level 0" prompt;
  "Guildhall Key" appears bottom-left and persists to 20:00. Chest opens (trophy icon).
- **18:09–18:40** (`f_0130`, `f_0140`, `f_0150`, `f_0160`): filing-cabinet corridor.
  A horizontal white security beam with a red emitter ball spans the corridor; player
  stays behind cabinets. At ~18:40 (`f_0160`) a red twin-light device is visible on the
  far wall and red guard silhouettes show through walls (crystal/fairy tool equipped,
  "[HOLD] CRANK/LAUNCH" replaced — X-ray/OSE-style view `STILL_UNVERIFIED` as to mode name).
- **19:00–19:10** (`f_0180`–`f_0190`): near-black frames (~19:00, under-desk/cabinet
  interior `STILL_UNVERIFIED`); cabinet "CLOSE" prompt at 19:06 (`f_0186`) — player was
  inside a hideable cabinet. At 19:10 (`f_0190`) a **downed guard lies prone** in blue
  uniform at the office right edge; a wall device (drone/turret `STILL_UNVERIFIED`)
  hangs above him. How he was downed is not in sampled frames: prior takedown
  `STILL_UNVERIFIED`.
- **19:30** (`f_0210`): gated vault doorway, bottle tool held ("DROP LT / [HOLD] AIM RT").
- **19:40–19:57** (`f_0220`, `f_0230`, `f_0233`, `f_0236`, `f_0238`): an alerted guard
  (red through-wall silhouette, small "!" suspicion glyph above head) investigates
  behind/around the filing cabinets; the security beam crosses the corridor again
  (19:55). At 19:50 a green house-shaped glyph floats mid-frame (`f_0230`) — ward/hide
  marker seen through geometry `STILL_UNVERIFIED`. At 19:57 (`f_0238`) the guard is
  crouched with his back to the player between cabinets.
- **20:00** (`f_0240`): **"[HOLD] TAKEDOWN"** prompt, sub-text "Already Have Key";
  camera is inside the guard's red-lit body/arm as the grab begins. Window ends mid-takedown.

## Alarms / security devices

- Beam present and avoided, never visibly tripped in sampled frames: corridor beam at
  18:09, 18:19, 19:55 (`f_0130`, `f_0140`, `f_0236`). Whether it trips between 1 fps
  samples is `STILL_UNVERIFIED`; no alarm state, guard rush, or HUD alarm banner is
  visible in any sampled frame, and the player is never shown fleeing a raised alarm.
- Port beam exists with authored repeat/crouch logic: `game/src/devices/security_beam.gd:2`
  (BP_Detector_LightBeam_C), `:23-28` (re-fires after trigger+reset; body segment
  1.78 m standing / 1.0 m crouched), `:48-49` (trigger 0.5 s, reset 0.2 s fallback).
  Footage is consistent with a crouched player passing near/around the beam line.
- Red wall device at 18:40 (`f_0160`) `STILL_UNVERIFIED` identity (alarm eye vs turret
  lamp). Port alarm eye: `game/src/devices/alarm_eye.gd:8-15` (2.0 s base delay ×
  difficulty, 10 s stim repeat while sight held), `:40` (25 m Heavy security-alarm stim).
  No alarm-eye sweep or crimson alarm wash is identifiable in this window's frames.
- Green house glyph 19:50 (`f_0230`): port ward idle colour is green
  (`game/src/devices/ward_zone.gd:44-49`, idle #7DFFB2) and wards are hold-activated
  (`:11-16`); glyph-through-wall rendering is OSE `STILL_UNVERIFIED`. The player does
  not raise a ward in this window.
- Noise-alarm traps: none visible. Port: `game/src/devices/noise_alarm.gd:7-14`
  (15 m Heavy hearing stim; counted-drop diagnostic when unheard).

## Combat

- **No guard melee lands in this window.** The only combat beat is player-initiated:
  guard investigates (19:40–19:57, "!" glyph, crouch at `f_0238`), player moves behind
  him, "[HOLD] TAKEDOWN" at 20:00 (`f_0240`). Hold-to-takedown (not tap) is explicit.
- Downed guard at 19:10 (`f_0190`) is the window's only incapacitation result; no revive
  attempt is seen. Port downed/revive: `game/src/ai/guard_ai.gd:1640-1651` (ally revive
  hold 5.0 s), `:2364-2418` (downed-body scan + witness reaction);
  `game/src/ai/reaction_roles.gd:77-88` (downed-body stim retention marked
  `STILL_UNVERIFIED` in port). Footage neither confirms nor contradicts revive timing.
- Port takedown-victim animation is a **known gap vs this footage**: shipped game plays a
  synced first-person grab at 20:00, while port `game/src/ai/guard_ai.gd:1159-1167`
  (`play_takedown_vic`) warns "real anims unavailable … knockdown loop owns KO" and no-ops.
- Guard melee combos themselves are unevidenced here; port limits are honestly marked:
  `game/src/ai/guard_combat.gd:20-29` (3 identical "L L" Light rows only; row selection
  `STILL_UNVERIFIED`). Takedown hearing stim exists in port data model:
  `game/src/ai/hearing_data.gd:63,80` — the 20:00 grab's own noise emission is
  `STILL_UNVERIFIED` from frames alone (window ends on the prompt).
- Player health: the top-left bar's red fill shrinks from ~half (16:00) to a sliver
  (~17:49) and stays empty while the player keeps acting to 20:00 — it cannot be plain
  health (player never downs, no revive/death). Most likely a charge/meter:
  `STILL_UNVERIFIED`. Bottom-centre orb flips dark-purple ↔ cream with tool/state
  (`f_0001` dark w/ crank, `f_0100` cream empty-handed, `f_0150` cream w/ crystal):
  meaning `STILL_UNVERIFIED`.

## Escape pressure

- **Absent in-window, and port agrees**: no endgame timer, escape-door glow, or extraction
  prompt appears 16:00–20:00; the objective remains the effigy theft. Port
  `game/src/interact/escape_gate.gd:402-422` gates extraction on endgame phase +
  objectives complete + summoned gate (240 s open, `:30`), so nothing in this footage
  strain-tests the gate. Pressure here is detection/combat pressure en route to the
  objective, not a countdown escape. Any "escape pressure" reading of 16:00–20:00 is
  `STILL_UNVERIFIED`/negative evidence only.

## Visible errors / quirks (shipped build, frame-cited)

1. **20:00 takedown camera clipping** (`f_0240`): guard mesh fills the frame in
   overexposed red, geometry slicing through the view during the sync grab start.
2. **Through-wall silhouette fragmentation** (`f_0175` red blobs inside cabinet glass;
   `f_0236` guard body clipped by cabinet edge): OSE-style render-through tears at
   occluder boundaries.
3. **Near-black dwell** (~19:00, `f_0180`): seconds of almost fully black frame while
   emerging from cabinet/under-desk space — legibility quirk.
4. **Loot visible through closed cabinet** (`f_0125`): purse highlight renders through
   the glass cabinet door before opening.
5. **Top-left meter never refills** (16:00→20:00): reads as a drained/depleted UI meter
   with no recovery feedback in-window; semantics `STILL_UNVERIFIED` (see Combat).
6. FPS overlay fluctuates ~52–80 across frames — recording/machine variance, not counted
   as a shipped-build defect.

## Not verified

Alarm tripped/not-tripped between 1 fps samples; identity of red wall device (18:40) and
wall device above downed guard (19:10); cause of the 19:10 downed guard; top-left/bottom-
centre HUD meter semantics; green house glyph = ward marker; takedown outcome/noise
(window ends at prompt). All `STILL_UNVERIFIED` above. No build/test claims made.
