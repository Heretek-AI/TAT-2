# audit3 — Economy map (C6 lead, cycle4 correctness)

**Scope/method:** read-only audit at HEAD `4acab3c2` (verified `git rev-parse`),
dirty tree audited live — dirty files preserved untouched; dirty-vs-HEAD noted
per finding. No Godot runs, no `make normalize`, no writes outside this file.
Ground truth: `extracted/json/` (DT tables, CDOs), `game/data/generated/`,
`tools/parse_*.py` producers. Prior docs (`audit_parsers.md`, `r2_receipts.md`,
`audit_races.md`, `audit2_coop.md`) treated as claims and re-verified live.
Three leaves: L1 loot+payout, L2 ranking/XP/unlocks, L3 wardrobe/stash/failure.

**Coverage counts:** DT_LootInfo 30 Minor + 24 Major + 45 Quest = 99 rows (all
18 `FTATLootInfo` fields, machine-counted) → emitted 99/99 → consumed via
interactables/loot_actors pools (details §1). Unlocks 68 rows (55 priced /
13 free, £0–£750,000). XP actions 13 audited (§2). End-state payout legs 10
enumerated (§3d). Findings: 43 leaf findings → 39 distinct after cross-leaf
merges (§4): **P1 ×7 · P2 ×13 · P3 ×19**. No BLOCKER prevents this map; two
regen blockers and one carried STILL_UNVERIFIED listed in §6.

---

## 1. Loot value chain + payout math (L1)

### 1a. Rows → emitted → consumed (machine-counted)

Ground truth `extracted/json/Gameplay/Loot/Data/`: CDT_LootInfo = exact union
of Minor/Major/Quest (99). Every row carries all 18 fields (30/30, 24/24,
45/45 per field). `UseSlotSizeOverride=false` 99/99 — DT slot override unused
everywhere; live costs come from ini `DefaultLootSlotSize[1,1,3]`.

| Table | Rows EXT→GEN | Value distribution | Slot cost (live) | Fields emitted | Consumed |
|---|---|---|---|---|---|
| DT_LootInfo_Minor | 30→30 | 0×11, 1×1, 45×8, 100×6, 180×4 | 1 (ini) | 18/18 (tables); 7 keys on disk in interactables (dirty producer emits 21 — C6-L1-02) | `key,name,value,loot_tag,steal_time_s` |
| DT_LootInfo_Major | 24→24 | 0×6, 225×5, 375×3, 650×3, 1000×7 | 3 (ini) | same | same |
| DT_LootInfo_Quest | 45→45 | 0×7 (all `Example*`), 100×8, 500×1, 1000×17, 2500×12 | by authored `lootType` (Minor×15→1, Major×30→3); bare `quest`→Major fallback | 18/18 (tables); 20 keys in `quests.json loot_quest` (8 DT fields dropped) | `row,display_name,actor_class,value,quest_location_tag,loot_type` only |

Pools: spawnable rows (Value>0, test excluded) 18/18/38; flagship 2500 stored
and recomputed consistently. `IsLargeCarry`: Minor 0/30, Major 5/24, Quest 3/45
(all 2500). `AutoConvertToMoney=true` ×2 only (`BerlinStatue` 2500 — the
Warburg Effigy actor row — and `ExampleDiamond` 2500). `IsQuestRelated`: Quest
true×44/false×1 (`TutorialJewel`). Duplicate tags: `Loot.Minor.MoneyS`×3,
`MoneyM`×4, `MoneyL`×2, `Loot.Major.Money`×3, `Loot.Quest.Set.BookMorning`×2.

Containers (`parse_containers.py`, 8/8 classes): consumed `kind,slot_entries,
extra_spawners,lock_config,breakable_source,stash_uses`; emitted-never-consumed:
`slot_count,bucket,primary_spawner,open_interact,breakable_owner,
breakable_health_row,spawn_group` (C6-L1-18). Loot actors: consumed
`buckets.classes`, actor `name,value,mesh_res,carry_mesh_res,is_large_carry,
row`, quest actor `mesh_res` only; `tag_to_actor`+`fallback_quest_actor`
loaded (`mission_controller.gd:5886-5889`) **never read** (C6-L1-18).

### 1b. Payout formulas (all verified in live code)

