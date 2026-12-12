# R2 WAVE agent_006 — slice 0x1406b39eb–0x1407d163d (1,159,885 bytes)

Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
base 0x140000000; `.text` VA [0x140001000, 0x146fa2000); `.rdata` VA [0x146fa2000, 0x149172000), paddr 0x6fa1400.
Slice file offsets: 0x6b2feb–0x7d0c3d. Prior shards: none existed at start (no `agent_*.md` in this dir).

## Coverage / method

- aa-seeds in slice: **0/0** (`aflj.json`: 848 seeds total; SLICES.md row agent_006 = 0). Nothing to af+pdf from seeds.
- Prologue hunting was done against the `.pdata` RUNTIME_FUNCTION table
  (file 0x936d200, VA 0x149713000, 12-byte {Begin,End,UnwindInfo} entries):
  **122 distinct function starts** inside the slice, **all 122 are 16B-aligned**,
  sizes 0x22–0x54ac, total coverage 1,159,718 B of 1,159,885 B — gaps between
  consecutive funcs are only 1–15 B (alignment padding, verified). This is the
  authoritative boundary set; every candidate below is a `.pdata` start, and the
  prologue was verified live in r2 (`aa; s <va>; af; pd 35` / `pdf` spot checks) on
  a 37-function stratified sample (every-4th + all small helpers + hub targets).
- Page/region shape: 81 of 122 funcs are VEX/AVX (`c4`/`c5` lead bytes dominate the
  first 1 KiB; e.g. 0x1406b65e0 has 127 such bytes in its first 1K). **This is an
  engine math/vector-kernel region, not game code.** r2 disassembly of the
  flagship func shows `vmovaps`/`vbroadcastss`/`vfmadd231ps` throughout and zero
  string references — matching UE's `FVector`/`FMatrix`/SIMD kernel templates.
- `lea`→string hunt (method step 3): negative by construction — a full byte scan
  of all 122 bodies for RIP-relative `lea` (48/4c/49/4d 8d, mod=00 r/m=101) found
  **no `.rdata` string targets at all** (only 14 stray RIP-relative hits, all to
  non-string data). Strings in this slice: **none reachable**. The only
  RIP-relative operands actually used are VEX float-constant loads (`vbroadcastss
  ymm,[0x...]`), verified at 0x1406b65e0 (44 such sites) and visible in r2 output.
- Candidate names (method step 4): `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`
  contains game classes only (14,341 lines; `Physics`/`Chaos` hits are gameplay
  fields like `FCollisionProfileName`). No engine-kernel symbols exist there, so
  **no candidate names are asserted** — see confidence column. Naming these
  functions requires symbol-bearing evidence (PDB/export/Ghidra), not r2 disasm.

## Verified candidates (37 sampled, prologue verified live in r2)

`af`+`pd 35`/`pdf` verified on each. "sig" = stack signature shape from r2's
`af` var analysis (informative only; r2 var banners are noisy). Called-from =
`.pdata`-validated E8 call targets inside slice bodies (byte scan, targets must
be `.pdata` starts — 62 distinct targets, 0 false positives possible by
construction).

