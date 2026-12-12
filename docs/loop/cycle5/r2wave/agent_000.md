# R2WAVE agent_000 — slice [0x140001000, 0x14011ec51)

- Agent: `agent_000` (wave 1, R2 manual RE lane). Binary (READ-ONLY):
  `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
  (157 MiB, PE32+, base `0x140000000`).
- Slice (authoritative, `docs/loop/cycle5/r2wave/SLICES.md` row `agent_000`):
  VA `[0x140001000, 0x14011ec51)`, size `0x11dc51` bytes, inside `.text`
  (paddr `0x600`, vaddr `0x140001000`, size `0x6fa0e00`).
- Method per INDEX.md: read INDEX/SLICES/`R2_ANCHORS.md`; grepped existing
  `agent_*.md` shards (none existed at start — this is the first shard in the
  dir). `aflj.json` seeds ∩ slice = **0** (verified: 848 total, none in range).
  Prologue hunting used both the prescribed linear `pd` scan (11 raw MSVC
  prologue hits at 16B alignment after `ret`/`int3`: 0x1400013a0, 0x140001d70,
  0x1400023a0, 0x140002700, 0x140003040, 0x140003620, 0x140003b50, 0x140004980,
  0x140005280, 0x140005d20, 0x1400078d0) **and** the authoritative `.pdata`
  unwind table (`.pdata` paddr `0x936d200`, vaddr `0x149713000`), which lists
  **158** function begins in-slice. Every one of the 158 was `af`+`pdf`-dumped
  in full via `timeout 240 r2 -q -e scr.color=0 -c 'aa; af @ A; pdf @ A; ...'`
  (217,501 lines of pdf output retained coordinator-side). `lea`/`mov`
  rip-relative targets were resolved VA->file-offset via `sections.txt`
  (`.rdata` paddr `0x6fa1400` <-> vaddr `0x146fa2000`) and grepped against
  `/tmp/opencode/r2wave/strings.txt` (1,991,856 lines): **zero string hits**
  in-slice — all 176 distinct rip targets are numeric constant pools.
- Ghidra never run; `r2 aaa`/`r2 -w` never used. r2 6.2.6, relocs not applied
  (rip-relative comments still resolve correctly for in-image targets).

## Headline finding: the whole slice is one ISA-dispatch extern-inline cluster

This VA range is **not** game logic. It is the MSVC `extern inline`
CPU-feature-dispatch instantiations of a double-precision vector/matrix
template family (most consistent with UE `TVector3d`/`TMatrix3x3d`/`TBox2d`-
style kernels; exact type names unproven — see negatives). Structure:

- **20 leaf kernels** (early VAs, e.g. `0x1400013a0` size 969) + **119 big
  kernels** (`push rbp; push r15...` prologues) + **13 dispatchers** +
  **3 cpuid level detectors** + **3 cached level getters** = 158 pdata funcs.
- 9 dispatchers share the identical shape: call level-getter, then
  `cmp eax,7 / 4 / 3 / 2` cascade to four variant bodies (AVX-512 / AVX2+heat?
  / SSE4 / SSE2-ish), falling through to `__invalid_parameter` when level < 2.
  They are the 3 (gate 0x140008b80) + 2 (gate 0x140030f00) + 4 (gate
  0x14008d6a0) wrappers at 0x140008bb0/0x140008c60/0x140008d10,
  0x140030f30/0x140031010, 0x14008d6d0/0x14008d7d0/0x14008d950/0x14008da30.
- Variant bodies come in near-identical **byte-twin pairs** differing only in
  a handful of rdata displacement bytes (e.g. 0x1400013a0 vs 0x140001d70:
  969B, 6 diff bytes; 0x1400023a0 vs 0x140002ce0: 863B, 8 diff bytes;
  0x140005280 vs 0x140006e30: 2720B, 8 diff bytes). The twin of each pair is
  the same template instantiated for the sibling type/precision — do **not**
  treat twins as distinct algorithms.
- All numeric-const refs verified by direct `.rdata` byte reads, e.g.
  `0x146fdc128` = doubles `1.0, 8.8...`; `0x1470b2700` = floats
  `1.0f x4, 2.0f...`; `0x147122e70` = the cpuid mask table
  `{0x800, 0x400000, ...}` used by the level detectors. **No string literals
  exist in-slice**, so no `TAT.hpp` name evidence is available for any row
  (grep of `tools/ue4ss/output/CXXHeaderDump/` for `BezierPatch`/
  `CalcBoxSphereBounds`/`TraverseElements`/`__cpu_indicator` returned nothing
  relevant; `Bezier` appears only in RigVM/ControlRig/HairStrandsCore enums,
  unrelated).

## Function table (162 entries: 158 pdata + 4 gap/slice-edge entries)

Sizes are `.pdata` `EndAddress-BeginAddress` (verified against `af` size in
every pdf header). `strings` column lists rip-relative `.rdata` targets
(file offsets = VA - 0x146fa2000 + 0x6fa1400); all are numeric constants —
grep of `strings.txt` at those offsets returned no lines (checked).

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| `0x140001000` | 0x3a0 (to next pdata 0x1400013a0) | mid-fn entry `mov rax,[rsp+0x28]`; AVX-512 double kernel; body == 0x1400019d0 modulo 1 rdata-disp byte at +270B; starts <slice | none (numeric consts) | — (tail of pre-slice fn; do not name) | high identity / low boundary |
| `0x140001770` | 0x260 (to 0x1400019d0) | leaf AVX kernel in pdata gap (no unwind entry); `vmovupd ymm0,[rcx+0x40]`; near-twin of 0x140002140 (only rdata const offsets differ) | none (0x146fdc110, 0x147122da0..0x147122e00) | — (extern-inline variant; no pdata) | med |
| `0x1400019d0` | 0x170 (to 0x140002140) | leaf AVX-512 double kernel; body == 0x140001000 modulo 1 byte; dispatcher 0x140008bb0 lvl>=7 target | none (0x146fdc128, 0x147122d60, 0x147122d80) | — (extern-inline variant; reached only via dispatcher) | med |
| `0x140002140` | 0x260 (to next pdata 0x1400023a0) | leaf AVX kernel in pdata gap; near-twin of 0x140001770; dispatcher 0x140008c60 lvl>=7 target | none (0x146fdc110, 0x147122da0..0x147122e00) | — (extern-inline variant; no pdata) | med |
| `0x1400013a0` | 969 | pdata begin; af+pdf full body; leaf (0 calls); first=`sub rsp, 0x18` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140001d70` | 969 | pdata begin; af+pdf full body; leaf (0 calls); first=`sub rsp, 0x18` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400023a0` | 863 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140002700` | 891 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140002a80` | 604 | pdata begin; af+pdf full body; leaf (0 calls); first=`sub rsp, 0x78` | `0x146fdc110`, `0x147122da0`, `0x147122dc0`, `0x147122de0`, `0x147122e00` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140002ce0` | 863 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140003040` | 891 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400033c0` | 604 | pdata begin; af+pdf full body; leaf (0 calls); first=`sub rsp, 0x78` | `0x146fdc110`, `0x147122da0`, `0x147122dc0`, `0x147122de0`, `0x147122e00` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140003620` | 1328 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140003b50` | 1356 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400040a0` | 932 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc110`, `0x147122da0`, `0x147122dc0`, `0x147122de0`, `0x147122e00` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140004450` | 1328 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140004980` | 1356 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc128`, `0x147122d60`, `0x147122d80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140004ed0` | 932 | pdata begin; af+pdf full body; leaf (0 calls); first=`vmovaps xmmword [rsp + 0x70], xmm13` | `0x146fdc110`, `0x147122da0`, `0x147122dc0`, `0x147122de0`, `0x147122e00` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140005280` | 2720 | pdata begin; af+pdf full body; leaf (0 calls); first=`movupd xmm1, xmmword [rdx]` | `0x146fdc128`, `0x147122e60` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140005d20` | 2853 | pdata begin; af+pdf full body; leaf (0 calls); first=`movsd xmm0, qword [rdx]    ; arg2` | `0x146fdc128`, `0x147122e60` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140006850` | 1496 | pdata begin; af+pdf full body; leaf (0 calls); first=`movupd xmm0, xmmword [rcx + 0x40]` | `0x146fdc450`, `0x147001250`, `0x1470a28b0`, `0x1470a28f0` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140006e30` | 2720 | pdata begin; af+pdf full body; leaf (0 calls); first=`movupd xmm1, xmmword [rdx]` | `0x146fdc128`, `0x147122e60` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400078d0` | 2853 | pdata begin; af+pdf full body; leaf (0 calls); first=`movsd xmm0, qword [rdx]    ; arg2` | `0x146fdc128`, `0x147122e60` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140008400` | 1496 | pdata begin; af+pdf full body; leaf (0 calls); first=`movupd xmm0, xmmword [rcx + 0x40]` | `0x146fdc450`, `0x147001250`, `0x1470a28b0`, `0x1470a28f0` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400089e0` | 407 | af+pdf: `cpuid`(leaf1)+`cpuid`(leaf7)+`xgetbv`; masks `0x147122e70`/`0x147122e80`; tail `call __invalid_parameter` (0x146e8296a, off-by-1 into wcsncpy thunk) | `0x147122e70`, `0x147122e80` | Intrinsics `__cpu_indicator`-style ISA-level detector (returns 0..7) | high |
| `0x140008b80` | 34 | af+pdf: `cmp dword [cache],-1; je compute; ret/cache store` | `0x149189e88` | cached ISA-level getter | high |
| `0x140008bb0` | 176 | af+pdf: gate 0x140008b80; lvl>=7:0x1400019d0 | >=4:0x140002ce0 | >=3:0x140004450 | >=2:0x140006e30 | <2:__invalid_parameter | `0x149189e88` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x140008c60` | 176 | af+pdf: gate 0x140008b80; lvl>=7:0x140002140 | >=4:0x1400033c0 | >=3:0x140004ed0 | >=2:0x140008400 | <2:__invalid_parameter | `0x149189e88` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x140008d10` | 176 | af+pdf: gate 0x140008b80; lvl>=7:0x140001d70 | >=4:0x140003040 | >=3:0x140004980 | >=2:0x1400078d0 | <2:__invalid_parameter | `0x149189e88` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x140008dc0` | 4592 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x147000e90`, `0x147122ea0`, `0x147122ec0`, `0x147122ee0`, `0x147122f00`, `0x147122f04` (+5 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140009fb0` | 4853 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x147000e90`, `0x147122ea0`, `0x147122ec0`, `0x147122ee0`, `0x147122f00`, `0x147122f04` (+5 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14000b2b0` | 4592 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x147000e90`, `0x147122ea0`, `0x147122ec0`, `0x147122ee0`, `0x147122f00`, `0x147122f04` (+5 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14000c4a0` | 4853 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x147000e90`, `0x147122ea0`, `0x147122ec0`, `0x147122ee0`, `0x147122f00`, `0x147122f04` (+5 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14000d7a0` | 12045 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x147000e90`, `0x147122f00`, `0x147122f04`, `0x147122f08`, `0x147122f20`, `0x147122f40` (+8 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400106b0` | 12410 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x147000e90`, `0x147122f00`, `0x147122f04`, `0x147122f08`, `0x147122f20`, `0x147122f40` (+13 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140013730` | 12045 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x147000e90`, `0x147122f00`, `0x147122f04`, `0x147122f08`, `0x147122f20`, `0x147122f40` (+8 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140016640` | 12410 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x147000e90`, `0x147122f00`, `0x147122f04`, `0x147122f08`, `0x147122f20`, `0x147122f40` (+13 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400196c0` | 14471 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x147000e90`, `0x147122f20`, `0x147122f40`, `0x147122f60`, `0x147122f80`, `0x1471230a0`, `0x1471230c0` (+4 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14001cf50` | 15291 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x147000e90`, `0x147122f20`, `0x147122f40`, `0x147122f60`, `0x147122f80`, `0x147123060`, `0x147123070` (+8 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140020b10` | 14471 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x147000e90`, `0x147122f20`, `0x147122f40`, `0x147122f60`, `0x147122f80`, `0x1471230a0`, `0x1471230c0` (+4 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400243a0` | 15291 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x147000e90`, `0x147122f20`, `0x147122f40`, `0x147122f60`, `0x147122f80`, `0x147123060`, `0x147123070` (+8 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140027f60` | 8954 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fddfd0`, `0x1470011a0`, `0x1470b2700`, `0x1470b2770`, `0x147123180`, `0x147123190`, `0x1471231a0`, `0x1471231b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14002a260` | 9206 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fddfd0`, `0x1470011a0`, `0x1470b2700`, `0x1470b2770`, `0x147123180`, `0x147123190`, `0x1471231a0`, `0x1471231b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14002c660` | 8954 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fddfd0`, `0x1470011a0`, `0x1470b2700`, `0x1470b2770`, `0x147123180`, `0x147123190`, `0x1471231a0`, `0x1471231b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14002e960` | 9206 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fddfd0`, `0x1470011a0`, `0x1470b2700`, `0x1470b2770`, `0x147123180`, `0x147123190`, `0x1471231a0`, `0x1471231b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140030d60` | 407 | af+pdf: `cpuid`(leaf1)+`cpuid`(leaf7)+`xgetbv`; masks `0x147122e70`/`0x147122e80`; tail `call __invalid_parameter` (0x146e8296a, off-by-1 into wcsncpy thunk) | `0x147122e70`, `0x147122e80` | Intrinsics `__cpu_indicator`-style ISA-level detector (returns 0..7) | high |
| `0x140030f00` | 34 | af+pdf: `cmp dword [cache],-1; je compute; ret/cache store` | `0x149189e8c` | cached ISA-level getter | high |
| `0x140030f30` | 211 | af+pdf: gate 0x140030f00; lvl>=7:0x14000b2b0 | >=4:0x140013730 | >=3:0x140020b10 | >=2:0x14002c660 | <2:__invalid_parameter | `0x149189e8c` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x140031010` | 233 | af+pdf: gate 0x140030f00; lvl>=7:0x14000c4a0 | >=4:0x140016640 | >=3:0x1400243a0 | >=2:0x14002e960 | <2:__invalid_parameter | `0x149189e8c` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x140031100` | 5653 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+24 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140032720` | 5733 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+25 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140033d90` | 9076 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+18 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140036110` | 9252 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+18 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140038540` | 5653 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+24 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140039b60` | 5733 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+25 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14003b1d0` | 9076 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+18 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14003d550` | 9252 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+18 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14003f980` | 6127 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+25 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140041170` | 6529 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+30 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140042b00` | 19894 | pdata+af+pdf full body; only call is `_guard_dispatch_icall_nop` 0x146e757c0 (indirect-call guard stub); push rbp | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+24 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400478c0` | 20717 | pdata+af+pdf full body; only call is `_guard_dispatch_icall_nop` 0x146e757c0 (indirect-call guard stub); push rbp | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+24 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14004c9b0` | 6127 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+25 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14004e1a0` | 6529 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+30 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14004fb30` | 19894 | pdata+af+pdf full body; only call is `_guard_dispatch_icall_nop` 0x146e757c0 (indirect-call guard stub); push rbp | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+24 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400548f0` | 20717 | pdata+af+pdf full body; only call is `_guard_dispatch_icall_nop` 0x146e757c0 (indirect-call guard stub); push rbp | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x147000dd8`, `0x147001054`, `0x1470a2830` (+24 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400599e0` | 8613 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x1470a2830`, `0x147122f08`, `0x147122f20` (+22 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14005bb90` | 9551 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x1470a2830`, `0x147122f08`, `0x147122f20` (+27 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14005e0e0` | 22703 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x1470a2830`, `0x147122f20`, `0x147123060` (+26 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140063990` | 24190 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x1470a2830`, `0x147122f20`, `0x147123060` (+26 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140069810` | 8613 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x1470a2830`, `0x147122f08`, `0x147122f20` (+22 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14006b9c0` | 9551 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x1470a2830`, `0x147122f08`, `0x147122f20` (+27 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14006df10` | 22703 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x1470a2830`, `0x147122f20`, `0x147123060` (+26 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400737c0` | 24190 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc0d0`, `0x146fef0a0`, `0x146fef0f8`, `0x146fef108`, `0x146fef148`, `0x1470a2830`, `0x147122f20`, `0x147123060` (+26 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140079640` | 4645 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc440`, `0x146fddfd0`, `0x146fef160`, `0x1470011a0`, `0x1470b2700`, `0x1470b89a0`, `0x1470bb2b0`, `0x1471231b0` (+18 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14007a870` | 4975 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc440`, `0x146fddfd0`, `0x146fef160`, `0x1470011a0`, `0x1470b2700`, `0x1470b89a0`, `0x1470bb2b0`, `0x1471231b0` (+18 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14007bbe0` | 15200 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fddfd0`, `0x146fef160`, `0x1470011a0`, `0x1470b2700`, `0x1470b89a0`, `0x1470bb2b0`, `0x1471231b0`, `0x1471231c0` (+19 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14007f740` | 15966 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fddfd0`, `0x146fef160`, `0x1470011a0`, `0x1470b2700`, `0x1470b89a0`, `0x1470bb2b0`, `0x1471231b0`, `0x1471231c0` (+19 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400835a0` | 4645 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc440`, `0x146fddfd0`, `0x146fef160`, `0x1470011a0`, `0x1470b2700`, `0x1470b89a0`, `0x1470bb2b0`, `0x1471231b0` (+18 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400847d0` | 4975 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fdc440`, `0x146fddfd0`, `0x146fef160`, `0x1470011a0`, `0x1470b2700`, `0x1470b89a0`, `0x1470bb2b0`, `0x1471231b0` (+18 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140085b40` | 15200 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fddfd0`, `0x146fef160`, `0x1470011a0`, `0x1470b2700`, `0x1470b89a0`, `0x1470bb2b0`, `0x1471231b0`, `0x1471231c0` (+19 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400896a0` | 15966 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fddfd0`, `0x146fef160`, `0x1470011a0`, `0x1470b2700`, `0x1470b89a0`, `0x1470bb2b0`, `0x1471231b0`, `0x1471231c0` (+19 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14008d500` | 407 | af+pdf: `cpuid`(leaf1)+`cpuid`(leaf7)+`xgetbv`; masks `0x147122e70`/`0x147122e80`; tail `call __invalid_parameter` (0x146e8296a, off-by-1 into wcsncpy thunk) | `0x147122e70`, `0x147122e80` | Intrinsics `__cpu_indicator`-style ISA-level detector (returns 0..7) | high |
| `0x14008d6a0` | 34 | af+pdf: `cmp dword [cache],-1; je compute; ret/cache store` | `0x149189e90` | cached ISA-level getter | high |
| `0x14008d6d0` | 254 | af+pdf: gate 0x14008d6a0; lvl>=7:0x14003b1d0 | >=4:0x14004fb30 | >=3:0x14006df10 | >=2:0x140085b40 | <2:__invalid_parameter | `0x149189e90` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x14008d7d0` | 377 | af+pdf: gate 0x14008d6a0; lvl>=7:0x14003d550 | >=4:0x1400548f0 | >=3:0x1400737c0 | >=2:0x1400896a0 | <2:__invalid_parameter | `0x149189e90` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x14008d950` | 211 | af+pdf: gate 0x14008d6a0; lvl>=7:0x140038540 | >=4:0x140069810 | >=3:0x14004c9b0 | >=2:0x1400835a0 | <2:__invalid_parameter | `0x149189e90` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x14008da30` | 233 | af+pdf: gate 0x14008d6a0; lvl>=7:0x140039b60 | >=4:0x14004e1a0 | >=3:0x14006b9c0 | >=2:0x1400847d0 | <2:__invalid_parameter | `0x149189e90` | extern-inline dispatcher wrapper (level->variant) | high |
| `0x14008db20` | 3788 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470c7d28`, `0x1470f4f50`, `0x147122f04`, `0x147122f20`, `0x147123720` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14008e9f0` | 3268 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x1470c7d28`, `0x147122f04`, `0x147122f20`, `0x147123720` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14008f6c0` | 3645 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470c7d28`, `0x1470f4f50`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0` (+3 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140090500` | 3317 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x1470c7d28`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0` (+3 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140091200` | 7346 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146ff3f90`, `0x1470f4f50`, `0x147122f04`, `0x147122f20`, `0x147123720`, `0x1471237e0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140092ec0` | 7013 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc190`, `0x146ff3f90`, `0x147122f04`, `0x147122f20`, `0x147123720`, `0x1471237e0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140094a30` | 7307 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146ff3f90`, `0x1470f4f50`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780` (+7 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400966c0` | 6885 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc190`, `0x146ff3f90`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780` (+8 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400981b0` | 2283 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140098aa0` | 2005 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140099280` | 2302 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140099b80` | 2021 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14009a370` | 3712 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470c7d28`, `0x1470f4f50`, `0x147122f04`, `0x147122f20`, `0x147123720` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14009b1f0` | 3268 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x1470c7d28`, `0x147122f04`, `0x147122f20`, `0x147123720` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14009bec0` | 3568 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470c7d28`, `0x1470f4f50`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0` (+3 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14009ccb0` | 3317 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x1470c7d28`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0` (+3 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14009d9b0` | 7315 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146ff3f90`, `0x1470f4f50`, `0x147122f04`, `0x147122f20`, `0x147123720`, `0x1471237e0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14009f650` | 7013 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc190`, `0x146ff3f90`, `0x147122f04`, `0x147122f20`, `0x147123720`, `0x1471237e0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400a11c0` | 7208 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146ff3f90`, `0x1470f4f50`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780` (+8 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400a2df0` | 6885 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc190`, `0x146ff3f90`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780` (+8 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400a48e0` | 2221 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400a5190` | 2005 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400a5970` | 2239 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400a6230` | 2021 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123740`, `0x147123760`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400a6a20` | 10748 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x1470c7d28`, `0x1470f4f50`, `0x147122f04`, `0x147122f20`, `0x147123720`, `0x147123824`, `0x147123840` (+3 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400a9420` | 4845 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc190`, `0x1470c7d28`, `0x147122f04`, `0x147122f20`, `0x147123720`, `0x147123824`, `0x147123840` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400aa710` | 10296 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x1470c7d28`, `0x1470f4f50`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+6 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400acf50` | 4582 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc190`, `0x1470c7d28`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+5 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400ae140` | 19878 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146ff0f84`, `0x146ff3f90`, `0x147000e90`, `0x1470f4f50`, `0x147122f04` (+13 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400b2ef0` | 19000 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146fdc190`, `0x146ff0f84`, `0x146ff3f90`, `0x147000e90`, `0x147122f04` (+13 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400b7930` | 19978 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146ff0f84`, `0x146ff3f90`, `0x147000e90`, `0x1470f4f50`, `0x147122f20` (+15 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400bc740` | 18920 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146fdc190`, `0x146ff0f84`, `0x146ff3f90`, `0x147000e90`, `0x147122f20` (+15 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c1130` | 4768 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0`, `0x1471237c0`, `0x1471237d0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c23d0` | 2078 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0`, `0x1471237c0`, `0x1471237d0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c2bf0` | 4778 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0`, `0x1471237c0`, `0x1471237d0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c3ea0` | 2094 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0`, `0x1471237c0`, `0x1471237d0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c46d0` | 5415 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x1470c7d28`, `0x1470f4f50`, `0x147122f04`, `0x147122f20`, `0x147123720`, `0x147123824`, `0x147123840` (+3 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c5c00` | 4845 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc190`, `0x1470c7d28`, `0x147122f04`, `0x147122f20`, `0x147123720`, `0x147123824`, `0x147123840` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c6ef0` | 5152 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x1470c7d28`, `0x1470f4f50`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+6 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c8310` | 4582 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc190`, `0x1470c7d28`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0` (+5 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400c9500` | 9861 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146ff0f84`, `0x146ff3f90`, `0x147000e90`, `0x1470f4f50`, `0x147122f04` (+13 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400cbb90` | 9640 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146fdc190`, `0x146ff0f84`, `0x146ff3f90`, `0x147000e90`, `0x147122f04` (+12 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400ce140` | 10044 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146ff0f84`, `0x146ff3f90`, `0x147000e90`, `0x1470f4f50`, `0x147122f20` (+15 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400d0880` | 9640 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146fdc190`, `0x146ff0f84`, `0x146ff3f90`, `0x147000e90`, `0x147122f20` (+15 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400d2e30` | 2410 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0`, `0x1471237c0`, `0x1471237d0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400d37a0` | 2078 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0`, `0x1471237c0`, `0x1471237d0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400d3fc0` | 2433 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0`, `0x1471237c0`, `0x1471237d0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400d4950` | 2094 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123780`, `0x147123790`, `0x1471237a0`, `0x1471237b0`, `0x1471237c0`, `0x1471237d0` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400d5180` | 14400 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x1470c7d28`, `0x1470f4f50`, `0x147122e60`, `0x147122f20`, `0x147123140`, `0x147123860`, `0x147123900` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400d89c0` | 6829 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc190`, `0x1470c7d28`, `0x147122e60`, `0x147122f20`, `0x147123140`, `0x147123860`, `0x147123900` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400da470` | 13194 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x1470c7d28`, `0x1470f4f50`, `0x147122f20`, `0x147123860`, `0x147123920`, `0x147123940`, `0x147123960` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400dd800` | 6118 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc190`, `0x1470c7d28`, `0x147122f20`, `0x147123860`, `0x147123920`, `0x147123940`, `0x147123960` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400deff0` | 30314 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146ff3f90`, `0x147000e90`, `0x1470f4f50`, `0x147122f20` (+11 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400e6660` | 29117 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146fdc190`, `0x146ff3f90`, `0x147000e90`, `0x147122f20` (+11 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400ed820` | 29387 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146ff3f90`, `0x147000e90`, `0x1470f4f50`, `0x147122f20`, `0x147123140` (+12 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400f4af0` | 28733 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146fdc190`, `0x146ff3f90`, `0x147000e90`, `0x147122f20`, `0x147123140` (+12 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400fbb30` | 5780 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123940`, `0x147123960`, `0x147123980` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400fd1d0` | 2653 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123940`, `0x147123960`, `0x147123980` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400fdc30` | 5796 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123940`, `0x147123960`, `0x147123980` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400ff2e0` | 2653 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123940`, `0x147123960`, `0x147123980` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1400ffd40` | 7163 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x1470c7d28`, `0x1470f4f50`, `0x147122e60`, `0x147122f20`, `0x147123140`, `0x147123860`, `0x147123900` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140101940` | 6829 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc190`, `0x1470c7d28`, `0x147122e60`, `0x147122f20`, `0x147123140`, `0x147123860`, `0x147123900` (+1 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1401033f0` | 6735 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x1470c7d28`, `0x1470f4f50`, `0x147122f20`, `0x147123860`, `0x147123920`, `0x147123940`, `0x147123960` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140104e40` | 6118 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc190`, `0x1470c7d28`, `0x147122f20`, `0x147123860`, `0x147123920`, `0x147123940`, `0x147123960` (+2 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140106630` | 15273 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146ff3f90`, `0x147000e90`, `0x1470f4f50`, `0x147122f20`, `0x147123140` (+10 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14010a1e0` | 14733 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fd9ba0`, `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146fdc190`, `0x146ff3f90`, `0x147000e90`, `0x147122f20` (+11 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14010db70` | 14836 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146ff3f90`, `0x147000e90`, `0x1470f4f50`, `0x147122f20`, `0x147123140` (+12 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140111570` | 14573 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc110`, `0x146fdc128`, `0x146fdc138`, `0x146fdc190`, `0x146ff3f90`, `0x147000e90`, `0x147122f20`, `0x147123140` (+12 more) | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140114e60` | 2914 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123940`, `0x147123960`, `0x147123980` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x1401159d0` | 2653 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123940`, `0x147123960`, `0x147123980` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140116430` | 2926 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x1470f4f50`, `0x147122f20`, `0x147123940`, `0x147123960`, `0x147123980` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140116fa0` | 2653 | pdata begin; af+pdf full body; prologue `push rbp`; leaf (0 calls) | `0x146fdc190`, `0x147122f20`, `0x147123940`, `0x147123960`, `0x147123980` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x140117a00` | 12606 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fd9ba0`, `0x146fddfc0`, `0x146fddfd0`, `0x146ff3fd0`, `0x1471231c0`, `0x147123a70`, `0x147123a80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14011ab40` | 4913 | pdata begin; af+pdf full body; prologue `push r15`; leaf (0 calls) | `0x146fd9ba0`, `0x146fddfc0`, `0x146fddfd0`, `0x146ff3fd0`, `0x1470012e0`, `0x1471231c0`, `0x147123a80` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |
| `0x14011be80` | 11989 | pdata begin; af+pdf full body; prologue `push r14`; leaf (0 calls) | `0x146fd9ba0`, `0x146fddfc0`, `0x146fddfd0`, `0x146ff3fd0`, `0x147123780`, `0x1471237a0`, `0x1471237c0`, `0x147123a70` | — (extern-inline vector variant body; semantic name needs caller/xref context) | med (slot/family only) |

## Shared knowledge (reuse freely, cite agent_000)

- **ISA-level dispatch pattern (the whole slice):** detector
  `0x1400089e0/0x140030d60/0x14008d500` (407B each, byte-twins +/-9B) runs
  `cpuid` leaf 1, `cpuid` leaf 7 subleaf 1, `xgetbv`, and returns an integer
  level 0..7. Getter `0x140008b80` (cache `[0x149189e88]`), `0x140030f00`
  (`[0x149189e8c]`), `0x14008d6a0` (`[0x149189e90]`) cache it:
  `cmp dword [cache],-1; je compute`. Dispatchers then do
  `cmp eax,7 / 4 / 3 / 2` -> variant, else tail-call `__invalid_parameter`.
  Expect the **same pattern at other slice boundaries** wherever AVX kernels
  cluster; the level integer is *not* an enum name — do not invent one.
- **`__invalid_parameter` tail-call quirk:** the fall-through `E8` targets
  `0x146e8296a`, which is **1 byte into** the `wcsncpy` import thunk
  (`FF 25 ...` at `0x146e82970`); r2 renders it mid-instruction. The intended
  target is the CRT `__invalid_parameter` import thunk immediately preceding
  `0x146e82960`-region stubs. Cite as `__invalid_parameter` (inferred from
  off-by-one + uniform dispatcher shape), confidence high, but note the raw
  bytes if exactness matters.
- **Only non-kernel call in the big kernels:** `0x140042b00`, `0x1400478c0`,
  `0x14004fb30`, `0x1400548f0` each contain exactly one `call 0x146e757c0`
  (`_guard_dispatch_icall_nop`: `sub rsp,0x10; mov [rsp],r10; mov [rsp+8],r11;
  xor r11,r11; ...` — CFG guard stub). No other calls exist in 119 big
  kernels; they are pure leaf computation.
- **pdata gap functions (crucial for other agents):** leaf kernels issued
  from dispatchers can have **no `.pdata` entry at all** (compiler omits
  unwind info for leaf/no-frame functions). Two exist here:
  `0x140001770` (in the 0x140001769..0x140001d70 gap) and `0x140002140`
  (in the 0x140002139..0x1400023a0 gap), plus their dispatch-reached
  neighbours `0x1400019d0`. **If a prologue scan finds a clean AVX leaf start
  that is absent from `.pdata`, still record it** — `af` it; dispatchers
  prove reachability. Conversely, only 2 gaps >16B exist between pdata
  funcs in this slice, both fully accounted for above.
- **Slice-edge warning:** `0x140001000` (start of `.text`) is a *mid-function*
  entry — the function begins before the slice (`mov rax,[rsp+0x28]`, no
  prologue). Its body is byte-identical to `0x1400019d0` except one
  rdata-displacement byte at +270B. The in-slice twin `0x1400019d0` is the
  one to anchor on; do not name `0x140001000` as a function begin.
- **Constant pools to reuse:** `0x146fdc110/0x146fdc128/0x146fdc190` (double
  vectors), `0x147122d60..0x147122e80` (double vectors + cpuid masks),
  `0x1470f4f50` (long-double-ish constants), `0x1470b2700` (float `1.0/2.0`
  vectors), `0x147001250`, `0x1470a28b0/0x1470a28f0`. Other slices' kernels
  referencing the same pools are the same template family.
- **Twin-pair map (first 400B identical, full-body diff <=14B):**
  0x1400013a0<->0x140001d70, 0x1400023a0<->0x140002ce0,
  0x140002a80<->0x1400033c0, 0x140003620<->0x140004450,
  0x140003b50<->0x140004980, 0x1400040a0<->0x140004ed0,
  0x140005280<->0x140006e30, 0x140005d20<->0x1400078d0,
  0x1400089e0<->0x140030d60<->0x14008d500 (9 diff bytes),
  0x140008b80<->0x140030f00<->0x14008d6a0 (6 diff bytes).
  Later pairs (0x140027f60<->0x14002c660 etc.) follow the same rule; the
  0x140008dc0<->0x14000b2b0 pair differs in 86/4592 bytes (same template,
  different instantiation constants).

## Honest negatives / limits

- **No semantic names proven.** No strings, no xrefs from game code in-slice,
  no `TAT.hpp` evidence. `TVector3d`/`TMatrix3x3d` above is a *family guess*
  from instruction shapes (packed `vmovupd` loads of a 0x40-stride struct,
  `vbroadcastsd` of a matrix element, `vcvtps2pd` widening in `0x1400013a0`,
  `minpd/maxpd` bounding-box-style reduction, 2x `vextractps` result stores
  through `r9` and `[rsp+0x28]`). It is **not** claimed as identified. Do not
  promote any row to a UE symbol without a caller-side xref (likely in a
  later slice) or a Ghidra-lane decompile.
- **No `aa` seeds in-slice (0/848)** — expected: `aa` only seeds entry/exports/
  thunks. Nothing in-slice is an export/import thunk; the 12 calls to
  `0x146e8296a` leave the slice into the CRT import-thunk region
  (agent_095/096 territory) and were *not* followed further.
- **Dispatcher `0x14008d6d0` batch-pdf anomaly:** in the 158-func batch dump
  its `pdf` block is missing (r2 emitted no header for it — likely a stale
  analysis artifact in that run). It was re-dumped standalone
  (`af @ 0x14008d6d0; pdf @ 0x14008d6d0`) and its table row uses those
  verified call targets: gate `0x14008d6a0`, then `0x14003b1d0` (>=7),
  `0x14004fb30` (>=4), `0x14006df10` (>=3), `0x140085b40` (>=2).
- **Call-order vs `cmp` order:** in every dispatcher the call sequence in
  address order is gate, lvl7-target, lvl4-target, lvl3-target,
  lvl2-target, `__invalid_parameter`. (An early draft of this shard reversed
  two of them; corrected against live `pdf` output — always read the
  `cmp eax,N` line above each `call`, never assume order.)
- **Sizes:** `.pdata` `EndAddress` for the last in-slice func
  (`0x14011be80`, end `0x14011ed55`) extends 0x104B past the slice hi
  `0x14011ec51` into agent_001 — boundary ownership stays with agent_001;
  the row is listed here because its *begin* is in-slice.
- **Not verified:** whether levels 5/6 exist as distinct bodies (the cascade
  tests 7/4/3/2 only — levels 5,6 presumably take the >=4 bodies); the exact
  UE template identity; any caller of the 9 dispatchers (no `axt` run —
  would need cross-slice xref sweep, out of scope for this shard).
