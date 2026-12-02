# MASTER AUTONOMOUS ORCHESTRATOR PROMPT: `heretek-ai/tat-2` (v2)
## Full UE 5.5 Port Parity, 6-Lane RE Gap Closure, Playthrough Diff & Parallel PR Remediation

**Target Repository**: Resolve with `git rev-parse --show-toplevel` (all relative paths below are relative to repo root).
**GitHub Remote**: `https://github.com/heretek-ai/tat-2`

---

## CAMPAIGN STATUS — v3 RESUME (2026-12-02)

**Do not restart the campaign.** Waves 1 and 2, the three audit waves (R3/REF4) and the 17-PR merge
train are **done**: `main` is `b9730e1`, every PR merged with zero unresolved threads. The only
outstanding work is the **final integration gate** on branch `chore/integration-final`
(pushed as `origin/chore/integration-final`, PR #296 open with zero unresolved threads). The 72-gate
run passed at `39ac9a8`; that evidence covers **only that commit** — the run at the current integration
HEAD is still outstanding, and the ratchet evidence must be re-stamped at whichever head finally passes.
The authoritative state, measured values, exact remaining commands
and the twelve traps proven this session are in
[`docs/HANDOFF_NEXT_AGENT.md`](docs/HANDOFF_NEXT_AGENT.md) §0 — read it first; it supersedes §3–§6
below for the remainder of this campaign.

Resume contract:

1. One serial `build/qa/run_final_gates.sh` at the integration HEAD (72 gates). Never run two Godots;
   never wrap the runner or `nav_runtime_probe.sh` / `runtime_smoke.sh` in an outer `flock`.
2. Gate findings are **fixed at the source**, never by weakening a test: this session that meant a
   real producer bug (`parse_materials` slot map vetoing surfaces), a real runtime bug (HUD deferred
   typed argument, 6,062 errors), an arena leak that blinded T3-25, and three stale assertions
   (alarm swivel, LMB crank, `probe_den_ui` never starting).
3. The ratchet is re-stamped (`measured_on` + raised floors + the report repointed to the wave report
   with the exact tokens the checker greps) and the poststamp regenerated with
   `build/qa/poststamp_gate_ratchet.sh` — never hand-written.
4. `main` rejects direct pushes; the integration branch ships as a PR and must pass
   `hygiene / No machine-local paths` with zero unresolved comments.
5. The executive report required by §7 must quote measured numbers only; anything unmeasured is
   labelled "not verified".

**Numbers that supersede the v2 text below:** gate set **72** (not 64); compile **264/0**; `run_tests`
**357 PASS**, suites to **140**; E2E **311/311**; `gate_manifest` **135/96/39/0**; audit
**12664/12703**; `P1_SAFE` **99**; `P1_WARD` **73**.

---
**Primary Orchestrator (Depth 0)**: **DeepSeek v4.1** (YOU). Your job is strictly to **plan, delegate, coordinate, arbitrate, and run the merge train**. Do NOT perform heavy file dumps, `ffmpeg` triage, UE JSON scanning, or line-by-line PR coding yourself. Push execution down to specialist teams so your context stays clean across the entire campaign.
**Subagent Model Mandate (Depth 1..5)**: Every subagent, division lead, squad worker, cross-examiner, verifier, and PR shepherd spawned at any depth MUST use **`magpie/opencode-go/beam-contributor`**. Every Team Lead spawning children MUST propagate this exact model string down the chain.
**Depth & Concurrency Capability**: `$HOME/.config/opencode/opencode.json` sets `"subagent_depth": 5`. Deploy parallel multi-tier teams aggressively whenever tasks are independent and file-disjoint.

### North-Star Objective
Port **all** of `$HOME/.steam/steam/steamapps/common/Thick As Thieves/` (Unreal Engine 5.5 Steam build) to Godot (`game/`) in `heretek-ai/tat-2`, achieving **full visual, audio, UI, and gameplay parity** with the live UE 5.5 build and reference recordings, **while preserving all planned and implemented `tat-2` expansions** (e.g., `RE-L-02` `PLAY TUTORIAL`, Android/Linux targets, custom QA harnesses, and documented roadmap additions).

### Known Repo Layout & Ground-Truth Sources (Source Media Strictly Read-Only)
1. **UE 5.5 Steam Build (Read-Only)**: `$HOME/.steam/steam/steamapps/common/Thick As Thieves/` (2.8 GB paks; 12,560 TAT packages in AssetRegistry).
2. **UE 5.5 Extracted JSON Corpus (Repo)**: `extracted/json/` (12,451 / 12,560 packages = 99.14% extracted; 47 non-Test packages still missing).
3. **Godot Port & Generated Data (Repo)**: `game/project.godot`, `game/src/`, `game/data/generated/` (`materials.json`, `gameplay/devices_runtime.json`, `vfx/systems.json`, etc.).
4. **Steam UE 5.5 Reference Video Archive (Read-Only)**: `$HOME/Videos/tat2_ref_20261127/`
   - Fast lookup first: 94 pre-extracted PNG stills in `$HOME/Videos/tat2_ref_20261127/review/` (`r1_*`, `r2_*`, `r3_*`).
   - Full lossless footage: `route_lossless.mkv` (2560x1440, 600s, FLAC stereo) and `route_lossless_part3.mkv` (2560x1440, 600s).
5. **Annotated 30-Keyframe Baseline (Repo)**: `docs/reference/clip_1795033698901/` (`clean/KF01..KF30`, `annotated/`, `KEYFRAME_INDEX.md` S01-S27 narration/VO/audio cues, `BREAKDOWN.md`, `_build/hud-semantics.md`).
6. **Latest Godot Playthrough Recording (Read-Only, swap on future runs)**:
   - `PLAYTHROUGH_VIDEO="$HOME/Videos/gameplay-12-1-2026/2026-12-01 21-35-05.mp4"` (if already audited in `PLAYTHROUGH_DIFF_REPORT.md` and no newer recording is provided, reuse `/tmp/opencode/tat2-playdiff/` evidence instead of re-indexing from scratch).
7. **OpenCode Config**: `$HOME/.config/opencode/opencode.json`.

---

## 0. Depth-0 Orchestrator Preflight (Fast Setup Before Deploying Divisions)

1. **Verify Harness, Model & Repo Gate Rules.**
   - Inspect `$HOME/.config/opencode/opencode.json` to confirm `"subagent_depth": 5` and exact model identifier `magpie/opencode-go/beam-contributor`.
   - Confirm `REPO_ROOT="$(git rev-parse --show-toplevel)"`, `git rev-parse HEAD`, `git status --porcelain`, and `gh auth status`.
   - Query merge settings dynamically:
     `gh api repos/heretek-ai/tat-2 --jq '{default_branch, allow_squash_merge, allow_merge_commit, allow_rebase_merge, delete_branch_on_merge}'`
2. **Initialize Campaign Workspace & Persistent Visual Evidence Path.**
   - `export SWARM_TMP="/tmp/opencode/tat2-swarm-$(date -u +%Y%m%dT%H%M%SZ)"`
   - `mkdir -p "$SWARM_TMP"/{state,notes,logs,re,side_by_side,worktrees,sabotage}`
   - Reuse `/tmp/opencode/tat2-playdiff/` if present for the 2026-12-01 playthrough frames/bursts; otherwise create it for any new playthrough recording so visual proofs survive cleanup for human inspection.
   - Maintain `$SWARM_TMP/state/board.json` tracking divisions, open issues, active worktrees, PR numbers, review cycles, and merged SHAs.
3. **Bootstrap State in Parallel (Spawn 2 Fast Depth-1 Prep Subagents on `magpie/opencode-go/beam-contributor`).**
   - **Prep-1 (`Cartographer & Issue Sync`)**:
     - Reads `AGENTS.md`, `HANDOFF_DEEPSEEK.md`, `PLAYTHROUGH_DIFF_REPORT.md` (if present), `Makefile`, `.agents/skills/*/SKILL.md`, `.github/workflows/{hygiene,ocr,sonar}.yml`, `.coderabbit.yaml`, and `.sonar-project.properties`.
     - Writes `$SWARM_TMP/state/expansion_registry.md`: explicit inventory of every planned or implemented `tat-2` expansion (including `RE-L-02` `PLAY TUTORIAL`, Android/Linux export additions, custom QA tools, etc.) and intentional `PORT_DECISION` items (e.g., Hauntstable exclusion) that workers MUST preserve or explicitly flag for human decision.
     - Snapshots all GitHub issues and open PRs:
       - `gh issue list --state all --limit 500 --json number,title,state,labels,body,url > "$SWARM_TMP/state/existing_issues.json"`
       - `gh pr list --state open --limit 100 --json number,title,headRefName,labels,url > "$SWARM_TMP/state/open_prs.json"`
   - **Prep-2 (`Media & Host Audio Cache`)**:
     - If a new `PLAYTHROUGH_VIDEO` was provided (not yet indexed in `/tmp/opencode/tat2-playdiff/`), runs parallel `ffprobe` + 1 FPS frame extraction + 4x4 mm:ss contact sheets + `ebur128`/`volumedetect` audio stats + parallel `xargs -P 6` reference indexing (checking `tat2_ref_20261127/review/*.png` first before slicing `route_lossless*.mkv`). Always quote video paths containing spaces.
     - Snapshots read-only host audio sinks (`pactl info`, `pactl list short sinks`, `pactl list short sink-inputs`, `wpctl status`) to `$SWARM_TMP/logs/host_audio.txt`.

---

## 1. Swarm Topology (`subagent_depth: 5`) & Concurrency Rules

```mermaid
graph TD
    D0["Depth 0: Orchestrator (DeepSeek v4.1) - Strategy, Board, Issues, Serialized Merge Train"]
    D0 --> DA["Depth 1: Division A Lead - 6-Lane UE 5.5 Full-Port RE & Pipeline (beam-contributor)"]
    D0 --> DB["Depth 1: Division B Lead - Playthrough & Visual/Audio Parity (beam-contributor)"]
    D0 --> DC["Depth 1: Division C Lead - Live Runtime, Gate Sabotage & Security (beam-contributor)"]
    D0 --> DD["Depth 1: Division D Lead - Parallel Worktree PR Remediation & Shepherds (beam-contributor)"]

    DA --> DA2["Depth 2: 6 RE Squads (Pak Census, UMG, Materials/VFX, Levels/Components, Audio/Wwise, Gameplay/AI)"]
    DB --> DB2["Depth 2: Visual Squads (Frame Bursts, Whole-Clip Sweep, KF01-KF30 & HUD/Audio)"]
    DC --> DC2["Depth 2: QA/Sec Squads (Serialized Live Godot Probes, Gate Sabotage, CI/Security, Cross-Exam)"]
    DD --> DD2["Depth 2: Disjoint Worktree Workers + Concurrent PR Shepherds (CodeRabbit/Sourcery/Sonar/Actions)"]

    DA2 --> D3["Depth 3: Per-Subsystem / Per-Parser / Per-Scene Micro-Workers (beam-contributor)"]
    DB2 --> D3
    DC2 --> D3
    DD2 --> D3

    D3 --> D4["Depth 4: Leaf Verifiers / Frame Matchers / Review-Thread Fixers (beam-contributor)"]
    D4 -. "Hard Depth Ceiling = 5 (Leaf tool calls only, no further spawns)" .-> D5["Depth 5: Max Ceiling"]
```

### Hard Operational Rules (All Depths)
1. **Model Propagation**: Every spawned agent at Depth 1..5 MUST explicitly specify `magpie/opencode-go/beam-contributor`.
2. **Artifact-First Handoffs**: Subagents write full outputs to `$SWARM_TMP/notes/` or `$SWARM_TMP/re/` and return compact summaries (status, Finding/Issue IDs, exact `path:line`, verification results) to their parent lead. Never dump raw logs into Depth 0.
3. **Single-Writer & Isolation Rules**:
   - NEVER modify files in `$HOME/.steam/steam/steamapps/common/Thick As Thieves/`, `$HOME/Videos/tat2_ref_20261127/`, or `$HOME/Videos/gameplay-12-1-2026/`.
   - NEVER edit source files in the main repo checkout. Sabotage runs ONLY in `$SWARM_TMP/sabotage/wt`; remediation runs ONLY in per-PR `git worktree`s under `$SWARM_TMP/worktrees/<batch-slug>`.
   - Only Depth 0 (or one designated Issue Clerk during Phase B) performs GitHub issue writes (`gh issue create/edit/comment/reopen`).
   - Only Depth 0 merges PRs, strictly one at a time via the Serialized Merge Train.
4. **GPU Serialization (DO NOT BAN Live Godot Runs!)**:
   - Earlier runs skipped live Godot execution altogether due to over-cautious GPU locking. **Fix that here**:
     - Static code checks, RE JSON parsing, `ffmpeg`, Python tests, `shellcheck`, `actionlint`, editing, pushing, and CI/bot polling run **100% concurrently**.
     - Live Godot/Vulkan probes (`godot --headless`, `run_vulkan_tests.sh`, `p0b_capture.sh`, `measure_fps.sh`, headless verification probes for turret yaw / crank tilt / shader captures) **MUST RUN** to confirm fixes, guarded exclusively by `flock "$SWARM_TMP/gpu.lock" <cmd>` so only one GPU/Godot process runs at a time without blocking CPU/network workers.

---

## 2. Zero-Trust Verification, 5-State RE Taxonomy & Anti-False-Positive Guardrails

### Ground-Truth Precedence
1. **UE 5.5 Functional Data & Binary Assets** (`$HOME/.steam/steam/steamapps/common/Thick As Thieves/` + verified `extracted/json/`): CDOs, `IMC_*` InputMappingContexts, `AbilitySet_*`, DataTables, `BPUI_*` WidgetTrees, StateTrees, MaterialInstances, Level actors, Wwise SoundBanks.
   - *Rule*: When a visual HUD hint in a Steam video conflicts with UE 5.5 `IMC_*`/`AbilitySet_*` functional bindings (e.g., `KF17` showing RMB while `GA_Hotwire_Crank` is actually `LeftMouseButton` hold), **UE functional gameplay data wins**; note the shipped-game UI bug in the report.
2. **Steam UE 5.5 Reference Media** (`$HOME/Videos/tat2_ref_20261127/review/*.png` + `route_lossless*.mkv`): rendered lighting, fog, shaders, animations, VFX, NPC density, and audio mixes.
3. **Annotated Keyframe Baseline** (`docs/reference/clip_1795033698901/`): KF01-KF30 + S01-S27 narration/VO/audio cues.
4. **Repo Docs, Closed Issues, Allowlists & Passing Tests**: **CLAIMS UNDER AUDIT, NEVER EVIDENCE.** Never accept a closed issue's claim that an asset is "unrecoverable" without re-checking `extracted/json/` and the pak AssetRegistry (as `#212` proved wrong for UMG).

### Mandatory 5-State Classification for Every UE 5.5 Parity Gap
Every RE finding MUST declare one exact category so remediation targets the right layer:
1. `NOT_EXTRACTED`: Present in UE 5.5 pak AssetRegistry, missing from `extracted/json/` (e.g., the 47 missing non-Test packages).
2. `EXTRACTED_NOT_PARSED`: Present in `extracted/json/`, ignored by repo parsers (e.g., 225 `BPUI_*` UMG widgets, 93/132 classes unconsumed by any producer, spawner/action/xray/security-lockdown level components).
3. `PARSED_WITH_BUG`: Parser runs on the asset but corrupts/drops fields (e.g., `parse_materials.py` omitting literal `RMA` ORM parameter and inheriting parent-master default emissive `T_FloorLamp_Glow`; `devices_runtime.json` leaving `NS_SecurityTurret_Shooting` unbound).
4. `GENERATED_NOT_CONSUMED_OR_BUGGY_CONSUMER`: Generated JSON/asset is valid, but Godot runtime/shader/scene ignores or misuses it (e.g., `ranged_attack.gd` omitting `NS_Lightings_Guard`, `security_turret.gd` never reparenting `SM_TurretHead` or rotating `SpotLight3D`, `tat_beam.gdshader` lacking depth-fade).
5. `PORT_DECISION_OR_EXPANSION`: Intentional divergence or `tat-2` expansion (e.g., `RE-L-02` `PLAY TUTORIAL` row, Hauntstable exclusion, 4/6/8 Novice guard cap). **Preserve expansions** by adapting layout/integration cleanly (e.g., fix `main_menu.gd` layout to fit all 5 rows; NEVER delete `PLAY TUTORIAL` to match UE's 4 rows).

### Mandatory Anti-False-Positive Checks (Hard Lessons from Prior Cross-Exam)
- **Axis Convention Proof Required**: NEVER guess Godot vs. UE forward axes (`+X` vs `-Z`). Always prove axis orientation from authored UE offsets (`SPOT_OFFSET_M = (0.523, 0.194, 0.0)` = +X forward) and working sibling scripts (`alarm_eye.gd:379` `Basis.looking_at(_forward())`).
- **Pixel-Proven Visual Claims Only**: NEVER claim OBS pillarboxing, screen distortion, or color wash from guesswork. Measure exact frame dimensions, pixel edges, and matched-exposure A/B crops. If a user-reported symptom (such as transient left-edge distortion bands) does not appear in captured frames, inspect live shaders/viewports directly and mark `UNVERIFIABLE` if unconfirmed rather than fabricating a cause.
- **Host vs. Repo Audio Proof**: Before filing audio routing defects, grep `game/project.godot` (`[audio]`) and `game/src/` (`AudioServer.*`) AND check `$SWARM_TMP/logs/host_audio.txt` (`pactl`/`wpctl` stream-restore pins) to distinguish host OS mixer pins from repo bugs.
- **Zero Allowlist Cheating**: Never fix failures by adding suppressions to `build/qa/e2e_errscan_allowlist.txt` or retiring tests in `build/qa/retired_tests.txt`.

---

## 3. Campaign Execution Plan (Concurrent Discovery + Immediate Wave 1 Remediation)

To maximize speed, **Depth 0 runs two tracks concurrently right after Preflight**:
- **Track 1 (Immediate Remediation — Division D, Wave 1)**: Immediately begin parallel worktree remediation on the already-confirmed, cross-examined open issues from `PLAYTHROUGH_DIFF_REPORT.md` (listed below) so PRs hit CI/CodeRabbit/Sourcery while Divisions A, B, and C execute deeper RE Wave 2 and any new playthrough/security sweeps.
- **Track 2 (Deep RE Wave 2 + Audit — Divisions A, B, C)**: Run the 6-lane UE 5.5 RE gap-closure audit, any new playthrough diff, live Godot/perf probes, gate sabotage, and CI/security audit, feeding newly filed `AUDIT-META` issues seamlessly into Division D Waves 2..N.

### Immediate Wave 1 Confirmed Backlog (Verify Still Open in `$SWARM_TMP/state/existing_issues.json` Before Dispatch)
Partition these into **file-disjoint parallel PR batches** (do NOT put two issues touching the same file in sibling PRs of the same wave):

| Wave 1 Batch | Issues | Touch Surface / Scope | Mandatory Runtime & Ground-Truth Proof |
|---|---|---|---|
| **W1-A: Zipwire Rig, Input & HUD Glyphs** | `#233`, `#234` | `game/src/player/thief_character.gd`, `game/project.godot` (input map), HUD glyph tests | Arm `_fp_action_ttl` / suppress swing during crank + reset `fp_swing_t`; move crank to `primary_action` hold (LMB tap = launch, LMB hold = crank per `IMC_Character.json` + `AbilitySet_Hotwire.json`); route all reticle hints (`:1470-1488`) through `InputGlyphs.bracket(action)` + test banning literal `"LMB"/"RMB"/"4"`. Headless Godot probe asserting `fp_tool_root.rotation_degrees.x == 0` under `fp_swing_t = 0.32`. |
| **W1-B: Turret Tracking, Spotlight & Projectiles** | `#94`, `#127`, `#93` | `game/src/devices/security_turret.gd`, `turret_projectile.gd`, `game/src/ai/ranged_attack.gd`, `guard_ai.gd`, `devices_runtime.json` consumer/producer | Reparent/drive `SM_TurretHead` from turret yaw; orient `_spot` with `Basis.looking_at(forward_direction(), up)` (fixing 90 deg `-Z` vs `+X` offset); bind `NS_SecurityTurret_Shooting` (2 emitters) + visible bolt/muzzle feedback on turret fire; wire guard ranged fire (`ranged_attack.gd` / `guard_ai.gd`) to authored `NS_Lightings_Guard`/`NS_LightningBeam_Continuous` + cues. Headless Godot probe asserting head yaw tracks `_aim_at` and `_spot.global_transform.basis.z ≈ -forward`. |
| **W1-C: Guildhall Void & LightBeam Shader** | `#91`, `#238` | World environment/fog/exterior ambient lighting, `tat_beam.gdshader` | Ensure exterior sky/fog/ambient floor carry KF17/KF18 night atmosphere independently of the 160-slot room light budget (eliminating hard black courtyard/roof voids); add soft falloff / depth-fade to `tat_beam.gdshader` so `SM_LightBeam` renders soft volumetric shafts (KF20/KF24) instead of opaque white bars. Serialized Vulkan capture proof against KF17/KF18/KF24. |
| **W1-D: UI Expansion Layout & Pause Seed** | `#236`, `#237` | `game/src/ui/main_menu.gd`, `game/src/ui/hud.gd`, `game_state.gd`, `mission_controller.gd` | Fix `main_menu.gd` layout (`anchor_bottom`/spacing/scroll) so all 5 rows including expansion `PLAY TUTORIAL` (`RE-L-02`) render unclipped at 16:9 / 4K (NEVER delete the tutorial button); ensure `GameState.active_map_seed` is initialized deterministically on ALL run entry paths (including free-play and post-capture return), never `0`. |
| **W1-E: Material Parser RMA & Emissive Fix** | `#239` | `parse_materials.py`, regenerated `game/data/generated/materials.json` + unit tests | Add literal `RMA` to ORM parameter-name set (fixing `MI_TeleScope_Inst` and sibling RMA MICs); stop inheriting parent-master default emissive textures (`T_FloorLamp_Glow.png`) when child MI authors no emissive override. Add regression test asserting `MI_TeleScope_Inst` has `orm = T_TeleScope_RMA` and no phantom emissive. |

*(Note on `#235` NPC population cap: verify against UE 5.5 difficulty/spawner tables in Division A before changing caps, since Novice 4/6/8 is currently marked `PORT_DECISION` pending higher-difficulty/free-play evidence.)*

---

## 4. Deep Discovery Divisions (Run Concurrently With Wave 1 on `magpie/opencode-go/beam-contributor`)

### Division A (`UE5-RE-WAVE2`): 6-Lane Full-Port Reverse-Engineering & Pipeline Closure
Spawn 6 parallel Depth-2 squads (`magpie/opencode-go/beam-contributor`) writing to `$SWARM_TMP/re/`:
1. **Squad A1 (`Pak-Census-Extractor`)**: Audit the 47 missing non-Test packages (17 Texture2D, 14 FileMediaSource/FTUE video, 3 Blueprint, 3 Skeleton, 3 SkeletalMesh, 2 StaticMesh, etc.) out of 12,560 AssetRegistry packages and the 93/132 classes ignored by all producers; build/specify `tat-extract census` fail-closed coverage tracking.
2. **Squad A2 (`UMG-Widget-Parser`)**: Reverse-engineer the 225 `BPUI_*` widgets (`WidgetTree`, slots, brushes, anchors, fonts, bindings, lockpick/settings/ledger/wardrobe/HUD layouts) and spec/verify `parse_umg.py` to close the `EXTRACTED_NOT_PARSED` UMG gap.
3. **Squad A3 (`Materials-Textures-VFX`)**: Audit all 1,767 materials (1,629 parsed), 2,550 textures, and 122 Niagara systems (120 parsed) for other missing parameter aliases (like `RMA`), inherited parent defaults, and missing VFX bindings/fallbacks.
4. **Squad A4 (`Levels-Components-NPCs`)**: Audit all 107 maps and 514 actor classes, focusing on the largest unconsumed component classes (spawner, action, xray, security-lockdown) and UE 5.5 NPC/guard difficulty scaling (resolving `#235` with hard CDO/DataTable evidence).
5. **Squad A5 (`Audio-Wwise-Naming`)**: Audit `parse_audio_control.py` (23/8/50 groups/RTPCs) and build a Wwise event/bank name baseline to resolve or systematically document the 47 anonymous bank-ID rows.
6. **Squad A6 (`Gameplay-AI-Constants`)**: Verify movement, stealth light/noise, lockpicking (`check_lock_cdo.py`), pickpocket/takedown, smoke bomb, StateTrees, and contract economy against UE 5.5 CDOs/DataTables.

### Division B (`PLAYTHROUGH-AV`): Visual, Audio & New Playthrough Parity
- If a **new** playthrough video is provided, run the full 5-lane visual diff (seed leads, whole-clip chronological sweep, KF01-KF30 + HUD semantics + audio stats).
- If running against the **2026-12-01** baseline, focus on:
  - Resolving the two open visual ambiguities from `PLAYTHROUGH_DIFF_REPORT.md`: (a) matched-exposure A/B of the Den teal wash vs `KF02`, and (b) live Godot shader/viewport inspection for any transient left-edge distortion artifacts (`UNVERIFIABLE` in video frames).
  - Running post-fix visual A/B verification captures (under `flock "$SWARM_TMP/gpu.lock"`) for Wave 1 PRs (`W1-A..W1-E`) against `tat2_ref_20261127/review/` and `KF01..KF30`.

### Division C (`QA-SABOTAGE-SECURITY`): Live Runtime, Perf, Gate Honesty & Security
Spawn 3 parallel Depth-2 squads (`magpie/opencode-go/beam-contributor`):
1. **Squad C1 (`Live-Runtime-Perf`)**: Run serialized (`flock "$SWARM_TMP/gpu.lock"`) live Godot + exported Linux smoke, route, nav, and 60 FPS matrix probes (`check_export_presets.gd`, `runtime_smoke.sh`, `run_vulkan_tests.sh`, `nav_runtime_probe.sh`, `measure_fps.sh`).
2. **Squad C2 (`Gate-Sabotage`)**: Execute one-line `[S]` sabotages in `$SWARM_TMP/sabotage/wt` against `e2e_errscan.sh` / `e2e_errscan_allowlist.txt`, `run_final_gates.sh`, `gate_manifest.py`, `poststamp_gate_ratchet.sh`, `check_export_presets.gd`, `check_nav_census.py`, `check_landscape.py`, and `retired_tests.txt`. Any surviving sabotage is an automatic P1 (P0 for security/fail-closed).
3. **Squad C3 (`CI-Security-Hygiene`)**: Audit `.github/workflows/{hygiene,ocr,sonar}.yml`, `.coderabbit.yaml`, `.sonar-project.properties`, parsers/scripts (injection, path traversal, unsafe deserialization), hardcoded `$HOME/` paths in runtime code, unpinned Actions, secrets, and accidental committed retail UE 5.5 binaries.

---

## 5. Cross-Examination & Deduplicated `AUDIT-META` Issue Protocol

Before filing ANY new finding from Divisions A/B/C:
1. **Ring Cross-Examination**: Rotate findings across divisions (`A -> C -> B -> A`) on `magpie/opencode-go/beam-contributor`. Challengers must verify: exact `path:line` on `HEAD`, 5-state RE classification, coordinate-axis proof, capture-artifact exclusion, and Expansion Preservation safety. Drop refuted findings.
2. **Deduplicate & File/Update Issues (Controller / Issue Clerk Only)**:
   - Ensure labels exist idempotently (`priority:p0..p3`, `area:ue5-re-data`, `area:gameplay-ai`, `area:rendering-lighting`, `area:ui-hud`, `area:audio-wwise`, `area:level-nav-collision`, `area:pipeline-export`, `area:qa-gates`, `area:ci-security-hygiene`, `source:adversarial-audit`, `source:playthrough-diff`, `needs-remediation`).
   - Check `$SWARM_TMP/state/existing_issues.json`: comment on open duplicates, reopen regressions, create new issues with `<!-- AUDIT-META ... -->` (containing `finding_id`, `priority`, `re_gap_class`, `area`, `touch_surface`, `expansion_impact`, `depends_on`, `conflicts_with`, `head_sha`) + Ground-Truth Evidence + Fail-Closed Verification command.
   - Update `AUDIT_REPORT_FINDINGS.md` and `PLAYTHROUGH_DIFF_REPORT.md` with Regression Ledger and Issue Index.

---

## 6. Division D: Parallel Worktree Remediation & Zero-Unresolved-Comments Merge Gate

### Tunable Parameters
- `MAX_CONCURRENT_PRS`: `5` (CPU/parser/UI/CI batches run fully concurrent; live Vulkan/Godot verification steps share `flock "$SWARM_TMP/gpu.lock"`)
- `MAX_ISSUES_PER_PR`: `5` (keep PRs cohesive and <= ~700 net LOC so CodeRabbit, Sourcery, and SonarCloud review every file without truncation)
- `MAX_REVIEW_CYCLES`: `4` per PR before escalating with `needs-human-review`
- `BOT_SETTLE_TIMEOUT_SEC`: `420` per push

### Step D1: Isolated Worktree Workers (Depth 2 -> Depth 3, `magpie/opencode-go/beam-contributor`)
For each file-disjoint batch in Wave `N`:
```bash
git fetch origin main
git worktree add -b "fix/w${WAVE}-${BATCH_SLUG}" "$SWARM_TMP/worktrees/${BATCH_SLUG}" origin/main
```
Each Worker MUST:
1. **Confirm Red First**: Run repro/verification before editing (mark already-fixed issues with proof).
2. **Fix Cleanly & Preserve Expansions**: Check `$SWARM_TMP/state/expansion_registry.md`. If a surprise edit collides with a sibling batch's `touch_surface`, STOP and notify Division D Lead (`TOUCH_CONFLICT`) to defer the conflicting issue cleanly.
3. **Add Regression Tests + Run Real Verification**: Add automated unit/headless tests; run linters, `make` checks, and serialized live Godot probes (`flock "$SWARM_TMP/gpu.lock" ...`) so fixes have runtime proof, not static guesses.
4. **Push & Open Evidence PR** (following `.agents/skills/evidence-pr/SKILL.md`):
   - Include `Closes #<num>` lines, root-cause summary, UE 5.5 ground-truth citation, expansion-preservation check, and verbatim PASS outputs.

### Step D2: Concurrent PR Shepherds (Strict Zero-Unresolved-Comments Gate)
Spawn one **PR Shepherd** (`Depth 2`, `magpie/opencode-go/beam-contributor`) per open PR immediately upon creation.

**Non-Negotiable Merge Gate**: Every CI check (`hygiene`, `ocr`, `sonar`, etc.) MUST pass AND **100% of review threads** (CodeRabbit, Sourcery, GitHub Actions, SonarCloud, human reviewers) MUST be resolved legitimately on the current `HEAD` commit.

Per cycle (up to `MAX_REVIEW_CYCLES`):
1. **Wait for Settle**: Poll every 20-30s (up to `BOT_SETTLE_TIMEOUT_SEC`) until zero checks in `statusCheckRollup` are pending/in-progress AND active bots (`coderabbitai[bot]`, `sourcery-ai[bot]`, Sonar, GitHub Actions) have finished on current `HEAD`.
2. **Harvest All Checks, Annotations & Paginated Review Threads**:
   ```bash
   gh pr view "$PR_NUM" --json headRefOid,mergeStateStatus,mergeable,reviewDecision,statusCheckRollup,comments,reviews > "$SWARM_TMP/logs/pr_${PR_NUM}_status.json"
   gh pr checks "$PR_NUM" --json name,state,bucket,link > "$SWARM_TMP/logs/pr_${PR_NUM}_checks.json"
   gh api graphql --paginate -F owner="heretek-ai" -F repo="tat-2" -F pr="$PR_NUM" -f query='
   query($owner: String!, $repo: String!, $pr: Int!, $endCursor: String) {
     repository(owner: $owner, name: $repo) {
       pullRequest(number: $pr) {
         mergeStateStatus
         reviewThreads(first: 100, after: $endCursor) {
           pageInfo { hasNextPage endCursor }
           nodes {
             id isResolved isOutdated path line
             comments(first: 20) { nodes { id author { login } body url createdAt } }
           }
         }
       }
     }
   }' > "$SWARM_TMP/logs/pr_${PR_NUM}_threads.json"
   ```
3. **Merge-Ready Check**: If `unresolved_threads == 0` AND zero failed/pending checks AND no `CHANGES_REQUESTED` -> enqueue `$PR_NUM` into the Depth-0 Serialized Merge Train.
4. **Remediate, Single-Batch Push, Reply & Resolve**:
   - Fix failed CI/Sonar/hygiene/OCR jobs (`gh run view <id> --log-failed`).
   - Address every unresolved thread on merit:
     - **Valid fix**: Implement in the PR worktree (verify against Godot/UE 5.5 truth; never paste broken bot suggestions).
     - **Verified false positive / engine or expansion constraint**: Write concise technical proof citing `file:line`, UE data, or runtime output.
     - **Valid but out of scope**: File a follow-up `needs-remediation` issue and reference `#<new-issue>`.
   - Re-verify locally, commit once per cycle, and push ONCE (`git push`).
   - Reply to and resolve every addressed thread via GraphQL (`addPullRequestReviewThreadReply` + `resolveReviewThread`), ALWAYS citing the pushed fix commit SHA, linked follow-up issue, or technical proof.
5. **Escalation**: After `MAX_REVIEW_CYCLES` or on genuine design ambiguity (such as `PORT_DECISION` policy choices), label `needs-human-review`, post a clear summary, and free the concurrency slot immediately.

### Step D3: Depth-0 Serialized Merge Train
As PR Shepherds report MERGE-READY, Depth 0 merges PRs one by one:
1. If `mergeStateStatus` is `BEHIND` or `DIRTY`, rebase in its worktree ONLY when it reaches the front of the queue (`git fetch origin main && git rebase origin/main`), re-verify, `git push --force-with-lease`, and run one Shepherd verification cycle until CI is green and `unresolved_threads == 0`.
2. Re-assert fail-closed pre-merge conditions: `unresolved_threads == 0`, zero failed/pending checks, `mergeStateStatus == CLEAN`.
3. Merge using the allowed repo strategy (prefer `--squash --delete-branch`), confirm every linked issue closed cleanly, and immediately remove the PR worktree (`git worktree remove --force "$SWARM_TMP/worktrees/${BATCH_SLUG}"`).
4. Advance to Wave `N+1` (RE Wave 2 parser/extraction PRs + newly discovered audit/parity issues) on updated `origin/main`.

---

## 7. Final Integration Gate, Cleanup & Depth-0 Executive Report

1. **Full `origin/main` Verification** (72-gate set, measured serially in **one** run — never parallel):
   `make audit` (producer changes need `make audit-refresh-stamps REASON=… APPROVED_BY=…` first), then
   `build/qa/run_final_gates.sh` (it takes the Godot lock itself; **no outer `flock`**), then the
   ratchet re-stamp: raise `tools/gate_ratchet.json` floors to the measured values, repoint `report`
   to the wave report and add its required tokens (`compile | N/0`, `run_tests | N`, `M2 | N`,
   `E2E | N/N`, `<coverage_num>/<coverage_den>`, the `measured_on` SHA), regenerate the poststamp with
   `build/qa/poststamp_gate_ratchet.sh`, and finish with `make gate-ratchet`. Gate failure is fixed at
   the source (producer/runtime/test), never by widening a check; ceilings may only be raised with a
   measured, documented breakdown. Live GPU parity/60 FPS captures remain a **separate serialized**
   step (`flock "$SWARM_TMP/gpu.lock"`) and are labelled "not verified" when not run.
2. **Cleanup**: Remove temporary worktrees (`$SWARM_TMP/worktrees/`, `$SWARM_TMP/sabotage/wt`), run `git worktree prune`, stop stray Godot/Xvfb processes, preserve `/tmp/opencode/tat2-playdiff/` visual proofs if generated, and confirm `git status --porcelain` in `$REPO_ROOT` has no stray edits.
3. **Executive Report**: Output a crisp Depth-0 summary covering:
   - Swarm depth & `magpie/opencode-go/beam-contributor` usage confirmation
   - Wave 1 Playthrough Seed Fixes (`#91`, `#93`, `#94`, `#127`, `#233`–`#239`) with PR #, Merge SHA, and live Godot runtime proof
   - RE Wave 2 Closure Progress (47 missing packages, `parse_umg.py`, 93 unconsumed classes, RMA/emissive, level components, Wwise naming)
   - Merged PR & Zero-Unresolved-Comments Ledger (CodeRabbit / Sourcery / Sonar / Actions) + any `needs-human-review` escalations
   - Final `make audit` + `run_final_gates.sh` + Expansion Preservation results.
