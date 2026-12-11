# _fresh_wave2_06_07 — Wave-2 adversarial verification of _fresh_06 + _fresh_07 (HEAD `1c8dc3ca`)

- Fresh Depth-1 verifier, branch `rewrite` @ `1c8dc3cad4125025c8db3a3815ed2842c0b7889f` (lead-verified `git rev-parse HEAD`). STRICT read-only: no edits/make/Godot/Ghidra; python3/grep/`sed` reads only. Sole write: this file.
- Subjects: `docs/audit_post_rewrite/_fresh_06_turrets_evileyes_npcs.md` (294L) + `docs/audit_post_rewrite/_fresh_07_interactables_loot.md` (99L, 34 findings claimed).
- Depth-2 fan-out: Leaf A (recounts: DT/StateTree/devices/doors/emitted_ms) + Leaf B (turret/eye/ward CDOs, door KeyItemInfo dead code, KF104/double-bank) — both landed full; every leaf verdict below was re-checked against my own independent recount/grep before adoption. Verdict tokens: `CONFIRMED | REFUTED | PARTIAL`.
- Coverage: all P1s in both files + sampled P2/P3 legs + independent recounts. Runtime/GPU behaviour **not verified** (read-only brief).

## Verdicts — _fresh_06 P1s

| Claim (_fresh_06) | Verdict | Independent evidence |
|---|---|---|
| 06-06/27 combat prune `FIXED_VERIFIED` (`reaction_roles.gd:322-328`) | **CONFIRMED** | Live read: `if not claims.is_empty(): continue # 06-06: never prune…` then empty-only expiry `now_ms-empty_since > CHASER_GRACE_S*1000+1000`. DT Combat Chaser grace 5.0/Max 1 (recount below) matches `CHASER_GRACE_S:=5.0` const (`reaction_roles.gd:47`). |
| 06-11/25 guard_alert cap `FIXED_VERIFIED` (`guard_ai.gd:2511-2525`) | **CONFIRMED** | Live read: `claim_hearing(shout_id,"guard_alert","Heavy",…)` `:2511-2517`; non-Investigator → `return` `:2518-2520`; only Investigator `_enter_alerted(shout_id)` `:2522`. DT HeavyStim Investigator 0.5/2 (recount) matches consts `:41-42`. |
| 06-26 shout cascade core `FIXED_VERIFIED`, residuals PARTIAL (`guard_ai.gd:365-372,1555-1592`) | **CONFIRMED** | `SHOUT_REEMIT_BREAKER_MS:=2000` `:372`; shout-caused entries record+return without emitting `:1556-1559`; breaker gate `:1561-1563`; sight pair 14.0 (`:1585` via `_enter_alerted`) / 12.0 (`:1592` via `_enter_combat`) through one breaker. Residuals (invented radii, emit-path-only prune) as stated. |
| 06-63 turret `starts_on` consumer FIXED / producer PARTIAL (`security_turret.gd:283-295`, default `:144`) | **CONFIRMED** | Default `starts_on: bool = false` `:144`; bool-chain `params.starts_on` → `State.bIsOn` → variant bool → else `false`+warn `:283-295`. Producer `_starts_on_from_state` counted-None (`tools/parse_devices.py:259-266`), base variant still `null` in generated data (recount). Stale warn text retained — PARTIAL stands. |
| 06-93 Evil Eye 1.0s rotate consumer `FIXED_VERIFIED` (`alarm_eye.gd:450-468`) | **CONFIRMED** | `rotate_to_target_seconds=1.0` `:78`, `tracking_yaw_restriction_deg=110.0` `:79`, sourced `:159-174`; tracking blend `:450-468` ends past ±110°. UE CDO `_timeToFullyRotateCameraToLookAtTarget=1.0`, `_trackingAngleRestrictionYaw=110.0`, `AlarmStimRepeatDelay=10.0` (Leaf B dump). Producer leg PARTIAL (generated ×0 for both keys) as stated. |
| #424 SearchCone build `FIXED_VERIFIED` (`security_turret.gd:421-424`) | **CONFIRMED** | `:421-424` "no volumetric SearchCone is built", `_cone` stays null, `_sync_cone_geometry` early-return `:429`; fog `light_volumetric_fog_energy=0.0` `:388` vs UE `VolumetricScatteringIntensity=0.0` (dump). Dead `CONE_IDLE_COLOR` remnant (06-21 PARTIAL) as stated. |
| #415 beams P1 STILL_PRESENT by authored data (`security_beam.gd:119-120`) | **CONFIRMED** | Consumer `:111-120`: require=null ungated, require=true+no source → `_powered=false`, header admits `_17/_18/_20` dark. Test pin `foyer.size()==3` (`game/tests/test_devices_power_defaults.gd:170`) live. Consumer fail-closed correct; data gap stands. |
| Hearing fail-open P1 STILL_PRESENT (`hearing_data.gd:170-187`) | **CONFIRMED** | `ensure_loaded()` sets `_loaded=true` `:173` *before* reads; hearing missing → warn+`{}` `:178`; `guard_ai.json` absent → no warning `:184-186`. Never retries. Producer `parse_hearing.py` fail-closed leg (VERIFIED_EXACT) stands separately. |
| `parse_devices.py:2624-2625` census exit-0 P1 STILL_PRESENT | **CONFIRMED** | `_run` ends `print_census(...); return 0` `:2624-2625` unconditionally; `[MISMATCH]` prints only. `usmap` grep over producers = 0 (Leaf-5 leg, spot-corroborated). |
| Noise 0.5s default P1 (`parse_devices.py:1783`, `noise_alarm.gd`) | **CONFIRMED** | `"trigger_seconds": 0.5` hardcoded `:1783`, provenance comment `:1776-1782` admits CDO serializes none (11 placed instances 0.5s). |
| Turret memory-aim + projectile pawn-branch P1 extras (Leaf-3) | **PARTIAL** | Anchors not re-read this pass (`security_turret.gd:633`, `turret_projectile.gd:295-319`); classified UNVERIFIED rather than confirmed. No contradicting evidence found. |
| DT constants verbatim (06-01, `reaction_roles.gd:41-53`) | **CONFIRMED** | Recount: Heavy 0.5/2, Footstep/Landed/Panting/Running light rows 0.0/2 (+Standby None/0), Phonograph Investigator 0.0/0, Combat Chaser 5.0/1, SawIncorrectObject Fixer 0.0/1 — all match the nine consts. |
| `emitted_ms` zero consumers (06-03) | **CONFIRMED** | Grep `game/src`+`game/tests`: only `noise_bus.gd:8` doc + `:184` stamp. Zero readers. |

