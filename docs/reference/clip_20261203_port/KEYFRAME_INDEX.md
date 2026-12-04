# Canonical Keyframe Index & Continuous Timeline — Port run `TAT-2 2026-12-03 17-46-43.mp4`

Visual-only port-ingest catalog for the live Godot-port run of mission
**Into the Lion's Den** (Den hub → prep → Guildhall exteriors).
Video wins over docs. No statement below is marked verified unless it was seen
in a listed frame. Audio is out of scope for this ingest: no audio rows exist
in this document (background YouTube audio on the capture machine is not game
signal).

Extraction method (structure mirrored from `clip_1795033698901`, tooling reused
in spirit): `ffmpeg` hybrid seek (fast pre-seek + accurate post-seek; pure
`-ss`-before-`-i` was proven to snap to the wrong keyframe on this file, e.g.
`t=92 s` first rendered the main menu), `scale=1920:1080:flags=lanczos`,
JPEG `-q:v 2`. All 29 frames probed at `1920x1080`.

Verification levels used in section 3: `FULL` = the `1920x1080` file itself was
read; `SURVEY` = content confirmed in 480px montage/contact-sheet pixels only
(scene ID, no fine detail claimed).

---

## 1. Clip Metadata Header (`ffprobe` verified, video-only)

| Property | Verified Value |
|---|---|
| **Source File** | `$HOME/Videos/gameplay 12-3-2026/TAT-2 2026-12-03 17-46-43.mp4` |
| **Container / Format** | `mov,mp4,m4a,3gp,3g2,mj2` (`major_brand: iso4`, `compatible_brands: iso4isomobs1iso2avc1mp41`, `encoder: OBS Studio (32.2.2)`) |
| **Format Duration** | `342.366667 s` (`05:42.37`, `start_time: 0.000000`) |
| **File Size** | `417,035,603` bytes (`397.7 MiB`) |
| **Overall Bitrate** | `9,744,771` bps (`9.74 Mbps`) |
| **Video Stream (`#0`)** | `h264` (`High`, level `5.1`), `3840x2160` (`16:9`) |
| **Video Frame Rate & Frames** | `r_frame_rate: 30/1`, `avg_frame_rate: 30/1`, `nb_frames: 10271`, `duration: 342.366667 s`, `bit_rate: 9,544,796` bps |
| **Video Colorimetry** | `pix_fmt: yuv420p`, `color_range: tv`, `color_space: bt709`, `color_transfer: bt709`, `color_primaries: bt709`, `chroma_location: left` (`8`-bit) |
| **Clean Keyframe Set** | `29` RGB JPEGs `1920x1080` (`lanczos`) under `docs/reference/clip_20261203_port/clean/`, total `5,113,319` bytes (`4.88 MiB`), max single file `247.8 KB` |

No audio stream is catalogued in this ingest (video-only metadata by instruction).

---

## 2. Complete Continuous Segment Table (`00:00.00–05:42.37`)

Strictly contiguous (`Seg[n].End == Seg[n+1].Start`). Sub-keyframe boundaries
are interpolated from the 6 s contact-sheet survey (`scan/contact_06s_tile8x8.jpg`)
and the 1 s hunt strips, so interior cuts carry approximately ±3 s confidence;
every `Linked Keyframes` anchor itself is frame-exact.

