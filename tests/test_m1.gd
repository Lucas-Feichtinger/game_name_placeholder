extends SceneTree
## Run: godot --headless --script res://tests/test_m1.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	# hex <-> ground plane round trip
	for q in range(-6, 7):
		for r in range(-6, 7):
			var h := Vector2i(q, r)
			check(Tile.from_plane(Tile.to_plane(h)) == h, "round trip %s" % h)
			check(Tile.from_plane(Tile.to_plane(h) + Vector2(0.6, 0.3)) == h, "point inside %s" % h)
			check(Tile.from_plane(Tile.corner(Tile.to_plane(h), 1, 0.9)) == h, "near a corner is still inside %s" % h)

	# 90-degree rotation: 4 turns is a full circle, one turn goes to the next edge neighbour
	check(Tile.rotate(Vector2i(1, 0), 1) == Vector2i(0, 1), "rotate one step")
	check(Tile.rotate(Vector2i(2, -1), 4) == Vector2i(2, -1), "rotate full circle")

	# eight neighbours: four a tile apart across the edges, four a diagonal apart across the corners
	for n in Tile.neighbors(Vector2i.ZERO):
		var want := Tile.SIZE * (1.0 if n.x == 0 or n.y == 0 else sqrt(2.0))
		check(is_equal_approx(Tile.to_plane(n).length(), want), "neighbour %s at distance %.2f" % [n, want])
	check(Tile.within(Vector2i.ZERO, 3).size() == 37, "a round patch of radius 3: %d tiles" % Tile.within(Vector2i.ZERO, 3).size())

	# placement rules
	var w := World.new()
	w.load_types()
	w.fill(14, 14, World.T.GRASS)
	var at := Vector2i(3, 3)
	check(w.check("house", at, 0) == "", "house fits without a road")
	w.place("house", at, 0)
	check(w.check("house", at, 0) != "", "taken hex is blocked")
	check(w.check("road", Vector2i(-50, -50), 0) != "", "sea is blocked")
	check(w.footprint("farm", at, 3) != w.footprint("farm", at, 0), "rotation changes farm footprint")
	check(w.footprint("house", at, 1).size() == 4, "small buildings cover 4 hexes")
	check(w.footprint("agora", at, 1).size() == 6, "medium buildings cover 6 hexes")
	check(w.footprint("warehouse", at, 1).size() == 14, "the harbour covers 4 x 3 tiles and a pier of 2")
	for id in w.types:  # every building is a full rectangle: no odd shapes on squares
		var fp: Array = w.types[id]["footprint"]
		var size := w.plot_size(id) / Tile.SIZE
		check(id == "warehouse" or fp.size() == roundi(size.x * size.y), "%s fills its %dx%d rectangle" % [id, size.x, size.y])
	var plain := w.footprint("warehouse", at, 0)
	var mirrored := w.footprint("warehouse", at, 6)
	check(mirrored.size() == 14 and plain != mirrored, "F mirrors the harbour: %s vs %s" % [plain, mirrored])
	check(w.footprint("warehouse", at, 7).size() == 14 and w.footprint("warehouse", at, 6).has(at), "mirrored footprints still turn round their origin")
	check(w.footprint("temple", at, 1).size() == 8, "big buildings cover 8 hexes")
	check(w.footprint("olivepatch", at, 1).size() == 2 and w.footprint("wheatfield", at, 1).size() == 1, "orchard patches are 2 hexes, fields 1")
	check(w.remove_at(at)["type"] == "house", "demolish returns house")
	check(not w.occupant.has(at), "demolished hex is free")

	print("tests: %d failure(s)" % failures)
	quit(failures)
