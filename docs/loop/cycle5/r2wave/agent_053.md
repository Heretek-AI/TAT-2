# Agent 053 — wave 3 shard

- Slice (SLICES.md authoritative): `0x143b2acf5` – `0x143c48947`, aa-seeds 0.
- Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- Method: `.pdata` census via python `struct` (VA `0x149713000`, fileoff `0x936d200`, size `0x5d4c00`, 12-byte records; RVA + base `0x140000000`), chained-chunk merge split on prev-byte `0xcc`/`0xc3` (INDEX correction, agents 020/023), then `timeout 120 r2 -q -e scr.color=0 -c 'af/pdf/pd …'` verification. No Ghidra, no `aaa`, no `-w`.

## Census

- Raw `.pdata` begins in slice: **5,492**
- After chained-merge with `0xcc`/`0xc3` split: **3,228** merged begins (census upper bound — see cold-chunk caveat below).
- `aflj.json` seeds in slice: **0** (matches SLICES.md).
- Size histogram (top): 166B×229, 47B×103, 175B×90, 55B×50, 70B×24, 131B×23, 159B×22, 174B×22, 97B×21, 33B×21, 139B×20, 328B×20.
- Dominant families: 166B/175B shader-param appenders (tail run, § below), 47B lazy-singleton getters, assorted medium/large renderer/material bodies.
- **Cold-chunk caveat (verified):** `0x143b2b01e` (86B) has no prologue — `pd` shows a `call [r8+0xe40]` continuation that is the internal cold target (`jne 0x143b2b01e`) of `0x143b2af60`, itself separated only by the preceding `ret` (`0xc3`). Blind `0xc3`-split therefore *over-counts* cold chunks as functions even as it correctly prevents clone-swallowing (agent_020 case). Treat 3,228 as an upper bound; true logical function count is lower by the unknown number of such cold chunks.

## Straddlers / boundaries

- **LO straddler (belongs to agent_052, not tabled here):** begin `0x143b2abc0`, size 479, end `0x143b2ad9f` — crosses LO `0x143b2acf5`. First in-slice begin is `0x143b2ada0` (immediately after, 1-byte `0xcc` gap).
- **HI straddler (owner 053 — begin in slice, end crosses into agent_054):** `0x143c48920`, 166B, end `0x143c489c6` > HI `0x143c48947`. Tabled below. Next begin `0x143c489d0` (175B) belongs to agent_054; the tail of `0x143c48920` does `lea rax,[0x143c489d0]` (next-fn pointer idiom of the appender family), consistent with handoff at `0x143c489d0`.

