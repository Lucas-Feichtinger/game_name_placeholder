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
	print("tests: %d failure(s)" % failures)
	quit(failures)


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
