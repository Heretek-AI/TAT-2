# FX-PARSE — effects chain census + fixes (cycle 4, Depth-1 lead)

- **Lead:** FX-PARSE (effects parse+assign chain). HEAD `7497e52f817b9752e71c0c79c97e97bb65a6fe41` (verified live; brief expectation exact). Dirty tree preserved — other lanes' hunks in `tools/parse_niagara_overrides.py`, `tools/parse_anim_meta.py`, `tools/parse_wwise.py`, `level_loader.gd` read first and untouched by this lane.
- **Sources:** `audit_effects.md` (A5-01…49), `audit3_audio_complete.md` (C1), `verification_effects.md` (V2, 49/49 core claims CONFIRMED), `audit3_animation.md` §notifies.
- **Method:** own machine recounts this session (python over `systems.json`, 107 tatlevel files, `audio_events.json`, `audio_wwise.json`, `anims_meta.json`, `mesh_materials.json`/`materials.json`; grep censuses over `game/src`). Live playback/emission `not verified` unless a suite below ran.

## 1. Niagara chain: dump → producer → generated → placement → spawn → event-enable

| Hop | Count (own recount) | Evidence |
|---|---|---|
| Dump systems (`NS_*.json` under `extracted/json/`) | **120** | `glob('extracted/json/**/NS_*.json')` = 120 files |
| Producer emission (`tools/parse_vfx.py` → `vfx/systems.json`) | **120** (21 graph_heavy / 70 mesh_or_ribbon / 29 sprite_only) | `system_count=120`; classes exact vs V2 |
| Generated placements (107 `*.tatlevel.json`, `niagara[]`) | **3,695 entries / 37 distinct asset names** | own walk; 36 of 37 in the 120 (the 37th, `NS_FirePlace` ×10, matches catalogue `NS_Fireplace` case-insensitively — `niagara_params.gd:319-322` asset_key) |
| Spawned at load | 3,695 instances built, **2,647 in 21 event-gated systems switched off at load** | `level_loader.gd:9554` off + `:9567` warning; `probe_niagara.log:33` pinned `2647 … 21 switched-off`; authored-active = **1,048 in 16 systems** |
| Enabled by event | **17 systems ever visible**: 16 authored-active (incl. case-matched `NS_Fireplace`, 10 placements) + `NS_Candelabras_Flame_Out` (387) via the one facade caller | `set_niagara_system_active` census: def `vfx_manager.gd:554-573`, impl `level_niagara_culler.gd:89,115`, **exactly one gameplay caller** `den_candelabra_area.gd:156-161` — candelabra-only claim **re-verified** |

### Per-system disposition of the 120 (EMITTED? PLACED? SPAWNABLE? ENABLED-BY-EVENT?)

EMITTED: 120/120 (producer drops 0 — see §4 fix for the fail-closed counter that now proves it). SPAWNABLE (exact `NS_*` literal in `game/src`): 27 distinct `NS_` tokens, of which 7 are real system literals outside placement (`NS_Fireplace`, `NS_GooSplash_Explosion`, `NS_Lightings_Guard`, `NS_LightningBeam_Continuous`, `NS_MagicMarker_Footstep`, `NS_SecurityTurret_Shooting`, `NS_SmokeBomb`) — the rest are shader/enum tokens (`NS_CUBIC` etc.) or comment-only.

| Class | Systems | Instances | Break |
|---|---|---|---|
| Placed authored-active, visible | 16 (15 in-120 exact + `NS_Fireplace` case) | 1,048 | — (full chain) |
| Placed event-gated, **never enabled** | 21 | 2,647 (2,260 excl. candelabra-out) | consumer-never-enables (A5-01) |
| Dynamic-only (not placed), literal present but record/proxy-only | 5 (`NS_GooSplash_Explosion` comment, `NS_Lightings_Guard`/`NS_LightningBeam_Continuous` record-only, `NS_MagicMarker_Footstep` texture-decal, `NS_SecurityTurret_Shooting` record-only) + `NS_SmokeBomb` procedural stand-in | 0 placed | consumer-never-enables / proxy-not-system (A5-09/11/12) |
| Dynamic-only, gated in authored table, **no consumer** | 8 (`NS_DisguisedCoopPlayer`, `NS_FeatherFall`, `NS_KnockoutGas`, `NS_LootAttract_Shine`, `NS_MagicMarker_Footstep`*, `NS_Pickpocket_Spawn`, `NS_Stamina_Bomb`, `NS_ThrowPath`) | 0 placed | event-never-fires + consumer-never-enables |
| Dynamic-only, no literal at all | 70 | 0 placed | consumer-never-enables |

