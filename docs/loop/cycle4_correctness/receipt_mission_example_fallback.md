# Receipt — `Mission.Example.*` map-fallback warnings (`game_data.gd`)

- **Head investigated:** `08415d5be2cd026fb71a4283727881a4447922e6` (live `git rev-parse HEAD`).
- **Scope:** read-only. No code edits, no Godot run, no `make run` reproduction —
  the user's live-log finding is taken as given; every claim below is static
  evidence from `extracted/json`, `game/data/generated`, producers, and docs at
  this HEAD. Runtime re-verification belongs to the fix wave.
- **Finding:** `game_data.gd` logs
  `map fallback (unrecognized mission row routes to example)` for
  `Mission.Example.Multi`, `Mission.Example.Vault`, `Mission.Example.Clue`
  (`_mission_map_id` ~`:1265`, called from `_load_missions` ~`:1324`).

## Verdict (one line per row)

| Row | Verdict | Authored map declared? |
|---|---|---|
| `Mission.Example.Multi` | **EXAMPLE-ONLY** | No — `QuestGraph.AssetPathName == ""` |
| `Mission.Example.Vault` | **EXAMPLE-ONLY** | No — `QuestGraph.AssetPathName == ""` |
| `Mission.Example.Clue` | **EXAMPLE-ONLY** | No playable map — dev-localization graph `/Game/Developers/JCamera/QG_Localization_Map` (producer `map_id="developers"`, no loaded level) |

All three rows genuinely exist in the authored dumps (not MISSING-DATA), and
none declares a playable mission map (not AUTHORED-MAP-EXISTS). The fallback
*routing value* (`"example"`) is correct; the *warning* is noise because these
three authored template rows are not registered as known-example in
`_mission_map_id`. Honest fix: register the three ids explicitly there so only
truly unknown rows warn (spec in §5). No gameplay behaviour changes.

## 1. Ground truth — authored rows exist; none declares a mission map

Source table is `DT_Missions_Example` (rows surface in runtime via the
`CDT_Missions` composite). Extracted (UE dump, `Rows` keyed by row id):

- `extracted/json/Gameplay/Quests/DT_Missions_Example.json:15` —
  `"Mission.Example.Multi"`, `:22-23` `"QuestGraph": {"AssetPathName": ""}`,
  Title `"Multi Steal"`, durations `5400.0 / 3600.0 / 2700.0`.
- `extracted/json/Gameplay/Quests/DT_Missions_Example.json:45` —
  `"Mission.Example.Vault"`, `:52-53` `"QuestGraph": {"AssetPathName": ""}`,
  Title `"Vault Steal"`, durations `5400.0 / 3600.0 / 2700.0`.
- `extracted/json/Gameplay/Quests/DT_Missions_Example.json:75` —
  `"Mission.Example.Clue"`, `:82-83`
  `"AssetPathName": "/Game/Developers/JCamera/QG_Localization_Map.QG_Localization_Map"`,
  Title `"Clues"`, durations `5400.0 / 3600.0 / 2700.0`.

Composite membership: `extracted/json/Gameplay/Quests/CDT_Missions.json:11-12`
lists `DataTable'DT_Missions_Example'` (`/Game/Gameplay/Quests/DT_Missions_Example.0`)
first among `ParentTables`; the same three rows appear at
`CDT_Missions.json:37,67,97`.

Generated copies (producer output, identical row values) agree:

- `game/data/generated/tables/Gameplay/Quests/CDT_Missions.json:5,35,65`
  (Multi/Vault/Clue) and `…/DT_Missions_Example.json:5,35,65` — Multi/Vault
  `QuestGraph.AssetPathName == ""`; Clue
  `"/Game/Developers/JCamera/QG_Localization_Map.QG_Localization_Map"`.
- `game/data/generated/gameplay/quests.json` missions block (`:1040-1102`):
  Multi `{id, map_id:"", quest_graph_ue:"", quest_graph_exists:false}`,
  Vault `{id, map_id:"", quest_graph_ue:"", quest_graph_exists:false}`,
  Clue `{id, map_id:"developers", quest_graph_ue:"/Game/Developers/JCamera/QG_Localization_Map.QG_Localization_Map", quest_graph_exists:true}`.
  Producer warnings in the same file: `warnings[5]`/`warnings[6]`
  "Mission.Example.Multi/Vault has no QuestGraph (example/template row)";
  `warnings[4]` "Mission.Example.Clue (developers) has no loaded map levels;
  CLS placement validation skipped".

