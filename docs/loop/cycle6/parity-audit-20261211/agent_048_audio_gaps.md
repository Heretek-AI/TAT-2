# Agent 048 — Missing/placeholder audio assets and silent paths

Scope: census referenced-vs-present Wwise events/clips, authored-silent events,
and every port code path that ends in silence. Sources: `game/data/generated/
audio_events.json` + `audio_library.json` + `audio_wwise.json` (all gitignored
producer output, present in this tree), `extracted/audio-meta/Audio/Events/**`
dumps, `game/src/core/audio_manager.gd` (3823 lines), `audio_wwise.gd`,
`vo_director.gd`, `game/data/expansion/audio_mix.json`, `docs/PLUGIN_AUDIT.md`
Wwise rows, and the shipped footage (ffmpeg volumedetect probes). No r2 run was
needed — the bank/JSON census is complete without it; nothing below rests on a
native address. No Ghidra, no `aaa`, no `-w`.

## Census (verified this session)

| Layer | Count | Source |
|---|---:|---|
| AkAudioEvent dumps under `extracted/audio-meta/Audio/Events/` | 1,298 files (1,296 events + 2 `AkSwitchValue`) | `audio_events.json:evidence` |
| Named events with ≥1 media entry | 1,205 | `audio_events.json:counts.events_with_media` |
| Named events with zero media (authored-silent set) | 91 (see §1) | join of the same file |
| Media entries total / resolved | 5,868 / 5,862 | `counts` |
| Unresolved media entries | 6, all `plugin_media` (convolution IRs, §2) | `counts.media_entries_unresolved_by_reason` |
| DISTINCT event media ids / resolved clips | 4,303 / 4,299 distinct clip paths | producer counts + recomputed join |
| Decoded library clips | 5,018 (39,222.2 s, 581.5 MB, 0 failed) | `audio_library.json:counts` |
| Library clips present on disk (`game/assets/ue/audio/wwise/*.ogg`) | **5,018 / 5,018** | recomputed `os.path.exists` over every `res_path` |
| Event clip paths not in library | 0 | recomputed set difference |
| Library clips referenced by no named event | 719 (5,692.0 s; 9 longer than 60 s) | recomputed set difference — see §6 |
| Bank events total / named / unnamed (id-only) | 3,544 / 1,296 / 2,248 | `audio_wwise.json` |
| Bank WEM entries | 5,050 = 5,018 RIFF + 32 PLUG (plugin); 51 streaming (all also decoded? no — streaming hashes with clip: 51, per evidence) | `audio_events.json:evidence` |
| Quoted `Play_/Stop_/…` event names in `game/src` | 83 distinct (89 hits); 81 exist in the index | recomputed grep |
| `(event, DebugName)` pins in `audio_manager.gd` | 52 event refs; **0 missing, 0 no-media** | recomputed against the index |
| Gameplay tags (`audio_events.json:tags`) | 9 / 9 `verified` | producer output |
| Synthesized/placeholder audio files in `game/` | **0 `.wav`, 0 non-wwise `.ogg`** | recomputed `rglob` |

Headline: **no decoded clip is missing, and no placeholder/synthesized fallback
exists in the shipped port tree.** The nine synthesized WAVs were deleted in
Sprint Wave-3 W1 (`audio_manager.gd:17-21,58-61`; `tools/extract_audio.py:331-343`
also prunes stale synth files on extraction). Media whose *shipped* DebugName
contains `TEMP` (e.g. the verified blackjack pin
`Equipment_Blackjack_Impact_Generic_TEMP_06.wav`, JawTrap TEMP_*) are
shipped-authored assets, not port placeholders.

Two of the 83 quoted src names are not events, both benign and documented:
`Play_Mus_` is the literal prefix guard in `play_music_event`
(`audio_manager.gd:1580`), and `Play_Exertion_Brawling_Damage_Shocked` is a GLB
montage-notify payload with no Wwise event (`thief_character.gd:243-254`); the
playable `Play_Player_VO_Exertion_Brawling_Damage_Shocked` resolves 21 media.

## 1. Authored-silent events (shipped silence, not extraction loss)

91 named events carry `Media: []`, `bContainsMedia: false`, duration 0 in both
the UE dump and the bank graph (`audio_wwise.json` events[].media_count = 0).
Breakdown: **13 `Play_*`, 71 `Stop_*`, 7 other** (`Mute_Music`, `UnMute_Music`,
`MuteVO_Enemy`, `UnMuteVO_Enemy`, `Eqp_Potion_Hp_Normal_Use`,
`Eqp_SmokeBomb_Alive_Loop_Stop`, `VO_EnemyGuard_Generic_All_Stop`). The 71
`Stop_*` + mute/unmute events are action-only bank events — silence is their
correct behaviour; the port executes them via bank Stop actions
(`audio_manager.gd:1606-1616,3417-3456`), never by playing media.

