extends RefCounted
## Runtime consumer of the authored Niagara catalogue (T12-VFX, RE-E-02).
##
## `game/data/generated/vfx/systems.json` (tools/parse_vfx.py) has recorded every
## system's renderers, resolved material and resolved sprite texture since the VFX
## wave, but had zero runtime readers: the loader tinted one additive blob per
## placement by substring-matching the asset name. This module is that reader.
##
## It owns three answers per system:
##   * which authored sprite texture to sample — `sprite_tokens.gd` re-resolves the
##     material's authored slot (opacity first, matching the producer's current
##     TEX_PREFERENCE in tools/parse_vfx.py; the runtime re-resolve is now belt-and-
##     braces, kept because the measured-mask gate still owns the bind decision) and
##     the measured soft mask in `sprite_masks.gd` decides whether it binds,
##   * which authored colour the renderer material carries (`materials.json`
##     vectors / tint), and
##   * a base billboard size band derived from the authored complexity class.
## Per-placement authored values (user parameters, placement scale) win over all
## three and are applied by the loader; this module is the fallback that replaces
## the old name regex.

const SYSTEMS_PATH: String = "res://data/generated/vfx/systems.json"
const MATERIALS_PATH: String = "res://data/generated/materials.json"
const SpriteMasks := preload("res://src/core/vfx/sprite_masks.gd")
const SpriteTokens := preload("res://src/core/vfx/sprite_tokens.gd")
## Base billboard size (metres) per authored complexity class. STILL_UNVERIFIED
## guessed size stand-in: no authored billboard size is serialized, so placements taking this
## path are sized by convention,
## never by authored data. Keyed by the catalogue's own classification, never by a substring of the
## name.
const BASE_SIZE_BY_CLASS: Dictionary = {
	"sprite_only": 0.12,
	"graph_heavy": 0.18,
	"mesh_or_ribbon": 0.25,
}
## R1 (#279): what the single-quad billboard fallback does with each authored
## renderer kind. `full` = honoured; anything else is the recorded fallback
## with its reason (the issue acceptance allows either, never silence).
##   * sprite: honoured — instanced billboard with the authored sprite/tint.
##   * mesh: the authored static mesh is instanced (see RENDERER_FALLBACK below);
##     an unresolvable authored mesh stays a counted billboard fallback.
##   * ribbon: the trail path needs a trail sim; the single quad carries the tint.
##   * light: budgeted_light — one OmniLight3D per SYSTEM carved out of the
##     remaining level-light budget, so a VFX flash never bypasses the cap.
##   * decal: no placed system carries one; projection would need the decal path.
##   * component: the child-actor component needs its parent sim context.
const RENDERER_FALLBACK: Dictionary = {
	"sprite": {
		"handling": "full",
		"reason": "instanced billboard with the authored sprite and tint",
	},
	"mesh": {
		"handling": "authored_mesh",
		"reason": "the authored static mesh (first mesh renderer) is instanced through the level MultiMesh path with its authored renderer scale; STILL_UNVERIFIED: the surface keeps the system tint material because the authored VFX material graph is not reproducible, and a system whose authored mesh cannot be resolved is counted (niagara_mesh_missing) and stays a billboard",
	},
	"ribbon": {
		"handling": "billboard",
		"reason": "Wave-3 slice: authored material+uv_distribution carried in info().ribbon_renderers and mask-acceptable ribbon texture binds; trail path itself still needs a trail sim (loader-owned)",
	},
	"light": {
		"handling": "budgeted_light",
		"reason": "honoured as ONE OmniLight3D per system from the remaining level-light budget (never budget-exempt; energy/range are STILL_UNVERIFIED stand-ins because color_add is an HDR unit with no Godot equivalent)",
	},
	"decal": {
		"handling": "billboard",
		"reason": "projection needs the decal path; no placed system carries one",
	},
	"component": {
		"handling": "billboard",
		"reason": "child-actor component needs its parent sim context",
	},
}
## Last-resort tints for systems with no authored user colour and no material
## vector. Kept deliberately tiny and keyed by the catalogue folder family, but
## every use is counted by the loader and reported by the probe so the fallback
## cannot silently become the normal path again.
const FALLBACK_TINTS: Dictionary = {
	"flame": Color(1.0, 0.55, 0.18, 0.9),
	"smoke": Color(0.55, 0.55, 0.58, 0.5),
	"alarm": Color(1.0, 0.22, 0.18, 0.85),
	"arcane": Color(0.55, 0.35, 1.0, 0.8),
	"nature": Color(0.62, 0.78, 0.42, 0.7),
	"default": Color(0.9, 0.9, 0.95, 0.55),
}

