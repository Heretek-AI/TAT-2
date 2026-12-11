# Audit2 — Security / paths (fleet B8, HEAD `4acab3c2`)

Read-only, 3 leaves (subprocess surface · path containment/parsers · secrets/hygiene).
Threat model (honest): private-use port, local-only, no network ingest except validated
ENet co-op RPCs; every untrusted-ish input (save file, generated JSON, extracted tree,
pak) already requires same-user local write. Findings are defense-in-depth at the
producer→runtime and tooling boundaries. **P0: none. P1: 5 (2 preventive).**

## P1

### B8-01 · Extractor writes pak-controlled paths without containment
`tools/tat-extract/Exporter.cs:149` `Path.Combine(_o.Out,"raw",f.Path)` → `WriteAllBytes`
(`:151`; same shape `:75,85,714`). .NET `Combine` discards prefix if `rel` rooted, keeps
`..` → crafted/modded pak entry writes outside output tree. Exemplar in-file:
`SafeCubeId:766-773` + `GetFullPath`+`StartsWith(rootPrefix)` assert `:1073-1077` (cubemaps
only). Needs own-Steam-install pak to exploit; fix = AGENTS.md rule-4 pattern at writer.

### B8-02 · Shipped runtime spawns bare `git` via PATH, blocking, no timeout (borderline P1/P2)
Only exec site in `game/src`: `main_menu.gd:121` → `perf_profile.gd:258-262 apply_cli`
→ `:341 OS.execute("git", ["-C",globalize("res://"),"rev-parse",…], out, true)` — argv-safe
(fixed args, no injection) but PATH-resolved, blocking/no-timeout, full env inherited
(`GIT_DIR` redirect). Reachable only with perf CLI flags. Fix: bake SHA at build (env
override exists `:334`) or absolute-path + non-blocking; strip spawn from exports.

### B8-03 · `game/assets/` ignore hole in fresh clones (preventive)
`.gitignore:3` covers only `game/assets/ue/`; rest protected only by untracked
`.git/info/exclude:19` — verified live: `git check-ignore -v game/assets/foo.png` hits
exclude, none for `docs/reference/oracle_fixtures/foo.json` / `foo.log`. Fresh clone:
whole `game/assets/` trackable by accidental add (0 tracked today, `git ls-files game/assets`=0).

### B8-04 · Symlinked-worktree `make normalize` mutates main checkout (preventive)
`setup_worktree.sh:188` links `game/data/generated` by default (`--private-data` opt-in
`:38,185`); `Makefile:142-147` runs all `parse_*.py` unconditionally, no symlink guard.
AGENTS.md warns; nothing enforces. Prior incidents: `build/qa/w9/audit-a3.md:7,206`.
`audit-refresh-stamps` (`Makefile:288-300`) likewise stamps against symlinked data.

### B8-05 · `docs/reference/oracle_fixtures/` untracked + unignored (preventive)
Currently `??` with live dump `oracle_live_dump.jsonl` (4219 B); one
`git add docs/reference/oracle_fixtures` commits it. No ignore rule. Add rule or track deliberately.

## P2 — subprocess (census: 52 Python `subprocess.*` calls, 0 `shell=True`/`os.system`/`Popen`; `OS.execute` 10 code sites; 0 `create_process`/`shell_open`)
- **B8-06** `build/qa/run_gates_parallel.sh:332` `setsid bash -c "$cmd"` re-parses task strings
  (`:135,141,186,217,222,224,251`); not exploitable today (repo literals only), architectural hazard.
