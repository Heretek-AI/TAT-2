# Cycle 2 Phase A audit — 05_player_gadgets (Depth-1 lead)

Branch `rewrite` HEAD `6ff4bff5`. Mode: READ-ONLY audit. No Godot run
(lock held by gates) — every runtime/pass claim below is **UNVERIFIED
(no-run)** unless marked code-proven; code claims were spot-verified by
the lead at live `file:line` after leaf return. Ground truth discipline
per `docs/loop/MASTER_PROMPT.md`: Cycle-1 commits, tests, comments and
`PORT_DECISION` markers treated as suspect until checked in source.

## Cycle-1 touches audited — verdicts

- **M1 headroom + M2 coyote/buffer (`0e47036`)**: core logic HOLDS in
  code (grounded edge fires same-tick, timers cleared on fire); M1 is
  centre-line-only (below); 0.10 s windows carry an honest
  `PORT_DECISION` label but zero UE/measured provenance.
- **116-fix buffer-arming (`4432528`)**: descent half HOLDS (coyote
  fire requires fresh press, stale buffer cannot launch mid-descent).
  The stale-timer-across-traversal hole is **REFUTED as fixed** — see
  05-C2-14. Its #39 pin flips are AI-hearing, out of domain; no player
  test weakening there.
- **Dash seat 05-44 + carry sprint 05-35 (`7577a55`)**: seat-else-refuse
  (prefer B), Vistara preservation, and carry-cap arithmetic all PASS
  by code read. **P2#6 substantiated**: the comment at
  `thief_character.gd:1986-1990` cites DT_GearMetadata category + DA
  absence for *what dash is*, but prefer-B ordering and
  refuse-when-both-occupied are behavioural inference with no UE/KF
  proof — and **no `PORT_DECISION` label is present at the pin**
  (file-wide label census: 164, 617, 679, 682, 878, 1285, 1331, 2227,
  3579, 4759 — none near 1986; same absence at carry pins). Label is
  needed, or UE loadout-UI behaviour must be RE-proven and cited.
- **Dash-overwrite test flips (`d5719ca`)**: strictness kept or
  increased (exact-prior assertions in probe/M04); one softening spot
  (05-C2-27). Pre-fix failure by trace: yes (unconditional equip +
  slot-2 fallback overwrite). Execution UNVERIFIED.
- **P3#8 `probe_shift_tap_hold` (`266e7e3c`)**: verdict PARTIAL.
  The flip is code-accurate (hold-mode sprint is an immediate poll,
  `thief_character.gd:2508`, no hold-duration gate; the 0.25 s window
  gates only dodge) but contract-unsound: the stated tap=dodge /
  hold=sprint contract (`thief_character.gd:696-698`) is never enforced
  against sprint, so the probe now pins transient sprint-on-tap and a
  correct future fix would fail it. Leaf C also found the probe's
  provenance comments inaccurate (parent probe never fed `sprint` in
  the tap case; no such mid-tap assertion existed to flip — it was
  vacuous), and `docs/REWRITE_SUMMARY.md:295` still cites the stale
  pre-flip count `checks=7` (now 11 `_check` sites, static count).
