# R2 WAVE shard — agent_003

- Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (157 MiB, base `0x140000000`)
- Slice (authoritative, `SLICES.md`): `0x14035a4f5`–`0x140478147` (.text), size `0x11dc52` (~1.17 MiB)
- aa-seeds in slice: **0** (verified: `aflj.json` filtered to slice = empty; matches SLICES.md count 0)
- Method: raw byte prologue scan (16B-aligned `push`/`sub rsp` after `ret`/`int3`) → 17 hits; cross-checked against **.pdata** (`RUNTIME_FUNCTION` table, paddr `0x936d200`, 12-byte entries) which gives authoritative `BeginAddress/EndAddress` → **90 functions fully inside slice**, every one `pd 40`-verified with r2 (`aa; s <addr>; pd 40`). No `aaa`, no Ghidra, read-only.
- Prior shards read first: none existed at start (dir contained only INDEX/SLICES/aflj/sections). `R2_ANCHORS.md` read; reused anchor: coordinator's `axt`-empty negative for .rdata VAs (consistent with findings below).

## Headline findings

1. **Slice start lands mid-function.** `.pdata` straddler `0x140353f50`–`0x1403612b9` (size `0xd369`, owned mainly by agent_002). Linear `pd` from `0x14035a4f5` decodes AVX-512 shift/permute soup (`vextractps`, `vinsertf128`, `vmaskmovps [rsp+0xe20]`, `[rbp+0x1028]` live) — confirms mid-function entry. Note: `0xd369` size recurs at `0x14038ccf0` (clone group).
2. **Slice end cuts a function.** `0x140477800`–`0x14047b1c7` (size `0x39c7`) spills past `0x140478147` into agent_004's range; only its head is in-slice.
3. **12 gigantic SIMD kernels** (`0x1403612d0`–`0x1403fe520`, each `0xd534`–`0xf28e` ≈ 54–62 KB). First verified in depth: `0x1403612d0` = `push rbp,r15..rbx; mov eax,0x1178; call 0x146e757c0; sub rsp,rax; lea rbp,[rsp+0x80]; vmovaps [rbp+0x10e0],xmm15 … and rsp,-32`-style dynamic frame with 32-byte alignment. These are almost certainly template-instantiated bulk vector math (physics/animation?) — **no identifying strings**.
4. **Three cloned CPUID feature-tier detectors** (`0x14040bae0`, `0x140437250`, `0x140446aa0`, each `0x197`): `push rsi/rdi/rbx; sub rsp,0x20; cpuid@(leaf1,7,7.1); test 0x8000000; pand xmm,[0x147122e70]; xgetbv; test al,0xe6; …` computes a tier index in `eax` (values 0–9 via `cmovne edi,edx`, `mov eax,5/6`, `lea edx,[rax+7]`), i.e. AVX/SSE/AVX-512 capability level. Each lazily cached: wrappers `0x14040bc80`/`0x1404373f0`/`0x140446c40` (`0x22`): `cmp dword [0x149189eb0/eb4/eb8],-1; je <init>; ret` / store result back.
5. **Tier-dispatch trampolines**: call lazy-init, `mov eax,[cache]; cmp eax,7; jl L1; cmp eax,4; jl L2; cmp eax,3; …` then call the tier-matched kernel. Verified chains: `0x140437420` (→ `0x1404100c0`, `0x140418830`, `0x140425e30`, `0x140432a50`, tail `call 0x146e8296a`), `0x140437560`, `0x140437710`, `0x140446c70`, `0x140446d00`. Fallthrough past the ladder calls `0x146e8296a` (outside slice, agent_095/096 region) — likely the scalar/generic fallback.
6. **Clone pairs everywhere**: 27 size-groups have ×2 (×3 for the CPUID trio). Same size ⇒ same template instantiation at different ISA tier or float/double width. E.g. `0x94e`: `0x14040cb30`/`0x1404100c0` (identical `[rbp+0x170/0x168/0x160]` vmovss prologue); `0x217f`: `0x14040df40`/`0x1404114d0` (both `[r14-0x60]` vmovupd); `0x2ac6`: `0x140415d60`/`0x14041af40` (both `vmovsd xmm0,[rsp+0x490]`).
7. **No string `lea` anywhere in first 40 insns of any of the 90.** All `lea` are stack/arithmetic (`lea rbp,[rsp+0x80]` ×38, `lea r11d,[rax+7]`…). .rdata refs are numeric SIMD constants only: masks `[0x147122e70]`/`[0x147122e80]`, constant blocks `0x147122ea0`…`0x147123c40`, `0x1471268e0`, scalar `[0x1470dd2d0]`, `[0x146fdc0d0]`. `TAT.hpp` grep for `memcpy|memset|memmove|Memcpy|MemZero|FMemory::` ⇒ **zero hits** (header is pure structs/enums) — so no symbol-name candidates can be evidenced for this slice.

