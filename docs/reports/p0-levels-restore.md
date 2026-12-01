# P0 levels restore — 2026-12-01

## Triage (confirmed on entry)

- `game/data/generated/levels/` contained **0** `*.tatlevel.json` files: only
  `_mid_unresolved.json` (216 B, 0 records) plus the 11 empty map subdirs
  (`Art/ Buildings/ Cinematics/ Developers/ FTUE/ Guildhall/ Menus/`
  `MissionLobby/ OldManor/ ThievesDen/ ThievesDenTest/ Transition/`).
- `extracted/` intact at **7.4 G**; `game/data/generated/` otherwise intact
  (gameplay, tables, materials, nav, audio, etc. all present).
- Generated data is gitignored (`git check-ignore` confirms), so there was
  nothing to restore from git.
- `/home` at **99 %** (62 G avail on 3.8 T); `/tmp` 66 % with `/tmp/opencode`
  at 21 G (left untouched — owned by other lanes, do NOT delete blindly).
- Suspect code: `tools/parse_tables.py:1959-1961` — `extract_levels()` unlinks
  **every** `*.tatlevel.json` first, then regenerates.

## Cause hypothesis

`extract_levels()` is **crash-unsafe by construction**: the stale-delete loop
(lines 1959–1961) runs before any new file is written. Any abort between the
unlink pass and the rewrite pass (OOM-kill, disk-full write failure, `Ctrl-C`,
power loss, `make normalize` failing in a later producer is irrelevant — the
delete already happened) leaves exactly the observed state: subdirs survive
(`mkdir exist_ok` recreates them), `_mid_unresolved.json` survives (written at
the end by a different code path / zero records), and all 107 level payloads
are gone. The 99 %-full `/home` makes a disk-pressure / failed-write abort the
leading hypothesis; a killed `make normalize` run in a worker that (against
AGENTS.md) regenerated shared data is the runner-up. No evidence was found of
deliberate deletion.

## Crash-safe note for `extract_levels()` (recommended fix, NOT yet applied)

Pick one before the next producer change:

1. **Write-temp-then-rename**: write each new payload to
   `<name>.tatlevel.json.tmp` and `os.replace()` over the old file only after
   a successful write + JSON validation. A crash then leaves old-or-new, never
   nothing.
2. **Delete-after-write**: build the full new set under `levels/.new/`, fsync,
   then swap directories (or delete each stale file only after its replacement
   is on disk).
3. **Minimum**: move the stale-delete loop to *after* the regeneration pass,
   deleting only files not in the newly written set. The minimum alone still
   requires the temp-file + `os.replace()` write path: every payload
   (rewritten or new) must go to a temporary file in the same directory with
   a subsequent `os.replace()` onto the destination, so a partial write never
   leaves a truncated `*.tatlevel.json` in place. Recovery from an
   interrupted write remains re-extracting the affected level.

Also consider a pre-flight disk-space check (`shutil.disk_usage`) that fails
closed before the unlink pass. Any producer change must be followed by
`make normalize` + `make audit-refresh-stamps` with REASON+APPROVED_BY and a
full gate re-run at the merged HEAD.

## Restore procedure (executed, integrator-only per AGENTS.md)

1. `pgrep -af godot` — a foreign `probe_s12_spawn_ab.gd` run (PID 128174,
   under `/tmp/opencode/tat2-godot.lock`, timeout 850 s) was active on entry.
   Waited on the lock; proceeded only after `NO_PROBE` / `NO_GODOT_SCRIPT`.
   No `game/` edits while Godot runs (rule 2).
2. Did **NOT** run `make extract` (extracted intact).
3. Minimal regen (not full `make normalize` — no cross-producer doubt; every
   other generated family present and audit later confirmed the baseline):
   `python3 tools/parse_tables.py` → `Normalized 107 level JSONs ->
   139838 mesh instances, 2142 lights (stale_removed=0)`.
4. `tools/godot --headless --path game --import` once → exit 0.
5. No commit: regenerated files are gitignored; `git status --short` shows only
   pre-existing entries (`M docs/NEXT_SESSION_PROMPT.md`, two untracked
   reports, `game/probe_spawn_trap_tmp.gd` — all foreign, untouched).
   `make audit` passed against the committed baseline, so no
   `audit-refresh-stamps` was required.

## Verification evidence (HEAD `bb1fc88`)

| Gate | Result |
|---|---|
| regen | `107` files, `du 46M game/data/generated/levels` |
| `make audit` | `AUDIT PASS`, baseline matches, exit 0 |
| `probe_collision_authored.gd` | `COL_MAPS PASS maps=3 min_coverage=0.869 dropped=0 planar_skipped=2 coverage_ppm=868852`, `no_record=0` all maps |
| `probe_lock_inventory.gd` | `LOCK_INVENTORY PASS`, `applied=162 containers=152 door_nodes=10 state=APPLIED` |
| `make test` | `SUMMARY: fails=0`, exit 0 (suites through 126) |

Pushed nothing to `main` (nothing tracked changed). Tree ready for workers.
