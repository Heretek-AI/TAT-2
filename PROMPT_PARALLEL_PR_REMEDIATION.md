# PARALLEL BATCH REMEDIATION & STRICT PR REVIEW-GATE ORCHESTRATOR: `heretek-ai/tat-2`

**Target Codebase**: The Git repository containing this file (`git rev-parse --show-toplevel`).
**GitHub Remote**: `https://github.com/heretek-ai/tat-2`
**Mission**: Pull open GitHub issues, group them into cohesive, file-disjoint logical PR batches, execute fixes and verification in parallel isolated `git worktree`s, open PRs, shepherd every PR concurrently through CI (`hygiene.yml`, `ocr.yml`, `sonar.yml`, etc.) and automated reviewers (**CodeRabbit**, **Sourcery**, **GitHub Actions**, **SonarCloud**), resolve **100% of review threads** legitimately, and merge cleanly via a serialized merge train for maximum throughput.
**Execution Context**: OpenCode v2 autonomous orchestrator with parallel subagents, `git worktree`, and `gh` CLI (REST + GraphQL).

### Tunable Parameters (Override via User Prompt if Desired)
- `ISSUE_FILTER`: default `--label "needs-remediation"` (or explicit issue numbers/priorities provided by user; priority order `priority:p0` -> `priority:p1` -> `priority:p2` -> `priority:p3`)
- `MAX_CONCURRENT_PRS`: `4` (adjust down to `2-3` if GPU/Vulkan headless QA tests contend on the same host)
- `MAX_ISSUES_PER_PR`: `5` (soft cap of ~600-800 net LOC per PR so CodeRabbit/Sourcery do not time out or skip files)
- `MAX_REVIEW_CYCLES`: `4` (per PR before escalating with `needs-human-review`)
- `BOT_SETTLE_TIMEOUT_SEC`: `420` (max wait per push for CodeRabbit/Sourcery/Actions to finish posting)

---

## 0. Preflight (Controller executes BEFORE creating any worktree)

1. **Repo & Auth Verification.**
   - `REPO_ROOT="$(git rev-parse --show-toplevel)"`
   - Parse `OWNER_REPO` dynamically from `gh repo view --json nameWithOwner -q .nameWithOwner` (split into `OWNER` and `REPO`).
   - Verify `gh auth status` has repo + workflow + PR write permissions.
   - Discover allowed merge method and default branch protection from GitHub:
     `gh api "repos/$OWNER_REPO" --jq '{default_branch, allow_squash_merge, allow_merge_commit, allow_rebase_merge, delete_branch_on_merge}'`
   - Sync base branch: `git fetch origin --prune`. Ensure the main checkout stays clean (never implement fixes in the main working tree).
   - Read `AGENTS.md`, `.agents/skills/evidence-pr/SKILL.md`, `.coderabbit.yaml`, `.github/workflows/{hygiene,ocr,sonar}.yml`, and `Makefile` to know exact PR evidence rules and local pre-flight commands.
2. **Scratch Space.**
   - `export REMED_TMP="$(mktemp -d -t tat2-remed-XXXXXX)"`
   - `mkdir -p "$REMED_TMP"/{worktrees,logs,state}`
3. **GPU / Display Contention Plan.**
   - Check whether headless Vulkan/Godot GPU probes (`run_vulkan_tests.sh`, `p0b_capture.sh`, `measure_fps.sh`) can run concurrently on this host.
   - CPU-only builds, Python scripts, static analysis, `actionlint`, `shellcheck`, unit tests, and GitHub polling run fully in parallel.
   - If live Vulkan/GPU QA probes contend for display/VRAM, guard ONLY the GPU capture/test step with a lightweight file lock (`flock "$REMED_TMP/gpu.lock" <cmd>`) so all coding, unit tests, pushing, and CI/bot waiting remain 100% parallel.

---

## 1. Phase 1 — Issue Intake, Triage & Logical Batch Planning

1. **Fetch Open Target Issues.**
   ```bash
   gh issue list --state open --limit 200 --label "needs-remediation" \
     --json number,title,labels,body,url,assignees > "$REMED_TMP/state/issues.json"
   ```
   (If the user passed specific issue numbers or another label, fetch those instead. Skip any issue already linked to an open PR unless resuming a stalled PR.)
