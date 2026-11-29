# Shell-lock safety: argv `flock` in the legacy QA wrappers (#43)

- Date: 2026-11-29
- Issue: **#43** (shell-command injection surface in the legacy QA wrappers)
- Lane: L-B `shell-lock-safety`
- Base: `burndown/base-070b1d9` (`070b1d9`)
- Files (round 1): `build/qa/w9_capture.sh`, `build/qa/runtime_smoke.sh`,
  `build/qa/nav_runtime_probe.sh`, `build/qa/w9_collision_ab.sh`
- Files (round 2, class closure): `build/qa/w9_perf.sh`,
  `build/qa/w9_perf_ab.sh`, `build/qa/navmesh_spike.sh`,
  `build/qa/p0b_route.sh`, plus `tools/check_literal_greps.py`

## Why

Ten wrappers took the shared Godot lock by handing `flock -c "<string>"` a
shell string built from caller text. Round 1 converted four; round 2 closed the
remaining live sites and added a gate so the literal `-c` spelling is detected; variable/function indirection is a documented residual for this regression gate:

| wrapper | caller text in the `-c` string |
|---|---|
| `runtime_smoke.sh` | `$1` seconds (`timeout ${SECS} …`) |
| `w9_capture.sh` | `$1` mode, `$2` tag, `$3` size (`--mode=$MODE --tag=$TAG --size=$SIZE`) |
| `nav_runtime_probe.sh` | `TAT2_NAV_DIR` (`--nav-dir='$NAV_DIR'`) |
| `w9_collision_ab.sh` | lock-wait prefix + hardcoded mode (`TAT2_COLLISION=$mode`) |
| `w9_perf.sh` (round 2) | `$1..$4` tag/size/frames/warmup |
| `w9_perf_ab.sh` (round 2) | `$1..$4` mode/size/frames/warmup |
| `navmesh_spike.sh` (round 2) | `TAT2_NAV_JSON` single-quote break-out |
| `p0b_route.sh` (round 2) | `$ARGS` built from the allowlisted mode/seed/tag (defence in depth) |

`flock -c` runs the string through `sh -c`, so any `;`, `$(…)`, backtick,
newline or unmatched quote in caller text was shell input. Round 1 brought the
four named wrappers to the rule **validate first, then pass the command as
argv**; round 2 extends it to every remaining live site and adds a fail-closed
grep (`tools/check_literal_greps.py`, `flock_c_hits`) so a future `-c` fails
`make check-greps`.

## What changed

### 1. `flock` is argv everywhere

Before → after (command lines only):

```bash
# runtime_smoke.sh
flock "$LOCK" -c "timeout ${SECS} tools/godot --headless --path game -- --qa-free-play"
flock "$LOCK" timeout "$SECS" tools/godot --headless --path game -- --qa-free-play

# w9_capture.sh
flock /tmp/opencode/tat2-godot.lock -c "cd '$ROOT' && timeout 1800 xvfb-run … "
flock "$LOCK" timeout 1800 xvfb-run -a -s '-screen 0 1920x1080x24' \
  tools/godot --path game --rendering-driver vulkan \
  --script "$ROOT/build/qa/w9_capture.gd" -- "--mode=$MODE" "--tag=$TAG" "--size=$SIZE"

# nav_runtime_probe.sh
flock "$LOCK" -c "timeout 600 '$ROOT/tools/godot' … --nav-dir='$NAV_DIR'"
flock "$LOCK" timeout 600 "$ROOT/tools/godot" --headless --path "$ROOT/game" \
  --script "$ROOT/build/qa/nav_runtime_probe.gd" -- "--nav-dir=$NAV_DIR"

# w9_collision_ab.sh
flock -w 300 "$LOCK" -c "cd '$ROOT' && TAT2_COLLISION=$mode timeout 300 … "
flock -w 300 "$LOCK" env TAT2_COLLISION="$mode" timeout 300 tools/godot \
  --headless --path game --script "$PROBE"
```

`w9_capture.sh` now `cd "$ROOT"` before the locked run (the old `-c` string did
it inline); every other path is absolute, and the `xvfb-run -s` argument stays
one argv element (`-screen 0 1920x1080x24`) exactly as before. The collision
script keeps its hardcoded `authored`/`aabb` modes, now as an `env` assignment
in argv.

