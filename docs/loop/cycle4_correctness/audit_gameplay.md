# Cycle-4 Correctness — Depth-1 Lead A2 Gameplay Audit

- Lead: A2 (gameplay logic) · Domain: `game/src/player`, `ai`, `devices`,
  `interact`, `missions`, `stealth`
- HEAD audited: `4acab3c2` live at leaf start (brief said `aee166a0` —
  discrepancy recorded; tree moved to `7497e52f` during synthesis).
  Working tree dirty from parallel lanes — findings on dirty files are
  flagged `DIRTY` and refer to live lines at audit time.
- Method: READ-ONLY static analysis. 6 Depth-2 leaves, disjoint files,
  ≤6 concurrent (L1 player, L2 ai, L3 devices, L4 interact, L5 missions,
  L6 stealth+fallback-pattern sweep). No Godot runs by leaves (dump2
  owns GPU); no game-code edits by leaves; dump2 files preserved.
- Synthesis status: L1 (player) and L4 (interact) delivered FINAL.
  L2/L3/L5/L6 returned intermediates only (no findings payload) —
  their sections are **UNVERIFIED-pending** in §5 with the exact
  questions owned; they count 0 toward the new-finding totals below.
  Lead-verified spot checks (live `file:line` re-grepped at synthesis)
  cover the top-5 cites in §2.1.
- Inputs (both sides per finding): port live `file:line`; RE/dump side
  in `proof_census.md`, `port_decision_reclassification.md`,
  `r2_receipts.md`, `dump2_review_runs.md`,
  `citation_strength_audit.md`, extracted JSON/bytecode read by leaves.
- Dedupe: `census_triage.md` FIX64 checked FIRST (machine count at
  synthesis: `grep -cE '^\| BC-[0-9]+ \| FIX \|'` = 64, total 134).
  Duplicates are REF in §3, not counted as new.

## 1. Headline counts (machine-derived from §2 IDs)

| Bucket | Count | IDs |
|---|---|---|
| NEW P0 | 0 | — |
| NEW P1 | 6 | A2-P01, A2-P02, A2-P04, A2-I01, A2-I02, A2-I03 |
| NEW P2 | 16 | A2-P03, A2-P05–A2-P11 (7), A2-I04–A2-I11 (8) — see §2 (P03+P05..P11 = 8 player P2; I04..I11 = 8 interact P2) |
| **NEW total** | **22** | P01–P11 (11) + I01–I11 (11) |
| REF (FIX64/REBUT/RE-GAP duplicates) | 24 rows | §3 (L1: 15 grouped rows; L4: 11 rows incl. 4 relabel legs) |
| UNVERIFIED-pending leaf sections | 4 | L2 ai, L3 devices, L5 missions, L6 stealth (§5) |

Severity rule used by leaves: P0 = live parity-breaking wrong money/
safety outcome shipped silently; P1 = authored mechanic contradicted or
proven receipt unimplemented/dropped; P2 = invented constant/mechanic
with no receipt, bounded blast radius. No P0 claimed: every P1 below
either keeps the outcome class correct (wrong magnitude/rate) or sits
behind a seam absent in shipping (headless lockpick, I02 — still P1
because the fail-open path is one HUD-absence away from live play).

## 2. New findings

### 2.1 Top-5 (lead-verified live at synthesis)

