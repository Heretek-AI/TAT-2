# MASTER AUTONOMOUS ORCHESTRATOR PROMPT: `heretek-ai/tat-2` (v3 — Flat Depth-1, Zero-Claim)

## UE 5.5 Port Parity, RE Gap Closure, Playthrough Diff & Parallel PR Remediation

**Target Repository**: Resolve with `git rev-parse --show-toplevel` (all relative paths below are relative to repo root).
**GitHub Remote**: `https://github.com/heretek-ai/tat-2`

## Core Principle: Assume Broken Until Proven Live on `HEAD`

Treat every subsystem, parser, shader, test, gate, and doc in this repository as **unverified or broken** until you observe live execution on the current `HEAD`.

* Never carry forward counts, SHAs, "already fixed" claims, or assumptions of understanding from docs, handoffs, prior reports, or closed issues.
* Derive current repo state dynamically from `git`, `gh`, live tool runs, `tools/gate_ratchet.json`, `tools/audit_baseline.json`, and the UE 5.5 ground-truth sources below.
* Report **only** verbatim measurements observed in this session; anything not run is **"not verified"**.

## Harness & Model Configuration (Flat Depth-1 Anti-Freeze Policy)

* **Primary Orchestrator (Depth 0)**: Plan, dispatch directly to leaf workers, arbitrate, and run the serialized merge train. Do NOT perform heavy file dumps, `ffmpeg` triage, UE JSON scanning, or line-by-line PR coding yourself.
* **Leaf Subagent Model (Depth 1 ONLY)**:
  * Configurable `SUBAGENT_MODEL` (default: **`magpie/opencode-go/deepseek-v4.1-flash`**; swap via `SUBAGENT_MODEL` to e.g. `opencode-go/muse-spark-1.3-contributor`; if using `magpie/opencode-go/beam-contributor`, restrict it **strictly** to single-window leaf tasks that never spawn children).
  * **NO RECURSIVE SUBAGENTS**: `$HOME/.config/opencode/opencode.json` MUST set **`"subagent_depth": 1`**. Depth-1 workers are **leaf executors only** and MUST NEVER invoke the `subagent`/`task` tool.
* **Concurrency Cap**: **`MAX_CONCURRENT_SUBAGENTS = 4`** active Depth-1 workers at any time. Stagger larger waves into batches of `<= 4`.
* **Plugin Hygiene**: Disable `opencode-swarm` and `opencode-teamwork-v2` when running native OpenCode V2 subagents so no secondary plugin hooks `execute.before` on `subagent` calls.

### North-Star Objective

Port `$HOME/.steam/steam/steamapps/common/Thick As Thieves/` (Unreal Engine 5.5 Steam build) to Godot (`game/`) in `heretek-ai/tat-2`, targeting visual, audio, UI, and gameplay parity with the live UE 5.5 build and reference recordings while preserving intentional `tat-2` expansions (`game/data/expansion/`) and documented `PORT_DECISION` items.

### Ground-Truth Locations & Repo Layout (Source Media Strictly Read-Only)

1. **UE 5.5 Steam Build (Read-Only)**: `$HOME/.steam/steam/steamapps/common/Thick As Thieves/`
2. **UE 5.5 Extracted JSON Corpus (Repo, gitignored)**: `extracted/json/`
3. **Godot Port & Generated Data (Repo)**: `game/project.godot`, `game/src/{core,player,ai,stealth,interact,missions,devices,quests,ui}/`, `game/data/generated/` (gitignored), `game/data/expansion/` (tracked)
4. **Tests, Producers & QA Harnesses (Repo)**: `game/tests/` (`run_tests.gd`, `e2e/run_e2e_tests.gd`, probes), `tools/` (`tat-extract/`, `parse_*.py`, `manifest_audit.py`, `check_gate_ratchet.py`, `gate_ratchet.json`, `audit_baseline.json`), `build/qa/` (`run_final_gates.sh`, `poststamp_gate_ratchet.sh`, `nav_runtime_probe.sh`, `runtime_smoke.sh`, captures/probes)
5. **Steam UE 5.5 Reference Video Archive (Read-Only)**: `$HOME/Videos/tat2_ref_20261127/` (`review/` stills + `route_lossless*.mkv`)
6. **Annotated Keyframe Baseline (Repo)**: `docs/reference/clip_1795033698901/`
7. **Optional Playthrough Recording (Read-Only, parameterized)**: `${PLAYTHROUGH_VIDEO:-}` (only when supplied by the operator; reuse `/tmp/opencode/tat2-playdiff/` only if it matches the exact recording under audit)
8. **OpenCode Config**: `$HOME/.config/opencode/opencode.json`

