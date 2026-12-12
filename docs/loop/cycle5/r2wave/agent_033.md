# R2 agent_033 — slice 0x1424d768f–0x1425f52e1 (0 aa-seeds)

Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Slice: `agent_033 | 0x1424d768f | 0x1425f52e1 | 0` (SLICES.md). No prior shard mentions this range (grep of `agent_*.md`: none) — nothing reused; INDEX/coordinator knowledge below was confirmed live where cited.

Method (wave-1/2 validated): `.pdata` RUNTIME_FUNCTION records (section VA `0x149713000`, fileoff `0x936d200`, size `0x5d4c00`, 12-byte records) parsed with `struct`: **4,684 nonzero begins in slice → 3,147 functions after chained-chunk merging** (`prev.end==begin`, per INDEX/agent_018 method). Sizes: <0x20: 10; 0x20–0x100: 2,149; 0x100–0x500: 871; ≥0x500: 117. aflj seeds ∩ slice = **0/0** (parsed `aflj.json`: 848 entries, none in range). RIP-relative `lea` scan over all 3,147 bodies (targets resolved in `.rdata` 0x146fa2000/fileoff 0x6fa1400, ASCII + UTF-16LE): **2,181 functions carry a readable lea string**. 20 functions `af`+`pdf`-verified in r2 (below, `timeout 120 r2 -q -e scr.color=0 -c 'af @ A; pdf @ A'`).

