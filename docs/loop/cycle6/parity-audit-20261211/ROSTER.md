# Steam parity audit — 100-agent roster (2026-12-11)

Owner-approved sources:

- Shipping binary: `<Steam library>/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
- Packs: `<Steam library>/steamapps/common/Thick As Thieves/TAT/Content/Paks/`
- Footage: `<home>/Videos/gameplay 12-3-2026/STEAM Full Mission 2026-12-03 18-33-13.mp4` (3840x2160, 60 fps, 2255.75 s)
- Existing r2 evidence: `docs/loop/cycle5/r2wave/INDEX.md`, `LEDGER.md`, `agent_000.md`–`agent_099.md`
- Extracted evidence: `extracted/json/`, `extracted/assets/`, `tools/ue4ss/output/CXXHeaderDump/`
- Port: `game/src/`, `game/data/generated/`, `tools/parse_*.py`

Rules for every agent: read-only except its own report below; no Ghidra; targeted r2 only
(`timeout 120 r2 -q -e scr.color=0`, `aa` seeds / existing shards first, never `aaa`, never `-w`);
video frames only under `/tmp/opencode/parity-audit/agent_NNN/`; cite timestamps plus
`file:line`, dump path, or r2 VA; mark unknowns `STILL_UNVERIFIED`; never invent values.

| Agent | Scope | Report |
|---:|---|---|
| 001 | Sky dome, weather presets, HorizonFalloff, sun/moon placement | agent_001_sky.md |
| 002 | Fog, atmosphere, volumetric fog/clouds, inscattering | agent_002_fog.md |
| 003 | Exposure/AEM, tonemap, bloom, colour/adaptation | agent_003_exposure.md |
| 004 | Directional/moon light, shadows, SkyLight/IBL ambient | agent_004_lights.md |
| 005 | Level geometry, collision, world streaming, portals | agent_005_levels.md |
| 006 | Materials, material graph evaluator, texture slots | agent_006_materials.md |
| 007 | Static meshes, Nanite-like substitutes, LOD, texture caps | agent_007_meshes.md |
| 008 | Decals, ground/wetness, puddles, landscape surfaces | agent_008_surfaces.md |
| 009 | Particles/Niagara systems, emitters, culling, ribbons | agent_009_niagara.md |
| 010 | Post-process, screen effects, lens rain, X-ray/OSE visuals | agent_010_postfx.md |
| 011 | Character controller, capsule, gravity, slopes, stairs | agent_011_movement.md |
| 012 | Locomotion speeds, sprint/crouch/prone/crawl, stamina | agent_012_locomotion.md |
| 013 | Jump, climb, ladder, pipe, mantling, vaulting | agent_013_traversal.md |
| 014 | Camera, lean/roll, FOV, shake, aim offsets | agent_014_camera.md |
| 015 | Animation states, locomotion blends, root motion | agent_015_animation.md |
| 016 | Blendspaces, additive poses, hit reactions, aim offsets | agent_016_blendspaces.md |
| 017 | Input actions/contexts, rebinding, glyphs, devices | agent_017_input.md |
| 018 | Pickpocket fairy, targeting, hold/release, theft flow | agent_018_fairy.md |
| 019 | Combat, takedown, damage, health/downed/revive | agent_019_combat.md |
| 020 | Tools: smoke, slithersap, bottles, projectiles, arcs | agent_020_tools.md |
| 021 | Guard AI states, patrols, investigation, combat transitions | agent_021_guard_ai.md |
| 022 | Behavior trees, blackboards, EQS, state trees | agent_022_behavior.md |
| 023 | Sight model: cones, distance, occlusion, awareness | agent_023_sight.md |
| 024 | Hearing model: noise, occlusion, portals, thresholds | agent_024_hearing.md |
| 025 | Civilian NPCs, schedules, reactions, dialogue hooks | agent_025_civilians.md |
| 026 | Navigation mesh, steering, doors/ladders, path smoothing | agent_026_navigation.md |
| 027 | Guard placement, rosters, loadouts, spawn groups | agent_027_guard_placement.md |
| 028 | Individual knowledge/attitudes, memory decay, suspicion | agent_028_knowledge.md |
| 029 | Drowsy/sleep, alarm states, reaction roles | agent_029_reactions.md |
| 030 | Ranged/melee guard attacks, aim, projectiles, hit reactions | agent_030_guard_combat.md |
| 031 | Light probing and stealth visibility | agent_031_light_stealth.md |
| 032 | Noise bus, footstep/material noise, barks/triggers | agent_032_noise.md |
| 033 | Loot items, containers, stash, inventory, encumbrance | agent_033_loot.md |
| 034 | Clues, clue sets, readers, objectives, journals | agent_034_clues.md |
| 035 | Doors, gates, locks, magnetic/vine/pressure mechanisms | agent_035_doors.md |
| 036 | Security turrets, beams, alarms, vaults, ward zones | agent_036_security.md |
| 037 | Interactables: ladders, cars, puddles, lanterns, pickups | agent_037_interactables.md |
| 038 | Escape, extraction, match phases, win/lose flow | agent_038_escape.md |
| 039 | Contracts, payout, progression, unlocks, currencies | agent_039_progression.md |
| 040 | Quests/personal quests, spawners, NPC clue actors | agent_040_quests.md |
| 041 | Wwise events, banks, switches/states, buses | agent_041_audio_events.md |
| 042 | Footsteps/foley/surface audio and timing | agent_042_footsteps.md |
| 043 | Ambience, weather beds, interior/exterior zones | agent_043_ambience.md |
| 044 | Music system, intensity layers, stingers, transitions | agent_044_music.md |
| 045 | VO barks, subtitles, VO director, priority/ducks | agent_045_vo.md |
| 046 | Device/UI sounds, alarms, doors, tools, impacts | agent_046_device_audio.md |
| 047 | Audio mixing, trims, occlusion, spatialization, falloff | agent_047_mixing.md |
| 048 | Missing/placeholder audio assets and silent paths | agent_048_audio_gaps.md |
| 049 | Main menu, mission prep, Den hub screens | agent_049_menus.md |
| 050 | HUD: objectives, detection, noise, tool state, prompts | agent_050_hud.md |
| 051 | Map/clue overlays, compass, boundaries, markers | agent_051_map_ui.md |
| 052 | Contract table, ledger, wardrobe, unlock catalogue | agent_052_meta_ui.md |
| 053 | Tutorial/FTUE text, videos, prompts, completion flow | agent_053_tutorial.md |
| 054 | Settings, accessibility, localisation, fonts/glyphs | agent_054_settings.md |
| 055 | Touch/mobile UI, performance scaling, input parity | agent_055_mobile.md |
| 056 | Loading, transitions, cinematics, media playback | agent_056_loading.md |
| 057 | Den interactables and hub dressing behaviour | agent_057_den.md |
| 058 | Post-match, review mode, stats, rewards presentation | agent_058_postmatch.md |
| 059 | UI art direction, themes, icons, animation, feedback | agent_059_ui_art.md |
| 060 | Text/string fidelity and missing/placeholder copy | agent_060_strings.md |
| 061 | Mission controller orchestration and phase wiring | agent_061_mission_controller.md |
| 062 | Game state, match timers, persistent match data | agent_062_game_state.md |
| 063 | Networking/replication, authority, client prediction | agent_063_netcode.md |
| 064 | GAS abilities/effects/tags and attribute ownership | agent_064_gas.md |
| 065 | Save/load, persistence, migration, failure handling | agent_065_save.md |
| 066 | Localization pipeline and language switching | agent_066_localization_pipeline.md |
| 067 | Physics, projectiles, traps, impulses, debris | agent_067_physics.md |
| 068 | Collision authoring/provenance and missing colliders | agent_068_collision.md |
| 069 | Performance, draw calls, shader compile, hitches | agent_069_performance.md |
| 070 | Memory, async loading, pooling, leaks, lifetime | agent_070_lifetime.md |
| 071 | Character/mesh appearance, rigs, morphs, clothing | agent_071_characters_visual.md |
| 072 | Props/world dressing fidelity and missing replacements | agent_072_props.md |
| 073 | Vegetation, hair/ivy/cloth, wind interaction | agent_073_vegetation_cloth.md |
| 074 | Water, wet streets, reflections, SSR substitutes | agent_074_water.md |
| 075 | Volumetric beams, smoke, fire/light shafts, transparency | agent_075_volumetrics.md |
| 076 | Shadows/contact grounding/AO/GI substitutes | agent_076_shadows_gi.md |
| 077 | Texture quality, streaming, compression, mipmaps | agent_077_textures.md |
| 078 | Animation assets/montages/notifies and root-motion data | agent_078_animation_assets.md |
| 079 | Cinematics/camera shots and character staging | agent_079_cinematics.md |
| 080 | Font/rendering of HUD text, DPI, aspect ratios | agent_080_text_rendering.md |
| 081 | Extractor/parse_weather provenance vs dumps | agent_081_weather_producer.md |
| 082 | Level/table producers vs extracted JSON | agent_082_level_producers.md |
| 083 | Material producers vs CachedExpressionData | agent_083_material_producers.md |
| 084 | Animation/audio producers vs extracted metadata | agent_084_anim_audio_producers.md |
| 085 | UI/localization producers vs extracted tables | agent_085_ui_producers.md |
| 086 | AI producers vs behavior/state-tree dumps | agent_086_ai_producers.md |
| 087 | Plugin audit recheck: implemented/partial/stub/open gaps | agent_087_plugins.md |
| 088 | r2wave anchor coverage and false/stale anchors | agent_088_r2_anchors.md |
| 089 | Missing 122-ish extracted files: sky, blendspace, effects | agent_089_missing_dumps.md |
| 090 | Generated-data reproducibility and stale generated trees | agent_090_generated_data.md |
| 091 | Footage 00:00–04:00: opening/menus/map entry | agent_091_footage_00_04.md |
| 092 | Footage 04:00–08:00: traversal/stealth approach | agent_092_footage_04_08.md |
| 093 | Footage 08:00–12:00: guards/senses/loot | agent_093_footage_08_12.md |
| 094 | Footage 12:00–16:00: devices/interactions/takedowns | agent_094_footage_12_16.md |
| 095 | Footage 16:00–20:00: alarms/combat/escape pressure | agent_095_footage_16_20.md |
| 096 | Footage 20:00–24:00: objectives/progression/UI | agent_096_footage_20_24.md |
| 097 | Footage 24:00–28:00: audio/visual fidelity cues | agent_097_footage_24_28.md |
| 098 | Footage 28:00–32:00: movement/camera/animation cues | agent_098_footage_28_32.md |
| 099 | Footage 32:00–37:36: finale/extraction/end state | agent_099_footage_32_end.md |
| 100 | Cross-domain root causes, duplicates, prioritized fix waves | agent_100_synthesis.md |
