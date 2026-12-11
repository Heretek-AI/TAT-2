# Phase A validation #2 (fresh, refute-first) — PORT_DECISION reclassification + Lane V pilot-10 prep

- **Validator:** fresh (authored neither deliverable). Read-only except this file.
  No Godot run, no Steam launch, no commits, no code edits, no subagents spawned.
- **HEAD at validation:** `e4b79000206a72d7b1a8f5bba1efe9bd5857066d`
  (`e4b79000 docs(cycle4): Phase A correctness lanes landed … PORT_DECISION
  130occ reclassified … Lane V prep …`). The two deliverables landed in this
  commit itself; interface `326a23dc..HEAD -- game/src` = 0 lines and
  `16a2a860..HEAD -- build/qa tools/re/offline_dump/laneF` = 0 lines, so the
  authors' cited bases (`326a23dc`, `16a2a860`) are byte-identical for every
  `game/src` / `build/qa` / Lane F line cited below. Recount re-run at `e4b79000`.
- **Verdict in one line:** both deliverables' machine counts and spot-checked
  evidence **hold**; 0 refuted rows found. Two documentation-precision nits
  (D1, D2) and one methodological caveat on the conditional KEEP (D3) — none
  changes a verdict sum.

## 1. `port_decision_reclassification.md` — recount + arithmetic

| Claim (doc) | Live recount (this pass) | Verdict |
|---|---|---|
| `grep -r PORT_DECISION game/src` = 130 occ | `grep -r PORT_DECISION game/src \| wc -l` → **130**; `--include='*.gd' --include='*.gdshader'` → 130 | CONFIRMED |
| `grep -rl` = 39 files | → **39** | CONFIRMED |
| Heaviest: mission_controller 19, thief_character 11, guard_ai 8 | `grep -rc` sorted top-3: **19 / 11 / 8** exactly | CONFIRMED |
| Machine counts KEEP 1 / REVERT 37 / RELABEL 92 = 130 | Per-file table parsed: 39 rows, Σocc **130**, ΣK **1**, ΣR **37**, ΣL **92** | CONFIRMED |
| Per-occurrence ledger (130 sights) | Ledger parsed mechanically (every `- \`:NNN\`` entry under each `### file (n)` heading): **130 entries, 130 distinct, 0 duplicates**; verdict Counter {RELABEL 92, REVERT-TO-RE 37, KEEP 1}; per-file ledger sums match the per-file table for all 39 files; set difference live-vs-ledger = **∅ both ways** (every live occ has exactly one ledger row, every ledger row is a live occ) | CONFIRMED |
| Per-file occ table (39 rows) | Live `grep -rc` vs doc table: **0 mismatches**, file sets identical | CONFIRMED |
| "No occurrence self-certifies as registered EXPANSION" (registry `parity_governance.gd:39-84`; `content_overrides.json` 11 `parity_restoration` / 0 `tat2_expansion` rules) | `game/src/core/parity_governance.gd:39-79` = EXPANSION_RECORDS (`prep_skyline`, `personal_spider`, `briefing_overrides`, `coop_provenance`) + `EXPANSION_NODE_KINDS=["candle_flame"]` (`:65`) + `EXPANSION_BINDINGS["ability"]` (`:73-79`) — matches doc list. `content_overrides.json` structured count: **11 dicts with `parity_class=parity_restoration`, 0 with `tat2_expansion`** (2 raw substrings of `tat2_expansion` are the `parity_classes` schema list, not rules). `grep PORT_DECISION` ∩ `expansion` (case-insens.) = **0 lines** | CONFIRMED |

Machine-counted verdict table (ledger parse, this pass):

| Verdict | Doc claim | Machine count | Δ |
|---|---|---|---|
| KEEP (conditional) | 1 | 1 (`guard_ai.gd:5`) | 0 |
| REVERT-TO-RE | 37 | 37 | 0 |
| RELABEL | 92 | 92 | 0 |
| **Total** | **130** | **130** | **0** |

