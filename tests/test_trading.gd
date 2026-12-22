extends SceneTree
## Trade routes: what each stop's plan brings ashore and takes aboard, that nothing is lost or made on the way, old and
## new saves, and the trading screen on which it is all planned.
## Run: python tests/run.py trading

var failures := 0
var g: Node
var w: World
var e: Economy
var hud: Hud


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Ship.SLOT = 40  # its own number, whatever the rules sheet says
	_plans()
	_forecast()
	await _screen()
	_supply()
	print("tests: %d failure(s)" % failures)
	quit(failures)


## Three harbours on three islands and a trireme, without the game round them.
func _plans() -> void:
	var t := World.new()
	t.load_types()
	t.fill(18, 6, World.T.GRASS)
	for k in 2:
		t.islands.append({"name": "Other", "fertility": []})
	for h: Vector2i in t.island:
		t.island[h] = h.x / 6
	var quays := range(3).map(func(k: int) -> Dictionary: return t.add("warehouse", [Vector2i(k * 6, 0)] as Array[Vector2i]))
	var ec := Economy.new(t)
	var ship := Ship.new()
	ship.stops = quays.slice(0, 2)
	var stock := func(k: int) -> Dictionary: return ec.isle(k).stock
	var all := func(good: String) -> float:
		return ship.cargo.get(good, 0.0) + range(3).reduce(func(n: float, k: int) -> float: return n + ec.isle(k).stock.get(good, 0.0), 0.0)

	# amounts and what the island keeps; with two stops the other end unloads by itself
	stock.call(0).merge({"wood": 100.0, "fish": 30.0}, true)
	ship.set_aboard(0, "wood", 40)
	ship.set_aboard(0, "fish", 40)
	ship.set_keep(0, "fish", 20)
	check(ship.plans[1]["ashore"] == {"wood": Ship.ALL, "fish": Ship.ALL}, "the other end brings it ashore: %s" % [ship.plans[1]])
	ec.trade(ship, 0)
	check(ship.cargo == {"wood": 40.0, "fish": 10.0} and stock.call(0)["fish"] == 20.0, "40 wood, and only the fish over 20: %s" % ship.cargo)
	ec.trade(ship, 1)
	check(ship.cargo.is_empty() and stock.call(1)["wood"] == 40.0 and stock.call(1)["fish"] == 10.0, "all ashore: %s" % stock.call(1))
	stock.call(0)["fish"] = 12.0
	ec.trade(ship, 0)
	check(not ship.cargo.has("fish") and stock.call(0)["fish"] == 12.0, "less than what is kept: nothing goes")

	# no room ashore: it stays aboard, is not loaded twice, and the route knows
	var cap: float = ec.capacity(1)
	stock.call(1)["wood"] = cap - 10.0
	ec.trade(ship, 1)
	check(ship.cargo == {"wood": 30.0} and ship.stuck == {"wood": 1}, "30 found no room: %s, %s" % [ship.cargo, ship.stuck])
	ec.trade(ship, 0)
	check(ship.cargo["wood"] == 40.0, "topped up to 40, not 70: %s" % ship.cargo)
	stock.call(1)["wood"] = 0.0
	ec.trade(ship, 1)
	check(ship.stuck.is_empty() and ship.cargo.is_empty(), "with room again all is well")

	# three stops: a part ashore at the second, the rest at the third, which sends something home
	ship.add_stop(quays[2])
	for k in 3:
		stock.call(k).clear()
	stock.call(0)["olives"] = 500.0
	stock.call(2)["wool"] = 500.0
	ship.plans = [Ship.new_plan(), Ship.new_plan(), Ship.new_plan()]
	ship.set_aboard(0, "olives", 60)
	check(ship.plans[1]["ashore"].is_empty() and ship.plans[2]["ashore"].is_empty(), "with three stops the player says where")
	ship.set_ashore(1, "olives", 25)
	ship.set_ashore(2, "olives", Ship.ALL)
	ship.set_aboard(2, "wool", 40)
	ship.set_ashore(0, "wool", Ship.ALL)
	for leg in 7:  # two rounds and back home
		ec.trade(ship, leg % 3)
		check(is_equal_approx(all.call("olives"), 500.0) and is_equal_approx(all.call("wool"), 500.0), "nothing is lost or made at stop %d" % leg)
	check(stock.call(1)["olives"] == 50.0 and stock.call(2)["olives"] == 70.0 and stock.call(0)["wool"] == 80.0, "25 and 35 a round, 40 wool back: %s %s %s" % [stock.call(0), stock.call(1), stock.call(2)])

	# goods the route doesn't know come off, a stop taken out of the middle takes its plan with it
	ship.cargo = {"marble": 5.0}
	ec.trade(ship, 1)
	check(stock.call(1).get("marble") == 5.0, "what is not on the route comes off")
	ship.leg = 2
	ship.remove_stop(1)
	check(ship.stops == [quays[0], quays[2]] and ship.leg == 1 and ship.plans[1]["aboard"] == {"wool": 40}, "the third is the second now: %s" % [ship.plans])
	ship.set_aboard(1, "wool", 0)
	check(not ship.lands("wool"), "what nobody loads need not be unloaded")
	ship.free()


