extends SceneTree
## R1 Niagara coverage test (#279: 84/120 never placed, billboard collapse,
## override keys ignored).
##
## What it pins, all against the shipped generated data:
##   * every level placement asset resolves in the systems catalogue (the port
##     never drops a placed system; the unplaced remainder is authored absence
##     — systems with no placement record — not a port drop);
##   * the PARAM_STATUS table in niagara_params.gd enumerates exactly the
##     override keys the producer emits (read/ignored + reason each);
##   * the tint chain the loader consumes is the shared TINT_CHAIN (no drift);
##   * every renderer kind on a placed system has a recorded fallback
##     (RENDERER_FALLBACK in niagara_library.gd) and the loader censuses
##     per-kind fallback placements;
##   * the producer's `skipped` rows (when the artifact carries them) use only
##     typedefs the consumer documents in SKIPPED_REF_STATUS.
##
## Run (needs game/data/generated, like probe_niagara.gd):
##   tools/godot --headless --path game --script res://tests/test_r1_niagara_status.gd

const NiagaraParams := preload("res://src/core/vfx/niagara_params.gd")
const NiagaraLibrary := preload("res://src/core/vfx/niagara_library.gd")
const OVERRIDES := "res://data/generated/vfx/niagara_overrides.json"
const SYSTEMS := "res://data/generated/vfx/systems.json"
const LOADER_SRC := "res://src/core/level_loader.gd"
const KNOWN_PLACED_DISTINCT := 37

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("R1_NIAGARA OK ", label)
	else:
		fails += 1
		printerr("R1_NIAGARA FAIL ", label)


func _json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


