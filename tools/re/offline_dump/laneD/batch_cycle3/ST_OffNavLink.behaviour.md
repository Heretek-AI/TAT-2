# ST_OffNavLink — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/ST_OffNavLink.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=3 transitions=2 nodes=2 (tasks=2 conditions=0) · Params=[]
Flags: ['NO-PARAMETERS', 'NO-SHARED-INSTANCE-DATA']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "EQS :: Run Env Query" as S1
    state "Move :: (TAT) Move To" as S2

    S1 --> S2 : "OnStateCompleted:None"
    S2 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | EQS | Move | OnStateCompleted | None | — |
| T1 | Move | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Run Env Query | EQS | 2 | `{"Result": {"RefAccessIndex": {"Value": 0}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "EnvQuery'EQS_OffNavLinkSearchPosition'", "ObjectPath": "/Game/AI/EQS/EnvironmentQuery/EQS_OffNavLinkSearchPosition.0"}, "Q` |
| N1 | [TAT] Move To | Move | 4 | `{"bContinuousGoalTracking": true, "bShouldDirectMove": true, "AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterClas` |

## Linked subtrees

- (none)