func _forecast() -> void:
	var ship := Ship.new()
	for good: String in ["wood", "fish", "olives", "wool"]:
		ship.set_aboard(0, good, 40)
	var one: Dictionary = ship.forecast()[0]
	check(one["short"] == {"wool": 40.0} and one["leave"].size() == 3, "three slots: the fourth good doesn't fit: %s" % one)
	ship.plans = [Ship.new_plan(), Ship.new_plan()]
	ship.set_aboard(1, "wood", 40)
	check(ship.forecast()[0]["arrive"] == {"wood": 40.0}, "what the last stop loads is aboard at the first")
	ship.plans = [Ship.new_plan(), Ship.new_plan()]
	ship.set_aboard(0, "wood", 40)
	ship.plans[1]["ashore"].clear()
	check(ship.forecast()[0]["leave"] == {"wood": 40.0} and ship.forecast()[0]["short"].is_empty(), "never unloaded it doesn't pile up")
	# routes from before: all there was, sharing the hold
	ship.plans = [Ship.new_plan(), Ship.new_plan()]
	ship.take_transfers({"wood": [0.0, 1.0], "fish": [0.0, 1.0], "wool": [1.0, 0.0], "wine": [0.0, 3.0]})
	check(ship.plans == [{"ashore": {"wool": Ship.ALL}, "aboard": {"wood": 40, "fish": 40}, "keep": {}}, {"ashore": {"wood": Ship.ALL, "fish": Ship.ALL}, "aboard": {"wool": 120}, "keep": {}}], "an old route: %s" % [ship.plans])
	ship.free()


# --- the screen ------------------------------------------------------------------

func button(text: String, under: Node = null) -> Button:
	for b: Button in (under if under else hud.trade).find_children("*", "Button", true, false):
		if b.text == text and not b.is_queued_for_deletion():
			return b
	check(false, "there is a button '%s'" % text)
	return Button.new()


func cell(good: String) -> Button:
	var k: int = hud.trade._goods().find(good)
	check(k >= 0, "%s has a cell" % good)
	return hud.trade._store.get_child(maxi(k, 0))