The 13 zero-media `Play_*` events (dump-verified empty, e.g.
`extracted/audio-meta/Audio/Events/Ability/Firefly/Play_Ability_Firefly_Charge.json`
`Media: []`, `MaximumDuration: 0.0`):

`Play_Ability_Firefly_Charge`, `Play_Ability_Firefly_Loop`,
`Play_Ability_Dash_Cast`, `Play_Ability_Drift_Cast` (bank `is_infinite: true`
yet duration 0), `Play_Ability_Drift_End`, `Play_Character_isInSmoke`,
`Play_Local_Character_isFalling`, `Play_Player_Sprinting_OnStepDuck`,
`Play_Amb_BeautifulCorner_Interior_Main`,
`Play_Env_Prop_Dyn_AirShip_StartTakeoff`, `Play_Prop_Alarm_Guard_Resetting`,
`Play_PickpocketingTool_Fairy_Idle_Loop`, and
`Play_VO_Enforcer1_0_Silent_Empty_01` (explicitly authored silence; the VO
director refuses it by design, `vo_director.gd:39`, `audio_wwise.gd:880-885`).

These are stubs shipped in the UE build itself (authored events whose bank
payloads were never filled). The port correctly loads zero clips for them
(`audio_manager.gd:2382-2383` only registers non-empty clip lists) and
`fire_event` refuses with a counted miss (`:3430-3432`). Only consequence to
note: `Play_Amb_BeautifulCorner_Interior_Main` is one of the 8 room beds on
`BeautifulCorner_Startscreen_P`, so that interior bed is silent in the shipped
build too — parity, not a port gap. Whether the other 12 were ever audible in
any shipped screen is **STILL_UNVERIFIED** (no in-game trigger evidence in this
audit); none is quoted as a playable cue in `game/src` except the VO-silence
documentation hits.

## 2. The 6 unresolved media entries — convolution IRs only

All 6 are `AkConvolutionReverbFX` impulse media (`status: NOT_EXTRACTED`,
`unresolved_reason: plugin_media`), on 5 events:
`Play_Amb_BeautifulCorner_Exterior_WindowLife`,
`Play_Mus_Source_WindowLife_Random_Playlist_All`,
`Play_Prop_Radio_AbbotsfordPark_NewsBroadcast_Long_Loop`, and the three
`Play_Vhcl_Train_Monorail_*` events (shared media id 849303511). Every one of
those events keeps its real voice media resolved — only the IR leg is missing,
so the events still play, dry. The runtime warns by name instead of dropping
silently (`audio_manager.gd:2362-2369`).

Broader reverb picture: all 16 authored `VERB_*` aux buses name BOOM IR files
but **none has an extracted `ir_source_id`**; all 38 `AkConvolutionReverbFX`
sharesets point at PLUG-chunk media the producer does not decode (32 plugin
WEMs in the bank). The port therefore builds no convolution and invents no
placeholder reverb (`audio_wwise.gd:19-22,123,304-305,351-361`:
`"convolution": "unavailable:<ir_name>"`, `placeholder_reverb_invented: false`).
Honest, but it is a real audible delta vs the shipped build: every interior/
exterior send in the port is dry. **STILL_UNVERIFIED** whether Godot's
`AudioEffectReverb` seeded from the authored decay times (4 reverb assignments
carry decays, e.g. 8.0 s) was ever considered acceptable — the code explicitly
refuses that substitution.

## 3. Port silent paths that ARE gaps (clips exist, playback refuses)

### 3a. `_resolve_pin` empty-sub refusal kills 3 named cues (verified silent)

`_resolve_pin` (`audio_manager.gd:2391-2415`) returns `""` for an empty media
sub unless the event has **exactly one** resolvable clip (REAP-AUDIO C-19).
Three `CUE_PINS` use an empty sub on multi-media events, so
`_register_named` never seats them and `play_cue` refuses:

- `vistara_equip` → `Play_VistaraDiamond_Equip_Ready` (3 media) — caller
  `thief_character.gd:2717` fires `play_cue("vistara_equip", …)` on equip: **silent**.
- `candelabra_on` / `candelabra_off` → `Play_Prop_Interact_Candleabra_On/_Off`
  (3 media each) — caller `den_candelabra_area.gd:83-94` toggles Den
  candelabra: **silent on both directions**.

