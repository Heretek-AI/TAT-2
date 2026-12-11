# Cycle-4 — Gap solutions: live oracle / visual diff / Ghidra headless (tooling scout 09)

**HEAD** `aee166a0` (verified `git rev-parse HEAD`). Read-only survey: local
source reads + `api.github.com` / repo-page fetches on 2026-12-11. No installs,
no local heavy runs (Dump2 GPU lane live). Stars / pushed_at / license below are
the API values fetched this turn, not search snippets.

**Local baselines verified this turn:**

- Oracle: `oracle_claims.jsonl` = **252 rows, all `UNRUN`** (counted live).
  Reader stack exists: `tools/re/st_dumper.py:61` `Reader` (`process_vm_readv`,
  no ptrace), `tools/re/offline_dump/laneF/fname_resolver.py` (FNamePool VA
  `0x1493bf640`, slide-corrected), `tools/re/oracle_row_dump.py` (DataTable RowMap
  walk + fallback scan, CDO offsets parsed from CXX headers, fails closed to
  `UNRESIDENT`). UE4SS stall under Proton is documented in-repo
  (`docs/re_validation/_fresh_runtime_tracing.md`, `INDEX.md:111`).
- Visual: `build/qa/parity_score.py` — 320×180 luma composite
  (hist 0.40 + corr 0.35 + MAD 0.15 + brightness 0.10, `:121-127`), SHOT_MAP = 6
  shots (`:165-176`), `batch()` always `return 0` (`:227`), single-image path
  always `return 0` (`:265`), no mask/NOREF/threshold enforcement. Repo-wide grep
  for SSIM/skimage/pixelmatch/odiff in `build/qa/`, `tools/`: **0 hits**. No
  `requirements*.txt` exists; host has no Pillow / numpy / skimage installed
  (verified `ModuleNotFoundError` ×3) and no `odiff` binary; `node`/`npm` present.
- Ghidra: `~/.local/ghidra/support/analyzeHeadless` exists and prints usage
  (verified); 21 batch scripts in `tools/re/ghidra_scripts/`; documented command
  shape at `tools/re/README.md:46` (`-noanalysis -readOnly -scriptPath …
  -postScript FinalEvidence12ST.java`). `DoorProject.gpr` lived at
  `/tmp/tat2_re_tools/ghidra_door/project/` (2.2 G, per
  `docs/re_validation/08_native_cpp_ghidra.md:5,105-108`) — **that path no
  longer exists** (`ls: No such file or directory`, verified this turn). This is
  the sole NEEDS-GHIDRA blocker; see §3.

---

## 1. LIVE ORACLE — verdict: BUILD-KEEP-OURS (hybrid: keep in-tree reader)

Requirement: headless, read-only named-object dump from the live UE 5.5 process
under Proton/Linux, unattended, CI-repeatable. Every UE4SS-based candidate
inherits the one blocker already proven in this repo: UE4SS loads under Proton
(`WINEDLLOVERRIDES=dwmapi=n,b`) but **stalls at object-construction wait; mods
never start** (`docs/re_validation/INDEX.md:111`,
`_fresh_runtime_tracing.md`). A candidate that requires UE4SS injection cannot
fix Gap 1 regardless of its own quality.

| Candidate | URL | ★ | Last push | License | Compat / verdict |
|---|---|---|---|---|---|
| RE-UE4SS | https://github.com/UE4SS-RE/RE-UE4SS | 3,280 | 2026-12-11 | MIT | Adopt**able** license; **REJECT for this gap** — already tried, stalls under Proton (documented above). Its header dump (`tools/ue4ss/output/CXXHeaderDump`) is already consumed offline by `oracle_row_dump.py:60` — that leg is kept. |
| ue-live-bridge | https://github.com/Glmour/ue-live-bridge | 0 | 2026-08-30 | MIT | **REJECT** — UE4SS-Lua-mod dependent (same Proton stall); 0 stars, single-author, dormant 3+ months. |
| ue4ss-bridge | https://github.com/littleRabbit94/ue4ss-bridge | 7 | 2026-09-16 | MIT | **REJECT** — UE4SS MCP bridge; same stall; 7 stars, last push ~3 months ago. |
| UE4SS-mcp | https://github.com/4piu/UE4SS-mcp | 3 | 2026-11-18 | MIT | **REJECT** — live introspection of UE4SS-injected games; same stall; 3 stars. |
| Kismet Debugger | https://github.com/trumank/kismet-debugger | 34 | 2024-04-27 | MIT | **REJECT** — proof-of-concept BP debugger built **as a UE4SS mod**; stale since 2024. |
| cheatengine-mcp-bridge | https://github.com/miscusi-peek/cheatengine-mcp-bridge | ~1,900 | active (137 commits) | MIT | **REJECT for headless/CI** — requires interactive Cheat Engine GUI + Windows named-pipe transport (`pywin32`); TCP relay still needs CE running on Windows. Not headless-reproducible; also a write/inject-capable surface (DLL injection, shellcode) — wrong trust posture for a read-only oracle. Repo page verified this turn. |
| "UnrealDbg" | — | — | — | — | **Not found** — no maintained repo by that name surfaced (search returned RAD Debugger / generic memory-dump tools). Nothing to adopt. |

