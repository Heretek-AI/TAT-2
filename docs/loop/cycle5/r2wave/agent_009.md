# R2 WAVE — agent_009 shard (manual RE, r2 only)

- Slice (SLICES.md authoritative): `agent_009` VA `[0x140a0cee1, 0x140b2ab33)`, size `0x11dc52`
- Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- aa-seeds in slice: **0/0** (aflj.json ∩ slice = ∅; verified by parsing `aflj.json`)
- Method: `.pdata` RUNTIME_FUNCTION scan of the slice (88 entries whose Begin lies in-slice)
  used to prioritize candidates, then every row below Tier-1 was validated with
  `timeout 120 r2 -q -e scr.color=0 -c 'aa; af @ VA; pd 40 @ VA' <exe>` (batches A–H,
  output files `/tmp/opencode/agent009_batch*.txt`). A linear `pd 150 @ 0x140a6d2d0` scan
  decoded the stub cluster; full-body `pdf ~ lea` scans were run for `0x140a13830` (batch E)
  and `0x140a6d8b0` (batch H). `lea` targets were mapped VA→file-offset via `sections.txt`
  (.rdata: `off = VA − 0x146fa2000 + 0x6fa1400`) and checked against `/tmp/opencode/r2wave/strings.txt`.
- Boundary note: slice start `0x140a0cee1` lies inside `.pdata` function
  `0x140a06930–0x140a1382b` (belongs to agent_008's range); `pd 40 @ 0x140a0cee1` was sampled
  (batch D) but the function is not claimed here.
- Confidence key: **boundary** = confidence the address is a true function start with the stated size.
  Kernel identity is UNVERIFIED for every large AVX function (no strings, no header symbols) — see negatives.

## Tier 1 — r2-validated functions (46 starts: 44 `.pdata` + 2 gap leaf kernels)

| addr | size | evidence (r2 `af`+`pd 40`, first insns) | strings / lea targets | candidate name | confidence |
|---|---|---|---|---|---|
| 0x140a13830 | 0xc92f | `push rbp;r15;r14;r13;r12;rsi;rdi;rbx; sub rsp,0xb98; lea rbp,[var_80h]; vmovaps xmm15..6 spills; and rsp,-32` | full-body lea: `0x147acd010`, `0x147accff0` (dword tables, NOT strings — see SK-4); calls in-slice `0x140aee830`,`0x140af09b0`,`0x140aef780` (batch F) | AVX kernel, ISA-dispatched family (identity UNVERIFIED) | boundary High; identity — |
| 0x140a20160 | 0xc96a | `push rbp;r15;r14;r13;r12;rsi;rdi;rbx; …` (same shape as a13830) | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140a2cad0 | 0xc05b | `push r15;r14;r13;r12;rsi;rdi;rbp;rbx; …` (rbp pushed 7th) | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140a38b30 | 0x9f0c | `push r15;r14;r13;r12;rsi;rdi;rbp;rbx; …` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140a42a40 | 0xa48f | `push r15;r14;r13;r12;rsi;rdi;rbp;rbx; …` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140a6d2d0 | 0x197 | `push rsi;rdi;rbx; sub rsp,0x20; mov eax,1; cpuid; mov eax,7; xor ecx,ecx; cpuid; …; xgetbv; pand xmm,[0x147122e70]/[0x147122e80]` (linear pd 150, batch E) | xmm masks `0x147122e70`,`0x147122e80`; no strings | CPU ISA-level detector (descriptive only; no symbol evidence) | boundary+behavior High |
| 0x140a6d470 | 0x22 | `sub rsp,0x28; cmp dword [0x14922fcb8],-1; je …; call 0x140a6d2d0; mov [0x14922fcb8],eax; ret` | — | lazy-cached ISA-level getter (cache lock sentinel −1 at `0x14922fcb8`) | High |
| 0x140a6d4a0 | 0x142 | `push r15;r14;r12;rsi;rdi;rbp;rbx; sub rsp,0x70; … call 0x140a6d470; mov eax,[0x14922fcb8]; cmp eax,7; jl fallback` | — | ISA-check consumer/dispatcher stub | Med-High (call+compare in first 40) |
| 0x140a6d8b0 | 0x5172 | `push rbp;r15;r14;r13;r12;rsi;rdi;rbx; …` | first-40: `0x147acd390`,`0x147acd3b0`; full-body (batch H): also `0x147acd110`,`0x147acd128`,`0x147acd140`,`0x147acd158` (all dword tables) | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140a87610 | 0x5389 | `push rbp;r15;r14;r13;r12;rsi;rdi;rbx; …` | `0x147acd690`,`0x147acd6b0` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140a94ba0 | 0x5389 | `push rbp;r15;r14;r13;r12;rsi;rdi;rbx; …` | `0x147acd690`,`0x147acd6b0` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140aa2130 | 0x9383 | `push rbp;r15;r14;r13;r12;rsi;rdi;rbx; …` | `0x147acd9c0`,`0x147acd9e0` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140aab4c0 | 0x67f2 | `push rbp;r15;r14;r13;r12;rsi;rdi;rbx; …` | `0x147acda00`,`0x147acda20` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140acea50 | 0x8069 | `push r15;r14;r13;r12;rsi;rdi;rbp;rbx; …` | `0x147acdb70`,`0x147acdb90` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140aeddd0 | 0x197 | identical prologue/body shape to 0xa6d2d0 (`mov eax,1; cpuid; mov eax,7; cpuid…`) | xmm masks (same) | CPU ISA-level detector, copy 2 | High |
| 0x140aeece0 | 0x8d4 | `sub rsp,0x108; vmovapd [rsp+0xf0],xmm15; … xmm9` spills, no GP pushes | none in first 40 | SIMD kernel, mid-cluster (identity UNVERIFIED) | boundary High; identity — |
| 0x140aefd20 | 0xb9e | `sub rsp,0x108; vmovapd … spills` (same prologue as aeece0) | none in first 40 | SIMD kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140af1030 | 0x717 | `sub rsp,0x98; movapd xmm14..8 spills` | none in first 40 | SIMD kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140af1c50 | 0x197 | CPUID stub, copy 3 (same bytes at head as a6d2d0) | — | CPU ISA-level detector, copy 3 | High |
| 0x140af54a0 | 0x1783 | `push rbp; sub rsp,0x2b0; lea rbp,[var_80h]; vmovaps spills` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140af8f00 | 0xc37 | `push rbp; sub rsp,0x250; lea rbp,[var_80h]; vmovaps spills` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140afe920 | 0x21ad | `sub rsp,0x268; movaps xmm15..9 spills` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b00ad0 | 0x203f | `sub rsp,0x268; movaps xmm15..9 spills` (same prologue as afe920) | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b04f90 | 0x197 | CPUID stub, copy 4 | — | CPU ISA-level detector, copy 4 | High |
| 0x140b053d0 | 0x352c | `push r15;r14;r13;r12;rsi;rdi;rbp;rbx; …` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b0be30 | 0x3537 | `push r15;…;rbp;rbx; …` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b128b0 | 0x4bc7 | `push r15;…;rbp;rbx; …` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b17480 | 0x4bc7 | `push r15;…;rbp;rbx; …` (exact size twin of b128b0) | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b1c050 | 0x34d6 | `push r15;…;rbp;rbx; …` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b22a10 | 0x197 | CPUID stub, copy 5 | — | CPU ISA-level detector, copy 5 | High |
| 0x140b22be0 | 0x361 | `push r15;…;rbp;rbx; sub rsp,0x98; … call 0x140b22bb0; mov eax,[0x14923afb0]; cmp eax,7; jl fallback` | — | ISA dispatcher consumer (calls its own cached getter, gates on level ≥7) | Med-High |
| 0x140b22f50 | 0xcf0 | `sub rsp,0x118; vmovapd xmm15..9 spills` | none in first 40 | SIMD kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b24930 | 0x2a0e | `sub rsp,0x418; vmovaps xmm15..9 spills` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b27340 | 0x1626 | `sub rsp,0x3f8; vmovapd/vmovaps xmm15..9 spills` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140b28970 | 0x37be | `push r15;…;rbp;rbx; …` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140a72a30 | 0x3e37 | `push rbp;r15;r14;r13;r12;rsi;rdi;rbx; …` | `0x147acd3d0`,`0x147acd3f0` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140a7a760 | 0x5172 | `push rbp;…` (size twin of a6d8b0) | `0x147acd390`,`0x147acd3b0` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140ac1950 | 0x67f2 | `push rbp;…` (size twin of aab4c0) | `0x147acda00`,`0x147acda20` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140ae6480 | 0x3c55 | `push r15;…;rbp;rbx; …` | `0x147acdbb0`,`0x147acdbd0` | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140af2d10 | 0xcfb | `push rbp; sub rsp,0x1b0; lea rbp,[var_80h]; vmovapd xmm11..7 spills` | none in first 40 | AVX kernel (identity UNVERIFIED) | boundary High; identity — |
| 0x140aedf70 | 0x22 | `sub rsp,0x28; cmp dword [0x14922fcbc],-1; je call 0x140aeddd0; mov [0x14922fcbc],eax; ret` | — | lazy-cached ISA-level getter, copy 2 | High |
| 0x140af1df0 | 0x22 | same shape, cache at `0x14922fcc0`, calls `0x140af1c50` | — | lazy-cached ISA-level getter, copy 3 | High |
| 0x140b05130 | 0x22 | same shape, cache at `0x14922fcc4`, calls `0x140b04f90` | — | lazy-cached ISA-level getter, copy 4 | High |
| 0x140b22bb0 | 0x22 | same shape, cache at `0x14923afb0`, calls `0x140b22a10` | — | lazy-cached ISA-level getter, copy 5 | High |
| 0x140aee380 | 0x3d4 (r2 `af` size 980; NO `.pdata` entry) | `mov eax,edx; and eax,-8; jle …; vmovapd ymm0,[0x147acdc20]; vmovapd ymm1,[0x147acdc00]; vmovdqa ymm4,[0x147126ac0]; EVEX vmovupd ymm16..26 {k1}/{k2}` — leaf, no stack frame, no calls seen in first 40 | ymm consts `0x147acdc00`,`0x147acdc20`,`0x147126ac0` | AVX-512 leaf kernel (identity UNVERIFIED) | Med-High (CC-padded aligned start + r2 af/pd; no `.pdata`) |
| 0x140aee830 | 0x3d4 (r2 `af` size 980; NO `.pdata` entry) | byte-twin of aee380 (`mov eax,edx; and eax,-8; …` same lea consts, EVEX ymm16..26) | same consts | AVX-512 leaf kernel twin (identity UNVERIFIED) | Med-High |

### Detector behavior (evidence for the 0x197/0x22 rows)

Linear `pd 150 @ 0x140a6d2d0` (batch E): `mov eax,1; cpuid` (saves ECX→r8d, EDX→r9d);
`mov eax,7; xor ecx,ecx; cpuid` (EBX→r10d, ECX→edi, EDX→esi); if EAX>0 `mov eax,7; mov ecx,1; cpuid`
(EAX→r11d). Then `test r8d,0x8000000` (leaf-1 ECX AVX bit 28) → je fail;
`mov eax,r10d; and eax,0x10020; cmp eax,0x10020` (leaf-7.0 EBX bits 5+16 = AVX2+AVX512F) → jne fail;
`xor ecx,ecx; xgetbv; not eax; test al,0xe6` (OSXSAVE/YMM/ZMM state) → jne fail.
Feature bits are then folded with `pand` masks `0x147122e70`/`0x147122e80`, `pcmpeqd`-compared,
and combined (`sete/and`) into a level; code materializes `9` and `level+7` (`lea edx,[rax+7]`,
`mov edi,9; cmove edi,edx` ×3). Callers gate with `cmp eax,7; jl fallback` (0xa6d4a0, 0xb22be0 —
verified). Exact return encoding beyond "≥7 ⇒ high ISA level" was not fully traced — **not claimed**.

## Tier 2 — `.pdata` starts in slice, NOT individually r2-validated (44)

Boundaries are from the PE `.pdata` directory only (no `pd` run for these);
sizes are End−Begin. Treat as candidates for a follow-up pass.

0x140a4ced0 (0xc05b), 0x140a58f30 (0x9f0c), 0x140a62e40 (0xa48f), 0x140a6d5f0 (0x162),
0x140a6d760 (0x142), 0x140a76870 (0x3ee3), 0x140a7f8e0 (0x3e37), 0x140a83720 (0x3ee3),
0x140a8c9a0 (0x40da), 0x140a90a80 (0x411a), 0x140a99f30 (0x40da), 0x140a9e010 (0x411a),
0x140ab1cc0 (0x68fd), 0x140ab85c0 (0x9383), 0x140ac8150 (0x68fd), 0x140ad6ac0 (0x3c55),
0x140ada720 (0x3ce8), 0x140ade410 (0x8069), 0x140aea0e0 (0x3ce8), 0x140aedfa0 (0x137),
0x140aee0e0 (0x154), 0x140aee240 (0x137), 0x140aef780 (0x4c4), 0x140af09b0 (0x60e),
0x140af1820 (0x3c7), 0x140af1e20 (0x67), 0x140af1e90 (0x67), 0x140af1f00 (0xe03),
0x140af3a10 (0xdc1), 0x140af47e0 (0xcb9), 0x140af6c30 (0x1609), 0x140af8240 (0xcb4),
0x140af9b40 (0x1a5b), 0x140afb5a0 (0x1828), 0x140afcdd0 (0xdcf), 0x140afdba0 (0xd7c),
0x140b02b10 (0x126a), 0x140b03d80 (0x120d), 0x140b05160 (0x14d), 0x140b052b0 (0x115),
0x140b08900 (0x352c), 0x140b0f370 (0x3537), 0x140b1f530 (0x34d6), 0x140b23c40 (0xcf0).

Unattributed `.pdata` gaps (>0x30) in slice (leaf-code candidates, only the first was sampled):
`0x140aee377–0x140aeece0` (= the two Tier-1 gap kernels + padding),
`0x140aef5b4–0x140aef780`, `0x140aefc44–0x140aefd20`, `0x140af08be–0x140af09b0`,
`0x140af0fbe–0x140af1030`, `0x140af1747–0x140af1820`, `0x140af1be7–0x140af1c50`.
No CC/nop pad-boundary was found inside the smaller gaps by byte scan; starts there are unknown.

## Shared knowledge (for other agents)

- **SK-1 (.pdata-first beats CC-prologue scan here):** `.pdata` (paddr `0x936d200`, 12-byte entries)
  yields 88 function begins in this slice, all 16-aligned, covering `0x1177b1` of `0x11dc52` bytes.
  A naive "≥2×`0xCC` before 16-aligned address" scan finds only 22 candidates (21 of them real
  `.pdata` starts) because most functions here begin immediately after the previous `ret`.
  Recommend: `.pdata` scan to prioritize, then r2 `af`+`pd` to validate (as done above).
- **SK-2 (ISA-dispatch cluster = reusable anchors):** five copies of the CPUID detector (`0x197` B)
  at `0x140a6d2d0`, `0x140aeddd0`, `0x140af1c50`, `0x140b04f90`, `0x140b22a10`, each with a `0x22`-byte
  lazy-cache wrapper caching into its OWN `.data` dword — `0x14922fcb8`, `0x14922fcbc`, `0x14922fcc0`,
  `0x14922fcc4` (four consecutive dwords!) and `0x14923afb0`. Wrapper sentinel idiom:
  `cmp dword [cache],-1; je call detector; … mov [cache],eax; ret`.
  Consumers call the wrapper then `cmp eax,7; jl fallback` (verified at `0x140a6d4a0`, `0x140b22be0`).
  The five detector copies are near-byte-identical (copy pair a6d2d0/aeddd0 differs in only 6/407 bytes).
- **SK-3 (template replication):** the big AVX kernels come in exact-size families, e.g.
  `(0xc05b,0x9f0c,0xa48f)×2`, `(0x5172,0x3e37,0x3ee3)×2`, `(0x5389,0x40da,0x411a)×2`,
  `(0x9383,0x67f2,0x68fd)×2`, `(0x8069,0x3c55,0x3ce8)×2`, `(0x352c)×2`, `(0x4bc7)×2`, `(0x34d6)×2`,
  `(0xcf0)×2`, plus `(0x197,0x22)×5`. Spot byte-compare: `0xa2cad0` vs `0xa4ced0` (both `0xc05b`)
  differ in only 720/49243 bytes (98.5% identical) — same template, different constants/tables.
  Other agents seeing repeated-size triplets should expect the same pattern (per-type/per-ISA instantiations).
- **SK-4 (shared const pool, NOT strings):** kernels `lea` dword tables in `0x147accff0–0x147acdc20`
  (file-off `0x7acc5f0+`): targets seen `…cff0, …d010, …d110, …d128, …d140, …d158, …d390, …d3b0,
  …d3d0, …d3f0, …d690, …d6b0, …d9c0, …d9e0, …da00, …da20, …db70, …db90, …dbb0, …dbd0,
  …dc00, …dc20`. Raw bytes at e.g. `0x147acd390` = `<4,4,2,4, 4,4,0,0, 4,3,3,1…>` int32s (values 0–4),
  `0x147acdc00/20` are ymm-width constants loaded by `vmovapd`. No `strings.txt` line starts at any of
  these file offsets — do not chase them as string anchors. The `pand` masks at `0x147122e70/e80`
  belong to the CPUID detector.
- **SK-5 (no-`.pdata` leaf kernels exist):** `0x140aee380` and `0x140aee830` (980 B each, AVX-512 EVEX,
  `ymm16–26`, `{k1}/{k2}` opmask writes, entered via `mov eax,edx; and eax,-8`) have NO `.pdata` entry
  (leaf, no stack frame). `0x140a13830` calls `0x140aee830` (batch F `pdf ~ call` lines; the four
  detector calls in that batch came from the wrapper `pd` sections, not from a13830).
  Interior points `0x140aee490`/`0x140aeec00` are inside these bodies, NOT separate starts
  (initial CC-scan false positives, corrected by r2 `af` sizes).

## Honest negatives

- aa-seeds covered: **0/0** — this slice has no seeds; all Tier-1 rows are new candidates.
- **No string anchors found in this slice:** no validated function's first-40 window `lea`s any
  `strings.txt` string; full-body `lea` scans of the two largest sampled kernels (`0xa13830`, `0xa6d8b0`)
  found only the SK-4 dword/ymm constant tables and stack locals. No candidate name below is based on a string.
- `grep -i 'cpuid|GetCPU|CPUFeature|avx' tools/ue4ss/output/CXXHeaderDump/TAT.hpp` → **empty**.
  No UE-side symbol name is claimed for the detector/wrappers/kernels; descriptive names only.
- Identity of the AVX kernel families is **UNVERIFIED** (could be a vendored SIMD math/physics/geometry
  library with runtime ISA dispatch; not determinable from prologues + first-40 alone). Do not label them
  Chaos/Geometry/etc. without deeper body analysis.
- Tier-2 rows (44) and the six small `.pdata` gaps have **no r2 validation** — boundaries only.
- The detector's exact return-value encoding was only partially traced (see above); only the caller-side
  `cmp eax,7` gate is claimed.
- Tier-1 gap kernels aee380/aee830 sizes (980 B) are r2 `af` estimates, not `.pdata` End−Begin.
