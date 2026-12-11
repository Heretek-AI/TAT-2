# Cycle 3 Phase A — Adversarial Audit INDEX (synthesis)

- **Synthesis HEAD:** `1a67a246a1f7052f481ecfa8e7b9ccd2718e0d57` (`git rev-parse HEAD`, this session).
  Verifier anchors were taken at `9e90991a`; every P1 cluster top anchor below was personally
  re-read/grepped at synthesis HEAD via `sed`/`grep` this session (§2 spot column). No Godot run,
  no code edits, no commits.
- **Inputs (all read):** `docs/loop/cycle_3/audit/adversarial_{01_02,03_04,05_06,07_09,08_gates}.md`,
  `docs/loop/cycle_3/hunt/lane{A_static_census,B_launch_coverage,C_attach_diff,E_ingame_driver}.md`,
  `docs/loop/CYCLE_2_STATE.md`. Hunt Lane D: `docs/loop/cycle_3/hunt/laneD_binary_graphs.md`
  **absent at start and absent on re-check before finish** (`ls` → No such file) — PENDING in
  §3–§5, no numbers invented. (Untracked `tools/re/offline_dump/laneD/batch_cycle3/` behaviour
  dumps exist on disk but are not the Lane D hunt report and contribute no headline numbers here.)
- **Cycle-2 backdrop:** `CYCLE_2_STATE.md:95-100` itself states the adversarial pass was
  "NOT YET RUN" and zero-P0/P1 convergence was not claimed — this INDEX is that pass. Its
  "Remaining debt" list (`CYCLE_2_STATE.md:71-84`) omits the ADV03/04 items below
  (`adversarial_03_04.md:11`), which is itself a paperwork finding (P2 there).

## 1. Per-verifier verdict table (stated counts + machine-counted severities)

Machine method (this synthesis, grep over each file): severity counted in the form that file
uses — trailing severity cells `| … | P1 |` (01_02), `### … · Pn ·` headings (03_04, 05_06),
findings-table rows `| ID | Pn |` (07_09, 08_gates). Units differ per file (claim rows vs
finding headings vs defect groups, split legs sometimes counted twice), so the totals row is
**indicative only** and must not be read as a single-unit census.

