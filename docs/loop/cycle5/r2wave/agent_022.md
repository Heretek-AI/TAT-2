# agent_022 — R2 wave 2 shard

- Binary (READ-ONLY): `"/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"`
- Slice (SLICES.md authoritative): VA `[0x14188ff0a, 0x1419adb5c)` — 1,148,690 bytes. 1 aa-seed in slice.
- Method: `.pdata` RUNTIME_FUNCTION enumeration (section VA `0x149713000`, fileoff
  `0x936d200`, size `0x5d4c00`, 12-byte records), chained chunks merged
  (`prev.end == begin`), then r2 `pd`/`af` verification (read-only batches,
  `timeout 120 r2 -q -e scr.color=0`, no `aaa`, no `-w`, no Ghidra). LEA string
  scan done by direct byte scan of the slice (rip-rel `lea`), strings read from
  `.rdata` as UTF-16LE/UTF-8; r2 `pd` output quoted as evidence. Names asserted
  only where a string literal in the function itself proves the family;
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep for Chaos/GeometryCore
  identifiers returned **no hits** (header is gameplay-only), so no
  `TAT.hpp` symbol names are claimed.

## Census (.pdata, exact)

- Global nonzero begins: 509,492 (matches INDEX coordinator count; my parse
  pre-merge). Whole-file records: 509,525 slots sized `0x5d4c00/12` truncated.
- In slice: **4,123 raw begins → 1,602 merged functions** after chaining
  (2,521 absorbed chunks). Chunk-count distribution: 1×880, 2×46, 3×280,
  4×59, 5×176, 6×67, 7×44, 8×20, 9×16, 10×9, 11–31×5. Merged byte coverage
  1,143,680 of 1,148,690 slice bytes (99.6%; gap = `int3` padding + the two
  straddlers below).
- Size buckets (merged): <64 B: 164; 64–255 B: 477; 256–1023 B: 667;
  1–4 KiB: 267; >4 KiB: 27. Min 23 B, median 342 B, max 19,303 B
  (`0x1418c4110`).
- Largest merged: `0x1418c4110` 19,303; `0x1418bd550` 17,745;
  `0x14193c530` 12,299; `0x141982fd0` 11,651; `0x1418b2ac0` 10,443;
  `0x141940bc0` 9,526; `0x1418e9000` 8,397; `0x141897b20` 8,265.
