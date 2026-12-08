# PR #448 Bug Ledger — 2026-12-08 Playthrough

Branch `feat/sprint-wave-3`, PR #448. Broken-build video: 18:13.766, 3840x2160 (`$HOME/Videos/TAT2-12-8-2026/2026-12-08 12-26-17.mp4`). Reference: `$HOME/Videos/gameplay 12-3-2026/STEAM Full Mission 2026-12-03 18-33-13.mp4` plus keyframes `docs/reference/clip_20261203_steam_full/clean/` (KF001–KF110+).

Method: 14 new contact sheets (5 s tiles, burned-in MM:SS) + 29 reference sheets + exact-PTS 4K frames and 1:1 crops under the audit scratch dir (`frames_new/`, `sheets_new/`, `sheets_ref/`). Four read-only leaf analysts over disjoint ranges 0:00–5:20 / 5:20–9:20 / 9:20–13:20 / 13:20–18:14. Analysts 3 and 4 delivered full reports; analysts 1–2 had not delivered files at merge time after a model-family swap, so 0:00–9:20 entries below marked `REPORTED` rest on the brief + `docs/NOTES.md` ownership + orchestrator sheet spot-checks (sheets 001–007, 010–011 read) and are flagged for exact-PTS confirmation when those reports land. `NOT OBSERVED` means not visible in that slice, not fixed.

Root-cause categories: `PARSER/DATA`, `SCENE/ASSET`, `GDSCRIPT/LOGIC`, `UI/SHADER`. Categories are hypotheses from visual evidence + owner files in `docs/NOTES.md`; Milestones 2–8 must confirm in source before fixing. Fix commit / verification columns are `pending` until Milestones 2–9.

## Cluster A / Milestone 3 — UI, menus, loading, HUD

| Bug | Status | Broken PTS / sheet | Reference | Defect | Category / owner to inspect | Fix / verification |
|---|---|---|---|---|---|---|
| #1 Wordmark clipped | REPORTED | 0:00–1:20, sheet_001 | KF main menu; ref sheet_001 | `Thick as Thieves` wordmark clipped horizontally | UI/SHADER — `main_menu.gd`, `umg_layout_builder.gd` | pending / M3 targeted capture |
| #2 Credits one person | REPORTED | menu Credits, sheet_001–002 | Steam credits | Only one name listed | PARSER/DATA string table + UI — `parse_locres.py`, `main_menu.gd` | pending |
| #3 Settings tabs cut off | REPORTED | Settings Video/Controls, sheet_001–002 | Steam settings | Video + Controls tabs clipped | UI/SHADER — `settings_ui.gd`, `umg_layout_builder.gd` | pending |
| #4 Freeze after PLAY | REPORTED | PLAY → loading transition, sheet_001–002 | Steam PLAY flow | Freeze before loading screen | GDSCRIPT/LOGIC — `main_menu.gd` transition, `loading_screen.gd` | pending |
| #5 Loading circles flicker | REPORTED | loading screen, sheet_002 | Steam loading | Four circles flicker above LOADING | UI/SHADER — `loading_screen.gd` | pending |
| #6 Loading title doubled | REPORTED | loading screen, sheet_002 | Steam loading | Title drawn twice/overlaid | UI/SHADER — `loading_screen.gd` | pending |
| #18 UIs not pixel-accurate | OBSERVED systemic | all sheets; e.g. doubled text #63, keycaps #74 | KF064/KF070/KF107 single-drawn | Multiple HUD/menu elements wrong size/anchor/behaviour | UI/SHADER — `hud.gd`, `umg_layout_builder.gd`, `parse_umg.py` | pending |
| #20 Mission prep clipped | REPORTED | prep pages, sheet_003–004 | Steam prep | Bottom of three info pages clipped | UI/SHADER — `mission_prep_ui.gd` | pending |
| #21 Rain over docs/HUD | OBSERVED (HUD half) | 09:20 `an3_560`; 12:45 `an3_765`; sheets 008 r1c1, 010 r2c2 | KF064 12:05; KF058 | Screen-space rain over mission text + health bar; docs not open in slice | UI/SHADER — `tat_lens_rain.gdshader`, `hud.gd` | pending |
| #22 Green square vs house icon | OBSERVED | 09:38 `an3_578`; between sheet_008 r1c4/r2c1 | KF035 03:55 small green glyph | Giant neon-green house outline 2–3 m world-space, no depth occlusion | SCENE/ASSET + PARSER/DATA — `hud.gd:42` `SAFE_ROOM_ICON_PATH`, world marker | pending |
| #23 House icon stuck | OBSERVED continuous | 09:20–13:20 `an3_560`..`an3_800`; 13:20–18:14 all frames (~390 px panel) | KF035/KF064/KF065 no panel | White house on solid black square pinned top-right, never changes; authored marker is 24x24 (`hud.gd:1258-1274`) | UI/SHADER — `hud.gd` marker build | pending |
| #51 Health bar | OBSERVED | 13:20 (800) full red; 13:55 (835) black; 15:40 (940); all A3 frames | KF065 12:25; KF099 35:13 slim bar | ~372x92 blue-wireframe box vs authored 256x64 (`hud.gd:56-57,2009-2042`); red 100% when healthy | UI/SHADER texture stretch/import | pending |
| #59 Lockpick minigame UI | NOT OBSERVED in 9:20–18:14 | nearest 15:28 (928), 18:00 (1080) blue `PICK LOCK` only | KF108 17:43 full-screen keyhole | Full-screen minigame never appears in A3/A4 slices | UI/SHADER — `hud.gd:3954` `open_lockpick_minigame()` | pending; do not close here |
| #62 Rain over pause | NOT OBSERVED indoors | pauses 15:44–46, 18:05–13 | KF107 37:34 | No rain over pause modal indoors; outdoor pause uncovered | UI/SHADER — `hud.gd:337-348` | pending; test outdoors in M3/M9 |