Clue's graph is real on disk but is a developer localization/clue-set graph,
not a level: `extracted/json/Developers/JCamera/QG_Localization_Map.json:4,7`
(`Name`/`Package` `/Game/Developers/JCamera/QG_Localization_Map`), containing
`TATQuestGraphClueSetNode`s over `CLS_OM_AllCLues_Set` — no `World`, no map
package. There is no authored level for any of the three rows to route to.

Contrast — the other eight `CDT_Missions` rows all declare `/Game/Maps/…`
graphs and hit a router branch: `Mission.Guildhall.*` ×3 →
`/Game/Maps/Guildhall/QG_*`; `Mission.OldManor.*` ×3 →
`/Game/Maps/OldManor/QuestGraphs/QG_*`; `Mission.Tutorial.Single` →
`/Game/Maps/FTUE/QG_FTUE_Single`; `Mission.Tutorial.ThievesDen` →
`/Game/Maps/ThievesDenTest/QG_ThievesDen_Intro` (all verified in the
`CDT_Missions.json` rows above and `quests.json` `map_id` values
`guildhall`/`old_manor`/`ftue`/`thieves_den`).

Producer classification is already explicit — `tools/parse_quests.py`:

- `:128-138` `MAP_FOLDER_IDS` maps folder `Developers → "developers"`;
  `:209-216` `map_id_for_ue()` returns `"developers"` for `/Developers/` paths
  and `""` otherwise (no `/Maps/` segment).
- `:490-504` `load_missions()`: `map_id = map_id_for_ue(graph_ue) if graph_ue else ""`,
  and warns `"{id} has no QuestGraph (example/template row)"` when the graph is
  empty (Multi/Vault). Clue gets `map_id="developers"` with the
  no-loaded-levels warning.

Consumer disposition: `tools/consumer_allowlist.json:45-49` classifies
`tables/Gameplay/Quests/DT_Missions_Example.json` as `kind: "placeholder"` —
"Authored Mission.Example.* fallback rows the map checker uses when a sublevel
declares no mission record; not gameplay content" (see also
`tools/check_consumers.py:73`). These rows are authored *fixtures*, kept in
`missions`/`missions_by_id` (11 rows, `game_data.gd:83`) for completeness;
no consumer looks up map `"example"` or `"developers"`
(`get_missions_for_map` is called with real map ids, e.g.
`mission_controller.gd:3695`).

## 2. `_mission_map_id` logic — missing registration, not a missing map

`game/src/core/game_data.gd:1247-1266` (HEAD):

```gdscript
func _mission_map_id(row_key: String, row: Dictionary = {}) -> String:
	var low: String = row_key.to_lower()
	var graph: String = str((row.get("QuestGraph", {}) as Dictionary).get("AssetPathName", "")).to_lower()  # :1250-1252, Dictionary-guarded
	var hay: String = low + "|" + graph                                          # :1253
	if "oldmanor" in hay: return "old_manor"                                     # :1254-1255
	if "guildhall" in hay: return "guildhall"                                    # :1256-1257
	if "thievesden" in hay: return "thieves_den"                                  # :1258-1259
	if "ftue" in hay: return "ftue"                                              # :1260-1261
	if "tutorial" in low: return "ftue"                                          # :1262-1264
	_note_map_fallback(row_key, "unrecognized mission row routes to example")    # :1265
	return "example"                                                             # :1266
```

- Substring routing on `row_key + QuestGraph.AssetPathName`. There is no
  `example`/`developers` branch, so the three authored template rows
  necessarily fall through: Multi/Vault have empty graphs (nothing to match),
  Clue's graph mentions neither token (`developers/jcamera/qg_localization_map`).
- `_note_map_fallback` (`:1112-1126`) increments `map_fallback_count`, stores
  the row (cap 64), and `push_warning`s. This is the correct loud behaviour
  for a *genuinely unknown* row; the defect is only that three *known-authored*
  rows are not in the known set.
