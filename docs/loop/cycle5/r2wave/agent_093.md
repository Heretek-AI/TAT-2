# agent_093 — slice 0x1467d19c2..0x1468ef614 (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (VA 0x149713000, fileoff 0x936d200, size 0x5d4c00,
12B records; VA = 0x140000000+RVA), merge chained chunks splitting on
prev-byte 0xcc/0xc3, r2 `af`+`pd` verify heads (35 insns) and lea sites.
**0 aa-seeds in slice** (aflj.json ∩ slice = ∅).

## Census

- Raw `.pdata` begins in slice: **4,217**
- Blind-merged (prev.end==begin): 2,180 functions
- **cc/c3-split merged: 2,629 functions** (raw begins by prev byte:
  0xcc ×2,173, 0x00 ×489, 0xc3 ×451, other ×600)
- Size histogram (split): <32B ×146, 32–63 ×284, 64–127 ×464,
  128–255 ×618, 256–511 ×531, 512–1k ×364, 1k–4k ×214, >4k ×8
- Straddle-in (agent_092 owns): `0x1467d1660` (992B split group,
  ends 0x1467d1a40, exactly the first in-slice begin)
- Straddle-out (hand to agent_094): `0x1468ef5b0` (464B split,
  ends 0x1468ef780, `crypto\evp\evp_enc.c` string inside)
- **Caution:** split entry `0x14682abf0` is 62,361B (two raw records:
  60B + 0xf2e5B, no `cc`≥4 run inside) — do not trust as one function
  without interior analysis;`af` also overextends the small libtiff
  wrappers (e.g. `0x1468689c0` 47B in .pdata vs 116B in r2 `af`).
  Sizes below are .pdata cc/c3-split sizes throughout.

## Family identification (evidence-backed)

This slice is four third-party image/crypto libraries in linker order,
identified by self-naming `lea` strings (all tabled ones r2-verified):

1. **OpenEXR (IlmImf)** ~0x1467d19c2–0x1467fc000: deep scanline/tiled
   input (`CompositeDeepScanLine`, `TiledInputFile`,
   `DeepScanLineInputFile`), PIZ/RLE/Huffman codecs, preview,
   header attributes (`dataWindow`/`displayWindow`/`channels`/`chlist`).
   Security cookie `[0x149345ec0]` in C++ bodies; exception pattern
   `lea rdx,msg; call 0x146e82d10/0x146e85c90; lea rdx,[0x14915a490|0x14915a520];
   call _CxxThrowException`.
2. **libjpeg-turbo 3.0.0 (build 20230801)** ~0x1467fc000–0x14685d000:
   `tj3Compress8`/`tj3Decompress8`/`tj3DecompressHeader`/`tjCompress2`
   wrappers (TLS error buffer via `gs:[0x58]`, base 0xe80), version
   string at `0x146802910`, then SIMD kernels with in-text constant
   tables (byte-scan "strings" there are mostly table false positives).
3. **libtiff** ~0x14685dd70–0x14689dc00: `TIFF*` strip/tile/tag API,
   JPEG/LZW/CCITT/OJPEG/SGILog/PixarLog codecs, ZIP codec on zlib
   1.2.8 (`0x14688a190`). UE caller `0x141536d60` (agent_019) calls
   into it: `0x146868860`, `0x1468689f0`, `0x1468603b0` (edx=0x11c).
4. **OpenSSL 1.1.1t** 0x14689dc00–end of slice (continues into
   agent_094): `ssl\ssl_lib.c`, `ssl\statem\*.c`, `ssl\tls13_enc.c`,
   `crypto\stack\stack.c`, `crypto\x509\*.c`, `crypto\evp\*.c`;
   full depot path `d:\w\depot\depot\3rdparty\openssl\source\openssl-1.1.1t\ssl\packet_local.h`
   in strings. C bodies use `__chkstk` 0x146e757c0 probe pattern.

