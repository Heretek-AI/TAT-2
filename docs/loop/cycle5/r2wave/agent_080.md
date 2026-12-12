# agent_080 — slice 0x14594e999..0x145a6c5eb (wave 5, final)

Binary (READ-ONLY): "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method (waves 1–4 validated, per INDEX): `.pdata` enumerate (section VA
0x149713000, fileoff 0x936d200, size 0x5d4c00, 12-byte RVA records;
VA = 0x140000000+RVA) via python `struct`, merge chained chunks
(`prev.end == begin`) splitting when the byte before the begin is
0xcc/0xc3, then r2 `af`+`pd` verify (`timeout 120 r2 -q -e scr.color=0 -c 'aa; …'`).
**0 aa-seeds in slice** (aflj.json parsed: 848 entries, ∩ slice = ∅).
A python RIP-relative `lea` byte-scan (UTF-8 + UTF-16LE `.rdata` targets)
was used only to *select* candidates; every string claimed r2-verified
below was printed inline by r2 `pd` at its lea site. Strings flagged
"byte-scan only" were **not** individually r2-printed. Sizes are
split-merged `.pdata` sizes (r2 `af` sometimes reports a few bytes less
when it stops at a chunk boundary — e.g. 0x14594f130).

Reuse-checked at start: INDEX.md in full, SLICES.md row
(`agent_080 | 0x14594e999 | 0x145a6c5eb | 0`), R2_ANCHORS.md, and
agent_078/agent_079 shards. **Straddler-in owned here:**
`0x14594e720` (698 B, ends 0x14594e9da), handed off by agent_079 —
tabled as row 1. INDEX anchors **seen in verified heads:** 47 B callee
`0x141350320`, 174 B tail `0x1412243b0`, 55 B finalizers `0x141357390`
*and* `0x1413572c0`, pure-virtual ensure `0x1410b0fb0`. **Not seen:**
CVar singleton `[0x14937e3d0]`/vcalls, `__chkstk 0x146e757c0`, FName
callee `0x141135e50`, shared tail `0x146e75dac`, fn-quintet, TLS `0xfa4`,
CPUID shape (absence elsewhere in the slice is not proven).

## Census

- Raw `.pdata` begins in slice: **5,090** (509,492 nonzero begins total)
- Blind-merged (prev.end==begin): 2,776 functions
- **cc/c3-split merged: 3,020 functions** (105 begins not 16-byte aligned)
- Total merged bytes: 1,126,326. Size histogram: <32 B ×99, 32–63 ×739,
  64–127 ×471, 128–255 ×748, 256–511 ×422, 512–1k ×272, 1k–4k ×253, >4k ×16
- Dominant sizes: **47 B ×350, 174 B ×132, 55 B ×85, 167 B ×52, 88 B ×48**,
  39 B ×33, 53 B ×32, 140 B ×24. Dominant unwinds: `0x148c2f424` ×506,
  `0x148c2f454` ×389, `0x148c2f45c` ×271, `0x148c4d758` ×178 (note: 178 > the
  132 size-174 count — key on shape+callee, never size/unwind alone)
- Largest: 0x14598eb80 (7,832 B), 0x145a53fb0 (7,485 B), 0x145982270 (7,217 B)
- Straddle-out (hand to agent_081, **not** tabled): merged chain
  `0x145a6c430` (1,343 B: chunks 0x145a6c430/45a/494/59f, prev-bytes
  0x03/0xd8/0x01 — not cc/c3, so chained) ends 0x145a6c96f, crossing hi
  0x145a6c5eb. Owner agent_081; neighbors do not re-table.

## Family identification (evidence-backed)

