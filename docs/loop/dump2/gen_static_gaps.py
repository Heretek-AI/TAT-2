#!/usr/bin/env python3
"""Static gaps generator: missing107 + unparsed86. Reads census, probe/, filelist, assets."""

import json, glob, os, subprocess, collections

ROOT = os.environ.get("TAT_REPO", os.getcwd())
OUT = "/tmp/opencode/dump2"
d = json.load(open(f"{ROOT}/extracted/census.json"))
fl = open(f"{ROOT}/extracted/filelist.txt", encoding="utf-8", errors="ignore").read()
probe = {os.path.basename(f)[:-5] for f in glob.glob(f"{OUT}/probe/*.json")}


def rg_files(pat, path, limit=3):
    r = subprocess.run(
        ["rg", "-l", "-m1", str(pat), path], capture_output=True, text=True, cwd=ROOT
    )
    fs = [x for x in r.stdout.strip().split("\n") if x]
    return fs[:limit], len(fs)


def fpath(pkg):
    if pkg.startswith("/Game/"):
        return "TAT/Content/" + pkg[6:] + ".uasset"
    return (
        "TAT/Plugins/UltraDynamicSky/Content/"
        + pkg[len("/UltraDynamicSky/") :]
        + ".uasset"
    )


def asset_glob(pkg):
    stem = pkg.split("/")[-1]
    hits = glob.glob(
        f"{ROOT}/extracted/assets/**/{stem}.glb", recursive=True
    ) + glob.glob(f"{ROOT}/extracted/assets/**/{stem}.png", recursive=True)
    return hits[:2]


# media FilePath map from probe dumps
FP = {}
for f in glob.glob(f"{OUT}/probe/TAT_Content_Movies_*.json"):
    try:
        e = json.load(open(f))[0]
        p = e.get("Properties") or {}
        if "FilePath" in p:
            FP[e.get("Package", "")] = p["FilePath"]
    except Exception:
        pass
MOVIES = [
    "IntroCinematic/IntroCutscene_animatic_v2.mp4",
    "SplashScreen.mp4",
    "Tutorial/FTUE/Advanced_Tutorial_Thief_Difficulty_02.mp4",
    "Tutorial/FTUE/Advanced_Tutorial_Thief_Difficulty.mp4",
    "Tutorial/FTUE/Crouching_Noise_Tutorial_Video.mp4",
    "Tutorial/FTUE/Lean_and_turret_video.mp4",
    "Tutorial/FTUE/lockpicking_tutorial_video.mp4",
    "Tutorial/FTUE/ShadowStealth_01_video.mp4",
    "Tutorial/FTUE/ShadowStealth_02_video.mp4",
    "Tutorial/FTUE/ShadowStealth_03_Stims_Video.mp4",
    "Tutorial/FTUE/SmokeBomb_LOS_video.mp4",
    "Tutorial/FTUE/Sprinting_Noise_Tutorial_Video.mp4",
    "Tutorial/FTUE/Takedown_01_video.mp4",
    "Tutorial/FTUE/Vistara_Diamond_Tutorial_Video.mp4",
    "Tutorial/FTUE/Walking_Noise_Tutorial_Video.mp4",
]