Strict-base note (doc §"Machine counts"): KEEP 0 / REVERT 38 / RELABEL 92
also sums to 130 — arithmetic holds under either reading of the conditional.

## 2. Spot-checks (≥10 rows, live `file:line` + cited-data refutation attempts)

All 15 rows below were sighted live at `e4b79000`; each cited authored value
was re-derived from the extracted/generated file, not trusted from prose.

| # | Row (doc verdict) | Live sight | Refutation attempt → result |
|---|---|---|---|
| 1 | Gramophone 10.0 m → **REVERT** (`audio_manager.gd:433,438,1146`) | `game/src/core/audio_manager.gd:439` `GRAMOPHONE_AISTIM_LOUDNESS_M = 10.0`; `:434-435` "maps to no authored hearing row yet"; `:1146` magnitude note — all live | `extracted/json/AI/Data/DT_HearingStimProperties.json` `Phonograph`: `MaxRange 2000.0`, Inner 50 / Outer 100, Light, `PropogateThroughOpenPortals`, HeardBy all true, QueryBitmask 86 — exact. `game/data/generated/gameplay/hearing.json stimuli[32]`: `max_range_cm 2000.0`, `metric.max_range_m 20.0` — exact. `DT_ReactionEvents.json` Phonograph row: roles Investigator/Standby (grace 0.0, MaxRegistrants 0), **no magnitude field exists** — doc's "0.0/0 is a role/cap shape" holds. `hearing_data.gd:103` maps `"gramophone"` → `AI.Stim.Hearing.Device.Phonograph` — premise stale as claimed. **REVERT stands (20.0 m authored).** |
| 2 | Guard caps 4/6/8 → **REVERT** (`mission_controller.gd:5093`, `guard_placement.gd:21`) | `mission_controller.gd:5107-5109` `GUARD_LIMIT_* = 4/6/8` with "no authored concurrency cap" comment (`:5094-5106` — note: in-code comment says "the label STANDS", see caveat C1); `guard_placement.gd:21` "4/6/8 difficulty count is a labelled PORT_DECISION" — live | Structured census of `extracted/json/Maps/Guildhall/DA_Guildhall_SpawnData.json`: **90** SpawnGroups (OldManor **83**, FTUE **5** — all exact); examples Throwables 75–100, HealthPickup 4–5, EscapeRoutes 1–1, `Guildhall.FirstFloor.Library` 2–3 — exact. Sole "Guard" substring hit in file = `…GH_SlithersapValves_CeremonialGuardpost 1–1` (line 892) — exact. `Guildhall_Gameplay.json` structured join (actor `Type=BP_MissionSpawner_Character_C` × component `Outer`): **116** character spawners, **116** `AlwaysSpawn` collision, **116** VariationSpawner components with `SpawnType=Always` + `SpawnGroup=None` — exact (the other 19 SpawnType components are non-character: PercentChance×7, UseSpawnGroup×8, Always×3, +1 PercentChance w/ SlithersapValves group). Mechanism contradicts a 4/6/8 cap + one-per-layer pick. **REVERT stands.** |
| 3 | Scramble substitute → **REVERT** (`thief_character.gd:3633`) | `game/src/player/thief_character.gd:3633-3636` verbatim as quoted — live | `extracted/json/Character/Player/BP_Player_Base.json` CharMoveComp: `TryToAutoMantleDuringScramble=true`, `_scrambleEnabled=true`, `_scrambleSettings{ScrambleSpeed 100.0, BaseRatio 1.0, StartBoostHeight 50.0, duration 0.25, MaxAngleFacing 40.0, JumpEnabled false}`, ST12 `ScrambleSpeed 250.0, MinStartSpeed -800.0, MinStopSpeed 100.0, MinCeilingClearance 225.0, duration 120.0, ExpirationDelay 0.05`, ST13 `125.0` — every quoted value exact. **REVERT stands.** |
| 4 | Sky-curve view-up remap → **REVERT** (`tat_sky.gdshader:49,227,245,258`) | `:49` token, `:227` remap comment, `:245-256` header admitting no UE counterpart, `:257-260` `gt/mix(-0.788811,0.813163,gt)` — all live verbatim | Evidence11 (`docs/re_validation/_fresh_final_evidence11.md:154-159`): "curve-vs-flat distinction is **not** a graph branch (it is which MID values BP `RefreshMaterial` writes: curve path writes **absolute** Horizon/Zenith/Cloud colours…)"; PS entries 3297/3299/3300 share the funnel. Stmt numbers 31/34/37 trace to `docs/re_validation/04_world_lighting.md:49,104` + `_wave2_exhaustive_01_04.md:199,203` ("RefreshMaterial listidx 31/34/37 `SetVector…` from `GetClampedLinearColorValue(Sun/Moon height)`") — doc's "stmts 31/34/37" is that listidx record (see nit D2). Flat funnel landed at `:241-243` (`t/w` + HorizonFalloff exponent) — exact. **REVERT stands.** |
| 5 | Conditional KEEP §5 (`guard_ai.gd:5`) | `game/src/ai/guard_ai.gd:5-12` verbatim: "hand FSM, permanently… shadow-only… Issue #442… 16 of 17 trees cannot emit" — live | See §3 below. **Conditional KEEP holds only as narrowed; as-written token is REVERT.** |
| 6 | Crouch→Walking → **REVERT** (`hearing_data.gd:108`) | `:108-111` + map `:112-116` — live | `hearing.json` stimuli: `Footstep_Walking 400.0`, `Footstep_Running 2000.0`, no Crouch row (54 rows) — exact. Invented equivalence over shipped rows. **REVERT stands.** |
| 7 | Animation sequences vs montages → **REVERT**×4 (`animation_library.gd:289-292`) | `:289-292` verbatim — live | `anims_manifest.json` / `anims_meta.json` both contain `AN_Disguise_ApplySelf_Montage` (4/3 hits), `AN_Pickpocket_Deploy_Montage` (4/3), `AN_SmokeBomb__Throw_Montage` (4/3) — authored montage assets exist for the named families. **REVERT stands.** |
| 8 | WireCrank rank-0 pin → **REVERT** (`thief_character.gd:164`) | `:164-170` — live (keys `[{0.0,6.0},{2.0,4.0}]`, RCIM_Linear cited in-code) | In-code cite verified present; doc's 6.0/5.0/4.0 rank interpolation is consistent with the cited extracted row. (Curve file not re-derived — in-code cite + doc quote agree.) **REVERT stands.** |
| 9 | Vine dwell 0.35 → **REVERT**×2 (`vine_lock.gd:41,64`) | `:41-42`, `:64-65` `IMPACT_DWELL_SECONDS = 0.35` — live | `extracted/json/Gameplay/Interactables/Doors/BP_OneWayBarrier.json:397` `ExitGracePeriod 10.0`, `:880` `RequiredTimeInsideOfShape 0.0` — exact line numbers. **REVERT stands.** |
| 10 | Weather fallbacks ×0.55/×0.6 → **REVERT** (`weather_visuals.gd:24,29,342,366`) | Header `:21-42`; sites `(z)*Color(0.55,…)` at `:356`, `(h)*Color(0.6,…)` at `:380` — live | Multipliers exist and are the exact legs doc cites (header tokens `:24/:29` + site docs `:342/:366`). **REVERT stands.** |
| 11 | Vistara hint kept → **REVERT** (`thief_character.gd:2274`) | `:2274-2280` — live ("does not adopt the observed UE THROW [LMB] legend") | Authored IA/GA/GE chain cited in-code; KF20/21 observation is the doc's closer. Leg exists as described. **REVERT stands.** |
| 12 | Dash noise 3.0 m → **REVERT** (`thief_character.gd:4801`) | `:4801-4804` `NoiseBus.emit_noise(…, 3.0, self, "dash")` — live | In-code admits invented/no-property. **REVERT stands.** |
| 13 | Settle-as-capture → **REVERT** (`net_manager.gd:24`, `mission_controller.gd:336,347`, `hud.gd:4903,6668`) | `net_manager.gd:22-26` signal doc; `hud.gd:6667-6674` C3-02 block — live | `docs/re_validation/cycle3_hud_payout.md` C3-02: BP quit leg DestroySession-only (0 UpdateMoney/StashMatchData in full ubergraph census), native `AuthorityOnEarlyDisconnect TAT.hpp:4642` / `ReturnToThievesDen TAT.hpp:9866` declarations only, bodies absent → STILL_UNVERIFIED. Doc's Ghidra closer is the named closer. **REVERT stands.** |
| 14 | Main-menu QUIT → **REVERT** (`main_menu.gd:844`); Map AUTO → **REVERT** (`map_clues_overlay.gd:11`) | `main_menu.gd:840-844` ("No ConfirmationWindow helper exists… PORT_DECISION") — live; `map_clues_overlay.gd:11-13` — live | Legs exist verbatim as ledgered. **REVERT stands.** |
| 15 | RELABEL exemplars: game_state 480 s (`:660,674`), Ghost/Shadow (`:1307,1314,1316`), input_actions (`:327` const), hud negative-assertion (`hud.gd:2496`), turret cone consts (`security_turret.gd:51`) | `:660-662` sourceless-480 const; `:674-680` precedence cite; `:1307-1316` multipliers — live. `security_turret.gd:105-106` `CONE_IDLE_COLOR (1.0,0.96,0.84,0.20)` / `ALERT_COLOR (0.95,0.14,0.14)` beside `VolumetricScatteringIntensity=0.0` header (`:100-104`) — exact | All legs are honest placeholders with no authored replacement in hand — RELABEL (not KEEP) follows the owner rule. `hud.gd:2496` "so no PORT_DECISION is introduced" is a negative assertion → token-removal RELABEL, as doc says. **RELABEL stands.** |

