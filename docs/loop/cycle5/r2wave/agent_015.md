# R2 WAVE agent_015 shard — manual RE (r2 6.2.6, read-only)

- Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- Slice (SLICES.md row `agent_015`): VA `[0x1410bf8cc, 0x1411dd51e)` in `.text`, 1,191,178 bytes, **2 aa-seeds**
- Method: `af`+`pdf` on both seeds; byte-pattern prologue prefilter over the whole slice
  (16B-aligned, preceded by `ret`/`int3`), then `af`+`pdf` on 42 evenly-spread/special
  candidates, plus `pd` follow-ups. `lea` targets resolved VA→file-offset via
  `sections.txt` (`.rdata` VA `0x146fa2000` ↔ paddr `0x6fa1400`) and verified by raw
  byte reads. Names checked against `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`.
- Seeds covered: **2/2**. Table rows: **43** (2 seeds + 41 prologue candidates).
  Sizes are r2 `af`-reported (header `┌ N:`) unless marked `pd-bounded`.

## Findings table

| addr | size | evidence | strings (wide unless noted) | candidate name | confidence |
|---|---|---|---|---|---|
| 0x1410bfde0 | 113 | `mov [rsp-8],rbx; push rdi; sub rsp,0x20`; calls `KERNEL32 EnterCriticalSection`/`LeaveCriticalSection` | — | — | entry HIGH, id LOW |
| 0x1410c7800 | 931 | weekday abbrev table walk, `[rdx+8]` count, 7× call `0x140fa3b10` | `Mon Tue Wed Thu Fri Sat Sun` @ VA 0x147009a60..0x147009a90 (8B stride) | FDateTime/weekday-name formatter (role only) | entry HIGH, role MED |
| 0x1410d39e0 | 17 | `sub rsp,0x28; call 0x1410d29e0; mov eax,[rax+8]` thunk shape | — | — | entry HIGH, id LOW |
| 0x1410e2270 | 90 | `sub rsp,0x28; mov r8,[rdx+8]; mov r9,rdx` | — | — | entry HIGH, id LOW |
| 0x1410e9b50 | 58 | `push rbx; sub rsp,0x20; xor eax,eax` | — | — | entry HIGH, id LOW |
| 0x1410eed30 | 45 | `push rbx; sub rsp,0x30; mov rax,[arg_60h]` | — | — | entry HIGH, id LOW |
| 0x1410f7790 | 34 | `push rbx; sub rsp,0x20; mov rbx,rcx` | — | — | entry HIGH, id LOW |
| 0x1410feff0 | 741 | big parser; error-reporting branches | `StringFormatter` @0x147010288, `Invalid escape character '{0}'` @0x1470102b0, `InvalidEscapeCharacter` @0x1470102f0 | string-format escape parser (UE FTextFormat-style; exact symbol unverified) | entry HIGH, role MED |
| 0x141109840 | 192 | calls `0x1410f50d0`, `0x1410f7590`, `0x141104ad0` | — | — | entry HIGH, id LOW |
| 0x141112f10 | 304 | calls `0x1411174c0`, `0x14512d210` (×2), `0x141114580`, `0x141113900` | — | — | entry HIGH, id LOW |
| 0x141116fb0 | 53 | `mov rax,[rcx]; call [rax+off]` — r2's DSOUND label is a mis-annotation of the indirect call | — | — | entry HIGH, id LOW |
| 0x1411200c0 | 70 | `mov [rsp-8],rbx; push rdi; sub rsp,0x20`; `lea rdx,[0x14700e390]` | `GameNetworkVersion` @0x14700e390 (fileoff 0x700d790) | — (string consumer; not in TAT.hpp) | entry HIGH, id LOW |
| 0x141126630 | 374 | `sub rsp,0x458` + stack canary (`xor rax,rsp`, `[0x149345ec0]`); sole call `0x140ff6340` | — | — (pair with 0x1411267b0) | entry HIGH, id LOW |
| 0x1411267b0 | 377 | `sub rsp,0x848` + canary; sole call `0x140ff6340`; 0x180 after 0x141126630 | — | — (pair with 0x141126630) | entry HIGH, id LOW |
| 0x14112d0d0 | 20 | `push rbx; sub rsp,0x20; mov rbx,rcx` | — | — | entry HIGH, id LOW |
| 0x1411395d0 | 534 | calls incl. `0x1410249d0`, `0x14104fd80`, `0x140f82460` (×2) | — | — | entry HIGH, id LOW |
| 0x141140520 | 145 | `mov [rsp-8],rbx; push rdi; sub rsp,0x50`; calls `0x1410f1600`, `0x140fb1ed0` | `\` @0x146fdc6e8, `/+` @0x146fe979c | — (charset refs suggest encode/decode; unverified) | entry HIGH, id LOW |
| 0x141147b80 | 329 | `sub rsp,0x838` + canary; TLS-singleton guard (`gs:[0x58]`, `[0x149711fd8]`, `edx=0xfa4`); inits once | `UnrealEngine4` @0x14701bc88, `NEVERFIRST` @0x14701bca8 | — (once-init singleton; identity unverified) | entry HIGH, id LOW |
| 0x14114f4d0 | 478 | calls incl. `0x141143500`, `0x14113a8f0` (×2), `0x141128720`, `0x141131ed0` | — | — | entry HIGH, id LOW |
| 0x141150090 | 344 | `sub rsp,0x858` + canary | — | — | entry HIGH, id LOW |
| 0x141157dc0 | 373 | `sub rsp,8; mov r10,[rdx+0x10]; mov r11,rcx` | — | — | entry HIGH, id LOW |
| 0x141161ff0 | 149 | `mov [rsp-0x10],rbx; push rdi; sub rsp,0x30` | — | — | entry HIGH, id LOW |
| 0x141164720 | 101 | directly precedes seed 0x141164790 | — | — | entry HIGH, id LOW |
| 0x141164790 | 6 | **aa-seed** `mov eax,0x18; ret` — constant stub, not a body (callers in 0x146a8xxxx, outside slice) | — | — (seed artifact; r2 "SafeArrayCopy" label unverified) | stub HIGH |
| 0x1411647b0 | 37 | `sub rsp,0x28; mov rcx,[rcx+0x10]; test rcx,rcx`; directly follows seed 0x141164790 | — | — | entry HIGH, id LOW |
| 0x141166cc0 | 205 | calls `0x140fa2d40`, `0x14110a680`, `0x141164af0` | — | — | entry HIGH, id LOW |
| 0x14116f170 | 31 | `sub rsp,0x38; movups xmm0,[rdx]; mov rcx,[rcx+8]` | — | — | entry HIGH, id LOW |
| 0x14117d040 | 113 | calls `0x140fa3930`, `0x14117d0c0` | — | — | entry HIGH, id LOW |
| 0x141198710 | 55 | enum-name registration shape (`test rax,rax; jne …`) | `EMouseCursor` @0x147024248 (fileoff 0x7023648, wide) | — (EMouseCursor enum registrar; exact symbol unproven) | entry HIGH, role MED |
| 0x141199d60 | 47 | same 47B shape as 0x141198710 siblings | — (no lea in sample) | — | entry HIGH, id LOW |
| 0x14119ad80 | 47 | same 47B shape | — | — | entry HIGH, id LOW |
| 0x14119cc90 | 47 | same 47B shape | — | — | entry HIGH, id LOW |
| 0x1411a6040 | 605 | **only** `push rbp; mov rbp,rsp` (48 8B EC form: `40 55 48 8b ec`) in slice; alignment arithmetic on `[rdx]`, `[rcx+0x68]` | — | — | entry HIGH, id LOW |
| 0x1411a78b0 | 44 (pd-bounded) | vtable ctor: `lea rax,[0x1470346b8]; mov [rcx],rax; add rcx,0xd8; call 0x14134a620; jmp 0x1412173e0` (tail). r2 `af` returned empty — bounded by `int3` pad + next entry 0x1411a78e0 | vtable @0x1470346b8 (points into .text) | — (ctor for class with vftable 0x1470346b8; class id unknown) | entry HIGH, id LOW |
| 0x1411b02b0 | 236 | calls `0x140ff5f00`, `0x1411a0a00`, `0x14119fc00`, `0x140fb3e20` | — | — | entry HIGH, id LOW |
| 0x1411b9520 | 47 | same 47B enum-helper shape | — | — | entry HIGH, id LOW |
| 0x1411c3870 | 133 | TLS-singleton getter clone A: guard `gs:[0x58]`/`[0x149711fd8]`/`edx=0xfa4`, init call `0x1411c8930`, publish to global `0x1494880a8` | — | — | entry HIGH, id LOW |
| 0x1411c5820 | 133 | TLS-singleton getter clone B: identical prologue/calls to 0x1411c3870, different target global | — | — | entry HIGH, id LOW |
| 0x1411c58b0 | 6 | **aa-seed** `mov eax,6; ret` + `int3` pad; next real entry 0x1411c58c0 at next 16B slot | — | — (seed artifact) | stub HIGH |
| 0x1411c58c0 | >0xB8 (end not established) | `push rbp; push rbx; push rsi; push rdi; lea rbp,[rsp-0x208]; sub rsp,0x308`; canary `[0x149345ec0]`; early-out zeroes `[rcx]` when `[rdx]==0` or `[rdx+0x18]<=1`; calls `0x141137f10` @0x1411c594a. **Missed by strict prologue patterns** (see negatives) | — | — (large-frame parser; calls near coordinator-verified FName ctor 0x141137140 per R2_ANCHORS — link unproven) | entry HIGH, id LOW |
| 0x1411c5be0 | 135 | calls `KERNEL32 EnterCriticalSection`/`LeaveCriticalSection`, `0x1411cb2e0` | — | — | entry HIGH, id LOW |
| 0x1411d0bc0 | 649 | calls incl. `0x1411d2cb0`, `0x140fab5d0`, `0x140fae710` | — | — | entry HIGH, id LOW |
| 0x1411dada0 | 62 | `mov [rsp-8],rbx; push rdi; sub rsp,0x20` | — | — | entry HIGH, id LOW |

## Shared knowledge (reuse freely, cite agent_015)

1. **Wide strings are invisible in `strings.txt`.** Every anchor string in this slice
   (`Mon`…`Sun`, `GameNetworkVersion`, `StringFormatter`, `InvalidEscapeCharacter`,
   `UnrealEngine4`, `NEVERFIRST`, `EMouseCursor`) is UTF-16LE in `.rdata`. The
   coordinator's `strings -a -t x` dump is ASCII-only, so `grep strings.txt` fails on
   these even though r2 annotates the `lea` with the decoded text. Verify by reading
   raw bytes at VA→file-offset (`off = VA − 0x146fa2000 + 0x6fa1400` for `.rdata`):
   first byte is the ASCII char, second byte `0x00`. Exception: an ASCII twin of
   `EMouseCursor` also exists at fileoff `0x7023918` (in `strings.txt`) — the binary
   carries both encodings.
2. **StringFormatter error cluster** (`.rdata` VA `0x147010288`–`0x1470102f0`):
   `StringFormatter`, `Invalid escape character '{0}'`, `InvalidEscapeCharacter` —
   all referenced from the single 741-byte function at `0x1410feff0`. Best anchor in
   this slice for UE text-format parsing.
3. **Weekday abbrevs** at `.rdata` `0x147009a60`..`0x147009a90` (`Mon,Tue,Wed,Thu,Fri,
   Sat,Sun`, 8-byte stride, wide), consumed by `0x1410c7800` (931B).
4. **`GameNetworkVersion`** wide string at VA `0x14700e390` (fileoff `0x700d790`),
   referenced by `0x1411200c0`. **Not present in `tools/ue4ss/output/CXXHeaderDump/
   TAT.hpp`** (grep empty) — engine-side string, do not expect a TAT.hpp symbol.
5. **47-byte enum-helper shape**: `0x141199d60`, `0x14119ad80`, `0x14119cc90`,
   `0x1411b9520` share prologue/size profile with the `EMouseCursor`-referencing
   `0x141198710` (55B). Likely sibling enum-name registrars; their strings were not
   in the sampled disassembly — check their `lea`s before naming any of them.
6. **TLS-singleton getter pattern** (reusable across slices):
   `mov ecx,[0x149711fd8]; mov rax,gs:[0x58]; mov edx,0xfa4; mov eax,[rdx+rax]`,
   compare against a guard dword, init-once via a `mov cl,1; call <init>`. Seen at
   `0x141147b80` (329B, also refs `UnrealEngine4`/`NEVERFIRST`), `0x1411c3870` and
   `0x1411c5820` (identical 133B clones, different globals).
7. **Prologue census for this slice** (byte prefilter, 16B-aligned, prev byte
   `ret`/`int3`): 2,429 candidates — `48 89 5c 24 xx` (`mov [rsp+x],rbx`) 1,416;
   `40 53 48 83 ec` (`push rbx; sub rsp`) 517; `48 83 ec ii` (`sub rsp,imm8`) 486;
   `48 81 ec` (`sub rsp,imm32`) 9; `40 55 48 8b ec` frame-pointer **1**
   (`0x1411a6040`). MSVC here almost never emits `push rbp; mov rbp,rsp` — hunt
   `mov [rsp+x],rbx` / `push rbx; sub` instead.
8. **aa-seeds in early `.text` are often 6-byte constant stubs**
   (`mov eax,N; ret`), not function bodies: both seeds in this slice
   (`0x141164790` → `mov eax,0x18`, `0x1411c58b0` → `mov eax,6`) are such stubs
   with real entries immediately after (`0x1411647b0`, `0x1411c58c0`). Check the
   following 16B slot before trusting a seed.
9. **`0x1411c58c0` calls `0x141137f10`** — 0x3D0 past the coordinator-verified FName
   ctor at `0x141137140` (R2_ANCHORS). Worth a closer look by whoever owns
   `0x141137xxx`; the link to FName is **unproven** from this shard.
10. r2 `af` can silently fail on a valid entry (`0x1411a78b0` produced no function
    in batch); fall back to `pd` and bound by `int3` padding/next aligned prologue.

## Honest negatives

- **No exact symbol name is claimed for any row.** All `lea` strings above are
  UE-engine strings; `grep` of `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` for
  `GameNetworkVersion`, `StringFormatter`, `EMouseCursor`, `UnrealEngine4` returned
  **no hits**, so per the rules no candidate names were assigned.
- **String evidence route**: `strings.txt` (ASCII) cannot confirm any string in this
  shard (all wide). Evidence is r2's `lea` annotation + manual UTF-16LE byte reads
  at the computed file offsets quoted above.
- **`0x1411c58c0` size/end not established** — only the first 45 instructions were
  disassembled (`pd`); no `af` boundary was obtained. It was also **missed by the
  strict prologue prefilter** because its prologue is
  `40 55 53 56 57 48 8d ac 24 …` (`push rbp; push rbx/rsi/rdi; lea rbp,[rsp−N]`),
  which matches none of the five patterns in (7). The 2,429 count is therefore a
  **lower bound**; `push rbp`-family variants with register pushes were not counted.
- **Sampling, not exhaustiveness**: 42 of 2,429 prefilter candidates were
  `af`+`pdf`'d (evenly spread + all `sub rsp,imm32` + the sole frame-pointer +
  seed neighbours). The remaining ~2,387 aligned prologue sites in this slice are
  **unexamined**; entry confidence above applies only to listed rows.
- Sizes are r2 `af`-reported and were not independently re-bounded except where
  marked `pd-bounded`; treat ±small drift as possible where `af` merged blocks.
- r2's `SafeArrayCopy` annotation at seed `0x141164790` and `DSOUND…EnumerateW`
  annotation at `0x141116fb0` are r2 heuristics on immediates/indirect calls —
  **not verified symbols**, not used as evidence.