## Verified table (r2 af+pd heads, lea sites re-verified by pd)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x1467d1a40 | 379 | pdf full: pushes r12–r15; `div r10` mod over `[r8+0x100]` array; alloc call 0x14512d210; sets vptr `[rdi]=0x148989130` or `0x148989118` by branch, fields +0x10/+0x18/+0x20/+0x24/+0x28 | vptrs @0x148989118/130 | OpenEXR deep-scanline part/chunk factory (vtable-pair selector) | med (shape) |
| 0x1467d1bc0 | 957 | `test byte [reg],0xf` alignment gates ×4; punpcklwd/punpckhwd/punpckldq interleave of 4 streams; movdqu vs movntdq variants | — | SIMD 4-stream interleave/deinterleave kernel (OpenEXR half/float) | med (shape) |
| 0x1467d2320 | 855 | cookie; lea@+0x1d9 `lea rdx,[0x1489890f0]`→call 0x146e85c90→throw via [0x14915a520] | `Unexpected data block length.`, `Invalid scan line ` | OpenEXR deep-data chunk reader | med-high fam |
| 0x1467d2680 | 623 | cookie; sub rsp,0x290; lea@+0x1e1→throw via [0x14915a490] | `Tried to read scan line outside the image file's data window.` | OpenEXR InputFile/Part scanline read | **high fam** |
| 0x1467d4140 | 1442 | cookie; lea@+0x4fe/+0x527 throw blocks | `Tile size too large for OpenEXR format`, `File is not a regular tiled image.` | OpenEXR TiledInputFile tile read | **high fam** |
| 0x1467d7920 | 4049 | cookie; lea@+0xf98 | `Cannot composite scanline: total sample count… CompositeDeepScanLine::setMaximumSampleCount` | **CompositeDeepScanLine composite** | **high** |
| 0x1467db650 | 1856 | cookie; lea@+0x443 ×3 chained ostream-style calls 0x141d494d0, `mov edx,0x7fffffff` | `This version of the library does not`, `support the allocation of data with size  > ` | OpenEXR deep allocation-size guard | med |
| 0x1467e14d0 | 1622 | cookie; lea@+0x5a7→throw via [0x14915a520] | `PIZ compressed data too short`, `Error in header for PIZ-compressed data…` | Imf PIZ decompressor | **high fam** |
| 0x1467e42f0 | 60 | sub rsp,0x98; cookie; lea@+0x19→ctor 0x146e85c90→`_CxxThrowException` | `Error in Huffman-encoded data (invalid code).` | Imf Huffman decode error thrower (tiny) | **high fam** |
| 0x1467e8490 | 572 | `[rcx+0x90]=lea 0x1467e8920` (fn ptr field), `[rdi]=-1` where rdi=[rcx+0x88]; lea@+0xe1 error fmt call 0x1467e8360 | `Unable to open file for read`, `%s: (%lld) %s` | OpenEXR file-input open/ctor | med |
| 0x1467ebd10 | 427 | cookie; `cmp [rdx+0x30],0`; lea@+0x46 `lea r9,"dataWindow"`, edx=0xe, call `[rbx+0x48]` (dup-attr error vcall) | `dataWindow`, `Duplicate copy of required attribute '%s' encountered`, `box2i` | Imf header attr reader: dataWindow (box2i) | **high** |
| 0x1467ebec0 | 427 | byte-twin of above: `cmp [rdx+0x38],0`, lea@+0x46 | `displayWindow`, same dup-attr string, `box2i` | Imf header attr reader: displayWindow (box2i) | **high** |
| 0x1467ec510 | 3308 | cookie, mov rbp,rsp; switch case 99: lea@+0x5a `lea rdx,"channels"`→call 0x146e82a00 | `channels`, `Duplicate copy of required attribute 'channels' encountered`, `chlist` | Imf header channels (chlist) parser, large switch | **high** |
| 0x1467ef450 | 593 | sub rsp,0x68; lea@+0xf `lea r8,` edx=3 then `jmp [rcx+0x40]` error vcall; second gate on `[rdx+0x30]` | `Missing required channels attribute to validate against`, `…but data window not set…` | Imf validateChannelList | **high** |
| 0x1467fc6d0 | 850 | lea@+0x4c `lea r14,"tj3Compress8"`; `gs:[0x58]`+0xe80 TLS index; call 0x1467e8420 | `tj3Compress8`, `%s(): Invalid handle` | **tj3Compress8** | **high** |
| 0x1467fca30 | 1705 | same TLS/error shape; lea@+0x4a | `tj3Decompress8`, `%s(): Invalid handle` | **tj3Decompress8** | **high** |
| 0x1467fd0e0 | 503 | lea@+0x38 `lea rsi,"tj3DecompressHeader"`; same TLS shape | `tj3DecompressHeader`, `%s(): Invalid handle` | **tj3DecompressHeader** | **high** |
| 0x1467fdb80 | 406 | lea@+0x37 `lea rsi,"tjCompress2"`; same TLS shape | `tjCompress2`, `%s(): Invalid handle` | **tjCompress2** (legacy API) | **high** |
| 0x146802910 | 345 | builds method table at `[rcx+0x1a0]`: +0=0x146802ca0, +8=0x146802a70, +0x10=0x146802660; lea@+0x13e stores version str at [rdi+0x30] | `libjpeg-turbo version 3.0.0 (build 20230801)` | tj handle/method-table init (version setter) | med-high |
| 0x1468603b0 | 33 | stores edx/r8/r9 to stack varargs area; `lea r8,[var]`; call 0x1468603e0; ret. UE caller (agent_019) passes edx=0x11c | — | TIFFGetField-style fixed-arg tag getter wrapper (tag 284 from UE) | med |
| 0x1468603e0 | 1710 | call 0x14685e5b0 first; tag switch (cases 255…276+ at +0x6c); lea@+0x13c error via [rbx+0x438] | `Cannot get "Predictor" tag as plugin is not configured` | TIFFVGetField tag dispatcher | med-high |
| 0x146868860 | 341 | `cmp word [rcx+0x9a],1`, +0x6a==6, +0x72==3 gates; calls 0x1468603b0 (edx=0x212); lea@+0xac ×2→call 0x146860cb0. UE-called (agent_019) | `TIFFScanlineSize64` | **TIFFScanlineSize64** | **high** |
| 0x1468689c0 | 47 | `mov edx,[rcx+0x4c]; cmp [rcx+0x74],edx; cmovbe edx,[rcx+0x74]`; call 0x146868a30; lea@+0x18; tail jmp 0x146860a90 | `TIFFStripSize` | **TIFFStripSize** | **high** |
| 0x1468689f0 | 15* | *no .pdata record: identical 3-insn clamp as 0x1468689c0 then `jmp 0x146868a30` (no call/report tail); int3 at +0xf. UE-called (agent_019) | — | TIFFStripSize shared core tail entry (unrecorded) | **high shape** |
| 0x146868a00 | 37 | push rbx; call 0x146868a30; lea@+0xe `lea r8,"TIFFVStripSize"`; tail jmp 0x146860a90 | `TIFFVStripSize` | **TIFFVStripSize** | **high** |
| 0x146868e20 | 263 | loads [rcx+0x54/58/5c], -1 fallbacks to +0x48/4c/50, zero gates | `TIFFNumberOfTiles` (lea@+0xac) | **TIFFNumberOfTiles** | **high** |
| 0x146869030 | 40 | `mov edx,[rcx+0x58]`; call 0x146869070; lea@+0x11; tail jmp 0x146860a90 | `TIFFTileSize` | **TIFFTileSize** → TIFFVTileSize64 core 0x146869070 | **high** |
| 0x146871a20 | 1160 | `test [rcx+0x10],0x20000`; call 0x1468625b0; lea@+0x50; calls 0x1468689c0 | `TIFFFillStrip`, `Too large strip byte count %I64u…` | **TIFFFillStrip** | **high** |
| 0x146872450 | 235 | call 0x146872540 (-1 check); `[rdi+0x68]==1` gate; lea@+0x50→call 0x146872790 | `TIFFReadEncodedStrip` | **TIFFReadEncodedStrip** | **high** |
| 0x1468769f0 | 1174 | `[rcx+0x3d0]` codec state; call [rcx+0x348]; lea@+0x119 with `lea rdx,"JPEGPreDecode"`→call 0x146874170 | `Improper JPEG strip/tile size, expected %dx%d, got %dx%d`, `JPEGPreDecode` | libtiff JPEGPreDecode | **high** |
| 0x146879520 | 11679 | arg spill prologue; `cmp [rcx+0xc],0`; vcall [rdi+0x370]; lea@+0x6e | `Error post-encoding before directory write`, `TIFFWriteDirectorySec` | **TIFFWriteDirectorySec** | **high** |
| 0x14688a190 | 185 | `[rcx+0x3d0]` codec; lea@+0x45 `lea rdx,"1.2.8"`→call 0x146504f20; lea@+0x7b | `1.2.8`, `ZIPSetupDecode` | libtiff ZIPSetupDecode (zlib 1.2.8) | **high** |
| 0x14689dc00 | 52 | `mov eax,0x38; call __chkstk 0x146e757c0; sub rsp,rax`; lea@+0xd; edx=0xc5, [var]=0xeae (3758) | `ssl\ssl_lib.c` | OpenSSL ssl_lib.c:3758 error stub | **high fam** |
| 0x14689f350 | 930 | `lock xadd [rcx+0x5c8],eax` refcount dec, `jg` exit; frees [rcx+0xd0] etc; lea@+0xfb r8d=0x49e (1182) | `ssl\ssl_lib.c` | SSL free/release (refcount at +0x5c8) — SSL_free shape | med |
| 0x1468a8a00 | 373 | __chkstk; lea@+0x2a then `strncmp` import chain SUITEB128ONLY→… sets [rdi+0x1c] bits | `SUITEB128ONLY`, `SUITEB128C2`, `SUITEB128` | OpenSSL ssl_ciph suite-name parser | med-high |
| 0x1468b1b50 | 2026 | __chkstk 0x160; cookie; lea@+0xa5 r8d=0x1b8 (440)→call 0x1468a65b0 | `ssl\tls13_enc.c` | OpenSSL tls13_enc.c:440 body | med |
| 0x1468b2340 | 77 | __chkstk 0x58; builds arg block, `lea r9,"finished"`, [var]=8; call 0x1468b2c10 | `finished` | TLS1.3 key-schedule label wrapper ("finished") | med |
| 0x1468d01a0 | 3591 | __chkstk 0x110; cookie; lea@+0xd9a `strncmp` ×3 chain GET→POST→HEAD | `GET `, `POST `, `HEAD ` | OpenSSL record-layer plaintext-HTTP detect (GET/POST/HEAD on TLS port) | med |
| 0x1468df730 | 307 | __chkstk; lea@+0x24→call 0x1468f8360 (alloc); null→error lea@+0x3b [var]=0x51 | `crypto\stack\stack.c` | OPENSSL_sk_new-style stack alloc | med-low |
| 0x1468ea230 | 53 | __chkstk 0x38; `lea rdx,"CERTIFICATE"`; `lea rcx,[0x1468e9210]`; call 0x14690e600 | `CERTIFICATE` | X509 PEM/label lookup wrapper | med |

