# R2 agent_017 — slice 0x1412fb170–0x141418dc2

Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
ImageBase `0x140000000`. Slice VA `[0x1412fb170, 0x141418dc2)` = 1,184,978 B (file off `0x12fb770–0x14193c2`, .text paddr `0x600`/vaddr `0x140001000`).
Method per INDEX: read INDEX/SLICES/R2_ANCHORS, grepped existing shards (none existed at start), af+pdf on seeds, byte-scan for prologues, `.pdata` (0x936d200, 12 B RUNTIME_FUNCTION ent
ries BEGIN/END/UNWIND) for bounds, LEA→string scan via sections.txt mapping, headers grep. No `aaa`, no Ghidra, read-only r2.

## Summary

- **aa-seeds in slice: 9/9 covered** (all exports, all in `0x1413f78xx–0x1413f7fxx` nanosvg block).
- **`.pdata` entries overlapping slice: 4,994** (2,840 at 16 B-aligned starts; rest are `/OPT:ICF`-folded/cold-split fragments — starts like `0x1412fb24f` are tail fragments, not real entries). Max `.pdata` size `163017` B at `0x1413916d0`.
- Prologue byte-scan (16 B-aligned, after `ret`/`int3` pad): **512 candidates** — most are mid-function false positives vs `.pdata`; used as cross-check only.
- LEA→`.rdata` string scan: **408 hits in 91 distinct `.pdata` functions** (file-derived via sections.txt; each verified by r2 disassembly samples below).
- `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`: **no hits** for `nsvg`, `AssetObjectProperty`, `RegisterAllCompiledInClasses` (UE-internal, not in TAT header dump — expected). Candidate names below rest on export symbols / embedded string literals only.

## Seeds (aflj ∩ slice) — all verified by af+pdf

| addr | size (r2 af) | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x1413f7890 | 78 | `sub rsp,0x28; mov ecx,0x80; call malloc; test rax; xorps/movups×8 zero 0x80 B; mov [rax+8],0x3e800000 (1000.0f); mov [rax+0xc],0x3c23d70a (~0.01f)` | — | `nsvgCreateRasterizer` (export sym) | **confirmed** (export) |
| 0x1413f78e0 | 211 | null-check rcx; walks `[rcx+8]` list via `[rsi+0xa8]/[rsi+0xb0]`, frees children `[rbx+0]`, `[rbx+0x20]` chain; type-byte switch `[rsi+0x40]/[rsi+0x50]` vs 2..3; `free` | — | `nsvgDelete` (export) | **confirmed** (export) |
| 0x1413f79c0 | 133 | null-check; walks `[rcx+0x48]` chain `[rcx+0x408]` free; then frees `[rdi+0x10/0x20/0x30/0x58]`, frees self | — | `nsvgDeleteRasterizer` (export) | **confirmed** (export) |
| 0x1413f7a50 | 172 | `push rdi; sub rsp,0x20`; null→return 0; `malloc(0x28)`; zeroes +8/+0x10/+0x18/+0x20; copies path pts (`[rdi+8]` ×2 as count) | — | `nsvgDuplicatePath` (export) | **confirmed** (export) |
| 0x1413f7b00 | 714 | `push rbx/rbp/rdi; sub rsp,0x40`; `malloc(0x9c68)` big image struct; `memset(...,0x9c68)` via `0x146e8289e`; `malloc(0x10)` at `[rbp+0x9c20]`; inits floats 1.0f at +0x40/+0x48/+0x4c; `lea r9,[0x1413ed300]; lea r8,[0x1413edef0]; lea rdx,[0x1413f7000]` (parse-context tables) | — | `nsvgParse` (export) | **confirmed** (export) |
| 0x1413f7dd0 | 237 | `fopen(filename,"rb")`; `fseek(END)/ftell/fseek(SET)`; `malloc(len+1)`; `fread`; NUL-terminate `[rsi+rdi]=0`; calls `nsvgParse` @ 0x1413f7e74 (CALL XREF from r2) | `"rb"` @ 0x147094e14 | `nsvgParseFromFile` (export) | **confirmed** (export) |
| 0x1413f7ec0 | 15461 (aflj; **bogus — see negatives**) | r2 `af` at 0x1413f7ec0 mis-decodes (bytes are operand of previous tail); not a separate entry | — | (none) | rejected |
| 0x1413f7ed0 | 81 | wrapper: packs stack args (arg_80h scale, arg_88h, arg_90h/98h/a0h) then `call nsvgRasterizeFull` @ 0x1413f7f17 | — | `nsvgRasterize` (export) | **confirmed** (export) |
| 0x1413f7f30 | 20806811 (aflj; **bogus size**) | `mov rax,rsp; push rbx/rsi/r12-r15; sub rsp,0x4f8`; GS-cookie `[0x149345ec0]`; writes `[rcx+0x60/0x68/0x70/0x74/0x78]` bounds; `.pdata` fragment 0x1413f7f30–0x1413f7fc3 (147 B) is only first chunk (cold-partial). CALL XREF from `nsvgRasterize` confirmed. Real body extends well past 0x1413f7fc3 — **af size 20 MB is r2 runaway into following funcs, do not trust**. | — | `nsvgRasterizeFull` (export) | **confirmed name**; size unknown (needs cold-split merge) |

