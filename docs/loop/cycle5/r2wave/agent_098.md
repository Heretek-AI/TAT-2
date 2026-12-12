# Agent 098 — slice `0x146d6675c`–`0x146e843ae` (wave 5, final)

Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (base `0x140000000`, PE32+).

## Census

- `.pdata` (VA `0x149713000`, fileoff `0x936d200`, 12-byte records):
  509,492 nonzero begins binary-wide → **2,328 raw begins in slice → 1,546 merged
  function starts** (chained chunks merged, split on prev-byte `0xcc`/`0xc3`
  per agents 018/020). Histogram top: 33×36 · 90×35 · 18×22 · 123×21 · 49×18 ·
  28×17 (33/90 B pairs dominate the tail region `0x146e82ba0`–`0x146e843ca`).
  Largest: `0x146e1b8d0` 40,917 B · `0x146e0ec00` 27,651 B · `0x146db4bb0` 25,469 B.
- `aflj.json` seeds in slice: **16** (matches `SLICES.md`): `entry0`
  `0x146e76ac4`, `entry1` `0x146e75b0c`, `entry2` `0x146e75ee4`,
  `0x146e75820`, `0x146e76028`, `0x146e76254`, plus 10 six-byte IAT thunks in
  `0x146e82892`–`0x146e82a9c` (memcpy/memmove/wcsstr/strncpy/powf/fputc/__time64…).
- Verified with `af`+`pdf`/`pd` (r2 read-only, `timeout 120` batches): 40 rows tabled.
- Straddlers: **`0x146d665d0` 4,665 B crosses LO `0x146d6675c` → agent_097 handed
  it to me, tabled below** (its 2nd/3rd chunks are `0x146d66649`/`0x146d67079`);
  `0x146e84370` 90 B crosses HI `0x146e843ae` → agent_099 owns (not tabled).
  Over-merge caveat: abutting jmp-tail pairs with no `0xcc` pad
  (`0x146e75e6c`/`0x146e75ee4`, `0x146e76028`/`0x146e7605c`) stay merged in the
  census but are tabled as separate rows from pd evidence (agent_020 case).

