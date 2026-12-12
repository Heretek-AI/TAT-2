# agent_081 — slice 0x145a6c5eb..0x145b8a23d (wave 5)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (RVA records; VA = 0x140000000+RVA; section
VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12B records), merge
chained chunks splitting on prev-byte 0xcc/0xc3, r2 `af`+`pd40`-verify.
Table sizes are the merged `.pdata` sizes (r2 `af` overran on the two
tail-jmp wrappers below). **0 aa-seeds in slice** (aflj.json ∩ slice = ∅,
matches SLICES.md).

## Census

- Raw `.pdata` begins in slice: **4,706**
- **cc/c3-split merged: 2,697 functions** (2,471 prev=0xcc, 222 prev=0xc3, 4 other)
- Size histogram: <32B ×99, 32–63 ×612, 64–127 ×396, 128–255 ×639,
  256–511 ×401, 512–1k ×302, 1k–4k ×223, >4k ×25
- **47B family ×337**, partitioned by INDEX callee quintet (byte-scan of
  rel32 calls): `0x141350320` ×170, `0x1413508e0` ×91, `0x1413505e0` ×60,
  `0x141350d60` ×13, `0x141350bd0` ×2, none ×1
- **174B ×160**: 157 call UClass registrar `0x1412243b0`; only 3 do not
  (`0x145a9b960`, `0x145aba280`, `0x145afbef0` — all tabled below; **size ≠ family proven numerically**)
- **55B ×64**: 47 call enum registrar `0x1413572c0`
- Straddle-in (agent_080 owns): `0x145a6c59f`→`0x145a6cca8` (chunks
  59f–96f–ca1c–cc0d–cca8; only its tail chunks lie in this slice)
- Straddle-out (begins here, tabled below; tail → agent_082):
  `0x145b8a100` (363B, ends 0x145b8a26b, 46B past hi). The 363B clone
  series continues at `0x145b8a270`+ — those are agent_082's.

## Family identification (evidence-backed)

Slice core is **UE5 GeometryCore / ModelingComponents + MeshModelingTools**:
early slice is double-precision geometry (mulsd/movsd bodies, indexed-vertex
stride-24 fetch idiom, DBL_MAX consts), mid/late slice is reflected
registration machinery. Wide-string lea evidence (r2 `pd` resolves these;
ASCII `strings.txt` misses them): `/Script/ModelingComponents`,
`/Script/MeshModelingTools`, class names `BaseVoxelTool`,
`ProceduralStairsToolProperties`, `MeshEditingViewProperties`, enum names
`EBakeTextureBitDepth`, `EBakeTextureSamplesPerPixel`,
`EMarqueeSelectionUpdateType`, plus ASCII `OriginalPosition` and wide
`SelectionChangeMessage`. Grep of `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`
for every discovered string/name: **no matches** (engine plugins, not the
game module) — names below rest on the `.rdata` literals only, stated as such.

