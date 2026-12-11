# Gap solutions — RE deps + GDScript quality (09 tooling scout 2, read-only)

HEAD `aee166a0` (verified `git rev-parse --short=8 HEAD` → `aee166a0`). Tree
dirty pre-existing (`tools/re/offline_dump/dump2/drive.sh`, `live_actors.py`,
untracked `relabel_wave_plan.mdbin/`) — not touched. No installs, no builds of
our code; GitHub numbers via `api.github.com` + `webfetch`
(`Directory.Packages.props`, `TextureEncoder.cs`, releases pages) quoted
verbatim; GitHub API rate-limited (403) mid-sweep — post-limit repos verified
via `websearch`. License-fit yardstick: our tree is Apache-2.0; tool-only
deps ≠ shipped binaries, but GPL linking into `tat-extract`/addons is ruled
out regardless.

---

## 1. Image processing — replace `SixLabors.ImageSharp` 3.1.12 (Gap 1)

### 1.1 Census: our actual surface is *zero* lines; Conversion's is one branch

- `tools/tat-extract` direct surface: **0** `SixLabors`/`Image` usings/types
  in our code (`Exporter.cs:17-20` brings in only
  `CUE4Parse_Conversion[.Exporters|.Options|.Textures]`; `Program.cs` 0
  Conversion refs). ImageSharp arrives **only** as Conversion's exact pin:
  `packages.lock.json` → `CUE4Parse-Conversion 1.2.2.202612` +
  `"SixLabors.ImageSharp": "[3.1.12]"` (Transitive), `SkiaSharp [2.88.9]`,
  `AssetRipper.TextureDecoder 2.6.2`, `SharpGLTF.* 1.0.6`. Upstream
  `Directory.Packages.props` (master, fetched verbatim) still pins
  `SixLabors.ImageSharp Version="[3.1.12]"` and `SkiaSharp Version="[2.88.9]"`.
- What our code actually calls (from prior receipt
  `receipt_imagesharp_options.md` §1, re-verified at `:324-375,499,501,
  540,636,650,695,782,986,1081,1110`): `ExportOptions` factories (×3,
  `ETextureFormat.Png` at `:329,:345,:366` only — no JPEG/TGA/WebP option
  ever set), `TextureDecoder.Decode/DecodeTextureArray`,
  `TextureEncoder.Encode`/`CTexture.Encode`, `CTexture.ToSkBitmap()`
  (already Skia), `ExportSession` + mesh/anim exporters. No resize, no
  direct `Image<Rgba32>`, no JPEG encode in our tree.
- What Conversion's `TextureEncoder.Encode` (master source, fetched
  verbatim) does with ImageSharp: **one branch only** —
  `ETextureFormat.Tga` → `EncodeTga` (`Image.LoadPixelData<Bgra32|Rgba32|L8>`
  → `TgaEncoder{Pixel32, RunLength|None}`). PNG → Skia
  (`SKPngEncoderOptions`), JPEG/WebP → Skia
  (`SKEncodedImageFormat.Jpeg/Webp`), Radiance `.hdr` → hand-rolled RGBE
  writer (`ToHdrBitmap`, `#?RADIANCE` header). `CTexture.ToImage()` exists
  but nothing in our exercised paths calls it (`.hdr` faces on disk: 18 =
  3 cubes × 6 faces; PNGs: 2550). **The entire ImageSharp surface Conversion
  exercises in production is the unused TGA branch.**

### 1.2 Candidates (verified numbers)

