class_name MenuCloth
extends RefCounted
## Minimal honest menu-cloth consumer for the startscreen tarps (T05-10/A05).
## Steam: /Game/ClothSimulation/BP_PhysicalCloth
## (extracted/json/ClothSimulation/BP_PhysicalCloth.json) places
## BP_PhysicalCloth_C actors whose TarpMesh SkeletalMeshComponent points at
## /Game/ClothSimulation/SKM_TarpA (TickInterval 0.04, TG_PostPhysics);
## /Game/ClothSimulation/SKM_TarpA/B/C carry ChaosClothConfig +
## ChaosClothSharedSimConfig + ClothingAssetCommon PhysicalMeshData via
## skeleton_package /Game/ClothSimulation/SK_TarpA/B/C. All authored
## InverseMasses are 0.0 (A 599 / B 542 / C 744) and every
## SelfCollisionVertexSet is empty, so authored pinning makes the shipped
## meshes static drapes. No gravity/wind/collision/density default is
## invented: absent fields stay absent, and a missing physical_mesh yields
## an empty state with placements untouched.


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C meshes{} records normalised
## from ChaosClothConfig/ChaosClothSharedSimConfig/ClothingAssetCommon
## (extracted/json/ClothSimulation/SKM_TarpA.json et al., skeleton_package
## SK_TarpA/B/C). Returns doc.meshes[mesh_path], or {} when absent.
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C meshes{}
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func mesh_record(doc: Dictionary, mesh_path: String) -> Dictionary:
	var meshes_v: Variant = doc.get("meshes", {})
	if meshes_v is Dictionary:
		var rec_v: Variant = (meshes_v as Dictionary).get(mesh_path, {})
		if rec_v is Dictionary:
			return rec_v as Dictionary
	return {}


## Steam: /Game/ClothSimulation/BP_PhysicalCloth TarpMesh component
## (extracted/json/ClothSimulation/BP_PhysicalCloth.json, TG_PostPhysics).
## Returns the TarpMesh component dict of blueprints[0], or {} when absent.
## Steam: /Game/ClothSimulation/BP_PhysicalCloth TarpMesh
## (extracted/json/ClothSimulation/BP_PhysicalCloth.json)
static func _tarp_component(doc: Dictionary) -> Dictionary:
	var bps_v: Variant = doc.get("blueprints", [])
	if not (bps_v is Array) or (bps_v as Array).is_empty():
		return {}
	var bp_v: Variant = (bps_v as Array)[0]
	if not (bp_v is Dictionary):
		return {}
	var comps_v: Variant = (bp_v as Dictionary).get("components", [])
	if not (comps_v is Array):
		return {}
	for comp_v: Variant in comps_v as Array:
		if comp_v is Dictionary:
			var comp: Dictionary = comp_v as Dictionary
			if str(comp.get("variable_name", "")) == "TarpMesh":
				return comp
	return {}


## Steam: /Game/ClothSimulation/BP_PhysicalCloth TarpMesh TickInterval
## (extracted/json/ClothSimulation/BP_PhysicalCloth.json). Authored 0.04s;
## absent component/field binds 0.0 (never an invented cadence).
## Steam: /Game/ClothSimulation/BP_PhysicalCloth TarpMesh TickInterval
## (extracted/json/ClothSimulation/BP_PhysicalCloth.json)
static func tick_interval(doc: Dictionary) -> float:
	return float(_tarp_component(doc).get("tick_interval", 0.0))


