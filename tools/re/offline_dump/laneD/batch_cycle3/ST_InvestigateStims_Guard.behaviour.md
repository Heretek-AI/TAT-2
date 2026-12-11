# ST_InvestigateStims_Guard — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_InvestigateStims_Guard.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=17 transitions=22 nodes=17 (tasks=7 conditions=10) · Params=['Behaviors', 'OutOuterSearchRadius', 'OutInnerSearchRadius']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Set Stim Location From Event :: TATState Tree Task Extract Stim Data from Event" as S1
    state "Handle Reactions or Non-Reactions :: Scoped Stim Investigation" as S2
    state "Register for Reaction Role :: Register for Reaction Role" as S3
    state "Delay Before Role Extraction :: Delay Task" as S4
    state "Run Substate Tree" as S5
    state "Extract Reaction Role from Event :: Extract Reaction Role" as S6
    state "Run Substate Tree without Event" as S7
    state "Substate Tree For Reaction" as S8
    state "Reactions :: Update Stim Info; Scoped Individual Knowledge" as S9
    state "Investigate If Needed" as S10
    state "Long Investigation → ST_Subtree_GeneralInvestigateStim" as S11
    state "Short Investigation → ST_Subtree_GeneralInvestigateStim" as S12
    state "React To Guard Calling For Help → ST_Subtree_GeneralInvestigateStim" as S13
    state "React To Touch Stim → ST_Subtree_GeneralInvestigateStim" as S14
    state "React to Share Knowledge → ST_Subtree_GeneralInvestigateStim" as S15
    state "Standby Behavior → ST_Standby_Guards" as S16

    S1 --> S2 : "OnStateCompleted:None"
    S3 --> S7 : "OnStateFailed:None"
    S4 --> S6 : "OnEvent:StateTreeEvent.ReactionRoleChange"
    S5 --> [*] exit : "OnStateSucceeded:None"
    S5 --> [*] fail : "OnStateFailed:None"
    S6 --> S5 : "OnStateCompleted:None"
    S7 --> [*] exit : "OnStateSucceeded:None"
    S7 --> [*] fail : "OnStateFailed:None"
    S10 --> [*] exit : "OnStateSucceeded:None"
    S10 --> [*] fail : "OnStateFailed:None"
    S11 --> [*] exit : "OnStateSucceeded:None"
    S11 --> [*] fail : "OnStateFailed:None"
    S12 --> [*] exit : "OnStateSucceeded:None"
    S12 --> [*] fail : "OnStateFailed:None"
    S13 --> [*] exit : "OnStateSucceeded:None"
    S13 --> [*] fail : "OnStateFailed:None"
    S14 --> [*] exit : "OnStateSucceeded:None"
    S14 --> [*] fail : "OnStateFailed:None"
    S15 --> [*] exit : "OnStateSucceeded:None"
    S15 --> [*] fail : "OnStateFailed:None"
    S16 --> [*] exit : "OnStateSucceeded:None"
    S16 --> [*] fail : "OnStateFailed:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Set Stim Location From Event | Handle Reactions or Non-Reactions | OnStateCompleted | None | — |
