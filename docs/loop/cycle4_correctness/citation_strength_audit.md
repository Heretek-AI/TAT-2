# Cycle-4 Correctness Lane C — Citation Strength Audit (read-only)

- HEAD audited: `326a23dc`. Corpus: `docs/re_validation/cycle2_01..09_*.md` (588
  tickets per `cycle2_INDEX.md`; 580 primary rows + split legs) +
  `cycle3_hud_payout.md`, `cycle3_fairy_civilian.md`, `cycle3_guards_sky.md`,
  `cycle3_gates_inventory.md`. No Godot run, no code edits. Ground truth re-read
  live: `tools/ue4ss/output/CXXHeaderDump/*.hpp`, `extracted/json/**`,
  `game/data/generated/**`, `game/src/**` (all gitignored dumps confirmed present).
- Prior art graded here for the first time: Hunt D proved citations **exist**
  (`docs/loop/cycle_3/hunt/laneD_binary_graphs.md:227-232`: 0 refutations /
  15 P1 numeric groups in cycle2_02/03/05/06/07). It never graded **strength**.
  This audit does. Label semantics have no dictionary definition anywhere
  (`docs/loop/MASTER_PROMPT.md:24` prescribes the 5 labels only);
  `docs/re_validation/INDEX.md:48` claims every VERIFIED_EXACT cites an exact
  dump path — §2 shows that is not uniformly true.

## 1. Grade definitions

| Grade | Meaning | Proves |
|---|---|---|
| BYTECODE | TatDump BP bytecode / DXIL actually decoded (stmt list, PS entry) | behaviour + values |
| LIVE_READ | value read from running UE process | behaviour + values |
| DATA_ROW | DT/DA/CDO/JSON row value read from extracted dump | value (not behaviour) |
| HEADER_DECL | CXXHeaderDump declaration/offset only | existence/layout, **not** value or behaviour |
| PORT_INTERNAL | Godot code/grep/git alone, UE leg `n/a` or searched-absence | port defect only, no UE parity |
| INFERRED | doubling/analogy/default/zero-default assumption | nothing about UE |
| UNVERIFIED_LEG | ticket itself flags a leg `STILL_UNVERIFIED—NEEDS UE5 DUMP` | UE leg expressly undecided |
| OPAQUE | no classifiable citation in ticket window | unauditable as written |

Grading rule: strongest citation **within the ticket window** (ticket line +
6 following lines, because `cycle2_02` wraps proofs onto continuation lines).
A ticket carrying both a strong leg and a `STILL_UNVERIFIED` leg is graded by
its strongest *cited* leg but flagged in §4 — the label overstates it.

## 2. Machine distribution (452 ticket-lines: 88 VE + 364 MC)

Method: ticket-start lines (`C2-*`/`C3-*`) with a VE/MC token; window-7
classification. Single-line grading (no window) understates the same corpus
as VE={BYTECODE 5, DATA_ROW 34, HEADER 3, INFERRED 1, OPAQUE 43} — the
continuation-window count below is the fairer one and still damning.

| Grade | VERIFIED_EXACT | MISMATCH_CONFIRMED | VE share |
|---|---|---|---|
| LIVE_READ | **0** | **0** | 0% |
| BYTECODE | 13 | 55 | 15% |
| DATA_ROW | 67 | 289 | 76% |
| HEADER_DECL (only) | 1 | 4 | 1% |
| PORT_INTERNAL (only) | 4 | 7 | 5% |
| INFERRED (only) | 0 | 3 | 0% |
| UNVERIFIED_LEG (primary) | 1 | 1 | 1% |
| OPAQUE | 2 | 5 | 2% |
| **Total** | **88** | **364** | |