## Cluster B / Milestone 4 — Den hub

| Bug | Status | Broken PTS / sheet | Reference | Defect | Category / owner | Fix / verification |
|---|---|---|---|---|---|---|
| #7 [F]-to-prompt gap | OBSERVED adjacent | 09:20 bell, 13:05 bottle (A3) | KF075/KF091 tight keycap+text | `[F]` keycap far left of prompt text, large gap | UI/SHADER — prompt builder in `hud.gd` / interactables | pending |
| #8 Middle-den decoration dead prompt | REPORTED | Den centre, sheets 002–004 | Steam Den | Prompt has no target/effect | GDSCRIPT/LOGIC — `den_decoration_pedestal.gd` | pending |
| #9 Den decorations missing | REPORTED | Den walkthrough, sheets 002–004 | Steam Den (reference video) | Authored decorations absent | PARSER/DATA + SCENE/ASSET — `level_loader.gd`, `parse_tables.py` | pending |
| #10 Cheese wheel wrong spin | REPORTED | Den, sheets 003–004 | Steam Den | Wheel rotates wrong; chunks do not orbit | GDSCRIPT/LOGIC + SCENE/ASSET hierarchy — `level_loader.gd` | pending |
| #11 Wardrobe no highlight | REPORTED | Wardrobe approach, sheets 003–004 | Steam wardrobe | No approach highlight animation | UI/SHADER + GDSCRIPT — `den_wardrobe_area.gd`, `wardrobe_ui.gd` | pending |
| #12 Wardrobe white glow objects | REPORTED (same class as #63/#70) | Wardrobe, sheets 003–004 | Steam wardrobe | Bright glowing white objects | SCENE/ASSET material binding — `parse_materials.py`, `level_loader.gd` | pending |
| #13 Manor glows un-aimed | REPORTED | Map table, sheets 003–004 | Steam map table | Manor hemisphere glows without aim | GDSCRIPT/LOGIC — `den_map_table_area.gd` | pending |
| #14 Guildhall never glows | REPORTED | Map table, sheets 003–004 | Steam map table | Guildhall never highlights | GDSCRIPT/LOGIC — `den_map_table_area.gd` | pending |
| #15 Ledger static/incomplete | REPORTED | Ledger open, sheets 004–005 | Steam ledger | Static; lists uncompleted items | GDSCRIPT/LOGIC — `ledger_ui.gd` (anchor warn `:128`) | pending |
| #16 Map-table lamp dead | REPORTED | Map table lamp, sheets 003–004 | Steam lamp | No prompt, no turn-off animation | GDSCRIPT/LOGIC — `den_map_table_area.gd` | pending |
| #17 Candle flame sideways | REPORTED | Ledger candle, sheet_004 | Steam candle | Fire expands horizontally, not from wicks | SCENE/ASSET/GDSCRIPT — `vfx_manager.gd:234 spawn_candle_flame` | pending |
| #19 Gramophone no toggle | REPORTED | Den gramophone, sheets 003–004 | Steam gramophone | Cannot toggle on/off | GDSCRIPT/LOGIC — `audio_manager.gd` `toggle_gramophone` | pending |

