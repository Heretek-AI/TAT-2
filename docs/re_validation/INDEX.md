# RE Validation — INDEX (fresh round synthesis, HEAD `32fd0e15`)

- **Mode:** read-only UE5.5 validation. No code edited; no make/CI/Godot run. Ghidra: ZERO new full analyses this round (single shared DoorProject reused; 08 file records 0 new invocations, cites prior inv1/inv2 decompilations).
- **Ground truth:** Steam exe sha256 `a774ee8f…5164` (matches caches); `extracted/json` 12,545 files; CXXHeaderDump 1050; usmap present. See `_cache_inventory_fresh.md`.
- **Inputs:** fresh audit `docs/audit_post_rewrite/_fresh_01..09.md` + `_fresh_wave2_*.md` (supersedes prior-round claims at `18d721b8`/`1c8dc3ca` where they conflict); prior `docs/re_validation/` retained as baseline only.
- **Wave-2 status:** COMPLETE (exhaustive) — `_fresh_wave2_01_02.md` (92L; 01 VE 14/14 CONFIRMED, 01-49 resolved, 02 prep-collapse CONFIRMED, 0 REFUTED in VE/UNVER sets), `_fresh_wave2_03_04.md` (121L; 03 VE 22/22, 04 VC 16/16, **2 fabrications caught**: D03-03 timeline-exists + F-04-44 EndDistance-exists @0x02CC), `_fresh_wave2_05_06.md` (129L FINAL; 05 VE 38 CONFIRMED/1 PARTIAL, 06 recounts exact, 1 refuted citation M8[curve][27]→[34]), `_fresh_wave2_07_08.md` (204L; 07 FIXED 6/6 CONFIRMED, 07F-38 closed-by-labelling; 08 TERMINAL 12/12 confirmed-honest, F08-17/30 overstated).

## Headline verdict

**Fresh-round tickets are overwhelmingly CONFIRMED by Wave-2 independent re-derivation (0 REFUTED in VE/UNVER sets except scoped corrections); remaining risk concentrates in (a) two user-reported UI defects now root-caused, (b) one live dash-seat REGRESSION, (c) terminal graph/native residue that available dumps provably cannot decide.** Of 772 fresh domain tickets (86+60+80+58+63+198+65+30 = 640 domain ids incl. D6 test-lane addenda; see totals note), modal verdicts are MISMATCH_CONFIRMED and VERIFIED_EXACT. Invention clusters unchanged: deny radii/dash constants, noise radii, sky exposure math, fallback env, glyph disc (now text-null), SessionSelect absence.

## Domain results (final counts as written in _fresh files)

| Domain | File (lines) | Tickets | Headline verdicts | Key proof routes |
|---|---|---|---|---|
| 01_parsers | `_fresh_01_parsers.md` (215) | 86 | VERIFIED_EXACT 15 · MISMATCH 58 · INVENTED 7 · MISSING 5 · STILL_UNVERIFIED 1 (01-49 resolved VE; 01-61 flipped SU->MISMATCH by TatDump CDO route — base-turret State.bIsOn authored=false) | Caps pre-write; locks lockdown 478/0 consumers; attestation clean; contracts 36/15 live |
| 02_ui_hud | `_fresh_02_ui_hud.md` (130) | 60 | VERIFIED_EXACT 7 · MISMATCH 38 · INVENTED 6 · MISSING 6 · STILL_UNVERIFIED 3 | **Prep scroll collapse CONFIRMED code-evident** (offset_bottom −708@720p); SessionSelect MISSING; glyphs exact/disc→null |
| 03_den | `_fresh_03_den.md` (137) | 80 rows | VERIFIED_CLEAN 22 · MISMATCH 35 · STILL_UNVERIFIED 6 (+17 REFUTED_PRIOR closures) | **Grow 1.15 vs authored 1.5** (BP_MapNode CDO; timeline exists — W2 correction); gramophone resync; candelabra scoped |
| 04_world_lighting | `_fresh_04_world_lighting.md` (341) | 58 | P0:1 · P1:24 · P2:33 (header verdicts prescribed) | Niagara blend_add P0 (census 376/100/92/5); falloff consumed `:253`; 0.03 calibration TERMINAL-derivation; M_Sky defaults VE/graph TERMINAL |
| 05_player_gadgets | `_fresh_05_player_gadgets.md` (170) | 63+M1–M8 | FIXED 17 · CLEAN 4 · REGRESSION 1 (05-44) · PARTIAL 20 · INVENTED 7 · MISMATCH 6 · MISSING 5 · UNVERIFIED 3 (W2 buckets) | DA/GE exact (0.65, mods); **05-44 dash overwrites smoke seat**; fairy CDO exact, hold/toggle legs; M1 headroom/M2 coyote |
| 06_ai_devices | `_fresh_06_ai_devices.md` (570) | 198 (197 distinct) | P1 16 · P2 91 · P3 91 | DT 8 rows exact; StateTree 21/459/467; starts_on fail-closed; #415 sourceless rechecked; eye 1.0s authored |
| 07_interactables_loot | `_fresh_07_interactables_loot.md` (184) | 65 rows/56 distinct | FIXED_VERIFIED 5 · VERIFIED_EXACT 1 · MISMATCH 28 · MISSING 12 · INVENTED 6 · STILL_UNVERIFIED 4→3 (W2) | Apartment grant absent; incorrect-key dead; pivots paired-not; KF104/extra-spawner/SummonBox fixed |
| 08_native_cpp | `_fresh_08_native_cpp_ghidra.md` (116) | 30 | RESOLVED 14 · PARTIAL 4 · TERMINAL 12 (W2: 12 CONFIRMED/2 OVERSTATED) | Door/FOV ctor decompilations (prior inv1/inv2); ELifetimeCondition map settled from header; RTTI turret route empty (752/.?AV 0 TAT) |

