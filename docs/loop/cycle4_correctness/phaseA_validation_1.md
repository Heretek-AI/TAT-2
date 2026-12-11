# Cycle-4 Phase A — Fresh Validation 1 (read-only, refute-first)

- Validator: fresh (authored neither lane). HEAD at validation: `6e88e4d1`
  (`ff1f7399` + dump2 docs; lanes authored at `326a23dc`, `citation_relabel.md`
  itself committed by `38d5e042`). No Godot run, no code edits; this file only.
- Method: independent `grep -c`/python recounts, then live `file:line` reads of
  every cited anchor for spot-checked rows. PLAN taxonomy = `PLAN.md:47-52`
  (`LIVE > BYTECODE > DATA > HEADER`; HEADER existence-only; PORT/INFERRED debt).

## Verdict table (machine-counted)

| Doc | Rows (machine recount) | Deep spot-checked | CONFIRMED | PARTIAL | REFUTED |
|---|---|---|---|---|---|
| `citation_relabel.md` (Lane C) | 41 G-rows = 40 relabelled + 1 excluded (`grep -c '^\| G'`) | 22 graded + 41/41 line-existence | 19 deep-confirmed; 41/41 ticket lines exist at claimed `file:line` | 3 (G7, G8×2 — wording only, grades stand) | 0 |
| `census_triage.md` (Lane B) | 134 = FIX 64 · REBUT 17 · RE-GAP 53 (`grep -cE '^\| BC-… \| VERDICT \|'`, BC-01…BC-134 each once, delta 0) | 33 (all 17 REBUT + 13 FIX + 3 S1 RE-GAP) | 23 | 7 | 3 |

Doc verdicts: **Lane C CONFIRMED** (40/40 grades stand; 3 reason-wording
partials). **Lane B PARTIAL** (counts + S1 detail exact; 3 rows refuted as
written at HEAD, 7 partial; 101 rows carry machine-level checks only).

## Lane C — recounts

- Corrected-label parse of §1 table (python, 5th column): `VE-PORT` 33 ·
  `CONFIRMED-DOCUMENTED` 1 · `VE/SU-leg` 1 · `VE-DATA`* 1 · `STILL_UNVERIFIED` 2 ·
  `MC-PORT(latent)` 1 · `MC-PORT` 1 = **40**; +1 excluded (G12 C2-07-41) = 41.
  PLAN grades: PORT 37 · DATA 1 (conditional) · NONE 2 · LIVE 0 · BYTECODE 0 —
  exactly as claimed (`citation_relabel.md:76-82`). Groups: G1×6 G2×12 G3×1
  G4×1 G5×1 G6×1 G7×1 G8×2 G9×1 G10×1 G11×12 G12×2.
- Corpus VE census (`grep -c VERIFIED_EXACT`): cycle2_01:7 02:20 03:3 04:20
  05:3 06:6 07:23 08:15 09:9 · cycle3_fairy:3 gates:5 guards:3 hud:4 — **all 13
  match** the claim (`citation_relabel.md:72-74`).
- §2 relabel-only count 24 reconciles: 25 `none*` table closers − 1 excluded
  (G12 C2-07-41 `none (no change)`) = 24.

### Lane C spot-checks (deep: ticket line + grade rule + live anchor)

