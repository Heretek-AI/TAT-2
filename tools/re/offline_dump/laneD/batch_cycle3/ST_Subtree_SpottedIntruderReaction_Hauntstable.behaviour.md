# ST_Subtree_SpottedIntruderReaction_Hauntstable — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_SpottedIntruderReaction_Hauntstable.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=4 transitions=3 nodes=3 (tasks=3 conditions=0) · Params=['Target']
Flags: ['NO-SHARED-INSTANCE-DATA']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Set Focus :: Set Focus (Actor)" as S1
    state "Trigger Call for help :: Trigger Gameplay Ability By Class" as S2
    state "Set Attitude To Hostile :: Set Individual Attitude To Target" as S3

    S1 --> S2 : "OnStateCompleted:None"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Set Focus | Trigger Call for help | OnStateCompleted | None | — |
| T1 | Trigger Call for help | Set Attitude To Hostile | OnStateCompleted | None | — |
| T2 | Set Attitude To Hostile | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Set Focus (Actor) | Set Focus | 2 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_SpottedIntruderReaction_Hauntstable:STT_SetFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_SpottedIntruderReaction_Hauntstable.3"}}` |
| N1 | Trigger Gameplay Ability By Class | Trigger Call for help | 4 | `{"AIController": null, "AbilityClassToTrigger": {"ObjectName": "BlueprintGeneratedClass'GA_AlertNearbyAllies_C'", "ObjectPath": "/Game/Gameplay/Abilities/GA_AlertNearbyAllies.0"}, "EndAbilityOnTaskExit": true, "IsFinishe` |
| N2 | Set Individual Attitude To Target | Set Attitude To Hostile | 6 | `{"InstanceObject": {"ObjectName": "STT_SetAttitudeToTarget_C'ST_Subtree_SpottedIntruderReaction_Hauntstable:STT_SetAttitudeToTarget_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_SpottedIntruderReaction_Ha` |

## Linked subtrees

- (none)
