# R2 WAVE — agent_011 shard

- Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- Slice (SLICES.md row `agent_011`): VA `0x140c48785` .. `0x140d663d7` (.text)
- aa-seeds in slice: **0 / 0** (aflj.json ∩ slice empty; slice is mid-.text, prologue hunting was the whole job)
- Method: .pdata (RUNTIME_FUNCTION, 3880 entries begin in slice) + linear `pd` scan verified in r2 (`aa; af @ <addr>; pd 40 @ <addr>`), lea→string via sections.txt file-offset map, strings resolved by r2 itself from .rdata.
- Note: 2755 raw 16B-aligned prologue-shape byte candidates in slice — most are mid-function operand bytes (slice contains dense AVX-512 kernels + static-init chains). Rows below are pdata-bounded, r2-verified entries only.

## Candidates

| addr | size (pdata) | evidence (r2 pd40) | strings (r2-resolved, truncated at ~60B) | candidate name | confidence |
|---|---|---|---|---|---|
| 0x140c48a4d | 3045 | AVX-512: `mov rdi,rcx; sub rsp,0x328; and rsp,-32; movaps xmm6..15; vzeroupper; vbroadcasti128 ymm11,[0x140c46d80]` | — | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c49d2d | 2683 | same AVX-512 prologue shape as above | `expand 32-byte k` (constant-area fragment) | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c4cb8d | 2544 | same AVX-512 prologue shape | — | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c4eb8d | 4693 | same AVX-512 shape; repeated `lea rbp,[arg_8h+0x18]` stride loops (0x80 stride) | — | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c5038d | 4080 | same AVX-512 shape | — | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c5138d | 4608 | same AVX-512 shape | — | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c525cd | 5976 | same AVX-512 shape; dense `lea rN,[rN+rM]` vector-add chains | — | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c55a8d | 3144 | same AVX-512 shape | — | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c5670d | 2498 | same AVX-512 shape | — | SIMD kernel (unnamed) | function: high / name: none |
| 0x140c8ade0 | 206 | HRESULT-style guard: `cmp r10,0x7fffffff; mov r9d,0x80070057 (E_INVALIDARG)`; wide-char scan loop `cmp word [rax],0` | — | wide-string validation helper (unnamed) | function: high / name: low |
| 0x140ce3920 | 127* | `sub rsp,0x38`; singleton `[0x14937e3d0]` lazy-init via `call 0x140fdae60`; vcall `[rax+0x18]`; `call 0x140fa3100`; tail `jmp 0x146e75dac` (pdata size disagrees: r2 merges following stubs) | `r.FullScreenMode`, `r.HighResScreenshotDelay` (+help texts at 0x146fe0680/0x146fe14e0) | cvar/console-var registration stub (r.FullScreenMode entry) | behavior: high / symbol: low |
| 0x140ce82c0 | 66 | `sub rsp,0x28; movabs rdx,0x8000000000000000; or rax,rdx; mov edx,len; call 0x141135e50` (FName-style const init); stores to `[0x1493aa060]` | `AbstractClass` (next stub: `ActorIsObselete` @0x140ce8310) | FName-pool static init stub | behavior: high / symbol: low |
| 0x140ceb150 | 66 | identical stub shape to 0x140ce82c0; stores to `[0x1493a9d10]` | `SkeletalMesh_VertMissingInfluences` (next: `SoundCueNull` @0x140ceb1b0) | FName-pool static init stub | behavior: high / symbol: low |
| 0x140cef050 | 57 | `sub rsp,0x38; movups xmm0,[0x147013fb0]; lea r8,[str]; mov edx,1; call 0x14111bb00; jmp 0x146e75dac` | `Dev-ReflectionCapture` (next: `Dev-Rendering` @0x140cef090, `Dev-Sequencer` @0x140cef0d0) | module/category registration stub | behavior: high / symbol: low |
| 0x140cf4563 | 21 | mid-stub fragment: `call 0x140fffa60; lea rcx,[0x146eccb20]; add rsp,0x48; jmp 0x146e75dac` (not 16B aligned — pdata begin inside a larger stub) | — | tail of registration stub (unnamed) | function: medium / name: none |
| 0x140cf9860 | 64 | `sub rsp,0x38`; repeated `call 0x14135faf0` | `UDelegateProperty`, `/Script/CoreUObject`, `UDoubleProperty` | class/property registration stub chain | behavior: high / symbol: low |
| 0x140cff070 | 35 | `sub rsp,0x28; … call 0x141199490` | `execObjectConst` | native-call registration stub | behavior: medium / symbol: low |
| 0x140d021e0 | 56 | `sub rsp,0x28`; repeated `call 0x1411285c0` | `Gamepad_RightTrigger`, `Gamepad_RightTriggerAxis`, `Gamepad_RightX` | input-key name registration stub | behavior: high / symbol: low |
| 0x140d042d0 | 56 | identical stub shape | `OculusTouch_Right_Thumbstick_Touch/_Up/_X` | input-key name registration stub | behavior: high / symbol: low |
| 0x140d06410 | 56 | identical stub shape | `Vive_Right_Trackpad_Click/_Down/_Left` | input-key name registration stub | behavior: high / symbol: low |
| 0x140d0b450 | 124* | cvar stub shape as 0x140ce3920; vcall `[rax+0x10]`; stores `[0x1494c9800]` | `Slate.SleepBufferPostInput` (next stub: `Slate.TargetFrameRateForResponsiveness` @0x140d0b4d0) | cvar registration stub | behavior: high / symbol: low |
| 0x140d0ee10 | 88 | `call 0x141135e50` then `lea rdx,[var]; call 0x141934a80`; writes `[0x1494cd159]` | `GeometryCore` (next: `ChaosCore` @0x140d0ee70) | module registration stub | behavior: high / symbol: low |
| 0x140d12a40 | 108 | cvar stub shape | `p.Chaos.PBDCollisionSolver.JacobiRotationTolerance`, `p.Chaos.PBDCollisionSolver.JacobiStiffness` | cvar registration stub | behavior: high / symbol: low |
| 0x140d16cb0 | 108 | cvar stub shape | `p.DefaultCollisionRestitution` | cvar registration stub | behavior: high / symbol: low |
| 0x140d1c140 | 108 | cvar stub shape | `p.Chaos.Solver.Collision.PositionFrictionIterations` | cvar registration stub | behavior: high / symbol: low |
| 0x140d1f880 | 251 | cvar stub shape + extra vcall `[rax+0x40]`/delegate `call 0x140f99390` | `net.EnableDetailedScopeCounters` | cvar registration stub | behavior: high / symbol: low |
| 0x140d24a10 | 251 | identical larger stub shape | `net.Iris.RemapDynamicObjects` | cvar registration stub | behavior: high / symbol: low |
| 0x140d27150 | 11493 | `mov rax,rsp`; dense `call 0x140fb3ac0` + `memcpy` pairs, no strings in pd40 | — | large memcpy/copy dispatcher (unnamed) | function: high / name: none |
| 0x140d2b590 | 62 | `sub rsp,0x48`; repeated `call 0x14135fcb0` | `/Script/TypedElementRuntime` (×3) | package/class registration stub | behavior: high / symbol: low |
| 0x140d2fec0 | 251 | cvar stub shape (larger) | `RHI.TransientAllocator.TextureCacheSize` | cvar registration stub | behavior: high / symbol: low |
| 0x140d329b0 | 229 | `push rbx`; calls into 0x142xxxxxx range (`0x142b79590`, `0x1420c8b70`, `0x142b035d0`) | — | engine glue (unnamed) | function: high / name: none |
| 0x140d39b50 | 79 | `call 0x142b8a300`; `call 0x140f99390` delegate pattern | — | engine glue (unnamed) | function: high / name: none |
| 0x140d409a0 | 270 | cvar stub shape (larger) | `r.StencilLODMode` | cvar registration stub | behavior: high / symbol: low |
| 0x140d45930 | 79 | delegate-call pattern as 0x140d39b50 | — | engine glue (unnamed) | function: high / name: none |
| 0x140d497a0 | 79 | delegate-call pattern as 0x140d39b50 | — | engine glue (unnamed) | function: high / name: none |
| 0x140d4f350 | 251 | cvar stub shape | `r.HairStrands.Visibility.UseNaiveSWRaster` | cvar registration stub | behavior: high / symbol: low |
| 0x140d55670 | 267 | cvar stub shape | `r.HeterogeneousVolumes.Debug` | cvar registration stub | behavior: high / symbol: low |
| 0x140d5c280 | 267 | cvar stub shape | `r.IESAtlas.Debug` | cvar registration stub | behavior: high / symbol: low |
| 0x140d61195 | 47 | unaligned begin; calls `0x142b8a280`/`0x142b7e960` | — | engine glue fragment (unnamed) | function: medium / name: none |