```
loot_mult   = Progression.difficulty_loot_multiplier (authored 1/2/3, progression.gd:314-341)
stashed     = round(stashed_loot_value × mult)                       loot_inventory.gd:497
original    = round(gross_src × mult)   gross-ever-collected          loot_inventory.gd:501-507  (caveat C6-L1-01)
carried_tot = round(carried_value × mult)                             loot_inventory.gd:508-513
kept        = round(carried_tot × kept_ratio)                         loot_inventory.gd:514-515  (ratio: C6-05)
score       = round(kept × stealth_mult)   Ghost 1.25 / Shadow 1.10   loot_inventory.gd:516-517  (C6-06)
reward      = contract_reward(map) iff escape + objectives_complete
              + run_pays_contract_reward()                            loot_inventory.gd:525-526
money_taken = score + stashed + reward                                loot_inventory.gd:527
bank        = currency += maxi(money_taken, 0)                        save_system.gd:1837,1849
```

Free play banks the full haul incl. £1,000 reward (KF104: £2,845 kept + £790
stashed + £1,000 = £4,635; `save_system.gd:1830-1840`). KO never finishes a
run: `drop_carried_loot_for_knockout` (`game_state.gd:518-643`) clears carried,
subtracts `loot_value`, keeps stashed, reverts backed objectives. Persistence:
`currency`, one `last_match` + one `pending_payout`, `applied_matches` ≤128
ids. **No cumulative gross/original total persists across runs**; `loot_value`,
`gross_ever_collected`, `carried_loot`, `stashed_loot_value` are memory-only
(reset `game_state.gd:386-404`). Idempotency: single shared `match_id` claim
(HUD + controller), ledger-before-stage dedupe, blank-id reject counted —
code-read verified, test pins NOT run by this leaf.

### 1c. L1 findings

See §4 merged table (C6-L1-01…19 mapped there). Headline: **C6-L1-01 P1** —
KO-drop + re-collect double-counts Original (`game_state.gd:1204,531`:
`add_loot` unconditionally adds to `gross_ever_collected`; drop subtracts only
`loot_value`; re-carry re-adds → Original inflates unboundedly per KO loop;
`money_taken` unaffected; header `:121-126` self-contradicts; no test pins the
re-collect leg). **C6-L1-03 P2** — quest spawn drops `is_large_carry` +
`carry_mesh_path` (`game_data.gd:1805-1819`, `mission_controller.gd:5727-5754`)
→ large-carry speed multipliers never apply on quest path (Piety/WesternPainting/
CarrazReliquary 2500 relics). **C6-L1-04 P2** — `AutoConvertToMoney` has zero
consumers; BerlinStatue (Effigy) carried at face value. **C6-L1-05 P2** — dirty
`parse_loot.py` `carry_fields(None)` now raises (bucket side fail-closed,
`:208-212`), but quest side still silently emits `name=""`, `value=0` when the
interactables row is missing — the live divergent-producer state (C6-L1-02).

## 2. Ranking / XP / unlocks / contract modifiers (L2)

### 2a. C_Ranking_* inventory — machine count

`extracted/filelist.txt` contains exactly **1** `C_Ranking_*` hit:
`TAT/Content/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus.uasset` (440 B,
class CurveFloat, `extracted/census.json:114`). **No other C_Ranking asset
exists in the shipped filelist.** `find extracted/json -iname '*Ranking*'`
= 0; `grep -rl C_Ranking extracted/json` = 0.

| Asset | Keys (authored*) | Dumped? | Exporter | parse_tables | parse_curves | Consumed in game/src? |
|---|---|---|---|---|---|---|
| `C_Ranking_EscapeOrderBonus` | (0,100)(1,50)(2,25)(3,15) | **No** | Excluded (`Exporter.cs:205,209-236`, no `Matchmaking/` root) | No (`:314-321` emits tables only) | No dump exists to glob (`:301,330`) | **No** — `grep EscapeOrder game/src` = 0; `progression.gd:503-536` scoring getters omit it |

\*keys exist only in offline TatDump probe docs (`docs/loop/dump2/REPORT.md:77-80`).
False-positive guard: 5 "Escape" rows in `curves.json` are `BP_EscapePoint`
CurveFloats — unrelated. Port presence is path-string only
(`project_settings.json:660` via `parse_project_ini.py:922`). REF04 /
A1-L6-02 re-verified **still open** at HEAD+dirty.

### 2b. XP award table (action → port → authored → verdict)

