# Audit2 Save/Load — B1 (Depth-1 fleet lead, persistence)

Scope: `game/src/core/save_system.gd` (2202 lines), payout settle legs
(`mission_controller.gd`, `hud.gd`, `loot_inventory.gd`,
`game_state.gd`), FTUE lifecycle (`main_menu.gd`, `progression.gd`).
Read-only audit at HEAD `4acab3c2`; three Depth-2 leaves (atomicity,
corrupt-preserve, migration) returned in full — no pending UNVERIFIED
sections. UE ground truth: `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` +
`TAT_enums.hpp`, `extracted/json/Gameplay/Tutorial/DA_Tutorial_ThievesDen.json`,
`game/data/generated/project_settings.json:607-608`. Both sides are cited
per finding (port site + dump/schema/test evidence). **B1-NN** numbering.

Headline shape: the port's fail-closed core is sound — atomic
tmp+readback+rename (`save_system.gd:1346-1416`), corrupt quarantine to
`<path>.corrupt-<unix_ts>[-n]` with write-block for the boot
(`:1277-1295`, `:1343-1345`), strict payout normaliser/ledger
(`:619-664`, `:698-723`), two-write outbox settle-on-load (`:1199-1272`).
The defects are at the edges: **one P0-class progression blocker
(B1-01, FIXED in-session — see §Fix), three P1 data-loss edges
(B1-02/03/04), five P1-class missing-UE-field divergences (B1-05…09),
and a tail of P2s.** Counts: **0 P0 open (1 fixed), 8 P1, 12 P2, 6 OK.**

---

## B1-01 (P1→FIXED) FTUE `Complete=2` never written — fresh profile locked out of PLAY

- Port: `save_system.gd:1767-1769` `set_ftue_state(v)` had **zero production
  callers** (grep `set_ftue_state\(` over `game/src`: definition only;
  sole caller was `test_cycle3_hud_cluster.gd:325`). `_defaults:453`
  seeds `ftue_state=0`, and nothing ever changed it.
- Dump/UE: `ETATSavedFtueState{Unstarted=0, InThievesDen=1, Complete=2}`
  (`TAT_enums.hpp:780-785`); storage `FTATPlayerSaveData.FtueState`
  (`TAT.hpp:2137`, struct `@0x80` size 0x2 = `{State, Version}` `:2491-2494`),
  API `SetFtueState`/`GetFtueState` (`TAT.hpp:12312/:12334`); the authored
  only Complete setter is `UTATTutorialAction_SetSavedFtueState`
  (`TAT.hpp:13535-13540`, `NewState` + `OnlyIfLower`) instantiated as
  **DA_Tutorial_ThievesDen action 31** (`extracted/json/Gameplay/Tutorial/
  DA_Tutorial_ThievesDen.json`, `NewState=ETATSavedFtueState::Complete`,
  no `OnlyIfLower` → default false); dump2 live proof `FtueState` byte
  `UTATSaveGame+0x160` poked 2→1 streams the FTUE overlay
  (`docs/loop/dump2/REPORT.md:131,193-194`).
- Consequence: `main_menu.gd:_apply_play_button_visibility` (decoded
  BPUI_MainMenu `UpdatePlayButtonVisibility`) shows PLAY iff
  `ftue_state!=0 OR ShowNormalPlayIfTutorialUnstarted`; shipped flags are
  both `"False"` (`project_settings.json:607-608`) → PLAY collapsed for
  every fresh profile, forever. Tutorial forcibly completable only via
  test.
- Fix landed in-session (see §Fix): `_mark_ftue_complete_if_tutorial()`
  in `mission_controller._finish_run` (victory axis only), gated on
  `active_map_id=="ftue"` / `active_mission_id=="Mission.Tutorial.Single"`.

## B1-02 (P1) Root `{}` object silently becomes a fresh profile **with write-back**

- Port: `save_system.gd:1238` accepts any Dictionary root; `_merge_validated({})`
  no-ops (`:560-566`); `_defaults()` (seeded at `_ready:255`) supplies
  `currency=5000` (`:447`), starters (`:439-441`), `ftue_state=0` (`:453`);
  migration flags default `false` → `_migrate_progression` etc. return
  `true` → `write_save()` overwrites `{}` same boot (`:1270-1271`).
  No quarantine, no signal, no `push_error` — contrast the
  `not_an_object` path (`:1239,1245-1247`) which quarantines + blocks writes.
