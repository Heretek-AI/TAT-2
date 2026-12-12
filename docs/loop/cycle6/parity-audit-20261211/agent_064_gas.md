# Parity audit 064 — GAS abilities/effects/tags/attribute ownership

Scope: shipped UE GAS (`extracted/json` GA_/GE_/sets, `TAT.hpp`/`OSECore.hpp` CXX dumps,
r2wave shards, shipping-exe footage) vs port `game/src/core/gas/*.gd` +
`tools/parse_gas.py` → `game/data/generated/gameplay/gas.json` and its consumers.
Targeted r2 not run: no GAS native body was needed to settle the questions below, and
r2wave has no ASC/MMC body anchors (see §5). Frames: `/tmp/opencode/parity-audit/agent_064/`.

## 1. Shipped census (producer-verified against files on disk)

| kind | files | gas.json rows |
|---|---|---|
| `GA_*.json` abilities | 181 | 181 (0 without CDO) |
| `GE_*.json` effects | 180 | 180 (0 without CDO) |
| `*AbilitySet*.json` | 40 files | 39 sets / 114 entries (`ability_sets_scanned=39`; 1 file yields no `OSEGameplayAbilitySet` export — reason STILL_UNVERIFIED) |
| `*EffectSet*.json` | 11 | 11 sets / 28 entries |
| `CT_*.json` curve tables | 18 | 18 (incl. `CT_PlayerStats`, `CT_StaminaSystem`) |
| `MMC_*.json` | 1 | 1 (`MMC_StaggerDuration_C`, STILL_UNVERIFIED) |
| `GC_*.json` gameplay cues | **177** | **not in gas.json at all** |

- Tags harvested: **425** distinct (roots: Ability 123, GameplayCue 76, Status 71, AI 34,
  Combat 24, …). Harvest is from GA/GE dumps only (`parse_gas.py:249-261`) — tags used
  solely in Blueprints/ASC grants elsewhere are a census floor, STILL_UNVERIFIED count.
- Duration policies as emitted: HasDuration 50, Infinite 75, **null 55** (see F1 — most
  nulls are a producer bug, not authored).
- Only **9 GA have a cooldown GE, 4 have a cost GE** (GA_Dash → GE_Dash_Cooldown_C 10.0 s /
  `Cooldown.Dash`, no cost). 45 GEs carry modifiers (**65 attribute rows**); 94 grant tags;
  15 GEs grant abilities (19 rows, 0 null classes). 23 modifier rows are curve-magnitude rows.
- Modifier attribute owners: `AttributeBaseSet` 42, `TATStaminaAttributeSet` 17,
  `TATAttributeSet` 4, `TATPropHealthAttributeSet` 2. Ops: Override 23, Additive 22,
  Multiply 16, MultiplyCompound 2, Division 2.

## 2. Findings

### F1 (P0, producer bug) — GE Template inheritance never resolves; 34 effects lose duration

- Root cause verified live: dump CDO `Class` refs are **strings**
  (`"BlueprintGeneratedClass'/Game/...GE_CauseStagger_Base_C'"`), but
  `parse_gas.py:_class_name` requires a dict (`isinstance(ref, dict)` → None). So
  `global_cdos` is always empty, `_resolve_ge_properties` never deep-merges a parent,
  while the Template-ref form (`GE_..._C'Default__...'` dict) parses fine — the census
  therefore *looks* complete: `template_class` is recorded (41 effects, 22 distinct
  templates) but inherited `DurationPolicy`/`DurationMagnitude` are dropped.
- Impact measured on current gas.json: **34 of 41 templated children emit
  `duration_policy=null`** although their template (itself in the census) declares one —
  e.g. `GE_CauseStagger_Default/AOE/FallDamage/FromChain_C` → parent
  `GE_CauseStagger_Base_C` HasDuration+MMC (raw dump confirms
  `extracted/json/Gameplay/Combat/Stagger/GE_CauseStagger_Base.json`); `GE_CarryingLargeCarryLoot_C`
  → `GE_SuspiciousAction_C` Infinite; `GE_Dash_Cooldown_Long/Short_C` → `GE_Dash_Cooldown_C`
  10.0 s. 11 templated children also lose parent granted tags; 1 loses parent modifiers.
  (Granted-tag loss is second-order: `_granted_tags` reads only the child's own exports,
  never template components — fixing `_class_name` alone does not fix that path.)
- The bug is locked in as expected behaviour: `tools/test_parse_gas.py:57` asserts
  `unresolved_template_effects == 41`. Any fix must change that test with a
  producer→consumer regression (child row gains parent policy), not just the count.
- Port consequence today: nil-policy instances never expire (`gameplay_effect.gd:59`
  fail-closed) — correct failure mode, wrong behaviour for e.g. every stagger variant.

