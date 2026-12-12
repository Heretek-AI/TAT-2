extends RefCounted
## Decoder for the authored Niagara component overrides that the level records
## point at (T12-VFX, RE-E-03 / RE-E-04).
##
## A UE5 `NiagaraComponent` serialises its per-instance override set as a raw
## byte buffer plus an inline schema:
##
##     Properties.OverrideParameters = {
##         "UserParameterRedirects": [{Key{Name,TypeDef}, Value{Name,TypeDef}}, ...],
##         "SortedParameterOffsets": [{Name, TypeDef, Offset}, ...],
##         "ParameterData": [byte, byte, ...],
##     }
##
## so the buffer is self-describing: each `SortedParameterOffsets` row gives the
## parameter name, its type and its little-endian offset. Decoding needs no
## cook, no VM and no guesswork - it is a struct read. `bAutoActivate` sits next
## to it on the same component and is the authored activation flag.
##
## The loader only needs the components whose Blueprint is referenced by a
## Niagara placement in the level being loaded, so `prepare()` opens at most a
## few dozen files per map and caches them for the process.

## Little-endian byte size per authored type. Unknown types are skipped and
## counted (never guessed).
const TYPE_SIZES: Dictionary = {
	"Vector4f": 16,
	"Vector4": 16,
	"LinearColor": 16,
	"Color": 16,
	"Quat": 16,
	"Vector": 12,
	"Vector3f": 12,
	"Vector2f": 8,
	"Vector2D": 8,
	"NiagaraFloat": 4,
	"Float": 4,
	"NiagaraInt32": 4,
	"Int32": 4,
	"NiagaraBool": 4,
	"Bool": 4,
}
## Versioned generated overrides (BETA-08). The Blueprint `OverrideParameters`
## needed at runtime are pre-decoded by `tools/parse_niagara_overrides.py` into
## `res://data/generated/vfx/niagara_overrides.json` (schema
## `tat2.niagara_overrides/1`). Normal runs — including exported builds — read
## only this file through `res://data/generated`. Raw `extracted/json` is
## reachable only in explicit development mode (`TAT2_NIAGARA_DEV=1` plus
## `TAT2_EXTRACTED_JSON`), which the export-preset guard rejects, so an export
## with dev mode left on fails closed.
const OVERRIDES_PATH := "res://data/generated/vfx/niagara_overrides.json"
## R1 (#279): every decoded override key the producer can emit, with its
## consumer status. `read-*` keys flow into the billboard path
## (`level_loader._spawn_level_niagara` / `_niagara_param_colour`); `fixture`
## keys are decode cross-checks (probe fixtures, device-layer values) with no
## billboard channel; `ignored-*` keys need a particle simulation the
## single-quad billboard fallback deliberately does not run, each with its
## reason. The `niagara_overrides.json` payload is the other half: the
## producer's `skipped` list names the rows that never became keys at all
## (object / data-interface references), enumerated in SKIPPED_REF_STATUS.
const PARAM_STATUS: Dictionary = {
	"Color1": { "use": "read-tint", "reason": "first tint-chain entry (candle flame base)" },
	"EffectColor": {
		"use": "read-tint",
		"reason": "tint-chain entry (turret / beam effect colour)",
	},
	"ParticleColor": { "use": "read-tint", "reason": "tint-chain entry" },
	"EmberColor": { "use": "read-tint", "reason": "tint-chain entry (candle ember depth)" },
	"PuddleColor": { "use": "read-tint", "reason": "tint-chain entry" },
	"Color2": { "use": "read-tint", "reason": "tint-chain entry (candle deep-red second stop)" },
	"GlintColor": {
		"use": "read-tint",
		"reason": "tint-chain entry (loot glint; placement is event-gated so no active instance changes)",
	},
	"LightningColor": {
		"use": "read-tint",
		"reason": "tint-chain entry (storm flash; weather-preset component, not a level placement asset)",
	},
	"BeamColor": {
		"use": "read-tint",
		"reason": "tint-chain entry (no PARAM_STATUS row before REAP-VFX; chain-only drift fixed)",
	},
	"Tint": {
		"use": "read-tint",
		"reason": "tint-chain entry (no PARAM_STATUS row before REAP-VFX; chain-only drift fixed)",
	},
	"Color": {
		"use": "read-tint",
		"reason": "tint-chain entry (no PARAM_STATUS row before REAP-VFX; chain-only drift fixed)",
	},
	"PrimaryColor": {
		"use": "read-tint",
		"reason": "NE_RespawnRitual primary (extracted/json/Art/Effects/RespawnRitual/NE_RespawnRitual.json [18].Properties.ExposedParameters.ParameterData @0, LinearColor [0.0,25.0,21.784,1.0] — default VALUE present, verified in sibling tree 2026-12-11); appended after the shared chain so existing single-colour systems are unchanged",
	},
	"SecondaryColor": {
		"use": "read-tint",
		"reason": "NE_RespawnRitual secondary (NE_RespawnRitual.json [18].Properties.ExposedParameters.ParameterData @16, LinearColor [0.208,1.736,5.0,1.0] — default VALUE present); read only when no earlier chain key resolves — the two-stop blend itself needs an emitter sim (STILL_UNVERIFIED)",
	},
	"MaxColor": {
		"use": "read-tint",
		"reason": "NS_LootAura per-particle max (extracted/json/Art/Effects/LootAura/NS_LootAura.json [41].Properties.ExposedParameters.ParameterData @0, LinearColor [3.0,1.367,0.0,1.0] — default VALUE present, verified in sibling tree 2026-12-11); tint endpoint — the Min/Max random band needs a particle LUT, so only the single-quad tint is honoured",
	},
	"MinColor": {
		"use": "read-tint",
		"reason": "NS_LootAura per-particle min (NS_LootAura.json [41].Properties.ExposedParameters.ParameterData @28, LinearColor [2.0,1.567,1.064,1.0] — default VALUE present); read only when MaxColor is absent — the band itself needs a particle LUT (STILL_UNVERIFIED)",
	},
	"Scale": {
		"use": "read-size",
		"reason": "UE-centimetre user pair; absolute per-instance billboard size with the placement scale",
	},
	"SpriteScaleMultiply": {
		"use": "read-size",
		"reason": "dimensionless multiplier on the billboard size",
	},
	"SpriteSize": {
		"use": "read-size",
		"reason": "STILL_UNVERIFIED: single float read as UE centimetres like Scale (fairy fleet 40 -> 0.40 m); absolute size when Scale is absent",
	},
	"TimeOffset": {
		"use": "read-note",
		"reason": "decoded and logged; uniform 1.0 across the placed candle fleet and the single-quad billboard has no per-instance phase channel beyond its id hash, so no visual delta (NS_MagicMarker_Footstep default 0.0 likewise dropped here — enumerated, not applied)",
	},
	"Alpha": {
		"use": "fixture",
		"reason": "light-beam probe fixture cross-check; the beam card path owns beam alpha, not the billboard",
	},
	"BeamLength": {
		"use": "fixture",
		"reason": "light-beam probe fixture cross-check; span comes from devices_runtime BeamLength, not the billboard",
	},
	"BoxSize": {
		"use": "fixture",
		"reason": "light-beam probe fixture cross-check; no billboard channel",
	},
	"SpawnRate": {
		"use": "ignored-emitter",
		"reason": "emission count needs a particle simulation; the fallback draws one quad per placement, not per particle",
	},
	"ParticlesCount": {
		"use": "ignored-emitter",
		"reason": "emission count needs a particle simulation; one quad per placement",
	},
	"SplashSpawnRate": {
		"use": "ignored-emitter",
		"reason": "emission count needs a particle simulation; one quad per placement",
	},
	"ShardSpawnRate": {
		"use": "ignored-emitter",
		"reason": "emission count needs a particle simulation; one quad per placement",
	},
	"CPU_RainSpawnRate": {
		"use": "ignored-emitter",
		"reason": "emission count needs a particle simulation; one quad per placement",
	},
	"GPU_RainSpawnRateMultiplier": {
		"use": "ignored-emitter",
		"reason": "emission multiplier needs a particle simulation; one quad per placement",
	},
	"Drag": {
		"use": "ignored-motion",
		"reason": "velocity integration needs a CPU particle sim; static billboard has no velocity state",
	},
	"MinVelocity": {
		"use": "ignored-motion",
		"reason": "velocity range needs a CPU particle sim; static billboard has no velocity state",
	},
	"MaxVelocity": {
		"use": "ignored-motion",
		"reason": "velocity range needs a CPU particle sim; static billboard has no velocity state",
	},
	"VelocitySpeedScale": {
		"use": "ignored-motion",
		"reason": "velocity scale needs a CPU particle sim; static billboard has no velocity state",
	},
	"HoverHeight": {
		"use": "ignored-motion",
		"reason": "hover bob needs per-instance motion; static billboard sits at the authored placement",
	},
	"HoverRadius": {
		"use": "ignored-motion",
		"reason": "hover orbit needs per-instance motion; static billboard sits at the authored placement",
	},
	"HoverScale": {
		"use": "ignored-motion",
		"reason": "hover scale needs per-instance motion; static billboard sits at the authored placement",
	},
	"HoverSpeed": {
		"use": "ignored-motion",
		"reason": "hover rate needs per-instance motion; static billboard sits at the authored placement",
	},
	"SplashOffset": {
		"use": "ignored-motion",
		"reason": "splash displacement needs a particle simulation; static billboard has no velocity state",
	},
	"TrailLength": {
		"use": "ignored-motion",
		"reason": "trail ribbon needs a trail sim; the fallback is a single quad, not a ribbon",
	},
	"Duration": {
		"use": "ignored-timing",
		"reason": "emitter timeline needs an emitter sim; the fallback is always on when its placement is active",
	},
	"LoopDuration": {
		"use": "ignored-timing",
		"reason": "emitter timeline needs an emitter sim; the fallback is always on when its placement is active",
	},
	"LoopDurationRandomRange": {
		"use": "ignored-timing",
		"reason": "emitter timeline needs an emitter sim; the fallback is always on when its placement is active",
	},
	"GlintDuration": {
		"use": "ignored-timing",
		"reason": "emitter timeline needs an emitter sim; the fallback is always on when its placement is active",
	},
	"CustomTime": {
		"use": "ignored-timing",
		"reason": "custom clock needs an emitter sim; the billboard pulses on the shared shader clock",
	},
	"UseCustomTime": {
		"use": "ignored-timing",
		"reason": "custom-clock switch needs an emitter sim; the billboard pulses on the shared shader clock",
	},
	"PlayAnimation": {
		"use": "ignored-timing",
		"reason": "animation gate needs an emitter sim; the fallback is always on when its placement is active",
	},
	"Closing": {
		"use": "ignored-timing",
		"reason": "open/close envelope needs an emitter sim; the fallback is always on when its placement is active",
	},
	"Lightning_Delay": {
		"use": "ignored-timing",
		"reason": "strike scheduler needs an emitter sim; weather-preset component, not a level placement asset",
	},
	"Lightning_Enabled": {
		"use": "ignored-timing",
		"reason": "strike gate needs an emitter sim; weather-preset component, not a level placement asset",
	},
	"RainParticlesCloseBrightnessMax": {
		"use": "ignored-band",
		"reason": "per-particle brightness band needs a particle LUT; the single quad carries the material tint",
	},
	"RainParticlesCloseBrightnessMin": {
		"use": "ignored-band",
		"reason": "per-particle brightness band needs a particle LUT; the single quad carries the material tint",
	},
	"RainParticlesFarBrightnessMax": {
		"use": "ignored-band",
		"reason": "per-particle brightness band needs a particle LUT; the single quad carries the material tint",
	},
	"RainParticlesFarBrightnessMin": {
		"use": "ignored-band",
		"reason": "per-particle brightness band needs a particle LUT; the single quad carries the material tint",
	},
	"RainParticlesSizeMax": {
		"use": "ignored-band",
		"reason": "per-particle size band needs a particle LUT; the single quad carries the placement scale",
	},
	"RainParticlesSizeMin": {
		"use": "ignored-band",
		"reason": "per-particle size band needs a particle LUT; the single quad carries the placement scale",
	},
	"RainParticlesSizeRatio": {
		"use": "ignored-band",
		"reason": "per-particle size band needs a particle LUT; the single quad carries the placement scale",
	},
	"RandomHue": {
		"use": "ignored-seed",
		"reason": "per-particle hue variation needs a particle random stream; the fleet tint is the authored base colour",
	},
	# REAP-VFX §f.2/§f.3: authored params sampled in §a that previously dropped
	# silently (no row at all). Enumerated here so the drop is counted, never faked.
	"ParticleScale": {
		"use": "ignored-emitter",
		"reason": "NS_SmokeBomb/NS_KnockoutGas (extracted/json, NiagaraFloat default 1.0); per-particle scale needs an emitter sim — the dynamic plume layers are port inventions and do not read it (APPROX: identity default, so wiring it to the plume would be a no-op; left enumerated)",
	},
	"VelocityScale": {
		"use": "ignored-motion",
		"reason": "NS_SmokeBomb/NS_KnockoutGas (Vector3f default [1,1,1]); velocity band needs an emitter sim; the plume velocity layers are port inventions (APPROX: identity default — wiring would be a no-op; left enumerated)",
	},
	"MaxGravity": {
		"use": "ignored-motion",
		"reason": "NS_LootAura (Vector3f [0,0,5]); gravity band needs a particle sim; static billboard has no velocity state",
	},
	"MinGravity": {
		"use": "ignored-motion",
		"reason": "NS_LootAura (Vector3f [0,0,1]); gravity band needs a particle sim; static billboard has no velocity state",
	},
	"ScaleSpriteSize": {
		"use": "ignored-band",
		"reason": "NS_LootAura (NiagaraFloat default 1.0); per-particle sprite-size scale needs a particle LUT; the single quad carries the placement scale (read-size would need a loader change — STILL_UNVERIFIED as centimetres)",
	},
	"PuddleHealth": {
		"use": "ignored-band",
		"reason": "NS_GooSplash_Explosion (NiagaraFloat); health value, not PuddleColor — misnomer risk noted in reap-vfx-re.md §a.3; no billboard channel",
	},
	"FootStep_Lifetime": {
		"use": "ignored-timing",
		"reason": "NS_MagicMarker_Footstep (extracted/json/Art/Effects/Thiefvision_Footprints/NS_MagicMarker_Footstep.json [18].Properties.ExposedParameters.ParameterData @28 bytes [0,0,160,65] = 20.0 — default VALUE present); the dynamic decal threads it as spawn_footprint_decal's footstep_lifetime arg under STILL_UNVERIFIED-seconds (compiled Steps graph unread); no billboard channel",
	},
	"FootStep_Color": {
		"use": "read-tint",
		"reason": "NS_MagicMarker_Footstep ([18].Properties.ExposedParameters.ParameterData @12, LinearColor [0.300,0.128,0.070,1.0] — default VALUE present); appended last in the chain so placed footstep tint is honoured when present — the dynamic decal albedo is now this authored value (vfx_manager §f.1 wire; mask texture supplies per-texel alpha)",
	},
	"Fade": {
		"use": "ignored-timing",
		"reason": "NS_MagicMarker_Footstep ([18].Properties.ExposedParameters.ParameterData @4 bytes [202,27,14,90] decode to 1.0e16 garbage — verified in sibling tree 2026-12-11; treated UNKNOWN, never honoured as a value and never wired)",
	},
	"Fade Duration": {
		"use": "ignored-timing",
		"reason": "NS_MagicMarker_Footstep ([18].Properties.ExposedParameters.ParameterData @8 bytes [0,0,0,0] = 0.0 — default VALUE present); threaded as the decal's fade_duration arg (0.0 = no fade ramp in the port); envelope semantics STILL_UNVERIFIED (compiled graph unread)",
	},
	"ColorMultiplier": {
		"use": "ignored-band",
		"reason": "NS_MagicMarker_Footstep (NiagaraFloat default 1.0); tint multiplier has no billboard channel beyond the single tint — enumerated, not applied",
	},
	"HasMajorLoot": {
		"use": "ignored-band",
		"reason": "NS_MagicMarker_Footstep (NiagaraBool); loot-state gate needs gameplay context; no billboard channel",
	},
	"IsLeft": {
		"use": "ignored-band",
		"reason": "NS_MagicMarker_Footstep (NiagaraBool); honoured by the dynamic decal spawner (lateral/mirror in vfx_manager), not by the placed billboard path",
	},
	"X_Bounds": {
		"use": "ignored-band",
		"reason": "NE_RespawnRitual (NiagaraFloat default 0.0); spawn bounds need an emitter sim; no billboard channel",
	},
	"Y_Bounds": {
		"use": "ignored-band",
		"reason": "NE_RespawnRitual (NiagaraFloat default 0.0); spawn bounds need an emitter sim; no billboard channel",
	},
	"AlphaMultiply": {
		"use": "ignored-band",
		"reason": "NS_Firefly_Target (extracted/json/Gameplay/Tools/PrimaryTools/Firefly/NS_Firefly_Target.json); global alpha multiplier has no billboard channel — enumerated, not applied (STILL_UNVERIFIED as a multiplier)",
	},
	"FadeLength": {
		"use": "ignored-timing",
		"reason": "NS_Firefly_Target (NiagaraFloat); distance fade needs an emitter sim; billboard is always on when its placement is active",
	},
	"DistanceOffset": {
		"use": "ignored-motion",
		"reason": "NS_Firefly_Target; spawn offset needs a particle sim; static billboard sits at the authored placement",
	},
	"MaxDistance": {
		"use": "ignored-motion",
		"reason": "NS_Firefly_Target; travel band needs a particle sim; static billboard has no velocity state",
	},
	"MinDistance": {
		"use": "ignored-motion",
		"reason": "NS_Firefly_Target; travel band needs a particle sim; static billboard has no velocity state",
	},
	"SmallParticleRadius": {
		"use": "ignored-band",
		"reason": "NS_Firefly_Target (NiagaraFloat); per-particle radius needs a particle LUT; the single quad carries the placement scale",
	},
	"SmallParticleSpawnRate": {
		"use": "ignored-emitter",
		"reason": "NS_Firefly_Target; emission count needs a particle simulation; one quad per placement",
	},
}
## R1 (#279): rows the producer skips before they ever become keys, by
## typedef. Reasons mirror `tools/parse_niagara_overrides.py`
## SKIPPED_TYPE_REASONS verbatim; both tables must stay in sync.
const SKIPPED_REF_STATUS: Dictionary = {
	"NiagaraDataInterfaceStaticMesh": "mesh-emitter reference: needs the authored mesh asset, not a ParameterData scalar",
	"NiagaraDataInterfaceSkeletalMesh": "skeletal-mesh reference: needs the authored skeleton, not a ParameterData scalar",
	"NiagaraDataInterfaceArrayPosition": "position-array reference: needs sim-time particle data, not a ParameterData scalar",
	"NiagaraDataInterfaceArrayFloat3": "float3-array reference: needs sim-time particle data, not a ParameterData scalar",
	"NiagaraDataInterfaceSpline": "spline reference: needs the authored spline object, not a ParameterData scalar",
	"NiagaraDataInterfaceColorCurve": "color-curve interface: needs the curve LUT, not a ParameterData scalar",
	"NiagaraDataInterfaceTexture": "texture-interface reference: needs the authored texture object, not a ParameterData scalar",
	"Texture": "texture-object reference: needs the authored texture object, not a ParameterData scalar",
	"Object": "object reference (sim component / spline object): needs actor context, not a ParameterData scalar",
}
## Read-status key set the billboard tint path consumes, in PORT priority
## order. Mirrors `level_loader._niagara_param_colour`; kept here so the status
## table and the consumer cannot drift apart without the R1 test noticing.
## STILL_UNVERIFIED: shipped order is per-system registration order (r2wave
## 166 B param-appenders, docs/loop/cycle5/r2wave/agent_035.md:65); this single
## global 11-key priority is a port invention and must not be described as
## authored order. REAP-VFX appended the §a-sampled colour endpoints
## (Primary/SecondaryColor, Max/MinColor, FootStep_Color) AFTER the shared
## prefix so existing single-colour systems resolve identically.
const TINT_CHAIN: Array[String] = ["Color1", "EffectColor", "ParticleColor", "EmberColor", "PuddleColor", "Color2", "GlintColor", "LightningColor", "BeamColor", "Tint", "Color", "PrimaryColor", "SecondaryColor", "MaxColor", "MinColor", "FootStep_Color"]
const OVERRIDES_SCHEMA := "tat2.niagara_overrides/1"
const DEV_MODE_ENV := "TAT2_NIAGARA_DEV"
const DEV_JSON_ENV := "TAT2_EXTRACTED_JSON"
## Systems whose placed components carry an explicit `bAutoActivate = False`
## somewhere in the extraction, i.e. the build turns them on from Blueprint when
## a device changes state (turret destroyed, door broken, eye alerted, goo pipe
## opened). Verified against all 12,541 extracted JSON files by
## `probe_niagara.gd --verify-activation` (30 systems, 30 negatives, 2 positives).
## A placement whose own component states a flag always wins over this table.
const EVENT_GATED_SYSTEMS: Array[String] = [
	"ne_respawnritual",
	"ns_candelabras_flame_out",
	"ns_chestbreakdust",
	"ns_disguisedcoopplayer",
	"ns_doorbreakdust",
	"ns_escapepoint",
	"ns_featherfall",
	"ns_goopipe_enabled",
	"ns_gootrails",
	"ns_knockoutgas",
	"ns_lootattract_shine",
	"ns_lootaura",
	"ns_lootglint",
	"ns_magicmarker_footstep",
	"ns_noisealarm_targeteffect",
	"ns_pickpocket_spawn",
	"ns_powersupplywall_brokenstate",
	"ns_powersupply_electrify",
	"ns_securityeye_alerted",
	"ns_securityeye_spotted",
	"ns_securityturret_desactivated",
	"ns_securityturret_destruction",
	"ns_stamina_bomb",
	"ns_throwpath",
	"ns_tutorialfairy_spawn",
	"ns_wardzone_shards",
	"ns_watersinking_center",
	"ns_watersinking_left",
	"ns_watersinking_right",
	"ns_wirespline_electrify_idle",
]