2. **Parse Metadata & Build Dependency Graph.**
   - Extract `AUDIT-META` blocks (`finding_id`, `priority`, `area`, `touch_surface`, `depends_on`, `conflicts_with`) from each issue body. If an issue lacks `AUDIT-META`, inspect the referenced files quickly to infer its `area` and `touch_surface`.
   - Sort issues by priority (`P0` -> `P1` -> `P2` -> `P3`).
3. **Form Logical PR Batches (Cohesion + Speed + Zero Cross-PR Conflicts).**
   Group issues into PR batches using these strict rules:
   - **Cohesive Grouping**: Batch issues that share the same `area:*` label, subsystem, or shared root cause (e.g., all Foyer lighting/material issues together; all Guard AI StateTree/perception fixes together; all CI/workflow/hygiene fixes together; all lock/door CDO fixes together).
   - **Size Cap for Fast Reviews**: Keep each batch to `1..MAX_ISSUES_PER_PR` issues and a clean, focused diff so CodeRabbit, Sourcery, and Sonar analyze every line without truncation. Split sprawling refactors into sequential batches.
   - **Strict File-Disjoint Parallel Waves**:
     - Two batches may execute in the **same parallel wave** ONLY IF their predicted `touch_surface` sets are disjoint AND neither batch depends on the other.
     - Shared "hot" files (`Makefile`, `project.godot`, global autoload singletons, shared schema files, `.github/workflows/*`) must belong to at most ONE batch per wave (or be resolved first in a foundational Wave 0 PR).
   - Write the complete wave plan to `$REMED_TMP/state/wave_plan.json` (listing `wave_id`, `batch_id`, `branch_name`, `issue_numbers`, `predicted_touch_surface`, `verification_commands`).

```mermaid
graph TD
    I["Phase 1: Issue Intake & File-Disjoint Wave Planner"] --> W1["Wave N: Up to MAX_CONCURRENT_PRS Disjoint Batches"]
    W1 --> B1["Worker 1 (Worktree A): Fix + Local Gates + Open PR"]
    W1 --> B2["Worker 2 (Worktree B): Fix + Local Gates + Open PR"]
    W1 --> B3["Worker 3 (Worktree C): Fix + Local Gates + Open PR"]
    W1 --> B4["Worker 4 (Worktree D): Fix + Local Gates + Open PR"]
    B1 --> S1["Shepherd 1: Poll CI/CodeRabbit/Sourcery -> Fix -> Reply -> Resolve Threads"]
    B2 --> S2["Shepherd 2: Poll CI/CodeRabbit/Sourcery -> Fix -> Reply -> Resolve Threads"]
    B3 --> S3["Shepherd 3: Poll CI/CodeRabbit/Sourcery -> Fix -> Reply -> Resolve Threads"]
    B4 --> S4["Shepherd 4: Poll CI/CodeRabbit/Sourcery -> Fix -> Reply -> Resolve Threads"]
    S1 --> MT["Serialized Merge Train: Rebase-if-behind -> Verify 0 Unresolved & Green CI -> Merge"]
    S2 --> MT
    S3 --> MT
    S4 --> MT
    MT --> NEXT["Next Wave on Updated origin/main"]
```

---

## 2. Phase 2 — Parallel Remediation Workers (Per-Wave Concurrent Subagents)

For each wave, the Controller creates one isolated worktree per batch from fresh `origin/main` and spawns all batch **Remediation Worker** subagents concurrently:

```bash
git fetch origin main
git worktree add -b "fix/w${WAVE}-${BATCH_SLUG}" "$REMED_TMP/worktrees/${BATCH_SLUG}" origin/main
```

### Mandatory Worker Execution Contract
Each Worker operates strictly inside its assigned `$REMED_TMP/worktrees/${BATCH_SLUG}`:
1. **Red-First Confirmation.**
   - For each issue in the batch, execute its reproduction/verification command BEFORE editing.
   - If an issue is genuinely already fixed on `origin/main` (passes cleanly with empirical proof), record it as `ALREADY_FIXED` so the Controller can close it with evidence instead of making a no-op change.