## Cluster C / Milestone 5 — Geometry, signs, lighting, indoor weather

| Bug | Status | Broken PTS / sheet | Reference | Defect | Category / owner | Fix / verification |
|---|---|---|---|---|---|---|
| #29 Missing road | NOT OBSERVED 9:20–13:20 | checked 09:40–10:00, 10:50–11:00 | KF058; KF062 | Road present but flat grey slabs/read — material gap, not hole in slice | PARSER/DATA material if pursued — confirm in A1/A2 slices | pending |
| #30 Missing fence walls | NOT OBSERVED 9:20–13:20 | 09:45–09:55, 10:55 | KF058 iron fence on stone piers | Fence + piers present/continuous in slice | — confirm in A1/A2 | pending |
| #31 Cobble/grass clip | NOT OBSERVED 9:20–13:20 | 09:40–09:55 | KF058 | Wall present; only bush overhang at 09:45 | — confirm in A1/A2 | pending |
| #46 Signs rotated/floating/storey-scaled | OBSERVED strong | 11:20–11:30 `an3_685/690`; 12:05–12:15 `an3_725/730/735`; sheets 009 r3c1–c2, 010 r1c2–r1c4 | KF044 05:30 mounted horizontal | McDonough's/Romulant/Keleher/Macleod free-standing, 90° rotated, mirrored, several storeys, semi-transparent; KELVIN ghosted | GDSCRIPT/LOGIC sign transform (`level_loader.gd` cache `:137-138`, split `:2105`) + PARSER/DATA record rotation/scale | pending |
| #49 Spotlights through geometry | OBSERVED | 11:38 `an3_700`; 12:45 `an3_765`; 13:20 `an3_800`; 13:19–35, 15:25, 16:35, 17:10–15 (A4) | KF074 stopped by balcony; KF060/KF090 | Cones/slabs cross roofs, balconies, balustrades; hard disks, detached bulb sprites | GDSCRIPT/LOGIC light cull (`level_loader.gd`) + SCENE/ASSET beam mesh | pending |
| #50 Beam at 11:54 | OBSERVED | 11:50 `an3_712`; 11:54 `bug50_11m54s_012/013`; 11:55/12:00; recurs 11:10, 12:40, 13:20; later 17:20–17:44 | KF057 ornate gate lantern | ~2 m pure-white emissive cylinder + glass globe, detached/oversized; later: 5 ceiling tubes at 45° with detached caps, case cone through glass | SCENE/ASSET material (metal arm→white emissive) + GDSCRIPT transform (`level_loader.gd` `SM_LightBeam :25-40`) | pending |
| #54 Shed door = glass only | NOT OBSERVED confirmed | candidates 09:20–09:25 carriage, 10:05 detached glass panel | KF044; KF063 | Neither candidate is a clean shed-door match | — needs A1/A2 + scene dump | pending |
| #60 Red grass at wall lights | PARTIAL | 09:40 `an3_580`; 13:00 `an3_780` red disk | KF058 normal planter; KF064 sconces | Saturated blooming red planter bases 09:40; hard red disk on cellar wall | PARSER/DATA emissive/material or SCENE/ASSET | pending |
| #61 Rain indoors | OBSERVED strong | carriage 09:20–25; safehouse 12:45–13:00; Guildhall hall 15:04–15:12 (904–912); white-out 17:31 | KF064 dry interior; KF074 haze only | Rain streaks + dense fog inside enclosed rooms | GDSCRIPT/LOGIC — `weather_visuals.gd:153-156` documented 4x4/~15 m roof probe (approximate) or PARSER preset | pending |