## Tabled rows (r2-verified `af`/`pdf`/`pd`)

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x143b2ada0 | 436 | `pdf`: null/tests on `[rcx+0xb90]`,`[rcx+0x13f0]`; vcalls `[rax+0x698]/[rax+0x690]/[rax+0x7b8]`; call `0x14334d210` cmp 3; call `0x1413548a0`; vcall `[r9+0x278]`; global `[0x14948fa80]` gate | — | unnamed (vtable-heavy object method) | high (boundary), unnamed |
| 0x143b2af60 | 190* | `pdf`: `[rcx+0x378]` gate, call `0x14334d210` cmp 3, vcalls `[r8+0x7a8]/[rax+0xed0]/[r8+0xe40]`; stack struct `{0,byte=1,0x40000000}` arg | — | unnamed | high (boundary) |
| 0x143b2b01e | 86* | `pd`: **no prologue**, `call [r8+0xe40]` cold continuation of 0x143b2af60 (its `jne` target) | — | cold chunk of 0x143b2af60, **not** a standalone fn | high |
| 0x143b2b080 | 60 | `pd 40`: `[rcx+0xb0]`/`[rbx+0xd8]` guards, calls `0x14362d250`,`0x143b499e0`, tail `jmp 0x143568fb0` (r2 `af` over-merged fallthrough to 2483B — pdata 60B is authoritative) | — | unnamed thunk-wrapper | high |
| 0x143b2b0c0 | 31 | `pd`: call `0x1435fdd60`, `lea rcx,[rbx+0x288]`, tail `jmp 0x143b033f0` | — | unnamed | high |
| 0x143b2b0e0 | 474 | `pd`: GS cookie `[0x149345ec0]`, `[rcx+0x2f0]` chain, byte `[0x1491f770c]`, `[rbx+0x170]==3` branch to vcalls `[rax+0x7c8]/[rax+0x778]` | — | unnamed | high |
| 0x143b2b2c0 | 361 | `pd`: calls `0x14333b4b0`,`0x1438ead30`,`0x1412cf270`; `[rdi+0x350]` walk, vcall `[rax+0x1a0]`, call `0x1437aa830` | — | unnamed | high |
| 0x143b2b430 | 27 | `pd`: call `0x1435691f0`, tail `jmp 0x143b551a0` | — | unnamed thunk | high |
| 0x143b31160 | 2115 | `pd`: GS cookie, xmm6–xmm15 save, `cvtps2pd` from `[0x146ffd5f0]/[0x146ffd5d0]/[0x146ffd610]`, stride `r9=[rax+rax*2]<<5+[r8]` | — | unnamed SIMD/vector kernel | medium |
| 0x143b37f70 | 47 | `pd`: `[rcx]==0` early-out `xor al,al`; else call `0x141c96d30`, store `[rax]`→`[rbx]`, return 1 | — | unnamed accessor/copy-out | high |
| 0x143b447e0 | 166 | `pd`: xmm struct shuffling, calls `0x1434daea0`,`0x1434d1960`; (166B-size coincidence — **not** the lea-string appender shape) | — | unnamed | high |
| 0x143b52d70 | 220 | `pd`: calls `0x14359c3f0`,`0x142d9e5c0`×2 (offsets +0x240/+0x250,+0x280/+0x290), `0x141d90290`,`0x141c4ce70`,`0x14357cc30` via `[rbx+0xa0]` | — | unnamed destructor/cleanup-shaped | medium |
| 0x143b76480 | 140 | `pd`: `AcquireSRWLockExclusive` import, call `0x143b8fa60`,`0x143b6dab0` (cmp -1), stride 0x98, call `0x143b7e530`, tail `jmp ReleaseSRWLockExclusive` | — | unnamed SRWLOCK-guarded lookup | high |
| 0x143ba6ea0 | 47 | `pd`: lazy singleton `[0x14960bf50]`, init `call 0x141350d60` with `lea rcx,[0x14960bf50]`, `lea rdx,[0x149227ae8]` | — | lazy-singleton getter (family) | high (family) |
| 0x143ba6ed0 | 47 | `pd`: identical shape, global `[0x14960c1d0]`, descriptor `[0x149227c30]`, same callee `0x141350d60` | — | lazy-singleton getter (family) | high (family) |
| 0x143bd16b0 | 182 | `pd`: `[rcx+0x588]/[rcx+0x58c]` count clamp (min 8), alloc via `0x14100e230`, stride `imul 0xb0`, magic-mul `0x2e8ba2e8ba2e8ba3` | — | unnamed array-reserve/grow | medium |
| 0x143bf2070 | 6725 | `pd`: GS cookie, `[rcx+0x80]` word index ×3 stride, `[r11+0x58]` table walk, -1 sentinel | — | unnamed large body | medium |
| 0x143c067b0 | 131 | `pd`: `[rcx+8]/[rcx+0xc]` count/capacity, `cmp rax,0x4000`, realloc-ish via `0x14100e230`, commit calls `0x140fb37c0` with type word 2 | — | unnamed container grow | medium |
| 0x143c19180 | 6905 | `pd`: byte-wise XOR-fold loop (`xor/and {1,2,4,8,0x10,0x20,0x40}` over `[rcx]`/`[rdx]`) | — | unnamed bitfield/blend kernel (byte-parallel) | medium |
| 0x143c2ce40 | 11700 | `pd`: float lerp chain — flag bits on `[rdx]` test 1/2/4/8…, `minss` clamp vs `[0x146fdc0d0]=1.0`, `subss/mulss/addss` per channel into `[rbx+0x38…]` (`rbx=rcx+0x1d20`) | — | unnamed param-blend/interp body | medium |
| 0x143c34940 | 12149 | `pd 50`: biggest in slice; xmm6–xmm15 save, `sub rsp,0x940`, GS cookie, `[rdi+0x200…0x240]` matrix copies into frame | — | unnamed large kernel | medium |
| 0x143c47550 | 166 | `pd`: appender shape — `movsxd rdi,[rdx+8]`, `lea rax,[string]`, type `0x4c2`, size `0x1a50`, grow call `0x140fd5fa0`, 48B record store, tail `lea rax,[0x143c47600]` | `VolumetricLightmapWorldToUVAdd` @0x147a33ae8 | shader-param appender (166B family, cf agent_030) | high (family) |
| 0x143c476b0 | 175 | `pd`: same shape, type `0x4c2`, size `0x1390`, extra fields `{4,2}` (why 175B not 166B) | `WorldCameraMovementSinceLastFrame` @0x147998d10 | shader-param appender (175B variant) | high (family) |
| 0x143c47760 | 175 | `pd` (fallthrough in same batch) | `WorldDepthToPixelWorldRadius` @0x147a34380 | shader-param appender (175B variant) | high (family) |
| 0x143c48920 | 166 | `pd`: appender shape, type `0x300`, size `0x150`, grow `0x140fd5fa0`, tail `lea rax,[0x143c489d0]`; **straddles HI** (see above) | `DirectionalLightNumCascades` @0x147a31cf0 | shader-param appender (166B family) | high (family) |

