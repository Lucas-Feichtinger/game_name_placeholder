extends SceneTree
## Run: godot --headless --script res://tests/test_m7.gd   (exit code = number of failures)
## The Jade isles: eastern islands, their own houses, tiers and workers.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	# --- the full map: Greek islands, then the Jade isles ---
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
	check(water == 25, "there is water all the way across (%d/25)" % water)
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
	check(econ.worker_tier(e.types["lumberjack"], 0) == 11, "a shared workplace in the east is run by rice farmers")
	check(econ.worker_tier(e.types["foundry"], 0) == 12, "bronze is cast by artisans there, not by nobles")
	check(e.check("claypit", Vector2i(25, 25), 0) == "Only on the Greek islands" and e.types["fishery"].get("region", "west") == "west", "no fish and no clay in the east")
	econ.tick(1.0)
	check(s.need.get(11, 0) == int(e.types["paddy"]["workers"]["count"]) and s.need.get(1, 0) == 0, "jobs counted for eastern workers: %s" % s.need)

	# upgrade to artisans needs rice, salt, incense and bamboo poles
	s.stock = {"rice": 50.0, "incense": 50.0, "salt": 50.0, "poles": 5.0, "rammed_earth": 3.0}
	for i in 120:  # supply settles over about a minute and a half
		econ.tick(1.0)
	house["residents"] = econ.max_residents(11)
	econ.tick(1.0)
	econ.upgrade(house)
	check(house["tier"] == 12, "rice farmers become artisans & monks")
	check(is_equal_approx(s.stock["poles"], 3.0) and is_equal_approx(s.stock["rammed_earth"], 1.0), "upgrade took 2 poles and 2 rammed earth")
	# nobles want Greek wine and oil: the reason for the east-west route
	check(econ.tiers[13]["needs"].has("wine") and econ.tiers[13]["needs"].has("oil"), "nobles want Greek wine and oil")
	for t: int in [11, 12, 13]:
		check(not econ.tiers[t]["needs"].has("fish"), "nobody on the Jade isles asks for fish")
	check(econ.tiers[11]["needs"].keys() == ["rice", "salt", "incense"], "rice farmers want rice, salt and incense")

	# each side of the sea makes its own way
	check(econ.reached_east == 2 and econ.reached == 1, "artisans open tier 2 in the east only (%d, %d)" % [econ.reached_east, econ.reached])
	econ.reached = 3
	econ.reached_east = 1
	check(econ.lock_problem("silkweaver") == "Unlocks when Artisans & monks live on your islands", "Greek Spartiates unlock nothing on the Jade isles")
	check(econ.lock_problem("incensemaker") == "", "incense is there from the start")
	for id: String in ["tinmine", "foundry", "lumberjack"]:
		check(econ.lock_problem(id, "west") == "" and econ.lock_problem(id, "east") != "", "%s: open in the west, waiting for artisans in the east" % id)
	econ.reached_east = 2
	check(econ.lock_problem("foundry", "east") == "" and econ.lock_problem("jademine") != "", "artisans unlock bronze, nobles unlock jade")
	econ.reached = 1
	check(econ.lock_problem("foundry", "west") != "", "and nothing on the Greek islands")

	# bamboo poles take the place of wood, and raw bamboo builds nothing
	var wood: int = e.types["storehouse"]["cost"]["wood"]
	check(e.cost_of("storehouse", "east").get("poles", 0) == wood and not e.cost_of("storehouse", "east").has("wood") and e.cost_of("storehouse", "west").get("wood", 0) == wood, "a warehouse is built of poles there")
	s.stock = {}
	econ.first_poles(0)
	check(s.stock["poles"] >= 2.0 * e.cost_of("jadehouse", "east")["poles"] and econ.cost_problem("jadehouse", 0) == "", "a new harbour brings poles for the first houses")
	for id: String in e.types:
		check(not e.cost_of(id, "east").has("bamboo"), "%s is not built of raw bamboo" % id)
	for id: String in ["bamboo", "bamboopatch", "bambooworks"]:
		check(e.cost_of(id, "east").keys() == ["gold"], "%s costs only gold, so nobody is stuck without poles" % id)
	var works := e.place("bambooworks", Vector2i(25, 15), 0)
	works["progress"] = 1.0
	s.have[11] = 99
	s.stock = {"bamboo": 3.0}
	econ.tick(1.0)
	check(s.stock["bamboo"] == 2.0 and works.get("held", {}).get("poles", 0.0) == 1.0, "one raw bamboo becomes one pole")

	# tin on both isles, with room for a mine
	for i: int in [3, 4]:
		check(w.island.keys().any(func(h: Vector2i) -> bool: return w.island[h] == i and w.check("tinmine", h, 0) == ""), "%s has a place for a tin mine" % w.islands[i]["name"])

	_old_save()
	check(not econ.gods_awake, "eastern houses don't wake the Greek gods")

	print("tests: %d failure(s)" % failures)
	quit(failures)


## A save from before: a fishery and a clay pit in the east are paid back, the Greek ones stay.
func _old_save() -> void:
	var w := World.new()
	w.load_types()
	w.fill(40, 40, World.T.GRASS, "east")
	var e := Economy.new(w)
	for id: String in ["warehouse", "jadehouse", "fishery", "claypit"]:
		w.add(id, w.footprint(id, Vector2i(5 + 6 * w.buildings.size(), 10), 0))
	w.islands[0]["owner"] = "player"
	w.buildings[2]["held"] = {"fish": 3.0}
	e.gold = 100.0
	e.isle(0).stock = {"wood": 1.0, "bamboo": 44.0}
	check(SaveGame.settle_east({"reached_east": 1, "poles": true}, w, e).is_empty() and w.buildings.size() == 4, "a new save is left alone")
	var gone := SaveGame.settle_east({}, w, e)
	check(gone.size() == 2 and w.buildings.map(func(b: Dictionary) -> String: return b["type"]) == ["warehouse", "jadehouse"], "fishery and clay pit are gone")
	var back: Array = ["fishery", "claypit"].map(func(id: String) -> Dictionary: return w.types[id]["cost"])
	check(e.gold == 100.0 + back[0]["gold"] + back[1]["gold"] and e.isle(0).stock["wood"] == 1.0 + back[0]["wood"] + back[1]["wood"], "and paid back in full")
	check(e.isle(0).stock["fish"] == 3.0 and e.isle(0).stock["poles"] == 44.0 and not e.isle(0).stock.has("bamboo"), "their catch is kept, and the bamboo in store is poles now")
	w.islands[0]["region"] = "west"
	w.add("fishery", w.footprint("fishery", Vector2i(30, 30), 0))
	check(SaveGame.settle_east({}, w, e).is_empty(), "Greek fisheries stay")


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