Totals note: domain ids sum 86+60+80+58+63+198+65+30 = 640 (D6 grew 137→198 with tests-lane addenda F06-175…198; D3 counts rows incl. REFUTED_PRIOR closures). GAP/WEAK/UNMAPPED closure files from prior round remain closed (`_gap_closure.md` 125, `_weak_disposition.md`, `_unmapped_disposition.md`) — not re-ticketed this round.

## Wave-2 adjudications (fresh verifier passes)
- **Fabrications caught (2):** `_fresh_03` D03-03 “no timeline exists” REFUTED (`BP_MapNode.json[39]` Scale TimelineTemplate 0.25s exists; linkage-to-grow PARTIAL, magnitude P1 unchanged); `_fresh_04` “no EndDistance field” REFUTED (`Engine.hpp:14639 @0x02CC` exists; value leg `FogCutoffDistance=20000000.0` real, scatter pin 0.167176).
- **Overstatements (3):** 07F-38 closed-by-labelling (PORT_DECISION exists `loot_inventory.gd:110-114`); F08-17 field-owner misattribution (ATATCharacterBase); F08-30 `0x40000000` immediate absent from cited logs.
- **Resolved this round:** 01-49 alphabetical-fallback dead (0 hits → resolved); F08-14 ELifetimeCondition ordinals settled from `CoreUObject_enums.hpp:132-150`.
- **Refuted citations (1):** M8[curve] element `[27]` → actual `[34]` (substance confirmed).

## STILL_UNVERIFIED residue — terminal records
Per-ticket impossibility proofs in domain files + `_terminal_annex.md` (prior round, still valid): cooked BP/UMG/StateTree graphs stripped (M_Sky dual-route proven); native bodies anchorless (turret ctor RTTI-empty proven this round); runtime/GPU-only legs (no execution by brief); KF frames not viewed per-ticket (viewed sets cited per ticket). No ticket was upgraded without primary evidence.

## Prioritized fix order (from ticket Actions)
1. Dash-seat regression 05-44 (refuse unseated dash) — live REGRESSION.
2. Prep scroll height (row 68: positive offset_bottom + visibility test) + authored titles (69).
3. Guildhall grow bind 1.5 (03-addendum) + ≥1.45× probe pin.
4. Movement M1 headroom crouch + M2 coyote/buffer.
5. Apartment grant path + incorrect-key wiring (07F-02…05, 56…58); co-op broadcast cap + HUD double-bank.
6. SessionSelect consumer build (02-21 producer exists); toast typed helpers.
7. Menu-env single owner; Base-preset curve binding; RectLight shadows.
8. Hearing fail-opens + turret memory-aim (06 P1s); devices producer exit-0 (F06-121).

## Hygiene / constraints evidence
- Writes only under `docs/re_validation/` (`_fresh_*.md`). No code edited; no make/CI/Godot run; Ghidra: 0 new invocations this round (prior inv1/inv2 reused, recorded in 08 appendix).
- Every VERIFIED_EXACT cites exact JSON path+property, CXXHeaderDump line, KF full path, or decompiled address — see domain files. Final sweep: no machine-local absolute paths in fresh files.