Authored amounts: `DefaultGame.ini [TATProgressionSettings]` → `progression.gd:227-280`
(`xp_award`), sole award site `save_system.gd:1469-1582`. `DT_PlayerExperience`
(11 rows) authors tags + display names only, **no amounts**.

| Action | Port | Authored | Verdict |
|---|---|---|---|
| Contracts complete | 20 | 20.0 | AUTHORED-CONSUMED |
| Mission complete | 20 (gated objectives_complete) | 20.0 | AUTHORED-CONSUMED |
| Win/getaway | 80 | 80.0 | AUTHORED-CONSUMED (KF104: 80+20+2×6+9×2 = 150 ✓) |
| Minor loot | 2 × count | 2.0 | AUTHORED-CONSUMED |
| Major loot | 6 × count | 6.0 | AUTHORED-CONSUMED |
| Time in match | `round(clamp(0.6×min,0,25))` | 0.6/min cap 25 | AUTHORED weights; clamp composition port-side |
| Difficulty mult | ×1/×2/×3 | 1.0/2.0/3.0 | AUTHORED-CONSUMED |
| Co-op bonus | `round(base×0.5)` | mult 1.5 authored, composition not | PARTIAL — composition invented |
| Looting-player mult | **never applied** (getter `progression.gd:356-365`, 0 consumers) | 1.1 | DROPPED (C6-L2-04) |
| Open queue | 0 always (`save_system.gd:1573` hardcodes; kind unreachable) | 5.0 | DROPPED-documented (C6-L2-05) |
| FTUE level-up credit | **60** = 3 tags × 20 | tags only, no amounts | INVENTED-labelled (C6-L2-06) |
| Did-not-reach-exit | 0 / no row | tag only | DROPPED (C6-L2-13) |
| Level thresholds | `CT_XPToLevel` per level, cap 25; Σ=44,500 to L25 | (0,0)(1,500)(4,500)(5,1000)(9,1000)(10,2500)(24,2500) | AUTHORED-CONSUMED (old invented award/threshold removed) |
| Composition | sum → ×difficulty, FTUE/coop additive | **not authored in capture** (admitted `save_system.gd:1438-1439`) | INVENTED-COMPOSITION (C6-L2-03) |

Unlocks: `parse_unlocks.py` emits 68 rows from `DA_UnlockableContentEntries`
(48 RequiredLevel + 10 RequiredContract; 55 priced / 13 free). Consumer
`unlock_catalog.gd:272-279` enforces level AND contract gates from the
generated file; prices verbatim. Contract money is **flat**: all 16
`DT_Contracts_1_to_16` rows author `Rewards Money=1000`; live payout uses the
map-keyed `loot_settings.contract_rewards` (C6-03 dual-authority finding).

### 2c. Fairy / stash percent — STATUS (r2 T3)

- **Fairy — STILL NEEDS-DEEPER, unresolved.** r2 proved param shape
  (`minorLootChance`/`majorLootChance` +0x8/+0xC, CDO 1.0/6.0) but not
  percent-vs-weight semantics (C++ `GetRandomLootItem` body not isolated).
  Port implements percent-roll `randf()*100 <= chance` (`pickpocket_fairy.gd:175-176,192`;
  `MAJOR_LOOT_CHANCE=6.0` `:35`) — own comments admit unverified (`:33,147`);
  owner conflict flagged: FollowActor CDO Major 6.0 vs `GA_Pickpocket_AcquireTarget`
  Major 3.0 (`:31-34`). r2 verdict stands verbatim.
- **Stash percent — RESOLVED-ABSENT** (r2 stands: no `*Percent*` field exists;
  mechanism is `Stashed/CarriedLootValueMultiplierBonus` +0x38/+0x3C). **But the
  multiplier consumer is DROPPED**: authored 0.1/0.1 parsed
  (`progression.gd:45-46,521-536`) with zero consumers — deposit banks face
  value (`loot_stash.gd:128`), payout applies only difficulty multiplier.
  Composition in native payout remains NEEDS-DEEPER (folded into C6-L2-02).

## 3. Meta progression (L3)

### 3a. Loadout enforcement (authored: 1 Primary + 2 Secondary + MovementAbility)