2. **Ground-Truth & Minimal Fail-Closed Fix.**
   - If an issue references `/home/john/.steam/steam/steamapps/common/Thick As Thieves/`, `/home/john/Videos/tat2_ref_20261127/`, or `docs/reference/clip_1795033698901/`, verify against those read-only sources before finalizing constants/behavior.
   - **Hard Integrity Rules**:
     - NEVER silence a failure by adding entries to `build/qa/e2e_errscan_allowlist.txt` or retiring tests in `build/qa/retired_tests.txt` unless the issue explicitly targets allowlist/test cleanup with verified proof.
     - NEVER weaken thresholds, bypass Sonar/CodeRabbit rules via blanket suppressions, or mock away real runtime behavior.
     - Stay strictly inside the batch's `touch_surface`. If you discover you MUST touch a file owned by a sibling batch in the same wave, STOP, commit nothing to that file, and report a `TOUCH_CONFLICT` to the Controller immediately so it can defer the conflicting issue to the next wave.
3. **Add/Strengthen Regression Coverage.**
   - Every fixed issue must gain or tighten an automated test, gate check, or parity assertion so the bug cannot silently regress.
4. **Local Verification Before Opening PR.**
   - Run every issue's verification command (now PASS).
   - Run all fast local checks relevant to the touched files (Python linters/tests, `shellcheck`, `actionlint` if workflows touched, GDScript compile/smoke, targeted `build/qa/` scripts; use `flock "$REMED_TMP/gpu.lock"` around GPU/Vulkan captures).
   - Verify `git diff --stat` contains zero stray debug files, temp logs, or hardcoded `/home/john/` paths.
5. **Commit, Push & Open PR.**
   - Write clean, atomic commits (one logical commit per issue or tightly coupled group) referencing `#<issue>`.
   - Push branch: `git push -u origin "fix/w${WAVE}-${BATCH_SLUG}"`
   - Open PR via `gh pr create` following `.agents/skills/evidence-pr/SKILL.md`:
     - Title: `fix(<area>): <concise batch summary> (#X, #Y, ...)`
     - Body MUST include:
       - `Closes #<num>` on its own line for every fixed issue in the batch
       - Summary of root causes & changes per issue
       - Exact verification commands executed and trimmed verbatim PASS outputs
       - Any visual/audio/UE 5.5 parity proof notes

---

## 3. Phase 3 — Parallel CI & Review-Gate Shepherd Loop (Zero Unresolved Comments)

As soon as each PR is created, spawn a dedicated **PR Shepherd** subagent for that PR (running concurrently across all PRs in the wave so waiting on CodeRabbit/Sourcery/Actions on one PR never stalls the others).

Our repository merge gate **blocks merges unless ALL CI checks pass AND ALL review comments/threads (CodeRabbit, Sourcery, GitHub Actions, SonarCloud, human reviewers) are resolved**.

### Shepherd Loop (Repeat up to `MAX_REVIEW_CYCLES` times per PR)

#### Step 3.1: Wait for Checks & Automated Reviewers to Settle
Poll every 20-30s (up to `BOT_SETTLE_TIMEOUT_SEC`) until:
- `statusCheckRollup` has NO checks in `QUEUED`, `IN_PROGRESS`, `PENDING`, or `WAITING` state; AND
- Automated reviewers active on the repo (check for CodeRabbit `coderabbitai[bot]`, Sourcery `sourcery-ai[bot]`, SonarCloud/SonarQube, GitHub Actions workflows `hygiene`, `ocr`, `sonar`) have posted or completed their check runs for the current `HEAD` commit SHA.
- If CodeRabbit or Sourcery check/review is still missing after 180s on a non-draft PR, inspect its check-run output first; only post a single nudge comment (`@coderabbitai review` / `@sourcery-ai review`) if the bot explicitly indicated a rate limit or skipped run. Never spam bot triggers.

#### Step 3.2: Harvest EVERY Failure, Annotation, Comment & Review Thread
Run all three queries on the PR's current `HEAD` SHA:

