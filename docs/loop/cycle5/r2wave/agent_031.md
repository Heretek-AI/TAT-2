# R2 agent_031 — slice [0x14229bdeb, 0x1423b9a3d)

Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Method: `.pdata` RUNTIME_FUNCTION enumeration (VA 0x149713000, fileoff 0x936d200,
size 0x5d4c00, 12-byte records) → chained-chunk merge (`prev.end == begin`)
→ `r2 af` + `pd 40`/`pd 60`/`pdf` verification (read-only, `timeout 120 r2 -q -e scr.color=0`,
no `-w`, no Ghidra, no `aaa`). 0 `aa` seeds in slice (aflj.json ∩ slice = ∅),
so the `.pdata` census is the sole boundary source here.

## Census (this slice)

| Metric | Count |
|---|---|
| Raw nonzero `.pdata` begins in slice | 4,650 |
| Merged functions (begins in slice, after chain-merge) | **3,189** |
| Chained chunks merged away | 1,461 |
| `aa` seeds in slice | 0 |
| Merged size: min / median / max / mean | 0x10 / 0xA6 / 0x79B7 / ~353 B |
| Size buckets | ≤0x20: 25 · ≤0x80: 311 · ≤0x200: 2,536 · >0x200: 317 |

Most-common merged sizes (the slice is overwhelmingly generated registration code):

| Size | Count | Class (verified below) |
|---|---|---|
| 0xA6 | 1,227 | shader-param descriptor-append stubs |
| 0xA9 | 261 | same, variant with pre-call filling entry field |
| 0x19A | 149 | TLS-guarded static-init / callback helpers |
| 0x148 | 137 | lazy shader-type registration (dense runs, e.g. 0x1422ca770…, 0x142348140…, 0x142397ce0…) |
| 0x128 | 130 | get-or-init singleton + shader descriptor builders (calls 0x148 + 0x19A helpers) |
| 0x74 | 125 | alloc-0xE0 + ctor + init wrappers |
| 0x9F | 113 | descriptor-append variant (different flag word) |
| 0xA2 | 68 | descriptor-append variant (struct-size / callback-call variant) |
| 0x141 | 34 | unnamed helpers sharing callees 0x1410ed920 / 0x1420b9dc0 / 0x142b681c0 |
| 0x10 | 10 | zero-extending thunk wrappers (dense run 0x1422a9480…) |

`tools/ue4ss/output/CXXHeaderDump/TAT.hpp`: **0 hits** for `Lumen`, `ShaderParameter`,
`AllocateBottomLevelGrid`, `FDeferredLightPS`, `CardTileAllocator` — this slice is
engine rendering code (Lumen / ray-tracing / heterogeneous volumes), no gameplay names provable.

