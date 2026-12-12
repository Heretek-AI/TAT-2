# R2 wave — agent_013 shard

- Binary (READ-ONLY): `"/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"`
- Slice (authoritative, SLICES.md): `0x140e84028 .. 0x140fa1c7a` (1.17 MB of `.text`, 9,420 `.pdata` entries)
- aflj seeds in slice: 5/5 covered. Candidates added: 20 `af`+`pdf`/`pd` rows below (of ~40 budget); rest of slice is two template families (counts in Shared knowledge).
- Method notes: slice start `0x140e84028` is mid-function (first `.pdata` entry `0x140e84040`); tail entries in `.data` have no prologue (continues at `0x140f8ac60` seed). r2 `pdf` fails ("Linear size differs… use pdr") on functions whose last block is a tail-jmp to the shared epilogue block `0x146e75dac` — used linear `pd` there. Strings are UTF-16LE in `.rdata` (VA→file-off via sections.txt: `.rdata` paddr `0x6fa1400` ↔ `0x146fa2000`); plain `grep` on strings.txt misses them.
- No other `agent_*.md` shards existed at start (glob empty); R2_ANCHORS.md anchors do not intersect this slice.

## Seed thunks (aflj ∩ slice)

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x140f814e0 | 3 | `ret 0`; symbol `AK::MemoryMgr::VerifyMemoryArenaIntegrity` | — | `AK::MemoryMgr::VerifyMemoryArenaIntegrity` stub | high (symbol) |
| 0x140f815c0 | 3 | `xor eax,eax; ret`; symbol `AK::SoundEngine::UnregisterResourceMonitorCallback` | — | `AK::SoundEngine::UnregisterResourceMonitorCallback` stub | high (symbol) |
| 0x140f815e0 | 3 | `xor al,al; ret`; symbol `AK::WriteBytesCount::Reserve(int)` | — | `AK::WriteBytesCount::Reserve` stub | high (symbol) |
| 0x140f8ac60 | 6 | `mov eax,0x10; ret` (import-thunk page, `recv` IAT slot) | — | generic IAT thunk | high |
| 0x140f8bdb0 | 6 | `mov eax,0x40; ret` | — | generic IAT thunk | high |