**Slice character: pure UE Renderer.** Nanite raster/cull shader-parameter binding machinery, then RDG post-process (Bloom/DOF/GTAO/EyeAdaptation/Tonemap/MotionBlur/Subsurface) pass-thread setup. `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep for `Nanite|FNaniteRaster|Bloom|GTAO|EyeAdaptation|PostProcessTonemap` = **0 hits** — this is Engine/Renderer code, not reflected gameplay types. No gameplay name is claimable here; candidates are the shader/struct names literally embedded as lea strings. Straddlers: incoming `0x1424d7614`–`0x1424d7720` belongs to agent_032 (do not duplicate); outgoing `0x1425f5250` (size 0x15e) crosses 0x1425f52e1 — handed to agent_034.

## Verified table (r2 `af`+`pdf`)

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x1424d7730 | 410 | TLS lazy-guard (`gs:[0x58]`, `edx=0xfa4`, guard `[0x1495328b0]`); builds param struct; iter fn ptr `lea rax,[0x1424fa0a0]` in slice | FRasterParameters; Unknown | FNaniteRaster FRasterParameters registration getter | high |
| 0x1424d78d0 | 410 | twin of 7730 | FRasterizePassParameters; Unknown | FRasterizePassParameters getter | high |
| 0x1424d7a70 | 410 | twin of 7730 | FVirtualTargetParameters; Unknown | FVirtualTargetParameters getter | high |
| 0x1424d7720 | 10 | `call 0x140fffa60; jmp 0x1424d75cc` (out-of-slice tail) | — | thunk into agent_032 body (straddler tail) | med |
| 0x1424d7c10 | 3374 | full prologue `push rbp/r14/r15; lea rbp,[r11-0x188]; sub rsp,0x270`; RDG buffer alloc loop (`and rdi,0xffff…f0`, grow via `call 0x1410ed920`) | Shadow.CellDraws; Nanite.InstanceHierarhcy.* (sic) | Nanite instance-hierarchy RDG pass setup | med |
| 0x1424d8940 | 511 | prologue `mov rbp,rsp; sub rsp,0x80`; `[rcx+0x90/0x92]` flag reads, view fields `[rdi+8/0x10/0x18]` | CombinedCustomDepth; CombinedCustomStencil | custom-depth/stencil pass setup | med |
| 0x1424d9430 | 4667 | `mov rax,rsp` prologue, xmm6 save; calls `0x142743590`, `0x14278e240`, `0x142b6b4a0` | r.DisableDistortion; FPostProcessMaterialNode; r.Mobile.AmbientOcclusionTechnique | post-process material node dispatch | med |
| 0x1424dc5e0 | 5880 | `sub rsp,0x250`, TLS guard `[0x149533f30]`; `test [rcx+0xf0],0x8000`; calls `0x142743590`, `0x142748780` | r.DFShadowQuality | distance-field shadow quality pass | med |
| 0x1424e4830 | 328 | `push rbx; sub rsp,0x20`; one-time init (`or al,2` on `[0x149537f4f]`), stores name `"ClearSplitQueueCS" @0x1473a6cc8`, fn ptrs `0x141118070/0x141117e50/0x1411179e0/0x141117c90/0x141117d40/0x1420df620`, `"BASE" @0x147305d58`, `call 0x142b3bb40` | ClearSplitQueueCS; BASE | **`FClearSplitQueueCS` global shader-parameter struct init** | high |
| 0x1424e91d0 | 405 | `imul rsi,rax,0x3c` index into `[0x14959d230]`; TLS guards `[0x149535620]/[0x149535628]`; `mov rsi,[0x149532d88]`; `call 0x14100b3a0` | r.AllowGlobalClipPlane | view clip-plane flag query | med |
| 0x1424e9370 | 159 | builds 0x152f-kind param entry: `movsxd rdi,[rdx+8]`; lea `"VisiblePatchesArgsUAV" @0x1473a74f8`, `"RWBuffer<uint>" @0x147307650`; grow via `call 0x140fd5fa0`; writes entry at `[rbx]` | VisiblePatchesArgsUAV; RWBuffer<uint> | Nanite shader-param entry appender (VisiblePatchesArgsUAV) | high |
| 0x1424f3050 | 583 | TLS guard `[0x1495357d0]`; lea `"FInstanceWorkGroupParameters" @0x1473a4a80`, `"InstanceWorkGroupParameters" @0x1473a5788`; kind word `0x346`, key `0xb0` | FInstanceWorkGroupParameters; Unknown | FInstanceWorkGroupParameters registration | high |
| 0x1424f8510 | 587 | TLS guard `[0x1494d7100]`, base `lea rbp,[0x1494d7080]`; lea `"ShaderPrintStruct" @0x1473a3db0`, `"ShaderPrint::FShaderParameters" @0x14730e250`; kind `0xfb` | ShaderPrintStruct; ShaderPrint::FShaderParameters | FShaderPrint registration | high |
| 0x1424fb5c0 | 796 | buffer desc `{0x10109,4,8}`; lea `"NaniteRayTracing.AuxiliaryDataBuffer" @0x1473ac5d0`; `call 0x142b59630`; refcount dec `lock xadd [rcx+8],-1` | NaniteRayTracing.AuxiliaryDataBuffer (& Staging/MeshDataReadback siblings) | Nanite ray-tracing RDG buffer create | high |
| 0x1424fc290 | 1162 | `mov rax,rsp`; vcall `[rax+0x40]`; `call 0x143e47520`; vcall `[rax+0x808]` | FTickSkinningSceneExtension; GraphTask | skinning scene-extension tick | med |
| 0x1425b9310 | 9315 | `lea rbp,[rsp-0x168]; sub rsp,0x268`; reads `[rdx+0x26f0/0xde20/0x20ac]` view/post fields | Bloom.FFT.OriginalKernel; Bloom.FFT.KernelCenterCoord; Debug.Bloom.Survey; Bloom.FFT.MaxScatterDispersion; Bloom.FFT.KernelCenterEnergy | Bloom FFT survey pass | med-high |
| 0x1425bbe90 | 7010 | `lea rbp,[rax-0x2f8]; sub rsp,0x3d0`; xmm8–xmm12 saves; TLS guard `[0x149545ee8]` | HorizonSearchIntegralTexture; r.GTAO.* (ThicknessBlend, FalloffStartRatio, FalloffEnd, NumAngles) | GTAO horizon-search pass | med-high |
| 0x1425c1d60 | 583 | TLS guard `[0x149546bc0]`; lea `"FACESTonemapShaderParameters" @0x1473c6378`, `"ACESTonemapParameters" @0x1473c65b0`; kind `0x7d`, key `0x80` | FACESTonemapShaderParameters; ACESTonemapParameters; Unknown | FACESTonemap registration | high |
| 0x1425d5470 | 387 | `cmp edi,[r14+0x10]` lazy index; `__FILE__` `C:\jenkins\tat-release\Engine\Source\Runtime\Renderer\Private\PostProcess\PostProcessTonemap.cpp` @0x1473d1e10; `"FOutputLuminance" @0x1473d1ed8`; calls `0x142b68e70`, `0x142b59520`, `0x140fffa60` | FOutputLuminance; PostProcessTonemap.cpp | FOutputLuminance buffer (PostProcessTonemap.cpp) | high |
| 0x1425e59a0 | 6022 | `lea rbp,[r11-0x368]; sub rsp,0x460`; clamps `[rax+4]` to [1,2] | MotionBlur.TileOffsets; .TileCounters; .FilterDispatchParameters; .SceneColor; .SceneColor.HalfRes | MotionBlur tiled gather pass | med |
| 0x1425ea950 | 10146 | `lea rbp,[rax-0x4c8]; sub rsp,0x590`; `[r8+0x188]`, `[rdx+0x26e0/0x26e8]`; `call 0x142603860` | Subsurface.QualityHistoryTexture; .SetupTexture; .ProfileIdTexture; .TileCountBuffer; .TileIndirectDispatchBuffer | Subsurface scattering setup pass | med |
| 0x1425ed100 | 7494 | `lea rbp,[rax-0x568]; sub rsp,0x630`; xmm6–xmm12 saves; DefaultEyeAdaptationBuffer init | DefaultEyeAdaptationBuffer; Tonemap; FilmGrain.OriginalTexture; FilmGrain.TextureConstants; PostProcessTonemap.cpp | tonemap/film-grain composite pass thread | med |

## Aggregate census (lea-scan over all merged bodies; not individually pdf-verified)

- **182** one-time-init statics storing `"BASE"` (~0x148 size each: `FClearSplitQueueCS`-family, e.g. `FCalculateClusterStatsCS`, `FEmitShadowMapPS`, `FHWRasterizeMS/PS/VS`, `FInitArgs_CS`, `FInstanceCull_CS`, `FNodeAndClusterCull_CS`, `FRasterBin*_CS`, `FMobile*` … `FBloom*`/`FGTAO*` in 0x1425xxxx). Verified pattern at 0x1424e4830 above.
- **1,171** size-`0xa6` param-field accessors (name + type pairs: `View`/`FViewUniformShaderParameters` (42×), `RenderTargets` (37×), `Texture2D` (103×), `ByteAddressBuffer`, `RWBuffer<uint>`, …) and **124** size-`0x9f` variants.
- **108** size-`0x19a` `"FParameters" | "Unknown"` registration getters (twin of the 7730 cluster) and **12** size-`0x247` struct registrations (e.g. `FInstanceWorkGroupParameters`, `FACESTonemapShaderParameters`, `FColorRemapParameters`, `FHZBParameters`, `FMobileSSAOShaderParameters`).
- **128** functions lea-reference a `/Engine/Private/*.usf` path (PathTracingSpatialTemporalDenoising ×13, PathTracingMaterialHitShader ×8, PostProcessAmbientOcclusionMobile ×7, NaniteStreamOut ×6, PostProcessEyeAdaptation ×5, OITSorting ×4, NaniteShadeBinning ×3, PostProcessBloom ×2, …).
- **64** functions lea-reference an `r.*` CVar-style string; **107** reference MotionBlur/Bloom/DOF/GTAO/EyeAdaptation/Tonemap/FilmGrain/Subsurface resources.
- Neighbor handoff: `0x1424e20a0` (0x8f5, TileInfoBuffer / r.Forward.LightGridPixelSize) byte-scan only — not pdf-verified, med-low.

## Shared knowledge (reuse freely)

- **Nanite/RDG shader-param registration idiom** (this slice's dominant shape): TLS lazy-init guard `gs:[0x58]` + `mov edx,0xfa4` + `cmp [guard],eax`; param entry = `{name@0x1473axxxx, type@+8, kind word, 0x15 key, 1, 1}` appended via grow-call `0x140fd5fa0`; iter-fn ptrs stored into a `.data` struct at `0x14953xxxx`. Reusable anchor: type-name leas live in `.rdata` `0x14730xxxx–0x1473dxxxx` (`RWBuffer<uint>` @0x147307650, `ShaderPrint::FShaderParameters` @0x14730e250).
- **FRasterParameters getter cluster** at `0x1424d7730/0x1424d78d0/0x1424d7a70` (all size 0x19a): lazy TLS guard, iter-fn `lea rax,[0x1424fa0a0]` (in agent_034's range), struct base `0x149532830`. Same shape recurs 108× across the slice.
- **CVar singleton reuse (INDEX):** `[0x14937e3d0]` CVar registry / shared tail `0x146e75dac` seen again at 0x1424d7773 (`call 0x146e75dac` in the 7730 getter) — corroborates agents 011/012.
- **Size fingerprints:** `0x148` = BASE global-shader init; `0xa6`/`0x9f` = uniform-param field accessor; `0x247`/`0x24b` = `FParameters` struct registration; `0x19a` = lazy `"FParameters"|"Unknown"` getter.
- Build-machine path leak in slice: `C:\jenkins\tat-release\Engine\Source\Runtime\Renderer\Private\PostProcess\PostProcessTonemap.cpp` (0x1425d5470, 0x1425ed100).

## Honest negatives

- No gameplay (`TAT.hpp`) names provable in this slice (grep count 0); every candidate above is an Engine/Renderer shader or RDG name taken verbatim from a lea string.
- 966 of 3,147 merged functions have no readable lea string; they remain unnamed (Nanite cull/raster compute glue, RDG setup helpers).
- One incoming straddler (`0x1424d7614`) and one outgoing (`0x1425f5250`) are not tabled here — owned by agents 032/034 respectively.
- Only 20 functions were individually `af`+`pdf`-verified; the 2,181-string census and family counts are byte-scan lea results, stated as such.