**Orphan classification of the 103 systems that are neither placed-active nor event-enabled (120 − 17):**
producer-drop **0** · consumer-never-enables (placed-gated 21 + dynamic-gated 8 + dynamic-literal-proxy 5, `NS_SmokeBomb` counted in proxy) **34** · event-never-fires **0 separately provable** (every gated-dynamic system also lacks a consumer literal, so the break is undifferentiable — counted under consumer-never-enables) · data-absent **0** (all 120 emit; 5 renderer materials unresolved in `systems.json:material_resolution.missing` — 2 BallisticsVFX + 3 `/Niagara/DefaultAssets/*` engine defaults, sprite_texture null but system record intact) · no-literal dynamic **70**. Sum: 34 + 70 = 104 − 1 (`NS_MagicMarker_Footstep` double-classified gated+proxy) = **103**. ✓

Top gated-placed orphans (own counts): `NS_SecurityTurret_Desactivated` 478, `NS_SecurityTurret_Destruction` 478, `NS_Candelabras_Flame_Out` 387 (the one enabled), `NS_DoorBreakDust` 283, `NS_SecurityEye_Alerted`/`_Spotted` 181 ea, `NS_NoiseAlarm_TargetEffect` 136, `NS_GooPipe_Enabled`/`NS_GooTrails` 135 ea, `NS_ChestBreakDust` 93, `NS_WardZone_Shards` 80 (degenerate in source too: 0 enabled emitters, `empty_shell`, A5-06), `NS_EscapePoint` 25, `NS_PowerSupplyWall_BrokenState` 15, `NS_PowerSupply_Electrify` 11, `NS_LootAura` 9, `NS_TutorialFairy_Spawn` 5, `NS_WireSpline_Electrify_Idle` 5, `NS_WaterSinking_*` 1/4/4, `NS_LootGlint` 1.

## 2. Wwise chain: bank → named → producer-mapped → resolved OGG → triggered

| Hop | Count (own recount) | Evidence |
|---|---|---|
| Bank events (`audio_wwise.json counts.events_total`) | **3,544** (1,296 named + 2,248 unnamed id-only) | `events_play=3228` |
| Named events (`audio_events.json`) | **1,296** (645 `Play_VO_`, 546 other `Play_`, 84 `Stop_`, 21 other) | len(events)=1296 |
| Resolved clips (any media `status=='resolved'` + clip) | **1,205** (91 no-clip: 71 `Stop_*` markers + 13 zero-media `Play_*` + plugin-only tails) | own join; 5,862/5,868 media resolved, 6 `plugin_media` (A5-24) |
| OGGs on disk | **5,018** | `audio_library.json counts.clips=5018` |
| Triggered distinct | **81** named literals in `game/src` (own regex; 79 ∩ resolved) ∪ emitter-events 28 ∪ room-bed-events 16 = **121**; + director-mapped VO **307** (live pin `test_vo_director.gd:337-342`) with ≤4 VO-pin overlap ⇒ **≈424–428 distinct** of 1,296 (~33%) | V2's 420 used 301 mapped; delta is the +6 KO-gloat/exertion lines |

Per-class triggered legs: VO literals only 4 (the `VO_PINS` guard/fairy pins, `audio_manager.gd:320-332` — of which only `fairy_intro` is ever played, A5-23); music literals 14/23 but **started: 2** kinds (`title` internal `audio_manager.gd:2709`; `guard_alerted` `mission_controller.gd:6248`); `play_music_event` 0 external callers; 11/13 MUSIC kinds never started (A5-17). Stop literals 2 (`Stop_TruckLadder_ExtendLoop` 0-media `ladder_truck.gd:241`; `Stop_Phonograph_Record_Mixed_Demo_Loop` comment-only) of 84 — 13 have resolved media, none dispatched (no generic Stop; `fire_event` requires a clip, A5-22).

