# agent_099 — slice 0x146e843ae..0x146fa2000 (.text tail, wave 5)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (VA 0x149713000, fileoff 0x936d200, 12B records),
merge chained chunks splitting on prev-byte 0xcc/0xc3, r2 `af`+`pdf`/`pd`
verify (timeout 120 batches). Sizes marked `\*` are aflj/`pd`-measured
leafs with **no `.pdata` record** (gap thunks), not merged sizes.

## Census

- Raw `.pdata` begins in slice: **11,148**
- **cc/c3-split merged: 9,962 functions** (1,186 chained chunks merged away;
  567 merged functions span >1 chunk). Prev-byte of merged starts:
  0xcc ×8,965, 0xc3 ×897, other ×100 (0xff/0xfe/0xfa/0x00 — mostly cold/
  epilogue chunks falsely split, same caution as agent_079).
- Size histogram: <32 ×179, 32–63 ×1,454, 64–127 ×7,929, 128–255 ×252,
  256–511 ×94, 512–1k ×34, 1k–4k ×18, >4k ×2. Top sizes: **66B ×6,339**,
  48B ×509, 80B ×428, 83B ×393, 47B ×211, 88B ×135, 100B ×59, 33B ×58, 90B ×53.
- Largest: `0x146e9ab90` 9,771B, `0x146e8aea0` 7,156B.
- **Straddle-in (agent_098 owns):** `0x146e84370` (90B, ends `0x146e843ca`,
  begins before slice lo `0x146e843ae`) — tabled here for head evidence only.
- **Straddle-out: none.** Last function `0x146fa1c20` ends `0x146fa1c7b` < hi.
- Gaps >0x80B between merged functions: ×385 — contain non-`.pdata` leafs
  (AK region `0x146ea5835..0x146ea58f0`, TLS-alert fn `0x146e88ce0`); not
  exhaustively enumerated (honest negative).
- aa-seeds in slice: **8** (all AK leafs at `0x146ea5870..0x146ea5a50`, below).

## Slice character

Three regimes: (1) head `0x146e84370..~0x146e86630`: templated small-class
ctor/dtor pairs (33B dtor-tail / 90B ctor alternating ×86 functions to
`0x146e85ba0`, base vtable `0x148b69340`, copy-ctor callee `0x1457c5d40`);
(2) middle: mixed bodies incl. OpenSSL-static-lib code (TLS strings,
`ossl_static.pdb` build string at `0x148b69ef0`) and AK/Wwise leafs;
(3) tail `~0x146edded0..0x146fa1c7b`: dense **66B CVar registrar stubs**
(byte-identical modulo per-CVar BSS global pair; decile samples idx
500/1500/3000/4500/6000 + last all identical shape) interleaved with
48B/83B/88B/100B variants, ending in CRT static-init/dtor thunks.
**Size ≠ family:** early 66B (`0x146e877b0`) is a refcount assign, late
66B are CVar registrars; 100B at `0x146e8abe0` ≠ tail 100B string dtors.

