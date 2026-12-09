# RE validation — vocabulary normalization recount (Depth-0, scripted)

Method: header-position verdict tokens only (ticket-start lines in `01_parsers.md`..`08_native_cpp_ghidra.md`); legacy→prescribed mapping per `INDEX.md` vocabulary section + exhaustive-W2 mapping tables. PARTIAL retained as declared non-prescribed class (39 tickets, split legs in-file). Retained non-prescribed audit tags in 06 (TECH_DEBT 6, STALE_DOC 2, BAD_TEST_OR_GATE 2, SEPARATE_NOT_424 1, NOTE 1 = 12) are audit-process classes with no UE5-verdict equivalent — preserved verbatim, counted separately. All other legacy tokens (CONFIRMED/CLEAN, REFUTED, BROKEN, WRONG-VALUE, INVENTED*, DEAD/STUB, PASS/FAIL, VERIFIED, UNVERIFIED*, PORT_DECISION, HAND-PORT, NO_SUCH_FIELD, DEFECT, CENSUS, STALE-*, DOC-DRIFT, CORRECTED, PARSER_DEFECT) normalized in header position this round; prose mentions unchanged.

## Per-domain recount (header verdicts; ids = unique ticket headers)

| File | IDs (expected) | VERIFIED_EXACT | MISMATCH_CONFIRMED | INVENTED_IN_PORT | MISSING_IN_PORT | STILL_UNVERIFIED | PARTIAL | Retained |
|---|---|---|---|---|---|---|---|---|
| 01_parsers.md | 39 (39) | 17 | 16 | 5 | 1 | 0 | 0 | 0 |
| 02_ui_hud.md | 109 (109) | 20 | 48 | 11 | 9 | 21 | 0 | 0 |
| 03_den.md | 56 (56) | 25 | 19 | 0 | 0 | 12 | 0 | 0 |
| 04_world_lighting.md | 79 (79) | 58 | 9 | 4 | 0 | 4 | 4 | 0 |
| 05_player_gadgets.md | 63 (63) | 5 | 17 | 13 | 10 | 3 | 15 | 0 |
| 06_ai_devices.md | 137 (137) | 34 | 37 | 19 | 15 | 20 | 0 | 12 |
| 07_interactables_loot.md | 83 (83) | 20 | 38 | 0 | 0 | 12 | 13 | 0 |
| 08_native_cpp_ghidra.md | 30 (30) | 14 | 1 | 0 | 0 | 8 | 7 | 0 |
| **Total** | **596** | **193** | **185** | **52** | **35** | **80** | **39** | **12** |

Check: 193+185+52+35+80 = 545 prescribed; +39 PARTIAL +12 retained = 596 ids ✓. GAP tickets (125, in `_gap_closure.md`) and WEAK/UNMAPPED new tickets (24+27) are additional to the 596 domain ids (see INDEX totals note). 03's single PARTIAL line is a prose mention (header recount 0 PARTIAL — the 03-40 split counted under its primary MISMATCH leg).
