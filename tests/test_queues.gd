extends SceneTree
## A ship that a harbour is built over gets away again; and what waits at a barracks or a shipwright is shown apart from
## what is in work, and can be taken out. python tests/run.py queues

var failures := 0
var g: Node
var w: World


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func waiting() -> Array:
	return g.hud.panel.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("waits") and not b.is_queued_for_deletion())


func near(id: String, h: Vector2i) -> Dictionary:
	for d in 20:
		for n in Tile.within(h, d):
			for r in 4:
				if Tile.distance(n, h) == d and w.check(id, n, r).is_empty() and (id != "shipwright" or g.sea.has_dock({"type": id, "tiles": w.footprint(id, n, r), "rot": r})):
					var b := w.place(id, n, r)
					g._add_view(b)
					return b
	return {}


func _run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 900:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)
	w = g.world
	var e: Economy = g.economy

	# --- a ship lies at the coast, and the harbour is built over it ---
	var at := Vector2i.MAX
	var turn := 0
	for h: Vector2i in w.island:
		for r in 4:
			if at == Vector2i.MAX and w.island[h] == 1 and w.check("warehouse", h, r).is_empty():
				at = h
				turn = r
	var tiles := w.footprint("warehouse", at, turn)
	var under := tiles.filter(func(t: Vector2i) -> bool: return g.sea.has(t))
	check(under.size() >= 3, "the quay covers some sea: %d tiles" % under.size())
	var ships: Array[Ship] = []
	for t: Vector2i in under:
		var s: Ship = g.fleet._spawn_ship(t)
		s.goto = s.plane_pos()
		ships.append(s)
	var free: Ship = g.fleet._spawn_ship(g.sea.tiles[200])
	var was := free.plane_pos()
	w.claim_island(1)
	var hb := w.place("warehouse", at, turn)
	g._add_view(hb)
	var far: Vector2 = Tile.to_plane(g.sea.tiles[200])
	check(ships.any(func(s: Ship) -> bool: return g.sea.route(s.plane_pos(), far).is_empty()), "built in, some find no way out")
	g.fleet.free_ships()
	for s in ships:
		check(g.sea.is_free(s.plane_pos()) and not g.sea.route(s.plane_pos(), far).is_empty(), "%s can sail again" % s.title)
		check(s.plane_pos().distance_to(Tile.center(hb["tiles"])) < 16.0, "and lies by the harbour")
	check(free.plane_pos() == was, "who is free stays where he is")
	g.fleet.order_ship(ships[0], Vector3(far.x, 0, far.y))
	check(not ships[0].path.is_empty(), "an order is followed: %s" % g.message)

	# --- the queue of a barracks ---
	e.reached = 3
	e.gold = 50000.0
	e.isle(0).stock.merge({"armour": 90.0, "bows": 90.0, "wood": 90.0, "sails": 90.0, "tools": 90.0}, true)
	e.isle(0).have[3] = 500
	e.isle(0).have[2] = 500
	var c := Tile.from_plane(w.islands[0]["center"])
	var barracks := near("barracks", c)
	check(not barracks.is_empty(), "barracks")
	for kind: String in ["hoplites", "archers", "hoplites"]:
		check(g.army.train(barracks, kind), "%s: %s" % [kind, g.army.train_problem(barracks, kind)])
	g.selected = barracks
	g.hud.panel.refresh()
	await process_frame
	var row := waiting()
	check(row.size() == 2 and row[0].get_meta("waits") == "Archers" and row[1].get_meta("waits") == "Hoplites", "two wait: %s" % [row.map(func(b: Button) -> String: return b.get_meta("waits"))])
	var gold := e.gold
	var bows: float = e.isle(0).stock["bows"]
	row[0].pressed.emit()
	await process_frame
	check(g.army.queue_of(barracks).map(func(q: Dictionary) -> String: return q["kind"]) == ["hoplites", "hoplites"], "a click takes one out")
	check(e.gold == gold + 80.0 and e.isle(0).stock["bows"] == bows + 8.0, "its price comes back")
	check(waiting().size() == 1, "and it is gone from the row")

	# --- and of a shipwright ---
	var yard := near("shipwright", Tile.from_plane(w.harbours[0]))
	check(not yard.is_empty(), "a shipwright")
	for kind: String in ["trade", "gaulos", "trade"]:
		check(g.shipyard.order(yard, kind), "%s: %s" % [kind, g.shipyard.problem(yard, kind)])
	g.selected = yard
	g.hud.panel.refresh()
	await process_frame
	row = waiting()
	check(row.size() == 2 and row[0].get_meta("waits") == "Gaulos", "one on the slip, two wait: %d" % row.size())
	row[1].pressed.emit()
	await process_frame
	check(Shipyard.orders(yard).map(func(o: Dictionary) -> String: return o["kind"]) == ["trade", "gaulos"], "the last one is taken out, not the first of its kind: %s" % [Shipyard.orders(yard)])
	print("tests: %d failure(s)" % failures)
	quit(failures)
