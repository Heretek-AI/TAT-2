# Agent 045 — VO barks / subtitles / VO director / priority / ducks (2026-12-11)

Sources: `ROSTER.md`; `docs/loop/cycle5/r2wave/INDEX.md`+`LEDGER.md` (no VO
anchors; r2wave `agent_045.md` is a VA slice, not VO — shipped director is
Blueprint/`OSECore`, see F2); `tools/ue4ss/output/CXXHeaderDump/{AkComponent_Voice,OSECore,OSEVoiceLineKnowledge,BS_Audio_VoiceStateInfoStruct}.hpp`;
`extracted/json/Audio/Voice/**`, `extracted/json/AI/VO/Conditional/VOLC_*.json`(8),
`extracted/json/AI/StateTrees/Tasks/STT_RequestVO*.json`;
`game/data/generated/{audio_wwise.json,tables/Audio/Audio_Data/DT_*.json}`;
port `game/src/core/{vo_director,audio_manager,audio_wwise}.gd`, consumers below;
footage frames `/tmp/opencode/parity-audit/agent_045/frames/` (40 @60 s + 9 hi-res).
No r2 run needed; native arbitration algorithm = `STILL_UNVERIFIED`.

## Census (shipped)

- `Play_VO_*`: **645 lines, 76 (speaker,verb,state) triples, 7 speakers**
  Enforcer1 389, Hauntstable1 222, Enforcer1_HauntstableDSP 19, Player 10,
  TalkingLoot01 3, FairyTristan 1, InsultFairy 1; 1 zero-media
  `Play_VO_Enforcer1_0_Silent_Empty_01` (`audio_wwise.json:vo.lines`).
- 89 `VOL_*` assets, 2282 identity-line refs: `Guard.Hooded01` 806,
  `Guard.Enforcer2` 748, `Guard.Haunstable1`[sic] 685, generic `Guard` 43;
  all Player/Civilian identities 0 in VOL dump (`extracted/json/Audio/Voice/VoiceOverLines/**`).
- `DT_VoiceOverPriority` 18 rows, Priority **101–504** (Neutral 101–102 …
  Critical.Death 504). `DT_Audio_VoiceStateInfo` 76 rows: CooldownMin/Max
  (18,30)×73,(30,60)×1,(5,10)×1,(5,7)×1; Interrupting 60T/16F; IsLooping 14;
  ConversationToStart 2; BucketAsset 3; priority dist 102×12,201×3,204×46,
  301×1,302×7,304×2,305×4,504×1. Also `DT_Audio_VoiceGameplayTagInfo` 6 rows,
  `DT_Audio_VoiceIdentityInfo` 21, `DT_Audio_VoiceVerbToCategory` 5.
- 8 VOLC conditional assets (e.g. `VOLC_IdleAloneOnPatrol` 6 rows w=100,
  `VOLC_Fleeing_...` defaults/fallbacks); 3 `VOC_*` conversations, 2 buckets.

## Findings

- **F1 [P0] Priority/cooldown severed.** Port neutrals every row:
  `vo_director.gd:20-26,54-690` all `priority=0,cooldown_s=0.0`,
  `PRIORITY_HOLD_S=0.0` `:692`. No consumer of either DT table (grep:
  only the disclaimer comment `:22`). Shipped 101–504 + 5–60 s cooldowns
  thus never arbitrate: repeated barks only round-robin (`:1306-1311`),
  low lines never suppress/high never preempt. REAP-AUDIO C-15 agrees.
- **F2 [P0] Wrong trigger layer.** Shipped: gameplay-tag → StateTree
  `STT_RequestVOLine{,_Conditional,_Repeating}` + `UAkComponent_Voice`
  (`AkComponent_Voice.hpp`: `TryPlayLineFromTag, PlayVOLineInternal,
  FindHighestPriorityActiveTag, CheckIncomingGameplayTagPriority,
  AuthorityRequestVO{Line,Conversation,Bucket}, RequestGrunt, LoopVO`)
  → `VOL_*` by VoiceVerb+VoiceIdentity. Port: invented cue→triple tables
  (21 transitions+9 beats+~37 events, self-labelled `STILL_UNVERIFIED`
  `vo_director.gd:16-19`). Conditional seam exists but is dead:
  `triple_for_verb` always refuses `verb_unmapped` `:1189-1199`, so
  `_seam_pick:1208-1236` can never play; VOLC AutoDescription parser
  `:1027-1161` is unreachable (token-stream opcodes UNKNOWN).