## Table

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x146d665d0 | 4665 | `pd`: `__chkstk 0x146e757c0` frame `0x12f0`, cookie `[0x149345ec0]`; `cmp r9d,8 jne 0x146d67079`; chunk2 `punpckhdq/punpckldq` transpose of `[rbx±0x80..0xf0]` blocks | — | SIMD transpose/pack codec kernel (097 straddler, owned here) | high (shape) / name none |
| 0x146d67810 | 3282 | `pd`: `__chkstk` frame `0x14f8`, cookie; `cmp r9d,8`; `packssdw` of `[rcx]`,`[rcx+0x80]`,`[rcx+0x100]`… | — | SIMD pack/convert codec kernel (sibling of above) | high (shape) / name none |
| 0x146d77b50 | 298 | `pd` (mid-body begin, no prologue): `cmp r14d,0x10`/`0x8`; AVX `vlddqu`/`vpsubw ymm` loop, stride `r9*4` | — | vector subtract kernel (chunk of larger function) | medium |
| 0x146d871a0 | 182 | `pd`: `call 0x146e8289e` (memset thunk) ×2 with `r8d=0x1000`; `sar …,0xf` + `imul` fixed-point | — | buffer-clear + fixed-point step helper | medium |
| 0x146d90370 | 259 | `pd`: mask `r13d=0xfefe` tested vs `word [r15]`; calls `0x140cdbc21`/`0x140cdbb60` | — | flag-dispatched helper (unresolved) | low-medium |
| 0x146d98c20 | 105 | `pd`: `call 0x146d974c0` then 63-iteration loop (stride `0x30` from `[rcx+0x520]`), `memset` thunk `0x146e8289e`, `edx=ebx>>4` | — | 64-entry table init/clear loop | medium-high (shape) |
| 0x146da2440 | 415 | `pd`: `cmp byte [rcx+9],0`; else `cmp al,9`; writes `1` to `[rdx]`,`[rdx+4]`,`[rdx+8]`,`[rdx+0xc]`; `lea rbx,[0x149345ba0]` | — | type-byte init helper (variant-shaped, unresolved) | low-medium |
| 0x146db4bb0 | 25469 | `pd`: frame `0x108`; ctx `[rcx+0x2018]`/`[rcx+0x2020]`, base `[rcx+0x6180]`, `[r10+0x6520]`; `movsx` word inputs from `rdx` | — | giant worker on large codec context (see shared knowledge) | high (boundaries) / name none |
| 0x146dd8ef0 | 437 | `pd`: overlap checks (`cmp r11,rcx; ja`), `and ecx,0x80000007` unaligned-tail copy loop | — | overlap-safe qword memcpy variant | medium-high (shape) |
| 0x146de83b0 | 63 | `pd`: full body; `r10=(r8b*3)*2`; `call [rbx+r10*8+0xb4a58]`; table arg `lea r8,[0x148b214a0]` (bytes `0x80`×N) | — | index-dispatched call through giant-context field `+0xb4a58` | medium |
| 0x146df0360 | 228 | `pd`: `divsd` by `[rcx+0xb4548]`, cvtt, magic `0x51eb851f`, clamp vs `0xc8`, stores `[rcx+0xb4308]`/`+0xb430c` | — | rate/level computation on same giant context | medium |
| 0x146dfd7a0 | 5885 | `pd`: alloc `call 0x146d2d9f0` (`ecx=0x20 edx=0xcefb0`) then xmm6–8 saves | — | giant-context init giant (allocates ~848 KB) | medium |
| 0x146e01870 | 27 | `pd` full: `[rsp+0x60]`→`[rsp+0x20]`; `call 0x146e573e0`; `shr eax,4`; `ret` | — | thin wrapper (shift-result adapter) | high (shape) |
| 0x146e079f0 | 399 | `pd`: stack-node setup (`[rsp+0x30]=0x20`), `call 0x140cdf110` | — | context-dispatch helper (unresolved) | low-medium |
| 0x146e0ec00 | 27651 | `pd`: `__chkstk` frame `0x11e0`, xmm6–15 saves, cookie; consts `[0x148b13530]` (dwords `0x20`/`0x06463fb1` runs), `[0x147123860]` (word `1`×8) | — | SIMD codec giant (same family as `0x146d665d0`) | high (boundaries) / name none |
| 0x146e1b8d0 | 40917 | `pd`: `__chkstk` frame `0x1580`, xmm6–15 saves, cookie; const `[0x148b13530]`; `lea r13,[r8+r8]` scaling | — | largest SIMD codec giant in slice (same family) | high (boundaries) / name none |
| 0x146e2a7f0 | 683 | `pd`: `imul rbx,rax,0x2080`; `imul rsi,rax,0x88`; ctx `+0x6180`, fields `+0x2000/+0x2008/+0x2010` | — | per-channel worker, stride `0x2080`/sub-stride `0x88` | medium-high (ctx anchor) |
| 0x146e38010 | 1395 | `pd`: frame `0x8c8`, cookie; same `0x2080`/`0x88` strides, ctx base `+0x6180` | — | sibling per-channel worker | medium-high (ctx anchor) |
| 0x146e4c680 | 128 | `pd`: `imul r8,r11,0x860`; base `[rdi+0x2f680]`; `call 0x146e6a7e0` | — | same-family ctx worker (stride `0x860`) | medium |
| 0x146e55db0 | 432 | `pd`: gate `[0x149345e98]` (=1) `cmp r12d,2; jl`; xmm zeroing accumulators | — | config-gated codec worker | medium-low |
| 0x146e5e390 | 123 | `pd`: copies `0x70` B from `[rcx+0x2d0..0x340]` to stack struct; `call 0x146e618a0` | — | ctx sub-object snapshot + dispatch | medium-low |
| 0x146e686e0 | 238 | `pd`: unrolled `movdqu` loads + `psllw …,2` ×6 with stride arithmetic (`r8*2`,`r8*4`,`r8*5`) | — | expand/copy kernel | medium-high (shape) |
| 0x146e73250 | 701 | `pd`: vcall `[rax+8]` (`rcx=[rcx]`, out-params `&local`); capacity checks on `[rsp+0x88/0x90]`; returns `-2` on fail | — | vtable-size/capacity query wrapper (unresolved) | medium-low |
| 0x146e75094 | 764 | `pd`: `call 0x146e74c60` (097); rebases RVA fields `[r14+4/+8/+0xc/+0x10/+0x14]` onto `0x140000000` | — | EH/unwind table lookup helper | medium |
| 0x146e75750 | 91 | `pd`: `and r11d,~7` on `[r8]`; `test byte [r8],4` → image-base align path; xor with `[rax+r10]` table entry; `&0xf0` nibble adjust | — | EH encoded-pointer decoder (called by `0x146e76ad8`) | medium-low |
| 0x146e757c0 | 78 | `pd` full: `mov r10,[rsp+0x18]; sub r10,rax; cmovb r10,r11(0); cmp r10,gs:[0x10]`; page-touch loop `mov byte [r11],0` | — | `__chkstk` (INDEX anchor, confirmed in-slice) | high |
| 0x146e75820 | 30 | `pd` full: `cmp rcx,[0x149345ec0]`; `rol rcx,16; test cx,0xffff`; fail `jmp 0x146e7605c` | — | `__security_check_cookie` | high |
| 0x146e75840 | 714 | `pd`: `cpuid`×2; vendor xor vs `0x756e6547`/`0x49656e69`/`0x6c65746e` ("GenuineIntel"); `or qword [0x149345ea8],-1`; `and eax,0xfff3ff0` | — | CRT CPU-feature init (`_get_cpuinfo`-style cache `[0x149345ea8]`) | high |
| 0x146e75b0c | 102 | `pd` (aflj `entry1`): `cmp edx,2 jne ret`; TLS idx `[0x149711f8]`→`gs:[0x58]`+`0xfa0` flag byte; iterates `0x146fd9990..0x146fd99f0` calling `[0x146fa42c0]` | — | MSVC `__dyn_tls_init` (thread-attach TLS callback dispatch) | high (behavior) |
| 0x146e75bc0 | 58 | `pd`: `call 0x146e75840` (CPUID init); `call 0x140bb4a10` ×3 (`mov al,1; ret` trivially-true stub); sets `[0x149711f90]` | — | CRT startup predicate helper (called from `0x146e76950`) | medium-low |
| 0x146e75b84 | 57 | `pd`: `call 0x146e76ba4`; PEB walk via `gs:[0x30]` (`[rax+8]` list) with `lock cmpxchg [0x149711f88]` | — | PEB-list registration helper | medium-low |
| 0x146e75d70 | 58 | `pd`: `cmp qword [0x149711f98],-1`; calls thunks `0x146e82b32` (`_crt_atexit`) / `0x146e82b2c` (`_register_onexit_function`) on state slot | — | MSVC thread-safe-static state header (registers dtor) | high (behavior) |
| 0x146e75dac | 23 | `pd` full: `call 0x146e75d70; neg rax; sbb eax,eax; neg eax; dec eax; ret` | — | **the INDEX shared tail** — CRT wrapper over `0x146e75d70` returning bool; tail-jmp target of registration stubs slice-wide | high |
| 0x146e75dc4 | 57 | `pd`: `AcquireSRWLockExclusive([0x149711fd0])`; `[rbx]=0`; `Release…`; `jmp WakeAllConditionVariable([0x149711fc8])` | — | thread-init footer (clears state, wakes waiters) | high (behavior) |
| 0x146e75e00 | 105 | `pd`: `AcquireSRWLockExclusive([0x149711fd0])`; `eax=++[0x149345f0c]`; `mov [rbx],eax`; TLS `gs:[0x58]` idx `[0x149711fd8]` + **`0xfa4`** ← eax; release; `jmp WakeAll…` | — | thread-init state assigner (writes INDEX TLS token `0xfa4`) | high (behavior) |
| 0x146e75e6c | 285* | `pd`: `AcquireSRWLockExclusive([0x149711fd0])`; state `0`→`-1` claim else `SleepConditionVariableSRW([0x149711fc8],…,INFINITE)` loop; TLS+`0xfa4` re-read | — | MSVC `_Init_thread_wait` (thread-safe static guard wait) | high (behavior) |
| 0x146e75ee4 | 165* | `pd` (aflj `entry2`): `cmp edx,3; test edx,edx` (detach reasons 0/3); TLS+`0xfb0` list walk, count `[rdi]-1` | — | MSVC `__dyn_tls_dtor` (thread-attach/detach TLS callback teardown) | high (behavior) |
| 0x146e76028 | 52 | `pd`: `SetUnhandledExceptionFilter(NULL)`; `UnhandledExceptionFilter(rcx)`; `TerminateProcess(GetCurrentProcess(),0xc0000409)` tail-jmp | — | GS-failure report path (`__report_gsfailure` block) | high (behavior) |
| 0x146e7605c | 212* | `pd`: `IsProcessorFeaturePresent(0x17)` → `int 0x29` fastfail; builds exception record at `0x149712080/100/118/178`, code `0xc0000409`; `call 0x146e76254` | — | GS-failure record builder (chunk merged with above) | medium-high |
| 0x146e76254 | 113 | `pd`: `RtlCaptureContext`; `RtlLookupFunctionEntry`; `RtlVirtualUnwind` | — | EH unwind-setup helper (called from `0x146e76082`) | high |
| 0x146e76950 | 369 | `pd`: `call 0x146e75bc0`; state `[0x149711f80]` 0→1→2; `_initterm` thunk `0x146e82b56` tables `0x146fd99f8`/`0x146fa42f0`, `[0x146fd9980]`; `call 0x146e75d20`, `0x146e802e0` | — | MSVC CRT startup main (`__scrt_common_main_seh`-shape) | high (behavior) |
| 0x146e76ac4 | 18 | `pd` full (PE entry RVA `0x6e76ac4` verified via header): `call 0x146e8020c; jmp 0x146e76950` | — | PE entrypoint wrapper (`mainCRTStartup` entry) | high |
| 0x146e76ad8 | 127 | `pd`: `call 0x146e75750` decode; flag test `[rbp+4]&0x66` bool fold; `call 0x146e82910` = `__CxxFrameHandler3` thunk | — | EH frame-handler wrapper | medium-high |
| 0x146e76ba4 | ~20 | `pd` (no `.pdata` record, gap bytes): `xor eax,eax; cmp dword [0x149360140],eax; setne al; ret` | — | global-flag getter (`[0x149360140]≠0`) | medium |
| 0x146e76e00 | 1659 | `pd`: double SIMD (`mulpd/addpd/subpd/andnps`), abs/sign masks from `.rodata 0x149cfe280` (`0x7fffffffffffffff`×N) | — | vector double-math kernel (SVML/UCRT-shaped) | medium |
| 0x146e8020c | 172 | `pd`: cookie-vs-`movabs 0x2b992ddfa232` check; `GetSystemTimeAsFileTime`⊕`GetCurrentThreadId`⊕`GetCurrentProcessId`⊕`QueryPerformanceCounter` entropy mix | — | `__security_init_cookie` | high |
| 0x146e802e0 | 8† | `pd` (no `.pdata`): `lea rax,[0x148b28ef0]; ret` (twin at `0x146e802e8` → `0x148b28ef8`) | — | lea-ret table getters; table[0..1] = `0x146e75b0c`,`0x146e75ee4` | medium |
| 0x146e82ba0 | 166 | `pd`: pointer-chase copies then `rep stosb` (ecx=0x10) zero + `[rax+0x10]=0`,`[rax+0x18]=0` | — | zero-init helper (head of GA tail region) | medium-low |
| 0x146e82c50 | 47 | `pd`: `call 0x146e82b90`; `call 0x146e82d40`(207); `mov [rbx],0x148b69358` (vtable); `ret rbx` | — | GA-class ctor wrapper | medium |
| 0x146e82c80 | 33 | `pd` full: `call 0x146e82e10`(202); `mov [rbx],0x148b69358`; `ret rbx` | — | GA-class dtor-shaped reset (33 B twin pattern) | high (shape) |
| 0x146e82cb0 | 90 | `pd`: zero `[rcx+8]`; `mov [rcx],0x148b69340`; `call 0x1457c5d40` at `+0x18`/`+0x38`; `mov [rdi],0x148b69358` | — | GA-class ctor (vtable `340`→`358` swap) | high (shape) |
| 0x146e83000 | 213 | `pd`: cookie; `mov [rbx],0x148b69340`; default arg `0x146fdc948` (.rdata object, not string) if rdx null; `call 0x146c4bdb0` (agent_097 GA callee) at `[rbx+0x18]`; callback `[0x149712590]` | — | GA-class ctor w/ default-object + singleton callback | medium-high |