- Dump/test: UE `UOSESaveGame`/`UTATSaveGame` (`TAT.hpp:12283`) has no
  empty-root concept; a zeroed struct is a fresh profile there too, but
  the port case is a *truncated real profile* (external wipe/cloud
  placeholder/manual `{}`) — indistinguishable from fresh intent.
  `test_t02_save_integrity.gd:250-263` pins only `!has_load_failure` +
  file-exists; **no test pins the write-back consequence.**
- Fix shape: treat `{}` (or a Dictionary missing `save_schema` AND
  `currency` AND `xp`) as `not_an_object`-class: quarantine + block.
  Needs a lead decision — a genuinely new profile never writes `{}`.

## B1-03 (P1) Forward-version save silently downgraded to v8 shape under a retained `save_schema=99` stamp

- Port: no `> SAVE_SCHEMA_VERSION` refusal anywhere. `_merge_into:563-566`
  drops unknown root/settings/loadout keys (schema = `_defaults()`);
  payout unknowns dropped by `_normalise_payout:619-664`;
  `_migrate_save_schema:1170-1174` only stamps upward (`if < 8`), so the
  `99` stamp survives while the data beneath is v8. First `write_save()`
  (`:1362` serializes live `data` only) permanently destroys newer keys;
  a re-upgrade then reads v8 data believing it is v99. Sub-schema stamps
  are worse: `settings_schema→2` (`:1050`), `personal_quest_schema→1`
  (`:996`), `progression_schema→1` (`:1016`), `unlock_ids_schema→1`
  (`:1107`) overwrite newer values whenever their `*_migrated` flag is
  false — only `_ensure_personal_quest:936-938` keeps newer ints.
- Dump/test: UE serializes `FTATPlayerSaveData` (`TAT.hpp:2133-2137`);
  unknown-field tolerance is engine-side, but the port's *retained false
  stamp* has no UE analogue. `test_w7s_loot_save.gd` 90.40 (`:657-664`)
  pins stamp retention only; **no 99→load→write round-trip test exists**
  (the refusal feature does not exist).
- Fix shape: fail-closed refuse/quarantine when `save_schema >
  SAVE_SCHEMA_VERSION` (mirror corrupt path), or preserve unknown keys
  verbatim through load→write. Pick one; do not keep the silent hybrid.

## B1-04 (P1) Dead legacy-loadout migration branches — flat/array saves silently reset

- Port: `_ensure_defaults:890-911` handles Array shape (works, special-cased
  at `:594-595`), flat `thief_id` dict (`:895-902`), and root `loadout`
  (`:903-907`). But `_merge_into:588-593/:563-566` drops both flat fields
  (child schema `{spider,chameleon}` only) and root `loadout` as unknown
  keys **before** `_ensure_defaults` ever sees them — only the Array shape
  survives the merge. A real legacy flat/`loadout` save resets to
  `_default_loadout()` (`:908-911`) with no warning.
- Dump/test: UE `FTATCharacterLoadout` gear/ability/outfit triples
  (`TAT.hpp:748-750`) are per-character in `FTATCharacterProgression`
  (`:738-751`); the port's per-thief dict is the right destination, the
  legacy *ingress* is what's dead. **No test covers any of the three
  shapes** (W6U2.51-52 in `test_w6u2_catalog.gd` cover per-thief ids only).
- Fix shape: special-case `loadout`/flat ingress in `_merge_into`
  (like `equipped_loadout` `:594-595`) or delete the dead branches +
  add a load-path test proving the reset is at least loud.

## B1-05 (P1) UE profile fields with no port counterpart — selected character, per-character progression, stash inventory

- Dump: `FTATPlayerSaveData` (`TAT.hpp:2133-2137`) =
  `SelectedCharacter` (ETATCharacter, `:205-210` enum) +
  `PlayerProgression` (`FTATPlayerProgression:2120-2130`:
  `XP`, `Money @0x0C`, `Contracts[]`, `LastActiveContract`,
  `UnlockedContent[]`, `SeenUnlockableContent[]`,
  `CharacterProgression[]`, `SelectedDifficulty`) + `FtueState`.
  Per-character: `FTATCharacterProgression` (`:738-751`) carries
  `MatchCount`, `UpgradeCurrencies`, `UnlockedUpgrades`,
  `EquippedUpgrades`, `Loot` (`FTATSavedLootInventory{Stacks}` `:2498-2500`),
  three `FTATCharacterLoadout`s, `BadgesTowardNextRank`.
