extends SceneTree
## Run: godot --headless --script res://tests/test_army.gd   (exit code = number of failures)
## War on land: the pirates' garrison, recruiting, melee and bowshot, storming the stockade, soldiers drawn from the
## workforce, boarding and landing, a raid on a harbour, and marching routes.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


var w: World
var e: Economy
var sea: Sea
var ships: Array[Ship] = []
var army: Army
var troop_root := Node3D.new()  # squads live under it, like the game's squad_root


func squad(kind: String, at: Vector2, side := "") -> Squad:
	var s := Squad.make(kind, w, at)
	if side:
		s.side = side
	troop_root.add_child(s)
	army.add(s)
	return s


## Runs the army for n seconds, moving squads and ships in small steps between its once-a-second turns.
func run(n: int) -> void:
	for t in n:
		for k in 10:
			for s in army.squads:
				s._process(0.1)
			for sh in ships:
				sh._process(0.1)
		army.tick(1.0)


func open_spot(isle: int, room := 5) -> Vector2i:
	var c := Tile.from_plane(w.islands[isle]["center"])
	for d in 60:
		for h in Tile.within(c, d):
			if Tile.distance(h, c) == d and Tile.within(h, room).all(func(n): return w.island.get(n, -1) == isle and w.terrain[n] in [World.T.GRASS, World.T.SAND] and not w.occupant.has(n) and not w.cliff(h, n)):
				return h
	return Vector2i.MAX