## Cluster D / Milestone 6 — Player, gadgets, death

| Bug | Status | Broken PTS / sheet | Reference | Defect | Category / owner | Fix / verification |
|---|---|---|---|---|---|---|
| #24 Slot 3 unassignable; HUD 1,2,4 | REPORTED | Wardrobe/HUD, sheets 003–005 | Steam slots 1–4 | Slot 3 cannot be assigned | GDSCRIPT/LOGIC — `wardrobe_ui.gd:82-105,243-365`, `hud.gd:400-406`, `save_system.gd:386-391` | pending |
| #25 Smoke arc always visible | REPORTED | Gadget aim, sheets 005–007 | Steam smoke throw | Throw arc always shown | GDSCRIPT/LOGIC — `thief_character.gd` smoke trajectory | pending |
| #26 Viscete selective highlight | REPORTED | Thief Vision, sheets 005–007 | Steam crystal highlights all | Only some threats/loot highlighted | GDSCRIPT/LOGIC — `xray_overlay.gd:93,180`, `thief_character.gd` | pending |
| #34 Thief Vision never ends | REPORTED | Stow crystal, sheets 005–007 | Steam vision ends on stow | Vision persists after stow | GDSCRIPT/LOGIC — `xray_overlay.gd`, `hud.gd:199,526` | pending |
| #27 Zipwire instant crank | REPORTED | Zipwire hold, sheets 005–007 | Steam mantle-then-crank | Hold-to-pull immediately cranks | GDSCRIPT/LOGIC — `thief_character.gd` zipwire, `input_actions.gd` | pending |
| #28 Cancelled crank locks LMB | REPORTED | Cancel crank, sheets 005–007 | Steam re-hold works | LMB hold locked out after cancel | GDSCRIPT/LOGIC — input gating `input_context.gd` | pending |
| #45 Death/respawn cinematics | OBSERVED missing | 13:40 (820) countdown; 13:55 (835) KO; 14:00 (840) respawn floor-pitched; 2nd 15:48–52 | KF053–56, KF067–70, KF099–101 | No fall, no 3rd-person body, no portal; instant teleport, camera pitched at floor; countdown clipped behind toast | GDSCRIPT/LOGIC death camera + UI/SHADER countdown z-order — `mission_controller.gd`, `hud.gd:291-302` | pending |
| #52a Shift darts backwards | REPORTED | Sprint start, sheets 005–007 | Steam forward sprint | Backward dart before sprint | GDSCRIPT/LOGIC — `thief_character.gd` sprint/dodge, `animation_library.gd`; see also error.log missing dodge clips (`thief_character.gd:4819`) | pending |
| #52b Damage indications missing | PARTIAL via #64/#65 | red tint 10:55–11:08, 12:31–12:39 (A3 NEW-3-3); KO overlays 13:40–14:00 | Steam damage feedback | Tint persists without source; no directed damage indication seen | UI/SHADER + GDSCRIPT overlay fade — `hud.gd` damage feedback | pending |

## Cluster E / Milestone 7 — Turrets, Evil Eyes, NPCs