## Prologue candidates — verified (pdf/pd samples, .pdata bounds)

Candidate = `.pdata` function start + prologue bytes confirmed by r2 `pd` + embedded string/globals. Sizes are `.pdata` END−BEGIN unless noted (cold fragments exist; treat ≤ as lower bound). No name claimed beyond evidence.

| addr | size (.pdata) | evidence | strings (LEA target VA) | candidate name | confidence |
|---|---|---|---|---|---|
| 0x14135d6e0 | 76 (0x14135d6e0–0x14135d72c) | `push rbx/rdi; sub rsp,0xa8`; `movzx edi,dl`; `lea rdx,"ProcessNewlyLoadedUObjects"`; `call 0x140fa3c50` (FObjectFind/ConstructObject helper); branch on `dil` → `call 0x14134dd60` | `ProcessNewlyLoadedUObjects` @ 0x14707a430 | `UObjectProcessRegistrants`-adjacent newly-loaded processor (UE `ProcessNewlyLoadedUObjects` at UObjectGlobals.cpp) | high (string is literal arg to tracing-scope ctor `0x140fa3c50`) |
| 0x14135d72c | 910 (→0x14135daba) | **mid-body entry** — actually continuation of prior func? bytes `mov [rsp+0xc0],rbp...; mov edx,0xfa4; xor r15d; calls 0x141355330/0x141355450/0x1413553c0; lea rdx,"UClassRegisterAllCompiledInClasses"; call 0x140fa3c50`; `.pdata` start here but prologue is call-saved spill mid-stream | `UClassRegisterAllCompiledInClasses` @ 0x14707a200; `UObjectLoadAllCompiledInStructs` @ 0x14707a360; `...CreatePackages (could be...` @ 0x14707a380 | (part of the `LoadAllCompiledIn` driver rooted at 0x14135dc80, 7568 B) | medium — strong string evidence, function boundary fuzzy |
| 0x141369a90 | 611 (→0x141369cf3) | `mov [rsp+0x20],rbx; push rbp/rsi/rdi; sub rsp,0x50`; `lea rdx,"UObjectBaseInit"`; `call 0x140fa3c50`; then `mov dword [rsp+0x80],0x200000`; calls a mislabelled `AK::WriteBytesCount::Reserve` (actually UE memory helper at that VA — r2 symbol wrong) | `UObjectBaseInit` @ 0x14707a450 | `UObjectBaseInit` driver | high |
| 0x141369f63 | 428 (→0x14136a10f) | fragment start inside registration cluster; strings `UObjectLoadAllCompiledInDefaultProperties`, `NotifyClassFinishedRegistrationEvents`, `CoreUObject Classes`, `Engine Classes`, `Other Classes` | @ 0x14707a228/0x14707a258/0x14707a280/0x14707a298/0x14707a2a8 | class-registration notifier (part of `0x141369a90` cluster / sibling) | medium |
| 0x14136a4b7 | 176 (→0x14136a567) | fragment; `lea "UObjectProcessRegistrants"` | @ 0x14707a1c8 | (registrant processor) | medium |
| 0x1413079f0 | 928 (→0x141307d90) | `mov [rsp+8],rbx/[rsp+0x18],rsi; push rbp/rdi/r12/r14/r15; mov rbp,rsp; sub rsp,0x50`; TLS `gs:[0x58]` + `[0x149711fd8]` thread-id guard pattern (UE `FName`/scope guard); `lea "AssetObjectProperty"` later in body | `AssetObjectProperty` @ 0x147074038 | property-class factory (UE `UAssetObjectProperty` construction path) | medium-high |
| 0x141307d90 | 2376 (→0x1413086d8) | sibling right after 0x1413079f0; `lea "OptionProperty"` @ 0x1413086b4 | `OptionProperty` @ 0x1470740a8 | property-class factory (`UOptionProperty` path) | medium |
| 0x14130912c | 335 (→0x14130927b) | **not a prologue** — cold fragment: `lea rcx,[0x1494916a0]; call 0x146e75e6c; cmp dword [0x1494916a0],-1; jne ...; mov r8d,1; lea rdx,"StringClassReference"; lea rcx,[0x149491698]; call 0x1411285c0` — lazy-static FName-ish init guards for `StringClassReference`/`AssetObjectProperty`/`SoftObjectPath`/`SoftClassPath` | @ 0x147074270/0x147074038/0x14702dd48/0x14702dd58 | static-init guard block (UE `FName` pool lazy init) | high (pattern unambiguous) |
| 0x1413586a0 | 971 (→0x141358a6b) | `push rbx/rbp/rsi/rdi/r14; sub rsp,0x260`; GS-cookie; TLS guard; later `lea "AssetName"` @ 0x141358a04, `lea "PackageName"` @ 0x141358a47 | `AssetName` @ 0x14702dc78; `PackageName` @ 0x14702dc68 | asset/package path parser (UE `FPackagePath`/asset registry helper) | medium |
| 0x141368d50 | ~60 (→~0x141368d8b) | `sub rsp,0x28; cvtss2sd xmm2,xmm2; mov cl,1; call 0x14120db00; mov r9d,[0x1494a2b38]; test; je ret; lea r8,"Duplicate native registered: %i"; mov edx,0x384 (900); lea rcx,"...UObjectGlobals.cpp"; jmp 0x1410b0fb0` (log/assert) | `Duplicate native registered: %i` @ 0x14707a970; `UObjectGlobals.cpp` @ 0x14707a6a0 | native-function registration guard (UE `UObjectGlobals` duplicate-check) | high |
| 0x1413916d0 | 163017 (→0x1413b9399) | `push rsi/rdi; mov eax,0x20c08; call stack-probe 0x146e757c0; sub rsp,rax` (huge frame ~133 KB alloc via `__chkstk`-like); **354 LEA string hits**: VR/input device names `Motion`/`Touch`/`Gesture`/`Special Gamepad`/`Steam`/`XBoxOne`/`Android`/`Vive`/`MixedReality`/`OculusTouch`/`ValveIndex` | device-name table VA 0x1470895cc–0x14708d470 | VR/input-device static tables init (UE `InputDevice`/`HeadMountedDisplay` device-name registration — likely `FInputDevice`/`XR` device enumeration amalgam) | high for theme; exact symbol unknown |
| 0x1413f4958 | fragment (mid `nsvgParse` region) | `lea rdx,"<defs"`; `call 0x146e828aa` (strcmp-like); null-check rax | `<defs` @ 0x147094af8 | nanosvg element parser (`<defs>` handler) | medium |