static var _loaded: bool = false
static var _by_key: Dictionary = {}
static var _materials: Dictionary = {}
static var _materials_loaded: bool = false
static var _stats: Dictionary = {}


## Fallback record for one renderer kind, or {} when the kind is unknown
## (fail closed: unknown kinds are reported, never silently billboarded).
## Port-only: port consumer of the generated vfx catalogue; no shipped Script counterpart
static func renderer_fallback(kind: String) -> Dictionary:
	var rec: Variant = RENDERER_FALLBACK.get(str(kind).to_lower(), null)
	return rec as Dictionary if rec is Dictionary else {}


## Port-only: port consumer of the generated vfx catalogue; no shipped Script counterpart
static func renderer_fallbacks() -> Dictionary:
	return RENDERER_FALLBACK.duplicate()


## Port-only: port consumer of the generated vfx catalogue; no shipped Script counterpart
static func ensure_loaded() -> bool:
	if _loaded:
		return not _by_key.is_empty()
	_loaded = true
	var text: String = FileAccess.get_file_as_string(SYSTEMS_PATH)
	if text == "":
		push_warning("[niagara_library] systems.json missing; level Niagara falls back to the procedural billboard")
		return false
	var doc: Variant = JSON.parse_string(text)
	if not (doc is Dictionary):
		return false
	var systems_v: Variant = (doc as Dictionary).get("systems", [])
	if not (systems_v is Array):
		return false
	var sprites_usable: int = 0
	var empty_shell_count: int = 0
	var token_fixed: int = 0
	var token_kept: int = 0
	var token_none: int = 0
	var textures: Dictionary = {}
	var resolved_textures: Dictionary = {}
	for s_v: Variant in (systems_v as Array):
		if not (s_v is Dictionary):
			continue
		var s: Dictionary = s_v as Dictionary
		var key: String = asset_key(str(s.get("name", "")))
		if key == "":
			continue
		var sprite_path: String = ""
		var system_subuv: String = ""
		var system_subuv_params: Dictionary = {}
		var sprite_count: int = 0
		var textured: int = 0
		var materials: Array[String] = []
		var tokens: Array = []
		var mesh_renderers: Array = []
		var ribbon_renderers: Array = []
		for r_v: Variant in (s.get("renderers", []) as Array):
			if not (r_v is Dictionary):
				continue
			var r: Dictionary = r_v as Dictionary
			var mat_v: Variant = r.get("material", null)
			var mat: String = str(mat_v) if mat_v != null else ""
			if mat != "" and not materials.has(mat):
				materials.append(mat)
			var rtype: String = str(r.get("type", ""))
			if rtype == "mesh":
				# Wave-3 slice (#279): carry the authored mesh payload verbatim
				# (mesh path + scale) and fold override materials into the tint
				# chain. The billboard shape stays loader-owned; the payload
				# must reach info() instead of being dropped here.
				var mesh_path: String = ""
				var mesh_scale := Vector3.ONE
				var meshes_v: Variant = r.get("meshes", null)
				if meshes_v is Array and not (meshes_v as Array).is_empty():
					var m0: Dictionary = (meshes_v as Array)[0] as Dictionary
					mesh_path = str(m0.get("mesh", ""))
					var sc_v: Variant = m0.get("scale", null)
					if sc_v is Dictionary:
						var scd: Dictionary = sc_v as Dictionary
						# CR T24: authored Scale is in UE axes; the Godot mesh
						# geometry swaps Y/Z on import, so swap here too.
						mesh_scale = Vector3(
							float(scd.get("X", 1.0)),
							float(scd.get("Z", 1.0)),
							float(scd.get("Y", 1.0)),
						)
				var overrides: Array = []
				var ov_v: Variant = r.get("override_materials", null)
				if ov_v is Array:
					for ov_e: Variant in (ov_v as Array):
						var ov_s: String = str(ov_e)
						if ov_s != "":
							overrides.append(ov_s)
							if not materials.has(ov_s):
								materials.append(ov_s)
				mesh_renderers.append({
					"mesh": mesh_path,
					"scale": mesh_scale,
					"override_materials": overrides,
					"material": mat,
				})
				continue
			if rtype == "ribbon":
				ribbon_renderers.append({
					"material": mat,
					"uv_distribution": r.get("uv_distribution", null),
				})
				continue
			if rtype != "sprite":
				continue
			sprite_count += 1
			# JSON null must stay empty: `str(null)` is the literal "<null>", which
			# would count a texture-less renderer as textured and defeat the counters.
			var tex_v: Variant = r.get("sprite_texture", null)
			var tex: String = str(tex_v) if tex_v != null else ""
			if tex != "":
				textured += 1
				textures[tex] = true
			# The producer now prefers opacity first (TEX_PREFERENCE in
			# tools/parse_vfx.py), so this re-resolve is belt-and-braces: the
			# measured-mask gate in sprite_masks.gd still owns the bind
			# decision, and the catalogue token is kept when nothing binds.
			var token: Dictionary = SpriteTokens.resolve_sprite_texture(mat, tex)
			var token_path: String = str(token.get("path", ""))
			var token_slot: String = str(token.get("slot", ""))
			var token_reason: String = str(token.get("reason", ""))
			if token_path == "":
				token_none += 1
			elif token_path == tex:
				token_kept += 1
			else:
				token_fixed += 1
			if token_path != "":
				resolved_textures[token_path] = true
			tokens.append({
				"material": mat,
				"current": tex,
				"path": token_path,
				"slot": token_slot,
				"reason": token_reason,
				"subuv": str(token.get("subuv", "")),
			})
			if sprite_path == "" and token_path != "" and token_reason != "subuv_atlas" \
					and SpriteMasks.acceptable(token_path):
				sprite_path = token_path
			# Sprint Wave-3 W5: bindable luminance SubUV density atlases
			# (candle flames) travel with grid + playback; the loader slices
			# them in level_niagara (use_subuv). Refused subuv_atlas pages
			# still bind nothing.
			if sprite_path == "" and token_reason == "subuv_density":
				sprite_path = token_path
				system_subuv = str(token.get("subuv", ""))
				system_subuv_params = {
					"luminance_mask": bool(token.get("luminance_mask", false)),
					"play_speed": float(token.get("play_speed", 3.0)),
					"time_offset": float(token.get("time_offset", 0.0)),
					"emissive_strength": float(token.get("emissive_strength", 0.5)),
					"content_min": token.get("content_min", Vector2.ZERO),
					"content_max": token.get("content_max", Vector2.ONE),
				}
		if sprite_path == "":
			# Wave-3 slice: mesh-only / ribbon-only systems resolve their
			# authored material texture through the same mask gate
			# (SpriteMasks.acceptable) the sprite path uses. Opaque atlas or
			# normal pages fail the gate and the system keeps the procedural
			# falloff — no sampler is bound on a guess.
			for mr_v: Variant in mesh_renderers:
				if sprite_path != "":
					break
				for ov_s2: Variant in ((mr_v as Dictionary).get("override_materials", []) as Array):
					var tok2: Dictionary = SpriteTokens.resolve_sprite_texture(str(ov_s2), "")
					var tp2: String = str(tok2.get("path", ""))
					if (tp2 != ""
							and str(tok2.get("reason", "")) != "subuv_atlas"
							and SpriteMasks.acceptable(tp2)):
						sprite_path = tp2
						break
			for rr_v: Variant in ribbon_renderers:
				if sprite_path != "":
					break
				var tok3: Dictionary = SpriteTokens.resolve_sprite_texture(
					str((rr_v as Dictionary).get("material", "")),
					"",
				)
				var tp3: String = str(tok3.get("path", ""))
				if (tp3 != ""
						and str(tok3.get("reason", "")) != "subuv_atlas"
						and SpriteMasks.acceptable(tp3)):
					sprite_path = tp3
		if sprite_path != "":
			sprites_usable += 1
		# Producer `renderer_kinds` (sorted distinct renderer types, tools/
		# parse_vfx.py): the loader censuses per-kind fallbacks from this field
		# (`niagara_fallback_<kind>`), so it must survive into the runtime
		# record verbatim — dropping it left that census at zero for every kind.
		var renderer_kinds: Array = []
		var kinds_v: Variant = s.get("renderer_kinds", null)
		if kinds_v is Array:
			for kind_v: Variant in (kinds_v as Array):
				var kind_s: String = str(kind_v)
				if kind_s != "" and not renderer_kinds.has(kind_s):
					renderer_kinds.append(kind_s)
		# Producer `empty_shell` (tools/parse_vfx.py: empty_shell = not enabled
		# and not renderers): an authored shell renders NOTHING. Carry it verbatim
		# so the loader can skip the procedural blob for shells (4 systems:
		# NS_WardZone_Shards, NS_AntiStealth_TripwireEffect, NS_CarryingMajorLoot,
		# NS_VrilWire_Launch — all 0 enabled emitters / 0 renderers in
		# extracted/json). Dropping this flag was the §a.16 fabrication.
		# Steam: extracted/json/Art/Effects/WardZones/NS_WardZone_Shards.json (3 emitters, 0
		# enabled, 0 renderers)
		var is_empty_shell: bool = bool(s.get("empty_shell", false))
		if is_empty_shell:
			empty_shell_count += 1
		# NET cull distance (metres, producer `cull_distance_m`): authored
		# SystemScalabilitySettings MaxDistance for this system's NET_* effect
		# type, -1 when the system carries no NET or the NET disables distance
		# culling. The culler uses it when positive; -1 keeps the global default.
		var cull_dist: float = float(s.get("cull_distance_m", -1.0))
		var light_add_v: Variant = s.get("light_color_add", null)
		_by_key[key] = {
			"name": str(s.get("name", "")),
			"class": str(s.get("complexity", "")),
			"empty_shell": is_empty_shell,
			"cull_distance_m": cull_dist,
			"light_color_add": light_add_v,
			"sprite_path": sprite_path,
			"subuv": system_subuv,
			"subuv_params": system_subuv_params,
			"sprite_count": sprite_count,
			"sprites_textured": textured,
			"base_size": float(BASE_SIZE_BY_CLASS.get(str(s.get("complexity", "")), 0.12)),
			"folder": str(s.get("folder", "")),
			"materials": materials,
			"sprite_tokens": tokens,
			"renderer_kinds": renderer_kinds,
			"mesh_renderers": mesh_renderers,
			"ribbon_renderers": ribbon_renderers,
		}
	_stats = {
		"systems": _by_key.size(),
		"empty_shells": empty_shell_count,
		"sprites_usable": sprites_usable,
		"textures_referenced": textures.size(),
		"textures_resolved": resolved_textures.size(),
		"sprite_token_fixed": token_fixed,
		"sprite_token_kept": token_kept,
		"sprite_token_none": token_none,
	}
	return not _by_key.is_empty()


