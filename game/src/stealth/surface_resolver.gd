extends RefCounted
## W7H geometric surface resolver: which authored physical surface is under the
## player's feet?
##
## The port used to answer that with a map rule (`_audio_surface()`: contract 1
## = wood, everything else = stone), so 20 of the 22 authored
## `DA_LoudnessModifiers` rows were unreachable: carpet, grass, dirt and foliage
## never silenced a footstep, glass/stone/metal never amplified one. This module
## replaces the rule with a downward ray onto the authored collider and a
## deterministic name -> surface classification.
##
## Resolution order (first hit wins, never a guess):
##   1. explicit designer/author override on the collider node or on the
##      CollisionShape3D that owns the hit shape
##      (`surface` / `surface_type` / `ue_surface`; `surface_type` is the name
##      the E2E helpers already use);
##   2. the hit shape's owning CollisionShape3D `ue_mesh` meta, which the level
##      loader stamps with the authored UE mesh path
##      (`_add_collider(..., label)` and `_get_mesh_and_shape`);
##   3. the collider node's own `ue_mesh` / `merged_ue_meshes` /
##      `override_materials` metas plus the surface materials of a
##      MeshInstance3D visual it carries (props, doors, merged cells);
##   4. `SURFACE_FALLBACK` ("stone", the authored 1.5 multiplier).
##
## 06-59 correction: the authored physical materials WERE extracted — 26
## `MaterialLibrary/Surface/Physics/*.json` assets (incl. the base) each carry
## an `EPhysicalSurface::SurfaceTypeN`. What is missing is the producer join
## (UE mesh -> physmat -> SurfaceType -> DA_LoudnessModifiers row); until that
## join exists the mesh/material NAME is the best honest evidence available
## and these name rules are the documented fallback. The DA keys are physmat
## asset paths, so once the physmat is known the row lookup needs no SurfaceType
## at all. An unrecognised name resolves to stone with known=false (counted,
## never a silent 1.0) — see `surface_detail_for_hit` / `resolve_ray`.
##
## The AudioManager variation pools only know seven tokens, so `audio_token()`
## maps the 22 authored names onto them. Both the loudness multiplier and the
## audio pool therefore come from one ray and one decision.

