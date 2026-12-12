# T05 — Interactables, Loot, Doors, Clues (Wave 1 dossier, READ-ONLY)

- HEAD sha: `b5ee979cd2c032415acc325460e581850bba0496` (cleanup; RE-3 commits `36aa9df1`, `2dc72054` in history)
- Method: 10 depth-2 lane workers (`agent="general"`, T05-01…T05-10), lead r2 read-only probes. No Godot/Ghidra/game/`drive.sh` run by this team — all game/Ghidra claims below are **not verified** by execution unless quoted as r2/grep/file output.
- Exe: `<steam>/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (156.6 MiB), r2 6.2.6 `r2 -q -e scr.color=0`.
- Ghidra DoorProject exists at `<re-tools>/ghidra_door/project/DoorProject.gpr` (per `CYCLE_5_PROGRAM.md:26`) — commands reported only, **not run**.

## Verdict summary

| Lane | Subject | Verdict |
|---|---|---|
| T05-01 | N1 `GetRandomLootItem` %/weights | **KEEP** (labelled STILL_UNVERIFIED fallback; fix citation VA only) |
| T05-02 | N7 quest pickup slot charges | **KEEP** (labelled fallback; see divergence) |
| T05-03 | loot_container/stash/item vs purse £45 | **REWRITE** parts (pick / stash-uses / hold-prompt) |
| T05-04 | `lockpick_table.gd` + `DA_LockpickMinigameVariations` | **REWRITE** (facade tracks[0], offset split, jam 5–6) |
| T05-05 | `swinging_door.gd` vs BP fields | **KEEP** core; swing values native-only (see below) |
| T05-06 | clue wedge 365.7cm | **KEEP** port clue code (wedge = shipped-walker artifact); nav REWRITE noted |
| T05-07 | vault door interior island | **REWRITE** (port nav never consumes doorlinks) |
| T05-08 | escape_gate/ladder_truck/world_pickup/street_car | **KEEP** mostly; `escape_gate` re-arm shell + `world_pickup` ammo = invented/STILL_UNVERIFIED |
| T05-09 | thrown_bottle/slip_puddle/toggleable_lantern | **REWRITE** parts (see per-file) |
| T05-10 | `BP_PhysicalCloth` + `SKM_TarpA/B/C` | **PORT-MISSING** (`BP_PhysicalCloth` producer spec); tars **DELETE-as-gap** (consumed-via-other-path) |

Counts: KEEP 4 (01,02,05,06) · REWRITE 4 (03,04,07,09) · PORT-MISSING 1 (10, cloth only) · KEEP-with-invented-shell 1 (08). DELETE (proven) 0 files; proven-delete *gap claims* 1 (`SKM_Tarp*` missing claim).

---

## T05-01 — N1 `GetRandomLootItem` %/weights — **KEEP** (fallback labelled; fix citation VA)

### Binary anchor (verified this team, r2 + raw scan)

Orchestrated lead independently re-derived the string location; lane worker T05-01 confirmed the coordinator pointer claim:

```
0x1481bf868  GetRandomLootIte
0x1481bf878  m..............E....
0x1481bf820  outLootType..... outLootIndex....
0x1481bf840  minorLootChance. majorLootChance.   (0x1481bf850)
0x1481bf860  ........GetRando...mLootItem.......
```

Lead raw-byte scan (Python `re` over exe, section map `.rdata paddr 0x6fa1400 → VA 0x146fa2000`):

```
b'GetRandomLootItem' 1
  fileoff=0x81bec68 va=0x1481bf868 b'tChance\x00majorLootChance\x00\x00\x00\x00\x00\x00\x00\x00\x00GetRandomLootItem\x00...'
b'AuthorityTryPickupLootItem' 1  fileoff=0x81bb740 va=0x1481bc340
b'BP_HasRoomForLootIdentifier' 1 fileoff=0x81bbaa8 va=0x1481bc6a8
b'UseInventorySlotMaxCapacity' 1 fileoff=0x81ab468 va=0x1481ac068
b'InventorySlotMaxCapacity' 3 (0x1481ac06b substring, 0x1481ac0a0 prop, 0x1481bc7eb in GetInventorySlotMaxCapacity)
b'FindRandomItemOfCategory' 1 fileoff=0x81adeb0 va=0x1481aeab0
```

Pointer scan for LE qword `0x1481bf868` (lane worker, verbatim):

```
0x1481bf868 ['0x81aae28', '0x81cb700', '0x92ba9c0']   # coordinator claim CONFIRMED
fileoff 0x81aae28: 0x1481bee28/0x14505e110, 0x1481bf2f8/0x14505e420,
  0x1481bf868/0x14505e5f0, 0x1481bfa10/0x14505e740, ...
fileoff 0x81cb700: 0x1481bee28/0x145094d00, 0x1481bf2f8/0x1435a31c0,
  0x1481bf868/0x1450952f0, 0x1481bfa10/0x1450955c0, ...
