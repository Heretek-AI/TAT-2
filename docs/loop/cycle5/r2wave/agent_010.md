# agent_010 — slice `0x140b2ab33 .. 0x140c48785` (.text)

Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Method: coordinator `aflj.json` (848 `aa` seeds) ∩ slice; `af`+`pdf`/`pd` spot-checks via
`timeout 120 r2 -q -e scr.color=0 -c 'aa; …'`; prologue hunt by byte-pattern scan of the slice
(16B-aligned MSVC `sub rsp,N`/`push rbp` after `ret`/`int3` padding); `.pdata` parsed directly
from the file as the authoritative function-size map (several aflj sizes are bogus, e.g.
`png_sig_cmp` reported `103407128`).

**Slice composition (846 `.pdata` functions): this slice contains no UE game code found.**
It is three third-party library blocks plus one AK/Wwise stub:

| region VA | `.pdata` funcs | identification |
|---|---|---|
| `0x140b2ab33..0x140ba0600` | 151 | AVX2/AVX-512 SIMD math (float transforms) |
| `0x140ba0600..0x140be4a80` | 432 | libpas allocator (`pas_*`, assert strings in `.rdata`) |
| `0x140be4a80..0x140bfa8b0` | 164 | libpng (209 named `png_*` seeds) |
| `0x140bfa8b0..0x140c00480` | 28 | libpng internal writers (unnamed) |
| `0x140c00480..0x140c48785` | 71 | crypto-ish block (AES-NI seen at `0x140c20000`) |

## Seeds covered: 225/225 inventoried

209 are named `png_*` symbols, 15 are unnamed `fcn.*`, 1 is the AK stub below.
Sizes of named `png_*` seeds were cross-checked against `.pdata` where disassembled.
Individually disassembled: the AK stub, **14 of the 15** unnamed `fcn.*` seeds
(`0x140bf2a80`, 13 B, not disassembled — see negatives), and ~25 named `png_*` functions
as callers/callees during those disassemblies.

## Table — added candidates & identified functions

Sizes: `.pdata` where noted, otherwise offset of terminating `ret`/`jmp` from start.

