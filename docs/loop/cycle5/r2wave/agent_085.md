# agent_085 — slice 0x145ee3733..0x146001385 (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12B
RVA records; VA = 0x140000000+RVA), merge chained chunks splitting on prev-byte
0xcc/0xc3, r2 `af+`+`pd40` verify (timeout 120 batches). Wide (UTF-16LE) strings
via r2 `lea` resolution — ASCII `strings.txt` misses them (INDEX caveat).
**0 aa-seeds in slice** (aflj.json ∩ slice = ∅, matches SLICES.md).

Reuse-checked at start: INDEX (CVar singleton `[0x14937e3d0]`, fn-quintet
`0x141118070/7e50/79e0/7c90/7d40`, FName `0x141135e50`, `__chkstk 0x146e757c0`,
shared tail `0x146e75dac`, TLS `0xfa4`, 47B callees
`0x141350320/5e0/8e0/d60/bd0`, 174B UClass `0x1412243b0`, pure-virtual
`0x1410b0fb0`, merge/split rule), R2_ANCHORS (travel-VM `0x141368d90/dc0`),
agent_079 (adjacent below: xatlas ends before this slice; its straddle-out and
cookie/`0x140fffa60` notes), agents 059–068 (47B/55B/174B/166B templates).
No prior shard tables this slice (080–084 not yet landed).

## Census

- Raw `.pdata` begins in slice: **4,977**
- Blind-merged (prev.end==begin): 2,961 functions
- **cc/c3-split merged: 3,176 functions** (2,956 prev=0xcc, 219 prev=0xc3, 1 other)
- Size histogram: <32B ×85, 32–63 ×906, 64–127 ×397, 128–255 ×788,
  256–511 ×493, 512–1k ×322, 1k–4k ×155, >4k ×30
- Template sizes (split count): **47B ×468, 55B ×109, 53B ×62, 33B ×27,
  135B ×11, 174B ×84, 166B ×108, 328B ×2** — size≠family, key on callee/body.
- Straddle-in (agent_084 owns): `0x145ee3720` (33B, ends 0x145ee3741, in slice by 14B)
- Straddle-out (**hand to agent_086**): merged `0x1460008a0` (5,736B split size,
  raw chunk begin `0x146000f3a` ends 0x14600196b) crosses hi — not tabled here.
- Largest split bodies: `0x145f8fbc0` 30,422B (`__chkstk` head verified, see shared
  knowledge), `0x145f75fd0` 16,475B, `0x145fedea0` 12,305B, `0x145fc93a0` 10,449B.

## Family identification (evidence-backed)

Slice head (~0x145ee37xx–0x145f6xxxx) is **Optimus** (UE Deformer plugin,
`/Script/OptimusCore`): wide strings at `.rdata` 0x148562758+ —
`OptimusSceneComponentSource`/`OptimusSkeletalMeshComponentSource`/
`OptimusSkinnedMeshComponentSource`, `FAdvancedSkeletonDataInterfaceDefaultParameters`
+ `ReadNumVertices`/`BoneMatrix`/`StructuredBuffer<float3x4>`, `FClothDataInterfaceParameters`,
`FConnectivityDataInterfaceParameters`, `FDebugDrawDataInterfaceParameters`,
`FDuplicateVerticesDataInterfaceParameters`, `HalfEdge`, `DataInterfaceName`,
`UAnimAttributeDataInterface`, `OptimusVariableMetaDataEntry`,
`OptimusGroomWriteDataInterface` (under `/Script/HairStrandsDeformer`).
Later sub-ranges are other UE modules interleaved by the linker:
`FHairStrandsInstanceCommonParameters` (~0x145f72760), `AnimNode_OffsetRootBone`
(~0x145f8da00), `CachedFontMeshes` (~0x145f9abf0), `EFBIKBoneLimitType`
(enum builder at 0x145fba310, FBIK). The 47B/55B/174B/166B reflection
registration machinery (generic UE) dominates counts throughout.
`TAT.hpp`: `grep -i optimus` = 0 hits; only unrelated
`ITATNavModifierChildrenDataInterface`/`UTATParticleSimulationNiagaraDataInterface`
match "DataInterface" — **no `TAT.hpp` symbol names provable**; candidates below
are string-backed descriptive names only, unnamed is the honest default elsewhere.

