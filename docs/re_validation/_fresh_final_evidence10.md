# _fresh_final_evidence10 — Depth-1 Final-Evidence Lead #9 (IoStore entry-decode proof + StateTree remaining slots)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence10.md`.
Scratch only under `/tmp` (`msky10/`). **ZERO** Ghidra invocations spent this pass (max-one ceiling
unused — no unclassified StateTree distinct target remains; see TASK 2). No `make`, no Godot, no
gates. No absolute home paths in repo prose (`/tmp` RE-tool paths allowed; Steam exe cited as
`TAT/Binaries/Win64/TAT-Win64-Shipping.exe` — read-only ground truth).
DXC/DXV: `v1.10.2611` (`/tmp/dxil_tools_pkg/dxc/bin/`), oracle re-proven this pass (control full
container → `Validation succeeded.` rc=0).

**Per-ticket verdicts:** TASK 1 **TERMINAL-DXIL** (v2 decode proven authoritative — `Size` is the
stored length, gap-exact for all 8 targets; `UncompressedSize` exceeds the physical gap on every
target and its overread bytes are the *next* entry's head; the declared DXIL chunk spans exceed
the stored `Size` bytes by 538/438/691 B for 3297/3299/3300, so no complete PS stream exists in
this archive to sign or disassemble). TASK 2 **TERMINAL-tick** (ev6's 35/35 classification
re-verified against its own table: the "15 non-decompiled distinct" are 7 thunks + 4 getters +
2 stubs + 2 NO-function, all byte-classified; zero identities remain open).

Brief corrections recorded: (a) the codeEntries array base is **288448**, not 288444 — the u32 at
288444 is the entry *count* (`12922`, verified live: `u32@288440=3`, `u32@288444=12922`,
`u32@288448=13345011`); the brief's "entry0 bytes `33 26 00 00 03 00 00 00 7a 32…`" are the
misaligned read 12 B early (the count word plus the tail of the preceding mapEntry), and decoding
at 288444 yields `Size=0` with garbage `Offset` — exactly the "prior reads gave Size=0" symptom
the brief noted. (b) TASK 2's premise "15 non-decompiled distinct incl. primary-root … already
decompiled in ev6" double-counts: ev6 decompiled all 7 of those named primary-root targets
(`141352640/141073c60/14134f290/141351830/1413574f0/14119a360/14358a3b0`); the true
still-unclassified set is **empty**.

---

## TASK 1 — IoStore entry decode proof (M_Sky complete-stream question): TERMINAL-DXIL (decode resolved; stream truncated by construction)

### (a) Archive chain re-derived live (python struct walk this pass)

Archive `ShaderArchive-TAT_Chunk0-PCD3D_SM6-PCD3D_SM6.ushaderbytecode`, 128,269,275 B.
Head `02 00 00 00 41 03 00 00 …` → version 2 (v2 pak path, `FShaderCodeArchive.cs`; IoStore is
version 1). Array chain (count u32 + records, live):

| Array | Count | Record | Records base | End |
|---|---|---|---|---|
| ShaderMapHashes | 833 | 20 B | 8 | 16668 |
| ShaderHashes | 12922 | 20 B | 16672 | 275112 |
| ShaderMapEntries | 833 | 16 B | **275116** | 288444 |
| ShaderEntries (codeEntries) | 12922 | **17 B** | **288448** | 508122 |
| PreloadEntries | 9782 | 16 B | 508126 | 664638 |
| ShaderIndices | 32760 | 4 B | 664642 | **795682 = codeStart** |

Map-entry 173 at 275116+173×16 = 277884 ✓ (brief anchor reproduced). The brief's "codeEntries
base 288444" is the count word's offset; the first record starts at 288448.

### (b) Both decodings on the 8 targets (live bytes)

