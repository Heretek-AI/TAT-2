# Breakables reconciliation — 1,563 (port) vs 1,897 (audit) (#3)

**Status:** reconciled as a **predicate/scope difference**, not a missing
extraction. Final audited total for the breakable family: **1,563**. The
`-334` delta stays recorded in `devices.json`; the predicate is **not** widened
this wave. Revisit at **M4** when breakables are implemented. Docs only; no
producer, generated-data, code or default change in this lane.

Issue: <https://github.com/Heretek-AI/TAT-2/issues/3>.

## 1. The port number is exact and reproducible

`game/data/generated/gameplay/devices.json` (producer
`tools/parse_tables.py` `write_device_manifest`) records:

```json
"breakables": {
  "count": 1563,
  "rule": "TATBreakableComponent + BP_BreakableComponent* (one component per breakable)",
  "by_class": {
    "BP_BreakableComponent_Base_C": 656,
    "BP_BreakableComponent_DisabledToggle_C": 215,
    "BP_BreakableComponent_Electrical_C": 72,
    "TATBreakableComponent": 620
  },
  "audit_expected": 1897,
  "audit_delta": -334
}
```

A read-only scan of the shared `extracted/json/Maps/**` dumps during this docs
pass (base `070b1d9`, no writes) agrees: **1,564** breakable component exports,
of which **1,563** join to a placed actor via `Outer.ObjectName`; the single
unowned export is the blueprint CDO inside
`Maps/Prototype/TempAssets/Windows/BP_BaseGrateStandardA.json`, not a placed
breakable. No placed actor carries two breakable components. The port's
one-per-placed-breakable count is therefore 1,563.

## 2. The audit number is a recorded constant, not an in-tree producer output

`1,897` is the pre-existing read-only audit value preserved in
`tools/parse_tables.py:4411-4433` (`DEVICE_AUDIT_EXPECTED["breakables"]`) and
surfaced in `devices.json` as `audit_expected`; it is not recomputed by any
in-tree script, so the audit's predicate is not available to diff against. The
commit that introduced the manifest records the same pairing: "21 families,
4,118 placements; 19 match the audit exactly … breakables 1,563 vs 1,897
documented as a delta" (`dbad647`).

## 3. What the 334 audited actors are believed to be

The only breakable-adjacent class in the shared dumps is
`TATSelfDestructRequirementComponent`: **342** exports, all in
`Guildhall_Gameplay.json` (146) and `OldManor_Gameplay.json` (196). Their
owners split exactly:

- **330** on `BP_Detector_LightBeam_C` — i.e. **every** authored light beam
  (the same 330 already counted in the separate `light_beams` family);
- **12** on variant-gated `DecalActor_*` actors, each carrying
  `_requirement: RequireVariant` / `SV_Quest_Tower_VariantB_On`.

`1,563 + 330 + 4 = 1,897` is an exact arithmetic fit: the audit's breakable
predicate is **believed** to have included the 330 self-destruct light-beam
devices (double-counting them against `light_beams`) plus **4** of the 12
variant-gated decals. The 4-vs-12 split is **not provable**: the audit script is
not in-tree and 8 of the 342 self-destruct exports are unaccounted for. This is
recorded as a belief, not a measurement.

What is certain from the dumps: `TATSelfDestructRequirementComponent` is a
scene-requirement / self-destruct mechanic, not the damage-driven
`TATBreakableComponent` / `BP_BreakableComponent_*` family. It does not belong
in the breakable family under the port's explicit rule.

## 4. Decision

- **Final audited total = 1,563** for the breakable family. The audit's 1,897
  is retained as `audit_expected` with `audit_delta: -334` so the difference is
  visible rather than rounded away.
- **Do not widen the predicate** for self-destruct requirements or decals:
  light beams are a device family, and no in-tree evidence shows the 4 decals
  are damage breakables.
- **Secret switches (same issue, secondary):** the port count is **12**
  (`TATInteractableToggleSwitchComponent` 6 + `OSEInteractableToggleSwitchComponent`
  3 + `BP_Manor_SecretBookcaseDoor_AttachedSwitch_C` 3) against the audit's
  **floor of 9+**. A floor is satisfied by 12; there is no exact expectation to
  reconcile, so the count stays 12 with its explicit class rule.
- **Revisit at M4** (breakables implemented): recover the audit's predicate /
  source, or re-run it against the shared dumps. Then either widen the predicate
  with measured evidence, or accept the scope difference permanently and update
  `DEVICE_AUDIT_EXPECTED` / `devices.json` in the same producer change.