func press(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = true
	g._unhandled_input(ev)


func _screen() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)
	w = g.world
	e = g.economy
	hud = g.hud
	var trade: Control = hud.trade
	press(KEY_T)
	check(trade.visible and trade.ship == null, "T opens it, also without a ship")
	press(KEY_ESCAPE)
	check(not trade.visible, "Esc closes it")
	var debug: RefCounted = load("res://scripts/debug_views.gd").new(g)
	var quays: Array = debug.three_harbours()
	check(quays.size() == 3, "three harbours")
	for k in 3:
		e.isle(quays[k]["island"]).stock.clear()
	e.isle(quays[0]["island"]).stock.merge({"wood": 45.0, "fish": 30.0})
	e.isle(quays[1]["island"]).stock["wool"] = 45.0
	var ship: Ship = g.fleet._spawn_ship(g.sea.dock(quays[0]))
	g.fleet.selected_ship = ship
	g._selection_changed()
	var name_of := func(k: int) -> String: return w.islands[quays[k]["island"]]["name"]

	# from nothing to under way, counting the clicks: the route line, two harbours, a good at each, set sail
	var clicks := 1
	hud.panel.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return Hud.HoverCard.words(b).contains("Trade route"))[0].pressed.emit()
	check(trade.visible and trade.ship == ship and not hud.store_panel.visible and not hud.panel.visible, "the ship's panel opens it")
	for k in 2:
		button(name_of.call(k)).pressed.emit()
		clicks += 1
		if k == 0:
			check(button(name_of.call(0)).disabled, "not the same harbour twice in a row")
	check(ship.stops.size() == 2 and g.fleet.route_ok(ship) and ship.path.is_empty() and not g.fleet.on_route(ship), "it waits while the route is planned")
	check(button("Set sail").disabled, "with nothing to carry it can't set sail")
	trade.pick_stop(0)
	cell("wood").pressed.emit()
	trade.pick_stop(1)
	cell("wool").pressed.emit()
	clicks += 4
	check(ship.plans == [{"ashore": {"wool": 0}, "aboard": {"wood": 40}, "keep": {}}, {"ashore": {"wood": 0}, "aboard": {"wool": 40}, "keep": {}}], "planned by clicks: %s" % [ship.plans])
	check(g.fleet.route_problem(ship) == "", "nothing is wrong with it: " + g.fleet.route_problem(ship))
	button("Set sail").pressed.emit()
	clicks += 1
	check(clicks < 10 and g.fleet.on_route(ship), "%d clicks and it sails" % clicks)
	for k in 4000:
		ship._process(0.1)
		if ship.leg == 0 and ship.wait > 0.0 and ship.cargo.is_empty() == false and e.isle(quays[0]["island"]).stock.get("wool", 0.0) > 0.0:
			break
	check(e.isle(quays[1]["island"]).stock.get("wood", 0.0) == 40.0 and e.isle(quays[0]["island"]).stock.get("wool", 0.0) == 40.0, "wood there and wool back: %s, %s" % [e.isle(quays[1]["island"]).stock, e.isle(quays[0]["island"]).stock])

	# a third harbour while it is under way: it sails on
	button("+ Harbour").pressed.emit()
	button(name_of.call(2)).pressed.emit()
	check(ship.stops.size() == 3 and trade.stop == 2 and g.fleet.on_route(ship), "one more harbour, and it is still on its way")
	var arriving: Dictionary = ship.forecast()[2]["arrive"]
	check(arriving.has("wool"), "wool passes by there: %s" % arriving)
	button(str(int(arriving["wool"]))).pressed.emit()
	check(ship.plans[2]["ashore"] == {"wool": Ship.ALL}, "a click brings it ashore there")
	button("−", trade._plan).pressed.emit()
	check(ship.plans[2]["ashore"]["wool"] == int(arriving["wool"]) - 5, "or a part of it")

	# saved and loaded
	var plans := ship.plans.duplicate(true)
	g.save_game()
	SaveGame.wait_write()
	g.load_game()
	ship = g.fleet.own_ships()[0]
	check(ship.plans == plans and ship.stops.size() == 3, "the plans are back: %s" % [ship.plans])
	check(ship.plans[0]["aboard"]["wood"] is int, "as whole numbers")
	trade.refresh()
	check(trade.ship == ship, "the screen shows the ship that was loaded, not the old one")

	# a harbour that is gone, pause, and forgetting it all
	button("Pause").pressed.emit()
	check(not g.fleet.on_route(ship) and ship.path.is_empty(), "paused")
	w.remove_at(ship.stops[1]["tiles"][0])
	check(g.fleet.route_problem(ship) == "Choose harbour 2", "a harbour is gone: " + g.fleet.route_problem(ship))
	trade.pick_stop(1)
	check(button(w.islands[ship.stops[0]["island"]]["name"]).disabled, "another can be picked, not its neighbour")
	button("Clear route").pressed.emit()
	check(ship.stops.size() == 3, "it asks first")
	button("Sure?").pressed.emit()
	check(ship.stops == [{}, {}] and not ship.loads("wood"), "then the route is gone")

	# one big screen at a time
	hud.production.toggle()
	check(not trade.visible and hud.production.visible, "the ledger takes its place")
	trade.toggle()
	check(trade.visible and not hud.production.visible, "and the other way round")
	hud.store_panel.toggle()
	check(not trade.visible and hud.store_panel.visible, "so does the storage")