| Bug | Status | Broken PTS / sheet | Reference | Defect | Category / owner | Fix / verification |
|---|---|---|---|---|---|---|
| #35 Purple orb above gate | NOT OBSERVED 9:20–13:20 | checked 10:55 gate, 12:15 street, 13:20 foyer | KF060 rooftop spotlight; KF074 downlight | No orb; only floor pool 13:20 / violet wash 11:05 | — confirm in A2 slice (5:20–9:20) | pending |
| #36 Turret breakage (general) | REPORTED | turret encounters, sheets 006–007 | Steam turrets | Broad breakage (see #37–#42, #53) | GDSCRIPT/LOGIC — `security_turret.gd`, `device_layer.gd` | pending |
| #37 No detection fade | REPORTED | turret tracking, sheets 006–007 | Steam white→yellow→blink→red | No fade sequence | GDSCRIPT/LOGIC light state machine — `security_turret.gd:37-57` | pending |
| #38 Pitch vs yaw-only | REPORTED | turret rotation, sheets 006–007 | Steam yaw-only | Turrets pitch | GDSCRIPT/LOGIC — `security_turret.gd` tracking | pending |
| #39 Light/switch left behind | REPORTED | turret rotation, sheets 006–007 | Steam attached light/switch | Rotating head leaves light/switch behind | SCENE/ASSET hierarchy — `security_turret.gd`, `device_geometry.gd` | pending |
| #40 Switches detach | REPORTED | turret power, sheets 006–007 | Steam attached switches | Power switches not kept attached | SCENE/ASSET hierarchy — `security_turret.gd` | pending |
| #41 No disable prompt/anim | REPORTED | turret disable attempt, sheet_007 | Steam disable prompt | Prompt + animation missing | GDSCRIPT/LOGIC + UI — `security_turret.gd`, `hud.gd` prompt | pending |
| #42 Turrets clip each other | REPORTED | clustered turrets, sheets 006–007 | Steam separated turrets | Turrets interpenetrate | PARSER/DATA placement or SCENE/ASSET — `level_loader.gd` turret_heads, `parse_devices.py` | pending |
| #53 Blue-ball projectiles | REPORTED | turret fire, sheets 006–007 | Steam authored projectile | Blue balls instead of authored mesh | SCENE/ASSET — `turret_projectile.gd:2-20,100-184` | pending |
| #55 Balcony Evil Eyes + spotlight | OBSERVED (two halves) | A3: absent at foyer balcony 13:10–13:20; A4: bare pink spheres 13:12–13:38, 15:05, 15:20–15:45, 16:40, 16:56 | KF074 15:45; KF072 14:25; KF076 16:10 | A3 location: fixtures + purple-red downlight absent. A4 locations: ~0.3 m bare pink/purple spheres, no housing/lens/bracket; X-ray blobs fill screen | SCENE/ASSET placement/mesh + UI/SHADER X-ray — `alarm_eye.gd`, `mission_controller.gd`/`level_loader.gd` spawn | pending |
| #56 NPC no reaction | PARTIAL | maid 15:15–15:21 (915–921) | KF094 31:50 guard reaction | Head-turn only, walks away; no startle/flee/alarm | GDSCRIPT/LOGIC civilian tree — `guard_ai.gd`/`civilian_npc`, StateTree | pending |

## Cluster F / Milestone 8 — Interactables, loot, bottles, cases

| Bug | Status | Broken PTS / sheet | Reference | Defect | Category / owner | Fix / verification |
|---|---|---|---|---|---|---|
| #32 Car alarm prompt | OBSERVED missing | 16:00–16:03 (960–963), sheet_013 r1c1–c2 | KF045 05:40 `[X] INTERACT` | Flush at car, no prompt; only zipwire prompts | GDSCRIPT/LOGIC focus/Area3D — `street_car.gd:100-110` exposes prompt, path never fires | pending |
| #33 Bottles floating | OBSERVED (A4); NOT OBSERVED (A3) | 14:24 (864) 2 m over balustrade; 15:27 (927); 15:50 (950) ≥3 over tables; 16:11 (971) by lamp post | KF075 upright; KF091 carried | Bottles hover with no support | PARSER/DATA spawn pivot or GDSCRIPT — `world_pickup.gd`, `parse_spawners.py` | pending |
| #43 Loot floats/rotates | OBSERVED float; rotation unproven | bell 09:20–09:26 floats 30–50 cm; 15:50 floating bottles/card | KF091; KF075 | Float confirmed; continuous rotation not provable in stills in either slice | GDSCRIPT/LOGIC — `loot_item.gd` spawn/hover offset | pending |
| #44 Loot hold varies | PARTIAL | bell tap vs jug ring on prop base (A3); no hold meter on case/bottle takes (A4) 15:28–34, 17:07–09 | KF075/KF083/KF091 | Inconsistent hold rule + wrong ring anchor; release `[RMB] DROP` works | GDSCRIPT/LOGIC — `loot_item.gd:34,301`, `world_pickup.gd` + UI prompt anchoring | pending |
| #47 Bottle pickup anim | OBSERVED | jug pops to camera slot 12:26–29 (A3); bottle floats unsupported 17:07–09 (A4) | KF091 hands on bottle | No hand contact, no raise animation; ~1.5–2x scale (A3) | GDSCRIPT/LOGIC — `world_pickup.gd` carry prop + SCENE/ASSET scale/pivot | pending |
| #48 Bottle throwing | NOT OBSERVED | carry only 12:26–12:30; nearest throw-like pose 18:03 (1083) no flight | KF091 (drop only; no throw KF) | Leaves hand in no examined frame | GDSCRIPT/LOGIC — `thrown_bottle.gd:2-36,76-77`, `thief_character.gd` throw input | pending; 60 fps recheck 18:02–18:04 in M8 |
| #52c Pressure plates | PARTIAL | red rects 12:45/13:05 (A3); tilted red slabs 15:18 (918), 16:49 (1009), 17:20 (1040) (A4) | KF071 bolted hatch (identity disputed) | Untextured/tilted 10–20 cm proud; trap/reset never exercised on camera | SCENE/ASSET material/transform + GDSCRIPT — `pressure_plate.gd:2-10,58,113` | pending; identity check vs rugs in M8 |
| #57 Display case | OBSERVED | case 15:28–34 (928–934); 17:20 (1040) | KF078/KF079/KF108 | Glass = opaque grey noise / blue gradient; lid hinges (not slides); contents unreadable blob; stacked prompts; floating `OPENED` label | SCENE/ASSET glass + UI/SHADER prompt stack — `loot_container.gd`, `level_loader.gd` case spawn | pending |
| #58 Lockpick may fail | NOT OBSERVED | nearest 15:28, 18:00 desk `LOCK LEVEL 2`; no attempt on camera | KF108/KF109 | Failure/success branches unexercised in A3/A4 | GDSCRIPT/LOGIC — `loot_container.gd`, `hud.gd` minigame | pending; exercise in M8 |

