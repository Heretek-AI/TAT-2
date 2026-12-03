# Parsing coverage: consume TATSpawnerComponent RequireVariant links (#262)

Follow-up to #287 / PR #316 (scene-variant traits+flags). That lane consumed
the variant records; this lane consumes the per-spawner side: the
component-level `_sceneRequirement` links that say which variant state a
spawner belongs to.

## Class consumed

`TATSpawnerComponent` component-level overrides — audit A2-ACTORS finding
(#262): "consumed only partially — component-level overrides dropped". The
marker/actor passes in `tools/parse_tables.py` read the *actor's* Properties
only (`_scene_requirement_tag` = ElementTag shape), so two authored axes on
the spawner component never reached the generated records:

- `_sceneRequirement` of `RequireVariant` shape — **241 map records**:
  113 Guildhall guard postings gated on `SV_Security_*` states, quest
  loot/safes/escape points/civilians gated on `SV_Quest_*_On`, plus 83
  OldManor guard postings still pointing at the Templates
  `SV_POI_Example_VaultA_Quest` default (stale/inherited reference with no
  OldManor meaning — see scoping rule below).
- `SpawnType` / `SpawnChancePercent` — **Always 212 / Disabled 156 /
  PercentChance 54 / UseSpawnGroup 13** (record-instances across arrays;
  237 distinct actors). Loot-container spawners (`BP_Manor_Bookcase_*`,
  `BP_ChestTrunk_MajorLoot_*`) reference their component under other keys
  (`TATContainerSpawnerMinor`, `_lockedSpawnerComponent`), so the
  `_spawnerComponent`-ref lookup misses them; an owner scan covers them.

Reverse-engineered semantics: the component requirement associates the
spawner with a variant state. A security posting gated on
`SV_Security_LowerCourtyardC` belongs to that courtyard state; a spawner
gated on `SV_Quest_*_On` (all `QuestOnly`) belongs to a quest run, not
quest-less free roam; `SV_Security_SecondFloorC` carries
`Difficulty.MasterThief` (hardest-difficulty-only posting).

## Producer patch (`tools/parse_tables.py`)

- `_spawner_component_fields(cprops)` maps one component's Properties to
  verbatim record fields: `require_variant` (short config name),
  `require_element_tag` (the 2 ElementTag+Variant records surface through the
  existing ElementTag path), `spawn_type`
  (`always|disabled|percent|group`), `spawn_chance_percent` (float). Keys are
  emitted only when authored; a malformed Variant ref yields no key.
- `_actor_spawner_component_fields(...)` resolves the component:
  `_spawnerComponent` ref first (the guard-parity resolution wins when
  siblings exist), then the owner scan when the actor owns exactly one
  field-bearing sibling. Zero or 2+ siblings yield `{}`; 2+ yields
  `ambiguous=True` so the caller counts instead of silently picking
  (`BP_LargeFancySafe_CombinationLock_C_1` genuinely disagrees across its
  two components).
- Marker (4), generic-actor (4b) and `spawn_elements` emissions merge the
  fields; `spawn_elements` admissions are unchanged (the `kind2 and
  actor_tag` gate is untouched — no new override-matching surface).
- Per-level `spawner_require_meta: {records, ambiguous}` is emitted only
  when non-empty; run totals print as
  `Spawner component overrides (#262): records=237 ambiguous=3`.

Generated-output diff (full `parse_tables.py` regen into a private copy of
`game/data/generated`, shared tree untouched; baseline = unpatched HEAD
regen into the same copy, so #316's traits/flags delta is excluded):

- 17 level files differ, **purely additive**: 0 modified values, 0
  record-set changes, 0 `spawn_elements` admission changes.
- `require_variant` added to 237 actors / 230 markers / 206 spawn_elements;
  `spawn_type` to 463 / 452 / 429 (always 661 / disabled 464 / percent 190 /
  group 29 record-instances); `spawn_chance_percent` to 60–72 records
  (20/25/50/55/70/75); 2 component-ElementTag `scene_requirement` additions
  (`Vault` — maps to no category, unmapped-safe).
- 249 record-instances reference `SV_POI_Example_VaultA_Quest` (all
  OldManor-sourced, Templates-scoped → unscoped at runtime, see below).

## Consumer patch (`game/src/core/level_loader.gd`)

- `_note_scene_element` carries `require_variant` / `spawn_type` /
  `spawn_chance_percent` from the marker into `scene_element_spawns`.
- `apply_scene_variant_overrides` adds a RequireVariant gate after
  overrides and flags (adds suppressions only, so nothing resurrects a
  spawner whose state is not selected). The selected set is the global
  active ids plus every per-source selected id — including override-less
  variants, because selection, not overrides, is the authority. A
  requirement naming a selected id spawns; a scoped requirement naming no
  selected variant suppresses the record's own `category|pos` pose
  (guard/civilian dicts, major/minor dicts, loot/door/civilian Vector3
  arrays all filter on the same suppress dict). A requirement naming no
  variant in the table, or a variant scoped to a different map than the
  spawner, is `unscoped`: historical spawn, counted, never dropped.
  New counters `require_variant_checked` / `_suppressed` / `_unscoped`.
- `spawn_type` / `spawn_chance_percent` travel ungated by design: gating
  `Disabled` now would empty Contract 02's major loot (its 104 selected
  variants carry zero lifting overrides — no path re-enables the 152
  Disabled major-loot spawners), so that axis needs its own lane with E2E
  re-measurement. Escape-point gating is deferred: `escape_points` is a
  position-only array with no suppression hook.

Measured shipped-run deltas (exhaustive over the 26 distinct required
variants in the regenerated payload):

- Quest runs at MasterThief/unknown difficulty: **zero delta** — every
  scoped requirement names an always-selected variant (sole-member groups;
  the two 2-member groups hold duplicate same ids, so the winner always
  matches).
- Non-MasterThief difficulties: **−1 Guildhall guard**
  (`BP_MissionSpawner_Character_C_1`, SecondFloorC, authored
  MasterThief-only). CI must confirm no gate asserts that posting.
- Quest-less free play: quest-variant civilian (3), vault-door (2) and
  major-loot (3) spawners suppressed — the intended fix (quest content no
  longer spawns quest-less). Escape points keep spawning (deferred hook).

## Tests

- `tools/test_parse_tables_require_variant.py` (new, stdlib-only, runs in
  `make test-producers`): 6 fixture shapes → 15 checks. **Red-first:**
  fails on the unpatched producer (`AttributeError`, no such helper), and
  the PercentChance case caught a real normalization bug in the first patch
  draft (`percentchance`); green after
  (`SPAWNER_REQUIRE_VARIANT_TEST PASS checks=15`). Full
  `make test-producers` loop passes (all `tools/test_*.py` exit 0).
- `game/tests/probe_spawner_require_variant.gd` (new, headless, fixture
  seam — no generated data touched): 2 selection + 6 application
  assertions (quest-run all-spawn, free-play suppression with exact
  counters, unscoped never dropped, cross-map unscoped, requested bypass).
  Standalone run:
  `tools/godot --headless --path game --script res://tests/probe_spawner_require_variant.gd`
  (not wired into `run_final_gates.sh` / `gate_ratchet.json`: no gate-count
  or floor changes in this lane).
  Godot verification status: **not run — `/tmp/opencode/tat2-godot.lock`
  held by the serial 72-gate baseline for the whole lane**; `gdparse` clean,
  `gdlint` clean, `gdformat` applied. The GDScript changes are
  back-compatible by construction (new params none; new counters additive;
  records without `require_variant` skip the gate) and must pass compile +
  `probe_spawner_require_variant` in CI before merge. `gdparse` on
  `level_loader.gd` reports only the pre-existing `set`-identifier failure
  also present on origin/main (verified identical via `git stash`).

## Files

- `tools/parse_tables.py` — component field mapping + owner-scan
  resolution + emission merge + `spawner_require_meta` accounting.
- `tools/test_parse_tables_require_variant.py` — new producer test.
- `game/src/core/level_loader.gd` — `_note_scene_element` carry +
  RequireVariant gate + counters + header docs.
- `game/tests/probe_spawner_require_variant.gd` — new headless probe.
- `docs/FIDELITY_GAPS.md` — scene-variants bullet extended.
