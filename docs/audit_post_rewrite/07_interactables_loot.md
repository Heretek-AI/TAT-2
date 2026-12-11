# 07 — Interactables, loot, mission payout/GameState (post-rewrite audit)

- Repo: `heretek-ai/tat-2`, branch `rewrite`, HEAD `18d721b8` (base `db3ee7f2`), plus
  uncommitted working-tree diffs noted per-row. Read/grep/`git show` only — no make/Godot/gates run.
- Tags: `REWRITE_REGRESSION | PARSER_DEFECT | INVENTED_LOGIC | BROKEN | STUB_OR_NOOP | UNVERIFIED_PORT_DECISION | TECH_DEBT | BAD_TEST_OR_GATE`.
- Severity: P0 = breaks load/save/money on shipped paths; P1 = wrong payout/content on reachable paths;
  P2 = dormant, cosmetic, label, or documented-skip debt.
- **FINAL (all 5 Depth-2 lanes returned, Lead-verified, appended below):** interim table first
  (Wave-1 deadline compile, Lead direct verification), then Lane 2 / Lane 4 / Lane 1 / Lane 5 /
  Lane 3 follow-ups in return order, then final consolidated counts. Authoritative counts are the
  **Final consolidated counts** table at the end (interim counts superseded). Rows marked
  *(carried)* are from `docs/audit_line_by_line/07_interactables_loot.md` (HEAD `4780b4c7`) and were
  only spot-re-verified where stated; treat un-spot-checked carried rows as provisional.

| Location | Tag | Sev | Evidence vs UE5/KF or UNVERIFIED — NEEDS UE5 DUMP | Fix |
|---|---|---|---|---|
| `game/src/interact/swinging_door.gd:25`, `game/src/interact/loot_container.gd:26`, `game/src/missions/mission_controller.gd:24` (all at HEAD `18d721b8`) | REWRITE_REGRESSION | P0 | `git show 18d721b8 --stat`: `lockable_door.gd` (368 lines) + `.uid` deleted, `lockpick_table.gd` created. But at HEAD all three consumers still `preload("res://src/interact/lockable_door.gd")` (`git show HEAD:…`) — a file that no longer exists, so HEAD alone fails to compile/load those scripts. The fix (preload `lockpick_table.gd`) exists only as **uncommitted working-tree diff** (`git diff HEAD`: exactly these 3 one-line preload swaps + `swinging_door.gd:627` pivot-guard removal). | Commit the working-tree preload swaps as their own fix commit; add a gate grep: no `preload`/`load` may reference a deleted path. Do not merge HEAD `18d721b8` without them. |
| `game/src/core/save_system.gd:1704-1725` (`bank_payout`) + `game/src/interact/loot_inventory.gd:475-478` (`build_payout` reward gate) | BROKEN | P1 | Free-play haul banking is fixed (verified-clean below), but the KF104 **£1,000 reward** is still gated out for free play: `reward` is set only when `outcome=="escape" and complete and GameState.run_credits_contract()`. KF104 (Contract Inactive): `+£1,000`, Total Haul £4,635 = £2,845 + £790 + £1,000 (`save_system.gd` comment + audit07 row 1, `BREAKDOWN.md:219`). A Contract-Inactive escape therefore banks haul-minus-reward. Whether `run_credits_contract()` is false in free play was not re-traced this pass — pending Lane 4. | If free play must not credit a contract, source the KF104 £1,000 separately (No-Contract reward row) or prove from dump/footage that the £1,000 is not free-play currency; add a KF104-arithmetic regression test (currency delta == H + 1000). |
| `game/src/interact/loot_inventory.gd:107-114` (`kept_ratio`) + `tools/parse_settings.py:435-436` | UNVERIFIED_PORT_DECISION | P1 | Ratios are now honestly labelled PORT_DECISION in code (verified), but remain producer-hard-coded (`kept_on_escape 1.0`, `kept_on_capture 0.0`); KF104 proves only the escape branch. Every non-escape (timeout/collapse/capture) banks only `stashed` on this invention. UNVERIFIED — NEEDS UE5 DUMP (`BP_TATGameState`/PostMatch structs) or a second captured failure ending. | Source the keep rule from dump or keep the label and record `outcome` faithfully (capture mislabel is fixed — see verified-clean); never quote ratios as authored. |
| `game/src/devices/goo_pipe.gd:382` → `game/src/interact/slip_puddle.gd:43-51` (`setup(pos, null, …)`) | BROKEN | P1 | Verified at HEAD: pipe puddles spawn with `light_probe = null`, so `short_circuit_lights` never runs and `inhibited_count` is always 0 for the ~135 authored pipes — the authored inhibitor (1.5 m search / 30 s, `slip_puddle.gd:24-25`) is dead on this path, while player-thrown sap passes a probe. Same puddle, different behaviour by source. (Carried from audit07; line re-verified at HEAD.) | Pass the live `light_probe` into pipe-puddle setup; add a headless test that a pipe puddle inhibits lights in radius. |
| `game/src/interact/swinging_door.gd:215-219` (HEAD `configure`, unpickable-door exclusion) vs `game/src/interact/loot_container.gd:313-319` | BROKEN | P1 | Containers fixed: unpickable-without-KeyTag now fails closed (`push_error` + `set_locked(true,1)` + `key_locked=true`). Doors not fixed: explicit `CanBeLockpicked == false` with no KeyTag hits `_note_lock_exclusion("unpickable",…)` and stays **unlocked/open** (comment: port has no key inventory, would soft-lock). Vault sliding doors (`BP_VaultDoor_Sliding_C` ×3) and the Res/FTUE doorway therefore open freely. KF047 hints key-gated content exists. UNVERIFIED — NEEDS UE5 DUMP for each excluded class's real opener. | Wire each excluded class's authored opener (bound KeyItemInfo / stolen-key id) or keep shut with authored `KeyRequired` prompt + loud content defect, matching the container treatment. |
| `game/src/interact/loot_container.gd:308-326` + `game/src/interact/swinging_door.gd` HEAD `configure` lock-level block | UNVERIFIED_PORT_DECISION | P2 | Cap-as-level is refuted and removed (verified-clean below): level is now 1 clamped into the authored band (containers `mini(1,cap_lvl)`; doors `[authored_min, cap]`). Residual: level=1 is itself an invented default with no per-instance dump source (KF109 proves only that cap≠level for the chest). Labelled in code. | Find the per-instance level source in the dump (placed-actor delta the parser may drop) or keep labelled level-1; do not reintroduce cap-as-level. |
| `game/src/interact/loot_container.gd:475-484` (`get_interact_secondary_prompt`) vs `:511-513` (`interact_hold`) | TECH_DEBT | P2 | Prompt/hold mismatch (new this pass): a **locked** DisplayCase with a broken overlay bound gets the `[HOLD] DESTROY` prompt, but `interact_hold` early-returns for locked/key-locked cases — the prompt promises smash, the hold does nothing. Unlocked cases correctly offer `[HOLD] LOCK` (`:481`). | Suppress DESTROY prompt when `locked or key_locked` for DisplayCase (mirror the hold guard), or offer the pick prompt instead. |
| `game/src/interact/slip_puddle.gd:174-177` (documented skip) + `:138-173` (banded ticks) | STUB_OR_NOOP | P2 | NPC path is authored-band implemented (damage 5–25/s over 25–500 cm/s; knockdown ≤350 cm/s). Player slippery GE (`GE_MagicSlime_Slippery_Player`, ×1.6 speed) + angle/weather decay explicitly not applied ("no port-consumable scalar"). Documented, never faked — but the player crossing a puddle gets no authored effect. UNVERIFIED — NEEDS UE5 DUMP scalar or footage. | Apply the ×1.6 GE to the player body while inside if a movement scalar exists; otherwise keep the labelled skip and decide explicitly whether overlap damage applies to the player. |
| `game/src/interact/escape_gate.gd:261-267` (spectate roster) + `:284-307` | UNVERIFIED_PORT_DECISION | P2 | Portal itself is well-sourced (240 s cycle, multi-use, SummonBox 1.84×2.39 m, emerald/violet colours, 30 lm light — `:34-49`, verified by full read). Spectate index uses live node/peer counts (labelled PORT_DECISION); `cycle_spectate` can point at a wrong target after a disconnect (guarded by posmod/max). KF103 shows a spectate transition exists; no authored roster found. | Index spectate by stable peer-id roster. Low priority (co-op seam). |
| `game/tests/test_low_glyphs_c1.gd:35-58`, `game/tests/e2e/e2e_tier1_features.gd:34,1781` | BAD_TEST_OR_GATE | P2 | Stale naming only: tests load `swinging_door.gd` under the label "lockable_door" (section header, variable names, `_feat_19_lockable_doors_safes`). No dangling `load()` of the deleted file was found in `game/tests` grep (only comment/name hits) — but the labels will mislead the next deletion audit. | Rename labels to `swinging_door`; grep gate for `lockable_door` in load paths (comments exempted explicitly). |