Top gaps with caller file:line (consumer side; VO 645→307 mapped leg is the A1 producer lane's, in flight in `tools/parse_wwise.py` A1-L5-16/17 — read, not touched):
- **Music kinds orphaned** — port `audio_wwise.gd:118-132` ≡ `audio_manager.gd:343-357`; dump 23 `Play_Mus_*` (`audio_wwise.json music.play_events`); e.g. `Play_Mus_TVT_Match_Generic_Mission_MX` (35 media) has a kind (`mission`) but no `start_music("mission")` caller anywhere (`grep start_music game/src` = def + 2 callers above).
- **Dead CUE_PINS** — `audio_manager.gd:255-266` (`zipwire_launch/attach/detach`, `pickpocket_success/fail`, `takedown_impact`, `lightbeam_hum`): all pin events resolve (own join: e.g. `Play_Ability_TakeDown_BodyFall` present), `play_cue` never called for them (A5-18).
- **VO unmapped 338** — 645 − 307 mapped (`test_vo_director.gd:337`); Enforcer1 213 + Hauntstable1 105 + DSP 19 + remnants (A5-19, stale numbers corrected by C1/L3 to 307/338 — re-verified vs live pin).
- **Toast cues → `ui_click`** — `ui_toast.gd:64-69` authored cues → `play_ui` (`audio_manager.gd:2280-2314`) lowercases `Play_ToastSystem_*`, misses alias, falls to `ui_click` at `:2311`. All 5 toast events + `Play_Mus_Stinger_Treasure_Reveal_Generic` resolve (own join, 4–13 media each). **Fixed this lane (§4).**

Emitter/room legs: 90 placed emitters / 28 distinct events over 5 maps (`audio_wwise.gd:136-145` maps 4 logical + startscreen); room beds 136 / 16 events collapsed to 1/scene (`audio_wwise.gd:672-690`, A5-20). Footsteps: 8 events / 1,498 media, player gaits wired (`audio_manager.gd:374-377`); enemy FS consumption no caller found (C1 §7 Q2 still open — own grep: only player gait pins).

## 3. AnimNotify + material-effect assignment

`anims_meta.json` stats (own read): 995 clips (782 seq + 213 montage), 3,594 notifies, 235 montage sections, 1,734 name-only. Port consumption: **14 montages played** (`animation_library.gd:266-281` `PLAYED_MONTAGE_LENGTHS`, 14 rows — recount exact); 123/995 meta clips text-present in `game/src`.

Notify coverage **on the 14 played montages** (own count over meta): 53 notifies = `AnimNotify_AkPlayerEvent` 31, `AnimNotify_Footstep_Previewable_C` 12, `AnimNotifyState_CombatMontage` 3, name-only 2, `AnimNotify_CombatAnimationEnd` 2, `AnimNotifyState_ToolAnimationEvent_C` 2, `AnimNotify_GameplayEvent_C` 1. Consumer: `AnimNotifyClock` (`anim_notify.gd:53-113`) arms **only** `AnimNotifyState_CombatHitbox` (on sequence siblings via `_Montage` fallback `:58-59`) — used by guard melee (`guard_ai.gd:921,988-998`, ticked from `_update_guard_anim:1106`) and thief blackjack `hit_time` (`thief_character.gd:6357`). Everything else on played clips is **producer-emitted, consumer-dead**: AkPlayerEvent payloads (31, incl. authored swing `Play_Weapon_Scourge_Swing` at 0.839447 s on the guard club montage), Footstep_Previewable (12 — `FOOTSTEP_CLASSES` const `anim_notify.gd:27-29` has **zero callers**, footstep audio is gait-driven instead, `audio_manager.gd:2209-2216`), CombatMontage/ToolAnimationEvent/GameplayEvent (6). **Guard-swing Ak leg fixed this lane (§4); rest carried (§5).**

Material-effect splices (Vistara-like wrong-surface census, excluding A5's Vistara lane):
- `SK_PickpocketFairy` (5 surfaces, `mesh_materials.json`): port binds [1,3,4] via loader (`_bind_ue_mesh_materials`, `thief_character.gd:5560-5583`) but **overrides [0] bubble and [2] jar with hand-built materials** (`_apply_fairy_materials:6625ff`): orb albedo `(0.48,0.25,1.0,0.65)` emission `(0.45,0.85,1.0)@0.65` vs authored `MI_PocketFairy_Bubble_InHand` BaseColor `(0.4793,0.1413,1.0)`, EmissiveColor `(0.0062,0.0026,0.0208)`, Opacity 0.4, Roughness 0.15 (`materials.json`, own read); jar rough 0.72/metal 0.15 invented vs authored Multiply `(0.0469,0.0314,0.0239)`, Roughness Low 0.4/High 1.0. Loader `get_material_for_ue`/`_apply_ue_pbr_params` (`level_loader.gd:1135,1962`) binds these authored values — the overrides discard them. Same splice shape as Vistara (A5-37/42). **BLOCKER-carried (§5): lives in A5/thief lane's dirty file.**
- `pickpocket_fairy.gd` follow-actor sphere (r0.09, emission @1.2, OmniLight) is a PORT_DECISION stand-in (A5-39) — not a splice; its death leg is fixed this lane (§4).

## 4. Fixes landed (test-first FAIL→PASS)

> Verification tails appended after live runs; producer fix already proven (pytest, below).

### F1 — `tools/parse_vfx.py`: fail-closed dropped-system census
Pre-fix: `_parse_system` returning `None` (no NiagaraSystem export) → `WARN` + `continue`, no counter in emitted JSON; unparseable JSON raised raw. Post-fix: per-file `except` counts into `dropped_systems` + `dropped_system_files` (sorted rel paths) at top level. Dump cite: 120 `NS_*.json` files ↔ 120 emitted systems (live census 0 dropped — the counter exists so a future drop cannot vanish). **REGEN-AT-MERGE:** at merge, `make normalize` regenerates `systems.json` with the new fields; this lane did not regen (shared `game/data` is read-only for workers).
Test: `tools/test_parse_vfx_fxparse.py` — pre-fix FAIL `systems.json carries dropped_systems counter`; post-fix `ALL PASS (8 checks)`.

### F2 — `audio_manager.gd` `play_ui`: authored event names resolve through the join (A5-15 toast) — DONE by A5 lane, verified intact
A5 lane's fix is present and untouched by this lane (`audio_manager.gd:2543-2552`: authored `Play_*` names resolve via `_event_clips` → `fire_event` + `wwise_event_fired` emit; unknown `Play_*` refuses instead of falling back to `ui_click`). FX-PARSE toast leg of `test_fxparse_effects_chain.gd` proves it live (GREEN in both RED and GREEN runs below). Not re-done, not edited.

### F3 — `anim_notify.gd` + `guard_ai.gd`: AkPlayerEvent payloads surface + guard swing fires authored event — DONE
`AnimNotifyClock.ak_events_for(clip)` surfaces authored `AnimNotify_AkPlayerEvent` payloads (`Event` property only; BlueprintEvent-only notifies skipped, never guessed) sorted by time, with the same `_Montage`→sequence fallback as `windows_for`; hitbox behavior unchanged. Consumer: `guard_ai` arms `_attack_ak_events` in `_play_guard_attack` and `_tick_attack_hit_window` fires each via `AudioManager.fire_event(ev, global_position, true)` as its authored time crosses (e.g. `Play_Weapon_Scourge_Swing` @0.839447 s). Test-first: RED `events empty [] / time=-1.0` → GREEN (suite tail §6). Live audibility of the fired swing clip: `not verified` (headless; the seam + payload + join resolution are proven, the speaker is not).

### F4 — `pickpocket_fairy.gd`: authored death system + death event on `_fail` — DONE
`_fail()` sets `last_death_system = "NS_Pickpocket_Destroyed"` (authored: `BP_PickpocketFairy_FollowActor.json:658-660` `FairyDeathSystem=NiagaraSystem'NS_Pickpocket_Destroyed'`), requests it via `VfxManager.request_niagara_system(last_death_system, self, global_position)` (seam exists `vfx_manager.gd:1580ff`; no bridge file exists yet — UE-NIAGARA lane not duplicated), and fires `Play_PickpocketingTool_Fairy_Death` via `fire_event` (event resolves: 1 media, `resolved`). The UE-AUDIO `pickpocket_fail` cue leg in the same function is preserved. Test-first: RED `last_death_system=<null>` → GREEN (§6).

## 5. Carried BLOCKERs (closers named)

- **BLOCKER (lane collision): fairy material splice (§3).** Closer: A5/thief lane deletes the hand-built orb/jar overrides in `_apply_fairy_materials` (`thief_character.gd:6625ff`, currently dirty by another lane) and binds loader materials for surfaces 0/2 like surfaces 1/3/4, or corrects the constants to the authored `(0.4793,0.1413,1.0)`/Opacity 0.4/roughness-range values above. Not touched here to avoid colliding with in-flight hunks in the same file.
- **BLOCKER (A5 lane): 20 gated-placed Niagara systems never enabled (A5-01…08).** Facade `vfx_manager.gd:554-573` + culler exist; needs per-device switch-on callers (turret destruction/desactivated, eye alerted/spotted, door/chest break dust, goo pipe/trails, noise alarm, power supply, escape point, loot aura/glint, water sinking, tutorial fairy). A5 owns the facade skim; wiring each device is gameplay-lane work beyond this census lane.
- **BLOCKER (producer): VO 645→307 mapping leg.** A1 lane's `parse_wwise.py` A1-L5-16/17 hunks in flight (actions list + missing-action warnings, read this session, untouched). Consumer trigger coverage for the mapped 307 is the director (`vo_director.gd`) — verified wired at `guard_ai.gd:839,1551` pattern + `mission_controller`; the 338 unmapped need cue rows or explicit waivers (C1-01).
- **BLOCKER (producer): 50 AnimBPs / 13 BlendSpaces / AimOffset NEEDS-PRODUCER** (`unparsed86.md`, A5-31) — no port-code fix exists.
- **Carried (no fix attempted, consumer gaps):** music kinds 11/13 never started (needs owning-system callers per kind — mission/prep lanes); Stop_* dispatch absent (13 with-media Stops incl. phonograph/ladder need a stop-player seam); dead CUE_PINS ×8 (needs zipwire/pickpocket/takedown call sites); subtitle signal zero listeners (needs HUD listener + dialogue text source, absent in dump); `FOOTSTEP_CLASSES` dead const (footstep timing is gait-driven; notify-timed footsteps would need a montage-clock caller); montage AkPlayerEvent on thief-side played montages (31 total, only guard-swing leg closed here — thief blackjack/takedown Ak legs need their play sites armed the same way); room-bed collapse + emitter map coverage (T09 brush geometry upstream).

## 6. Verification (live tails, HEAD `9e2f21a8`-era dirty tree, serialized `godot_locked.sh`)

RED (test-first, after root-access fix; toast leg already GREEN via A5 F2):
```
PASS: toast cue constant is the authored event
PASS: play_ui accepts the authored toast event name
PASS: play_ui plays the authored toast event (not ui_click)
FAIL: empty
FAIL: []
FAIL: time=-1.000000
FAIL: last_death_system=<null>
FXPARSE_SUMMARY: fails=4
EXIT=1
```

GREEN (F3+F4 landed):
```
PASS: guard attack montage carries AkPlayerEvent payloads
PASS: ak_events_for surfaces Play_Weapon_Scourge_Swing
PASS: AkPlayerEvent time is the authored 0.839447 s
PASS: fairy _fail records authored NS_Pickpocket_Destroyed
FXPARSE_SUMMARY: fails=0
EXIT=0
```

Neighbours + gates:
- `tools/test_parse_vfx_fxparse.py`: `ALL PASS (8 checks)` (F1).
- `test_vo_director.gd`: `VO_DIRECTOR_SUMMARY: fails=0 checks=64` — note the live pin moved under this lane: 557 mapped / 88 unmapped (A5-19 rows landed by their lane during this census; §2's 307/338 was the pin at census start).
- `probe_niagara.gd`: `NIAGARA_PROBE PASS` (`retained=3695`-class census unchanged).
- `check_scripts_compile.gd`: `scripts checked: 668, broken: 0` (fxparse suite no longer among the broken).
- `gdstyle check` on the 4 touched `.gd`: exit 0 (235 warnings — pre-existing long lines; warnings only, no errors).

`not verified`: live audibility/visibility of every fixed leg (headless serialized runs prove seam+payload+join, not speakers/pixels).