Cross-checks against authored histograms (leaf recount): cycle2 VE=82
(01:6, 02:18, 03:0, 04:17, 05:1-sub, 06:3, 07:19, 08:10, 09:8); MC=321.
Cycle3 adds VE≈4 legs (gates_inventory C3-6/9/13 reconciled at its `:98`,
guards_sky C3-7 no-multiply leg) and MC=42 ticket-lines (25 primary + sub-rows).
The 452-line machine total exceeds authored primaries because split-leg rows
(05-39a/b/c, 09 hygiene rows, C3-17a–l) carry multiple verdict tokens.

Headline findings:

1. **LIVE_READ = 0 everywhere.** The string and any running-UE claim appear in
   zero cycle2/cycle3 tickets; every "live" is a HEAD re-read, a generated-JSON
   census, or a shell rerun (cycle3 leaf: hud_payout `:4`, fairy `:6`,
   guards_sky `:52`, gates `:102` all disclaim runtime). This grade is
   **unpopulated by construction** — no ticket in the corpus can claim it.
2. **BYTECODE is rare and concentrated:** 12 `bytecode` + 8 `TatDump` lines in
   all of cycle2 (leaf grep). Real decoded proofs live in cycle2_05 fairy
   (`:11,:13`), cycle3_hud_payout C3-04 (`:29`, 23 stmts `[0]–[20]`), and the
   DXIL sky tickets (cycle2_04 `:24,:28`; cycle2_09 `:51-55`). Everything else
   citing "stmts" re-cites those receipts.
3. **DATA_ROW dominates but is weaker than it looks:** a `.json` mention
   includes generated-output censuses (`game/data/generated/**` is producer
   output, not ground truth) and "0 hits across N JSONs" negative censuses.
   Value-proven ≠ behaviour-proven; most MC verdicts only need the value.

### Weakest-grade hotspots by domain

| File | VE weakest leg | MC weakest leg | Note |
|---|---|---|---|
| cycle2_01_parsers | DATA_ROW ×6 (all generated censuses) | clean-leg/header legs | 181 MC, but bulk are port-internal latent defects (`Code-lineage in-file`) honestly labelled |
| cycle2_02_ui_hud | OPAQUE ×2 (C2-02-41/54), HEADER ×1 | OPAQUE ×4 + SU-leg ×1 | multi-line tickets; proofs often on continuation lines |
| cycle2_03_den | — (0 VE, correctly) | HEADER ×3 | `:90`: no VE because every claim is internal/invented/unprovable — the honest file |
| cycle2_04_world_lighting | PORT_INTERNAL/doc-only legs (C2-04-8 `:38`, C2-04-15 `:52`, C2-04-30 `:82`) | — | DXIL legs are the corpus's strongest VE |
| cycle2_05_player_gadgets | negative census (39a `:45`) | header-signature leg (17 `:25`) | fairy bytecode MCs are genuinely strong |
| cycle2_06_ai_devices | circular cite (12 `:37`, see §3) | — | C2-06-22 decay is a true DATA_ROW VE |
| cycle2_07_interactables_loot | PORT_INTERNAL ×8 (`n/a internal`) | — | "VERIFIED_EXACT (claim verified: …)" = audit claim confirmed, not UE parity |
| cycle2_08_gates_ci | PORT_INTERNAL (08-12 `:46`) | — | VE = gate-contract exactness, zero UE citations by design (`:15`) |
| cycle2_09_merge_validate | HEADER ×1 (09-25 `:56`) | carried receipts | PF rows rest on evidence11/12 citations |
| cycle3_guards_sky | — | HEADER-only UE legs (C3-1/2 `:9,:11`, C3-10 `:27`) | leaf-ranked #1–2 overreach (§3) |
| cycle3_gates_inventory | carried receipts C3-9…16 (`:45-52`) | INFERRED ×3 (jam doubling `:17`) | honest counterpoint C3-17f `:65` |
| cycle3_hud_payout | — | UNVERIFIED legs inside MC (C3-02/03 `:15,:16`) | bytecode predicate C3-04 is the corpus's best ticket |
| cycle3_fairy_civilian | — | correctly downgraded SU (C3-3 `:13`) | header signature `TAT.hpp:10829` not overclaimed |