## Normalised key shared with `niagara_params.gd` (case/underscore insensitive).
## Port-only: port consumer of the generated vfx catalogue; no shipped Script counterpart
static func asset_key(path: String) -> String:
	return path.get_file().to_lower().replace("_", "")


## True when [param asset_path] is an authored empty shell (producer
## `empty_shell`: no enabled emitters and no renderers). Shells render nothing:
## the loader must skip them instead of drawing the procedural falloff blob.
## Unknown systems are NOT shells (false) — absence of catalogue data must not
## silently drop a real system.
## Steam: extracted/json/Art/Effects/WardZones/NS_WardZone_Shards.json; tools/parse_vfx.py
## empty_shell census (4 systems)
static func is_empty_shell(asset_path: String) -> bool:
	var rec: Dictionary = info(asset_path)
	return bool(rec.get("empty_shell", false))


## Catalogue record for [param asset_path], or an empty dictionary when the
## system has no record. Records carry `empty_shell` (authored shell flag),
## `renderer_kinds`, `mesh_renderers`, `ribbon_renderers`, `sprite_path` and
## the per-system NET cull distance (`cull_distance_m`, -1 = authored none /
## shipped default).
## Port-only: port consumer of the generated vfx catalogue; no shipped Script counterpart
static func info(asset_path: String) -> Dictionary:
	if not ensure_loaded():
		return {}
	var rec: Variant = _by_key.get(asset_key(asset_path), null)
	return rec as Dictionary if rec is Dictionary else {}