| Verifier file | Scope | CONFIRMED (stated) | REFUTED (stated) | STALE (stated) | UNVERIFIED (stated) | P1 (machine) | P2 / P3 (machine) |
|---|---|---:|---:|---:|---:|---:|---|
| `adversarial_01_02.md` | 01 parsers + 02 UI/HUD | 11, split legs counted in both (`:64`) | 9 distinct defects (`:65`) | 1 docs set: UIH-02 headers/patch (`:42,:65`) | 6 rows (`:66`) | **3** severity cells (`:39,:44-45`; also grouped tickets `:65,:70-72`) | P2 ×18 severity cells (rows, split legs; 9 defect groups at `:65`, 5 grouped P2 tickets `:73-77`); P3 ×0 |
| `adversarial_03_04.md` | 03 Den + 04 world/lighting | 6 of 22 claims (`:40`) | 9 (+ C18 disposition note; +2 mixed-wording rows C17-form/C19) (`:40`) | 3 (`:40`) | 1 (+ UE legs in C10/C19) (`:40`) | **4** `·P1·` headings ADV03-01…04 (`:44,:49,:53,:58`); file prose states **5** remaining P1s incl. ADV04-05/04-14 leg (`:40`) — that leg's heading is P2 (`:107`), see §2 note | P2 ×9 headings (`:62,:68,:73,:85,:93,:98,:107,:113,:116`); P3 ×2 (`:102,:129`) |
| `adversarial_05_06.md` | 05 gadgets + 06 AI/devices | 15 of 34 rows (`:12`) | 17 (`:12`) | 2 (`:12`) | 0 rows (+10 runtime legs §5) (`:12,:150-163`) | **2** `·P1·` headings A05-01, A06-01 (`:65,:109`) | P2 ×9, P3 ×8 headings (`:13`; A05-02…10 `:77-105`, A06-02…09 `:113-135`) |
| `adversarial_07_09.md` | 07 interactables + 09 merge | 9 (`:66`) | 5 stated = 6 rows incl. partials (C2,C3,C10,C11-part,C13-framing,C16) (`:66`) | folded in REFUTED/STALE row (`:66`) | 2 legs (C6 native, SD-02 sign) + all runtime (`:16,:56-62,:66`) | **4** findings rows A09-01…04 (`:45-48`) | P2 ×5 findings rows machine-counted (`:49-53`; file states P2 ×6 at `:66` — stated-vs-machine delta noted, not hidden); P3 ×1 (`:54`) |
| `adversarial_08_gates.md` | 08 gates/CI | 13 of 17 (`:67`) | 1 (#2, as-logged only) (`:50,:67`) | 2 (`:67`) | 2 (+ flatpak sub-leg #5) (`:53,:65,:67`) | **0** | P2 ×7 findings rows (`:73-79,:67`); P3 ×0 |
| **Indicative total (mixed units)** | | **54** (11+6+15+9+13) | **42** (9+9+17+6 rows+1) | **6 + folds** (1+3+2 + 07_09 fold) | **11 rows/legs + runtime** (6+1+0+2+2) | **14 stated (3+5+2+4+0); 13 strict heading/cell (3+4+2+4+0)** | — |

08-gates is the only clean domain (0 P0/P1; all gate claims reproduced from live logs/git/GitHub —
`adversarial_08_gates.md:13-18,:158-162`). Every other domain carries live P1 defects (§2).
The 14-vs-13 P1 delta is exactly the ADV04-05/04-14 loader leg: counted inside 03_04's
"5 remaining P1s" prose (`adversarial_03_04.md:40`) but headed P2 at `:107` — not promoted
to a P1 cluster in §2 (tracked as P2 in §5).

## 2. Unified P1 clusters (deduped: 14 stated raw P1s → 10 clusters)

`C3-P1-1` merges **all** `hud.gd` P1s from 01_02, 03_04 and 07_09 into one cluster with
sub-items (twin, quit/disconnect, spectate, jam). The jam hearing leg (`lockpick_jam`
unmapped) is cross-referenced from C3-P1-4 but counted once, under HUD, because its anchor
is `hud.gd`. Spot status = synthesis session's own live read/grep at `1a67a246` (all anchors
below re-read verbatim this session; line numbers still match the `9e90991a` verifier anchors).

