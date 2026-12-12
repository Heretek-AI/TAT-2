# R2 WAVE agent_036 shard

- Agent: 036 (wave 2)
- Slice (SLICES.md authoritative): `0x142830b85 .. 0x14294e7d7`, 0 aa-seeds in slice (confirmed against `aflj.json`: 848 total, 0 in range)
- Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- Method: `.pdata` RUNTIME_FUNCTION parse (section VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12-byte records), chained-chunk merge (`prev.end==begin`), then r2 `af`+`pdf`/`pd` verification of every tabled row (`timeout 120 r2 -q -e scr.color=0`, no `aaa`, no `-w`, no Ghidra)

## Census (aggregate, this slice)

- `.pdata` nonzero begins in slice: **4,620**
- Merged functions (begins in slice, chained chunks merged): **3,039** (1,581 begins were chained continuations)
- Merged size range: 0x13 .. 0x3968, median 0xa6; total merged bytes 1,131,846
- Common sizes: 0xa6 x851, 0xa9 x160, 0x148 x159, 0x74 x148, 0x19a x111, 0x128 x95, 0xa2 x85, 0x124 x45
- Shader-parameter appender stubs (exact byte prefix `48 89 5c 24 08 57 48 83 ec 50` = `mov [rsp+8],rbx; push rdi; sub rsp,0x50`): **1,158** functions (byte scan over merged ranges; representative rows `pdf`-verified below)
- Guarded shader-type registrations calling `0x146e75e6c`: 358 distinct functions by E8 byte-scan (aggregate only; rows below `pdf`-verified individually — E8 byte scans can false-positive inside other encodings, so this count is indicative, not per-function verified)
- Functions with a RIP-relative `lea` into `.rdata` range: 2,291 by byte scan
- Predecessor record `0x142830b00..0x142830ba6` ends before slice lo — no inbound straddler
- **Outbound straddler / handoff:** `0x14294d2e0` begins in this slice, merged end `0x14294f4c0` crosses slice hi `0x14294e7d7`. Tabled below as begin-owner (head verified); agent_037 owns the tail beyond 0x14294e7d7 — do not duplicate the row there.

## Theme of the slice

This slice is dense UE shader / material infrastructure: (A) per-parameter metadata appenders building 0x30-byte entries, chained by returned next-function pointer, and (B) once-guarded shader-type registrations, interspersed with a minority of larger shader-execution/kernel bodies and generic container helpers. No gameplay (`TAT.hpp`) names were provable: `grep` of `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` for every sampled shader/parameter literal below (`FViewUniformShaderParameters`, `MaterialDebugSubstrateTreeCS`, `FCalculateShadingRateImageCS`, `FCloudRenderViewPS000`, `FWideCustomResolve4_1x_truePS`, `FSingleLayerWaterCompositePS`, …) returned **no hits**; unnamed/descriptive labels are the honest default.

