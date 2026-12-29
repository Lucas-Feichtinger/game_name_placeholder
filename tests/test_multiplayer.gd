extends SceneTree
## Run: python tests/run.py multiplayer   (exit code = number of failures)
## Two copies of the game on this computer: this one opens a game, starts the other (told by MP_GUEST), and
## both build, sail, claim, fight, part and meet again. The guest writes what it finds wrong into a file.

const Net := preload("res://scripts/net.gd")
const PORT := 24611
const MAP := {"seed": 4242, "size": 0, "island_size": 1, "fertile": 1, "variety": 1, "shape": 0, "maker": World.Archipelago.VERSION}  # made anew on both computers
const HOME := 2  # the host starts there, and the guest takes Thera
const SAID := "user://guest_said.txt"

var failures := 0
var guest := false
var g: Node


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: %s: %s" % ["guest" if guest else "host", what])
		if guest:
			note("FAIL " + what)


func note(what: String) -> void:
	var f := FileAccess.open(SAID, FileAccess.READ_WRITE if FileAccess.file_exists(SAID) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(what)
	f.close()


func said() -> String:
	return FileAccess.get_file_as_string(SAID) if FileAccess.file_exists(SAID) else ""


func _init() -> void:
	guest = OS.has_environment("MP_GUEST")  # not an argument: with one the home screen steps aside
	_run.call_deferred()


## Until it is so, or `secs` have gone by.
func until(is_so: Callable, secs := 20.0) -> bool:
	var end := Time.get_ticks_msec() + secs * 1000.0
	while Time.get_ticks_msec() < end:
		if is_so.call():
			return true
		await process_frame
	return false


func pause(secs: float) -> void:
	await until(func() -> bool: return false, secs)


func game(next: Dictionary) -> void:
	World.next = next
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	while not g.is_processing():
		await process_frame
	g.set_process_unhandled_input(false)


## A harbour on an island, and the free tiles round it.
func harbour(i: int) -> Dictionary:
	var w: World = g.world
	for h: Vector2i in Tile.within(Tile.from_plane(w.harbours[i]), 40):  # from the bay: a search of the whole island takes so long that the line is cut
		if w.island.get(h, -1) == i and w.check("warehouse", h, 0).is_empty() and g.sea.has_dock({"tiles": w.footprint("warehouse", h, 0)}):
			var b := w.place("warehouse", h, 0)
			g._add_view(b)
			return b
	return {}


func build(id: String, i: int, n: int, near: Vector2i) -> Array:
	var out := []
	for d in 60:
		for h in Tile.within(near, d):
			if out.size() < n and Tile.distance(h, near) == d and g.world.island.get(h, -1) == i and g.world.check(id, h, 0).is_empty():
				var b: Dictionary = g.world.place(id, h, 0)
				g._add_view(b)
				out.append(b)
	return out


func open_ground(i: int) -> Vector2:
	var w: World = g.world
	var c := Tile.from_plane(w.islands[i]["center"])
	for d in 60:
		for h in Tile.within(c, d):
			if Tile.distance(h, c) == d and Tile.within(h, 4).all(func(n: Vector2i) -> bool: return w.island.get(n, -1) == i and w.terrain[n] in [World.T.GRASS, World.T.SAND] and not w.occupant.has(n) and not w.cliff(h, n)):
				return Tile.to_plane(h)
	return Vector2.INF


func _run() -> void:
	if not OS.has_environment("GAME_TEST"):
		print("Run this with: python tests/run.py multiplayer")
		quit(1)
		return
	if guest:
		await _guest()
	else:
		await _host()
	quit(failures)


func start_guest() -> void:
	OS.set_environment("MP_GUEST", "1")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/test_multiplayer.gd", "--quit-after", "20000"])
	OS.unset_environment("MP_GUEST")


# --- the one who opens the game ------------------------------------------------------------------

func _host() -> void:
	check(not Net.addresses().any(func(a: Array) -> bool: return a[0].begins_with("127.")), "addresses for a friend: %s" % [Net.addresses()])
	await game({"map": MAP, "sandbox": true, "home": HOME})
	var w: World = g.world
	check(w.home == HOME and w.is_mine(HOME) and w.owner(0) == "" and w.second < 0, "the host starts where they picked, Thera is free")
	check(g.economy.isle(HOME).stock.get("wood", 0.0) > 0.0, "with their goods")
	check(0 in w.starts() and HOME not in w.starts() and w.starts().all(func(i: int) -> bool: return World.can_start(w.islands[i])), "free to start on: %s" % [w.starts()])
	var net := Net.get_or_make(self)
	net.my_name = "Hera"
	net.attach(g)
	check(net.open(PORT) == "", "the game is open")
	start_guest()
	check(await until(func() -> bool: return net.state == net.ON, 60.0), "a guest comes: state %d %s" % [net.state, net.trouble])
	if net.state != net.ON:
		return
	check(w.second == 0, "the guest got the island they picked: %d" % w.second)
	for i: int in [w.home, w.second]:
		for f: String in ["grain", "olives", "flax", "copper"]:
			check(f in w.islands[i]["fertility"], "%s grows on %s" % [f, w.islands[i]["name"]])
	check(net.other == "Zeus" and w.rival == "Zeus", "and has a name")
	check(w.colour == 0 and w.rival_colour == 1, "both chose red: the guest gets blue: %d %d" % [w.colour, w.rival_colour])

	# towns
	var hb := harbour(HOME)
	var homes := build("house", HOME, 6, w.hub(hb))
	build("path", HOME, 12, w.hub(hb))
	check(await until(func() -> bool: return w.foreign.size() >= 5), "the guest's town is seen here: %d, state %d" % [w.foreign.size(), net.state])
	check(w.owner(w.second) == "rival", "their island is theirs")
	check(g._claim_problem(w.second) != "", "nobody builds on it here, not even in sandbox")
	check(w.foreign.all(func(b: Dictionary) -> bool: return b.has("node") and b["island"] == w.second), "each has its picture")
	check(not w.buildings.any(func(b: Dictionary) -> bool: return b.has("foreign")), "and none of them is run by the rules here")
	check(w.remove_at(w.foreign[0]["tiles"][0]).is_empty(), "nor pulled down")
	check(await until(func() -> bool: return w.foreign.any(func(b: Dictionary) -> bool: return b.get("tier", 0) == 2)), "a house of theirs moved up")
	w.remove_at(homes[0]["tiles"][0])
	homes[0]["node"].queue_free()

	# ships
	var ship: Ship = g.fleet._spawn_ship(g.sea.dock(hb))
	ship.title = "Argo"
	check(await until(func() -> bool: return g.fleet.ships.any(func(s: Ship) -> bool: return s.remote and s.title == "Nike")), "their ship is here")
	var theirs: Ship = g.fleet.ships.filter(func(s: Ship) -> bool: return s.remote)[0]
	check(theirs not in g.fleet.own_ships() and theirs.is_enemy(), "and nobody here commands it")
	var was := theirs.plane_pos()
	check(await until(func() -> bool: return theirs.plane_pos().distance_to(was) > 5.0), "it sails")

	# one island, both claim it: the host's
	var free := range(w.islands.size()).filter(func(i: int) -> bool: return w.owner(i) == "" and w.region(i) == "west")
	net._say(["test", "claim", free[0]])
	w.claim_island(free[0])
	await pause(3.0)
	check(w.is_mine(free[0]), "an island both claim goes to the host")

	# speed
	g.set_speed(4.0)
	await pause(1.0)

	# trade: offered, taken, a ship of theirs sells and buys at our harbour, and the neutrals' store is one for both
	check(g.market.places().size() == 1 and not w.trading, "nobody trades at first")
	g.economy.sandbox = false
	net.tell_rules()
	var store: Economy.Isle = g.economy.isle(HOME)
	store.stock["wine"] = 50.0
	store.stock.erase("pottery")
	g.economy.gold = 20000.0
	g.market.set_offer(HOME, "wine", "above", 10)
	g.market.set_offer(HOME, "wine", "price", 120)
	g.market.set_offer(HOME, "pottery", "until", 25)
	net.trade(true)
	check(net.trade_asked and not w.trading, "the other has to agree")
	check(await until(func() -> bool: return w.trading), "they do")
	check(g.market.places().size() == 2, "their harbour can be a stop: %d" % g.market.places().size())
	check(await until(func() -> bool: return store.stock.get("pottery", 0.0) > 0.0 and store.stock.get("wine", 0.0) < 50.0, 60.0), "their ship has called: %s" % store.stock)
	await pause(1.0)
	check(absf(store.stock.get("pottery", 0.0) - 25.0) < 0.01, "it sold us the 25 we wanted: %s" % store.stock)
	check(absf(store.stock.get("wine", 0.0) - 20.0) < 0.01, "and bought 30 wine: %s" % store.stock)
	var fair_wine: int = roundi(g.market.fair("wine") * 1.2)
	check(g.economy.gold <= 20000.0 - 25 * g.market.fair("pottery") + 30 * fair_wine + 1.0, "the gold went round")
	check(await until(func() -> bool: return g.market.post("Kythera")["got"].get("oil", 0.0) > 5.0, 60.0), "what they sell on Kythera is counted here")
	check(g.market.credit("Kythera", "guest") > 0.0 and g.market.credit("Kythera") == 0.0, "as theirs")
	net._say(["test", "traded"])
	g.economy.sandbox = true
	net.tell_rules()

	# a wreck beside their ship is theirs; a lighthouse is whose soldiers stand there
	check(await until(func() -> bool: return g.places.their_wish != ""), "their wish for a wreck is known")
	await pause(1.0)
	var nike: Ship = g.fleet.ships.filter(func(s: Ship) -> bool: return s.remote)[0]
	g.places.wrecks().append({"id": 900, "x": nike.position.x, "z": nike.position.z, "good": "olives", "n": 12.0, "left": 300.0})
	check(await until(func() -> bool: return g.places.wrecks().all(func(v: Dictionary) -> bool: return v["id"] != 900)), "their ship has emptied the wreck")
	var light: Dictionary = g.places.sites("lighthouse")[0]
	var keeper: Squad = g._make_squad("hoplites", light["center"] + Vector2(0, 4), "player")
	check(await until(func() -> bool: return g.places.state(light)["bar"] > 0.02), "we take the lighthouse")
	await pause(1.0)
	g.places.state(light)["bar"] = 0.97
	check(await until(func() -> bool: return g.places.state(light)["owner"] == "player" and g.places.sail() > 1.0), "and have it")
	g.army._drop(keeper)
	await pause(1.0)
	net._say(["test", "light"])

	# the Telchines: one computer runs them, both see them; they rob and fight both, and the goods go to whoever beat them
	var t: RefCounted = g.telchines
	check(g.economy.telchines == 0 and not t.alive(), "none in Sandbox unless one wants them")
	t.choose(3)
	check(await until(func() -> bool: return t.state()["back"] > 0.0), "they are announced")
	t.state()["back"] = 0.5
	check(await until(func() -> bool: return t.alive() and t.ours().size() >= 1), "their ships are out")
	var pirate: Ship = t.ours()[0]
	await pause(1.0)
	nike = g.fleet.ships.filter(func(s: Ship) -> bool: return s.remote)[0]
	check(t._bears(nike), "what they carry is known: %s" % [nike.told])
	pirate.position = nike.position + Vector3(3, 0, 0)
	check(await until(func() -> bool: return t.state()["stolen"]["rival"].get("wine", 0.0) == 30.0), "they rob their ship too: %s" % t.state()["stolen"])
	check(nike.spared > 200.0, "and then leave it alone")
	await pause(1.0)
	net._say(["test", "robbed", t.guards().size()])
	check(await until(func() -> bool: return not is_instance_valid(pirate) or not g.fleet.ships.has(pirate), 60.0), "their warship sinks one")
	net._say(["test", "sunk"])
	check(await until(func() -> bool: return t.state()["walls"] < t.full() - 100.0, 40.0), "they are at the walls: %s" % t.state()["walls"])
	check(t.state()["last"] == "rival", "it is known who strikes")
	t.state()["walls"] = 1.0
	check(await until(func() -> bool: return not t.stands()), "the walls break")
	for s: Squad in t.guards():
		s.hp = 30.0
	check(await until(func() -> bool: return not t.alive(), 60.0), "their soldiers beat the guards")
	check(t.state()["won"] == "rival" and t.loot().is_empty() and t.state()["loot"].get("wine") == 30.0, "the goods are theirs, not ours: %s" % t.state()["loot"])
	check(await until(func() -> bool: return t.state()["loot"].is_empty(), 30.0), "and they fetch them: %s" % t.state()["loot"])
	t.choose(0)
	net._say(["test", "beaten"])
	await pause(1.0)

	# war: two squads each, on the host's island
	var at := open_ground(HOME)
	var a: Squad = g._make_squad("hoplites", at, "player")
	a.order = "hold"
	net._say(["test", "land", at + Vector2(0, 5)])
	check(await until(func() -> bool: return g.army.squads.any(func(s: Squad) -> bool: return s.remote)), "their soldiers are here")
	await pause(2.0)
	check(a.hp == a.max_hp() and not a.fighting, "in peace nobody strikes")
	net.war_warning = 3.0
	net.declare_war()
	check(not w.war and not w.trading and net.war_in > 0.0, "war comes with a warning, and closes the harbours")
	check(await until(func() -> bool: return a.hp < a.max_hp(), 30.0), "in war they do: %.0f" % a.hp)
	var foe: Array = g.army.squads.filter(func(s: Squad) -> bool: return s.remote)
	check(await until(func() -> bool: return foe.is_empty() or not is_instance_valid(foe[0]) or foe[0].hp < foe[0].max_hp() - 20.0, 30.0), "and ours strike them")
	check(await until(func() -> bool: return not g.army.squads.any(func(s: Squad) -> bool: return s.remote) or not g.army.squads.has(a), 90.0), "one of them wins")
	net._say(["test", "count", g.army.squads.filter(func(s: Squad) -> bool: return not s.remote).size()])

	# in war they take the lighthouse, where nobody of ours stands
	check(await until(func() -> bool: return g.places.state(light)["by"] == "rival", 40.0), "they are at our lighthouse")
	g.places.state(light)["bar"] = 0.97
	check(await until(func() -> bool: return g.places.state(light)["owner"] == "rival" and g.places.sail() == 1.0), "and have it now")

	# an island of theirs is taken: the wall broken, the harbour's walls too, then held
	var goal: int = w.islands.size() - 1
	for i in w.islands.size():
		if w.owner(i) == "" and not g.conquest.home(i):
			goal = i
	net._say(["test", "settle", goal])
	check(await until(func() -> bool: return g.conquest.theirs.any(func(b: Dictionary) -> bool: return b["island"] == goal and int(b.get("tier", 1)) == 2), 40.0), "their fortified harbour is seen")
	var quay: Dictionary = g.conquest.theirs.filter(func(b: Dictionary) -> bool: return b["island"] == goal)[0]
	check(await until(func() -> bool: return g.conquest.their_forts.any(func(b: Dictionary) -> bool: return b["type"] == "wall")), "and their wall")
	var piece: Dictionary = g.conquest.their_forts.filter(func(b: Dictionary) -> bool: return b["type"] == "wall")[0]
	g.conquest.strike(piece, 150.0, true)
	check(await until(func() -> bool: return piece.get("hp", 400.0) < 400.0), "what we do to it is told back: %s" % piece.get("hp", 400.0))
	g.conquest.strike(piece, 5000.0, true)
	check(await until(func() -> bool: return not w.occupant.has(piece["tiles"][0])), "broken, it is gone")
	g.conquest.strike(quay, 5000.0, true)
	check(await until(func() -> bool: return g.conquest.theirs.any(func(b: Dictionary) -> bool: return b["island"] == goal and b.get("down", false))), "the harbour's walls are broken")
	var men: Squad = g._make_squad("hoplites", w.gate(quay), "player")
	men.order = "hold"
	check(await until(func() -> bool: return g.conquest.theirs.any(func(b: Dictionary) -> bool: return b.get("siege", 0.0) > 0.02), 30.0), "we hold it")
	net._say(["test", "yield"])
	check(await until(func() -> bool: return w.is_mine(goal), 40.0), "the island is ours")
	check(w.buildings.filter(func(b: Dictionary) -> bool: return b["island"] == goal and w.is_house(b["type"])).size() == 3, "with its houses")
	check(g.economy.isle(goal).stock.get("wine", 0.0) == 9.0, "and its stores: %s" % g.economy.isle(goal).stock)
	await pause(3.0)
	check(w.is_mine(goal) and w.buildings.any(func(b: Dictionary) -> bool: return b["island"] == goal), "and stays so")
	net._say(["test", "taken"])
	var gone: int = w.islands.size() - 1  # we settle one and give it up again: it is free for both
	for i in w.islands.size():
		if w.owner(i) == "" and not g.conquest.home(i):
			gone = i
	w.claim_island(gone)
	harbour(gone)
	net._say(["test", "settled", gone])
	await pause(4.0)
	g.give_up_island(gone)
	net._say(["test", "left"])
	net.make_peace()
	check(await until(func() -> bool: return not w.war), "peace again, when both want it")

	# their game is kept here; they go and come back
	net._say(["test", "part"])
	check(await until(func() -> bool: return net.state == net.OPEN, 30.0), "the guest has left")
	check(w.guest_state.length() > 500, "their game is kept: %d" % w.guest_state.length())
	var stood := w.foreign.size()
	check(stood >= 5, "their town still stands")
	check(not g.fleet.ships.any(func(s: Ship) -> bool: return s.remote), "their ships are gone with them")
	var saved: String = g.save_game("user://two.json")
	check(saved == "", "the host saves: %s" % saved)
	var d := SaveGame.read("user://two.json")
	check(d["foreign"].size() == stood and str(d["guest"]) == w.guest_state and SaveGame.fits(d, w), "both games are in the save")
	check(await until(func() -> bool: return net.state == net.ON, 60.0), "they come back")
	check(await until(func() -> bool: return w.foreign.size() == stood), "with the same town: %d, was %d" % [w.foreign.size(), stood])
	net._say(["test", "done"])
	check(await until(func() -> bool: return "END" in said(), 30.0), "the guest has finished")
	for line in said().split("\n"):
		if line.begins_with("FAIL"):
			failures += 1
			push_error("FAIL: guest: " + line)
	print(said())
	print("tests: %d failure(s)" % failures)


# --- the one who joins ----------------------------------------------------------------------------

var told := {}

func _guest() -> void:
	var net := Net.get_or_make(self)
	net.my_name = "Zeus"
	net.set_script(_listening())
	net.my_name = "Zeus"
	net.told = told
	var next := []
	net.begin.connect(func(n: Dictionary) -> void: next.append(n))
	net.join("127.0.0.1:%d" % PORT)
	check(await until(func() -> bool: return net.state == net.CHOOSING, 40.0), "the host asks which island: %s" % net.trouble)
	var isles: Array = net.chart.get("isles", [])
	check(isles.size() > 5 and net.chart["host"] == HOME and not isles[HOME]["start"] and isles[0]["start"] and "copper" in isles[0]["grows"], "the chart shows what is free")
	net.pick(HOME)
	check(await until(func() -> bool: return net.trouble != "" and not net.picked), "an island that is taken can't be had")
	check(net.state == net.CHOOSING and next.is_empty(), "and another can be picked")
	net.pick(0)
	check(await until(func() -> bool: return next.size() == 1, 40.0), "the host sends the islands: %s" % net.trouble)
	if next.is_empty():
		note("END")
		return
	await game(next[0])
	if not is_instance_valid(net.game):
		net.attach(g)
	var w: World = g.world
	check(net.state == net.ON and w.rival == "Hera", "in the game with Hera")
	check(w.colour == 1 and w.rival_colour == 0, "red is taken, so we have blue: %d %d" % [w.colour, w.rival_colour])
	check(w.second == 0 and w.home == HOME and w.is_mine(0) and w.owner(HOME) == "rival", "Thera is ours, the other theirs")
	check(g.economy.isle(w.second).stock.get("wood", 0.0) > 0.0, "with the settlers' goods")
	check(await until(func() -> bool: return g.economy.sandbox), "the host's rules")
	var hb := harbour(w.second)
	var homes := build("house", w.second, 5, w.hub(hb))
	check(await until(func() -> bool: return w.foreign.size() >= 18), "the host's town is seen: %d" % w.foreign.size())
	homes[0]["tier"] = 2
	g._on_upgraded(homes[0])
	check(await until(func() -> bool: return w.foreign.filter(func(b: Dictionary) -> bool: return b["type"] == "house").size() == 5), "a house they pulled down is gone here too")
	var ship: Ship = g.fleet._spawn_ship(g.sea.dock(hb))
	ship.title = "Nike"
	await pause(1.0)
	for h: Vector2i in g.sea.tiles:
		if ship.path.is_empty() and Tile.distance(h, Tile.from_plane(ship.plane_pos())) in range(18, 24):
			ship.goto = Tile.to_plane(h)
			g.fleet._sail(ship)
	check(not ship.path.is_empty(), "our ship sails")
	check(await until(func() -> bool: return g.fleet.ships.any(func(s: Ship) -> bool: return s.remote and s.title == "Argo")), "their ship is here")
	check(await until(func() -> bool: return told.has("claim")), "told to claim")
	w.claim_island(told["claim"])
	check(await until(func() -> bool: return w.owner(told["claim"]) == "rival", 10.0), "the host was quicker: %s" % w.owner(told["claim"]))
	check(await until(func() -> bool: return g.speed == 4.0), "both play at the same speed")
	check(await until(func() -> bool: return net.trade_offered, 30.0), "they would trade")
	check(not g.economy.sandbox, "with gold")
	net.trade(true)
	check(w.trading, "we trade")
	var far: Array = g.market.places().filter(func(b: Dictionary) -> bool: return b["market"] is Vector2i)
	check(far.size() == 1 and g.market.shut(far[0]) == "", "their harbour is open: %d" % far.size())
	check(await until(func() -> bool: return g.market.shown(far[0])["sells"].has("wine")), "with what is on their board")
	check(g.market.shown(far[0])["sells"]["wine"][0] == 40 and g.market.shown(far[0])["buys"].keys() == ["pottery"], "and no more: %s" % g.market.shown(far[0]))
	var gold := 9000.0
	g.economy.gold = gold
	g.fleet.plan_stop(ship, 0, hb)
	g.fleet.plan_stop(ship, 1, far[0])
	g.fleet.add_stop(ship, g.market.stop("Kythera"))
	ship.set_aboard(0, "pottery", 40)
	ship.set_aboard(0, "oil", 10)
	ship.set_ashore(1, "pottery", Ship.ALL)
	ship.set_aboard(1, "wine", 30)
	ship.set_ashore(0, "wine", Ship.ALL)
	ship.set_ashore(2, "oil", Ship.ALL)
	ship.cargo = {"pottery": 40.0, "oil": 10.0}
	ship.leg = 1
	ship.position = Tile.to_world(g.sea.dock(far[0]))
	g.fleet.set_sail(ship)
	check(await until(func() -> bool: return ship.cargo.has("wine"), 40.0), "our ship trades there: %s, %s" % [ship.cargo, g.fleet.ship_status(ship)])
	check(absf(ship.cargo.get("wine", 0.0) - 30.0) < 0.01 and absf(ship.cargo.get("pottery", 0.0) - 15.0) < 0.01, "25 pottery for 30 wine: %s" % ship.cargo)
	check(ship.earned == 25 * g.market.fair("pottery") - 30 * roundi(g.market.fair("wine") * 1.2), "at the prices on the board: %d" % ship.earned)
	check(await until(func() -> bool: return ship.leg == 2 and ship.wait <= 0.0), "and sails on")
	ship.position = Tile.to_world(g.sea.dock(ship.stops[2]))
	g.fleet._sail(ship)
	check(await until(func() -> bool: return not ship.cargo.has("oil"), 40.0), "to Kythera: %s" % ship.cargo)
	check(await until(func() -> bool: return g.market.credit("Kythera") > 0.0), "who remember us")
	g.fleet.clear_route(ship)
	g.fleet.anchor(ship)
	check(await until(func() -> bool: return told.has("traded"), 90.0), "done trading")
	check(await until(func() -> bool: return ship.cargo.get("olives", 0.0) == 12.0), "a wreck's cargo is aboard: %s" % ship.cargo)
	check(await until(func() -> bool: return g.places.wrecks().is_empty()), "and the wreck gone here too")
	check(await until(func() -> bool: return told.has("light"), 40.0), "they are at the lighthouse")
	var light: Dictionary = g.places.sites("lighthouse")[0]
	check(await until(func() -> bool: return g.places.state(light)["owner"] == "rival") and g.places.sail() == 1.0, "it is theirs: %s" % g.places.state(light))
	var t: RefCounted = g.telchines
	check(await until(func() -> bool: return told.has("robbed"), 60.0), "robbed")
	check(g.economy.telchines == 3 and t.alive() and t.stands(), "the Telchines are here too")
	check(not ship.cargo.has("wine") and ship.cargo.has("olives"), "30 goods are gone from our hold: %s" % ship.cargo)
	var foes: Array = g.fleet.ships.filter(func(s: Ship) -> bool: return s.remote and s.kind == "pirate")
	var guards: Array = g.army.squads.filter(func(s: Squad) -> bool: return s.lair)
	check(foes.size() >= 1 and foes[0].might == 1.4 and is_equal_approx(foes[0].full(), 126.0), "their ships are seen, with their strength")
	check(guards.size() == int(told["robbed"]) and guards.all(func(s: Squad) -> bool: return s.remote and s.side == "pirates" and s.alive() == 8), "and the guards: %d" % guards.size())
	var war: Ship = g.fleet._make_ship("warship", foes[0].plane_pos() + Vector2(-3, 0))
	war.title = "Ares"
	var purse: float = g.economy.gold
	check(await until(func() -> bool: return told.has("sunk"), 60.0), "our warship sinks one")
	check(await until(func() -> bool: return g.economy.gold >= purse + 150.0), "and we get the bounty")
	g.fleet.ships.erase(war)
	war.queue_free()
	var mid: Vector2 = t.lair()["center"]
	var men: Squad = g._make_squad("spartans", mid + Vector2(1.6, 5.0), "player")
	men.might = 6.0
	men.hp = men.max_hp()
	check(await until(func() -> bool: return men.fighting and men.target is Dictionary), "our soldiers storm the walls")
	check(await until(func() -> bool: return not t.stands() and t.alive() and w.shut.is_empty(), 60.0), "which break here too")
	check(await until(func() -> bool: return not t.alive(), 90.0), "and the guards are beaten")
	check(await until(func() -> bool: return t.loot().get("wine", 0.0) == 30.0), "with what they stole from us: %s" % t.loot())
	ship.cargo = {}
	ship.set_kind("gaulos")
	ship.position = Vector3(t.beach().x, 0, t.beach().y)
	ship.path = PackedVector2Array()
	ship.goto = t.beach()
	ship.fetch = true
	check(await until(func() -> bool: return ship.cargo.get("wine", 0.0) == 30.0 and ship.cargo.get("copper", 0.0) == 20.0), "it is aboard: %s" % ship.cargo)
	g.army._drop(men)
	ship.cargo = {}
	ship.set_kind("trade")
	check(await until(func() -> bool: return told.has("beaten"), 30.0), "the host has seen it")
	check(await until(func() -> bool: return g.economy.telchines == 0), "and sends them away")
	check(await until(func() -> bool: return told.has("land"), 30.0), "told to land")
	var q: Squad = g._make_squad("warriors", told["land"], "player")
	check(await until(func() -> bool: return w.war, 30.0), "war")
	check(await until(func() -> bool: return q.hp < q.max_hp(), 40.0), "their blows land here")
	check(await until(func() -> bool: return told.has("count"), 120.0), "the fight is over")
	await pause(2.0)
	check(g.army.squads.filter(func(s: Squad) -> bool: return s.remote).size() == int(told["count"]), "both know who still stands")
	var lit: Squad = g._make_squad("warriors", light["center"] + Vector2(0, 4), "player")
	check(await until(func() -> bool: return g.places.state(light)["owner"] == "player", 40.0) and g.places.sail() > 1.0, "the lighthouse is ours: %s" % g.places.state(light))
	g.army._drop(lit)
	check(await until(func() -> bool: return told.has("settle"), 30.0), "told to settle")
	var goal: int = told["settle"]
	w.claim_island(goal)
	var quay := harbour(goal)
	g.fortify(quay)
	check(int(quay.get("tier", 1)) == 2, "a fortified harbour: %s" % g.message)
	build("house" if w.region(goal) == "west" else "jadehouse", goal, 3, w.hub(quay))
	build("wall", goal, 2, w.hub(quay) + Vector2i(4, 4))
	g.economy.isle(goal).stock = {"wine": 9.0}
	check(await until(func() -> bool: return told.has("yield"), 90.0), "it is besieged")
	quay["siege"] = 0.97
	check(await until(func() -> bool: return w.owner(goal) == "rival", 40.0), "and lost")
	check(await until(func() -> bool: return told.has("taken"), 30.0), "they have it")
	check(w.foreign.filter(func(b: Dictionary) -> bool: return b["island"] == goal and w.is_house(b["type"])).size() == 3, "its houses are theirs: %d" % w.foreign.filter(func(b: Dictionary) -> bool: return b["island"] == goal and w.is_house(b["type"])).size())
	check(await until(func() -> bool: return told.has("settled"), 30.0), "they settle another one")
	var gone: int = told["settled"]
	check(await until(func() -> bool: return w.owner(gone) == "rival" and w.foreign.any(func(b: Dictionary) -> bool: return b["island"] == gone)), "which is seen")
	check(await until(func() -> bool: return told.has("left"), 30.0) and await until(func() -> bool: return w.owner(gone) == "" and not w.foreign.any(func(b: Dictionary) -> bool: return b["island"] == gone)), "given up, it is free and empty here too")
	check(await until(func() -> bool: return net.offered), "peace is offered")
	net.make_peace()
	check(not w.war, "and taken")
	check(await until(func() -> bool: return told.has("part"), 30.0), "time to go")
	var had := w.buildings.size()
	g._end_multiplayer()
	check(net.state == net.OFF, "gone")
	g.queue_free()
	await pause(1.0)
	await pause(4.0)
	next.clear()  # back again, this time as a player does it: home screen, Multiplayer, Join
	change_scene_to_file("res://scenes/home.tscn")
	check(await until(func() -> bool: return current_scene != null and current_scene.get("menu") != null), "the home screen")
	current_scene.show_page("multi")
	var page: Control = current_scene.menu.find_children("*", "VBoxContainer", true, false).filter(func(c: Node) -> bool: return c.get("join_button") != null)[0]
	page.address.text = "nonsense"
	page.join_button.pressed.emit()
	check(net.trouble != "" and net.state == net.OFF, "an address that is none is refused: %s" % net.trouble)
	page.address.text = "127.0.0.1:%d" % PORT
	page.join_button.pressed.emit()
	check(net.state == net.JOINING and page.join_button.text == "Cancel", "looking for the game")
	check(await until(func() -> bool: return current_scene != null and current_scene.get("world") != null and current_scene.get("hud") != null and net.state == net.ON, 60.0), "back in the game: %s" % net.trouble)
	if next.is_empty() or net.state != net.ON:
		note("FAIL not back")
		note("END")
		return
	check(int(next[0]["second"]) == 0, "not asked again where to start")
	check(str(next[0]["guest"]).length() > 500, "with our own game")
	g = current_scene
	check(net.game == g, "the game has the connection")
	check(g.world.buildings.size() == had, "every building is there: %d of %d" % [g.world.buildings.size(), had])
	check(g.fleet.own_ships().size() == 1 and g.fleet.own_ships()[0].title == "Nike", "and the ship")
	check(await until(func() -> bool: return told.has("done"), 60.0), "the host is content")
	note("END")


## The connection, that also listens to what this test says.
func _listening() -> GDScript:
	var s := GDScript.new()
	s.source_code = "extends \"res://scripts/net.gd\"\nvar told := {}\nfunc _hear(w: Array) -> void:\n\tif w[0] == \"test\":\n\t\ttold[w[1]] = w[2] if w.size() > 2 else true\n\telse:\n\t\tsuper(w)\n"
	s.reload()
	return s
