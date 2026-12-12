# agent_091 — slice 0x14659611e..0x1466b3d70 (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (RVA records; VA = 0x140000000+RVA; section VA
0x149713000, fileoff 0x936d200, size 0x5d4c00, 12B records), merge chained
chunks splitting on prev-byte 0xcc/0xc3, r2 `af`+`pd` verify (heads 20–45
insns, giants via head + inner lea-site `pd 4–8`). **0 aa-seeds in slice**
(aflj.json ∩ slice = ∅, matches SLICES.md `agent_091 | … | 0`).

## Census

- Raw `.pdata` begins in slice: **3,563**
- Blind-merged (prev.end==begin): 2,126 functions
- **cc/c3-split merged: 2,466 functions** (340 chained splits: 4 prev=0xcc,
  336 prev=0xc3; 245 merged begins not 16B-aligned — upper bound, see negatives)
- Size histogram: <32B ×143, 32–63 ×298, 64–127 ×536, 128–255 ×550,
  256–511 ×450, 512–1023 ×265, 1k–4k ×198, >4k ×26; total 1,063,841 B.
  Top sizes: 78B ×44, 88B ×35, 41B ×23. Top unwinds: 0x148c2f45c ×257,
  0x148c2f454 ×217, 0x148c2f424 ×82.
- Straddle-in (agent_090 owns): `0x146595f00–0x1465961e2` (738B)
- Straddle-out (hand to agent_092): `0x1466b3ac0–0x1466b3f12` (1106B;
  byte-scan strings only: "Impossible short code limit requested!",
  `oo2::rrHuffman_BuildCodeLens_Limited_PackageMerge` — not tabled here)
- Largest: 0x14668a000 (15,848B), 0x1466a9c00 (14,851B), 0x1465b0e50 (11,948B,
  census-only), 0x14661dd70 (10,207B).

## Family identification (evidence-backed)

