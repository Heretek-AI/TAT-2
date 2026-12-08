# GOALS.md — Adversarial Steam Parity Contract

This document is the canonical parity checklist for **TAT-2**, a private-use
Godot 4.7.2 port of the shipped Unreal Engine 5.5 Steam build of
*Thick As Thieves*.

**Adversarial stance (mandatory at the start of every session):**
Treat every item below as **UNVERIFIED / BROKEN** until proven live on current
`HEAD` by inspecting source code, running tests/probes, or comparing live
Godot captures against the official Steam build. Never trust prior reports,
handoffs, or closed-issue prose without re-verifying live.

---

## Ground Truth Sources (Read-Only)

| Source | Path | Use for |
|---|---|---|
| Shipped Steam build | `$HOME/.steam/steam/steamapps/common/Thick As Thieves/` | Reverse-engineering authoritative Unreal Engine 5.5 behavior, assets, curves, tables, INI config, and Wwise banks (`tools/tat-extract`, read-only). |
| Clean Steam gameplay keyframes | `docs/reference/clip_20261203_steam_full/clean/` | 110 clean `1920x1080` frames (`KF001`–`KF110`) from a full `37:35.75` Steam `Vault Heist` (`Steal Warburg Effigy`, build `1.5.148559`) playthrough. |
| Annotated callouts & index | `docs/reference/clip_20261203_steam_full/` (`annotated/`, `BREAKDOWN.md`, `KEYFRAME_INDEX.md`, `PORT_FINDINGS.md`, `PARITY_SPEC.md`) | Exact UI strings, HUD layout, timers, colors, gameplay state transitions, and known port deltas. |
| Extracted data & generated JSON | `extracted/`, `game/data/generated/` (git-ignored) | Authored DataTables, CurveTables, StringTables, meshes, materials, devices, Niagara, Wwise, and level layouts. |

---

## Adversarial Session-Start Loop

Run this loop at the start of every session (or wave):

1. **Inspect live `HEAD`**: check `git status --short`, `git log --oneline -5`, open GitHub issues/PRs, and `tools/gate_ratchet.json`.
2. **Pick the highest-severity unverified or broken goal** from `G1`–`G10` below (prioritizing P1 gameplay/crash/collision/rendering defects before P2/P3 polish).
3. **Challenge the codebase against Steam ground truth**:
   - Inspect the live Godot consumer (`game/src/`) AND the corresponding Steam reference (`docs/reference/clip_20261203_steam_full/clean/`, `extracted/`, or the Steam install).
   - Never assume a passing test proves parity — audit the assertion itself against Steam truth.
4. **Prove before fixing**: write a regression test (or capture a serialized Xvfb GPU comparison frame) that fails on pre-fix code and passes after the root-cause fix. Never weaken, skip, or delete tests, and never add `NOSONAR`.
5. **Gate & record**: run `make check-fast` and `make gate-ratchet` (plus `build/qa/run_final_gates.sh` at milestone boundaries), record verbatim outputs in `docs/FIDELITY_GAPS.md` / wave reports, and mark any unrun interactive check (such as `make run`) as `not verified`.

---

## Parity Goals (`G1`–`G10`)

Every deviation from the shipped Steam build must be explicitly tagged in code
as `PORT_DECISION` or `EXPANSION`.