## Authored DA_LoudnessModifiers surface names (22 rows) keyed by the
## lower-case, punctuation-free form used for matching.
const CANONICAL: Dictionary = {
	"carpet": "Carpet",
	"brokenglass": "BrokenGlass",
	"electricalwire": "ElectricalWire",
	"foliage": "Foliage",
	"glass": "Glass",
	"glasshorizontal": "GlassHorizontal",
	"ivy": "Ivy",
	"grass": "Grass",
	"metalpipe": "MetalPipe",
	"metalsheet": "MetalSheet",
	"metalthick": "MetalThick",
	"metalvehicle": "MetalVehicle",
	"puddle": "Puddle",
	"woodfloor": "WoodFloor",
	"woodobject": "WoodObject",
	"metalgrate": "MetalGrate",
	"stone": "Stone",
	"lattice": "Lattice",
	"woodbeam": "WoodBeam",
	"dirt": "Dirt",
	"groundwet": "GroundWet",
	"tile": "Tile",
}
## The seven AudioManager footstep tokens -> the authored row they stand for
## (mirrors GameData.get_surface_loudness / HearingData.SURFACE_TOKEN_ALIASES,
## so "wood" is WoodFloor 1.5 in both places).
const TOKEN_ALIASES: Dictionary = {
	"wood": "woodfloor",
	"metal": "metalthick",
	"wet": "puddle",
	"earth": "dirt",
	"stone": "stone",
	"carpet": "carpet",
	"glass": "glass",
}
## Authored surface -> AudioManager pool token.
const AUDIO_TOKEN: Dictionary = {
	"WoodFloor": "wood",
	"WoodBeam": "wood",
	"WoodObject": "wood",
	"Stone": "stone",
	"Tile": "stone",
	"Lattice": "stone",
	"Carpet": "carpet",
	"MetalPipe": "metal",
	"MetalSheet": "metal",
	"MetalThick": "metal",
	"MetalVehicle": "metal",
	"MetalGrate": "metal",
	"ElectricalWire": "metal",
	"Puddle": "wet",
	"GroundWet": "wet",
	"Dirt": "earth",
	"Grass": "earth",
	"Foliage": "earth",
	"Ivy": "earth",
	"Glass": "glass",
	"GlassHorizontal": "glass",
	"BrokenGlass": "glass",
}
const SURFACE_FALLBACK: String = "Stone"
## 06-58: physmats that exist as `BP_TATPhysicalMaterial_C` assets
## (Roofing SurfaceType15, ShallowWater SurfaceType20, Slime SurfaceType25,
## ClimbablePipe SurfaceType24) but have NO DA_LoudnessModifiers row. Their
## authored loudness multiplier is therefore neutral 1.0 (GameData /
## HearingData return 1.0 for any name without a row) — NOT Stone x1.5. They
## resolve to THEMSELVES by RULES entry below (never the Stone fallback) and
## are reported known=false at the row level: `has_da_row()` is false, so
## `surface_detail_for_hit` / `resolve_ray` callers can distinguish "recognised
## physmat, no authored multiplier" from "recognised authored row". The audio
## token for these names is the documented stone pool token (AUDIO_TOKEN has
## no entry for them) — audio pool and loudness are independent fallbacks.
const KNOWN_NO_ROW: Dictionary = {
	"roofing": "Roofing",
	"shallowwater": "ShallowWater",
	"slime": "Slime",
	"climbablepipe": "ClimbablePipe",
}
## Ordered name rules (specific before generic). Tokens are matched against the
## lower-case, punctuation-free mesh/material text. Order matters: "woodbeam"
## before "wood", "metalgrate" before "metal", "glass" after "stone" so a
## WindowStone sill reads as stone rather than glass.
##
## "ClimbablePipe" heads the list (before "MetalPipe", whose "pipe" token would
## otherwise claim SM_ClimbPipeStraight_3m): the authored climbable-pipe meshes
## carry the SurfaceType24 physmat, while plain SM_MetalPipeModule* pipes stay
## MetalPipe. ClimbablePipe is deliberately NOT in CANONICAL: the shipped
## DA_LoudnessModifiers table has no such row, so loudness falls back to 1.0
## and the audio token to stone (documented fallbacks, not invented rows). The
## wall-climb gate matches on this resolved name (issue #92).
## 06-58: Roofing / ShallowWater / Slime likewise have NO DA row (see
## KNOWN_NO_ROW) but DO have physmat assets. Their RULES entries sit BEFORE the
## Stone rule so `resolve_text("Roofing")` returns "Roofing" (neutral 1.0 via
## the loudness tables' unknown->1.0) instead of falling through to Stone x1.5,
## the loudest multiplier. "slime" carries the bare token only — no "goo"/"ooze"
## aliases, so slime-tool effect names are not claimed as world surfaces here.
const RULES: Array[Dictionary] = [
	{ "surface": "ClimbablePipe", "tokens": ["climbablepipe", "climbpipe"] },
	{ "surface": "Roofing", "tokens": ["roofing"] },
	{ "surface": "ShallowWater", "tokens": ["shallowwater", "shallow"] },
	{ "surface": "Slime", "tokens": ["slime"] },
	{
		"surface": "BrokenGlass",
		"tokens": ["brokenglass", "shatteredglass", "glassdebris", "glassshard"],
	},
	{
		"surface": "GlassHorizontal",
		"tokens": ["glasshorizontal", "horizontalglass", "skylight", "glassroof"],
	},
	{ "surface": "ElectricalWire", "tokens": ["electricalwire", "electricwire", "cable", "wire"] },
	{ "surface": "Carpet", "tokens": ["carpet", "rug", "placemat", "doormat", "runner"] },
	{ "surface": "Ivy", "tokens": ["ivy", "vine", "creeper"] },
	{ "surface": "Foliage", "tokens": ["foliage", "bush", "hedge", "shrub", "leaf", "fern"] },
	{ "surface": "Grass", "tokens": ["grass", "lawn", "turf", "meadow"] },
	{ "surface": "Dirt", "tokens": ["dirt", "soil", "earth", "gravel", "mud"] },
	{ "surface": "Puddle", "tokens": ["puddle"] },
	{ "surface": "GroundWet", "tokens": ["groundwet", "wetground", "wet"] },
	{
		"surface": "MetalGrate",
		"tokens": ["metalgrate", "grate", "grating", "manhole", "draincover"],
	},
	{ "surface": "MetalPipe", "tokens": ["metalpipe", "pipe"] },
	{ "surface": "MetalSheet", "tokens": ["metalsheet", "sheetmetal", "metalroof"] },
	{ "surface": "MetalVehicle", "tokens": ["metalvehicle", "vehicle", "automobile"] },
	{ "surface": "MetalThick", "tokens": ["metalthick", "metal"] },
	{ "surface": "Lattice", "tokens": ["lattice", "trellis"] },
	{ "surface": "Tile", "tokens": ["tile", "ceramic", "terracotta"] },
	{ "surface": "WoodBeam", "tokens": ["woodbeam", "beam", "rafter", "joist"] },
	{
		"surface": "WoodFloor",
		"tokens": ["woodfloor", "floorboard", "parquet", "hardwood", "decking", "floorwood"],
	},
	{
		"surface": "WoodObject",
		"tokens": [
			"woodobject",
			"wooden",
			"timber",
			"plank",
			"barrel",
			"crate",
			"table",
			"chair",
			"wood",
		],
	},
	{
		"surface": "Stone",
		"tokens": [
			"stone",
			"marble",
			"granite",
			"cobble",
			"brick",
			"concrete",
			"rock",
			"slab",
			"masonry",
			"terrazzo",
			"paving",
			"sidewalk",
			"asphalt",
		],
	},
	{ "surface": "Glass", "tokens": ["glass", "window", "mirror"] },
]
## Meta keys an author/test may set on a collider or its shape owner.
const OVERRIDE_META_KEYS: Array[String] = ["surface_type", "ue_surface", "surface", "surface_name"]
## B3-24: authored UE collision profiles whose `Visibility` channel is
## `ECR_Ignore` in the shipped ini (DefaultEngine.ini, verified live):
## BlockAllExceptVision (:725) + BlockAllExceptVisionDynamic (:727),
## SemiSolidWall (:728) + SemiSolidWallDynamic (:729) — sight/sound/AOE
## travel through them; HidingSpot (:708) deliberately absent (it blocks
## visibility). `ray_blocked` passes through ONLY these profiles and blocks
## on every other/unknown/unstamped profile (fail-closed for sight).
const VISIBILITY_TRANSPARENT_PROFILES: Array[String] = [
	"BlockAllExceptVision",
	"BlockAllExceptVisionDynamic",
	"SemiSolidWall",
	"SemiSolidWallDynamic",
]
## Iteration ceiling for the pass-through loop; exhaustion fails closed
## (blocked=true) rather than silently reporting a clear ray.
const RAY_BLOCKED_MAX_ITERATIONS: int = 16
const RAY_BLOCKED_EPSILON_M: float = 0.001