## Steam: /Game/ClothSimulation/BP_PhysicalCloth TarpMesh SkeletalMesh
## (extracted/json/ClothSimulation/BP_PhysicalCloth.json) ->
## /Game/ClothSimulation/SKM_TarpA (skeleton_package SK_TarpA). The drape
## mesh the menu renders for cloth-only placements; "" when unauthored.
## Steam: /Game/ClothSimulation/BP_PhysicalCloth TarpMesh SkeletalMesh
## (extracted/json/ClothSimulation/BP_PhysicalCloth.json)
static func drape_mesh_path(doc: Dictionary) -> String:
	return str(_tarp_component(doc).get("skeletal_mesh", ""))


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ChaosClothSharedSimConfig
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.). Authored
## MaxIterationCount (1 on all three); absent config binds 0 iterations.
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ChaosClothSharedSimConfig
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func _iterations_of(mesh_rec: Dictionary) -> int:
	var shared_v: Variant = mesh_rec.get("shared_sim_config", {})
	if shared_v is Dictionary:
		return int((shared_v as Dictionary).get("MaxIterationCount", 0))
	return 0


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ChaosClothConfig
## (extracted/json/ClothSimulation/SKM_TarpA/B/C.json: A/B
## SelfCollisionThickness 1.0, C Density 35.0 and no SelfCollisionThickness).
## Base state carries iterations plus only authored thickness/density keys;
## absent fields stay absent (no invented defaults).
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ChaosClothConfig
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func _base_state(mesh_rec: Dictionary) -> Dictionary:
	var state: Dictionary = {
		"positions": PackedVector3Array(),
		"previous": PackedVector3Array(),
		"inv_mass": PackedFloat32Array(),
		"edges": PackedInt32Array(),
		"rest": PackedFloat32Array(),
		"iterations": _iterations_of(mesh_rec),
		"tick_interval": 0.0,
		"accumulator": 0.0,
		"self_collision_vertex_set": PackedInt32Array(),
	}
	var cfg_v: Variant = mesh_rec.get("cloth_config", {})
	if cfg_v is Dictionary:
		var cfg: Dictionary = cfg_v as Dictionary
		if cfg.has("CollisionThickness"):
			state["collision_thickness_cm"] = float(cfg["CollisionThickness"])
		if cfg.has("SelfCollisionThickness"):
			var thick: float = float(cfg["SelfCollisionThickness"])
			state["self_collision_thickness_cm"] = thick
		if cfg.has("Density"):
			state["density"] = float(cfg["Density"])
	return state


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ClothingAssetCommon
## PhysicalMeshData Vertices (extracted/json/ClothSimulation/SKM_Tarp*.json,
## skeleton_package SK_TarpA/B/C). [X, Y, Z] cm arrays only; anything else
## is invalid and produces the empty state.
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ClothingAssetCommon
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func _valid_vertex(v: Variant) -> bool:
	if v is Array:
		var a: Array = v as Array
		if a.size() < 3:
			return false
		return a[0] is float or a[0] is int
	return false


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ClothingAssetCommon
## PhysicalMeshData Vertices in UE cm (x fwd, y right, z up). Converts to
## Godot metres as Vector3(x, z, -y) / 100.0; dict {X,Y,Z} also accepted.
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ClothingAssetCommon
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func _vertex_to_vec3(v: Variant) -> Vector3:
	if v is Dictionary:
		var d: Dictionary = v as Dictionary
		var x := float(d.get("X", 0.0))
		var y := float(d.get("Y", 0.0))
		var z := float(d.get("Z", 0.0))
		return Vector3(x, z, -y) / 100.0
	if v is Array and (v as Array).size() >= 3:
		var a: Array = v as Array
		return Vector3(float(a[0]), float(a[2]), -float(a[1])) / 100.0
	return Vector3.ZERO


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ClothingAssetCommon
## PhysicalMeshData Indices (extracted/json/ClothSimulation/SKM_Tarp*.json).
## Deduped triangle-edge pairs (flat PackedInt32Array) with rest lengths
## (PackedFloat32Array, metres) between converted vertices. Out-of-range
## indices are skipped, never clamped into an invented mesh.
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C PhysicalMeshData edges
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func _build_edges(
	positions: PackedVector3Array, indices_v: Variant
) -> Dictionary:
	var edges := PackedInt32Array()
	var rest := PackedFloat32Array()
	var seen: Dictionary = {}
	var n: int = positions.size()
	if not (indices_v is Array):
		return { "edges": edges, "rest": rest }
	var idx: Array = indices_v as Array
	var tri_end: int = idx.size() - (idx.size() % 3)
	for t: int in range(0, tri_end, 3):
		var tri: Array = [int(idx[t]), int(idx[t + 1]), int(idx[t + 2])]
		for e: int in range(3):
			var a: int = tri[e]
			var b: int = tri[(e + 1) % 3]
			if a < 0 or b < 0 or a >= n or b >= n or a == b:
				continue
			var lo: int = mini(a, b)
			var hi: int = maxi(a, b)
			var key: int = lo * n + hi
			if seen.has(key):
				continue
			seen[key] = true
			edges.append(a)
			edges.append(b)
			rest.append(positions[a].distance_to(positions[b]))
	return { "edges": edges, "rest": rest }


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ClothingAssetCommon
## PhysicalMeshData (vertices/indices/inverse_masses/
## self_collision_vertex_set, extracted/json/ClothSimulation/SKM_Tarp*.json,
## skeleton_package SK_TarpA/B/C) + ChaosClothSharedSimConfig
## MaxIterationCount. Builds the verlet state; absent/invalid physical_mesh
## (or inverse-mass count mismatch) yields the empty state (no positions).
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C PhysicalMeshData positions
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func make_state(mesh_rec: Dictionary) -> Dictionary:
	var state: Dictionary = _base_state(mesh_rec)
	var phys_v: Variant = mesh_rec.get("physical_mesh", null)
	if not (phys_v is Dictionary):
		return state
	var phys: Dictionary = phys_v as Dictionary
	var verts_v: Variant = phys.get("vertices", [])
	var inv_v: Variant = phys.get("inverse_masses", [])
	if not (verts_v is Array) or (verts_v as Array).is_empty():
		return state
	if not (inv_v is Array) or (inv_v as Array).size() != (verts_v as Array).size():
		return state
	var verts: Array = verts_v as Array
	var positions := PackedVector3Array()
	var inv_mass := PackedFloat32Array()
	for i: int in verts.size():
		var v: Variant = verts[i]
		var ok_array: bool = _valid_vertex(v)
		var ok_dict: bool = v is Dictionary
		if not ok_array and not ok_dict:
			return _base_state(mesh_rec)
		positions.append(_vertex_to_vec3(v))
		inv_mass.append(float((inv_v as Array)[i]))
	var built: Dictionary = _build_edges(positions, phys.get("indices", []))
	var sc_v: Variant = phys.get("self_collision_vertex_set", [])
	var sc_set := PackedInt32Array()
	if sc_v is Array:
		for item: Variant in sc_v as Array:
			sc_set.append(int(item))
	state["positions"] = positions
	state["previous"] = positions.duplicate()
	state["inv_mass"] = inv_mass
	state["edges"] = built["edges"]
	state["rest"] = built["rest"]
	state["self_collision_vertex_set"] = sc_set
	return state