## Tabled functions (35 rows, all r2-verified)

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x142830bb0 | 0xa6 | `pdf`: builds 0x30 entry on stack, appends to array in rdx (data@[rdx], count@[rdx+8], cap@[rdx+0xc], grow via 0x140fd5fa0), stride-0x30 store, `lea rax,[0x142830b00]` tail return | `bSeparateMainDirLightLuminance`; type slot 0x146fd9b80 | shader-param appender `bSeparateMainDirLightLuminance` | High |
| 0x142830c60 | 0xa6 | same appender shape; id 0x332, size-field 0x140; tail returns 0x142830d10 | `IndirectDrawParameter` | shader-param appender `IndirectDrawParameter` | High |
| 0x142830d10 | 0xa9 | appender shape + pre-call `0x14281cad0` (prev slice), return stored at entry+0x28; id 0x331, size 0x20 | `PS`; `FSingleLayerWaterCompositePS::FParameters` | shader-param appender for FSingleLayerWaterCompositePS | High |
| 0x142830dc0 | 0xa6 | appender shape; tail returns 0x142830c60 | `RenderTargets` | shader-param appender `RenderTargets` | High |
| 0x142830f20 | 0x54 | `pdf`: calls 0x141109d30 on [rcx+8]/[rcx+0x10], frees via 0x140fffa60, installs vtable 0x1473abe18 at [rbx], if flag&1 frees 0x20 via 0x140faebf0 | — | small-object destructor (0x20 payload) | Med |
| 0x1428311b0 | 0x426 | `pdf`: clears ~40 ptr fields (+0x10..+0x118), each `test/call qword [rax+0x38]` release; two refcount fields (+0x108,+0x110) via `lock xadd [rcx+8]` + call 0x142b035d0 on last ref; tail calls 0x142832b90/0x142832b40 | — | big composite-object destructor | Med |
| 0x142838e40 | 0x36a | `pd 90`: security-cookie `[0x149345ec0]`; vcall `[rax+8]` on *[rcx], helper 0x142837c00, repeated vcall `[rax+0x470]`/`[rax+0x478]` with rdx=0x1491a3ee8, memcpy | — (global 0x1491a3ee8) | material/shader object query wrapper | Low |
| 0x14283e350 | 0x1f6 | `pd 90`: 4-arg wrapper; gate call 0x142b910e0, then 0x142134400, 0x143c27270 (x2), 0x142b912a0, 0x142b8fd90, 0x1420cb330 (x2) | — | shader/material pass helper | Low |
| 0x142845aa0 | 0x74 | `pd 90`: alloc 0xe0 via 0x14512d210, null-check, ctor 0x142b15f30, then 0x14284e370, 0x142baa590; second alloc at tail 0x142845b32 | — | alloc(0xe0)+ctor factory wrapper | Med |
| 0x142849630 | 0x128 | `pdf`: TLS once-guard (rcx=[0x149711fd8], gs:[0x58], edx=0xfa4) on guard global 0x14957da28; helpers 0x14284bfb0 + 0x14285c070; builds descriptor (size 0xe0, fn ptrs 0x140f815c0/0x140f815e0/0x14285b8f0/0x142844ea0/0x1420c6530, fields 1/5), call 0x142b79cd0 with rcx=0x14957d980; stores lea 0x148714e28 into [0x14957d980]; returns object global | `MaterialDebugSubstrateTreeCS`; `FMaterialDebugSubstrateTreeCS`; `/Engine/Private/Substrate/SubstrateVisualize.usf` | register shader type FMaterialDebugSubstrateTreeCS | High |
| 0x14284db50 | 0x19a | `pd 60`: same TLS once-guard (guard 0x14957cf70, object lea 0x14957cef0); calls 0x146e75dac(0x146f25bc0)/0x146e75e00; then loops `call rax` starting at 0x1428685a0 until rax=0 collecting entries into var_70; then reverses/swaps the 0x30-stride array (`movups` swap loop) | — | run shader-param appender chain + finalize array | High |
| 0x142852660 | 0x2ed3 | `pd 35`: huge frame (sub rsp,0x670, xmm6-xmm15 saved), cookie [0x149345ec0]; reads [rcx+0x120], compares 5 | — | large shader/kernel body (unidentified) | Low |
| 0x142858150 | 0x25cd | `pd 30`: frame via 0x146e757c0(0x2450), cookie; vcall `[rax+0x2c0]` on *[rcx+8], stores [rbx]=rcx, reads [r12+0x3c0] | — | large shader-job body (unidentified) | Low |
| 0x14285b2e0 | 0x4ef | `pd 90`: xmm6/xmm7 saved, `movss xmm7,[0x146fdc0d0]` (=1.0f) | — | float kernel helper | Low |
| 0x142861670 | 0xa6 | appender shape (sampled `pd 35`) | `CameraAerialPerspectiveVolumeRayOnlyUAV`; `RWTexture3D<float4>` | shader-param appender (UAV) | High |
| 0x142865b20 | 0xa9 | `pdf`: appender shape + call 0x143c28c30 before append, return stored entry+0x28; id 0x382, size 0x20 | `ViewUniformBuffer`; `FViewUniformShaderParameters` | shader-param appender `ViewUniformBuffer` | High |
| 0x142869fa0 | 0xa6 | appender shape (sampled) | `bRoughRefraction` | shader-param appender `bRoughRefraction` | High |
| 0x142878770 | 0x706 | `pd 90`: cookie; lea rdx-strings at 0x14731fbd8 stored, calls 0x1410ed920, 0x142875a90, 0x140f99390, 0x1428d6170 | (no readable literal in sampled window) | shader/material object builder | Low |
| 0x14287e580 | 0x3968 | `pd 35`: largest merged fn; `lea rbp,[r11-0x2d8]`, sub rsp,0x3b0, cookie; reads [rcx+0x1e0]-0x2000 clamped +[rcx+0x1e4], test [r9+8] | — | largest shader/kernel body (unidentified); EH try ranges present | Low |
| 0x14288c0c0 | 0x128 | B-family sampled `pd 35`: guard global 0x149580be0/0x149580c88 via 0x146e75e6c, helpers 0x14288fd30 + 0x1428a18c0, fn ptrs 0x140f815c0/0x142883ad0 | `CalculateShadingRateImage`; `FCalculateShadingRateImageCS` | register shader type FCalculateShadingRateImageCS | High |
| 0x1428a10e0 | 0x148 | `pd 45`: byte-guard [0x14957f67f] test 2; stores name + fn ptrs (0x141118070/0x141117e50/0x1411179e0/0x141117c90/0x141117d40/0x1420df5a0/0x140f815c0) into globals 0x14957f620.., `"BASE"` at 0x1495853b0, call 0x1428748d0 | `TTranslucencyShadowDepthPS<TranslucencyShadowDepth_PerspectiveC…`; `BASE` | register shader type TTranslucencyShadowDepthPS | High |
| 0x1428aaf50 | 0xa6 | appender shape (sampled) | `RenderTargets` | shader-param appender `RenderTargets` | High |
| 0x1428b86b0 | 0xa6 | appender shape (sampled) | `SMRTSamplesPerRayDirectional` | shader-param appender `SMRTSamplesPerRayDirectional` | High |
| 0x1428ce3c0 | 0x127 | B-family sampled: guard global 0x1495870f0/0x149587198, helper 0x1428e0610, fn ptrs 0x1428df410/0x1428c9bd0/0x142126580 | `MainPS`; `FCloudRenderViewPS000` | register shader type FCloudRenderViewPS000 | High |
| 0x1428e2520 | 0x966 | `pd 90`: cookie-free frame sub rsp,0x118; reads [rcx+0x210], arg2+0x38, index arithmetic (`lea eax,[r11-1]`, `lea r13,[r12+0x1b8]`) | — | shader index/permute kernel (unidentified) | Low |
| 0x1428ea160 | 0xa6 | appender shape (sampled) | `DirectionalLightFunctionAtlasLightIndex` | shader-param appender (light atlas index) | High |
| 0x1428f0b70 | 0xa6 | appender shape (sampled) | `LightSoftFading` | shader-param appender `LightSoftFading` | High |
| 0x1428fadc0 | 0x348 | `pd 90`: 4-arg; calls 0x1420cf590, 0x142917350, 0x142bb5090, 0x142bb4fc0, 0x14395a2a0, 0x1427dac90, 0x1427da6b0, 0x1410ed920 | — | shader/material pass helper | Low |
| 0x14290dd20 | 0x11d | `pd 90`: word-indexed loop over [rcx], [rcx+0x10]; `movzx word [rax+rbp*2]`, doubled indices, fields +0x18/+0x20 | — | u16-table lookup kernel | Low |
| 0x1429203c0 | 0x95 | `pdf`: if edx!=0 free via 0x140faebf0; alloc via 0x14512d210, memcpy, free; cmp [rbx],edi | — | copy-assign helper (alloc+memcpy+free) | Med |
| 0x14292a8c0 | 0xa6 | appender shape (sampled) | `RenderTexture2`; `Texture2D<float4>` | shader-param appender (texture) | High |
| 0x14293bcd0 | 0x124 | B-family sampled: guard global 0x149590be0/0x149590c88, helper 0x142944750, fn ptrs 0x1420f2ee0/0x142936ae0/0x142936d40 | `WideCustomResolvePS`; `FWideCustomResolve4_1x_truePS` | register shader type FWideCustomResolve4_1x_truePS | High |
| 0x14293f980 | 0x23d7 | `pd 110`: 0xf70 frame via 0x146e757c0; branch on [r8+0x2680]; string path formats with `%d` via 0x140faff50, vcall `[rax+0x18]`, helper 0x142b51630 | `RenderWaterInfo`; `%d` | water render-info consumer (large body) | Low |
| 0x14294c880 | 0x9d | `pdf`: hash probe — bucket index `edx & ([rcx+0x48]-1)`, buckets at [rcx+0x40] or inline +0x38, entry stride 0x20, next at entry+0x18, key-compare call 0x141236e70, returns entry index or -1 | — | generic hash-table lookup (stride 0x20) | High |
| 0x14294d2e0 | 0x21e0 | `pd 45` head: frame lea rbp,[r11-0xe18]; **straddler** — merged end 0x14294f4c0 crosses slice hi (see handoff above) | — | large kernel body (begin-owner row; tail to agent_037) | Low |