```bash
# 1. Check runs & workflow statuses
gh pr view "$PR_NUM" --json headRefOid,mergeStateStatus,mergeable,reviewDecision,statusCheckRollup,comments,reviews \
  > "$REMED_TMP/logs/pr_${PR_NUM}_status.json"

# 2. Failed GitHub Actions logs (if any workflow failed)
gh pr checks "$PR_NUM" --json name,state,bucket,link > "$REMED_TMP/logs/pr_${PR_NUM}_checks.json"

# 3. ALL review threads with full pagination (authoritative unresolved-thread check)
gh api graphql --paginate -F owner="$OWNER" -F repo="$REPO" -F pr="$PR_NUM" -f query='
query($owner: String!, $repo: String!, $pr: Int!, $endCursor: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $pr) {
      mergeStateStatus
      reviewThreads(first: 100, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id
          isResolved
          isOutdated
          path
          line
          comments(first: 20) {
            nodes {
              id
              author { login }
              body
              url
              createdAt
            }
          }
        }
      }
    }
  }
}' > "$REMED_TMP/logs/pr_${PR_NUM}_threads.json"
```

Also inspect CodeRabbit/Sourcery summary issue comments (`comments` array) for "Outside diff range comments" or "Nitpick comments" that warrant action or a concise response, and inspect failing check-run annotations via:
`gh api "repos/$OWNER_REPO/commits/$HEAD_SHA/check-runs" --jq '.check_runs[] | select(.conclusion != "success" and .conclusion != "neutral" and .conclusion != "skipped")'`

#### Step 3.3: Exit Check (Merge-Ready?)
The PR is **MERGE-READY** if and only if ALL of the following hold simultaneously on the latest `HEAD` commit:
1. Unresolved review threads count == `0` (`reviewThreads.nodes` with `isResolved == false` is empty).
2. Zero failed, errored, timed-out, or pending required/workflow checks (`hygiene`, `ocr`, `sonar`, CodeRabbit, Sourcery, etc.).
3. No unaddressed `CHANGES_REQUESTED` review state.

If MERGE-READY -> signal Controller to enqueue `$PR_NUM` into the **Merge Train** (Phase 4) and exit the loop.

#### Step 3.4: Remediate CI Failures & Every Unresolved Review Thread
If NOT merge-ready:
1. **Fix Failed CI / Sonar / Hygiene / OCR Checks**:
   - Pull failed job logs (`gh run view <run_id> --log-failed`) and Sonar/actionlint annotations.
   - Fix root causes cleanly inside the PR's worktree.
2. **Address EVERY Unresolved Review Thread (`isResolved == false`)**:
   Evaluate each thread from CodeRabbit, Sourcery, GitHub Actions, or reviewers on technical merit:
   - **Case A — Valid defect, edge case, security/perf improvement, or clean refactor**:
     - Apply the fix in the worktree (never blindly paste broken bot suggestions — verify against repo architecture and UE 5.5 ground truth!).
     - Record the thread ID and planned commit reference.
   - **Case B — Genuine false positive, engine constraint (Godot/UE5.5), or intentional fail-closed design**:
     - Do NOT apply a harmful change. Prepare a concise, evidence-backed reply citing exact `file:line`, runtime behavior, or test output.
   - **Case C — Valid finding, but strictly outside this PR's scope/touch-surface**:
     - File a lightweight follow-up GitHub issue (`gh issue create --label "needs-remediation,source:review-followup"`) and prepare a reply linking `#<new-issue>`.
3. **Verify, Commit & Push Once per Cycle.**
   - Re-run all affected local verification commands in the worktree until 100% green.
   - Commit all fixes from this cycle cleanly (`git commit -m "fix(review): address PR #<num> CI and review feedback"`) and push ONCE (`git push`) so we trigger a single clean CI + bot pass rather than thrashing CI on every tiny edit.
4. **Reply & Resolve Every Addressed Thread via GraphQL.**
   - Only AFTER pushing the fix commit (or filing the follow-up issue / verifying the false-positive proof), reply to each addressed thread AND resolve it:
   ```bash
   # Reply to thread
   gh api graphql -F threadId="$THREAD_ID" -F body="$REPLY_BODY" -f query='
   mutation($threadId: ID!, $body: String!) {
     addPullRequestReviewThreadReply(input: {pullRequestReviewThreadId: $threadId, body: $body}) {
       comment { id url }
     }
   }'

   # Resolve thread
   gh api graphql -F threadId="$THREAD_ID" -f query='
   mutation($threadId: ID!) {
     resolveReviewThread(input: {threadId: $threadId}) {
       thread { id isResolved }
     }
   }'
   ```
   - **Never** resolve a thread without either a pushed fix commit SHA in the reply or a concrete technical explanation/linked issue.