func _initialize() -> void:
	Ship.SLOT = 20  # its own number, whatever the rules sheet says
	get_root().add_child.call_deferred(troop_root)
	await process_frame
	w = World.new()
	w.load_types()
	w.generate(42, 502, 135)
	e = Economy.new(w)
	sea = Sea.new(w)
	army = Army.new(w, e, sea, ships)
	army.make_squad = func(kind: String, at: Vector2, side: String) -> Squad: return squad(kind, at, side)
	army.make_ship = func(kind: String, at: Vector2) -> Ship:
		var sh := Ship.new()
		sh.set_kind(kind)
		sh.position = Vector3(at.x, 0, at.y)
		ships.append(sh)
		troop_root.add_child(sh)
		return sh

	# --- the pirates hold Skyros behind a stockade with two squads of guards ---
	var skyros := 6
	check(w.owner(skyros) == "pirates" and w.owner(0) == "player" and w.owner(1) == "", "Skyros pirates, Thera yours, Naxos free")
	army.garrison()
	var forts := w.buildings.filter(func(b): return b["type"] == "stockade")
	check(forts.size() == 1 and forts[0]["island"] == skyros, "one stockade, on Skyros")
	check(army.squads.filter(func(s): return s.kind == "guards").size() == 2, "two squads of guards")
	for s in army.squads.duplicate():  # out of the way for the next tests
		s.visible = false
		army.squads.erase(s)
	var guards := troop_root.get_children().filter(func(n): return n is Squad and n.kind == "guards")

	# --- marching: a straight run over open land, nothing across the sea ---
	var spot := open_spot(0)
	check(spot != Vector2i.MAX, "open meadow on Thera")
	var a := Tile.to_plane(spot)
	var r := w.march_route(a, a + Vector2(5.0, 1.0))
	check(r.size() == 1 and r[0] == a + Vector2(5.0, 1.0), "open ground: one straight leg, got %d" % r.size())
	check(w.march_route(a, Tile.to_plane(Tile.from_plane(w.islands[1]["center"]))).is_empty(), "no marching to another island")

	# --- recruiting: costs goods and gold, and people with no other job ---
	var bk := {}
	for d in 30:
		for h in Tile.within(spot + Vector2i(0, -10), d):
			if bk.is_empty() and w.check("barracks", h, 0).is_empty():
				bk = w.place("barracks", h, 0)
	check(not bk.is_empty(), "barracks placed")
	e.reached = 3
	check(army.train_problem(bk, "hoplites").begins_with("Not enough armour"), "no armour, no hoplites: %s" % army.train_problem(bk, "hoplites"))
	e.isle(0).stock["armour"] = 20.0
	check(army.train_problem(bk, "hoplites").begins_with("Needs 8 Spartiates"), "and citizens free of work: %s" % army.train_problem(bk, "hoplites"))
	e.isle(0).have[3] = 20
	check(army.train_problem(bk, "hoplites") == "", "armour, gold and citizens: ready to train")
	var gold := e.gold
	check(army.train(bk, "hoplites"), "training starts")
	check(e.isle(0).stock["armour"] == 12.0 and e.gold == gold - 120, "it paid 8 armour and 120 gold")
	run(31)
	var mine := army.squads.filter(func(s): return s.side == "player")
	check(mine.size() == 1 and mine[0].kind == "hoplites" and mine[0].home == 0, "a squad of hoplites stands by the barracks")
	check(e.drafted.get(0, {}).get(3, 0) == 8 and e.army_upkeep == 12.0, "8 citizens drafted, 12 gold/min upkeep")
	var hop: Squad = mine[0]

	# --- melee: two hoplite squads beat a band of raiders, and the bounty is paid ---
	var hop2 := squad("hoplites", hop.plane_pos() + Vector2(1.5, 0))
	var raid := squad("raiders", hop.plane_pos() + Vector2(0.7, 1.5))
	gold = e.gold
	for k in 30:  # until the raiders break, so the wounds are seen before the barracks heals them
		if army.squads.has(raid):
			run(1)
	check(not army.squads.has(raid), "the raiders are beaten")
	check(army.squads.has(hop) and army.squads.has(hop2), "both hoplite squads stand")
	check(hop.hp < hop.max_hp() or hop2.hp < hop2.max_hp(), "but they took wounds")
	check(e.gold >= gold + 60 - 1, "60 gold bounty")
	var hurt := hop.hp + hop2.hp
	run(20)
	check(hop.hp + hop2.hp > hurt, "wounds heal near the barracks")

	# --- bowshot: archers hit from 9 away, raiders have to close in ---
	var arch := squad("archers", hop.plane_pos() + Vector2(-8.0, 0))
	var r2 := squad("raiders", arch.plane_pos() + Vector2(0, 7.0))
	hop.position.x += 30.0
	hop2.position.x += 30.0
	army.tick(1.0)
	check(arch.fighting and r2.hp < r2.max_hp(), "archers shoot from 7 away")
	check(not r2.fighting and not r2.path.is_empty(), "the raiders run at them")
	run(40)
	check(not army.squads.has(r2) or not army.squads.has(arch), "one side breaks")

	# --- boarding and landing: a ship off the coast takes the squad aboard, lands it again ---
	for s in army.squads.duplicate():
		if s != hop:
			army.squads.erase(s)
	var water := Vector2i.MAX
	for h: Vector2i in sea.ids:
		if water == Vector2i.MAX and Tile.within(h, 1).any(func(n): return w.island.get(n, -1) == 0 and w.terrain[n] == World.T.SAND):
			water = h
	var ship := Ship.new()
	ship.position = Tile.to_world(water)
	ships.append(ship)
	troop_root.add_child(ship)
	hop.position = Vector3(Tile.to_plane(water).x + 2.0, 0, Tile.to_plane(water).y)
	check(army.embark(ship, [hop]) == 1 and hop.aboard == ship and ship.used_slots() == 1, "aboard, in one slot")
	check(ship.room("wood") == 40.0, "two slots left for goods")
	run(3)
	check(hop.path.is_empty() and not hop.fighting, "aboard, it neither marches nor fights")
	check(army.land(ship) == 1 and hop.aboard == null and w.island.has(Tile.from_plane(hop.plane_pos())), "landed on the shore")

	# --- storming: hoplites and archers take the stockade; Skyros becomes free to settle ---
	for g in guards:
		army.squads.append(g)
		g.visible = true
	var fort: Dictionary = forts[0]
	var at := Tile.center(fort["tiles"]) + Vector2(0, 4.0)
	var attackers: Array[Squad] = []
	for k in 4:
		var q := squad(["hoplites", "hoplites", "hoplites", "archers"][k], at + Vector2(-1.5 + k, 0))
		attackers.append(q)
	for q in attackers:
		q.target = fort
	gold = e.gold
	run(240)
	check(not w.buildings.has(fort), "the stockade has fallen")
	check(w.owner(skyros) == "", "Skyros is free to settle")
	check(army.squads.filter(func(s): return s.kind == "guards").is_empty(), "no guards left")
	check(e.gold > gold + 399, "400 gold for the stockade, plus bounties")

	# --- a raid: a pirate ship lands raiders by a harbour; they loot until they are full, then sail off ---
	for s in army.squads.duplicate():
		army.squads.erase(s)
	var hb := {}
	for h: Vector2i in w.island.keys():
		if hb.is_empty() and w.island[h] == 0 and w.check("warehouse", h, 0).is_empty() and sea.has_dock({"tiles": w.footprint("warehouse", h, 0)}):
			hb = w.place("warehouse", h, 0)
	e.isle(0).stock["wine"] = 40.0
	check(army.raid(hb), "a raid sets sail")
	var rd: Dictionary = army.raids[0]
	check(rd["ship"].kind == "raider" and not rd["ship"].path.is_empty(), "the raiders' ship has a course")
	run(40)
	check(rd["phase"] != "sailing", "the raiders are ashore: %s" % rd["phase"])
	for s: Squad in rd["squads"]:  # carry them to the harbour, whatever the walk
		var hc := Tile.center(hb["tiles"])
		s.position = Vector3(hc.x, 0, hc.y)
		s.path = PackedVector2Array()
	run(4)
	check(e.isle(0).stock["wine"] < 40.0, "they loot the harbour: wine %.0f" % e.isle(0).stock["wine"])
	run(60)
	check(e.isle(0).stock["wine"] <= 40.0 - 2 * Army.LOOT_MAX + 0.5 or army.raids.is_empty() or rd["phase"] == "leaving", "they carry off what they can: %s" % rd["phase"])

	troop_root.queue_free()
	print("tests: %d failure(s)" % failures)
	quit(failures)