**Verdict: BUILD-KEEP-OURS.** The in-tree stack (`st_dumper.Reader` +
`fname_resolver.Namer` + `oracle_row_dump.py`) is already the only candidate
class that runs headless under Proton (external `process_vm_readv`, no
injection, no pauses). The gap is not tooling — it is execution: 252/252 claims
UNRUN because the live dump lane has not been run to completion, not because a
reader is missing. Remaining build work (already specced in
`runtime_oracle_plan.md` §4.3–4.5, RowMap walk + fallback scan now implemented
in `oracle_row_dump.py`): one unattended in-mission dump run, then the
downstream `oracle_diff.py` MATCH/CONTRADICTION stamping. No external project
shortens this; adopting any UE4SS-MCP reintroduces the proven stall.

**BUILD spec (in-tree, no new dependency):**
1. Run `tools/re/oracle_row_dump.py <pid> --find …` against the live Steam
   process during an unattended mission (existing Lane F driver); output JSONL
   with `{UNRUN|UNRESIDENT|WRONG-OBJECT}` evidence records only.
2. `oracle_diff.py` (new, downstream): join live records vs
   `oracle_claims.jsonl` port/ue_static legs per-class tolerance → stamp
   `MATCH|CONTRADICTION`; unmatched live objects → `WRONG-OBJECT`.
