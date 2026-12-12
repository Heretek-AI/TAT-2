# Agent 045 — slice `0x14323ca66`–`0x14335a6b8` (wave 3)

Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (base `0x140000000`).

## Census

- `.pdata` (VA `0x149713000`, fileoff `0x936d200`, 12-byte records, RVAs → +base):
  **7,293 merged function starts** in slice (chained chunks merged, split on
  prev-byte `0xcc`/`0xc3` per agents 020/023), covering 1,067,883 bytes.
- Size histogram top: 47×2,418 · 55×789 · 174×631 · 53×331 · 88×173 · 167×93 …
- `aflj.json` seeds in slice: **0** (matches `SLICES.md`).
- Verified with `af`+`pdf` / `pd` (r2, read-only): 54 candidates (42 evenly
  spaced + 8 largest + 4 re-probes). 35 tabled below.
- Straddler handed off: **`0x14335a610` size 2483 crosses HI `0x14335a6b8` →
  agent_046 owns it; not tabled here.**

## Table

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x14323cbe0 | 500 | `pd`: vtable `lea rax,[0x147658448]`→`[rcx]`; array walk `[rcx+0x228]`/`movsxd [rcx+0x230]` count, 8-byte stride | — | array-walk helper | high (shape) / name none |
| 0x143248030 | 5146 | `pd`: `mov eax,0x1058; call 0x146e757c0` (`__chkstk`, agent-shared); cookie `[0x149345ec0]`; `[rcx+0x158]` byte gate | — | unnamed giant (needs deeper pass) | high (boundaries) / name none |
| 0x143249770 | 110 | `pdf`: `[rcx+0x169]` byte gate; vcall `[rax+0x48]` on `[this+0x10]`; callback ptr `lea 0x143249740` on stack; global `[0x1491800c8]` | — | gated delegate-invoke helper | high (shape) |
| 0x143256d50 | 232 | `pdf`: if `[rcx+0x130]` non-null use `[rcx+0x140]` else `rcx+0x150`; vcall `+0x10`; then `[this+0xf0]` branch, releases via `0x140fffa60` | — | member-dispatch/teardown helper | high (shape) |
| 0x143257760 | 3894 | `pd` head: `movsxd rbx,[rcx+0x10]` count, `[rcx+8]` base ptr, frame `0x190` | — | unnamed (head only) | medium |
| 0x143264ef0 | 3995 | `pdf` (batch4): TLS-ish giant; strings at `0x143265110/0x1432651a7/0x1432651d5` | `LocalFileReplay` ×3 | replay-related registration/dispatch (unresolved) | high (strings) / name none |
| 0x1432662a0 | 283 | `pdf`: cookie `[0x149345ec0]`; `call 0x140fa3680` ×3 seen; `0x14100c060` sized alloc | — | unnamed worker | high (shape) |
| 0x143275860 | 47 | `pdf`: test `[0x1495d65e8]`; null → `lea rdx,[0x14765de30]` (.rdata desc), `lea rcx,&global`, `call 0x141350320` | — (desc is data, not string) | lazy-singleton getter (agent_042/043/044 family) | high |
| 0x14327ee50 | 263 | `pdf`: vtable `lea [0x147662788]`→`[rcx]`; reads `[this+0x118]`/`[this+0x120]`; release `0x140fffa60`; flag-bit teardown | — | ctor/dtor-shaped member owner | high (shape) |
| 0x1432823b0 | 4006 | `pdf`/`pd`: TLS `gs:[0x58]`, token `0xfa4` (`mov edx,0xfa4`, `[0x149711fd8]`); cmp guard `[0x1495d7a08]`; hash-mix (`imul 0x85ebca6b`) | `MassFragment`, `MassTag`, `MassChunkFragment`, `MassSharedFragment`, `MassConstSharedFragment` | Mass-fragment registration giant (UE MassEntity) | high (strings+TLS) |
| 0x143285290 | 4038 | `pd` head: `movzx ebx,word [rcx+0x260]` (word-index shape, cf. agent_042 bitset family) | — | unnamed (head only) | medium |
| 0x14328d6a0 | 53 | `pdf`: `mov ecx,0x10; call 0x14512d210` (alloc); vtable `lea [0x147663f18]`→`[rax]`; `[rax+8]=8`, `[rax+0xc]=8` | — | 16-byte object factory (twin @0x14331baa0 vtable `0x147791330`) | high (shape) |
| 0x143290f90 | 47 | `pdf` (batch1): test `[0x1495d8120]`; `lea rdx,[0x14766bc30]` | — | 47 B lazy getter | high (shape) |
| 0x143295390 | 47 | `pdf` (batch1): test `[0x1495d8580]`; `lea rdx,[0x1491cd8b0]` (.data desc) | — | 47 B lazy getter | high (shape) |
| 0x1432993a0 | 6935 | `pd`: byte twiddle on `[rcx]`/`[rdx]` — `xor/and` masks `1,2,4…` sequence (largest fn in slice) | — | bit-buffer/bit-packing kernel (unresolved) | high (boundaries) |
| 0x14329b100 | 99 | `pdf`: vtable pair `0x147677940`→`[rcx]`, `0x147677f48`→`[rcx+0x28]`; base `0x1435b71c0`; flag bits 1/4 teardown | — | two-vtable object ctor | high (shape) |
| 0x14329eb10 | 167 | `pdf`: UClass-reg shape — slots `[r11+8]=0x140f814e0`, `[r11-0x10]=0x141199490`; flags `0x10000000`, size `0x110`; `call 0x1412243b0` | `EdGraphPin_Deprecated`, `/Script/Engine`, `Engine` | UClass registration stub (short variant of agent_042's 174 B family) | high |
| 0x1432a32a0 | 55 | `pdf`: test `[0x1495d9b08]`; null → `call 0x1432a41b0`; `lea r8,"CollisionResponseContainer"`; `lea rcx,[0x1432ab670]`; `call 0x141357390`; store global | `CollisionResponseContainer` | named-type lazy getter (55 B family) | high |
| 0x1432a6570 | 62 | `pdf`: vcall `[rax+8]` on `[rcx]` w/ stack out-param; `call 0x1432aa770`; cookie exit | — | query wrapper | high (shape) |
| 0x1432b3290 | 47 | `pdf`: test `[0x1495da6e8]`; `lea rdx,[0x1491d21f0]` (.data desc); `call 0x1413508e0` | — | 47 B lazy getter via `0x1413508e0` | high |
| 0x1432b7570 | 156 | `pdf` head: `call 0x141323c70`; `cmp qword [arg2+0x20],0` branch (property-walk sibling shape; walks `0x141368d90/dc0` per R2_ANCHORS not re-verified in head) | — | travel/property helper (unresolved) | medium |
| 0x1432bcfe0 | 47 | `pdf` (batch2): test `[0x1495daab8]`; desc `0x1476be2e0` | — | 47 B lazy getter | high (shape) |
| 0x1432c3d20 | 47 | `pdf` (batch2): test `[0x1495daf28]`; desc `0x1476c4390` | — | 47 B lazy getter | high (shape) |
| 0x1432c85c0 | 88 | `pdf`: vtable `lea [0x1476cd410]`→`[rcx]`; base `0x1432c82c0`; flag teardown `0x140faebf0` | — | object ctor (vtable `0x1476cd410` also agent_054's MaterialExpression ctor stamp) | high (shape) |
| 0x1432ccca0 | 47 | `pdf` (batch2): test `[0x1495dbbf0]`; desc `0x1476d7740` | — | 47 B lazy getter | high (shape) |
| 0x1432d1930 | 47 | `pdf` (batch2): test `[0x1495dc280]`; desc `0x1476e2110` | — | 47 B lazy getter | high (shape) |
| 0x1432d62e0 | 174 | `pdf` (batch2): 174 B reg stub, `call 0x1412243b0` (agent_042 family) | `MaterialExpressionSparseVolumeTextureObjectParameter`, `/Script/Engine`, `Engine` | UClass registration stub | high |
| 0x1432df130 | 140 | `pdf` head: pointer-range loop `sub r14,rdx` (r8−rdx), stride walk `[r14+rbx]` | — | range-fill helper | medium |
| 0x1432ec240 | 115 | `pdf`: vtable swap `0x14772a060`→`0x147725620`; release `[this+0x38]` via `0x140fffa60` | — | dtor-shaped reset | high (shape) |
| 0x1432f1ae0 | 115 | `pdf`: twin of above — vtables `0x14773f0e8`→`0x14773e0b8`; release `[this+0x50]` | — | dtor-shaped reset (twin) | high (shape) |
| 0x1432f5910 | 188 | `pdf`: vtable `0x14774d0a0`; member `[this+0xb8]`/`[this+0xc0]` via `0x1432f49b0`; release `0x140fffa60` | — | member-owner reset | high (shape) |
| 0x1432fa3e0 | 55 | `pdf` (batch3): 55 B named-getter shape, string lea | `PlatformInterfaceData` | named-type lazy getter | medium-high |
| 0x143302650 | 56 | `pdf`: `[rdx+0x20]` bump (`setne`/`add`); vcall `[rax+0x5a0]`; `add eax,-2; cmp eax,1; setbe al` | — | predicate/range-check helper | high (shape) |
| 0x143309df0 | 55 | `pdf`: test `[0x1495dfa48]`; `call 0x1432a41b0`; `lea r8,"ERuntimePartitionCellBoundsMethod"`; `lea rcx,[0x143309dc0]`; `call 0x1413572c0` | `ERuntimePartitionCellBoundsMethod` | named-type lazy getter (callee twin `0x1413572c0`) | high |
| 0x14330d6d0 | 47 | `pdf` (batch3): test `[0x1495dff90]`; desc `.data 0x1491dbb00` | — | 47 B lazy getter | high (shape) |
| 0x1433139b0 | 47 | `pdf` (batch3): test `[0x1495e05d8]`; desc `.data 0x1491dd570` (segment also shows `0x141324140` property calls — attribution to following fn, not claimed) | — | 47 B lazy getter | high (shape) |
| 0x143317320 | 202 | `pdf` head: `call 0x141324140`; `cmp [arg2+0x20],0`; `[arg2+0x18]` fetch | — | property-walk sibling (cf. 0x1432b7570) | medium |
| 0x14331baa0 | 53 | batch twin of `0x14328d6a0` (alloc `0x10` via `0x14512d210`, vtable `0x147791330`) | — | 16-byte object factory | medium-high |
| 0x14331f800 | 55 | `pdf` (batch3): 55 B named-getter shape | `StaticMaterialLayersParameter` | named-type lazy getter | medium-high |
| 0x143322f50 | 47 | `pdf` (batch3): test `[0x1495e0fb0]`; desc `.data 0x1491dfa70` | — | 47 B lazy getter | high (shape) |
| 0x143327140 | 55 | `pdf` (batch3): 55 B named-getter shape | `EVisibilityAggressiveness` | named-type lazy getter | medium-high |
| 0x1433413e0 | 5155 | `pdf` (batch4, line-attributed): cookie `[0x149345ec0]`, xmm6–11 save; string leas throughout | `ROLE: %i RemoteRole: %i NetNode: %i`, `No RootComponent`, `%s DELETED (IsValid() == false)`, `Location: %s Rotation: %s`, `Velocity: %s Speed: %f Speed2D: %f`, `P=%.2f`/`R=%.2f`/`V(0)`, `Overlapping …` | actor debug-dump / inspector formatter | high (strings) |
| 0x143344ae0 | 5686 | `pd` head: cookie; `[rcx+0x64]` bit0 one-shot gate (`or al,1`); copies transform block `[rcx+0x1c0]+0x1d0…0x200` to stack | — | placement/transform consumer (unresolved) | medium |

## Shared knowledge (reusable)

- **Slice composition** (7,293 merged / 1.07 MB): dominated by (a) **47 B lazy-singleton
  getters ×2,418** — test global `[0x1495dxxxx]` (slice globals run
  `0x1495d65e8`…`0x1495e2300`+); init callees verified here: `0x141350320`
  (0x143275860, `.rdata` desc) and `0x1413508e0` (0x1432b3290, `.data` desc) —
  same family as agents 042/043/044/054. Descriptor targets are **data, not
  strings**; do not string-name these. (b) **55 B named-type getters ×789** —
  test global; null → `call 0x1432a41b0` (shared resolver, new vs agents
  042–044); `lea r8,<name>; lea rcx,<fn>`; `call 0x141357390` (0x1432a32a0) or
  `0x1413572c0` (0x143309df0); store result to global; ret global. Names seen:
  `CollisionResponseContainer`, `PlatformInterfaceData`,
  `ERuntimePartitionCellBoundsMethod`, `StaticMaterialLayersParameter`,
  `EVisibilityAggressiveness` (all `/Script/Engine`-adjacent engine types;
  none in `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` — grep count 0 each).
  (c) **167/174 B UClass registration stubs ×724 total** via `0x1412243b0`
  (agent_042 anchor): slot `[r11+8]=0x140f814e0`, `[r11-0x10]=0x141199490`,
  flags `0x10000000`+size imm (0x110 @0x14329eb10 `EdGraphPin_Deprecated`;
  174 B @0x1432d62e0 `MaterialExpressionSparseVolumeTextureObjectParameter`).
  (d) **53 B 16-byte factories ×331**: `mov ecx,0x10; call 0x14512d210`
  (agent_039/054 allocator anchor); stamp vtable lea; `[rax+8]=[rax+0xc]=8`.
  (e) **115 B vtable-swap resets**: release one member via `0x140fffa60`
  (agent_039 idiom), twin-paired (0x1432ec240 `[+0x38]`, 0x1432f1ae0 `[+0x50]`).
  (f) Two giants carry identity strings: **Mass\* registration**
  `0x1432823b0` (TLS `0xfa4` per INDEX) and **actor debug dump**
  `0x1433413e0`; plus `LocalFileReplay` giant `0x143264ef0`.
- **Reusable callees touched here:** `0x141350320`/`0x1413508e0` (lazy-init
  pair, agents 039/042), `0x1432a41b0` (55 B getter pre-resolver, new),
  `0x141357390`/`0x1413572c0` (named-type register, cf. agent_054
  `0x141357390`), `0x1412243b0` (UClass reg tail), `0x14512d210` (0x10 alloc),
  `0x140fffa60` (release), `0x146e757c0` (`__chkstk`), cookie `[0x149345ec0]`,
  TLS token `0xfa4` + `[0x149711fd8]`.
- **Straddler hand-off:** `0x14335a610` (2483 B) → agent_046.

## Honest negatives

- No CVar-singleton (`[0x14937e3d0]`) or fn-quintet (`0x141118070`…) calls, and
  no CPUID-detector shapes, in the 54 verified functions.
- No `TAT.hpp` gameplay names provable (8 candidate strings grep-count 0 in
  header dump); all names above come from in-binary registration strings.
- `0x14323cbe0`: r2 `pdf` refused (`Linear size differs… bbsum`) — tabled from
  `pd` head only; body/chunks unverified.
- Batch-file attribution caveat: my first-pass parser mis-attributed calls
  across `===` markers in batches 1–4; rows above marked "batch" rely only on
  the function's own segment head/string leas, and property-walk call claims
  for 0x1432b7570/0x143317320 are downgraded to medium accordingly.
- 174 B vs 167 B registration variants not distinguished slice-wide (only the
  two exemplars pd/pdf-verified).
