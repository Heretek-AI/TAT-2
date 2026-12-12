# agent_092 — slice 0x1466b3d70..0x1467d19c2 (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (RVA records; VA = 0x140000000+RVA; section VA
0x149713000, fileoff 0x936d200, 12 B records), merge chained chunks splitting
on prev-byte 0xcc/0xc3, r2 `af`+`pdf`/`pd 40` verify (batches a092_b1..b4).
Plus a python RIP-relative `lea`→`.rdata` string scan over the slice
(1,502 hits, 550 unique) for family mapping — catches UTF-16LE/mid-string
targets that `strings.txt` misses.
**0 aa-seeds in slice** (aflj.json ∩ slice = ∅).

## Census

- Raw `.pdata` begins in slice: **4,951**
- Blind-merged (prev.end==begin): 2,546 functions
- **cc/c3-split merged: 3,044 functions** (prev-byte: 0xcc ×2,550, 0xc3 ×490,
  other ×4) — +1 straddle-in = 3,045 intersecting total. Upper bound:
  c3-prev begins are usually continuations (see caution below).
- Size histogram (split-merged): <32B ×258, 32–63 ×236, 64–127 ×512,
  128–255 ×886, 256–511 ×612, 512–1k ×344, 1k–4k ×177, >4k ×19
- Straddle-in (agent_091 owns): `0x1466b3ac0` (1,106B, ends 0x1466b3f12)
- Straddle-out (hand to agent_093): `0x1467d1660` (992B, ends 0x1467d1a40;
  head verified here: cookie `[0x149345ec0]`, calls 0x14679cc90/0x14679e260/
  0x14679da10 on `[rcx+8]+0x50`)
- **c3 caution (verified):** `0x1466b8827` (62B c3-split) is NOT an entry —
  it calls the oodle assert pair then `jmp 0x1466b87bb`, i.e. a cold chunk of
  `0x1466b8320` (1,287B). Its interior holds the
  `newLZ_encode_block_vtable: not enough room…` string (`newlz_vtable.cpp`).
  `af @ 0x1466b7800` similarly spans its c3 chunks to 167B vs 81B first chunk.

## Family identification (evidence-backed)

This is the third-party tail of `.text`: **four static libraries in linker
order**, no game/UE code. Transitions are bounded by lea-string source VAs
(linker grouping, approximate):

| region | approx VA | evidence |
|---|---|---|
| **Oodle2** (`oo2::`, RAD) | slice start – ~0x1466e32xx | `v:\devel\projects\oodle2\core\*.h/.cpp` paths, `oo2::CTMF…`, `newlz_*`, "OODLE ERROR : corruption…" (last src 0x1466e323e `newlz_tans.cpp`) |
| **FreeType** | ~0x1466e3ab0 – ~0x14673xxxx | `FREETYPE_PROPERTIES` (0x1466e3ad2), `sfnt-table`, `cff-load`, `pshinter`/`psaux`, `glyph-dict`, `.notdef`/StandardEncoding, multi-masters/GX variation strings |
| **HarfBuzz** | ~0x14674a480 – ~0x146799xxx | `HB_OPTIONS`, `hb_shape_plan_create2` signature, `SHAPE_PLAN`, `start/end lookup %d`, GSUB/GPOS chain-subtable logs, BCP47 language-tag suffix tables (0x146798a73+; lea targets land mid-string, hence "-fonnapa"-style tails) |
| **OpenEXR** (IlmImf) | ~0x14679bad0 – slice end | `dwaCompressionLevel`, `Image channel name cannot be…`, `idmanifest`, DWA-uncompress errors, `ScanLineInputFile`, header-attribute validation strings |

No `TAT.hpp` names are provable (`grep -ci` for
oodle/freetype/harfbuzz/openexr/hb_shape in TAT.hpp = 0). Candidates below
are descriptive unless a string literally names the function.

