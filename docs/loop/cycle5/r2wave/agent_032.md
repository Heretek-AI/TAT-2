# R2 WAVE — agent_032 shard (manual RE, wave 2)

- **Slice:** `0x1423b9a3d` – `0x1424d768f` (SLICES.md row `agent_032`, 0 `aa` seeds)
- **Binary (read-only):** `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- **Method:** `.pdata` census first (section VA `0x149713000`, fileoff `0x936d200`, size `0x5d4c00`, 12-byte records), chained-chunk merge (`prev.end==begin`), then r2 `pd`/`af` verify. UTF-16LE `.rdata` lea targets resolved via r2 `pd` inline output + python struct decode of `.rdata` (VA `0x146fa2000`, fileoff `0x6fa1400`). Names only from in-function string evidence; no `TAT.hpp` gameplay names were provable in this slice (`grep -c Lumen|MegaLights TAT.hpp` = 0).

## Census (aggregate, this slice)

| metric | count |
|---|---|
| raw `.pdata` begins in slice | 4,686 |
| merged functions (chained chunks collapsed) | **3,130** |
| chained-chunk merges inside slice | 1,556 |
| size bucket `<=0x20` | 6 |
| size bucket `0x21–0x80` | 424 |
| size bucket `0x81–0x200` | 2,395 |
| size bucket `0x201–0x800` | 242 |
| size bucket `>0x800` | 63 |
| size most-common | `0xa6`×885, `0xa9`×239, `0x19a`×194, `0x148`×183, `0x74`×179, `0x128`×164 |
| min / median / max size | `0x14` / `0xa9` / `0x559e` |
| aflj seeds in slice | 0 (confirmed against `aflj.json`) |

### Category census (python struct scan over all 3,130 merged bodies; r2-verified samples below)

| category | count | definition |
|---|---|---|
| A — guard-once constructors | 473 | call `0x146e75dac` (tail family `0x146e75dac`/`0x146e75e00`/`0x146e75e6c`) |
| B — shader-type registration ctors | 244 (⊂ A) | A ∧ references a `*.usf` path string |
| C — shader-parameter appenders | 305 | call `0x140fd5fa0` ∧ references an `F…Parameters`/HLSL-type string |
| A ∪ B ∪ C | 765 | — |
| size-`0x1eb` clone run | 50 | identical-body templates (see table) |
| functions calling `0x142b5bbe0` | 120 funcs / 163 call sites | template tail used by the `0x1eb` run and neighbors |
| functions with `.rdata` lea strings | 2,031 / 3,130 | mostly UTF-16LE (invisible in UTF-8 `strings.txt`) |
| singleton `[0x14937e3d0]` refs | 0 | no CVar cluster here |
| `cpuid` bytes | 1 function (`0x142453d90`, false-positive shape — see negatives) | not a CPUID-detector |

Dominant callees in slice (call-site counts): `0x140fd5fa0`×1296, `0x1410ed920`×743, `0x140fffa60`×601, `0x146e75e00`×482, `0x146e75e6c`×482, `0x146e75dac`×473, `0x146e75820`×333, `0x1420e61c0`×250.

## Tabled rows (32 verified in r2: `pd 40–60` at each `addr`, plus targeted `pd 3` at deep lea sites)

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| `0x1423b9b10` | `0x158` | `pd`: alloc via `0x140fa9f10` (ecx=0x30), vtable `lea [0x146fdb068]`→`[rbx]`, `call 0x140fabde0`→`[rbx+0x10]`, `lea [0x1473857b0]`→`[rbx]`; `call [rax+0x30]`, `call 0x140fa7de0` | — (vtable ptrs only) | refcounted-object ctor (TSharedPtr-style), unnamed | med |
| `0x1423ba120` | `0x3cb` | `pd`: `call 0x1423e6150`, `call 0x142b5bbe0`, `[rax+0x170]` vcall `+0x8`, `call 0x142786a70`, `[rsp+0xe8]`/`[rsp+0xe0]`/`[rsp+0xf0]` arg packing | — | RDG pass execute/validate helper, unnamed | low-med |
| `0x1423ba4f0` | `0x1eb` | `pd 60`: identical template prologue (push rbx/rbp/rsi/rdi/r12/r14/r15, `sub rsp,0xd0`, GS cookie `[0x149345ec0]`); `call 0x1423e4270`, `call 0x142b5bbe0`, `call 0x142b66110`, `call 0x142b68c80`, `call 0x142b6aff0` | — | templated RDG/shader-param wrapper #1 of 50-clone run | med |
| `0x1423ba960` | `0x1eb` | same `0x1eb` clone template as `0x1423ba4f0` (size census + spot-verified template family) | — | templated wrapper, unnamed | med |
| `0x1423ba6e0` | `0x277` | `pd 45` + `pd 3 @0x1423ba8ea`: `lea r9,[0x1473829c0]`; calls `0x142b66110`/`0x142b68c80`/`0x142b6aff0`, `0x1410ed920` | `FClearLumenCardCaptureParameters` (u16) @ `0x1473829c0`, `Unknown` @ `0x147005510` | `FClearLumenCardCaptureParameters` register/ctor | high |
| `0x1423baf30` | `0x2bb` | `pd`-class A guard-once (calls `0x146e75dac` family); lea site `0x1423bb18a` | `FLumenCardPassParameters` (u16) @ `0x147382ad0`, `Unknown` | `FLumenCardPassParameters` register/ctor | high |
| `0x1423bda80` | `0x2b1` | `pd 45` + `pd 3 @0x1423bdbfa`: `lea rcx,[0x14732a788]`; `call 0x14123c820`, `call 0x1423d4b80` | `FRDGBuilder::AddSetupTask` (u16) @ `0x14732a788` | `FRDGBuilder::AddSetupTask` thunk/wrapper | high |
| `0x1423c38f0` | `0x74` | `pd 40`: zero-init fields `[rcx+0x0..0x98]`, `byte [rcx+0x28]=1`, `[rcx+0x38]=1`, `[rcx+0x48]=1`, `call 0x1423c3c10` | — | struct ctor/reset, unnamed | med |
| `0x1423c9f80` | `0x2b1` | `pd 45` + `pd 3 @0x1423ca05e`/`@0x1423ca0cf`; `call 0x142b84cc0` | `Lumen.CardCaptureAlbedoAtlas` @ `0x14737d490`, `Lumen.CardCaptureNormalAtlas` @ `0x14737d4d0`, `…EmissiveAtlas`, `…DepthStencilAtlas` (u16) | Lumen card-capture atlas RDG setup | high |
| `0x1423cbab0` | `0x1963` | `pd 45` + `pd 3 @0x1423cbc62`; stride loop `add r10,0xe200`, `movss [r10+0x211c]` min/max clamp | `Lumen.DirectLightingCardPageIndexAllocator` @ `0x147381fa0` + 10 more `Lumen.*` resource names (u16) | Lumen direct-lighting card-page RDG builder | high |
| `0x1423ce3e0` | `0x49a2` | `pd 45`: `[rbp+0x1e8]`/`[rbp+0x1e0]` stack args, `movss` consts `0x41200000`/`0x3dcccccd`/`0x3f800000`, stride `+0x168`; lea @ `0x1423ce459`→`0x1473162e0` (no readable string) | `LumenScene.DirectLighting.LightSamples` @ `0x147380090` + 18 more `LumenScene.DirectLighting.*` (u16), `FParameters` @ `0x147307120` | LumenScene direct-lighting RDG builder (largest family member) | high |
| `0x1423d54d0` | `0x1c7b` | `pd 45` + `pd 3 @0x1423d560b`; `bsr`/`dec` sizing, `[rax+0xde08]` field | `Lumen.CardTileDepthRanges` @ `0x14737ee48` + 12 more `Lumen.*LightTile*` (u16) | Lumen light-tile RDG builder | high |
| `0x1423db0f0` | `0x2373` | `pd 45` (try-filter `0x140020821` noted by r2) + `pd 3 @0x1423db1af`; `call 0x142334370` | `Lumen.ScreenProbeGather.ScreenProbeRadiance` @ `0x1473836c0` + 10 more `Lumen.ScreenProbeGather.*` (u16) | Lumen screen-probe gather RDG builder | high |
| `0x1423de590` | `0x128` | `pd 45`: guard-once (`0x146e75e6c` on `[0x14951e8a8]`), `call 0x1423e3d90`, `call 0x1423f5850`, then `0x142b79cd0` registration | `BuildCardsUpdateListCS` @ `0x147381bc8`, `FBuildCardsUpdateListCS` @ `0x147381b98`, `/Engine/Private/Lumen/LumenSceneLighting.usf` @ `0x1473814a0` (u16) | `FBuildCardsUpdateListCS` shader-type ctor | high |
| `0x1423df630` | `0x127` | `pd 45`: guard-once on `[0x14951a9f8]`, `call 0x1423f6ab0`, size dword `0x110` at `[rsp+0x70]` | `Main`, `FLumenCardCS` @ `0x14737d3f0`, `/Engine/Private/Lumen/LumenCardComputeShader.usf` @ `0x14737d410` (u16) | `FLumenCardCS` shader-type ctor | high |
| `0x1423e3570` | `0x19a` | `pd 50`: TLS `gs:[0x58]` + `[0x149711fd8]` guard, `call 0x146e75dac`/`0x146e75e00`/`0x146e75e6c` on `[0x14951ac30]`, iterator `lea rax,[0x142400990]` | `FLightDataParameters` (u16) @ `0x14737d818`, `Unknown` | `FLightDataParameters` guard-once register | high |
| `0x1423e4270` | `0x19a` | `pd 45`: guard triple on `[0x14951b090]`, `lea rax,[0x142406780]`, `call rax` loop | `FParameters` @ `0x147307120`, `Unknown` (u16) | generic `FParameters` guard-once register (callee of `0x1423ba4f0` run) | high |
| `0x1423e45b0` | `0x19a` | `pd 45`: same guard shape on `[0x14951efc0]`; called by `FClearLumenCardCapturePS::FParameters` appender `0x142400780` | `FParameters`, `Unknown` | generic `FParameters` guard-once register | high |
| `0x1423f5850` | `0x148` | `pd 50`: flag byte `[0x14951e7ff]` bit `0x2`, fills `[0x14951e7a0..]` with ctor fn ptrs `0x141118070`/`0x141117e50`/`0x1411179e0`/`0x141117c90`/`0x141117d40`/`0x1420df620`; `call 0x14111a510` | `FBuildCardsUpdateListCS` @ `0x147381b98`, `BASE` @ `0x147305d58` (u16) | `FBuildCardsUpdateListCS` vtable/registration block | high |
| `0x142400780` | `0xa9` | `pd 50`: builds 0x30-byte param struct on stack, `call 0x1423e45b0`, grows array via `0x140fd5fa0`, 48-byte stride store | `PS` @ `0x14730de44`, `FClearLumenCardCapturePS::FParameters` @ `0x147382a80` (u16) | `FClearLumenCardCapturePS::FParameters` appender | high |
| `0x142400830` | `0xa6` | `pd 50`: same appender shape (no `0x1423e45b0` call; stores `0x737` tag), tail `lea rax,[0x142400780]` → next appender | `RenderTargets` (u16) @ `0x1473058d0` | shader-param appender registering `RenderTargets` | high |
| `0x142401770` | `0xa6` | `pd 45`: same appender (call `0x140fd5fa0`), tail `lea rax,[0x1424016c0]` | `CardPageData` @ `0x14737d168`, `StructuredBuffer<float4>` @ `0x147305b38` (u16) | `CardPageData` param appender | high |
| `0x142416510` | `0xa9` | `pd 45`: appender + `call 0x14284bac0` | `Substrate` @ `0x1473090a8`, `FSubstrateGlobalUniformParameters` @ `0x147309060` (u16) | substrate global-uniform param appender | high |
| `0x142434480` | `0x14` | `pd 12`: `add rcx,0x20; call 0x142426500; mov al,1; ret` | — | adjusted-this thunk → `0x142426500` | med |
| `0x142444540` | `0x559e` | `pd 45` + `pd 3 @0x142444913`; huge stack `0x17f8`, `__chkstk`-style `call 0x146e757c0`, `call 0x142441b50`, `call 0x1420cd360`, `call 0x1421efe50` | `MegaLights.DownsampledSceneDepth` @ `0x147396510` + 23 more `MegaLights.*` (u16) | MegaLights RDG builder (largest function in slice) | high |
| `0x142453d90` | `0xad7` | `pd 40`: `cmp [0x149521e1c],0` / `cmp [0x149521e20],0` gates, `cmp [r8+0x950],0`, `call 0x14365f090`; lone `0f a2` byte inside is mid-instruction false positive (no `cpuid` in `pd` output) | — | gated feature builder, unnamed — **not** a CPUID detector | med (negative) |
| `0x142461720` | `0xa2` | `pd 45`: appender + `call 0x143c28c30` | `View` @ `0x147305ca8`, `FViewUniformShaderParameters` @ `0x147305c68` (u16) | view-uniform param appender | high |
| `0x142470fb0` | `0x142` | `pd 40`: same alloc/vtable ctor shape as `0x1423b9b10` with size `0x20`, vtable `lea [0x147399fe0]` | — (vtable ptr only) | refcounted-object ctor, unnamed (cf. agent_012 paired-init `0x142470fb0`/`0x142471100`) | med |
| `0x142471100` | `0x142` | `pd 40`: identical ctor shape, vtable `lea [0x14739a048]` | — (vtable ptr only) | refcounted-object ctor, unnamed | med |
| `0x1424872e0` | `0x127` | `pd 45`: guard-once on `[0x14952d758]`, `call 0x14249c4e0` | `Main`, `TMobileBasePassPSFMobileDistanceFieldShadowsLightMapAndCSMLightingPolicyLOCAL_LIGHTS_ENABLEDThinTran…` @ `0x14739d400`, `/Engine/Private/MobileBasePassPixelShader.usf` @ `0x14739c5c0` (u16) | mobile base-pass PS shader-type ctor (template-instantiated policy name) | high |
| `0x1424a8aa0` | `0xa2` | `pd 45`: appender + `call 0x14248baa0` | `CompactedTraceParameters` @ `0x147373268`, `MegaLights::FCompactedTraceParameters` @ `0x14739b460` (u16) | MegaLights compacted-trace param appender | high |
| `0x1424cf9f0` | `0x128` | `pd 45`: guard-once on `[0x149536d88]`, `call 0x1424d4330`, `call 0x1424e5e80` | `InitArgs`, `FInitArgs_CS` @ `0x1473a61e0`, `/Engine/Private/Nanite/NaniteClusterCulling.usf` @ `0x1473a60d0` (u16) | Nanite cluster-culling CS shader-type ctor | high |
| `0x1424d7590` | `0x19a` | `pd 45`: guard triple on `[0x149537d40]`, `lea rax,[0x1424f9f40]` iterator | `FParameters`, `Unknown` | generic `FParameters` guard-once register — **also the slice-boundary straddler** (see handoffs) | high |

## Straddlers / handoffs (do not duplicate)

- **Pre-straddler (owned by agent_031):** merged function `0x1423b99c0`–`0x1423b9b09` (size `0x149`) starts before slice lo `0x1423b9a3d`; its tail enters this slice. Not tabled here.
- **Post-straddler (owned by agent_033):** `0x1424d7590`–`0x1424d772a` (size `0x19a`) starts in-slice but ends past slice hi `0x1424d768f`. Tabled above with its in-slice head verified; agent_033 should confirm the tail (same guard-once shape) — do not re-table as a new row.

## Shared knowledge (reuse freely, cite agent_032)

1. **Slice identity:** `0x1423b9a3d`–`0x1424d768f` is UE RDG/shader-registration territory — Lumen (card capture, screen probes, direct lighting), MegaLights, substrate/view uniforms, mobile base-pass and Nanite CS. No gameplay (`TAT.hpp`) names provable here; no CVar singleton `[0x14937e3d0]` references; no FName-callee `0x141135e50` calls.
2. **Guard-once shader registration pattern (473 funcs):** TLS `[0x149711fd8]` index → `gs:[0x58]` → compare `[0x14951ac30]`-style guard dword; slow path `call 0x146e75dac` / `0x146e75e00` / `0x146e75e6c` (.data in `0x14951xxxx`/`0x14952xxxx`/`0x14953xxxx`); iterator fn-ptr (`lea rax,[next]`) called in a loop. Size tells: `0x19a` = plain params register, `0x128`/`0x127` = full shader-type ctor (adds `.usf` path + `0x142b79cd0` registration call).
3. **Param-appenders (305 funcs, sizes `0xa6`/`0xa9`/`0xa2`):** build a `0x30`-byte stack struct `{name u16*, type u16*, tag dword, size dword, …}`, optional register call, grow via `0x140fd5fa0`, store at 48-byte stride; tail `lea rax,[next-appender]` chains them in memory order. Neighbor appenders are the fastest way to label a run.
4. **String-first reaction:** if a function references `Lumen.*`/`MegaLights.*` wide strings it is an RDG resource builder; if it references `*.usf` + `F…CS`/`F…PS` it is a shader-type ctor. Recipe: python `lea`-target scan → wide-string decode → `pd 3` at the lea site for r2-verifiable evidence.
5. **Refcounted-object ctor shape (cf. `0x1423b9b10`, `0x142470fb0`, `0x142471100`):** `call 0x140fa9f10(size)` → if non-null: `[rbx]=vtableA` (`0x146fdb068`), `call 0x140fabde0()` → `[rbx+0x10]`, `[rbx]=vtableB` (per-instance, e.g. `0x1473857b0`/`0x147399fe0`/`0x14739a048`). The `0x14739xxxx` vtables' first qwords point into `0x140f81xxx`/`0x140f815xx` stubs.
6. **Size-`0xa6` census trap:** 885 functions of size `0xa6` — mostly appenders, but verify per-function; size alone is not identity.

## Honest negatives

- No `TAT.hpp` gameplay names provable in this slice (grep `Lumen|MegaLights` in `TAT.hpp` = 0 hits); all candidates above are unnamed-by-code or named only by in-function wide strings.
- The single `cpuid` byte-hit at `0x142453d90` does not disassemble as `cpuid` — mid-instruction false positive; this slice has **no** CPUID feature-tier detector (contrast INDEX `0x1404ffe80`/`0x14090d740`/`0x1405bdb10`).
- No calls to FName const-init callee `0x141135e50`, no `[0x14937e3d0]` CVar singleton refs, no `0x14135d6e0` UObjectGlobals registration in-slice.
- `0x1423ce459` lea → `0x1473162e0` decodes to no readable ASCII/UTF-16 string (likely a float/struct constant); not claimed.
- r2 6.2.6 `pd` annotates some reloc targets with import names (e.g. `reloc.DSOUND.dll_*`) — these are relocation-application artifacts on `call [rax+…]` vdisps, **not** real imports; ignored as evidence.
- Category counts (A/B/C) come from a python struct scan of all 3,130 bodies; the 32 tabled rows above are the r2-verified subset. The remaining ~700 category members are aggregate-only, not individually tabled.
