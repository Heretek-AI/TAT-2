# Cycle 2 Phase B — RE & Prove INDEX (tickets at HEAD `06bd3526`, code-identical through audit freeze)

9 domain leads, Depth-2 leaf fan-out, lead-verified at live `file:line`.
Ticket counts are lead-reported; label census below is a raw token grep
(includes header mentions) — the per-domain histograms in each file are
the unit of truth. Recount tooling (`tools/re/recount_labels.py`) tracks
the legacy `_fresh_*` corpus; Cycle-2 tickets are counted here.

| Domain | File | Tickets | VE | MC | INV | MISS | SU | Headline verdicts |
|---|---|---|---|---|---|---|---|---|
| 01_parsers | `cycle2_01_parsers.md` | 250 | 6 | 181 | 30 | 20 | 13 | Fail-open parser cluster confirmed; substring albedo/wallpaper swaps INVENTED; StateTree writer vs shadow PORT_DECISION conflict (C2-01-135) |
| 02_ui_hud | `cycle2_02_ui_hud.md` | 64 | 18 | 22 | 14 | 3 | 7 | UIH-05/06 payout/XP fallback INVENTED (UE contract exact); UIH-02 already fixed `f1bf0589` |
| 03_den | `cycle2_03_den.md` | 51 | 0 | 31* | 11* | — | 9* | Payout outbox is port invention (UE: 0 pending/bank symbols); settle unreachable on load path MISMATCH |
| 04_world_lighting | `cycle2_04_world_lighting.md` | 33 | 17 | 8 | 4 | 0 | 4+2 | Menu fog override MISMATCH (authored 0.02 vs invented 0.5 sky-affect); DXIL funnel VE |
| 05_player_gadgets | `cycle2_05_player_gadgets.md` | 38 | — | — | — | — | — | Fairy roll MISMATCH (tat_dump bytecode proves roll-gates-transfer); dash-seat INVENTED, label-fix; Ghidra G1/G2 queued |
| 06_ai_devices | `cycle2_06_ai_devices.md` | 22 | 3 | 13 | 1 | 3 | 2 | #49 hearing data-proven (BreakObject 25m Heavy, Phonograph 20m Light); `release_body_event` zero prod callers |
| 07_interactables_loot | `cycle2_07_interactables_loot.md` | 59 | 19 | 16 | 12 | 7 | 5 | SD-01 MISMATCH (shipped effect ≈0, contract fix = consume `rel_scale_v`); L51 UE semantics VE, port wiring MISMATCH×3 |
| 08_gates_ci | `cycle2_08_gates_ci.md` | 12 | — | — | — | — | — | measured_on stale; errscan 16/regex revert rows; CR457 54/16 live ledger; Ghidra 0/3 (project path missing, `ghidraRun` present — Lane D owns lookup) |
| 09_merge_validate | `cycle2_09_merge_validate.md` | 59 | 7+ | 29+ | 12+ | 1+ | 4+ | Inventory: PF-now YES=12, 7 rows already fixed live; pin ledger all MISMATCH/STILL_UNVERIFIED |

*03 histogram split P1/P2 in file (P1: 6 MC + 2 INV; P2: 25 MC/9 INV/9 SU,
VE 0 cycle-wide for den payout/spawn cluster).

## Combined Phase-C actionable surface

- **CR457 fix-or-rebut (16 unresolved threads):** #49 guard hearing
  (C2-06-1/2, UE rows proven), #51 fairy roll (C2-05-01, bytecode-proven),
  #51 loot Major-slot (C2-07 L51, data-proven), #45 (code-side settled,
  thread NEEDS-THREAD-ID per C2-08), infra Majors (02/08/09 pin rows).
- **Payout cluster (one fix wave):** 03 settle-on-load reachability +
  02 remove fabricated `_score` fallback; regression test must exercise
  the LOAD path, not the API directly.
- **Parser fail-closed wave (01):** caps enforcement incl.
  `reference-ranked`, validate-before-write for quests, LOC fail-closed,
  substring overrides deleted/bound-authored, malformed-State consumer.
- **Gate integrity (08/09):** errscan ceiling 16→8 decision + completion
  regex revert-or-justify, `routed` floor justification or restore,
  ratchet binds parallel runner (09-11).
- **Label fixes:** dash-seat + #39-retention `PORT_DECISION` literals at
  pins (05-C2-15, 06-03/04) — docs-only, immediate.
- **Ghidra queue (budget 3, used 0):** G1 quest-capacity native (07),
  G2 fairy/stash percent semantics (05), G3 dash-seat (05) — needs
  `DoorProject.gpr` located (Lane D) before any query runs.

## Permanent legs (unchanged, recorded)

StateTree tick body, anchorless natives, hearing-decay UE constants,
UE glyph winner — all STILL_UNVERIFIED with exact census questions;
fresh offline TatDump exports (Lane A) now cover DT/ST/BP/CDO surface
without any launch.

## Side lane (independent, owner-directed)

Unattended Steam-build dumping: Lane A **WORKS fully offline**
(TatDump headless, 7/7 STILL_UNVERIFIED assets, byte-identical corpus).
Lanes B/C/D relaunched with launch permission + automatic-control-only
constraint; reports in `docs/loop/offline_dump/`.