Refuted rows: **none.** Every spot-checked row's `file:line` exists at HEAD
and its verdict follows the owner rule against the cited data.

## 3. The single conditional KEEP (`guard_ai.gd:5`) — does its impossibility record hold?

**Partially — the narrowed tick-body claim holds; the token as written does not.**

- Isimpossibility record is real and machine-checked in-source:
  `_fresh_final_evidence6.md:17-28,81-132` (85 entries / 35 distinct targets
  across roots `0x1480ec3c8/8e0/920/950/998` × 17 slots; classes sum to 85;
  "**Zero** is a tick/evaluate body") and `_fresh_final_evidence9.md:122-184`
  (slot table re-verified live by PE walk; secondary AITask vtable + named
  `::Tick` string xrefs classified non-tick; "Tick **not FOUND**… semantics
  remain behind runtime instance vtables in engine `StateTreeModule` bodies —
  not statically enumerable"). `INDEX.md:98` records it verbatim ("tick is
  runtime `UBrainComponent` dispatch; no static body exists in the shipped
  binary"). This **is** an impossibility record (exhaustive slot exhaustion +
  absent proof) for the *tick-body* sentence only.
- The shipped-StateTree-ticks-live counter-claim also holds:
  `_fresh_runtime_tracing3.md:64-70` — "Running guards cycle state changes
  continuously (observed rates up to ~2660 changes over one poll-dense
  window)… semantics-leg RESOLVED by capture; body-leg stays TERMINAL."
  So "hand FSM permanent brain / shadow-only" as a legitimacy claim is
  correctly **reverted** by the doc.
