extends SceneTree
## Run: godot --headless --script res://tests/test_ships.gd   (exit code = number of failures)
## Ship control: free routes across open water, right-click orders that end exactly on the spot, and saving them.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	var w := World.new()
	w.load_types()
	w.generate(42, 277, 135)
	var sea := Sea.new(w)

	# open water far from land: a route across it is one straight run to the exact spot, not hex to hex
	var open: Array = sea.tiles.filter(func(h): return Tile.within(h, 6).all(func(n): return sea.has(n)))
	check(open.size() > 50, "there is open sea to test on")
	var a: Vector2 = Tile.to_plane(open[0]) + Vector2(0.31, -0.17)
	var far: Vector2i = open.filter(func(h): return Tile.distance(h, open[0]) == 4)[0]
	var b: Vector2 = Tile.to_plane(far) + Vector2(-0.4, 0.22)
	var r := sea.route(a, b)
	check(r.size() == 1 and r[0] == b, "open water: one straight leg to the exact spot, got %d points" % r.size())

	# across the map: far fewer turns than the hex path, every leg on open water, ends on the spot
	var west := Tile.to_plane(Tile.from_plane(Vector2(10, w.plane_size().y - 10))) + Vector2(0.2, 0.1)  # open sea, the far corners
	var east := Tile.to_plane(Tile.from_plane(Vector2(w.plane_size().x - 10, 10))) - Vector2(0.25, 0.3)
	var hexes := sea.path(Tile.from_plane(west), Tile.from_plane(east))
	var long := sea.route(west, east)
	check(long.size() > 0 and long.size() < hexes.size() / 4, "the long route is straightened: %d legs vs %d hexes" % [long.size(), hexes.size()])
	check(long[long.size() - 1] == east, "the long route ends on the spot")
	var at := west
	var wet := true
	for p in long:
		for k in 20:
			wet = wet and sea.is_sea(at.lerp(p, k / 20.0))
		at = p
	check(wet, "every leg of the route stays on the sea")

	var land: Vector2i = w.island.keys()[0]
	check(sea.route(a, Tile.to_plane(land)).is_empty(), "no route onto land")

	# a ship sent to a spot sails there, slows in, stops exactly on it and stays anchored
	var s := Ship.new()
	s.position = Vector3(a.x, 0, a.y)
	s.goto = b
	s.path = sea.route(a, b)
	var arrived := [false]
	s.arrived.connect(func(_s): arrived[0] = true)
	for t in 400:
		s._process(1.0 / 30.0)
	check(arrived[0] and s.path.is_empty(), "the ship arrives")
	check(s.plane_pos().distance_to(b) < 0.01, "it stops on the spot: off by %.3f" % s.plane_pos().distance_to(b))
	check(s.goto == b, "it stays anchored there")

	# the load slows it, once it is more than a part of the hold
	var c := Ship.new()
	c.set_kind("trade")
	var empty := c.knots()
	c.cargo = {"wine": Ship.SLOT * 1.0}
	check(is_equal_approx(c.knots(), empty), "a third of the hold doesn't slow a ship")
	c.cargo = {"wine": Ship.SLOT * 2.0}
	var some := c.knots()
	c.cargo = {"wine": Ship.SLOT * 3.0}
	check(some < empty and c.knots() < some and is_equal_approx(c.knots(), empty * Ship.burden_at(1.0)), "more does, a full hold the most: %.2f, %.2f, %.2f" % [empty, some, c.knots()])
	c.cargo = {"wine": 1.0, "oil": 1.0, "bread": 1.0}
	check(is_equal_approx(c.knots(), empty), "a little of many goods weighs little")
	c.free()

	# the order, the free position and the ship's name survive a save
	var e := Economy.new(w)
	s.title = "Argo"
	var path := "user://test_ships.json"
	check(SaveGame.write(w, e, [s], path) == "", "save written")
	var row: Dictionary = SaveGame.read(path)["ships"][0]
	check(row["name"] == "Argo", "name saved")
	check(Vector2(row["goto"][0], row["goto"][1]).distance_to(b) < 0.001, "order saved")
	check(Vector2(row["pos"][0], row["pos"][1]).distance_to(s.plane_pos()) < 0.001, "free position saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	s.free()

	print("tests: %d failure(s)" % failures)
	quit(failures)