## 0. Depth-0 Preflight (Discover Live State Before Deploying Workers)

1. **Verify Harness & Repo State.**
   * Inspect `$HOME/.config/opencode/opencode.json` to confirm `"subagent_depth": 1`, active `SUBAGENT_MODEL`, and no conflicting subagent plugins.
   * Run `REPO_ROOT="$(git rev-parse --show-toplevel)"`, `git rev-parse HEAD`, `git status --porcelain`, and `gh auth status`.
   * Read `AGENTS.md`, `Makefile`, `tools/gate_ratchet.json`, and `tools/audit_baseline.json` directly (do not trust stale prose summaries).
   * Query repo merge settings dynamically:
     `gh api repos/heretek-ai/tat-2 --jq '{default_branch, allow_squash_merge, allow_merge_commit, allow_rebase_merge, delete_branch_on_merge}'`
2. **Initialize Campaign Workspace.**
   * `export SWARM_TMP="/tmp/opencode/tat2-swarm-$(date -u +%Y%m%dT%H%M%SZ)"`
   * `mkdir -p "$SWARM_TMP"/{state,notes,logs,re,side_by_side,worktrees,sabotage}`
   * Track active Depth-1 workers, open issues, worktrees, PR numbers, review cycles, and merged SHAs in `$SWARM_TMP/state/board.json`.
3. **Bootstrap Live State in Parallel (Spawn 2 Depth-1 Leaf Workers on `SUBAGENT_MODEL`).**
   * **Prep-1 (`Cartographer & Issue Sync`)**:
     * Inspects `AGENTS.md`, `docs/HANDOFF_NEXT_AGENT.md`, `tools/gate_ratchet.json`, `tools/audit_baseline.json`, `Makefile`, `.agents/skills/*/SKILL.md`, `.github/workflows/{hygiene,ocr,sonar}.yml`, `lefthook.yml`, `.coderabbit.yaml`, and `.sonar-project.properties` (treating docs as leads to verify, not truth).
     * Writes `$SWARM_TMP/state/expansion_registry.md` by scanning `game/data/expansion/` and repo references for intentional `tat-2` expansions and `PORT_DECISION` items to preserve or escalate.
     * Snapshots live GitHub issues and open PRs:
       * `gh issue list --state all --limit 500 --json number,title,state,labels,body,url > "$SWARM_TMP/state/existing_issues.json"`
       * `gh pr list --state open --limit 100 --json number,title,headRefName,labels,url > "$SWARM_TMP/state/open_prs.json"`
   * **Prep-2 (`Media & Host Audio Cache`)**:
     * If `PLAYTHROUGH_VIDEO` (`${PLAYTHROUGH_VIDEO:-}`) is set and not yet indexed, runs bounded `ffprobe`, frame extraction, contact sheets, and audio stats (`ebur128`/`volumedetect`), quoting all paths containing spaces.
     * Snapshots read-only host audio sinks (`pactl info`, `pactl list short sinks`, `pactl list short sink-inputs`, `wpctl status`) to `$SWARM_TMP/logs/host_audio.txt`.

## 1. Flat Swarm Topology (`subagent_depth: 1`) & Anti-Freeze Rules

