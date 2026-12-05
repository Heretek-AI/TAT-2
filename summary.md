# w4-producers — summary (audit-20261204-wave4)

## What was done

Replaced the invented/hardcoded producer values in H-H25–H-H28 with authored
UE 5.5 data, added `tools/test_wave4_producers.py` (63 checks, all passing),
and triaged the oversized parser census into `tools/parser_ignored_params.json`
with explicit carried reasons. No generated data was hand-edited; no
`make normalize` / `audit-refresh-stamps` / `check-fast` / `audit` /
`gate-ratchet` was run in this worktree (generated tree is a symlink to the
main checkout and was never written — `git status` in both trees confirms).

- **H-H25 `tools/parse_spawners.py`** — new `authored_*()` readers with
  fail-closed shape asserts: `heal_fraction 0.33 x HealthMax`
  (`extracted/json/Gameplay/Combat/Common/GE_HealthPickup.json`
  AttributeBasedMagnitude), `throw_speed_m_s 23.0`
  (`GA_HoldThrowable.json` MaxSpeed 2300.0), `impact_noise_m 15.0`
  (bottle emits `AI.Stim.Hearing.ProjectileImpact` per
  `BP_Throwable_Base_Projectile.json`; `DT_HearingStimProperties.json`
  ProjectileImpact MaxRange 1500.0 cm). The three `approximations` entries are
  gone; `ammo_refill_amount` / `civilian_walk_speed_m_s` / `civfemale_clips`
  stay as documented.
- **H-H26 `tools/parse_settings.py`** — new `ini_awards_and_slots()` reusing
  the `parse_project_ini` grammar: `xp_authored_awards` (LevelUpXP 500 …
  CoopXPMultiplier 1.5, Easy/Normal/Hard 1/2/3) and `slot_cost_basis`
  (DT rows author 1/1/1 with UseOverride=false; ini authors
  `DefaultLootSlotSize [1,1,3]` under `[TATLootSettings]` ONLY —
  `TATPlayerInventorySettings` carries no slot array, verified live; the
  index-to-tier mapping is unproven so `slot_cost_port {1,3,1}` stays a
  RETAINED port default). `amounts_note` no longer claims no amounts exist.
  `tools/parse_project_ini.py` — docstring only (5-section scope + carry
  pointer, ETATDifficulty occurrence counts 10/8/6); payload byte-identical
  (verified no drift vs generated). `coop_provenance.json` — dropped the false
  "parsed but never awarded" claim; cites the live awarded path
  (`save_system._coop_bonus` via `Progression.coop_xp_multiplier()` from
  CoopXPMultiplier=1.5 when peers>1 or ENet `is_coop`).
- **H-H27 `tools/parse_contracts.py`** — `Mission.OldManor.LootTheRoom` added
  to `LOOT_GOAL_QUESTS` + `SIDE_MISSIONS`; ladder `[4000,6000,8000]`
  (node→amount is Node_16=4000/Node_15=6000/Node_17=8000; `qg_loot_goals` now
  ladders by amount ascending with the difficulty-order rationale documented —
  the runtime indexes `goals[difficulty-1]`, and no authored node→difficulty
  link exists). Side row durations `[4500,1800,1500]`.
  `tools/parse_quests.py` — `load_oldmanor_briefings()` reads
  `Maps/OldManor/QuestGraphs/ST_Missions_OldManor_Clues.json`
  `.Briefing.VarN` variants (Vault 5 / Set 5 / LootTheRoom 4, verbatim keys
  incl. the authored `Oldmanor` lowercase-m spelling) with `text`=Var1
  (documented port default; no authored selector found) and
  `load_matchquest_facts()` emits all 12 `ST_MatchQuest_Facts_OldManor.json`
  rows with DT_OldManor_Facts metadata. All 3 OldManor missions now
  `briefing_present=true`; validation PASS. The authored Vault `{Item}`
  placeholder (all 5 variants; runtime substitutes durations only) is carried
  via explicit `CARRIED_UNKNOWN_PLACEHOLDERS` + payload
  `runtime_substitution_gap` + validation `carried` report — the gate still
  fails on anything not explicitly carried.
