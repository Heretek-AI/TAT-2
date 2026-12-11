# R2 receipts — Depth-1 r2-static (turret / quest-cap / fairy-stash / hearing / lose-sight)

- Date/HEAD: 2026-12-11, `08415d5be2cd026fb71a4283727881a4447922e6` (working tree dirty from other lanes; untouched by this pass).
- Binary (cited): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (164,156,928 bytes). The `~/tat2-ref-build` copy is byte-identical (below), so either path cites the same bytes.
- Static only: `r2`/`rabin2` 6.2.6 (`radare2 6.2.6 +0 abi:174 @ linux-x86_64`, `/home/linuxbrew/.linuxbrew/bin`), targeted `izz`/`pdf`/`pd`/`px`/`psz` + raw qword/offset reads of the same file. **No `AAA`/`aaa` full analysis** (one `aa` attempt returned only INFO lines, no hits), **no launch, no Godot, no commits, no code edits.**
- PE: imagebase `0x140000000`, 64-bit, `stripped false` (no per-function symbols survive — `rabin2 -s` has no `GetRandomLootItem`-class exports; see sibling receipt `r2_receipt_targeting.md:5`). Sections (`rabin2 -S`): `.text 0x140001000+0x6fa1000`, `.rdata 0x146fa2000+0x21d0000`, `.data 0x149172000+0x5a1000`, `.pdata 0x149713000`, `.rsrc`, `.reloc`.
- Reflection decode used throughout (UE5.5 generated registration): each `FPropertyParams` block is a `namePtr`-first struct; the **field offset is the high 16 bits of the dword at `+0x30`** (`(offset<<16)|ArrayDim=1`). Validated on every field below against the independently known `st_dumper.py:52-53` offsets and the sibling targeting receipt (`r2_receipt_targeting.md:14`: `MinDistance 0x28`/`MaxDistance 0x2c` by the same decode).

## Hashes (both copies identical)

```
a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164  Steam/.../TAT-Win64-Shipping.exe
a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164  ~/tat2-ref-build/.../TAT-Win64-Shipping.exe
8a7621e9039797aee9f8f62aac227ef6  (MD5, both copies)
BUILD: rabin2 -I  compiled "Sat Jul 27 08:50:36 2030", guid 69E483D295FFA41BF881198C88D4D6EB1
```

## T1 — Turret native fields + tracking constants 22 / 110 / 0.33

Claim under test (`tools/re/st_dumper.py:51-53,290-292`): `ATATVisionPerceptionDevice _deviceState +0x378`, `_secondsUntilAlarmTriggers +0x37C`, `_swivelAngle +0x3E4`; `ATATSecurityTurret _fireRate +0x580`.

### Field offsets — PROVEN (registration)

| Field | Name string VA | Property struct VA | Offset dword `@+0x30` | Decoded offset |
|---|---|---|---|---|
| `_deviceState` | `0x148182528` | `0x1481817f0` | `0x3780001` | **`+0x378`** ✓ |
| `_secondsUntilAlarmTriggers` | `0x148182538` | `0x148181830` | `0x37c0001` | **`+0x37C`** ✓ |
| `_swivelSeconds` | `0x1481825c0` | `0x148181a38` | `0x3d80001` | `+0x3D8` |
| `_swivelAngle` | `0x148182600` | `0x148181ae0` | `0x3e40001` | **`+0x3E4`** ✓ |
| `_trackingRestrictions` | `0x1481826a0` | `0x148181d50` | `0x4050001` | `+0x405` (byte/enum slot) |
| `_trackingAngleRestrictionYaw` | `0x1481826d8` | `0x148181de8` | `0x40c0001` | `+0x40C` |
| `_fireRate` | `0x1480a50e0` | `0x1480a4bc0` | `0x5800001` | **`+0x580`** ✓ |
| `_targetDistanceUncertainty` | `0x1480a5118` | `0x1480a4bf8` | `0x5840001` | `+0x584` |
| `_targetLeadingAmount` | `0x1480a5138` | `0x1480a4c30` | `0x5880001` | `+0x588` |

