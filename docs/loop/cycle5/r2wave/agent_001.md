# R2 WAVE shard — agent_001

- Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (157 MiB, base `0x140000000`)
- Slice (authoritative, `SLICES.md`): `0x14011ec51`–`0x14023c8a3` (.text), size `0x11dc52` (~1.17 MiB)
- aa-seeds in slice: **0/0 covered** (verified: `aflj.json` 848 entries filtered to slice = empty; matches SLICES.md count 0). All work below is prologue-hunting + `.pdata` cross-check.
- Method: raw byte scan for MSVC prologues (`55 48 8b ec`, `48 83 ec imm8`, `48 81 ec imm32`, push-set prefixes) at 16B alignment → only 20 aligned hits, most mid-function false positives; int3-run boundaries gave 13 aligned starts. Authoritative boundaries from **.pdata** (`RUNTIME_FUNCTION`, paddr `0x936d200` vaddr `0x149713000`, 12-byte `{begin,end,unwind}` RVAs; first entry raw `0x13a0/0x1769/0x8d00d9c`) → **170 functions with Begin in slice**. 46 of them `af`+`pd 40` verified live with read-only r2 (`timeout 240 r2 -q -e scr.color=0 -i script exe`, 3 batches, exit 0; note `r2 -c '...;pdf 40'` breaks on the space — use `-i` files with bare `pdf`, or `pd 40`).
- Prior shards read first: `agent_003.md`/`agent_004.md` etc. already existed at start; grep for my anchors (`0x14014fa20`, `0x140150a90`, cpuid) hit only *pattern* matches in agent_003 (different instances) — no address collisions. Method/boundary convention follows agent_003/agent_004. `R2_ANCHORS.md` read; its string anchors (`GetRandomLootItem` etc.) do not intersect this slice (no `lea`-string refs found, see negatives).

## Headline findings

1. **This slice is UE `FMemory`/`memcpy`-class SIMD template-instantiation clones, same family as agent_003/agent_004.** 170 `.pdata` functions, sizes 34…43781, median 3407. 125 of 170 sit in 56 repeated-size groups (largest: 2270×4, 407×4, 34×4, 105×4, 106×4) — same template, different width/ISA tier. Prologues are uniformly `push rbp/r15…rbx; sub rsp,0x…; lea rbp,[rsp+0x80]; vmovaps xmm8-15 spills; and rsp,-32`, bodies are broadcast/load/store loops over stack args (`[rbp+0x920…0x950]`, `vpbroadcastq ymm0`, `lea r9d,[r8+7]; and r9d,-8`) — i.e. vectorized memcpy/memset/memmove-style kernels. No identifying strings in any first-40; `TAT.hpp` grep for `avx|cpuid|isinstruction` = 0 hits (header is structs/enums; cf. agent_003 finding 7) — **no symbol names evidenced, none claimed**.
2. **CPUID feature-tier detector + lazy-init + tier-dispatch trampolines — 4th/5th/6th/7th instances of agent_003's pattern (their #1–#3 at `0x14040bae0`/`0x140437250`/`0x140446aa0`).** Detector `0x14014fa20` (407 B, size-group ×4 with `0x1401fa3b0`, `0x14021b210` +1): prologue byte-identical in shape to agent_003's (`push rsi/rdi/rbx; sub rsp,0x20; cpuid leaf1; cpuid leaf7; cpuid leaf7.1; test r8d,0x8000000; and eax,0x10020; cmp eax,0x10020; xgetbv; test al,0xe6; pand xmm,[0x147122e70]`). Lazy wrappers (34 B, ×4): `0x14014fbc0` → cache `[0x149189e94]`, `0x1401f4f90` → `[0x149189e98]`, `0x1401fa550` → `[0x149189e9c]`, `0x14021b3b0` → `[0x149189ea0]` (contiguous `.data` dwords, all init `-1`; wrapper body `cmp dword [cache],-1; je call <detector>; mov [cache],eax; ret` — verified by `af`+`pd 40` + `px 16` readback at `0x149189e94` = `ff…`). Tier ladders in callers: `cmp eax,7; jl` then `cmp eax,4` (e.g. `0x14014fbf0` @ `0x14014fc36`, `0x14021b3e0` @ `0x14021b417`) dispatching to tier kernels, exactly as agent_003 finding 5 (their fallthrough `call 0x146e8296a`; mine call in-slice kernels `0x1401f5b60`, `0x1401fd420`, …).
3. **Wrapper/thunk clusters repeat with the same 105/106/59/61-B shapes:** 4×105-B arg-collectors (`0x14021e310`→`0x14021c3a0`, `0x1402202d0`→`0x14021e380`, `0x140222ea0`→`0x14021c3a0`, `0x140224e60`→`0x14021e380`), 2×59-B (`0x14021c360`/`0x140220ef0` → `0x14021b7b0`), 4×106-B (`0x14022a6b0`→`0x140226840`, `0x14022e5a0`→`0x14022a720`, `0x140233df0`, `0x140237ce0`), 3×61-B (`0x140226800`→`0x140224ed0`, `0x14022ff40`, `0x140239f70`). All `af`+`pd 40`-verified: they stage stack args (`[var_60h]` self-pointer, `vmovss` floats, `0x3f800000` = 1.0f constants) and `call` a big kernel. These are the tier-dispatch entry points other agents can anchor on.
4. **Absolute .rdata refs in sampled bodies are numeric constants only** (agent_003 finding 7 recurs): mask `[0x147122e70]` (bytes `00080000 40000000 00010000 00020000…`), index tables `[0x147122ea0]…[0x147122f80]` (arithmetic progressions `0,1,2,3…` / `0,3,6,9…` / `0,12,24,36…`), double constants `[0x146fdc110]` (`0.5, 0.6…` ≈ `000000000000e03f 333333333333e33f`), `[0x147001250]` (`0.5,0.5,1.0,1.0…`), `[0x146fef0a0]` (entropy-ish bytes, likely hash/random table — role unproven). **Zero `lea <string>` refs in all 46 sampled heads.** `strings.txt` hits near the CPUID theme (`avx2` @file `0x89cda44`, `JSIMD_FORCEAVX2` @ `0x89f20b0` — libjpeg SIMD) are **not** referenced from this slice's sampled code; do not claim them.
5. **Boundary honesty:** slice lo `0x14011ec51` — first in-slice `.pdata` function `0x14011ed60`–`0x14011feed` (4493 B) starts *after* lo, so lo lands in the tail/padding of the previous function (owned by agent_000; not disassembled here). Slice hi `0x14023c8a3` — last in-slice function `0x14023b690`–`0x14023cd17` (5767 B) spills past hi into agent_002's range; only its head is mine. Table below lists all 170 Begin-in-slice entries; `pd-sampled` = first 40 insns read live; others are `.pdata` boundaries only (identity = clone-group inference from size+neighbourhood, marked Low).

