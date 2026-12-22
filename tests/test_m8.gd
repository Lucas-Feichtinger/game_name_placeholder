extends SceneTree
## Run: godot --headless --script res://tests/test_m8.gd   (exit code = number of failures)
## Fights at sea: enemies hunt ships, warships fight back, escort and are repaired in harbour.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	var w := World.new()
	w.load_types()
	w.generate(42, 502, 135)
	var sea := Sea.new(w)
	var econ := Economy.new(w)
	var ships: Array[Ship] = []
	var fights := SeaFights.new(sea, econ, ships)

	# a lone trireme that meets pirates gets attacked and sunk, its cargo with it
	var mid := Tile.from_plane(Vector2(472, 108))
	var pirate := _ship("pirate", mid, ships)
	var trade := _ship("trade", mid + Vector2i(2, 0), ships)
	trade.cargo = {"wine": 20.0}
	var sunk := []
	fights.removed.connect(func(s): sunk.append(s))
	fights.tick(1.0)
	check(trade.hp < 100 and is_equal_approx(trade.hp, 100.0 - Ship.KINDS["pirate"]["attack"]), "pirates attack: %s" % trade.hp)
	check(fights.target(trade) == null, "triremes never fight back")
	for i in 20:
		fights.tick(1.0)
	check(sunk.has(trade) and not ships.has(trade), "the trireme sinks")

	# they let go of what is out of their sight
	var far := _ship("trade", Tile.from_plane(Vector2(120, 20)), ships)
	check(fights.target(pirate) == null, "pirates don't hunt across the whole map")
	ships.erase(far)

	# a warship sinks the pirates and earns the bounty
	pirate.position = Tile.to_world(mid)
	pirate.hp = Ship.KINDS["pirate"]["hp"]
	var war := _ship("warship", mid + Vector2i(3, 0), ships)
	var resumed := []
	fights.resume = func(s): resumed.append(s)
	var gold := econ.gold
	for i in 12:
		fights.tick(1.0)
	check(sunk.has(pirate), "the warship sinks the pirates")
	check(war.hp > 0 and war.hp < Ship.KINDS["warship"]["hp"], "the warship survives with damage: %s" % war.hp)
	check(is_equal_approx(econ.gold - gold, Ship.KINDS["pirate"]["bounty"]), "bounty paid")
	check(resumed.has(war), "the warship goes back to its route after the fight")

	# ships are repaired while they wait at a warehouse
	war.wait = 2.0
	var before := war.hp
	fights.tick(1.0)
	check(war.hp > before, "repairs at a stop")

	# warships chase what they spot, and guard the ship they escort
	var p2 := _ship("pirate", mid + Vector2i(10, 0), ships)
	war.position = Tile.to_world(mid)
	war.wait = 0.0
	fights.tick(1.0)
	check(not war.path.is_empty(), "warship sails toward pirates it spots")
	ships.erase(p2)
	var guarded := _ship("trade", mid + Vector2i(-8, 2), ships)
	war.escort = guarded
	war.fighting = false
	fights.tick(1.0)
	check(not war.path.is_empty(), "escort follows its ship")

	for s in ships + sunk + [far, p2]:
		if is_instance_valid(s):
			s.free()
	print("tests: %d failure(s)" % failures)
	quit(failures)


func _ship(kind: String, h: Vector2i, list: Array[Ship]) -> Ship:
	var s := Ship.new()
	s.set_kind(kind)
	s.position = Tile.to_world(h)
	list.append(s)
	return s
