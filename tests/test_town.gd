extends SceneTree
## Starting a town in the running game: the settling screen, houses dragged out in blocks, workers at the top, the storage.
## Run: godot --headless --path . --script res://tests/test_town.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func click(g: Node, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	g._unhandled_input(e)


func _run() -> void:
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
	var settle := bar.settle

	# the start: settle the first island
	check(settle.visible and not bar.menu.visible and settle.target["island"] == 0 and not settle.place.disabled, "a new game opens on the settling screen")
	bar.toggle_menu()
	check(bar.menu.visible and not settle.visible, "B goes on to the building menu")
	settle.shut = false
	bar._mark()
	e.gold = 0.0
	g.hud.update_stats()
	check(settle.place.disabled and g.fleet.settle_problem(settle.target) == "Not enough gold", "without gold it says so")
	e.gold = 5000.0
	g.hud.update_stats()
	settle.place.pressed.emit()
	check(g.tool == "warehouse" and not settle.visible, "a click takes the harbour in hand")
	var quay := Vector2i.MAX
	for h in Tile.within(Tile.from_plane(w.harbours[0]), 25):
		g.hover = h
		g._refresh_preview()
		if g._build_problem("warehouse", g.origin, g.rot).is_empty():
			quay = h
			break
	check(quay != Vector2i.MAX, "there is room for it in the bay")
	g._apply()
	check(g.tool == "" and g.message.begins_with("Your harbour stands"), "the first harbour leaves the hand")
	check(not settle.visible and bar.menu.visible and g.fleet.settling().is_empty(), "once it stands the building menu takes over")

	# a block of houses
	var free := Vector2i.MAX
	for h in Tile.within(Tile.from_plane(w.islands[0]["center"]), 40):
		if range(4).all(func(k: int) -> bool: return range(2).all(func(j: int) -> bool: return w.check("house", h + Vector2i(k, j) * 2, 0).is_empty())):
			free = h
			break
	var stock: Dictionary = e.isle(0).stock
	var price: float = w.types["house"]["cost"]["wood"]
	stock["wood"] = price * 5
	g.set_tool("house")
	g.rot = 0
	g.hover = free
	var n := w.buildings.size()
	click(g, true)
	check(w.buildings.size() == n, "nothing is built while the button is down")
	g.hover = free + Vector2i(6, 2)
	g._refresh_preview()
	var plan: Array = g.house_plan()
	check(plan.size() == 8 and plan.filter(func(p): return p["why"].is_empty()).size() == 5, "eight would fit, the wood is enough for five")
	check(g.preview.plan_sum.begins_with("5 houses") and g.message.contains("Not enough wood") and g.message.ends_with("for 3 more"), "and it says so: %s" % g.message)
	click(g, true, MOUSE_BUTTON_RIGHT)
	click(g, false)
	check(w.buildings.size() == n and g.tool == "house" and stock["wood"] == price * 5, "right click drops the block, not the house")
	g.hover = free
	click(g, true)
	g.hover = free + Vector2i(6, 2)
	click(g, false)
	check(w.buildings.size() == n + 5 and is_zero_approx(stock["wood"]), "letting go builds five and pays for them")
	g.hover = free
	click(g, true)
	click(g, false)
	check(w.buildings.size() == n + 5 and g.message == "Something is already built here", "a plain click still says why not")
	stock["wood"] = price * 9
	g.hover = free + Vector2i(6, 2)
	click(g, true)
	g.hover = free
	plan = g.house_plan()
	check(plan.size() == 8 and plan.filter(func(p): return not p["fits"]).size() == 5 and plan.filter(func(p): return p["why"].is_empty()).size() == 3, "dragged backwards: five are taken, three fit")
	g._cancel()
	g.hover = free + Vector2i(6, 2)
	click(g, true)
	click(g, false)
	check(w.buildings.size() == n + 6 and stock["wood"] == price * 8, "a plain click builds one")
	e.sandbox = true
	stock["wood"] = 0.0
	g.hover = free + Vector2i(6, 2)
	click(g, true)
	g.hover = free
	click(g, false)
	check(w.buildings.size() == n + 8 and stock["wood"] == 0.0, "sandbox: the rest, for free")
	e.sandbox = false
	g.set_tool("")

	# workers at the top
	for b in w.buildings:
		if b["type"] == "house":
			b["residents"] = 1.0
	e.isle(0).have = {1: 8}
	e.isle(0).need = {1: 5}
	g.rig.position = Vector3(Tile.to_plane(free).x, 0, Tile.to_plane(free).y)
	g.hud.update_stats()
	var says := func() -> String: return Hud.HoverCard.words(g.hud.tier_chips[1][0])
	check(g.hud.tier_chips[1][1].text == "8 / 5" and says.call().contains("3 free"), "people and jobs: %s" % g.hud.tier_chips[1][1].text)
	e.isle(0).need = {1: 20}
	g.hud.update_stats()
	check(says.call().contains("12 too few"), "too few people are counted")
	check(not g.hud.tier_chips[2][0].visible, "a tier nobody lives in stays away")

	# the storage
	var store: StoragePanel = g.hud.store_panel
	store.toggle()
	check(store.visible and not bar.menu.visible, "the storage takes the building menu's place")
	bar.toggle_menu()
	check(not store.visible and bar.menu.visible, "and the menu takes it back")
	var quays: Array = w.buildings.filter(func(b): return b["type"] == "warehouse")
	g.selected = quays[0]
	g._selection_changed()
	check(store.visible, "a click on the harbour opens it")
	g._select_none()
	g.selected = w.buildings.filter(func(b): return b["type"] == "house")[0]
	g._selection_changed()
	check(not store.visible and bar.menu.visible, "a click on a house closes it again")
	g._select_none()
	store.toggle()
	g.selected = quays[0]
	g._selection_changed()
	g._select_none()
	check(store.visible, "opened by its button it stays open")
	g.set_tool("house")
	check(not store.visible, "it steps aside while something is in hand")
	g.set_tool("")
	check(store.visible, "and comes back")
	for f in 3:
		await process_frame
	var cells: Dictionary = g.hud.store_panel.cells
	check(cells.has("wood") and cells.has("fish") and not cells.has("bread") and not cells.has("rice"), "it shows what can be made by now: %s" % [cells.keys()])
	stock["bread"] = 7.0
	stock["wood"] = float(e.capacity(0))
	g.hud.update_stats()
	cells = g.hud.store_panel.cells
	check(cells.has("bread") and cells["bread"]["count"].text == "7" and cells["wood"]["net"].text == "full", "and whatever is there, and what is full")
	check(cells["fish"]["net"].text.begins_with("−"), "fish is eaten: %s" % cells["fish"]["net"].text)
	e.sandbox = true
	for i in w.islands.size():
		var all := StoragePanel.goods_of(w, e, i, g.GOODS, {})
		check(all[0].size() > 0 and all[1].size() > 0, "every island has needs and building materials in its storage")
	e.sandbox = false
	var room := root.get_visible_rect()
	var at := store.get_global_rect()
	check(room.encloses(at) and at.end.x > room.end.x - 12.0 and at.end.y <= bar.row.get_global_rect().position.y, "it sits in the bottom right corner, above the bar: %s" % at)
	check(room.encloses(bar.row.get_global_rect()), "the bar still fits with its new button")
	store.shut()
	check(not store.visible and bar.menu.visible, "shut, the building menu is back")

	# the production screen's groups
	var ledger: ProductionScreen = g.hud.production
	ledger.toggle()
	check(ledger._tab_of.keys() == [0, 1, -1], "only the tiers that live here: %s" % [ledger._tab_of.keys()])
	ledger._tab_of[-1].pressed.emit()
	check(ledger._cells.has("tools") and ledger._cells.has("limestone") and not ledger._cells.has("fish"), "materials only: %s" % [ledger._cells.keys()])
	ledger._tab_of[1].pressed.emit()
	check(ledger._cells.keys() == ["fish", "olives"] and ledger._tab_of[1].button_pressed and not ledger._tab_of[-1].button_pressed, "what Helots want: %s" % [ledger._cells.keys()])
	ledger.toggle()
	ledger.toggle()
	check(ledger.picked == 1, "it remembers the group")
	ledger.pick(0)
	check(ledger._cells.has("bread"), "and all of it again")
	ledger.toggle()

	# a colony
	var melos := 5
	var spot := Vector2i.MAX
	for h: Vector2i in g.sea.tiles:
		if Tile.within(h, 2).any(func(o): return w.island.get(o, -1) == melos):
			spot = h
			break
	var s: Ship = g.fleet._spawn_ship(spot)
	g.fleet.selected_ship = s
	g._selection_changed()
	check(settle.visible and settle.target["island"] == melos and settle.place.disabled, "off a free island it opens again, and asks for wood")
	s.cargo = {"wood": 20.0}
	g._selection_changed()
	check(not settle.place.disabled, "with wood aboard the harbour can be taken")
	settle.place.pressed.emit()
	check(g.fleet.colony_ship == s and g.tool == "warehouse", "it comes out of the ship's hold")
	for h in Tile.within(spot, 10):
		g.hover = h
		g._refresh_preview()
		if g._build_problem("warehouse", g.origin, g.rot).is_empty():
			break
	var gold := e.gold
	g._apply()
	check(w.is_mine(melos) and s.cargo["wood"] == 10.0 and e.gold < gold and not settle.visible and g.message.begins_with("Melos is yours"), "the island is settled, the screen goes: %s" % g.message)
	g._select_none()

	# bamboo poles do as well as wood, here and on the Jade isles
	var fl: RefCounted = g.fleet
	var jade: int = range(w.islands.size()).filter(func(i: int) -> bool: return w.region(i) == "east")[0]
	for c: Array in [[{"poles": 10.0}, "poles", "poles"], [{"wood": 12.0, "poles": 12.0}, "wood", "poles"], [{"wood": 12.0, "poles": 9.0}, "wood", "wood"], [{"wood": 9.0, "poles": 9.0}, "", ""]]:
		s.cargo = c[0].duplicate()
		for k in 2:
			var t := {"island": [melos, jade][k], "ship": s}
			var good: String = c[k + 1]
			check((fl.settle_problem(t) == "") == (good != ""), "%s in the hold for %s: %s" % [c[0], w.islands[t["island"]]["name"], fl.settle_problem(t)])
			check(good == "" or fl.settle_cost(t).has(good), "it is built of %s: %s" % [good, fl.settle_cost(t)])
	s.cargo = {"poles": 15.0}
	fl.colony_ship = s
	fl._pay_colony(jade)
	check(s.cargo == {"poles": 5.0} and e.isle(jade).stock["poles"] >= 30.0, "10 poles go into the harbour, and the first ones for the town are there: %s" % s.cargo)
	fl.colony_ship = null

	# no woodcutters on the Jade isles, but those that stand there from before go on
	var wild: Vector2i = w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == jade and w.check("storehouse", h, 0) == "" and w.check("storehouse", h + Vector2i(4, 0), 0) == "" and w.island.get(h + Vector2i(4, 0), -1) == jade)[0]
	check(w.check("lumberjack", wild, 0) == "Only on the Greek islands", "no woodcutter there: %s" % w.check("lumberjack", wild, 0))
	var old := w.add("lumberjack", w.footprint("lumberjack", wild, 0))
	check(w.check_move(old, wild + Vector2i(4, 0), 0) == "", "an old one can still be moved: %s" % w.check_move(old, wild + Vector2i(4, 0), 0))
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack(w, e, [])))
	check(d["buildings"].any(func(r: Dictionary) -> bool: return r["type"] == "lumberjack"), "it is in the save")
	w.remove_at(wild)

	# a box over ships
	var wide: Vector2i = g.sea.tiles.filter(func(h: Vector2i) -> bool: return Tile.within(h, 8).all(func(o: Vector2i) -> bool: return g.sea.has(o)))[0]
	s.position = Tile.to_world(wide)
	var s2: Ship = g.fleet._spawn_ship(wide + Vector2i(5, 0))
	var foe: Ship = g.fleet._spawn_ship(wide + Vector2i(0, 4), "pirate")
	g.rig.set_view(Tile.to_plane(wide), 30.0)
	await process_frame
	var on: Vector2 = g._on_screen(s.global_position)
	var back: Vector3 = g.rig.ground_at(on)
	check(Vector2(back.x, back.z).distance_to(s.plane_pos()) < 0.6, "the ship is where the mouse finds it: %s, %s" % [back, s.position])
	var drag := func(a: Vector2, b: Vector2, shift := false) -> void:
		for down in [true, false]:
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE_BUTTON_LEFT
			m.pressed = down
			m.shift_pressed = shift
			m.position = a if down else b
			g._unhandled_input(m)
	drag.call(on - Vector2(60, 60), on - Vector2(3, 3))
	check(g.fleet.selected_ship == s and g.fleet._my_ships() == [s], "a box that touches a ship selects it")
	var on2: Vector2 = g._on_screen(s2.global_position)
	drag.call(on2 - Vector2(12, 12), on2 + Vector2(12, 12), true)
	check(g.fleet._my_ships() == [s, s2], "Shift adds another")
	g._select_none()
	drag.call(Vector2.ZERO, root.get_visible_rect().size)
	check(g.fleet._my_ships().size() == 2 and foe not in g.fleet._my_ships(), "a big box takes all of yours, no pirates")
	g.fleet.order_ships(Tile.to_world(wide + Vector2i(2, -3)))
	check(s.goto != Vector2.INF and s2.goto != Vector2.INF and s.goto.distance_to(s2.goto) > 3.0, "they sail together, side by side: %s %s" % [s.goto, s2.goto])
	var lead: Ship = g.fleet.selected_ship
	g.fleet.ships.erase(lead)
	g.fleet._on_ship_removed(lead)
	check(g.fleet._my_ships().size() == 1 and g.fleet.selected_ship != lead, "the first one lost, the other stays selected")
	drag.call(on + Vector2(0, 200), on + Vector2(30, 230))
	check(g.fleet.selected_ship == null, "a box over nothing selects nothing")
	var men: Squad = g._make_squad("hoplites", Tile.to_plane(wide), "player")
	drag.call(Vector2.ZERO, root.get_visible_rect().size)
	check(g.selected_squads == [men] and g.fleet.selected_ship == null, "soldiers in the box go first")
	g._select_none()

	# starting over
	g.new_game(false)
	check(settle.visible and settle.target["island"] == 0 and g.house_from == g.NO_HEX, "a new game starts with settling again")
	settle.shut = true  # closed without building a harbour
	bar.open = false
	bar._mark()
	g.new_game(false)
	check(settle.visible, "also when it was closed in the game before")
	bar.toggle_menu()
	bar.toggle_menu()
	check(not bar.open and not settle.visible, "the building menu closed")
	g.new_game(true)
	check(settle.visible, "and when the building menu was closed, in sandbox")
	print("tests: %d failure(s)" % failures)
	quit(failures)