| addr | size | evidence (first bytes / prologue) | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x1406b65e0 | 0x416f | `55 41 57 41 56 41 55 41 54 56 57 53 b8 d8110000` push rbp;r15;r14;r13;r12;rsi;rdi;rbx; `mov eax,0x11d8`; `call 0x146e757c0` (`__chkstk` helper, see below); `sub rsp,rax`; `and rsp,-32` — huge-frame (0x11d8) SIMD kernel; `vmovaps xmm15..xmm6` spills; loads float `[0x1470dd2d0]`=FLT_MIN, `[0x146fdc0d0]`=1.0, `[0x146fef0a0]`=1e-8, `[0x146fef148]`=-1.0, table `[0x1471232c4..]` | none | — (unnamed) | high (addr/size/prologue) |
| 0x1406c6020 | 0x3d61 | `55…` same push chain; `sub rsp,~0x58..` variant (no chkstk call) | none | — | high |
| 0x1406d2530 | 0x416f | same as 0x1406b65e0; twin (204 byte-diffs over 0x416f) | none | — | high |
| 0x1406e1f70 | 0x3d61 | same as 0x1406c6020 | none | — | high |
| 0x1406f0480 | 0x5345 | `55…53 b8 f8..` chkstk variant | none | — | high |
| 0x140703f00 | 0x5210 | `55…4881ec..` sub-rsp variant | none | — | high |
| 0x1407138b0 | 0x5345 | same as 0x1406f0480 | none | — | high |
| 0x140727330 | 0x5210 | same as 0x140703f00 | none | — | high |
| 0x140733680 | 0x3dfc | `41 57 41 56 41 55 41 54 56 57 55 53 4881ec..` (no push rbp; starts push r15) | none | — | high |
| 0x140742620 | 0x3dcb | same push-r15 prologue | none | — | high |
| 0x14074d530 | 0x3dfc | same | none | — | high |
| 0x14075c4d0 | 0x3dcb | same | none | — | high |
| 0x1407602a0 | 0x197 | `56 57 53 4883ec20 b801000000 0fa2` push rsi;rdi;rbx; sub rsp,0x20; `mov eax,1`; `cpuid`; r8d/r9d save — **CPU-feature probe** (cpuid leaf/state setter); code-ref `[0x147122e70]` | none | — | high (cpuid prologue); medium: "CPU feature detect" |
| 0x140760440 | 0x22 | `48 83 ec 28` sub rsp,0x28; `cmp dword [0x149189ec8],-1`; je→call 0x1407602a0; store eax→[0x149189ec8]; ret — **lazy-init guard stub** for the cpuid probe (verified full `pdf`, 9 insns). `.data` global at 0x149189ec8 | none | — | high |
| 0x140760470 | 0x1c4 | `41 57…` push chain; calls 0x140760440 | none | — | high |
| 0x140760640 | 0x2b1 | `41 57…`; calls 0x140760440 | none | — | high |
| 0x140761280 | 0x470 | `41 57…`; calls 0x140760440 | none | — | high |
| 0x1407625e0 | 0x1314 | `55…` push chain | none | — | high |
| 0x140766be0 | 0x13ef | `55…` | none | — | high |
| 0x14076b0c0 | 0xbe3 | `55…`; const `[0x147123d80]`/`[0x147123da0]` (unit-step int tables, see shared knowledge) | none | — | high |
| 0x14076f870 | 0x1dd3 | `55…` | none | — | high |
| 0x140776a70 | 0x2109 | `55…` | none | — | high |
| 0x14077da30 | 0x159e | `55…` | none | — | high |
| 0x140784ba0 | 0x27ed | `55…` | none | — | high |
| 0x14078e5e0 | 0x2da7 | `55…` | none | — | high |
| 0x140797c60 | 0x1cdf | `55…`; also contains the slice's only other RIP-relative hit class | none | — | high |
| 0x1407a08c0 | 0x1a3f | `41 57…` push-r15 prologue | none | — | high |
| 0x1407a7080 | 0x1e01 | `41 57…` | none | — | high |
| 0x1407ad660 | 0x14db | `41 57…` | none | — | high |
| 0x1407b2820 | 0x197 | `56 57 53 4883ec20 b801000000 0fa2` — cpuid probe twin of 0x1407602a0 (9 byte-diffs, all reloc/global-address diffs) | none | — | high |
| 0x1407b29c0 | 0x22 | `48 83 ec 28`; `cmp dword [0x149189ecc],-1`; je→call 0x1407b2820; store—guard stub twin of 0x140760440 (verified full `pdf`) | none | — | high |
| 0x1407b29f0 | 0xfe | `41 56 56 57 55 53 4883ec60…` (pushes r14,rsi,rdi,rbp,rbx) | none | — | high |
| 0x1407b2e40 | 0x116 | `41 57…4883ec50` | none | — | high |
| 0x1407b5320 | 0x2fb5 | `55…` | none | — | high |
| 0x1407bfb90 | 0x2fb5 | `55…` | none | — | high |
| 0x1407c8390 | 0x597 | `41 57 41 56 41 55 41 54 56 57 53 4881ec..`; heavy `vfmadd231ps` in first 1K (FMA kernel); called from 2 slice funcs | none | — | high |
| 0x1407c8930 | 0x4111 | `55…`; called once inside slice | none | — | high |

