# Agent 042 — Footsteps / foley / surface audio and timing (parity audit, 2026-12-11)

Scope: shipped-Wwise footstep surface/gait selection + step timing vs port
`audio_manager.gd` / `surface_resolver.gd` / `thief_character.gd` / `anim_notify.gd`;
guard (enemy) consumers; footage step timing/materials. Read-only audit; frames +
wavs under `/tmp/opencode/parity-audit/agent_042/`. No Ghidra, no r2 run needed
(see honest negative §5).

## 1. Census (authored data)

- `extracted/json/AI/Data/DA_LoudnessModifiers.json`: **22 rows** —
  ×0.0: Carpet, Foliage, Ivy, Grass, Dirt (5); ×1.0: Lattice, Tile (2);
  ×1.5: BrokenGlass, ElectricalWire, Glass, GlassHorizontal, MetalPipe,
  MetalSheet, MetalThick, MetalVehicle, MetalGrate, Puddle, WoodFloor,
  WoodObject, WoodBeam, Stone, GroundWet (15).
- `game/data/generated/audio_events.json`: player FS media —
  `Play_FS_Player_Walk` 319, `_Run` 517, `_Jog` 169, `_Crouch` 129 (1134 total);
  enemy — `_Enemy_Walk` 177, `_Enemy_Run` 120, `_Enemy_Crouch` 46 (343);
  `Play_FS_LadderClimb_Hand_Character` 21. All media resolved to clips.
- `game/data/generated/audio_control.json` switch groups: `FS_Material`
  14 named values (MetalPipe, MetalGrate, MetalSheet, Stone, Bark, Dirt,
  ShallowWater, Carpet, Glass, Tile, WoodFloor, ElectricalWire, Slime,
  WoodBeam; +2 unnamed ids); `FS_Layers` 10 named (MetalPipe, MetalSheet,
  Foliage, Puddle, Glass_Broken, Glass, Metal, Slime, Grass, Nothing; +1
  unnamed); `Character_Movement_Mode` 5 (Jog, Run, WallClimb, Walk, Crouch).
- `game/data/generated/anims_meta.json`: **1,321 footstep notifies**
  (`AnimNotify_Footstep_Previewable_C` 1,313 + `AnimNotify_Footstep` 8) in
  286/995 clips. Measured per-clip intervals: ThiefNisha Walk_F 0.485 s,
  ThiefCotter Walk_F 0.48–0.57 s, ThiefNisha Run_F 0.273–0.279 s,
  CrouchWalk_F 0.42–0.56 s, Zipwire Walk_Fwd 0.36–0.39 s, Zipwire
  Crouch_Walk_Fwd 0.30–0.33 s; guard NeutralFresh Walk_F ≈0.35 s (with 0.47 s
  stride gaps), guard Alert Run_F 0.272 s.

## 2. Port timing vs authored timing — FINDING (desync)

Port fires footsteps from a **fixed physics timer**, not animation contacts:
`thief_character.gd:3409-3443` — `planar_speed>0.5` + `is_on_floor()`, timers
crouch 0.5 s / walk 0.4 s / sprint 0.28 s; bob phase is a separate
6.5/9.0 rad·s⁻¹ (`:3412`). `AnimNotifyClock.footstep_times_for`
(`anim_notify.gd:240-261`) exists and parses the authored notify times but has
**zero production callers** (confirmed by repo grep; also cycle5 team08).
Consequences: (a) steps do not land on foot plants — cadence is gait-constant
regardless of clip/phase/blend; (b) walk 0.4 s is faster than the thief walk
anims (~0.48–0.57 s) though close to guard walk (0.35 s); crouch 0.5 s misses
the faster authored crouch-walk clips (0.30–0.39 s); sprint 0.28 s matches
Run_F (0.277 s) well. Airborne/climb/ladder have no footstep path at all in
this timer (floor-gated). **Verdict: PARTIAL — sprint cadence accidental
match; walk/crouch cadence + contact sync diverge.**

## 3. Surface → audio material — FINDINGS

Port chain: one down-ray (`SurfaceResolver.surface_under`, 0.45 m) →
authored name for loudness (`footstep_surface()` → NoiseBus →
`GameData.get_surface_loudness`, 22-row table) **and** 7-token pool for audio
(`_audio_surface()` → `AudioManager.play_footstep` `:2543-2579`, control-plane
only, refuses unresolved — good, no invented fallback).

- **F1 (collapse):** `CONTROL_SURFACE_VALUES` (`audio_manager.gd:175-183`)
  covers only 7 materials (WoodFloor, Stone, Carpet, MetalGrate,
  ShallowWater, Dirt, Glass). Authored `FS_Material` values **Bark, Tile,
  MetalPipe, MetalSheet, ElectricalWire, Slime, WoodBeam are unreachable as
  audio selection** — Tile→Stone pool, all metals→MetalGrate, Grass/Foliage→
  Dirt material (layer partially rescues Grass/Foliage via `FS_Layers`).
  Loudness rows for these surfaces are correct (authored name path), so
  hearing range and heard timbre can disagree (e.g. Tile: ×1.0 loudness but
  Stone clips).