5. **Loop** back to Step 3.1 to confirm the new push passes all CI checks and produces zero new unresolved comments.

#### Step 3.5: Deadlock & Escalation Policy
If a PR exceeds `MAX_REVIEW_CYCLES`, hits an unresolvable bot loop, or requires a product/design judgment call:
- Add label `needs-human-review` (`gh pr edit "$PR_NUM" --add-label "needs-human-review"`).
- Post a concise blocker summary on the PR listing remaining checks/threads and what decision is needed.
- Release the worker slot immediately so other PRs and waves are NOT blocked.

---

## 4. Phase 4 — Serialized Merge Train & Wave Advancement (Controller Only)

Only the Controller merges PRs, strictly one at a time in arrival order as PR Shepherds report MERGE-READY:

1. **Freshness & Branch-Update Check.**
   - Query `mergeStateStatus` and `mergeable` for `$PR_NUM`.
   - If `BEHIND` or `DIRTY` (because an earlier PR in the wave merged to `main`):
     - Update the PR branch in its worktree: `git fetch origin main && git rebase origin/main` (resolve any minor mechanical conflict cleanly, re-run verification, `git push --force-with-lease`).
     - Re-enter Phase 3 Shepherd verification until CI is green AND unresolved review threads == `0` on the rebased `HEAD`.
     - *(Speed optimization: Only rebase a PR when it reaches the front of the Merge Train, never eagerly after every sibling merge, to avoid wasted CI cycles.)*
2. **Final Pre-Merge Gate Assertion (Fail-Closed).**
   - Re-query GraphQL `reviewThreads` -> assert `unresolved == 0`.
   - Re-query `statusCheckRollup` -> assert zero failing/pending checks.
   - Re-query `mergeStateStatus` -> assert `CLEAN`.
3. **Merge.**
   - Use the repo's allowed merge method discovered in Preflight (prefer squash when allowed):
     `gh pr merge "$PR_NUM" --squash --delete-branch`
   - Capture the merge commit SHA on `origin/main`.
4. **Verify Issue Closure.**
   - Confirm every linked issue in the batch transitioned to `CLOSED` (and remove `needs-remediation` if still attached). If GitHub auto-close did not fire for any issue, close it explicitly via `gh issue close <num> --comment "Resolved and verified in PR #$PR_NUM (merge SHA <sha>)."`
   - Remove the merged PR's worktree immediately (`git worktree remove --force "$REMED_TMP/worktrees/${BATCH_SLUG}"`) to free disk/handles.
5. **Advance to Next Wave.**
   - Once all PRs in Wave `N` are merged (or escalated), pull `origin/main` and immediately launch Wave `N+1` until the target issue queue is empty.

---

## 5. Phase 5 — Final Integrity Sweep, Cleanup & Run Report

1. **Post-Remediation Main Verification.**
   - In a fresh detached worktree of final `origin/main`, run the repository's top-level gate suite (e.g., `build/qa/run_final_gates.sh` or `Makefile` acceptance target) to confirm all merged PRs integrate cleanly together with zero cross-PR regressions.
2. **Cleanup.**
   - Remove all worktrees under `$REMED_TMP/worktrees/` and prune stale metadata (`git worktree prune`).
   - Verify the main repo checkout has no unintended modifications (`git status --porcelain`).
3. **Write Run Summary (`REMEDIATION_RUN_REPORT.md` or stdout summary per user preference).**
   Include:
   - **Wave & Parallelism Summary**: Waves executed, concurrent PRs per wave, total issues closed vs escalated.
   - **Merged PR Ledger**:
     `| Wave | PR # | Merge SHA | Issues Closed | Review Cycles | Bots Cleared (CodeRabbit/Sourcery/Sonar/Actions) |`
   - **Already-Fixed / Closed Without PR**: Issue numbers and verification proof.
   - **Escalated / Blocked PRs & Issues**: PR/Issue links, exact blocker, and next human action.
   - **Final `main` Gate Result**: Command executed and pass/fail summary.