# ST_Standby_Guards — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Standby_Guards.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=4 transitions=4 nodes=4 (tasks=4 conditions=0) · Params=['Location', 'InitialDelayDuration', 'StandbyPointActor']
Flags: ['NO-SHARED-INSTANCE-DATA']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Play VO :: Request Voice Line" as S1
    state "Look At Location :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0}); Debug Text Task" as S2
    state "Wait :: Delay Task" as S3

    S0 --> [*] exit : "OnEvent:StateTreeEvent.ReactionEventEnd"
    S1 --> S2 : "OnStateCompleted:None"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Root | EXIT(65534) | OnEvent | StateTreeEvent.ReactionEventEnd | — |
| T1 | Play VO | Look At Location | OnStateCompleted | None | — |
| T2 | Look At Location | Wait | OnStateCompleted | None | — |
| T3 | Wait | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Request Voice Line | Play VO | 2 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Standby_Guards:STT_RequestVOLine_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Standby_Guards.2"}}` |
| N1 | TATState Tree Task Rotate to Face | Look At Location | 4 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::FaceLocation", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "Precisi` |
| N2 | Debug Text Task | Look At Location | 5 | `{"ReferenceActor": null}` |
| N3 | Delay Task | Wait | 7 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |

## Linked subtrees

- (none)