## Verified table (r2 af+pdf/pd heads)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x146e84370 | 90 | straddler-in; temp vptr `0x148b69340`, copy calls `0x1457c5d40`@[+0x18/+0x38], final vptr `0x148b698f8` | — | derived-class copy-ctor (agent_098 owns) | med (shape) |
| 0x146e843d0 | 33 | call `0x146e82f30`; `[rbx]=lea 0x148b698f8`; ret this | — | paired dtor-tail (vptr reset) | med |
| 0x146e84400 | 90 | same ctor shape, final vptr `0x148b69838` | — | derived-class copy-ctor | med |
| 0x146e84460 | 33 | call `0x146e82f30`; vptr `0x148b69838` (matches 0x146e84400) | — | paired dtor-tail | med |
| 0x146e85bd0 | 47 | calls `0x146e82b90`(arg2) → `0x146e82d40`(this); vptr `0x148b69388` | — | converting ctor | med |
| 0x146e860c0 | 94 | vptr `0x148b69340`; dtors `0x145299560`@[+0x38/+0x18]; vptr `0x1483743a8`; call `0x146e828f8`; `test bl,1` | — | scalar deleting dtor, base class `0x148b69340` (vtable[0]) | **high (shape)** |
| 0x146e86120 | 478 | spills stack-arg pairs `[rsp+0xb0/b8]` ×2 to locals, `mov ecx,0x20` | — | unnamed | low |
| 0x146e86630 | 26 | call `_errno` import, `edx=[rax]`, tail into `0x146e86650` | — | errno-passing wrapper | med |
| 0x146e86650 | 3319 | cookie `[0x149345ec0]`; `getenv("IEXDEBUGTHROW")` early | `IEXDEBUGTHROW` @0x148b69b30 | unnamed debug-throw helper (IEX*) | low |
| 0x146e87350 | 48 | cookie; `lea rdx,[0x148b69b40]`; calls `0x146c4bdb0`, `0x146e86630` | — | small wrapper/ctor member | low |
| 0x146e877b0 | 66 | `[rcx+8]=rdx`, vptr `0x148b69b90`; `lock inc [rcx+4]` / `lock xadd [rcx],1`; on zero call `0x146e88c10`(rcx+8) | — | refcounted shared-ptr assign | **med-high** |
| 0x146e87800 | 78 | alloc 0x18 via `0x14512d210`; `[rax]=0`; call `0x146e88940`(rax+8,1); store `[rdi]` | — | shared-ptr make/assign | med |
| 0x146e87a20 | 166 | vptr `0x148b69b80`; zero stack obj; call `0x146e886b0`([rcx+8],&local) | — | ctor member; target of tail thunk `0x146fa1c90` | med (shape) |
| 0x146e88c10 | 204 | cookie; `WaitForSingleObject`([rcx+8],-1); cookie-check call `0x146e75820` | — | refcount-release helper (callee of 0x146e877b0) | med-high |
| 0x146e88ce0 | *n/a | **no `.pdata` record** (gap after `0x146e88cdc` cc-pad); `cl`≤0x78 dispatch via tables `[0x146e88e88]`/`[0x146e88e08]`; each case `lea rax,[str]; ret` | `close notify`, `unexpected_message`, `bad record mac`, `decompression failure`, `handshake failure`, `no certificate` @0x148b69cf0+ | TLS alert-code → string lookup | **med-high** |
| 0x146e88fb0 | 814 | 3 chunks merged; standard prologue | — | unnamed | low |
| 0x146e89a90 | 1119 | standard prologue | — | unnamed | low |
| 0x146e8abe0 | 100 | `[rbx+0xa8]` loads; calls `0x146e98580/981f0/95ab0/98570/95620`; subobj `[rdi+0x880]` | — | unnamed (≠ string dtor) | low |
| 0x146e8aea0 | 7156 | cookie; `lea rdi,[rcx+0x190]`; null-arg branches; 3 chunks | — | unnamed large body | low |
| 0x146e8ec40 | 88 | call `0x146e95830`; gates `[rax+0xd4]&2`, `[rax+0xcc]==5`; calls `0x146e97d80/98820`; returns eax or 0xfffffe0b | — | unnamed status query | low-med |
| 0x146e93860 | 3124 | string-length switch: `rdx-2 cmp 0x19`, jmp table @RVA `0x6e94398`; case cmps `[rcx+1]=='e'`, `[rcx]` vs 0x74 | — | unnamed 2-char-code parser | low |
| 0x146e9ab90 | 9771 | `mov eax,0x58e8; call 0x146e757c0` (__chkstk, INDEX anchor); aligned `rbp`, cookie `[rbp+0x5830]` | — | unnamed largest body | low |
| 0x146ec20a0 | 48 | `edx=[0x149172320]`, `rcx=[0x149172318]`; call `0x140f82250`; if rcx tail-jmp `0x140fffa60` | — | lazy-singleton destroy | med |
| 0x146ed9570 | 83 | two-object variant: same shape ×2 on globals `0x1494c9d08/d10` + `0x1494c9cf8/d00`; callee `0x140f82460` | — | paired lazy-singleton destroy | med |
| 0x146edded0 | 66 | CVar shape (below); pair `[0x1494ce208/210]` | — (lea `0x148689010`) | CVar registrar stub, vcall `[rax+0xb0]` | **high (shape)** |
| 0x146f8c900 | 66 | identical; pair `[0x1496905b0/b8]` | — | CVar registrar stub | high (shape) |
| 0x146f93500 | 66 | identical; pair `[0x1496a9f30/38]` | — | CVar registrar stub | high (shape) |
| 0x146f9f960 | 66 | identical; pair `[0x1496cf5d0/d8]`; last 66B in slice | — | CVar registrar stub | high (shape) |
| 0x146ea5870 | 29* | seed; vptr `0x148b742d8`; `[rcx+8]=r8d,[rcx+0x10]=rdx,[rcx+0x18]=0`; r2 symbol `AK::ReadBytesSkip::ctor(void const*,int)` | — | AK::ReadBytesSkip ctor (param) | **high (symbol+body)** |
| 0x146ea5890 | 26* | seed; vptr `0x148b742d8`; zero fields | — | AK::ReadBytesSkip ctor() | high (symbol+body) |
| 0x146ea58b0 | 21* | seed; vptr `0x148b742e8`; `[rcx+8]=0` | — | AK::WriteBytesCount ctor() | high (symbol+body) |
| 0x146ea58d0 | 11* | seed; vptr reset only | — | AK::ReadBytesSkip::~dtor | high (symbol+body) |
| 0x146ea58e0 | 11* | seed; vptr reset only | — | AK::WriteBytesCount::~dtor | high (symbol+body) |
| 0x146ea58f0 | * | vtable[1] of `0x148b742d8`; `test dl,2`; array-delete sizing (`[rcx-8]<<5+rcx`) | — | AK::ReadBytesSkip scalar/array deleting dtor | med-high |
| 0x146ea5a10 | 44* | seed; `[rcx+0x10]==0`→false; cursor `[rcx+0x18]` advance/clamp vs `[rcx+8]` | — | AK::ReadBytesSkip::ReadBytes | high (symbol+body) |
| 0x146ea5a40 | 4* | seed; `[rcx+8]=edx; ret` | — | AK::WriteBytesCount::SetCount | high (symbol+body) |
| 0x146ea5a50 | 7* | seed; `[rcx+8]+=r8d; al=1; ret` (vtable[0] of `0x148b742e8`) | — | AK::WriteBytesCount::WriteBytes | high (symbol+body) |
| 0x146fa0a00 | 100 | SSO-string dtor shape: cap `[0x149336be8]` cmp 0x10, heap ptr `[0x149336bd0]`, `_invalid_parameter_noinfo_noreturn`, delete via `0x140faebf0`, reset `-1` fill + NUL | file init `[0x149336bd0]="deeptile"` | MSVC `std::string` global dtor (@0x149336bd0) | **med-high** |
| 0x146fa14f0 | 100 | identical shape; object @`0x149336e80` | — | MSVC `std::string` global dtor | med-high |
| 0x146fa1600 | 35 | `DeleteCriticalSection`([0x1496fd778]); jmp import `DeleteCriticalSection`([0x1496fd750]) | — | CRT static dtor for 2 critical sections | med-high |
| 0x146fa1c20 | 91 | **last `.pdata` function**; walks list @`[0x149712568]`, calls via `[0x146fa42c0]` (=file qword `0x146ea8040`) ×2, frees `0x140faebf0` edx=0x10 | — | static-list teardown (atexit/on-exit list walker) | med |
| 0x146fa1c80 | *14 | no `.pdata`; `lea rcx,[0x149345f68]; jmp [OLEAUT32!VariantCopy]` (IAT `0x146fa30a0`) | — | preset-`this` static-init thunk (CRT `_initterm`-style) | low-med |
| 0x146fa1c90 | *14 | no `.pdata`; `lea rcx,[0x149345f88]; jmp 0x146e87a20` | — | preset-`this` static-init thunk → ctor `0x146e87a20` | med |