Dump-verified: `ToolLoadoutConfig` = PrimaryTool ×1 + SecondaryTool ×2;
`AbilityLoadoutConfig` = MovementAbility ×1 with `AvailableLoadout: []` and
`DefaultLoadout: []` for both thieves — the movement seat **ships empty**.
Dash is authored `Loadout.Slot.SecondaryTool`; VistaraDiamond is Primary-slot
authored but port routes it as toggle overlay (`thief_character.gd:2045-2047`).

| Seat | Wardrobe UI | Save layer | Character layer | Verdict |
|---|---|---|---|---|
| Primary ×1 (signature) | Locked (`wardrobe_ui.gd:93-94,1217-1246`) | `set_loadout` blind merge, zero validation (`save_system.gd:535-542`) | Roster-only gate (C6-L3-03) | **UI-enforced; fail-open below UI** |
| Secondary ×2 | Only swappable; ownership at press (`:266-279`, fails closed) | Not validated | Roster-only, category-blind | **UI-enforced at press only** |
| MovementAbility ×1 | No seat in 4-cell model | No field | No variable; Dash competes for empty Secondary seat, order invented (`thief_character.gd:2056-2073`) | **Absent, matches authored empty default; fill order invented (C6-L3-04)** |
| Vistara overlay | Fixed seat 3, unswappable (`:89-93`) | Persisted as `tools[3]` | `_toggle_vistara()` overlay, never touches `equipped_tool` | **Enforced — overlay, not a seat** |

Answers: 2 Primaries via UI — **no**. 0 MovementAbility — **yes, always**
(matches authoring). Fails closed below UI — **no**: `is_tool_available`
(`thief_character.gd:2103-2117`) checks roster only, never ownership
(`unlocked_tools` grep in thief_character = 0), category-blind (a Secondary in
`tools[0]` seats as Primary). Dash spends **0 stamina** — verified conforming
(no spend call in `_use_dash` `:4813-4864`; spend sites dodge/light-attack only).

Concrete fail-open: wardrobe `_default_slots()` (`wardrobe_ui.gd:247-258`)
hardcodes secondary-B to `slither_sap` (15,000-unit Black Market row, not in
`STARTER_TOOLS`) — contradicted by `DA_CharactersMetadata` (seat ships empty),
`save_system.gd:386` (`tools: ["zipwire","smoke_bomb","","vistara_diamond"]`),
and `thief_character.gd:899-902` (forced sap deleted as invented there).
`_normalize_slots` (`:1851-1868`) re-inflates a saved empty seat B on every
wardrobe load with **no ownership check** → unpurchased tool seated + persisted.

### 3b. Stash capacity

Two distinct things, only one capped:
- **Carried-inventory cap = 12, authored and read.** `InventorySlotMaxCapacity`
  (`UTATLootInventoryComponent`, **+0x160** r2-proven) = 12 in
  `BP_TATPlayerState.json`; producer `parse_settings.py:314` reads fail-closed
  into `loot_settings.json:"slots":12`; runtime reads file (`loot_inventory.gd:90-93`,
  hardcoded fallback 12 `:34`). Gate: `can_carry()` (`:311-317`). Sibling toggle
  `UseInventorySlotMaxCapacity` (+0x100) probed-not-proven, port ignores it.
  Whether *quest* pickups charge the cap natively is still **NEEDS-DEEPER**
  (`r2_receipts.md:106,190`) — port resolution is a labelled port decision.
- **The stash itself: no capacity, no authored uses count.** `deposit_all()`
  moves all non-quest carried, no cap (`loot_stash.gd:83-150`); `uses_per_stash=1`
  is stated port policy (`:10,64-68`). Stashed value is an unbounded scalar.

### 3c. Currency sources & sinks

| Flow | Authored? | Where |
|---|---|---|
| Black Market prices (68 rows) | Yes — `DA_UnlockableContentEntries` via `parse_unlocks.py`; catalog fail-closed (68-count, columns 7/7/28/26) | `ledger_ui.gd:1112-1113` → `save_system.gd:2014-2039` |
| FTUE bankroll seed 5,000 | Yes — ini `FTUEMinThievesDenMoney` | `progression.gd:41,399-410`; `save_system.gd:447` |
| Contract reward £1,000/map | Yes (DT rows) — but dual authority, C6-03 | `loot_inventory.gd:42,168-175,525` |
| Loot face values | Yes (DT rows on item node) | `loot_inventory.gd:355` |
| Difficulty loot mult 1/2/3 | Yes (ini) | `loot_inventory.gd:496` |
| Stealth mult Ghost/Shadow | **No — STILL_UNVERIFIED** (C6-06) | `game_state.gd:1322-1328` |
| Kept ratios 1.0/0.0 | **No — STILL_UNVERIFIED** (C6-05) | `parse_settings.py:435-436` (hardcoded literals) |