static var _root: String = ""
static var _root_probed: bool = false
static var _files: Dictionary = {}
static var _file_stats: Dictionary = {}
static var _overrides: Dictionary = {}
static var _overrides_loaded: bool = false
static var _overrides_ok: bool = false
## REAP-VFX §f.9: resolve() placements with several same-asset comps and no
## actor match (legacy first-params-wins). Counted, never silent.
static var _multi_comp_collisions: int = 0


## True only in explicit development mode. Raw extraction is never probed
## otherwise, so production and exported builds cannot reach outside
## `res://data/generated`.
## Port-only: port decoder for authored NiagaraComponent override byte buffers; no shipped Script
## counterpart
static func is_dev_mode() -> bool:
	return OS.get_environment(DEV_MODE_ENV) == "1"


## Normalised asset key: case- and underscore-insensitive, because the catalogue
## records `NS_Fireplace` for the file `NS_FirePlace` (RE-E-01).
## Port-only: port decoder for authored NiagaraComponent override byte buffers; no shipped Script
## counterpart
static func asset_key(path: String) -> String:
	return path.get_file().to_lower().replace("_", "")


## The raw-extraction directory, or "" when unavailable. Dev-only: returns the
## `TAT2_EXTRACTED_JSON` override only when `TAT2_NIAGARA_DEV=1` is set and the
## directory exists. There is no implicit `res://assets/ue/Raw` or
## raw-tree probe; see BETA-08.
## Port-only: port decoder for authored NiagaraComponent override byte buffers; no shipped Script
## counterpart
static func extraction_json_root() -> String:
	if _root_probed:
		return _root
	_root_probed = true
	if not is_dev_mode():
		return _root
	var env: String = OS.get_environment(DEV_JSON_ENV)
	if env != "":
		var dir2: DirAccess = DirAccess.open(env)
		if dir2 != null:
			_root = env
	return _root