### 2. Every caller-controlled value is validated before the lock (exit 2)

| wrapper | rule |
|---|---|
| `runtime_smoke.sh` | `$1` must be 1–5 digits and in `1..99999`; `10#` normalises leading zeros; `0` and non-numerics exit 2 before `mkdir`/flock |
| `w9_capture.sh` | mode ∈ `prep\|upper_foyer\|foyer\|saferoom`; tag is one `[A-Za-z0-9._-]+` component (not empty/`.`/`..`); size matches `^[0-9]{1,5}x[0-9]{1,5}$`; `TAT2_AO` ∈ `on\|off` — all before any mkdir/pgrep/GPU sample/flock |
| `nav_runtime_probe.sh` | `TAT2_NAV_DIR` is one `[A-Za-z0-9._/+@:=,-]+` path, checked before the manifest read and the lock (the manifest-exists check still exits 2) |
| `w9_collision_ab.sh` | `run_mode` accepts only `authored\|aabb` |

Only the four wrappers were touched. `run_final_gates.sh`, `test_perf_guard.sh`,
`tools/gate_ratchet.json`, `game/` and `game/data/` are unchanged.

## Proof

### Stub-`flock` injection harness (70/70 checks)

A stub `flock` is first on `PATH`, records its argv **without executing it**,
and exits 99; a stub `pgrep` (always "no match") keeps the `w9_capture` argv
assertion independent of other lanes' live Godot processes. Each injection case
uses a payload that writes a unique marker file if a shell ever evaluates it:

```
90; echo PWNED >'<mark>/smoke-semi.marker'; #
90`echo PWNED >'<mark>/smoke-backtick.marker'`
90<newline>echo PWNED >'<mark>/smoke-newline.marker'
a; echo PWNED >'<mark>/cap-tag.marker'; #            (w9_capture tag)
prep; echo PWNED >'<mark>/cap-mode.marker'; #        (w9_capture mode)
10x10; echo PWNED >'<mark>/cap-size.marker'; #       (w9_capture size)
on; echo PWNED >'<mark>/cap-ao.marker'; #            (TAT2_AO)
/tmp/x'; echo PWNED >'<mark>/nav-quote.marker'; #'   (TAT2_NAV_DIR, quote-breaking)
/tmp/x; echo PWNED >'<mark>/nav-semi.marker'; #      (TAT2_NAV_DIR)
```

Result: `STUB_FLOCK_TEST PASS checks=70 fails=0`.

- Every injection attempt exits **2 before `flock` is called** (the stub argv
  log stays empty) and creates **no marker file** and **no standalone `PWNED`
  line**. (The rejected value is echoed inside the `ABORT:` message, so the
  substring `PWNED` does appear there; the harness therefore asserts the
  side-effect marker and an exact-line match instead of a substring.)
- A negative control runs the same payload through `bash -c` and **does**
  create the marker. Note the limit: a record-only stub `flock` cannot by
  itself catch a `-c` *regression* (the payload is recorded, not executed), so
  the regression detector is the separate assertion that no recorded argv
  element is `-c`, plus the round-2 `LITERAL_GREPS ... flock_c_hits=0` gate.
- Positive controls show the exact argv the wrappers hand to `flock`:

```
runtime_smoke : [lock] [timeout] [90] [tools/godot] [--headless] [--path] [game] [--] [--qa-free-play]
w9_capture    : [lock] [timeout] [1800] [xvfb-run] [-a] [-s] [-screen 0 1920x1080x24] [tools/godot]
                [--path] [game] [--rendering-driver] [vulkan] [--script] [.../build/qa/w9_capture.gd]
                [--] [--mode=prep] [--tag=ok-tag] [--size=640x360]
nav_probe     : [lock] [timeout] [600] [.../tools/godot] [--headless] [--path] [.../game]
                [--script] [.../build/qa/nav_runtime_probe.gd] [--] [--nav-dir=<dir>]
collision_ab  : [-w] [300] [lock] [env] [TAT2_COLLISION=authored] [timeout] [300] [tools/godot] …
                (then a second run with TAT2_COLLISION=aabb)
```

