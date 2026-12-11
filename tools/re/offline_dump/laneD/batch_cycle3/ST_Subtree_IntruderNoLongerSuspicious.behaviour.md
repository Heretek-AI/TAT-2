# ST_Subtree_IntruderNoLongerSuspicious — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_IntruderNoLongerSuspicious.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=4 transitions=3 nodes=3 (tasks=3 conditions=0) · Params=['Target', 'VoiceLineToPlay']
Flags: ['NO-SHARED-INSTANCE-DATA']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Set Focus :: Set Focus (Actor)" as S1
    state "VO Line :: Request Voice Line" as S2
    state "Delay :: Delay Task" as S3

    S1 --> S2 : "OnStateCompleted:None"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Set Focus | VO Line | OnStateCompleted | None | — |
| T1 | VO Line | Delay | OnStateCompleted | None | — |
| T2 | Delay | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Set Focus (Actor) | Set Focus | 2 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_IntruderNoLongerSuspicious:STT_SetFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_IntruderNoLongerSuspicious.3"}}` |
| N1 | Request Voice Line | VO Line | 4 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_IntruderNoLongerSuspicious:STT_RequestVOLine_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_IntruderNoLongerSuspicious.2"}}` |
| N2 | Delay Task | Delay | 6 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |

## Linked subtrees

- (none)
