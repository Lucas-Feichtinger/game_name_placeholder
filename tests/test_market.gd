extends SceneTree
## Buying and selling with others: Kythera as a stop on a route, its prices, soldiers for hire, the player's own market.
## Two real players: tests/test_multiplayer.gd. Run: python tests/run.py market

const Market := preload("res://scripts/market.gd")

var failures := 0
var g: Node
var w: World
var e: Economy
var m: RefCounted


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


## Sails a ship until it has left stop k, at most `secs` of its time.
func until(s: Ship, is_so: Callable, secs := 240.0) -> bool:
	var t := 0.0
	while t < secs:
		s._process(0.1)
		t += 0.1
		if is_so.call():
			return true
	return false


func _run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	while not g.is_processing():
		await process_frame
	g.set_process(false)
	w = g.world
	e = g.economy
	m = g.market
	e.sandbox = false

	# what things are worth: more than they cost to make, the more goes into them the more
	for good: String in g.GOODS:
		check(m.fair(good) >= 1, "%s has a price" % good)
	check(m.fair("bread") > m.fair("flour") and m.fair("flour") > m.fair("grain"), "bread is worth more than its flour, and that more than its grain")
	print("  fair prices: ", g.GOODS.map(func(x: String) -> String: return "%s %d" % [x, m.fair(x)]))
	var post: Dictionary = m.stop("Kythera")
	check(post and g.sea.is_free(Tile.to_plane(post["berth"])), "a ship can lie at Kythera")
	check(m.places().size() == 1 and is_same(m.places()[0], post), "Kythera is the only place of others when one plays alone")
	for good: String in Market.rule("sells", {}, "kythera"):
		check(good in g.GOODS, "%s, which Kythera sells, is a good" % good)
		check(good not in Market.rule("buys", [], "kythera"), "%s is not both sold and bought there" % good)
	for good: String in Market.rule("buys", [], "kythera"):
		check(good in g.GOODS and m.quote(post, good, 1.0, false) < m.fair(good), "%s: Kythera pays less than the fair price" % good)

	# a harbour, a ship, a route: wine there, armour back
	var hb := {}
	for h: Vector2i in Tile.within(Tile.from_plane(w.harbours[0]), 40):
		if hb.is_empty() and w.island.get(h, -1) == 0 and w.check("warehouse", h, 0).is_empty() and g.sea.has_dock({"tiles": w.footprint("warehouse", h, 0)}):
			hb = w.place("warehouse", h, 0)
			g._add_view(hb)
	var s: Ship = g.fleet._spawn_ship(g.sea.dock(hb))
	var stock: Dictionary = e.isle(0).stock
	stock["wine"] = 90.0
	e.gold = 20000.0
	g.hud.trade.open(s)
	var ts: Control = g.hud.trade
	check(ts.harbours().any(func(b: Dictionary) -> bool: return b.has("market")), "the trading screen offers Kythera")
	ts.choose(hb)
	ts.pick_stop(1)
	ts.choose(post)
	ts.pick_stop(1)
	check(g.fleet.route_ok(s) and ts._at_market(), "it is a stop")
	ts.sell_here("wine")
	check(s.plans[0]["aboard"].get("wine") == Ship.SLOT and s.plans[1]["ashore"].has("wine"), "a click on what they buy plans it at both ends: %s" % [s.plans])
	s.set_aboard(1, "armour", 5)
	check(s.plans[0]["ashore"].has("armour"), "what is bought there is brought home")
	ts.refresh()
	check(ts._visit_worth() != 0, "the screen says what a visit is worth")
	check(g.fleet.route_problem(s) == "", "nothing is wrong with the route: %s" % g.fleet.route_problem(s))
	check(g.lanes.legs().size() == 1 and g.lanes.way(hb, post) != null, "the route is drawn on the sea")
	var pays: int = m.quote(post, "wine", 40, false)
	var costs: int = m.quote(post, "armour", 5, true)
	check(pays > 0 and pays < 40 * m.fair("wine") and costs > 5 * m.fair("armour"), "it pays less than fair and charges more: %d, %d" % [pays, costs])
	var gold := e.gold
	g.fleet.set_sail(s)
	check(until(s, func() -> bool: return s.leg == 1), "it loads and sails")
	check(absf(s.cargo.get("wine", 0.0) - 40.0) < 0.01 and absf(stock["wine"] - 50.0) < 0.01, "with 40 wine: %s" % s.cargo)
	check(until(s, func() -> bool: return s.leg == 0), "it calls at Kythera and leaves again")
	check(not s.cargo.has("wine") and absf(s.cargo.get("armour", 0.0) - 5.0) < 0.01, "wine for armour: %s" % s.cargo)
	check(absf(e.gold - (gold + pays - costs)) < 2.0 and s.earned == pays - costs, "at the prices shown: %d, not %d" % [e.gold - gold, pays - costs])
	check(m.quote(post, "wine", 40, false) == 0 and m.quote(post, "armour", 5, true) > costs, "it has enough wine now, and armour is dearer")
	check(until(s, func() -> bool: return s.leg == 1) and absf(stock.get("armour", 0.0) - 5.0) < 0.01, "the armour comes home: %s" % stock.get("armour"))
	check(until(s, func() -> bool: return s.leg == 0) and s.cargo.has("wine") and s.stuck.has("wine"), "what they don't want stays aboard")
	check(g.fleet.route_problem(s).begins_with("Kythera has enough"), "and the route says so: %s" % g.fleet.route_problem(s))
	for k in 60 * 15:
		m.tick(1.0)
	check(m.quote(post, "wine", 40, false) == pays or m.friends("Kythera"), "after a quarter of an hour it pays as before")

	# nobody buys what he can't pay
	e.gold = 700.0
	var took: Dictionary = m.settle("Kythera", "buy", {"armour": 10.0}, e.gold, "host")
	check(took.is_empty() or took["armour"][1] <= 700, "no more than the purse holds: %s" % [took])
	check(m.settle("Kythera", "buy", {"wine": 5.0}, 9999.0, "host").is_empty() and m.settle("Kythera", "sell", {"armour": 5.0}, 0.0, "host").is_empty(), "nothing it doesn't deal in")
	check(m.settle(hb["tiles"][0], "buy", {"wine": 5.0}, 9999.0, "guest").is_empty(), "nobody buys at our harbour before we trade")

	# soldiers for friends
	g.fleet.anchor(s)
	s.position = Tile.to_world(post["berth"])
	s.cargo.clear()
	s.wait = 0.0
	e.gold = 9000.0
	w.market["posts"]["Kythera"]["credit"]["host"] = 0.0
	check(m.post_at(s) == "Kythera" and m.hire_problem(s, "Kythera") != "", "strangers get no soldiers")
	w.market["posts"]["Kythera"]["credit"]["host"] = 15000.0
	check(m.friends("Kythera") and m.hire_problem(s, "Kythera") == "", "friends do: %s" % m.hire_problem(s, "Kythera"))
	g.fleet.selected_ship = s
	ts.toggle()
	g._selection_changed()
	await process_frame
	m.hire(s, "Kythera")
	check(s.troops.size() == 1 and s.troops[0].kind == "spartans" and e.gold == 9000.0 - m.hire_price("Kythera"), "a squad comes aboard")
	check(m.hire_problem(s, "Kythera").begins_with("The next"), "the next needs a while: %s" % m.hire_problem(s, "Kythera"))
	check(g.army.squads[-1].men.size() == 8, "eight men")
	g._selection_changed()

	# our own market
	check(m.offer(0, "wine")["above"] == -1, "nothing is offered unasked")
	m.set_offer(0, "wine", "above", 30)
	m.set_offer(0, "copper", "until", 20)
	m.set_offer(0, "wine", "price", 900)
	stock["wine"] = 55.0
	var b: Dictionary = m._my_boards()
	check(b.is_empty() == (not w.is_mine(0)) and b[0]["sells"]["wine"] == [25, 2 * m.fair("wine")] and b[0]["buys"]["copper"] == [20, m.fair("copper")], "the board: %s" % [b])
	m.set_offer(0, "wine", "until", 60)
	check(m.offer(0, "wine")["above"] >= m.offer(0, "wine")["until"], "it never buys what it would sell at once")
	w.set_second(1)
	ts.open(s)
	ts.pick_market()
	await process_frame
	check(ts.selling and ts.find_children("*", "Button", true, false).any(func(x: Button) -> bool: return x.text == "Sell"), "the market can be set up")
	# a deal with the other player, as his computer would ask for it
	m.set_offer(0, "wine", "until", 0)
	m.set_offer(0, "wine", "above", 30)
	w.trading = true
	stock["wine"] = 55.0
	e.gold = 50000.0
	gold = e.gold
	var done: Dictionary = m.settle(hb["tiles"][0], "buy", {"wine": 40.0}, 999999.0, "guest")
	check(done["wine"][0] == 25.0 and stock["wine"] == 30.0 and e.gold == gold + done["wine"][1], "the visitor gets what is over 30, we get the gold: %s" % [done])
	done = m.settle(hb["tiles"][0], "sell", {"copper": 50.0, "wine": 5.0}, 0.0, "guest")
	check(done.keys() == ["copper"] and stock["copper"] == 20.0, "we buy 20 copper and no wine: %s" % [done])
	w.war = true
	check(m.settle(hb["tiles"][0], "buy", {"wine": 1.0}, 999999.0, "guest").is_empty(), "nobody trades in war")
	w.war = false

	# saved and loaded
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.packed()))
	g._take_up(d)
	var s2: Ship = g.fleet.ships[0]
	check(g.fleet.route_ok(s2) and s2.stops[1].get("market") == "Kythera", "the stop is in the save: %s" % [s2.stops[1].get("market")])
	check(m.offer(0, "wine")["above"] == 30 and m.offer(0, "copper")["until"] == 20 and m.credit("Kythera") >= 15000.0, "and the market")
	print("tests: %d failure(s)" % failures)
	quit(failures)
