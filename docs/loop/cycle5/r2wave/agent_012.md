# R2 WAVE agent_012 — slice 0x140d663d7–0x140e84028 (0x11dc51 bytes)

Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Slice per `SLICES.md` row agent_012. aa-seeds in slice: **0** (verified against `aflj.json`, 848 entries; none in range, none within ±0x2000).
Method: python byte-scan for 16B-aligned MSVC prologues after `ret`/`int3` → **5,629 candidates**; r2 `af`+`pdf` where possible, `pd` where pdf refuses tail-jmp stubs (14 functions verified below). Strings are **UTF-16LE** in `.rdata` — see Shared knowledge.

## Verified functions

Sizes are r2 `af` sizes where pdf succeeded; where only a `pd` head was taken, size = gap to next prologue (includes padding, marked ≤).

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x140d66490 | ≤0x110 | `sub rsp,0x38; mov rcx,[0x14937e3d0]; test/jne; call 0x140fdae60 (lazy-init); vcall [rax+0x18]` with `r8d=1`, `[rsp+0x20]=0x20`; then shr-flag checks + array append | `r.LumenScene.Heightfield.FroxelCulling` (+ help "Enables Heightfield froxel view culling…") | CVar registration stub (int, `FAutoConsoleVariableRef`-style) | high (string); med (UE API name) |
| 0x140d665a0 | ≤0x110 | same pattern; `r8d=0x20`, `[rsp+0x20]=0x60` | `r.LumenScene.Heightfield.MaxTracingSteps` | CVar registration stub (int) | high/med |
| 0x140d666b0 | ≤0x190 | same; `movss xmm2,[0x146fdc084]` default; vcall `[rax+0x10]` | `r.LumenScene.Heightfield.ReceiverBias` | CVar registration stub (float) | high/med |
| 0x140d66c90 | 435 | `af`+`pdf` ok. Alloc path: `call 0x140fa9f10` (ecx=0x20), vtable writes `[rbx]=0x146fdb068` then `0x147316410`, singleton registration, cleanup calls `0x140fffa60`, tail `jmp 0x146e75dac` | `r.Lumen.HardwareRayTracing` (+ help "Uses Hardware Ray Tracing for Lumen features…"); UTF-8 `bUseHardwareRayTracingForLumen` at strings.txt fileoff 0x7a13df8 | FConsoleVariable object construction + registration | high |
| 0x140d7e130 | 53 | `af`+`pdf` ok: `call 0x142470fb0` (rcx=0x149178130), `call 0x142471100` (rcx=0x1491781d8), `ret` | — | paired global-init wrapper | med |
| 0x140d88c60 | 44 | `af`+`pdf` ok: `call 0x142747540`; `call 0x14274ce70` (rcx=[0x149563198], rdx=0x149199240); `jmp 0x146e75dac` | — | registration wrapper | med |
| 0x140d8dce0 | ≤0x20 | `pd`: `call 0x142503a90` (rcx=0x149539840); `jmp 0x146e75dac` | — | init wrapper | high |
| 0x140d8dd00 | n/t (head only) | `pd` head (prologue variant missed by scan: `mov [rsp+8],rbx; push rbp; lea rbp,[rsp-0x57]; sub rsp,0xf0`, cookie `[0x149345ec0]`); `lea rax,[0x14251e790]`, `lea rdx,…` | `NaniteMaterials` | ctor with vtable ptr 0x14251e790 | med |
| 0x140db8220 | n/t (head only) | `pd` head: `call 0x142b79590` (rcx=0x1495695a8); zero-init of struct at 0x1495695a8..; `call 0x14100b480; test al,al` | `Scene` (wide lea, python scan) | static struct ctor | low–med |
| 0x140ddf570 | 51 | `af`+`pdf` ok: `InitializeCriticalSection(0x1495927a8)`; `SetCriticalSectionSpinCount(…,0xfa0)`; tail-jmp to 0x146e75dac | — | FCriticalSection static init | high |
| 0x140ddf6b0 | 54 | `af`+`pdf` ok: `lea rcx,"/Script/HeadMountedDisplay"`; `call 0x14135fcb0` | `/Script/HeadMountedDisplay` | module/class registration | high |
| 0x140de0160 | ≤0x100 | `pd`: singleton; `lea r8,[0x14919cfe8]`; vcall `[rax+0x38]`; `[rsp+0x20]=0` | `RHI.FeatureSetLimit` | CVar registration stub (int, default via .data var) | high/med |
| 0x140df4140 | 217 | `af`+`pdf` ok: cookie `[0x149345ec0]`; `call 0x142af9e60`, `call 0x142afa020`; zeroing 0x1491a41f0..0x1491a4330; `call 0x146e8289e`; `lea rcx,[0x146f35b30]; call 0x146e75dac`; cookie check `call 0x146e75820` | — | static/global init with CRT helper call | med |
| 0x140e10560 | 20 | `af`+`pdf` ok: `call 0x142d264a0`; `mov [0x1495c9880],eax`; `ret` | — | cached-value init stub | high |
| 0x140e12920 | ≤0x110 | `pd`: singleton; `lea r8,[0x1491ad90c]`; vcall `[rax+0x38]` | `p.Chaos.GC.InitConstantDataParallelForBatchSize` | CVar registration stub (int) | high/med |
| 0x140e3cdb0 | ≤0x110 | `pd`: singleton; `lea r8,[0x1495e85c1]`; vcall `[rax+0x40]` | `np2.CMC.EnableClientAuthScheduledPushForces` | CVar registration stub (bool) | high/med |

