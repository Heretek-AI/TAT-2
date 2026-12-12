# Agent 049 — slice [0x1436b3bae, 0x1437d1800) (wave 3)

Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Method: `.pdata` census (VA `0x149713000`, fileoff `0x936d200`, size `0x5d4c00`, 12 B records), chained chunks merged, SPLIT on prev-byte `0xcc`/`0xc3` (agents 020/023 correction). `aflj.json` ∩ slice = **0 seeds** (matches SLICES.md). Candidates verified with `timeout 120 r2 -q -e scr.color=0 -c 'pd …'` batches. Strings resolved inline by r2 `pd` (UTF-16LE-safe); several `lea` targets in this slice are FName/descriptor **struct pointers**, not direct strings — verified by reading the target bytes (pointer-valued), and not claimed as strings below.

## Census

- `.pdata` total nonzero begins: 509,492 (matches INDEX).
- Raw begins in slice: **5,941**.
- Merged functions (split on `0xcc`/`0xc3`): **3,367**. Size range 1…14,110 B, median 153 B.
- Size histogram top: 47 B ×582, 55 B ×82, 53 B ×56, 174 B ×55, 167 B ×49, 328 B ×42, 292 B ×40, 52 B ×39.
- Only 3 merged “starts” begin with an epilogue pattern (`lea r11,[rsp+0xb0]` / first byte `pop rbp`/`ret`): `0x1436bf83b`, `0x1436cbfa8`, `0x1436dd7b6` — epilogue chunks, not entries (see negatives). True entry census ≈ 3,364.
- Rel32 call/jmp target scan over slice text (python): CVar singleton `[0x14937e3d0]` mov-loads ×84, shared tail `0x146e75dac` ×75, `__chkstk 0x146e757c0` ×5, FName callee `0x141135e50` ×4.
- Straddlers: IN `0x1436b3840`→`0x1436b41ea` (owner agent_048; handed off, pd head only). OUT `0x1437d1680`→`0x1437d19c1` (owner agent_050; row below is handoff evidence only, do not duplicate).

## Tabled rows (36 + 2 handoffs; all `pd`-verified)

