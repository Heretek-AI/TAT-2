# Lane E — IN-GAME DRIVER (cycle3 @9e90991a): menu → Den reached unattended

**Highest rung proved: Rung 2 (Den entry via PLAY click) + Rung 3 partial
(Den tour stops).** Rendered menu clicked PLAY at (920,465) → Thieves' Den
attic with player HUD; GUObjectArray grew 64,017 → 72,297 objects
(+151 distinct classes, +9th STC instance). Mission maps (Guildhall /
Old Manor / FTUE) were NOT reached by any arg or console path tried —
honest downgrade below. Prompts (Rung 4): static enumeration only;
no live prompt was synthesized (Den spawn is >1.75 m from every
interactable and no movement/teleport surface fired).

- Date: 2026-12-10 20:07–20:33 -05:00 · Driver: `tools/re/offline_dump/laneE/drive_mission.sh`
- Converter: `tools/re/offline_dump/laneE/census_to_re.py` · Evidence: `/tmp/opencode/huntE/` (E2/E3/E4/E4b + `re_*.json` + `coverage_E3vsE4b.json`)
- Pause condition honored at close: owner-play checks at 20:32:40 and
  20:33:05 showed `count=0` TAT exes (transient pgrep hits 1905667/1905674
  were the checker's own shell, gone by inspection), no real-Steam-install
  tree; no launch after that instruction. Rungs 3 (missions) / 4 remain
  `BLOCKED-BY-OWNER-PLAYING` for any further launch, on top of the
  automation blockers below.

## Rung verdicts

| Rung | Verdict | Evidence (verbatim) |
|---|---|---|
| 0 baseline | **PASS** | E3/E4b settle: `numobj=64017 components=8` plateau=2; E3 census `total=63775 distinct=6913` |
| 1 input synthesis | **PASS (click)** / FAIL (console) | E4b: `t=+57 xdotool mousemove 920 465 click 1` → `shot_click_55.png` = Den attic, `Johnny Cipher` HUD. `grave`+typed `open ...`+Return: zero effect (identical Den shot, census unchanged) |
| 2 mission start | **PARTIAL: Den only** | PLAY → Den resident (+8,280 objs). Guildhall positional arg = idle-identical census (below). `-ExecCmds=open/...` (Lane B R3/R3d): also 64,017/8 — never travels |
| 3 teleport tour | **PARTIAL: 2 Den stops** | E4b s110/s190 identical: `numobj=72297`, 9 STCs, `StateTreeComponents found: 9` (+1 `TATAISense_Sight @0x5e63b4c0` heap instance). No POI teleport fired (no working console) |
| 4 prompts | **STATIC ONLY** | Interact = **F** (`project.godot:145-150`, E=lean_right); range 1.75 m + LOS (`thief_character.gd:4033-4049`). Den spawn faces telescope/wardrobe/desk ~3–6 m away — prompt needs locomotion, which needs a working input path beyond clicks |
| 5 usable format | **PASS** | `re_E3-menu-idle.json` (63,775), `re_E4b-den-s110.json` (72,202), `coverage_E3vsE4b.json`; driver rerunnable one-command (below) |

## E3 scrutiny — DOWNGRADED (depth-0 defect 3)

E3 (`/Game/Maps/Guildhall/Guildhall_P` positional) log line
`done: LABEL=E3 map=Guildhall settled=1 plateau=2 snaps=2/2` is true as a
*driver* statement and false as a *reach* statement. Census delta vs idle
E4 and vs Lane B R1/R2/R3/R3d/R5: top-30 class_ptr sets **identical**,
counts identical within ±3 (18060 vs 18063), `world_class_instances=0`,
all 8 STC instances `run=4 Unset`, turret CDO `loc=[0,0,0]`.
**Verdict: args accepted, idle ceiling unchanged. Guildhall never loaded.**
Same standard downgrades Lane B R2 (Den positional) and R3/R3d
(`-ExecCmds=open`) — all 64,017/8 Unset.

The one real delta in this lane is E4b PLAY→Den: 64,017→72,297 GU
objects, distinct classes 6,913→7,064 (readable count; top-30 unnamed
because FNamePool discovery returned null in every cycle3 run),
9 STC-class instances vs 8, two polls 279/288 rows all `run=4`
(Den has 0 guards/turrets per static data — nothing to tick).

## Depth-0 defects — fixes (quoted)

**E2 cleanup `leftover_game_procs: 1` (defect 1).** Root cause: E2 was
launched into a collision — Lane B R2 (`tat2-laneb-prefix`, exe 1840816)
started 11 s after E2; E2's own exe died at settle (`FAIL: game died
during settle`), and `own_survivors()` matched *any* lane's exe via
`/proc/maps` (all lanes share `~/tat2-ref-build`). Fix in
`drive_mission.sh`: survivors scoped to recorded `EXE_PID` + own PGID
tree only; cleanup kills exe's own PGID too (reparented exe survives
launcher-group kill — Lane C lesson); zombie-aware confirm-loop;
other lanes listed informationally, never killed. E4b proof:
`leftover_game_procs: 0  (own prefix /tmp/opencode/tat2-lanee-prefix only; EXE_PID=1888868 PGID=1888691)`.

**E4 arithmetic bug + `snaps=1/2` (defect 2).** Root cause: TYPE_EVENTS
carried `92:grave` (single colon); `${ev%%::*}` returned the whole
string and `[[ $now -ge $at ]]` threw `arithmetic syntax error`, plus a
concurrent-lane kill at +153 s. Fix: `::*` presence + `^[0-9]+$`
validation on KEY/TYPE/CLICK times, malformed entries skipped loudly
(`WARN: malformed TYPE_EVENT skipped`). Rerun E4b clean:
`all 2 snapshots done`, `poll_s110 rc=0 rows=279`, `poll_s190 rc=0 rows=288`,
no arithmetic error, no FAIL.

## Exact blockers per failed rung

- **Console (Rungs 2–4 gate):** tilde (`grave`) never opened a console
  visibly in Shipping on Xvfb, and typed `open <Den>` + Return did
  nothing. `-ExecCmds=open/...` equally inert (Lane B R3/R3d).
  `DefaultInput.ini:117-118` binds `+ConsoleKeys=Tilde` but Shipping
  acceptance is UNKNOWN — likely disabled in Shipping build.
- **Mission entry (Rung 2/3):** PLAY lands in Den hub; Den→MissionLobby
  →prep→mission flow needs further menu clicks at unknown coordinates
  (screenshots only from menu + Den attic; lobby layout unmapped).
  Positional/`-ExecCmds` travel bypasses the Launcher and never loads
  a world (`world_class_instances=0` everywhere).
- **Teleport/prompts (Rungs 3–4):** no console ⇒ no `Teleport`/`ghost`;
  cheat manager exists statically (`BP_TATCheatManager`, `SpawnNPC`/
  `SpawnLoot`/`TutorialJump` in CXXHeaderDump) but no exec surface
  reaches it. UE4SS remains stalled/not-installed (Lane B §4).
- **Names:** FNamePool discovery null in all runs ⇒ class_ptr-keyed
  coverage only; named actor census needs the pool VA.
- **Serialisation:** concurrent B/C/E launches kill the newcomer
  (E1/E2 both died when another lane launched within ~15 s). Solo
  windows only; driver wait-polls ≤600 s and refuses (exit 4).

## One-command rerun

```bash
# Den entry (proved): rendered menu + PLAY click + 2 census stops (~270 s)
LABEL=E4b MAP_LABEL=menu-rendered GAME_ARGS="-nosound -log" SECONDS=270 \
SNAP_TIMES="110,190" CLICK_EVENTS="55::920,465" \
bash tools/re/offline_dump/laneE/drive_mission.sh
# convert:
python3 tools/re/offline_dump/laneE/census_to_re.py --label E4b-den-s110 \
  --census /tmp/opencode/huntE/E4b/census_s110.json \
  --gucensus /tmp/opencode/huntE/E4b/gucensus_s110.json \
  --series /tmp/opencode/huntE/E4b/series_s110.jsonl \
  --enum /tmp/opencode/huntE/E4b/enum_s110.txt
```

Static POI groundwork (Godot-m, ×100 = UE cm): Guildhall escape
`[40.49,36.58,-44.21]`, turret `[5.52,11.5,-27.26]`; OldManor escape
`[-32.43,16.5,-7.18]`; FTUE jewel `[0.96,2.03,-18.85]` (0 escape points);
Den playerstart `[5.67,41.16,270.69]`. Prompt strings: `[F] OPEN`,
`Steal %s`, `PICK LOCK (Lv %d)`, `Requires {Key} to Unlock` (leaf-cited).

## Cleanup proof

E4b final: `leftover_game_procs: 0 (own prefix only)`,
`owner state unchanged (excl. Steam LastPlayed drift, known-benign per Lane C)`.
Close-out check 20:32:48: `final_any_TAT=0`. No commits (per charter);
only this file + `tools/re/offline_dump/laneE/{drive_mission.sh,census_to_re.py}`.