## Aggregate (python lea-extraction over all 5,629 prologues; r2-verified on the sample above)

- **2,841** stubs carry a lowercase dotted CVar name in the first 0x130 bytes; **216** more carry uppercase dotted names (`RHI.*`, `D3D12.*`, …). All 3,057 share the singleton-registration pattern above.
- Name families (2nd token): `r.Lumen` 264, `r.Shadow` 137, `r.Nanite` 122, `r.RayTracing` 112, `r.Vulkan` 98, `r.LumenScene` 88, `r.PathTracing` 82, `p.Chaos` 71, `r.FastVRam` 53, `r.MegaLights` 45, `np2.PredictiveInterpolation` 42, `r.Mobile` 40, `r.ShaderPipelineCache` 34, `r.OpenGL` 33, `r.VT` 30, `r.VolumetricCloud` 28, `r.Substrate` 23, `au.streamcaching` 23, `r.TSR` 22, `r.D3D12` 22, `np2.Resim` 20.
- Remaining ~2,572 prologues: mostly single-token wide strings (e.g. `/Script/…` module registrations like 0x140ddf6b0), help-only strings, or no lea-string in window — **not individually verified**.

## Shared knowledge (for other agents)

- **Console-manager singleton**: global ptr at **0x14937e3d0** (.data). Lazy-init: if null, `call 0x140fdae60`, reload. Registration vcalls on `[rcx]` vtable: **+0x18** = int CVar, immediate default in `r8d`, flags imm at `[rsp+0x20]` (0x20/0x60 seen); **+0x10** = float CVar, default in `xmm2`; **+0x38** = int CVar, default pointer in `r8` (a .data dword); **+0x40** = bool CVar, default pointer in `r8` (a .data byte). Args: `rdx`=name (UTF-16LE), `r9`=help text.
- **Post-registration**: returned `rax` tested via `shr eax,9 / 0xa / 0xb; test al,1` → calls `0x140fc0c00` / `0x140fc0c70` / `0x140fc0b90` (flag handlers), then `TArray`-style append (count `[rax+8]` vs cap `[rax+0xc]`, grow `call 0x140f99390`). Result stored to a per-CVar .data slot pair (e.g. `[0x14950e3a0]=rax`, `[0x14950e398]=lea 0x148689010`). The qword at **0x148689010 = 0x140f814f0** (.text pointer; shared partner slot for all stubs seen).
- **Shared tail/helper 0x146e75dac** (agent_095 slice, out of mine): `sub rsp,0x28; call 0x146e75d70; neg rax; sbb eax,eax; neg eax; dec eax…` (bool computation). Tail-jmped from 0x140d66c90, 0x140ddf570, 0x140d88c60, 0x140d8dce0; directly called with `rcx=0x146f35b30` at 0x140df41fc. r2's in-session comments attribute callers to Wwise `AK::` functions — unverified by me; treat as CRT-init/thread-once style helper until agent_095 confirms. Adjacent helpers in its range: 0x146e8289e (called at 0x140df41e6), 0x146e75820 (cookie check at 0x140df420c).
- **Wide strings**: CVar names/help in this slice are UTF-16LE in `.rdata` (VA→fileoff via `sections.txt`: fileoff = VA − 0x146fa2000 + 0x6fa1400). The coordinator `strings.txt` is UTF-8 and grep for e.g. `r.Lumen` returns **nothing** — other agents must wide-decode. (Exception: `bUseHardwareRayTracingForLumen` exists as UTF-8 at fileoff 0x7a13df8.)
- **r2 `pdf` limitation**: `af`+`pdf` errors with "Linear size differs too much from the bbsum" on tail-jmp stubs (0x140d66490, 0x140de0160); `pd` heads are the reliable fallback and were used.
- **Missed prologue variant**: `mov [rsp+8],rbx; push rbp; lea rbp,[rsp-0x57]; sub rsp,N` (0x140d8dd00) is not caught by a `sub rsp` byte scan — functions with saved-reg-first prologues will be under-counted in every slice.
- `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`: **no** hits for `FAutoConsoleVariableRef`/`IConsoleManager` — candidate names above rest on string evidence only, not header evidence.

## Honest negatives

- aa-seeds covered: **0/0** — slice has no `aa` seeds; all findings are prologue-hunt candidates.
- No TAT gameplay code identified in this slice: everything r2-verified is engine CVar/module registration, CRT/init helpers, or static ctors. If a TAT-specific anchor is needed in 0x140d663d7–0x140e84028, it is among the ~2,572 unexamined prologues, not in the table above.
- Gap-to-next-prologue was used as size only where marked ≤; true sizes for tail-jmp stubs end at their `jmp 0x146e75dac`.
- 0x140df4140's role beyond "static init" and 0x140db8220's `Scene` string role are **not** proven.