| SegID | Start | End | Scene/UI State | Visual Summary | Linked Keyframes |
|---|---|---|---|---|---|
| **PS01** | `00:00.00` | `00:05.00` | **Main menu** | `Mac Neish Jeweller` magenta/amber neon, idle guard in doorway, vintage car, `PLAY` focused; rain as sparse thick vertical bars | `PCKF01` (`00:02`) |
| **PS02** | `00:05.00` | `00:10.00` | **Loading → Den entry** | Illustrated skyline loader cutting into the timber Den hub | — |
| **PS03** | `00:10.00` | `00:40.00` | **Den hub map table** | `CONSTABLES' GUILDHALL` card selected (white glowing token), toggles to `ELWAY MANOR` ~`00:34`; wardrobe corner station visited but Wardrobe UI never opened | `PCKF02` (`00:13`), `PCKF03` (`00:25`), `PCKF04` (`00:37`) |
| **PS04** | `00:40.00` | `00:46.00` | **Mission select + confirm** | Contract list `#01`–`#16`, `#02 Into the Lion's Den`; `Join Mission with these settings?` modal, `[SPACE] PREPARE FOR MISSION` | `PCKF05` (`00:43`) |
| **PS05** | `00:46.00` | `00:57.00` | **Mission prep countdown** | `MISSION STARTING IN 4...`, Solo/Novice, Cleanout Heist 55 min, Spider model under moon | `PCKF06` (`00:50`) |
| **PS06** | `00:57.00` | `01:27.00` | **Loading screens** | Illustrated Kilcairn skyline loader | `PCKF07` (`01:06`) |
| **PS07** | `01:27.00` | `01:31.00` | **Briefing letter** | Parchment briefing over safe-room backdrop | — (`scan/check_88to96.jpg`) |
| **PS08** | `01:31.00` | `01:37.00` | **Safe-room escape portal** | Green/purple portal outline, wanted posters, grappling gun in hand | `PCKF08` (`01:32`) |
| **PS09** | `01:37.00` | `01:50.00` | **Exit street, moon** | Wet street under moon, MALLEOD/KEI signs, wall lamp | `PCKF09` (`01:38`) |
| **PS10** | `01:50.00` | `02:08.00` | **Gate arch + orb + chain** | `CONSTABLE'S GUILDHALL` arch, small purple orb (`01:54`), giant purple orb + chain + `CRANK [LMB]` (`02:01`) | `PCKF10` (`01:54`), `PCKF11` (`02:01`) |
| **PS11** | `02:08.00` | `03:02.00` | **Alley/courtyard loop** | Walled alley, pink-neon truck street, rain-wet street | `PCKF12` (`02:20`), `PCKF13` (`02:45`), `PCKF14` (`02:58`) |
| **PS12** | `03:02.00` | `03:25.00` | **Turret + courtyard sign** | Turret close-up white eye (`03:10`); translucent `MCDONOUGH'S`/`CROMWANT SOAP` billboards (`03:20`) | `PCKF15` (`03:10`), `PCKF16` (`03:20`) |
| **PS13** | `03:25.00` | `03:42.00` | **Turret beam + MACLEOD** | Second turret, horizontal white light beam, orange `MACLEOD` sign, statue head blowout | `PCKF17` (`03:28`), `PCKF18` (`03:36`) |
| **PS14** | `03:42.00` | `04:20.00` | **Dark streets/yard** | Lamp-lit streets, yard with hanging cloth, courtyard wall; no guards on camera | `PCKF19` (`04:00`), `PCKF20` (`04:13`), `PCKF21` (`04:23`) |
| **PS15** | `04:20.00` | `04:45.00` | **Facade cable + orbs** | Zipwire cable anchor on balustrade, clocktower haze, three purple orbs (`04:31`) | `PCKF22` (`04:31`) |
| **PS16** | `04:45.00` | `04:56.00` | **Tank yard + beige flash** | Water-tank tower, vintage trucks, distant turret, red alarm lights; cream full-screen wash + `[F] POWER OFF` (`04:51`) | `PCKF23` (`04:51`), `scan/hunt_285to292.jpg` |
| **PS17** | `04:56.00` | `05:14.00` | **Rain street + roof** | Shed-door white bar (`05:00`); tiled roof, clocktower, sparse rain (`05:08`) | `PCKF24` (`05:00`), `PCKF25` (`05:08`) |
| **PS18** | `05:14.00` | `05:33.00` | **Cream door + truck yard** | Flat-cream door + `[F] OPEN`/`[HOLD] LOCK` + wall turret (`05:20`); two trucks, conduit, purple + red orbs (`05:26`) | `PCKF26` (`05:20`), `PCKF27` (`05:26`) |
| **PS19** | `05:33.00` | `05:39.00` | **Terrace balustrade** | Exterior stone balustrade terrace | `PCKF28` (`05:38`) |
| **PS20** | `05:39.00` | `05:41.50` | **Pause menu** | `RESUME`/`SETTINGS`/`RETURN TO THIEF'S DEN`/`QUIT TO DESKTOP`, footer `1.5.148559 Novice 2752755…` | `PCKF29` (`05:40`) |
| **PS21** | `05:41.50` | `05:42.37` | **Recording end** | OBS Studio window on desktop (capture artifact, not game) | `scan/end_339to342.jpg` |

---

## 3. Keyframe Extraction Table (`PCKF01–PCKF29`)

All files live in `docs/reference/clip_20261203_port/clean/`.

