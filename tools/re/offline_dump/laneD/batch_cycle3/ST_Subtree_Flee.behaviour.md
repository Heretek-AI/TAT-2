# ST_Subtree_Flee — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_Flee.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=32 transitions=26 nodes=51 (tasks=32 conditions=19) · Params=[]
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root :: STT Try Forget Share Partner" as S0
    state "Flee" as S1
    state "Get Share Target Data :: TATState Tree Task Retrieve Share Target" as S2
    state "Find Guard (Magical Knowledge)" as S3
    state "Extract Magical Knowledge Params :: Extract Scalable Float; Extract Scalable Float" as S4
    state "Run EQS to Find Guard :: Run Env Query" as S5
    state "Set Guard as Partner :: STT Set Share Partner; Set Value (bool)" as S6
    state "Move to Guard :: Move To" as S7
    state "Spotted Guard, Get Help" as S8
    state "Grab Target From Event :: Extract Target From Targeting Group" as S9
    state "Set Guard as Partner :: STT Set Share Partner" as S10
    state "Move To Guard :: Move To" as S11
    state "Set Focus :: Set Focus (Actor); Set Value (bool)" as S12
    state "Share Target :: STT Share Target" as S13
    state "Send event :: TATState Tree Send Event to NPC Share Target" as S14
    state "VO Line :: Request Conditional Voice Line" as S15
    state "Wait for Response :: Delay Task" as S16
    state "Clear Focus And Leave :: Clear Focus" as S17
    state "Dont Move if too close to enemy" as S18
    state "VO Line :: Request Voice Line" as S19
    state "Noise :: Report Noise Event" as S20
    state "Delay :: Delay Task; Apply Gameplay Effect" as S21
    state "Run if not close to enemy" as S22
    state "Run EQS to Find Flee Point :: Run Env Query" as S23
    state "Found Flee Point" as S24
    state "Try Claim Flee Point :: STT Try Claim Contextual Location" as S25
    state "Move to Flee Point :: Move To" as S26
    state "Match Flee Point Rotation :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0})" as S27
    state "Set Contextual Location In Use :: STT Set Contextual Location in Use" as S28
    state "Waiting for time :: Delay Task; Apply Gameplay Effect" as S29
    state "Found No Flee Point" as S30
    state "Wait Forever :: Delay Task; Apply Gameplay Effect; Debug Text Task" as S31

    S1 --> S8 : "OnEvent:StateTreeEvent.TargetChange | N32 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.Ac"
    S1 --> [*] exit : "OnStateCompleted:None"
    S1 --> S22 : "OnEvent:StateTreeEvent.SharePartnerLost | N34 Bool Compare"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> S8 : "OnStateCompleted:None"
    S4 --> S5 : "OnStateCompleted:None"
    S5 --> S6 : "OnStateCompleted:None"
    S6 --> S7 : "OnStateCompleted:None"
    S8 --> S18 : "OnStateCompleted:None"
    S9 --> S10 : "OnStateCompleted:None"
    S10 --> S11 : "OnStateCompleted:None"
    S11 --> S12 : "OnStateCompleted:None"
    S12 --> S13 : "OnStateCompleted:None"
    S13 --> S14 : "OnStateCompleted:None"
    S14 --> S15 : "OnStateCompleted:None"
    S15 --> S16 : "OnStateCompleted:None"
    S16 --> S17 : "OnEvent:StateTreeEvent.ConversationEvent.Response"
    S18 --> S22 : "OnTick:None | N43 Check Distance From Owner Copy"
    S19 --> S20 : "OnStateCompleted:None"
    S20 --> S21 : "OnStateCompleted:None"
    S22 --> S18 : "OnTick:None | N47 Object Is Valid + N48 Check Distance From Owner"
    S23 --> S24 : "OnStateCompleted:None"
    S25 --> S23 : "OnStateFailed:None"
    S26 --> S27 : "OnStateSucceeded:None"
    S26 --> S22 : "OnStateFailed:None"
    S27 --> S28 : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Flee | Spotted Guard, Get Help | OnEvent | StateTreeEvent.TargetChange | N32 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Guard] + N33 STC Has Knowlewdge to Share |
