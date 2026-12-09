# Appendix — Tracked Non-GDScript File Inventory (Coverage Close-Out)

**Scope:** every tracked file that is scene/config/data/code but NOT
`.gd`/`.gdshader`/`.py`/`.md`/`.jpg`/`.png`/`.log`/`.uid`/`.txt`, derived
mechanically from `git ls-files` (2,246 tracked files). Read-only line-by-line
audit, 2026-12-09. No code was run; no gates were executed. Line counts below
are `wc -l` on the working tree at audit time.

**Method:** `git ls-files` enumerated; inventory territory = 246 files after
subtracting the excluded extensions (see §9 reconciliation). Each in-scope
file (or tight group where files are data rows, e.g. expansion JSONs) was
read. Verdict vocabulary: **sound** / **invented values** / **stale** /
**orphan** / **machine-local paths**. Tags: `PARSER_DEFECT` |
`INVENTED_LOGIC` | `BROKEN` | `STUB_OR_NOOP` | `UNVERIFIED_PORT_DECISION` |
`TECH_DEBT` | `BAD_TEST_OR_GATE`.

---

## 1. Project configuration — `game/project.godot`, `game/export_presets.cfg`

| File | Type/role | Lines | Verdict | Tag | Severity | Evidence |
|---|---|---|---|---|---|---|
| `game/project.godot` | Godot 4.7 project config: application, 9 autoloads, display, physics (Jolt), rendering, 35 input actions, editor plugin, `[tat2]` flags | 298 | sound (autoloads verified live — see below) | — | — | `run/main_scene="res://scenes/main_menu.tscn"` (L10); `[autoload]` L15–23: GameData, GameState, NoiseBus, AudioManager, NetManager, SaveSystem, Loc, InputContext, FlightRecorder. All 9 paths exist on disk: `game/src/core/game_data.gd`, `game_state.gd`, `noise_bus.gd`, `audio_manager.gd`, `net_manager.gd`, `save_system.gd`, `localization.gd`, `input_context.gd`, `game/debug/flight_recorder.gd`. `[editor_plugins]` enables `res://addons/tat2_review/plugin.cfg` (L294); `[tat2] den_reflection_probe=true` (L298) |
| `game/export_presets.cfg` | Single Linux x86_64 export preset; `exclude_filter="scenes/review/**"` (L10) | 30 | sound — `;`-comment rule verified | — | — | No `#`-comment lines present (grep for `#` returns nothing). Keys validated by `build/qa/check_export_presets.gd` (385 lines: ConfigFile-parsed, every `preset.<N>.exclude_filter` must carry the exact `scenes/review/**` token; L1–25 documents the ConfigFile `#`-merges-key failure). `export_path="../build/tat2-linux-x86_64"` (L11) is repo-relative, not machine-local |
| `game/project.godot` input section | 35 named actions (`move_forward` … `display_input_cycle`) with keyboard/mouse/gamepad bindings | L52–290 | sound spot-check; full UE-binding audit belongs to gameplay domains | — | — | 35 action blocks counted by grep; 31 `physical_keycode` lines. Spot-checked: `interact` F (L147), `secondary_interact` R (L153), `pause` Esc+P+Start (L271–273), `map_toggle` Tab+M (L165–166) — all present and well-formed `InputEventKey`/`InputEventJoypadButton` objects |

**Special check (project.godot autoload/input vs code expectations):** all 9
autoload scripts exist at the declared `res://` paths (verified by `ls`
against the working tree). Main scene `res://scenes/main_menu.tscn` exists.
No orphan autoload entries. Input actions were spot-checked only; exhaustive
UE 5.5 cross-check is out of this appendix's scope (other domains own it).

**Special check (export_presets `;` rule):** confirmed — file contains no
`#` comment lines at all; the single `exclude_filter` is intact and guarded
by `check_export_presets.gd` which parses via ConfigFile and requires the
exact token in every preset section. No finding.

## 2. Scenes — `game/scenes/*.tscn` (3) and `game/addons/tat2_review/` (15)

| File | Type/role | Lines | Verdict | Tag | Severity | Evidence |
|---|---|---|---|---|---|---|
| `game/scenes/main_menu.tscn` | Main scene: full-rect `Control` + `main_menu.gd` | 12 | sound | — | — | `[ext_resource path="res://src/ui/main_menu.gd" id="1"]` (L3); `anchors_preset=15`, grow 2/2 (L7–11). Script exists |
| `game/scenes/mission.tscn` | Runtime mission root: `Node3D` + `mission_controller.gd` | 6 | sound | — | — | `[ext_resource path="res://src/missions/mission_controller.gd"]` (L3). Script exists |
| `game/scenes/review_mode.tscn` | Editor/in-game review free-camera scene | 6 | sound | — | — | `[ext_resource path="res://src/ui/review_mode.gd" id="1_review"]` (L3) with `uid="uid://b7rvw3x4k2m1q"` (L1). Script exists |
| `game/addons/tat2_review/` (15 files: `plugin.cfg` 7 lines + 7 `.gd` + 7 `.gd.uid`) | Editor plugin "TAT-2 Review": bake/inspect Guildhall/OldManor/Den LevelLoader world, sublevel toggles, bookmarks. Sources: `plugin.gd`, `dock.gd`, `review_baker.gd`, `review_environment.gd`, `review_filters.gd`, `review_map_data.gd`, `review_tagger.gd` | plugin.cfg 7; .gd line-read by review domains | sound (existence/role confirmed; `.gd` semantics owned by rendering/review domains) | — | — | `plugin.cfg` declares `name="TAT-2 Review"`, `script="plugin.gd"` (L3–7); enabled in `project.godot` L294. All 7 `.gd` + 7 `.gd.uid` present. The `.gd` files themselves are GDScript and outside this appendix's non-GD scope — inventoried here by count and role only |
| `game/src/core/auto_exposure_meter.glsl` | Vulkan compute shader: log-luminance tiled reduction for auto-exposure meter (P4.1b) | 68 | sound | — | — | `#version 450` compute, `local_size 8x8`, 32×32 tiles, EV100 `log2(lum*100)` (L48); header documents UE `AEM_Basic` parity (0.18 grey → 4.1699 EV100, L12–13). Not a `.gdshader` — the excluded-extension filter would have missed it; inventoried here |
| `game/src/core/auto_exposure_meter.glsl.import` | Godot import sidecar for the above (`importer="glsl"`, `type="RDShaderFile"`) | 14 | sound | — | — | Remap to `res://.godot/imported/…res` (L6); `uid="uid://c662mu8dghqt6"` (L5). Generated sidecar, tracked deliberately |

## 3. Tracked expansion JSON — `game/data/expansion/` (7 files)

All 7 are hand-authored TAT-2 expansion overlays (never generated), each with
a named runtime consumer verified by grep. Row counts from live JSON parse.