CONFIRMED: G1 C2-07-09 (`cycle2_07:18` VE, UE `n/a internal tally` → PORT-debt
correct); G1 C2-07-11 (`:20` VE `n/a internal`; live re-anchor
`swinging_door.gd:584` filter alloc verified, old `:572` blank); G2 recovered
C2-07-21 (`:30` is C2-07-21 KF104, live `loot_inventory.gd:479-495`
`Original=gross` at `:480,495` — stale-audit conflation correctly flagged);
G2 literal C2-07-30 (`:39` slip_puddle, physics leg UNVERIFIED in-ticket);
G2 C2-02-12 (`cycle2_02:151-153` "UE5.5: n/a — port-internal dead code");
G2 C2-02-21 (`:230` cites `main_menu.gd:653`, live def `:654`); G2 C2-04-8
(anchor `weather_visuals.gd:432` "keeps the veil at the horizon" verified);
G2 C2-04-24 (ticket sites `:2343/2631/2879/2890` all drifted live; duplicate at
`level_loader.gd:2406`); G3 C2-06-21 (`cycle2_06:57` VE; live decision label
`guard_ai.gd:5-12` #442 → `CONFIRMED-DOCUMENTED`/PORT-doc per audit rule 1,
`citation_strength_audit.md:222-225`); G4 C2-01-153 (`cycle2_01:161` cites
`NavigationSystem.hpp:164,228,386` — live lines are field/class decls with no
area-63 semantics; 63 pin is producer self-check `parse_nav.py:168-172`);
G5 C2-04-7 (`cycle2_04:36` rests on Godot constants, live
`weather_visuals.gd:143,149,155`); G6 C2-02-54 (`cycle2_02:531-537`, dirty-profile
warning at `:537` → `VE/SU-leg` correct); G9 C3-10 (`cycle3_guards_sky:27` MC
latent; `Engine.hpp:12829-12830` names-only → `MC-PORT(latent)` correct);
G10 C2-01-139 (`cycle2_01:147` MC; `Engine.hpp:3924-3932` FKBoxElem fields silent
on half/full → `MC-PORT` correct); G11 C2-08-1…12 (file key
`cycle2_08:15-17` "UE ground truth is not the referent"; histogram `:27,:152`
10 VE + 2 SU legs (C2-08-4 cause, C2-08-9 #45) — all 12 `VE-PORT` correct);
G12 C2-02-41 (`cycle2_02:424` claims 6852 lines; live `wc -l hud.gd` = **6896**);
G12 C2-07-41 exclusion (`cycle2_07:50` is `INVENTED_IN_PORT`, not VE — correctly
excluded). All 41 claimed ticket lines exist with the claimed ID/grade
(programmatic read of every cited line).

PARTIAL (grade stands, reason wording imprecise):
- G7 C2-06-12 (`citation_relabel.md:46`): circular cite verified
  (`cycle2_06:37` → `security_turret.gd:110-111`, live constants 5.0/5.0), values
  true in dump — but attribution order swapped: live
  `BP_SecurityTurret.json:6488` = `AutoSuccessRangeFromLastSeenLocation: 5.0`,
  `:6509` = `MaxAge: 5.0` (relabel parenthetical reads MaxAge/AutoSuccess).
  Conditional `VE-DATA`* correctly withheld until re-cite.
- G8 C3-1/C3-2 (`citation_relabel.md:47-48`): downgrade to `STILL_UNVERIFIED`
  correct per PLAN HEADER rule (tickets `cycle3_guards_sky:9,11`
  "INVENTED (confirmed)"; `TAT.hpp:4473,12723-12724` decls exist). Reason phrase
  "0 `fallback`+spawn hits in `TAT.hpp`" is imprecise: live `grep -ci fallback`
  hits exist in unrelated classes (`TAT.hpp:2480 FallbackActions`,
  `:9327 _fallbackClass`, `:11457 _fallbackPingsForGather`). No spawner-fallback
  symbol found, so the grade is unaffected.

Residual (Lane C): primary-row `=1` claim holds under ticket-row definition
(each ID's ticket row verified at its claimed line); a naive whole-file
`| ID |` grep overcounts (e.g. `cycle2_08:24` histogram + `:35` ticket for
C2-08-1; `cycle2_02` rows use backtick-first format). Grades G7–G10 depend on
gitignored `extracted/` + CXXHeaderDump — present locally, not reproducible
from a fresh checkout (doc states this, `citation_relabel.md:150-151`).

## Lane B — recounts

- `grep -cE` anchors from `census_triage.md:344-347` reproduce **FIX 64 ·
  REBUT 17 · RE-GAP 53 · total 134**; python set-check: BC-01…BC-134 each
  exactly once, no gaps/dupes. S1×7 detail present: §1 headings BC-23/24/28/31/
  38/72/90 + tally (`census_triage.md:145-146` REBUT×4 RE-GAP×3 FIX×0), §2
  verdicts consistent with §1.
- FIX edit targets: every bare filename resolves under `game/src`/`tools`/
  `build/qa`/`game/tests` (find-verified), except BC-09's named test (below)
  and BC-44's bare `detection.json` (no hit under `game/src`/`tools`; presumed
  generated data). All `test_cycle4_*.gd` suites are correctly expected-new.
  Every FIX row names a regression suite; every RE-GAP row names a closer
  (BC-122 in substance: "needs UMG layout dump (BC-102)").
- §3 grouping covers only **61/64** FIX rows: BC-61, BC-77, BC-132 absent from
  §3 (structural partial; §2 rows themselves are complete).

### Lane B spot-checks

CONFIRMED REBUT (live evidence): BC-21 (`hud.gd:5124` + `mission_controller.gd:6783
active_escape_gate_name()`); BC-23 (`hud.gd:3597 get_last_match()`, gate
`:3617 match_id != ""`); BC-26 (`hud.gd:4614-4623` inert-consume +
`:4935-4950` handled guards); BC-27 (`settings_ui.gd:346-371` snapshot revert
incl. `overrides_from_settings:363`, `MobileProfile.set_tier:367`); BC-28
(`pickpocket_fairy.gd:140-209` bytecode flow, key leg `:196-209` deterministic,
`MAJOR_LOOT_CHANCE 6.0 :35`, major branch `:188`); BC-31 (`hud.gd:6139`
single-owner `jam_damage_for_level`; table `lockpick_table.gd:16,74`);
BC-35 (key inventory `game_state.gd:167-173`, `loot_container.gd:682`,
`swinging_door.gd:697-705`, `guard_ai.gd:3364`); BC-39 (`thieves_den_hub.gd:85-95`
refuse-at-≠4); BC-54 (`mission_prep_ui.gd:160,483` env hooks deleted);
BC-90 (`main_menu.gd:751-1021` FTUE predicate; `progression.gd:356-364` cite
not re-read).
CONFIRMED FIX (defect live at cited lines): BC-03 (basis-equal dedupe drop,
`device_layer.gd` `_deduplicate_turrets`); BC-14 (cap-as-level doc
`lockpick_table.gd:18-20`); BC-25 (eviction permits re-bank,
`save_system.gd:721`); BC-32 (`thief_character.gd:2558` stamina-gated sprint);
BC-50 (`friendly_detected` decl-only `security_turret.gd:207` + branch `:966`,
no producer — grep-verified); BC-67 (tint leg live `level_loader.gd:2248-2250`,
swap deleted `:2251-2258`); BC-68 (`post_match_ui.gd:710` xp_award default on
missing detail); BC-77 (`hud.gd:6326 "ttl": 15.0`); BC-85
(`loot_container.gd:773 opened=true` before `uses_left` read `:775-777`);
BC-98 (`thief_character.gd:164-166` no rank tracking).
CONFIRMED RE-GAP: BC-24 (settle landed `hud.gd:6642-6680`; native bodies
declaration-only `TAT.hpp:9866 ReturnToThievesDen`, `:4642
AuthorityOnEarlyDisconnect`); BC-38 (bind fixed `_bound` only on spot hit,
`den_wall_light_area.gd:141-142`, `den_desk_lamp_area.gd:136-137`; frame closer
named); BC-72 (phantom fixed fail-closed `mission_controller.gd:5214-5226`
plan=pick-only, empty→`push_error`+0; `guard_placement.gd:18-21` PARITY_APPROX).

### REFUTED rows (live evidence)

1. **BC-37 REBUT** (`census_triage.md:194`): cited proof `hud.gd:4921-4922` is
   only the `_is_den_hub()` predicate definition
   (`game/src/ui/hud.gd:4921-4922`); it evidences no map-restore/persistence
   behaviour. The census symptom (Den-entry restore) is neither confirmed fixed
   nor refuted by this cite — verdict should be RE-GAP (runtime leg), as the
   doc's own caveat concedes (`census_triage.md:387-390` weakest REBUT).
2. **BC-09 FIX test half** (`census_triage.md:166`, repeated `:303`): regression
   suite `tools/test_parse_tables.py` does not exist (`ls` fails; only
   `test_parse_tables_door_emit_0703.py`, `…_lockdown_ambient_262.py`,
   `…_require_variant.py` present). Edit target `tools/parse_tables.py` exists;
   the fail-before/pass-after suite as named cannot be extended.
3. **BC-62 FIX evidence** (`census_triage.md:219`): claims live manifest FAIL
   `gate_manifest.log:5-6 orphans=2`. At validation HEAD both logs read PASS
   (`docs/reports/logs/final/gate_manifest.log:6` + `final-parallel/…:5`
   `orphans=0`; live `gate_manifest.py` PASS tracked=247 orphans=0) and the
   suites are wired serially (`game/tests/run_tests.gd:12288-12297`, suites
   250/251, landed `38d5e042`). Residual real leg: parallel runner still lacks
   both suites (`run_gates_parallel.sh --list` = 123 lines, grep rc=1) — FIX
   partially landed, row as written stale.

### PARTIAL rows

- BC-65/83/89/95/111/127 REBUT-by-label (6): PORT_DECISION labels verified live
  (`input_actions.gd:12,249`; KillZ `mission_controller.gd:4385-4388` +
  `thief_character.gd:1129 AIR_GRAPPLE_CHAIN_LIMIT=2`; fairy `:43-45`; astral
  `civilian_npc.gd:598`/`guard_ai.gd:2301`; coyote `thief_character.gd:617`;
  `status_icon.gd:11,126`) — but "labelled decision, not a defect" overcloses
  under `PLAN.md:7-9,73-81` (PORT_DECISION legitimate only for EXPANSION/
  proven-never-implemented; everything else REVERT-TO-RE/RELABEL). These are
  reclassification candidates, not closed defects. BC-83's row additionally
  cites no `file:line` at all.
- BC-53 FIX (`census_triage.md:210`): dead targets exist
  (`mission_prep_ui.gd:1804 _loc_fmt`, `main_menu.gd:654 _loc_upper` — row cites
  stale `:646`; `hud.gd:4098 set_lockpick_progress`), but `hud.gd:5542
  _loc_upper` is live with callers (`hud.gd:3392+`) — row must scope deletion
  to the main_menu copy only.

## Residual risks

- 101 Lane B rows and 18 Lane C rows were not deep-checked (machine recount +
  line-existence only); verdicts above do not extend to them.
- No Godot/UE run (by brief): REBUT suite-PASS strings (`CYCLE3_HUD_CLUSTER
  PASS`, `JAM_DAMAGE PASS`, …) are commit-message quotes, not re-executed —
  treat as source-verified, gate-unverified.
- Lanes anchored at `326a23dc`; HEAD has since landed `38d5e042` (BC-62 serial
  leg) + dump2 docs — re-triage BC-62/BC-37 before Phase B fix lanes consume
  `census_triage.md` §3 groupings (also add BC-61/77/132).
- Gitignored evidence (`extracted/`, CXXHeaderDump) underpins Lane C G7–G10
  grades and BC-24/38/72 closers; fresh checkouts cannot reproduce them.