### G1. Den Hub & Pre-Mission Flow (`KF001`–`KF033`)
- [ ] **Den navigation & stations**: Den hub geometry, lighting, window/exterior views, gramophone, and interactive stations match Steam layout without script leaks or missing prompts.
- [ ] **Wardrobe & mirror**: Thief selection (`LB`/`RB` cycling, `X` activate in the Den prompt, `B` back — in-panel `BACK [B]` only), fogged mirror prop with **no live reflection**, 3D avatar turntable preview beside the armoire, slots `1 Zipwire / 2 Smoke Bomb / 3 empty / 4 Vistara Diamond (unswappable)`, and cosmetic/tool loadout persistence.
- [ ] **Black Market & economy**: Purchases deduct cash immediately and reconcile cleanly with `SaveSystem` and post-match haul math (`KF104`).
- [ ] **Map Table & contracts**: All 16 shipped contracts (`orders 1..16`: Guildhall ×8, Old Manor ×7, Thieves' Den ×1 with empty Map; shipped `Main.15` carries `ContractOrder=0` and is producer-repaired; FTUE is the tutorial mission `Single Item Steal`, not a contract map), per-map mission types (Vault Heist / Item-Collection Set / Cleanout — `Vault Heist` + `Steal Warburg Effigy` are the Guildhall mission row, shown `Contract Inactive` in the reference run), difficulty/mode toggles at the map table (`LB Difficulty` / `Y Mode`; **no player-facing seed control** — seed is a read-only display / internal derivation), and map-table animations work across all maps (not just one map).
- [ ] **Mission Prep UI**: Card layout (`CARD_BODY_WRAP_WIDTH` with no clipped text), gamepad glyphs as shipped (`[X] READY`/`UNREADY` + `[B] BACK` on prep; `[A] PREPARE FOR MISSION` only in the map-confirm modal; no `LB`/`RB` prep prompts observed in Steam prep), and single-reset mission entry. Steady Den HUD is player card + hairline compass only (no light gem, loot tally, objective, hotbar, or MAP/PING hint bar — those are mission-only).

### G2. Movement, Traversal & Stealth Mechanics (`KF034`–`KF067`, `KF091`)
- [ ] **First-person locomotion & collision**: Authored `AggGeom` collision per map (generated census 8,601 elements: box 2,334 / convex 5,922 / sphere 50 / sphyl 295; Den has zero sphere elements — do not claim every type on every map); walkable stairs with zero invisible ceiling slabs (`#254`); French-door standing-height entries (no window-mantle in KF063).
- [ ] **Zipwire traversal**: Three-state centre reticle (dot-only → circle+4 ticks on valid aim → larger ticks + centre `RT CRANK` while hanging; strokes white in the Steam video — cyan is port-only), centre-ray anchor validation (3–20 m, no floor/below/blocking-volume; gate pillar flickers valid/invalid while sweeping, KF049), bottom-right `[HOLD] CRANK` over `LAUNCH` with the usable action bright and the other dimmed (device glyph `RT`/`LMB`, 0.2 s hold), clean detach/release with zero velocity pin or strand stuck state; hanging crank travels the cable, full 6.0 s crank refunds 1 of max 4 charges.
- [ ] **Abilities & tool slots**: Dash (SecondaryTool gear, Primary-activated, 10 s cooldown — **not** authored slot 5; indexed tool-select exists only for indices 0/1/2, slot 3 is index 2) and Dodge (separate traversal ability, 0.3 s root-motion, stagger clears active dash/dodge timers) are distinct systems; Chameleon is a separate unlockable thief (Contract 3) distinct from Glamour/Disguise tools; Astral projection (cleanly exited on downed/KO; total sight+hearing invisibility in port); Smoke projectile (translucent at range, sight-blocking inside the plume, `THROW [RT]`).
- [ ] **LightProbe & stealth visibility**: Shadow gem / light meter reflects authored lighting (lit sector size = exposure 0–95%, angle = light direction, blue shadow / cream lit, violet frame; red player-noise arcs only when loud — permanent resting brackets are invented); Slithersap is authored constants (150 cm search radius, 30 s lifespan, binary timer restore — no short-circuit/restore curves; the two real curves are detection curves).
- [ ] **NoiseBus & acoustic occlusion**: Sound propagation respects closed `SwingingDoor` leaf collision state and authored acoustic portal basis transforms (285 whole-game portals, 14 in loaded scope).
- [ ] **Thief Vision (`Vistara Diamond`)**: Linear HDR X-ray overlay, clean category switches while active (red/gold/green per-object categories), guard silhouette cleanup on disable; guard belt keys are physical gold meshes — floating red belt-key billboards are unproven in Steam frames (a port implementation of a docs error).
- [ ] **Physical prop carry / drop**: One implemented carry system — throwable props (`pickup_prop` to the camera `CarryAnchor`, `[LT]/[RMB] DROP` via `secondary_action`, wall-raycast clearance + floor snap; `KF091` green bottle). Large-carry loot is **NOT implemented as a physical system**: the `is_large_carry` flag only applies authored movement penalties (`loot_inventory.gd: carry_speed_multiplier` ×0.6, `carry_climb_multiplier` ×0.3); primary input dispatches the equipped tool (`_use_equipped_primary` — zipwire/smoke/slithersap/fairy/vistara/dash/blackjack), never a loot drop, and no carried mesh is attached. Marking physical large-carry + primary-drop as remaining work; do not imply a carried mesh or drop behavior exists. Body carry-throw is **NOT implemented** (tracked in #412): the shipped dumps carry the `PromptCarryBody`/`PromptBindBody` strings, the `GA_CarryTargetThrow` ability + strength curve, the `GC_CarryingBodyThrow` cue and the `AN_Carry_Body_Drag__Throw_Vic` anim/montage — but `AbilitySet_Player_Base.json` has zero carry references, no `BodyCarry`/`Carry_Body` tool or component exists under `Gameplay/Tools/`, and no interact wiring puts a body on the player's back. The mechanic is not invented from these fragments; settling it from video frames is #412's next step.
- [ ] **Gear roster (26 tools)**: Every `DT_GearMetadata` row is an individual parity goal with authored charges/cooldowns/effects (Blackjack 40/75, Glamour disguise integrity, Recalling Stone teleport holds, Insult CuckooClock 30 s chirp lure, Pickpocket Fairy, Dash/Daze/Firefly cooldowns, JawTrap/DoorWard/Atlantic traps, darts/bolas/gas/sensors) — not a generic "abilities" line; deprecated BlastWand/Caltrops excluded.
- [ ] **Pickups**: Ammo/health/bottle pickups incl. `Ammo-Full` briefcase denial feedback between keyframes.

### G3. Interactables, Keys, Locks, Clues & Loot (`KF047`, `KF082`–`KF101`, `KF108`–`KF109`)
- [ ] **Named key inventory & pickpocketing**: Distinct keys (`Guildhall Key`, `Vault Key`, `KF094`) displayed in bottom-left HUD; repeat pickpocket shows `Already Have Key` (`KF047`); stolen keys do not inflate cash value (`£0`).
- [ ] **Circular keyhole lockpick minigame**: `[X] PICK LOCK` (`Lock Level 0/1` title-case — 0 is real, KF109/KF108) opens the full-screen circular keyhole with tension wrench: one timed press passes in all 3 reference captures (data: 1 track × 2 Breakable sections, second section unpressed — shipped internal mechanism UNPROVEN), gold band sweeps green left-to-right in ~0.1 s with a white keyhole-disc icon at the left end (`PRESS [X] TO CRACK` / `PRESS [B] TO CANCEL`, KF108/KF078); failed attempts deal Shock damage by level in shipped data (5/10/20/40, 0.5 s delay) — no fail exists in the reference capture, so red-segment/zap-animation claims are data-inferred only; `ESC`/cancel never falls through to Pause.
- [ ] **Vault doors**: `Requires Vault Key to Unlock` (`KF082`) until key is held, opening lockout + SFX + `You opened the vault!` toast (`KF096`), proper double-leaf geometry/deduplication and authored PBR materials.
- [ ] **Display cases, safes & containers**: Hold-to-take / hold-to-smash geometry collection swap, authored `CanBeLockpicked` locks, and `INVENTORY FULL` gating.
- [ ] **Stash deposits**: Pre-deposit confirm panel (`Cash-in-Hand: N` / `Stashed Cash: M`, `[X] TO DEPOSIT ALL LOOT`, `[B] TO CANCEL`), then deposits all carried loot (`£N -> £0`) and toasts **without** pound sign: `<delta> worth of loot added to the stash (now <total>)` (`KF083`), credits `Stashed Cash` and XP accurately.
- [ ] **Clues & Tactical Map**: Clue Reader modal blocks gameplay input cleanly (Barnaby/Commissioner notes verbatim; port currently shows fact-journal text instead — FAIL to fix); `TAB` parchment map renders authored boundaries, unknown-vault `???` markers, `AUTO` floor rail (Guildhall/Rooftop/Second/First/Basement), scroll (`RT` flips front→Clues back, D-pad up/down changes floor layer; timer printed on parchment only), and major-loot toasts.

### G4. Security Devices & Traps (`KF050`–`KF053`, `KF090`, `KF110`)
- [ ] **Security Turrets**: 478 authored heads (1 per turret: 229 Guildhall, 247 Old Manor, 2 FTUE, 0 Thieves Den), 3D aim & ground-pool spotlight (no volumetric shaft in any sampled frame), idle warm-white (`KF050`) → flips pink-red and fires immediately with per-shot yellow-white muzzle flash (`KF051`; no yellow detect/blink-confirm state), cyan electric KO silhouette (`KF053` firer is the guard baton — turret lightning attribution unproven), ceiling-mounted variant in the foyer (`KF072`), dormant `180_Triggered` turrets (181) woken by pressure plates or tripwire beams, power/cull/death gating.
- [ ] **Security Beams**: Mixed-orientation thin tripwire lines (`KF090`: one screen-horizontal beam plus diagonals at varying angles — neither pure-horizontal nor pure-diagonal wording is exact), thin detector cards (`tat_beam.gdshader` is the beam card, not searchlights; volumetric shafts belong to orb spotlights), power-source gating.
- [ ] **Goo Pipe valves**: `[X] OPEN VALVE` / `[X] CLOSE VALVE` on the wall pipe (prompt reads `CLOSE VALVE` while erupting, `KF110`); purple goo blobs splash the floor left of the pipe with persistent domes/puddle, authored PBR materials.
- [ ] **Pressure Plates, Ward Zones, Junctions & Acoustic Portals**: Plates and beams are detector-graph triggers (6,005 authored edges, 0 unresolved) waking dormant turrets and ward zones (foyer plate/beam share identical action lists); `BP_WardZone_Slow` applies crawl-slow (0.25×, 6 s — stacking authored UNPROVEN, player feels stackable) with no shipped HUD icon, `BP_WardZone_Blocker` is solid, and green vine doors are separate `BP_OneWayBarrier` guards (impassable while sealed, shared trigger); power graph is flat to `BP_PowerSupply_Wall` (no supply→switch→device chain), junction/magnetic_lock spawn no runtime behaviour (maglock class-level `_mode=None`), teleporters/combination locks/electrotype booths sit outside the runtime device census (combination digits not in dumps).
- [ ] **Destructible Geometry Collections**: Authored break triggers and intact/broken swaps.

### G5. AI: Guards & Civilians (`KF050`–`KF069`)
- [ ] **StateTree & `ReactionRoles`**: Authored StateTree payloads (21 trees, 459 states, 7 disabled) with Chaser/RangedAttack/Investigator role claims & clean release on KO/reset (Melee is a 1.0 m distance branch, not a role); shipped runtime defaults to shadow/off — the hand-written FSM drives guards in the port.
- [ ] **Guard combat & KO**: Electric baton hit (cyan tip electrode only, glows holstered; crimson 3-bar fan + compass tick alert indicators — `?`→`!` progression refuted), authored KO durations (Guard 300/180/90 s by difficulty Novice/Thief/MasterThief; Civilian 60 s flat), clean KO state & dropped-key/loot cleanup, safe-room disperse detection (`An enemy exists within the safe room, wait for them to disperse`, `KF068`–`KF069`, wall-aware LOS).
- [ ] **Guard green silhouette (KF069)**: Safe-room blocker is the Hauntstable archetype (skull-face bowler, red eye retained through geometry; wall-phasing in KF069 itself unproven — entry orbit frames missing, disperse semantics extraction-opaque) visual parity when respawn is blocked.
- [ ] **Civilians**: Hearing/flee reactions and astral-active noise suppression (authored StateTree 73 states + TriggerFlee/Flee subtrees with EQS flee points and clue-giving; civilian spawners exist in Guildhall/Old Manor data but no civilian is observed in the reference clip — UNOBSERVED there).
- [ ] **Automobile alarm lure**: Vintage truck `[X] INTERACT` (`KF045`, prompt observed; firing data-only in capture) triggers a 10 s looping horn/flash alarm (Heavy stimulus, 50 m Investigate.Long) to lure guards.

### G6. Mission Lifecycle, Knockout / Respawn & Extraction (`KF053`–`KF056`, `KF068`–`KF069`, `KF098`–`KF106`)
- [ ] **Knockout / Respawn loop**: 5 s countdown (`Time Until Respawn: 0:04..0:00`) -> `[X] [HOLD] RESPAWN` (`KF055`) at standable safe-room pose, per-KO compass `BP_KOIndicator` skull POI markers at the death site with distance labels and bearing/verticality arrows, stacking across deaths (not a death counter; port `☠ xN` is invented), physical carried-loot drop (`<Player> dropped the <Item>!` — Death 5 drops five items, `KF100`) grounded away from walls, quest revert (`Quest objective is no longer complete.`) while the already-opened exit objective remains, and **partial** recovery by hold-take per item (unrecovered loot is left behind — `KF101` recovers £2,845 of £4,855).
- [ ] **Major objective & endgame escape**: Taking `Warburg Effigy` adds `£2,500`, toasts `Quest objective is complete! (for now)`, starts red `2ND FLOOR EXIT` 20 min countdown at exactly `20:00` (`KF098` frame reads `19:57`), awards `+ £1,000` quest bonus at extraction (`KF104`); escaping **without** the Effigy is mission-unsuccessful in shipped terms (*"You did not leave with the Warburg Effigy!"* — no £1,000 reward, Mission XP unsuccessful — while Getaway/loot banking and Contract credit are separate axes; shipped reachability of a no-Effigy portal extraction and exact contract consequence UNPROVEN from dumps); shipped endgame windows are doubly authored and conflicting (INI global ladder 1200/600/300 s vs per-graph 300 s Guildhall Vault / 480 s elsewhere — native precedence UNPROVEN).
- [ ] **Sequential extraction & post-match flow**: `2ND FLOOR EXIT` portal (`KF102`, timer `16:59`) -> black spectate transition (`KF103`) -> `LOADING...` -> Page 1 `MISSION SUCCESS!` (`MISSION`, `CONTRACT`, `ILL-GOTTEN GAINS`, `KF104`) -> Page 2 `XP BREAKDOWN` (level/XP bar; inapplicable rows are blank cells, no Time row, `KF105`/`KF106` — KF106 is the XP-filled page, not the Den return) -> Den return, with idempotent payouts across all end states.

### G7. Visuals, Rendering, Shaders & Atmosphere (`KF001`–`KF110`)
- [ ] **Authored PBR materials**: `mesh_materials.json` bound cleanly with zero unexplained white `albedo=(1,1,1,1)` surfaces beyond the runtime allowlist (`A2-WHITE`; 71 exact-white tints exist — 57 textured, 14 not, plus 24 empty slots) and zero invented white emission.
- [ ] **Atmosphere, weather & lighting**: Night sky/moon panorama, rain & wet-ground puddle decals (sky/specular, not mirrors), dense fog/outdoor ambient floors, Den warm interior ambient; parity is against authored light values (port GI substitute is a 160-light budget + 16 m bubble allocator — Steam interiors themselves reach near-black). Weather-as-gameplay: 16 shipped presets (incl. BloodMoon/DuskStormy) with per-persistent `PresetOverrides` routing (Guildhall `gloomy` is port inference — it authors zero overrides), sound-carry/visibility coupling, and MatchSettings selection (time-of-day switching reachability beyond level data UNPROVEN).
- [ ] **AutoExposure & IBL**: Authored auto-exposure compositor with zero resource/viewport leaks, IBL cubemap irradiance (port defaults are fixed exposure 1.15 and IBL off — authored paths are opt-in; state the mode in every parity claim).
- [ ] **Volumetric shaders & VFX**: Searchlight & security beam cards (`tat_beam.gdshader` is the thin detector card; cones are flat additive materials), smoke plumes (`tat_smoke.gdshader` — `tat_smoke_plume.gdshader` does not exist), Niagara VFX placements (120-system catalogue, 1,277 Guildhall placements) & distance culling, VfxManager tween cleanup, FP viewmodels & animations.
- [ ] **Visual regression against `clean/`**: Serialized single-process Xvfb GPU captures compared directly against `docs/reference/clip_20261203_steam_full/clean/` keyframes.

### G8. UI, HUD, Gamepad, Input Glyphs & Localization
- [ ] **Full KBM + Gamepad parity**: Focus walk, button prompts, and device-switch refresh across all menus (Settings, Wardrobe, Prep, Pause, Clue Reader, Tactical Map, 3-sector Ping Wheel — `QUESTION`/`X`/`ALERT` with triangle selector and persistent world pings, Lockpick, Post-Match) with zero ESC/pause fall-through; pad glyphs appear once a controller is connected (pre-connect frames show no `[A]` focus glyph); shipped Xbox glyph sheet is authored but port-unused (procedural badges).
- [ ] **FTUE HUD visibility**: FTUE (tutorial mission `Single Item Steal` — the `Order-0` label is unverified in shipped contract data) displays hotbar, objectives, and stealth gem while Den hub stays clean (code-confirmed predicate; unobserved in the reference clip).
- [ ] **String routing & localization**: Every UI string routed on a single source line through `UIStrings` / `InputGlyphs` (`python3 build/qa/w9/p3_string_audit.py` live at audit time `total=389 routed=389 authored=285 invented=104`, `routed/total = 1.0000`; ratchet ceilings `invented <= 112`), English fallback, zero raw GUIDs. Shipped localization is 8 staged cultures (+ `it-IT` locmeta-only trap); port CSVs cover the Game layer at ~60% non-English rows.
- [ ] **Calling Cards & Guild Perks**: Calling-card cosmetics (incl. £750,000 ModelShip pair at Level 25) and guild-perk unlocks (difficulties/maps/thieves) as explicit economy goals with structured gates (5 authored structured-vs-copy mismatches — shipped gating follows the structured condition).

### G9. Audio & VO
- [ ] **Wwise audio control**: Authored buses (130, only 16 `VERB_*` aux named), switches (23 groups, 70 dangling values), states (8, overrides only), RTPCs (48, 14 named, 2 dead), attenuation (23 unnamed curves covering 1,580 events), footstep surface selection (14 materials, gait media incl. unwired Jog), room beds (136) and emitters (90), and music (2 containers, 9 keys with 3 id-only, 2 transitions, exactly 1 authored stinger row). The reference capture's AAC track is predominantly event-locked game audio (digital silence on loading) — not disposable background music.
- [ ] **VO Director**: 645-line authored VO index (76 speaker/verb/state triples), guard state transitions, knockout gloats, cooldown/priority rules, zero-media refusal, and loading-screen silence; port wires 307/645 lines (338 unwired: missing subsystems, double-bark, unwired-at-path, authored silence).

### G10. Persistence, Progression & Data Producers
- [ ] **SaveSystem**: Persists all settings, cash, XP, level, contracts, and unlocks atomically; refuses to overwrite on corrupt load.
- [ ] **Producers & `DefaultGame.ini` / `Progression`**: All parsers (`tools/parse_*.py`) cover authored inputs cleanly, `Progression` is wired at runtime, `make test-producers`, `make audit`, and `make texture-cap-check` pass.
- [ ] **Zero engine error regressions**: `e2e_errscan` stays at or below live ratchet ceilings (e2e 26, e2e_a2 2, run_tests 8; compile floor 332, e2e 311/311) with zero new errors, and `gate_manifest.py` stays at `orphans=0` (live tracked/reachable/retired 194/156/38).

---

## Explicit Non-Goals (Out of Scope)

- **Online PvP / Co-op Matchmaking & Steamworks Networking** (`[X] FIND PUBLIC CO-OP` / `NO PUBLIC GAMES FOUND`, `KF009`): TAT-2 is a private-use offline single-player port. `NetManager` stays cleanly offline-guarded.

---

## Adversarial Verification Gates

```bash
make check-fast                                  # compile + unit tests + make audit
make test-producers                              # Python producer & parser checks
make gate-ratchet                                # ratchet floors, runner bindings, report
python3 build/qa/w9/p3_string_audit.py           # live: total=389 routed=389 authored=285 invented=104 (ratchet ceilings invented <= 112)
python3 build/qa/gate_manifest.py                # live: tracked=194 reachable=156 retired=38 orphans=0
build/qa/run_final_gates.sh                      # full serialized 72-gate suite (NO outer flock)
```

Live ratchet floors at audit completion (2026-12-07, HEAD `c653e0ea`): `compile.checked=332`, `e2e=311/311`, `e2e_errscan` ceilings e2e 26 / e2e_a2 2 / run_tests 8, `gate_manifest` 194/156/38/0, `string_audit` routed 389 / authored 285 / invented ceiling 112 (live 104), `beam_geometry` cards 330. Gate floors are minima, not exact counts — re-read `tools/gate_ratchet.json` live each session; the stale `274` compile floor in older docs is superseded.

Human-watched desktop play (`make run`) is never substituted by headless runs; if not observed live by a human, record `make run: not verified`.