## True iff `surface` (authored name, audio token, or name text) has an authored
## DA_LoudnessModifiers row. Roofing/ShallowWater/Slime/ClimbablePipe (06-58)
## resolve by name but correctly return false -> neutral 1.0 loudness.
## Steam: TATHearingStimLoudnessModifiers /Game/AI/Data/DA_LoudnessModifiers
## (extracted/json/AI/Data/DA_LoudnessModifiers.json)
static func has_da_row(surface: String) -> bool:
	# Canonical (22 DA rows) only; the KNOWN_NO_ROW physmats deliberately miss.
	return canonical(surface) != ""


## Lower-case, punctuation-free form. "WoodFloor.WoodFloor" -> "woodfloor",
## "/Game/.../SM_Carpet_A" -> "smcarpeta" (rules match on substrings).
## Port-only: punctuation-free normalisation for RULES matching; no shipped helper
static func _norm(text: String) -> String:
	var out: String = ""
	for ch: String in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


## Canonical authored surface name for a bare token/name, "" when it is not an
## authored surface. Accepts the 22 names in any casing and the seven audio
## tokens ("wood" -> WoodFloor, "earth" -> Dirt, ...).
## Steam: TATHearingStimLoudnessModifiers /Game/AI/Data/DA_LoudnessModifiers
## (extracted/json/AI/Data/DA_LoudnessModifiers.json)
static func canonical(name: String) -> String:
	var key: String = _norm(name)
	if key == "":
		return ""
	if CANONICAL.has(key):
		return str(CANONICAL[key])
	if TOKEN_ALIASES.has(key):
		return str(CANONICAL[str(TOKEN_ALIASES[key])])
	return ""