| addr | size | evidence | strings | candidate name | conf. |
|---|---|---|---|---|---|
| `0x140bc29c0` | 7 | seed (symbol); `xorps xmm0,xmm0; movups [rcx],xmm0; ret` — zeroes 16 B at `rcx`, nothing else | none | `AK::MemoryMgr::GetGlobalStats(GlobalStats&)` (mangled symbol name in binary) | **high** (symbol) |
| `0x140b80340` | `0xc55` (.pdata) | prologue candidate; `sub rsp,0x128` + saves xmm8–xmm15; EVEX/AVX-512 `vrcp14pd`, `vpermt2ps`, `vgatherdps`; reads 3 doubles at `[r8+0x20/0x28/0x30]` + vec at `[r8]`, `[r8+0x40]`, `[r8+0x50]`; loops over float-triple arrays `rcx→rdx` transforming in place; count from stack arg | none (numeric consts at `0x147122e00..0x147126960`) | AVX-512 transform-matrix × vertex-array apply (no specific name claimed) | desc **high**, name **low** |
| `0x140b81c00` | `0x2996` (.pdata) | prologue candidate; `sub rsp,0x408`, saves xmm6–xmm15 | none seen | sibling AVX-512 math kernel (unexamined beyond prologue) | **low** |
| `0x140ba0600` | `0x1e` (.pdata) | prologue candidate; `[rdx+8]==1` → 16 B copy `rdx→rcx`, else tail-calls `0x140bb4750` (that addr is `ud2` — see negatives) | none | libpas small-payload copy/dispatch stub | **med** (desc) |
| `0x140ba0bc0` | `0x67` | prologue candidate; vtable+`0x28` base, `r8d∈{0,1}` selects offsets `0xa0`/`0x30` & `r9d∈{2,1}`, calls `0x140bbb980` (libpas size-class helper) | `lea rdx,[0x149326388]` (data), format ptr `0x1487b1e78` (not a plain string) | libpas segregated-alloc wrapper | **med** (desc) |
| `0x140ba2d10` | `0x38` | prologue candidate; base+`0x100`, calls `0x140bc2c50`; sibling stub at `0x140ba2d50` uses base+`0x160`, mask `0x7ffffff` on `[rdx+0x20]` | format ptr `0x1487b1f60` | libpas alloc wrapper (sibling of above) | **med** (desc) |
| `0x140bb41b0` | `0x14` | prologue candidate; `mov rdx,rcx; lea rcx,<str>; call 0x140bb4760` then `int3` pad | `"Alloc bit not set in pas_segregated_page_deallocate_with_page"` @ VA `0x1487b3231` (file off `0x87b1228` area string `pas_scavenger_data` nearby) | libpas assert-fail tail stub for `pas_segregated_page_deallocate_with_page` | **high** |
| `0x140bb46e0` | — | reached from `0x140bd52b0` assert path; calls `0x140bb46a0`, prints, ends in `0xbeefbff0/42/1337` sentinel stores | `"[%d] pas assertion failed: "`, `"%s:%d: %s: assertion %s failed.\n"` | libpas assertion printer (`pas_assert` fail handler) | **high** (desc), name med |
| `0x140bb4760` | `~0x33` | `push rsi/rdi; sub rsp,0x28`; optional callback via `[0x1496d2c08]`, else format+print via `0x140bb4630` | `"deallocation did fail at %p: %s\n"` | libpas dealloc-failure reporter | **high** (desc) |
| `0x140bc5560` | `0x1d` | prologue candidate; `call [rax+0x20]` (vtable slot 4, args shifted rcx←rdx←r8), `cmp rax,0x100; jae ud2` fast-fail | none | libpas virtual dispatch stub w/ size check | **med** (desc) |
| `0x140bc8e10` | `0x3f` | prologue candidate; calls `0x140be1f60`, alignment-tag test (`&~3`, `\|1`/`\|2`, `&3==tag`), tail-jmps `0x140bc87f0`; twin at `0x140bc8e50` | none | libpas tagged-pointer dispatch stub | **med** (desc) |
| `0x140bc8f50` | `0x4e` | prologue candidate; `TryAcquireSRWLockExclusive([0x1496d2bb8])`, on contention walks table at `[0x1496d58e8]`/`[0x1496d2ba8]` | none | libpas global-registry lookup under SRWLOCK | **med** (desc) |
| `0x140bc97d0` | `0x33` | prologue candidate; flags at `[rcx+2]`, `[rcx+0x38]`; mode `edx==1` clears byte & returns 1, else calls `0x140bc9200` | none | libpas state-clear helper | **low-med** (desc) |
| `0x140bcb350` | `0x3f` | prologue candidate; `/GS` cookie xor `[rsp+0x30]`, `lea r8,[rsp+0x50]` pair (r8/r9 saved), `call [rax]` vtable[0], verify cookie via `fcn.146e75820` | none | libpas pair-forwarding virtual call stub | **med** (desc) |
| `0x140bd52b0` | `0x6d` (.pdata) | prologue candidate; range-checks `[rcx+0x28]/[rcx+0x30]/[rcx+0x38]` vs `rdx`, adjusts pointer; fail paths call assert printer `0x140bb46e0` | `"src\libpas\pas_enumerator.c"`, `"void *__cdecl pas_enumerator_read_compact(pas_enumerator *, void *)"`, two assert exprs (lines 191/193) | `pas_enumerator_read_compact` (literal signature string inside function) | **high** |
| `0x140be4b80` | 32 (aflj) | `fcn.*` seed; calls `fcn.1465071b0(0,0,0)`, stores result to `[rsi+0x244]`; called by `png_write_chunk`, `png_write_chunk_start` | none | libpng CRC reset (value later emitted big-endian by `png_write_chunk_end` from `+0x244`) — candidate `png_calculate_crc` init | **med** (desc), name low |
| `0x140be4ba0` | 67 (aflj) | `fcn.*` seed; gates on `[rcx+0x254]&0x20` and `[rcx+0x158]&0x800`; called by `png_read_row`, `png_write_chunk*` | none | libpng CRC-update wrapper | **low** |
| `0x140be5420` | 446 (aflj) | `fcn.*` seed; OR-combines 8 int args, returns 1 if any nonzero; called by `png_set_cHRM_fixed`, `png_set_cHRM`, `png_set_sRGB_gAMA_and_cHRM` | none | libpng cHRM/sRGB validator helper | **med** (desc), name low |
| `0x140be5a40` | 115 (aflj) | `fcn.*` seed; calls unseeded `0x140be58a0` to parse a stack buffer; called by `png_set_pCAL`, `png_set_sCAL_s` | none | libpng pCAL/sCAL string-param parser helper | **low-med** |
| `0x140be5ac0` | 2050 (aflj) | `fcn.*` seed; called twice by `png_set_sCAL`; parses/scales decimal string, caps multiplier at `0x10` | none | candidate `png_sCAL` (internal scale-string checker) | **med-low** |
| `0x140be62d0` | 686 (aflj) | `fcn.*` seed; called by `png_set_sCAL_fixed`; writes `'-'` for negative, formats fixed-point digits into caller buffer | none | candidate `png_ascii_from_fixed` | **med** |
| `0x140be6580` | 85 (aflj) | `fcn.*` seed; `floor(x*scale+0.5)` rounding with clamp constants; overflow path calls `0x140be7c80`; ~16 callers in gamma setters | none | candidate `png_fixed` (libpng fixed-point→int convert) | **med-high** |
| `0x140be7810` | 80 (aflj) | `fcn.*` seed; called by `png_error`; prints to stderr via `__acrt_iob_func(2)` + `fputc('\n')` | `"libpng error: %s"` | candidate `png_default_error` (default error handler) | **high** (desc), name med-high |
| `0x140be79e0` | 416 (aflj) | `fcn.*` seed; called by `png_chunk_error`/`png_chunk_warning`/`png_chunk_benign_error`; formats 4-byte chunk name, `[XX]`-escaping non-printables | `'[',']'` literals | libpng chunk-name formatter helper | **med** (desc), name low |
| `0x140be7c80` | 134 (aflj) | `fcn.*` seed; builds `"fixed point overflow in "` + name on stack; called by `0x140be6580` | `"fixed point overflow in "` @ `0x1487b5b64` | candidate `png_fixed_error` | **med-high** |
| `0x140bf27a0` | 37 (aflj) | `fcn.*` seed; tail-jmps through fn-ptr `[rcx+0x120]`, else errors; 7 callers in `png_write_*` | `"Call to NULL write function"` | candidate `png_write_data` | **med-high** |
| `0x140bf2990` | 72 (aflj) | `fcn.*` seed; called by `png_info_init_3`; `malloc(1200)` for mode 1 / `malloc(320)` for mode 2, zeroes, returns ptr or NULL | none | libpng info-struct allocator helper | **med** (desc) |
| `0x140bf2a90` | 120 (aflj) | `fcn.*` seed; `sub rsp,0x4e0` (large stack-buffer fn-ptr invocation), calls user fn-ptr in `rdx` with stack arg; ~9 callers (`png_create_read_struct_2`, destroy fns…) | none | libpng user-free/destroy callback invoker | **low-med** |
| `0x140bf3c70` | 912 (aflj) | `fcn.*` seed; called by `png_set_text`; walks text arrays `[rsi+0x3c/0x40/0x48]` w/ count checks | none | candidate `png_set_text_2` worker | **med** (desc), name low-med |
| `0x140bfa8b0` | `0x400` (.pdata) | first fn past last seed; push-r15… push-rbx prologue; switch on colour type (6-case jump table @ `0x140bfac94`), validates bit depth per type; called by `png_write_info_before_PLTE` | `mov dword[…],'IHDR'`; `"Invalid bit depth for grayscale image"`, `…grayscale+alpha…`, `…RGB image"` (ll. `0x140bfa91c..`) | candidate `png_write_IHDR` | **med-high** |
| `0x140bfbc40` | — (≥45 insns seen) | prologue candidate; builds `'sBIT'` tag + length on stack, validates `r8b` flags / sig-bit bytes vs `[rcx+0x260]` (max bit depth); called by `png_write_info_before_PLTE` | `'sBIT'` immediate | candidate `png_write_sBIT` | **med-high** (desc), name med |
| `0x140c00480` | `0x2722` (.pdata) | first `.pdata` fn of crypto block; `push r15..rbx; sub rsp,0x198`, saves xmm6–xmm15; field reads `[rcx+0x25d]`, `[rdx+0x13]`; AES-NI (`aesenc`/`aesenclast`) block confirmed at `0x140c20000` nearby | none | crypto transform helper (name not claimed) | desc **med**, name **low** |

