# Audit2 B7 — Build / Release / CI (read-only)

HEAD `4acab3c22161d2bd4781433b538641b4edb4e4a5`. No edits except this file; no game build run (export guard not re-executed — static read only; pre-existing dirty tree preserved). NuGet census ran in `/tmp/opencode/b7-nuget/` copies only.

## 1. Export presets — `#` trap closed for Linux, open for generated Android

| ID | Sev | Finding |
|---|---|---|
| B7-01 | OK | `game/export_presets.cfg:10` `exclude_filter="scenes/review/**"` present, zero `#` lines in file (grep `^#` empty). Single `preset.0` (Linux). Guard `build/qa/check_export_presets.gd` (385 lines) loads via Godot `ConfigFile`, enumerates every `preset.<N>`, requires exact token, 9-check selftest incl. leading-`#` sabotage (`:217-243`), narrow-glob, empty, safe-0/empty-1, literal-`!` — wired in `run_final_gates.sh:1145-1159` and `run_gates_parallel.sh:222`, ratchet-bound (`tools/gate_ratchet.json:113`). Not re-run here (read-only). |
| B7-02 | P2 | **Guard not in daily gate:** `Makefile:330-334` `check-fast` = compile+test+audit+port-copy only; export-preset guard runs only in full serial/parallel final gates. A `#` regression merged via a fast-gated PR would ship review scenes until the next full gate. Add to `check-fast` (cheap, headless, already self-testing). |
| B7-03 | P2 | Generated Android presets in `build/mobile_game/export_presets.cfg:11` and `build/p0_probe/export_presets.cfg:11` carry `exclude_filter=""` — but both are gitignored (`build/*`, `.gitignore:23`), producer `tools/prepare_mobile_project.py:223` emits the correct token and `:376-381` prunes `scenes/review` at copy time, so this is stale-artifact only, not a tracked defect. No action beyond regenerating before any Android export; note the guard (`check_export_presets.gd:42` defaults to `game/`) never inspects these paths. |

## 2. Linux build + stamp verify

