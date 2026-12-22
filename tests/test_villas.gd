extends SceneTree
## Tier 3 houses side by side join into villas of up to four (World.join_villas, scripts/models/grown/house3.gd).

var failures := 0
var w: World


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func house(x: int, y: int, tier := 3, rot := 0) -> Dictionary:
	var at := Vector2i(x, y)
	if rot == 1:
		at += Vector2i(1, 0)  # turned, its first tile is another corner
	var b := w.place("house", at, rot)
	b["tier"] = tier
	return b


func field() -> void:
	w = World.new()
	w.load_types()
	w.fill(40, 40, World.T.GRASS, "west")


func shape(b: Dictionary) -> int:
	return w.villa_shape(w.villa(b))


func _init() -> void:
	field()
	var a := house(4, 4)
	check(w.join_villas().size() == 1 and shape(a) == 1, "a house alone is a villa of one")
	var c := house(6, 4, 2)
	w.join_villas()
	check(shape(a) == 1 and not c.has("villa"), "a tier 2 house beside it stays out")
	c["tier"] = 3
	check(w.join_villas().size() == 2 and shape(a) == 3 and shape(c) == 3, "it moves up: two houses, one villa")
	check(w.join_villas().is_empty(), "nothing changed, nothing to draw")
	var e := house(4, 6, 3, 1)
	check(w.corner(e) == Vector2i(4, 6), "a turned house has the same corner")
	w.join_villas()
	check(shape(a) == 7, "three make an elbow: %d" % shape(a))
	var g := house(6, 6)
	w.join_villas()
	check(shape(a) == 15 and w.villa(g).size() == 4, "four make the great villa")
	var h := house(8, 4)
	w.join_villas()
	check(shape(a) == 15 and shape(h) == 1, "a fifth starts its own")
	g["tier"] = 5
	w.join_villas()
	check(shape(a) == 15, "richer houses stay in it")
	w.remove_at(Vector2i(4, 4))
	check(not w.join_villas().is_empty() and shape(g) == 14, "one pulled down: the others close up: %d" % shape(g))
	w.remove_at(Vector2i(6, 6))
	w.join_villas()
	check(shape(e) == 1 and w.villa(e).size() == 1 and shape(c) == 3, "two that touch only at a corner part, and find new neighbours")
	field()
	var one := house(4, 4)
	var off := house(6, 5)
	w.join_villas()
	check(shape(one) == 1 and shape(off) == 1, "houses not edge to edge don't join")
	field()
	for x in 4:
		for y in 4:
			house(2 + x * 2, 2 + y * 2)
	w.join_villas()
	check(w.buildings.all(func(b: Dictionary) -> bool: return shape(b) == 15), "a block of sixteen makes four great villas")
	# every shape and both looks: within its plots, nobody stands in a wall
	for s: int in [1, 3, 5, 7, 11, 13, 14, 15]:
		var half := Vector2(2 if s & 10 else 1, 2 if s & 12 else 1) * 1.6
		for look in 2:
			var v := Models.villa(s, look)
			var mesh: ArrayMesh = v["mesh"]
			var box := mesh.get_aabb()
			check(box.position.x > -half.x - 0.35 and box.end.x < half.x + 0.35 and box.position.z > -half.y - 0.2 and box.end.z < half.y + 0.12, "villa %d/%d stays on its plots: %s" % [s, look, box])
			var plan := s if look == 0 or not s & 10 else (s & 5) << 1 | (s & 10) >> 1
			var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			if look == 0:
				print("  villa %d: %d triangles" % [s, verts.size() / 3])
			for i in 4:
				if not s & (1 << i):
					continue
				var spot: Vector3 = v["spots"][i]
				check(absf(spot.x) < half.x and absf(spot.z) < half.y, "villa %d/%d: place %d has its people inside: %s" % [s, look, i, spot])
				for x in [-0.45, 0.0, 0.45]:
					var feet := Rect2(spot.x + x - 0.06, spot.z - 0.06, 0.12, 0.12)
					var hit := false
					for p in verts:
						hit = hit or (p.y > 0.1 and p.y < 0.5 and feet.has_point(Vector2(p.x, p.z)))
					check(not hit, "villa %d/%d: the way of place %d is clear at %.2f" % [s, look, i, x])
	print("tests: %d failure(s)" % failures)
	quit(1 if failures else 0)