## Candidates verified in r2 (all strings quoted are in-bounds `.rdata` lea targets)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x14234e100 | 0x79B7 | huge frame (0x1870, `call 0x146e757c0` chkstk-style), cookie `[0x149345ec0]`, switch `cmp ebx,4`, calls 0x1423453c0 (in-slice); pd400 | `Lumen.RadianceCache.DepthProbeAtlasTexture`, `…FinalIrradianceAtlas`, `…ProbeOcclusionAtlas` | (unnamed) Lumen RadianceCache RDG texture creation | Low |
| 0x142390e90 | 0x4DF6 | frame 0x5C8, cookie, calls 0x142848260/0x1427872d0; pd400 | `Lumen.ReSTIRGather.DownsampledSceneDepth`, `…DownsampledWorldNormal` | (unnamed) Lumen ReSTIR gather RDG pass | Low |
| 0x1422ac490 | 0x365F | frame 0x570, cookie; pd400. Owns data xrefs to the 0x10 thunks below | `InstanceCulling.DrawCommandCompactionData`, `InstanceCulling.Compaction.TempInstanceIdsBuffer` | (unnamed) instance-culling compaction pass | Low |
| 0x14239da70 | 0x281E | frame, cookie; pd400 found **no** lea strings | — | (unnamed) large render helper | Low |
| 0x1422c5d70 | 0x27AA | cookie `[0x149345ec0]`, `[0x149505570]` globals; pd400 | `HeterogeneousVolume.RenderDebugData`, `…VolumetricShadowLinkedListAllocatorBuffer`, `…VolumetricShadowLinkedListBuffer` | (unnamed) heterogeneous-volume shadow pass | Low |
| 0x142376ea0 | 0x2789 | frame 0x490, cookie; string at +0x9F | `Lumen.Radiosity.CardTileAllocator`, `Lumen.Radiosity.CardTiles` | (unnamed) Lumen radiosity card-tile pass | Low |
| 0x1422f4dd0 | 0x2779 | cookie, calls 0x1422ecec0/0x142304880…; pd400 no strings | — | (unnamed) large render helper | Low |
| 0x1422f02d0 | 0x215F | globals `[0x149197568]`, `[0x1491a3a1c]`; pd400 | `ShadowMaskTexture`, `ShadowMaskSubPixelTexture`, `RayTracingOcclusion`, `RayTracingOcclusionDistance` | (unnamed) shadow-mask / RT-occlusion texture creation | Low |
| 0x14229c010 | 0x42A | aligned-array grow loop (`add 7; and ~7`), converts `[rax+0x26e0..0x26ec]` ints→floats, grow via `call 0x1410ed920` | — | (unnamed) float-vector grow/convert helper | Low |
| 0x1422b8e40 | 0x19A | TLS guard: `gs:[0x58]`, idx `[0x149711fd8]`, cmp `[0x149505030]`; calls `0x146e75dac/e00/e6c`; walks callback fn ptr `lea rax,[0x1422d3940]` | — | MSVC thread-safe static-init guard + callback walk | Med |
| 0x1422b8960 | 0x19A | same TLS-guard shape, globals `[0x149507e90]/[0x149507f10]` | — | same class (static-init guard) | Med |
| 0x1422b8b00 | 0x19A | TLS guard + `pdf`; calls 0x142ba57f0 | `FParameters`, `Unknown` | static-init guard returning a parameters descriptor | Med |
| 0x1422b5660 | 0x128 | get-or-init singleton `[0x1495060f0]`: calls 0x1422b8b00 (0x19A) then 0x1422ca770 (0x148 below), builds descriptor | `AllocateBottomLevelGrid`, `FAllocateBottomLevelGrid`, `/Engine/Private/HeterogeneousVolumes/HeterogeneousVolumesVoxelG…` (r2-truncated) | shader-type descriptor builder: AllocateBottomLevelGrid | Med |
| 0x1422b5790 | 0x128 | same shape, calls 0x1422ca8c0 | `AllocateSparseVoxels`, `FAllocateSparseVoxels`, `/Engine/Private/HeterogeneousVolumes/HeterogeneousVolumesSparse…` | shader-type descriptor builder: AllocateSparseVoxels | Med |
| 0x1422d02d0 | 0xA6 | descriptor-append: builds 48-byte entry {name, type=`StructuredBuffer<uint4>`, 0x1B3, 0x1C0, flags…} on stack, appends to `{base@0,count@8,cap@0xC}`, grow `call 0x140fd5fa0`, returns `lea rax,[0x1422d0380]` (next stub) | `IndirectionBuffer`, `StructuredBuffer<uint4>` | shader-param descriptor append: IndirectionBuffer | High (structure) |
| 0x1422d31c0 | 0xA6 | same append shape; constants 0x2D1 / word 2; returns `lea rax,[0x1422d2b90]` | `bSampleAtVertices` | shader-param descriptor append: bSampleAtVertices | High (structure) |
| 0x1422dc220 | 0xA6 | same append shape | `BottomLevelGridBufferSize` | shader-param descriptor append | High (structure) |
| 0x142313400 | 0x9F | same append shape, word 4, qword 3; returns default stub `0x140f815c0` | `IndirectLightingCachePrimitiveAdd` | shader-param descriptor append | High (structure) |
| 0x14235cc20 | 0xA6 | same append shape | `ObjectBoundingGeometryIndexCount` | shader-param descriptor append | High (structure) |
| 0x142365810 | 0xA6 | same append shape | `NumFramesToKeepCachedProbes` | shader-param descriptor append | High (structure) |
| 0x1423a8c30 | 0xA6 | same append shape | `RWTraceRadianceTexture`, `RWTexture2D<float3>` | shader-param descriptor append | High (structure) |
| 0x14231c680 | 0xA2 | append variant: name=`PS`, type=`FDeferredLightPS::FParameters`, size const 0xA78, pre-call `0x142301820` result stored in entry | `PS`, `FDeferredLightPS::FParameters` | shader-param **struct** descriptor append: FDeferredLightPS::FParameters | Med |
| 0x1422d41a0 | 0xA9 | append variant with pre-call `0x1421bdfa0`; returns `lea rax,[0x1422d3bf0]` | `SceneTextures`, `FSceneTextureParameters` | shader-param struct descriptor append: SceneTextures | Med |
| 0x1422d4250 | 0xA9 | append variant, pre-call `0x1420db650` | `Substrate`, `FSubstrateGlobalUniformParameters` | shader-param struct descriptor append: Substrate | Med |
| 0x142349a30 | 0x148 | lazy-init: guard byte `[0x14951339f]` test 2, stores name + fn ptrs (0x141118070, 0x141117e50, …, default stub 0x140f815c0) into global struct @0x149513340, `call 0x142b3bb40` | `FFixupBordersAndGenerateMipsCS`, `BASE` | shader-type static registration: FFixupBordersAndGenerateMipsCS | Med |
| 0x142399db0 | 0x148 | same lazy-init shape | `FReflectionCompactTracesCS`, `BASE` | shader-type static registration: FReflectionCompactTracesCS | Med |
| 0x1422ca770 | 0x148 | same lazy-init shape, globals @0x149506088… | `FAllocateBottomLevelGrid`, `BASE` | shader-type static registration: FAllocateBottomLevelGrid | Med |
| 0x142348140 | 0x148 | same lazy-init shape, globals @0x149511c78… | `FAllocateProbeTracesCS`, `BASE` | shader-type static registration: FAllocateProbeTracesCS | Med |
| 0x1422a9480 | 0x10 | `sub rsp,0x28; call 0x14229b100; mov eax,eax; ret` — zero-extending thunk; data-xref'd from 0x1422ac490 @0x1422ace73 | — | zero-extend thunk → 0x14229b100 (agent_030 slice) | High |
| 0x1422a94b0 | 0x10 | same thunk shape → `call 0x14229b490` | — | zero-extend thunk → 0x14229b490 | High |
| 0x1422a94e0 | 0x10 | same thunk shape → `call 0x14229b820` | — | zero-extend thunk → 0x14229b820 | High |
| 0x1422aab00 | 0x74 | `mov ecx,0xE0; call 0x14512d210` (alloc), null→ret, `call 0x142b15f30` (ctor), `call 0x1422b8ca0` (in-slice 0x19A helper), `call 0x142baa590` (init) | — | alloc+ctor+init wrapper (0xE0 object) | Med |
| 0x142332a20 | 0x141 | calls 0x1410ed920, 0x1420b9dc0, 0x1423211c0, 0x142b681c0, 0x146e75820; no strings in pdf range | — | (unnamed) helper, shared callee set with 0x142332240 | Low |
| 0x1423b99c0 | 0x149 | **STRADDLER-OUT**: begins in slice, ends 0x1423b9b09 (agent_032). Allocates via `call 0x140fa9f10(0x20)`, stores vtbl ptrs `[0x146fdb068]`/`[0x147385748]`, calls CVar-cluster 0x140fa7de0 / 0x140fabde0; crosses HI at 0x1423b9a3e (`call [rax+0x30]`) | — | handed off: table head here, tail → agent_032 | Med |