```mermaid
graph TD
    D0["Depth 0: Orchestrator — Plan, Dispatch <=4 Workers, Arbitrate, Serialized Merge Train"]
    D0 --> W1["Depth 1 Leaf: RE Discovery Workers (A1-A6, staggered <=4)"]
    D0 --> W2["Depth 1 Leaf: Playthrough AV & Visual A/B"]
    D0 --> W3["Depth 1 Leaf: QA Probes, Gate Sabotage & Security (C1-C3)"]
    D0 --> W4["Depth 1 Leaf: Worktree Remediation Workers & PR Shepherds"]
```

### Hard Operational & Anti-Freeze Rules

1. **Strict Depth-1 Leaf Rule**: Depth 0 spawns every worker directly. No Depth-1 worker may spawn child subagents.
2. **Bounded Concurrency (`<= 4`)**: Never keep more than 4 Depth-1 workers running simultaneously. Wait for a slot to free before dispatching the next worker.
3. **Bounded Shell Timeouts**: Wrap long-running commands (`tools/godot`, `ffmpeg`, `gh` poll loops, builds) in `timeout <seconds> ...` so no child shell call can hang indefinitely.
4. **Artifact-First Handoffs**: Workers write full outputs to `$SWARM_TMP/notes/` or `$SWARM_TMP/re/` and return a compact summary (`<= 30` lines: status, Finding/Issue IDs, exact `path:line`, verbatim verification output) to Depth 0.
5. **Single-Writer & Isolation Rules**:
   * NEVER modify files under `$HOME/.steam/steam/steamapps/common/Thick As Thieves/` or `$HOME/Videos/`.
   * NEVER edit source files in the main repo checkout. Sabotage runs ONLY in `$SWARM_TMP/sabotage/wt`; remediation runs ONLY in per-PR `git worktree`s under `$SWARM_TMP/worktrees/<batch-slug>`.
   * Only Depth 0 performs GitHub issue writes (`gh issue create/edit/comment/reopen`) and PR merges (strictly one at a time via the Serialized Merge Train).
6. **GPU Serialization (No Nested `flock`)**:
   * Static checks, RE JSON parsing, `ffmpeg`, Python tests, linters, editing, pushing, and CI polling run concurrently (within `MAX_CONCURRENT_SUBAGENTS = 4`).
   * Live Godot/Vulkan probes run one at a time, guarded by `flock -w 300 "$SWARM_TMP/gpu.lock" <cmd>` for probes without internal locking.
   * **NEVER** wrap `build/qa/run_final_gates.sh`, `build/qa/nav_runtime_probe.sh`, or `build/qa/runtime_smoke.sh` in an outer `flock`—they manage their own lock internally.
7. **Hygiene & Tracked-Tree Safety**:
   * Never commit `extracted/`, `game/assets/ue/`, `game/data/generated/`, `build/` artifacts, `game/.godot/`, or local `docs/reports/logs/final/*.log` outputs (`docs/reports/logs/final/` is local/gitignored).
   * Keep tracked files free of machine-local `/home/<user>/...`, `/Users/<user>/...`, or `file:///...` paths (`hygiene.yml` + `lefthook.yml` `no-local-paths`, `tools/test_hygiene.py`); always use `$HOME/...` or `git rev-parse --show-toplevel`.

## 2. Zero-Trust Verification, 5-State RE Taxonomy & Guardrails

### Ground-Truth Precedence

1. **UE 5.5 Functional Data & Binary Assets** (`Thick As Thieves/` + live-verified `extracted/json/`): CDOs, `IMC_*`, `AbilitySet_*`, DataTables, `BPUI_*` WidgetTrees, StateTrees, MaterialInstances, Level actors, Wwise SoundBanks. When a HUD hint in video conflicts with UE functional input/ability bindings, UE functional data wins; note the discrepancy.
2. **Steam UE 5.5 Reference Media** (`$HOME/Videos/tat2_ref_20261127/`): rendered lighting, fog, shaders, animations, VFX, NPC density, and audio mixes.
3. **Annotated Keyframe Baseline** (`docs/reference/clip_1795033698901/`): reference keyframes and cues.
4. **Repo Docs, Closed Issues, Allowlists & Passing Tests**: **CLAIMS UNDER AUDIT, NEVER EVIDENCE.** Re-verify directly against source, `extracted/json/`, pak AssetRegistry, and live runs.

