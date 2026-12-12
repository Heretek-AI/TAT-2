# agent_089 — slice 0x14635a87a..0x1464784cc (wave 5)

Binary (READ-ONLY): "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Slice row (SLICES.md): `agent_089 | 0x14635a87a | 0x1464784cc | 0 aa-seeds`.
aflj.json ∩ slice = **0/848** (parsed directly) — no seed-coverage gap.

Method (waves 1–4 validated, INDEX): enumerate `.pdata` begins in slice
python-struct (records VA `0x149713000`, fileoff `0x936d200`, size `0x5d4c00`,
12 B records, begins are RVAs + `0x140000000`); merge chained chunks
(`prev.end == begin`) **splitting on prev-byte `0xcc`/`0xc3`**; r2
`af`+`pdf` / `pd 40` verify (batches: `timeout 120 r2 -q -e scr.color=0 -c 'aa; …'`,
never `aaa`/`-w`/Ghidra). Strings: python RIP-relative `lea` byte-scan
(UTF-8 + UTF-16LE `.rdata` targets) used only to *select* candidates; every
string in the table below was r2-printed inline at its `lea` site except
where flagged "scan-only". `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep =
**0 hits** for `GeometryCollection|DataflowNode|AutomationUtils|
GameplayScreenshot|ChaosNiagara|ImgMedia` — no TAT-gameplay names provable.

## Census

- Raw `.pdata` begins in slice: **6,763** (prev-byte: `0xcc` ×4,182, `0xc3` ×688, other ×1,893)
- Blind-merged (prev.end==begin): 4,151 functions
- **cc/c3-split merged: 4,870 functions**, 1,128,153 B total; median 112 B, mean 231 B; 104 merged begins not 16-byte aligned (c3/cc-split artifacts — true count is an upper bound, cf. agent_078 caveat)
- Size histogram: <32 B ×128, 32–63 ×1,738, 64–127 ×924, 128–255 ×1,013, 256–511 ×509, 512–1k ×402, 1k–4k ×144, >4k ×12
- Dominant size+unwind pairs: 39 B/`0x148c2f454` ×567, 47 B/`0x148c2f424` ×369, 55 B/`0x148c2f424` ×337, 53 B/`0x148c2f424` ×275, 112 B/`0x148c2f45c` ×262, 208 B/`0x148c533d4` ×260, 132 B/`0x148c2f448` ×259, 578 B/`0x149032fb0` ×200, 120 B/`0x148c338f8` ×189, 166 B/`0x148c2ff28` ×53
- 174 B ×14 total (×11 unwind `0x148c4d758`); largest: `0x146367ba0` 7,604 B, `0x14645cc40` 6,788 B (census-only), `0x14635b370` 6,183 B
- Straddle-in (owner agent_088): `0x14635a860–0x14635a8c0` (96 B)
- Straddle-out (hand to agent_090): `0x1464784b0` (461 B, ends `0x14647867d`) — not tabled

**Slice identity (string-theme blocks, VA order):** (1) **AutomationUtils /
GameplayScreenshot** head (`0x14635af10–0x14635d…`); (2) **GeometryCollectionTracks**
MovieScene registration + enum getters (`0x14635d870–0x14635f…`); (3) GeometryCollection
bodies (`ClusterBone`/`Volume`/`Level` field-name strings, `0x1463620d0–0x146372…`);
(4) **GeometryCollection Dataflow node registration run** — the dominant mass:
per node a 55/39/208/112/132 quintet (`0x146373d20–~0x1463c…`), then 578 B
`F…DataflowNode` registration ctors (`0x1463ffd40–0x1464062c0` visible run, ×201 census);
(5) Dataflow node bodies + registration giants (`0x14640b260–0x146445…`);
(6) **ChaosNiagara** (`0x146445a80–0x14646…`, incl. 166 B shader-param appenders);
(7) **LocalizableMessageBlueprint**, **NiagaraSimCaching**, **ImgMediaEngine/ImgMedia**
+ EXR reader shaders (`0x14646dae0–0x1464784cc` tail). No TAT gameplay code provable.

## Verified table (43 rows; r2 af+pdf/pd40 at each begin)

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x14635af10 | 47 | lazy singleton `[0x1496cade8]`; `lea rdx,[0x14931cd20]` (descriptor in `.data`), `lea rcx,&global`, `call 0x141350d60`; reload, ret; unwind `0x148c2f424` | — (descriptor ptr) | 47 B lazy-singleton getter (callee `0x141350d60`) | function: high / name: none |
| 0x14635afd0 | 174 | guard `[0x1496caec8]`; fn-ptr block (`0x140f814e0`, `0x141199490`, `0x1420a3890`, in-slice `0x14635d4d0`); `lea rdx,"AutomationUtilsBlueprintLibrary"`, `lea rcx,"/Script/AutomationUtils"`, `"Engine"` @`0x1470060a8`; size `0x28`, flags `0x10000000`/`8`; tail `call 0x1412243b0` | AutomationUtilsBlueprintLibrary; /Script/AutomationUtils; Engine | UClass registration stub (`UAutomationUtilsBlueprintLibrary`) | string: high / family: medium-high |
| 0x14635b370 | 6183 | cookie `[0x149345ec0]`; `lea rbp,[rax-0x178]`, `sub rsp,0x240`; string-field inits via `0x140fa3b10` (`"{}"` @`0x146fdcc88`); arg struct walks `[r15]`/`[rdx+8]`; pd40 head only | (head-verified: `"{}"`; scan-only inner: `screenShotName`, `context`, `Commit`, `width`, `height`, `Windows`) | GameplayScreenshot commit/metadata giant — identity beyond scan strings unproven | head: high / name: low |
| 0x14635cc90 | 515 | FString-ish arg unwrap (`[rcx+8]` len test, empty→`0x146fd9b80`); registry lookup `lea rcx,[0x14931ce10]` → `0x140fe9a90`, `-1` → log-via-`0x1410f8d70`+`0x140faff50`+`0x1410fd160`; alloc `ecx=0x58` via `0x14512d210`, GEngine null-checks `[0x14961b718]+0xbd0` | Cannot create GameplayScreenshotInstance - One with the name "%s" already exists!; Created GameplayScreenshotInstance "%s"; Cannot create GameplayScreenshotInstance - either GEngine or GameViewport is null! (scan) | `CreateGameplayScreenshotInstance` routine (AutomationUtils) | string: high / candidate: medium |
| 0x14635cf70 | 729 | same unwrap idiom; log `0x140faff50` w/ size args; `[rax+0x58]` fetch from `[0x140fe3290]` result; indirect `call [rbp+0x30]` | Gameplay Automation Screenshot "%s" taken with size: %d x %d; Saved %lld bytes of screenshot image to %s; json; Saved %d bytes of metadata json to %s (scan) | screenshot-taken + save routine (AutomationUtils) | string: high / candidate: medium |
| 0x14635d250 | 563 | registry lookup `[0x14931ce10]` → `0x140fe9a90`; miss branch logs via `0x1410fd1f0` (dl=2), returns `al=0`; hit branch re-reads arg | Tried to remove GameplayScreenshotInstance "%s", but it did not exist!; Removed GameplayScreenshotInstance "%s" | `RemoveGameplayScreenshotInstance` routine | string: high / candidate: medium-high |
| 0x14635d870 | 55 | test `[0x1496caf40]`; if null `call 0x14635e1d0` (in-slice prologue), `lea r8,"MovieSceneGeometryCollectionSectionTemplateParameters"` (UTF-16LE), `lea rcx,[0x14635de20]` (in-slice builder), `call 0x141357390`, store | MovieSceneGeometryCollectionSectionTemplateParameters (UTF-16LE) | 55 B named lazy-getter (finalizer `0x141357390`) | string/behavior: high / symbol: low |
| 0x14635dbd0 | 174 | guard `[0x1496caf20]`; fn-ptrs (`0x140f814e0` ×2, `0x141199490`, `0x142cae060`, in-slice `0x14635e230`); `lea rdx,"MovieSceneGeometryCollectionSection"`, `lea rcx,"/Script/GeometryCollectionTracks"`, `"Engine"`; size `0x130`; tail `call 0x1412243b0` | MovieSceneGeometryCollectionSection; /Script/GeometryCollectionTracks; Engine | UClass registration stub (`UMovieSceneGeometryCollectionSection`) | string: high / family: medium-high |
| 0x14635fb80 | 55 | test `[0x1496cafc0]`; if null `call 0x14635fdc0`, `lea r8,"EConvexHullSimplifyMethod"` (UTF-16LE), `lea rcx,[0x146372fb0]` builder, **`call 0x1413572c0`** (sibling finalizer, not `…7390`), store | EConvexHullSimplifyMethod (UTF-16LE) | 55 B named lazy-getter (enum type; finalizer `0x1413572c0`) | string/behavior: high / symbol: low |
| 0x1463620d0 | 4380 | cookie `[0x149345ec0]`; `lea rbp,[rsp-0x130]`, `sub rsp,0x230`; index math `lea r11,[r10+r10*4]; shl r11,4` over `[rsi+0x140]` stride-`0x50` records; `cvtdq2ps`/`mulss` float scale | (scan-only: `ClusterBone`) | GeometryCollection cluster/bone body — identity unproven | head: med / name: low |
| 0x146367ba0 | 7604 | cookie; `lea rbp,[rsp-0x560]`, `sub rsp,0x660`, xmm11 save; calls `0x141d8ad20`/`0x1412164f0`/`0x141db3470`; `lea rdx,"Volume"` → FName-intern `0x1411285c0` → `0x141b43960` on `[rbx]` from `[0x1494d0330]` | Volume (head); Level/ClusterBone (scan) | largest-in-slice GeometryCollection body (attribute/field-name driven) | string: high / name: low |
| 0x146373d20 | 39 | `push rbx; sub rsp,0x20; mov rbx,rdx; mov r8d,1; lea rdx,"FGeometryCollectionTerminalDataflowNode"; lea rcx,rbx; call 0x1411285c0 (FName intern); mov rax,rbx; ret` | FGeometryCollectionTerminalDataflowNode | 39 B FName-init wrapper for `F…DataflowNode` type name | function: high / family: high |
| 0x146373d50 | 410 | FName copy `0x141137ca0` ×2 + intern `0x1411285c0`; wide-char compare loop (`movzx word`, len-at-`+8` cmp); second intern `"FDataflowTerminalNode"`; base-fallback chain | FGeometryCollectionTerminalDataflowNode; FDataflowTerminalNode | node-type equality/is-a check vs base `FDataflowTerminalNode` (410 B variant — not the 208 B template) | string/behavior: med-high |
| 0x146373ef0 | 112 | `mov ecx,0x28; call 0x14512d210` (alloc); null-check; lazy `[0x1496cb260]` via shared init `0x1463839f0` + `0x141357390` w/ `"GeometryCollectionTerminalDataflowNode"` + builder `0x14637d3d0`; tail `jmp 0x141349d60` | GeometryCollectionTerminalDataflowNode (UTF-16LE) | 112 B node-constructor wrapper (alloc 0x28 + `jmp 0x141349d60` init) | function: high / family: high |
| 0x146373f60 | 132 | lazy `[0x1496cb260]` (same init/builder as 112-row); `call 0x1411b8330(rcx=type)`; vcall `call [rax+0x98]`; tail `jmp qword [rax+0xa0]` | GeometryCollectionTerminalDataflowNode (UTF-16LE) | 132 B node dispatch wrapper (type-get + vslots +0x98/+0xa0) | function: high / family: high |
| 0x146374050 | 397 | zero `[rdx]`/`[rdx+8]`; intern `"Collection"` → `0x140fd5c60` grow; intern `"FGeometryCollection"`; string-build via `0x140fa3930`/`0x140fa3680` w/ `"SurfaceRender"`; count-indexed loop | Collection; FGeometryCollection; SurfaceRender | pin/output descriptor builder for terminal node (Collection pin) | string: high / name: low-med |
| 0x1463747d0 | 208 | FName copy `0x141137ca0` ×2; intern `"FGetGeometryCollectionAssetDataflowNode"`; wide-char equality loop; mismatch → `call 0x141f50040` base check; `bl` result | FGetGeometryCollectionAssetDataflowNode | 208 B node-type equality (template exemplar; unwind `0x148c533d4`) | function/string: high |
| 0x1463748a0 | 112 | alloc `ecx=0x28` → `0x14512d210`; lazy `[0x1496cb278]` via init `0x1463839f0` + `0x141357390` w/ `"GetGeometryCollectionAssetDataflowNode"` + builder `0x14637d490`; tail `jmp 0x141349d60` | GetGeometryCollectionAssetDataflowNode (UTF-16LE) | 112 B constructor wrapper (twin of 0x146373ef0, next node) | function: high |
| 0x146374910 | 132 | lazy `[0x1496cb278]` (same as above); `call 0x1411b8330`; vcall `[rax+0x98]`; tail `jmp [rax+0xa0]` | GetGeometryCollectionAssetDataflowNode (UTF-16LE) | 132 B dispatch wrapper (twin of 0x146373f60) | function: high |
| 0x146376310 | 208 | byte-identical shape to 0x1463747d0: copies, intern `"FRadialFalloffFieldDataflowNode"`, wide compare, `call 0x141f50040` fallback | FRadialFalloffFieldDataflowNode | 208 B node-type equality (second verified twin) | function/string: high |
| 0x146384e80 | 120 | alloc `ecx=0x288` → `0x14512d210`; copy `[rdi]` xmm + `[rdx+0x18/+0x20]` pair into stack struct; `call 0x146387b40`; store `[rbx]`; vcall `[rax+0xe8]` then `[rax+0xe0]` | — | 120 B clone/copy-construct wrapper (factory+cctor+vcalls; ×189 census, unwind `0x148c338f8`) | function: high / name: low |
| 0x146401900 | 578 | `lea rbp,[rsp-0x27]; sub rsp,0xf0`; intern `"FSafeDivideDataflowNode"` → `call 0x141f62750`; lazy `[0x1496cc5d8]` via init `0x1463839f0`+`0x141357390` w/ `"SafeDivideDataflowNode"` + builder `0x1463c8250`, called twice; intern `"SafeDivide"`; repeated type-ensure blocks (pd40) | FSafeDivideDataflowNode; SafeDivideDataflowNode (UTF-16LE); SafeDivide | 578 B DataflowNode registration ctor (`FSafeDivideDataflowNode`; ×201 census, unwind `0x149032fb0`) | string: high / family: high |
| 0x14640b260 | 833 | vptr-set `[rsi]=lea 0x1486da6f0` (`.rdata`); field inits: `[rsi+0x198]` via `0x141d933b0`, empty-string `0x146fdc948` ×2 via `0x140fa3930`, `"Internal"` @`0x147118d38`, `"true"` @`0x146fff260`; `[rsi+0x2b4]=0x80`, byte flags at `+0x268/+0x280` | Internal; true (head) | DataflowNode ctor body (vptr `0x1486da6f0` class) | string/vptr: high / name: low |
| 0x146426bb0 | 303 | vcall `[rax+0x20]` type-check vs `[rcx+0x1a8]`; `call 0x1463e9610`; string-format loop via `0x140fa6f70` over `[rdi]`/`[rdi+8]` array | Number of Materials: %d; `\n----…\n`; %4d: %s (scan) | material-count log/dump helper | string: high / candidate: medium |
| 0x14642e390 | 5871 | `lea rbp,[rsp-0x1f]; sub rsp,0xe8`; intern `"FRadialFalloffFieldDataflowNode"` → `0x141f62750`; `call 0x1463762a0` (55 B getter) ×3 in head; intern `"RadialFalloffField"`; struct build `0x140fa3c50`; pd40 head only | FRadialFalloffFieldDataflowNode; RadialFalloffField (head); FBoxFalloffFieldDataflowNode/FPlaneFalloffFieldDataflowNode… (scan) | multi-node registration giant (registers a run of Field nodes — cf. 578 B single-node ctors) | string: high / name: medium |
| 0x146431d20 | 1724 | `movzx eax,dl; dec eax; cmp eax,0x30; ja out; jmp [rcx+rax*4+0x6432318]` jump-table; each case: intern type-name `0x1411285c0`, `mov rax,rbx`, ret | Vector; IntVector; Vector2D; LinearColor; Int32; Bool… | enum→FName type-name switch (Dataflow field-type naming) | string/behavior: high / name: medium |
| 0x146441da0 | 578 | same template as 0x146401900: intern `"FGeometryCollectionTransferVertexScalarAttributeNode"` → `0x141f62750`; lazy `[0x1496ccd60]` via init `0x146441a00` (in-slice, not `0x1463839f0`) + `0x141357390` w/ wide name + builder `0x1464454b0`; repeated ensures | FGeometryCollectionTransferVertexScalarAttributeNode; GeometryCollectionTransferVertexScalarAttributeNode (UTF-16LE); TransferVertexScalarAttribute; Transfer a named scalar attribute… (scan) | 578 B registration ctor (second verified twin) | string: high / family: high |
| 0x146445a80 | 174 | guard `[0x1496ccdc0]`; fn-ptrs (`0x140f814e0` ×2, `0x141199490`, `0x143fa9fc0`, in-slice `0x146449d30`); `lea rdx,"NiagaraDataInterfacePhysicsField"`, `lea rcx,"/Script/ChaosNiagara"`, `"Engine"`; size `0x38`; tail `call 0x1412243b0` | NiagaraDataInterfacePhysicsField; /Script/ChaosNiagara; Engine | UClass registration stub (ChaosNiagara DI class) | string: high / family: medium-high |
| 0x146445c50 | 307 | `call 0x14117de60` → obj `[rax]`; vcall `[rcx+0x70]` w/ `"ChaosNiagara"`; vcall `[rax+0x20]`; `call 0x1410efa30` w/ `"Shaders"`; release `0x140fffa60` | ChaosNiagara; Shaders; /Plugin/Experimental/ChaosNiagara (scan) | ChaosNiagara shader-dir mount/register helper | string/behavior: high / name: medium |
| 0x146453e10 | 821 | cookie `[0x149345ec0]`; `call 0x14644ccb0` head; `[rbx+0x28]`/`[rdi+0x100]` pair → `0x14100b480` gate, render-thread checks `0x14100b360`/`0x142b8a280`; `call 0x146461630` | (scan-only: FNiagaraDIChaosDestructionDestroyInstanceData; GraphTask) | Chaos-Niagara DI destroy-instance routine | head: med / name: low-med |
| 0x14645a670 | 410 | **TLS**: `mov rax,gs:[0x58]; mov edx,0xfa4; mov eax,[rdx+rax]` vs `[0x1496cd1d0]`; slow path `call 0x146e75e6c`; init-list walk `lea rax,[0x14646b7f0]` loop `call rax`; fast-path ret `lea rax,[0x1496cd150]`; shared-tail `0x146e75dac`/`0x146e75e00` in cold block | (scan: FShaderGlobalParameters; Unknown) | shader-global-parameters lazy singleton getter (TLS token `0xfa4` + shared tail) | behavior: high / name: low-med |
| 0x14646b5f0 | 166 | param-append: `movsxd rdi,[rdx+8]`; stack desc (`"NodesOffsets"`, `"Buffer<int>"`, `0x23`/8/6/1/1 words); grow `call 0x140fd5fa0` if `count+1>cap`; store 3×`movups` at `[rax+rcx*8]` stride 0x30; ret next-appender `lea rax,[0x14646b6a0]` | NodesOffsets; Buffer<int> | 166 B shader-param appender (ChaosGPU buffer param) | function/string: high |
| 0x14646c020 | 166 | identical template: `"BoundsBuffer"`/`"Buffer<float3>"`, size word `0x57`/`0xc0`, grow `0x140fd5fa0`, ret `lea rax,[0x14646cfe0]` | BoundsBuffer; Buffer<float3> | 166 B shader-param appender (second twin) | function/string: high |
| 0x14646fb00 | 174 | guard `[0x1496cd358]`; fn-ptrs (`0x140f814e0`, `0x141199490`, `0x1420a3890`, in-slice `0x14646fbb0`); `lea rdx,"LocalizableMessageLibrary"`, `lea rcx,"/Script/LocalizableMessageBlueprint"`, `"Engine"`; size `0x28`; tail `call 0x1412243b0` | LocalizableMessageLibrary; /Script/LocalizableMessageBlueprint; Engine | UClass registration stub (`ULocalizableMessageLibrary`) | string: high / family: medium-high |
| 0x146470950 | 172 | `[rcx+8]` null-gate; intern `"PlatformCrypto"` ×2 → `0x14110dbc0` lookup, fallback `0x14110d4e0`+`0x14110eae0` create; alloc `ecx=1` → `0x14512d210`; sized-delete `0x140faebf0` ×2; ret `[rcx+8]` | PlatformCrypto | PlatformCrypto module-object lazy getter (172 B — **not** the 174 B UClass template) | string/behavior: high / name: medium |
| 0x146471a00 | 174 | guard `[0x1496cd468]`; fn-ptrs (`0x140f814e0` ×2, `0x141199490`, `0x142f30110`, in-slice `0x1464721c0`); `lea rdx,"MovieSceneNiagaraCacheSection"`, `lea rcx,"/Script/NiagaraSimCaching"`, `"Engine"`; size `0x190`; tail `call 0x1412243b0` | MovieSceneNiagaraCacheSection; /Script/NiagaraSimCaching; Engine | UClass registration stub (`UMovieSceneNiagaraCacheSection`) | string: high / family: medium-high |
| 0x146473b60 | 174 | guard `[0x1496cd488]`; fn-ptrs (`0x143564c70`, `0x140f814e0`, `0x141199490`, `0x142bd23d0`, in-slice `0x146473c10`); `lea rdx,"ImgMediaPlaybackComponent"`, `lea rcx,"/Script/ImgMediaEngine"`, `"Engine"`; size `0xd0`, flags `0x12000004`; tail `call 0x1412243b0` | ImgMediaPlaybackComponent; /Script/ImgMediaEngine; Engine | UClass registration stub (`UImgMediaPlaybackComponent`) | string: high / family: medium-high |
| 0x146474820 | 228 | attr lookup `"compression"` → `0x1467e91c0`; null→empty `0x146fd9b80`; `movsxd rax,[rax+0x18]; cmp eax,7; ja; jmp [table]`; cases return literals | compression; Uncompressed; RLE; ZIPS; ZIP; PIZ; PXR24; B44… | EXR compression-enum→name switch | string/behavior: high / name: medium-high |
| 0x146475690 | 297 | **TLS** `gs:[0x58]` + token `0xfa4` vs `[0x1496cd6b8]`; slow `0x146e75e6c`; init `call 0x1464758e0` + `call 0x1464761c0`; stack desc w/ fn-ptrs (`0x140f815c0`/`0x140f815e0`, `0x140bb4a10`, in-slice `0x146475510`/`0x1464755f0`), size `0xe0` | MainPS; /Plugin/ExrReaderShaders/Private/ExrSwizzler.usf | `FExrSwizzlePS` shader-type lazy getter (TLS-guarded) | string/behavior: high / candidate: medium-high |
| 0x1464761c0 | 328 | one-shot guard byte `[0x1496cd60f]&2`; `[0x1496cd600]=0xe0`; name `"FExrSwizzlePS"`; **fn-quintet** stored: `0x141118070`→`[0x1496cd5c8]`, `0x141117e50`→`[…5d0]`, `0x1411179e0`→`[…5d8]`, `0x141117c90`→`[…5e0]`, `0x141117d40`→`[…5e8]`; `"BASE"` @`0x147305d58`; `call 0x142b3bb40` | FExrSwizzlePS; BASE | `FExrSwizzlePS` shader-type static-init (fn-quintet anchor) | string/behavior: high |
| 0x146476460 | 166 | param-append template; `"NumChannels"` w/ empty type `0x146fd9b80`, words `0x2a`/0x28/2/1/1; grow `0x140fd5fa0`; ret `lea rax,[0x146476510]` (next appender) | NumChannels | 166 B shader-param appender (EXR swizzle params) | function/string: high |
| 0x1464768b0 | 174 | guard `[0x1496cd858]`; fn-ptrs (`0x140f814e0`, `0x141199490`, `0x14320f5f0`, in-slice `0x1464917a0`); `lea rdx,"ImgMediaSource"`, `lea rcx,"/Script/ImgMedia"`, `"Engine"`; size `0xe8`; tail `call 0x1412243b0` | ImgMediaSource; /Script/ImgMedia; Engine | UClass registration stub (`UImgMediaSource`) | string: high / family: medium-high |
| 0x14635dce0 | 53 | `mov ecx,0x10; call 0x14512d210`; vptr `[rax]=lea 0x1486be028`; `[rax+8]=0x38`, `[rax+0xc]=8`; ret rax / null-ret | — (vptr @`0x1486be028`) | 53 B small-object ctor (alloc 0x10) — **not** a lazy getter, despite size+unwind twin of 47 B family | function: high / name: low |

## Shared knowledge (reuse freely)

- **Dataflow-node registration quintet** (dominant family; census 39 B ×572 +
  55 B ×344-part + 208 B ×260 + 112 B ×265 + 132 B ×261, unwinds
  `0x148c2f454`/`0x148c2f424`/`0x148c533d4`/`0x148c2f45c`/`0x148c2f448`):
  per `F<Name>DataflowNode` — 55 B lazy type-getter (wide name, builder +
  finalizer `0x141357390`, shared prologue-init callee **`0x1463839f0`** in the
  `0x14637…` run / in-slice varies), 39 B FName-init (`lea rdx,"F<Name>"`,
  `mov r8d,1`, `call 0x1411285c0`, ret out-ptr), 208 B equality (FName copies
  `0x141137ca0` ×2 + wide-compare loop + `0x141f50040` base fallback),
  112 B ctor wrapper (alloc `0x28` via `0x14512d210`, lazy type via
  `0x1463839f0`+`0x141357390`, tail `jmp 0x141349d60`), 132 B dispatch wrapper
  (lazy type, `call 0x1411b8330`, vcall `[rax+0x98]`, tail `jmp [rax+0xa0]`).
  Verified complete-ish sets: Terminal (`0x146373d20/d50*`) + Get-GC-Asset
  (`0x1463747d0/48a0/4910`) + RadialFalloff (`0x146376310`). *The 410 B
  `0x146373d50` is a distinct is-a variant — do not force it into the 208 B slot.
- **578 B registration ctors** (×201, unwind `0x149032fb0` ×200): big
  `lea rbp,[rsp-0x27]; sub rsp,0xf0` frame; intern `F<Name>DataflowNode`
  (`0x1411285c0`) → `call 0x141f62750`; repeated lazy type-ensure blocks
  (prologue-init callee varies: `0x1463839f0` @`0x146401900`, in-slice
  `0x146441a00` @`0x146441da0`; finalizer always `0x141357390`); intern short
  name (`"SafeDivide"`). Verified twins above; scan shows the run continues
  `FPrintString…FWrap…FWriteStringToFile` (`0x1463ffd40–0x1464062c0`).
  Multi-node giants (e.g. `0x14642e390`, 5,871 B) chain several such ensures.
- **47 B lazy-singleton callees — all four INDEX anchors in one `pd` window**
  at the slice head: `0x14635af10`→`0x141350d60`, next `0x14635af40`→
  `0x141350320` (r2 `try.178` label artifact), next `0x14635af70`→`0x1413508e0`,
  next `0x14635afa0`→`0x141350bd0`. Key on unwind `0x148c2f424` ×369, not size
  alone (53 B `0x14635dce0` shares that unwind but is a ctor).
- **55 B finalizers both present**: `0x141357390` (GeometryCollectionTracks,
  Dataflow run, 578 B ctors) and sibling `0x1413572c0` (enum getters,
  e.g. `EConvexHullSimplifyMethod` @`0x14635fb80`). Distinguish by callee.
- **174 B UClass stubs** (only ×14 here; ×11 unwind `0x148c4d758`): guard
  `[0x1496c…]` in `0x1496caec8–0x1496cd860` global range, fn-ptr block
  (`0x140f814e0`, `0x141199490`, `0x140f815c0`, one in-slice builder),
  `lea rdx,"<Class>"` + `lea rcx,"/Script/<Module>"` + `"Engine"` @`0x1470060a8`
  (same VA as agents 013/017/039/057/058/059/078), size word at `[rsp+0x20]`,
  tail `call 0x1412243b0`. Verified ×7 tabled above.
- **166 B param-appenders** (×58; ×53 unwind `0x148c2ff28`): stack descriptor
  (name, type-string, packed words), grow-callee **`0x140fd5fa0`** (INDEX
  030/031 anchor) when `count+1 > [rdx+0xc]`, 3×`movups` store stride 0x30,
  tail `lea rax,<next appender>` + ret — the ret-target chains the whole
  param list (e.g. `0x14646b5f0`→`0x14646b6a0`, `0x146476460`→`0x146476510`).
  Two descriptor shapes: typed (`"Buffer<float3>"`) and empty-type (`0x146fd9b80`).
- **120 B clone wrappers** (×189, unwind `0x148c338f8`): alloc `0x288` via
  `0x14512d210`, stack-copy of `[rdx]`/`[rdx+0x18]`/`[rdx+0x20]`, in-slice
  cctor call, vcalls `[rax+0xe8]`/`[rax+0xe0]`. Verified @`0x146384e80`.
- **Shader-type statics**: TLS token `0xfa4` (`gs:[0x58]`) + shared tail
  `0x146e75dac`/`0x146e75e00`/`0x146e75e6c` verified @`0x14645a670` (Chaos
  shader globals) and TLS @`0x146475690` (`FExrSwizzlePS` getter); fn-quintet
  `0x141118070/0x141117e50/0x1411179e0/0x141117c90/0x141117d40` stored to
  consecutive globals @`0x1464761c0` — same quintet as INDEX (030-family).
- **Security cookie** `[0x149345ec0]` in all large bodies sampled here.
  **Not seen** in any verified head: CVar singleton `[0x14937e3d0]`/vcalls,
  `__chkstk 0x146e757c0`, CPUID shape, FName callee `0x141135e50` (the slice
  instead uses intern `0x1411285c0` + copy `0x141137ca0` heavily), pure-virtual
  `0x1410b0fb0`. Absence elsewhere unproven.
- In-slice reusable callees: shared type-init `0x1463839f0` (Dataflow run,
  tail region uses local variants e.g. `0x146441a00`), node cctor tail
  `0x141349d60`, dispatch helper `0x1411b8330`, equality fallback `0x141f50040`,
  name-grow `0x140fd5c60`, alloc `0x14512d210`, sized-delete `0x140faebf0`,
  release `0x140fffa60` (all INDEX-consistent where previously anchored).

## Honest negatives

- No TAT gameplay (`TAT.hpp`) names provable — every anchored identity is an
  Engine plugin (AutomationUtils, GeometryCollection/Dataflow/Chaos,
  NiagaraSimCaching, ImgMedia/EXR, LocalizableMessage). Unnamed/descriptive
  is the honest default; exact upstream symbols for node bodies unclaimed.
- Giants tabled on `pd 40` head only (`0x14635b370` 6,183 B, `0x1463620d0`
  4,380 B, `0x146367ba0` 7,604 B, `0x14642e390` 5,871 B, `0x146453e10` 821 B
  head); interior strings for `0x14635b370`/`0x1463620d0`/`0x146453e10` are
  byte-scan-only and flagged as such in the table.
- Merged count 4,870 is an upper bound (104 unaligned cc/c3-split begins;
  some c3-preceded begins are cold chunks, cf. agents 020/078/079). All 43
  tabled rows start at verified `pd` heads, so rows are unaffected.
- Size ≠ family counterexamples here: 53 B = ctor (not lazy getter),
  172 B `0x146470950` = module getter (not UClass stub), 410 B both
  node-is-a (`0x146373d50`) and shader-global getter (`0x14645a670`) —
  always key on unwind + callee + body shape.
- Census-only (scan-verified strings, not r2-headed): ChaosGPUBuffer param
  run `0x146465130` (4,030 B) + the `0x14646b5f0–0x14646d2a0` 166 B appender
  chain, EXR param appenders `0x146476510–0x1464767d0`, Dataflow 578 B run
  beyond the two tabled twins. Only 43 of 4,870 merged functions are tabled;
  family claims rest on 2–7 verified twins each plus size/unwind census.