| ID | Sev / tag | Anchor `file:line` (HEAD `1a67a246`) | One-line claim | Spot check (this synthesis) |
|---|---|---|---|---|
| **C3-P1-1 HUD payout fabrication, exit banking, spectate ESC, lockpick jam** | P1 / INVENTED_LOGIC+BROKEN | `game/src/ui/hud.gd:3597-3605` (twin); `:3423` (quit); `:4614-4628` (spectate); `:6109-6113` (jam); `game/src/core/net_manager.gd:538-545` (disconnect) | HUD fabricates a payout on blank `match_id`, quits/disconnects without settling, lets ESC toggle pause over spectate, and bypasses the static jam table with an unmapped `lockpick_jam` tag | **SPOT-VERIFIED** — all sub-anchors read live: blank-`match_id` dict `{"kept"/"original"/"money_taken": score_only}` verbatim; bare `quit_btn…get_tree().quit()` at `:3423` with `_settle_run_for_exit` (`:6616ff`) called only from `_pause_return_to_den`; spectate branch handles RIGHT/TAB/LEFT/ENTER/KP_ENTER/SPACE, no ESC arm; jam emits `"lockpick_jam"` + `clampi(_lockpick_level,1,4)`; disconnect handler despawn-only. Sub-items: (a) twin fabrication (01_02 `adversarial_01_02.md:39,:70`); (b) quit banks zero (03_04 ADV03-01 `adversarial_03_04.md:44-47`); (c) disconnect/host-loss banks zero (ADV03-01 second leg, same cite); (d) spectate ESC (01_02 `:44,:71`); (e) jam bypass, Lv5-6 unreachable via HUD (07_09 A09-02 `adversarial_07_09.md:13,:46`) |
| **C3-P1-2 FTUE tutorial gate missing** | P1 / BROKEN | `game/src/ui/main_menu.gd:799` (`tutorial_btn.visible = false`); admitting comment `:792-798` | Tutorial button hard-hidden; no `ETATSavedFtueState` predicate/persistence exists, handler unreachable via UI | **SPOT-VERIFIED** — `:799` + comment "No FTUE-complete flag exists…" read live (01_02 `:45,:72`) |
| **C3-P1-3 Fairy steals from key pockets at 1%** | P1 / BROKEN | `game/src/player/pickpocket_fairy.gd:153-161`; `MINOR_LOOT_CHANCE=1.0` `:30` | Every production pocket is a key, yet the key leg rolls the 1% minor-loot chance; no loot-fail→key fallthrough; guard-path fail drops nothing; regression pins the bug | **SPOT-VERIFIED** — roll-before-key code (`:156-158`) contradicting its own "deterministic, no chance gate" comment (`:143-145`) read live (05_06 A05-01 `adversarial_05_06.md:65-75`) |
| **C3-P1-4 Civilian deaf to authored break; hearing wiring guard-local only** | P1 / BROKEN (+P2 central duplicate) | `game/src/ai/civilian_npc.gd:692-694`; `game/src/ai/hearing_data.gd:77-91` (no `break`/`gramophone`); guard-local map `guard_ai.gd:136-139` | Heavy 25 m break flees civilians in UE data but the port civilian returns on empty stim; only guards re-resolve, every other consumer sees `{}` | **SPOT-VERIFIED** — civilian plain `if stim.is_empty(): return` and `PORT_TAG_TO_STIM` lacking both tags read live; guard-local `AUTHORED_EMITTER_TAGS` (`break`/`gramophone`) confirmed by grep (05_06 A06-01/A06-02 `adversarial_05_06.md:43,:109-114`). Jam hearing leg counted in C3-P1-1(e) |
| **C3-P1-5 Invented guard spawns + skipped-marker back-fill** | P1 / INVENTED_LOGIC | `game/src/missions/mission_controller.gd:5194-5202` (back-fill); `:5206,5215,5224,5233` (offsets `+12 / -12,-10 / 0,-18 / +16,-16`, `"grounded": null`) | Empty guard plan invents 4 spawns at verbatim offsets and reinstates markers skipped for not-ok/ground-delta — fail-open | **SPOT-VERIFIED** — back-fill loop + all 4 offset dicts read live (03_04 ADV03-02 `adversarial_03_04.md:49-51`) |
| **C3-P1-6 Den lamp `_bound` set before node search (both twins)** | P1 / BROKEN | `game/src/missions/den_interactables/den_wall_light_area.gd:60-62`; desk twin `den_desk_lamp_area.gd:49-51` | `_bound = true` precedes the search; first miss leaves the spot permanently unbound, `interact` never rebinds | **SPOT-VERIFIED (both twins)** — wall `:62` and desk `:51` `_bound = true` before search read live (03_04 ADV03-03 `adversarial_03_04.md:53-56`) |
| **C3-P1-7 `deco_positions` un-deduped; Den hub warn-only at ≠4** | P1 / BROKEN | `game/src/core/level_loader.gd:4885,4944,5019` (3 append sites); `game/src/missions/thieves_den_hub.gd:85-88` | Three append sites with no cross-site dedupe; hub `push_warning` only, then spawns all N pedestals | **SPOT-VERIFIED** — hub warn-only block (`:85-88`) read live; loader append lines confirmed by grep at `:4885` (`deco_arr.append(prop_pos)`), `:4944`, `:5019` (03_04 ADV03-04 `adversarial_03_04.md:58-60`) |
| **C3-P1-8 Ratchet checker binds serial runner only** | P1 / BAD_TEST_OR_GATE | `tools/check_gate_ratchet.py:966-967,1065-1073` | `EXPECTED_RUNNER_GATE_COUNT = 73`, `RUNNER_PATH = run_final_gates.sh`; parallel runner's tasks never parsed (09-11 open; evidence-dir fix ≠ task bind) | **SPOT-VERIFIED** — both constants + serial-only parser read live (07_09 A09-01 `adversarial_07_09.md:26,:45`) |
| **C3-P1-9 PORT_DECISION inventory stale; PF-now YES=12 overstates landed work (≥6 rows)** | P1 / STALE_INVENTORY | `docs/audit_post_rewrite/PORT_DECISION_INVENTORY.md:14-18,29-43` (counts 15/103/38/4/160) | Inventory never restamped (single commit `aba091e4` per verifier): sky sun-height remap, scramble, guard Always/cap ×3, 2 prep-hook removals claimed PF-now but not landed (strict landed ≈3-4 of 12) | **SPOT-VERIFIED (all sub-legs)** — inventory counts `:14-18` + PF rows `:29-43` read live; `git log` on the file = 1 commit (`aba091e4`); sky view-up remap `tat_sky.gdshader:257-260` read live; scramble "NOT implemented" `thief_character.gd:3633-3636`; guard cap `GUARD_LIMIT_*=4/6/8` `mission_controller.gd:5084-5086` + `guard_placement.gd:18-21`; prep gates `TAT2_PREP_STAGE`/`TAT2_UI_NO_STAGE` `mission_prep_ui.gd:164,484` (07_09 C10/A09-03 `adversarial_07_09.md:20,:33-36,:47`) |
| **C3-P1-10 Errscan ceiling re-raised 8→14, root leaks unfixed** | P1 / BAD_TEST_OR_GATE | `build/qa/e2e_errscan.sh:41-59,134`; `tools/gate_ratchet.json:102` (`"run_tests_ceiling": 14`) | "Revert to 8" was re-raised 8→14 in Phase D for 6 teardown classes; per-class root-fix remains filed debt — adjudication ≠ fix | **SPOT-VERIFIED** — `CEILING=([e2e]=26 [e2e_a2]=2 [run_tests]=14)` at `:134`, 8→14 header `:41-59` ("Per-class root-fix remains filed debt"), and ratchet `:102` read live (07_09 A09-04 `adversarial_07_09.md:23,:48`; 08 census agrees numerically `adversarial_08_gates.md:59`) |