3. Gate: `--selftest` synthetic-blob path must pass before any live run
   (already the tool's contract, `oracle_row_dump.py:33-35`).

---

## 2. VISUAL DIFF — verdict: ADOPT odiff (vendored binary) + BUILD mask/NOREF/threshold wrapper

Requirement: replace/augment `parity_score.py` (composite hist/corr/MAD/
brightness, no masks, batch always exit 0, scores 0.504–0.641 on the 6 mapped
shots with no floor). Two sub-gaps: (a) a real pixel-diff engine, (b) mask +
NOREF + fail-exit gate semantics. (a) is adoptable; (b) exists in no candidate
below and must be built in-tree regardless.

| Candidate | URL | ★ | Last push | License | Compat / verdict |
|---|---|---|---|---|---|
| **odiff** | https://github.com/dmtrKovalenko/odiff | 3,316 | 2026-12-09 | MIT | **ADOPT (binary, vendored outside tree or `tools/bin/` fetch-pinned like `fetch_dxc.sh`)**. Native Zig binary, CLI + `--server` JSON mode, cross-format PNG/JPEG/WebP/TIFF, anti-aliasing detection, **`ignoreRegions` masks**, `diffCount`/`diffPercentage`, `failOnLayoutDiff`. Runs headless/CI, no Node runtime needed for the binary (npm is only one install path; release binaries exist). Verified API + README (`--server` JSON protocol, `ODiffOptions.ignoreRegions`) this turn. |
| pixelmatch (JS) | https://github.com/mapbox/pixelmatch | 7,047 | 2026-11-24 | ISC | **VIABLE ALTERNATE** — ISC is permissive/adoptable. But JS/Node-bound, ~6× slower than odiff on the same workloads (odiff README benchmarks), no native ignore-region API (masks via pre-painting). Prefer odiff; pixelmatch only if Node is already in the gate image. |
| pixelmatch-py | https://github.com/whtsky/pixelmatch-py | 144 | active (249 commits) | ISC | **VIABLE ALTERNATE (Python)** — PIL-based, `contrib.PIL.pixelmatch` API verified on repo page. Blocked today only by missing Pillow on host (pip-installable, in-tree `requirements` would be new). Slower than odiff; no mask API. |
| looks-same | https://github.com/gemini-testing/looks-same | 826 | 2025-08-18 | MIT | **REJECT** — Node library, CIEDE2000 tolerance; dormant >1 yr, no CLI binary story better than odiff. |
| scikit-image `structural_similarity` | https://github.com/scikit-image/scikit-image | 6,648 | 2026-12-04 | BSD-3-Clause (LICENSE.txt; API reports "Other") | **REJECT as primary; optional SSIM leg** — real SSIM, but heavy dependency (numpy + wheels) absent from host and from any repo requirements file (none exists); BSD-3 is adoptable. Adds a second runtime for a metric odiff's YIQ diff + percentage already covers for gating. Keep as future diagnostic if SSIM numbers are wanted. |
| Godot-native visual-regression | — | — | — | — | **Not found** — no maintained Godot screenshot-diff project surfaced; Godot proposals issue #1760 is a discussion, not a tool. Nothing to adopt. |

ImageSharp/.NET diffs were excluded by the repo's own receipt
(`receipt_imagesharp_options.md`): 3.1.12 carries 6 open NU1902/NU1903 CVEs and
a split commercial license — do not add a .NET imaging dependency for this gap.

**Verdict: HYBRID — ADOPT odiff binary + BUILD the gate wrapper in-tree.**
odiff replaces the *engine* (per-pixel YIQ diff with ignore-regions, percentage,
diff image). It does not replace the *harness*: `parity_score.py`'s defects that
matter for a gate — no masks, no NOREF refusal, batch always exit 0, 6-shot
SHOT_MAP, 320×180 downscale hiding detail — are harness bugs, and odiff alone
fixes only the mask primitive.

**BUILD spec (`build/qa/visual_gate.py`, new; `parity_score.py` kept as
diagnostic until cutover):**
1. Per-shot manifest row: `{shot, reference, mask_regions[], floor_pct}` —
   masks built from the known dynamic elements (HUD timer text, cursor, RNG
   particles per `visual_parity_plan.md` §2.2) mapped to odiff `ignoreRegions`.
2. NOREF enforcement: shot with no reference or no manifest row ⇒ **FAIL exit 1**
   (never skip/pass); missing reference file ⇒ FAIL. This is the exact inverse
   of today's `batch(): return 0`.
3. Scoring: odiff `diffPercentage` at native capture resolution (no 320×180
   pre-scale); PASS iff `diffPercentage ≤ floor_pct` per row; emit `match`,
   `reason`, `diffCount`, `diffPercentage`, diff PNG path as JSONL per shot.
4. Batch exit code: 0 only if every row PASSes; summary line mirrors the
   ratchet style (`VISUAL_GATE … pass=N fail=M noref=K`).
5. Binary provenance: fetch-pinned odiff release (SHA-256) into gitignored
   `tools/bin/` following the existing `fetch_dxc.sh` pattern; MIT — no license
   obstacle to vendoring the binary or even building from source if pinning
   preferred. Godot 4.7 / net10 unaffected (external CLI).

---

## 3. GHIDRA HEADLESS DECOMPILE — verdict: ADOPT upstream `analyzeHeadless` command shape; BUILD project-restore script (no MCP)

| Candidate | URL | ★ | Last push | License | Compat / verdict |
|---|---|---|---|---|---|
| **Ghidra `analyzeHeadless`** | https://github.com/NationalSecurityAgency/ghidra | 102,725 | 2026-12-10 | Apache-2.0 | **ADOPT (already installed: `~/.local/ghidra`, usage verified this turn)**. This is the engine the repo already uses; documented shape at `tools/re/README.md:46`. Headless, CI-suitable, license-identical to this repo. |
| GhidraMCP (LaurieWired) | https://github.com/LaurieWired/GhidraMCP | 12,224 | 2026-10-10 | Apache-2.0 | **REJECT for this gap** — MCP server for interactive agent-driven RE (GUI plugin + HTTP bridge). Our need is batch decompile of named addresses against a restored project; MCP adds a live server/plugin surface without removing the project-restore step. |
| ghidra-mcp (bethington) | https://github.com/bethington/ghidra-mcp | ~6,500 | active | Apache-2.0 | **REJECT** — same reasoning, larger (219 tools, convention enforcement, write access). Repo page verified this turn. Version-locked to exact Ghidra release (12.2) — extra coupling for zero benefit here. |
| pyghidra-mcp | https://github.com/clearbluejar/pyghidra-mcp | 475 | active (282 commits) | Apache-2.0 | **REJECT for this gap** — headless-first MCP with project auto-creation; genuinely CI-friendly, but again an MCP layer over the same `analyzeHeadless`/PyGhidra engine. Our 21 existing Java scripts already run via `analyzeHeadless`; switching transports buys nothing. (API rate-limited this turn; stars/license verified from repo page.) |
| PyGhidra (upstream feature) | in-tree at `NationalSecurityAgency/ghidra` (`Features/PyGhidra`) | — | — | Apache-2.0 | **NOT NEEDED** — present in the local install (`~/.local/ghidra/Ghidra/Features/PyGhidra/` verified); only relevant if scripts were rewritten in Python. They are not. |

**Root-cause finding (verified this turn):** `DoorProject.gpr` absence is
**not** a missing-tool problem and **not** a missing-script problem. The project
database lived in scratch space (`/tmp/tat2_re_tools/ghidra_door/project/` —
per `docs/re_validation/08_native_cpp_ghidra.md:5,105-108` and
`_cache_inventory.md:15`); that directory no longer exists, so the blocker is
**lost scratch state**, not absent capability. Ghidra binary, `analyzeHeadless`,
and all 21 decompile scripts (`tools/re/ghidra_scripts/`) are present today.

**Verdict: ADOPT command shape (unchanged) + BUILD one restore script.**

**BUILD spec (`tools/re/ghidra_restore_project.sh`, new — the only BUILD item):**
1. Idempotent guard: if `$GHIDRA_PROJECT_DIR/DoorProject.gpr` exists, exit 0
   (never re-analyze over a good project — repo rule: one full analysis max).
2. Else create scratch project outside the repo (gitignored by construction):
   `analyzeHeadless <dir> DoorProject -import <STEAM>/TAT-Win64-Shipping.exe
   -scriptPath tools/re/ghidra_scripts -max-cpu 8` with `GHIDRA_HEADLESS_MAXMEM`
   per existing docs; expected one-time cost ~2.2 G project (measured history,
   `_cache_inventory.md:15`), run serially, never parallel with GPU lane.
3. Persist the project path in the script header (not `/tmp` default-proof:
   prefer `$HOME/.cache/tat2-re/ghidra_door` or a repo-adjacent gitignored dir
   so a `/tmp` sweep cannot silently delete it again — this loss is exactly how
   the current blocker happened).
4. Query shape unchanged thereafter:
   `analyzeHeadless <dir> DoorProject -process TAT-Win64-Shipping.exe
   -noanalysis -readOnly -Dtat.re.logs=<logDir> -scriptPath
   tools/re/ghidra_scripts -postScript <Script>.java`
   (≤3 sequential readOnly invocations, batch 20–50 decompilations each, per
   `docs/loop/MASTER_PROMPT.md:11`).

---

## Summary

| Gap | Verdict | One-line reason |
|---|---|---|
| 1. Live oracle | **BUILD-KEEP-OURS** | All maintained candidates are UE4SS-injection-bound (proven Proton stall) or GUI/Windows-bound (Cheat Engine MCP); in-tree `process_vm_readv` stack is the only headless-viable reader — the gap is execution (252 UNRUN), not tooling. |
| 2. Visual diff | **ADOPT odiff + BUILD `visual_gate.py`** | odiff (MIT, ★3,316, pushed 2026-12-09) supplies per-pixel diff + `ignoreRegions` masks natively; mask/NOREF/fail-exit gate semantics must be built in-tree regardless of engine. |
| 3. Ghidra headless | **ADOPT `analyzeHeadless` + BUILD restore script** | Engine, scripts (×21) and command shape all exist; sole blocker is the lost `/tmp` project DB — restore it once, persistently, and NEEDS-GHIDRA closes. MCP layers add surface, remove nothing. |

*Not verified this turn: odiff binary run, Ghidra project restore, any live
oracle read — all prohibited/heavy under the live Dump2 GPU lane. License/star/
recency figures are API/repo-page values fetched 2026-12-11 and quoted above.*
