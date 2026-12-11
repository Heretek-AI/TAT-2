# ST_Subtree_Lockdown — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_Lockdown.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=13 transitions=12 nodes=9 (tasks=9 conditions=0) · Params=[]
Flags: ['NO-SHARED-INSTANCE-DATA']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "In Lockdown - Move to Hold Position :: TATState Tree Lockdown" as S1
    state "In Lockdown" as S2
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S3
    state "EQS to find spot :: TATState Tree Lockdown Extract Search Target" as S4
    state "Move to and use spot → ST_Subtree_GeneralInvestigateStim" as S5
    state "Finish Searching :: TATState Tree Lockdown Finish Searching" as S6
    state "Hold Position :: Delay Task" as S7
    state "Turn off Alarm :: TATState Tree Lockdown Get Alarm Station" as S8
    state "Use SO :: STT Use Smart Object with Target Actor" as S9
    state "Lockdown Ended" as S10
    state "Lower Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Neutral)" as S11
    state "Reset Alarm Blackboard Value :: TATState Tree Task Set Blackboard Actor Value" as S12

    S1 --> S10 : "OnEvent:StateTreeEvent.AbandonLockdown"
    S3 --> S4 : "OnStateCompleted:None"
    S4 --> S8 : "OnStateFailed:None"
    S4 --> S7 : "OnEvent:StateTreeEvent.LockdownHoldPosition"
    S4 --> S8 : "OnEvent:StateTreeEvent.LockdownNewAlarmGuard"
    S5 --> S6 : "OnStateCompleted:None"
    S6 --> S4 : "OnStateCompleted:None"
    S7 --> S8 : "OnEvent:StateTreeEvent.LockdownNewAlarmGuard"
    S7 --> S4 : "OnEvent:StateTreeEvent.LockdownGuardLeaving"
    S9 --> [*] exit : "OnStateCompleted:None"
    S11 --> S12 : "OnStateCompleted:None"
    S12 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | In Lockdown - Move to Hold Position | Lockdown Ended | OnEvent | StateTreeEvent.AbandonLockdown | — |
| T1 | Raise Alertness | EQS to find spot | OnStateCompleted | None | — |
| T2 | EQS to find spot | Turn off Alarm | OnStateFailed | None | — |
| T3 | EQS to find spot | Hold Position | OnEvent | StateTreeEvent.LockdownHoldPosition | — |
| T4 | EQS to find spot | Turn off Alarm | OnEvent | StateTreeEvent.LockdownNewAlarmGuard | — |
| T5 | Move to and use spot | Finish Searching | OnStateCompleted | None | — |
| T6 | Finish Searching | EQS to find spot | OnStateCompleted | None | — |
| T7 | Hold Position | Turn off Alarm | OnEvent | StateTreeEvent.LockdownNewAlarmGuard | — |
| T8 | Hold Position | EQS to find spot | OnEvent | StateTreeEvent.LockdownGuardLeaving | — |
| T9 | Use SO | EXIT(65534) | OnStateCompleted | None | — |
| T10 | Lower Alertness | Reset Alarm Blackboard Value | OnStateCompleted | None | — |
| T11 | Reset Alarm Blackboard Value | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | TATState Tree Lockdown | In Lockdown - Move to Hold Position | 2 | `{"AIController": null}` |
| N1 | TATState Tree Task Set Alertness | Raise Alertness | 5 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |
| N2 | TATState Tree Lockdown Extract Search Target | EQS to find spot | 7 | `{"AIController": null, "LocationToSearch": null, "LocationVectorToSearch": {"X": 0.0, "Y": 0.0, "Z": 0.0}}` |
| N3 | TATState Tree Lockdown Finish Searching | Finish Searching | 10 | `{"AIController": null}` |
| N4 | Delay Task | Hold Position | 12 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N5 | TATState Tree Lockdown Get Alarm Station | Turn off Alarm | 14 | `{"AIController": null, "AlarmStation": null}` |
| N6 | STT Use Smart Object with Target Actor | Use SO | 16 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Subtree_Lockdown:STT_UseSmartObjectWithTargetActor_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Lockdown.2"}}` |
| N7 | TATState Tree Task Set Alertness | Lower Alertness | 19 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Neutral", "RunUntilAnimationFinished": true}` |
| N8 | TATState Tree Task Set Blackboard Actor Value | Reset Alarm Blackboard Value | 21 | `{"AIController": null, "Target": null, "BlackboardKeyName": "AlarmInstigator"}` |

## Linked subtrees

- S5 `Move to and use spot` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