## Verified-clean this pass (directly read at HEAD unless noted)

- **Lockable-door deletion (runtime refs):** no `preload`/`load` of the deleted file remains in the
  working tree (`swinging_door.gd:25`, `loot_container.gd:26`, `mission_controller.gd:24` all point at
  `lockpick_table.gd`); remaining `lockable` hits in `game/src` are comments/const-name
  (`LockableDoorScript`) plus unrelated `UnlockableContent` strings. `.tscn`/`.tres` sweep is pending Lane 5.
- **Multi-slot truncation fix (#451):** `loot_container.gd:249-256` stores **all** `slot_entries`;
  `_open_container` (`:721-731`) spawns one item per slot plus one per `extra_spawners` row, each with
  its own offset/rotation (`:766-772`); `slots[0]` survives only as the default-offset fallback
  (`:257-263`). Repo grep for `slots[0]` in `game/src/interact` returns only the explanatory comment.
- **Display-case lock→smash bypass:** locked/key-locked cases can no longer fall through to
  `break_container` (`loot_container.gd:511-513`); unlocked case `[HOLD] LOCK` (`:500-510`) then
  satisfies the locked guard on the next hold. Hold-take substring rule removed (`:775-779`,
  `requires_hold_take = false`); container loot is grounded via `_ground_container_loot` (`:784`).
- **Cap-as-level removed:** containers `loot_container.gd:324-326`; doors clamp level 1 into
  `[authored_min, authored_max]` (HEAD `configure`). Unpickable containers fail closed (`:313-319`).
- **Free-play haul banking (KF104):** `save_system.gd:1704-1712` banks `money_taken` for free play
  (old deliberate-zero deleted); `match_id` applied-ledger dedupe precedes staging (`:1700-1702`).
  Residual reward-gate issue is row 2 above.
- **Payout single-finisher + idempotency:** `mission_controller.gd:6724-6762` — state guard
  (`state != "playing"`), `_payout_applied` set before `bank_payout`, banked record mirrored to
  `GameState.last_payout`; `_payout_applied` reset in `start_contract` (`:1126-1130`, prior TECH_DEBT fixed).
- **Client-timeout banking (#452):** `mission_controller.gd:7335-7341` routes client timeouts through
  the host (`request_run_resolved("timeout")`) instead of banking locally; host-side and solo paths
  share `_finish_run("timeout", …)`.
- **Original = gross-ever-collected:** `loot_inventory.gd:455-462` reads `gross_ever_collected` with
  legacy-staged fallback; `"capture"` now recorded faithfully (`outcome == "capture"`), not derived
  from non-escape.
- **Escape gate core:** `escape_gate.gd` fully read — dormant until `activate()`, 240 s authored
  cycle with re-arm, terminal `collapse()`, extraction requires endgame phase + available gate +
  objectives complete (`:292-307`), multi-use per authored flag.

## Counts (interim — SUPERSEDED by Final consolidated counts at end)

| Severity | Count |
|---|---|
| P0 | 1 |
| P1 | 4 |
| P2 | 5 |
| Verified-clean items | 9 |

Carried audit07 rows **not** re-verified this pass (pending lanes below; do not treat as cleared):
stealth multiplier sourcing, quest-tier slot cost, `loot_mult` per-component rounding,
`loot_item._fit_prop_scale` tier targets, KO-drop vs gross counter in `game_state.gd`,
escape all-markers-open + hard-coded banner + invented fallback gate, car-alarm hard-wiring,
ladder-truck no-climb, loot-economy audit false errors, stash `opened`-before-confirm buglet,
clue group-membership after collect, door 90°/0.4 s swing sourcing, producer/parser defects.

## Coverage / NOT INSPECTED (honesty)

- Fully read this pass: `escape_gate.gd` (307), `slip_puddle.gd` (177); targeted reads of
  `loot_container.gd` (configure/lock/display/spawn sections), `swinging_door.gd` (interact/lockpick
  sections), `loot_inventory.gd` (`build_payout`, `kept_ratio`), `mission_controller.gd`
  (`_finish_run`, `_on_time_expired`, payout reset), `save_system.gd` (`bank_payout`).
- RESOLVED (final closure): all interim NOT INSPECTED items were subsequently covered by the
  appended lanes — full `swinging_door.gd` pivot/bind audit + swing contract (Lane 1);
  `loot_stash.gd`, `clue_item.gd`, `loot_item.gd`, `world_pickup.gd` (Lane 2);
  `street_car.gd`, `ladder_truck.gd`, `thrown_bottle.gd`, `toggleable_lantern.gd`, goo valve,
  KF102 seam (Lane 3); `game_state.gd` counters + end-state matrix (Lane 4);
  `parse_*.py` producers, CXXHeaderDump inventory, `.tscn`/`.tres` dangling sweep, audit07
  disposition, issues #451/#452/#436/#427/#278 via `gh` read-only (Lane 5).
- Still NOT INSPECTED (honest residuals): no runtime behaviour executed (read/grep/git only per
  brief — all runtime claims are static-read inferences); test suites read/grepped, never run;
  reference videos not played (KF stills + BREAKDOWN captions + KF102 still used);
  Domain-06 device internals (`pressure_plate.gd`, `vault_door.gd`, `magnetic_lock.gd`,
  `junction.gd`) and Domain-05 `thief_character.gd` / Domain-02 HUD internals noted as seams,
  not line-audited; foyer vine-lock dual-definition and safe-room portal dead trigger not
  reverified (Lane 5 disposition: NOT REVERIFIED).

## Lane return record (final)

1. Doors (`ses_da351f03fffeuOGp3jVYnT1LBw`) — RETURNED, appended (Lane 1 section).
2. Loot/stashes/slots/cap (`ses_da351f03cffeOQswRaPnOLSgq8`) — RETURNED, appended (Lane 2 section).
3. Escape/slip/props/goo (`ses_da351f03dffemIq4Mz0OVx08Vg`) — RETURNED, appended (Lane 3 section).
4. Payout/GameState (`ses_da351f03bffeqUqW3gOge18h41`) — RETURNED (truncated once, re-requested in full), appended (Lane 4 section).
5. Producers/ground-truth/dangling (`ses_da351f039ffeq4V0GPEbXoUjdo`) — RETURNED, appended (Lane 5 section).

*Every leaf claim was Lead-re-verified against live `file:line` on load-bearing rows before
append; duplicates across lanes are noted in-line and deduped in the final counts.*

## Follow-up — Lane 2: loot / stashes / clues / slots / cap (verified, appended)

Leaf `ses_da351f03cffeOQswRaPnOLSgq8` returned; load-bearing rows re-verified by Lead against live
code (extra-spawner spawn, `carry()` plumbing, `_ground_container_loot`, economy audit, stash
`opened`). **Correction to verified-clean above:** primary-slot truncation is fixed, but
extra-spawner slots are still truncated (row F1) — hunt #451 is only partially closed.

| Location | Tag | Sev | Evidence vs UE5/KF or UNVERIFIED — NEEDS UE5 DUMP | Fix |
|---|---|---|---|---|
| `game/src/interact/loot_container.gd:720-728,786-820` (`_spawn_extra_item` uses `slot_offset_cm`/`slot_rotation_deg` for every extra) | BROKEN | P1 | Extra-spawner **slots** truncated: `_open_container` spawns 1 item per extra *row*; each extra uses the primary slot offset/rotation. Producer emits full `extra_spawners[].slot_entries` (`tools/parse_containers.py:315-324`); live data: ChestTrunk extra = 2 slots, Bookcase-Major extra = 3 slots → ChestTrunk yields 2 items not 3, Bookcase-Major 2 not 4, extras overlap at primary offset. | Spawn one item per extra slot entry with its own offset/rotation (loop slot entries inside each extra row). |
| `game/src/interact/loot_inventory.gd:304-322` (`carry()` at ~307) + `game/src/missions/mission_controller.gd:5687-5717` (`_spawn_quest_loot_at`) | BROKEN | P1 | Quest slot-cost fix inert in production: `carry()` calls `can_carry(tier, is_quest_item)` without `authored_loot_type`; no spawner sets it (only a test does). Default then charges every quest item as major (3), but quest rows are MajorLoot ×30 / MinorLoot ×15 (`interactables.json` `loot_type`, `tools/parse_interactables.py:93`) — 15 minor quest rows overcharged. Suite passes coincidentally (major fixture). | Pass `authored_loot_type` through `carry()` (or resolve by `loot_tag`) and set it at quest spawn from the row's `loot_type` (strip `ETATLootType::`). |
| `game/src/interact/loot_container.gd:826-837` (`_ground_container_loot`) vs `game/src/missions/mission_controller.gd:4969-4989` (`_ground_spawn_node`) | BROKEN | P1 | Container grounding is not parity: layer 1 only, `+0.3/−3.0` m ray, snaps to `hit.y+0.05` ignoring mesh AABB bottom (post-`_fit_prop_scale` rescale, `loot_item.gd:254-278`); shared grounder uses `+2.0/−6.0` m + mesh-bottom. Upper bookcase slots at z=150 cm can ray through the shelf to the floor below; no-hit keeps raw offset silently (comment says "counted"; nothing counts). | Ground via shared `_ground_spawn_node` (mesh-bottom, tolerance warn) or prove per-class slot origin = resting bottom. |
| `game/src/interact/loot_container.gd:325-326` | BROKEN | P2 | Cap fix drops band floor: `clampi(mini(1,cap_lvl),0,6)` always locks at 1 (0 when cap=0). Producer emits `min_lock_level` (`tools/parse_tables.py:1448-1449`); `swinging_door.gd:227-235` clamps into `[min,max]` — container path ignores min. | Clamp `maxi(1,min_lock_level)` into `[min,max]` like swinging_door; never level 0 for a locked record. |
| `game/src/interact/loot_container.gd:314-319,458-461,628-632` | BROKEN | P2 | Fail-closed unpickable containers are unopenable forever: `set_locked(true,1)`+`key_locked=true` with `key_tag==""`; prompt renders `Requires {key}` with empty display name, `interact()` refuses silently. Dormant on live data (0 such markers per `:153-157` comment) but converts silent-open into silent-softlock. NEEDS UE5 DUMP for the real opener. | `push_error` at spawn and suppress the empty-key prompt until the opener is sourced; never gate on a key that cannot exist. |
| `game/src/interact/loot_container.gd:474-485,500-527` | UNVERIFIED_PORT_DECISION | P2 | Display-case `[HOLD] LOCK` verb unsourced (KF078/KF108 show PRESS TO CRACK on authored-locked cases); prompt and hold predicates disagree. Smash bypass itself verified fixed (`:508-515`). | Source the LOCK verb from dump/footage or remove it; prompt and hold read one predicate. |
| `game/src/interact/loot_container.gd:670-692` (`_deposit_stash` `:689-690`) | TECH_DEBT | P2 | `opened=true` set when confirm *shows*, before confirmation; walk-away cancel leaves stash permanently `opened` with nothing deposited. Suite pin `test_interact_missions_ui_wave5.gd:129` encodes the buglet. Deposit math verified correct (`loot_stash.gd:110-152`). | Set `opened` only in `_do_deposit_stash` success; flip the suite pin with it. |
| `game/src/missions/mission_controller.gd:5881-5890` (`_authored_spawn_loot_total`) | BROKEN | P2 | Economy audit still double/under-counts (half-fixed): every container's primaries counted for *both* tiers at each tier median; extras counted by row (not slots) only for minor. Comment claims "authored tables, not live group" — only half true. | Count per-container by `loot_tier` + extra bucket tier, one median per authored slot. |
| `game/src/interact/clue_item.gd:10-11,94-115` | TECH_DEBT | P2 | Invented fallback copy (`Contract Clue` / patrol-schedule text) reachable only if a spawner record lacks text (dormant — spawner always sets both); collected clues stay in `interactables`/`xray_target` groups forever, label permanently visible. | Fail loud on empty text at spawn; remove collected clues from highlight groups. |
| `game/src/interact/loot_container.gd:10-13` | TECH_DEBT | P2 | Stale header "spawn exactly one loot item" contradicts multi-slot fix. | Update header to one item per authored slot + per extra slot. |
| `game/src/interact/loot_item.gd:79-88` (`spawn_pool` `value > 1`) vs `tools/parse_interactables.py:104-124` | TECH_DEBT | P2 | Consumer re-derives pool by value instead of producer by-key rule (exclude `JEWELKNIFERENOWN`); equal on current data (18/18/38) but a future real Value-1 item silently vanishes from fallback spawns. | Consume producer pool or mirror the by-key rule. |
| `game/src/interact/world_pickup.gd:31-39,168-176` | INVENTED_LOGIC | P2 | Ammo cache refills every tool to hard-coded maxes; numbers sourced (`thief_character.gd:183,614,617,621`) but "refill all" has no authored source (file admits it, `:23-30`). UNVERIFIED — NEEDS UE5 DUMP (ammo graph). | Label PORT_DECISION with missing source named, or refill only documented tools. |

Lane-2 counts: 11 findings (P1 ×3, P2 ×8); BROKEN ×5, TECH_DEBT ×4, INVENTED_LOGIC ×1,
UNVERIFIED_PORT_DECISION ×1. Lane-2 verified-clean additions: primary slots, cap fix (pickable),
smash bypass, hold-take floor removal, large-prop downscale removal, quest-cost logic itself,
stash deposit math, bottle carry→throw, clue first-read contract, producer schemas (no truncation).
Hunt #1 verdict: primary slots FIXED, extra-spawner slots still truncated. Hunt #2 verdict:
cap-as-level refuted/fixed; residual = dropped `min_lock_level` floor. No multi-slot
open-and-count test exists (only producer-JSON census `e2e_p2_parity.gd:414-433`).

## Follow-up — Lane 4: mission payout / GameState lifecycle (verified, appended)

Leaf `ses_da351f03bffeqUqW3gOge18h41` returned (first message truncated; full report re-requested
and received). Load-bearing rows re-verified by Lead: reward gate (`loot_inventory.gd:476-477`),
HUD settle (`hud.gd:6592-6611`, zero `NetManager` refs in file), quit-without-settle
(`hud.gd:3414-3418`), stale comments (`mission_controller.gd:6714-6715`,
`loot_inventory.gd:440-442`), `_on_extracted` wrapper (`mission_controller.gd:6874-6875`).

**Verdicts:** #452 client-timeout FIXED in code (unpinned); free-play *haul* FIXED, free-play
*reward* NOT (F1); `_payout_applied` reset FIXED; no SaveSystem double-bank on reload found.

| Location | Tag | Sev | Evidence vs UE5/KF104 or UNVERIFIED — NEEDS UE5 DUMP | Fix |
|---|---|---|---|---|
| `game/src/interact/loot_inventory.gd:476-477` | INVENTED_LOGIC | P1 | KF104 Contract Inactive escape pays `+£1,000` (Haul £4,635 = 2,845+790+1,000; `BREAKDOWN.md:219`); reward authored in `loot_settings.json:99-100` (guildhall 1000). Port banks haul but gates reward on `run_credits_contract()` (false in free play) → £0. Suites pin the £0: `test_t02_state_lifecycle.gd:549-567`, `test_w7s_loot_inventory.gd:394-401`. | Pay completed-escape reward on free-play escapes (separate reward gate from contract-row gate); re-pin both suites to KF104 arithmetic. Field identity NEEDS UE5 DUMP, amount does not. |
| `game/src/ui/hud.gd:6592-6611` + `game/src/missions/mission_controller.gd:355-362` | BROKEN | P1 | HUD abandon settle has no client/host routing (zero NetManager refs in `hud.gd`) and sets only HUD-local `_payout_applied`, never controller flag or `GameState.state`. Co-op client pause→Den banks "capture" under client's own `loot_run_id`; host's later `run_resolved` passes the guard and banks again — stashed credited twice, ledger cannot dedupe across processes. | Route client abandonment through `request_run_resolved("capture")`, or make `_settle_run_for_exit` set controller payout state + `GameState.state`; add client-abandon-then-host-resolve pin. |
| `game/tests/test_t02_state_lifecycle.gd:460-497` | BAD_TEST_OR_GATE | P2 | #452 routing correct on reading (`mission_controller.gd:7338-7341,6867-6869`) but no suite drives client-peer timeout/door-collapse; a refactor reintroducing local `_finish_run` on timeout stays green. | Add client-peer timeout + door-collapse pins: request sent, no local bank, state stays `playing`. |
| `game/src/missions/mission_controller.gd:6874-6875` | TECH_DEBT | P2 | `_on_extracted` calls `_finish_run("escape")` directly, bypassing client routing, PHASE_ENDGAME gate, expired-gate check. No production caller (tests/E2E only) — latent re-entry of the #452 bug class. | Delete wrapper or route through `_on_escape_gate_extracted`; migrate test callers. |
| `game/src/missions/mission_controller.gd:1125-1132` | TECH_DEBT | P2 | `start_contract` reset covers `_payout_applied`/`_respawn_pending`/`_dropped_cache` but not `_respawn_delay_t`/`_respawn_hold_t`; stale delay ≥0 on a reused controller after a non-`_finish_run` end fires spurious respawn at fresh start. Dormant (fresh controller per scene). | Reset both timers in the `start_contract` block; add two-runs-one-instance pin. |
| `game/src/ui/hud.gd:3414-3418` | BROKEN | P2 | "Quit To Desktop" calls `get_tree().quit()` with no settle — banks nothing incl. stashed, breaching the port's own contract at `hud.gd:6588-6591`. Shipped quit behaviour UNVERIFIED — NEEDS UE5 DUMP/footage. | Call `_settle_run_for_exit()` before `quit()`, or record a labelled PORT_DECISION that quit forfeits the run. |
| `game/src/missions/mission_controller.gd:6714-6715` + `game/src/interact/loot_inventory.gd:440-442` | TECH_DEBT | P2 | Comments still claim "Free play … banks nothing" / "bank_payout banks 0", contradicting live KF104 banking (`save_system.gd:1703-1713`). Doc drift in the exact area W2 touched. | Update both comments to KF104 semantics. |
| `game/src/core/game_state.gd:1121-1124` (+`:116-119`,`:506-509`) | UNVERIFIED_PORT_DECISION | P2 | `add_loot` adds to gross unconditionally; KO drop subtracts carried but not gross and removes history entries, so re-collect after KO (KF101) double-counts Original. KF104 doesn't record Original — shipped semantics UNVERIFIED — NEEDS UE5 DUMP (PostMatch Original). MoneyTaken unaffected. | Source Original semantics; until then label the re-add rule PORT_DECISION. |
| `game/src/missions/mission_controller.gd:336-362` | UNVERIFIED_PORT_DECISION | P2 | RE-N-11: host builds payout from host-local GameState for the requesting peer; client banks verbatim with no amount/shape validation beyond net allowlist+8 KiB; timeout reason forced to TIME EXPIRED on request path (door-collapse copy lost). No authored co-op contract located — NEEDS UE5 DUMP. | Carry `timeout_reason` in protocol; validate/clamp received record; label host-numbers model PORT_DECISION. |
| `game/src/missions/mission_controller.gd:392,6783` + `game/src/core/save_system.gd:1453-1455,1462` | TECH_DEBT | P2 | Both finish paths pass elapsed sentinel `−1.0`; fallback uses main clock only, so endgame duration never reaches time-XP. KF105 lists no time row — neither proved nor refuted. | Pass `GameState.total_elapsed()` explicitly, or document main-only time XP as PORT_DECISION citing KF105. |
| `game/src/interact/loot_inventory.gd:450,460,466-470` | TECH_DEBT | P2 | `loot_mult` applied with independent `round()` per component, then `score=round(kept×stealth)` compounds → `original ≠ kept+stashed+lost` by ±1–2 on odd values. Pre-existing audit LOW, still live. | Round once from scaled raw total; assert component identity in tests. |

**End-state matrix (Lane 4, verified):** escape host/solo — banks, guarded (phase+state+flag+ledger);
escape client — host record verbatim, guarded; main timeout — stashed-only, guarded;
door collapse — stashed-only/`timeout`, guarded (client routes; cosmetic local-visuals race);
local KO capture — no producer by design (respawn loop, KF055/KF100);
abandon→Den solo — stashed-only "capture", guarded; abandon→Den coop client — **double-bank (F2)**;
quit-to-desktop — **nothing banked (F6)**; KO-at-clock-expiry — clock wins by tick order, unpinned;
free-play escape — haul yes / reward £0 (F1); cleanout escape — haul yes, reward 0 by design;
client timeout/collapse — banks once via host, unpinned (F3); controller reuse — flag reset OK,
respawn timers not (F5); crash/reload mid-bank — settles once, ledger checked before staging.

Lane-4 counts: 11 findings (P1 ×2, P2 ×9); INVENTED_LOGIC ×1, BROKEN ×2, BAD_TEST_OR_GATE ×1,
TECH_DEBT ×4, UNVERIFIED_PORT_DECISION ×3. Verified-clean additions: guard split + banked-record
mirror, timeout-as-timeout recording, kept-ratio/stealth labels, KO-never-ends-run, No-Contract XP
amounts (KF105), ledger-before-staging + two-write crash recovery.

## Follow-up — Lane 1: doors / lockpick / pivot (verified, appended)

Leaf `ses_da351f03fffeuOGp3jVYnT1LBw` returned (17 findings). Lead-verified: swing targets only
`+PI/2` (`swinging_door.gd:39,570`, no side logic in `game/src`), HEAD test refs to deleted script
(11 files via `git grep HEAD`), auto-unlock fallbacks (`swinging_door.gd:654-672`,
`hud.gd:4131-4142`), relock predicate gap (`:474-477` vs configure exclusions), scene-lock
cap-as-level (`mission_controller.gd:6019-6022`), window census (Lead-run: Guildhall POI
tatlevel 70/121 window-class of 121 `swinging_doors`; OldManor_Geo 30/120).

| Location | Tag | Sev | Evidence vs UE5/KF or UNVERIFIED — NEEDS UE5 DUMP | Fix |
|---|---|---|---|---|
| `game/src/interact/swinging_door.gd:25` + `game/src/missions/mission_controller.gd:24` (+ `loot_container.gd:26`) | REWRITE_REGRESSION | P0 | HEAD preloads deleted `lockable_door.gd`; `lockpick_table.gd` statics identical. (Duplicate of interim P0 row — corroborated.) | Commit WT repoints; grep-gate deleted paths. |
| Tests at HEAD (`run_tests.gd:207,4044`; `test_t10_gameplay.gd:22` preload; e2e tiers; 7 more suites) | BAD_TEST_OR_GATE | P1 | Every listed suite loads/preloads deleted `lockable_door.gd` at HEAD (whole-suite parse fail / null deref). WT repoints uncommitted. | Commit WT test repoints; add no-deleted-path grep gate. |
| `game/src/interact/swinging_door.gd:39,565-572` | INVENTED_LOGIC | P1 | Swing always `+PI/2` regardless of approach side. UE5: `_openFrontAngle=−90°`, `_openBackAngle=+90°` by `_frontDirection` (`TAT.hpp:6213-6215`; `appendix_native_door.md:70-77`). Front/back-only doors swing wrong from one side. | Compute approach side from pivot basis; target ±90° per side; enforce `AllowedOpenDirection`. |
| `game/src/interact/swinging_door.gd:220-235,474-501,626-673` + `tools/parse_tables.py:1432-1456` | UNVERIFIED_PORT_DECISION | P1 | No directional lock gating (pick/relock/key/open from both sides). UE5 `EDoorLockDirection` + `FTATSwingingDoorAllowedDirections` (`TAT.hpp:3728-3735,6199-6202`); producer drops direction fields, BP dump carries only `_lockdownAllowedDirections=None`. UNVERIFIED — NEEDS UE5 DUMP (native CDO). | Emit per-actor direction fields; enforce side in prompt + interact. |
| `tools/parse_tables.py:2542-2543` → `game/src/missions/mission_controller.gd:6006-6029` → `game/src/interact/swinging_door.gd:220-221,253-263` | PARSER_DEFECT | P1 | Producer matches any `TATSwingingDoorPivotComponent` owner as door: Guildhall POI 70/121 window-class records (Lead census); OldManor 30/120. Consumer spawns all, excludes only their locks, swings leaves 90°. UE windows are `ATATOpenableWindow` (`TAT.hpp:5448`). `nav_runtime.gd:69-71` simultaneously asserts "no window interaction". | Tag window pivots as distinct kind at producer; exclude from `swinging_doors`/interactables; pin with test. |
| `game/src/interact/swinging_door.gd` (whole file) | BROKEN | P2 | Breakable-door behaviour absent: `ATATSwingingDoor : ATATBreakableBase` (`TAT.hpp:6181`), `_brokenSwingSpeedMultiplier=2.0` cited at `:33`, never used; no `take_damage`/broken state. Health values UNVERIFIED — NEEDS UE5 DUMP. | Wire breakable health/state from dump; broken → 2× swing. |
| `game/src/interact/swinging_door.gd` (whole file) | BROKEN | P2 | Security-lockdown state never applied (`_lockedDown`/`_lockdownAllowedDirections`, `TAT.hpp:6197,6202,6211`); doors stay openable/pickable under lockdown. Trigger semantics UNVERIFIED — NEEDS UE5 DUMP. | Consume lockdown state; enforce lockdown direction table. |
| `game/src/interact/swinging_door.gd:236-263,285-294` + `game/src/missions/mission_controller.gd:6024-6029` | BROKEN | P2 | Silent bind failures: `configure` returns silently on short pos/basis/near-zero determinant; `_build_leaf` silently skips null loader/pivot/mesh; mission groups node regardless → phantom nav door; zero-leaf pivot still toggles/creaks/reports open. `_leaf_transform:269-273` indexes `b[0..8]` unguarded. | `push_error`+counter; group/register only `_valid && leaves>0`; assert built==recorded. (Issue #436 sibling.) |
| `game/src/interact/swinging_door.gd:222-225` | BROKEN | P2 | Unpickable-no-KeyTag doors stay fully unlocked (26/33 census, `build/qa/w10/re-1-locks.md §3.3`) — same row as interim P1; Lane 1 corroborates, Lane 5 corroborates. | Fail closed like containers, or wire real opener per class. |
| `game/src/interact/swinging_door.gd:474-477,494-501` | INVENTED_LOGIC | P2 | Relock ignores eligibility (`key_locked`/`can_lockpick`/window never consulted): key doors enter contradictory `locked&&key_locked`; authored-unpickable doors become pickable after first relock; windows become lockpickable. | Same eligibility predicate in prompt + `interact_hold` as in `configure`. |
| `game/src/interact/swinging_door.gd:654-672` + `game/src/ui/hud.gd:4131-4142` | BROKEN | P2 | Non-minigame auto-unlock in production: (a) in-tree no-HUD → timed `_on_lockpick_finished(true)`; (b) null/off-tree actor → each tap adds `5/jam` progress, Lv1 opens in 1 tap; HUD headless auto-resolves `true` at 0.5 s. `run_tests` suite 6 pins (b) as "progression". | Remove auto-success fallbacks (explicit test seam only); pin minigame-required. |
| `game/src/missions/mission_controller.gd:6019-6022` | UNVERIFIED_PORT_DECISION | P2 | `scene_locked` branch sets level = cap **4** via `table_max_lock_level()`, overwriting band-clamped authored level — reintroduces cap-as-level on this path. Labelled PORT DECISION in code. | Scene branch uses same `[min,max]` band logic; apply only when no authored lock set. |
| `game/src/interact/swinging_door.gd:253-263,565-572` | UNVERIFIED_PORT_DECISION | P2 | UE `_secondaryPivot` + `180°` offset (`TAT.hpp` `0x0478/0x04A4`) unconsumed; 58/121 Guildhall POI actors multi-pivot spawned independently. May be correct via authored bases — nothing verifies. UNVERIFIED — NEEDS UE5 DUMP. | Audit one double-door actor's pivot bases; pin leaf swing directions in probe. |
| `game/src/interact/swinging_door.gd:649,659,668` | TECH_DEBT | P2 | Working-pick noise radius bare `4.0` ×3 vs file's own comment citing quiet Picked row 3 m (`:620-621`). Creak 5.0 m and jam 10.0 m are authored. | Source Picked/Lockpicking radius as one named constant. |
| `game/src/interact/swinging_door.gd:43,360-387` + `game/src/ai/nav_runtime.gd:56` | UNVERIFIED_PORT_DECISION | P2 | 70° leaf-disable invented (no authored angle; UE uses `_visualBounds`/`_portalBoxTrigger`). Both consumers agree 70°, so nav/door consistent; 70–90° band non-solid while visually crossing. | Source from dump or disable only at rest-open; label with citation. |
| `game/src/interact/swinging_door.gd:73-75,684-702` | STUB_OR_NOOP | P2 | `announce_saw_incorrect_object` has zero callers in `game/src/` (comment admits unwired guard seam). | Wire guard sighting to announce, or delete sender half until #89 lands. |
| `game/src/interact/lockpick_table.gd:46-48,61-71` | TECH_DEBT | P2 | `table_max_lock_level()` re-reads/re-parses all of `interactables.json` every call (uncached `_doors_section`); per-door/level hot path. `.uid` untracked at HEAD. | Cache doors section; commit `.uid`. |

Lane-1 counts: 17 findings (P0 ×1, P1 ×4, P2 ×12). Verified-clean additions: swing 90°/0.4 s is
native-RE authored-exact; lockpick statics extraction verbatim (jam 5/10/20/40, cancel 200 cm);
no smash/damage door bypass (`take_damage` absent, locked/key branches precede swing);
`.tscn`/`.tres`/`project.godot` have zero deleted-class refs; tween/co-op discipline code-read sound.

## Follow-up — Lane 5: producers / ground truth / dangling refs (verified, appended)

Leaf `ses_da351f039ffeq4V0GPEbXoUjdo` returned (22 findings + full ground-truth inventory +
prior-audit07 disposition of all 45 rows). Lead-verified: `parse_interactables.py` fail-open
(`unwrap_rows` returns `{}` twice, `spawn_pool` silent drops — read `:52-67,111-124`);
`LimitSlotsUsedForSpawning`/`NumEnabledSlots` exist in `TAT.hpp:9189-9190`, absent from producer;
`_usableInEscapeSpawner` absent from all generated data/consumer code; window census matches Lane 1.
New/corroborated beyond Lanes 1–4 are tabled below; duplicates are noted, not re-counted.

| Location | Tag | Sev | Evidence vs UE5/KF or UNVERIFIED — NEEDS UE5 DUMP | Fix |
|---|---|---|---|---|
| `tools/parse_interactables.py:52-67,111-124,152,164` | PARSER_DEFECT | P1 | Fail-**open** counters contrary to fail-closed claim: unrecognised shape → `{}` → tier count 0, min/max null, exit 0; missing jam rows → empty table, consumer falls back to invented `5/10/20/40/80/160`; `spawn_pool` drops Value≤0/non-numeric silently. Missing *file* fails; missing *rows/shape* does not. | `SystemExit` on empty table/missing CDO/empty jam dict (mirror `parse_loot.py`); emit dropped-row counter. |
| `tools/parse_containers.py:85-128` | PARSER_DEFECT | P1 | Ignores authored `LimitSlotsUsedForSpawning` + `NumEnabledSlots` (`TAT.hpp:9189-9190`); if any class authors Limit with fewer enabled slots, generated `slot_count` overstates spawns. Sampled BPs carry neither field — impact UNVERIFIED — NEEDS UE5 DUMP (native default). | Emit both fields per spawner; fail loud if Limit authors fewer enabled slots than entries. |
| `game/src/missions/mission_controller.gd:6634-6671` (`_start_endgame`/`active_escape_gate_name`) + `TAT.hpp:4928` | UNVERIFIED_PORT_DECISION | P1 | All `escape_markers` activated; banner hard-codes `GH.secondfloor`/`OM.Secondfloor.Stairwell` for first active gate regardless of floor. Authored `_usableInEscapeSpawner` field exists (`TAT.hpp:4928`) but no generated value anywhere (Lead grep: 0 hits). KF102 shows one portal. All-open UNVERIFIED — NEEDS UE5 DUMP; banner defect code-certain. | Emit per-marker enablement; name banner from activated gate's authored escape-name row. |
| `game/src/interact/lockpick_table.gd:17-24` (header) | TECH_DEBT | P2 | Stale prose still states cap-as-level + key-only rationale, contradicting live consumers (level=1 in `[min,cap]`). Extraction preserved deleted class's comments verbatim. | Rewrite header to shipped contract. |
| `game/src/missions/mission_controller.gd:5543-5544,6215-6251` | INVENTED_LOGIC | P2 | Dormant inventions verbatim: six hard-coded fallback loot offsets; legacy escape gate at `anchor+(0,0.2,6)`; `_ground_escape_position` rays `+8/−30` m relocating markers to `hit+0.15` with no tolerance guard. Shipped maps unaffected. | Fail loud with zero spawns/gates; snap escape Y only within ±0.5 m. |
| `game/src/devices/pressure_plate.gd:235,289-305` | UNVERIFIED_PORT_DECISION | P2 | Still player-only (first `player`-group node); `CanBeTriggeredByActor` semantics unread; damage numbers sourced. Domain-06 seam — noted here only. | Read actor-filter semantics from dump or label player-only PORT_DECISION. |
| `game/src/devices/device_layer.gd:188-365` + `game/src/devices/vault_door.gd:327-352` | TECH_DEBT | P2 | Vault dedup by `free_play` policy fallback (`require_variant` 0/12 records); wrong-key prompt returns full sentence as interact prompt, no glyph wrapper. Domain-06 seam. | Emit per-site `require_variant`; return `""`+toast for wrong-key. |
| `game/src/devices/magnetic_lock.gd:51-52`, `junction.gd:50-51` | STUB_OR_NOOP | P2 | No-op families still registered in `ACTION_FAMILIES`; detector edges dead-end silently; no spawn-time unresolved-target log. Domain-06 seam. | Log no-op targets at spawn or drop families. |
| `game/src/interact/thrown_bottle.gd:35,45-60` | INVENTED_LOGIC | P2 | Spin `(6,2,4)`, mass 0.4, bounce 0.25, r=0.07 invented; authored `LinearDamping 2.25`/`bOverrideMass` unread. Speed/noise sourced. | Read damping/mass from authored projectile row. |
| `game/src/interact/street_car.gd` + `game/src/missions/mission_controller.gd:619,687` | PARSER_DEFECT | P2 | Guildhall-only hard-wired car (4 m lens search); OldManor/FTUE alarm actors inert (#436 sibling: leaf-bind misses silent). | Spawn from authored alarm records all maps; count+warn bind misses. |
| `tools/parse_containers.py:278-294` | PARSER_DEFECT | P2 | Outside-CLASSES scan WARN-only (exit 0); token list excludes `UtilityBox`, so known gap `BP_UtilityBoxA_MinorLoot_C` stays silent by design. Allowlisted-missing and spawner-less cases do `SystemExit` (clean). | Fail the scan or emit UtilityBox gap into `containers.json` provenance. |
| `tools/parse_loot.py:200-210,342` | PARSER_DEFECT | P2 | Quest actors missing `loot_info_rows` silently get defaults (large_carry false, slot override 1, mesh `""`); bucket side fails closed (9 `SystemExit` sites). | Warn on quest row miss in producer output. |
| REWRITE_SUMMARY claims | BAD_TEST_OR_GATE | P2 | Summary marks #451/#452 "Fixed" (`:279-280`) and "consumers repointed" (`:235-240`) — false at committed HEAD (WT-only). Issues #451/#452/#436/#427/#278 all still OPEN on GitHub; durations/claims overstated. Completion §1 rows 9–13, foyer dual-definition, safe-room dead trigger, difficulty rounding silently dropped (LOW, by omission — not false-claimed). | Correct summary to WT-vs-HEAD truth; re-open/annotate issues with residual lists. |

Lane-5 counts: 22 findings (P0 ×1 corroborating Lane 1/interim, P1 ×8 incl. duplicates of
Lanes 2/3/4 rows, P2 ×13). Ground-truth inventory: door swing/lock structure/jam table/container
slots/loot values/escape CDO — VERIFIABLE on disk (`TAT.hpp`, extracted JSON, KF109/KF102/KF104,
`appendix_native_door.md`); UNVERIFIED — NEEDS UE5 DUMP: per-instance lock level beyond KF109,
keep/stealth/timeout rules, escape subset values, `LimitSlots` natives, goo burst counts, vault
`require_variant`, stash reuse (#427 OPEN). Producer verdicts: `parse_containers.py` slots NOT
truncated at parse; `parse_loot.py` fail-closed exemplar; `parse_interactables.py` fail-open.
Prior-audit07 disposition: 45 rows traced — FIXED ~10, PARTIAL ~9, OPEN ~20, not-reverified 4
(full table in Lane-5 return; load-bearing new items folded above).

## Follow-up — Lane 3: escape gates / slip puddle / props / goo valve (verified, appended)

Leaf `ses_da351f03dffemIq4Mz0OVx08Vg` returned (16 findings; leaf's own count prose is muddled —
rows below are the authoritative list). Lead-verified: trigger box hard-coded `Vector3(3,3,3)` at
`y=1.5` (`escape_gate.gd:145-150`); civilian classification by `guards` group / `play_slip`
(`slip_puddle.gd:113` — `play_slip` exists only on `guard_ai.gd:983`, never on civilians);
KF102 still present. **Correction to interim goo row:** pipe inhibitor skip is authored-correct
(`BP_GooPipe.IsInhibitable=false` per dump CDO) — the real pipe defects are first-blob-only
puddles and origin-floor-Y placement, not the null probe.

| Location | Tag | Sev | Evidence vs UE5/KF102 or UNVERIFIED — NEEDS UE5 DUMP | Fix |
|---|---|---|---|---|
| `game/src/interact/escape_gate.gd:145-150` | BROKEN | P1 | Trigger is hard-coded 3×3×3 m cube at `y=1.5`; authored `SummonBox` is 7.0×7.0×3.0 m offset 3.5 m in front (dump). Visual quad (1.84×2.39 m, correct) and trigger disagree ~4×; extracts from almost any approach within 1.5 m. KF102 viewed. | Size/shape trigger from authored `SummonBox` (extent+offset rotated by marker basis); probe entry-at-edge vs behind-wall. |
| `game/src/missions/mission_controller.gd:6215-6234` (+`:6256`) | BROKEN | P1 | Every marker re-grounded by `+8/−30` m ray to `hit+0.15`; wall-relative markers above another floor relocate a storey. Carried audit07, live verbatim. (Corroborates Lane-5 row.) | Snap only within ±0.5 m of authored Y, warn otherwise; keep authored XZ. |
| `game/src/missions/mission_controller.gd:6643-6648,6605-6631` + `game/src/interact/escape_gate.gd:16-20` | UNVERIFIED_PORT_DECISION | P1 | All 14 Guildhall markers activated + infinite re-arm; authored `_usableInEscapeSpawner` gates per-marker (dump CDO) — no evidence all open. Four lifecycle signals have zero listeners. KF102 shows one portal. (Corroborates Lane-5 P1.) | Resolve per-marker enablement; until sourced label all-open PORT_DECISION. 240 s cycle itself dump-faithful. |
| `game/src/interact/slip_puddle.gd:166-177,107-116` | STUB_OR_NOOP | P1 | Player slippery GE (`GE_MagicSlime_Slippery_Player`: Infinite, ×1.6 max-speed, `AutoRemoveOnLeave`, `PlayerCharactersOnly` — dump-verified) never applied; instead player takes AllCharacters-band damage 5–25/s via `take_damage` — can be downed by own puddle. | Apply ×1.6 + jump-disable to player while inside, remove on exit; exempt player from damage branch until graph confirms; regression test. |
| `game/src/interact/slip_puddle.gd:152-165` | BROKEN | P1 | Civilian misclassification: no `play_slip`/`knock_out` → `"other"` branch → banded damage → downed in ~1.6 s at walking speed, no slip/KO. Guards opposite: `take_damage` absent on `guard_ai`, so NPC 5/s damage silently skipped while civilian damage applies. Authored NPCsOnly row = damage 5/s + knockdown GE 10 s. | Classify NPC = guard OR civilian; route civilians through knockdown; call `apply_damage` on guards or document dropping guard damage. |
| `game/src/devices/goo_pipe.gd:376-383` (+`:288,293-296,322-330`) | BROKEN | P1 | Valve is functional (not dressing): toggles eruption, writes real puddles, crank spins, all timings authored. Defects: (a) only first blob puddles (`landed` latch); (b) puddle Y from nozzle-origin floor ray, not blob landing floor — floats/sinks on slopes; (c) `power_source`/`player` fields set by device layer, never read — dead-power valve still erupts; (d) `ToggleableByFairy` tag unimplemented (no fairy→valve path). Inhibitor skip itself authored (`IsInhibitable=false`). | Puddle at each blob's landing floor; confirm one-vs-per-blob vs emitter graph (UNVERIFIED); honour power state; wire fairy toggle or label. |
| `game/src/interact/world_pickup.gd:31-39,160-167` | INVENTED_LOGIC | P1 | Refill-all hard-coded maxes; grapple 4 conflates `BP_Hotwire_Tool`, fairy 999 is display sentinel as real charge. Bottle carry→throw now FIXED (`thief_character:1634-1645`) — audit07 unthrowable row closed. | Source per-tool refills or refill only documented tools; test partial-charge pickup. |
| `game/src/interact/ladder_truck.gd:29-31,195-211` | STUB_OR_NOOP | P1 | Extended ladder not climbable (header admits; zero traversal in `thief_character`); `ladder_toggled` zero listeners. Motion/prompts authored-faithful. If raised ladder is a UE route (KF15 courtyard), port ladder is dead-end animation. UNVERIFIED — NEEDS UE5 DUMP/footage route proof. | Wire authored climbing or record never-a-route with footage cite; connect/remove dead signal. |
| `game/src/missions/mission_controller.gd:614-701` + `game/src/interact/street_car.gd:58-81` | PARSER_DEFECT | P1 | Car alarm hard-wired to one Guildhall truck (24 placed alarm actors Guildhall + 2 OldManor dump census; all but one inert); lens miss prints "skipped" silently; `car_honked` zero listeners. Alarm flash values authored. (Corroborates Lane-5 P2, raised to P1.) | Spawn from authored alarm records all maps; `push_error` on pairing miss. |
| `game/src/missions/mission_controller.gd:6673-6687` | INVENTED_LOGIC | P2 | `active_escape_gate_name()` hard-codes secondfloor keys for first active gate; `ST_EscapeNames.json` has 14 authored rows, none read per-gate. | Carry authored escape-name key per marker; return that gate's key. |
| `game/src/interact/escape_gate.gd:292-307` | TECH_DEBT | P2 | Triple-gate extraction (available ∧ ENDGAME ∧ objectives) — first two authored, third redundant-by-construction but silently refuses future-path summons with no feedback; mission-side check asymmetric (no objectives conjunct). | Single owner for condition; refusal reason/prompt, or drop objectives conjunct. |
| `game/src/interact/escape_gate.gd:238-281` | INVENTED_LOGIC | P2 | Spectate roster from live counts (labelled PORT_DECISION); wiring real end-to-end (KF103 exists). Index shifts as peers leave. | Stable peer-id roster captured at extraction. |
| `game/src/interact/escape_gate.gd:132-136,22-29` | PARSER_DEFECT | P2 | `door_travel_distance` produced, never consumed (0 hits); portal colours hard-coded consts not read from JSON; `DoorLightAnimation` timeline unported. | Consume or drop the field; source colours from `escape_config()`. |
| `game/src/interact/slip_puddle.gd:103-122,36,174-177` | TECH_DEBT | P2 | Dead `_hit_ids`; knockdown once-per-entry vs authored 2.0 s interval (guard waking inside never re-slips); fall-damage negation + slide SFX unimplemented; puddle health decay (angle/weather rows in dump) unimplemented — every puddle lives full 30 s TTL. | Delete `_hit_ids`; re-arm knockdown on 2 s timer; implement decay or prove immunity (UNVERIFIED). |
| `game/src/interact/slip_puddle.gd:20-26` | TECH_DEBT | P2 | `PUDDLE_DAMAGE=5.0` now dead (banded ticks hard-code inline values); lifetime single-sourced from two consts. | Read const in `_tick_bands` or delete; single-source 30 s. |
| `game/src/missions/mission_controller.gd:716-753,747-793` | BROKEN | P2 | Ladder adoption heuristic pairs nearest-two within 4 m (works today: exactly 4 instances); third instance would pair wrongly silently; wheel-spin sampled to meta only. | Pair by authored ownership; `push_error` when pair count ≠ 2. |
| `game/src/interact/toggleable_lantern.gd:27-30,95-98` | TECH_DEBT | P2 | Unregistered light correct for safe room today; class is general `BP_ToggleableLanternA` port — future stealth placement would silently not affect visibility. `toggled` signal test-only listener. | Document safe-room-only in header or register dynamically. |
| `game/src/interact/escape_gate.gd:284-307` + `mission_controller.gd:6507-6518` | TECH_DEBT | P2 | Dual `_process` race on 240 s cycle (gate expire vs mission re-arm): one-frame flicker at cycle boundary; multi-use `extracted` every entry, idempotency solely from `_finish_run` guard. | Mission owns cycle or gate re-arms internally when endgame live. |

Lane-3 counts: 16 findings (P1 ×9 per leaf's row list, P2 ×7 — leaf's prose count is internally
inconsistent; table above is authoritative). Dead signals emitted with zero gameplay listeners:
`gate_activated/expired/rearmed/collapsed`, `car_honked`, `ladder_toggled`, `valve_changed`
(test-only). Goo-valve verdict: **functional valve, not dressing** — gaps are power-state ignored,
fairy toggle unimplemented, first-blob/origin-Y placement. Verified-clean additions: escape
config sourcing + endgame precedence single-owner, extraction idempotency seam, spectate→PostMatch
handoff (KF102→103→104 implemented), guard slip bands, bottle impact/carry-throw, car flash values,
ladder motion, lantern values, goo eruption core.

## Final consolidated counts (all 5 lanes + interim)

| Severity | Unique findings after dedupe* |
|---|---|
| P0 | 1 — HEAD does not compile (deleted-script preloads in 3 src + 11 test sites; fix WT-only) |
| P1 | ~16 — free-play £1,000 reward (×3 lanes), coop-client abandon double-bank, extra-spawner truncation (×3), quest slot-cost plumbing (×3), container grounding, door swing side, lock direction gating, window-as-door spawns, unpickable doors open, `parse_interactables` fail-open, container `LimitSlots` ignored, all-markers escape summon, escape trigger box, marker re-grounding, player slippery GE/damage, civilian misclass, goo placement, ammo refill-all, ladder no-climb, car hard-wiring |
| P2 | ~45 — incl. stale comments/headers, dormant inventions, dead signals (7), silent binds, auto-unlock fallbacks, economy audit counts, producer WARN-only scans, summary overclaims |

\*Duplicates across lanes (extra-spawner ×3, quest-cost ×3, reward ×3, unpickable-door ×3,
all-markers ×2, HEAD-red ×3) counted once above; per-lane raw counts: interim 10, Lane 1: 17,
Lane 2: 11, Lane 3: 16, Lane 4: 11, Lane 5: 22 (87 raw rows → ~62 unique).

**Mandated hunt verdicts:** lockable deletion → P0 regression at HEAD (WT fix ready, uncommitted);
multi-slot #451 → primary FIXED, extra-spawner slots still truncated; client-timeout #452 →
FIXED in code, unpinned; free-play KF104 → haul FIXED, £1,000 reward still £0.
Hunts confirmed: `slots[0]` survives only as fallback default (+ extra-row truncation);
cap-as-level survives only in `scene_locked` branch + stale header prose; lock→smash bypass →
fixed for cases, auto-unlock fallbacks remain on doors; payout double-bank → coop-client abandon
path (cross-process), single-process paths sound; door pivot/bind silent failures → confirmed;
goo valve → functional, power/fairy gaps.

*All 5 Depth-2 lanes returned and were Lead-verified on load-bearing rows. No runtime behaviour
executed (read/grep/git only, per brief). Seams noted not deep-audited: pressure_plate/vault/
magnetic-lock devices (Domain 06), thief_character internals (Domain 05), HUD widgets (Domain 02).*
