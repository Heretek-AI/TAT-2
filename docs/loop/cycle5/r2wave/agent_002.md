# R2 agent_002 shard — slice 0x14023c8a3–0x14035a4f5 (2026-12-11)

- Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- Slice (SLICES.md row agent_002): VA `[0x14023c8a3, 0x14035a4f5)`, file offsets `[0x23bea3, 0x359af5)`, size 0x11dc52. **0 aa-seeds** (verified against aflj.json: 0/848 entries in range).
- Method: Python byte-scan of the slice for 16B-aligned MSVC prologue patterns (push-sequence + `sub rsp,imm` / `lea rbp,[rsp]`) preceded within 16 bytes by `ret`/`int3`/nop padding, then `r2 -q -e scr.color=0 -c 'aa; afr @ <addr>; afl~<addr>'` and `pd`/`pdf` per candidate (never `aaa`, never `-w`). `af <addr>` alone failed (`Cannot find function`); `afr @` works. RIP-relative `lea` byte-scan over every confirmed function found **zero** lea-to-.rdata string references (see negatives), so no `strings.txt` hits and no `TAT.hpp` candidate names are claimed anywhere below — labels are behavioural descriptions, not names.
- Sizes are `afr`/`afl` byte sizes from r2 (read-only run this session).

## Confirmed / candidate functions

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x14023f970 | 106 | pd-verified: `push rbp; push rsi; sub rsp,0x88; lea rbp,[rsp+0x80]; and rsp,-32`, builds stack struct `{&local@rsp+0x58, f, i, i, 0, 1.0f(0x3f800000), 0}` then `call 0x140239fb0` (agent_001 slice) | none | (none claimed) thin struct-forwarding wrapper | high (entry+behaviour) |
| 0x14023f9e0 | 5879 | afr entry; prologue `push rbp; push r15,r14,r13,r12,rsi,rdi,rbx; sub rsp,0x318`, AVX xmm6–15 spill | none observed | (none claimed) large vector kernel | high entry, low purpose |
| 0x1402453e0 | 106 | afr entry; same 55 56 48 81 ec entry-byte family as 0x14023f970 after `ret`+nop pad | none | (none claimed) | high entry |
| 0x1402465b0 | 4283 | pd-verified: 5 pushes, `sub rsp,0x1f0`, `and rsp,-32`, count loop (`[rbp+0x1c0]`, align-down-8), AVX-512 reg spills (xmm6–15), `vaddss …, dword [0x146fef0a0]`, unrolled gather loop | none | (none claimed) AVX-512 gather/dot kernel | high entry |
| 0x140247670 | 61 | pdf-verified: `push rbp; sub rsp,0x70; lea rbp,[rsp+0x70]`, packs `{self-ptr, arg_30h, arg_38h, xmm3}` on stack, `call 0x140237d50` (agent_001) | none | (none claimed) thin wrapper | high |
| 0x14024d070 | 106 | afr entry; entry bytes identical to 0x14023f970 (template twin) | none | (none claimed) | high entry |
| 0x140252ae0 | 106 | afr entry; same wrapper family | none | (none claimed) | high entry |
| 0x140252b50 | 2526 | pd-verified: 5 pushes, `sub rsp,0xc0`, SSE xmm6–15 spills, stack-count loop, `lea eax,[r10+3]; and eax,-4` | none | (none claimed) SSE vector kernel | high entry |
| 0x140253540 | 2326 | pd-verified: same prologue family, count from `[rsp+0x100]`, `addss xmm1, dword [0x146fef0a0]`, shufps broadcast | none | (none claimed) SSE vector kernel | high entry |
| 0x140253ea0 | 3442 | afr entry (found via call xref from wrappers); `push r15,r14,r13,r12,rsi,rdi,rbp,rbx; sub rsp,0x158` | none observed | (none claimed) large kernel, callee of the 105 B wrappers | high entry |
| 0x140257150 | 105 | pd-verified: `push rsi; sub rsp,0x70`, packs `{ptr, float, int, int}` + `{0, 1.0f, 0}`, `call 0x140253ea0` | none | (none claimed) thin wrapper | high |
| 0x14025a400 | 105 | afr entry; wrapper family | none | (none claimed) | high entry |
| 0x14025a470 | 2526 | afr entry; exact-size twin of 0x140252b50 (template twin) | none | (none claimed) | high entry |
| 0x14025ae60 | 2326 | afr entry; exact-size twin of 0x140253540 | none | (none claimed) | high entry |
| 0x14025ea70 | 105 | afr entry; wrapper family | none | (none claimed) | high entry |
| 0x140261d20 | 105 | afr entry; wrapper family | none | (none claimed) | high entry |
| 0x140261d90 | 407 | **pd-verified**: `cpuid` leaf 1 (ecx/edx → r8/r9), leaf 7/0 (ebx→r10, ecx→edi, edx→esi), leaf 7/1 (eax→r11) gated by `test eax,eax; jle`; `xgetbv` + `not eax; test al,0xe6`; feature-mask tests (`and eax,0x10020; cmp 0x10020`, `test ecx,0x10020000`, `cmp r10d,0xc0000000`, `test edi,0x5000`, `test r11b,0x10`, `test esi,0x800000`); returns small feature-level code (6/7/9 paths) | none | (none claimed) CPUID ISA feature-level selector | high (behaviour read) |
| 0x140261f30 | ~34 | **pd-verified**: `sub rsp,0x28; cmp dword [0x149189ea4],-1; je call 0x140261d90; mov [0x149189ea4],eax; ret` — lazy cached getter for the selector above | none | (none claimed) cached feature-level getter | high |
| 0x140261f60 | 278 | afr entry immediately after getter; 7-push prologue, same arg-save pattern as dispatch cluster | none | (none claimed) dispatch-family member | high entry |
| 0x140262080 | 345 | pd-verified: saves rcx,rdx,r8,r9 + 5 stack args, `call 0x140261f30`, `cmp eax,7; jl` / `cmp eax,4; jl`, dispatch to ISA-specific kernels | none | (none claimed) ISA-dispatch wrapper | high |
| 0x1402623a0 | 345 | afr entry; identical prologue shape to 0x140262080 | none | (none claimed) ISA-dispatch wrapper | high entry |
| 0x140262500 | 249 | pd-verified: same pattern, dispatches `call 0x140222720` in the ≥7 path and `call 0x140220940`/`0x14022f2f0`-class kernels | none | (none claimed) ISA-dispatch wrapper | high |
| 0x140262720 | 345 | afr entry; wrapper family | none | (none claimed) | high entry |
| 0x140262a40 | 345 | afr entry; wrapper family | none | (none claimed) | high entry |
| 0x140262ba0 | 249 | pd-verified prologue; wrapper family | none | (none claimed) | high entry |
| 0x140262ca0 | 206 | pd-verified: `call 0x140261f30`, `cmp eax,7; jl`, stack-arg repack | none | (none claimed) ISA-dispatch wrapper | high |
| 0x140262d70 | 249 | pd-verified: same pattern incl. `call 0x140261f30` | none | (none claimed) ISA-dispatch wrapper | high |
| 0x140262e70 | 174 | pd-verified: `call 0x140261f30`, `cmp eax,7`/`4`, dispatches `call 0x140220940` (≥7) / `call 0x14022f2f0` (<7) | none | (none claimed) ISA-dispatch wrapper | high |
| 0x14025b780 | ? | bare `sub rsp,0x58` entry (same bytes as 0x140253e60); `/r` sweep this session: `fcn.14025b780 @ 0x14025b7af [CALL] call fcn.140252b50` — so it IS a real function, not mid-function; size not afr-measured | none | (none claimed) wrapper into 0x140252b50 kernel | med |
| 0x140253e60 | ? | bare `sub rsp,0x58` entry (twin bytes of 0x14025b780); `/r` sweep shows a call to `fcn.140252b50` at 0x140253e8f attributed `(nofunc)` — likely this entry; not afr-measured | none | (none claimed) | med-low |
| 0x14027dae0 | 407 | **pd-verified**: byte-identical prologue + body shape to 0x140261d90 (cpuid selector copy #2) | none | (none claimed) CPUID selector duplicate | high |
| 0x14027dcb0 | 174 | pd-verified: parallels 0x140262e70 but calls `0x14027dc80` and tests global `[0x149189ea8]` (`cmp eax,7`/`4`) | none | (none claimed) ISA-dispatch wrapper (second family) | high |
| 0x14027dd60 | 201 | pd-verified: calls `0x14027dc80`, global `[0x149189ea8]`, dispatches `call 0x140265480` (in-slice) in ≥7 path | none | (none claimed) ISA-dispatch wrapper (second family) | high |
| 0x140296420 | 407 | **pd-verified**: cpuid selector copy #3, identical shape to 0x140261d90 | none | (none claimed) CPUID selector duplicate | high |
| 0x140265480 | ? | observed as direct `call` target from 0x14027dd60; entry bytes `55 41 57 41 56 41 55 41…` at 16B alignment; size not afr-measured this session | none known | (none claimed) dispatch kernel target | med (entry bytes + call site) |
| 0x14027dc80 | ? | call target of 0x14027dcb0/0x14027dd60 with identical `cmp eax,7`/`4` + global `[0x149189ea8]` test pattern; body not pd-read | none known | (none claimed) parallel lazy feature getter (inferred) | med |

## Shared knowledge (for other agents)

- **CPUID feature-level selector, three copies**: `0x140261d90`, `0x14027dae0`, `0x140296420` (407 B each, same body). Reads CPUID leaf 1 + leaf 7 subleaves 0/1, `xgetbv` OS-support check, tests AVX/AVX2/FMA-class feature bits, returns a small integer level (observed constants 6, 7, 9 in the code paths). Cached globals: `[0x149189ea4]` (selector #1 pair) and `[0x149189ea8]` (selector #2 pair). R2 annotates the `cmp eax,7` `[0x149189ea4]` loads as `reloc.WS2_32.dll_getsockopt` — that is a reloc-name artefact, not a real import call; treat the global as [+0x189ea4] data.
- **Lazy getter idiom** (`0x140261f30`, pd-verified): `cmp dword [G],-1; jne done; call SELECTOR; mov [G],eax; done: ret`. `0x14027dc80` is inferred to be the same idiom for `[0x149189ea8]` (calls from 0x14027dcb0/0x14027dd60 match exactly) — verify by pd before relying on it.
- **ISA-dispatch wrapper cluster** `0x140262080–0x140262e70` and `0x14027dcb0`/`0x14027dd60`: save rcx/rdx/r8/r9 + stack args → call feature getter → `cmp eax,7; jl A; cmp eax,4; jl B; fallthrough C`. Three kernel tiers selected by the CPUID level. This is the classic UE FBaseVector/FMatrix-style SIMD dispatch shape; **no function names are claimed** (no string evidence in-slice). `/r` sweep this session adds: `0x140262e70 → call 0x1402465b0 @ 0x140262ee8`; `0x140262ca0 → call 0x140247670 @ 0x140262d31` (the 61 B wrapper is one of the dispatch tiers).
- **Out-of-slice callees (flag for agent_001, slice 0x14011ec51–0x14023c8a3)**: `0x140239fb0` (called by 0x14023f970), `0x140237d50` (called by 0x140247670), dispatch kernels `0x140222720`, `0x140220940`, `0x14022f2f0`. All called from pd-verified sites above.
- **In-slice dispatch target**: `0x140265480` (called from 0x14027dd60 ≥7 path).
- **Vector kernel twins**: `0x140252b50`≡`0x14025a470` (2526 B) and `0x140253540`≡`0x14025ae60` (2326 B) — same size, same prologue family; likely template instantiations. Both SSE (non-VEX) gather loops. `0x1402465b0` is the AVX-512 variant using constant `dword [0x146fef0a0]` (also used by 0x140253540). Constants `0x146fef0a0`, masks `0x147122e70`/`0x147122e80` (from selector body) live in .rdata — reusable anchors.
- **Thin 105–106 B wrappers** (`0x14023f970`, `0x1402453e0`, `0x14024d070`, `0x140252ae0`, `0x140257150`, `0x14025a400`, `0x14025ea70`, `0x140261d20`): build a 0x60-byte on-stack struct `{ptr-to-stack-slot, float, int, int, 0, 1.0f, 0}` and call one kernel. `0x1402476b0` (next entry after 0x140247670's `ret`) is another multi-push entry seen in pd but not afr-measured.

## Honest negatives

- **No string anchors in this slice.** Byte-scan for RIP-relative `lea` (`48/4c/49 8d modrm&0xc7==0x05`) across all 31 confirmed functions found zero lea→.rdata/string references; consequently `strings.txt` grep and `TAT.hpp` name lookup produced nothing and **no candidate names are claimed**. This range is numeric kernel code (vector math + CPU dispatch), not UI/logic code.
- **Rejected prologue lookalikes**: ~20 aligned `0x55`-prefixed sites in `0x14028dec0–0x1403580d0` (e.g. 0x14028dec0, 0x14029a6f0, 0x1402a30b0, 0x1402bbe30, 0x1402bd950, 0x1402c47f0, 0x1402dcdc0, 0x1402eef90, 0x1402f0a40, 0x140304580, 0x140315190, 0x1403580d0) disassemble as mid-instruction garbage (`push rbp; leave; and ch,al`, `out dx,al; jo …`) — these are operand bytes inside dense VEX/ymm code, **not** entries. The whole `0x14028dec0–0x14035a4f5` stretch appears to be one or a few giant vector kernels; their true boundaries need a `.pdata` (RUNTIME_FUNCTION, VA 0x149713000) walk — not claimed here.
- Bare `sub rsp,imm` sites at `0x140253e60`/`0x14025b780`: initially excluded, then the `/r` sweep showed `fcn.14025b780 → call 0x140252b50`, so 0x14025b780 is a real function (now in the table, med confidence, size unmeasured); 0x140253e60 stays med-low.
- Sizes for `0x140261f30` (~34 B from pd extent), `0x140265480` and `0x14027dc80` are unmeasured/inferred as flagged in the table.
- The 0x14028xxx–0x14035axxx giant-kernel region and the large `0x14023f9e0` body were entry-verified only; internal basic blocks/calls were not mapped (budget: ~40-insn pdfs per INDEX method).