## End-of-section / CRT-static-init notes

- After `0x146fa1c7b` (end of last `.pdata` fn): two preset-rcx thunks
  (`0x146fa1c80`, `0x146fa1c90`), then **zero pad** `0x146fa1c9c..0x146fa1e00`
  (file-backed). `0x146fa1e00..0x146fa2000` is the .text vsize/rawsize gap
  (0x200B, no file bytes; r2 reads 0 — do not mistake mapped `.rdata` bytes
  at fileoff `0x6fa1400` for code here).
- CRT-flavored functions cluster at the tail: `0x146fa1600` (×2
  DeleteCriticalSection), `0x146ec20d0` (adjacent right after `0x146ec20a0`:
  `lea rcx,[0x149380aa8]; jmp DeleteCriticalSection`), string-dtor run
  (100B ×59 from `0x146f9fba0` region; objects @`0x149336bd0`, `0x149336e80`, …),
  list teardown `0x146fa1c20`. IAT lives at `.rdata` `0x146fa2400+`
  (DeleteCriticalSection @`0x146fa2400`).
- No `__scrt`/entry-point code found in this slice (entry is in agent_000's
  range, aflj `entry0` @`0x140001000`); the tail thunks above are
  per-global init/destroy entries, not `main` CRT startup. Honest negative:
  no `atexit`/`_initterm` table VA was located from sampled heads.

