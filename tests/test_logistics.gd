extends SceneTree
## Run: godot --headless --script res://tests/test_logistics.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func run(l: Logistics, seconds: float) -> void:
	for k in int(seconds * 10):
		l.tick(0.1)


func _init() -> void:
	var w := World.new()
	w.load_types()
	w.fill(40, 30, World.T.GRASS)
	var e := Economy.new(w)
	var l := Logistics.new(w, e)
	var s := e.isle(0)
	var depot := w.add("storehouse", [Vector2i(0, 10)] as Array[Vector2i])
	var potter := w.add("potter", [Vector2i(8, 10)] as Array[Vector2i])
	var far := w.add("weaver", [Vector2i(25, 10)] as Array[Vector2i])
	check(w.depot_near(potter) and not w.depot_near(far), "reach: 12 hexes from the warehouse")
	check(e.capacity(0) == Economy.BASE_CAP, "a warehouse adds no storage")

	# goods wait at the workplace, a carrier fetches them into storage
	potter["held"] = {"pottery": 3.0}
	far["held"] = {"linen": 3.0}
	run(l, 0.5)
	check(l.carriers.size() == 1 and l.carriers[0]["target"] == potter, "one carrier sent to the workplace in reach")
	run(l, 3.0)
	check(s.stock.get("pottery", 0.0) == 0.0, "goods are not in storage before the carrier is back")
	run(l, 20.0)
	check(s.stock.get("pottery", 0.0) == 3.0 and potter["held"]["pottery"] == 0.0, "carried into storage")
	check(l.carriers.is_empty() and not potter["claimed"], "carrier home again")
	check(far["held"]["linen"] == 3.0, "out of reach: nobody comes")

	# a full workplace stops and waits
	potter["held"] = {"pottery": Economy.HOLD}
	potter["progress"] = 1.0
	s.stock["clay"] = 5.0
	e._produce(potter, s, 1.0)
	check(potter["status"] == "Waiting for a carrier", "full workplace waits for a carrier")

	# storage full of its good: carriers leave it, and the workplace says why
	s.stock["pottery"] = float(e.capacity(0))
	run(l, 2.0)
	check(not potter.get("claimed", false), "no carrier for a good whose storage is full")
	e._produce(potter, s, 1.0)
	check(potter["status"].begins_with("Storage full"), "says storage is full, not waiting for a carrier (got: %s)" % potter["status"])
	# more than fits, from a save of when warehouses added storage: it stays
	s.stock["pottery"] = e.capacity(0) - 1.0
	run(l, 0.5)
	s.stock["pottery"] = e.capacity(0) + 20.0
	run(l, 25.0)
	check(s.stock["pottery"] == e.capacity(0) + 20.0, "a carrier coming home doesn't throw the surplus away: %s" % s.stock["pottery"])
	potter["held"] = {"pottery": Economy.HOLD}
	s.stock["pottery"] = 0.0

	# roads are quicker
	var open_time := _trip(w, l, potter)
	for h in w.walk_path(w.hub(depot), w.hub(potter)):
		if not w.occupant.has(h):
			w.add("road", [h] as Array[Vector2i])
	var road_time := _trip(w, l, potter)
	check(road_time < open_time * 0.7, "a road makes the trip quicker (%.1f s vs %.1f s)" % [road_time, open_time])

	# torn down while a carrier is on the way: it goes home empty
	potter["held"] = {"pottery": 2.0}
	run(l, 1.0)
	check(l.carriers.size() == 1, "carrier on its way")
	w.remove_at(potter["tiles"][0])
	run(l, 30.0)
	check(l.carriers.is_empty(), "carrier came back from the torn-down workplace")
	_path_cache()
	_restore_walk()
	_walk_times()
	_diagonal_speed()
	_carrier_limit()

	print("tests: %d failure(s)" % failures)
	quit(failures)


