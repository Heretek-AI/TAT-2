extends SceneTree
## Issue #314 RED-first probe: Lion's Den street fog must be see-through mist.
##
## The authored MI_LocalVolumetricFog_Outside_Preset_A carries Global Multiplier
## 0.05 (a UE material gain on additive-blend noise fog, NOT an extinction
## coefficient) on 27 street/interior boxes tens of metres across. The UE
## reference (S13/S17/S20) shows see-through mist; the port rendered dense
## white-grey blobby masses / brown-grey washes because _build_fog_volumes
## scaled the authored 0.05 x20 into FogMaterial density 1.0, where a 5 m
## slab transmits exp(-5) ~= 0.7 %, so every street box rendered opaque.
##
## Bounds are authored-derived, not tuned: density must equal the authored
## multiplier 1:1 (no invented gain), and a 20 m street slice must stay
## see-through (transmittance >= 0.30; authored 0.05 gives exp(-1) = 0.37).

const AUTH_MI := "/Game/Art/Environment/Weather/LocalVolumetricFog/MI_LocalVolumetricFog_Outside_Preset_A"
const MATERIALS_PATH := "res://data/generated/materials.json"
## Widest thin dimension of the authored street boxes (m); a sightline across
## the street must stay see-through.
const STREET_SLICE_M := 20.0
const MIN_SEE_THROUGH_TRANSMITTANCE := 0.30
## 1:1 mapping tolerance against the authored multiplier.
const DENSITY_TOL := 0.01


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var fails := 0
	var checks := 0

	var authored: Dictionary = _load_authored_mi()
	if authored.is_empty():
		printerr("FOG_STREET_PROBE FAIL: authored material missing: ", AUTH_MI)
		quit(1)
		return
	var auth_mult: float = float(authored.get("global_multiplier", -1.0))
	var auth_color: Color = authored.get("color", Color(-1, -1, -1))
	var auth_emis: Color = authored.get("emissive", Color(-1, -1, -1))
	checks += 1
	if auth_mult < 0.0 or auth_color.r < 0.0 or auth_emis.r < 0.0:
		printerr(
			"FOG_STREET_PROBE FAIL: authored fields unreadable mult=",
			auth_mult,
			" color=",
			auth_color,
			" emis=",
			auth_emis
		)
		quit(1)
		return

	var ll: Node = (load("res://src/core/level_loader.gd") as GDScript).new()
	root.add_child(ll)
	await process_frame
	var host := Node3D.new()
	root.add_child(host)
	var ctx: Dictionary = ll.call("_new_build_ctx", host, null, false) as Dictionary
	# Street-like box: the authored street volumes are 20-240 m across.
	var trs: Array = [Transform3D(Basis().scaled(Vector3(60, 30, 90)), Vector3(10, 20, 60))]
	var built: int = int(ll.call("_build_fog_volumes", trs, [AUTH_MI], host, ctx))

	checks += 1
	var fog: FogVolume = host.get_child(0) as FogVolume if host.get_child_count() == 1 else null
	var fm: FogMaterial = fog.material as FogMaterial if fog != null else null
	if built != 1 or fog == null or fm == null:
		printerr(
			"FOG_STREET_PROBE FAIL: build broken built=",
			built,
			" fog=",
			fog != null,
			" mat=",
			fm != null
		)
		quit(1)
		return

	# The material DB must resolve the authored MI (meta proves it; otherwise
	# the density/color below are defaults, not authored data).
	checks += 1
	if str(fog.get_meta("ue_material", "")) != AUTH_MI:
		printerr(
			"FOG_STREET_PROBE FAIL: ue_material meta unresolved: '",
			str(fog.get_meta("ue_material", "")),
			"'"
		)
		fails += 1

	# No invented gain: density equals the authored multiplier 1:1.
	checks += 1
	if absf(fm.density - auth_mult) > DENSITY_TOL:
		printerr(
			"FOG_STREET_PROBE FAIL: density=",
			fm.density,
			" authored_mult=",
			auth_mult,
			" (gain on authored value makes street boxes opaque)"
		)
		fails += 1

	# See-through street: a 20 m slice must transmit mist, not a wall.
	checks += 1
	var transmittance: float = exp(-fm.density * STREET_SLICE_M)
	if transmittance < MIN_SEE_THROUGH_TRANSMITTANCE:
		printerr(
			"FOG_STREET_PROBE FAIL: 20m transmittance=",
			snappedf(transmittance, 0.001),
			" < ",
			MIN_SEE_THROUGH_TRANSMITTANCE,
			" at density=",
			fm.density
		)
		fails += 1

	# Albedo/emission stay on the authored values (existing behavior, pinned).
	checks += 1
	if not fm.albedo.is_equal_approx(auth_color):
		printerr("FOG_STREET_PROBE FAIL: albedo=", fm.albedo, " authored=", auth_color)
		fails += 1
	checks += 1
	if not fm.emission.is_equal_approx(auth_emis * 0.08):
		printerr(
			"FOG_STREET_PROBE FAIL: emission=", fm.emission, " authored*0.08=", auth_emis * 0.08
		)
		fails += 1

	host.queue_free()
	ll.queue_free()
	if fails > 0:
		printerr(
			"FOG_STREET_PROBE: FAIL fails=",
			fails,
			" checks=",
			checks,
			" density=",
			fm.density,
			" trans20m=",
			snappedf(exp(-fm.density * STREET_SLICE_M), 0.004)
		)
		quit(1)
		return
	print(
		"FOG_STREET_PROBE: fails=0 passed=",
		checks,
		" density=",
		fm.density,
		" trans20m=",
		snappedf(transmittance, 0.004),
		" albedo=",
		fm.albedo,
		" (authored mult ",
		auth_mult,
		" x1, no gain)"
	)
	quit(0)


## Reads the authored multiplier/color/emissive straight from the generated
## materials DB (the same authored source the loader consumes).
func _load_authored_mi() -> Dictionary:
	if not FileAccess.file_exists(MATERIALS_PATH):
		return {}
	var f: FileAccess = FileAccess.open(MATERIALS_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return {}
	var entry_v: Variant = (parsed as Dictionary).get(AUTH_MI)
	if not (entry_v is Dictionary):
		return {}
	var entry: Dictionary = entry_v
	var params: Dictionary = entry.get("params", {})
	var vectors: Dictionary = entry.get("vectors", {})
	var mult := -1.0
	for k: Variant in params.keys():
		if str(k).to_lower().replace(" ", "") == "globalmultiplier":
			mult = float(params[k])
	var col := Color(-1, -1, -1)
	var ec: Variant = vectors.get("Color")
	if ec is Array and (ec as Array).size() >= 3:
		col = Color(float(ec[0]), float(ec[1]), float(ec[2]), 1.0)
	var emi := Color(-1, -1, -1)
	var ee: Variant = vectors.get("Emissive Color")
	if ee is Array and (ee as Array).size() >= 3:
		emi = Color(float(ee[0]), float(ee[1]), float(ee[2]), 1.0)
	return { "global_multiplier": mult, "color": col, "emissive": emi }