| addr | size | evidence (pd) | strings (r2-resolved) | candidate | confidence |
|---|---|---|---|---|---|
| 0x1436b4290 | 185 | `movsxd rax,[rcx+0x78]`; scalar float scan stride `0x1c`, `movss/subss/andps/comiss` loop over `[rcx+0x70]` | — | SIMD float-range scan helper, unnamed | med (shape) |
| 0x1436b4450 | 2327 | cookie `[0x149345ec0]`; `[rbx+8]>>0x1e` test; `call 0x141376980` on `[rcx+0x48]`; `lea r9,[0x1478ab4b8]` (struct ptr, unresolved) | — (ptr-valued lea) | large engine helper, unnamed | low-med |
| 0x1436b4dd0 | 1444 | saves xmm6–xmm15; float math `subss/cvtss2sd/cvtps2pd/subsd` | — | SIMD math kernel, unnamed | med (negative: no gameplay strings) |
| 0x1436b5c40 | 47 | lazy singleton: test `[0x1495eca38]`, `lea rdx,[0x1491fc370]`, `call 0x1413505e0` | — (.data lea) | lazy-singleton getter (family anchor) | high (shape) |
| 0x1436b78e0 | 47 | same shape, global `[0x1495ed7a8]`, `call 0x141350d60` (different callee than row above) | — | lazy-singleton getter, sub-variant B | high (shape) |
| 0x1436b6530 | 328 | `call 0x141324350`; `cmp [rbx+0x20],0` → `call 0x141368d90` / `[rbx+0x88]` walk → `0x141368dc0` | — | travel-VM exec variant (same shape as R2_ANCHORS `0x14501d6b0`) | high (shape) |
| 0x1436bac60 | 86 | `call [rax+0x80]`; `[rax+8]` count; `call 0x140fa2d40`; release `call 0x140fffa60` | `0x146fd9b80` = empty string ptr (fallback) | vcall accessor wrapper, unnamed | med |
| 0x1436c2000 | 1117 | cold blocks: `lea rcx,[0x146f4f000]; call 0x146e75dac` (shared tail), `call 0x146e75e00/0x146e75e6c` guards; `lea rcx,"/Engine/EngineMeshes/Sphere"` at 0x1436c23cf | `/Engine/EngineMeshes/Sphere` | static-init-heavy helper referencing engine sphere mesh, unnamed | med |
| 0x1436c7810 | 1039 | home spills; `div [rcx]`, `bsr rcx,rax`, `[rcx+0x70]/[r12+0x68]` index math | — | index/bucket math helper, unnamed | low-med |
| 0x1436dd7b6 | 33 | first insn `lea r11,[rsp+0xb0]` … `pop rbp; ret` — epilogue chunk of chained predecessor `0x1436dd69e` | — | **not an entry** (negative; see below) | high (negative) |
| 0x1436e21a0 | 8760 | cookie; `call 0x1436d9850`; zero-init block; `lea rax,[0x1478bbb88]` ptr-valued | — (ptr-valued lea) | large builder, unnamed | low |
| 0x1436e9440 | 157 | `[0x14937e3d0]` test → `call 0x140fdae60` (lazy-init) → reload → `jmp [rax+0x50]` | — | CVar console-manager dispatch, vcall **+0x50** | high |
| 0x1436f1e70 | 504 | `cmp byte [rcx+0x24],0`; `call 0x141378950`; `call 0x141376980`; `[rax+0xad8]` float; `call 0x14100b3a0/0x14100b360` | — | flag-gated helper, unnamed | low-med |
| 0x1436fbe60 | 167 | lazy init `[0x1495ee0e0]`; param block on stack; `call 0x1412243b0`; tail-ptr `lea [0x1436fef00]` | `ObjectElementAssetDataInterface`, `/Script/Engine`, `Engine` | reflected-class descriptor registration (174 B family) | high (strings) |
| 0x1436b8370 | 174 | same shape; `[0x1495ed930]`; `lea [0x1436f1600]`; `call 0x1412243b0` | `DebugCameraHUD`, `/Script/Engine`, `Game` | reflected-class descriptor registration | high (strings) |
| 0x143703f40 | 126 | `lock xadd [rcx+8],eax` refcount; `call 0x142b035d0`, `call 0x142b7aa40`, flag→`call 0x140faebf0` | `[0x1478c5e40]` ptr-valued | shared-ptr release/assign helper, unnamed | med |
| 0x14370f0e0 | 30 | `lea rcx,[0x1495ee5e8]; call 0x141137140` (FName ctor per R2_ANCHORS) | — | FName global-init wrapper | high (callee anchor) |
| 0x1437248e0 | 55 | lazy init `[0x1495ef618]`; `call 0x1432a41b0`; `call 0x141357390` | `UpdateLevelVisibilityLevelInfo` | lazy registration stub for named level-visibility info | high (string) |
| 0x14372e4b0 | 232 | vtable load `mov rsi,[rax+0x98]` (object vcall, **not** CVar +0x98); `call 0x140fa3930/0x141137ca0/0x140fa8a10/0x141128720` | `0x146fd9b80` empty fallback | name/string conversion helper, unnamed | med |
| 0x14373d1a0 | 105 | `EnterCriticalSection`/`LeaveCriticalSection` (KERNEL32 imports lit); alloc `0x20` via `call 0x140fa9f10`; double vtable store `lea [0x146fdb068]` then `[0x1478f1fc8]` (ptr-to-ptr) | — (ptr-valued leas) | CS-guarded small-object alloc/init, unnamed | med |
| 0x14374e260 | 57 | global `[0x1495eef78]` → `call 0x1413548a0`; `call [r9+0x278]` | — | singleton dispatch wrapper (+0x278 vcall) | med |
| 0x14375ea10 | 34 | `call 0x143724ca0`; `lea rdx,[0x1478ece30]` ptr-valued; tail `jmp 0x14122b850` | — (ptr-valued lea) | lazy tail-jmp stub, unnamed | low |
| 0x14376f350 | 978 | `mov eax,0x12b0; call 0x146e757c0` (__chkstk); cookie; `call 0x143299010`; `call 0x1413246c0`; `cmp [rbx+0x20],0` | — | large-frame helper w/ __chkstk, travel-adjacent, unnamed | med-high (__chkstk) |
| 0x14376fe60 | 137 | `call 0x141324350`; `cmp [rbx+0x20],0` → `call 0x141368d90` / `[rbx+0x88]` → `0x141368dc0` (identical shape to R2_ANCHORS `0x14501d6b0`) | — | travel-VM exec variant | high (shape) |
| 0x143789e80 | 1535 | `or rax,rsi` const-init idiom; `call 0x141135e50` ×4 in slice (INDEX FName callee); guards `call 0x146e75e00/0x146e75e6c` | `SkinCacheIntermediateAccumulatedTangents`, `SkinCachePositions`, `SkinCacheTangents` | shader-param name const-init block (SkinCache) | med-high |
| 0x14378ffe0 | 52 | `call 0x14378cac0`; flag bit0 → sized free `call 0x140faebf0` edx=0x78 | — | sized-delete wrapper, unnamed | med |
| 0x1437accd0 | 116 | count `[rdx+0x60]` vs cap `[rdx+0x64]`; grow `call 0x142bc0750`; elem `[rsi+0x190]&0xf` | — | array-append helper (292-family shape) | med |
| 0x1437acd50 | 292 | same append shape; flag `[rcx+0x27d]`; stores `0x80000000` + `[r14+0x238]` | — | array-append variant, unnamed | med |
| 0x1436f7b10 | 166 | param block on stack; grow `call 0x140fd5fa0` (INDEX 166 B appender callee) | `RWHeightFieldAtlas`, `RWTexture2D<float2>` | shader param-appender (INDEX family) | high |
| 0x1437c2510 | 42 | `call 0x1437fea20`; `call 0x14357ebe0`; tail `jmp 0x143796c70` | — | thunk chain, unnamed | low |
| 0x1436d09f0 | 5034 | zero 3× xmm slots; `call 0x1436d03f0`; `call [rax+0x318]`; `cvtpd2ps` | — | large numeric helper, unnamed | low-med |
| 0x1436d2620 | 6705 | cookie; `[rcx+0x8d8]` field chain | — | large helper, unnamed | low |
| 0x1437cf990 | 328 | lazy byte-flag `[0x1495f38a7]` bit1; fn-quintet `0x141118070/e50/79e0/7c90/7d40` stores; `call 0x1437861b0`, `call 0x14111a510` | `TGPUSkinCacheCS<(0 * 32 + 1 * 16 + 0 * 4 + 2)>`, `BASE` | shader-type static registration | high |
| 0x1437d0e90 | 1053 | same lazy-flag + fn-quintet shape, extended body (multi-param) | `FBaseRecomputeTangentsPerTriangleShader` | shader-type static registration (extended) | high |
| 0x1437d12b0 | 631 | same lazy-flag + fn-quintet shape | `FCopyUIntBufferCS`, `DestData` | shader-type static registration | high |
| 0x1437d1680 | 833 | same lazy-flag + fn-quintet shape; **straddler-out** (end 0x1437d19c1 > HI) → owner agent_050 | `MotionBlurPositionScale`, `FGeometryCacheVertexFactoryShaderParameters` | shader-type static (HANDOFF to 050) | high (handoff) |
| 0x1436b3840 | — | **straddler-in** (begin < LO, end 0x1436b41ea) → owner agent_048; head pd only (`mov [rsp+0x228],rbx`…) | — | HANDOFF to 048, do not duplicate | — |