- Dominant unwind-info VAs (engine-state: same `0x148c2f4xx` cluster as
  agents 013/017/018): `0x148c2f424` ×112 (55 B enum stubs),
  `0x148c2f45c` ×99, `0x148c2f454` ×64, `0x148c2f468` ×49,
  `0x148c2f42c` ×34, `0x148c30188` ×9 (the 54 B reflection-stub unwind from
  agent_013 — only 9 in this slice, unlike agent_013's 2,938).
- aa-seed covered: `0x141987a90` (69 B, in aflj.json) — verified below; it is
  also a `.pdata` begin, consistent.

## Straddlers (handed off, NOT tabled here)

- **Inbound (owned by agent_021):** `0x14188fed0`–`0x14188ff26`
  (unwind `0x148cade4c`) begins before slice lo `0x14188ff0a` and ends inside
  the slice. Owner tables it; first in-slice begin is `0x14188ff40`.
- **Outbound (owned by agent_023):** `0x1419ad3c0`–`0x1419ade57` (2,711 B,
  unwind `0x148ca9d5c`) starts at the slice tail and ends past hi
  `0x1419adb5c`. Tabled by agent_023; I do not duplicate it. (Verified
  prologue only: push rbp/rbx/rsi/rdi/r12–r15, `sub rsp,0xf8`, empty-struct
  init `[rsp+0x20..0x48]`, `call 0x140fd5e40`.)

## Slice identity (evidence summary)

This slice is **UE GeometryCore / Chaos physics engine code**, not gameplay:
`ParallelFor Task` task-graph usage (48 lea refs), `DynamicMeshAttributeSet.cpp`
check paths, DynamicMesh validation/summary format strings, and a dense run of
Chaos enum-registration stubs at `0x14198dxxx–0x14198exxx`. The
FName/map-hash infrastructure seen at the slice head matches agents
011/013/017 shared anchors (same hash callee `0x1410d9d00`, same
`[obj+0x38/+0x40/+0x48]` inline-bucket + `+0x34` count TMap shape, same entry
stride 20 B ×5 dwords). No CVar singleton `[0x14937e3d0]` use seen in this
slice (grep of pd-verified rows; the CVar stub run ends in agent_012/013
territory). No CPUID-detector shape seen. Stack-cookie global observed:
`[0x149345ec0]` (standard MSVC `__security_cookie` use) in the large fns.

## Tabled functions (28 r2-verified rows)

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x14188ff40 | 185 | `push rbx; sub rsp,0x20; mov rbx,rcx; mov rcx,[rcx+0x10]`; `test r8b`; builds temp from `[rdx]`, calls `0x1418881d0`, then hash `call 0x1410d9d00` (edx=8), TMap bucket walk `[rbx+0x34]` count / `[rbx+0x40]`(+`+0x38` inline) buckets, 20 B entries (`lea r8,[rdx+rdx*4]`), key cmp dword pair | — | TMap `Find/Add`-family helper variant taking a bool flag (r8b) | beh: high / name: low |
| 0x141890000 | 137 | same TMap walk shape (count `[rdi+0x34]`, buckets `[rdi+0x40]`/`[rdi+0x38]`, `hash=call 0x1410d9d00`, 20 B entries), ends `setne al` bool return; referenced from `0x14188ff40` (`call` xref at `0x14188fff4`) | — | TMap `Contains`-style predicate sibling of above | beh: high / name: low |
| 0x141890090 | 491 | iterates TArray at arg2 (`[rdx]` ptr, `[rdx+8]` count, `lea rbp,[rdi+rax*8]` end), per elem hash-walk of inner map at `[rsi+0x10]` (`+0x70`/`+0x9c`/`+0xa0`/`+0xb0` fields, `dec ecx; and rcx,rax`) | — | batch/collection insert-into-map routine | beh: med / name: low |
| 0x141890280 | 763 | big prologue (8 pushes, `sub rsp,0xb8`); arg_8fh==-1 sentinel branch; indirect `call r14` (vtable-style) twice with `lea r8,[arg_8fh]`, `movsd xmm0,[var_59h]` double handling | — | generic visitor/dispatch over a pair-keyed collection | beh: low / name: none |
| 0x141891150 | 2068 | `.pdata` begin; head not separately quoted — counted in census, not tabled (see honest negatives) | — | — | not verified |
| 0x141892950 | 234 | `sub rsp,0x48`; `[rcx+0x10]` → alloc-size calc `shl edx,9; add [rax+0x24]`; `call 0x14189e8d0` (in-slice); loop over `[r15+0x20]`/`[r15+0x28]` array with `edi=0x200` | — | GeometryCore allocator-backed collection op | beh: med / name: low |
| 0x141893980 | 4473 | `cmp dword [rcx+0x58],1; je` guard else `xor al,al; jmp` fail-ret; SEH cookie `[0x149345ec0]`; saves xmm6–xmm13; `lea rax,[0x1470f4c00]` + `lea rax,[0x146fddec8]` stored to frame | — (vtable/ptr-table addrs only) | large state-gated solver/geometry routine | beh: low / name: none |
| 0x1418a8ba0 | 57 | `cmp edx,[r8+8]` early-out `xor al,al` false-ret; else builds 4-field struct on stack, `call 0x14185eab0`, true-ret | — | small key-equality-gated helper (predicate pattern, used ×many in slice) | beh: high / name: low |
| 0x14189c010 | 138 | TMap walk variant: buckets `[rcx+0x40]`/`[rcx+0x38]`, entry stride 96 B (`lea r9,[rbx+rbx*2]; shl r9,5` = ×96), compares `[r10+0x5c]` next-index chain | — | TMap find with 96 B value entries | beh: high / name: low |
| 0x14189c0a0 | 131 | TMap walk: count `[rcx+0x34]`, buckets `[rcx+0x40]`/`[rcx+0x38]`, hash mask `dec eax; and rcx,r10`; probe loop `cdqe; lea rcx,[rax+rax*2]` entry stride 24 B (`[r8+rcx*8]`), key cmp `[r8+rcx*8]` vs r10d | — | TMap `Find` with 24 B entries | beh: high / name: low |
| 0x1418b0d30 | 1533 | 48× `lea rcx,[0x146ff4870]` ("ParallelFor Task") inside; task struct init on stack (`[rbp-0x80..-0x70]=0`), `call 0x140fa1590` with task name + `r8d=1`, then `[rsi+0x50]>1` parallel-vs-serial branch | `ParallelFor Task` (UTF-16LE @0x146ff4870) | GeometryCore/Chaos parallel-for driver (task-graph dispatch) | beh: high / name: med |
| 0x1418bd550 | 17745 | SEH cookie, `xmm6-xmm11` saves, `sub rsp` via `call 0x146e757c0` (probe), double math: `movsd xmm0,[rcx]; subsd xmm0,[r9]`, `[rdx]`, `[r8]` vector diffs, frame 0x53f0 | — | large FVector3d/geometry math kernel (unidentified) | beh: med / name: none |
| 0x1418c4110 | 19303 | same shape as above: cookie, xmm6/xmm7, frame 0xf00, `movsd/subsd` on `[rcx]/[rdx]/[r8]/[r9]` and `+8` components (3D vector diffs) | — | large 3D-math kernel sibling (unidentified) | beh: med / name: none |
| 0x14190ab40 | 8067 | compares `[rcx+0x28]` vs `[rdx+0x28]`, `[rcx+0x38]` vs `[rdx+0x38]`, `[rcx+0x68]` vs `[rdx+0x68]`… early `jne` chain; later refs `Vertex Count: %d != %d`, `Triangle/Edge Count`, `Has Vertex Normals/Colors/UVs`, `Has Triangle Groups` | see strings col | DynamicMesh consistency/validation check (compare two meshes, report mismatches) | beh: high / name: med |
| 0x141910160 | 1432 | reads count pairs `[rcx+0xd0]/[rcx+0xd4]`, `[rcx+0xe8]/[rcx+0xec]`, `[rcx+0x108]/[rcx+0x10c]`, `[rcx+0xb8]/[rcx+0xbc]` with `shl,9` (×512) packing; formats via `lea rdx` | `ListSize %zu  Blocks Count %d  Free %zu  Mem %zukb   Linked Mem %zukb`, `RefCountSize %zu  FreeSize %zu  FreeMem %zukb`, `Vertices/Triangles/Edges count …`, `VtxNormals %d  VtxColors %d  VtxUVs %d  TriGroups %d …`, `Closed %d  Compact %d  TopologyChangeStamp %d  MaxGroupID %d…` | DynamicMesh debug-summary printer (UDynamicMesh statistics dump) | beh: high / name: med |
| 0x141922530 | 673 | `push rbp; sub rsp,0x70`; virtual calls `[rcx]+0xa0` … `[r8]+0xb0`; loop bound `[rdi+0x28]`; under `test r12b`, `lea rcx,[0x1470f6430]` + `call 0x1418f84e0` (check macro), then TLS/index extraction `shr rcx,0x3b; and cl,7; call 0x141138030` | `C:\jenkins\tat-release\Engine\Source\Runtime\GeometryCore\Private\DynamicMesh\DynamicMeshAttributeSet.cpp(247)` | DynamicMeshAttributeSet attribute access w/ UE_ENSURE-style check at line 247 | beh: high / name: med |
| 0x14192dfe0 | 2131 | cookie; `edx=8; ecx=0x30` alloc via `call 0x14100c060`; vtable install `lea rcx,[0x1470f6930]; lea rdx,[0x14193b9a0]`; refs `TAsync %d`, `GraphTask` | `TAsync %d` (W @0x14700e588), `GraphTask` (W @0x146fdb3f8) | async task-graph node ctor/dispatch (Chaos/GeometryCore task) | beh: med / name: low |
| 0x14193c530 | 12299 | `try` region (filter `0x140041f21`); SEH cookie; xmm6–xmm14 saves; frame 0xd28; `call 0x1418d63d0`; compares `[r12+0x120]` vs `[r12+8]` | — | very large solver/geometry routine (unidentified) | beh: low / name: none |
| 0x1419684f0 | 805 | ref `ComputeDenseSamples`; head: grow check on `[rdx+0x140]/[rdx+0x144]` (`shl,9` packed count) vs `[rcx+8]`, `call 0x140fb41e0` realloc path | `ComputeDenseSamples` (W @0x1470f6aa0) | dense-sampling compute (Chaos field/volume) — member fn containing the named call/ref | beh: med / name: low |
| 0x141982fd0 | 11651 | cookie; xmm6–xmm9; `movsxd rsi,[rcx+0x1c]`; `movsd [rcx+0x90],xmm1` store; `[rcx+0x50]/[rcx+0x60]` derefs | — | large geometry/solver routine (unidentified) | beh: low / name: none |
| 0x1419876f0 | 814 | walks `[rcx+0x28]` index array + `[rcx+0x20]` ptr array + `[rcx+0x30]`; xmm1–xmm5 arg shuffling; mid-fn `lea rcx,[0x1470f6b8c]` (`"     ("`) + `call 0x141987ae0` (sibling logger below), `(" … )")` format at `0x141987a08` | `     (`, `     ()` (ASCII @0x1470f6b8c/0x1470f6ba0) | recursive tree/geometry formatter (Chaos debug print) | beh: med / name: low |
| 0x141987a90 | 69 | **aa-seed** (aflj.json, size 69 matches `.pdata`): `call 0x140fb77a0`; then `call qword [imp.__stdio_common_vfprintf]` with file obj from `[rax]`, format string from arg2 (rdi→r8) | — (format ptr is arg-driven) | thin `vfprintf` wrapper (log-print thunk) | beh: high / name: med |
| 0x141987ae0 | 82 | (neighbour of seed; called from `0x1419876f0` at `0x141987981`) standard save-args prologue | — | sibling print helper for the formatter above | beh: med / name: low |
| 0x14198ddd0 | 55 | 55 B enum-stub shape: `mov rax,[0x1494cd1e0]; test; jne ret`; else `call 0x14198e230`; `lea r8,[0x1470faf28]`; `lea rcx,[0x141993520]`; `call 0x141357390`; cache store `[0x1494cd1e0]` | `ChaosSolverConfiguration` (UTF-16LE @0x1470faf28) | lazy enum/struct registration getter: `ChaosSolverConfiguration` type | beh: high / name: high (string) |
| 0x14198e4e0 | 55 | same 55 B shape: cache `[0x1494cd338]`; `call 0x14198e230`; `lea r8,[0x1470fcaa0]`; `lea rcx,[0x141993340]`; `call 0x1413572c0` | `EFieldVectorType` (UTF-16LE @0x1470fcaa0) | lazy enum getter: `EFieldVectorType` (Chaos field enum) | beh: high / name: high (string) |
| 0x14198ec10 | 125 | `call 0x14110d4e0`; `lea rdx,[0x1470f6600]` `call 0x14110f140` (module check); `lea rdx,[0x1470ff0e8]` `call 0x1411285c0` (FName-ish, agent_011 anchor callee); `call 0x14110eac0`; then `call 0x1410a9240` + `lea rdx,[0x1470ff0f8]` `call 0x1410fe9f0`, sets `[0x1494ce5a0]=1` | `GeometryCore` (W+ASCII), `SingleThreadedPhysics` (W @0x1470ff0f8) | module init: enables single-threaded physics flag if `GeometryCore` module present + `SingleThreadedPhysics` CVar/flag set | beh: high / name: med |
| 0x141990140 | 602 | `call 0x141d933b0`; vtable install `lea rax,[0x1470fbc20]; mov [r14],rax`; `r8d=1`; `lea rdx,[0x1470fbc78]`; `call 0x1411285c0`; `mov rcx,r14; mov rdx,[rax]; call 0x141d98ca0` (ctor chain) | `VectorField` (ASCII @0x1470fbc78, ×4 refs in fn) | Chaos `VectorField` class ctor (FFieldVector-family) | beh: high / name: med |
| 0x141990f40 | 603 | TLS guard: `mov ecx,[0x149711fd8]; gs:[0x58]` TLS walk, `edx=0xfa4` slot, `cmp [0x1494cd610],eax`; slow path `call 0x146e75e6c` (lock), `cmp …,0xffffffff`; init: `movabs rdx,0x8000…; lea rax,[0x1470ff0c8]; or rax,rdx` (FName const idiom, agent_011) → `[0x1494cd600]`; `mov edx,0x19` (25=len) `call 0x141135e30` | `FSimCallbackCommandObject` (ASCII @0x1470ff0c8, len 25), `Untracked Physics Callback` (ASCII @0x1470fefd8) | FName static-init for `FSimCallbackCommandObject` ("Untracked Physics Callback" display name) | beh: high / name: high (string) |
| 0x1419ab350 | 1636 | called by the 39 B thunks below (`call 0x1419ab350`); mid-size body (not head-quoted) | — | shared impl behind 39 B wrapper thunks at slice tail | beh: low / name: none |
| 0x1419ab9c0 | 39 | classic 39 B tail-wrapper shape (×3 at `…9c0/9f0/a20`, all 39 B): `push rbx; sub rsp,0x30; movsd xmm0,[rsp+0x60]; add rcx,0x20; movsd [rsp+0x20],xmm0; mov rbx,rdx; call 0x1419ab350; mov rax,rbx; …ret` | — | thunk: adjusts `this+0x20`, forwards arg double, tail-calls shared impl | beh: high / name: low |

## Shared knowledge (reuse anchors)

- **Slice = GeometryCore/Chaos engine code**, not gameplay and not CVar
  stubs. Family markers to recognise in neighbouring slices (021/023):
  `lea rcx,[0x146ff4870]` `"ParallelFor Task"` (48 refs — task dispatch via
  `0x140fa1590`); DynamicMeshAttributeSet check path
  `C:\jenkins\tat-release\Engine\Source\Runtime\GeometryCore\Private\DynamicMesh\DynamicMeshAttributeSet.cpp(247)`
  @`0x1470f6430` via `0x1418f84e0`; DynamicMesh validation strings
  (`Vertex Count: %d != %d` … `Has Triangle Groups`) and summary strings
  (`ListSize %zu …`, `Closed %d  Compact %d  TopologyChangeStamp …`).
- **Chaos enum-getter stub run** `0x14198dxxx–0x14198exxx` (55 B, unwind
  `0x148c2f424`): cache-global test → `call 0x14198e230` (package getter) →
  `lea r8,<EnumName>` + `lea rcx,<desc@0x141993xxx>` → `call 0x141357390`
  (struct) or `0x1413572c0` (enum) → store cache. Strings seen (UTF-16LE):
  `ChaosSolverConfiguration`, `EFieldVectorType`, `EFieldScalarType`,
  `EFieldIntegerType`, `EClusterUnionMethod`, `ChaosDeformableSimSpace`,
  `FieldCollection`, `ESetMaskConditionType`, `EWaveFunctionType`,
  `EFieldOperationType`, `EFieldCullingOperationType`, `EFieldResolutionType`,
  `EFieldFilterType`, `EFieldObjectType`, `EFieldPositionType`,
  `EFieldFalloffType`, `EFieldPhysicsType`, `EFieldOutputType`,
  `EFieldPhysicsDefaultFields`, `EConvexOverlapRemoval`,
  `EGenerateConvexMethod`, `EAllowConvexMergeMethod`,
  `EGeometryCollectionPhysicsTypeEnum`, `EInitialVelocityTypeEnum`,
  `EEmissionPatternTypeEnum`, `EDamageModelTypeEnum`, `EChaosSolverTickMode`,
  `EChaosThreadingMode`, `EChaosBufferMode`, `ClosestPhysicsObjectResult`,
  `EChaosSoftsSimulationSpace`. (Full LEA map retained at
  `/tmp/opencode/r2wave/agent022_leas.txt`, not committed.)
- **FName const-init idiom confirmed again** (agent_011/013 anchor family):
  `0x141990f40` uses `movabs rdx,0x8000000000000000; lea rax,[str]; or rax,rdx`
  then `mov edx,len; call 0x141135e30` (note: `…e30`, sibling of the
  coordinator-cited `0x141135e50` — do not conflated; both exist, e30 takes
  len in edx per this site). TLS-guarded static-init shape:
  `gs:[0x58]` + slot `0xfa4`, guard dword `0x1494cd610`, lock `0x146e75e6c`.
- **TMap shape in this slice** (matches agents 011/017): buckets ptr
  `[obj+0x40]` with inline fallback `[obj+0x38]`, count `[obj+0x34]`, bucket
  mask `[obj+0x48]-1`, hash callee `0x1410d9d00`, entry strides 20 B
  (`0x14188ff40` family), 24 B (`0x14189c0a0`), 96 B (`0x14189c010`).
- **Module-init idiom** `0x14198ec10`: `0x14110d4e0` (module ptr) →
  `0x14110f140` (has-module?) → `0x1411285c0` FName register (agent_011
  anchor) → `0x14110eac0`; then CVar/flag probe `0x1410a9240`/`0x1410fe9f0`
  writing `[0x1494ce5a0]=1` for `SingleThreadedPhysics`.
- Negative reuse: no `[0x14937e3d0]` CVar singleton, no CPUID archetype, and
  no `0x141135e50` call observed in pd-verified rows of this slice — do not
  transplant those anchors here.

## Honest negatives / limits

- Rows are a **verified sample**, not a full census table: 28 of 1,602 merged
  functions pd-verified (plus aggregate census above). The remaining ~1,574
  are counted (`.pdata` begins) but not individually disassembled; their
  identities are **unverified**, not claimed.
- `0x141891150` (2,068 B) is listed in the table only as a census entry —
  I did not pd-quote its head; marked not-verified, do not treat the row as
  evidence-backed. (Included so the 28-row count is honest; drop if strict.)
- Large math kernels (`0x1418bd550`, `0x1418c4110`, `0x14193c530`,
  `0x141982fd0`, `0x141893980`) are characterised by prologue+first-35-insn
  shape only — no symbolic name is provable from that evidence; left unnamed.
- `TAT.hpp` grep for all Chaos/GeometryCore identifiers above returned zero
  hits: these are engine-internal symbols not exposed in the gameplay header
  dump. Any gameplay name claim for this slice would be fabricated.
- LEA string scan covers rip-rel `lea` with REX prefix only; `mov`-absolute
  or push-string refs (rare in MSVC x64) would be missed. 62 distinct
  printable strings found; non-printable/pointer-table `.rdata` refs
  (vtables at `0x1470fbc20`, `0x1470f6930`, `0x146fddec8`) resolve to data,
  not names.
- Slice-tail thunks `0x1419ab9c0/9f0/a20` (39 B ×3) verified; their callee
  `0x1419ab350` (1,636 B) head was not quoted — behaviour of the impl is
  unverified beyond the call edge.
