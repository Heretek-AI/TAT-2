# R2 agent_023 — slice 0x1419adb5c–0x141acb7ae (0 aa-seeds)

Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Slice: `agent_023 | 0x1419adb5c | 0x141acb7ae | 0 aa-seeds` (SLICES.md).

Prior shards grepped for this range before starting (no in-range hits; only
the neighboring agent_024 shard, which hands this slice the hi-straddler
`0x141acb770`). INDEX coordinator knowledge applied: `.pdata`-primary census,
chunk merging, wide-string caveat, straddler handoff.

**Census (python `struct` parse of `.pdata`, section VA 0x149713000 /
fileoff 0x936d200 / size 0x5d4c00, 12-byte records; RVA + 0x140000000):**
509,492 nonzero begins image-wide (matches INDEX). In slice [0x1419adb5c,
0x141acb7ae): **3,108 raw begins → 1,482 functions** under naive chaining
(`prev.end == begin`, INDEX rule); **1,682 functions** under the refined
rule below. Chained chunks merged out: 1,626 naive / 1,426 refined.
Refined size hist (1,682): ≤64 B: 164; median 302 B; max 6,614 B
(`0x141a29340`). aa-seeds in slice: **0** (verified against aflj.json).

**Merge refinement discovered here:** naive chaining over-merges
*distinct* back-to-back functions whose predecessor chunk happens to end
exactly where the next function begins. Verified example: the Box-describe
function `0x1419b6d10` (253 B, own MSVC prologue inside a naive-merged
unit) — naive chaining from `0x1419b6af0` swallows it. Rule used for
tabled sizes: split a chained boundary when the previous chunk's last
byte is `0xc3` (`ret`) — 200 such ret-splits kept separate, 1,426 chained
chunks merged. Caveat: a genuine function can also contain internal
`ret`s, so refined boundaries are still approximate for multi-exit
functions (e.g. `0x141a51ab0` has early `ret`s but is one function).
Tabled sizes below use the refined rule and were `pd`/`pdf`-verified.

**Straddlers:**
- lo-in: `0x1419ad3c0–0x1419ade57` (starts in agent_022, tail crosses
  `0x1419adb5c`) → handed to **agent_022**, not tabled here. Note
  `0x1419ade60` (tabled below) calls it as fallback — do not confuse.
- hi-out: `0x141acb770–0x141acb849` (starts in-slice, ends past
  `0x141acb7ae`) → **owned/tabled by agent_023** (confirmed: agent_024
  shard explicitly hands it here; its comment "twin of 0x141acb770"
  for its own `0x141acb850` matches the bytes below). Tabled below.