## Verified table (r2 af+pd heads, 45 rows; cc-prev begins only)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x145ee3750 | 33 | push rbx; sub rsp,0x20; `lea rdx,[0x148566658]`; rcx=rbx(rdxx/result); `call 0x140fa3b10`; ret rax=rbx; cc pad | "Debug Draw" | Optimus category-name setter (DebugDraw DI) | high (shape+string) |
| 0x145ee37b0 | 33 | byte-twin of above, `lea rdx,[0x148567da0]` | "HalfEdge" | Optimus category-name setter (HalfEdge DI) | high |
| 0x145ee3870 | 135 | builds two FName-ish locals via `0x14102a740`×2, then `call 0x1410340d0` rcx=this, r8/r9 display | "SkeletalMeshComponent", "OptimusSkeletalMeshComponentSource", "Skeletal Mesh Component" | OptimusSkeletalMeshComponentSource display-name builder | high |
| 0x145ee3900 | 135 | byte-twin triplet of above (third: Scene@0x145ee37e0, not tabled) | "SkinnedMeshComponent", "OptimusSkinnedMeshComponentSource", "Skinned Mesh Component" | OptimusSkinnedMeshComponentSource display-name builder | high |
| 0x145eec0a0 | 126 | saves rbx/rbp/rsi/rdi; `mov rax,[rdx]`; vcall `[rax+0x28]`; calls 0x145f68f10, 0x145f3e430 (in-slice) | — | unnamed Optimus helper (vcall+0x28 dispatch) | low |
| 0x145eef010 | 166 | movsxd rdi,[rdx+8] (index); stack param rec {name,type,size 0x17f,word 6}; grow-if-full `call 0x140fd5fa0`; stores 0x30-stride rec at `[rax+rcx*8]`; returns `lea rax,[0x145eef170]` (next appender) | "BoneMatrices", "Buffer<float4>" | 166B param-appender (BoneMatrices slot) | high |
| 0x145eeebf0 | 47 | lazy singleton: test `[0x1496b1200]`; null→`lea rdx,[0x149300530]`, `lea rcx,&global`, `call 0x141350d60`; reload, ret (unwind 0x148c2f424) | — | 47B lazy-singleton getter (callee `0x141350d60`) | high / name: none |
| 0x145ef1120 | 47 | same shape: global `[0x1496b3710]`, desc `0x149302500`, `call 0x1413508e0` | — | 47B lazy-singleton getter (callee `0x1413508e0`) | high / none |
| 0x145ef1340 | 174 | UClass reg stub: fn-ptrs `0x140f814e0`/`0x140f815c0`/`0x141199490`, ctor `0x145eed3c0` (agent_084), alloc `0x145efee00`, pkg `"Engine"`@0x1470060a8, tail `call 0x1412243b0` | "OptimusSkinnedMeshExecDataInterface", "/Script/OptimusCore" | UClass registration stub: UOptimusSkinnedMeshExecDataInterface | high |
| 0x145ef2a80 | 47 | lazy singleton: `[0x1496b25c0]`, desc `0x149302250`, `call 0x141350d60` | — | 47B lazy-singleton getter (`0x141350d60`) | high / none |
| 0x145ef4390 | 47 | lazy singleton: `[0x1496b25e0]`, desc `.rdata 0x14856f380`, `call 0x141350320` (r2 prints `try.…from`; rel32 confirms) | — | 47B lazy-singleton getter (`0x141350320`) | high / none |
| 0x145ef6710 | 47 | lazy singleton: `[0x1496b2c08]`, desc `0x148574070`, `call 0x141350320` | — | 47B lazy-singleton getter (`0x141350320`) | high / none |
| 0x145ef9940 | 539 | saves rbx/rbp/rsi/rdi/r12/r14/r15; `mov rax,gs:[0x58]` (TLS); grow `call 0x140fd5fa0` in head | — | unnamed (TLS + param-grow in head) | low |
| 0x145efeae0 | 105 | push rbx; rbx=[rcx]; null→ret 0; calls 0x145eb9030 (agent_084), 0x145ed7f10 (agent_084) | — | unnamed null-guard helper | low |
| 0x145f04490 | 222 | saves rbx/rbp/rsi/rdi/r12/r14/r15; `lea rdx,[0x147109280]`; calls `0x140fd5c60`, `0x146e82892` (in agent_086 range) | "Vertex" | unnamed param-append shape | low-med |
| 0x145f0b4a0 | 101 | scalar deleting dtor: `[rcx]=lea 0x1485860a0` (vptr); frees `[rcx+0x78]` via `0x140fffa60`; `call 0x14102ae60` on `this+0x38`; flags&1→`call 0x140faebf0` edx=0x88 | vtable @0x1485860a0 | scalar deleting destructor (0x88B obj) | high (shape) |
| 0x145f107c0 | 426 | saves rbx/rbp/rsi/rdi/r14; sub rsp,0x60; rbx=rcx; early `call 0x1410ed920` | — | unnamed body | low |
| 0x145f1a5d0 | 290 | cookie `[0x149345ec0]`; calls 0x145ef4750 (in-slice), `0x14134dbd0`, `0x141349a90`, `0x141365880` | "NewObject with empty name can't be used to create default subob…" | unnamed (NewObject guard site) | med (block) |
| 0x145f25b90 | 26 | push rbx; r8=[r8]; `call 0x145f261c0`; ret rax=rbx — tail window also hits `0x14119cbe0` in next fn, not attributed | — | unnamed tiny wrapper | low |
| 0x145f30590 | 456 | cookie; walks via `0x141378950`/`0x141376980` on `[rdi+0x30]`-style ptrs; calls 0x145ef5970, 0x145f2da60 (in-slice) | — | Optimus DI exec/walk helper | low-med |
| 0x145f36270 | 341 | `lea rdx,[0x148563658]`+`call 0x140fa3930` ×2 (Read* name setters); Mask param via `0x1411285c0`; calls 0x145ed7b60 (agent_084), grow `0x140fd5fa0` | "ReadNumVertices", "ReadMask", "Mask" | Optimus AdvancedSkeleton/mask DI registration-execute | med-high |
| 0x145f3cc50 | 214 | sub rsp,0xe0; rdi=rcx,rsi=rdx; calls `0x141112ec0`,`0x1412d7b20`,`0x1411142d0`,`0x1411a4620`,`0x14125b8c0`,`0x1411aa8a0` | — | unnamed (multi-callee head) | low |
| 0x145f4e250 | 2195 | cookie; saves rbx/rbp/rsi/rdi/r12/r13…; early `call 0x1411b1480` | — | unnamed large body | low |
| 0x145f55c80 | 243 | rbx=[rdx]; ebp=0; calls 0x145eed3c0 (agent_084 ctor ptr per 0x145ef1340), release `0x14125b8c0` | — | unnamed wrapper | low |
| 0x145f5e2b0 | 223 | ebp=0; travel-VM pair `call 0x141368d90` + `call 0x141368dc0`; then 0x145f0d890 (in-slice) | — | unnamed (travel-VM property-walk caller) | med (callees) |
| 0x145f646a0 | 159 | movsxd rdi,[rdx+8]; param rec name lea; grow `call 0x140fd5fa0` | "StartOffset" | Optimus param-appender (StartOffset slot) | med |
| 0x145f67340 | 47 | lazy singleton: `[0x1496b3950]`, desc `0x149303010`, `call 0x141350d60`. ("OptimusVariableMetaDataEntry" in pd40 window belongs to next 55B fn ~0x145f67370, not this row) | — | 47B lazy-singleton getter (`0x141350d60`) | high / none |
| 0x145f6b390 | 47 | lazy singleton: `[0x1496b3a60]`, desc `.rdata 0x1485890c0`, `call 0x141350320`. (Groom strings in window belong to following stub) | — | 47B lazy-singleton getter (`0x141350320`) | high / none |
| 0x145f72760 | 162 | rbx=rdx; name/size rec {0x82}; calls `0x142221d30`; grow `call 0x140fd5fa0`; returns shared stub ptr `0x140f815c0` | "Common", "FHairStrandsInstanceCommonParameters" | HairStrands instance-params appender/registrar | med-high |
| 0x145f7b700 | 53 | ecx=0x10; `call 0x14512d210` (alloc); null→ret; `[rax]=lea 0x14858f798` (vptr), `[rax+8]=0x34` | vtable @0x14858f798 | 53B alloc-16 ctor stamp | med (shape) |
| 0x145f8da00 | 269 | new-in-slice 55B-style body: cached time `[0x149303458]`=-1 test, TLS `[0x149711fd8]`; calls 0x145f735a0, finalizer `0x141357390` (builder `lea rcx,[0x145f99c50]`), `0x1433ee000`, `0x1434058a0` | "AnimNode_OffsetRootBone" | AnimGraph OffsetRootBone time-cache getter | med-high |
| 0x145f9abf0 | 55 | test `[0x1496b4218]`; null→prologue `call 0x145f9b680`, `mov rdx,rax`, `lea r8,[0x148592cc8]`, `lea rcx,[0x145f9acf0]` (builder), `call 0x141357390`, store | "CachedFontMeshes" | 55B named lazy-getter (CachedFontMeshes) | high (template) |
| 0x145f9c020 | 211 | cookie; calls 0x145f9ed50, 0x145f9eca0 (in-slice), then vcall `[rax]`, `[rax+8]` | — | unnamed (vcached-dispatch) | low |
| 0x145fa1aa0 | 365 | saves rbx/rbp/rsi/rdi/r12/r13/r14; calls 0x145fa9680 (in-slice), `0x1411b59b0`, `0x140fb91f0` | — | unnamed body | low |
| 0x145fac300 | 905 | no calls in first 40: `mov r9d,[rcx]`; integer mix — `neg`/`shr 0xd`, const `0x9e3779b9`, rounds of shl/shr 8/12/16/5/3/10 xor/sub over r8d/r9d/edx | — | unnamed integer hash/mix (golden-ratio const) | med (shape) |
| 0x145fb4ca0 | 135 | edi=0; calls `0x141323640`, travel-VM `0x141368d90`/`0x141368dc0`, 0x145fb1cd0 (in-slice) | — | unnamed (travel-VM walk caller) | med (callees) |
| 0x145fba2b0 | 47 | lazy singleton: `[0x1496b4690]`, desc `0x149304860`, `call 0x141350d60`. (EFBIK string belongs to 55B fn at 0x145fba310 in same pd40 window) | — | 47B lazy-singleton getter (`0x141350d60`) | high / none |
| 0x145fc04b0 | 397 | saves rbx/rbp/rsi/rdi/r12/r13/r15; calls `0x141131ed0`, `0x144a32c70` (agent_062 range) | — | unnamed body | low |
| 0x145fcef90 | 47 | lazy singleton: `[0x1496b49e0]`, desc `0x14859b4d0`, `call 0x141350320` | — | 47B lazy-singleton getter (`0x141350320`) | high / none |
| 0x145fd0850 | 53 | ecx=0x10; `call 0x14512d210`; `[rax]=lea 0x14859f0f0`, `[rax+8]=0x18` | vtable @0x14859f0f0 | 53B alloc-16 ctor stamp | med (shape) |
| 0x145fd2360 | 417 | saves rbx/rbp/rsi/rdi/r12/r14/r15; early `call 0x141053430` | — | unnamed body | low |
| 0x145fda560 | 297 | saves rbx/rbp/rsi/rdi/r14/r15; calls `0x1412568d0`, `0x141223590`, `0x141223ec0` | — | unnamed body | low |
| 0x145fe31b0 | 146 | edi=0; calls `0x141323c70`, travel-VM `0x141368d90`/`0x141368dc0`, 0x145fd4610 (in-slice) | — | unnamed (travel-VM walk caller) | med (callees) |
| 0x145febda0 | 195 | entry `test r9d,0xff000000; je ret` (no prologue guard); adds 0.5f (`0x146ff0f84`) to float pairs from rdx/r8, `call 0x1460192b0`×2 (agent_086), then `call 0x145fec200` with `[rbx+0x50]=0` | — | unnamed float-pair forwarder (BGRA-flag gated) | med (body) |
| 0x145ffa610 | 308 | rbx=`[rcx+0x1460]` (large this-offset); esi=edx; no calls in first 40 | — | unnamed body | low |