### Rejected prologue candidates (false positives)
Byte-scan hits at `0x140b401e0, 0x140b4a2b0, 0x140b53ae0, 0x140b56490, 0x140b5bbc0,
0x140b61e20, 0x140b647d0, 0x140b69f00, 0x140b89d30, 0x140bb6c90` begin `55 …` where the
`55` is a byte inside AVX (`VEX`/`EVEX`) instruction encodings, not `push rbp` —
they have no `ret`/`int3` padding run before them and sit mid-instruction. Do not seed them.

### Provisional (not disassembled) prologue candidates for later passes
`0x140ba5b60, 0x140ba6750, 0x140ba7db0, 0x140bab8d0, 0x140bb47a0, 0x140bb4810,
0x140bb4990, 0x140bb4e10, 0x140bb4e40, 0x140bb69e0, 0x140bb7c30, 0x140bb89b0,
0x140bb89d0, 0x140bb8f40, 0x140bbbde0, 0x140bbde10` (libpas), `0x140bcb330`
(libpas, `jmp`-tail style), `0x140bd5320, 0x140bd63e0, 0x140bdda50, 0x140be2300,
0x140be4580, 0x140be49a0` (libpas), `0x140bfbef0, 0x140bfc040, 0x140bfd000`
(libpng tail) — pattern-verified prologues only; contents unexamined.

