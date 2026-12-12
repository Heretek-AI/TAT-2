# Agent 034 — slice 0x1425f52e1..0x142712f33 (1.20 MB)

Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Method: `.pdata` census (VA `0x149713000`, fileoff `0x936d200`, 12B records), chained-chunk
merge (`prev.end == begin`), then r2 `pd`/`af`+`pdf` verifies below. No Ghidra, no `aaa`, read-only.

## Census (coordinator method, this slice)

- Raw nonzero `.pdata` begins in slice: **5,075** → merged functions: **2,995** (global merged total 294,501 of 509,492 begins).
- Size histogram top: `0xa6` ×827, `0x148` ×168, `0x19a` ×142, `0xa9` ×132, `0x128` ×103, `0xa2` ×89, `0x74` ×68, `0x9f` ×61, `0x127` ×46, `0x26b` ×22. Median size 169 B; ≤0x40: 117; >0x1000: 17. Largest `0x1426309a0` (0x76cc).
- `aa` seeds in slice: **1** — `0x1426652e0` (tabled below).
- Straddlers: `0x1425f5250`–`0x1425f53ae` begins in agent_033, ends inside this slice (handed off, head `pd`-seen only, **not** tabled here); `0x142712f10` begins here, ends `0x142712fb6` inside agent_035 (tabled, tail is 035's).

## Dominant pattern (whole slice)

UE shader/material registration machinery, three interlocking shapes:

1. **TLS-guarded shader-map accessors** (sizes 0x128/0x19a/0x26b clustered at slice head):
   `mov ecx,[0x149711fd8]; mov rax,gs:[0x58]; mov edx,0xfa4; mov eax,[rax+rcx*8]; cmp [guard],eax; jg slow`
   fast path returns cached global ptr; slow path calls CRT helpers `0x146e75e6c`/`0x146e75e00`/`0x146e75dac`,
   calls a builder (`0x1425fc8d0`, `0x142606a10`, `0x1425fd910`…), fills a stack descriptor
   `{fn ptrs 0x140f815c0/0x140f815e0/0x140bb4a10, class-name lea, entry lea, .usf path lea}`,
   calls registrar `0x142b79cd0`, stores `lea 0x148714e28` into the global, returns it.
2. **Byte-flag descriptor initializers** (0x148): `test al,2` on `[global+0xf]`; populating
   `{name→[g], fn 0x141118070, 0x141117e50, 0x1411179e0, 0x141117c90, 0x141117d40, shader-fn}` and
   dword `0xe0`/`0x110` size fields — the *secondary* half of shape 1 (called from its slow path).
3. **Parameter-append builders** (0xa6 ×827, slice-wide): stack struct `{name lea @+0x20, type lea @+0x28,
   id dword @+0x30, …}` appended to array at `[rdx]` with count `[rdx+8]`/cap `[rdx+0xc]`, grow via
   `0x140fd5fa0`. Names seen: `InputSampler`/`SamplerState`, `ClosestDepthTexture`/`Texture2D`,
   `CubeFace`, `CoefficientMask2`, `Substrate`/`FSubstrateGlobalUniformParameters`.

## Tabled functions (pd/pdf-verified)

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x1425f53b0 | 0x2bd | `pd`: cookie `[0x149345ec0]`, xmm6-11 saves, `call 0x142b681c0`, arena bump `+0x88` grow via `0x1410ed920` | — | arena/allocator consumer (unnamed) | function: high / name: none |
| 0x1425f5690 | 0x1b6 | `pd`: xmm6-9 saves, `call 0x1425ac580`, `movss xmm1,[rsi+0x221c]` | — | shader-param consumer (unnamed) | function: high / name: none |
| 0x1425f58c0 | 0x168 | `pd`: TLS-guard head (`gs:[0x58]`, `0xfa4`, guard `[0x14954cc30]`), `call 0x142b910e0`, indirect `call rdx` via `[rcx+0x228]` | — | TLS lazy-init accessor variant | function: high / name: none |
| 0x1425f5ca0 | 0x24 | `pd` full: `call 0x1425f5cd0; clamp eax to [1,4]; dec eax; ret` | — | tier/level clamp helper | function: high / name: none |
| 0x1425f5d90 | 0xaf2 | `pd`: cookie, TLS `gs:[0x58]`+0xfa4, guard `[0x149532828]`, `test byte [rax+0x48],1` gate | — | shader/material dispatch (unnamed) | function: high / name: none |
| 0x1425f6b00 | 0x128 | `af`+`pdf` full: TLS guard `[0x149553008]`, builders `0x1425fc8d0`+`0x142606a10`, `call 0x142b79cd0`, store `0x148714e28`→`[0x149552f60]` | `FAlphaInvertPS`, `AlphaInvert_MainPS`, `/Engine/Private/PostProcessTonemap.usf` | shader-map accessor for FAlphaInvertPS | function: high / name: med (string-proven) |
| 0x1425f7e60 | 0x26b | `af`+`pdf`: TLS guard `[0x14954c278]`; slow path byte-flag init `[0x14954c1cf]`, `call 0x142b3bb40`, `call 0x14111a510`; registrar `0x142b79cd0` | `FLensFlareCopyBloomPS`, `LensFlareCopyBloomPS`, `/Engine/Private/PostProcessLensFlares.usf`, `BASE` | shader-map accessor for FLensFlareCopyBloomPS | function: high / name: med |
| 0x1425fec90 | 0x19a | `pd`: same TLS-guard shape, guard `[0x14954ed50]`, global `[0x14954ecd0]`, CRT `0x146e75dac/e00` | — | shader accessor (string beyond pd 25) | function: high / name: none |
| 0x142609410 | 0x148 | `pd`+`pdf`: `test byte [0x149550577],2` byte-flag init; `[0x149550518]=name`, fn ptrs `0x141118070/e50/79e0/7c90/7d40`, `0x1420df620`, dword `0xe0`@`[0x149550568]` | `FMotionBlurFilterTileClassifyCS`, `BASE` | descriptor init for FMotionBlurFilterTileClassifyCS | function: high / name: med |
| 0x142612b60 | 0xa6 | `pd`: param-builder shape, grow `call 0x140fd5fa0` | `InputSampler`, `SamplerState` | material-param append (InputSampler) | function: high / name: med |
| 0x14261b620 | 0xa2 | `pd`: builder variant, pre-call `0x14284bac0` fills `@+0x48` | `Substrate`, `FSubstrateGlobalUniformParameters` | uniform-param append (Substrate) | function: high / name: med |
| 0x14262bfd0 | 0x21 | `pd` full: `test dl,1; je skip; mov edx,0x90; call 0x140faebf0; ret rcx` | — | sized-delete wrapper (0x90) | function: high / name: none |
| 0x1426309a0 | 0x76cc | `pd`: huge frame (`lea rbp,[rsp-0x2df8]`, `call 0x146e757c0`, xmm6-15), cookie | — | largest fn in slice (unnamed) | function: high / name: none |
| 0x14263c500 | 0x16a8 | `pd`: frame `sub rsp,0x328`, cookie, saves siblings | — | large consumer (unnamed) | function: high / name: none |
| 0x14264bd20 | 0x465 | `pd`: loop `call 0x14273f440` over `[rcx+0x140]`, `call 0x14264bad0` with `[rdi+0xb0]`/`+0x148+0x4010` | — | linked-list teardown walker | function: med / name: none |
| 0x142656e10 | 0xa6 | `pd`: param-builder, ids `0x471`,`0x2c8`, word `9` | `ClosestDepthTexture`, `Texture2D` | material-param append (ClosestDepthTexture) | function: high / name: med |
| 0x1426652e0 | 0x10 | `pd` full (aa seed): `xor eax,eax; [rcx]=0; [rcx+8]=0; [rcx+0x10]=0; rax=rcx; ret` | — | zero-init ctor (3-field) | function: high / name: none |
| 0x14266d120 | 0xd5 | `pd`: `test byte [rdx+0xc8],8`, vcall `[rax+0x50]`, flag `shr r10d,9` | — | vtable-gated handler (unnamed) | function: med / name: none |
| 0x142690030 | 0x148 | `pd`: byte-flag init (`[0x14955d1d7]`), dword `0x110` | `TMaterialCHSLodTDistanceFieldShadowsAndLightMapPolicyHQFAnyHitS` (lea target, truncated in pd) | descriptor init, material policy class | function: high / name: low-med |
| 0x1426b6ea0 | 0x1c8d | `pd`: cookie, xmm6/7 saves, 5-arg shuffle | — | large consumer (unnamed) | function: high / name: none |
| 0x1426b8d30 | 0xcad | `pd`: `[rcx]=lea 0x1473efe30` (vtable), field-wise copy `[rdx+8..0x38]`→`[rcx+…]`, zero `[rdx+0x18]` | — | move/copy ctor with vtable 0x1473efe30 | function: high / name: none |
| 0x1426d1740 | 0x2b5 | `pd`: `movsxd` count `[rax+4]` from `[rcx+0x60]`, zeroed locals | — | array consumer (unnamed) | function: med / name: none |
| 0x1426e3880 | 0x6e | `pd`: `lock inc [rcx+8]` / `lock xadd [rbx+8],-1; cmp eax,1` refcount pair, `call 0x1426a8c90` | — | intrusive refcount release helper | function: high / name: none |
| 0x1426fc040 | 0x42c | `pd`: cookie, 8-reg save, `[rcx+0x18]` null-test branch | — | medium consumer (unnamed) | function: med / name: none |
| 0x142701b90 | 0x5022 | `pd`: `sub rsp,0x700`, cookie, `[rcx+0x4130]` load | — | 2nd-largest fn (unnamed) | function: high / name: none |
| 0x142711120 | 0xa6 | `pd`: param-builder, ids `0x41`,`0x38`, word `2` | `CubeFace` | material-param append (CubeFace) | function: high / name: med |
| 0x142712f10 | 0xa6 | `pd`: param-builder; **crosses hi boundary** (ends 0x142712fb6 in 035) | `CoefficientMask2` | material-param append (CoefficientMask2) | function: high / name: med |

## Shared knowledge (for neighbors / coordinator)

- **Shader-accessor idiom** (reusable slice-wide & beyond): TLS guard via `gs:[0x58]` + index
  `[0x149711fd8]` + slot `0xfa4`, compare against per-shader global dword → cached-pointer return.
  Slow path: `0x146e75e6c` (lock) … `0x146e75e00` (unlock) … `0x146e75dac` (atexit-ish);
  registrar `0x142b79cd0(desc, 0)`; vtable-ish store `lea 0x148714e28` → global.
- **Descriptor fn-pointer quintet** stored by every byte-flag initializer: `0x141118070`,
  `0x141117e50`, `0x1411179e0`, `0x141117c90`, `0x141117d40` (+ one per-shader fn, e.g.
  `0x1420df620`, `0x1421be7b0`, `0x1420c6530`, `0x1425f1190`, `0x1421abab0`).
- **Param-builder struct** (0xa6 family): name@+0x20, type@+0x28, hashed id@+0x30,
  size@+0x34, kind-word@+0x38, `1`@+0x3c, `1`@+0x40, value@+0x48; append to `[ctx]`
  array, count@ctx+8, cap@ctx+0xc, grow `0x140fd5fa0`. 827 instances here.
- Cookie global reused everywhere: `[0x149345ec0]` (same as wave-1 shards).
- Reused wave-1 anchors seen live: CVar singleton not present here; CPUID shape not present;
  FName callee `0x141135e50` not called in sampled heads.

## Honest negatives

- No gameplay (`TAT.hpp`) names provable: grepped `FAlphaInvertPS`/`FMotionBlurFilterTileClassifyCS`
  in `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` — **no hits**; all named rows rest on `.rdata`
  string literals resolved inline by r2 `pd` (UTF-8 `strings.txt` does **not** contain them —
  grep count 0 for `AlphaInvert_MainPS`; rely on pd output, per INDEX caveat).
- 2,995 merged functions enumerated but only 27 `pd`/`pdf`-verified above (sampled across
  head/mid/tail + largest + seed); sizes for all rows are `.pdata`-merged, not r2-recomputed.
- The two giants (`0x1426309a0`, `0x142701b90`) and `0x1426b6ea0` heads only checked — bodies unnamed.
- Straddler `0x1425f5250` (→agent_033) and tail of `0x142712f10` (→agent_035): heads seen, ownership as stated.