Not promoted to P1 clusters (verifier-tagged P2, tracked in §4): ADV04-05 loader residuals
04-12/13/14 — 03_04 counts a leg of it inside its "5 remaining P1s" prose
(`adversarial_03_04.md:40`) but heads it P2 at `:107`; all 01_02 parser P2s; sky
second-writers/`_tone_safe` (ADV04-01/02, `adversarial_03_04.md:85,:93`).

## 3. Hunt coverage matrix: static (A) × live (B/C/E)

Static universe (`laneA_static_census.md:52,:93-96`): **12,560 packages, 132 classes,
12,453 dumped, 107 missing (45 non-Test, 62 Test)**; on-disk JSON 12,545 (= 12,453 +
92 Engine materials, `laneA_static_census.md:93-96`). Freshness CURRENT: 24/24 TatDump
samples OK, 20/24 byte-identical, 4/24 differ only by opt-in `ScriptBytecode`
(`laneA_static_census.md:326-364`). Live ceilings (idle `laneB_launch_coverage.md:31-36`,
`laneC_attach_diff.md:25-26`; Den `laneE_ingame_driver.md:3-10,:44-48`): idle **64,017**
objects / 8 Unset StateTree components (plateau-confirmed across B/C/E); Den via PLAY
click **72,297** (+8,280, 9 STCs, 7,064 distinct classes readable); **missions
(Guildhall/OldManor/FTUE) unreached** — positional args and `-ExecCmds=open` accepted
but never travel (`world_class_instances=0`, `laneE_ingame_driver.md:34-42,:79-83`),
console dead in Shipping (`laneE_ingame_driver.md:74-78`).