- Port: **no `selected_character`/`last_active_*`/`seen_unlock*`/
  `current_level_xp`/`match_count` keys exist** (`save_system.gd`
  grep = 0 hits). Selected thief is per-deploy `GameState.thief_id`;
  unlocks are the port's own tool/perk/cosmetic lists; stashed loot stack
  is a scalar `stashed_loot_value` (`game_state.gd:139`), never persisted
  as stacks. This is a port-shaped economy, not a parity gap per se —
  flagged because any future UE-save import/divergence claim must not
  cite field equivalence. **UNVERIFIED** whether shipped UE persists
  `SelectedCharacter` across boots (CDO default undumped).

## B1-06 (P1) `FTATPlayerExperience.Level`/`CurrentLevelXP` dropped — port derives level from cumulative XP

- Dump: `FTATPlayerExperience{XP, Level, CurrentLevelXP}` (`TAT.hpp:2033-2039`)
  — three authoritative int32s. Port: cumulative `xp` + derived `level`
  (`save_system.gd:436-437`); `_sync_level_from_xp:1025-1032` overwrites
  stored `level` every load (`level_for_xp`, cap 25 `:1737`); zero
  `current_level_xp` references. UE states where `Level != f(XP)`
  (bonus/admin levels, curve changes) collapse; in-level progress not
  backed by cumulative XP is unrepresentable. Documented `:1021-1024`
  for the inflation fix; the `CurrentLevelXP` loss is the unflagged part.
  XP also clamped to 1,000,000 (`:39,:1027`) vs UE int32.
- Test: curve tests only (`test_w9_progression.gd:661-697`); **no test
  for `_sync_level_from_xp` semantics.**

## B1-07 (P1) No fsync — power-loss durability rests on page cache; `flush()` only (`save_system.gd:1364`)

- Port: tmp write → `f.flush()` (`:1364`) → readback verify (`:1377-1408`)
  → `rename_absolute` (`:1409`). Readback proves the page-cache copy, not
  disk. Power loss can lose the rename entirely: stage-write lost =
  payout never settles (money gone, consistent); apply-write lost with
  stage durable = re-bank deduped by ledger (`:1943-1955`, no double-pay);
  both lost = consistent no-pay. Worst case is *silent payout loss*, never
  corruption or double-pay — hence P1 not P0. UE side declares
  `UpdateMoney(int32)` (`TAT.hpp:12307`) with no visible fsync contract
  either (body undumped). **No in-process test can cover this; none claims to.**

## B1-08 (P1) `purchase_item` reports success on failed write (`save_system.gd:2038-2039`) and blind internal setters (P2 tail)

- Port: `purchase_item` deducts currency + appends unlock, calls bare
  `write_save()`, returns `true` unconditionally; `ledger_ui.gd:1113-1119`
  trusts it (sound + refresh). Failed write = charge/unlock memory-only,
  vanish on restart unless an incidental later write rescues them.
  Same blind pattern (P2): `set_player_name:278`, `add_currency:1752`,
  `set_ftue_state:1769` (void — note: the new B1-01 caller inherits this),
  PQ setters `:2128/:2146/:2178` (report success/count regardless),
  `record_contract_complete:1582` (XP row can fail while bank reports
  `persisted=true` — `mission_controller` push_error covers bank only),
  `input_rebinder.persist()` returns true if the method merely exists.
  **No purchase-with-failed-write test.**

## B1-09 (P1) No player-facing corrupt-save recovery UI — T05 surface unbuilt

- Port: `load_failed` signal (`:188`) emitted `:1295`; doc promise
  "T05 renders it and offers the backup" (`:181`) unfulfilled — grep of
  `game/src` finds **no `connect` to `load_failed`** and no
  `has_load_failure`/`get_load_failure` consumer except
  `main_menu.gd:940-943` (early-return leaving rows untouched, unexplained).
  Player reality: `push_error` log only, defaults live, every write
  refused (`:1344`) while most callers ignore the `ERR_FILE_CORRUPT`
  return — progress *appears* to save and doesn't. Next boot the file is
  gone (quarantined), fresh profile silently starts, `.corrupt-*` backup
  orphaned with no UI pointer. Recovery needs manual file surgery.
