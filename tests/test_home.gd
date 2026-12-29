extends SceneTree
## The home screen: its buttons, the steps of a new game, loading from there, and what the game makes of the choices.
## Run: python tests/run.py home

const Home := preload("res://scripts/home.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func key(h: Node, k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	h._unhandled_input(e)


func open() -> Node:
	var h: Node = load(Home.SCENE).instantiate()
	root.add_child(h)
	await process_frame
	return h


func _run() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py home")
		quit(1)
		return
	check(ProjectSettings.get_setting("application/run/main_scene") == Home.SCENE, "the game opens on the home screen")
	var h := await open()
	check(h.banner.visible and h.buttons.keys() == ["new", "multi", "settings", "quit"], "without saves there is nothing to continue or load: %s" % [h.buttons.keys()])

	# the pages, and Esc
	for tab: String in Settings.PAGES:
		h.buttons["settings"].pressed.emit()
		h.menu._body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == tab)[0].pressed.emit()
		check(h.menu.visible and h.menu.page == "settings" and h.menu._tab == tab and not h.banner.visible, "the settings show %s" % tab)
		if tab == "Controls":
			check(h.menu._body.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Building"), "the keys are listed there")
		key(h, KEY_ESCAPE)
		check(not h.menu.visible and h.banner.visible, "Esc goes back to the banner")
	h.show_page("settings")
	Settings.pick("panels", "charcoal")
	Settings.apply(h)
	await process_frame
	check(UiTheme.palette == "charcoal" and h.menu.visible and h.menu.page == "settings", "other colours, still on the settings")
	Settings.reset()
	Settings.apply(h)
	await process_frame
	h.menu.close()

	# the steps
	h.buttons["new"].pressed.emit()
	var s: PanelContainer = h.setup
	check(s.visible and s.step == 0 and not h.banner.visible, "New game opens on the first step")
	check(s._body.get_children().size() == 2, "nothing to start over: two kinds of islands")
	var been := [0]
	for k in 4:
		s.next_button.pressed.emit()
		been.append(s.step)
		check(s._body.get_child_count() > 0 and s._question.text != "", "step %d has something on it" % s.step)
	check(been == [0, 1, 2, 3, 4], "Next goes through all steps: %s" % [been])
	key(h, KEY_ESCAPE)
	check(s.step == 3 and s.visible, "Esc goes one step back")
	s.choice["which"] = "first"
	s.go_to(0)
	s.next()
	check(s.step == 3, "the first eight islands need no map and no land")
	s.go_to(1)
	check(s.step == 3 and s._marks[1].disabled, "those steps can't be picked either")
	s.back()
	check(s.step == 0, "nor on the way back")
	s.choice["which"] = "new"

	# the chart follows the choices
	s.go_to(1)
	var isles: int = s._chart.chart["isles"].size()
	s._pick("size", 2)
	await process_frame
	check(s._chart.chart["isles"].size() > isles, "a larger map has more islands on the chart: %d, %d" % [isles, s._chart.chart["isles"].size()])
	for shape in 6:
		for size in 3:
			var c: Dictionary = World.Archipelago.sketch(World.map_of({"seed": 5 + shape, "size": size, "island_size": size, "fertile": 1, "variety": 2 - size, "shape": shape}))
			var area := Rect2(Vector2.ZERO, c["size"])
			check(c["isles"].size() == [22, 31, 35][size] and c["isles"].all(func(i: Dictionary) -> bool: return area.has_point(i["at"])), "sketch of shape %d, size %d: %d islands" % [shape, size, c["isles"].size()])

	# the island to start on
	s.choice["which"] = "new"
	s.go_to(1)
	check(not s._chart.picking, "the sketch can't be clicked")
	for f in 20000:
		if s._chart.picking:
			break
		await process_frame
	check(s._chart.picking, "the true chart comes")
	var isle: Dictionary = s._chart.chart["isles"][2]
	var true_chart: Dictionary = s._chart.chart
	var fit: Array = s._chart._fit()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = fit[1] + isle["at"] * fit[0]
	s._chart._gui_input(click)
	await process_frame
	check(s.choice["home"] == 2 and s._chart.home == 2 and isle["name"] in s._under.text, "a click on the chart picks the island: %s" % s._under.text)
	check(s.picked()["home"] == 2, "and it is handed on")
	var no: int = s._chart.chart["isles"].find_custom(func(i: Dictionary) -> bool: return not i["start"])
	click.position = fit[1] + s._chart.chart["isles"][no]["at"] * fit[0]
	s._chart._gui_input(click)
	await process_frame
	check(s.choice["home"] == 2, "small islands and Jade isles can't be picked")
	var made := World.new()  # with the islands shaped for the chart
	made.load_types()
	var of: Dictionary = s.picked()["map"]
	var clock := Time.get_ticks_msec()
	made.make_map(of)
	print("made from the chart in %d ms" % (Time.get_ticks_msec() - clock))
	check(World.Archipelago._kept.is_empty(), "used once")
	for i in made.islands.size():
		check(made.islands[i]["name"] == true_chart["isles"][i]["name"] and made.islands[i]["center"].distance_to(true_chart["isles"][i]["at"]) < 3.0, "%s lies where the chart says" % made.islands[i]["name"])
	var again := World.new()
	again.load_types()
	again.make_map(of)
	check(again.shape_code() == made.shape_code() and again.island == made.island and again.terrain == made.terrain, "the same islands as made at once")
	s._pick("seed", 77)
	await process_frame
	check(s.choice["home"] == 0, "other islands: back to Thera")

	# what is picked reaches the game
	s.choice.merge({"which": "first", "sandbox": false, "purse": 2, "telchines": 3, "home": 1}, true)
	s.go_to(4)
	s.next_button.pressed.emit()
	for f in 5:
		await process_frame
	check(World.next == {"map": {}, "sandbox": false, "gold": 10000, "telchines": 3, "home": 1}, "Start hands on the choices: %s" % [World.next])
	h.queue_free()
	await process_frame
	var g: Node = load(Home.GAME).instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)
	check(g.economy.gold == 10000.0 and g.economy.telchines == 3 and not g.economy.sandbox and World.next.is_empty(), "the game starts with them: %s gold" % g.economy.gold)
	check(g.world.home == 1 and g.world.is_mine(1) and g.world.owner(0) == "" and g.economy.isle(1).stock.get("wood", 0.0) > 0.0, "on Naxos, with the wood there")
	check("grain" in g.world.islands[1]["fertility"] and "marble" in g.world.islands[1]["fertility"], "which grows what Thera does and its own")
	check(Vector2(g.rig.position.x, g.rig.position.z).distance_to(g.world.harbours[1]) < 30.0, "seen first")
	g.economy.reached = 3
	for t in 20:
		g.telchines.tick(10.0)
	check(g.telchines.lair().is_empty() and g.fleet.ships.is_empty() and not g.telchines.alive(), "no lair on these islands, so no ships of the Telchines")
	check(g.save_game(SaveGame.fresh_path()) == "", "saved")
	var d := SaveGame.read(SaveGame.newest())
	check(int(d["telchines"]) == 3, "the save knows how strong they are")
	check(int(d["home"]) == 1 and SaveGame.fits(d, g.world) and SaveGame.way_to(SaveGame.newest())["home"] == 1, "and where it began")
	var w2 := World.new()
	w2.load_types()
	SaveGame.restore(d, w2, Economy.new(w2))
	check(w2.home == 1 and w2.is_mine(1) and w2.owner(0) == "" and w2.mine_spots.size() == g.world.mine_spots.size(), "loaded, it is the same")
	g.queue_free()
	await process_frame

	# with a save there is more on the banner
	h = await open()
	check(h.buttons.keys() == ["continue", "new", "load", "multi", "settings", "quit"], "with a save: %s" % [h.buttons.keys()])
	h.buttons["load"].pressed.emit()
	check(h.menu.page == "load" and h.menu._body.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Load"), "the list of saves")
	h.menu.close()
	h.buttons["continue"].pressed.emit()
	for f in 5:
		await process_frame
	check(World.next.get("load") == SaveGame.newest() and World.next["map"] == {} and World.next["coast"] == 2, "Continue takes the newest one on its map: %s" % [World.next])
	World.next = {}
	h.queue_free()
	await process_frame

	# a save that is no good
	var bad := SaveGame.newest()
	var f := FileAccess.open(bad, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	check(Home.newest().is_empty(), "a broken save is not offered to go on with")
	check(SaveGame.way_to(bad).is_empty(), "nor taken")
	h = await open()
	h.load_game(bad)
	check(h.menu.visible and World.next.is_empty(), "loading it says so")
	h.queue_free()
	await process_frame
	print("home: %d failure(s)" % failures)
	quit(1 if failures else 0)