1. **A2-I01 (P1) — Door secondary pivot never coupled; r2-proven
   subtract sign unimplemented.** PORT `swinging_door.gd:418-421`
   ("secondary swing sign … unresolved pending Ghidra G-A1; coupling
   the pivots now would guess"; spawner `mission_controller.gd:6043-6053`
   makes independent nodes per Pivot/SecondPivot record) vs RE
   `r2_receipts.md` T2 (`0x14504e230` PROVEN: secondary = base −
   offset, axis byte `+0x4c8`, float `+0x4a4`; "angle+offset is wrong
   direction"). BC-94 was RE-GAP pending this sign; the sign is now
   receipted and the port still defers. Closer: implement coupling per
   T2, frame-verify one DoubleBase pair.
2. **A2-I02 (P1) — Lockpick headless/null paths auto-unlock (fail-open).**
   PORT `loot_container.gd:726-742` (in-tree no-HUD timed auto-success
   `clampf(duration,0.35,1.2)`; null/off-tree tail sets `locked=false`,
   progress 1.0, `_open_container()` instantly — verified live) and
   `swinging_door.gd:1071-1093` (same timed leg + off-tree
   `lockpick_progress += 5.0/maxf(dmg,1.0)` invented numerator) vs RE
   ABSENT (no authored auto-success rule; GA_Lockpick graph not yet
   dumped). A locked container/door opens with zero pick success
   whenever the HUD seam is absent. Closer: GA_Lockpick completion
   rule; until then fail closed. **Fix attempted this session — see §4.**
3. **A2-I03 (P1) — Payout multiplier bonuses 0.1/0.1 dropped, zero
   consumers.** PORT `loot_inventory.gd:496-527` scales by difficulty
   only; `loot_stash.gd:119,128` face value ×1.0; getters
   `progression.gd:521-537` (verified live) have zero callers in
   `game/src` (grep at synthesis: definitions only) vs RE
   `DefaultGame.ini:802-803` (`Stashed…Bonus=0.1`, `Carried…=0.1`),
   `r2_receipts.md` T3 (+0x38/+0x3C PROVEN; no native stash-percent
   exists — the bonuses ARE the mechanism). Closer: native payout
   graph (TatDump BP_TATGameState/BP_TATPlayerState payout leg).
4. **A2-P04 (P1) — Fairy classifies every cash pocket as Major (6%).**
   PORT `pickpocket_fairy.gd:190-191` `is_major_pocket = value > 0`
   (verified live) vs RE: CDO Minor 1.0/Major 6.0 receipted
   (`BP_PickpocketFairy_FollowActor`, `audit_effects.md:148`); `value>0`
   means "cash, not key" (`guard_ai.gd:3345`, keys value 0 at `:549`);
   `GetRandomLootItem` semantics NEEDS-R2-DEEPER (`r2_receipts.md` T3,
   params +0x8/+0xC PROVEN). Every cash pocket rolls 6× the Minor
   rate; the proxy path (`:173`, meta with no setter in `game/src`)
   always rolls Minor. Closer: Ghidra `GetRandomLootItem` body.
5. **A2-P01 (P1) — Stagger durations invented, 2–3× under authored.**
   PORT `thief_character.gd:761-764` 0.5/0.4/0.6/0.3 (verified live),
   applied `:4985-4999` vs RE `GE_CauseStagger_Base.json:99-111`
   (MMC × Coefficient 1.5), `GE_CauseStagger_AOE/FallDamage.json:102-108`
   (×1.0), `MMC_StaggerDuration.json:37` (crouch ×0.7 via
   `ValueWithTag=0.7`); Default/FromChain carry no DurationMagnitude.
   Authored ≈1.5 s Base / 1.0 s AOE-Fall (1.05/0.7 crouched); port
   lockout 2–3× shorter, crouch-shortening unimplemented. Closer: MMC
   native body + `GA_Staggered_Default/FromChain` ubergraphs.

### 2.2 Player (L1, session `ses_d9bf42f95ffeiXZq7ljfUgOp8h`) — 11 NEW

- **A2-P01 P1** stagger (above, top-5).
- **A2-P02 P1 — Blackjack geometry invented.** `thief_character.gd:228`
  `BLACKJACK_REACH_M=2.4` (verified live; comment claims "2.2 m live
  hold" — ABSENT in cycle4 docs + `05_player_gadgets.md`), frontal
  refusal dot>0.35 at `:5229`, LOS `+UP*1.2` `:5237`. RE:
  `GA_Takedown_Targeting.json:888` TraceRange 1500 is reticle trace
  only; `BP_TakedownReticle.json` Range/Distance/Radius = 0 hits;
  authored interact range 1.75 (`:142`). Core melee KO reaches 37%
  past authored targeter. Closer: `GA_TakedownBehind` bytecode +
  Steam frame-diff of initiation distance/frontality.
- **A2-P03 P2 — Disguise-steal 2.8 m + facing invented.**
  `thief_character.gd:430` (verified live) "no UE source" in-comment;
  band `:4215-4216`, facing dot<−0.2/d>1.2 `:4258-4259`. RE: DT rows
  (`DT_DisguiseV3IntegrityReduction.json`) contain no steal-range row.
  Closer: `GA_DisguiseV3_CopyAppearance.json` targeting + live-read.
- **A2-P04 P1** fairy major-classify (above, top-5).
- **A2-P05 P2 — AnimNotify hit_time midpoint invented; meta-miss
  fail-opens to frame-0 KO.** `anim_notify.gd:83-92` midpoint (verified
  live); consumer `thief_character.gd:6229,6250`; fallback `:6230-6234`
  instant KO. RE: `anims_meta.json` `AN_BlackJack…` windows span
  [0.28,0.50], port fires 0.39 (+110 ms). `anim_notify.gd` UNPROVEN
  (`proof_census.md:134`). Closer: AnimBP notify-state semantics +
  frame-diff.
- **A2-P06 P2 — Sap body unreceipted; pre-collision gate fail-open.**
  `slithersap_projectile.gd:50` mass 0.3, `:53` r=0.07, `:58-64` mesh
  r=0.06/emission 0.6, no physics material; gate fallback `:117`
  post-bounce velocity. RE scalars receipted
  (`BP_MagicSlime_ExplodingProjectile.json:294,335,340,341`); Mass/
  radius ABSENT in CDO; authored mesh sphere ≈30 cm
  (`SM_SlimeBomb.json:514-519`) vs port 14 cm ball. Closer: SphereComp
  subobject CDO radius + `PHYS_SlimeBomb.json`.
- **A2-P07 P2 — Smoke mass/spin/fallback-mesh invented.**
  `smoke_projectile.gd:38` mass 0.5, `:45` r=0.08, `:62-66` fallback
  r=0.055 rough 0.7, `:96` spin (6,2,4). RE receipted scalars
  (`BP_Projectile_SmokeBomb.json:829,832,833,182`); Mass/Angular
  ABSENT; authored sphere 8.26 cm (`SM_Bomb_Smoke.json:123`). Closer:
  ProjectileMovement subobject dump.
- **A2-P08 P2 — Smoke no-camera fallback teleports cloud 2.5 m.**
  `thief_character.gd:4542-4545` `fwd*2.5`, TTL literal 25.0, bypasses
  projectile + authored 0.5 s DestroySeconds; contrast sap null-path
  `:4502-4504` fails loud keeping charge. Closer: none — delete leg /
  mirror fail-loud.
- **A2-P09 P2 — Fairy toggleable-by-fairy verb invented on inert seam.**
  `pickpocket_fairy.gd:127-134,214-225` toggle-beats-steal dispatch +
  unbounded ancestor walk; flag set by nothing in `game/src` (grep:
  fairy reader only). RE: UE `ATATPowerSource._toggleableByFairy`
  existence cited in-file `:15-18`; verb semantics ABSENT. Closer:
  `TryPickpocketLoot` bytecode + `ATATPowerSource` toggle body.
- **A2-P10 P2 — Grapple winch/vault impulses invented.**
  `thief_character.gd:181,2566,2580-2581,2586-2587,432-433,4387-4392,439,443`
  (hold 0.12 "no UE source", winch floor 0.3, arrival/vault ramps,
  vault-Y 6.5, standoff 0.6). RE: zipwire subset receipted
  (`player_tools.json`); all impulse constants ABSENT in
  `CT_Tool_Wire.json` (read full). Closer: `GA_Hotwire_Child_Launch`
  ubergraph / frame-diff arrival velocity. (Range band itself is
  oracle-ticketed REF, §3.)
- **A2-P11 P2 — Auto-mantle probe thresholds invented.**
  `thief_character.gd:3507,3509,3521,3535,3561,3569` probe heights/
  reach/normal/distance/headroom (crouch need_h 1.05 vs authored
  capsule 1.0 at `:66`). RE: gate receipted (MaxHeight 4.0/25°,
  `:191-192`); probe geometry ABSENT, justified from E2E seams.
  Closer: full `_mantleSettings` dump + initiation capture. (Clip-band
  leg is BC-99 REF.)

L1 verified-receipted clears (no finding): movement exports + VelocityFOV
ramp (`08_native_cpp_ghidra.md:66` + dump2 H24 350), `DASH_COOLDOWN 10.0`
(`GE_Dash_Cooldown.json:34-37`), disguise drain suite (DT rows exact),
wire stun/cooldown (`CT_Tool_Wire.json:22-39`), pickpocket tool angle/
range 9.0/2500, smoke/sap authored scalars, fall curve copy
(`fall_damage.json` keys = fallback `:1149-1154`), blackjack dmg 40/75,
fairy CDO numbers, `DodgeDuration 0.3` coincidence
(`GA_Traversal_Dodge.json:1026`).

### 2.3 Interact (L4, session `ses_d9bf42f93ffe3k8JnzsFMvY5vW`) — 11 NEW

Dirty legs: `escape_gate.gd`, `loot_inventory.gd`, `swinging_door.gd`,
`world_pickup.gd` carry other-lane comment-only relabels
(`PORT_DECISION`→`STILL_UNVERIFIED`, no behaviour change) — all cites
live lines on dirty tree.

- **A2-I01 P1** secondary pivot (above, top-5). **A2-I02 P1** lockpick
  auto-unlock (above, top-5; fix §4). **A2-I03 P1** payout bonuses
  (above, top-5).
- **A2-I04 P2 — Container jam noise = Picked (3 m), not Jammed (10 m).**
  `loot_container.gd:670` tag `"lockpick"` vs door `:1020`
  `"lockpick_jammed"` ✓. RE `DT_HearingStimProperties.json:473-510`
  (Jammed 1000 cm / Picked 300 cm). Closer: one-line emit fix.
- **A2-I05 P2 — Loot bucket pick = invented position hash.**
  `loot_container.gd:166-170` `posmod(int(|x*12.9898+…|),size)`; same
  marker → same item every run. RE: bucket lists authored, selection
  law ABSENT (audit-07/triage grep 0 hits). Closer: BP bucket runtime
  graph / repeated-open capture.
- **A2-I06 P2 — Invented-value fallbacks (spawn pool / quest 2500 /
  default 75).** `loot_item.gd:165-174` (full list incl. ≤1 placeholders
  when no row qualifies), `:195,243-250` unknown tag → 2500 (authored
  only for flagship row), defaults 75 at `loot_item.gd:14`,
  `loot_container.gd:861,871`. Closer: fail-closed per audit-07 P0 #29
  pattern.
- **A2-I07 P2 — `_fit_prop_scale` invented upscale.**
  `loot_item.gd:264-288` (<0.08 m → 0.35/0.55/0.45 targets; 1.6 m
  threshold). RE: audit 07 #18 ticketed downscale only. Closer:
  authored prop-scale row / capture measure.
- **A2-I08 P2 — DisplayCase LOCK ignores authored band; offered on
  empty config.** `loot_container.gd:571-578` `maxi(lock_level,1)`,
  captured min/cap (`:288-289`) unused; `containers.json`
  DisplayCaseD `lock_config={}` yet LOCK offered by substring
  (`:538,571`). Closer: per-class lock-config dump; suppress on empty.
- **A2-I09 P2 — `uses_per_stash=1` hardcoded in producer.**
  `tools/parse_settings.py:441` literal (consumer honours count).
  RE ABSENT+search: no Uses field in `BP_LootStashInteractable*.json`;
  authored `PromptStashUsesRemaining` consumed (`loot_stash.gd:57-61`)
  implies multi-use representable. Closer: stash CDO uses row probe.
- **A2-I10 P2 — Thrown-bottle 6.0 s despawn unsourced.**
  `thrown_bottle.gd:60`. RE ABSENT (speed/noise/friction/damage
  receipted H-H25). Closer: bottle lifespan CDO probe.
- **A2-I11 P2 — Slippery clamp 4.0 invented.** `slip_puddle.gd:191`
  `clampf(prev*1.6,0,4.0)`; ×1.6 GE authored (07-54), ceiling not.
  Closer: GE magnitude bounds or drop clamp.

L4 verified-receipted clears: door swing 90°/0.4 s + broken ×2.0 (native
ctor TAT.hpp), lockpick cancel 200 cm, jam 5/10/20/40 Lv1–4, door
Picked/Jammed tags, escape 240 s/multi-use/SummonBox 350-350-150 +
re-arm wired (`mission_controller.gd:6647,6734`), 12-slot cap + costs
1/1/3, slip-puddle constant set (07-52…61), bottle speed/noise,
street-car constants, ladder-truck CDO. Ghost/Shadow multipliers
ABSENT in interact scope (live in `GameState`, out of scope).

## 3. REF — duplicates vs census_triage FIX64 (not counted NEW)

Player (L1): BC-32 sprint-stamina FIX · BC-33 tap/hold+buffer FIX
(coyote values BC-111 REBUT, PD `:617` RELABEL) · BC-42 zipwire strand
FIX (impulse formulas split out as A2-P10) · BC-70 loadout RE-GAP ·
BC-71 dash values + PD `:690/:693/:2002` RE-GAP/RELABEL · BC-75 dash/
dodge/jump noise FIX (PD `:4801` REVERT) · BC-83 chain-limit REBUT ·
BC-84 sap despawn/range/ammo FIX (PD sap RELABEL; bias PORT_ONLY
`runtime_oracle_plan.md:293`) · BC-89 fairy presentation REBUT ·
BC-28 fairy order REBUT (percent semantics PD RELABEL + r2 T3
NEEDS-DEEPER — classification leg split out as A2-P04) · BC-91 scramble
RE-GAP (now partially implemented `thief_character.gd:1061-1083,3688-3791`
since census — residue = BC-91 closer) · BC-98 crank rank FIX ·
BC-99 mantle clip RE-GAP · BC-110 Vistara RE-GAP · PD `:889` GE
permanence RELABEL · PD `:1296/:1342` KO presentation RELABEL ·
oracle-ticketed dodge-kit/lean/climb/steer cluster
(`runtime_oracle_plan.md:288-296`) · emission-cap/visual cluster
(`audit_effects.md:116-160`).

Interact (L4): BC-14 cap-as-level FIX (still live as triaged) · BC-36
one-per-slot FIX (residual `:922` fallback labelled) · BC-85
`opened=true` before uses-check FIX (literally still live
`loot_container.gd:766-773`, prompt survives via `stash_uses`) ·
BC-94 secondary sign RE-GAP → harvested as A2-I01 now sign is PROVEN
(r2 T2) · BC-84 refill-all FIX/REVERT · BC-131 `is_inside_tree` FIX ·
BC-40 close-onto-occupant RE-GAP · BC-21/35/45/47/126 consumer REF ·
BC-117 lantern flicker FIX · PD RELABEL legs on dirty files
(`escape_gate.gd:320`, `loot_inventory.gd:151`, `swinging_door.gd:773`,
`world_pickup.gd:25/:41`) · jam Lv5/6 80/160 INFERRED (authored rows
stop at 4).

## 4. Fix attempts this session (interact P1 closables)

**Verdict: NOT EXECUTED — BLOCKER B-A2-3.** At synthesis `pgrep -af
Godot_v4` showed live runs (`run_tests.gd` PID 661406 under
`godot_locked.sh`, `test_respawn_wave1.gd`) plus a flock queue of
waiting lanes (11–12 Godot-matching procs across polls). Repo rule:
never edit `game/` while a Godot process is running (scripts load
lazily, edit between runs only) — so no test-first edit was made.
Both targets are also dirty/in-flight in other lanes
(`swinging_door.gd` staged-comment diff; spawner pairing lives in
actively-edited `mission_controller.gd`), compounding B-A2-4.
Ready-to-execute plans, for the first clean window (re-grep lines
first): (1) I02 fail-close — delete timed auto-success + null-tail
unlock in `loot_container.gd:726-742` / `swinging_door.gd:1071-1093`,
leave locked + emit `lockpick_updated(false,…)`; regression =
existing probe expectation must flip: `probe_p1_doors.gd:369`
currently PINS the fail-open ("headless timed unlock … then the
swing") — update it to assert locked stays locked off-HUD, FAIL
pre-fix / PASS post-fix. (2) I01 coupling — pair Pivot/SecondPivot
by actor in spawner + setter math base−offset per r2 T2
(`+0x4c8` axis / `+0x4a4` float); verify with a two-pivot fixture
asserting opposite-phase sync. Until a clean window + quoted
`PASS` output exist, both fixes are `not verified`.

## 5. UNVERIFIED-pending leaf sections (no findings payload received)

Intermediates only were received; the questions below are **open —
not cleared, not findings**. Counts in §1 exclude these domains.

- **L2 AI** (`ses_d9bf42f95ffd6xD142cAUK6K2X`) — intermediate: "Files
  1–4 read. Continuing through hearing/sight/nav/statetree." Owned:
  (a) NEW numeric constants in guard/civilian/hearing/sight/nav/
  statetree beyond PD rows (guard `:133/:380/:472/:2301/:3023/:3143/:3334`,
  civilian astral `:598/:674`, hearing crouch `:108` REVERT, occlusion
  fail-open `:77/:82`, reaction prune `:309`); (b) hand-FSM vs authored
  StateTree states against dump2 H9/H10/H11 ticking (mission run=0
  504/24 + 550/22; Den run=4 only) and A30 (459 states/467 transitions
  UNVERIFIED in dump2); (c) lose-sight per-class application (GuardBase
  25.0 `AIC_GuardBase.json:1449/1462/1475` vs Bouncer 30.0
  `AIC_Bouncer.json:365`, offsets PROVEN r2 T5) — single default or
  per-class in `sight_model.gd`/`guard_ai.gd`; (d) `guard_carried_item.gd`
  ZERO-PROV behaviour; statetree interpreter/trace/tree_model ZERO-PROV
  + writer_spike STRIP legs.
- **L3 devices** (`ses_d9bf42f94ffdPgDE8dzBRC4Zfe`) — intermediate:
  breakable-health Value-vs-curve semantics unresolved (`_maxHealth`
  15/5 dump vs 150/50 port, Defense_Small curve) before claiming.
  Owned: (a) turret BP-vs-native discipline — CDO `_fireRate` 0.5 /
  leading 0.5 / uncertainty 0.0 (native+travelled H1–H6) vs port choice;
  tracking 22/110/0.33 ABSENT-in-exe (r2 T1); variants 90/180/360/
  Triggered (D2E3 census 41/18/5/3 + 1 native); friendly producer
  absent (BC-50); (b) device power/policy FSM (power_source/junction,
  turret deviceState/swivel/alarm seconds, alarm_eye 6.0 s hold vs
  2 s camera, pressure plate, beams incl. BC-04 foyer); (c) null
  `starts_on`→ON + dedupe-drop (BC-80/BC-03 legs); ZERO-PROV files
  (acoustic_portal, device_geometry, junction, magnetic_lock,
  noise_alarm, power_source). Dirty: `alarm_eye.gd`, `vault_door.gd`.
- **L5 missions** (`ses_d9bf42f93ffd1dnzQ5Mh6Olo6x`) — intermediate:
  proximity patrol pairing (not in PD/BC lists) + dump-line pinning
  (letter grace, smoke TTL, safe-room clear radius, foyer icon).
  Owned: (a) guard caps 4/6/8 + spawn bounds 3.0/0.25 vs 116
  AlwaysSpawn/90 groups (BC-72 RE-GAP; phantom leg verified fixed at
  `mission_controller.gd:5214-5226` by triage — re-verify live);
  (b) 480 s fallback/clock precedence legs in-file, respawn hold 2.0,
  lockdown dwell (HL-3), cheese spin 1.4, dropped-loot 0.3→1.5 m,
  warm ambient floor REVERT; (c) empty-plan→invented pattern across
  spawn/den-pedestal paths; den lamp toggle/fill (BC-38 closer).
  Dirty: `safe_room_dressing.gd`, `mission_controller.gd` (live at
  synthesis).
- **L6 stealth** (`ses_d9bf42f92ffeGE2Rj5hvKk62dz`) — intermediate:
  short-circuit (slithersap) producer constants + gramophone leg for
  pattern sweep. Owned: (a) light_probe thresholds, noise_bus
  step-decay/event caps (PD `:40/:47` RELABEL; native decay undumped
  `TAT.hpp:13010`), surface_resolver alias/multiplier fallbacks
  (unknown surface/tag → default?); (b) SpeedOfSoundSq=0.0 live
  (dump2 H7) vs any port sound-speed assumption; queue_max=4 (H12);
  (c) cross-domain empty→invented pattern instances (stealth-owned
  hunt; domain findings belong to L1–L5).

## 6. BLOCKERs

- **B-A2-1 (closer blocker, P04/P09/I03/I04-class):** native bodies
  unisolated — `GetRandomLootItem`, `ATATPowerSource` toggle,
  `MMC_StaggerDuration`, payout graph, GA_Lockpick. r2 T3 verdict
  NEEDS-R2-DEEPER (Ghidra via vtable) stands; no static exe path
  exists (`r2_receipts.md` T1–T5). Findings above are therefore
  receipted-as-ABSENT, not guess-fixed.
- **B-A2-2 (evidence blocker):** L2/L3/L5/L6 delivered intermediates
  only → ai/devices/missions/stealth NEW-finding coverage is
  UNVERIFIED-pending (§5). This audit's totals cover player+interact
  only (137-file domain, 2 of 6 leaves landed). Re-dispatch owners
  named per leaf session ID in §5.
- **B-A2-3 (GPU blocker for §4 fixes):** Godot flock contended at
  synthesis (live `godot_locked.sh run_tests.gd` + queued lanes,
  `pgrep` output §4). Fix verification polls ≤15 min for a clean
  window; never edit during runs. If no window opens, fixes land
  as edited-but-`not verified` with the exact command quoted.
- **B-A2-4 (dirty-tree blocker):** interact dirty files are
  comment-only today, but `mission_controller.gd` + tests are being
  actively edited by parallel lanes; interact P1 edits must re-grep
  live lines immediately before editing and must not stage other
  lanes' hunks.
