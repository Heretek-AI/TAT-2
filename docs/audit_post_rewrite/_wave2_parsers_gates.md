# Wave-2 adversarial re-verification — Domain 01 (parsers/tools) + Domain 08 (tests/gates/build)

- **Role:** Fresh Depth-1 Wave-2 verifier (zero-trust). No Wave-1 report trusted; every verdict below re-derived from live `file:line` + `git show/diff/log` at HEAD, cross-checked against Depth-2 leaves A/C (returned) and lead's own checks. Leaf B pending at this compile (see §5).
- **Repo state:** branch `rewrite`, HEAD `18d721b8980323ad43e1b08b1787477c43adef46` (`18d721b8`), base `db3ee7f2`. **Three tree states exist simultaneously** and must not be conflated (verifier-confirmed this turn):
  - `git diff db3ee7f2..HEAD -- tools/` = 10 files, 483+/496− (committed rewrite).
  - **Staged** (`git diff --cached`): `docs/REWRITE_SUMMARY.md` (new, 305 lines, **absent from HEAD** — `git show HEAD:docs/REWRITE_SUMMARY.md` → `fatal: …exists on disk, but not in 'HEAD'`), `build/qa/run_final_gates.sh` (+32/−24), `game/tests/run_tests.gd`, `game/tests/t08_material_checks.gd`, etc.
  - **Unstaged worktree** (`git diff HEAD`): `tools/parse_tables.py` (+139/−0), `tools/manifest_audit.py` (+42/−5), `tools/build_port_copy_table.py` (+47/−5), `tools/audit_baseline.json` (107+/105−), `tools/generated_key_contracts.json` (+50/−28), `tools/parse_materials.py` (+13/−1), `tools/parse_vfx.py` (+1/−1); untracked `tools/test_build_port_copy_table.py`.
- **Method:** read-only. No make/CI/QA/Godot runs (per brief). Runtime PASS claims therefore remain **not verified** where they depend on execution.
- **Wave-1 sources verified against:** `docs/audit_post_rewrite/01_ue5_parsers_tools.md` (105 lines, deadline compile, 4/6 leaves pending at its writing), `docs/audit_post_rewrite/08_tests_gates_build.md` (174 lines; Depth-1 rows + Leaf D closure appended post-deadline), `docs/REWRITE_SUMMARY.md` (staged), `docs/audit_line_by_line/01_*.md` / `08_*.md` (prior ledger).

## Verdict summary

