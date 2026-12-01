# TAT-2 #103: VO KO-gloat wiring (288 → 307 of 645)

## Claim check (still valid at `dd1f193`)

- `game/data/generated/audio_wwise.json`: `counts.vo_events == 645`,
  `vo.lines == 645` across 76 `(speaker, verb, state)` triples and 7 speakers
  (Enforcer1 389, Hauntstable1 222, Enforcer1_HauntstableDSP 19, Player 10,
  TalkingLoot01 3, FairyTristan 1, InsultFairy 1). Exactly one zero-media line
  (`Play_VO_Enforcer1_0_Silent_Empty_01`).
- Open recount resolved: an independent Python recount of
  `VoDirector.mapped_events()` over the shipped JSON gives **288 mapped /
  357 unmapped, 0 zero-media in mapped** — the suite's figure is accurate.
- Subtitles stay parsed-not-authored: no dialogue text exists in the extraction
  (localisation keys are GUIDs). `vo_subtitle()` returns a functional
  `speaker · verb · state` label, documented as such in `audio_wwise.gd`,
  `audio_manager.gd`, and the JSON `warnings`; no UI presents it as speech.
- Zero-media refusal stays: director reason `zero_media` + `AudioManager`
  pre-clip refusal (VO6.x). No invented join.

## What changed (+19 audible lines, 288 → 307)

The only unmapped row with an existing owning path, no double-bark and no
invented timing is `ThiefObserved/ChasingThiefKnockOutThief` (19 lines:
Enforcer1 10 + Hauntstable1 9, all `media_count == 1`, all 19 clips on disk).
Every other row still needs a missing subsystem (ambient chatter, private
zones, object-state/broken-object observation, smoke, InsultFairy, DSP
speaker) or would double-bark / invent timing (NoiseHeard variants, RevivedByAlly,
AboutToWakeUp, SlippingLosingBalance) — see phase3-audio §4.3, unchanged.

- `vo_director.gd`: new `GUARD_BEAT_CUES.knocked_out_thief` row
  (`ThiefObserved/ChasingThiefKnockOutThief`, priority 55, cooldown 30 s).
- `thief_character.gd`: records `last_damage_source` in `take_damage()`.
- `guard_ai.gd`: melee now passes `"melee"`; new public `vo_speaker()` (one
  derivation; the two existing call sites use it) and `is_hunting()`
  (ALERTED/COMBAT/SEARCH).
- `mission_controller.gd`: `_on_player_downed()` plays
  `play_vo_guard_beat("knocked_out_thief", <nearest hunting guard speaker>)`
  **only** for guard-caused damage (`GUARD_DAMAGE_SOURCES = ["melee",
  "guard_ranged"]`). Fall/device/environmental downings and a downing with
  nobody hunting stay silent — a labelled PORT_DECISION, no invented
  attribution, no borrowing (both speakers recorded the triple).
- `test_vo_director.gd`: VO4.8 (both speakers resolve), VO4.9 (unknown speaker
  refused), VO4.10 (30 s cooldown), VO4.7 census 307/338, VO7.6 runtime
  Hauntstable1 gloat. 60 → **64 checks**, fails 0 (ratchet floor is `>=` 60,
  so the floor still holds).

## Not touched (out of scope per #103 contract)

Wwise plane (#101), gramophone (#104), lantern (#114), turret cues (#121).
The callerless event cues (`loot_dropped`, `opening_vault`, `new_objective`,
`poi_entered`, `reviving_teammate`, `pickup_loot_mission/story`,
`main_quest_intro`) stay mapped-but-callerless: no honest trigger exists
(no drop action, no new-objective hook, no vault-open path, single player,
minor/major tiers only, fairy intro already pinned).

## Remaining gap (honest)

338/645 unwired, all partitioned in phase3-audio §4.3. Raising further needs
new owning subsystems (ambient chatter scheduler, private-zone trespass,
guard object-state observation, smoke exposure), each a behaviour decision
for its owner — not this wave.

## Gates (this wave only, per contract)

- VO suite: `VO_DIRECTOR_SUMMARY: fails=0 checks=64` (flock, headless)
- `make audit`: exit 0
- No full gates; final-log refresh rides the next full run.
