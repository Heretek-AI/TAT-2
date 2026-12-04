# Timestamped Breakdown — `clip_20261203_steam` (official Steam build)

Continuous visual-only account from `00:00.00` to `02:19.17` (`139.17 s`).
No audio column: audio streams are out of scope for this ingest. Every visual
claim cites a timestamp + keyframe; the video wins over any doc. Nothing here
is "verified" beyond what is seen in a frame.

Mission context (differs from the port clip's run): `Item Collection Heist`
for the `Staff of Edinburgh` — steal 3 gems (`Arcana`, `Strength`, `Fire`),
`120`-minute window, magic escape door for `20` minutes. Route stays
OUTSIDE the Guildhall the entire mission (rooftops → street → turret roof →
courtyard/truck → terrace). No interior, no guards encountered, no loot taken.

## 1. Clip metadata (from KEYFRAME_INDEX.md §1)

| Property | Value |
|---|---|
| Source | `STEAM 2026-12-03 17-53-56.mp4` |
| Duration | `139.166667 s` (`02:19.17`) |
| Video | `3840x2160` H.264 High, `30 fps` exact, `4175` frames |
| Capture | OBS window recording: 72 px `TAT` title bar + FPS counter cropped from clean KFs |
| Game build | Unknown (no pause/footer frame in this run; never stated on screen) |
| Keyframes | 19 clean `1920x1080` JPEGs in `clean/`, extractor in `tools/` |

## 2. Continuous Visual Segment Table (`00:00.00–02:19.17`)

Boundaries at 1 s precision from 1 fps accurate-seek grids; `~` marks ±1 s
beats, bare values are frame-confirmed cuts.

| SegID | Start | End | Scene/UI State | Visual Summary | Linked Keyframes |
|---|---|---|---|---|---|
| **S01** | `00:00.00` | `~00:09.90` | **Startscreen (`MainMenu`)** | Night shopfront: magenta `Mac Neish` / `Jeweller` neon (steady, no flicker observed), amber window bars, stationary guard, vintage car (left), crates (right), streetlamp, wet-cobble reflections + mist. Menu `PLAY / SETTINGS / CREDITS / QUIT`. Smaller game window (black side regions are capture). | `KF01` (`00:02.00`) |
| **S02** | `~00:09.90` | `~00:11.90` | **Loading Screen 1** | Illustrated Kilcairn skyline (dirigibles + yellow searchlight cones, moon), spinner + `LOADING...`, gold emblem. | — (see `KF08`) |
| **S03** | `~00:11.90` | `~00:22.90` | **Thieves' Den roam** | Attic entry: teal moon shaft through arched frosted window, telescope tripod, wanted posters, lit armoire, desk + map table. Player card + compass visible throughout. | `KF02` (`00:14.00`) |
| **S04** | `~00:22.90` | `~00:24.90` | **Telescope sky view** | Hard cut to night sky: cratered full moon, GIANT GOLDEN CHEESE WEDGE + 2 floating chunks over chimney silhouettes, centered `F EXIT`. Cuts back to den. | `KF04` (`00:23.00`) |
| **S05** | `~00:24.90` | `~00:50.90` | **Den roam (armoire, gramophone, map)** | Armoire closeups (mirror glow, shelves), gramophone horn + candelabra + trunk gems (white diamond, pink gem, purple egg), floor scatter, map-table approach. Settings card appears `~00:50` (`CONSTABLES' GUILDHALL`, `Novice`, `Solo`, `F ENTER MATCH`). | `KF05` (`00:40.00`), `KF03` (`00:20.00` layout ref) |
| **S06** | `~00:50.90` | `~00:51.90` | **Confirmation modal** | `Join Mission with these settings? / Difficulty: Novice / Mode: Solo` + `SPACE PREPARE FOR MISSION` / `ESC CANCEL` over blurred map. | `KF06` (`00:51.00`) |
| **S07** | `~00:51.90` | `~00:62.00` | **Mission preparation + 6 s countdown** | `MISSION PREPARATION`: gate thumbnail (`CONSTABLE'S GUILDHALL` arch), `Item Collection Heist`, `Time Limit: 120 minutes`, gem/artifact text, `Contract Inactive`, `READY Johnny Cipher`, `F UNREADY / ESC BACK`. Countdown `6...`→`1...` runs `~00:56–00:62`. | `KF07` (`00:57.00`) |
| **S08** | `~00:62.00` | `~00:68.00` | **Loading Screen 2** | Same illustrated skyline + spinner + emblem (KF08 framing). | `KF08` (`01:05.00`) |
| **S09** | `~00:68.00` | `~00:70.00` | **Briefing letter** | Parchment: Staff of Edinburgh gems, `120 minutes`, magic door `20 minutes`, `SPACE CONTINUE`, over blurred rooftop spawn. | `KF09` (`01:09.00`) |
| **S10** | `~00:70.00` | `~00:78.00` | **Spawn rooftop** | Foggy roof: water tank, iron fence/gantry, full quest HUD (`Staff of Edinburgh[0/3]` + 3 gem lines), hotbar `[1][2][4]`, dark light gem. NO health bar anywhere in this segment. | `KF10` (`01:12.00`) |
| **S11** | `~00:78.00` | `~00:93.00` | **Street + roof ascent** | Drop to wet-cobble street (wall lamp, red pillar box, cart, gate). Red health bar appears FULL `~01:20` (no damage event seen) and stays full. Zipwire `CRANK` ring on pantiles (`01:32`). Light gem flares cream under lamps. NO guards, NO signs. | `KF11` (`01:21.00`), `KF17` (`01:26.00`), `KF12` (`01:32.00`) |
| **S12** | `~00:93.00` | `~01:48.00` | **Turret rooftop** | Squat tripod turret bot: WHITE lamp close (`01:36`), TWO WARM-YELLOW lamps + broad warm-white searchlight cone washing the roof (`01:38–01:46`). 1P gloved hands + clockwork launcher, `CRANK` ring, `LAUNCH / [HOLD] CRANK`. Crates, crown pillars, fence. NO `[F]`/on-off turret prompt at any point. NO red/flashing lamp states. | `KF13` (`01:36.00`), `KF14` (`01:46.00`) |
| **S13** | `~01:48.00` | `~02:00.00` | **Courtyard truck-ladder** | Zipwire traverse over courtyard: vintage truck with RAISED extension ladder (`01:52`), barrels, tank, puddle reflections. Ladder closeup: verbatim `F PULL SWITCH` (`01:58`). Arched doorway with hedge (`02:00`). Ladder never climbed. | `KF15` (`01:52.00`), `KF16` (`01:58.00`) |
| **S14** | `~02:00.00` | `02:19.17` | **Terrace + TRUNCATED** | Stone terrace: balustrade, cool-white wall lamp, gas streetlamp, wet setts, turret bot (white lamps, far left), FLOATING PURPLE ORB with purple haze over the city (`02:04–02:19`). Player strafes slightly; light gem lit. | `KF18` (`02:08.00`), `KF19` (`02:18.00`) |
| **END** | `02:19.17` | — | **TRUNCATED (capture crash, not gameplay)** | Recording ends mid-frame on the terrace view. No fade, menu, or end state. Draw zero inferences past the last decodable frame (`KF19`). | `KF19` (`02:18.00`) |

## 3. EVENT_TAG Table (shared vocabulary; 19 tags)

`steam-pair-missing` = the event never occurs in this run (reason given).
Every other row cites exact timestamps + keyframe(s).

| Event Tag | Timestamp(s) + Keyframe(s) | Steam Ground Truth (visual only) |
|---|---|---|
| rain-fidelity | `00:00–09.90`, `KF01` | Menu: wet cobbles with neon reflections + ground mist. Distinct rain STREAKS not resolved in any frame of the run (menu or mission; mission is fog, `KF10–KF19`). Wet-surface response + mist are the verifiable rain evidence here. |
| den-atmosphere | `00:14`, `KF02`; `~00:22.90–24.90`, `KF04` | Teal-cyan volumetric shaft through arched frosted window (KF02); telescope sky view ~2 s: full cratered moon + giant golden cheese wedge + 2 chunks + `F EXIT` (KF04). No `[F] PONDER` prompt seen (already at telescope when observed). |
| mission-ui-select | `~00:50.90–51.90`, `KF06`; `~00:51.90–62.00`, `KF07` | Modal verbatim `Join Mission with these settings? / Difficulty: Novice / Mode: Solo` + `SPACE PREPARE FOR MISSION` / `ESC CANCEL` (KF06). Prep: `Item Collection Heist`, `Time Limit: 120 minutes`, `MISSION STARTING IN 5...` (KF07), countdown `6...`→`1...` `~00:56–62`. |
| map-table-manors | `00:20`, `KF03` | TWO wood tokens; ONLY the Guildhall token is highlighted (banker's-lamp hotspot + `F ENTER MATCH` + settings card). Elway Manor token sits dark/unlit. Answer: **NO — both manors do NOT glow**; selection = lamp-light, not token emissive. |
| guard-patrol-outside | steam-pair-missing | Zero guards in the entire mission (`~01:10–02:19`): streets (`KF11`, `KF17`), roofs (`KF12–KF14`), courtyard (`KF15`), terrace (`KF18`) all devoid of guards. (One guard stands at the menu shopfront, `KF01` — not a patrol.) |
| searchlight-orbs | `01:36–01:46`, `KF13`/`KF14`; `02:04–02:19`, `KF18` | BOTH exist and are DISTINCT: (a) rooftop turret projects a warm-white volumetric beam CONE (true searchlight, soft falloff — see beam-slabs); (b) a separate free-floating PURPLE orb glow with purple haze over the city (KF18). The port's purple orbs match (b); they are NOT the searchlights. |
| ground-textures | `01:21`, `KF11`; `01:32`, `KF12`; `01:52`, `KF15`; `02:08`, `KF18` | Wet cobbles + pillar box + lamp pool (KF11); closeup clay pantiles with ridge caps (KF12); courtyard cobbles with mirror puddle reflections (KF15); terrace stone setts, wet, with wall-lamp sheen (KF18). |
| hud-ui | `00:02`, `KF01`; `00:51`, `KF06`; `00:57`, `KF07`; `01:05`, `KF08`; `01:09`, `KF09`; `01:12`, `KF10` | Menu stack (KF01); modal (KF06); prep + countdown (KF07); loading art (KF08); briefing letter + `SPACE CONTINUE` (KF09); quest list `Staff of Edinburgh[0/3]` + 3 gem lines, `£ 0`, hotbar `[1][2][4]`, `TAB MAP [HOLD] PING MENU`, compass, dark gem (KF10). Red health bar appears FULL only from `~01:20` (KF11), absent before. |
| truck-ladder | `01:52`, `KF15`; `01:58`, `KF16` | Extension ladder mounted on vintage truck, RAISED/extended upward (KF15). State: raised, never climbed in this run. Prompt verbatim `F PULL SWITCH` (KF16) — a switch prompt, not a climb prompt. |
| turret-detection | `01:36`, `KF13`; `01:38–01:46`, `KF14` (+ `t=99/105` checks) | Lamps observed WHITE (close, KF13) and WARM-YELLOW (mid-distance, KF14; two lamps on body). Beam = warm-white cone. NO white→yellow→flashing progression tied to detection observed; NO red/flashing states anywhere; player is never detected. Color shift reads as exposure/distance, not alert state. |
| turret-handles | `01:36`, `KF13`; `01:46`, `KF14` | Clockwork zipwire launcher in 1P hand: crank handle, side linkage arms, knurled body (KF13/KF14). Turret body itself: tripod legs, no hand-controls. No separate handle interaction seen. |
| turret-prompt | steam-pair-missing | NO `[F]` / on/off / disable prompt appears at any turret (`01:33–01:48` checked at 1 fps). Only prompts present: `CRANK` ring, `LAUNCH` / `[HOLD] CRANK`. Wording for on/off states is unobservable in this run. |
| guildhall-stairs-ceiling | steam-pair-missing | Run never enters the Guildhall interior (route is rooftops/street/courtyard/terrace only). No stairs, no ceilings observed. |
| grappling-hook | `01:32–01:58`, `KF12`/`KF13`/`KF14`/`KF16` | Present AS the clockwork zipwire launcher (brass/iron body, crank handle, cable). No separate grappling-hook tool exists in the loadout (`[1]` zipwire, `[2]` smoke, `[4]` diamond). |
| zipwire-reload-anim | `01:32`, `KF12`; `01:46`, `KF14` | Dashed-circle `CRANK` progress ring center-screen while attached to pantiles (KF12); hand crank handle + linkage on launcher body (KF14). |
| player-anims | `01:36–01:58`, `KF13`–`KF16` | First-person only: gloved hands gripping/aiming/cranking the launcher. No third-person body, no takedown, no full-body anims in this run. |
| courtyard-sign | steam-pair-missing | No legible sign in the courtyard (`01:48–02:00`) or anywhere mission-side. (Only legible world text: briefing letter, map `KILCAIRN`, HUD.) |
| shed-door-texture | `01:26`, `KF17` | Dark paneled wood double door + wall lantern, street corner (KF17). Runner-up: arched doorway with hedge, `02:00` (no KF; see S13). No green painted shed doors in this run. |
| beam-slabs | `01:36–01:46`, `KF13`/`KF14` | Searchlight beams done RIGHT = soft volumetric CONES with smooth radial falloff and a soft elliptical floor pool (beam_99: broad warm-white wash, feathered edges, widening with distance). NO stepped opaque bars, NO hard segment joints, NO slab edges at 1080p inspection (beam_99/beam_105 verification frames). Interior security-bar variant (port 03:28/05:40 cases): steam-pair-missing — never indoors. Loading/prep beams (KF07/KF08) are 2D illustration, not volumetric. |

## 4. Disputed Ground-Truth Points (explicit answers)

1. **Manor tokens:** exactly TWO tokens on the map table; only `CONSTABLES' GUILDHALL` is highlighted (banker's-lamp hotspot, `KF03` `00:20`, `KF06` `00:51`). Elway Manor token is dark. Both do NOT glow.
2. **Searchlights vs purple orbs:** DISTINCT objects. Searchlight = warm-white volumetric cone from the turret device (`KF13`/`KF14`, soft falloff per §3 beam-slabs). Purple orb = free-floating purple glow with purple haze over the city skyline (`KF18` `02:08`), no beam cone. The port's purple orbs correspond to the orb object, not to searchlights.
3. **Turret lamps + prompt:** lamps WHITE close-up (`KF13`), WARM-YELLOW at distance (`KF14`); beam warm-white. No white→yellow→flashing alert sequence and no red state observed (player never detected). NO on/off prompt wording exists in this run — no `[F]` prompt at turrets at all (`turret-prompt` steam-pair-missing).
4. **Truck ladder:** RAISED/extended on the truck bed (`KF15`); prompt is `F PULL SWITCH` (`KF16`), not a climb prompt; ladder is never climbed.
