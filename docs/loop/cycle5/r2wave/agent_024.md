# R2 agent_024 — slice 0x141acb7ae–0x141be9400 (1 aa-seed)

Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Slice: `agent_024 | 0x141acb7ae | 0x141be9400 | 1 aa-seed` (SLICES.md).

Prior shards grepped for this range before starting (`agent_*.md` 003–019 present;
no hits in range — only false positives on `141a` substrings in agent_018). INDEX
coordinator knowledge applied: `.pdata`-primary census, chunk merging, wide-string
caveat, straddler handoff. R2_ANCHORS anchors (0x14501d6b0, 0x141137140, 0x141137a60)
are outside this slice and were not re-verified here.

**Census (python `struct` parse of `.pdata`, VA 0x149713000 / fileoff 0x936d200,
12-byte records):** 509,492 nonzero begins image-wide (matches INDEX). In slice:
**3,812 raw begins → 1,533 merged functions** after chaining `prev.end == begin`
(60% of raw begins are chained chunks here — merge is essential). Size hist:
<32 B: 9 · 32–256 B: 580 · 256 B–1 kB: 631 · 1–4 kB: 295 · >4 kB: 18.
All merged begins 16-byte aligned. Only **15/1,533** functions carry a readable
RIP-relative `lea` string target (UTF-16LE wide strings — invisible in the UTF-8
`strings.txt`, resolved by r2 `pd` / byte-scan VA→fileoff decode).
aa-seed in slice: `0x141b52770` (1/1 covered; it is **not** a `.pdata` begin — see row).

