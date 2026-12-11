# ST_ClueGiving — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_ClueGiving.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=9 transitions=4 nodes=12 (tasks=8 conditions=4) · Params=[]
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root :: Track Targeting Groups; STT Set Clue Giving Enabled" as S0
    state "Grab Potential Clue Receiver :: Extract Target From Targeting Group" as S1
    state "Clue Receiver Found" as S2
    state "Trigger VO :: Request Voice Line" as S3
    state "Turn to Face :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0})" as S4
    state "Animate :: Trigger Gameplay Ability By Gameplay Event" as S5
    state "Wait Indefinitely (Continue Turn to Face) :: Delay Task" as S6
    state "Clue Receiver Not Found" as S7
    state "Wait Until Player Near :: Delay Task" as S8

    S0 --> S1 : "OnEvent:StateTreeEvent.TargetChange | N8 Check Targeting Group Matches(AI.Targeting.Player.ClueGiveable) + N9 "
    S1 --> S2 : "OnStateCompleted:None"
    S3 --> S4 : "OnStateCompleted:None"
    S5 --> S6 : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Root | Grab Potential Clue Receiver | OnEvent | StateTreeEvent.TargetChange | N8 Check Targeting Group Matches[AI.Targeting.Player.ClueGiveable] + N9 Check Targeting Data Matches Specific Target |
| T1 | Grab Potential Clue Receiver | Clue Receiver Found | OnStateCompleted | None | — |
| T2 | Trigger VO | Turn to Face | OnStateCompleted | None | — |
| T3 | Animate | Wait Indefinitely (Continue Turn to Face) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Track Targeting Groups | Root | 1 | `{"AIController": null, "Assets": [{"AssetPathName": "/Game/AI/StateTrees/Targeting/DA_TargetingConsideration_ClueGiveablePlayer.DA_TargetingConsideration_ClueGiveablePlayer", "SubPathString": ""}]}` |
| N1 | STT Set Clue Giving Enabled | Root | 2 | `{"InstanceObject": {"ObjectName": "STT_SetClueGivingEnabled_C'ST_ClueGiving:STT_SetClueGivingEnabled_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_ClueGiving.3"}}` |
| N2 | Extract Target From Targeting Group | Grab Potential Clue Receiver | 4 | `{"TargetingGroup": {"TagName": "AI.Targeting.Player.ClueGiveable"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N3 | Request Voice Line | Trigger VO | 7 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_ClueGiving:STT_RequestVOLine_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_ClueGiving.2"}}` |
| N4 | TATState Tree Task Rotate to Face | Turn to Face | 9 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::FaceActor", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "Precision"` |
| N5 | Trigger Gameplay Ability By Gameplay Event | Animate | 11 | `{"AIController": null, "EventTag": {"TagName": "Ability.Animate.CharacterMontage"}, "EventData": {"EventTag": {"TagName": "Ability.Animate.CharacterMontage"}, "Instigator": null, "Target": null, "OptionalObject": null, "` |
| N6 | Delay Task | Wait Indefinitely (Continue Turn to Face) | 13 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N7 | Delay Task | Wait Until Player Near | 16 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N8 | Check Targeting Group Matches | global/cond | 0 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "B5121DCF-4FB85B38-B3B23A89-2248FEBA", "Name": "ClueReceiver", "ValueType": "EPropertyBagPropert` |
| N9 | Check Targeting Data Matches Specific Target | global/cond | 1 | `{"AIController": null, "Assets": [{"AssetPathName": "/Game/AI/StateTrees/Targeting/DA_TargetingConsideration_ClueGiveablePlayer.DA_TargetingConsideration_ClueGiveablePlayer", "SubPathString": ""}]}` |
| N10 | Object Is Valid | global/cond | 2 | `{"InstanceObject": {"ObjectName": "STT_SetClueGivingEnabled_C'ST_ClueGiving:STT_SetClueGivingEnabled_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_ClueGiving.3"}}` |
| N11 | Object Is Valid | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |

## Linked subtrees

- (none)