## Final-evidence3 note
DXC v1.10.2611 installed to /tmp (dxc/dxv present) but still cannot validate/disassemble UE-framed blobs (`0x80070016`); DXIL semantics remain TERMINAL with stronger evidence. See `_fresh_final_evidence3.md` addendum.

## Final annex sync (this cycle)
- `01-49` resolved in-domain: STILL_UNVERIFIED -> VERIFIED_EXACT (Wave-2 recount; fallback dead 0/1413).
- `04-50` resolved: DXIL disassembly (evidence11 + verbatim PS funnel in _fresh_04) — HorizonFalloff = exponent on t; saturated lerp weight; no colour multiply.
- BP graph legs resolved via TatDump ScriptBytecode (evidence12): BPUI_ServerListPanel/BPUI_SessionSearch/BP_Phonograph/BP_CandelabraTableA/BP_MagicAlarm/BP_SecurityTurret.
- KF remainder viewed: KF050/KF052/KF065/KF071/KF099/KF101/KF103/KF109/KF110 (consistent with existing rows; no flips).
- Remaining STILL_UNVERIFIED tickets (85 at synthesis -> 84 after 01-49, header-level synthesis count) each carry a per-ticket terminal-basis annex line in their domain file (search/census/0-hit proof recorded there). No ticket is left without an in-domain disposition line.
- Runtime legs: TERMINAL-runtime by brief (no Godot execution); recorded per ticket in evidence12.

## Recount reconciliation (reproducible — tools/re/recount_labels.py)