- Call sites: `_load_missions` (`:1324`, loads `CDT_Missions.json` first at
  `:1292`, dedups by id at `:1308` — so exactly one warning per row at boot;
  `DT_Missions_Example.json` is not itself in the `:1291-1297` file list, rows
  arrive via the composite), and `get_mission_plan` (`:1643`) which re-fires
  for Multi/Vault only (`quests.json` carries `map_id:""` for them; Clue's
  `"developers"` is non-empty so that path does not fire for Clue).
- Prior dispositions agree it is designed-but-noisy, not a wrong route:
  `docs/audit_line_by_line/04_levels_lighting_weather.md:395` (MINOR: substring
  routing, fallback `example` with counter, "Current 11 rows are unambiguous"),
  `:513` (perf log shows the three live firings; "accounting works as
  designed"); `docs/NOTES.md:173-175` (counts), `:191` ("example fixture rows,
  not the shipped Guildhall contracts"), `:422` (unchanged documented
  degradation).

## 3. dump2 / static-census evidence — no gap, no contrary disposition

- `docs/loop/dump2/` (`REPORT.md`, `missing107.md`, `unparsed86.md`,
  `static_gaps.json`): **no `Mission.Example` / `DT_Missions_Example`
  disposition exists** (grep negative; `static_gaps.json` "example" hits are
  the unrelated `example_type_files` schema keys). `REPORT.md:13-14` covers
  only the FTUE mission map (`Mission.Tutorial.Single`, not entered) and
  `:132` lists `UWorld` map identity as STATIC-ONLY — nothing claims an
  Example map. The rows are likewise absent from the missing-107
  (they are dumped; see below), so there is no dump-gap closer to name.
- `docs/loop/cycle_3/hunt/laneA_static_census.md`: no `Mission.Example` row;
  its only missions binding is `:858` (`parse_quests.py` ← `CDT_Missions`, 11
  mission rows → `gameplay/quests.json`). Census totals (`:103`) put
  `DataTable` at 64/64 dumped (100%) and Appendix B's missing-107 contains no
  Quests DataTable — `CDT_Missions`/`DT_Missions_Example` are extracted, full
  stop. Nothing in either document supports an authored playable map for
  these rows, and nothing lists them as missing data.

## 4. Per-row verdicts

- **`Mission.Example.Multi` — EXAMPLE-ONLY.** Authored row exists
  (`DT_Missions_Example.json:15`, CDT `:37`) with empty `QuestGraph` (`:22-23`);
  producer `map_id:""` + "example/template row" warning
  (`parse_quests.py:502-504`). No map declared → nothing for the port table
  to be missing. Fallback value `"example"` is the honest bucket; only the
  warning is wrong.
- **`Mission.Example.Vault` — EXAMPLE-ONLY.** Same shape
  (`DT_Missions_Example.json:45,52-53`; CDT `:67`). Its icon
  (`T_Glyph_MajorLoot`, `:70`) does not imply a map.
- **`Mission.Example.Clue` — EXAMPLE-ONLY.** Authored row exists
  (`DT_Missions_Example.json:75`, CDT `:97`) declaring a *developer*
  localization graph (`:82-83`, `/Game/Developers/JCamera/QG_Localization_Map`),
  producer `map_id="developers"` with "has no loaded map levels" warning.
  A graph path exists, but it is not a playable mission map (no World/level);
  routing it to `thieves_den`/`ftue`/etc. would invent a map, and routing to
  `"developers"` would create a phantom map bucket no consumer handles.
  Keep the `"example"` routing value; register as known-example.
- **None is MISSING-DATA:** all three rows are present in both
  `extracted/json` and `game/data/generated` (§1); dump2/laneA (§3) show no
  missing-package entry for them. No dump closer is needed.

## 5. Fix spec (for the strip/fix wave — do NOT apply here)

Test-first, one coherent change in `game/src/core/game_data.gd`:

