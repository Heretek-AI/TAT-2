# agent_044 — slice 0x14311ee14–0x14323ca66 (wave 3)

Exe: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
Method: `.pdata` census (VA `0x149713000`, fileoff `0x936d200`, 12-byte records),
chained-chunk merge split on prev-byte `0xcc`/`0xc3`; `r2 af`+`pd` verification
(read-only, `timeout 120 r2 -q -e scr.color=0`). No Ghidra, no `aaa`.

## Census

- `.pdata` begins in slice: **7,471** → **4,702 merged functions** (sum of merged
  sizes 1,115,385 B of the 1,191,594 B slice; rest is `0xcc` padding).
- Size histogram (merged): ≤32 B ×187, 33–80 ×1,607, 81–200 ×1,308,
  201–500 ×1,091, 501–2000 ×472, >2000 ×37.
- Dominant size: **47 B ×881** (lazy registration getters, below). Next:
  55 B ×108, 174 B ×85, 53 B ×60, 34 B ×48.
- aflj seeds in slice: **0** (checked `aflj.json` ∩ slice).
- Straddler in (prev agent's row, not tabled here): `0x14311e8ba`–`0x14311ee57`;
  first in-slice begin `0x14311ee57` is its chunk 2 (5-chunk merged run, agent_043 owns).
- Straddler out: `0x14323ca20`–`0x14323cbdb` begins in slice (tabled below);
  tail past `0x14323ca66` belongs to the next slice's owner to confirm, not re-table.

## Rows

| addr | size | evidence | strings | candidate | confidence |
|---|---|---|---|---|---|
| 0x14311f0c0 | 47 | `pd`: lazy getter, global `[0x1495d0b00]`, desc `0x1491be1f0`, `call 0x1413505e0` | `EWidgetDesignFlags` (desc +0x10/+0x18) | enum lazy-registration getter | high (name+family) |
| 0x14311f0f0 | 47 | same shape, global `[0x1495d06f8]`, desc `0x1491bbb10`, `call 0x141350d60` | `RichImageRow` | struct lazy-registration getter | high |
| 0x14311f120 | 47 | same shape, desc `0x1491bb5d0`, `call 0x141350d60` | `RichTextStyleRow` | struct lazy-registration getter | high |
| 0x14311f150 | 47 | byte-pattern identical (867-function scan), `call 0x141350d60` | `WidgetComponentInstanceData` | struct lazy-registration getter | high family / med-high name |
| 0x143131010 | 47 | `pd`: global `[0x1495d2970]`, desc `0x1491c22e0`, `call 0x1413508e0` | `QueueStopAnimation` | function lazy-registration getter | high |
| 0x143131040 | 47 | `pd`: global `[0x1495d2280]`, desc in `.rdata` `0x147602250`, `call 0x141350320` | — (name in rdata desc struct, not extracted) | rdata-descriptor lazy getter | high family / name unresolved |
| 0x143132a90 | 47 | byte-pattern scan, `call 0x1413508e0` | `SendKeyChar` | function lazy-registration getter | high family |
| 0x143134d00 | 47 | byte-pattern scan, `call 0x1413508e0` | `OnPaint` | function lazy-registration getter | high family |
| 0x143168760 | 47 | byte-pattern scan, `call 0x1413508e0` | `GetVerticalFieldOfView` | function lazy-registration getter | high family |
| 0x1431a4010 | 47 | byte-pattern scan, `call 0x1413508e0` | `IsPlaying` | function lazy-registration getter | high family |
| 0x1431cbcc0 | 47 | `pd`: global `[0x1495d4d20]`, desc `0x1491c7170`, `call 0x1413508e0` | `HasAllTags` | function lazy-registration getter | high |
| 0x1431e8ca0 | 47 | byte-pattern scan, `call 0x1413508e0` | `WriteImageToDisk` | function lazy-registration getter | high family |
| 0x14320e4c0 | 47 | byte-pattern scan, `call 0x1413508e0` | `SetMediaOptions` | function lazy-registration getter | high family |
| 0x14323b740 | 47 | `pd`: global `[0x1495d6168]`, rdata desc `0x147656aa8`, `call 0x141350bd0` | `/Script/MRMesh` | package/class lazy getter (MRMesh module) | high |
| 0x14323b8c0 | 47 | byte-pattern scan (last 47-B in slice), `call 0x1413508e0` | `ForceNavMeshUpdate` | function lazy-registration getter | high family |
| 0x14311f190 | 435 | `pd`: VM-exec head `call 0x141324350`; `[rbx+0x20]` test → `0x141368d90`/`0x141368dc0` walks; `[rdi+0x170]/[rdi+0x178]` gates | — | UE VM exec thunk (native UFunction) | high family |
| 0x14311f600 | 492 (3 chunks) | `pd`: identical VM head (`0x141324350`, d90/dc0 walks); later vcall `[rax+0x2e8]` | — | UE VM exec thunk | high family |
| 0x143121420 | 131 | `pd`: `[rdx+0x20]` bump preamble; loop over array `[rcx+0xa98]`/`[rcx+0xaa0]`, elem vcall `[rax+0x50]` on `[rcx+0xb40]+0x4e8` | — | UE VM exec thunk (array-iterate body) | med-high family |
| 0x143127e10 | 174 | `pd`: VM head variant `call 0x1413246c0`, d90/dc0 walks; tail vcall `[rax+0x398]` | — | UE VM exec thunk | high family |
| 0x143128cb0 | 55 | `pd`: `[rdx+0x20]` bump, vcall `[rax+0x2f0]`, tail-`jmp 0x143114b60` (below slice — shared tail owned by prior slice) | — | UE VM exec thunk (tail-call form) | med-high family |
| 0x143165000 | 174 | `pd`: VM head `call 0x141324350`, d90/dc0 walks | — | UE VM exec thunk | high family |
| 0x143225030 | 201 | `pd`: VM head variant `call 0x141323c70`, d90/dc0 walks | — | UE VM exec thunk | high family |
| 0x143144dd0 | 606 | `pd 22`: no VM head; saves rcx/rdx, zero-inits 6 stack slots | — | unnamed helper | low |
| 0x1431848d0 | 598 (3 chunks) | `pd`: `EnterCriticalSection` on `[0x1495d3cb8]`; hash probe `(count-1)&h` into dword table at `0x1491c5908`, `-1` empty sentinel | — | locked hash-table lookup helper | med family / unnamed |
| 0x1431a4b60 | 329 (3 chunks) | `pd`: pointer-stride loop `add rsi,0x60`, byte-at-fields 0/1/2 copy | — | 0x60-stride struct-array copy helper | med shape / unnamed |
| 0x1431c4de0 | 359 | `pd`: `EnterCriticalSection` on `[rcx+0x10]`; bulk field copies `[rdi+0x158..]`→`[rdi+0x38..]` | — | locked state-copy helper | low |
| 0x1431e4f70 | 300 (3 chunks) | `pd`: `rand()` (`api_ms_win_crt_utility_l1_1_0.dll_rand`) `& 0x7fff` → float × `[0x147000cf8]` vs `[0x1495d4ed8]` | — | probability-gate helper | med shape / unnamed |
| 0x143204fe0 | 151 | `pd`: `lock inc dword [rbx+8]` on `[rcx+0x268]`; vcall `[rax+0x48]` | — | refcount/touch helper | low |
| 0x143216160 | 8100 | `pd 35`: frame `sub rsp,0x3a8`, cookie `[0x149345ec0]`, const `1.0f` `[0x146fdc0d0]`, early `call 0x14321a050` | — | unnamed largest function in slice | low |
| 0x14318aba0 | 5496 (5 chunks) | `pd 35`: frame `sub rsp,0x598`, cookie `[0x149345ec0]`, `call 0x14347b200`, reads mask `[rax+0x36c]` via `[rdi+0x10]` vtable | — | unnamed large function | low |
| 0x14323ca20 | 443 (straddles hi) | `pd`: ctor-like — `call 0x1435f5d00` (base), vtable `0x147656ad8` → `[rdi]`, `[rdi+0x240]=0x101`, `3.0f` `[rdi+0x278]`, then `call 0x14512d210`/`0x14323c0a0` | — (vtable in MRMesh rdata cluster by VA) | ctor-like initializer, MRMesh-adjacent | med shape / low MRMesh tag |

## Shared knowledge (reusable anchors)

- **47-B lazy registration getter family (×881 in slice, 867 pattern-matched):**
  `sub rsp,0x28; mov rax,[global]; test; jne ret; lea rdx,[desc]; lea rcx,[global]; call <reg>; mov rax,[global]; ret`.
  Callee splits the kind (byte-scan census over 867): `0x1413508e0` ×643 (`.data`
  descriptor, name = UFunction name e.g. `HasAllTags`, `IsPlaying`),
  `0x141350320` ×100 (descriptor in `.rdata`, first qword is a code pointer),
  `0x141350d60` ×61 (`.data` descriptor, struct names e.g. `RichImageRow`),
  `0x1413505e0` ×40 (enum names e.g. `EWidgetDesignFlags`),
  `0x141350bd0` ×9 (package paths e.g. `/Script/MRMesh`).
  Name recovery: descriptor qword scan (+0x10/+0x18) for a pointer into `.rdata`
  holding printable ASCII resolved 806/867; the `0x141350320` group's names live
  deeper in the rdata descriptor struct (unresolved). Callee `0x1413508e0` head
  verified: 0x6c0 frame, cookie `[0x149345ec0]`, calls descriptor `[rdx]`/`[rdx+8]` fnptrs.
- **UE VM exec-thunk heads (3 variants, all in slice):** `call 0x141324350`,
  `call 0x1413246c0`, `call 0x141323c70`, each followed by the `[ctx+0x20]` null-test
  branching to property walks `0x141368d90` (fast) / `0x141368dc0` (via `[rcx+0x88]+0x18`),
  then the `[ctx+0x20] += (ctx+0x20 != 0)` instruction-pointer bump. Matches the
  INDEX travel-VM anchor family (`0x141368d90/dc0`, cf. `0x14501d6b0`). Sizes vary
  widely (55–606 B sampled); the 55-B form tail-jmps to a shared body below the slice.
- **Module clusters inside the slice** (from resolved 47-B names, by address):
  UMG/Slate text+widget types at the low end (`EWidgetDesignFlags`,
  `RichImageRow`, `QueueStopAnimation`, `SendKeyChar`, `OnPaint`),
  camera (`GetVerticalFieldOfView`) and media (`IsPlaying`, `SetMediaOptions`)
  mid-slice, gameplay-tags (`HasAllTags`) at `0x1431cxxxx`, image-write
  (`WriteImageToDisk`), and MRMesh (`/Script/MRMesh`, `ForceNavMeshUpdate`,
  `StartReconstruction`/`PauseReconstruction`) at the high tail `0x14323bxxx`.
  These generated-code blocks sit between the named modules' hand-written code.
- Cookie global `[0x149345ec0]` seen in the two large unnamed functions
  (`0x143216160`, `0x14318aba0`) — same global as the registration callees above.

## Honest negatives

- No aflj seeds in slice; nothing to cover there.
- No CVar-registry singleton (`[0x14937e3d0]`), CPUID-detector, or FName-ctor
  (`0x141135e50`) shapes observed in any sampled row — this slice is generated
  reflection/exec code plus assorted engine helpers, not those families.
- Only 31 of 4,702 merged functions tabled (rest are same-family clones or
  unsampled); exec-thunk identity per function (which UFunction) is **not**
  proven for any row — family-level naming only, except 47-B rows whose
  descriptor name string is the evidence.
- `0x141350320`-group (×100) names unresolved; 14 of 881 47-B functions did not
  match the `lea rdx` byte pattern (variant encodings, not inspected further).
- Large functions `0x143216160`/`0x14318aba0` and the `0x143144dd0` helper are
  unnamed — first-35-insn windows only.
