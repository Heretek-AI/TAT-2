# Agent 043 — slice 0x1430011c2..0x14311ee14 (wave 3)

Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (read-only; `timeout 120 r2 -q -e scr.color=0`, `af`+`pd`, no Ghidra/aaa/-w).

## Census

- aa-seeds in slice: 0 (SLICES.md row agent_043).
- `.pdata` (VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12-byte records, python struct): **6,861 raw begins** in slice → merge chained chunks (`prev.end == begin`) **splitting on prev-byte 0xcc/0xc3** (agents 020/023 correction) → **4,208 merged functions**, total 1,120,457 bytes. Size distribution: <0x50: 1,619; 0x50–0xff: 1,484; 0x100–0x1ff: 543; 0x200–0x4ff: 410; 0x500–0xfff: 149; ≥0x1000: 3 (largest `0x143048b30` 0x13a4, `0x143032930` 0x12fb, `0x1430ea5c0` 0x11ff).
- Dominant exact sizes: 47 B ×843 (lazy-singleton getters), 174 B ×170 (UClass registration stubs, see below), 34 B ×84, 55 B ×47, 96 B ×45, 88 B ×37, 320 B-family 0x32c ×many at 0x143018300…0x143019570, 0x2f B ×hundreds in 0x14300d4e0… region (47 B singletons again — note 0x2f=47 decimal).
- Straddler in: `0x1430010f0` (end 0x143001485) crosses slice lo — owned by agent_042, not tabled. Straddler out: `0x14311e750` (0x707, end 0x14311ee57) crosses slice hi 0x14311ee14 — head tabled here as begin-owner; agent_044 owns tail beyond hi, do not duplicate. Also raw last begin `0x14311e8ba` is a chained chunk inside that merged function.
- 39 representatives `af`+`pd`-verified (head ~26–32 insns each); rest census-only. Sizes below are merged `.pdata` sizes.

