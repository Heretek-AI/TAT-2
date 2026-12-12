# agent_079 — slice 0x145830d47..0x14594e999 (wave 4)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (RVA records; VA = 0x140000000+RVA — the
coordinator shorthand "VA 0x149713000" is the section VA, begins are RVAs),
merge chained chunks splitting on prev-byte 0xcc/0xc3, r2 `af`+`pd` verify.
**0 aa-seeds in slice** (aflj.json ∩ slice = ∅).

## Census

- Raw `.pdata` begins in slice: **3,295**
- Blind-merged (prev.end==begin): 1,203 functions
- **cc/c3-split merged: 1,452 functions** (1,247 prev=0xcc, 204 prev=0xc3, 1 other)
- Size histogram: <32B ×131, 32–63 ×65, 64–127 ×158, 128–255 ×208,
  256–511 ×281, 512–1k ×288, 1k–4k ×277, >4k ×44
- Straddle-in (agent_078 owns): `0x145830c40` (270B, ends 0x145830d4e, inside slice by 7B)
- Straddle-out (hand to agent_080): `0x14594e720` (698B, ends 0x14594e9da)
- **c3-split caution:** c3-prev begins are mixed — some are true entries
  (vtable-backed, e.g. 0x14585ed90 below), many are cold/epilogue chunks of
  the preceding function (0x14585a098 jmp-back, 0x14586d487 epilogue+ret,
  0x1458b87ca epilogue, 0x1459181e7 tail-call) that `af` misreads as new
  functions. cc-splits were consistently true entries in samples.

## Family identification (evidence-backed)

Slice core is **xatlas** (GeometryProcessing third-party UV atlas):
only 10 printable-string `lea` refs exist slice-wide and all are xatlas
assert/log strings from `.rdata` 0x1483b6710–0x1483b7148, headed by the
source path `C:\jenkins\tat-release\Engine\Plugins\Runtime\GeometryProcessing\Source\GeometryAlgorithms\Private\ThirdParty\xatlas\xatlas.cpp`.
Float/Vec3-heavy bodies throughout (movaps xmm6–xmm15 saves, addss/minss/
maxss loops, 1.0f/0.5f/0.001f constants at 0x146fdc0d0/0x146ff0f84/
0x146fddf88) corroborate. GTEngine MinimumVolumeSphere strings sit adjacent
in `.rdata` (0x1483b5df0+) but have **zero** lea refs from this slice —
linker adjacency only; do not claim GTE code here. No `TAT.hpp` names are
provable (xatlas is not reflected); candidates below are descriptive.