- **F3 [P0] No director arbitration.** Shipped request shape
  `FOSEVoiceOverRequest{Priority,Interrupting,TimeInQueue,AudibilityMask,
  ExpirationTime,AudibilityRadius}` (`OSECore.hpp:1174-1187`) + controller
  grunt/queue lists (`:1147-1164,4226`). Port `_pick:1245-1331` is a single
  scalar last-priority with hold=0 → no queue, interrupt, expiry, loop,
  conversation, bucket, grunt track, or audibility filtering. Native
  queue semantics `STILL_UNVERIFIED` (needs targeted r2/BP graph, not done).
- **F4 [P1] Subtitles are port-invented and divergent.** Shipped has **no**
  VO text: 0 `subtitle` hits in `extracted/json/{UI,Audio,AI}` dumps;
  `tools/parse_wwise.py:1377` “no VO text exists in the extraction”.
  Port emits descriptor `Speaker · Verb · State · Severity (NN)`
  (`audio_wwise.gd:783-792,1612-1623`) via `subtitle_shown`
  (`audio_manager.gd:907-909,3378-3380`, incl. positional 3-D guard barks)
  to HUD label `hud.gd:1261-1273` — and `_on_subtitle_shown:3714-3718` has
  **no hide timer** (sticky until next line). Footage: no bottom-centre
  subtitle text in any of 40 sampled frames (0–2220 s) nor hi-res
  240/450/600/720/1080/1200/1560/1800/2100 s — incl. guard detection at
  12:00 (720 s, red bar top-left, guard ahead) and takedown prompt at
  20:00 (1200 s): only prompts/objectives. Bark audio itself not
  transcribed here → audition `STILL_UNVERIFIED`; subtitle-*off* possibility
  `STILL_UNVERIFIED`.
- **F5 [P1] Identity collapse.** Port director only ever selects
  Enforcer1/Hauntstable1 (`vo_director.gd:966-981`); shipped Hooded01 (806)
  + Enforcer2 (748) refs are unreachable except hard pins
  (`audio_manager.gd:293-312` VO_PINS, all Enforcer1/Fairy). Per-guard-type
  identity mapping = `STILL_UNVERIFIED`.
- **F6 Consumers** (all through neutral director): `guard_ai.gd:1720-1721`
  transitions, `:923-925,2837-2838` beats; `loot_inventory.gd:586-597`;
  `loot_stash.gd:230-235`; `vault_door.gd:557-559`;
  `mission_controller.gd:1535-1536,7969-7970`; `thief_character.gd:3630-3631`.
- **F7 Ducks: parity by absence.** Shipped Wwise: 130× `DuckInfo: []`
  (all empty) in `WwiseSharedAssetLibrary.json`, generated `duck_rows: 0`
  throughout `audio_wwise.json` → no authored VO ducking to reproduce.
  Port pause-duck `-19 dB` (`audio_manager.gd:101,793-800`) is pause-only,
  unrelated. Whether AkComponent_Voice ducks music/Bed = `STILL_UNVERIFIED`.
- **F8 Correct:** zero-media authored silence refused, never faked
  (`vo_director.gd:1269-1304`; `audio_manager.gd:884-887`); unknown
  triple/cue refuse without borrowing speakers (`:1296-1305`).

## Unknowns

Native queue/interrupt/expiry semantics; VoiceVerb→`Play_VO_*` bridge
producer; VOLC token-stream opcodes; per-identity speaker assignment;
conversation/bucket playback rules; whether shipped build has a subtitle
toggle (footage shows none on); Wwise-side ducking under AkComponent_Voice.