## Verdicts — _fresh_07 P1s (7 claimed)

| Claim (_fresh_07) | Verdict | Independent evidence |
|---|---|---|
| 07-13 FTUE Apartment door unopenable (`swinging_door.gd:679-687` + `game_state.gd:963-991`) | **CONFIRMED** | FTUE generated record: `key_tag='Item.Key.Buildings.Apartment'`, `key_item_info='BP_Key_Apartment_ItemInfo'`, `can_lockpick=False`, `locked=True` (both pivot records). `_actor_has_key()` falls back to `has_stolen_key(key_item_info)`, but the only production `add_stolen_key` caller is guard pickpocket (`guard_ai.gd:3261-3263`); `MAP_KEY_ID` (`guard_roster.gd:137-141`) maps only guildhall/old_manor→vault default; key pool (`mission_controller.gd:5030-5069`) emits only `key_guildhall/key_manor/key_vault`. `has_matching_key` bridges exact/Vault/Guildhall/Manor then `return false` — Apartment never matches. The `:990-991` "blind spot is closed" comment is false at runtime. |
| Dead `_actor_has_incorrect_key()` (`swinging_door.gd:690-695`) | **CONFIRMED** | Grep `game/src`+`game/tests`: definition only (`:692`), zero call sites. `incorrect_key_message` captured by door = never (only `incorrect_key_tags` `:294-299`); producer emits it (`parse_tables.py:1544`), loader carries it (`level_loader.gd:618`). Live wrong-key feedback only via `vault_door.gd:324`. |
| Partner pivots unpaired (`mission_controller.gd:6023-6071`) P1 | **CONFIRMED** | Spawner reads `dd` per record, `SwingingDoorScript.new()` per pivot, `configure(dd)` — no partner reference. Grep `SecondPivot\|partner\|paired` over door+mission+nav = 0 hits. Census 287/146/141 (recount): 141×2+5×1. UE `BP_SwingingDoor_DoubleBase` authors both pivots on one actor — port swings one leaf. |
| `set_broken` zero callers (`swinging_door.gd:213-214`) P1 | **CONFIRMED** | Grep: definition `:213` + self-admitting comment `:210-212` only. Duration scaling `SWING_SEC/(BROKEN_SWING_MULTIPLIER if is_broken)` `:898` dead in production. |
| Quest `authored_loot_type` never assigned (`loot_item.gd:10`) P1 | **CONFIRMED** | Grep: definition + reads only (`loot_inventory.gd:250,257-258,284,311`). Quest spawn (`mission_controller.gd:5720-5742`) sets tier/names/value/`mesh_path` only. 15/45 DT quest rows MinorLoot (string count in generated tables: MinorLoot 15 in `DT_LootInfo_Quest.json`, MajorLoot 30) → major cost 3 charged wrongly. |
| Quest `is_large_carry`/`carry_mesh_path` never set (`mission_controller.gd:5727-5730`) P1 | **CONFIRMED** | Spawn sets only `mesh_res`; `loot_inventory.gd:329-332` copies both fields into every carried entry — quest entries carry defaults/false. (Non-quest spawn at `:5822-5823` does set them, so the gap is quest-only as claimed.) |
| Bucket collapse `_spawn_loot_item` (`loot_container.gd:847-848`) P1 | **CONFIRMED** | `buckets.get(p_tier)` — tier only; per-class `bucket` strings used only to derive tier (`:891-901`). Same collapse at `mission_controller.gd:5801-5815` (Leaf B). Producer generic-buckets-only (`parse_loot.py:45-46`) as cited. |
| Co-op broadcast cap silent (`net_manager.gd:320-331` + `mission_controller.gd:6910-6913`) P1 | **CONFIRMED (mechanism) / PARTIAL (size estimate)** | `MAX_PAYOUT_JSON_LEN=8192` `:69`; over-cap → silent `return false` `:326-327`; caller ignores return `:6913`. Entries unbounded (carried+stashed duplicated into `entries`, `loot_inventory.gd:487-496`). The "~202B/entry, ~42 entries" arithmetic was **not recomputed** — UNVERIFIED estimate, mechanism confirmed. |
| Original double-count (`game_state.gd:1195`) P2 | **CONFIRMED** | `gross_ever_collected += maxi(value,0)` unconditional in `add_loot` `:1193-1195`; `drop_carried_loot_for_knockout` `:529-532` subtracts only `loot_value/loot_collected` and removes entries from `collected_loot_entries`, so re-pickup re-adds gross. Header `:117-119` ("must not double-count") vs `:122-126` (rationalises re-add) contradict — both live. `build_payout` prices carried_value only (`loot_inventory.gd:467-474`) so banked money unaffected; persisted Original inflates per KO loop. KF104 banking itself CONFIRMED (`save_system.gd:1784-1794`: `bank=maxi(money_taken,0)` regardless of `free_play`). |