## Verified table (r2 af+pd heads, 18–40 insns each)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x145830d4e | 1112 | saves xmm10–14; `divss` by count; addss loop stride 0x30 over `[rcx]` vec3 array, count>>2 unroll | — | xatlas vec3-array average helper | low |
| 0x1458311b0 | 1996 | cookie `[0x149345ec0]`; zero-inits `[rcx+0x10/18/20]`; `0xaaaaaaab` mul (÷3 magic); asserts at +0x5a2.. | `sigma2 > sigma1 \|\| equal(sigma1, sigma2, kEpsilon)`, xatlas.cpp path | xatlas chart parameterization (SVD) | med |
| 0x145831980 | 1110 | consts 0.001f/1.0f/0.5f; walks `[rcx]`→`[+0x30]`→`[+0x108]`, `[rcx+8]`→`[+0x20]` | — | xatlas mesh/chart helper | low |
| 0x145831de0 | 287 | minss/maxss loop seeded FLT_MAX (0x1470a2820) / −FLT_MAX (0x1470bd300) over `[rax+0x88]` vec3s | — | AABB/bounds over vec3 array | med (shape) |
| 0x145831f00 | 244 | calls 0x145845090; `lea rbx,[rdi+0x80]` | — | xatlas helper (wrapper) | low |
| 0x145832000 | 1431 | 3 chunks; standard MSVC prologue sub rsp,0xd8 | — | unnamed | low |
| 0x1458325a0 | 494 | calls 0x14583b810 (length) + 0x145836990 (fabs) ×3 on `[rdi]` vec3; assert block via `[0x1492ead70]` log fn ptr | `isNormalized(normal)` line 0x507, `\rASSERT: %s %s %d\n`, xatlas.cpp | xatlas isNormalized assert site / normalize helper | **high family** |
| 0x145832790 | 465 | saves r8d arg3; push r12… | — | unnamed | low |
| 0x145832bf0 | 1536 | movaps-heavy prologue | — | unnamed (xatlas-internal) | low |
| 0x145833610 | 2148 | cookie; lea rbp,[r11−0x198]; sub rsp,0x290; 9 chunks | — | unnamed large xatlas body | low |
| 0x145836990 | 8* | `andps xmm0,[0x146fdc440]` (mask 0x7fffffff/lane) + ret; *not a .pdata begin — leaf thunk reached by call from 0x1458325a0, int3 pad after | — | fabsf thunk | **high** |
| 0x14583b810 | 185 | loads vec3 `[rcx]/[+4]/[+8]`, squares, addss, sqrtss (fallback call 0x146e82a8a); result feeds isNormalized assert above | — | xatlas vec3 length() | med-high |
| 0x14583e320 | 8659 | cookie; log via callback rbx gated by verbose byte `[0x14969ba58]`; many xatlas asserts inside (+0x3a2…+0x21xx) | `Packing %u charts`, `Estimating texelsPerUnit as %g`, `isFinite(scale)`, `texcoord.x >= 0…`, `%u: %f%% utilization` | xatlas PackCharts core | **med-high** |
| 0x145843e10 | 142 | dispatches via `[0x14969ba48]` fn ptr / `[0x14969ba50]` state; `[rbx+0x10]=edi`, `[rbx]=0` | — | xatlas log/callback setter-dispatch | med |
| 0x145845090 | 1041 | movaps xmm6–12 saves; float arg spill `[var_100h]` | — | xatlas helper (callee of 0x145831f00) | low |
| 0x14584b4b0 | 96 | movdqa consts 0x1470f50a0/0x1470a2910; `lea rax,[rcx+0x54]`/`[rax+0x68]` | — | unnamed small helper | low |
| 0x14584ba00 | 92 | callee of vtable method 0x1458975f0 | — | unnamed | low |
| 0x145853720 | 269 | `mov [rcx], lea rax,[0x1483b70a8]` (vptr); `[rcx+0xbc]=0x80` | vtable @0x1483b70a8 | ctor for vtable-0x1483b70a8 class | med (shape) |
| 0x145853e70 | 228 | vptr 0x1483b7610; `[rcx+0x10]=1.0f`; `[rcx+8]=rdx` | vtable @0x1483b7610 | ctor (vtable-0x1483b7610 class) | med (shape) |
| 0x145854420 | 269 | called as base-dtor by 0x14585ed90 | — | base destructor (vtable-0x1483b70a8 class) | med |
| 0x145854830 | 104 | vptr 0x1483b7148; calls 0x140fffa60; vcall `[rax+0x10]` | vtable @0x1483b7148 | ctor/dtor pair member | med (shape) |
| 0x14585ed90 | 52 | deleting-dtor shape: call 0x145854420; if flags&1 → call 0x140faebf0 (operator delete) edx=0x170; vtable[0] of 0x1483b70a8 | — | scalar deleting destructor (size 0x170 obj) | **high (shape)** |
| 0x145860ee0 | 11250 | lea rbp,[rax−0xa48]; huge float body | — | unnamed large xatlas body | low |
| 0x145868050 | 7701 | cookie; lea rbp,[rsp−0xc90]; calls 0x141b41fd0 early | — | unnamed large body | low |
| 0x145869e70 | 12616 | largest in slice; cookie [rbp+0x260]; iterates `[rcx+0xd0]`/`[rcx+0xd8]` stride 0xe8 records | — | unnamed largest body | low |
| 0x14589c050 | 4150 | cookie; interior refcount block at +0x2b4: `[rdi+0x10]=lea 0x1483b7108`, lock inc/xadd `[rdi+8]`, vcall `[rax]` | vtable @0x1483b7108 | shared-ptr/refcount assign inside larger body | med (block) |
| 0x1458975f0 | 2323 | vtable[1] of 0x1483b70a8; `[rcx+0x60]/[+0x68]/[+0x6c]` fields; calls 0x14584ba00 | — | virtual method (vtable-0x1483b70a8 class) | med (slot) |
| 0x1458a7320 | 8355 | EH try-block; float-heavy | — | unnamed large body | low |
| 0x1458ab940 | 1030 | standard prologue, sub via lea rbp,[rsp−0x1a0] | — | unnamed | low |
| 0x1458b36d0 | 187 | callee of 0x14590d310 | — | unnamed | low |
| 0x1458da080 | 69 | calls 0x14188ef30 twice (early) | — | unnamed tiny wrapper | low |
| 0x1458e82b0 | 8987 | 4-arg prologue (rcx,rdx,r8,r9 saved); 7 chunks | — | unnamed large body | low |
| 0x14590d310 | 100 | movsxd rbx,edx; calls 0x1458b36d0 | — | unnamed tiny wrapper | low |
| 0x145918900 | 1069 | cookie; walks `[r8+0x80]/[r8+0x90]`; interior `lea rax,[0x1483b7148]` at +0x308 (same vtable as 0x145854830) | vtable @0x1483b7148 | body constructing/vptr-setting subobject | low-med |
| 0x145920cd0 | 9033 | EH try; calls 0x1418ebbf0 early; 5 chunks | — | unnamed large body | low |
| 0x14593fc00 | 6686 | lea rbp,[rax−0x9b8] large frame | — | unnamed large body | low |
| 0x145941620 | 6847 | lea rbp,[r11−0xa28]; 3 chunks | — | unnamed large body | low |
| 0x14594c470 | 218 | calls 0x14581a4b0 (in agent_078 range — cross-slice callee) | — | unnamed; see agent_078 for callee | low |

