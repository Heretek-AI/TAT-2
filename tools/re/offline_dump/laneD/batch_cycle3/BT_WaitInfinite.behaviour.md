# BT_WaitInfinite — behaviour graph (Lane D, BehaviourTree)

Source: `extracted/json/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
RootNode: `/Game/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.1` · BlackboardAsset: `/Game/AI/Blackboards/BB_NPC_Base.0` present=True

## Tree

```mermaid
graph TD
    root["BTComposite_Selector_1 Selector"]
    task["BTTask_Wait'BT_WaitInfinite:BTTask_Wait_1'"]
    root --> task
    wait["BTTask_Wait_1 WaitTime=0.1"]
```

| Export | Type | Properties |
|---|---|---|
| BT_WaitInfinite | BehaviorTree | `{"RootNode": {"ObjectName": "BTComposite_Selector'BT_WaitInfinite:BTComposite_Selector_1'", "ObjectPath": "/Game/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.1"}, "BlackboardAsset": {"ObjectName": "BlackboardData'BB_NPC_Base'", "ObjectPath": "/Game/AI/Blackboards/BB_NPC_Base.0"}}` |
| BTComposite_Selector_1 | BTComposite_Selector | `{"Children": [{"ChildComposite": null, "ChildTask": {"ObjectName": "BTTask_Wait'BT_WaitInfinite:BTTask_Wait_1'", "ObjectPath": "/Game/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.2"}, "Decorators": [], "DecoratorOps": []}], "NodeName": "Wait Infinite", "TreeAsset": {"ObjectName": "BehaviorTree'BT_` |
| BTTask_Wait_1 | BTTask_Wait | `{"WaitTime": {"DefaultValue": 0.1}, "TreeAsset": {"ObjectName": "BehaviorTree'BT_WaitInfinite'", "ObjectPath": "/Game/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.0"}, "ParentNode": {"ObjectName": "BTComposite_Selector'BT_WaitInfinite:BTComposite_Selector_1'", "ObjectPath": "/Game/AI/BehaviorTrees` |