## Shared knowledge (reusable anchors)

- **Travel-VM exec shape recurs in-slice ×2**: `0x14376fe60` (137 B) and `0x1436b6530` (328 B) both do `call 0x141324350` → `cmp [rbx+0x20],0` → `0x141368d90` else `[rbx+0x88]`-walk → `0x141368dc0`, exactly the R2_ANCHORS `0x14501d6b0` pattern. 328 B size alone does **not** imply shader static — `0x1436b6530` is a travel variant at the same size as the shader statics.
- **CVar singleton** `[0x14937e3d0]` ×84 loads in slice; verified dispatch at `0x1436e9440`: lazy-init `call 0x140fdae60`, then **`jmp [rax+0x50]`** — a vcall offset not listed in INDEX (+0x10/+0x18/+0x38/+0x40/+0x98). The `[rax+0x98]` load at `0x14372e4b0` is a different object's vtable, not the CVar registrar.
- **47 B lazy-singleton getters ×582** come in (at least) two callee sub-variants: `call 0x1413505e0` (e.g. `0x1436b5c40`, global `0x1495eca38`) and `call 0x141350d60` (e.g. `0x1436b78e0`, global `0x1495ed7a8`); both `lea rdx,[0x1491fc…]` .data, `lea rcx,[global]`.
- **174 B reflected-class registration family**: lazy global + stack param block + `call 0x1412243b0`, strings `"/Script/Engine"` + class name + module (`DebugCameraHUD`/`Game` at `0x1436b8370`; `ObjectElementAssetDataInterface`/`Engine` near-duplicate 167 B at `0x1436fbe60`). 55×174 B + 49×167 B in census.
- **166 B shader param-appender** verified at `0x1436f7b10` (`RWHeightFieldAtlas`, `RWTexture2D<float2>`, grow-callee `0x140fd5fa0`) — matches INDEX family; only 9×166 B here.
- **Shader-type statics** (lazy byte-flag bit1 + fn-quintet `0x141118070/7e50/79e0/7c90/7d40` + `0x140f815c0` slot): 328 B canonical (`0x1437cf990`), but extended bodies exist (631 B `0x1437d12b0`, 1053 B `0x1437d0e90`, 833 B straddler `0x1437d1680`). Tail run from ~`0x1437cf990` to slice end is dense with these.
- **FName const-init**: callee `0x141135e50` ×4, all inside `0x143789e80` (1535 B) with `SkinCache*` strings — shader-param name init cluster.
- **`__chkstk 0x146e757c0` ×5** in slice; verified `0x14376f350` allocates `0x12b0`.
- **Shared tail `0x146e75dac` ×75** call sites; typical context is cold blocks after `ret` (`lea rcx,[…]; call 0x146e75dac; jmp back`), e.g. inside `0x1436c2000` — static-init guard pattern, not an entry.
- Many `lea` targets here (`0x1478ab4b8`, `0x1478bbb88`, `0x1478c5e40`, `0x1478ece30`, `0x1478d6260`…) are **pointer-valued descriptor structs** (target bytes decode as pointers), not strings — do not grep-claim them as literals.

## Honest negatives

- No gameplay (`TAT.hpp`) names provable in this slice: sampled bodies are SIMD kernels, engine helpers, CVar dispatch, reflected-class/shader registration machinery. Grep of `TAT.hpp` for `UpdateLevelVisibilityLevelInfo` / `ObjectElementAssetDataInterface` / the shader-type strings returned nothing — these are engine-internal descriptor strings, not TAT gameplay classes; no native names claimed from them beyond “registration stub”.
- `0x1436dd7b6` (33 B) and 2 siblings are epilogue chunks split by the `0xcc`/`0xc3` rule, not function entries — census 3,367 is an upper bound (≈3,364 true entries).
- Large bodies sampled (`0x1436e21a0` 8760 B, `0x1436d2620` 6705 B, `0x1436d09f0` 5034 B) show no resolvable strings/callees-to-names in first 30 insns; left unnamed rather than guessed.
- `aflj.json` seeds in slice: 0 (verified programmatically). TLS token `0xfa4` and CPUID-detector shape from INDEX were not observed in sampled rows (no `cpuid` in any pd batch).