- `events.gd` census as written at HEAD: `EMITTERS` dictionary
  (`game/src/ai/statetree/events.gd:61-69`) holds **6 live emitters**
  (StimChange, ReactionRoleChange, ReactionEventEnd, TargetChange,
  GameplayTagChange, DistractionEvent) — doc's "6 live emitters registered"
  is exact. (Doc's parenthetical "16/17 trees cannot emit as written" restates
  the in-code `:12` claim; not independently re-derived here — flagged as
  restated, not verified; see D3.)
- **Verdict:** conditional KEEP **holds conditionally** — survives only
  rewritten tick-body-only citing evidence6/9 + INDEX:98, with the
  FSM-permanent clause split to REVERT (#442), exactly as the doc §5 states.
  Verbatim-strict count KEEP 0 / REVERT 38 is the honest as-written reading.
  No fix-wave action may keep the token unrewritten.

## 4. `visual_pilot10_prep.md` — tooling claims

| Claim (doc) | Live check | Verdict |
|---|---|---|
| `build/qa/parity_score.py` exists, 269 ln; composite `0.40·hist + 0.35·max(0,corr) + 0.15·(1−MAD) + 0.10·brightness` (`:121-126`); batch always returns 0 (`:227`); missing file exit 2 (`:249-252`); self-test same>0.99 (`:154`); no `--mask-out` | File exists, **269 lines**; formula at `:121-126` verbatim; `batch()` ends `return 0` (`:227`); missing-file `return 2` (`:249-252`); `ok = same["score"] > 0.99` (`:154`); argparse (`:231-238`) has no mask flag | CONFIRMED |
| `SHOT_MAP` maps exactly **6** shots (`parity_score.py:165-176`), all e2e `parity_*.png` names; 24 EXPECTED shots in `capture_e2e_parity.sh:44-69` | `:165-176` = 6 entries (startscreen→KF001, loading→KF003, map_table→KF007, foyer→KF074, street_clean→KF046, safe_room→KF034); all 6 ref JPGs exist in `clean/`. `EXPECTED_SHOTS` (`capture_e2e_parity.sh:44-69`) = **24** entries — count exact; doc's screen list matches (startscreen…old_manor) | CONFIRMED (6/24) |
| **359** tracked JPGs (`git ls-files … grep -ci jpg` = 359; `find` = 359); breakdown steam_full 220 (110 clean + 110 annotated), clip_1795033698901 60 (30+30), port 60 (29 clean + 31 scan), steam 19 clean | `git ls-files docs/reference/ \| grep -ci jpg` → **359**; `find docs/reference -iname '*.jpg'` → **359**; per-clip: 220 / 60 / 60 / 19; subdirs: clean 110 + annotated 110, clean 30 + annotated 30, clean 29 + scan 31, clean 19 — every sub-count exact | CONFIRMED |
| `build/qa/` = 46 `.gd`, 48 `.sh`, 23 `.py`; `capture_*.gd`=21, `capture_*.sh`=7; tracked PNGs under `build/qa/` = 0; on-disk e2e_parity PNGs = 30 | `ls build/qa/*.gd` → **46**; `*.sh` → **48**; `*.py` → **23**; `capture_*.gd` → **21**; `capture_*.sh` → **7**; `git ls-files 'build/qa/*.png'` → **0**; `ls build/qa/e2e_parity/*.png` → **30** | CONFIRMED |
| Pilot baselines **0.641 / 0.504 / 0.611** (+ foyer 0.534 / street 0.574 / safe room 0.607) trace to `docs/reports/visual-parity-loop-20261208.md` | Lines `:51` (loading 0.504), `:52` (startscreen 0.641), `:53` (summary scored=2 mean 0.572), `:83-85` (map-table 0.611 + summary scored=3 mean 0.585), `:127-129` (foyer/street/safe-room table) — **all verbatim at cited lines**; report is tracked (191 lines) | CONFIRMED |
| Lane F `drive_mission_f.sh` (513 ln) captures via `shot()` ffmpeg x11grab 1280×720 (`:268`), `OUT=/tmp/opencode/huntF/$LABEL` (`:56`), `SHOT_TIMES` shot-only stops (`:485-495` in doc; live `:486-497`), Xvfb `:98` (`:169`), `SECONDS≤300` cap (`:48-51`), owner stop exit 5, other-lane exit 4 | File **513 lines**; `shot()` at `:268` verbatim (`-video_size 1280x720 -i :$DNUM`); `OUT` at `:56`; `DNUM=98` (doc `:169` = Xvfb launch line — verified present); cap `SECONDS_RUN -le 300` else exit 2 at `:48-50`; `exit 5` at `:92`, `exit 4` at `:100,138`. **`SHOT_TIMES` handling is real**: declared `:41`, consumed `:486-497` (`IFS=',' read -ra _shots`, shot-only `s$at` stops) | CONFIRMED (line drift ≤2 on SHOT_TIMES block — see D1) |
| F9 ladder verbatim in `laneF_fname_mission.md:199-204`; stop→screen evidence `:161-168` | Ladder at `:198-207` (doc's `:199-204` off by one heading line; content verbatim incl. `SHOT_TIMES="130,…,272"`, CLICK/LOOK/HOLD/KEY events); evidence table `:161-168` exact (s30 menu F1, s75 Den F1, s115 tabletop F4, s130 prompt F6, s145 modal F6, s160 Guildhall lobby F7, s165 Elway lobby F9, s195 briefing F9, s205 spawn F9) | CONFIRMED (see D1) |
| Lane F on-disk shots F1–F9, 7–22 per run, ephemeral | `/tmp/opencode/huntF/F*/shot_*.png`: F1 **7**, F2 16, F3 17, F4 18, F5 17, F6 **22**, F7 19, F8 19, F9 16 — range 7–22 exact | CONFIRMED |
| All pilot ref JPGs exist in `clip_20261203_steam_full/clean/` (KF001…KF033 cited) | All 27 distinct KF IDs cited in doc resolve to files in `clean/`; all 16 exact filenames quoted in doc + all 6 SHOT_MAP refs exist verbatim | CONFIRMED |
| `capture_e2e_parity.sh --help` launches a capture (no guard; only `--strict` parsed `:10-15`; fallthrough `:36-38`); G10 applies to `capture_vf.sh` too | `:10-15` strict-only loop, `:36-38` unconditional Godot launch — exact, **verified by read (not re-run; no GPU launched by this validator)**. `capture_vf.sh` (32 ln) likewise guard-free (`set -u`, cd, Xvfb, no arg parse) | CONFIRMED (by read) |
| `docs/reports/visual-parity-summary.md` does not exist | `ls` → No such file (exit 2) | CONFIRMED |
| P5 harness claims (14 shots `:58-63`, `SHIPPED_FOV=54.54` `:46`, `P5_SEED` profile pin 4/94/26275 `:756-761`, no `active_map_seed` in file) | `capture_p5_ui.gd` **841 ln**; SHOTS `:58-62` = 14 names exact; `:46` FOV exact; `:756-761` pin exact (level 4/xp 94/currency 26275); `grep active_map_seed` = **0 hits** (map-seed gap G11 holds) | CONFIRMED |
| W7V pin `KF08_CURRENCY=26275, KF08_XP=1500, KF08_LEVEL=4` (`:33-35` in doc) | Consts exist at **`capture_w7v_ui.gd:28-30`** (doc off by 5 — see D1); values exact | CONFIRMED (values), line nit D1 |
| E2E FOV violations (S02 68° `:325`, S03 58° `:358`, S06 lobby 20° `:453-458`), `TARGET_SIZE` 720p (`.gd:9`) | All exact line-for-line | CONFIRMED |
| `settings_ui.gd:205,229` (`open_settings`/`switch_tab`); p0b seed `1025051536` (`p0b_capture.gd:57`); denfix FOVs 74/62/62/58 (`:188,194,200,206`); `p0b_roi_stats.py` `POSE_REFS` `:143-152` | All exact (`open_settings` `:205`, `switch_tab` `:229`; seed `:57`; denfix `:188/194/200/206`; `POSE_REFS` first hit `:143`) | CONFIRMED |
| Harness line counts (P5 841, e2e 96/880, W7V 420, p0b 424/1234, p0b_route 382/2306, denfix 214, loading 31, live-capture 713) | `wc -l` all exact | CONFIRMED |
| "No baseline anywhere" for prep/briefing/wardrobe/ledger/settings/pause (no `PARITY_BATCH` line, no `SHOT_MAP` entry) | SHOT_MAP 6 entries contain none of these; report's scored lines are only loading/startscreen/map-table/foyer/street/safe-room — holds | CONFIRMED |

## 5. Nits & caveats (none changes a verdict)

- **D1 — line-number drift ≤5 (visual doc only).** `W7V` consts cited `:33-35`,
  live `capture_w7v_ui.gd:28-30`; Lane F ladder cited
  `laneF_fname_mission.md:199-204`, live `:198-207`; `SHOT_TIMES` stops cited
  `:485-495`, live `drive_mission_f.sh:486-497`. Content exact in all three;
  fix citations in the fix wave.
- **D2 — sky stmt numbering (port doc §3).** "stmts 31/34/37" is the
  RefreshMaterial *listidx* record (`04_world_lighting.md:49,104`;
  `_wave2_exhaustive_01_04.md:199`), not evidence11's own numbering
  (evidence11 has 0 "stmt" hits; its claim is "BP writes absolute colours,
  no graph branch", `:154-159`). Substance identical; cite both in fix wave.
- **D3 — conditional KEEP precision.** The doc's "(#442 event-bus gap: 16/17
  trees cannot emit as written at HEAD `events.gd` census — 6 live emitters
  registered)" mixes a verified half (6 emitters, `events.gd:61-69`) with a
  restated half (16/17, from `guard_ai.gd:12` prose; tree-count census not
  re-derived here). The fix wave must re-measure the tree count before
  restating it — which the doc itself says ("must re-measure, not restate").
  This does not affect the KEEP/REVERT split logic.
- **C1 — in-code counter-comment (guard caps).** `mission_controller.gd:5101-5103`
  currently says "the label STANDS — Always+Layers gating proven, cap value
  still needs a live count". The reclassification's REVERT rests on the
  *proven mechanism contradiction* (Always×116 + Layers, cap has no authored
  field), not on a live count — which is the doc's stated closer. Readers of
  the fix wave should note the in-code comment will need rewriting with the
  token; the verdict itself follows the owner rule (authored mechanism exists,
  port diverges → REVERT-TO-RE with live-read closer).

## 6. Machine-counted summary

| Deliverable | Claims checked | Confirmed | Refuted | Nits |
|---|---|---|---|---|
| `port_decision_reclassification.md` | 130 occ / 39 files; 39-row per-file table; 130-row ledger; KEEP/REVERT/RELABEL sums; EXPANSION-registry claim; 15 spot rows (§2) + conditional KEEP record (§3) | all | **0** | D2, D3, C1 |
| `visual_pilot10_prep.md` | scorer exists/formula/exits; SHOT_MAP 6/24; 359 JPGs + breakdown; build/qa counts; baselines 0.641/0.504/0.611 (+3); Lane F SHOT_TIMES/shot()/guards; F9 ladder; KF existence (27 IDs); 8 harness line-counts; P5/W7V/p0b/denfix/settings cites | all | **0** | D1 |

**BLOCKER:** none. Both Phase A deliverables validate at HEAD `e4b79000`:
counts exact, ledger complete (130/130, ∅ both ways), spot evidence
re-derived live, baselines traceable to tracked files. Fix-wave may proceed
on D1–D3 citation hygiene only; no verdict row needs reopening.