## Steam: generated cloth state from /Game/ClothSimulation/SKM_TarpA|B|C
## PhysicalMeshData (extracted/json/ClothSimulation/SKM_Tarp*.json; state
## may carry plain Arrays or Packed*Arrays after caller edits). Normalises
## any of those to a plain Array for in-place solver edits.
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C records (extracted/json/ClothSimulation/SKM_TarpA.json
## et al.)
static func _as_array(v: Variant) -> Array:
	var out: Array = []
	if (
		v is Array
		or v is PackedVector3Array
		or v is PackedFloat32Array
		or v is PackedInt32Array
	):
		for item: Variant in v:
			out.append(item)
	return out


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C PhysicalMeshData positions
## converted cm-to-m in make_state (extracted/json/ClothSimulation/
## SKM_Tarp*.json, skeleton_package SK_TarpA/B/C). Packs solver positions
## back to PackedVector3Array for the state dict (COW-safe writeback).
## Port-only: vec3 packing helper for port solver state
static func _pack_vec3(arr: Array) -> PackedVector3Array:
	var packed := PackedVector3Array()
	for item: Variant in arr:
		packed.append(item as Vector3)
	return packed


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C PhysicalMeshData edge rest
## lengths in metres from triangle Indices (extracted/json/ClothSimulation/
## SKM_Tarp*.json). One simultaneous (Jacobi) distance-constraint pass
## weighted by inverse mass: corrections from the pass-start snapshot
## split w1/(w1+w2) / w2/(w1+w2) and accumulate before applying, so no
## edge in the pass is undone by a later edge; pinned ends never move.
## Port-only: verlet edge solver (port simulation; authored ChaosCloth config consumed above)
static func _solve_edges(
	positions: Array, inv: Array, edges: Array, rest: Array
) -> void:
	var snapshot: Array = positions.duplicate()
	var accum: Array = []
	accum.resize(positions.size())
	for k: int in positions.size():
		accum[k] = Vector3.ZERO
	var pairs: int = edges.size() / 2
	for e: int in range(pairs):
		if e >= rest.size():
			break
		var i: int = int(edges[e * 2])
		var j: int = int(edges[e * 2 + 1])
		if i < 0 or j < 0 or i >= positions.size() or j >= positions.size():
			continue
		var w1: float = float(inv[i]) if i < inv.size() else 0.0
		var w2: float = float(inv[j]) if j < inv.size() else 0.0
		var wsum: float = w1 + w2
		if wsum <= 0.0:
			continue
		var pi: Vector3 = snapshot[i]
		var pj: Vector3 = snapshot[j]
		var delta: Vector3 = pj - pi
		var dist: float = delta.length()
		if dist <= 0.0:
			continue
		var corr: Vector3 = delta * ((dist - float(rest[e])) / dist)
		accum[i] = (accum[i] as Vector3) + corr * (w1 / wsum)
		accum[j] = (accum[j] as Vector3) - corr * (w2 / wsum)
	for k: int in positions.size():
		positions[k] = (positions[k] as Vector3) + (accum[k] as Vector3)


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ChaosClothSharedSimConfig
## MaxIterationCount (1 on all three, extracted/json/ClothSimulation/
## SKM_Tarp*.json). Plain verlet (factor 1.0, no invented damping): free
## particles integrate accel*dt*dt, pinned (inv_mass 0) never move, then
## `iterations` authored constraint passes run. dt<=0 is a no-op.
## Port-only: solver step driver (cadence authored: TickInterval 0.04; integrator port-only)
static func step(state: Dictionary, accel: Vector3, dt: float) -> void:
	if dt <= 0.0 or state.is_empty():
		return
	var positions: Array = _as_array(state.get("positions", []))
	if positions.is_empty():
		return
	var previous: Array = _as_array(state.get("previous", []))
	if previous.size() != positions.size():
		previous = positions.duplicate()
	var inv: Array = _as_array(state.get("inv_mass", []))
	var edges: Array = _as_array(state.get("edges", []))
	var rest: Array = _as_array(state.get("rest", []))
	var iterations: int = int(state.get("iterations", 0))
	var dt2: float = dt * dt
	for i: int in positions.size():
		var w: float = float(inv[i]) if i < inv.size() else 0.0
		var pos: Vector3 = positions[i]
		if w <= 0.0:
			previous[i] = pos
			continue
		var prev: Vector3 = previous[i]
		previous[i] = pos
		positions[i] = pos + (pos - prev) + accel * dt2
	for _pass: int in iterations:
		_solve_edges(positions, inv, edges, rest)
	state["positions"] = _pack_vec3(positions)
	state["previous"] = _pack_vec3(previous)


## Steam: /Game/ClothSimulation/BP_PhysicalCloth TarpMesh TickInterval
## 0.04 @ TG_PostPhysics (extracted/json/ClothSimulation/
## BP_PhysicalCloth.json). Fixed-tick accumulator: frame_dt is consumed in
## authored tick_interval steps only; tick_interval<=0 or frame_dt<=0
## returns 0 steps. Returns the number of solver steps run.
## Port-only: solver advance driver (integrator port-only)
static func advance(state: Dictionary, frame_dt: float, accel: Vector3) -> int:
	var tick: float = float(state.get("tick_interval", 0.0))
	if tick <= 0.0 or frame_dt <= 0.0 or state.is_empty():
		return 0
	var acc: float = float(state.get("accumulator", 0.0)) + frame_dt
	var count: int = 0
	while acc >= tick:
		step(state, accel, tick)
		acc -= tick
		count += 1
	state["accumulator"] = acc
	return count


## Steam: /Game/ClothSimulation/SKM_TarpA|B|C ClothingAssetCommon
## PhysicalMeshData InverseMasses (extracted/json/ClothSimulation/
## SKM_Tarp*.json). Counts pinned particles (inv_mass == 0.0); shipped
## A/B/C are fully pinned (599/542/744).
## Steam: /Game/ClothSimulation/SKM_TarpA|B|C inv-mass=0 pins
## (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func pinned_count(state: Dictionary) -> int:
	var n: int = 0
	for w: Variant in _as_array(state.get("inv_mass", [])):
		if float(w) == 0.0:
			n += 1
	return n


## Steam: BeautifulCorner_Startscreen_P actors[] BP_PhysicalCloth_C
## placements (/Game/ClothSimulation/BP_PhysicalCloth) minus meshes[]
## entries whose mesh path contains SM_Tarp at the same pos (<0.01 m): 12
## authored, 3 coincide exactly with SM_Tarp statics, leaving 9 cloth-only.
## Port-only: placement validity predicate
static func _pos_valid(v: Variant) -> bool:
	if v is Array:
		var a: Array = v as Array
		return a.size() >= 3
	return false


## Steam: BeautifulCorner_Startscreen_P actors[]/meshes[] pos arrays
## (already Godot metres in the .tatlevel.json). Reads [x, y, z] as Vector3.
## Port-only: placement vec3 helper
static func _pos_vec3(v: Variant) -> Vector3:
	var a: Array = v as Array
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Steam: BeautifulCorner_Startscreen_P (BeautifulCorner_Startscreen_P.
## tatlevel.json actors[] class BP_PhysicalCloth_C; meshes[] SM_Tarp*).
## Returns cloth-only actor dicts: BP_PhysicalCloth_C actors whose pos does
## not coincide (<0.01 m) with any SM_Tarp mesh placement.
## Steam: BeautifulCorner_Startscreen_P BP_PhysicalCloth_C placements (generated tatlevel;
## BP_PhysicalCloth in extracted/json/ClothSimulation/BP_PhysicalCloth.json)
static func cloth_only_placements(level: Dictionary) -> Array:
	var tarp_pos: Array[Vector3] = []
	var meshes_v: Variant = level.get("meshes", [])
	if meshes_v is Array:
		for m_v: Variant in meshes_v as Array:
			if not (m_v is Dictionary):
				continue
			var md: Dictionary = m_v as Dictionary
			if str(md.get("mesh", "")).find("SM_Tarp") < 0:
				continue
			var mp: Variant = md.get("pos", [])
			if _pos_valid(mp):
				tarp_pos.append(_pos_vec3(mp))
	var out: Array = []
	var actors_v: Variant = level.get("actors", [])
	if not (actors_v is Array):
		return out
	for a_v: Variant in actors_v as Array:
		if not (a_v is Dictionary):
			continue
		var actor: Dictionary = a_v as Dictionary
		if str(actor.get("class", "")) != "BP_PhysicalCloth_C":
			continue
		var coincide: bool = false
		var ap: Variant = actor.get("pos", [])
		if _pos_valid(ap):
			var av: Vector3 = _pos_vec3(ap)
			for tp: Vector3 in tarp_pos:
				if av.distance_to(tp) < 0.01:
					coincide = true
					break
		if not coincide:
			out.append(actor)
	return out
