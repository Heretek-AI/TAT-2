# R2 WAVE agent_030 — slice 0x14217e199–0x14229bdeb

- Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- Method: `.pdata` census via python `struct` (VA `0x149713000`, fileoff `0x936d200`,
  size `0x5d4c00`, 12-byte begin/end/unwind records), chained-chunk merge
  (`prev.end == begin`), then `af`+`pdf` / `pd 15–40` verification in r2 batches
  (`timeout 120 r2 -q -e scr.color=0 -c '…'`; never Ghidra, never `aaa`, never `-w`).
- Shared knowledge read first: `INDEX.md` (coordinator-verified wave-1 notes),
  `SLICES.md` row 030, `R2_ANCHORS.md`, existing `agent_*.md` shards.

## Census (this slice)

| metric | count |
|---|---|
| `.pdata` nonzero begins in slice (raw) | 4,741 |
| merged functions beginning in slice | 3,421 |
| chained chunks merged away | 1,320 |
| `aflj.json` seeds in slice | 0 |
| size histogram (merged) | `<32`:14, `32–127`:356, `128–511`:2,741, `512–2047`:260, `≥2048`:50 |
| most common sizes | 166×1,494; 169×280; 116×149; 410×146; 328×138; 159×118; 296×115; 162×87 |
| largest | `0x1421c9cc0` 28,214 B; `0x14219a840` 18,259 B; `0x142210fd0` 13,351 B |
| straddler-in (owner = agent_029) | `0x14217e170–0x14217e20f` (159 B) — handed off below, not tabled |
| straddler-out (begins here, crosses hi) | 1: `0x14229ba80` (1,421 B, ends `0x14229c009` > hi `0x14229bdeb`) |

Character of the slice: dense renderer/shader registration machinery —
166 B shader-parameter appenders, 328 B shader-type statics, 410/296 B
thread-safe lazy statics, 116 B object factories, plus a minority of large
unnamed kernels. No gameplay names provable (see negatives).