\* `0x143b2af60`+`0x143b2b01e`: pdata sizes 190+86=276 = the `af` size r2 reported for `0x143b2af60` including its cold chunk — corroborates the cold-chunk reading.

Rows tabled: **25** (plus LO-straddler handoff to agent_052 and HI-next handoff to agent_054).

## Shared knowledge (reusable anchors)

- **166B/175B shader-param appender run** dominates the slice tail (first 166B at `0x143b447e0` is a size coincidence, a different body; the true run is dense at the tail, e.g. `0x143c47550`…`0x143c48920` with 159/166/175B alternation). Verified shape: `movsxd rdi,[rdx+8]; lea rax,[.rdata string]; mov [rsp+0x20],rax; lea rax,[0x146fd9b80]; mov dword [rsp+0x30],TYPE; mov dword [rsp+0x34],SIZE; …; cmp eax,[rdx+0xc]; jbe skip; call 0x140fd5fa0` (grow callee — same anchor as agents 030/031/033/034/036/039 per INDEX), then 3×16B `movups` record store at `[rax+(rdi*3)*8]`, tail `lea rax,[next_fn]; ret`. Second lea target is uniformly `0x146fd9b80`. 175B variant = extra `{dword 4, dword 2}` fields. Strings are renderer uniform names (`VolumetricLightmapWorldToUVAdd`, `WorldCameraMovementSinceLastFrame`, `WorldDepthToPixelWorldRadius`, `DirectionalLightNumCascades`) — uniform names, **not** function names; do not promote to candidate fn names.
- **47B lazy-singleton getter family** (×103 at 47B in slice): `test [global],rax; jne ret; lea rdx,[descriptor]; lea rcx,[global]; call 0x141350d60; mov rax,[global]; ret`. Callee `0x141350d60` verified live: calls descriptor's three function pointers (`[rdx]`,`[rdx+8]`,`[rdx+0x10]`) — a generic lazy-init/once helper, *not* the FName callee `0x141135e50` and *not* the CVar lazy-init `0x140fdae60`. Examples: `0x143ba6ea0`→global `0x14960bf50`/desc `0x149227ae8`; `0x143ba6ed0`→global `0x14960c1d0`/desc `0x149227c30`. Consecutive 47B getters tile with `0xcc` padding.
- **CVar singleton `[0x14937e3d0]` / registrar vcall `+0x98` / fn-quintet / TLS `0xfa4` / shared tail `0x146e75dac`: not observed** in any `pd` sample in this slice (no evidence either way slice-wide — not exhaustively scanned; do not assume absence).
- **GS cookie `[0x149345ec0]`** (`xor rax,rsp`) is a recurring prologue marker in the large bodies (`0x143b2b0e0`, `0x143b31160`, `0x143bf2070`, `0x143c34940`) — useful boundary corroboration, shared with INDEX cohorts.
- **Cold-chunk over-count warning:** prev-byte `0xc3` splits also separate genuine cold chunks (evidence: `0x143b2b01e`). Neighbor agents reusing the merged census should expect the same inflation.
- Grow/realloc callees seen: `0x140fd5fa0` (appender grow, INDEX anchor), `0x14100e230` (alloc in `0x143bd16b0`/`0x143c067b0`).

## Honest negatives

- No `TAT.hpp` gameplay names provable in this slice: the appender strings are shader-uniform literals, grepped against `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` with no function-name match; all candidates above stay unnamed/generic. Unnamed is the honest default.
- Large bodies (`0x143c34940` 12149B, `0x143c2ce40` 11700B, `0x143c19180` 6905B, `0x143bf2070` 6725B) characterized from prologue/first-40-insns only — internal structure, callees beyond the head, and any lea-string refs deeper in are **not verified**.
- `strings.txt` (UTF-8) would miss UTF-16LE refs; appender strings above were resolved inline by r2 `pd` on `.rdata` leas, which is the evidence cited. Other bodies may reference wide strings not sampled.
- Census 3,228 is a merged-begin upper bound, not a verified logical-function count (cold chunks, §Census).
