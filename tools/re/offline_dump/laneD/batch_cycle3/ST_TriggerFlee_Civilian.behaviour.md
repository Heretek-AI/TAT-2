# ST_TriggerFlee_Civilian — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=17 transitions=5 nodes=27 (tasks=19 conditions=8) · Params=['TargetActor', 'TargetLocation']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Set Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S1
    state "Remember Target To Share" as S2
    state "Remember Actor :: STT Remember Target to Share" as S3
    state "Remember Location :: STT Remember Target to Share Location" as S4
    state "Turn To Face Target" as S5
    state "Face Actor :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0})" as S6
    state "VO Line :: Request Voice Line; Set Value (bool)" as S7
    state "Trigger Noise Event :: Report Noise Event; Set Value (bool)" as S8
    state "Face Location :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0})" as S9
    state "VO Line :: Request Voice Line; Set Value (bool)" as S10
    state "Trigger Noise Event :: Report Noise Event; Set Value (bool)" as S11
    state "VO Fallback (when TurnToFace ends too quickly)" as S12
    state "VO Line :: Request Voice Line; Set Value (bool)" as S13
    state "Trigger Noise Event :: Report Noise Event; Set Value (bool)" as S14
    state "Wait Until Alertness Transition Finished :: TATState Tree Task Wait for AIResource Unlocked" as S15
    state "Go To Flee :: TATState Tree Send Event to NPC" as S16

    S1 --> S2 : "OnStateCompleted:None"
    S2 --> S5 : "OnStateCompleted:None"
    S5 --> S12 : "OnStateCompleted:None"
    S12 --> S15 : "OnStateCompleted:None"
    S15 --> S16 : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Set Alertness | Remember Target To Share | OnStateCompleted | None | — |
| T1 | Remember Target To Share | Turn To Face Target | OnStateCompleted | None | — |
| T2 | Turn To Face Target | VO Fallback (when TurnToFace ends too quickly) | OnStateCompleted | None | — |
| T3 | VO Fallback (when TurnToFace ends too quickly) | Wait Until Alertness Transition Finished | OnStateCompleted | None | — |
| T4 | Wait Until Alertness Transition Finished | Go To Flee | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | TATState Tree Task Set Alertness | Set Alertness | 2 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": false}` |
| N1 | STT Remember Target to Share | Remember Actor | 5 | `{"InstanceObject": {"ObjectName": "STT_RememberTargetToShare_C'ST_TriggerFlee_Civilian:STT_RememberTargetToShare_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.2"}}` |
| N2 | STT Remember Target to Share Location | Remember Location | 7 | `{"InstanceObject": {"ObjectName": "STT_RememberTargetToShare_Location_C'ST_TriggerFlee_Civilian:STT_RememberTargetToShare_Location_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.3"}}` |
| N3 | TATState Tree Task Rotate to Face | Face Actor | 10 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::FaceActor", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "Precision"` |
| N4 | Request Voice Line | VO Line | 12 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_TriggerFlee_Civilian:STT_RequestVOLine_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.7"}}` |
| N5 | Set Value (bool) | VO Line | 13 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 0}}}` |
| N6 | Report Noise Event | Trigger Noise Event | 15 | `{"InstanceObject": {"ObjectName": "STT_ReportNoise_C'ST_TriggerFlee_Civilian:STT_ReportNoise_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.4"}}` |
| N7 | Set Value (bool) | Trigger Noise Event | 16 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 1}}}` |
| N8 | TATState Tree Task Rotate to Face | Face Location | 18 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::FaceLocation", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "Precisi` |
| N9 | Request Voice Line | VO Line | 20 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_TriggerFlee_Civilian:STT_RequestVOLine_C_4'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.8"}}` |
| N10 | Set Value (bool) | VO Line | 21 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 0}}}` |
| N11 | Report Noise Event | Trigger Noise Event | 23 | `{"InstanceObject": {"ObjectName": "STT_ReportNoise_C'ST_TriggerFlee_Civilian:STT_ReportNoise_C_4'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.5"}}` |
| N12 | Set Value (bool) | Trigger Noise Event | 24 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 1}}}` |
| N13 | Request Voice Line | VO Line | 27 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_TriggerFlee_Civilian:STT_RequestVOLine_C_5'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.9"}}` |
| N14 | Set Value (bool) | VO Line | 28 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 0}}}` |
| N15 | Report Noise Event | Trigger Noise Event | 30 | `{"InstanceObject": {"ObjectName": "STT_ReportNoise_C'ST_TriggerFlee_Civilian:STT_ReportNoise_C_5'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.6"}}` |
| N16 | Set Value (bool) | Trigger Noise Event | 31 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 1}}}` |
| N17 | TATState Tree Task Wait for AIResource Unlocked | Wait Until Alertness Transition Finished | 33 | `{"AIController": null, "AIResourceComponentClass": {"ObjectName": "Class'PathFollowingComponent'", "ObjectPath": "/Script/AIModule"}}` |
| N18 | TATState Tree Send Event to NPC | Go To Flee | 35 | `{"AIController": null, "TargetNPC": null, "EventTagToUse": {"TagName": "StateTreeEvent.Civilian.Flee"}}` |
| N19 | Object Is Valid | global/cond | 0 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": null, "ID": "750E7E26-46CB9508-CB6C5DAC-BCBD1F2D", "Name": "HasPlayedVO", "ValueType": "EPropertyBagPropertyType::Bool", "ContainerType": "EPropertyBagContainerType::` |
| N20 | Object Is Valid | global/cond | 1 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N21 | Object Is Valid | global/cond | 2 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": false}` |
| N22 | Object Is Valid | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N23 | Bool Compare | global/cond | 4 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N24 | Bool Compare | global/cond | 5 | `{"InstanceObject": {"ObjectName": "STT_RememberTargetToShare_C'ST_TriggerFlee_Civilian:STT_RememberTargetToShare_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.2"}}` |
| N25 | Bool Compare | global/cond | 6 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N26 | Bool Compare | global/cond | 7 | `{"InstanceObject": {"ObjectName": "STT_RememberTargetToShare_Location_C'ST_TriggerFlee_Civilian:STT_RememberTargetToShare_Location_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.3"}}` |

## Linked subtrees

- (none)