## Authored surface implied by a mesh/material path or free text. Falls back to
## "" (unknown) so callers can decide; `resolve_text()` applies SURFACE_FALLBACK.
##
## The file name is matched before the full path: UE paths carry folder words
## ("/Game/Art/Environment/...", ".../Roofs/...", ".../Props/...") that are not
## evidence about what the surface is made of ("Environment" contains "iron").
## Steam: TATHearingStimLoudnessModifiers /Game/AI/Data/DA_LoudnessModifiers
## (extracted/json/AI/Data/DA_LoudnessModifiers.json)
static func surface_from_name(text: String) -> String:
	if text.strip_edges() == "":
		return ""
	var exact: String = canonical(text)
	if exact != "":
		return exact
	var base: String = _basename(text)
	var from_base: String = _match_rules(base)
	if from_base != "":
		return from_base
	return _match_rules(_norm(text))


## File name without folder path or UE object suffix ("/Game/.../SM_Rug_A.Rug" ->
## "SM_Rug_A").
## Port-only: basename extraction so UE folder words are not surface evidence
## (no shipped helper)
static func _basename(text: String) -> String:
	var s: String = text.strip_edges()
	var slash: int = s.rfind("/")
	if slash >= 0:
		s = s.substr(slash + 1)
	var dot: int = s.find(".")
	if dot >= 0:
		s = s.substr(0, dot)
	return _norm(s)


## Port-only: ordered substring RULES scan; shipped physmat join is unproven
## (see file header)
static func _match_rules(key: String) -> String:
	if key == "":
		return ""
	for rule: Dictionary in RULES:
		for token_v: Variant in (rule.get("tokens", []) as Array):
			if key.find(str(token_v)) >= 0:
				return str(rule.get("surface", ""))
	return ""


## Surface for free text with the documented fallback (never crashes, never
## returns ""). Unknown -> "stone" (the authored 1.5 multiplier).
## Port-only: surface_from_name plus Stone fallback for free text; no shipped helper
static func resolve_text(text: String) -> String:
	var s: String = surface_from_name(text)
	return s if s != "" else SURFACE_FALLBACK


## First name in `names` that classifies, else "". Used for multi-name evidence
## (a merged cell's members, a mesh's material slots).
## Port-only: first classifying name among evidence names; no shipped helper
static func first_from_names(names: Array) -> String:
	for n: Variant in names:
		if not (n is String):
			continue
		var s: String = surface_from_name(str(n))
		if s != "":
			return s
	return ""


## AudioManager pool token for an authored surface (7 tokens). Unknown -> the
## resolver fallback's token so audio and loudness never disagree. The 06-58
## no-DA-row physmats (Roofing/ShallowWater/Slime/ClimbablePipe) have no
## AUDIO_TOKEN entry and likewise get the "stone" pool token (documented,
## independent of their neutral 1.0 loudness).
## Port-only: authored surface -> seven AudioManager pool tokens;
## shipped audio pools are Wwise switches, not this map
static func audio_token(surface: String) -> String:
	var s: String = canonical(surface)
	if s == "":
		s = resolve_text(surface)
	return str(AUDIO_TOKEN.get(s, "stone"))


