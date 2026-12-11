# C4 audit3 — Traversal completeness (whole-verb map)

**HEAD** `4acab3c22161d2bd4781433b538641b4edb4e4a5` · read-only static audit ·
dirty tree preserved (nothing staged/edited by this audit except this file) ·
leaves: L1 vertical ✓, L2 stealth movement ✓, L3 carry+tools **cancelled** →
lead completed the carry census directly. **Runtime not verified** (no Godot
run this audit; all verdicts are static file:line code-reads).

Ground-truth sources: `extracted/json/Character/Player/BP_Player_Base.json`
CharMoveComp CDO, `tools/parse_gameplay.py` → `game/data/generated/gameplay/
character_movement.json`, `abilities_runtime.json` (122 GAs), `hearing.json`
(DA_LoudnessModifiers + DT_HearingStimProperties), `player_tools.json`,
`CT_StaminaSystem` / `CT_Tool_Wire` / `Curve_CarryTargetThrowStrengthVsDirection`
curve tables. Cross-refs: B3-01…31 (`audit2_physics.md`), wave-3 audit
`docs/audit_line_by_line/05_player_gadgets.md`, KF049/KF066 (zipwire footage).

## 1. Verb coverage table (UE vs port)

Legend: **WIRED** value+behaviour match · **PARTIAL** behaviour present, authored
constants/mechanics substituted · **STUB** shell only · **MISSING** no
implementation · **ABSENT** no authored verb exists to port.

