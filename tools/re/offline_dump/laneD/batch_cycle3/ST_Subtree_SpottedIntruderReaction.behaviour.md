# ST_Subtree_SpottedIntruderReaction — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_SpottedIntruderReaction.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=4 transitions=3 nodes=3 (tasks=3 conditions=0) · Params=['ResultActor']
Flags: ['NO-SHARED-INSTANCE-DATA']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Grab Target From Event :: Extract Target From Targeting Group" as S1
    state "Set Focus :: Set Focus (Actor)" as S2
    state "Set Attitude To Hostile :: Set Individual Attitude To Target" as S3

    S1 --> S2 : "OnStateCompleted:None"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Grab Target From Event | Set Focus | OnStateCompleted | None | — |
| T1 | Set Focus | Set Attitude To Hostile | OnStateCompleted | None | — |
| T2 | Set Attitude To Hostile | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Extract Target From Targeting Group | Grab Target From Event | 2 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Suspicious"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N1 | Set Focus (Actor) | Set Focus | 4 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_SpottedIntruderReaction:STT_SetFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_SpottedIntruderReaction.3"}}` |
| N2 | Set Individual Attitude To Target | Set Attitude To Hostile | 6 | `{"InstanceObject": {"ObjectName": "STT_SetAttitudeToTarget_C'ST_Subtree_SpottedIntruderReaction:STT_SetAttitudeToTarget_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_SpottedIntruderReaction.2"}}` |

## Linked subtrees

- (none)
