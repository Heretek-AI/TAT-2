# R2 WAVE — 100-agent manual RE of the shipping binary (2026-12-11)

Owner directive: quick function dump + 100 agents with narrow r2 scopes,
manually reverse-engineering, sharing knowledge via shards in this dir.
**Ghidra is NOT used** (second session owns that lane; read-only r2 only).

## Binary + coordinator dump

- Exe: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- 157 MiB, PE32+, base `0x140000000`; `.text` VA `[0x140001000, 0x146fa2000)` size `0x6fa1000`.
- Dump (coordinator, this session): `r2 -q -c 'aa;aflj'` → **848 seed entries**
  (entry + exports/imports thunks; `aa` is basic-only, so most real functions
  are NOT seeded — prologue hunting per slice is the work). `strings -a -t x`
  → 1,991,856 lines.
- Files: `aflj.json` + `sections.txt` + `SLICES.md` committed here;
  full `strings.txt` (28 MB) lives at `/tmp/opencode/r2wave/strings.txt`
  (grep it; do not copy into the repo). Soruce's independent inventory:
  sibling repo `TAT-Soruce/06_native_radare2/TAT-Win64-Shipping_r2_inventory.txt`.

## Agent rules (all 100)

1. **Read-only r2 only.** Never run Ghidra, never `aaa` (too slow on 117 MB
   `.text`), never open with `-w`. Start each batch:
   `r2 -q -e scr.color=0 -c 'aa; ...'` with `timeout` per invocation.
2. **Your slice row in `SLICES.md` is authoritative** for your VA range.
3. **Shared knowledge first:** read `docs/loop/cycle5/R2_ANCHORS.md`, this
   INDEX, `SLICES.md`, and grep existing `agent_*.md` shards for your
   anchors/strings before starting. Cite reused findings by agent id.
4. **Method:** aflj seeds ∩ slice → `af`+`pdf` (~40 insns). Then hunt
   prologues by linear `pd` scan (MSVC prologue — `push rbp; mov rbp,rsp`
   or `sub rsp,N` — after `ret`/`int3` padding, 16-byte aligned):
   `af`+`pdf` each candidate. `lea` refs: VA→file-offset via `sections.txt`,
   grep `/tmp/opencode/r2wave/strings.txt`. Candidate names: grep
   `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` — name only with evidence.
5. **Deliverable:** write `docs/loop/cycle5/r2wave/agent_NNN.md` (directly,
   no worktree): table `addr | size | evidence | strings | candidate name |
   confidence`, a "shared knowledge" section (anchors others can reuse),
   honest negatives. No fabricated names/addresses — a wrong claim fails the shard.
6. Return ≤10 lines: seeds covered, candidates added, best 3 anchors, shard path.

## Coordinator-verified shared knowledge (wave 1, spot-checked in r2)

- **`.pdata` census (primary boundary source):** 509,525 RUNTIME_FUNCTION
  records, **509,492 nonzero begins** (coordinator `struct` parse; section
  VA `0x149713000`, fileoff `0x936d200`, size `0x5d4c00`, 12-byte records
  begin/end/unwind). The 848 `aa` seeds are entry + imports/exports only.
  **Method update (supersedes rule 4 step 2):** enumerate `.pdata` begins in
  your slice, then `af`+`pdf`/`pd`-verify candidates. Raw prologue
  byte-scans alone produce thousands of mid-function false hits
  (agent_011: 2,755 in-slice) — supplements only, never the table source.
- **CVar registry cluster** (agents 011+012, independently corroborated):
  console-manager singleton `[0x14937e3d0]`, lazy-init `0x140fdae60`,
  post-register helper `0x140fa3100`; vcalls `+0x10` float / `+0x18` int /
  `+0x38` int-ref / `+0x40` bool; shared tail `0x146e75dac`. Dense stub run
  `0x140ce3920`… continues past agent_012 (3,057 CVar stubs aggregated).
- **CPUID feature-tier detectors** share one shape (`cpuid`×N + `xgetbv`,
  lazy cache global): `0x1404ffe80` (004), `0x14090d740` (008),
  `0x1405bdb10` (005; byte-identical clone `0x140688e50`).
- **UObjectGlobals registration cluster** at `0x14135d6e0` (017; literals
  `ProcessNewlyLoadedUObjects` / `UObjectBaseInit`); neighbor guard
  `0x141368d50`; travel-VM targets `0x141368d90/dc0` per R2_ANCHORS.
- **FName const-init callee** `0x141135e50` (`movabs rdx,0x8000…; or rax,rdx`
  pattern; 011) — same idiom family as R2_ANCHORS `0x141137140`.
- **String caveat:** `strings.txt` is UTF-8 only; many registration stubs
  reference UTF-16LE strings invisible there (012). r2 `pd` resolves wide
  `.rdata` lea targets inline — that output is the evidence.
- **`.pdata` chunk merging** (018): ~48% of raw begins in SlateCore slices
  are chained chunks (`prev.end == begin`, `0xcc` between) — merge before
  `af`, or counts inflate ~2× (4,034 begins → 2,058 functions in agent_018).
  **Correction (020):** blind merge over-merges abutting byte-twin clones
  (e.g. `0x14165bb20` read as 594 B vs true 80 B) — split on prev-byte
  `0xcc`/`0xc3` when a merged chunk would swallow a clone boundary.
- **CVar registrar vcall** (028): `[rax+0x98]` on singleton `[0x14937e3d0]`
  (vs getter vcalls `+0x10/+0x18` in 011) at `0x141fe7fd0`; slice-wide ×42.
- **Shader/renderer registration families** (030/031/033/034/036/039):
  166 B param-appenders via grow-callee `0x140fd5fa0` (×827+), 328 B
  shader-type statics, fn-quintet `0x141118070/e50/79e0/7c90/7d40`,
  TLS token `0xfa4` (`gs:[0x58]`), shared tail `0x146e75dac`.
- **Straddlers:** functions crossing slice boundaries get handed off by VA
  in the shard (003 → `0x140353f50` to agent_002, `0x140477800` tail to
  agent_004); owners table them, neighbors do not duplicate.
- **No gameplay (`TAT.hpp`) names** were provable in slices 004–019 so far:
  AVX/SIMD kernels, CPU helpers, libpng (`0x1415852f0`, 019), UE
  registration machinery. Gameplay-dense text likely sits higher; unnamed
  is the honest default.

## Waves

- Wave 1: agents 000–019 — **COMPLETE 20/20** merged + spot-verified.
- Wave 2: agents 020–039 — **COMPLETE 20/20** merged + spot-verified.
- Wave 3: agents 040–059 — **COMPLETE 20/20** merged + spot-verified.
- Wave 4: agents 060–079 — **COMPLETE 20/20** merged + spot-verified.
- Wave 5: agents 080–099 — **COMPLETE 20/20** merged + spot-verified.
  **Fleet complete: 100/100 shards.** Master merge: `LEDGER.md`.
- Coordinator merges shard tables into a master function ledger after each wave.
