# C1 — Audio completeness audit (cycle 4, echelon audit3)

- **Lead:** Depth-1 lead C1 (audio completeness). HEAD `4acab3c2` (verified `git rev-parse HEAD`).
- **Method:** read-only static + machine counts this session over `game/data/generated/{audio_events,audio_wwise,audio_control,audio_library}.json`, `game/data/expansion/audio_mix.json`, `game/src/core/{audio_manager.gd:3281,audio_wwise.gd:1683,audio_control.gd:1111}` and grep caller census over `game/src`. No Godot run (live audibility `not verified`). Leaves L2 (buses/mix), L3 (VO/music) returned; L1 (events census) returned INTERIM only — its final per-event triggered table is **UNVERIFIED-pending** (§7).
- **Cross-ref:** A5 = `docs/loop/cycle4_correctness/audit_effects.md` (A5-15…26 audio). Duplicates marked **REF A5-NN**; this file's new depth is the coverage matrix + resolved-join computation.

## 1. Source-of-truth inventories (dump side, machine-counted this session)

Commands: `python3 -c json.load(...)` over the four generated JSONs; `find game/assets -name '*.ogg' | wc -l`.

| Class | Dump count | Source |
|---|---|---|
| Named Wwise events (`audio_events.json:events`) | **1,296** | `counts.events`; evidence `ak_events_parsed=1296` (1,298 files − 2 non-event) |
| Bank events total | **3,544** (3,228 Play + 84 Stop + …; 2,248 unnamed/id-only) | `audio_wwise.json counts.events_total=3544, events_play=3228` |
| Media entries / WEM | 5,868 media; 5,050 WEM (5,018 RIFF + 32 PLUG) | `audio_events.json counts` |
| Decoded OGGs on disk | **5,018** | `find game/assets -name '*.ogg'`; `audio_library.json counts.clips=5018` |
| VO lines | **645** `Play_VO_*` (76 speaker×verb×state triples; Enforcer1 389, Hauntstable1 222, DSP 19, Player 10, TalkingLoot 3, FairyTristan 1, InsultFairy 1) | `audio_wwise.json vo_events=645` (L3) |
| Music | 23 Play_Mus events, 188 segments, 235 tracks, 13 Stop_Mus, 1 Mute + 1 UnMute | `audio_wwise.json counts.music_*` |
| Buses | 130 total (91 audio + 39 aux), **16 named** (all `VERB_*` aux) | `counts.buses=130, named_buses=16` |
| Ambience | 90 placed emitters, 136 room beds, 30 `Play_Amb_*` events | `counts.emitters/room_beds` |
| Attenuations / FX | 23 attenuation graphs, 245 fx (199 custom + 46 sharesets) | `counts.attenuations/fx_*` |
| Footsteps | 8 `Play_FS_*` events, 1,498 media entries | lead count §2 |
| Control plane | 8 state groups (4 named), 23 switch groups (14 named), 48 RTPCs (14 named), 259 event containers, 185 switch containers | `audio_control.json counts` |

## 2. Resolved-clip join (computed from data files, this session)

Command (lead, verbatim logic): load `audio_events.json`, event counts as resolved iff any `media[].status=='resolved'` with a `clip`; distinct clips = set of `media[].clip`.

- **1296 named → 1205 with resolved clip (92.98%); 91 no-clip** (sample: `Play_Ability_Dash_Cast`, `Play_Ability_Firefly_{Charge,Loop}`, `Play_Ability_Drift_{Cast,End}`, `Play_Character_isInSmoke`, most `Stop_*`).
- Media: **5,862/5,868 resolved (99.90%)**; 6 `plugin_media` unresolved; **4,299 distinct clips** referenced; 5,018 OGGs on disk (extra = unreferenced bank media / playlist variants).
- Per-class (lead machine count):

