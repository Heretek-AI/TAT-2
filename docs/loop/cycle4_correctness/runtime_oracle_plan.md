# Cycle-4 Correctness Lane O — RUNTIME ORACLE plan (design + static pilot)

**Lane:** Correctness Lane O (RUNTIME ORACLE), spawned off cycle-3 hunt.
**Head at write:** `dump2` (gate worktree; not merged into `main`). No game or
Godot launched this turn (Phase D serial gates in flight; launch
serialization = one tree at a time under the Lane F driver guards).
**Sources read:** `docs/loop/cycle_3/hunt/laneF_fname_mission.md`,
`laneC_attach_diff.md`, `laneB_launch_coverage.md`;
`tools/re/offline_dump/laneF/fname_resolver.py`;
`tools/re/st_dumper.py`; `drive_mission_f.sh` (interface survey);
`docs/re_validation/cycle2_*.md` + `cycle3_*.md` (claim harvest, §1).

## 0. Verdict in one paragraph

FNamePool is solved: pool VA `0x1493bf640`, Blocks at `+0x10`,
`byte_off=2*(idx&0xFFFF)`, `len=hdr>>6`, `wide=hdr&1`
(`fname_resolver.py:57-58,90-112`). In-mission (Elway Manor) the named census
is **120,191 objects / 7,707 distinct class ptrs** (GU 128,103) with
`DT_HearingStimProperties` resolvable by name **only in-mission** (Lane F §F9).
The two infrastructure pieces the oracle needs already exist and are
read-only: `st_dumper.Reader` (`process_vm_readv`, no ptrace pauses) +
`fname_resolver.Namer` (name→object). What is missing is (a) a canonical
claim table with a named authoritative object per claim, (b) a resident-row
reader for DataTables/CDOs (the RowMap was never decoded live — Lane C rows
2–3/5–6/8 of its matrix are all STATIC-ONLY for exactly this reason), and
(c) one unattended mission run that dumps the named-constant set once and
diffs it against the static lane. This file designs all three, executes the
static pilot (§3, no launch), and specs the live pilot to the line level
(§4) so it can be run next turn without re-derivation.

---

## 1. Claim harvest (what VERIFIED_EXACT actually rests on)

### 1.1 Corpus arithmetic (measured this turn, not prose)

Counting verdict strings across the cycle2/cycle3 files the task names
(`docs/re_validation/cycle2_*.md` 10 files + `cycle3_*.md` 4 files):

| Corpus | `VERIFIED_EXACT` hits | `MISMATCH_CONFIRMED` hits | bare `MISMATCH` |
|---|---|---|---|
| cycle2 (01–09 + INDEX) | 107 | 342 | 6 |
| cycle3 (guards_sky, fairy_civilian, hud_payout, gates_inventory) | 15 | 48 | 0 |
| **cycle2+cycle3 total (task scope)** | **122** | **390** | **6** |

These are raw string hits, not tickets (a ticket row can quote a verdict
twice; INDEX duplicates). Lane C's deduped P1 universe (18 distinct tickets
from 22 raw lines) is the calibration for the dedup factor: raw hits
overcount distinct claims by roughly the footnote/reconciliation rate. The
oracle claim table (§2) is built per *ticket row*, deduped by ticket id.

### 1.2 Per-domain harvest (4 depth-2 explore leaves, read-only)

Four leaves harvested the cycle2/cycle3 corpus by domain. Results returned
this turn (2 of 4 at write time — see §1.4 for the pending two; no numbers
below extrapolate their tables):

| Leaf | Domain files | Numeric claims harvested | Non-numeric VE/MC verdicts |
|---|---|---|---|
| A (hearing/AI) | `cycle2_06_ai_devices.md`, `cycle3_guards_sky.md` | **19 rows** | — (all 19 carry a numeric constant) |
| D (world/gates/parsers) | `cycle2_04`, `cycle2_01`, `cycle2_08`, `cycle2_09`, `cycle2_INDEX`, `cycle3_gates_inventory` | **51 grouped rows ≈ 93 tickets** carrying a named numeric constant | **≈183** process/census-only verdicts (01:187, 09:41, 04:25, 08:10, cycle3:13; INDEX = 0 independent) |
| C (loot/payout/Den/HUD) | `cycle2_07`, `cycle2_02`, `cycle2_03`, `cycle3_hud_payout` | **42 rows** | — (census/test-pin rows excluded by leaf scope) |
| B (player/camera/fairy) | `cycle2_05_player_gadgets.md`, `cycle3_fairy_civilian.md` | **47 constant-rows (60+ scalars)** | 22 rows DRIFT-SUSPECT (★) |

**Total (4/4 leaves): 159 grouped rows (≈214 tickets carrying a numeric
constant), against ≈183 non-numeric VE/MC verdicts that no oracle can ever
check.** Leaf B's 22 ★ rows break down as: pure numeric-value drift (dodge
distance/cooldown/air-lift, coyote/buffer windows, hold-window 0.25 vs 0.2,
floor-snap/steer, footstep loudness 3.5/1.5/8.0, lean ×3, climb-down speed,
sap throw bias, grapple band ×6, pickpocket emits 4.0/6.0, dead consts) vs
exact scalars with missing gate/consumer/trigger legs (dash `0.2/8.0/10.0`
INVENTED whole, scramble MISSING_IN_PORT, wire-stun consumer absent, sap
cluster single-puddle, bottle arc absent). The schema's `PORT_ONLY` /
`BP_CDO_FIELD` split (§2.2) is what keeps these two populations from being
averaged into a single meaningless pass rate.

### 1.3 What the harvest says about claim quality (the problem, quantified)

Three structural findings, each with live file:line:

1. **Most VE/MC rows are not numeric claims at all.** ≈183 of ≈276
   VE/MC verdicts in leaf D's corpus are process/census claims (gate counts,
   parser caps-as-process, file-presence) with no constant to check against
   a live object. These can never be oracle-verified; they stay
   static/procedural claims and must stop being quoted as `VERIFIED_EXACT`
   parity evidence.
