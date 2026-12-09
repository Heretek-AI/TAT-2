# Wave-2 adversarial verification — Interact / rewrite (Depth-1, fresh)

- **Verifier:** fresh Depth-1 (zero-trust; Wave-1 reports 07/09 not trusted, re-read live)
- **Workdir:** `.`
- **HEAD:** `18d721b8980323ad43e1b08b1787477c43adef46` (`rewrite`)
- **Mode:** read-only — no game edits, no make/CI/QA/Godot run this turn. Sole write: this file.
- **Leaves:** Leaf B (09 claims, `ses_da34fbd12ffeSTfkYZ5jvGzoXR`) and Leaf A (07 claims,
  `ses_da34fbd24ffeRMaGJbBCz5LMAx`) **both returned** and are reconciled below. Where Leaf A
  disagreed with Depth-1's interim read (§2.2, §2.5), Leaf A's narrower live evidence wins and the
  verdict is downgraded accordingly. Claim files `loot_inventory.gd`/`save_system.gd`/`game_state.gd`/
  `net_manager.gd`/`tools/parse_settings.py` are clean vs HEAD; `loot_container.gd`/`mission_controller.gd`
  staged-only preload swap (§1a) — all §2 sections otherwise identical HEAD↔WT (Leaf A verified).
- **Git state shorthand:** `git status --short` shows a large staged rewrite (50 files, `M `) plus
  unstaged (` M`/`MM`) and untracked (`??`) layers. "Staged-only fix" below means present in
  `git diff --cached`, absent at `HEAD`.

Verdict vocabulary: **CONFIRMED** = claim matches live evidence · **REFUTED** = live evidence contradicts ·
**PARTIAL** = claim holds only under a narrower reading / count / layer · **UNVERIFIED** = not decidable read-only.

---

## 1. P0 claim — HEAD preloads deleted `lockable_door.gd`; fix staged-only

Target file absent at both layers (verified independently):

```
git show HEAD:game/src/interact/lockable_door.gd
  → fatal: path … does not exist in 'HEAD'
WT existsSync game/src/interact/lockable_door.gd → False
git ls-tree -r HEAD | grep lockable → (empty)
```

### 1a. Production preloads — CONFIRMED (all three, exact lines)

| File (HEAD) | Line | HEAD content (`git show HEAD:…`) |
|---|---|---|
| `game/src/missions/mission_controller.gd` | 24 | `const DoorScript := preload("res://src/interact/lockable_door.gd")` |
| `game/src/interact/loot_container.gd` | 26 | `const LockableDoorScript := preload("res://src/interact/lockable_door.gd")` |
| `game/src/interact/swinging_door.gd` | 25 | `const LockableDoorScript := preload("res://src/interact/lockable_door.gd")` |

WT: `grep -rnE 'preload\(.*lockable_door|load\(.*lockable_door' game --include='*.gd'` → `<none>`
(only a comment at `game/src/interact/lockpick_table.gd:4` and `game/tests/test_low_glyphs_c1.gd:35` mentions the name).

Staged fix (`git diff --cached -- <3 files>`), one line each, `lockable_door.gd` → `lockpick_table.gd`
with comment `# W4: statics extracted; door class deleted`, e.g.:

```
-const LockableDoorScript := preload("res://src/interact/lockable_door.gd")
+const LockableDoorScript := preload("res://src/interact/lockpick_table.gd") # W4: …
```

`git diff --cached --stat` for the three files shows only that preload line in the staged hunk
(`loot_container.gd | 2 +-`, `swinging_door.gd | 2 +-`, `mission_controller.gd | 2 +-`; full staged
diffs are 798/699/933 bytes incl. context). Caveat: `swinging_door.gd` is `MM` — it also has an
**unstaged** unrelated hunk (`interact()` guard `pivot == null` removal ~l.624), which does not
touch the preload fix.

**Verdict 1a: CONFIRMED.** At HEAD a clean checkout cannot parse these three scripts (preload of a
path not in the tree); the repair exists only in the index. Until committed, HEAD is broken and
WT/staged is not — the inverse of the usual "WT is dirty, HEAD is truth" assumption.

### 1b. "+ 7 test files" extension — PARTIAL (direction confirmed, exact count refuted)