| Prefix class | Events | Resolved events | Media |
|---|---|---|---|
| `Play_VO_*` | 645 | 644 (1 zero-media: `Play_VO_Enforcer1_0_Silent_Empty_01`) | 824 |
| `Play_Mus_*` | 23 | 23 (1 plugin-only entry inside WindowLife playlist) | 146 |
| `Play_FS_*` | 8 | 8 | 1,498 |
| `Play_Amb_*` | 30 | 29 | 231 |
| `Play_Obj_*` | 47 | 47 | 321 |
| `Play_UI_*` | 36 | 36 | 118 |
| `Play_Player_*` | 18 | 17 | 249 |
| `Stop_*` | 84 | 13 (71 marker-only, 0 media) | 80 |

## 3. Coverage matrix (dump → resolved → triggered → heard)

**Triggered** = lead grep census this session: `re.findall(r'Play_[A-Za-z0-9_]+', all game/src *.gd)` → 85 distinct literals, 77 ∩ named-1296, **76 ∩ resolved** (literal set includes 8 prefix/concat fragments: `Play_Amb_`, `Play_FS_Player_`, `Play_Mus_`, `Play_UI_`, `Play_VO_`, `Play_Obj_SecurityTurret_`, `Play_VO_Enforcer1_169_`, and 1 absent-by-design `Play_Exertion_Brawling_Damage_Shocked`). Call-site counts: `fire_event` 9, `play_cue` 34, `play_vo` 4, `play_vo_line` 9, `play_vo_cue` 11, `play_ui` 74, `start_music` 7, `play_music_event` 3, `play_sfx` 5 (definitions included). L1 interim per-line literal count = 78 (regex escaped-quote discrepancy vs lead's 85/77 — **UNVERIFIED-pending final L1 table**; both agree the triggered literal universe is <100 of 1,296). **Heard** = triggered AND routed to an audible player/bus AND not in a silence path (§5). Live audibility `not verified` (no Godot run).

| Class | Dump | Resolved | Triggered (port) | Heard (static est.) | Gap |
|---|---|---|---|---|---|
| Named events | 1,296 | 1,205 | ~76 literal + pin-table indirect (67 quoted in `audio_manager.gd` ∩ named) | ≤ triggered ∩ resolved | ~1,129 named never literally referenced; indirect pins cover gameplay tags/cues only |
| Bank events | 3,544 | 1,205 named-resolved (unnamed id-only unaddressable) | 0 by name (id-only) | 0 | 2,248 unnamed + 316 named-unresolved unreachable by construction — **REF A5-25** |
| VO lines | 645 | 644 events / 824 media / 811 distinct clips on disk (L3) | director maps **307** (`test_vo_director.gd:336-342` pin; L3 replica exact) | mapped+reachable subset | **338 unmapped** (Enforcer1 213 + Hauntstable1 105 + DSP 19 + InsultFairy 1) — **REF A5-19 (stale: 301/344 → now 307/338)** + 7 `caller:none` lines (§5) |
| Music play events | 23 | 23 | **2 started** (`title` `audio_manager.gd:2709`; `guard_alerted` foyer-only `mission_controller.gd:6248`) | 2 | **21/23 never start** — **REF A5-17** + L3 new: 10 kind-less events, 188 segments/235 tracks unconsumed |
| Music kinds (port table) | 13 kinds (`audio_wwise.gd:118-132` ≡ `audio_manager.gd:343-357`) | — | 2/13 started in gameplay | 2 | 11 orphaned — **REF A5-17** |
| Stop events | 84 (13 Stop_Mus, 0 media) | 13 with media | 0 generic dispatch (`fire_event` requires clip) | 0 | Stop system absent — **REF A5-22** |
| Buses | 130 (16 named VERB) | 16 VERB built (`audio_wwise.gd:282-386`) + 5 gameplay + Master = 22 max | authored `event.bus` (1,757 events, 38 bus ids) **never read** | prefix-routed only | authored bus volumes (7 buses) unapplied — see C1-02/C1-03 |
| Ambience emitters | 90 placed | per-map `EMITTER_MAP_KEYS` 4 maps only | `audio_manager.gd:1361,2643,2702` | 4-map subset, cap 24/map | Den/other maps → legacy bed fallback — **REF A5-20** |
| Room beds | 136 beds / 16 events | 1 lexicographic bed/scene (`audio_wwise.gd:672-690`) | scene bed start | ≤1/scene | collapse + silent no-media bed — **REF A5-20** |
| Footsteps | 8 events / 1,498 media | 8/8 | gait pins `audio_manager.gd:374-377` + `FS_Material`/`FS_isCrouching` switches `:2209-2216` | player gaits wired | enemy FS events (3 of 8) consumption **UNVERIFIED-pending L1** |
| States | 8 groups (4 named) | 4/4 named driven | overrides: **0 consumers** (`audio_control.gd:452`) | 0 via override rows | recorded≠applied — **C1-04 NEW** |
| Switches | 23 groups (14 named) | 4/14 driven | only `FS_*` audibly consumed | footsteps only | 10 named never set — **C1-05 NEW** |
| RTPCs | 48 (14 named) | 8/14 set | **2 curves applied** (detection→music gain/pitch `:1040-1056`; crouch→footstep `:2116-2124`) | 2 | 6 recorded-only, 6 never set, 34 unnamed — **C1-06 NEW** |
| Attenuations | 23 graphs; 1,580 events w/ att; radii 2–400m (median 75m) | `attenuation_for` (`audio_wwise.gd:500-548`) | authored path on footsteps/VODirector/emitters | partial | legacy 60m bypass + gramophone 30m hard cut — **C1-07/C1-08 NEW** |
| FX / reverb | 245 fx; 16 VERB IR buses; 4 authored decays | decay-seeded `AudioEffectReverb` (12/16 default 1.0s) | env re-route Ambience+SFX only | partial | IR→synthetic approx — **REF A5-24** + C1-03 |

## 4. Runtime path audit

- **Clip join:** `_load_events` (`audio_manager.gd:1829-1870`) builds `_event_clips` from `audio_events.json` (non-empty clips only; plugin warned+skipped :1859-1861). `_load_real_clips` (:1896-1922) fills the 9 seated gameplay tags — **all failure branches bare `continue` (:1916-1920), no warning** → unresolved tag = silent null seat (`_play_at` :3179-3180). All 9 tags currently `verified`. → **C1-09 NEW**.
- **Bus creation:** `_ensure_buses` (:634-643) creates Music/SFX/Ambience/UI/Dialogue; `AudioWwise.build_buses` (`audio_wwise.gd:282-386`) adds 16 VERB + Mastering EQ/limiter. No `default_bus_layout` in `project.godot`. Missing bus idx falls back to Master (:3199-3200,3227-3228) — rerouted, not silent.
- **3D positional:** 4 `AudioStreamPlayer3D.new` sites, all manager (:1388 emitters, :2766 gramophone, :3104 loops, :3201 generic). Authored: `max_distance=radius`, `unit_size` least-squares fit clamp [0.1, min(radius,400)] (`audio_wwise.gd:1536-1556`), `INVERSE_DISTANCE` always; occlusion (-12dB + LPF) authored-path only (:3210-3214). Not-found → legacy 60m flat (:1243-1244); authored-2D (227 events) in 3D → DISABLED flat 60m omnipresent leak (:1250-1252). Legacy `_play_at` with `event_name=""` bypasses authored radius+occlusion entirely (NoiseBus mirror :3010 = primary tag path; door plays 60m not authored 25m). Gramophone hardcodes `max_distance=30.0` (:2771), no authored attenuation (dump radius 25m). Emitter cap `EMITTER_CAP=24` (:221) truncates far emitters silently. → **C1-07, C1-08 NEW**.
- **Ducking/snapshots:** pause duck −19dB on Ambience+SFX+Music (:132,137), `PROCESS_MODE_ALWAYS` (:523); dump `duck_rows=0` — authored Modal_State overrides recorded (:1130) but **never applied** (`state_override_rows` 0 consumers). No WAAPI snapshot application exists (grep = QA getters only). Loading silence = digital zero on 5 buses (:2516-2549); ownership race (`_loading_auto` early-return :2556-2557) + direct-write bypass (`save_system._apply_bus_direct`, `settings_ui` index fallback) can clobber cache. → **C1-04 NEW** (quantification), **C1-10 NEW** (loading-mute race).
- **Polyphony:** `MAX_VOICES=16` (:60) shared 2D+3D pool; steal-oldest can cut VO/alerts (:3251-3273, counted+warned). Beds/emitters/music bypass cap. → **C1-11 NEW**.

## 5. Silence-path inventory (every path yielding silence/wrong-sound)

| # | Path | Port cite | Dump cite | Class |
|---|---|---|---|---|
| S1 | Toast cues → `ui_click` substitute (wrong clip) | `ui_toast.gd:64-69,444` → `audio_manager.gd:2280-2317`, fallback `:2311` (=`Play_UI_Menu_Press` pin :241) | 5 `Play_ToastSystem_*` + stinger resolved, 4–13 media each | **REF A5-15** |
| S2 | Subtitle signal, zero listeners | def `audio_manager.gd:518`; emit `:798,2861`; lead grep `subtitle_shown` in `game/src` = 4 lines (def/comments/emit), 0 connects; sole listener test `test_vo_director.gd:673` | no dialogue text in dump (`audio_manager.gd:36-39`) | **REF A5-16** |
| S3 | Music kinds never started (11/13) + 10 kind-less Play_Mus events; 21/23 music events silent | `audio_wwise.gd:118-132`; `play_music_event` (`audio_manager.gd:1478`) 0 gameplay callers; `mission_music.enabled=false` (expansion mix) | 23 Play_Mus / 188 segments / 235 tracks | **REF A5-17** (+L3 enumeration) |
| S4 | Dead CUE_PINS ×9 (zipwire×4, pickpocket×2, takedown_impact, lightbeam_hum) — pins resolve, `play_cue` never called for them | `audio_manager.gd:255-266,1928-1929,3018` | all pin events resolved in `audio_events.json` | **REF A5-18** |
| S5 | VO unmapped 338 lines + 9/30 guard pairs cue-less (`unknown_cue` refusal `vo_director.gd:408-409`) + Hauntstable speaker gaps + 7 `caller:none` EVENT_CUES | `vo_director.gd:47-166,181-196,202-344,408-409`; test pin `test_vo_director.gd:336-342` | 645 lines / 76 triples | **REF A5-19 (numbers stale — now 307/338)** + **C1-01 NEW** (pair/speaker enumeration) |
| S6 | Room-bed collapse 1/scene; no-media bed silent; emitters 4 maps only, cap-24 truncation | `audio_wwise.gd:672-690,136-145`; `audio_manager.gd:1385-1387,2647-2650` | 136 beds / 90 emitters | **REF A5-20** |
| S7 | Gramophone Stop never played (halt only); playlist switch: 1/15 tracks hard-pinned | `audio_manager.gd:2750-2752,2778,2784-2793`; pins `:305-319` | `Stop_Phonograph_Record_Mixed_Demo_Loop` 29–30 media resolved | **REF A5-21** |
| S8 | Stop_* system absent (84 events unreachable; ladder loops unstoppable one-shots) | `fire_event` requires clip (`audio_manager.gd:2909-2942`); `ladder_truck.gd:207-208,236-241` | 84 Stop events | **REF A5-22** |
| S9 | VO_PINS guard_* dead (superseded by VoDirector; only `fairy_intro` via `play_vo` `:2829`) | `audio_manager.gd:320-332,1755-1762` | guard VO triples in 645 | **REF A5-23** |
| S10 | Countdown empty-pin → `play_ui("click")`; gramophone refuse → click | `audio_manager.gd:2326,2823` | — | NEW minor (fallback class) |
| S11 | Deferred-VO 6s drop (`DEFERRED_VO_MAX_WAIT_MS=6000`); loading-silence refusals on all play paths | `audio_manager.gd:768,1745,1755-1798,2278,2831` | S10 digital silence authored | NEW (S10-adjacent) |
| S12 | Tag alias substitutions (takedown→blackjack, wire→grapple, moth/chime/vision/disguise→fairy, lock→lockpick) | `_resolve_tag` `audio_manager.gd:2964-2985` | distinct authored events exist for several | partially **REF A5-18**; alias table NEW enumeration |
| S13 | Silent false returns: `play_vo_line` stream-null (no log :792); `_start_music_event` empty (:1511-1514); emitter stream-null skip (:1385-1387); `_load_real_clips` bare `continue` | as cited | — | **C1-09 NEW** |
| S14 | Unresolved plugin media approximated (6 entries: WindowLife, Radio, Train×3) | `audio_wwise.gd:157` decay-seeded reverb | 32 PLUG chunks undecodable | **REF A5-24** |
| S15 | 2m-radius events → unit 0.2m near-silence >2m; 227 2D events in 3D → flat 60m leak | `audio_wwise.gd:500-548,1536-1556`; `audio_manager.gd:1250-1252` | radii census §1 | **C1-07 NEW** |

## 6. Findings (C1-NN)

**C1-01 [P1] VO reachability has three independent holes.** (a) 338/645 lines unmapped (no cue row). (b) 9/30 directed guard pairs have no cue → `unknown_cue` refusal (`vo_director.gd:408-409`): NEUTRAL>ALERTED, NEUTRAL>COMBAT, SUSPICIOUS>COMBAT, ALERTED>SUSPICIOUS, COMBAT>SUSPICIOUS, SEARCH>SUSPICIOUS, SEARCH>COMBAT, KNOCKED_OUT>COMBAT, KNOCKED_OUT>SEARCH (whether guard logic generates each pair = `not verified` statically). (c) 7 `caller:none` EVENT_CUES mapped but unreachable: `loot_dropped, main_quest_intro, new_objective, poi_entered, reviving_teammate, pickup_loot_mission, pickup_loot_story` (`vo_director.gd:233-343`; grep `play_vo_cue("…")` = 0). Dump side: 645 lines/76 triples (`audio_wwise.json`). Superset of **REF A5-19** (whose 301/344 census is stale; live pin `test_vo_director.gd:336-342` = 307/338). Closer: author cue rows for the 9 pairs or prove pairs unreachable in `guard_ai.gd` state machine; wire or delete the 7 caller-less cues; map or explicitly waive the 338 (37 unreachable triples enumerated by L3).

**C1-02 [P1] Authored event→bus routing ignored.** Dump: 1,757 events carry a bus id, 38 distinct bus ids (`audio_wwise.json`). Port: `fire_event` routes by name prefix (`audio_manager.gd:2918-2929`), `_play_at` always SFX (:3181); authored `event.bus` never read. Quiet/bus-specific authored mixes (e.g. −96 dB buses) collapse onto gameplay buses. Closer: consume `event.bus` → port bus map in `_load_events`/`fire_event`, or document per-prefix mapping as PORT_DECISION with dump-bus census attached.

**C1-03 [P2] Interior reverb never reaches Music/UI/Dialogue; 12/16 VERB decays defaulted.** `_build_default_sends` sends all 5 gameplay buses → `VERB_Cmn_Ext_World` (`audio_wwise.gd:1466ff`); `set_environment` re-routes only Ambience+SFX (`audio_manager.gd:1217-1218`). Only 4/16 VERB buses have authored decays (8.0/1.0/0.45/0.32 s); rest → 1.0 s default (`audio_wwise.gd:1296-1302`). Dump: 16 VERB buses + `reverb_assignment` 4 rows. Closer: re-route all 5 buses on env switch; extract remaining 12 decays or mark PORT_DECISION.

**C1-04 [P1] State snapshots recorded, never applied.** 4/4 named state groups driven (Modal :1130, Weather :1208, Downed `thief_character.gd:808,1365,1509`, HeightenedSenses :813,4964) but `state_override_rows()` (`audio_control.gd:452`) has **0 consumers** in `game/src`. Dump override rows include −108 dB volume rows (HeightenedSenses/Weather) and Modal_State pitch/volume rows — none reach a bus/player. Downed/HeightenedSenses have zero audible effect. Closer: apply override rows in `audio_manager` on state set, or delete the record-only store and document PORT_DECISION.

**C1-05 [P2] Switch plane 10/14 groups never driven.** Driven: `Character_IsLocallyControlled` (local, once :968), `Character_Movement_Mode` + `FS_Material` + `FS_Layers` per footstep (:2209-2216); only `FS_*` audibly consumed. Never set: Character_Select, Enemy_DreadSpector, Enemy_Identity, IsInteractablePropLocal, MissionEndScreen_CountSpeed, Music_Phonograph_Player_MusicPlaylist, Music_Switch_Escape, Music_Switch_Phase, PhysmatImpact_Material/Strength. Dump: 23 groups/185 containers (`audio_control.json`). Closer: wire Music_Switch_* + PhysmatImpact at their gameplay sites or waive per-group with dump container census.

**C1-06 [P2] RTPC split: 2/8 set curves applied, 6 recorded-only.** Applied: detection→music gain/pitch (`audio_manager.gd:1040-1056`), crouch→footstep gain (:2116-2124). Recorded+QA-only: DisguiseIntegrity :929, Stamina/Fall_Velocity_Z/isLocal/MusicPlaying (admitted `authored_rtpc_state` comment :1669-1694). Never driven: DuckSprintWind, Fall_Velocity_Z_OnImpact, Eqp_SlimeTool, SecurityCamera/Turret_isSlimed, Weather_Wind_Intensity. 34 unnamed RTPCs id-addressable, no caller. Dump: 48 RTPCs/142 curves. Closer: apply or remove each recorded curve with cite; drive slime/wind at device/weather sites.

**C1-07 [P1] Legacy 60m attenuation bypass on the primary tag path.** `_play_at` → `_play_stream_3d(event_name="")` (`audio_manager.gd:3181,3205-3208`) → 60m inverse, no occlusion. Callers: NoiseBus mirror (:3010, the 9-tag primary path), footstep-tag fallback (:2127), horn blast-1 (:2869). Authored radii ignored (door 25m authored → plays 60m). Plus curve-collapse extremes (**S15**): 2m-radius events with flat curves → unit 0.2m ≈ silence beyond ~2m; 227 authored-2D events in 3D leak at flat 60m. Closer: pass event names through `_play_at` tag path; clamp unit_size floor vs curve audibility; route authored-2D events to 2D players.

**C1-08 [P2] Gramophone hard 30m cut; no authored attenuation.** `audio_manager.gd:2766-2774` sets `max_distance=30.0`, no `_apply_authored_attenuation`, no `unit_size`. Dump: `Play_Phonograph_Record_Mixed_Demo_Loop` radius 25m, att=None. Hard zero beyond 30m by construction (vs authored curve falloff). Closer: apply authored radius/curve or document 30m as PORT_DECISION in `expansion/audio_mix.json`.

**C1-09 [P2] Silent failure branches in clip loading.** `_load_real_clips` failures bare `continue` (`audio_manager.gd:1916-1920`); `play_vo_line` stream-null `return false` no log (:792); `_start_music_event` silent false (:1511-1514); emitter stream-null skip (:1385-1387); `_register_named` drops empty silently (:1949-1958). Contrast plugin-media warn (:1861). A missing OGG presents identically to authored silence. Closer: throttle-warn each branch (pattern exists at :3251-3273 voice-steal warn).

**C1-10 [P2] Loading-mute ownership race + direct-write cache clobber.** `end_loading_silence` early-returns when `_loading_auto=false` (:2556-2557); sync only auto-ends when auto (:2591-2592) — explicit-begin racing auto-begin leaves buses muted until scene-bed unconditional ends (:2633,2694). `save_system._apply_bus_direct` (:372-376) and `settings_ui` index-0 fallback (:484) write AudioServer directly, bypassing `_bus_linear` cache+duck+mute; next `_apply_bus_level` (:1094-1101) clobbers. Closer: single owner for mute state; route all writes through `AudioManager.apply_volumes`.

**C1-11 [P2] 16-voice steal-oldest can cut VO/alerts; emitter cap truncates silently.** `MAX_VOICES=16` (:60), steal frees oldest voice (:3251-3273) — a long VO/loop-adjacent one-shot can be stolen by footstep spam (footsteps exempt from dedupe :64-65 but not from the pool). `EMITTER_CAP=24` nearest-first (:221,1373-1374) drops far emitters on 34-emitter maps with no warning. Closer: priority-aware steal (never steal Dialogue bus); warn on emitter truncation.

**REF dispositions (no new finding — matrix above is the new depth):** A5-15 toast→ui_click = S1 REF. A5-16 subtitle = S2 REF. A5-17 music kinds = S3 REF (L3 refinement: 10 kind-less events + segment structure). A5-18 dead CUE_PINS = S4/S12 REF. A5-19 VO orphans = S5/C1-01 REF-with-stale-numbers. A5-20 beds/emitters = S6 REF. A5-21 gramophone Stop = S7 REF (+C1-08 radius detail). A5-22 Stop_* = S8 REF. A5-23 VO_PINS = S9 REF. A5-24 plugin media = S14 REF. A5-25 unnamed/no-media = §3 bank row REF. A5-26 `opening_vault` stale comment = REF (`vo_director.gd:295` vs `vault_door.gd:472`).

**Positive receipts:** 16/16 VERB buses built with inserts when control plane loads; 9/9 gameplay tags `verified` in `audio_events.json` (`mapping_unavailable=false`, 5,862/5,868 media resolved); no synthesized fallback tones remain (Wave-3 deleted, `audio_manager.gd:16-21,55-58`); authored attenuation+occlusion live on footstep/VO-director/emitter paths; voice steals counted+warned; loading silence covers all 5 content buses.

## 7. UNVERIFIED-pending (outstanding leaf L1 — census)

L1 returned INTERIM only ("43 vs 78 full-text regex discrepancy … per-line count stands: 78", `Stop_TruckLadder_ExtendLoop` noted as the one literal with no media). Pending questions it must close before this matrix's "triggered" column is final:

1. Per-event triggered table: for each of the 1,296 named events, literal/pin/call-site evidence or absence (lead's aggregate: 76 resolved literals; L1 per-line: 78 — reconcile the regex delta, escaped quotes).
2. Enemy footstep events (`Play_FS_Enemy_*`, 3 of 8 FS events) — any port caller, or zero?
3. `Play_VO_Enforcer1_169_*` fragmented literal — real event name in tables or concat artifact?
4. Ambience emitter→event join per map: which of the 90 emitters' events are in the 1,205-resolved set, per `EMITTER_MAP_KEYS` map?

Until L1 final lands: triggered counts above are lead-grep aggregates (method quoted §3), **not** per-event verified. "Heard" column is a static upper bound; live audibility `not verified` (no Godot run per brief).

## 8. Method / repro

```bash
git rev-parse HEAD   # 4acab3c2
python3 -c "import json; ae=json.load(open('game/data/generated/audio_events.json')); print(len(ae['events']), ae['counts'])"   # 1296 / counts §1
find game/assets -name '*.ogg' | wc -l   # 5018
# resolved join: event resolved iff any media.status=='resolved' and media.clip (see §2)
# triggered: re.findall(r'Play_[A-Za-z0-9_]+', concat(game/src/**/*.gd)) ∩ named ∩ resolved
grep -rn 'subtitle_shown' game/src --include='*.gd' | wc -l   # 4 (def+emit+comments), 0 connects
grep -rn 'set_switch\|set_state\|set_rtpc' game/src | wc -l   # control-plane census → §3/§4
```