## Loading a save of the same map onto the running World must rebuild walks from the restored terrain.
func _restore_walk() -> void:
	var w := World.new()
	w.load_types()
	w.generate(42, 502, 135)
	var e := Economy.new(w)
	var forest := Vector2i(-1, -1)
	var left := Vector2i.ZERO
	var right := Vector2i.ZERO
	for h in w.terrain:
		if w.island.get(h, -1) != 0 or w.terrain[h] != World.T.FOREST:
			continue
		var a: Vector2i = h + Vector2i(-1, 0)
		var b: Vector2i = h + Vector2i(1, 0)
		if w.island.get(a, -1) == 0 and w.island.get(b, -1) == 0 \
				and w.terrain.get(a, World.T.DEEP) in World.BUILDABLE \
				and w.terrain.get(b, World.T.DEEP) in World.BUILDABLE \
				and w.check("path", h, 0) == "":
			forest = h
			left = a
			right = b
			break
	check(forest.x >= 0, "a forest tile with walkable neighbours")
	if forest.x < 0:
		return
	var saved := SaveGame.pack(w, e, [])
	var before: Array[Vector2i] = w.walk_path(left, right)
	check(not before.is_empty(), "a walk that builds the island grids")
	w.add("path", [forest] as Array[Vector2i])
	check(w.terrain[forest] == World.T.GRASS, "the path clears the forest")
	w.walk_path(left, right)
	SaveGame.restore(saved, w, e)
	check(w.terrain[forest] == World.T.FOREST, "restore puts the forest back")
	var again: Array[Vector2i] = w.walk_path(left, right)
	var fresh := World.new()
	fresh.load_types()
	SaveGame.restore(saved, fresh, Economy.new(fresh))
	var want: Array[Vector2i] = fresh.walk_path(left, right)
	check(again == want, "walk after loading the same map matches a fresh load")
	check(w.terrain[forest] == World.T.FOREST, "the restored tile is still forest")


## A road laid beside one cached route drops that path and leaves the other.
func _path_cache() -> void:
	var w := World.new()
	w.load_types()
	w.fill(40, 30, World.T.GRASS)
	var e := Economy.new(w)
	var l := Logistics.new(w, e)
	var depot := w.add("storehouse", [Vector2i(2, 4)] as Array[Vector2i])
	var near := w.add("potter", [Vector2i(10, 4)] as Array[Vector2i])
	var depot2 := w.add("storehouse", [Vector2i(2, 24)] as Array[Vector2i])
	var far := w.add("weaver", [Vector2i(10, 24)] as Array[Vector2i])
	l.remember_path(depot, near)
	l._made = 0
	l.remember_path(depot2, far)
	check(not l.cached_path(depot, near).is_empty() and not l.cached_path(depot2, far).is_empty(), "both routes are cached")
	var kept: Array = l.cached_path(depot2, far).duplicate()
	var beside := Vector2i(6, 5)  # next to the first route, inside its box, outside the second
	check(w.check("road", beside, 0) == "", "the road tile beside the first route is free")
	w.add("road", [beside] as Array[Vector2i])
	check(l.cached_path(depot, near).is_empty(), "the road beside the first route drops that cached path")
	check(l.cached_path(depot2, far) == kept, "the other route stays cached")