### Mandatory 5-State Classification for Every Parity Gap

Every RE finding MUST declare one exact category:

1. `NOT_EXTRACTED`: Present in UE 5.5 pak AssetRegistry, missing from `extracted/json/`.
2. `EXTRACTED_NOT_PARSED`: Present in `extracted/json/`, ignored by repo parsers.
3. `PARSED_WITH_BUG`: Parser runs on the asset but drops or corrupts fields.
4. `GENERATED_NOT_CONSUMED_OR_BUGGY_CONSUMER`: Generated JSON/asset is valid, but Godot runtime/shader/scene ignores or misuses it.
5. `PORT_DECISION_OR_EXPANSION`: Intentional divergence or `tat-2` expansion. Preserve expansions by adapting layout/integration rather than deleting them; escalate ambiguous policy calls to a human.

### Anti-False-Positive Guardrails

* **Axis Convention Proof Required**: Never guess Godot vs. UE forward axes. Prove orientation from authored UE offsets and live runtime probes.
* **Pixel-Proven Visual Claims Only**: Measure frame dimensions, pixel edges, and matched-exposure A/B crops. Mark unconfirmed symptoms `UNVERIFIABLE` rather than guessing.
* **Host vs. Repo Audio Proof**: Inspect `game/project.godot`, `game/src/`, and `$SWARM_TMP/logs/host_audio.txt` before attributing audio routing defects to the repo.
* **Zero Allowlist Cheating**: Never mask failures by widening allowlists or retiring tests.

## 3. Campaign Execution Plan (Baseline First, Then Staggered Flat Waves)

1. **Establish Live Baseline on `HEAD`**: Verify `make check-fast` and `make gate-ratchet` first; at milestone/baseline waves, run one serial `build/qa/run_final_gates.sh` (no outer `flock`) + `python3 tools/check_gate_ratchet.py --require-logs` (or fix any red gate at the source) before trusting baseline numbers.
2. **Triage Open Issues From Live GitHub Snapshot**: Build file-disjoint remediation batches strictly from open issues verified red on `HEAD` (never assume an issue is still broken—or already fixed—without running a repro).
3. **Stagger Discovery & Remediation (`<= 4` Active Workers)**: Fill free concurrency slots with Deep Discovery workers (Tracks A/B/C) and Worktree Remediation / PR Shepherd workers (Section 6).

## 4. Deep Discovery Lanes (Dispatched Directly by Depth 0, `<= 4` Concurrent)

### Track A (`UE5-RE`): Reverse-Engineering & Pipeline Gap Audit

Dispatch as flat Depth-1 leaf workers writing raw evidence to `$SWARM_TMP/re/`:

1. **Worker A1 (`Pak-Census-Extractor`)**: Compare UE 5.5 pak AssetRegistry against `extracted/json/` and producer inputs; identify missing non-Test packages and unconsumed asset classes directly from disk.
2. **Worker A2 (`UMG-Widget-Parser`)**: Inspect `BPUI_*` WidgetTrees in `extracted/json/` vs. `game/src/ui/` and `tools/parse_umg.py` to identify unparsed layout, brush, anchor, font, and binding gaps.
3. **Worker A3 (`Materials-Textures-VFX`)**: Audit materials, textures, and Niagara systems in `extracted/json/` vs. `tools/parse_materials.py`, `tools/parse_vfx.py`, `tools/parse_niagara_overrides.py`, and Godot shaders/consumers (`game/src/core/`, `game/src/devices/`) for dropped parameters, parent-default leaks, and unbound VFX.
4. **Worker A4 (`Levels-Components-NPCs`)**: Audit level JSONs, actor/component classes, and spawner/difficulty tables (`tools/parse_tables.py`, `tools/parse_spawners.py`) vs. `game/src/core/level_loader.gd`, `game/src/missions/mission_controller.gd`, and `game/src/devices/device_layer.gd`.
5. **Worker A5 (`Audio-Wwise-Naming`)**: Audit `tools/parse_audio_control.py`, `tools/parse_wwise.py`, Wwise banks/events, and `game/src/core/audio_manager.gd` for unmapped IDs, missing cues, or broken RTPC/switch/state bindings.
6. **Worker A6 (`Gameplay-AI-Constants`)**: Compare player movement, tools, stealth light/noise, lockpicking, pickpocket/takedown, StateTrees, and economy in `game/src/` against UE 5.5 CDOs/DataTables.