## Table

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x143001490 | 0x3b9 | binary-search over `[rsi+0xa0]`/`[rsi+0x68]` 16-byte entries; vcall `[rax+8]` on `[rcx+0xb8]`; calls 0x143001dd0, 0x142fd51b0-family (0x140fd51b0), 0x1411fd360 | — | sorted-array erase/remove helper (multi-chunk search+delete) | function: med / name: low |
| 0x143001850 | 0x67 | copies `{[rcx],[rcx+4]}` pair → call 0x141376980; on hit call 0x142fdfd50 twice then 0x143007bb0 | — | FName-pair resolve/lookup helper | low |
| 0x143001960 | 0x76 | same pair-copy + 0x141376980; index compare `[rax+0x38]` vs `[r8+0x38]`, ptr compare | — | FName-pair resolve + index check | low |
| 0x1430019e0 | 0xa9 | same idiom; xmm6 save; call 0x1432fe090 check then `call 0x141137ca0` | — | FName-pair resolve variant | low |
| 0x143001fd0 | 0x296 | `[rcx+0xc8]` → 0x142cda410, 0x142cdd430, compare chain 0x142cc5190/0x142cc5170/0x142cc7750; frame sub rsp,0xf0 | — | property/name compare-gated helper (0x14300xxxx family with 0x143002790/0x143002cf0) | low |
| 0x1430022a0 | 0x218 | twin of above on `[rcx+0xc0]`, same compare chain | — | same compare-gated helper family | low |
| 0x143002790 | 0x2d5 | twin of 0x143001fd0 on `[rcx+0xc8]` | — | same family | low |
| 0x143002cf0 | 0x13e | twin, 0x13e size repeated ×many in 0x143001e90…0x143003310 run | — | same family (repeated clone) | low |
| 0x143004c20 | 0x5f2 | EH try ranges (r2 reports try.1409/1410); calls 0x142cd9140, 0x142cecbf0 | — | EH-wrapped helper (identity unresolved) | low |
| 0x143006310 | 0x696 | imul rbx,r8,0x58 over `[rax]` array; vcall `[rax+0x20]` | — | array-element accessor via vcall +0x20 | low |
| 0x1430070e0 | 0xd2 | cookie `[0x149345ec0]`; offsets {-1 sentinel} resolve via `[rax+0x20]` table; call 0x142cd9450 | — | index/offset resolve helper | low |
| 0x1430071c0 | 0x35 | movups pair copies rcx/rdx, lea r8+8/+0xc, call 0x142fade50 | — | small pair-forwarding wrapper | low |
| 0x1430083d0 | 0x22 | `call 0x142f9dad0; r8d=4; lea rdx,[0x1475a3a20]; jmp 0x14122b850` (34 B stub; target bytes are pointers, not a string) | — (data ptr 0x1475a3a20) | tail-stub forwarding to 0x14122b850 with kind=4 | med |
| 0x14300d4e0 | 0x2f | 47 B lazy singleton: test `[0x1495ced08]`; `call 0x141350d60` rcx=&global rdx=0x1491b56c0 | — | lazy-singleton getter (family: 843× 47 B) | high (shape) |
| 0x14300de90 | 0x2f | 47 B lazy singleton on `[0x1495cef38]`, rdx=0x1475a4220 (data ptr, not string), call 0x141350320 (r2-labeled try.178…from) | — | lazy-singleton getter | high (shape) |
| 0x14300ee60 | 0x37 | 55 B: test `[0x1495cf180]`; `call 0x142e9b0f0`; r8=`EComponentMaterialType`, rcx=`&0x14300ee00`, `call 0x1413572c0`, store rax→global | `EComponentMaterialType` | lazy enum-descriptor getter for EComponentMaterialType | med |
| 0x14300def0 | 0xae | 174 B UClass stub: guard `[0x1495cef90]`; stack block with "/Script/MovieSceneTracks", "MovieSceneCVarTrackInstance", "Engine" (0x1470060a8); `call 0x1412243b0`; flags 0x10000008/size 0xa0 | `/Script/MovieSceneTracks`, `MovieSceneCVarTrackInstance`, `Engine` | UClass registration stub for UMovieSceneCVarTrackInstance (pattern = agent_039 foliage pair / agent_013) | med |
| 0x143050020 | 0xae | identical 174 B shape, guard `[0x1495cf8b8]`; strings "CheckedStateBinding", "/Script/UMG", "Engine"; size imm 0x78 | `CheckedStateBinding`, `/Script/UMG`, `Engine` | UClass registration stub for UCheckedStateBinding (UMG) | med |
| 0x14301ba50 | 0xa6 | vtable stores 0x14757bda0/0x14757c0a8 (data), copy fields from `call 0x142ef3b20` obj (+0x9c word, +0xa4 dword); calls 0x143010510 | — | object-init/copy helper (166 B coincidental size — NOT shader appender; verified body differs) | low |
| 0x143018300 | 0x32c | binary search over `[rcx+0xe8]` stride-24 entries (`lea rcx,[rax+rax*2]`) keyed by r8d | — | sorted-array lower-bound search (0x32c ×many run 0x143018300…0x143019570) | med |
| 0x1430225b0 | 0x60 | `call 0x142d48fe0`; flags `or [rbx+0x58],0x11`; zero +0xf8…+0x120; vtable 0x1475aafe0; byte from `call 0x142d07e70` → `[rbx+0x68]` | — | constructor/init (vtable-stamped) | low |
| 0x14302ad50 | 0x148 | guard-ish prologue, calls 0x143015150, 0x142cc51e0, reads `[rdi+0x230]` — 328 is decimal? No: size 0x148=328 B decimal | — | 328 B family member (UNVERIFIED vs shader-static shape of agents 030–039; head differs) | low |
| 0x143032930 | 0x12fb | second-largest; calls 0x142d3a950 → 0x141357460; then `call 0x143048b30` (dl=1) gated on `[rsi+0x128]`/`+0x129` bytes | — | large orchestrator that drives 0x143048b30 | low |
| 0x143048b30 | 0x13a4 | largest in slice; same 0x142d3a950→0x141357460 pair; `[rax+0x120]` unpack, imm 0x3c stack slot | — | large body (pair-linked with 0x143032930 both directions observed) | low |
| 0x14306e160 | 0xb4 | vtable 0x1475cae60; refcount release on `[rcx+0x188]` (lock xadd +8/+0xc, vcalls [rax]/[rax+8]) | — | destructor/release helper | low |
| 0x14306ec00 | 0x124 | vtable stores 0x1475c4788/+0x28/+0x30; release pairs 0x140f82250/0x140fffa60 on +0x2b8/+0x280 | — | destructor/release variant (292 B decimal coincidental) | low |
| 0x1430734e0 | 0xee3 | copies [+0x1c8/+0x1b8/+0x590] fields arg2→arg1 (+0x3c0/+0x3c8/+0x3d0) | — | large field-copy/init (twin-sized vs 0x1430743d0 0xee3) | low |
| 0x14309f260 | 0x1af | this-0x148/this-0x150 sentinel checks; vcalls [rax+0x30]/[rax+0x58] | — | offset-this helper (negative offsets from an embedded member) | low |
| 0x1430c00e0 | 0x98 | `[rcx+0x318]` chain, flag test +0x5dc, call 0x1414e9b90, vcall [rax+8] release | — | getter/release helper | low |
| 0x1430c9ac0 | 0x2f | 47 B singleton `[0x1495d1a90]`, rdx=0x1491bdd30, call 0x1413508e0 (agent_039 sibling callee) | — | lazy-singleton getter | high (shape) |
| 0x1430df9e0 | 0x5d | vtable 0x1475f2b28 (bytes near "SPostBufferUpdate" string in .rdata — not claimed as this fn's string); refcount release `[rcx+0x10]`, optional free 0x28 via 0x140faebf0 if dil&1 | — | destructor (FSharedPtr-style release) | med |
| 0x1430ea5c0 | 0x11ff | `mov eax,0x1250; call 0x146e757c0` (__chkstk, INDEX anchor); lock inc `[rax+8]` | — | large body with stack-probe (identity unresolved) | low |
| 0x1430ed350 | 0x2e | alloc 0x58 via 0x140fa9f10; on success `jmp 0x1430d44f0` with rcx=new rdx=arg | — | placement-new wrapper (0x58 alloc) | med |
| 0x1430e2c20 | 0x21d | guards `[rcx+0x178]`/`[rcx+0x170]`; vcall `[rax+0x2e8]` on arg2 | — | vcall-gated helper | low |
| 0x1430f46e0 | 0xf02 | vcall `[rax+0x318]` on `[rcx+0x268]`; fields +0x1d0 | — | large body (identity unresolved) | low |
| 0x14310f890 | 0x174 | calls 0x141372ae0(out), 0x140fa3680; copies arg2 pair | — | FName-ish pair resolve variant (374 B decimal — not UClass shape) | low |
| 0x14311b220 | 0xc28 | call 0x1430f31f0 out-param; flag test `[rsi+0xd9]` bit3 | — | large body (identity unresolved) | low |
| 0x14311e750 | 0x707 | guard `[0x1494c9848]`; `[rcx+8]>>0x1e` test; `[rcx+0x518]` byte; **straddler out** (end 0x14311ee57 > hi) | — | begin-owner row; tail to agent_044 | low |
| 0x143115690 | 0x20 | `add rcx,0xb10; movss [rsp+0x38],xmm1; lea rdx,[rsp+0x38]; call 0x141fad8e0` — head of the 0x22-size run 0x143115690…0x143115fe0 | — | float-setter thunk (member at +0xb10) | med |

## Shared knowledge (reusable)

- **174 B UClass registration stubs ×170 in this slice** (exact size 174; verified twins 0x14300def0 MovieSceneCVarTrackInstance//Script/MovieSceneTracks and 0x143050020 CheckedStateBinding//Script/UMG): guard-test on a `.data` global, stack descriptor block, final `call 0x1412243b0`, "Engine" at 0x1470060a8. Same family as agents 013/039 — slice-wide count 170, treat any 174 B fn here as this template first.
- **47 B lazy-singleton getters ×843 in this slice** (exact size 47): test global, `lea rdx,<.data descriptor>`, `lea rcx,&global`, call one of {0x141350d60 (0x14300d4e0), 0x1413508e0 (0x1430c9ac0), 0x141350320 (0x14300de90)}. Descriptor VA is a data pointer, NOT a string (verified bytes at 0x1475a4220 etc. are pointer tables) — do not string-name these.
- **55 B enum-descriptor variant** (0x14300ee60 ×47 slice-wide): `call <factory>` → rax; `call 0x1413572c0` with r8=enum-name string; store to global. Named instance: EComponentMaterialType.
- **FName-pair resolve idiom** at slice head (0x143001850/1960/19e0): copy 8 bytes {[rcx],[rcx+4]} to stack, `call 0x141376980`. Useful fingerprint for neighbors.
- **Compare-chain family** 0x142cc5190/0x142cc5170/0x142cc7750 with prologue calls 0x142cda410+0x142cdd430 on `[this+0xc0]` or `[this+0xc8]` (0x143001fd0, 0x1430022a0, 0x143002790, 0x143002cf0…): repeated clones, size 0x13e common.
- **0x143032930 ↔ 0x143048b30 pair**: both call 0x142d3a950→0x141357460; 0x143032930 calls 0x143048b30 gated on bytes +0x128/+0x129 of arg1. The two largest bodies in the slice.
- **__chkstk anchor reused**: 0x1430ea5c0 calls 0x146e757c0 with eax=0x1250 (INDEX-listed anchor corroborated in-slice).
- **0x22-run float thunks** at 0x143115690…: `add rcx,<big member off>; movss; call 0x141fad8e0` — first member is +0xb10 at 0x143115690.

## Honest negatives

- No CVar-singleton `[0x14937e3d0]` accesses and no TLS-token 0xfa4 lazy CVar getters observed in the 39 verified heads (may exist in unverified bodies; not claimed).
- `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep for CheckedStateBinding / MovieSceneCVarTrackInstance / EComponentMaterialType returned **no hits** — names above rest on r2-printed string literals only (candidate confidence med, not high).
- 0x14302ad50 (328 B) head does **not** match the agents 030–039 328 B shader-static shape; size coincidence only — do not family-assign by size. Same caution: 0x14301ba50 (166 B) is not a shader appender, 0x14310f890 (374 B) is not UClass-shape.
- One sampled address (0x1430effe0) turned out mid-function (not a `.pdata` begin) — dropped, not tabled.
- Only 39 of 4,208 merged functions individually verified; family counts rest on size census + verified twins. No `axt` xref claims (returns empty on this image per R2_ANCHORS).
