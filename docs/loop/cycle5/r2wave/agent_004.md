# agent_004 — r2 wave shard (wave 1)

- Slice (authoritative, `SLICES.md`): **agent_004 `0x140478147`–`0x140595d99`** (all VAs in `.text`)
- Binary (read-only): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- aa-seeds in slice: **0 of 0** (verified against `aflj.json` `addr` field; `aa` basic mode seeded nothing here)
- Method: `timeout 120 r2 -q -e scr.color=0 -c 'aa; ...'` batches only (no `aaa`, no Ghidra, no `-w`).
  Because the slice had no seeds, function boundaries were taken from the `.pdata` unwind table
  (`.pdata` paddr `0x936d200`, vaddr `0x149713000`; 12-byte `{begin,end,unwind}` RVAs) and
  cross-checked with r2 `pd`/`af`+`pdf` on samples. Prologue scan: 16-byte-aligned bytes after
  `ret`/`int3` matching MSVC push/sub-rsp patterns (11 hits, all 11 also `.pdata` entries).

## Head / tail ownership (boundaries cut through functions)

| Range | Owner | Evidence |
|---|---|---|
| `0x140477800`–`0x14047b1c7` (crosses slice lo) | agent_003 (starts below this slice) | `.pdata` entry; slice head `0x140478147`–`0x14047b1d0` lies inside it — **not analyzed here** |
| `0x140594e30`–`0x140598af3` (crosses slice hi) | this slice starts it; end past hi | `.pdata` entry `0x140594e30`; next entry `0x140598b00` belongs to agent_005 |

## Function table

