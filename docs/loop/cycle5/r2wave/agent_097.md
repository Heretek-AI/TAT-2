# Agent 097 — slice `0x146c48b0a`–`0x146d6675c` (wave 5, final)

Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (base `0x140000000`).

## Census

- `.pdata` (VA `0x149713000`, fileoff `0x936d200`, 12-byte records, RVAs → +base):
  4,206 raw begins in slice → **2,778 merged function starts** (chained chunks
  merged, split on prev-byte `0xcc`/`0xc3` per agents 018/020), covering
  1,099,741 bytes.
- Size histogram top: 85×58 · 135×55 · 230×54 · 124×52 · 105×47 · 43×36 ·
  52×25 · 185×24 · 53×23 … (no 47 B lazy-getter dominance — this tail slice
  is SDK/parser code, unlike the Engine registration slices).
- `aflj.json` seeds in slice: **0** (matches `SLICES.md`).
- Verified with `af`+`pdf` / `pd` (r2, read-only): 32 candidates
  (26 evenly spaced + 6 largest), all tabled below.
- Straddlers handed off: **`0x146c48620` size 4104 crosses LO `0x146c48b0a` →
  agent_096 owns it**; **`0x146d665d0` size 4665 crosses HI `0x146d6675c` →
  agent_098 owns it; neither tabled here.**