| Leg | Static (A) | Live (B/C/E) | Matrix result / closer |
|---|---|---|---|
| Missing 107 disposition (`laneA_static_census.md:135-152`) | 18 Blueprint, 44 StaticMesh, 20 Texture2D, 3 Skeleton + 3 SkeletalMesh (cloth tarps), 1 CurveFloat (`C_Ranking_EscapeOrderBonus`), 14 FileMediaSource + 2 MediaTexture + 2 MediaPlayer (Movies). Gameplay-relevant non-Test: `BP_CameraModifier_VelocityFOV`, `BP_PhysicalCloth`, `SM_thick/SM_thin`, ranking curve, Movies set; rest Test graybox/Editor icons/weather brushes. Media payloads EXTRACTED-VERIFIED via loose `.mp4` side-channel (15 files, `:309-324`) — not a gap | n/a | Disposition complete; dump-failure cause **UNVERIFIED** (census records no per-package error, `:149-152`) |
| Unparsed classes (`laneA_static_census.md:224-234`) | **86 classes / 3,439 dumped packages** (27.62%) zero producer substring hits — lower bound only, **semantic status UNVERIFIED** (generic sweeps ingest by path; e.g. Texture2D, MaterialFunction*) | — | UNVERIFIED leg → closes by per-file data-flow tracing (Lane A follow-up, static) |
| Parsed-but-unconsumed (`laneA_static_census.md:272-298`) | **17 classes / 1,694 packages** named in producers, absent from `game/src` substrings; only 33 classes appear in src, most hits comments/Godot collisions | — | UNVERIFIED both directions → same tracing close |
| Parser coverage reports (`laneA_static_census.md:204-214`) | Only 3/30 producers have coverage reports; 27 producers' ignored-parameter surface UNVERIFIED by that instrument | — | UNVERIFIED leg → add coverage reports per producer (tools) |
| SU-53 reconciliation (`laneA_static_census.md:366-397`) | **53 verdict-SU rows** (45 primary + 8 split): (a) DATA-EXISTS-STATIC **7**, (b) NATIVE-BODY **16**, (c) LIVE-DUMP **1**, (d) PERMANENT **2**, (e) DOC/CODE-ONLY **27**. Assets: 6 distinct found / 1 MISSING — `BP_PersonalQuest` proven absent from pak (C2-09-16 start-trigger leg cannot close by dump; content exists as `CLS_Personal_Spider_*` clue sets, `:464-488`) | (c) closes live; (a) closes by static parse of on-disk dump | Buckets recorded; (b) → Ghidra Lane D (§3 last row); (e) → port code/docs |
| Live-vs-static existence matrix (`laneC_attach_diff.md:56-96`) | 21 assessed rows (18 P1 tickets + hearing/loot/player numerics, `:34-47,:70-71`) | Same items sought in live process memory at idle ceiling | **EXISTS-BOTH 2** (hearing image constants row 1; `SpeedOfSoundSq=0.0` existence-only row 4; turret class residency extra at class grain) · **STATIC-ONLY 18** · **LIVE-ONLY 0 proven** · **CONTRADICTION 0 proven** (`:73-86`) — turret BP-CDO vs native-CDO deltas are different objects, not contradictions |
| Idle instantiation gap (`laneC_attach_diff.md:133-139`) | 65 StateTree assets + 58 DT assets on disk | Not instantiated at menu idle (only 8 CDO stubs resident) | UNVERIFIED at asset grain → map-loaded snapshot (Lane E driver extension) |
| Runtime class registry (B/C) | Static names classes per-asset | **6,914 distinct classes / 6,279 UClass** resident (B `laneB_launch_coverage.md:55-56` and C `laneC_attach_diff.md:28,:100` agree) | Live-only cardinality proven; **names UNVERIFIED — FNamePool gap**: namer failed all 5 B runs + C + every E run (`FNamePool: NOT FOUND`, `laneB_launch_coverage.md:59-65,:188-195`; `laneC_attach_diff.md:122-131`; `laneE_ingame_driver.md:45-46,:88-89`). Counts stay pointer-level; name-matched counting vs 1,050 CXX headers NOT VERIFIED (`laneC_attach_diff.md:127-131`). Closes by: fixed FNamePool walk (Lane B/C tool fix) |
| StateTree tick / hearing events | ST_Guard 37 exports static (`laneA` sample `:328-335`) | All rows `run=4 Unset, frames=0, changes=0` (B: 1,384 poll rows `laneB_launch_coverage.md:67-68`; C: 208 rows `laneC_attach_diff.md:26`; E Den polls too, Den has 0 guards/turrets `laneE_ingame_driver.md:47-48`) — zero ticking trees at ceiling incl. Den | Tick body **UNVERIFIED live** (permanent leg per Lane A `:503-518` also) → closes only in a ticking-guard mission capture (travel blocker) |
| DT rows / BP-CDO live values | DT_Hearing 54 rows, player/guard/turret CDOs dumped (`laneB_launch_coverage.md:89-90`) | Class CDOs resident; rows/BP values not read live (no name-matched enumeration, `laneB_launch_coverage.md:115-119`; `laneC_attach_diff.md:59-65`) | UNVERIFIED legs → FNamePool fix or UE4SS (auto-exec dead unattended, `laneB_launch_coverage.md:181-187`) or travelled-instance snapshot (Lane E) |
| Turret slot mismatch (B §3c, C rows 7) | BP CDO `_fireRate=1.0, _swivelAngle=90.0` (`laneB_launch_coverage.md:127-131`) | Live native slots `0.5 / 30.0` (offsets CXX-confirmed, `laneC_attach_diff.md:90-96`) | Unresolved, **not** a same-object contradiction → arbitrate with travelled turret instance (Lane E/C) |
| `SpeedOfSoundSq` (+0x88) | No authored value in any static dump (`laneC_attach_diff.md:61,:95`) | Live CDO reads `0.0` (26/26 rows, same cite) | Gap, not contradiction → authored value UNVERIFIED; closes by native-body read (Lane D Ghidra) if anywhere |
| Missions / prompts (E) | POI groundwork static (escape/turret coords, `[F] OPEN` etc., `laneE_ingame_driver.md:109-113`); prompt range 1.75 m + LOS (`:29`) | Den spawn >1.75 m from every interactable; no locomotion/teleport surface (console dead, `:74-89`) | Rung 3 missions + Rung 4 prompts **STATIC ONLY / BLOCKED** → closes by working console/exec hook or mapped Den→Lobby→prep clicks (Lane E extension; further launches currently `BLOCKED-BY-OWNER-PLAYING`, `laneE_ingame_driver.md:17-19`) |
| **Lane D binary graphs** | — | — | **PENDING**: `laneD_binary_graphs.md` absent at synthesis start and on pre-finish re-check; no headline numbers. Its queue is the (b)-bucket closer (Ghidra ≤2-3 budget, `DoorProject.gpr` not yet located per `laneA_static_census.md:523-544`) |