fileoff 0x92ba9c0: 0x1481bf868, 0, 0, 0x1481bf7f0, 0x4500140006 (packed meta, not func table)
```

Registration-struct neighbourhood at string VA (lead qword dump): `0x1481bf880+8 = 0x145058910`, then `0x1481bf890=0x1481bf860`, `0x1481bf898=0x1481bf708`, `0x1481bf8a0=0x1481bf720`, `0x1481bf8a8=0x1481bf690`.

- `r2 /r 0x1481bf868; axt 0x1481bf868` (no `aaa`): **honest EMPTY** — no output lines (worker verbatim). Lead `aaa; axt` attempt timed out in `aar` (`Timeout interruption after 0s` / `Stopped because of timeout`, output at `/tmp/opencode/t05_aaa_axt.txt`) — xref via full analysis is **not verified** on this exe.
- Lead `pd` at `0x145058910` (verbatim head):

```
0x145058910  mov r11, rsp
0x145058913  sub rsp, 0x78
0x145058917  mov rax, qword [0x149686760]
0x145058921  jne 0x1450589b2
0x145058927  lea rax, sym...__DumpTempAllocsToFile... ; 0x140f814e0
0x145058932  lea r9, [0x1450810f0]
0x145058939  lea rax, [0x141199490]
0x14505894f  lea rdx, [0x1481bf36a]     ; "TATItemUIProxy"
```

  → `0x145058910` is an unrelated class-registration/lazy-init stub (`TATItemUIProxy`), **not** the `GetRandomLootItem` body (worker consensus).

Candidate bodies from the two pointer tables (worker, first instructions):

- `0x14505e5f0` (table-1 pair): `sub rsp,0x28; mov rax,[0x149686f78]; jne...; lea rdx,[0x1492bb5f0]; lea rcx,[0x149686f78]; call 0x1413508e0; ret` — `Z_Construct_UFunction` thunk, **not logic**.
- `0x1450952f0` (table-2 pair): large body reading frame `[rdx+0x20]/[rdx+0x18]/[rdx+0x88]`, `[rdx+0x38/0x40]`, calls `0x141368d90/0x141368dc0/0x1413239b0` — exec-thunk-shaped (param Frame); **best native candidate**, semantics **not yet read** past ~60 insns (worker). Whether the native `UTATLootInventoryComponent::GetRandomLootItem` body sits behind this exec thunk is **not verified**.

### Port vs extracted Loot JSON

- `game/src/player/pickpocket_fairy.gd:38` cites string VA `0x1481bec68` — **WRONG**. Lead `px` at that VA shows `IsLargeCarry` (`0x1481bec68: 0100 0000 ... 4973 4c61 7267 6543 6172 7279` = `IsLargeCarry\0`). True VA is `0x1481bf868`. Citation-fix only; do not flip roll.
- Port roll: `pickpocket_fairy.gd:30 MINOR_LOOT_CHANCE=1.0`, `:39 MAJOR_LOOT_CHANCE=6.0`; `:187-189 randf()*100.0 <= chance`; `:215-216` same in `_try_loot_leg`. Header `:31-38` already marks percent-vs-weight `STILL_UNVERIFIED` (commit `36aa9df1`). Worker note: CDO re-extract for 1.0/6.0 not re-verified this lane (grep `MinorLootChance` in `BP_PickpocketFairy_FollowActor.json` = 0).
- Extracted loot tables (lead + worker, 99 rows total): `DT_LootInfo_Minor.json` 30 rows (30×`MinorLoot`, `IsLargeCarry` all false), `DT_LootInfo_Major.json` 24 rows (24×`MajorLoot`, 5×`IsLargeCarry=true`, e.g. Chalice `Value=225`), `DT_LootInfo_Quest.json` 45 rows (15×Minor + 30×Major, 3×`IsLargeCarry=true`). **All 99 rows**: `UseSlotSizeOverride=false`, `SlotSizeOverride=1` (unused override). No `RandFloat`/percent field exists in any Loot JSON.
- Generated: `game/data/generated/gameplay/loot_settings.json` present (`slots=12, cap_enforced=true, slot_cost_port={minor:1,major:3,quest:1}`, worker); `loot_actors.json` present (buckets/sources). `loot_inventory.gd:12-22` correctly treats `SlotSizeOverride=1` as unused, cost = indexed `DefaultLootSlotSize` 1/1/3 — **KEEP**.

**Divergence:** percent roll (`randf()*100 <= 1.0/6.0`) vs weighted selection (`r < minor/(minor+major)`) is **unproven**. No JSON carries RandFloat semantics; native body at `0x1450952f0` unread to the FRand/`mulss`/`ucomiss` compare. Port behaviour may be wrong but cannot be flipped on current evidence.

### Named closer (report only — DO NOT RUN in Wave 1)

```bash
EXE="<steam>/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
r2 -q -e scr.color=0 -c 'pd 220 @ 0x1450952f0; axt 0x1450952f0' "$EXE"   # targeted follow-up, NO aaa
# Ghidra (DoorProject, one-at-a-time, -noanalysis -readOnly):
GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless \
  <re-tools>/ghidra_door/project DoorProject \
  -process TAT-Win64-Shipping.exe -noanalysis -readOnly \
  -scriptPath tools/re/ghidra_scripts -postScript DecompileAddrs.java 0x1450952f0
