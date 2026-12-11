# Lane O live pilot runbook — dump2 driver reuse (one run, ~300 s)

**Lane:** Correctness Lane O prep (Depth-1 lead 06_ai_devices). **Verdict:
CAN-RUN-AS-IS** for launch + DT/NATIVE/ENGINE/INI[0] stamps. Two non-launch
BLOCKERs below (BP specs absent from CXX dump; DT stamp conditional on the
live RowMap walk) — neither blocks the run; both degrade to honest
`UNRESIDENT`/gap records, never guessed values (plan §5.1).

Sources: `runtime_oracle_plan.md` §4.1–4.3, `dump2_review_runs.md` harvest
H1–H25, `git show 62325559` (dump2 hardening), `tools/re/oracle_row_dump.py`,
`tools/re/offline_dump/dump2/drive.sh` (cited as `drive.sh:N`),
`tools/re/offline_dump/laneF/drive_mission_f.sh` (cited as `laneF:N`).
Coverage counts machine-counted this turn from
`docs/loop/cycle4_correctness/oracle_claims.jsonl` (252 rows).

---

## 1. Exact pilot command sequence

### Step 0 — offline pre-gates (no launch; ~1 min)

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B tools/re/oracle_row_dump.py --selftest
# expect rc=0 + "SELFTEST PASS: RowMap walk + fallback scan + CDO offsets …"
# (verified this turn, rc=0). Exit 2 = CXX headers missing -> BLOCKER, stop.
pgrep -af "godot|suite-171" ; pgrep -af tat2-dump2-prefix   # operator GPU/lane gate (see §3)
```

### Step 1 — mission entry (Terminal A; dump2 driver, F9 ladder timings)

```bash
LABEL=O1 MAP_LABEL=elway-manor GAME_ARGS="-nosound -log" SECONDS=300 \
SNAP_TIMES="205,255" SHOT_TIMES="130,150,165,180,195,210,230,255,272" \
CLICK_EVENTS="55::920,465" \
LOOK_EVENTS="80::150,10|100::150,10|117::120,15|126::60,120|138::20,80" \
HOLD_EVENTS="88::w:3|108::w:3" \
KEY_EVENTS="132:f,138:space,175:f,205:space,235:f,250:Return" \
FIND_NAMES="DT_HearingStimProperties DT_LootInfo_Quest DT_LootInfo_Minor DT_LootInfo_Major Default__BP_Player_Base_C Default__BP_Player_Thief_Spider_C AIC_GuardBase DA_AIStatesToSpeed_Guard DA_AlertnessSettings Default__BP_SecurityTurret_C Default__BP_Projectile_SecurityTurret_C Default__BP_PingActor_ScreenSpaceWidget_C Default__BP_TATPlayerState_C ATATSecurityTurret TATAISense_Hearing UTATLootSettings UTATUserSettings" \
bash tools/re/offline_dump/dump2/drive.sh
```

`drive.sh` discovers the PID (`game pid: N`, `drive.sh:284`), settles,
fires the scripted menu→Den→lobby→mission ladder, and at each snap runs
`snapshot()` (`drive.sh:326-362`: enumerate → census → gucensus → **12 s
st_dumper poll** `:338-341` → fname `--find $FIND_NAMES` `:344-348` →
actors → playerpos). Proof of mission residency = `fname_s205.json` census
(GU ≈128k, ticking StateTrees; Den ≈72k means the ladder missed — §4).

### Step 2 — oracle attach (Terminal B; starts at the s205 snapshot)

`process_vm_readv` readers are pause-free; a second reader concurrent with
`snapshot()` is the same mechanism every dump2 run already uses five times
serially. Start **immediately** when the log shows `snapshot s205` (the GU
walk inside `oracle_row_dump.py` is the slow part — `sd.collect_objects` +
per-name `name_of_obj`; do not wait for the snapshot to finish):

```bash
PID=$(grep -o 'game pid: [0-9]*' /tmp/opencode/dump2/O1/run_O1.log | tail -1 | awk '{print $2}')
# L1 — hearing table (own invocation: --row-struct is single-valued, see D4)
python3 tools/re/oracle_row_dump.py "$PID" \
  --find DT_HearingStimProperties --row-struct FTATHearingEventStimSettings \
  --out /tmp/opencode/dump2/O1/oracle_hearing.jsonl