## Complete `.pdata` function table for the slice (122 entries)

All starts 16B-aligned; end = start+size. Verified-live subset is the 37 above;
the remaining 85 are `.pdata`-authoritative (unverified individually in r2 this
pass — honest gap, see negatives).

| addr | size | | addr | size | | addr | size | | addr | size |
|---|---|---|---|---|---|---|---|---|---|---|
| 0x1406b65e0 | 0x416f | | 0x1406d66a0 | 0x3d87 | | 0x14072e2d0 | 0x1f0a | | 0x14076f870 | 0x1dd3 |
| 0x1406ba750 | 0x3d87 | | 0x1406da430 | 0x3851 | | 0x1407301e0 | 0x349e | | 0x140771650 | 0x1d36 |
| 0x1406be4e0 | 0x3851 | | 0x1406ddc90 | 0x42d6 | | 0x140733680 | 0x3dfc | | 0x140773390 | 0x159e |
| 0x1406c1d40 | 0x42d6 | | 0x1406e1f70 | 0x3d61 | | 0x140737480 | 0x3b6d | | 0x140774930 | 0x213c |
| 0x1406c6020 | 0x3d61 | | 0x1406e5ce0 | 0x31bc | | 0x14073aff0 | 0x365c | | 0x140776a70 | 0x2109 |
| 0x1406c9d90 | 0x26f1 | | 0x1406e8ea0 | 0x3429 | | 0x14073e650 | 0x3fc5 | | 0x140778b80 | 0x1390 |
| 0x1406cc490 | 0x2959 | | 0x1406ec2d0 | 0x41a5 | | 0x140742620 | 0x3dcb | | 0x140779f10 | 0x1dd3 |
| 0x1406cedf0 | 0x3740 | | 0x1406f0480 | 0x5345 | | 0x1407463f0 | 0x1d84 | | 0x14077bcf0 | 0x1d36 |
| 0x1406d2530 | 0x416f | | 0x1406f57d0 | 0x50a2 | | 0x14074a090 | 0x349e | | 0x14077da30 | 0x159e |
| | | | 0x1406fa880 | 0x41d0 | | 0x14074d530 | 0x3dfc | | 0x14077efd0 | 0x213c |
| | | | 0x140748180 | 0x1f0a | | | | |
| | | | 0x1406fea50 | 0x54ac | | 0x140751330 | 0x3b6d | | 0x140781110 | 0x2109 |
| | | | 0x140703f00 | 0x5210 | | 0x140754ea0 | 0x365c | | 0x140783220 | 0x197e |
| | | | 0x140709110 | 0x31bc | | 0x140758500 | 0x3fc5 | | 0x140784ba0 | 0x27ed |
| | | | 0x14070c2d0 | 0x3429 | | 0x14075c4d0 | 0x3dcb | | 0x140787390 | 0x275a |
| | | | 0x14070f700 | 0x41a5 | | 0x1407602a0 | 0x197 | | 0x140789af0 | 0x1cdf |
| | | | 0x1407138b0 | 0x5345 | | 0x140760440 | 0x22 | | 0x14078b7d0 | 0x2e01 |
| | | | 0x140718c00 | 0x50a2 | | 0x140760470 | 0x1c4 | | 0x14078e5e0 | 0x2da7 |
| | | | 0x14071dcb0 | 0x41d0 | | 0x140760640 | 0x2b1 | | 0x140791390 | 0x197e |
| | | | 0x140721e80 | 0x54ac | | 0x140760900 | 0x470 | | 0x140792d10 | 0x27ed |
| | | | 0x140727330 | 0x5210 | | 0x140760d70 | 0x24f | | 0x140795500 | 0x275a |
| | | | 0x14072c540 | 0x1d84 | | 0x140760fc0 | 0x2b1 | | 0x140797c60 | 0x1cdf |
| | | | | | | 0x140761280 | 0x470 | | 0x140799940 | 0x2e01 |
| | | | | | | 0x1407616f0 | 0x1cb | | 0x14079c750 | 0x2da7 |
| | | | | | | 0x1407618c0 | 0x1f4 | | 0x14079f500 | 0x13be |
| | | | | | | 0x140761ac0 | 0xb11 | | 0x1407a08c0 | 0x1a3f |
| | | | | | | 0x1407625e0 | 0x1314 | | 0x1407a2300 | 0x19c1 |
| | | | | | | 0x140763900 | 0x12ab | | 0x1407a3cd0 | 0x14db |
| | | | | | | 0x140764bb0 | 0xbe3 | | 0x1407a51b0 | 0x1eca |
| | | | | | | 0x1407657a0 | 0x1435 | | 0x1407a7080 | 0x1e01 |
| | | | | | | 0x140766be0 | 0x13ef | | 0x1407a8e90 | 0x13be |
| | | | | | | 0x140767fd0 | 0xb11 | | 0x1407aa250 | 0x1a3f |
| | | | | | | 0x140768af0 | 0x1314 | | 0x1407abc90 | 0x19c1 |
| | | | | | | 0x140769e10 | 0x12ab | | 0x1407ad660 | 0x14db |
| | | | | | | 0x14076b0c0 | 0xbe3 | | 0x1407aeb40 | 0x1eca |
| | | | | | | 0x14076bcb0 | 0x1435 | | 0x1407b0a10 | 0x1e01 |
| | | | | | | 0x14076d0f0 | 0x13ef | | 0x1407b2820 | 0x197 |
| | | | | | | 0x14076e4e0 | 0x1390 | | 0x1407b29c0 | 0x22 |
| | | | | | | | | | 0x1407b29f0 | 0xfe |
| | | | | | | | | | 0x1407b2af0 | 0x159 |
| | | | | | | | | | 0x1407b2c50 | 0x1e1 |
| | | | | | | | | | 0x1407b2e40 | 0x116 |
| | | | | | | | | | 0x1407b2f60 | 0x159 |
| | | | | | | | | | 0x1407b30c0 | 0x1e1 |
| | | | | | | | | | 0x1407b32b0 | 0x2069 |
| | | | | | | | | | 0x1407b5320 | 0x2fb5 |
| | | | | | | | | | 0x1407b82e0 | 0x243e |
| | | | | | | | | | 0x1407ba720 | 0x33fb |
| | | | | | | | | | 0x1407bdb20 | 0x2069 |
| | | | | | | | | | 0x1407bfb90 | 0x2fb5 |
| | | | | | | | | | 0x1407c2b50 | 0x243e |
| | | | | | | | | | 0x1407c4f90 | 0x33fb |
| | | | | | | | | | 0x1407c8390 | 0x597 |
| | | | | | | | | | 0x1407c8930 | 0x4111 |
| | | | | | | | | | 0x1407cca50 | 0x513a |