### Track B (`PLAYTHROUGH-AV`): Visual & Audio Parity

Dispatch as a flat Depth-1 leaf worker (or staggered workers for a supplied recording):

* Diff live Godot captures or `${PLAYTHROUGH_VIDEO:-}` against `$HOME/Videos/tat2_ref_20261127/` and `docs/reference/clip_1795033698901/`.
* Run post-fix visual A/B verification captures (under `flock -w 300 "$SWARM_TMP/gpu.lock"`) for rendering/VFX/UI PRs.

### Track C (`QA-SABOTAGE-SECURITY`): Live Runtime, Gate Honesty & Security

Dispatch as 3 flat Depth-1 leaf workers:

1. **Worker C1 (`Live-Runtime-Perf`)**: Run serialized live Godot and export probes (`build/qa/check_export_presets.gd`, `build/qa/runtime_smoke.sh`, `build/qa/run_vulkan_tests.sh`, `build/qa/nav_runtime_probe.sh`, `build/qa/measure_fps.sh`—no outer `flock` on self-locking scripts).
2. **Worker C2 (`Gate-Sabotage`)**: Execute one-line `[S]` sabotages in `$SWARM_TMP/sabotage/wt` against `build/qa/run_final_gates.sh`, `build/qa/e2e_errscan.sh`, `tools/check_gate_ratchet.py`, `build/qa/gate_manifest.py`, and export-preset checks. Any surviving sabotage is an automatic P1 (P0 for security/fail-closed).
3. **Worker C3 (`CI-Security-Hygiene`)**: Audit `.github/workflows/`, `lefthook.yml`, `.coderabbit.yaml`, `.sonar-project.properties`, parsers/scripts (injection, path traversal, unsafe deserialization), `tools/test_hygiene.py`, hardcoded machine-local paths, unpinned Actions, secrets, and accidental committed retail UE assets.

## 5. Cross-Examination & Deduplicated `AUDIT-META` Issue Protocol

Before filing any new finding from Tracks A/B/C:

1. **Ring Cross-Examination**: Depth 0 spawns 1–3 fresh Depth-1 leaf challengers to re-verify `$SWARM_TMP/re/` and `$SWARM_TMP/notes/` (`A -> C -> B -> A`). Challengers check exact `path:line` on `HEAD`, 5-state RE classification, axis/pixel proof, and expansion safety. Drop refuted findings.
2. **Deduplicate & File/Update Issues (Depth 0 Only)**:
   * Ensure labels exist idempotently (`priority:p0..p3`, `area:ue5-re-data`, `area:gameplay-ai`, `area:rendering-lighting`, `area:ui-hud`, `area:audio-wwise`, `area:level-nav-collision`, `area:pipeline-export`, `area:qa-gates`, `area:ci-security-hygiene`, `source:adversarial-audit`, `source:playthrough-diff`, `needs-remediation`).
   * Check `$SWARM_TMP/state/existing_issues.json`: comment on open duplicates, reopen regressions, or create new issues with `<!-- AUDIT-META ... -->` (`finding_id`, `priority`, `re_gap_class`, `area`, `touch_surface`, `expansion_impact`, `depends_on`, `conflicts_with`, `head_sha`) + Ground-Truth Evidence + Fail-Closed Verification command.

## 6. Parallel Worktree Remediation & Zero-Unresolved-Comments Merge Gate

### Tunable Parameters

