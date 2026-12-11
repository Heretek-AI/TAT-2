# gdstyle sweep — cycle4_correctness (09_merge_validate, tooling)

Read-only sweep. No `--fix` / `fmt` was run against the tree; formatting
remains a separate Depth-0 decision (5 other lanes in flight).

## Install method + version

Exact method (step 1 of the ordered fallback chain succeeded; steps 2–3
were not needed, no network fetch, no pip):

```text
$ which gdstyle
/home/john/.cargo/bin/gdstyle
$ gdstyle --version
gdstyle 0.8.0
$ file /home/john/.cargo/bin/gdstyle
ELF 64-bit LSB pie executable, x86-64, version 1 (SYSV), dynamically linked, stripped
$ sha256sum /home/john/.cargo/bin/gdstyle
b73049f8623689521ff81a9e11e6721cfd37603b35945fa5f6407cd327a10cfd  /home/john/.cargo/bin/gdstyle
```

The pre-existing cargo-installed binary was copied to the preferred
out-of-repo location (nothing installed into the repo):

```text
$ mkdir -p /tmp/opencode/bin && cp /home/john/.cargo/bin/gdstyle /tmp/opencode/bin/gdstyle
$ /tmp/opencode/bin/gdstyle --version
gdstyle 0.8.0
$ sha256sum /tmp/opencode/bin/gdstyle
b73049f8623689521ff81a9e11e6721cfd37603b35945fa5f6407cd327a10cfd  /tmp/opencode/bin/gdstyle
```

Repo config: `gdstyle.toml` at repo root (auto-discovered; sets
`max_line_length = 100`, `use_tabs = true`, `max_function_length = 50`,
`max_file_length = 1000`, `max_parameters = 5`, excludes `.godot`, `build`,
`extracted`, `game/assets`, `game/data/generated`, `tools/tat-extract`).
Its header notes the debt is warn-only in lefthook until burned down
(`LEFTHOOK_STRICT=1` makes it a hard gate). Tool exposes 58 rules
(`gdstyle rules`).

## Swept HEAD + scope

- HEAD at sweep start: `6e88e4d1945cdfbe1392e83108765a0a01b3bec5`
- Scope (files found on disk, `*.gd`): **386 total** —
  `game/src` 137, `game/tests` 247, `tools` 2
  (`tools/bake_review_map.gd`, `tools/check_scripts_compile.gd`).
- Pre-existing staged files from other lanes were present in
  `git status` before the sweep; verified after the sweep that
  `git status --short -- game/src game/tests tools gdstyle.toml` is empty
  (no tree mutation by this lane outside this report).

## Invocation + exit codes

```bash
timeout 300s /tmp/opencode/bin/gdstyle check game/src game/tests tools \
  --format json --no-color > /tmp/opencode/gdstyle_check.json 2> /tmp/opencode/gdstyle_check.stderr
# exit: 0   (stderr empty; 2,881,318 bytes / 120,332 lines of JSON)
```

Exit 0 despite warnings: no `--max-warnings` was passed, so `check` is
warn-only (matches the `gdstyle.toml` advisory intent). Format dry-run:

```bash
timeout 300s /tmp/opencode/bin/gdstyle fmt --check game/src game/tests tools --no-color
# exit: 1   ("231 files would be reformatted." — dry-run only, nothing written)
```

## Totals

- **10,568 issues, all `warning` severity; 0 errors; 0 `syntax/*` hits**
  (no lexer errors / reserved identifiers — every swept file parses).
- **30 of 58 rules fired; 366 of 386 files carry ≥1 issue** (20 clean).
- Issues carrying an auto-fix payload: 1,465 (1,410 marked safe) —
  counts only; `--fix` was **not** run.
- Dominant debt: `format/max-line-length` alone is 49.3% of all issues.

## Per-rule counts (descending; rules with 0 hits omitted)