Six stacked blocks, no TAT gameplay code: (1) **xatlas/GeometryProcessing
continuation** head `0x14594e720–0x14595c2a0` (agent_079's block; zero
string `lea` refs in the head range by byte-scan until 0x14595c688);
(2) **MeshSimpleShapeApproximation level-set** at 0x14595c2a0;
(3) a **sparse-matrix solver** region `0x145968d70–0x1459acab0` (*"THE MATRIX
IS STRUCTURALLY SINGULAR … ZERO COLUMN AT "*, `COPY_TO_UCOL()` /
`COLUMN_BMOD()` / `COLUMN_DFS()` memory-expansion errors, `Post-setup
solve time`, `ParallelFor Task` ×~54 deduped byte-scan hits) — the error
strings name UMFPACK-style symbolic/numeric-factorization subroutines
verbatim, library identity beyond that is **not** claimed;
(4) UE **InteractiveToolsFramework** (`/Script/InteractiveToolsFramework`
@0x1483c0230) registration run + Gizmo/InputRouter/ToolManager bodies
`0x1459acb20–0x145a0b130…`; (5) **GeometryFramework DynamicMesh**
(`FDynamicMeshSceneProxy*` graph tasks, `UDynamicMesh` paste,
`r.DistanceFields.*` queries); (6) **DataflowEnginePlugin** nodes
(`FloatOverrideDataflowNode`, `GetSkeletalMeshDataflowNode`, …,
`DataflowCollectionAddScalarVertexPropertyNode`), a small
**TextureUtilitiesCommon** block, and **ModelingOperators**
(`RecomputeUVsToolProperties`, enums, `RecomputeUVsOp` bodies) at the
tail `0x145a41c40–0x145a6c5eb`. `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`
grep = **0 hits** for all 21 checked literal strings (InteractiveToolsFramework,
GizmoLocalVec2ParameterSource, UInteractiveGizmoManager, UClickDragTool,
UBaseBrushTool, UToolTarget, MeshSimpleShapeApproximation,
Generate_LevelSets_Failed, DynamicMeshPasteFailed, r.DistanceFields,
FloatOverrideDataflowNode, DataflowCollectionAddScalarVertexProperty,
TextureImportUserSettings, RecomputeUVsOp, RecomputeUVsToolProperties,
Warning_TextureSizeTooLargeOrInvalid, Post-setup solve time,
THE MATRIX IS STRUCTURALLY SINGULAR, FDynamicMeshSceneProxyFastUpdateAllIndexBuffers,
UGizmoElementBase, UToolTargetFactory). Candidate names are anchored to
in-binary strings/shapes only.

