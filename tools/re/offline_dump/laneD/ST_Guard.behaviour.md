# ST_Guard — human-readable behaviour graph (Lane D prototype)

Source: `extracted/json/AI/StateTrees/ST_Guard.json` (TatDump, byte-identical to fresh Lane-A re-export) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=126 transitions=148 nodes=160 (tasks/conditions/evaluators) · Params=['ShouldReactToIncorrectObjects', 'ShouldReviveNPCs']

## Mermaid stateDiagram (hierarchy flattened; `[*]` = enterable via event)

```mermaid
stateDiagram-v2
    classDef forced fill:#f8d7da,stroke:#842029
    classDef combat fill:#fff3cd,stroke:#664d03
    state "Root :: Add Targeting Groups" as S0
    state "Standard States" as S1
    state "Reset Focus :: Clear Focus" as S2
    state "React To Stims, Intruder, Broken Object and Conversation Event" as S3
    state "Return To Normal" as S4
    state "Locked Down → ST_Subtree_Lockdown" as S5
    state "Vigilant Escalation" as S6
    state "Set Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S7
    state "Search Defensive Locations" as S8
    state "EQS :: Run Env Query" as S9
    state "Fallback if EQS Failed" as S10
    state "Set Target Location in Blackboard :: TATState Tree Task Set Blackboard Value" as S11
    state "Run EQS to Find Investigation Location :: Run Env Query" as S12
    state "Move to nearby location :: (TAT) Move To" as S13
    state "Move To Smart Object :: STT Use Smart Object with Target Slot Handle" as S14
    state "Loop :: TATState Tree Task Loop" as S15
    state "Reset Escalation :: Send Gameplay Event" as S16
    state "Patrolling → ST_Patrol" as S17
    state "Greet Player for the first time" as S18
    state "Grab target from the event :: TATState Tree Task Extract Main Target Data from Event" as S19
    state "Remember the player so we don't greet them again :: TATState Tree Task Set Individual Knowledge" as S20
    state "Look at target :: Set Focus (Actor)" as S21
    state "VO Line :: Request Voice Line" as S22
    state "Reset Focus :: Clear Focus" as S23
    state "React to Incorrect or Broken Object" as S24
    state "Grab Target From Event :: Extract Target From Targeting Group" as S25
    state "Reactions :: TATState Tree Task Update Knowledge Of Actor; Scoped Individual Knowledge" as S26
    state "Broken Object" as S27
    state "VO Line :: Request Conditional Voice Line" as S28
    state "Look At :: Set Focus (Actor)" as S29
    state "Delay :: Delay Task" as S30
    state "Clear Focus :: Clear Focus" as S31
    state "VO Line :: Request Conditional Voice Line" as S32
    state "Remember the broken object so we don't trigger again :: TATState Tree Task Set Individual Knowledge" as S33
    state "Incorrect Object State" as S34
    state "VO Line :: Request Voice Line" as S35
    state "Has this recently been triggered?" as S36
    state "Set Target Location in Blackboard :: TATState Tree Task Set Blackboard Value" as S37
    state "Run EQS to Find Investigation Location :: Run Env Query" as S38
    state "Move to intruder → ST_Subtree_GeneralInvestigateStim" as S39
    state "Remember Actor :: TATState Tree Task Set Individual Knowledge" as S40
    state "Move to and Use Smart Object :: STT Use Smart Object with Target Actor" as S41
    state "Can't reach actor, mark so we don't try again. :: TATState Tree Task Set Individual Knowledge" as S42
    state "VO Line :: Request Voice Line" as S43
    state "DELAY :: Delay Task" as S44
    state "Return Loot" as S45
    state "Find a place to return the loot :: Run Env Query" as S46
    state "Move to and Use Smart Object :: STT Use Smart Object with Target Slot Handle" as S47
    state "React to Spotting Loot" as S48
    state "Get Target :: Extract Target From Targeting Group" as S49
    state "Collect Loot :: STT Use Smart Object with Target Actor" as S50
    state "React to Stims (Guard) → ST_InvestigateStims_Guard" as S51
    state "React to Downed NPC → ST_Subtree_ReviveNPC" as S52
    state "Post-Revival Behavior" as S53
    state "Find Location :: Run Env Query" as S54
    state "Search Area around incapacitate → ST_Subtree_GeneralInvestigateStim" as S55
    state "Post-Smoke Behavior" as S56
    state "Find Location :: Run Env Query" as S57
    state "Search Area → ST_Subtree_GeneralInvestigateStim" as S58
    state "React to projectile visible" as S59
    state "Grab Target From Event :: Extract Target From Targeting Group" as S60
    state "Set Focus :: Set Focus (Actor)" as S61
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Suspicious)" as S62
    state "Initial Investigation VO :: Request Voice Line" as S63
    state "Delay until we lose target :: Delay Task" as S64
    state "React To Conversation Event" as S65
    state "Extract :: Extract Conversation Voice Line Data" as S66
    state "Look At Target :: Set Focus (Actor)" as S67
    state "Delay :: Delay Task" as S68
    state "Play VO :: Request Voice Line" as S69
    state "Send Event Back to original character :: TATState Tree Send Event to NPC" as S70
    state "React To Shared Target" as S71
    state "Extract :: Extract Conversation Share Target Data" as S72
    state "Look At Target :: Set Focus (Actor)" as S73
    state "Delay :: Delay Task" as S74
    state "Play VO :: Request Voice Line" as S75
    state "Clear Focus :: Clear Focus" as S76
    state "Send Event Back to original character :: TATState Tree Send Event to NPC" as S77
    state "Handle Target Actor" as S78
    state "Set Attitude To Hostile :: Set Individual Attitude To Target" as S79
    state "Move To Last Known Position → ST_Subtree_GeneralInvestigateStim" as S80
    state "Handle Target Location" as S81
    state "Move To Last Known Position → ST_Subtree_GeneralInvestigateStim" as S82
    state "React to Intruder (Almost Spotted)" as S83
    state "Grab Target From Event :: Extract Target From Targeting Group" as S84
    state "Try Find Intruder :: TATState Tree Task Update Knowledge Of Actor" as S85
    state "Clear Focus :: Clear Focus" as S86
    state "Move to intruder → ST_Subtree_GeneralInvestigateStim" as S87
    state "React to spotting Intruder → ST_Subtree_SpottedIntruderReaction" as S88
    state "Intruder no longer suspicious → ST_Subtree_IntruderNoLongerSuspicious" as S89
    state "React to Intruder (Spotted)" as S90
    state "Intruder Reaction → ST_Subtree_SpottedIntruderReaction" as S91
    state "Intruder no longer suspicious (Spotted) → ST_Subtree_IntruderNoLongerSuspicious" as S92
    state "React to Damage" as S93
    state "Set Stim Location From Event :: TATState Tree Task Extract Stim Data from Event" as S94
    state "Extract Stim Location :: TATState Tree Task Update Knowledge Of Actor" as S95
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Combat)" as S96
    state "Look At Location :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0})" as S97
    state "Trigger VO :: Request Voice Line" as S98
    state "Wait for Turn to Finish :: Delay Task" as S99
    state "Try to Find Culprit :: Run Env Query" as S100
    state "Culprit Found" as S101
    state "Set Attitude :: Set Individual Attitude To Target" as S102
    state "Wait for Combat Target Changed :: Delay Task" as S103
    state "Culprit Not Found" as S104
    state "Search Near Damage Location → ST_Subtree_GeneralInvestigateStim" as S105
    state "React to Player Tool" as S106
    state "Grab Target From Event :: Extract Target From Targeting Group" as S107
    state "Claim :: STT Use Smart Object with Target Actor" as S108
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S109
    state "VO Line :: Request Voice Line" as S110
    state "Move to and Use Smart Object :: STT Use Smart Object with Claimed Handle" as S111
    state "VO Line :: Request Voice Line" as S112
    state "Combat → ST_Subtree_Combat" as S113
    state "Forced States" as S114
    state "Cower" as S115
    state "Clear Focus :: Clear Focus" as S116
    state "Trigger Cower Ability :: Delay Task" as S117
    state "Unconcious" as S118
    state "Clear Focus :: Clear Focus" as S119
    state "Delay :: Delay Task" as S120
    state "In Smoke" as S121
    state "Clear Focus :: Clear Focus" as S122
    state "Trigger In Smoke Ability :: Trigger Gameplay Ability By Class" as S123
    state "Forced Agro" as S124
    state "Combat → ST_Subtree_Combat" as S125

    S0 --> S121 : "OnEvent:StateTreeEvent.GameplayTagChange | N82 Check Gameplay Tag Event Matches(Status.InSmoke) + N83 Check Ta"
    S0 --> S118 : "OnEvent:StateTreeEvent.GameplayTagChange | N84 Check Gameplay Tag Event Matches(Condition.Negative.Unconscious"
    S0 --> S115 : "OnEvent:StateTreeEvent.GameplayTagChange | N85 Check Gameplay Tag Event Matches(Status.Cowering) + N86 Check T"
    S0 --> S124 : "OnEvent:StateTreeEvent.TargetChange | N87 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.Ac"
    S1 --> S113 : "OnEvent:StateTreeEvent.TargetChange | N90 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.Ac"
    S2 --> S45 : "OnStateCompleted:None | N92 Is Carrying Major Loot"
    S2 --> S4 : "OnStateCompleted:None"
    S3 --> S93 : "OnEvent:StateTreeEvent.StimChange | N93 Check Stim Event Matches"
    S3 --> S83 : "OnEvent:StateTreeEvent.TargetChange | N94 TATState Tree Condition Main Target Matches Detection + N95 TATState"
    S3 --> S90 : "OnEvent:StateTreeEvent.TargetChange | N96 TATState Tree Condition Main Target Matches Detection + N97 TATState"
    S3 --> S48 : "OnEvent:StateTreeEvent.TargetChange | N98 Check Targeting Group Matches(AI.Targeting.Actor.Loot)"
    S3 --> S65 : "OnEvent:StateTreeEvent.ConversationEvent"
    S3 --> S71 : "OnEvent:StateTreeEvent.ShareTarget"
    S3 --> S51 : "OnEvent:StateTreeEvent.StimChange"
    S3 --> S106 : "OnEvent:StateTreeEvent.TargetChange | N99 Check Targeting Group Matches(AI.Targeting.Actor.PlayerTools)"
    S3 --> S59 : "OnEvent:StateTreeEvent.TargetChange | N100 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.A"
    S3 --> S52 : "OnEvent:StateTreeEvent.TargetChange | N102 Check Targeting Group Matches(AI.Targeting.Actor.UnconciousNPC) + N"
    S3 --> S0 : "OnStateCompleted:None"
    S5 --> S0 : "OnStateCompleted:None"
    S6 --> S0 : "OnStateCompleted:None"
    S7 --> S8 : "OnStateCompleted:None"
    S9 --> S14 : "OnStateSucceeded:None"
    S9 --> S10 : "OnStateFailed:None"
    S11 --> S12 : "OnStateCompleted:None"
    S12 --> S13 : "OnStateSucceeded:None"
    S12 --> S16 : "OnStateCompleted:None"
    S13 --> S15 : "OnStateSucceeded:None"
    S13 --> S15 : "OnStateFailed:None"
    S14 --> S15 : "OnStateCompleted:None"
    S15 --> S16 : "OnStateFailed:None"
    S15 --> S8 : "OnStateSucceeded:None"
    S16 --> S0 : "OnStateCompleted:None"
    S17 --> S18 : "OnEvent:StateTreeEvent.TargetChange | N106 Check Targeting Group Matches(AI.Targeting.Actor.NonHostilePlayer)"
    S17 --> S24 : "OnEvent:StateTreeEvent.TargetChange | N107 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.A"
    S17 --> S5 : "OnEvent:StateTreeEvent.LockdownEvent"
    S17 --> S0 : "OnStateCompleted:None"
    S18 --> S0 : "OnStateCompleted:None"
    S19 --> S20 : "OnStateCompleted:None"
    S20 --> S21 : "OnStateCompleted:None"
    S21 --> S22 : "OnStateCompleted:None"
    S22 --> S23 : "OnStateCompleted:None"
    S23 --> S0 : "OnStateCompleted:None"
    S24 --> S0 : "OnStateCompleted:None"
    S24 --> S52 : "OnEvent:StateTreeEvent.TargetChange | N110 Check Targeting Group Matches(AI.Targeting.Actor.UnconciousNPC) + N"
    S25 --> S26 : "OnStateCompleted:None"
    S28 --> S29 : "OnStateCompleted:None"
    S29 --> S30 : "OnStateCompleted:None"
    S30 --> S31 : "OnStateCompleted:None"
    S31 --> S32 : "OnStateCompleted:None"
    S32 --> S33 : "OnStateCompleted:None"
    S33 --> S0 : "OnStateCompleted:None"
    S35 --> S36 : "OnStateCompleted:None"
    S36 --> S40 : "OnStateCompleted:None"
    S37 --> S38 : "OnStateCompleted:None"
    S38 --> S39 : "OnStateCompleted:None"
    S40 --> S41 : "OnStateCompleted:None"
    S41 --> S43 : "OnStateSucceeded:None"
    S41 --> S42 : "OnStateFailed:None"
    S42 --> S44 : "OnStateCompleted:None"
    S43 --> S44 : "OnStateCompleted:None"
    S44 --> S0 : "OnStateCompleted:None"
    S45 --> S0 : "OnStateCompleted:None"
    S45 --> S52 : "OnEvent:StateTreeEvent.TargetChange | N115 Check Targeting Group Matches(AI.Targeting.Actor.UnconciousNPC) + N"
    S46 --> S47 : "OnStateCompleted:None"
    S48 --> S0 : "OnStateCompleted:None"
    S48 --> S52 : "OnEvent:StateTreeEvent.TargetChange | N117 Check Targeting Group Matches(AI.Targeting.Actor.UnconciousNPC) + N"
    S49 --> S50 : "OnStateCompleted:None"
    S50 --> S45 : "OnStateSucceeded:None"
    S50 --> S0 : "OnStateFailed:None"
    S51 --> S0 : "OnStateCompleted:None"
    S51 --> S52 : "OnEvent:StateTreeEvent.TargetChange | N119 Check Targeting Group Matches(AI.Targeting.Actor.UnconciousNPC) + N"
    S52 --> S0 : "OnStateCompleted:None"
    S53 --> S52 : "OnEvent:StateTreeEvent.TargetChange | N121 Check Targeting Group Matches(AI.Targeting.Actor.UnconciousNPC) + N"
    S54 --> S55 : "OnStateCompleted:None"
    S55 --> S0 : "OnStateCompleted:None"
    S56 --> S52 : "OnEvent:StateTreeEvent.TargetChange | N123 Check Targeting Group Matches(AI.Targeting.Actor.UnconciousNPC) + N"
    S57 --> S58 : "OnStateCompleted:None"
    S58 --> S0 : "OnStateCompleted:None"
    S59 --> S51 : "OnEvent:StateTreeEvent.StimChange"
    S59 --> S0 : "OnEvent:StateTreeEvent.TargetChange | N125 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.A"
    S59 --> S52 : "OnEvent:StateTreeEvent.TargetChange | N127 Check Targeting Group Matches(AI.Targeting.Actor.UnconciousNPC) + N"
    S60 --> S61 : "OnStateSucceeded:None | N129 Object Is Valid"
    S60 --> S0 : "OnStateCompleted:None"
    S61 --> S62 : "OnStateCompleted:None"
    S62 --> S63 : "OnStateCompleted:None"
    S63 --> S64 : "OnStateCompleted:None"
    S65 --> S83 : "OnEvent:StateTreeEvent.TargetChange | N130 TATState Tree Condition Main Target Matches Detection + N131 TATSta"
    S65 --> S90 : "OnEvent:StateTreeEvent.TargetChange | N132 TATState Tree Condition Main Target Matches Detection + N133 TATSta"
    S65 --> S0 : "OnStateCompleted:None"
    S66 --> S67 : "OnStateCompleted:None"
    S67 --> S68 : "OnStateCompleted:None"
    S68 --> S69 : "OnStateCompleted:None"
    S69 --> S70 : "OnStateCompleted:None"
    S71 --> S83 : "OnEvent:StateTreeEvent.TargetChange | N134 TATState Tree Condition Main Target Matches Detection + N135 TATSta"
    S71 --> S90 : "OnEvent:StateTreeEvent.TargetChange | N136 TATState Tree Condition Main Target Matches Detection + N137 TATSta"
    S71 --> S0 : "OnStateCompleted:None"
    S72 --> S73 : "OnStateCompleted:None"
    S73 --> S74 : "OnStateCompleted:None"
    S74 --> S76 : "OnStateCompleted:None"
    S75 --> S76 : "OnStateCompleted:None"
    S76 --> S77 : "OnStateCompleted:None"
    S77 --> S78 : "OnStateCompleted:None"
    S79 --> S80 : "OnStateCompleted:None"
    S80 --> S0 : "OnStateCompleted:None"
    S82 --> S0 : "OnStateCompleted:None"
    S83 --> S0 : "OnStateCompleted:None"
    S83 --> S65 : "OnEvent:StateTreeEvent.ConversationEvent"
    S83 --> S83 : "OnEvent:StateTreeEvent.TargetChange | N140 TATState Tree Condition Main Target Matches Detection + N141 TATSta"
    S84 --> S85 : "OnStateCompleted:None"
    S85 --> S88 : "OnTick:None | N142 TATState Tree Condition Target Detection"
    S85 --> S51 : "OnEvent:StateTreeEvent.StimChange"
    S86 --> S87 : "OnStateCompleted:None"
    S87 --> S0 : "OnStateCompleted:None"
    S89 --> S88 : "OnTick:None | N143 Check Target Has Gameplay Tag(Status.SuspiciousAction) + N144 Check Target Has Gameplay Tag"
    S89 --> S0 : "OnStateCompleted:None"
    S90 --> S0 : "OnStateCompleted:None"
    S91 --> S92 : "OnTick:None | N145 Check Target Has Gameplay Tag(Status.SuspiciousAction) + N146 Check Target Has Gameplay Tag"
    S92 --> S91 : "OnTick:None | N147 Check Target Has Gameplay Tag(Status.SuspiciousAction) + N148 Check Target Has Gameplay Tag"
    S92 --> S0 : "OnStateCompleted:None"
    S93 --> S0 : "OnStateCompleted:None"
    S94 --> S95 : "OnStateCompleted:None"
    S95 --> S96 : "OnStateCompleted:None"
    S96 --> S97 : "OnStateCompleted:None"
    S97 --> S100 : "OnStateCompleted:None"
    S98 --> S99 : "OnStateCompleted:None"
    S100 --> S101 : "OnStateSucceeded:None"
    S100 --> S104 : "OnStateFailed:None"
    S102 --> S103 : "OnStateCompleted:None"
    S105 --> S83 : "OnEvent:StateTreeEvent.TargetChange | N149 TATState Tree Condition Main Target Matches Detection + N150 TATSta"
    S105 --> S90 : "OnEvent:StateTreeEvent.TargetChange | N151 TATState Tree Condition Main Target Matches Detection + N152 TATSta"
    S105 --> S113 : "OnEvent:StateTreeEvent.TargetChange | N153 TATState Tree Condition Main Targeting Group Matches(AI.Targeting.A"
    S105 --> S0 : "OnStateCompleted:None"
    S106 --> S0 : "OnStateCompleted:None"
    S107 --> S108 : "OnStateCompleted:None"
    S108 --> S109 : "OnStateSucceeded:None"
    S108 --> S0 : "OnStateFailed:None"
    S109 --> S110 : "OnStateCompleted:None"
    S110 --> S111 : "OnStateCompleted:None"
    S111 --> S112 : "OnStateCompleted:None"
    S112 --> S0 : "OnStateCompleted:None"
    S116 --> S117 : "OnStateCompleted:None"
    S117 --> S0 : "OnEvent:StateTreeEvent.GameplayTagChange | N155 Check Gameplay Tag Event Matches(Status.Cowering)"
    S119 --> S120 : "OnStateCompleted:None"
    S120 --> S53 : "OnEvent:StateTreeEvent.GameplayTagChange | N156 Check Gameplay Tag Event Matches(Condition.Negative.Unconsciou"
    S122 --> S123 : "OnStateCompleted:None"
    S123 --> S56 : "OnEvent:StateTreeEvent.GameplayTagChange | N157 Check Gameplay Tag Event Matches(Status.InSmoke)"
    S124 --> S0 : "OnEvent:StateTreeEvent.TargetChange | N158 Check Targeting Group Matches(AI.Targeting.Actor.ForcedAgroTarget) "
    S125 --> S0 : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions (SharedInstanceData[idx]) |
|---|---|---|---|---|---|
| T0 | Root | In Smoke | OnEvent | StateTreeEvent.GameplayTagChange | [82] N82 Check Gameplay Tag Event Matches[Status.InSmoke]; [83] N83 Check Target Has Gameplay Tag[Condition.Negative] |
| T1 | Root | Unconcious | OnEvent | StateTreeEvent.GameplayTagChange | [84] N84 Check Gameplay Tag Event Matches[Condition.Negative.Unconscious] |
| T2 | Root | Cower | OnEvent | StateTreeEvent.GameplayTagChange | [85] N85 Check Gameplay Tag Event Matches[Status.Cowering]; [86] N86 Check Target Has Gameplay Tag[Condition.Negative] |
| T3 | Root | Forced Agro | OnEvent | StateTreeEvent.TargetChange | [87] N87 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.ForcedAgroTarget]; [88] N88 TATState Tree Condition Main Target Matches Actor; [89] N89 Check Target Has Gameplay Tag[Status.Cowering] |
| T4 | Standard States | Combat | OnEvent | StateTreeEvent.TargetChange | [90] N90 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile]; [91] N91 Check Targeting Data Exists for Targeting Group |
| T5 | Reset Focus | Return Loot | OnStateCompleted | None | [92] N92 Is Carrying Major Loot |
| T6 | Reset Focus | Return To Normal | OnStateCompleted | None | — |
| T7 | React To Stims, Intruder, Broken Object and Conversation Event | React to Damage | OnEvent | StateTreeEvent.StimChange | [93] N93 Check Stim Event Matches |
| T8 | React To Stims, Intruder, Broken Object and Conversation Event | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | [94] N94 TATState Tree Condition Main Target Matches Detection; [95] N95 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T9 | React To Stims, Intruder, Broken Object and Conversation Event | React to Intruder (Spotted) | OnEvent | StateTreeEvent.TargetChange | [96] N96 TATState Tree Condition Main Target Matches Detection; [97] N97 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T10 | React To Stims, Intruder, Broken Object and Conversation Event | React to Spotting Loot | OnEvent | StateTreeEvent.TargetChange | [98] N98 Check Targeting Group Matches[AI.Targeting.Actor.Loot] |
| T11 | React To Stims, Intruder, Broken Object and Conversation Event | React To Conversation Event | OnEvent | StateTreeEvent.ConversationEvent | — |
| T12 | React To Stims, Intruder, Broken Object and Conversation Event | React To Shared Target | OnEvent | StateTreeEvent.ShareTarget | — |
| T13 | React To Stims, Intruder, Broken Object and Conversation Event | React to Stims (Guard) | OnEvent | StateTreeEvent.StimChange | — |
| T14 | React To Stims, Intruder, Broken Object and Conversation Event | React to Player Tool | OnEvent | StateTreeEvent.TargetChange | [99] N99 Check Targeting Group Matches[AI.Targeting.Actor.PlayerTools] |
| T15 | React To Stims, Intruder, Broken Object and Conversation Event | React to projectile visible | OnEvent | StateTreeEvent.TargetChange | [100] N100 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Projectile]; [101] N101 Check Targeting Data Exists for Targeting Group |
| T16 | React To Stims, Intruder, Broken Object and Conversation Event | React to Downed NPC | OnEvent | StateTreeEvent.TargetChange | [102] N102 Check Targeting Group Matches[AI.Targeting.Actor.UnconciousNPC]; [103] N103 Check Targeting Data Exists for Targeting Group |
| T17 | React To Stims, Intruder, Broken Object and Conversation Event | Root | OnStateCompleted | None | — |
| T18 | Locked Down | Root | OnStateCompleted | None | — |
| T19 | Vigilant Escalation | Root | OnStateCompleted | None | — |
| T20 | Set Alertness | Search Defensive Locations | OnStateCompleted | None | — |
| T21 | EQS | Move To Smart Object | OnStateSucceeded | None | — |
| T22 | EQS | Fallback if EQS Failed | OnStateFailed | None | — |
| T23 | Set Target Location in Blackboard | Run EQS to Find Investigation Location | OnStateCompleted | None | — |
| T24 | Run EQS to Find Investigation Location | Move to nearby location | OnStateSucceeded | None | — |
| T25 | Run EQS to Find Investigation Location | Reset Escalation | OnStateCompleted | None | — |
| T26 | Move to nearby location | Loop | OnStateSucceeded | None | — |
| T27 | Move to nearby location | Loop | OnStateFailed | None | — |
| T28 | Move To Smart Object | Loop | OnStateCompleted | None | — |
| T29 | Loop | Reset Escalation | OnStateFailed | None | — |
| T30 | Loop | Search Defensive Locations | OnStateSucceeded | None | — |
| T31 | Reset Escalation | Root | OnStateCompleted | None | — |
| T32 | Patrolling | Greet Player for the first time | OnEvent | StateTreeEvent.TargetChange | [106] N106 Check Targeting Group Matches[AI.Targeting.Actor.NonHostilePlayer] |
| T33 | Patrolling | React to Incorrect or Broken Object | OnEvent | StateTreeEvent.TargetChange | [107] N107 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.IncorrectOrBroken]; [108] N108 Bool Compare; [109] N109 Check Targeting Data Exists for Targeting Group |
| T34 | Patrolling | Locked Down | OnEvent | StateTreeEvent.LockdownEvent | — |
| T35 | Patrolling | Root | OnStateCompleted | None | — |
| T36 | Greet Player for the first time | Root | OnStateCompleted | None | — |
| T37 | Grab target from the event | Remember the player so we don't greet them again | OnStateCompleted | None | — |
| T38 | Remember the player so we don't greet them again | Look at target | OnStateCompleted | None | — |
| T39 | Look at target | VO Line | OnStateCompleted | None | — |
| T40 | VO Line | Reset Focus | OnStateCompleted | None | — |
| T41 | Reset Focus | Root | OnStateCompleted | None | — |
| T42 | React to Incorrect or Broken Object | Root | OnStateCompleted | None | — |
| T43 | React to Incorrect or Broken Object | React to Downed NPC | OnEvent | StateTreeEvent.TargetChange | [110] N110 Check Targeting Group Matches[AI.Targeting.Actor.UnconciousNPC]; [111] N111 Check Targeting Data Exists for Targeting Group |
| T44 | Grab Target From Event | Reactions | OnStateCompleted | None | — |
| T45 | VO Line | Look At | OnStateCompleted | None | — |
| T46 | Look At | Delay | OnStateCompleted | None | — |
| T47 | Delay | Clear Focus | OnStateCompleted | None | — |
| T48 | Clear Focus | VO Line | OnStateCompleted | None | — |
| T49 | VO Line | Remember the broken object so we don't trigger again | OnStateCompleted | None | — |
| T50 | Remember the broken object so we don't trigger again | Root | OnStateCompleted | None | — |
| T51 | VO Line | Has this recently been triggered? | OnStateCompleted | None | — |
| T52 | Has this recently been triggered? | Remember Actor | OnStateCompleted | None | — |
| T53 | Set Target Location in Blackboard | Run EQS to Find Investigation Location | OnStateCompleted | None | — |
| T54 | Run EQS to Find Investigation Location | Move to intruder | OnStateCompleted | None | — |
| T55 | Remember Actor | Move to and Use Smart Object | OnStateCompleted | None | — |
| T56 | Move to and Use Smart Object | VO Line | OnStateSucceeded | None | — |
| T57 | Move to and Use Smart Object | Can't reach actor, mark so we don't try again. | OnStateFailed | None | — |
| T58 | Can't reach actor, mark so we don't try again. | DELAY | OnStateCompleted | None | — |
| T59 | VO Line | DELAY | OnStateCompleted | None | — |
| T60 | DELAY | Root | OnStateCompleted | None | — |
| T61 | Return Loot | Root | OnStateCompleted | None | — |
| T62 | Return Loot | React to Downed NPC | OnEvent | StateTreeEvent.TargetChange | [115] N115 Check Targeting Group Matches[AI.Targeting.Actor.UnconciousNPC]; [116] N116 Check Targeting Data Exists for Targeting Group |
| T63 | Find a place to return the loot | Move to and Use Smart Object | OnStateCompleted | None | — |
| T64 | React to Spotting Loot | Root | OnStateCompleted | None | — |
| T65 | React to Spotting Loot | React to Downed NPC | OnEvent | StateTreeEvent.TargetChange | [117] N117 Check Targeting Group Matches[AI.Targeting.Actor.UnconciousNPC]; [118] N118 Check Targeting Data Exists for Targeting Group |
| T66 | Get Target | Collect Loot | OnStateCompleted | None | — |
| T67 | Collect Loot | Return Loot | OnStateSucceeded | None | — |
| T68 | Collect Loot | Root | OnStateFailed | None | — |
| T69 | React to Stims (Guard) | Root | OnStateCompleted | None | — |
| T70 | React to Stims (Guard) | React to Downed NPC | OnEvent | StateTreeEvent.TargetChange | [119] N119 Check Targeting Group Matches[AI.Targeting.Actor.UnconciousNPC]; [120] N120 Check Targeting Data Exists for Targeting Group |
| T71 | React to Downed NPC | Root | OnStateCompleted | None | — |
| T72 | Post-Revival Behavior | React to Downed NPC | OnEvent | StateTreeEvent.TargetChange | [121] N121 Check Targeting Group Matches[AI.Targeting.Actor.UnconciousNPC]; [122] N122 Check Targeting Data Exists for Targeting Group |
| T73 | Find Location | Search Area around incapacitate | OnStateCompleted | None | — |
| T74 | Search Area around incapacitate | Root | OnStateCompleted | None | — |
| T75 | Post-Smoke Behavior | React to Downed NPC | OnEvent | StateTreeEvent.TargetChange | [123] N123 Check Targeting Group Matches[AI.Targeting.Actor.UnconciousNPC]; [124] N124 Check Targeting Data Exists for Targeting Group |
| T76 | Find Location | Search Area | OnStateCompleted | None | — |
| T77 | Search Area | Root | OnStateCompleted | None | — |
| T78 | React to projectile visible | React to Stims (Guard) | OnEvent | StateTreeEvent.StimChange | — |
| T79 | React to projectile visible | Root | OnEvent | StateTreeEvent.TargetChange | [125] N125 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Projectile]; [126] N126 Check Targeting Data Exists for Targeting Group |
| T80 | React to projectile visible | React to Downed NPC | OnEvent | StateTreeEvent.TargetChange | [127] N127 Check Targeting Group Matches[AI.Targeting.Actor.UnconciousNPC]; [128] N128 Check Targeting Data Exists for Targeting Group |
| T81 | Grab Target From Event | Set Focus | OnStateSucceeded | None | [129] N129 Object Is Valid |
| T82 | Grab Target From Event | Root | OnStateCompleted | None | — |
| T83 | Set Focus | Raise Alertness | OnStateCompleted | None | — |
| T84 | Raise Alertness | Initial Investigation VO | OnStateCompleted | None | — |
| T85 | Initial Investigation VO | Delay until we lose target | OnStateCompleted | None | — |
| T86 | React To Conversation Event | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | [130] N130 TATState Tree Condition Main Target Matches Detection; [131] N131 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T87 | React To Conversation Event | React to Intruder (Spotted) | OnEvent | StateTreeEvent.TargetChange | [132] N132 TATState Tree Condition Main Target Matches Detection; [133] N133 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T88 | React To Conversation Event | Root | OnStateCompleted | None | — |
| T89 | Extract | Look At Target | OnStateCompleted | None | — |
| T90 | Look At Target | Delay | OnStateCompleted | None | — |
| T91 | Delay | Play VO | OnStateCompleted | None | — |
| T92 | Play VO | Send Event Back to original character | OnStateCompleted | None | — |
| T93 | React To Shared Target | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | [134] N134 TATState Tree Condition Main Target Matches Detection; [135] N135 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T94 | React To Shared Target | React to Intruder (Spotted) | OnEvent | StateTreeEvent.TargetChange | [136] N136 TATState Tree Condition Main Target Matches Detection; [137] N137 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T95 | React To Shared Target | Root | OnStateCompleted | None | — |
| T96 | Extract | Look At Target | OnStateCompleted | None | — |
| T97 | Look At Target | Delay | OnStateCompleted | None | — |
| T98 | Delay | Clear Focus | OnStateCompleted | None | — |
| T99 | Play VO | Clear Focus | OnStateCompleted | None | — |
| T100 | Clear Focus | Send Event Back to original character | OnStateCompleted | None | — |
| T101 | Send Event Back to original character | Handle Target Actor | OnStateCompleted | None | — |
| T102 | Set Attitude To Hostile | Move To Last Known Position | OnStateCompleted | None | — |
| T103 | Move To Last Known Position | Root | OnStateCompleted | None | — |
| T104 | Move To Last Known Position | Root | OnStateCompleted | None | — |
| T105 | React to Intruder (Almost Spotted) | Root | OnStateCompleted | None | — |
| T106 | React to Intruder (Almost Spotted) | React To Conversation Event | OnEvent | StateTreeEvent.ConversationEvent | — |
| T107 | React to Intruder (Almost Spotted) | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | [140] N140 TATState Tree Condition Main Target Matches Detection; [141] N141 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T108 | Grab Target From Event | Try Find Intruder | OnStateCompleted | None | — |
| T109 | Try Find Intruder | React to spotting Intruder | OnTick | None | [142] N142 TATState Tree Condition Target Detection |
| T110 | Try Find Intruder | React to Stims (Guard) | OnEvent | StateTreeEvent.StimChange | — |
| T111 | Clear Focus | Move to intruder | OnStateCompleted | None | — |
| T112 | Move to intruder | Root | OnStateCompleted | None | — |
| T113 | Intruder no longer suspicious | React to spotting Intruder | OnTick | None | [143] N143 Check Target Has Gameplay Tag[Status.SuspiciousAction]; [144] N144 Check Target Has Gameplay Tag[Status.PrivateSpace.IdentifiedIntruder] |
| T114 | Intruder no longer suspicious | Root | OnStateCompleted | None | — |
| T115 | React to Intruder (Spotted) | Root | OnStateCompleted | None | — |
| T116 | Intruder Reaction | Intruder no longer suspicious (Spotted) | OnTick | None | [145] N145 Check Target Has Gameplay Tag[Status.SuspiciousAction]; [146] N146 Check Target Has Gameplay Tag[Status.PrivateSpace.Intruding] |
| T117 | Intruder no longer suspicious (Spotted) | Intruder Reaction | OnTick | None | [147] N147 Check Target Has Gameplay Tag[Status.SuspiciousAction]; [148] N148 Check Target Has Gameplay Tag[Status.PrivateSpace.IdentifiedIntruder] |
| T118 | Intruder no longer suspicious (Spotted) | Root | OnStateCompleted | None | — |
| T119 | React to Damage | Root | OnStateCompleted | None | — |
| T120 | Set Stim Location From Event | Extract Stim Location | OnStateCompleted | None | — |
| T121 | Extract Stim Location | Raise Alertness | OnStateCompleted | None | — |
| T122 | Raise Alertness | Look At Location | OnStateCompleted | None | — |
| T123 | Look At Location | Try to Find Culprit | OnStateCompleted | None | — |
| T124 | Trigger VO | Wait for Turn to Finish | OnStateCompleted | None | — |
| T125 | Try to Find Culprit | Culprit Found | OnStateSucceeded | None | — |
| T126 | Try to Find Culprit | Culprit Not Found | OnStateFailed | None | — |
| T127 | Set Attitude | Wait for Combat Target Changed | OnStateCompleted | None | — |
| T128 | Search Near Damage Location | React to Intruder (Almost Spotted) | OnEvent | StateTreeEvent.TargetChange | [149] N149 TATState Tree Condition Main Target Matches Detection; [150] N150 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T129 | Search Near Damage Location | React to Intruder (Spotted) | OnEvent | StateTreeEvent.TargetChange | [151] N151 TATState Tree Condition Main Target Matches Detection; [152] N152 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Suspicious] |
| T130 | Search Near Damage Location | Combat | OnEvent | StateTreeEvent.TargetChange | [153] N153 TATState Tree Condition Main Targeting Group Matches[AI.Targeting.Actor.Hostile]; [154] N154 Check Targeting Data Exists for Targeting Group |
| T131 | Search Near Damage Location | Root | OnStateCompleted | None | — |
| T132 | React to Player Tool | Root | OnStateCompleted | None | — |
| T133 | Grab Target From Event | Claim | OnStateCompleted | None | — |
| T134 | Claim | Raise Alertness | OnStateSucceeded | None | — |
| T135 | Claim | Root | OnStateFailed | None | — |
| T136 | Raise Alertness | VO Line | OnStateCompleted | None | — |
| T137 | VO Line | Move to and Use Smart Object | OnStateCompleted | None | — |
| T138 | Move to and Use Smart Object | VO Line | OnStateCompleted | None | — |
| T139 | VO Line | Root | OnStateCompleted | None | — |
| T140 | Clear Focus | Trigger Cower Ability | OnStateCompleted | None | — |
| T141 | Trigger Cower Ability | Root | OnEvent | StateTreeEvent.GameplayTagChange | [155] N155 Check Gameplay Tag Event Matches[Status.Cowering] |
| T142 | Clear Focus | Delay | OnStateCompleted | None | — |
| T143 | Delay | Post-Revival Behavior | OnEvent | StateTreeEvent.GameplayTagChange | [156] N156 Check Gameplay Tag Event Matches[Condition.Negative.Unconscious] |
| T144 | Clear Focus | Trigger In Smoke Ability | OnStateCompleted | None | — |
| T145 | Trigger In Smoke Ability | Post-Smoke Behavior | OnEvent | StateTreeEvent.GameplayTagChange | [157] N157 Check Gameplay Tag Event Matches[Status.InSmoke] |
| T146 | Forced Agro | Root | OnEvent | StateTreeEvent.TargetChange | [158] N158 Check Targeting Group Matches[AI.Targeting.Actor.ForcedAgroTarget]; [159] N159 TATState Tree Condition Main Target Matches Actor |
| T147 | Combat | Root | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Difficulty Evaluator | global/cond | 0 | `{"Difficulty": "ETATDifficulty::Normal", "VigilantLoopCount": 1}` |
| N1 | Add Targeting Groups | Root | 2 | `{"AIController": null, "Assets": [{"AssetPathName": "/Game/AI/StateTrees/Targeting/DA_TargetingConsideration_HostileActor.DA_TargetingConsideration_HostileActor", "SubPathString": ""}, {"AssetPathName": "/Game/AI/StateTr` |
| N2 | Clear Focus | Reset Focus | 5 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_8'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.10"}}` |
| N3 | TATState Tree Task Set Alertness | Set Alertness | 11 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |
| N4 | Run Env Query | EQS | 14 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 0}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N5 | TATState Tree Task Set Blackboard Value | Set Target Location in Blackboard | 17 | `{"AIController": null, "Location": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "BlackboardKeyName": "TargetLocation"}` |
| N6 | Get Actor Location | global/cond | 0 | `{"Difficulty": "ETATDifficulty::Normal", "VigilantLoopCount": 1}` |
| N7 | Run Env Query | Run EQS to Find Investigation Location | 19 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 1}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N8 | [TAT] Move To | Move to nearby location | 21 | `{"bContinuousGoalTracking": true, "bShouldDirectMove": false, "AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterCla` |
| N9 | STT Use Smart Object with Target Slot Handle | Move To Smart Object | 23 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetSlotHandle_C'ST_Guard:STT_UseSmartObjectWithTargetSlotHandle_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.35"}}` |
| N10 | TATState Tree Task Loop | Loop | 25 | `{"MaxLoopCount": 4, "LoopCount": {"RefAccessIndex": {"Value": 2}}}` |
| N11 | Send Gameplay Event | Reset Escalation | 27 | `{"InstanceObject": {"ObjectName": "STT_SendGameplayEvent_C'ST_Guard:STT_SendGameplayEvent_C_1'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.23"}}` |
| N12 | TATState Tree Task Extract Main Target Data from Event | Grab target from the event | 31 | `{"AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 3}}}` |
| N13 | TATState Tree Task Set Individual Knowledge | Remember the player so we don't greet them again | 33 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "AI.Knowledge.Observed"}, "TagShouldExpireIn": 0.0}` |
| N14 | Set Focus (Actor) | Look at target | 35 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Guard:STT_SetFocus_C_5'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.26"}}` |
| N15 | Request Voice Line | VO Line | 37 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_9'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.20"}}` |
| N16 | Clear Focus | Reset Focus | 39 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_9'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.11"}}` |
| N17 | Extract Target From Targeting Group | Grab Target From Event | 42 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.IncorrectOrBroken"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 4}}}` |
| N18 | TATState Tree Task Update Knowledge Of Actor | Reactions | 44 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 5}}}` |
| N19 | Scoped Individual Knowledge | Reactions | 45 | `{"AIController": null, "Target": null, "KnowledgeTag": {"TagName": "IndividualKnowledge.InteractingWithActor"}}` |
| N20 | Request Conditional Voice Line | VO Line | 48 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Guard:STT_RequestVOLine_Conditional_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.21"}}` |
| N21 | Set Focus (Actor) | Look At | 50 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Guard:STT_SetFocus_C_6'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.27"}}` |
| N22 | Delay Task | Delay | 52 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N23 | Clear Focus | Clear Focus | 54 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_10'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.4"}}` |
| N24 | Request Conditional Voice Line | VO Line | 56 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Guard:STT_RequestVOLine_Conditional_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.22"}}` |
| N25 | TATState Tree Task Set Individual Knowledge | Remember the broken object so we don't trigger again | 58 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "AI.Knowledge.Observed"}, "TagShouldExpireIn": 0.0}` |
| N26 | Request Voice Line | VO Line | 61 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_10'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.12"}}` |
| N27 | TATState Tree Task Set Blackboard Value | Set Target Location in Blackboard | 64 | `{"AIController": null, "Location": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "BlackboardKeyName": "TargetLocation"}` |
| N28 | Get Actor Location | global/cond | 1 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N29 | Run Env Query | Run EQS to Find Investigation Location | 66 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 6}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N30 | TATState Tree Task Set Individual Knowledge | Remember Actor | 69 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "IndividualKnowledge.IncorrectObjectRecentlySpotted"}, "TagShouldExpireIn": 15.0}` |
| N31 | STT Use Smart Object with Target Actor | Move to and Use Smart Object | 71 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Guard:STT_UseSmartObjectWithTargetActor_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.32"}}` |
| N32 | TATState Tree Task Set Individual Knowledge | Can't reach actor, mark so we don't try again. | 73 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "IndividualKnowledge.IncorrectObject.CantReach"}, "TagShouldExpireIn": 0.0}` |
| N33 | Request Voice Line | VO Line | 75 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_11'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.13"}}` |
| N34 | Delay Task | DELAY | 77 | `{"duration": 2.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N35 | Run Env Query | Find a place to return the loot | 80 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 7}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N36 | STT Use Smart Object with Target Slot Handle | Move to and Use Smart Object | 82 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetSlotHandle_C'ST_Guard:STT_UseSmartObjectWithTargetSlotHandle_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.36"}}` |
| N37 | Extract Target From Targeting Group | Get Target | 85 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Loot"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 8}}}` |
| N38 | STT Use Smart Object with Target Actor | Collect Loot | 87 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Guard:STT_UseSmartObjectWithTargetActor_C_4'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.33"}}` |
| N39 | Run Env Query | Find Location | 92 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 9}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N40 | Run Env Query | Find Location | 96 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 10}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": ` |
| N41 | Extract Target From Targeting Group | Grab Target From Event | 100 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Projectile"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 11}}}` |
| N42 | Set Focus (Actor) | Set Focus | 102 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Guard:STT_SetFocus_C_7'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.28"}}` |
| N43 | TATState Tree Task Set Alertness | Raise Alertness | 104 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Suspicious", "RunUntilAnimationFinished": true}` |
| N44 | Request Voice Line | Initial Investigation VO | 106 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_12'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.14"}}` |
| N45 | Delay Task | Delay until we lose target | 108 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N46 | Extract Conversation Voice Line Data | Extract | 111 | `{"AIController": null, "FromActor": {"RefAccessIndex": {"Value": 12}}, "VOLineToPlay": {"RefAccessIndex": {"Value": 13}}, "DelayBeforeVoice": {"RefAccessIndex": {"Value": 15}}, "DelayAfterVoice": {"RefAccessIndex": {"Val` |
| N47 | Set Focus (Actor) | Look At Target | 113 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Guard:STT_SetFocus_C_8'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.29"}}` |
| N48 | Delay Task | Delay | 115 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N49 | Request Voice Line | Play VO | 117 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_13'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.15"}}` |
| N50 | TATState Tree Send Event to NPC | Send Event Back to original character | 119 | `{"AIController": null, "TargetNPC": null, "EventTagToUse": {"TagName": "StateTreeEvent.ConversationEvent.Response"}}` |
| N51 | Extract Conversation Share Target Data | Extract | 122 | `{"SharedTargetActor": {"RefAccessIndex": {"Value": 16}}, "SharedLocationVector": {"RefAccessIndex": {"Value": 21}}, "AIController": null, "FromActor": {"RefAccessIndex": {"Value": 17}}, "VOLineToPlay": {"RefAccessIndex":` |
| N52 | Set Focus (Actor) | Look At Target | 124 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Guard:STT_SetFocus_C_9'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.30"}}` |
| N53 | Delay Task | Delay | 126 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N54 | Request Voice Line | Play VO | 128 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_14'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.16"}}` |
| N55 | Clear Focus | Clear Focus | 130 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_11'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.5"}}` |
| N56 | TATState Tree Send Event to NPC | Send Event Back to original character | 132 | `{"AIController": null, "TargetNPC": null, "EventTagToUse": {"TagName": "StateTreeEvent.ConversationEvent.Response"}}` |
| N57 | Set Individual Attitude To Target | Set Attitude To Hostile | 135 | `{"InstanceObject": {"ObjectName": "STT_SetAttitudeToTarget_C'ST_Guard:STT_SetAttitudeToTarget_C_1'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.24"}}` |
| N58 | Extract Target From Targeting Group | Grab Target From Event | 141 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.Suspicious"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 22}}}` |
| N59 | TATState Tree Task Update Knowledge Of Actor | Try Find Intruder | 143 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 23}}}` |
| N60 | Clear Focus | Clear Focus | 145 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_12'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.6"}}` |
| N61 | TATState Tree Task Extract Stim Data from Event | Set Stim Location From Event | 154 | `{"AIController": null, "ResultStim": {"RefAccessIndex": {"Value": 24}}, "ResultBehaviors": {"RefAccessIndex": {"Value": 25}}, "OutOuterSearchRadius": {"RefAccessIndex": {"Value": 65535}}, "OutInnerSearchRadius": {"RefAcc` |
| N62 | TATState Tree Task Update Knowledge Of Actor | Extract Stim Location | 156 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 26}}}` |
| N63 | TATState Tree Task Set Alertness | Raise Alertness | 158 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Combat", "RunUntilAnimationFinished": false}` |
| N64 | TATState Tree Task Rotate to Face | Look At Location | 160 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::FaceLocation", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "Precisi` |
| N65 | Request Voice Line | Trigger VO | 162 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_15'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.17"}}` |
| N66 | Delay Task | Wait for Turn to Finish | 164 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N67 | Run Env Query | Try to Find Culprit | 166 | `{"ResultActor": {"RefAccessIndex": {"Value": 27}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": ` |
| N68 | Set Individual Attitude To Target | Set Attitude | 169 | `{"InstanceObject": {"ObjectName": "STT_SetAttitudeToTarget_C'ST_Guard:STT_SetAttitudeToTarget_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.25"}}` |
| N69 | Delay Task | Wait for Combat Target Changed | 171 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N70 | Extract Target From Targeting Group | Grab Target From Event | 176 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.PlayerTools"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 28}}}` |
| N71 | STT Use Smart Object with Target Actor | Claim | 178 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Guard:STT_UseSmartObjectWithTargetActor_C_5'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.34"}}` |
| N72 | TATState Tree Task Set Alertness | Raise Alertness | 180 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |
| N73 | Request Voice Line | VO Line | 182 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_16'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.18"}}` |
| N74 | STT Use Smart Object with Claimed Handle | Move to and Use Smart Object | 184 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithClaimedHandle_C'ST_Guard:STT_UseSmartObjectWithClaimedHandle_C_1'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.31"}}` |
| N75 | Request Voice Line | VO Line | 186 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_17'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.19"}}` |
| N76 | Clear Focus | Clear Focus | 191 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_13'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.7"}}` |
| N77 | Delay Task | Trigger Cower Ability | 193 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N78 | Clear Focus | Clear Focus | 196 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_14'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.8"}}` |
| N79 | Delay Task | Delay | 198 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N80 | Clear Focus | Clear Focus | 201 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_15'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.9"}}` |
| N81 | Trigger Gameplay Ability By Class | Trigger In Smoke Ability | 203 | `{"AIController": null, "AbilityClassToTrigger": {"ObjectName": "BlueprintGeneratedClass'GA_NPC_InSmoke_C'", "ObjectPath": "/Game/Gameplay/Abilities/GA_NPC_InSmoke.0"}, "EndAbilityOnTaskExit": true, "IsFinished": false}` |
| N82 | Check Gameplay Tag Event Matches | global/cond | 2 | `{"AIController": null, "Assets": [{"AssetPathName": "/Game/AI/StateTrees/Targeting/DA_TargetingConsideration_HostileActor.DA_TargetingConsideration_HostileActor", "SubPathString": ""}, {"AssetPathName": "/Game/AI/StateTr` |
| N83 | Check Target Has Gameplay Tag | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N84 | Check Gameplay Tag Event Matches | global/cond | 4 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N85 | Check Gameplay Tag Event Matches | global/cond | 5 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_8'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.10"}}` |
| N86 | Check Target Has Gameplay Tag | global/cond | 6 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N87 | TATState Tree Condition Main Targeting Group Matches | global/cond | 7 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N88 | TATState Tree Condition Main Target Matches Actor | global/cond | 8 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 2}}` |
| N89 | Check Target Has Gameplay Tag | global/cond | 9 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N90 | TATState Tree Condition Main Targeting Group Matches | global/cond | 10 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N91 | Check Targeting Data Exists for Targeting Group | global/cond | 11 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |
| N92 | Is Carrying Major Loot | global/cond | 12 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": null, "ID": "957BA40C-4709FDCA-EE4FA990-8B9F5F3D", "Name": "LoopCount", "ValueType": "EPropertyBagPropertyType::Int32", "ContainerType": "EPropertyBagContainerType::N` |
| N93 | Check Stim Event Matches | global/cond | 13 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N94 | TATState Tree Condition Main Target Matches Detection | global/cond | 14 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 65535}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 0}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N95 | TATState Tree Condition Main Targeting Group Matches | global/cond | 15 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Vector'", "ObjectPath": "/Script/CoreUObject"}, "ID": "C44FEC52-429EA446-7B084A9B-0300B4FE", "Name": "SearchLocation", "ValueType": "EPropertyBa` |
| N96 | TATState Tree Condition Main Target Matches Detection | global/cond | 16 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N97 | TATState Tree Condition Main Targeting Group Matches | global/cond | 17 | `{"AIController": null, "Location": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "BlackboardKeyName": "TargetLocation"}` |
| N98 | Check Targeting Group Matches | global/cond | 18 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N99 | Check Targeting Group Matches | global/cond | 19 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 1}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N100 | TATState Tree Condition Main Targeting Group Matches | global/cond | 20 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N101 | Check Targeting Data Exists for Targeting Group | global/cond | 21 | `{"bContinuousGoalTracking": true, "bShouldDirectMove": false, "AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterCla` |
| N102 | Check Targeting Group Matches | global/cond | 22 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N103 | Check Targeting Data Exists for Targeting Group | global/cond | 23 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetSlotHandle_C'ST_Guard:STT_UseSmartObjectWithTargetSlotHandle_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.35"}}` |
| N104 | STC Blackboard Actor Is Set | global/cond | 24 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N105 | Check Target Has Gameplay Tag | global/cond | 25 | `{"MaxLoopCount": 4, "LoopCount": {"RefAccessIndex": {"Value": 2}}}` |
| N106 | Check Targeting Group Matches | global/cond | 26 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N107 | TATState Tree Condition Main Targeting Group Matches | global/cond | 27 | `{"InstanceObject": {"ObjectName": "STT_SendGameplayEvent_C'ST_Guard:STT_SendGameplayEvent_C_1'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.23"}}` |
| N108 | Bool Compare | global/cond | 28 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": null, "ID": "E6EB7260-476FFCAE-529897B1-F4DB85E9", "Name": "ResetAlertness", "ValueType": "EPropertyBagPropertyType::Bool", "ContainerType": "EPropertyBagContainerTyp` |
| N109 | Check Targeting Data Exists for Targeting Group | global/cond | 29 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "183CA90F-4244A039-4B61F6B2-DA581AC3", "Name": "Target", "ValueType": "EPropertyBagPropertyType:` |
| N110 | Check Targeting Group Matches | global/cond | 30 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N111 | Check Targeting Data Exists for Targeting Group | global/cond | 31 | `{"AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 3}}}` |
| N112 | Check Target Has Gameplay Tag | global/cond | 32 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N113 | Check Target Has Gameplay Tag | global/cond | 33 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "AI.Knowledge.Observed"}, "TagShouldExpireIn": 0.0}` |
| N114 | Has Individual Knowledge | global/cond | 34 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N115 | Check Targeting Group Matches | global/cond | 35 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Guard:STT_SetFocus_C_5'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.26"}}` |
| N116 | Check Targeting Data Exists for Targeting Group | global/cond | 36 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N117 | Check Targeting Group Matches | global/cond | 37 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_9'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.20"}}` |
| N118 | Check Targeting Data Exists for Targeting Group | global/cond | 38 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N119 | Check Targeting Group Matches | global/cond | 39 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_9'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.11"}}` |
| N120 | Check Targeting Data Exists for Targeting Group | global/cond | 40 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "D28CDA61-46F71DC4-4D094FA6-D292CBAD", "Name": "Target", "ValueType": "EPropertyBagPropertyType:` |
| N121 | Check Targeting Group Matches | global/cond | 41 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N122 | Check Targeting Data Exists for Targeting Group | global/cond | 42 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.IncorrectOrBroken"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 4}}}` |
| N123 | Check Targeting Group Matches | global/cond | 43 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N124 | Check Targeting Data Exists for Targeting Group | global/cond | 44 | `{"AIController": null, "Target": null, "ResultLastKnownLocation": {"RefAccessIndex": {"Value": 5}}}` |
| N125 | TATState Tree Condition Main Targeting Group Matches | global/cond | 45 | `{"AIController": null, "Target": null, "KnowledgeTag": {"TagName": "IndividualKnowledge.InteractingWithActor"}}` |
| N126 | Check Targeting Data Exists for Targeting Group | global/cond | 46 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N127 | Check Targeting Group Matches | global/cond | 47 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N128 | Check Targeting Data Exists for Targeting Group | global/cond | 48 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Guard:STT_RequestVOLine_Conditional_C_2'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.21"}}` |
| N129 | Object Is Valid | global/cond | 49 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N130 | TATState Tree Condition Main Target Matches Detection | global/cond | 50 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Guard:STT_SetFocus_C_6'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.27"}}` |
| N131 | TATState Tree Condition Main Targeting Group Matches | global/cond | 51 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N132 | TATState Tree Condition Main Target Matches Detection | global/cond | 52 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N133 | TATState Tree Condition Main Targeting Group Matches | global/cond | 53 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N134 | TATState Tree Condition Main Target Matches Detection | global/cond | 54 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Guard:STT_ClearFocus_C_10'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.4"}}` |
| N135 | TATState Tree Condition Main Targeting Group Matches | global/cond | 55 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N136 | TATState Tree Condition Main Target Matches Detection | global/cond | 56 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Guard:STT_RequestVOLine_Conditional_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.22"}}` |
| N137 | TATState Tree Condition Main Targeting Group Matches | global/cond | 57 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N138 | Object Is Valid | global/cond | 58 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "AI.Knowledge.Observed"}, "TagShouldExpireIn": 0.0}` |
| N139 | Object Is Valid Copy | global/cond | 59 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N140 | TATState Tree Condition Main Target Matches Detection | global/cond | 60 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N141 | TATState Tree Condition Main Targeting Group Matches | global/cond | 61 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_10'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.12"}}` |
| N142 | TATState Tree Condition Target Detection | global/cond | 62 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Vector'", "ObjectPath": "/Script/CoreUObject"}, "ID": "E3519C8D-456988C0-D21752A7-AF4FAB21", "Name": "SearchLocation", "ValueType": "EPropertyBa` |
| N143 | Check Target Has Gameplay Tag | global/cond | 63 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N144 | Check Target Has Gameplay Tag | global/cond | 64 | `{"AIController": null, "Location": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "BlackboardKeyName": "TargetLocation"}` |
| N145 | Check Target Has Gameplay Tag | global/cond | 65 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N146 | Check Target Has Gameplay Tag | global/cond | 66 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 6}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N147 | Check Target Has Gameplay Tag | global/cond | 67 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'EAlertnessLevel'", "ObjectPath": "/Script/OSEAI"}, "ID": "A105C712-402C5E24-F34754BA-83501E25", "Name": "AlertnessToRaiseTo", "ValueType": "EPro` |
| N148 | Check Target Has Gameplay Tag | global/cond | 68 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N149 | TATState Tree Condition Main Target Matches Detection | global/cond | 69 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "IndividualKnowledge.IncorrectObjectRecentlySpotted"}, "TagShouldExpireIn": 15.0}` |
| N150 | TATState Tree Condition Main Targeting Group Matches | global/cond | 70 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N151 | TATState Tree Condition Main Target Matches Detection | global/cond | 71 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetActor_C'ST_Guard:STT_UseSmartObjectWithTargetActor_C_3'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.32"}}` |
| N152 | TATState Tree Condition Main Targeting Group Matches | global/cond | 72 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N153 | TATState Tree Condition Main Targeting Group Matches | global/cond | 73 | `{"AIController": null, "Target": null, "ShouldAdd": true, "Tag": {"TagName": "IndividualKnowledge.IncorrectObject.CantReach"}, "TagShouldExpireIn": 0.0}` |
| N154 | Check Targeting Data Exists for Targeting Group | global/cond | 74 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N155 | Check Gameplay Tag Event Matches | global/cond | 75 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Guard:STT_RequestVOLine_C_11'", "ObjectPath": "/Game/AI/StateTrees/ST_Guard.13"}}` |
| N156 | Check Gameplay Tag Event Matches | global/cond | 76 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N157 | Check Gameplay Tag Event Matches | global/cond | 77 | `{"duration": 2.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N158 | Check Targeting Group Matches | global/cond | 78 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'SmartObjectSlotHandle'", "ObjectPath": "/Script/SmartObjectsModule"}, "ID": "B88B3893-4AD5A2F4-4CE716B0-CB98048D", "Name": "Slot", "ValueType": ` |
| N159 | TATState Tree Condition Main Target Matches Actor | global/cond | 79 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |

## Linked subtrees

- S5 `Locked Down` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_Lockdown.0`
- S17 `Patrolling` → `/Game/AI/StateTrees/SubTrees/ST_Patrol.0`
- S39 `Move to intruder` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0`
- S51 `React to Stims (Guard)` → `/Game/AI/StateTrees/SubTrees/ST_InvestigateStims_Guard.0`
- S52 `React to Downed NPC` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_ReviveNPC.0`
- S55 `Search Area around incapacitate` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0`
- S58 `Search Area` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0`
- S80 `Move To Last Known Position` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0`
- S82 `Move To Last Known Position` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0`
- S87 `Move to intruder` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0`
- S88 `React to spotting Intruder` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_SpottedIntruderReaction.0`
- S89 `Intruder no longer suspicious` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_IntruderNoLongerSuspicious.0`
- S91 `Intruder Reaction` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_SpottedIntruderReaction.0`
- S92 `Intruder no longer suspicious (Spotted)` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_IntruderNoLongerSuspicious.0`
- S105 `Search Near Damage Location` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0`
- S113 `Combat` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.0`
- S125 `Combat` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat.0`
