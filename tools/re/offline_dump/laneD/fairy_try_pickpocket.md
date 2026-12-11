# BP_PickpocketFairy_FollowActor.TryPickpocketLoot — readable flow (Lane D)

Source: fresh TatDump `/tmp/opencode/laneD_fresh/...BP_PickpocketFairy_FollowActor.json`
(`TryPickpocketLoot`, 32 stmts, decoded from JSON `ScriptBytecode` — the `.bytecode.txt`
drops `Function=`/`Variable.Property.Name`, the JSON does not).
CDO: `Minor Loot Chance=1.0`, `Major Loot Chance=6.0`, `FairySpeed=450`, `FairyLifeDuration=20`,
`DelayedStartTime=0.2`, `DefaultPickpocketFailureMode=DropOnGroundBySource`.
GA_Pickpocket_AcquireTarget CDO: Minor=1.0 / Major=3.0 (dead on this path — no
`GetRandomLootItem` call in GA, verified by grep of fresh GA bytecode = 0 hits).

## Control flow (statement-accurate)

```
GetInstigator() -> pair(GetInstigator, Target Actor)  --[JumpIfNot fail]--> fallthrough to 24 (key path)
TargetInv.GetRandomLootItem(outType, outIndex, Minor Loot Chance[1.0], Major Loot Chance[6.0])
  --[JumpIfNot false]--> 24 TryPickpocketKey path
TargetInv.GetLootIdentifierByIndex(outType, outIndex, outLootId)   (result discarded/unchecked twice)
TATLootUtils::IsLootIdentifierValid(outLootId)  --[JumpIfNot]--> 24
StolenLootIdentifier = outLootId
mode = GetPickpocketFailureMode()
TargetInv.AuthorityMoveLootToOtherInventory(InstigatorInv, outType, outIndex, dropped, mode, sendPickpocketToasts=true)
  --[JumpIfNot]--> 24
ExecutePickpocketSuccessGameplayCue(...); GotLoot=true; return
24: TryPickpocketKey(Target Actor, tag=Item.Key) --[JumpIfNot]--> GotLoot=false
    ExecutePickpocketSuccessGameplayCue(tag, false); GotLoot=true
```

Key facts a human can act on:
- Roll-first, transfer-only-on-success (`AuthorityMoveLoot*` is called only after a
  successful `GetRandomLootItem` + valid-id gate) — the correct order the port's
  award-before-roll bug violated.
- `GetLootIdentifierByIndex` return is computed twice and never branched on; validity is
  decided by `TATLootUtils::IsLootIdentifierValid` instead.
- Key fallback is deterministic category search (`FindRandomItemOfCategory(Item.Key)` inside
  `TryPickpocketKey`), no chance argument.
- `GetRandomLootItem` args prove the owner is the fairy CDO (6.0), never the GA value (3.0).

## Native gap (exact)

`UTATLootInventoryComponent::GetRandomLootItem(ETATLootType&, int32&, float minor, float major)`
(`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:10829`) — distribution semantics (percent vs
weight, minor-major precedence, empty-bucket behaviour) live in the native body.
String anchors (this lane, file-scan verified): `GetRandomLootItem` @VA `0x1481bec68`
(file off `0x81be068`, inside FName-ish pool: preceding `IsLargeCarry`, no qword pointer to the
string), `FindRandomItemOfCategory` @VA `0x1481adeb0` (off `0x81ad2b0`, preceding `HasContract`).
0 qword refs to either string VA — body is NOT addressable by string xref; needs the Ghidra
class-registration -> exec-slot anchor (see NEEDS-GHIDRA in laneD_static_binary.md).