| # | Verb | UE authored (dump cite) | Port (`game/src/player/thief_character.gd` unless noted) | Anim 1P (C2 x-ref) | Stamina / legality gate | Verdict / sev |
|---|---|---|---|---|---|---|
| 1 | Walk | MaxWalk 360 cm/s; air-control 0.5; walkable floor 60° (`BP_Player_Base.json:10831,10829`; gen `character_movement.json:3,9`) | `walk_speed=3.6` export (:294), steer lerp grounded 14.0/air 7.0 (:2706,2716), `floor_snap` 0.25–0.30 | `AN_Walk_F_1P` (`animation_library.gd:114`) | — | **WIRED / P3** — value exact; export never bound to generated JSON (inspector desync debt, audit-05:10) |
| 2 | Sprint | +90 base +90 fwd = 540 cm/s (`:10686-87,10831`); stim Footstep.Running 20 m Heavy | `sprint_speed=5.4` (:295,2633); hold or toggle (:1676-80,2605-15); fwd-only increment not modelled (any wish dir) | `AN_Sprint_F_1P` (:115) | Drain CT `StaminaPerSecond.Sprint` −5.0 × GE coef 0.65 = −3.25/s, 1.0 s regen delay (:2643-65) | **WIRED / P3** |
| 3 | Crouch walk | MaxWalkCrouched 180, half-h 50 cm (`:10832,10835`); **no crouch footstep stim row** (54 DT rows) | `crouch_speed=1.8` (:296,2631); capsule 1.0 m (:66,1702); head-hoist lerp (:2491); stand-up headroom-ray (:1688-1703) | `AN_Crouch_F_1P` (:117) | Guard sight ×0.75 ≥2.75 m / ≥2.0 m COMBAT (`guard_ai.gd:164-193`); civilian sight **no** pose factor (`civilian_npc.gd:630-668`) | **PARTIAL / P2** — crouch-hearing = Walking 4 m (no authored crouch row to map; PORT_DECISION `hearing_data.gd:105-114`); cadence 0.5 s invented (`noise_bus.gd:65-74`) |
| 4 | Prone / crawl (locomotion) | Only downed/KO presentation: `AN_Knockdown_Prone`, `AN_Crawl_Idle`; `GE_GrantPlayerDowned` speed÷1.5 (audit-05:49). **No prone stance in CharMoveComp** | Downed zeroes planar velocity (:2472-73); crawl clip defined, **never played** (`animation_library.gd:242-251`; `thief_character.gd:1396-97`) | knockdown loop only | — | **STUB / P1** (downed scope) — no slowed crawl; POI/KF054 framing already reuses the clip path partially |
| 5 | Jump | JumpZ 550; gravity `DefaultEngine.ini:654` −1500 cm/s² ≈ 15.0 m/s²; GA blocked `[Negative, Carrying, Monocular.Vision, JumpDisabled]` | `jump_velocity=5.5` ✓ (:297) but `gravity=9.8` (:298) → apex ~154 cm vs authored ~101 cm; instant assign (:2697,:2702); no hold/crouch gate; coyote+buffer 0.10 s invented (:639-643), buffer arms on `velocity.y!=0` (:2690) | `jump_inair` | No blocked-tag check in jump branch (:2683-2705) | **PARTIAL / P0** (B3-01 gravity) + P1 coyote/buffer + P2 tags |
| 6 | Dodge (tap Shift) | `GA_Traversal_Dodge` 0.3 s; 4 directional montages; cost GE `StaminaPerSecond.Dodge` −5.0; blocked `[Negative, Carrying]` + owned `JumpDisabled` | Dur 0.3 ✓; dist 3.0 m / cd 1.0 s / 10 m/s invented (:742-44,4918); air-dodge `+UP*2.0` invented (:4931); stamina −5 wired (:4917,4930) | always fwd `AN_BlackJack_Dodge_F_Montage` (`animation_library.gd:171-178`) | Blocked while `_is_carrying()` (:4895) ✓ matches GA | **PARTIAL / P2** — magnitude unmeasured; direction anims collapsed to forward |
| 7 | Dash (SecondaryTool) | `GA_Dash`: ActivationRequiresMoveInput, ApplyFallImmunity, cooldown GE 10.0 s (short 5.0 s variant); **no speed/duration constant in dumps** (audit-05:37); blocked `[Negative, Carrying, AbilitiesDisabled]` | 0.2 s / +8.0 m/s / 10.0 s labelled PORT_DECISION (:712-719); move-input gate + fall immunity wired (:4820-36); cooldown GE lookup (:4798-4810); noise 3.0 m invented (:4861-64) | `dash`-role clip | **0 stamina** (no CostGE) — port `_spend_stamina` note :5246 ✓; consumes a Secondary seat (:2051-72) | **PARTIAL / P2** — 5 s/10 s duality collapsed; magnitude unverified |
| 8 | Vistara diamond | Toggle overlay → `Status.ThiefVision`; **not a movement verb** | Thief-vision toggle only; correctly out of numbered slots (:1886,2051-59) | — | — | **WIRED (non-movement)** — do not re-add as traversal |
| 9 | Auto-mantle | MaxHeight 400, MaxAngleFacing 25°, `allowMantleFromCrouch:true`; ledge `ClimbHeight.max 250` **separate** (`BP_Player_Base.json:10712,10746,10689`); anim sets Move_Run/Jog/Walk/Crouch/WallClimb/Air | `try_auto_mantle` (:3491-3654): probes `[0.3,0.5,1.1,1.7]×0.85` (:3507-09), wall-dist ≤r+0.25 (:3535), top ray +4.25→0.45 (:3544-49), band 0.45–4.0 (:3561); limits **hardcoded copies** (:191-192), generated `mantle_max_height_m/angle/allow_mantle_from_crouch` **0 reads**; ledge 2.5 m unread → 2.5-4.0 m auto-mantles directly; clip by height band only (:3630-41); crest grace 0.12 s (:258) | `AN_Mantle_*` roles; crouch `AN_CrouchMantle_100` | No GA blocked-tag check (Mantle `[Negative, Carrying]`) | **PARTIAL / P1** (B3-15) — trace geometry entirely port-invented, corroborated-by-proof-census only |
| 10 | Vault (railing) | **No authored mechanism**: traversal census = Climb/ClimbDown/Crouch/Dodge/Jump/Lean/Mantle; `AN_*Vault*` = 0 files; older-clip railing vault (`clip_1795033698901/BREAKDOWN.md:591`) absent from steam_full PORT_FINDINGS | "vault" = clip-role name for crouch-mantle (:3648) + zipwire arrival hop `GRAPPLE_VAULT_Y=6.5` (:432,:2581, uncited). **No AABB vault exists** — mantle probes are yaw-facing rays with 25° gate (:3498,:3526) | — | — | **ABSENT-as-authored / info** (B3-20). Wave-2 "authored AABB ignores yaw" class: **not present here** (see §4) |
| 11 | Scramble / wall-climb (ST12 Lattice, ST13 Ivy, ST24 ClimbablePipe) | Base: dash 250/0.1 s/accel 1200, scramble 100/0.25 s; ST12 Lattice `{Speed250, dur120, MinStart−800, MinStop100, MinCeiling225, MaxAngle40, MaxPitch−30, JumpPhysics.Vel(−420,0,420), JumpEnabled:false}`; ST13 Ivy `{Speed125, dur120, angles 45–135, deflection 25, corner-70, dash-dur 0.1}` (`BP_Player_Base.json:10618,10748-10800`) | Gate wired (:3727-3737; evidence :998-1046, `surface_resolver.gd:139,153,167` tokens); velocity = scramble speed/duration via `_scramble_settings` (:1061-1083 → :3752-57) — reads **only** speed/dur/max_angle; `_wall_climb_speeds` (:1092) **zero gameplay callers** → authored 0.1 s dash window never applied as dash; single 0.65 m ray @1.1 m (:3714-15); invented `\|ny\|>0.35` (:3724), press-dot >0.3 or jump-held (:3727); accel hardcoded 12.0 (:254,:3779); ST13 angles/corner/jump fields **dropped by producer** (`parse_gameplay.py:315-322`) | `climb_wall` looped `AN_Climb_WallToMantle_200CM` (`animation_library.gd:166`) | Climb.Base 0.0 read (:3785) — coincidentally correct (Assisted override also 0.0); large-carry ×0.3 consumed (:3776-79); **no Carrying/Negative gate** | **PARTIAL / P1** (B3-12/13/14) |
| 12 | Ledge-grab (hang) | `_ledgeSettings.ClimbHeight.max 250`; DAM_LedgeGrab_{Scramble,WallClimb,Mount,OnGround} hang sets | **No ledge-hang state**: crest grace hands straight to mantle (:3646); `climb_idle`→`AN_Climb_Ledge_Idle` defined (`animation_library.gd:167`) but **zero players** | — | — | **MISSING / P1** (folded in B3-15) |
| 13 | Wall-jump / corner traversal | Base: `JumpPhysics.Impulse(500,0,200)`, `bAllowHorizontalCornerTraversal:true`; ST13: JumpEnabled:false, angles 45–135, deflection 25, `MinAngleCornerTraversal 70`; scramble JumpEnabled:false everywhere | Jump press is *attach* trigger (:3727); `climbing_now` skips jump branch (:2683) → **no wall-jump off any surface**; single forward ray, detach on miss → no corner traversal under either flag value; producer emits impulse (`parse_gameplay.py:493-496`), consumer reads **none** (`wall_climb_jump_*` grep src = 0) | — | — | **MISSING / P1** jump-off (B3-14), **P2** corner (latent under ST13 flags) |
| 14 | ClimbDown (placed points) | `GA_ClimbDown` + `BP_ClimbDownPoint_{Base,ManorLadder_x8,PipeDoubleTurnLadder}`; ChildEffect `GE_ImmuneToFallDamage` | **System absent** producer+consumer (grep = 0); invented crouch-on-wall descent −2.0 m/s (:3769), fall-peak reset (:3772), `_try_climb_down` (:4938-44) | `climb_wall` reused | — | **MISSING / P1** (B3-22) |
| 15 | Ladder truck | Extension 500 cm (yard 580/alley 400), 5.0 s timeline; **never climbed in captures** | `ladder_truck.gd:29-31` admits zero traversal ("no climb volume is invented here"); prompt/state/extension faithful (:45-66,:196-212) | — | — | **WIRED as prop / traversal ABSENT-authored** — correct to leave unclimbable unless footage proves a route (audit_line 07:266 UNVERIFIED) |
| 16 | Zipwire / hotwire cable | DA Range 2000/Speed 2300, arrival 100, charges 4, crank 6.0→4.0/min 0.5; cooldowns Secondary 5.0/Primary 10.0 (`CT_Tool_Wire`); `CT_WireLength` 1000→1600 by **rank**; `EHotwireTargetType{Travel,Stun}`; cable width 5.0 cm | Values hardcoded-equal (`WIRE_RANGE=20` :160, `PULL=23` :161, charges 4 :190); `player_tools.json` **never loaded** (comments :431,:669 only); `CT_WireLength` absent both sides → traces 20 m vs authored 10–16 m; anchor rules invented `validate_zipwire_target` (:4357-4401); stun = inert `has_method("apply_stagger")` seam (:4465-75, admitted :4460-64); cable r 0.022/dia 4.4 cm (:3261-62); shaping invented: winch 0.35 s (:2566), +1.4 UP bias (:2586), vault Y 6.5 (:2581), standoff 0.6 (:3043), grace 0.25 (:439). Cooldown/crank partially data-driven (:4453) | crank bones `ZIPWIRE_CRANK_BONES` (:6096) | Charges×cooldowns; hearing stims Hotwire_* 5-6 m Light (no port emitters on attach/travel — check C2) | **PARTIAL / P1** (B3-17/18) + P2 shaping (B3-19) |
| 17 | Rope | `SM_RopeCoilA/B` props + stagger icon only; **no rope-traversal verb** | none | — | — | **ABSENT both sides / info** (B3-21) — correctly nothing invented |
| 18 | Swim / wade | **No MaxSwimSpeed/mode in dump**; ShallowWater = neutral-loudness physmat only (`noise_bus.gd:27-28`) | No swim handling (grep 0) | — | — | **MISSING / UNVERIFIED P3** — needs explicit negative evidence (water volumes census) before closing |
| 19 | Lean (Q/E) | `GA_Lean_Base` + Left/Right incl. crouch variants (`abilities_runtime.json` GA_Lean_Base_C); blocked `[Negative, MovementMode.Custom.Mantle]` | Procedural head offset 0.45 m / roll 0.14 / wall-clamped 0.6 m (:73-75,:2495-2505,:3794); **montages never played**; works while mantling? (no Mantle-mode block) | none (camera offset only) | Peek changes exposure without authored montage pose | **PARTIAL / P2** |
| 20 | Body carry / KO-drag | `GA_CarryTargetThrow` (TargetAnimation.Throw event, MovementMode set, `Curve_CarryTargetThrowStrengthVsDirection` 500/800 by dot −0.6…1.0) + synced-carry base blocked by `Status.Carried/Carrying` (`abilities_runtime.json`); `GE_CarryingLargeCarryLoot` SuspiciousAction | **No body drag/shoulder-carry anywhere** (grep src = 0 for drag/shoulder/body_carry); KO'd guards lie prone (`guard_ai.gd:1057,1110` knockdown) but cannot be moved/hidden; prop carry is separate (#21) | — | — | **MISSING / P1*** — *severity pending route proof: is body-moving an authored route in captures (KF hides body?), or cosmetic? Dump proves the verb exists; footage census needed. Carry-throw curve exists in tables, 0 consumers |
| 21 | Prop / large-carry loot | `GE_CarryingLargeCarryLoot{Mult 0.6, SprintingDisabled, SuspiciousAction}`, `_Climbing` ×0.3; 8 `IsLargeCarry` DT rows; `GA_LargeCarryLoot_Drop` | `loot_inventory.gd:53-59,229-253` 0.6/0.3 data-driven ✓; sprint caps at walk first (:2635-39) ✓; climb ×0.3 (:3776-79) ✓; physical prop carry+throw `carried_prop` (:4578-4611, anchor 0/-0.35/-0.75, wall-clamped drop :4677-90); `_is_carrying()` gates dash/dodge (:4818,:4895) but **not** jump/mantle/climb (GA_Jump/Mantle/Climb all block `Status.Carrying` — port's prop-only reading at :4776-85 is a PORT_DECISION needing a cite) | carry poses via tool-id sets | — | **WIRED (slow) / P2 gate gap** |
| 22 | Hedge / bush concealment movement | `EnterExitHedge` stim 750 cm (`hearing.json`); `GE_HidingSpot_Hiding`→`Status.InHidingSpot`; Foliage loudness 0.0; HidingSpot profile: QueryOnly, blocks Visibility, ignores Pawn | Foliage 0.0 via resolver tokens (`surface_resolver.gd:154`); HidingSpot QueryOnly layer 32 non-blocking (`level_loader.gd:549-555`) but **no consumer opts into layer 32** for sight (grep: assignment only) → bushes don't break guard sight; **zero** `EnterExitHedge` emitters; no `InHidingSpot` consumer in guard/thief; `NavArea_Bushes` = guard nav-cost only (`nav_steering.gd:4`) | — | — | **PARTIAL→STUB / P2** — silent-surface only; no sight break, no enter/exit noise (C2 x-ref: hedge-enter anims?) |
| 23 | Narrow-gap squeeze | No authored squeeze verb found in traversal census or GA list (122 GAs) | Crouch capsule 1.0 m / r 0.32 m is the only fit mechanism; gap fit = level geometry vs capsule (no squeeze anim/state) | crouch set | — | **ABSENT-as-authored (provisional) / P3** — capsule-vs-gap census per map not run; verify no sub-1.0 m authored gaps require a prone pass |
| 24 | Stance transitions | Shift = Run **and** Dodge double-bind; L3 = Dodge/RunToggle (audit-05/W5 note `thief_character.gd:725-735`) | Crouch instant toggle, no authored transition time (:1681-1702); Shift tap<0.25 s = dodge, hold = sprint PORT_DECISION (:1791-1807,:4882-87) | — | — | **PARTIAL / P2** |

## 2. Surface interactions (detail)

- **Climbable-surface gate (ST13 consumer wiring):** producer now emits
  `surface_wall_climb_by_name` + `surface_scramble_by_name` (Lattice/Ivy/
  ClimbablePipe pinned set, `parse_gameplay.py:271-343,487-488`; tests
  `test_parse_gameplay.py:76-89,218-222`). **Consumer wiring is half-done:**
  the *gate* is wired (`_wall_climb_surface_allowed` :1035-1046, name evidence
  :978-992) and *scramble speed/duration* is live (:3752-57), but the ST13
  *wall-climb* datum (`{1.25,1.25,1.25,0.1}`) sits in `_wall_climb_speeds`
  (:1092) with **zero gameplay callers** — so the authored 0.1 s dash-attach
  window and sustained-face speed never drive velocity (B3-12). Gate caveat:
  no shipped code sets `surface_type/ue_surface` metas (`surface_resolver.gd:209`
  keys, setters grep = 0 in `game/src`) → evidence is mesh/material **name
  tokens** with silent Stone fallback (:102,442); an authored-physmat mesh
  without a token fails closed.
- **Latch flags unread (latent):** `scramble_enabled`, `wall_climb_enabled`,
  `try_auto_mantle_during_scramble`, `check_if_wall_wide_enough_to_climb=false`,
  `wall_climb_accel_m_s2=12.0` emitted (gen `character_movement.json:61-62`,
  `parse_gameplay.py:483-496`) — 0 consumer hits; behaviourally coincident
  today (width-check false = UE also skips; accel value happens to equal the
  hardcoded 12.0). B3-16.
- **Door swing blocking:** leaf is `AnimatableBody3D` layer 1 / mask 0
  (`swinging_door.gd:547-550`, dirty working copy); shapes disabled past
  `OPEN_DISABLE_DEG` 70° with deferred layer zero (:594-602). Below 70° the
  swinging leaf **does block/shove the player capsule** (layer 1 in player mask)
  — UE parity unverified (openable-door allowed profiles `DefaultGame.ini:297-302`
  fold into the layer-1 collapse, B3-24). The leaf also blocks zipwire/mantle/
  wall-climb traces (all mask 1), so a vault/zip over a railing-door can attach
  to the leaf itself. No player-vs-leaf push-out tuning found.
- **Hedge/bush:** see row 22. The QueryOnly layer-32 assignment exists
  (`level_loader.gd:555,6143`) but sight/hearing/light masks never include 32
  → authored "blocks Visibility, ignores Pawn" is **not honoured** on the
  perception side (B3-23). Moving through a bush is traversal-free but also
  detection-free of any *negative* — silent (0.0) yet fully visible.

## 3. Stealth-movement loudness (gait bands vs DT rows)

Authored hearing has exactly **two** footstep rows: `Footstep.Walking` 400 cm
Light, `Footstep.Running` 2000 cm Heavy (`hearing_data.gd:105-116`;
`hearing.json` stimuli). There is **no crouch row and no loudness value in the
stim struct** (`FTATHearingEventStimSettings` has no Loudness field;
`noise_bus.gd:40-50` PORT_DECISION step model). Port emitter loudness
(crouch 1.5 / walk 3.5 / sprint 8.0 m, `thief_character.gd:2759-63`) is
**discarded for authored tags** — range governed by the stim row; gait resolved
from emitter flags only (`noise_bus.gd:125-142`; the old invented loudness
bands ≥6/≤2 were removed, 06-16). Consequences at HEAD:

| Gait | Emitter loudness (discarded) | Effective authored range | Cadence (invented) | Surface mult (DA) |
|---|---|---|---|---|
| Crouch | 1.5 m (`:2761`) | **4 m Walking row — identical to walk** | 0.5 s (`:2783`) | Carpet/Foliage/Grass/Ivy/Dirt 0.0; Glass/Metal*/Stone 1.5 |
| Walk | 3.5 m (`:2759`) | 4 m Light | 0.4 s (`:2786`) | (legacy path: `loudness × surface_mult`) |
| Sprint | 8.0 m (`:2763`) | **20 m Heavy row** | 0.28 s (`:2785`) | panting stim 4 m authored, **no port emitter** |

- **Pose-driven detection radii:** guard vision crouch ×0.75 (≥2.75 m; ≥2.0 m in
  COMBAT), sprint ×8, Neutral-only height-diff curve to 0 at 3.0 m
  (`guard_ai.gd:164-193,255-262,1624-1652`); speed→light floor curve wired
  0→0.1 over 0–600 cm/s (`light_probe.gd:152-167`, `guard_ai.gd:1736-41`).
  Civilian sight has **no crouch/sprint pose factor** (`civilian_npc.gd:630-668`).
  There is no authored "pose radius" beyond these — sprinting is detected at
  8× range, crouching at 0.75×, prone does not exist as a pose.
- **Missing movement stims (no port emitters):** `Landed` 7.5 m Light (fall-jump
  landing, `OnLandNoiseStimThresholdIfCrouched 0.705` authored), `FallingDamage`
  7.5 m, `SprintingPanting` 4 m (10.0 s delay authored), `Hotwire_Attached/
  ActiveTravel/Crank` 5–6 m, `EnterExitHedge` 7.5 m. Dash/Dodge emit legacy
  loudness (3.0/2.0 m, `:4864,:4923`) with no authored row → legacy path only.
  Mantle/wall-climb/scramble emit **nothing** — climbing a Lattice wall beside a
  guard is silent by omission, not by authored 0.0 row.
- **Slippery/wet traversal:** `slip_puddle.gd:132-168` documents JumpDisabled
  wired via `jump_velocity=0` seam, friction/braking ×0 **skipped** (no var
  seam) — loudness/friction interaction with gait unverified.

## 4. Edge cases

- **Vault over railings / AABB-ignores-yaw class:** *does not exist in this
  codebase.* There is no authored vault verb (§5 row 10) and the port has no
  vault AABB — mantle is 2D yaw-facing rays with a 25° facing gate, so a rotated
  railing segment is tested in the player's facing frame, not an axis-aligned
  box. The wave-2 "staged-only AABB, dumps 0 hits" note
  (`docs/re_validation/_wave2_verify_01_03.md:53`) is an unrelated collision-
  census entry. **Real adjacent risk:** mantle probe width is `0.85 m` forward
  with a 0.1 m sweep sphere — a *thin* railing top inside the 0.45–4.0 m band
  mantles as a full ledge even when the authored ledge-grab (≤2.5 m + hang
  anim) would have required a grab state; and a rotated (yawed) low wall can
  satisfy the facing gate from one side only, detach-free.
- **Stair headroom:** step-up is UE-shaped (`STEP_UP_MAX_M=0.45` =
  CharMoveComp.MaxStepHeight 45 cm, :86-93): destination-floor probe +
  **landing headroom ray** for the actual capsule (1.78 stand / 1.0 crouch,
  :3389-98), riser band (0.02, 0.45] (:3387), walkable-normal slope branch
  (:3330-56,3338-42). Step-down mirrors it (:3418-44, accept band 0.30 m).
  Crouch stand-up under a soffit is refused by a centre-ray (`:1692-97`) —
  correct for headers, but a ray (not a capsule sweep) can pass a header that
  only clips the capsule shoulder (r 0.32). Nav agent step = 45 cm matches
  (`nav_runtime.gd:173`). **Verdict: WIRED / P3 residual (ray-vs-sweep).**
- **Slope limits (60°):** `FLOOR_MAX_ANGLE_DEG=60.0` (:84) applied **only to
  the player** in `_build_body` (`floor_max_angle`, :1522); also gates the
  step-up/down slope branches (:3340,:3433). `project.godot` sets nothing;
  guards/civilians never set `floor_max_angle` (grep `src/`: only :1522) →
  Godot default (45°) for AI capsules vs authored 60° — guards will refuse
  authored-walkable 45–60° ramps the player climbs. `WalkableFloorZ 0.5`
  (cos60) consistent. **Verdict: WIRED (player) / P2 (AI asymmetry).**
- **Mantle vs step-up band edge:** ledges ≤0.45+0.05 m with no jump held are
  refused by mantle (:3567) so step-up owns them; >0.5 m needs jump or
  grounded auto-mantle only when `is_on_wall()` (:2747-51). A 0.45–0.5 m
  "guard band" exists where neither path fires without jump — by design
  (MANTLE_STEP_GUARD_M :137) but worth a live stair-census, not verified here.
- **Zipwire over railings:** anchor validation rejects `blocking_volume` hits
  and floor/below anchors (:4378-91) but a railing (layer-1 world) is a legal
  anchor face — UE `BP_Hotwire_Anchor` classification is graph/native, not in
  dumps, so travel-vs-stun choice at a railing is port-invented either way.
- **Wall-climb on rotated faces:** single forward ray + `|ny|>0.35` invented
  gate (:3715,:3724) replaces authored 45–135° wall-angle band: a 50° sloped
  Lattice roof face (within authored 45–135) with `ny=0.64` **detaches** in
  port; a near-vertical face at glancing yaw the ray misses detaches too
  (no corner traversal to carry around the edge).

## 5. Top defects (consolidated, severity-ordered)

1. **P0 — Jump gravity 9.8 vs authored −1500 cm/s²** (`thief_character.gd:298`;
   producer hardcode `parse_gameplay.py:171`; gen `character_movement.json:9`).
   Apex 154 cm vs ~101 cm — every jump-gated route (ledge reach, mantle
   jump-req band ≤0.45, zipwire arrival) is calibrated against the wrong arc.
   Spec test exists untracked (`test_cycle4_physics_b3.gd:85-105`, red by
   design, **not run** this audit).
2. **P1 — Ledge-grab missing; mantle limits unread.** 2.5 m ledge cap +
   DAM_LedgeGrab hang sets dropped; generated `mantle_max_*`/`ledge_climb_*`
   have 0 consumer reads, hardcoded copies at :191-192 (B3-15).
3. **P1 — ST13 wall-climb datum dead + scramble preconditions dropped.**
   `_wall_climb_speeds` zero callers (B3-12); ceiling 2.25 m, velocity windows,
   pitch −30°, start-boost, expiration all emitted-but-unread (B3-13); jump-off
   + corner traversal never implemented (B3-14).
4. **P1 — Zipwire authored reach unimplemented.** `CT_WireLength` 10→16 m by
   rank absent both sides; port traces 20 m DA range everywhere (B3-17);
   Travel/Stun split inert by construction (B3-18).
5. **P1 — ClimbDown placed-point system absent** (UE x8 manor ladders + pipe
   turns); invented −2.0 m/s crouch-descent instead (B3-22). Ladder truck
   correctly unclimbable-as-authored.
6. **P1 — Body carry/KO-drag missing** (row 20): `GA_CarryTargetThrow` + throw
   curve + `Status.Carried` exist in dumps, zero port implementation. Severity
   pending footage route-proof; do not invent without it.
7. **P2 cluster:** crouch-hearing parity with walk (no authored row — decision
   needed, not a bug per se); civilian sight ignores pose; AI floor-angle
   asymmetry (45° default vs authored 60°); hedge concealment sight-break +
   `EnterExitHedge` emitters absent; movement stims (Landed/Panting/Hotwire)
   unemitted; lean montages unplayed; dodge/dash magnitudes PORT_DECISION;
   latch flags unread (latent); GA blocked-tags (`Carrying` on Jump/Mantle/
   Climb) not honoured for prop carry (PORT_DECISION at :4776-85 needs a cite
   either way).

## 6. BLOCKERs

- **BLOCKER (audit scope):** no runtime verification was run (read-only static
  audit per brief; GPU serialisation rules respected). Every verdict above is
  code-read evidence, not live measurement. The untracked red regression spec
  `game/tests/test_cycle4_physics_b3.gd` (prior work) asserts the B3-01/04/
  12–17 bindings and **FAILs pre-fix by its own header** — run it under
  `tools/godot_locked.sh` before any traversal fix PR, and treat its pass as
  the gate for rows 5/9/11/16.
- **BLOCKER (evidence):** `PORT_FINDINGS.md` (steam_full) contains **no
  traversal rows** (grep mantle/scramble/jump = vault-door only) — zipwire/
  mantle/scramble authored behaviour rests on CDO dumps + KF049/KF066 stills,
  not on live-observed steam footage. Any "fix" to invented trace constants
  (:3507-09 etc.) needs a footage or dump-graph cite, or stays labelled
  PORT_DECISION.
- **Not a blocker — resolved negative:** "vault AABB ignores yaw" is **absent**
  (no authored vault, no AABB in port mantle path); swim/prone-locomotion/
  squeeze have no authored verb in the 122-GA census (prone = downed-only,
  swim = physmat-only) — recorded above so they are not re-invented.

## 7. Method / counts

24 verb rows: WIRED 4 (walk, sprint, Vistara-nonmovement, prop-large-carry-slow)
· PARTIAL 11 · STUB 1 (prone-crawl) · MISSING 5 (ledge-grab, wall-jump-off,
ClimbDown points, body-carry, ladder-climb-as-route) · ABSENT-authored 3
(vault, rope, swim-provisional) + truck-prop correctly WIRED-as-prop.
P0×1, P1×6, P2×~10. **Not verified:** live jump apex, mantle band behaviour on
real Guildhall geometry, hedge sight-break, body-carry route existence,
swim negative (needs water-volume census), civilian pose factors.
