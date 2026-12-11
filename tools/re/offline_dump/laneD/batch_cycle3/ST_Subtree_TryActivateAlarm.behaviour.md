# ST_Subtree_TryActivateAlarm — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_TryActivateAlarm.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=4 transitions=3 nodes=2 (tasks=2 conditions=0) · Params=[]
Flags: ['NO-PARAMETERS', 'NO-SHARED-INSTANCE-DATA']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Try Activate Alarm" as S1
    state "Run EQS :: Run Env Query" as S2
    state "Move to and Use SO :: STT Use Smart Object with Target Slot Handle" as S3

    S2 --> S3 : "OnStateSucceeded:None"
    S2 --> [*] fail : "OnStateFailed:None"
    S3 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Run EQS | Move to and Use SO | OnStateSucceeded | None | — |
| T1 | Run EQS | FAIL(65533) | OnStateFailed | None | — |
| T2 | Move to and Use SO | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Run Env Query | Run EQS | 3 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 0}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N1 | STT Use Smart Object with Target Slot Handle | Move to and Use SO | 5 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetSlotHandle_C'ST_Subtree_TryActivateAlarm:STT_UseSmartObjectWithTargetSlotHandle_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_TryActivateAlar` |

## Linked subtrees

- (none)
