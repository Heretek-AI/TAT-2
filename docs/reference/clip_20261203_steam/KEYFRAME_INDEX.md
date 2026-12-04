# Keyframe Index — `clip_20261203_steam` (official Steam build, 2026-12-03)

Ground-truth ingest of the official Steam build capture
`STEAM 2026-12-03 17-53-56.mp4`. Visual-only: every claim below is seen in a
frame; audio streams are out of scope for this ingest and are not analyzed.

> **Provenance note:** `Johnny Cipher` is the capture machine's Steam account
> persona, not shipped game copy. The HUD player card shows it top-right with
> level `4`. The capture is an OBS window recording: frames carry OS window
> chrome (a `TAT` title bar) and an FPS counter. Clean keyframes crop the
> 72 px title bar (see §1); nothing else is altered. The menu/den runs in a
> smaller window than the mission (see KF01 note). The video wins over any doc.

---

## 1. Clip Metadata Header (`ffprobe` verified, video stream only)

| Property | Verified Value |
|---|---|
| **Source File** | `STEAM 2026-12-03 17-53-56.mp4` (`$HOME/Videos/gameplay 12-3-2026/`) |
| **Container / Format** | `mov,mp4,m4a,3gp,3g,2,mj2` (`major_brand: iso4`, `encoder: OBS Studio (32.2.2)`) |
| **Format Duration** | `139.166667 s` (`02:19.17`, `start_time: 0.000000`) |
| **File Size** | `124,416,701` bytes (`118.65 MiB`) |
| **Overall Bitrate** | `7,152,097` bps (`7.15 Mbps`) |
| **Video Stream** | `h264` (`High`, `avc1.640033`, level `51`), `3840x2160` (`16:9`, SAR `1:1`, DAR `16:9`) |
| **Video Frame Rate & Frames** | `r_frame_rate: 30/1`, `avg_frame_rate: 30/1`, `nb_frames: 4175`, `duration: 139.166667 s`, `bit_rate: 6,951,951` bps (8-bit progressive) |
| **Video Colorimetry** | `pix_fmt: yuv420p`, `color_range: tv`, `color_space: bt709`, `color_transfer: bt709`, `color_primaries: bt709`, `chroma_location: left` |
| **Capture Chrome** | OS window title bar occupies rows `y 0–71` (flat `RGB(43,43,43)` with `TAT` title + FPS text); game client area starts at `y=72`. Game content spans `x 32–3792`. |
| **Clean Keyframe Set** | `19` JPEGs, `1920x1080`, under `docs/reference/clip_20261203_steam/clean/`, total `~1.4 MiB`. Crop `3760:2088:32:72` (title-bar strip) → `scale=1920:1066` → `pad=1920:1080:0:7` (zero distortion, zero content loss). Extraction: `tools/extract_kf.sh` (accurate `-ss` seek). |

---

## 2. Keyframe Extraction Table (`KF01–KF19`)