## Verified table (r2 af+pd heads, ~40 insns each; 39 rows)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x145a6ccb0 | 499 | calls 0x145a6d800 first; bool dl gates compare `[rbx+0x3b8]` vs `[rbx+0x18]`; walks `[rbx+0x3b0]`/`[+0x3c0]` subobjects, calls 0x1426fd190 | — | geometry helper (DynamicMesh-adjacent) | low |
| 0x145a6eb10 | 389 | clamps/grows dword array at `[rcx+0xf8]` to 6 elems ([+0x18] count); calls 0x145a730a0 (32B, in-slice), 0x145a730c0, memset 0x146e8289e | — | small-array resize-to-6 helper | low-med (shape) |
| 0x145a72330 | 783 | `mulsd` by `[rcx+0xa0/a8/b0]` scale fields over arg3 double3; calls 0x141849360; `addpd` accumulate | — | double3 transform/offset helper | low |
| 0x145a74420 | 86 | loop over `[rcx+0x3c8]` count; bool arg selects call 0x14589fff0 (agent_079 range) vs 0x1458a06d0 | — | per-element dispatch loop | low |
| 0x145a752c0 | 47 | lazy global `[0x14969d9e0]`; miss → `0x1413505e0(rcx=&global, rdx=desc 0x1492ed368)`; desc bytes {0x145a42700, 0, name, name} | `ECSGOperation` (desc+0x10 → 0x1483fd538, file bytes) | enum lazy-getter (5e0-variant): ECSGOperation | med-high |
| 0x145a75320 | 47 | same shape; global `[0x14969dad0]`, desc 0x1492ed128 | `EFlattenCurveMethod` (desc+0x10) | enum lazy-getter (5e0-variant) | med-high |
| 0x145a78c60 | 628 | index math `imul` of `[r14+8]*[r14]*[r14+4]`; walks qword array `[r14+0x20]`, skips nulls | — | mesh index/element iteration helper | low |
| 0x145a7a690 | 8893 | `__chkstk` 0x146e757c0 alloc 0x1020; cookie `[0x149345ec0]`; DBL_MAX consts 0x1470a2828/0x1470a2850; calls 0x142de0720, 0x145aa1600 | — | unnamed largest-class geometry body | low |
| 0x145a81f30 | 442 | TArray copy shape: alloc 0x140fd5c60(count=[rdx+8]), memcpy 0x146e82892, then second array init | — | array copy-constructor helper | low-med (shape) |
| 0x145a8b8f0 | 96 | vertex fetch: id>>9 bucket, id&0x1ff, `lea r8,[rax+rax*2]`, load 24B record `[rdx_pyramid+r9*8+r8*8]`; squared-distance vs `[rcx+8/0x10/0x18]` (subsd/mulsd/addsd) | — | squared-distance-to-indexed-vertex | med (shape) |
| 0x145a8ff40 | 10527 | cookie; at +0x80 `lea rdx,[0x148401820]` "OriginalPosition" (r8d=1) → call 0x1411285c0; earlier calls 0x14189f1f0, 0x1418507c0 | `OriginalPosition` | DynamicMesh attribute processing body (largest in slice) | low-med (family) |
| 0x145a9b960 | 174 | alloc 0x30 via 0x14512d210; vptr `[rdi]=0x1484013f8` (vtable qwords: slot0 0x145a87100, slot1 0x145a9b670, **slot2 = this**, slot3 0x145a9b290); `[rdi+0x10]=rdx`; calls 0x14512d210/0x141862b90/0x14189e4f0/0x145a98f70. No call to 0x1412243b0 | vtable @0x1484013f8 | virtual method (slot 2, vtable-0x1484013f8 class) — 174B non-UClass exception | med (slot) |
| 0x145aa0310 | 51 | calls 0x145a8f840(this, [rdx], [rdx+0x14]) then tail-jmp same callee with [rdx+0x18]; r2 `af` overruns (says 398) into next function — .pdata size 51 | — | double-forward wrapper to 0x145a8f840 | med (shape) |
| 0x145ab0570 | 55 | lazy global `[0x14969dd30]`; miss → rdx=call 0x145ab2620, r8="EBakeTextureBitDepth", rcx=&0x145adb220 (a 47B getter fn), call 0x1413572c0, store result | `EBakeTextureBitDepth` | enum registration stub (55B family) | **high family** |
| 0x145ab06e0 | 55 | same shape; global `[0x14969dd78]`, getter-fn ptr 0x145ab0630 | `EMarqueeSelectionUpdateType` | enum registration stub | **high family** |
| 0x145ab0720 | 174 | lazy global `[0x14969dde8]`; stack args flags 0x10000008 / 8 / size 0x120; rdx="BaseVoxelTool", rcx="/Script/ModelingComponents", r8=&global; two in-slice fn VAs passed on stack (0x145ab8d40, 0x145ab1fb0); call 0x1412243b0 | `BaseVoxelTool`, `/Script/ModelingComponents` (wide) | UClass lazy registration: UBaseVoxelTool | **high** |
| 0x145ab2620 | 47 | lazy global `[0x14969dda8]`; miss → **`0x141350bd0`** (rare variant, ×2 slice-wide), desc .rdata 0x148407b40 {0x148407b60, 0, 0x1000000000}; this getter is the rdx source for all 55B enum stubs | descriptor @0x148407b40 (shape differs from 5e0 descs; no plain name at +0x10) | package/descriptor getter feeding 55B enum stubs (bd0-variant) | med |
| 0x145ab63f0 | 2012 | cookie; refcount `lock inc`/`lock xadd [rax+8]`; calls 0x1410e81f0; lea 0x145ac8c00 passed | — | refcounted-object helper | low |
| 0x145aba280 | 174 | alloc 0xb0 via 0x14512d210; vptr 0x14840eb40; zero-inits subobject at +0x10 (many [rcx+..]=0), `[rcx+0x2c]=2, [+0x30]=1`; call 0x14193f540. No UClass call | vtable @0x14840eb40 | object factory/ctor helper — 174B non-UClass exception | med (shape) |
| 0x145abc530 | 8841 | cookie; `[rsi]=0x14840e868` vptr-set early; vcall `[rax+0xa38]` via `[r14]`; inits `[rsi+0x228/0x238/0x240…]`; calls 0x143b726b0, 0x142b79570 | vtable @0x14840e868 | large ctor-like body (vtable-0x14840e868 class) | low-med |
| 0x145ac1150 | 227 | UV-style clamp: divsd by int dims `[r9+0x50/54]` (cvtdq2pd), range-check 0..1.0 (const 0x146fdc128), minsd clamp, cvttsd2si ×2, index `rdx+rcx`, record stride ×3 qwords | — | normalized-UV → texel/index lookup | med (shape) |
| 0x145acc290 | 212 | alloc 0x18 via 0x14512d210, zero 3 qwords; appends ptr into array `[rbx]` at count `[rbx+8]` (grow call 0x140f99390); bump `[rbx+0x60]` | — | append-to-array helper (alloc 0x18 node) | low-med (shape) |
| 0x145adb310 | 644 | branches to calls **0x141368d90 / 0x141368dc0** (the R2_ANCHORS property-walk pair); `[rdx+0x38/0x40]=0` init | — | object/property-walk consumer | low-med |
| 0x145adfe20 | 1882 | float3 midpoint/delta: addss/subss on `[rcx]` vs `[rdx]` triples, xmm6–xmm15 saves | — | float3 lerping/segment helper | low |
| 0x145af4610 | 191 | **deleting-dtor shape**: vptr `[rcx]=0x14841b7a8` (=vtable slot0 is this fn), MI vptr `[rcx+0x28]=0x14841ba78`, releases 3 subobjects via 0x140f82250+0x140fffa60, resets `[rbx+0x28]=0x1472fd898`, calls base 0x14134a6b0; flags&1 → sized delete 0x140faebf0 | vtables @0x14841b7a8 / @0x14841ba78 | scalar deleting destructor (MI class) | **high (shape)** |
| 0x145afbef0 | 174 | resets `[rdi+0x630]=-1`, `[rbx+0x30]=-1` etc, calls 0x14357ebe0 ×3, tail-jmp 0x145ac9750; r2 `af` overruns (says 265) — .pdata 174. No UClass call | — | teardown/reset helper — 174B non-UClass exception | low-med |
| 0x145b06670 | 321 | refcount release pattern ×3: call 0x141360770 on swapped-out ptrs; calls 0x14100b360, 0x141378d20, 0x141376980 | — | shared-ptr release/assign helper | low |
| 0x145b1c030 | 1865 | cookie; double fields `[rcx+0x130..0x148]` loaded into xmm2/3/6; sign-mask xorps `[0x146ff3fd0]`; 1.0 const 0x146fdc128 | — | double-precision geometry body | low |
| 0x145b2d2d0 | 243 | calls 0x141365720; then **0x141368d90/0x141368dc0** pair (same as 0x145adb310); cmovne selects `[var_20h]` vs const 0x146fd9b80; call 0x140fa2d40 | — | property-walk consumer | low-med |
| 0x145b3a550 | 980 | vcall `[rax+0x38]`; same indexed-vertex fetch as 0x145a8b8f0 (id>>9, id&0x1ff, stride-24 record) into `[var_30h]` | — | geometry query body (vertex fetch) | low-med |
| 0x145b4e390 | 385 | compares `[rbp+0x480]` vs `[rcx+0x1e8]` version dword; calls 0x141773800 ×3 on `[rcx+0xf8/+0x148/+0x198]`; vcall `[rdx+0x2f0]`; wide "SelectionChangeMessage" lea into stack msg, call 0x14102a740 | `SelectionChangeMessage` (wide @0x148423b50) | selection-change notify/rebroadcast | med |
| 0x145b60180 | 328 | vcalls `[rax+0xaa0]`, `[rax+0xab0]`; sums `[rax+0x214]+[rax+0x218]` → `[rdi+0x70]`; conditional call 0x145b681e0 (in-slice); tail-jmp 0x145b5d250 | — | tool/component refresh helper | low |
| 0x145b72240 | 113 | `EnterCriticalSection`/`LeaveCriticalSection` (KERNEL32 import thunks); alloc 0x28 via 0x140fa9f10; vptr base-then-derived store (`[rax]=0x146fdb068` immediately overwritten by `[rax]=0x148425e98`); copies `[rdi+0x10/0x18/0x20]` | vtable @0x148425e98 | locked clone/copy helper (alloc 0x28) | med (shape) |
| 0x145b82510 | 47 | lazy global `[0x14969f7e8]`; miss → **`0x141350320`** (common variant), desc .rdata 0x14842c570 {0x145b836d0, 0, 0x14842c560, 0x14842c4e8} (no plain name string at +0x10 — points to other descs) | descriptor @0x14842c570 | lazy descriptor getter (320-variant) | med family / low name |
| 0x145b82540 | 174 | lazy global `[0x14969f768]`; stack size arg 0xd8; rdx="ProceduralStairsToolProperties", rcx="/Script/MeshModelingTools"; passed fns 0x145b884e0 (in-slice), 0x145b8f140 (082 range); call 0x1412243b0 | `ProceduralStairsToolProperties`, `/Script/MeshModelingTools` (wide) | UClass lazy registration | **high** |
| 0x145b85d30 | 174 | lazy global `[0x14969f5b8]`; size 0xf8; rdx="MeshEditingViewProperties", rcx="/Script/MeshModelingTools"; passed fns 0x1459c6cc0 (agent_080 tail), 0x145b8e1a0 (agent_082); call 0x1412243b0 | `MeshEditingViewProperties`, `/Script/MeshModelingTools` (wide) | UClass lazy registration | **high** |
| 0x145b898c0 | 328 | alloc 0x20 via 0x140fa9f10; `[rbx]=0x146fdb068` then `[rbx]=0x14844a7b0`; `[rbx+0x10]=call 0x140fabde0()`; `[rbx+0x18]=[r14]`; vcall `[rax+0x30]` gate | vtable @0x14844a7b0 | delegate/clone object maker (328B series) | med (shape) |
| 0x145b89b60 | 328 | byte-twin of 0x145b898c0 — identical shape, only vptr differs (`0x14844a748`, Δ0x68) | vtable @0x14844a748 | delegate/clone object maker (twin) | med (shape) |
| 0x145b8a100 | 363 | alloc 0x28 (vs 0x20 above); vptr `0x146fdb068`→`0x14844a950`; `[rbx+0x18]=0` then call 0x141372ae0; `[rbx+0x20]=[r14]`; straddle-out (ends 0x145b8a26b > hi) | vtable @0x14844a950 | delegate/clone maker (363B series head; series continues in 082) | med (shape) |

