# R2 agent_025 — slice 0x141be9400–0x141d07051 (1 aa-seed)

Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Slice: `agent_025 | 0x141be9400 | 0x141d07051 | 1 aa-seed` (SLICES.md).

Prior shards read/grepped before starting: INDEX (incl. coordinator-verified
shared knowledge), `R2_ANCHORS.md` (anchors 0x14501d6b0/0x141137140/0x141137a60
outside this slice, not re-verified), and all `agent_*.md` — the only in-range
hits were agent_005's external callers @0x141cbff4e/0x141cc0f3a/0x141ce11ee/
0x141ce1388 and agent_024's handoffs (callees 0x141be9440, 0x141bf78d0 → this
agent), both cited below. No reuse of wave-1 CVar/CPUID/FName anchors applies
(see negatives).

**Census (python `struct` parse of `.pdata`, VA 0x149713000 / fileoff 0x936d200,
size 0x5d4c00, 12-byte begin/end/unwind records):** 509,492 nonzero begins
image-wide (matches INDEX). In slice: **4,286 raw begins → 1,494 merged
functions** after chaining `prev.end == begin` (65% of raw begins are chained
chunks — merge essential; global merge agrees: 294,501 merged image-wide).
Sizes: min 26, median 443, max 20,036; ≤0x60: 143 · ≤0x100: 534 · >2,000: 123.
No duplicate begins (verified image-wide). Only **11/1,494** functions carry a
readable RIP-relative `lea` string (byte-scan VA→fileoff, UTF-16LE-aware;
resolved inline by r2 `pd`). aa-seed in slice: `0x141c4f3c0` (1/1 covered; it is
**not** a `.pdata` begin — verified: bytes `b8 38 00 00 00 c3` = `mov eax,0x38;
ret`, sitting in the gap before the next record at 0x141c4f3d0).

