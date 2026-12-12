# R2 agent_016 shard — slice 0x1411dd51e..0x1412fb170 (1.125 MiB)

Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Method: aa-seed (1) + `.pdata` RUNTIME_FUNCTION walk (4,415 entries in slice; 2,492
16-byte-aligned) + sampled `pd`/`af`+`pdf` on 47 aligned candidates across the
full slice, batch r2 (no `aaa`, no `-w`). Sizes below are `.pdata` End-Begin
(fragment) sizes unless marked full-flow; several `.pdata` entries are
split-function fragments (chained), so flow-verified extent noted where seen.

## Table

| addr | size | evidence (prologue / key insns) | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x141209a70 | 4 (aa-seed, size 4) | `mov eax,[rcx+0x14]; ret` — aa symbol `...::GetPos_WriteBytesBuffer_AK__QEBAHXZ` | — | `AK::WriteBytesBuffer::GetPos() const` (from aa demangled sym, not re-derived) | certain |
| 0x1411dd530 | 36 (frag; flow to 0x1411dd5db) | `sub rsp,0x48; cmp dword[rcx+0x3d8],0`; loops ptr-array at `[rcx+0x3c0]`/`[rcx+0x3d0]`, `EnterCriticalSection`/`LeaveCriticalSection` per elem, vcall `[rax+0x60]` | — (wide `.rdata` 0x146fd9b80 empty) | UE `F...> ` notify-flush over critical-section-guarded array; also called at 0x14120013d with `edx=1` | medium (role) |
| 0x1411ddd60 | 1400 | saves rbx/rbp/rsi/rdi/r12/r14/r15; `call 0x14100b360`; reads `[rsi+0x478]`, `[rsi+0x470]` fields `+0xa0/+0xcc/+0xf0/+0x11c` | none seen in head | unidentified CoreUObject/serialization worker | low |
| 0x1411de380 | 2561 | saves rbx/rsi/rdi/rbp/r12-r15, `lea rbp,[rsp-0x150]; sub rsp,0x250`, GS cookie `[0x149345ec0]`, `test dl,dl` branch; large stack frame | none in head | unidentified large serializer | low |
| 0x1411e4de0 | 170 | mid-function (r14/r15 live-in, `call 0x141137ca0` FName-ish ×2, stride 0x38/0x68 table walk) — fragment, not entry | — | — (split fragment; entry is earlier) | low |
| 0x1411ec680 | 80 | `push rbx; sub rsp,0x30; add rcx,0x14; call 0x141137ca0` then `lea rdx,[0x14703af40]` + `call 0x140faff50` | wide `FAsyncPackage %s` @VA 0x14703af40 / file 0x703a340 | `FAsyncPackage` name-format helper (formats wide string, returns rcx) | high (string) |
| 0x1411f2880 | 22 (frag) | `mov rax,rsp; push rbp/rbx/r14; lea rbp,[rax-0x28]; sub rsp,0x110`; `lea rdx,[0x14917ead8]`, `lea rdi,[0x1411bde30]`, xmm saves, `call 0x140ffff10` | `.data` 0x14917ead8 | unidentified (CoreUObject init-thunk style) | low |
| 0x1411fb750 | 34 (frag) | `test r8d,r8d` guard, `imul r8,r10,0x1c`, `[rax+0x34]` count, `-1` sentinel stores | — | bitmask/array helper fragment | low |
| 0x1412000e0 | 388 | saves rbx/rbp/rsi/rdi, GS cookie, `QueryPerformanceCounter`, `cvtsi2sd`×`[0x1493814d0]`+`[0x146fdc160]` → `[rdi+0x2d0]` (double time), `call 0x1411dd530`, flag xchg `[rdi+0x2f4]` | none | time-stamp + notify-flush driver (calls 0x1411dd530) | medium |
| 0x141205a90 | 34 (frag; flow continues) | `push rsi; sub rsp,0x160`, GS cookie, `lea rax,[0x14703ffa8]` → `[rcx]` vptr install; branches on `[rcx+0xc]` (0/1), calls `0x141208290`, `0x141059070`, AK mem sym, `0x141211050` | vptr @0x14703ffa8 (points into .rdata) | AK/Wwise object ctor/dtor dispatch (installs vtable 0x14703ffa8) | medium |
| 0x141208790 | 98 | saves rbx/rdi; `lock cmpxchg byte[rbx+0x78],dil`, else `call 0x140f85330`; `[rbx+0x70]` free via `0x140fd6720`; tail `jmp [DeleteCriticalSection]` | imports: KERNEL32 | CS-guarded teardown helper | medium |
| 0x14120ca60 | 310 | saves rbx/rbp/rsi/rdi/r14/r15; gate `[0x14917edc5]`; if clear: `call [Reserve_WriteBytesCount_AK...]` (import slot 0x149172658 → 0x140f815e0), else log+return; `call 0x1411c39a0` | wide `Requesting async load of "%s" when async loading is not allowed (after shutdown)` VA 0x14703fa70 (file 0x703ee70) + `C:\jenkins\tat-release\Engine\Source\Runtime\CoreUObject\Private\Serialization\AsyncPackageLoader.cpp` VA 0x14703fb50 (file 0x703ef50), line 0x284=644 | `UE::AsyncLoading` request gate in AsyncPackageLoader.cpp (exact FN name unproven) | high (string/file/line) |
| 0x141211050 | 224 | saves rbx/rbp/rsi/rdi/r14; xmm6/xmm7 saves, `movzx ebx,byte[rcx]`, `test bl,1`, ref to AK `DumpTempAllocsToFile` sym 0x140f814e0 | — | AK memory-manager helper (temp-alloc related) | medium |
| 0x141212ab0 | 192 | saves rbx/rbp/rsi/rdi/r14/r15; `mov rbp,rsp; sub rsp,0x70`; vcall `[r9+0x10]` with `((dword[rdx+0xc])*3)<<3` strides | — | unidentified (stride-24/32 buffer walk) | low |
| 0x141216af0 | 74 | saves rbx/rdi; `InitializeCriticalSection([rcx+8])`, `SetCriticalSectionSpinCount(...,0xfa0=4000)`, `[rdi+0x30]=0`, vcall, `[rdi]=rax` | KERNEL32 imports | ctor: initializes CS at +8 with spin 4000 + allocs via 0x140fccd60 into `[this]` | high |
| 0x1412196c0 | 203 | chain walk `[rbx+0x20]`/`[rbx+0x10]`, calls 0x141223ec0 (out of slice) | — | linked-list search helper | low |
| 0x14121f030 | 72 | saves rbx/rdi; `[rcx+8]`/`[rcx]` free via 0x140fb9a10, resize via 0x140fb4a50 unless negative → 0x140fae680 | — | array-free helper | low |
| 0x141221910 | 115 | mid-function fragment (uses [rbp-...] locals, `call [rax+0x178]`) — NOT an entry | — | — (fragment) | low |
| 0x141224030 | 167 | `mov r11,rsp; sub rsp,0x78`; singleton guard `[0x1494886b8]`; builds descriptor: vptr ptrs `0x141214a20`,`0x1412147a0`, strings `Field`,`/Script/CoreUObject`,`Engine`, flags `0x10000001`,`8`,`0x30`; `call 0x1412243b0` | wide `Field` VA 0x147041f9a, `/Script/CoreUObject` VA 0x1470096d0, `Engine` VA 0x1470060a8 | `UField` class-descriptor registration (CoreUObject `/Script/CoreUObject.Engine.Field`) | high (strings) |
| 0x1412270f0 | 8 (frag) | `mov rax,rsp; push rbx; sub rsp,0x30`; `[r8]`/`[r8+8]` array handling | — | fragment | low |
| 0x14122b6b0 | 45 (frag) | saves rsi/r14; `call 0x141376ee0` (out), `[rsi+0x70]` check, `call 0x141377200`, `[r14+0x240]` | — | unidentified fragment | low |
| 0x141232ed0 | 180 | `mov [rsp+8],rbx; push rdi; sub rsp,0x30` | none in head | unidentified fn | low |
| 0x141236280 | 47 | `sub rsp,0x28`, `[0x149488718]` singleton test | — | lazy-init getter (pattern) | low |
| 0x141238940 | 628 | saves rbx/r9, push rbp | none in head | unidentified fn | low |
| 0x14123d180 | 119 | saves rbx/rsi/rdi | none in head | unidentified fn | low |
| 0x141240610 | 60 | push rdi/r14/r15 | none in head | unidentified fn | low |
| 0x141245a10 | 27 | `sub rsp,0x38; movups xmm0,[rdx]; lea rdx,[rsp+0x20]` | none | vector-copy helper | low |
| 0x14124dd10 | 26 | saves rbx/rsi, `sub rsp,0x60` | none | unidentified fn | low |
| 0x141255e50 | 106 | push rbx; `[rcx+0x10]` deref | none | unidentified fn | low |
| 0x14125a3d0 | 951 | saves rbx/rsi/rcx | none in head | unidentified large fn | low |
| 0x141267d80 | 175 | `lock inc [0x149488c68]`, `[0x14917f24c]=1` | none | refcount/global-init helper | low |
| 0x1412a6810 | 288 | saves rbx/rbp/rsi | none in head | unidentified fn | low |
| 0x1412adcf0 | 47 | `test edx,edx; je` guard then frame | none | guarded helper | low |
| 0x1412b23f0 | 42 | push rbp/rbx/r12 | none | unidentified fn | low |
| 0x1412ba860 | 263 | `[rsp+0x70]=rbp` wide frame | none in head | unidentified fn | low |
| 0x1412c0780 | 616 | push rbp/rsi/r15 | none in head | unidentified fn | low |
| 0x1412c4b00 | 18 | push rdi; `[rcx+8]` | none | tiny getter | low |
| 0x1412c9360 | 180 | saves rbx/rdi | none | unidentified fn | low |
| 0x1412cc890 | 33 | push rbx; `call fcn.140fa3b10` | wide `FArchiveCountMem` VA 0x147066b40 | `FArchiveCountMem` ctor-ish (registers/looks up name) | high (string) |
| 0x1412d1c30 | 41 | `sub rsp,0x28; mov rax,[rdx]; mov byte[rax+0x98],1` | — | flag-setter | low |
| 0x1412d9e10 | 53 | calls 0x141235b30, 0x1412ce230 (in-slice) | — | dispatcher (in-slice calls) | low |
| 0x1412dc8e0 | 189 | push rbx/rbp/rsi | none in head | unidentified fn | low |
| 0x1412e04f0 | 333 | saves rbx/rbp/rsi | none in head | unidentified fn | low |
| 0x1412e47d0 | 9 | saves rbx/rbp, `[rcx+8]` | none | tiny fragment | low |
| 0x1412e9280 | 54 | push rsi; `[rcx]` vptr deref | none | vtable-dispatch helper | low |
| 0x1412ee380 | 268 | `mov r11,rsp` frame-entry style | none in head | unidentified fn | low |
| 0x1412f1f10 | 59 | `sub rsp,0x28; test rdx,rdx` guard | none | null-guard helper | low |
| 0x1412f7a40 | 105 | push rdi; `sub rsp,0x60` | none in head | unidentified fn | low |