| T1 | Register for Reaction Role | Run Substate Tree without Event | OnStateFailed | None | — |
| T2 | Delay Before Role Extraction | Extract Reaction Role from Event | OnEvent | StateTreeEvent.ReactionRoleChange | — |
| T3 | Run Substate Tree | EXIT(65534) | OnStateSucceeded | None | — |
| T4 | Run Substate Tree | FAIL(65533) | OnStateFailed | None | — |
| T5 | Extract Reaction Role from Event | Run Substate Tree | OnStateCompleted | None | — |
| T6 | Run Substate Tree without Event | EXIT(65534) | OnStateSucceeded | None | — |
| T7 | Run Substate Tree without Event | FAIL(65533) | OnStateFailed | None | — |
| T8 | Investigate If Needed | EXIT(65534) | OnStateSucceeded | None | — |
| T9 | Investigate If Needed | FAIL(65533) | OnStateFailed | None | — |
| T10 | Long Investigation | EXIT(65534) | OnStateSucceeded | None | — |
| T11 | Long Investigation | FAIL(65533) | OnStateFailed | None | — |
| T12 | Short Investigation | EXIT(65534) | OnStateSucceeded | None | — |
| T13 | Short Investigation | FAIL(65533) | OnStateFailed | None | — |
| T14 | React To Guard Calling For Help | EXIT(65534) | OnStateSucceeded | None | — |
| T15 | React To Guard Calling For Help | FAIL(65533) | OnStateFailed | None | — |
| T16 | React To Touch Stim | EXIT(65534) | OnStateSucceeded | None | — |
| T17 | React To Touch Stim | FAIL(65533) | OnStateFailed | None | — |
| T18 | React to Share Knowledge | EXIT(65534) | OnStateSucceeded | None | — |
| T19 | React to Share Knowledge | FAIL(65533) | OnStateFailed | None | — |
| T20 | Standby Behavior | EXIT(65534) | OnStateSucceeded | None | — |
| T21 | Standby Behavior | FAIL(65533) | OnStateFailed | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | TATState Tree Task Extract Stim Data from Event | Set Stim Location From Event | 2 | `{"AIController": null, "ResultStim": {"RefAccessIndex": {"Value": 1}}, "ResultBehaviors": {"RefAccessIndex": {"Value": 0}}, "OutOuterSearchRadius": {"RefAccessIndex": {"Value": 3}}, "OutInnerSearchRadius": {"RefAccessInd` |
| N1 | Scoped Stim Investigation | Handle Reactions or Non-Reactions | 4 | `{"AIController": null, "stimId": -1}` |
| N2 | Register for Reaction Role | Register for Reaction Role | 6 | `{"AIController": null, "ReactingToStim": {"RefAccessIndex": {"Value": 1}}, "AllowToRunIfNoEventConfigExists": false, "ResultRegisteredRoleTag": {"RefAccessIndex": {"Value": 4}}}` |
| N3 | Delay Task | Delay Before Role Extraction | 8 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N4 | Extract Reaction Role | Extract Reaction Role from Event | 11 | `{"ResultRegisteredRoleTag": {"RefAccessIndex": {"Value": 4}}}` |
| N5 | Update Stim Info | Reactions | 15 | `{"AIController": null, "stimId": -1, "OutStimInfoLocation": {"RefAccessIndex": {"Value": 5}}}` |
| N6 | Scoped Individual Knowledge | Reactions | 16 | `{"AIController": null, "Target": null, "KnowledgeTag": {"TagName": "IndividualKnowledge.InteractingWithActor"}}` |
| N7 | Has Tag | global/cond | 0 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'StimInfo'", "ObjectPath": "/Script/OSEAI"}, "ID": "495CA4C0-4C26DA8B-88637E9A-ACDD247B", "Name": "CurrentStimInfo", "ValueType": "EPropertyBagPr` |
| N8 | Check Gameplay Tag Is Valid | global/cond | 1 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N9 | Has Tag | global/cond | 2 | `{"AIController": null, "ResultStim": {"RefAccessIndex": {"Value": 1}}, "ResultBehaviors": {"RefAccessIndex": {"Value": 0}}, "OutOuterSearchRadius": {"RefAccessIndex": {"Value": 3}}, "OutInnerSearchRadius": {"RefAccessInd` |
| N10 | Has Tag | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N11 | Has Tag | global/cond | 4 | `{"AIController": null, "stimId": -1}` |
| N12 | TATState Tree Condition Stim | global/cond | 5 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'GameplayTag'", "ObjectPath": "/Script/GameplayTags"}, "ID": "1832D379-476AAD13-E2D9F0B6-600A0CAB", "Name": "ResultRegisteredRoleTag", "ValueType` |
| N13 | TATState Tree Condition Stim | global/cond | 6 | `{"AIController": null, "ReactingToStim": {"RefAccessIndex": {"Value": 1}}, "AllowToRunIfNoEventConfigExists": false, "ResultRegisteredRoleTag": {"RefAccessIndex": {"Value": 4}}}` |
| N14 | Check Stim Data instigator matches attitude | global/cond | 7 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N15 | TATState Tree Condition Stim | global/cond | 8 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N16 | Check Stim Data instigator matches attitude | global/cond | 9 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'GameplayTag'", "ObjectPath": "/Script/GameplayTags"}, "ID": "9D787DE8-4FEC6FF9-7A88D995-EC6DAC4A", "Name": "Role", "ValueType": "EPropertyBagPro` |

## Linked subtrees

- S11 `Long Investigation` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S12 `Short Investigation` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S13 `React To Guard Calling For Help` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S14 `React To Touch Stim` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S15 `React to Share Knowledge` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S16 `Standby Behavior` → `/Game/AI/StateTrees/SubTrees/ST_Standby_Guards.0` present=True