## Authored colour carried by the renderer material, or transparent black when no
## authored vector exists. Checked in order: the catalogue's resolved `tint`,
## then the usual UE colour vector names (`Color`, `Color 1`, `Emissive`,
## `FlameColor`). R1 (#284): `FlameColor` is the fireplace flame's own vector
## (`M_FireMesh` [1.65, 0.16, 0], `MI_FireBarrelCenter` [0.8, 0.078, 0] — the
## only two rows in materials.json that carry it), so the parlor fireplace
## billboard keeps the authored deep-red flame instead of falling through to
## the atlas player's `Color 1`.
## Port-only: port consumer of the generated vfx catalogue; no shipped Script counterpart
static func material_tint(asset_path: String) -> Color:
	if not ensure_loaded():
		return Color(0.0, 0.0, 0.0, 0.0)
	var rec: Variant = _by_key.get(asset_key(asset_path), null)
	if not (rec is Dictionary):
		return Color(0.0, 0.0, 0.0, 0.0)
	_load_materials()
	if _materials.is_empty():
		return Color(0.0, 0.0, 0.0, 0.0)
	for mat_path: String in ((rec as Dictionary).get("materials", []) as Array):
		var m_v: Variant = _materials.get(mat_path, null)
		if not (m_v is Dictionary):
			continue
		var c: Color = _pick_material_colour(m_v as Dictionary)
		if c.a > 0.0:
			return c
	return Color(0.0, 0.0, 0.0, 0.0)