## Twin/duplication structure (reusable by other agents)

The slice is dominated by **templated-duplicate function pairs**: same size and
identical first-64-bytes prologue hash. Group deltas are constant per block,
indicating the same template compiled for two instantiations (or two register
variants) placed adjacently. Byte-identity check: pair 0x1406b65e0/0x1406d2530
(0x416f) differs in 204/16750 bytes (1.2%); pair 0x140760440/0x1407b29c0 (0x22)
differs only in the 6 bytes of its `cmp`/`mov` global addresses; pair
0x1407602a0/0x1407b2820 (0x197) differs in 9 bytes, all address fields. So the
twins are **not** different functions — they are the same code emitted twice
(typical of UE template instantiations for float vs double, or two SIMD widths).

| block | twin delta | pairs (size) |
|---|---|---|
| 0x1406ba750-block | 0x1bf50 | 0x1406ba750↔0x1406d66a0 (0x3d87), 0x1406be4e0↔0x1406da430 (0x3851), 0x1406c6020↔0x1406e1f70 (0x3d61) |
| 0x1406e5ce0-block | 0x23430 | 0x1406e5ce0↔0x140709110 (0x31bc), 0x1406e8ea0↔0x14070c2d0 (0x3429), 0x1406ec2d0↔0x14070f700 (0x41a5), 0x1406fa880↔0x14071dcb0 (0x41d0), 0x1406fea50↔0x140721e80 (0x54ac), 0x1406f57d0↔0x140718c00 (0x50a2), 0x140703f00↔0x140727330 (0x5210) |
| 0x14072c540-block | 0x19eb0 | 0x14072c540↔0x1407463f0 (0x1d84), 0x14072e2d0↔0x140748180 (0x1f0a), 0x1407301e0↔0x14074a090 (0x349e), 0x140733680↔0x14074d530 (0x3dfc), 0x140737480↔0x140751330 (0x3b6d), 0x14073aff0↔0x140754ea0 (0x365c), 0x14073e650↔0x140758500 (0x3fc5), 0x140742620↔0x14075c4d0 (0x3dcb) |
| 0x140761ac0-block | 0x6510 | 0x140761ac0↔0x140767fd0 (0xb11), 0x1407625e0↔0x140768af0 (0x1314), 0x140763900↔0x140769e10 (0x12ab), 0x140764bb0↔0x14076b0c0 (0xbe3), 0x1407657a0↔0x14076bcb0 (0x1435), 0x140766be0↔0x14076d0f0 (0x13ef) |
| 0x140760640-block | 0x980 | 0x140760640↔0x140760fc0 (0x2b1), 0x140760900↔0x140761280 (0x470) |
| 0x14076e4e0-block | 0xa6a0 | 0x14076e4e0↔0x140778b80 (0x1390), 0x14076f870↔0x140779f10 (0x1dd3), 0x140771650↔0x14077bcf0 (0x1d36), 0x140773390↔0x14077da30 (0x159e), 0x140774930↔0x14077efd0 (0x213c), 0x140776a70↔0x140781110 (0x2109) |
| 0x140783220-block | 0xe170 | 0x140783220↔0x140791390 (0x197e), 0x140784ba0↔0x140792d10 (0x27ed), 0x140787390↔0x140795500 (0x275a), 0x140789af0↔0x140797c60 (0x1cdf), 0x14078b7d0↔0x140799940 (0x2e01), 0x14078e5e0↔0x14079c750 (0x2da7) |
| 0x14079f500-block | 0x9990 | 0x14079f500↔0x1407a8e90 (0x13be), 0x1407a08c0↔0x1407aa250 (0x1a3f), 0x1407a2300↔0x1407abc90 (0x19c1), 0x1407a3cd0↔0x1407ad660 (0x14db), 0x1407a51b0↔0x1407aeb40 (0x1eca), 0x1407a7080↔0x1407b0a10 (0x1e01) |
| 0x1407b2af0-block | 0x470 | 0x1407b2af0↔0x1407b2f60 (0x159), 0x1407b2c50↔0x1407b30c0 (0x1e1) |
| 0x1407b32b0-block | 0xa870 | 0x1407b32b0↔0x1407bdb20 (0x2069), 0x1407b5320↔0x1407bfb90 (0x2fb5), 0x1407b82e0↔0x1407c2b50 (0x243e), 0x1407ba720↔0x1407c4f90 (0x33fb) |

