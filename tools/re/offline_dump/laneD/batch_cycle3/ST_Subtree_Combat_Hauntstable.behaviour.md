# ST_Subtree_Combat_Hauntstable — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=22 transitions=21 nodes=27 (tasks=15 conditions=12) · Params=['TargetingTag', 'ShouldCheckIfTargetIdentified']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Grab Target From Event :: Extract Target From Targeting Group" as S1
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Combat)" as S2
    state "Set Blackboard Value :: TATState Tree Task Set Blackboard Actor Value" as S3
    state "Trigger VO :: Request Voice Line" as S4
    state "Chase down player and attempt to DOT them :: STT Get Distance Between Actors" as S5
    state "Handle Ranged Attacks and Melee up close :: Repeatedly Trigger VO" as S6
    state "Decision :: TATState Tree Task Set Combat Target" as S7
    state "Target downed" as S8
    state "VO :: Request Voice Line" as S9
    state "Howl for Help" as S10
    state "Trigger Call for help :: Trigger Gameplay Ability By Class" as S11
    state "Chase Target" as S12
    state "Set Focus :: STT Set Focus" as S13
    state "Move directly to player :: Move To" as S14
    state "Lost Target" as S15
    state "Clear Focus :: Clear Focus" as S16
    state "Lost target VO :: Request Conditional Voice Line" as S17
    state "Grab Last Known Position From Target :: TATState Tree Task Update Knowledge Of Actor" as S18
    state "Find Target after Evasion → ST_Subtree_GeneralInvestigateStim" as S19
    state "Search Around Current Location → ST_Subtree_GeneralInvestigateStim" as S20
    state "Found Target :: Request Conditional Voice Line Copy" as S21

    S0 --> S1 : "OnEvent:StateTreeEvent.TargetChange | N16 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.Ac"
    S1 --> S2 : "OnStateSucceeded:None | N18 Object Is Valid"
    S1 --> [*] fail : "OnStateCompleted:None"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> S4 : "OnStateCompleted:None"
    S4 --> S5 : "OnStateCompleted:None"
    S5 --> [*] exit : "OnStateCompleted:None"
    S5 --> S15 : "OnEvent:StateTreeEvent.TargetChange | N19 Check Targeting Group Matches(AI.Targeting.Actor.Hostile) + N20 TATS"
    S7 --> S15 : "OnTick:None | N21 Check Target Knowledge with Detection + N22 Bool Compare"
    S9 --> [*] exit : "OnStateCompleted:None"
    S10 --> S12 : "OnStateCompleted:None"
    S12 --> S7 : "OnStateCompleted:None"
    S13 --> S14 : "OnStateCompleted:None"
    S14 --> S7 : "OnStateCompleted:None"
    S15 --> S21 : "OnTick:None | N25 Check Target Knowledge with Detection + N26 Check Target Knowledge with Attitude"
    S15 --> [*] exit : "OnStateCompleted:None"
    S16 --> S17 : "OnStateCompleted:None"
    S17 --> S18 : "OnStateCompleted:None"
    S18 --> S19 : "OnStateSucceeded:None"
    S18 --> S20 : "OnStateFailed:None"
    S21 --> S5 : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Root | Grab Target From Event | OnEvent | StateTreeEvent.TargetChange | N16 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile] + N17 Check Targeting Data Exists for Targeting Group |