## Tabled functions (28 rows, all r2-verified at head)

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x14217e210 | 166 | `movsxd rdi,[rdx+8]` count; appends 0x30-byte entry; grow-call `0x140fd5fa0` if `count+1 > [rdx+0xc]`; type dword `0x46` | `GlobalDistanceFieldPageAtlasTextureSampler@0x14731abe0`, `SamplerState@0x1473059e8` | global shader-parameter append stub | med-high (pattern) |
| 0x14217e4d0 | 175 | same appender shape, extra fields (`0x20`, word 4, qwords 4/6); type `0x33` | `GlobalVolumeTranslatedCenterAndExtent@0x14731a5b0`; lea `0x146fd9b80` (no pd string) | global shader-parameter append stub (variant) | med-high |
| 0x142185720 | 166 | appender shape; type `0x9b`, word 9 | `DistortionMSAATexture@0x14731ea50`, `Texture2DMS<float4>@0x14731e980` | global shader-parameter append stub | med-high |
| 0x14219fee0 | 33 | first of a 33 B run; `test dl,1`; if set `edx=0xc0; call 0x140faebf0`; returns rcx | — | conditional-release/dtor helper (0xc0 object) | low |
| 0x1421aa120 | 116 | `ecx=0xe0; call 0x14512d210` (alloc); init `0x142b15f30`; `call 0x1421b91a0`; finalize `0x142baa590` with `[rcx+0x28]`,`[rcx+0x6c]` | — | 0xe0-byte object factory (149×116 B family) | medium (pattern) |
| 0x1421b8e60 | 410 | TLS guard: ecx=`[0x149711fd8]`, `gs:[0x58]`, edx=`0xfa4`, cmp `[0x1494ef890]`; slow path calls `0x146e75e6c`/`0x146e75dac`/`0x146e75e00`; sorts 0x30-B entries; then `0x142ba57f0` | `FGPUSceneResourceParameters@0x1473249d0`, `Unknown@0x147005510` | lazy thread-safe GPUScene-parameter registrar | med-high |
| 0x1421c6070 | 328 | one-shot flag `[0x1494f2597]` bit2; fills global struct `0x1494f2530` with fn ptrs `0x141118070/0x141117e50/0x1411179e0/0x141117c90/0x141117d40/0x1420df620/0x140f815c0`; call `0x142b3bb40`, `0x14111a510` | `FPostProcessBenchmarkVS1@0x147328248`, `BASE@0x147305d58` | shader-type static registration | high |
| 0x1421c6310 | 328 | same shape as above; flag `[0x1494f2477]`, struct near `0x1494f2418`, same fn-ptr set | `FPostProcessBenchmarkVS0@0x1473281a0` | shader-type static registration (VS0 sibling) | high |
| 0x1421ebbe0 | 683 | TLS guard `[0x1494f8780]` (same `0x146e75e6c/dac/e00` slow path); arena grow `0x1410ed920` amt `0x1d0`, slot `+0x1c8`; stores lea `0x147338480` at `[rbx]`; appends to `[rbp+0x168]` via `0x1420e61c0`; register call `0x142ba57f0` | `FUploadParameters@0x1473338e8`, `Unknown` | lazy upload-parameter registrar/allocator | medium |
| 0x1421d9b00 | 166 | appender shape; type `0xc2`, word 5, size-field `0xc0` | `VisibilityTexture@0x147325220`, `Texture2D@0x1473059d0` | global shader-parameter append stub | med-high |
| 0x1421e26c0 | 166 | appender shape; type `0x160`, size-field `0xb0`, count-field 4 | `ViewProjToWorld@0x147329b40`; lea `0x146fd9b80` (no pd string) | global shader-parameter append stub | med-high |
| 0x142286900 | 166 | appender shape; type `0x38`, word `0x12`, size-field `0x130` | `RWVoxelsPerTileBuffer@0x147342bb0`, `RWStructuredBuffer<FVoxelDataPacked>@0x147342b60` | global shader-parameter append stub | med-high |
| 0x142216250 | 116 | 0xe0 alloc `0x14512d210` + init `0x142b15f30` + `0x142baa590`, middle callee differs (`0x1422223b0` vs `0x1421b91a0` at 0x1421aa120) | — | 0xe0-byte object factory (variant) | medium |
| 0x142221d30 | 410 | TLS guard `[0x1494f6560]`, fast ret lea `0x1494f64e0`, cleanup lea `0x146ef5c60` + `0x146e75dac/e00` | — (head 25 insns) | lazy thread-safe static registrar (410 family) | medium |
| 0x14221dc10 | 296 | TLS guard same idiom, guard `[0x1494faf78]`, ret `0x1494faed0`; body calls `0x142222890`, `0x142230d50` | — | lazy thread-safe static registrar (296 family) | medium |
| 0x142218f20 | 342 | stack cookie `[0x149345ec0]`; builds repeating byte/word/ dword template (`0x2010102`, `0x101`, `0x100`, nine `0x0f` bytes at 7-B stride) in 0xa0 frame | — | unnamed descriptor initializer | low |
| 0x1421966b0 | 150 | field-copy initializer: `[rsp+0x50/0x58]→[rcx+0x10/0x14]`, r9d→`[rcx+0xc]`, `[rdx+0x388]→[rcx+0x20]` | — | unnamed struct initializer | low |
| 0x1421b2560 | 254 | cookie `[0x149345ec0]`; `call 0x142b681c0`; work on `[rcx+0x88]`, `edx=0x90` | — | unnamed mid-size helper (head only) | low |
| 0x142256970 | 501 | prologue head verified (push rbp/r12–r15, sub 0x60); no lea/call in first 20 insns | — | unnamed (head only) | low |
| 0x142299f90 | 219 | zero/init store burst: `[rcx+0x28]=1`, rax→`[rcx+0x10/0x18/0x20/0x40/0x54/0xa0/…/0xf0]` | — | unnamed struct zero-initializer | low-med |
| 0x142253b60 | 21 | `sub rsp,0x28; call 0x14227e5e0; mov rcx,rax; jmp 0x14111bb80`; int3 pad after | — | thunk wrapper to `0x14111bb80` via `0x14227e5e0` | high (shape) |
| 0x14227c170 | 31 | `movzx edx,word[rcx]; call 0x142bb9ac0; byte[rsp+0x38] shr 1, and 1; ret` | — | bitfield accessor on word-keyed object | medium |
| 0x1421c9cc0 | 28214 | largest in slice; frame `0x2ce8` via `call 0x146e757c0`; saves xmm6–xmm15; cookie `[0x149345ec0]`; doubles `1.0@0x146fdc128`/`0.5@0x146fdc110`, float `1.0@0x146fdc0d0`; `lea r9,[r8+0x3648]`, ecx=6 | — (none in first 40) | unnamed large kernel | low |
| 0x14219a840 | 18259 | cookie; index-table walk `[rcx+8]`→`[rax+0x18]`/`+rdi*8`; calls `0x14384c2a0`, `0x14385d6b0`; shift-high-32 test | — (none in first 40) | unnamed large function | low |
| 0x142210fd0 | 13351 | cookie; SEH try ranges from r2; `xmm0=[0x1495a1068]`, `[0x1495a1078]`; `1<<cl` mask build | — (none in first 40) | unnamed large function | low |
| 0x1422771e0 | 9528 | cookie; frame `0x1248` via `0x146e757c0`; bulk register spill from `[rbp+0x1168…0x11c0]` | — (none in first 40) | unnamed large function | low |
| 0x14229ba80 | 1421 | STRADDLER-OUT (owner 030): head verified — cookie, `movd xmm6,[rax+0x26ec]`, xmm7 `[+0x26e8]`, xmm8 `[+0x26e4]` off `[rcx+8]` table; ends `0x14229c009` past slice hi | — | unnamed (head only; tail belongs to agent_031's range) | low |
| 0x14217e4d0-adjacent run note | — | 166 B appender pattern repeats at 0x14217e210…0x14217fcc0+ and throughout (1,494 instances); each differs only in the two lea strings + type/size dwords | many (see shared knowledge) | — | aggregate, not a row |

## Straddler handoff

- IN: `0x14217e170–0x14217e20f` (159 B) begins before slice lo `0x14217e199`;
  owner agent_029. Head verified here only to identify it: same 166-family
  appender shape, strings `GlobalDistanceFieldPageAtlasTexture@0x14731aab0` /
  `Texture3D@0x147305ae0`. Not tabled above (no duplicate row).
- OUT: `0x14229ba80` begins in-slice → tabled above; its tail past
  `0x14229bdeb` is agent_031's range for reference only.

## Shared knowledge (reusable anchors)

- **166 B shader-parameter appender idiom** (1,494 in-slice): prologue
  `mov [rsp+8],rbx; push rdi; sub rsp,0x50; movsxd rdi,dword[rdx+8]`;
  stores name-ptr and type-ptr strings, a type dword (e.g. `0x46`,
  `0x9b`, `0xc2`, `0x160`), size/stride fields; grow-call `0x140fd5fa0`;
  writes three `movups` slots at `[rax+rcx*8]` (rcx = 6·index). The appended
  record is 0x30 bytes. Variants 159/162/169/175 B add/remove a field.
  Strings seen: `GlobalDistanceFieldPageAtlasTextureSampler`, `SamplerState`,
  `GlobalVolumeTranslatedCenterAndExtent`, `DistortionMSAATexture`,
  `Texture2DMS<float4>`, `VisibilityTexture`, `Texture2D`, `ViewProjToWorld`,
  `RWVoxelsPerTileBuffer`, `RWStructuredBuffer<FVoxelDataPacked>`.
- **328 B shader-type static idiom** (138 in-slice): one-shot byte-flag test
  (`or al,2`), fills a global struct (~0xe0 B) with name string + fixed
  fn-ptr set `0x141118070, 0x141117e50, 0x1411179e0, 0x141117c90,
  0x141117d40` (FName pool helpers in the `0x14111xxxx` cluster — cf.
  INDEX FName callee `0x141135e50` family) plus one per-type fn.
  Instances: `FPostProcessBenchmarkVS1` @ `0x1421c6070`,
  `FPostProcessBenchmarkVS0` @ `0x1421c6310`.
- **Thread-safe lazy-static idiom** (410×146, 296×115, 683 @0x1421ebbe0):
  ecx = TLS idx `[0x149711fd8]`; `rax = gs:[0x58]`; edx=`0xfa4`;
  compare per-global guard dword; slow path calls `0x146e75e6c` (lock/init),
  cleanup tail `0x146e75dac` + `0x146e75e00` — same `0x146e75dac` tail INDEX
  lists for the CVar cluster, here reused as static-init cleanup. After
  init, several sort 0x30-B descriptor arrays then call `0x142ba57f0`.
  Per-instance guard globals: `0x1494ef890` (→ret `0x1494ef810`),
  `0x1494f6560` (→`0x1494f64e0`), `0x1494faf78` (→`0x1494faed0`),
  `0x1494f8780` (→struct `0x1494f8700`).
- **116 B factory idiom** (149 in-slice): alloc `0xe0` via `0x14512d210`,
  init via `0x142b15f30`, mid-call varies (`0x1421b91a0`, `0x1422223b0`, …),
  finalize via `0x142baa590(rsi, rsi, r8d=[arg+0x6c], r9=[arg+0x28], byte=1)`.
- **Stack cookie** `[0x149345ec0]` xor'd with rsp in all large/cooked
  functions sampled; large frames allocate via `call 0x146e757c0` (`__chkstk`).
- **Grow helper** `0x140fd5fa0(rcx=arraydesc, edx=index)` shared by the
  166-appender and by `0x1421ebbe0`-style appends (there via `0x1420e61c0`
  for the pointer-array variant).

## Honest negatives

- 0 `aflj` seeds in slice; nothing covered from the seed list.
- No candidate name was provable against `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`:
  grepping that header for `GlobalDistanceFieldPageAtlasTextureSampler`,
  `FPostProcessBenchmarkVS1`, `FGPUSceneResourceParameters`,
  `FUploadParameters` returned no hits. All candidate labels above are
  pattern labels, not claimed symbol names.
- lea `0x146fd9b80` (second string in `0x14217e4d0` / `0x1421e26c0`) shows
  no string in r2 `pd`/`ps` (raw bytes are zero then wide `1.1.1.0`-like at
  +8); left unnamed rather than guessed.
- The four largest functions (≥9.5 KB) show no strings/calls of interest in
  the first 40 instructions; tabled as unnamed with head evidence only.
- Sizes are merged-function sizes (chained `.pdata` chunks combined);
  raw chunk count (4,741) would inflate the census ~1.4× if unmerged.