- **B8-07** `tools/re/offline_dump/{dump2:251,laneB:175,laneE:210,laneF:237}` unquoted `$6` split
  inside `bash -c` (operator's own `GAME_ARGS`); safe exemplar `laneA:87 "${@:6}"`.
- **B8-08** Prod converters bare-PATH + no timeout: `convert_videos.py:27,83` (ffprobe/ffmpeg over
  Steam movies), `prepare_mobile_project.py:288,343`, `check_literal_greps.py:376`; media probes
  `build/qa/{p0b_roi_stats:171,parity_score:41,ui_pixel_stats:100,w9_frame_stats:39}`.
  38/52 calls lack `timeout=` (prod 13/17); wedged decoder = local hang.
- **B8-09** Test harness: 25/35 lack timeouts; wholesale `dict(os.environ)` at
  `test_extract_recipe.py:115,120`, `test_manifest_audit.py:107,116`, `test_toolchain_pins.py:401`.
- **B8-10** `build/qa/w9/p3_string_audit.py:250,445` `git show {rev}:{rel}` — operator `--rev`
  starting with `-` parsed as option (no `--` guard); self-inflicted, list-argv.

## P2 — path containment & parsers (census: `starts_with("..")`/`simplify_path`/`is_absolute` = 0 in `game/src`; 82 `file_exists`-before-open; Python `O_NOFOLLOW`/`lstat` = 0)
- **B8-11** JSON-driven `load()` sinks, no boundary check: `animation_library.gd:1135`
  `ANIM_BASE+entry["glb"]` → instantiate (no dot-truncation; `../../x.tscn` escapes, scripts run);
  `audio_manager.gd:787,1918` (cast-bounded); `cubemap_loader.gd:277` → `Image.load_from_file(globalize)`.
- **B8-12** `nav_runtime.gd:147` manifest `file` → `path_join` escapes nav dir; parser itself
  fail-closed (`:686-760`), env-gated (`TAT2_NAV`).
- **B8-13** UE→`res://` mappers (`game_data.gd:1217,1220,844`; `level_loader.gd:2269-2283`)
  contained only by dot-truncation accident — refactor removing truncation opens traversal.
- **B8-14** Always-symlink-following (GDScript has no `lstat`); in-tree symlinks are intentional
  (`setup_worktree.sh:156`), so containment must be root-relative. Exemplar unused by producers:
  `tools/check_gate_ratchet.py:127-134 _path_is_under`, `:160-170 safe_join_under`.
- **B8-15** Python producers: raw `json.load` aborts whole `normalize` (traceback, no per-file
  counter) at `parse_clues.py:86` + 9 siblings; unbounded reader `parse_locres.py:40-72`
  (magic/version only `:84-92`) vs exemplars `parse_materials.py:168-195`, `parse_tables.py:65-115`.
- **B8-16** Dev-only: `niagara_params.gd:468` env-root `path_join` escape; `review_mode.gd:111-117,225,355`
  unsanitized `--capture=` writes. Same-user CLI; document.

## P2 — secrets/hygiene (tracked 2731 files)
- **B8-17** No secret values found (AKIA/ghp_/sk-/PRIVATE KEY/Bearer = 0; token names only in
  `.github/workflows/sonar.yml:62,76` `${{ secrets.SONAR_TOKEN }}`; no tracked `.env`/`.pem`/`.key`).
  Absolute paths: 831 `<home>/…` lines/290 files, CI-clean only via hygiene exclusions
  (`docs/reports/logs` 515 tracked files grandfathered, `.gitignore:45-47` admits it);
  Steam account id `docs/reports/fidelity-mechanics-wave.md:5`; pattern-miss paths in non-log docs.
- **B8-18** No global `*.log` ignore; `.agents/` negation (`.gitignore:60`) trackables new agent state;
  `setup_worktree.sh:89-94 --hydrate` lacks `/tmp` refusal (`:107-112` has it); stale-dir silent keep `:149,173`.

## Verified negatives (do not re-flag)
Save traversal: single fixed sink `save_system.gd:8`, player name is JSON value never path;
fail-closed load + quarantine + atomic write (`:1209-1412`), corrupt-save tests model
(`run_tests.gd:6525,10854`, `test_t02_save_integrity.gd`). GDScript JSON 63/66 type-guarded;
no `ConfigFile`/`pickle`/`.tres`-from-`user://` in shipped code. Subprocess exemplars:
`manifest_audit.py:1463-1492` (which-resolved, `timeout=15`), `convert_wwise.py:168`,
`check_gate_ratchet.py:1342` (`timeout=60`); `tools/godot` SHA-pinned wrapper;
Makefile `findstring` injection guards `:241-272`; all flock argv-form.