51 twin pairs cover 102 of 122 funcs. Other agents in adjacent slices should
expect the same pattern (templated SIMD kernels duplicated per instantiation).

## Shared knowledge (anchors for other agents)

1. **`.pdata` is the fastest prologue oracle.** 12-byte RUNTIME_FUNCTION entries
   at file 0x936d200 give exact {start,end} for every unwindable function.
   For a slice: filter Begin ∈ [lo,hi), sort, dedupe. All 122 starts here were
   16B-aligned and gaps were ≤15 B padding (so coverage 99.99%). Recommend every
   agent use this to seed `af`+`pdf` instead of blind `pd` scanning — then verify
   prologues in r2 as done here (37/122 verified live this pass).
2. **Chkstk anchor:** `0x146e757c0` is a `.pdata` function starting
   `48 83 ec 10 4c 89 14 24 4c 89 5c 24 08 4d 33 db 4c 8d 54 24 18 4c 2b d0` —
   the MSVC `__chkstk` helper (probes stack pages, `sub rsp,0x10` frame). 7 slice
   funcs call it. Any large-frame func calling this address is using dynamic
   stack allocation (`mov eax,N; call chkstk; sub rsp,rax`).
3. **Float-constant anchors (`.rdata`, used by VEX broadcasts):**
   - 0x1470dd2d0 = FLT_MIN (1.17549435e-38), 0x146fdc0d0 = 1.0f,
     0x146fef0a0 = 1e-8f, 0x146fef148 = -1.0f, 0x1470a2830 = -0.0f (sign-mask idiom)
   - 0x1471232c4 table (f32 ×7 then zeros):
     [-0.004672, 0.024173, -0.059366, 0.099051, -0.140157, 0.199689, -0.333319]
   - 0x147122f00 (u32): [4, 8, 12, then 0…0, 1, 2, 3] — stride/index table
   - 0x147123d80 (u32): [0,1,2,3,4,5,6,7…] identity; 0x147123da0 (u32): [1,3,5,7,9,11,13,15] odds
   - 0x147122e70: referenced by the cpuid probes (address of CPU-info struct; value at that VA is small ints: as f32 2.87e-42, i.e. raw words, not a float constant)