The in-code comments (`audio_manager.gd:243-246,261-263`) claim these "play the
event's first resolvable clip" — that is **stale/false against the current
resolver**; the clips exist (3 resolved media each in `audio_events.json`) but
no code path reaches them (`fire_event` would play all variants, but no caller
fires these events by name). Fix direction (not applied, read-only audit):
name an explicit DebugName variant per pin, or fire the authored event by name.

The same empty-sub pattern in `BED_PINS` (`rain` 3 media, `den` 5, `wind`/
`wind_prep` 15) does **not** silence the beds, because `start_bed` resolves via
`_bed_stream` (`:2848-2879`), which takes the first matching clip — but then
`has_real_clip(bed)` reports false for a bed that is in fact playing (the pin
registration at `:2465-2469` used `_resolve_pin`). Only `roomtone`/`guildhall`
(`Play_Amb_Int_RoomTone_A`, exactly 1 medium) register as real. Cosmetic for
audibility, wrong for QA reporting. Callers of the affected beds are live:
`mission_controller.gd:3449` (`start_bed("wind")`), `mission_prep_ui.gd:289`
(`wind_prep`).

### 3b. Music kinds authored but UNSTARTED (clips present, never fired)

`MUSIC_KIND_UNSTARTED` (`audio_manager.gd:321-330`) parks 8 kinds —
`character_select`, `guard_search`, `quest_complete`, `escape_riser`,
`mission`, `tutorial`, `tutorial_intro`, `end_match_1m` — and
`audio_mix.json:music.mission_music.enabled` is `false`. All resolve media
(e.g. `Play_Mus_TVT_Match_Generic_Mission_MX` 35 media, guard-search 6). The
188-segment / 235-track MusicSegment graph in the bank is never realised:
`_start_music_event` plays **one first-media clip looped**
(`_bed_stream(ev,"")`, `:1972`), which for stem-based events is a stem alone —
`Play_Mus_GuardAlerted_Generic_01` media[0] is
`…_Stem_drum_tops_02.wav`. (Title is the lucky exception: media[0] is the
118.6 s full `Mus_MP_TVT_MainTitles_Extended_01v3.wav` mix.) So even the kinds
that *do* start (`title` via overlay, `endgame`/`guard_alerted` via owners)
risk stem-only playback. **STILL_UNVERIFIED** per kind which media is the true
mixed segment head; the bank track/segment join exists in `audio_wwise.json`
(`music.segments/tracks`) but no runtime consumer reads it.

### 3c. Room-bed swap refused on 5 of 7 mapped scenes (`blocked:geometry`)

`play_bed_scene` (`:3147-3154`) refuses the base room bed when a map authors
more than one bed and no inside-volume test exists: OldManor_Audio 107 beds,
OldManor_Audio_Ext 11, Guildhall_Audio 6, BeautifulCorner 8, FTUE 2. Placed
emitters (90) still start; the per-room base bed never swaps
(`mix_state().bed_step == "blocked:geometry"`, `:2102`). Single-bed scenes
(ThievesDen, Guildhall_POI_Audio) do play their bed. This is the largest
audible-vs-footage gap in mission maps (see §5).

### 3d. Occlusion is a 0 dB / 0 Hz sentinel

`occlusion_gain_db`/`occlusion_cutoff_hz` always return the no-occlusion
sentinel (`:1423-1434`, STILL_UNVERIFIED), and all 31 shipped
transmission-loss rows are 1.0 — so port audio is heard through walls at full
level where the shipped build applies Wwise geometry occlusion. Honest refusal
to invent values, but a real spatial-audio gap (owned with agents 024/047).

### 3e. Counted refusals by design (not gaps, listed for completeness)

`Mute_*/UnMute_*` in `fire_event` refuse (`:3425-3427`); unknown `Play_*` UI
cues refuse instead of substituting `ui_click` (`:2746-2747,2779-2781`, the old
silent wrong-clip path is cut); countdown-tick refusal never falls back to a
click (`:2792-2797`); voice stealing past `MAX_VOICES=16` is counted + warned,
not the old silent drop (`:358-364`); loading silence is authored digital zero
(`:3009-3042`, AU1-03). All degrade loudly via counters/`_degraded_reason`.

### 3f. Fresh-clone silence (the biggest silent path operationally)

Every input to the audio runtime is gitignored producer output
(`.gitignore:5-6`: `game/assets/`, `game/data/generated/` — verified with
`git check-ignore`; `git ls-files` shows none tracked). A fresh clone without
running the normalize/convert pipeline boots with **zero clips**: tags seat
empty (`:529-530`), `_load_events`/`_load_real_clips` return early, and every
cue refuses (reported via `mix_state()`, never faked). Correct failure mode,
but any "port is silent" report on a fresh tree is this path first.

