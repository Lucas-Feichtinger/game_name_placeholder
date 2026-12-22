extends SceneTree
## Building ships: orders take time, one after the other, as fast as there are workers; they can be taken back, are
## saved, and are there at once in sandbox.
## Run: godot --headless --path . --script res://tests/test_shipyard.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)  # the test moves the clock
	var w: World = g.world
	var debug: RefCounted = load("res://scripts/debug_views.gd").new(g)  # puts buildings somewhere
	var e: Economy = g.economy
	var yards: Shipyard = g.shipyard
	var rules := World.rules()
	check(Ship.SLOT == int(rules.get_value("ships", "slot")) and Ship.build_time("trade") == rules.get_value("ships", "trireme_seconds"), "the numbers come from the rules sheet")
	var ship := Ship.new()
	check(ship.room("fish") == float(Ship.SLOT * ship.slots()), "a trireme takes its slots full: %s" % ship.room("fish"))
	ship.free()

	g.hud.bar.toggle_menu()
	var yard: Dictionary = debug._place_near("shipwright", Tile.from_plane(w.harbours[0]))
	check(not yard.is_empty() and g.sea.has_dock(yard), "room for a shipwright by the water")
	var s := e.isle(0)
	s.stock.merge({"wood": 100.0, "sails": 60.0, "tools": 40.0}, true)
	e.gold = 9000.0
	e.reached = 3
	var tier: int = e.worker_tier(w.types["shipwright"], 0)
	var crew := func(share: float) -> void:
		s.need = {tier: 20}
		s.have = {tier: int(20 * share)}
	crew.call(1.0)
	var none: int = g.fleet.own_ships().size()

	# ordering costs now and gives a ship later
	var gold := e.gold
	g.fleet.build_ship(yard, "trade")
	g.fleet.build_ship(yard, "warship")
	check(g.fleet.own_ships().size() == none and Shipyard.orders(yard).size() == 2, "nothing is there at once, two are ordered")
	check(e.gold == gold - 1000.0 and s.stock["wood"] == 78.0, "both are paid for: %s gold, %s wood" % [e.gold, s.stock["wood"]])
	var whole := Ship.build_time("trade")
	yards.tick(whole * 0.5)
	check(is_equal_approx(Shipyard.done(yard["orders"][0]), 0.5) and Shipyard.done(yard["orders"][1]) == 0.0, "half done, the second has to wait")
	crew.call(0.5)
	check(is_equal_approx(yards.eta(yard), whole), "half the workers take twice as long: %s" % yards.eta(yard))
	check(e.problem(yard).begins_with("Short of workers"), "and the yard says so: %s" % e.problem(yard))
	crew.call(0.0)
	yards.tick(1000.0)
	check(g.fleet.own_ships().size() == none and yards.eta(yard) == INF, "without workers nothing moves")

	# the panel shows it, the slip too
	crew.call(1.0)
	g.selected = yard
	g._selection_changed()
	var words: Array = g.hud.panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(UiTheme.clock(whole * 0.5) in words, "the panel says how long it still takes: %s" % [words])
	g._update_workers()
	check(yard["node"].get_node("Slip").mesh != null and yard["worker"].active, "a hull stands on the slip and somebody works on it")

	# saved and loaded
	var row: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack(w, e, g.fleet.ships)))["buildings"].filter(func(r: Dictionary) -> bool: return r["type"] == "shipwright")[0]
	check(row["orders"].size() == 2 and is_equal_approx(row["orders"][0]["left"], whole * 0.5), "orders are saved: %s" % [row.get("orders")])

	# finished: the ship lies in the water, and the key for ships goes to it
	yards.tick(whole * 0.5)
	check(g.fleet.own_ships().size() == none + 1 and Shipyard.orders(yard).size() == 1, "after its time the ship is there")
	check(g.message.contains(g.fleet.own_ships().back().title), "and the news say so: %s" % g.message)
	g.next_ship()
	check(g.fleet.selected_ship == g.fleet.own_ships().back(), "V goes to the new ship")

	# taken back, and too many
	gold = e.gold
	var sails: float = s.stock["sails"]
	g.fleet.cancel_ship(yard, 0)
	check(e.gold == gold + 700.0 and s.stock["sails"] == sails + 6.0 and Shipyard.orders(yard).is_empty(), "a cancelled order is paid back")
	check(yard["node"].get_node("Slip").mesh == null, "the slip is empty")
	for k in Shipyard.MOST:
		check(yards.order(yard, "trade"), "order %d" % k)
	check(not yards.order(yard, "trade") and yards.problem(yard, "trade").contains("ordered"), "no more than %d" % Shipyard.MOST)
	gold = e.gold
	yards.scrap(yard)
	check(e.gold == gold + 300.0 * Shipyard.MOST, "a yard pulled down pays its orders back")

	# the Jade isles build junks and nothing else, from poles
	var bamboo: Dictionary = debug._place_near("shipwright", Tile.from_plane(w.harbours[3]))
	check(not bamboo.is_empty() and w.region(bamboo["island"]) == "east", "room for a shipwright on Lianhua")
	check(yards.kinds(bamboo) == ["junk"] and yards.kinds(yard) == ["trade", "gaulos", "warship"], "each side builds its own ships")
	check(yards.problem(yard, "junk").begins_with("Only on") and yards.problem(bamboo, "trade").begins_with("Only on"), "and not the other's")
	e.reached_east = 1
	check(yards.problem(bamboo, "junk").begins_with("Unlocks when Gong"), "it waits for the Gong: " + yards.problem(bamboo, "junk"))
	e.reached_east = 2
	e.gold = 9000.0
	var store := e.isle(bamboo["island"])
	store.stock["poles"] = 30.0
	check(yards.order(bamboo, "junk") and store.stock["poles"] == 6.0, "24 poles, no wood and no sails")
	var hands: int = e.worker_tier(w.types["shipwright"], bamboo["island"])
	store.need = {hands: 20}
	store.have = {hands: 20}
	yards.tick(Ship.build_time("junk"))
	var junk: Ship = g.fleet.own_ships().back()
	check(junk.kind == "junk" and junk.room("clay") == 8.0 * Ship.SLOT and junk.knots() < Ship.SPEED, "a big slow ship lies in the water")

	# sandbox: at once and free
	e.sandbox = true
	gold = e.gold
	var before: int = g.fleet.own_ships().size()
	g.fleet.build_ship(yard, "gaulos")
	check(g.fleet.own_ships().size() == before + 1 and e.gold == gold, "in sandbox it is there at once and free")
	e.sandbox = false
	print("tests: %d failure(s)" % failures)
	quit(failures)
