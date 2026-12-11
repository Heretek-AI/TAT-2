# CR457-BREAKPOINT-DECISION — breakpoint_mcp unit (PR #457, branch `rewrite`)

Read-only triage by Depth-1 Lead CR-B. CodeRabbit text treated as untrusted;
every claim below was re-verified against live files on `rewrite` @ `d5719ca9`
(comment anchors are at `aba091e4`; line numbers unchanged at HEAD).
No Godot/make runs (per brief). Sources: `gh api .../pulls/457/comments
--paginate` (47 inline), `.../issues/457/comments` (11, incl. CodeRabbit
collapsed nested rounds).

## Recommendation: **(B) REMOVE from PR**

Delete the addon + its MCP wiring from PR #457 (exact list §4). It entered
this branch as an unrecorded local trial — there is no `PORT_DECISION`, no
owner, and zero tracked tests — and is now promoted, by commits whose
messages hide it, into an enabled editor plugin that ships in every export.
Hardening it in-PR is 7–12 dev-days on vendored third-party code to keep a
dev convenience the game does not depend on (grep-verified, §3).
Defer-isolated (C) retains ~90% of the work and all of the liability while
still shipping the payload. Removal is reversible: upstream is MIT
(James Livingston, addon v1.24.0, `plugin.cfg:5-6`) and can be re-vendored
later as its own reviewed proposal with strict mode + export exclusion.

## 1. Counts

