# PORT_DECISION reverse-engineering, batch 1 (2026-12-08)

Read-only findings against `extracted/json/**` for the decisions the owner asked to
re-check. Verdicts are per decision: **AUTHORED** (the value/rule exists in the dump and
should flow verbatim), **NOT IN DATA** (the dump has no authored source; the port value is
an inference and must stay labelled), or **UNRESOLVED** (needs footage/OSINT).

No game code was changed by this report; each verdict feeds a follow-up change.

## 1. Endgame door window (#444) — AUTHORED, ladder is port-only

Every quest graph serialises an explicit `ETATQuestGraphPropertyType::EndgameDuration`:

| Quest graph | EndgameDuration |
|---|---|
| `QG_Guildhall` (main contract) | **300 s** |
| `QG_Guildhall_LootTheRoom` | 480 s |
| `QG_Guildhall_Set` | 480 s |
| `QG_OldManor` | 480 s |
| `QG_OldManor_LootTheRoom` / `_Set` | 480 s |
| `QG_FTUE_Single` | 480 s |
| `QG_ThievesDen_Intro` | 480 s |

Command: `grep -rh EndgameDuration extracted/json | head` →
`"EndgameDuration": 480.0` / `300.0`.

There is **no per-difficulty endgame ladder** (1200/600/300) anywhere in the extracted
dump. The only difficulty-scaled durations are mission *lengths* in
`DT_Missions_Guildhall.Rows`:

| Mission row | `MatchDurationsByDifficulty` (3 entries) |
|---|---|
| `Mission.Guildhall.VaultHeist` | 7200 / 2700 / 1800 s |
| `Mission.Guildhall.Set` | 7200 / 2700 / 1800 s |
| `Mission.Guildhall.LootTheRoom` | 3300 / 1200 / 1200 s |

Those are whole-mission budgets, a different quantity from the post-alarm endgame window,
and the QG `EndgameDuration` is difficulty-independent (300 s Guildhall / 480 s elsewhere).
The port's 1200/600/300 *endgame* ladder matches neither table (the only coincidental 1200
is LootTheRoom's Novice/Thief mission length). `QG_Guildhall.json` contains no
`Difficulty` reference at all.

**Verdict: needs one re-adjudication before code changes.** The extracted data gives the
post-alarm window a single difficulty-independent value per mission (QG 300/480 s), while
the footage-backed 1200 s figure (KF098 "2ND FLOOR EXIT 19:57") matches **LootTheRoom's
authored mission-length rows** (3300/1200/1200) rather than the QG endgame row. Either the
footage is reading the mission timer, or the shipped game does not use QG `EndgameDuration`
at runtime — the dump cannot distinguish those. Recommended mechanical check: identify
which HUD widget owns the 19:57 countdown in the shipped build (mission clock vs alarm
escape window) and whether it starts at alarm or at mission start. Until then, the port's
1200/600/300 ladder stays labelled `PORT_DECISION` and the QG row stays unreachable by
construction, exactly as #444 records. Do not flip precedence on the strength of the data
alone, and do not close #444 as "ladder correct" without the widget identification.

## 2. Astral Projection perception — NOT IN DATA

`extracted/json` contains `AstralProjection` only as VFX/audio assets:

```
GC_Ability_AstralProjection_Loop / _Ready
Play_Ability_AstralProjection_Cast / _ChargeUp / _End / _Ready / _Spirit_Appear / _UnReady
```

Searching for any gameplay effect or perception rule (`GE_*Astral*`, `GA_*Astral*`,
astral visibility/hearing tags) returns nothing. There is no authored statement that
astral form is invisible or silent to guards/civilians.

**Verdict:** the port's "astral = undetectable" rule is an inference. It cannot be
confirmed from the dump; needs footage/OSINT or a shipped-build reading before it is
treated as parity.

## 3. Guard-carried keys and loot value — NOT IN DATA

`BP_BaseKey_ItemInfo` (CDO `Properties`) carries:

- `AcquireSound` / `DropSound`
- `UniquePickupPlayerStatTag` = `PlayerStats.Keys.Acquired`
- `IsPickpocketable` = true
- `PickpocketVisuals` (relative transform, attach point `pelvis`, mesh)

and `BP_ItemInfo_Base` carries **no** value/price/worth/sell field at all. There is no
authored gold value for a key, so the port's `value = 150` for guard keys
(`guard_ai.gd` `_key_pool_for_map`) is port-invented.