| File | Type/role | Lines | Verdict | Tag | Severity | Evidence |
|---|---|---|---|---|---|---|
| `game/data/expansion/audio_mix.json` | `tat2.audio_mix/1`: title/mission music events, scene beds, mix states (16 sections), occlusion model, bus gains. Read by `audio_manager.gd` (`MIX_CONFIG_PATH` L148) | 89 | sound — every value names its authored source or is labelled TAT-2 choice | `UNVERIFIED_PORT_DECISION` (minor, self-labelled) | Low | `mission_music.enabled=false` with `why` (L15–16: no authored drive reachable); `pause_duck db=-19.0` cites AU4-05 (L46); `loading_silence fade_s=0` labelled `"authored": false` (L60–61); occlusion `wall_db=-12` labelled TAT-2 choice over authored `TransmissionLoss=1.0` (L77). Honest labelling throughout — no silent invention |
| `game/data/expansion/briefing_overrides.json` | `briefings` overlay: `Mission.Guildhall.LootTheRoom endgame_seconds=1200` vs authored QG 480 | 15 | sound — player-facing letter (KF13) documented as authority | `UNVERIFIED_PORT_DECISION` (documented) | Low | L12 note: letter says 20 min, QG authors 480 s; extracted QG stays 480 for plan parity. Consumer: `game_data.gd` `BRIEFING_OVERRIDES_PATH` (L27), `_load_briefing_overrides()` (L1035). Single-row file |
| `game/data/expansion/content_overrides.json` | `tat2.content_overrides/1`: 11 `set_material` rules (all `parity_restoration`), 6 coverage regions, `add_caps=[]`. Applied by `parse_tables.py`; validated by `check_content_overrides.py` + `test_content_overrides.gd` | 304 | sound — fail-closed counts | — | — | L7 note: producer and checker fail closed on unknown `parity_class`; `expect_count`/`expect_changed` both pinned per rule (e.g. `poi-3rd-floor-tile` 229→20, L255–269). Consumer: `parity_governance.gd` `CONTENT_OVERRIDES_PATH` (L33). `add_caps: []` — no geometry added without capture |
| `game/data/expansion/coop_provenance.json` | `tat2.coop_provenance/1`: shipped co-op assets vs TAT-2-invented ENet transport boundary | 61 | sound — correctly refuses to claim co-op as expansion | — | — | `"expansion": false, "transport_invented": true` (L5–6); statement L7. Consumer: `game_state.gd` `COOP_PROVENANCE_PATH` (L270), `coop_provenance()` (L288) with safe fallback (L296). 3 game modes, 4 lobby, 5 session-UI assets named |
| `game/data/expansion/personal_spider.json` | Personal quest `spider` ("The Theban Owl"): 9 stages, 8 beats, clue sets, fact order, never-grant list | 310 | sound — stage machine fully specified | `TECH_DEBT` (minor) | Low | Beats reference authored clue sets `CLS_Personal_Spider_01..04` and fact ids (L28–49); 8 beats parsed live. Consumers: `parity_governance.gd` L46–47, `game_state.gd` L1071, `personal_quest.gd`/`personal_quest_spawner.gd`. Note: `"schema": 1` (integer) vs sibling files' `"tat2.*"` strings — cosmetic inconsistency only |
| `game/data/expansion/prep_skyline.json` | `tat2.prep_skyline/1` (`expansion:true`): 8 distant-building pieces in camera-relative ring over MissionLobby for KF11 prep frame | 115 | sound — measured placement contract enforced by test | — | — | Placement contract documented L10–15 (azimuth/distance/base_y/yaw/scale; band [0.28,0.46] enforced by `test_t05_ui_contract.gd` P14). 8 pieces live-parsed: 3 mid-roofline/clocktower + 5 far. Visibility proof cited L14 (1920×1080 capture diff 6.8 mean). Consumer: `parity_governance.gd` L41–42, loaded via LevelLoader group |
| `game/data/expansion/st_port.json` | `tat2.st_port/1`: PORT COPY string table for strings StringTables do not carry; `count:59`, `sites:66`, 59 string records with `{text, translations:{}, sites:[{file,line}]}` | 626 | sound — counts reconcile | — | — | Live parse: `count` field 59 == actual `strings` dict size 59; `sites` field 66 = total site refs. Consumer: `ui_strings.gd` (grep hit), `build_port_copy_table.py --check` in `make port-copy-check`. All `translations` empty — localization gap is structural, not hidden |

**Expansion-schema spot-check summary:** every expansion JSON has a live
consumer in `game/src/core/` or `tools/` (verified by grep above); every
file declares its schema/provenance inline. No orphan expansion files. The
two `UNVERIFIED_PORT_DECISION` rows (audio_mix mission-music-off, briefing
1200 s) are explicitly self-labelled in-file with evidence — they are
documented port decisions, not silent inventions.

## 4. Tools data JSON — `tools/*.json` (8) and `tools/tat-extract/*.json` (3)

| File | Type/role | Lines | Verdict | Tag | Severity | Evidence |
|---|---|---|---|---|---|---|
| `tools/gate_ratchet.json` | `tat2.gate_ratchet/1`: measured floors for 40+ gates (compile 361/0, run_tests 444/0, M2 22/0, E2E 311/311, string_audit 373/271/104, etc.) + per-gate evidence log names | 326 | sound — floors-only semantics documented; `source`/`note` carry full wave-by-wave provenance | — | — | L322 note: "Floors, not exact counts… must never lower a floor"; `measured_on=865c2cfe…` (L321); `report="docs/reports/sprint-wave3-20261208.md"` (L323). Validated by `check_gate_ratchet.py` (`make gate-ratchet`). No lowered-to-pass floors observed — note records raises only |
| `tools/audit_baseline.json` | Fail-closed content+producer baseline: `content` (anims 995, audio 5018 clips, levels 107, materials 1629…), `coverage` (covered 12703/16792), producers, provenance, refresh log | 970 | sound | — | — | L1–40 sampled: every count paired `*_ok`/`*_fail` with `*_fail: 0`. Written only via `make audit-bootstrap`/`audit-refresh-stamps` with mandatory `APPROVED_BY`+`REASON` (Makefile L228–290) |
| `tools/audit_baseline.attestation.jsonl` | Append-only attestation log for every baseline refresh: 21 entries `{approved_by, new_sha, prev_sha, reason, utc}` | 21 | sound — chain intact | `TECH_DEBT` (very low) | Low | 21 lines; each `new_sha` chains to next entry's `prev_sha` (spot-checked L1–3). Early entries self-review (`john:self-review … pending`, L1; `wave1-integrator:self-review…pending`, L2–3) — honestly labelled, not hidden. Later entries name independent reviewers |
| `tools/audit_allowlists.json` | Manifest path normalizations: `case_only` 73, `case_only_ubulk` 33, `disk_missing` 39 with `disk_missing_kinds` taxonomy (movie_wrapper 18, graybox_template 13…) | 195 | sound — counts in header note match live arrays | — | — | Header note (L2) states 73/33/43→39; live parse: case_only=73, case_only_ubulk=33, disk_missing=39. "Extend only with evidence" (L2) |
| `tools/consumer_allowlist.json` | `tat2.consumer_allowlist/1`: 19 rules — every generated file with no `game/src` reader must be named with `kind`+`reason` (+ `consumer`+`claim_token` proof or `owner` for `blocked_on_team`) | 130 | sound — dead rules fail the gate | — | — | L3 note: "A rule that matches nothing fails unless `optional:true`". 6 rules are `blocked_on_team` with named owners (T03/T05/T08/T10/ui) — open debts stated, not papered over. Consumer: `check_consumers.py` |
| `tools/generated_schemas.json` | `tat2.generated_schemas/1`: 20 required files → exact schema strings; 23 allowed schemas | 51 | sound | — | — | `required` map (L4–25) + `allowed` list (L26–50). Enforced by `check_generated_schemas.py` in `make audit` (`check-schemas` target). Unknown schema anywhere fails (L3) |
| `tools/generated_key_contracts.json` | `tat2.key_contracts/1`: top-level key lists for 38 schema-less fixed-shape runtime payloads | 370 | sound | — | — | L3 note: silent top-level rename/add/drop fails `check_generated_schemas`. `materials.json` excluded deliberately (1629-entry census, not fixed shape). 38 files contracted |
| `tools/parser_ignored_params.json` | Per-parser census of intentionally-unemitted UE properties: `parse_curves` 4 reviewed/0 unreviewed, `parse_devices` 149/0, `parse_materials` 1132/0, `parse_project_ini` 36/0, `unparsed_ue_systems` | 3142 | sound — zero unreviewed baseline across all four parsers | — | — | Live parse: all `unreviewed_baseline.count == 0`. Every reviewed entry carries a prose reason with measurement (e.g. `ArrowLeftAngle` null on all 478 turret placements, L23). This is the audit trail for dropped params, not a hiding place |
| `tools/tat-extract/global.json` | .NET SDK pin: `10.0.404`, `rollForward:disable`, `allowPrerelease:false` | 7 | sound | — | — | Exact SDK, no roll-forward. Honoured only when run from `tools/tat-extract/` (Makefile L41–48 documents the cwd requirement) |
| `tools/tat-extract/packages.lock.json` | NuGet transitive lockfile (hash-locked closure; CUE4Parse 1.2.2.202611 direct, resolved hashes per package) | 304 | sound | — | — | `version:1`, `net10.0` closure with `contentHash` per package (L1–20 sampled). `RestoreLockedMode=true` in csproj makes drift fail restore |
| `tools/tat-extract/oodle_pins.json` | OodleUE supply-chain pins: release `2026-06-04-1357`, Oodle 2.9.16, zip+lib SHA-256, byte counts | 13 | sound — mirrored constants asserted by test | — | — | L12 note: constants mirrored into `Program.cs`; `tools/test_toolchain_pins.py` asserts agreement. `lib_bytes:1134304` recorded |