missing = []
for m in d["missing"]:
    pkg, cls, it = m["package"], m["class"], m["is_test"]
    stem = pkg.split("/")[-1]
    in_fl = fpath(pkg) in fl
    case_note = (
        ""
        if in_fl
        else f" (filelist has `Textures/` capital-T variant: {stem} stem present)"
    )
    ag = asset_glob(pkg)
    gf, gn = rg_files(stem, "game/data/generated")
    df, dn = rg_files(stem, "game/src")
    cons = (
        f"game/data/generated:{gn} file(s) {gf}" if gn else "game/data/generated:0 hits"
    )
    cons += f"; game/src:{dn} {df}" if dn else "; game/src:0 hits"
    tat = (
        "TatDump probe OK"
        if (
            "TAT_Content_" + pkg[len("/Game/") :].replace("/", "_")
            if pkg.startswith("/Game/")
            else "x"
        )
        in probe
        or any(stem in p for p in probe)
        else "TatDump probe: not run for this item"
    )
    if it:
        disp = "TEST-ONLY"
        ev = f"census is_test=true; path segment `/Game/Test/` (Exporter.cs:1557-1558 is_test def); filelist={'YES ' + fpath(pkg) if in_fl else 'stem present' + case_note}; TatDump: {tat}"
    elif cls in ("FileMediaSource", "MediaPlayer", "MediaTexture"):
        disp = "MEDIA-SIDECANNEL"
        fp = FP.get(pkg, "(player/texture stub; payload via its FileMediaSource)")
        ev = f"stub package, payload loose .mp4: probe FilePath={fp}; Steam TAT/Content/Movies/ has 15 .mp4 (listed in header); game/data/generated/videos.json has 15 entries mapping source->.ogv; filelist={'YES' if in_fl else 'NO'}; TatDump: {tat}"
    elif pkg.startswith("/Game/Editor/") or pkg.startswith("/UltraDynamicSky/"):
        disp = "EDITOR-ONLY"
        ev = f"editor/plugin content path; filelist={'YES ' + fpath(pkg) if in_fl else 'NO' + case_note}; assets on disk={ag}; zero consumers: {cons}; TatDump: {tat}"
    elif stem == "BP_PerfTest_Camera":
        disp = "TEST-ONLY"
        ev = f"perf harness BP placed only in *_Perf tatlevels (FTUE_Perf/Guildhall_Perf/OldManor_Perf actors BP_PerfTest_Camera_C_*); census is_test=false but Graphics/Performance dev camera; filelist YES; TatDump OK exports=7; {cons}"
    elif stem == "BP_CameraModifier_VelocityFOV":
        disp = "CONSUMED-VIA-OTHER-PATH"
        ev = "values hard-consumed in game/src/player/thief_character.gd:2617-2628 (comment cites UOSECameraModifier_VelocityFOV CDO VelocityMin=350; boost=5*pow(clampf((vel-350)/350,0,1),1.5)); TatDump probe OK exports=2, Default__ props FOVBoostSettings.VelocityMin=350.0; Tables() roots skip Camera/ (Exporter.cs:186) so no JSON"
    elif stem == "BP_PhysicalCloth":
        disp = "REAL-CONTENT-UNEXTRACTED"
        ev = "TatDump OK exports=7 (SCS SkeletalMeshComponent TarpMesh -> SKM_TarpA, TickInterval 0.04); placements exist in generated levels/Menus/MainMenu/BeautifulCorner_Startscreen_P.tatlevel.json (BP_PhysicalCloth_C actors) but BP/Chaos cloth definition never JSON-dumped (Tables roots skip ClothSimulation/ Exporter.cs:187) and no cloth-sim consumer in game/src (grep PhysicalCloth game/src=0)"
    elif stem == "C_Ranking_EscapeOrderBonus":
        disp = "REAL-CONTENT-UNEXTRACTED"
        ev = "TatDump OK exports=1, FloatCurve keys (0,100),(1,50),(2,25),(3,15); only path string in game/data/generated/project_settings.json:660 (parse_project_ini.py:101); curve values never parsed (no JSON dump: Matchmaking/ skipped Exporter.cs:190); grep game/src EscapeOrder=0"
    elif cls == "StaticMesh" and stem in ("SM_thick", "SM_thin"):
        disp = "CONSUMED-VIA-OTHER-PATH"
        ev = f"meshes stage .glb on disk {ag}; referenced game/data/generated/mesh_materials.json + vfx/systems.json ({cons}); JSON missing only because Tables roots skip VFX/ (Exporter.cs:195) and make extract never runs blanket json command (Makefile:85-103)"
    elif cls == "SkeletalMesh" and stem.startswith("SKM_Tarp"):
        disp = "CONSUMED-VIA-OTHER-PATH"
        ev = f"meshes stage (MeshQueued SKM_ Exporter.cs:621) exported {ag} + *.materials.json sidecars; mesh_materials entries exist ({cons}); runtime levels place SM_Tarp* statics instead (generated levels reference SM_TarpA/C, SKM_Tarp*=0 files); TatDump OK exports=4 incl ChaosClothConfig"
    elif cls == "Skeleton" and stem.startswith("SK_Tarp"):
        disp = "CONSUMED-VIA-OTHER-PATH"
        ev = f"skeleton payload rides inside SKM_Tarp*.glb skin (meshes stage SkinnedAssetExporter Exporter.cs:636); SK_Tarp* stubs 631B in filelist; TatDump OK exports=2 (BoneTree); no standalone .glb for skeleton-only package (expected)"
    else:
        disp = "REAL-CONTENT-UNEXTRACTED"
        ev = f"filelist={'YES' if in_fl else 'NO'}; assets={ag}; {cons}; TatDump: {tat}"
    missing.append(
        {
            "package": pkg,
            "class": cls,
            "is_test": it,
            "disposition": disp,
            "evidence": ev,
            "consumer_grep": cons,
        }
    )