## Shared knowledge (reuse freely)

- **Family map (this slice):** OpenEXR IlmImf (deep/tiled/scanline,
  PIZ/RLE/Huffman) → libjpeg-turbo 3.0.0 `tj3*` → libtiff (incl.
  JPEG/LZW/CCITT/SGILog/PixarLog/ZIP-on-zlib-1.2.8) → OpenSSL 1.1.1t
  (`ssl\*.c` then `crypto\*.c`, continues past slice end). Transitions
  by first self-naming string: tj ≤0x1467fc6d0, TIFF ≤0x14685dd70
  (`Tag ` funcs), ssl at 0x14689dc00. Neighbors 092/094: same
  libraries likely continue on both sides.
- **OpenSSL `__chkstk` anchor (INDEX):** C bodies here use
  `mov eax,N; call 0x146e757c0; sub rsp,rax` — r2-verified at
  0x14689dc05, 0x14689f35f, 0x1468a815, 0x1468b2345, 0x1468df73f,
  0x1468ea235, 0x1468d01bd. No CVar/FName/quintet/UClass/pure-virtual/
  shared-tail (0x146e75dac) anchors appeared in any sampled head.
- **libtiff wrapper cluster** 0x146868830–0x146869070: 37–47B wrappers
  share the shape `clamp edx=min([rcx+0x4c],[rcx+0x74]) (cmovbe);
  call/jmp core; lea r8,"TIFF<Name>"; tail jmp 0x146860a90`.
  Members verified: TIFFStripSize 0x1468689c0, TIFFVStripSize
  0x146868a00, TIFFTileSize 0x146869030→core 0x146869070.
  **0x1468689f0 is an unrecorded 15B tail entry** (same clamp, jmp
  core 0x146868a30) with no .pdata record — called directly by UE
  code at 0x141536d60 (agent_019). `af` merges these int3-separated
  wrappers; .pdata split sizes are authoritative.