## Shared knowledge (reuse freely)

- **174B UClass registration shape (157× in slice):** `sub rsp,0x78`;
  lazy global check; stack-passed args at `[r11-0x28..0x40]` incl. flags
  `0x10000008`, `8`, and class-size dword (0x120 BaseVoxelTool, 0xd8
  ProceduralStairsToolProperties, 0xf8 MeshEditingViewProperties sampled);
  rdx = wide class name, rcx = wide `/Script/<Pkg>`, r8 = &global;
  two fn VAs passed on stack (one is typically the *next* 174B stub);
  tail/store via callee **`0x1412243b0`** (INDEX anchor, confirmed as the
  registrar here; r2 sometimes mislabels the constant fn VAs 0x140f814e0 /
  0x140f815c0 with bogus symbols — relocs not applied, treat as raw VAs).
  Wide names sit in `0x14840xxxx`–`0x14843xxxx` .rdata (packages at
  0x148405db0 ModelingComponents, 0x148434f90 MeshModelingTools).
- **47B lazy-getter family (337×)**, all: `sub rsp,0x28`; test global;
  miss → callee(global=&g, desc) with callee ∈ INDEX quintet
  {0x141350320 ×170, 0x1413508e0 ×91, 0x1413505e0 ×60, 0x141350d60 ×13,
  0x141350bd0 ×2}. **5e0-variant descriptors live in .data** at
  `0x1492edxxx` with layout {shared fn **0x145a42700** (agent_077/078
  range — enum registration body, cross-slice), 0, name-ptr, name-ptr};
  sampled names: ECSGOperation, ECombineCurvesMethod, EFlattenCurveMethod.
  **320-variant descriptors live in .rdata** {fn, 0, desc-ptr, desc-ptr}
  (no plain name at +0x10). **bd0-variant** (only 2, incl. 0x145ab2620)
  descriptor shape differs ({.rdata self+0x20, 0, 0x1000000000}).