### F2 (P1) — Port AttributeSet is dead code; all four shipped sets bypassed

- Shipped ownership (CXX dumps): `UAttributeBaseSet` (`OSECore.hpp:2586`, 14 attrs:
  Health/Max/Regen, Energy/Max/Regen, HealthDamage, AttackDamage(+Mult),
  DamageReductionMult, MovementMaxSpeed/Friction/Braking mults, GravityScale);
  `UTATAttributeSet` (`TAT.hpp:8495`, Sneak/Flank/CounterAttack mults, Light/HeavyAttackSpeed,
  NumRespawnsRemaining); `UTATStaminaAttributeSet` (`TAT.hpp:12778`, Stamina/Regen/Max);
  `UTATPropHealthAttributeSet` (`TAT.hpp:11955`, PropHealth/Max/Damage/DamageReductionMult).
  All expose `OnRep_*` (replicated attributes).
- Instantiation: `AOSECharacterBase` (`OSECore.hpp:1575`) carries ASC + BaseAttributeSet +
  InitialAbilitySets/EffectSets (`:1615-1618`); `AOSEPlayerState` (`:1842-1843`) ASC +
  BaseAttributeSet; player state adds `_tatAttributes`/`_tatStaminaAttributes`
  (`TAT.hpp:5607-5608`); props use `UTATPropAbilitySystemComponent : UOSEAbilitySystemComponent`
  (`TAT.hpp:11951`, empty subclass) + PropHealth set (`:8626-8627`).
- Port: one `AttributeSet` with **empty bases** — `ability_system.gd:48 attributes.setup({})`;
  the `attribute_bases` producer branch was cut as dead (`:63-65`, true: parse_gas never
  emits it). `attribute_value()` has **zero callers** outside `core/gas/`; curve rows are
  skipped+counted STILL_UNVERIFIED (`attribute_set.gd:76-81`, 23 rows incl.
  `GE_PlayerStartingStats` BaseHealth curve). Real player values are hand vars
  (`thief_character.gd:357-361` health 300 / stamina 260 — coincidentally equal to
  `CT_PlayerStats` BaseHealth/BaseStamina keys, `test_parse_gas.py:103-104`), guard health
  is a hand var (`guard_ai.gd:324`). No Max-clamping, no OnRep/replication semantics,
  no Energy attribute use found in any GE modifier (shipped Energy use beyond modifiers:
  STILL_UNVERIFIED).

### F3 (P1) — Exactly one GAS consumer in the port: thief dash

- `game/src` grep: `AbilitySystem`/`gas.json`/`try_activate` appear only in `core/gas/*`
  and `player/thief_character.gd` (preload :28, `_gas_asc()` :5896-5904 loading gas.json,
  `_use_dash()` :5963, tick/mirror :3024-3033). That slice is honestly built: GA_Dash
  blocked tags + `GE_Dash_Cooldown_C` 10.0 s are the sole dash-cooldown authority when
  data loads, float fallback only when absent (`thief_character.gd:5928-5932`).
- Everything else bypasses GAS with hand state: guard alertness/drowsy/stagger, thief
  stagger/dodge/stamina timers, tool cooldowns (blackjack/bolas/daze/dash-tool…), prop
  health. `load_gas_data` (`ability_system.gd:59-65`) drops `ability_sets`, `effect_sets`,
  `mmc`, `curve_tables` entirely — 39+11 sets (114+28 entries) are data-only.
  `GameplayEffect.resolve_mmc_duration` has zero callers; GA `triggers` are harvested
  but unused port-side. This matches PLUGIN_AUDIT.md "GameplayAbilities — PARTIAL,
  depth-1 subset (GA_Dash slice)" (verified accurate; audit misses F1/F2 detail).

### F4 (P2) — Port ASC semantics gaps inside the one live slice

- `try_activate` gate order (blocked → cooldown-tag → cost → cooldown GE) is self-labelled
  STILL_UNVERIFIED (`ability_system.gd:210-217`); no shipped ASC body anchor exists.
- `ActivationOwnedTags` are added on activate (`:237-238`) and **never removed** — tick
  only strips GE-granted tags on expiry (`:245-256`). Shipped ASC removes owned tags at
  ability end; port has no ability-end lifecycle (dash balance: permanent
  `Ability.Dash.Active` in owned set — currently benign because nothing queries it).
- Blocked-tag gate is decorative for dash: `Status.Carrying` is hand-checked
  (`thief_character.gd:5942`) and `Condition.Negative`/`Status.AbilitiesDisabled` are
  never fed into `owned` by any port system; only `Cooldown.Dash` (GE-granted) actually
  gates. `_grant_ability` records class names only (`:160-167`, invented tag-copying was
  correctly cut). No stacking, no GE removal policies, no cancel-abilities semantics
  (`cancel_abilities_with_tag` harvested, unused).

