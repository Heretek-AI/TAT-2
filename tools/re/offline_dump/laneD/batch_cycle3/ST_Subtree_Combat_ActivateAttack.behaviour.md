# ST_Subtree_Combat_ActivateAttack — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_Combat_ActivateAttack.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=4 transitions=4 nodes=6 (tasks=4 conditions=2) · Params=['Target', 'AbilityInput', 'DistanceToActivate', 'CombatPosition']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root :: TATState Tree Task Combat Positioning" as S0
    state "Activate :: Trigger Gameplay Ability By Input" as S1
    state "Ranged Attack :: Trigger ability via Gameplay Tag and Wait" as S2
    state "Wait :: Delay Task" as S3

    S1 --> [*] exit : "OnStateCompleted:None"
    S2 --> S0 : "OnStateCompleted:None"
    S3 --> S2 : "OnTick:None"
    S3 --> S1 : "OnTick:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Activate | EXIT(65534) | OnStateCompleted | None | — |
| T1 | Ranged Attack | Root | OnStateCompleted | None | — |
| T2 | Wait | Ranged Attack | OnTick | None | — |
| T3 | Wait | Activate | OnTick | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | TATState Tree Task Combat Positioning | Root | 1 | `{"AIController": null, "CombatPosition": "ECombatPosition::Close"}` |
| N1 | Trigger Gameplay Ability By Input | Activate | 3 | `{"AIController": null, "AbilityInputToTrigger": "EAbilityInputType::Ability_01", "EndAbilityOnTaskExit": false, "IsFinished": false}` |
| N2 | Trigger ability via Gameplay Tag and Wait | Ranged Attack | 5 | `{"InstanceObject": {"ObjectName": "STT_TriggerGameplayAbilityWithEvent_C'ST_Subtree_Combat_ActivateAttack:STT_TriggerGameplayAbilityWithEvent_C_0'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_Combat_ActivateA` |
| N3 | Delay Task | Wait | 7 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": true}` |
| N4 | Check Distance From Owner | global/cond | 0 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N5 | Check Target Has Gameplay Tag | global/cond | 1 | `{"AIController": null, "CombatPosition": "ECombatPosition::Close"}` |

## Linked subtrees

- (none)
