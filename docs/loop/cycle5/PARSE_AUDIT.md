# CYCLE 5 — parse-correctness audit (coordinator, 2026-12-12)

Scope: all 39 `tools/parse_*.py` producers vs `extracted/` sources.
Method: `--check` where supported; full-run hash-drift where not; schema +
key-contract manifests; parser-coverage ledger. Tests/gates not used as proof.

## Results

| Class | Producers | Verdict |
|---|---|---|
| `--check` PASS (after regen of 4) | 31 with CLI | PASS (see below) |
| No `--check` CLI | parse_cloth_simulation, parse_collision, parse_curves, parse_input, parse_locres, parse_nav, parse_project_ini, parse_stealthball_array | run-clean; drift-tested (below) |
| Not in `make normalize` | parse_cloth_simulation, parse_niagara_events | **wiring gaps** |

### Initially-failing checks — all stale-output drift, fixed by regen

- `parse_class_assets`: `anim_maps.json missing` → regenerated; CHECK PASS.
- `parse_post_match_tips`: `post_match_tips.json missing` → regenerated; PASS.
- `parse_niagara_events`: output differed → regenerated; PASS
  (`systems=122 rows=21 bound_signal=9 unbound_signal=12 dropped_uncited=0`).
- `parse_gameplay`: `character_movement.json` differed → regenerated; PASS
  (7 files identical). Root cause: T01 VelocityFOV producer change not yet regenerated into HEAD output.

### NOCHECK producers — run + hash-drift

- `parse_cloth_simulation` (0 drift), `parse_nav` (0), `parse_project_ini` (0),
  `parse_stealthball_array` (0): reproducible.
- `parse_collision`, `parse_input`, `parse_locres`: drifted once mid-audit,
  then byte-identical to HEAD on re-runs (stable hashes ×2 verified).
  Cause: earlier `--check` batch had regenerated some outputs first;
  no nondeterminism found.
- `parse_curves`: **real improvement** — `C_Ranking_EscapeOrderBonus.json`
  regenerated from the copied Soruce dump: keys gain
  `InterpMode/TangentMode/TangentWeightMode/*Tangent*` (all linear/0.0) and
  the stale `STILL_UNVERIFIED (tags/tangents unprobed)` provenance is gone
  (producer downgrade landed in `4701d1a6`).

### Manifests

- `GENERATED_SCHEMAS FAILED` (2): `tat2.cloth_simulation/1` and
  `tat2.guard_combat/1` missing from `tools/generated_schemas.json`
  (Wave-2 producers T05/T02 never registered). **Fixed**: added to
  `required` + `allowed` from the outputs' own schema fields →
  `GENERATED_SCHEMAS PASS files=26 allowed=33`, `KEY_CONTRACTS PASS files=36 keys=366`.
- `CHECK_PARSER_COVERAGE: PASS producers=5 unclassified=1268 reviewed=1268 unreviewed=0`
  (ledger_only: parse_project_ini, unparsed_ue_systems). Only 3 producers emit
  coverage reports (`parse_curves`, `parse_devices`, `parse_materials`) —
  the other 36 emit none; coverage is ledger-asserted, not producer-proven.

### Wiring gaps (fix next)

1. `parse_cloth_simulation` and `parse_niagara_events` absent from
   `NORMALIZERS` — their outputs regenerate only by hand. Add both
   (niagara_events after parse_vfx; cloth anywhere after parse_tables).
2. 8 producers lack `--check`: add the standard producer-check harness
   (tmpdir regen + diff) so drift is gate-visible.
3. `extracted/census.json` still 12453/107 — regen after Exporter roots fix
   (T10-03); Soruce census proves 12560/12560 achievable.

## Tree state after audit

Only intentional diffs: regenerated ranking table (verified interp data),
`tools/generated_schemas.json` (2 registrations). All other generated files
byte-identical to HEAD after regen.