- **F2 (ShallowWater inversion):** resolver `AUDIO_TOKEN` has no ShallowWater
  entry (`surface_resolver.gd:78-101`) → resolves to token `"stone"`, while
  the `"wet"` token maps to `ShallowWater` (`audio_manager.gd:180`). Standing
  in shallow water therefore plays the **stone** package, not the authored
  ShallowWater package. Same class: Roofing/Slime/ClimbablePipe (no DA row,
  ×1.0) → stone audio pool (documented in resolver header, still a parity gap).
- **F3 (unknown = loudest):** unrecognised mesh names fall back to Stone
  (×1.5, `SURFACE_FALLBACK`) for both loudness and audio (`known=false` is
  counted but the audible result is the loudest surface). Name-rule matching
  is substring-based on mesh/material names; the shipped mesh→physmat join
  is unproven (resolver header admits this) — STILL_UNVERIFIED which fraction
  of shipped colliders classify correctly.
- **F4 (gait enum incomplete):** `_audio_gait()` (`thief_character.gd:2498-2503`)
  returns only crouch/run/walk. Authored **Jog** (169 media) and **WallClimb**
  movement-mode values are never selected; sprint is mapped to the `Run`
  event. Whether shipped sprint = Jog or Run clips is STILL_UNVERIFIED from
  dumps read here (bank switch packages exist for both).
- **F5 (layers partial, documented):** `layer_for()` produces only
  Puddle/Glass_Broken/Foliage/Grass/Nothing of the 10 authored `FS_Layers`
  values; Slime layer (tool effect) and MetalPipe/MetalSheet/Glass/Metal
  layers are deliberately not produced (resolver `:349-382`). Base+layer play
  simultaneously (`audio_manager.gd:2572-2578`); loot-bag foley-layer media
  (`Obj_Loot_Bag_Foley_Layer_*`) sits inside Walk/Run pools — whether the
  `select_media` ban reproduces the shipped layer audibly in every cell is
  STILL_UNVERIFIED (no listening test of port build in this audit).

## 4. Guard / enemy footsteps — FINDING (silent)

Bank authors full enemy FS sets (Walk 177 / Run 120 / Crouch 46 media).
**No port caller exists**: grep for `FS_Enemy`/`play_footstep` in `game/src`
hits only the thief path (`thief_character.gd:3426`); `guard_ai.gd` emits no
footstep audio and no footstep noise (its hearing consumption is the mirror
side). Guard locomotion animation carries footstep notifies (§1) that nothing
polls. So in the port, guards are comprehensively silent movers, while the
shipped game necessarily plays boot/ghost-step foley for patrolling guards.
Footage check is inconclusive for guards: at 08:00 (480 s) a guard stands
idle ahead on cobbles (`f_0480.jpg`); no guard-walk segment was isolated in
the sampled waveform, so guard material/cadence **from footage is
STILL_UNVERIFIED** — but the port-side absence is proven by code.

## 5. Footage (step timing / materials)

Video: 3840×2160@60, 2255.75 s, AAC 48 kHz stereo. Frames + 30 s wav segments
extracted to `/tmp/opencode/parity-audit/agent_042/` (a_290/470/890/1190/1490).
Surfaces underfoot in sampled frames: 05:00 wet cobble street + metal
container (`f_0300.jpg`); 08:00 cobbles, guard ahead (`f_0480.jpg`); 15:00
checker **Tile** interior (`f_0900.jpg`); 20:00 red-lit interior, tile edge
(`f_1200.jpg`); 25:00 checker-tile landing under purple light (`f_1500.jpg`).
Waveform onset picking (mono 16 kHz, energy peaks ≥p90, ≥0.12 s apart) is
**noisy** — capture is quiet (470 s segment: mean −49.8 dB, max −26.0 dB) and
peaks include dialogue/UI/rain transients with frequent 0.12–0.15 s doubles.
Median peak intervals: 290 s→0.345, 470 s→0.273, 890 s→0.312, 1190 s→0.320,
1490 s→0.325 s. These are **consistent with** authored run/jog cadence
(≈0.27–0.35 s) and with the port sprint timer (0.28 s), but cannot be
attributed to footsteps vs other transients, and **material identification
from this waveform is STILL_UNVERIFIED** (no spectral template match run).
Honest negative: sampled timestamps land mostly on Stone/Tile/wet-cobble —
exactly the cells where F1/F2 bite (Tile→Stone clips; wet cobble likely
classifies Stone by name rule rather than Puddle/ShallowWater).

## 6. r2 evidence

Grep of `docs/loop/cycle5/r2wave/agent_*.md` for `Footstep|FS_` = **0 hits**;
cycle5 agent_042 slice (0x142ee3570–0x1430011c2) is MovieScene/registration
machinery, unrelated. Step timing law lives in animation notifies + Wwise
switch packages (§1), both dumped; no native footstep body VA is claimed —
any r2 hunt would need a fresh targeted slice (not run; not needed for the
findings above, which are dump/code-proven). STILL_UNVERIFIED: native
caller that posts `Play_FS_*` (anim-notify vs blueprint) in the shipping exe.

## 7. Unknowns carried forward

1. Sprint→Jog vs Run event mapping; WallClimb/Jog selection law (F4).
2. Shipped mesh→physmat→SurfaceType join completeness behind name rules (F3).
3. Guard footstep material/cadence from footage (needs a guard-walk segment
   with isolated audio; §4/§5).
4. Whether port `select_media` ban + layer intersection matches shipped
   package audibility per (gait, material, layer) cell (F5).
5. Native `Play_FS_*` poster in exe (§6).
