# RE terminal annex — every remaining STILL_UNVERIFIED / PARTIAL / retained ticket (Depth-0)

Rule applied this round: a ticket leaves STILL_UNVERIFIED only via (a) primary UE5 evidence (JSON CDO/DT property, CXXHeaderDump line, KF pixel view, decompiled function), or (b) TERMINAL record: exhaustive searches enumerated + why available dumps cannot decide it. PARTIAL tickets were split into prescribed legs by closure files (`_closure_02_03.md`, `_closure_04_05.md`, `_closure_06_07.md`, `_closure_08.md`); domain-file PARTIAL tokens remain as split-headings with legs in closure files (conversion stated, not silently renamed). Retained 06 audit tags converted in `_closure_06_07.md` (TECH_DEBT→INVENTED×4+MISSING×2, STALE_DOC→MISMATCH×2, BAD_TEST→MISMATCH×2 with retention-condition failure stated, SEPARATE_NOT_424→VERIFIED_EXACT-separation, NOTE 06-125 retained as inventory note).

## Resolved this round (primary evidence)
- **KF pixels viewed (Depth-0):** KF008 map-table+X TURN OFF (filename mismatch CONFIRMED), KF011 ledger no-wisp, KF016 telescope far-left (no prompt legible), KF024 wardrobe LB/RB/BACK B, KF028 VIDEO-not-pause (filename mismatch CONFIRMED) — see `_closure_02_03.md` (02-18/51/67/75, 03-22/25 legs).
- **Native decompilation (08):** 18 calls/17 distinct functions (door ctor `0x14502e060`, pos→angle `0x1450414e0`, FOV ctor `0x14478d060` incl. native VelocityMin 200 vs CDO 350, DOREPLIFETIME slot-64 chains, PressurePlate_Old + OSESyncedToggle registration/ctors) — `_closure_08.md` (lead inv1/inv2 + Depth-0 consolidation; 08-27 CLOSED empty-ctor, 08-22→PARTIAL, 08-23→TERMINAL legs).
- **M_Sky (04-50):** retoc legacy extract executed (1473B/8074B, `MaterialExpression`=0, ShaderMap=type-strings only @917/955) + TatDump retry (8628B identical) → defaults VERIFIED_EXACT (JSON), graph TERMINAL (cooked stripping proven at binary level).
- **04/05 legs:** `_closure_04_05.md` (418L incl. Leaf-A/B addenda): 33 leg rows + Leaf-A 33 legs; 05-14 census corrected (GE-only n=59/55/16; doc n=22 struck), 05-18 native struct found (`OSECore.hpp` FOSESlidingSettings, serialized values 0), 05-33 sole hit NPC 60.0.
- **06/07 legs:** `_closure_06_07.md` (100L): 06 RESOLVED-single 14/SPLIT 10/TERMINAL-only 7/NOTE 1; 07 SPLIT 24/TERMINAL-only 1 (07-04).

## Terminal STILL_UNVERIFIED (80 domain tickets + legs) — impossibility basis per class
| Class | Tickets (examples) | Why undecidable from available dumps |
|---|---|---|
| Cooked BP/UMG graphs stripped | 02-06, 02-21(prod-leg), 02-95, 03-32(CXX-route leg), 04-50 graph, 06 StateTree semantics legs | JSON dumps carry CDO/DT values + CachedExpressionData only; node graphs absent (proven for M_Sky; same cook-stripping for UMG/StateTree graphs) |
| Runtime-only behaviour | 02-35 SubViewport, 04-61 quad facing (needs GPU capture), 06 hearing decay legs | No Godot/GPU execution by brief; settled only by live capture |
| Native bodies unanchored | 08-14/15/16/17/18/20-math/22-values/23-values/25 bodies | Stripped binary: registration DATA xrefs only where anchored; turret ctor + tick bodies have no string anchor (0-hit xrefs proven) |
| Missing dumps (den fixtures) | 03-05/13/14/22/25/27/28/29/42/45 legs | Fixture BP dumps absent from CXX (1050 grepped) and JSON CDO incomplete for manager/spawn semantics; KF views taken where frames exist |
| Historical/unreproducible counts | 02-101 HEAD census | Method-stated recount not reproduced; WT figure governs |

## PARTIAL → prescribed legs (39 tickets)
Split in closure files: 04 (4 tickets/13 legs), 05 (15 tickets, legs graded in `_closure_04_05.md` + Leaf-05 addendum), 07 (13 tickets, all split in `_closure_06_07.md`), 08 (7 tickets: 08-09/10 resolved via ctor, 08-15/16/17 terminal, 08-20 ctor-verified/math-terminal, 08-26 unchanged). No PARTIAL ticket remains without a leg-level prescribed disposition in a closure file.

## Final prescribed recount (domain headers, unchanged by closure annexes)
VERIFIED_EXACT 193 · MISMATCH_CONFIRMED 185 · INVENTED_IN_PORT 52 · MISSING_IN_PORT 35 · STILL_UNVERIFIED 80 · PARTIAL 39 (legs above) · retained audit tags 12 (converted in `_closure_06_07.md`) = 596. Closure resolutions/terminals are additive evidence records in `_closure_*.md`, not header rewrites.
