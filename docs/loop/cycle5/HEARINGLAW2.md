# CYCLE 5 — HearingLaw2 run verdict (coordinator, 2026-12-12)

Run: HearingLaw2.java (budget 8, used 4) against DoorProject
`-noanalysis -readOnly`, `JAVA_TOOL_OPTIONS='-Dtat.re.logs=/tmp/tat-re-logs'`.
Output: `/tmp/tat-re-logs/hearinglaw2_inv1.txt` (530 lines).
Script repairs needed to compile (committed here): `native` is a Java
keyword (renamed `nativeFn`); `getNumAddresses()` returns long; instruction
walk must use `Listing.getInstructions(body, true)` (AddressSetView has no
such method). Original T03 script never compiled — its by-inspection
"budget" claims were unexecuted.

## What it proved

- Registration table `0x1480ccb38` dumps confirm (name,stub) pairs:
  `ReportNoiseEvent`→`0x144f46920`, `ReportNoiseEventWithLoudness`→`0x144f46ad0`,
  `ResetGlobalStimIDForInstigator`→`0x144f46cb0`.
- Native `FUN_144f38f20` (1105 B) gate: `(float)(loudness & 0x7fffffff) <= 1e-8`
  early-out (DAT words read: mask `0x7fffffff`, threshold float `1.0E-8`).
  Body appends 0x40-byte records into the ring at `this+0x78`; `+0x88` hits in
  stubs are FFrame property walks, not SpeedOfSoundSq reads.
- No callee touching `[reg+0x88]`/`[reg+0x134]` was harvested (queue=1, the
  `DistanceMultiplier` registrar candidate `FUN_1432aaa40`, a lazy-singleton
  getter — not a value store).
- FPropertyParams struct dumps (r2, this session): DistanceMultiplier struct
  VA `0x148078160` (name@+0, offset dword `0x134` @+48, next-name ptr
  `0x1480786f8`); NoiseStimTraceChannel struct VA `0x148078120` (offset
  `0x130`); SpeedOfSoundSq structs `0x147d33448`/`0x1480b06a8` (offset `0x88`).
  **No default-value float is stored in these structs** — the CDO default is
  code-initialized, not data-table resident.

## Verdict

- **Multiplier value: still UNRECOVERED** (`not verified`). Offsets proven;
  CDO constructor store not decompiled. Next serialized step: decompile the
  UTATAISettings CDO constructor / `GetTATAISettings` registrar
  (`FUN_1432aaa40` chain via `PTR_FUN_1491cfb98`) for the `[this+0x134]` store,
  or live-read the settings object in-process (dump2 lane).
- **Travel-time law: not in the report path.** `FUN_144f38f20` only enqueues
  events; `SpeedOfSoundSq` consumption (if any) sits in sense-tick consumers
  downstream. The binary occlusion→scaled model seam (T03 `f7779555`) stays
  sentinel-gated — correct posture until the multiplier is recovered.
- `117649.0f` (343²) absent from the image (prior scans); `SpeedOfSoundSq=0`
  in DefaultGame.ini remains the live default (` hearing_data` 0.0 confirmed).
