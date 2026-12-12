# agent_007 — R2 wave 1 shard

- Binary: `"/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"`
- Slice (authoritative, `SLICES.md`): `0x1407d163d – 0x1408ef28f` (1,191,594 bytes) inside `.text` `[0x140001000, 0x146fa2000)`
- aflj seeds in slice: **0 / 0** (SLICES.md count 0; no `af` work from seeds)
- Method: byte-scan prologue hunt (≥2-push MSVC prologue, 16 B-aligned, `int3`-preceded) over the slice; each candidate `af`+`pdf`-dissected in read-only r2 (`timeout 180 r2 -q -e scr.color=0 -c 'aa…'` style batches, never `aaa`/`-w`/Ghidra); sizes cross-validated against `.pdata` and against linear `pd` epilogues where shown.
- **17 prologue candidates** below, **all 17 sizes exact** (r2 `af` = `.pdata` End−Begin byte-for-byte, plus epilogue spot-checks). 3 supporting functions verified via `.pdata`/linear `pd` (marked ◊) complete the patterns.
- Strings: **none.** No function below contains a RIP-relative string `lea` (every `lea` is stack/index arithmetic); the only absolute refs are SIMD masks and lazy-init guards. `strings.txt` greps for feature names returned nothing usable; `TAT.hpp` greps for `cpuid|__cpuidex|AVX|SSE|XMM|get_cpuid` returned **no hits**, and `BpLibraryMath|VectorMatrix|TransformLocation|Add_VectorFloatFloat|DotProduct|CrossProduct|RotatorFromX|MakeRotFrom` returned one unrelated field (`LineOfSightDotProductThreshold` @ `TAT.hpp:513`). **No hpp-backed names are claimed** — candidate names are descriptive only.

## Candidates

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| `0x1407f0350` | 1708 (`0x6ac`, exact; epilogue `vzeroupper; ret @ 0x1407f09f8/fb`) | `push r14/rsi/rdi/rbx; sub rsp,0x248`; saves xmm7–15; YMM FMA over four 0x60-stride arg arrays (`[rcx]`,`[rdx]`,`[r8]`,`[r9]`, +0x00/+0x10/+0x20/+0x30/+0x40/+0x50 loads, `vinsertf128`); 7th-arg (`[rsp+0x2f0]`) ptr → 32 B bitmask test (`vpcmpeqd/vpcmpgtd/vpor/vtestps`) early-out | — | UE-style 4-vector FMA kernel (FTransform/4×FVector math); name unverified | medium (role) / low (name) |
| `0x140824680` | 3523 (`0xdc3`, exact) | `push r14/rsi/rdi/rbp/rbx; sub rsp,0xa0`; saves xmm6–15; `movmskps` mask test on 7th-arg ptr (`[rsp+0x150]`); SSE `subps/mulps` over 3×3-vector args (`[rcx]`,`[rdx]`,`[r8]`,`[r9]`, stride 0x10) | — | 3×3-vector SSE math kernel; name unverified | medium (role) / low (name) |
| `0x140847350` | 407 (`0x197`, exact) | `push rsi/rdi/rbx; sub rsp,0x20`; `cpuid` leaf 1 + leaf 7.0 + leaf 7.1; `xgetbv` checks; SIMD masks `[0x147122e70]/[0x147122e80]`; returns small int (0–9 class). Byte-identical family (see next 4 rows). Lazy wrapper ◊`0x1408474f0` confirmed: `sub rsp,0x28; cmp dword [0x149189ed0],-1; je→call 0x140847350; mov [0x149189ed0],eax; ret` | — | CPUID/XGETBV vector-feature probe (`__cpuidex`-based, `GetVectorLevel`-class) | high (role) / medium (name) |
| `0x140848440` | 407 (`0x197`, exact) | byte-identical body to `0x140847350` (`cpuid` cascade, `xgetbv`, same masks) | — | same CPUID/XGETBV probe family | high (role) / medium (name) |
| `0x140857150` | 407 (`0x197`, exact) | byte-identical body to `0x140847350` | — | same CPUID/XGETBV probe family | high (role) / medium (name) |
| `0x14088e850` | 407 (`0x197`, exact) | byte-identical body to `0x140847350` | — | same CPUID/XGETBV probe family | high (role) / medium (name) |
| `0x1408b49b0` | 407 (`0x197`, exact) | byte-identical body to `0x140847350`; tail `call 0x146e8296a` (in-`.text` thunk, agents 095/096 territory). Lazy guards: ◊`0x1408b4b50` (34 B) `cmp dword [0x149190af8],-1; je→call 0x1408b49b0; mov [0x149190af8],eax` | — | same CPUID/XGETBV probe family | high (role) / medium (name) |
| `0x1408b5190` | 125 (`0x7d`, exact) | dispatcher: `call 0x1408b4b50; cmp eax,7/4/3/2` → `call 0x140893840 / 0x14089b370 / 0x1408a41e0 / 0x1408b0520` → tail `call 0x146e8296a` | — | SIMD-width dispatcher (level→variant); target names unproven | medium (role) / low (name) |
| `0x1408b52a0` | 125 (`0x7d`, exact) | same shape: `call 0x140894a90 / 0x14089c860 / 0x1408a5950 / 0x1408b2920` | — | same dispatcher family | medium / low |
| `0x1408b5a30` | 103 (`0x67`, exact) | same shape: `call 0x140892a80 / 0x14089a540 / 0x1408a30c0 / 0x1408aec10` | — | same dispatcher family | medium / low |
| `0x1408b5e30` | 149 (`0x95`, exact) | same shape: `call 0x140895220 / 0x14089cfe0 / 0x1408a6280 / 0x1408b3720` | — | same dispatcher family | medium / low |
| `0x1408b5f60` | 149 (`0x95`, exact) | same shape: `call 0x140893cb0 / 0x14089b7f0 / 0x1408a4730 / 0x1408b0e50` | — | same dispatcher family | medium / low |
| `0x1408b63e0` | 127 (`0x7f`, exact) | same shape: `call 0x140894e90 / 0x14089cc40 / 0x1408a5d50 / 0x1408b2f20` | — | same dispatcher family | medium / low |
| `0x1408b6650` | 132 (`0x84`, exact) | same shape: `call 0x140893ff0 / 0x14089bb60 / 0x1408a4bf0 / 0x1408b17d0` | — | same dispatcher family | medium / low |
| `0x1408b68f0` | 103 (`0x67`, exact) | same shape: `call 0x140894d00 / 0x14089cac0 / 0x1408a5b80 / 0x1408b2c30` | — | same dispatcher family | medium / low |
| `0x1408b6ba0` | 10832 (`0x2a50`, exact) | `push rbp/r15/r14/r13/r12/rsi/rdi/rbx; mov eax,0x13b8; call 0x146e757c0` (`__chkstk`-class); `and rsp,-64`; spills xmm6–15 + `vmovdqa`; huge frame | — | large SIMD kernel (name unverified) | low |
| `0x1408d5390` | 38172 (`0x951c`, exact) | same `__chkstk` shape, `call 0x146e757c0`; VA-delta `lea` arithmetic throughout; no string refs | — | large SIMD kernel (name unverified) | low |

