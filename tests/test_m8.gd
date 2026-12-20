extends SceneTree
## Run: godot --headless --script res://tests/test_m8.gd   (exit code = number of failures)
## The Deep: pirates and the Kraken hunt ships there, warships fight back.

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
	var deep := Deep.new(w, sea, econ, ships)
	deep.rng.seed = 1
	var r := w.deep_rect()

	# pirates appear only on deep water in the Deep, at most two at a time
	for i in 2000:
		deep._spawn(1.0)
	check(deep.count("pirate") == Deep.MAX_PIRATES, "two pirate ships appear (%d)" % deep.count("pirate"))
	check(ships.all(func(s): return r.has_point(s.plane_pos())), "pirates appear in the Deep")
	check(deep.count("kraken") == 0, "no Kraken before 20 minutes")
	ships.clear()

	# a lone trireme crossing the Deep gets attacked and sunk, its cargo with it
	var mid := Tile.from_plane(r.get_center())
	var pirate := deep.spawn("pirate", mid)
	var trade := _ship("trade", mid + Vector2i(2, 0), ships)
	trade.cargo = {"wine": 20.0}
	var sunk := []
	deep.removed.connect(func(s): sunk.append(s))
	deep.tick(1.0)
	check(trade.hp < 100 and is_equal_approx(trade.hp, 100.0 - Ship.KINDS["pirate"]["attack"]), "pirates attack: %s" % trade.hp)
	check(deep.target(trade) == null, "triremes never fight back")
	for i in 20:
		deep.tick(1.0)
	check(sunk.has(trade) and not ships.has(trade), "the trireme sinks")

	# pirates don't follow prey far from the Deep
	var far := _ship("trade", Tile.from_plane(Vector2(120, 20)), ships)
	pirate.position = Vector3(far.position.x + 3, 0, far.position.z)
	check(deep.target(pirate) == null, "pirates stay near the Deep")
	ships.erase(far)

	# a warship sinks the pirates and earns the bounty
	pirate.position = Tile.to_world(mid)
	pirate.hp = Ship.KINDS["pirate"]["hp"]
	var war := _ship("warship", mid + Vector2i(3, 0), ships)
	var resumed := []
	deep.resume = func(s): resumed.append(s)
	var gold := econ.gold
	for i in 12:
		deep.tick(1.0)
	check(sunk.has(pirate), "the warship sinks the pirates")
	check(war.hp > 0 and war.hp < Ship.KINDS["warship"]["hp"], "the warship survives with damage: %s" % war.hp)
	check(is_equal_approx(econ.gold - gold, Ship.KINDS["pirate"]["bounty"]), "bounty paid")
	check(resumed.has(war), "the warship goes back to its route after the fight")

	# ships are repaired while they wait at a warehouse
	war.wait = 2.0
	var before := war.hp
	deep.tick(1.0)
	check(war.hp > before, "repairs at a stop")

	# warships chase what they spot, and guard the ship they escort
	var p2 := deep.spawn("pirate", mid + Vector2i(10, 0))
	war.position = Tile.to_world(mid)
	war.wait = 0.0
	deep.tick(1.0)
	check(not war.path.is_empty(), "warship sails toward pirates it spots")
	ships.erase(p2)
	var guarded := _ship("trade", mid + Vector2i(-8, 2), ships)
	war.escort = guarded
	war.fighting = false
	deep.tick(1.0)
	check(not war.path.is_empty(), "escort follows its ship")

	# the Kraken rises after 20 minutes, and pirates live only a few minutes
	deep.time = Deep.KRAKEN_AFTER + 1
	for i in 6000:
		deep._spawn(1.0)
		if deep.count("kraken") > 0:
			break
	check(deep.count("kraken") == 1, "the Kraken rises")
	var old := deep.spawn("pirate", mid + Vector2i(0, 20))
	old.age = Deep.LIFETIME["pirate"]
	deep._think(old, 1.0)
	check(not ships.has(old) and old.hp > 0, "pirates sail off after a while")

	for s in ships + sunk + [old, far, p2]:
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
