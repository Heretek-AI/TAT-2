# agent_005 — r2wave shard (wave 1)

- Slice (authoritative, SLICES.md): `0x140595d99 – 0x1406b39eb` (.text), size `0x11dc52` (1,170,514 B)
- Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- aa-seeds in slice (aflj.json): **0** (independently re-verified by offset filter)
- Method: `.pdata` RUNTIME_FUNCTION enumeration (146 functions in slice; all 16B-aligned begins)
  + r2 `af`/`pdf` verification batches, E8 caller scan, RIP-relative string scan.
  Scanner validated against control slice `0x140e84028–0x140fa1c7a` (44,323 RIP-rel,
  1,347 exact-string hits) — so the zero-string result below is a property of this
  slice, not a scanner bug.

## Headline findings

1. **146 functions** (`.pdata`-authoritative), sizes 0x22–0x49f4 (median 0x1ff7 — this is
   bulk/vectorized code, not small gameplay functions). Coverage: 1,169,011 / 1,170,514
   slice bytes (99.87%); gaps are ≤15 B int3/nop alignment padding only.
2. **Zero `.rdata` string references** from any function in the slice — across REX LEA/MOV,
   non-REX, `0F`-prefixed (233 RIP-rel const loads, all SSE constants), and imm64 forms.
   Also zero 8-byte-aligned `.rdata`/`.data` pointers into the slice, zero raw qword
   pointers to the first sampled begins. No string-based naming is possible here.
3. The region is an **SSE/vector math kernel zone** (packed `mulps/addps/movaps`,
   8× `push` + `sub rsp,0x558` prologues at the large functions) plus a **duplicated
   pair of CPUID feature-detection helpers** with lazy-init guard wrappers.
4. **111 inbound E8 call sites** from 42 distinct caller functions → 78 distinct
   in-slice targets get called from elsewhere. Most callers are themselves in-slice;
   notable external callers at `0x141cbff4e, 0x141cc0f3a, 0x141ce11ee, 0x141ce1388`
   (→ `0x1405bef60`, agent_018/019 territory — cross-check with those shards).

## Function table (selected: named-by-evidence or high-interest)

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x1405bdb10 | 0x197 | `cpuid`×3 (leaf1 ecx/edx→r8/r9 saved, leaf7 sub0, leaf7 sub1→r11), `xgetbv`, bitmask progression `test r8d,0x8000000` → returns 0..5 tier via `mov eax,5; sub eax,ecx` / `mov eax,2; sbb eax,0` | none | CPU feature-tier detector (UE PlatformMisc-style `FPlatformMisc::GetCPUFeatures`-family helper) | high (behavior) / low (exact name — no header match) |
| 0x1405bdcb0 | 0x22 | lazy guard `cmp dword [0x149189ec4-4=0x149189ec0],-1; je→ call 0x1405bdb10; mov [..],eax` (r2 pdf verified) | none | cached-init wrapper for 0x1405bdb10 | high |
| 0x140688e50 | 0x22+ | byte-identical prologue + CPUID sequence to 0x1405bdb10 (same registers/masks, verified by r2 pdf) — **duplicate copy** (different TU/linker clone) | none | same CPU feature-tier detector, second copy | high |
| 0x140688ff0 | 0x22 | lazy guard on `[0x149189ec4]`, calls 0x140688e50; called from **12 sites** (`0x140689069…0x14068a970`) | none | cached-init wrapper for 0x140688e50 | high |
| 0x140598b00 | 0x3f84 | r2 pdf: 8 pushes + `sub rsp,0x558`, spills xmm6–xmm15, 27 args (`args rcx,rdx,r8,r9,sp[0..0xc0]`), `movss xmm0,[arg_5e8h]`, `lea r10d,[r9+3]/(align-up-4 idiom` | none | large vectorized math kernel (unidentified) | high (kind) / none (name) |
| 0x1405a59c0 | 0x35d2 | r2 pdf: same prologue family (`sub rsp,0x508`, xmm6–15 spill), `movss xmm0,[rsp+0x598]`, align-up-4 `and eax,0xfffffffc` | none | large vectorized math kernel (unidentified) | high (kind) / none (name) |
| 0x1405bef60 | 0x2e3 | r2 pdf: calls guard 0x1405bdcb0 then `cmp eax,7; jl` — consumes cached CPU tier ≥7 gate; many stack args incl. 2 floats (`movss xmm7,[arg_180h]`, `movss xmm6,[arg_168h]`) | none | SIMD math routine gated on CPU tier | medium |
| 0x1405bdce0 | 0x1cb | r2 pdf (head): 8-push prologue, `sub rsp,0x88` — start of the small-function cluster following the two 0x3f84/0x49f4 giants | none | unidentified (small-math cluster head) | high (pdata) / none (name) |