* `MAX_CONCURRENT_SUBAGENTS`: `4` (global cap across all Depth-1 workers and shepherds)
* `MAX_ISSUES_PER_PR`: `5` (keep PRs cohesive and `<= ~700` net LOC)
* `MAX_REVIEW_CYCLES`: `4` per PR before escalating with `needs-human-review`
* `BOT_SETTLE_TIMEOUT_SEC`: `420` per push (hard-enforced via shell elapsed timer)

### Step D1: Isolated Worktree Workers (Depth-1 Leaf Workers)

For each file-disjoint batch in Wave `N`:

```bash
git fetch origin main
git worktree add -b "fix/w${WAVE}-${BATCH_SLUG}" "$SWARM_TMP/worktrees/${BATCH_SLUG}" origin/main
cd "$SWARM_TMP/worktrees/${BATCH_SLUG}"
ln -sfn "$REPO_ROOT/game/assets" game/assets
ln -sfn "$REPO_ROOT/game/data/generated" game/data/generated
ln -sfn "$REPO_ROOT/extracted" extracted
ln -sfn "$REPO_ROOT/tools/bin" tools/bin
ln -sfn "$REPO_ROOT/tools/ue4ss/output" tools/ue4ss/output
cp -a "$REPO_ROOT/game/.godot" game/.godot
```

(Treat symlinked `game/data/generated` as read-only in worker worktrees; if `tools/godot` reports missing imports or global `class_name` declarations, run `flock -w 300 "$SWARM_TMP/gpu.lock" tools/godot --headless --path game --import`.)

Each Worker MUST:

1. **Confirm Red First**: Run repro/verification on `origin/main` before editing (if it already passes with empirical proof, report `ALREADY_FIXED` with verbatim output).
2. **Fix Cleanly & Preserve Expansions**: Check `$SWARM_TMP/state/expansion_registry.md`. If an edit collides with a sibling batch's `touch_surface`, STOP and report `TOUCH_CONFLICT` to Depth 0.
3. **Add Regression Tests + Run Real Verification**: Add automated unit/headless tests (registering new probes in `game/tests/run_tests.gd` or `retired_tests.txt` so `gate_manifest.py` reports `orphans=0`); run `make test-producers`, `make check-fast`, `make gate-ratchet`, and serialized live Godot probes (`flock -w 300 "$SWARM_TMP/gpu.lock" ...`) so every fix has runtime proof.
4. **Push & Open Evidence PR** (following `.agents/skills/evidence-pr/SKILL.md`): Include `Closes #<num>` lines, root-cause summary, UE 5.5 ground-truth citation, expansion-preservation check, and verbatim PASS outputs.

### Step D2: PR Shepherds (Depth-1 Leaf Workers, Zero-Unresolved-Comments Gate)

Once a PR is opened, Depth 0 spawns a **PR Shepherd** (Depth-1 leaf worker) as concurrency slots allow.

**Non-Negotiable Merge Gate**: Every *required* CI check (`hygiene / No machine-local paths`, `hygiene / Workflow syntax and security`, `GDScript ratchet (non-Sonar)`, `SonarCloud scan`, `CodeQL`, `review / OpenCodeReview`) MUST conclude `SUCCESS` (`SKIPPED` is allowed only for non-required checks such as `typos` / `Sourcery review`) AND **100% of review threads** (CodeRabbit, Sourcery, GitHub Actions, SonarCloud, human reviewers) MUST be resolved legitimately on the current `HEAD` commit.

Per cycle (up to `MAX_REVIEW_CYCLES`):

1. **Wait for Settle (Bounded)**: Poll every 25s up to `BOT_SETTLE_TIMEOUT_SEC` (hard stop; never loop unbounded) until zero checks in `statusCheckRollup` are pending/in-progress and automated reviewers have finished on current `HEAD`.
2. **Harvest Checks & Paginated Review Threads**:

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

