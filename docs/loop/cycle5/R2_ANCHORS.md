# CYCLE 5 — coordinator r2 verification (2026-12-11)

Exe: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (156.6 MiB), ImageBase 0x140000000.
r2 6.2.6. Sections: `.text` paddr 0x600 vaddr 0x140001000 size 0x6fa1000; `.rdata` paddr 0x6fa1400 vaddr 0x146fa2000 size 0x21d0000.

## Confirmed live this session (`r2 -qc 'pd …'`, output matched Ghidra Q1/Q2)

- `0x14501d6b0` travel VM exec stub: prologue `mov [rsp+8],rbx; push rdi; sub rsp,0x30; xor edi,edi; mov rbx,rdx`, then `call 0x141324350`, `[rbx+0x20]` null-check branch to `0x141368dc0`/`0x141368d90` property walks — consistent with Ghidra `FUN_14501d6b0` ending in `FUN_145018490`.
- `0x141137140` FName ctor: `[rcx]` sign test (`js 0x14113717b`), fast path copies `{index@+8 → out+4}`, slow path mask `0x7fffffffffffffff`, `cmp byte [rdi+0xc],0` — matches descriptor `{TCHAR*@0, len@8, wide@0xC}` (Q1).
- `0x141137a60` pool store internals: SRWLOCK bucket walk prologue as decompiled in Q1.

## String anchors (`strings -a -t x`, file offset → .rdata VA → 8-byte pointer hits in file)

| String | file off | VA | ptr hits (file off) |
|---|---|---|---|
| `GetRandomLootItem` | 0x81bec68 | 0x1481bf868 | 0x81aae28, 0x81cb700, 0x92ba9c0 |
| `SpeedOfSoundSq` | 0x7d329a0 | 0x147d335a0 | 0x7d32848, 0x80afaa8 |
| `ReportNoiseEventWithLoudness` | 0x80af428 | 0x1480b0028 | 0x80afbd8, 0x80cbf48, 0x92a2f90 |
| `ServerInitiateTravelToWorld` | 0x815c568 | 0x14815d168 | 0x815c6b0, 0x8174ad8, 0x92b24a0 |

`ProcessEvent` / `FTUE_P` / `Mission.Tutorial` NOT found as plain strings (expected: FName-pool / soft-path data, not literals).

## Honest negatives

- `r2 axt @ <VA>` and `r2 /r <VA>` returned EMPTY for all three .rdata VAs on this image (relocs not applied changes little). Code xrefs to these strings are therefore **not verified from r2**; closers are Ghidra headless batch decompile (DoorProject, serialized) using the pointer-hit tables (FName registration entries) to walk to native bodies. Do not claim xrefs without output.