Two stacked third-party blocks, no TAT gameplay code:
**(1) ICU (`icudt64l`)** `0x146596…–0x14664e8b0…`: calendar factories
(`@calendar=islamic-civil/hebrew/persian/Indian/chinese/coptic/ethiopic`),
Unicode property patterns (`[\p{…`, java* property names), encoding aliases
(18030/gb18030/KEIS, `strstr` import), Base64 alphabet, CollationBuilder/
collation-rule-parser error strings, NumberFormat keywords (currency/
compact-short/rounding-mode-*, `<Decimal>` markers), TZDB (`icudt64l-zone`),
locale display data (`Languages%short`). **(2) Oodle LZ (`oo2::`)**
`0x146665720…–0x1466b3…`: `OodleLZ_Compress`/`OodleLZ_Decompress` entries,
newLZ/newLZHC/Leviathan/newLZF/Kraken chunk bodies, LZB encoders, LRM
(long-range matcher), rrHuffman, CTMF — all assert/log strings carry
`v:\devel\projects\oodle2\core\…` file paths. The gap
0x14664e8b0–0x146665720 has no printable-string lea in byte-scan (census only).
`tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep = **0** for every checked
literal (`OodleLZ_Decompress`, `CollationBuilder`, `icudt64l`,
`@calendar=islamic-civil`, `FastCTMF`, `Encode_LZB_Chunker`, `LRM_Fill`,
`oodlemalloc`, `tzdbNames`, `appendItems`, `leviathan_chunk_optimal`);
candidates are descriptive/from in-binary strings only.

## Verified table (r2 af+pd heads; * = no .pdata record, leaf thunk)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x1465964c0 | 306 | cookie `[0x149345ec0]`; sub rsp,0x3a0; lea rdx,"@calendar=islamic-civil" → call 0x146508290; then 0x1465279a0/0x146529c50/0x14652d190/0x14652ef80 chain (all pre-slice ICU helpers) | @calendar=islamic-civil | ICU Islamic-civil calendar factory/registration helper (twin template, cf. next row) | string: high / name: low-med |
| 0x146597370 | 313 | same template/callees as above; lea rdx,"@calendar=hebrew" → 0x146508290 | @calendar=hebrew | ICU Hebrew-calendar factory twin (persian 0x146597cb0, Indian 0x1465985f0, chinese 0x146599500, coptic 0x14659a230, ethiopic 0x14659ac00 — census twins, same shape) | string: high / name: low-med |
| 0x14659a4a0 | 854 | cookie; double consts loaded from 0x14877d270…; call 0x14650a4c0 (ecx=0x50); lea r8,"GMT+8" → call 0x14650a620 | GMT+8 (r2); Korean 1897 / Korean 1898-1911 / Korean 1912- (byte-scan) | ICU calendar-subclass era/timezone init (GMT+8 + Korean era labels) | name: low |
| 0x14659c480 | 1532 | cookie; sub rsp,0x1b8; cmp [r15],0 error gate; calls 0x1465279a0/0x14652b7e0; vcall [rdx+0xb0] | gregorian; calendar/ (r2 in head; calendar/gregorian/DateTimePatterns byte-scan) | ICU gregorian DateTimePatterns loader | string: high / name: low |
| 0x146596b20 | 88 | `lea rax,[0x14877b8e8]` (vtable, misread as text by byte-scan); `mov [rcx],rax`; call 0x146529e40; test dil,1/4; if flag4 → call 0x140f814e0 edx=0x268; ret this. Unwind 0x148c2f45c | — (vtable @0x14877b8e8) | scalar deleting-destructor shape (ICU calendar class, obj 0x268) | med (shape) |
| 0x14659b6d0 | 78 | same shape minus vptr store: call 0x14661b8e0 (base dtor); test dil,1/4; call 0x140f814e0 edx=0x4d8. 78B×44 / 88B×35 census, unwind 0x148c2f45c | — | scalar deleting-destructor twin (obj 0x4d8). Note: free-path callee 0x140f814e0 is a 3B `ret 0` stub here (agent_013), not a sized delete — do not claim operator delete | med (shape) |
| 0x1465a39d0 | 959 | head call 0x146526f20; inner ✓ lea "appendItems"+"calendar" → call 0x14654b330 | appendItems; calendar (r2 inner); fields/availableFormats (byte-scan) | ICU date-format symbols/pattern-data loader | string: high / name: low |
| 0x1465b00a0 | 3498 | head call 0x14650b930; first lea "[\p{" r2-printed; ~28 property-pattern leas follow | [\p{ (r2); word, javaJavaIdentifierStart, javaDigit, … (byte-scan) | ICU UnicodeSet/property-pattern parser | family: low-med |
| 0x1465bcce0 | 441 | cmp byte [rdx+8],0; inner ✓ lea rdx,"18030" → call [VCRUNTIME140 strstr imp], then "gb18030" | 18030; gb18030 (r2 inner); KEIS/jips/ibm-* (byte-scan) | ICU encoding-alias lookup | string: high / name: low-med |
| 0x1465d0140 | 1650 | lea base64 alphabet ×2 r2-printed (+ inner site) | ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/ | ICU Base64 encode/decode body | string: high / name: med-low |
| 0x1465f24a0 | 317 | calls 0x14662ca00/0x14662c910/0x14650a4c0; inner ✓ lea rax,"CollationBuilder fields initialization failed" | CollationBuilder fields initialization failed (r2 inner); CollationBuilder initialization failed (byte-scan) | ICU CollationBuilder fields-init guard | string: high / name: low-med |
| 0x1465f6010 | 60 | cmp [r9],0 error gate; call 0x146643e00 (in-slice); lea r2-printed | application of [suppressContractions [set]] failed | ICU collation-tailoring apply error wrapper | string: high / name: low |
| 0x146601c80 | 2605 | calls 0x14657b520/0x146579f00; "currency" r2-printed in head | currency (r2); percent/permille/none (byte-scan) | ICU NumberFormat keyword parser | string: high / name: low |
| 0x146605b80 | 2670 | calls 0x14656b0e0/0x1465d5460/0x14650abb0; compact-* r2-printed | compact-short; compact-long | ICU compact-number formatting | string: high / name: low-med |
| 0x146608530 | 440 | `cmp ecx,7; ja default; movsxd` enum switch; rounding-mode strings r2-printed | rounding-mode-ceiling/floor (r2); -half-even/-up/-down (byte-scan) | ICU RoundingMode enum→string dispatch | string/behavior: high / name: med-low |
| 0x14660b340 | 41 | push rbx; sub rsp,0x30; lea rdx,"<Decimal>" → call 0x14650aae0; ret rdx-this; cc-pad after. 41B×23 census (<Symbol>/<Scale>/<ReqAffix>/…) | <Decimal> | ICU number-format `<…>` marker setter family (callee-keyed, not size-keyed) | function: high / name: low |
| 0x146612f20 | 663 | cmp [rdx],0; inner ✓ lea "tzdbNames", "icudt64l-zone", "zoneStrings" → call 0x146526ec0 | tzdbNames; icudt64l-zone; zoneStrings | ICU TZDB zone-string loader | string: high / name: low-med |
| 0x14661dd70 | 10207 | cookie; large frame (sub rsp,…); inner ✓ lea rdx,"calendar" → call 0x146525300, lea rbx,"gregorian" | calendar; gregorian (r2 inner; ~120 leas byte-scan) | ICU calendar-data loader giant — identity beyond strings unproven | string: high / name: low |
| 0x14662ea30 | 122 | cmp [rcx],0; calls 0x14654bf70, in-slice 0x14662eb70, 0x14654bef0; "nfkc" r2 | nfkc (UTF-16LE sibling nfkc_cf @0x14662eaf0 census) | ICU normalization-form name dispatch | string: high / name: low-med |
| 0x146630c50 | 441 | calls 0x1465d2c30, 0x146561660 ×4; inner ✓ lea r8,"[[:Mymr:]&[:LineBreak=SA:]]" (UTF-16LE) | [[:Mymr:]&[:LineBreak=SA:]] (r2 inner); Thai/Laoo/Khmr/Han sets (byte-scan) | ICU line-break rule-set builder (SA dictionary scripts) | string: high / name: low |
| 0x14663e350 | 4791 | head call 0x1466402d0; inner ✓ lea rax,"expected a setting/option at '['" stored [rdi+0x30]; lea r8,"reorder" → call 0x14650a620 | expected a setting/option at '['; reorder (r2 inner); strength/alternate/caseFirst… (byte-scan) | ICU CollationRuleParser setting/option dispatch giant | string: high / family: med |
| 0x14664d160 | 5964 | head call 0x14650d720; inner ✓ lea "root" → 0x146525300 chain, "Languages%short", "Languages" | root; Languages%short; Languages (r2 inner) | ICU locale display-data loader giant (Languages/Scripts/Countries) | string: high / name: low |
| 0x146665720 | 109 | `mov eax,0x1048; call 0x146e757c0` (__chkstk anchor); lea "%s (%d) : %s\n"; calls 0x146669940, [KERNEL32 OutputDebugStringA imp], 0x146e75820 | %s (%d) : %s\n | Oodle log-print callback — file value of slot [0x149325d58] is exactly this addr | behavior: med-high |
| 0x1466657c0 | 47 | `mov rax,[0x149325d60]; test rax; je ret0`; lea r9,"Oodle wants to allocate memory but memory allocations are disabled!\n", r8d=0x3c, rdx=…oodlecoreplugins_gen.inc; call rax; ret 0. Unwind 0x148c2f424 | Oodle wants to allocate…; v:\devel\projects\oodle2\core\oodlecoreplugins_gen.inc | OodlePlugins alloc-disabled guard callback. **Size≠family counterexample:** 47B + lazy-getter unwind, but body is an error callback, not a singleton getter | string/behavior: high |
| 0x1466659a0 | 194 | test rdx; jle err; calls thunk 0x14666b700 ×3, 0x14666bcc0; error strings r2-printed | OODLE ERROR : OodleLZ_Decompress: first byte is zero…; …data is either corrupted… | oo2::OodleLZ_Decompress header/legacy pre-check wrapper | string: high / name: med-low |
| 0x146665ca0 | 344 | calls assert thunk 0x14666b6c0; strings r2-printed | Invalid compressor\n; oo2::OodleLZ_Compressor_to_DecodeType; …oodlelzcompressors.cpp | `oo2::OodleLZ_Compressor_to_DecodeType` | string: high / candidate: med-high |
| 0x1466670e0 | 1875 | call rax (codec fn-ptr); call 0x14666b710 (safe-mode once-init); assert-name string r2-printed | oo2::OodleLZ_Compress | `oo2::OodleLZ_Compress` entry | string: high / candidate: med |
| 0x1466679c0 | 1759 | call rax (codec fn-ptr); assert-name string r2-printed | oo2::OodleLZ_Decompress | `oo2::OodleLZ_Decompress` main entry (bad-parameter strings byte-scan) | string: high / candidate: med |
| 0x1466662a0 | 3549 | entry: 8×0x3e prefix bytes then pushes (cc-pad before); counter `inc [rdi+0x28]; cmp 0x3e8` → call 0x14666b700; inner ✓ | OODLE ERROR : 1000 calls without progress!\n; OODLE ERROR : LZ corruption : invalid header.. (r2 inner) | OodleLZ decode-loop progress guard body | string: high / name: low-med |
| 0x14666c7b0 | 98 | call 0x14666b700; `mov rax,[0x149325d60]`; lea r9,"OODLE ERROR : Oodle_Core_Malloc_Failed ; %lld bytes\n", r8d=0x12, rdx=…oodlemalloc.cpp; call rax; call 0x14666b6e0; lea r8,"oo2::Oodle_Core_Malloc_Failed", edx=0x15; call 0x14666b6c0; test eax → je spin (`jmp $` @0x14666c810) | OODLE ERROR : Oodle_Core_Malloc_Failed ; %lld bytes\n; oo2::Oodle_Core_Malloc_Failed; …oodlemalloc.cpp | `oo2::Oodle_Core_Malloc_Failed` | string/behavior: high |
| 0x14666b6c0* | 32* | no .pdata; cc-pad before; `mov rax,[0x149325d58]; test rax,rax; je ret; jmp rax; ret`. Twins @0x14666b6e0 → [0x1496d1738], @0x14666b700 → [0x1496d1730] (both slots 0 in file) | — (slots only) | Oodle log/assert dispatch thunk trio (see Shared knowledge) | function: high |
| 0x146675b40 | 1047 | head: `mov eax,1; shl rax,cl; add rax,rax; mov [r15+0x28],rax`; inner ✓ lea r8=funcname, edx=0x4e7 (line 1255), rcx=…ctmf.h → call 0x14666b6c0; test; je ok | oo2::FastCTMF<unsigned short>::set_base_and_preload; …ctmf.h; step >= 1 (byte-scan) | `oo2::FastCTMF<unsigned short>::set_base_and_preload` | string: high / candidate: med-high |
| 0x146677b60 | 277 | cmp ecx,1; jg; mov r11d,8; call r10; call 0x14666b700 | OODLE ERROR : corruption : inconsistency detected during phase 2\n; bad chunk_type; …newlz.cpp (name string byte-scan) | `oo2::newLZ_decode_chunk_phase2` | string: high / candidate: med |
| 0x1466782a0 | 4117 | head call 0x146e757c0 (__chkstk); inner ✓ lea rcx,"kraken_chunk_optimal" → call rax; needmakefit assert @+0x60b | kraken_chunk_optimal; newsize <= m_capacity | Kraken optimal-parse chunk encoder | string: high / candidate: low-med |
| 0x14667b760 | 2986 | inner ✓ lea r9,"…(match_zone_end - to_ptr) >= (lrl)\n", r8d=251, rdx=…newlzhc_decode_parse_inner.inl → call rax; call 0x14666b6e0 | OODLE ERROR : corruption : (match_zone_end - to_ptr) >= (lrl)\n; …newlzhc_decode_parse_inner.inl | newLZHC decode-parse inner body (one of ~12 twins 0x14667b760–0x146682760, census) | string: high / candidate: low |
| 0x1466898e0 | 322 | cmp ecx,5; jg; inner ✓ lea r8,"oo2::newLZHC_decode_chunk_phase2", rcx=…newlzhc.cpp → call 0x14666b6c0; test; je/int3 | oo2::newLZHC_decode_chunk_phase2; …newlzhc.cpp | `oo2::newLZHC_decode_chunk_phase2` | string: high / candidate: med-high |
| 0x14668a000 | 15848 | largest in slice; inner ✓ lea rcx,"leviathan_chunk_optimal" → call rax; needmakefit assert @+0x7753 | leviathan_chunk_optimal; newsize <= m_capacity (r2 inner) | Leviathan optimal-parse encoder giant | string: high / candidate: low-med |
| 0x14669d9e0 | 5862 | inner ✓ lea r9,"…( literals_ptr <= literals_end )\n" r8d=219 / "…( off16_ptr <= off16_end )\n" r8d=220 → jmp fail-end; call 0x14666b700 | OODLE ERROR : corruption : ( literals_ptr <= literals_end ); ( off16_ptr <= off16_end ) | newLZF decode-parse body (twins @0x14669f0e0/0x1466a0540/0x1466a1dc0 census) | string: high / candidate: low |
| 0x1466a9c00 | 14851 | 2nd-largest; inner ✓ lea r9,"OODLE ERROR : LZ corruption : LZB comp safe twice\n" / "…over-read\n", r8d=0x60b → jmp 0x1466ad5c2; call 0x14666b700 | OODLE ERROR : LZ corruption : LZB comp safe twice; LZB comp over-read | LZB compress giant (Encode_LZB_OneChunk_* inlines) | string: high / candidate: low |
| 0x1466adbc0 | 794 | call rax; assert-name string r2-printed | oo2::Encode_LZB_Chunker | `oo2::Encode_LZB_Chunker` | string: high / candidate: med |
| 0x1466b11a0 | 697 | call rax; strings r2-printed | oo2::LRM_Fill; bufSize >= hash_length | `oo2::LRM_Fill` | string: high / candidate: med-high |

## Shared knowledge (reuse freely)

- **Oodle log/assert infrastructure (best anchor in slice):** callback slots
  `[0x149325d58]` (file value = log printer 0x146665720) and
  `[0x149325d60]` (file value 0x1466656a0, error/alloc callback used by
  0x1466657c0 and 0x14666c7b0). No-.pdata cc-padded thunk trio 0x20 apart:
  **0x14666b6c0** → jmp [0x149325d58], **0x14666b6e0** → jmp [0x1496d1738],
  **0x14666b700** → jmp [0x1496d1730] (last two slots 0 in file). Standard
  oo2 assert idiom at dozens of sites: `lea rcx,file; mov edx,line;
  lea r8,expr/funcname; lea r9,msg; call 0x14666b6c0; test eax,eax;
  je ok; int3` (verified @0x146675ec0, 0x146689a0d, 0x14666c806), or
  `lea r9,msg; mov r8d,line; jmp fail_end` + `call 0x14666b700` preamble
  (verified @0x14669e6f5, 0x1466aa275). Adjacent once-init 0x14666b710 (42B):
  if dword [0x1496d1740]==0 { call 0x1466afb40 (OODLE_SAFE_MODE); store 1 };
  return 1 — key newLZHC/Leviathan neighbors on slots 0x1496d1730/38/40.
- **ICU calendar factory template** (0x1465964c0 et al.): cookie frame
  sub rsp,0x3a0; lea "@calendar=<type>" → call 0x146508290; then
  0x1465279a0 → 0x146529c50 → (vtbl lea store) → 0x14652d190 → 0x14652ef80 →
  0x1465085a0. Types seen: islamic-civil, hebrew, persian, Indian, chinese,
  coptic, ethiopic (sizes 260–373B). Pre-slice callees belong to agents ≤090.
- **ICU deleting-destructor families:** 88B (×35, vptr store first, e.g.
  [0x14877b8e8] @0x146596b20) and 78B (×44, base-dtor call first, e.g.
  0x14661b8e0 @0x14659b6d0), both unwind 0x148c2f45c, both `test dil,1/4`
  then conditional `call 0x140f814e0` (3B `ret 0` stub, agent_013) with
  edx=object size (0x268 / 0x4d8 verified). Vtable addresses in .rdata are
  misread as junk text by byte-scan (" kYF", "`~YF") — key on lea+vptr store.