## Shared knowledge (reuse freely)

- **xatlas log globals**: fn ptr `[0x14969ba48]`, state `[0x14969ba50]`,
  verbose byte `[0x14969ba58]`; assert/log fn ptr `[0x1492ead70]`
  (value 0x141987ae0 in file). Used by 0x145843e10 / 0x14583e320 /
  0x1458325a0 assert blocks (`lea rcx,"\rASSERT: %s %s %d\n"` pattern).
- **Security cookie** `[0x149345ec0]` xor rsp — same in most large/stack
  bodies here (not INDEX's CVar singleton; none of the INDEX anchors
  — CVar `[0x14937e3d0]`, FName 0x141135e50, tail 0x146e75dac, TLS 0xfa4 —
  appeared in any sampled head).
- **fabsf leaf** 0x145836990 (no .pdata record): `andps xmm0,[0x146fdc440]; ret`.
- **vec3 length** 0x14583b810 (185B): sq-sum + sqrtss, slow path calls
  0x146e82a8a. Paired assert site 0x1458325a0 (`isNormalized`, xatlas.cpp:1287).
- **Vtables in slice** (.rdata, reloc-RVA stored): 0x1483b70a8 (slot0
  0x14585ed90 deleting dtor, size 0x170; slot1 0x1458975f0), 0x1483b7108,
  0x1483b7148, 0x1483b7610 — ctor vptr-setters at 0x145853720/0x145853e70/
  0x145854830. Neighbor agents: these classes' methods span
  0x14585xxxx–0x14589xxxx — check before claiming unnamed bodies there.
- **External callees seen**: 0x140fffa60 (lazy-singleton `[0x1493b43d0]` +
  vcall `[rax+0x48]`, null-this tolerant — memory-free style helper),
  0x140faebf0 (sized operator delete), 0x14188ef30, 0x1418ebbf0, 0x141b41fd0.

## Honest negatives

- No gameplay/UClass names provable; `TAT.hpp` has no xatlas symbols.
- The >4kB bodies (44) got head-only samples; interior claims avoided
  except where a string/vptr ref was explicitly located.
- GTEngine MinimumVolumeSphere: **not** in this slice (0 lea refs) despite
  .rdata adjacency — flagged so neighbors don't double-claim it here.
- `af` on c3-prev cold chunks fabricates functions; merged count 1,452 is
  an upper bound (true-entry count likely nearer blind-merge 1,203 + true
  c3 entries such as vtable-backed 0x14585ed90).