## W11-C: the authored `FS_Layers` value a surface contributes *on top of* its
## `FS_Material`. The bank's layer group has 10 values; this returns five:
##
##   Puddle       <- Puddle, GroundWet (the two authored wet surface rows)
##   Glass_Broken <- BrokenGlass
##   Foliage      <- Foliage
##   Grass        <- Grass
##   Nothing      <- every other surface (the authored group default)
##
## The other five authored layer values are deliberately not produced:
##   * MetalPipe / MetalSheet / Glass / Metal are `FS_Material` families the
##     surface switch already selects. Selecting them again as a layer would
##     double-ban the same clips (the package ban is not additive across groups).
##   * Slime is an authored tool effect (`Eqp_SlimeTool_*`), not a world surface
##     in `DA_LoudnessModifiers`; there is no surface record to derive it from.
##
## Accepts an authored surface name or one of the seven audio tokens, so a
## caller that already resolved the surface and one that only has the pool token
## agree for every layer this returns (the token "earth" collapses Grass,
## Foliage and Dirt, so a caller that knows the authored name must pass that).
## Steam: AkSwitchValue FS_Layers-<layer> /Game/Audio/Switches/Materials/FS_Layers-*
## (extracted/json/Audio/Switches/Materials/FS_Layers-Puddle.json)
static func layer_for(surface: String) -> String:
	var s: String = canonical(surface)
	match s:
		"Puddle", "GroundWet":
			return "Puddle"
		"BrokenGlass":
			return "Glass_Broken"
		"Foliage":
			return "Foliage"
		"Grass":
			return "Grass"
	return "Nothing"


## The authored layer values this resolver can produce, sorted (QA/tests).
## Steam: AkSwitchValue FS_Layers-<layer> /Game/Audio/Switches/Materials/FS_Layers-*
## (extracted/json/Audio/Switches/Materials/FS_Layers-Puddle.json)
static func layer_values() -> PackedStringArray:
	return PackedStringArray(["Glass_Broken", "Grass", "Foliage", "Nothing", "Puddle"])


## Explicit author/test override on a node (see OVERRIDE_META_KEYS).
## Port-only: designer/test meta override read; no shipped node-meta mechanism
static func override_surface(node: Object) -> String:
	if node == null:
		return ""
	for key: String in OVERRIDE_META_KEYS:
		if not node.has_meta(key):
			continue
		var v: Variant = node.get_meta(key)
		if v is String or v is StringName:
			var s: String = surface_from_name(str(v))
			if s != "":
				return s
	return ""