4. **CPU-feature probe pair (verified):** 0x1407602a0/0x1407b2820 (0x197 B):
   `push rsi,rdi,rbx; sub rsp,0x20; mov eax,1; cpuid; …` with singleton globals
   0x149189ec8 / 0x149189ecc (guard stubs 0x140760440 / 0x1407b29c0 compare
   `[global],-1`, call the probe, store result). 8 slice funcs call the guard
   stub 0x140760440; 6 call 0x1407b29c0. Other agents: SIMD-kernel slices will
   have the same lazy cpuid pattern.
5. **Hub targets inside slice (`.pdata`-validated call counts):**
   0x140760440 ×8, 0x146e757c0 (chkstk) ×7, 0x1407b29c0 ×6, 0x1407c8390 ×2,
   then ~58 targets ×1. 62 distinct validated internal targets in total.
6. **Boundaries are slice-artifacts:** slice-lo 0x1406b39eb falls inside func
   0x1406b2ea0–0x1406b65e0 (size 0x3740, belongs to agent_005's tail; first func
   wholly starting in this slice is 0x1406b65e0). Slice-hi 0x1407d163d falls
   inside func 0x1407cca50–0x1407d1b8a (size 0x513a; its tail belongs to
   agent_007). `.pdata` coverage otherwise tiles the slice with ≤15 B padding gaps.

## Honest negatives / limits

- **No string anchors exist in this slice.** Full RIP-relative `lea` scan of all
  122 bodies: zero `.rdata` string targets. Method step (3) therefore yields
  nothing here — stated plainly rather than invented (consistent with
  R2_ANCHORS.md's note that plain-string xrefs were EMPTY for their strings too;
  code xrefs in this image appear only via patterns my scan covers).
- **85 of 122 boundaries verified only via `.pdata`, not individually in r2.**
  The 37 sampled ones all matched (prologue shapes verified). The rest have
  identical prologue byte signatures by twin-group hash but were not `af`-checked
  this pass. Do not cite the unverified 85 as r2-verified.
- **No candidate names asserted.** TAT.hpp has no engine-kernel symbols; SIMD
  kernel identity (e.g. which UE math template) needs PDB/Ghidra evidence this
  lane must not fabricate. "CPU-feature probe" for the 0x197 pair is the only
  functional label, backed by `mov eax,1; cpuid` + lazy-init guard.
- r2 `pdf` on the >0x3000 B funcs is impractical in batch (r2 prints whole
  functions; first attempt produced 822-line blocks). `af; pd 35` was used for
  heads; full-body claims are limited to the two 0x22 guard stubs (full `pdf`
  verified, 9 insns each).
- Negative check that **did** produce signal: `aflj.json` seeds = 0 in slice
  (confirmed by direct JSON parse, not SLICES.md alone). No `sym.` names
  overlap this range.

