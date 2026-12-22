extends SceneTree
## The Jade isles' later workplaces: rammed earth, the Hall of Shennong and its 300 people, the wrestling ring, mirrors and
## pearls, the fort and the war workshop with their squads.
## Run: python tests/run.py jadework

var failures := 0
var w: World
var e: Economy


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Ship.SLOT = 40
	w = World.new()
	w.load_types()
	w.fill(60, 60, World.T.GRASS, "east")
	e = Economy.new(w)
	_costs()
	_hall()
	_war()
	await _panels()
	print("tests: %d failure(s)" % failures)
	quit(failures)


func _costs() -> void:
	for id: String in ["earthpit", "rammersyard", "shennong", "jiaodi", "fort", "warworkshop", "mirrormaker", "pearlfishery"]:
		check(w.types[id]["region"] == "east" and not w.types[id]["cost"].has("wood"), "%s: only on the Jade isles, without Greek wood" % id)
	check(w.cost_of("road", "east").get("rammed_earth", 0) == 1 and not w.cost_of("road", "east").has("poros"), "a stone road takes rammed earth there")
	check(w.cost_of("road", "west").get("poros", 0) == 1, "and poros on the Greek islands")
	check(w.cost_of("foundry", "east") == {"gold": 400.0, "poles": 8.0, "rammed_earth": 4.0} or w.cost_of("foundry", "east") == {"gold": 400, "poles": 8, "rammed_earth": 4}, "the foundry too: %s" % [w.cost_of("foundry", "east")])
	check(e.tiers[12]["needs"].has("jiaodi") and e.tiers[13]["needs"].has("mirrors") and e.tiers[13]["needs"].has("pearls"), "artisans want the ring, nobles mirrors and pearls")
	check(w.types["earthpit"]["produce"]["out"].has("loam") and w.types["rammersyard"]["produce"]["in"].has("loam"), "earth pit, then the rammer")


func _hall() -> void:
	e.sandbox = false
	check("300" in e.lock_problem("shennong", "east") and "(0 so far)" in e.lock_problem("shennong", "east"), "the hall waits for 300 people: %s" % e.lock_problem("shennong", "east"))
	var houses := []
	for k in 34:
		var b := w.place("jadehouse", Vector2i(2 + (k % 17) * 3, 2 + (k / 17) * 3), 0)
		b["residents"] = 9.0
		houses.append(b)
	e.tick(1.0)
	check(int(e.most.get(11, 0)) >= 300, "306 people counted: %s" % e.most)
	check(e.lock_problem("shennong", "east") == "", "now it can be built")
	for b: Dictionary in houses:
		b["residents"] = 2.0
	e.tick(1.0)
	check(e.lock_problem("shennong", "east") == "", "and it stays so when people leave")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack(w, e, [])))
	var w2 := World.new()
	w2.load_types()
	var e2 := Economy.new(w2)
	SaveGame.restore(saved, w2, e2)
	check(int(e2.most.get(11, 0)) >= 300, "a save remembers it")
	for b: Dictionary in w.buildings:
		b["residents"] = 9.0

	var paddy := w.place("paddy", Vector2i(20, 20), 0)
	var salt := w.place("saltworks", Vector2i(24, 20), 0)
	var far := w.place("paddy", Vector2i(50, 50), 0)
	e.tick(1.0)
	check(e.boost(paddy) == 0.0, "no hall, no help")
	w.place("shennong", Vector2i(20, 25), 0)
	w.place("shennong", Vector2i(26, 25), 0)
	for k in 3:
		e.tick(1.0)
	check(is_equal_approx(e.boost(paddy), 0.25), "a quarter faster, two halls don't add up: %.2f" % e.boost(paddy))
	check(e.boost(salt) == 0.0 and e.boost(far) == 0.0, "not for salt, nor out of reach")
	for b: Dictionary in w.buildings:
		if b["type"] == "jadehouse":
			b["residents"] = 0.0
	e.tick(1.0)
	check(e.boost(paddy) < 0.01, "an empty hall helps nobody: %.2f" % e.boost(paddy))


