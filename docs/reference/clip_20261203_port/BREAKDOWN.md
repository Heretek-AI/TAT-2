# Visual-Only Breakdown — Port run `TAT-2 2026-12-03 17-46-43.mp4`

Continuous visual account `00:00.00–05:42.37` (21 segments `PS01`–`PS21`,
boundaries per `KEYFRAME_INDEX.md` section 2). No audio column exists in this
ingest by instruction. Every claim cites a timestamp + keyframe filename; the
video wins over docs; nothing is marked verified unless seen in a frame.
`FULL` = `1920x1080` file read; `SURVEY` = 480px montage/contact pixels only.

## Segment table (visual only)

| SegID | Start | End | Scene/UI State | Visual Summary | Linked Keyframes |
|---|---|---|---|---|---|
| **PS01** | `00:00.00` | `00:05.00` | Main menu | `Mac Neish Jeweller` neon, idle guard, car, `PLAY` focused; rain as sparse thick vertical bars (FULL) | `PCKF01_00m02s_main_menu.jpg` |
| **PS02** | `00:05.00` | `00:10.00` | Loading → Den entry | Illustrated loader into timber Den (SURVEY) | — |
| **PS03** | `00:10.00` | `00:40.00` | Den hub map table | Guildhall card + white glowing token, toggles to Elway card ~`00:34` (SURVEY); wardrobe corner visited, Wardrobe UI never opened (FULL `PCKF04`) | `PCKF02_00m13s_den_hub.jpg`, `PCKF03_00m25s_den_table.jpg`, `PCKF04_00m37s_den_corner_ledger.jpg` |
| **PS04** | `00:40.00` | `00:46.00` | Mission select + confirm | Contract list, `Join Mission with these settings?` modal (FULL) | `PCKF05_00m43s_mission_select.jpg` |
| **PS05** | `00:46.00` | `00:57.00` | Mission prep countdown | `MISSION STARTING IN 4...`, Solo/Novice, Spider under moon (FULL) | `PCKF06_00m50s_mission_prep.jpg` |
| **PS06** | `00:57.00` | `01:27.00` | Loading screens | Illustrated skyline loader (SURVEY) | `PCKF07_01m06s_loading.jpg` |
| **PS07** | `01:27.00` | `01:31.00` | Briefing letter | Parchment over safe-room backdrop (SURVEY, `scan/check_88to96.jpg`) | — |
| **PS08** | `01:31.00` | `01:37.00` | Safe-room portal | Green/purple portal outline, posters, gun (SURVEY+) | `PCKF08_01m32s_saferoom_spawn.jpg` |
| **PS09** | `01:37.00` | `01:50.00` | Exit street | Wet street, moon, wall lamp (SURVEY) | `PCKF09_01m38s_exit_street.jpg` |
| **PS10** | `01:50.00` | `02:08.00` | Gate + orb + chain | Arch + small orb (FULL `PCKF10`); giant purple orb + chain + `CRANK` ring (FULL `PCKF11`) | `PCKF10_01m54s_guildhall_gate_orb.jpg`, `PCKF11_02m01s_gate_purple_orb.jpg` |
| **PS11** | `02:08.00` | `03:02.00` | Alley/courtyard loop | Walled alley, neon truck street, wet street (SURVEY) | `PCKF12_02m20s_walled_alley.jpg`, `PCKF13_02m45s_neon_truck_street.jpg`, `PCKF14_02m58s_street_rain_ground.jpg` |
| **PS12** | `03:02.00` | `03:25.00` | Turret + courtyard sign | White-eye turret, attached handles, no prompt (FULL `PCKF15`); translucent `MCDONOUGH'S` billboard (FULL `PCKF16`) | `PCKF15_03m10s_turret_wide.jpg`, `PCKF16_03m20s_courtyard_sign.jpg` |
| **PS13** | `03:25.00` | `03:42.00` | Turret beam + MACLEOD | Second turret, white beam, orange sign, statue blowout (FULL `PCKF17`); street (SURVEY `PCKF18`) | `PCKF17_03m28s_turret_beam_macleod.jpg`, `PCKF18_03m36s_street_after_turret.jpg` |
| **PS14** | `03:42.00` | `04:20.00` | Dark streets/yard | Lamp streets, hanging cloth, courtyard wall; no guards (SURVEY) | `PCKF19_04m00s_dark_street_lamp.jpg`, `PCKF20_04m13s_yard_hanging_cloth.jpg`, `PCKF21_04m23s_courtyard_wall.jpg` |
| **PS15** | `04:20.00` | `04:45.00` | Facade cable + orbs | Cable anchor, three purple orbs, clocktower, intact viewmodel (FULL) | `PCKF22_04m31s_facade_cable_orbs.jpg` |
| **PS16** | `04:45.00` | `04:56.00` | Tank yard + beige flash | Tanks, trucks, distant turret, red alarm lights; cream wash + `[F] POWER OFF` (FULL `PCKF23`) | `PCKF23_04m51s_beige_flash.jpg`, `scan/hunt_285to292.jpg` |
| **PS17** | `04:56.00` | `05:14.00` | Rain street + roof | Shed-door white bar (FULL `PCKF24`); roof, clocktower, sparse rain, intact gun (FULL `PCKF25`) | `PCKF24_05m00s_rain_street.jpg`, `PCKF25_05m08s_roof_rain_clocktower.jpg` |
| **PS18** | `05:14.00` | `05:33.00` | Cream door + truck yard | Cream door + `OPEN`/`LOCK` + wall turret (FULL `PCKF26`); trucks, conduit, purple + red orbs (FULL `PCKF27`) | `PCKF26_05m20s_door_cream_open_lock.jpg`, `PCKF27_05m26s_truck_escape.jpg` |
| **PS19** | `05:33.00` | `05:39.00` | Terrace balustrade | Exterior stone balustrade (SURVEY) | `PCKF28_05m38s_terrace_balustrade.jpg` |
| **PS20** | `05:39.00` | `05:41.50` | Pause menu | Four-button modal, build footer (FULL) | `PCKF29_05m40s_pause_menu.jpg` |
| **PS21** | `05:41.50` | `05:42.37` | Recording end | OBS window on desktop, not game (SURVEY) | `scan/end_339to342.jpg` |