## Table

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x146c49630 | 5750 | `pdf`: cookie `[0x149345ec0]`; 17-case switch on `[r14+0x40]` (`cmp eax,0x10; ja`), jmptbl `0x146c4a68c`; calls `0x146c55ad0`/`0x146c58050` | `JSON`, `object`, `object key`, `array`, `number overflow parsing`, `…contains the expected JSON` | JSON parser core (GameAnalytics SDK JSON) | high (strings+switch) |
| 0x146c53060 | 1148 | `pdf`: same JSON cluster callees (`0x146c45a80`, `0x146c556d0`); `Invalid…`-family | `cannot get value` | JSON value accessor in same cluster | high (strings) / name none |
| 0x146c5c4c0 | 131 | `pdf`: flag test `[rcx+0x10]&0x100` → `_tolower` import (`MSVCP140` ctype); alloc `0x14512d210` | — | std::string case-transform helper | high (shape) |
| 0x146c67700 | 843 | `pdf`: cookie; SQL-string leas throughout | `INSERT OR REPLACE INTO ga_state (key, value) VALUES(?, ?);`, `DELETE FROM ga_state WHERE key = ?;;` | GameAnalytics state-store SQL layer | high (strings) |
| 0x146c745d0 | 7950 | `pdf`: call `0x146c81f00` head; GA callees `0x146c44840/44fd0/45ca0…` | `DELETE FROM ga_events WHERE status = '%s';`, `Event queue: %d events sent.`, `Event queue: Failed to send events to collector…` | GameAnalytics event-queue sender giant | high (strings) |
| 0x146c7a050 | 97 | `pdf`: SSO-string shape — `cmp rdx,0xf` on `[rcx+0x20]`, `[rcx-8]` fallback, release `0x140faebf0` | — | std::string dtor/reset helper | high (shape) |
| 0x146c7c900 | 8040 | `pdf`: GA callees; `0x146c60f20`/`0x146c61130` | `SELECT * FROM ga_progression;;`, `SELECT * FROM ga_state;;`, `configs_hash`, `default_user_id`, `dimension01..03`, `ab_id`, `cannot get value` | GameAnalytics progression/state loader giant | high (strings) |
| 0x146c849b0 | 6696 | `pdf`: alloc `0x20` via `0x14512d210` early; GA session strings | `Could not start session: SDK is disabled.`, `Init call (session start) failed …`, `Initialize SDK failed - Unauthorized`, `Starting a new session.` | GameAnalytics session-init giant | high (strings) |
| 0x146c8d390 | 671 | `pdf`: frame `0x2a8`; calls `0x146c9fcc0/9fe10/a0050/a0850` (in-slice cluster) | — | GA-adjacent worker (unresolved) | medium |
| 0x146c97070 | 32 | `pd`: `[rcx+0x40]` → null-check → vcall `[rax+0x10]`; else `__Xbad_function_call` | — | std::function-style invoke thunk | high (shape) |
| 0x146c98e00 | 7768 | `pdf`: GA callees `0x146c6a800/79ad0/7fa00/88b80` | `?game_key=`, `&config_vsn_supported=3`, `&interval_seconds=0&configs_hash=`, `Failed Init Call. Bad request. Response: %s`, `Sending 'init' URL: %s` | GameAnalytics init-request builder giant | high (strings) |
| 0x146ca3ba0 | 242 | `pdf`: calls r2-symbol `AK::MemoryMgr::…DumpTempAllocsToFile…` (target `0x140f814e0`) + `0x146ca4210` | — | Wwise AK memory wrapper | high (symbol) |
| 0x146ca8530 | 72 | `pdf`: `[rcx-8]` size-cmp `0xd0` gate → `call rax` indirect free | — | sized-free helper (AK cluster) | high (shape) |
| 0x146cac4e0 | 102 | `pdf`: AK callee; `call rax`; `0x146ca4580` | — | AK memory wrapper (twin shape of 0x146ca3ba0) | high (shape) |
| 0x146cb1b80 | 135 | `pdf`: sentinel local `-2`; alloc `0x14512d210`; `call 0x146cbe420`; `call [rax]` | — | AK alloc-and-dispatch wrapper | high (shape) |
| 0x146cb5fd0 | 135 | `pdf`: twin of above — callee `0x146cc4780` | — | AK alloc-and-dispatch wrapper (twin) | high (shape) |
| 0x146cbb1d0 | 750 | `pdf`: AK callee; callees `0x146ca6770/69d0/ae220`; `vector<T> too long` guard | `vector<T> too long` | AK container grow helper | high (strings+shape) |
| 0x146cc2240 | 215 | `pdf`: `-2` sentinel; AK callee; `lea rax,[0x1482dc380]` (.rdata) | — | AK descriptor/register wrapper | medium-high |
| 0x146cc75e0 | 173 | `pdf`: `-2` sentinel; AK callee; `0x146cae220` | — | AK wrapper | high (shape) |
| 0x146ccbbd0 | 78 | `pdf`: AK callee at head; `call rax` | — | AK thin wrapper | high (shape) |
| 0x146cd0350 | 228 | `pdf`: `-2` sentinel; AK callee; `lea rbx,[0x1482dc390]`; `0x146ca2f70/3110` | — | AK descriptor/register wrapper (sibling of 0x146cc2240) | high (shape) |
| 0x146cd9f80 | 6890 | `pdf`: 4-arg head (`lea rdx,[rbx+0x228]`); callees `0x146cdc0c0…0x146cde6b0` run | `CDATA`, `ENTITY`, `IDREF`, `IDREFS`, `NMTOKEN`, `NMTOKENS`, `ENTITIES` (DTD keyword table @ `0x148b0cbf0`) | XML/DTD parser giant | high (strings) |
| 0x146cde010 | 390 | `pdf`: `call [rax]` vcall; callee `0x146cd9220` | — | XML-parser helper (in `0x146cd9f80` call run) | medium-high |
| 0x146cef980 | 73 | `pd`: vtable `lea rax,[0x148b0f7d0]`→`[rcx]`; `call [rax]` ×2 | — | object dtor-shaped reset | high (shape) |
| 0x146cf98e0 | 7350 | `pd` head only (pdf refused, `bbsum`): cookie `[0x149345ec0]`, frame `0x2f8`, xmm6–8 saves, float consts `0x4090000000000000`/`0x3f5…` `.rdata` | — | unnamed float-heavy giant (needs deeper pass) | high (boundaries) / name none |
| 0x146cfc6a0 | 116 | `pdf`: vcall `[rax+8]` w/ `[var+0x30]` out-param; error-fold `lea ebx,[rax-1]` | — | COM-style query wrapper | high (shape) |
| 0x146d08740 | 123 | `pd`: null/negative guards on rdx/r8; range check `cmp rdi,[rcx+8]-[rcx]`; grow `0x146d087c0`; `memmove` import | — | dynamic-array append helper | high (shape) |
| 0x146d18ae0 | 378 | `pd`: zero-init stack structs; `call 0x146d19e50` gate; callees `0x146d19390/19e50/1ab60` | — | codec-variant worker (unresolved) | medium |
| 0x146d26710 | 43 | `pd`: vtable `lea rax,[0x148b11940]`→`[rcx]`; `test dl,1` → sized delete `edx=0x40; call 0x140faebf0` | — | scalar dtor (64 B object) | high (shape) |
| 0x146d32280 | 2629 | `pdf`: callees `0x146d29ad0/31c70/34870/352b0/38710…` | `Invalid block size.` | inflate/block-decoder worker (zlib-like) | medium-high (strings) |
| 0x146d43a90 | 556 | `pd` head: index doubling `lea rbx,[rdx+rdx]`, `lea rdi,[r9+r9]`, `movq xmm,[rcx+rdx]` | — | unrolled stride-copy kernel (unresolved) | medium |
| 0x146d4a7c0 | 98 | `pd` head: self-ref stack-node setup (`lea r10,[r11+0x30]`, `[rsp+0x30]=4`); `call 0x140cd2d50`; pdf `bbsum` refusal | — | list-node/queue helper (unresolved) | medium-low |