`purchase_item` validates category before deducting, refuses owned/insufficient
— but guard is `cost < 0` (`save_system.gd:2028`): **cost 0 passes**, contradicting
its own `:2013` comment. Only caller is catalog-gated, so no live exploit;
API-level hole (C6-L3-06). `add_currency` (`save_system.gd:1750-1752`) is dead
(zero callers) and unclamped (C6-L3-07). Chameleon £10,000 duplicated in hint
copy instead of catalog read (C6-L3-08). No other sinks exist. KF08
frame-verified prices: Bob Hair 7,500 / Mustache 5,000 / Full Beard 7,500 /
Eyepatch 2,500 (4 rows only).

### 3d. Failure economies — end-state leg enumeration

Single finisher `_finish_run(outcome)` (`mission_controller.gd:6853-6945`) →
`build_payout` → `bank_payout` once (match_id ledger + stage/apply outbox).
`record_contract_complete` (XP + contract row) escapes only (`:422` co-op
client, `:6908` local); failure branch records `failed` only (`:6919-6923`).

| Leg | Entry | Pays | Forfeits | XP/row |
|---|---|---|---|---|
| Escape + objectives complete | `_on_escape_gate_extracted:6836`, `_on_extracted:7025` | carried×1.0×stealth + stashed + £1,000 (free play banks too, KF104) | — | Full + row |
| Escape + incomplete | same | carried + stashed | reward | loot/win XP only, no row |
| Capture (generic) | `_finish_run("capture")` — **no solo call site** (KO loops to respawn instead; C6-L3-10) | stashed only | all carried | none |
| Timeout (clock / door collapse) | `_on_time_expired:7499`, `_on_door_collapsed:7020` | stashed only | all carried | none |
| Abandon / quit / WM-close | `hud._settle_run_for_exit:6648-6663` capture payout → bank | stashed only | all carried | none — **but order ≤1 early-returns before banking (C6-04)** |
| KO / downed (not terminal) | `_enter_respawn_loop:7097-7131` | nothing banked; stashed untouched; dropped loot respawns re-collectable (KF100/101) | carried possession (recoverable); Original **not** shrunk (C6-L1-01 caveat) | none; revive 0.3× authored, 10 s bleed-out / 5 s hold (`downed.json`) |
| Client disconnect (host loss) | `_on_coop_connection_lost:345-349` → capture | stashed only | all carried | none (`PORT_DECISION` settle-as-capture in-code `:337-344`) |
| Host-side peer disconnect | `net_manager.gd` despawn-only | nothing settles on host | — | — |
| Co-op client resolved by host | `_on_coop_run_resolved:389-445` | banks host record verbatim, never recomputes | per host outcome | escape-only row `:422-428` |

**B4-01 cross-ref only (not relitigated):** `docs/loop/cycle4_correctness/audit2_coop.md`
§B4-01 (`:33-…`, summary `:320`) — status **STILL_UNVERIFIED** (native bodies
`TAT.hpp:4642/:5086/:9866` declarations only). Live mirrors: client settle
`mission_controller.gd:330-349`, host despawn `net_manager.gd:554-561`.

**A4-04 re-verification (live):** `audit_races.md` claims ✅ fixed, but code is
unchanged at HEAD and dirty tree: `hud.gd:6651` `int(active_contract_order) <= 1`
returns before `bank_payout`. Contract 1 is a real default order, so pause→Den /
quit / WM-close during Contract 1 (and FTUE order 0/1) silently loses the stashed
payout every later order keeps. **Doc ✅ does not match the tree** (C6-04).

### 3e. Meta persistence (`save_system.gd`)