- **H-H28 `tools/parse_devices.py`** — vault family `slide_seconds` derived
  from `BP_VaultDoor_Sliding_C TimelineTemplate.TimelineLength` (all four
  authored variants measure 8.0; fail-closed if absent) instead of the `8.0`
  literal; `MaxLockLevel 4` now read from the vault class merged CDO (same
  value as before — the class inherits `BP_OSESimpleWindow_C` — but correctly
  sourced). `noise_alarm.metric` drops the hardcoded
  `trigger_overrides: 11` / `trigger_nulls: 125` census-as-metric keys; keeps
  numeric `trigger_seconds: 0.5` with its authored source (11 placed
  overrides; class CDO default not in capture; 125 null-carry use the runtime
  fallback — live census re-verified). `parser_ignored_params.json` — moved
  `SlideDistance` + `_triggeringDuration` to reviewed (147 unreviewed remain),
  added the `parse_project_ini` ledger (3 covered + 25 carried TAT tuning
  sections, every ini TAT section accounted for) and `unparsed_ue_systems`
  (GA 181 files, AnimMontage 213 files, TimelineTemplate 67 files,
  materials 1122, lockdown/ambient partial, BPP skip by design, BP_Puddle)
  each with an explicit carried reason.

## What was NOT done / carried

- `parse_project_ini.py` payload unchanged by design: `test_parse_project_ini.py`
  (not owned) pins the 5-section output; full ~25-section parsing is Wave-5+
  ledger carry.
- ETATDifficulty indices + slot index-to-tier mapping stay `unproven`
  (no enum dump in this checkout); no indices invented.
- OldManor Vault `{Item}` substitution needs a UI-lane runtime decision.
- OldManor briefing variant selection (Var1 default) needs the authored
  selector if one exists.
- `docs/reports/spawners.md` (tracked, not owned) still documents the old
  approximations — needs an integration touch-up.
- `run_tests.gd` block 48 (integration-owned) pins the OLD spawner
  approximations (12.0/10.0/full-heal) and will fail after regenerate —
  integration must update it with the authored values.

## Checks run (exact)

- `python3 tools/test_wave4_producers.py` → `PASS: 63 checks` (new).
- `python3 tools/test_parse_contracts.py` → PASS checks=9; `test_parse_project_ini.py`
  → PASS 30; `test_parse_devices.py` → PASS 21; `test_parse_devices_coverage.py`
  → PASS 3; `test_parse_tables_lockdown_ambient_262.py` → PASS 12;
  `test_parse_tables_require_variant.py` → PASS 15; `test_census.py` → PASS;
  `test_check_consumers.py` → PASS 28; `test_manifest_audit.py` → PASS 18.
- Full `tools/test_*.py` loop: only `test_producer_cli.py::parse_contracts --check`
  fails, solely because generated data predates the new output (expected —
  see handoff). `game/` scripts untouched, so no `check_scripts_compile.gd`.
- `--check` drift set after my change (expected, for integration's normalize):
  spawners.json, loot_settings.json, quests.json, contracts.json,
  devices_runtime.json. `project_settings.json` verified NO DRIFT.

## Handoff to integration (exact producer list + expected changes)

- Regenerate on the main checkout at merged HEAD: `parse_spawners`,
  `parse_settings`, `parse_quests`, `parse_contracts`, `parse_devices`
  (in Makefile NORMALIZERS order) — 5 drifted outputs listed above.
- Then `make audit-refresh-stamps` with REASON/approved-by (baseline moves:
  audit_baseline coverage/contracts/devices; contracts 16→16 rows but +1 loot
  ladder +1 side row; quests briefings 3→6; spawners authored block).
- Update `run_tests.gd` block 48 approximations to authored (0.33/23.0/15.0),
  touch up `docs/reports/spawners.md`, and re-run the one gate.
- `w4-interact-devices` coordination: `parse_tables._authored_lock_fields`
  already emits `key_tag` from `KeyTag.TagName` — no producer gap found on
  this side; no change made pending their proof.
