# ST_Subtree_Combat — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_Combat.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=52 transitions=57 nodes=73 (tasks=36 conditions=37) · Params=['TargetingTag', 'ShouldCheckIfTargetIdentified']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Grab Target From Event :: Extract Target From Targeting Group" as S1
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Combat)" as S2
    state "Set Blackboard Value :: TATState Tree Task Set Blackboard Actor Value" as S3
    state "Trigger VO :: Request Voice Line" as S4
    state "Register for reaction role :: Register for Reaction Role" as S5
    state "Extract Reaction Role from Event :: Extract Reaction Role" as S6
    state "Chaser" as S7
    state "Handle Ranged Attacks and Melee up close :: Repeatedly Trigger VO" as S8
    state "Decision :: TATState Tree Task Set Combat Target" as S9
    state "Target downed" as S10
    state "VO :: Request Voice Line" as S11
    state "Staggered :: TATState Tree Task Wait for Applied Tags" as S12
    state "Set Focus :: STT Set Focus" as S13
    state "Run EQS :: Run Env Query" as S14
    state "Move to position where player is visible :: Move To" as S15
    state "Move directly to player :: Move To" as S16
    state "Clear Focus :: Clear Focus" as S17
    state "Combat Actions" as S18
    state "Equip Weapon :: STT Equip Unequip" as S19
    state "Wait for Ongoing Attacks to Finish :: TATState Tree Task Wait for Applied Tags" as S20
    state "Ranged Attack :: Trigger ability via Gameplay Tag and Wait" as S21
    state "Light Attack → ST_Subtree_Combat_ActivateAttack" as S22
    state "Fallback Behavior" as S23
    state "Has No Path to Target" as S24
    state "Trigger VO :: Request Voice Line" as S25
    state "Wait for Ongoing Attacks to Finish :: TATState Tree Task Wait for Applied Tags" as S26
    state "Can See Target" as S27
    state "Ranged Attack :: Trigger ability via Gameplay Tag and Wait" as S28
    state "Cant See Target" as S29
    state "Set Last Seen Location :: TATState Tree Task Update Knowledge Of Actor" as S30
    state "Set Position in Blackboard :: TATState Tree Task Set Blackboard Value" as S31
    state "Run EQS :: Run Env Query" as S32
    state "Move To :: Move To" as S33
    state "Ranged" as S34
    state "Set Focus To Target :: STT Set Focus" as S35
    state "Decisions" as S36
    state "Equip Weapon :: STT Equip Unequip" as S37
    state "Ranged Attack :: Trigger ability via Gameplay Tag and Wait" as S38
    state "Staggered :: TATState Tree Task Wait for Applied Tags" as S39
    state "Lost Target - Reset" as S40
    state "Clear Focus :: Clear Focus" as S41
    state "Lost target VO :: Request Conditional Voice Line" as S42
    state "Lost Target" as S43
    state "Clear Focus :: Clear Focus" as S44
    state "Lost target VO :: Request Conditional Voice Line" as S45
    state "Grab Last Known Position From Target :: TATState Tree Task Update Knowledge Of Actor" as S46
    state "Activate an alarm → ST_Subtree_TryActivateAlarm" as S47
    state "Find Target after Evasion → ST_Subtree_GeneralInvestigateStim" as S48
    state "Set Location as current position :: Get Location From Actor" as S49
    state "Search Around Current Location → ST_Subtree_GeneralInvestigateStim" as S50
    state "Found Target :: Request Conditional Voice Line Copy" as S51

    S0 --> S1 : "OnEvent:StateTreeEvent.TargetChange | N36 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.Ac"
    S1 --> S2 : "OnStateSucceeded:None | N38 Object Is Valid"
    S1 --> [*] fail : "OnStateCompleted:None"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> S4 : "OnStateCompleted:None"
    S4 --> S5 : "OnStateCompleted:None"
    S5 --> S6 : "OnEvent:StateTreeEvent.ReactionRoleChange"
    S5 --> [*] fail : "OnTick:None | N39 Object Equals"
    S6 --> S7 : "OnStateCompleted:None"
    S7 --> [*] exit : "OnStateCompleted:None"
    S7 --> S43 : "OnEvent:StateTreeEvent.TargetChange | N42 Check Targeting Group Matches(AI.Targeting.Actor.Hostile) + N43 TATS"
    S9 --> S43 : "OnTick:None | N44 Check Target Knowledge with Detection + N45 Bool Compare"
    S11 --> [*] exit : "OnStateCompleted:None"
    S12 --> S9 : "OnStateCompleted:None"
    S13 --> S18 : "OnStateCompleted:None | N49 Check Targeting Data Matches Visibility + N50 Check Distance From Owner"
    S13 --> S14 : "OnStateCompleted:None"
    S14 --> S15 : "OnStateSucceeded:None"
    S14 --> S16 : "OnStateFailed:None"
    S15 --> S18 : "OnTick:None | N51 Check Targeting Data Matches Visibility + N52 Check Distance From Owner"
    S15 --> S18 : "OnStateCompleted:None"
    S16 --> S18 : "OnTick:None | N53 Check Targeting Data Matches Visibility + N54 Check Distance From Owner"
    S16 --> S18 : "OnStateCompleted:None"
    S17 --> S9 : "OnStateCompleted:None"
    S18 --> S17 : "OnTick:None | N55 Check Targeting Data Matches Visibility + N56 Check Distance From Owner"
    S19 --> S9 : "OnStateCompleted:None"
    S20 --> S9 : "OnStateCompleted:None"
    S21 --> S9 : "OnStateCompleted:None"
    S22 --> S20 : "OnStateCompleted:None | N61 Check Target Has Gameplay Tag(Combat.Attack.IsAttacking)"
    S22 --> S9 : "OnStateCompleted:None"
    S23 --> S9 : "OnStateCompleted:None"
    S24 --> S7 : "OnStateCompleted:None"
    S25 --> S26 : "OnStateCompleted:None"
    S26 --> S27 : "OnStateCompleted:None"
    S28 --> S7 : "OnStateCompleted:None"
    S30 --> S31 : "OnStateCompleted:None"
    S31 --> S32 : "OnStateCompleted:None"
    S32 --> S33 : "OnStateCompleted:None"
    S33 --> S24 : "OnStateCompleted:None"
    S34 --> S40 : "OnEvent:StateTreeEvent.TargetChange | N66 Check Targeting Group Matches(AI.Targeting.Actor.Hostile) + N67 TATS"
    S34 --> [*] exit : "OnStateCompleted:None"
    S35 --> S36 : "OnStateCompleted:None"
    S37 --> S36 : "OnStateCompleted:None"
    S38 --> S36 : "OnStateCompleted:None"
    S39 --> S36 : "OnStateCompleted:None"
    S41 --> S42 : "OnStateCompleted:None"
    S43 --> S51 : "OnTick:None | N70 Check Target Knowledge with Detection + N71 Check Target Knowledge with Attitude"
    S43 --> [*] exit : "OnStateCompleted:None"
    S43 --> [*] exit : "OnTick:None | N72 Object Equals"
    S44 --> S45 : "OnStateCompleted:None"
    S45 --> S46 : "OnStateCompleted:None"
    S46 --> S48 : "OnStateSucceeded:None"
    S46 --> S49 : "OnStateFailed:None"
    S47 --> S48 : "OnStateCompleted:None"
    S48 --> [*] exit : "OnStateCompleted:None"
    S49 --> S50 : "OnStateCompleted:None"
    S50 --> [*] exit : "OnStateCompleted:None"
    S51 --> S5 : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Root | Grab Target From Event | OnEvent | StateTreeEvent.TargetChange | N36 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile] + N37 Check Targeting Data Exists for Targeting Group |