Persisted (defaults `:429-519`): `currency`, `xp`/`level` (derived, cap 25),
`completed_contracts`, `unlocked_tools/perks/cosmetics`, `equipped_loadout`,
`last_match`/`pending_payout`/`applied_matches` (128-id ledger), `ftue_state`,
`personal_quest`, settings. Atomic write tmp→verify→rename (`:1342-…`).
Missing file → defaults + migrations, no write until mutation. Unparseable →
quarantine `<path>.corrupt-<ts>`, `_load_failed=true` blocks all writes this
boot. Carried gaps (A4-11/A4-27): no production restore path for quarantined
backup; public `load_save()` re-entry resets `_load_failed` first (`:1210`).

## 4. Merged finding table

Cross-leaf duplicates merged: kept-ratios (L1-19/L2-08/L3-05 → C6-05),
stealth mults (L1-19/L2-07/L3-05 → C6-06), Contract.Main.1 £0 (L2-09/L2-10 →
C6-03), A4-04 (L1-15/L3-01 → C6-04).

| ID | Sev | Class | Location | Finding |
|---|---|---|---|---|
| C6-L1-01 | P1 | BUG | `game_state.gd:1204,531,536-542` | KO-drop + re-collect double-counts Original; unbounded inflation per KO loop; header self-contradicts; unpinned |
| C6-L2-01 | P1 | DROP | `Exporter.cs:205,209-236` | `C_Ranking_EscapeOrderBonus` (sole C_Ranking_*) never dumped/parsed/consumed; REF04/A1-L6-02 still open |
| C6-L2-02 | P1 | DROP/dead-data | `progression.gd:500-536` | Authored scoring block parsed, zero consumers: contract_complete_bonus 100, mission_complete_bonus 300, stashed/carried mult bonus 0.1/0.1 |
| C6-03 (L2-09/10) | P1 | REGEN/DRIFT | `parse_contracts.py:147-163,370-387` (dirty) vs generated `contracts.json`; `game_data.gd:680-868` | Dirty producer emits authored Money 1000×16 but generated file stale (`Contract.Main.1 reward_money=0`) **and** no runtime consumer reads `Rewards` — live pay path uses parallel `loot_settings` table, so Contract 1 (thieves_den) pays £0 vs authored £1000. Dual authority already diverged |
| C6-04 (L3-01/L1-15) | P1 | BROKEN | `hud.gd:6651` | A4-04 abandon guard live: `contract_order ≤1` returns before `bank_payout`; Contract-1/FTUE stashed haul lost. `audit_races.md` ✅ does not match tree (identical HEAD+dirty) |
| C6-L3-02 | P1 | INVENTED_LOGIC | `wardrobe_ui.gd:247-258,1851-1868` | Default seats unpurchased `slither_sap` in secondary-B; `_normalize_slots` no ownership check → seated+persisted+re-seated free |
| C6-L3-03 | P1 | BROKEN | `save_system.gd:535-542` + `thief_character.gd:2103-2117` | Slot/ownership enforcement UI-press-only; `set_loadout` blind merge; `is_tool_available` roster-only + category-blind |
| C6-05 (L1-19/L2-08/L3-05) | P2 | INVENTED (emitted as data) | `parse_settings.py:435-436` → `loot_inventory.gd:151-156` | `kept_on_escape=1.0`/`kept_on_capture=0.0` hardcoded producer literals read as authored; escape KF104-proven, capture/timeout leg unverified (now labelled STILL_UNVERIFIED in code) |
| C6-06 (L2-07/L3-05) | P2 | INVENTED | `game_state.gd:1315-1328` → `loot_inventory.gd:516-517` | Ghost ×1.25 / Shadow ×1.10 stealth money multipliers, no authored row (dirty tree relabelled PORT_DECISION→STILL_UNVERIFIED) |
| C6-L1-02 | P2 | REGEN | `parse_interactables.py:99-140` (dirty) vs `interactables.json` | Dirty producer emits 21 entry keys; on-disk file still 7 (all 99 entries). A1-L2-04 fix not live until regen; no gate compares emitted keys to producer schema |
| C6-L1-03 | P2 | DROP | `game_data.gd:1805-1819`, `mission_controller.gd:5727-5754` | Quest spawn drops `is_large_carry`+`carry_mesh_path` → large-carry speed mults dead on quest path |
| C6-L1-04 | P2 | UNVERIFIED | `loot_inventory.gd:525-527` | `AutoConvertToMoney` zero consumers; BerlinStatue/Effigy carried at face value; semantics need payout-graph dump |
| C6-L1-05 | P2 | FAILOPEN | `parse_loot.py:329,344-345` (dirty) | `carry_fields(None)` fixed fail-closed, but quest side still silently defaults `name=""`/`value=0` on missing interactables row (latent today: 44/44 resolve) |
| C6-L1-06 | P2 | UNVERIFIED_PORT_DECISION | `mission_controller.gd:389-396`, `save_system.gd:632-633` | Co-op client banks host payout verbatim; `_normalise_payout` never checks `money_taken == score+stashed+reward` |
| C6-L2-03 | P2 | INVENTED-COMPOSITION | `save_system.gd:1438-1449,1520-1547` | XP composition (sum→×difficulty, FTUE/coop additive) self-declared PORT_DECISION; only Novice point KF104-corroborated |
| C6-L2-04 | P2 | DROP | `progression.gd:356-365` | `looting_player_xp_multiplier` 1.1 authored, getter only, zero consumers |
| C6-L2-05 | P2 | DROP (documented) | `save_system.gd:1570-1573` | `open_queue_xp`=5 never granted; `matchmaking_bonus` hardcoded 0; kind unreachable |
| C6-L2-11 | P2 | DRIFT (documented DEFERRED) | `save_system.gd:114-125,1685-1694` | Fresh profiles ship curated `STARTER_*` incl. level/contract-gated rows free; authored initial/post-FTUE tags exposed only, `adopted=false` |
| C6-L3-04 | P2 | UNVERIFIED_PORT_DECISION | `thief_character.gd:2056-2073` | Dash empty-seat fill order (prefer-B/refuse-if-full) invented; category dump-proven, direction not |
| C6-L3-06 | P2 | GAP | `save_system.gd:2028` | `purchase_item` zero-cost passes (`cost<0` guard contradicts `:2013` comment); only caller catalog-gated → no live exploit |
| C6-L1-07 | P3 | ECONOMY-AUDIT-MATH | `mission_controller.gd:5915-5935` | `_authored_spawn_loot_total` double-counts containers across tiers (no tier filter) → shortfall check false-pass possible; diagnostic only |
| C6-L1-08 | P3 | SAVE-DROP | `save_system.gd:649-662` | Persisted `last_match.carried` keeps 9/17 fields; unknown tiers coerced `"minor"`; current readers unaffected |
| C6-L1-09 | P3 | DROP | `parse_containers.py:60-69`, `level_loader.gd:580-589` | `BP_UtilityBoxA_MinorLoot_C` placed markers spawn nothing (closed 8-class allowlist); level census NOT VERIFIED |
| C6-L1-10 | P3 | DUP-TAG | `parse_loot.py:355-362`, `game_data.gd:1619-1624` | `Loot.Quest.Set.BookMorning` on two rows; last-wins/first-wins, no detection; mesh-class-only impact today |
| C6-L1-11 | P3 | STALE-DOC | `save_system.gd:1777-1778`, `mission_controller.gd:6843-6844` | "free play banks nothing" comments contradict live KF104 bank |
| C6-L1-12 | P3 | STALE-DOC | `test_payout_guards_07.gd:15-18` (dirty) | Header says kept-ratio "PORT_DECISION … is the contract"; body pins STILL_UNVERIFIED + PORT_DECISION absent |
| C6-L1-13 | P3 | UI-MISMATCH | `hud.gd:3645` vs `post_match_ui.gd:466` | Same "Cash in Hand" label, two amounts (`money_taken` vs `score`); differ when stashed/reward >0 |
| C6-L1-14 | P3 | MATH | `loot_inventory.gd:497,507,513,515,517` | Independent `round()` per component under ×1/×2/×3 → ±1–2 drift; no invariant test |
| C6-L1-16 | P3 | DROP | `mission_controller.gd:5834-5851` | Marker-spawned loot never gets `loot_tag`/`authored_loot_type`; steal-time still resolves via display-name fallback |
| C6-L1-17 | P3 | DRIFT | `loot_item.gd:170` vs `parse_interactables.py:157-170` | GD pool `Value>1` vs producer `Value>0`; latent (only Value==1 row excluded by both) |
| C6-L1-18 | P3 | COUNTER | census §1a | Emitted-never-consumed: containers `slot_count/open_interact/breakable_*`, `loot_settings` authored lists, `tag_to_actor/fallback_quest_actor`, slot-size overrides |
| C6-L2-06 | P3 | INVENTED (labelled) | `progression.gd:388-396` | FTUE credit 60 XP = 3 tags × 20; DT authors tags only |
| C6-L2-12 | P3 | LATENT | `unlock_catalog.gd:272-279` | `conditions_met` hard-ANDs, ignores `must_meet_all_conditions`/`hidden_if_locked`; lossless today (dual-gate rows = 0) |
| C6-L2-13 | P3 | DROP | `DT_PlayerExperience.json` | `XP.DidNotReachExitInTime` never awarded/rendered; failure runs earn no XP record |
| C6-L2-14 | P3 | TEST-GAP | `run_tests.gd:2472-2635` block 25 | Disguise/XP pins partial: Lockpicking 5.0, GuardViewCone 10.0@1000cm/65°, curve legs L2-4/L6-9/L11-24, cap-25/44,500 unpinned; runtime consts are literal copies pinned by test only |
| C6-L3-07 | P3 | STUB_OR_NOOP | `save_system.gd:1750-1752` | `add_currency` dead + unclamped (negative allowed), zero callers |
| C6-L3-08 | P3 | MISMATCH | `wardrobe_ui.gd:561-562,1190-1191` | Chameleon £10,000 hardcoded in hint copy; drifts from catalog silently |
| C6-L3-09 | P3 | PORT_POLICY | `loot_stash.gd:10,64-150` | Stash one-use + deposit-all uncapped; labelled port policy (carried cap 12 itself authored) |
| C6-L3-10 | P3 | NOTE | `mission_controller.gd:7046-7056` | Capture outcome reachable only via disconnect/abandon/host-request; guard-KO loops to respawn (matches Steam KO-loop) |

