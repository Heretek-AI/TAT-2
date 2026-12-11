# ST_InvestigateStims_Civilian — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_InvestigateStims_Civilian.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=6 transitions=3 nodes=10 (tasks=2 conditions=8) · Params=['StimInfo', 'Behaviors']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Set Stim Location From Event :: TATState Tree Task Extract Stim Data from Event" as S1
    state "Don't react to alarm you aren't set to :: Delay Task" as S2
    state "React To Generic Light Stim → ST_Subtree_GeneralInvestigateStim" as S3
    state "React To Generic Heavy Stim → ST_TriggerFlee_Civilian" as S4
    state "React to Share Knowledge → ST_Subtree_GeneralInvestigateStim" as S5

    S1 --> S2 : "OnStateCompleted:None"
    S2 --> [*] exit : "OnStateSucceeded:None"
    S2 --> [*] fail : "OnStateFailed:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Set Stim Location From Event | Don't react to alarm you aren't set to | OnStateCompleted | None | — |
| T1 | Don't react to alarm you aren't set to | EXIT(65534) | OnStateSucceeded | None | — |
| T2 | Don't react to alarm you aren't set to | FAIL(65533) | OnStateFailed | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | TATState Tree Task Extract Stim Data from Event | Set Stim Location From Event | 2 | `{"AIController": null, "ResultStim": {"RefAccessIndex": {"Value": 0}}, "ResultBehaviors": {"RefAccessIndex": {"Value": 1}}, "OutOuterSearchRadius": {"RefAccessIndex": {"Value": 65535}}, "OutInnerSearchRadius": {"RefAcces` |
| N1 | Delay Task | Don't react to alarm you aren't set to | 4 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N2 | TATState Tree Condition Stim | global/cond | 0 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N3 | Check Stim Data Instigator matches private zone tags on actor | global/cond | 1 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N4 | TATState Tree Condition Stim | global/cond | 2 | `{"AIController": null, "ResultStim": {"RefAccessIndex": {"Value": 0}}, "ResultBehaviors": {"RefAccessIndex": {"Value": 1}}, "OutOuterSearchRadius": {"RefAccessIndex": {"Value": 65535}}, "OutInnerSearchRadius": {"RefAcces` |
| N5 | Check Stim Data instigator matches attitude | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N6 | TATState Tree Condition Stim | global/cond | 4 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N7 | Check Stim Data instigator matches attitude | global/cond | 5 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'EAlertnessLevel'", "ObjectPath": "/Script/OSEAI"}, "ID": "A105C712-402C5E24-F34754BA-83501E25", "Name": "AlertnessToRaiseTo", "ValueType": "EPro` |
| N8 | TATState Tree Condition Stim | global/cond | 6 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Actor'", "ObjectPath": "/Script/Engine"}, "ID": "15866DFC-47F2348E-512B3594-DDD23371", "Name": "TargetActor", "ValueType": "EPropertyBagProperty` |
| N9 | Check Stim Data instigator matches attitude Copy | global/cond | 7 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'EAlertnessLevel'", "ObjectPath": "/Script/OSEAI"}, "ID": "A105C712-402C5E24-F34754BA-83501E25", "Name": "AlertnessToRaiseTo", "ValueType": "EPro` |

## Linked subtrees

- S3 `React To Generic Light Stim` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S4 `React To Generic Heavy Stim` → `/Game/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.0` present=True
- S5 `React to Share Knowledge` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