## Verified table (r2 af+pdf/pd40 heads; sizes = .pdata cc/c3-split)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x1466b3f20 | 558 | word-array (uint16) merge loop, `[rcx+0x288]` count, stride-4 `[r8]` walks | — | oo2 newlz array helper | low |
| 0x1466b4160 | 287 | 4 chunks; `[rcx+0x200]`/`r9*4`/`r9*8` index math | — | unnamed oo2 | low |
| 0x1466b4360 | 1097 | calls 0x14666bb60, 0x14666c7b0; assert via fn-ptr `[0x149325d48]` | `m_ptr != NULL`, `oo2::rrScopeArenaAlloc::rrScopeArenaAlloc`, `rrarenaallocator.h` | rrScopeArenaAlloc ctor region | **high family** |
| 0x1466b4a00 | 2652 | cookie `[0x149345ec0]`; `0xaaaaaaab` (÷3) magic; calls 0x14666b8e0 | — | unnamed oo2 big body | low |
| 0x1466b59e0 | 1486 | cookie; `movabs 0xcf1bbcdcb7a56463` hash-mult ×2; calls 0x1466b0160 | — | oo2 hash/table helper | low |
| 0x1466b6200 | 635 | `[0x1496d1748]` fn-ptr called with `"ctmf_preload"`; assert helper 0x14666b6c0, line 0xda | `preload_len > 0`, `step >= 1`, `oo2::CTMF<unsigned int,4,8,4>::set_base_and_preload`, `ctmf.h` | **CTMF::<uint,4,8,4>::set_base_and_preload** | **high** |
| 0x1466b7800 | 81* | `cmp r9,0x3ffff`; error via `[0x149325d60]` at `newlz_arrays.cpp:532`; writes 3-byte BE length ([rax]=r9>>16…) then memcpy | `OODLE ERROR : from_len too big !?` | oo2 packed-length header emitter | med |
| 0x1466b7c20 | 60 | zero `[rcx+0x40/48/50/78]`, call 0x14666b8e0 edx=0x80; twin at 0x1466b7c60 (0x60/68/70, edx=0xa8, [rbx+0x80]=−1) | — | oo2 small-object init pair | med (shape) |
| 0x1466b8880 | 133 | packs `[rdi+0x10..0x4c]` fields to stack struct, calls 0x1466b95c0 | — | oo2 param-packing wrapper | low |
| 0x1466b8a00 | 2977 | huge frame `lea rbp,[rsp−0x2a8]`; `[rcx+4]`,`[rcx+0x10]` ctx | `mf_SimpleBlock`, `oo2::newlz_compress_vtable`, `wholeRawLen > 0…`, `DeleteMatchFinder` | oo2 newlz compress vtable entry region | med-high family |
| 0x1466ba460 | 173 | `cvtsi2ss` rcx/rdx, mulss by `.rdata` consts 0x1487a73xx/75xx, addss into xmm1/2/5/6 | — | oo2 float (entropy?) helper | low |
| 0x1466ba9d0 | 275 | same shape as above (cvtsi2ss ×3); size-twins 0x1466bab40/0x1466bacb0 — md5 all distinct | — | oo2 float helper (template instantiation) | low |
| 0x1466bf1a0 | 26 | `xor edx,edx; call 0x1466bfb20; ret` — 4 same-size wrappers (bf1c0→bfc20, bf1e0, bf200) | — | oo2 release/free wrappers | med (shape) |
| 0x1466bf480 | 210 | walks `[rcx+0x18]` chain, `lea rax,[rbx+0x3ff60]` bounds, writes 0x3ff60 header — size-quads ×4 (md5 distinct) | — | oo2 arena alloc step | low-med |
| 0x1466bfb20 | 242 | `[rcx]` ptr test, `[rcx+8]` cmp 0, range vs `[rdx+0x18..0x20]`, `+0x3ff60/+0x3ff70` — size-quads ×4 (md5 distinct) | — | oo2 arena free step | low-med |
| 0x1466c00e0 | 3630 | saves `[rcx+8/0x10/0x98/0xa8/0xcc]` ctx fields; `lea r10d,[rbx+rdx]` | — | unnamed oo2 big body | low |
| 0x1466c2ce0 | 4933 | cookie; 6 stack args (`arg_500h..530h`), `rdx−rcx` span | `v:\devel\projects\oodle2\core\newlz_arrays.inl`, `OODLE ERROR : … rrPtrDiff(comp_end - comp_ptr) >= 3` | oo2 newlz_arrays decode body | med family |
| 0x1466c6180 | 11331 | `sub rsp,0xc30`, saves xmm6–9; second-largest in slice | `oo2::rrScopeArenaAlloc::Alloc`, `oo2::vector_storage_a<…entropyset…>::needmakefit`, `…codelens_U16_256…`, `vector_storage_a<unsigned short>` | oo2 arena/vector-storage hub body | med family |
| 0x1466c9c00 | 778 | `pshufd` broadcast r8d→xmm8/9; gated `test byte [0x1496d17d0],8` → tail-`jmp 0x1466e0440` | — | oo2 SIMD fill (dispatches to 0x1466e0440) | med (pair) |
| 0x1466d0100 | 4085 | 64B-aligns frame (`and rbp,−0x40`), cookie at `[rbp+0x200]` | — | unnamed oo2 big body | low |
| 0x1466d1ee0 | 5543 | cookie; `movdqa xmm6,[0x1487a5cd0]`, walks `[r8+0x40/50/88]` tables | `OODLE ERROR : corruption : (to_ptr <= parse_chunk_end)`, literals/off16 variants | oo2 newlz parse/decode core | med-high family |
| 0x1466db220 | 7362 | `sub rsp,0x778`, cookie, 4 chunks | `OODLE ERROR : comp_len >= 8 / to_len >= 5 / flag == 0`, `newlz_arrays_tans.cpp` | oo2 newlz tANS decode body | med family |
| 0x1466e0440 | 593 | twin prologue of 0x1466c9c00 (`movd`/`pshufd` r8d, `cmp rdx,0x10`); 16B-stride SIMD loop | — | oo2 SIMD fill body (callee of above) | med (pair) |
| 0x1466e76c0 | 1146 | abs idiom (`cdq; sub; sar 1`) on edx/r8d; calls 0x1466e7bf0, `cmp eax,2` | — | unnamed (FT-region, stringless) | low |
| 0x1466e3ab0 | 690 | `getenv("FREETYPE_PROPERTIES")`, skips space/tab, splits on `:` (0x3a) | `FREETYPE_PROPERTIES` | FreeType property env parser | **high family** |
| 0x1466e62a0 | 134 | `[rcx+0x90]` service deref, vcall `[rax+0x30]` with `"sfnt-table"`, forwards (rcx,edx,r8d,r9) | `sfnt-table` | FT service/table dispatch wrapper | med |
| 0x1466f56e0 | 1995 | zero-init `[rcx+0x1c/0x2c]`, loads `[rcx+8/0xc/0x10/0x14]` | — | unnamed FT-region body | low |
| 0x146700280 | 967 | setter shape: `[rcx]=rdx`, `[rcx+8]=r8` | — | unnamed FT-region helper | low |
| 0x146701750 | 4904 | 1-arg, walks `[rcx]` linked fields | — | unnamed FT-region big body | low |
| 0x146705750 | 2807 | `[rcx+0x20]&1` flag test, `[rdi+0x18e]` word max-update | — | unnamed FT-region body | low |
| 0x146710e40 | 2472 | `[rdx+0x90]` service lookup chain; error strings are FT driver names | `sfnt`, `postscript-cmaps`, `pshinter`, `psaux`, `cff-load` | FT driver/service init | med-high family |
| 0x146727b60 | 12200 | **largest in slice**; `mov eax,0x6480; call 0x146e757c0` (__chkstk, INDEX anchor ✓), frame ~0x6380, cookie | — (scan hits are spurious wide-decodes) | unnamed FT-region giant parser | low-med |
| 0x14674a480 | 258 | `getenv("HB_OPTIONS")`, `strchr(':')` split, `strncmp` vs `"uniscribe-bug-compatible"` | `HB_OPTIONS`, `uniscribe-bug-compatible` | HarfBuzz options env parser | **high family** |
| 0x14675c150 | 326 | builds log-arg struct on stack (`[r11−0x38..0x68]`), `SHAPE_PLAN` tag | `face=%p num_features=%d…`, `struct hb_shape_plan_t *__cdecl hb_shape_plan_create2(…)`, `SHAPE_PLAN` | hb_shape_plan_create2 debug-log site | med-high |
| 0x146767080 | 1225 | `lea rax,[0x1467703f0]` fn-table store, `[rdi+0x50]` count loop, calls 0x14676c160 | `start lookup %d`, `end lookup %d` | HB OT lookup application | med family |
| 0x14679bad0 | 599 | `strncpy`(name, 0xff) + NUL; attr-list walk sentinel byte `[r8+0x19]==0` | `Image channel name cannot be an empty string.` | OpenEXR Header/channel ctor region | med |
| 0x14679df20 | 826 | same ctor pattern (strncpy 0xff, `[r8+0x19]` walk) vs 0x14679bad0 | `dwaCompressionLevel`, `float`, `Image attribute name cannot be…`, `Cannot assign a value of type "` | OpenEXR Header attr lookup/add | med |
| 0x1467acaf0 | 1753 | saves xmm6–15; `cosf` ×3 on consts (`0x148988010/20/34`), `mulss` by `[0x146ff0f84]`; ×7 same-size (1753/1705) — md5 all distinct | — | EXR-region DCT-ish helper set (template instantiations) | low-med |
| 0x1467b6770 | 4222 | cookie; calls 0x14512d210, self-link store `[rax]=rax` | — | unnamed EXR-region big body | low |
| 0x1467b97d0 | 4180 | cookie; `(end−begin)` count via `0x2aaaaaaaaaaaaaab` magic (÷3) | `Row pointers and types mismatch in count`, `Error uncompressing DWA data (packed AC buffer too small).`, `Only 1 and 3 channel encoding…` | OpenEXR DwaCompressor channel encode | med-high family |
| 0x1467c8060 | 6168 | cookie (odd `[rbp−7]` frame); many `movsxd` from stack args `arg_6fh..bfh` | — | unnamed EXR-region big body | low |
| 0x1467d0340 | 357 | base-call 0x1467c7020 then `mov [rbx], lea 0x148989048` (vptr); string-compare vs `[0x149336b70]` SSO buffer | `Can't build a ScanLineInputFile from a type-mismatched part.` | ScanLineInputFile ctor (throw path) | med |
| 0x1467d1660 | 992 | straddle-out head (above) | — | → agent_093 | med (head) |

