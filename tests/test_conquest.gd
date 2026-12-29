extends SceneTree
## Taking an island by force, on one computer: what a fortified harbour costs and does, who breaks its walls, who holds the
## ring, and that a town changes hands whole. (Between two computers: test_multiplayer.)
## python tests/run.py conquest

const Conquest := preload("res://scripts/conquest.gd")

var failures := 0
var g: Node
var w: World
var c: Conquest


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func harbour(i: int) -> Dictionary:
	for h: Vector2i in w.island:
		if w.island[h] == i and w.check("warehouse", h, 0).is_empty() and g.sea.has_dock({"tiles": w.footprint("warehouse", h, 0)}):
			var b := w.place("warehouse", h, 0)
			g._add_view(b)
			return b
	return {}


func near(b: Dictionary, id: String, n: int) -> Array:
	var out := []
	for h in Tile.within(w.hub(b), 14):
		if out.size() < n and w.check(id, h, 0).is_empty():
			var o := w.place(id, h, 0)
			g._add_view(o)
			out.append(o)
	return out


## A squad of the other player's, as Net makes it.
func foe(kind: String, at: Vector2) -> Squad:
	var s: Squad = g._make_squad(kind, at, "rival")
	s.remote = true
	return s


func ticks(n: int) -> void:
	for k in n:
		g.army.time += 1.0
		c.tick(1.0)