| Candidate | Stars / pushed / latest | License | Covers censused surface? | Verdict |
|---|---|---|---|---|
| **SixLabors.ImageSharp 3.2.0** (in-tree) | `8759→8059` stars, pushed `2026-12-11`, latest `v4.1.4 published=2026-11-24` (API) | Split License, `NOASSERTION`; Apache via transitive/community per prior receipt §4 | Yes (drop-in for Conversion, if pin lifts) | **Primary fix, XS**: free assembly-scoped Community key (already receipted) + upstream unpin or direct-override spike. Community-key pattern independently confirmed 2026-10 (Nocturne #3074: assembly-scoped key "may be committed", valid to 2028). |
| **SkiaSharp** (`mono/SkiaSharp`) | stars=5661 pushed=2026-12-11 latest=v4.159.0 published=2026-12-02 | MIT | PNG/JPEG/WebP encode yes; **no TGA, no Radiance `.hdr`** (needs hand RGBE — Conversion already hand-rolls it) | **Best structural replacement** if Conversion were dropped: we already lock 2.88.9 and `ToSkBitmap` is proven. But dropping Conversion also kills meshes→glTF2 + anims→USD (no replacement) — see prior receipt §2. Not a texture-only swap. |
| **Magick.NET** (`dlemstra/Magick.NET`) | stars=4003 pushed=2026-12-08 latest=15.1.2 published=2026-12-08 | Apache-2.0 | Yes + everything (100+ formats, HDR/Radiance, TGA) | **Viable heavyweight**: net10.0/linux-x64 fits, Apache-clean. Cost: native ImageMagick payload (~85 MB AnyCPU; Q8/Q16/HDRI variants), new native surface to audit, and it does **not** unpin us — we can't call it without forking Conversion's encoder anyway. Overkill for one dead TGA branch. |
| **Pfim** (`nickbabcock/Pfim`) | stars=134 pushed=2026-10-15 latest=v0.11.3 published=2024-08-25 | MIT | **Decode-only** TGA/DDS (`desc` verbatim); no PNG encode, no HDR | **Reject**: wrong direction (we encode, not decode TGA), stale release cadence. |
| **StbImageSharp** (`StbSharp/StbImageSharp`) | stars=344 pushed=2026-10-31 latest=2.30.15 published=2024-09-19 | `None` (no SPDX — repo has no license field) | Decode PNG/JPEG/TGA; write via separate StbImageWriteSharp (stars=37) | **Reject**: unlicensed upstream = fails our license floor; encode split across two repos. |

### 1.3 Verdict (Gap 1) — in order

1. **Community key + pin lift (XS, do first).** Spike a direct
   `PackageReference` override to 3.2.0 in `tat-extract.csproj` + free
   assembly-scoped Community key for assembly `tat-extract`; confirm
   `RestoreLockedMode` + lockfile accept it and all 6 advisories clear.
   If the exact `[3.1.12]` pin refuses direct override (likely — that's
   what exact-pin means), fallback is fork-or-wait (step 3).
2. **Vendor-fork `TextureEncoder` (S, only if 1 is blocked).** Copy
   Conversion's `TextureEncoder.cs` + `CTexture` into `tools/tat-extract`
   (Apache-2.0 upstream, stays Apache-2.0), replace the TGA branch with a
   ~40-line hand TGA writer (uncompressed 32bpp trivial) or throw
   `NotImplementedException` (we never set `ETextureFormat.Tga`), keep
   Skia PNG + hand RGBE `.hdr` byte-identical. Effort: S (1 file, 1 branch,
   regression = `selftest-face-mean` + cubemap/texture regen diff).
   Risk: upstream drift on future Conversion bumps — pin the vendored
   hash in `audit_baseline.json`.
3. **Keep waiver + upstream-unpin watch (XS, parallel).** Prior receipt's
   recommendation (c) still holds until 1 or 2 lands: documented waiver,
   local-only tool decoding own Steam paks, never shipped. Revisit
   trigger: Conversion unpins (upstream master still `[3.1.12]` — checked
   2026-12-11) or extractor ever ships/processes untrusted input.
   Magick.NET is the only candidate that covers the full censused surface
   *without* forking, but at L effort + 85 MB native payload for a dead
   branch — not recommended. **Do not** adopt Pfim/StbImageSharp.

---

## 2. UE asset browsing/extraction beyond CUE4Parse (Gap 2)

### 2.1 What the census gaps actually are (so "better tool" is measurable)

- **missing107** (`extracted/census.json`: total=12560 dumped=12453
  missing=107 missing_non_test=45; dispositions 63 TEST / 18 MEDIA /
  15 EDITOR / 9 CONSUMED-VIA-OTHER / **2 REAL**). Root cause is *our*
  `make extract` never running the blanket `json` command and
  `Exporter.Tables()` skipping roots — not a parser limit. TatDump probe
  exported probed items OK. The 2 REAL: `/Game/ClothSimulation/
  BP_PhysicalCloth` (Blueprint; placements exist, definition never dumped,
  no gd cloth consumer) and `/Game/Matchmaking/Ranking/
  C_Ranking_EscapeOrderBonus` (CurveFloat keys (0,100)(1,50)(2,25)(3,15);
  values never parsed). Fix = run `json` on those roots + write producers;
  no external tool changes the disposition.
- **unparsed86** (86 classes, 3439 dumped packages; 37 NEEDS-PRODUCER /
  17 CONSUMED-UNVERIFIED / 8 CONSUMED-GENERIC / 24 NOT-CONSUMED-PROVEN).
  The 37 need *producers* (`tools/parse_*.py`) reading already-dumped JSON
  (e.g. `OSEGameplayAbilitySet.Abilities`, `BlendSpace.SampleData`,
  `AnimBlueprint.TargetSkeleton`) + Godot consumers — dumps already exist
  on disk. An extractor cannot close a producer gap.

### 2.2 Candidates (verified numbers)

| Candidate | Stars / pushed / latest | License | UE5.5 Zen/IoStore? | Verdict |
|---|---|---|---|---|
| **CUE4Parse** (`FabianFG/CUE4Parse`) — incumbent | stars=724 pushed=2026-12-09 latest=1.2.2.202612 published=2026-12-02 | Apache-2.0 | Yes (direct `.utoc/.ucas` + `.usmap`) | **Keep as truth.** Already pinned in `tat-extract`; record commit+usmap hash in `audit_baseline.json` (prior review §4.1). |
| **retoc** (`trumank/retoc`, Rust) | stars=274 pushed=2026-08-13; releases page: v0.1.5 2026-01-02 (latest), v0.1.4 2025-10-23 — cadence slowing | MIT | Reads IoStore; `to-legacy` rebuilds tables (lossy) | **Integrity check only, already known**: `info/verify/list` on pakchunk0 (prior appendix: chunks 19223, packages 13162) + `to-legacy` solely when a legacy-only tool demands `.uasset`. Already in RE workspace list (`/tmp/tat2_re_tools`, `docs/reports/ue-to-godot-tooling-20261208.md:37`). Does not close missing107/unparsed86 — it moves bytes between containers. |
| **UAssetAPI/UAssetGUI** (`atenfyr/UAssetAPI`) | API stars=528 pushed=2026-11-10; GUI stars=1122 pushed=2026-11-29; v1.1.0 2026-05-01 (adds UE5.6/5.7, usmap v4) | MIT | **No Zen** — maintainer closed #36 wontfix 2025-01-12 ("focus on legacy .uasset"); needs retoc first | **Cross-check only** on retoc-legacy output (Kismet bytecode fingerprint vs CUE4Parse JSON). Maintained (2026 commits) but strictly downstream of the lossy step. Do not route truth through it. |
| **FModel** (`4sval/FModel`) | stars=3483 pushed=2026-12-09 | GPL-3.0 | Yes (it's CUE4Parse GUI) | **Reference only** (prior verdict stands): GPL-3 blocks linking into our Apache tree; BP decompiler emits `goto` text, no graph, no re-import; GUI ≠ pipeline. |
| **UEViewer/umodel** (`gildor2/UEViewer`) | stars=2985 pushed=2024-03-16 | MIT (API SPDX) | UE1–5 viewer/exporter; Nanite = base geom only | **Second opinion, not pipeline**: independent mesh/skeleton/anim counts vs our census (prior review §4.3). Last push 2024 — stale for UE5.5 Zen nuances; free/closed-ish distribution note from prior review. |

"Unreal pak extraction cli 2026" search returned 0 repos; no newer
respectable CLI displaces retoc/CUE4Parse for UE5.5 IoStore.

### 2.3 Verdict (Gap 2) — BUILD (producers), no adoption

No external tool closes missing107 or unparsed86 better than
`tat-extract` + TatDump, because both gaps are *downstream* of extraction
(fix = run `json` on skipped roots; write 37 `parse_*.py` producers).
Adopt only: (a) retoc `info/verify` as a pre-parse integrity gate,
(b) UAssetAPI-on-legacy as a bytecode cross-check, (c) umodel one-map
mesh-count cross-check. **BUILD spec for the 2 REAL missing107:**
un-skip `ClothSimulation/` + `Matchmaking/Ranking/` roots in
`Exporter.Tables()` (or blanket `json` for those paths), add
`parse_curvefloat.py` for `C_Ranking_EscapeOrderBonus` keys and a
`BP_PhysicalCloth` CDO dump consumer (or record PORT_DECISION no-cloth-sim
with the dump as evidence). Effort: S per item; both blocked on consumer
design, not tooling.

---

## 3. GDScript quality beyond gdstyle 0.8.0 + gdUnit4 (Gap 3)

### 3.1 Current state (verified live)

- `gdstyle 0.8.0` (`atelico/gdstyle`: stars=88 pushed=2026-11-19, MIT) is
  fleet standard in `lefthook.yml:53-78` with `gdlint`/`gdformat`/
  `gdscript-formatter` fallbacks; `gdstyle.toml` warn-only (~11k warnings
  baseline; sweep: 10,568 issues, 0 errors, 231/386 files would reformat —
  `gdstyle_report.md`). No dead-code rule (confirmed).
- `gdUnit4` vendored at `game/addons/gdUnit4` **v7.0.0**
  (`game/addons/gdUnit4/plugin.cfg:6`); upstream
  `godot-gdunit-labs/gdUnit4` stars=1342 pushed=2026-12-09 MIT, master
  v7.0.0 targets Godot v4.7/v4.7.1/v4.8.dev7 — matches our
  `game/project.godot` `config/features=PackedStringArray("4.7", …)`.
  Only 1 live suite (`game/tests/gdunit/test_hearing_port_tags.gd`);
  the bulk is `game/tests/run_tests.gd` (custom runner).
- **Lefthook pilot jobs are silently inert**: `lefthook.yml` gdunit4 +
  godot-dead-code jobs check repo-root `addons/gdUnit4/runtest.sh` and
  repo-root `project.godot` — neither exists (project is `game/`), so
  both always `WARN … skipping` even under `LEFTHOOK_STRICT=1` is
  bypassed for these ("Missing prerequisites always skip"). This is a
  config bug to fix, not a tool gap.

### 3.2 Candidates (verified numbers)

| Candidate | Stars / pushed / latest | License | Godot 4.7 / headless fit | Verdict |
|---|---|---|---|---|
| **godot-gdscript-toolkit** (`Scony/godot-gdscript-toolkit`: gdparse/gdlint/gdformat/gdradon) | stars=1642 pushed=2026-12-10 (API earlier read; releases cached 4.5.0 2025-10-09 — API `pushed_at` postdates tag, treat 4.5.0 as latest release) | MIT | Parser/linter/formatter; 4.5.0 adds `@abstract`/variadic (4.7 syntax) | **Keep as fallback only** (current lefthook order already does this). Maintained but single-maintainer, release cadence ~2/yr; `gdformat` is uncompromising (line-length only) vs gdstyle's 58 rules. Worth enabling `gdlint` as a second opinion in CI, not a replacement. |
| **gdUnit4** (incumbent, v7.0.0 vendored) | stars=1342 pushed=2026-12-09 | MIT | v7 runs `--headless` by default; official action `godot-gdunit-labs/gdUnit4-action` stars=65 | **Adopt properly**: fix lefthook paths (`game/addons/gdUnit4`, res:// tests under `game/`), migrate/pilot suites beyond the 1 live file. This is the highest-value Gap-3 action — real tests > more linters. |
| **gdUnit4-coverage** (`godot-gdunit-labs/gdUnit4-coverage`) | stars=5 pushed=2026-12-09; **1.0.0 2026-12-03, 1.0.1 2026-12-03** | MIT | Requires Godot 4.7+ + gdUnit4 ≥6.2.3; needs patched `gdcov` runner binary matching minor exactly; **refuses `--headless`** (docs: "Does this work in CI? Yes, but not with --headless — runs under xvfb") | **Evaluate as Xvfb job, not headless gate**: first stable coverage for 4.7, LCOV export, line/function/branch. Blockers: extra patched-engine binary to trust/download, xvfb-only CI, 5-star novelty. Trial on one suite before any gate. |
| **godot-dead-code-finder** (`wozniakpl/godot-dead-code-finder`) | stars=1 pushed=2026-10-12; lefthook pin `--rev 39a147f… # v1.1.1` | MIT | Rust CLI; finds unused GDScript functions + test-only-call flags | **P tertiary**: fills gdstyle's missing dead-code rule, already wired (but inert, §3.1). 1-star single-author — advisory-only, never blocking, pin the rev. Alternatives from search (graphlint MIT 91 commits Jul-2026, godot-unreachable) are file-level only and no more established; neither beats the already-pinned finder for function-level. |
| **GUT** (`bitwes/Gut`) | stars=2812 pushed=2026-08-18 | `None` (no SPDX) | GDScript-only; per-minor pins (9.7.1 for 4.7) | **Reject as addition**: no SPDX license, duplicates gdUnit4's job; unlicensed upstream fails our floor even for tooling. |
| **jamie-pate/godot-code-coverage** | stars=28 pushed=2025-12-18 | MIT | Older GDScript coverage | **Superseded** by gdUnit4-coverage 1.0 (official, 4.7-native). |
| **nano-coverage-godot** (`IgorBayerl`) | stars=4 pushed=2026-11-29 | Apache-2.0 | C++ instrumentation, Godot4 | **Watch**: Apache-clean but 4 stars, pre-stable; revisit if gdUnit4-coverage stalls. |

### 3.3 Verdict (Gap 3)

1. **Fix the inert lefthook pilots first (XS, highest value):** point
   gdunit4 + dead-code jobs at `game/project.godot` /
   `game/addons/gdUnit4/runtest.sh` / `res://tests/gdunit`; drop the
   "always skip" escape so `LEFTHOOK_STRICT=1` actually gates.
2. **Keep gdstyle 0.8.0 primary; gdtoolkit 4.5.0 (`gdlint`/`gdformat`)
   as CI second opinion** — both MIT, both maintained; no 2026 formatter
   displaces them (`GDQuest/gdscript-formatter` stars=503 pushed=
   2026-11-26 MIT remains a format-only fallback, already in lefthook).
3. **Trial gdUnit4-coverage 1.0.1 under Xvfb on one suite** (LCOV out);
   adopt as a *reported* (non-blocking) metric only after the gdcov
   binary's provenance is pinned in `audit_baseline.json`. It is the
   first credible Godot-4.7 GDScript coverage; there is no headless
   variant — plan CI accordingly.
4. **Dead-code stays advisory** via the pinned finder; revisit only if
   it gains traction. No BUILD needed for Gap 3 beyond the lefthook
   path fix — tools exist; wiring is the gap.

---

## Not verified

- No candidate was executed against TAT-2 assets/tests; all verdicts are
  from repo metadata, release notes, upstream source (`TextureEncoder.cs`,
  `Directory.Packages.props`), and local census — not from running
  Magick.NET/UAssetAPI/gdcov.
- ImageSharp community-key *issuance* for assembly `tat-extract` was not
  applied for (prior receipt + Nocturne #3074 pattern only); direct-override
  vs exact-pin behavior is a spike, not a proven build.
- GitHub API 403 rate-limit hit mid-sweep; Scony/retoc/UAssetAPI numbers
  after the limit come from releases pages + `websearch` caches and may
  lag the API by days. Stars/push dates quoted are as-read 2026-12-11.
- gdUnit4-coverage CI-under-Xvfb claim is from its docs, not a local run;
  `gdcov` binary hash/provenance not yet pinned.

## Evidence index

- `tools/tat-extract/tat-extract.csproj`, `packages.lock.json`
  (`[3.1.12]`, `SkiaSharp [2.88.9]`), `Exporter.cs:17-20,324-375`
- `docs/loop/cycle4_correctness/receipt_imagesharp_options.md` (prior
  census, license text, option matrix — superseded by §1.3 above)
- upstream `TextureEncoder.cs` + `Directory.Packages.props` (webfetch,
  FabianFG/CUE4Parse master)
- `extracted/census.json` (12560/12453/107/45), `docs/loop/dump2/
  missing107.md`, `unparsed86.md`, `docs/reports/
  ue-to-godot-tooling-20261208.md`
- `lefthook.yml:53-78,171-220`, `gdstyle.toml`,
  `docs/loop/cycle4_correctness/gdstyle_report.md`,
  `game/addons/gdUnit4/plugin.cfg` (7.0.0), `game/project.godot` (4.7)