## 3. Hand-verification (≥30 claims at live file:line)

10 per weakest class. Verdicts: **SUPPORTED** (citation contains the claimed
value/behaviour), **WEAK** (citation exists but proves less than the label),
**REFUTED-CITATION** (cited line does not contain the claimed thing — value
must be re-derived or the ticket downgraded).

### Class H — HEADER_DECL-only (10)

| # | Ticket (file:line) | Claim | Live check | Verdict |
|---|---|---|---|---|
| H1 | C2-01-139 (`cycle2_01_parsers.md:147`) MC | FKBoxElem X/Y/Z half-vs-full contradiction | `Engine.hpp:3924-3932` declares `float X/Y/Z` with **no half/full semantics stated**; the half/full dispute is producer-comment vs consumer-comment (`parse_collision.py:361-365` vs `authored_collision.gd:16-20` re-a1 measurement). Header proves field existence only. | **WEAK** — MC stands on port-internal contradiction + re-a1 measurement, not on the header. Relabel `MC-PORT`. |
| H2 | C2-01-142 (`:150`) MC | CollisionEnabled emitted, ignored in decode | `Engine.hpp:3954` `CollisionEnabled // 0x0019` on FKShapeElem — exact. Field existence + live census 8601/8601 carry it. Behaviour claim (decode ignores it) is code-read. | SUPPORTED (existence) / behaviour is port-read. |
| H3 | C2-01-184 (`:192`) MC | missing link-method → Absolute default | `Engine_enums.hpp:230-236` `EAnimLinkMethod{Absolute=0,Relative=1,Proportional=2}` exact. Defaulting behaviour is producer code; latent (3594/3594 Absolute). | SUPPORTED as latent port defect; header proves enum only. |
| H4 | C2-01-196 (`:204`) MC | `loop_duration` hardcoded null vs authored distribution | `Niagara.hpp:1653` `LoopDuration FNiagaraDistributionRangeFloat // 0x0008` exact (also `:702`). Header proves type is a distribution, not a scalar — that is all the ticket claims. | SUPPORTED. |
| H5 | C2-01-153 (`:161`) **VE** | nav area-63 pin + ST-off clean legs | Cited `NavigationSystem.hpp:164,228,386` = `NavDataConfig` field, `ARecastNavMesh` class, `UNavArea_Default` class — **none states area id 63**. The 63 pin (`parse_nav.py:168-172`) is a producer self-check. | **REFUTED-CITATION (as UE proof)** — header lines do not contain the claimed pin semantics. Downgrade VE → `VE-PORT` (its Godot legs may still hold). |
| H6 | C2-04-7 (`cycle2_04_world_lighting.md:36`) **VE** | veil dead plumbing; "no UE veil scalar in `Engine.hpp:14622-14652`" | Godot leg exact live: `weather_visuals.gd:143,149,155` = `SKY_VEIL_AMOUNT:=0.0`, `MIDNIGHT_CLEAR_SKY_HAZE_AMOUNT:=0.0`, `OVERCAST_SKY_HAZE_FALLOFF:=1.0`. Header range `:14622-14630` shows fog fields (`FogDensity` etc.) — absence-of-veil is a range-read, acceptable searched-absence, but it is absence, not a value. | WEAK — VE rests on Godot constants + absence. Relabel `VE-PORT`. |
| H7 | C2-09-25 (`cycle2_09_merge_validate.md:56`) **VE** | `ULocalLightComponent` authors no per-light exponent ⇒ inverse-square law | `Engine.hpp:17375-17388` read in full: fields are `IntensityUnits`, `InverseExposureBlend`, distances, `LightmassSettings`; class ends `:17388`. No exponent field exists — absence proven by complete class read. The "renderer law" inference is not in the header. | SUPPORTED (absence) — strongest possible header use; still not a value proof. |
| H8 | C3-1/C3-2 guards (`cycle3_guards_sky.md:9,:11`) INV-confirmed | no fallback spawn behaviour (header decls + 0 hits for `fallback`+spawn in `TAT.hpp`) | `TAT.hpp:4463-4478` `AuthorityOnSpawn/OnNotSpawn` decls exact. But header absence proves no *named symbol*, not no BP/native fallback behaviour. Leaf ranks this #1 overreach. | **WEAK→REFUTED-CITATION for "confirmed"** — downgrade to `STILL_UNVERIFIED` pending bytecode/Ghidra. |
| H9 | C3-10 guards (`:27`) MC-latent | unscaled vs scaled extent | `Engine.hpp:12829-12830` `GetUnscaledBoxExtent()` / `GetScaledBoxExtent()` — function **names only**, no return type, no call-site proof that UE's volume path uses the scaled variant. Mitigated by latent census (288/288 unit norms). | WEAK — name semantics ≠ behaviour. Relabel `MC-PORT(latent)`. |
| H10 | C3-3 fairy (`cycle3_fairy_civilian.md:13`) SU | percent-vs-weight semantics undecidable from signature | `TAT.hpp:10829` `GetRandomLootItem(ETATLootType&, int32&, float, float)` exact — floats present, semantics absent. Ticket correctly stays `STILL_UNVERIFIED`. | SUPPORTED (honest downgrade — the model H8 should follow). |