## EVENT_TAG table (reported-bug mapping)

Verdict key: `VERIFIED` = seen in a FULL frame; `PARTIAL` = partly seen;
`NOT-VISIBLE` = absent from all 29 keyframes + surveys, reason given.

| Tag | Verdict | Timestamp(s) | Keyframe(s) | Evidence / Reason |
|---|---|---|---|---|
| rain-fidelity | VERIFIED (degraded) | `00:02`, `03:20`, `05:00`, `05:08` | `PCKF01`, `PCKF16`, `PCKF24`, `PCKF25` | Rain renders as sparse thick vertical bars/streaks, not dense streaks |
| den-atmosphere | VERIFIED | `00:13`, `00:25`, `00:37` | `PCKF02`, `PCKF03`, `PCKF04` | Dim warm Den, moon shaft, map table; wardrobe-corner item lamps blown white |
| mission-ui-select | VERIFIED | `00:43` | `PCKF05` | Contract list `#01`–`#16` + `Join Mission with these settings?` modal + co-op rows |
| map-table-manors | PARTIAL | `00:13`, `00:34–00:38` | `PCKF02` (+ `scan/gap_14to38.jpg`) | Guildhall token glows white when selected; Elway card selectable in survey but Elway token glow NOT-VERIFIED in any FULL frame |
| guard-patrol-outside | NOT-VISIBLE | whole run | — | Zero guard NPCs in 29 keyframes + both surveys; route stays exterior; log spawned 4 guards (`parity_approx`) but none enter camera view |
| searchlight-orbs | VERIFIED | `01:54`, `02:01`, `03:20`, `04:31`, `05:26` | `PCKF10`, `PCKF11` (giant), `PCKF16`, `PCKF22` (three), `PCKF27` (purple + red) | Unlit-lens purple spheres (one filling frame at `02:01`) plus one red orb at `05:26` |
| ground-textures | VERIFIED (flat) | `03:10`, `03:28`, `05:26` | `PCKF15`, `PCKF17`, `PCKF27` | Flat low-detail flags/cobbles/dirt patches |
| hud-ui | VERIFIED (gaps) | `03:10`+, `05:40` | `PCKF15` (red HP bar full-width artifact, clipped `(0/1)` timer), `PCKF29` (footer `1.5.148559 Novice 2752755…`) | HP bar, objective text, hotbar, compass, prompts render; bar/objective text glitched |
| truck-ladder | PARTIAL | `05:26`, `04:51` area | `PCKF27` (two trucks + diagonal wall-to-fence conduit, no prompt), `scan/hunt_285to292.jpg` (tank tower) | Trucks present; extended-ladder state and any ladder prompt NOT-VERIFIED in any frame |
| turret-detection | PARTIAL | `03:10`, `03:28` | `PCKF15` (white eye lens + lower lamp), `PCKF17` (statue head blowout) | White ball present; white→yellow→flashing-yellow transitions NOT-VISIBLE |
| turret-handles | NOT-VISIBLE (as floating) | `03:10`, `05:20` | `PCKF15` (handles attached at sides), `PCKF26` (wall-mounted turret) | Handles read attached/mounted; floating state not observed in any frame |
| turret-prompt | ABSENT at turrets | `03:10`, `03:28` | `PCKF15`, `PCKF17` (no `[F]` anywhere) | No on/off prompt near either turret; prompt system works elsewhere (`[F] POWER OFF` `04:51` `PCKF23`; `[F] OPEN`/`[HOLD] LOCK` `05:20` `PCKF26`) |
| guildhall-stairs-ceiling | NOT-VISIBLE | whole run | — | Route never enters the interior; no staircase in any frame (`PCKF28` terrace is exterior balustrade) |
| grappling-hook | FUNCTIONAL in frames | `02:01`, `04:31` | `PCKF11` (chain + `CRANK [LMB]` ring), `PCKF22` (balustrade cable anchor) | Hook fires/anchors with UI feedback; viewmodel intact; breakage NOT-OBSERVED |
| zipwire-reload-anim | NOT-VISIBLE | whole run | — | No reload animation or model contortion in any frame; viewmodel static/intact (`PCKF11`, `PCKF22`, `PCKF24`, `PCKF25`, `PCKF27`) |
| player-anims | LIMITED | `00:50` | `PCKF06` (Spider prep pose) + static 1P hands throughout | Only static 1P hands + prep-model pose visible (expected in 1P); no locomotion transitions and no guard NPC anims to judge |
| courtyard-sign | VERIFIED | `03:20` | `PCKF16` | Pale-cyan `MCDONOUGH'S HANDMADE STINGING NETTLE BEER` billboard floating before fence + fainter `CROMWANT SOAP` sign |
| shed-door-texture | VERIFIED (missing) | `05:20`, `05:00`, `04:51` | `PCKF26` (flat cream door wash), `PCKF24` (doorway white bar), `PCKF23` (cream wash) | Door surface renders as untextured cream; prompts still render on top |
| beam-slabs | VERIFIED (user-confirmed 2026-12-03) | `03:28`, `05:40` | `PCKF17` (stepped opaque white bar, notched segments), `PCKF29` (faint vertical streaks left of pause panel) | Horizontal searchlight reads as flat opaque bar with hard stepped segment joints instead of a falloff shaft; ~3 translucent vertical streak artifacts on the frame's left. Matches OPEN #313 (street white bars) / #239 (SM_LightBeam slabs). Log: `BEAM_FIX SM_LightBeam cards=134` |

