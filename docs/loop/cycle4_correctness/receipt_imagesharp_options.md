# ImageSharp NU1902/NU1903 — options receipt (01_parsers, read-only)

HEAD `08415d5b`; census on live worktree (pre-existing dirty `tat-extract`
202611→202612 bump + Exporter.cs null-guards preserved, not mine; neither
touches a Conversion call site). No source edited, no build run.

## 1. Census — everything Conversion-shaped lives in `Exporter.cs`

`Program.cs`: **0** `CUE4Parse_Conversion` refs (core-only: file provider,
usmap, compression, versions). `Exporter.cs` (1680 lines): 4 usings
(`:17-20` `CUE4Parse_Conversion`, `.Exporters`, `.Options`, `.Textures`),
76 Conversion-symbol occurrences, **no** direct `SixLabors`/`ImageSharp`
using or type in our code — ImageSharp is reachable only inside the
Conversion assembly (10 `ImageSharp`/`SixLabors` strings in its dll).

| Conversion API | Sites | Exercised feature |
|---|---|---|
| `ExportOptions` + `EMeshFormat/ETextureFormat/…` | `:324-375` ×3 factories | `Gltf2` (meshes), `USD` (anims), `Png` quality 100, `exportHdrTexturesAsHdr` only in `CubemapOpts` |
| `EFileCompressionFormat.None` (UEFormat writer) | `:337,353,374` | anims USD path |
| `ExportSession.RunAsync` + `StaticMeshExporter`/`SkinnedAssetExporter` | `:636,642,650` (`Meshes()`) | static+skeletal → glTF2 (SharpGLTF under the hood) |
| `AnimationExporter` | `:695,699` (`Anims()`) | `UAnimationAsset` → USD |
| `TextureDecoder.Decode` | `:499` (2D), `:1081` (cube) | all texture/cubemap pixel decode |
| `TextureDecoder.DecodeTextureArray` | `:540` | allowlisted `T_stealthball_Array` slices |
| `TextureEncoder.Encode` / `CTexture.Encode` | `:501,545,986,1110` | PNG encode; Radiance `.hdr` when HDR |
| `CTexture` (ctor/`Width`/`Height`/`PixelFormat`/`Data`) | `:778,825,962-1049` | plain decoded-pixel struct; `SliceCubeFace`, `FaceMeanLinear` read raw `Data` only |
| `CTexture.ToSkBitmap()` | `:782` (`FaceMean`) | already SkiaSharp, not ImageSharp |

Core-present (strings-verified in `CUE4Parse.dll` 1.2.2.202612, absent
there: `CTexture`/`TextureDecoder`/`TextureEncoder`/`Export*`/`*Exporter`):
`EPixelFormat`, `PixelFormatUtils`. So the pixel-format metadata the
self-test and cube slicer use survives a Conversion drop; the decode,
encode, mesh and USD writers do not.

## 2. Can core + SkiaSharp replace it?

- **Textures/cubemaps/array/selftest — yes, moderate.** Conversion's decode
  is a wrapper over the already-locked transitive
  `AssetRipper.TextureDecoder 2.6.2` (nuspec: MIT, present in local NuGet
  cache) + core `PlatformData` mip bulk bytes. A local
  `Width/Height/EPixelFormat/Data` struct replaces `CTexture` verbatim
  (`SliceCubeFace`/`FaceMeanLinear` already only touch those fields);
  SkiaSharp (managed assembly stays via the direct
  `SkiaSharp.NativeAssets.Linux.NoDependencies 2.88.9` ref; `FaceMean`
  already proves the Skia bitmap path) encodes PNG. Missing piece:
  a Radiance `.hdr` writer for the 3 authored sky cubes
  (`CubemapOpts`, `exportHdrTexturesAsHdr:true`) — small but byte-sensitive.
- **Meshes → glTF2 — only by reimplementation.** Needs direct SharpGLTF
  pins plus mesh/skin/morph/Nanite-first/socket-Bone export logic that
  today is `StaticMeshExporter`/`SkinnedAssetExporter` internals. Large.
- **Anims → USD — no replacement exists** in core, SkiaSharp or SharpGLTF.
  `make extract` runs `anims`, `make anims` feeds `extracted/anims/usd`
  to Blender (`tools/usd_to_gltf.py` → `anims_manifest.json`,
  audit baseline `anims_glb=995`) and `parse_anim_meta` consumes it in
  `make normalize`. Dropping Conversion kills this leg outright.

## 3. What breaks if Conversion is simply dropped