Record format (v2, `FSerializedShaderArchive.cs:54-60`): `Offset u64, Size u32,
UncompressedSize u32, Frequency u8` (17 B, Pack=1). IoStore packed alternative
(`FIoStoreShaderCodeEntry`: `Frequency = Packed & 0xF`, `GroupIndex = (Packed>>4) & 0x3FFFFFFF`,
`UncompressedOffsetInGroup = Packed >> 34`) applied to the same qword:

| Entry | Raw 17 B (at 288448+i·17) | v2: Offset / Size / Uncomp / Freq | IoStore packed: Freq / GroupIdx / UncOffInGroup |
|---|---|---|---|
| 0 (sanity) | `f3 a0 cb 00 00 00 00 00 c0 11 00 00 31 18 00 00 03` | 13345011 / 4544 / 6193 / 3 | 3 / 834063 / 0 |
| 934 | `bd c3 16 00 … 50 1f 00 00 54 2c 00 00 00` | 1491901 / 8016 / 11348 / 0 | 13 / 93243 / 0 |
| 3147 | `71 dc 4d 00 … 6d 17 00 00 04 1f 00 00 00` | 5102705 / 5997 / 7940 / 0 | 1 / 318919 / 0 |
| 3150 | `de f3 4d 00 … fb 15 00 00 ac 1c 00 00 00` | 5108702 / 5627 / 7340 / 0 | 14 / 319293 / 0 |
| 3296 | `61 c8 17 02 … 8a 34 00 00 66 41 00 00 05` | 35113057 / 13450 / 16742 / 5 | 1 / 2194566 / 0 |
| 3297 | `eb fc 17 02 … c1 16 00 00 73 1d 00 00 03` | 35126507 / 5825 / 7539 / 3 | 11 / 2195406 / 0 |
| 3298 | `ac 13 18 02 … 18 47 00 00 67 5e 00 00 05` | 35132332 / 18200 / 24167 / 5 | 12 / 2195770 / 0 |
| 3299 | `c4 5a 18 02 … 49 17 00 00 ef 1d 00 00 03` | 35150532 / 5961 / 7663 / 3 | 4 / 2196908 / 0 |
| 3300 | `0d 72 18 02 … 59 18 00 00 13 20 00 00 03` | 35156493 / 6233 / 8211 / 3 | 13 / 2197280 / 0 |