## What runs out and gets a warning, what is worth trading, several ships on one route, and the lines on the sea.
func _supply() -> void:
	var trade: Control = hud.trade
	for s: Ship in g.fleet.own_ships():
		g.fleet._on_ship_removed(s)
		g.fleet.ships.erase(s)
		s.queue_free()
	var debug: RefCounted = load("res://scripts/debug_views.gd").new(g)
	var quays: Array = debug.three_harbours()
	var a: int = quays[0]["island"]
	var b: int = quays[1]["island"]
	var sup: RefCounted = g.supply
	var row := func(made: float, used: float) -> Dictionary: return {"made": made, "houses": used, "work": 0.0, "makers": [{}], "stalled": 0}
	sup.ledgers = {a: {"olives": row.call(4.0, 1.0)}, b: {"olives": row.call(0.0, 2.0), "bread": row.call(0.0, 1.0)}}
	e.isle(b).stock = {"olives": 8.0}
	check(sup.shortage(b) == "Olives: 4 min left", "it warns in time, and not of bread the island never had: " + sup.shortage(b))
	sup.ledgers[b]["flour"] = {"made": 3.0, "houses": 0.0, "work": 4.0, "makers": [{}], "stalled": 0}
	sup.ledgers[b]["clay"] = {"made": 0.0, "houses": 0.0, "work": 2.0, "makers": [], "stalled": 0}
	e.isle(b).stock = {"olives": 40.0, "flour": 0.0, "clay": 40.0}
	check(sup.shortage(b) == "", "bakers who could bake more than there is flour are no alarm: " + sup.shortage(b))
	e.isle(b).stock["clay"] = 6.0
	check(sup.shortage(b) == "Clay: 3 min left", "but clay that only ships bring is one: " + sup.shortage(b))
	sup.ledgers[b].erase("flour")
	sup.ledgers[b].erase("clay")
	e.isle(b).stock = {"olives": 40.0}
	check(sup.shortage(b) == "", "plenty left: no warning")
	var tips: Array = sup.tips()
	check(tips.size() == 1 and tips[0]["good"] == "olives" and tips[0]["from"] == a and tips[0]["to"] == b and tips[0]["rate"] == 2.0, "olives are worth trading: %s" % [tips])
	check(sup.carrier(tips[0]) == null, "nobody to carry them")

	# a click on the tip plans it for the ship without a route
	var one: Ship = g.fleet._spawn_ship(g.sea.dock(quays[0]))
	var two: Ship = g.fleet._spawn_ship(g.sea.dock(quays[0]))
	trade.open(one)
	trade.take_tip(tips[0])
	check(g.fleet.route_problem(one) == "" and one.plans[0] == {"ashore": {}, "aboard": {"olives": 40}, "keep": {"olives": 20}} and not g.fleet.on_route(one), "planned, and waits for Set sail: %s" % [one.plans])
	check(sup.tips().size() == 1, "still worth it while the ship lies at anchor")
	button("Set sail").pressed.emit()
	check(sup.shipped(b, "olives") and sup.tips().is_empty(), "then it is taken care of")
	e.isle(b).stock["olives"] = 2.0
	check(sup.shortage(b) == "", "no alarm while a ship is bringing some")
	e.isle(b).stock["olives"] = 0.0
	check(sup.shortage(b).contains("the ship brings too little"), "but one when it brings too little: " + sup.shortage(b))

	# a second ship on the same route: every change counts for both
	button("+ Ship").pressed.emit()
	button(two.title).pressed.emit()
	check(is_same(one.stops, two.stops) and g.fleet.on_route(two) and one.leg != two.leg, "it sails along, at the other end")
	g.fleet.add_stop(two, quays[2])
	one.set_aboard(1, "wood", 20)
	check(one.stops.size() == 3 and two.plans[1]["aboard"] == {"wood": 20}, "a change to one is a change to both")
	two.leg = 2
	g.fleet.remove_stop(one, 2)
	check(two.leg < 2 and one.leg < 2 and two.stops.size() == 2, "a stop less: both are bound for one that is there")
	g.lanes._gen = -1
	var legs: Array = g.lanes.legs()
	check(legs.size() == 1, "one line for both ships and both ways: %d" % legs.size())
	var way: Variant = g.lanes.way(legs[0][0], legs[0][1])
	check(way != null and way.size() >= 2 and g.sea.is_sea(way[0].lerp(way[1], 0.5)), "it lies on the water")
	g.save_game()
	SaveGame.wait_write()
	g.load_game()
	var own: Array = g.fleet.own_ships()
	check(own.size() == 2 and is_same(own[0].stops, own[1].stops) and is_same(own[0].plans, own[1].plans), "still one route after loading")
	g.fleet.clear_route(own[0])
	check(g.fleet.route_ok(own[1]) and not g.fleet.route_ok(own[0]), "one leaves it, the other keeps it")
