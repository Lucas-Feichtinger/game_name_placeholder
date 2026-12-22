extends SceneTree
## The new tier 1 models: they build, stay on their plot, and are made of many small pieces.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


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
			check(not mesh.get_meta("lods", {}).is_empty(), "%s has a simpler version for far away" % id)
			for k in mesh.get_surface_count():
				for v: Vector3 in mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
					if not v.is_finite():
						check(false, "%s has a broken corner" % id)
						break
	print("grown: %d failure(s)" % failures)
	quit(1 if failures else 0)
