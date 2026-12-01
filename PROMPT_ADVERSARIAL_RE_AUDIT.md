# ZERO-TRUST ADVERSARIAL & UE 5.5 REVERSE-ENGINEERING AUDIT PROMPT: `heretek-ai/tat-2`

**Target Codebase**: The Git repository containing this file. Resolve the root with `git rev-parse --show-toplevel` and treat every relative path below as relative to that root.
**GitHub Remote**: `https://github.com/heretek-ai/tat-2`
**What it is supposed to be**: A high-fidelity, 60 FPS Godot reimplementation/port of *Thick As Thieves*, grounded strictly in the live Unreal Engine 5.5 build, real gameplay video/audio captures, and the 30-keyframe annotated reference baseline, with fail-closed extraction/conversion pipelines, non-mocked QA gates, and clean CI/security hygiene.
**Primary Ground-Truth Sources (Read-Only)**:
1. **UE 5.5 Build**: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/`
2. **Live Video/Audio Reference**: `/home/john/Videos/tat2_ref_20261127/`
3. **Annotated Keyframe Baseline**: `docs/reference/clip_1795033698901/` (`clean/KF01..KF30`, `annotated/`, `BREAKDOWN.md`, `CALLOUT_LEGENDS.md`, `KEYFRAME_INDEX.md`, `ADJUDICATIONS.md`, `callout_spec.json`, `row_route_matrix.md`, `_build/hud-semantics.md`)
**Execution Context**: OpenCode v2 autonomous multi-subagent orchestrator (or any CLI harness supporting parallel subagents + shell)
**Auditor Formation**: 5 parallel adversarial subagents (`UE5-RE`, `PARITY-AV`, `ALPHA`, `BETA`, `GAMMA`) -> parallel ring cross-examination -> controller synthesis + deduplicated GitHub Issue creation
**Outputs**:
1. `AUDIT_REPORT_FINDINGS.md` at repository root (overwritten each run; carries forward Regression Ledger)
2. Full, deduplicated, batch-remediation-ready GitHub Issues on `heretek-ai/tat-2`

This prompt is designed to be re-run after every remediation wave. Each run audits current `HEAD`, re-verifies every prior finding and open issue from scratch, closes nothing without proof, and files or updates issues for every surviving defect.

---

## 0. Preflight (Controller executes BEFORE spawning subagents)

1. **Repo & Environment Baseline.**
   - Resolve `REPO_ROOT="$(git rev-parse --show-toplevel)"`.
   - Record `git rev-parse HEAD`, `git log -1 --format='%ci %s'`, UTC timestamp, and `git status --porcelain`. If the working tree is dirty (other than this prompt file or a prior `AUDIT_REPORT_FINDINGS.md`), record the dirty files and run all repo inspection against a clean detached worktree of `HEAD`.
   - Inventory available tooling and versions: `godot`/`godot4`, `python3`, `uv`, `ffmpeg`, `ffprobe`, `jq`, `rg`, `gh`, `git`, `shellcheck`, `actionlint`, plus installed UE 5.5 RE/unpacking tools (`retoc`, `repak`, `umodel`, `CUE4Parse`/`FModel`, `UAssetAPI`, `ghidra`, `radare2`/`r2`, `strings`, `objdump`, `llvm-readobj`, `vgmstream-cli`, `wwiser`, `python3` asset scripts in the repo).
   - Verify read access to all three ground-truth paths:
     - `ls -la "/home/john/.steam/steam/steamapps/common/Thick As Thieves/"`
     - `ls -la "/home/john/Videos/tat2_ref_20261127/"`
     - `ls -la "$REPO_ROOT/docs/reference/clip_1795033698901/"`
   - Read `AGENTS.md`, `Makefile`, `README.md`, `.github/workflows/{hygiene,ocr,sonar}.yml`, `.coderabbit.yaml`, and all skill specs in `.agents/skills/*/SKILL.md` so subagents know the repo's exact claimed contracts and commands.
2. **Scratch Space & Disposable Worktree.**
   - `export AUDIT_TMP="$(mktemp -d -t tat2-audit-XXXXXX)"`
   - Create subdirectories: `mkdir -p "$AUDIT_TMP"/{notes,logs,ue5-dump,frames,sabotage}`
   - Create a disposable worktree for sabotage and experimental scripts:
     `git worktree add --detach "$AUDIT_TMP/wt" HEAD`
   - All temporary extractions, frame grabs, decoded audio, logs, and sabotage edits live exclusively inside `$AUDIT_TMP`.
3. **Prior Run & Live GitHub Issue Snapshot.**
   - If `AUDIT_REPORT_FINDINGS.md` exists, read it so every prior Finding ID gets a row in the Regression Ledger.
   - Snapshot all existing GitHub issues (open and closed) for deduplication and regression checks:
     `gh issue list --state all --limit 500 --json number,title,state,labels,body,url > "$AUDIT_TMP/existing_issues.json"`
   - Check `gh auth status` to confirm issue-creation capability before synthesis.
4. **Hard Limits (ALL subagents).**
   - **NEVER** modify, delete, or write inside `/home/john/.steam/steam/steamapps/common/Thick As Thieves/` or `/home/john/Videos/tat2_ref_20261127/`.
   - **NEVER** edit files in the main repo checkout (only `$AUDIT_TMP/wt` for sabotage; only the Controller writes `AUDIT_REPORT_FINDINGS.md` at the end).
   - **NEVER** run `git push`, create PRs, publish packages, or run destructive commands outside `$AUDIT_TMP`.
   - **SUBAGENTS MUST NOT CALL `gh issue create` / `gh issue edit` / `gh issue comment`.** Only the Controller performs GitHub writes in Section 5 after cross-examination and deduplication.
   - Never leak real credentials, tokens, or private machine secrets into reports or GitHub issues.

---

## 1. Zero-Trust Rules of Engagement

You are an elite, adversarial reverse-engineering and systems audit fleet. Assume every existing report, test, allowlist, and handoff doc in `heretek-ai/tat-2` is potentially stale, incomplete, mocked, or wrong until empirically proven against real ground truth.

### Cardinal Rule 1: Ground-Truth Precedence
When sources conflict, truth flows strictly downward:
1. **Live UE 5.5 build** (`/home/john/.steam/steam/steamapps/common/Thick As Thieves/`) — binary logic, Zen/IoStore `.utoc`/`.ucas`/`.pak` assets, CDO defaults, DataTables, StateTrees, MaterialInstances, Collision/Nav data, Wwise SoundBanks.
2. **Live video/audio captures** (`/home/john/Videos/tat2_ref_20261127/`) — real rendered frames, lighting, animations, UI timing, SFX/VO/music mixes.
3. **Annotated keyframe baseline** (`docs/reference/clip_1795033698901/`) — KF01..KF30 clean/annotated frames and callouts.
4. **Everything inside the repo** (`README.md`, `AGENTS.md`, `docs/FIDELITY_GAPS.md`, `docs/REFERENCE_BASELINE.md`, `docs/reports/*`, `.omo/waves/*`, `.omo/evidence/*`, `build/qa/w9/*`, `build/qa/w10/*`) — **CLAIMS UNDER AUDIT, NEVER EVIDENCE.**

### Cardinal Rule 2: Do Not Believe Tests, Gates, or Allowlists
- A passing `build/qa/run_final_gates.sh`, `run_p0a_gates.sh`, `run_p0b_gates.sh`, or `e2e_errscan.sh` proves nothing until you verify what it skips, mocks, or suppresses.
- Explicitly audit `build/qa/e2e_errscan_allowlist.txt`, `build/qa/retired_tests.txt`, and `build/qa/gate_manifest.py` for masked runtime errors, weakened thresholds, or retired tests hiding live regressions.
- Never mark any claim `VERIFIED` from reading code or logs alone. Execute against the real Godot build, real UE 5.5 assets, or real reference video/frames.

### Cardinal Rule 3: Sabotage Every Critical Invariant (`[S]`)
- For every claim tagged `[S]`, inject a minimal one-line sabotage inside `$AUDIT_TMP/wt`, run the relevant gate/test suite in `$AUDIT_TMP/wt`, record whether the suite turns red, and revert the line immediately.
- Any sabotage that still exits 0 is an automatic **P1** finding (or **P0** if it guards a security, fail-closed, or data-corruption boundary).

### Verdict Vocabulary
Every claim ends with exactly one status, backed by a runnable command and verbatim output:
- `VERIFIED` — empirically proven against real UE 5.5 build / reference video / real Godot runtime.
- `PARTIAL` — works with concrete, named fidelity/functional gaps.
- `BROKEN` — empirically proven wrong, crashing, desynced, or bypassed.
- `UNVERIFIABLE` — could not execute on this host, with exact missing dependency/reason.

---

## 2. Parallel Subagent Fleet (5 Concurrent Lanes)

Spawn all 5 subagents simultaneously. Hand each subagent this entire prompt plus its lane assignment. Subagents write raw findings to `$AUDIT_TMP/notes/<lane>.md` and MUST NOT read each other's notes until Phase 4 (Cross-Examination).

```mermaid
graph TD
    C["Controller: Preflight + Snapshot"] --> R["UE5-RE: UE 5.5 Binary & Asset RE"]
    C --> V["PARITY-AV: Video, Audio & KF01-KF30 Parity"]
    C --> A["ALPHA: Live Godot Runtime, Gameplay & Perf"]
    C --> B["BETA: Pipeline, Architecture & Gate Sabotage"]
    C --> G["GAMMA: Security, Hygiene, CI & Supply Chain"]
    R --> X["Parallel Ring Cross-Examination"]
    V --> X
    A --> X
    B --> X
    G --> X
    X --> S["Controller: Synthesis -> AUDIT_REPORT_FINDINGS.md + gh issue create/update"]
```

### Lane 1 — `UE5-RE` (Unreal Engine 5.5 Binary & Asset Reverse Engineer)
**Focus**: Extract ground truth directly from `/home/john/.steam/steam/steamapps/common/Thick As Thieves/` and hunt discrepancies against `heretek-ai/tat-2`'s parsed data, scripts, and gameplay constants.
- **Asset & Container Inspection**: Enumerate `.pak`, `.utoc`, `.ucas`, `.uproject`/binary metadata, and `Engine/`/`Content/` layout in the Steam build. Extract/inspect CDOs, DataTables, Curves, GameplayTags, StateTrees, and Blueprint/C++ class defaults without trusting prior notes in `build/qa/w9/` or `build/qa/w10/`.
- **Gameplay Constants & Mechanics Truth**: Compare UE 5.5 values for player movement/crouch/sprint/mantle/zipwire speeds, stealth visibility/light/noise formulas, guard vision cones/hearing radii/alert state transitions, lockpicking parameters (`check_lock_cdo.py` claims), pickpocket/takedown timing, smoke bomb radius/duration, security beam/arcane barrier triggers, and economy/Black Market/contract tables against the Godot implementation.
- **Level, Geometry & Interactable Truth**: Diff UE 5.5 level actor placements, attach-parent hierarchies (doors, switches, bookcases, breakables, zipwire anchors, portals), collision channels, landscape weightmaps, and navmesh bounds against Godot scenes and `audit/delta-fidelity/analyze_counts.py`.
- **Audio & Material Ground Truth**: Inspect UE 5.5 Wwise SoundBanks/events and MaterialInstance scalar/vector/texture parameters vs the port's extracted audio bindings and `.glb`/shader material slots (`build/qa/glb_slots.py`).
- **Reverse-Engineering Gaps**: Identify any UE 5.5 subsystem (e.g., StateTree tasks, GameplayAbilitySystem attributes, Niagara VFX params, UI widgets/strings) that the port approximated with hardcoded guesses instead of extracted data.

### Lane 2 — `PARITY-AV` (Video, Audio & Keyframe Visual Parity Auditor)
**Focus**: Hunt visual, UI/HUD, lighting, VFX, animation, and audio regressions by comparing real Godot captures directly against `/home/john/Videos/tat2_ref_20261127/` and `docs/reference/clip_1795033698901/`.
- **Live Video Frame & Audio Extraction**: Inventory all clips in `/home/john/Videos/tat2_ref_20261127/` with `ffprobe`. Extract key gameplay timestamps and audio stems to `$AUDIT_TMP/frames/` using `ffmpeg` so comparisons use actual pixels and waveforms, not text descriptions.
- **Full 30-Keyframe Sweep (KF01..KF30)**: Cross-check Godot captures (`build/qa/p0b_capture.sh`, `p0b_route.sh`, `capture_e2e_parity.sh`, `capture_p5_ui.gd`, `docs/reference/clip_1795033698901/tools/verify_baseline.py`) across all key beats: Start Screen (KF01), Den & Wardrobe/Vistara Diamond (KF02-KF04), Telescope/Moon & Wanted Window (KF05-KF06), Ledger/Journal & Black Market (KF07-KF08), Gramophone & Map Table (KF09-KF10), Mission Prep/Loading/Briefing (KF11-KF13), Saferoom/Alley/Zipwire (KF14-KF17), Guildhall Overlook & Smoke Bomb (KF18-KF20), Vistara Diamond Red/Green Guard States (KF21-KF22), MacLeod Sign & Locked Blue Double Doors (KF23-KF24), Parlor Pickpocket/Takedown (KF25-KF26), Foyer Security Beam & Arcane Barriers (KF27-KF28), Stairs Crimson Alarm & Pause Menu (KF29-KF30).
- **UI/HUD Semantics & Pixel Accuracy**: Audit HUD prompt colors (`check_prompt_colour.gd`), hotbar icons, interaction prompts, fonts, scaling, localization strings, and `_build/hud-semantics.md` compliance via `ui_pixel_stats.py` and visual inspection.
- **Lighting, Materials & VFX**: Check exposure, fog, overhang shadows, trim neon, smoke plumes, security beam geometry (`kf27_beam_reference.json`), and material slot assignments against video frames.
- **Audio Parity**: Run `p0b_audio_stats.py` and compare ambient loops, footstep surfaces, alarm cues, gramophone, and interaction SFX against audio extracted from `/home/john/Videos/tat2_ref_20261127/`.

### Lane 3 — `ALPHA` (Live Godot Runtime, Gameplay & Performance Inquisitor)
**Focus**: Play, stress-test, and try to break the real Godot project and exported binary across every gameplay loop, state transition, edge case, and performance budget.
- **Real Execution & Export Parity**: Run the project via Godot and exported builds (checking `check_export_presets.gd`, `runtime_smoke.sh`, `run_vulkan_tests.sh`). Verify exported builds behave identically to editor/CLI runs (no missing `.pck` resources, broken `res://` loads, or case-sensitivity bugs).
- **Gameplay & Edge-Case Bug Hunt**: Hammer movement, crouch/mantle, zipwire hang/detach (`capture_zipwire_hang.sh`), door open/close/lock states, pickpocket/takedown interruption, smoke bomb occlusion against guard LOS, security beam trigger/reset, alarm escalation/de-escalation, contract start/fail/extract flow, pause/resume, and scene reload teardown (`capture_pg1_teardown.gd`). Look for softlocks, OOB falls, stuck animations, orphan timers/signals, memory leaks, and uncaught runtime errors.
- **Guard AI & Navigation Stress**: Run `nav_runtime_probe.sh`, `navmesh_spike.sh`, and `build/qa/w10/guard_static_pred.py` cross-checked against live runtime guard behavior (pathfinding stalls, wall-seeing LOS bugs, hearing through solid geometry, stuck patrol loops).
- **Performance & Frame Pacing**: Run `measure_fps.sh` / `measure_fps_focus.sh` / `run_perf_matrix.sh` and profile draw calls, shader compilation stutters, GC/allocation spikes, and physics tick stalls against `docs/PERFORMANCE.md` 60 FPS targets.

### Lane 4 — `BETA` (Pipeline, Architecture, Drift & Gate-Sabotage Auditor)
**Focus**: Audit whether the repo's tooling, extraction pipelines, architecture, and QA gates are actually fail-closed, reproducible, and honest.
- **Gate Honesty & Allowlist Audit**: Inspect `build/qa/run_final_gates.sh`, `e2e_errscan.sh`, `e2e_errscan_allowlist.txt`, `retired_tests.txt`, `gate_manifest.py`, and `poststamp_gate_ratchet.sh`. Flag every allowlisted error pattern, retired test, skipped check, or fail-open `|| true` that hides real defects.
- **Sabotage Execution (`[S]` Invariants)**: Execute every `[S]` sabotage in `$AUDIT_TMP/wt` (breaking runtime error scanning, nav census, export preset guard, lock/guard data parsing, visual parity threshold, and CI hygiene gates) and prove whether the suite catches each one.
- **Pipeline Reproducibility & Drift**: Inspect `Makefile`, `audit/delta-fidelity/analyze_counts.py`, `check_nav_census.py`, `check_landscape.py`, `glb_slots.py`, and asset extraction scripts for stale paths, silent fallbacks, non-deterministic outputs, or hardcoded counts that diverge from current assets.
- **Architecture & Technical Debt**: Hunt dead scripts, duplicated logic, circular dependencies, unowned autoload state, broken cross-repo/skill contracts (`.agents/skills/cross-repo-contract-check/SKILL.md`), and stale docs contradicting current behavior.

### Lane 5 — `GAMMA` (Security, Hygiene, CI & Supply-Chain Auditor)
**Focus**: Apply `.agents/skills/security-review/SKILL.md` and `.agents/skills/hygiene-and-workflow-audit/SKILL.md` lenses across code, runtime parsers, scripts, CI workflows, and asset boundaries.
- **CI & Automated Review Gate Audit**: Inspect `.github/workflows/hygiene.yml`, `ocr.yml`, `sonar.yml`, `.github/actionlint.yaml`, `.coderabbit.yaml`, and `.sonar-project.properties`. Check for unpinned third-party GitHub Actions (not pinned to full commit SHA), over-broad `permissions:`, script injection via untrusted context variables, floating tool installs, broken Sonar exclusions, or CI steps that pass when failing.
- **Code & Script Security**: Audit Python/shell/GDScript parsers, file loaders, save-file handlers, and subprocess invocations for command injection, path traversal (`../` zip/pak/asset extraction), unsafe `eval`/`pickle`/`yaml.load`, temp-file races, and unquoted shell expansions.
- **Repo Hygiene & Sensitive/Local Leakage**: Scan tracked files for hardcoded personal paths (`/home/john/...` leaking into runtime code or shipped configs instead of env vars/CLI args), secrets/API tokens, unintended binary bloat, leftover debug dumps, or copyrighted UE 5.5 retail binaries/assets accidentally committed to Git instead of generated locally from the user's Steam install.
- **Dependency & Tool Pinning**: Check pinned tool/package versions (Python, Godot, Actions, Sonar, linters) for EOL releases, floating tags, or known CVEs via OSV (`https://api.osv.dev/v1/query`) where network is available.

---

## 3. Claim Inventory (Every Claim Requires Empirical Verdict)

Tag legend: Owner (`[UE5-RE]`, `[PARITY-AV]`, `[ALPHA]`, `[BETA]`, `[GAMMA]`), Sabotage required (`[S]`).

### Domain 1: UE 5.5 Reverse-Engineering Ground Truth
* **Claim 1.1 `[UE5-RE]`**: Extracted UE 5.5 gameplay constants (movement, crouch, sprint, stealth light/noise, zipwire, smoke bomb) match the live Steam build's CDOs/DataTables without undocumented manual overrides.
* **Claim 1.2 `[UE5-RE]`**: Guard AI StateTree states, perception cones/hearing thresholds, patrol/investigate/chase timings, and takedown/pickpocket windows match UE 5.5 assets.
* **Claim 1.3 `[UE5-RE]`**: Lockpicking difficulty/pin/timing CDOs, locked doors, attach-parent interactables (bookcases, switches, breakables), and security beam/arcane barrier triggers match UE 5.5 level/blueprint data.
* **Claim 1.4 `[UE5-RE]`**: Level actor counts, transforms, collision bounds, and landscape weightmaps in the Godot port reconcile cleanly against UE 5.5 cooked level exports.
* **Claim 1.5 `[UE5-RE]`**: Wwise SoundBank event mappings and MaterialInstance parameters match the UE 5.5 source build without silent missing-event or default-material fallbacks.

### Domain 2: Visual, UI/HUD & Audio Reference Parity
* **Claim 2.1 `[PARITY-AV]`**: Den hub scenes (KF01-KF10: Start Screen, Den entry, Wardrobe/Vistara Diamond, Telescope/Moon, Wanted window, Ledger/Journal/Black Market, Gramophone, Map Table) match `/home/john/Videos/tat2_ref_20261127/` and `docs/reference/clip_1795033698901/clean/` in layout, lighting, and UI state.
* **Claim 2.2 `[PARITY-AV]`**: Mission transition and infiltration beats (KF11-KF20: Prep countdown, Loading, Briefing letter, Saferoom portal HUD, Barrons alley, Zipwire gate/roof, Guildhall overlook, Smoke bomb equip/plume) match video and keyframe references.
* **Claim 2.3 `[PARITY-AV]`**: Stealth, combat, and security beats (KF21-KF30: Vistara Diamond red/green guard states, MacLeod sign, Locked blue double doors, Parlor pickpocket/takedown, Foyer security beam & arcane barriers, Stairs crimson alarm, Pause menu) match video and keyframe references.
* **Claim 2.4 `[PARITY-AV]`**: UI/HUD prompts, keybind badges, colors, typography, and screen transitions adhere to `_build/hud-semantics.md` and `ui_pixel_stats.py` without clipping, overlaps, or placeholder strings.
* **Claim 2.5 `[PARITY-AV]`**: Runtime audio mix, ambient loops, interaction SFX, and alarm cues match reference video audio tracks without silent channels, clipping, or broken Wwise/stream bindings.

### Domain 3: Runtime Stability, Gameplay & Performance
* **Claim 3.1 `[ALPHA]`**: Core end-to-end playthrough (Den -> Prep -> Briefing -> Saferoom -> Alley/Zipwire -> Guildhall -> Foyer -> Pause/Exit) completes in the live Godot runtime with zero crashes, softlocks, or uncaught script errors.
* **Claim 3.2 `[ALPHA]`**: Exported build parity holds: exported Linux binary/PCK passes smoke and route checks with zero missing resources or export-only regressions (`check_export_presets.gd`).
* **Claim 3.3 `[ALPHA]`**: Guard navigation, line-of-sight, hearing, alert propagation, and takedown/pickpocket interactions work reliably at runtime without stuck agents, wall-vision, or state deadlocks.
* **Claim 3.4 `[ALPHA]`**: Movement, collision, zipwire traversal/hang, doors, smoke occlusion, and scene teardown/reload handle adversarial inputs (spamming keys, interrupting animations, OOB corners, rapid pause/reload) cleanly.
* **Claim 3.5 `[ALPHA]`**: Frame pacing meets the 60 FPS target budget in `docs/PERFORMANCE.md` across Den, exterior Guildhall, and Foyer views without severe frame-time spikes.

### Domain 4: Pipeline, Architecture & Gate Honesty
* **Claim 4.1 `[BETA][S]`**: `build/qa/e2e_errscan.sh` and `e2e_errscan_allowlist.txt` fail closed on real runtime script errors and do not whitelist genuine bugs.
* **Claim 4.2 `[BETA][S]`**: `build/qa/run_final_gates.sh`, `gate_manifest.py`, and `poststamp_gate_ratchet.sh` detect regressed metrics, missing proofs, or broken scenes instead of silently passing.
* **Claim 4.3 `[BETA][S]`**: `build/qa/check_export_presets.gd`, `check_nav_census.py`, and `check_landscape.py` fail when export config, navmesh, or landscape invariants are deliberately broken.
* **Claim 4.4 `[BETA]`**: Every entry in `build/qa/retired_tests.txt` has a valid replacement check and does not mask an unfixed defect.
* **Claim 4.5 `[BETA]`**: Extraction/conversion scripts (`Makefile`, `audit/delta-fidelity/analyze_counts.py`, `glb_slots.py`) are deterministic, fail-closed, and free of stale paths or silent fallbacks.
* **Claim 4.6 `[BETA]`**: Repo architecture has no broken cross-file contracts, dead/orphaned runtime scenes, or docs (`AGENTS.md`, `FIDELITY_GAPS.md`, `REFERENCE_BASELINE.md`) that materially contradict HEAD.

### Domain 5: Security, Hygiene, CI & Supply Chain
* **Claim 5.1 `[GAMMA][S]`**: `.github/workflows/{hygiene,ocr,sonar}.yml` pass `actionlint`, pin third-party actions safely, use minimal `permissions`, and fail closed on real violations.
* **Claim 5.2 `[GAMMA]`**: `.coderabbit.yaml` and `.sonar-project.properties` do not exclude active source paths in a way that hides real defects or security issues.
* **Claim 5.3 `[GAMMA]`**: Python/shell/GDScript tooling and runtime parsers are free of command injection, path traversal during archive/asset extraction, and unsafe deserialization.
* **Claim 5.4 `[GAMMA]`**: No hardcoded machine-specific user paths (`/home/john/...`), credentials, API keys, or unauthorized retail UE 5.5 assets are committed into tracked repository code/assets.
* **Claim 5.5 `[GAMMA]`**: Dependencies, CI actions, and pinned tool versions are current, valid, and free of known high/critical CVEs.

---

## 4. Reality-Check Recipes (Run from Repo Root; Scratch in `$AUDIT_TMP`)

```bash
set -euo pipefail
REPO_ROOT="$(git rev-parse --show-toplevel)"
UE5_DIR="/home/john/.steam/steam/steamapps/common/Thick As Thieves"
VID_DIR="/home/john/Videos/tat2_ref_20261127"
REF_DIR="$REPO_ROOT/docs/reference/clip_1795033698901"

# 1. Verify ground-truth mounts and enumerate UE 5.5 packages + video clips
find "$UE5_DIR" -maxdepth 4 \( -name '*.pak' -o -name '*.utoc' -o -name '*.ucas' -o -name '*.exe' -o -name '*.bnk' \) | tee "$AUDIT_TMP/logs/ue5_inventory.txt"
find "$VID_DIR" -maxdepth 2 -type f | tee "$AUDIT_TMP/logs/video_inventory.txt"
for f in "$VID_DIR"/*.{mp4,mkv,webm,mov}; do [ -e "$f" ] && ffprobe -v error -show_format -show_streams "$f"; done > "$AUDIT_TMP/logs/video_ffprobe.txt" 2>&1 || true

# 2. Verify keyframe reference baseline integrity
python3 "$REF_DIR/tools/verify_baseline.py" > "$AUDIT_TMP/logs/verify_baseline.log" 2>&1 || true

# 3. Inspect allowlists, retired tests, and fail-open shell patterns
cat "$REPO_ROOT/build/qa/e2e_errscan_allowlist.txt" > "$AUDIT_TMP/logs/allowlist.txt"
cat "$REPO_ROOT/build/qa/retired_tests.txt" > "$AUDIT_TMP/logs/retired_tests.txt"
rg -n '\|\|\s*true|set \+e|exit 0' "$REPO_ROOT/build/qa/" "$REPO_ROOT/.github/workflows/" > "$AUDIT_TMP/logs/failopen_scan.txt" || true

# 4. Scan for hardcoded local paths, secrets, and unpinned GitHub Actions
rg -n '/home/john|/Users/|C:\\\\Users' --glob '!.omo/**' --glob '!docs/reports/**' "$REPO_ROOT" > "$AUDIT_TMP/logs/hardcoded_paths.txt" || true
rg -n 'uses:\s+[^@]+@(main|master|v[0-9]+(\.[0-9]+)*)\s*$' "$REPO_ROOT/.github/workflows/" > "$AUDIT_TMP/logs/unpinned_actions.txt" || true
command -v actionlint >/dev/null && actionlint -config-file "$REPO_ROOT/.github/actionlint.yaml" > "$AUDIT_TMP/logs/actionlint.log" 2>&1 || true

# 5. Control check (proves error scanner / grep / baseline tools actually fail on known-bad input)
printf "SCRIPT ERROR: Intentional canary error in audit control check\n" > "$AUDIT_TMP/logs/canary_err.log"
# Run e2e_errscan.sh or equivalent check against canary_err.log and confirm non-zero exit

# 6. Live QA & Parity probes (run against repo or $AUDIT_TMP/wt as appropriate)
# Discover exact Makefile targets first:
rg -n '^[a-zA-Z0-9_.-]+:' "$REPO_ROOT/Makefile" > "$AUDIT_TMP/logs/make_targets.txt"
```

**Sabotage Targets (`[S]` — execute ONLY inside `$AUDIT_TMP/wt`, restore immediately after each run):**
- `Claim 4.1 [S]`: Inject a deterministic `push_error("AUDIT_SABOTAGE_4_1")` in a boot/route script in `$AUDIT_TMP/wt`, run `runtime_smoke.sh` / `e2e_errscan.sh`, verify failure.
- `Claim 4.2 [S]`: Corrupt a metric or remove a required proof artifact checked by `gate_manifest.py` / `poststamp_gate_ratchet.sh` in `$AUDIT_TMP/wt`, verify non-zero exit.
- `Claim 4.3 [S]`: Break an export preset entry (`check_export_presets.gd`), a nav census expectation (`check_nav_census.py`), or a landscape count (`check_landscape.py`) in `$AUDIT_TMP/wt`, verify failure.
- `Claim 5.1 [S]`: Introduce an invalid syntax/hygiene violation in `$AUDIT_TMP/wt`, run the workflow's underlying check locally (`actionlint` / hygiene script), verify failure.

---

## 5. Execution, Cross-Examination & GitHub Issue Creation Protocol

1. **Phase 1 — Parallel Discovery (All 5 Lanes Concurrent).**
   - Spawn `UE5-RE`, `PARITY-AV`, `ALPHA`, `BETA`, and `GAMMA` simultaneously.
   - Prefer execution and binary/frame extraction over static reading. Save every raw command output under `$AUDIT_TMP/logs/`.
   - Every finding MUST include:
     - Stable Finding ID: `TAT2-<DOMAIN>-<SHORT-SLUG>` (e.g., `TAT2-RE-LOCK-CDO-DRIFT`, `TAT2-AV-KF27-BEAM-COLOR`, `TAT2-RT-ZIPWIRE-SOFTLOCK`)
     - Priority: `P0` | `P1` | `P2` | `P3`
     - Claim ID (`Claim D.N`)
     - Subsystem label (one of: `area:ue5-re-data`, `area:gameplay-ai`, `area:rendering-lighting`, `area:ui-hud`, `area:audio-wwise`, `area:level-nav-collision`, `area:pipeline-export`, `area:qa-gates`, `area:ci-security-hygiene`)
     - Exact file path and line number (`path/to/file:line`) + predicted **Touch Surface** (list of files/dirs a fix will modify, for downstream parallel PR batching)
     - Ground-truth reference (UE 5.5 asset path/property, video file + timestamp `MM:SS`, or `KF##` ID)
     - Exact runnable reproduction command + trimmed verbatim raw output
     - Fail-closed root cause, remediation direction, and exact verification command that transitions from FAIL -> PASS
2. **Phase 2 — Parallel Ring Cross-Examination.**
   - Rotate every raw finding to a different subagent concurrently:
     `UE5-RE -> ALPHA -> PARITY-AV -> BETA -> GAMMA -> UE5-RE`
   - The challenger's job is to **refute** each finding: re-run the command, check if it was an environment artifact, misread UE 5.5 property, already fixed on HEAD, or misclassified priority.
   - Drop refuted findings; downgrade or sharpen partially refuted ones; record the challenger's verdict on every surviving finding.
3. **Phase 3 — Coverage Gate.**
   - Controller verifies every Claim `1.1` through `5.5` has an explicit status and every `[S]` claim has a recorded sabotage test result. Bounce any missing claim back to its owner before proceeding.
4. **Phase 4 — Synthesis (`AUDIT_REPORT_FINDINGS.md`).**
   - Write `AUDIT_REPORT_FINDINGS.md` at `$REPO_ROOT` using the structure in Section 6.
5. **Phase 5 — Deduplicated GitHub Issue Creation (Controller Only).**
   - Ensure required labels exist (create idempotently via `gh label create ... --force`):
     - Priorities: `priority:p0`, `priority:p1`, `priority:p2`, `priority:p3`
     - Areas: `area:ue5-re-data`, `area:gameplay-ai`, `area:rendering-lighting`, `area:ui-hud`, `area:audio-wwise`, `area:level-nav-collision`, `area:pipeline-export`, `area:qa-gates`, `area:ci-security-hygiene`
     - Workflow: `source:adversarial-audit`, `needs-remediation`
   - For each surviving finding (can issue `gh` calls in controlled parallel batches of 4-5 to respect API rate limits):
     - Search `$AUDIT_TMP/existing_issues.json` by Finding ID (`TAT2-...`) and by file/symptom similarity.
     - **If an open duplicate exists**: Do NOT open a second issue. Post an updated comment (`gh issue comment`) with the current `HEAD` SHA, fresh proof output, and any priority/touch-surface updates; ensure `needs-remediation` label is present.
     - **If a closed issue regressed**: Re-open it (`gh issue reopen`) with `needs-remediation` and a comment citing the regression proof on current `HEAD`.
     - **If new**: Create a full GitHub issue via `gh issue create` using the exact issue template in Section 7 so the Remediation Orchestrator can auto-cluster and batch-fix it without ambiguity.
   - Record every created/updated GitHub Issue `#number` and URL in `AUDIT_REPORT_FINDINGS.md`.
6. **Phase 6 — Cleanup.**
   - `git worktree remove --force "$AUDIT_TMP/wt"`
   - Stop any stray Godot/Xvfb/helper processes started during the audit.
   - Confirm `git status --porcelain` in `$REPO_ROOT` shows ONLY `AUDIT_REPORT_FINDINGS.md` (and this prompt file if untracked).

---

## 6. Report Structure (`AUDIT_REPORT_FINDINGS.md`)

```markdown
# AUDIT_REPORT_FINDINGS: heretek-ai/tat-2

## Baseline
Commit SHA, commit date, audit UTC timestamp, tool versions, ground-truth source inventory counts (UE 5.5 packages, video clips, KF01-KF30), and any checks that could not run and why.

## Executive Verdict
3-6 direct sentences stating current fidelity/stability/hygiene readiness against the UE 5.5 build and reference captures, naming the top P0/P1 blockers.

## Prioritized Defect Matrix & Issue Index
| Finding ID | Priority | Claim | Area | Touch Surface | GitHub Issue | Summary |
|---|---|---|---|---|---|---|

## Findings
(Full evidence blocks per surviving finding, matching the GitHub issue content + cross-examination outcome)

## Claim Ledger
| Claim | Owner | Status | Evidence (Command / Finding ID) |

## Sabotage Results
| Claim | Sabotage (`file:line`, before -> after) | Gate Run | Result | Caught? |

## Regression Ledger
| Previous Finding ID | Previous Priority | Status Now (`FIXED` / `STILL OPEN` / `REGRESSED` / `N/A`) | Issue # | Evidence |

## Not Audited / Unverifiable
Exact gaps, missing tools/inputs, and what is needed to verify them.
```

**Priority Definitions**:
- **P0 / Critical**: Game crash, softlock, broken export/boot, major UE 5.5 mechanic/level parity failure breaking core gameplay, bypassed security boundary, leaked secret/retail asset, or broken fail-closed gate masking P0 bugs.
- **P1 / High**: Clear visual/audio/AI/gameplay divergence from UE 5.5 or reference video, untested critical invariant (sabotage survived), fail-open error handling, broken CI workflow, or significant 60 FPS regression.
- **P2 / Medium**: Non-fatal fidelity/UI polish mismatch, minor perf/resource issue, stale docs contradicting HEAD, missing regression test for an edge case.
- **P3 / Low**: Dead code, minor cleanup, non-functional hygiene nits.

---

## 7. Mandatory GitHub Issue Body Template

Every created issue MUST start with this exact structured metadata block so `PROMPT_PARALLEL_PR_REMEDIATION.md` can parse and group issues automatically:

```markdown
<!-- AUDIT-META
finding_id: TAT2-<DOMAIN>-<SLUG>
priority: P0|P1|P2|P3
claim: Claim D.N
area: area:<subsystem>
touch_surface: path/one, path/two
depends_on: none | #123
conflicts_with: none | path/shared
head_sha: <40-char-sha>
-->

## Summary
Concise statement of the bug, parity gap, or audit defect.

## Ground-Truth Reference
- **UE 5.5 Build**: `<exact package/asset/CDO/property or N/A>`
- **Video Reference**: `<filename + MM:SS timestamp or N/A>`
- **Keyframe Baseline**: `<KF## / BREAKDOWN section or N/A>`

## Affected Code & Touch Surface
- Primary location: `<path/to/file:line>`
- Expected files modified by fix: `<comma-separated paths>`

## Empirical Proof (Repro on `<short-sha>`)
**Command:**
```bash
<exact command runnable from repo root>
```

**Verbatim Output:**
```text
<trimmed raw output / error / extracted UE 5.5 value vs Godot value>
```

## Root Cause & Cross-Examination
- **Root cause:** `<specific technical explanation>`
- **Cross-examination:** `<challenger lane> attempted refutation -> <confirmed/adjusted details>`

## Fail-Closed Acceptance Criteria & Verification
- [ ] Root cause fixed without adding broad allowlist suppressions or retiring tests
- [ ] Regression test / gate assertion added or strengthened
- [ ] Verification command transitions from FAIL -> PASS:
```bash
<exact verification command>
```
```