\* size is the merged `.pdata` range; the row is a distinct chunk/second function inside it (see census caveat).
† no `.pdata` record (gap between `0x146e802d3` and `0x146e802f0` records).

## Shared knowledge (reusable)

- **CRT/MSVC tail cluster `0x146e75094`–`0x146e8032c` owns the INDEX anchors:**
  `__chkstk` `0x146e757c0` (78 B), `__security_check_cookie` `0x146e75820` →
  GS-failure pair `0x146e76028`/`0x146e7605c` → unwind helper `0x146e76254`
  (`RtlCaptureContext`/`RtlLookupFunctionEntry`/`RtlVirtualUnwind`),
  `__security_init_cookie` `0x146e8020c` (172 B; cookie global `[0x149345ec0]`,
  entropy from `GetSystemTimeAsFileTime`/`QueryPerformanceCounter`/TID/PID).
  PE entrypoint is exactly `0x146e76ac4` (RVA `0x6e76ac4`): calls cookie-init
  then jumps to CRT startup `0x146e76950`. CPUID init `0x146e75840` (714 B)
  checks "GenuineIntel" and caches into `[0x149345ea8]` — distinct from the
  Engine CPUID shape in INDEX (`0x1404ffe80` etc.); same family, CRT copy.
- **INDEX "shared tail" `0x146e75dac` identified:** it's the MSVC
  thread-safe-static wrapper `call 0x146e75d70; neg/sbb/dec` bool fold —
  in-slice, not a UE helper. Its family: header `0x146e75d70` (state
  `[0x149711f98]`, `_crt_atexit`/`_register_onexit_function` thunks at
  `0x146e82b32`/`0x146e82b2c`), footer `0x146e75dc4` (`[rbx]=0`+WakeAll),
  assigner `0x146e75e00` (increments `[0x149345f0c]`, writes TLS `+0xfa4` —
  **this is the INDEX TLS token `0xfa4` source**), waiter `0x146e75e6c`
  (`SleepConditionVariableSRW` loop). Globals: SRW `0x149711fd0`, CV
  `0x149711fc8`, TLS index `0x149711fd8`. Any shard seeing `jmp 0x146e75dac`
  is looking at a C++ function-local static guard, not UE registration.
