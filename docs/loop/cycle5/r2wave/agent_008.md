# R2 agent 008 shard — slice 0x1408ef28f–0x140a0cee1

- Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- Slice (authoritative, `SLICES.md`): `0x1408ef28f`–`0x140a0cee1` (~0x11DC52 bytes).
- Seeds: **0/0** — committed `aflj.json` has 0 entries in-slice; independently re-run `r2 -q -c 'aa; aflj'` reproduced the identical 848-address set, also 0 in-slice. No seed `pdf` was applicable.
- Method/deviation (honest): enumerated all 178 `.pdata` RUNTIME_FUNCTION boundaries with start in-slice (see Shared knowledge) as prologue candidates — a superset of the linear-MSVC-prologue scan — then verified samples with `r2 af`+`pdf`/`pd` (no `aaa`, no Ghidra, no `-w`). Full 200,000-instr linear `pd` dump parsed for `lea`/`call` (file-offset strings via `sections.txt`: `.rdata` VA `0x146fa2000` ↔ file `0x6fa1400`; `.text` VA `0x140001000` ↔ file `0x600`). `TAT.hpp` grepped for candidate names (`check`/`simd`/`chkstk` — no symbol evidence; see negatives).
- Result: 178 boundaries enumerated; 23 representative functions verified below (sizes are `.pdata` end−start). The remaining 155 share the same SIMD-dispatch/jump-table pattern in runs (see Shared knowledge) and were not individually `pdf`'d in this pass — treat as enumerated-not-verified.

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x1408f2310 | 0x9099 | `af`+`pdf`: push rbp/r15–rbx; `mov eax,0x11b8; call 0x146e757c0` (`__chkstk` probe); `and rsp,-32`; huge frame; `cmp eax,0xf`/`je` broadcast-count ladder | none | unnamed SIMD kernel (`__chkstk`+AVX) | high addr/size; name: none |
| 0x1408fb3b0 | 0x93b5 | same `0x11b8`/`__chkstk` prologue, `cmp eax,0xf` ladder | none | unnamed SIMD kernel | high addr/size; name: none |
| 0x140904770 | 0x4770 | `sub rsp,0xc98`; saves xmm6–15; `and rsp,-32`; `lea ecx,[rax+3]`/`and ecx,-4`; `jle 0x140906bb6` | none | unnamed SIMD kernel | high addr/size; name: none |
| 0x140908ee0 | 0x485d | `sub rsp,0xcb8`; same ladder; `jle 0x14090b3d6` | none | unnamed SIMD kernel | high addr/size; name: none |
| 0x1409471f0 | 0x2ded | `sub rsp,0x438`; `lea rcx,[0x147acc3f0]`/`lea r11,[0x147acc410]`, `imul dword [r11+r15*4],dword [rcx+r15*4]`; `lea rsi,[0x147acc170]` + `movsxd rcx,dword [rsi+r10*4]; add rcx,rsi; jmp rcx` (jump table) | none — lea targets are dword tables (file `0x7ac93f0/0x7ac9410/0x7ac9170`), no ASCII | unnamed AVX-512 kernel + dispatch table | high addr/size; name: none |
| 0x140912240 | 0xbe0 | `sub rsp,0x1d8`; `vpsllw`/`vpmovw2m`/`knotb`; `lea rdi,[0x147acbf20]` dword index table (`1,2,0,1,2,0…`) | none (dword table, file `0x7ac9320`) | unnamed AVX-512 kernel | high; name: none |
| 0x140943b60 | 0xd2a | classic MSVC prologue (`push r15/r14/r13/r12/rsi/rdi/rbp/rbx; sub rsp,0x208`); saves xmm15–6; stack-arg count gate | none | unnamed kernel | high addr/size; name: none |
| 0x14090d740 | 0x197 | `cpuid` leaf1 → leaf7.0 → leaf7.1; AVX/xsave feature-bit decode (`test r8d,0x8000000`, `and eax,0x10020`, `xgetbv`) | none | CPU-feature probe (unnamed) | high (mechanism); name: none |
| 0x14091b860 | 0x197 | byte-identical prologue/decode to 0x14090d740 | none | CPU-feature probe (unnamed) | high; name: none |
| 0x14090d8e0 | 0x22 | lazy singleton: `sub rsp,0x28; cmp dword [0x1491af740],-1; je call 0x14090d740; mov [0x1491af740],eax` | none | feature-level getter (unnamed) | high; name: none |
| 0x140911410 | 0x22 | same gate, cache `0x1491af744`, probes 0x140911270 | none | feature-level getter (unnamed) | high; name: none |
| 0x140912180 | 0x22 | same gate, cache `0x14922fca8`, probes 0x140911fe0 | none | feature-level getter (unnamed) | high; name: none |
| 0x140946730 | 0x22 | same gate, cache `0x14922fcb0`, probes 0x140946590 | none | feature-level getter (unnamed) | high; name: none |
| 0x140991af0 | 0x22 | same gate, cache `0x14922fcb4`, probes 0x140991950 | none | feature-level getter (unnamed) | high; name: none |
| 0x140946fc0 | 0x7d | dispatch on cached level: `>=7→0x14091ee60`, `>=4→0x1409294d0`, `>=3→0x140935750`, `>=2→…` (rungs 7/4/3/2) | none | ISA-tier dispatcher (unnamed) | high; name: none |
| 0x14090da00 | 0xc9 | calls getter 0x14090d8e0; tier `>=7→0x1408bea00`, `>=4→…` | none | ISA-tier wrapper (unnamed) | high; name: none |
| 0x140946900 | 0xe9 | calls getter 0x140946730; tier `>=7→0x140920d40` | none | ISA-tier wrapper (unnamed) | high; name: none |
| 0x14090dad0 | 0x486 | first of exact-size pair (0x486 ×2 consecutive) | none | unnamed kernel (pair) | med-high; name: none |
| 0x14090e3f0 | 0x691 | pair 0x691 ×2 | none | unnamed kernel (pair) | med-high; name: none |
| 0x14090f130 | 0x852 | pair 0x852 ×2 | none | unnamed kernel (pair) | med-high; name: none |
| 0x1409101f0 | 0x83d | pair 0x83d ×2 | none | unnamed kernel (pair) | med-high; name: none |
| 0x1409e0790 | 0xcefb | largest in-slice `.pdata` entry; 4 `.rdata` leas (dword tables, `nstr=0`) | none | unnamed SIMD kernel | high addr/size; name: none |
| 0x1409f9fc0 | 0xc96a | 4 `.rdata` leas (dword tables) | none | unnamed SIMD kernel | high addr/size; name: none |