| KF_ID | Timestamp_Exact | Filename | Verified On-Screen Text | Key Observed Elements |
|---|---|---|---|---|
| `KF01` | `00:02.00` | `KF01_00m02s_startscreen.jpg` | `THICK AS THIEVES`; `PLAY`, `SETTINGS`, `CREDITS`, `QUIT`; `Mac Neish` / `Jeweller` | Menu over rainy night shopfront: magenta cursive neon + amber window bars, guard before door, vintage car (left), crates (right), streetlamp, wet-cobble reflections. Narrower game window (content `x≈520–3320`); black side regions are capture, not scene. |
| `KF02` | `00:14.00` | `KF02_00m14s_den_moonshaft.jpg` | `Johnny Cipher`, `4` | Thieves' Den attic: teal-cyan volumetric moon shaft through arched frosted window, telescope tripod, wanted posters, lit armoire, desk + map table. |
| `KF03` | `00:20.00` | `KF03_00m20s_map_table_manors.jpg` | `CONSTABLES' GUILDHALL`; `H Difficulty: Novice`; `R Mode: Solo`; `F Prepare for Mission`; `F ENTER MATCH`; `KILCAIRN`; `JOIN GAME F`, `TOGGLE MODE R`, `TOGGLE DIFFICULTY H` | Map table: TWO wood tokens — left dark ruined-castle token (Elway Manor, unlit), center Guildhall token lamp-lit/selected under banker's lamp; marble bust; green glow object at map edge. |
| `KF04` | `00:23.00` | `KF04_00m23s_telescope_cheese_moon.jpg` | `F EXIT`; `Johnny Cipher`, `4` | Telescope sky view (~2 s): teal night sky, cratered full moon, giant golden cheese wedge + 2 floating chunks over chimney silhouettes. |
| `KF05` | `00:40.00` | `KF05_00m40s_den_gramophone.jpg` | `Johnny Cipher`, `4` | Den corner: gramophone horn, 3-candle candelabra, stacked trunks, white diamond (on trunk), pink gem (floor), purple egg (right), green gem. No prompt shown. |
| `KF06` | `00:51.00` | `KF06_00m51s_map_modal.jpg` | `Join Mission with these settings? / Difficulty: Novice / Mode: Solo`; `SPACE PREPARE FOR MISSION`; `ESC CANCEL` | Confirmation modal over blurred map table. |
| `KF07` | `00:57.00` | `KF07_00m57s_mission_prep.jpg` | `MISSION STARTING IN 5...`; `Mode: Solo`; `Difficulty: Novice`; `CONSTABLES' GUILDHALL`; `Mission: Item Collection Heist`; `Time Limit: 120 minutes`; `Contract Inactive`; `READY Johnny Cipher`; `F UNREADY`; `ESC BACK` | Mission prep: Spider on slate ridge, full moon, gate thumbnail, gem-artifact mission text (120-minute window). |
| `KF08` | `01:05.00` | `KF08_01m05s_loading.jpg` | `LOADING...`; `THICK AS THIEVES` | Illustrated Kilcairn skyline: twin dirigibles with yellow searchlight cones, pale moon, spinner ring, gold emblem. |
| `KF09` | `01:09.00` | `KF09_01m09s_briefing_letter.jpg` | `Esteemed Colleague - Find the set of gems ... Staff of Edinburgh ... magic door ... 120 minutes ... 20 minutes ... We'll be in touch.`; `SPACE CONTINUE` | Parchment briefing over blurred rooftop spawn backdrop. |
| `KF10` | `01:12.00` | `KF10_01m12s_spawn_overlook.jpg` | `£ 0`; `Mission: Steal the components of the Staff of Edinburgh[0/3]`; `Steal Gem of Arcana / Strength / Fire`; `[1] [2] [4]`; `TAB MAP [HOLD] PING MENU` | Foggy rooftop spawn: water tank, iron fence, NO health bar (absent until ~01:20), dark light gem, full quest list. |
| `KF11` | `01:21.00` | `KF11_01m21s_street_lamp.jpg` | Quest list as KF10; hotbar; `TAB MAP` | Wet cobble street: wall lamp, red pillar box, gate ahead; red health bar FULL; cream-lit light gem. NO guard. |
| `KF12` | `01:32.00` | `KF12_01m32s_roof_tiles_crank.jpg` | `CRANK` (+ mouse icon); compass `W` | Pantile roof closeup: zipwire attached, dashed-circle `CRANK` progress ring center, launcher bottom, dark gem. NO guard. |
| `KF13` | `01:36.00` | `KF13_01m36s_turret_white_lamp.jpg` | `CRANK`; `LAUNCH`; `[HOLD] CRANK` | Rooftop turret bot: cylindrical body, WHITE glowing lamp/eye, tripod legs, iron fence; 1P gloved hand + clockwork zipwire launcher; cream gem + red noise arcs. NO `[F]` prompt. |
| `KF14` | `01:46.00` | `KF14_01m46s_turret_yellow_beam.jpg` | `LAUNCH`; `[HOLD] CRANK` | Turret with TWO WARM-YELLOW lamps + broad warm-white searchlight wash over rooftop; crates; launcher crank handle + 1P hand; lit gem + red arcs. NO `[F]` prompt. |
| `KF15` | `01:52.00` | `KF15_01m52s_truck_ladder.jpg` | Quest list; hotbar | Courtyard from zipwire: vintage truck with RAISED extension ladder, barrels, tank, cobbles with puddle reflections, red noise arcs. |
| `KF16` | `01:58.00` | `KF16_01m58s_ladder_pull_switch.jpg` | `F PULL SWITCH` | Ladder closeup (metal extension ladder, rungs + rails + exhaust pipes beside); prompt verbatim `F PULL SWITCH`. State: raised, not climbed. |
| `KF17` | `01:26.00` | `KF17_01m26s_door_lamp.jpg` | Quest list; hotbar | Dark paneled double door + wall lantern on foggy street corner. Closest shed-door-texture match. NO guard, NO sign. |
| `KF18` | `02:08.00` | `KF18_02m08s_terrace_purple_orb.jpg` | Quest list; hotbar | Stone terrace: balustrade, cool-white wall lamp, gas streetlamp, floating PURPLE orb with purple haze (left, over city), turret bot with white lamps (far left), wet setts, launcher bottom-right. |
| `KF19` | `02:18.00` | `KF19_02m18s_last_frame.jpg` | Quest list; hotbar | Last decodable frame: same terrace view (matches KF18 composition). Recording ends here — TRUNCATED (capture crash, not gameplay). |

All 19 files verified present in `clean/` (total `~1.4 MiB`); extractor `tools/extract_kf.sh` reproduces them bit-for-bit from the source path above.