## Prologue/.pdata candidates

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x140e84040 | 270 | `sub rsp,0x38`; CVAR-register pattern; stores to `[0x149613690/8]` | `sg.EffectsQuality.NumLevels` (+desc `Number of settings quality levels in sg.EffectsQuality…`) | `FAutoConsoleVariableRef<int>` global ctor for `sg.EffectsQuality.NumLevels` | high |
| 0x140e84150 | 270 | same pattern; result ID stored `[0x149613b88/90]` | `r.TemporalAA.Upsampling` (+desc `Whether to do primary screen percentage with temporal AA or not`) | CVAR ctor `r.TemporalAA.Upsampling` | high |
| 0x140e84260 | 267 | same family (267 B) | (off-register; template) | CVAR ctor (template sibling) | medium |
| 0x140e84590 | 251 | same family; fan-out refs `0x140fc0c00/0c70/0b90` | `r.ForceAllCoresForShaderCompiling` (+desc `When set to 1, it will ignore INI settings…`) | CVAR ctor `r.ForceAllCoresForShaderCompiling` | high |
| 0x140e86c60 | 55* | `sub rsp,0x48; call 0x140fa3930; lea rdx,[0x146fdc948]; call 0x140fe…`; `.pdata` size 55 = spill-key frame only, real body continues past `0x140e86c96` (79 B sibling frame at `0x140e88500` is the same ctor shape) | `r.OverrideShaderDebugDir` (+desc `Override output location of shader debug files…`) | CVAR-string ctor `r.OverrideShaderDebugDir` | medium-high |
| 0x140e88500 | 79 | `mov [rsp+8],rbx; push rdi; sub rsp,0x20; call 0x142bad5c0; [rax+8]/[rax+0xc]` append via `0x140f99390`; jmp `0x146e75dac` | refs `.data 0x149228938`, `0x146f64ef0` (no string) | statics-array append helper (constructor-registration sibling) | medium |
| 0x140e88550 | 79 | identical shape to 0x140e88500 (`call 0x142bad5c0`, append, jmp epilogue) | refs `.data 0x1492287f8`, `0x146f64f00` | statics-array append helper | medium |
| 0x140e885a0 | 79 | identical shape to 0x140e88500/550 | refs `.data 0x149228948`, `0x146f64f10` | statics-array append helper | medium |
| 0x140e88cf0 | 54 | `sub rsp,0x48; xor eax,eax; lea rcx,[0x147037430]; mov r8d,1; call 0x14135fcb0; ret` | `/Script/Engine` (+`.rdata` ptr `0x147a2ae48`) | `UClass` reflection-registration stub (`/Script/Engine` package) | high |
| 0x140e88d70 | 39 | `sub rsp,0x28; lea rdx,[0x1478360d0]; lea rcx,[0x149615cc8]; call 0x140fa3b10; lea rcx,[0x146f65480]; jmp 0x146e75dac` | `_GEN_VARIABLE` | `FString` global-init stub (`_GEN_VARIABLE`) | high |
| 0x140e8d5d0 | 62 | same 62 B shape (`call 0x14135fcb0`, r8d=1, stack arg 3) | `/Script/Engine` | reflection-registration stub (62 B variant) | high |
| 0x140e98de0 | 88 | `lea rax,[0x1470060a8]`; `movabs rdx,0x8000000000000000; or rax,rdx`; `call 0x141135e50`; `call 0x143db2850` | `Engine` (len 6 → `mov edx,6`) | `FName` package-name ctor for `Engine` | high |
| 0x140ecefe0 | 178 | `call 0x140fa3b10`; `call 0x141128720`; `call 0x1411285c0` ×2; `call 0x1431d0c90`; jmp `0x146e75dac` | `GameplayCue`, `GameplayAbilities` (×2) | `FGameplayTag` node-init / tag-registration helper | medium |
| 0x140eadbb0 | 1681 | `sub rsp,0x1a0`; cookie `[0x149345ec0]`; repeat `ecx=0x20; call 0x140fa9f10` alloc pair; vtable stamps `[0x146fdb068]`/`[0x146fdb0d0]` | none in first 40 insns | large object-graph init (paired-helper ctor) | medium-low |
| 0x140edae70 | 1256 | `lea rbp,[rax-0x128]; sub rsp,0x220`; saves xmm6–xmm8; loads float constants `[0x149172e44..0x14917319c]` into stack table | none | float-table builder (math init) | low |
| 0x140f29550 | 6544 | `push rbp; lea rbp,[rsp-0x1060]; mov eax,0x1160; call 0x146e757c0; sub rsp,rax`; fills 0x1160 stack table with short lang-code strings | `aar,aa,abk,ab,afr,af,aka,ak,amh,am,ara,ar,arg`… (.rdata `0x1482ec9e8`+) | language/locale table init (IETF 2–3-letter codes) | medium |
| 0x140f846b0 | 572 | zero-init of `[rcx+0x00..0xf8]`; `lea rbx,[rcx+0x12dc]`; `call 0x140f83e50`; `InitializeCriticalSection` ×2 + `SetCriticalSectionSpinCount 0xfa0` | none | large struct ctor initializing 2 critical sections | medium |
| 0x140f928e0 | 13191 | `mov [rsp+0x20],r9 … push rbx/rbp/rsi/rdi/r12–r15; sub rsp,0x148`; `malloc(0x10030)` | none (imports only) | giant buffer/decode routine (malloc 64 KiB+0x30) — identity unresolved | low |
| 0x140f8ac80 | 383 | `lea rdi,[rcx+0xa0500]`; `and ecx,0x3ff; shl rcx,7`; lock cmpxchg loop; `call 0x140f8bb80`; fields `+0xa0550`, `+0x2008` | none | hash-table slot allocator (1024 buckets) | medium |
| 0x140f99390 | 149 | `movsxd rbx,[rcx+8]`; grows `[rcx+0xc]` (×1.125+0x10); `call 0x14100e230`; `0x7fffffff` cap; `call 0x140fb3880` | none | `TArray` grow-reserve helper (called by CVAR ctors above) | high |
| 0x140fa3b10 | 143 | `cmp word [rdx],ax` scan; `call 0x140fb4bc0` on len>0; appends `[rcx+8]/[rcx+0xc]`; `call 0x140fd0940` copy | `_GEN_VARIABLE` caller | `FString` assign-from-wide-string helper | high |
| 0x140fa3930 | 470 | ASCII twin of 0x140fa3b10 (`cmp byte [rdx],bpl`, `and edi,4` fast path) | — | `FString` assign-from-ANSICHAR helper | high |

