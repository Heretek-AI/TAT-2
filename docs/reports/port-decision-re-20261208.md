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

## Still to check (next batches)

- Guard head visuals (needs reference frames).
- Niagara `SpriteSize` unit rule (needs a second authored system).
- Alarm-eye / turret timing and colours.
- Vault-door closing, swinging-door fallback, safe-room composition.
- Warm amber floor / skylight.
- `contracts.json` overlay on a fresh checkout.
- Conversation/Clue/Share/Lockdown StateTree tags (the 11 unemitted).