func _walk_times() -> void:
	var d := SaveGame.read("res://tests/fixtures/town_838.json")
	check(not d.is_empty(), "read the 838 town for the walk check")
	if d.is_empty():
		return
	var w := World.new()
	w.load_types()
	var e := Economy.new(w)
	SaveGame.restore(d, w, e)
	var depots: Array = []
	var shops: Array = []
	for b in w.buildings:
		if w.types[b["type"]].has("carriers"):
			depots.append(b)
		elif w.types[b["type"]].has("produce"):
			shops.append(b)
	var pairs: Array = []
	for depot in depots:
		for shop in shops:
			if shop["island"] == depot["island"]:
				pairs.append([depot, shop])
	var rng := RandomNumberGenerator.new()
	rng.seed = 838
	var order := range(pairs.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = order[i]
		order[i] = order[j]
		order[j] = swap
	var bad_time := 0
	var compared := 0
	var worst_path := 0.0
	var path_sum := 0.0
	var sample_n := mini(200, order.size())
	if sample_n > 0:
		w.walk_path(w.hub(pairs[order[0]][0]), w.hub(pairs[order[0]][1]))
	for k in sample_n:
		var depot: Dictionary = pairs[order[k]][0]
		var shop: Dictionary = pairs[order[k]][1]
		var a: Vector2i = w.hub(depot)
		var b: Vector2i = w.hub(shop)
		var isle: int = w.island.get(a, -1)
		var want: Array[Vector2i] = w._route(a, b, 6000, func(from: Vector2i, to: Vector2i) -> float:
			if w.island.get(to, -1) != isle or w.terrain.get(to, World.T.DEEP) in World.WATER:
				return -1.0
			return w.walk_time(to) / World.ROAD_TIME)
		var t0 := Time.get_ticks_usec()
		var got: Array[Vector2i] = w.walk_path(a, b)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		path_sum += ms
		worst_path = maxf(worst_path, ms)
		if want.is_empty() or got.is_empty():
			continue
		compared += 1
		if absf(_trip_time(w, got) - _trip_time(w, want)) > 0.0001:
			bad_time += 1
	print("walk check: %d pairs, trip mismatches %d, path mean %.2f ms, worst %.2f ms" % [compared, bad_time, path_sum / maxf(sample_n, 1), worst_path])
	check(compared > 0 and bad_time == 0, "sampled walks cost only the tiles' walking time")

	var l := Logistics.new(w, e)
	for b in shops:
		b["held"] = {"wood": 2.0}
	l._dispatch()
	var t1 := Time.get_ticks_usec()
	l._dispatch()
	var dispatch_ms := (Time.get_ticks_usec() - t1) / 1000.0
	print("dispatch with nothing changed: %.2f ms" % dispatch_ms)


func _trip_time(w: World, path: Array[Vector2i]) -> float:
	var t := 0.0
	for k in range(1, path.size()):
		var diag := path[k].x != path[k - 1].x and path[k].y != path[k - 1].y
		t += w.walk_time(path[k]) * (1.4142 if diag else 1.0)  # as Logistics._walk walks it
	return t


## A diagonal step takes 1.4142 times as long as a straight one (user, 2026-12-22).
func _diagonal_speed() -> void:
	var w := World.new()
	w.load_types()
	w.fill(10, 10, World.T.GRASS)
	var l := Logistics.new(w, Economy.new(w))
	var straight := {"path": [Vector2i(2, 2), Vector2i(3, 2)] as Array[Vector2i], "at": 0.0}
	var diagonal := {"path": [Vector2i(2, 2), Vector2i(3, 3)] as Array[Vector2i], "at": 0.0}
	l._walk(straight, World.WALK_TIME * 0.5)
	l._walk(diagonal, World.WALK_TIME * 0.5)
	check(is_equal_approx(straight["at"], 0.5), "half a straight step in half its walking time (%.3f)" % straight["at"])
	check(absf(diagonal["at"] - 0.5 / 1.4142) < 0.001, "a diagonal step is 1.4142 times as long (%.3f)" % diagonal["at"])


## A depot never has more carriers out, or queued, than it owns, however many workplaces wait.
func _carrier_limit() -> void:
	var w := World.new()
	w.load_types()
	w.fill(40, 30, World.T.GRASS)
	var l := Logistics.new(w, Economy.new(w))
	var depot := w.add("storehouse", [Vector2i(2, 14)] as Array[Vector2i])
	var own: int = w.types["storehouse"]["carriers"]
	for k in 6:
		var shop := w.add("potter", [Vector2i(6 + k * 2, 10 + (k % 2) * 8)] as Array[Vector2i])
		shop["held"] = {"pottery": 3.0}
	var most := 0
	for round in 8:
		l._made = 1  # no new path this frame: every pick is queued
		l._dispatch()
		var queued := l._waiting.filter(func(q): return is_same(q["home"], depot)).size()
		most = maxi(most, queued + l.carriers.filter(func(c): return is_same(c["home"], depot)).size())
	check(most <= own, "queued and walking carriers stay within the depot's %d (got %d)" % [own, most])
	for k in 400:
		l.tick(0.1)
		most = maxi(most, l.carriers.filter(func(c): return is_same(c["home"], depot)).size())
	check(most <= own, "while the queue is served too (%d)" % most)
	check(l._waiting.is_empty(), "the queue empties")


## Seconds from goods waiting to goods in storage.
func _trip(w: World, l: Logistics, b: Dictionary) -> float:
	var s := l.economy.isle(0)
	s.stock["pottery"] = 0.0
	b["held"] = {"pottery": 1.0}
	var t := 0.0
	while s.stock["pottery"] < 1.0 and t < 100.0:
		l.tick(0.1)
		t += 0.1
	return t
