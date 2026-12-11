# dump2 — Unattended reverse-engineering campaign: summary report

Branch `dump2` (forked from `origin/rewrite-2` @ `a9876d0f`) · 2026-12-11 ·
Owner-authorized, 100% scripted, no interactive play at any point.

Detailed evidence lives in [`REPORT.md`](REPORT.md) (rung table, coverage
matrix, per-run log D2E1–D2E111) and the pending Ghidra work in
[`GHIDRA_QUEUE.md`](GHIDRA_QUEUE.md). This file is the executive summary.

## 1. Verdict

**Static asset/data coverage is essentially complete. Live mission and
interaction coverage is partial. Native (binary) semantics are the main
unexplored frontier.**

| Rung | Verdict |
|---|---|
| 1. Mission tour (every map) | **Partial** — OldManor + Guildhall fully censused live; FTUE tutorial overlay proven; **FTUE_P mission never entered** |
| 2. Prompts / interactions | **Partial** — in-mission loot activation proven; door/device/clue not captured |
| 3. Teleport POIs | **Partial** — one walked loot POI per run (nav A* + links); raw memory teleports are camera-static |
| 4. Static gaps | **Met** — 107 missing + 86 unparsed dispositioned; 37/37 NEEDS-PRODUCER classes produced |
| 5. Native behaviours | **NEEDS-GHIDRA** — analysis running; 0 decompile queries executed so far |

## 2. Proven, with verbatim evidence

**Static census and producers**

- `census: total=12560 dumped=12453 missing=107 classes=132`
  (107 missing = 63 Test-only, 18 media side-channel, 15 Editor-only,
  9 consumed-via-other-path, **2 real content**: `BP_PhysicalCloth`,
  `C_Ranking_EscapeOrderBonus`).
- Root cause of all 107: `Makefile:64` dumps only `--filter 'Destructibles/'`;
  a single-asset `TatDump` export succeeds for every probed item (76 files).
- Unparsed classes: 86 dispositioned; **all 37 NEEDS-PRODUCER classes have
  offline producers**:
  `counts: {'behavior_trees': 1, 'blackboards': 1, 'env_queries': 11, 'anim_blueprints': 50} errors: 0`
  and `classes_with_data=33/33 packages=135 missing=[]`.
- Two Lane-A corrections proven: `GameplayAbilityBlueprint` is consumed via
  `parse_tables.py:5182` → `abilities_runtime.json`; `Texture2D` via
  `Exporter.cs Textures()` + `parse_materials.py:1248` (2,550 PNGs).

**Live census / StateTree series**

- OldManor mission: `GU 128416`, `objs 119075`, class ptrs `7315`,
  ST series `2875` rows with **500 `run=0`** across 20 objects.
- Guildhall mission: `GU 146423`, class ptrs `7429`, actors `8394`,
  **504 `run=0` rows** across 24 objects.
- Den/hub baseline: `GU ~72,243`, 288–297 ST rows, all `run=4` (no ticking AI).
- Every run: `leftover_game_procs: 0` and `owner state unchanged`.

**Interaction / UI (live)**

- `[F] [HOLD] TAKE PURSE` at 131.7/134.1 cm → 2 s hold → counter `0 → £45`
  (D2E48/D2E50) — the in-mission loot activation.
- Captured prompts: `JOIN GAME / TOGGLE MODE / TOGGLE DIFFICULTY` (CityMap),
  `CHANGE DECORATION` (Den deco, activation observed), `[F] COMPLETE CONTRACT`
  (Den, outro letter), FTUE tutorial modal + `[SPACE] CONTINUE`,
  `Looks like there's a note for ye.`.

**Capabilities built and verified**

- `live_actors.py`: FName-pool naming, per-actor census with transforms,
  player/controller resolution, save inspection (`FtueState` @`save+0x160`,
  contracts @`save+0x110`, `LastActiveContract` @`0x120`), map soft-path read
  (`BP_MapNode+0x460`), UFunction/instance locators.
- In-process `ProcessEvent@0x14135d0b0` calls via gdb: proven on
  `GetFtueState` (returned, no crash).
- Navmesh: TAT2NAV1 reader, A*, cross-tile TLinks (1,487 at 90 cm) and door
  links (284; OldManor `doors=178 with_polys=63`), moving the graph from
  18,538 to 20,852 edges.
- Save-backed contract write: `Contract.Main.1` `3 → 2`, `LastActiveContract`
  written, reflected in the Journal UI.
- Driver: plateau-gated settle, named census + `st_dumper` poll per stop,
  screenshot timeline (1 s resolution), double join ladder recovering the
  ~50 % timing flake.