- **41B ICU marker family** (×23, unwind 0x148c2f440 mostly): push rbx;
  sub rsp,0x30; lea rdx,"<Name>"; call 0x14650aae0; ret. Verified
  `<Decimal>` @0x14660b340; census-only twins `<Ignorables>/<Symbol>/
  <Scientific>/<ArraySeries>/<CodePoint>/<Scale>/<ReqAffix>/<ReqCurrency>/
  <ReqDecimal>/<ReqNumber>` @0x14660b860–0x14660e230 (byte-scan).
- **ICU collation blocks:** CollationBuilder init guards @0x1465f24a0
  (317B) + tailoring normalizers @0x1465f2ef0/0x1465f34e0/0x1465f4550/0x1465f5150
  (census, byte-scan strings) and the rule-parser tail @0x14663d630–0x146640140
  (error-string reporters, tabled giant 0x14663e350). Neighbor 091/092 agents:
  key collation on the `"expected a …"`/`"reset …"`/`"starred-relation …"`
  string clusters @.rdata 0x14879f818–0x1487a0048.
- **Oodle encoder twins:** newLZHC decode-parse inners @0x14667b760…
  0x146682760 (12 bodies, ~1.5–4KB, same inner.inl asserts), newLZF
  decode-parse @0x14669d9e0…0x1466a1dc0 (4 bodies), needmakefit giants
  @0x146670f60/0x146672940 (byte-scan `vector_storage_a<…newlz_encoder_parse>`
  @0x1487a47d0; inner-verified inside 0x14668a000). Census-only r2-verified
  but untabled (bound): `oo2::rrScopeArenaAlloc::rrScopeArenaAlloc`
  @0x14666b960 (272B), `oo2::optimal_update_passinfo` @0x146691960 (691B),
  `oo2::Encode_LZB_OneChunk_Fast_NoSlide_Sub` @0x1466ae280 (1485B; entry has
  7×0x36 prefix bytes, inner assert r2-verified), `oo2::LRM_MakeJump`
  @0x1466b1aa0 (687B), `oo2::LRM_FillMerge` @0x1466b15c0 (1062B).