## 4. Phase B ticket seed (RE-stream mapping)

Dispatched streams: `hud_payout`, `fairy_civilian`, `guards_sky`, `gates_inventory`.
Anything else = **ORPHAN** (needs a ticket before fix work opens).

| Cluster / P2 worth RE | Stream | RE question / action seed |
|---|---|---|
| C3-P1-1 HUD (twin, quit, spectate, jam) + XP-recompute P2 (C2-02-03, `adversarial_01_02.md:41`) + settle-hardening P2 (ADV03-05, `adversarial_03_04.md:62-66`) | `hud_payout` | Port-code fixes mostly; RE leg: UE quit/disconnect bank semantics (`C2-03-03S`, bucket-b) stays UNVERIFIED — do not invent; settle-as-abandon is a port decision to label |
| C3-P1-2 FTUE gate | **ORPHAN** | Needs BP disassembly of `GetFtueState` predicate (bucket-b) — no dispatched stream owns menu/FTUE; ticket required before fix-or-remove |
| C3-P1-3 fairy + A05-02/A05-03 P2s (bug-pinning probe, dead major chance) | `fairy_civilian` | Native `GetRandomLootItem` distribution + percent semantics (G1/G2 queue, bucket-b); rewrite bug-pinning probe legs in same change |
| C3-P1-4 civilian/hearing + A06-02 central-wiring P2 + A06-06 probe gaps | `fairy_civilian` | Static DT proof already complete (Heavy/25 m, `adversarial_05_06.md:41`); fix is central `PORT_TAG_TO_STIM` wiring + production-path flee leg. A06-07 dodge labelling: same stream, labelled-decision call |
| C3-P1-5 guard spawns/back-fill | `guards_sky` | Fail-closed disposition; RE leg none known (spawn offsets have zero cite, `C2-03-19` bucket-e/a-abs per `laneA_static_census.md:425-426`) |
| C3-P1-6 lamp `_bound`, C3-P1-7 deco dedupe | **ORPHAN** (Den interactables — no stream named for Den) | Pure port-code fixes (lazy rebind mirroring candelabra; cross-site dedupe or refuse ≠4); deco TERMINAL legs `C2-03-23/C2-09-10/11` recorded permanent (`laneA_static_census.md:426,:458-460`) |
| ADV04-01/02/08 sky writers + `_tone_safe` (P2), A09-05 turret tuple (P2), A06-04 turret-memory test (P2) | `guards_sky` | Capture-compare for tone-safe magnitudes (RE C2-04-6 action); voluntary second-writer disposition or honest narrowing of "single owner" |
| C3-P1-8 ratchet binding, C3-P1-10 errscan debt, ADV08-01…07 P2s (7), A09-06 stale prose | `gates_inventory` | Teach checker to parse parallel runner (09-11); persist `PARALLEL_GATES` line; per-class teardown attribution |
| C3-P1-9 PF inventory stale | `gates_inventory` (inventory restamp) + sub-legs: sky-curve → `guards_sky`; guard cap/placement → `guards_sky`; scramble + prep-hook removals → **ORPHAN** sub-tickets | Restamp inventory from live lines; never re-claim PF-now without landed diff |
| 01-parser P2s (quests `*_present`/`{Item}`, materials cap completeness, albedo gating export, wallpaper tint residual*) | **ORPHAN** (parser lane not dispatched) | Producer/consumer code fixes (`adversarial_01_02.md:73-77`); *tint residual also in ADV04-07 — one ticket, loader file |
| Settings defaults P2 (C2-02-56/57/58, UE ini already cited `adversarial_01_02.md:56`) | **ORPHAN** | One-line flips; no new RE needed (ini proof in verifier) |
| ADV04-05 loader residuals 04-12/13/14 (P2) | **ORPHAN** | Dead gate classes / unscaled extent / ignored collision gate — producer+loader ticket (`adversarial_03_04.md:107-111`) |
| ADV04-06 `escape_markers` wording (P2) | **ORPHAN** (docs) | UE group-name leg STILL_UNVERIFIED (bucket-e); fix AGENTS wording to code truth (`adversarial_03_04.md:113-114`) |
| A05-04 SprintingDisabled semantics (P2) | `fairy_civilian` (05-player leg) | UE GE branch itself STILL_UNVERIFIED; port must match tag semantics or label decision (`adversarial_05_06.md:85-86`) |
| A07-01 SD-02 deferral (P2), A07-04 quest-capacity native (P3) | **ORPHAN** → Lane D Ghidra queue | G-A1 `0x14504e230` secondary sign; G-B1/B2 L51 charge — both need `DoorProject.gpr` located (Lane D) (`adversarial_07_09.md:12,:16,:49,:54`) |
| Hunt UNVERIFIED legs (§3: FNamePool, DT/BP live values, tick body, mission residency) | **ORPHAN** tooling tickets (Lane B/C/E follow-ups) | FNamePool walk fix unblocks name-matched live census; travel/console hook unblocks missions — neither is a RE stream |

Lane D report pending at synthesis time (see §3): when it lands, its graph counts feed the
bucket-(b) SU rows above; until then every native-body RE question stays explicitly UNVERIFIED.

## 5. Convergence statement — NOT CLEAN

**NOT CLEAN. Blocking P1 clusters: 10** (C3-P1-1…10, §2; 14 stated raw P1 findings / 13 strict
heading-or-cell P1s before dedupe, §1), plus 1 PENDING hunt lane (Lane D absent) and the
permanent/static-only live legs in §3. Zero-P0/P1 convergence is **not** claimed and must not
be softened: Cycle-2's headline fixes are real but partial in every domain except 08-gates
(0 P1 there, `adversarial_08_gates.md:158-162`), and in 05/06 and 07/09 the regressions /
inventory now actively pin or overstate the defects. Cycle 3 Phase B may not open fix work
against any cluster above without its §4 stream (or a new ORPHAN ticket).