**Verdict:** keys are authored; the loot value is not. Keep it labelled, or remove it and
let keys be keys only.

## 4. Tool-select input (`IA_ToolSelect_EquipVistaraDiamond`) — AUTHORED

The input action exists at
`/Game/Gameplay/Input/Character/IA_ToolSelect_EquipVistaraDiamond` and is referenced from
the character input table, so the port's mapping of that authored action to the
signature-ability slot has a real source asset (the slot choice itself is the #283
decision).

**Verdict:** authored action exists; the binding choice remains a labelled decision.

## 5. Montage fallbacks — ASSETS EXIST

`AN_Disguise_ApplySelf`, `AN_Pickpocket_Deploy`, `AN_Mantle_*`, `AN_SmokeBomb__Throw`
exist as extracted animation assets, so the port's "wrapped sequence plays" claims are
backed by real assets. Whether each montage is *the* shipped one for its interaction
remains unproven (no montage→interaction table found).

**Verdict:** assets authored; the mapping is inferred.

## 6. Vault-door timeline — AUTHORED and already matched

`BP_VaultDoor_Sliding` / `_StartsOpen` carry a `Timeline_Template` with
`TimelineLength = 8.0` and two float tracks:

- `Position`: keys `(0.0, 0.0)`, `(0.9829, 0.0054)`, `(2.0187, 0.0756)`, `(8.0, 1.0)`
- `Rotation`: keys `(0.0, 0.0)`, `(0.9961, 0.0400)`, `(2.0089, 5.9139)`, `(8.0, 90.0)`

The timeline is one-way (open), so there is no authored *closing* animation. The port
already uses `FALLBACK_SLIDE_SECONDS = 8.0` with cubic ease, so the duration is verbatim
authored; only the `Play_Prop_Int_Door_Vault_Close` placement (leaf seating) remains the
labelled port decision, and the comment says exactly that.

**Verdict:** authored 8 s open timeline consumed; no change needed.

## 7. Magic alarm hold timing — NOT IN DATA

`BP_MagicAlarm_LongRange_Narrow` (CDO) carries only `LightRange = 3000.0` (30 m). There is
no hold/duration/delay property on the alarm actor, so the port's "the Kismet lockdown
alarm holds longer" timing has no authored source.

**Verdict:** inference; keep labelled, or resolve from footage.

## 8. Niagara `SpriteSize` unit — UNPROVEN (single value)

All four authored occurrences are `40.0`
(`BP_ContractFairy`, `BP_CompleteContractFairy_Interactable`,
`BP_ThievesDen_AvailableUpgradeNotifier`, `BP_TutorialFairy`). There is no second distinct
value to cross-check the unit, so the "40 reads as 40 cm" rule rests on the sibling `Scale`
parameter also being centimetres.

**Verdict:** consistent inference, not proven; a second distinct value would settle it.

## 9. WireCrank duration — AUTHORED