## 3. Not proven — exact blockers

1. **FTUE_P (`/Game/Maps/FTUE/FTUE_P`)** — never entered.
   - `FtueState=1` suppresses the CityMap join entirely; the Den exit door is
     inert; the journal interactable only opens the journal.
   - Travel calls `ServerInitiateTravel` (25 B), `PlayerController::ClientTravel`
     (36 B) and `ServerInitiateTravelToWorld` (49 B, with a real 40-byte
     `TSoftObjectPtr<UWorld>` copied from `BP_MapNode+0x460`) all execute and
     leave the world unchanged.
   - `ServerInitiateTravelToWorld`'s `Func 0x14501d6b0` is a VM exec stub; the
     native early-out requires decompilation (project analysis in progress).
2. **Door / device / clue activation** — not captured.
   - Vault door `path_polys=0` (interior island); clue routes exist (22–33
     polys) but the walker wedges at 365.7 cm from a mid-route polygon
     (`final_dist` best 1,814.8 cm). Key-probe steering is not a navigator.
3. **Per-POI sweep** — only one loot POI per run; raw `RelativeLocation` writes
   change memory but not the camera (proven), so POI framing needs real motion.
4. **Native semantics** — loot percent/weight semantics, hearing decay law,
   quest slot-capacity charge path, StateTree tick body: all NEEDS-GHIDRA,
   listed with exact anchors in `GHIDRA_QUEUE.md`.
5. **Producers not wired into the game pipeline** — they write to
   `/tmp/opencode/dump2/static_extract/`; `make normalize` wiring is a fix-lane
   ticket (this lane is chartered no `game/` edits).

## 4. Artifacts

| Path | Contents |
|---|---|
| `docs/loop/dump2/REPORT.md` | Full rung table, coverage matrix, every run D2E1–D2E111, every closer |
| `docs/loop/dump2/GHIDRA_QUEUE.md` | One-time project restore + the two read-only decompile queries (anchors `0x14501d6b0`, `0x1411372c0`, `0x141137a60`, `0x141137ca0`) and what not to redo |
| `docs/loop/dump2/static_gaps.json`, `missing107.md`, `unparsed86.md` | Machine-readable and tabular static dispositions |
| `tools/re/offline_dump/dump2/drive.sh` | One-command mission driver (ladder, nav servo, snapshots, teleport hooks, gdb hooks) |
| `tools/re/offline_dump/dump2/live_actors.py` | Named census, player/controller, save/contract reader, nav A*/poly-hop, UFunction locator |
| `tools/re/offline_dump/dump2/nav_tlinks.py`, `nav_doorlinks.py` | Navmesh graph augmentation |
| `tools/re/offline_dump/dump2/extract_ai_graphs.py`, `extract_class_assets.py` | The 37 NEEDS-PRODUCER producers |
| `tools/re/offline_dump/dump2/gdb_call_ufunction.sh`, `gdb_travel*.sh` | In-process `ProcessEvent` callers |
| `/tmp/opencode/dump2/D2E*/` | Per-run logs, census JSON, screenshots (gitignored) |

## 5. Reproduce

```bash
# one mission run (clean prefix, double join ladder, loot activation)
LABEL=D2E — MAP_LABEL=oldmanor GAME_ARGS="-nosound -log" SECONDS=300 \
SNAP_TIMES="290" TIMELINE_SLEEP=1 \
CLICK_EVENTS="55::920,465" \
KEY_EVENTS="100:f,104:f,112:space,135:f,143:space,155:space,190:f,194:f,202:space" \
SERVO_EVENTS="55::BP_MapNode:10:1" AIM_ZOFF=40 AIM_EVENTS="96::BP_MapNode|185::BP_MapNode" \
NAV_WAIT_MISSION=1 NAV_FILE=game/data/generated/nav/old_manor.nav.bin \
NAV_EDGES=/tmp/opencode/dump2/nav/old_manor.edges.json \
NAV_SERVO_EVENTS="245::BP_LootActor_Minor" \
TAT_PREFIX=/tmp/opencode/tat2-dump2-prefix-clean \
bash tools/re/offline_dump/dump2/drive.sh
```

## 6. Currently running

Ghidra full analysis of `TAT-Win64-Shipping.exe` in a detached tmux session
(`ghidra_door`) on `/home/john/tat2_re_tools/ghidra_door`; log
`logs/analyze_stdout.log`. On completion, the two queued read-only queries
derive the native travel body and the `FName::FName(const TCHAR*)` ABI, which
unblock FTUE_P entry and the native-semantics rows.