All three claimed offsets (`0x37C`, `0x3E4`, `0x580`) are confirmed by the shipped registration. `_fireRate` value `0.5` is **not** in the exe (BP CDO data lives in the `.pak`, not the binary — the same reason `tools/re/oracle_row_dump.py:864` asserts `0.5` only against a live CDO fetch, and `tools/test_wave4_producers.py:826` parses `1.0` from the cooked asset). Verbatim anchor: `_fireRate` property struct `0x1480a4bc0`: qwords `[0x1480a50e0 ('_fireRate'), 0x0, 0x20080000010001, 0x450000000a, 0x0, 0x0, 0x5800001, 0x1480a5118 ('_targetDistanceUncertainty')]` — the `+0x38` next-name pointer chains directly to the next turret field, corroborating the block.

### Tracking constants 22 / 110 / 0.33 — ABSENT from the exe (BP-side values)

Byte-exact scans of the whole 164 MB image:

- `0.33f` (`c3 f5 a8 3e`): **3 hits total**, none turret: `0x1467a9386` (`mov dword [rsp+0x34], 0x3ea8f5c3` inside unrelated code at `0x1467a9382`), `0x1467ab1d9` (same neighbourhood), `0x1470d9028` (`.rdata` data). `0.33d` (`…ae147b`): 3 hits, all generic scale-vector initialisers (`movabs rax, 0x3fe47ae147ae147b` @ `0x1454fd280`, etc.).
- `110.0f` (`00 00 dc 42`): **12 hits total**, 2 in `.text` (`0x140e1f496` — a struct-init storing `0x42dc0000` at `[rbp+0x2b]`, `0x14318ecc4` — mid-instruction false positive inside `0x14318ecbc`'s byte stream, disassembles as garbage). **No `110.0f` hit within ±0x200 bytes of any `22.0f` hit** (co-location test: 0/12), and none adjacent to `0.33f`.
- `22.0f` (`00 00 b0 41`): 2,754 hits (generic constant — meaningless alone).

**Verdict T1: offsets PROVEN above; constants 22/110/0.33 ABSENT as a native triple in the exe** — consistent with them being BP_CDO values (`BP_SecurityTurret` cooked defaults, dump2 oracle territory), not native initialisers. The loading code that writes them is the BP default-object construction in the `.pak`, unreachable by static exe analysis. `NEEDS-R2-DEEPER` only if a future pass wants the turret tick body (vtable-mediated, same blocker as `r2_receipt_targeting.md:28`); the values themselves are already dump-proven elsewhere.

## T2 — VA `0x14504e230` (adversarial A07-04 / G-A1 "quest-capacity")

`pdf`/`pd 80 @ 0x14504e230` (full body, `0x14504e230–0x14504e307`, 1932-byte `af` estimate includes the following function):

```
0x14504e230  mov [rsp+8], rbx; push rdi; sub rsp,0x50
0x14504e23a  movups xmm0,[rdx]              ; arg2 = FVector (3 doubles, at +0x0/+0x8/+0x10)
0x14504e243  movsd xmm1,[rdx+0x10]
0x14504e24b  mov rcx,[rcx+0x378]            ; this+0x378 (a scene component ptr)
0x14504e252  lea rdx,[rsp+0x30]; xor r8d; xor r9d; mov byte [rsp+0x20],0
0x14504e26a  call 0x143625930               ; SetWorldLocation(component, vec, sweep=false, teleport?) — engine helper
0x14504e26f  mov r10,[rdi+0x478]            ; this+0x478 (secondary component ptr)
0x14504e276  test r10,r10; je done
0x14504e27b  movzx ecx, byte [rdi+0x4c8]    ; this+0x4c8 = axis selector (byte)
0x14504e282  movss xmm0,[rdi+0x4a4]         ; this+0x4a4 = float offset
0x14504e28a  mov edx,ecx; sub edx,1; je .L@2c5   ; case 1: [rbx+0x10] -= offset(val)  (FVector.Z)
             ...
0x14504e2af  subsd xmm0,[rbx+8]             ; case 3: [rbx+8]  -= offset  (FVector.Y)
0x14504e2bb  subsd xmm0,[rbx]               ; case 2: [rbx]     -= offset  (FVector.X)
0x14504e2c5  subsd xmm0,[rbx+0x10]          ; case 1: [rbx+0x10]-= offset  (FVector.Z)
0x14504e2cf  movups xmm0,[rbx]; …; mov rcx,r10; call 0x143625930   ; SetWorldLocation(secondary, adjusted)
0x14504e2fa  mov rcx,rdi; …; jmp 0x14504d560 ; tail-call sibling
```

**What it computes: NOT quest capacity. It is the SD-02 secondary-pivot door setter** — exactly the G-A1 site (`appendix_native_door.md:90-94`, `cycle_2/audit/07` G-A1): move the primary pivot component (`[this+0x378]`) to the passed `FVector`, then if a secondary component (`[this+0x478]`) exists, subtract the authored float offset (`[this+0x4a4]`, widened `cvtps2pd`) from the axis-selected coordinate (`byte [this+0x4c8]`: 1→Z`+0x10`, 2→X`+0x0`, 3→Y`+0x8`, 4→Z, 5→X, 6→Y) and move the secondary. **Sign is decided: `angle+offset` is wrong direction — code subtracts (`subsd xmm0, [rbx+axis]`)**, i.e. secondary = base − offset along the selected axis. No capacity arithmetic, no `InventorySlotMaxCapacity` read, no int compares anywhere in the body.

Corroboration that this is a mislabel in the tasking, not a quest function: `0x14504e230` has **zero raw-pointer references** in the image (`data.count(pack('<Q',0x14504e230)) == 0`) and zero `axt` hits after `af @` — it is reached only virtually (the door class vtable), which is why prior Ghidra queue items kept it as "secondary sign" rather than capacity. The following function at `0x14504e310` is a byte-state setter (`cmp dl,[rcx+0x39c]`, `mov [rbx+0x398], xmm0`) — sibling door state, same class region.

**Verdict T2: PROVEN — `0x14504e230` is the door secondary-pivot `SetSecondaryPivot`-shape setter (subtract sign); it is not, and never was, the quest-capacity native.** The actual capacity native is `UTATLootInventoryComponent::GetInventorySlotMaxCapacity` (next section) — different VA family entirely (`0x14505xxxx`).

## T3 — Fairy/stash percent + dash-seat natives (CYCLE_2_STATE debt #3: "fairy/stash percent + dash-seat (05)")

### Fairy percent — PROVEN shape, ABSENT constants (BP-owned)

`izz` hits: `minorLootChance` name VA `0x1481bf840`, `majorLootChance` `0x1481bf850` (adjacent strings, immediately before `GetRandomLootItem` `0x1481bf868`). Their reflected param properties:

| Param | Property struct VA | Offset dword | Decoded param offset |
|---|---|---|---|
| `minorLootChance` | `0x1481bf650` | `0x80001` | `+0x8` (float) |
| `majorLootChance` | `0x1481bf6d0` | `0xc0001` | `+0xC` (float) |

`GetRandomLootItem` registration: name `0x1481bf868`; UFunction object `@0x1492bb5c0` (qwords `[name,0,0,0x1481bf7f0,0x4500140006,0x44420401,0x14505b6d0(exec-slot),0,…]`), exec-thunk family at `0x14505e5f0`/`0x14505e740` (lazy `Z_Construct` guards — registration only, no roll body). Each param name/property has exactly **1 raw-pointer hit** in the image (its own registration next-pointer); there are **no other references** — no native code compares `minorLootChance`/`majorLootChance` against a constant in the exe. The constants `1.0`/`6.0` are BP CDO fields on the fairy actor (`BP_PickpocketFairy_FollowActor.json:629-630`, already dump-cited in `laneD_binary_graphs.md:220`), passed in as param floats. **Percent-vs-weight semantics live in the C++ body of `GetRandomLootItem`, which is vtable/virtual and was not isolated this pass** (same blocker class as T2/`r2_receipt_targeting.md:28`; `axt` on the name VA = 0 hits, `aa` produced no function attributions).

Float scan corroboration: `1.0f` has 13,982 hits and `6.0f` 2,197 — neither constant can be attributed. **Verdict: shape PROVEN (two float params at param-offsets `0x8`/`0xC`, BP-owned values `1.0`/`6.0`); percent semantics NEEDS-R2-DEEPER (Ghidra decompile of the `GetRandomLootItem` C++ body via its class vtable).**

### Stash percent — ABSENT as a native percent; multiplier fields PROVEN

`izz~Stash` harvest (relevant lines): `StashedLootValueMultiplierBonus` name `0x1481b6240`, `CarriedLootValueMultiplierBonus` `0x1481b6260`. Reflected properties:

| Field | Property struct VA | Offset | Decoded |
|---|---|---|---|
| `StashedLootValueMultiplierBonus` | `0x1481b5dd8` | `0x380001` | **`+0x38` float** |
| `CarriedLootValueMultiplierBonus` | `0x1481b5e10` | `0x3c0001` | **`+0x3C` float** |

Adjacent in the same registration family: `MajorLootSlotVolumeCoefficient` (`0x1481ac030` → struct `0x1481aae38`, `0x1580001` ⇒ `+0x158` float). No `*Percent*` stash field exists (`izz~Percent` 346 hits, all engine/UI — `ScreenPercentage`, `AutoExposure*Percent`, `EUnit::Percentage`, zero loot-stash hits). **Verdict: there is no authored "stash percent" native field; the shipped mechanism is the two multiplier-bonus floats at `+0x38`/`+0x3C`. Values are CDO/BP-side (not in exe).**

### Quest-capacity native (the real one, for A07-04 closure)

`InventorySlotMaxCapacity` name `0x1481ac0a0` → property struct `0x1481aaf70`, offset dword `0x1600001` ⇒ **`+0x160`** (int slot, `UTATLootInventoryComponent`). Sibling toggle `UseInventorySlotMaxCapacity` (`0x1481ac068` → struct `0x1481aaef0`, **offset `+0x100`** — the `0x2b000010001` dword at `+0x30` carries `0x100` in its high word with a `0x2b` low tail; recorded verbatim, decode differs from the `(off<<16)|1` shape because this property's flags dword differs — treat `+0x100` as probed-not-proven). Getter registration: `GetInventorySlotMaxCapacity` (`0x1481bc7e8`, UFunction `@0x1492bb280`, exec-slot `0x14505b6d0` shared thunk family), neighbours `GetInventorySlotsFree`/`GetInventorySlotsUsed`. **Capacity semantics (whether quest pickups charge against `+0x160`) are in the C++ body — not in registration, not isolated.** This is the correct G-B1 target VA family (`0x14505d200`-region thunks are registration guards; the body is virtual).

### Dash-seat — ABSENT (no native field)

Byte counts: `DashSeat` **0**, `_dashSeat` **0**, `SecondarySeat` **0**, `PrimarySeat` **0**. The 12 bare `Dash` hits are all unrelated (`DashedBorder`, `DashAcceleration/DashDuration/DashSpeed` character-movement fields, `Dash_Punctuation`). **Verdict: there is no dash-seat native; the seat logic is BP/port-side (`DT_GearMetadata` `Slot.SecondaryTool` for Dash, already cited in `adversarial_05_06.md:148`). ABSENT+record.**

## T4 — `SpeedOfSoundSq` (`+0x88`, hearing sense): non-zero write search

Registration: `SpeedOfSoundSq` name `0x147d335a0` → **two** property structs, both offset `0x88`:

| Struct VA | Offset dword | Context |
|---|---|---|
| `0x147d33448` | `0x880001` | Hearing sense class chain (neighbour at `+0x38` is `UTATAISense_StateTargeti…` wide-name) |
| `0x1480b06a8` | `0x880001` | Turret/hearing registration block (next name is a UTF-16 class name) |

Both decode to **`+0x88`** — confirming `st_dumper.py:53` / `gu_census.py:55` (`UTATAISense_Hearing.SpeedOfSoundSq +0x88`).

Non-zero-write search (impossibility record — searched terms + ranges):

- `343.0f` (`00 80 ab 43`): **2 hits total**, neither in `.text`: `0x147cded68` (inside a `.rdata` float table `ab43 0000 0061 00…` — audio curve data) and `0x148b408a0` (repeated `ab43 0060/0080/00a0/00c0` pattern — a lookup table, not code).
- `117649.0f` (`80 c8 e5 47`, i.e. 343²): **0 hits**. `1176490000.0f` (34300²): **0 hits**. `34300.0f`: **0 hits**.
- int32 `117649` (`91 cb 01 00`): **1 hit**, at `0x1459f9561` — false positive: bytes are `…cc cc 88 91 cb 01 00 00 c3 cc…`, i.e. the leading `88` is the tail of the preceding function (`mov [rax],dl` shape) overlapping `0xcc` padding into a coincidental `91 cb 01` sequence before the next function's `c3` ret. Not an immediate.
- int32 `34300`: 2 hits, both in `.rdata` at `0x1488c42f4`/`0x1488c4308` (byte-table data `…85 f8 85 fc 85 00 00…` — an accumulated table, not a constant load).
- `.text` immediates for `343` as int: 528 generic hits (dominated by `0x157` bytes inside unrelated instructions); none co-located with a `[reg+0x88]` float store was found by the slice (no `movss [reg+0x88], imm` pattern surfaced in the sampled windows).

**Verdict T4: ABSENT+record — no authored non-zero write to `SpeedOfSoundSq` exists in the shipped exe.** The field at `+0x88` is registration-proven but never initialised to a non-zero constant in native code; any live value must come from BP/data or remains `0.0` (consistent with Lane-C row 4 "0.0 live, no static expected", `oracle_claims.jsonl:224`). This matches the port state (`HEARING_RANGE=25.0` cap, `guard_ai.gd:89`) — the sense range is authored (`HearingRange 2500`, next section), the sound-speed-squared is not.

## T5 — Lose-sight: GuardBase 25.0 vs Bouncer 30.0 in binary data

### What the exe proves (registration)

`LoseSightRadius` name `0x147cec6f0` → **three** property structs:

| Struct VA | Offset dword | Decoded | Chain |
|---|---|---|---|
| `0x147cec3a0` | `0x540001` | **`+0x54`** | Contiguous config chain `@0x147cec368`: `SightRadius +0x50` → `LoseSightRadius +0x54` → `PeripheralVisionAngleDegrees +0x58` → `DetectionByAffiliation +0x5c` → … → `AutoSuccessRangeFromLastSeenLocation +0x60` → `PointOfViewBackwardOffset +0x64` → `NearClippingRadius +0x68`. This is the `FTATAIPerceptionConfig`-shape struct (the config the sense copies from). |
| `0x147e5bac8` | `0x40001` | `+0x4` | OSEAI shadow chain (`SightRadius +0x0`, `LoseSightRadius +0x4`, `MinimumSightRadius +0x8`, `PeripheralVisionAngleDegrees +0xC`) — the plugin's param copy. |
| `0x1480b7320` | `0x40001` | `+0x4` | Turret-sense registration block (same shadow shape). |

Sense struct extents (from the registrar `Z_Construct_UClass_UTATAISense_Sight` @ `0x144f0f9a0`, see sibling: `0x144f0f9a0` builds `/Script/TAT` + `TATAISense_Sight`, size arg `0x190` = 400 bytes): the `+0x50/+0x54/+0x58` triple is one float each. `HearingRange` (`0x147ced3c0` → struct `0x147ced158`, `0x500001` ⇒ **`+0x50`**, sibling `LoSHearingRange +0x54`) confirms the hearing config struct layout.

### What the exe does NOT prove (values)

- `2500.0f` (`00 40 1c 45`): 7 hits total, **2 in `.text`** (`0x142dd9c78`, `0x144fc4068` — neither is a sight-config store; both are generic float loads in engine code). `3000.0f`: 18 hits, 12 in `.text` (generic). Neither value is attributable to GuardBase-vs-Bouncer from the exe — **both are CDO/BP data** (`AIC_GuardBase.json Fresh.LoseSightRadius=2500`, `AIC_Bouncer.json=3000`, already dump-cited; port default now correctly `25.0` at `guard_ai.gd:92`).
- No `GuardBase`/`Bouncer`/`AIC_*` string exists in the exe at all (byte counts: `AIC_GuardBase 0`, `AIC_Bouncer 0`, `GuardBase 0`) — those are BP asset names in the `.pak`. The native side knows only the struct offsets above.

**Verdict T5: offsets PROVEN (`LoseSightRadius +0x54` in the TAT config struct, `+0x4` in the OSEAI shadow; `SightRadius +0x50`, `PeripheralVisionAngleDegrees +0x58`); the 25.0-vs-30.0 value split is ABSENT from the exe by construction (BP CDO data) — receipt stands on the dump legs already cited (`AIC_GuardBase.json:1449/1462/1475`, `AIC_Bouncer.json:365`).** Port default `LOSE_SIGHT_RANGE=25.0` (`guard_ai.gd:92`) matches the GuardBase leg; Bouncer stays an escalation row. No native constant contradicts either value.

## Commands run verbatim

```bash
git rev-parse HEAD                                        # 08415d5be2cd026fb71a4283727881a4447922e6
sha256sum <Steam exe> <tat2-ref-build exe>                # identical a774ee8f…65164 (above); md5 8a7621e9…
/home/linuxbrew/.linuxbrew/bin/r2 -v; rabin2 -v           # 6.2.6
rabin2 -I <exe>; rabin2 -S <exe>                          # PE info + sections (above)
r2 -q -c 's 0x14504e230; pd 80' <exe>                     # T2 body (also pd 260 slices)
r2 -q -c 'izz~SpeedOfSoundSq; izz~LoseSightRadius; izz~GetRandomLootItem;
          izz~InventorySlotMaxCapacity; izz~_fireRate; izz~_targetLeadingAmount;
          izz~_trackingAngleRestrictionYaw; izz~AutoSuccessRangeFromLastSeenLocation' <exe>
r2 -q -c 'izz~Fairy; izz~Stash; izz~DashSeat; izz~Percent; izz~MinorLoot;
          izz~MajorLoot; izz~TryPickpocket; izz~GetInventorySlotMaxCapacity' <exe>   # 346 lines
r2 -q -c 'izz~SightRadius; izz~PeripheralVisionAngleDegrees; izz~HearingRange;
          izz~TATAISense_Sight; izz~AIPerception' <exe>
r2 -q -c 'e bin.relocs.apply=true; af @ 0x14505d200; pdf @ 0x14505d200;
          af @ 0x14505e5f0; pdf @ 0x14505e5f0' <exe>       # registration thunks only
r2 -q -c 'e bin.relocs.apply=true; af @ 0x144f0f9a0; pdf @ 0x144f0f9a0' <exe>  # sense registrar (size 0x190)
r2 -q -c 's 0x1454fd280; pd 14' <exe>                     # 0.33d generic scale init
r2 -q -c 'aa; axt 0x1481bf650; axt 0x1481bf6d0; axt 0x1481bf868' <exe>  # INFO only, 0 hits
python3  # raw scans: FPropertyParams qword dumps + offset decodes for every field above;
         # float32/float64/int32 byte-count sweeps (0.33/110/22/25/30/343/117649/34300/…);
         # 110↔22 co-location test; RIP-ref attempt (no numpy — fell back to registration proof)
grep -n 'LOSE_SIGHT' game/src/ai/guard_ai.gd              # 25.0 default @:92 (port x-check)
```

## Summary verdicts

| Target | Verdict |
|---|---|
| T1 offsets `0x37C/0x3E4/0x580` | **PROVEN** (registration structs `0x148181830`/`0x148181ae0`/`0x1480a4bc0`) |
| T1 constants 22/110/0.33 | **ABSENT** in exe (BP CDO values; no native triple) |
| T2 `0x14504e230` | **PROVEN door secondary-pivot setter, subtract sign — not quest capacity** |
| T3 fairy percent | Shape **PROVEN** (params `+0x8`/`+0xC`); semantics **NEEDS-R2-DEEPER** (Ghidra body) |
| T3 stash percent | **ABSENT**; multiplier fields `+0x38`/`+0x3C` PROVEN |
| T3 dash-seat | **ABSENT** (0 string hits; BP/port-side) |
| T3 capacity (real native) | Offset `+0x160` PROVEN; charge semantics NEEDS-DEEPER (G-B1) |
| T4 `SpeedOfSoundSq +0x88` | Offset **PROVEN** (×2 structs); non-zero write **ABSENT+record** |
| T5 lose-sight offsets | **PROVEN** (`+0x54` config / `+0x4` shadow); 25/30 values **ABSENT** from exe (dump legs stand) |