**Slice character:** Chaos physics geometry — implicit-shape describe
strings, shape-scaled wrappers, constraint-handle FName statics, and
large unnamed SIMD/geometry kernels. No reflected/gameplay names
provable; `TAT.hpp` grep for all string-derived names below: 0 hits.

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x1419ade60 | 1582 | pdf-verified: `push rbp/rbx/r12; lea rbp,[rsp-0x1c0]; sub rsp,0x2c0`; GS cookie `[0x149345ec0]`; `cmp r9d,-1` → fallback `call 0x1419ad3c0` (lo-straddler, agent_022's) | — | UNKNOWN geome­try kernel (dispatches to 0x1419ad3c0) | low |
| 0x1419ae4b0 | 790 | pd-verified prologue (MSVC frame, in-slice) | — | UNKNOWN kernel | low |
| 0x1419aed40 | 34 | pdf-verified leaf: `call 0x141ba8980` (≠0x… byte-flag getter, agent_024's); `movzx edx,al; call 0x141ba96b0` (shape-type switch, agent_024's) | — | thin wrapper: flag+typetag → string buffer | medium (bytes) |
| 0x1419aed70 | 166 | pd-verified: double math on `[rcx+0x20/0x38]`, `[rcx+0x28/0x40]`, `[rcx+0x48/0x30]` (`subsd` pairs, `mulsd` by 0.5-scale `[0x146fdc110]`=0x3fe0…); index `r8d` → `lea r8,[rax+rax*2]` | — | vector-pair subtract/scale kernel | medium-low |
| 0x1419af020 | 1778 | pd-verified: `cmp dword [rcx+0x1c],0`; calls `0x1419966a0` twice + `0x140fd6540`; `eax=[rsi+8]; add eax,eax; cmp edi` clamp | — | UNKNOWN container/grow kernel | low |
| 0x1419b00c0 | 624 | pd-verified prologue in-slice | — | UNKNOWN | low |
| 0x1419b0080 | 37 | pdf-verified: `rcx=[rcx+0x50]; test; call [rax+0x20]; test al,al` → bool return | — | predicate via vcall `+0x20` on `[this+0x50]` | medium (bytes) |
| 0x1419b0440 | 24 | pdf-verified: `lea r8,[rsp+0x40]; call 0x141998e30; ret` | — | leaf trampoline to 0x141998e30 | medium (bytes) |
| 0x1419b04b0 | 33 | pdf-verified: `lea rdx,[0x147101560] → call 0x140faff50` (wide fmt/append, agent_024) returns arg2 | W:`ImplicitObject - No Performance String` | base ImplicitObject describe leaf | high (string) |
| 0x1419b04e0 | 918 | pd-verified prologue + `movsd xmm0,[rcx+0x30]` head | — | UNKNOWN kernel | low |
| 0x1419b6af0 | 544 | af/pdf-verified (r2 reports 544 B): `test byte [r9],1/0x10` branches; serializes three `xmmword [rcx+0x20/0x30/0x40]` (48 B box) into `[rdx]` at stride `idx*0x30`; refcount `lock inc [rax+8]`; tail at 0x1419b6d31 = Box describe (see next row as separate function) | W:`X=%3.3f Y=%3.3f Z=%3.3f`, `Box: Min: [%s], Max: [%s], Margin: %f` | FImplicitObject box serialize/copy + describe entry | medium |
| 0x1419b6d10 | 253 | pdf-verified: reads doubles `[rcx+0x38/0x40/0x48]` (max) and `[rcx+0x20/0x28/0x30]` (min), `xmm6=[rcx+0x10]` (margin); two `X=%3.3f…` fmt calls via `0x140faff50`, frees via `0x140fffa60`, final `Box: Min:…` call | W:`X=%3.3f Y=%3.3f Z=%3.3f` ×2, `Box: Min: [%s], Max: [%s], Margin: %f` | Box shape describe (double precision); callee of wrappers below | high (strings) |
| 0x1419b6e10 | 137 | pdf-verified: center doubles `[rcx+0x20/0x28/0x30]`, radius `[rcx+0x10]`; vector fmt then `Sphere: Center:%s, Radius:%f` | W:`Sphere: Center:%s, Radius:%f` | Sphere shape describe | high (string) |
| 0x1419b6ea0 | 53 | pdf-verified: `[rcx+0x50]`→r8, `[rcx+0x10]`→r9 → `Capsule: Height: %f Radius: %f` | W:`Capsule: Height: %f Radius: %f` | Capsule shape describe | high (string) |
| 0x1419b6ee0 | 51 | pdf-verified: bytes `[rcx+0x18/0x19/0x1a]` → `ImplicitObject bIsConvex:%d…` fmt | W:`ImplicitObject bIsConvex:%d, bDoCollide:%d, bHasBoundingBox:%d` | ImplicitObject flags describe | high (string) |
| 0x1419b7b60 | 2240 | pd-verified prologue (large in-slice) | — | UNKNOWN large kernel | low |
| 0x1419c5720 | 918 | pd-verified prologue | — | UNKNOWN kernel | low |
| 0x1419d36b0 | 4818 | pd-verified: tall frame `sub rsp,0xa60`, GS cookie; calls `0x141ba8980` (byte flag) then `0x141a51ec0`; float→double cvt of `[rdi+0x18/0x1c]` | — | UNKNOWN large geometry kernel (calls 0x141a51ec0) | low |
| 0x1419d5c10 | 4818 | same size as 0x1419d36b0 (clone-group suspect); prologue-verified via census only | — | UNKNOWN (possible clone of 0x1419d36b0) | low |
| 0x1419d8150 | 4862 | census-verified size; not pd-sampled | — | UNKNOWN large kernel | low |
| 0x1419e01c0 | 4800 | pd-verified: same call pair `0x141ba8980` → `0x141a51ec0`, same `[rdi+0x18/0x1c]` reads as 0x1419d36b0 (register allocation differs) | — | UNKNOWN large geometry kernel (sibling of 0x1419d36b0) | low-medium (shape) |
| 0x1419e26d0 | 4843 | census-verified size | — | UNKNOWN large kernel | low |
| 0x1419ea760 | 2734 | pd-verified: `mov r11,rsp; sub rsp,0xef8`; loads four qwords from `[r9]`,`[r9+8]`,`[r8]`,`[r8+8]` | — | UNKNOWN tall-frame kernel (×52 call sites in slice) | low |
| 0x1419f70a0 | 564 | pd-verified: `sub rsp,0x3b8`, GS cookie; ×64 call sites in slice (hot in-slice callee) | — | UNKNOWN hot kernel | low |
| 0x141a13910 | 3696 | pd-verified: `mulpd xmm1,[0x146ffd720]` on `[r8]`; saves xmm6–xmm15 | — | UNKNOWN SIMD kernel | low |
| 0x141a19060 | 3712 | pd-verified: byte-identical prologue prefix to 0x141a13910 (`mulpd [0x146ffd720]`, same frame/args) — clone-group sibling | — | UNKNOWN SIMD kernel (clone of 0x141a13910 head) | low-medium (shape) |
| 0x141a29340 | 6614 | pd-verified: largest in slice; ring-buffer cursor `[rbx+0xa08]`/`[rbx+0xa0c]`, `cmp eax,4; call 0x141a5d5c0` grow; dispatch `edi=[rcx+8]` minus-chain (1/2/3 → branches); constants `[0x146fdc128]`=1.0, `[0x147105720]` | — | UNKNOWN largest kernel (ring-buffer emit + type dispatch) | low |
| 0x141a34b70 | 443 | census sample (idx 500) | — | UNKNOWN | low |
| 0x141a4d1c0 | 3755 | pd-verified: `sub rsp,0x300`, saves xmm6–xmm15, GS cookie; ×64 call sites in slice | — | UNKNOWN hot SIMD kernel | low |
| 0x141a4e250 | 5575 | pd-verified: `sub rsp,0x420`, zero-init `[rcx+0x30/0x38/0x3c/0x44]` from `[0x1491731e8/0x1491731f0]` | — | UNKNOWN init-heavy kernel | low |
| 0x141a51ab0 | 273 | pdf-verified: TLS `gs:[0x58]` + `[0x149711fd8]`, `ecx=0xfa4` slot walk; hash-mask index into `[rbx+0x150]` table (mask `[rbx+0x158]-1` & arg); lazy guard `[0x1494cdf20]` → `0x146e75e6c`/`0x146e75e00`, `0x146e75dac` atexit-register with `[0x146edd140]` | — | TLS-guarded lazy hash/table lookup helper | medium |
| 0x141a51ec0 | — | pd-verified head (in-slice callee ×72): `movups` loads `[rcx+0x10/0x20/0x30]`, `[r8+0x20/0x30]`, `subsd` differences | — | AABB/vector difference kernel (called by 0x1419d36b0/0x1419e01c0) | medium-low |
| 0x141a51d10 | — | pd-verified head (×43): `movsx ecx,byte [rcx+0x60]`, minus-chain dispatch on `[rcx+0x58]` table | — | type-dispatch accessor | low-medium |
| 0x141a62af0 | 146 | pdf-verified lazy static: TLS guard `[0x1494cdef8/0x1494cdf08]`; slow path `call 0x141a62c20` (base), `lea rdx,"FCharacterGroundConstraintHandle"` → `call 0x141128720` (cf. `0x1411285c0` family, agent_017), stores to `[0x1494cdef8/0x1494cdf00]` | W:`FCharacterGroundConstraintHandle` | FCharacterGroundConstraintHandle name static getter | high (string+pattern) |
| 0x141a62b90 | 132 | pdf-verified lazy static twin: guard `[0x1494cdec8/0x1494cded8]` | W:`FConstraintHandle` | FConstraintHandle name static getter | high (string+pattern) |
| 0x141a62c20 | 146 | pdf-verified lazy static base: guard `[0x1494cdee0/0x1494cdef0]`; slow path `call 0x141a62b90` then `FIndexedConstraintHandle` register | W:`FIndexedConstraintHandle` | FIndexedConstraintHandle name static getter (derived of 0x141a62b90) | high (string+pattern) |
| 0x141a654f0 | 271 | pdf-verified: **float** (32-bit `movss`/`cvtps2pd`) twin of Box describe: min `[rcx+0x20/0x24/0x28]`, max `[rcx+0x2c/0x30/0x34]`, margin `[rcx+0x10]` | W:`Box: Min: [%s], Max: [%s], Margin: %f` | Box shape describe (float precision) | high (strings) |
| 0x141a65600 | 183 | pdf-verified: loads inner `[rcx+0x88]` → `call 0x1419b6d10` (double Box describe); scale `[rcx+0x20/0x28/0x30]`, margin `[rcx+0x10]` | W:`Scaled %s, Scale: [%f, %f, %f], Margin: %f` | Scaled<Box> shape describe | high (string+callee) |
| 0x141a656c0 | 303 | pdf-verified: center from inner sphere `[ [rcx+0x88] +0x20/0x28 ]`, radius `[+0x30]`; then Scaled wrapper | W:`Sphere: Center:%s, Radius:%f`, `Scaled %s, …` | Scaled<Sphere> shape describe | high (strings) |
| 0x141a657f0 | 196 | pdf-verified: inner capsule `[rax+0x10]`/`[rax+0x50]` via `[rcx+0x88]`; then Scaled wrapper | W:`Capsule: Height: %f Radius: %f`, `Scaled %s, …` | Scaled<Capsule> shape describe | high (strings) |
| 0x141a658c0 | 253 | pdf-verified: inner `[rcx+0x88]`, gate `[r8+0x58]`, type byte `[r8+0x60]` minus-chain; fields `[r8+0x10/0x28]` | W:`Convex: Verts: %d, Edges %d, Planes: %d, Margin %f`, `Scaled %s, …` | Scaled<Convex> shape describe | medium-high |
| 0x141a659c0 | 96 | pdf-verified: `[rcx+0x58]` gate, type byte `[rcx+0x60]` minus-chain, `[r9+0x38]`; `Convex:…` fmt | W:`Convex: Verts: %d, Edges %d, Planes: %d, Margin %f` | Convex shape describe (unscaled) | medium-high |
| 0x141a65a20 | 397 (pdata chunks; real fn starts here) | pd-verified head at 0x141a65a20: `eax=[rcx+8]; sub eax,[rcx+0x34]` — compute on preceding function's fields; NOT part of 0x141a659c0's describe (ret-split boundary) | — | UNKNOWN successor kernel | low |
| 0x141a65bb0 | 1571 | census sample | — | UNKNOWN kernel | low |
| 0x141aa85e0 | 3640 | pd-verified: `sub rsp,0x3a8`, saves xmm6–xmm15, GS cookie; ×147 call sites (hottest in-slice callee) | — | UNKNOWN hot SIMD kernel | low |
| 0x141ab7900 | 6200 | pd-verified prologue; 2nd-largest in slice | — | UNKNOWN large kernel | low |
| 0x141acb770 | 217 | pd-verified: `mov r11,rsp; sub rsp,0x90`; loads `[rcx+0x20/0x28/0x30]`, `cvtpd2ps` doubles→floats from `[rax]`,`[r8+0x10]`; callback `lea rax,[0x141a38400]` stored `[r11-0x28]`; **crosses hi into agent_024** (their `0x141acb850` is its twin) | — | transform/collision-pair builder (owned here; twin 0x141acb850 is agent_024's) | medium (shape), low (name) |

Aggregate call census (byte-scan of `e8` rel32 over refined bodies):
top targets `0x140fffa60`×481 (FString free-ish, reused), `0x146e75820`×432
(CRT/import), `0x141ba8980`×177 (no-pdata byte getter `[rcx+0x1c]`,
agent_024's), `0x141074940`×159, `0x141abe160`×153, `0x141aa85e0`×147
(in-slice, tabled), `0x141a51ec0`×72 + `0x1419f70a0`×64 + `0x141a4d1c0`×64
(in-slice, tabled), `0x140faff50`×20 (wide fmt/append), `0x141128720`×3
(name-static ctor family).

## Shared knowledge (reuse freely)

- **Merged-boundary refinement (method update):** naive `prev.end==begin`
  chaining over-merges distinct functions (1,482 here vs 1,682 refined).
  Split when previous chunk ends in `0xc3`. Verified live in r2 at
  `0x1419b6d10` (Box describe) and `0x141a65a20`. Future waves: apply the
  `ret`-split rule before counting; naive counts undercount by ~12% and
  mis-size describe functions by swallowing their successor.
- **This slice is ChaosCore implicit-geometry code** (continues agent_024's
  Chaos slice): `.rdata` wide-string cluster 0x147101xxx–0x147105xxx holds
  shape describe formats (`Box: Min:…`, `Sphere: Center:…`, `Capsule:…`,
  `Convex: Verts:…`, `Scaled %s, …`, `ImplicitObject …`). Doubles→float
  twins exist side by side (`0x1419b6d10` double Box vs `0x141a654f0`
  float Box); scaled wrappers deref inner shape at `[this+0x88]`.
  agent_024's shape-type switch `0x141ba96b0` + byte getter `0x141ba8980`
  are the shared callees (×177 calls here). `TAT.hpp` grep: **0 hits** for
  all of these names — do not expect reflected names in Chaos slices.
- **Constraint-handle name statics** form a derived chain in-slice:
  `0x141a62b90` (FConstraintHandle) → called by `0x141a62c20`
  (FIndexedConstraintHandle) → called by `0x141a62af0`
  (FCharacterGroundConstraintHandle). All use the TLS lazy pattern
  (`gs:[0x58]`, index `[0x149711fd8]`, slot `0xfa4`) + `0x141128720`
  ctor-family call (cf. agent_017's `0x1411285c0`).
- **Negative anchors (byte-verified for the whole slice):** zero `cpuid`
  (`0f a2`), zero `xgetbv`, zero `rdtsc`; zero calls to FName callee
  `0x141135e50`, `0x141137140`, CVar helpers `0x140fdae60`/`0x140fa3100`;
  exactly **one** call to shared tail `0x146e75dac`
  (inside `0x141a51ab0`'s lazy-init). The wave-1 CVar/CPUID/FName clusters
  do **not** extend into this range. Security cookie `[0x149345ec0]`
  throughout large frames.
- **Handoffs:** lo-straddler `0x1419ad3c0–0x1419ade57` → agent_022.
  Hi-straddler `0x141acb770–0x141acb849` owned here (agent_024 concurs).
  Hot out-of-slice callees for neighbors: `0x141ba8980`/`0x141ba96b0`
  (agent_024), `0x140faff50`/`0x140fffa60` (Core).

## Honest negatives

- Only **14/1,682** refined functions carry a readable RIP-relative `lea`
  string target (all tabled above); the ~1,650 unnamed kernels — including
  the >4 kB group — are identified by prologue/field/call evidence only,
  no invented identities. The 0x1419d36b0/0x1419e01c0/0x141a13910/
  0x141a19060 clone-group suspicions rest on shared call pairs/prologue
  prefixes; body-level identity is **not** proven.
- Refined merging is approximate: multi-exit functions with internal
  `ret`s (e.g. `0x141a51ab0`) can still be split or over-merged at
  boundaries tabled from `.pdata` alone; sizes for rows marked
  census-only (sampling idx rows) are `.pdata`-derived, not `pdf`-exact.
- No `TAT.hpp` gameplay name was provable for any row; candidate names
  above are descriptive roles anchored to wide-string literals / call
  shapes only.
- `0x141a51ec0`/`0x141a51d10` rows verified by head `pd` only; full-body
  roles (exact AABB math, dispatch semantics) unverified.
