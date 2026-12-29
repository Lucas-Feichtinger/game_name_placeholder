extends SceneTree
## The bottom bar in the running game: tiers, pins, number keys, and the move, copy and upgrade tools.
## Run: godot --headless --path . --script res://tests/test_bar.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py bar")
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
	var bar: BottomBar = g.hud.bar

	# every building with a category is in exactly one tier
	for region in ["west", "east"]:
		var seen := {}
		for t in range(1, 6):
			for id in BottomBar.tools_of(w, e, region, t):
				check(not seen.has(id), "%s is in one tier only" % id)
				seen[id] = true
		for id in w.types:
			if w.types[id].has("category") and w.types[id].get("region", "west") in ["any", region]:
				check(seen.has(id), "%s can be found in the %s menu" % [id, region])
	var t2 := BottomBar.tools_of(w, e, "west", 2)
	check(t2.slice(0, 2) == ["flax", "weaver"] and t2.find("stonequarry") < t2.find("sailmaker") and t2.find("shipwright") < t2.find("claypit") and t2.slice(-4) == ["potter", "wall", "gate", "watchtower"],
		"tier 2 runs linen, stone, ..., sails & ships, ..., pottery, defence last: %s" % [t2])
	check(BottomBar.tools_of(w, e, "west", 4) == ["sheep", "murex", "dyeworks"], "tier 4 makes purple cloth")
	var t3 := BottomBar.tools_of(w, e, "west", 3)
	check(t3.slice(0, 3) == ["vineyard", "winepress", "olivepress"] and t3.find("toolsmith") < t3.find("goats") and t3.find("architects") + 1 == t3.find("bathhouse") and t3.back() == "harbourtower",
		"tier 3 runs wine & oil, tools, plans, baths, ..., army last: %s" % [t3])
	check(BottomBar.materials(w, "west", g.GOODS) == ["wood", "poros", "tools", "diagrammata"], "the middle holds the Greek building materials")
	check(BottomBar.maker_of(w, "west", "wood") == "lumberjack" and BottomBar.maker_of(w, "east", "poles") == "bambooworks" and "poles" in BottomBar.materials(w, "east", ["bamboo", "poles"]) and "bamboo" not in BottomBar.materials(w, "east", ["bamboo", "poles"]), "a material knows its maker")

	for t in [1, 2, 3]:
		check("lumberjack" not in BottomBar.tools_of(w, e, "east", t), "no woodcutter on the Jade isles, tier %d" % t)

	# the menu and the number keys
	bar.toggle_menu()  # past the settling screen
	check(bar.menu.visible and bar.tier == 1 and bar.numerals.size() == 5, "starts open on tier I of five")
	bar.next_tier()
	check(bar.tier == 1, "tab stays on tier I while nobody of tier II lives here")
	e.reached = 2
	bar.next_tier()
	check(bar.tier == 2 and bar.tool_at(0) == "flax", "once reached, tab goes to tier II; keys pick from it")
	g.set_tool("house")
	check(not bar.menu.visible and bar.open, "the menu steps aside for a tool")
	g.set_tool("")
	check(bar.menu.visible, "and comes back")
	g._cancel()
	check(not bar.menu.visible and bar.tool_at(0) == "house", "Esc closes it; now keys pick the pins")

	# pins
	bar.toggle_pin("fishery")
	check(bar.pins[5] == "fishery", "pinned in the free slot")
	bar.toggle_pin("temple")
	check("temple" not in bar.pins, "a full bar takes no more")
	bar.toggle_pin("fishery")
	check(bar.pins[5] == "", "unpinned")
	await process_frame

	# the tools
	e.gold = 0.0
	var from := _free(g, "house", Vector2i.MAX)
	var b := w.place("house", from, 0)
	g._add_view(b)
	b["residents"] = 2.0
	b["tier"] = 2
	var to := _free(g, "house", from)
	var n := w.buildings.size()
	g.set_tool("move")
	g.hover = from
	g._apply()
	check(is_same(g.moving, b) and g.tool == "house", "picked up")
	g._cancel()
	check(g.moving.is_empty() and g.tool == "move" and w.occupant[from] == b, "Esc puts it back")
	g._apply()
	g.hover = to
	g._refresh_preview()
	g._apply()
	check(is_same(w.occupant.get(to), b) and not w.occupant.has(from), "put down in the new place, the old one free")
	check(b["tier"] == 2 and b["residents"] == 2.0 and e.gold == 0.0 and w.buildings.size() == n, "with its people, for free, once")
	check(w.check_move(b, to + Vector2i(1, 0), 0) != "Something is already built here", "its own tiles don't block a small step")
	check(is_same(w.occupant[to], b), "checking changes nothing")
	for o in w.buildings:
		if o["type"] == "stockade":
			check(g.move_problem(o) != "", "the Telchines' stockade stays")

	g.set_tool("copy")
	g.hover = to
	g._apply()
	check(g.tool == "house", "copy takes the building in hand")

	e.sandbox = true
	g.set_tool("upgrade")
	g.hover = to
	g._upgraded = {}
	g._apply()
	g._apply()
	check(b["tier"] == 3, "upgrade: one step per click, also when dragged across")
	for id in ["demolish", "move", "upgrade", "copy", "escort", "road", "stop1"]:
		g.set_tool(id)  # the preview and the hint know every tool
	g.set_tool("")
	g.next_ship()
	g.next_squad()
	check(g.message.begins_with("You have no soldiers"), "no soldiers yet: says so")

	print("tests: %d failure(s)" % failures)
	quit(failures)


## A free spot for a building on the first island, well away from `not_near`.
func _free(g: Node, id: String, not_near: Vector2i) -> Vector2i:
	var c := Tile.from_plane(g.world.islands[0]["center"])
	for h in Tile.within(c, 30):
		if g.world.check(id, h, 0).is_empty() and (not_near == Vector2i.MAX or Tile.distance(h, not_near) > 6):
			return h
	return c