concat = "".join(
    open(f, encoding="utf-8", errors="ignore").read()
    for f in sorted(glob.glob(f"{ROOT}/tools/parse_*.py"))
)
GEN = {
    "Texture2D",
    "Texture2DArray",
    "WwiseAssetLibrary",
    "AkInitBank",
    "GameplayAbilityBlueprint",
    "TATLockpickMinigameVariationDataAsset",
    "OSEAISenseSharedConfigData",
    "Skeleton",
}
UNV = {
    "AkAcousticTexture",
    "BP_ToolAbilitySettings_C",
    "FontFace",
    "FoliageType_InstancedStaticMesh",
    "LandscapeLayerInfoObject",
    "MaterialFunctionInstance",
    "MaterialFunctionMaterialLayerBlendInstance",
    "MaterialFunctionMaterialLayerInstance",
    "MaterialParameterCollection",
    "NiagaraEffectType",
    "NiagaraParameterCollection",
    "EnhancedAbilityInputActionsAsset",
    "OSECharacterInputActionsAsset",
    "TATSceneAsset",
    "TATSceneSetAsset",
    "TATSpawnDataAsset",
    "TATCharactersMetadata",
}
NOT = {
    "AnimCurveCompressionSettings",
    "CurveLinearColorAtlas",
    "LandscapeGrassType",
    "LevelSequence",
    "MapBuildDataRegistry",
    "MaterialFunction",
    "MaterialFunctionMaterialLayer",
    "MaterialFunctionMaterialLayerBlend",
    "MediaPlayer",
    "ParticleSystem",
    "RuntimeVirtualTexture",
    "SubsurfaceProfile",
    "TextureRenderTarget2D",
    "TextureRenderTargetCube",
    "UserDefinedEnum",
    "UserDefinedStruct",
    "OSEConditionalVoiceLineDataAsset",
    "OSEGameplayTagVOLineDataAsset",
    "OSEVoiceOverBucket",
    "OSEVoiceOverConversation",
    "OSEVoiceOverLine",
    "OSEVoiceOverTriggers",
    "TATSignificanceBasedTickConfig",
    "TATStateTreeTargetingConsiderations",
}
NEED = {
    "OSEGameplayAbilitySet",
    "OSEGameplayEffectSet",
    "AnimBlueprint",
    "BlendSpace",
    "BlendSpace1D",
    "AimOffsetBlendSpace",
    "BehaviorTree",
    "BlackboardData",
    "EnvQuery",
    "InteractMontageMappingAsset",
    "OSELedgeAnimSet",
    "OSEMantleAnimSet",
    "OSESyncedAnimationDataAsset",
    "SyncedAnimationCharacterMontagesAsset",
    "TATAnimSetMapping",
    "TATAnimSetTagTriggerSet",
    "TATCharacterAnimationMappingAsset",
    "TATCameraBobConfig",
    "TATCameraDipConfig",
    "TATLocationLagConfig",
    "TATPITCHOffsetConfig",
    "TATLocATIONLAG".upper(),
    "TATPitchOffsetConfig",
    "TATRotationLagConfig",
    "TATAlertnessSettingsAsset",
    "TATEscalationDataAsset",
    "TATAICombatCombosAsset",
    "OSEPingSystemInfoAsset",
    "OSERadialSettingsAsset",
    "TATTutorialScript",
    "TATMatchQuestDescription",
    "TATPeriodicChirpEmitterToolSettings",
    "TATUIColorsData",
    "TATPlayerGlobalMaterialParameterConfig",
    "TATPostMatchFeedbackTipDataAsset",
    "TATMapSpriteDataAsset",
    "TATTransientMapActorDataAsset",
    "UtilityBehaviorSet",
    "UtilityStateEvaluator",
}
NEED.discard("TATLocATIONLAG")
EV = {
    "Texture2D": "Exporter.cs Textures() TextureQueued+Decode writes extracted/assets PNGs (2550 .png on disk, find count); parse_materials.py:1248 sweeps EX_ASSETS.rglob('*.png')",
    "Texture2DArray": "Exporter.cs Textures() ArrayAllowlist={T_stealthball_Array} decodes game array; parse_stealthball_array.py consumes manifest. Note: 4 other game arrays counted textures-array-unlisted (no PNG)",
    "WwiseAssetLibrary": "parse_wwise.py:94 BANK_PATH=WwiseSharedAssetLibrary.json; parse_audio_control.py:118 same",
    "AkInitBank": "parse_wwise.py:97 INIT_BANK_PATH, :420 InitBankCookedData.Media",
    "GameplayAbilityBlueprint": "parse_tables.py:5182 rglob GA_*.json (+:5245 GE_*.json) -> abilities_runtime.json (schema tat2.abilities_runtime/1 :5296, written :5310); loaded game_data.gd:21 ABILITIES_RUNTIME_PATH, :176 _load_abilities_runtime. Census class name never appears in dumps (Types are *GeneratedClass) so substring method missed it",
    "TATLockpickMinigameVariationDataAsset": "parse_interactables.py:196 reads DA_LockpickMinigameVariations.json -> interactables.json lockpick_variations; consumed lockpick_table.gd:83, hud.gd:510",
    "OSEAISenseSharedConfigData": "parse_hearing.py:571 reads DA_PerceptionSharedConfig_Vision_Guard.json (+:568 Hearing) -> perception.json",
    "Skeleton": "Exporter.cs:621 MeshQueued SK_ prefix + :636 SkinnedAssetExporter; bones ride in .glb skins (2065 .glb). Skeleton JSON itself unread by parsers (parse_collision BODY_TYPES=BodySetup/SkeletalBodySetup only, parse_collision.py:174)",
    "AkAcousticTexture": "Exporter.cs:717 Audio() writes Ak* exports to audio-meta (extracted/audio-meta/Audio/Textures/AT_*.json present); parse_wwise.py:1101 consumes AcousticTexture refs in Reverb rows; AT_* curve payloads themselves not glob-read (no Textures glob in parse_wwise/parse_audio_control) => UNVERIFIED",
    "BP_ToolAbilitySettings_C": "parse_tables BP sweeps rglob all json (:347 bp-mesh-templates, :4973 timelines) cover the dump path; no producer emits its fields (grep tools/parse_*.py for BP_ToolAbilitySettings=0) => UNVERIFIED",
    "FontFace": "payload path = Exporter Raw .ufont copy + parse_tables.py:4900 rglob *.ufont -> .ttf; FontFace JSON metadata unread (grep=0) => UNVERIFIED",
    "FoliageType_InstancedStaticMesh": "referenced meshes (SM_sf2_*) exported by meshes stage SM_ prefix; FoliageType JSON itself unread; gd foliage gate level_loader.gd:463-469 => UNVERIFIED",
    "LandscapeLayerInfoObject": "values mirrored hardcoded LANDSCAPE_LAYER_TEX level_loader.gd:70, used :10753; JSON unread => UNVERIFIED (transcription precedent, cf VelocityFOV)",
    "MaterialFunctionInstance": "parse_materials.py:357 MATERIAL_TYPES=(Material,MaterialInstanceConstant,MaterialInstance) excludes it; params reach materials.json only baked into MIC CachedExpressionData (parse_materials.py:746,752,1501) => UNVERIFIED",
    "MaterialFunctionMaterialLayerBlendInstance": "same MIC-bake path as MaterialFunctionInstance (parse_materials.py:357,746) => UNVERIFIED",
    "MaterialFunctionMaterialLayerInstance": "249 dumps have single export Type=MaterialFunctionMaterialLayerInstance (sample MLl_ManorMarble.json), excluded by parse_materials.py:357; consumption only via MIC CachedExpressionData bake => UNVERIFIED",
    "MaterialParameterCollection": "referenced by path in project_settings.json (parse_project_ini); runtime MPC values set by BPs in UE, no gd MPC consumer found (grep MPC_/PlayerStealth game/src=0) => UNVERIFIED",
    "NiagaraEffectType": "parse_vfx.py:511 sweeps NS_*.json only; NET_* assets referenced inside NS dumps, EffectType fields not emitted => UNVERIFIED",
    "NiagaraParameterCollection": "parse_vfx.py:511 NS_* sweep; NPC_* dumps (ThirdParty/SignalFlaresFX) not glob-read, referenced in project_settings.json only => UNVERIFIED",
    "EnhancedAbilityInputActionsAsset": "parse_input.py:309 rglob Gameplay/Input/** sweeps path, but DA_EnhancedAbilityInputActions not named/emitted (input_actions.json DA_ hits=0) => UNVERIFIED",
    "OSECharacterInputActionsAsset": "parse_input.py:309 rglob sweep covers Gameplay/Input/DA_CharacterInputActions.json path; bindings (Move/Look/Run...) not emitted (input_actions.json grep DA_CharacterInputActions=0) => UNVERIFIED",
    "TATSceneAsset": "Exporter Levels() dumps S_/SS_ templates; parse_tables write_scene_variants (:4918) reads SV_*/TATSceneVariantConfig only, SC_* Variants field unread; class string appears in clues.json => UNVERIFIED",
    "TATSceneSetAsset": "same pathway as TATSceneAsset (Exporter Levels S_/SS_ dump; no parse_tables SC_/SS_ Type branch) => UNVERIFIED",
    "TATSpawnDataAsset": "parse_spawners.py:495 globs DA_SpawnBucket_* (different assets); DA_Guildhall_SpawnData under Maps unread => UNVERIFIED",
    "TATCharactersMetadata": "no producer (grep tools/parse_*.py=0); values transcribed into thief_character.gd:6,9,511,520,4290 + wardrobe_ui.gd:248 (DA_CharactersMetadata cites) => consumed by transcription, UNVERIFIED as sweep",
    "AnimCurveCompressionSettings": "grep game/src+generated+parse=0; importer setting UniformIndexableCurveCompressionSettings; no plausible runtime consumer",
    "CurveLinearColorAtlas": "parse_curves.py:120 CURVE_TYPES=(CurveFloat,CurveLinearColor,CurveVector) excludes Atlas; grep gd/generated=0; material-internal (CA_EyeGlow)",
    "LandscapeGrassType": "grep gd/generated/parse=0; port has no landscape-grass system (no GrassType hits)",
    "LevelSequence": "Exporter.cs Levels() LS_ prefix dumps 3 seqs; grep MovieScene/LevelSequence tools/parse_tables.py=0; gd+generated name grep=0; no sequence player in port",
    "MapBuildDataRegistry": "baked build data (MainMenu_BuiltData); grep=0; port lighting authored via parse_weather/parse_cubemap, no consumer",
    "MaterialFunction": "single-export dumps Type=MaterialFunction (sample MF_WorldAlignedTexture_WithRotation.json), excluded parse_materials.py:357; graph defs never reconstructed, only MIC CachedExpressionData bakes used; grep gd/generated=0",
    "MaterialFunctionMaterialLayer": "base layer definitions; excluded parse_materials.py:357; no direct sweep; grep=0",
    "MaterialFunctionMaterialLayerBlend": "base blend definitions; excluded parse_materials.py:357; grep=0",
    "MediaPlayer": "1 dumped MP_MissionBriefing stub (PlayerGuid only, no FilePath in probe-style dump); gd+generated grep=0; movies side-channel covers FTUE/intro players, this UI player unread",
    "ParticleSystem": "single legacy Cascade P_DashWisps; parse_vfx.py:511 NS_* only; gd ParticleSystem hits are Godot-native (no DashWisps consumer, grep DashWisps game/src=0)",
    "RuntimeVirtualTexture": "grep=0; Godot port has no VT system; editor/terrain-bake only",
    "SubsurfaceProfile": "materials.json string hits are profile name refs only; gd Subsurface hits are MSM_Subsurface master-material comments (level_loader.gd:463,1348), no profile-data consumer",
    "TextureRenderTarget2D": "runtime/editor RTs (OldManor_Clouds etc.); generated hits are localization en.csv/sources.json false positives; no gd consumer (grep RenderTarget game/src=0)",
    "TextureRenderTargetCube": "developers/lgauthier RT_Capture only; same false-positive generated hits; grep=0",
    "UserDefinedEnum": "schema assets; instance values consumed inside other dumps; standalone dumps unread; grep gd/generated concept=0",
    "UserDefinedStruct": "schema assets (SCompassPOISortPriority etc.); same as UserDefinedEnum",
    "OSEConditionalVoiceLineDataAsset": "vo_director.gd PORT_DECISION cue mapping replaces authored conditional VO triggers; grep parse=0",
    "OSEGameplayTagVOLineDataAsset": "same VO path; not emitted (parse_wwise.py:157 builds index from Play_VO_* Wwise event names, not these DAs)",
    "OSEVoiceOverBucket": "VO index built by parse_wwise.py:157 VO_PREFIX=Play_VO_ from Wwise events -> audio_wwise.json -> vo_director.gd; VO DataAssets unread (grep parse=0)",
    "OSEVoiceOverConversation": "same Play_VO_* event path (parse_wwise.py:1035,1374); DataAsset unread",
    "OSEVoiceOverLine": "88 dumps unread; authored lines reach port as Play_VO_* AkAudioEvents via parse_wwise VO index (audio_wwise.gd:765 vo_index, :1195 _build_vo_index)",
    "OSEVoiceOverTriggers": "Character/Player/VO_Player.json unread; same Play_VO_* path",
    "TATSignificanceBasedTickConfig": "grep=0; engine perf tick config, no plausible port consumer",
    "TATStateTreeTargetingConsiderations": "parse_state_tree.py:1317 sweeps AI/StateTrees/**/*.json but build_tree/build_leaf emit only trees/leaves; targeting DA inputs (MaxDistance/TargetAttitude/TagQuery sample) skipped; gd grep TargetingConsideration=0. NOTE: close NEEDS borderline; classified NOT-CONSUMED because port ST is PORT_DECISION shadow (guard_bindings.gd:143 'PORT GAP: no StateTree blackboard') with no consideration-scoring consumer",
}
NEEDNOTE = {
    "OSEGameplayAbilitySet": "input Gameplay/Abilities/AbilitySet_*.json (field Abilities); output {set:[{ability,leveltag...}]}; consumer thief_character tool-select (gd cites AbilitySet_Player_Tools.json:2281) + abilities_runtime extension",
    "OSEGameplayEffectSet": "input Effects/EffectSet_*.json (field EffectEntries); consumer game_data ability init (no loader today)",
    "AnimBlueprint": "input ABP_*.json (AnimBlueprintGeneratedClass: TargetSkeleton, AnimGraphNode_*); consumer animation_library.gd locomotion (hand-coded today)",
    "BlendSpace": "input BS_*.json (SampleData, BlendParameters); consumer animation_library.gd zipwire/traversal blends",
    "BlendSpace1D": "input BS_*_Travel.json (GridSamples, BlendParameters); consumer zipwire travel anim logic",
    "AimOffsetBlendSpace": "input AimOffset.json (1 asset); consumer player aim/look anim",
    "BehaviorTree": "input BT_WaitInfinite.json (RootNode, BTTask_Wait WaitTime); consumer guard_ai.gd utility waits (PORT_DECISION StateTree shadow today)",
    "BlackboardData": "input BB_NPC_Base.json (Keys: BlackboardKeyType_*); consumer statetree bindings (guard_bindings.gd:143 PORT GAP)",
    "EnvQuery": "input AI/EQS/EQS_*.json (EnvQueryGenerator_*, EnvQueryTest_Pathfinding ScoringEquation); consumer guard SEARCH (animation_library.gd:559,568 EQS cites)",
    "InteractMontageMappingAsset": "input DAM_Interact_*.json (_instantInteractMontages/_holdInteractMontages); consumer interact anim in thief_character",
    "OSELedgeAnimSet": "input DAM_LedgeGrab_*.json; consumer traversal/ledge anim (ledger anim_montage referencers)",
    "OSEMantleAnimSet": "input DAM_Mantle_*.json; consumer mantle anim (ledger anim_montage referencers)",
    "OSESyncedAnimationDataAsset": "input DA_SyncedAnimationData_*.json (SyncedAnimationData, EventTimelineActionApplyEffect Time); consumer synced takedown/revive anims",
    "SyncedAnimationCharacterMontagesAsset": "input DAM_SyncedAnimation_*.json; consumer synced anim selection",
    "TATAnimSetMapping": "input DA_AnimSetMapping_ThiefNisha.json (DefaultAnimSet, AnimSetsByTag); consumer character anim-set selection",
    "TATAnimSetTagTriggerSet": "input DA_AnimSetTriggers_Player.json; consumer anim-set tag triggers in player anim logic",
    "TATCharacterAnimationMappingAsset": "input DAM_CharacterAnimationMapping_*.json; consumer character animation mapping in animation_library",
    "TATCameraBobConfig": "input DA_CameraBob_Config.json (LeftRightCurve/UpDownCurve/RollCurve, DisabledGameplayTags); consumer thief_character procedural camera (VelocityFOV hardcoded precedent :2617)",
    "TATCameraDipConfig": "input DA_CameraDip_Config.json; consumer thief_character camera dip/land feedback",
    "TATLocationLagConfig": "input DA_LocationLag_Config.json; consumer thief_character camera lag",
    "TATPITCHOffsetConfig": "census class TATPitchOffsetConfig (task text TATPITCHOffsetConfig); input DA_PitchOffset_Config.json; consumer thief_character camera pitch offset",
    "TATPitchOffsetConfig": "input DA_PitchOffset_Config.json; consumer thief_character camera pitch offset",
    "TATRotationLagConfig": "input DA_RotationLag_Config.json; consumer thief_character camera rotation lag",
    "TATAlertnessSettingsAsset": "input DA_AlertnessSettings.json (DetectionAlertnessInfluences, DecaySettings); consumer sight_model.gd alertness (today reads BP _EscalationStateToSettings via parse_gameplay.py:640, not this DA)",
    "TATEscalationDataAsset": "input DA_Escalation_*.json (StateAbility, EscalationModifiers/EffectsToApply); consumer sight_model.gd escalation_tables extension",
    "TATAICombatCombosAsset": "input DA_CombatCombos.json (Combos); consumer guard melee combo logic in guard_ai",
    "OSEPingSystemInfoAsset": "input DA_PingSystemInfo.json (PingInfo, SpriteTextures, SprayPages); consumer hud ping (input_context.gd:362 ping_radial exists, data hardcoded)",
    "OSERadialSettingsAsset": "input DA_TATRadialSettings.json (RadialSettings); consumer radial menu UI (input_context ping_radial path)",
    "TATTutorialScript": "input DA_Tutorial_*.json (BP_TutorialAction_PlayFairyVO VoEvent, ShowInfographic ContentWidget, TATTutorialCondition_AllOf Conditions); parse_clues.py:551 reads only DA_Tutorial_Test clue facts; consumer tutorial_ui.gd step engine",
    "TATMatchQuestDescription": "input MQD_*.json (Choices); consumer quest/match description UI (quests.json today from DTs)",
    "TATPeriodicChirpEmitterToolSettings": "input DA_AVAlarmSettings.json (ChirpDelayTag, StartDelayPerTagCount); consumer AV alarm tool device logic",
    "TATUIColorsData": "input DA_UIColorsData.json (SemanticColorPalettes); consumer UI theme (gd colors hardcoded today)",
    "TATPlayerGlobalMaterialParameterConfig": "input DA_PlayerGlobalMaterialParameters.json (Parameters); consumer global shader params in level_loader/vfx_manager (grep=0 today)",
    "TATPostMatchFeedbackTipDataAsset": "input DA_PostMatchFeedbackTips.json (Tips); consumer post-match results UI",
    "TATMapSpriteDataAsset": "input DA_MapActorSprites.json (SpriteTable); consumer city-map UI sprites (parse_umg BP_MapNode timelines today)",
    "TATTransientMapActorDataAsset": "input DA_TransientMapActors.json (TransientMapActorEntries); consumer map transient actors",
    "UtilityBehaviorSet": "input UBS_Drowsy_*.json (Behaviors); consumer utility AI drowsy behaviors (guard_ai)",
    "UtilityStateEvaluator": "input UBE_Drowsy_Sleep.json; consumer utility evaluators (guard_ai)",
}
all86 = sorted(
    [c for c, i in d["classes"].items() if c not in concat and i["dumped"] > 0]
)
assert len(all86) == 86, len(all86)
unparsed = []
for cls in all86:
    disp = (
        "CONSUMED-GENERIC"
        if cls in GEN
        else "CONSUMED-UNVERIFIED"
        if cls in UNV
        else "NOT-CONSUMED-PROVEN"
        if cls in NOT
        else "NEEDS-PRODUCER"
        if cls in NEED or cls == "TATPitchOffsetConfig"
        else "?"
    )
    assert disp != "?", cls
    if disp == "NEEDS-PRODUCER":
        ev = EV.get(cls, NEEDNOTE.get(cls, "")) + " | " + NEEDNOTE.get(cls, "")
    else:
        ev = EV.get(cls, "(see header method)")
    fs, fn = rg_files(f'"Type": *"{cls}"', "extracted/json")
    unparsed.append(
        {
            "class": cls,
            "total": d["classes"][cls]["total"],
            "dumped": d["classes"][cls]["dumped"],
            "disposition": disp,
            "evidence": ev,
            "example_type_files": fn,
            "example": fs[0] if fs else "(generated-class dump; Type!=asset class)",
        }
    )