- **55B enum-registration stub shape (47× call 0x1413572c0):** lazy global
  `[0x14969dxxx]`; miss → rdx = call **0x145ab2620** (the bd0 getter above),
  r8 = wide enum name lea, rcx = &a 47B getter fn (e.g. 0x145adb220,
  0x145ab0630 are themselves 47B stubs); call 0x1413572c0; store rax→global.
  Globals cluster `0x14969dd30/0x14969dd48/0x14969dd78` in samples.
- **Indexed-vertex fetch idiom (GeometryCore):** `bucket = id>>9`,
  `off = id&0x1ff`, `lea r,[off+off*2]`, record = 24B at
  `[table[bucket] + r*8]` (double3). Seen at 0x145a8b8f0 (distance²) and
  0x145b3a550 — reuse to spot DynamicMesh3 vertex access anywhere.
- **328B/363B clone series** at slice tail (`0x145b898c0`…continues past
  0x145b8a100 into agent_082): alloc via 0x140fa9f10 (sizes 0x20/0x28),
  vptr install `0x146fdb068`→derived (0x14844a748/7b0/950…),
  `[obj+0x10]=0x140fabde0()`, vcall `[rax+0x30]` gate. Twins differ *only*
  in vptr constant — split-on-cc already handled them correctly here.