- **CR457 entry thread located**: "fairy roll order" is live thread
  **#51** (1-based live order; `discussion_r4873782842`, anchor
  `pickpocket_fairy.gd:143`, coderabbitai Major/Heavy-lift,
  **unresolved, not outdated** — verified via live `gh` by Leaf D;
  the "#50-ish" estimate in the dispatch was off by one). Claim still
  valid at HEAD — see 05-C2-01. Leaf D counted 54 threads / 16
  unresolved-non-outdated live (counts drift vs the adversarial
  report's 23 at its earlier HEAD; the thread itself is confirmed).
- **Minor FIX-NOW sweep**: `CR457_MINOR_TRIAGE.md:44-56` enumerates
  only #64/#70/#143 + CR-M6×2 + CR-M7a/b/c — **zero player-domain
  FIX-NOW rows**; its headline counts (74 FIX-NOW / 166) are flagged
  unverified in-file (`:5-7`) and the source `/tmp/cr_nested.tsv` is
  absent. The player-domain residue below therefore comes from the
  05 audit docs (`05_player_gadgets.md`, `_fresh_05_player_gadgets.md`)
  re-verified against live code by Leaf E — most P1/P2 residues
  persist; three clusters are FIXED (health-hold `c712b17d`,
  carry-sprint `7577a557`, sprint/regen/climb `42e87f59`).

## Findings

| ID | P | tag | file:line | claim | evidence / UNVERIFIED | action |
|---|---|---|---|---|---|---|
| 05-C2-01 | P1 | BROKEN | `pickpocket_fairy.gd:141-152`; `guard_ai.gd:3243-3271` | CR457#51 fairy roll-after-award: `steal_carried_item()` (:143) awards key/cash, frees proxy, emits `carried_item_stolen` **before** the fail roll (:149); fail only re-merges pocket dict (:150) — player keeps goods on "failed" steal, guard state inconsistent | Code-verified lead+Leaf D; header comment :135-140 contradicts code; non-guard path :162-165 rolls before award (inconsistent); no failed-roll regression test (`test_cr457_gameplay_triage.gd:244-262` seeds passing roll only). Runtime UNVERIFIED | Roll before awarding transfer; add failed-roll API regression pin |
| 05-C2-02 | P1 | UNVERIFIED_PORT_DECISION | `pickpocket_fairy.gd:30-35,160` | 05-38 Major chance 1.0/6.0 kept vs GA Major 3.0 owner conflict; percent semantics unverified; `is_major_loot` read at :160 is sole hit in `game/` — never set, proxy path always rolls Minor 1% | Code-verified; honestly labelled `STATE UNVERIFIED / PORT_DECISION` :31-34. `_fresh_05:77` "all steals 1%" now stale (guard pockets derive major :144-145) | RE-prove GA chance+semantics or keep label + wire/remove dead meta read |
| 05-C2-03 | P1 | STUB_OR_NOOP | `pickpocket_fairy.gd:127-134,178-189` | 05-41 fairy toggle verb inert: ancestor walk seeks `toggleable_by_fairy`; zero producers in `game/src` ⇒ verb can never fire; latent: `queue_free()` even when target has neither `toggle()` nor `interact()` | Grep-verified (Leaf D+E); header :17-18 scopes it out honestly | Wire a producer or delete seam; guard consume on actual verb |
| 05-C2-04 | P1 | BROKEN | `smoke_projectile.gd:132-140,154-164` | Smoke arms 0.5 s on first contact and detonates at then-current position even if bounced/rolled away; UE is `OnProjectileStop` — no stop/sleep detection | Code-verified; core consts/extents verified-clean (:12-16, :164 CR457#31) | Gate detonation on stop/sleep state |
| 05-C2-05 | P1 | BROKEN | `slithersap_projectile.gd:134-139` | Sap spawns one centred puddle; authored 5–8-trace cluster (cone 35°, thickness 40–100 cm) absent | Code-verified; fixed legs confirmed (speed gate :36-40, MinVel :22, noise deletion :143-145, settle despawn :79-82 labelled) | Spawn authored trace cluster or record mismatch |
| 05-C2-06 | P1 | INVENTED_LOGIC | `wardrobe_ui.gd:258`; `save_system.gd:379-386,452` | 05-15+05-46 loadout defaults: wardrobe forces `out[2]="slither_sap"`; save `_default_loadout()` arg-less zipwire for both thieves + `tools[3]=vistara` | Leaf E code-read; not lead-spot-checked this cycle — UNVERIFIED beyond leaf trace | Bind defaults to authored DA loadouts |
| 05-C2-07 | P1 | UNVERIFIED_PORT_DECISION | `thief_character.gd:3579-3582` | 05-17 scramble MISSING: wall-climb substitutes whole scramble; `scramble` grep = comment only | Labelled `PORT_DECISION (05-17, scoped out)` — honest, still absent | RE-prove or implement scramble |
| 05-C2-08 | P1 | INVENTED_LOGIC | `thief_character.gd:3583-3677` | 05-20 wall-climb tick lacks authored 45/135° angles, deflection/corner/cancel-CD, climb-jump impulse | Leaf E code-read | Bind tick to authored climb angles/impulse |
| 05-C2-09 | P1 | STUB_OR_NOOP | `thief_character.gd:4363-4373`; `guard_ai.gd` (`apply_stagger` hits = 0) | 05-50 wire stun seam checks guards+meta then `apply_stagger` guards lack ⇒ inert | Leaf E grep-verified | Implement guard stagger API or remove seam |
| 05-C2-10 | P1 | STUB_OR_NOOP | `thief_character.gd:3018-3050`; `hearing_data.gd:116` | 05-57 wire crank/travel emits no `Hotwire_*` noise (launch leg previously deleted without replacement); stale `"wire"` stim string | Leaf E code-read | Emit authored Hotwire noise or record deletion |
| 05-C2-11 | P1 | STUB_OR_NOOP | `thief_character.gd` (grep `SprintingPanting\|panting\|landed` = 0) | 05-59 Landed 750 cm / Panting 400 cm emits and `PORT_TAG_TO_STIM` entries absent | Leaf E grep-verified | Add authored landed/panting stim legs |
| 05-C2-14 | P2 | BROKEN | `thief_character.gd:2575-2597` (vs early returns :2349-2484) | Stale `_jump_buffer_t`/`_coyote_t` freeze across traversal: decay/arm/fire only inside `if not climbing_now:`; cleared only :2591-2597 — never on mantle start, grapple vault, wire attach/detach, climb detach, crouch, modal/downed returns. Press jump falling → mantle → land later fires stale buffer; coyote survives whole climb/grapple flight. Introduced `0e47036`, **not** fixed by `4432528` despite "descent regression fixed" framing | Lead-verified block structure; per-return clear-absence by Leaf A trace. Runtime UNVERIFIED | Clear both timers on every traversal-state entry/exit; add stale-across-mantle leg |
| 05-C2-15 | P2 | UNVERIFIED_PORT_DECISION | `thief_character.gd:1986-1998` | **P2#6 verdict**: prefer-B / refuse-when-full rests on DT/DA category cites, not UE behaviour proof; **no `PORT_DECISION` label at pin** (asset cite covers category only; both-occupied arises via save roster). Stale doc: `FINAL_FIX_SUMMARY.md:497-501` still describes superseded overwrite | Lead-verified pin text + label census; no bypass via hotkeys (guard applies :1696-1703); save-apply seats dash directly by design (:852-854) | Add `PORT_DECISION (05-44)` at pin or cite UE loadout-UI RE proof; fix stale summary |
| 05-C2-16 | P2 | INVENTED_LOGIC | `thief_character.gd:2506-2550,2817-2826`; `loot_inventory.gd:211-212` | 05-35 carry-sprint: arithmetic PASS (5.4→2.16 exact), but `SprintingDisabled` simulated as speed cap only — `is_sprinting` persists, full-rate stamina drain + regen-delay continue at walk-capped speed. Prop carry (`:4674-483`) uncapped; body carry not implemented in port | Leaf B code-traced; lead-verified cap block context. UE applicability UNVERIFIED | Gate `is_sprinting`/drain on large-carry or label PORT_DECISION; check prop-carry |
| 05-C2-17 | P2 | UNVERIFIED_PORT_DECISION | `pickpocket_fairy.gd:197-205` | Target selection is stack-DFS (`pop_back`) ⇒ reverse-order first-loot wins, single roll after selection; UE uses `FindRandomItemOfCategory` (doc-derived per Leaf D) | Code-verified DFS; UE-side claim UNVERIFIED (needs dump) | RE-prove selection semantics; randomise or cite |
| 05-C2-18 | P2 | INVENTED_LOGIC | `thrown_bottle.gd:16,101-110`; `hearing_data.gd:79` | 05-29/30/61 bottle: shards/wine decal NOT implemented (comment :101-108); header claims ProjectileImpact 15 m, guards hear ImpactGeo 10 m; no 0.9 arc lob (`ArcParam` grep = 0) | Leaf E code-read | Reconcile tag/range; implement arc+shards or record |
| 05-C2-19 | P2 | INVENTED_LOGIC | `thief_character.gd:2392-2402` | 05-19/R31 lean: procedural `lean_dir*LEAN_OFFSET/ROLL` + wall clamp; no `AN_Lean*` montages | Leaf E code-read | Bind to authored lean montages |
| 05-C2-20 | P2 | INVENTED_LOGIC | `thief_character.gd:1616-1621,3655` | 05-21 ClimbDown: any-wall crouch hijack → fixed `velocity.y=-2.0`, self fall-immunity; no BPI point flow | Leaf E code-read | Model BPI climb-down flow |
| 05-C2-21 | P2 | INVENTED_LOGIC | `thief_character.gd:410-421` (uses :2475, :4285) | 05-55 grapple band consts `VAULT_Y 6.5 / MIN_RANGE 3.0 / WINCH 0.35 / GRACE 0.25 / STANDOFF 0.6` — no citation or label at consts | Leaf E code-read | Cite GE/data proof or label PORT_DECISION |
| 05-C2-22 | P2 | TECH_DEBT | dead cluster: `thief_character.gd:649,639,186,157,477,4670,539-540,175-176,2090-2096,2407,5751`; `slithersap_projectile.gd:25-26`; `anim_notify.gd:27-29`; `vfx_manager.gd:85` | 05-62(+new) best FIX-NOW Minor cluster: def-only/write-only `FAIRY_STEAL_RADIUS`, `SLITHERSAP_AIM`, `SAP_ARM_DELAY`, `CAMERA_FOV_SPRINT`, `_slot3_subtool`, `fairy_travel_time`, `WIRE_LAUNCH_HOLD`+no-op seam, `_viewcone`, `EXPLOSION_DELAY_S` (comment admits unused), `PUDDLE_RADIUS_M`, `FOOTSTEP_CLASSES`, `spawn_fairy_orb` | Leaf D+E grep-verified (sole-textual-hit checks) | Delete dead consts/seams in one mechanical pass |
| 05-C2-23 | P2 | INVENTED_LOGIC | `thief_character.gd:79,85,298,2639-2643,4816,4829,4396-4398,2651-2657,4821,4171` | Uncited movement values cluster: M3 steer 14.0 (ground+air), M4 `FLOOR_SNAP_LENGTH=0.3`, M5 auto-mantle on `jump pressed or wish>0.1` (no failed-probe cooldown), M7 `gravity=9.8`, dodge distance/cooldown + air `UP*2.0`, sap throw `(fwd+UP*0.35)*SPEED`, footstep loudness 3.5/1.5/8.0, `"dodge"` 2.0 m / `"disguise"` 3.0 m emits absent from `PORT_TAG_TO_STIM` | Leaf E code-read; values uncited at consts | Cite dump/GE proof per const or label PORT_DECISION |
| 05-C2-24 | P2 | INVENTED_LOGIC | `thief_character.gd:1819-1839,2004,2029,528,2032-2042` | 05-43/45/47 loadout seams: unseated-secondary→seat 2 (`:1834-35`) false-emits occupancy; `equip_tool` stores raw id while `is_tool_available` bridges ids (:2004 vs :2029); starter+vistara+seat-equality roster bypass returns true unconditionally (:2032-42) | Leaf B+E code-read; seat leg of 05-43 narrowed by `7577a55` dash guard | Normalise ids at equip; fix slot fallback emission |
| 05-C2-25 | P2 | UNVERIFIED_PORT_DECISION | `thief_character.gd:2953-2956` (`FullyCharged` grep = 0) | 05-53 crank gate now cites RequiredTags (grounded leg improved) but `Ability.Hotwire.FullyCharged` block unmodelled | Leaf E grep-verified | Model FullyCharged or label decision |
| 05-C2-26 | P2 | STUB_OR_NOOP | `thief_character.gd:923-941` | 05-36 traversal binding: `_load_traversal_tuning` reads JSON for wall-climb helpers only; speeds/capsule/FOV exports unbound | Leaf E code-read | Bind authored traversal exports |
| 05-C2-27 | P2 | TECH_DEBT | `net_manager.gd:580,599`; `hud.gd:2065,2070`; `audio_manager.gd:2971` | 05-63 "moth" residue branches remain after astral mechanic deletion (DA has 2 chars only; AGENTS: no "Moth" thief) | Leaf E grep-verified | Remove moth branches |
| 05-C2-30 | P3 | BAD_TEST_OR_GATE | `probe_shift_tap_hold.gd:102-105,97-101,118-120,83`; `thief_character.gd:696-698,2508` | **P3#8 re-derived**: flip code-accurate (immediate sprint poll, no duration gate; 0.25 s window gates dodge only) but inverts tap/hold discrimination — probe now pins sprint-on-tap, a correct contract fix would fail it; toggle-mode uncovered (probe forces off :83); provenance comments false (parent never fed sprint tap-case); `REWRITE_SUMMARY.md:295` checks=7 stale (now 11 sites) | Lead-verified poll + probe lines; runtime UNVERIFIED | Gate sprint on window expiry in production + restore mid-tap `==false`, **or** record transient-sprint as known defect; fix comments/count |
| 05-C2-31 | P3 | BROKEN | `thief_character.gd:1627-1638,766` | M1 headroom centre-line only: ray mask `1` full 1.78 m to apex, no skin (step-up precedent :3285 shrinks), capsule radius 0.32 m untested, layers 4/ward invisible vs player mask `1\|4\|WARD` — can stand into off-axis overhead geometry | Leaf A traced; blocked path itself correct (:1633-38) | Shape-cast with capsule radius + full mask |
| 05-C2-32 | P3 | TECH_DEBT | `thief_character.gd:1627` | Headroom fails open when `get_world_3d()==null` (`_stand_blocked` stays false → stands untested) | Leaf A code-read | Fail closed or explicit null-world leg |
| 05-C2-33 | P3 | UNVERIFIED_PORT_DECISION | `thief_character.gd:617-621` | `COYOTE_SEC=JUMP_BUFFER_SEC=0.10` — labelled `PORT_DECISION` (honest), zero UE/measured provenance; "match the traversal feel" unmeasured | Lead-verified label text | Measure vs UE CharMoveComp or keep label with feel-note struck |
| 05-C2-34 | P3 | BAD_TEST_OR_GATE | `test_movement_m1_m2.gd:113-210` | Tests pin existence, not windows: coyote pressed first airborne tick (any window ≥1 tick passes), buffer late-press inside any plausible window; no expiry, 116-descent, stale-traversal, off-axis-headroom, or `vy!=0`-gate legs. Commit runtime claims not re-run | Leaf A traced legs | Add negative/expiry + stale-traversal legs |
| 05-C2-35 | P3 | TECH_DEBT | `thief_character.gd:1997`; `hud.gd:121-123` | Dash refusal is `push_warning` only — HUD has dash icon but no refusal feedback/signal (silent refuse) | Leaf B grep-verified | Emit refusal signal/toast via HUD |
| 05-C2-36 | P3 | TECH_DEBT | `thief_character.gd:852-854,865-870` | Save-loadout apply seats dash directly from roster, bypassing empty-seat rule (roster authoring, by-design but undocumented at apply site) | Leaf B traced writers (sole writers :852,854,865,869,1993,1995) | Document as roster exception at apply site |
| 05-C2-37 | P3 | BAD_TEST_OR_GATE | `test_dash_seat_0544.gd:96` | Refusal asserted `!= "dash"`, weaker than exact-prior `==zipwire` used in probe/M04 | Leaf B read-traced; execution UNVERIFIED | Tighten to `==` prior equipped |
| 05-C2-38 | P3 | INVENTED_LOGIC | `smoke_projectile.gd:51,68,75,92`; `slithersap_projectile.gd:50,53,58-64`; `thief_character.gd:679,682,878` | Unlabelled invented presentation: smoke spin `(6,2,4)`/mass 0.5/radius 0.08/fallback 0.055, sap mass 0.3/radius 0.07/mesh-colours (no PORT_DECISION in either file). Dash duration/speed + Nisha duration are labelled (679/682/878) — values UNVERIFIED but honestly marked | Leaf D+E code-read | Label or cite presentation values |
| 05-C2-39 | P3 | BAD_TEST_OR_GATE | `probe_fairy_fail_radius.gd:73-87,135,198,4` | Pin-quality: static exemption (any-case "delet"/"05-39") lets commented live emit pass; runtime listens only for `pickpocket_spotted` tag; no roll-order assertion; header conflates thief 8.0 m with fairy 5.0 m deletion | Leaf D read; probe shape otherwise good (live turn :159-206) | Tighten exemption; add roll-order leg (pairs 05-C2-01) |
| 05-C2-40 | P3 | TECH_DEBT | `anim_notify.gd:86-93,129-138` | `hit_time` midpoint-of-span is invented aggregation instant, unlabelled; `poll` `Vector2.ZERO` no-hit sentinel collides with genuine zero-duration window at t=0. Whole-helper deadness UNVERIFIED (no textual `AnimNotifyClock` consumer; duck-typed callers possible) | Leaf D code-read | Label hit_time; use explicit hit flag |

Notes: IDs 05-C2-12/13/28/29 intentionally unused (leaf-local numbering
folded into 14/15/22/23). Fairy presentation consts (`pickpocket_fairy.gd:43-45,64,87`,
05-42) are labelled PORT_DECISION and kept — tracked inside 05-C2-38's
label-present contrast rather than as a defect. FIXED-in-Cycle-1 items
(health-hold, carry arithmetic, sprint/regen/climb coefficients) are
recorded in the verdicts above, not as rows.

Leaves: A=movement/M1M2+116, B=dash-seat/carry+P2#6 (re-dispatched once after progress-only reply), C=shift-tap P3#8, D=fairy/CR457#51+gadgets, E=Minor triage+residues (re-dispatched once after progress-only reply). Lead spot-verified: dash pin+label census, buffer block, fairy roll order, shift poll+probe, triage doc lines.