Note on sampled appender rows between the tabled ones: spacing samples at merged indices 50/100/…/3030 all showed the same appender or B-family shape with shader literals (details in census); only representative rows are tabled to avoid neighbor duplication.

## Shared knowledge (reuse freely, cite agent_036)

- **Shader-param appender chain (new, proven):** appender stubs (size 0xa6 plain / 0xa9 with a pre-resolve call / 0xa2 variant) build a 0x30-byte entry `{name@+0, id@+0x10, type-string@+0x18, size@+0x14, word=3@+0x1c(opt variant), dword=1@+0x20, qword@+0x28, qword=1@+0x30}` on stack and append to the array in rdx (`data@[rdx]`, `count@[rdx+8]`, `capacity@[rdx+0xc]`; grow via **0x140fd5fa0**; store index = `((count*3)<<1)*8`). Crucially each appender **returns (in rax) the address of the next appender in the chain** (`lea rax,[next]` as its last insn before ret — direction varies). Consumer proof: `0x14284db50` loops `call rax` from chain head `0x1428685a0` until rax=0, then reverses the collected 0x30-stride array. So to enumerate a shader's parameter chain: follow tail-`lea` returns from any member.
- **UB-resolve variant:** ~94 E8 sites in slice call **0x143c28c30** before append and store its rax at entry+0x28. That callee (verified, outside slice) is itself a TLS-once lazy init: guard global 0x1496146f0, atexit pair 0x146e75dac(0x146f653d0)/0x146e75e00, lock 0x146e75e6c. One-off variants exist too: `0x142830d10` uniquely calls 0x14281cad0 the same way.
- **Shader-type registration (B-family) shape:** TLS once-guard — `ecx=[0x149711fd8]; rax=gs:[0x58]; edx=0xfa4; eax=[rax+rcx*8+rdx]` compared against a per-type guard dword in the 0x14957xxxx/0x14958xxxx/0x14959xxxx globals; on first run calls in-slice helpers, builds a stack descriptor (0xe0 size field for CS example) with name/class literals, shader-file path literal (e.g. `/Engine/Private/Substrate/SubstrateVisualize.usf`), and fn-ptr slots (recurring 0x140f815c0/0x140f815e0 tiny stubs plus in-slice helpers), registers via an out-of-slice registrar (e.g. 0x142b79cd0), stores a `.rdata` lea (0x148714e28 in the example) into the type's object global, and finishes with the trio 0x146e75dac/0x146e75e00(/0x146e75e6c). Object/global pairs seen: 0x14957d980/0x14957da28, 0x149580be0/0x149580c88, 0x1495870f0/0x149587198, 0x149590be0/0x149590c88.
- **Guard-trio semantics (reused from INDEX, corroborated here):** 0x146e75e6c = lock/check-once, 0x146e75dac = atexit-register, 0x146e75e00 = mark-done — same trio as the INDEX CVar cluster's shared tail 0x146e75dac, here applied to shader types. The `[0x149711fd8]` + `gs:[0x58]` + constant `0xfa4` TLS-index read is a reusable signature for this once-guard idiom.
- **Security cookie global:** `[0x149345ec0]` xor-rsp cookie seen at 0x142838e40, 0x14287e580, 0x142852660, etc. This is the MSVC stack cookie, **not** the INDEX CVar singleton `[0x14937e3d0]` (not seen in this slice).
- Reusable helpers verified by call in this slice: array-grow **0x140fd5fa0**, free **0x140faebf0** / **0x140fffa60**, alloc **0x14512d210**, frame-size helper **0x146e757c0**, hash key-compare callee **0x141236e70** (used by 0x14294c880).

## Honest negatives

- 0 aa-seeds in slice; nothing to cover from `aflj.json`.
- No CVar singleton `[0x14937e3d0]`, no lazy-init 0x140fdae60 / post-register 0x140fa3100 (r2-verified samples; a raw E8 byte-scan nominally hits them 16x/4x but those are false positives inside other encodings and were discarded), no FName callee 0x141135e50, no CPUID-detector shape in any sampled function.
- No `TAT.hpp` gameplay names provable in this slice (grep empty for all sampled literals); slice content is engine shader/material infrastructure.
- Large bodies (0x14287e580, 0x142852660, 0x142858150, 0x14293f980, 0x1428e2520, 0x14294d2e0) are head-verified only (`pd 30-110`) — candidates are Low confidence; deeper windows needed before naming.
- UTF-8 `strings.txt` was not relied on; all tabled strings come from r2 `pd`/`pdf` `.rdata` lea resolution inline.
- Aggregate E8-prefix counts (1,158 appenders by exact prologue prefix — reliable; 358 guard-call functions — indicative only) are byte-scan aggregates, not per-function r2 verification; only the 35 tabled rows claim individual verification.