\* 0x1466b7800: 81B is the first .pdata chunk; af spans the c3 chunks
(0x1466b7851/0x1466b7876) as one 167B logical function.

## Shared knowledge (reuse freely)

- **Family map for neighbors 091/093:** oodle2 ends ~0x1466e32xx (last assert
  src 0x1466e323e); FreeType ~0x1466e3ab0–0x14673xxxx; HarfBuzz
  ~0x14674a480–0x146799xxx; OpenEXR ~0x14679bad0→end. Boundaries are
  lea-string-source bounds, not exact entry VAs.
- **Oodle error-handler globals** (fn-ptrs in `.data`, file values shown):
  `[0x149325d48]`=0x146665600, `[0x149325d50]`=0x146665660,
  `[0x149325d60]`=0x1466656a0. Assert helper **0x14666b6c0**
  (args: 0, file, line, fn-descriptor, cond-string → `int3` on fail);
  pair 0x14666b700/0x14666b6e0. Class-name fetch fn-ptr `[0x1496d1748]`
  called with e.g. `"ctmf_preload"`. SIMD gate byte `[0x1496d17d0]&8`
  at 0x1466c9c12.
- **Exact oo2 names from assert strings:** `CTMF<unsigned int,4,8,4>::
  set_base_and_preload` @0x1466b6200; `rrScopeArenaAlloc::rrScopeArenaAlloc`
  @0x1466b4360 (and `::Alloc` string inside 0x1466c6180);
  `newlz_compress_vtable`/`mf_SimpleBlock` inside 0x1466b8a00;
  `vector_storage_a<…>::needmakefit` ×3 inside 0x1466c6180;
  `newlz_scratchblock::extend` in chunk 0x1466b8827's parent 0x1466b8320.