No `[-c]` appears in any recorded argv. `grep -nE '^[[:space:]]*flock'` over the
four files shows only argv invocations.

### Lock/exit-code passthrough (the 124 marker)

The wrapper still relies on `flock` returning the locked command's status and on
`timeout` producing 124. Measured with the real util-linux binary, no Godot:

```
flock "$L" bash -c 'exit 124'          -> 124
flock "$L" timeout 1 sleep 3           -> 124
flock "$L" timeout 5 true              -> 0
```

### Real runs on this tree

| check | result |
|---|---|
| `bash -n` on all four wrappers | exit 0 |
| `build/qa/nav_runtime_probe.sh` (real data, census v2, shared lock) | `NAV_RUNTIME_PROBE checks=97 fails=0`, exit 0 — marker unchanged |
| `build/qa/test_runtime_smoke_scan.sh` | `RUNTIME_SMOKE_SCAN_TEST PASS checks=29 fails=0`, exit 0 |
| `w9_capture.sh` argv | `xvfb-run` + `--rendering-driver vulkan` still in the locked argv |

## Not verified in this lane

- A full `build/qa/runtime_smoke.sh 90` boot (its 124-only marker is checked by
  the final gate; the lane proves the argv and the scanner, not the 90 s boot).
- A real Vulkan capture through `w9_capture.sh` (GPU work is serialized and
  owner-gated; the argv proof confirms `xvfb-run`/`vulkan` are passed unchanged).
- A real `w9_collision_ab.sh` two-mode run (headless; argv/env form proven by the
  stub, not re-measured here).


## Round 2 — class closure (2026-11-29)

An independent falsifier and security auditor both reproduced live command
execution in three wrappers outside the round-1 scope, so a follow-up commit
converted them and closed the class:

| wrapper | caller text | now |
|---|---|---|
| `w9_perf.sh` | `$1..$4` | allowlisted tag/size/frames/warmup/AO; argv `flock` |
| `w9_perf_ab.sh` | `$1..$4` | allowlisted mode/collision/size/frames/warmup/AO; argv `flock` |
| `navmesh_spike.sh` | `TAT2_NAV_JSON` | path contained under the repo or `/tmp/opencode`, character allowlist; argv `flock` |
| `p0b_route.sh` | `$ARGS` | `ARGS` is now a bash array; both `-c` sites are argv |

Round 2 also:
- restores the six supported diagnostic modes (`prep_nosky`, `prep_noui`,
  `prep_noperiph`, `prep_ledge`, `prep_report`, `foyer_sweep`) that round 1
  accidentally dropped from `w9_capture.sh`;
- rejects leading-dash and all-dot tags in `w9_capture.sh`, and `printf %q`
  sanitizes every ABORT echo so a newline payload cannot forge a log line;
- only applies the `TAT2_NAV_DIR` character allowlist when the env is set, so a
  checkout path with spaces/punctuation still works;
- creates the lock directory before `flock -w 300` in `w9_collision_ab.sh`;
- adds the `flock_c_hits` scan to `tools/check_literal_greps.py`
  (`LITERAL_GREPS PASS ... flock_c_hits=0 sh_files=49`), with a negative
  control proving a reintroduced `flock ... -c` fails the gate.

Proof for round 2: `bash -n` on all seven wrappers; stub-`flock` injection for
each sibling exits 2 before the lock with no marker and no `-c` in argv; a
positive control reaches the lock with the original flags intact; the grep
negative control fails as expected and the clean tree passes.

### Round 2 hardening (post-audit)

The `flock_c_hits` detector tokenizes each tracked `*.sh` with `shlex` (quotes
removed) and scans `git ls-files '*.sh'` (49 files), so a quoted `"-c"`, an
ANSI-C `$'\x2dc'`, a `#` inside a string, or a script outside `build/qa` cannot
slip through. It fails closed when the tracked shell set is smaller than 40
files. `navmesh_spike.sh` now resolves both paths with `realpath -m` and rejects
any resolved path outside the repo or `/tmp/opencode`; a `..` component or a
symlink pointing at `/etc` exits 2 before any extractor or Godot process.
