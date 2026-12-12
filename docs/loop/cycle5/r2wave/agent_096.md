# agent_096 — slice 0x146b2aeb8..0x146c48b0a (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method (INDEX wave-1 update): `.pdata` enumerate (section VA 0x149713000, fileoff
0x936d200, 12B records), merge chained chunks splitting on prev-byte 0xcc/0xc3,
r2 `af`+`pdf`/`pd` verify (no Ghidra, no `aaa`, read-only). Size column = split-merged
size unless marked `*` = not a `.pdata` begin (export thunk / seed-only) or true
blind span noted in evidence.

## Census

- `aa` seeds in slice (aflj.json ∩ slice): **106**
- `.pdata` nonzero begins in slice: **5,165** (+1 straddle-in record = 5,166 touched)
- Blind-merged (prev.end==begin): **2,380**
- **cc/c3-split merged: 2,738** (356 prev=0xc3, 2 prev=0xcc splits) — upper bound:
  most c3 splits here are cold/continuation chunks of the preceding function
  (see negatives), so true entry count is nearer blind-merge + true c3 entries.
- Size histogram (split-merged): <32B ×134, 32–99 ×526, 100–299 ×978,
  300–999 ×861, ≥1000 ×239. Top exact sizes: 43B×27, 52B×21, 95B×19, 122B×19, 124B×18.
- Seeds that are `.pdata` begins: 65/106. **41 seeds are NOT `.pdata` begins** —
  frameless Ak* export thunks (jmp/call-through-global or short dispatchers);
  aflj sizes for overlapping exports are bogus (e.g. MixChannel 237595) — ignored.
- Straddle-in (agent_095 owns): `0x146b2ae9a` (98B, ends 0x146b2aefc). Its 21B
  chunk at `0x146b2aefc` (epilogue, `mov eax,0x34; ret`) is a continuation, not a function.
- Straddle-out (**hand to agent_097**): `0x146c48620` (4104B split-merged, ends
  0x146c49628): cookie `[0x149345ec0]`, switch on `[rsi+0x40]<=0x10` via jump table
  at base+0x6c495e4, calls 0x146c57ef0. Begins in-slice; tabled only as handoff.

## Family identification (evidence-backed)

Slice core is **Wwise/AK statically-linked audio middleware**, not UE gameplay:
AkMixer (0x146b326d0–0x146b3xxxx), AkTls (0x146b58170), MemoryMgr/StreamMgr
(0x146b7bfb0–0x146b80xxx), MusicEngine (0x146b89250), SpatialAudio
(0x146ba1840–0x146ba77b0), WriteBytesCount tail (0x146c13d40). Names below rest on
r2 export symbols in aflj.json + in-body calls to those named exports — self-evident
in `pd` output. `grep AkMixer|MemoryMgr|StreamMgr|AkRamp tools/ue4ss/output/CXXHeaderDump/TAT.hpp`
→ no hits (only unrelated `ATATSpatialAudioVolume` UE wrapper, elsewhere); no
`TAT.hpp` gameplay name is provable here. No string `lea` refs in any sampled head
(all targets are code pointers / AK globals); ASCII strings.txt therefore adds nothing.