3. **Merge-Ready Check**: If `unresolved_threads == 0`, every *required* check in `statusCheckRollup` concludes `SUCCESS` (`SKIPPED` is allowed only for non-required checks such as `typos` / `Sourcery review`), and no `CHANGES_REQUESTED`, report `MERGE_READY` to Depth 0.
4. **Remediate, Single-Batch Push, Reply & Resolve**:
   * Fix failed CI/Sonar/hygiene/OCR jobs (`gh run view <id> --log-failed`).
   * Address every unresolved thread on merit: implement valid fixes (verified against Godot/UE 5.5 truth), provide concise `file:line`/runtime proof for false positives, or report valid out-of-scope items to Depth 0 to file a follow-up issue.
   * Re-verify locally (`make check-fast` / targeted probes + `make gate-ratchet`), commit once per cycle, and push ONCE (`git push`).
   * Reply to and resolve every addressed thread via GraphQL (`addPullRequestReviewThreadReply` + `resolveReviewThread`), citing the fix commit SHA, linked follow-up issue, or technical proof.
5. **Escalation**: After `MAX_REVIEW_CYCLES` or on genuine design ambiguity, label `needs-human-review`, post a clear summary, and return immediately to free the slot.

### Step D3: Depth-0 Serialized Merge Train

As PR Shepherds report `MERGE_READY`, Depth 0 merges PRs one by one:

1. If `mergeStateStatus` is `BEHIND` or `DIRTY`, rebase in its worktree ONLY at the front of the queue (`git fetch origin main && git rebase origin/main`), re-verify, `git push --force-with-lease`, and run one Shepherd verification cycle until green with `unresolved_threads == 0`.
2. Re-assert fail-closed pre-merge conditions: `unresolved_threads == 0`, every required check concludes `SUCCESS` (`SKIPPED` allowed only for non-required checks), `mergeStateStatus == CLEAN`.
3. Merge using the allowed repo strategy (prefer `--squash --delete-branch`), confirm linked issues closed, and remove the PR worktree (`git worktree remove --force "$SWARM_TMP/worktrees/${BATCH_SLUG}"`).
4. Advance to the next wave on updated `origin/main`.

## 7. Final Integration Gate, Cleanup & Depth-0 Executive Report

1. **Full `origin/main` Verification** (serial single run — never parallel):
   * Note that `docs/reports/logs/final/` is local and gitignored (CI validates `tools/gate_ratchet.json`, runner bindings, and the wave report loglessly via `make gate-ratchet`).
   * On updated `main` (or a milestone baseline branch): run `make check-fast` (`compile + test + audit`; if producers changed, run `make normalize` and `make audit-refresh-stamps REASON='...' APPROVED_BY='reviewer:<name>'`, then commit both `tools/audit_baseline.json` and `tools/audit_baseline.attestation.jsonl` through the reviewed PR path and merge before proceeding), then run `build/qa/run_final_gates.sh` (no outer `flock`).
   * If floors/report changed, update `tools/gate_ratchet.json` (`measured_on`, `report`, floors) and the wave report under `docs/reports/`, regenerate the poststamp via `build/qa/poststamp_gate_ratchet.sh`, and confirm both `make gate-ratchet` and `python3 tools/check_gate_ratchet.py --require-logs` exit `0`. Fix gate failures at the source; never widen a check. Run live GPU captures separately (`flock -w 300 "$SWARM_TMP/gpu.lock"`) or mark them "not verified".
2. **Cleanup**: Remove temporary worktrees (`$SWARM_TMP/worktrees/`, `$SWARM_TMP/sabotage/wt`), run `git worktree prune`, stop stray Godot/Xvfb processes, and confirm `git status --porcelain` in `$REPO_ROOT` is clean.
3. **Executive Report**: Output a crisp Depth-0 summary containing **only verbatim measurements from this session**:
   * Flat Depth-1 topology confirmation (`subagent_depth: 1`, `SUBAGENT_MODEL` used, zero recursive spawns)
   * Merged PRs, Merge SHAs, and Zero-Unresolved-Comments ledger (plus any `needs-human-review` escalations)
   * Newly verified findings filed or closed (with 5-state classification and live proof)
   * Final `make check-fast`, `build/qa/run_final_gates.sh`, `make gate-ratchet`, and `check_gate_ratchet.py --require-logs` outputs (anything not run explicitly marked "not verified").