- **INDEX anchors seen:** `__chkstk` 0x146e757c0 (heads 0x146665720,
  0x1466782a0, 0x1466a33a0-census), security cookie `[0x149345ec0]` in most
  large ICU/Oodle bodies. **Not seen** in any verified head: CVar singleton
  `[0x14937e3d0]`/vcalls, FName 0x141135e50, shared tail 0x146e75dac,
  fn-quintet, TLS 0xfa4, 47B callees 0x141350320/5e0/8e0/d60/bd0, 174B UClass
  0x1412243b0, pure-virtual 0x1410b0fb0, CPUID shape — absence elsewhere in
  the slice is **not** proven.
- **Block map:** 0x146596…–0x14659a… calendar factories + dtor families;
  0x14659a…–0x1465aa… DateTimePatterns/appendItems data loaders;
  0x1465b0…–0x1465d5… Unicode patterns, encoding aliases, Base64, converters;
  0x1465eb…–0x1465f6… CollationBuilder; 0x1465f9…–0x14660e… NumberFormat
  keywords + 41B markers; 0x146612…–0x14662e… TZDB + calendarData giant +
  AmPm/dayPeriods; 0x14662e…–0x14664e… unames/normalization/line-break/
  collation-rule-parser/locale-display; 0x14664e…–0x146665… unanchored gap;
  0x146665…–0x14666c… Oodle entry points + log/alloc infrastructure;
  0x14666c…–0x14668a… newLZ/Kraken/newLZHC/Leviathan; 0x14668e…–0x1466a3…
  newLZF; 0x1466a6…–0x1466b3… LZB/LRM/Huffman tail (straddle-out at top).

