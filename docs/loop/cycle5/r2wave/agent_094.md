# agent_094 — slice 0x1468ef614..0x146a0d266 (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method (INDEX waves 1–4): `.pdata` enumerate via python `struct` (VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12B records, begins are RVAs +0x140000000); merge chained chunks (`prev.end==begin`) splitting on prev-byte 0xcc/0xc3; `timeout 120 r2 -q -e scr.color=0` batches `af`+`pd 26–28` (no Ghidra, no `aaa`, read-only). **0 aa-seeds in slice** (aflj.json ∩ slice = ∅, verified).

## Census

- Raw `.pdata` begins in slice: **5,617**
- Blind-merged (prev.end==begin): 3,135 functions
- **cc/c3-split merged: 3,818 functions** (only 10 cc-splits, 673 c3-splits — most chained links here are cold chunks, so c3 over-splitting is a live caveat, see negatives)
- Merged size histogram: <32B ×457, 32–64 ×512, 65–128 ×795, 129–256 ×897, 257–512 ×616, 513–1024 ×359, 1025–4096 ×172, >4096 ×10; median 142B, max 11,080B
- Largest: 0x1469c3230 (11,080B), 0x1469b4690 (10,629B), 0x1469aded0 (9,487B), 0x146991fa0 (7,372B), 0x1469b06c0 (6,892B)
- Straddle-in (agent_093 owns): **0x1468ef5b0–0x1468ef647** (153B; only its tail 0x33B lands in-slice — head verified here for context: `crypto\evp\evp_enc.c` line 0x23e assert via 0x1468eba90)
- Straddle-out (hand to agent_095): **0x146a0cf5f–0x146a0d4c4**
- RIP-relative `lea`→`.rdata` scan (python byte-scan, all 5,617 begins' bytes): 6,561 refs, 3,028 unique targets, 2,156 printable strings. Top targets are OpenSSL source paths: `engines\e_capi.c` ×101, `crypto\ec\ec_asn1.c` ×55, `crypto\ec\ec_lib.c` ×54, `crypto\pem\pem_lib.c` ×51, `crypto\store\loader_file.c` ×38.
- E8 call census (byte-scan): `0x146e757c0` (__chkstk) ×2,569, `0x1468eba90` (ERR helper, prev slice) ×1,397, `0x1468f83b0` ×505, `0x1468dfcb0` (prev slice) ×381, `0x1469da970` (curl failf) ×368, `0x146e75820` ×354, `0x146e82892` ×298, `0x1469daa60` (curl infof) ×263, `0x146942470` ×259.

## Family identification (evidence-backed)

This slice is **statically-linked third-party C libraries, no UE/gameplay code**:

1. **OpenSSL libcrypto** dominates 0x1468ef614–~0x1469c2xxx: `crypto\evp\evp_enc.c`, `crypto\async\async.c`, `crypto\bn\bn_ctx.c`, `crypto\sm2\sm2_pmeth.c`, `crypto\engine\eng_list.c`, `crypto\ec\*`, `crypto\rsa\*`, `crypto\x509v3\*`, `crypto\asn1\*`, `crypto\pem\pem_lib.c`. Recurring idiom: `mov eax,<framesize>; call 0x146e757c0 (__chkstk); sub rsp,rax` then error path `lea r9,"crypto\...\*.c"; mov [rsp+0x20],<line>; lea edx,[rax+X]; lea ecx,[rax+Y]; lea r8d,[rax+Z]; call 0x1468eba90` — the `rax`-relative leas fold constants through the chkstk return value; do not read them as pointers. Security cookie `[0x149345ec0]` xor rsp in large bodies (same value as agents 059/079).
2. **libcurl** dominates ~0x1469c2xxx–0x146a0d266: `Content-Type`, `Transfer-Encoding:`, `Could not resolve %s: %s`, `proxy`/`host`, `getaddrinfo` import call, `RTSP/`, IMAP `CAPABILITY`/`AUTH %s`, SMTP `SIZE %s`, FTP `RETR %s`/`CWD %s`, DICT `Failed sending DICT request`, HTTP/2 `:scheme`/`:authority`. Transition zone is 0x1469c2060..0x1469cec10 (last OpenSSL lea owner 0x1469c201c in `crypto\evp\bio_b64.c` cold chunk; first curl-string owner 0x1469cec10) — exact boundary function not isolated.
3. `grep -c "curl_\|EVP_\|PEM_\|ENGINE_" tools/ue4ss/output/CXXHeaderDump/TAT.hpp` = **0** — no provable TAT.hpp names; candidates below are descriptive/OpenSSL/libcurl-shaped, never claimed as exact symbols except where shape is diagnostic.

## Verified table (r2 af+pd heads, 26–28 insns each; sizes = .pdata merged unless noted)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x1468ef7b0 | 700 | MSVC prologue + __chkstk 0x30; if `[rcx+0x10]!=0` → `lea r9,"crypto\evp\evp_enc.c"`, line imm 0x1da, folded-constant leas, `call 0x1468eba90`, return 0 | crypto\evp\evp_enc.c | EVP encrypt-update-style body (evp_enc.c:474 assert site) | med (family) / low (exact) |
| 0x1468f7700 | 24 | `mov eax,0x28; call __chkstk; sub rsp,rax; add rsp,0x28; jmp [KERNEL32!GetCurrentThreadId]` | — (import) | thread-id thunk (CRYPTO_THREADID-style) | high (shape) |
| 0x1468fe580 | 458 (3ch) | __chkstk 0x30; `cmp rdx,rcx; jbe` else `lea r9,"crypto\async\async.c"`, line 0x142, `call 0x1468eba90`; then calls 0x1468e0330, 0x1468e0ac0 | crypto\async\async.c | OpenSSL async-job helper | med (family) |
| 0x1468f83b0 | 55 | `mov rax,[0x14933bc20]`; if rax != self (0x1468f83b0) → `jmp rax`; else tail `jmp [api-ms-win-crt-heap!free]` | — | OPENSSL_free/CRYPTO_free override dispatch | med-high |
| 0x1468f8360 | 77 | `mov rax,[0x14933bc10]`; if != self → `jmp rax`; null rcx → 0; else `[0x14933bc08]=0`, tail `jmp [api-ms-win-crt-heap!malloc]` | — | CRYPTO_malloc override dispatch | med-high |
| 0x1468eba90* | 305 (r2) | *prev-slice callee (agent_093 range), tabled as anchor: args saved; `call 0x1468eb560`; inc `[rbx+0x200]` capped `&0x8000000f`; error-ring push; 1,397 E8 hits slice-wide, always with (file,line) lea pair | — | OpenSSL ERR_put_error/new_error helper | high (family) |
| 0x146942470 | 101 (2ch; r2 af 140 incl. cold chunk) | `[rcx+0x34]/[+0x38]` checks; `call 0x1469426a0`; on null → `[rbx+0x38]=1`, `lea r9,"crypto\bn\bn_ctx.c"`, line 0xe3, `call 0x1468eba90` | crypto\bn\bn_ctx.c | BN_CTX_start/get-style pool init | med |
| 0x146926200 | 72 | `ebx=[rcx+4]&0x100; eax=[rdx+4]&0x100; cmp; je` equal-path → `call 0x1469364b0`, negate if flag set; else ±1 cmov | — | ASN1 signed-compare wrapper (0x100-flag gated) | med (shape) |
| 0x14690f7a0 | 295 (2ch) | head is byte-wise strcmp loop; then sequential `lea rdx,"ANY PRIVATE KEY"` / `"PRIVATE KEY"` / `"CERTIFICATE"` / `"TRUSTED CERTIFICATE"` compares | ANY PRIVATE KEY, PRIVATE KEY, CERTIFICATE, X509 CERTIFICATE… | PEM header-name matcher (pem_lib.c family) | med |
| 0x14691e740 | 3,037 (r2 af 3,460 — overran, trust .pdata) | repeated `call 0x146902d80/0x146902d70…; mov rcx,rax; call 0x1468e27e0` getter-register pairs; interior leas `AES-128-CBC`,`AES-256-CBC`,`DES-EDE3-CBC`,`CAMELLIA-128-CBC`,`ARIA-*-CBC`,`SM4-CBC`,`RIPEMD160` | (above) | cipher-method registration sweep (OpenSSL_add_all_ciphers-style) | high (family) |
| 0x146913590 | 157 | `call 0x1469114f0` on `[rcx+0x18]`; `(eax+7)>>3` byte→qword count; bounds vs `[rbx+0x28]`; `call 0x1468ec8d0` | — | ASN1/buffer length helper | low-med |
| 0x1469709c0 | 222 | walks list head `[0x1496fb840]`, `[rax+0xb8]` next, compares rcx; miss → `lea r9,"crypto\engine\eng_list.c"`, codes 0x76/0x69/0x79, `call 0x1468eba90` | crypto\engine\eng_list.c | ENGINE list lookup by id | med |
| 0x14697bd80* | 26 (r2 leaf) | *chunk inside a merged function, not a .pdata begin: `cmp dl,0x7f; jbe`; `rax=[rcx+8]; eax=word[rax+rcx*2]&1; ret` | — | ctype-table predicate (OpenSSL CTYPE_char_class-style) | med (shape) |
| 0x14699c0e0 | 321 (3ch) | null r9 → `call 0x146942570` (BN_CTX pool), then `call 0x1469425a0`, `call 0x146942470` | — | BIGNUM helper running under BN_CTX | low-med |
| 0x1469b4690 | 10,629 (3ch) | __chkstk 0xa8; spills `[rcx+4..0x1c]` dwords to frame slots; no lea strings in body (lea-scan) | — | unnamed OpenSSL giant | low |
| 0x1469aded0 | 9,487 | __chkstk 0x1d0; saves xmm6–xmm12 (movaps); cookie `[0x149345ec0]`; `movabs r9,0x510e527fade682d1`; 64-bit lanes `[rcx]/[+8]/[+0x10]` | — | unnamed OpenSSL SIMD giant (hash/stream-cipher shaped) | low |
| 0x146991fa0 | 7,372 | __chkstk 0x138; head byte-assembles 21-bit/10-bit fields from `[rdx..+5]` (`movzx`+`shl 0x10`+`and 0x1fffff`) | — | unnamed giant (TLV/record parser head) | low |
| 0x1469b06c0 | 6,892 | __chkstk 0xe0; xmm6 save; cookie; `movups xmm6,[0x148aa19f0]`; `[rcx]`/`[rcx+0x10]` xmm lanes | — | unnamed OpenSSL SIMD giant | low |
| 0x1469c3230 | 11,080 | **205-case switch**: `cmp edx,0xd2; lea eax,[rdx-3]; cmp eax,0xcc; ja default`; byte table @0x1469c56e8 → dword table @0x1469c55a0 → `jmp rcx`; case 92 stores `[rdi+0x6c8]=eax` | ALL, SESS, FLUSH, RELOAD (lea-scan, sparse) | curl_easy_setopt / Curl_vsetopt giant dispatcher | med-high (family) |
| 0x1469cec10 | 1,550 (2ch; r2 af 1,690) | `call 0x1469c2ac0` on `[rdx+0x48]`; fields `[rdi+0x78]=1`, zero `[+0x48/+0x80/+0x88]`; `Content-Type` lea inside | Content-Type | libcurl request/header body | med (family) / low (exact) |
| 0x1469d3400 | 457 | field-by-field equality: bytes `[+0x60/+0x68/+0x69/+0x6a/+0x6b]`, dword `[+0x64]`, ptr `[+0x40]`, jne→fail target | — | libcurl connection/struct comparator | med (shape) |
| 0x1469da970 | 226 | cookie `[0x149345ec0]`; gated by byte `[rcx+0xacf]` / ptr `[rcx+0x1e8]` (error buffer); `vsnprintf`-style via 0x1469e54c0 into 256B buf (edx=0x100) | — (fmt from caller) | Curl_failf | med-high |
| 0x1469daa60 | 158 | same gate `[rcx+0xacf]`; formats into 2048B buf (edx=0x800), appends 0x0a `'\n'`, cap 0x802 | — | Curl_infof | med-high |
| 0x1469e0a90 | 72 | `lea r8,"proxy"`; byte `[rax+0x2c8]` selects `"host"`; `lea rdx,"Could not resolve %s: %s"`; `call 0x1469da970` (failf); returns `ebx+6` | proxy, host, Could not resolve %s: %s | resolve-failure reporter (CURLE_COULDNT_RESOLVE_PROXY/HOST) | med-high |
| 0x1469f3a90 | 426 (5ch) | `call [WS2_32!getaddrinfo]`; walks result list `[rsi+0x18]`, strlen loop `cmp byte[rax+rbx],0` | — (import) | getaddrinfo wrapper / Curl_getaddrinfo_ex-style | med |
| 0x1469d7c70 | 1,182 | `call 0x146a0cb20` early (agent_095 range — cross-slice callee); zero-init frame slots; `https`/`http` leas inside (lea-scan) | https, http | libcurl URL/protocol dispatch body | low |

## Shared knowledge (reuse freely)

- **ERR helper `0x1468eba90`** (prev slice, agent_093 range): called ×1,397 in-slice, signature shape (lib, func, reason, file@r9, line@[rsp+0x20]); call sites disguise small-int args as `lea reg,[rax+K]` where rax = __chkstk frame size — decode as constants, not pointers. Pairs with `lea r9,"crypto\...\*.c"` + `mov dword [rsp+20h],<line>`.
- **CRYPTO malloc/free override globals**: malloc dispatch `[0x14933bc10]`/init-flag `[0x14933bc08]` @0x1468f8360; free dispatch `[0x14933bc20]` @0x1468f83b0; default = self-address, tail-jmp to `api-ms-win-crt-heap` imports. Sibling slots at 0x14933bc18/0x14933bc00 region presumably realloc/memcmp family — check agent_093 before claiming.
- **__chkstk call-shape**: `mov eax,<N>; call 0x146e757c0; sub rsp,rax` heads most OpenSSL functions here (×2,569 E8 hits) — a reliable true-entry marker distinguishing real begins from cold chunks, which lack it.
- **BN_CTX family**: `0x146942470` (ctx get, bn_ctx.c), pool `0x146942570`, `0x1469425a0`; callers e.g. 0x14699c0e0.
- **Cipher registration sweep** 0x14691e740: getter-register pairs (`call 0x146902xxx` → `call 0x1468e27e0`) with cipher-name leas interleaved — the whole `0x14691e740..0x14691f740` run is one registration function, don't split-table its interior `.pdata` chunks.
- **libcurl failf/infof pair**: `0x1469da970` failf (256B buf, errorbuffer `[rcx+0x1e8]`, gate byte `[rcx+0xacf]`) / `0x1469daa60` infof (2048B buf, `'\n'` append, same gate); both format via `0x1469e54c0`. Callers pass (data, fmt, ...) directly — e.g. 0x1469e0a90 `Could not resolve proxy/host`.
- **curl_easy_setopt-shaped dispatcher** 0x1469c3230: switch on option-type in edx, range 3..0xd2 (205 cases), tables at 0x1469c55a0 (dword offsets) / 0x1469c56e8 (bytes) in .text — interior case bodies are separate `.pdata` chunks; neighbors in agent_095 should not re-table the dispatcher head.
- **Security cookie** `[0x149345ec0]` — same global as agents 059/079; INDEX anchors CVar `[0x14937e3d0]`, FName `0x141135e50`, fn-quintet, TLS 0xfa4 did **not** appear in any verified head here (this is library code, not engine code).
- **External callees seen**: `0x1412573f0`, `0x141910840`, `0x140c4eb80`, `0x14138d3f0`, `0x146a0cb20` (agent_095), imports `KERNEL32!GetCurrentThreadId`, `WS2_32!getaddrinfo`, crt-heap malloc/free.

## Honest negatives

- No gameplay/UClass/TAT.hpp names provable (grep count 0); candidates are OpenSSL/libcurl descriptive shapes, exact upstream symbol names are **not** claimed.
- **c3-split over-splitting is worse here than in engine slices**: only 10 cc-splits vs 673 c3-splits, and several merged begins are demonstrably mid-function cold/epilogue chunks, *not* tabled above: 0x1468ef647 (mid-body, no prologue), 0x14691c577 (memcpy mid-sequence), 0x14692d97e (epilogue `xor eax,eax; jmp back`), 0x1469424d5 (epilogue chunk of 0x146942470), 0x146952149 (mid-function, `ror/rol` scramble interior), 0x1469c3146 (movups epilogue chunk), 0x146a03d6e (`cmp r9d,0xfa` mid-switch, QUOT handler interior — its parent is the straddle-out region). True function count is below 3,818; the merged census is an upper bound.
- r2 `af` sizes disagreed with `.pdata` merged sizes at 0x14691e740 (3,460 vs 3,037) and 0x1469cec10 (1,690 vs 1,550) — tabled sizes follow `.pdata`; flagged in-row.
- The four >6.8kB stringless giants (0x1469b4690/0x1469aded0/0x146991fa0/0x1469b06c0) got head-only reads; interior algorithm claims avoided.
- OpenSSL→libcurl boundary not pinned to a single function (zone 0x1469c2060..0x1469cec10); agent_095 should expect libcurl from 0x146a0d266 onward but verify its first heads.
- Only 26 of 3,818 merged functions individually r2-verified (~30 sampled heads incl. cold-chunk rejects); rest are census/lea-scan/E8-scan only.
