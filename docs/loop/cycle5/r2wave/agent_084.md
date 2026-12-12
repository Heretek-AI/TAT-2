# agent_084 — slice 0x145dc5ae1..0x145ee3733 (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method (waves 1–4 validated, INDEX): `.pdata` RUNTIME_FUNCTION records
(section VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12 B records;
begin/end are RVAs → +0x140000000) parsed with python `struct` → merge
chained chunks (`prev.end == begin`) but **split on prev-byte 0xcc/0xc3**
(agents 020/023 correction) → `af`+`pd`/`pdf`-verify in read-only r2
batches (`timeout 120 r2 -q -e scr.color=0`, no `aaa`, no `-w`, no Ghidra).
`aflj.json` ∩ slice = **0 seeds** (matches SLICES.md). A python
RIP-relative `lea` byte-scan (UTF-8 + UTF-16LE `.rdata` targets) found
2,916 string-lea sites owned by 1,408 merged functions and was used only
to *select* candidates; every string below was r2-`pd`-printed at its lea
site (UTF-16LE caveat per INDEX applies — the ASCII `strings.txt` misses
almost all GeometryScript/Optimus literals here). Sizes are merged
`.pdata` sizes unless marked `r2 af` (r2 `af` overruns noted per row).
`TAT.hpp` grep for `GeometryScriptLibrary_*` / `CopyBonesFromMesh`: **0 hits**
(GeometryScriptingCore/HairStrandsCore/OptimusCore are not in the TAT.hpp
dump) — candidate names below rest solely on in-binary UTF-16LE literals.

## Census

| quantity | value |
|---|---|
| raw `.pdata` begins in slice | **6,061** |
| blind chained-merge | 3,918 |
| **cc/c3-split merged (census used)** | **4,151** (pure prev-byte segmentation gives 4,150; 159 unaligned begins — cold-chunk inflation, see negatives) |
| total merged bytes | 1,114,784 (median 159 B, max 9,654 B) |
| size buckets | <32 B ×174, 32–63 ×1,175, 64–127 ×542, 128–255 ×1,171, 256–511 ×540, 512–1023 ×370, 1024–4095 ×169, ≥4096 ×10 |
| dominant (size, unwind) | **47 B/`0x148c2f424` ×531**, **166 B/`0x148c2ff28` ×499**, 55 B/`0x148c2f424` ×233, 53 B/`0x148c2f424` ×161, **174 B/`0x148c4d758` ×92**, 410 B/`0x148c41544` ×54, **328 B/`0x148c2f454` ×52**, 296 B/`0x148c41544` ×49 (unwind VAs shown with base added) |
| lea string functions | 1,408 of 4,151 (2,916 sites; 24 sites unowned — in unmerged chunks) |
| straddle-in (owner agent_083) | `0x145dc59b0`–`0x145dc5c16` (pd-verified head: cookie `[0x149345ec0]`, same GeometryScript prologue shape; not tabled) |
| straddle-out (hand to agent_085) | `0x145ee3720`–`0x145ee3741` (33 B, `lea rdx,"Connectivity"`, `call 0x140fa3b10` at +0x13 crossing hi; not tabled) |

Slice identity (evidence-backed): front ~0x145dc5c20–0x145df4xxx is
**GeometryScriptingCore** `UGeometryScriptLibrary_Mesh*Functions` static
functions (110 distinct `<Func>_Invalid*` error-code stems from the lea
scan); from ~0x145ddb850 begins the registration-stub belt (47 B lazy
singletons, 55 B enum getters, 174 B UClass registrations) interleaved
with **HairStrandsCore** shader types (328 B fn-quintet statics, 166 B
param-appenders, 296 B TLS-guarded shader registrations), then
**ComputeFramework** (~0x145ec1060) and **OptimusCore** (~0x145ec4660,
graph actions, `NewObject…` CDO helpers). No gameplay class names are
provable; `TAT.hpp` is empty for all three modules.