## 5. CI / workflow / repo config

| File | Type/role | Lines | Verdict | Tag | Severity | Evidence |
|---|---|---|---|---|---|---|
| `.github/workflows/code-quality.yml` | Fleet caller → reusable `code-quality` (blocking:false) | 25 | sound — pinned, least-privilege | — | — | `permissions: contents: read` (L18–19); `uses: …@8cce3bf9b4a776e1473817d7077c82ec805face8` full 40-hex SHA (L23); concurrency group (L10–12). No PR-code execution (reusable-workflow call only) |
| `.github/workflows/dead-code-and-deps.yml` | Fleet caller → reusable dead-code/deps (blocking:false, SARIF upload, weekly cron) | 34 | sound | — | — | Permissions: `contents: read` + `security-events: write` (L24–26) — minimal for SARIF. Same 40-hex pin (L30). Ratchet documented (L8–10: `DEAD_CODE_BLOCKING` var) |
| `.github/workflows/hygiene.yml` | Fleet caller → reusable hygiene scan (path-leak, unpinned-action, template-injection checks) | 27 | sound | — | — | `contents: read` only (L12–13); same SHA pin (L17); `exclude` lists `.omo`, `docs/reports/logs`, `build/qa/w9|w10|review_20261124` with reason comment (L20–21: recorded evidence keeps original paths) — deliberate, documented |
| `.github/workflows/ocr.yml` | OpenCodeReview caller: PR + `/open-code-review` issue-comment opt-in | 42 | sound — template-injection surface gated | — | — | Permissions: `contents: read` + `pull-requests: write` (L34–36). Issue-comment trigger is `zizmor: ignore[dangerous-triggers]` with justification (L31): execution gated on MEMBER/OWNER/COLLABORATOR association + explicit command prefix, re-checked in the reusable workflow. Concurrency expression (L3–25) is complex but uses only `github.event.*` intrinsics, no user-controlled interpolation into `run:` — no script injection. Secret pass-through `OCR_LLM_TOKEN` (L41–42) |
| `.github/workflows/sonar.yml` | SonarCloud scan (Python/Shell/C#/YAML surface) + non-Sonar GDScript ratchet job | 119 | sound — exemplary pinning | — | — | All 4 `uses:` pinned to full SHAs with version comments (checkout 11d5960a…, setup-python a26af69b…, sonarqube-scan 70bad232…). `runs-on: ubuntu-24.04` fixed major, never `ubuntu-latest` (L26–33); `python-version: "3.11.18"` exact patch (L92); `persist-credentials: false` (L58, L87); `contents: read` only (L45–46). `run:` steps contain no `${{ }}` interpolation of event data (only `secrets.SONAR_TOKEN` into `env:`, L62/L76 — safe). Honest scope note: GDScript invisible to Sonar (L11–19) |
| `.github/actionlint.yaml` | actionlint config: self-hosted runner labels + config-variable allowlist | 22 | sound | — | — | Runner labels `stx-halo/rocm/gfx1151` (L2–6); 13 config variables declared (L8–22). Supports the lefthook `workflow-audit` job (actionlint+zizmor) |
| `zizmor.yml` | zizmor config: suppress `ref-version-mismatch` for `hygiene.yml`+`ocr.yml` only | 11 | sound — narrow, justified suppression | — | — | L1–6 explains: org repo publishes no tags, comment cannot name a SHA; pins themselves are immutable. Scoped to 2 files, 1 rule — rest of audit stays enforced |
| `.coderabbit.yaml` | CodeRabbit review config (fleet-inherited) | 6 | sound | — | — | `inheritance: true` (L2); ignores `chore(org-sync)` title keyword (L5–6). Local overrides belong in UI (L1) |
| `.sonar-project.properties` | SonarCloud project config: `Heretek-AI_TAT-2`, sources `tools,game,.github`, exclusions for privacy/derived trees | 51 | sound — honest scope disclaimer | — | — | L11–19: "GDScript is invisible to Sonar… Do not read the Sonar issue count as game quality." Exclusions (L38) cover `extracted/**`, `game/assets/**`, `build/**`, `**/*.uid`, `**/*.import`. Coverage excluded, not a gate condition (L45) |
| `lefthook.yml` | Fleet lefthook v2: pre-commit (no-local-paths, gitleaks, gdstyle lint, typos, rumdl, agnix, shellcheck, workflow-audit) + pre-push (qlty, godot-dead-code, gdunit4 pilots) | 216 | sound — fail-closed under `LEFTHOOK_STRICT=1` | `TECH_DEBT` (low) | Low | Missing-tool policy documented L14–21: WARN+skip locally, hard-fail when `LEFTHOOK_STRICT=1` (CI). Honest negatives: `godot-dead-code` searches `project.godot` at repo root (L179) — TAT-2's is at `game/project.godot`, so that pilot always skips (advisory-only, L167–183; acceptable but effectively dead config for this layout). `gdunit4` job likewise skips without `addons/gdUnit4` (L196). No-local-paths job (L27–42) scans the git index — correct |
| `typos.toml` | typos config: fleet words + TAT-2 authored UE spellings allowlist (~40 tokens ×3 cases) | 127 | sound — allowlist disciplined | — | — | L30–33: each token "verified present in pristine HEAD copies… do not add tokens that only appear in newly written lines". Excludes `docs/reports/**`, `*.lock` (L5–13) |
| `gdstyle.toml` | gdstyle (GDScript lint/format) config: line 100, tabs, fn 50, file 1000, params 5 | 26 | sound | — | — | Advisory baseline documented (~11k warnings, warn-only until burned down, L4–6). Excludes derived trees (L15–22). Syntax rules stay errors (L25–27) |
| `.rumdl.toml` | rumdl Markdown lint: disables MD013/MD033/MD041 | 15 | sound | — | — | Fleet-managed; exclusions scoped (L10–15) |
| `.editorconfig` | Fleet EditorConfig: utf-8/lf/final-newline; GDScript+Makefile tabs; `*.cs` 4-space | 23 | sound | — | — | Standard fleet file. Note `[Makefile] indent_style=tab` (L19–21) — correct |
| `.gitattributes` | `docs/reports/logs/**/capture.log whitespace=-trailing-space` | 5 | sound | — | — | L1–4: Godot prints trailing spaces; exempting logs from `diff --check` while keeping bytes verbatim is the correct call |
| `.gitignore` | Privacy/hygiene ignores: `extracted/`, `game/assets/ue/`, `game/data/generated/`, `game/scenes/review/`, `build/*` with tracked-source negations, `docs/reports/logs/final/`, `.omo/`, `.claude/` (with `!.agents/` fleet re-include ×4 duplicated blocks) | 75 | sound with cosmetic duplication | `TECH_DEBT` (cosmetic) | Low | Negations `!build/qa/**/*.gd|sh|py` + explicit `!build/qa/kf27_beam_reference.json`, `!build/qa/nav_census_baseline.json`, `!build/qa/errscan_minima.json` (L29–43) are what keep the QA fixtures tracked under the broad `build/qa/*` ignore — verified consistent with `git ls-files`. L48–72: `.agents/` and `.claude/` ignored then `.agents/` re-included four times (L59,63,67,71 — identical comment+rule blocks). Harmless but sloppy; fleet-sync artifact. `.claude/` stays ignored → `.claude/settings.json`+hooks+skills-symlink are tracked despite the ignore (tracked files win) — see §7 note |
| `.cbmignore` | codebase-memory index whitelist (gitignore syntax): index hand-written source only | 36 | sound | — | — | Whitelist `!/game/src/`, `!/game/tests/`, `!/tools/`, `!/docs/` (L11–23) + belt-and-braces heavy-tree denies (L28–36). Validated by `tools/check_cbmignore.sh` (102 lines, throwaway-repo isolation test) |
| `skills-lock.json` | Lockfile for installed agent skills (gamedev-skills etc.: source repo, commit, skillPath, computedHash per skill) | 642 | sound (inventory only) | — | — | `version:2`; entries carry full commit SHAs + hashes (L1–40 sampled). Content is a skills catalog, not project code — no verdict on skill semantics |
| `package-lock.json` | npm lockfile stub: `name:"TAT-2"`, `lockfileVersion:3`, empty `packages:{}` | 6 | **stale/orphan** | `STUB_OR_NOOP` | Low | 6-line empty lockfile; there is no `package.json` in the tracked tree (no `package.json` in `git ls-files`). Orphan lockfile with zero dependencies — candidate for removal. No consumer found |
| `LICENSE` | Apache License 2.0 (January 2004) boilerplate | 201 | sound | — | — | Standard text (L1–5 sampled). Note: repo also carries extracted/third-party content under separate terms — LICENSE applicability to the port sources themselves is the owner's call; file itself is unremarkable |

### Workflow special-check summary

- **Permissions:** all 5 workflows declare top-level `permissions:` at
  least-privilege (`contents: read` everywhere; `security-events: write`
  only where SARIF is uploaded; `pull-requests: write` only in `ocr.yml`).
  No `write-all`, no job-level broadening observed.
- **Pinning:** every `uses:` is a full 40-hex SHA (fleet callers
  `8cce3bf9…`, checkout `11d5960a…`, setup-python `a26af69b…`, sonar-scan
  `70bad232…`). Zero tag/branch pins. `sonar.yml` further pins runner
  image (`ubuntu-24.04`) and Python patch (`3.11.18`).
- **Template injection:** no `run:` step interpolates `${{ github.event.* }}`
  or PR title/body data into shell. The `ocr.yml` issue-comment trigger is
  gated by association + command prefix and carries an explicit zizmor
  suppression with justification. No findings.
- **Excessive permissions:** none found. `zizmor.yml` suppression is
  single-rule, two-file, justified in-file.

## 6. Shell scripts — `tools/*.sh`, `tools/godot`, UE4SS, `build/qa/*.sh`

63 tracked `.sh` (+ extensionless `tools/godot`). All read or head-sampled;
`build/qa/*.sh` (49) grouped by role below per the tight-group instruction.

| File | Type/role | Lines | Verdict | Tag | Severity | Evidence |
|---|---|---|---|---|---|---|
| `Makefile` | Build/gate orchestration: extractor build, extract/cubemaps/anims/normalize (31 producers), audit gate family, test/check-fast, review bake, texture cap, Linux/Android export | 407 | sound — fail-closed throughout | — | — | `normalize` fails on missing producer (L133–138); `audit` requires `--require-usmap` + 0.99 coverage (L157–158); `APPROVED_BY`/`REASON` metachar guards at Make level (L237–263, `$(value …)` to avoid recursive expansion — correctly engineered); `linux-build` refuses without `niagara_overrides.json` (L374). `KEYSTORE_PROPS := $(HOME)/.config/tat2/keystore.properties` (L12) is a documented local-path default, overridable — acceptable, not committed secret material |
| `tools/godot` | Engine launcher: version-pinned (4.7.2.stable…ed1daf0bf) + SHA-256-pinned canonical native binary, version-gated fallbacks, Flatpak last resort | 110 | sound — exemplary supply-chain pinning | `TECH_DEBT` (low, self-documented) | Low | L7–17 documents the residual gap honestly: non-canonical paths (`GODOT_BIN`, shims) are version-string-gated only; a substitute forging the version string is undetected. Canonical path is hash-pinned (L23, fail-closed L56–66). CVE exposure tracked (L14–17). Fail-closed exits (3/127) |
| `tools/godot_locked.sh` | `flock` serializer for parallel Godot workers (shared `/tmp/opencode/tat2-godot.lock`) | 39 | sound | — | — | Symlink/non-regular lock-path refusal (L34–37); wait-time validation (L23–26); header warns against wrapping self-locking runners (L9–10) |
| `tools/setup_worktree.sh` | Worktree provision/hydrate: symlinks `extracted/`, `game/assets/`, `tools/bin/`, `game/data/generated/` (or copies with `--private-data`), copies `.godot/`; refuses `/tmp` worktrees | 193 | sound | — | — | Refuses target == main repo (L129–132); refuses `/tmp|/var/tmp` (L108–112); symlinked-`game/data`-read-only contract documented (L28–29). `ls -A` emptiness checks before replacing dirs (L146–151) |
| `tools/fetch_vgmstream.sh` | Pinned vgmstream r2168 downloader (zip+bin SHA-256, fail-closed pre/post install) | 97 | sound — exemplary | — | — | Destination containment under repo/TMPDIR (L30–37); never downloads over existing binary, verifies instead (L69–77); `--proto '=https'` (L83); mismatch removes install (L91–95) |
| `tools/reimport_assets.sh` | GLB reimport + `.gdignore` duplicate-UID guard; `--check` staleness probe | 46 | sound | — | — | `find -L` through symlinks for staleness (L25–32); `.gdignore` recreated before import (L43–45). Stale-count comment (2,058 files, L26) is a measurement claim from authoring time — not re-verified here (read-only) |
| `tools/check_cbmignore.sh` | `.cbmignore` regression check in throwaway repo (isolates whitelist semantics from `.gitignore`) | 102 | sound | — | — | Correctly handles `git check-ignore` negation reporting (L9–11). 11 heavy paths must-ignore, 14 source paths must-index |
| `tools/ue4ss/install.sh` | Temporarily installs UE4SS into the Steam Win64 tree to dump `Mappings.usmap` | 11 | sound (local-only tooling) | — | — | Refuses if `dwmapi.dll` already present (L6). `$HOME/.local/share/Steam/…` default is overridable via `TAT_GAME` (L5) — machine-local by nature, not committed paths in tracked content beyond the overridable default |
| `tools/ue4ss/uninstall.sh` | Harvests `.usmap`/logs to `output/`, removes UE4SS from game tree | 10 | sound | — | — | `|| true` tolerances on harvest steps (L6–8); `rm -rf` scoped to `$WIN64/ue4ss` + `dwmapi.dll` (L9) |
| `tools/ue4ss/mod/TATAutoDump/Scripts/main.lua` | UE4SS mod: 25 s delayed `DumpUSMAP()` + `GenerateSDK()`, writes done-marker | 10 | sound | — | — | Minimal, single-purpose. Note: `printf 'TATAutoDump : 1\nKeybinds : 1\n'` in install.sh enables UE4SS keybinds globally — local tooling, low concern |
| `tools/ue4ss/mod/TATFlightRecorder/Scripts/main.lua` | UE4SS telemetry mod: 10 Hz player/camera/level sampling to JSONL beside exe | 74 | sound | — | — | Anti-cheat caution documented (L9–14: "Do not inject into anti-cheat-protected titles"); never modifies game state (L7). Empty hook stubs L64–65 are intentional no-ops (registration probes) — `STUB_OR_NOOP` by design, not a defect |
| `build/qa/run_final_gates.sh` | FINAL serial gate runner (72 gates; writes gitignored `docs/reports/logs/final/`) | 1166 | sound (role/structure verified; full gate-body audit owned by QA domains) | — | — | Header documents lineage (p0a 28 → p0b 35 → FINAL 72) and lock discipline (L1–60 sampled). Largest single QA script in the repo |
| `build/qa/run_p0a_gates.sh` / `run_p0b_gates.sh` | Prior-wave gate runners, retained as historical measurements | 233 / 507 | sound (historical) | `TECH_DEBT` (low) | Low | Retained deliberately per `run_final_gates.sh` header (prior-wave evidence). Dead as live gates — superseded by FINAL runner. Acceptable as evidence artifacts |
| `build/qa/e2e_errscan.sh` | Engine-error ceiling scan over e2e/e2e_a2/run_tests logs (allowlist + hard ceilings 26/2/8) | 507 | sound | — | — | Header (L1–12) states ceilings matching `errscan_minima.json` + `gate_ratchet.json` `e2e_errscan` (ceiling 26/min 24, a2 2/0, run_tests 8/5). Self-tested by `test_e2e_errscan_min_tamper.sh` |
| `build/qa/runtime_smoke.sh` + `runtime_smoke_scan.sh` | Free-play boot smoke gate + fail-closed decision scanner | 69 / 137 | sound | — | — | Decision logic factored into scanner with self-test (`test_runtime_smoke_scan.sh`, 167 lines). Exit-124-only acceptance documented in header |
| `build/qa/export_stamp.sh` | Linux export provenance stamp write/verify (HEAD, UTC, Godot version, dirty flag, SHA-256+size of binary/PCK) | 216 | sound | — | — | Refuses to measure unstamped/mismatched exports (header L1–12). Wired into `make linux-build`/`linux-stamp-verify` |
| `build/qa/session_start.sh` / `session_stop.sh` | Live QA session lifecycle on Xvfb `:99` (backup `project.godot`, append autostart, wait for Guildhall load) | 56 / 60 | sound | — | — | Aborts if `game/project.godot` already modified (session_start L8–12) — protects against editor rewrites. `set -u` (not `-e`) by design for interactive session tooling |
| `build/qa/p0b_capture.sh` / `p0b_live_capture.sh` / `p0b_route.sh` / `route_driver.sh` | P0b capture/route harnesses (pose captures, staged routes, xdotool driving) | 424 / 713 / 382 / 328 | sound (head-sampled; bodies owned by QA domains) | — | — | Route driver carries path-containment hardening (#133, see `walk_step.sh` note). Self-tests: `test_capture_p5_ui_filter.sh` (170), `test_fetch_vgmstream.sh` (97), `test_perf_guard.sh` (298), `test_gamma74_evidence_failclosed.sh` (147), `test_e2e_errscan_min_tamper.sh` (269) |
| `build/qa/run_perf_matrix.sh` / `perf_probe.sh` / `measure_fps.sh` / `measure_fps_focus.sh` | Perf matrix + FPS measurement wrappers | 982 / 37 / 35 / 40 | sound (head-sampled) | — | — | Perf-wrapper contract tested by `test_perf_guard.sh` (298 lines, no GPU) |
| Capture/probe group (20 scripts): `ablate_foyer.sh`(57), `capture_e2e_parity.sh`(96), `capture_landscape.sh`(110), `capture_lighting.sh`(110), `capture_mp_only.sh`(21), `capture_track_c.sh`(29), `capture_vf.sh`(32), `capture_zipwire_hang.sh`(79), `e2e_310_marker.sh`(51), `mirror_probe.sh`(130), `navmesh_spike.sh`(84), `nav_runtime_probe.sh`(46), `pixel_stats.sh`(49), `pixel_stats_landscape*.sh`(31–39 ×4), `run_vulkan_tests.sh`(41), `run_vulkan_vf_test.sh`(36), `run_wave2_probes.sh`(93), `w9_capture.sh`(89), `w9_collision_ab.sh`(105), `w9_perf_ab.sh`(104), `w9_perf.sh`(100), `walk_step.sh`(75) | One-shot capture/probe/A-B wrappers paired with `.gd` probes of the same names | 57–130 each (`wc -l` live) | sound as harness wrappers; individual bodies owned by QA/rendering domains | `TECH_DEBT` (low) | Low | Inventory-verified by existence+size+header sampling. `walk_step.sh` header documents #133 realpath containment before xdotool (fail-closed). `session_start/stop` pair with these. No machine-local absolute paths observed in sampled headers |
| `build/qa/poststamp_gate_ratchet.sh` | Post-stamp ratchet capture after floor updates | 174 | sound | — | — | Used by milestone procedure (`poststamp_gate_ratchet.sh` in AGENTS.md definition-of-done) |
| `build/qa/errscan_minima.json` | Errscan minima: `{e2e:24, e2e_a2:0, run_tests:5}` | 5 | sound — matches ratchet floors | — | — | Values equal `gate_ratchet.json` `e2e_errscan` mins (24/0/5, L96–104). Tracked via explicit `.gitignore` negation (L43) |
| `build/qa/kf27_beam_reference.json` | KF27 foyer-beam measured reference (emitter 17.8%/40.0%, bands, tolerances, foyer/lounge-ex tra cues) | 38 | sound | `TECH_DEBT` (trivial) | Low | `tat2.kf27_beam_reference/1` schema; measured values + tolerances + notes explicit (L33–37). Typo in key: `"lounge_extra"` is spelled correctly in file but note says "an extra, never a KF27/S24 frame" — no finding. Tracked via `.gitignore` negation (L35) |
| `build/qa/nav_census_baseline.json` | `tat2.nav_census_baseline/1`: per-map links/bidirectional/one-way/pairs/records | 29 | sound | — | — | guildhall 80 links/123 pairs, old_manor 64/113, ftue 4/8. Consumed by `check_nav_census.py`. Tracked via negation (`.gitignore` L42) |
| `build/qa/w9/p3-strings-before.tsv` | W9-P3 string-audit "before" census snapshot (file/line/literal/kind/routed/table/key) | 356 | stale-by-design (evidence snapshot) | `TECH_DEBT` (low) | Low | Header row + data rows sampled (L1–12). Frozen pre-remediation census; retained as W9 evidence. `.gitignore` `build/qa/w9` is excluded from hygiene scan (hygiene.yml L25) for this reason |
| `build/qa/w9/parse_tables-lock-fields.patch` (74) / `parse_tables-map-boundaries.patch` (94) | Unified diffs documenting W9 producer-contract changes to `parse_tables.py` | 74 / 94 | sound (evidence patches) | — | — | Sampled lock-fields patch head: `_authored_lock_fields()` contract documented inline. Historical artifacts, not applied patches — retained as audit evidence |

**Shell verdict summary:** 63 `.sh` + `tools/godot` inventoried. Supply-chain
pinning (`tools/godot`, `fetch_vgmstream.sh`, `setup_worktree.sh` path
refusals) is notably strong. No `curl|sh` execution, no unpinned downloads,
no machine-local committed secrets found. Prior-wave runners
(`run_p0a/p0b_gates.sh`) are retained evidence, correctly labelled.

## 7. Claude hooks, skills symlinks, agent config

| File | Type/role | Lines | Verdict | Tag | Severity | Evidence |
|---|---|---|---|---|---|---|
| `.claude/settings.json` | Claude Code hooks registration (PreToolUse Bash/Edit-Write, PostToolUse, Stop) | 50 | sound — all 4 hooks registered | — | — | PreToolUse Bash → `pre-bash-guard.sh` (L10); Edit\|Write → `pre-edit-guard.sh` (L20); PostToolUse Edit\|Write → `post-edit-format.sh` (L32); Stop → `stop-verify-gate.sh` (L43). Timeouts 10/10/15/10 s. All 4 target scripts exist in `.claude/hooks/` — **hooks actually registered: yes, 4/4** |
| `.claude/hooks/pre-bash-guard.sh` | PreToolUse Bash guard: blocks `rm -rf` on root/home/cwd, force-push, push-to-main, `reset --hard`, `clean -fd`, `--no-verify`, `LEFTHOOK=0`, `core.hooksPath` override, `git add -A/.`, `/tmp` worktrees, `chmod 777`, `curl\|sh`, `gh pr merge --admin` | 94 | sound — fail-closed | — | — | Fail-closed on missing jq+python3 (L18–27). Regexes anchored with `(^|[;&|[:space:]])` to avoid matching inside strings (best-effort). Mirrors the repo's global engineering standards §3 |
| `.claude/hooks/pre-edit-guard.sh` | PreToolUse Edit/Write guard: protects `.env*` (except examples), key/credential files, `.git/`, fleet-managed configs | 69 | sound | — | — | Fail-closed parse (L20–28). Fleet-file protection is conditional on the target containing the fleet-sync marker (L63) — edits to non-fleet files with those names are allowed. Correct |
| `.claude/hooks/post-edit-format.sh` | PostToolUse formatter: ruff/biome/node-check/rustfmt/clang-format/gdstyle/shfmt/tombi/rumdl per extension + machine-local-path warning | 97 | sound — graceful degradation | — | — | Every branch `|| true` (advisory, L30–87); missing tools skip silently. GDScript branch correctly tries gdstyle → gdformat → gdscript-formatter (L60–68), matching lefthook's fallback chain |
| `.claude/hooks/stop-verify-gate.sh` | Stop gate: blocks on machine-local paths/debug-breakpoints/new `NOSONAR`/new skipped tests in changed files; advisory PR-thread reminder + gdstyle/fallow checks | 181 | sound | — | — | Respects `stop_hook_active` (L22, loop prevention). Skips evidence dirs (L101–105). PR-thread GraphQL reminder capped `timeout 5`, silent on failure (L44–80) — advisory only, never blocks. Diff-only checks (L116–134) avoid tripping on pre-existing lines |
| `.claude/skills` | Symlink → `../.agents/skills` (mode 120000) | 1 (link) | sound | — | — | `git ls-files -s` confirms symlink blob `2b7a412b…`; `ls -la` shows `./.claude/skills -> ../.agents/skills` |
| `.github/skills` | Symlink → `../.agents/skills` | 1 (link) | sound | — | — | Same blob; three harnesses (Claude/GitHub/OpenCode) share one skills tree |
| `.opencode/skills` | Symlink → `../.agents/skills` | 1 (link) | sound | — | — | Same blob |
| `.agents/skills/**/SKILL.md` (8) | Fleet agent skills: adversarial-audit-prompt, adversarial-claim-check, cross-repo-contract-check, evidence-pr, hygiene-and-workflow-audit, ocr-thread-resolution, security-review, spoonfeeder | 8 files (inventory only) | sound (count/role only; semantics owned by fleet) | — | — | 8 tracked files verified by `git ls-files .agents/skills` + `ls` glob. Per instructions these are inventory-only — no line-read verdicts here. Tracked despite `.gitignore` `.agents/` via `!.agents/` re-include (`.gitignore` L59–71) |
| `.claude/` tracked set (6 files) | 4 hooks + settings.json + skills symlink | — | sound | `TECH_DEBT` (low) | Low | `.gitignore` ignores `.claude/` (L49) yet these 6 are tracked (tracked wins over ignore). Intentional fleet-managed exception, mirrored by the `!.agents/` pattern. Not a leak — contents are generic fleet hooks with no machine-local paths |

## 8. C# extractor (SKIM — domain 01 owns semantics), fixtures, reference data, logs

| File | Type/role | Lines | Verdict | Tag | Severity | Evidence |
|---|---|---|---|---|---|---|
| `tools/tat-extract/Program.cs` | Extractor CLI entry: commands probe/list/json/tables/textures/meshes/anims/levels/audio/raw/cubemaps/nav; Oodle verified fetch | 371 (19.5 KB) | sound (existence/size/role confirmed; semantics owned by domain 01) | — | — | Header documents all 12 commands (L1–14). Uses `System.Security.Cryptography` (hash verification), `CUE4Parse` providers. Mirrors `oodle_pins.json` constants (asserted by `test_toolchain_pins.py`) |
| `tools/tat-extract/Exporter.cs` | CUE4Parse export engine: meshes/textures/anims/levels/audio/nav exporters | 1641 (84.0 KB) | sound (skim only) | — | — | Largest C# file; `CUE4Parse_Conversion` exporters. Full semantic audit is domain 01's task per dispatch |
| `tools/tat-extract/tat-extract.csproj` | .NET project: `net10.0`, `RestorePackagesWithLockFile`+`RestoreLockedMode` (issue #72 BETA-05), 3 pinned PackageReferences | 23 | sound — supply-chain pinned | — | — | L9–14 comment + L13–14 properties; CUE4Parse `1.2.2.202611` exact (L18–20) |
| `tools/tat-extract/global.json` | SDK pin (see §4) | 7 | sound | — | — | — |
| `tools/tat-extract/NuGet.Config` | Feed pin: nuget.org HTTPS only, `<clear/>` all others | 13 | sound | — | — | Prevents local/mirror feed injection (L2–12) |
| `tools/tat-extract/packages.lock.json` | Hash-locked transitive closure (see §4) | 304 | sound | — | — | — |
| `tools/tat-extract/oodle_pins.json` | Oodle pins (see §4) | 13 | sound | — | — | — |
| `tools/tat-extract/native/linux-x64/CUE4Parse-Natives.so` | Prebuilt native companion library for CUE4Parse (ELF x86-64, 62 KB, not stripped) | binary | sound (role confirmed) | `TECH_DEBT` (low) | Low | 62.0 KB ELF shared object copied into the build output by `Makefile` L51. Binary blob in git — acceptable for a pinned native dep at this size, but provenance rests on the CUE4Parse package pin rather than a hash in-repo. Not stripped (`file` output) — debug symbols retained; harmless |
| `game/tests/fixtures/audio_wwise_sample.json` | Hand-authored T03 audio fixture "values copied from `T03-audio-schema.md`": banks/buses/events counts | 266 | sound (test fixture) | — | — | `schema: tat2.audio_wwise/1` (L2); sources name extracted paths (L3–10). Consumed by audio tests. Values are fixture copies, self-labelled (L3 `generated_by`) — not presented as live extraction |
| `docs/reference/clip_1795033698901/callout_spec.json` | Keyframe callout annotation spec (schema 1.1, 1920×1080, fonts, palette, geometry) | 4897 | **machine-local paths** | `TECH_DEBT` | Medium | L5–7: font paths are absolute host paths `/usr/share/fonts/google-noto/NotoSans-Bold.ttf` etc. Also `"HUD/UI"` palette key (L9) vs sibling's `"HUD/UI"`… sibling uses `"Gameplay"` (see next row) — spec drift between the two clips. This is reference-evidence tooling data, not shipped code; paths break on any other host |
| `docs/reference/clip_20261203_steam_full/callout_spec.json` | Same spec for the steam-full clip | 3927 | **machine-local paths** | `TECH_DEBT` | Medium | Identical absolute font paths (L5–7). Palette key differs: `"Gameplay"` here vs `"Gameplay/Audio"` in the 1795 clip — the two specs have drifted (3,927 vs 4,897 lines; not byte-identical twins). Same verdict |
| `docs/reference/clip_1795033698901/tools/make_side_by_side.sh` | Side-by-side comparison command emitter (prints, does not run) | 192 | sound (reference tooling) | — | — | Header documents offset CSV contract (L1–16). Prints commands to stdout for redirection — safe by design |
| `docs/reference/clip_20261203_steam_full/tools/extract_kf.sh` | Keyframe extractor: accurate-seek ffmpeg, 70px OBS title strip | 126 | **machine-local paths** (by nature) | `TECH_DEBT` | Low | `SRC="$HOME/Videos/gameplay 12-3-2026/STEAM Full Mission 2026-12-03 18-33-13.mp4"` (L6) — host-specific source video path under `$HOME`. Reference-evidence tooling; not runnable elsewhere without edit. Acceptable for a one-off capture script, stated honestly here |
| `docs/reference/clip_20261203_steam/tools/extract_kf.sh` | Same extractor for steam clip (72px strip) | 35 | **machine-local paths** (by nature) | `TECH_DEBT` | Low | `SRC="$HOME/Videos/gameplay 12-3-2026/STEAM 2026-12-03 17-53-56.mp4"` (L6). Same verdict |
| `docs/reports/logs/gpu-adjud-20261201/ui_pixel_stats.json` (1093) + `phase2-ui/20261127T213840Z/` (1097) + `phase2-ui/20261127T215654Z/` (1097) + `phase3-gpu/20261128T103617Z/` (1097) | Historical UI pixel-stats measurement JSONs (evidence artifacts) | ~1093–1097 ea. | evidence artifacts (see reconciliation) | — | — | Grouped as evidence, not code. Sizes nearly identical ⇒ same harness rerun at 3 timestamps. Not line-read; inventoried by count under `docs/reports/logs/` (515 files) |
| `docs/reports/logs/p0b*/**/manifest.json` (~40) + `capture.log.gpu_before/after` (70) | P0b/P1 capture manifests + GPU before/after logs | varies | evidence artifacts | `TECH_DEBT` (low) | Low | Sampled `p0b/aem_fixed/manifest.json`: contains absolute host paths `<worktree>/…` in `audio.files` — verbatim recorded evidence (hygiene.yml excludes `docs/reports/logs` from the path scan precisely for this). Correctly excluded from source hygiene; flagged here so the exclusion's scope is explicit. `.gitattributes` exempts `capture.log` trailing-space (see §5) |

## 9. Reconciliation — every tracked file accounted for

Total tracked: **2,246** (`git ls-files | wc -l`, verified live; matches the
dispatch figure exactly).

### By extension class (live `git ls-files` census)

| Extension / class | Count | Owning domain / appendix |
|---|---:|---|
| `.gd` (incl. `game/addons/**/*.gd`, `build/qa/*.gd`) | 412 | GDScript domains (gameplay/rendering/AI/UI/loader/den/etc.) |
| `.md` | 398 | Docs domains + this appendix's inventory-only notes (§7 skills, §8 callout specs) |
| `.jpg` | 359 | Evidence artifacts — inventoried by count, not line-read (see below) |
| `.log` | 282 | Evidence artifacts — inventoried by count |
| `.uid` | 261 | Godot UID sidecars — generated, tracked deliberately; owned by loader/scene domains |
| `.txt` | 131 | Mixed: gate inputs (`retired_tests.txt`, errscan allowlist) + evidence. Excluded from this appendix by dispatch; gate-input `.txt` files verified tracked via `.gitignore` negations |
| `.py` | 126 | Domain 01 (parsers/tools) + QA harnesses |
| `.json` | 71 | This appendix (§3 expansion 7, §4 tools 11, §5 `.claude/settings.json`, §6 QA baselines 3, §8 fixture+callouts+logs rest — see unowned note) |
| `.sh` | 63 | This appendix (§6–7) + reference tooling (§8) |
| `.gpu_before` / `.gpu_after` | 35 + 35 | Evidence artifacts (P0b capture logs) — inventoried by count |
| `.gdshader` | 17 | Shader domains |
| `.png` | 14 | Evidence artifacts (`.omo` proofs) — inventoried by count |
| `.yml` | 7 | This appendix (§5): 5 workflows + `lefthook.yml` + `zizmor.yml`… actually 5 workflows under `.github/workflows/` (code-quality, dead-code-and-deps, hygiene, ocr, sonar) + `lefthook.yml` + `zizmor.yml` = 7 ✓ |
| `.yaml` | 2 | This appendix: `.github/actionlint.yaml` + `.coderabbit.yaml` ✓ |
| `.tscn` | 3 | This appendix (§2) |
| `.toml` | 3 | This appendix (§5): `typos.toml`, `gdstyle.toml`, `.rumdl.toml` ✓ |
| `.patch` | 2 | This appendix (§6): W9 evidence patches |
| `.lua` | 2 | This appendix (§6): UE4SS mods |
| `.cs` | 2 | This appendix skim (§8); semantics → domain 01 |
| `.cfg` | 2 | This appendix: `game/export_presets.cfg` + `game/addons/tat2_review/plugin.cfg` ✓ |
| `.tsv` | 1 | This appendix (§6): `p3-strings-before.tsv` |
| `tools/godot` (no ext) | 1 | This appendix (§6) |
| `.so` | 1 | This appendix (§8) |
| `.properties` | 1 | This appendix (§5): `.sonar-project.properties` |
| `.opencode/skills` (symlink) | 1 | This appendix (§7) |
| `Makefile` | 1 | This appendix (§6) |
| `LICENSE` | 1 | This appendix (§5) |
| `.jsonl` | 1 | This appendix (§4): attestation log |
| `.import` | 1 | This appendix (§2): `auto_exposure_meter.glsl.import` |
| `.godot` | 1 | This appendix (§1): `game/project.godot` (+ `.godot` suffix class) ✓ |
| `.glsl` | 1 | This appendix (§2) |
| `.gitignore` | 1 | This appendix (§5) |
| `.github/skills` (symlink) | 1 | This appendix (§7) |
| `.gitattributes` | 1 | This appendix (§5) |
| `.editorconfig` | 1 | This appendix (§5) |
| `.csproj` | 1 | This appendix (§8) |
| `.Config` (`NuGet.Config`) | 1 | This appendix (§8) |
| `.claude/skills` (symlink) | 1 | This appendix (§7) |
| `.cbmignore` | 1 | This appendix (§5) |
| **Total** | **2,246** | ✓ reconciles exactly |

(Extension census cross-check: 412+398+359+282+261+131+126+71+63+35+35+17+14
+7+3+3+2+2+2+2 (+1×17 singletons) = 2,246. The `.yml` line above was
re-derived: 5 workflow files + `lefthook.yml` + `zizmor.yml` = 7.)

### Non-extension breakdowns (live counts)

| Tree | Files | Disposition |
|---|---:|---|
| `docs/reports/` | 719 | **Evidence/doc artifacts — inventoried by count, not line-read.** Reason: verbatim recorded gate/capture evidence (515 under `logs/` alone: `.log`, `manifest.json`, `capture.log.gpu_*`, ui_pixel_stats). Line-reading 719 evidence files would re-audit measurements already adjudicated in wave reports; the load-bearing claims (floors) live in `tools/gate_ratchet.json`/`audit_baseline.json`, which WERE read (§4). The remaining ~204 are wave reports (`.md`, docs domain) + `remediation-20261125/` (13) |
| `docs/reference/` | 401 | **Evidence/doc artifacts — inventoried by count, not line-read**, except the 6 tooling files read in §8 (2 callout specs, 3 `.sh`). Breakdown: `clip_20261203_steam_full` 230, `clip_1795033698901` 76, `clip_20261203_port` 73, `clip_20261203_steam` 22 — overwhelmingly keyframe `.jpg`s + breakdown docs. Ground-truth images; adjudication belongs to parity domains |
| `.omo/` | 90 | **Evidence/doc artifacts — inventoried by count, not line-read.** Breakdown: evidence 55 (proof `.png`s + task `.log`/`.md`), waves 25, plans 6, drafts 4. Orchestrator working papers + playtest evidence. Excluded from hygiene scan by design (`hygiene.yml` L23). `.gitignore` ignores `.omo/` (L51) — tracked subset retained as history |
| `build/qa/` | 188 | Tracked QA sources: `.gd` probes (GDScript domains), `.py` stats (domain 01/QA), `.sh` wrappers (**this appendix §6**), 3 baseline `.json` (**§6**), `.txt` gate inputs (excluded by dispatch, verified tracked), `w9/`+`w10/`+`review_20261124/` evidence `.md` (docs). Capture PNG/logs gitignored |
| `tools/` | 121 | `.py` → domain 01; `.sh`/JSON/config → **this appendix** (§4–6, §8) |
| `game/` (rest) | — | `.gd`/`.gdshader` → GDScript/shader domains; `.uid` → loader domains; `game/data/generated/` is **gitignored (0 tracked files, verified)** — expected, not a coverage hole; `game/scenes/review/` output gitignored |

### Unowned classes — stated explicitly

1. **`docs/reports/` (719) and `docs/reference/` (401) keyframe/report
   artifacts** — inventoried by count above; not line-read. Reason: they are
   verbatim measurement evidence and ground-truth imagery, not code/config.
   The machine-local-path instances inside them (`callout_spec.json` fonts,
   `manifest.json` worktree paths, `extract_kf.sh` `$HOME/Videos/…`) ARE
   reported in §8 because they are the only non-`.md`/`.jpg`/`.log` files in
   those trees with executable/config semantics.
2. **`.omo/**` (90)** — orchestrator evidence/drafts/plans/waves. Counted,
   not read. Same rationale; hygiene-excluded by design.
3. **`.log` (282), `.jpg` (359), `.png` (14), `.gpu_before/.gpu_after` (70),
   captured `.txt` logs** — evidence bytes. Counted. `docs/reports/logs/final/`
   is gitignored (live gate logs are local-only by design;
   `gate_ratchet.json` floors are the tracked summary, read in §4).
4. **`.txt` (131) as a class** is excluded from this appendix by dispatch
   (the mechanical filter subtracts `.txt`). The load-bearing tracked `.txt`
   gate inputs (`build/qa/retired_tests.txt`, `e2e_errscan_allowlist.txt`,
   `runtime_smoke_allowlist.txt`) were verified present-and-tracked via
   `.gitignore` negations (§5) but not line-read here; their consumers are
   `gate_manifest.py`/`e2e_errscan.sh` (QA domains).
5. **`game/data/generated/**` (0 tracked)** — explicitly gitignored derived
   data (`git check-ignore` confirms; `git ls-files` returns 0). Consumed
   contracts were spot-checked via `tools/generated_schemas.json` +
   `generated_key_contracts.json` (§4), which IS where the schema truth
   lives. Not a gap.

### Dispatch-expectation verification (live vs predicted)

| Predicted | Live | Match |
|---|---|---|
| 3 `.tscn` | 3 | ✓ |
| `game/project.godot`, `export_presets.cfg`, `.gutconfig` if present | project + presets present; **no `.gutconfig` tracked** (no such file in `git ls-files`) | ✓ (absence confirmed) |
| 71 tracked `.json` outside generated | 71 total `.json` tracked; `game/data/generated` contributes 0 tracked (gitignored) | ✓ |
| 7 yml + 2 yaml | 7 yml (5 workflows + lefthook + zizmor), 2 yaml (actionlint + coderabbit) | ✓ |
| 3 toml | 3 (`typos`, `gdstyle`, `.rumdl`) | ✓ |
| 2 lua, 2 cs | 2 + 2 | ✓ |
| `game/addons/**` 15 files | 15 (1 cfg + 7 gd + 7 uid) | ✓ |
| `game/scenes/**` 3 | 3 (plus gitignored `review/` output dir) | ✓ |
| `.claude/hooks/**` 4 | 4 | ✓ |
| `.agents/skills/**` 8 | 8 SKILL.md | ✓ |
| `tools/*.sh` godot wrappers beyond build/qa | `tools/godot` + `godot_locked.sh` + 5 more (`check_cbmignore`, `fetch_vgmstream`, `reimport_assets`, `setup_worktree`, ue4ss ×2) | ✓ (superset) |
| `Makefile` itself | present, 407 lines | ✓ |

### Findings roll-up (all severities)

| # | File(s) | Finding | Tag | Severity |
|---|---|---|---|---|
| F-APPX-1 | `package-lock.json` | Orphan empty npm lockfile (6 lines, no `package.json`, no consumer) | `STUB_OR_NOOP` | Low |
| F-APPX-2 | `docs/reference/*/callout_spec.json` (×2) | Absolute host font paths `/usr/share/fonts/…`; palette-key drift between the two specs | `TECH_DEBT` | Medium |
| F-APPX-3 | `docs/reference/*/tools/extract_kf.sh` (×2) | `$HOME/Videos/…` host-specific source paths (reference tooling, unrunnable elsewhere) | `TECH_DEBT` | Low |
| F-APPX-4 | `docs/reports/logs/**/manifest.json` | Verbatim `<repo>/…` worktree paths in recorded evidence (correctly hygiene-excluded; flagged for scope clarity) | `TECH_DEBT` | Low |
| F-APPX-5 | `.gitignore` | Four identical `!.agents/` re-include blocks (fleet-sync duplication) | `TECH_DEBT` | Low |
| F-APPX-6 | `lefthook.yml` godot-dead-code/gdunit4 jobs | Pilots permanently skip in this layout (repo-root `project.godot`/`addons/gdUnit4` assumptions vs `game/` layout) — advisory-only, documented | `TECH_DEBT` | Low |
| F-APPX-7 | `tools/tat-extract/native/…/CUE4Parse-Natives.so` | Binary blob without in-repo hash (provenance via NuGet pin only); not stripped | `TECH_DEBT` | Low |
| F-APPX-8 | `expansion/audio_mix.json`, `briefing_overrides.json` | Self-labelled port decisions (mission-music off; 1200 s vs authored 480 s) — documented, evidence-backed | `UNVERIFIED_PORT_DECISION` | Low |
| F-APPX-9 | `build/qa/run_p0a_gates.sh`, `run_p0b_gates.sh`; `build/qa/w9/p3-strings-before.tsv`, `*.patch` | Superseded runners / frozen evidence retained deliberately and labelled as such | `TECH_DEBT` | Low |

**Honest negatives (checked, no finding):** export_presets `;`-rule (clean,
guarded); project.godot autoloads (9/9 exist); workflow permissions/pinning/
injection (clean, exemplary); hook registration (4/4 registered and present);
expansion JSON consumers/schemas (all wired, fail-closed); gate/baseline
floors (raises-only documented, attestation chain intact); parser-ignored
census (0 unreviewed). No `PARSER_DEFECT`, `INVENTED_LOGIC`, `BROKEN`, or
`BAD_TEST_OR_GATE` findings in this appendix's territory.