- **TLS callback pair:** `entry1` `0x146e75b0c` = `__dyn_tls_init`
  (reason 2, TLS flag `+0xfa0`, callback table `0x146fd9990..0x146fd99f0`);
  `entry2` `0x146e75ee4` = `__dyn_tls_dtor` (reasons 0/3, TLS list `+0xfb0`).
  Lea-ret getters `0x146e802e0`/`0x146e802e8` return `.rdata` tables mirroring
  them (`0x148b28ef0`: `0x146e75b0c,0x146e75ee4,0x149711fe0,0x149712080…`).
  Trivially-true stub `0x140bb4a10` (`mov al,1; ret`, out-of-slice) is called
  by CRT helpers `0x146e75bc0`/`0x146e75d44`.
- **Giant-context SIMD codec family `0x146d665d0`–`0x146e73xxx`:** one library,
  unnamed (no strings in any verified head). Family markers: `__chkstk`
  frames `0x12f0`–`0x1580`, cookie `[0x149345ec0]`, xmm6–15 saves; context
  offsets `+0x2000/+0x2018/+0x2020`, sub-base `+0x6180`, strides `0x2080`
  (channel) × `0x88` (sub), `0x860` × base `[ctx+0x2f680]`, dispatch field
  `+0xb4a58`, level fields `+0xb4308/+0xb4548`, init alloc `0xcefb0` via
  `0x146d2d9f0`; const tables `[0x148b13530]`, `[0x147123860]`, `[0x148b214a0]`.
  Function identity unresolved — do not guess a codec name from shape alone.