## Verified table (33 rows, r2 af+pd heads + pd lea sites)

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x145dc5c20 | 1671 | cookie `[0x149345ec0]`; `call 0x141324350`, `[rdi+0x20]` null-walk via `0x141368d90`/`0x141368dc0`, `[rdi+0x88]` list splice; `af` size = merged | — (no lea string in span) | unnamed GeometryScript-region body (same validation prologue as rows below) | low |
| 0x145dc68b0 | 547 | MSVC prologue sub rsp,0x90; `0x141324350` + `[rbx+0x20]`/`0x141368d90`/`0x141368dc0` walk repeated ×3; lea @+0x150 `call 0x14102a740` (FString-from-code) | `ConvertUVIslandsToPolygroups_InvalidInput`, `UGeometryScriptLibrary_MeshPolygroupFunctions`, `ConvertUVIslandsToPolygroups: TargetMesh is Null` | `UGeometryScriptLibrary_MeshPolygroupFunctions::ConvertUVIslandsToPolygroups` | **high** (literal triple) |
| 0x145dc6ae0 | 681 | prologue sub rsp,0xa0; dual `0x141324350` walks ([rbx+0x88] splice); lea @+0x135 + `0x14102a740` | `CopyBonesFromMesh_InvalidSourceMesh`, `UGeometryScriptLibrary_MeshBoneWeightFunctions`, `CopyBonesFromMesh: SourceMesh is Null` (+InvalidTargetMesh second guard) | `::CopyBonesFromMesh` (MeshBoneWeightFunctions) | **high** |
| 0x145dc7310 | 871 | cookie; sub rsp,0x2d0; `[rbx+0x38]=[rbx+0x40]=0` output reset between walks; lea @+0x186 | `CopyMeshToMesh_InvalidFirstInput`, `UGeometryScriptLibrary_MeshDecompositionFunctions`, `CopyMeshToMesh: CopyFromMesh is Null` | `::CopyMeshToMesh` (MeshDecompositionFunctions) | **high** |
| 0x145dc7d70 | 1525 | xmm6–xmm10 saves, sub rsp,0x190; same walk; lea @+0x2d6 + `0x14102a740`; `af` = merged 1525 | `CreateSurfacePath_InvalidInput`, `UGeometryScriptLibrary_MeshGeodesicFunctions`, `CreateSurfacePath: TargetMesh is Null` | `::CreateSurfacePath` (MeshGeodesicFunctions) | **high** |
| 0x145dc8910 | 403 | compact prologue (rbp=rsp, sub 0x60); walk ×2; lea @+0xc6 | `DiscardBonesFromMesh_InvalidTargetMesh`, `UGeometryScriptLibrary_MeshBoneWeightFunctions`, `DiscardBonesFromMesh: TargetMesh is Null` | `::DiscardBonesFromMesh` | **high** |
| 0x145dcaf40 | 631 | sub rsp,0x80; walk then `call 0x141324140` variant; lea @+0x1ab | `GetBoneIndex_InvalidTargetMesh`, `UGeometryScriptLibrary_MeshBoneWeightFunctions`, `GetBoneIndex: TargetMesh is Null` | `::GetBoneIndex` | **high** |
| 0x145dccb00 | 1594 | push rbp…r15, sub rsp,0xf0; walk; five+ lea error sites in span (InvalidMesh/List/List2/EmptyList/MissingMaterials/InvalidTriangles) | `GetMaterialIDsOfTriangles_*`, `UGeometryScriptLibrary_MeshMaterialFunctions`, `…: TargetMesh is Null` etc. | `::GetMaterialIDsOfTriangles` | **high** |
| 0x145dcf7d0 | 1504 | sub rsp,0x90, r12–r15 saves; walk; lea @+0x1c2 (InvalidInput/DuplicateInputs/InvalidStart/InvalidEnd/Failed sites follow) | `GetShortestVertexPath_InvalidInput`, `UGeometryScriptLibrary_MeshGeodesicFunctions`, `GetShortestVertexPath: TargetMesh is Null` | `::GetShortestVertexPath` | **high** |
| 0x145dd1340 | 916 | sub rsp,0xc0; walk; lea @+0x165 `call 0x14102a740` | `GetTrianglesByMaterialID_InvalidInput`, `UGeometryScriptLibrary_MeshMaterialFunctions`, `…: TargetMesh is Null` (+MissingMaterialID/InvalidTriangles) | `::GetTrianglesByMaterialID` | **high** |
| 0x145dd25b0 | 1215 | cookie; sub rsp,0x230; walk; lea @+0x322 | `IsIntersectingMesh_InvalidInput`, `UGeometryScriptLibrary_MeshComparisonFunctions`, `IsIntersectingMesh: TargetMesh is Null` (+InvalidInput2/OtherMesh) | `::IsIntersectingMesh` | **high** |
| 0x145de6940 | 3595 | **different prologue**: rcx/rdx args, `ecx=0x230; call 0x14512d210` (alloc), `[rax+8]=[rax+0xc]=1`, vptr `lea rax,[0x1471575e0]` → `[rbx]`, `call 0x1418d60b0`; error lea @+0xa85 | `ApplyTexelDensityUVScaling_ComputeError`, `UGeometryScriptLibrary_MeshUVFunctions`, `ApplyTexelDensityUVScaling: Error computing result, returning input mesh` | `::ApplyTexelDensityUVScaling` (MeshUVFunctions) | **high** (string); signature differs from walk-family |
| 0x145deaff0 | 3690 | twin of above (same 0x230 alloc, vptr 0x1471575e0, `0x1418d60b0`); lea @+0xae5 | `LayoutMeshUVs_ComputeError`, `UGeometryScriptLibrary_MeshUVFunctions`, `LayoutMeshUVs: Error computing result, returning input mesh` | `::LayoutMeshUVs` (MeshUVFunctions) | **high** |
| 0x145df4aa0 | 1241 (`r2 af`) | true entry `push rbp/r14/r15; sub rsp,0xb0`; array-length compares `[rcx+8]` vs `[rdx+8]` (`cmp`/`je 0x145df4b5a` into next chunk); lea @+0x2b/+0xde via `0x14102a740`, msg via `0x1410340d0`. The cc/c3-split begin `0x145df4b5a` is a **mid-body chunk** of this function, not an entry | `DetermineMeshOcclusion_SourceArrayMismatch`/`_OccludeArrayMismatch`, `UGeometryScriptLibrary_SceneUtilityFunctions`, `DetermineMeshOcclusion: OccludeMeshes and OccludeMeshTransforms arrays must have same length` | `::DetermineMeshOcclusion` (SceneUtilityFunctions) | **high** (string); entry corrected from split artifact |
| 0x145ddb850 | 47 | `sub rsp,0x28`; test global `[0x1496a55d0]`, else `lea rdx,[0x1492fc170]; lea rcx,[0x1496a55d0]; call 0x1413508e0`, return global | — (descriptor ptr, no literal) | lazy-singleton getter (47 B family; callee `0x1413508e0` per INDEX 47 B-callee quintet) | med (shape) |
| 0x145ddbeb0 | 174 | UClass shape: test `[0x1496a4e40]`, build desc on stack (name/package/`Engine`), `call 0x1412243b0` @+0x9d | `GeometryScriptLibrary_VolumeTextureBakeFunctions`, `/Script/GeometryScriptingCore`, `Engine` | UClass registration stub — VolumeTextureBakeFunctions | **high** |
| 0x145ddeae0 | 55 | test `[0x1496a4f08]`; `call 0x145d3b350` → rdx, `lea r8,"GeometryScriptXAtlasOptions"`, `lea rcx,[0x145ddc4f0]`, `call 0x141357390`, store global | `GeometryScriptXAtlasOptions` | enum registration getter (55 B family) | **high** (name+shape) |
| 0x145e56100 | 328 | byte-guard `[0x1496a80cf]` bit2; stores name + **fn-quintet** `0x141118070/0x141117e50/0x1411179e0/0x141117c90/0x141117d40` + `0x1420df620`; `"BASE"`; `call 0x142b3bb40` | `FDrawDebugCardGuidesCS`, `BASE` | shader-type static init (328 B family, INDEX fn-quintet) | **high** (shape+literal) |
| 0x145e2ae20 | 174 | same UClass shape via `0x1412243b0`; super-desc `0x1436fb420` | `GroomAssetImportData`, `/Script/HairStrandsCore`, `Engine` | UClass registration stub — GroomAssetImportData | **high** |
| 0x145e30ae0 | 1116 | cookie; `cmp [0x1495b2428],2` gate; `lock cmpxchg byte [rsi+8],1` / `call 0x140f966d0` spin; `call 0x142b90df0` test → `call 0x142b86490` with name r8 | `ReleaseHairStrandsResourceCommand` (×3 sites), `GraphTask` | `ReleaseHairStrandsResourceCommand::Execute`-shape (graph task release) | med-high |
| 0x145e72980 | 9654* | cookie; sub rsp,0x730, EH try-block head; `cmp [rbx+8],0` gate → `call 0x143c27260`. *`r2 af` overruns to 33,615 (`try.…from`) — merged `.pdata` size trusted, head-only sample | `Hair.Transient.ClusterAABBs`, `Hair.StrandsRest_TangentBuffer`, `Hair.Strands_DebugAttributeBuffer` (lea scan, interior) | unnamed largest HairStrands body | low |
| 0x145e917c0 | 296 | **TLS `0xfa4` shape**: `gs:[0x58]`, `[0x149711fd8]` index, `edx=0xfa4`, cmp `[0x1496aac98]`; slow path `call 0x146e75e6c` lock … `call 0x145e94170`, `call 0x145e9ef80` | `MainCS`, `FHairPatchAttributeCS`, `/Engine/Private/HairStrands/HairStrandsInterpolation.usf` | shader registration (296 B/`0x148c41544` family) — FHairPatchAttributeCS | **high** |
| 0x145eb3b30 | 328 | twin shape of 0x145e56100: guard byte `[0x1496ad0df]`, fn-quintet stores, `0x142b3bb40` call in tail | `FClearVelocityGridCS`, `BASE` (in fuller span) | shader-type static init | **high** |
| 0x145ea6890 | 166 | param-appender: `movsxd rdi,[rdx+8]`, idx+1 store, grow `call 0x140fd5fa0` if `eax>[rdx+0xc]`, writes 0x30-stride entry (name/type/code `0x34f`/`0xa8`) | `RenPointLODBuffer`, `Buffer<uint>` | shader param appender (166 B family, INDEX grow-callee) | **high** (shape) |
| 0x145ec1060 | 670 (merged; `r2 af` 861) | `[rdx+0x68]`/`[rdx+8]` queue checks, vcall `[rax+0x170]`, `call 0x141120070`; assert site @+0xa0 | `This platform requires cooked packages, and shaders were not cooked into this kernel %s.`, `…ComputeFramework\Private\ComputeKernelShared.cpp` | ComputeFramework kernel-shared check (cooked-shader assert) | med |
| 0x145ec1980 | 4250 (merged; `r2 af` 4246) | cookie; trace-scope name lea r9 @+0x3c before `0x142b51630` call; `[0x1496ad400]` depth counter inc/dec | `FComputeGraphTaskWorker::SubmitWork`, `ComputeFrameworkBuffer` | `FComputeGraphTaskWorker::SubmitWork` | **high** (literal at head) |
| 0x145ec32d0 | 323 | TLS `0xfa4` head; interior: singleton `[0x14937e3d0]` null-test → `call 0x140fdae60` lazy-init → `call [rax+0xb8]` (r8b=1) find, cache `[0x1496b0d58]`. **Byte-twin at 0x145ec3bb0** (same 323 B, identical site @+0x136) | — (CVar name via `[0x1496b0d48]`/`[0x146fd9b80]` ptrs, not lea-literal) | TLS-cached CVar-lookup helper (ComputeFramework-adjacent) | med-high |
| 0x145ec4660 | 174 | UClass shape via `0x1412243b0`, global `[0x1496b15f0]`, super-desc `0x145eb6b40` | `OptimusDebugDrawDataProvider`, `/Script/OptimusCore`, `Engine` | UClass registration stub — OptimusDebugDrawDataProvider | **high** |
| 0x145ec9940 | 55 | enum shape: `call 0x145ed36b0` → rdx, `lea rcx,[0x145eee5c0]` (**descriptor in agent_085 range**), `call 0x141357390` | `OptimusNodeGraphAction_AddNode` | enum registration getter (Optimus graph actions) | **high** (name+shape) |
| 0x145ed1540 | 174 | UClass shape via `0x1412243b0`, global `[0x1496b18c0]`, desc `0x1411cda30` | `OptimusParameterBindingProvider`, `/Script/OptimusCore`, `Engine` | UClass registration stub — OptimusParameterBindingProvider | **high** |
| 0x145eda020 | 498 | ctor shape: zero `[rcx+8..0x60]` fields, `lea rax,[0x148556bb0]` → `[rcx]` (vptr), `test rdx,rdx` → `call 0x145f34630`; name via `0x140faff50` @+0x176 | `Remove Node` | Optimus graph-action object init ("Remove Node" action) | med (shape+literal) |
| 0x145ee14a0 | 220 | cookie; `call 0x1412ce820` (outer), null/empty check via `0x14134dbd0`, `call 0x145ecf320`, `0x141349a90`, `0x141365880`, vcall `[rdx+0x10]` | `NewObject with empty name can't be used to create default subobjects (inside of UObject derived class…` | CDO/default-subobject creation helper (Optimus tail belt; 13 same-literal siblings 0x145ee14a0–0x145ee1de0) | med |
| 0x145ee2cf0 | 450 | vcall `[rax+0x90]`; TLS `0xfa4` (`gs:[0x58]`, `[0x149711fd8]`, `[0x1496b1fa8]` cmp); `call 0x145ebe500` (r9d=1); define-name via `0x140fa3b10` @+0x13d | `ENABLE_DEFORMER_CLOTH` | unnamed cloth-deformer shader-define consumer | low-med |