func _run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 900:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)
	w = g.world
	c = g.conquest
	var e: Economy = g.economy
	w.set_second(1)
	w.rival = "Zeus"
	var i := 5
	w.claim_island(i)
	var hb := harbour(i)
	check(not hb.is_empty(), "a harbour on %s" % w.islands[i]["name"])

	# --- the price (user, 2026-12-23: "500 gold 12 wood 10 poros and 4 tools") ---
	check(Conquest.cost("west") == {"gold": 500.0, "wood": 12.0, "poros": 10.0, "tools": 4.0}, "the price: %s" % Conquest.cost("west"))
	for good: String in Conquest.cost("east"):
		check(good == "gold" or good in ["poles", "rammed_earth", "tools"], "in the east with what they have there: %s" % good)
	var stock := e.isle(i).stock
	stock.clear()
	e.gold = 2000.0
	g.fortify(hb)
	check(not Conquest.fortified(hb) and "Not enough" in g.message, "without the goods it says so: %s" % g.message)
	stock.merge({"wood": 20.0, "poros": 20.0, "tools": 5.0}, true)
	g.fortify(hb)
	check(Conquest.walls(hb) and e.gold == 1500.0 and stock["wood"] == 8.0 and stock["poros"] == 10.0 and stock["tools"] == 1.0, "it is fortified and paid: %s %s" % [e.gold, stock])
	g.fortify(hb)
	check(e.gold == 1500.0, "only once")
	await process_frame
	check(hb.has("node") and is_instance_valid(hb["node"]), "it has its new picture")

	# --- its archers: Telchines on land and at sea, the other player only in war ---
	var at := w.gate(hb)
	var pirate: Squad = g._make_squad("raiders", at + Vector2(3, 0), "pirates")
	g.army._shoot(hb, Conquest.guard(), 1.0)
	check(pirate.hp < pirate.max_hp(), "they shoot Telchines")
	g.army._drop(pirate)
	var prow: Ship = g.fleet._make_ship("pirate", Tile.to_plane(g.sea.dock(hb)))
	g.army._shoot(hb, Conquest.guard(), 1.0)
	check(prow.hp < Ship.KINDS["pirate"]["hp"], "and their ships")
	g.fleet.ships.erase(prow)
	prow.queue_free()
	var them := foe("hoplites", at + Vector2(3, 0))
	var arrows := []
	g.army.struck = func(t: Squad, dmg: float, _by: Variant) -> void: arrows.append([t, dmg])
	g.army._shoot(hb, Conquest.guard(), 1.0)
	check(arrows.is_empty(), "in peace not the other player's")
	w.war = true
	g.army._shoot(hb, Conquest.guard(), 1.0)
	check(arrows.size() == 1 and arrows[0][0] == them, "in war they do")

	# --- the ring: walls first, then nobody of ours in it ---
	w.add_foreign("path", [w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == 1 and not w.occupant.has(h))[0]] as Array[Vector2i])
	ticks(30)
	check(hb["foes"] == 1 and hb.get("siege", 0.0) == 0.0, "while the walls hold nobody takes it")
	c.strike(hb, 100.0, false)
	check(is_equal_approx(hb["hp"], 860.0), "hands do little to walls: %.0f" % hb["hp"])
	c.strike(hb, 100.0, true)
	check(is_equal_approx(hb["hp"], 760.0), "machines and ships do much: %.0f" % hb["hp"])
	c.strike(hb, 5000.0, true)
	ticks(1)
	check(hb["down"] and not Conquest.walls(hb), "broken")
	var guard: Squad = g._make_squad("archers", at + Vector2(-3, 0), "player")
	var was: float = hb["siege"]
	ticks(20)
	check(is_equal_approx(hb["siege"], was), "a defender in the ring stops it")
	guard.position.x += 60.0
	ticks(30)
	check(absf(hb["siege"] - was - 30.0 / Conquest.rule("hold_fort")) < 0.02, "without one it goes on: %.2f" % hb["siege"])
	them.position.x += 60.0
	was = hb["siege"]
	ticks(10)
	check(hb["siege"] < was, "with nobody of theirs there it goes back")
	ticks(120)
	check(hb["siege"] == 0.0 and Conquest.walls(hb) and c.strength(hb) > 0.9, "and the walls are mended: %.2f" % c.strength(hb))
	var says := c.says(hb)
	check(says.size() == 5 and says[3] == true, "the other computer is told: %s" % [says])

	# --- the two main islands can't be taken yet ---
	check(c.home(0) and c.home(1) and not c.home(i), "the islands they began on are safe")

	# --- a town changes hands whole ---
	near(hb, "house", 4)
	near(hb, "path", 5)
	var farm: Dictionary = near(hb, "vineyard", 1)[0] if "grapes" in w.islands[i]["fertility"] else {}
	for b in w.buildings:
		if b["island"] == i and b["type"] == "house":
			b["residents"] = 4.0
			b["tier"] = 2
	stock["grapes"] = 7.0
	var n := w.buildings.filter(func(b: Dictionary) -> bool: return b["island"] == i).size()
	var rows := []
	var goods := {}
	c.strike(hb, 5000.0, true)
	them.position = Vector3(at.x + 2.0, 0, at.y)
	var lost := []
	c.fallen.connect(func(k: int) -> void: lost.append(k))
	hb["siege"] = 0.99
	# what is told goes into rows, as the other computer would get it
	var net := (load("res://scripts/net.gd") as GDScript).new() as Node
	net.set_script(_ear())
	root.add_child(net)
	load("res://scripts/net.gd").here = net
	ticks(3)
	check(lost == [i], "the island falls: %s" % [lost])
	check(net.got.size() == 1 and net.got[0][0] == i, "and the other is told")
	if net.got.is_empty():
		quit(failures)
		return
	rows = bytes_to_var(var_to_bytes(net.got[0][1]))
	goods = bytes_to_var(var_to_bytes(net.got[0][2]))
	check(rows.size() == n and goods["grapes"] == 7.0, "with all that stands there: %d of %d" % [rows.size(), n])
	check(w.owner(i) == "rival" and not w.buildings.any(func(b: Dictionary) -> bool: return b["island"] == i), "here it is gone")
	w.claim_island(i, "rival")
	e.reached = 1
	g.take_island(i, rows, goods)
	var got := w.buildings.filter(func(b: Dictionary) -> bool: return b["island"] == i)
	check(w.is_mine(i) and got.size() == n and e.isle(i).stock["grapes"] == 7.0, "and there it stands whole: %d of %d" % [got.size(), n])
	check(got.all(func(b: Dictionary) -> bool: return b.has("node") or b["type"] in ["path", "road"]), "with its pictures")
	check(got.filter(func(b: Dictionary) -> bool: return b["type"] == "house" and b["tier"] == 2 and b["residents"] == 4.0).size() == 4, "with its people")
	check(e.reached == 2, "who bring what they know")
	var taken: Dictionary = got.filter(func(b: Dictionary) -> bool: return b["type"] == "warehouse")[0]
	check(Conquest.fortified(taken) and not Conquest.walls(taken), "its walls in ruins")
	if farm:
		check(got.any(func(b: Dictionary) -> bool: return b["type"] == "vineyard"), "and its farm")
	them.position.x += 90.0
	for k in 3:
		e.tick(1.0)
		c.tick(1.0)

	# --- warships break the walls of the other's harbour; soldiers too, slowly ---
	for b in got.duplicate():
		w.remove_at(b["tiles"][0])
	w.claim_island(i, "rival")
	w.add_foreign("warehouse", taken["tiles"], {"tier": 2, "rot": taken.get("rot", 0)})
	var blows := []
	c.struck = func(h: Vector2i, dmg: float) -> void: blows.append([h, dmg])
	c.tick(1.0)
	check(c.theirs.size() == 1, "the other's harbour is known")
	var target: Dictionary = c.theirs[0]
	var ship: Ship = g.fleet._spawn_ship(g.sea.dock(target), "warship")
	g.fleet.order_ship(ship, Tile.to_world(target["tiles"][0]))
	check(is_same(ship.assault, target), "a warship sent there attacks: %s" % g.message)
	g.fights._think(ship, 1.0)
	check(blows.size() == 1 and is_equal_approx(blows[0][1], Squad.blow(Ship.KINDS["warship"]["attack"])), "its blows count in full: %s" % [blows])
	c.heard[target["tiles"][0]] = [0.0, true, 0.5, true, 1]
	c.tick(1.0)
	g.fights._think(ship, 1.0)
	check(target["down"] and ship.assault.is_empty() and blows.size() == 1, "and it stops when they are broken")
	c.heard[target["tiles"][0]] = [900.0, false, 0.0, true, 0]
	c.tick(1.0)
	var men: Squad = g._make_squad("hoplites", w.gate(target), "player")
	men.target = target
	blows.clear()
	g.army._think(men, 1.0)
	check(blows.size() == 1 and is_equal_approx(blows[0][1], Squad.blow(12.0) * Conquest.rule("by_hand")), "hoplites do little: %s" % [blows])
	c.struck = Callable()
	check(not g.army._valid(target), "with the other away nobody hacks at his walls")

	# --- pulling down the last harbour gives the island up, after a question ---
	w.war = false
	await _give_up()

	# --- a save keeps it ---
	w.war = false
	var mine := harbour(0)
	mine["tier"] = 2
	mine["hp"] = 200.0
	mine["down"] = true
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack(w, e, [], g.army)))
	var row: Dictionary = d["buildings"].filter(func(r: Dictionary) -> bool: return r["type"] == "warehouse")[0]
	check(int(row["tier"]) == 2 and row["hp"] == 200.0 and row["down"], "a save keeps its walls: %s" % row)
	print("tests: %d failure(s)" % failures)
	quit(failures)