## Shared knowledge (reuse freely)

- **47B lazy-singleton template** (468× split-size; 464 with unwind `0x148c2f424`,
  call rel32 at +0x1e): `sub rsp,0x28; mov rax,[0x1496bxxxx]; test; jne ret;
  lea rdx,descriptor; lea rcx,&global; call INIT; reload; ret`. Verified INIT
  callees slice-wide: **`0x1413508e0` ×175, `0x141350d60` ×154, `0x141350320` ×98,
  `0x1413505e0` ×31, `0x141350bd0` ×6** (all five siblings present; 4 size-47
  non-pattern bodies exist — key on callee+body+unwind, never size). Globals run
  `[0x1496b1d88]…[0x1496b49e0]` sampled; descriptors split `.data 0x14930xxxx`
  vs `.rdata 0x14856xxxx–0x14859xxxx`. `0x141350320` prints as
  `call try.178.141350320.from` in r2 (chunk-label artifact; rel32 confirms).
  **pd40 window-bleed warning:** strings after a 47B `ret` belong to the next
  function (seen at 0x145f67340→55B `OptimusVariableMetaDataEntry`,
  0x145fba2b0→55B `EFBIKBoneLimitType` @0x145fba310 via builder 0x145fba2e0/`0x141350bd0`).
- **55B named lazy-getters** (109× size-55): test global; null→prologue call
  (e.g. prev-slice `0x145ed36b0` — agent_084 owns — at 0x145ef1660
  `EOptimusSkinnedMeshExecDomain`, builder `lea rcx,[0x145ef1630]`; in-slice
  `0x145f9b680` at 0x145f9abf0 `CachedFontMeshes`), `mov rdx,rax; lea r8,"<name>";
  lea rcx,<47B builder>` → finalizer **`0x141357390`** (byte-scan ×108) or sibling
  **`0x1413572c0`** (×29, enum getters e.g. EOptimusSkinnedMeshExecDomain/EFBIKBoneLimitType).
