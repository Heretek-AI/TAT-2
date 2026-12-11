# ST_Civilian — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/ST_Civilian.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=73 transitions=82 nodes=90 (tasks=47 conditions=43) · Params=[]
Flags: ['NO-PARAMETERS']

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root :: Add Targeting Groups" as S0
    state "Reset Focus :: Clear Focus" as S1
    state "Neutral Behaviors" as S2
    state "Clue Giving → ST_ClueGiving" as S3
    state "Patrolling → ST_Patrol" as S4
    state "React to Incorrect or Broken Object" as S5
    state "Grab Target From Event :: TATState Tree Task Extract Main Target Data from Event" as S6
    state "Grab Last Known Position From Target :: TATState Tree Task Update Knowledge Of Actor" as S7
    state "Reactions" as S8
    state "Broken Object" as S9
    state "VO Line :: Request Conditional Voice Line" as S10
    state "Look At :: Set Focus (Actor)" as S11
    state "Delay :: Delay Task" as S12
    state "Clear Focus :: Clear Focus" as S13
    state "VO Line :: Request Conditional Voice Line" as S14
    state "Remember the broken object so we don't trigger again :: TATState Tree Task Set Individual Knowledge" as S15
    state "Incorrect Object State" as S16
    state "VO Line :: Request Voice Line" as S17
    state "Move to and Use Smart Object :: STT Use Smart Object with Target Actor" as S18
    state "VO Line :: Request Voice Line" as S19
    state "Return Loot" as S20
    state "Find a place to return the loot :: Run Env Query" as S21
    state "Move to and Use Smart Object :: STT Use Smart Object with Target Slot Handle" as S22
    state "React to Spotting Loot" as S23
    state "Get Target :: TATState Tree Task Extract Main Target Data from Event" as S24
    state "Collect Loot :: STT Use Smart Object with Target Actor" as S25
    state "React to Stims (Civilian) → ST_InvestigateStims_Civilian" as S26
    state "React to Intruder (Almost Spotted)" as S27
    state "Grab Target From Event :: Extract Target From Targeting Group" as S28
    state "Grab Last Known Position From Target :: TATState Tree Task Update Knowledge Of Actor" as S29
    state "Try Find Intruder" as S30
    state "Set Focus :: Set Focus (Location)" as S31
    state "VO Line :: Request Voice Line" as S32
    state "Delay :: Delay Task" as S33
    state "Clear Focus :: Clear Focus" as S34
    state "Move to intruder → ST_Subtree_GeneralInvestigateStim" as S35
    state "Set Attitude To Hostile - From Spotted :: Set Individual Attitude To Target" as S36
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S37
    state "Delay :: Delay Task" as S38
    state "React to Intruder (Spotted)" as S39
    state "Grab Target From Event :: Extract Target From Targeting Group" as S40
    state "Grab Last Known Position From Target :: Set Focus (Actor)" as S41
    state "VO Line :: Request Voice Line" as S42
    state "Set Attitude To Hostile :: Set Individual Attitude To Target" as S43
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S44
    state "Delay :: Delay Task" as S45
    state "React to Damage" as S46
    state "Set Stim Location From Event :: TATState Tree Task Extract Stim Data from Event" as S47
    state "Extract Stim Location :: TATState Tree Task Update Knowledge Of Actor" as S48
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S49
    state "Look At Location :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0})" as S50
    state "Trigger VO :: Request Voice Line" as S51
    state "Wait for Turn to Finish :: Delay Task" as S52
    state "Try to Find Culprit :: Run Env Query" as S53
    state "Culprit Found" as S54
    state "Set Attitude To Hostile :: Set Individual Attitude To Target" as S55
    state "Trigger Flee → ST_TriggerFlee_Civilian" as S56
    state "Culprit Not Found" as S57
    state "Trigger Flee → ST_TriggerFlee_Civilian" as S58
    state "Spotted a hostile player" as S59
    state "Grab Target From Event :: Extract Target From Targeting Group" as S60
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Combat)" as S61
    state "Trigger Flee → ST_TriggerFlee_Civilian" as S62
    state "Flee Behavior → ST_Subtree_Flee" as S63
    state "In Smoke" as S64
    state "Trigger In Smoke Ability :: Trigger Gameplay Ability By Class" as S65
    state "Grab Location to Remember :: Get Location From Actor" as S66
    state "Flee Behavior → ST_Subtree_Flee" as S67
    state "Unconcious" as S68
    state "Clear Focus :: Clear Focus" as S69
    state "Wait for Conscious :: Delay Task" as S70
    state "Grab Location to Remember :: Get Location From Actor" as S71
    state "Flee Behavior → ST_TriggerFlee_Civilian" as S72

    S0 --> S64 : "OnEvent:StateTreeEvent.GameplayTagChange | N47 Check Gameplay Tag Event Matches(Status.InSmoke) + N48 Check Ta"
    S0 --> S68 : "OnEvent:StateTreeEvent.GameplayTagChange | N49 Check Gameplay Tag Event Matches(Condition.Negative)"
    S0 --> S63 : "OnEvent:StateTreeEvent.Civilian.Flee"
    S1 --> S20 : "OnStateCompleted:None | N50 Is Carrying Major Loot"
    S1 --> S2 : "OnStateCompleted:None"
    S2 --> S46 : "OnEvent:StateTreeEvent.StimChange | N51 Check Stim Event Matches"
    S2 --> S26 : "OnEvent:StateTreeEvent.StimChange"
    S2 --> S59 : "OnEvent:StateTreeEvent.TargetChange | N52 TATState Tree Condition Main Target Matches Detection + N53 TATState"
    S2 --> S27 : "OnEvent:StateTreeEvent.TargetChange | N54 TATState Tree Condition Main Target Matches Detection + N55 TATState"
    S2 --> S39 : "OnEvent:StateTreeEvent.TargetChange | N56 TATState Tree Condition Main Target Matches Detection + N57 TATState"
    S2 --> S5 : "OnEvent:StateTreeEvent.TargetChange | N58 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.Ac"
    S2 --> S3 : "OnEvent:StateTreeEvent.ClueChange | N59 Check Linked State Is Active + N60 STC Has Clue"
    S5 --> S46 : "OnEvent:StateTreeEvent.StimChange | N62 Check Stim Event Matches"
    S5 --> S59 : "OnEvent:StateTreeEvent.TargetChange | N63 TATState Tree Condition Main Target Matches Detection + N64 TATState"
    S5 --> S27 : "OnEvent:StateTreeEvent.TargetChange | N65 TATState Tree Condition Main Target Matches Detection + N66 TATState"
    S5 --> S26 : "OnEvent:StateTreeEvent.StimChange"
    S5 --> S0 : "OnStateCompleted:None"
    S6 --> S7 : "OnStateCompleted:None"
    S7 --> S8 : "OnStateCompleted:None"
    S10 --> S11 : "OnStateCompleted:None"
    S11 --> S12 : "OnStateCompleted:None"
    S12 --> S13 : "OnStateCompleted:None"
    S13 --> S14 : "OnStateCompleted:None"
    S14 --> S15 : "OnStateCompleted:None"
    S17 --> S18 : "OnStateCompleted:None"
    S18 --> S19 : "OnStateCompleted:None"
    S20 --> S59 : "OnEvent:StateTreeEvent.TargetChange | N69 TATState Tree Condition Main Target Matches Detection + N70 TATState"
    S20 --> S27 : "OnEvent:StateTreeEvent.TargetChange | N71 TATState Tree Condition Main Target Matches Detection + N72 TATState"
    S20 --> S26 : "OnEvent:StateTreeEvent.StimChange"
    S20 --> S0 : "OnStateCompleted:None"
    S21 --> S22 : "OnStateCompleted:None"
    S23 --> S59 : "OnEvent:StateTreeEvent.TargetChange | N73 TATState Tree Condition Main Target Matches Detection + N74 TATState"
    S23 --> S27 : "OnEvent:StateTreeEvent.TargetChange | N75 TATState Tree Condition Main Target Matches Detection + N76 TATState"
    S23 --> S26 : "OnEvent:StateTreeEvent.StimChange"
    S23 --> S0 : "OnStateCompleted:None"
    S24 --> S25 : "OnStateCompleted:None"
    S25 --> S20 : "OnStateCompleted:None"
    S26 --> S59 : "OnEvent:StateTreeEvent.TargetChange | N77 TATState Tree Condition Main Target Matches Detection + N78 TATState"
    S26 --> S27 : "OnEvent:StateTreeEvent.TargetChange | N79 TATState Tree Condition Main Target Matches Detection + N80 TATState"
    S26 --> S26 : "OnEvent:StateTreeEvent.StimChange"
    S26 --> S0 : "OnStateCompleted:None"
    S26 --> S46 : "OnEvent:StateTreeEvent.StimChange | N81 Check Stim Event Matches"
    S27 --> S0 : "OnStateCompleted:None"
    S27 --> S36 : "OnTick:None | N82 TATState Tree Condition Target Detection"
    S27 --> S59 : "OnEvent:StateTreeEvent.TargetChange | N83 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.Ac"
    S27 --> S46 : "OnEvent:StateTreeEvent.StimChange | N84 Check Stim Event Matches"
    S28 --> S29 : "OnStateCompleted:None"
    S29 --> S30 : "OnStateCompleted:None"
    S30 --> S36 : "OnTick:None | N85 TATState Tree Condition Target Detection"
    S31 --> S32 : "OnStateCompleted:None"
    S32 --> S33 : "OnStateCompleted:None"
    S33 --> S34 : "OnStateCompleted:None"
    S34 --> S35 : "OnStateCompleted:None"
    S35 --> S0 : "OnStateCompleted:None"
    S36 --> S37 : "OnStateCompleted:None"
    S37 --> S38 : "OnStateCompleted:None"
    S38 --> S0 : "OnStateCompleted:None"
    S39 --> S0 : "OnStateCompleted:None"
    S39 --> S59 : "OnEvent:StateTreeEvent.TargetChange | N86 TATState Tree Condition Main Target Matches Detection"
    S39 --> S46 : "OnEvent:StateTreeEvent.StimChange | N87 Check Stim Event Matches"
    S40 --> S41 : "OnStateCompleted:None"
    S41 --> S42 : "OnStateCompleted:None"
    S42 --> S43 : "OnStateCompleted:None"
    S43 --> S44 : "OnStateCompleted:None"
    S44 --> S45 : "OnStateCompleted:None"
    S45 --> S0 : "OnStateCompleted:None"
    S47 --> S48 : "OnStateCompleted:None"
    S48 --> S49 : "OnStateCompleted:None"
    S49 --> S50 : "OnStateCompleted:None"
    S50 --> S53 : "OnStateCompleted:None"
    S51 --> S52 : "OnStateCompleted:None"
    S53 --> S54 : "OnStateSucceeded:None"
    S53 --> S57 : "OnStateFailed:None"
    S55 --> S56 : "OnStateCompleted:None"
    S59 --> S0 : "OnStateCompleted:None"
    S60 --> S61 : "OnStateCompleted:None"
    S61 --> S62 : "OnStateCompleted:None"
    S65 --> S66 : "OnEvent:StateTreeEvent.GameplayTagChange | N88 Check Gameplay Tag Event Matches(Status.InSmoke)"
    S66 --> S67 : "OnStateCompleted:None"
    S69 --> S70 : "OnStateCompleted:None"
    S70 --> S71 : "OnEvent:StateTreeEvent.GameplayTagChange | N89 Check Gameplay Tag Event Matches(Condition.Negative)"
    S71 --> S72 : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Root | In Smoke | OnEvent | StateTreeEvent.GameplayTagChange | N47 Check Gameplay Tag Event Matches[Status.InSmoke] + N48 Check Target Has Gameplay Tag[Condition.Negative] |