**Straddlers:** one function crosses the lo boundary — `0x141acb770–0x141acb849`
(begins before `0x141acb7ae`): handed to **agent_023**, not tabled here (its twin
`0x141acb850` is tabled below). No merged function crosses `0x141be9400`.
Callee just past hi: `0x141be9440` (called by `0x141be1c80`) and `0x141bf78d0`
(×33 call sites in slice) belong to **agent_025**.

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x141acb850 | 206 | pdf-verified: `mov r11,rsp; push rbx; sub rsp,0x90`; loads `[rcx+0x20/0x28/0x30]`, `movsd` from those ptrs, builds callback pair `lea rax,[0x141a38400]` + `lea rax,[0x141af3b80]` stored at `[r11-0x28]/[r11-0x10]`. Near-twin of straddler `0x141acb770` (agent_023's) | — | transform/collision-pair builder (twin of 0x141acb770) | medium (shape), low (name) |
| 0x141ad5ee0 | 7580 | pdf-verified: `__try` prologue, `lea rbp,[r11-0x898]; sub rsp,0x990`, GS cookie `[0x149345ec0]`, `movsd xmm0,[rdx+0x20]` | — | UNKNOWN large kernel #3 | low |
| 0x141ae84d0 | 11850 | pdf-verified: largest in slice; `lea rbp,[rax-0x8f8]; sub rsp,0x9b8`, saves xmm6–xmm15, GS cookie; loads float `[rcx+0xc]`/`[rdx+0xc]` | — | UNKNOWN large kernel (largest in slice) | low |
| 0x141b03c20 | 503 | pdf-verified: `movups/unpckhpd/unpcklpd/cvtpd2ps` repack of `[r8]`, `[r8+0x10/0x20/0x30]` doubles→floats, `movaps xmm2,[0x146ffd620]` (=−1 splat). ×96 call sites in slice (top in-slice callee) | — | double→float matrix repack kernel | medium-low |
| 0x141b4f100 | 243 | pdf-verified: `lea rdx,"Planes %d, Vertices %d"` @0x141b4f115 → `call 0x140faff50`; `lea rdx,", [Simplifying]"` @0x141b4f139; calls `0x141b520b0`, `0x141b4e6f0`, `0x141b4d670`, `0x141b51e90`; fields `[rcx+0x28/0x38]` | W:`Planes %d, Vertices %d`, `, [Simplifying]` | convex-mesh info / simplify log helper | medium |
| 0x141b52770 | 6 | aa-seed (the slice's only seed); **no `.pdata` record** (sits between chunks ending 0x141b52761 and beginning 0x141b52780). pd: `mov eax,0x20; ret` | — | constant-return stub (returns 0x20) | high (bytes), low (purpose) |
| 0x141b7db10 | 601 | pdf-verified: ctor-like — stores vtable `[0x14710a210]` at `[rbx]`, fields `=2` at +0x18/0x30/0x48/0x60, `=0` at +0x8/0x10/0x20…, byte flags `[rbx+0x68/0x69/0x6a]`, gate `[0x1494ce5a0]`; allocs 0x40 → `call 0x141b7d580` | W:`PhysicsRunsOnGT` (byte-scan, later in fn) | task-object ctor tagged `PhysicsRunsOnGT` | medium |
| 0x141b88360 | 3020 | pdf-verified: `cmp [rcx+0x240],1` → `setg al` → `[r12+0x221]`; `[r12+0x204]` byte gate; doubles `[r12+0x228/0x230]`; globals `[0x1494ce5a4]`, `[0x1491875e0]` | W:`GraphTask` ×3 (byte-scan) | GraphTask body / task-graph step | medium-low |
| 0x141b908a0 | 201 | pdf-verified: gate `cmp [0x1494ce5a0],0`; grain math `ecx=[0x1491875f4]` (=100) with `idiv` clamp; `lea rax,[0x141b8a170]` (context/closure ptr) | W:`PhysicsParallelFor` | PhysicsParallelFor launcher (grain-size clamp) | medium |
| 0x141b90970 | 469 | pdf-verified: `lea rcx,[0x14936de80]` → `call 0x140f8cfc0`; same `[0x1491875f4]` grain clamp, `[0x1494ce6d8]` gate | W:`ParallelFor Task` | ParallelFor task dispatch | medium-low |
| 0x141b90b50 | 503 | pdf-verified: `__try` + GS cookie; same `[0x1494ce5a0]` gate and closure layout as 0x141b908a0 | W:`PhysicsParallelForWithContext` | PhysicsParallelForWithContext launcher | medium |
| 0x141b91540 | 8503 | pdf-verified: `lea rbp,[r11-0x3b8]; sub rsp,0x490`, GS cookie, loads saved args `[rbp+0x3e8..0x400]` | — | UNKNOWN large kernel #2 | low |
| 0x141ba0950 | 4014 | pdf-verified: vtable-index `[rax+rdx*8]` lookup, `call 0x141b87c60`, signed mid-point `sar` math on `[r8+0x20]` | W:`GraphTask` ×3 (byte-scan) | GraphTask step (large) | low-medium |
| 0x141ba5270 | 579 | pdf-verified: TLS walk `gs:[0x58]` + `[0x149711fd8]` index, compares slots +0x48/0x50/0x58; builds stack context | W:`GraphTask` (byte-scan) | per-thread task-graph node lookup | low |
| 0x141ba96b0 | 1528 (pdata; r2 `af` reports 1460 — switch tail) | pdf-verified: TLS `gs:[0x58]+0xfa4` verbosity ladder `[0x1494ce9a0]` … `[0x1494cea80]` (×16, step 0x10), then `and esi,0x1f; cmp esi,0x10; ja …` switch emitting one shape name per case | W:`Sphere`,`Plane`,`Capsule`,`Transformed`,`Union`,`LevelSet`,`Unknown`,`Convex`,`TaperedCylinder`,`Cylinder`,`TriangleMesh`,`HeightField`,`TaperedCapsule`,`UnionClustered` | shape-type-name switch (Chaos shape ToString) | medium (role), low (exact name) |
| 0x141ba8980 | 5 (no pdata) | pdf-verified: `movzx eax, byte [rcx+0x1c]; ret`. **×139 call sites in slice** — hottest in-slice callee. No `.pdata` record (leaf getter between records 0x141ba8930 and 0x141ba89b0) | — | byte-flag getter `[this+0x1c]` | high (bytes) |
| 0x141ba8990 / 0x141ba89a0 | 9 each (no pdata) | pdf-verified thunks: `mov rcx,[rcx+0x28]; jmp 0x141a52790` / `mov rcx,[rcx+0x28]; jmp 0x141ceaf60` | — | forwarding thunks via `[this+0x28]` | high (bytes) |
| 0x141bb2790 | 172 | pdf-verified: `[rcx+0x10]` double, `[rcx+0x28]` → `[+0x58]`, type byte `[that+0x60]` switch 1..3 → dword `[r9+0x38]` | W:`Convex: Verts: %d, Edges %d, Planes: %d, Margin %f` (byte-scan) | convex-shape describe/format | medium-low |
| 0x141bb2840 | 106 | pdf-verified: `lea rdx,"TriangleMesh"` @0x141bb2853; `lea rdx,"Instanced %s, Margin %f"` @0x141bb2873 → `call 0x140faff50`; margin double `[rcx+0x10]` | W:`TriangleMesh`, `Instanced %s, Margin %f` | instanced TriangleMesh shape describe | high (strings) |
| 0x141bb28b0 | 188 | pdf-verified: `[rcx+0x88]` vcall `[rax+0xe8]`; doubles `[rcx+0x10/0x20/0x28/0x30]` | W:`Scaled %s, Scale: [%f, %f, %f], Margin: %f` (byte-scan) | scaled-shape describe | medium |
| 0x141bb2970 | 168 | pdf-verified: `lea rdx,"TriangleMesh"` @0x141bb2987 + Scaled format string | W:`TriangleMesh`, `Scaled %s, …` | scaled TriangleMesh shape describe | medium |
| 0x141bb2a20 | 33 | pdf-verified: `lea rdx,"TriangleMesh"` @0x141bb2a29 → `call 0x140faff50`; returns arg2 ptr | W:`TriangleMesh` | TriangleMesh name append (leaf) | high (bytes) |
| 0x141be1c80 | 3014 | pdf-verified: `sub rsp,0x258`, `cmp [rcx+0x78],rdx`, `call 0x141be9440` (callee owned by agent_025) | `list too long` (byte-scan, narrow ASCII) | UNKNOWN large proc (`list too long` thrower?) | low |

Aggregate call census in slice (byte-scan of `e8` rel32 over merged bodies):
top targets `0x140fffa60`×597, `0x146e75820`×326 (CRT/import),
`0x140fae680`×271, `0x140faebf0`×249, `0x141ba8980`×139 (in-slice getter above),
`0x14512d210`×103 (alloc), `0x141b03c20`×96 (in-slice, tabled),
`0x1419a2900`×101 / `0x1419a4730`×70 / `0x1419b6f60`×38 / `0x1419aff80`×27 /
`0x1419f70a0`×24 (all agent_023's slice), `0x141b9f730`×26 / `0x141ba0610`×27
(in-slice, untabled), `0x141bf78d0`×33 (agent_025's).

## Shared knowledge (reuse freely)

- **This slice is Chaos physics geometry/task code, not gameplay**: wide-string
  clusters in `.rdata` 0x14710xxxx — shape names (`Sphere`…`UnionClustered`),
  task names (`GraphTask`, `PhysicsParallelFor`, `PhysicsParallelForWithContext`,
  `ParallelFor Task`, `PhysicsRunsOnGT`). `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`
  grep for all of these: **0 hits** — do not expect reflected names here.
- **Negative anchors (byte-verified for the whole slice):** zero `cpuid` (0f a2),
  zero `xgetbv`, zero `rdtsc`; zero RIP-relative refs to the CVar singleton
  `[0x14937e3d0]`; zero calls to FName callee `0x141135e50`, `0x141137140`,
  CVar helpers `0x140fdae60`/`0x140fa3100`, shared tail `0x146e75dac`. The
  wave-1 CVar/CPUID/FName clusters do **not** extend into this range.
- **ParallelFor globals:** grain-size dword `[0x1491875f4]` (=100 on disk),
  enable gate `[0x1494ce5a0]`, sibling gates `[0x1494ce5a4]`, `[0x1494ce6d8]`;
  TLS task slot base `gs:[0x58]` indexed by `[0x149711fd8]` (seen in
  0x141ba5270, 0x141ba96b0 at +0xfa4). Verbosity ladder `[0x1494ce9a0..0x1494cea80]`
  step 0x10 in the shape-name switch.
- **`0x140faff50` is the wide-string format/append callee** used by every
  shape-describe function here (also seen in 0x141b4f100); `0x140fa6d80` appends
  a counted wide literal (`r8d=0xf` for `, [Simplifying]`).
- **Non-pdata micro-functions exist between records**: leaf getters/thunks with
  no RUNTIME_FUNCTION entry (0x141ba8980 ×139 calls; 0x141ba8990/89a0 thunks;
  the aa-seed 0x141b52770). `.pdata` census undercounts these; cross-check hot
  call targets against pdata before declaring them "outside slice".
- **Handoffs:** straddler-in `0x141acb770–0x141acb849` → agent_023 (twin
  0x141acb850 tabled here). Just past hi: `0x141be9440`, `0x141bf78d0` → agent_025.

## Honest negatives

- 1,518/1,533 in-slice functions have no readable `lea` string; the 18 >4 kB
  kernels (incl. tabled 0x141ae84d0/0x141b91540/0x141ad5ee0) are unnamed —
  only prologue/field evidence recorded, no invented identities.
- No TAT.hpp gameplay name was provable for any row; candidate names above are
  descriptive roles anchored to wide-string literals / call shapes only.
- r2 `af` size for 0x141ba96b0 (1460) disagrees with `.pdata` (1528) — tabled
  size is `.pdata`'s; switch-tail accounting left open.
- `0x141be1c80`'s `list too long` string is an 11-char narrow literal found by
  byte scan only; its role (error path vs. coincidental overlap) is unverified.