func _key(code: Key) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = true
	root.push_input(k, true)


func _give_up() -> void:
	var e: Economy = g.economy
	for k in w.islands.size():  # only the two that this is about
		if w.is_mine(k):
			g.give_up_island(k)
	var free := range(w.islands.size()).filter(func(k: int) -> bool: return w.owner(k) == "" and w.region(k) == "west" and not w.buildings.any(func(b: Dictionary) -> bool: return b["island"] == k))
	var i: int = free[0]
	w.claim_island(i)
	var hb := harbour(i)
	near(hb, "house", 3)
	e.isle(i).stock = {"wine": 9.0}
	g.set_speed(1.0)
	var pull := func(b: Dictionary) -> void:
		g.set_tool("demolish")
		g.painting = true
		g.hover = b["tiles"][0]
		g._apply()
	e.sandbox = false
	pull.call(hb)
	check(not g.hud.ask.visible and w.is_mine(i) and "only island" in g.message, "the only island stays: %s" % g.message)
	var j: int = free[1]
	w.claim_island(j)
	var other := harbour(j)
	pull.call(hb)
	check(g.hud.ask.visible and not g.painting and g.speed == 0.0 and w.occupant.has(hb["tiles"][0]), "it asks first, and the game waits")
	await process_frame
	await process_frame
	check(root.get_visible_rect().encloses(g.hud.ask.box.get_global_rect()), "the question fits the screen: %s" % g.hud.ask.box.get_global_rect())
	_key(KEY_ESCAPE)
	check(not g.hud.ask.visible and g.speed == 1.0 and w.is_mine(i) and w.occupant.has(hb["tiles"][0]), "Esc keeps the island")
	pull.call(hb)
	g.hud.ask.no.pressed.emit()
	check(not g.hud.ask.visible and w.is_mine(i), "so does Keep it")
	var second := harbour(i)
	check(not second.is_empty(), "room for a second harbour")
	pull.call(second)
	check(not g.hud.ask.visible and not w.occupant.has(second["tiles"][0]) and w.is_mine(i), "one of two harbours just goes")
	var men: Squad = g._make_squad("hoplites", w.gate(hb), "player")
	men.home = i
	pull.call(hb)
	g.hud.ask.yes.pressed.emit()
	check(not g.hud.ask.visible and g.speed == 1.0 and w.owner(i) == "", "given up, it is nobody's")
	check(not w.buildings.any(func(b: Dictionary) -> bool: return b["island"] == i) and e.isle(i).stock.get("wine", 0.0) == 0.0, "with nothing left on it: %s" % e.isle(i).stock)
	check(men in g.army.squads and men.home == j and w.is_mine(j) and w.occupant.has(other["tiles"][0]), "the soldiers and the other island are still there")
	check(w.check("warehouse", hb["tiles"][0], 0).is_empty() or not harbour(i).is_empty(), "it can be settled again")
	for b in w.buildings.filter(func(o: Dictionary) -> bool: return o["island"] == i):
		w.remove_at(b["tiles"][0])
	g.give_up_island(j)
	w.claim_island(0)
	g.army._drop(men)
	g.set_tool("")


func _ear() -> GDScript:
	var s := GDScript.new()
	s.source_code = "extends \"res://scripts/net.gd\"\nvar got := []\nfunc tell_taken(i: int, rows: Array, stock: Dictionary) -> void:\n\tgot.append([i, rows, stock])\n"
	s.reload()
	return s