| T1 | Root | Unconcious | OnEvent | StateTreeEvent.GameplayTagChange | N49 Check Gameplay Tag Event Matches[Condition.Negative] |
| T2 | Root | Flee Behavior | OnEvent | StateTreeEvent.Civilian.Flee | — |
| T3 | Reset Focus | Return Loot | OnStateCompleted | None | N50 Is Carrying Major Loot |
| T4 | Reset Focus | Neutral Behaviors | OnStateCompleted | None | — |
| T5 | Neutral Behaviors | React to Damage | OnEvent | StateTreeEvent.StimChange | N51 Check Stim Event Matches |
| T6 | Neutral Behaviors | React to Stims (Civilian) | OnEvent | StateTreeEvent.StimChange | — |
| T7 | Neutral Behaviors | Spotted a hostile player | OnEvent | StateTreeEvent.TargetChange | N52 TATState Tree Condition Main Target Matches Detection + N53 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile] |
| T8 | Neutral Behaviors | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | N54 TATState Tree Condition Main Target Matches Detection + N55 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T9 | Neutral Behaviors | React to Intruder (Spotted) | OnEvent | StateTreeEvent.TargetChange | N56 TATState Tree Condition Main Target Matches Detection + N57 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T10 | Neutral Behaviors | React to Incorrect or Broken Object | OnEvent | StateTreeEvent.TargetChange | N58 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.IncorrectOrBroken] |
| T11 | Neutral Behaviors | Clue Giving | OnEvent | StateTreeEvent.ClueChange | N59 Check Linked State Is Active + N60 STC Has Clue |
| T12 | React to Incorrect or Broken Object | React to Damage | OnEvent | StateTreeEvent.StimChange | N62 Check Stim Event Matches |
| T13 | React to Incorrect or Broken Object | Spotted a hostile player | OnEvent | StateTreeEvent.TargetChange | N63 TATState Tree Condition Main Target Matches Detection + N64 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile] |
| T14 | React to Incorrect or Broken Object | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | N65 TATState Tree Condition Main Target Matches Detection + N66 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T15 | React to Incorrect or Broken Object | React to Stims (Civilian) | OnEvent | StateTreeEvent.StimChange | — |
| T16 | React to Incorrect or Broken Object | Root | OnStateCompleted | None | — |
| T17 | Grab Target From Event | Grab Last Known Position From Target | OnStateCompleted | None | — |
| T18 | Grab Last Known Position From Target | Reactions | OnStateCompleted | None | — |
| T19 | VO Line | Look At | OnStateCompleted | None | — |
| T20 | Look At | Delay | OnStateCompleted | None | — |
| T21 | Delay | Clear Focus | OnStateCompleted | None | — |
| T22 | Clear Focus | VO Line | OnStateCompleted | None | — |
| T23 | VO Line | Remember the broken object so we don't trigger again | OnStateCompleted | None | — |
| T24 | VO Line | Move to and Use Smart Object | OnStateCompleted | None | — |
| T25 | Move to and Use Smart Object | VO Line | OnStateCompleted | None | — |
| T26 | Return Loot | Spotted a hostile player | OnEvent | StateTreeEvent.TargetChange | N69 TATState Tree Condition Main Target Matches Detection + N70 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile] |
| T27 | Return Loot | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | N71 TATState Tree Condition Main Target Matches Detection + N72 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T28 | Return Loot | React to Stims (Civilian) | OnEvent | StateTreeEvent.StimChange | — |
| T29 | Return Loot | Root | OnStateCompleted | None | — |
| T30 | Find a place to return the loot | Move to and Use Smart Object | OnStateCompleted | None | — |
| T31 | React to Spotting Loot | Spotted a hostile player | OnEvent | StateTreeEvent.TargetChange | N73 TATState Tree Condition Main Target Matches Detection + N74 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile] |
| T32 | React to Spotting Loot | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | N75 TATState Tree Condition Main Target Matches Detection + N76 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T33 | React to Spotting Loot | React to Stims (Civilian) | OnEvent | StateTreeEvent.StimChange | — |
| T34 | React to Spotting Loot | Root | OnStateCompleted | None | — |
| T35 | Get Target | Collect Loot | OnStateCompleted | None | — |
| T36 | Collect Loot | Return Loot | OnStateCompleted | None | — |
| T37 | React to Stims (Civilian) | Spotted a hostile player | OnEvent | StateTreeEvent.TargetChange | N77 TATState Tree Condition Main Target Matches Detection + N78 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile] |
| T38 | React to Stims (Civilian) | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | N79 TATState Tree Condition Main Target Matches Detection + N80 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T39 | React to Stims (Civilian) | React to Stims (Civilian) | OnEvent | StateTreeEvent.StimChange | — |
| T40 | React to Stims (Civilian) | Root | OnStateCompleted | None | — |
| T41 | React to Stims (Civilian) | React to Damage | OnEvent | StateTreeEvent.StimChange | N81 Check Stim Event Matches |
| T42 | React to Intruder (Almost Spotted) | Root | OnStateCompleted | None | — |
| T43 | React to Intruder (Almost Spotted) | Set Attitude To Hostile - From Spotted | OnTick | None | N82 TATState Tree Condition Target Detection |
| T44 | React to Intruder (Almost Spotted) | Spotted a hostile player | OnEvent | StateTreeEvent.TargetChange | N83 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile] |
| T45 | React to Intruder (Almost Spotted) | React to Damage | OnEvent | StateTreeEvent.StimChange | N84 Check Stim Event Matches |
| T46 | Grab Target From Event | Grab Last Known Position From Target | OnStateCompleted | None | — |
| T47 | Grab Last Known Position From Target | Try Find Intruder | OnStateCompleted | None | — |
| T48 | Try Find Intruder | Set Attitude To Hostile - From Spotted | OnTick | None | N85 TATState Tree Condition Target Detection |
| T49 | Set Focus | VO Line | OnStateCompleted | None | — |
| T50 | VO Line | Delay | OnStateCompleted | None | — |
| T51 | Delay | Clear Focus | OnStateCompleted | None | — |
| T52 | Clear Focus | Move to intruder | OnStateCompleted | None | — |
| T53 | Move to intruder | Root | OnStateCompleted | None | — |
| T54 | Set Attitude To Hostile - From Spotted | Raise Alertness | OnStateCompleted | None | — |
| T55 | Raise Alertness | Delay | OnStateCompleted | None | — |
| T56 | Delay | Root | OnStateCompleted | None | — |
| T57 | React to Intruder (Spotted) | Root | OnStateCompleted | None | — |
| T58 | React to Intruder (Spotted) | Spotted a hostile player | OnEvent | StateTreeEvent.TargetChange | N86 TATState Tree Condition Main Target Matches Detection |
| T59 | React to Intruder (Spotted) | React to Damage | OnEvent | StateTreeEvent.StimChange | N87 Check Stim Event Matches |
| T60 | Grab Target From Event | Grab Last Known Position From Target | OnStateCompleted | None | — |
| T61 | Grab Last Known Position From Target | VO Line | OnStateCompleted | None | — |
| T62 | VO Line | Set Attitude To Hostile | OnStateCompleted | None | — |
| T63 | Set Attitude To Hostile | Raise Alertness | OnStateCompleted | None | — |
| T64 | Raise Alertness | Delay | OnStateCompleted | None | — |
| T65 | Delay | Root | OnStateCompleted | None | — |
| T66 | Set Stim Location From Event | Extract Stim Location | OnStateCompleted | None | — |
| T67 | Extract Stim Location | Raise Alertness | OnStateCompleted | None | — |
| T68 | Raise Alertness | Look At Location | OnStateCompleted | None | — |
| T69 | Look At Location | Try to Find Culprit | OnStateCompleted | None | — |
| T70 | Trigger VO | Wait for Turn to Finish | OnStateCompleted | None | — |
| T71 | Try to Find Culprit | Culprit Found | OnStateSucceeded | None | — |
| T72 | Try to Find Culprit | Culprit Not Found | OnStateFailed | None | — |
| T73 | Set Attitude To Hostile | Trigger Flee | OnStateCompleted | None | — |
| T74 | Spotted a hostile player | Root | OnStateCompleted | None | — |
| T75 | Grab Target From Event | Raise Alertness | OnStateCompleted | None | — |
| T76 | Raise Alertness | Trigger Flee | OnStateCompleted | None | — |
| T77 | Trigger In Smoke Ability | Grab Location to Remember | OnEvent | StateTreeEvent.GameplayTagChange | N88 Check Gameplay Tag Event Matches[Status.InSmoke] |
| T78 | Grab Location to Remember | Flee Behavior | OnStateCompleted | None | — |
| T79 | Clear Focus | Wait for Conscious | OnStateCompleted | None | — |
| T80 | Wait for Conscious | Grab Location to Remember | OnEvent | StateTreeEvent.GameplayTagChange | N89 Check Gameplay Tag Event Matches[Condition.Negative] |
| T81 | Grab Location to Remember | Flee Behavior | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Add Targeting Groups | Root | 1 | `{"AIController": null, "Assets": [{"AssetPathName": "/Game/AI/StateTrees/Targeting/DA_TargetingConsideration_HostileActor.DA_TargetingConsideration_HostileActor", "SubPathString": ""}, {"AssetPathName": "/Game/AI/StateTr` |
| N1 | Clear Focus | Reset Focus | 3 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Civilian:STT_ClearFocus_C_4'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.5"}}` |
| N2 | TATState Tree Task Extract Main Target Data from Event | Grab Target From Event | 9 | `{"AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N3 | TATState Tree Task Update Knowledge Of Actor | Grab Last Known Position From Target | 11 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 1}}}` |
| N4 | Request Conditional Voice Line | VO Line | 15 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Civilian:STT_RequestVOLine_Conditional_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.14"}}` |
| N5 | Set Focus (Actor) | Look At | 17 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Civilian:STT_SetFocus_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.19"}}` |
| N6 | Delay Task | Delay | 19 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N7 | Clear Focus | Clear Focus | 21 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Civilian:STT_ClearFocus_C_5'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.6"}}` |
| N8 | Request Conditional Voice Line | VO Line | 23 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Civilian:STT_RequestVOLine_Conditional_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.15"}}` |
| N9 | TATState Tree Task Set Individual Knowledge | Remember the broken object so we don't trigger again | 25 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "AI.Knowledge.Observed"}, "TagShouldExpireIn": 0.0}` |
| N10 | Request Voice Line | VO Line | 28 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Civilian:STT_RequestVOLine_C_5'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.9"}}` |
| N11 | STT Use Smart Object with Target Actor | Move to and Use Smart Object | 30 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Civilian:STT_UseSmartObjectWithTargetActor_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.22"}}` |
| N12 | Request Voice Line | VO Line | 32 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Civilian:STT_RequestVOLine_C_6'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.10"}}` |
| N13 | Run Env Query | Find a place to return the loot | 35 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 2}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N14 | STT Use Smart Object with Target Slot Handle | Move to and Use Smart Object | 37 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetSlotHandle_C'ST_Civilian:STT_UseSmartObjectWithTargetSlotHandle_C_1'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.24"}}` |
| N15 | TATState Tree Task Extract Main Target Data from Event | Get Target | 40 | `{"AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 3}}}` |
| N16 | STT Use Smart Object with Target Actor | Collect Loot | 42 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Civilian:STT_UseSmartObjectWithTargetActor_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.23"}}` |
| N17 | Extract Target From Targeting Group | Grab Target From Event | 46 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Suspicious"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 4}}}` |
| N18 | TATState Tree Task Update Knowledge Of Actor | Grab Last Known Position From Target | 48 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 5}}}` |
| N19 | Set Focus (Location) | Set Focus | 51 | `{"InstanceObject": {"ObjectName": "STT_SetFocusLocation_C'ST_Civilian:STT_SetFocusLocation_C_1'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.21"}}` |
| N20 | Request Voice Line | VO Line | 53 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Civilian:STT_RequestVOLine_C_7'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.11"}}` |
| N21 | Delay Task | Delay | 55 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N22 | Clear Focus | Clear Focus | 57 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Civilian:STT_ClearFocus_C_6'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.7"}}` |
| N23 | Set Individual Attitude To Target | Set Attitude To Hostile - From Spotted | 60 | `{"InstanceObject": {"ObjectName": "STT_SetAttitudeToTarget_C'ST_Civilian:STT_SetAttitudeToTarget_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.16"}}` |
| N24 | TATState Tree Task Set Alertness | Raise Alertness | 62 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |
| N25 | Delay Task | Delay | 64 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N26 | Extract Target From Targeting Group | Grab Target From Event | 67 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Suspicious"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 6}}}` |
| N27 | Set Focus (Actor) | Grab Last Known Position From Target | 69 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Civilian:STT_SetFocus_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.20"}}` |
| N28 | Request Voice Line | VO Line | 71 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Civilian:STT_RequestVOLine_C_8'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.12"}}` |
| N29 | Set Individual Attitude To Target | Set Attitude To Hostile | 73 | `{"InstanceObject": {"ObjectName": "STT_SetAttitudeToTarget_C'ST_Civilian:STT_SetAttitudeToTarget_C_4'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.17"}}` |
| N30 | TATState Tree Task Set Alertness | Raise Alertness | 75 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |
| N31 | Delay Task | Delay | 77 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N32 | TATState Tree Task Extract Stim Data from Event | Set Stim Location From Event | 80 | `{"AIController": null, "ResultStim": {"RefAccessIndex": {"Value": 7}}, "ResultBehaviors": {"RefAccessIndex": {"Value": 8}}, "OutOuterSearchRadius": {"RefAccessIndex": {"Value": 65535}}, "OutInnerSearchRadius": {"RefAcces` |
| N33 | TATState Tree Task Update Knowledge Of Actor | Extract Stim Location | 82 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 9}}}` |
| N34 | TATState Tree Task Set Alertness | Raise Alertness | 84 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": false}` |
| N35 | TATState Tree Task Rotate to Face | Look At Location | 86 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::FaceLocation", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "Precisi` |
| N36 | Request Voice Line | Trigger VO | 88 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Civilian:STT_RequestVOLine_C_9'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.13"}}` |
| N37 | Delay Task | Wait for Turn to Finish | 90 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N38 | Run Env Query | Try to Find Culprit | 92 | `{"ResultActor": {"RefAccessIndex": {"Value": 10}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": ` |
| N39 | Set Individual Attitude To Target | Set Attitude To Hostile | 95 | `{"InstanceObject": {"ObjectName": "STT_SetAttitudeToTarget_C'ST_Civilian:STT_SetAttitudeToTarget_C_5'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.18"}}` |
| N40 | Extract Target From Targeting Group | Grab Target From Event | 101 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Hostile"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 11}}}` |
| N41 | TATState Tree Task Set Alertness | Raise Alertness | 103 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Combat", "RunUntilAnimationFinished": true}` |
| N42 | Trigger Gameplay Ability By Class | Trigger In Smoke Ability | 108 | `{"AIController": null, "AbilityClassToTrigger": {"ObjectName": "BlueprintGeneratedClass'GA_NPC_InSmoke_C'", "ObjectPath": "/Game/Gameplay/Abilities/GA_NPC_InSmoke.0"}, "EndAbilityOnTaskExit": true, "IsFinished": false}` |
| N43 | Get Location From Actor | Grab Location to Remember | 110 | `{"AIController": null, "OutLocation": {"RefAccessIndex": {"Value": 12}}}` |
| N44 | Clear Focus | Clear Focus | 114 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Civilian:STT_ClearFocus_C_7'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.8"}}` |
| N45 | Delay Task | Wait for Conscious | 116 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N46 | Get Location From Actor | Grab Location to Remember | 118 | `{"AIController": null, "OutLocation": {"RefAccessIndex": {"Value": 13}}}` |
| N47 | Check Gameplay Tag Event Matches | global/cond | 0 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N48 | Check Target Has Gameplay Tag | global/cond | 1 | `{"AIController": null, "Assets": [{"AssetPathName": "/Game/AI/StateTrees/Targeting/DA_TargetingConsideration_HostileActor.DA_TargetingConsideration_HostileActor", "SubPathString": ""}, {"AssetPathName": "/Game/AI/StateTr` |
| N49 | Check Gameplay Tag Event Matches | global/cond | 2 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N50 | Is Carrying Major Loot | global/cond | 3 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Civilian:STT_ClearFocus_C_4'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.5"}}` |
| N51 | Check Stim Event Matches | global/cond | 4 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N52 | TATState Tree Condition Main Target Matches Detection | global/cond | 5 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 2}}` |
| N53 | TATState Tree Condition Main Targeting Group Matches | global/cond | 6 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": null, "ID": "E6EB7260-476FFCAE-529897B1-F4DB85E9", "Name": "ResetAlertness", "ValueType": "EPropertyBagPropertyType::Bool", "ContainerType": "EPropertyBagContainerTyp` |
| N54 | TATState Tree Condition Main Target Matches Detection | global/cond | 7 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "D28CDA61-46F71DC4-4D094FA6-D292CBAD", "Name": "Target", "ValueType": "EPropertyBagPropertyType:` |
| N55 | TATState Tree Condition Main Targeting Group Matches | global/cond | 8 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N56 | TATState Tree Condition Main Target Matches Detection | global/cond | 9 | `{"AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N57 | TATState Tree Condition Main Targeting Group Matches | global/cond | 10 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N58 | TATState Tree Condition Main Targeting Group Matches | global/cond | 11 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 1}}}` |
| N59 | Check Linked State Is Active | global/cond | 12 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N60 | STC Has Clue | global/cond | 13 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N61 | STC Has Clue | global/cond | 14 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N62 | Check Stim Event Matches | global/cond | 15 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Civilian:STT_RequestVOLine_Conditional_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.14"}}` |
| N63 | TATState Tree Condition Main Target Matches Detection | global/cond | 16 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N64 | TATState Tree Condition Main Targeting Group Matches | global/cond | 17 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Civilian:STT_SetFocus_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.19"}}` |
| N65 | TATState Tree Condition Main Target Matches Detection | global/cond | 18 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N66 | TATState Tree Condition Main Targeting Group Matches | global/cond | 19 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N67 | Check Target Has Gameplay Tag | global/cond | 20 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N68 | Check Target Has Gameplay Tag | global/cond | 21 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Civilian:STT_ClearFocus_C_5'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.6"}}` |
| N69 | TATState Tree Condition Main Target Matches Detection | global/cond | 22 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N70 | TATState Tree Condition Main Targeting Group Matches | global/cond | 23 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Civilian:STT_RequestVOLine_Conditional_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.15"}}` |
| N71 | TATState Tree Condition Main Target Matches Detection | global/cond | 24 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N72 | TATState Tree Condition Main Targeting Group Matches | global/cond | 25 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "AI.Knowledge.Observed"}, "TagShouldExpireIn": 0.0}` |
| N73 | TATState Tree Condition Main Target Matches Detection | global/cond | 26 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N74 | TATState Tree Condition Main Targeting Group Matches | global/cond | 27 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N75 | TATState Tree Condition Main Target Matches Detection | global/cond | 28 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Civilian:STT_RequestVOLine_C_5'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.9"}}` |
| N76 | TATState Tree Condition Main Targeting Group Matches | global/cond | 29 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N77 | TATState Tree Condition Main Target Matches Detection | global/cond | 30 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Civilian:STT_UseSmartObjectWithTargetActor_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.22"}}` |
| N78 | TATState Tree Condition Main Targeting Group Matches | global/cond | 31 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N79 | TATState Tree Condition Main Target Matches Detection | global/cond | 32 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Civilian:STT_RequestVOLine_C_6'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.10"}}` |
| N80 | TATState Tree Condition Main Targeting Group Matches | global/cond | 33 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'SmartObjectSlotHandle'", "ObjectPath": "/Script/SmartObjectsModule"}, "ID": "B88B3893-4AD5A2F4-4CE716B0-CB98048D", "Name": "Slot", "ValueType": ` |
| N81 | Check Stim Event Matches | global/cond | 34 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N82 | TATState Tree Condition Target Detection | global/cond | 35 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 2}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N83 | TATState Tree Condition Main Targeting Group Matches | global/cond | 36 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N84 | Check Stim Event Matches | global/cond | 37 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetSlotHandle_C'ST_Civilian:STT_UseSmartObjectWithTargetSlotHandle_C_1'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.24"}}` |
| N85 | TATState Tree Condition Target Detection | global/cond | 38 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "A683FBFB-4DB630F7-E43E1FB2-3AC3AF25", "Name": "Target", "ValueType": "EPropertyBagPropertyType:` |
| N86 | TATState Tree Condition Main Target Matches Detection | global/cond | 39 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N87 | Check Stim Event Matches | global/cond | 40 | `{"AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 3}}}` |
| N88 | Check Gameplay Tag Event Matches | global/cond | 41 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N89 | Check Gameplay Tag Event Matches | global/cond | 42 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Civilian:STT_UseSmartObjectWithTargetActor_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Civilian.23"}}` |

## Linked subtrees

- S3 `Clue Giving` → `/Game/AI/StateTrees/SubTrees/ST_ClueGiving.0` present=True
- S4 `Patrolling` → `/Game/AI/StateTrees/SubTrees/ST_Patrol.0` present=True
- S26 `React to Stims (Civilian)` → `/Game/AI/StateTrees/SubTrees/ST_InvestigateStims_Civilian.0` present=True
- S35 `Move to intruder` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S56 `Trigger Flee` → `/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.0` present=True
- S58 `Trigger Flee` → `/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.0` present=True
- S62 `Trigger Flee` → `/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.0` present=True
- S63 `Flee Behavior` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.0` present=True
- S67 `Flee Behavior` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_Flee.0` present=True
- S72 `Flee Behavior` → `/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.0` present=True
