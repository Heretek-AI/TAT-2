# Cycle-4 Lane C — Citation Relabel (read-only)

- HEAD: `326a23dc`. Sources: `citation_strength_audit.md` §§2–5 (30 hand-checked
  citations, 7 refuted, 0 fabricated values) + `PLAN.md` §1 taxonomy:
  `LIVE > BYTECODE > DATA > HEADER > PORT/INFERRED`; HEADER proves existence
  only, never a value/behaviour; `PORT`/`INFERRED` are debt labels, not
  verification; `LIVE_READ` was **0** across cycle2/cycle3 (audit §2), so no
  row below is promoted to LIVE or BYTECODE.
- Method: the audit §5 downgrade list (12 groups) transcribed ticket-by-ticket;
  every ticket ID grep-verified in its primary file (`grep -c`, boundary
  primary-row pattern = 1 for all 41 checked IDs, incl. the 2 stale rows in
  §3). Live Godot anchors re-grepped read-only where the audit claimed drift.
  No Godot run, no code edits.
- Notation: `Corrected (PLAN grade)`. `VE-PORT` = port-internal claim confirmed,
  no UE parity asserted (PLAN grade PORT). `CONFIRMED-DOCUMENTED` and
  `VE/SU-leg` keep the audit §5 labels. Closers name the single next proof:
  `bytecode` / `data-row` / `live-read` / `Ghidra` / `frame-diff`, or a
  mechanical `re-anchor` / `re-cite` / `re-census` / `none (relabel only)`.

## 1. Relabel table (12 audit groups, 40 rows relabelled)