## Verified table (r2 af+pd heads, 37 rows)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x14594e720 | 698 | **straddler-in (agent_079 hand-off)**, single `.pdata` record, unwind 0x1490084bc; pushes rbp/rsi/rdi/r12–r15, `sub rsp,0x20`; `cvtdq2pd`/`mulsd` by `[r10]`/`[r10+8]`, `cvttsd2si` int→double clamp `cmovl` on both args | — | xatlas/GeometryProcessing grid-clamp helper (head-block continuation) | low |
| 0x14594e9e0 | 508 | 3 chunks (268+218+22); pushes rbx/rbp/rsi/rdi/r13–r15, `sub rsp,0x30`; `call 0x141bf78d0`, `call 0x141bf7bc0` | — | unnamed head-block helper | low |
| 0x14594f130 | 1894 | pushes rbx/rbp/rsi/rdi/r13–r15; `lea r14,[rcx+8]`, `lea r13,[rcx+0x20]`; alloc `call 0x14512d230` (+fallback `call 0x14512d210` on null) | — | unnamed head-block body | low |
| 0x1459534e0 | 6528 | `lea rbp,[rsp-0x330]; sub rsp,0x430`; integer `cqo` div/mod head, `and edx,3` masking — head-only sample | — | unnamed large head-block body | low |
| 0x14595c2a0 | 1487 | cookie `[0x149345ec0]`; `imul rdx,rbx,0xb8` (184 B stride), `call 0x1459877d0`, `subsd`/`maxsd` double block; inner ✓ `lea rax,"Generate_LevelSets_Failed"` @0x14595c688, `"MeshSimpleShapeApproximation"` @0x14595c6ac → `call 0x14102a740` | Generate_LevelSets_Failed; MeshSimpleShapeApproximation; Generating a new Level Set failed (byte-scan only @0x14595c6d2) | MeshSimpleShapeApproximation level-set generation routine | string: high / name: med-low |
| 0x145968d70 | 558 | `sub rsp,0x70`; word-array scan (`dec cx; cmp cx,0xfffd`) over `[r11+0x28]` pages, loop stride 0x200 | ParallelFor Task (byte-scan only @0x145968f1f) | sparse-solver-region helper | low |
| 0x14598e7d0 | 472 | head ✓ `lea rdx,"group"` @0x14598e803 → `call 0x140fa47a0`; `vcall [rax+0xc0]` on `[rbx+0x208]`; `%s_%d` byte-scan only @0x14598e916 | group; %s_%d (byte-scan only) | solver group-name helper | string: high / name: low |
| 0x14598eb80 | 7832 | largest in slice; `lea rbp,[r11-0x888]; sub rsp,0x970`, cookie; sums `[rcx+8/0x18/0x28/0x38/0x48]` vs edx arg gate | — | unnamed largest solver-region body | low |
| 0x145998a40 | 589 | head ✓ `call 0x1410f8d70`; `lea rdx,"Post-setup solve time"` @0x145998a6c → `call 0x140fa3b10`; `call 0x1459556a0` (head-block callee), 1.0 const `0x146fdc128` | Post-setup solve time | sparse-solve timing wrapper | string: high / family: med |
| 0x14599fa30 | 4026 | cookie, `sub rsp,0x320`; `[rcx]=1`, `call 0x141beabd0`, `call 0x1459acab0` (last solver-region callee); inner ✓ `lea rdx,"THE MATRIX IS STRUCTURALLY SINGULAR … ZERO COLUMN AT "` @0x1459a04bc, `r8d=0x37` → `call 0x1457c76b0` | THE MATRIX IS STRUCTURALLY SINGULAR…; UNABLE TO EXPAND MEMORY IN COPY_TO_UCOL() / COLUMN_BMOD() / COLUMN_DFS() (byte-scan only) | sparse-matrix numeric-factorization core (UMFPACK-style error strings) | string: high / name: med-low |
| 0x1459a09f0 | 4081 | `movaps` xmm9–xmm11 saves, `sub rsp,0x208`; inner ✓ `lea rdx,"Empty row found during numerical factorization"` @0x1459a1704 → `call 0x1457c76b0`, `mov r12d,3` | Empty row found during numerical factorization | numerical-factorization body (empty-row error path) | string: high / name: med-low |
| 0x1459acb60 | 174 | full read: guard `[0x14969bd88]`; fn-ptr block (`0x140f814e0`, `0x141199490`, in-slice `0x1459b05a0`, `0x1459b1ed0`); `lea rdx,"GizmoLocalVec2ParameterSource"`, `lea rcx,"/Script/InteractiveToolsFramework"` @0x1483c0230, `"Engine"` @0x1470060a8; flags `0x10000000`, size `0x78`; tail `call 0x1412243b0`; unwind `0x148c4d758` | GizmoLocalVec2ParameterSource; /Script/InteractiveToolsFramework; Engine | UClass reflection-registration stub (`UGizmoLocalVec2ParameterSource`) | string: high / family: med-high |
| 0x1459acd70 | 47 | lazy singleton: test `[0x14969bd78]`; if null `lea rdx,[0x1483ba2a0]` descriptor, `lea rcx,[0x14969bd78]`, `call 0x141350320` (r2 `try.178` label artifact); reload, ret; unwind `0x148c2f424` | — (descriptor ptr only) | 47 B lazy-singleton getter family (callee `0x141350320`, cf. agents 039/057/059/078) | function: high / name: none |
| 0x1459aded0 | 55 | test `[0x14969bf58]`; if null `call 0x1459ad280` (in-slice), `lea r8,"EGizmoElementState"`, `lea rcx,[0x1459c3090]` builder, **finalizer `0x1413572c0`** (not `…7390`), store | EGizmoElementState (UTF-16LE) | 55 B named lazy-getter (EGizmoElementState), 2c0-finalizer variant | string/behavior: high / symbol: low |
| 0x1459b1260 | 308 | `mov rdi,[rcx]` null-guard; `call 0x1459cf6d0`; vptr set `[rdi]=lea 0x1483ca468`; zero-fill `[rdi+0x2b8..0x338]`; `lea rdx,"GizmoCenter"` → `call 0x141128720` (FName-from-string, cf. agent_078) | GizmoCenter | GizmoCenter object ctor/init helper (vptr 0x1483ca468) | string: high / shape: med |
| 0x1459b3180 | 140 | cookie; `lea rdx,"NewObject with empty name can't be used…"` @0x1470361e0 → `call 0x14134dbd0`; `call 0x1459ae8f0` (in-slice 174 B-class getter), `0x141349a90`/`0x141365880`; `vcall [rdx+0x10]`; cookie tail `call 0x146e75820` | NewObject with empty name can't be used… | 140 B default-subobject ctor helper (getter callee in-slice) | function: high / name: low |
| 0x1459c3300 | 167 | 174-template variant: guard `[0x14969c618]`; fn-ptr slot at `[r11-0x18]` repeats `0x141199490` (no in-slice builder fn); `lea rdx,"GizmoBaseTransformSource"`, `/Script/InteractiveToolsFramework`, `"Engine"`; flags `0x10000000`, size `0x48`; tail `call 0x1412243b0` | GizmoBaseTransformSource; /Script/InteractiveToolsFramework; Engine | UClass registration stub, 167 B variant (`UGizmoBaseTransformSource`) | string: high / family: med-high |
| 0x1459db9c0 | 1795 | cookie, `sub rsp,0x170`; inner ✓ `lea rax,"CreateGizmoCannotFindFailedMessage"` @0x1459dba59 → `call 0x14102a740`, `"UInteractiveGizmoManager"` @0x1459dba7f; ✓ `"CreateGizmoReturnNullMessage"` @0x1459dbcf7 | CreateGizmoCannotFindFailedMessage; UInteractiveGizmoManager::CreateGizmo: could not find requested type {0} (byte-scan only); CreateGizmoReturnNullMessage; …BuildGizmo() returned null (byte-scan only) | `UInteractiveGizmoManager::CreateGizmo` (failure paths verified) | string: high / candidate: med-high |
| 0x1459dd2d0 | 1260 | cookie; `cmp byte [rcx+0x80],0` gate; inner ✓ `lea rax,"AdjustRadius"` @0x1459dd36a → struct-copy + `call 0x14102a740` family | AdjustRadius; UBaseBrushTool (byte-scan only); Radius: {0} (byte-scan only); AdjustStrength/Strength: {0} (byte-scan only) | `UBaseBrushTool` radius/strength property-adjust helper | string: high / candidate: med |
| 0x1459e79b0 | 57 | `lea r9,"UGizmoElementBase::LineTrace"`, `edx=0x78`, `lea r8,"Pure virtual not implemented (%s)"` @0x147011fa0, `lea rcx,"…\InteractiveToolsFramework\Public\BaseGizmos\GizmoElementBase.h"` @0x1483de020; `call 0x1410b0fb0`; then `call 0x1459b3730` (in-slice), ret rbx — **not** the plain zero-and-ret shape | UGizmoElementBase::LineTrace; Pure virtual not implemented (%s); …GizmoElementBase.h | `UGizmoElementBase::LineTrace` pure-virtual default stub (with post-log call variant) | string: high / candidate: med-high |
| 0x1459eee90 | 773 | cookie; `add rcx,-0x98`; `vcall [rax+0x2f0]`; inner ✓ `lea rax,"OnClickPressMessage"` @0x1459eef26 | OnClickPressMessage; UClickDragTool (byte-scan only); UClickDragTool::OnClickPress: clicked at ({0},{1}) (byte-scan only) | `UClickDragTool::OnClickPress` | string: high / candidate: med |
| 0x1459f1260 | 2129 | head: fn-ptr/ctx struct build (`lea rax,[0x1459d88f0]`); ✓ `lea rax,"BrushIncreaseSizeTooltip"` @0x1459f12a4 in head | BrushIncreaseSizeTooltip; Press this key to increase brush radius… (byte-scan only); BrushIncreaseSize / Increase Brush Size / BrushDecreaseSize… (byte-scan only) | `UBaseBrushTool` brush-size key-binding/tooltip setup | string: high / candidate: med-low |
| 0x145a05cb0 | 942 | `cmp edx,1` gate; `cmp dword [rcx+0x180],3`; head ✓ `lea r13,"UInteractiveToolManager"` @0x145a05cda, `"ToolChange"` @0x145a05cfd → `call 0x14102a740` | UInteractiveToolManager; ToolChange; Change Tool (byte-scan only); ActivateToolChange / Activate Tool (byte-scan only) | `UInteractiveToolManager` tool-change notification helper | string: high / candidate: med-low |
| 0x145a06c60 | 42 | `lea r9,"UToolTargetFactory::BuildTarget"`, `edx=0x63`, pure-virtual format @0x147011fa0, `lea rcx,"…\ToolTargets\ToolTarget.h"` @0x1483ee530; `call 0x1410b0fb0`; `xor eax,eax`; ret | UToolTargetFactory::BuildTarget; Pure virtual not implemented (%s); …ToolTarget.h | `UToolTargetFactory::BuildTarget` pure-virtual stub | string: high / candidate: med-high |
| 0x145a0b130 | 42 | same template: `lea r9,"UToolTarget::IsValid"`, `edx=0x2d`, same format + `.h`; `call 0x1410b0fb0`; `xor al,al`; ret | UToolTarget::IsValid; Pure virtual not implemented (%s); …ToolTarget.h | `UToolTarget::IsValid` pure-virtual stub | string: high / candidate: med-high |
| 0x145a100b0 | 1906 | cookie; task-fn `lea rax,[0x145a20340]` stored in ctx; `call 0x1417aa370`; inner ✓ `lea rdx,"TAsync %d"` @0x145a10331 → `call 0x140faff50` (log) | TAsync %d; GraphTask (byte-scan only @0x145a106e4) | DynamicMesh/GraphTask async-descriptor builder | string: high / name: low-med |
| 0x145a1b3b0 | 876 | cookie (r11-frame); `EnterCriticalSection` import on `[rbx+0x518]`; inner ✓ `lea rdx,"FDynamicMeshSceneProxyFastUpdateAllIndexBuffers"` @0x145a1b493, `lea rcx,[0x1495b1d50]` → `call 0x142b85dc0` (task-descriptor registration, same callee as agent_078 GeometryCache pair) | FDynamicMeshSceneProxyFastUpdateAllIndexBuffers; GraphTask (byte-scan only) | `FDynamicMeshSceneProxyFastUpdateAllIndexBuffers` task body/registration | string: high / candidate: med-high |
| 0x145a22800 | 6021 | cookie, `sub rsp,0x470`; `call 0x14100b3a0`/`0x14100b360` gates; inner ✓ `lea rdx,"r.DistanceFields.MaxPerMeshResolution"` @0x145a23eb8 → `vcall [rax+0xb8]`, then `vcall [rdx+0x68]` | r.DistanceFields.MaxPerMeshResolution; r.DistanceFields.DefaultVoxelDensity (byte-scan only @0x145a23f27) | DynamicMesh distance-field build/query routine (CVar-name lookup via vcall — **not** the `[0x14937e3d0]` registry shape) | string: high / name: low-med |
| 0x145a29140 | 1919 | cookie, `sub rsp,0x6f8`; head ✓ `lea rdx,"MeshData"` @0x145a2916c → `call 0x1410efad0`; inner ✓ `lea rax,"DynamicMeshPasteFailed"` @0x145a29668 | MeshData; DynamicMeshPasteFailed; UDynamicMesh / Dynamic Mesh paste failed! See log for details. (byte-scan only) | `UDynamicMesh` paste/import routine (failure path verified) | string: high / candidate: med |
| 0x145a32510 | 174 | guard `[0x14969d700]`; fn-ptr block (`0x143564c70`, `0x140f814e0`, `0x141199490`, `0x1420f35e0` — out-of-slice slots); `lea rdx,"DataflowComponent"`, `lea rcx,"/Script/DataflowEnginePlugin"`; flags `0x10000004`, size `0x630`; tail `call 0x1412243b0` | DataflowComponent; /Script/DataflowEnginePlugin; Engine | UClass registration stub (`UDataflowComponent`) | string: high / family: med-high |
| 0x145a36d20 | 55 | test `[0x14969d7e8]`; if null `call 0x145a3b380` (in-slice), `lea r8,"FloatOverrideDataflowNode"`, `lea rcx,[0x145a3fc80]` builder, **finalizer `0x141357390`**, store | FloatOverrideDataflowNode (UTF-16LE) | 55 B named lazy-getter (FloatOverrideDataflowNode), 390-finalizer variant | string/behavior: high / symbol: low |
| 0x145a3ac00 | 1848 | cookie, `sub rsp,0x210`; `vcall [rax+0x20]` + cmp vs `[rcx+0x198]`; `call 0x145a3c5e0`, `0x141d93300`; inner ✓ `lea rax,"VertexCountMismatchDetails"` @0x145a3ae1d, `"DataflowCollectionAddScalarVertexProperty"` @0x145a3ae41 → `call 0x14102a740` | VertexCountMismatchDetails; DataflowCollectionAddScalarVertexProperty; Vertex weights in the node: {0} (byte-scan only); VertexCountMismatchHeadline / Vertex count mismatch. (byte-scan only) | `DataflowCollectionAddScalarVertexPropertyNode` evaluate/validate body (mismatch-diagnostic path) | string: high / candidate: med-low |
| 0x145a3fe00 | 174 | guard `[0x14969d948]`; fn-ptr block (`0x140f814e0`, `0x141199490`, `0x1413f8830`); `lea rdx,"TextureImportUserSettings"`, `lea rcx,"/Script/TextureUtilitiesCommon"`, parent-string slot `"EditorPerProjectUserSettings"` @0x147095a70 (**not** `"Engine"`); flags `0x10000004`, size `0x40`; tail `call 0x1412243b0` | TextureImportUserSettings; /Script/TextureUtilitiesCommon; EditorPerProjectUserSettings | UClass registration stub (`UTextureImportUserSettings`) | string: high / family: med-high |
| 0x145a40e50 | 1832 | cookie, `sub rsp,0x1f8`; `call 0x143d95980`, `call 0x1415101a0` gates; head ✓ `lea rax,"Warning_TextureSizeTooLargeOrInvalid"` @0x145a40eba (len `0x24`) → `call 0x14102a740` | Warning_TextureSizeTooLargeOrInvalid; Interchange / Texture is too large to import… (byte-scan only); Warning_LargeTextureVTDisabled, Warning_LargeTextureImport, Attempting to import {0} x {1}… (byte-scan only) | TextureUtilitiesCommon import-size warning helper | string: high / candidate: med |
| 0x145a41d40 | 174 | guard `[0x14969daa0]`; fn-ptr block (`0x140f814e0`, `0x141199490`, in-slice `0x1459c6cc0`, builder `0x145a43f00` — out-of-slice/next-agent); `lea rdx,"RecomputeUVsToolProperties"`, `lea rcx,"/Script/ModelingOperators"`, `"Engine"`; flags `0x10000008`, size `0xe0`; tail `call 0x1412243b0` | RecomputeUVsToolProperties; /Script/ModelingOperators; Engine | UClass registration stub (`URecomputeUVsToolProperties`) | string: high / family: med-high |
| 0x145a53fb0 | 7485 | `movaps` xmm6–xmm15 saves, cookie, `sub rsp,0x2f0`; doubles `[rcx+0xb8/0xc0/0xc8/0xd0]` arithmetic head — no string lea in head | — | unnamed large body, ModelingOperators/RecomputeUVs tail block (by VA position only) | low |
| 0x145a69850 | 2070 | head: alloc `ecx=0x220; call 0x14512d210`, `call 0x1418d63d0`, intrusive-list unlink `vcall [rax]`; inner ✓ `lea rax,"PartialSolvesFailed"` @0x145a69adf (len `0x13`) → `call 0x14102a740` | PartialSolvesFailed; RecomputeUVsOp / Failed to compute UVs for some UV islands (byte-scan only); IslandPackingFailed / IslandMergingFailed (byte-scan only) | `RecomputeUVsOp` apply body (partial-solve failure path) | string: high / candidate: med-low |

