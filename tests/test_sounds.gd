extends SceneTree
## Every sound is there and short enough, and what happens in the game is heard: a battle, building, ships, the land around.

const Sounds := preload("res://scripts/sounds.gd")
const Rig := preload("res://scripts/rig.gd")
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _initialize() -> void:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	var w: World = g.world
	var s: Node = g.sounds
	for name_: String in Sounds.ONE:
		for f: String in Sounds.ONE[name_][0]:
			check(s._files.has(f), "there is a file %s" % f)
			check(s._files.has(f) and (s._files[f].get_length() <= 2.01 or name_ == "surf"), "%s is no longer than two seconds" % f)
	for name_: String in Sounds.LOOPS:
		check(s._loops.has(name_) and s._loops[name_].stream.loop, "%s runs on" % name_)
	for ids: Array in Sounds.WORK.values() + [Sounds.HERDS.keys(), Sounds.LEAFY]:
		for id: String in ids:
			check(w.types.has(id), "%s is a building" % id)
	check(AudioServer.get_bus_index(Sounds.AROUND) > 0, "the surroundings have a bus of their own")

	# far away is quieter, and from far out nothing is heard
	var c: Vector2 = w.islands[0]["center"]
	g.rig.set_view(c, 20.0)
	await process_frame
	var eye := Vector2(g.rig.position.x, g.rig.position.z)
	check(s.hears(eye) > 0.9 and s.hears(eye + Vector2(20, 0)) < s.hears(eye) and s.hears(eye + Vector2(80, 0)) == 0.0, "near loud, far not at all")
	g.rig.set_view(c, 100.0)
	check(s.hears(eye) < 0.4, "quieter from farther out: %.2f" % s.hears(eye))
	g.rig.set_view(c, 400.0)
	check(s.hears(eye) == 0.0, "nothing from very far out")
	g.rig.set_view(c, 20.0)

	# many at once are only a few
	s.count.clear()
	for i in 60:
		Sounds.at("clash", Vector3(eye.x, 0, eye.y))
	check(s.count.get("clash", 0) == 1, "sixty blows in one moment are one: %d" % s.count.get("clash", 0))

	# laying and pulling down
	g.economy.sandbox = true
	for id: String in ["path", "trees", "wheatfield", "road"]:
		Sounds.lay(id, Vector3(eye.x, 0, eye.y))
	check(s.count.has("sow") and s.count.has("pave"), "fields and stone roads are heard: %s" % s.count)
	g.set_tool("house")
	for h: Vector2i in Tile.within(Tile.from_plane(c), 40):
		if g._build_problem("house", h, 0) == "":
			g.rig.set_view(Tile.to_plane(h), 20.0)
			g.hover = h
			g.origin = h
			g.rot = 0
			g._apply()
			g.set_tool("demolish")
			g._apply()
			break
	check(s.count.has("down"), "a house pulled down is heard: %s" % s.count)
	check(s.count.has("dig") and s.count.has("leaves"), "a path and trees are heard: %s" % s.count)
	g.set_tool("")

	# a battle
	var at := Vector2.INF
	for d in 60:
		for h: Vector2i in Tile.within(Tile.from_plane(c), d):
			if at == Vector2.INF and Tile.distance(h, Tile.from_plane(c)) == d and Tile.within(h, 5).all(func(n: Vector2i) -> bool: return w.ground(n) >= 0 and w.terrain[n] in [World.T.GRASS, World.T.SAND] and not w.occupant.has(n) and not w.cliff(h, n)):
				at = Tile.to_plane(h)
	for k in 3:
		g.selected_squads.append(g._make_squad(["hoplites", "hoplites", "archers"][k], at + Vector2(k * 2.5, 0), "player"))
	g._selection_changed()
	check(s.count.has("ready"), "picking soldiers is heard")
	for k in 2:
		g._make_squad("raiders", at + Vector2(k * 3.0, 9.0), "pirates").path = w.march_route(at + Vector2(k * 3.0, 9.0), at)
	var men: Array = g.army.squads.filter(func(q: Squad) -> bool: return q.is_enemy())
	check(not men.is_empty(), "there is a fight")
	var loudest := {}
	Engine.time_scale = 3.0
	for f in 1800:
		if men and is_instance_valid(men[0]):
			g.rig.set_view(men[0].plane_pos(), 20.0)
		await process_frame
		for name_: String in s.level:
			loudest[name_] = maxf(loudest.get(name_, 0.0), s.level[name_])
		if s.count.has("clash") and s.count["clash"] > 6 and s.count.has("fall") and loudest["din"] > 0.2:
			break
	Engine.time_scale = 1.0
	check(s.count.get("clash", 0) > 4 and s.count.has("fall"), "blows and cries: %s" % s.count)
	check(loudest["din"] > 0.2, "the noise of the whole: %s" % loudest)
	check(loudest["march_bronze"] + loudest["march_light"] > 0.0, "marching: %s" % loudest)
	check(loudest["wind"] > 0.3, "wind: %s" % loudest)
	print("heard: ", s.count)
	print("tests: %d failure(s)" % failures)
	quit(1 if failures else 0)