func _war() -> void:
	check(Army.trained_at("barracks") == ["hoplites", "archers"], "the barracks train Greeks only: %s" % [Army.trained_at("barracks")])
	check(Army.trained_at("fort") == ["warriors"] and Army.trained_at("warworkshop") == ["crossbowcart", "trebuchet"], "the fort warriors, the workshop machines")
	var root := Node3D.new()
	get_root().add_child(root)
	var ships: Array[Ship] = []
	var army := Army.new(w, e, Sea.new(w), ships)
	army.make_squad = func(kind: String, at: Vector2, side: String) -> Squad:
		var s := Squad.make(kind, w, at)
		s.side = side
		root.add_child(s)
		army.add(s)
		return s
	e.reached_east = 1
	var fort := w.place("fort", Vector2i(30, 30), 0)
	check(army.train_problem(fort, "warriors") != "", "locked before the second tier")
	e.reached_east = 2
	e.sandbox = true
	check(army.train_problem(fort, "warriors") == "" and army.train(fort, "warriors"), "warriors are trained: %s" % army.train_problem(fort, "warriors"))
	for k in 22:
		army.tick(1.0)
	check(army.squads.size() == 1 and army.squads[0].kind == "warriors" and army.squads[0].title.begins_with("Company"), "they come out of the fort under an eastern name")
	var m: Squad = army.make_squad.call("trebuchet", Vector2(40, 40), "player")
	check(m.has_node("Machine") and Squad.room("trebuchet") == 2 and Squad.room("warriors") == 1, "a machine rolls with its crew and needs two slots")
	var ship := Ship.new()
	ship.troops = [m] as Array[Squad]
	check(ship.troop_slots() == 2 and ship.used_slots() == 2, "two of the ship's")
	ship.troops.clear()
	ship.free()
	var foe: Squad = army.make_squad.call("raiders", Vector2(41, 40), "pirates")
	var full: float = foe.hp
	m.target = foe
	army._hit(foe, 2.0)
	check(foe.hp < full, "stones hurt soldiers a little")
	check(Squad.KINDS["trebuchet"]["walls"] > Squad.KINDS["trebuchet"]["attack"] and Squad.KINDS["trebuchet"]["range"] > w.types["stockade"]["guard"]["range"], "but walls more, and from out of their reach")
	root.queue_free()


## In the game itself: their panels and cards open without an error, and the fort's button trains.
func _panels() -> void:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(g)
	for k in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)
	var gw: World = g.world
	g.economy.sandbox = true
	var isle: int = range(gw.islands.size()).filter(func(i: int) -> bool: return gw.region(i) == "east")[0]
	gw.claim_island(isle, "player")
	for id: String in ["fort", "warworkshop", "shennong", "jiaodi", "earthpit", "mirrormaker"]:
		var b := {}
		var c := Tile.from_plane(gw.islands[isle]["center"])
		for d in 60:
			for h in Tile.within(c, d):
				if b.is_empty() and Tile.distance(h, c) == d and gw.check(id, h, 0).is_empty():
					b = gw.place(id, h, 0)
		check(not b.is_empty(), "%s: a place on the isle" % id)
		if b.is_empty():
			continue
		g._add_view(b)
		g.selected = b
		g.hud.panel.rebuild()
		await process_frame
		var text := " ".join(g.hud.panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
		check(text.length() > 10, "%s: its panel says something: %s" % [id, text])
		g.hud.card.building(id)
		if id == "fort":
			check("Warriors" in text and not "Hoplites" in text, "the fort offers warriors: %s" % text)
		if id == "warworkshop":
			check("Trebuchet" in text and "Crossbow" in text, "the workshop its machines: %s" % text)
	g.queue_free()
	await process_frame