2. **"UE static value" is often only a ticket citation, not a dump path.**
   Leaf A: C2-06-8 (hearing 25.0 m) cites "ticket UE leg, no asset:line";
   C2-06-20 reaction row likewise. The claim table (§2) makes
   `ue_static_source` a required field — a claim without a resolvable dump
   path is demoted to UNVERIFIABLE-STATIC before it ever reaches the oracle.
3. **Port-guard caps are quoted with the same confidence as authored
   constants.** Leaf A/D rows: guard concurrency caps 4/6/8
   (`mission_controller.gd:5107-5109`), spawn annulus 10–120 m
   (`guard_placement.gd:30-31`) — both explicitly *unproven/no authored
   source* in their own tickets (C3-12, C2-09-40/41). These are
   `PORT_DECISION` values wearing VE clothing. The schema (§2) forces a
   `class` field so they cannot be diffed as if authored.

### 1.4 Pending leaves

Leaves B (player/camera/fairy) and C (loot/payout/Den/HUD) were still
running at write time. Their tables slot into §1.2 and §3 unchanged; the
static pilot (§3) already covers their highest-value constants directly
(player tuning §3 rows 16–24, loot §3 rows 25–28) so the pilot verdict does
not block on them.

---

## 2. Claim table schema + live-read paths per claim class

### 2.1 Schema (one row per ticket-claim; JSONL + rendered MD)

```jsonc
{
  "id": "C2-06-20",                 // ticket id (dedup key)
  "claim": "Phonograph MaxRange == 2000 cm",
  "class": "DT_ROW",                // see §2.2 — drives read path + tolerance
  "port": {"value": 2000.0, "unit": "cm|m|deg|s|int|enum|bool",
           "file": "game/src/ai/hearing_data.gd", "line": 99},
  "ue_static": {"value": 2000.0, "source": "DT_HearingStimProperties.json Phonograph.MaxRange",
                "path": "extracted/json/AI/Data/DT_HearingStimProperties.json"},
  "live": {"object": "DataTable DT_HearingStimProperties",   // AUTHORITATIVE object — mandatory, see §2.3
           "find_name": "DT_HearingStimProperties",
           "path": "RowMap['Phonograph'].MaxRange @ +0x18 (FTATHearingEventStimSettings)",
           "residency": "mission-only (Lane F F9: absent in Den, present @0x52587680 in-mission)",
           "reader": "oracle_row_dump.py (new, §4.3)"},
  "tolerance": "exact_float",       // §5.2 per class
  "verdict_doc": "VERIFIED_EXACT|MISMATCH_CONFIRMED|...",
  "oracle_result": "UNRUN|MATCH|CONTRADICTION|UNRESIDENT|WRONG-OBJECT"
}
```

Rules: (1) no row without `live.object` naming the authoritative object;
(2) `line` is verified by grep at harvest time, never copied from ticket
prose (leaf A re-verified every port line; its `C2-06-12` row shows the
correct form: `security_turret.gd:110-111`); (3) `class` is one of §2.2.

### 2.2 Claim classes × live-read path

| Class | Example claims | Authoritative live object | Read path | Residency |
|---|---|---|---|---|
| `DT_ROW` | Hearing 54 rows (MaxRange/Severity/Inner/Outer/QBitmask); `DT_LootInfo_*` slot/value rows; `DT_ReactionEvents` caps | `UDataTable` instance in-mission | `fname_resolver --find <DT>` → addr (@0x52587680 for hearing, Lane F) → `RowStruct` (+0x28, `Engine.hpp:13888`) → `RowMap` TMap walk (key = FName row name decoded via Namer; value = `FTATHearingEventStimSettings` 0x50 B: Tag+0x08, Severity+0x10, VolumeLevel+0x11, HeardBy+0x14, MaxRange+0x18, Inner+0x1C, Outer+0x20, Behaviors+0x28, QueryBitmask+0x48, `TAT.hpp:1292-1304`) | **Mission-only** (Lane F: DT resolves in-mission, not Den). RowMap layout: *not yet decoded live* — #1 build item (§4.3). |
| `BP_CDO_FIELD` | Player `_capsuleParams{32,91,50}`, `CarryingMaxSpeedMultiplier=0.6`, wall-climb surface table; guard `BP_Guard_Base` CDO; turret BP CDO fields | `Default__<BP>_C` CDO object (found by name) | `fname_resolver --find Default__BP_Player_Base_C` (or class walk) → field offsets from CXX headers (`TAT.hpp`, e.g. `CapsuleHalfHeight // 0x0238` :11420) → `Reader` u32/f32 reads. Offsets must come from the header dump, never guessed. | Den (player CDO) / mission (guard, turret instances) |
| `NATIVE_CDO_FIELD` | Turret native fields (`_fireRate` +0x580 etc., `st_dumper.py:284-302`) | Native-class **instance/CDO** `ATATSecurityTurret` (NOT the BP subclass CDO) | `st_dumper.read_turret` offsets already proven live (Lane C row 7: `0x7fffde9c0810`) | Idle ceiling (8 CDOs, Lane B/C) |
| `BP_BYTECODE_CONST` | Turret lamp flicker intervals/colors `0.2/0.1`, `UpdateLightColor` tuples | — (no live object needed) | TatDump offline bytecode dump (already cheap, no launch). Oracle role: pin the dump, don't re-derive live. | n/a (offline) |
| `INI_SETTING` | `DefaultLootSlotSize[0..2]=1/1/3` (`DefaultGame.ini:652-654`) | CDO of `UTATLootSettings` | `fname_resolver --find` the settings CDO → array field offset from `TAT.hpp` → 3×i32 read | Mission (loot subsystem init) |
| `ENGINE_GLOBAL` | `SpeedOfSoundSq` (+0x88 on hearing sense, `TAT.hpp:8125`); hearing image constants `0x146fef0a0/0x146fdc440` | Sense CDO instance | `st_dumper.read_hearing_sense` (already reads +0x88) / GDB descriptor walk (Lane C row 1, byte-identical) | Idle ceiling |
| `PORT_ONLY` | Guard caps 4/6/8, spawn annulus, kept-ratios 1.0/0.0, `CAMERA_FOV_SPRINT +4` | — (no UE object exists) | **Not oracle-checkable.** Schema requires `live.object = "NONE — PORT_DECISION"` and verdict stays a port claim, never `VERIFIED_EXACT`. | n/a |