Rows tabled: **35** (plus inbound straddler below).

## Straddlers

- **Inbound** (agent_030 owns): `0x14229ba80–0x14229c00d` crosses LO `0x14229bdeb`. Not tabled here.
- **Outbound**: `0x1423b99c0–0x1423b9b09` begins in this slice, crosses HI `0x1423b9a3d`
  into agent_032. Head tabled above; agent_032 owns the tail from 0x1423b9a3d.
  Do not duplicate.

## Shared knowledge (reusable by other agents)

- **Descriptor-append stub family (dominant in this slice, ~1,669 funcs of sizes
  0xA6/0xA9/0x9F/0xA2)**: signature `rdx → {ptr@+0, count@+8 (int32), cap@+0xC}`;
  builds a 48-byte entry on the stack `{char* name@+0x20, char* type@+0x28,
  int64 hash/size@+0x30, uint16 flags@+0x38, int32 1@+0x3C, int64 1@+0x40,
  int64 result@+0x48}`, optionally pre-filled by a call (0xA9/0xA2 variants),
  increments count, grows via **`0x140fd5fa0`** when `count > cap`, stores the
  entry with three `movups`, then **returns `lea rax` of the next stub**
  (chain) or the default stub `0x140f815c0` (`xor eax,eax; ret` — verified
  bytes `33 c0 c3 cc…`). Strings are `.rdata` VAs 0x14730xxxx–0x14737xxxx.
  Same grow helper `0x140fd5fa0` seen in agent_011/012 territory — reuse.