## Authored HDR `ColorAdd` magnitude of the system's first light renderer
## (producer `light_color_add`), or null when the authored value is null /
## absent (e.g. NE_Lightning_Projectile authors None). The runtime light path
## has no Godot HDR equivalent for 40000, so this surfaces the authored value
## to probes instead of inventing a mapping; the loader's budgeted-light
## energy stays a labelled stand-in.
## Steam: extracted/json/Art/Effects/KnockoutGas/NS_KnockoutGas.json LightRenderer ColorAdd
## {40000,40000,40000}; tools/parse_vfx.py:259
static func light_color_add(asset_path: String) -> Variant:
	var rec: Dictionary = info(asset_path)
	var v: Variant = rec.get("light_color_add", null)
	return v


## The catalogued fallback tint family for a system, by authored folder.
## Port-only: port consumer of the generated vfx catalogue; no shipped Script counterpart
static func fallback_tint(asset_path: String) -> Color:
	var rec: Dictionary = info(asset_path)
	var folder: String = str(rec.get("folder", "")).to_lower()
	var name: String = asset_path.to_lower()
	if "candle" in name or "fire" in name or "flame" in name or "torch" in folder:
		return FALLBACK_TINTS["flame"]
	if "smoke" in name or "dust" in name or "chimney" in name:
		return FALLBACK_TINTS["smoke"]
	if "security" in name or "alarm" in name or "turret" in name:
		return FALLBACK_TINTS["alarm"]
	if "ward" in name or "magic" in name or "arcane" in name:
		return FALLBACK_TINTS["arcane"]
	if "leaf" in name or "moth" in name or "goo" in name:
		return FALLBACK_TINTS["nature"]
	return FALLBACK_TINTS["default"]


## Port-only: port consumer of the generated vfx catalogue; no shipped Script counterpart
static func stats() -> Dictionary:
	ensure_loaded()
	return _stats


static func _load_materials() -> void:
	if _materials_loaded:
		return
	_materials_loaded = true
	var text: String = FileAccess.get_file_as_string(MATERIALS_PATH)
	if text == "":
		return
	var doc: Variant = JSON.parse_string(text)
	if doc is Dictionary:
		_materials = doc as Dictionary


## `materials.json` is keyed by UE package path, so the catalogue's material path
## is the join key. Values are authored material vectors; no value is invented.
## Port-only: _pick_material_colour() port lookup/index helper; no shipped counterpart verified
static func _pick_material_colour(m: Dictionary) -> Color:
	var tint_v: Variant = m.get("tint", null)
	if tint_v is Array and (tint_v as Array).size() >= 3:
		var t: Array = tint_v as Array
		var c := Color(float(t[0]), float(t[1]), float(t[2]), float(t[3]) if t.size() > 3 else 1.0)
		if not (is_equal_approx(c.r, 1.0) and is_equal_approx(c.g, 1.0) and is_equal_approx(c.b, 1.0)):
			return c
	var vectors_v: Variant = m.get("vectors", null)
	if not (vectors_v is Dictionary):
		return Color(0.0, 0.0, 0.0, 0.0)
	var vectors: Dictionary = vectors_v as Dictionary
	for key: String in ["Color", "Color 1", "Color1", "Emissive Color", "EmissiveColor", "FlameColor", "Flame Color", "Tint", "Base Color"]:
		var v: Variant = vectors.get(key, null)
		if v is Array and (v as Array).size() >= 3:
			var a: Array = v as Array
			return Color(
				float(a[0]),
				float(a[1]),
				float(a[2]),
				float(a[3]) if a.size() > 3 else 1.0,
			)
	return Color(0.0, 0.0, 0.0, 0.0)