- **UE→libtiff xref (agent_019 @0x141536d60):** calls
  TIFFScanlineSize64 `0x146868860`, tail `0x1468689f0`, and tag getter
  `0x1468603b0` with edx=0x11c (284). UE image/texture code links
  libtiff directly — reuse for other TIFF users in lower slices.
- **libjpeg-turbo tj wrapper shape:** `lea r14/rsi,"tj3…"` +
  `mov rax,gs:[0x58]; ecx=0xe80+[rax+rdx*8]` TLS error-buffer index +
  `lea r9,"%s(): Invalid handle"` + call 0x1467e8420. Verified ×4.
- **OpenEXR throw pattern:** `lea rdx,msg; lea rcx,[stack];
  call 0x146e82d10|0x146e85c90; lea rdx,[0x14915a490|0x14915a520];
  call _CxxThrowException` (r2 `sub.VCRUNTIME140.dll__CxxThrowException`
  at 0x1467e1a94/0x1467e4326). The two .data globals are the throw-info
  pair. Cookie `[0x149345ec0]` throughout.
- **Clone pair:** 0x1467ebd10/0x1467ebec0 are 427B byte-twins differing
  only in attr name (`dataWindow`@+0x30 vs `displayWindow`@+0x38) —
  size equality ≠ identity; check the lea.

## Honest negatives

- No gameplay or `TAT.hpp` names provable: grep of TAT.hpp for
  `TIFFScanlineSize64|tj3Compress8|CompositeDeepScanLine` = 0 hits.
  All candidates are third-party library names from their own strings.
- Byte-scan lea discovery is unaligned and produces false positives
  (SIMD constant tables in the libjpeg region read as garbage
  "strings", e.g. around 0x14682abf0/0x14683b070); every tabled lea
  was re-verified with r2 `pd` at the lea site. Family ranges beyond
  tabled rows rest on the byte scan only.
- The 62,361B split record at 0x14682abf0 and c3-split cold chunks in
  the libjpeg SIMD region (e.g. 0x1467fc1e5) were not tabled — interior
  structure unverified, `af` fabricates functions there.
- Specific OpenSSL/OpenEXR internal names (SSL_free shape, sk_new,
  HTTP-detect) are descriptive candidates from shape+strings, not
  symbol-proven; only the lea-quoted names are high confidence.