| Surface | Count |
|---|---|
| PR #457 inline threads (all files) | 47 |
| breakpoint_mcp inline threads | **10, all Major** (CR #13–#20, #29, #38) |
| breakpoint_mcp nested Minors | 26 distinct issues (union of 4 CR rounds; ~35 postings incl. re-worded duplicates across rounds; 8 named-file blocks in latest round `7574164851`) |
| Addon size | 9,340 GDScript lines / 14 tracked files (`git ls-files`) |
| Tracked tests covering addon | **0** |

## 2. Inventory — Majors (all still-valid at HEAD)

| CR# | Sev | Claim (1-line) | Still-valid? Live anchor |
|---|---|---|---|
| #13 | Major | Editor accepts unbounded pre-auth buffered input; no size/age cap before auth check | **YES** — `bridge_server.gd:122-127` (`get_data(available)` → `c["buf"] += …`), auth only at `:171-179` after full line |
| #14 | Major | `put_data()` blocking write can stall editor thread on slow peer | **YES (code)** — `bridge_server.gd:209`, no out-queue/backpressure anywhere |
| #15 | Major | Runtime twin of #13: unbounded pre-auth receive buffer | **YES** — `runtime_bridge.gd:317-322`, gate in `_handle_line` after full line |
| #16 | Major | Runtime twin of #14: large audio/screenshot replies block game thread | **YES (code)** — `runtime_bridge.gd:413` `peer.put_data(…)` |
| #17 | Major | Setter invoked before type-reject; signal side-effects fire, restore can't undo | **YES** — `runtime_bridge.gd:720` write → `:722-729` compare/restore; twin at `operations.gd:789-797` |
| #18 | Major | Concurrent frame-steps race `Engine.time_scale` ownership; stale restore wins | **YES** — `runtime_bridge.gd:1886-1902` save/set/await/restore, no busy flag; `_time_scale:2152-2156` unguarded |
| #19 | Major | Transient audio capture removal rebuilds bus effects added mid-capture | **YES** — `runtime_bridge.gd:2097-2099` `remove_bus_effect` with no effect-chain recheck (own comments `:2003`ff acknowledge rebuild cost) |
| #20 | Major | Missing-resource decode returns `null` ≡ explicit null → silent clear + "success" | **YES** — `variant_json.gd:127-133`; `runtime_bridge.gd:719-722` (`values_equal(null,null)` → `applied`, no restore) |
| #29 | Major (Security) | Secret-mint failure ⇒ `_auth_required=false` yet listener opens; all peers auto-authed | **YES** — `bridge_server.gd:60-69,47-53,113`; twin `runtime_bridge.gd:263-266`. Deliberate upstream fail-open (`bridge_secret.gd:35-36`) — still fail-open; reaches `operations.gd:575` `project.set_setting` unauthenticated. Runtime env-secret path (`:251-257`) fails closed, proving inconsistency |
| #38 | Major (Security) | Secret file written with umask permissions, never restricted to owner | **YES + live proof** — `bridge_secret.gd:51-56` (no chmod possible in GDScript API used; read path `:38-44` also unrestricting); live `game/.godot/breakpoint_mcp.secret` is mode **644** (`stat`). `.gitignore:10` covers VCS only |

Blast radius if kept: any local process (or other local account, given #38)
can drive scene CRUD, `runtime.call_method` (arbitrary in-game calls),
input injection, project-settings writes — loopback-only is the sole
network boundary (`127.0.0.1:9080`/`:9081`, `bridge_server.gd:49`,
`runtime_bridge.gd:225`).

## 3. Inventory — nested Minors (distinct union; verdicts by inspection)

| File:line | Claim | Verdict |
|---|---|---|
| `.mcp.json:7` / `opencode.json:10` | Hard-coded `GODOT_BIN=…/.local/opt/godot-4.7.2/…` breaks other installs | YES — both files verbatim (§5) |
| `README.md:3` | Upstream link `../../../README.md` lands on TAT-2 root README | YES — `README.md:3` |
| `README.md:22` + `plugin.cfg:4` | "Every mutation"/"full undo/redo" claim false: `filesystem.move` (`operations.gd:2314`), `project.set_setting` (`:575`), `resource.set_property` (`:2184`) register no undo | YES — all three handlers inspected |
| `README.md:28` | Example sends `node.add` pre-auth → `unauthorized`+close | YES — `README.md:28-29` vs `bridge_server.gd:171-179` |
| `README.md:32` | `../../../docs/TOOL_CATALOG.md` link target does not exist | YES — `find` empty repo-wide |
| `bridge_server.gd:127` / `runtime_bridge.gd:322` | Per-chunk UTF-8 decode corrupts split multibyte chars | YES — decode before `_drain_lines` in both |
| `bridge_server.gd:167` | Non-string `method`/`secret` may abort `_handle_line` before `_deny_unauth` | PLAUSIBLE, unverified live — `String(…)` at `:167,173` vs runtime's `str()`; low sev either way |
| `bridge_secret.gd:51` | Concurrent first-mint race: two processes mint different secrets | YES — non-atomic check-then-write `:38-56` |
| `bridge_secret.gd:54-56` | `store_string` failure ignored; secret returned anyway | YES — `:54-56` |
| `error_remedies.gd:48` | `bad_track` remedy recommends `anim_get_track_keys` (itself needs valid track) | Remedy text YES (`:48`); handler side not re-verified this lane |
| `plugin.gd:73` | Autoload cleanup keyed on current strict flag, not install ownership | YES — `:49` install vs `:73-74` remove |
| `runtime_bridge.gd:1376` | Node-state assert uses `node.get()`; indexed keys (`position:x`) read null | YES — `:1376` vs `Codec.read_property` elsewhere |
| `runtime_bridge.gd:1503` | Perf assert passes `checked:0` when monitor unknown | YES — `ok = regressions.is_empty()` `:1503-1511` |
| `runtime_bridge.gd:1616-1618` | Screenshot region outside both images compares empty crops → pass | YES — `get_region` with no bounds check |
| `runtime_bridge.gd:1894` | `kind:"both"` steps physics only | YES — `:1894-1901` |
| `runtime_bridge.gd:463-466` | Logger callback drops concurrent entries / writes ring off-thread | YES — `_in_capture` guard `:463-467` |
| `runtime_bridge.gd:719-722` | Explicit null to nonexistent property reports `applied` | YES — no existence check before readback-success (family of #20) |
| `status_dock.gd:48` | Copied client config omits configured bridge ports | YES — `server_entry:46-52` env = `GODOT_PROJECT` only (also unpinned `breakpoint-mcp` vs pinned `1.95.0` in configs) |
| `variant_json.gd:65` | `{1:…, "1":…}` keys collapse via `str(k)` | YES — `:65` |
| `variant_json.gd:67-70` | `PackedByteArray` missing from array encode → `Unsupported` | YES — list omits it; fallback `:87-89` |
| `variant_json.gd:99-100` | Literal dicts containing `__type__` hijacked as codec tags | YES — `:99-136` |
| `variant_json.gd:231-233` | Approximate numeric compare equates distinct ints | YES by inspection — `values_equal:231-234` |
| `variant_json.gd:234` | Packed arrays never `==` decoded plain Arrays | YES by inspection — `:234` |

## 4. Reference map (grep-verified)

- **Only tracked code reference outside the addon:** `game/project.godot:294`
  `enabled=PackedStringArray("res://addons/tat2_review/plugin.cfg",
  "res://addons/breakpoint_mcp/plugin.cfg")` (PR diff: +1/−1).
  `git grep -ln breakpoint_mcp` over `game/ tools/ build/` → only that line.
  No game/test/tool code preloads or calls the addon.
- **No committed autoload:** `[autoload]` (`project.godot:13-22`) = 9 entries,
  none breakpoint. But `plugin.gd:49` `add_autoload_singleton` injects
  `BreakpointRuntimeBridge` into every editor session (strict unset ⇒ false,
  verified: no `breakpoint_mcp/runtime/strict` in `project.godot`), and
  `export_presets.cfg:10` `export_filter="all_resources"` (exclude only
  `scenes/review/**`) ships all addon GDScript in every PCK. Runtime plane is
  inert-by-policy in release (`bridge_secret.gd:89-104`
  `runtime_listen_policy`) — mitigations noted in
  `docs/audit_post_rewrite/_fresh_09_rewrite_diffs_tech_debt.md:156` (6b),
  which still demands strict+exclude **or remove**. Inert-by-policy ≠
  excluded-by-construction.
- **Wiring added by this PR:** `.mcp.json` (+12, `daec71ff`) and
  `opencode.json` (+16, `648bd15b`) — both `npx -y breakpoint-mcp@1.95.0`
  (runtime fetch, unpinned transitives), `GODOT_PROJECT=game`, machine-local
  `GODOT_BIN`. No secrets, no literal `/home/<user>/` paths (clean sub-points).
- **Provenance:** added `b0b4d095` "feat: add in-editor status/config dock…"
  (+10,103 lines per `_fresh_09:52` — the dock message hides the vendoring),
  enabled `daec71ff` (a docs commit). Prior audit rated it P0/P1
  "do not commit" (`09_rewrite_diffs_tech_debt.md:97,227`; `_fresh_09:155`
  6a/6b); `docs/FINAL_FIX_SUMMARY.md:122` still falsely claims
  "excluded; untracked, not staged". No entry in
  `docs/audit_post_rewrite/PORT_DECISION_INVENTORY.md`.
- **Local-only residue:** `*.gd.uid` sidecars (gitignored, `.gitignore:63`),
  `game/.godot/breakpoint_mcp.secret` (mode 644, gitignored).

## 5. Options costed

**(A) KEEP+HARDEN** — must-fix security items with estimates:
#29 fail-closed ×2 planes XS–S (~0.25 d ea); #13/#15 pre-auth caps+timeout
S (~0.5 d ea, byte-buffering also kills the UTF-8 Minors); #38 `0600` via
`OS.execute("chmod")` + existing-file restriction S–M (~0.5–1 d, POSIX-only
story needed); #14/#16 nonblocking bounded out-queues L (~2–3 d ea);
#17 pre-reject both planes M (~1 d); #18 clock lock S–M (~0.5 d);
#19 transient recheck S–M (~0.5 d); #20 decode-failure sentinel M (~1 d).
**Total ≈ 7–12 dev-days + tests for code with 0 existing tests**, then
perpetual vendored-fork maintenance (broken README links, addon 1.24.0 vs
host 1.95.0 drift). Rejected: pays fork-forever cost for a non-game feature.

**(B) REMOVE from PR** (~0.5 d, recommended). Exact lists:
- Delete dir `game/addons/breakpoint_mcp/` — tracked: `LICENSE`, `README.md`,
  `bridge_secret.gd`, `bridge_server.gd`, `error_remedies.gd`, `icon.png`,
  `icon.png.import`, `operations.gd`, `pause_latch.gd`, `plugin.cfg`,
  `plugin.gd`, `runtime_bridge.gd`, `status_dock.gd`, `variant_json.gd`
  (plus untracked local `*.uid` sidecars).
- Delete `.mcp.json`, `opencode.json` (sole consumers of the addon; keeping
  them leaves dead wiring pointing at a missing plugin).
- Edit `game/project.godot:294`: drop
  `"res://addons/breakpoint_mcp/plugin.cfg"`, keep `tat2_review`.
- Follow-up (separate docs commit, non-blocking): correct
  `FINAL_FIX_SUMMARY.md:122` + waiver premise per `_fresh_09:155`.
- Executor verify: `git grep breakpoint_mcp` → docs-only;
  `check_scripts_compile.gd` clean (nothing else preloads the addon);
  reply+resolve all 10 inline + nested threads pointing here.

**(C) DEFER isolated** — keep files, wontfix threads. Rejected: still ships
enabled plugin + PCK payload + session autoload injection; requires
resolving Security Majors as wontfix on shipped code; isolation
(strict=true + export exclude + disable plugin) is ~90% of removal effort
while retaining the liability.

## Blockers

None for the decision itself. Executor needs one owner confirmation: no
in-flight local-only MCP workflow depends on this checkout's addon
(removal restores the pre-branch state; upstream re-install is trivial).