- **174B UClass registration stubs** (84× size-174): verified at `0x145ef1340`
  (`OptimusSkinnedMeshExecDataInterface`, `/Script/OptimusCore`): shared fn-ptrs
  `0x140f814e0`/`0x140f815c0`/`0x141199490`, ctor/dtor ptr pair, `"Engine"`@0x1470060a8,
  tail `call 0x1412243b0` (byte-scan ×102 slice-wide incl. non-174 callers).
  Optimus-range neighbours: check this template before claiming unnamed 174Bs.
- **166B param-appenders** (108× size-166): index=`[rdx+8]`, stack param record
  {name,type,…} (wide lea), grow-if-full via **`0x140fd5fa0`** (byte-scan ×239
  slice-wide), store stride-0x30 record, **return `lea rax,[next appender]`**
  chaining to the next slot (verified: 0x145eef010 `BoneMatrices`→0x145eef170).
  159B variant at 0x145f646a0 (`StartOffset`) shares the grow callee.
- **33B category-name setters** (27×): `push rbx; sub rsp,0x20; lea rdx,<wide name>;
  mov rcx,rbx(=arg2); call 0x140fa3b10; mov rax,rbx; ret` — Optimus DI category
  names: `Debug Draw`@0x145ee3750, `Duplicate Vertices`@0x145ee3780,
  `HalfEdge`@0x145ee37b0 (all verified).
