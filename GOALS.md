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
- [ ] **Wardrobe & mirror**: Thief selection (`LB`/`RB` cycling, `X` activate, `B` back), live mirror view/LOS, and cosmetic/tool loadout persistence.
- [ ] **Black Market & economy**: Purchases deduct cash immediately and reconcile cleanly with `SaveSystem` and post-match haul math (`KF104`).
- [ ] **Map Table & contracts**: All 16 shipped contracts (`orders 1..16`, `Vault Heist`, `Steal Warburg Effigy`, Guildhall / Old Manor / FTUE), difficulty/seed controls, and map-table animations work across all maps (not just one map).
- [ ] **Mission Prep UI**: Card layout (`CARD_BODY_WRAP_WIDTH` with no clipped text), gamepad `LB`/`RB`/`X`/`B` parity, and single-reset mission entry.

### G2. Movement, Traversal & Stealth Mechanics (`KF034`–`KF067`, `KF091`)
- [ ] **First-person locomotion & collision**: Authored `AggGeom` sphere/capsule/box/convex collision across Guildhall, Old Manor, FTUE, and Den; walkable stairs with zero invisible ceiling slabs (`#254`).
- [ ] **Zipwire traversal**: Crank presentation, swing suppression, LMB-hold binding, clean detach/release with zero velocity pin or strand stuck state.
- [ ] **Abilities & tool slots**: Slot-5 Dash/dodge (stagger clears active dash/dodge timers), Chameleon/Disguise, Astral projection (cleanly exited on downed/KO), Smoke projectile (blocks guard sight and handles noise).
- [ ] **LightProbe & stealth visibility**: Shadow gem / light meter reflects authored lighting and Slithersap short-circuit/restore curves.
- [ ] **NoiseBus & acoustic occlusion**: Sound propagation respects closed `SwingingDoor` leaf collision state and authored acoustic portal basis transforms.
- [ ] **Thief Vision (`Vistara Diamond`)**: Linear HDR X-ray overlay, clean category switches while active, guard silhouette cleanup on disable, and floating red key highlights on guard belts.
- [ ] **Physical prop carry / drop**: Carrying and dropping world props (e.g. green glass bottle, `KF091`) with bottom-right `[LT] DROP` / `[RMB] DROP` prompt and grounded floor snap.

### G3. Interactables, Keys, Locks, Clues & Loot (`KF047`, `KF082`–`KF101`, `KF108`–`KF109`)
- [ ] **Named key inventory & pickpocketing**: Distinct keys (`Guildhall Key`, `Vault Key`, `KF094`) displayed in bottom-left HUD; repeat pickpocket shows `Already Have Key` (`KF047`); stolen keys do not inflate cash value (`£0`).
- [ ] **Circular keyhole lockpick minigame**: `[X] PICK LOCK` (`LOCK LEVEL <N>`, `KF109`) opens circular keyhole overlay with 1–2 gold tumblers turning green (`PRESS [X] TO CRACK` / `PRESS [B] TO CANCEL`, `KF108`); `ESC`/cancel never falls through to Pause.
- [ ] **Vault doors**: `Requires Vault Key to Unlock` (`KF082`) until key is held, opening lockout + SFX + `You opened the vault!` toast (`KF096`), proper double-leaf geometry/deduplication and authored PBR materials.
- [ ] **Display cases, safes & containers**: Hold-to-take / hold-to-smash geometry collection swap, authored `CanBeLockpicked` locks, and `INVENTORY FULL` gating.
- [ ] **Stash deposits**: Stashing deposits all carried loot (`£N -> £0`), displays `<delta> worth of loot added to the stash (now <total>)` (`KF083`), and credits `Stashed Cash` and XP accurately.
- [ ] **Clues & Tactical Map**: Clue Reader modal blocks gameplay input cleanly; `TAB` parchment map renders authored boundaries, unknown-vault markers, scroll, and major-loot toasts.

### G4. Security Devices & Traps (`KF050`–`KF053`, `KF090`, `KF110`)
- [ ] **Security Turrets**: 229 authored heads (1 per turret), 3D aim & spotlight tracking, idle warm-white searchlight (`KF050`) -> alert red/amber beam (`KF051`), cyan electric lightning KO VFX (`KF053`), power/cull/death gating.
- [ ] **Security Beams**: Diagonal crisscrossing crypt beams (`KF090`), volumetric shafts & falloff (`tat_beam.gdshader`), power-source gating.
- [ ] **Goo Pipe valves**: `[X] TURN VALVE` fires purple goo blobs from wall/ceiling pipes (`KF110`), proper pipe orientation, authored PBR materials, floor splat.
- [ ] **Pressure Plates, Ward Zones, Junctions & Acoustic Portals**: Symmetric power activation/deactivation, authored coplanar convex ward zones, zero deferred device families.
- [ ] **Destructible Geometry Collections**: Authored break triggers and intact/broken swaps.

### G5. AI: Guards & Civilians (`KF050`–`KF069`)
- [ ] **StateTree & `ReactionRoles`**: Authored StateTree runtime, Chaser/Ranged/Melee role claims & clean release on KO/reset, guard patrol/investigate/chase/combat loops.
- [ ] **Guard combat & KO**: Electric baton hit, authored 300s KO duration curve, clean KO state & dropped-key/loot cleanup, safe-room disperse detection (`An enemy exists within the safe room, wait for them to disperse`, `KF068`–`KF069`, wall-aware LOS).
- [ ] **Guard green silhouette (KF069)**: Safe-room blocker silhouette visual parity when respawn is blocked.
- [ ] **Civilians**: Hearing/flee reactions and astral-active noise suppression.