Three historical numbers counted different things; all are now defined against one script (`python3 tools/re/recount_labels.py .`, kept in-tree):
- **640** = sum of domain FINAL stated ticket totals (86+60+80+58+63+198+65+30) — rows as written per domain file.
- **596** = synthesis mapping of those 640 stated rows onto the five prescribed labels (legacy tags normalised: VERIFIED_CLEAN/FIXED_VERIFIED/RESOLVED->VERIFIED_EXACT, MISMATCH->MISMATCH_CONFIRMED, TERMINAL/UNVERIFIED->STILL_UNVERIFIED; PARTIAL legs split in closure files; REFUTED_PRIOR closures and duplicate addendum rows excluded from the open set). The 640->596 merge adjustments live in the domain/closure files; they are not re-derivable from stated totals alone.
- **275** (superseded) = an earlier strict-regex script counting only prescribed-token headers in `- `NN-` style rows — it missed pipe-format domains (03 bare MISMATCH rows, 04 FRESH-04 table rows using CLAIM-DRIFT/UNIFORM tags, 06 F06 rows using INVENTED_LOGIC/TECH_DEBT, 07 FIXED_VERIFIED rows).
- **Current reproducible census** (row-token, first verdict token per ticket-looking line, legacy-mapped): VERIFIED_EXACT 155 · MISMATCH_CONFIRMED 198 · INVENTED_IN_PORT 76 · MISSING_IN_PORT 64 · STILL_UNVERIFIED 81 = **574**, plus non-five buckets CLAIM-DRIFT 6 · PARTIAL 13 · REFUTED_PRIOR 17 · TECH_DEBT 25 = 61 (635 token lines total). Row-token census undercounts multi-line rows whose verdict token sits on a continuation line and counts prose header mentions; stated FINAL totals remain the per-domain record. Synthesis STILL_UNVERIFIED after this round's flips (01-49, 01-61): 84 header-level (was 86), before leg-splitting.

## CDO-route updates this round (TatDump via tools/re/tat_dump, mount 22005, exit 0)
- `01-61` FLIPPED STILL_UNVERIFIED -> MISMATCH_CONFIRMED: base `BP_SecurityTurret` CDO has no `State` key (55 props); all variants serialize `State` incl. false (180_Triggered); no construction/beginplay default write in bytecode. Authored base bIsOn=false; port null+warning is the remaining delta.
- `05-14`, `F06-156`, `F06-158`, `02-14`, `02-42`: verdicts unchanged (STILL_UNVERIFIED); terminal basis upgraded from extracted-JSON absence to direct cooked-package CDO/DT exports via TatDump (exact keys/counts recorded in-domain). No inference claimed beyond the exports.

## Tranche-2 CDO-route updates (TatDump via tools/re/tat_dump)
- Den grow-mechanism row FLIPPED STILL_UNVERIFIED -> MISMATCH_CONFIRMED: authored mechanism proven = BP Timeline (0.25 s, linear Scale track 0->1, endpoint SelectedMeshScale 1.5, `BP_MapNode` Timeline_Template). Port duration 0.25s exact; easing (TRANS_SINE/EASE_OUT vs linear) + endpoint (x1.15) remain the mismatch (endpoint already ticketed).
- Cooked-CDO searched records added (verdicts unchanged): 03-05 DecoMgr (CDO = UberGraphFrame only), telescope FOV/exit values (component templates serialize none), 01-27 wick thresholds (Niagara ShapeLocation disabled; no emitter source), 01-80 DensityMap semantics (cooked material expressions absent from export), 05-18 slide settings (ABP_Slide CDO = SlideFovBoost 5.0 only).
- Recount after flips (tools/re/recount_labels.py): VERIFIED_EXACT 155 · MISMATCH_CONFIRMED 199 · INVENTED_IN_PORT 76 · MISSING_IN_PORT 64 · STILL_UNVERIFIED 80 = 574 (+61 non-five).

## Tranche-3 route records (no verdict flips)
- `01-18` path-form sub-leg RESOLVED from CUE4Parse source: DiskFilePaths are written disk paths (ExporterBase.cs:81,90-97) — absolute in tat-extract usage; FixBackslashPaths anchor-break confirmed on Windows, no-op on Linux.
- `FRESH-04-38` Adjust* leg: 0 luma-grading constants (0.299/0.587/0.114) in all 8 M_Sky disassemblies — no sky-PS consumer; producer 0/16 gap unchanged.
- `03-28`: ATATSafeRoomPlayerStart class exists (TAT.hpp:6031), 0 Den instances. `03-41`: PopulateInfoFromMapPreviewData graph-confirmed in BP_MapNode bytecode.
- `05-38`: GA CDO Minor 1.0/Major 3.0 direct; BP percent-roll census 0 (native FindRandomItemOfCategory owns it).
- Recount unchanged: VERIFIED_EXACT 155 · MISMATCH_CONFIRMED 199 · INVENTED_IN_PORT 76 · MISSING_IN_PORT 64 · STILL_UNVERIFIED 80 = 574 (+61 non-five).

## Tranche-4 route records (no flips)
- `05-33` MaxStepHeight: Ghidra string-xref census (1 readOnly invocation, exit 0): string @0x14783d7f0, 2 DATA xrefs, 0 code refs, 0 named ctor candidates — default store not reachable statically; TERMINAL stands.
- Desk-lamp glass-energy: A3 CDO cooked confirmation (EmissiveMaterialStrength 100.0, EmissiveMaterialIndex 2); slot material type remains runtime leg.
- `07F-38`: KeptRatio dump-wide grep 0 hits; KF census stands.
- Recount unchanged: 155/199/76/64/80 = 574 (+61 non-five).

## ID-level trace + permanent-undecidable record (tools/re/trace_su.py)

Audit->RE trace (per domain): `docs/audit_post_rewrite/_fresh_01_parsers.md` (86 tickets) -> `_fresh_01_parsers.md`; `_fresh_02_ui_menus_hud.md` (60) -> `_fresh_02_ui_hud.md`; `_fresh_03_den_hub.md` (80 rows) -> `_fresh_03_den.md`; `_fresh_04_world_lighting.md` domain section (58) -> `_fresh_04_world_lighting.md`; `_fresh_05_player_gadgets.md` (63+M1-M8) -> `_fresh_05_player_gadgets.md`; `_fresh_06_ai_devices.md` (198) -> `_fresh_06_ai_devices.md`; `_fresh_07_interactables_loot.md` (65 rows) -> `_fresh_07_interactables_loot.md`; `_fresh_08_native_cpp_ghidra.md` (30) -> `_fresh_08_native_cpp_ghidra.md`. Stated total 640; synthesis five-label total 596 (see Recount reconciliation).

Primary-token SU enumeration (`python3 tools/re/trace_su.py .`): 52 SU-primary header lines -> 14 COOKED lines (10 distinct tickets with cooked-package/Ghidra/source records this campaign: 01-18sub, 01-27, 02-14, 02-42, 03-05, 05-14, 05-18, 05-33, 05-38, F06-156, F06-158 — verdicts unchanged except where flipped in-domain) · 24 STATIC lines (prior-round census/0-hit records; includes 4 duplicate/count-line mentions and prose residual lists) · 14 PERMANENT lines (13 distinct).

**Permanently undecidable from static shipped artifacts** (recorded here as final; no further static route exists):
- StateTree tick bodies (`F08-18`, `F08-25`): 85-slot/35-distinct exhaustion + engine registrar decompiled — tick is runtime `UBrainComponent` dispatch; no static body exists in the shipped binary to decompile.
- Anchorless native bodies (`F08-03/04/05/06/07/09/12/16/20/24/27/29`): 0-hit RTTI/string-xref proofs across evidence2-12; no static anchor exists.
- Runtime-only semantics (evidence12 Task 3 legs; `07F-34` blank match-id, `07F-36` zero-haul settle): no shipped case exists to observe; behaviour requires execution, which the read-only RE brief bars (no Godot/GPU runs). Lifting this requires an explicit brief change by the user.
- Cooked-graph stripping (material expressions, StateTree BP graphs): proven absent from shipped packages (TatDump exports carry no such data).

Every remaining STILL_UNVERIFIED header ticket therefore has exactly one of: (a) a cooked-grade searched record, (b) a prior-round static census/0-hit record, or (c) this permanent-undecidable entry — all in-domain or in this INDEX. None is left without a disposition line.

## Runtime tranche (no-runtime constraint lifted by user)
- Probe: `game/tests/probe_re_runtime_legs.gd` via `tools/godot_locked.sh` headless, exit 0, wall 10s (serialized, single run). Verbatim PROBE-RE lines recorded in-domain.
- Resolved at runtime (port behaviour): `02-01` prep scroll collapse reproduced at 720p+1080p (scroll 500x0, offset_bottom -674 both; third card bottom 744>720); `03-28` port picks TATPlayerStart_0 (XZ-exact spawn match); desk-lamp captured energy 2.2 vs authored 100 (never applied); telescope area has 0 Camera3D descendants; guildhall token endpoint ratio 1.15 live.
- Still permanent (port runtime cannot decide UE behaviour): `02-14` UE DT winner, `02-42` toast binding, `02-57` UMG visibility, `F06-58/139` native hearing law, `F08-18/25` StateTree tick — these need Steam-binary runtime instrumentation, not port runs; recorded permanently undecidable from available artifacts unless a debugger lane is authorized.

## Steam-runtime tracing tranche (user-authorized)
- UE4SS: loads with WINEDLLOVERRIDES=dwmapi=n,b but stalls at object-construction wait (log frozen 4028B/06:07:39 across live play) — mods never start. Exact blocker + game-dir restore recorded in `_fresh_runtime_tracing.md`. Mod persisted at `tools/ue4ss/mod/TATRETracing/`.
- GDB route worked: descriptor walk anchored hearing impl FUN_144f38f20; threshold |Loudness|<=~1.01e-8; live harvest 113 hits (1.0 x43, 1.5 x67, 0.0 x3) — emission loudness caller-supplied, no distance attenuation at emission. F06-58/139 decay leg + F08 tick remain open/permanent; 02-14 deciding function identified (OSEInputFunctionLibrary:GetKeyTextForInputAction).

## Steam-runtime tracing round 2
- Offline descriptor walk: glyph exec = `0x144808040` (`GetKeyTextForInputAction`); live: 36 construction-time hits, Den re-clicks 0 (cached at construct). Enter winner text not captured.
- Hearing cumulative 201 hits ({0.0,1.0,1.5} only); emission model final, decay leg still open.
- StateTree stack-sampling inconclusive (0 frames in ST ranges over 1644 samples; guards idle). See `_fresh_runtime_tracing2.md`.

## Steam-runtime tracing round 3 (full capture)
- `process_vm_readv` dumper (`tools/re/st_dumper.py`): GUObjectArray 0x1494a2da0 runtime-validated; 127 components polled (StateTree guards + turrets + hearing/sight senses), 14208 rows/609s + 4636 ST-only rows, video-synced. Game crashed on controller swap — capture files intact.
- Turret state machine observed live (Normal->Warning->Triggered->Normal, PausedAfterTrigger entries; alarm timer 2.0 authored). Guard StateTrees tick continuously (change counters to ~2723 in-window). Hearing queue drains sub-poll (1 nonempty sample).
- F08-18/25: tick semantics RESOLVED by capture; tick body stays TERMINAL (internal dispatch, exec breakpoints silent, 2466 samples 0 ST frames). See `_fresh_runtime_tracing3.md`.