| T1 | Flee | EXIT(65534) | OnStateCompleted | None | — |
| T2 | Flee | Run if not close to enemy | OnEvent | StateTreeEvent.SharePartnerLost | N34 Bool Compare |
| T3 | Get Share Target Data | Find Guard (Magical Knowledge) | OnStateCompleted | None | — |
| T4 | Find Guard (Magical Knowledge) | Spotted Guard, Get Help | OnStateCompleted | None | — |
| T5 | Extract Magical Knowledge Params | Run EQS to Find Guard | OnStateCompleted | None | — |
| T6 | Run EQS to Find Guard | Set Guard as Partner | OnStateCompleted | None | — |
| T7 | Set Guard as Partner | Move to Guard | OnStateCompleted | None | — |
| T8 | Spotted Guard, Get Help | Dont Move if too close to enemy | OnStateCompleted | None | — |
| T9 | Grab Target From Event | Set Guard as Partner | OnStateCompleted | None | — |
| T10 | Set Guard as Partner | Move To Guard | OnStateCompleted | None | — |
| T11 | Move To Guard | Set Focus | OnStateCompleted | None | — |
| T12 | Set Focus | Share Target | OnStateCompleted | None | — |
| T13 | Share Target | Send event | OnStateCompleted | None | — |
| T14 | Send event | VO Line | OnStateCompleted | None | — |
| T15 | VO Line | Wait for Response | OnStateCompleted | None | — |
| T16 | Wait for Response | Clear Focus And Leave | OnEvent | StateTreeEvent.ConversationEvent.Response | — |
| T17 | Dont Move if too close to enemy | Run if not close to enemy | OnTick | None | N43 Check Distance From Owner Copy |
| T18 | VO Line | Noise | OnStateCompleted | None | — |
| T19 | Noise | Delay | OnStateCompleted | None | — |
| T20 | Run if not close to enemy | Dont Move if too close to enemy | OnTick | None | N47 Object Is Valid + N48 Check Distance From Owner |
| T21 | Run EQS to Find Flee Point | Found Flee Point | OnStateCompleted | None | — |
| T22 | Try Claim Flee Point | Run EQS to Find Flee Point | OnStateFailed | None | — |
| T23 | Move to Flee Point | Match Flee Point Rotation | OnStateSucceeded | None | — |
| T24 | Move to Flee Point | Run if not close to enemy | OnStateFailed | None | — |
| T25 | Match Flee Point Rotation | Set Contextual Location In Use | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | STT Try Forget Share Partner | Root | 1 | `{"InstanceObject": {"ObjectName": "STT_TryForgetSharePartner_C'ST_Subtree_Flee:STT_TryForgetSharePartner_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.15"}}` |
| N1 | TATState Tree Task Retrieve Share Target | Get Share Target Data | 4 | `{"AIController": null, "OutShareTargetActor": {"RefAccessIndex": {"Value": 0}}, "OutShareTargetLocation": {"RefAccessIndex": {"Value": 1}}}` |
| N2 | Extract Scalable Float | Extract Magical Knowledge Params | 7 | `{"ScalableFloat": {"Value": 1.0, "Curve": {"CurveTable": {"ObjectName": "CurveTable'CT_AIBehaviorProperties'", "ObjectPath": "/Game/Gameplay/Tuning/CT_AIBehaviorProperties.0"}, "RowName": "MagicKnowledgeRadius_CivilianSe` |
| N3 | Extract Scalable Float | Extract Magical Knowledge Params | 8 | `{"ScalableFloat": {"Value": 1.0, "Curve": {"CurveTable": {"ObjectName": "CurveTable'CT_AIBehaviorProperties'", "ObjectPath": "/Game/Gameplay/Tuning/CT_AIBehaviorProperties.0"}, "RowName": "MagicKnowledgeRadius_CivilianSe` |
| N4 | Run Env Query | Run EQS to Find Guard | 10 | `{"ResultActor": {"RefAccessIndex": {"Value": 4}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N5 | STT Set Share Partner | Set Guard as Partner | 12 | `{"InstanceObject": {"ObjectName": "STT_SetSharePartner_C'ST_Subtree_Flee:STT_SetSharePartner_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.11"}}` |
| N6 | Set Value (bool) | Set Guard as Partner | 13 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 5}}}` |
| N7 | Move To | Move to Guard | 15 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true, ` |
| N8 | Extract Target From Targeting Group | Grab Target From Event | 18 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Guard"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 6}}}` |
| N9 | STT Set Share Partner | Set Guard as Partner | 20 | `{"InstanceObject": {"ObjectName": "STT_SetSharePartner_C'ST_Subtree_Flee:STT_SetSharePartner_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.12"}}` |
| N10 | Move To | Move To Guard | 22 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 100.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true` |
| N11 | Set Focus (Actor) | Set Focus | 24 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_Flee:STT_SetFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.10"}}` |
| N12 | Set Value (bool) | Set Focus | 25 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 7}}}` |
| N13 | STT Share Target | Share Target | 27 | `{"InstanceObject": {"ObjectName": "STT_ShareTarget_C'ST_Subtree_Flee:STT_ShareTarget_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.13"}}` |
| N14 | TATState Tree Send Event to NPC Share Target | Send event | 29 | `{"TargetToShare": null, "SharedTargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "VoiceLineToPlay": {"TagName": "None"}, "DelayBeforeVoiceLine": 2.0, "DelayAfterVoiceLine": 0.0, "AIController": null, "TargetNPC": null, "E` |
| N15 | Request Conditional Voice Line | VO Line | 31 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Subtree_Flee:STT_RequestVOLine_Conditional_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.8"}}` |
| N16 | Delay Task | Wait for Response | 33 | `{"duration": 4.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N17 | Clear Focus | Clear Focus And Leave | 35 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Subtree_Flee:STT_ClearFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.5"}}` |
| N18 | Request Voice Line | VO Line | 38 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Flee:STT_RequestVOLine_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.7"}}` |
| N19 | Report Noise Event | Noise | 40 | `{"InstanceObject": {"ObjectName": "STT_ReportNoise_C'ST_Subtree_Flee:STT_ReportNoise_C_0'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.6"}}` |
| N20 | Delay Task | Delay | 42 | `{"duration": 50.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N21 | Apply Gameplay Effect | Delay | 43 | `{"AIController": null, "GameplayEffectClass": {"ObjectName": "BlueprintGeneratedClass'GE_GrantCowerInfinite_C'", "ObjectPath": "/Game/Gameplay/Combat/Common/GE_GrantCowerInfinite.0"}, "Level": 0.0}` |
| N22 | Run Env Query | Run EQS to Find Flee Point | 46 | `{"ResultActor": {"RefAccessIndex": {"Value": 8}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N23 | STT Try Claim Contextual Location | Try Claim Flee Point | 49 | `{"InstanceObject": {"ObjectName": "STT_TryClaimContextualLocation_C'ST_Subtree_Flee:STT_TryClaimContextualLocation_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.14"}}` |
| N24 | Move To | Move to Flee Point | 51 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true, ` |
| N25 | TATState Tree Task Rotate to Face | Match Flee Point Rotation | 53 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::MatchActorRotation", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "P` |
| N26 | STT Set Contextual Location in Use | Set Contextual Location In Use | 55 | `{"InstanceObject": {"ObjectName": "STT_SetContextualLocationInUse_C'ST_Subtree_Flee:STT_SetContextualLocationInUse_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.9"}}` |
| N27 | Delay Task | Waiting for time | 57 | `{"duration": 20.0, "RandomDeviation": 5.0, "bRunForever": false}` |
| N28 | Apply Gameplay Effect | Waiting for time | 58 | `{"AIController": null, "GameplayEffectClass": {"ObjectName": "BlueprintGeneratedClass'GE_GrantCowerInfinite_C'", "ObjectPath": "/Game/Gameplay/Combat/Common/GE_GrantCowerInfinite.0"}, "Level": 0.0}` |
| N29 | Delay Task | Wait Forever | 61 | `{"duration": 50.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N30 | Apply Gameplay Effect | Wait Forever | 62 | `{"AIController": null, "GameplayEffectClass": {"ObjectName": "BlueprintGeneratedClass'GE_GrantCowerInfinite_C'", "ObjectPath": "/Game/Gameplay/Combat/Common/GE_GrantCowerInfinite.0"}, "Level": 0.0}` |
| N31 | Debug Text Task | Wait Forever | 63 | `{"ReferenceActor": null}` |
| N32 | TATState Tree Condition Main Targeting Group Matches | global/cond | 0 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N33 | STC Has Knowlewdge to Share | global/cond | 1 | `{"InstanceObject": {"ObjectName": "STT_TryForgetSharePartner_C'ST_Subtree_Flee:STT_TryForgetSharePartner_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.15"}}` |
| N34 | Bool Compare | global/cond | 2 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "8D038341-4D5696E4-559D3298-6B328E08", "Name": "TargetActor", "ValueType": "EPropertyBagProperty` |
| N35 | Check Targeting Data Exists for Targeting Group | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N36 | STC Has Knowlewdge to Share | global/cond | 4 | `{"AIController": null, "OutShareTargetActor": {"RefAccessIndex": {"Value": 0}}, "OutShareTargetLocation": {"RefAccessIndex": {"Value": 1}}}` |
| N37 | Object Is Valid | global/cond | 5 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "9E2D3108-458BFB6B-CE1DB886-D13FDB0F", "Name": "GuardActor", "ValueType": "EPropertyBagPropertyT` |
| N38 | Check Targeting Data Exists for Targeting Group | global/cond | 6 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N39 | STC Has Knowlewdge to Share | global/cond | 7 | `{"ScalableFloat": {"Value": 1.0, "Curve": {"CurveTable": {"ObjectName": "CurveTable'CT_AIBehaviorProperties'", "ObjectPath": "/Game/Gameplay/Tuning/CT_AIBehaviorProperties.0"}, "RowName": "MagicKnowledgeRadius_CivilianSe` |
| N40 | Bool Compare | global/cond | 8 | `{"ScalableFloat": {"Value": 1.0, "Curve": {"CurveTable": {"ObjectName": "CurveTable'CT_AIBehaviorProperties'", "ObjectPath": "/Game/Gameplay/Tuning/CT_AIBehaviorProperties.0"}, "RowName": "MagicKnowledgeRadius_CivilianSe` |
| N41 | Object Is Valid | global/cond | 9 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N42 | Check Distance From Owner | global/cond | 10 | `{"ResultActor": {"RefAccessIndex": {"Value": 4}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N43 | Check Distance From Owner Copy | global/cond | 11 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N44 | Object Is Valid | global/cond | 12 | `{"InstanceObject": {"ObjectName": "STT_SetSharePartner_C'ST_Subtree_Flee:STT_SetSharePartner_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.11"}}` |
| N45 | Object Is Valid | global/cond | 13 | `{"ValueToUse": true, "ValueToSet": {"RefAccessIndex": {"Value": 5}}}` |
| N46 | Check Distance From Owner | global/cond | 14 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N47 | Object Is Valid | global/cond | 15 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true, ` |
| N48 | Check Distance From Owner | global/cond | 16 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "319C4703-4B9F4E73-139732AB-33590AA0", "Name": "GuardTarget", "ValueType": "EPropertyBagProperty` |
| N49 | Object Is Valid | global/cond | 17 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N50 | Object Is Valid | global/cond | 18 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Guard"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 6}}}` |

## Linked subtrees

- (none)