Sizes are `.pdata` `end-begin`. "pd-sampled" = prologue/body verified live with r2 `pd` (and
`af`+`pdf` where noted). All other rows: `.pdata` boundary only, identity unassigned.
No `lea` string references were observed in any sampled body; `.rdata` refs are float/permute
constants only (e.g. `0x147122f08`, `0x146fdc078`, `0x146fdc0d0`, `0x147094e30`, `0x146ff0f84`,
index tables `0x147122f20`–`0x1471233e0`). No candidate symbol names are claimed for the large
kernels — `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` contains no matching Chaos/geometry type
names to tie them to (only generic `FVector` fields), so none are invented.

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| 0x14047b1d0 | 15190 | `.pdata`; pd-sampled AVX kernel prologue (`push rbp/r15..r12/rsi/rdi/rbx; sub rsp,0x6d8; lea rbp,[rsp+0x80]; vmovaps xmm6-15; and rsp,-32`) | — | — (AVX float kernel, unassigned) | High boundary / none identity |
| 0x14047ed30 | 16005 | `.pdata` only | — | — | High boundary / none identity |
| 0x140482bc0 | 8569 | `.pdata`; pd-sampled AVX prologue (`sub rsp,0x498`), `vpcmpgtd`/`vmovmskps` (`cmp al,0xff`) early-out | — | — | High boundary / none identity |
| 0x140484d40 | 9097 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404870d0 | 8827 | `.pdata`; `af`+`pdf` verified: vectorizable int/float kernel, `vpgatherdd`/`vmaskmovps`, stack args `arg_520h..560h`, array-bound `and esi,0xfffffff8` idiom | — | — | High boundary / none identity |
| 0x140489350 | 10253 | `.pdata` only | — | — | High boundary / none identity |
| 0x14048bb60 | 14176 | `.pdata` only | — | — | High boundary / none identity |
| 0x14048f2c0 | 14791 | `.pdata`; `af`+`pdf` verified AVX kernel (`sub rsp,0x858`), `vgatherdps`/`vfmadd231ps`/`vblendvps`, 13+ args incl. 6 stack floats + count → 8-wide loop | — | — | High boundary / none identity |
| 0x140492c90 | 15190 | `.pdata`; size identical to 0x14047b1d0 (template-instantiation sibling) | — | — | High boundary / none identity |
| 0x1404967f0 | 16005 | `.pdata`; size identical to 0x14047ed30 | — | — | High boundary / none identity |
| 0x14049a680 | 11538 | `.pdata`; prologue-scan hit (`push rbp;r15;r14;...`) | — | — | High boundary / none identity |
| 0x14049d3a0 | 12177 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404a0340 | 12018 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404a3240 | 12622 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404a6390 | 20843 | `.pdata`; pd-sampled AVX prologue (`sub rsp,0x698`, xmm6-15 saves, `and rsp,-32`) | — | — | High boundary / none identity |
| 0x1404ab500 | 21293 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404b0830 | 21668 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404b5ce0 | 21984 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404bb2c0 | 11538 | `.pdata`; prologue-scan hit; size repeats 0x14049a680 block | — | — | High boundary / none identity |
| 0x1404bdfe0 | 12177 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404c0f80 | 12018 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404c3e80 | 12622 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404c6fd0 | 20843 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404cc140 | 21293 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404d1470 | 21668 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404d6920 | 21984 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404dbf00 | 6220 | `.pdata`; pd-sampled SSE-style prologue (`push r15..r12/rsi/rdi/rbp/rbx; sub rsp,0x158; movaps xmm6-15` — no `lea rbp`/`and rsp`), stack floats `0x1c0..0x1f8`, count `lea/[+3]` idiom | — | — | High boundary / none identity |
| 0x1404dd750 | 7686 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404df560 | 7209 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404e1190 | 8711 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404e33a0 | 9792 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404e59e0 | 10719 | `.pdata`; prologue-scan hit (`push r15..`) | — | — | High boundary / none identity |
| 0x1404e83c0 | 11042 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404eaef0 | 12240 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404edec0 | 6220 | `.pdata`; size repeats 0x1404dbf00 | — | — | High boundary / none identity |
| 0x1404ef710 | 7686 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404f1520 | 7209 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404f3150 | 8711 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404f5360 | 9792 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404f79a0 | 10719 | `.pdata`; prologue-scan hit | — | — | High boundary / none identity |
| 0x1404fa380 | 11042 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404fceb0 | 12240 | `.pdata` only | — | — | High boundary / none identity |
| 0x1404ffe80 | 407 | `.pdata`; pd-verified: `cpuid` leaf 1 + leaf 7 (sub-leaves 0/1) + subsequent leaf, `xgetbv`, AVX/OSXSAVE bit tests (`test r8d,0x8000000`, `and eax,0x10020`, `test al,0xe6`), feature-mask shuffle (`pand [0x147122e70]`) | — | CPU feature detection (returns feature level) — descriptive only, not a symbol name | High (behavior) |
| 0x140500020 | 34 | `.pdata`; pd-verified: `cmp dword [0x149189ebc],-1; je call 0x1404ffe80; mov [0x149189ebc],eax; ret` | — | Lazy-init wrapper caching CPU feature level in `dword [0x149189ebc]` (init `-1`) — descriptive only | High (behavior) |
| 0x140500050 | 560 | `.pdata`; pd-verified dispatcher: saves rcx/rdx/r8/r9 + xmm6-11 + 6 stack floats, `call 0x140500020`, `cmp eax,7 / jl`, `cmp eax,4 / jl`, forwards to `0x1404604e0` (agent_003 range) | — | Feature-level dispatch stub (level ≥7 path) — identity unknown | High dispatch / none identity |
| 0x140500280 | 1145 | `.pdata`; pd-verified same pattern: `m` `call 0x140500020`, `cmp eax,7`, forwards stack struct (11 qwords + 5 bytes + float) to `0x140465960` (agent_003 range) | — | Feature-level dispatch stub — identity unknown | High dispatch / none identity |
| 0x140500700 | 616 | `.pdata`; pd-verified same pattern (`call 0x140500020`, `cmp eax,7`) | — | Feature-level dispatch stub — identity unknown | High dispatch / none identity |
| 0x140500970 | 1187 | `.pdata`; pd-verified same pattern | — | Feature-level dispatch stub — identity unknown | High dispatch / none identity |
| 0x140500e20 | 522 | `.pdata`; pd-verified prologue + stack-float save pattern (same family) | — | Feature-level dispatch stub (provisional) — identity unknown | Medium dispatch / none identity |
| 0x140501030 | 584 | `.pdata`; pd-verified same pattern (`call 0x140500020`, `cmp eax,7`) | — | Feature-level dispatch stub — identity unknown | High dispatch / none identity |
| 0x140501280 | 1073 | `.pdata`; pd-verified same pattern | — | Feature-level dispatch stub — identity unknown | High dispatch / none identity |
| 0x1405016c0 | 1134 | `.pdata`; pd-verified same pattern | — | Feature-level dispatch stub — identity unknown | High dispatch / none identity |
| 0x140501b30 | 8823 | `.pdata`; prologue-scan hit | — | — (large kernel resumes) | High boundary / none identity |
| 0x140503db0 | 10875 | `.pdata` only | — | — | High boundary / none identity |
| 0x140506830 | 10044 | `.pdata` only | — | — | High boundary / none identity |
| 0x140508f70 | 9810 | `.pdata` only | — | — | High boundary / none identity |
| 0x14050b5d0 | 11750 | `.pdata` only | — | — | High boundary / none identity |
| 0x14050e3c0 | 10903 | `.pdata` only | — | — | High boundary / none identity |
| 0x140510e60 | 8823 | `.pdata`; size repeats 0x140501b30 | — | — | High boundary / none identity |
| 0x1405130e0 | 10875 | `.pdata` only | — | — | High boundary / none identity |
| 0x140515b60 | 10044 | `.pdata` only | — | — | High boundary / none identity |
| 0x1405182a0 | 9810 | `.pdata` only | — | — | High boundary / none identity |
| 0x14051a900 | 11750 | `.pdata` only | — | — | High boundary / none identity |
| 0x14051d6f0 | 10903 | `.pdata` only | — | — | High boundary / none identity |
| 0x140520190 | 14686 | `.pdata`; pd-sampled AVX prologue (`sub rsp,0xfb8; lea rbp,[rsp+0x80]; vmovaps xmm6-15; and rsp,-32`) | — | — | High boundary / none identity |
| 0x140523af0 | 17034 | `.pdata` only | — | — | High boundary / none identity |
| 0x140527d80 | 16138 | `.pdata` only | — | — | High boundary / none identity |
| 0x14052bc90 | 15521 | `.pdata` only | — | — | High boundary / none identity |
| 0x14052f940 | 18193 | `.pdata` only | — | — | High boundary / none identity |
| 0x140534060 | 17029 | `.pdata` only | — | — | High boundary / none identity |
| 0x1405382f0 | 14686 | `.pdata`; size repeats 0x140520190 | — | — | High boundary / none identity |
| 0x14053bc50 | 17034 | `.pdata` only | — | — | High boundary / none identity |
| 0x14053fee0 | 16138 | `.pdata` only | — | — | High boundary / none identity |
| 0x140543df0 | 15521 | `.pdata` only | — | — | High boundary / none identity |
| 0x140547aa0 | 18193 | `.pdata` only | — | — | High boundary / none identity |
| 0x14054c1c0 | 17029 | `.pdata` only | — | — | High boundary / none identity |
| 0x140550450 | 17521 | `.pdata`; pd-sampled AVX prologue (`sub rsp,0xd98; lea rbp,[rsp+0x80]; vmovaps xmm6-15; and rsp,-32`) | — | — | High boundary / none identity |
| 0x1405548d0 | 22218 | `.pdata` only | — | — | High boundary / none identity |
| 0x140559fa0 | 21435 | `.pdata` only | — | — | High boundary / none identity |
| 0x14055f360 | 18322 | `.pdata` only | — | — | High boundary / none identity |
| 0x140563b00 | 23189 | `.pdata` only (largest in slice) | — | — | High boundary / none identity |
| 0x1405695a0 | 22718 | `.pdata` only | — | — | High boundary / none identity |
| 0x14056ee60 | 17521 | `.pdata`; size repeats 0x140550450 | — | — | High boundary / none identity |
| 0x1405732e0 | 22218 | `.pdata` only | — | — | High boundary / none identity |
| 0x1405789b0 | 21435 | `.pdata` only | — | — | High boundary / none identity |
| 0x14057dd70 | 18322 | `.pdata` only | — | — | High boundary / none identity |
| 0x140582510 | 23189 | `.pdata` only | — | — | High boundary / none identity |
| 0x140587fb0 | 22718 | `.pdata` only | — | — | High boundary / none identity |
| 0x14058d870 | 13778 | `.pdata`; prologue-scan hit (`push r15..`) | — | — | High boundary / none identity |
| 0x140590e50 | 16351 | `.pdata` only | — | — | High boundary / none identity |
| 0x140594e30 | 15555 | `.pdata`; pd-sampled SSE-style prologue (`push r15..r12/rsi/rdi/rbp/rbx; sub rsp,0x5d8; movaps xmm6-15`, no `lea rbp`/`and rsp`) | — | — | High boundary / none identity |