## Function table (90 .pdata-verified; size = End−Begin from .pdata)

Confidence = confidence in the *role description* (boundary/size itself is .pdata + r2-`pd`-verified = certain for all rows). No symbol names claimed (no string/TAT.hpp evidence).

| addr | size | evidence | strings | candidate / role | conf |
|---|---|---|---|---|---|
| 0x1403612d0 | 0xf19e | push rbp,r15..rbx; `mov eax,0x1178; call 0x146e757c0`; `lea rbp,[rsp+0x80]`; xmm8-15 spills | none (first 40) | AVX-512 bulk kernel A (probe-once frame sizing) | Medium |
| 0x140370470 | 0xf28e | push rbp…; vmovss `[rbp+0x11a8/0x1178/0x1170]` | none | AVX-512 bulk kernel B | Low |
| 0x14037f700 | 0xd5e4 | push rbp… | none | AVX-512 bulk kernel (clone-size group) | Low |
| 0x14038ccf0 | 0xd369 | push rbp…; vmovss `[rbp+0xff0]` | none | clone of straddler 0x140353f50 | Low |
| 0x14039a070 | 0xf098 | push r15… | none | bulk kernel, clone of 0x1403d2db0 | Low |
| 0x1403a9110 | 0xf182 | push r15… | none | bulk kernel, clone of 0x1403e1e50 | Low |
| 0x1403b82a0 | 0xd534 | push r15… | none | bulk kernel, clone of 0x1403f0fe0 | Low |
| 0x1403c57e0 | 0xd5b4 | push r15… | none | bulk kernel, clone of 0x1403fe520 | Low |
| 0x1403d2db0 | 0xf098 | push r15… | none | clone of 0x14039a070 | Low |
| 0x1403e1e50 | 0xf182 | push r15… | none | clone of 0x1403a9110 | Low |
| 0x1403f0fe0 | 0xd534 | push r15… | none | clone of 0x1403b82a0 | Low |
| 0x1403fe520 | 0xd5b4 | push r15… | none | clone of 0x1403c57e0 | Low |
| 0x14040bae0 | 0x197 | push rsi/rdi/rbx; sub rsp,0x20; cpuid 1/7/7.1; xgetbv; pand `[0x147122e70]`; tier→eax (0..9) | mask 0x147122e70/80 (numeric) | CPU feature-tier detector #1 | Medium |
| 0x14040bc80 | 0x22 | `cmp dword [0x149189eb0],-1; je call 0x14040bae0; mov [..],eax; ret` | — | lazy-init wrapper for detector #1 | Medium |
| 0x14040bcb0 | 0x381 | push r15..rbx prologue | none | tier kernel | Low |
| 0x14040c040 | 0x287 | push r15… | none | tier kernel | Low |
| 0x14040c2d0 | 0x314 | push r15… | none | tier kernel | Low |
| 0x14040c5f0 | 0x23f | push r15… | none | tier kernel | Low |
| 0x14040c830 | 0x2fe | push r15… | none | tier kernel | Low |
| 0x14040cb30 | 0x94e | push rbp,r15..; `lea rbp,[rsp+0x80]`; vmovss `[rbp+0x170/0x168/0x160]` | none | float kernel, clone of 0x1404100c0 | Low |
| 0x14040d480 | 0xabb | push rbp…; vmovss `[rbp+0x160]` | none | float kernel, clone of 0x140410a10 | Low |
| 0x14040df40 | 0x217f | push r15,r14; `lea r14,[rdi+0x60]`; vmovupd `[r14-0x60]` | none | f64-vector kernel, clone of 0x1404114d0 | Low |
| 0x1404100c0 | 0x94e | identical prologue to 0x14040cb30 | none | clone of 0x14040cb30 | Low |
| 0x140410a10 | 0xabb | identical prologue to 0x14040d480 | none | clone of 0x14040d480 | Low |
| 0x1404114d0 | 0x217f | identical prologue to 0x14040df40 | none | clone of 0x14040df40 | Low |
| 0x140413650 | 0x107e | push rbp,r15..rbx; sub rsp,0x278; `lea rbp,[rsp+0x80]`; spills xmm8-15; `and rsp,-32`; vmovss `[rbp+0x270/0x268/0x260]`; r11d align-8 math | none | AVX kernel (dynamically aligned frame), clone of 0x140418830 | Medium |
| 0x1404146d0 | 0x168b | push rbp…; vmovss `[rbp+0x2a0]` | none | AVX kernel, clone of 0x1404198b0 | Low |
| 0x140415d60 | 0x2ac6 | push r15…; vmovsd `[rsp+0x490]` | none | AVX kernel, clone of 0x14041af40 | Low |
| 0x140418830 | 0x107e | same prologue as 0x140413650 | none | clone of 0x140413650 | Low |
| 0x1404198b0 | 0x168b | same prologue as 0x1404146d0 | none | clone of 0x1404146d0 | Low |
| 0x14041af40 | 0x2ac6 | same prologue as 0x140415d60 | none | clone of 0x140415d60 | Low |
| 0x14041da10 | 0x1d85 | push rbp…; vmovss `[rbp+0x410/0x408/0x400]` | none | AVX kernel, clone of 0x140425e30 | Low |
| 0x14041f7a0 | 0x267b | push rbp…; vmovss `[rbp+0x420]` | none | AVX kernel, clone of 0x140427bc0 | Low |
| 0x140421e20 | 0x4010 | push r15…; vmovsd `[rsp+0x740]` | none | AVX kernel, clone of 0x14042a240 | Low |
| 0x140425e30 | 0x1d85 | same prologue as 0x14041da10 | none | clone of 0x14041da10 | Low |
| 0x140427bc0 | 0x267b | same prologue as 0x14041f7a0 | none | clone of 0x14041f7a0 | Low |
| 0x14042a240 | 0x4010 | same prologue as 0x140421e20 | none | clone of 0x140421e20 | Low |
| 0x14042e250 | 0x13d5 | push r15… | none | AVX kernel, clone of 0x140432a50 | Low |
| 0x14042f630 | 0x17ed | push r15… | none | AVX kernel, clone of 0x140433e30 | Low |
| 0x140430e20 | 0x1c2d | push r15… | none | AVX kernel, clone of 0x140435620 | Low |
| 0x140432a50 | 0x13d5 | same prologue as 0x14042e250 | none | clone of 0x14042e250 | Low |
| 0x140433e30 | 0x17ed | same prologue as 0x14042f630 | none | clone of 0x14042f630 | Low |
| 0x140435620 | 0x1c2d | same prologue as 0x140430e20 | none | clone of 0x140430e20 | Low |
| 0x140437250 | 0x197 | byte-identical shape to 0x14040bae0 (cpuid/xgetbv/pand `[0x147122e70]`) | mask 0x147122e70 (numeric) | CPU feature-tier detector #2 | Medium |
| 0x1404373f0 | 0x22 | `cmp dword [0x149189eb4],-1; je call 0x140437250` | — | lazy-init wrapper for detector #2 | Medium |
| 0x140437420 | 0x133 | push r14,rsi,rdi,rbp,rbx; sub 0x70; xmm6-8 spills; `call 0x1404373f0`; `cmp eax,7; jl…` ladder → 0x1404100c0/0x140418830/0x140425e30/0x140432a50; tail `call 0x146e8296a` | none | tier-dispatch trampoline (3 floats + int arg) | Medium |
| 0x140437560 | 0x1a6 | push r15..rbx; sub 0x78; many stack args; `call 0x1404373f0`; `cmp eax,7` ladder | none | tier-dispatch trampoline (wide args) | Medium |
| 0x140437710 | 0x10c | push r15..rbx; sub 0x48; `call 0x1404373f0`; `cmp eax,7` ladder; const blocks `[0x147122ea0/0xec0/0xee0]`, `[0x1471231e0…]` | consts (numeric) | tier-dispatch trampoline (ptr args) | Medium |
| 0x140437820 | 0xd5a | push r14…; vmovdqa ymm1-3 `[0x147122ea0/ec0/ee0]`; vmovaps ymm4-27 `[0x1471231e0…0x1471268e0]` | consts (numeric) | AVX-512 kernel, clone of 0x140438fd0 | Low |
| 0x140438580 | 0xa44 | push r15…; vmovss `[0x146fdc0d0]` | none | AVX kernel, clone of 0x140439d30 | Low |
| 0x140438fd0 | 0xd5a | same prologue as 0x140437820 | consts (numeric) | clone of 0x140437820 | Low |
| 0x140439d30 | 0xa44 | same prologue as 0x140438580 | none | clone of 0x140438580 | Low |
| 0x14043a780 | 0x10e8 | push r14… | none | AVX kernel, clone of 0x14043cae0 | Low |
| 0x14043b870 | 0x1265 | push r15… | none | AVX kernel (unique size) | Low |
| 0x14043cae0 | 0x10e8 | same prologue as 0x14043a780 | none | clone of 0x14043a780 | Low |
| 0x14043dbd0 | 0x975 | push r15… | none | AVX kernel (unique size) | Low |
| 0x14043e550 | 0x18ca | push r15… | none | AVX kernel, clone of 0x140441200 | Low |
| 0x14043fe20 | 0x13d4 | push r15… | none | AVX kernel (near-clone of 0x18ca group, −0xF6) | Low |
| 0x140441200 | 0x18ca | same prologue as 0x14043e550 | none | clone of 0x14043e550 | Low |
| 0x140442ad0 | 0xa14 | push r15… | none | AVX kernel (unique size) | Low |
| 0x1404434f0 | 0xaae | push r15… | none | AVX kernel, clone of 0x140445500 | Low |
| 0x140443fa0 | 0x1552 | push r15… | none | AVX kernel (unique size) | Low |
| 0x140445500 | 0xaae | same prologue as 0x1404434f0 | none | clone of 0x1404434f0 | Low |
| 0x140445fb0 | 0xae2 | push r15… | none | AVX kernel (unique size) | Low |
| 0x140446aa0 | 0x197 | third copy of CPUID detector (cpuids @0x140446aae/ac0) | mask (numeric, .rdata) | CPU feature-tier detector #3 | Medium |
| 0x140446c40 | 0x22 | `cmp dword [0x149189eb8],-1; je call 0x140446aa0` | — | lazy-init wrapper for detector #3 | Medium |
| 0x140446c70 | 0x90 | push r14,rsi,rdi,rbx; sub 0x28; `call 0x140446c40`; ladder `cmp eax,7/4/3` → 0x140438fd0, 0x14043cae0, … | none | tier-dispatch trampoline (4-arg) | Medium |
| 0x140446d00 | 0xc9 | push r15,r14,rsi,rdi,rbp,rbx; sub 0x38; 2 extra stack args (`[rsp+0x98]`,`[rsp+0x90]`); `call 0x140446c40`; ladder → 0x140439d30, … | none | tier-dispatch trampoline (6-arg) | Medium |
| 0x140446dd0 | 0x1be5 | push rbp… (long body; dispatch family continues) | none in first 40 | AVX kernel via tier dispatch (family B) | Low |
| 0x1404489c0 | 0x1d91 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x14044a760 | 0x1d13 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x14044c480 | 0x1f26 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x14044e3b0 | 0x29c8 | push rbp… | none | AVX kernel B, clone of 0x1404604e0 | Low |
| 0x140450d80 | 0x2aab | push rbp… | none | AVX kernel B, clone of 0x140462eb0 | Low |
| 0x140453830 | 0x2b07 | push rbp… | none | AVX kernel B, clone of 0x140465960 | Low |
| 0x140456340 | 0x2c36 | push rbp… | none | AVX kernel B, clone of 0x140468470 | Low |
| 0x140458f80 | 0x1bc5 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x14045ab50 | 0x1d71 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x14045c8d0 | 0x1cf3 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x14045e5d0 | 0x1f06 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x1404604e0 | 0x29c8 | same prologue as 0x14044e3b0 | none | clone of 0x14044e3b0 | Low |
| 0x140462eb0 | 0x2aab | same prologue as 0x140450d80 | none | clone of 0x140450d80 | Low |
| 0x140465960 | 0x2b07 | same prologue as 0x140453830 | none | clone of 0x140453830 | Low |
| 0x140468470 | 0x2c36 | same prologue as 0x140456340 | none | clone of 0x140456340 | Low |
| 0x14046b0b0 | 0x2189 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x14046d240 | 0x23a9 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x14046f5f0 | 0x228b | push rbp… | none | AVX kernel B (unique) | Low |
| 0x140471880 | 0x281d | push rbp… | none | AVX kernel B (unique) | Low |
| 0x1404740a0 | 0x3760 | push rbp… | none | AVX kernel B (unique) | Low |
| 0x140477800 | 0x39c7 | push rbp… (**spills past slice hi into agent_004**) | none | AVX kernel B (head only in-slice) | Low |

