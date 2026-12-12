# agent_090 — slice 0x1464784cc..0x14659611e (wave 5, final)

Binary (READ-ONLY): "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Slice row: `agent_090 | 0x1464784cc | 0x14659611e | 1 aa-seed` (SLICES.md).
Method (waves 1–4 validated, INDEX): enumerate `.pdata` begins in slice via python
`struct` (section VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12-byte
records begin/end/unwind; VA = 0x140000000+RVA), merge chained chunks
(`prev.end == begin`) but SPLIT when the byte before a begin is `0xcc`/`0xc3`;
cover aflj seeds ∩ slice; `timeout 120 r2 -q -e scr.color=0 -c 'aa; …pd…'` verify
(8 batches: 43 tabled heads `pd 35–40` or `pd 12` for tiny bodies + inner lea-site
`pd 6` spot-checks for giants). A python RIP-relative `lea` byte-scan (UTF-8 and
UTF-16LE `.rdata` targets) plus a raw `e8` call scan were used only to *select*
candidates and for census counts; every string claimed below without a "(bs)"
flag was printed inline by r2 `pd` at its lea site in this session (wide strings
resolve inline in r2 output; the ASCII-only `strings.txt` caveat per INDEX
applies — many registration names here are UTF-16LE). Sizes are merged `.pdata`
sizes. Size ≠ family: family claims key on unwind + callee + body shape.

## Census

- Slice size 1,170,514 B (0x11dc52).
- Raw `.pdata` begins in slice: **5,723** (prev-byte top: 0xcc ×3,329, 0xc3 ×490).
- cc/c3-split merged: **3,823 functions** (upper bound — see merge caveat),
  1,099,787 B total. Size histogram: <32B ×215, 32–63 ×646, 64–127 ×894,
  128–255 ×899, 256–511 ×652, 512–1k ×343, 1k–4k ×165, >4k ×9.
  Dominant sizes: 47B ×122, 88B ×56, 78B ×55, 52B ×43, 174B ×30, 53B ×30,
  55B ×29, 166B ×26, 328B ×14, 167B ×9, 296B ×6. Largest: 0x146537860 (9,816B),
  0x1464bf400 (9,250B, tabled), 0x146539ec0 (7,580B).
- aa-seeds ∩ slice: **1** — `0x1465071b0`, tabled below. It is *not* a `.pdata`
  begin (see its row).
- Straddle-in (owner agent_089, not tabled here): `0x1464784b0–0x14647867d`
  crosses slice lo (0x1464784cc).
- Straddle-out (hand to agent_091, not tabled here): `0x146595f00` (738B,
  ends 0x1465961e2) crosses slice hi (0x14659611e).