# L2 — loot tables
python3 tools/re/oracle_row_dump.py "$PID" \
  --find DT_LootInfo_Quest DT_LootInfo_Minor DT_LootInfo_Major \
  --row-struct FTATLootInfo \
  --out /tmp/opencode/dump2/O1/oracle_loot.jsonl
# L3/L4/L5/L7 + native — one CDO invocation. CLASS = CXX-dump class name.
# Predicted gaps (measured, §2) still emit auditable UNRESIDENT/gap records.
python3 tools/re/oracle_row_dump.py "$PID" \
  --out /tmp/opencode/dump2/O1/oracle_cdo.jsonl \
  --cdo-fetch "ATATSecurityTurret|ATATSecurityTurret|_fireRate,_targetLeadingAmount,_targetDistanceUncertainty" \
  --cdo-fetch "Default__BP_SecurityTurret_C|ABP_SecurityTurret_C|_fireRate,_swivelAngle,_swivelSeconds,_targetLeadingAmount,_trackingRestrictions,_trackingAngleRestrictionYaw,MaxAge,LoseSightRadius" \
  --cdo-fetch "Default__BP_Projectile_SecurityTurret_C|ABP_Projectile_SecurityTurret_C|MaxSpeed" \
  --cdo-fetch "Default__BP_Player_Base_C|ABP_Player_Base_C|MaxWalkSpeed,JumpZVelocity,FirstPersonFieldOfView" \
  --cdo-fetch "Default__BP_Player_Thief_Spider_C|ABP_Player_Thief_Spider_C|CapsuleHalfHeight" \
  --cdo-fetch "Default__BP_TATPlayerState_C|ABP_TATPlayerState_C|InventorySlotMaxCapacity" \
  --cdo-fetch "Default__BP_PingActor_ScreenSpaceWidget_C|ABP_PingActor_ScreenSpaceWidget_C|PingDespawnTime" \
  --cdo-fetch "AIC_GuardBase|AIC_GuardBase_C|HearingRange" \
  --cdo-fetch "UTATLootSettings|UTATLootSettings|DefaultLootSlotSize" \
  --find TATAISense_Hearing UTATUserSettings
```

If this finishes early or a fetch dies with the PID, **re-run the same three
commands unchanged at the s255 snapshot** (second attach window). Outputs
are append-free (each run overwrites its `--out`; keep the s205 files by
renaming before a retry).

### Step 3 — 12 s st_dumper poll (L6 ENGINE + ticking proof)

The in-driver snapshot already ran exactly this poll (`drive.sh:338-341`).
Run the external top-up **only** if `series_s205.jsonl` is missing/empty at
attach time; otherwise skip (duplicate concurrent polls are harmless but
waste the window):

```bash
python3 tools/re/st_dumper.py "$PID" --duration-s 12 --interval-ms 250 \
  --out /tmp/opencode/dump2/O1/oracle_series.jsonl