| # | Claim (as briefed) | Verdict | One-line basis |
|---|---|---|---|
| 1 | 01: REWRITE_SUMMARY Wave-1 fixes are WORKTREE-ONLY for `parse_tables.py`/`manifest_audit.py`/`build_port_copy_table.py`/contracts/baseline (not on `18d721b8`) | **PARTIAL** | Core `parse_tables`/`parse_materials` fixes **are on HEAD** (`eb4d2b0f`); `EXPECTED_FILE_DECREASES`, `w3.` copy-table preservation, contracts refresh, baseline refresh, and `REWRITE_SUMMARY.md` itself are **not**. Blanket "worktree-only" is refuted; per-file split below. |
| 2a | 08: suite-96 fail-open (#455) | **CONFIRMED at HEAD (still open); fix staged-only** | HEAD `run_tests.gd:7846-7855` has no else-branch (non-Array → empty problems → PASS); HEAD `t08_material_checks.gd:80` still `print("SKIP:…")`. Fail-closed branches exist only staged. #455 still OPEN on GitHub. |
| 2b | 08: unbounded child launches (#455) | **CONFIRMED at HEAD; fix staged-only** | HEAD `_exec_bounded` count = 0, 9 bare `OS.execute` sites (`:7302,7969,7997,8024,8051,8094,8132,8149,8183`); staged converts them (10 hits incl. def). Note: 1 site already bounded at HEAD (`:8308` via `timeout`). |
| 2c | 08: ratchet/baseline movements | **PARTIAL** | `gate_ratchet.json`: **no movement at all** db3ee7f2..HEAD/staged/worktree (floors still `tracked=205/reachable=167/retired=38`, `compile.checked=361`, `run_tests.passes=444`) — Wave-1 "222/186/36 = floors" is **wrong**. `audit_baseline.json` devices drop (21→14/4118→2095) **is committed** (in `eb4d2b0f`, corroborated value, wrong-commit hygiene issue only); baseline *refresh* (25→23, 5028→5019) is worktree-only. |
| 2d | 08: deleted `run_p0a`/`run_p0b` gates migration | **CONFIRMED complete migration; deletion itself defective (Leaf B closure)** | Leaf B enumerated both old runners (28 + 40 names): final-72 contains 27+rename (p0a) and 39+rename (p0b); sole drop = `cream_red_proof` expected-fail → GREEN `test_w10a2_cream` by design. **No coverage lost.** Defect is deletion inside unrelated `18d721b8` + now-false header "`run_p0a…stay committed`" (`run_final_gates.sh:10-12` HEAD). Lead's interim "UNVERIFIED" is superseded (§6). |
| 2e | 08: `run_final_gates.sh` claims (regex markers etc.) | **CONFIRMED defect in staged tree; HEAD clean** | Staged converts 17 exact-count markers to `checks=[0-9]+` under literal `gate_marker` (`grep -Fq`, `:289`) — can never match; only 5 sites correctly use `gate_marker_re`. HEAD markers are literal and consistent. Staged final-gate run would fail every converted gate. |
| 3 | 01 P2 `parse_vfx.py:68` TEX_PREFERENCE **opcode** | **PARTIAL — opcode framing REFUTED; worktree-only change CONFIRMED; P2 TECH_DEBT stands retagged** | No opcode exists at `:68` or anywhere in `tools/` (grep). Real finding: worktree-only `("albedo",…)` → `("opacity","albedo",…)` tuple, no test, coupled to dirty `parse_materials.py`. Direction is *supported* by committed HEAD consumers (`sprite_tokens.gd:30` `STRONG_SLOTS=["opacity",…]`), so "UNVERIFIED—NEEDS UE5 DUMP" is overstated: repo-internal evidence decides direction; per-material census still owed. |

Severity counts are corrected in §4. **Wave-1 errors flagged:** (i) 01 §F blanket worktree-only framing overreaches (core parser fixes committed); (ii) 08 Depth-1 "verified-clean suite-96/bounded/222-186-36" rows describe the staged tree, not HEAD (Leaf D already superseded — lead confirms supersession is correct); (iii) brief's "opcode" label for claim 3 has no referent; (iv) 08 Leaf D tally line (2×P0) contradicts its rows (3×P0) — rows govern (see §4).

---

## 1. Claim 1 — REWRITE_SUMMARY worktree-only (PARTIAL)

Anchor (lead + Leaf A, identical): `git rev-parse HEAD` = `18d721b8…`; `docs/REWRITE_SUMMARY.md:3-8` says "Branch `feat/sprint-wave-3` … verbatim outputs observed on the working tree" — live branch is `rewrite` and the file is **staged-new, not in HEAD** (verified: `git show HEAD:docs/REWRITE_SUMMARY.md` fatal; `git ls-files --stage` shows it in index only). Any Wave-1 verdict must therefore split COMMITTED (`db3ee7f2..18d721b8`) vs STAGED vs WORKTREE per file. Wave-1 01 §F (`docs/audit_post_rewrite/01_ue5_parsers_tools.md:73`, P1 BAD_TEST_OR_GATE) is directionally right that the summary overstates landed-ness, but its per-file attribution is too coarse. Item verdicts:

### 1a. `tools/parse_tables.py` — REFUTED as "worktree-only" for Wave-1 fixes

REWRITE claims (`docs/REWRITE_SUMMARY.md:44-45,50`): `_load_dump()` counters + fail-closed `SystemExit`, scan-by-type, `BlueprintGeneratedClass` check, `basis_repaired` flag/count. All present **on HEAD**:

```
$ git show HEAD:tools/parse_tables.py | grep -n "_load_dump\|basis_repaired\|SystemExit"
28:# is counted and printed, and `_run()` raises SystemExit when the corrupt
33:def _load_dump(jf: Path, scan: str):
128:    # carries basis_repaired=True only when a column was non-orthogonal
198:        result["basis_repaired"] = True
269:            if isinstance(e, dict) and e.get("Type") == "BlueprintGeneratedClass":
1814/1819: raise SystemExit(…
```

Provenance (Leaf A, lead spot-confirmed): introduced in ancestor `eb4d2b0f` (`git log -S _load_dump` → only `eb4d2b0f`; `db3ee7f2:` 0 hits). The +139 worktree delta is **unrelated W5 candelabra wick-lift** (`_glb_wick_tips`, `import struct`, comment "Sprint Wave-3 W5 (live playthrough)…"), not Wave-1. `devices.json`/`state_speeds` emission is absent from both HEAD and worktree (deletion committed). **Verdict: Wave-1 parse_tables fixes COMMITTED; worktree delta is a separate W5 feature, itself uncommitted (P2 hygiene, not a Wave-1 false claim).**

### 1b. `tools/parse_materials.py` caps 241/27 + Tier-3 drop — REFUTED as worktree-only (committed)

REWRITE `:18-20,46` census `{authored: 779, fallback-ranked: 241, fallback-stem-direct: 27, none: 252}`, Tier-3 dropped to `none`. Committed diff `db3ee7f2..HEAD` adds exactly this: "Tier-3 category guess is DROPPED", `"fallback-ranked": 241`, `"fallback-stem-direct": 27`, category cap 0. Worktree delta (+13/−1) is only the W5 `DensityMap → opacity` branch (`parse_materials.py` worktree `:1413-1422,1478-1480`, lead-verified this turn). **Verdict: COMMITTED.** (Census *numbers* 779/252 remain execution-dependent — not re-run, read-only brief; code constants 241/27/0 are live-verified.)

### 1c. `tools/manifest_audit.py` — PARTIAL

- **Committed (`eb4d2b0f`):** devices-census move to `parse_devices.py`/`devices_runtime.json`; `tools/consumer_allowlist.json` pruned of `devices.json`+`state_speeds.json` entries (`git diff db3ee7f2..HEAD`: −14 lines, lead-verified). REWRITE `:50` "allowlist pruned 19→17" therefore stands at HEAD (entry count arithmetic not independently recounted this turn — Leaf A/B owed; deletion itself verified).
- **Worktree-only:** `EXPECTED_FILE_DECREASES` block (worktree `manifest_audit.py:~178-207`): floors `parse_tables.py/gen:gameplay ≥23 (from 25)`, `parse_gameplay.py/gen:gameplay ≥23`, `extract_audio.py/assets:ue/audio ≥5019 (from 5028)`, consumed in `_compare_baseline` (`:~1719-1730`). HEAD has only `EXPECTED_METRIC_DECREASES`; on HEAD any file-count decrease still fails closed (lead-verified: committed diff grep for `EXPECTED|floor` empty; worktree diff shows the new block + branch). Wave-1 01 §D (`:61`) described this mechanism correctly and labelled it WORKTREE-ONLY — **confirmed**. Floor arithmetic (25→23, 5028→5019) matches the baseline refresh in 1e; provenance vs regenerated outputs is execution-dependent (not re-run).

### 1d. `tools/build_port_copy_table.py` + `st_port.json` — CONFIRMED worktree-only

HEAD `build_port_copy_table.py` has no `existing_entries`/`w3.` preservation (grep empty, Leaf A); worktree adds `existing_entries` param + `w3.`-prefix preservation (`:85,91-99`). `tools/test_build_port_copy_table.py` untracked (`??`). Data: HEAD `st_port.json` 59 keys / 0 `w3.` keys vs worktree 90 / 31 (Leaf A count). REWRITE `:205-206,285` claims "33 literals … 59 → 92" — **numbers wrong against live worktree (90/+31, not 92/+33)**; Wave-1 08 Leaf D already flagged this as P2 UNVERIFIED_COUNT (`08:135`) — **lead confirms: claim refuted as stated, direction (worktree-only registration) confirmed.**

### 1e. Contracts + baseline JSONs

- `tools/generated_key_contracts.json` — **CONFIRMED worktree-only refresh**: HEAD still lists `gameplay/devices.json` (`:49`) and `gameplay/state_speeds.json` (`:154`), no `guard_ai.state_speeds`, no weather `camera_wetness`/`wind` (Leaf A); worktree (+50/−28) deletes both, adds `state_speeds` (`:76`), `camera_wetness`/`wind` (`:190,203`). `git diff db3ee7f2..HEAD` for this file is empty (committed diffstat, lead-verified).
- `tools/audit_baseline.json` — **split**: devices metrics move (21→14 families, 4118→2095 total, 4118→2376 sum; totals moved `parse_tables.py → parse_devices.py`) is **committed** (`db3ee7f2..HEAD` +8/−6, lead-verified verbatim below in §2c). The *refresh* (gen:gameplay 25→23 ×2, audio 5028→5019, sha churn; `git diff HEAD` 107+/105−) plus 2 attestation lines are **worktree-only**, paired with 1c's `EXPECTED_FILE_DECREASES`. HEAD baseline still records `files: 25` for `parse_tables.py/gen:gameplay` (lead-verified via `git show HEAD:…`).
- `tools/gate_ratchet.json` — **REFUTED as moved**: byte-identical HEAD↔staged↔worktree, no diff in any state (lead-verified; floors in §2c). REWRITE `:253-254` "ratchet floors remain the numeric pin" is therefore literally true and materially misleading (floors describe the pre-rewrite tree).

### 1g. `Program.cs:92` audio fail-closed gap — CONFIRMED at HEAD (lead-verified this turn, second nudge)

Wave-1 01 `:17` (PARSER_DEFECT P1): `needsUsmap` omits `audio`, yet `Exporter.Audio()` decodes packages. Lead re-verified live:

```
$ git show HEAD:tools/tat-extract/Program.cs | sed -n '92p;155p'
92:  var needsUsmap = new[] { "json", "tables", "textures", "meshes", "anims", "levels", "materials", "cubemaps", "nav", "probe", "all" };
155: return opt.FailOnError && ex.FailCount > 0 ? 1 : 0;
$ git show HEAD:tools/tat-extract/Exporter.cs:717-719 (sed 710,725)
  ForEach(Packages(p => p.EndsWith(".uasset") && (p.Contains("/WwiseAudio/") || p.Contains("/Audio/"))), "audio-pkg", f => {
      var pkg = _p.LoadPackage(f); …
$ grep -n "audio\|fail-on-error" Makefile
93: $(EX) audio                     # ← no --usmap, no --fail-on-error
64/112: json/cubemaps pass --fail-on-error (only stages that do)
```

Consequence chain (all three links live-verified): (i) without `.usmap`, `audio` does **not** hit the exit-2 gate at `Program.cs:93-96` (not in array) — it falls through to the `:97` WARNING branch; (ii) every `LoadPackage` then throws (unversioned types undecodable); (iii) exit stays 0 because `Makefile:93` omits `--fail-on-error` and `Program.cs:155` defaults to 0. REWRITE `:43` "decode commands exit 2 without a `.usmap`" is therefore **false for `audio`** (and `all` at `:128` includes `audio` in its expansion while the *gate* checks the literal token `all`, which *is* listed — `all` is gated, bare `audio` is not; the only tracked caller is `Makefile:93` bare). **Verdict: CONFIRMED P1 PARSER_DEFECT at HEAD `18d721b8`; fix = add `"audio"` to `needsUsmap` (`Program.cs:92`) + pass `--fail-on-error` at `Makefile:93` (or flip default). Live exit-code test NOT re-run (read-only brief) — code-path proof only.** This also refutes REWRITE `:43` as a blanket claim (cf. §1f).

### 1f. REWRITE_SUMMARY itself

Staged-new file presenting staged/worktree fixes in past tense ("landed", `:5-6`), wrong branch name (`feat/sprint-wave-3` vs live `rewrite`, `:3`), and dirty-tree numbers (compile count 369/370 vs HEAD-tracked 368 — see 08 Leaf D `:127`, lead concurs with its P1). **CONFIRMED P1** (Wave-1 01 §F severity stands), but scope narrowed: the P1 attaches to the *summary + staged/unstaged tail* (1c-tail, 1d, 1e-refresh, `parse_vfx`, `run_final_gates` regexes, suite-96/bounded flips), **not** to the committed parser core (1a/1b).

---

## 2. Claim 2 — Domain 08 gates (five sub-claims)

GitHub anchor: `gh issue view 455` → `{"state":"OPEN","title":"[P1][audit] Gates: suite-96 fail-open consumption; 9/10 child launches unbounded; CI ratchet skips log evidence"}` (lead-verified this turn). REWRITE `:283` ("#455 Fixed locally…") therefore overclaims at HEAD even before code inspection.

### 2a. Suite-96 fail-open — CONFIRMED at HEAD; fix staged-only

HEAD consumer (`git show HEAD:game/tests/run_tests.gd`, lines 7846-7855):

```gdscript
var t08_problems: Array[String] = []
if t08_raw is Array:
    for t08_s: Variant in (t08_raw as Array):
        t08_problems.append(str(t08_s))
t08_ll.queue_free()
await process_frame
if not t08_problems.is_empty():
    printerr("FAIL: 96 T08 materials: ", t08_problems)
    fails += 1
else:
    print("PASS: 96 T08 materials (…)")
```

Non-Array/error return → empty `t08_problems` → PASS. No else/fail-closed branch. HEAD producer half (`git show HEAD:game/tests/t08_material_checks.gd:77-81`):

```gdscript
if producer_data_current(db):
    _producer_output(ll, db, p)
else:
    print("SKIP: T08 producer checks — materials.json predates the T08 producer (integrator: make regenerate / make normalize, re-stamp the audit baseline)")
```

Print-and-return-empty = SKIP-pass (stale comment at HEAD `:26` "checks are SKIPped loudly" accurately describes HEAD code). Staged tree fixes both (lead-verified): `run_tests.gd` staged adds `"suite 96 returned no problem list (script error; fail closed)"` into `t08_problems`; staged `t08_material_checks.gd:80-84` appends `p.append("T08 producer data stale/missing: … (make normalize required)")`. **Wave-1 08 Depth-1 rows (`08:27-35,67`) claimed "FIXED, verified at HEAD" reading the staged/working tree — REFUTED as HEAD statements; Leaf D supersession (`08:108-120`) is correct and lead-confirmed.** Residual staged-tree issue (stale comments at working-tree `:10911-10914`) is moot until staged lands; if it lands as-is, Wave-1 P2 stands.

### 2b. Unbounded child launches — CONFIRMED at HEAD (9/10); fix staged-only

Lead counts this turn (`grep -c` on extracted blobs):

| Tree | `OS.execute` | `_exec_bounded` | `CHILD_SUITE_TIMEOUT` refs | `run_tests.gd` lines |
|---|---|---|---|---|
| HEAD | 11 (incl. 1 comment `:4`, 1 bounded `:8308`) | **0** | 3 | 9681 |
| Staged | 3 | 10 (def `:16` + 9 call sites) | 4 | 9694 |
| Worktree | 3 | 10 | 4 | 13613 (gdstyle-contaminated, semantics = staged per Leaf D) |

HEAD bare sites (verbatim): `:7302 w83`, `:7969 w9p`, `:7997 w9p2`, `:8024 w9p3`, `:8051 w9p4`, `:8094 w10`, `:8132 p4`, `:8149 w1d`, `:8183 w1a` — all `OS.execute(OS.get_executable_path(), …, true)` with no `timeout` wrapper. The 10th launch (`:8308 w2`) already runs under `timeout $CHILD_SUITE_TIMEOUT_S` (180, def `:10`) at HEAD — so #455's "9/10 unbounded" title is **exact**. Mitigation noted by Wave-1 08 (`:20`): under `run_tests.gd` parent bound a hung child surfaces as parent TIMEOUT after 180s; standalone suite invocation is truly unbounded. Staged `_exec_bounded` (`:16`, `timeout 180`, exit 124 = TIMEOUT) reads correct (Leaf D + lead grep) but is **uncommitted and unrun** (read-only brief). Three further bare sites outside `run_tests.gd` (`test_review_baker.gd:150`, `test_review_core_bake.gd:57`, `test_shaders_wave2.gd:167` per Wave-1 08 `:20`; not re-grepped this turn — **pending Leaf B**) would remain even after staged lands.

### 2c. Ratchet/baseline movements — PARTIAL (ratchet: no move; baseline: committed drop + uncommitted refresh)

- **`tools/gate_ratchet.json` — no floor moved in any tree state.** `git diff db3ee7f2..HEAD`, `--cached`, and worktree all empty (lead-verified). Live floors (HEAD = worktree, python-read this turn): `gates.compile.checked=361` (`:84` per Leaf D), `gates.gate_manifest.tracked=205/reachable=167/retired=38`, `gates.run_tests.passes=444`, `measured_on=865c2cfe…`. Therefore the staged-tree manifest result `tracked=222 reachable=186 retired=36` (REWRITE `:29`) **is not pinned by any floor** — Wave-1 08 Leaf D P1 STALE_RATCHET (`08:129`) **CONFIRMED**; Wave-1 08 Depth-1 verified-clean row (`08:68` "no diff — no floor lowered") is true but vacuous (it proves non-movement, misread as pinning the new counts).
- **`tools/audit_baseline.json` devices drop — COMMITTED, value corroborated, commit hygiene defective.** `git diff db3ee7f2..HEAD` (lead-verified verbatim): `devices_families 21→14`, `devices_family_sum 4118→2376`, `devices_total 4118→2095` at `:17-19`; metrics moved from `tools/parse_tables.py` (`:559-563`, entries deleted) to `tools/parse_devices.py` (`:300-304`, `"metrics": {}` → populated). Attribution is in-hunk; `tools/check_devices_runtime.py:36` independently pins `EXPECTED_TOTAL = 2095` (Wave-1 08 `:19`, not re-read this turn — Leaf B owed spot-check). Sole attribution commit is `eb4d2b0f` "Add interactive light fixtures and pickpocket fairy mechanics" (100+-file feature commit) — a ~49% baseline drop riding a feature commit cannot be reviewed as a ratchet change. Wave-1 P2 (`08:19`) **CONFIRMED as hygiene finding; REFUTED if read as "values invented"** — values track a real producer move.
- **Baseline refresh tail (25→23, 5028→5019)** — worktree-only, paired with `EXPECTED_FILE_DECREASES` (§1c/1e). At HEAD the baseline + `manifest_audit.py` are mutually consistent in the fail-closed direction (25 recorded, any decrease fails). Landing one without the other breaks `make audit`. Neither is landed.

### 2d. Deleted `run_p0a`/`run_p0b` migration — PARTIAL; completeness UNVERIFIED-NEEDS-MIGRATION-TABLE (not UE5 dump)

Deletion confirmed — and worse-looked than Wave-1 stated: both runners were deleted **inside `18d721b8`** itself ("refactor: remove lockable_door script…", `git log --diff-filter=D --summary` → `delete mode 100755 build/qa/run_p0a_gates.sh` / `run_p0b_gates.sh`; `git diff db3ee7f2..HEAD` = 233 + 507 lines deleted; files absent from disk). A gate-runner deletion inside an unrelated-message commit is a hygiene defect Wave-1 08 (`:23`, P2 GATE_CONSOLIDATION_UNVERIFIED) understated by omission. Disclosure exists (REWRITE `:228-230` per Wave-1; `run_final_gates.sh:6,10` claims "current full set" — lead did not re-read header this turn, Leaf B owed), so "silent loss" is **refuted**; but no old-name → new-name mapping was produced by Wave-1 Depth-1 or Leaf D, and lead's spot grep shows `run_final_gates.sh` still contains `p0b_*` self-test gates (`p0b_capture_self_test`, `p0b_route_self_test` at staged `:704,1061`) — i.e. *some* p0b coverage migrated as self-tests, which neither proves nor refutes full migration of the 63 old gate invocations. **Verdict: deletion CONFIRMED, disclosure CONFIRMED, migration completeness UNVERIFIED.** Required artefact: gate-by-gate table (old 28+35 → new name or dropped-with-reason) before sign-off; until then P2 stands, arguably P1 given the host-commit mismatch (lead keeps P2 to avoid double-counting with §2e/§3 HEAD-breakage rows — see §4 note).

### 2e. `run_final_gates.sh` claims — CONFIRMED staged defect (P0-class), HEAD clean

`gate_marker()` definition (identical HEAD and staged, `:280-292`): `grep -Fq -- "$marker" "$log"` — **fixed-string** match, marker arg documented `<literal marker>`. `gate_marker_re()` (`:295+`) is the regex variant (`grep -Eq`). Staged diff (`git diff --cached`, lead-verified) converts exact-count markers to regex text **without** switching the helper at 17 sites, e.g.:

```
gate_marker probe_p1_safe → "P1_SAFE PASS checks=[0-9]+ fails=0"          (staged :344)
gate_marker probe_p1_beams → "P1_BEAMS PASS checks=[0-9]+ fails=0"          (staged :353)
gate_marker probe_landscape_mask → "…checks=[0-9]+"                        (staged :361)
gate_marker probe_safe_dressing / probe_turret_120_122 / probe_turret_tracking (staged :410,415,420)
gate_marker probe_den_ui → "DEN_UI PASS checks=[0-9]+"                     (staged :451)
gate_marker parity_only / test_audio_control / test_vo_director /
  probe_auto_exposure / probe_cubemap / test_capture_p5_filter /
  probe_route_npcs / p0b_capture_self_test / p0b_route_self_test /
  probe_s12_spawn_ab                                                       (staged :615,628,639,644,649,661,683,705,1062,1148)
```

Lead count: **17 broken sites** (scripted scan staged blob); correctly converted to `gate_marker_re`: `probe_p1_ward` (:365), `e2e_a2` (:594), `probe_p5_ui` (:653), `probe_den_spawn` (:664), plus HEAD's pre-existing 8 `gate_marker_re` sites (13 total staged vs 8 HEAD). Literal `[0-9]+` can never appear in a passing log (`checks=99`), so a staged final-gate run fails every converted gate with "missing marker" (exit 4) — Wave-1 08 Leaf D P0 BROKEN_GATE (`08:126`) **CONFIRMED verbatim**, including its line list (lead's independent scan reproduces `:344,353,361,410,451,628,639,661,683,705,1144?,1148` class; exact set = 17 above — Leaf D's `:1144` export-preset guard is correctly `_re` at staged `:1143`, a minor Leaf-D over-inclusion; immaterial). Fix direction: convert all 17 to `gate_marker_re` (or restore literals) **and** run the full serial suite on the staged tree before commit. Note the irony lead flags for the record: exact-count markers were deliberate anti-shrink pins (`run_final_gates.sh` comment staged `:341-343` "a probe that silently loses checks must be re-measured"); regex conversion without ratchet-floor re-pin silently deletes that protection even where `_re` is used correctly — ratchet was not re-floored (§2c), so converted gates currently have *neither* pin.

**HEAD breakage compounding §2e (context, owned by 08 Leaf D P0 `:125`, lead-confirmed):** pure HEAD cannot compile — `18d721b8` deleted `lockable_door.gd` while HEAD still preloads it at `game/src/interact/loot_container.gd:26`, `swinging_door.gd:25`, `game/src/missions/mission_controller.gd:24` (+ test loads `run_tests.gd:207,4044`, `test_batch2…:36`, `test_interact_devices_wave4.gd:17`, e2e tiers; lead `git grep HEAD` this turn). Any HEAD PASS claim (REWRITE `:13` compile 369) is therefore impossible on committed HEAD alone. This is the single most severe fact in either domain and Wave-1 08 Leaf D is **correct** to rank it P0.

---

## 3. Claim 3 — `parse_vfx.py:68` TEX_PREFERENCE "opcode" (PARTIAL; opcode REFUTED)

**The brief's word "opcode" has no referent.** `grep -rn opcode tools/` → no matches (Leaf C); `tools/parse_vfx.py:67-68` (worktree) is a texture-slot preference tuple under comment "Preferred materials.json texture slot for a sprite texture, in order.":

```
HEAD:     TEX_PREFERENCE = ("albedo", "emissive", "normal", "orm")
worktree: TEX_PREFERENCE = ("opacity", "albedo", "emissive", "normal", "orm")
```

Consumer `parse_vfx.py:201-208` (`_resolve_sprite_texture`): first-present slot in tuple order wins; fallback = sorted slots; **no acceptability gate, no flip counter**. No committed change (`git log db3ee7f2..HEAD -- tools/parse_vfx.py` empty); last touched `00c1e58b`. Source of claim is Wave-1 01 compile (`docs/audit_post_rewrite/01…:55`, TECH_DEBT P2), **not** the prior ledger (`docs/audit_line_by_line/01…:50` P2 is the unrelated ParameterData/RGBA-vs-ARGB channel-order row at `:88-150` — do not conflate).

**Direction is decided by committed repo evidence (contra "UNVERIFIED—NEEDS UE5 DUMP"):** HEAD `game/src/core/vfx/sprite_tokens.gd:5,13,30` — "`_resolve_sprite_texture()` … never prefers opacity" (defect statement), "candidates follow the authored slot order opacity, albedo, emissive…", `STRONG_SLOTS = ["opacity", "albedo", "emissive"]` (lead-verified this turn); HEAD `sprite_masks.gd:12-20` — 23/29 sprite textures wrong-token because producer "never [prefers] the authored opacity slot"; HEAD `niagara_library.gd` re-resolves at runtime through `SpriteMasks.acceptable()` with catalogue token as fallback only. Authored candle case in-repo: `extracted/json/…/MI_FlameCandleOrangeB.json` `DensityMap=Fire_CandleFlame_01_Density_0.0`, parent `M_AtlasPlayAdvanced_v2` (Leaf C). Coupled worktree hunk in `parse_materials.py` (`DensityMap → opacity` slot) is required for the candle case and is likewise uncommitted (§1b).

**Residual genuine risk (why P2 stands):** blanket opacity-first also flips the 93 materials carrying *both* slots (Leaf C census over gitignored-but-present `materials.json`: both=93, opacity-only=7, albedo-only=1284), where "opacity" may be a glass `_O` page, not a sprite mask; producer has no `SpriteMasks.acceptable()`-equivalent gate and records no flip count; `tools/test_parse_vfx.py` does not exist. Fix: land/revert both worktree hunks together, add producer test pinning preference + flip census asserting new picks pass acceptability or are recorded, regenerate at merged HEAD. **Verdict: worktree-only change CONFIRMED; opcode claim REFUTED; "needs UE5 dump" downgraded to PARTIAL (needs in-repo census/fixture); severity P2 TECH_DEBT retained, not PARSER_DEFECT, not P1** (runtime re-resolution bounds blast radius).

---

## 4. Corrected severity counts (01 + 08 combined)

Counting rule: one row per distinct defect at **committed HEAD** unless marked STAGED/WORKTREE (staged-only defects count, tagged, because REWRITE presents them as landed); Leaf D rows govern over its own tally line. Wave-1 printed counts were: 01 = 0×P0/2×P1/14×P2 (incomplete, 4 leaves pending); 08 Depth-1 = 0/0/5, Leaf D closure = 3×P0/6×P1/6×P2 rows (its tally text says 2×P0 — discrepancy noted at `08:163`, rows govern; lead confirms 3 P0 rows exist).

### Domain 01 (corrected)

| Sev | Count | Rows |
|---|---|---|
| P0 | 0 | — |
| P1 | **2 total** | (1) summary-overclaim §1f; (2) `Program.cs:92` audio omitted from fail-closed usmap list — **lead-verified this turn** (see §1g below; was "inherited" at first compile) |
| P2 | 14 | Leaf-A tat-extract 13 (Wave-1 01 `:19-45`, inherited spot-verified) + `parse_vfx.py:68` TEX_PREFERENCE worktree-only 1 (§3). Of these, 2 tat-extract rows carry UNVERIFIED—NEEDS-UE5-DUMP riders (`:21,45`) — count stands, evidence rider stands. Minuend: Wave-1 01 P1 "worktree-only parse_tables" implication removed (committed, §1a) — no count change (it was inside the summary P1). |
| P3 | 0 | — |

### Domain 08 (corrected)

| Sev | Count | Rows |
|---|---|---|
| P0 | 3 | (1) HEAD broken preloads `lockable_door` (§2e context, `08:125`); (2) REWRITE suite-96/bounded/SKIP flips absent at HEAD (`08:124` CLAIM_FALSE_AT_HEAD — lead §2a/2b); (3) staged `run_final_gates.sh` 17× literal-regex markers (§2e, `08:126`). |
| P1 | 7 | Leaf D rows `08:127-132` (STALE_COUNT compile 369-vs-368; DEN/T07 unverified PASS; STALE_RATCHET 222/186/36-vs-floors 205/167/38 §2c; 15-suite unverified PASS; pin-evidence-at-pin missing KF cites; `exp_haze_lum >= FOG_HAZE_LUMA_FLOOR → >= 0.0` stealth weakening) = 6, **+1**: suite-96/#455 + unbounded launches at HEAD as standalone P1s (Leaf D folds them into P0-row-2's claim; lead splits the *code defects* — open #455, HEAD-live — from the *false claim*: +1 P1, preventing double-count with P0-row-2). |
| P2 | 8 | Leaf D rows `08:133-138` (3 stealth flips; suite135/163 staged-only PASS; st_port 33-count §1d; FIDELITY dangling refs; FIDELITY stale ledger; #455 closure-scope wording) = 6, **+2**: devices-baseline-in-feature-commit hygiene (§2c, `08:19`) + p0a/p0b migration unverified (§2d, `08:23`). Wave-1 Depth-1 stale-comment P2 (`08:21`) and retired-test coverage-gap P2 (`08:22`) are subsumed (comments describe staged tree; gap tracked OPEN_ISSUES 13) — not double-counted. |
| P3 | 0 | — |

### Combined corrected totals (01+08)

- **P0: 3 · P1: 9 · P2: 22** (34 rows). Pending Leaf B may add build/qa full-read rows (notably the three non-`run_tests.gd` bare `OS.execute` sites, `gate_manifest.py` internals, workflow/Make parity) — counts will rise, not fall, when it returns.
- **Not verified (execution):** every PASS/count claim requiring Godot/make/regeneration (compile 368, censuses 779/241/27/252, `basis_repaired=35`, manifest 222/186/36 runtime, all probe PASSes, staged `_exec_bounded` logic runtime, baseline sha refresh). Read-only brief: code-constants and diffs verified; runs not re-executed.

---

## 5. Pending / not inspected

- **Leaf B (Depth-2, domain-08 gates) — RETURNED; closure appended below supersedes §2d.** Still owed after Leaf B: `gate_manifest.py` internals deep-read, workflow-vs-Makefile parity, `tools/godot_locked.sh`, `linux-stamp-verify` (Leaf B confirms lock/count/errscan lines at HEAD; lead spot-confirmed `EXPECTED_GATES=72` staged `:197` + `check_gate_ratchet.py:952` this turn).
- Leaves A (`ses_da34ff3ecffe…`, claim 1) and C (`ses_da34ff3aaffe…`, claim 3) **returned** and are incorporated above; lead independently reproduced every load-bearing line they cite (HEAD greps, diffstats, `sprite_tokens.gd:30`, staged marker scan) — no leaf claim is taken on trust where it carries a verdict.
- UE5-dump-dependent riders retained from Wave-1 01 (`Exporter.cs:275-278,407-410` plugin-mount refs; `Exporter.cs:1447-1448` nav agent dims; prior-ledger `parse_vfx.py:88-150` channel order) — **UNVERIFIED—NEEDS-UE5-DUMP / FIXTURE**, unchanged by this pass.
- `gh` used read-only for #455 state only; no GitHub writes.

## Wave-1 findings flagged wrong (explicit)

1. **08 Depth-1 "verified-clean" HEAD rows for suite-96, bounded launches, and 222/186/36** (`08:67-73`): describe staged tree. REFUTED at HEAD (§2a/2b/2c). Leaf D supersession correct.
2. **01 §F blanket implication that Wave-1 parser fixes live only in worktree** (`01:73`): REFUTED for `parse_tables.py` counters/basis/scan-by-type and `parse_materials.py` Tier-3/241/27 (committed `eb4d2b0f`, §1a/1b). The P1 survives only narrowed to summary + tail (§1f).
3. **"TEX_PREFERENCE opcode" framing** (brief claim 3 wording): no opcode exists; REFUTED (§3). Underlying worktree-only-change finding stands.
4. **REWRITE "33 literals / 59→92"** (`REWRITE:205,285`): live worktree is 31 / 59→90. REFUTED as numbers (§1d).
5. **08 Leaf D tally line "2×P0"** (`08:163`): rows print 3×P0. Tally refuted, rows confirmed (§2e, §4).
6. **Minor:** Leaf D broken-marker list includes staged `:1144`; that site is correctly `gate_marker_re :1143`. Lead's independent count is 17 broken sites (§2e). Immaterial to verdict.
7. **Lead interim §2d "migration UNVERIFIED"** (this file, first compile): REFUTED by Leaf B enumeration — migration complete (§6). Lead error, corrected here per append-don't-rewrite rule for leaf closures (row superseded explicitly, not silently).
8. **Prior-ledger "57 commits stale" ratchet distance** (`08:18,84` at audit-branch `4780b4c7`): valid there, **must not be quoted for `rewrite` HEAD `18d721b8`** — `865c2cf` is not an ancestor of HEAD (merge-base `00c1e58b`, Leaf B). Floors stale at HEAD by tree-count gap (368 vs 361), not by commit distance.

---

## 6. Leaf B closure (returned post-compile; SUPERSEDES §2d interim verdict)

Leaf B (`ses_da34ff3efffeDs46s0nQ5bfvQk`) independently verified §2a/2b/2c/2e and **replicated the p0a/p0b migration enumeration** lead had deferred. Lead spot-confirmed its load-bearing WT claim this turn (`EXPECTED_GATES=72` staged `run_final_gates.sh:197` with `probe_render_t07` gate added `:427` → 73 textual gates vs unchanged pin; `tools/check_gate_ratchet.py:952 EXPECTED_RUNNER_GATE_COUNT = 72` `:1058` binding check). Supersessions:

- **§2d → CONFIRMED complete, no coverage loss.** p0a 28 names: 27 exact in final-72 + `perf_guard→perf_guard_contract` rename (same body). p0b 40 names (`EXPECTED_P0B_GATES=40`, `:98` at `4780`): 39 exact + same rename; sole intentional change `cream_red_proof` (expected-fail) → GREEN `test_w10a2_cream` (final `:613-615`). Header claim "every P1 gate body is unchanged" holds. **Remaining defect (counted P2 in §4, unchanged):** deletion rode `18d721b8`'s bundled 20-file commit (body never mentions p0a/p0b) and falsifies HEAD header "`run_p0a_gates.sh`…`run_p0b_gates.sh` stay committed as prior-wave measurements" (`run_final_gates.sh:10-12`, lead-verified verbatim this turn); stale refs remain at `docs/FIDELITY_GAPS.md:508,1378` (Leaf B). Fix: restore-or-retract header + refs; no gate work needed.
- **§2e addition — staged/WT runner self-breaks on count:** WT adds `probe_render_t07` (73rd gate) but neither `EXPECTED_GATES=72` (`run_final_gates.sh:197`, assertion `:1167-1168`) nor ratchet `EXPECTED_RUNNER_GATE_COUNT=72` (`check_gate_ratchet.py:952`) moved → WT final run fails its own count assertion even after the 17 regex-marker fixes. Leaf B + lead agree: **do not credit WT as clean fix**; §4 P0-row-3 stands and extends to this count break (same row, same fix commit).
- **§2c addition — ratchet lineage move Wave-1 missed:** `00c1e58b→db3ee7f2` raised `checked 343→361`, `passes 427→444` but **lowered** string floors `routed 397→373, authored 292→271` (invented 112→104), re-pinned via `97304499` logical-line recount (Leaf B). Final floors sit below both measurements; mechanism not re-derived by lead (no recount run — barred). Wave-1 08's "no floor lowered db3ee7f2..HEAD" (Depth-1 `:68`) remains true for that range; the lowering predates it. Lead counts this inside existing P1 STALE_RATCHET row — no new count.
- **§2a/2b corroborated independently:** identical 9 bare sites at HEAD (Leaf B lines match lead's +2-shifted `:7302…8183`); nested bare grandchildren `test_review_baker.gd:150`, `test_shaders_wave2.gd:167` confirmed bare at HEAD **and WT** (lead did not re-grep these two this turn — Leaf B cited; P2 row in §4 covers); `gh issue view 455` OPEN, no PR (lead concurred earlier). Prior-ledger line numbers at audit-branch `4780b4c7` shift +2 at HEAD — cite HEAD numbers (§2a/2b) in any fix.
- **Still not inspected after Leaf B:** `gate_manifest.py` internals beyond Leaf-D-via-Wave-1, workflow↔Makefile parity, `tools/godot_locked.sh` internals, `linux-stamp-verify` fail-closed behaviour. §4 counts may rise by ≤3 P2 if those land defective; no P0/P1 expected there (Leaf B found HEAD `run_final_gates.sh` 72/72-unique + lock fd-9/refuse-if-held `:112-121,179-183` as documented — lead concurs on header lines only).

**Final combined counts unchanged: P0: 3 · P1: 9 · P2: 22** (Leaf B refuted one interim UNVERIFIED, added no new counted row; §2d P2 retained for deletion-hygiene/false-header).