## Shared knowledge (reuse freely)

- **Block map (VA order):** head xatlas/GeometryProcessing continuation
  `0x14594e720–0x14595c2a0` (no string leas until 0x14595c688) →
  level-set `0x14595c2a0` → sparse-solver `0x145968d70–0x1459acab0`
  (ends just before the InteractiveToolsFramework stub run; solver tail
  callee `0x1459acab0` called from factorization core 0x14599fa30) →
  InteractiveToolsFramework registrations+bodies `0x1459acb20–0x145a0b130…`
  (globals `0x14969bd88+`, strings `.rdata 0x1483ba000–0x1483c…`) →
  DynamicMesh/GeometryFramework `0x145a100b0–0x145a2ec00…` →
  DataflowEnginePlugin `0x145a32510–0x145a3f470…` → TextureUtilitiesCommon
  `0x145a3fe00–0x145a41c40…` → ModelingOperators enums +
  RecomputeUVsOp bodies `0x145a41c40–0x145a6c5eb` (continues into agent_081).
- **55 B finalizer split (new):** the 55 B census (×85) mixes two
  finalizers — ITF enum getters use **`0x1413572c0`** (verified
  EGizmoElementState @0x1459aded0: prologue `0x1459ad280`, builder
  `0x1459c3090`), Dataflow node getters use **`0x141357390`** (verified
  FloatOverrideDataflowNode @0x145a36d20: prologue `0x145a3b380`, builder
  `0x145a3fc80`). Key the family on the finalizer callee, not size.