- **Hash magic** `movabs 0xcf1bbcdcb7a56463` (0x1466b5a63, 0x1466b62f1) —
  oo2 table-index multiply; ÷3 magic `0xaaaaaaab` @0x1466b4a5a,
  `0x2aaaaaaaaaaaaaab` @0x1467b981f.
- **FreeType anchors:** env parser 0x1466e3ab0 (`getenv` imp);
  service dispatch `[face+0x90]`→vcall `+0x30` @0x1466e62a0 ("sfnt-table");
  driver-name block @0x146710e40; __chkstk `0x146e757c0` called at
  0x146727b75 (INDEX anchor confirmed in-slice).
- **HarfBuzz anchors:** env parser 0x14674a480; create2 log site
  0x14675c150 (`SHAPE_PLAN`, signature string); lookup apply 0x146767080
  (callee 0x14676c160, table 0x1467703f0); language-tag suffix tables
  0x146798a73–0x146799xxx (lea → mid-string).
- **OpenEXR anchors:** Header ctor pair 0x14679bad0/0x14679df20
  (`strncpy` 0xff name, attr sentinel `[node+0x19]==0`, names
  `dwaCompressionLevel`/`idmanifest`); DWA errors in 0x1467b97d0;
  vptr `0x148989048` set by 0x1467d0340 (ScanLineInputFile).
- **Clone-size sets are NOT byte twins** (md5 verified distinct):
  1753B×7 @0x1467acaf0…, 275B×3 @0x1466ba9d0…, 210B×4 @0x1466bf480…,
  242B×4 @0x1466bfb20…, 26B×4 @0x1466bf1a0…, 287B×4 @0x1467cfb60… —
  template instantiations; do not merge (INDEX rule 020 confirmed here).
- Security cookie `[0x149345ec0]` xor-rsp pervasive in big bodies of all
  four libraries. None of the INDEX CVar/FName/TLS anchors appear
  (third-party slice).

## Honest negatives

- No gameplay/UClass/`TAT.hpp` names provable anywhere in slice (grep = 0);
  this is purely Oodle2/FreeType/HarfBuzz/OpenEXR static-lib code.
- Most FreeType/HarfBuzz/OpenEXR bodies are stringless; they stay unnamed
  (candidate = region + shape only). >4kB bodies (19) got head-only samples.
- Family transitions are string-src bounds; bodies between the last oodle
  string (0x1466e323e) and first FT string (0x1466e3ad2), and similar gaps,
  are unattributed by strings — assigned by linker-order inference only.
- The 1,502-hit lea scan includes a few spurious wide-string decodes
  (e.g. inside 0x146727b60) — flagged, not claimed.
- c3-split count (3,044) is an upper bound; true entries likely nearer the
  blind-merge 2,546 plus genuine c3 entries (e.g. vtable-backed cases in
  other shards). `af` on c3 chunks can fabricate or over-span functions.