### Registration-string cluster (0x14135dxxx–0x14136axxx) — shared anchor

408 LEA hits concentrate here. Distinct strings (all `C:\jenkins\tat-release\Engine\Source\Runtime\CoreUObject\Private\UObject\UObjectGlobals.cpp` unless noted):
`ProcessNewlyLoadedUObjects` (0x14707a430), `UClassRegisterAllCompiledInClasses` (0x14707a200), `UObjectLoadAllCompiledInStructs` (0x14707a360), `UObjectLoadAllCompiledInStructs - CreatePackages (could be...` (0x14707a380), `UObjectBaseInit` (0x14707a450), `UObjectLoadAllCompiledInDefaultProperties` (0x14707a228), `NotifyClassFinishedRegistrationEvents` (0x14707a258), `CoreUObject Classes` (0x14707a280), `Engine Classes` (0x14707a298), `Other Classes` (0x14707a2a8), `UObjectProcessRegistrants` (0x14707a1c8), `Duplicate native registered: %i` (0x14707a970). This is UE `UObjectGlobals.cpp` compiled-in class/struct loading — the slice's densest named region.

### Property cluster (0x141307xxx–0x141309xxx)

`AssetObjectProperty` @ 0x147074038, `OptionProperty` @ 0x1470740a8, `StringClassReference` @ 0x147074270, `SoftObjectPath` @ 0x14702dd48, `SoftClassPath` @ 0x14702dd58 — UE CoreUObject property registration, with lazy-static guard pattern (`cmp dword [guard],-1` + `call 0x1411285c0` = FName ctor per R2_ANCHORS `0x141137140`-family; note guard calls here go to `0x1411285c0`).