- Test: `test_cycle3_hud_cluster.gd:407-417` pins row visibility only;
  T02-01 connects the signal in-test (`test_t02_save_integrity.gd:119`).
  **NO TEST and no code for a recovery surface.**

---

## P2 tail (each: port site — evidence — test)

1. **Single shared `TMP_PATH`** (`:9`, `:238-239`): two processes on one
   `user://` collide (truncate/readback-mismatch, last-rename-wins). No
   concurrency test. Single autoload + fully synchronous `write_save`
   (no `await`/signal inside) ⇒ in-process interleaving impossible today;
   latent — any future `await` inside breaks it silently.
2. **`{}`-adjacent defaults mint**: `_ensure_defaults:855-858` backfills
   missing `currency` with 5000 (`:447`) **before** `_migrate_progression`
   (`:1014`) ever sees it — a veteran save missing the key bypasses the
   no-contracts guard entirely. NO TEST.
3. **Starter re-grant every load** (`:872-887`, no flag): tools/perks/
   cosmetics silently restored if absent. Currently harmless (no
   production erase path exists — `purchase_item` append-only `:2030-2037`)
   but masks truncated-list corruption and becomes a bug the day a
   consume/revoke feature ships. NO TEST deletes a starter + reloads.
4. **`_migrate_progression` false-positive cohort** (`:1012-1015`): guard
   proxies "new profile" with "no completed contracts", but free-play /
   incomplete / Cleanout runs write no row (`:1484-1497`) — a pre-W9
   free-play-only spender below 5000 is topped up on first post-W9 load;
   the `:1004-1005` comment overclaims. Flag always stamped (`:1016-1017`,
   pinned `test_w9_progression.gd` W9.5b). Bounded one-time 5000.
5. **Migration-write failure discarded** (`:1271`, settle result discarded
   `:1199-1200`): disk flags stay stale → migrations re-run next load
   (idempotent; `_migrate_progression` re-tops-up from unchanged disk —
   bounded, no cumulation). Missing-file branch (`:1213-1219`) ignores all
   migrate returns and skips 3 migrates (benign: defaults pre-shape).
   `_ensure_defaults` normalizations never set `migrated` — persist only
   piggybacking on another write, re-applied each load meanwhile.
6. **Wrong-typed scalars filtered silently** (`_merge_into:599-602`):
   `"currency":"bad"` ignored → keeps live/default 5000; no crash
   (`_sync_level_from_xp int(raw):1027` unreachable for file-loaded xp),
   no signal. Merge has **no range bounds** on scalars (negative/huge
   currency accepted; only xp clamped); array elements unvalidated at
   merge (`:597-598`). NO TEST for wrong-typed root scalars via load.
7. **Quarantine copy-fallback weak verify** (`:1320-1326`): after copy,
   only `file_exists(target)` — no byte/length check (contrast write
   readback `:1393`); short copy + `remove_absolute(source)` deletes the
   original ⇒ truncated evidence. Remove result ignored. >99 same-second
   collisions → `backup_path=""`, original kept, writes blocked (correct
   fail-closed). Unreadable-file and 0-byte shapes: NO TEST fixtures.
8. **Sub-schema downgrades** (see B1-03): the four `:996/:1016/:1050/:1107`
   unconditional stamps.
9. **`_load_failed` reset seam** (`:1210`): only `_ready:256` calls
   `load_save()` in production, so the flag never resets mid-boot
   (correct). A QA/test second `load_save()` overlays file onto **live**
   data (never reset to `_defaults()` outside `_ready`) → hybrid state +
   mid-session settle (`:1272`). Suites poke `_load_failed` directly,
   bypassing load. NO TEST for corrupt→good reload re-enabling writes.
10. **Personal-quest write fan-out perf**: `record()` = 1 write/fact + owl
    + stage (`:2128/:2146/:2178`), up to N+2 full-file synchronous writes
    per beat on the main thread, mid-mission capable via note-read
    (`personal_quest_spawner.gd:491-492`). Safe (separate stack), slow.