- **174 B flag variants:** InteractiveToolsFramework flags `0x10000000`
  (size word varies, e.g. 0x78 @0x1459acb60); ModelingOperators
  `0x10000008`/size 0xe0 @0x145a41d40; Dataflow/TextureUtilitiesCommon
  `0x10000004` (@0x145a32510 size 0x630, @0x145a3fe00 size 0x40). The
  TextureUtilitiesCommon stub puts `"EditorPerProjectUserSettings"`
  @0x147095a70 in the parent slot where others put `"Engine"`
  @0x1470060a8 (same VA as agents 013/017/039/057/058/059/078).
  167 B variant @0x1459c3300 repeats `0x141199490` in the builder slot.
- **140 B NewObject helpers** (×24 census): verified @0x1459b3180 —
  `"NewObject with empty name…"` @0x1470361e0 → `0x14134dbd0`, then an
  in-slice 174 B-class getter call (`0x1459ae8f0`), `0x141349a90`/
  `0x141365880`, `vcall [rdx+0x10]`, cookie-check tail `0x146e75820`
  (distinct VA from `__chkstk 0x146e757c0` — do not conflate).
- **Pure-virtual template (ITF):** `lea r9,"<Class>::<Method>"`,
  `edx=<line>`, `lea r8,"Pure virtual not implemented (%s)"` @0x147011fa0,
  `lea rcx,"…\InteractiveToolsFramework\Public\… .h"`, `call 0x1410b0fb0`.
  Header strings: `GizmoElementBase.h` @0x1483de020, `ToolTarget.h`
  @0x1483ee530. Verified ×3 (@0x1459e79b0 LineTrace — with a post-log
  call to in-slice `0x1459b3730`, a variant of the 078 zero-and-ret shape;
  @0x145a06c60 BuildTarget and @0x145a0b130 IsValid — plain zero-ret).