## Evidence names carried by a node: its authored mesh path(s), per-instance
## override materials and (for a MeshInstance3D) its surface materials.
## Port-only: collects ue_mesh/merged/material evidence names from Godot nodes
## (no shipped counterpart)
static func names_from_node(node: Object) -> Array:
	var names: Array = []
	if node == null:
		return names
	if node.has_meta("ue_mesh"):
		names.append(str(node.get_meta("ue_mesh")))
	if node.has_meta("merged_ue_meshes"):
		var merged: Variant = node.get_meta("merged_ue_meshes")
		if merged is Array:
			for m: Variant in (merged as Array):
				names.append(str(m))
	if node.has_meta("override_materials"):
		var ov: Variant = node.get_meta("override_materials")
		if ov is Array:
			for o: Variant in (ov as Array):
				names.append(str(o))
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi != null:
		for s: int in range(mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var mat: Material = mi.get_surface_override_material(s)
			if mat == null and mi.mesh != null:
				mat = mi.mesh.surface_get_material(s)
			if mat == null:
				continue
			if mat.resource_path != "":
				names.append(mat.resource_path)
			elif mat.resource_name != "":
				names.append(mat.resource_name)
	return names


## Surface for a ray hit dictionary (PhysicsDirectSpaceState3D.intersect_ray
## result). Never returns ""; a missing/odd collider is SURFACE_FALLBACK.
## Port-only: thin wrapper returning surface_detail_for_hit surface; no shipped counterpart
static func surface_for_hit(hit: Dictionary) -> String:
	return str(surface_detail_for_hit(hit).get("surface", SURFACE_FALLBACK))


## surface + known flag: `known` is false when every evidence name was
## unrecognised and the documented stone fallback answered, OR when the
## recognised physmat has no DA_LoudnessModifiers row (06-58 KNOWN_NO_ROW:
## Roofing/ShallowWater/Slime/ClimbablePipe — recognised, neutral 1.0).
## Port-only: Godot hit -> surface + known flag via node meta evidence;
## shipped mesh->physmat join is unproven
static func surface_detail_for_hit(hit: Dictionary) -> Dictionary:
	if hit.is_empty():
		return { "surface": SURFACE_FALLBACK, "known": false }
	var collider_v: Variant = hit.get("collider")
	if not (collider_v is Node):
		return { "surface": SURFACE_FALLBACK, "known": false }
	var collider: Node = collider_v as Node
	if not is_instance_valid(collider):
		return { "surface": SURFACE_FALLBACK, "known": false }
	var body_override: String = override_surface(collider)
	if body_override != "":
		return { "surface": body_override, "known": has_da_row(body_override) }
	var co: CollisionObject3D = collider as CollisionObject3D
	if co != null:
		var idx: int = int(hit.get("shape", -1))
		if idx >= 0:
			var owner_id: int = co.shape_find_owner(idx)
			if owner_id >= 0:
				var owner_obj: Object = co.shape_owner_get_owner(owner_id)
				var owner_override: String = override_surface(owner_obj)
				if owner_override != "":
					return { "surface": owner_override, "known": has_da_row(owner_override) }
				var owner_surface: String = first_from_names(names_from_node(owner_obj))
				if owner_surface != "":
					return { "surface": owner_surface, "known": has_da_row(owner_surface) }
	var node_surface: String = first_from_names(names_from_node(collider))
	if node_surface != "":
		return { "surface": node_surface, "known": has_da_row(node_surface) }
	return { "surface": SURFACE_FALLBACK, "known": false }


## Authored UE collision profile of a hit's shape (CollisionShape3D
## `ue_profile` meta, stamped by the level loader from the generated
## `collision_profile` field), "" when unstamped/unknown. Falls back to
## the collider body meta so a test/author may stamp either node. Pure
## read (get_meta default "") — never invents a mapping when absent.
## Port-only: reads loader-stamped ue_profile meta for sight transparency;
## shipped profile is authored collision data, not this reader
static func profile_for_hit(hit: Dictionary) -> String:
	if hit.is_empty():
		return ""
	var collider_v: Variant = hit.get("collider")
	if not (collider_v is Node):
		return ""
	var collider: Node = collider_v as Node
	if not is_instance_valid(collider):
		return ""
	var co: CollisionObject3D = collider as CollisionObject3D
	if co != null:
		var idx: int = int(hit.get("shape", -1))
		if idx >= 0:
			var owner_id: int = co.shape_find_owner(idx)
			if owner_id >= 0:
				var owner_obj: Object = co.shape_owner_get_owner(owner_id)
				if owner_obj != null and owner_obj.has_meta("ue_profile"):
					return str(owner_obj.get_meta("ue_profile", ""))
	if collider.has_meta("ue_profile"):
		return str(collider.get_meta("ue_profile", ""))
	return ""


## B3-24 profile-filtered occlusion: true when a non-transparent collider
## blocks the ray. Iteratively re-casts from just past each hit whose
## `ue_profile` is proven Visibility-transparent (see
## VISIBILITY_TRANSPARENT_PROFILES; callers may pass their own list);
## every other/unknown/unstamped profile blocks (fail-closed for sight),
## as does exhaustion of RAY_BLOCKED_MAX_ITERATIONS. A hit repeated after
## the epsilon step (e.g. starting inside a transparent volume) excludes
## that RID once; a still-repeated hit blocks. `exclude` RIDs and `mask`
## are passed through unchanged (guard SIGHT_MASK semantics: layer 32
## QueryOnly hedges keep blocking).
## Port-only: profile-filtered Godot ray loop (BlockAllExceptVision pass-through);
## shipped trace-channel law is not this func
static func ray_blocked(
	space: PhysicsDirectSpaceState3D,
	from: Vector3,
	to: Vector3,
	exclude: Array = [],
	mask: int = 1,
	transparent_profiles: Array = [],
) -> bool:
	if space == null:
		return true
	var transparent: Dictionary = {}
	var source: Array = transparent_profiles \
		if not transparent_profiles.is_empty() else VISIBILITY_TRANSPARENT_PROFILES
	for p_v: Variant in source:
		transparent[str(p_v)] = true
	var excluded: Array[RID] = []
	for rid_v: Variant in exclude:
		if rid_v is RID:
			excluded.append(rid_v as RID)
	var cursor: Vector3 = from
	var dir: Vector3 = to - from
	var total: float = dir.length()
	if total <= 0.0:
		return false
	var step_dir: Vector3 = dir / total
	var last_rid: RID = RID()
	for _i: int in range(RAY_BLOCKED_MAX_ITERATIONS):
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			cursor, to, mask, excluded)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			return false
		var profile: String = profile_for_hit(hit)
		if not transparent.has(profile):
			return true
		var hit_pos: Vector3 = hit.get("position", cursor) as Vector3
		var advanced: float = (hit_pos - cursor).dot(step_dir) + RAY_BLOCKED_EPSILON_M
		var hit_rid: RID = hit.get("rid", RID()) as RID
		if advanced <= RAY_BLOCKED_EPSILON_M * 0.5:
			# Started inside the transparent volume: step past its far
			# side by excluding the body once (shipped bodies bucket up
			# to 384 shapes per cell, so a body-level exclude can also
			# skip a blocking sibling shape — bounded by the next cast:
			# an immediate repeat of the same non-transparent hit still
			# blocks below, and exhaustion fails closed).
			if hit_rid == last_rid or excluded.has(hit_rid):
				return true
			excluded.append(hit_rid)
			last_rid = hit_rid
			cursor = hit_pos + step_dir * RAY_BLOCKED_EPSILON_M
			continue
		cursor = hit_pos + step_dir * RAY_BLOCKED_EPSILON_M
		if cursor.distance_squared_to(to) < RAY_BLOCKED_EPSILON_M * RAY_BLOCKED_EPSILON_M:
			return false
	return true