11. **HUD quit settle discards payout errors** (`hud.gd:6656-6659` returns
    only applied/banked; `_quit_to_desktop:6681-6684` ignores persisted):
    failed stage+apply loses the payout silently on the quit leg —
    mission-controller legs at least `push_error` (`:6879-6885`).
12. **FTUE zero-default assumed** (`:450-453`): CDO/initial-save default
    undumped; pre-C3-04 saves missing the key re-show tutorial state.
    Dump2 live byte was `2` on the capture profile (`REPORT.md:193`) —
    consistent with a post-FTUE profile, not a fresh-default proof.

## OK / verified-clean (both sides)

- **Atomicity core**: tmp+readback(verify bytes + parse-object)+rename,
  nothing renamed on bad write (`:1346-1416`); orphan `.tmp` never read
  (`:1212`). Linux `rename(2)` replace-target semantics correct — no
  remove-first window. Covered: `test_t02_save_integrity.gd` T02-04/05/06.
- **Outbox exactly-once**: stage(`:1905`) → ledger-append(`:1850`) →
  apply-write(`:1855`); gap contains only plain assignments +
  `push_warning` (`:770`, no signal emission) ⇒ no handler can interleave
  in-process; even a hypothetical stray write settles as duplicate-clear
  (`:1943-1955`), never double-pay. `mission_ready` (`mission_controller.gd:1445`)
  has no writing handler (loading_screen only). Covered:
  `test_payout_loadpath.gd`, `test_payout_guards_07.gd`,
  `test_w7s_loot_save.gd` (90.x incl. A→B→A replay `:274-283`).
- **Settle legs, all routes** (C3-02): escape/capture/timeout via
  `_finish_run` (`mission_controller.gd:6855-6945`, bank at `:6878`),
  client host-loss settle-as-capture (`:345-349`, PORT_DECISION — UE
  `AuthorityOnEarlyDisconnect` `TAT.hpp:4642` + `ReturnToThievesDen`
  `:9866` declarations only, **STILL_UNVERIFIED**; B4 audit same verdict),
  host peer-disconnect despawn-only (pinned `test_cycle3_hud_cluster.gd:302-309`),
  HUD abandon→Den (`hud.gd:6640-6666`), HUD Quit-To-Desktop + WM-close
  (`hud.gd:4901-4904`, `:6681-6684`). Bare `get_tree().quit()` sites are
  menu (`main_menu.gd:855`, pre-run, correct) and review-mode tooling
  (`review_mode.gd:215/228/232/324`, no run state). `loot_run_id` =
  map+unix+serial+per-process token (`game_state.gd:394-404`) —
  restart-safe; claimed-id fallback (`loot_inventory.gd:539-561`) prevents
  HUD/MC double-claim. `record_contract_complete` FTUE one-time credit is
  derived from pre-row completion emptiness (`save_system.gd:1503-1504`),
  not the persisted `ftue_state` — no aliasing bug.
- **Corrupt funnel** (except `{}` — B1-02): unreadable/empty/parse-error/
  non-object all quarantine-first (`:1278`), `_load_failed=true` (`:1279`),
  defaults live, writes refused boot-wide (`:1343-1345`); signal emitted
  once (`:1295`). Covered: T02-01/02, `test_audio_save_wave2.gd` W2SAV7-10,
  `run_tests.gd` block 49. Quarantine naming collision loop to 99 is
  fail-closed (`:1310-1311`).
- **Payout normaliser mint-proof**: unknown keys dropped, all values
  type-coerced + bounded (`:619-664`); blank match_id rejected loudly +
  counted (`:1800-1812`); ledger 128-ring eviction counted + warned
  (`:719-722`, `:767-771`) — the eviction re-bank window is a documented
  port invention (no UE ledger exists — `UTATSaveGame` has no match-id
  state, `TAT.hpp:12283-12345`), labelled at `:19-28`.

## UE field divergence summary (B1-05/06 detail)