## Load the versioned generated overrides once per process. Returns the
## `files` map (rel -> Array of comps with materialized Godot-typed params).
## Unknown type tags are skipped, never guessed.
## Port-only: _load_overrides() port data-load glue; authored data read via Godot resources/JSON
static func _load_overrides() -> Dictionary:
	if _overrides_loaded:
		return _overrides
	_overrides_loaded = true
	if not FileAccess.file_exists(OVERRIDES_PATH):
		return _overrides
	var text: String = FileAccess.get_file_as_string(OVERRIDES_PATH)
	if text == "":
		return _overrides
	var doc: Variant = JSON.parse_string(text)
	if not (doc is Dictionary):
		push_warning("[niagara_params] overrides %s is not a JSON object" % OVERRIDES_PATH)
		return _overrides
	var d: Dictionary = doc as Dictionary
	if str(d.get("schema", "")) != OVERRIDES_SCHEMA:
		push_warning(
			(
				"[niagara_params] overrides schema %s != %s"
				% [str(d.get("schema", "")), OVERRIDES_SCHEMA]
			)
		)
		return _overrides
	var files_v: Variant = d.get("files", {})
	if not (files_v is Dictionary):
		return _overrides
	var out: Dictionary = {}
	for rel_v: Variant in (files_v as Dictionary).keys():
		var rel: String = str(rel_v)
		var raw_comps_v: Variant = (files_v as Dictionary)[rel_v]
		if not (raw_comps_v is Array):
			continue
		var comps: Array = []
		for c_v: Variant in raw_comps_v as Array:
			if not (c_v is Dictionary):
				continue
			var c: Dictionary = c_v as Dictionary
			var params_v: Variant = c.get("params", {})
			var params: Dictionary = {}
			if params_v is Dictionary:
				for k_v: Variant in (params_v as Dictionary).keys():
					var mv: Variant = _materialize_value((params_v as Dictionary)[k_v])
					if mv != null:
						params[str(k_v)] = mv
			(
				comps
				.append(
					{
						"actor": str(c.get("actor", "")),
						"asset": str(c.get("asset", "")),
						"auto": c.get("auto") if (c.get("auto") is bool) else null,
						"params": params,
					}
				)
			)
		out[rel] = comps
	_overrides = out
	_overrides_ok = true
	return _overrides