| Count | Rule |
|---:|---|
| 5208 | `format/max-line-length` |
| 1262 | `order/class-member-order` |
| 1210 | `format/brace-spacing` |
| 721 | `quality/max-function-length` |
| 655 | `quality/max-local-variables` |
| 347 | `quality/max-branches` |
| 262 | `quality/await-in-loop` |
| 165 | `quality/allocation-in-loop` |
| 121 | `quality/duplicated-load` |
| 119 | `quality/max-nesting-depth` |
| 105 | `format/large-number-underscores` |
| 87 | `quality/max-returns` |
| 49 | `quality/max-parameters` |
| 45 | `format/trailing-comma` |
| 41 | `quality/max-class-variables` |
| 33 | `quality/max-file-length` |
| 33 | `naming/variable-name-snake-case` |
| 31 | `quality/max-public-methods` |
| 22 | `naming/function-name-snake-case` |
| 14 | `format/one-statement-per-line` |
| 8 | `format/comma-spacing` |
| 7 | `format/double-quotes` |
| 6 | `format/number-literals` |
| 6 | `format/trailing-newline` |
| 3 | `format/blank-lines` |
| 2 | `format/enum-one-per-line` |
| 2 | `format/extra-spacing` |
| 2 | `format/operator-spacing` |
| 1 | `quality/process-get-node` |
| 1 | `quality/no-else-return` |

Quality-family subtotal: 2,853 of 10,568 (27.0%). The top-3 quality rules
by count are structural-size budgets (`max-function-length`,
`max-local-variables`, `max-branches`), not correctness defects per se.

## Top-20 offending files

| Issues | File | Largest contributors |
|---:|---|---|
| 733 | `game/tests/run_tests.gd` | max-line-length 599, duplicated-load 92 |
| 519 | `game/src/core/level_loader.gd` | class-member-order 196, max-line-length 133 |
| 379 | `game/src/ui/hud.gd` | class-member-order 226, max-line-length 61 |
| 322 | `game/src/player/thief_character.gd` | class-member-order 155, max-line-length 93 |
| 286 | `game/src/missions/mission_controller.gd` | max-line-length 110, class-member-order 58 |
| 230 | `game/tests/test_w9p4_statetree.gd` | — |
| 226 | `game/src/ai/guard_ai.gd` | — |
| 171 | `game/tests/e2e/e2e_tier1_features.gd` | — |
| 170 | `game/src/core/vfx/niagara_params.gd` | — |
| 170 | `game/tests/e2e/e2e_tier2_boundaries.gd` | — |
| 142 | `game/tests/test_input.gd` | — |
| 128 | `game/tests/probe_personal_quest_subset.gd` | — |
| 123 | `game/src/core/vo_director.gd` | — |
| 103 | `game/tests/test_w5b_materials.gd` | — |
| 92 | `game/tests/test_w7s_loot_save.gd` | — |
| 91 | `game/tests/test_audio_control.gd` | — |
| 91 | `game/tests/test_traversal_routes.gd` | — |
| 90 | `game/tests/test_w10_runtime.gd` | — |
| 79 | `game/tests/probe_s12_spawn_ab.gd` | — |
| 76 | `game/tests/test_batch3_c3_carry_ping_ui.gd` | — |

## Estimated format-only delta (dry-run count only)

From `gdstyle fmt --check` (no files written):

- **231 of 386 files (59.8%) would be reformatted** if `gdstyle fmt` ran.
- 223 of those also carry lint issues; 8 are format-dirty but lint-clean.
- `fmt --check` exit code was 1 (expected for a non-empty dry-run diff list).
- This is a file count only, not a line-diff estimate. Running it mid-flight
  would touch 231 files across all lanes — explicitly deferred to Depth-0.

## Dead-code hints

`gdstyle 0.8.0` emits **no dead-code / unused-symbol rule** (no
unused-variable, unused-function, or unreachable-symbol detection in its
58-rule catalog). The closest correctness-adjacent rules and their sweep
results:

- `quality/unreachable-code` — rule exists, **0 hits**.
- `quality/self-comparison`, `quality/no-self-assign`,
  `quality/duplicate-dict-key`, `quality/unnecessary-pass` — **0 hits each**.
- Opt-in rules (`quality/no-debug-print`, `quality/type-hint`,
  `quality/empty-function`) — not enabled in `gdstyle.toml`, 0 hits.
- Perf-adjacent hits that *are* emitted (not dead code, but the nearest
  actionable quality signal): `quality/await-in-loop` 262,
  `quality/allocation-in-loop` 165, `quality/duplicated-load` 121,
  `quality/process-get-node` 1, `quality/no-else-return` 1.

Dead-code hunting therefore needs a different tool (e.g. Godot
unused-symbol warnings or call-graph reachability); gdstyle cannot answer it.

## Raw artifacts (local, gitignored scratch)

- `/tmp/opencode/gdstyle_check.json` — full JSON findings (2.7 MB)
- `/tmp/opencode/gdstyle_check.stderr` — empty
- `/tmp/opencode/gdstyle_fmt_check.txt` — 231-line `Would reformat:` list