## Shared knowledge (for other agents)

- **This slice is library-only.** Neighbouring agents (009/011) should expect SIMD math
  above `0x140ba0600`, libpas `0x140ba0600..0x140be4a80`, libpng `0x140be4a80..~0x140c00480`,
  then a crypto block. No UE/TAT game symbols were found inside; the only non-library seed is
  `AK::MemoryMgr::GetGlobalStats` at `0x140bc29c0` (Wwise AK, confirmed **absent** from
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` — `grep -c MemoryMgr` = 0).
- **`.pdata` is the reliable function map here**: 846 entries in-slice. Several `aflj.json`
  sizes for `png_*` seeds are garbage (huge values) — trust `.pdata` Begin/End RVAs instead.
  Two `.pdata` starts sit just outside my boundaries (≈`0x140b2c130`, mid-tail ones) — check
  boundary ownership with agent_009/011 before claiming cross-boundary functions.
- **VA↔file-offset for `.rdata` strings**: `fileoff = VA − 0x140000c00`
  (delta from `0x146fa2000 − 0x6fa1400`). r2 `lea` comments already resolve runtime VAs.
- **libpas anchors** (reusable across slices): assert printer `0x140bb46e0`
  (`"[%d] pas assertion failed: "`, `"%s:%d: %s: assertion %s failed.\n"`, sentinel
  `0xbeefbff0/42/1337`), dealloc reporter `0x140bb4760`
  (`"deallocation did fail at %p: %s\n"`), error-tail stub `0x140bb41b0`.
  Global state: SRWLOCK `0x1496d2bb8`, tables `[0x1496d58e8]`, `[0x1496d2ba8]`,
  flags `0x1496d2b68/6c/70`, callback `[0x1496d2c08]`. Many libpas string refs use
  format-pointer VAs (e.g. `0x1487b2a78`, `0x1487b2b60`) that are **not** plain strings
  in `strings.txt` — do not expect greppable text there.
- **Tagged-pointer idiom** in libpas (`0x140bc8e10/0x140bc8e50`): low-2-bits tag,
  `|1`/`|2` then `&3==tag` dispatch, `ud2` on mismatch — MSVC `/GS`-style fast-fail.
  `ud2` tails (`0x140bb4750` is a bare `ud2`) are unreachable traps, not functions.
- **libpng unnamed-helper map** (table above): `png_write_data`-candidate `0x140bf27a0`,
  `png_fixed_error`-candidate `0x140be7c80`, `png_default_error`-candidate `0x140be7810`,
  CRC field at `png_ptr+0x244`, write-fn ptr at `+0x120`, second fn-ptr at `+0x130`.
  Stack-cookie global `0x149345ec0` is used throughout libpng/libpas (standard `/GS`), as is
  the cookie-verify call `fcn.146e75820`.
- **AVX-512 region signature**: prologues save xmm8–xmm15 wholesale (some to `sub rsp,0x408`);
  numeric constants cluster at `0x1470a2830`, `0x147122e00..0x147126960`. Function pair
  `0x140b52e30/0x140b61170` (both `0x31c3`) and `0x140b5b400/0x140b69740` (both `0x334d`) look
  like dup/AVX2-vs-AVX512 variants — unexamined, flagged for whoever takes the SIMD block.
- **Crypto block**: AES-NI confirmed live at `0x140c20000` (`aesenc`×6, `aesenclast`×6,
  `repz ret` at `0x140c2005e`). `.pdata` entries with odd low identifier bits
  (`0x140c2e30d`, `0x140c3c40d`…) disassemble as plausible mid-block entries (feature-bit test
  on global `0x1497125b4` at `0x140c2e30d`) — possibly dispatch thunks; unverified.

## Honest negatives

- `0x140bf2a80` (13 B unnamed seed) was **not** disassembled this pass.
- Only 2 of ~151 SIMD-region `.pdata` functions were disassembled (`0x140b80340` fully,
  `0x140b81c00` prologue only); the rest are pattern-matched, not understood.
- Libpas: 13 further prologue candidates listed as provisional (contents unexamined);
  ~400 `.pdata` functions in the libpas block were not individually walked.
- Crypto block `0x140c00480..0x140c48785`: only prologue of `0x140c00480`, AES-NI spot-check
  at `0x140c20000`, and entry bytes at `0x140c2e30d` examined. Remainder unverified.
- No `TAT.hpp` evidence was used for any candidate name (all names above come from in-binary
  symbols/strings/assert literals); `png_*`/`pas_*` are library names, not UE classes.
- `r2 axt`-style xref claims are **not** made: annotations shown came from `aa`+`pdf`
  output in-session; no cross-reference walk was performed against the coordinator seeds.

## Best 3 anchors (for coordinator ledger)

1. `0x140bd52b0` — `pas_enumerator_read_compact` (literal signature + source path +
   assert lines 191/193 inside the function).
2. `0x140bb41b0`/`0x140bb4760`/`0x140bb46e0` — libpas assert/dealloc-fail cluster
   (`"Alloc bit not set…"`, `"deallocation did fail at %p: %s\n"`, sentinel
   `0xbeefbff0/42/1337`).
3. `0x140bfa8b0` — unnamed `png_write_IHDR`-candidate (`'IHDR'` + 3×
   `"Invalid bit depth for …"` strings, colour-type jump table @ `0x140bfac94`).