```

This stamps L6 (`SpeedOfSoundSq` +0x88 via `st_dumper.read_hearing_sense`,
`st_dumper.py:305`; harvest H7 measured **0.0 in every dump2 mission run** —
a recorded gap, plan §4.2 L6) and re-proves ticking (`run=0 changes>0`, H9/H10).

### Step 4 — cleanup proof (after Terminal A exits 0; all three required)

```bash
grep -E "leftover_game_procs|owner state unchanged|done: LABEL=O1" /tmp/opencode/dump2/O1/run_O1.log
pgrep -af TAT-Win64-Shipping.exe   # expect: nothing of ours (other lanes untouched)
ls -l /tmp/opencode/dump2/O1/oracle_*.jsonl
```

D2E13 lesson (`dump2_review_runs.md` A14): a truncated log has **no cleanup
block** — absent proof lines = invalid run, never cite it as done.

### Deviations from plan §4.1 ladder — and WHY (proven vs assumed)

| # | Deviation | Why | Basis |
|---|---|---|---|
| D1 | `laneF/drive_mission_f.sh` → `dump2/drive.sh` (prefix `tat2-dump2-prefix`, Xvfb `:99`, out `/tmp/opencode/dump2/O1`) | dump2 is the proven successor: mission entries D2E3 (Guildhall, GU 146423) + D2E6, plus hardenings the F ladder lacks — steam.exe-wrapper PID skip (`drive.sh:263-270`, D2E1 root cause), stale X99-lock recovery (`drive.sh:170-180`, commit `62325559`), named dumps/teleport hooks (unused here) | **PROVEN** (H-rows) |
| D2 | `FIND_NAMES` expanded 1 → 17 names (full L1–L8 list) | s205 `fname` pass then records residency for every oracle target in one census; `--find` is word-split by design (`drive.sh:343-348`) | **PROVEN** mechanism; list from §4.2 |
| D3 | Oracle attach is an **external concurrent read**, not a driver hook | No oracle hook exists in `drive.sh` (`ACTOR_SNAP_TIMES` is declared `drive.sh:46` and never read — only `ACTOR_ONLY_CLASSES` is consumed `:353`; the snapshot always runs `live_actors`). Editing the driver is out of scope for this prep | Mechanism **PROVEN** (multi-reader `process_vm_readv`); attach latency **ASSUMED** — mitigated by starting at s205 + s255 retry |
| D4 | DT dump split into **two** invocations (hearing / loot) | `--row-struct` is single-valued and applies to *all* `--find` names (`oracle_row_dump.py:885-889,933-938`); hearing (`FTATHearingEventStimSettings`) and loot (`FTATLootInfo`) have different structs/validators (`:274-277`). One mixed call would mis-decode rows | **PROVEN** (code read) |
| D5 | L6 ENGINE read via `st_dumper` poll, not `oracle_row_dump.py` | The oracle tool has no sense reader; `st_dumper.read_hearing_sense` already reads +0x88 and the snapshot poll captures it every run (H7) | **PROVEN** |
| D6 | L8 placed instances: exact-name `--find` will miss suffixed instance names | `find_in_objects` is exact-equality on `name_of_obj` (`oracle_row_dump.py:325-328`); travelled turrets are `…_C_0`-style names. Instance evidence comes from the snapshot's gucensus/actors probes (H4/H5 pattern: 7 travelled turrets `_fireRate=1.0`). **0 claim rows affected** — claims name CDO/DA objects only | **PROVEN** (code + H4/H5) |
| D7 | BP/INI CDO fetches attempted but **predicted-gap** (see §2) | Measured this turn: `ABP_SecurityTurret_C`, `ABP_Player_Thief_Spider_C`, `ABP_PingActor_ScreenSpaceWidget_C`, `ABP_Projectile_SecurityTurret_C`, `AIC_GuardBase_C`, `UTATUserSettings` are **absent** from the CXX dump parse; `ABP_Player_Base_C`/`ABP_TATPlayerState_C` exist but none of the claimed fields are in their specs (e.g. `MaxWalkSpeed`, `JumpZVelocity` live on movement components, not the BP class). Plan §4.2 assumed header offsets were available | **PROVEN** (parse probe, §2) — producer NEEDS-DUMP, not a launch risk |
| D8 | Step-0 `--selftest` gate added before launch | Plan §4.3 already mandates it ("must pass before the live run"); §4.1 ladder omitted it. Verified PASS rc=0 this turn | **PROVEN** |

Everything else is verbatim plan §4.1: same ladder timings, same 300 s cap,
same s205/s255 stops. Fallback variant if s205 overruns the budget
(`timeline budget reached` before s255): re-run with single
`SNAP_TIMES="205"` + `DEADLINE_PAD=20` (the REPORT §7 guildhall-tour
pattern) — s205 evidence from the failed run still stands.

---

## 2. Claim coverage — this ONE run (252 rows, machine-counted)

`oracle_claims.jsonl` today: **DT_ROW 207 · BP_CDO_FIELD 29 · INI_SETTING 5 ·
NATIVE_CDO_FIELD 1 · ENGINE_GLOBAL 1 · BP_BYTECODE_CONST 4 · PORT_ONLY 5**
(all `oracle_result=UNRUN`).

| Class | Attempted live | Predicted stamped | Stays UNRESIDENT / EXCLUDED and why |
|---|---|---|---|
| `DT_ROW` | **207** (Hearing 108 = 54 rows × MaxRange+Severity; Quest 45 + Minor 30 + Major 24 = lootType) | **207 iff the walk validates live**; else 0 + UNRESIDENT records | Residency FIND-proven in dump2 for Hearing (F9/D2E3, A28) and Quest (D2E3 `0x37a45fd0`, A29); Minor/Major unproven until s205 `--find`. RowMap derived from dump (`RowStruct@0x28`, gap `0x50`, `derive_rowmap` measured) and the walk+fallback are selftest-proven **synthetically only** — live walk is the pilot's #1 unknown (plan §4.5 risk 1). Failure degrades to `UNRESIDENT`, never a guessed row (`oracle_row_dump.py:617-618`) |
| `BP_CDO_FIELD` ("BP_CDO") | **29** (turret 10, player-base 9, `AIC_GuardBase` 3, `DA_AIStatesToSpeed_Guard` 2, Ping 1, `DA_AlertnessSettings` 1, PlayerState 1, Projectile 1, Spider 1) | **0 predicted** | CXX specs absent/fields absent (D7, measured probe): every fetch emits a `class absent … (NEEDS-DUMP)` or `field absent` gap (`oracle_row_dump.py:637-639,644-647`). Nested claims (difficulty TMaps, ST13 overrides, `_EscalationStateToSettings`, `StatesToSpeeds`) would gap as non-scalar (`:668-671`) even with specs. Turret/player *values* still arrive via snapshot native probes (H1/H4/H5) — but diffing those against BP-CDO claims is `WRONG-OBJECT` (§2.3), so no BP stamp is taken from them |
| `NATIVE_CDO_FIELD` | **1** (`ORA-L5N`) | **1** | `ATATSecurityTurret._fireRate` spec present, scalar float @+0x580 (`TAT.hpp`, selftest-verified 0.5). Idle-ceiling resident. Re-read also re-confirms harvest H1 (native CDO 0.5) |
| `INI_SETTING` | **5** | **1** (`ORA-P25-0`) | `UTATLootSettings.DefaultLootSlotSize` is inline `int32[3]` @+0xe8 size 12: the scalar branch reads element 0 only (`oracle_row_dump.py:649-655`); `[1]`/`[2]` lookups miss → gap. `UTATUserSettings` class absent from dump → `C2-02-56/58` gap. P25-0 stamp is predicted, residency (`mission (loot init)`) still FIND-confirmed at s205 |
| `ENGINE_GLOBAL` | **1** (`ORA-L6`, via poll) | **1** (as gap-record) | `SpeedOfSoundSq` +0x88 read by every poll; live value measured **0.0** in all dump2 runs (H7). No static expected value exists → recorded as gap per plan L6, not a contradiction |

**Attempted live: 243** (207+29+1+5+1). **Predicted stamped: 210 best case**
(207 DT + 1 NATIVE + 1 INI + 1 ENGINE), **floor 3** if the live RowMap walk
fails. **Excluded by design: 9** — `BP_BYTECODE_CONST` 4 (`C2-05-07`,
`C2-05-08`, `ORA-P24`, `ORA-P28`; offline TatDump pins, `live.object=NONE`)
and `PORT_ONLY` 5 (`C2-05-38`, `C2-09-40`, `C2-09-41`, `C3-12`,
`ORA-PORTSPRINTFOV`; no UE object exists — never oracle-diffed, plan §2.2).
243 + 9 = 252 ✓. All 207 DT + 29 BP + ENGINE rows are `mission-only`/
`mission-only (Lane F F9)` residency (table field) — this run's Elway stop
is exactly that residency; the 1 NATIVE row is idle-ceiling.

---

## 3. Preflight checklist (exact guards, cited)

Driver-enforced (dump2 `drive.sh`, run it and these fire automatically):

- [ ] **Owner-playing hard stop, exit 5** — `owner_playing()` scans every
  `TAT-Win64-Shipping.exe` pid's maps for the real Steam path without
  `tat2-ref-build` (`drive.sh:79-92`); gate refuses launch (`:93-98`).
  Lane F twin: `laneF:74-92` (exit 5 at `:92`).
- [ ] **Other-lane wait-poll ≤600 s, exit 4** — `other_lane_active()`
  (`drive.sh:73-76`), poll loop (`:101-111`, `WAIT_S=600` `:37`).
  ⚠ **Driver gap:** the dump2 pattern lists
  `lanec/laneb/laneA/lanee/lanef` prefixes but **not `tat2-dump2-prefix`
  itself** (Lane F's pattern, `laneF:68-71`, likewise omits its own).
  Manual supplement (Step 0): `pgrep -af tat2-dump2-prefix` must be empty
  of any *other* O1/dump2 run before launching.
- [ ] **Own-prefix survivors gate, exit 4** — scoped to recorded
  `EXE_PID`/own PGID only (never bare maps-match; E2 root cause,
  `drive.sh:116-129`); preflight kill-scoped then refuse if any remain
  (`:135-145`).
- [ ] **Infra gates, exit 3** — Steam `steamwebhelper` running (`:147-150`),
  copied exe + Proton present (`:151-154`).
- [ ] **Copied-install only** — `REF_BUILD=~/tat2-ref-build` (`:59`),
  `EXE` under it (`:62`), prefix copied from compatdata only if missing
  (`:156-164`); owner exe hash + appmanifest fields + reg mtimes recorded
  before (`:165-167`) and compared after, excl. benign LastPlayed drift
  (`:234-242`).
- [ ] **Xvfb `:99` + stale-lock recovery** (`:170-188`; live-Xvfb check uses
  `pgrep -x Xvfb`, commit `62325559` — a *live* foreign `:99` still exits 3).
- [ ] **PID discovery** skips `steam.exe` wrappers/zombies, requires
  cmdline[0] = game exe (`:261-284`).
- [ ] **Budget cap** `SECONDS≤300` else exit 2 (`:53-56`).

Operator-only (driver cannot check these):

- [ ] **GPU free**: no suite-171/gate Godot tree alive (Step-0 `pgrep`).
  The driver serialises TAT prefixes only, never Godot/GPU.
- [ ] **`leftover_game_procs` gate after the run**: cleanup trap
  (`drive.sh:193-244`) prints `leftover_game_procs: N` (`:230`) — require
  `0` **and** `owner state unchanged` in the log (Step 4). Anything else =
  run not proven clean (D2E13 precedent).

---

## 4. Failure fallbacks per stage (exit codes 4/5 carry the hard stops)

| Stage | Signal | Fallback (exact) |
|---|---|---|
| Preflight | **exit 5** `BLOCKED-BY-OWNER-PLAYING` | **STOP.** Owner is playing the real install. Never kill/wait-out their tree; reschedule the pilot. No retry loop |
| Preflight | **exit 4** `BLOCKED-BY-LANE` (other prefix alive >600 s) or own survivors remain | Wait for that lane to finish on its own; **never** `wineserver -k` a foreign prefix. Re-run the identical command. If survivors are *ours* (stale D2E13-style), confirm the run log is truncated first, then scoped-kill own PGID only |
| Preflight | exit 3 (no steamwebhelper / exe / proton / live `:99` Xvfb) | Fix infra (start Steam online — owner-approved race only), re-check paths. Stale lock with no live Xvfb is auto-recovered (`drive.sh:178-179`) — safe to just re-run |
| Preflight | exit 2 (`SECONDS>300`) / oracle exit 2 | Fix env value / restore CXX dump (`tools/ue4ss/output/CXXHeaderDump`, `oracle_row_dump.py:904-908`). Oracle exit 2 = **no stamps possible** — do not launch until `--selftest` passes |
| Settle | `rc=1` ×12 / plateau WARN (`drive.sh:323`) | Non-fatal by design — snapshots still attempted. If `fname_s205` shows Den GU (~72k): mission entry missed (F8 ±1 aim). Fallback = re-run with the D2E3-proven Guildhall look chain (`146::-35,45|232::0,70` + its KEY set, REPORT §7). **Never** retry console/`-ExecCmds`/map args — proven inert (`drive.sh:7-8`) |
| Oracle attach | `FIND …: 0 resident` → `UNRESIDENT` record | Correct outcome, keep the record. RowMap walk empty → fallback scan → empty → `UNRESIDENT` (`oracle_row_dump.py:617-618`). **Never** hand-fill a value. PID died mid-dump → retry unchanged at s255; if still dead, abort pilot (evidence preserved in OUT dir) |
| Poll | `poll rc≠0` / 0 rows | Read `poll_s205.log`; re-run Step 3 externally if the game is still alive. `SpeedOfSoundSq=0.0` with rows present is the **expected** H7 gap, not a failure |
| Cleanup | `leftover_game_procs: >0` / owner-diff WARN | Driver already TERM/KILL-loops 10×2 s scoped (`drive.sh:206-230`). Manual: kill **own PGID only**, re-grep. Owner diff = inspect `owner_before/after.txt`; LastPlayed-only drift is benign (`:237-238`), anything else = stop and report |
| Any | Log ends mid-timeline, no cleanup block (D2E13 pattern) | Run is **invalid** — no proof lines, no citation. Re-run required |

**Downstream (unchanged from plan §4.4):** `oracle_hearing/loot/cdo.jsonl` +
snapshot `series_*.jsonl` → offline `oracle_diff.py` stamps
MATCH/CONTRADICTION per claim class tolerance (plan §5.2). This runbook
deliberately takes no verdict itself.

*No launch performed for this prep; the only execution was the read-only
`--selftest` gate (rc=0) and file/CXX-parse reads. GPU remained with the
suite-171 lane throughout.*
