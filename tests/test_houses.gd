extends SceneTree
## The eight houses of tier 1 and of tier 2, each with three yards (scripts/models/grown/house1.gd, house2.gd): each its own look, on its plot, into the ground for slopes,
## a clear way for whoever sweeps there, and working mirrored and from far away.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	var w := World.new()
	w.load_types()
	var plot := w.plot_size("house")
	for tier in [1, 2]:
		var seen := {}
		for look in Models.SHAPES * 3:
			var m := Models.building("house", tier, look, false, plot)
			var mesh: ArrayMesh = m["mesh"]
			var box := mesh.get_aabb()
			check(box.position.x > -plot.x * 0.5 - 0.1 and box.end.x < plot.x * 0.5 + 0.1, "tier %d look %d stays on its plot, left and right: %s" % [tier, look, box])
			check(box.position.z > -plot.y * 0.5 - 0.1 and box.end.z < plot.y * 0.5 + 0.1, "tier %d look %d stays on its plot, front and back: %s" % [tier, look, box])
			check(box.position.y < -0.04, "tier %d look %d goes into the ground, for slopes" % [tier, look])
			check(box.end.y > 1.0 and box.end.y < 3.1, "tier %d look %d is as tall as a small house: %.2f" % [tier, look, box.end.y])
			var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			seen[hash([verts, mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX] if mesh.get_surface_count() > 1 else null])] = true
			# whoever sweeps there walks half a step to both sides of the spot: never into anything
			var spot: Vector3 = m["spot"]
			for x in [-0.5, 0.0, 0.5]:
				var feet := Rect2(spot.x + x - 0.07, spot.z - 0.07, 0.14, 0.14)
				var hit := false
				for p in verts:
					hit = hit or (p.y > 0.08 and p.y < 0.5 and feet.has_point(Vector2(p.x, p.z)))
				check(not hit, "tier %d look %d: the sweeper's way is clear at %.1f" % [tier, look, x])
			var other: ArrayMesh = Models.building("house", tier, look, true, plot)["mesh"]
			for of: ArrayMesh in [mesh, other]:  # what the engine itself has, not what we noted
				check(not RenderingServer.mesh_get_surface(of.get_rid(), 0).get("lods", []).is_empty(), "tier %d look %d has simpler versions for far away%s" % [tier, look, " mirrored" if of == other else ""])
			check(is_equal_approx(other.get_aabb().position.x, -box.end.x), "tier %d look %d mirrored" % [tier, look])
		check(seen.size() == Models.SHAPES * 3, "%d different houses at tier %d" % [seen.size(), tier])
		# the colours: every dress of a shape has its own, and the meshes keep their simpler versions
		for shape in Models.SHAPES:
			var paints := {}
			for dress in Models.DRESSES:
				var m: ArrayMesh = Models.building("house", tier, shape + dress * Models.SHAPES, false, plot)["mesh"]
				paints[hash((m.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())] = true
				check(not RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []).is_empty(), "dress %d has simpler versions" % dress)
			check(paints.size() == Models.DRESSES, "tier %d shape %d: %d paints" % [tier, shape, paints.size()])
	# a town of them: hardly ever the same twice side by side, and the same town each time
	var same := 0
	var all := {}
	for x in 40:
		for y in 40:
			var look := Models.look_at(Vector2i(100 + x * 2, 60 + y * 2))
			all[look] = true
			same += 1 if look[0] == Models.look_at(Vector2i(102 + x * 2, 60 + y * 2))[0] else 0
			check(look == Models.look_at(Vector2i(100 + x * 2, 60 + y * 2)), "a house keeps its look")
	check(all.size() > 90, "%d of 120 looks in a big town" % all.size())
	check(same < 20, "neighbours differ: %d of 1600 are the same" % same)
	print("houses: %d failure(s)" % failures)
	quit(1 if failures else 0)