- **GA tail region `0x146e82ba0`–`0x146e843ca` (77 merged, 33 B/90 B pairs):**
  continuation of agent_097's GameAnalytics cluster at `.text` tail. Vtable
  pair `0x148b69340`/`0x148b69358` share slots `[0x146e860c0, 0x146e86450]`
  (in agent_099's slice — hand-off targets) and differ at slot 2
  (`0x148b89570` vs `0x148b895f8`, likely RTTI COL pointers). Ctor idiom:
  vtable `340`, member calls, vtable `358`. Cross-slice callee `0x146c4bdb0`
  (097 GA callee list) called from `0x146e83000`.
- **IAT thunk block `0x146e82892`–`0x146e82b9f`:** 6-byte `jmp [IAT]` stubs
  (memset `0x146e8289e`, `_purecall`, `__CxxFrameHandler3` `0x146e82910`,
  `__RTtypeid`, `_crt_atexit`, `_register_onexit_function`, `_initterm`…)
  mostly **without** `.pdata` records — aflj seeds, not merged functions.
  `memset` thunk `0x146e8289e` is the `call fcn.146e8289e` seen in codec code
  (e.g. `0x146d871a0`, `0x146d98c20`).

## Honest negatives

- No CVar singleton (`[0x14937e3d0]`), fn-quintet, FName callee (`0x141135e50`),
  47 B lazy-getters, or 174 B UClass tail (`0x1412243b0`) in any verified row —
  expected: this is the `.text` tail (codec library + MSVC CRT + GA tail), no
  Engine registration code. No `TAT.hpp` gameplay names provable; the codec
  family's library identity and the `0x146e73250` vcall wrapper remain
  unresolved despite pd heads.
- No string literals resolved in any verified head: all `lea` targets in
  sampled pd output are numeric globals/data (`0x148b*`, `0x1493*`, `0x1497*`)
  or `.rdata` objects (`0x146fdc948` is a default-object table, bytes verified,
  not text). UTF-16LE caveat from INDEX not triggered here — none found.
- `0x146d77b50` and `0x146e73250` tabled from pd heads only (mid-body/chunk
  begins; bodies unverified beyond the head window). `0x146da2440` variant
  guess is shape-only. r2 `pdf` was not used on jmp-tail chunks (per INDEX
  `0x146e75dac` problem); sizes are `.pdata` merged sizes throughout.
- Census merged count (1,546) inherits the cc/c3-split limits noted above:
  jmp-tail-abutting pairs (`0x146e75e6c`/`0x146e75ee4` etc.) are undercounted
  as separate functions by a handful; thunk blocks have no `.pdata` at all.