- **135B component-source builders** (11×): twin/triplet at
  0x145ee37e0/3870/3900 = Scene/Skeletal/Skinned `Optimus*ComponentSource`:
  `0x14102a740`×2 (name construction) + `0x1410340d0` (display-name final, r9=wide label).
- **53B alloc-16 ctor stamps** (62×): `ecx=0x10; call 0x14512d210; test; je ret;
  [rax]=vptr; [rax+8]=size/flags` (0x145f7b700 vptr 0x14858f798 fld 0x34;
  0x145fd0850 vptr 0x14859f0f0 fld 0x18). Allocator `0x14512d210` is below-slice
  (agent_078/079 range) — shared.
- **Scalar deleting destructor shape** at 0x145f0b4a0: vptr @0x1485860a0 re-stamp,
  release `[this+0x78]` via `0x140fffa60`, member-init `0x14102ae60` on `this+0x38`,
  flags&1 → sized free `0x140faebf0` edx=0x88. Vtable's other slots live in this
  range (agent_084/085 boundary) — check before claiming its methods unnamed.
- **Cookie** `[0x149345ec0]` xor rsp on most large/stack bodies here.
  **`__chkstk` `0x146e757c0`** confirmed at largest body `0x145f8fbc0`
  (30,422B; `mov eax,0x3290; call`, xmm6–xmm15 saves, `[rcx+0x150]` byte test);
  byte-scan ×25 slice-wide. TLS `gs:[0x58]` pattern ×64 in slice text
  (e.g. 0x145ef9940; 0x145f8da00 uses TLS-index global `[0x149711fd8]` —
  token value not extracted, do not claim `0xfa4` there).