## Function table (170 .pdata-verified; size = End−Begin)

Confidence = confidence in the *role description*; boundary/size itself is `.pdata` certain for all rows. No symbol names claimed (no string/TAT.hpp evidence — see negatives).

| addr | size | evidence | strings | candidate / role | conf |
|---|---|---|---|---|---|
| 0x14011ed60 | 4493 | `.pdata`; `af`+`pd 40`: push r15..rbx; sub rsp,0x1c8; xmm8-15 spills; `[r9+r14*8]` loop, count `and -4` | none (head) | SIMD kernel (first in slice) | Medium |
| 0x14011fef0 | 25452 | `.pdata`; `af`+`pd 40`: push rbp,r15..; sub rsp,0x478; `movabs rsi,0x3ff0000000000000` (1.0) | none | big AVX kernel | Medium |
| 0x140126260 | 23189 | `.pdata` only | — | bulk kernel (clone-size group) | Low |
| 0x14012bd00 | 24840 | `.pdata` only | — | bulk kernel | Low |
| 0x140131e10 | 22341 | `.pdata` only | — | bulk kernel | Low |
| 0x140137560 | 6726 | `.pdata`; `af`+`pd 40`: push r14..; sub rsp,0x1b0; `cmp edi,0xf` tier-ish branch | none | SIMD kernel | Medium |
| 0x140138fb0 | 2270 | `.pdata` only (size-group ×4) | — | kernel clone | Low |
| 0x140139890 | 6707 | `.pdata` only | — | kernel | Low |
| 0x14013b2d0 | 2270 | `.pdata` only | — | kernel clone | Low |
| 0x14013bbb0 | 6342 | `.pdata`; `af`+`pd 40` | none | SIMD kernel | Medium |
| 0x14013d480 | 4913 | `.pdata` only | — | kernel | Low |
| 0x14013e7c0 | 6031 | `.pdata` only | — | kernel | Low |
| 0x14013ff50 | 4493 | `.pdata` only (clone of 0x14011ed60 by size) | — | kernel clone | Low |
| 0x1401410e0 | 12847 | `.pdata`; `af`+`pd 40`: 1.0 `movabs` const | none | AVX kernel | Medium |
| 0x140144310 | 11733 | `.pdata` only | — | bulk kernel | Low |
| 0x1401470f0 | 12596 | `.pdata` only | — | bulk kernel | Low |
| 0x14014a230 | 11269 | `.pdata` only | — | bulk kernel | Low |
| 0x14014ce40 | 3340 | `.pdata`; `af`+`pd 40` | none | SIMD kernel | Medium |
| 0x14014db50 | 2270 | `.pdata` only | — | kernel clone | Low |
| 0x14014e430 | 3343 | `.pdata` only | — | kernel | Low |
| 0x14014f140 | 2270 | `.pdata` only | — | kernel clone | Low |
| 0x14014fa20 | 407 | `.pdata`; `af`+`pd 40`: cpuid 1/7/7.1; `xgetbv`; `pand [0x147122e70]`; tier→eax | mask 0x147122e70 (numeric) | **CPU feature-tier detector (agent_003 pattern #4)** | High |
| 0x14014fbc0 | 34 | `.pdata`; `af`+`pd 40`: `cmp dword [0x149189e94],-1; je call 0x14014fa20; mov [..],eax; ret` | cache dword | **lazy-init wrapper for 0x14014fa20** | High |
| 0x14014fbf0 | 268 | `.pdata`; head in `pd` spillover: calls wrapper; `cmp eax,7; jl` ladder | none | tier-dispatch trampoline | Medium |
| 0x14014fd00 | 233 | `.pdata` only | — | small kernel | Low |
| 0x14014fdf0 | 310 | `.pdata` only | — | small kernel | Low |
| 0x14014ff30 | 278 | `.pdata` only | — | small kernel | Low |
| 0x140150050 | 376 | `.pdata` only | — | small kernel | Low |
| 0x1401501d0 | 345 | `.pdata`; `af`+`pd 40`: calls `0x14014fbc0`, then `call 0x1400a2df0` (agent_000 region) | none | tier-gated kernel | Medium |
| 0x140150330 | 421 | `.pdata` only | — | small kernel | Low |
| 0x1401504e0 | 387 | `.pdata` only | — | small kernel | Low |
| 0x140150670 | 233 | `.pdata` only | — | small kernel | Low |
| 0x140150760 | 278 | `.pdata` only | — | small kernel | Low |
| 0x140150880 | 233 | `.pdata` only | — | small kernel | Low |
| 0x140150970 | 278 | `.pdata` only | — | small kernel | Low |
| 0x140150a90 | 16661 | `.pdata`; `af`+`pd 40`: push rbp,r15..; sub rsp,0x938; `and rsp,-32`; `vpbroadcastq ymm0` ×3; args at `[rbp+0x920..0x950]` | none | giant AVX-512 kernel, 5-float stack-arg signature | Medium |
| 0x140154bb0 | 16495 | `.pdata` only | — | giant kernel (clone group) | Low |
| 0x140158c20 | 16672 | `.pdata` only | — | giant kernel | Low |
| 0x14015cd40 | 16661 | `.pdata` only (clone of 0x140150a90 by size) | — | giant kernel clone | Low |
| 0x140160e60 | 16495 | `.pdata` only | — | giant kernel | Low |
| 0x140164ed0 | 16672 | `.pdata` only | — | giant kernel | Low |
| 0x140168ff0 | 21123 | `.pdata` only | — | giant kernel | Low |
| 0x14016e280 | 21154 | `.pdata` only | — | giant kernel | Low |
| 0x140173530 | 21428 | `.pdata` only | — | giant kernel | Low |
| 0x1401788f0 | 21123 | `.pdata`; `af`+`pd 40` | none | giant AVX kernel (clone of 0x140168ff0) | Medium |
| 0x14017db80 | 21154 | `.pdata` only | — | giant kernel | Low |
| 0x140182e30 | 21428 | `.pdata` only | — | giant kernel | Low |
| 0x1401881f0 | 30708 | `.pdata` only | — | mega kernel (0x1401881f0–0x1401f4df0 band) | Low |
| 0x14018f9f0 | 30920 | `.pdata` only | — | mega kernel | Low |
| 0x1401972c0 | 31278 | `.pdata` only | — | mega kernel | Low |
| 0x14019ecf0 | 30708 | `.pdata` only | — | mega kernel clone | Low |
| 0x1401a64f0 | 30920 | `.pdata` only | — | mega kernel | Low |
| 0x1401addc0 | 31278 | `.pdata` only | — | mega kernel | Low |
| 0x1401b57f0 | 43781 | `.pdata`; `af`+`pd 40` (largest in slice) | none | mega kernel | Medium |
| 0x1401c0300 | 42237 | `.pdata` only | — | mega kernel | Low |
| 0x1401ca800 | 43758 | `.pdata` only | — | mega kernel | Low |
| 0x1401d52f0 | 43781 | `.pdata` only (clone of 0x1401b57f0) | — | mega kernel clone | Low |
| 0x1401dfe00 | 42237 | `.pdata` only | — | mega kernel | Low |
| 0x1401ea300 | 43758 | `.pdata` only | — | mega kernel | Low |
| 0x1401f4df0 | 407 | `.pdata` only (detector clone-group ×4) | — | CPUID detector clone | Low |
| 0x1401f4f90 | 34 | `.pdata`; `af`+`pd 40`: cache `[0x149189e98]`; calls `0x1401f4df0` | cache dword | lazy-init wrapper #2 | High |
| 0x1401f4fc0 | 466 | `.pdata` only | — | small kernel | Low |
| 0x1401f51a0 | 514 | `.pdata`; `af`+`pd 40`: calls `0x1401f4f90` | none | tier-gated kernel | Medium |
| 0x1401f53b0 | 628 | `.pdata` only | — | small kernel | Low |
| 0x1401f5630 | 1318 | `.pdata` only | — | kernel | Low |
| 0x1401f5b60 | 1318 | `.pdata` only (called from 0x1401fa580 ladder) | — | tier kernel | Low |
| 0x1401f6090 | 2795 | `.pdata` only | — | kernel | Low |
| 0x1401f6b80 | 2795 | `.pdata` only | — | kernel clone | Low |
| 0x1401f7670 | 3862 | `.pdata` only | — | kernel | Low |
| 0x1401f8590 | 3862 | `.pdata` only | — | kernel clone | Low |
| 0x1401f94b0 | 1905 | `.pdata` only | — | kernel | Low |
| 0x1401f9c30 | 1905 | `.pdata` only | — | kernel clone | Low |
| 0x1401fa3b0 | 407 | `.pdata`; `af`+`pd 40` (detector shape) | mask (via clone) | CPUID detector clone #3 | Medium |
| 0x1401fa550 | 34 | `.pdata`; `af`+`pd 40`: cache `[0x149189e9c]`; calls `0x1401fa3b0` | cache dword | lazy-init wrapper #3 | High |
| 0x1401fa580 | 206 | `.pdata`; head in `pd` spillover: calls wrapper; `cmp eax,7`/`cmp eax,4`; calls `0x1401f5b60` | none | tier-dispatch trampoline | Medium |
| 0x1401fa650 | 2541 | `.pdata` only | — | kernel | Low |
| 0x1401fb040 | 2962 | `.pdata`; `af`+`pd 40` | none | AVX kernel | Medium |
| 0x1401fbbe0 | 2971 | `.pdata` only | — | kernel | Low |
| 0x1401fc780 | 3230 | `.pdata` only | — | kernel | Low |
| 0x1401fd420 | 2509 | `.pdata` only (called from 0x14021b3e0 ladder) | — | tier kernel | Low |
| 0x1401fddf0 | 2930 | `.pdata`; `af`+`pd 40` | none | AVX kernel | Medium |
| 0x1401fe970 | 2939 | `.pdata` only (called from 0x14021b4b0) | — | kernel | Low |
| 0x1401ff4f0 | 3214 | `.pdata`; `af`+`pd 40` | none | AVX kernel | Medium |
| 0x140200180 | 4006 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x140201130 | 4419 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x140202280 | 4458 | `.pdata` only | — | kernel | Low |
| 0x1402033f0 | 4722 | `.pdata` only | — | kernel | Low |
| 0x140204670 | 3990 | `.pdata` only | — | kernel | Low |
| 0x140205610 | 4403 | `.pdata` only | — | kernel | Low |
| 0x140206750 | 4458 | `.pdata` only (called from 0x14021b4b0) | — | kernel | Low |
| 0x1402078c0 | 4705 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x140208b30 | 5016 | `.pdata` only | — | kernel | Low |
| 0x140209ed0 | 5722 | `.pdata` only | — | kernel | Low |
| 0x14020b530 | 5706 | `.pdata` only | — | kernel | Low |
| 0x14020cb80 | 6153 | `.pdata` only | — | kernel | Low |
| 0x14020e390 | 5016 | `.pdata`; `af`+`pd 40` (clone of 0x140208b30) | none | kernel clone | Medium |
| 0x14020f730 | 5722 | `.pdata` only | — | kernel | Low |
| 0x140210d90 | 5706 | `.pdata` only | — | kernel | Low |
| 0x1402123e0 | 6153 | `.pdata` only | — | kernel | Low |
| 0x140213bf0 | 3471 | `.pdata` only | — | kernel | Low |
| 0x140214980 | 3834 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x140215880 | 3776 | `.pdata` only | — | kernel | Low |
| 0x140216740 | 4024 | `.pdata` only | — | kernel | Low |
| 0x140217700 | 3471 | `.pdata` only | — | kernel clone | Low |
| 0x140218490 | 3834 | `.pdata` only | — | kernel | Low |
| 0x140219390 | 3776 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x14021a250 | 4024 | `.pdata` only | — | kernel | Low |
| 0x14021b210 | 407 | `.pdata` only (detector clone-group ×4) | — | CPUID detector clone #4 | Low |
| 0x14021b3b0 | 34 | `.pdata`; `af`+`pd 40`: cache `[0x149189ea0]`; calls `0x14021b210` | cache dword | lazy-init wrapper #4 | High |
| 0x14021b3e0 | 207 | `.pdata`; head in `pd` spillover: calls wrapper; `cmp eax,7`/`cmp eax,4`; calls `0x1401fd420` | none | tier-dispatch trampoline | Medium |
| 0x14021b4b0 | 238 | `.pdata`; `af`+`pd 40`: calls `0x14021b3b0`, `0x1401fe970`, `0x140206750` | none | tier-dispatch trampoline | Medium |
| 0x14021b5a0 | 268 | `.pdata` only | — | small kernel | Low |
| 0x14021b6b0 | 243 | `.pdata` only | — | small kernel | Low |
| 0x14021b7b0 | 1521 | `.pdata` only (called by 0x14021c360/0x140220ef0) | — | kernel | Low |
| 0x14021bdb0 | 1455 | `.pdata` only | — | kernel | Low |
| 0x14021c360 | 59 | `.pdata`; `af`+`pd 40`: stages `[var_40h]` self-ptr + 2 dwords + xmm3→0; calls `0x14021b7b0` | none | arg-collector wrapper | High |
| 0x14021c3a0 | 2080 | head in `pd` spillover (`push rbp,r15..; sub rsp,0x100; lea rbp`) | none | big kernel (called by 0x14021e310/0x140222ea0) | Medium |
| 0x14021cbc0 | 2015 | `.pdata` only | — | kernel | Low |
| 0x14021d3a0 | 2021 | `.pdata` only | — | kernel | Low |
| 0x14021db90 | 1911 | `.pdata` only | — | kernel | Low |
| 0x14021e310 | 105 | `.pdata`; `af`+`pd 40`: stages args incl `0x3f800000` (1.0f); calls `0x14021c3a0` | none | arg-collector wrapper | High |
| 0x14021e380 | 2076 | head in `pd` spillover (same 0x100-frame prologue) | none | kernel (called by 0x1402202d0/0x140224e60) | Medium |
| 0x14021eba0 | 2009 | `.pdata` only | — | kernel | Low |
| 0x14021f380 | 1992 | `.pdata` only | — | kernel | Low |
| 0x14021fb50 | 1913 | `.pdata` only | — | kernel | Low |
| 0x1402202d0 | 105 | `.pdata`; `af`+`pd 40`: calls `0x14021e380` | none | arg-collector wrapper | High |
| 0x140220340 | 1521 | `.pdata` only (clone of 0x14021b7b0) | — | kernel clone | Low |
| 0x140220940 | 1455 | `.pdata` only | — | kernel | Low |
| 0x140220ef0 | 59 | `.pdata`; `af`+`pd 40`: calls `0x14021b7b0` | none | arg-collector wrapper | High |
| 0x140220f30 | 2080 | `.pdata` only (clone of 0x14021c3a0) | — | kernel clone | Low |
| 0x140221750 | 2015 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x140221f30 | 2021 | `.pdata` only | — | kernel | Low |
| 0x140222720 | 1911 | `.pdata` only | — | kernel clone | Low |
| 0x140222ea0 | 105 | `.pdata`; `af`+`pd 40`: calls `0x14021c3a0` | none | arg-collector wrapper | High |
| 0x140222f10 | 2076 | `.pdata` only | — | kernel | Low |
| 0x140223730 | 2009 | `.pdata` only | — | kernel | Low |
| 0x140223f10 | 1992 | `.pdata` only | — | kernel | Low |
| 0x1402246e0 | 1913 | `.pdata` only | — | kernel | Low |
| 0x140224e60 | 105 | `.pdata`; `af`+`pd 40`: calls `0x14021e380` | none | arg-collector wrapper | High |
| 0x140224ed0 | 3286 | head in `pd` spillover | none | kernel (called by 0x140226800) | Medium |
| 0x140225bb0 | 3141 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x140226800 | 61 | `.pdata`; `af`+`pd 40`: calls `0x140224ed0` | none | arg-collector wrapper | High |
| 0x140226840 | 4059 | `.pdata` only (called by 0x14022a6b0) | — | kernel | Low |
| 0x140227820 | 4000 | `.pdata` only | — | kernel | Low |
| 0x1402287c0 | 3991 | `.pdata` only | — | kernel | Low |
| 0x140229760 | 3911 | `.pdata` only | — | kernel | Low |
| 0x14022a6b0 | 106 | `.pdata`; `af`+`pd 40`: calls `0x140226840` | none | arg-collector wrapper | High |
| 0x14022a720 | 4054 | `.pdata` only (called by 0x14022e5a0) | — | kernel | Low |
| 0x14022b700 | 4005 | `.pdata` only | — | kernel | Low |
| 0x14022c6b0 | 3996 | `.pdata` only | — | kernel | Low |
| 0x14022d650 | 3910 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x14022e5a0 | 106 | `.pdata`; `af`+`pd 40`: calls `0x14022a720` | none | arg-collector wrapper | High |
| 0x14022e610 | 3286 | `.pdata` only (clone of 0x140224ed0) | — | kernel clone | Low |
| 0x14022f2f0 | 3141 | `.pdata` only | — | kernel clone | Low |
| 0x14022ff40 | 61 | `.pdata`; `af`+`pd 40` | none | arg-collector wrapper | High |
| 0x14022ff80 | 4059 | `.pdata` only | — | kernel | Low |
| 0x140230f60 | 4000 | `.pdata` only | — | kernel | Low |
| 0x140231f00 | 3991 | `.pdata` only | — | kernel | Low |
| 0x140232ea0 | 3911 | `.pdata` only | — | kernel | Low |
| 0x140233df0 | 106 | `.pdata`; `af`+`pd 40` | none | arg-collector wrapper | High |
| 0x140233e60 | 4054 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x140234e40 | 4005 | `.pdata` only | — | kernel | Low |
| 0x140235df0 | 3996 | `.pdata` only | — | kernel | Low |
| 0x140236d90 | 3910 | `.pdata` only | — | kernel | Low |
| 0x140237ce0 | 106 | `.pdata`; `af`+`pd 40` | none | arg-collector wrapper | High |
| 0x140237d50 | 4446 | `.pdata` only | — | kernel | Low |
| 0x140238eb0 | 4288 | `.pdata` only | — | kernel | Low |
| 0x140239f70 | 61 | `.pdata`; `af`+`pd 40` | none | arg-collector wrapper | High |
| 0x140239fb0 | 5854 | `.pdata`; `af`+`pd 40` | none | kernel | Medium |
| 0x14023b690 | 5767 | `.pdata`; `af`+`pd 40`; **spills past slice hi** into agent_002 | none | kernel (head only mine) | Medium |

## Shared knowledge (for other agents)

- **.pdata remains the boundary oracle for this binary** (agent_003/agent_004 convention, re-validated here): raw-byte prologue scan alone yields mostly mid-function false positives (20 aligned hits, only ~6 true starts) because MSVC interleaves `push`/`sub rsp` inside AVX kernels. Parse `.pdata` paddr `0x936d200` as 12-byte RVA triples; `Begin` in-slice ⇒ function. Verified live with `af`+`pd 40` on 46 samples — every prologue matched (`push`-chain / `sub rsp,imm8` at exactly Begin).
- **CPUID detector family is now at least 7 instances wave-wide** (agent_003: `0x14040bae0`, `0x140437250`, `0x140446aa0`; mine: `0x14014fa20`, `0x1401f4df0`, `0x1401fa3b0`, `0x14021b210`). Fingerprint: 407 B, `cpuid`×3, `test 0x8000000`, `xgetbv`, `pand [0x147122e70]`, tier in `eax`. Lazy wrappers are 34 B with contiguous `.data` caches: agent_003's sit at `0x149189eb0/eb4/eb8`, mine at `0x149189e94/e98/e9c/ea0` — **the cache block `0x149189e94`–`0x149189eb8`+ is a shared wave-wide anchor**; any `cmp dword [0x149189eXX],-1` is a tier-lazy-init. Tier ladders compare `eax` against 7 then 4 (agent_003 verified the same constants).
- **r2 batching gotcha (wave-wide):** `r2 -c 'aa; s X; af; pdf 40'` fails with `ERROR: Invalid ' ' subcommand` (the space after `pdf` is eaten). Working recipe: script file via `-i`, lines `aa` / `s <addr>` / `af` / `pd 40` (bare `pdf` also works once `af` has run). `timeout 240` per batch of ~18 `af`+`pd 40` completed fine (3 batches, exit 0).
- **No string `lea` in this slice's sampled heads (46/46).** `.rdata` numeric tables at `0x147122e70` (mask), `0x147122ea0`–`0x147122f80` (index progressions), `0x146fdc110`/`0x147001250` (double/1.0 constants) are the same neighbourhood agent_003/agent_004 cite — treat as shared SIMD-constant block, not game data. `strings.txt` neighbours `avx2`/`JSIMD_FORCEAVX2` are libjpeg; unreferenced here.
- **Clone-size groups are the fastest identity signal in this region:** 125/170 functions share sizes with ≥1 sibling (407×4, 34×4, 105×4, 106×4, 2270×4…). If your slice shows the same size twice, check the twin's prologue before naming either.
- Slice-edge straddlers (for neighbours): agent_000 owns the function containing `0x14011ec51` (preceding `0x14011ed60`); agent_002 owns most of `0x14023b690`–`0x14023cd17`. Cross-slice call target seen: `0x1400a2df0` (called from `0x140150256`) — agent_000's range.

## Honest negatives

- **aa-seeds: 0 covered / 0 in slice** — there was nothing to `af`+`pdf` from `aflj.json`; do not let the coordinator's merge count this shard's 170 `.pdata` entries as "seeds covered". They are `.pdata`-derived candidates, 46 of them r2-verified.
- **No candidate symbol names:** `TAT.hpp` grep for `avx|cpuid|isinstruction` returned 0 hits; no `lea`-string evidence exists in sampled code (46/46 heads). "FMemory/memcpy-class" is a *role inference* from instruction shape (broadcast/store loops, tier dispatch), not a proven symbol — marked Medium at best, and the specific owning subsystem (physics? audio? image?) is **undetermined**. libjpeg SIMD (`avx2`/`JSIMD_FORCEAVX2` strings) is a plausible owner for some clones but is **not evidenced from this slice** — no claim made.
- **124 of 170 table rows are `.pdata`-boundary-only** (not disassembled): their identities rest solely on size-group + neighbourhood. A `.pdata`-only row can still be wrong about role (e.g. a data-only RX entry in a non-`.text` section would pass the Begin filter — none observed, but not excluded per-row).
- **Raw prologue scan undercounts badly here:** 2232 `0x55` bytes in-slice, 234 at 16B alignment, but only 20 hit my strict patterns and 13 int3-run starts — versus 170 true `.pdata` starts. Most kernels begin mid-`push`-chain at non-pattern offsets (e.g. `0x14011ed60` starts `41 57…`, no `55`). Prologue hunting without `.pdata` would have missed >90% of this slice.
- **`r2 axt`/`/r` xrefs to the `.data` caches and `.rdata` masks were not run** (relocs unapplied; coordinator's R2_ANCHORS negative applies). Call-graph edges above come only from direct `call` insns seen in `pd 40` heads, not from xref search — indirect/virtual calls into these kernels are unmapped.
- Detector #4 `0x14021b210` and clone `0x1401f4df0` were **not** `pd`-sampled (only their wrappers were); their detector identity is by size-group (407×4) + wrapper call target, marked Low accordingly.