## Shared knowledge (for other agents)

- **This slice is machine-code SIMD/CPU helper territory, not game logic**: 178 `.pdata` functions, all AVX/AVX-512 + CPUID-gated tiers (levels 2/3/4/7). No UE reflected names, no string literals in any `lea` (47 functions have `.rdata` `lea`s, all dword jump/index tables — zero resolved to ASCII in `strings.txt`). Do not spend naming effort here; `TAT.hpp` has no matching symbols.
- **`.pdata` boundary enumeration works as a candidate oracle** (178 starts in-slice; first `0x1408f2310` — the 0x3081 bytes below it are the tail of agent_007's last function, since slice lo `0x1408ef28f` cuts mid-function; last start `0x140a06930` ends `0x140a1382b`, extending 0x6950 into agent_009's slice — cross-boundary, cite carefully). Sizes are ground truth from unwind data.
- **Reusable anchors**: CPUID probe template at `0x14090d740`/`0x14091b860` (identical); lazy-init gate template `cmp dword [cache],-1` (caches `0x1491af740`, `0x1491af744`, `0x14922fca8`, `0x14922fcb0`, `0x14922fcb4`); dispatch ladder `>=7/>=4/>=3/>=2` (e.g. `0x140946fc0`); jump-table idiom `lea rsi,[table]; movsxd rcx,dword [rsi+r10*4]; add rcx,rsi; jmp rcx` at `0x1409475e7` (table file-offset `0x7ac9170`); `__chkstk` probe `call 0x146e757c0` with huge allocations (`0x11b8`).
- **Call graph (parsed, 66/178 functions call)**: most-called `0x14339c170` (32 callers, out-of-slice), `0x146e8296a` (26, thunk/`__chkstk`-region), `0x140946730` (12, in-slice feature getter). In-slice self-calls form the tier-wrapper clusters above.
- **Duplicate-size runs** (template instantiations, likely per-type/per-width): `0x14090dad0` 0x486×2, `0x14090e3f0` 0x691×2, `0x14090f130` 0x852×2, `0x1409101f0` 0x83d×2, `0x1409469f0` 0x159×2, `0x140946e80` 0x95×2, `0x140946fc0` 0x7d×3 (found by size only — bodies differ in call targets).

## Honest negatives

- 0 `aa` seeds in-slice (verified twice); no seed coverage possible.
- No string literals referenced by any in-slice `lea` (all 47 lea-bearing functions resolve to dword tables); no candidate names assigned — `TAT.hpp` grep for feature/SIMD/check symbols returned only unrelated gameplay structs.
- Only 23 of 178 boundaries were individually `af`+`pdf`/`pd`-verified; the other 155 are `.pdata`-enumerated only and share the run pattern — not claimed as individually reverse-engineered.
- Mid-slice linear `pd` from `0x1408ef28f` begins mid-instruction inside the preceding function (agent_007 tail); first bytes are garbage until resync — do not trust the first ~0x3081 bytes from this slice's dump.
