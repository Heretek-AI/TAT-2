# R2 agent_028 — slice 0x141f428f5–0x142060547 (0x11db52 bytes, 20 aa-seeds)

Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`

Slice header (SLICES.md, authoritative): `agent_028 | 0x141f428f5 | 0x142060547 | 20 aa-seeds`.
Prior knowledge read: INDEX.md coordinator-verified section, `R2_ANCHORS.md`, SLICES.md;
grep of `agent_*.md` found **no** prior shard covering VAs in this slice (hits only incidental
mentions of 0x142xxxxxx callees). Reused anchors cited inline by agent id where seen.

## Census (`.pdata`-primary, coordinator method)

- `.pdata` parse (section VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12-byte
  begin/end/unwind records): **6,383 nonzero begins** in slice → after merging chained
  chunks (`prev.end == begin`): **3,458 merged functions** (2,925 chained-extra records, 45.8% —
  same inflation phenomenon as agent_018).
- Merged size histogram: ≤32: 27 · 33–64: 1,162 · 65–128: 422 · 129–256: 594 ·
  257–512: 691 · 513–1024: 363 · 1025–4096: 188 · >4096: 11. The mass of 33–64-byte
  functions is the UE registration-stub pattern (see below).
- `aflj.json` seeds ∩ slice = **20/20 covered**: all are libsamplerate exports
  `src_*` at 0x141f732e0–0x141f73ec0 (listed in table/notes). Only **8** of the 20 are
  `.pdata` starts; **12 are leaf functions with no `.pdata` entry at all**
  (`src_error`, `src_float_to_int_array`, `src_float_to_short_array`, `src_get_channels`,
  `src_get_description`, `src_get_name`, `src_get_version`, `src_int_to_float_array`,
  `src_is_valid_ratio`, `src_set_ratio`, `src_short_to_float_array`, `src_strerror`) —
  MSVC omits unwind info for them. `.pdata` alone would miss them; aflj is the evidence.
- Lea-string scan (REX `8d` rip-relative, UTF-8 + UTF-16LE resolved VA→fileoff via
  sections.txt): **695 of 3,458 merged functions** carry ≥1 readable string.
  32 functions were `af`+`pd`/`pdf`-verified in r2 (table) — rest aggregate-counted only.
- **Straddlers:** IN: `0x141f420f0–0x141f42901` (2,065 B, begin < lo < end) is owned by
  agent_027 (its slice hi = our lo) — handed off, **not** tabled here. OUT: none —
  last merged function `0x142060370–0x14206047c` ends before hi; next `.pdata` begin is
  `0x142060570` (agent_029).

## Slice map (VA → content, from lea strings + r2)

- `0x141f42910–~0x141f6cxxx`: **DataflowCore plugin** — per-node registration triplets
  (55 B lazy-singleton accessor / 39 B name getter / 452 B name-compare, merged) for every
  `FDataflowMath*Node`, `FDataflowVector*Node`, etc., plus two mega-registration functions
  (`0x141f64170`, `0x141f65a60`) that inline-register all scalar-math / vector nodes.
- `~0x141f6cd60–0x141f73xxx`: PropertyPath testbed structs, then **libsamplerate** (`src_*`).
- `0x141f75b90–0x141f8xxxx`: SignalProcessing / AudioMixer / AudioFFT factories, CVar-ish
  audio config (`AudioSampleRate` …).
- `0x141f902a0–0x141fb7xxx`: AudioExtensions (Soundfield/Spatialization plugin bases,
  mostly 167 B `/Script/AudioExtensions` class-registration accessors + pure-virtual stubs),
  TypedElementFramework (`TypedElement*Column` 55 B stubs, `STedsWidget`, SelectionSet
  asserts), AudioLink (`UAudioLinkSettingsAbstract`).
- `0x141fb8c80–0x141fdxxxx`: UDPPing/Icmp command, FastXml/XmlParser, JsonUtilities
  (`JsonObjectConverter` mega-function), Messaging (`FMessageBus.%s.Router`).
- `0x141fe7fd0`: **AssetRegistry console-command registrar** (CVar singleton cluster, below).
- `0x142009750–0x142057470`: **AssetRegistry** core (premade-registry load, discovery/cache,
  `FAssetRegistryState::Save`, scan filters).
- `0x1420594f0–0x142059e58`: Trace/EngineService 55 B name stubs (`EngineServicePing`, …).
- `0x14205ab70–0x14206047c`: **PacketHandler** (ReliabilityHandlerComponent,
  `UHandlerComponentFactory::CreateComponentInstance` pure-virtual stub, profile config).

| addr | size | evidence (r2 `af`+`pd` unless noted) | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x141f42910 | 1028 | `.pdata` merged (7 chunks); prologue `mov r11,rsp; push rbp/rsi; lea rbp,[r11-0x18]; sub rsp,0x108`; cookie `[0x149345ec0]`; walks `[rdx+0x158/0x15c/0x170/0x208]`, `[r8+0x70]`; **no readable lea string** | — | UNKNOWN proc (first full function in slice; predecessor is agent_027 straddler) | boundary: high / identity: none |
| 0x141f43110 | 55 | lazy singleton `[0x1494d2e88]`; `call 0x141f45cc0`, `call 0x1413572c0` @0x141f43136; stores result to singleton | `EDataflowMathConstantsEnum` | EDataflowMathConstantsEnum lazy registration accessor | high (string) / medium (exact role) |
| 0x141f43150 | 55 | same shape; singleton `[0x1494d32d8]`; `call 0x141357390` | `DataflowMathInverseSquareRootNode` | FDataflowMathInverseSquareRootNode class accessor | high (string) / medium (role) |
| 0x141f431c0 | 452 | merged (af chunk1 = 208); `lea rdx,"FDataflowMathInverseSquareRootNode"` @0x141f431e7 → `call 0x1411285c0` (agent_019 lookup anchor); wide-string compare loop `movzx word [rax]` | `FDataflowMathInverseSquareRootNode`; `DataflowMathInverseSquareRootNode` ×2 | FDataflowMathInverseSquareRootNode name-match helper (repeats as 55/39/452 triplet per Dataflow node) | medium-high |
| 0x141f43520 | 174 | lazy singleton `[0x1494d3450]`; builds FStruct allocation params on stack; lea `/Script/DataflowCore`, `Editor` | `DataflowSettings`; `/Script/DataflowCore`; `Editor` | UDataflowSettings class-registration accessor | high (string) / medium (class) |
| 0x141f64170 | 6379 | mega-function: `lea rdx,"FDataflowMathAbsNode"` @0x141f64189 → `call 0x1411285c0`; `call 0x141357390`; singleton `[0x1494d3368]`; then **sequentially inlines the same registration block for Add, Ceil, Constant, Cube, Divide, Exp, Floor, Frac, InverseSquareRoot, Log, LogX, Maximum, Minimum …** (lea strings throughout) | `FDataflowMathAbsNode`, `Math\|Scalar`, `Abs`, … (all scalar math nodes) | DataflowCore scalar-math node registration block (NOT an Abs evaluator) | high |
| 0x141f65a60 | 5765 | twin mega-function: `lea rdx,"FDataflowVectorMakeVec2Node"` @0x141f65a79 → `call 0x1411285c0`; `call 0x141357390`; singleton `[0x1494d3140]`; inlines MakeVec3/4, BreakVector, Add/SubtractVector, Dot/CrossProduct, Length, Normalize … | `FDataflowVectorMakeVec2Node`, `Math\|Vectors`, … | DataflowCore vector-node registration block | high |
| 0x141f6d450 | 167 | lazy singleton `[0x1494d3888]`; UClass-accessor stack shape identical to 0x141f43520 | `PropertyPathTestObject`; `/Script/PropertyPath`; `Engine` | UPropertyPathTestObject class-registration accessor (testbed) | high (string) / medium |
| 0x141f732e0 | 178 | aflj sym + r2 `af` confirms size 178; null-arg guards | — | `src_callback_new` (libsamplerate, exported symbol) | high |
| 0x141f733a0 | 759 | aflj sym + r2; `[rcx+0x18]` state checks, error code 0x12 paths | — | `src_callback_read` (libsamplerate) | high |
| 0x141f739f0 | 521 | aflj sym + r2; alloc `ecx=0x68` via `call 0x14100c060` @0x141f73a33; error `*arg3=1/0xb` | — | `src_new` (libsamplerate) | high |
| 0x141f73c00 | 347 | aflj sym + r2; `[rcx+0x28/0x30]` null checks, returns 2/3/0x12 error codes | — | `src_process` (libsamplerate) | high |
| 0x141f73ec0 | 226* | aflj sym + r2 switch (24 cases, table @0x141f73fa4); **no `.pdata` entry** (*aflj size) | `No error.` / `Malloc failed.` / `SRC_STATE pointer is NULL.` / `SRC ratio outside [1/256, 256] range.` … | `src_strerror` (libsamplerate) | high |
| 0x141f90e00 | 599 | ctor-like: vtable stores `[rcx]`, `[rcx+8]`, `[rcx+0x10]`; lea @0x141f90fda | `AudioMixerRenderThread(%d)` | AudioMixer render-thread object ctor/helper | medium |
| 0x141f91560 | 450 | defaults `dword [rcx]=0xbb80` (48000), `[rcx+4]=0x400`, `[rcx+8]=2`; key lookup vs global `[0x1493aa300]` via `call 0x1410ac140` | `AudioSampleRate`; `AudioCallbackBufferFrameSize`; `AudioNumBuffersToEnqueue`; `AudioMaxChannels`; `AudioNumSourceWorkers` | Audio config defaults / CVar-backed settings init | medium-high |
| 0x141f97dc0 | 42 | pure-virtual stub shape: `call 0x1410b0fb0`, `xor eax,eax; ret` | `USoundfieldEncodingSettingsBase::GetDefaultSettings`; `ISoundfieldFormat.h` | USoundfieldEncodingSettingsBase::GetDefaultSettings (pure-virtual stub) | high |
| 0x141f9b030 | 1205 | big frame `sub rsp,0x278`, cookie; `__FILE__` assert string | `…\TypedElementFramework\Private\Elements\Interfaces\TypedElementDataStorageUiInterface.cpp`; `STedsWidget` | TypedElement data-storage UI widget construct (STedsWidget) | medium-high |
| 0x141fae780 | 625 | refcount `lock inc dword [rax+0xc]` handle check; assert strings | `InSelectionSet is in a invalid state.`; `InElementHandle is not a valid handle.` | TypedElement selection-set validity check | medium |
| 0x141fb8c80 | 478 | command-handler shape: two `call 0x1410efad0` key checks (`Icmp`, `Ping`) | `Icmp`; `Ping`; `127.0.0.1`; `StackSize`; `WINDOWS` | ICMP/Ping console command handler (AudioLink-adjacent ping cmd) | medium |
| 0x141fbc3e0 | 401 | `[rcx+0x20]`/`[rcx+0xbc]` state fields, `call 0x141131ed0` | `UDPPing` | UDPPing worker/helper | medium |
| 0x141fc1770 | 968 | (af chunk 656; `.pdata` merged 968) char-scan loop over `[rdx]` buffer | `<!DOCTYPE`; `<?xml`; `OpenCloseTagsNotMatched`; `FastXml` | FastXml tokenizer/parser core | high (string) / medium (exact fn) |
| 0x141fc7660 | 16162 | mega-function: `lea rbp,[rsp-0x18a8]; mov eax,0x19a8; call 0x146e757c0` (`_chkstk`, agent_019 anchor); cookie | `JsonObjectConverter`; `FailImportEnumFromString`; `Unable to import enum {0} from string value {1}…`; … (one FailImport* block per property type: Numeric/Array/Map/Set/Struct/DateTime/Text/…) | FJsonObjectConverter::ImportJsonValueToProperty (whole import dispatcher) | high |
| 0x141fcfa00 | 324 | alloc `ecx=0x70` via `call 0x14512d210`; vtable store `[rbx]` | `FMessageBus.%s.Router` | FMessageBus router object ctor | medium-high |
| 0x141fe7fd0 | 3442 | **CVar registrar**: `mov rcx,[0x14937e3d0]` @0x141fe80bc (singleton, agents 011/012); `call 0x140fdae60` lazy-init @0x141fe80c8; register via `call [rax+0x98]`; `call 0x140fa3100` post-register @0x141fe80f6. Repeats per command | `AssetRegistry.GetByName`; `.GetByPath`; `.GetByClass`; `.GetByTag`; `.GetDependencies`; `.GetReferencers`; `AssetRegistry.Debug.FindInvalidUAssets`; `.ScanPath`; `.DumpAllocatedSize`; `.DumpState` (+ `CommandText_*` help strings) | AssetRegistry console-command/CVar registration block | high |
| 0x14200a7f0 | 1039 | cookie; tag-scope pair `call 0x140fa3c50` / `call 0x140fa3930` | `LoadPremadeAssetRegistry`; `Loading premade asset registry`; `LoadPremadeAssetRegistry_Main/_Plugins`; `AssetRegistry.bin` | LoadPremadeAssetRegistry (FAssetRegistryImpl) | high |
| 0x1420145f0 | 1580 | `EnterCriticalSection` on `[rcx+0x30]` @0x142014630; parallel-cache write | `ParallelFor Task`; `.bin`; `CachedAssetRegistryDiscovery.bin`; `AssetRegistryCache` | AssetRegistry discovery-cache save/write | medium-high |
| 0x14201e5d0 | 15175 | merged (af chunk1 = 3584); `[rbx+0x718]` state; `ParallelFor Task` ×2 lea | `ParallelFor Task`; `AssetDataGatherReadAssetFile` | FAssetDataGatherer asset-file gather (parallel) | medium |
| 0x142051530 | 4012 | cookie; `call 0x140fa3c50` scope with own name | `FAssetRegistryState::Save` (+ `FileName` ×5 in body) | FAssetRegistryState::Save | high |
| 0x1420594f0 | 55 | lazy singleton `[0x1494d5aa0]`; `call 0x141357390`; template for the whole 0x1420594f0–0x142059e58 stub run (EngineServicePing/Pong/Auth*/ExecuteCommand/Terminate + TraceControl* names) | `EngineServicePing` | Trace/EngineService message-name accessor stub | high (string) / medium (role) |
| 0x14205bd50 | 1502 | (af mis-merges a 23,895 B try-block across neighbors — `.pdata` 1502 trusted, `pd` used) cookie, `__FILE__` asserts | `ReliabilityHandlerComponent`; `_Singleton`; `Handler added during runtime.`; `PacketHandler.cpp` | FPacketHandler reliability-handler registration | medium-high |
| 0x14205c870 | 58 | pure-virtual stub: `call 0x1410b0fb0`, zeroes `[rbx]`,`[rbx+8]`, returns rbx | `UHandlerComponentFactory::CreateComponentInstance`; `Pure virtual not implemented (%s)`; `HandlerComponentFactory.h` | UHandlerComponentFactory::CreateComponentInstance (pure-virtual stub) | high |
| 0x142060370 | 268 | last function in slice: `inc dword [rcx+0x14]`; loop `shl rdi,4` over `[rbx]` entries; **no lea string** | — | UNKNOWN (PacketHandler-adjacent entry-list walk) | low |

Aggregate (not individually r2-verified; lea-string-attributed, from the 695-function scan —
each is a `.pdata`-merged start): the Dataflow 55/39/452 triplet repeats for
InverseSquareRoot, Negate, Abs, Floor, Ceil, Round, Trunc, Frac, Pow, LogX, Log, Exp, Sign,
OneMinus, Constant, Sin, Cos, Tan, ArcSin/ArcCos/ArcTan/ArcTan2, DegToRad, RadToDeg,
MakeVec2/3 (0x141f43110–0x141f48xxx …); 167 B `/Script/<Pkg>` UClass accessors dominate
0x141f92a40–0x141f93fd0 (`AudioExtensions`), 0x141fa… (`TypedElementRuntime`), and the
Trace stubs at 0x1420594f0–0x142059e58; `FAssetRegistryImpl::CachePathsFromState`
@0x1420186c0; `TAsync %d` twins @0x14202c570/0x14202cd30 (both 1,974 B).

## Shared knowledge (reuse freely)

- **libsamplerate cluster** `0x141f732e0–0x141f73ec0`: the only 20 aflj seeds in this slice,
  all exported `src_*` symbols (r2 sym names = evidence). 12/20 have **no `.pdata` entry** —
  `.pdata`-only censuses undercount leaf exports here; cross-check aflj ∩ slice always.
- **CVar cluster continues here** (agents 011/012 anchors re-verified live): whole-slice
  byte scan found singleton `[0x14937e3d0]` loaded **42×**, lazy-init `0x140fdae60` called
  **21×**, post-register `0x140fa3100` called **10×**, concentrated in the single
  3,442 B registrar `0x141fe7fd0` (AssetRegistry console commands). New detail for 011/012:
  the register call there is vcall **`[rax+0x98]`** (wording/name = rdx string), not the
  `+0x10/+0x18/+0x38/+0x40` value getters listed in INDEX.
- **`0x1411285c0`** (agent_019: style/FName-key lookup `(out, keyRDX, 1)`) is called
  **492×** in this slice (byte scan of `e8` rel32) — e.g. @0x141f431f6, @0x141f64194,
  @0x141f65a84. It is the universal UE name-intern helper for registration code here.
- **Registration helper pair** `0x141357390` / `0x1413572c0`: called by every 55 B
  Dataflow/Trace lazy accessor (with a per-stub singleton global in 0x1494d2xxx/0x1494d5xxx);
  names unproven — do not rename without evidence.
- **Pure-virtual assert stub shape**: `lea r9,<fn-name>; mov edx,<line>; lea r8,"Pure virtual
  not implemented (%s)"; lea rcx,<__FILE__>; call 0x1410b0fb0; xor eax,eax; ret` — seen at
  0x141f97dc0 (42 B) and 0x14205c870 (58 B). `0x1410b0fb0` is a reusable anchor for this idiom.