- **Sparse-solver anchors:** error helper **`0x1457c76b0`** reused here
  with `(rcx=ctx+0x10, rdx=msg, r8=len)` at the singular-matrix site
  (@0x1459a04cd) and empty-row site (@0x1459a170b) — same callee agent_078
  saw in the RtAudio block, so treat it as a shared string-error helper,
  not library-specific. Timing strings `Post-setup solve time`
  @0x1483b8ec0 (verified @0x145998a40), `Matrix setup time`
  @0x1483b8ef0 (byte-scan, func 0x14599dae0 not tabled). `ParallelFor Task`
  @0x146ff4870 is the slice's most-hit task-name string (byte-scan).
  Solver-region functions call back into the head block (`0x1459556a0`
  from 0x145998a40) — head-block identity affects the whole region.
- **Task-descriptor registration callee `0x142b85dc0`** (agent_078
  GeometryCache pair) reused at DynamicMeshSceneProxy tasks
  (@0x145a1b493: `lea rdx,"FDynamicMeshSceneProxyFastUpdateAllIndexBuffers"`,
  `lea rcx,[0x1495b1d50]`). Neighbor agents in DynamicMesh regions should
  key on this callee + `GraphTask`/`TAsync %d` strings.
- **Security cookie** `[0x149345ec0]` xor rsp in most large bodies here
  (same as agents 078/079); xatlas log globals from agent_079
  (`[0x14969ba48]` etc.) did **not** appear in any sampled head.