## Shared knowledge (reusable)

- **Slice composition** (2,778 merged / 1.10 MB, near `.text` tail): third-party
  SDK code, not Engine registration. Zones, in VA order:
  (a) **GameAnalytics SDK** `0x146c49630`–`0x146c98e00`: JSON parser core
  `0x146c49630` (17-case switch on `[this+0x40]`, jmptbl `0x146c4a68c`, JSON
  error strings), accessor `0x146c53060`, SQL state store `0x146c67700`
  (`ga_state`), event queue `0x146c745d0` (`ga_events`), progression loader
  `0x146c7c900` (`ga_progression`/`configs_hash`/`dimension01..03`), session
  init `0x146c849b0`, init-URL builder `0x146c98e00`
  (`?game_key=`/`&config_vsn_supported=3`). Shared GA callees:
  `0x146c44fd0`, `0x146c45a80`, `0x146c45ca0`, `0x146c462a0`, `0x146c4b890`,
  `0x146c4bdb0`, `0x146c4cd70`, `0x146c52eb0`, `0x146c60f20`.
  (b) **Wwise AK memory wrappers** `0x146ca3ba0`–`0x146cd0350`: r2 resolves
  the recurring callee at these heads to `AK::MemoryMgr::…` symbol
  (`sym.…__DumpTempAllocsToFile…`, target `0x140f814e0` — note: same VA
  agent_045 saw stored in a UClass-reg slot `[r11+8]`; treat as shared
  helper/thunk, do not double-claim). Wrapper idiom: stack local seeded
  `-2` (`mov qword [var],0xfffffffffffffffe`), AK call, then `call rax` /
  cluster callee (`0x146ca4580`, `0x146cae220`, `0x146cbe420`, `0x146cc4780`).
  135 B pair `0x146cb1b80`/`0x146cb5fd0` are alloc-and-dispatch twins.
  (c) **XML/DTD parser** `0x146cd9f80` (6890 B) with DTD keyword strings
  (`CDATA`/`ENTITY`/`IDREF`/`NMTOKEN`… @ `0x148b0cbf0`); helper chain
  `0x146cdc0c0`…`0x146cde6b0`, incl. `0x146cde010`.
  (d) **Tail codecs/utilities** `0x146cef980`–slice end: vtable dtors
  (`0x146cef980`, `0x146d26710` with 64 B sized delete via `0x140faebf0`),
  float giant `0x146cf98e0` (pdf-refused), array-append `0x146d08740`
  (grow `0x146d087c0` + `memmove`), block decoder `0x146d32280`
  (`Invalid block size.`).
- **Reusable callees touched here:** cookie `[0x149345ec0]` (9 hits in the
  verified set), `0x14512d210` (alloc, agent_039/045 anchor), `0x140faebf0`
  (release/sized-delete, agent_039/045 anchor), `0x140f814e0` (r2 AK symbol;
  see caveat above), `memmove`/`_tolower` (MSVCP140 imports),
  `__Xbad_function_call` (std::function empty-invoke, `0x146c97070`).
- **Straddler hand-offs:** `0x146c48620` (4104 B) → agent_096;
  `0x146d665d0` (4665 B) → agent_098.

## Honest negatives

- No CVar-singleton (`[0x14937e3d0]`), fn-quintet (`0x141118070`…),
  `__chkstk` (`0x146e757c0`), TLS `0xfa4`, 47 B lazy-getter callees
  (`0x141350320`…), FName callee (`0x141135e50`), or UClass tail
  (`0x1412243b0`) calls in the 32 verified functions (grep of pdf output:
  0 hits each). Cookie `[0x149345ec0]` is the only INDEX anchor present.
- No `TAT.hpp` gameplay names provable: identities here are third-party SDK
  (GameAnalytics / Wwise AK / XML parser) + MSVC stdlib helpers; all names
  above come from in-binary strings or r2 symbol resolution, none invented.
- `0x146cf98e0` and `0x146d4a7c0`: r2 `pdf` refused (`Linear size differs…
  bbsum`) — tabled from `pd` heads only; bodies unverified.
- 135 B/85 B size twins were spot-verified, not census-verified slice-wide;
  family counts (85×58, 135×55, 230×54) are merged-size histogram only.