## Shared knowledge (reuse freely)

- **GeometryScript validation-walk shape (verified ×9 heads here):**
  `call 0x141324350` on the mesh arg, then `cmp [reg+0x20],0` → either
  `call 0x141368d90` (arg at `[+0x18]`) or the `[+0x88]` splice +
  `call 0x141368dc0` — the INDEX travel-VM pair `[0x141368d90/dc0]`, here
  guarding FDynamicMesh-style pointers. Error construction is uniform:
  UTF-16LE code string → stack temp → `call 0x14102a740` (FString ctor),
  library-name string likewise, message via `call 0x1410340d0`. Census
  e8-scan: `0x141324350` ×367, `0x141368d90`/`dc0` ×1,323 each,
  `0x14102a740` ×400 slice-wide — the front ~0x145dc5c20–0x145df5xxx block
  is this family. 110 `<Func>_Invalid*` stems exist; tabled 11.
- **UV-family variant:** `ApplyTexelDensityUVScaling`/`LayoutMeshUVs`
  (0x145de6940/0x145deaff0) do **not** walk — they `ecx=0x230;
  call 0x14512d210` (×294 slice-wide), set `[rax+8]=[rax+0xc]=1`, install
  vptr `0x1471575e0`, `call 0x1418d60b0`, and only emit the
  `*_ComputeError` string on the failure tail. Do not assume the walk
  shape for MeshUV rows.