# then follow callees; search for FRand / 100.0f mulss / ucomiss vs 1.0/6.0 / div by (minor+major)
```

---

## T05-02 — N7 quest pickup slot charges — **KEEP** (labelled fallback)

- Port: `game/src/interact/loot_inventory.gd:100-110` `capacity_enforced` carries `STILL_UNVERIFIED (N7)` + named Ghidra closer; `:38 CAP_ENFORCED=true`; `:131-138` bare `quest→major` (cost 3) fallback; `:388-422 can_carry` charges **all tiers incl. quest** (`used+cost>slots → inventory_full`); `:426-428 can_carry_item` delegates. (RE-3 commit `36aa9df1` added the label + replaced the unlabelled assertion; no math changed.)
- Test: `game/tests/test_re3_loot_slot_math.gd:56-60` pins Major=3/Minor=1/quest=3/cap=12; `:84-104` 4 Major quest accepted, 5th refused. Wired suite 298 at `game/tests/run_tests.gd:12621-12625` (commit `2dc72054` adds only that wiring). Other pins that flip together if native exempt: `test_w7s_loot_inventory.gd:422,457,472,482`, `probe_cycle2_07_sd01_l51.gd:174,188,196` (all pin quest charges 3/1). Test execution this wave: **not verified** (no Godot run).
- Shipped cap: `extracted/json/Core/BP_TATPlayerState.json:1588 InventorySlotMaxCapacity=12` (worker).
- Shipped costs: `extracted/raw/TAT/Config/DefaultGame.ini:652-654 DefaultLootSlotSize[0..2]=1/1/3` (None/Minor/Major by `ETATLootType`).
- Shipped quest table (verified lead+worker): `DT_LootInfo_Quest.json` 45 rows, Major×30/Minor×15, `UseSlotSizeOverride=false ×45`, `SlotSizeOverride=1 ×45` — quest rows resolve via authored Major/Minor type; there is no Quest enum member.
- Native symbols: `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:10791-10792` `UseInventorySlotMaxCapacity@0x15C` / `InventorySlotMaxCapacity@0x160`; `:10843-10844` `BP_HasRoomForLootIdentifier` / `AuthorityTryPickupLootItem`. Exe string VAs from lead scan: `UseInventorySlotMaxCapacity=0x1481ac068`, `InventorySlotMaxCapacity=0x1481ac0a0`, `AuthorityTryPickupLootItem=0x1481bc340`, `BP_HasRoomForLootIdentifier=0x1481bc6a8`. Neighbouring reg-struct qwords (lead): before `AuthorityTryPickupLootItem` string, `0x1481bc338=0x14505c690` (a lazy-init stub: `sub rsp,0x28; mov rax,[0x1496865f8]; ... call 0x141350d60; ret` — worker/lead `pd` verbatim); before `BP_HasRoomForLootIdentifier`, `0x1481bc678=0x143c9edc0` (`jmp 0x143c79de0`, lead `pd` verbatim — tail-jump thunk, body not read).
- Hardcode: `tools/parse_settings.py:397 "cap_enforced": True` unconditional, no dump source; CDO value of `UseInventorySlotMaxCapacity` absent from `BP_TATPlayerState.json` dump (grep 0 hits, worker). Stale doc `parse_settings` path still emits `slot_cost_port.quest=1` (`:408-412`, worker) — dead because `loot_inventory.gd:133-138` overrides quest→major before lookup.

**Divergence:** No shipped field proves quest charges the cap **or** is exempt. Costs/cap exist only per `ETATLootType`; quest items are Major/Minor-typed, so *if* they pass through `BP_HasRoomForLootIdentifier` they charge 3/1 — but native may branch (separate `_minorLoot/_majorLoot` arrays, `AuthorityOnQuestLootChanged` delegate `TAT.hpp:10847`, `UseInventorySlotMaxCapacity` gate). Risk: port refuses a 5th Major quest (`INVENTORY FULL`) where shipped might accept via a separate quest path. Fallback is honest-labelled, not authored.

**Named closer (report only):** targeted r2 `pd` at `0x1481bc340`-neighbourhood bodies / Ghidra decompile of `AuthorityTryPickupLootItem` + `BP_HasRoomForLootIdentifier`, checking quest/`IsQuestRelated` branch + `UseInventorySlotMaxCapacity` gating. Exact blocks in T05-01 closer pattern; **not run**.

---

## T05-03 — loot_container/stash/item vs purse £45 activation — **REWRITE** parts

**PARTIAL-DIVERGENT:** shipped values faithful (£45 / 0.3s / 1.0s all traced); pick mechanism, stash uses, and hold-prompt semantics diverge or unverified.

Shipped evidence:

- `DT_LootInfo_Minor.json` Purse row: `Value=45`, `TimeTakenToSteal=0.3`, tag `Loot.Minor.Purse`; purse BP binds it (`BP_LootActor_Minor_Purse.json` `LootRowHandle→DT_LootInfo_Minor/Purse`, no duration field — worker).
- `BP_LootActor_Base.json` CDO: no interact-duration field (pickup audio + suspicious GE only); `StartInteract` is native `TATLootActor` semantics (worker).
- `BP_LootBagActor.json` CDO: `_interactDurationRange{min:1.0,max:3.0}`, `_minInteractDuration=1.0` — **bag actor only**, NOT purse/container (lead grep `" _minInteractDuration": 1.0`).
- Live proof `docs/loop/dump2/SUMMARY.md:53-54`, `REPORT.md:61,96` (D2E48/D2E50): `[F] [HOLD] TAKE PURSE` @131.7/134.1 cm → counter `0 → £45`. The "2 s hold" is the driver holding F for 2 s (over-hold), **not** an authored requirement; authored candidate is 0.3 s.
- 57-stash claim true: marker count over generated `.tatlevel.json` = 57; `containers.json` kind `stash`, bucket `""`, slots `[]` (worker).

Port/live evidence:

- Containers: one-shot instant open `loot_container.gd:9-14` matches producer claim (`containers.json open_interact:null` — worker).
- Purse path: `loot_actors.json` minor bucket len 20, Purse ×4 (weight-by-duplication preserved); actor value 45.
- Hold timing: `loot_item.gd` maps `TimeTakenToSteal→get_interact_hold_seconds()`; `thief_character.gd` gates hold when >0.05 s. So live Purse = 0.3 s hold — consistent with shipped row.
- Stash deposit: `loot_stash.gd:83-124` deposit-all, quest items kept (`:115-118`).

**Divergences:**

1. **PICK (invented):** `loot_container.gd:166-175,888` deterministic position-hash `bucket_index` (no RNG anywhere in loot path), delegated by `mission_controller.gd`. Shipped pick is native `TATContainerSpawnerComponent` (unextracted); distribution preserved, per-instance outcome + repeatability invented. NEEDS-GHIDRA.
2. **STASH USES (invented):** `loot_stash.gd:10,64-68` "one-use port policy; no uses count authored", default 1; `containers.json stash_uses:1, one_use:true` is producer-invented. Shipped ThinWall CDO has no uses field. Per owner rule this is unproven shipped behaviour mislabelled as policy → RE gap, not a decision. (Shipped `PromptStashUsesRemaining` implies count UI exists; `DisappearTimeline` hints single-use visual, semantics unproven.)
3. **HOLD PROMPT:** shipped ordinary minor Purse shows `[HOLD] TAKE`; live `[HOLD]` text gated on `requires_hold_take` flag (`loot_item.gd`), not on authored steal-time — timing holds (0.3 s) even when prompt reads tap-Steal. Container spawns force flag false. Prompt/timing mismatch vs shipped.

**Named closer:** Ghidra decompile of `TATLootActor::StartInteract` (hold-progress vs steal-time), `TATContainerSpawnerComponent` bucket pick, `TATLootStashInteractable` use-count; plus a live graded-hold re-run (0.3 s vs 1.0 s vs 2.0 s release threshold) and double-deposit stash probe — second agent owns live runs; **not verified here**.

**Wave-2 (cycle5-w2-t05, 2026-12-12):** stash one-use relabelled
STILL_UNVERIFIED RE gap in `loot_stash.gd` header (was "port policy"; closer:
native use-count dump). Pick/hash + hold-prompt divergences unchanged here
(bucket pick is native `TATContainerSpawnerComponent`, still unextracted;
no runtime change made — doing so would invent semantics).

---

## T05-04 — `lockpick_table.gd` + `DA_LockpickMinigameVariations` — **REWRITE**

**PARTIAL-DIVERGENT.** Producer faithful; live HUD path honours multi-track but uses unverified variation selection + opposite difficulty offset vs facade; facade truncates `tracks[0]`; jam Lv5–6 (80/160) invented vs shipped curve constant-extrapolation (40).

Shipped evidence:

- `DA_LockpickMinigameVariations.json:9` `Variations[]` = 24 entries, `DifficultyLevel` 0..5 ×4 each; tracks per variation: d0=1, d1=1, d2=2, d3=2, d4=3, d5=3 → 48 tracks. Per-track: `durationSeconds/TrackArcAngle/DefaultSectionType=Jammable/DefinedSections[2×Breakable{Start,End}]`. d0: 3.0 s/80°; d1: 1.8/70; d2: 2.0/100; d3: 1.2/120+160; d4: 1.6/170, 1.6/190, 1.3/220; d5: 1.6/200, 1.6/220, 1.3/240. No pins field.
- `CT_LockpickDamage.json:10-32` `DamageByLockLevel` keys 1:5.0, 2:10.0, 3:20.0, 4:40.0; `DefaultValue=3.4e38`; Pre/PostInfinityExtrap=Constant → curve eval at 5/6 = **40** (not 80/160), at 0 = 5.
- `GA_Lockpick.json` CDO: `DistanceBeforeCancel=200.0`, `EarlyUnlockThresholdSeconds=0.1`, `JamDamageDelay=0.5`. Funcs incl. `DealJamDamage` (uses `GetLockpickMinigameVariation` struct + `EvaluateDamageAtLevel`), `OnNewTrackStarted/OnTrackReachedEnd/OnAllTracksReachedEnd` = sequential multi-track shipped rule. Selection bytecode absent from dump → `STILL_UNVERIFIED`.

Producer/generated: `tools/parse_interactables.py` emits all 24/48 grouped by `DifficultyLevel` string; generated `interactables.json` keys `"0"…"5"` — matches shipped. `jam_damage_by_lock_level` 1–4 only, `distance_before_cancel=200.0` — matches. Producer drops `OverrideInteractedSectionDurationSeconds/InteractedSectionDurationSeconds` (inert: all `Override=false`).

Port consumption:

- `lockpick_table.gd:16` fallback `{1:5,2:10,3:20,4:40,5:80,6:160}` (80/160 admitted inference `:11-15`); `:74-78` JSON wins, else fallback clamp 1–6.
- `:81-91 minigame_variation` lvl clamp 1–6 → `str(lvl-1)`, `posmod(variant_index)`; `:94-101 minigame_track` returns **`tracks[0]` only**.
- Live path bypasses facade: `hud.gd` reads JSON directly, `_pick_lockpick_tracks` returns **full** tracks array, sequences `track_idx+1` (multi-track OK). Facade wrappers in `swinging_door.gd` / `loot_container.gd` feed only `get_track_duration` + tests — no gameplay caller.

**Divergences:**

1. `tracks[0]` truncation (facade, `lockpick_table.gd:98`) drops tracks[1..2] for diff 2–5; `get_track_duration` wrong for multi-track. Live HUD unaffected.
2. Difficulty off-by-one split: facade `lvl→lvl-1` (`lockpick_table.gd:85`) vs HUD `lvl→lvl` clamp 0–5. One path is off-by-one vs shipped `GetLockpickMinigameVariationForComplexityLevel` (`GA_Lockpick`).
3. Variation selection ×3 unproven: facade `posmod(index)` (door=0/container=`spawn_index`); HUD `Time.get_ticks_msec()/100 % size`. Neither proven = shipped selector (likely native random; `STILL_UNVERIFIED`).
4. Jam Lv5/6=80/160 invented doubling contradicts CT constant extrapolation=40; reachable via container/HUD (lvl5→80), unreachable via door (cap 4). `test_jam_damage.gd` asserts the invented values.

**Named closer:** native RE (Ghidra/exe) of `TATLockpickMinigameVariationDataAsset::GetLockpickMinigameVariationForComplexityLevel` + `GA_Lockpick::DealJamDamage` — resolves selector RNG, level→difficulty offset, and curve-eval argument in one pass. **Not run.**

---

## T05-05 — `swinging_door.gd` vs BP fields — **KEEP** core (swing native-only)

Line count: `wc -l` = **1252** (`game/src/interact/swinging_door.gd`, lead `wc`); brief's 1104 is stale. Markers: `STILL_UNVERIFIED`×1 (`:791`), `PORT_DECISION`×0, `INVENTED`×0 (worker grep).

Port constants (`swinging_door.gd:29-47,57,66,80`): `OPEN_YAW_RAD=PI/2` (`:38`), `SWING_SEC=0.4` (`:40`), `BROKEN_SWING_MULTIPLIER=2.0` (`:47`), `SECONDARY_ANGLE_OFFSET_DEG=180.0` (`:66`), `OPENING_CREAK_M=5.0` (`:57`), `AUTHORED_CAN_BE_LOCKPICKED_DEFAULT=true` (`:80`), `OPEN_DISABLE_DEG`←`lockpick_table.gd:29`=70.0 (`:44`). Header `:29-36` claims native ctor immediates: `_closedAngle 0.0, _openFrontAngle -90.0, _openBackAngle +90.0, _swingDuration 0.4 (0x3ecccccd)`, broken ×2.0; `:58-60` ctor `0x14502e8e8` `_secondaryAngleOffset=180 @+0x4a4, _swingAxis=3 @+0x4c8`.

Shipped BP fields — `extracted/json/Gameplay/Interactables/Doors/BP_SwingingDoor.json` (51 objs, SuperStruct `TATSwingingDoor /Script/TAT`), CDO `Default__BP_SwingingDoor_C` (29 props): `_lockConfig={MaxLockLevel:4, LockedInteractStatusTag:Interaction.Status.Locked, UnlockedInteractStatusTag:Interaction.Status.Unlocked}` — **no** `MinLockLevel`, `CanBeLockpicked`, or `KeyTag` in CDO (delta-serialized ⇒ absent=inherit); `_overrideLockdownDirections=true`, lockdown dirs all `None`, `_open/_closeInteractAnimationTag=InteractAnimation.Instant`. **No** `_closedAngle/_openFrontAngle/_openBackAngle/_swingDuration/_secondaryAngleOffset/_minInteractDuration` anywhere in the dump (grep=0). `BP_SwingingDoor_DoubleBase.json` CDO adds no `_lockConfig` override (inherits). Native header confirms fields exist, not values: `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6181 ATATSwingingDoor`, `:6213-6217 _openFrontAngle@0x049C, _openBackAngle@0x04A0, _secondaryAngleOffset@0x04A4, _swingDuration@0x04A8, _brokenSwingSpeedMultiplier@0x04AC`; `FTATLockConfig :1524-1526` Min/MaxLockLevel, CanBeLockpicked. `_minInteractDuration` is **not** a door field — it's `ATATLootActorBase TAT.hpp:5372`; port correctly has none.

Generated check: `game/data/generated/gameplay/interactables.json` doors = `{source:BP_SwingingDoor.json, max_lock_level:4, shake_timeline_s:0.75, open_duration_s:null, close_duration_s:null}`.

**Divergence:**

- 90° / `OPEN_YAW_RAD` vs BP: **no BP field** — value rests solely on Tier-2 ctor-RE claim (`swinging_door.gd:31-34`); `appendix_native_door` file not in repo at HEAD (deleted by cleanup commit `b5ee979c`; only cited at `lockpick_table.gd:6` + `swinging_door.gd:29`). Dormant 88°/0.35 s refuted/deleted (`lockpick_table.gd:5-6`) — consistent.
- `SWING_SEC 0.4` vs BP: **no BP field** (`open_duration_s:null` generated); same ctor-RE provenance.
- `BROKEN ×2.0`, `SECONDARY 180°`: field exists in native header, value ctor-RE only, no BP field.
- `MaxLockLevel 4`: port `FALLBACK_MAX_LOCK_LEVEL=4` (`lockpick_table.gd:25`) = CDO **exact**; but cap-as-level/band-floor mapping is port logic (`lockpick_table.gd:18-24`, `swinging_door.gd configure`).
- `CanBeLockpicked` default `true`: CDO absent; justified by delta-serializer + FTUE explicit-false evidence — inferred, not CDO-read.
- `OPEN_DISABLE_DEG 70°`: no shipped counterpart found in BP/header — port-only constant, **unverified**.
- `_minInteractDuration`: n/a on door (loot-base field) — no divergence; brief premise wrong class.

Consumers: `mission_controller.gd:18` preload, `:6155 _spawn_swinging_doors` per-pivot spawn, `:6228` exit door — confirms `lockpick_table.gd:4-5` claim. Tests pinning 90°: `game/tests/probe_p1_doors.gd:323`; lock suites `test_w10_locks.gd`, `test_w9p2_locks.gd` (+~20 referencing files, worker). Execution: **not verified**.

**Named closer:** `STILL_UNVERIFIED` relock floor-vs-cap (`swinging_door.gd:791-796`) → TatDump relock graph (EXECUTED W-2: no readable computation; native toggle leg owed). Swing values' closer: native ctor disasm (`0x14502e8e8`) — BP json can never close it. **Not run.**

---

## T05-06 — clue_item/npc_clue + wedge 365.7cm — **KEEP** port clue code (wedge = shipped-walker artifact)

**Verdict: SHIPPED-WALKER ARTIFACT, not a port clue bug.** The 365.7 cm wedge is the dump2 external servo (xdotool keys + ControlRotation writes) pressing `W` into a wall/door at poly 9; the shipped game's own path-following component never ran it.

Dump2 walker evidence:

- `docs/loop/dump2/REPORT.md:247-254` (D2E109–111): poly-hop advances 0→1→3→9 of 22, wedges **365.7 cm** from poly 9 (wall/door), 160-step budget exhausted, `final_dist=1814.8 cm`; "needs real collision-aware following, not feedback probing"; door aim found no door <900 cm.
- `tools/re/offline_dump/dump2/live_actors.py:1276-1350` (worker): poly-hop aims at next poly **centroid**, entry <180 cm (comment says 90), stall≥3 → blind `a`/`d` 0.25 s probes, door `f` only if nearest `Door`-class actor <900 cm, else `W` 0.35 s/loop. No collision query exists ("no collision queries available").
- Same failure family: D2E55 closed-door entrance 580.4 cm, D2E61 "stalls after 3 waypoints (no obstacle avoidance beyond strafe)", D2E100 "alternating strafe still cannot pass doorways", D2E103 "local probing still insufficient", D2E104 door-aware aim never reached, D2E51-54 vault door `path_polys=0` interior island (`REPORT.md:67-95`).

Port clue code has no walker to wedge:

- `game/src/interact/clue_item.gd:106-152`: pure `Area3D.interact()` (facts/reader/noise); zero movement/nav code in all 209 lines.
- `game/src/quests/npc_clue_actor.gd:43-51`: stand-still, `velocity.x/z=0`, gravity+`move_and_slide` only — never pathfinds. The wedged pawn was the *player under xdotool*, not either file.

Port nav vs dump2 nav — real gaps that could wedge port AI on same geometry:

- Port AI consumers (guards/civilians) use Godot funnel following, not centroid hops: `nav_steering.gd:177 get_next_path_position()`; degraded mode holds ZERO on blocked ray (`:164-166,204-222`) instead of pressing in. Avoidance is off (`:151 avoidance_enabled=false`), no RVO/stuck recovery in `guard_ai.gd` (civilian only: 8 s timer `civilian_npc.gd:589-594`).
- Port runtime door links exist: `nav_runtime.gd:53-55,362-393` ±2.2 m links, enabled only >70° open (`:510-518`), plus baked-link binding ≤2.5 m / parallel≥0.90. But they cover only `swinging_doors`-group actors and **skip** any door whose snap >2.5 m (`nav_runtime.gd:370-381`) — sliding/vault doors get none.
- Generated port nav (`game/data/generated/nav/manifest.json`): OldManor 9,059 polys, **64 links** (60 bidir/4 one-way) (worker). Dump2 sidecars: `tlinks90` 1,487 + `old_manor.doorlinks.json` **225 links**/54 doors-with-polys on disk (see T05-07; REPORT `:268` 284/63 is stale), edges 18,538→20,852, components 765→733. Port-relevant gap = **door-state links for non-swinging / snap-skipped doors**, which would reproduce the wedge as a held/pressing guard at a closed door.

**Named closer:** (1) Dump2 lane: identify poly-9 obstacle actor from `doorlinks.json`, rerun D2E109 route with merged edges + collision-aware follower (not key probes) — second agent owns live runs. (2) Port `parse_nav`/T09 lane: fold doorlinks into producer, extend `register_swinging_doors()` to vault/sliding doors, add guard stuck-recovery parity with `civilian_npc.gd:589`.

---

## T05-07 — vault_door + interior island — **REWRITE** (port nav never consumes doorlinks)

**DIVERGENT — vault island reproduced by omission.** `CanBeLockpicked=false` TRUE (instance-level).

Dump2 evidence (stale numbers reconciled):

- `docs/loop/dump2/SUMMARY.md:89`: vault door `path_polys=0` (interior island) — pre-fix live A*.
- `docs/loop/dump2/REPORT.md:266-272`: `nav_doorlinks doors=178 with_polys=63 links=284`, graph 18,538→20,852 edges, components 765→733.
- Current `/tmp/opencode/dump2/nav/old_manor.doorlinks.json`: `doors=178, doors_with_polys=54, links=225` (**not** 63/284 — REPORT predates fix; matches T05-06 worker count), head `[[63,525],[63,771],[122,127]…]`, params `radius 400 cm / dz 250 cm / link 900 cm`. Vaults duplicated as Sliding+StartsOpen: 3 sites × polys `1/7/5`.
- `286a09ad` (`nav_doorlinks.py`, `live_actors.py`): UE`(x,y,z)`→Recast`(x,z,-y)` frame fix (115/178 wrong-frame, vault `polys=0` artifact) + offmesh stride 30→32 B; residual verbatim: *"vaultA island unreachable without door-open state. No links fabricated."*

Port evidence:

- Generated asset exists but authored-only: `game/data/generated/nav/{old_manor.nav.bin,old_manor.pairs.json,manifest.json}` — OldManor `9,059 polys / 17,643 verts / 64 links (60 bidir, 4 one-way) / 216 raw offmesh`. **No** `*.doorlinks.*` asset anywhere in repo.
- `tools/parse_nav.py:305-325,515-547` collects authored offmesh only; grep `doorlink` in `tools/parse_*.py` = 0 hits.
- `game/src/ai/nav_runtime.gd:129-234` `setup()` loads manifest+`.nav.bin` only; `:211-230` creates always-enabled `NavigationLink3D` per authored offmesh link.
- `nav_runtime.gd:283-408 register_swinging_doors()` — group `swinging_doors` only (`:295-296` skips nodes lacking `open_angle_deg`), toggle `>70°` (`:510-518`), baked-link binding ≤2.5 m. Sole caller `mission_controller.gd:1537`.
- Vault excluded: `vault_door.gd:180-183` joins `devices`+`interactables` only, no `open_angle_deg`; spawned separately `device_layer.gd:423-424`. `level_loader.gd`: zero doorlink handling.
- Computed (worker): nearest authored offmesh-pair midpoint to each OldManor vault = **16.8 / 23.5 / 25.5 m** — none crosses a vault threshold, none bindable.

**Divergence — island in port? YES (inferred, no run this lane).** Same 9,059 authored polys + 64 always-on offmesh links + swinging-only doorlinks ⇒ no link bridges any vault aperture; interior stays unreachable to A* closed *and* open, matching shipped closed-door navmesh. Dump2's 225 synthetic poly-links are offline-RE only, never ported.

Shipped lock field: CDO `BP_VaultDoor_Sliding.json`: 0× `CanBeLockpicked/_lockConfig/KeyTag` (inherited, unserialized). Instance records `game/data/generated/gameplay/devices_runtime.json`: all 12 vault records `CanBeLockpicked=false` (OldManor MinLockLevel 3 on `_0` only, KeyTags VaultA/B/C sparse/`None`). `lockpick_table.gd:22-24` claim accurate at instance level.

**Named closer:** fix-lane — add `register_vault_doors()` to `nav_runtime.gd` (snap ±aperture endpoints, gate on `is_open/open_fraction()`), plus headless A* probe: exterior→interior `path_polys=0` closed / `>0` open at all 3 OldManor sites; fix stale REPORT 63/284→54/225 in same lane. Probe execution: **not verified**.

---

## T05-08 — escape_gate / ladder_truck / world_pickup / street_car — **KEEP** mostly (2 invented shells)

### 1. `escape_gate.gd` (398) — authored core, invented re-arm/spectate shell. No `PORT_DECISION`; 1 `STILL_UNVERIFIED`.

- Evidence: `FALLBACK_OPEN_DURATION_SEC=240` (`:30`), `can_be_used_multiple_times=true` (`:72`) ↔ `BP_EscapePoint.json` CDO `_escapeOpenDuration:240.0, _canBeUsedMultipleTimes:true`; SummonBox extent `(350,350,150)` offset `(0,350,150)` (`:48-49`); slab `PORTAL_SIZE=(1.8407,2.3868)` (`:39`) ↔ NavCollision `BoxExtent(92.07361,12.25,119.341095)`; colours `7EFF9B/C651FF` (`:53-54`), Door_Light violet 30 lm/4.5 m (`:59-61`) ↔ BP `OpenColor/ClosedColor/Door_Light`.
- Conditions authored-ish: dormant→`activate()`; `_on_body_entered` requires player+`playing`+`PHASE_ENDGAME`+`are_all_objectives_complete()` (`:384-398`). Instant entry, no dwell (`:380-383` admits native `_summonDuration/_summonState` unrecoverable).
- **Divergence (invented):** R10 `expire()`→re-arm→`collapse()` terminal cycle (`:226-306`) — BP shows one 240 s open, no re-arm/collapse contract; co-op spectate roster (`:345-349`) `STILL_UNVERIFIED`.
- Consumers/tests (`mission_controller._spawn_escape` etc.): worker inventory; execution **not verified**.
- **Closer:** TatDump/native `BP_EscapePoint` summon trigger body + spectate graph.

### 2. `ladder_truck.gd` (281) — authored; no climb invented. No markers.

- Evidence: prompt `PULL SWITCH` (`:45,123`) ↔ BP `TurnOnPrompt=TurnOffPrompt="Pull Switch"` (`BP_LadderTruckA.json`, toggle); `TIMELINE_DURATION_S=5.0` smoothstep Extension 0→1 (`:46-50,226-229`), WheelRot keys (`:52-59`), Wwise Play/Stop loop (`:62-64`) ↔ timeline/curves; `EXTENSION_DEFAULT_M=5.0` (`:66`) ↔ CDO `LadderExtension:500.0`; per-instance 580/400 cm cited (`:11-13`).
- **Divergence:** explicitly "no climb volume is invented" (`:29-31`) — Top visual rides Bottom→Top axis only (`:248-281`), wheel spin meta-only (`:36-39`). Port scaffolding: 1.1 m sphere @+0.9 m, interact point +1.4 m — not BP fields.
- Consumers (`mission_controller._add_guildhall_ladder_trucks`, C_1 5.8 m/C_3 4.0 m): worker inventory. Signal `ladder_toggled` zero listeners.
- **Closer:** none for climb (shipped never climbs in KF15/16); only wheel-spin axis from static dump.

### 3. `world_pickup.gd` (295) — split: health authored, ammo/throwable amounts invented/approximated. 1 `STILL_UNVERIFIED`, no `PORT_DECISION`.

- Evidence: health `+0.33×maxHP` (`:227-230`), 1.0 s hold (`:165-166`) ↔ `BP_Health_Pickup.json InteractDuration:1.0` + `GE_HealthPickup.json`; trigger sphere 0.35 m (`:77-79`) citing authored 35 cm InteractionSphereTrigger; ammo full-refusal vs authored maxima slithersap 4/smoke 1/grapple 4 (`:41-49,209-213`).
- **Divergence (invented):** ammo refill = "every tool to max +1 bottle" (`:25-40,214-221`) — `STILL_UNVERIFIED`, `BP_AmmoRefill` serializes no amounts; throwable `+1 bottle`/physical carry via `pickup_prop` not in `BP_ToolPickupBase`; prompts "Take Bottle/Refill Tools/Use Health Pack" admitted port copy, no authored rows (`:144-155`).
- **Closer:** TatDump/native `BP_AmmoRefill_Pickup` refill graph + `BP_ToolPickupBase` charge amounts.

### 4. `street_car.gd` (262) — authored; car never moves, no chance roll. `APPROX_CURVE` + 1 UNVERIFIED (manual off).

- Evidence: prompt `INTERACT` (`:118`) ↔ `BP_Automobile_AlarmBase TurnOnPrompt=PromptInteract`; `ALARM_DURATION_S=10, ALARM_LOOP_S=2, FLASH 50 lm FFD7A6` (`:36-39`), Flash keys 0/0.2/1.0/1.1 (`:45-50`), horn `Play_Obj_Vehicle_Car_Horn_OneOff`, StimTag `AI.Stim.Hearing.CarAlarm` 50 m (`:42-43,149`) ↔ CDO `AlarmDuration:10.0, LightIntensity:50.0, StimTag, Horn SFX`, `_maxHealth:5000` breakable (`:222-228`).
- **Divergence:** deterministic p=1.0 — "no Chance field in 7 variants" (`:21-25`), refuting old 1/26; cubic curve sampled linearly `APPROX_CURVE` visual-only (`:27-32`); `stop_alarm()` manual-off UNVERIFIED, no TurnOffPrompt (`:231-233`); damage hook zero callers (`:224-225`). No locomotion/mechanic beyond alarm flash+horn.
- **Closer:** damage-lane wiring for `on_damage_taken`; native cubic curve if visual fidelity required.

---

## T05-09 — thrown_bottle / slip_puddle / toggleable_lantern — **REWRITE** parts

Markers: none of the 3 files contain `STILL_UNVERIFIED|PORT_DECISION|INVENTED_IN_PORT` (grep 0 hits each — worker). All inventions below are therefore *unmarked*.

### 1. `thrown_bottle.gd` (113) — core numbers shipped, arc/hearing/VFX divergent

- Shipped: `GA_HoldThrowable` CDO `MaxSpeed=2300, ArcParam=0.9, ThrowOrigin(0,30,-30)`; `BP_Throwable_Bottle1_Projectile` CDO `{Stim=AI.Stim.Hearing.ProjectileImpact.Heavy, DamageAmount=1.0×CT_Prop_Throwables.Light, ImpactParticles=NS_Hit_GlassBottle, ImpactDecal=M_Puddle_Wine, HitSound=Play_Impact_Glass_Bottle}`; PMC serialized only `{Bounciness:0, Friction:100}` (base `0.1`); `DT_HearingStimProperties{ProjectileImpact: MaxRange1500, Light, Investigate.Short, 25/50; _Heavy: 1500, Heavy, Long}`; `CT.Light=5.0, Heavy=30.0`.
- Port: `THROW_SPEED 23.0` (`:15`), `IMPACT_NOISE 15.0` (`:16`), bounce/friction (`:37-40`), damage `5.0` (`:106-108`) — all match above. But flat `dir*23` (`:71`) ignores `ArcParam 0.9`/hold-release arc; MaxSpeed treated as launch speed. Noise tag `"bottle"` (`:110`), not shipped `.Heavy` tag → Light/Short vs Heavy/Long behaviour if mapped. No particles/decal/sound (admitted `:101-103`).
- Unmarked inventions: `mass=0.4` (`:34`), sphere `r=0.07` (`:43`), 6 s silent expiry (`:60,81-87`), default gravity/damping (no shipped `InitialSpeed/GravityScale` to match).
- Consumers: `thief_character.gd:5232 _throw_bottle`, `:5315 _throw_carried_bottle` (both flat camera-fwd).
- **Closer:** apply GA arc curve; emit Heavy stim; spawn `NS_Hit_GlassBottle` / `M_Puddle_Wine` / hit sound.

### 2. `slip_puddle.gd` (378) — closest on numbers; 1 unresolved shipped conflict + admitted skips

- Shipped: `BP_MagicSlime_ExplodingProjectile` CDO `{Puddle Radius200, InhibitableActorSearchRadius150, ExplosionDelay0, MinExplosionVelocity500}`; `BP_MagicSlime_Inhibitor` CDO `{InitialLifeSpan30}`; `BP_MagicSlime_PuddleCluster` CDO `{Puddle Damage Per Overlap5, PuddleColor(0.6035,0.0943,0.8177), AllChars 25-500 cm/s→5-25/s, NPCsOnly 0-350→5/s+GE_Knockdown@2.0 s (enter1.0, 0.75-1.0/s), Player→GE_Slippery_Player (AutoRemoveOnLeave), HealthUpdates2/s, AngleLoss2/3/4, Weather(HeavyRain)5/s, LandedEvents+PreventFallDamage=true, SetByCaller.Duration=5.0×2}`; `GA_MagicSlime_GuardKnockdown{SlipDuration10}`; `GE_Knockdown{Duration10, Speed×0.1}`; `GE_Slippery_Player{Speed×1.6, Friction×0, Braking×0}`.
- Port matches: radius `2.0` (`:20`), life `30` (`:21,25`), inhibitor `1.5` (`:24`), colour (`:22`), damage/bands (`:343-375`), interval `2.0` (`:32`), speed `×1.6` (`:34`) (+jump-off `:238-241`).
- **Divergences:** **duration conflict** — port keeps `10.0` (`:26-30`, GA/GE) vs cluster static-list `SetByCaller 5.0` (native cluster TERMINAL); friction/braking `×0` skipped (no seam, `:176-177,209-210`); angle/weather health decay skipped (`:178,376-378`); `HauntstableBlockSenses` GE, landed/fall-damage legs absent; decal emission `0.7`/alpha `0.8` invented (`:135-139`); entered-chance curve flattened to deterministic 2 s re-arm (`:358-364`).
- Consumers: `slithersap_projectile.gd:134-140 _detonate→setup(...)`, `goo_pipe.gd:428-435 _spawn_puddle→setup(...)`.
- **Closer:** dump native cluster application vertex to resolve 10 s-vs-5 s; add thief friction/braking seam; implement angle/weather decay.

### 3. `toggleable_lantern.gd` (292) — numbers verified; transform/glass/moonlight divergent; fairy seam inert

- Shipped: `BP_ToggleableLanternA` CDO `{LightIntensity5, LightColor FFC277(1,0.539479,0.184475), Attenuation450, OuterCone80, Volumetric0, EmissiveStrength6, EmisColor FFD08E, LampCastShadow false, EmisScale(0.4,0.4,0.75), EmisTranslation(0,0,70), LightTranslation(0,0,5), On/OffSound=Play_Prop_Gaslamp_Interact_On/Off, MoonlightMultiply0.6+Transform, Breakable+AbilitySystem comps}`; `MI_LanternGuardGlass_Yellow{EmissiveStrength5.0}`; `ST_Interactables{PromptTurnOn="Turn On", PromptTurnOff="Turn Off"}`.
- Port matches exactly: consts (`:48-55`), prompts (`:274-283`), toggle `interact()` (`:248-250`), SFX edge (`:257-268`). Light energy via `light_energy_for_intensity(5.0)` (`:173`) — UE→Godot unit conversion, inherent approx.
- **Divergences:** flame `scale(0.4,0.75,0.4)`/offset 0.29 m (`:59-60,154,171`) vs CDO `(0.4,0.4,0.75)`/70 cm — axis-remap plausible, height mismatch unexplained; glass tint `(1,0.5117,0)` (`:57`) claimed `EmissiveTintB` — **absent in MI dump** (only `EmissiveStrength5.0` found), and port drives glass at BP `6.0` (`:206`) not MI `5.0`; `Moonlight×0.6` ignored; no Breakable/ability path; flame = static emissive sphere, Niagara HL-1 admitted (`:36-38`).
- Fairy seam: `pickpocket_fairy.gd:134-141 _arrive→_find_toggleable_by_fairy()` walks mark→parents for meta/prop (`:243-254`), header `:15-19` + `:246` "NO port actor sets that flag… Absent everywhere today" — grep confirms **zero setters**; lantern (compatible `interact(who)` `:248`) never sets it, and CDO shows no `_toggleableByFairy` field → switching stays player-only.
- **Closer:** verify PeripheryA instance transform + MI tint param name; decide fairy opt-in from shipped `ATATPowerSource` placements.

---

## T05-10 — `BP_PhysicalCloth` + `SKM_TarpA/B/C` — **PORT-MISSING** (cloth only)

**PORT-MISSING (producer spec) for `BP_PhysicalCloth` only. `SKM_TarpA/B/C` + `SK_Tarp*` proven CONSUMED-VIA-OTHER-PATH, not missing.**

Evidence (verbatim counts, worker):

- `docs/loop/dump2/static_gaps.json:12-17`: `"/Game/ClothSimulation/BP_PhysicalCloth"`, `REAL-CONTENT-UNEXTRACTED`, `"TatDump OK exports=7 (SCS SkeletalMeshComponent TarpMesh -> SKM_TarpA, TickInterval 0.04)"`, `"Tables roots skip ClothSimulation/ Exporter.cs:187"`, `game/src:0 hits`.
- `docs/loop/dump2/missing107.md:11-17`: BP=`REAL-CONTENT-UNEXTRACTED`; `SK_TarpA/B/C`=CONSUMED (skeleton rides in `SKM_Tarp*.glb` skin, `Exporter.cs:636`); `SKM_TarpA/B/C`=CONSUMED (mesh exported, `Exporter.cs:621`, `TatDump OK exports=4 incl ChaosClothConfig`).
- `docs/loop/dump2/SUMMARY.md:28-33`: `census: total=12560 dumped=12453 missing=107`, `2 real content: BP_PhysicalCloth, C_Ranking_EscapeOrderBonus`; `Makefile:64 dumps only --filter 'Destructibles/'`; `single-asset TatDump export succeeds for every probed item (76 files)`.
- `extracted/census.json`: all 7 ClothSimulation pkgs (`BP_PhysicalCloth, SK_TarpA/B/C, SKM_TarpA/B/C`), `is_test=false`. `find extracted -iname '*PhysicalCloth*'`=0; `extracted/json/**/ClothSimulation/` absent.
- Shipped meshes present: `extracted/assets/TAT/Content/ClothSimulation/SKM_Tarp{A,B,C}.glb` + `extracted/assets/ClothSimulation/SKM_Tarp*.materials.json`; imported under `game/.godot/imported/SKM_Tarp*.glb-*.scn`.
- Consumers: `grep game/src PhysicalCloth|Cloth|Tarp|ChaosCloth|SKM_Tarp` = **0**. Level placements (107 `.tatlevel.json` scanned): `BP_PhysicalCloth_C`=**12, all in `levels/Menus/MainMenu/BeautifulCorner_Startscreen_P.tatlevel.json`**; `SKM_Tarp` in levels=**0**; substitute `SM_Tarp*` statics=**225 in 15 files**; `mesh_materials.json` has `SKM_TarpA/B/C` entries.
- Root cause: `tools/tat-extract/Exporter.cs:184-210,217-241` `Tables()` deliberate skip `"skip ClothSimulation/ 7 packages, cloth assets only"`; `Makefile:64` blanket json only `--filter 'Destructibles/'`, `Makefile:85` `tables` stage never queues it.

**Divergence:** 12 main-menu-background cloth actors spawn with no Chaos/verlet cloth sim in Godot (frozen/absent vs shipped `TickInterval 0.04`, SCS `TarpMesh→SKM_TarpA`); per-instance A/B/C mesh override is **UNVERIFIED** (tatlevel carries only class+transform). Missions visually unaffected — they use `SM_Tarp*` statics. **Not a proven-delete case** (shipped BP + placements + TatDump OK).

**Named closer (report only, do not run here):**

```bash
# 1) Dump (pattern tools/re/offline_dump/laneA/batch_export.sh:13-25), or
$(EX) json --overwrite --usmap '$(USMAP)' --fail-on-error --filter 'ClothSimulation/'   # Makefile:64 analog
# 2) Producer: parse ChaosClothConfig + SCS -> game/data/generated/cloth_simulation.json
# 3) Consumer in level_loader.gd / main-menu spawning SKM_Tarp*.glb with cloth sim
#    for BP_PhysicalCloth_C actors; regression = 12 menu actors simulated,
#    0 change to 225 SM_Tarp* placements.
```

---

## Counts & cross-lane divergences (top)

- Lanes: 10. Verdicts: KEEP 4 · REWRITE 4 · PORT-MISSING 1 (T05-10 cloth) · KEEP-with-invented-shell 1 (T05-08). Files audited in `game/src/interact/`+`player/pickpocket_fairy.gd`: 15 files, 6,254 lines by lead `wc` (`swinging_door` 1,252 not 1,104 — brief stale; `loot_container` 983; `loot_inventory` 745; `loot_item` 424; `escape_gate` 398; `slip_puddle` 378; `pickpocket_fairy` 309; `world_pickup` 295; `toggleable_lantern` 292; `ladder_truck` 281; `street_car` 262; `loot_stash` 212; `clue_item` 209; `thrown_bottle` 113; `lockpick_table` 101).
- Top divergences:
  1. **N1 percent-vs-weight unproven** (`pickpocket_fairy.gd:187-189,215-216`); native candidate `0x1450952f0` unread; port VA citation wrong (`0x1481bec68`=`IsLargeCarry`, true `0x1481bf868`).
  2. **N7 quest-charges-cap unproven** (`loot_inventory.gd:100-110` labelled fallback; `parse_settings.py:397` hardcode; flips suite 298 + `test_w7s…` pins if native exempts).
  3. **Vault nav island reproduced by omission** (port 64 authored links, 0 doorlinks consumed; dump2 sidecar 225 links web/54 doors vs REPORT stale 284/63; nearest authored link 16.8–25.5 m from vaults).
  4. **Lockpick:** facade `tracks[0]` truncation + facade↔HUD off-by-one + ×3 unproven selectors + jam 80/160 invented vs shipped constant 40.
  5. **Invented loot picks/uses:** deterministic hash pick (`loot_container.gd:166-175`), stash 1-use policy (`loot_stash.gd:10`) — both mislabelled-policy RE gaps per owner rule.
  6. **Cloth:** real gap #1 is `BP_PhysicalCloth` only (12 menu actors); `SKM_Tarp*` missing-claim is **proven-delete** (meshes consumed, `.glb` imported).

## What was NOT run (not verified)

No Godot, Ghidra, game, `drive.sh`, Exporter, or TatDump execution by T05 this wave. r2 full-analysis (`aaa`/`axt` over whole exe) timed out (see T05-01); targeted `pd`/`px` + raw pointer scans quoted verbatim above. All test-pass claims inherited from workers' static reads are **not verified** until Wave-2 gate rerun.

---

## Wave-2 (cycle5-w2-t05, 2026-12-12)

- **T05-01/N1 CORRECTION (supersedes the RESOLVED entry below in stack
  order):** the `_pick_loot_type()` relative-weight walk is a labelled
  port fallback, NOT proven native semantics. Coordinator Ghidra batch
  (`/tmp/tat-re-logs/n1_loot.txt` + `n1_native.txt`): exec stubs
  @0x144f46920/@0x144f46ad0 -> FUN_144f38f20, and FUN_144f38f20 is the
  pickup-apply/commit path, NOT the random roll; the
  `GetRandomLootItem` roll body @0x1450952f0 candidate is still
  unrecovered. `pickpocket_fairy.gd` comments corrected accordingly
  (string VA 0x1481bf868; 0x1481bec68 = IsLargeCarry; roll unchanged).
  The earlier "RESOLVED @0x145079700" claim and its Python-probe
  `PROBE_PASS P(minor|both)=0.1449` measured only the port fallback's
  own arithmetic — they do not prove shipped semantics.
- **T05-04 lockpick (behaviour, supersedes the label-only note above):**
  Ghidra (this lane, DoorProject `-noanalysis`, args space-separated):
  `GetLockpickMinigameVariationForComplexityLevel` exec @0x145093fb0
  (string VA 0x1481bd0b0, TAT.hpp:10713) linearly scans Variations and
  returns the FIRST entry with DifficultyLevel == complexityLevel —
  identity offset, first-match, no rotation. Verified against extracted
  `DA_LockpickMinigameVariations.json` (24 variations, difficulty 0..5 x4,
  tracks 1/1/2/2/3/3) + `CT_LockpickDamage.json` (keys 1..4 = 5/10/20/40,
  RCCE_Constant: eval(0)=5, eval(5/6)=40). `lockpick_table.gd`: facade
  now identity + first-match (variant_index ignored), singular
  `minigame_track_for_level` deleted for whole-array
  `minigame_tracks_for_level`, jam fallback 80/160 -> 40. HUD delegates
  to the facade (time-rotation pick deleted); door/container
  `get_track_duration()` sums all tracks (was first-track only).
- **T05-03 bucket/stash (behaviour, supersedes the label-only note
  above):** position-hash `bucket_index` deleted in `loot_container.gd`
  (+ mission_controller parity assert deleted with it): uniform RNG draw
  over the authored bucket class list (duplicates = designer weight);
  native TATContainerSpawnerComponent pick STILL_UNVERIFIED, closer =
  native spawner dump. Stash uses bind only to shipped fields: extracted
  ThinWall CDO carries no uses/count field, producer
  `stash_uses`/`uses_per_stash`/`one_use` fields are inventions and are
  no longer read; unbound sentinel -1 (multi-use, never decrements),
  bound explicit counts honoured; `uses_remaining_text(<0)` renders "".
  Fresh probe `game/tests/probe_wave2_t05.{gd,tscn}`: **25 legs FAIL
  pre-fix** (`PROBE-FAIL 25 leg(s)` — identity, truncation, jam 80/160,
  HUD pick, bucket hash, stash one-use) -> **36 ok legs PASS post-fix**
  (`PROBE-PASS all legs`, exit 0; quoted from
  `/tmp/opencode/t05/probe_pre_scene.log` -> `probe_post_fmt.log`).
  gdstyle check exit 0 (761 pre-existing warnings, 0 errors); compile
  `scripts checked: 688, broken: 0`. `gdstyle fmt` applied to all
  touched files incl. two pre-existing line-length reflows in
  `swinging_door.gd`/`hud.gd` (whitespace-only) so the pre-commit gate
  passes. Existing suites/gates not re-run (owner rule:
  untrusted); stale pins expecting jam 80/160, hash picks, or 1-use
  stashes will need their own lanes.
- **Re-verified 2026-12-12 (post-restart):** `probe_wave2_t05.tscn`
  re-run headless on merged c1aeee13: `PROBE-PASS all legs`, exit 0
  (lockpick identity/first-match + jam 40, HUD delegation, bucket RNG
  19/20 distinct at fixed pos, stash uses_left=-1 multi-use). Import
  reused the main checkout `.godot` symlink; no local import ran.
- **T05-10 cloth producer+consumer (new commit on c1aeee13):** dumps
  copied into this tree's `extracted/json/ClothSimulation/` (gitignored).
  New `tools/parse_cloth_simulation.py` emits
  `game/data/generated/cloth_simulation.json` (`tat2.cloth_simulation/1`):
  BP_PhysicalCloth components (TarpMesh -> SKM_TarpA, TickInterval 0.04,
  TG_PostPhysics) + per-mesh ChaosClothConfig verbatim (A/B:
  CollisionThickness 0.0, SelfCollisionThickness 1.0,
  bUseGeodesicDistance false; C adds Density 35.0) /
  ChaosClothSharedSimConfig (MaxIterationCount 1), skeleton/bone/LOD
  metadata. Fresh Python probe: field equality vs dumps + 12
  BP_PhysicalCloth_C menu placements -- PASS. Consumer decision in
  `main_menu.gd`: main-menu placements ONLY (`_bind_menu_cloth_config()`
  after backdrop build); missions keep SM_Tarp* statics. No Godot cloth
  solver yet (Wave-3): tarps render frozen -- honest fallback, authored
  tick/iteration recorded for the future solver. gdstyle check on
  main_menu.gd: 39 warnings, pre-existing class, no new errors.