### 2.3 The turret lesson (why `live.object` is mandatory)

Lane C row 7 / Lane B §3(c)2 proved the canonical failure: BP CDO
`_fireRate=1.0`, `_swivelAngle=90.0`, `_secondsUntilAlarmTriggers=1.0`
(`BP_SecurityTurret.json` `Default__BP_SecurityTurret_C`) vs live native
instance `fire_rate=0.5, swivel=30.0, sec_until_alarm=3.0`
(`0x7fffde9c0810`, offsets `0x580/0x37C/0x3E4`). These are **different
objects** (BP-subclass CDO vs native `ATATSecurityTurret` CDO), so quoting
them as a contradiction is fabrication (Lane C adjudication). The oracle
schema therefore requires every claim to name which object is authoritative
*before* the read: for turret tuning the port consumes the **BP CDO +
difficulty map** (`_difficultyToTuningMap` FireRate 1.0/0.5/0.33,
`_difficultyToSwivelSettingsMap` — both re-verified in §3), so the oracle
must read the BP CDO, and a native-instance read is a `WRONG-OBJECT`
result, not a contradiction. Median risk today is the inverse: claims
quietly diffed against whichever object was easiest to reach.

### 2.4 Tooling surface the oracle composes (all existing, read-only)

- `st_dumper.Reader` — `process_vm_readv` reads; `pick_gu`/`collect_objects`
  (GUObjectArray, 120k objects in-mission).
- `fname_resolver.Namer.name_of_obj` — FName decode (`+0x18` NamePrivate,
  masked `0x7FFFFFFF`); `--find NAME` returns `{addr, class_ptr, class_name}`.
- `st_dumper.read_turret/read_hearing_sense/read_component` — proven field
  readers (offsets from CXX headers).
- **New (only build item):** `oracle_row_dump.py` — DataTable RowMap walker
  (§4.3) + CDO field reader driven by a claim-table slice. No game code,
  no writes to the target process.

---

## 3. Static pilot (executed this turn, no launch)

Method (repeatable): for each claim, read the UE static value from the
extracted dump (`extracted/json/**` or `extracted/raw/.../DefaultGame.ini`)
and the port value from `game/src/**`, then compare. "Port value" = the
Godot constant *and* the generated JSON it reads at runtime (a godot const
that matches its producer but not UE is still a mismatch — both sides are
quoted). Top-30 set chosen as: all Lane C matrix rows 1–9 numerics + the
leaf-A/D numeric spine + player/loot constants the owner flagged. Hearing
DT rows were checked as a full 54-row sweep, not sampled.

### 3.1 Pilot table (30 claims)

