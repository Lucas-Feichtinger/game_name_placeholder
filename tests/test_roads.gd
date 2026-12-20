extends SceneTree
## Run: godot --headless --script res://tests/test_roads.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	var w := World.new()
	w.load_types()
	w.fill(30, 30, World.T.GRASS)
	var a := Vector2i(2, 10)
	var b := Vector2i(20, 10)
	var straight := w.road_path(a, b)
	check(straight.size() == Tile.distance(a, b) + 1, "open ground: the shortest route")
	check(straight[0] == a and straight[-1] == b, "route runs from start to end")
	for k in straight.size() - 1:
		check(Tile.distance(straight[k], straight[k + 1]) == 1, "route steps to neighbours")
	# a wall of houses across the way: the road goes around
	for r in range(4, 17):
		w.add("house", [Vector2i(12, r)] as Array[Vector2i])
	var around := w.road_path(a, b)
	var length := func(p: Array) -> float:  # in plane units: diagonal steps are longer
		var s := 0.0
		for k in p.size() - 1:
			s += Tile.to_plane(p[k]).distance_to(Tile.to_plane(p[k + 1]))
		return s
	check(length.call(around) > length.call(straight) + 1.0, "goes around buildings")
	check(around.all(func(h): return not w.occupant.has(h)), "never through a building")
	# water and mountains block it
	w.terrain[Vector2i(3, 10)] = World.T.DEEP
	w.terrain[Vector2i(2, 11)] = World.T.ROCK
	check(w.road_path(a, b).all(func(h): return w.terrain[h] in World.BUILDABLE), "only over dry, open land")
	check(w.road_path(a, Vector2i(3, 10)).is_empty(), "no road into the sea")
	# existing roads are reused
	var c := Vector2i(2, 20)
	var first := w.road_path(c, Vector2i(9, 20))
	for h in first:
		w.add("road", [h] as Array[Vector2i])
	var again := w.road_path(c, Vector2i(9, 20))
	check(again == first, "an existing road is followed again")
	# a dirt path is a road too, walked a little slower than stone and quicker than grass
	var dp := Vector2i(2, 24)
	w.add("path", [dp] as Array[Vector2i])
	check(w.is_road(dp) and w.road_ok(dp, w.island.get(dp, -1)), "a dirt path counts as road and can be paved over")
	check(w.walk_time(first[0]) < w.walk_time(dp) and w.walk_time(dp) < World.WALK_TIME, "stone road quicker than path, path quicker than grass")
	print("tests: %d failure(s)" % failures)
	quit(failures)
