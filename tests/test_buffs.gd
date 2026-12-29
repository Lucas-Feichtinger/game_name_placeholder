extends SceneTree
## What a bakery or temple in hand would do for the houses round it, shown before it is built, and the signs over the
## places for mines. Run: python tests/run.py buffs

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py buffs")
		quit(1)
		return
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)  # the mouse must not move the hover tile under the test
	var w: World = g.world
	var e: Economy = g.economy
	e.sandbox = true
	var houses := []
	for h: Vector2i in w.island:
		if w.island[h] == 0 and houses.size() < 6 and w.check("house", h, 0) == "" and (houses.is_empty() or Tile.distance(w.hub(houses[0]), h) < 7):
			var b := w.place("house", h, 0)
			b["tier"] = 1 + houses.size() % 2
			b["residents"] = 2.0
			g._add_view(b)
			houses.append(b)
	check(houses.size() == 6, "six houses stand")
	var spot := Vector2i(-1, -1)
	for h in Tile.within(w.hub(houses[0]), 7):
		if spot.x < 0 and w.check("bakery", h, 0) == "" and houses.all(func(b: Dictionary) -> bool: return Tile.distance(w.hub(b), w.hub({"tiles": w.footprint("bakery", h, 0)})) <= 8):
			spot = h
	check(spot.x >= 0, "room for a bakery")
	g.set_tool("bakery")
	g.hover = spot
	g.preview.refresh()
	check(g.preview.helps.size() == 3 and g.preview.helps.all(func(p: Array) -> bool: return p[0]["tier"] == 2), "the three tier 2 houses are helped, tier 1 is not: %d" % g.preview.helps.size())
	check(g.preview.help_said == "3 houses get +1 person, +1 gold", "it says so: " + g.preview.help_said)
	g.hud.update_info()
	check(g.hud._hint_line.text == g.preview.help_said, "and so does the hint: " + g.hud._hint_line.text)
	g.look(Tile.center(houses[0]["tiles"]), 20.0)
	g.signs.queue_redraw()
	await process_frame
	await process_frame
	check(g.signs.shown.filter(func(s: Array) -> bool: return s[1] == "gift").size() > 0, "signs over them")
	var bakery := w.place("bakery", spot, 0)
	g.preview.refresh()
	check(g.preview.helps.is_empty() and g.preview.help_said.begins_with("No house"), "a second one next to it brings them nothing")
	check(e.would_help("bakery", 0, w.hub(bakery), bakery).size() == 3, "but the one being moved doesn't count against itself")
	check(e.would_help("mill", 0, w.hub(bakery)).is_empty(), "a mill helps no house")
	g.set_tool("mill")
	g.preview.refresh()
	check(g.preview.help_said == "", "and says nothing about it")
	g.set_tool("")

	# the signs over the mine spots
	var mine: Dictionary = w.mine_spots[0]
	g.look(Tile.center(mine["tiles"]), 20.0)
	g.signs.queue_redraw()
	await process_frame
	await process_frame
	var over := func() -> bool: return g.signs.shown.any(func(s: Array) -> bool: return s[1] == "spot" and is_same(s[0], mine))
	check(over.call(), "a sign over a free mine spot")
	var isle: int = w.island[mine["tiles"][0]]
	for far: Array in [[190.0, true, false], [220.0, true, true], [245.0, false, true], [190.0, true, false]]:  # the names of the islands take over
		g.look(Tile.center(mine["tiles"]), far[0])
		g.signs.queue_redraw()
		g.isle_names.queue_redraw()
		await process_frame
		await process_frame
		check(over.call() == far[1], "at %.0f the ore sign shows: %s" % [far[0], far[1]])
		check(g.isle_names.shown.any(func(n: Array) -> bool: return n[0] == isle) == far[2], "at %.0f the island's name shows: %s" % [far[0], far[2]])
	g.look(Tile.center(mine["tiles"]), 20.0)
	w.place("coppermine", mine["origin"], mine["rot"])
	g.signs.queue_redraw()
	await process_frame
	await process_frame
	check(not over.call(), "none once a mine stands there")
	print("buffs: %d failure(s)" % failures)
	quit(1 if failures else 0)