func _json_files(dir: String, out: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var n: String = da.get_next()
	while n != "":
		var full: String = dir.path_join(n)
		if da.current_is_dir():
			_json_files(full, out)
		elif n.ends_with(".tatlevel.json"):
			out.append(full)
		n = da.get_next()
	da.list_dir_end()


static func _asset_key(path: String) -> String:
	return path.get_file().to_lower().replace("_", "")


func _run() -> void:
	await process_frame

	# --- override-key enumeration -----------------------------------------
	var doc: Variant = _json(OVERRIDES)
	_check(doc is Dictionary, "niagara_overrides.json loads")
	var artifact_keys: Dictionary = {}
	if doc is Dictionary:
		for rel_v: Variant in ((doc as Dictionary).get("files", {}) as Dictionary).keys():
			var comps_v: Variant = ((doc as Dictionary).get("files", {}) as Dictionary)[rel_v]
			if not (comps_v is Array):
				continue
			for c_v: Variant in comps_v as Array:
				if not (c_v is Dictionary):
					continue
				var params_v: Variant = (c_v as Dictionary).get("params", {})
				if params_v is Dictionary:
					for k_v: Variant in (params_v as Dictionary).keys():
						artifact_keys[str(k_v)] = true
	var table: Dictionary = NiagaraParams.PARAM_STATUS
	var missing: Array = []
	var unlisted: Array = []
	for k: String in artifact_keys.keys():
		if not table.has(k):
			missing.append(k)
	for k2: String in table.keys():
		if not artifact_keys.has(k2):
			unlisted.append(k2)
	_check(missing.is_empty() and unlisted.is_empty(),
		"PARAM_STATUS enumerates exactly the %d producer keys (missing=%s unlisted=%s)" % [
			artifact_keys.size(),
			str(missing),
			str(unlisted),
		])
	var uses: Dictionary = {"read-tint": 0, "read-size": 0, "read-note": 0, "fixture": 0,
		"ignored-emitter": 0, "ignored-motion": 0, "ignored-timing": 0, "ignored-band": 0, "ignored-seed": 0}
	var bad_use: Array = []
	for k3: String in table.keys():
		var rec: Variant = table[k3]
		if (not (rec is Dictionary)
				or not (rec as Dictionary).has("use")
				or str((rec as Dictionary).get("reason", "")) == ""):
			bad_use.append(k3)
			continue
		var u: String = str((rec as Dictionary)["use"])
		if uses.has(u):
			uses[u] = int(uses[u]) + 1
		else:
			bad_use.append(k3)
	_check(
		bad_use.is_empty(),
		"every status entry has a known use + reason (bad=%s)" % str(bad_use),
	)
	_check(int(uses.get("read-tint", 0)) == 8 and int(uses.get("read-size", 0)) == 3,
		"tint chain reads 8 colours, size path reads 3 keys (uses=%s)" % str(uses))
	_check(int(uses.get("read-tint", 0)) + int(uses.get("read-size", 0)) + int(uses.get("read-note", 0)) + int(uses.get("fixture", 0)) == 15,
		"15 of 49 keys are read/fixture, the rest carry ignored-with-reason")

	# --- tint-chain parity --------------------------------------------------
	var chain: Array[String] = NiagaraParams.TINT_CHAIN
	_check(chain[0] == "Color1", "Color1 stays first (candle regression guard)")
	_check(chain.has("Color2") and chain.has("GlintColor") and chain.has("LightningColor"),
		"late colour stops are consumed (R1 read coverage)")
	var loader_txt: String = _text(LOADER_SRC)
	_check(loader_txt.find("NiagaraParams.TINT_CHAIN") >= 0,
		"loader consumes the shared chain (no drift possible)")

	# --- skipped-reference parity -------------------------------------------
	var skip_table: Dictionary = NiagaraParams.SKIPPED_REF_STATUS
	for td: String in ["NiagaraDataInterfaceStaticMesh", "NiagaraDataInterfaceSkeletalMesh",
			"NiagaraDataInterfaceArrayPosition", "NiagaraDataInterfaceArrayFloat3",
			"NiagaraDataInterfaceSpline", "NiagaraDataInterfaceColorCurve",
			"NiagaraDataInterfaceTexture", "Texture", "Object"]:
		_check(skip_table.has(td) and str(skip_table[td]) != "",
			"skipped typedef documented: %s" % td)
	if doc is Dictionary and (doc as Dictionary).has("skipped"):
		var uncovered: Array = []
		for row_v: Variant in ((doc as Dictionary).get("skipped", []) as Array):
			if (row_v is Dictionary
					and not skip_table.has(str((row_v as Dictionary).get("type", "")))):
				uncovered.append(str((row_v as Dictionary).get("type", "")))
		_check(
			uncovered.is_empty(),
			"producer skipped rows use only documented typedefs (bad=%s)" % str(uncovered),
		)
	else:
		# G-04: the shipped artifact DOES carry `skipped` (5 rows), so the
		# vacuous branch masked nothing today — but it would silently pass
		# if the table ever vanished. The producer is fail-closed
		# (tools/parse_niagara_overrides.py emits `skipped`), so a missing
		# table is a producer regression: count it as a failure, not a pass.
		# Closer: regen via `make normalize` (parse_niagara_overrides.py).
		_check(false, "artifact carries the skipped table (producer regression; regen at merge)")

	# --- renderer fallbacks ---------------------------------------------------
	var fallbacks: Dictionary = NiagaraLibrary.renderer_fallbacks()
	var kinds_ok: bool = true
	for kind: String in ["sprite", "mesh", "ribbon", "light", "decal", "component"]:
		var rec2: Variant = fallbacks.get(kind, null)
		if not (rec2 is Dictionary) or str((rec2 as Dictionary).get("handling", "")) == "" \
				or str((rec2 as Dictionary).get("reason", "")) == "":
			kinds_ok = false
	_check(kinds_ok, "every renderer kind has a handling + reason")
	_check(str(NiagaraLibrary.renderer_fallback("light").get("handling", "")) == "budgeted_light",
		"VFX light renderers are budgeted, never budget-exempt")
	var light_reason: String = str(NiagaraLibrary.renderer_fallback("light").get("reason", ""))
	_check(light_reason.find("PORT_DECISION") >= 0 or light_reason.find("budget") >= 0,
		"the light handling records why energy/range are stand-ins")
	_check(NiagaraLibrary.renderer_fallback("bogus_kind").is_empty(),
		"unknown renderer kind fails closed (no silent billboard)")
	_check(loader_txt.find("niagara_fallback_") >= 0,
		"loader censuses per-kind fallback placements")

	# --- placement cross-reference -------------------------------------------
	var sys_doc: Variant = _json(SYSTEMS)
	_check(sys_doc is Dictionary, "systems.json loads")
	var by_key: Dictionary = {}
	if sys_doc is Dictionary:
		for s_v: Variant in ((sys_doc as Dictionary).get("systems", []) as Array):
			if s_v is Dictionary:
				by_key[_asset_key(str((s_v as Dictionary).get("name", "")))] = s_v
	var files: Array[String] = []
	_json_files("res://data/generated/levels", files)
	var placed: Dictionary = {}
	for f: String in files:
		var lv: Variant = _json(f)
		if not (lv is Dictionary):
			continue
		for r_v: Variant in ((lv as Dictionary).get("niagara", []) as Array):
			if r_v is Dictionary:
				placed[str((r_v as Dictionary).get("asset", ""))] = true
	_check(placed.size() == KNOWN_PLACED_DISTINCT,
		"distinct placed assets = %d (placement absence, not a port drop)" % placed.size())
	var dropped: Array = []
	var placed_kinds: Dictionary = {}
	for asset: String in placed.keys():
		if not by_key.has(_asset_key(asset)):
			dropped.append(asset)
		else:
			for rk_v: Variant in ((by_key[_asset_key(asset)] as Dictionary).get("renderer_kinds", []) as Array):
				placed_kinds[str(rk_v)] = true
	_check(
		dropped.is_empty(),
		"no placed system is missing from the catalogue (dropped=%s)" % str(dropped),
	)
	var unrecorded: Array = []
	for pk: String in placed_kinds.keys():
		if not fallbacks.has(pk):
			unrecorded.append(pk)
	_check(unrecorded.is_empty(),
		"every placed renderer kind has a recorded fallback (kinds=%s)" % str(placed_kinds.keys()))
	var unplaced: int = by_key.size() - placed.size()
	_check(unplaced > 0 and by_key.size() == 122,
		"%d/122 systems have no placement record (authored absence)" % unplaced)

	# --- runtime library carries renderer_kinds (wave4-visual) -------------
	# The loader censuses `niagara_fallback_<kind>` from
	# `NiagaraLibrary.info(asset)["renderer_kinds"]`; if the library drops the
	# producer's field the census silently stays at zero for every kind.
	var kinds_dropped: Array = []
	var kinds_mismatch: Array = []
	for asset2: String in placed.keys():
		var lib_info: Dictionary = NiagaraLibrary.info(asset2)
		if not lib_info.has("renderer_kinds"):
			kinds_dropped.append(asset2)
			continue
		var want: Dictionary = {}
		for wk_v: Variant in ((by_key[_asset_key(asset2)] as Dictionary).get("renderer_kinds", []) as Array):
			want[str(wk_v)] = true
		var got: Dictionary = {}
		for gk_v: Variant in (lib_info.get("renderer_kinds", []) as Array):
			got[str(gk_v)] = true
		if got.size() != want.size():
			kinds_mismatch.append(asset2)
		else:
			for wk2: String in want.keys():
				if not got.has(wk2):
					kinds_mismatch.append(asset2)
					break
	_check(kinds_dropped.is_empty(),
		"NiagaraLibrary.info carries renderer_kinds for every placed system (dropped=%s)" % str(kinds_dropped))
	_check(kinds_mismatch.is_empty(),
		"NiagaraLibrary renderer_kinds match systems.json for placed systems (mismatch=%s)" % str(kinds_mismatch))

	# --- Wave-3 slice (#279): mesh + ribbon authored payload end-to-end -----
	# The library must carry each mesh renderer's authored mesh/scale and
	# each ribbon renderer's authored material/uv_distribution into the
	# runtime record (catalogue -> info()), so the loader billboard path
	# starts from authored payload, not a dropped field. Shape/trail
	# instancing stays loader-owned (recorded billboard fallback); the
	# per-kind fallback census keys are unchanged.
	var want_mesh: int = 0
	var want_ribbon: int = 0
	var got_mesh: int = 0
	var got_ribbon: int = 0
	var payload_bad: Array = []
	if sys_doc is Dictionary:
		for s_v2: Variant in ((sys_doc as Dictionary).get("systems", []) as Array):
			if not (s_v2 is Dictionary):
				continue
			var srec: Dictionary = s_v2 as Dictionary
			var lib2: Dictionary = NiagaraLibrary.info(str(srec.get("name", "")))
			for r_v2: Variant in (srec.get("renderers", []) as Array):
				if not (r_v2 is Dictionary):
					continue
				var rtype: String = str((r_v2 as Dictionary).get("type", ""))
				if rtype == "mesh":
					want_mesh += 1
				elif rtype == "ribbon":
					want_ribbon += 1
			var mr: Array = lib2.get("mesh_renderers", []) as Array
			var rr: Array = lib2.get("ribbon_renderers", []) as Array
			got_mesh += mr.size()
			got_ribbon += rr.size()
			for e_v2: Variant in mr:
				var me: Dictionary = e_v2 as Dictionary
				if str(me.get("mesh", "")) == "" or not (me.get("scale") is Vector3):
					payload_bad.append(str(srec.get("name", "")) + ":mesh")
			for e_v3: Variant in rr:
				var re2: Dictionary = e_v3 as Dictionary
				if str(re2.get("material", "<null>")) == "":
					payload_bad.append(str(srec.get("name", "")) + ":ribbon")
	_check(want_mesh == 87 and got_mesh == want_mesh,
		"Wave-3 slice: all %d authored mesh renderers carried with mesh+scale (got %d)" % [
			want_mesh,
			got_mesh,
		])
	_check(want_ribbon == 35 and got_ribbon == want_ribbon,
		"Wave-3 slice: all %d authored ribbon renderers carried with material (got %d)" % [
			want_ribbon,
			got_ribbon,
		])
	_check(
		payload_bad.is_empty(),
		"Wave-3 slice: carried mesh/ribbon payload well-formed (bad=%s)" % str(payload_bad),
	)
	_check(str(NiagaraLibrary.renderer_fallback("mesh").get("handling", "")) == "authored_mesh" \
		and str(NiagaraLibrary.renderer_fallback("ribbon").get("handling", "")) == "billboard",
		"mesh is honoured as the authored mesh; ribbon trail remains a recorded billboard fallback")

	print("R1_NIAGARA %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 1)
