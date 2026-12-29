extends SceneTree
## New buildings go up with a sound of their own and stand at full height when the last knock is heard.

const Raising := preload("res://scripts/raising.gd")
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
	var r: Node = g.raising
	for s: String in Raising.SOUNDS:
		var a: AudioStream = load("res://assets/sounds/build_%s.wav" % s)
		check(a != null and r._players.has(s), "there is a sound %s" % s)
		check(a.get_length() <= 2.0, "%s is no longer than two seconds: %.2f" % [s, a.get_length()])
	for id: String in Raising.STONE + Raising.BIG + Raising.HOUSE:
		check(w.types.has(id), "%s is a building" % id)
	for id: String in w.types:
		check(Raising.sound_of(id, w.types[id]) in Raising.SOUNDS or w.types[id].has("module_of") or id in World.ROADS, "%s has a sound" % id)
	check(Raising.sound_of("jadehouse", w.types["jadehouse"]) == "bamboo" and Raising.sound_of("bakery", w.types["bakery"]) == "saw" and Raising.sound_of("temple", w.types["temple"]) == "temple" and Raising.sound_of("wheatfield", w.types["wheatfield"]) == "", "bamboo, saw, temple, and nothing for a field")
	check(Settings.ROWS["sound"]["choices"].any(func(c: Array) -> bool: return c[0] == 0.0), "it can be turned off")

	g.economy.sandbox = true
	var put := func(id: String) -> Dictionary:
		g.set_tool(id)
		for h: Vector2i in Tile.within(Tile.from_plane(w.islands[0]["center"]), 40):
			if g._build_problem(id, h, 0) == "":
				g.hover = h
				g.origin = h
				g.rot = 0
				g._apply()
				return w.occupant.get(h, {})
		return {}
	var a: Dictionary = put.call("house")
	check(not a.is_empty() and r.last == "house", "the first house: %s" % r.last)
	check(a["node"].get_child(0).scale.y < 0.5, "it only begins to stand: %.2f" % a["node"].get_child(0).scale.y)
	var b: Dictionary = put.call("house")
	check(not b.is_empty() and r.last == "short", "a second one right after it is short: %s" % r.last)
	put.call("bakery")
	check(r.last == "saw", "a workshop: %s" % r.last)
	r.last = ""
	put.call("path")
	check(r.last == "", "a road is laid without")
	await create_timer(1.6).timeout
	check(is_equal_approx(a["node"].get_child(0).scale.y, 1.0) and is_equal_approx(b["node"].get_child(0).scale.y, 1.0), "after the last knock they stand: %.3f %.3f" % [a["node"].get_child(0).scale.y, b["node"].get_child(0).scale.y])
	print("tests: %d failure(s)" % failures)
	quit(1 if failures else 0)