## Full resolution for a ray: surface name, audio token and the raw hit.
## Port-only: down/full ray -> surface + audio_token + hit bundle; no shipped counterpart
static func resolve_ray(
	space: PhysicsDirectSpaceState3D,
	from: Vector3,
	to: Vector3,
	exclude: Array[RID] = [],
	mask: int = 1,
) -> Dictionary:
	if space == null:
		return {
			"surface": SURFACE_FALLBACK,
			"audio_token": audio_token(SURFACE_FALLBACK),
			"hit": {},
			"known": false,
		}
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	var hit: Dictionary = space.intersect_ray(q)
	var detail: Dictionary = surface_detail_for_hit(hit)
	var surface: String = str(detail.get("surface", SURFACE_FALLBACK))
	return {
		"surface": surface,
		"audio_token": audio_token(surface),
		"hit": hit,
		"known": bool(detail.get("known", false)) and not hit.is_empty(),
	}


## Down-ray under a body: the surface it stands on. `down_m` starts slightly
## above the origin (which for the thief is the capsule foot point) so a
## coincident contact still registers.
## Port-only: under-body down-ray wrapper for footstep surface; no shipped counterpart
static func surface_under(
	node: Node3D,
	down_m: float = 0.45,
	exclude: Array[RID] = [],
) -> Dictionary:
	if node == null or not node.is_inside_tree():
		return {
			"surface": SURFACE_FALLBACK,
			"audio_token": audio_token(SURFACE_FALLBACK),
			"hit": {},
			"known": false,
		}
	var world: World3D = node.get_world_3d()
	if world == null:
		return {
			"surface": SURFACE_FALLBACK,
			"audio_token": audio_token(SURFACE_FALLBACK),
			"hit": {},
			"known": false,
		}
	return resolve_ray(
		world.direct_space_state,
		node.global_position + Vector3.UP * 0.15,
		node.global_position - Vector3.UP * maxf(down_m, 0.05),
		exclude, 1)