1. **Register the known-authored ids** in `_mission_map_id`
   (`:1247-1266`), inserted after the `tutorial` branch (`:1262-1264`) and
   **before** `_note_map_fallback` (`:1265`):

   ```gdscript
   # Authored DT_Missions_Example template rows (CDT_Missions composite):
   # Multi/Vault declare no QuestGraph; Clue declares the Developers
   # localization graph — none is a playable map. Route to "example"
   # without the unknown-row warning (producer: parse_quests.py).
   if low in ["mission.example.multi", "mission.example.vault", "mission.example.clue"]:
       return "example"
   ```

   Exact-match (not `"example" in low`) so a future unknown row containing
   "example" still fails loud. Routing values are unchanged
   (`missions[].map_id`, `get_missions_for_map`, durations from the row);
   only the spurious `_note_map_fallback` firing disappears. Truly unknown
   rows keep warning+counting+`"example"` — this reconciles with BC-17
   (`docs/loop/cycle4_correctness/census_triage.md:174,308`: "fail-closed on
   unrecognized mission row", which targets *unrecognized* rows; the
   known-example registration is what makes "unrecognized" precise).
   Rejected alternatives: deleting/excluding the rows (breaks the authored
   11-row census and the `consumer_allowlist.json:45-49` placeholder
   contract); Clue → `"developers"` (phantom map, diverges from current
   data value, needs consumer handling that does not exist).
2. **Regression test first** (BC-17 names `game/tests/test_cycle4_data_freshness.gd`):
   assert (a) all three ids exist in `missions_by_id` with
   `map_id == "example"`; (b) after `_load_missions`, `map_fallback_count`
   contributes 0 for these rows (fails pre-fix at 3); (c) an unknown id
   (e.g. `"Mission.Bogus.Unknown"`) still returns `"example"` *and* increments
   the counter / appears in `map_fallback_rows` (fail-loud preserved);
   (d) `get_mission_plan("Mission.Example.Multi"/".Vault")` does not add a
   fallback firing (covers the `:1643` path).
3. **Smoke-scan fixture:** `build/qa/test_runtime_smoke_scan.sh:62`
   synthesizes this exact warning line as scanner input. In the fix wave,
   check the runtime-smoke allowlist/decider: either drop the synthetic line
   from the expected-warning fixture or keep it explicitly labelled as a
   scanner unit fixture (proving unknown-row warnings still classify as
   warnings) — do not leave it implying the warning still fires in real runs.
4. No producer/generated-data change needed: `parse_quests.py` output
   (`map_id:""` / `"developers"` + template warnings) is already correct;
   `make normalize` is not part of this fix.

**Explicit non-goals:** no change to durations, icons, `quests.json`, or any
mission-selection behaviour; no `main`-branch commit from this receipt.

## Evidence index

| Claim | Source |
|---|---|
| Row ids + empty/dev graphs + titles/durations | `extracted/json/Gameplay/Quests/DT_Missions_Example.json:15,22-23,45,52-53,75,82-83`; `CDT_Missions.json:11-12,37,67,97` |
| Generated parity | `game/data/generated/tables/Gameplay/Quests/CDT_Missions.json:5,35,65`, `DT_Missions_Example.json:5,35,65`; `game/data/generated/gameplay/quests.json:1040-1102`, `warnings[4][5][6]` |
| Producer map classification | `tools/parse_quests.py:128-138,209-216,490-504` |
| Placeholder disposition | `tools/consumer_allowlist.json:45-49`; `tools/check_consumers.py:73` |
| Router + fallback accounting | `game/src/core/game_data.gd:1112-1126,1247-1266,1288-1333,1643` |
| Clue graph is dev-localization, not a level | `extracted/json/Developers/JCamera/QG_Localization_Map.json:4,7` |
| dump2: no Example disposition / no missing entry | `docs/loop/dump2/REPORT.md:13-14,132` (+ negative grep over `missing107.md`, `unparsed86.md`, `static_gaps.json`) |
| laneA: DT 64/64 dumped; only `parse_quests` binding | `docs/loop/cycle_3/hunt/laneA_static_census.md:103,858` |
| Prior audits: designed accounting, fixture rows | `docs/audit_line_by_line/04_levels_lighting_weather.md:395,513`; `docs/NOTES.md:173-175,191,422` |
| BC-17 fix direction (unknown rows fail loud) | `docs/loop/cycle4_correctness/census_triage.md:174,308` |
| Smoke-scan synthetic warning fixture | `build/qa/test_runtime_smoke_scan.sh:62` |