- **CVar in this slice is rare and paired:** singleton `[0x14937e3d0]`
  RIP-hits = exactly 2 sites (0x145ec3326 in 0x145ec32d0, 0x145ec3c06 in
  twin 0x145ec3bb0): TLS-`0xfa4` head → `0x140fdae60` lazy-init →
  find-vcall `[rax+0xb8]` r8b=1 → cache `[0x1496b0d58]`. Matches INDEX
  CVar cluster (agents 011/012/028); the `+0xb8` find-vcall offset is
  the same one agent_052 saw — value-getter offsets vary (`+0x70` there),
  find stays `+0xb8`.
- **Registration belts (all pd-verified here):**
  47 B/`0x148c2f424` ×531 — lazy singleton: test global in `[0x1496a5xxx]`,
  `lea rdx,[0x1492fxxxx]` descriptor, `call 0x1413508e0`, return global.
  55 B/`0x148c2f424` ×233 — enum getter: `call <module-init>` →
  `lea r8,<name>`, `lea rcx,<descriptor-fn>`, `call 0x141357390`
  (×178 slice-wide), store + return. Note 0x145ec9940's descriptor
  `0x145eee5c0` lies in agent_085's slice.
  174 B/`0x148c4d758` ×92 — UClass stub: stack descriptor (name@rdx,
  package@rcx, `Engine`, flags `0x10000000`/8/0x28) → `call 0x1412243b0`
  (×112 slice-wide).
  166 B/`0x148c2ff28` ×499 — shader param appender: idx++ at `[rdx+8]`,
  grow via `0x140fd5fa0` (×616), 0x30-byte entry `{name,type,code,flags}`.
  328 B/`0x148c2f454` ×52 — shader-type static: guard-bit byte in
  `[0x1496a8xxx]` block, fn-quintet stores
  (`0x141118070/0x141117e50/0x1411179e0/0x141117c90/0x141117d40` — r2
  prints the latter four without the leading `1`), `BASE` string,
  `call 0x142b3bb40`.
  296 B/`0x148c41544` ×49 — TLS-`0xfa4` shader registration
  (`gs:[0x58]` + `[0x149711fd8]`, lock `0x146e75e6c`).