\* pdata size vs r2 `af` size disagree for chained stubs (r2 merges consecutive registration stubs into the containing `af` block, e.g. 0x140ce3920 r2=150 vs pdata=127; 0x140d0b450 r2=147 vs pdata=124). Table uses pdata sizes; treat as lower bounds on stub extent.

## Shared knowledge

- **Registration-stub run**: `0x140ce3920` … `0x140d663d7` (upper ~60% of slice) is a dense chain of UE static-init / cvar / category stubs, each ~16B-aligned after `int3` padding, commonly ending `jmp 0x146e75dac` (shared tail). Agent_012's slice (from `0x140d663d7`) almost certainly continues this chain.
- **Shared callees** (reuse as anchors): `0x140fdae60` = lazy singleton getter used by every cvar stub; `0x140fa3100` = post-register store helper; `0x141135e50` = FName const constructor (`movabs rdx,0x8000…; or rax,rdx; mov edx,len` pattern — also matches R2_ANCHORS FName shape); `0x14111bb00` = module/category register; `0x1411285c0` = key-name register; `0x14135faf0`/`0x14135fcb0` = class/package register; `0x140f99390` = delegate invoke poll seen in larger cvar stubs.
- **AVX-512 kernel block**: `0x140c48a4d` … ~`0x140c5aa60` then a gap in .pdata begins until `0x140c8010d` (largest begin-gap in slice, 0x256ad from 0x140c5aa60). No strings, no calls in pd40 — pure numeric kernels, likely physics/render SIMD. The first function owning slice-lo is at `0x140c4826d` (belongs to agent_010's boundary, VA `0x140c4826d..0x140c48a34`).
- **Hex constants in stubs are r2 mislabels** (`mov edx, reloc.WS2_32.dll_listen` = `0xd` = string length 13 for "AbstractClass"). Armed agents: ignore r2's import-name rendering of small immediates in these stubs.
- **Cvar singleton**: `[0x14937e3d0]` is the shared console-manager pointer tested by every cvar stub in this slice.

## Honest negatives

- 0 aa-seeds in slice (verified against aflj.json) — no seed table to cover.
- No candidate could be given a verified symbol name: `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep for all extracted strings (`AbstractClass`, `GeometryCore`, `Slate.SleepBufferPostInput`, `r.FullScreenMode`, Gamepad/Oculus/Vive key names, …) returned **no hits** (header dump is class-layout only; cvar/module strings do not appear). Names above are behavior descriptions only, not claimed symbols.
- .pdata proves function boundaries but not identity; AVX-512 kernels and glue callers remain unnamed.
- Two rows begin mid-stub (0x140cf4563, 0x140d61195) — pdata begins, not MSVC prologues; flagged rather than dressed up as functions.
- r2 `pdf ~ lea.*0x14` grep returned empty (filter quirk); all string evidence above comes from `pd 40` output where r2 resolves .rdata lea targets inline — verified, not inferred.