- **Straddlers:** in — `0x14594e720` (698 B, tabled row 1, agent_079's
  hand-off); out — merged `0x145a6c430` (1,343 B → 0x145a6c96f) to
  **agent_081**. Neighbors: do not re-table either.

## Honest negatives

- **No TAT gameplay function found.** Every string-anchored identity is
  Engine-plugin (InteractiveToolsFramework, GeometryFramework,
  DataflowEnginePlugin, TextureUtilitiesCommon, ModelingOperators),
  GeometryProcessing third-party (xatlas continuation, level-set,
  sparse solver), or unproven. `TAT.hpp` grep = 0 for all 21 checked
  strings. Unnamed/descriptive is the honest default; exact upstream
  symbols (e.g. the internal name of the 0x14599fa30 factorization core,
  or which `RecomputeUVsOp` method 0x145a69850 is) are **not** claimed.
- **Head block (0x14594e720–0x14595c2a0) identity unproven:** zero string
  leas by byte-scan; assigned to agent_079's xatlas block by VA adjacency
  only. The straddler's double-math clamp shape is consistent with
  chart/grid subdivision helpers but was not proven to be xatlas.
- **Sparse-solver library name unproven:** `COPY_TO_UCOL`/`COLUMN_BMOD`/
  `COLUMN_DFS` are verbatim error-string subroutine names; calling the
  region "UMFPACK" beyond that (SuiteSparse attribution, specific
  symbolic-vs-numeric phase per function) is **not** claimed.
