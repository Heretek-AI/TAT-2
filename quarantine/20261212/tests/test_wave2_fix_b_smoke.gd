extends Node
## Wave-2 Lane B helper: minimal mission-group smoke provider for
## test_wave2_fix_b.gd. A 5 m test box around the origin; segments crossing it
## report blocked. Kept separate so the suite file stays a single SceneTree
## script (inner classes cannot extend Node for set_script use).


func is_blocked_by_smoke(a: Vector3, b: Vector3) -> bool:
	var mn := Vector3(-2.5, -2.5, -2.5)
	var mx := Vector3(2.5, 2.5, 2.5)
	return _hits(a, b, mn, mx)


func _hits(a: Vector3, b: Vector3, mn: Vector3, mx: Vector3) -> bool:
	var t_min: float = 0.0
	var t_max: float = 1.0
	var origins: Array[float] = [a.x, a.y, a.z]
	var ends: Array[float] = [b.x, b.y, b.z]
	var mins: Array[float] = [mn.x, mn.y, mn.z]
	var maxs: Array[float] = [mx.x, mx.y, mx.z]
	for i: int in range(3):
		var d: float = ends[i] - origins[i]
		if absf(d) < 0.000001:
			if origins[i] < mins[i] or origins[i] > maxs[i]:
				return false
		else:
			var t0: float = (mins[i] - origins[i]) / d
			var t1: float = (maxs[i] - origins[i]) / d
			if t0 > t1:
				var tmp: float = t0
				t0 = t1
				t1 = tmp
			t_min = maxf(t_min, t0)
			t_max = minf(t_max, t1)
			if t_min > t_max:
				return false
	return true