## 4. VO / dialogue silent paths

645 authored VO lines across 7 speakers all resolve media except the one
authored-silence line (§1). The VO director is a pure selector with documented
STILL_UNVERIFIED cue→line mapping (`vo_director.gd:16,23`); the
knowledge-conditional layer (8 `VOLC_*` assets) is unconsumed (PLUGIN_AUDIT
OSEVoiceLineKnowledge row, recheck consistent). Subtitles are functional
descriptors — the extraction carries no dialogue text — so VO is audible but
never transcribed speech. Silent-path risk here is selection, not assets.

## 5. Footage comparison (shipped build, AAC 48 kHz stereo, 2255.75 s)

8-second `volumedetect` probes (mean/max dBFS):

| t (s) | mean | max |
|---:|---:|---:|
| 5 | −36.2 | −15.6 |
| 60 | −52.4 | −28.6 |
| 180 | **−83.3** | **−68.0** |
| 300 | −48.0 | −26.9 |
| 600 | −51.9 | −33.8 |
| 900 | −52.4 | −26.2 |
| 1200 | −48.3 | −23.1 |
| 1500 | −46.0 | −22.8 |
| 1800 | −55.1 | −29.5 |
| 2100 | −41.2 | −20.0 |

The shipped build is audibly active at every sampled point (menu at 5 s is the
loudest window; mission/play windows hold −46…−55 dB mean with peaks above
−23 dB) with one near-silent 8 s window at ≈180 s (03:00) — consistent with a
loading screen draw (which screen exactly is **STILL_UNVERIFIED**; not probed
frame-by-frame). The port's §3 gaps would each be audible-as-missing against
this reference: no mission music bed (§3b vs continuous shipped levels at
300–1800 s), no OldManor/Guildhall base room bed (§3c), dry-no-reverb sends
(§2), and silent candelabra/vistara equip cues (§3a). Conversely the port's
authored-silent 13 `Play_*` events (§1) predict silence the shipped build also
has *if* those events are ever triggered — footage cannot confirm their trigger
points, so that remains unverified rather than claimed either way.

Intro cutscene: `Play_TAT_IntroCutscene_Animatic_FullAudioMix` resolves its
single media — but note the separate Electra/movie playback disposition
(PLUGIN_AUDIT ElectraPlayer row): the audio clip exists, the video consumer is
the blocked piece, out of this agent's scope.

## 6. The 719 unreferenced library clips

719 decoded clips (14% of the library, 5,692 s) are referenced by no named UE
event dump. Expected benign sources: music segment/track media, switch/blend
containers, and the 2,248 unnamed bank events (id-only, narrated in
`audio_events.json:evidence.bank_events_unnamed_note`). I did not join all 719
against the bank's 4,844 distinct data voices, so "every orphan is legitimately
container/segment-owned" is **STILL_UNVERIFIED** — but none is *missing*; the
risk direction is unreachable-but-present, which pairs with §3b (music graph
unconsumed). No clip file is absent from disk in either direction of the join.

## 7. PLUGIN_AUDIT recheck (audio rows only)

Wwise PARTIAL and WwiseSoundEngine PARTIAL verdicts hold up against this
census. One stale token: the audit summary (§Top gaps #5) and Wwise row say
per-room beds are "blocked-on T09"; the code renamed this to
`blocked:geometry` (Model bounds absent in map dumps,
`audio_manager.gd:52-55,2102`) — substance unchanged, token stale. The
"convolution reverb IR unsupported" and "occlusion unverified" gaps are
confirmed exactly as audited (§2, §3d).

## Unknowns (STILL_UNVERIFIED)

1. Whether the 12 non-VO empty `Play_*` events (§1) are ever triggered in the
   shipped build, and if so by what system (bank actions reference them, but no
   trigger census was done).
2. Which media heads the true mixed segment for each stem-based music event
   (§3b); needs the bank MusicSegment→track join realised in the producer.
3. Whether all 719 orphan clips (§6) are container/segment-owned or dead bank
   content.
4. The exact screen at footage ≈180 s (near-silent window) and whether other
   sub-8 s silent stretches exist between probes.
5. Whether decay-seeded Godot reverb would be acceptable for the 16 VERB buses
   — currently refused by design (§2); no owner decision recorded.
6. `Eqp_Potion_Hp_Normal_Use` (sole non-prefixed zero-media event): forward to
   the Greater variant, or a second shipped stub — not traced.
7. Whether `start_bed("wind")` first-media selection (`_bed_stream` first
   match) picks the shipped-intended variant among the 15 rooftop-wind media.