| T1 | Grab Target From Event | Raise Alertness | OnStateSucceeded | None | N38 Object Is Valid |
| T2 | Grab Target From Event | FAIL(65533) | OnStateCompleted | None | — |
| T3 | Raise Alertness | Set Blackboard Value | OnStateCompleted | None | — |
| T4 | Set Blackboard Value | Trigger VO | OnStateCompleted | None | — |
| T5 | Trigger VO | Register for reaction role | OnStateCompleted | None | — |
| T6 | Register for reaction role | Extract Reaction Role from Event | OnEvent | StateTreeEvent.ReactionRoleChange | — |
| T7 | Register for reaction role | FAIL(65533) | OnTick | None | N39 Object Equals |
| T8 | Extract Reaction Role from Event | Chaser | OnStateCompleted | None | — |
| T9 | Chaser | EXIT(65534) | OnStateCompleted | None | — |
| T10 | Chaser | Lost Target | OnEvent | StateTreeEvent.TargetChange | N42 Check Targeting Group Matches[AI.Targeting.Actor.Hostile] + N43 TATState Tree Condition Main Target Matches Actor |
| T11 | Decision | Lost Target | OnTick | None | N44 Check Target Knowledge with Detection + N45 Bool Compare |
| T12 | VO | EXIT(65534) | OnStateCompleted | None | — |
| T13 | Staggered | Decision | OnStateCompleted | None | — |
| T14 | Set Focus | Combat Actions | OnStateCompleted | None | N49 Check Targeting Data Matches Visibility + N50 Check Distance From Owner |
| T15 | Set Focus | Run EQS | OnStateCompleted | None | — |
| T16 | Run EQS | Move to position where player is visible | OnStateSucceeded | None | — |
| T17 | Run EQS | Move directly to player | OnStateFailed | None | — |
| T18 | Move to position where player is visible | Combat Actions | OnTick | None | N51 Check Targeting Data Matches Visibility + N52 Check Distance From Owner |
| T19 | Move to position where player is visible | Combat Actions | OnStateCompleted | None | — |
| T20 | Move directly to player | Combat Actions | OnTick | None | N53 Check Targeting Data Matches Visibility + N54 Check Distance From Owner |
| T21 | Move directly to player | Combat Actions | OnStateCompleted | None | — |
| T22 | Clear Focus | Decision | OnStateCompleted | None | — |
| T23 | Combat Actions | Clear Focus | OnTick | None | N55 Check Targeting Data Matches Visibility + N56 Check Distance From Owner |
| T24 | Equip Weapon | Decision | OnStateCompleted | None | — |
| T25 | Wait for Ongoing Attacks to Finish | Decision | OnStateCompleted | None | — |
| T26 | Ranged Attack | Decision | OnStateCompleted | None | — |
| T27 | Light Attack | Wait for Ongoing Attacks to Finish | OnStateCompleted | None | N61 Check Target Has Gameplay Tag[Combat.Attack.IsAttacking] |
| T28 | Light Attack | Decision | OnStateCompleted | None | — |
| T29 | Fallback Behavior | Decision | OnStateCompleted | None | — |
| T30 | Has No Path to Target | Chaser | OnStateCompleted | None | — |
| T31 | Trigger VO | Wait for Ongoing Attacks to Finish | OnStateCompleted | None | — |
| T32 | Wait for Ongoing Attacks to Finish | Can See Target | OnStateCompleted | None | — |
| T33 | Ranged Attack | Chaser | OnStateCompleted | None | — |
| T34 | Set Last Seen Location | Set Position in Blackboard | OnStateCompleted | None | — |
| T35 | Set Position in Blackboard | Run EQS | OnStateCompleted | None | — |
| T36 | Run EQS | Move To | OnStateCompleted | None | — |
| T37 | Move To | Has No Path to Target | OnStateCompleted | None | — |
| T38 | Ranged | Lost Target - Reset | OnEvent | StateTreeEvent.TargetChange | N66 Check Targeting Group Matches[AI.Targeting.Actor.Hostile] + N67 TATState Tree Condition Main Target Matches Actor |
| T39 | Ranged | EXIT(65534) | OnStateCompleted | None | — |
| T40 | Set Focus To Target | Decisions | OnStateCompleted | None | — |
| T41 | Equip Weapon | Decisions | OnStateCompleted | None | — |
| T42 | Ranged Attack | Decisions | OnStateCompleted | None | — |
| T43 | Staggered | Decisions | OnStateCompleted | None | — |
| T44 | Clear Focus | Lost target VO | OnStateCompleted | None | — |
| T45 | Lost Target | Found Target | OnTick | None | N70 Check Target Knowledge with Detection + N71 Check Target Knowledge with Attitude |
| T46 | Lost Target | EXIT(65534) | OnStateCompleted | None | — |
| T47 | Lost Target | EXIT(65534) | OnTick | None | N72 Object Equals |
| T48 | Clear Focus | Lost target VO | OnStateCompleted | None | — |
| T49 | Lost target VO | Grab Last Known Position From Target | OnStateCompleted | None | — |
| T50 | Grab Last Known Position From Target | Find Target after Evasion | OnStateSucceeded | None | — |
| T51 | Grab Last Known Position From Target | Set Location as current position | OnStateFailed | None | — |
| T52 | Activate an alarm | Find Target after Evasion | OnStateCompleted | None | — |
| T53 | Find Target after Evasion | EXIT(65534) | OnStateCompleted | None | — |
| T54 | Set Location as current position | Search Around Current Location | OnStateCompleted | None | — |
| T55 | Search Around Current Location | EXIT(65534) | OnStateCompleted | None | — |
| T56 | Found Target | Register for reaction role | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Extract Target From Targeting Group | Grab Target From Event | 2 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Hostile"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N1 | TATState Tree Task Set Alertness | Raise Alertness | 4 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Combat", "RunUntilAnimationFinished": true}` |
| N2 | TATState Tree Task Set Blackboard Actor Value | Set Blackboard Value | 6 | `{"AIController": null, "Target": null, "BlackboardKeyName": "TargetActor"}` |
| N3 | Request Voice Line | Trigger VO | 8 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Combat:STT_RequestVOLine_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.9"}}` |
| N4 | Register for Reaction Role | Register for reaction role | 10 | `{"AIController": null, "ReactingToStim": {"RefAccessIndex": {"Value": 0}}, "AllowToRunIfNoEventConfigExists": true, "ResultRegisteredRoleTag": {"RefAccessIndex": {"Value": 1}}}` |
| N5 | Extract Reaction Role | Extract Reaction Role from Event | 12 | `{"ResultRegisteredRoleTag": {"RefAccessIndex": {"Value": 1}}}` |
| N6 | Repeatedly Trigger VO | Handle Ranged Attacks and Melee up close | 15 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Repeating_C'ST_Subtree_Combat:STT_RequestVOLine_Repeating_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.15"}}` |
| N7 | TATState Tree Task Set Combat Target | Decision | 17 | `{"AIController": null, "Target": null}` |
| N8 | Request Voice Line | VO | 20 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Combat:STT_RequestVOLine_C_4'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.10"}}` |
| N9 | TATState Tree Task Wait for Applied Tags | Staggered | 22 | `{"AIPawn": null, "TagsToWaitFor": ["Status.CombatDisabled"], "WaitForTypePerTag": "ETATStateTreeTaskWaitForType::TagsRemoved_All"}` |
| N10 | STT Set Focus | Set Focus | 24 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_Combat:STT_SetFocus_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.16"}}` |
| N11 | Run Env Query | Run EQS | 26 | `{"Result": {"RefAccessIndex": {"Value": 2}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "EnvQuery'EQS_FindRangedAttackLocation'", "ObjectPath": "/Game/AI/EQS/EnvironmentQuery/EQS_FindRangedAttackLocation.0"}, "Q` |
| N12 | Move To | Move to position where player is visible | 28 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 10.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true,` |
| N13 | Move To | Move directly to player | 30 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true, ` |
| N14 | Clear Focus | Clear Focus | 32 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Subtree_Combat:STT_ClearFocus_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.4"}}` |
| N15 | STT Equip Unequip | Equip Weapon | 35 | `{"InstanceObject": {"ObjectName": "STT_EquipUnequip_C'ST_Subtree_Combat:STT_EquipUnequip_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.7"}}` |
| N16 | TATState Tree Task Wait for Applied Tags | Wait for Ongoing Attacks to Finish | 37 | `{"AIPawn": null, "TagsToWaitFor": ["Combat.Attack.IsAttacking"], "WaitForTypePerTag": "ETATStateTreeTaskWaitForType::TagsRemoved_All"}` |
| N17 | Trigger ability via Gameplay Tag and Wait | Ranged Attack | 39 | `{"InstanceObject": {"ObjectName": "STT_TriggerGameplayAbilityWithEvent_C'ST_Subtree_Combat:STT_TriggerGameplayAbilityWithEvent_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.18"}}` |
| N18 | Request Voice Line | Trigger VO | 44 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Combat:STT_RequestVOLine_C_5'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.11"}}` |
| N19 | TATState Tree Task Wait for Applied Tags | Wait for Ongoing Attacks to Finish | 46 | `{"AIPawn": null, "TagsToWaitFor": ["Combat.Attack.IsAttacking"], "WaitForTypePerTag": "ETATStateTreeTaskWaitForType::TagsRemoved_All"}` |
| N20 | Trigger ability via Gameplay Tag and Wait | Ranged Attack | 49 | `{"InstanceObject": {"ObjectName": "STT_TriggerGameplayAbilityWithEvent_C'ST_Subtree_Combat:STT_TriggerGameplayAbilityWithEvent_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.19"}}` |
| N21 | TATState Tree Task Update Knowledge Of Actor | Set Last Seen Location | 52 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 3}}}` |
| N22 | TATState Tree Task Set Blackboard Value | Set Position in Blackboard | 54 | `{"AIController": null, "Location": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "BlackboardKeyName": "TargetLocation"}` |
| N23 | Run Env Query | Run EQS | 56 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 4}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N24 | Move To | Move To | 58 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true, ` |
| N25 | STT Set Focus | Set Focus To Target | 61 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_Combat:STT_SetFocus_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.17"}}` |
| N26 | STT Equip Unequip | Equip Weapon | 64 | `{"InstanceObject": {"ObjectName": "STT_EquipUnequip_C'ST_Subtree_Combat:STT_EquipUnequip_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.8"}}` |
| N27 | Trigger ability via Gameplay Tag and Wait | Ranged Attack | 66 | `{"InstanceObject": {"ObjectName": "STT_TriggerGameplayAbilityWithEvent_C'ST_Subtree_Combat:STT_TriggerGameplayAbilityWithEvent_C_4'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.20"}}` |
| N28 | TATState Tree Task Wait for Applied Tags | Staggered | 68 | `{"AIPawn": null, "TagsToWaitFor": ["Status.CombatDisabled"], "WaitForTypePerTag": "ETATStateTreeTaskWaitForType::TagsRemoved_All"}` |
| N29 | Clear Focus | Clear Focus | 71 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Subtree_Combat:STT_ClearFocus_C_4'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.5"}}` |
| N30 | Request Conditional Voice Line | Lost target VO | 73 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Subtree_Combat:STT_RequestVOLine_Conditional_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.12"}}` |
| N31 | Clear Focus | Clear Focus | 76 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Subtree_Combat:STT_ClearFocus_C_5'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.6"}}` |
| N32 | Request Conditional Voice Line | Lost target VO | 78 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Subtree_Combat:STT_RequestVOLine_Conditional_C_4'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.13"}}` |
| N33 | TATState Tree Task Update Knowledge Of Actor | Grab Last Known Position From Target | 80 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 5}}}` |
| N34 | Get Location From Actor | Set Location as current position | 84 | `{"AIController": null, "OutLocation": {"RefAccessIndex": {"Value": 5}}}` |
| N35 | Request Conditional Voice Line Copy | Found Target | 87 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Subtree_Combat:STT_RequestVOLine_Conditional_C_5'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.14"}}` |
| N36 | TATState Tree Condition Main Targeting Group Matches | global/cond | 0 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "F55421F8-4710846F-E79BBA92-5F45F12D", "Name": "TargetActor", "ValueType": "EPropertyBagProperty` |
| N37 | Check Targeting Data Exists for Targeting Group | global/cond | 1 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N38 | Object Is Valid | global/cond | 2 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Hostile"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N39 | Object Equals | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N40 | Has Tag | global/cond | 4 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Combat", "RunUntilAnimationFinished": true}` |
| N41 | Check Gameplay Tag Is Valid | global/cond | 5 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N42 | Check Targeting Group Matches | global/cond | 6 | `{"AIController": null, "Target": null, "BlackboardKeyName": "TargetActor"}` |
| N43 | TATState Tree Condition Main Target Matches Actor | global/cond | 7 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N44 | Check Target Knowledge with Detection | global/cond | 8 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Combat:STT_RequestVOLine_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.9"}}` |
| N45 | Bool Compare | global/cond | 9 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N46 | Check Target Has Gameplay Tag | global/cond | 10 | `{"AIController": null, "ReactingToStim": {"RefAccessIndex": {"Value": 0}}, "AllowToRunIfNoEventConfigExists": true, "ResultRegisteredRoleTag": {"RefAccessIndex": {"Value": 1}}}` |
| N47 | Check Target Has Gameplay Tag | global/cond | 11 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N48 | Check Target Has Gameplay Tag | global/cond | 12 | `{"ResultRegisteredRoleTag": {"RefAccessIndex": {"Value": 1}}}` |
| N49 | Check Targeting Data Matches Visibility | global/cond | 13 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N50 | Check Distance From Owner | global/cond | 14 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Vector'", "ObjectPath": "/Script/CoreUObject"}, "ID": "C29099BD-4368A809-A2D484AA-507C91FE", "Name": "RangedAttackLocation", "ValueType": "EProp` |
| N51 | Check Targeting Data Matches Visibility | global/cond | 15 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Repeating_C'ST_Subtree_Combat:STT_RequestVOLine_Repeating_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.15"}}` |
| N52 | Check Distance From Owner | global/cond | 16 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N53 | Check Targeting Data Matches Visibility | global/cond | 17 | `{"AIController": null, "Target": null}` |
| N54 | Check Distance From Owner | global/cond | 18 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N55 | Check Targeting Data Matches Visibility | global/cond | 19 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N56 | Check Distance From Owner | global/cond | 20 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_Combat:STT_RequestVOLine_C_4'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.10"}}` |
| N57 | STC Has Equipment | global/cond | 21 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N58 | Check Target Has Gameplay Tag | global/cond | 22 | `{"AIPawn": null, "TagsToWaitFor": ["Status.CombatDisabled"], "WaitForTypePerTag": "ETATStateTreeTaskWaitForType::TagsRemoved_All"}` |
| N59 | Check Distance From Owner | global/cond | 23 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N60 | Check Distance From Owner | global/cond | 24 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_Combat:STT_SetFocus_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.16"}}` |
| N61 | Check Target Has Gameplay Tag | global/cond | 25 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N62 | Check Target Has Gameplay Tag | global/cond | 26 | `{"Result": {"RefAccessIndex": {"Value": 2}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "EnvQuery'EQS_FindRangedAttackLocation'", "ObjectPath": "/Game/AI/EQS/EnvironmentQuery/EQS_FindRangedAttackLocation.0"}, "Q` |
| N63 | Check Targeting Data Matches Visibility | global/cond | 27 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N64 | Check Targeting Data Matches Visibility Copy | global/cond | 28 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 10.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true,` |
| N65 | Has Tag | global/cond | 29 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N66 | Check Targeting Group Matches | global/cond | 30 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true, ` |
| N67 | TATState Tree Condition Main Target Matches Actor | global/cond | 31 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N68 | STC Has Equipment | global/cond | 32 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Subtree_Combat:STT_ClearFocus_C_3'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.4"}}` |
| N69 | Check Target Has Gameplay Tag | global/cond | 33 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N70 | Check Target Knowledge with Detection | global/cond | 34 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N71 | Check Target Knowledge with Attitude | global/cond | 35 | `{"InstanceObject": {"ObjectName": "STT_EquipUnequip_C'ST_Subtree_Combat:STT_EquipUnequip_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.7"}}` |
| N72 | Object Equals | global/cond | 36 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |

## Linked subtrees

- S22 `Light Attack` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_ActivateAttack.0` present=True
- S47 `Activate an alarm` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_TryActivateAlarm.0` present=True
- S48 `Find Target after Evasion` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S50 `Search Around Current Location` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