- **Cookie** `[0x149345ec0]` and **`_chkstk` `0x146e757c0`** (11 calls in slice) pervasive
  (019 anchors). Shared epilogue tail `0x146e75dac` called 19× (INDEX/011 anchor).
- No `0xe8` calls to FName callee `0x141135e50` or ctor `0x141137140` (INDEX/R2_ANCHORS)
  were found in this slice (byte scan, 0 hits) — registration here goes through
  `0x1411285c0` instead. CPUID-detector shape (004/005/008): not seen in this slice.

## Honest negatives

- **No gameplay (`TAT.hpp`) names provable**: grep of
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` for `DataflowMathInverseSquareRootNode`,
  `PacketHandler`, `FAssetRegistry`, `src_new`, `FastXml` = **0 hits**. This slice is
  Engine plugins (DataflowCore, AudioExtensions/Mixer, TypedElementFramework, JsonUtilities,
  AssetRegistry, PacketHandler) + bundled libsamplerate — unnamed is the honest default,
  per INDEX wave-1 conclusion. Candidate names above rest on lea strings / exported
  symbols only.
- `0x141f42910` (first function) and `0x142060370` (last) have **no readable lea string**
  and no proven identity — left UNKNOWN, not guessed.
- Only 32 of 3,458 merged functions were individually r2-verified; 695 are
  lea-string-attributed (aggregate list above) and the remaining ~2,760 are
  census-counted only. Registration-triplet roles (55/39/452 B) are inferred from the
  verified exemplars, not per-function pdf.
- r2 `af` chunk sizes disagree with `.pdata` merged sizes on chained mega-functions
  (0x141f431c0: af 208 vs merged 452; 0x14201e5d0: af 3,584 vs merged 15,175;
  0x14205bd50: af mis-merged try-block 23,895 vs merged 1,502) — `.pdata` merged
  sizes are tabled; `pd` was used where `af` mis-analyzed.
- String scan covers REX `8d` lea only; strings referenced via `mov reg, imm64` or
  data-pointer tables (e.g. in `src_strerror`-style switches) are not attributed by it.