Total: 91 `.pdata` entries fully starting in-slice (+1 crossing head entry owned by agent_003).
Inter-entry padding gaps are 3–14 bytes (`int3`/`nop`) in all 82 consecutive cases.

## Shared knowledge (for other agents)

1. **This slice is a vectorized-math region, not game logic.** ~80 of 91 functions are huge
   (6–23 KB) AVX2/SSE float+int kernels: count-arg + 5–7 stack floats, 8-wide `vgatherdps`/
   `vfmadd231ps`/`vblendvps` loops, permute-index tables in `.rdata` `0x147122f20`–`0x1471233e0`.
   Size sequences repeat verbatim (`15190,16005`; `11538,12177,12018,12622,20843,21293,21668,21984`;
   `6220,7686,7209,8711,9792,10719,11042,12240`; `8823,10875,10044,9810,11750,10903`;
   `14686,17034,16138,15521,18193,17029`; `17521,22218,21435,18322,23189,22718`) — same templated
   kernel instantiated for several element/record types. Do not expect strings or UE names here.
2. **Reusable CPU-feature gate:** global `dword [0x149189ebc]` (init `-1`) ← `0x1404ffe80`
   (`cpuid`/`xgetbv` detector) via lazy wrapper `0x140500020`. Dispatch stubs test
   `cmp eax,7` then `cmp eax,4` (`jl`) and forward to kernels below the slice
   (`0x1404604e0`, `0x140465960` — agent_003's range). Search other slices for the same
   `[0x149189ebc]` + `cmp eax,7` pattern to find sibling dispatch clusters.
3. **Prologue signatures in this region:** AVX kernels = `push rbp/r15/r14/r13/r12/rsi/rdi/rbx`
   (rbp first or last depending on run) + `sub rsp,N` + `lea rbp,[rsp+0x80]` + `vmovaps xmm6..15`
   saves + `and rsp,-32`. SSE-family kernels (e.g. `0x1404dbf00`, `0x140594e30`) skip the
   `lea rbp`/`and rsp` and use `movaps` saves. Alignment is 16 bytes for every `.pdata` entry.
4. **r2 reloc mislabel warning:** with relocs unapplied, r2 annotates `cmp eax,7` /
   `cmp eax,4` as `; reloc.WS2_32.dll_getsockopt` / `; reloc.WS2_32.dll_connect`. These are
   artifacts of coincidental immediate values — ignore them; the compared value is the CPU
   feature level from `[0x149189ebc]`.
5. **`.pdata` is a reliable full function map** at least in this region: all 11 prologue-scan
   hits landed exactly on `.pdata` entries, and entry ends tile the slice with only 3–14 B
   padding. Agents in seedless slices can enumerate boundaries from `.pdata` directly instead
   of linear `pd` scans (faster, complete).

## Honest negatives

- 0 aa-seeds in slice (0/0 covered via `af` seeds); all coverage above is prologue/`.pdata` driven.
- No string literals or `lea` string xrefs found in any sampled body; only numeric `.rdata`
  constants and the `.data` gate global. `/tmp/opencode/r2wave/strings.txt` therefore yielded
  no anchors for this slice.
- No candidate names assigned to the ~80 large kernels: no string evidence, and `TAT.hpp`
  has no Chaos/geometry-cluster types to match (checked `Chaos|Geometry|Field|DynamicMesh|Sweep`).
- The crossing head function `0x140477800`–`0x14047b1c7` was intentionally not analyzed
  (agent_003's slice). Bodies of non-sampled `.pdata` entries were not disassembled; only
  boundaries/sizes are claimed for them.
- `af`+`pdf` was run on `0x1404870d0` and `0x14048f2c0` (full-body output confirms the kernel
  characterization); other sampled entries were verified with bounded `pd` prologue reads.