## 5. Verified-correct (do not regress)

- EXT→GEN DT_LootInfo verbatim: 30/24/45 rows, 0 mismatches, all 18 fields;
  CDT GEN = union (99). Producer pools reconcile: 18/18/38 spawnable rows.
- Slot costs: DT override unused 99/99; ini [1,1,3] by ETATLootType → minor 1 /
  major 3; cap 12 authored-read (`+0x160`, fail-closed producer).
- Bucket spawn sets = authored weighted lists (minor 20 entries/7 classes,
  major 60/13, duplicates preserved); all 16 contract `loot_tag`s resolve.
- XP weights + thresholds authored-consumed (award table §2b ✓ rows); KF104
  +150 corroborates composition at the Novice point.
- Unlock catalog fail-closed (68/7/7/28/26 counts, prices verbatim);
  purchase validates category before deducting; payout exactly-once
  (ledger + stage/apply outbox, blank-id reject); free-play banks per KF104.
- Wardrobe signature lock + candidate exclusion + duplicate-swap; Vistara
  overlay routing; Dash 0-stamina conformance; KO economy (stashed kept,
  revive 0.3× authored).
- Dirty `parse_loot.py` A1-L2-05 fix fail-closed with regression test
  (`tools/test_parse_loot.py:47-94`, untracked).