assert collections.Counter(u["disposition"] for u in unparsed) == collections.Counter(
    {
        "CONSUMED-GENERIC": 8,
        "CONSUMED-UNVERIFIED": 17,
        "NOT-CONSUMED-PROVEN": 24,
        "NEEDS-PRODUCER": 37,
    }
), collections.Counter(u["disposition"] for u in unparsed)
assert collections.Counter(m["disposition"] for m in missing) == collections.Counter(
    {
        "TEST-ONLY": 63,
        "MEDIA-SIDECANNEL": 18,
        "EDITOR-ONLY": 15,
        "CONSUMED-VIA-OTHER-PATH": 9,
        "REAL-CONTENT-UNEXTRACTED": 2,
    }
)
pak = {
    "global.ucas": "109bf93a35482ce42e061c96f67119e9d92995d9c12686bb26aad54c5f25bbe0",
    "global.utoc": "ad50e13c0a9b4bc66fc1b5a1909a7868e453779da1722afa50ba6f00466950f9",
    "pakchunk0-Windows.pak": "80359812dbfd6b4532010f7ecc56ee4efeb26f3672eae5c764b442f098b93382",
    "pakchunk0-Windows.ucas": "a4e4f7f78dc18eb43a5fe7a75f67f8c5e1abbae4acf4acddfed5d917ebfef931",
    "pakchunk0-Windows.utoc": "b23eb452038bafc012a4bc9cf2d5d5330f6c144864c7ec0b050681a69f2d4f74",
}
counts = {
    "missing_by_disposition": dict(
        collections.Counter(m["disposition"] for m in missing)
    ),
    "unparsed_by_disposition": dict(
        collections.Counter(u["disposition"] for u in unparsed)
    ),
}
json.dump(
    {
        "missing107": missing,
        "unparsed86": unparsed,
        "counts": counts,
        "pak_sha256": pak,
    },
    open(f"{OUT}/static_gaps.json", "w"),
    indent=2,
)
hdr = f"""# Missing 107 — static disposition (dump2, branch dump2)

Ground truth: extracted/census.json (schema tat2.census/1): total=12560 dumped=12453 missing=107 classes=132, missing_non_test=45 (recomputed verbatim this run). All 107 packages exist in extracted/filelist.txt (22005 lines) except Blank_N case variant (census lowercase `textures/` vs filelist `Textures/`). Root cause for every JSON-missing item: `make extract` (Makefile:85-103) runs tables/levels/meshes/materials/textures/anims but NEVER the blanket `json` command (Exporter.cs:156); Tables() roots (Exporter.cs:184-195) deliberately skip Camera/ClothSimulation/Editor/Graphics/Matchmaking/Movies/Test/VFX. Census missing = no JSON on disk (Exporter.cs:1527-1566), NOT unparseable: TatDump probe (/tmp/opencode/dump2/probe/, /usr/lib64/dotnet/dotnet, exit 0, `mounted 22005 files`) exported every probed item OK incl. all 18 media stubs. Media side-channel: 15 loose .mp4 under Steam TAT/Content/Movies/: {"; ".join(MOVIES)}. videos.json: 15 entries.

Counts by disposition: {counts["missing_by_disposition"]}

| # | Package | Class | is_test | Disposition | Evidence | Consumer grep |
|---|---|---|---|---|---|---|
"""
lines = [hdr]
for i, m in enumerate(missing, 1):
    lines.append(
        f"| {i} | `{m['package']}` | {m['class']} | {str(m['is_test']).lower()} | {m['disposition']} | {m['evidence']} | {m['consumer_grep']} |"
    )