- **Other anchors seen:** shared tail `0x146e75dac` ×139 e8-hits (INDEX
  tail, present but not in any tabled head); `__chkstk 0x146e757c0` ×0;
  FName `0x141135e50` ×1; pure-virtual `0x1410b0fb0` ×4; security cookie
  `[0x149345ec0]` in most large bodies (not the CVar singleton).
  Top slice callees (e8 census): `0x140fffa60` ×1530, `0x141368d90/dc0`
  ×1323, `0x140fd5fa0` ×616, `0x141324350` ×367, `0x1413246c0` ×310,
  `0x14512d210` ×294, `0x1413508e0` ×256.
- **Optimus tail belt:** 0x145ee14a0–0x145ee1de0 = 13 same-size
  (220–461 B) functions sharing the `NewObject with empty name…` literal
  via `0x14134dbd0` check — CDO-creation helpers, one per Optimus class
  presumably; only the first was pd-verified.

## Honest negatives

- **Merge-rule caveat (count is an upper bound):** cc/c3-split census
  4,151 vs blind 3,918; 159 merged begins are not 16-byte aligned and
  are mostly cold/epilogue chunks. Proven here: `0x145df4b5a` (split
  begin inside `DetermineMeshOcclusion`, tabled at true entry
  `0x145df4aa0` instead). True function count lies between the bounds;
  tabled rows were each pd-verified at their begins.
