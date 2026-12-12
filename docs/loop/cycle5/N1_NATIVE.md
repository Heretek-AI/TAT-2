# CYCLE 5 — N1 native verdict + hearing stub map (coordinator Ghidra, 2026-12-12)

All queries: DoorProject `-noanalysis -readOnly`, `JAVA_TOOL_OPTIONS='-Dtat.re.logs=...'`
(headless rejects bare `-D` script args). Outputs: `/tmp/tat-re-logs/n1_loot.txt`,
`n1_stub.txt`, `n1_body.txt`, `hearinglaw_inv1.txt`.

## N1 — `UTATLootInventoryComponent::GetRandomLootItem` — RECOVERED

Signature (`TAT.hpp:10829`):
`void GetRandomLootItem(ETATLootType& outLootType, int32& outLootIndex, float minorLootChance, float majorLootChance)`
`ETATLootType` (`TAT_enums.hpp:600-603`): `MinorLoot=1`, `MajorLoot=2`. Class at `TAT.hpp:10772`;
`_minorLoot` TArray @+0x1B8 (Num @+0x1C0), `_majorLoot` @+0x1C8 (Num @+0x1D0).

Chain (verified this session):
1. Name string VA `0x1481bf868` (fileoff `0x81bec68`); function-pointer table hit at
   VA `0x1481cc300`: `... [GetMinorLootCount name][stub 0x1435a31c0] [GetRandomLootItem name][stub 0x1450952f0] [GetTotalHeldLootValue name][0x1450955c0] ...`
   (name,stub) pairs — same registration pattern as hearing (`0x1480ccb38`).
2. Exec stub `0x1450952f0` decompiles to a single native call:
   `FUN_145079700(this, outTypePtr, outIndexPtr, minorChance, majorChance)`.
3. **Native body `0x145079700`** (size 547) — the roll:
   - `outType=0`, `outIndex=-1` defaults; if minorNum+majorNum==0 → return falsey 0.
   - Weight table of 2: `{type=1, w=minorChance}` (w forced 0 if minorNum==0),
     `{type=2, w=majorChance}` (w = majorChance only if majorNum!=0 else 0).
   - `total = Σ clamp(w,0,∞)`; roll `(rand()&0x7fff) * 3.0518509e-05 * total`
     (`DAT_147000cf8` = 3.05185094e-05 ≈ 1/32767, fileoff verified); cumulative walk,
     first entry with `roll <= Σw` wins.
   - Index: second `rand()` → `min(floor(rand01 * count), count-1)`; return true.
   - **Semantics: relative weights.** P(major) = major/(minor+major) when both tiers
     present; a tier absent from the bag gets weight 0. NOT a percent-vs-100 roll.

Port divergence (`game/src/player/pickpocket_fairy.gd:188,216`): independent
`randf()*100 <= chance%` rolls per pocket (6.0% major). Wrong model: shipped picks
ONE tier by relative weight among tiers present, then a uniform index. Wave-2 T05
must rebind to the native algorithm. Also fix stale citation `:38` (`0x1481bec68` is
`IsLargeCarry`; true loot string VA `0x1481bf868`, stub `0x1450952f0`, native `0x145079700`).

Note: earlier candidate `0x1450952f0` labelled "exec-thunk, unread past ~60 insns" in
team05 is now fully read; `FUN_144f38f20` (callee of hearing stubs) is NOT loot code.

## Hearing stub map (for T03 HearingLaw v2)

Registration table VA `0x1480ccb38`: `(ReportNoiseEvent name)[stub 0x144f46920]`
`(ReportNoiseEventWithLoudness name)[stub 0x144f46ad0]` `(ResetGlobalStimIDForInstigator name)[stub 0x144f46cb0]`.
Both report stubs converge on native `FUN_144f38f20` (size 1105): appends a 0x40-byte
noise-event record (FVector-ish floats via CONCAT44, count-gated ring at `this+0x78`
bucket array, `[this+0x88]` region writes) — consistent with `NoiseEvents` TArray
@+0x78 and `SpeedOfSoundSq` @+0x88 in `UTATAISense_Hearing` (`TAT.hpp:8122-8130`).
HearingLaw v1 found only DATA xrefs (registration structs) — expected; v2 should
decompile `0x144f38f20` callees touching `[reg+0x88]` for the travel-time law.
`SpeedOfSoundSq` structs at VA `0x147d33448` and `0x1480b06a8` (offset dword `0x88`).