## New defects (#63+) from Milestone 1

Analyst NEW ids renumbered sequentially; NEW-4-1 merged into #23 and NEW-4-2 merged with NEW-3-2 (#64). Owner milestones follow cluster mapping in `docs/NOTES.md`.

| Bug | Source | PTS / evidence | Defect | Category / milestone |
|---|---|---|---|---|
| #63 Held crystal opaque white | NEW-3-1 | continuous 09:20–13:20 (`an3_560/765/800/785`) | Flat opaque grey-white icosphere ~40 cm, no translucency/facets/pink core; occludes lower-right view | SCENE/ASSET material (PARSER/DATA record) — M6/M5; same class as #12 |
| #64 HUD text double-drawn | NEW-3-2 + NEW-4-2 | 09:20, 10:00, 12:45, 13:20; pause 15:45/18:10; all A4 frames | Mission/objective + pause/respawn text rendered twice offset ~8 px; not shadow | UI/SHADER `hud.gd` duplicate label — M3 |
| #65 Red tint sticks w/o damage | NEW-3-3 | 10:55–11:08, 12:31–12:39 (health near-full); shared overlay at real KO 10:30 | Uniform saturated red for many seconds, clears without respawn | UI/SHADER + GDSCRIPT/LOGIC fade/trap reset — M6 (with #52b/#52c) |
| #66 Bare white gate globes | NEW-3-4 | 09:55–10:00, 10:55 gate pillars | Blown-out white globes, metal body/bracket missing | SCENE/ASSET material/asset — M5 |
| #67 Flat grey void sky | NEW-3-5 | exteriors 09:40–12:40 | Uniform grey-green, no stars/moon/gradient vs KF057/KF058 blue night | SCENE/ASSET sky or GDSCRIPT fog override — M5 |
| #68 Cyan floating quad | NEW-3-6 | 11:05–12:50 various doorways (`an3_665`..`an3_770`) | Small flat cyan camera-facing rect, ragged edges, failed texture/marker | UI/SHADER or PARSER/DATA missing texture — M5/M3, needs scene dump |
| #69 Cyan disc burst indoors | NEW-4-6 | 13:48–13:51 (828–831) | ~12 opaque cyan discs pop around player ~2 s, no emitter; not bottle impact | SCENE/ASSET particle texture/scale — M6/M5 |
| #70 Magenta vines ward | NEW-3-7 | 13:10–13:15 (`an3_790/795`) | Giant magenta tentacles, no thorns/leaves/mist vs KF072 green vines + purple veil | PARSER/DATA/SCENE/ASSET swap — `vfx_manager.gd` green vines vs purple ward — M5/M7 |
| #71 White shelf frame | NEW-3-8 | cellar 13:00 (`an3_780`) | Shelving frame flat glowing white, no wood/metal; jars textured | SCENE/ASSET material slot — M5 |
| #72 Thick gold loot outline | NEW-3-9 | 09:20 bell, 12:15 bottle, 13:05 bottle | ~4–6 px solid gold sticker border obscures silhouette | UI/SHADER — `loot_item.gd` `set_highlighted` — M8 |
| #73 Maid glowing white eye | NEW-4-3 | 15:18 (918) crop | Left eye pure-white glowing crescent, right eye normal | SCENE/ASSET eye material (vs sconce specular) — M7, with #56 |
| #74 Stacked skull POI distances | NEW-4-4 | 15:50/15:52, 14:05 (`hi/t950/t952/t845`) | `99m/92m/69m/65m` overprinted; impossible 2,110 m / 1,126 m values | UI/SHADER or GDSCRIPT POI layout/units — M3/M6 |
| #75 Prompt keycaps detach/duplicate | NEW-4-5 | 13:35, 15:27/15:29, 17:07, 18:03 | Two F caps, RMB cap ~200 px from `DROP`, rows overlap | UI/SHADER — with #7/#44 — M3/M8 |
| #76 Bloom white-out hides prompts | NEW-4-7 | 13:29 (809), 17:31 (1051), 13:20 (800) | Fixture blows to white blob hiding `POWER ON` prompt; gallery washes white | SCENE/ASSET light energy/bloom — M5 |
| #77 Oversized FP arm | NEW-4-8 | 18:03 (1083) | Left arm/forearm 2–3x human scale to screen centre over interactable | SCENE/ASSET rig scale or GDSCRIPT pose — M6 (with #48) |
| #78 Pause backdrop not blurred | NEW-4-9 | 15:45 (945), 18:10 (1090) | Dimmed but sharp vs KF107 defocus; contradicts `hud.gd:340-342` claim | UI/SHADER — M3 (with #62) |