Orchestrator independently confirmed the 3 production preloads; this leaf re-checked the test extension.

`git grep -n lockable_door.gd HEAD -- '*.gd'` → 15 `.gd` files reference the deleted path at HEAD.
Excluding `lockpick_table.gd:4` (comment only) and counting test files:

| Class | HEAD test files | Count |
|---|---|---|
| Direct `preload`/`load("…lockable_door.gd")` | `game/tests/run_tests.gd:207,4044`; `game/tests/test_low_glyphs_c1.gd:36`; `game/tests/test_t10_gameplay.gd:22` (preload) | **3** |
| Via `const LOCKABLE_SCRIPT := "…lockable_door.gd"` then `load(LOCKABLE_SCRIPT)` | `test_batch2_b1_vault_goo_keys.gd:36,426`; `test_interact_devices_wave4.gd:17,208`; `test_jam_damage.gd:30,273`; `test_w10_locks.gd:34,102`; `test_w9p2_locks.gd:24,70` | **5** |
| Via helper with literal path | `e2e/e2e_tier1_features.gd:1801` (`h.load_script`); `e2e/e2e_tier2_boundaries.gd:935,1282` (`h.new_script_node`); `e2e/e2e_tier3_pairwise.gd:372` | **3** |

Total test `.gd` files referencing the deleted script at HEAD = **11**, not 7. No natural counting
(direct-only = 3, const-string = 5, helper = 3, all-refs = 11) yields 7.

Staged fixes exist for all 11 (each `git diff --cached -- <f>` touches `lockable_door`):
replacements are `lockpick_table.gd` (most), `swinging_door.gd` (`test_batch2_b1_vault_goo_keys.gd`,
`e2e_tier2_boundaries.gd:935,1282` — verified in staged diff). WT has no `lockable_door.gd` load refs
except the `test_low_glyphs_c1.gd:35` comment.

**Verdict 1b: PARTIAL.** The extension "tests also preload/load the deleted file at HEAD, fixed
staged-only" is **CONFIRMED**; the specific number **7 is REFUTED** under every natural count above
(the true all-reference count is 11; direct preload/load count is 3). If Wave-1 counted 7 under some
other rule (e.g. excluding e2e helpers), that rule is not stated in the claim as received — **UNVERIFIED**
as a count, CONFIRMED as a defect class.

---

## 2. 07 claims (interact) — Depth-1 reads reconciled with Leaf A (returned)

> Runtime behaviour is **UNVERIFIED** throughout — brief forbids Godot runs; verdicts are
> code-presence only. Trackers: `gh` #451 OPEN, #452 OPEN (Leaf A confirmed).

### 2.1 Multi-slot #451 fixed? — CONFIRMED (code present at HEAD and WT)

- `game/src/interact/loot_container.gd:251-255` (WT; identical at HEAD for this hunk):
  comment *"store ALL slot entries. The old code read slots[0] only, truncating multi-slot
  containers (Bookcase Minor 4 slots, DisplayCaseD 2)"* → `slot_entries = …get("slot_entries", [])`.
- `loot_container.gd:720-728`: one item per authored slot entry plus one minor per `extra_spawners`
  row — `for si in range(slot_count): _spawn_slot_item(host, si)`; `slot_count = maxi(slot_entries.size(), 1)`.
- `_spawn_slot_item` (`:733ff`) seeds per-slot (`seed_idx = spawn_index + si`, `:743`) and applies
  per-slot offsets (`:766-772`).