- Lea byte-scan (selection only): 1,663 lea-string hits, 1,471 with
  ≥90%-printable-ASCII text across ~594 merged owners. Theme buckets by VA:
  ImgMedia/EXR head, MediaCompositing+MediaPlate+HoldoutComposite, WmfMedia,
  Tcp/UdpMessaging, ActorSequence/AssetTags/ChunkDownloader, WebMMedia,
  WorldMetricsCore/CsvMetrics, zlib inflate, ICU4C data accessors (tail).
  Garbled short targets (e.g. `` `yHF ``, `pIHF`, `$&3`) are vtable/descriptor
  pointers, not strings — excluded from all rows.

## Slice identity

No TAT gameplay code. Six stacked UE plugin/library blocks in VA order:
(1) **ImgMedia** (`FImgMediaFactoryModule`, EXR GPU reader, image-sequence
player); (2) **MediaCompositing / MediaPlate / HoldoutComposite**
(MovieSceneMedia* classes, MediaPlateComponent, holdout shader types);
(3) **WmfMedia** (Windows Media Foundation hardware video decoding, codec/
extension tables); (4) **TcpMessaging + UdpMessaging** transport status/socket
bodies; (5) **ActorSequence, AssetTags, ChunkDownloader, WebMMedia,
WorldMetricsCore, CsvMetrics** (174B registration run + WebM player + metrics
pure-virtuals); (6) **zlib inflate + ICU4C** (`icudt64l-*` data accessors,
collation/timezone/calendar/zoneinfo) filling the tail to the .text end.
`tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep = **0 hits** for
ImgMedia/MediaPlate/HoldoutComposite/WmfMedia/TcpMessaging/UdpMessaging/
AssetTagsSubsystem/ChunkDownloader/WebMMedia/WorldMetrics/ActorSequence
(the dump contains no "Media" hits at all). Candidate names below are anchored
to in-binary strings/library shapes only — consistent with wave-1's honest
default (INDEX).

## Verified table (43 rows; ✓ = r2-printed at lea site, (bs) = byte-scan only)

| addr | size | evidence (r2 pd) | strings | candidate name | conf |
|---|---|---|---|---|---|
| 0x14647af70 | 1107 | cookie `[0x149345ec0]`; vptr `lea rax,[0x148716f30]` → `[rcx]`; `EnterCriticalSection` import on `[rcx+0xf0]`; calls 0x141a3c550/0x14100b480 early; inner ✓ `lea rdx,"DeletePooledBuffers"` @0x14647b087 ("GraphTask" @0x14647b24f (bs)) | DeletePooledBuffers | pooled-buffer deletion task body (ImgMedia EXR reader region; identity beyond string unproven) | string: high / name: low |
| 0x14647c890 | 1778 | cookie; frame `lea rbp,[r11-0x1b8]`, `sub rsp,0x2a0`; `call 0x142c0ae70` early; inner ✓ `lea rcx,"ExrTextureSwizzle"` @0x14647c95b ("FExrImgMediaReaderGpu_TileDesc" @0x14647cb3d (bs)) | ExrTextureSwizzle; FExrImgMediaReaderGpu_TileDesc (bs) | EXR GPU texture-swizzle/tile helper | string: high / name: low-med |
| 0x14647e8b0 | 1229 | cookie; `lea rax,"ExrReaderGpu.UploadBuffer"` @+0x69 ✓ → descriptor block, `mov ecx,0x10502`, `call 0x142b04070`; inner "ExrReaderGpu.DestBuffer" @0x14647ead8 (bs) | ExrReaderGpu.UploadBuffer; ExrReaderGpu.DestBuffer (bs) | EXR GPU reader upload-buffer descriptor setup | string: high / name: med-low |
| 0x146480460 | 1858 | cookie; refcount `lock inc [rcx+0xc]` ×2 early; `EnterCriticalSection` on `[r14+0xf0]`; inner ✓ `lea rdx,"CreatePooledBuffer"` @0x1464808a7 ("GraphTask" (bs)) | CreatePooledBuffer; GraphTask (bs) | pooled-buffer creation task body (twin idiom to 0x14647af70) | string: high / name: low-med |
| 0x146480c20 | 2017 | full prologue, `lea rbp,[rsp-0x440]`, `sub rsp,0x540`, cookie; lea `"_icvfx_"` @0x146480c77 ✓ ("_incamera" (bs)); cold chunk @0x146481401 (pd 20 ✓, jumps back to 0x146480de3) contains the CVar block: `mov rcx,[0x14937e3d0]` @0x146481432, null → `call 0x140fdae60`, `lea rdx,"r.ViewTextureMipBias.Offset"` @0x14648144d ✓, `call [rax+0xb8]` ("…Min" @0x1464814bc (bs)) | _icvfx_; r.ViewTextureMipBias.Offset (.Min (bs)) | unnamed large ImgMedia-region body performing CVar lookups via its cold chunk — name unproven | CVar block: high / name: low |
| 0x1464814f0 | 1333 | TLS token head ✓: `mov rax,gs:[0x58]`; `mov ecx,0xfa4`; `cmp [0x1496cd9cc],eax` guard; inner ✓ `lea rdx,"r.MaxAnisotropy"` @0x1464819c8 → `call [rax+0xb8]`, then `call [rdx+0xb0]` on result | r.MaxAnisotropy | CVar-driven texture/sampler helper (MaxAnisotropy lookup) | string/behavior: high / name: low |
| 0x146489120 | 69 | `push rbx; sub rsp,0x20`; zero `[rdx]`; `lea rdx,"not implemented yet"` @+0x1b ✓; `lea rdx,"\n"` ✓; `call 0x140fa6d90` | not implemented yet | not-implemented stub (ImgMedia player surface) | string: high / name: med-low |
| 0x14648b140 | 2812 | prologue saves r8/rdx args; `call 0x146486680` early; inner ✓ info block: `lea rdx,"    Format: %s\n"` @0x14648ba7f ("Image Sequence", Dimension/Compression/Frames/Frame Rate lines @0x14648ba10… (bs)) | Image Sequence (bs); Format/Dimension/Compression/Frames/Frame Rate (Format ✓, rest (bs)) | image-sequence media-info dumper | string: high / name: med-low |
| 0x146493820 | 990 | cookie, `sub rsp,0x108`; `lea rdx,"://"` early ✓; `lea rax,"NoSchemeFound"` @+0x9a ✓; inner ✓ `lea r9,"The URI scheme '{0}' is not supported"` @0x146493a3d ("FImgMediaFactoryModule", "No URI scheme found", "SchemeNotSupported" (bs)) | NoSchemeFound; The URI scheme '{0}' is not supported; FImgMediaFactoryModule (bs) | `FImgMediaFactoryModule` URI-scheme validation | string: high / candidate: med-high |
| 0x146494150 | 167 | 167B UClass variant: guard `[0x1496cda80]` null-test; lea `"ImgMediaSettings"` ✓, `"/Script/ImgMediaFactory"` ✓, `"Engine"` @0x1470060a8 ✓; tail `call 0x1412243b0`; unwind `0x148c4d758` | ImgMediaSettings; /Script/ImgMediaFactory; Engine | UClass registration stub (`UImgMediaSettings`, 167B variant) | string: high / family: med-high |
| 0x1464940f0 | 47 | lazy singleton: test `[0x1496cda88]`; if null `lea rdx,[0x148717760]` (descriptor, no string), `lea rcx,[0x1496cda88]`, `call 0x141350bd0`; reload, ret | — (descriptor ptr only) | 47B lazy-singleton getter, callee `0x141350bd0` variant (cf. INDEX 320/5e0/8e0/d60) | function: high / name: none |
| 0x1464945b0 | 55 | pd 12 (entire body): test `[0x1496cdb20]`; null → `call 0x146495d30`, `mov rdx,rax`, `lea r8,"MovieSceneMediaSectionParams"` ✓, `lea rcx,[0x146495570]` (builder), `call 0x141357390`, store `[0x1496cdb20]` | MovieSceneMediaSectionParams (UTF-16LE) | 55B named lazy-getter (MovieSceneMediaSectionParams) | string/behavior: high / symbol: low |
| 0x146495090 | 174 | guard `[0x1496cdb48]` null-test; lea `"MovieSceneMediaPlayerPropertySection"` ✓, `"/Script/MediaCompositing"` ✓, `"Engine"` ✓; tail `call 0x1412243b0`; unwind `0x148c4d758` | MovieSceneMediaPlayerPropertySection; /Script/MediaCompositing; Engine | UClass registration stub (`UMovieSceneMediaPlayerPropertySection`) | string: high / family: med-high |
| 0x14649a4e0 | 174 | guard `[0x1496cdc18]` null-test; lea `"MediaPlateComponent"` ✓, `"/Script/MediaPlate"` ✓, `"Engine"` ✓; tail `call 0x1412243b0` in head sample; unwind `0x148c4d758` | MediaPlateComponent; /Script/MediaPlate; Engine | UClass registration stub (`UMediaPlateComponent`) | string: high / family: med-high |
| 0x14649bb90 | 981 | prologue + cookie; lea `"NewObject with empty name can't be used…"` @0x1470361e0 ✓ head; inner ✓ `lea rcx,"&UMediaPlateComponent::OnMediaOpened"` @0x14649bc7f ("OnMediaEnd/Resumed/Suspended" @0x14649bd2f… (bs)) | &UMediaPlateComponent::OnMediaOpened; OnMediaEnd/Resumed/Suspended (bs) | `UMediaPlateComponent` delegate-binding setup (OnMedia* handlers) | string: high / name: med-low |
| 0x14649f560 | 310 | `call 0x14117de60` early; lea `"HoldoutComposite"` ✓, `"Shaders"` ✓, `"/Plugin/HoldoutComposite"` ✓ in head | HoldoutComposite; Shaders; /Plugin/HoldoutComposite | HoldoutComposite shader-directory registration helper | string: high / name: med |
| 0x1464a23d0 | 296 | TLS head ✓ (`gs:[0x58]`, `ecx=0xfa4`); `lea rdx,"MainPS"` ✓; `lea r9,"FHoldoutCompositeSSRInputShader"` @0x1464a2464 ✓; calls 0x146e75e6c/0x1464a29e0/0x1464a50c0 in head sample ("/Plugin/HoldoutComposite/Private/HoldoutCompositeSSRInput.usf" (bs)) | MainPS; FHoldoutCompositeSSRInputShader; …SSRInput.usf (bs) | shader-type registration (`FHoldoutCompositeSSRInputShader`, 296B family) | string: high / family: med-high |
| 0x1464a4e20 | 328 | lazy shader-static: `movzx eax,byte [0x1496cdeef]`; `test al,2`; `or al,2`; lea `"FHoldoutCompositeDilateShader"` ✓; lea `"BASE"` @+0x97 ✓ | FHoldoutCompositeDilateShader; BASE | 328B shader-type static (`FHoldoutCompositeDilateShader`) | string: high / family: med-high |
| 0x1464a5d10 | 166 | `movsxd rdi,[rdx+8]`; lea `"CustomSampler"` ✓, `"SamplerState"` ✓; `call 0x140fd5fa0` (grow-callee) in head | CustomSampler; SamplerState | 166B shader-param appender (HoldoutComposite param table) | string: high / family: high |
| 0x1464bf400 | 9250 | saves args, `sub rsp,0x50`; head lea `"Null"` ✓, `"Jpeg"` ✓, `"MPEG-2 Transport"` ✓ (cmp/jmp dispatch); inner ✓ `lea rdx,"RGB24"` @0x1464bf548 → `call 0x140fa3b10`, `jmp 0x1464c180a` tail; inner ✓ `"Intel DVI ADPCM"` @0x1464c0092 (next insn `"Videologic ADPCM"` ✓) — dozens of codec names (bs) | Null; Jpeg; MPEG-2 Transport; RGB24; Intel DVI ADPCM (+ ~100 codec/FOURCC names (bs)) | FOURCC/codec-name lookup giant (WmfMedia-region table builder) | string: high / behavior: med / name: low |
| 0x1464c23a0 | 167 | 167B UClass variant: guard `[0x1496ced98]`; lea `"WmfMediaSettings"` ✓, `"/Script/WmfMediaFactory"` ✓, `"Engine"` ✓; tail `call 0x1412243b0`; unwind `0x148c4d758` | WmfMediaSettings; /Script/WmfMediaFactory; Engine | UClass registration stub (`UWmfMediaSettings`, 167B variant) | string: high / family: med-high |
| 0x1464c2e80 | 3196 | prologue `push rbp; mov rbp,rsp; sub rsp,0x58`; head lea `"3g2"` @+0x13 ✓; inner ✓ `lea rdx,"adts"` @0x1464c3092 ("3gp2/3gpp/m2ts/sami/audcap" @0x1464c2f69… (bs)) | 3g2; adts; 3gp2/3gpp/m2ts/sami/audcap (bs) | WmfMedia supported-extension list builder | string: high / name: med-low |
| 0x1464abbf0 | 7334 | prologue saves; head lea `"Stream %i\n"` @+0x82 ✓ → `call 0x140faff50`; inner ✓ `lea r9,"Unnamed Track (Stream {0})"` @0x1464ad67e | Stream %i; Unnamed Track (Stream {0}) | media stream enumeration/report helper (WmfMedia-adjacent; identity beyond strings unproven) | string: high / name: low |
| 0x1464c3ec0 | 346 | head lea `"TCPMESSAGING"` ✓, `"STATUS"` ✓, `"Protocol Version: %d"` ✓, `"Message Bridge: Initialized, but disabled"` / `"…and enabled"` / `"…Not initialized."` ✓ | TCPMESSAGING; STATUS; Protocol Version: %d; Message Bridge: … | TcpMessaging status/bridge-state reporter | string: high / candidate: med |
| 0x1464c5400 | 770 | prologue `sub rsp,0x90`; lea `"FTcpMessageTransport.RemoteConnection"` @+0x1f ✓ head | FTcpMessageTransport.RemoteConnection | Tcp remote-connection helper | string: high / name: low-med |
| 0x1464ca230 | 1648 | head lea `"UDPMESSAGING"` ✓, `"STATUS"` ✓, `"Protocol Version: %i"` ✓; calls 0x1464ca040 (167B settings getter, census) in head (stats block "Total Bytes Out: %i" (bs)) | UDPMESSAGING; STATUS; Protocol Version: %i | UdpMessaging status/stats reporter (twin of TCP row) | string: high / candidate: med |
| 0x1464cf500 | 952 | head: `InitializeCriticalSection`/`SetCriticalSectionSpinCount` import calls; inner ✓ `lea rdx,"UdpMessageMulticastSocket"` @0x1464cf735 ("UdpMessageUnicastSocket", "FUdpMessageTunnel" (bs)) | UdpMessageMulticastSocket; UdpMessageUnicastSocket (bs); FUdpMessageTunnel (bs) | UDP socket/tunnel construction helper | string: high / name: low-med |
| 0x1464e30a0 | 174 | guard `[0x1496cf088]`; lea `"ActorSequence"` ✓, `"/Script/ActorSequence"` ✓, `"Engine"` ✓; tail `call 0x1412243b0`; unwind `0x148c4d758` | ActorSequence; /Script/ActorSequence; Engine | UClass registration stub (`UActorSequence`) | string: high / family: med-high |
| 0x1464e4de0 | 174 | guard `[0x1496cf1d0]`; lea `"AssetTagsSubsystem"` ✓, `"/Script/AssetTags"` ✓, `"Engine"` ✓; tail `call 0x1412243b0`; unwind `0x148c4d758` | AssetTagsSubsystem; /Script/AssetTags; Engine | UClass registration stub (`UAssetTagsSubsystem`) | string: high / family: med-high |
| 0x1464e84f0 | 533 | `__chkstk` head ✓: `mov eax,0x10110; call 0x146e757c0`; calls 0x141143500/0x1410e9f20; inner ✓ `lea rdx,"SHA1:"` @0x1464e85ff ("%02X" (bs)) | SHA1:; %02X (bs) | ChunkDownloader SHA1 hex-format helper | string: high / name: med-low |
| 0x1464e8810 | 716 | register-save prologue, `sub rsp,0xc0`; inner ✓ `lea r9,"Failed to mount {0}."` @0x1464e8913 ("FailedToMount", "ChunkDownloader" (bs)) | Failed to mount {0}.; ChunkDownloader (bs) | ChunkDownloader mount-failure reporter | string: high / name: med-low |
| 0x1464f1530 | 1691 | cookie, `sub rsp,0x1e0`; head lea `"FWebMVideoDecoder_DecodedY"` @+0x39 ✓; inner ✓ `"FWebMVideoDecoder_DecodedU"` @0x1464f163a ("…DecodedV" (bs)) | FWebMVideoDecoder_DecodedY; …DecodedU; …DecodedV (bs) | WebM decoder decoded-plane texture-sample helper | string: high / name: med-low |
| 0x1464f5090 | 980 | cookie, `sub rsp,0x118`; lea `"://"` ✓; `lea rax,"NoSchemeFound"` @+0x9f ✓ (twin idiom to 0x146493820; "FWebMMediaFactoryModule" (bs)) | NoSchemeFound; :// | `FWebMMediaFactoryModule` URI-scheme validation (module name (bs)) | string: high / candidate: med-low |
| 0x1464f8f70 | 2377 | cookie, `sub rsp,0x118`; lea `"Movies/"` ✓ head; inner ✓ `lea rdx,"UpdateMovieTexture"` @0x1464f92d0 ("InitMovieTexture", "GraphTask" (bs)) | Movies/; UpdateMovieTexture; InitMovieTexture (bs) | WebM movie-texture update helper | string: high / name: med-low |
| 0x1464fbe80 | 174 | guard `[0x1496cf508]`; lea `"WorldMetricsSubsystem"` ✓, `"/Script/WorldMetricsCore"` ✓, `"Engine"` ✓; tail `call 0x1412243b0`; unwind `0x148c4d758` | WorldMetricsSubsystem; /Script/WorldMetricsCore; Engine | UClass registration stub (`UWorldMetricsSubsystem`) | string: high / family: med-high |
| 0x1464fe1e0 | 42 | entire body (pd): `lea r9,"GetAllocatedSize"` ✓, `edx=0x19`, `lea r8,"Pure virtual not implemented (%s)"` ✓, `lea rcx,"…\WorldMetricsCore\Public\WorldMetricInterface.h"` ✓, `call 0x1410b0fb0`, `xor eax,eax; ret` | GetAllocatedSize; Pure virtual not implemented (%s); WorldMetricInterface.h | `FWorldMetricInterface::GetAllocatedSize` pure-virtual default stub | string: high / candidate: med-high |
| 0x1464fe230 | 42 | twin pd 12 (entire body incl. `ret`): same shape, `edx=0x1e`, header `…\WorldMetricsExtension.h` ✓, `call 0x1410b0fb0` | GetAllocatedSize; Pure virtual not implemented (%s); WorldMetricsExtension.h | `…Extension::GetAllocatedSize` pure-virtual default stub | string: high / candidate: med-high |
| 0x1465071b0 | — * | **aa-seed, NOT a `.pdata` begin**: pd shows `mov r8d,r8d; jmp 0x1465071c0` then `int3` pad (16B thunk). aflj "size 1211" is an `aa` over-merge across the following chunks (first real begin 0x1465071c0, 46B, unwind 0x1490bacb0) | — | jmp thunk/prelude into the chunk chain at 0x1465071c0 (zlib/ICU boundary region) | function (thunk): high / name: none |
| 0x146503370 | 6292 | register-save prologue (head, no string in 40 insns); inner ✓ `lea rax,"unknown header flags set"` @0x146503675 ("unknown compression method", "invalid window size", "incorrect header check", "header crc mismatch", "invalid block type" @0x146503477… (bs)) | unknown header flags set; +5 zlib header-error strings (bs) | zlib `inflate` header-parse path | string: high / candidate: med |
| 0x146507c40 | 1255 | register-save prologue; inner ✓ `lea rax,"invalid distance too far back"` @0x1465080a9 ("invalid literal/length code", "invalid distance code" (bs)) | invalid distance too far back; invalid literal/length code (bs) | zlib inflate inner loop (companion to 0x146503370) | string: high / candidate: med-low |
| 0x146512e30 | 304 | push-rbx…r15 prologue; inner ✓ (pd 6 @site): `lea rdx,"Countries"` @0x146512edd, `lea rax,"icudt64l-region"` ✓, `lea rcx,"icudt64l-lang"` ✓ within 6 insns | Countries; icudt64l-region; icudt64l-lang | ICU locale-data accessor (Countries/region) | string: high / name: low-med |
| 0x1465414b0 | 1995 | push-rbp…r13 prologue; head lea `"ICUDATA"` @0x146541514 ✓, `"icudt64l-"` @0x14654153b ✓; `strncmp` import call in head | ICUDATA; icudt64l- | ICU data-file name/path resolver (`udata` family) | string: high / candidate: med-low |
| 0x146592df0 | 832 | prologue saves; head lea `"metaZones"` ✓ @+0x6b, `"metazoneInfo"` ✓; calls 0x146526ec0/0x146525300/0x1465935e0 ("keyTypeData/typeMap/timezone" at callee (bs), not claimed here) | metaZones; metazoneInfo | ICU metazoneInfo accessor | string: high / name: low-med |

\* Seed row size is intentionally blank: there is no `.pdata` record at
0x1465071b0. Table order above groups by block, not strictly by VA
(0x1464abbf0 sits between the WmfMedia rows by theme; VA order in the
region is 0x1464abbf0 < 0x1464bf400 < 0x1464c23a0 < 0x1464c2e80).

## Shared knowledge (reuse freely)

- **CVar finder idiom — new vcall offset `+0xb8`** (INDEX had +0x10/+0x18/+0x38/
  +0x40/+0x98): `mov rcx,[0x14937e3d0]` (console-manager singleton); if null
  `call 0x140fdae60` (lazy-init) and reload; `mov rax,[rcx]`; `lea rdx,"<cvar>"`;
  `mov r8b,1`; `call [rax+0xb8]`; result object then `call [rdx+0xb0]` with
  `rdx=[rax]`. Verified twice this slice: `"r.ViewTextureMipBias.Offset"` at
  0x14648144d and `"r.MaxAnisotropy"` at 0x1464819c8 (pd 6 after each lea).
  Neighbor agents in the 0x14648xxxx renderer/CVar region: key on
  `[rax+0xb8]` + singleton, not the INDEX getter offsets.
- **TLS token `0xfa4`** (INDEX/shared): `mov rax,gs:[0x58]` + `mov ecx,0xfa4` +
  `[rax+rcx*8]` deref verified in heads at 0x1464814f0 and 0x1464a23d0.
- **`__chkstk` `0x146e757c0`** verified at 0x1464e84f0 head (`mov eax,0x10110;
  call 0x146e757c0`). Note: the raw `e8` byte-scan missed this call — r2 `pd`
  is authoritative; do not trust the scan count (0) for negative claims.
- **Security cookie** `[0x149345ec0]` xor-rsp in most large bodies here
  (0x14647af70, 0x14647c890, 0x146480460, 0x146480c20, 0x146493820, 0x1464f1530,
  0x1464f8f70, 0x146519c90-census) — same global as prior waves.
- **47B lazy-singleton family, callee `0x141350bd0`** (new variant vs INDEX
  0x141350320/5e0/8e0/d60): verified @0x1464940f0 (table) and @0x1464c2480
  (pd-head verified, census-only, guard `[0x1496cedb8]`). Census 47B ×122;
  raw `e8` scan also hits 0x141350320 ×27 and 0x1413508e0 ×53 slice-wide
  (scan counts may include false `e8` bytes — claim only r2-verified sites).
- **55B named lazy-getter template**: test `[global]`; if null: in-slice
  prologue call (`0x146495d30` for both MediaCompositing twins), `mov rdx,rax`,
  `lea r8,"<UTF-16LE name>"`, `lea rcx,<in-slice builder>`, finalizer
  **`0x141357390`**, store. Verified @0x1464945b0 (`MovieSceneMediaSectionParams`,
  builder 0x146495570) and twin @0x1464945f0 (`MovieSceneMediaSectionTemplate`,
  builder 0x1464999c0, pd 12 ✓, census-only). Raw scan reported 0 hits for
  the finalizer — again, r2 pd wins over the scan.
- **UClass registration stubs, 174B and 167B variants**: guard `[0x1496c…]`
  null-test; fn-ptr/descriptor block; class-name lea + `"/Script/<Module>"` +
  `"Engine"` @0x1470060a8 (same VA as agents 013/017/039/057/058/059/078);
  tail `call 0x1412243b0`; unwind **`0x148c4d758`**. Census: 174B ×30 (23 with
  unwind 0x148c4d758), 167B ×9 (verified: ImgMediaSettings @0x146494150,
  WmfMediaSettings @0x1464c23a0, TcpMessagingSettings/UdpMessagingSettings
  @0x1464c3dd0/0x1464ca040 by byte-scan shape — not tabled). Size alone ≠
  family (7 of the 174B have other unwinds and were not claimed).
- **Shader families** (HoldoutComposite + WmfMedia hardware-decoding):
  296B shader-type registrations ×6 (verified @0x1464a23d0: TLS 0xfa4 head,
  `MainPS` + type-name leas, calls into param builders); 328B lazy shader
  statics ×14 (verified @0x1464a4e20: byte-flag `[0x1496cdeef]` test/or 2,
  type-name lea); 166B param-appenders ×26 via grow-callee **`0x140fd5fa0`**
  (verified @0x1464a5d10 CustomSampler/SamplerState; also the
  `BilinearClampedSamplerUV`/`SrgbToLinear` param run @0x1464c1ee0… (bs))
  and 169B/162B variants nearby. Key on callee + param-name pair, not size.
- **Pure-virtual stub template** (WorldMetricsCore): `lea r9,"GetAllocatedSize"`,
  `edx=<line 25/30>`, `lea r8,"Pure virtual not implemented (%s)"` @0x147011fa0,
  `lea rcx,"…\WorldMetricsCore\Public\<Header>.h"`, `call 0x1410b0fb0`
  (ensure-log), `xor eax,eax; ret`. Verified @0x1464fe1e0 (WorldMetricInterface.h)
  and @0x1464fe230 (WorldMetricsExtension.h), both 42B.
- **Pooled-buffer task idiom** (ImgMedia EXR): `EnterCriticalSection` on
  `[this+0xf0]`, task-name lea (`CreatePooledBuffer`/`DeletePooledBuffers`,
  descriptor @0x146ec1c10 (bs) + `"GraphTask"` (bs)) feeding task-graph calls.
  Verified pair @0x146480460 / @0x14647af70; twin @0x14647cf90 (958B,
  `DeletePooledBuffers` (bs)) not tabled.
- **Factory URI-validation twin idiom** (ImgMedia/WebM/Wmf modules):
  cookie frame, `lea rdx,"://"` early, `NoSchemeFound` error block, inner
  `"The URI scheme '{0}' is not supported"`. Verified @0x146493820 (inner ✓)
  and @0x1464f5090; Wmf twin @0x1464c24b0 (1023B, head ✓, rest (bs)) held
  census-only. Errors are the shared `NoSchemeFound`/`SchemeNotSupported`
  @0x1482c4430/0x1482c44c8 region strings (anchors from R2_ANCHORS region).
- **Messaging status twins**: TCP @0x1464c3ec0 and UDP @0x1464ca230 share the
  `"STATUS"`/`"Protocol Version: %d|%i"` + bridge-state lea sequence; socket
  ctors @0x1464cf500 (UDP, critical-section init) and connection helper
  @0x1464c8350 (`FTcpMessageTransportConnection %s` inner ✓, census-only).
- **zlib inflate pair**: header-parse @0x146503370 (6,292B, error-string
  cluster @0x14872f178…) and inner loop @0x146507c40 (1,255B). The aa-seed
  thunk @0x1465071b0 sits between them in VA but belongs to neither begin.
- **ICU4C data-accessor family** (tail, ~0x14650e160–0x14659611e):
  accessors keyed on `icudt64l-{region,lang,curr,coll,brkitr,zone}` +
  `zoneinfo64` names with `root`/`%%Parent`/`%%ALIAS` resource walks
  (verified: Countries @0x146512e30, ICUDATA resolver @0x1465414b0,
  metazoneInfo @0x146592df0; census (bs) examples: Collator @0x146519c90
  head ✓ lea, Currencies @0x146513a10, gregorian calendar @0x14652e6b0,
  zoneinfo64 Names @0x146527460 inner ✓ lea — last two verified by inner
  pd in batch 8 but held out of the table to bound it at 43 rows).
- **Class-pointer globals** seen in guards (`.data` 0x1496c… range):
  `[0x1496cda80]` ImgMediaSettings, `[0x1496cdb20]`/`[0x1496cdb38]`
  MovieSceneMediaSectionParams/Template, `[0x1496ced98]` WmfMediaSettings,
  `[0x1496cf088]` ActorSequence, `[0x1496cf1d0]` AssetTagsSubsystem,
  `[0x1496cf508]` WorldMetricsSubsystem. Neighbor agents (089/091) in the
  registration runs should key on these.
- **Dominant raw-scan call targets** (census only, may include false `e8`):
  release helper `0x140fffa60`, alloc `0x14512d210`, sized delete
  `0x140faebf0`, grow `0x140fd5fa0` — do not name owners from counts alone.

## Honest negatives / unverified

- **No nameable TAT gameplay function in this slice.** Every string-anchored
  identity is a UE plugin (ImgMedia, MediaCompositing/MediaPlate, WmfMedia,
  Tcp/UdpMessaging, ActorSequence, AssetTags, ChunkDownloader, WebMMedia,
  WorldMetricsCore, CsvMetrics), a shader-registration family, zlib, or
  ICU4C. `TAT.hpp` grep = 0 for all checked terms. Exact upstream symbols
  beyond each function's own strings are **not** claimed.
- **Giants are head + inner-site spots only** (0x1464bf400 9,250B,
  0x1464abbf0 7,334B, 0x146503370 6,292B, 0x14648d780-census 4,892B,
  0x146537860-census 9,816B unnamed): bodies beyond the quoted heads/sites
  were not read line-by-line.
- **Byte-scan-only strings are flagged (bs) in every row.** All other quoted
  strings were r2-printed at their lea sites this session (batches in
  `/tmp/opencode/a090/b1.txt`…`b8.txt` during the session; not committed).
- **Merge-rule caveat (count is an upper bound):** 308 of 3,823 merged begins
  are not 16-byte aligned. Provable non-entries among them: the cold chunk
  @0x146481401 (pd-verified: mid-logic, jumps back to 0x146480de3 — its CVar
  block is real code but it is not a function entry), and @0x1464ff7dc
  (pd-verified epilogue fragment `mov rsi,[rsp+0x90]; add rsp,0x70; pop…`
  preceding the `"Update"` pure-virtual lea — **not** tabled as a function;
  the true `Update` stub entry is elsewhere). Several other unaligned
  "owners" in the byte-scan (e.g. 0x14648ccb6 for the ImgMediaSmartCache
  CVar names) are chunks of aligned parents and were not tabled. True
  function count is lower than 3,823; all 43 tabled rows start at
  16-byte-aligned begins verified by direct `pd` at the begin (seed row
  excepted, explicitly).
- **INDEX anchors not seen in any verified head:** FName callee `0x141135e50`,
  fn-quintet `0x141118070/7e50/79e0/7c90/7d40`, CPUID-detector shape. The raw
  `e8` scan hits shared-tail `0x146e75dac` ×48 slice-wide, but **no verified
  head in this table calls it** (nearest verified calls are to
  `0x146e75e00`/`0x146e75e6c` in the 0x146481401 cold chunk and `0x146e75e6c`
  at 0x1464a23d0 — unnamed). Absence elsewhere in the slice is not proven;
  do not claim either way from the scan.
- **`"_icvfx_"` @0x146480c77 is r2-verified but unexplained** (likely a
  shader-keyword fragment); it is not used to name 0x146480c20.
- Census-only verified-but-untabled (held out only to bound the table):
  55B twin @0x1464945f0, 47B @0x1464c2480, TcpConnection inner @0x1464c8350,
  WmfMediaFactory URI twin @0x1464c24b0, Collator @0x146519c90, zoneinfo64
  Names @0x146527460 — all pd-verified this session, identities beyond
  their strings unproven.
- Only 43 of ~3,823 merged functions are tabled (8 r2 batches); family
  claims rest on 2–5 verified twins each plus size/unwind/callee census,
  not exhaustive per-function reads. Residual ~3,780 functions are
  census-only.