### Class P — PORT_INTERNAL / OPAQUE VE (10)

| # | Ticket | Live check | Verdict |
|---|---|---|---|
| P1 | C2-07-09 VE (`cycle2_07:18`) double-count | `swinging_door.gd:288` `_note_lock_exclusion("window-swing",…)` and `:322` `("window",…)` — both present, same door path. Ticket itself says `n/a internal tally`. | SUPPORTED as port claim; **VE label overstates** (no UE leg). → `VE-PORT`. |
| P2 | C2-07-11 VE (`:20`) alloc-before-early-out | Cited `swinging_door.gd:572/:574`; live filter alloc is at `:584` (`_leaf_bodies.filter(...)`) before early-out `:586-587`; cited lines now hold a doc comment + `should_disable_leaf` (`:574-576`). Behaviour true, lines drifted ~+12. | **REFUTED-CITATION (line-exact)** / SUPPORTED (behaviour). Re-anchor to `:584-587`. |
| P3 | C2-07-30 VE (`:30`) Original=gross-collected | Cited `loot_inventory.gd:457-466`; live `:457-476` is item-teardown code, payout record is at `:479-485` (+ `:495` comment). Drift ~+20; semantics present nearby, KF104 leg is in adjacent tickets. | **REFUTED-CITATION (line-exact)** / SUPPORTED (behaviour, drifted). |
| P4 | C2-07-33 VE (`:42`) dead vars | `slip_puddle.gd:36-37` `var radius/lifetime` exact; grep `var radius` = declaration only. | SUPPORTED (port). → `VE-PORT`. |
| P5 | C2-07-38 VE (`:47`) zero-listener seams | `ladder_toggled`: decl `:43` + emit `:212`, zero listeners in `game/src` — grep-verified live. | SUPPORTED (port). → `VE-PORT`. |
| P6 | C2-02-16 VE (`cycle2_02:182`) lockpick `pass` | `hud.gd:4098-4101` `set_lockpick_progress… pass` exact; UE leg is searched-absence of a legacy bar counterpart beside the dial minigame JSON. | SUPPORTED (port + absence). → `VE-PORT`. |
| P7 | C2-02-21 VE (`:230`) `_loc_upper` dead | Cited `main_menu.gd:653`; live def is `:654-658` (`func _loc_upper`), sole hit in file. Drift +1. | SUPPORTED (drift noted). → `VE-PORT`. |
| P8 | C2-06-21 VE (`cycle2_06:57`) PORT_DECISION label present | `guard_ai.gd:5-12` verbatim label exact (hand FSM permanent, ST shadow-only, #442). Cite is the audit record, not UE. This is a *decision* ticket — VE means "label present", nothing UE. | SUPPORTED as documented decision; not parity. → `CONFIRMED-DOCUMENTED`. |
| P9 | C2-04-24 VE (`cycle2_04:70`) mesh duplicate-before-bind | Cited `level_loader.gd:2343 mi.mesh.duplicate()`; live `:2343` is a comment about `PackedFloat32Array`; `mesh.duplicate()` is at `:2406`, `surface_set_material` sites `:2353+`, override at `:2974`. Cited `:2631/:2879/:2753` all drifted. Pattern (duplicate before bind) holds at live lines. | **REFUTED-CITATION (line-exact)** / SUPPORTED (pattern). Re-anchor all four sites. |
| P10 | C2-04-8 VE (`cycle2_04:38`) stale veil comment | Cited `weather_visuals.gd:412-415` "keeps the veil…"; live `:412-415` is night-calibration prose; the veil sentence is at `:432`. Ticket point (comment contradicts code) holds. | **REFUTED-CITATION (line-exact)** / SUPPORTED (point). Re-anchor to `:432`. |

Pattern: **5 of 10 P-class VE citations are line-rotted** (P2,P3,P7-minor,P9,P10).
Hunt D counted drift as "confirmed-with-drift" for its 15 groups; at corpus
scale drift is the norm for Godot anchors because tickets freeze lines that
the Fix wave then moves. Existence survives; `file:line` precision does not.

### Class D — DATA_ROW / INFERRED spot checks (10)

| # | Ticket | Live check | Verdict |
|---|---|---|---|
| D1 | C2-06-22 VE (`cycle2_06:59`) decay rows | `extracted/json/AI/Alertness/DA_AlertnessSettings.json:26-43`: Neutral 1.0 / Suspicious 5.0 / Alerted 10.0 / Combat 10.0 — exact match to `guard_ai.gd:201-206`. Sub-leg (`:190-192` SEARCH inference) honestly marked SU in-ticket. | SUPPORTED — model DATA_ROW VE. |
| D2 | C2-07-48 VE (`cycle2_07:57`) escape BoxExtent | `extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json:635-637` `92.07361/12.25/119.341095` exact; `escape_gate.gd:33-38` derives `PORTAL_SIZE (1.8407, 2.3868)` (2× cm→m) and `:47` authored `SUMMON_BOX_EXTENT_CM (350,350,150)`. | SUPPORTED. |
| D3 | C2-09-01 VE (`cycle2_09:32`) ST_Contract3 title | `ST_Contract3_ElwayPapers.json:11` `"Contract3.TItle": "In the Eye of the Beholder"` exact (note authored typo `TItle` preserved). | SUPPORTED. |
| D4 | C2-06-12 VE (`cycle2_06:37`) turret memory | UE values exist: `BP_SecurityTurret.json:6509 MaxAge 5.0`, `:6488 AutoSuccessRangeFromLastSeenLocation 5.0`; Godot consts `:110-111` match and the no-blind-fire branch is exact (`:626-641`). **But the ticket cites the Godot comment (`security_turret.gd:110-111`) as its UE proof** — circular citation (port citing port). Values happen to be right. | WEAK (circular cite, true values). Re-cite to `BP_SecurityTurret.json:6488,6509`. |
| D5 | C2-02-09 VE (`cycle2_02:130`) empty MovementAbility seat | `DA_CharactersMetadata.json:49,617` `Loadout.Slot.MovementAbility` present; ticket's `Available/Default=[]` claim is a DATA_ROW absence consistent with the block. CXX `MovementAbility`=0 hits is searched-absence. | SUPPORTED (absence from data row — strongest absence form). |
| D6 | C2-02-54 VE (`:531`) settings defaults | Continuation lines cite `DefaultGameUserSettings.ini` (FOV=85, WindowedFullscreen, inverts False) via KF026 — a **dirty user profile**, ticket itself warns "usable for surface values, not defaults". VE overclaims: dirty-profile KF cannot prove defaults. | WEAK — downgrade VE → `STILL_UNVERIFIED` for the defaults leg (or cite pristine ini in `extracted/raw`). |
| D7 | C2-01-146 MC (`cycle2_01:154`) invented 45/240/45 | `nav_runtime.gd:176-178` defaults `45.0/240.0/45.0` exact; live manifests carry authored values (latent). INFERRED leg correctly labelled invented-default. | SUPPORTED (port defect, latent). |
| D8 | C3-1c gates (`cycle3_gates:17`) jam Lv5–6 doubling | `lockpick_table.gd:11-16` header admits "Lv5-6 continue the authored doubling (80/160, retained inference)"; FALLBACK rows 5/10/20/40 authored, 80/160 inferred. Ticket labels it inference. | SUPPORTED as labelled inference — correctly **not** VE. Model for INFERRED honesty. |
| D9 | C2-03-09 MC (`cycle2_03:33`) payout headers vs KF104 | `BREAKDOWN.md:219` KF104 amounts exact (£2,845+£790+£1,000=£4,635). Ticket verdict correctly splits: headers MC, banking KF104-exact (screenshot-grade here is DATA_ROW-equivalent pixel proof, single frame). | SUPPORTED with leg split. |
| D10 | C2-02-41 VE (`cycle2_02:424`) `hud.gd`=6852 lines | Live `wc -l` = **6896** (file grew since ticket). Claim was true at freeze, stale now — census drift, same disease as P2/P9/P10. | WEAK (stale census). Re-run or drop the number. |

### Refuted-citation tally (this sample, extended beyond Hunt D's 15)

- **REFUTED-CITATION (line-exact, behaviour true nearby): 5** — P2, P3, P9, P10
  (+P7 at +1 line, counted drift). All five: cited `file:line` does not contain
  the claimed code at current HEAD; the claimed behaviour exists within
  ±25 lines. This is citation rot, not fabrication — but a reader following
  the citation finds nothing, which is exactly Hunt D's test failed.
- **REFUTED-CITATION (semantic): 2** — H5 (header lines contain no area-63
  semantics; VE rests on a producer self-check) and H8 ("confirmed" invention
  from header absence — downgrade to SU).
- **Circular citation: 1** — D4 (UE proof = the port's own comment).
- **Zero fabricated values found.** Every numeric constant checked (decay,
  BoxExtent, turret memory, KF104, FKBoxElem offsets, enum values) matched
  its dump. The corpus's problem is **strength and anchoring, not invention**.
- Hunt D's "0 refuted" survives only under its narrow scope (15 P1 numeric
  groups, drift forgiven). Extended to 30 weakest-class claims: **7 refuted
  citations / 30**, none of them value-fabrications.

## 4. PORT_DECISION / EXPANSION audit (`game/src`)

Counts (grep, live HEAD): `PORT_DECISION` **130 occurrences / 39 files**
(core 55 incl. vfx, missions 21, player 16, ai 14, ui 10, devices 8,
interact 4, stealth 2; top: `mission_controller.gd` 19, `thief_character.gd` 11).
`EXPANSION` 24 occurrences / 7 files but only **~5–7 are semantic feature
markers** — the rest are governance identifiers (`parity_governance.gd`
`TAT2_EXPANSION` registry ×10, `personal_quest.gd EXPANSION_PATH` ×7).

Sample of 33 distinct markers classified (leaf, verified here by spot-read):
**A cited-UE 16 / B cited-doc-only 10 / C uncited-but-honest 7.**

- **A (sound):** citations support *absence* claims ("no DT row authorises
  expiry", `reaction_roles.gd:309`; "no Coyote/JumpBuffer in dumps",
  `thief_character.gd:617`; "no Loudness field on FTATHearingEventStimSettings
  (`TAT.hpp:1292-1304`)", `noise_bus.gd:40`) and explicitly disclaim the
  replacement value ("never cited as authored", `audio_manager.gd:433`;
  "INVENTED_IN_PORT" for dash `0.2s/8.0m/s`, `thief_character.gd:690`).
- **B (traceability risk ~30%):** opaque IDs only — `hud.gd:4385` "(PORT_DECISION
  #338)", `game_data.gd:396` "#140", `slithersap_projectile.gd:27` "05-24",
  `progression_ui.gd:29` EXPANSION "(02-54)". Unverifiable from code alone;
  reader must open the audit ledger. Stronger B blocks name the unverified
  artefact (`mission_controller.gd:336` → `TAT.hpp:4642`; `guard_ai.gd:5` →
  21-tree StateTree) — those are acceptable.
- **C (honest inventions):** `weather_profile.gd:186` "no capture ref exists in
  repo" (Den fog 0.06/0.025), `pickpocket_fairy.gd:43` "no UE CDO source",
  `guard_placement.gd:21` 4/6/8 counts "until a live Contract 02 capture".

**Verdict: LOW deception risk, MEDIUM traceability risk.** No sampled marker
quotes an invented value as authored. Cited-but-actually-invented items: **0
found** in the sample of 33 (exceeds the requested 15). The failure mode is
the mirror of the ticket corpus: the *values* are honestly labelled, but
class-B markers cannot be re-verified without the external ledger.

## 5. Relabeling proposal

The 5-label taxonomy conflates three independent axes: (a) verdict direction,
(b) evidence grade, (c) anchor freshness. Split them — verdict stays, grade
becomes a mandatory suffix, anchor becomes a checked field.

### New taxonomy

```
<VERDICT>-<GRADE>          e.g. VE-BYTECODE, MC-DATA, MC-PORT, VE-PORT
float suffixes: (latent)   defect real, shipped data unaffected
                /SU-leg    ticket contains a STILL_UNVERIFIED leg
grades: BYTECODE | LIVE | DATA | HEADER | PORT | INFERRED | NONE
```

Rules:

1. `VE-*` requires BYTECODE, LIVE, or DATA with a **value read** (not a
   census/0-hits). Header-only or port-only VE is prohibited — use
   `VE-PORT` (meaning: port-internal claim confirmed, no UE parity asserted)
   or `CONFIRMED-DOCUMENTED` for decision-label tickets (C2-06-21 pattern).
2. `MC-HEADER` may not say "confirmed": header absence → `STILL_UNVERIFIED`
   until bytecode/Ghidra decides (H8 rule). Header *presence* conflicting
   with port code (H2–H4) stays `MC-HEADER` legitimately.
3. Every ticket carries `anchor: <file:line>@<short-sha>` for its Godot leg;
   a mechanical re-anchor pass (symbol-name search, not line numbers) runs
   before INDEX synthesis. Line-exact drift ≥1 = anchor FAIL, ticket drops
   one grade until re-anchored. Hunt D's "confirmed-with-drift" becomes an
   explicit `anchor-drift` flag, not a pass.
4. Circular citations banned: a port comment is never its own UE proof
   (D4 rule). UE legs must name a dump artefact path.
5. `INFERRED` values (doubling, analogies, zero-defaults) may be shipped only
   under `PORT_DECISION`/`EXPANSION` markers that name the inference —
   the `lockpick_table.gd:11-16` header is the pattern.
6. LIVE_READ stays in the taxonomy but is currently **unpopulated**; claiming
   it requires a Lane C/F running-process dump citation with timestamp —
   none exists in cycle2/3, so any future `*-LIVE` claim is a red flag.

### Downgrade list (from this audit's verified sample + machine HOTSPOTS)

| Ticket(s) | Current | Proposed | Reason |
|---|---|---|---|
| C2-07-09/11/33/35/38 (+59) | VE | `VE-PORT` | `n/a internal` legs; defects real, no UE parity claimed or claimable |
| C2-07-30, C2-02-12/13/16/21/38/42, C2-04-8/15/24/30 | VE | `VE-PORT` (+ re-anchor P2/P3/P9/P10 lines) | port-internal proofs; 4 anchors line-rotted |
| C2-06-21 | VE | `CONFIRMED-DOCUMENTED` | decision-label presence, not parity |
| C2-01-153 | VE | `VE-PORT` | H5: header lines contain no area-63 semantics |
| C2-04-7 | VE | `VE-PORT` | H6: Godot constants + absence range-read |
| C2-02-54 | VE | `VE/SU-leg` (defaults leg SU) | D6: dirty-profile KF026 cannot prove defaults |
| C2-06-12 | VE | `VE-DATA` after re-cite | D4: circular cite; values true at `BP_SecurityTurret.json:6488,6509` |
| C3-1/C3-2 guards | INV-(confirmed) | `STILL_UNVERIFIED` | H8: header-absence ≠ confirmed invention |
| C3-10 guards | MC(latent) | `MC-PORT(latent)` | H9: function-name semantics only |
| C2-01-139 | MC | `MC-PORT` | H1: contradiction is port-internal; header is silent on half/full |
| All cycle2_08 VE (10) | VE | `VE-PORT` | gate-contract exactness; zero UE citations by design — label should say so |
| cycle2_07-41-style census VE (C2-02-41) | VE | re-run census or drop number | D10: stale counts |

**Estimated corpus impact:** of 88 VE ticket-lines, only ~20 survive as
`VE-BYTECODE`/`VE-DATA` (13 bytecode + the value-read DATA subset); ~55–60
downgrade to `VE-PORT`/`CONFIRMED-DOCUMENTED`. That is not a loss of truth —
those tickets' Godot legs mostly verified SUPPORTED above — it is the label
finally matching the evidence. The owner's "many bugs despite green audits"
paradox resolves as: green VE never meant UE-parity for ~65% of its rows.

## 6. Method & limits (not verified list)

- Machine classification is pattern-based over ticket windows; DATA_ROW
  includes generated-census mentions, so §2 grades are **ceilings** — true
  value-read DATA share is lower (leaf window-grep: 54% of VE lines cite any
  JSON, 17% cite CXX headers; 76% cite Godot `file:line`).
- Hand-verification covered the 30 weakest-class claims above plus leaf
  samples; the remaining ~420 MC tickets were machine-graded only.
- DXIL/evidence11 receipts (cycle2_04/09, cycle3 C3-9) were spot-checked via
  their Godot mirrors, not re-disassembled — re-derivation needs the PS
  archive, out of read-only scope.
- `extracted/` + CXXHeaderDump are gitignored; a fresh checkout cannot
  reproduce any grade above without re-dumping from Steam paks + usmap.
- Runtime behaviour: **not verified** (no Godot/UE run this lane, by brief).

## Appendix — evidence anchors used

- Hunt D scope: `docs/loop/cycle_3/hunt/laneD_binary_graphs.md:201-232`
- Label prescription (definitions absent): `docs/loop/MASTER_PROMPT.md:24`;
  overclaim at `docs/re_validation/INDEX.md:48`
- Corpus integrity exemplar: `cycle2_03_den.md:90` (0 VE, correctly graded)
- Strongest tickets: `cycle3_hud_payout.md:29` (bytecode predicate),
  `cycle2_06_ai_devices.md:59` (decay DATA_ROW), `cycle2_07:57` (BoxExtent)
- Worst citations: `cycle2_01_parsers.md:161` (H5), `cycle3_guards_sky.md:9` (H8),
  `cycle2_06_ai_devices.md:37` (D4 circular), `cycle2_04:70` (P9 line rot)
