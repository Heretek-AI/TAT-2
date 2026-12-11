# ST_SmartObject_DefensiveSpot — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_SmartObject_DefensiveSpot.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=3 transitions=2 nodes=3 (tasks=2 conditions=1) · Params=[]
Flags: ['NO-PARAMETERS']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Request VO :: Request Voice Line" as S1
    state "Trigger Anim :: Trigger and Wait For Animation" as S2

    S1 --> S2 : "OnStateCompleted:None"
    S2 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Request VO | Trigger Anim | OnStateCompleted | None | — |
| T1 | Trigger Anim | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Request Voice Line | Request VO | 2 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_SmartObject_DefensiveSpot:STT_RequestVOLine_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_SmartObject_DefensiveSpot.1"}}` |
| N1 | Trigger and Wait For Animation | Trigger Anim | 4 | `{"InstanceObject": {"ObjectName": "STT_TriggerAndWaitForAnimation_C'ST_SmartObject_DefensiveSpot:STT_TriggerAndWaitForAnimation_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_SmartObject_DefensiveSpot.2"}}` |
| N2 | Get Actor Location | global/cond | 0 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |

## Linked subtrees

- (none)