## Cross-cutting log evidence (Milestone 0, `error.log`)

- Null-material errors ×24 + flat-white `MI_Default_White`/`BasicShapeMaterial` warnings + missing `slot_map` for `SM_Urban_Ext_WindowB_Closed_4x6`: candidate upstream for #12/#63/#66/#71 white-asset class. Confirm binding in M2/M5, do not assume.
- Missing FP clips `dodge` ×45 / `jump_dodge` ×4 (`thief_character.gd:4819`): candidate for #52a and sprint/dodge feel (#25/#27/#28 input family). Confirm manifest/retarget in M2/M6.
- Ledger non-equal anchors (`ledger_ui.gd:128`): candidate for #15/#18. Hearing clamps, nav degradations, 7 leaked Texture RIDs at shutdown: record for M9 log-cleanliness, not gameplay blockers alone.

## Open confirmations before Milestones 3–8 close each bug

1. Analyst 1 (0:00–5:20) and Analyst 2 (5:20–9:20) exact-PTS reports still pending at merge: confirm or revise #1–#6, #8–#20, #24–#28, #34–#42, #53, #29–#31, #35, #54.
2. #48 needs 60 fps extraction 18:02–18:04; #58/#59 need an on-camera lockpick attempt; #62 needs an outdoor rain pause. None closed on A3/A4 evidence.
3. #52c identity (plate vs rug/ottoman) and trap/reset need an extracted-actor/scene check; #54 candidates need a scene dump; #68 cyan quad needs node identification.
4. Every multi-cluster shared file (`level_loader.gd`, `mission_controller.gd`, `hud.gd`, `thief_character.gd`, `game_state.gd`, `input_*`, `vfx_manager.gd`, `tools/parse_*.py`) stays single-owner per `docs/NOTES.md` order; parser fixes land in M2 before scene lanes consume them.
5. No `make` QA gates were run for M1 (moratorium to M10). Verification here is ffmpeg frame/sheet evidence only.