| # | Claim (ticket) | UE static value (source) | Port value (file:line) | Verdict |
|---|---|---|---|---|
| 1 | `HearBrokenObject` Heavy/2500 (C2-06-1) | 2500.0, Heavy, Inner 200, Outer 800 (`DT_HearingStimProperties.json` HearBrokenObject) | generated `hearing.json` 2500.0/Heavy/200/800; map `hearing_data.gd:95-98` | ✅ MATCH (all 54 rows sweep: 0 drift, §3.2) |
| 2 | `Phonograph` Light/2000 (CR457 #49) | 2000.0, Light, 50/100, Q86 (`DT_HearingStimProperties.json` Phonograph) | generated 2000.0/Light/50/100/86; `hearing_data.gd:99-103` | ✅ MATCH |
| 3 | `Footstep_Running` Heavy/2000 | 2000.0 Heavy (`DT_HearingStimProperties.json`) | generated 2000.0; crouch→Walking mapping `hearing_data.gd:109-114` (leaf D C2-09-42) | ✅ MATCH value; ⚠ crouch≡Walking is a port mapping, no UE Crouch row exists |
| 4 | `Footstep_Walking` Light/400 | 400.0 Light | generated 400.0 | ✅ MATCH |
| 5 | Hearing sense ceiling 2500 cm (C2-06-8) | `HearingRange=2500.0` (`AIC_GuardBase.json` [28]) | `HEARING_RANGE=25.0` `guard_ai.gd:89` | ✅ MATCH |
| 6 | Guard sight Fresh 2000 (GuardBase) | Sight 2000/Fresh (`AIC_GuardBase.json` [29][1]) | `SIGHT_RANGE=20.0` `guard_ai.gd:87`; escalation row Fresh 20.0 (`guard_ai.json`) | ✅ MATCH |
| 7 | Guard lose-sight Fresh: GuardBase 2500 vs Bouncer 3000 (C2-01-051) | GuardBase Fresh Lose 2500; Bouncer Fresh Lose 3000 (`AIC_GuardBase/AIC_Bouncer.json`) | top-level const `LOSE_SIGHT_RANGE=30.0` `guard_ai.gd:88` (Bouncer value as the default); escalation tables carry both correctly; producer top-level `=30.0` (`parse_gameplay.py:717`, leaf D) | ❌ **DRIFT-1**: default object is unpinned — a GuardBase actor that never applies its escalation row silently gets the Bouncer 30 m. Tables correct, default wrong-by-ambiguity. |
| 8 | Guard speeds 150/170/250 (PATROL/SUSPICIOUS/ALERTED) | Neutral 150, Suspicious 170 (`DA_AIStatesToSpeed_Guard.json`); 250 = `BP_Guard_Base` MaxWalkSpeed 250.0 | `guard_ai.gd:57,58` 1.5/1.7; `:59` 2.5 | ✅ MATCH |
| 9 | Guard capsule 45 r / 118 hh (C2-01-049 seed) | 45.0/118.0 (`BP_Guard_Base.json` [6]) | `guard_ai.json` 0.45/1.18; port seed `parse_gameplay.py:88` uses player 32.0 (leaf D) | ✅ MATCH values; ⚠ producer seed is the *player* capsule, latent |
| 10 | Turret `_fireRate` base 1.0; difficulty 1.0/0.5/0.33 | `_difficultyToTuningMap` FireRate 1.0/0.5/0.33 (`BP_SecurityTurret.json` [4]); CDO `_fireRate=1.0` | generated `fire_interval_seconds_by_difficulty=[1.0,0.5,0.33]`; port default var `fire_interval_s=0.5` `security_turret.gd:131` (Normal); `_difficulty_interval` :328 | ✅ MATCH (difficulty-resolved). ⚠ native-instance live read 0.5 = different object (§2.3), not drift. |
| 11 | Turret alarm delay 2.0/1.0/0.25; base `_secondsUntilAlarmTriggers=1.0` | `_difficultyToSwivelSettingsMap` SecondsUntilAlarmTriggers 2.0/1.0/0.25; CDO 1.0 (`BP_SecurityTurret.json`) | generated `alarm_delay_seconds_by_difficulty=[2.0,1.0,0.25]`; `_difficulty_alarm_delay` :350; default var 2.0 :154 | ✅ MATCH (difficulty-resolved) |
| 12 | Turret `_swivelAngle=90`, `_swivelSeconds=12`, pause 1.0, reset 3.0 | CDO 90.0/12.0/1.0/3.0 (`BP_SecurityTurret.json`) | generated variant metric 90.0/12.0/1.0/3.0; `security_turret.gd:256-263` reads via `_param_or_metric` | ✅ MATCH |
| 13 | Turret perception 1200 cm / 15°; MaxAge 5.0 (C2-06-12) | SightRadius 1200, Peripheral 15.0, MaxAge 5.0 (generated `perception` block from `BP_SecurityTurret.json`) | `sight_m=12.0, half_fov_deg=15.0` :127,129; `TRACK_MEMORY_S=5.0` :110 | ✅ MATCH value; ❌ **DRIFT-2a**: `lose_sight_m` declared :128 but `can_see` gates `sight_m` only (:675) — LoseSight (1200) stored, never consumed (leaf A C2-06-14). |
| 14 | Turret projectile 4000 cm/s, dmg 10, life 30 s | MaxSpeed 4000.0, Damage 10.0, InitialLifeSpan 30.0 (`BP_Projectile_SecurityTurret.json`) | generated `max_speed_cm_s=4000.0, damage=10.0, life=30.0`; vars :132-134 40.0/10.0/30.0 | ✅ MATCH |
| 15 | Turret light intensity 15.0, cone 36°, range 1100 (C2-04-29) | `devices_runtime.json` 15.0 lumens (leaf D) | `SPOT_ENERGY=15.0` :56, `SPOT_ANGLE_DEG=36.0` :57, `SPOT_RANGE_M=11.0` :58 | ✅ MATCH |
| 15b | Turret tracking restrictions 22 / yaw 110 / leading 0.33 (C2-06-16) | `_trackingRestrictions=22`, `_trackingAngleRestrictionYaw=110.0`, `_targetLeadingAmount=0.33` (`BP_SecurityTurret.json`) | **absent** — no fields/consumers in `security_turret.gd` (leaf A grep = 0) | ❌ **DRIFT-2b** (missing constants, MISMATCH_CONFIRMED stands) |
| 16 | Player `MaxWalkSpeed` 360 cm/s | 360.0 (`BP_Player_Base.json` [133]) | `walk_speed=3.6` `thief_character.gd:294`; gen `max_walk_m_s=3.6` | ✅ MATCH |
| 17 | Player sprint 540 = 360+90+90 | `SprintSpeedIncrementBase/Forward=90.0` (`BP_Player_Base.json`) | `sprint_speed=5.4` :295; gen `sprint_speed_m_s=5.4` | ✅ MATCH |
| 18 | Player crouch speed 180 cm/s | CrouchedHalfHeight 50.0 (capsule); gen crouched 1.8 from producer | `crouch_speed=1.8` :296; gen `max_walk_crouched_m_s=1.8` | ✅ MATCH (via generated) |
| 19 | Player jump `JumpZVelocity=550` | 550.0 (`BP_Player_Base.json` [133]) | `jump_velocity=5.5` :297; gen `jump_z_velocity_m_s=5.5` | ✅ MATCH |
| 20 | Player capsule r32/hh91 (Base) vs Spider hh89 (shipped) | Base `_capsuleParams{32,91,50}`, BaseEyeHeight 79.625 (`BP_Player_Base.json` [2]); Spider `CapsuleHalfHeight=89.0, BaseEyeHeight=77.875` (`BP_Player_Thief_Spider.json` [1][2]) | Port uses **Spider**: `CAPSULE_HALF_HEIGHT_M=0.89` :58, `CAPSULE_RADIUS_M=0.32` :59, head heights :50-51 (1.66875 = 0.89+0.77875) | ✅ MATCH *Spider*; ⚠ large-carry/stamina paths that fall back to Base values (91/79.625) would drift 2 cm — verify no Base-91 consumer remains (open item §4.5) |
| 21 | Wall-climb dash 250 cm/s / accel 1200 / dur 0.1 | `_wallClimbSettings{WallClimbDashSpeed=250, DashAccel=1200, DashDuration=0.1, JumpEnabled=true, JumpPhysics.Impulse=(500,0,200)}` (`BP_Player_Base.json` [133]) | `WALL_CLIMB_SPEED=2.5` :253, `WALL_CLIMB_ACCEL=12.0` :254, `WALL_CLIMB_DASH_DURATION_FALLBACK=0.1` :344; gen jump impulse `[5.0,0.0,2.0]` | ✅ MATCH (incl. jump impulse 500/200 → 5.0/2.0 m) |
| 22 | Wall-climb ST13 overrides: speed 125, deflection 25, min 45, max 135, corner 70, jump=false, cancelCD 1.0 | `_surfaceWallClimbSettingOverrides[SurfaceType13]{WallClimbSpeed=125, DeflectionWallAngleDegrees=25, MinClimbableWallAngle=45, MaxClimbableWallAngle=135, MinAngleCornerTraversal=70, JumpEnabled=false, manuallyCanceledWallClimbCooldown=1.0}` (`BP_Player_Base.json` [133]) | gen `surface_wall_climb.ST13` carries **only** speed/dash/duration (1.25/1.25/0.1); port `_wall_climb_speeds` :1038ff consumes only those; **no deflection/min/max/corner/cancel fields anywhere** in generated JSON or `thief_character.gd` (grep = 0) | ❌ **DRIFT-3 (lost fields)**: 5 of 7 authored ST13 gate constants never reach the port — wall-climb accepts angles UE refuses (45–135 missing) and corner traversal is unmodelled. |
| 23 | Player FP FOV 85 horizontal (C2-05 camera) | `OSECameraComponent.FirstPersonFieldOfView=85.0` (port comment :35; gen `camera_fov_deg`) | `UE_FP_FOV_HORIZONTAL_DEG=85.0` :41; `CAMERA_FOV=54.54` vertical :156 (2·atan(tan(42.5°)·9/16)=54.54) | ✅ MATCH (conversion arithmetically exact) |
| 24 | Player stamina base 260 @ time 1.0 (curves 260/130/130) | `BaseStamina` keys [(1.0,260),(2.0,130),(3.0,130)] (`CT_PlayerStats.json`); `BaseHealth` [(1.0,300),(3.0,150)] | `max_stamina=260.0` :303; `_base_stamina=eval_curve("CT_PlayerStats","BaseStamina",diff_x,260.0)` :893 | ✅ MATCH at diff_x=1.0; ⚠ curve shape (130 plateau) comes from `eval_curve` — oracle must read the live curve object, not the const (§4.5) |
| 25 | Loot slots `DefaultLootSlotSize[0..2]=1/1/3` | `[TATLootSettings] DefaultLootSlotSize[0]=1 [1]=1 [2]=3` (`extracted/raw/TAT/Config/DefaultGame.ini:652-654`) | `SLOT_COST={"minor":1,"major":3}` `loot_inventory.gd:37`; gen `slot_cost_port{minor:1,major:3}` | ✅ MATCH |
| 26 | Loot cap `InventorySlotMaxCapacity=12` (C2-07-20) | 12 (`BP_TATPlayerState.json` TATLootInventoryComponent) | `SLOTS=12` `loot_inventory.gd:34`; gen `slots=12` | ✅ MATCH |
| 27 | `DT_LootInfo_Quest` 45 rows Major×30/Minor×15, all `UseSlotSizeOverride=false` | verified by count this turn (§3.2 note) | gen mirrors; `loot_inventory.gd:124-128` quest→majority-Major fallback | ✅ MATCH (quest tier itself has no enum member — documented) |
| 28 | Large-carry multipliers 0.6 / 0.3 (walk/climb) | GE assets carry 0.6/0.3 per port comment :50-57 (8 `IsLargeCarry` rows) | `LARGE_CARRY_WALK_MULTIPLIER=0.6` :58, climb 0.3 :59; settings-override path :228-237 | ⚠ STATIC-ONLY at pilot depth: values match the GE comment chain, but the GE assets themselves were not re-opened this turn — oracle row class `BP_BYTECODE_CONST`/GE dump needed (§4.5) |
| 29 | Guard decay 1.0/5.0/10.0/10.0 (C2-06-22 VE) | `DA_AlertnessSettings.json:26-43` (leaf A) | `guard_ai.gd:213-218` (leaf A verified) | ✅ MATCH (per leaf A; spot-reverify in oracle build) |
| 30 | Guard concurrency caps 4/6/8 (C3-12, C2-09-40/41) | **no authored source** (leaf A/D: `TAT.hpp:2754-2760` SpawnGroups govern items; guards `SpawnGroup=None`) | `GUARD_LIMIT_NOVICE=4, THIEF=6, MASTER_THIEF=8` `mission_controller.gd:5107-5109` | ❌ **DRIFT-4 (class error)**: port-invented cap quoted in VE-adjacent rows. Not a value mismatch — a *classification* mismatch. Fix is schema-level (§2.2 `PORT_ONLY`), not a retune. |

### 3.2 Full-sweep note (hearing DT, the widest numeric surface)

All **54** `DT_HearingStimProperties` rows were compared field-by-field
(MaxRange, Severity, Inner, Outer) between
`extracted/json/AI/Data/DT_HearingStimProperties.json` and
`game/data/generated/gameplay/hearing.json["stimuli"]`: **54/54 match, 0
drift, row counts equal (54=54), no missing rows.** The producer chain for
hearing is sound today; the oracle's job for DT_ROW claims is therefore
*static-vs-live* (does the shipped exe's resident table equal the dump?),
not static-vs-port — the port leg is already proven by the sweep. This is
the general pattern the oracle exploits (§4.4): one live dump re-validates
every producer row at once.

### 3.3 Pilot scoreboard

| Outcome | Count (of 30) | Claims |
|---|---|---|
| ✅ MATCH (port == static == generated) | 23 | rows 1–6, 8–12, 14–21, 23–27, 29 |
| ⚠ MATCH-with-caveat (mapping/producer-seed/curve-object) | 4 | rows 3, 9, 20, 24 (row 28 also caveat: STATIC-ONLY at this depth) |
| ❌ DRIFT (value/class) | 4 | row 7 (lose-sight default ambiguity), row 15b (tracking constants absent), row 22 (ST13 gates lost in producer), row 30 (cap class error) |
| ❌ DRIFT (stored-not-consumed) | 1 | row 13a (`lose_sight_m` unconsumed) |
| MISSING (authored, no port surface) | (in 15b/22) | — |
| ❌ DRIFT (leaf-corroborated, §3.4/§3.5) | 6 more | LockPick 4.0≠3.0, gramophone 10.0≠20.0, ping ttl 15.0≠5.0, settings defaults inverted ×3, bottle tag→wrong row (10≠15 m), wall-jump impulse unconsumed |

**Headline: 4 hard drifts + 1 unconsumed + 1 class error in the top-30, all
invisible to `VERIFIED_EXACT` because the tickets quote the *table* while
the defects live in defaults/consumers.** That is precisely the failure
mode a live oracle (which reads the authored object, then diffs port
*consumption*) catches and a dump-vs-ticket review cannot.

### 3.4 Leaf-C corroboration (loot/payout domain, 42 rows)

Leaf C's independent harvest re-verified the pilot's loot rows (25–28) and
adds four drifts the pilot's spine missed, each spot-verified by grep at
write time:

| # | Claim | UE static | Port (verified) | Verdict |
|---|---|---|---|---|
| C2-07-12 | LockPicked hearing radius | DT `LockPicked MaxRange=300.0 cm` (generated `hearing.json`: 300.0) | legacy emit literal `4.0` ×3 `game/src/interact/swinging_door.gd:1060,1073,1082` | ❌ **DRIFT-5**: emit passes 4.0 m where the DT row authors 3.0 m. The central stim resolver caps at the row (guard_ai.gd:2440 `minf(stim.max_range_m × surface, sense_range)`), so the *range* is governed by the row — but the legacy loudness literal still mis-states it at every emit site and any non-central consumer reads 4.0. Same shape as the gramophone row below. |
| C2-07-52 | Phonograph loudness | DT MaxRange 2000 cm (20 m) | `GRAMOPHONE_AISTIM_LOUDNESS_M=10.0` `game/src/core/audio_manager.gd:439`, emitted :1152 | ❌ **DRIFT-6**: 10.0 ≠ 20.0. Ticket already labels the loudness PORT_DECISION (no UE loudness field exists) — correct class, wrong value discipline: the authored number available (20 m row) is half the emitted one. Oracle fix: emit sites must consume the DT row, legacy literals deleted. |
| C2-02-19 | Ping despawn / caps | `PingDespawnTime=5.0 s` (`BP_PingActor_ScreenSpaceWidget.json`); per-tag caps 5/3/1 (`DA_PingSystemInfo.json`) | `"ttl": 15.0` `game/src/ui/hud.gd:6326`; global cap `size()>6` :6328 | ❌ **DRIFT-7**: invented 15.0 s / cap-6 vs authored 5.0 s / 5-3-1. INVENTED_IN_PORT in the ticket; still live at HEAD. |
| C2-02-56/57/58 | Settings defaults | `SprintToggle=True`, volumes `100` ×4, `MotionBlur=True` (`DefaultGameUserSettings.ini`) | `sprint_toggle=false` `game/src/ui/settings_ui.gd:276,321`; volumes 0.8 ×4 :284-290; `"motion_blur": false` `game/src/core/save_system.gd:499` | ❌ **DRIFT-8**: three authored defaults inverted at HEAD. First-run experience ≠ shipped first-run. |

Leaf C also confirms pilot rows 25–27 (slots 1/1/3, cap 12, quest 45 rows)
and the KF104 payout components (£2,845+£790+£1,000=£4,635,
`loot_inventory.gd:487,524`) — the payout *math* tickets are sound; the
kept-ratio (1.0/0.0) and Ghost/Shadow stealth multipliers (+0.25/+0.10)
remain INVENTED_IN_PORT with no UE static (schema class `PORT_ONLY`,
§2.2 — KF104 attests only the escape branch).

### 3.5 Leaf-B corroboration (player/camera/fairy, 47 rows, 22 ★)

Leaf B independently re-verified pilot rows 16–24 (walk 3.6, sprint 5.4,
jump 5.5, capsule 89/32, FOV 85→54.54, wall-climb 2.5/0.1) and adds, spot-
verified by grep this turn:

| # | Claim | UE static | Port (verified) | Verdict |
|---|---|---|---|---|
| C2-05-18 | Bottle impact noise | DT `ProjectileImpact_Heavy 1500 cm` = 15 m (`hearing.json`) | emit `IMPACT_NOISE_M=15.0` `game/src/interact/thrown_bottle.gd:16,110`, but tag map `"bottle"→AI.Stim.Hearing.ImpactGeo` (1000 cm) `game/src/ai/hearing_data.gd:79` | ❌ **DRIFT-9**: effective radius 10 m, not 15 m — the DRIFT-5/6 shape again (correct constant, wrong row). Fix class: emit sites/tags must resolve to the authored row; oracle DT_ROW read (L1, §4.2) proves the row, the tag-map is the defect. |
| C2-05-08 | Wall-climb jump impulse (500,0,200) | `_wallClimbSettings.JumpPhysics.Impulse=(500,0,200)` cm; base `JumpEnabled=true`, ST13 `=false` (`BP_Player_Base.json[133]`) | generated carries `[5.0,0.0,2.0]` (`character_movement.json`) but port jumps with generic `jump_velocity=5.5` (`thief_character.gd:297,2643`) — impulse never consumed | ❌ **DRIFT-10**: same producer-carries/consumer-drops shape as DRIFT-3. The generated file is *not* evidence the port honours the claim. |
| C2-05-38 | Dash `0.2 s / 8.0 boost / 10.0 cd` | **nothing** — no Dash props in `GA_Dash`/`BP_Dash` dumps (leaf B searched) | `DASH_DURATION=0.2` `thief_character.gd:695` etc. | ⚠ `PORT_ONLY` mislabelled as tuned: whole dash kit is invented. Oracle: no live object exists → claim must be re-classed, not diffed. |
| C2-05-07 | Scramble kit (1.0 m/s, 0.25 s, 40°, ST12/ST13 overrides) | `_scrambleSettings` + overrides (`character_movement.json:64-68,75-76,106,195`) | ABSENT in port (scoped-out note `thief_character.gd:3633-3636`) | ⚠ MISSING_IN_PORT — authored, generated, unconsumed (third instance of the DRIFT-3/10 shape; the oracle's L3 CDO read covers it). |

Leaf B's remaining ★ rows (dodge kit, coyote/buffer, hold-window, floor-
snap/steer, footstep loudness, lean ×3, climb-down, sap bias, grapple band,
pickpocket emits, dead consts `SAP_ARM_DELAY/FAIRY_STEAL_RADIUS/
SLITHERSAP_AIM/CAMERA_FOV_SPRINT`) are `INVENTED_IN_PORT` with no UE static
— schema class `PORT_ONLY`, filed as invention tickets, never oracle-
diffed. Its VERIFIED_EXACT legs (fairy speed/life/block-angle/delay,
acquire hold 0.5, wire range/speed/threshold, smoke/sap/bottle scalars) all
re-confirm pilot rows 16–24 values.

---

## 4. Live pilot design (spec — DO NOT RUN this turn)

Run condition: Phase D gates finished **and** no other lane's tree alive
(driver preflight enforces both). One run, one mission, whole named set.

### 4.1 Entry (reuse Lane F ladder verbatim)

```
LABEL=O1 MAP_LABEL=elway-manor GAME_ARGS="-nosound -log" SECONDS=300 \
SNAP_TIMES="205,255" SHOT_TIMES="130,150,165,180,195,210,230,255,272" \
CLICK_EVENTS="55::920,465" \
LOOK_EVENTS="80::150,10|100::150,10|117::120,15|126::60,120|138::20,80" \
HOLD_EVENTS="88::w:3|108::w:3" \
KEY_EVENTS="132:f,138:space,175:f,205:space,235:f,250:Return" \
FIND_NAMES="DT_HearingStimProperties" \
bash tools/re/offline_dump/laneF/drive_mission_f.sh
```
(laneF_fname_mission.md:196-207, the proven F9 ladder; ~300 s total.
Guards inherited: owner-playing hard stop exit 5, other-lane wait-poll
≤600 s exit 4, own-prefix `tat2-lanef-prefix` only, copied install only,
owner hash/appmanifest/reg-mtime compare before/after, `leftover_game_procs: 0`
gate.) At the s205 snapshot (mission resident, GU≈128k) the oracle dump
attaches; keep the process alive for one further 12 s `st_dumper` poll to
capture ticking rows (guard/turret StateTrees, `run=0 changes>0` per F9).

### 4.2 Named-constant set dumped in that one run

| # | Object (by `--find` name) | Fields read | Claims covered |
|---|---|---|---|
| L1 | `DT_HearingStimProperties` | all 54 rows × (MaxRange, Severity, Inner, Outer, QueryBitmask) via RowMap walk | pilot rows 1–5 + full §3.2 sweep re-validation |
| L2 | `DT_LootInfo_Quest/Minor/Major` (if resident; else record UNRESIDENT) | rows × (SlotSizeOverride, UseSlotSizeOverride, LootType) | rows 25–27 |
| L3 | `Default__BP_Player_Base_C` CDO | `_capsuleParams`, `CarryingMaxSpeedMultiplier`, `_wallClimbSettings` (+ST13 overrides), `JumpZVelocity`, `MaxWalkSpeed` | rows 16–22 (incl. DRIFT-3's 5 lost fields — live read proves they exist in the shipped object) |
| L4 | `Default__BP_Guard_Base_C` + guard instance(s) | capsule, MaxWalkSpeed, alert/decay fields | rows 8, 9, 29 |
| L5 | `BP_SecurityTurret` CDO **and** native turret instance (both, labelled) | BP: `_fireRate`, difficulty maps, `_swivel*`, `_tracking*`, `_targetLeadingAmount`; native: `+0x580/+0x37C/+0x3E4` via `read_turret` | rows 10–15b (§2.3 object discipline) |
| L6 | `TATAISense_Hearing` instance(s) | `SpeedOfSoundSq` +0x88, queue | ENGINE_GLOBAL class; Lane C row 4 gap (0.0 live — oracle records it as *gap*, no static expected value) |
| L7 | `UTATLootSettings` CDO | `DefaultLootSlotSize[0..2]` | row 25 (INI_SETTING class) |
| L8 | Turret/guard **instances** in mission (placed actors) | same fields as L4/L5 on the instance, not the CDO | catches instance-vs-CDO divergence (the Lane C row-7 trap, inverted) |

### 4.3 New reader: `oracle_row_dump.py` (the only build item)

30–60 min build, offline-testable before any launch:
1. `Reader` + `Namer` from `st_dumper`/`fname_resolver` (import, don't fork).
2. `find(name)` → object addr (reuse `--find` logic; pool VA `0x1493bf640`).
3. DataTable: read `RowStruct` (+0x28); walk `RowMap` TMap (UE5.5
   `TMap` = `TSet` hash array + pairs; bucket count/elements offsets from
   `Engine.hpp` TMap/TSet layout — *derive from header dump at build time,
   do not hardcode from memory*; fallback if the walk fails: read the raw
   allocation after the DataTable object and regex-match FName row keys +
   0x50-stride `FTATHearingEventStimSettings` records, validating Severity
   byte ∈ {Light,Heavy} enum range and MaxRange plausibility 0< x <20000).
4. CDO fields: offset table generated from `TAT.hpp` member comments
   (parse `// 0xXXXX` beside each field name) — never hand-typed offsets.
5. Output: JSONL matching §2.1 `oracle_result` values; every read logs
   `(object, field, offset, value)` so a wrong-object read is auditable.

Pre-launch gate: run the same reader against a **synthetic** in-memory
fixture (fake DataTable blob with known rows) — the `fname_resolver
--selftest` pattern — must pass before the live run is attempted.

### 4.4 Diff → tickets (how results become work)

```
live_dump.jsonl ─┐
static lane ─────┼→ oracle_diff.py (new, pure offline, CI-runnable)
claim table ─────┘        │
        ┌───────────────┼────────────────┐
     MATCH            CONTRADICTION   UNRESIDENT/WRONG-OBJECT
     (stamp both     (P1 ticket:      (residency note on the
      sides, close    file:line both   claim row; requeue for
      the claim)      sides + object   the correct mission stop)
                      named)
```
`oracle_diff.py` is deterministic and offline: re-runnable against saved
dumps without a launch, so a contradiction found in run O1 can be
re-diffed after a fix with zero game time. Static-lane expected values come
from the same `extracted/json` paths as §3 (never from ticket prose).

### 4.5 Cost / time / risks

| Item | Cost |
|---|---|
| One live run (ladder + dump + poll + cleanup) | ~300 s game + ~2 min attach/dump |
| `oracle_row_dump.py` build + synthetic selftest | 0.5–1 h offline |
| `oracle_diff.py` + claim-table emission | 0.5 h offline |
| Per-claim marginal cost after O1 | ~0 (offline diff) |

Risks: (1) RowMap walk is the only unproven read — mitigated by the
fallback scan + synthetic gate (§4.3); a failed walk degrades L1/L2 to
UNRESIDENT, never to a guessed value. (2) Mission-stop timing (±1 aim miss,
Lane F F8) — recovered by re-firing the F6 look chain; the driver already
does this. (3) Owner-playing / other-lane collision — inherited hard stops.
(4) Spider-vs-Base capsule (§3 row 20): the live read must name
`Default__BP_Player_Thief_Spider_C` separately from `BP_Player_Base` CDO —
both are dumped; the claim table picks Spider as authoritative for the
shipped body.

---

## 5. Failure policy

### 5.1 Severity

- **Oracle contradiction (same authoritative object, same field, value
  outside tolerance) = P1 by default.** Rationale: it falsifies a
  `VERIFIED_EXACT` claim against the shipped binary — the exact failure
  class this lane exists to catch, and the owner's "many bugs" report is
  consistent with §3's drift rate (4–6 of 30 at the top of the claim stack).
- Downgrade to P2 only if the contradicted claim is `PORT_ONLY`-class
  (no authored value exists) or the diff is within §5.2 tolerance.
- `UNRESIDENT` is **not** a contradiction and never a pass (AGENTS.md rule
  3: missing gating data is a FAILURE of the *claim's evidence*, filed as a
  residency ticket, not a SKIP). `WRONG-OBJECT` files a schema ticket
  (authoritative object misnamed) — the turret trap (§2.3) as a process bug.

### 5.2 Tolerances per class

| Class | Tolerance | Why |
|---|---|---|
| `DT_ROW` floats (MaxRange cm) | exact (0 ulp after float32 readback); cm→m conversion ≤1e-4 relative | authored floats round-trip exactly through float32 storage |
| `DT_ROW` severity/enum, `INI_SETTING` ints, slot costs, caps | exact int/enum equality | discrete authored values |
| `BP_CDO_FIELD` floats | ≤1e-3 relative (float32) | CDO fields are float32 in UE; Godot parses to double — exact equality after f32 cast is achievable, 1e-3 absorbs curve-eval paths only where the claim itself names a curve |
| Curve-keyed values (stamina §3 row 24) | exact at named keys (Time=1.0 → 260.0); interpolated points ≤1e-3 rel | curves are piecewise-linear authored keys |
| `NATIVE_CDO_FIELD` | exact f32 readback at proven offsets | `st_dumper` offsets are header-confirmed |
| Angles (deg) | ≤1e-3 deg; cm→m / deg conversions exact as authored | no unit ambiguity tolerated silently — conversion factor must be in the claim row |
| Booleans | exact | — |

Anything outside tolerance against the *named authoritative object* is a
contradiction; anything read from a different object is WRONG-OBJECT.
No tolerance is ever applied across objects (BP CDO vs native instance is
the standing example).

### 5.3 Standing rules inherited

No `game/` edits from this lane; generated data fixed only via producers
(`make normalize`) at merged HEAD; one launch at a time under the Lane F
driver guards; every oracle result quotes `(object, field, value)` from
the run that produced it — "not verified" instead of extrapolation.

---

## 6. Open items for the live build (next turn)

1. Harvest complete (4/4 leaves folded: §1.2, §3.4, §3.5). Remaining
   count risk: leaf B's 47 rows / leaf D's 51 grouped rows are grouped by
   ticket; the claim-table build (§2.1) must expand groups to per-scalar
   rows before the diff — budget for ≈214 ticket-rows.
2. `oracle_row_dump.py` + synthetic selftest (§4.3) — build offline first.
3. RowMap TMap offsets derived from `Engine.hpp` header dump (TMap/TSet
   layout), not from memory.
4. Spider-vs-Base capsule consumer audit (§3 row 20 caveat).
5. Large-carry GE source re-open (§3 row 28 caveat → `BP_BYTECODE_CONST`).
6. DRIFT-1..4 + unconsumed-`lose_sight_m` become P1 tickets via §4.4 diff
   output shape *before* the live run (static-lane half is already proven
   in §3; the live half stamps them CONTRADICTION or MATCH).

*No code outside this file was edited; nothing was committed; the game and
Godot were not launched.*
