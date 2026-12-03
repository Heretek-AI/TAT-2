# Parsing coverage: consume TATSceneVariantConfig traits + flags (#287)

## Class consumed

`TATSceneVariantConfig` (`SV_*`, 222 extracted records under
`extracted/json/Maps/{Guildhall/Scenes,OldManor,Buildings,Templates}/`) —
the producer `write_scene_variants()` emitted only `_spawnerOverrides` and
`_spacePrivacy` and silently dropped two authored fields:

- `_sceneTraits` — 37 files: `MapVariation.SceneTrait.Open` (9),
  `QuestOnly` (21), `On` (3), `Difficulty.MasterThief` (4).
- `_simpleFlags` — 39 files, 12 distinct `MapVariation.SceneElement.*`
  tags: Lights (20), Vault (6), Guards (6), Civilian (4), Quest (3),
  NoMajorLoot (3), LootTheRoom (2), MajorLoot (2), SingleItem/Set/Moonlight (1 each).

Reverse-engineered semantics (Open/Closed/Quest triplets of the same
building, e.g. `SV_Apartment_Balcony_1A_{Open,Closed,Quest}`):

- `Open` marks the open-state variant (locks 25 % vs 75 % when Closed);
  `Closed` variants carry no traits/flags at all.
- `QuestOnly` marks variants that only make sense with quest content
  (all 7 Guildhall `SV_Quest_*_On`, 3 OldManor vaults, 15 Buildings/Templates
  Quest/NPC variants). Previously they were seed-selectable in any run,
  including quest-less free roam.
- `Difficulty.MasterThief` marks 4 Guildhall security variants as
  hardest-difficulty-only.
- `_simpleFlags` names elements unconditionally present in the variant state:
  the Quest state pairs `MajorLoot`/`Lights` flags with `Always` locks, the
  Off state pairs `NoMajorLoot` with a 50 % door chance. `Guildhall.*`/`Set`
  flags name quest content with no actor-side index (same class as the
  already-documented unmapped SpawnGroups).

Documented expansions (no invented content): flags are processed after all
overrides and win a direct conflict (an `Always` flag lifts a chance/`Never`
suppression, `NoMajorLoot` adds one); `QuestOnly` in free play and
non-matching `Difficulty.*` exclude a variant from seed selection while an
explicit `requested` id always wins; `Open`/`On` traits are informational.
`Templates/Scenes` and the `Buildings/*` interiors are still not spawned as
maps (unchanged) — the per-source building selection that already existed now
sees their traits/flags when a hosted source matches.

## Producer patch (`tools/parse_tables.py`)

`write_scene_variants()` emits `traits: [...]` and `flags: [...]` verbatim
per variant (empty arrays when the authored record has neither), plus a
null-guard on `space_privacy` (`None` → `""`; no current record hits it).

Generated-output diff (full 222-record regen into a private copy of
`game/data/generated`, shared tree untouched):

- `count` 222/222, every pre-existing key byte-identical (purely additive).
- 37 variants gain `traits`, 39 gain `flags`; size 44415 → 52495 bytes.
- Oldest statement preserved: Contract 02 still selects its 104 Guildhall
  variants (all trait-less or `QuestOnly`+`Difficulty`-gated, zero overrides);
  the 70 override records still live on the 33 Templates/Buildings variants.

## Consumer patch (`game/src/core/level_loader.gd`)

- `_sv_trait_allows()` + optional `context` on `select_scene_variants*`:
  `{"quest_active": bool (default true = historical behaviour),
  "difficulty": String ("" = unknown = no filtering)}`.
- Flag pass at the end of `apply_scene_variant_overrides()` (+ optional
  `context`, forwarded to the per-source re-selection): `Always` lifts a
  suppression for the flag's category, `NoMajorLoot` (the only
  Never-semantics flag in the corpus) adds one; doors follow the uniform
  `Always` = locked rule. Unmappable/unmatched flags count `unmapped`
  (fail-closed, never retargeted). New counters `flags_applied` /
  `flags_lifted`; `applied`/`categories` shared with overrides.
- `mission_controller.gd` passes
  `{"quest_active": not GameState.free_play,
  "difficulty": GameState.difficulty_label()}` to both calls. Only free-play
  runs change selection (QuestOnly excluded); every 3-/5-argument caller —
  including all existing probes — selects exactly what it did before.

## Tests

- `tools/test_parse_scene_variants.py` (new, stdlib-only, runs in
  `make test-producers`): 3 real-shaped fixtures → 12 checks.
  **Red-first:** fails on the unpatched producer (`quest traits verbatim
  (None)`), passes after (`SCENE_VARIANTS_TEST PASS checks=12`).
- `game/tests/probe_scene_variant_traits.gd` (new, headless, fixture seam —
  no generated data touched): 6 selection + 4 application assertions.
  Standalone run:
  `tools/godot --headless --path game --script res://tests/probe_scene_variant_traits.gd`
  (not wired into `run_final_gates.sh` / `gate_ratchet.json`: no gate-count
  or floor changes in this lane).
  Godot verification status: **not run — `/tmp/opencode/tat2-godot.lock`
  held by the serial 72-gate baseline for the whole lane**; the GDScript
  changes are back-compatible by construction (all new params optional with
  historical defaults; new counters additive) and must pass compile +
  `probe_scene_variant*` in CI before merge.

## Files

- `tools/parse_tables.py` — emit `traits`/`flags` (+ `space_privacy` null guard).
- `tools/test_parse_scene_variants.py` — new producer test.
- `game/src/core/level_loader.gd` — trait gate + flag pass.
- `game/src/missions/mission_controller.gd` — pass run context.
- `game/tests/probe_scene_variant_traits.gd` — new headless probe.