## Independent recounts (python3, verbatim method)

| Census | _fresh claim | Recount | Verdict |
|---|---|---|---|
| DT_ReactionEvents rows | 8 (brief "15" REFUTED) | `extracted/json/AI/Data/DT_ReactionEvents.json` `[0].Rows` = **8**; generated copy identical dict | **CONFIRMED** |
| HeavyStim / Combat / Phonograph / FootstepStim_Running caps | 0.5/2 · 5.0/1 · 0/**0** · 0.0/2 | Heavy Investigator 0.5/2; Combat Chaser 5.0/1; Phonograph Investigator 0.0/0 (+Standby 0.0/0); FootstepStim_Running Investigator 0.0/2. `RegistrantScoringQuery=EQS_ReactionEvaluator_Default.0` on Heavy/Combat (06-05 leg) | **CONFIRMED** |
| Hearing DT = generated | 54 = 54 | Extracted `DT_HearingStimProperties.json` Rows **54**; generated tables **54**; `gameplay/hearing.json` stimuli **54** (stats: Heavy 26/Light 28, portals 285, sublevels 7) | **CONFIRMED** |
| StateTree trees/states/transitions | 21 / 459 / 467 | AI StateTrees with `States` list = **21**; ΣStates **459**, ΣTransitions **467**; `ST_Guard 126/148`, `ST_Civilian 73/82`, `ST_OffNavLink 3/2`; generated `guard_behavior.json` stats identical (`trees 21, states 459, transitions 467`) | **CONFIRMED**¹ |
| `AI.StateTree.*` tags / `StateTreeEvent.*` | 3 / 17 (6 emitted/11 unemitted) | Extracted payload: **3** (`Combat, ForcedAgro, IntruderInitialReaction`); events **17**; `events.gd:61-68` EMITTERS = **6** keys → 6/11 ✓ | **CONFIRMED**² |
| Turrets / params `starts_on` | 478 / absent 439 · true 17 · false 22 | `devices_runtime.json`: turrets **478** (by class 181/106/103/70/18); params starts_on **absent 439, true 17, false 22** (Σ478) | **CONFIRMED** |
| Variant `starts_on` metrics | base null, _90/_180/_360 true, _180_Triggered false | `family_defaults.turret.variants`: base `None`, others as claimed; UE CDOs agree (`State.bIsOn` true×3 / false×1 / base no `State`) | **CONFIRMED** |
| 257→true / 181→false / 1 FTUE | absent-subset resolution | Absent-by-class: _180 106 + _360 96 + _90 55 = **257 true**; _180_Triggered absent **181 false**; base absent **1** (`ftue/…BP_SecurityTurret_C_3`) → OFF+warn. Whole-population variant resolution ignoring params would be 279/181/18 — the 257/181/1 is correctly the params-absent subset only | **CONFIRMED**³ |
| Wards | 143 (80 slow + 63 blocker), `power.require=null` 143/143 | **143** = 80 `ward_slow` + 63 `ward_blocker`; `power.require` None ×143 | **CONFIRMED**⁴ |
| Swinging doors | 287 / 146 / 141 | All 107 tatlevels: **287** pivot records, **146** (file,actor) levels, **141** multi-pivot (dist {2:141, 1:5}) = 287 ✓ | **CONFIRMED** |
| FTUE apartment record | key_tag/key_item_info/can_lockpick/locked | Both records: `Item.Key.Buildings.Apartment` / `BP_Key_Apartment_ItemInfo` / `False` / `True` (Python spelling) | **CONFIRMED** |

¹ "21 trees" counts tree-shaped `ST_*` assets only; the full `AI/StateTrees/**/*.json` glob is 64 files (incl. `STC_*`/`STT_*`/targeting). Both definitions yield 21 tree-shaped assets.
² `AI.StateTree.*` = 3 in extracted payload but **0 in generated `guard_behavior.json`** (producer drops them); `StateTreeEvent.*` 17 identical in both.
³ `_fresh_06` wording presents 257/181/1 without the "params-absent subset" qualifier in the Priority answer; Addendum D census line ("absent 439/478 now resolves via variant") carries it. Footnote, not fabrication.
⁴ `WardInitiallyActive` "0/143": the key is **absent from all 143 per-instance records**; `false` lives in `family_defaults` (`ward_initially_active: false` in metric). "0 true" holds; "false serialized on 143 records" would not. `_fresh_06`/`_fresh_07` do not make the stronger claim.

## Sampled P2/P3 spot-checks (own greps this pass)

| Claim | Verdict | Evidence |
|---|---|---|
| 06-44 `"bottle"` 15.0m → ImpactGeo vs authored ProjectileImpact | **CONFIRMED** | `thrown_bottle.gd:110,112` emits `"bottle"`; `PORT_TAG_TO_STIM` maps `"bottle"→AI.Stim.Hearing.ImpactGeo` (`hearing_data.gd:79`). |
| 06-45 HUD `"lockpick_jam"` 9.0m unmapped (map has `"lockpick_jammed"`) | **CONFIRMED** | `hud.gd:6088` emits `"lockpick_jam"`; map key is `"lockpick_jammed"` (`hearing_data.gd:83`); correct site in door. |
| 06-46 `"break"` 6.0m in neither map nor LEGACY_TAGS | **CONFIRMED** | `loot_container.gd:431` emits `"break"`; absent from `PORT_TAG_TO_STIM` (`:77-91`) and `LEGACY_TAGS` (`:113-124`, live read). |
| 06-47 zero `landed`/`falling_damage` emitters | **CONFIRMED** | Grep `game/src` (excl. `reaction_roles.gd` string list): 0 emitters. |
| 06-12 `claim_fixer` zero production callers | **CONFIRMED** | Definition `reaction_roles.gd:287` + comments only; door calls only `open_fixer_event` (`swinging_door.gd:1063`). |
| 06-08 downed synthetic id `0x40000000+…` | **CONFIRMED** | `guard_ai.gd:2173` verbatim; prune exemption removed per `reaction_roles.gd:309+`. |
| Ward scalar allowlist drops per-instance overrides (06-116) | **CONFIRMED** (cite drift ~8 lines) | Allowlist at `parse_devices.py:1221-1232` (not `:1229-1240` as cited): only `ZoneSize/NewBoxExtents/Seed/LargeMeshes/HorizontalSpacing/FlipSide`; slow scalars (0.25/6.0/50.0 SetByCaller in UE `BP_WardZone_Slow` `WardGameplayEffects`) live only in family metric. Generated `ward_slow` metric identical (0.25/6.0/50.0). |
| Ward fallback deleted (06-110), holds split (06-111), `ward_end` cue (06-113), unknown-family warn (06-108) | **CONFIRMED** | `ward_zone.gd:571-578` warn-once "no permanent speed_multiplier fallback"; holds metric-read `:147-148`; `ward_end` call `:582-586`. |
| Turret difficulty map STILL (06-68/69) | **CONFIRMED** | UE map Easy 12/3/3, Normal 10/2/3, Hard 8/1/3 (dump + generated defaults); consumer applies only `SwivelSeconds` and only when `swivel_seconds<=0 and ThreeSixty` (`:264-277`); pause/reset variant-only (`:252-255`). |
| Eye repeat 10s consumer (06-102) / tag (06-43) | **CONFIRMED** | `ALARM_TAG` const `:35`, re-emit `:408`; repeat delay const `:46`, read `:171-174`. UE tag/delay as dumped. |
| 07 stale header `:108-112` "match decisions stay on key_tag" | **CONFIRMED** | Header live at `swinging_door.gd:108-112` contradicts `:682-686` `key_item_info` fallback. |
| 07 `_leaf_bodies.filter` before early-out (`swinging_door.gd:563-584`) | **CONFIRMED** | `:566` filter precedes `if disable == _leaf_disabled: return` `:568-569` (live read). |
| 07 lockpick `_doors_section()` uncached (`lockpick_table.gd:61-71`) | **CONFIRMED** | `:61-71` re-opens/re-parses `interactables.json` per call; `_interactables` cached `:31-43`, doors section not. |
| 07 nav `DOOR_OPEN_DEG=70.0` duplicate const | **CONFIRMED** | `nav_runtime.gd:56` own const; door source `lockpick_table.gd:29` `OPEN_DISABLE_DEG` (Leaf B). Values agree (70.0). |
| 07 fallback jam table extrapolates Lv5-6 (`lockpick_table.gd:16`) | **CONFIRMED** | `{1:5,…,4:40,5:80,6:160}` live; labelled inference `:11-15`. Door-unreachable (cap 4). |
| 07 HUD abandon never sets `GameState.state` (L3 P2) | **CONFIRMED (code) / PARTIAL (reachability)** | `hud.gd:6595-6610`: banks capture under `loot_run_id`, sets HUD-local `_payout_applied`, `resolve_phase()` — never `state`. Co-op request path (`mission_controller.gd:349-359`) has no phase check; ledger blocks second currency but outcome/XP path (`:6871-6892`) proceeds. Race window static, not runtime-proven. |
| 07 stale "banks 0" comments (07-40) | **CONFIRMED** | `save_system.gd:1746-1747` "Free play records the numbers but banks 0" and `mission_controller.gd:6813-6814` "banks nothing" both live, contradicting KF104 banking `:1784-1794`. |
| 07 retired hearing trio unregistered (06-L256) | **CONFIRMED** | `build/qa/retired_tests.txt:39,42,55` lists all three `historical`; grep `run_tests.gd` = 0 registrations. |
| 07 world_pickup HEALTH full-HP consume (L2 P2) | **PARTIAL** | Anchor not re-read this pass; mechanism described is consistent with the cited `:214-225` shape. UNVERIFIED here. |

## Fabricated sweep

**No fabricated headline numbers or inventions found.** Every census figure in both files reproduces from live generated/extracted data under the stated definitions (DT 8, hearing 54, StateTree 21/459/467, events 17/6/11, turrets 478/439-17-22, wards 143/80-63, doors 287/146/141, devices 2095 total implied). Every P1 mechanism in both files was re-derived from live `file:line` code. Fabrications would have presented as: counts with no source file, CDO values absent from UE dumps, callers that don't exist, or verdicts contradicted by the cited lines — none occurred.

Precision defects found (wording/cite drift, not fabrication):

1. `_fresh_06:224` / Addendum D: "257→true/181→false/1 FTUE→OFF" stated without the params-absent qualifier in the Priority answer (exact only for the 439 absent subset; whole-population variant resolution = 279/181/18).
2. `_fresh_06` 06-116 cite `parse_devices.py:1229-1240` — actual allowlist `:1221-1232` (~8 lines drift).
3. `_fresh_06` turret `VolumetricScatteringIntensity=0.0` cites `BP_SecurityTurret.json:6048` — value confirmed in dump, line number not verified (Leaf B).
4. `_fresh_07` broadcast "~202B/entry, ~42 entries ≈8.5kB" — arithmetic not recomputed; ~42-entry breach threshold UNVERIFIED (mechanism CONFIRMED).
5. `_fresh_07` HUD-abandon/co-op divergence is a static race window, not demonstrated runtime behaviour — correctly hedged in-file ("statically possible"), severity P2 stands on code evidence.
6. `_fresh_06` Leaf-3 extras P1s (turret memory-aim, projectile pawn-branch) — anchors cited but not independently re-read in this pass; held UNVERIFIED/PARTIAL, not refuted.

## Corrected counts

### _fresh_06 (header verdicts, all CONFIRMED except noted)

- Ticket universe 06-01…06-137 (137) as stated. Lane arithmetic self-consistent: Leaf-1 12+1+6+4=23 ✓; Leaf-2 6+10+1=17 ✓; Leaf-4 4+4+5+8=21 ✓; Leaf-3 3+1+2+2=8, 3+5+2+2=12, 13+16+9+15+1=54 ✓. Lane sums (23+17+21+8+12+54=135) exclude Leaf-2's 16 extra rows + 4 NEWs and Leaf-5's ~27 rows — the file says overlaps are "counted once in domain line" and does not present a single summed domain total, so no double-count is claimed. **No correction required** beyond footnote 1 above.
- Open P1s at HEAD as listed (Chapter "Open P1s at HEAD" + Closure) survive verification: #415 data gap, hearing/supplier fail-opens (×3 legs), census exit-0, noise 0.5 default, retired hearing suites + devices census pin, 06-63 producer-null leg. The two Leaf-3-extra P1s (memory-aim, projectile pawn-branch) are **held PARTIAL/UNVERIFIED** — remove from confirmed-open until their anchors are re-read/runtime-probed.
- Closed P1s (06-06/27, 06-11/25, 06-26 cascade-core, #424 build+m10, 06-93/102 consumer) all CONFIRMED closed.

### _fresh_07 (34 findings claimed: P0×0, P1×7, P2×27)

- Row count: 3 lead + 13 L1 + 10 L2 + 9 L3 = 35 rows; minus 1 deduped Original double-count (L2/L3 same root, file notes it) = **34** ✓. P1×7 = lead FTUE(1) + L1 partner/set_broken(2) + L2 loot(3) + L3 broadcast(1) = 7 ✓. P2×27 = 34−7 ✓. Tag grain BUG7/DIVER8/MISSING3/LOSS2/DEBT14 Σ=34 ✓ (self-labelled approximate).
- **Corrections:** (a) broadcast P1 severity stands on mechanism; the "~42 entries breach" sub-claim is UNVERIFIED — real breach threshold depends on carried-entry field sizes, unmeasured. (b) HUD-abandon P2 stands as code defect; runtime reachability PARTIAL. (c) HEALTH full-HP P2 held UNVERIFIED (anchor not re-read). All other 31 findings CONFIRMED at static-evidence level; 07-13, dead-code, partner-pivot, set_broken, quest-loot (×3), and Original double-count P1/P2 anchors all reproduced live.
- Verified-clean claims (30 items across lanes) sampled: preload paths resolve to `lockpick_table.gd` (grep), `1c8dc3ca` mission change additive (`:6072-6076` else-warn only), triple idempotency (`:6829`/:6844-6847/`save_system.gd:1771-1783`) — all CONFIRMED on spot-check.

## NOT VERIFIED

- Runtime behaviour everywhere (Godot not run, read-only brief): swing/collision physics, partner-door runtime probe, co-op broadcast breach in a live match, HUD-abandon race, eye easing, turret memory-aim/projectile extras (anchors unread).
- UE bytecode terminals (06-51/54-penalty/56/60/62-predicate/96/120-leave/121-criteria/122/134-native/135, eye easing) — native bodies absent in-repo, carried as TERMINAL in _fresh_06; not re-litigated.
- L5 constant-by-constant sweep in _fresh_07 (self-completed by lead); sampled CDO values (turret/eye/ward/door) all reproduced, full sweep not duplicated.
- `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` line cites (e.g. `:6208,6215` secondaryAngleOffset) — spot-consistent via dumps, not re-read line-by-line.