| KF_ID | Timestamp_Exact | Segment | Filename | Resolution | Size_KB | Level | Verified_OnScreen_Text | Key_Observed_Elements |
|---|---|---|---|---|---|---|---|---|
| `PCKF01` | `00:02.00` | `PS01` | `PCKF01_00m02s_main_menu.jpg` | `1920x1080` | `167.1` | FULL | `Thick As Thieves 2 (DEBUG)`; `Mac Neish` / `Jeweller`; `PLAY`, `SETTINGS`, `CREDITS`, `QUIT`, `PLAY TUTORIAL` | Menu street, neon, idle guard, car, cursor on `PLAY`, rain as thick vertical bars |
| `PCKF02` | `00:13.00` | `PS03` | `PCKF02_00m13s_den_hub.jpg` | `1920x1080` | `214.1` | FULL | `CONSTABLES' GUILDHALL`; `Difficulty: Novice H`; `Mode: Solo R`; `Prepare for Mission F`; `The Spider` | Map table, white glowing Guildhall token + brown token, bust, lamp, `WANTED` posters, moon shaft |
| `PCKF03` | `00:25.00` | `PS03` | `PCKF03_00m25s_den_table.jpg` | `1920x1080` | `214.5` | SURVEY | `CONSTABLES' GUILDHALL` card | Same map-table framing as `PCKF02` |
| `PCKF04` | `00:37.00` | `PS03` | `PCKF04_00m37s_den_corner_ledger.jpg` | `1920x1080` | `148.6` | FULL | `The Spider`; compass `SW` | Wardrobe corner: open armoire/vanity, blown-white item lamps, gramophone, rug, 1P hands + grappling gun; Wardrobe UI never opened |
| `PCKF05` | `00:43.00` | `PS04` | `PCKF05_00m43s_mission_select.jpg` | `1920x1080` | `211.2` | FULL | `Join Mission with these settings?` / `Difficulty: Novice` / `Mode: Solo`; `[SPACE] PREPARE FOR MISSION`; `[ESC] CANCEL`; `#02 Into the Lion's Den`; `FREE PLAY: GUILDHALL CLEANOUT [G]`; `CLEANOUT HEIST [C]`; `DEPLOY CONTRACT`; `CLOSE [ESC]` | Contract list `#01`–`#16`, difficulty dropdown `Novice (1)`, `Host Co-op` / `127.0.0.1` / `Join Co-op` / `Solo Mode` |
| `PCKF06` | `00:50.00` | `PS05` | `PCKF06_00m50s_mission_prep.jpg` | `1920x1080` | `247.8` | FULL | `MISSION STARTING IN 4...`; `Mode: Solo`; `Difficulty: Novice`; `CONSTABLES' GUILDHALL`; `Cleanout Heist`; `Time Limit: 55 minutes`; `Into the Lion's Den`; `Active contract: Into the Lion's Den`; `Target: Vistara Files`; `READY`; `The Spider`; `[F] UNREADY`; `[ESC] BACK` | Location/mission/contract cards, gate preview, Spider model under moon |
| `PCKF07` | `01:06.00` | `PS06` | `PCKF07_01m06s_loading.jpg` | `1920x1080` | `241.5` | SURVEY | `LOADING...` | Illustrated skyline loader |
| `PCKF08` | `01:32.00` | `PS08` | `PCKF08_01m32s_saferoom_spawn.jpg` | `1920x1080` | `170.2` | SURVEY+ | Briefing parchment + green/purple portal edges | Safe-room, portal outline, wanted posters, grappling gun (via `scan/check_88to96.jpg` at 640px) |
| `PCKF09` | `01:38.00` | `PS09` | `PCKF09_01m38s_exit_street.jpg` | `1920x1080` | `151.0` | SURVEY | Mission HUD block | Wet exit street under moon, wall lamp, gun |
| `PCKF10` | `01:54.00` | `PS10` | `PCKF10_01m54s_guildhall_gate_orb.jpg` | `1920x1080` | `144.5` | FULL | `CONSTABLE'S GUILDHALL` (arch); `KELVIN`; `Mission: Into the Lion's Den (0/1) (19:26)`; `Steal the Vistara Files`; `The Spider`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Gate arch, lamp, small purple orb in sky, moon, grappling gun |
| `PCKF11` | `02:01.00` | `PS10` | `PCKF11_02m01s_gate_purple_orb.jpg` | `1920x1080` | `178.6` | FULL | `CRANK [LMB]` (ring); compass `NE`; `(£) 0`; `Mission: Into the Lion's Den (0/1) (19:19)`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Giant purple sphere over `...LES...` sign, chain, 1P hand + grappling gun (intact) |
| `PCKF12` | `02:20.00` | `PS11` | `PCKF12_02m20s_walled_alley.jpg` | `1920x1080` | `171.4` | SURVEY | Mission HUD block | Walled alley passage |
| `PCKF13` | `02:45.00` | `PS11` | `PCKF13_02m45s_neon_truck_street.jpg` | `1920x1080` | `187.4` | SURVEY | Pink neon sign; truck silhouette | Neon + truck street |
| `PCKF14` | `02:58.00` | `PS11` | `PCKF14_02m58s_street_rain_ground.jpg` | `1920x1080` | `187.4` | SURVEY | Mission HUD block | Rain-wet street, gun |
| `PCKF15` | `03:10.00` | `PS12` | `PCKF15_03m10s_turret_wide.jpg` | `1920x1080` | `137.9` | FULL | `Mission: Into the Lion's Den (0/1) (18:10)`; `Steal the Vistara Files`; `The Spider`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Turret front: white eye lens + lower lamp, side handles attached, grounded legs, spotlight pool; red HP bar full-width artifact; no `[F]` prompt |
| `PCKF16` | `03:20.00` | `PS12` | `PCKF16_03m20s_courtyard_sign.jpg` | `1920x1080` | `220.9` | FULL | `MCDONOUGH'S HANDMADE STINGING NETTLE BEER`; `CROMWANT SOAP`; compass `S`; `(18:00)` | Translucent pale-cyan billboard floating before fence, fainter second sign, lamps, small purple orb, rain streaks |
| `PCKF17` | `03:28.00` | `PS13` | `PCKF17_03m28s_turret_beam_macleod.jpg` | `1920x1080` | `200.8` | FULL | `MACLEOD`; compass `E`; `(17:52)` | Side-view turret, horizontal white light beam, orange `MACLEOD` sign, statue head blown white, red dots, stairs, bench, balustrade; no `[F]` prompt |
| `PCKF18` | `03:36.00` | `PS13` | `PCKF18_03m36s_street_after_turret.jpg` | `1920x1080` | `189.0` | SURVEY | Mission HUD block | Street past turret, lamp glow |
| `PCKF19` | `04:00.00` | `PS14` | `PCKF19_04m00s_dark_street_lamp.jpg` | `1920x1080` | `104.9` | SURVEY | Mission HUD block | Dark street, lamp pool |
| `PCKF20` | `04:13.00` | `PS14` | `PCKF20_04m13s_yard_hanging_cloth.jpg` | `1920x1080` | `167.5` | SURVEY | Mission HUD block | Yard with hanging tan cloth, gun |
| `PCKF21` | `04:23.00` | `PS14` | `PCKF21_04m23s_courtyard_wall.jpg` | `1920x1080` | `159.6` | SURVEY | Mission HUD block | Courtyard wall, spotlight |
| `PCKF22` | `04:31.00` | `PS15` | `PCKF22_04m31s_facade_cable_orbs.jpg` | `1920x1080` | `158.5` | FULL | Compass `W`; `(£) 0`; `(16:49)`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Zipwire cable anchor on balustrade, white cable glow, clocktower haze, three purple orbs, 1P arm + grappling gun aimed up (intact) |
| `PCKF23` | `04:51.00` | `PS16` | `PCKF23_04m51s_beige_flash.jpg` | `1920x1080` | `113.0` | FULL | `[F] POWER OFF`; compass `E`; `(16:29)`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Cream full-screen wash over balustrade/shed doors, grappling gun + red arcs below |
| `PCKF24` | `05:00.00` | `PS17` | `PCKF24_05m00s_rain_street.jpg` | `1920x1080` | `175.8` | FULL | Compass `NW`; `(16:20)`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Brick corner, shed doorway with horizontal white bar, streetlamp, iron fence, sparse rain streaks, grappling gun (intact) |
| `PCKF25` | `05:08.00` | `PS17` | `PCKF25_05m08s_roof_rain_clocktower.jpg` | `1920x1080` | `156.3` | FULL | Compass `W`; `(16:12)`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Tiled roof edge, gate pillar, clocktower in haze, sparse rain, grappling gun + hand aimed up (intact) |
| `PCKF26` | `05:20.00` | `PS18` | `PCKF26_05m20s_door_cream_open_lock.jpg` | `1920x1080` | `106.6` | FULL | `[F] OPEN`; `[F] [HOLD] LOCK`; compass `W`; `(16:00)`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Flat-cream door wash filling frame, wood plank ceiling + white edge glow, wall-mounted turret with hanging cable right |
| `PCKF27` | `05:26.00` | `PS18` | `PCKF27_05m26s_truck_escape.jpg` | `1920x1080` | `193.7` | FULL | Compass `N`; `(15:54)`; `LAUNCH [LMB]`; `[HOLD] CRANK [LMB]` | Box van + tank truck, standing turret in spotlight pool, diagonal wall-to-fence conduit (no prompt), purple orb + red orb, flat cobbles/dirt |
| `PCKF28` | `05:38.00` | `PS19` | `PCKF28_05m38s_terrace_balustrade.jpg` | `1920x1080` | `184.7` | SURVEY | Mission HUD block | Exterior stone balustrade terrace |
| `PCKF29` | `05:40.00` | `PS20` | `PCKF29_05m40s_pause_menu.jpg` | `1920x1080` | `88.9` | FULL | `RESUME`; `SETTINGS`; `RETURN TO THIEF'S DEN`; `QUIT TO DESKTOP`; `[ESC] RESUME`; `1.5.148559 Novice 2752755…` (bottom-left) | Pause modal over darkened backdrop, cursor on `QUIT TO DESKTOP` |