First-entry sanity (the brief's test): real entry0 bytes `f3 a0 cb 00 00 00 00 00 c0 11 00 00
31 18 00 00 03` decode v2-sane (Offset 13345011 < region 127,473,593; Size 4544; Uncomp 6193 >
Size; Freq 3 = PS). The brief's quoted head `33 26 00 00 03 00 00 00 7a 32…` occurs exactly once
in the file, at 288436 — i.e. spanning the last mapEntry tail + count word + entry0 head; it is
not an entry boundary. Decoding at the brief's 288444 base gives garbage
(3297: Offset 150867198871601217, Size 0, Uncomp 5825, Freq 115) — refuted.

**Which field is authoritative — proven from bytes, three independent checks:**

1. **Region arithmetic.** ΣSize over all 12922 entries = 127,473,593 = archive length −
codeStart (128,269,275 − 795,682) **exactly**. ΣUncompressedSize = 168,004,898 ≠ region.
max(Offset+Size) = 127,473,593 (exact fit); max(Offset+Uncomp) = 127,475,458 (overruns EOF).
Offsets are a permutation of a gap-free tiling: sorted offsets unique (12922/12922).
2. **Gap-exactness per target.** For every target, `gap = nextPhysOffset − Offset` equals `Size`
exactly (gap−Size = 0 ×8), while `Uncomp − Size` ranges +1702…+5967. Reading `Unc` bytes from
`codeStart+Offset` returns the signed blob as a prefix followed by the **next physical entry's
head** (verified byte-equal for 3297→3298, 3299→3300, 3300→3301; e.g. 3297's overread tail
starts `8c0a0047128847103a0000000f000000` = entry3298's first 16 B). `UncompressedSize` is the
decompressed-size metadata (UE shader-code entries are stored compressed in some paths; here the
stored bytes are uncompressed and zlib-decompression of a stored range fails
`Error -3 … incorrect header check`), **not** a stored length.
3. **IoStore packed decode refuted.** `UncompressedOffsetInGroup = 0` for all 9 sampled records
(the qword's top 30 bits are all zero because it is a plain u64 offset < 2^34); `GroupIndex`
values (93243…2197280) match nothing; `Frequency` contradicts the v2 byte (3297: packed 11 vs
byte 3=PS; 934: packed 13 vs byte 0=VS). The archive is version 2 and never takes the
`FIoStoreShaderCodeArchive` reader (`FShaderCodeArchive.cs` switch, confirmed in source this pass).

### (c) Extraction: `codeStart+Offset`, length `Size` — sha256 vs `/tmp/msky_signed/*.bin`

All 8 entries reproduce the signed blobs byte-identically (CUE4Parse-signed in
`_fresh_final_evidence5.md`, re-derived here with pure struct reads):

| Entry | Offset (rel) | FileOff | Size | Uncomp | sha256[:16] (== signed ✓) |
|---|---|---|---|---|---|
| 934 | 1491901 | 2287583 | 8016 | 11348 | `58493648a9982fc4` |
| 3147 | 5102705 | 5898387 | 5997 | 7940 | `10c2c4a70b8f73cd` |
| 3150 | 5108702 | 5904384 | 5627 | 7340 | `a6e45592f9457a58` |
| 3296 | 35113057 | 35908739 | 13450 | 16742 | `d3d65d0879fe1c9e` |
| 3297 | 35126507 | 35922189 | 5825 | 7539 | `6802d35278314c15` |
| 3298 | 35132332 | 35928014 | 18200 | 24167 | `b3e6c76c94a2d7e6` |
| 3299 | 35150532 | 35946214 | 5961 | 7663 | `57feb29bcb1fa205` |
| 3300 | 35156493 | 35952175 | 6233 | 8211 | `1e624939b0f7d04f` |

No complete stream beyond `Size` exists: the `Unc` overread is neighbor bytes, not this entry.
**The complete-stream question is answered negatively:** the stored PS entries are exactly the
5825/5961/6233 B blobs already signed in evidence5.

### (d) Signed-container build + oracle (brief-specified emission, re-run this pass)

Standard header `[DXBC][hash16][1][totalSize][6][offsets…]`, chunk records
`[FourCC][u32 size = FourCC-span−8][body]` from the blob's `SFI0/ISG1/OSG1/PSV0/HASH/DXIL`
spans, `SFI0` body zero-padded to 8, hash = MD5(hash-zeroed container) — i.e. evidence9's F2,
rebuilt fresh this pass in `/tmp/msky10/cand10/`:

| Entry | Candidate len | dxv (verbatim) | dxc -dumpbin |
|---|---|---|---|
| 3297 | 5803 | `Validation failed.` rc=1 | rc=-11 (segfault), no output file |
| 3299 | 5939 | `Validation failed.` rc=1 | rc=-11 (segfault), no output file |
| 3300 | 6211 | `Validation failed.` rc=1 | rc=-11 (segfault), no output file |

Controls (oracle proven this pass): DXC-compiled trivial PS full container (2884 B, 7 chunks,
offsets `[60,76,136,196,344,1596,1624]`, DXIL payload head
`60 00 00 00 39 01 00 00 44 58 49 4c 00 01 00 00 10 00 00 00 cc 04 00 00`) → `Validation
succeeded.` rc=0. Raw signed blobs → `Validation failed - error code 0x80070016.` rc=1;
bare `BC…EOF` slices → `error: Invalid bitcode size` + `Validation failed - error code
0x80004005.` rc=1 (×3). A bare-`BC` slice of *this pass's* control returns rc=1 with a validator-
version error — recorded as-is (differs from evidence9's K2 slicing; the full-container control
is the oracle anchor and it passes).

### (e) Terminal arithmetic (streams truncated by construction)

Declared-vs-present DXIL payload per PS entry (DXIL `+4` u32 low16 = declared payload size per
evidence8; present = FourCC-span−8 to EOF):

| Entry | Declared DXIL payload (low16) | Present (span−8) | Shortfall | Implied full entry | Stored Size | BC present (`BC\xc0\xde`→EOF) |
|---|---|---|---|---|---|---|
| 3297 | 6040 | 5502 (@cont+250) | **538 B** | 6363 | 5825 | 5493 |
| 3299 | 6036 | 5598 (@cont+290) | **438 B** | 6399 | 5961 | 5586 |
| 3300 | 6580 | 5889 (@cont+271) | **691 B** | 6924 | 6233 | 5877 |

The shortfall is *inside* the stored entry: even the complete `Size` bytes do not contain the
declared DXIL stream. The `BC` wrapper word `@+4` is UE-packed (control `0x00000c21`; blobs
`0x05dd0c21 / 0x0dc000c21 / 0x064000c21`) with low16 constant 3105 across all four — the
bitcode-size field cannot be read as a plain length (control w=3105 vs present 2508 this pass;
blob w^len varies per entry). Combined with (b): there is no longer-range read that yields the
missing tail — the bytes after `Offset+Size` belong to the next entry, and `UncompressedSize`
is decompressed-size metadata for a compression layer that is not applied to this archive's
stored ranges (zlib probe fails; stored heads are plaintext `8C0A…` UE entry headers).

**TASK 1 verdict: TERMINAL-DXIL.** Decode question resolved (`Size` authoritative, gap-exact,
ΣSize = region exactly; IoStore-packed and `Unc`-length readings refuted from bytes); complete
PS streams **do not exist** in this archive (declared DXIL exceeds stored Size by 538/438/691 B).
Brief-specified span-rebuilt signed containers + dxv/dxc oracle re-run: 0 accepted, 0 ops.
`HorizonFalloff` disassembly: **NOT OBTAINED**. 04-50 DXIL leg remains **TERMINAL-DXIL-tooling**.
Do not re-run entry-decode or container-rebuild variants against these blobs.

---

## TASK 2 — StateTree remaining slots: TERMINAL-tick (nothing unclassified remains; zero Ghidra spent)

### Set arithmetic (from `_fresh_final_evidence6.md` 85-slot table, checked first per brief)

ev6's completed table: 85 entries / **35 distinct targets**, partition checked this pass against
ev6's own rows: decompiled bodies 20 distinct (37 entries) + thunks 7 (17) + getters 4 (6) +
stubs 2 (21) + NO-function 2 (4) = 35 distinct / 85 entries ✓.

The brief's "15 non-decompiled distinct incl primary-root
141352640/141073c60/14134f290/141351830/1413574f0/14119a360/14358a3b0 already decompiled in ev6"
is internally inconsistent: those 7 named addresses are exactly ev6's rows #5/#6/#7/#8/#9/#10/#11
— six decompiled bodies plus the one NO-function forward (`0x14134f290`, 19 B
`mov rcx,[rcx+0x20]; test rcx,rcx; je +7; mov rax,[rcx]; jmp [rax+0x28]`, classified by
inspection in ev6). The correct still-unclassified distinct count is **0**, not 15 and not 12:

| Distinct target | ev6 class | Entries |
|---|---|---|
| `0x141352640` | D (ev6 #5, 297 B) | `3c8[2]`, `950[14]`, `998[5]` |
| `0x141073c60` | D (ev6 #6, 11 B) | `3c8[3]`, `950[15]`, `998[6]` |
| `0x14134f290` | N (ev6, 19 B forward) | `3c8[5]`, `998[8]` |
| `0x141351830` | D (ev6 #8, 609 B) | `3c8[6]`, `998[9]` |
| `0x1413574f0` | D (ev6 #9, 159 B) | `3c8[8]`, `998[11]` |
| `0x14119a360` | D (ev6 #10, 33 B) | `3c8[9]`, `998[12]` |
| `0x14358a3b0` | D (ev6 #11, 54 B) | `3c8[10]`, `998[13]` |

### Updated slot table (all 35 distinct; unchanged from ev6, re-verified)

Roots `3c8=0x1480ec3c8`, `8e0=0x1480ec8e0`, `920=0x1480ec920`, `950=0x1480ec950`,
`998=0x1480ec998`. Classes: **D**=decompiled, **T**=thunk (byte-decoded), **G**=getter
(byte-decoded), **S**=stub, **N**=NO-function. Full 85-entry bracket lists are in
`_fresh_final_evidence6.md` and were re-verified live in `_fresh_final_evidence9.md` (85 entries /
35 distinct, identical partition); they are not re-dumped here to avoid divergence — the
classification below is ev6's, tick-checked this pass: **no row is a tick/evaluate body**.

| Target | Class | Tick? |
|---|---|---|
| `0x144f5f660` (141 B dtor) | D (ev3) | No |
| `0x140f814e0` (`c2 00 00` ret) | S | No |
| `0x140f815e0` (`xor eax,eax; ret`) | S | No |
| `0x141352640` | D (ev6 #5) | No |
| `0x141073c60` (11 B copy) | D (ev6 #6) | No |
| `0x14134f290` (19 B fwd) | N (ev6) | No |
| `0x141351830` | D (ev6 #8) | No |
| `0x1413574f0` | D (ev6 #9) | No |
| `0x14119a360` | D (ev6 #10) | No |
| `0x14358a3b0` | D (ev6 #11) | No |
| `0x144f5d824` (`sub rcx,0x28; jmp dtor`) | T (ev4) | No |
| `0x1412cdf60` (`lea rcx-0x28/0xe0; ret`) | G (ev4/5) | No |
| `0x1435641c0` | D (ev6 #0) | No |
| `0x143576370` | D (ev6 #1) | No |
| `0x1420dcde0` | D (ev6 #2) | No |
| `0x1420bfa40` | D (ev6 #3) | No |
| `0x140fc3040` (`lea rcx+0x50; ret`) | G (ev6 offline) | No |
| `0x14358d350` | D (ev6 #4) | No |
| `0x144f5d830` (`sub rcx,0xa8; jmp dtor`) | T (ev4) | No |
| `0x1442edee0` (adjust → `0x1412cdf60`) | T (ev4) | No |
| `0x14463e690` (audio-lock) | D (ev3) | No |
| `0x144632e50` (audio-lock) | D (ev3) | No |
| `0x144639480` (audio-lock) | D (ev3) | No |
| `0x14463e5e0` (8 B predicate) | T/G (ev4) | No |
| `0x144f5d80c` (`sub rcx,0x100; jmp dtor`) | T (ev4) | No |
| `0x144c44d0c` (adjust → `0x1412cdf60`) | T (ev4) | No |
| `0x144639ca0` (guarded dispatch) | D (ev3) | No |
| `0x144c43320` (guarded lookup) | D (ev5) | No |
| `0x144c432a0` (guarded lookup) | D (ev5) | No |
| `0x141fa56f0` (`mov al,0x7f; ret`) | G (ev5) | No |
| `0x144640ae0` (guard stub) | N (ev5) | No |
| `0x144f5d818` (`sub rcx,0x108; jmp dtor`) | T (ev4) | No |
| `0x144c44d18` (adjust → `0x1412cdf60`) | T (ev5) | No |
| `0x144c43660` (trivial setter) | D (ev5) | No |
| `0x144f5f3d0` (sibling dtor) | D (ev5) | No |

(35 rows: 20 D + 7 T + 4 G + 2 S + 2 N = 35 distinct; entry counts 37+17+6+21+4 = 85 ✓ per ev6/ev9.)

**Ghidra decision (recorded): ZERO invocations spent this pass.** The brief authorizes
decompilation only of still-unclassified distinct targets (budget ≤12) in one invocation. The
unclassified set is empty (ev6 closed it; ev9 additionally closed the secondary AITask vtable
occupants `0x1442eb7e0/720/660` and the `::Tick`/`::EnterState` string-xref wrappers offline).
Spending the invocation would redo classified slots, which the brief forbids. Cmdline/wall/exit:
none — no invocation exists to quote; prior passes' records stand in evidence6/7/8/9.

**TASK 2 verdict: TERMINAL-tick (exhausted).** Tick **not FOUND** in any of the 85 slots; the
slot question is exhaustively answered. StateTree stays shadow-only (PORT_DECISION #442);
**F08-18/F08-25 tick legs remain TERMINAL-STILL_UNVERIFIED** (unchanged verdict). Do not re-run
slot decompilation on these sites.

---

## Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| 04-50 | DXIL / HorizonFalloff | **TERMINAL-DXIL-tooling** (unchanged; entry decode now proven from bytes — `Size` gap-exact, ΣSize=region; complete PS stream absent by 538/438/691 B; 3 span-rebuilt candidates + 3 raw + 3 bare-BC dxv runs, 0 accepted, 0 ops) |
| F08-18 | StateTree tick/trace semantics | **TERMINAL-STILL_UNVERIFIED** (unchanged; 35/35 distinct classified, 0 tick bodies, 0 Ghidra spent) |
| F08-25 | tick leg per brief (values ticket) | **TERMINAL-STILL_UNVERIFIED** (unchanged) |

**Counts:** RESOLVED this pass: entry-decode question (both-ways decode on 8 targets + entry0
sanity; authoritative field = `Size`; brief base 288444 refuted → 288448); complete-stream
question (negative, exact arithmetic). TERMINAL: 04-50 DXIL leg, F08-18/F08-25 tick legs
(verdicts unchanged). Net ticket movement: **+0 closed**; TASK 2's remaining work is proven to
be zero (0 unclassified distinct ≤ 12 budget).

## Invocation + extraction records (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** **0 invocations** (max-one ceiling, heap≤8G; spend condition not triggered — no
  unclassified distinct target exists). No cmdline/wall/exit to quote.
- **dxv/dxc:** DXC/DXV v1.10.2611; this pass: 1 control compile + 1 control dxv (rc=0
  `Validation succeeded.`) + 1 control bare-BC dxv (rc=1, validator-version error, recorded
  as-is) + 3 span-rebuilt candidates (`Validation failed.`) + 3 raw-blob dxv
  (`Validation failed - error code 0x80070016.`) + 3 bare-BC dxv (`Invalid bitcode size` /
  `0x80004005`) + 3 `dxc -dumpbin` (rc=-11, no output). Candidate files:
  `/tmp/msky10/cand10/e{3297,3299,3300}_{span6_md5,barebc}.bin`; control:
  `/tmp/msky10/dxvctrl/ctrl.dxbc`.
- **Extraction (python struct reads, this pass):** archive chain re-derived (833/12922/833/
  12922/9782/32760; bases 275116/288448; codeStart 795682); ΣSize=127,473,593=region;
  all 8 targets `codeStart+Offset`/`Size` sha256 == `/tmp/msky_signed/*.bin` (table in (c)).
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence10.md` (this file).
  Scratch (`/tmp` only): `msky10/{dxvctrl/,cand10/}`. Zero `make`/Godot/gate runs; zero
  game-code edits.
- **Per-task verdicts:** TASK 1 **TERMINAL-DXIL** (decode resolved; stream truncated by
  construction; 0 dxv-accepted, 0 HorizonFalloff ops). TASK 2 **TERMINAL-tick** (35/35
  classified; zero tick bodies; zero Ghidra spent).