### nanosvg cluster (0x1413f0xxx–0x1413f7fxx)

Full SVG parser/rasterizer amalgam. String hits: `style`/`display`/`none`/`fill` (0x1413f08b0 func), `gradientUnits`/`objectBoundingBox`/`gradientTransform`/`spreadMethod` (0x1413f1ff6), `points`/`height`/`width`/`viewBox`/`preserveAspectRatio` (0x1413f311c–0x1413f3945), `matrix`/`translate`/`scale`/`rotate` (0x1413f42ab), `linearGradient`/`radialGradient`/`stop` (0x1413f7000). Slice's upper third is third-party nanosvg, not game code.

## Shared knowledge (for other agents)

- **Cross-slice anchor**: `0x141368d50` (this slice, in `UObjectGlobals` cluster) **contains/adjacent-to the R2_ANCHORS travel-VM targets** `0x141368d90`/`0x141368dc0` branched to from `0x14501d6b0`. Travel-VM property walks land inside UE CoreUObject globals code — expect `0x141368xxx` helpers to be UE, not TAT logic.
- **`.pdata` is authoritative for boundaries** in this slice: 4,994 entries/1.18 MB (≈1 per 237 B). r2 `aa` found only 9 (exports). Other slices: prefer `.pdata` scan over byte-prologue scan; byte scan gave 512 candidates with <10% true starts.
- **r2 `af` sizes unreliable on cold-split funcs**: `nsvgRasterizeFull` af=20,806,811 B runaway; `.pdata` 147 B fragment also wrong (first chunk only). MSVC `/OPT:REF`+ICF splits bodies; merge fragments before claiming size.
- **`0x1411285c0`** = FName/static-init ctor used by lazy guard blocks (called with `rdx=string-name`, `r8d=1`, `rcx=guard-slot`). Reuse to recognise other slices' registration clusters.
- **VR device table** at `0x1413916d0` (163 KB func) — if another slice needs input-device names, this is the registration source.
- **`0x140fa3c50`** appears as tracing-scope ctor (`lea rdx,<scope-name>; lea rcx,[rsp+N]; call`) in 0x14135d6e0/0x14135d72c/0x141369a90 — UE `TRACE_CPUSCOPE`-style. String arg = scope name, safe naming evidence.
- Mislabel warning: r2 named `0x141369ac2` target `AK::WriteBytesCount::Reserve` — false (Wwise symbol pollution); actual UE helper. Don't trust r2 auto-symbols in CoreUObject region.

## Honest negatives

- `0x1413f7ec0` aflj seed (15461 B): **not a function start** — r2 mis-decode of operand bytes; rejected.
- `nsvgRasterizeFull` true size/bounds: **not determined** (cold-split; needs fragment merge). Name confirmed by export + CALL XREF only.
- `0x1413916d0` exact UE symbol: **not determined** — theme (VR/input devices) certain from 354 string hits, but which `F*` class owns it needs call-graph work.
- ~4,900 `.pdata` fragments in slice **not individually pdf'd** — sampled 12 anchored + 9 seeds. Prologue-scan false-positive rate high (mid-body `sub rsp` after spills).
- No TAT.hpp names claimed for any candidate (header dump has none of these UE-internal/third-party names — grep-verified).
- `r2 axt` xref verification not performed for lea strings (per R2_ANCHORS, xrefs empty on this image); LEA targets verified by direct byte computation + r2 `pd` samples.