| UE (`TAT.hpp`) | Port (`save_system.gd`) | Gap |
|---|---|---|
| `SelectedCharacter` `:2135` | none (per-deploy `thief_id`) | not persisted |
| `Money int32 :2123` (`UpdateMoney:12307`) | `currency` int, floor/clamp only in migration (`:447,:1014`); `add_currency:1746-1752` unbounded, no production caller | int32 overflow unguarded |
| `XP/Level/CurrentLevelXP :2033-2039` | cumulative `xp` + derived `level` | B1-06 |
| `Contracts[] {Tag,State} :2125,:919-924` | `completed_contracts` order→{best_score,ghost} (`:1505-1510`) | port-shaped; state axis absent |
| `UnlockedContent/SeenUnlockableContent[] :2127-2128` | `unlocked_tools/perks/cosmetics` | seen-axis absent |
| `CharacterProgression[] :2129` (match count, upgrades, loot stacks, loadouts ` :738-751`) | flattened scalars + per-thief loadout dict | B1-05; badges/match-count absent |
| `FtueState{State,Version} :2137,:2491-2494` | `ftue_state` int 0..2, **no Version byte** | ftue_version absent — a future FTUE schema bump has nowhere to land |
| `FTATUXSettings{ShowHUDIcons} :4070-4074`, `_uxSaveData :12302` | folded into `settings{}` | cosmetic only |

## §Fix — B1-01 landed in-session (test-first, not committed)

- New `game/tests/test_cycle4_ftue_transition.gd` (9 checks): drives the
  **real** `mission_controller._finish_run("escape")` on a staged FTUE run
  (`active_map_id="ftue"`, `Mission.Tutorial.Single`, order 0 — the exact
  `main_menu._start_tutorial_mission` staging), completes objectives via
  the production `GameState.mark_objective_done()` completer, asserts
  `get_ftue_state()==2` + PLAY visible under shipped flags; negative legs:
  capture, incomplete-escape, non-tutorial victory. No direct
  `set_ftue_state` call anywhere in the test.
- **RED (pre-fix)**: `FAIL: [c4ftue] C4-FTUE ftue_state=0 after successful
  FTUE escape (want 2)` + `FAIL: [c4ftue] C4-FTUE PLAY visible=false
  ftue_state=0 (want true/2)` — `CYCLE4_FTUE_TRANSITION FAIL fails=2 checks=9`.
  (Staging gotcha, kept in test comments: in-tree MC autostarts a run and
  re-stages `mission_objectives` per frame, so completion is applied
  synchronously immediately before `_finish_run`.)
- Wiring (`mission_controller.gd`): in `_finish_run`'s escape branch,
  `if objectives_done: _mark_ftue_complete_if_tutorial()` right after the
  `victory`/`escaped` state set; helper gates on tutorial identity and
  calls `SaveSystem.set_ftue_state(2)`. Comment cites DA_Tutorial_ThievesDen
  action 31. Coop-resolved client leg intentionally untouched (host owns
  the run; a co-op FTUE client would need the same call — no FTUE co-op
  evidence exists, flagged not fixed).
- **GREEN**: `CYCLE4_FTUE_TRANSITION PASS fails=0 checks=9`;
  `CYCLE3_HUD_CLUSTER PASS fails=0 checks=42`;
  `PAYOUT_LOADPATH PASS fails=0 checks=17`,
  `PAYOUT_GUARDS_07 PASS fails=0 checks=24`; T02 save-integrity (suite 92,
  hosted — `extends RefCounted`, not standalone-runnable) `problems=0`
  via a throwaway host probe (probe deleted after). At fix time
  `check_scripts_compile.gd` read `scripts checked: 635, broken: 0`;
  a later re-run read `641, broken: 2` — both broken files are other
  sessions' dirty work (`thief_character.gd` input refactor;
  `test_cycle4_c10_settings.gd`), neither is a B1 file; the transient
  `save_system.gd` parse error seen mid-window also resolved to another
  session's in-flight edit. `gdstyle check` exit 0 (warnings only,
  pre-existing class-size noise); `gdstyle fmt` + `gdformat --check`
  clean on both touched files after formatting the new test.
  The FTUE hunk touches only the victory branch after
  `record_contract_complete`, no payout path.
- Note: `mission_controller.gd` also carries an unrelated foreign hunk
  (RESPAWN_HOLD_S Cycle-4 W-1 comment relabel, lines ~7049-7055) from
  another session's staged work — not B1's, left untouched.