### G6. Mission Lifecycle, Knockout / Respawn & Extraction (`KF053`–`KF056`, `KF068`–`KF069`, `KF098`–`KF106`)
- [ ] **Knockout / Respawn loop**: 5 s countdown (`Time Until Respawn: 0:04..0:00`, `KF053`–`KF054`) -> `[X] [HOLD] RESPAWN` (`KF055`) at standable safe-room pose, compass skull death counter (`KF056`), physical carried-loot drop (`<Player> dropped the <Item>!`, `KF100`) grounded away from walls, quest revert (`Quest objective is no longer complete.`) and full recovery (`KF101`).
- [ ] **Major objective & endgame escape**: Taking `Warburg Effigy` adds `£2,500`, toasts `Quest objective is complete! (for now)`, starts red `2ND FLOOR EXIT` 20 min countdown (`KF098`), awards `+ £1,000` bonus at extraction (`KF104`).
- [ ] **Sequential extraction & post-match flow**: `2ND FLOOR EXIT` portal (`KF102`) -> black spectate transition (`KF103`) -> `LOADING...` -> Page 1 `MISSION SUCCESS!` (`MISSION`, `CONTRACT`, `ILL-GOTTEN GAINS`, `KF104`) -> Page 2 `XP BREAKDOWN` (level/XP bar, `KF105`) -> Den return (`KF106`), with idempotent payouts across all end states.

### G7. Visuals, Rendering, Shaders & Atmosphere (`KF001`–`KF110`)
- [ ] **Authored PBR materials**: `mesh_materials.json` bound cleanly with zero unexplained white `albedo=(1,1,1,1)` surfaces (`A2-WHITE`) and zero invented white emission.
- [ ] **Atmosphere, weather & lighting**: Night sky/moon panorama, rain & wet-ground puddle decals, dense fog/outdoor ambient floors, Den warm interior ambient, wall-aware GI light fill (zero void bubbles).
- [ ] **AutoExposure & IBL**: Authored auto-exposure compositor with zero resource/viewport leaks, IBL cubemap irradiance.
- [ ] **Volumetric shaders & VFX**: Searchlight & security beam shafts (`tat_beam.gdshader`), smoke plumes (`tat_smoke_plume.gdshader`), Niagara VFX placements & distance culling, VfxManager tween cleanup, FP viewmodels & animations.
- [ ] **Visual regression against `clean/`**: Serialized single-process Xvfb GPU captures compared directly against `docs/reference/clip_20261203_steam_full/clean/` keyframes.

### G8. UI, HUD, Gamepad, Input Glyphs & Localization
- [ ] **Full KBM + Gamepad parity**: Focus walk, button prompts, and device-switch refresh across all menus (Settings, Wardrobe, Prep, Pause, Clue Reader, Tactical Map, 3-sector `ALERT` Ping Wheel, Lockpick, Post-Match) with zero ESC/pause fall-through.
- [ ] **FTUE HUD visibility**: Order-0 FTUE displays hotbar, objectives, and stealth gem while Den hub stays clean.
- [ ] **String routing & localization**: Every UI string routed on a single source line through `UIStrings` / `InputGlyphs` (`python3 build/qa/w9/p3_string_audit.py` `invented <= 112`, `routed/total = 1.0000`), English fallback, zero raw GUIDs.

### G9. Audio & VO
- [ ] **Wwise audio control**: Authored buses, switches, states, RTPCs, attenuation, footstep surface selection, room beds, and music transitions/stingers.
- [ ] **VO Director**: 645-line authored VO index, guard state transitions, knockout gloats, cooldown/priority rules, zero-media refusal, and loading-screen silence.

### G10. Persistence, Progression & Data Producers
- [ ] **SaveSystem**: Persists all settings, cash, XP, level, contracts, and unlocks atomically; refuses to overwrite on corrupt load.
- [ ] **Producers & `DefaultGame.ini` / `Progression`**: All parsers (`tools/parse_*.py`) cover authored inputs cleanly, `Progression` is wired at runtime, `make test-producers`, `make audit`, and `make texture-cap-check` pass.
- [ ] **Zero engine error regressions**: `e2e_errscan` stays at or below ratchet ceilings with zero new errors, and `gate_manifest.py` stays at `orphans=0`.

---

## Explicit Non-Goals (Out of Scope)

- **Online PvP / Co-op Matchmaking & Steamworks Networking** (`[X] FIND PUBLIC CO-OP` / `NO PUBLIC GAMES FOUND`, `KF009`): TAT-2 is a private-use offline single-player port. `NetManager` stays cleanly offline-guarded.

---

## Adversarial Verification Gates

```bash
make check-fast                                  # compile + unit tests + make audit
make test-producers                              # Python producer & parser checks
make gate-ratchet                                # ratchet floors, runner bindings, report
python3 build/qa/w9/p3_string_audit.py           # UI string coverage & invented <= 112
python3 build/qa/gate_manifest.py                # orphans=0
build/qa/run_final_gates.sh                      # full serialized 72-gate suite (NO outer flock)
```

Human-watched desktop play (`make run`) is never substituted by headless runs; if not observed live by a human, record `make run: not verified`.