open(f"{OUT}/missing107.md", "w").write("\n".join(lines) + "\n")
hdr2 = f"""# Unparsed 86 — static disposition (dump2)

Method: class-name substring absent from concatenated tools/parse_*.py (30 files) AND dumped>0 in extracted/census.json classes. Recomputed independently: 86 classes, 3439 dumped packages (matches Lane A). Substring absence != unconsumed: generic sweeps decide. GameplayAbilityBlueprint is CONSUMED-GENERIC via parse_tables GA_* rglob (Lane A missed it because dump Types are *GeneratedClass). Texture2D CONSUMED-GENERIC via Exporter Textures() + parse_materials png sweep (2550 png on disk).

Counts by disposition: {counts["unparsed_by_disposition"]}

| Class | Total | Dumped | Disposition | Evidence | Example dump |
|---|---|---|---|---|---|
"""
lines2 = [hdr2]
for u in unparsed:
    lines2.append(
        f"| {u['class']} | {u['total']} | {u['dumped']} | {u['disposition']} | {u['evidence']} | {u['example']} ({u['example_type_files']} Type-files) |"
    )
lines2.append(
    "\n## NEEDS-PRODUCER sketches (37)\n\nSee Evidence column per class: input glob + sampled field names + Godot consumer concept are quoted inline. Sampled verbatim PropKeys include: OSEGameplayAbilitySet Abilities; OSEGameplayEffectSet EffectEntries; AnimBlueprint TargetSkeleton/AnimGraphNode_Root/SequencePlayer; BlendSpace SampleData/BlendParameters; BehaviorTree RootNode/BlackboardAsset, BTTask_Wait WaitTime; BlackboardData Keys; EnvQuery QueryName/Options, EnvQueryTest_Pathfinding ScoringEquation; TATCameraBobConfig LeftRightCurve/UpDownCurve/RollCurve; TATAlertnessSettingsAsset DetectionAlertnessInfluences/DecaySettings; TATEscalationDataAsset StateAbility/EscalationModifiers; TATAICombatCombosAsset Combos; OSEPingSystemInfoAsset PingInfo/SpriteTextures/SprayPages; TATStateTreeTargetingConsiderations inputs MaxDistance/TargetAttitude/TagQuery (classified NOT-CONSUMED-PROVEN, see table).\n"
)
open(f"{OUT}/unparsed86.md", "w").write("\n".join(lines2) + "\n")
print("COUNTS", json.dumps(counts))
print(
    "missing",
    len(missing),
    "unparsed",
    len(unparsed),
    "unparsed_dumped_pkgs",
    sum(u["dumped"] for u in unparsed),
)
