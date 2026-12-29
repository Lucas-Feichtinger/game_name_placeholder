extends SceneTree
## The look and the words of the UI: every thing has a description, every card and panel can be laid out, text can be
## read in every colour, nothing lies over anything else in small and large windows, and changing the colours keeps
## open what was open.
## Run: godot --headless --path . --script res://tests/test_ui.gd   (exit code = number of failures)

const Texts := preload("res://scripts/texts.gd")
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for f in n:
		await process_frame


## How well two colours stand apart, as web pages measure it: 4.5 for text, 3 for large text and pictures.
static func contrast(a: Color, b: Color) -> float:
	var l := [a, b].map(func(c: Color) -> float:
		var s := c.srgb_to_linear()
		return 0.2126 * s.r + 0.7152 * s.g + 0.0722 * s.b)
	return (maxf(l[0], l[1]) + 0.05) / (minf(l[0], l[1]) + 0.05)


func _right(at: Vector2, down: bool) -> void:
	_move(at)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = down
	e.position = at
	e.global_position = at
	root.push_input(e, true)


func _move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	root.push_input(e, true)


func _run() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py ui")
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
	var debug: RefCounted = load("res://scripts/debug_views.gd").new(g)  # puts buildings somewhere
	var e: Economy = g.economy
	check(UiTheme.palette == "parchment", "a new player gets parchment")

	# one sentence or two for everything
	for id: String in w.types:
		_sentence(Texts.building(id), id)
	for good: String in g.GOODS:
		_sentence(Texts.good(good), good)
		check(Texts.good_name(good) != "", "%s has a name" % good)
	for t: int in e.tiers:
		_sentence(Texts.people(t), "tier %d" % t)
	for kind: String in Ship.KINDS:
		_sentence(Texts.ship(kind), kind)
	for id: String in ["select", "demolish", "move", "upgrade", "copy", "build", "production", "storage", "trade", "ships", "soldiers", "slot", "pause", "sandbox", "menu", "gold"]:
		_sentence(Texts.ui(id)[1], id)

	# text can be read in every colour
	for name: String in UiTheme.PALETTES:
		UiTheme.paint(name)
		var ground := Color(UiTheme.PANEL, 1.0)
		for c: Array in [["INK", UiTheme.INK, 7.0], ["SOFT", UiTheme.SOFT, 4.5], ["TITLE", UiTheme.TITLE, 7.0], ["GOOD_INK", UiTheme.GOOD_INK, 4.5], ["BAD_INK", UiTheme.BAD_INK, 4.5]]:
			check(contrast(c[1], ground) >= c[2], "%s: %s on the panel is %.1f" % [name, c[0], contrast(c[1], ground)])
			check(contrast(c[1], ground.lerp(Color(UiTheme.WELL, 1.0), UiTheme.WELL.a)) >= c[2] - 0.7, "%s: %s on a button" % [name, c[0]])
		check(contrast(UiTheme.ON_CHOSEN, UiTheme.CHOSEN) >= 4.5, "%s: what is picked can be read" % name)
		check(contrast(UiTheme.CHOSEN, ground) >= 3.0, "%s: what is picked stands out" % name)
	UiTheme.paint("parchment")
	check(UiTheme.thousands(1234567.0) == "1\u2009234\u2009567" and UiTheme.thousands(-45.0) == "−45" and UiTheme.signed(-0.5) == "−0.5" and UiTheme.signed(2.0, 0) == "+2", "numbers are written alike")

	# every card can be laid out, on a Greek island and a Jade one, locked, open and in sandbox
	var hud: Hud = g.hud
	hud.bar.toggle_menu()  # past the settling screen
	var card: Control = hud.card
	for island: int in [0, w.islands.find(w.islands.filter(func(i: Dictionary) -> bool: return i["region"] == "east")[0])]:
		var at: Vector2 = w.islands[island]["center"]
		g.rig.position = Vector3(at.x, 0, at.y)
		check(g.current_island() == island, "looking at island %d" % island)
		for free: bool in [false, true]:
			e.sandbox = free
			var all := {}
			for id: String in w.types:
				all[id] = card.building(id)
			for good: String in g.GOODS + ["gold"]:
				all[good + " (good)"] = card.good(good, true)
			for t: int in e.tiers:
				all["tier %d" % t] = card.people(t)
			for god: String in e.gods:
				all[god] = card.god(god)
			for kind: String in Ship.KINDS:
				all[kind] = card.ship(kind, "Not enough wood on this island")
			for kind: String in Squad.KINDS:
				all[kind] = card.squad(kind)
			for k: String in all:
				card._build(all[k])
				var s: Vector2 = card.get_combined_minimum_size()
				check(s.x >= 300.0 and s.x <= 410.0, "%s: its card is %s" % [k, s])
				check(all[k]["name"] != "" and all[k]["says"] != "", "%s: its card has a name and a sentence" % k)
	e.sandbox = false
	g.rig.position = Vector3(w.islands[0]["center"].x, 0, w.islands[0]["center"].y)

	# hovering: the card comes after a moment, stays out of the way, and goes
	hud.bar.show_tier(1)
	await frames(3)
	var b: Button = hud.buttons["fishery"]
	b.mouse_entered.emit()
	await create_timer(0.4).timeout
	check(card.visible and Hud.HoverCard.words(b).contains("jetty"), "resting on the fishery explains it")
	check(root.get_visible_rect().encloses(card.get_global_rect()) and not card.get_global_rect().intersects(hud.bar.menu.get_global_rect()), "over the menu, not on it: %s" % card.get_global_rect())
	b.mouse_exited.emit()
	await frames(3)
	check(not card.visible, "the mouse leaves, the card goes")
	b.mouse_entered.emit()
	await create_timer(0.4).timeout
	g.set_tool("house")
	await frames(3)
	check(not card.visible, "it goes with what it explains")
	g.set_tool("")

	# whatever is a picture only explains itself
	e.sandbox = true
	e.gods_awake = true
	for god: String in e.gods:
		e.favour[god] = 50.0
	hud.store_panel.toggle()
	await frames(2)
	for c: Button in hud.find_children("*", "Button", true, false):
		if c.text == "" or c.text.length() == 1:
			check(Hud.HoverCard.words(c).strip_edges() != "", "a button without words explains itself: %s" % c.get_path())
	hud.store_panel.shut()

	# the panel of whatever is selected
	var town := Tile.from_plane(w.islands[0]["center"])
	var made := {}
	for id: String in ["house", "farm", "bakery", "temple", "storehouse", "agora", "barracks", "watchtower", "lumberjack", "potter"]:
		made[id] = debug._place_near(id, town)
		check(not made[id].is_empty(), "room for a %s" % id)
	debug._fill_area(made["farm"])
	for id: String in ["warehouse", "shipwright"]:
		made[id] = debug._place_near(id, Tile.from_plane(w.harbours[0]))
	e.sandbox = false
	for t in 30:
		e.tick(1.0)
	for id: String in made:
		g.selected = made[id]
		g._selection_changed()
		await frames(2)
		check(hud.panel.visible and _inside(hud, hud.panel), "the panel of a %s fits: %s" % [id, hud.panel.get_global_rect()])
	for id: String in w.types:  # every kind there is, on an island where it belongs
		if id == "trees":
			continue  # no building: planting makes the tile forest
		var there := Tile.from_plane(w.islands[0 if w.types[id].get("region", "west") in ["any", "west"] else w.islands.size() - 1]["center"])
		var b_: Dictionary = {}
		for h: Vector2i in Tile.within(there, 40):
			if w.terrain.get(h) in World.BUILDABLE and not w.occupant.has(h) and w.footprint(id, h, 0).all(func(o: Vector2i) -> bool: return w.terrain.get(o) in World.BUILDABLE and not w.occupant.has(o)):
				b_ = w.place(id, h, 0)
				break
		check(not b_.is_empty(), "a free spot for a %s" % id)
		g.selected = b_
		g._selection_changed()
		g.hud.update_details()
		check(hud.panel.visible and hud.panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text in [hud.name_of(id).get_slice(" (", 0), e.tiers[b_.get("tier", 1)]["name"]]),
			"a %s says what it is" % id)
		g._select_none()
		w.remove_at(b_["tiles"][0])
	var works: Dictionary = made["bakery"]
	for status: Array in [["Working", 1], ["Short of workers (40%)", -1], ["Needs more fields (3/20)", -1], ["Waiting for flour", -1], ["Waiting for a carrier", -1],
			["No harbour or warehouse in reach", -1], ["Storage full of bread (50): use some, ship it away or build another harbour", -1]]:
		works["status"] = status[0]
		var how: Array = hud.panel.standing(works)
		check(how[2] == status[1] and how[0].length() < 22 and (how[1] != "") == (status[1] < 0), "%s is told short, with what to do: %s" % [status[0], how])
	g.dedicate(made["temple"], "athena")
	g.selected = made["temple"]
	g._selection_changed()
	check(hud.panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == ("Temple of Athena" if Economy.GODS_ON else "Temple")), "a temple shows its god, or none while the gods are parked")
	var ship: Ship = g.fleet._spawn_ship(g.sea.dock(made["warehouse"]))
	ship.cargo = {"wood": 25.0}
	g._select_none()
	g.fleet.selected_ship = ship
	hud.panel.route_open = true
	g._selection_changed()
	await frames(2)
	check(hud.panel.visible and _inside(hud, hud.panel), "a ship with its route open fits: %s" % hud.panel.get_global_rect())
	hud.panel.route_open = false
	for kind: String in Ship.KINDS:
		ship.set_kind(kind)
		g._selection_changed()
		check(hud.panel.visible, "a %s has a panel" % kind)
	ship.set_kind("trade")
	var squads := []
	for k in 2:
		squads.append(g._make_squad(["hoplites", "archers"][k], Tile.to_plane(town), "player"))
		g._select_none()
		g.selected_squads.assign(squads)
		g._selection_changed()
		check(hud.panel.visible == (squads.size() == 1) and hud.battle.visible, "%d squads have the battle menu" % squads.size())
		check(not hud.bar.menu.visible, "the building menu steps aside for them")
	while squads.size() < 9:  # as many as anybody picks, in every window
		squads.append(g._make_squad(["hoplites", "archers", "warriors"][squads.size() % 3], Tile.to_plane(town), "player"))
	for n: int in [1, 2, 9]:
		for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1100, 900)]:
			for scale: float in [1.0, 1.3]:
				Settings.pick("ui_scale", scale)
				root.size = size
				Settings.apply(g)
				g.selected_squads.assign(squads.slice(0, n))
				g._selection_changed()
				await frames(4)
				var there := {"battle": hud.battle, "bar": hud.bar.row, "corner": hud.corner, "top": hud.top}
				if n == 1:
					there["panel"] = hud.panel
				for k: String in there:
					check(there[k].visible and _inside(hud, there[k]), "%d squads at %s, %s: the %s is on the screen: %s" % [n, size, scale, k, there[k].get_global_rect()])
					for o: String in there:
						check(k >= o or not there[k].get_global_rect().intersects(there[o].get_global_rect()), "%d squads at %s, %s: %s lies over %s" % [n, size, scale, k, o])
	Settings.pick("ui_scale", 1.0)
	root.size = Vector2i(1280, 720)
	Settings.apply(g)
	g.selected_squads.assign(squads.slice(0, 2))
	g._selection_changed()
	for id: String in hud.battle.order_buttons:
		if id not in ["charge", "back", "follow"]:
			hud.battle.order_buttons[id].pressed.emit()
			check(squads[0].order == id and squads[1].order == id and hud.battle.order_buttons[id].button_pressed, "the button gives the order: %s" % id)
	hud.battle.form_buttons["wall"].pressed.emit()
	check(squads[0].form == "wall" and squads[1].form == "line", "only men with shields make a wall")
	hud.battle.form_buttons["loose"].pressed.emit()
	check(squads[1].form == "loose" and hud.battle.form_buttons["loose"].button_pressed, "archers spread out")
	hud.battle.fire_button.pressed.emit()
	check(not squads[1].fire and hud.battle.fire_button.button_pressed, "archers hold their fire")
	# the right button: a click sends them, a drag draws their line
	g.rig.set_view(Tile.to_plane(town), 30.0)
	await frames(3)
	squads[0].order = "free"
	var spots := [Vector2(500, 300), Vector2(760, 300)]
	_right(spots[0], true)
	_move(spots[1])
	g._draw_line()  # the game itself stands still in this test
	check(g.marks.plan.size() == 2, "while the button is held the line shows: %d" % g.marks.plan.size())
	var drawn: Array = g.marks.plan.duplicate(true)
	_right(spots[1], false)
	check(g.marks.plan.is_empty(), "and is gone when it is let go")
	if drawn:
		check(squads.slice(0, 2).any(func(s: Squad) -> bool: return s.ordered and not is_nan(s.facing)), "they march to it")
	_right(Vector2(600, 360), true)
	_right(Vector2(600, 360), false)
	check(g.line_from == Vector2.INF and g.marks.plan.is_empty(), "a click is no line")
	g.give_order("hold")
	check(squads[0].order == "hold" and squads[0].path.is_empty(), "hold stops the march")
	hud.battle.order_buttons["follow"].pressed.emit()
	check(g.tool == "" and g.message != "" or g.tool == "follow", "following asks for a squad to follow")
	g.set_tool("")
	while squads.size() > 2:
		var gone: Squad = squads.pop_back()
		g.army._drop(gone)
	ship.troops = [squads[0]]
	g._select_none()
	g.fleet.selected_ship = ship
	g._selection_changed()
	check(hud.panel.find_children("*", "Button", true, false).any(func(b__: Button) -> bool: return b__.text == "Land 1 squad"), "soldiers aboard can be put ashore")
	ship.troops = []
	var raiders: Squad = g._make_squad("raiders", Tile.to_plane(town), "pirates")
	g._select_none()
	g.selected_squads.assign([raiders])
	g._selection_changed()
	check(hud.panel.visible, "Telchines have a panel")

	# a route over four harbours, full to the brim, for the trading screen
	ship.stops = [made["warehouse"], made["warehouse"], made["warehouse"], made["warehouse"]]
	ship.plans = [Ship.new_plan(), Ship.new_plan(), Ship.new_plan(), Ship.new_plan()]
	for k in g.GOODS.size():
		ship.set_aboard(k % 4, g.GOODS[k], 120)
		ship.set_ashore((k + 1) % 4, g.GOODS[k], Ship.ALL)

	# nothing over anything else, in windows of every size, with five tiers in the bar
	g.selected_squads.clear()
	g.selected = made["house"]
	made["house"]["tier"] = 3
	g._selection_changed()
	e.sandbox = true
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1100, 900), Vector2i(2560, 1440)]:
		for scale: float in [1.0, 1.3]:
			Settings.pick("ui_scale", scale)
			root.size = size
			Settings.apply(g)
			e.isle(0).have = {1: 188, 2: 244, 3: 115, 4: 120, 5: 110}
			e.isle(0).need = {1: 130, 2: 240, 3: 200}
			hud.update_stats()
			hud.bar.show_tier(3)
			await frames(4)
			var what := "%s at %s: " % [size, scale]
			var parts := {"top": hud.top, "corner": hud.corner, "bar": hud.bar.row, "menu": hud.bar.menu, "panel": hud.panel}
			for k: String in parts:
				check(parts[k].visible and _inside(hud, parts[k]), what + "the %s is on the screen: %s" % [k, parts[k].get_global_rect()])
				for o: String in parts:
					if k < o:
						check(not parts[k].get_global_rect().intersects(parts[o].get_global_rect()), what + "%s %s lies over %s %s" % [k, parts[k].get_global_rect(), o, parts[o].get_global_rect()])
			var block: Rect2 = hud.bar.stock.get_global_rect()
			check(absf(block.end.y - hud.bar.size.y) < 1.0, what + "the materials stand on the bottom edge: %s" % block)
			for k: int in [0, 2]:
				var wing: Rect2 = hud.bar.row.get_child(k).get_child(0).get_global_rect()
				check(wing.position.y > block.position.y + 4.0 and wing.end.y < block.end.y - 4.0, what + "they are taller than the wings: %s" % wing)
			hud.store_panel.toggle()
			await frames(3)
			for k: String in ["bar", "panel"]:
				check(not hud.store_panel.get_global_rect().intersects(parts[k].get_global_rect()), what + "the storage lies over the %s" % k)
			check(_inside(hud, hud.store_panel), what + "the storage is on the screen: %s" % hud.store_panel.get_global_rect())
			if size.x == 1920 and scale == 1.0:  # room beside the bar: down to the edge
				check(hud.map.get_global_rect().end.y > hud.play.size.y - 12.0, what + "the small map stands on the bottom edge: %s" % hud.map.get_global_rect())
				g._select_none()
				hud.store_panel.shut()
				hud.store_panel.toggle()
				await frames(3)
				check(hud.store_panel.get_global_rect().end.y > hud.play.size.y - 12.0 and not hud.store_panel.get_global_rect().intersects(parts["bar"].get_global_rect()), what + "and so does the storage: %s" % hud.store_panel.get_global_rect())
				g.selected = made["house"]
				g._selection_changed()
			hud.store_panel.shut()
			hud.production.toggle()
			await frames(3)
			check(_inside(hud, hud.production) and not hud.production.get_global_rect().intersects(hud.bar.row.get_global_rect()), what + "the production list has room: %s" % hud.production.get_global_rect())
			hud.trade.open(ship)  # takes the ledger's place
			for k in ship.stops.size():
				hud.trade.pick_stop(k)
				await frames(2)
				check(_inside(hud, hud.trade) and not hud.trade.get_global_rect().intersects(hud.bar.row.get_global_rect()) and not hud.trade.get_global_rect().intersects(hud.top.get_global_rect()), what + "the trading screen has room: %s" % hud.trade.get_global_rect())
				check(hud.trade.size.is_equal_approx(hud.trade.SIZE), what + "and nothing on it pushes it wider: %s" % hud.trade.size)
			hud.trade.toggle()
			await frames(2)
	# rows stay put when only the numbers change, and when the screen is opened again
	hud.production.toggle()
	await frames(2)
	check(not hud.production._cells.is_empty(), "the production screen has rows")
	var prod_good: String = hud.production._cells.keys()[0]
	var prod_row: Button = hud.production._cells[prod_good][0]
	e.isle(g.current_island()).stock[prod_good] = e.isle(g.current_island()).stock.get(prod_good, 0.0) + 3.0
	hud.production.refresh()
	check(hud.production._cells.get(prod_good, [null])[0] == prod_row, "production keeps its rows when only the numbers change")
	hud.production.toggle()
	hud.production.toggle()
	check(hud.production._cells.get(prod_good, [null])[0] == prod_row, "opening production again keeps the same rows")
	hud.production.toggle()
	await frames(2)
	check(not hud.store_panel.visible and not hud.store_panel.cells.is_empty(), "storage cells are ready before it opens")
	var ready_good: String = hud.store_panel.cells.keys()[0]
	var ready_cell: Button = hud.store_panel.cells[ready_good]["button"]
	hud.store_panel.toggle()
	await frames(2)
	check(hud.store_panel.cells.get(ready_good, {}).get("button") == ready_cell, "opening storage uses the cells built while it was closed")
	check(not hud.store_panel.cells.is_empty(), "storage has cells")
	var store_good: String = hud.store_panel.cells.keys()[0]
	var store_cell: Button = hud.store_panel.cells[store_good]["button"]
	e.isle(hud.store_panel.island()).stock[store_good] = e.isle(hud.store_panel.island()).stock.get(store_good, 0.0) + 2.0
	hud.store_panel.refresh()
	check(hud.store_panel.cells.get(store_good, {}).get("button") == store_cell, "storage keeps its rows when only the numbers change")
	hud.store_panel.shut()
	hud.store_panel.toggle()
	check(hud.store_panel.cells.get(store_good, {}).get("button") == store_cell, "opening storage again keeps the same rows")
	hud.store_panel.shut()
	Settings.pick("ui_scale", 1.0)
	root.size = Vector2i(1280, 720)
	Settings.apply(g)

	# the signs over the buildings: zooming out they shrink slower than the town, and never to nothing
	var near: float = g.signs.size_at(32.0, 40.0, 0.67, 16.0)
	for d: float in [60.0, 110.0, 250.0, 600.0]:
		var far: float = g.signs.size_at(d, 40.0, 0.67, 16.0)
		check(far >= 16.0 and far < near and far > near * 32.0 / d * 1.2, "signs at %d are %.1f wide" % [d, far])
	made["house"]["ready"] = true
	made["house"]["tier"] = 1
	g._update_workers()
	check(g.signs.marks.any(func(m: Array) -> bool: return m[0] == made["house"] and m[1] == "up"), "a house that can move up has its arrow")
	g.rig.set_view(Tile.center(made["house"]["tiles"]), 40.0)
	var at: Vector2 = g.rig.on_screen(made["house"]["node"].global_position)
	check(at.distance_to(hud.bar.size * 0.5) < 60.0, "what the camera looks at is in the middle of the screen: %s" % at)

	# other colours: a new Hud, with the same things open
	hud.bar.show_tier(2)
	hud.menu._tab = "Screen"
	hud.menu.open("settings")
	check(Settings.ROWS["panels"]["choices"].map(func(c: Array) -> String: return c[0]) == UiTheme.PALETTES.keys(), "every colour can be picked")
	var old_file := ConfigFile.new()  # a colour that is gone
	old_file.set_value("settings", "panels", "olive")
	old_file.save("user://old_colour.cfg")
	Settings.read("user://old_colour.cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://old_colour.cfg"))
	check(Settings.of("panels") == "parchment", "a colour that is gone becomes parchment")
	for name: String in ["charcoal", "terracotta", "parchment"]:
		var old: Hud = g.hud
		Settings.pick("panels", name)
		g.hud.menu._changed()
		check(g.hud != old and UiTheme.palette == name, "%s: the panels change at once" % name)
		await frames(3)
		check(not is_instance_valid(old), "the old ones are gone")
		check(g.hud.menu.visible and g.hud.menu.page == "settings" and not g.hud.play.visible and g.speed == 0.0, "the menu is still open on the settings")
		check(g.hud.bar.tier == 2 and g.hud.panel.visible and g.hud.bar.open, "so is everything else")
	g.hud.menu.close()
	check(g.hud.play.visible and g.speed == 1.0 and not g.rig.locked, "and the game goes on")

	print("tests: %d failure(s)" % failures)
	quit(failures)


func _sentence(text: String, what: String) -> void:
	check(text.length() >= 10 and text.length() <= 125 and text.ends_with(".") and text[0] == text[0].to_upper(), "%s has a short description: '%s'" % [what, text])


func _inside(_hud: Hud, c: Control) -> bool:
	return root.get_visible_rect().encloses(c.get_global_rect())