## 6. BLOCKERs / NOT VERIFIED

- **REGEN-BLOCKER:** generated `interactables.json` (C6-L1-02) and
  `contracts.json` (C6-03) are stale vs dirty producers. Both fixes are inert
  until `make normalize` at merged HEAD; no gate compares emitted keys to
  producer schema. Do not regen inside symlinked worktrees (AGENTS.md).
- **Dual-authority BLOCKER for Contract 1:** until one contract-money source
  wins and `game_data.gd` consumes/copies `reward_money`, thieves_den pays £0
  against authored £1000.
- **B4-01 STILL_UNVERIFIED** carried (audit2_coop §B4-01) — cross-ref only,
  not relitigated here.
- **NOT VERIFIED by execution (no Godot runs this leaf-set):** every test pin
  cited (incl. `test_payout_guards_07.gd` 07F-34/36/38); C6-L1-01 UE Original
  semantics; C6-L1-04 auto-convert semantics; C6-L1-09 UtilityBox marker
  census; fairy percent-vs-weight (NEEDS-DEEPER, §2c); quest-cap charging
  (NEEDS-DEEPER, §3b); timeout kept-ratio semantics (C6-05).
- Dirty-tree note: `mission_controller.gd` dirty diff = FTUE-complete marking
  + comments only; `game_data.gd` dirty diff threads curve extrapolation —
  `CT_XPToLevel` authors Constant both ends, thresholds unchanged.
