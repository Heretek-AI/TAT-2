# RE validation — vocabulary normalization recount (FINAL, post-conversion)

Method: header-position verdict tokens only (ticket-start lines in `01_parsers.md`..`08_native_cpp_ghidra.md`); legacy→prescribed mapping per `INDEX.md` vocabulary section + closure files. FINAL STATE (this round): ALL 596 domain headers carry prescribed verdicts only — PARTIAL headers rewritten to primary prescribed verdict with `PARTIAL legs in _closure file` retained in the header line (39 tickets: 04×4, 05×15, 07×13, 08×7 incl. 08-28); retained 06 audit tags (12) converted in-domain (TECH_DEBT→INVENTED/MISSING, STALE_DOC/BAD_TEST→MISMATCH, SEPARATE→VERIFIED_EXACT, NOTE→STILL_UNVERIFIED). Prose mentions of legacy words in body text unchanged.

## Per-domain recount (header verdicts; ids = unique ticket headers)

| File | IDs (expected) | VERIFIED_EXACT | MISMATCH_CONFIRMED | INVENTED_IN_PORT | MISSING_IN_PORT | STILL_UNVERIFIED |
|---|---|---|---|---|---|---|
| 01_parsers.md | 39 (39) | 17 | 16 | 5 | 1 | 0 |
| 02_ui_hud.md | 109 (109) | 20 | 48 | 11 | 9 | 21 |
| 03_den.md | 56 (56) | 25 | 19 | 0 | 0 | 12 |
| 04_world_lighting.md | 79 (79) | 58 | 13 | 4 | 0 | 4 |
| 05_player_gadgets.md | 63 (63) | 9 | 26 | 14 | 10 | 4 |
| 06_ai_devices.md | 137 (137) | 35 | 40 | 24 | 17 | 21 |
| 07_interactables_loot.md | 83 (83) | 29 | 40 | 1 | 1 | 12 |
| 08_native_cpp_ghidra.md | 30 (30) | 16 | 1 | 0 | 0 | 12 |
| **Total** | **596** | **210** | **203** | **59** | **38** | **86** |

Check: 210+203+59+38+86 = 596 ✓ (PARTIAL 0, retained 0 in headers). Per-ticket terminal records for the 86 STILL_UNVERIFIED are in `_terminal_annex.md` + `_closure_*.md` (M_Sky terminal dual-route, native bodies anchorless, runtime/GPU legs). GAP tickets (125) and WEAK/UNMAPPED new tickets (24+27) are additional (see INDEX totals).