Note: `loot_container.gd` staged diff is only the §1a preload line, so this fix is **already at HEAD**,
not staged-rewrite-only. `docs/REWRITE_SUMMARY.md:167-169` describes it ("One item per authored slot
+ one minor per extra spawner… container loot grounded. Class-substring hold-take rule removed").

### 2.2 Display-case lock→smash closed? — PARTIAL (bypass closed; prompt still lies)

- `loot_container.gd:508-512`: *"a LOCKED display case must never fall through to DESTROY
  (unlock → HOLD relocks → HOLD smashes bypassed the authored pick verb, KF078/KF108)"* →
  `if container_class.find("DisplayCase") >= 0 and (locked or key_locked): return` — before any
  `break_container` path.
- Unlocked case hold = LOCK, not smash: `:481-482` (prompt `[HOLD] Lock`) and `:500-507`
  (`set_locked(true, …)`, `"lock"` noise). Smash (`break_container`, `:527`) is reachable only past
  the `:511` guard, the `authored_breakable` check (`:513-515`), and the broken-overlay check (`:516-517`).
- `REWRITE_SUMMARY.md:170-171` matches ("Locked/key-locked cases never fall through to DESTROY;
  smash requires an authored breakable row").
- **Residual prompt mismatch (Leaf A; downgrades CONFIRMED → PARTIAL):**
  `get_interact_secondary_prompt` (`:481-485`) — a locked DisplayCase *with* a broken overlay falls
  through the `:481` guard (`not locked` fails) and `has_broken_overlay()` (`:483`), so it offers
  `[HOLD] DESTROY`, while `interact_hold` (`:511-512`) silently returns. Prompt promises a smash
  the hold refuses to perform. Bypass closed; prompt contract not. (`break_container`: def `:371`,
  sole call `:527` — unreachable from the locked case, reachable from the prompt's promise.)

### 2.3 Client-timeout #452? — CONFIRMED (host routing in code); runtime UNVERIFIED

- `game/src/missions/mission_controller.gd:7335-7341` (`_on_time_expired`):
  *"client timeouts route through the host like escapes do. The old direct _finish_run banked
  LOCALLY on the client"* → `if NetManager.is_client(): NetManager.request_run_resolved("timeout"); return`
  else `_finish_run("timeout", TIME_EXPIRED_REASON)`.
- Door-collapse twin path at `:6868-6870` does the same `request_run_resolved("timeout")`.
- Stale-flag side: `_payout_applied` reset at `:1130` on controller reuse; payout guarded at
  `:356,6745-6748`; host-resolution callback `:334-346` routes through the same once-per-run
  `_finish_run`. `REWRITE_SUMMARY.md:280` claims "Fixed — host routing + resets (Wave 2 Interact)".
- Not verified read-only: that the host actually resolves and the client applies exactly once
  (needs a co-op runtime probe — forbidden this turn).
- Leaf A adjuncts: `net_manager.gd:260` `request_run_resolved` @rpc exists; `_on_extracted`
  (`mission_controller.gd:6874-6875`) calls `_finish_run("escape")` unguarded but has **zero callers**
  in `game/src` — dormant, not a live client-bank bypass. Stale-flag/ally-revive subclaims: outside
  Leaf A scope, code-presence only above.

### 2.4 Keep-ratios invented? — CONFIRMED invented; labelling only (PARTIAL as a "fix")

Two distinct inventions sat under this heading in audit 07; they have different dispositions:

**(a) Payout keep-ratios (`kept_on_escape=1.0` / `kept_on_capture=0.0`) — still invented, now labelled.**
- `game/src/interact/loot_inventory.gd:106-116`: *"kept ratios are PORT_DECISION (escape 1.0 /
  capture 0.0). No authored row was found… (parse_settings hard-codes them); KF104 proves only the
  escape branch… Labelled, never quoted as authored"* → `kept_ratio()` reads settings with those defaults.
- Producer hard-code confirmed: `tools/parse_settings.py:435-436`
  `"kept_on_escape": 1.0, "kept_on_capture": 0.0`.
- Identical at HEAD and WT (no staged/unstaged diff for `loot_inventory.gd`). So: invented =
  **CONFIRMED**; "fixed by sourcing an authored row" = **REFUTED** (no row exists; disposition is
  `PORT_DECISION` labelling, which audit 07's own remedy allowed as fallback).
- Adjacent sub-claim fixed: capture mislabel — `loot_inventory.gd:511-514` now sets
  `"capture": outcome == "capture"` instead of `outcome != "escape"`.

**(b) DisplayCase hold-take `max(authored, 0.5)` floor — class rule removed, floor code remains.**
- `loot_container.gd:774-779`: *"hold-take is NOT a class-substring rule… `l.requires_hold_take = false`"* (unconditional).
- But `game/src/interact/loot_item.gd:336-337` still applies `if requires_hold_take: return maxf(base, 0.5)`,
  and `:36-38` still documents the KF109 0.5 s floor rationale. The container spawn path no longer
  sets the flag (`loot_container.gd:779` unconditional `false` — Leaf A confirmed); any other setter
  would re-arm the floor.
- **Verdict (b): PARTIAL** — the audit-07 `INVENTED_LOGIC` row (class-substring rule in the container)
  is removed, but the invented floor survives in `loot_item.gd` and its justifying comment still
  cites KF109 (a chest-lockpick frame per audit 07).

### 2.5 Free-play KF104 reward gated? — PARTIAL: gated (CONFIRMED) ⇒ KF104 haul incomplete

Precise reading matters — three different gates:

- **Contract reward = 0 in free play:** `loot_inventory.gd:476-477` —
  `if outcome == "escape" and complete and GameState.run_credits_contract(): reward = contract_reward(…)`;
  `game/src/core/game_state.gd:801-806` `run_credits_contract()` returns `false` when `free_play or cleanout_run`.
  → reward gated out. **CONFIRMED.**
  **Consequence Depth-1's interim read understated (Leaf A):** KF104's Contract-Inactive escape
  shows £4,635 = 2,845 + 790 + **1,000 reward**; with the gate above a free-play escape banks only
  `score + stashed` — the £1,000 No-Contract reward never lands, so "haul fixed" holds only as
  **haul-minus-reward**. Net verdict **PARTIAL** (haul banking fixed; reward still gated out,
  arguably a live P1 vs KF104).
- **Haul banks in free play (KF104):** `game/src/core/save_system.gd:1703-1713` — *"free play BANKS
  the haul… old deliberate-zero contradicted the authored evidence and is deleted"*;
  `bank = maxi(money_taken)`, free-play branch only prints. `mission_controller.gd:379-394` likewise
  credits the escape unconditionally via `record_contract_complete()` (No-Contract XP per KF104–KF105 comment).
  → "free-play zero-bank" is **REFUTED** (deliberately removed); KF104 haul-banking is the shipped behaviour.
- **Stale comments contradicting the above (PARTIAL nuance):** `loot_inventory.gd:441-442`
  ("free play records the same numbers but SaveSystem.bank_payout banks 0"),
  `save_system.gd:1674-1675` header, and `mission_controller.gd:6714-6715` ("Free play … banks
  nothing") are superseded by `save_system.gd:1703ff`. Docs debt, not behaviour.
- Leaf A overclaim flags on 07: (a) "verified-clean" display-case row omits the live DESTROY-prompt
  mismatch (§2.2); (b) "free-play haul banking fixed" is haul-minus-reward (§2.5); (c) #451/#452
  "Fixed" vs trackers OPEN with no runtime proof this pass.

---

## 3. 09 claims — CONFIRMED (Leaf B returned; Depth-1 spot-reconciled)

Leaf B (`ses_da34fbd12ffe…`) returned all three; Depth-1 independently reproduced the load-bearing
lines (`gh` JSON parse, `REWRITE_SUMMARY.md:277-284`, `game/project.godot:29,41`, `git status --short`).

### 3.1 REWRITE_SUMMARY marks #449–456 Fixed but gh shows OPEN — CONFIRMED (with hedges)

- `docs/REWRITE_SUMMARY.md:277-284` (staged-new file, `A ` in status; not at HEAD):
  `#449 Fixed`, `#450 Fixed`, `#451 Fixed`, `#452 Fixed`, `#453 Fixed/decision`,
  `#454 Fixed`, `#455 Fixed locally (… CI --require-logs gap remains …)`, `#456 Fixed`.
- `gh issue view <n> --json number,state,title` for 449–456 → **all OPEN**:
  449 fog/ambient dual writers · 450 sky 650× · 451 multi-slot/display-case · 452 client timeout ·
  453 StateTree/timer/Evil Eye · 454 loadout · 455 gates · 456 Den deco.
- Hedge nuance (Leaf B, confirmed): #453 is `Fixed/decision` and #455 `Fixed locally`, not
  unqualified `Fixed` — but #449/#450/#451/#452/#454/#456 are unqualified while OPEN.
  **Verdict: CONFIRMED** — summary asserts closure GitHub does not reflect; no issue was closed.

### 3.2 breakpoint_mcp addon wired in WT project.godot — CONFIRMED (WT-only, absent at HEAD)

- WT `game/project.godot:29` `BreakpointRuntimeBridge="*res://addons/breakpoint_mcp/runtime_bridge.gd"`
  (autoload) and `:41` `enabled=PackedStringArray(…, "res://addons/breakpoint_mcp/plugin.cfg")`.
- HEAD: `git show HEAD:game/project.godot | grep -i breakpoint` → *(no output)*.
- `git status`: ` M game/project.godot` (unstaged, ~189-line editor-reformat-style diff) and
  `?? game/addons/breakpoint_mcp/` (untracked; no tracked files under it).
- **Verdict: CONFIRMED** — a debug addon + autoload + editor plugin are live in WT only; nothing
  committed. (Whether it is *wanted* locally is out of scope; the claim is about wiring.)

### 3.3 Untracked probe shrapnel — CONFIRMED

`git status --short | grep '^??'` → 13 entries, incl. **10 untracked probes**:
`game/tests/probe_candle_capture.gd`, `probe_candle_subuv.gd`, `probe_compose_check.gd`,
`probe_den_align.gd`, `probe_loading_overlay_stuck.gd`, `probe_mirror180.gd`,
`probe_shift_tap_hold.gd`, `probe_wick2.gd`, `probe_wick_geom.gd`, `probe_wick_measure.gd`,
plus `?? game/addons/breakpoint_mcp/`, `?? docs/audit_post_rewrite/`, `?? tools/test_build_port_copy_table.py`.
(Tracked `probe_*.gd` showing `M`/` M` are edits, not this shrapnel.)

---

## 4. Summary table

| # | Claim | Verdict | Key evidence |
|---|---|---|---|
| 1a | HEAD preloads deleted `lockable_door.gd` ×3 prod, staged-only fix | **CONFIRMED** | HEAD `mission_controller.gd:24`, `loot_container.gd:26`, `swinging_door.gd:25`; file absent HEAD+WT; staged → `lockpick_table.gd` |
| 1b | "+ 7 test files" extension | **PARTIAL** | Direction confirmed; count refuted — 11 test files at HEAD (3 direct load/preload, 5 `LOCKABLE_SCRIPT`, 3 helper-literal), all staged-fixed |
| 2.1 | Multi-slot #451 fixed | **CONFIRMED** (code) | `loot_container.gd:251-255,720-728` — already at HEAD |
| 2.2 | Display-case lock→smash closed | **PARTIAL** (bypass closed; prompt lies) | `loot_container.gd:481-485,500-512,527` — locked case + overlay offers `[HOLD] DESTROY`, hold returns silently |
| 2.3 | Client-timeout #452 | **CONFIRMED** (code) / runtime UNVERIFIED | `mission_controller.gd:7335-7341,6868,1130`; `net_manager.gd:260` @rpc |
| 2.4a | Keep-ratios invented | **CONFIRMED** invented, labelled only | `loot_inventory.gd:35-36,106-116`; `tools/parse_settings.py:435-436,478-481` |
| 2.4b | DisplayCase 0.5 s hold floor | **PARTIAL** | rule removed `loot_container.gd:779`; floor survives `loot_item.gd:336-337` |
| 2.5 | Free-play KF104 reward gated | **PARTIAL** (gate CONFIRMED ⇒ haul incomplete) | reward gated `loot_inventory.gd:476` + `game_state.gd:801-802`; haul banks `save_system.gd:1703-1713` — KF104 £1,000 missing |
| 3.1 | #449–456 "Fixed" vs gh OPEN | **CONFIRMED** | `REWRITE_SUMMARY.md:277-284` vs gh all OPEN (449–456); #453/#455 hedged |
| 3.2 | breakpoint_mcp wired in WT | **CONFIRMED** WT-only | `project.godot:29,41` WT; absent HEAD; `?? game/addons/breakpoint_mcp/` |
| 3.3 | Untracked probe shrapnel | **CONFIRMED** | 10 `?? game/tests/probe_*.gd` + addon dir + audit dir |

**Leaves:** Leaf A reconciled (§2.2 → PARTIAL prompt mismatch; §2.5 → PARTIAL haul-minus-reward;
Leaf A also confirmed §2.1/§2.3/§2.4a and HEAD↔WT identity of claim sections). No runtime/Godot
verification was run (read-only brief) — all §2 "CONFIRMED" verdicts are code-presence at live
`file:line`, not executed behaviour.