## Convert one JSON-encoded override value back to its Godot type. Returns
## null for an unrecognized encoding (the caller skips it).
## Port-only: _materialize_value() port material-path helper; no shipped counterpart verified
static func _materialize_value(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v as Dictionary
		var t: String = str(d.get("__type", ""))
		if t == "Color":
			return Color(
				float(d.get("r", 0.0)),
				float(d.get("g", 0.0)),
				float(d.get("b", 0.0)),
				float(d.get("a", 1.0))
			)
		if t == "Vector3":
			return Vector3(float(d.get("x", 0.0)), float(d.get("y", 0.0)), float(d.get("z", 0.0)))
		if t == "Vector2":
			return Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
		if t == "Array4":
			var vals_v: Variant = d.get("values", [])
			var arr: Array = []
			if vals_v is Array:
				for x_v: Variant in vals_v as Array:
					arr.append(float(x_v))
			return arr
		return null
	return v


## True when [param name] is in the authored event-gated set. Compared on the
## plain lower-case file name, because the table is written the way the assets
## are named (`NS_DoorBreakDust`) while [method asset_key] strips underscores.
## Port-only: port decoder for authored NiagaraComponent override byte buffers; no shipped Script
## counterpart
static func is_event_gated(name: String) -> bool:
	return EVENT_GATED_SYSTEMS.has(name.get_file().to_lower())


## Load every Blueprint referenced by [param sources] from the versioned
## generated overrides, falling back to raw extraction only in explicit dev
## mode. Returns a handle for [method resolve]:
##     {"root": String, "files": {rel: [comp, ...]}, "stats": {...}}
## where a comp is {"actor", "asset", "auto", "params"}. `root` names the
## generated artifact, or the dev raw root with a " (dev)" suffix when dev
## raw reads were used.
## Port-only: port decoder for authored NiagaraComponent override byte buffers; no shipped Script
## counterpart
static func prepare(sources: Array) -> Dictionary:
	var overrides: Dictionary = _load_overrides()
	var dev_root: String = extraction_json_root()
	var root_label: String = OVERRIDES_PATH
	if dev_root != "":
		root_label = dev_root + " (dev)"
	var handle: Dictionary = { "root": root_label, "files": {}, "stats": {} }
	var files: Dictionary = {}
	var missing: int = 0
	var from_generated: int = 0
	var from_dev: int = 0
	for s: Variant in sources:
		var rel: String = str(s)
		if rel == "" or files.has(rel):
			continue
		if overrides.has(rel):
			files[rel] = overrides[rel]
			from_generated += 1
			continue
		if dev_root != "":
			var comps: Array = _load_file(dev_root.path_join(rel))
			if comps.is_empty() and not FileAccess.file_exists(dev_root.path_join(rel)):
				missing += 1
				continue
			files[rel] = comps
			from_dev += 1
			continue
		missing += 1
	handle["files"] = files
	var st: Dictionary = {
		"root": handle["root"],
		"files_requested": sources.size(),
		"files_loaded": files.size(),
		"files_missing": missing,
		"from_generated": from_generated,
		"from_dev": from_dev,
	}
	handle["stats"] = st
	return handle


## Resolve one placement record to its authored activation flag and parameters.
## Returns {"matched", "auto", "params", "actor_matched", "multi_comp_collision?"}.
## `matched` is false when the placement's Blueprint has no own component for the
## asset (inherited components on a parent BP are not chased: see the report).
## Per-actor preference (§f.9): rec.source_actor / the `::actor` suffix of
## rec.source selects that actor's own component params when the payload
## carries them; otherwise legacy first-params-wins with a counted collision.
## Port-only: port decoder for authored NiagaraComponent override byte buffers; no shipped Script
## counterpart
static func resolve(handle: Dictionary, rec: Dictionary) -> Dictionary:
	var out: Dictionary = { "matched": false, "auto": null, "params": {} }
	var files: Dictionary = handle.get("files", {}) as Dictionary
	if files.is_empty():
		return out
	var src: String = str(rec.get("source", ""))
	var sep: int = src.find("::")
	var file: String = src.substr(0, sep) if sep >= 0 else src
	if file == "" or not files.has(file):
		return out
	var want: String = asset_key(str(rec.get("asset", "")))
	# REAP-VFX §f.9: prefer the component whose export Name is this placement's
	# authored actor (rec.source_actor, e.g. BP_CandelabraFloorA_C_2 — the same
	# identity the tatlevel producer emits). The generated payload carries
	# `actor` per comp; only when no actor match exists do we fall back to the
	# legacy first-params-wins, and that collision is counted instead of silent.
	var want_actor: String = str(rec.get("source_actor", ""))
	var src_actor: String = ""
	var sep2: int = src.find("::")
	if sep2 >= 0:
		src_actor = src.substr(sep2 + 2)
	if want_actor == "" and src_actor != "":
		want_actor = src_actor
	var chosen: Dictionary = {}
	var first_params: Dictionary = {}
	var auto: Variant = null
	var asset_matches: int = 0
	var actor_matches: int = 0
	for c_v: Variant in files[file] as Array:
		var c: Dictionary = c_v as Dictionary
		if asset_key(str(c.get("asset", ""))) != want:
			continue
		out["matched"] = true
		asset_matches += 1
		if c.get("auto") is bool:
			if not bool(c["auto"]):
				auto = false
			elif auto == null:
				auto = true
		var p: Dictionary = c.get("params", {}) as Dictionary
		if first_params.is_empty() and not p.is_empty():
			first_params = p
		if want_actor != "" and str(c.get("actor", "")) == want_actor:
			actor_matches += 1
			if chosen.is_empty() and not p.is_empty():
				chosen = p
	if not chosen.is_empty():
		out["params"] = chosen
		out["actor_matched"] = true
	else:
		out["params"] = first_params
		out["actor_matched"] = false
	if asset_matches > 1 and not bool(out.get("actor_matched", false)):
		out["multi_comp_collision"] = true
		_multi_comp_collisions += 1
	return out


## Decode `Properties.OverrideParameters` of one NiagaraComponent export.
## Returns {param_name: Color|Vector3|Vector2|float|int|bool}.
## Port-only: port decoder for authored NiagaraComponent override byte buffers; no shipped Script
## counterpart
static func decode_override(props: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var ov_v: Variant = props.get("OverrideParameters", null)
	if not (ov_v is Dictionary):
		return out
	var ov: Dictionary = ov_v as Dictionary
	var schema_v: Variant = ov.get("SortedParameterOffsets", null)
	var data_v: Variant = ov.get("ParameterData", null)
	if not (schema_v is Array) or not (data_v is Array):
		return out
	var schema: Array = schema_v as Array
	var data: Array = data_v as Array
	if schema.is_empty() or data.is_empty():
		return out
	for row_v: Variant in schema:
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v as Dictionary
		var name: String = str(row.get("Name", "")).replace("User.", "")
		var off: int = int(row.get("Offset", 0))
		var tn: String = _type_name(row.get("TypeDef", {}))
		var size: int = int(TYPE_SIZES.get(tn, 0))
		if name == "" or size <= 0 or off < 0 or off + size > data.size():
			continue
		var raw: PackedByteArray = PackedByteArray()
		raw.resize(size)
		for i: int in range(size):
			raw[i] = int(data[off + i]) & 0xff
		var v: Variant = _decode_value(name, tn, raw)
		if v != null:
			out[name] = v
	return out


## Steam: r2wave agent_035.md:65 (166 B param-appenders: (name, type-word,
## offset, size) descriptors) — shipped typing is by typedef word: LinearColor
## / Color decode as a colour; Vector4f / Vector4 decode as a colour ONLY
## when the name heuristic says so (fallback-only, reap-vfx-re.md §b.2).
## Quat never decodes as a colour.
## Port-only: _decode_value() port Niagara-override decode glue; cooked values read, d
static func _decode_value(name: String, tn: String, raw: PackedByteArray) -> Variant:
	match tn:
		"LinearColor", "Color":
			var cc := _floats(raw, 4)
			return Color(cc[0], cc[1], cc[2], cc[3])
		"Vector4f", "Vector4":
			var c := _floats(raw, 4)
			if _is_colour_name(name):
				return Color(c[0], c[1], c[2], c[3])
			return c
		"Quat":
			return _floats(raw, 4)
		"Vector", "Vector3f":
			var v3 := _floats(raw, 3)
			return Vector3(v3[0], v3[1], v3[2])
		"Vector2f", "Vector2D":
			var v2 := _floats(raw, 2)
			return Vector2(v2[0], v2[1])
		"NiagaraFloat", "Float":
			return _floats(raw, 1)[0]
		"NiagaraInt32", "Int32":
			return raw.decode_s32(0)
		"NiagaraBool", "Bool":
			return raw.decode_s32(0) != 0
	return null


## Port-only: _floats() port numeric/text coercion glue; no shipped counterpart
static func _floats(raw: PackedByteArray, n: int) -> Array:
	var out: Array = []
	for i: int in range(n):
		out.append(raw.decode_float(i * 4))
	return out


## Fallback-only name heuristic for untyped Vector4f/Vector4 rows (LinearColor
## / Color rows never reach it). Can mislabel; the skipped payload row
## ColorCurve.Color (NiagaraDataInterfaceColorCurve) is the standing example.
## Port-only: _is_colour_name() port accessor/predicate glue; no shipped counterpart
static func _is_colour_name(name: String) -> bool:
	var n: String = name.to_lower()
	return n.contains("color") or n.contains("colour") or n.contains("tint")


## Port-only: _type_name() port Niagara-override decode glue; cooked values read, deco
static func _type_name(td_v: Variant) -> String:
	if not (td_v is Dictionary):
		return ""
	var td: Dictionary = td_v as Dictionary
	var cse_v: Variant = td.get("ClassStructOrEnum", null)
	if not (cse_v is Dictionary):
		return ""
	var object_name: String = str((cse_v as Dictionary).get("ObjectName", ""))
	var a: int = object_name.find("'")
	var b: int = object_name.rfind("'")
	if a >= 0 and b > a:
		return object_name.substr(a + 1, b - a - 1)
	return ""


## Parse one Blueprint JSON and return its NiagaraComponent exports. Cached.
## Port-only: _load_file() port data-load glue; authored data read via Godot resources/JSON
static func _load_file(abs_path: String) -> Array:
	if _files.has(abs_path):
		return _files[abs_path] as Array
	var out: Array = []
	var text: String = FileAccess.get_file_as_string(abs_path)
	if text != "":
		var doc: Variant = JSON.parse_string(text)
		if doc is Array:
			for e_v: Variant in doc as Array:
				if not (e_v is Dictionary):
					continue
				var e: Dictionary = e_v as Dictionary
				if str(e.get("Type", "")) != "NiagaraComponent":
					continue
				var props_v: Variant = e.get("Properties", null)
				if not (props_v is Dictionary):
					continue
				var props: Dictionary = props_v as Dictionary
				var asset: String = ""
				var asset_v: Variant = props.get("Asset", null)
				if asset_v is Dictionary:
					asset = str((asset_v as Dictionary).get("ObjectPath", ""))
					var dot: int = asset.rfind(".")
					if dot > 0:
						asset = asset.substr(0, dot)
				var auto_v: Variant = props.get("bAutoActivate", null)
				var params: Dictionary = decode_override(props)
				if asset == "" and auto_v == null and params.is_empty():
					continue
				(
					out
					.append(
						{
							"actor": str(e.get("Name", "")),
							"asset": asset,
							"auto": auto_v if auto_v is bool else null,
							"params": params,
						}
					)
				)
	_files[abs_path] = out
	return out


## Process cache stats (files parsed, components decoded) for the probe.
## `files`/`components`/`decoded` are combined totals across the raw
## development cache and the versioned generated overrides (the production
## path is generated-dominant, so raw-only counts underreport); the
## `raw_*`/`generated_*` pairs keep each source available separately.
## Port-only: port decoder for authored NiagaraComponent override byte buffers; no shipped Script
## counterpart
static func cache_stats() -> Dictionary:
	var comps: int = 0
	var decoded: int = 0
	for k: String in _files.keys():
		for c_v: Variant in _files[k] as Array:
			comps += 1
			if not ((c_v as Dictionary).get("params", {}) as Dictionary).is_empty():
				decoded += 1
	var gen_files: int = 0
	var gen_comps: int = 0
	var gen_decoded: int = 0
	for k: String in _overrides.keys():
		gen_files += 1
		for c_v: Variant in _overrides[k] as Array:
			gen_comps += 1
			if not ((c_v as Dictionary).get("params", {}) as Dictionary).is_empty():
				gen_decoded += 1
	return {
		"files": _files.size() + gen_files,
		"components": comps + gen_comps,
		"decoded": decoded + gen_decoded,
		"raw_files": _files.size(),
		"raw_components": comps,
		"raw_decoded": decoded,
		"generated_files": gen_files,
		"generated_components": gen_comps,
		"generated_decoded": gen_decoded,
		"multi_comp_collisions": _multi_comp_collisions,
	}
