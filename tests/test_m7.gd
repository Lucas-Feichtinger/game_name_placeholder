extends SceneTree
## Run: godot --headless --script res://tests/test_m7.gd   (exit code = number of failures)
## The Jade isles: eastern islands across the Deep, their own houses, tiers and workers.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	# --- the full map: Greek islands, the Deep, then the Jade isles ---
	var w := World.new()
	w.load_types()
	w.generate(42, 502, 135)
	var land := [0, 0, 0, 0, 0, 0, 0, 0]
	for h in w.island:
		land[w.island[h]] += 1
	check(land[3] > 800 and land[4] > 500, "both Jade isles have land: %s" % [land])
	check(w.region(3) == "east" and w.region(0) == "west", "regions")
	var water := 0  # open sea between Naxos and Lianhua
	var deep := 0
	for x in range(410, 535, 5):
		var tt: int = w.terrain.get(Tile.from_plane(Vector2(x, 80)), World.T.DEEP)
		water += int(tt in World.WATER)
		deep += int(tt == World.T.DEEP and x >= 440 and x < 500)
	check(water == 25, "the Deep is water all the way across (%d/25)" % water)
	check(deep == 12, "and deep in the middle (%d/12)" % deep)
	var sea := Sea.new(w)
	var west_dock := Tile.from_plane(Vector2(260, 108))
	var east_dock := Tile.from_plane(Vector2(560, 150))
	check(sea.has(west_dock) and sea.has(east_dock), "test docks are at sea")
	check(sea.path(west_dock, east_dock).size() > 100, "ships can sail from the Greek islands to the Jade isles")
	_straight_as_before(sea)

	# --- houses and buildings belong to their region ---
	var thera: Vector2i = w.island.keys().filter(func(h): return w.island[h] == 0 and w.check("house", h, 0) == "")[0]
	var lianhua: Vector2i = w.island.keys().filter(func(h): return w.island[h] == 3 and w.check("jadehouse", h, 0) == "")[0]
	check(w.check("jadehouse", thera, 0) == "Only on the Jade isles", "no eastern houses on Thera")
	check(w.check("house", lianhua, 0) == "Only on the Greek islands", "no Greek houses on Lianhua")
	check(w.check("warehouse", lianhua, 0) in ["", "Must be built at the coast", "Its pier must stand in the water", "Its back must stand on land"], "warehouses are allowed everywhere")
	check(w.check("paddy", lianhua, 0) == "", "rice grows on Lianhua")
	check(w.check("jademine", lianhua, 0) in ["Lianhua has no jade", "Must be built next to rock"], "no jade on Lianhua")

	# --- eastern society: tiers 11-13, workers from the eastern houses ---
	var e := World.new()
	e.load_types()
	e.fill(40, 40, World.T.GRASS, "east")
	var econ := Economy.new(e)
	var s := econ.isle(0)
	var house := e.place("jadehouse", Vector2i(5, 5), 0)
	check(house["tier"] == 11, "eastern houses start as rice farmers")
	var paddy := e.place("paddy", Vector2i(15, 5), 0)
	for h in Tile.within(e.hub(paddy), 3):
		if e.check("paddyfield", h, 0) == "":
			e.place("paddyfield", h, 0)
	check(econ.worker_tier(e.types["paddy"], 0) == 11, "paddy workers are tier 11 in the east")
	check(econ.worker_tier(e.types["fishery"], 0) == 11, "a fishery in the east is run by rice farmers")
	econ.tick(1.0)
	check(s.need.get(11, 0) == 3 and s.need.get(1, 0) == 0, "jobs counted for eastern workers: %s" % s.need)

	# upgrade to artisans needs rice, fish, salt and bamboo
	s.stock = {"rice": 50.0, "fish": 50.0, "salt": 50.0, "bamboo": 5.0}
	for i in 120:  # supply settles over about a minute and a half
		econ.tick(1.0)
	house["residents"] = econ.max_residents(11)
	econ.tick(1.0)
	econ.upgrade(house)
	check(house["tier"] == 12, "rice farmers become artisans & monks")
	check(is_equal_approx(s.stock["bamboo"], 3.0), "upgrade took 2 bamboo")
	# nobles want Greek wine and oil: the reason for the east-west route
	check(econ.tiers[13]["needs"].has("wine") and econ.tiers[13]["needs"].has("oil"), "nobles want Greek wine and oil")
	check(not econ.gods_awake, "eastern houses don't wake the Greek gods")

	print("tests: %d failure(s)" % failures)
	quit(failures)


## The fast sea straighten must pick the same corners as the old scan from the far end.
func _straight_as_before(sea: Sea) -> void:
	var pairs: Array[Vector2i] = [Vector2i(83, 102), Vector2i(438, 83), Vector2i(240, 48), Vector2i(254, 101), Vector2i(35, 112), Vector2i(14, 52)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for _i in 24:
		pairs.append(sea.tiles[rng.randi_range(0, sea.tiles.size() - 1)])
		pairs.append(sea.tiles[rng.randi_range(0, sea.tiles.size() - 1)])
	var differ := 0
	for k in range(0, pairs.size(), 2):
		var p: Vector2i = pairs[k]
		var q: Vector2i = pairs[k + 1]
		if p == q or not sea.has(p) or not sea.has(q):
			continue
		var raw := sea.path(p, q)
		if raw.is_empty():
			continue
		var a := Tile.to_plane(p)
		var b := Tile.to_plane(q)
		var got := sea.route(a, b)
		var old := _straighten_old(raw.duplicate(), a, b, sea.clear)
		var gl := _route_len(a, got)
		var ol := _route_len(a, old)
		if got != old:
			differ += 1
		check(ol <= 0.001 or absf(gl - ol) / ol <= 0.005, "sea route stays within 0.5%% of the old scan: %s -> %s  %.2f vs %.2f" % [p, q, gl, ol])
	check(differ == 0, "the fast sea straighten picks the same corners as the old scan: %d routes differ" % differ)


func _straighten_old(pts: PackedVector2Array, from: Vector2, to: Vector2, clear: Callable) -> PackedVector2Array:
	pts[0] = from
	if pts.size() == 1:
		pts.append(to)
	else:
		pts[pts.size() - 1] = to
	var out := PackedVector2Array()
	var i := 0
	while i < pts.size() - 1:
		var j := pts.size() - 1
		while j > i + 1 and not clear.call(pts[i], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j
	return out


func _route_len(from: Vector2, pts: PackedVector2Array) -> float:
	if pts.is_empty():
		return 0.0
	var n := from.distance_to(pts[0])
	for i in range(1, pts.size()):
		n += pts[i - 1].distance_to(pts[i])
	return n