## Shared knowledge (for other agents)

- **.pdata is the authoritative boundary source for this binary**: `RUNTIME_FUNCTION` entries (12 B: Begin/End/UnwindInfo RVA) at paddr `0x936d200` vaddr `0x149713000`, 509,525 entries total. Parsing it (python `struct '<III'`) gives exact function starts/ends for any slice — far more reliable than prologue byte-scanning (my raw 16B-aligned scan found 17 hits, **8 of them mid-function false positives** inside the 12 huge kernels: `0x140361ec0`, `0x140365b20`, `0x140371700`, `0x140382040`, `0x140390e70`, `0x14043ada0`, `0x14043d100` decode as `push rbp` byte `0x55` inside AVX-512 streams). **Recommendation: every agent should mirror .pdata for its slice before trusting prologue hits.**
- **CPUID tier-detector pattern recurs at least 3× in this slice** (0x14040bae0, 0x140437250, 0x140446aa0 — likely one per *library translation unit* that vendored its own copy; caches at .data `0x149189eb0/b4/b8`, masks at `.rdata 0x147122e70/80`). Expect the same trio shape in other agents' slices wherever SIMD kernels appear. Dispatch-ladder idiom: `cmp eax,7; jl …; cmp eax,4; jl …; cmp eax,3; …` with fallthrough `call` to a generic implementation (here `0x146e8296a`, tail region — check sibling shards in agents 095/096 for its identity).
- **Huge-kernel frame probe**: `mov eax,<big imm>; call 0x146e757c0; sub rsp,rax` (seen at `0x1403612d0`, imm `0x1178`) — i.e. these kernels size their stack dynamically (alloca-style / `__chkstk`-adjacent). `0x146e757c0` is a shared runtime helper; likely the MSVC stack-probe/`_alloca_probe` family (not verified — claimed as role only).
- Slice-boundary straddlers to hand off: `0x140353f50` (agent_002 owns most) and `0x140477800` (agent_004 owns the tail `0x140478147`–`0x14047b1c7`).
- Coordinator anchor reuse: `R2_ANCHORS.md` "axt empty for .rdata VAs" is consistent with this slice — all .rdata refs here are immediate numeric constants (`pand`/`vmovdqa`), not string pointers, so no xref-based naming is possible from r2 alone here.

## Honest negatives

- **0 aa-seeds** in slice (both SLICES.md count and direct `aflj.json` filter agree); seed coverage 0/0.
- **No string references found** in the first 40 instructions of any of the 90 functions (all `lea` are stack/arithmetic). Deeper bodies (up to 62 KB) were not fully disassembled — a `lea`-to-string deeper inside a huge kernel cannot be excluded, only the entry windows are cleared.
- **No candidate symbol names evidenced**: strings grep (`strings.txt`) yielded no .rdata-string targets for this slice, and `TAT.hpp` contains no `memcpy/memset/FMemory` symbols to grep-match against. All names above are descriptive roles, explicitly not symbol claims.
- Raw prologue scan alone would have misreported 8 mid-function addresses as functions (listed under Shared knowledge) — discarded via .pdata cross-check.
- Full-body `af`/`pdf` per function was replaced by `pd 40` entry windows plus targeted deeper dumps (detectors, trampolines, `0x1403612d0` head); call-graph completeness inside the 12 huge kernels is **not verified from r2** (same limitation class as `R2_ANCHORS.md` honest negatives).