## Shared knowledge (for other agents)

- **This slice is UE5 CoreUObject serialization + Audiokinetic (Wwise AK)**
  code: `AsyncPackageLoader.cpp`, `FArchiveCountMem`, `FAsyncPackage`,
  `AK::WriteBytesBuffer`, `AK::MemoryManager` (`DumpTempAllocsToFile` via
  0x140f814e0), CS-spinning helpers, `/Script/CoreUObject` class registration.
  No gameplay/TAT-specific function names were found in the sampled heads;
  `.pdata` walk is the reliable boundary source here (4,415 entries;
  fragments chain — consecutive Begin == previous End in most cases).
- **`.pdata` caveat:** many entries are split-function fragments
  (e.g. 0x1411e4de0, 0x141221910, 0x1412270f0 are mid-function, not entries).
  Treat a `.pdata` Begin as a *candidate*, verify prologue in r2 before
  naming. UnwindInfo VA in this image is a raw offset (0x8c2f8b8-style), not
  imagebase-relative — do not deref blindly.
- **Reusable anchors:** wide-string VAs (note: these are UTF-16LE in `.rdata`;
  `strings.txt` ANSI grep will miss them — decode UTF-16):
  - `Requesting async load...` 0x14703fa70 (file 0x703ee70) ← used at 0x14120ca60
  - `...\AsyncPackageLoader.cpp` 0x14703fb50 (file 0x703ef50) ← 0x14120ca60, line 644
  - `FAsyncPackage %s` 0x14703af40 (file 0x703a340) ← 0x1411ec680
  - `FArchiveCountMem` 0x147066b40 ← 0x1412cc890
  - `/Script/CoreUObject` 0x1470096d0, `Field` 0x147041f9a, `Engine` 0x1470060a8 ← 0x141224030
  - empty-wide sentinel 0x146fd9b80 (used as null-name fallback at 0x1411ec680, 0x14120ca60)
