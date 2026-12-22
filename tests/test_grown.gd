extends SceneTree
## The new tier 1 models: they build, stay on their plot, and are made of many small pieces.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


## Which part of the solid triangles, in the full shape and in every far one, turn their front to where their light says.
func _faces_out(mesh: ArrayMesh) -> float:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var cards: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var least := 1.0
	var lists: Array = [a[Mesh.ARRAY_INDEX]]
	lists.append_array(mesh.get_meta("lods")[0].values())
	for list: PackedInt32Array in lists:
		var all := 0
		var right := 0
		for i in range(0, list.size(), 3):
			if cards[list[i]].x > 0.0:
				continue
			var out := (v[list[i + 2]] - v[list[i]]).cross(v[list[i + 1]] - v[list[i]])
			if out.length() > 0.0001:
				all += 1
				right += 1 if out.dot(n[list[i]] + n[list[i + 1]] + n[list[i + 2]]) > 0.0 else 0
		least = minf(least, float(right) / maxi(all, 1))
	return least


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var w := World.new()
	w.load_types()
	for id in ["olivegrove", "fishery", "lumberjack", "storehouse", "warehouse", "temple", "house"]:
		var plot := w.plot_size(id)
		var model: String = w.types[id]["model"]
		var looks := 4 if id == "house" else 1
		for look in looks:
			var m: Dictionary = Models.building(model, 1, look, false, plot)
			var mesh: ArrayMesh = m["mesh"]
			var n := 0
			for k in mesh.get_surface_count():
				n += mesh.surface_get_array_len(k) / 3
			check(n > 400, "%s look %d has many pieces: %d" % [id, look, n])
			var box := mesh.get_aabb()
			box.position -= Vector3(Models.off_middle(w.types[id]["footprint"]).x, 0, Models.off_middle(w.types[id]["footprint"]).y)
			var slack := 0.2 if id == "fishery" else 0.08
			check(box.position.x > -plot.x * 0.5 - slack and box.end.x < plot.x * 0.5 + slack, "%s stays left-right: %s plot %s" % [id, box, plot])
			check(box.position.z > -plot.y * 0.5 - slack and box.end.z < plot.y * 0.5 + slack, "%s stays front-back: %s" % [id, box])
			check(m["spot"] is Vector3, "%s has a work spot" % id)
			var twin: ArrayMesh = Models.building(model, 1, look, true, plot)["mesh"]
			for of: ArrayMesh in [mesh, twin]:  # what the engine itself has, not what we noted
				var far: Array = RenderingServer.mesh_get_surface(of.get_rid(), 0).get("lods", [])
				check(not far.is_empty(), "%s look %d has simpler versions for far away%s" % [id, look, " mirrored" if of == twin else ""])
				check(_faces_out(of) > 0.9, "%s look %d: its faces look the way they are lit%s" % [id, look, " mirrored" if of == twin else ""])
			for k in mesh.get_surface_count():
				for v: Vector3 in mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
					if not v.is_finite():
						check(false, "%s has a broken corner" % id)
						break
	print("grown: %d failure(s)" % failures)
	quit(1 if failures else 0)