## Honest negatives

- **No nameable TAT gameplay function found in this slice.** Every
  string-anchored identity is ICU (icudt64l data/library code) or Oodle LZ
  (oo2::). `TAT.hpp` grep = 0 for all 11 checked literals. Descriptive names
  only; exact upstream ICU symbols are **not** claimed.
- **Giants tabled on head + lea-site spot-checks only** (0x14668a000 15,848B,
  0x1466a9c00 14,851B, 0x14661dd70 10,207B, 0x14664d160 5,964B, 0x14669d9e0
  5,862B, 0x14663e350 4,791B) — bodies beyond quoted sites not read
  line-by-line.
- **Byte-scan-only strings are flagged as such** in rows 0x14659a4a0,
  0x14659c480, 0x1465a39d0, 0x1465b00a0, 0x1465bcce0, 0x1465f24a0,
  0x146601c80, 0x146608530, 0x14661dd70, 0x146630c50, 0x14663e350,
  0x146677b60, 0x1466679c0. All other quoted strings were r2-printed at
  their lea sites in this session's batches (13 head batches + 2 inner
  batches, 76 candidates pd-verified incl. census-only).
- **Merge-rule caveat (count is an upper bound):** 245 of 2,466 merged
  begins are not 16B-aligned (prev-byte 0xc3/0xcc splits). Some are true
  entries (vtable-backed dtors above), many are likely cold chunks of the
  preceding function (cf. agents 078/079). Two tabled Oodle entries begin
  with redundant segment-prefix runs (0x1466662a0: 8×0x3e; census-only
  0x1466ae280: 7×0x36) — r2 decodes them coherently after the prefixes;
  treat exact boundaries with care. All other tabled rows start at
  16B-aligned begins verified by direct `pd`.
- **Size ≠ family (counterexamples here):** 47B @0x1466657c0 = Oodle
  alloc-disabled callback (unwind 0x148c2f424, same as the 47B lazy-getter
  template elsewhere — body/callee differ completely); 88B/78B = ICU
  deleting-destructor shapes calling a `ret 0` stub, not sized delete;
  41B <Decimal> markers are not lazy getters. Always key on unwind + callee
  + body shape.
- **Thunk trio rows have no .pdata record** (0x14666b6c0/e0/700): sizes are
  the 0x20 stride to the next thunk, not .pdata sizes — marked `*`.
- Only 41 of 2,466 merged functions are tabled (76 candidates pd-verified);
  family claims rest on 1–3 verified twins each plus census, not exhaustive
  per-function reads. Residual ~2,425 functions are census-only, including
  the entire unanchored gap 0x14664e8b0–0x146665720.