- **Import slot:** `AK::WriteBytesBuffer::Reserve` thunk target `[0x149172658] = 0x140f815e0`
  (resolved by r2 from `.data`); the aa-seed symbol at 0x141209a70 is the matching
  `GetPos` accessor for the same class.
- **GS cookie** global `[0x149345ec0]`; security-cookie init appears in
  0x1411de380 / 0x1412000e0 / 0x141205a90 heads.
- Coordinator anchors reused: FName ctor 0x141137140 (called as 0x141137ca0 here
  for name→wide conversion), `ProcessEvent`-style string xrefs were EMPTY in
  R2_ANCHORS — consistent: wide strings here are reached via `lea`, not found
  by `axt`.

## Honest negatives

- Only **1/1** aa-seeds in slice (0x141209a70); it is a 4-byte Wwise getter,
  not a UE function. Native coverage beyond `.pdata` sampling is **not**
  verified for the other ~4,368 `.pdata` entries in this slice.
- No `TAT.hpp` grep hits for the string-derived names (`FAsyncPackage`,
  `FArchiveCountMem`, `AsyncPackageLoader`) — these are engine names, absent
  from the game's header dump; candidate names above rest on the wide-string
  + call evidence only, marked accordingly.
- `strings.txt` (ANSI) does not contain the wide AsyncPackageLoader string
  (verified: only the `.cpp` path line 1804808 appears); UTF-16 decode of
  `.rdata` was required. Do not conclude "no xref" from ANSI grep alone.
- 0x1411e4de0 / 0x141221910 / 0x1412270f0 sampled "candidates" are mid-function
  fragments — listed to prevent re-sampling; do not register as functions.
