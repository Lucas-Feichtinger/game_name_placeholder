extends SceneTree
## City walls, gates and towers: drawn like a road with a gate where a road passes, they keep enemies out and let one's own
## people through the gates; who is shut out breaks in; what is broken falls, what is hurt is mended.
## python tests/run.py walls

const Conquest := preload("res://scripts/conquest.gd")
const Rig := preload("res://scripts/rig.gd")

var failures := 0
var g: Node
var w: World


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func click(at: Vector2i) -> void:
	g.hover = at
	g._wall_click()


func go(secs: int) -> void:
	for k in secs * 10:
		Rig.go_on(0.1)
		for s in g.army.squads.duplicate():
			s._process(0.1)
		if k % 10 == 9:
			g.army.tick(1.0)
			g.conquest.tick(1.0)


func _run() -> void:
	seed(3)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 900:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)
	w = g.world
	var e: Economy = g.economy
	e.reached = 3
	e.gold = 50000.0
	e.isle(0).stock.merge({"wood": 5000.0, "poros": 5000.0, "tools": 500.0}, true)
	# flat open ground, 7 tiles round a middle
	var mid := Vector2i.MAX
	var c := Tile.from_plane(w.islands[0]["center"])
	for d in 60:
		for h in Tile.within(c, d):
			if mid == Vector2i.MAX and Tile.distance(h, c) == d and Tile.within(h, 9).all(func(n: Vector2i) -> bool: return w.island.get(n, -1) == 0 and w.terrain[n] in [World.T.GRASS, World.T.SAND] and w.shelf.get(n, 0) == w.shelf.get(h, 0)):
				mid = h
	check(mid != Vector2i.MAX, "open ground")

	# --- drawing it: a ring of 9 by 9 round the middle, a road through its south side ---
	g.set_tool("wall")
	for k in range(-1, 8):
		w.place("path", mid + Vector2i(0, k), 0)
	var r := 4
	click(mid + Vector2i(-r, -r))
	check(g.road_start == mid + Vector2i(-r, -r), "it starts with a click: %s" % g.message)
	g.hover = mid + Vector2i(r, r)
	var plan: Dictionary = g.wall_plan()
	check(plan["tiles"].size() == 17 and plan["price"]["poros"] == 17.0, "an L to the other corner: %d tiles, %s" % [plan["tiles"].size(), plan["price"]])
	var had: float = e.isle(0).stock["poros"]
	click(mid + Vector2i(r, r))
	check(e.isle(0).stock["poros"] == had - 17.0, "paid by the tile")
	click(mid + Vector2i(-r, r))
	click(mid + Vector2i(-r, -r))
	var gate: Dictionary = w.occupant[mid + Vector2i(0, r)]
	check(gate["type"] == "gate", "a gate where the road passes: %s" % gate["type"])
	check(w.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "wall").size() == 31, "the rest is wall: %d" % w.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "wall").size())
	check(w.joins(mid + Vector2i(-r, -r)) == 6 and w.joins(mid + Vector2i(0, -r)) == 10, "corners and straight pieces")
	check(g.fort_look("gate", mid + Vector2i(0, r), 0) == [1, 10], "the gate stands in line")
	g._join_walls()
	await process_frame
	check(w.occupant[mid + Vector2i(-r, -r)].has("node"), "each has its picture")
	check(g.world.check("watchtower", mid + Vector2i(-r, -r), 0) == "", "a tower may take the place of a wall")
	g.set_tool("watchtower")
	g.hover = mid + Vector2i(-r, -r)
	g.origin = g.hover
	g.rot = 0
	g._apply()
	check(w.occupant[mid + Vector2i(-r, -r)]["type"] == "watchtower", "and does: %s" % g.message)
	g.set_tool("")

	# --- who gets in ---
	var inside := Tile.to_plane(mid)
	var south := Tile.to_plane(mid + Vector2i(0, 8))
	var north := Tile.to_plane(mid + Vector2i(0, -7))
	var way := w.march_route(north, inside)
	check(not way.is_empty(), "our soldiers find a way in")
	var through := false
	var last := north
	for p in way:
		for k in 20:
			if Tile.from_plane(last.lerp(p, k / 20.0)) == mid + Vector2i(0, r):
				through = true
		last = p
	check(through, "through the gate")
	check(w.march_route(north, inside, true).is_empty() and w.march_route(south, inside, true).is_empty(), "the enemy finds none")
	var walk := w.walk_path(mid + Vector2i(0, -7), mid)
	check(walk.has(mid + Vector2i(0, r)), "carriers take the gate too")

	# --- shut out, they break in ---
	var mine: Squad = g._make_squad("archers", inside, "player")
	mine.order = "hold"
	mine.fire = false
	var foe: Squad = g._make_squad("raiders", south, "pirates")
	foe.hp = 1e6
	foe.order = "charge"
	foe.target = mine
	go(8)
	check(foe.target is Dictionary and foe.target["type"] in World.FORTS, "they go for the wall: %s" % [foe.target.get("type", "") if foe.target is Dictionary else foe.target])
	var hurt: Dictionary = foe.target if foe.target is Dictionary else {}
	check(hurt.has("hp") and hurt["hp"] < g.conquest.full(hurt), "and hack at it: %s" % hurt.get("hp", "whole"))
	check(foe.plane_pos().distance_to(inside) > 5.5, "still outside")
	var n: int = g.conquest.forts.size()
	hurt["hp"] = 5.0
	go(4)
	check(g.conquest.forts.size() < n or w.occupant.get(hurt["tiles"][0], {}).is_empty(), "it falls")
	go(12)
	check(foe.plane_pos().distance_to(inside) < 5.0 or foe.target == mine, "and they are in: %.1f away" % foe.plane_pos().distance_to(inside))
	g.army._drop(foe)

	# --- mended once it is quiet ---
	var piece: Dictionary = w.occupant[mid + Vector2i(r, 0)]
	g.conquest.strike(piece, 100.0, true)
	check(piece["hp"] == 300.0, "a blow")
	go(5)
	check(piece["hp"] == 300.0, "nobody mends under attack")
	go(25)
	check(not piece.has("hp"), "whole again: %s" % piece.get("hp", 0))

	# --- the harbour tower: far out against ships ---
	var tower := {}
	for h: Vector2i in w.island:
		if tower.is_empty() and w.island[h] == 0 and w.check("harbourtower", h, 0).is_empty():
			tower = w.place("harbourtower", h, 0)
			g._add_view(tower)
	check(not tower.is_empty(), "there is room for one at the coast")
	var guard: Dictionary = w.types["harbourtower"]["guard"]
	var ship: Ship = g.fleet._make_ship("pirate", w.gate(tower) + Vector2(guard["ships"] + 1.0, 0))
	g.army._shoot(tower, guard, 1.0)
	check(is_equal_approx(Ship.KINDS["pirate"]["hp"] - ship.hp, Squad.blow(guard["sea"])), "it hits a ship %.0f away: %.1f" % [guard["ships"] + 1.0, Ship.KINDS["pirate"]["hp"] - ship.hp])
	g.fleet.ships.erase(ship)
	ship.queue_free()

	# --- on the Jade isles ---
	var east := range(w.islands.size()).filter(func(i: int) -> bool: return w.region(i) == "east")[0] as int
	var land: Vector2i = w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == east and w.check("wall", h, 0).is_empty())[0]
	check(g.fort_look("wall", land, 0)[0] == 11 and w.cost_of("wall", "east").has("rammed_earth"), "of rammed earth there")
	print("tests: %d failure(s)" % failures)
	quit(failures)