- **0x148 lazy shader-type registration**: guard byte `test al,2` on a per-type
  global (e.g. `[0x14951339f]`), then stores `{type-name string, several fn ptrs,
  default stub 0x140f815c0, "BASE"}` into a global struct and calls a registrar
  (e.g. 0x142b3bb40). Dense consecutive runs imply one run per shader family.
- **0x128 → 0x148 + 0x19A composition**: the 0x128 get-or-init-singleton builders
  call BOTH a 0x19A TLS-guard helper and the matching 0x148 registration, then
  build a descriptor containing the shader's `.usf` path
  (`/Engine/Private/HeterogeneousVolumes/…`). If you find a 0x128, its two
  callees name the shader.
- **TLS-guard helpers (0x19A/0x128)**: `mov ecx,[0x149711fd8]` (TLS index),
  `gs:[0x58]` walk, compare against per-instance guard dword, call the MSVC
  thread-init trio **`0x146e75dac` / `0x146e75e00` / `0x146e75e6c`** — note
  INDEX records `0x146e75dac` as the CVar "shared tail"; in this slice it is
  clearly the `_Init_thread_header/footer` family helper, reused by both uses.
- **0x74 alloc wrappers**: `call 0x14512d210` with size in ecx = operator-new-like
  allocator (also used at 0x1422aab00); null-check → return null.
- **Cookie global** `[0x149345ec0]` (`xor rax,rsp; mov [frame],rax`) appears in
  every large function here — MSVC stack cookie, not a singleton.
- **Grow/memcpy helper `0x1410ed920`** and **`0x1420b9dc0` / `0x142b681c0` /
  `0x146e75820`** recur in the 0x141 unnamed helpers and 0x42A float-vector helper.
- **0x10 zero-extend thunks** (`mov eax,eax` after call) at 0x1422a9480… are
  data-referenced (function-pointer table) from the large function 0x1422ac490,
  and forward into agent_030's slice (0x14229b100/490/820) — thunk targets are
  the neighbor's rows, not mine.
- No CVar-singleton `[0x14937e3d0]` or FName callee `0x141135e50` references were
  seen in any sampled function here; the CVar-cluster calls (0x140fa7de0 etc.)
  appear only in the outbound straddler 0x1423b99c0.

## Honest negatives

- No gameplay (`TAT.hpp`) names provable in this slice (grep = 0 hits); all
  candidates above are engine-shader descriptive names, not symbols.
- Large functions 0x14239da70 and 0x1422f4dd0 yielded **no** `.rdata` lea strings
  in the first 400 instructions — left unnamed rather than guessed.
- Size classes 0x1EB (28 funcs) and others below the top-10 were not sampled;
  only the classes in the table are claimed.
- `pd` output past a function's `.pdata` end bleeds into the next function;
  all strings above were re-filtered to in-bounds instruction addresses.
  (E.g. `IndirectLightingCachePrimitiveScale` seen after 0x142313400 belongs
  to the *next* function and is **not** claimed for 0x142313400.)
- The `/Engine/Private/HeterogeneousVolumes/…` paths are r2-display-truncated;
  quoted exactly as shown, not completed.
- Not verified: semantics of the 48-byte descriptor entry fields beyond the
  stack layout observed; the registrar callee of each 0x148 (only 0x142349a30's
  `call 0x142b3bb40` was inspected).
