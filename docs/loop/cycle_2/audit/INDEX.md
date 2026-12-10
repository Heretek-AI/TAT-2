# Cycle 2 Phase A — Audit INDEX (synthesized at HEAD `6ff4bff5`)

Read-only audit wave. 9 Depth-1 domain leads, Depth-2 leaf fan-out,
lead-verified at live `file:line`; Depth-0 spot-reverified worst finding
in 02/03/04/05/06/08/09 and the landed files' own anchors.
File census below is a row-token count (`grep -oE '\| P[0-3] '`), not a
severity adjudication — Phase B tickets are the unit of truth.

| Domain | File | P1 | P2 | P3 | Worst finding |
|---|---|---|---|---|---|
| 01_parsers | `01_parsers.md` | 70 | 177 | — | 01-01..01-13 parser fail-open cluster (`parse_materials.py`, `parse_quests.py`, `level_loader.gd` substring overrides) |
| 02_ui_hud | `02_ui_hud.md` | 5 | 33 | — | UIH-05 fabricated payout fallback `post_match_ui.gd:892` (Depth-0 verified) |
| 03_den | `03_den.md` | 8 | 43 | — | 03-C2-01 payout settle unreachable in prod `save_system.gd:1187-1195` (Depth-0 verified) |
| 04_world_lighting | `04_world_lighting.md` | 1 | 9 | 15 | 04-02 menu env re-override `main_menu.gd:486-494` (Depth-0 verified) |
| 05_player_gadgets | `05_player_gadgets.md` | 11 | 14 | 11 | 05-C2-01 fairy award-before-roll `pickpocket_fairy.gd:143` = CR457 #51 (Depth-0 verified) |
| 06_ai_devices | `06_ai_devices.md` | 3 | 13* | 11* | #49 dead break/dash/dodge hearing `guard_ai.gd:2425`; 06-18 `release_body_event` zero prod callers `reaction_roles.gd:318` (Depth-0 grep-verified) |
| 07_interactables_loot | `07_interactables_loot.md` | 5 | 16 | 37 | SD-01 raw UE `rel_scale` `swinging_door.gd:494,499-501`; #51 partially fixed (`loot_inventory.gd:257-262`) |
| 08_gates_ci | `08_gates_ci.md` | 1 | 8 | 1 | P1#1 `measured_on=21fba3a0` ≠ HEAD (Depth-0 verified); CR457 live 54/32/23/**16 unresolved-not-outdated**; triage 74 FIX-NOW/15 DESIGN-CALL claimed, 0 enumerated |
| 09_merge_validate | `09_merge_validate.md` | 5 | 8 | — | errscan `16` + generic completion regex live verbatim `e2e_errscan.sh:111,121` (Depth-0 verified); ratchet binds serial runner only (09-11) |

Totals (row census): **P0 0 · P1 ≈109 · P2 ≈321 · P3 ≈75**.
*06 header counts P2=13/P3=11 vs table-token 17/16 — Phase B recounts.

## Cross-cutting themes (Phase B/C entry points)

1. **Fail-open parsers / invented binds (01)** — Tier-2 cap unenforced for
   `reference-ranked`; substring material overrides; quests written before
   validation; missing-LOC silent blank copy. Settled "parsers fail closed"
   contract does not hold in these legs.
2. **Dead/unreachable Cycle-1 fixes (03, 06)** — payout settle bypassed by
   load-path early-return; `release_body_event` never called in prod;
   vacuous F06-37/F06-90 tests. Cycle-1 "fixed" claims need Phase-B
   re-derivation, not trust.
3. **CR457 open surface (05, 06, 07, 08)** — #49 guard hearing (BROKEN),
   #51 fairy roll (P1), #51 loot Major-slot (partial), #45 thread state
   UNVERIFIED; 16 unresolved-not-outdated threads total. Phase C:
   fix-or-rebut + resolveReviewThread with evidence.
4. **Gate integrity (08, 09)** — stale `measured_on`; errscan ceiling 16 +
   generic completion regex + `routed 373→347` unjustified; 2×
   `blocking:false`, Sonar token-skip, logless hosted ratchet;
   `evidence.dir=final/` vs `final-parallel/` trap. Floors restamped ONLY
   from the Phase-D full run at Cycle-2 HEAD.
5. **Adjudication-without-label (05, 06)** — dash-seat (05-C2-15) and
   #39-retention (06-03/04) carry CR/owner rationale but no `PORT_DECISION`
   literal at the pin. Phase B: RE-prove from UE or label.

## Permanent legs (recorded, not re-litigated)

StateTree tick body (#442 shadow default-off present `guard_ai.gd:5-12`),
anchorless natives, hearing-decay constants (pinned `guard_ai.gd:193-206`,
UE values UNVERIFIED), UE glyph winner text (04 verbatim record).

## UNVERIFIED carry-over to Phase B

- 01: leaves L1/L4/L6/L7/L9 (parse_tables, audio, statetree/nav, clues/loot,
  small parsers) no-return → ticket per producer.
- 02: leaf C items UNVERIFIED in file.
- All UE-value claims inside rows marked UNVERIFIED — NEEDS UE5 DUMP.

## Phase B seed

Every P1 row above + inventory PF15/Q38 (`09_merge_validate.md`
enumeration) + 01 UNVERIFIED leaves → atomic RE tickets in
`docs/re_validation/` with 5-verdict labels and exact UE citations.
Ghidra: shared `DoorProject.gpr`, ≤3 `-readOnly` queries routed via 08.
Runtime evidence: GDB descriptor-walks / `tools/re/st_dumper.py` only.