All other 138 in-slice functions: `.pdata` begins/ends recorded in
`/tmp/opencode/r2wave/agent005_pdata.json` (machine-readable; coordinator may merge).
None carries a string ref, vtable slot, or export — no naming evidence exists in-slice.

## External call profile (outgoing E8, whole slice)

- 82 external E8 edges, 74 internal edges. **No external target is called more than
  once** from this slice (top-15 external targets each count=1, spread
  `0x14051xxxx–0x14058xxxx`, i.e. agent_004's slice). Interpretation: the math kernels
  are leaf-ish compute; their few calls are one-off helpers in the preceding region.
  (Direction note: these are callees *of* agent_005 code living in agent_004's range.)

## Inbound call profile (shared knowledge for other agents)

- Most-called in-slice targets: `0x140688ff0`×12 (CPUID guard — see above),
  `0x1405bdcb0`×6 (its twin), `0x1405bef60`×4, `0x1405bdce0`×4, `0x14068a560`×3.
- External (non-slice) caller functions (42 total) include the small-math cluster
  `0x1405bdeb0, 0x1405be1a0, 0x1405be960…0x1405bf250` (sibling functions around the
  CPUID pair — likely one TU of SIMD helpers in `0x1405bdb10–0x1405bfxxx`), the
  `0x140688xxx–0x14068axxx` cluster around the second CPUID copy, and callers at
  `0x140760470…0x140760fc0`+ and up to `0x141d09db7`.
- Slice-start mid-function: bytes at `0x140595d99` are **mid-instruction of a function
  that began before the slice** (packed SSE body: `mulps/addps` on xmm2/xmm0/xmm1…).
  The first in-slice `.pdata` begin is `0x140598b00`; the straddling function's owner
  is agent_004.

## Shared knowledge / reusable anchors

- **CPUID feature-tier detector pair**: `0x1405bdb10` (guard `0x1405bdcb0`, cache
  dword `[0x149189ec4-0x4]` i.e. VA `0x149189ec0`) and byte-identical clone
  `0x140688e50` (guard `0x140688ff0`, cache `[0x149189ec4]`). Both: CPUID leaf1
  (ecx→r8, edx→r9), leaf7.0, leaf7.1 (→r11), `xgetbv`, then AVX-tier ladder returning
  small ints (0–5 path at `0x1405bdc43`). Consumers gate SIMD paths with
  `cmp cached,7; jl skip` (seen at `0x1405befcc` in 0x1405bef60). Clone pairs like
  this recur elsewhere in UE5 shipping binaries (per-module static copies) — other
  agents: grep your slice for `0fa2` (cpuid) to find siblings.
- **Guard idiom**: `sub rsp,0x28; cmp dword [rip+…],-1; je call; mov [rip+…],eax` —
  0x22-byte lazy singletons. `0x140688ff0` is the slice's most-called function (12 sites).
- **This VA band is string-free**: any string xref hunt should skip `0x14059xxxx–0x1406bxxxx`
  (control-verified). The nearest string-rich code is ≥1 slice away.
- **Preceding-region callees**: agent_004 (`0x140478147–0x140595d99`) owns the targets
  of this slice's 82 external calls — all single-use, names not recoverable from here.

## Honest negatives

- No candidate names assigned beyond behavioural descriptions: `TAT.hpp` grep for
  CPU-feature/CPUID/vector-quat-transform helpers returned no matching symbol
  (`FVector`/`FQuat`/`FTransform` are engine types, not this dump's game code);
  strings found = none. Naming the big kernels would be fabrication — left `unidentified`.
- False-positive note: naive byte-scan reported bogus callees `0x1b06b41a7`,
  `0x146e8296a` for `0x1405bdb10` — those are `e8` bytes inside immediates
  (`mov eax,0x…e8…`), not calls. r2 pdf is authoritative; the shard only claims
  r2-verified edges.
- Prologue-hunt method note: MSVC `push rbp;mov rbp,rsp` pattern does **not** occur
  in this slice (optimized release code uses push-register+sized-frame prologues);
  `.pdata` enumeration was used instead and every begin spot-checked with r2 `af`.
- Not verified: semantics of the two giant kernels (would need deep symbolic work
  beyond this wave's scope) and the identity of external callers beyond `0x1405bef60`'s
  four sites.