## Verified table (r2 af/pd heads)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x146b2af20 | 212 | binary search over `[rcx]` array stride 24 (`lea rcx,[rax+rax*2]`), key word at +0x10 vs dl/[rsp+0x19]; out byte `[r14]=0/1`, returns elem ptr | — | 24B-entry map/array lower-bound helper | med (shape) |
| 0x146b2b000 | 847 | float kernel over two matrices `[rdx]`/`[r8]` (+0..0x28), xmm6–15 saves; `memset` (0x146b2b2af) then `call 0x146b32230` | — | unnamed AK transform/interp float kernel | low |
| 0x146b2b350 | 383 (3ch) | comiss xmm3/xmm6 vs 0 and 1.0f `[0x146fdc0d0]`; alloc-size rounding ((n+7)&~7)*m, memset-like 0x146e8289e, `call 0x146e763a3` | — | unnamed clamped float helper | low |
| 0x146b2bb00 | 761 | gate `[rcx+0xc8]`; calls 0x146b04e70 (prev slice) + in-slice 0x146b2ce90; sets `[rcx+0x50/54]=1.0f` on sub-object | — | unnamed AK-internal helper | low |
| 0x146b32690 | 56 | null-check rcx/rdx, vcall `[rax]` (edx=0) then `[rax+0x10]`; returns 1 | — | AkAudioBuffer-ish vtable assign (slot0/+0x10) | low-med |
| 0x146b326d0 | *14 | export thunk (no .pdata): `test r9b; jne 0x146b63940; jmp 0x146b63a90` | — | `AkMixer::ApplyGain` dispatch thunk | **high** (export sym) |
| 0x146b326e0 | *~160 | export (no .pdata): channel-config switch `[rcx+8]>>12` (sub 3/1/0x60b/0x30 → ecx=0x28/0x1e/0x14/0xa), same for `[rdx+8]` | — | `AkMixer::ApplyGainAndInterleave` | **high** (export sym) |
| 0x146b32780 | 245 | fills pair table at `[0x1496fdf18]` with (0x146b668a0,0x146b66b50)×25; sets fn ptrs [0x1496fdf10]=0x146b63880, [fdf18]=0x146b63940, [fdf70]=0x146b637e0, [fdf78]=0x146b63720, [fdfd0]=0x146b63050…; `[0x1496fe0a0]=0` | — | AkMixer SIMD-variant dispatch-table init | **high** (shape) |
| 0x146b32880 | *~25 | export thunk: `mov r8d,[0x1496fe0a0]; test; je 0x146b32896 jmp 0x146b63d90; cmp 1; je 0x146b6c850` | — | `AkMixer::MixChannel` tier-dispatch thunk | **high** |
| 0x146b328e0 | 1232 | `call 0x146e757c0` (__chkstk, INDEX anchor) with alloca size from `[rcx+8]` channel byte; punpcklqdq coeff broadcasts | — | `AkMixer::ProcessBiquadFilter` | **high** |
| 0x146b32e10 | 1662 | same __chkstk alloca shape, paired-coeff broadcasts (xmm5–8 from stack args) | — | `AkMixer::ProcessPairedBiquadFilter` | **high** |
| 0x146b3a580 | 454 | sets [0x1496fe0b0]=0x146b6ec20,[0b8]=0x146b6eda0,[0c0]=0x146b6efb0; `AkRuntimeEnvironmentMgr::Instance()` + vcall `[rcx+8]` edx=0x80 → if true swap to 0x146b722e0/72450/726e0; also [0c8/d0/d8]=0x146b75630, [0e0]=0x146b6f3b0,[0e8]=0x146b6f750,[0f0]=0x146b6fba0 | — | AkMixer second dispatch-table init (runtime-env gated) | med-high |
| 0x146b3df60 | 79 (+29c) | `[rcx]=edx,[rcx+4]=r8d`; size=((edx*r8d+31)>>5)<<2; `MemoryMgr::Malloc(ecx=5)`; memset-like 0x146e8289e; fail returns 0x34 | — | 2D-buffer alloc+zero helper | med (shape) |
| 0x146b410e0 | 34 | `mov edx,2; mov r8d,0x10; call 0x146b76100(rcx); return rcx` | — | lock-free-push wrapper (n=2,node=0x10) | med |
| 0x146b58170 | *71 | export (no .pdata): scan 4 dwords @[0x14933fbe8], `lock cmpxchg` with 0x80000000|0x80|idx; -1 on exhaustion | — | `AkTlsAllocateSlot` | **high** |
| 0x146b581f0 | *~70 | export: gs:[0x58] + TLS idx `[0x149711fd8]`; key array +0xf58, value array +0xf68, slot `ecx&0x7f` | — | `AkTlsGetValue` | **high** |
| 0x146b58240 | *~80 | export: same TLS shape, writes key/value arrays (0xf58/0xf68) | — | `AkTlsSetValue` | **high** |
| 0x146b76100 | 145 | Treiber push: `xchg [rcx],rax` + `lock cmpxchg [rbx],rcx` loop with `or rdx,1` mark; nodes from `MemoryMgr::Malloc` | — | lock-free stack push-N helper | med-high (shape) |
| 0x146b7bfb0 | *7 | export thunk: `jmp qword [0x1496fe1d8]` | — | `AK::MemoryMgr::Free` fn-ptr thunk | **high** |
| 0x146b7bfc0 | *13 | seed-only: `mov byte [0x1496fe368],1; mov eax,1; ret` | — | MemoryMgr initialized-setter (between Free/IsInitialized exports) | med |
| 0x146b7bfd0 | *8 | export: `movzx eax, byte [0x1496fe368]; ret` | — | `AK::MemoryMgr::IsInitialized` | **high** |
| 0x146b7bfe0 | *10 | export thunks: `mov rax,[0x1496fe1c0]; jmp rax` (Malign); siblings Malloc→[1b8], Realloc→[1c8], ReallocAligned→[1d0] at 0x146b7bff0/c000/c010 | — | MemoryMgr fn-ptr thunk cluster | **high** |
| 0x146b7c020 | 45 | if `[0x1496fe368]`: memset-like 0x146e8289e(rcx=0x1496fe1a0,edx=0,r8=0x1c8), clear byte | — | MemoryMgr fn-table clear (tail-called by Term) | med-high |
| 0x146b7c210 | 233 | zeros AkMemSettings fields; calls 0x146b7e740 ×4 on `[rcx+0x50]` stride 0x48; `[+0x54]=0x200000,[+0x60]=0x800000`; calls 0x146b7d640, 0x146b7cbe0* | — | `AK::MemoryMgr::GetDefaultSettings` | **high** |
| 0x146b7c300 | 904 | IsInitialized guard (ret 1 if set); copies settings→globals [0x1496fe360/310/320/324]; installs fn ptrs: lea 0x140f814e0→[0x1496fe1a0/a8/b0], 0x146b7c0b0→[1b8], 0x146b7c080→[1c0], 0x146b7c110→[1c8], 0x146b7c0e0→[1d0] | — | `AK::MemoryMgr::Init` | **high** |
| 0x146b7c6a0 | 107 | calls 0x146b7dcc0, 0x146b7d1f0; walks globals [0x14933fca8/b0/b8/c0] calling 0x146b7f7f0; clears [0x149702370]; tail `jmp 0x146b7c020` | — | `AK::MemoryMgr::Term` | **high** |
| 0x146b7ccc0 | 280 | copies xmmword `[rcx]`→`[0x1497023d0]`; append loop over array [0x149702380/388/38c] (grow via 0x146b7cc00) | — | unnamed array-append (StreamMgr-adjacent globals) | low |
| 0x146b7d660 | 339 | stride-0x68 records from base 0x1497023e0 (`imul rbx,rdx,0x68`), copies xmmword to `[rbx+0x50/60]` | — | unnamed record-table builder | low |
| 0x146b7e740 | *102 | seed-only default-fill: `[rcx]=1,[+4]=0,[+0x38]=lea 0x146b7de90,[+0x40]=lea 0x146b7e6f0`, sizes 0x4000/0x200000/0x800000…; ret | — | default-settings entry init (called by GetDefaultSettings) | med-high |
| 0x146b7e7e0 | 785 (3ch) | `CreateSemaphoreW(0,0,0x7fffffff,0)` import → `[rbx+0x19c0]`; xchg `[rbx+0x19b8]=-1`; copies settings xmmwords from rdx to `[rbx+0x19d0..]`; memset 0x2000 first | — | MemoryMgr pool/semaphore init (unnamed) | low-med |
| 0x146b7f9a0 | 149 (+21c) | guard `m_pStreamMgr [0x149702490]`; append {fn,cookie} stride16 to array [0x1497024b0/b8/bc] (grow 0x146b80760); ret AKRESULT 1/2 | — | `AK::StreamMgr::AddLanguageChangeObserver` | **high** |
| 0x146b7faf0 | 101 (+cl) | MemoryMgr::IsInitialized guard (ret 0); `Malloc(ecx=7,edx=0x18)`; vptr `[rax]=lea 0x148adcbe0`; store `[0x149702490]` | — | `AK::StreamMgr::Create` | **high** |
| 0x146b7fd00 | 373 | scans device array [0x1497024a0/a8/ac] for free slot (out=-1 default), grow via 0x146b805b0, appends | — | `AK::StreamMgr::CreateDevice` | **high** |
| 0x146b801c0 | *14 | export thunk: `mov edx,ecx; mov rcx,[m_pStreamMgr]; jmp 0x146b80020` | — | `AK::StreamMgr::DestroyDevice` tail-thunk | **high** |
| 0x146b801d0 | 71 | iterates device array [0x1497024a0] count [a8], non-null → `call 0x146b82370` | — | `AK::StreamMgr::FlushAllCaches` | **high** |
| 0x146b80430 | *8 | export: `lea rax,[0x1497024c0]; ret` | — | `AK::StreamMgr::GetCurrentLanguage` | **high** |
| 0x146b80440 | *67 | export defaults: `[+8]=0x200000,[+0xc]=0x1000,[+0x14]=0x4000,[+0x20]=0x20000,[+0x24]=0x43be0000,[+0x28]=8,[+0x30]=-1` | — | `AK::StreamMgr::GetDefaultDeviceSettings` | **high** |
| 0x146b80830 | 97 | gate byte `[0x14933fcf0]` (else ret 0x6d); iterates devices, vcall `[rax+8]`; ret 1 | — | `AK::StreamMgr::PerformIO` | **high** |
| 0x146b80bd0 | 19 (+221c) | wcslen loop; reject len≥0x20 and trailing `/`/`\`; copies wide name to `[0x1497024c0]` | — | `AK::StreamMgr::SetCurrentLanguage` | **high** |
| 0x146b89250 | 296 (+51c,+10c) | stores settings float `[rcx]`→[0x149702508] (default 1.0f); `Malloc(0,0x60)`→[0x149702570/568], 4-node list build; `RegisterGlobalCallback(0x146b89a60,edx=0x10,[rsp]=0x321,r9b=8)` | — | `AK::MusicEngine::Init` | **high** |
| 0x146b8a370 | 42 | `UnregisterGlobalCallback(0x146b89a60,edx=0x10)`, tail-jmp `UnregisterGlobalCallback(0x146b89210)` | — | `AK::MusicEngine::Term` | **high** |
| 0x146ba0d60 | *~544 | seed-only: zero-fill large struct fields `[rcx+4]=0x10`, qwords +0x10..+0x140 zeroed; called by SpatialAudio::Init on obj+0xd8 | — | SpatialAudio sub-object zero-init (unnamed) | med (shape) |
| 0x146ba1840 | 121 | SoundEngine::IsInitialized guard (ret 0x66); enqueue via 0x146aa8d80 on `[0x1496fd030]` (type 0x70+idx), `[rax+4]=4,[+8]=-1,[+0x58]=arg1,[+0x60]=arg2`, `lock dec [reg+0xb4]`, ret 1 | — | `AK::SpatialAudio::ClearImageSources` | **high** |
| 0x146ba1970 | 447 (5ch) | gated by `[0x1497025f0]`; finds id in stride-0x20 array @[[0x1496fd030]+0xc0] count [+0xc8], memmove-remove (0x146e82898), dec count | — | SpatialAudio remove-from-array helper (unnamed) | med |
| 0x146ba3480 | 120 | `[0x1497025f0]` singleton: `or byte [+0x2dc],cl`; if [+0x2e8] enabled walk 0x146a904d0 list; id≠-1 → `call 0x146aa9490([0x1496fda10])` | — | SpatialAudio flag/dirty helper (called by ResetStochasticEngine) | med (shape) |
| 0x146ba4440 | 29 (+1712c) | true span 0x146ba4440–0x146ba4b0d; SoundEngine guard ret 0x66; `Malloc(ecx=9,edx=0x2f8)`; ctors 0x146bd0b20 + 0x146ba0d60(+0xd8); `[+0x2e0]=-1,[+0x2e8]=1`; store `[0x1497025f0]`; copy settings→[0x14933fcf8..] | — | `AK::SpatialAudio::Init` | **high** |
| 0x146ba4db0 | 796 (3ch) | SoundEngine guard; `CAkRegistryMgr::GetObj([0x1496fcff8],id)`, walk `[rax+0x40]+0x30` | — | `AK::SpatialAudio::QueryDiffractionPaths` | **high** |
| 0x146ba5360 | 207 | guard; singleton [0x1497025f0] enabled-byte/list walk, `GetObj` lookup `[rax+0x48]` | — | `AK::SpatialAudio::QueryWetDiffraction` | **high** |
| 0x146ba5430 | 95 | guard ret 0x66; enqueue 0x146aa8d80 type 0x38+(ax+8), `[rax+8]=id`, dec `[+0xb4]`, ret 1 | — | `AK::SpatialAudio::RegisterListener` | **high** |
| 0x146ba5490 | 232 | finds arg in stride-0x20 array `[rcx+0xc0/+0xc8]` (`cmp [rax],edi`), returns `[rax+8]` or null | — | SpatialAudio internal find-by-id (unnamed) | med (shape) |
| 0x146ba58e0 | 95 | same 95B enqueue shape, type imm 0x11, `[rax+8]=id` | — | `AK::SpatialAudio::RemovePortal` (family exemplar) | **high** |
| 0x146ba5a20 | 160 | guard; walks list @[0x149702610] chain [+0x10], writes xmm {1,3,7} to `[rax+0xc0/0xd0]`; calls 0x146ba3480(2), 0x146bd8490 | — | `AK::SpatialAudio::ResetStochasticEngine` | **high** |
| 0x146ba63b0 | 339 (+cl) | guard; validates params `[rdi+0x18/20/28]` finite (mask 0x7fffffffffffffff vs 0x7ff0…), len² `comiss [0x146fdc0c8]` and 1.1f (0x3f8ccccd) | — | `AK::SpatialAudio::SetGeometryInstance` | **high** |
| 0x146ba77b0 | 803 (5ch) | double (AkVector64) delta→dist²→`sqrtpd`; loop over point array `[rcx+0x30]` stride 24 vs `[rcx+0x138]` count | — | SpatialAudio internal nearest-point/distance (unnamed) | low-med |
| 0x146bd0b20 | *116 | seed-only zero-init: qwords [rcx+0..0xc8], `[+0xd4]=0`, return rcx; called by SpatialAudio::Init | — | 0xd8-byte struct zero-init ctor-sibling (unnamed) | med (shape) |
| 0x146bd6350 | *51 | seed-only: bucket = arg % `[rcx+0x20]`, chain @[[rcx+0x18]+idx*8] via [+0x78], key `[rax+0x70]==arg` | — | SpatialAudio registry hash-find (unnamed) | med (shape) |
| 0x146bd6cc0 | 358 | `Malloc(ecx=9,edx=0xb8)`; `[rax+8]=[rax+0x38]=lea 0x148adfb00` (vptr-like), zero fields, `[+0x88/90/98]=0x7fefffffffffffff`, `[+0xa0]=0xffefffffffffffff`, byte `[+0x80]=0x10` | — | unnamed AK ctor (vtable 0x148adfb00 class) | low-med |
| 0x146bd8490 | 216 | walks ptr array `[rcx+0x18/+0x20]`; writes xmm {1,3,7} to `[rdx+0x928/938]` and `[0x9d8/9e8]` | — | stochastic-reset helper (callee of ResetStochasticEngine) | med (shape) |
| 0x146c13d40 | *8 | export: `mov dword [rcx+8],0; ret` (no .pdata) | — | `AK::WriteBytesCount::Clear` (virtual) | **high** |
| 0x146c13d50 | 171 | if `[rcx+0xda]`/`[rcx+0xb8]`: `MemoryMgr::Free(ecx=5,[rcx+0xb8])`, clears [+0xb8/c0/da]; `[rcx+0xd8]=word arg`; calls 0x146c14530(rcx+0x18) | — | WriteBytesCount sibling method (unnamed) | low-med |
| 0x146c48620 | 4104 | **HANDOFF to agent_097** (see census): cookie [0x149345ec0], switch `[rsi+0x40]<=0x10` jump-table, call 0x146c57ef0 | — | unnamed large dispatcher (straddler-out) | — |

## Shared knowledge (reuse freely)

- **AkMixer tier dispatch**: global dword `[0x1496fe0a0]` (init 0x146b32780 sets 0).
  Export thunks test it: 0→scalar impl in 0x146b63xxx, 1→0x146b6c8xx variant
  (MixChannel 0x146b32880, MixNinN 0x146b328a0, MixOneInN 0x146b328c0 — same shape).
  ApplyGain thunk branches on r9b bool directly (0x146b63940 / 0x146b63a90).
  Table-init 0x146b32780 fills `[0x1496fdf10..0x1496fe030]` fn-ptr slots;
  second init 0x146b3a580 fills `[0x1496fe0b0..0x1496fe0f0]`, swapping 3 slots when
  `AkRuntimeEnvironmentMgr::Instance()` vcall `[rcx+8]`(edx=0x80) returns true.
- **MemoryMgr fn-ptr table** (globals, stride 8, base 0x1496fe1a0): slots set in
  Init 0x146b7c300 — [1b8]=Malloc impl 0x146b7c0b0, [1c0]=Malign 0x146b7c080,
  [1c8]=Realloc 0x146b7c110, [1d0]=ReallocAligned 0x146b7c0e0, [1d8]=Free target.
  Export thunks are 10B `mov rax,[slot]; jmp rax` (Free is `jmp [0x1496fe1d8]`).
  Initialized byte `[0x1496fe368]` (setter 0x146b7bfc0, getter 0x146b7bfd0).
  Pool-id `ecx` idiom at call sites: 9=SpatialAudio, 7=StreamMgr Create, 5=buffer/free.
  Clear routine 0x146b7c020 memset(last 0x1c8 of table) — tail-jmp target of Term.
- **StreamMgr globals**: singleton `[0x149702490]` (=`m_pStreamMgr`), device ptr array
  `[0x1497024a0]` + count `[0x1497024a8]` + cap `[0x1497024ac]`, language-observer array
  `[0x1497024b0]` + `[0x1497024b8]`/`[0x1497024bc]` (stride 16 {fn,cookie}), language
  wide buffer `[0x1497024c0]` (max 0x20 wchars, trailing slash rejected).
  Vptr for StreamMgr object @0x148adcbe0 (set in Create 0x146b7faf0).
- **SpatialAudio**: SoundEngine-not-initialized → return **0x66** (102) in every
  public wrapper sampled. Singleton `[0x1497025f0]` (alloc 0x2f8 via Malloc ecx=9),
  fields +0x2d0/+0x2d8/+0x2dc(flags)/+0x2e0(default id=-1)/+0x2e8(enabled=1);
  init settings copied to `[0x14933fcf8..0x14933fd28]`. Most Set*/Remove*/Register*
  wrappers (95B family) are a pure enqueue: guard → `call 0x141076120` →
  `0x146aa8d80([0x1496fd030], type=0x38+(ax+8) variant, …)` → fill `[rax+4]` type-subid,
  `[rax+8]` id, `lock dec [reg+0xb4]`, ret 1. Type immediates distinguish siblings
  (RegisterListener 0x38+…, RemovePortal 0x11, ClearImageSources 0x70+…).
  Registry access via `[0x1496fcff8]` `CAkRegistryMgr::GetObj`.
- **AkTls** (custom, not INDEX TLS 0xfa4): slot table `[0x14933fbe8]` (4 dwords),
  TLS index `[0x149711fd8]`, `gs:[0x58]` base, key array offset **0xf58**, value
  array **0xf68**, slot = id&0x7f, in-use flag 0x80000000, generation bias +0x80.
- **{1,3,7} stochastic constant**: ResetStochasticEngine (0x146ba5a20) and helper
  0x146bd8490 both materialise qwords {1,3,7} as xmm and store to list nodes
  (+0xc0/+0xd0 resp. +0x928/+0x938/+0x9d8/+0x9e8).
- INDEX anchors reused: __chkstk `0x146e757c0` (ProcessBiquadFilter/Paired);
  security cookie `[0x149345ec0]` (straddler 0x146c48620). Not seen in sampled
  heads: CVar singleton [0x14937e3d0], FName 0x141135e50, shared tail 0x146e75dac,
  fn-quintet, TLS 0xfa4, 47B/174B families — this slice is AK middleware, no UE registrars.
- memset-like `0x146e8289e` (rcx=dst,edx=0,r8=len) and memmove-like `0x146e82898`
  are the AK-local CRT substitutes used throughout (r2 leaves them unnamed).

## Honest negatives

- **c3-split caution, proven in-slice**: split-merged sizes truncate real functions
  whose hot continuation follows a `ret` chunk: Init_SpatialAudio `0x146ba4440`
  (29B chunk + 1712B continuation at 0x146ba445d, prev-byte 0xc3), SetCurrentLanguage
  `0x146b80bd0` (19B + 221B), Init_MusicEngine `0x146b89250` (296B + 51B + 10B).
  Blind-merge spans are the true functions; the 2,738 split count overcounts by
  roughly the 356 c3 splits. Do not table c3-prev chunk begins (e.g. 0x146b2aefc,
  0x146ba445d) as functions.
- Early region 0x146b2aeb8–0x146b32690 (float kernels, binary search) and the
  bc/bd/c1–c4 unnamed bodies: head-only evidence, no strings, candidates are
  descriptive/low — interiors not claimed. `0x146bc0000` decodes mid-function
  (`int1` first byte): not an entry, left untabled.
- No gameplay/UE names provable; TAT.hpp has no AK symbols. AK names above come
  from binary export symbols + in-body named calls only.
- aflj seed sizes for the overlapping Ak* exports are unreliable (some span
  hundreds of KB across neighbours); sizes here are pd/.pdata-derived.
- Vptr-like lea targets (0x148adcbe0 StreamMgr, 0x148adfb00 @0x146bd6cc0) are
  .rdata addresses — class names for the latter not verified, left unnamed.