| ID | Sev | Finding |
|---|---|---|
| B7-04 | OK | `Makefile:392-400`: `linux-build` precondition-checks `niagara_overrides.json`, exports release, then `export_stamp.sh write`; `linux-stamp-verify` re-verifies without exporting. Stamp (`build/qa/export_stamp.sh:131-147`) records short+full HEAD, dirty flag, UTC time, Godot version, binary+PCK SHA-256/size, preset, `exclude` token; write is atomic tmp+rename, JSON via `python3 json.dump` with quoted heredoc (issue #131 forge-proof, `:102-157`); verify exits 0/3/4/5/6 fail-closed. `set -u` only (no `-e`) is deliberate — every failure path is explicit `die`/exit. |
| B7-05 | P2 | **No symbol stripping, no app version.** `grep strip/objcopy` over Makefile/`export_stamp.sh`/presets = nothing; `binary_format/exe_export_mode=2` (`export_presets.cfg:29`) is Godot's embed-mode enum, not a strip control. `game/project.godot` has no `config/version` (only `config_version=5:4`), so the exported binary carries no product version — support/debuggability gap, not a correctness one. |
| B7-06 | P2 | **Stamp `verify` ignores `godot`/dirty by default:** equality check is HEAD-short only (`export_stamp.sh:180`); `STAMPED_GODOT` is read (`:174`) but never compared live, and dirty-build rejection needs opt-in `--require-clean` (`:205`) which neither `linux-stamp-verify` nor the perf wrapper passes — a binary built from a dirty tree at the same HEAD verifies clean. Acceptable for QA measurement, wrong for a release stamp. |

## 3. GitHub workflows

| ID | Sev | Finding |
|---|---|---|
| B7-07 | OK | All 5 workflows SHA-pinned: 4 fleet callers @ `8cce3bf9…` (`code-quality.yml:23`, `dead-code-and-deps.yml:30`, `hygiene.yml:17`, `ocr.yml:40`), sonar local actions @ full SHA (`sonar.yml:55,74,85,89`) with version comments. Top-level `permissions:` minimal everywhere (`contents:read`; +`security-events:write` dead-code, +`pull-requests:write` ocr). `persist-credentials: false` on sonarqube checkouts (`sonar.yml:58,87`); `runs-on: ubuntu-24.04` fixed major, exact `python-version: "3.11.18"` (`sonar.yml:52,82,92`) — BETA-11 controls verified live. No `pull_request_target`, no untrusted-context interpolation into `run:` (event fields appear only in `concurrency.group`/`if:` expressions, `ocr.yml:4-25`); ocr `issue_comment` trigger is association+prefix gated with zizmor suppression rationale (`ocr.yml:31`). |
| B7-08 | P2 | **No `timeout-minutes` on any job** (grep empty across `.github/workflows/`). A hung reusable-workflow job burns the 6h GitHub default; fleet callers may set their own, but local `sonarcloud`/`gdscript-ratchet` jobs (`sonar.yml:49,79`) have none. |
| B7-09 | P2 | **Lefthook↔CI parity gap (documented, still open):** `lefthook.yml:14-21` promises CI sets `LEFTHOOK_STRICT=1`, but grep finds it nowhere in `.github/` — and no CI workflow runs lefthook at all. Locally every missing tool is WARN+skip (gitleaks/gdstyle/zizmor/actionlint/typos/rumdl), so the "gate" is opt-in per workstation; `lefthook-local.yml` (gitignored via `.git/info/exclude:25`) further defers `gdstyle fmt --check` to `test_bughunt_*.gd` only. Net: hygiene/sonar/dead-code callers are the real CI gates; lefthook is advisory. Either run `lefthook run pre-commit` in a workflow with `LEFTHOOK_STRICT=1` or correct the `lefthook.yml:19` comment. |
| B7-10 | P2 | `.github/actionlint.yaml:2-6` whitelists self-hosted labels `stx-halo/rocm/gfx1151` but no workflow uses `runs-on: [self-hosted,…]` (only `ubuntu-24.04`) — stale allowlist widens future misconfiguration silently. Trim to labels actually referenced, or drop the file section. |

## 4. Dependency pins

Census method: `~/.dotnet10/dotnet list package --vulnerable/--outdated --include-transitive` on `/tmp` copies (`net10.0`, SDK 10.0.404); Python via AST import scan of `tools/`+`build/qa/` (56 modules, stdlib-only except below) + grep (no `requirements*.txt`/`pyproject.toml` in repo).

| ID | Sev | Finding |
|---|---|---|
| B7-11 | P1 | **ImageSharp 3.1.12 (transitive via CUE4Parse-Conversion, exact-pinned `[3.1.12]` in `tools/tat-extract/packages.lock.json:45`) — 6 live advisories re-verified today:** NU1903 high ×4 `GHSA-j3p4-wp97-rph4, GHSA-j9gm-c75j-xc9q, GHSA-jjfr-hcj7-qf5w, GHSA-v76p-62qx-wwq2`; NU1902 moderate ×2 `GHSA-gwg2-r3hj-4w44, GHSA-wmxv-xphr-5c9g`. Already documented blocked (`tat-extract.csproj:18-25`: patched 3.2.0 needs Six Labors Community license key; receipt `receipt_imagesharp_options.md`). Extends B7 prior census: this is the only vulnerable package in the main extractor. |
| B7-12 | P1 | **Stale fork copy carries the Bcl.Memory CVE that main already fixed:** `tools/re/tat_dump/TatDump.csproj:12` pins `CUE4Parse 1.2.2.202611` (main is `202612`, `tat-extract.csproj:26`) → transitive `Microsoft.Bcl.Memory 9.0.0` **GHSA-73j8-2gch-69rq (NU1903 high)** verified live via `dotnet list --vulnerable` on the TatDump copy. One-line bump to `202612` clears it (same fix main took, `tat-extract.csproj:18-19`); `tools/re/shader_archive/cue4parse_probe/Cue4ParseProbe.csproj:10` also sits on `202611` (no lockfile — likely same transitive, un-audited). |
| B7-13 | P2 | **Unpinned Python deps:** `Pillow` used but undeclared — `build/qa/pixel_stats.py:9` (`from PIL import Image`, hard import) and optional fallbacks `build/qa/w9_frame_stats.py:52`, `build/qa/p0b_roi_stats.py:187`; `pytest` — `tools/test_parse_producer_re.py:15` (suite runnable only if host happens to have it). Neither in any requirements file; `pip-audit -r /dev/null` is vacuous (`No known vulnerabilities found` on empty set). `python3 -c "import PIL"` fails on this host. Add `tools/requirements.txt` (or pyproject) pinning Pillow+pytest. All other `tools/*.py` imports are stdlib — clean. |
| B7-14 | P2 | **Outdated (informational, `--outdated` live):** tat-extract direct `SkiaSharp.NativeAssets.Linux.NoDependencies 2.88.9 → 4.159.0`; transitives e.g. `Serilog 4.3.1→4.4.2`, `BouncyCastle.Cryptography 2.6.2→2.7.0`. Lockfile discipline is good (`RestoreLockedMode` both locked projects, `tat-extract.csproj:13-14`, `TatDump.csproj:8-9`) — upgrades are deliberate, not drift. The two unlocked RE probes (`OodleDecompress.csproj:9` OodleSharp 0.0.1, cue4parse_probe) have no lockfile and no pin discipline. |
| B7-15 | OK | No other vulnerable packages: tat-extract `--vulnerable` = ImageSharp only (above); TatDump = Bcl.Memory only. NewtonSoft.Json 13.0.4 (direct, `TatDump.csproj:13`) clean. |

## Summary

P1 ×2 (ImageSharp 3.1.12 ×6 — blocked on license key; TatDump/CUE4Parse 202611 → Bcl.Memory CVE — one-line bump). P2 ×7. No P0. Export-preset `#` trap is genuinely closed for the tracked Linux preset (guard+selftest+ratchet), Linux stamp path is fail-closed except godot/dirty not enforced by default, workflows are exemplary on pinning/permissions with timeout/parity/allowlist nits, Python deps are stdlib-clean except undeclared Pillow/pytest.