Supporting (`.pdata`-confirmed, not prologue-scan finds):
`0x1408b4b50` (34 B, lazy wrapper, guard `[0x149190af8]`); `0x1408b4b80` (218 B, inline form of the dispatcher shape: `call 0x1408b4b50`, then `jne/jl` on levels 7/4/3/2 → `0x140895710/0x14089d5b0/0x1408a6a20/0x1408b4150`, tail `0x146e8296a`); `0x1408474f0` (lazy wrapper, guard `[0x149189ed0]`, calls `0x140847350`).

## Shared knowledge (reuse freely, cite agent_007)

1. **CPUID probe quintuple.** The 407-byte bodies at `0x140847350`, `0x140848440`, `0x140857150`, `0x14088e850`, `0x1408b49b0` are byte-identical `cpuid` (leaf 1/7.0/7.1) + `xgetbv` feature probes returning a small int level. Verified lazy wrappers: `0x1408474f0`→`0x140847350` guard `[0x149189ed0]`; `0x1408b4b50`→`0x1408b49b0` guard `[0x149190af8]`. Likely `__cpuidex`-based MSVC intrinsics helpers (`__get_cpuid_count`-class) — not `TAT.hpp`-backed, so treat any engine-level name as unverified.
2. **Level-dispatch idiom.** `call <probe-wrapper>; cmp eax,7 / 4 / 3 / 2; jl…` selects progressively weaker SIMD variants, tail-calling the unresolved thunk `0x146e8296a` (in-`.text`, near `.text` end — agents 095/096 can own the thunk identity). Full verified instances: `0x1408b4b80` (inline) and `0x1408b5190/0x1408b52a0/0x1408b5a30/0x1408b5e30/0x1408b5f60/0x1408b63e0/0x1408b6650/0x1408b68f0` with their callee tuples in the table.
3. **Slice character.** `0x1407d163d–0x1408ef28f` is VEX/SIMD library territory: YMM kernels, `xmm` spills, giant `__chkstk` frames (`call 0x146e757c0`). Most 16 B-aligned `int3`-padded boundaries here are *interior* blocks of AVX kernels (VEX-first), not function starts — validated against `.pdata`; a raw `pd` scan misreads them.
4. **`.pdata` is the reliable census in this binary.** `.pdata` file offset `0x936d200`, 12-byte `{Begin,End,Unwind}` entries. In this slice: **334 Begins, all 16 B-aligned**; first-instruction classes: single `push reg` 255 (205 plain + 50 `push rN`), leaf `sub rsp,imm8` 41, `sub rsp,imm32` 38. My ≥2-push+`int3` filter caught only 17/334 — see negatives.
5. **Prologue lesson for later waves.** MSVC here packs functions with *single-push* prologues mostly; `push rbp; mov rbp,rsp` does not occur at any `.pdata` Begin in this slice. Next waves should scan 1-push and leaf-`sub` starts, or simply parse `.pdata` Begins (cheap, byte-exact sizes).

## Honest negatives

- **No string anchors.** None of the 17 candidates reference a string/data name; `strings.txt` and `TAT.hpp` greps produced no candidate names. All "candidate names" above are descriptive roles, not evidence-backed identifiers.
- **Coverage is partial by design.** The ≥2-push+`int3`+16 B filter found 17 of the slice's 334 `.pdata` Begins. The remaining ~317 starts (single-push / leaf-`sub`) were **not** `af`+`pdf`-dissected here; they are enumerated only as `.pdata` begins in the Python census above. Do not treat this shard as a complete function census.
- **`axt` returns empty** for `0x140824680` (reproduces the `R2_ANCHORS.md` negative: r2 `axt`/`/r` do not resolve cross-refs on this image). Callers/xrefs for every row above are therefore **not verified** from r2.
- Thunks `0x146e757c0` and `0x146e8296a` were not dissected (they sit in agents 095/096's range); `__chkstk`/import-thunk identities are inferred from call shape only.
- Names for the SIMD kernels (`0x1407f0350`, `0x140824680`, `0x1408b6ba0`, `0x1408d5390`) and the eight dispatcher callees are unverified; only shapes and sizes are claimed.