### F5 (P2) — Tags: hierarchy faithful, registry is a floor, guards unwired

- Dotted-prefix hierarchy (`gameplay_tags.gd:42-53`, producer parent chains with integrity
  test `test_parse_gas.py:173-182`) matches census shape. Unknown queries are counted but
  still prefix-matched. 425 harvested tags ≠ shipped registry (authored tag definitions
  live outside GA/GE dumps; full registry count STILL_UNVERIFIED).
- Guard StateTree has `StateTreeEvent.GameplayTagChange` (`events.gd:55`,
  `guard_ai.gd:1685` comment) but no port ASC owns tags per guard; drowsy reads
  `Condition.Negative` as data (`drowsy_evaluator.gd:21,66`), not via a live tag set.

### F6 (P2) — GameplayCues not extracted: 177 GC_* dumps, 0 cue paths in gas.json

- 76 `GameplayCue.*` tags appear in the census only as tag strings; **0 GEs grant a cue tag**
  because `_granted_tags` (`parse_gas.py:183-198`) reads TargetTags/InheritableOwned
  containers only, never the GE's GameplayCue components. Cue presentation (dash/smoke/
  stagger VFX+SFX bursts) therefore has no GAS route in the port; it is handled (or not)
  by the VFX/audio systems. Which cues each GE fires: STILL_UNVERIFIED (needs GEComponents
  decode).

## 3. Footage checkpoints (sampled frames, single session, Johnny Cipher)

- 00:02:00 — Den wardrobe "CUSTOMIZE LOADOUT": AbilitySet/loadout selection surface
  (cf. `AbilitySet_Player_Base`/`_DashTool`); no GE effect visible.
- 00:05:00 — street traversal; bottom-left tool pips with charge crosses = tool ability
  charges/cooldowns; centre-bottom orb = fairy/status indicator.
- 00:10:00 — vault door, crank-launcher in hand, `[HOLD] CRANK / LAUNCH` prompts +
  red detection ticks on the door: tool-ability activation + alertness-state UI
  (`GE_DetectionState_*` family) driven by tags in shipped build.
- 00:20:00 — health bar near-empty, red frame-filling close-up, `[HOLD] TAKEDOWN`
  prompt: takedown availability tag-gated shipped-side (`EffectSet_GrantCanBeTakenDown`,
  `GE_GrantCanBeTakenDownFromBehind/Overhead` in player effect set).
- 00:30:00 — map open (93:48 match timer), health bar full, Guildhall Key held:
  persistent match/inventory state; no transient GE visible.
- Dash-cooldown behaviour specifically: **not captured** in sampled frames —
  STILL_UNVERIFIED from footage (needs dense sampling around dash inputs).

## 4. r2wave cross-check

- `agent_064` (cycle5 slice 0x14477247a–0x1448900cc) is the OSECore registration region;
  its only GAS-relevant anchor: `AOSEAbilityTargetActor_LineTrace` UClass stub
  `0x144787f70`, corroborated by `TAT.hpp:4438/4445` (`ATATAbilityTargetActor_*Vis` bases).
- `agent_060`: `AbilityTask_WaitGameplayEffectStackChange` stub `0x144310210`;
  `ActiveGameplayEffect` struct-registration giant `0x14437b770` (identity beyond string
  unproven). No shard anchors `UAbilitySystemComponent` bodies, `ApplyGameplayEffect*`,
  or `TATMMC_SwitchOnTargetTagPresence` — native GAS/MMC semantics remain
  STILL_UNVERIFIED; targeted r2 inside this audit was not needed and not run.

## 5. Unknowns (STILL_UNVERIFIED)

1. `MMC_StaggerDuration_C.value_without_tag` — sole `fail_closed` entry; closer is the
   native `TATMMC_SwitchOnTargetTagPresence` body (no VA anchor yet). With-tag branch
   resolves (0.7 × 1.5 coeff) but `resolve_mmc_duration` has no caller.
2. Corrected duration-policy census after F1 fix (up to 34 children reclassified;
   `GE_ConsumeStamina_Instant_Base_C` chain stays null/instant by evidence).
3. Why 40 `*AbilitySet*.json` files → 39 sets.
4. Shipped ASC activation order, ability-end tag removal, cancel/stacking/prediction
   semantics; replicated vs local attribute/tag authority (cross-ref agent 063).
5. Full shipped gameplay-tag registry size vs 425 harvested.
6. Per-GE GameplayCue component contents (177 GC dumps undecoded into gas.json).
7. Curve-magnitude evaluation for the 23 curve modifier rows (values exist in
   `curve_tables`; port skips them).
8. Footage-level dash/tool cooldown timing (not sampled).