`CT_WireCrank.Rows.CrankDuration` is a float curve: `(0.0, 6.0)` → `(2.0, 4.0)` seconds
with linear interpolation. The port already consumes this table for the crank timeline
(#280), so the value flows verbatim.

**Verdict:** authored; no change needed.

## 10. Warm ambient / skylight — NOT IN DATA (in-level)

The Guildhall sublevels contain no `SkyLight` / `SkyLightComponent` actor at all: the only
occurrences in `extracted/json/Maps/**` are in `MainMenu/BeautifulCorner_Startscreen_Lighting.json`
(2 actors / 18 components, menu only). The warm amber floor and warm skylight substitution
therefore have no authored in-level source.

**Verdict:** labelled inference stands; do not describe it as authored.

## 11. Swinging-door angle band — NOT FOUND

Door actors serialise `DoorOpenDirection` but no open-angle band/cap field in the door
packages. The port's "band floor is used, not its cap" has no found authored band yet.

**Verdict:** unresolved; needs the door Blueprint's authored variable default or footage.

## 12. Escape markers — AUTHORED positions only

`extracted/json/Maps/**` contains 2,825 `BP_EscapePoint_C` placements, i.e. positions, with
no route-key field. The port's "markers carry positions, not route keys" is correct.

**Verdict:** authored positions; route ordering remains a port decision.

## 13. Unconscious head art — NO 2D ART

The dump contains face *animation* assets (`AN_Face_Exp_Unconscious_BaseMale`, ABP face
layers) but no authored 2D head icon for the KF28 status marker.

**Verdict:** procedural HUD chrome is correctly labelled; the 3D face animation assets are
available if a portrait is ever needed.

## 14. ConversationEvent — REAL GATE, NO AUTHORED TRIGGER

`StateTreeEvent.ConversationEvent` is consumed by **ST_Guard** (the "React To Stims,
Intruder, Broken Object and Conversation Event" state) and by `ST_Subtree_Flee`
("Wait for Response"), and the port has a real NPC dialogue system
(`npc_clue_dialogue.gd` `open()` / `closed`). However, neither the dump nor the dialogue
code carries an authored range/trigger mapping (no stim row, no radius). Wiring it would be
another labelled inference, not authored parity.

**Verdict:** gate and system both real; trigger range missing. Candidate for a
`PORT_INFERENCE` emitter if the owner wants it.

## Full remaining tag list (17 authored)

`StimChange`, `TargetChange`, `GameplayTagChange`, `ReactionRoleChange`, `ReactionEventEnd`,
`DistractionEvent` are emitted. The 11 unemitted are: `AbandonLockdown`,
`Civilian.Flee`, `ClueChange`, `ConversationEvent`, `ConversationEvent.Response`,
`LockdownEvent`, `LockdownGuardLeaving`, `LockdownHoldPosition`, `LockdownNewAlarmGuard`,
`ShareTarget`, `SharePartnerLost`. `ClueChange` and `Civilian.Flee` are consumed only by
`ST_Civilian`, which has no runner in the port; the five `Lockdown*` tags describe guard
recruitment, while the port's only lockdown is the foyer ward barrier; `Share*` is co-op
(Refs-only #412).

## 15. Security-turret lens colour — PARTLY AUTHORED

`BP_SecurityTurret.json` serialises exactly one lens colour, `D1E4FF`
(R=209, G=228, B=255, A=255) with `bCastVolumetricShadow = true`. There is no second
authored colour for the alert/crimson state, so the port's crimson shift is an inference
around a real authored lamp colour; the "on" colour itself should match `D1E4FF`.

**Verdict:** authored base colour; alert tint remains a labelled stand-in.

## 16. VO cue mapping — AUTHORED LINES, PORT MAPPING (already documented)

`vo_director.gd` states the split itself: 645 authored `Play_VO_*` lines with
`(speaker, verb, state, severity, variant)` are authored, while the mapping from a port cue
(`NEUTRAL>SUSPICIOUS`, `SUSPICIOUS>ALERTED`, …) to one or more authored triples is the
`PORT_DECISION`. A row whose triple the requested speaker never recorded is skipped, and
the measured gaps (e.g. Hauntstable1 has no `ExertionCombat/KnockedOut`) are pinned by
suite 122 rather than borrowed from another speaker.

**Verdict:** authored lines and a labelled mapping; no change needed.

## 17. Map-clues AUTO floor-follow — AUTHORED LOCATION LABELS EXIST

`ST_MapTool` carries only `AutoMap`, `Guildhall.MapName` and `Guildhall.MapFlavorText` (no
floor rows). The authored floor/location labels live in other tables, e.g.
`ST_Missions_SetLocations` (`OM.Basement` = "Basement", `OM.Secondfloor.Stairwell` =
"Second Floor Stairwell", `OM.CourtyardHall` = "Second Floor Courtyard Hallway") and
`ST_EscapeNames` (`GH.Basement` = "Basement Exit").

**Verdict:** authored labels exist; which rows drive the AUTO floor-follow is the port
decision, and the overlay should cite these tables rather than `ST_MapTool`.

## 18. Spawn standable-search bounds — PORT_DECISION (no authored value)

`mission_controller.gd:4175` (`SPAWN_STANDABLE_SEARCH_RADIUS_M = 3.0`,
`SPAWN_STANDABLE_SEARCH_STEP_M = 0.25`) exists because the authored start floats
~1.67 m above the room floor inside the Civic wall shell and the legacy first-hit-down snap
parked the capsule on the wall top. No authored search radius/step exists in the dump.

**Verdict:** correctly labelled port bound; nothing authored to copy.

## 19. Niagara light `color_add` — AUTHORED HDR, port uses a fixed energy

The light renderers serialise `color_add` values, e.g. `NS_AVAlarm` / `NS_KnockoutGas` /
`NS_Stamina_Bomb` = (40000, 40000, 40000), `NS_StunTruncheon_Impact` = (0, 10, 10),
`NS_Truncheon_Hit` = (0, 0, 5). The port honours the authored hue but uses one fixed
`NIAGARA_LIGHT_ENERGY = 1.6` / `NIAGARA_LIGHT_RANGE_M = 6.0` for every system, so the
authored *relative* intensity (40000 vs 5–10) is not carried.

**Verdict:** hue authored; relative energy is a documented stand-in and could be improved
by deriving energy from the `color_add` luminance with an explicit normalisation.

## 20. Input actions — 65 authored IAs, no Pause/Pick/Split/Merge

The extracted input set contains 65 `IA_*` actions (movement, abilities, interact, radial,
tool select, weapons). It contains `IA_Ability_OpenThiefsignRadial` and
`IA_ToolSelect_EquipVistaraDiamond`, but **no** `Pause`, `Pick`, `Split` or `Merge` action.
The port's `PORT_DECISIONS` rows for merge/pick/split and the legacy `Pause` row therefore
have no authored IA; the shipped thiefsign radial is authored but unimplemented in the port.

**Verdict:** labelled decisions stand; the radial is a real authored feature still missing.

## 21. Beam shader HDR card profile — AUTHORED

The beam materials serialise the HDR profile the port's card shader approximates:

- `MI_LightBeam_SM`: `tint`/`BaseColor` = `[5.0, 4.381, 3.516, 0.5]`,
  `EmissiveMultiplier = 3.0`, `FadeDistance = 25.0`, `EdgeFadePower = 0.5`
- `MI_LightBeam`: `Emissive Color = [1.0, 0.6892, 0.2661]`,
  `Core Fresnel Emissive = 31.74`, `Brightness = 2.0`, `FadeDistance = 25.0`
- `M_LightBeam`: `Emissive Color = [0.375, 0.2585, 0.0998]`,
  `Core Fresnel Emissive = 10.0`

**Verdict:** the HDR card values and `FadeDistance` are authored and should flow verbatim;
the 8 % axial end-fade term is the only port-only piece.

## 22. `contracts.json` overlay on a fresh checkout — GENERATED, NOT TRACKED

`tools/parse_contracts.py` writes `game/data/generated/gameplay/contracts.json`, and
`game/data/generated/` is gitignored. A fresh checkout therefore has no overlay until
`make normalize`; the loader then falls back to the authored DT/CDT mission tables. The
overlay is an optional generated merge, not a required tracked input.

**Verdict:** as designed; nothing to fix, and the fallback path is the authored one.

## 23. FTUE intro audio — AUTHORED LINE, PORT TIMING

`Play_VO_Player_MainQuestIntro_Generic` exists in the authored audio events, so the line
the port defers is real. The deferral itself (`DEFERRED_VO_MAX_WAIT_MS = 6000`,
`audio_manager.gd`) exists because `play_vo()` refuses during the loading silence; it is a
port timing rule, not authored data.

**Verdict:** authored cue; the 6 s deferral bound is port-only.

## 24. Curve edge clamp — PORT INFERENCE (UE behaviour), suite-pinned

`_eval_keys` clamps outside the authored key range to the first/last value, and honours
row-level InterpMode plus weighted tangents. The cooked keys carry Time/Value (and tangent
data); they do not state an out-of-range rule. Clamp-to-endpoint is standard UE curve
behaviour and is pinned by suites 65 and `test_wave3_curves_interp`.

**Verdict:** inference, correctly labelled; no authored field to copy.

## 25. Hearing surface loudness — AUTHORED MULTIPLIERS

`gameplay/guard_ai.json surface_loudness` carries the authored rows verbatim:
`Carpet 0.0`, `Foliage 0.0`, `Ivy 0.0`, `Grass 0.0`, `Dirt 0.0`, `Glass 1.5`,
`MetalThick 1.5`, `Puddle 1.5`, `WoodFloor 1.5`, `Stone 1.5`, `Lattice 1.0`,
`Tile 1.0`, … (22 rows). `HearingData.SURFACE_TOKEN_ALIASES` only maps the port's
audio tokens onto those rows; the multipliers themselves flow verbatim.

**Verdict:** multipliers authored; the alias map is the labelled port piece.

## 26. Display-title fallback — AUTHORED TYPO, PORT REBUILD

The Contract 3 string table really ships the key as `Contract3.TItle` (transposed "It"),
so the exact `Contract3.Title` lookup misses. The fallback rebuilds from the authored
`quest_item`/`location` fields, never invents lore.

**Verdict:** authored typo confirmed; the rebuild is a documented fallback.

## 27. Lantern station transform — COMPONENTS AUTHORED, TRANSFORM ABSENT

`BP_ToggleableLanternA_C` in `Guildhall_PeripheryA` serialises its components
(`GasLamp_A`, `Arrow`, `LampPlaceHolderGeo`, `TATShadowSpotLight`, `LightFadeTimeline`)
and an authored `LightRotationOffset` (`Pitch -70.0`, `Yaw 64.795784`), but the per-actor
dump carries no actor `Transform`. The mission's lantern-station anchor is therefore a
documented port decision; the lamp's rotation offset is authored and can be applied.

**Verdict:** rotation authored; placement decision stands.

## 28. Escape/failure VO — AUTHORED EVENT

`Play_VO_Player_EscapePhaseStarted` is an authored event, so the escape-phase voice line
exists. Which guard voices an explicit failure ("nearest hunting guard" in the port) is a
port mapping; no authored failure-speaker rule was found.

**Verdict:** authored event; speaker mapping is port.

## 29. Input glyphs — AUTHORED SHEET EXISTS

`T_ButtonSheet` exists in the extracted art, alongside gameplay glyphs
(`T_Glyph_SafeRoom`, `T_Glyph_LootBag`, `T_Glyph_NoiseStim`, …). The port's badge fallback
is therefore a slicing/atlas decision, not missing art.

**Verdict:** authored button sheet available; wiring it is an open improvement.

## 30. Safe-room composition — NO SINGLE AUTHORED ACTOR

The extracts carry wall/bank safes (`BP_LargeFancySafe`, `BP_ConcealedWallSafe_*`) but no
`BP_SafeRoom` actor; the safe room is a gameplay area defined by spawn/clear logic. The
dressing composition is a port assembly whose individual numbers are authored-cited.

**Verdict:** composition decision stands; no authored room actor to copy.

## 31. Interaction prompts — AUTHORED ROWS

`ST_Interactables` ships 82 rows including `PromptOpen`, `PromptClose`,
`PromptDouseLight`, `PromptSelectCharacter`, `PromptMissionSelect`. The authored prompt
text exists; the port's interaction convention is the mapping layer.

**Verdict:** prompts authored; convention is port.

## 32. Held prop dropped on KO — NO AUTHORED RULE

The port drops a held prop when the KO presentation starts. The extracts contain no
authored rule for held-prop behaviour during knockout (no ability/GE row, no montage
notify that names the prop).

**Verdict:** port decision; keep labelled.

## 33. KO-point placement search (0.3 m steps to 1.5 m) — NO AUTHORED RULE

The search exists to avoid placing a knocked-out body against a wall. No authored
placement rule or radius was found in the dumps.

**Verdict:** port bound; correctly labelled.

## 34. Failure-path hold duration — NO AUTHORED MISSION-FAILURE HOLD

The only authored `HoldDuration` rows are ability-specific: respawn rituals 2.0 s / 5.0 s,
`BP_Bolas_Tool` 3.0 s, `GA_Daze_ApplyDazeToTarget` 0.2 s. None is a mission-failure hold,
so the port's failure hold has no authored source.

**Verdict:** port decision; keep labelled.

## RE list status

All 34 decisions in this report now carry an extracted-data verdict. Summary by outcome:
**AUTHORED and consumed** (WireCrank 6→4 s, vault-door 8 s, surface loudness 22 rows,
beam HDR profile, escape points, prompts, VO lines, input actions, vault/turret colours);
**AUTHORED but not carried** (Niagara `color_add` relative intensity, `T_ButtonSheet`,
lantern `LightRotationOffset`, turret alert colour, endgame QG 300/480 s — the last needs
the KF098 timer re-adjudication); **NO AUTHORED SOURCE** (astral perception, guard key
value, alarm hold, door angle band, warm skylight, spawn/KO/failure bounds, held-prop KO,
safe-room composition, ConversationEvent trigger range, Niagara SpriteSize unit).


- Guard head visuals (needs reference frames).
- Niagara `SpriteSize` unit rule (needs a second authored system).
- Alarm-eye / turret timing and colours.
- Vault-door closing, swinging-door fallback, safe-room composition.
- Warm amber floor / skylight.
- `contracts.json` overlay on a fresh checkout.
- Conversation/Clue/Share/Lockdown StateTree tags (the 11 unemitted).