- **Property-walk pair 0x141368d90 / 0x141368dc0** (R2_ANCHORS travel-VM
  targets at 0x14501d6b0) reused verbatim at 0x145adb310 and 0x145b2d2d0.
- **Security cookie `[0x149345ec0]`** and **`__chkstk` 0x146e757c0**
  (INDEX anchors) confirmed in large bodies here (0x145a7a690 allocs 0x1020
  via chkstk). INDEX CVar singleton `[0x14937e3d0]`, FName 0x141135e50,
  shared tail 0x146e75dac, TLS 0xfa4: **none appeared** in sampled heads.
- **Vtables (reloc-RVA stored, read from file):** 0x1484013f8 (slot2 =
  0x145a9b960), 0x14840eb40 (0x145aba280), 0x14840e868 (0x145abc530 set),
  0x14841b7a8+MI 0x14841ba78 (0x145af4610 deleting dtor),
  0x148425e98 (0x145b72240), 0x14844a748/7b0/950 (328/363B series).
- **External callees seen:** 0x1412243b0 (UClass registrar), 0x1413572c0
  (enum registrar), 0x141350320/5e0/8e0/d60/bd0 (INDEX 47B quintet),
  0x141368d90/dc0 (walk pair), 0x140fa9f10 (sized alloc), 0x140fabde0,
  0x140fd5c60, 0x140f99390, 0x14512d210 (alloc 0x30/0xb0/0x18 in samples),
  0x146e82892/0x146e8289e (memcpy/memset thunks), 0x140faebf0 (sized delete).

## Honest negatives

- No `TAT.hpp` names provable for *any* function here (grep ∅ for all
  discovered literals; engine-plugin code, not the game module dump).
  Class/enum names rest solely on the wide `.rdata` literals quoted.
- 320-variant 47B descriptors point at other descriptors — no plain name
  string recovered; those 170 getters stay unnamed beyond family.
- The >1kB bodies (223+25) got head-only samples; interior claims avoided
  except the explicitly located `OriginalPosition` lea at 0x145a8ff40+0x80.
- r2 `af` overran `.pdata` ends on tail-jmp wrappers 0x145aa0310 (af 398 vs
  .pdata 51) and 0x145afbef0 (af 265 vs .pdata 174) — table sizes are the
  merged `.pdata` sizes. Likewise 222 c3-prev merged entries slice-wide
  may include cold chunks of predecessors (cf. agent_079 caution); counts
  above are upper bounds for true entries in the c3 subset.
- `OriginalPosition` (0x145a8ff40) is the only ASCII string among sampled
  heads; agent_080 (xatlas tail / geometry head) and agent_082 (363B series
  continuation + passed-fn VAs 0x145b8d40/0x145b8e1a0/0x145b8f140) should
  cross-check the geometry→registration transition around 0x145a9xxxx–0x145abxxxx.