| T1 | Grab Target From Event | Raise Alertness | OnStateSucceeded | None | N18 Object Is Valid |
| T2 | Grab Target From Event | FAIL(65533) | OnStateCompleted | None | — |
| T3 | Raise Alertness | Set Blackboard Value | OnStateCompleted | None | — |
| T4 | Set Blackboard Value | Trigger VO | OnStateCompleted | None | — |
| T5 | Trigger VO | Chase down player and attempt to DOT them | OnStateCompleted | None | — |
| T6 | Chase down player and attempt to DOT them | EXIT(65534) | OnStateCompleted | None | — |
| T7 | Chase down player and attempt to DOT them | Lost Target | OnEvent | StateTreeEvent.TargetChange | N19 Check Targeting Group Matches[AI.Targeting.Actor.Hostile] + N20 TATState Tree Condition Main Target Matches Actor |
| T8 | Decision | Lost Target | OnTick | None | N21 Check Target Knowledge with Detection + N22 Bool Compare |
| T9 | VO | EXIT(65534) | OnStateCompleted | None | — |
| T10 | Howl for Help | Chase Target | OnStateCompleted | None | — |
| T11 | Chase Target | Decision | OnStateCompleted | None | — |
| T12 | Set Focus | Move directly to player | OnStateCompleted | None | — |
| T13 | Move directly to player | Decision | OnStateCompleted | None | — |
| T14 | Lost Target | Found Target | OnTick | None | N25 Check Target Knowledge with Detection + N26 Check Target Knowledge with Attitude |
| T15 | Lost Target | EXIT(65534) | OnStateCompleted | None | — |
| T16 | Clear Focus | Lost target VO | OnStateCompleted | None | — |
| T17 | Lost target VO | Grab Last Known Position From Target | OnStateCompleted | None | — |
| T18 | Grab Last Known Position From Target | Find Target after Evasion | OnStateSucceeded | None | — |
| T19 | Grab Last Known Position From Target | Search Around Current Location | OnStateFailed | None | — |
| T20 | Found Target | Chase down player and attempt to DOT them | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Extract Target From Targeting Group | Grab Target From Event | 2 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Hostile"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N1 | TATState Tree Task Set Alertness | Raise Alertness | 4 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Combat", "RunUntilAnimationFinished": true}` |
| N2 | TATState Tree Task Set Blackboard Actor Value | Set Blackboard Value | 6 | `{"AIController": null, "Target": null, "BlackboardKeyName": "TargetActor"}` |
| N3 | Request Voice Line | Trigger VO | 8 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Combat_Hauntstable:STT_RequestVOLine_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.4"}}` |
| N4 | STT Get Distance Between Actors | Chase down player and attempt to DOT them | 10 | `{"InstanceObject": {"ObjectName": "STT_GetDistanceBetweenActors_C'ST_Subtree_Combat_Hauntstable:STT_GetDistanceBetweenActors_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.3"}}` |
| N5 | Repeatedly Trigger VO | Handle Ranged Attacks and Melee up close | 12 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Repeating_C'ST_Subtree_Combat_Hauntstable:STT_RequestVOLine_Repeating_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.8"}}` |
| N6 | TATState Tree Task Set Combat Target | Decision | 14 | `{"AIController": null, "Target": null}` |
| N7 | Request Voice Line | VO | 17 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Combat_Hauntstable:STT_RequestVOLine_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.5"}}` |
| N8 | Trigger Gameplay Ability By Class | Trigger Call for help | 20 | `{"AIController": null, "AbilityClassToTrigger": {"ObjectName": "BlueprintGeneratedClass'GA_AlertNearbyAllies_C'", "ObjectPath": "/Game/Gameplay/Abilities/GA_AlertNearbyAllies.0"}, "EndAbilityOnTaskExit": true, "IsFinishe` |
| N9 | STT Set Focus | Set Focus | 23 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_Combat_Hauntstable:STT_SetFocus_C_0'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.9"}}` |
| N10 | Move To | Move directly to player | 25 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true, ` |
| N11 | Clear Focus | Clear Focus | 28 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Subtree_Combat_Hauntstable:STT_ClearFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.2"}}` |
| N12 | Request Conditional Voice Line | Lost target VO | 30 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Subtree_Combat_Hauntstable:STT_RequestVOLine_Conditional_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.6"}}` |
| N13 | TATState Tree Task Update Knowledge Of Actor | Grab Last Known Position From Target | 32 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 1}}}` |
| N14 | Get Actor Location | global/cond | 0 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "F55421F8-4710846F-E79BBA92-5F45F12D", "Name": "TargetActor", "ValueType": "EPropertyBagProperty` |
| N15 | Request Conditional Voice Line Copy | Found Target | 36 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Subtree_Combat_Hauntstable:STT_RequestVOLine_Conditional_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.7"}}` |
| N16 | TATState Tree Condition Main Targeting Group Matches | global/cond | 1 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N17 | Check Targeting Data Exists for Targeting Group | global/cond | 2 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Hostile"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N18 | Object Is Valid | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N19 | Check Targeting Group Matches | global/cond | 4 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Combat", "RunUntilAnimationFinished": true}` |
| N20 | TATState Tree Condition Main Target Matches Actor | global/cond | 5 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N21 | Check Target Knowledge with Detection | global/cond | 6 | `{"AIController": null, "Target": null, "BlackboardKeyName": "TargetActor"}` |
| N22 | Bool Compare | global/cond | 7 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N23 | Check Target Has Gameplay Tag | global/cond | 8 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Combat_Hauntstable:STT_RequestVOLine_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.4"}}` |
| N24 | Check Target Has Gameplay Tag | global/cond | 9 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N25 | Check Target Knowledge with Detection | global/cond | 10 | `{"InstanceObject": {"ObjectName": "STT_GetDistanceBetweenActors_C'ST_Subtree_Combat_Hauntstable:STT_GetDistanceBetweenActors_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_Hauntstable.3"}}` |
| N26 | Check Target Knowledge with Attitude | global/cond | 11 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Vector'", "ObjectPath": "/Script/CoreUObject"}, "ID": "C29099BD-4368A809-A2D484AA-507C91FE", "Name": "RangedAttackLocation", "ValueType": "EProp` |

## Linked subtrees

- S19 `Find Target after Evasion` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S20 `Search Around Current Location` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