## Shared knowledge (reuse by other agents)

- **Slice composition** (from `.pdata`, 9,420 entries): dominant families are (a) **CVAR ctors** 251/267/270/272 B starting at `0x140e84040` (593×251 B + 126×270 B + 151×267 B + 32×272 B) — pattern: guard `mov rcx,[0x14937e3d0]; call 0x140fdae60`, `lea r9`=desc, `lea rdx`=cvar name, `call [rax+0x18/0x38]`; desc/name strings are **UTF-16LE** (check `data[off-2]`, or r2's `lea` comment) — plain strings.txt grep misses them; (b) **reflection stubs** 54 B (UT `0x148c30188`, 2,938×, `0x140e88cf0..0x140f80000`) and 39 B (UT `0x148c2f424`, 1,244×) — `/Script/Engine` package stubs calling `0x14135fcb0`, plus 62/67/71 B siblings; (c) tail `0x140f8xxxx–0x140faxxxx` = `.data` chunk (no unwind prologues; giant hand-optimized routines, e.g. 0x140f928e0 malloc `0x10030`).
- **Shared epilogue**: most template functions end `jmp 0x146e75dac` (in agent_010/011 territory) — `pdf` errors on these; use `pd` bounded by `.pdata` end VA.
- **Spill-key frames**: some `.pdata` entries are 21/39/47/55 B fragments of a longer function (e.g. `0x140e86c60` 55 B vs real 79 B siblings) — `af`/`pdf` under-reports; cross-check with next entry's start.
- **Helpers reusable across slices**: CVAR-string-wide assign `0x140fa3b10` (143 B)/ASCII `0x140fa3930` (470 B); TArray grow `0x140f99390` (149 B); alloc `0x14100e230`; hash-slot alloc `0x140f8ac80` (383 B) used by `0x140f9a840`/`0x140f9da50`.
- **Tail TU shape** (`0x140f9xxxx`): functions share `gs:[0x58]` TLS + `[0x149711fd8]` index + `0x8080808080808081` magic (SSE byte-scan) — consistent with a string/hash library TU; do not name without a string anchor.

## Honest negatives / unverified

- **No nameable TAT gameplay function found in this slice.** `grep tools/ue4ss/output/CXXHeaderDump/TAT.hpp` for `GameplayCue/GameplayAbilities/TemporalAA/EffectsQuality/OverrideShaderDebugDir/ForceAllCores/_GEN_VARIABLE` returned only unrelated `FGameplayTag` fields — no function-class match. CVAR/reflection names above are string-anchored, not class-confirmed.
- Tail giants (`0x140f928e0` 13,191 B, `0x140f8d16a` 11,734 B, `0x140f9008c` 10,219 B, `0x140f9e345` 1,463 B mid-entry at `pd`-entry point) — only first ~45 insns read; identities **not verified**, no candidate names claimed.
- `0x140f81770`, `0x140f8799e`, `0x140f89302`, `0x140f9e345`, `0x140f9ae28` `.pdata` entries begin mid-instruction-stream under linear `pd` (no prologue at entry) — likely chained `UNW_FLAG_CHAININFO`/split entries; treated as negatives, excluded from table.
- `pdf` failed on `0x140e84040`, `0x140e84150`, `0x140e84260`, `0x140e88d70` (tail-jmp epilogue) — evidence taken from `pd` 40–55 insns + `.pdata` sizes instead; full-body disassembly not verified.
