extends SceneTree
## The four tier 1 houses: sculpted models (assets/models/house1_*.res) that stand in their yards, inside the plot,
## and work turned, mirrored, see-through and from far away.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


## How much room a surface encloses, seen from outside: negative when its faces point inward (Godot winds clockwise).
func volume(mesh: ArrayMesh, k: int) -> float:
	var a := mesh.surface_get_arrays(k)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var sum := 0.0
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, ix.size(), 3):
		sum += v[ix[i]].dot(v[ix[i + 2]].cross(v[ix[i + 1]])) / 6.0
	return sum


func _init() -> void:
	var w := World.new()
	w.load_types()
	var plot := w.plot_size("house")
	for look in 4:
		var m := Models.building("house", 1, look, false, plot)
		var mesh: ArrayMesh = m["mesh"]
		check(mesh.get_surface_count() in [2, 3], "look %d: the yard and the sculpted house" % look)
		var box := mesh.get_aabb()
		check(box.position.x > -plot.x * 0.5 - 0.06 and box.end.x < plot.x * 0.5 + 0.06, "look %d stays on its plot, left and right: %s" % [look, box])
		check(box.position.z > -plot.y * 0.5 - 0.06 and box.end.z < plot.y * 0.5 + 0.06, "look %d stays on its plot, front and back: %s" % [look, box])
		check(box.position.y < -0.04, "look %d goes into the ground, for slopes" % look)
		check(box.end.y > 1.0 and box.end.y < 2.2, "look %d is as tall as a hut: %.2f" % [look, box.end.y])
		var skin: ShaderMaterial = mesh.surface_get_material(mesh.get_surface_count() - 1)
		for part in ["looks", "turns", "ramps"]:
			check(skin.get_shader_parameter(part) is Texture2D, "look %d has its %s" % [look, part])
		check(skin.get_shader_parameter("looks").get_image().has_mipmaps(), "look %d has small versions of its skin" % look)
		var arrays := mesh.surface_get_arrays(mesh.get_surface_count() - 1)
		check(arrays[Mesh.ARRAY_COLOR].size() == arrays[Mesh.ARRAY_VERTEX].size(), "look %d has plain colours for the see-through preview" % look)
		check(not mesh.get_meta("lods").get(mesh.get_surface_count() - 1, {}).is_empty(), "look %d has simpler versions for far away" % look)
		check(volume(mesh, mesh.get_surface_count() - 1) > 0.5, "look %d faces outward" % look)
		# whoever sweeps there walks half a step to both sides of the spot: never into the house
		var spot: Vector3 = m["spot"]
		for x in [-0.5, 0.0, 0.5]:
			var feet := Rect2(spot.x + x - 0.07, spot.z - 0.07, 0.14, 0.14)
			var hit := false
			for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				hit = hit or (p.y > 0.08 and p.y < 0.5 and feet.has_point(Vector2(p.x, p.z)))
			check(not hit, "look %d: the sweeper's way is clear at %.1f" % [look, x])
		var turned := Models.building("house", 1, look, true, plot)
		var other: ArrayMesh = turned["mesh"]
		check(is_equal_approx(other.get_aabb().position.x, -box.end.x), "look %d mirrored" % look)
		check(volume(other, other.get_surface_count() - 1) > 0.5, "look %d mirrored still faces outward" % look)
		check(other.surface_get_material(mesh.get_surface_count() - 1).get_shader_parameter("flip") == -1.0 and skin.get_shader_parameter("flip") != -1.0, "only the mirrored look %d has the mirrored skin" % look)
		check(other.surface_get_material(0) == mesh.surface_get_material(0), "look %d: the yard keeps the common material" % look)
		check(not other.get_meta("lods").get(mesh.get_surface_count() - 1, {}).is_empty(), "look %d mirrored has simpler versions too" % look)
	print("houses: %d failures" % failures)
	quit(1 if failures else 0)
