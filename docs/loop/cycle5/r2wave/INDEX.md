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

## Waves

- Wave 1: agents 000–019 — launched 2026-12-11 (coordinator).
- Waves 2–5: agents 020–099 — launch as wave-1 returns verify.
- Coordinator merges shard tables into a master function ledger after each wave.