- **Giants tabled on pd-head + lea-spot only:** 0x1459534e0 (6,528 B),
  0x14598eb80 (7,832 B, largest), 0x14599fa30 (4,026 B), 0x1459a09f0
  (4,081 B), 0x145a22800 (6,021 B), 0x145a53fb0 (7,485 B), 0x145a29140
  (1,919 B) — interiors beyond the quoted lea sites were not read.
  0x145a53fb0's RecomputeUVsOp assignment rests on VA position only.
- **Byte-scan-only strings** (flagged in-table): rows 0x14595c2a0 (3rd),
  0x145968d70, 0x14598e7d0 (%s_%d), 0x14599fa30 (×3 UNABLE…), 0x1459db9c0
  (middle pair), 0x1459dd2d0 (all but AdjustRadius), 0x1459eee90 (last
  two), 0x1459f1260 (all but head tooltip), 0x145a05cb0 (Change Tool,
  ActivateTool…), 0x145a100b0 (GraphTask), 0x145a1b3b0 (GraphTask),
  0x145a22800 (DefaultVoxelDensity), 0x145a29140 (UDynamicMesh pair),
  0x145a3ac00 (headline pair), 0x145a40e50 (all but first warning),
  0x145a69850 (all but PartialSolvesFailed).
- **Merge-rule caveat:** 105 of 3,020 merged begins are not 16-byte
  aligned (c3-prev cold chunks, cf. agent_079's caution) — true-entry
  count is nearer the blind-merge 2,776 + true c3 entries. All 37 tabled
  rows start at 16-byte-aligned begins verified by direct `pd`.
- **Size ≠ family (counterexamples here):** 174 B = UClass stub only with
  unwind `0x148c4d758` + tail `0x1412243b0` + flags word; 55 B splits
  across finalizers `0x1413572c0`/`0x141357390`; 47 B ×350 are lazy
  getters only where callee `0x141350320` verifies (×2 sampled + 1
  census-only at 0x145a3feb0 seen in pd tail output, not tabled).
- Only 37 of 3,020 merged functions are tabled; family claims for the
  dominant templates rest on 1–3 verified twins each plus size/unwind
  census, not exhaustive per-function reads. Residual ~2,980 functions
  are census-only.