Wardrobe/loadout + ledger (`JOURNAL`/`BLACK MARKET`) UIs never open in this run
(strap: `PS03` visits the map table and wardrobe corner only) — covered by
`PCKF02`–`PCKF04`, not by the 18 tags above.

## LOG-TRIAGE (`playest-1203.log (run engine log, out-of-tree)`, 371 lines)

- `SCRIPT ERROR`: **0** lines. Case-insensitive `ERROR`: **0** lines.
- `WARNING`: **0** lines matched (no `WARNING` strings in file).
- Guard spawn (**1** line): `TAT-2 guard spawn: selection=parity_approx_layer_bucket eligible=42 prepared=42 skipped=0 selected=4 from_prepared=4 backfilled=0`
- Spawners (**2** lines): `TAT-2 spawners: throwable=0 ammo=0 health=0 civilian=0` (den) and `TAT-2 spawners: throwable=133 ammo=45 health=5 civilian=3` (guildhall)
- Authored devices (**2** lines): `TAT-2 authored devices: 2 (acoustic_portal=2)` (den) and `TAT-2 authored devices: 903 (alarm_eye=60, goo_pipe=90, junction=11, light_beam=134, noise_alarm=96, power_switch=29, power_wall=9, pressure_plate=162, turret=229, vault_door=6, ward_blocker=36, ward_slow=41)` (guildhall)
- Light allocation (**2** lines): `TAT-2 light allocation: map=guildhall authored=914 kept=159 budget=159 forced=8 rooms=151/187 cell_m=16.0` and `TAT-2 gate lights: total=160 (generic=159 rect=1) budget=159 forced=8 hero_shadows=6`
- Mission-ready (**2** lines): `TAT-2 mission_ready map=thieves_den meshes=2434 lights=13 chunks=795` and `TAT-2 mission_ready map=guildhall meshes=64682 lights=160 chunks=6830`
- Supporting key lines (verbatim): `TAT-2 KF16 street car: root=(19.0, 18.5304, 66.3382) headlights=2 lens=true prompt=INTERACT`; `TAT-2 KF17 clocktower: placed GuildhallSkylineClocktower mat=/Game/Art/Environment/Skybox/Buildings/Materials/MI_DistantBuidingA`; `TAT-2 KF23 Macleod sign: nodes=3 emission=(1.0, 0.361, 0.078, 1.0) energy=4.0 source=/Game/Art/Effects/HotWire_Ride/M_Crystal_Glow`; `TAT-2 P1-SAFE dressing: anchor=(-13.3649, 24.4509, 78.842) portal=portal trigger=trigger lantern=lantern flyer=spider_flyer missing_meshes=0 missing_materials=0`; `TAT-2 escape markers: authored=14 spawned=14 grounded=14 connected=14 phase=main`; `TAT-2 loot containers: 125`; `TAT-2 run clock: map=guildhall mission=Mission.Guildhall.VaultHeist main_s=7200.0 main_source=mission_row endgame_s=1200.0 endgame_source=project_settings`; `TAT-2 exposure: preset=gloomy mode=AGX exposure=1.150`; `BEAM_FIX SM_LightBeam cards=134 axis=col2 length_slot=2 clamp=none max_scale=195.5291 max_length_m=19.944`.