- **Size ≠ family warnings from this slice:** 166 B here *is* the INDEX
  param-appender (grow-callee verified), but 410 B ×54
  (`0x148c41544`) and 296 B ×49 share that unwind with different shapes
  (296 B = TLS shader registration, verified; 410 B not sampled — do
  not claim). 47 B ×531 are lazy singletons but their descriptor
  pointers (`0x1492fxxxx`) were not decoded — class identities unknown.
- `af` disagreements kept honest: 0x145ec1060 merged 670 vs `af` 861;
  0x145ec1980 merged 4250 vs `af` 4246; 0x145e72980 merged 9,654 vs
  `af` try-block 33,615 (head-only verification, interior strings from
  lea scan only). Full-`pdf` was not run on the >3,500 B rows.
- Only 33 of 4,151 functions tabled; 1,408 have lea strings (mostly the
  GeometryScript error triples) — the remaining stems
  (`ApplyMeshSolidify`, `AutoGenerateXAtlasMeshUVs`, `WarpMesh…`, etc.)
  are census-listed in the scan but not individually pd-verified.
  No gameplay (`TAT.hpp`) names provable anywhere in slice.
- Straddlers handed off by VA: in `0x145dc59b0` → agent_083; out
  `0x145ee3720` → agent_085. Cross-slice descriptor `0x145eee5c0`
  (referenced by 55 B row 0x145ec9940) belongs to agent_085's range.