## Shared knowledge (reuse freely)

- **CVar registrar stub (tail form):** `mov rcx,[0x14937e3d0]` (INDEX
  singleton) → `lea rax,[0x148689010]` → `mov [G],rax` → if rcx==0 call
  lazy-init `0x140fdae60` (INDEX) → `jmp [rax+0xb0]` with `r8b=1`,
  `rdx=[G+8]`. **Vcall +0xb0 here vs +0x98 in agent_028** — different
  registrar slot; do not merge. Sampled deciles byte-identical modulo
  `[G]/[G+8]` BSS pair (G monotonic `0x1494ce208…0x1496cf5d0`). The lea
  target `0x148689010` file qwords: `[0]=[2]=0x140f814f0`, `[1]=0x148b74f38`,
  `[3]=0`, wide string at `+0x20` = `"SdfTokenListOp(Explicit Items: ["` —
  identity unverified; per-CVar name/default NOT in stub (BSS globals are
  zero in file: `0x1496cf5d0+` lies past .data rawsize). CVar names for
  these stubs are therefore **not provable from the stub alone**.
- **AK/Wwise leafs have no `.pdata`:** `0x146ea5870..0x146ea5a50` region is
  a gap between merged `0x146ea55d0` (567B) and `0x146ea58f0`/`0x146ea5a60`.
  Vtables: ReadBytesSkip `0x148b742d8` = [`0x146ea5a10` ReadBytes,
  `0x146ea58f0` deleting-dtor, `0x146ea5a50` WriteBytes];
  WriteBytesCount `0x148b742e8` = [`0x146ea5a50`, `0x141041ef0`, `0x140f815c0`,
  `0x146ea5a40` SetCount, `0x140f815e0` Reserve — cf. agent_013].
  r2 symbol names (aflj seeds) + bodies + vtable slots agree.
  `grep AK:: tools/ue4ss/output/CXXHeaderDump/TAT.hpp` = **0 hits** (negative).
- **OpenSSL static-lib block:** `.rdata` `0x148b69b30..0x148b6a200` holds
  `IEXDEBUGTHROW`, thread-pool/semaphore strings, full TLS alert-name table
  (`close notify` @`0x148b69cf0` … `cACompromise` @`0x148b6a1f0`), and build
  string `compiler: cl /Zi /Fdossl_static.pdb /MD /Zl /Gs0 /GF /Gy /W3 …`
  @`0x148b69ef0` (fileoff-verified). TLS alert fn `0x146e88ce0` (no `.pdata`)
  dispatches on alert byte via in-body tables — vendor claimed only as
  OpenSSL-family on string+build-string evidence.
- **Refcount-release helper** `0x146e88c10`: `WaitForSingleObject([rcx+8],-1)`
  + security-cookie check via `0x146e75820` (agent_098 slice; do not
  confuse with shared tail `0x146e75dac`, INDEX). Security cookie global
  `[0x149345ec0]` throughout slice (not the CVar singleton).
- **INDEX anchors reused:** `__chkstk 0x146e757c0` confirmed called by
  `0x146e9ab90` (`mov eax,0x58e8`); CVar singleton/lazy-init as above.
  INDEX anchors **not** seen in sampled heads: CPUID shape, FName
  `0x141135e50`, fn-quintet, TLS `0xfa4`, pure-virtual `0x1410b0fb0`.
- **std::string global dtor shape (100B):** SSO cap cmp 0x10 / heap-free via
  `0x140faebf0` / `_invalid_parameter_noinfo_noreturn` import / reset to
  `xmmword [0x147119ca0]` (-1 fill). File-initial SSO content is visible in
  .data when nonzero (`0x149336bd0` = `"deeptile"`, cap 15) — a cheap way
  to name these globals.

## Honest negatives

- 385 gaps >0x80B not exhaustively walked; gap leafs beyond the AK region,
  TLS-alert fn, and tail thunks are unenumerated.
- CVar stub → CVar name mapping not established (identity lives in BSS
  globals / elsewhere); the `0x148689010` lea object is unidentified.
- `0x146e86650` ("IEXDEBUGTHROW") and `0x146e93860` (2-char switch) families
  unidentified beyond quoted evidence; no TAT.hpp names provable in slice.
- `0x146fa1c80` preset-thunk target (OLEAUT32 VariantCopy) is verbatim
  `pd` output; semantically odd — flagged low confidence, not explained.
- c3-split merged starts (×897) include cold-chunk false splits; count
  9,962 is an upper bound on true functions (agent_079 caution applies).