**Straddler:** one merged function crosses the hi boundary —
`0x141d06b90–0x141d075e4` (2,644 B; begin in-slice, tail past 0x141d07051):
handed to **agent_026** (begins here; tabled below by begin-VA only, tail not
claimed) — note agent_026 should spot-check that its tail has no second entry
point. No function crosses the lo boundary 0x141be9400.

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x141c4f3c0 | 6 (no pdata) | aa-seed (the slice's only seed); `pd`: `mov eax,0x38; ret`; no `.pdata` record (gap before 0x141c4f3d0 record) | — | constant-return stub (returns 0x38=56) | high (bytes), low (purpose) |
| 0x141bf6e80 | 194 | pdf-verified: `mov rax,rsp; push rbx; sub rsp,0x90`; `lea rdx,"ImplicitObject bIsConvex:%d, bDoCollide:%d, bHasBoundingBox:%d"` @0x141bf6e97, fields `[rcx+0x88]+0x18/0x19/0x1a` bytes; `lea rdx,"Scaled %s, Scale: [%f, %f, %f], Margin: %f"` @0x141bf6ef5 → `call 0x140faff50` (wide format/append, per agent_024) | `ImplicitObject bIsConvex:%d, bDoCollide:%d, bHasBoundingBox:%d`; `Scaled %s, Scale: [%f, %f, %f], Margin: %f` | Chaos ImplicitObject describe/ToString (scaled-shape twin group, cf. agent_024 0x141bb28b0/0x141bb2970) | high (strings), medium (role) |
| 0x141bf75c0 | 106 | pdf-verified: list push; `cmp [rcx+8],0xaaaaaaaaaaaaaaa`; alloc 0x18 via `0x14512d210`; tail obj `lea rcx,"list too long" @0x141bf761d → call MSVCP140___Xlength_error` | `list too long` | std::list node push / MSVC list length guard | high (bytes) |
| 0x141bfe630 | 614 | pdf-verified: TLS `gs:[0x58]`+`[0x149711fd8]` index @0x141bfe64c, `4004(0xfa4)` slot cmp vs `[0x1494ceee0]`; builds object: `lea rax,[0x14710f450]` → `[rdi]` vtable, copies xmm0 `[0x1494ceed0]`, `movabs rax,0xbff0000000000000` (-1.0) → `[rdi+0xe0]`, `0x408ea00000000000` (728.0) → `[rdi+0xe8]`, args at `[rdi+0xa8/0xb0/0x40]`; wide refs `FCollisionConstraintHandle`/`FIntrusiveConstraintHandle` (byte-scan) | `FCollisionConstraintHandle`; `FIntrusiveConstraintHandle` (W) | Chaos collision-constraint handle ctor/init (FIntrusiveConstraintHandle family) | medium (role), low (exact) |
| 0x141c11a20 | 146 | pdf-verified: TLS-guard lazy singleton: `cmp [0x1494ceca0],eax` via gs:[0x58]+0xfa4 slot; slow path `call 0x141a62c20`, `lea rdx,"FJointConstraintHandle"` @0x141c11a78 → `call 0x141128720`, stores `{[0x1494cec90], [0x1494ceca0], [0x1494cec98]}`; documented guard shape `0x146e75e6c/0x146e75e00` (once-init) | `FJointConstraintHandle` (W @0x14710e250) | lazy singleton getter: FJointConstraintHandle type handle | high |
| 0x141bec990 | 1362 | pdf-verified: prologue `mov rax,rsp; push rbp/rbx/rdi/r13/r14; sub rsp,0x1e0`, GS cookie `[0x149345ec0]`; loads double arrays `[rdx]+0x3e0/0x3f8`, `call 0x1419af730`; TLS slot 0xfa4 cmp vs `[0x1494ceca0]`; per-element `call 0x141c0d1c0`, `0x141c0e590`; heavy `mulpd/subpd/cvtpd2ps` over `movdqa [0x1470010d0]/[0x147001260]` masks; byte-scan lea `FJointConstraintHandle` | `FJointConstraintHandle` (W, byte-scan) | Chaos joint-constraint solver kernel (double3 math loop) | medium (role) |
| 0x141c11a20-twin | — | (see 0x141c11a20 row; token kept for searchability — not a separate function) | — | — | — |
| 0x141c371c0 | 1409 | pdf-verified: `lea rax,"ComputeIntermediateSpatialAcceleration"` @0x141c371de → `call 0x1410f8d70`(timer-scope ctor per agent_019 shape); `QueryPerformanceCounter` ×2 with double scaling `[0x1493814d0]`, `cmp [rdi+0x368]` vs dword `[0x149187710]`(=1000) `setg`; `%s - %s: %f%s` format (byte-scan) | `ComputeIntermediateSpatialAcceleration`; `%s - %s: %f%s` | Chaos PBD/timestep step: ComputeIntermediateSpatialAcceleration (timer-scoped) | high (name string) |
| 0x141c71050 | 913 | pdf-verified: `mov [rsp+8],rbx…push rbp; sub rsp,0x60`; `call 0x141c70980`, `call 0x141c65030`; walks byte flags `[rax+0x230]+idx`; emits view names: `lea rdx,"NonDisabledDynamicView"` @0x141c710d4 → `call 0x140fa3b10` | `NonDisabledDynamicView`; `ActiveDynamicMovingKinematicParticlesView`; `NonDisabledView`; `NonDisabledClusteredView`; `ActiveParticlesView`; `DirtyParticlesView`; `AllParticlesView`; `ActiveKinematicParticlesView`; `ActiveMovingKinematicParticlesView`; `ActiveStaticParticlesView` (byte-scan, W) | Chaos particle-view selector / stats emitter (view-name table) | medium (role), high (strings) |
| 0x141c716d0 | 402 | pdf-verified: `lea rax,"DetectCollisions"` @0x141c716da → `call 0x1410f8d70`; QPC timer pair; `cmp byte [rcx+0xc0],0` gate; `call 0x141c0adb0`, `call 0x141c76050` with `lea r9,[r8+0x110]`, `add r8,0x28` | `DetectCollisions`; `%s - %s: %f%s` | Chaos collision-detection step wrapper (timer-scoped) | high (name string) |
| 0x141c74620 | 1159 | pdf-verified: prologue `mov [rsp+0x18],r8; push rbp/r13; sub rsp,0xb8`; early-out if `[r8+0x1b8]+idx*16+8 == 0` zeroes `[rdx]/[rdx+8]` and returns; `[0x1491720f0]` lea, TLS `[0x149711fd8]`; byte-scan lea `FJointConstraintHandle` | `FJointConstraintHandle` (byte-scan) | Chaos joint-constraint handle resolve/lookup | medium-low |
| 0x141c74da0 | 1549 | pdf-verified: `lea rbp,[rax-0xd8]; sub rsp,0x1d0`, saves rbx/rsi/rdi/r12–r15; `lea rax,"Integrate"` @0x141c74dda → `call 0x1410f8d70`; `mov r15,[rcx+0x2c8]`; QPC pair; gate byte `[0x149189bc9]` | `Integrate`; `%s - %s: %f%s` | Chaos Integrate step (timer-scoped) | high (name string) |
| 0x141c91160 | 1476 | pdf-verified: `push rbp/rsi/rdi/r12–r15; lea rbp,[rsp-0x140]; sub rsp,0x240`; inits block `[var_44h]=1`, `[var_50h]=-1`, count `[r13+0x18]`; bucket walk `cdq; and edx,0x1f` (×32 hash); byte-scan lea `Chaos Tracked Geometry:`, `%-10d %s ToString:%s`, `%-10d Total` | `Chaos Tracked Geometry:`; `%-10d %s ToString:%s`; `%-10d Total` | Chaos tracked-geometry registry dump / stats printer | medium (role), high (strings) |
| 0x141be9400 | 60 | pdf-verified (first .pdata begin at lo): `push rbx; sub rsp,0x20`; zeroes `[rcx]..[rcx+0x40]` (byte + 8 qwords), `call 0x141beaaa0`; returns rcx | — | Chaos container/pool object zero-init ctor | medium (shape), low (name) |
| 0x141be9440 | 183 | pdf-verified (**agent_024 handoff callee**, called by 0x141be1c80): zeroes fields, if `[rcx+8]!=r8` frees via `0x140faebf0`, allocs `r8*4+4`×0x10 via `0x14512d230` → `[rbx+0x18]` | — | resizable-array grow/assign helper (×4-elem) | medium (shape) |
| 0x141bf78d0 | 200 | pdf-verified (**agent_024 handoff**: 33 call sites in agent_024's slice, 5 here): `cmp rdx,[rcx+8]` je exit; frees old `[rcx]` via `0x140faebf0`; grows `rsi*4` via `0x14512d230`/`0x14512d210` overflow guard | — | resizable-array assign/free (×4-elem sibling of 0x141be9440) | medium (shape) |
| 0x141c521e0 | 15359 | pdf-verified: head `mov byte [rcx+0x188],1`; guarded loop `comisd [rbx]/[rbx-0x18]`, `call _finite`(import) — **merged size spans 11 chained `.pdata` records** ending 0x141c55ddf (r2 `af` first chunk alone reports 7584; tabled size is the merged `.pdata` extent, cf. agent_019's `af`/pdata note) | — | UNKNOWN large Chaos geometry kernel (11-chunk chain) | low |
| 0x141ca2290 | 7144 | pdf-verified: same head shape as 0x141c521e0 (`mov byte [rcx+0x180],1`, `comisd` loop) | — | UNKNOWN large kernel (sibling of 0x141c521e0, offsets 0x180 vs 0x188) | low |
| 0x141cc9800 | 20036 | pdf-verified: largest in slice; `push rbp/rbx/rsi/rdi/r12–r15; lea rbp,[rsp-0x1e28]; mov eax,0x1f28; call 0x146e757c0` (`_chkstk`, cf. agent_019), GS cookie; `movss xmm2,[rcx+0xc]`, iterated fields | — | UNKNOWN largest kernel in slice (__chkstk frame) | low |
| 0x141cbfb30 | 8219 | pdf-verified: `cmp dword [rcx+0x140],0`; `movss xmm3,[0x146fdc078]` (=0x38d1b717); gated `comiss` on `[rcx+0x14c]`/`[rcx+0x17c]` vs `[rcx+0x170]` | — | UNKNOWN large kernel (8.2 kB, **contains agent_005's external call sites 0x141cbff4e, 0x141cc0f3a** → 0x1405bef60) | low |
| 0x141ce10a0 | 366 | **not individually pdf-verified**; contains agent_005 external call site 0x141ce11ee → 0x1405bef60 (agent_005 cross-ref); pdata extent 0x141ce10a0–0x141ce120e | — | UNKNOWN proc (agent_005 caller) | low |
| 0x141ce1210 | 401 | **not individually pdf-verified**; contains agent_005 external call site 0x141ce1388 → 0x1405bef60; pdata 0x141ce1210–0x141ce13a1 | — | UNKNOWN proc (agent_005 caller) | low |
| 0x141c98be0 | 6285 | pdf-verified: `__try` prologue (`try.610` in r2), GS cookie, saves xmm6/xmm9–xmm13; trailing bytes @0x141c9a3ac contain `0f a2` **data blob after `ret` @0x141c9a3aa** (pd shows garbage `movabs` decodes thereafter — embedded data, not a CPUID detector) | — | UNKNOWN large kernel w/ SEH try + embedded data tail | low |
| 0x141d06b90 | 2644 | pdf-verified head (straddler, see banner): `cmp dword [rcx+0x98],0`; `movss xmm3,[0x146fdc078]`; gated `comiss [rcx+0xa4]` — same gate idiom as 0x141cbfb30 | — | UNKNOWN proc (straddles hi → **agent_026 owns tail**) | low |

Aggregate call census in slice (byte-scan of `e8` rel32 over slice bytes):
top in-slice-relevant targets — alloc `0x14512d210`×123; string-append
`0x140fa3b10`×11, `0x140faff50`×2, `0x141128720`×6; timer-ctor
`0x1410f8d70`×3 (all timer-scoped Chaos steps above); handoff callee
`0x141bf78d0`×5 here (33 in agent_024's), `0x141be9440`×0. Wave-1 anchors:
calls to FName callee `0x141135e50` = 0, `0x141137140` = 0, CVar helpers
`0x140fdae60`/`0x140fa3100` = 0 — the CVar/FName clusters do **not** extend
into this range; shared tail `0x146e75dac` appears only as 2 incidental `e8`
byte matches (not verified as call sites — treated as zero evidence).

## Shared knowledge (reuse freely)

- **This slice is UE Chaos physics engine code, not gameplay**: the only
  readable strings are Chaos/PBD step names (`Integrate`, `DetectCollisions`,
  `ComputeIntermediateSpatialAcceleration`), particle-view names, shape
  describe formats, and handle-type names (`FJointConstraintHandle`,
  `FCollisionConstraintHandle`, `FIntrusiveConstraintHandle`). Continues
  agent_024's Chaos geometry/task range and agent_022's Chaos range below.
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep for all of these
  (`FJointConstraintHandle|Chaos|DetectCollisions|ComputeIntermediateSpatialAcceleration`):
  **0 hits** — do not expect reflected names here (consistent with 004–024).
- **Chaos step timer idiom (new, reusable):** step functions open with
  `lea rax,"<StepName>"` → `call 0x1410f8d70` (timer-scope ctor), then a
  `QueryPerformanceCounter` pair scaled by `[0x1493814d0]` and offset by
  `[0x146fdc160]`, and close emitting `%s - %s: %f%s`. Seen at
  0x141c371c0/0x141c716d0/0x141c74da0 — other Chaos slices can pattern-match
  this shape without `pd`-ing every step.
- **Chaos handle lazy-singleton shape:** TLS `gs:[0x58]` + `[0x149711fd8]`
  index → slot `0xfa4`, compared against a per-type guard global
  (`[0x1494ceca0]` for FJointConstraintHandle @0x141c11a20; `[0x1494ceee0]`
  in 0x141bfe630); init via `0x141a62c20` + `0x141128720(name)` storing
  `{ptr, guard, aux}` triples at consecutive `.data` slots
  (`0x1494cec90/98/a0`). Agent_024 saw the same TLS slot in its shape switch.
- **Scale/margin describe family carries over:** `Scaled %s, Scale: [%f, %f,
  %f], Margin: %f` + `0x140faff50` formatter (agent_024 also tabled it at
  0x141bb28b0) — 0x141bf6e80 is the ImplicitObject variant
  (`bIsConvex/bDoCollide/bHasBoundingBox` bytes at `[obj+0x18/0x19/0x1a]`).
- **Negative anchors (byte/census-verified for the whole slice):** zero
  `xgetbv`, zero `rdtsc`; the two raw `0f a2` (`cpuid`) byte hits are inside an
  embedded data blob after `ret` @0x141c9a3aa in 0x141c98be0 (pd-verified
  garbage) — **no CPUID feature-tier detector in this slice**; do not chase
  0x141c9a3ac. Zero calls to `0x141135e50`, `0x141137140`
  (FName), `0x140fdae60`, `0x140fa3100` (CVar), and no verified call to shared
  tail `0x146e75dac`.
- **Handoffs given:** straddler-out `0x141d06b90–0x141d075e4` → agent_026.
  **Handoffs received & closed:** `0x141be9440`, `0x141bf78d0` (from
  agent_024 — both tabled above as ×4-elem resizable-array helpers).
  Agent_005's external callers resolve to in-slice functions 0x141cbfb30
  (tabled), 0x141ce10a0, 0x141ce1210 (listed, not pdf-verified) all calling
  `0x1405bef60` — cross-check with agents 018/019 as agent_005 suggested.

## Honest negatives

- 1,483/1,494 in-slice functions have no readable `lea` string; the ~123
  functions >2 kB (incl. tabled giants 0x141cc9800/0x141c521e0/0x141cbfb30)
  are unnamed — prologue/field/call evidence only, no invented identities.
  Most of the slice is unlabeled Chaos solver/geometry math resolvable only
  by deeper per-function `pd` work beyond this pass.
- Only 11 functions carry lea strings; `pd`-verified individually: all 11
  string-bearers (via heads above) + largest/sample kernels. Rows
  0x141ce10a0/0x141ce1210 rest on pdata extent + agent_005's call-site
  evidence, not individual `pd`. The searchability row `0x141c11a20-twin`
  is a cross-reference token, not a second function — do not double-count.
- `0x141c521e0` is an 11-record `.pdata` chain (15,359 B merged); r2 `af`
  alone under-reports it (7,584 first chunk). Single-chunk sizes elsewhere in
  tabled rows are merged extents.
- No TAT.hpp gameplay name was provable for any row; candidate names are
  descriptive roles anchored to wide-string literals / call shapes only.
- 0x141c98be0's embedded tail data after `ret` is undecoded garbage under
  `pd`; its purpose (constants vs. jump table) is unverified — flagged only
  so successors don't re-flag it as code/CPUID.
