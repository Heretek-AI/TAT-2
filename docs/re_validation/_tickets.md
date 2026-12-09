# RE ticket slices (Depth-0 decomposition)

Sources: docs/audit_post_rewrite/0*.md + _wave2_*.md (401 UNVERIFIED hits), docs/audit_line_by_line/INDEX+01-08, game/src (137 gd), tools/ (94 py + tat-extract).
Rule: 1 ticket = 1 mechanic/constant/widget/class. Verdicts only with exact UE5 path/symbol/address.

## 01_parsers (tools/ producers vs extracted JSON + usmap)
- parse_tables counters/basis/scan-by-type; parse_materials caps 241/27 + Tier-3; parse_weather fields (HorizonFalloff/SecondFog/volumetric); parse_devices starts_on producer null; parse_vfx TEX_PREFERENCE; extract_audio synth deletion; tat-extract usmap fail-closed + audio gap; manifest/contracts/baseline plumbing.
## 02_ui_hud
- UMG widgets (parse_umg) vs extracted UI JSON; settings labels (ST_Settings); glyph atlas regions (BPUI_InputActionIcon); st_port/loc census (#445); KF001-033 layouts (menu/loading/ledger/wardrobe/settings/pause/prep).
## 03_den
- Deco actors (BP_TestDecoArea_Interactable), gramophone/candelabra/wall-light/desk-lamp BPs, map table, ledger prompt; KF004-033.
## 04_world_lighting
- C_Sky_Gradient/M_Sky curve semantics (cue4 bytecode), ExponentialHeightFog scalars, RectLight/Omni, collider AggGeom partitions, Niagara systems (#279).
## 05_player_gadgets
- DA_CharactersMetadata loadouts, DT_GearMetadata seats, GE stamina (0.65/regen/dash CDs), fairy CDO, slithersap/smoke/bottle GE curves, CharMoveComp speeds.
## 06_ai_devices
- StateTree assets (17), DT_ReactionEvents caps/grace, guard/civilian AIC defaults, turret bIsOn/flicker, Evil Eye rotate 1.0s, ward/blueprint activation.
## 07_interactables_loot
- Door BP swing/pivot, lockpick, loot containers slots, payout/KF104 reward tables, escape SummonBox, goo valve GE.
## 08_native_cpp
- Native-only logic: UFunction/RTTI/string xrefs in TAT-Win64-Shipping.exe via DoorProject (doors first), batch 20-50 per invocation, max 2-3 concurrent readOnly queries.