- **Build:** all 76 sites above fail (Exporter.cs only); `Program.cs` and
  core-only commands (`list/raw/tables/levels/materials/audio/nav/json/
  census/probe`) unaffected.
- **Runtime:** `textures`, `meshes`, `anims`, `cubemaps`,
  `selftest-face-mean` commands gone ⇒ `make extract` (meshes/textures/
  anims/cubemaps stages) and `make anims` cannot run; a re-extract yields
  no new meshes/textures/cubes/anims. Existing extracted/generated trees
  are untouched files, so **no drift until someone re-runs extract** —
  but then normalize inputs (`parse_cubemap`, `parse_anim_meta`,
  materials texture refs, stealthball manifest) go stale/fail.
- **Counts:** the brief's "149+8 per CYCLE_2_STATE" was **not found
  verbatim** in `CYCLE_2_STATE.md`/`audit_baseline.json` (local
  `game/data/generated` = 589 files; baseline pins e.g. `anims_glb=995`,
  `texture_refs=1533`). Treat 149+8 as unverified shorthand; the drift
  surface is every Conversion-fed output above either way. A replacement
  encoder will not byte-match Conversion's PNG/HDR output, so stamping
  changes require `make audit-refresh-stamps REASON=… APPROVED_BY=…`
  (Makefile-enforced) after a reviewed regen — never silent.

## 4. License facts (local packages only, no network)

Both cached `SixLabors.ImageSharp` 3.1.12 and 3.2.0 ship the **identical**
`LICENSE` (`diff` clean): *Six Labors Split License v1.0, June 2022*,
`requireLicenseAcceptance=true` in both nuspecs. Apache-2.0 is granted
when consuming (i) in open-source-licensed software, (ii) **as a
transitive dependency**, (iii) directly by a <1M USD-revenue for-profit,
or (iv) a non-profit/charity; all other cases require the commercial
license via `sixlabors.com/pricing/` (price not in any local file — not
invented here). Two hard facts for option (a): our use **is** transitive
(via Conversion 1.2.2.202611 **and** .202612, both exact-pin
`SixLabors.ImageSharp [3.1.12]` — verified in lockfile + both cached
nuspecs), so the license text alone may already cover a bump, **but the
exact pin blocks resolving 3.2.0 regardless of money spent**. Option (a)
therefore also needs an upstream Conversion release that unpins, or a
fork/direct-override fight with `RestoreLockedMode`.

Advisories in play (`docs/NOTES.md:135-137`): NU1902 ×2 moderate
(GHSA-gwg2-r3hj-4w44, GHSA-wmxv-xphr-5c9g), NU1903 ×4 high
(GHSA-j3p4-wp97-rph4, GHSA-j9gm-c75j-xc9q, GHSA-jjfr-hcj7-qf5w,
GHSA-v76p-62qx-wwq2), all ImageSharp 3.1.12 image-decode CVEs. The
dirty-worktree 202612 bump already clears the separate Bcl.Memory
GHSA-73j8-2gch-69rq; ImageSharp [3.1.12] is unchanged.

## 5. Option matrix

| | (a) SixLabors license → 3.2.0 | (b) Drop Conversion | (c) Documented waiver |
|---|---|---|---|
| Effort | XS code, **blocked**: needs upstream unpin even after purchase; owner must self-determine eligibility category, buy/host commercial key only if outside Apache clauses | Textures M; meshes L (SharpGLTF re-impl); anims **XL/blocked** (no USD writer); full regen review | XS: waiver note (csproj comment + NOTES/FIDELITY_GAPS), pin advisories + expiry/review trigger |
| Security risk | Clears all 6 advisories once unpinned | Clears all 6 (AssetRipper MIT + SkiaSharp remain) | Residual: local-only dev tool decoding own Steam pak assets, never shipped in the Godot binary; warnings already tolerated (15-warning green builds on record) |
| Output-drift risk | Low–moderate: 3.2.0 encoder changes possible; regen + stamp review still required | **High**: replacements won't byte-match; anims/mesh legs lost until reimplemented | **Zero** |
| Failure mode | Paying doesn't unblock; waiting on third party | `make extract`/`anims` broken meanwhile | Audit-visible accepted risk; must not be silent |

**Recommendation: (c) now** — documented waiver with the six GHSA IDs,
the transitive-use Apache clause noted, and a revisit trigger (upstream
Conversion unpins, or extractor ever ships/processes untrusted input).
Pursue (a)'s paperwork only if eligibility falls outside the Apache
clauses; treat (b) as a standalone project (textures-first), not a
dependency tidy-up — its anims/mesh cost is disproportionate to six
tool-only warnings.
