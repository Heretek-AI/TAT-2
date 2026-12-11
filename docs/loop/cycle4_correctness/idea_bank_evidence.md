# Idea bank — evidence-mined (Cycle 4 idea swarm, evidence angle)

- HEAD verified this session: `4acab3c2` (`git rev-parse --short HEAD`). Dirty tree pre-existing, untouched; this file is the only write.
- Sources actually grepped/listed this session: `/tmp/opencode/dump2/D2E1..D2E25` (actors censuses, `series_*.jsonl`, `ftuepoke/ftuesave_*.json`, `goto_*.json`, `oracle_*.jsonl`, screenshots list), `docs/loop/dump2/REPORT.md` + `docs/loop/dump2/{missing107,unparsed86}.md` + `static_gaps.json`, `docs/loop/cycle4_correctness/{dump2_review_static,dump2_review_runs,r2_receipts,r2_receipt_targeting,proof_census}.md`, `audit*.md`/`audit2_*.md` headers for NEW/EXTENDS adjudication, `tools/ue4ss/output/CXXHeaderDump/` (1050 headers; `TAT.hpp` 14,341 lines, grepped class-by-class), `extracted/json` inventories, live `game/src` greps quoted per idea.
- Ranking: evidence freshness (D2E14–D2E25 + D2E22 oracle = post-dates `dump2_review_runs` which stops at D2E13; r2 receipts at `08415d5b`; CXX classes never audited) × player impact. V-numbers are in rank order.
- CXX picks (choice justified per idea): **PowerNetwork trio** (`ATATPowerLine`/`UTATPowerNetworkComponent`/`ATATPowerJunction` — thick native surface, 33 live actors, 0 port hits), **PuddleCluster** (`ATATPuddleCluster` — weather-coupled fields port's fixed-lifetime puddle cannot express), **PatrollingSecurityCamera + SecretRoomTeleporter** (device family entirely absent from port greps while sibling turret/beam devices are audited).

---

## V-01 — D2E22 oracle ran in the Den: 90/252 UNRESIDENT is a residency artifact, not coverage
- **Evidence:** `/tmp/opencode/dump2/D2E22/oracle_verdicts.jsonl` (machine-counted this session: CONTRADICTION 153 · UNRESIDENT 90 · UNRUN 9), `oracle_loot.jsonl`/`oracle_hearing.jsonl`/`oracle_cdo.jsonl` (all `UNRESIDENT`, `numobj=72705`), `D2E22/run_D2E22.log` (`map=ftue-citymap-f9path`, GU 72705 = Den), vs `/tmp/opencode/dump2/D2E3/fname_s225.json` `find` showing `DT_HearingStimProperties @0x775c5790` + `DT_LootInfo_Quest @0x37a45fd0` resident in Guildhall and `D2E22/fname_s240.json` `find: DT_HearingStimProperties: []`.
- **Unasked question:** 90 UNRESIDENT verdicts are being read as "oracle checked, object absent" when the run was in the hub where mission DTs/CDOs are never resident — does any downstream gate/doc count D2E22 verdicts as evidence either way?
- **Method:** re-run `tools/re/oracle_diff.py` verdicts against a D2E3-class mission snapshot (Guildhall, GU 146423); diff UNRESIDENT→resolved per claim id; flag any consumer of `oracle_verdicts.jsonl` that treats Den-run UNRESIDENT as PASS/FAIL.
- **NEW vs EXTENDS:** EXTENDS `dump2_review_runs` §4 harvest (reviewed D2E1–D2E13 only; D2E22 post-dates it) + A1-L6 (`tools/re/oracle_diff.py`).
- **Owner lane:** RE/oracle.

## V-02 — The 153 CONTRADICTIONs are one enum-encoding bug wearing 153 costumes; find the real mismatches hiding inside
- **Evidence:** `/tmp/opencode/dump2/D2E22/oracle_verdicts.jsonl` — every CONTRADICTION row is claim-table int (`recorded=2`) vs on-disk static enum string (`static='EStimSeverity::Heavy'` / lootType string), e.g. `ORA-DT-HEAR-AntiStealthActive-Severity`, `ORA-DT-LOOTMajor-Briefcase-lootType`; all 153 are `Severity`/`lootType` enum fields, zero numeric fields.
- **Unasked question:** after normalizing the int↔enum-string encoding, do any of the 153 become real value mismatches (wrong Heavy/Light assignment, wrong Major/Minor) that the echo currently masks?
- **Method:** join the 153 ids against `extracted/json/AI/Data/DT_HearingStimProperties.json` + loot DT dumps with a canonical enum map; recount; any row still mismatching after normalization is a genuine producer/claim defect.
- **NEW vs EXTENDS:** NEW (no prior audit adjudicates D2E22 verdict enum shape; `dump2_review_runs` predates the file).
- **Owner lane:** RE/oracle (A1-L6).

## V-03 — Door secondary-pivot sign is PROVEN subtract in native; does the port subtract?
- **Evidence:** `docs/loop/cycle4_correctness/r2_receipts.md` T2 (VA `0x14504e230` disassembly: `subsd xmm0,[rbx+axis]`, axis byte `[this+0x4c8]`, offset `[this+0x4a4]`, components `[this+0x378]`/`[this+0x478]`); port consumer `game/src/interact/swinging_door.gd` (proof_census REPAIR row, BC-14 FIX).
- **Unasked question:** the r2 receipt corrects a long-standing "angle+offset" assumption — is the port's secondary-pivot placement still adding where shipped code subtracts, on double doors everywhere?
- **Method:** read port pivot/offset math against the T2 register trace (axis map 1→Z,2→X,3→Y,4→Z,5→X,6→Y; widened `cvtps2pd`); probe-level check with an authored double door.
- **NEW vs EXTENDS:** EXTENDS proof_census `swinging_door.gd` REPAIR + A2 interact.
- **Owner lane:** A2 gameplay/interact.

## V-04 — FTUE overlay actor delta is exactly {Fairy 1, Waypoint 6, TutorialRunner 1, TriggerBox 1→5} — the 4 extra TriggerBoxes are unexamined
- **Evidence:** machine diff this session: `/tmp/opencode/dump2/D2E2/actors_s215.json` (Den baseline) vs `D2E18/actors_s240.json` (Den+FTUE): nonzero deltas only `BP_TutorialFairy_C 0→1`, `BP_TutorialFairy_Waypoint_C 0→6`, `BP_TutorialRunner_C 0→1`, `TriggerBox 1→5`; D2E22 identical to D2E18.
- **Unasked question:** `dump2_review_runs` A11 refuted "7 waypoints" (list=6) but nobody asked what the +4 TriggerBoxes are (step volumes? fairy path triggers?) or what `BP_TutorialRunner_C` owns — the port's tutorial has neither a runner actor nor trigger volumes.
- **Method:** pull the 5 TriggerBox actors' transforms/names from D2E18 `actors` list; join against `DA_Tutorial_ThievesDen` step conditions (`IsInVolume` exists in CXX `UTATTutorialCondition_IsInVolume`, TAT.hpp:13678); map boxes→steps.
- **NEW vs EXTENDS:** EXTENDS A6-02 (Den FTUE sequence missing) with a fresh live-delta angle; A11 only covered the waypoint count.
- **Owner lane:** A6 UI/FTUE.

## V-05 — `UTATTutorialAction_*`/`UTATTutorialCondition_*` subclass zoo (~40+~20 classes) vs the port's hand step engine
- **Evidence:** `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` lines 13418–13785 (class list grepped this session: `ShowPrompt`/`PlayFairyVO`/`MoveFairy` family actions, `AllOf`/`AnyOf`/`ContractInState`/`HasClueFact`/`IsInVolume` conditions); `extracted/json/Gameplay/Tutorial/DA_Tutorial_*.json` (7 `TATTutorialScript` dumps, NEEDS-PRODUCER in `docs/loop/dump2/unparsed86.md`); port `game/src/ui/tutorial_ui.gd` (proof_census UNPROVEN, ZERO-PROV).
- **Unasked question:** which authored action/condition subclasses actually appear in shipped DA_Tutorial_* scripts, and does the port engine implement their semantics or a look-alike subset (fairy VO advance, contract-state condition, unlock-content)?
- **Method:** census action/condition class names across the 7 DA dumps + `DA_Tutorial_ThievesDen.json` (57 exports per A6-02); diff against port tutorial dispatch; per-class verdict.
- **NEW vs EXTENDS:** EXTENDS A6-02 (sequence missing) + unparsed86 `TATTutorialScript` NEEDS-PRODUCER; subclass census is new.
- **Owner lane:** A6 UI/FTUE.

## V-06 — PowerNetwork is a whole shipped system with zero port surface (CXX pick 1)
- **Evidence:** `TAT.hpp:5713` `ATATPowerJunction` (PowerSurgeDuration, connector offsets), `:5726` `ATATPowerLine` (`StandingOnPowerLineGameplayTag`, `PowerSurgeGameplayEffect`, `_charactersOnPowerLine`, cable-sim fields), `:11633` `UTATPowerNetworkComponent` (roles, `AuthorityTriggerPowerSurge`); live counts: `D2E3/actors_s225.json` PowerLine_C ×12, PowerJunction ×19+3, PowerSupply_LightSwitch ×88, and `extracted/json/Gameplay/Interactables/ElectricPower/{BP_PowerLine,BP_PowerLineBase,BP_TATSpline_PowerLine,Curve_PowerSurgeKnockback_Table,GE_PowerSurge_Knockback_RootMotion}.json`; port greps this session: `PowerLine` 0 hits, `PowerNetwork` 0 hits in `game/src` (only `junction.gd`/`power_source.gd` stubs, both proof_census UNPROVEN/ZERO-PROV).
- **Unasked question:** can the shipped player stand on a power line and eat the surge knockback, and does breaking a junction surge the network — i.e. is an entire hazards/traversal system silently absent, or provably cosmetic?
- **Method:** read `BP_PowerLine*.json` CDO fields (surge stacks/duration, standing tag) + `Curve_PowerSurgeKnockback_Table`; check generated Guildhall placements (`grep -l PowerLine game/data/generated/levels/*/*.tatlevel.json` = 6 files this session); decide implement-vs-ledger.
- **NEW vs EXTENDS:** NEW (no audit lane claims PowerLine/PowerNetwork; nearest neighbours `junction.gd`/`power_source.gd` rows never examined the line/surge half).
- **Owner lane:** A2 devices.

## V-07 — Acoustic portals: 130 live actors in Guildhall vs a 54-line port stub
- **Evidence:** `D2E3/actors_s225.json` `BP_TATAcousticPortal_C` ×130 (also ×129 D2E6); CXX `tools/ue4ss/output/CXXHeaderDump/BP_TATAcousticPortal.hpp` (`UTATAudioPortalComponent`, `AssociatedOpenedActors`); port `game/src/devices/acoustic_portal.gd` = 54 lines (proof_census UNPROVEN, ZERO-PROV: configure/set_player/set_action_targets only).
- **Unasked question:** portal open/close state (which actors "open" a portal, per `AssociatedOpenedActors`) drives hearing occlusion between rooms — the port stub's semantics were never compared against the BP/component contract.
- **Method:** dump `BP_TATAcousticPortal.json` component fields + `UTATAudioPortalComponent` CXX fields (TAT.hpp:8495 region); enumerate port portal consumers; test a doorway pair end-to-end (noise through open vs closed portal).
- **NEW vs EXTENDS:** NEW (proof_census flags the file ZERO-PROV but no audit owns the portal contract).
- **Owner lane:** devices + stealth/hearing (A2-L3/A5 audio edge).

## V-08 — 801 GuardDefensiveLocation actors live in Guildhall; port guard placement never asks them
- **Evidence:** `D2E3/actors_s225.json` `BP_SmartObject_GuardDefensiveLocation_C` ×801 (`×908` in D2E6); CXX `TAT.hpp:5130` `ATATGuardDefensiveLocation : ANavigationObjectBase` (empty shell — placement is data, not code); `SmartObjectDefinition` is in the parsed-but-unconsumed 17 (`dump2_review_static.md` §1.1); port `game/src/missions/guard_placement.gd` (127 lines, proof_census REPAIR, PD R1, BC-72 RE-GAP) normalizes buckets with no SmartObject input.
- **Unasked question:** defensive-location SmartObjects are the authored "guards hold here" anchors — does the port place/route guards ignoring 801 authored anchors in favour of invented bucket rules?
- **Method:** extract the 801 transforms from D2E3 actors; check overlap with port patrol/defensive positions in generated Guildhall data; read `SmartObjectDefinition` dumps for slot/defensive semantics.
- **NEW vs EXTENDS:** EXTENDS proof_census `guard_placement.gd` REPAIR + R-16-adjacent spawn cluster; the live-count angle is new.
- **Owner lane:** A2 missions/AI.

## V-09 — `goto-citymap` stand math disagrees with REPORT's parchment numbers (95 cm Y / 51–60 cm Z)
- **Evidence:** `/tmp/opencode/dump2/D2E24/goto_citymap.json`: `actor_loc [271.64,26800.51,4011.37]`, component `rel [0,95,0]`, `chosen_tabletop.world [271.64,26895.51,4011.37]`, `stand [391.64,26895.51,4051.37]`, `rot_written [-57.72,180,0]`; vs `docs/loop/dump2/REPORT.md:43` "parchment at world `[276.90, 26802.07, 4111.37]`, stand `[396.90, 26802.07, 4102.37]`, ControlRotation `[-49.60,180,0]`"; D2E25 stand `[396.9,26802.07,4102.37]` per REPORT §1 table.
- **Unasked question:** which point is the parchment surface (actor origin vs +95 cm component vs SCS mesh bounds) and why do D2E24/D2E25 stands differ by ~93 cm in Y and ~51 cm in Z — is the CityMap interactable simply too small a target for the current stand derivation, explaining 7 failed runs?
- **Method:** reconstruct BP_CityMap SCS from D2E24 `components` (incl. the `scale [-1,1,1]` mirror and the world-mesh component at rel==actor_loc) + `BP_MapNode_C` interactable bounds from D2E17 `goto_205.json` (`target [336.64,26810.51,4111.37]`, stand `[476.64,…4061.37]`); derive the authored interact range from the BP dump.
- **NEW vs EXTENDS:** EXTENDS REPORT §6.1/§6.2 closers (FTUE mission entry / interaction prompts wall).
- **Owner lane:** RE driver (oracle lane).

## V-10 — ControlRotation aim works (D2E18) yet the rendered frame never changes (D2E24/25): camera-manager override?
- **Evidence:** `/tmp/opencode/dump2/D2E18/goto_125.json` (`write_ctrlrot_bytes: 24`, controller `0x385acd00`) — REPORT §1: pawn rotation inert (D2E17), `AController::ControlRotation+0x328` moves camera (D2E18); but D2E24/D2E25 `shot_citymap.png`/`shot_s288.png` render "unchanged from every prior write" (REPORT:43) with pitch −57.7° vs −49.6°.
- **Unasked question:** is the view being re-driven every frame by the camera manager/blend (so writes decay), or is the stand point simply framing the same tabletop at both pitches — the two hypotheses need opposite fixes.
- **Method:** pixel-diff `D2E24/shot_citymap.png` vs `D2E25/shot_citymap.png` vs D2E2 Den baseline; check `poll`/`series` camera rows in D2E24 if any; single-variable pitch sweep screenshot set.
- **NEW vs EXTENDS:** EXTENDS REPORT Rung-2 verdict (interaction prompts negative) — the *reason* split is unasked.
- **Owner lane:** RE driver.

## V-11 — D2E19 is a second truncated run nobody disclosed: no `owner_after.txt`, no cleanup line
- **Evidence:** this session: `ls /tmp/opencode/dump2/D2E19/owner_after.txt` → absent (only D2E19 of 25 lacks it); `grep -l leftover_game_procs /tmp/opencode/dump2/D2E*/run_*.log` = 24 files, D2E19 missing from the list; `dump2_review_runs` A14 already refuted "every run" for D2E13 (reviewed ≤D2E13) and REPORT §1 still claims it for all runs.
- **Unasked question:** if D2E19 died mid-timeline like D2E13, were its `goto`/teleport verdicts (stand-height/pitch series D2E19–D2E23) collected from a dying process — and does any REPORT conclusion rest on D2E19?
- **Method:** read `D2E19/run_D2E19.log` tail vs D2E13's truncation signature; cross-check which REPORT claims cite D2E19–D2E23.
- **NEW vs EXTENDS:** EXTENDS A14 (D2E13-only at review time); D2E19 instance is new.
- **Owner lane:** RE hygiene (A8 gates edge).

## V-12 — Hearing `queue_max=4` (mission) vs events `[]` forever: the port has no stimulus queue at all
- **Evidence:** `/tmp/opencode/dump2/D2E3/series_s225.jsonl` hearing rows (42, `queue_max` 4 on mission objs per `dump2_review_runs` §2/H12, `events` empty in all rows); D2E6 50/50; this session `grep -rn queue_max game/src` = 0 hits; port hearing in `game/src/ai/hearing_data.gd` (proof_census REPAIR).
- **Unasked question:** shipped hearing is a bounded queue (depth 4, CDO-range obj 0) — when full, are stimuli dropped/coalesced/prioritized? The port models instantaneous radius checks, so burst-noise behaviour (firecracker + footsteps same tick) may diverge observably.
- **Method:** live stimulus-injection poll (scripted loud events) reading `queue_num/queue_max/events` transitions in `series_*.jsonl`; compare port `noise_bus.gd` (proof_census REPAIR) overflow behaviour.
- **NEW vs EXTENDS:** EXTENDS H12 (harvest recorded the value; semantics unasked) + proof_census hearing cluster.
- **Owner lane:** A2 stealth/AI.

## V-13 — `SpeedOfSoundSq=0` live + ABSENT non-zero write in exe ⇒ hearing is instant-radius, not time-of-flight. Is the port's decay law still propagation-shaped?
- **Evidence:** `docs/loop/cycle4_correctness/r2_receipts.md` T4 (offset `+0x88` proven ×2 structs; `343²`/`34300²` byte scans 0 hits; verdict ABSENT+record); live reconfirmed `D2E3` 42/42 rows `speed_of_sound_sq=0.0` (`dump2_review_runs` H7); authored range is `HearingRange 2500` (T5 config struct `+0x50`).
- **Unasked question:** with sound-speed-squared never written, UE hearing cannot do distance-delay — does any port leg still model delay/attenuation-by-travel-time (or a decay curve borrowed from a propagation assumption)?
- **Method:** audit `hearing_data.gd`/`noise_bus.gd` decay application against `DT_HearingStimProperties` MaxRange/Severity rows; the enum-encoding verdicts (V-02) must be settled first so Severity values are trustworthy.
- **NEW vs EXTENDS:** EXTENDS R2-T4 + proof_census `hearing_data.gd` REPAIR (BC-05/29/73); cross-proof chain is new.
- **Owner lane:** A2 stealth.

## V-14 — Targeting considerations: producer drops the `Considerations[]` wiring, so even a correct Ghidra equation has nothing to consume
- **Evidence:** `docs/loop/cycle4_correctness/r2_receipt_targeting.md` port cross-check (entries are only `{kind,name,package,asset,inputs}` — no `Enabled`/`ResponseCurve`/`EvaluationCondition`, no `TargetingTag`/`TargetType`); `grep -rn targeting_considerations game/src` = 0 (re-run this session); data side: 9 DAs in `extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_*.json` with `RC_BoolIsTrue` ×35 `AlwaysEvaluate` (r2 receipt data cross-check).
- **Unasked question:** the R-17 closer is sequenced (a) Ghidra equation → (b) producer preservation → (c) interpreter — but (b) is blocked on nothing: why is the wiring still dropped, and can (b) land now so (c) is unblocked when (a) closes?
- **Method:** diff `game/data/generated/gameplay/guard_behavior.json:47268` array entries against the 9 DA dumps field-by-field; producer ticket to carry wiring verbatim.
- **NEW vs EXTENDS:** EXTENDS R-17 (`dump2_review_static.md` §4.3) — the receipt named sequencing; nobody filed (b) as its own audit.
- **Owner lane:** A1-L3 (state_tree producer) + A2 AI.

## V-15 — `MinDistance` (offset `0x28`) exists in binary, nowhere in shipped DA data: the CDO default is the authored lower bound nobody has read
- **Evidence:** `r2_receipt_targeting.md` per-field verdicts (`MinDistance` struct `0x1480aa8f0` → `0x28`; "appears nowhere in the extracted DA data"); DA data cross-check: `MaxDistance` ×6 with values 5000/10000/etc.
- **Unasked question:** guards' Distance consideration is `Min <= dist <= Max` with an unread Min — if the CDO default is 0 the port lucks out; if it's e.g. 300, close-range targeting diverges today.
- **Method:** live-probe the Distance input CDO (gucensus pattern, mission snapshot not Den — see V-01) or TatDump the CDO export if present in `extracted/json/AI/StateTrees/Targeting/`.
- **NEW vs EXTENDS:** NEW (r2 receipt records absence; no audit owns reading the default).
- **Owner lane:** RE/AI.

## V-16 — PuddleCluster weather health: port puddles have fixed lifetimes; shipped puddles die by weather (CXX pick 2)
- **Evidence:** CXX `TAT.hpp:5824` `ATATPuddleCluster` (`PuddleMaxHealth`, `PuddleHealthUpdatesPerSecond`, `OutsidePuddleHealthLossPerSecondFromWeather`, `PuddleLifetimeAfterRemove`, `PuddleClusterLifetimeAfterLastPuddleRemoved`, `PuddleActorMovementEffects`); live: `BP_Puddle_C` mentions 61 in `D2E3/actors_s225.json`, 124 in D2E6 (this session grep); dump `extracted/json/Gameplay/Tools/PrimaryTools/MagicSlime/BP_MagicSlime_PuddleCluster.json` (SuperStruct `Class'TATPuddleCluster'`); port: `game/src/interact/slip_puddle.gd` single-puddle setup (proof_census UNPROVEN) + `slithersap_projectile.gd:13` comment "1.5 m / 30 s" vs `:26` `PUDDLE_RADIUS_M=2.0` — the two port comments already disagree.
- **Unasked question:** do placed puddles persist/evaporate by weather exposure in shipped play (making routing/timing weather-dependent), and which radius/lifetime does the authored cluster actually use?
- **Method:** read BP_MagicSlime_PuddleCluster CDO defaults; join `BP_Puddle_*` placements in generated levels; compare against slip_puddle constants and the 1.5-vs-2.0 m comment contradiction.
- **NEW vs EXTENDS:** NEW (no audit claims PuddleCluster fields; slip_puddle row is generic DATA*).
- **Owner lane:** A2 devices/interact + weather edge.

## V-17 — PatrollingSecurityCamera: native class with live actors, zero dumps, zero port (CXX pick 3)
- **Evidence:** CXX `TAT.hpp:5463` `ATATPatrollingSecurityCamera : ATATVisionPerceptionDevice` (`DelayBeforeMovingAfterDetectingPlayer`, TurnOn/Off animation tags+prompts, `_movementComponent`); this session: class name appears 3× in each of `D2E3`/`D2E6` actors files, `find extracted/json -iname "*Patrolling*"` = 0, `grep -r PatrollingSecurityCamera game/src` = 0 — while sibling `ATATSecurityTurret` (`:6060`) is the most-probed device in the corpus.
- **Unasked question:** is the patrolling camera placed under a BP subclass name (dumped but unrecognized) or is it native-only/dead — and if placed, a whole moving-sensor device family is missing from the port.
- **Method:** resolve the 3 actor entries' full class names in D2E3 actors JSON; search `extracted/json` for the BP parent; check generated levels for placements.
- **NEW vs EXTENDS:** NEW.
- **Owner lane:** A2 devices/RE.

## V-18 — SecretRoomTeleporter requires thief vision; port's `thief_vision` action is a phantom (B2-09) — are secret rooms therefore unreachable-by-design in the port?
- **Evidence:** CXX `TAT.hpp:6048` `ATATSecretRoomTeleporter` (`_requireThiefVision`, `_targets`, pre/post teleport cues); dumps exist: `extracted/json/Gameplay/Interactables/SecretRoom/BP_SecretRoom_Teleporter.json`, `Gameplay/Abilities/Cues/Abilities/SecretRoom/GC_SecretRoomTeleport_{Pre,Post}.json`; this session grep: `SecretRoomTeleporter` in `game/src` = 0, in D2E3/D2E6 actors = 0; `docs/loop/cycle4_correctness/audit2_input.md` B2-09 (`thief_vision` phantom action).
- **Unasked question:** two independently-flagged holes compose: if teleporters gate on thief vision and the port's thief-vision verb is phantom, secret-room content silently vanished — was that compounding ever traced?
- **Method:** find teleporter placements in generated tatlevels (which maps?); read BP CDO `_requireThiefVision` value; trace port thief-vision state consumers.
- **NEW vs EXTENDS:** NEW cross-link (B2-09 covers the verb; nobody covered the teleporter).
- **Owner lane:** A2 gameplay/stealth.

## V-19 — GetRandomLootItem percent-vs-weight semantics still NEEDS-DEEPER; port fairy odds ride on an unproven reading
- **Evidence:** `r2_receipts.md` T3 (params `minorLootChance +0x8`/`majorLootChance +0xC` proven; constants `1.0/6.0` are BP CDO `BP_PickpocketFairy_FollowActor.json:629-630`; semantics NEEDS-R2-DEEPER, vtable body); port `game/src/player/pickpocket_fairy.gd` (proof_census UNPROVEN, PD L3).
- **Unasked question:** if `1.0/6.0` are weights not percents (1% vs 6% vs normalized 1/7), fairy loot distribution differs by an order of magnitude — which reading does the body implement?
- **Method:** Ghidra-decompile the C++ body via the class vtable (r2 receipt names the anchor: `GetRandomLootItem` registration `0x1481bf868`, exec family `0x14505e5f0`); until then, live-pickpocket sampling is the fallback.
- **NEW vs EXTENDS:** EXTENDS R2-T3 + A5 fairy section (A5 covered invented constants, not this semantics leg).
- **Owner lane:** RE (r2/Ghidra ligature) → A2.

## V-20 — Quest-capacity charge path (G-B1) reopened at the right VA: does a quest pickup spend `InventorySlotMaxCapacity`?
- **Evidence:** `r2_receipts.md` T3 (real native `UTATLootInventoryComponent`, `InventorySlotMaxCapacity +0x160` struct `0x1481aaf70`, toggle `+0x100` probed-not-proven; charge semantics in C++ body, "correct G-B1 target VA family `0x14505d200`"); T2 proves the old target `0x14504e230` was a door setter (mislabel closed); oracle `C2-07-20` (`InventorySlotMaxCapacity == 12`, port `loot_inventory.gd:34`) UNRESIDENT in D2E22.
- **Unasked question:** REPORT's N7 ("does quest pickup charge capacity or a separate path?") is still open with a corrected anchor — port loot_inventory quest handling was written against the wrong-VA folklore.
- **Method:** r2/Ghidra pass on the `0x14505xxxx` family per receipt; static check of port quest-charge call sites meanwhile.
- **NEW vs EXTENDS:** EXTENDS R2-T3/N7 + proof_census `loot_inventory.gd` UNPROVEN (PD L1, BC-79 RE-GAP).
- **Owner lane:** RE → A2 interact.

## V-21 — Turret difficulty tuning map (`_difficultyToTuningMap` @0x530) never probed live; only 3 of ~15 turret fields have values
- **Evidence:** CXX `TAT.hpp:6060-6084` `ATATSecurityTurret` full field list (`_difficultyToTuningMap`, `_allowManuallyChangingPowerState`, `_projectileType`, TurnOn/Off prompts); live harvest stopped at 3 fields (`D2E3/gucensus_s225.json` probes, H1–H6); `dump2_review_runs` §4 explicitly not-harvested: `MaxAge/LoseSightRadius/_swivel*/_difficulty*Map`, projectile `MaxSpeed`; oracle rows `C2-06-12` (MaxAge 5.0) + `C2-06-14` (LoseSightRadius 1200) UNRESIDENT in D2E22.
- **Unasked question:** port `security_turret.gd` difficulty intervals (proof_census REPAIR BC-50) were tuned against CDO dumps — do travelled instances on each difficulty actually carry the map values, or is per-difficulty tuning BP-side fiction?
- **Method:** extend the gucensus probe set on a mission snapshot (D2E3 turret instances ×7 travelled + CDO) to the full CXX field list; diff per-difficulty.
- **NEW vs EXTENDS:** EXTENDS H1–H6/A32 + R2-T1 (offsets proven; values still 3-field shallow).
- **Owner lane:** A2 devices/RE.

## V-22 — Bouncer lose-sight 30.0 vs GuardBase 25.0: port default is right for one pawn family and wrong for the other — is the Bouncer path ever exercised?
- **Evidence:** `r2_receipts.md` T5 (offsets `LoseSightRadius +0x54` config / `+0x4` shadow proven; values BP CDO: `AIC_GuardBase.json Fresh.LoseSightRadius=2500`, `AIC_Bouncer.json=3000`); port default `LOSE_SIGHT_RANGE=25.0` (`guard_ai.gd:92` per receipt); oracle `C2-01-051` UNRESIDENT in D2E22; live D2E3 has `AIC_Bouncer_C` ×24 controllers (dump2_review_runs §1).
- **Unasked question:** 24 live Bouncer controllers in Guildhall read a 30.0 radius the port's single-constant model cannot express — does the port's Bouncer/enforcer pawn path inherit 25.0 silently?
- **Method:** trace port pawn-family selection (GuardBase vs Bouncer rows in `sight_model.gd`/guard placement) against the two AIC dumps; live-probe one Bouncer CDO in mission.
- **NEW vs EXTENDS:** EXTENDS R2-T5 ("Bouncer stays an escalation row") + proof_census `guard_ai.gd` REPAIR BC-51.
- **Owner lane:** A2 AI.

## V-23 — Camera procedural-feel configs (Bob/Dip/LocationLag/RotationLag/PitchOffset): five authored DAs, zero producers, hardcoded port camera
- **Evidence:** `docs/loop/dump2/unparsed86.md` NEEDS-PRODUCER rows for `TATCameraBobConfig` (`DA_CameraBob_Config.json` Left/Right/UpDown/Roll curves + `DisabledGameplayTags`), `TATCameraDipConfig`, `TATLocationLagConfig`, `TATRotationLagConfig`, `TATPitchOffsetConfig` (all under `extracted/json/Character/Player/ProceduralCamera/`); CXX `UTATCameraBobConfig` TAT.hpp:8674, `UTATLocationLagConfig`:10692, `UTATPitchOffsetConfig`:11465, `UTATRotationLagConfig`:12271; port precedent: VelocityFOV hardcoded transcription (`thief_character.gd:2617-2628`, dump2_review_static §2.1 PASS-as-transcription).
- **Unasked question:** first-person feel (bob on walk, dip on land, lag on turn) is curve-authored — the port hand-codes none of these five curves; which are player-perceptible in normal play vs only in sprint/land moments?
- **Method:** read the 5 DA dumps (curve keys + disabled-tag sets); check port `thief_character.gd` procedural camera sites for look-alike constants; producer sketch per config.
- **NEW vs EXTENDS:** EXTENDS unparsed86 NEEDS-PRODUCER cluster + proof_census `thief_character.gd` REPAIR; per-config perceptibility ranking is new.
- **Owner lane:** A1-L5 (producer) → B3 physics/camera.

## V-24 — `C_Ranking_EscapeOrderBonus` curve (0,100)(1,50)(2,25)(3,15): consumed at runtime? interpolated how? (R-01 still open, now with a test pinning only the path string)
- **Evidence:** `dump2_review_static.md` §2.4/R-01 (probe keys verified; `project_settings.json:660` path-only); this session: `tools/parse_project_ini.py:922` reads ini key only, `tools/test_parse_project_ini.py:354` pins the path literal; `grep EscapeOrder game/src` = 0; CXX `UTATRankingFunctionLibrary` TAT.hpp:12194 is an empty shell (consumption is BP-side).
- **Unasked question:** escape-order bonus is score money on every match end — step or linear interpolation between the 4 keys changes payouts for 2nd/3rd place teams; the port pays without the curve at all.
- **Method:** locate the BP consumer of the ini key in extracted Matchmaking dumps; if BP bytecode names the interp node, pin it; else live match-end read.
- **NEW vs EXTENDS:** EXTENDS R-01 (dump2_review_static queue).
- **Owner lane:** A1-L2 (matchmaking producer) / A2 missions payout.

## V-25 — `BP_PhysicalCloth` + ChaosCloth config: are main-menu tarps simulated or frozen? (R-02, now with full CXX field surface)
- **Evidence:** `dump2_review_static.md` §2.2/R-02 (probe exports=7, `TickInterval 0.04` TG_PostPhysics, `SKM_TarpA`); harvest H19–H22 (CollisionThickness 0.0 / SelfCollisionThickness 1.0 / MaxIterationCount 1); CXX `tools/ue4ss/output/CXXHeaderDump/ChaosCloth.hpp` (107 lines: full `UChaosClothConfig` 0x148 surface) + `BP_PhysicalCloth.hpp` (`TarpMesh @0x02B0` only); port grep `PhysicalCloth` = 0.
- **Unasked question:** with `MaxIterationCount=1` and zero collision thickness, is the shipped cloth effectively a rigid wobble — i.e. would even a faithful port cloth consumer be indistinguishable from static until those values change?
- **Method:** live Steam main-menu observation (GPU-serial) of tarp motion vs the CDO values; placement census in `BeautifulCorner_Startscreen_P` tatlevel (12 hits, §2.2).
- **NEW vs EXTENDS:** EXTENDS R-02 + A7 visual (screenscape is the first thing players see).
- **Owner lane:** A7 visual/RE.

## V-26 — Media id-join (R-03): 13 tutorial FileMediaSources ↔ 15 mp4 ↔ `videos.json` ids, with 2 sources at zero consumers
- **Evidence:** `dump2_review_static.md` §2.6 (15 mp4 verified on disk; `advanced_change_match_difficulty*` ×2 consumer_grep 0/0; mapping "only probe-asserted"); probes in `/tmp/opencode/dump2/probe/TAT_Content_Movies_Tutorial_FTUE_*.json` (listed this session).
- **Unasked question:** do the two zero-consumer tutorial videos play anywhere in shipped FTUE (infographic widgets?), or are they orphaned media the port correctly ignores — the join has never been run as a table.
- **Method:** offline three-way join (probe FilePaths × `game/data/generated/videos.json` × loose mp4 list); any unjoined id is a finding either way.
- **NEW vs EXTENDS:** EXTENDS R-03.
- **Owner lane:** A5 effects (media) / A6 FTUE.

## V-27 — SKM_Tarp "consumed" overstatement (R-04): exported ≠ placed
- **Evidence:** `dump2_review_static.md` §2.3 caveat (runtime places `SM_Tarp*` statics per dump2 claim; `SKM_Tarp*` glb existence ≠ placed); assets verified in §2.3 (`extracted/assets/TAT/Content/ClothSimulation/SKM_Tarp{A,B,C}.glb`).
- **Unasked question:** if no tatlevel places SKM_Tarp, the CONSUMED-VIA-OTHER-PATH disposition inflates coverage by 3 packages and hides the real gap (cloth never renders).
- **Method:** `grep SKM_Tarp game/data/generated/levels` vs `SM_Tarp`; join with §2.2 placements.
- **NEW vs EXTENDS:** EXTENDS R-04.
- **Owner lane:** A7 visual.

## V-28 — MPC_PlayerStealth: 217 live `MaterialParameterCollectionInstance` in the Den census; port stealth-visibility may bypass the shipped channel
- **Evidence:** `/tmp/opencode/dump2/D2E22/fname_s240.json` top40 (this session): `MaterialParameterCollectionInstance` ×217 instances in-mission-hub; `dump2_review_static.md` R-12 (`MPC_PlayerStealth.json` example; no gd MPC consumer, grep MPC_/PlayerStealth = 0); port light model `game/src/stealth/light_probe.gd` (proof_census UNPROVEN).
- **Unasked question:** if BPs drive stealth visibility through MPC scalar parameters at runtime, the port's computed light/elibility may double-apply or miss the authored curve entirely.
- **Method:** dump the 8 MPC assets (`extracted/json/MaterialLibrary/Utility/MPC_*.json`); find BP writers of MPC values in extracted bytecode/dumps; compare against port visibility math inputs.
- **NEW vs EXTENDS:** EXTENDS R-12 (RE-grade item) with a fresh live-count anchor.
- **Owner lane:** RE (native leg) → A2 stealth/A7.

## V-29 — AkAcousticTexture curves (R-05): AT_* payloads are exported but never glob-read; transmission loss may be authored-per-surface
- **Evidence:** `dump2_review_static.md` §2.12/R-05 (8 `AT_*.json` in `extracted/audio-meta/Audio/Textures/`; `parse_wwise.py:1101` consumes refs only); A5 audio census (`audit_effects.md`: ~820 orphaned Wwise events).
- **Unasked question:** do shipped rooms attenuate through walls by AT transmission curves the port replaces with a single occlusion scalar?
- **Method:** read one AT dump's curve payload vs `extracted/audio-meta` twin; trace which port path (audio_manager occlusion) would consume it.
- **NEW vs EXTENDS:** EXTENDS R-05 + A5-Audio.
- **Owner lane:** A5 effects/audio.

## V-30 — FoliageType density loss (R-08): meshes ship, placement density doesn't — Den live census shows the authored system
- **Evidence:** R-08 (`SM_sf2_*_FoliageType.json` ×40 unread; port foliage gate `level_loader.gd:463-469`); live: `D2E18` fname/actors `InstancedFoliageActor` ×2 in Den, `BP_sf2_nettle_01_C` ×28 only-in-D2E3 (this session class diff).
- **Unasked question:** exterior density (Guildhall periphery greenery) is authored in FoliageTypes the port never parses — how much vegetation is missing vs the live 28-nettle/2-actor baseline?
- **Method:** read 2–3 FoliageType dumps (instance counts/mesh refs); compare generated tatlevel foliage placements.
- **NEW vs EXTENDS:** EXTENDS R-08.
- **Owner lane:** A7 visual/A1-L4.

## V-31 — MaterialFunction(Instance) bake completeness (R-11): 179 live MaterialFunction instances in Den vs 115 dumped definitions
- **Evidence:** R-11 (params reach `materials.json` only via MIC CachedExpressionData bake, `parse_materials.py:357,746`); live `/tmp/opencode/dump2/D2E22/fname_s240.json` top40: `MaterialFunction` ×179 instances resident (this session).
- **Unasked question:** the bake captures cooked defaults — runtime-changed function parameters (weather/time-driven) have no channel; which shipped materials actually change params at runtime?
- **Method:** sample `ML*.json` instance dumps vs baked entries in `materials.json`; grep extracted BPs for parameter-setting calls on the sampled materials.
- **NEW vs EXTENDS:** EXTENDS R-11 + A7 materials.
- **Owner lane:** A7 visual/A1-L1.

## V-32 — Niagara NET_/NPC_ effect-type & parameter collections (R-13): loot-bag value cue is defined in a class the port never emits
- **Evidence:** R-13 (`NET_LootBagValue.json` example; `parse_vfx.py:511` sweeps `NS_*` only); A5-Niagara census (103/120 systems orphaned, `audit_effects.md`).
- **Unasked question:** `NET_LootBagValue` suggests loot-value feedback is effect-type-parameterized — is the port's loot pickup cue missing its authored value readout?
- **Method:** read NET dump fields; trace the NS_ system that references it; check port loot-cue spawn sites.
- **NEW vs EXTENDS:** EXTENDS R-13 + A5-Niagara (specific NET angle unexamined).
- **Owner lane:** A5 effects.

## V-33 — TATCharactersMetadata transcription vs Spider-for-everyone (R-14 × B3-02)
- **Evidence:** R-14 (values transcribed into `thief_character.gd:6,9,511,520,4290`, no producer); `audit2_physics.md` B3-02 (Chameleon and all thieves use Spider capsule/eyes; Base authoritative for non-Spider).
- **Unasked question:** the metadata DA is per-character (capsule/eyes per thief) — the transcription precedent froze Spider values for all; which non-Spider thieves are selectable in shipped loadout and what do their rows say?
- **Method:** read `DA_CharactersMetadata.json` rows vs the gd literals line-by-line; enumerate shipped roster.
- **NEW vs EXTENDS:** EXTENDS R-14 + B3-02.
- **Owner lane:** B3 physics/A1-L1.

## V-34 — Scene variants SC_/SS_ `Variants` field unread (R-15): shop/market dressing may be variant-authored
- **Evidence:** R-15 (`SC_POI_Example_VaultC.json`, `SS_TVTDefault_Shops.json`; `write_scene_variants` reads `SV_*` only); proof_census probe cluster `probe_scene_variant_{apply,overrides,traits}.gd` (listed among UNPROVEN rows).
- **Unasked question:** Guildhall shops/POIs carry variant sets the loader may or may not apply — is market dressing wrong-variant in the port today?
- **Method:** read one SC_ dump's Variants field; trace generated `scene_variants.json` coverage; compare a shop tatlevel's placed variant vs authored default.
- **NEW vs EXTENDS:** EXTENDS R-15.
- **Owner lane:** A1-L2/A7.

## V-35 — SpawnData vs SpawnBuckets (R-16): `DA_Guildhall_SpawnData` (90 groups) is read by nobody in the loader path that places guards
- **Evidence:** R-16 (`DA_OldManor_SpawnData.json` unread; `parse_spawners.py:495` globs `DA_SpawnBucket_*` only); proof_census `mission_controller.gd` DATA leg ("DA_Guildhall_SpawnData 90 SpawnGroups + 116 AlwaysSpawn spawners, no guard group"); live D2E3 spawner counts (`BP_MissionSpawner_MinorLoot_C` ×251, Throwable ×134, AmmoRefill ×46).
- **Unasked question:** AlwaysSpawn spawners (116) vs bucket spawns — which population drives loot density per contract, and does the port's spawner path reproduce it?
- **Method:** join DA_Guildhall_SpawnData groups against D2E3 live spawner class counts; check generated spawner output coverage per group.
- **NEW vs EXTENDS:** EXTENDS R-16 (live-count join is new).
- **Owner lane:** A1-L2/A2 missions.

## V-36 — EnvQuery (13) + EQS generators: guard SEARCH scoring equation is authored in a class family the port cites but never parses
- **Evidence:** `unparsed86.md` EnvQuery NEEDS-PRODUCER (`EQS_*.json`, `EnvQueryTest_Pathfinding` ScoringEquation; port cites at `animation_library.gd:559,568`); CXX generators grepped this session: `UEnvQueryGenerator_ActorKnowledge/ConditionalRoleAISet/DreadSpector/SharedTargetPartners/SmartObjectsWithUserTagsFromActor` (TAT.hpp:7895-7917).
- **Unasked question:** when a guard loses the player, SEARCH target selection is EQS-scored — the port picks search points by its own steering rules while citing EQS in comments.
- **Method:** read `EQS_ReactionEvaluator_Default.json` generator/test chain; map each generator to a port search behaviour or a gap.
- **NEW vs EXTENDS:** EXTENDS unparsed86 NEEDS-PRODUCER (EnvQuery row); generator-level census is new.
- **Owner lane:** A2 AI.

## V-37 — BehaviorTree `BT_WaitInfinite` + Blackboard `BB_NPC_Base` vs the hand FSM: wait semantics and blackboard keys are unasked
- **Evidence:** `unparsed86.md` rows (BT_WaitInfinite `BTTask_Wait WaitTime`; BB_NPC_Base Keys); proof_census `guard_bindings.gd` HEADER/UNPROVEN + `tree_model.gd` ZERO-PROV; settled contract (AGENTS.md): StateTree shadow-only, hand FSM ships.
- **Unasked question:** the shipped utility-wait path (BT service `UTATBTService_RunUtilityBehaviorsWithInjectionSupport` TAT.hpp:8587) may make guards wait on resources the hand FSM never models.
- **Method:** read BT_WaitInfinite + BB keys; list port FSM wait/idle states with no authored counterpart.
- **NEW vs EXTENDS:** EXTENDS proof_census statetree cluster (bindings/interpreter/model rows).
- **Owner lane:** A2 AI.

## V-38 — Drowsy utility behaviours (UBS_Drowsy + UBE_Drowsy_Sleep) and CombatCombos: two single-asset AI tables with no producer
- **Evidence:** `unparsed86.md` NEEDS-PRODUCER: `UtilityBehaviorSet` (`UBS_Drowsy_Neutral.json`), `UtilityStateEvaluator` (`UBE_Drowsy_Sleep.json`), `TATAICombatCombosAsset` (`DA_CombatCombos.json` Combos); CXX `UTATAICombatCombosAsset` TAT.hpp:8025, `UTATBTService_RunUtilityBehaviors…`:8587.
- **Unasked question:** drowsy/sleep escalation and melee combo chains are single-table authored — port guard_ai invents both progressions; which authored transitions are missing?
- **Method:** read the 3 dumps; diff transition/combo tables against port guard state machine.
- **NEW vs EXTENDS:** EXTENDS unparsed86 NEEDS-PRODUCER ×3 (clustered, unexamined).
- **Owner lane:** A2 AI.

## V-39 — Alertness/Escalation DAs bypassed: port reads BP `_EscalationStateToSettings`, shipped DA chain (`TATAlertnessSettingsAsset` + 4× `TATEscalationDataAsset`) unread
- **Evidence:** `unparsed86.md` rows (consumer note: sight_model reads BP path via `parse_gameplay.py:640`, not the DA); oracle `C2-06-22` (Decay Neutral 1.0 s) UNRESIDENT in D2E22; proof_census `sight_model.gd` UNPROVEN.
- **Unasked question:** decay curves (1/5/10/10 per audit D1 via BP dump) may differ between the BP-copied settings and the DA-authored ones — which is authoritative at runtime when both exist?
- **Method:** read `DA_AlertnessSettings.json` DecaySettings vs the BP `_EscalationStateToSettings` dump values; any divergence is a finding.
- **NEW vs EXTENDS:** EXTENDS unparsed86 NEEDS-PRODUCER ×2 + oracle C2-06-22.
- **Owner lane:** A2 AI/A1-L3.

## V-40 — Ping despawn 5.0 s authored vs 15.0 s port TTL, and PingSystemInfo/RadialSettings DAs unparsed
- **Evidence:** oracle `C2-02-19` in D2E22 verdicts ("Ping despawn 5.0 s vs port ttl 15.0", `hud.gd:6326`, UNRESIDENT only because Den); `unparsed86.md` NEEDS-PRODUCER `OSEPingSystemInfoAsset` (PingInfo/SpriteTextures/SprayPages) + `OSERadialSettingsAsset`; CXX `ATATPingActor` TAT.hpp:5477.
- **Unasked question:** a 3× ping-lifetime difference is player-visible in co-op callouts — was 15.0 a deliberate port extension (ledgered?) or drift, and do spray pages/textures exist in the DA the HUD hardcodes?
- **Method:** read `BP_PingActor_ScreenSpaceWidget.json` PingDespawnTime + DA_PingSystemInfo; check port TTL history/comments for a PORT_DECISION record.
- **NEW vs EXTENDS:** EXTENDS oracle C2-02-19 + unparsed86 Ping/Radial rows.
- **Owner lane:** A6 UI/HUD.

## V-41 — AbilitySet (39) + EffectSet (11) producers: tool-select sets are cited in code but loaded from nowhere
- **Evidence:** `unparsed86.md` NEEDS-PRODUCER (`AbilitySet_MapTool.json` Abilities[]; `EffectSet_ElectricalDevice.json` EffectEntries); `dump2_review_static.md` §2.10 (no producer emits AbilitySet; consumer cite `thief_character.gd:2281`); proof_census abilities probes (`probe_abilities_440/b1/b2/census_276/gap.gd` all UNPROVEN).
- **Unasked question:** GA_*.json flows into `abilities_runtime.json`, but the *sets* that grant them per tool/context have no loader — how does the port decide tool ability kits today?
- **Method:** census AbilitySet dumps (which tools/contexts); trace port kit-grant path (`game_data.gd` abilities_runtime consumers).
- **NEW vs EXTENDS:** EXTENDS unparsed86 ×2 + §2.10.
- **Owner lane:** A1-L2/A2 player.

## V-42 — InteractMontageMapping (hold vs instant) unparsed: hold-interact animation/cancel windows are authored data
- **Evidence:** `unparsed86.md` (`DAM_Interact_PlayerBase.json` `_instantInteractMontages/_holdInteractMontages`); montage census in `audit_effects.md` (199/213 montages unplayed, A5-Animation); CXX-synced-anim constraint classes `UTATSyncedAnimation*Constraint` TAT.hpp:8000-8019 (same cluster).
- **Unasked question:** hold duration/cancel points for lockpick, carry, revive etc. may live in this mapping — port hold timings (e.g. RESPAWN_HOLD_S bound per-ability in mission_controller) were bound ability-by-ability; is the mapping the missing index?
- **Method:** read DAM_Interact dumps; join montage names against port interact hold sites.
- **NEW vs EXTENDS:** EXTENDS unparsed86 + A5-Animation montage census.
- **Owner lane:** A5 effects/anim → A2 interact.

## V-43 — Ledge/Mantle anim sets vs B3-15 mantle limits: emitted limits unread because the anim-set selection is also unread
- **Evidence:** `unparsed86.md` `OSELedgeAnimSet` (`DAM_LedgeGrab_PlayerBase_WallClimb.json`) + `OSEMantleAnimSet` (`DAM_Mantle_PlayerBase_WallClimb.json`); `audit2_physics.md` B3-15 (mantle emitted limits 4.0 m/25°/ledge 2.5 m unconsumed); `TATAnimSetMapping`/`TATAnimSetTagTriggerSet` rows same file.
- **Unasked question:** traversal feel is two coupled gaps (limits + which clip plays) — closing B3-15 limits without the anim-set mapping still plays wrong clips at right thresholds.
- **Method:** read the DAM dumps + AnimSetMapping; enumerate port traversal clip selection sites.
- **NEW vs EXTENDS:** EXTENDS B3-15 + unparsed86 ×4 (Ledge/Mantle/Mapping/TagTrigger cluster).
- **Owner lane:** B3 physics/A5 anim.

## V-44 — PostMatchFeedbackTips + MatchQuestDescription DAs unparsed while post-match/quest UI is REPAIR
- **Evidence:** `unparsed86.md` NEEDS-PRODUCER (`DA_PostMatchFeedbackTips.json` Tips; `MQD_Vault_Example.json` Choices); proof_census `post_match_ui.gd` REPAIR (BC-68 FIX) and mission-prep/quest description paths.
- **Unasked question:** shipped post-match tips and match-quest choice text are DA-authored strings — port strings here are candidates for the invented-strings census (B6-04 territory) that nobody joined.
- **Method:** read both DA dumps; grep port literals against authored strings; route hits to B6 st_port or producer tickets.
- **NEW vs EXTENDS:** EXTENDS unparsed86 ×2 + B6-04 invented-strings audit (join is new).
- **Owner lane:** A6 UI/B6 loc edge.

## V-45 — TATUIColorsData semantic palettes vs hardcoded theme colours
- **Evidence:** `unparsed86.md` (`DA_UIColorsData.json` SemanticColorPalettes; "gd colors hardcoded today"); proof_census `art_nouveau_theme.gd` UNPROVEN (listed §A ui rows), `ui_colors` consumers via `game/src/ui/*`.
- **Unasked question:** semantic palette roles (success/danger/loot tiers) authored centrally — port hardcodes hexes per widget, so tier-colour drift is unmeasurable today.
- **Method:** read DA palettes; census hardcoded colour literals in `game/src/ui` by role-ish grouping.
- **NEW vs EXTENDS:** EXTENDS unparsed86 `TATUIColorsData` + proof_census theme row.
- **Owner lane:** A6 UI/A7 visual edge.

## V-46 — MapSprite + TransientMapActors DAs vs the CityMap stand struggle: authored map-actor data exists, port derives tokens ad hoc
- **Evidence:** `unparsed86.md` NEEDS-PRODUCER `TATMapSpriteDataAsset` (`DA_MapActorSprites.json` SpriteTable) + `TATTransientMapActorDataAsset` (`DA_TransientMapActors.json`); CXX `ATATTransientMapActor` TAT.hpp:6698, `UTATMapActorComponent`:10996, `ATATWorldMapBoundary`:7005 (auto-generated map texture machinery); D2E24 CityMap probe (V-09).
- **Unasked question:** city-map sprites/transient actors are data-authored — port map tokens may be invented placements (cf. proof_census `map_boundaries.gd` REPAIR BC-123).
- **Method:** read both DA dumps; compare against generated map-token data consumers.
- **NEW vs EXTENDS:** EXTENDS unparsed86 ×2 + proof_census map_boundaries REPAIR.
- **Owner lane:** A6 UI.

## V-47 — PeriodicChirpEmitter settings (CuckooClock/AV-alarm chirp delays) unread; alarm devices hand-roll cadence
- **Evidence:** `unparsed86.md` NEEDS-PRODUCER `TATPeriodicChirpEmitterToolSettings` (`DA_AVAlarmSettings.json` ChirpDelayTag/StartDelayPerTagCount; `DA_CuckooClockSettings.json`); CXX `ATATToolWorldActor_PeriodicChirpEmitter` TAT.hpp:6562; port `alarm_eye.gd`/`noise_alarm.gd` (proof_census: alarm_eye REPAIR BC-82, noise_alarm ZERO-PROV UNPROVEN).
- **Unasked question:** chirp cadence scaling with tag count is authored per device — port alarm timing constants were never diffed against these DAs.
- **Method:** read both DA dumps; find port chirp/delay constants in alarm devices.
- **NEW vs EXTENDS:** EXTENDS unparsed86 + proof_census device rows.
- **Owner lane:** A2 devices.

## V-48 — GlobalMaterialParameter config (`DA_PlayerGlobalMaterialParameters`) unparsed: global shader params (stealth/xray tint?) have no producer
- **Evidence:** `unparsed86.md` NEEDS-PRODUCER (Parameters[]; grep game/src = 0); CXX `UTATPlayerGlobalMaterialParameterConfig` TAT.hpp:11496 + component `:11489`; `MaterialParameterCollection` live instances ×217 (V-28) is the sibling channel.
- **Unasked question:** two global-parameter channels exist (MPC instances live ×217; this config DA) — which one actually drives player-visible tint/stealth shader state, and does the port's xray/stealth overlay (`xray_overlay.gd` ZERO-PROV) reimplement either?
- **Method:** read `DA_PlayerGlobalMaterialParameters.json` parameter list; grep extracted BPs for writers; compare port overlay constants.
- **NEW vs EXTENDS:** EXTENDS unparsed86 + R-12 cluster (V-28) — the DA-vs-MPC disambiguation is new.
- **Owner lane:** A7 visual/A2 stealth.

## V-49 — SmartObjectDefinition + AIStatesSpeedMapping (parsed-but-unconsumed 17): guard defensive slots and per-state anim speeds are in generated data nobody reads
- **Evidence:** `dump2_review_static.md` §1.1 list (17 classes / 1,694 dumped, recomputed CONFIRMED): `SmartObjectDefinition`, `TATAIStatesSpeedMapping`; CXX `UTATAIStatesSpeedMapping` TAT.hpp:8183; live SmartObject anchor count ×801 (V-08); port `animation_library.gd` guard tables hand-code speeds (A5-Animation census).
- **Unasked question:** per-AI-state animation speed mapping is parsed into generated data — do guard clip speeds in the port match it, or is every speed a hand constant?
- **Method:** locate generated outputs for both classes; diff speed tables against `animation_library.gd` role tables.
- **NEW vs EXTENDS:** EXTENDS `dump2_review_static` §1.1 (the 17 were recomputed but never dispositioned per-class; Lane A caveat stands) + V-08.
- **Owner lane:** A5 anim/A2 AI.

## V-50 — WidgetBlueprint (225) substring-unconsumed caveat: live UMG census (173 generated classes, thousands of slots in Den) vs `parse_umg` layouts
- **Evidence:** §1.1 list (`WidgetBlueprint` 225 dumped, substring-absent; Lane A caveat: renamed outputs defeat substring); live `/tmp/opencode/dump2/D2E22/fname_s240.json` top40 (this session): `WidgetBlueprintGeneratedClass` ×173, `HorizontalBoxSlot` ×413, `OverlaySlot` ×395, `CommonTextBlock` ×222 resident in the Den hub alone; proof_census `umg_layout_builder.gd` UNPROVEN.
- **Unasked question:** hub UI tree residency proves the shipped Den menus are UMG-composed — does `parse_umg` output actually cover the Den widget set, or only mission-prep screens?
- **Method:** join generated `ui/layouts/**` class names against the D2E22 resident widget-class census; name-level diff.
- **NEW vs EXTENDS:** EXTENDS §1.1 + A6 UMG findings (live census join is new).
- **Owner lane:** A6 UI.

## V-51 — DetectionSettings + HearingStimLoudnessModifiers (unconsumed 17): the two stealth-feel tables with no consumer on either side of the port
- **Evidence:** §1.1 list (`TATDetectionSettingsAsset` 3 dumped, `TATHearingStimLoudnessModifiers`); CXX `UTATDetectionSettingsAsset` TAT.hpp:9342, `UTATHearingStimLoudnessModifiers`:10182; port `sight_model.gd`/`hearing_data.gd` (proof_census UNPROVEN/REPAIR).
- **Unasked question:** detection thresholds per context and loudness modifier curves are authored assets — port stealth constants (cf. B3-10 multiplier clamps invented) may be tuned against neither.
- **Method:** read the dumps; diff modifier/threshold tables against port constants; join outcome to V-13/V-33.
- **NEW vs EXTENDS:** EXTENDS §1.1 (per-class disposition) + proof_census stealth rows.
- **Owner lane:** A2 stealth.

## V-52 — ClueSet/CompoundClueSet (43+ dumped, unconsumed-substring): clue facts reach the port via a renamed output — verify the join, don't trust the caveat
- **Evidence:** §1.1 (`TATClueSet` 43, `TATCompoundClueSet`); `dump2_review_static.md` §1 caveat (substring semantics UNVERIFIED; renamed outputs defeat it); A1-L2 clues producer exists (`tools/parse_clues.py`, `audit_parsers.md` A1-L2 remit).
- **Unasked question:** the caveat has been quoted for two cycles — does every shipped ClueSet asset's facts actually survive into `clues.json` consumers (clue_reader_ui ZERO-PROV, proof_census), or are compound sets silently flattened?
- **Method:** asset-level join: 43 ClueSet dump names × generated clues output × port clue-reader resolution paths.
- **NEW vs EXTENDS:** EXTENDS §1.1 caveat + A1-L2 (join unrun).
- **Owner lane:** A1-L2/A6 UI.

## V-53 — ResponseCurve/CurveLinearColor (unconsumed): targeting `RC_BoolIsTrue` curves are data the equation (V-14) will need typed, not raw
- **Evidence:** §1.1 (`ResponseCurve`, `CurveLinearColor` unconsumed-substring); `r2_receipt_targeting.md` data cross-check (every DA consideration wires `ResponseCurve: RC_BoolIsTrue/RC_BoolIsFalse`); `tools/parse_curves.py` CURVE_TYPES (CurveFloat/LinearColor/Vector — dump2_review_static §4.4 note).
- **Unasked question:** response-curve evaluation shape (bool gate vs falloff) is half the targeting equation (V-14/V-15) — are the RC_* curve assets parsed into anything the future interpreter could evaluate?
- **Method:** locate RC_BoolIsTrue assets in `extracted/json`; check producer emission; specify the typed form the interpreter needs before either lands.
- **NEW vs EXTENDS:** EXTENDS R-17 cluster (V-14) + §1.1.
- **Owner lane:** A1-L3/A2 AI.

## V-54 — Auto-exposure controller+meter ZERO-PROV pair (433 lines combined) vs authored exposure: port reimplements a meter the shipped game may drive from settings
- **Evidence:** proof_census ZERO-PROV list: `game/src/core/auto_exposure_controller.gd` (169L) + `auto_exposure_meter.gd` (264L), both COV GAP "no RE ticket"; sibling `auto_exposure.gd` is HEADER/UNPROVEN; A7 visual covers tonemap fragmentation (A7 top-5).
- **Unasked question:** exposure metering is a readback loop the port invented wholesale — what does the shipped PostProcess/settings chain author (cf. `UTATUserSettings` MotionBlur/SprintToggle oracle rows C2-02-56/58, also UNRESIDENT)?
- **Method:** census exposure-related fields in `DefaultGameUserSettings.ini` + PostProcessVolume dumps; diff against meter/controller assumptions.
- **NEW vs EXTENDS:** EXTENDS proof_census ZERO-PROV rows + A7 (controller/meter split unexamined).
- **Owner lane:** A7 visual.

## V-55 — VO conditional triggers (VOLC_/VOC_/VOB_ families) vs Play_VO_ index: authored context VO may never fire in the port
- **Evidence:** `unparsed86.md` NOT-CONSUMED-PROVEN rows (`OSEConditionalVoiceLineDataAsset` 8, `OSEVoiceOverConversation` 3, `OSEVoiceOverBucket` 2, `OSEVoiceOverLine` 88, `OSEVoiceOverTriggers` 1) all reach port only as `Play_VO_*` via `parse_wwise.py:157`; port `vo_director.gd` proof_census REPAIR (BC-57 FIX, ZERO-PROV); A5-Audio census (~344 VO unmapped).
- **Unasked question:** conditional triggers (`VOLC_PrivateZone_Detected`) are context-gated lines the flat Play_VO index cannot gate — which shipped contexts (private zones, detection states) lose their VO entirely?
- **Method:** read 3–4 conditional DA dumps (trigger conditions); compare against vo_director cue mapping; count orphaned contexts.
- **NEW vs EXTENDS:** EXTENDS proof_census `vo_director.gd` REPAIR + A5-Audio (conditional angle new).
- **Owner lane:** A5 audio.

## V-56 — Foyer dressing invented placements (PORT_APPROX ×5, REPAIR): bind to authored Den foyer records or delete the dressing
- **Evidence:** proof_census `foyer_dressing.gd` REPAIR row (329L, ZERO-PROV, "invented PORT_APPROX placements (floor-plate placement/node size/plaque font PORT_APPROX x5)"); live Den actors census gives authored foyer-adjacent classes (D2E2/D2E18 histograms in dump2_review_runs §1).
- **Unasked question:** five invented placements ship in the first room players see — which authored tatlevel records already place these props?
- **Method:** grep generated Den tatlevels for foyer prop classes; diff transforms vs port constants.
- **NEW vs EXTENDS:** EXTENDS proof_census foyer REPAIR row (no audit owns it yet).
- **Owner lane:** A7 visual/level.

## V-57 — STRIP pair (`audio_capture.gd` 411L zero refs, `writer_spike.gd` experimental StateTree writer): delete-or-prove audit
- **Evidence:** proof_census STRIP rows (both files; `audio_capture` 0 tracked-.gd refs live-grepped there; `writer_spike` header EXPERIMENTAL/NOT default + TERMINAL tick); V-37 context (hand FSM ships by PORT_DECISION).
- **Unasked question:** 619 lines of dead/experimental code persist under "strip" verdicts — do any gate/probe paths still load them (writer_spike via statetree shadow modes?), making deletion a behaviour change?
- **Method:** repo-wide load-site census incl. `build/qa` + test probes; if truly unloaded, deletion ticket; if loaded, re-grade.
- **NEW vs EXTENDS:** EXTENDS proof_census STRIP rows (adjudication unrun).
- **Owner lane:** A8 gates/hygiene.

## V-58 — Junction/magnetic-lock/noise-alarm stub cluster (51–126L each, ZERO-PROV): thin devices whose BP parameters were never read
- **Evidence:** proof_census ZERO-PROV rows: `junction.gd` (51L, header admits Guildhall junction records carry `params: {}` — H-C04), `magnetic_lock.gd` (52L), `noise_alarm.gd` (126L), `power_source.gd` (243L, `_parentPowerSource` chain UNVERIFIED per its own comment :148); CXX inhibitor family: `UTATInhibitorSubsystem` TAT.hpp (class list this session), `ITATInhibitableInterface`:7288, `ATATInteractableToggle` IsInhibitable fields `:5243`.
- **Unasked question:** are these stubs faithful because the BP records really are parameterless, or because nobody dumped the parent classes (inhibitor subsystem gates toggles)?
- **Method:** read `BP_PowerJunction.json` + magnetic-lock BP dumps vs stub configure() fields; trace inhibitor consumers in generated device data.
- **NEW vs EXTENDS:** EXTENDS proof_census ZERO-PROV device cluster (V-06 covers PowerLine half; this is the stub half).
- **Owner lane:** A2 devices.

## V-59 — EncounterBalance/difficulty: turret `_difficultyToTuningMap` (V-21) has a home-side twin — difficulty settings in user-settings oracle rows are all UNRESIDENT
- **Evidence:** D2E22 `oracle_cdo.jsonl`: `UTATUserSettings` UNRESIDENT; verdicts C2-02-56 (SprintToggle True) + C2-02-58 (MotionBlur True) UNRESIDENT; CXX `UTATUserSettingsCollection*` TAT.hpp:14021-14038 (Audio/General/Video collections).
- **Unasked question:** difficulty/default-settings values are ini-static today (`DefaultGameUserSettings.ini` oracle legs) — does any live CDO read exist to confirm ini==CDO, or is the port's settings default table ini-only by accident?
- **Method:** mission-snapshot CDO probe (post V-01 fix) for UTATUserSettings defaults vs ini rows; diff vs `save_system.gd:499` / `settings_ui.gd:276` port refs.
- **NEW vs EXTENDS:** EXTENDS D2E22 oracle UNRESIDENT cluster (settings slice).
- **Owner lane:** RE/oracle → A6 settings.

## V-60 — `Vehicle/train + monorail` placements: `BP_Train_Moveable_C` ×8 live in Guildhall, 0 in OldManor run — moving scenery the port freezes or drops?
- **Evidence:** this session greps: `BP_Train` in `D2E3/actors_s225.json` ×10 mentions (`BP_Train_Moveable_C` ×8 + CDO), D2E6 ×0; CXX `ATATTrain` TAT.hpp:6638 (`_trainSpeed`, `_carLength`, spline, looping); port grep `Train` in `game/src` = 0 (parse_materials comment hit aside); generated Guildhall has `Facade_Monorail_Passthrough` tatlevel.
- **Unasked question:** a moving train on a spline through the playable map is ambient threat/occluder — port static placement (or absence) changes sightline/noise backgrounds.
- **Method:** extract train actor transforms from D2E3; read BP_Train_Moveable dump (speed/loop); check generated placement + port loader handling of its class.
- **NEW vs EXTENDS:** NEW (no audit mentions train/monorail actors).
- **Owner lane:** A7 visual/A2 devices edge.

---

## Coverage note (what was deliberately not re-listed)

- AnimBP/BlendSpace producer gap is already owned (A1-L5-05 REF BC-101, A5-Animation) — V-43/V-49 take only the unowned slices (anim-set mapping, speed mapping).
- The 37 NEEDS-PRODUCER classes are not re-listed wholesale: V-23/V-36–V-48 take the clusters with a fresh angle (live counts, oracle rows, or a coupled port defect); each remains EXTENDS its unparsed86 row.
- R-06/R-07/R-09/R-10 (tool settings fields, input DA emission, font metadata, landscape transcription) are single-join offline checks already precisely scoped in `dump2_review_static.md` §4.3 — folded into V-33/V-51-style joins rather than re-filed.
- Unverified legs not mined: FTUE_P mission entry and in-mission `[F]` prompts remain REPORT §6 walls; V-09/V-10 attack their geometry/aim sub-questions only.