- **Travel-VM pair** `0x141368d90`/`0x141368dc0` (+`0x141323640`/`0x141323c70`)
  at 0x145f5e2b0, 0x145fb4ca0, 0x145fe31b0 — R2_ANCHORS walk reused, property
  bodies not re-derived. Release/alloc/free anchors: `0x140fffa60`, `0x14512d210`,
  `0x140faebf0`, FString assign `0x140fa3b10`, grow `0x140fd5fa0`.
- **Cross-slice callees seen:** `0x145ed36b0`/`0x145ed7b60`/`0x145eed3c0`/
  `0x145eb9030`/`0x145ed7f10` (agent_084), `0x146e82892`/`0x1460192b0`
  (agent_086 — the latter ×2 in 0x145febda0, hand-off note for 086),
  `0x144a32c70` (agent_062), `0x142221d30` (agent_030) from 0x145f72760.
- **Hash/mix body** 0x145fac300 (905B): seed `[rcx]` dword, `0x9e3779b9`,
  shift/xor/sub rounds (13,8,12,16,5,3,10…) — exact algorithm (Jenkins/Murmur
  family) **not** asserted; no calls in first 40 insns.

## Honest negatives

- No `TAT.hpp` symbol names provable (Optimus/HairStrands/AnimGraph/FBIK are
  plugin/engine modules absent from the dump; grep hits are unrelated TAT classes).
- INDEX anchors **not seen** in any tabled head: CVar singleton `[0x14937e3d0]`
  +vcalls, CPUID detectors, fn-quintet, FName callee `0x141135e50`
  (rel32 byte-scan for direct `call 0x141135e50` = ×0 in slice), pure-virtual
  `0x1410b0fb0`, shared tail `0x146e75dac`. Absence claim is head-sampled for
  the symbolic ones; the FName count is a slice-wide byte scan.
- The 219 c3-prev split begins are mixed true entries vs cold/epilogue chunks
  (agents 079/020 caution) — merged count 3,176 is an upper bound; all 45 tabled
  rows are cc-prev begins. Blind-merged 2,961 would swallow twin clones
  (e.g. the 33B/135B triplets at slice head) — do not use it here.
- >4kB bodies (30) got head-only samples; interior claims avoided except where
  a string/vptr/callee was explicitly located in the pd40 window.
- Straddle-out `0x1460008a0` and straddle-in `0x145ee3720` are handed off by VA
  above; neither is tabled by this agent.