| Group | Ticket (file:line) | Current | Corrected (PLAN grade) | Reason (one line) | Closer |
|---|---|---|---|---|---|
| G1 | C2-07-09 (`cycle2_07_interactables_loot.md:18`) | VE | `VE-PORT` (PORT) | UE leg `n/a internal tally`; double-count is a Godot defect, audit P1 SUPPORTED as port claim | none (relabel only) |
| G1 | C2-07-11 (`cycle2_07:20`) | VE | `VE-PORT` (PORT) | UE leg `n/a internal`; cited `swinging_door.gd:572/574` line-rotted, live filter alloc at `:584` (lane-C grep), audit P2 REFUTED-CITATION (line-exact) | re-anchor (symbol search → `swinging_door.gd:584-587`) |
| G1 | C2-07-33 (`cycle2_07:42`) | VE | `VE-PORT` (PORT) | UE leg `n/a internal`; dead `radius/lifetime` vars are a port-only claim, audit P4 SUPPORTED (port) | none (relabel only) |
| G1 | C2-07-35 (`cycle2_07:44`) | VE | `VE-PORT` (PORT) | UE leg `n/a`; dead exports proven by Godot grep only (ticket `:44`) | none (relabel only) |
| G1 | C2-07-38 (`cycle2_07:47`) | VE | `VE-PORT` (PORT) | UE leg `n/a (honest in-code QA seams)`; zero-listener grep is port-internal, audit P5 SUPPORTED (port) | none (relabel only) |
| G1 | C2-07-59 (`cycle2_07:68`) | VE | `VE-PORT` (PORT) | Doc-state recount (`CR457_MINOR_TRIAGE.md`), UE leg `n/a (doc claim)` (ticket `:68`) | none (relabel only) |
| G2 | C2-07-30 *literal ID* (`cycle2_07:39`) | VE | `VE-PORT` (PORT) | **STALE-REASON:** audit P3/`Original=gross` text describes `cycle2_07:30` = C2-07-21, not this slip_puddle ticket; this row's proof is git-log + port code, physics-flush leg in-ticket UNVERIFIED (ticket `:39`) — downgrade stands on port-internal grounds | none (relabel only; SU sub-leg stays flagged) |
| G2 | C2-07-21 *recovered, audit-P3 intent* (`cycle2_07:30`) | VE | `VE-PORT` (PORT) | Cited `loot_inventory.gd:457-466` line-rotted ~+20; live payout record/comments at `:479-495` (lane-C grep/sed: `Original` comments `:480,495`), audit P3 REFUTED-CITATION (line-exact) / SUPPORTED (behaviour) | re-anchor (→ `loot_inventory.gd:479-485,495`) |
| G2 | C2-02-12 (`cycle2_02_ui_hud.md:151-153`) | VE | `VE-PORT` (PORT) | Ticket itself: `UE5.5: n/a — port-internal dead code` (`:153`) | none (relabel only) |
| G2 | C2-02-13 (`cycle2_02:155-161`) | VE | `VE-PORT` (PORT) | Ticket itself: `UE5.5: n/a — port-internal test seam` (`:159-160`) | none (relabel only) |
| G2 | C2-02-16 (`cycle2_02:182-187`) | VE | `VE-PORT` (PORT) | Godot `pass` stub exact + searched-absence beside dial-minigame JSON; no UE counterpart proven, audit P6 → `VE-PORT` | none (relabel only) |
| G2 | C2-02-21 (`cycle2_02:230-235`) | VE | `VE-PORT` (PORT) | Godot-internal dead helper; cited `main_menu.gd:653`, live def `:654` (lane-C grep), audit P7 drift +1 | re-anchor (→ `main_menu.gd:654-658`) |
| G2 | C2-02-38 (`cycle2_02:396-401`) | VE | `VE-PORT` (PORT) | Port stage-cull rule; UE leg is searched-absence (`BPUI_MissionLobby.json` Stage/Viewport 0 hits, `:399-400`), not a value read | none (relabel only) |
| G2 | C2-02-42 (`cycle2_02:429-436`) | VE | `VE-PORT` (PORT) | Port cache claim proven; UE leg is a 22-object absence census (no ProgressBar, `:434-435`) — proves no widget, not paint behaviour | bytecode (`BPUI_LoadingScreen` graph) |
| G2 | C2-04-8 (`cycle2_04_world_lighting.md:38`) | VE | `VE-PORT` (PORT) | Doc-vs-code staleness only (`Doc-only vs live code`, ticket `:38`); cited `weather_visuals.gd:412-415`, veil sentence live at `:432`, audit P10 line-rotted | re-anchor (→ `weather_visuals.gd:432`) |
| G2 | C2-04-15 (`cycle2_04:52`) | VE | `VE-PORT` (PORT) | Godot writers proven; UE leg only `No UE group counterpart evidenced in-repo` — in-repo absence, not a dump census (ticket `:52`) | data-row (runtime-group census over extracted dumps) |
| G2 | C2-04-24 (`cycle2_04:70`) | VE | `VE-PORT` (PORT) | Port contract (no shared-mesh mutation, ticket `:70`); all four cited loader lines drifted, live `mesh.duplicate()` at `level_loader.gd:2406` (lane-C grep), audit P9 | re-anchor (all four sites, symbol search) |
| G2 | C2-04-30 (`cycle2_04:82`) | VE | `VE-PORT` (PORT) | Ticket itself: `Godot-side opt-in; no invented exposure in loader scope` (`:82`) — port-internal by its own UE leg | none (relabel only) |
| G3 | C2-06-21 (`cycle2_06_ai_devices.md:57`) | VE | `CONFIRMED-DOCUMENTED` (PORT-doc) | Decision-label presence (`guard_ai.gd:5-12`, #442), audit P8: a decision record, not UE parity | none (relabel only) |
| G4 | C2-01-153 (`cycle2_01_parsers.md:161`) | VE | `VE-PORT` (PORT) | Cited `NavigationSystem.hpp:164,228,386` contain no area-63 semantics; the 63 pin is a producer self-check (`parse_nav.py:168-172`), audit H5 REFUTED-CITATION (semantic) | data-row (authored nav-area/modifier row naming area 63) |
| G5 | C2-04-7 (`cycle2_04:36`) | VE | `VE-PORT` (PORT) | VE rests on Godot constants (`weather_visuals.gd:143,149,155`) + an `Engine.hpp:14622-14652` absence range-read, audit H6 WEAK → `VE-PORT` | data-row (weather preset rows searched for any veil/haze scalar) |
| G6 | C2-02-54 (`cycle2_02:531-537`) | VE | `VE/SU-leg` (PORT+NONE) | Defaults leg cites KF026 dirty user profile; ticket itself warns `usable for surface values, not defaults` (`:537`), audit D6 WEAK | data-row (pristine `DefaultGameUserSettings.ini` from `extracted/raw`) |
| G7 | C2-06-12 (`cycle2_06:37`) | VE | `VE-DATA`* (DATA, conditional) | Circular cite: UE proof = port comment `security_turret.gd:110-111`; values true at `BP_SecurityTurret.json:6488,6509` (MaxAge/AutoSuccess 5.0), audit D4 WEAK | data-row (re-cite to `BP_SecurityTurret.json:6488,6509`; mechanical) |
| G8 | C3-1 guards (`cycle3_guards_sky.md:9`) | INVENTED_IN_PORT (confirmed) | `STILL_UNVERIFIED` (NONE) | Header absence (0 `fallback`+spawn hits in `TAT.hpp`) proves no named symbol, not no BP/native fallback behaviour, audit H8 WEAK→REFUTED for `confirmed` | bytecode (TatDump `ATATActorSpawner`/`UTATSpawnerComponent` graphs; Ghidra if native tick) |
| G8 | C3-2 guards (`cycle3_guards_sky.md:11`) | INVENTED_IN_PORT (confirmed) | `STILL_UNVERIFIED` (NONE) | Same H8 defect: `AuthorityOnNotSpawn` decls (`TAT.hpp:4473,12723-12724`) do not exclude a back-fill behaviour in decoded/native logic | bytecode (same spawner graphs) |
| G9 | C3-10 guards (`cycle3_guards_sky.md:27`) | MC (latent) | `MC-PORT(latent)` (PORT) | `Engine.hpp:12829-12830` gives function names only; no proof UE's volume path calls the scaled variant — name semantics ≠ behaviour, audit H9 WEAK | bytecode (loader/volume scaled-extent call path) |
| G10 | C2-01-139 (`cycle2_01:147`) | MC | `MC-PORT` (PORT) | Half/full dispute is producer-comment vs consumer-comment; `Engine.hpp:3924-3932` is silent on half/full semantics, header proves field existence only, audit H1 WEAK | Ghidra (FKBoxElem native decode; live-read of a spawned shaped actor as alternative) |
| G11 | C2-08-1 (`cycle2_08_gates_ci.md:35`) | VE | `VE-PORT` (PORT) | Gate-contract exactness; file key states UE is not the referent for gate rows (`:15-17`) | none (relabel only) |
| G11 | C2-08-2 (`cycle2_08:36`) | VE | `VE-PORT` (PORT) | Gate-contract exactness by design (`:15-17`); zero UE citations | none (relabel only) |
| G11 | C2-08-3 (`cycle2_08:37`) | VE | `VE-PORT` (PORT) | Gate-contract exactness by design (`:15-17`) | none (relabel only) |
| G11 | C2-08-4 (`cycle2_08:38`) | VE | `VE-PORT` (PORT) | Gate-contract exactness (`:15-17`); cause sub-leg stays `STILL_UNVERIFIED` in-ticket (see §3 note) | none (relabel only; cause leg = Phase-C rerun, not RE) |
| G11 | C2-08-5 (`cycle2_08:39`) | VE | `VE-PORT` (PORT) | Gate-contract exactness by design (`:15-17`) | none (relabel only) |
| G11 | C2-08-6 (`cycle2_08:40`) | VE | `VE-PORT` (PORT) | Gate-contract exactness by design (`:15-17`) | none (relabel only) |
| G11 | C2-08-7 (`cycle2_08:41`) | VE | `VE-PORT` (PORT) | Gate-contract exactness by design (`:15-17`) | none (relabel only) |
| G11 | C2-08-8 (`cycle2_08:42`) | VE | `VE-PORT` (PORT) | Gate-contract exactness by design (`:15-17`) | none (relabel only) |
| G11 | C2-08-9 (`cycle2_08:43`) | VE | `VE-PORT` (PORT) | Gate-contract exactness (`:15-17`); #45 sub-leg stays `STILL_UNVERIFIED` in-ticket (see §3 note) | none (relabel only; #45 = thread-ID pull, not RE) |
| G11 | C2-08-10 (`cycle2_08:44`) | VE | `VE-PORT` (PORT) | Thread-claim-vs-live-file check; any UE leg is cited in the thread body, not in-repo (`:44`) | none (relabel only) |
| G11 | C2-08-11 (`cycle2_08:45`) | VE | `VE-PORT` (PORT) | Gate-contract exactness by design (`:15-17`) | none (relabel only) |
| G11 | C2-08-12 (`cycle2_08:46`) | VE | `VE-PORT` (PORT) | Merge-hygiene/gate-contract row, accepted in-repo; no UE citation (`:46`) | none (relabel only) |
| G12 | C2-02-41 (`cycle2_02:424-427`) | VE | `VE-PORT` (PORT) | Census claim `hud.gd = 6852 lines` stale: live `wc -l` = **6896** (lane-C shell), audit D10 WEAK (stale census) | re-census (re-run `wc -l` or drop the number; mechanical) |
| G12 | C2-07-41 (`cycle2_07:50`) | INVENTED_IN_PORT | — **excluded (STALE audit cite)** | Audit G12 text `cycle2_07-41-style census VE` is wrong: this ticket is `INVENTED_IN_PORT` (r=1.1 sphere), not VE/census — grep evidence `cycle2_07:50`; already an INFERRED-debt label, no relabel | none (no change) |

\* G7 earns `VE-DATA` only after the re-cite lands; until then it reads `VE-PORT` with a circular cite.

### Counts (machine-verified, `grep -c` this lane)

- Ticket IDs checked: **41** (40 relabelled + 1 stale-excluded); primary-row
  pattern count = 1 for every ID in its primary file. Corpus VE-token lines
  (`grep -c VERIFIED_EXACT`): cycle2_01:7 · 02:20 · 03:3 · 04:20 · 05:3 ·
  06:6 · 07:23 · 08:15 · 09:9 · cycle3_fairy:3 · gates:5 · guards:3 · hud:4
  (includes keys/histograms, not primaries — §2 of the audit owns the
  88-VE-line census).
- Rows relabelled by corrected label: `VE-PORT` **33** · `CONFIRMED-DOCUMENTED`
  **1** · `VE/SU-leg` **1** · `VE-DATA`* (conditional) **1** ·
  `STILL_UNVERIFIED` **2** · `MC-PORT(latent)` **1** · `MC-PORT` **1** = **40**.
- Rows by PLAN grade: PORT **37** (33 VE-PORT + 1 doc + 1 VE/SU Godot leg +
  2 MC-PORT) · DATA **1** (conditional) · NONE **2** · LIVE **0** ·
  BYTECODE **0** · HEADER-only survivors **0** (H1/H5/H6/H8/H9 all demoted
  out of HEADER).
- Consistent with the audit estimate (~20/88 VE survive as BYTECODE/DATA;
  ~55–60 → VE-PORT/doc): this table relabels only the §5 groups, not the
  full 88.

## 2. RE backlog (one row per downgraded claim needing a closer)

UE closers (value/behaviour still unproven):

| Ticket | Open UE question | Closer | Evidence that closes it |
|---|---|---|---|
| C2-01-153 | Does any authored artefact state nav area 63? | data-row | Dump row (NavDataConfig/NavModifier/DT) naming area 63, or searched-absence record over named artefacts |
| C2-04-7 | Does UE author any veil/haze scalar? | data-row | Weather-preset DT/DA rows searched for veil/haze; absence recorded per artefact |
| C2-02-54 (defaults leg) | Pristine FOV/window/invert defaults | data-row | `DefaultGameUserSettings.ini` values read from `extracted/raw`, not KF026 dirty profile |
| C3-1 guards | BP/native fallback spawn on empty plan? | bytecode | Decoded spawner graphs showing fall-through/not-spawn; Ghidra if logic is native |
| C3-2 guards | Back-fill of skipped markers in UE? | bytecode | Same graphs; absence in decoded stmt lists, not header names |
| C3-10 guards | UE volume path uses scaled extent? | bytecode | Call-site proof in decoded loader/volume logic |
| C2-01-139 | FKBoxElem X/Y/Z half vs full? | Ghidra | Native decode semantics for `Engine.hpp:3924-3932` fields (live-read spawn as alternative) |
| C2-02-42 | Loading screen paints progress in UE? | bytecode | `BPUI_LoadingScreen` decoded graph (widget census alone cannot prove paint behaviour) |
| C2-04-15 | Runtime group `xray_target` exists in UE dumps? | data-row | Dump-wide runtime-group census naming the group or its absence per artefact |

Mechanical closers (anchor/cite/census only; no UE run needed):

| Ticket | Defect | Closer |
|---|---|---|
| C2-06-12 | Circular cite (port comment as UE proof) | data-row re-cite → `BP_SecurityTurret.json:6488,6509` |
| C2-07-11 | Line-rotted anchor (`:572` → live `:584`) | re-anchor to `swinging_door.gd:584-587` |
| C2-07-21 | Line-rotted anchor (`457-466` → `479-495`) | re-anchor to `loot_inventory.gd:479-485,495` |
| C2-04-24 | Four drifted loader anchors | re-anchor all sites by symbol search |
| C2-04-8 | Drifted comment anchor (`412-415` → `:432`) | re-anchor to `weather_visuals.gd:432` |
| C2-02-21 | +1 drift (`:653` → `:654`) | re-anchor to `main_menu.gd:654-658` |
| C2-02-41 | Stale census (6852 vs live 6896) | re-census `hud.gd` or drop the number |

Relabel-only rows (24; port/gate claim stands, no closer owed): G1
C2-07-09/33/35/38/59 · G2 literal-C2-07-30, C2-02-12/13/16/38, C2-04-30 ·
G3 C2-06-21 · G11 C2-08-1…12 (C2-08-4 cause-leg and C2-08-9 #45 anchor keep
their in-ticket `STILL_UNVERIFIED` flags; their closers are a Phase-C audit
rerun / thread-ID pull, not UE RE).

## 3. STALE audit cites (grep evidence; never invent ticket IDs)

1. **G2 `C2-07-30` conflates line 30 with ID 30.** Audit §3-P3 and §5-G2 cite
   `C2-07-30 VE (:30) Original=gross-collected`, but `cycle2_07:30` is ticket
   **C2-07-21** (KF104-1, `loot_inventory.gd:457-466`); ticket **C2-07-30**
   sits at `cycle2_07:39` (F01 slip_puddle `set_deferred`). Both rows are
   relabelled above; P3's drift reasoning applies only to C2-07-21.
2. **G12 `cycle2_07-41-style census VE` does not exist.** `cycle2_07:50`
   (C2-07-41, F12) is `INVENTED_IN_PORT`, not VE. The census-stale target is
   C2-02-41 (`cycle2_02:424`, D10) only; C2-07-41 excluded from the count.
3. **G11 count note (not an ID error).** Audit §5 says `All cycle2_08 VE (10)`;
   the file carries **12** primary VE-labelled rows (`cycle2_08:35-46`), with
   histogram `:27`/`:152` reconciling 10 clean VE + 2 SU sub-legs inside
   C2-08-4 (cause) and C2-08-9 (#45). All 12 relabelled; recommend the
   `/SU-leg` suffix on those two at INDEX synthesis.

Out of scope, noted once: C2-09-25 (audit H7, SUPPORTED header-absence) is
not in the §5 downgrade list and is left unchanged here; under PLAN §1 its
renderer-law inference would still need a BYTECODE closer in Phase B.
Supported-as-labelled items (D1/D2/D3/D5/D8/D9, H2/H3/H4/H7/H10) are not
downgrades and do not appear above.

## 4. Limits

- Grades above inherit the audit §6 ceilings: machine DATA_ROW includes
  generated-census mentions, so true value-read DATA share is lower; DXIL
  receipts (cycle2_04/09) were spot-checked via Godot mirrors, not
  re-disassembled.
- Runtime behaviour: **not verified** (no Godot/UE run this lane, by brief).
- `extracted/` + CXXHeaderDump are gitignored; a fresh checkout cannot
  reproduce any grade without re-dumping from Steam paks + usmap.
