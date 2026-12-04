# Lane 4 — ground textures + courtyard sign + shed door (ground-textures, courtyard-sign, shed-door-texture)

Branch: `feat/playtest-1203-parity-sweep` (work performed on HEAD `474562a`, dirty tree left untouched).
Scope: PCKF15/17/27 (flat low-detail cobbles/flags/dirt), PCKF16 (translucent floating
MCDONOUGH'S + CROMWANT SOAP billboard mid-courtyard), PCKF24 (doorway white bar),
PCKF26 (flat cream untextured door wash, prompts render on top), PCKF23 (cream wash);
steam KF11 (cobbles), KF12 (pantiles), KF15 (courtyard puddles), KF18 (setts),
KF17 (dark double door + lamp = correct door reference); courtyard-sign is
steam-pair-missing (no legible sign on steam route).
Entry points inspected: `tools/parse_materials.py`, `game/src/core/level_loader.gd`
(READ-ONLY — shared, lane-forbidden to edit), `game/src/core/tat_landscape.gdshader`
(READ-ONLY), `game/src/missions/mission_controller.gd` sign handling (READ-ONLY),
`tools/parse_tables.py` landscape/decal emission (READ-ONLY for this lane's fix purposes).

**Result: hunt completed, NO code fix landed in this lane.** Every remaining fix path
requires `game/src/core/level_loader.gd` (shared — explicitly forbidden) or the
landscape/decal shaders owned by another lane. Per lane instructions ("if fix needs
another lane's files, stop and report"), no producer change was made, no regen run,
nothing committed. Details + exact handoff per item below.

---

## 1. ground-textures — VERIFIED (flat) in port, rich in steam

### Port evidence (flat low-detail)

| Frame | Timestamp | Keyframe | Observed |
|---|---|---|---|
| PCKF15 | `03:10` | `PCKF15_03m10s_turret_wide.jpg` (FULL) | Turret courtyard floor = large flat flagstones, faint joints, near-zero micro-variation under spotlight pool |
| PCKF17 | `03:28` | `PCKF17_03m28s_turret_beam_macleod.jpg` (FULL) | Terrace approach: right lane road-brick cobbles WITH some texture, left dirt/grass apron flat; no wet mirror response |
| PCKF27 | `05:26` | `PCKF27_05m26s_truck_escape.jpg` (FULL) | Truck-yard cobbles/dirt readable as shapes but matte/flat; standing turret spotlight pool present, no puddle mirror |

### Steam ground truth (rich + wet)

| Frame | Timestamp | Keyframe | Observed |
|---|---|---|---|
| KF11 | `01:21` | `KF11_01m21s_street_lamp.jpg` | Wet cobbles + pillar box + lamp pool with reflections |
| KF12 | `01:32` | `KF12_01m32s_roof_tiles_crank.jpg` | Closeup clay pantiles with ridge caps |
| KF15 | `01:52` | `KF15_01m52s_truck_ladder.jpg` | Courtyard cobbles with mirror puddle reflections |
| KF18 | `02:08` | `KF18_02m08s_terrace_purple_orb.jpg` | Terrace stone setts, wet, with wall-lamp sheen |

### Producer-side findings (this lane's allowed surface: `tools/parse_materials.py`)

Checked `game/data/generated/materials.json` (1629 materials) for the ground population:

- `MI_SidewalkStones` (`.../BeautifulCorner/Materials/ML/MI_SidewalkStones`):
  albedo `T_SidewalkStones_D.png` + normal + ORM, `albedo_source=stream-ranked`,
  `Enable Rain Effect ?=true` — **authored bind, present**.
  Code: `tools/parse_materials.py` stream/rank path (~L1602-1620); data:
  `game/data/generated/materials.json` entry `texs.albedo=.../T_SidewalkStones_D.png`.
- `MI_FloorStoneBlockF` (`.../FloorExterior/ML/MI_FloorStoneBlockF`): D+N+ORM,
  `Roughness Low 0.43 / High 0.7597`, rain switch true — **authored bind, present**.
- `MI_GroundStoneA_Blend`, `MI_StoneDirtyFlat`: D+N+ORM + tints — **present**.
- Floor meshes (`SM_FloorConcreteB_4x4` → `MI_ConcreteB` D; `SM_SidewalkCityA_6m` →
  `MI_FloorStoneBlockF` + `MI_SidewalkStones`; `SM_SidewalkCityStones_E` →
  `MI_SidewalkStones`; `SM_GrateFloor_4x4`, `SM_FloorPlate[_4x4]`) all resolve to
  **authored/stream-ranked albedo** in
  `game/data/generated/mesh_materials.json` — spot-checked, no `none` tier in this set.
- Landscape components (`game/data/generated/levels/Guildhall/Guildhall_Landscape.tatlevel.json`,
  18 components): layers are exactly `{GroundA, GrassA, CobbleA, CobbleB, RockTileA,
  Puddle, GroundWet, LandscapeVisibilityLayerInfo}`. All 5 colour layers are covered by
  `LANDSCAPE_LAYER_TEX` (`game/src/core/level_loader.gd:48-54`); both weightmaps exist on
  disk for every component (verified via `Raw/Maps/Guildhall/Guildhall_Landscape/Weightmap_*.png`);
  all 5 layer albedo + `T_RoadBricksA_N.png` exist on disk.
  Producer: `tools/parse_tables.py:3427-3481` (`WeightmapTextures` → `weightmaps`,
  `WeightmapLayerAllocations` → `layers`).

So: **missing texture binding is NOT the cause at the producer layer** — albedo,
normal, ORM, and weightmap files are all present and bound with authored/stream tiers.
Determination: **not missing texture binding, not wrong material** at the
`tools/parse_*.py` layer.

### Where the flatness actually lives (other lane's files — NOT touched)

- Runtime wet/puddle response: `level_loader.gd:1099-1124`
  (`_is_wet_ground_material` token scope + rain-switch gate, `_apply_street_wet`
  30% roughness cut / 0.18 darken) and `tat_landscape.gdshader:130-168`
  (puddle mirror `ROUGHNESS 0.04`, `SPECULAR 0.85`, GroundWet darkening).
  Steam KF11/KF15/KF18 wet mirror has no port counterpart in PCKF15/17/27.
- Single-surface fallback: `level_loader.gd:9105-9140` (`_landscape_material`,
  Guildhall road-brick single texture, roughness 0.90) vs weighted 5-layer blend
  `level_loader.gd:8966-9102` (`_landscape_weighted_material`).
- Loader substring-guess tiering: `level_loader.gd:1928-1985` (cobble/stone →
  `T_CobbleStoneA_D`, dirt/ground → `T_GroundDirtA_D`, `tat_fallback_tier` meta).
- All of the above is `level_loader.gd` + shaders = **shared / another lane**.
  This lane made no change there.

### Evidence template (ground)

- `03:10` + `PCKF15` + `game/src/core/level_loader.gd:1099` (`_is_wet_ground_material`) +
  extracted-data `game/data/generated/levels/Guildhall/Guildhall_Landscape.tatlevel.json`
  (18 landscapes; e.g. `pos=[19.1,27.0,-88.6]` layers GroundA/GrassA/CobbleA/CobbleB) +
  `game/data/generated/materials.json` (`MI_SidewalkStones` D+N+ORM, rain switch true).
- `05:26` + `PCKF27` + `game/src/core/tat_landscape.gdshader:146-168`
  (puddle/groundwet response) + steam `01:52` + `KF15` (mirror puddles, no port counterpart).
- `01:21` steam + `KF11` (wet cobble reflections) vs `03:10` port + `PCKF15` (matte flags).

---

## 2. courtyard-sign — VERIFIED (port floating translucent billboard) / steam-pair-missing

### Port evidence

- `03:20` + `PCKF16_03m20s_courtyard_sign.jpg` (FULL): pale-cyan translucent billboard
  floating before the fence — `MCDONOUGH'S HANDMADE STINGING NETTLE BEER` (left/vertical)
  + fainter `CROMWANT SOAP` (right) + lamps + small purple orb + rain streaks. The card
  has a visible decal-box border and projects over fence/hedge with no backing wall.

### Steam ground truth

- `courtyard-sign` = **steam-pair-missing**: no legible sign in the courtyard
  (`01:48–02:00`) or anywhere mission-side (BREAKDOWN §3). Only legible world text:
  briefing letter, map `KILCAIRN`, HUD. So there is **no steam reference placement** to
  match; the port card has no steam counterpart.

### Placement vs binding determination

- String search: `McDonough`/`Cromwant` (any case) appears in **zero** level JSON —
  only hit in the whole tree is `extracted/json/UI/Credits/DT_Credits.json`
  (credits, not a placement). No mesh in any `Guildhall/*.tatlevel.json` `meshes[]`
  contains `mcdonough/cromwant/macleod-billboard` other than the known `SM_SignMacleod`
  (orange `MACLEOD` vertical sign, PCKF17 — separate, correctly placed) and
  `SM_Guildhall_Sign` fence crest at `[10.04,25.27,48.6854]`.
- Texture search: no `*mcdo*/*cromwant*/*nettle*/*beer*/*soap*` PNG exists under
  `game/assets/ue/Raw` (77 sign/shop/poster PNGs enumerated; checked
  `T_MundyAdXL_D.png` = MUNDY woman-with-soap poster, `T_MixedAds_D.png` =
  MacNiesh/cheese/Ludovico/Oddfellow/Graham/Strike/Amanta/OPEN sheet,
  `T_Oddfellow_Sign.png` = Oddfellow Dry Cell, `T_Storefront_GlassDecalsA.png` =
  white scrollwork mask, `T_DisplaySignText_D.png` = handwritten notes). **Neither
  floating string matches any recovered texture stem.**
- Decal population near the fence crest `[10.04,25.27,48.68]`: only `MI_DirtDecal*`
  spots within 12–14 m (`Guildhall_PeripheryA.tatlevel.json` DecalActor set); the big
  poster decal in the file is `MI_DecalMundyAd` at `[18.35,35.82,80.7219]`
  scale `[0.2348,1.9475,3.84]` — material `MI_DecalMundyAd` binds authored
  `T_MundyAdXL_D.png` with `blend_mode=EBlendMode::BLEND_TranslucentGreyTransmittance`
  (`game/data/generated/materials.json`). All poster/decal sign materials share this
  translucent blend (MundyAd, Oddfellow, OddFellow, DecalPoster*).
- Decal runtime (READ-ONLY): `level_loader.gd:495-508` (UE +X vs Godot −Y basis fix),
  `level_loader.gd:7478-7538` (`_is_decal_material_usable` token-match gate),
  `level_loader.gd:7586-7638` (`_build_decals`, `Decal` nodes + `distance_fade`).
  A Godot `Decal` with a wrong basis/extent or with no wall behind it reads exactly
  like PCKF16: a translucent pale-cyan card floating mid-air.
- `mission_controller.gd:638-683` (`_add_guildhall_sign_letter_emission`,
  `SM_Guildhall_Sign` 4-surface split) and `:597-635` (MACLEOD emission) are the only
  sign repairs in the consumer — neither addresses a courtyard billboard.

Determination: **missing/misplaced mesh-or-decal at the consumption layer, not a
producer texture-binding gap**. The strings exist in neither the level JSON nor the
recovered texture set, the steam route shows no such sign (steam-pair-missing), and
the visual signature (translucent, bordered, wall-less) matches a decal-projection
fault in `level_loader.gd` decal handling. Fix belongs to the lane owning
`level_loader.gd` decal placement/consumption (and possibly the umbra/visibility of
the backing fence), **not** `tools/parse_materials.py`. Placing or deleting anything
here without the loader owner would be guessing.

### Evidence template (sign)

- `03:20` + `PCKF16` + `game/src/core/level_loader.gd:7586` (`_build_decals`) +
  extracted-data `game/data/generated/levels/Guildhall/Guildhall_PeripheryA.tatlevel.json`
  (`SM_Guildhall_Sign pos=[10.04,25.27,48.6854]`; nearest decals are `MI_DirtDecal*`
  at ~12 m; `MI_DecalMundyAd pos=[18.35,35.82,80.7219]` scale 3.84 m) +
  `game/data/generated/materials.json` (`MI_DecalMundyAd` albedo `T_MundyAdXL_D.png`,
  `blend_mode=BLEND_TranslucentGreyTransmittance`).
- Steam: `01:48–02:00` + `KF15/KF16` + `courtyard-sign = steam-pair-missing`
  (`docs/reference/clip_20261203_steam/BREAKDOWN.md` §3).

---

## 3. shed-door-texture — VERIFIED (missing/untextured cream) in port

### Port evidence (prompts work, surface does not)

| Frame | Timestamp | Keyframe | Observed |
|---|---|---|---|
| PCKF26 | `05:20` | `PCKF26_05m20s_door_cream_open_lock.jpg` (FULL) | Flat-cream door wash filling frame + `[F] OPEN` / `[F] [HOLD] LOCK`; wood plank ceiling + white edge glow at right; wall-mounted turret with hanging cable at right |
| PCKF24 | `05:00` | `PCKF24_05m00s_rain_street.jpg` (FULL) | Brick corner, shed doorway with horizontal white bar, streetlamp, iron fence |
| PCKF23 | `04:51` | `PCKF23_04m51s_beige_flash.jpg` (FULL) | Cream full-screen wash over balustrade/shed doors + `[F] POWER OFF`, grappling gun + red arcs below |

Prompts render on top in all three, so the `swinging_doors` placement + prompt path is
alive; only the leaf surface is wrong.

### Steam ground truth (correct door reference)

- `01:26` + `KF17_01m26s_door_lamp.jpg`: dark paneled wood double door + wall lantern
  on foggy street corner (closest shed-door-texture match). Runner-up: arched doorway
  with hedge `02:00` (no KF). **No green painted shed doors in this run** — the port
  is not expected to show green paint; it is expected to show dark wood/panels.

### Producer-side findings

- Shed walls in the level are `SM_Shed_WallA_Int_2x6`
  (`Guildhall_Gameplay.tatlevel.json`, `pos=[14.0,52.9959,-49.037]` and
  `[2.6,19.4959,-0.363]`) → slot `MI_PlasterOldA_Warm` →
  `game/data/generated/materials.json` binds `T_Plaster_D04.png` (+N/ORM),
  `albedo_source=stream-ranked` — **present on disk** (`Raw/.../T_Plaster_D04.png`
  1.38 MB). Not a missing PNG.
- Door leaves on the route resolve to glass/wood families, all with authored binds:
  - `SM_Urban_Ext_FrontDoorA_Glass` → `M_GlassPanels` (D+N+O+ORM authored,
    `BLEND_TranslucentGreyTransmittance`, two-sided) — `WindowPanel_D.png` is frosted
    glass with brown frame (verified visually); at nose distance an out-of-focus
    glass leaf + white frame highlight reads cream/white.
  - `SM_Manor_Door_Single` → slot0 `MI_ManorFrontDoor` (`T_ManorDoor_D.png` 835 KB,
    present) + slot1 `/Engine/EngineMaterials/WorldGridMaterial` (placeholder).
  - `SM_Manor_Doorway_Double_4x8` → `MI_PlasterSmoothA_White` (`T_Plaster_D.png` 1.6 MB,
    present, tint `[0.12,0.11,0.097]`).
- `MI_Default_White` (pure-white tint, `albedo_source=none`) exists but is bound only
  to `SM_Shape_*` debug primitives — no door mesh references it in
  `mesh_materials.json`.
- So at the producer layer: **no missing texture binding found** — every candidate
  leaf/frame material carries an authored D (+N/ORM) whose PNG exists.

### Where the cream actually comes from (other lane's files — NOT touched)

- Loader runtime (READ-ONLY): `get_material_for_ue` fallback chain
  `level_loader.gd:1928-2001` (substring-guess tiers + `tat_fallback_tier` meta;
  flat-colour path `alb==null and tint!=null` at `:1993-2001` with near-white warn at
  `:1998-2001`); WorldGrid substitution `level_loader.gd:2553-2582`
  (`_fix_worldgrid_door_surfaces`: fully-gridded asset → `WORLDGRID_GATE_MATERIAL` /
  `WORLDGRID_GLASS_MATERIAL`, partial → slot 0); glass path `:1736-1743`
  (`_build_glass_material` for translucent+glass); emissive-cream guard
  (`invented_white_materials`, W10-P2). A nose-close glass/WorldGrid leaf rendered
  through any of these paths is exactly a flat cream/white wash with live prompts —
  PCKF24's white bar and PCKF26's cream field both fit the glass-leaf
  (`SM_Urban_Ext_FrontDoorA_Glass` / `SM_OldManor_GlassPanel`) or WorldGrid-slot
  (`SM_Manor_Door_Single` slot 1) substitution, not a missing PNG.
- Fix requires opening the runtime material on the actual PCKF26 leaf (probe the leaf
  mesh + `tat_fallback_tier` / `tat_wet_ground` metas live) and changing
  `level_loader.gd` door/glass handling — **shared file, forbidden for this lane**.

### Evidence template (door)

- `05:20` + `PCKF26` + `game/src/core/level_loader.gd:1948` (`door` substring-guess
  branch) / `:2553` (`_fix_worldgrid_door_surfaces`) + extracted-data
  `game/data/generated/mesh_materials.json`
  (`SM_Manor_Door_Single → [MI_ManorFrontDoor, /Engine/.../WorldGridMaterial]`;
  `SM_Urban_Ext_FrontDoorA_Glass → [M_GlassPanels]`) +
  `game/data/generated/materials.json`
  (`M_GlassPanels` D+N+O+ORM authored translucent; `MI_ManorFrontDoor`
  `T_ManorDoor_D.png` stream-ranked).
- `05:00` + `PCKF24` (white bar) + same loader refs.
- Steam: `01:26` + `KF17` (dark paneled double door + wall lantern = correct reference).

---

## Files changed

**None.** No producer, consumer, test, doc (other than this lane report), or gate file
was modified. Working tree already contained unrelated modifications
(`game/src/core/weather_visuals.gd`, `game/src/missions/mission_controller.gd`,
`game/src/player/thief_character.gd`, `game/src/ui/*`, untracked
`game/src/interact/ladder_truck.gd`, `tools/test_anim_consumer_pins.py`) — all left
untouched; no commit/push/branch-switch performed.

## Fix summary

No fix landed. All three items trace past the producer boundary into
`game/src/core/level_loader.gd` (shared, lane-forbidden) and/or the landscape/decal
shaders owned by another lane:

1. ground-textures → needs loader/shader wet-puddle work, not a `parse_*.py` bind.
2. courtyard-sign → needs loader decal-placement/consumption work (no authored
   McDonough/Cromwant placement or texture exists to bind).
3. shed-door-texture → needs loader door/glass/WorldGrid runtime work (all candidate
   PNGs already bound and present).

## Regen needed?

**No.** `tools/parse_*.py` outputs were not changed, so `make normalize` must NOT be
run from this lane (it would also mutate the shared main checkout through the
symlinked `game/data` tree). If the loader-owning lane changes layer/texture
expectations, that lane should flag regen at merged HEAD.

## Open questions (for the owning lanes)

1. Which live mesh is the PCKF26 cream leaf (glass `SM_Urban_Ext_FrontDoorA_Glass`,
   `SM_Manor_Door_Single` WorldGrid slot 1, or a shed-door frame), and what are its
   runtime `tat_fallback_tier` / `tat_wet_ground` metas? (Needs one live Godot run —
   forbidden for this lane; NO Godot was run.)
2. Which decal actor (if any) produces the PCKF16 McDonough/Cromwant cards — a
   `DecalActor` with a bad basis/extent, or a poster/sign mesh missing its backing
   wall? The strings match no extracted placement and no recovered texture.
3. Is the PCKF16 card's backing surface absent in the extract (hole), or is the Godot
   `Decal` basis/extent (`level_loader.gd:7586-7638`) projecting a real poster
   (e.g. `MI_DecalMundyAd` scale 3.84 m) into mid-air?
4. Ground: is the PCKF15/17/27 flatness a `_landscape_weighted_material` weightmap
   miss on those exact components, the single-surface `_landscape_material`
   fallback, or purely the missing wet/puddle mirror (`tat_landscape.gdshader:130-168`
   vs steam KF11/KF15/KF18)? All candidate fixes are in `level_loader.gd`/shaders.
5. PCKF23 cream wash + `[F] POWER OFF`: DoorWard glyph flash or the same glass-leaf
   overexposure as PCKF26? Replayed live with the leaf identified in (1).
