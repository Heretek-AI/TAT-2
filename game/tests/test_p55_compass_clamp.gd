extends SceneTree
## P5-5 compass POI edge-clamping regression (audit 02 row 499).
##
## Authored (extracted/json/UI/Compass/BPUI_Compass.json): CompassSizeBox
## 2500x114 scrolling strip with a full-rect POIContainer — POIs pin to the
## nearer strip edge when behind the player. HEAD dropped every POI beyond
## the ±85° cone (`if absf(angle_rad) > deg_to_rad(85.0): continue`), so a
## behind-player objective/ping vanished from the compass. The port keeps the
## ±85° normaliser but clamps it to [-1, 1]: behind POIs pin to the edge.
##
## Pins, headlessly (no renderer):
##   P5-5.1/2  the 85° drop is gone, the clamp normaliser is kept (source)
##   P5-5.3    front + behind + left + right pings all stay visible (no drop)
##   P5-5.4/5  front centred, side/behind pinned to the strip edges
##   P5-5.6    heading rotates with yaw (N/E/S/W, not a fixed label)
##   P5-5.7    POI layout follows a 180° yaw turn (compass rotates, not fixed)
##   P5-5.8    no internal ids leak onto compass labels (authored names only)
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_p55_compass_clamp.gd

const HUD_PATH := "res://src/ui/hud.gd"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _wait(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _pool_x(hud: CanvasLayer) -> Array:
	var out: Array = []
	var pool: Array = hud.get("_compass_poi_pool") as Array
	for n: Variant in pool:
		var tr: TextureRect = n as TextureRect
		if tr != null and tr.visible:
			out.append(tr.position.x)
	return out


func _no_internal_ids(texts: Array) -> bool:
	for t_v: Variant in texts:
		var t: String = str(t_v)
		if t.find("Mission.") >= 0 or t.find("THIEVES_DEN") >= 0 \
				or t.find("GUILDHALL") >= 0 or t.find("OLD_MANOR") >= 0:
			return false
	return true


func _initialize() -> void:
	await process_frame
	# --- Source pins: drop gone, clamp kept --------------------------------
	var src: String = FileAccess.get_file_as_string(HUD_PATH)
	_check(src.find("if absf(angle_rad) > deg_to_rad(85.0):") < 0,
		"P5-5.1 no ±85° POI drop in hud.gd (behind POIs clamp, never vanish)",
		"P5-5.1 the 85° POI drop is still in hud.gd")
	_check(src.find("clampf(angle_rad / deg_to_rad(85.0), -1.0, 1.0)") >= 0,
		"P5-5.2 the ±85° normaliser with edge clamp is kept",
		"P5-5.2 clamp normaliser missing from hud.gd")

	# --- Live HUD: pings around the player ----------------------------------
	var hud_scr: GDScript = load(HUD_PATH) as GDScript
	var hud: CanvasLayer = hud_scr.new() as CanvasLayer
	root.add_child(hud)
	await _wait(3)
	var player := Node3D.new()
	root.add_child(player)
	await process_frame
	var teal := Color(0.45, 0.95, 0.92)
	hud.call("_add_ping", Vector3(0, 0, -10), "FRONT", teal)
	hud.call("_add_ping", Vector3(0, 0, 10), "BEHIND", teal)
	hud.call("_add_ping", Vector3(-10, 0, 0), "LEFT", teal)
	hud.call("_add_ping", Vector3(10, 0, 0), "RIGHT", teal)
	hud.call("_update_compass_pois", player)
	await process_frame
	var shown: Array = _pool_x(hud)
	shown.sort()
	_check(shown.size() == 4,
		"P5-5.3 all four POIs stay visible, including behind (none dropped)",
		"P5-5.3 visible POI markers = %d (want 4)" % shown.size())
	var front_ok: bool = false
	var left_ok: bool = false
	var right_ok: bool = false
	for x_v: Variant in shown:
		var x: float = float(x_v)
		if absf(x - 281.0) < 30.0:
			front_ok = true
		if x <= 45.0:
			left_ok = true
		if x >= 517.0:
			right_ok = true
	_check(front_ok,
		"P5-5.4 front POI sits at strip centre (~281 px)",
		"P5-5.4 no centred marker, x = %s" % str(shown))
	_check(left_ok and right_ok,
		"P5-5.5 side/behind POIs pin to the strip edges (clamped, off-cone kept)",
		"P5-5.5 edge pins missing, x = %s" % str(shown))

	# --- Rotation: heading + POI layout follow player yaw -------------------
	var h0: String = str(hud.call("update_compass_heading", 0.0))
	var h90: String = str(hud.call("update_compass_heading", 90.0))
	var h180: String = str(hud.call("update_compass_heading", 180.0))
	var h270: String = str(hud.call("update_compass_heading", 270.0))
	var heading_lbl: Label = hud.get("compass_lbl") as Label
	_check(h0 == "N" and h90 == "E" and h180 == "S" and h270 == "W" \
			and heading_lbl != null and heading_lbl.text == "W" \
			and heading_lbl.text.length() <= 2,
		"P5-5.6 heading rotates with yaw (0/90/180/270 -> N/E/S/W)",
		"P5-5.6 heading mapping wrong: 0=%s 90=%s 180=%s 270=%s label=%s" % [
			h0, h90, h180, h270,
			heading_lbl.text if heading_lbl != null else "<null>"])
	# Pool index 0 is the FRONT ping (pool order follows _active_pings order):
	# centred while ahead, pinned to the edge once the 180° turn puts it
	# behind the player. Index 1 (BEHIND ping) mirrors it into the centre.
	var pool: Array = hud.get("_compass_poi_pool") as Array
	var front0: float = (pool[0] as TextureRect).position.x if pool.size() > 0 else -1.0
	player.rotation.y = PI
	hud.call("_update_compass_pois", player)
	await process_frame
	var front1: float = (pool[0] as TextureRect).position.x if pool.size() > 0 else -1.0
	var behind1: float = (pool[1] as TextureRect).position.x if pool.size() > 1 else -1.0
	_check(absf(front0 - 281.0) < 30.0 and absf(front1 - 281.0) > 200.0 \
			and absf(behind1 - 281.0) < 30.0,
		"P5-5.7 POI layout follows the 180° yaw turn (front %.0f -> edge %.0f, behind -> centre %.0f)" % [
			front0, front1, behind1],
		"P5-5.7 layout did not rotate: front %.1f -> %.1f, behind -> %.1f" % [
			front0, front1, behind1])

	# --- No internal ids on compass labels -----------------------------------
	var label_texts: Array = [heading_lbl.text if heading_lbl != null else ""]
	for t: String in hud.call("knockout_poi_texts") as PackedStringArray:
		label_texts.append(t)
	_check(_no_internal_ids(label_texts),
		"P5-5.8 compass labels carry no internal ids (%s)" % str(label_texts),
		"P5-5.8 internal id leak on compass: %s" % str(label_texts))

	player.queue_free()
	hud.queue_free()
	await _wait(2)
	print("P5_55_COMPASS_CLAMP_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)
