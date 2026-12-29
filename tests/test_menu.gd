extends SceneTree
## The game menu in the running game: Esc, the pause, the saves, starting over and the settings; and how fine the
## picture gets when zooming out. Leaves the player's own settings and saves as they were.
## Run: godot --headless --path . --script res://tests/test_menu.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func press(g: Node, key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = true
	g._unhandled_input(e)


## The saves made in the menu. Not the quick save and the autosave: another test may be busy with those.
func saves() -> Array:
	return SaveGame.all().filter(func(p: String) -> bool: return p.begins_with(SaveGame.DIR))


## One step of the mouse wheel over a spot on the screen.
func wheel(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	e.position = at
	root.push_input(e, true)


## The buttons on the open page, by their text.
func buttons(m: GameMenu, text: String) -> Array:
	return m._body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text)


func _run() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py menu")
		quit(1)
		return
	var dark := ConfigFile.new()  # a game that starts in a dark colour
	dark.set_value("settings", "panels", "charcoal")
	dark.save(Settings.PATH)
	var before := saves()
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)  # the mouse must not move the hover tile under the test
	for l: Label in [g.hud.menu._title, g.hud.production._title, g.hud.island_title, g.hud.gold_label]:
		check(l.get_theme_color("font_color").get_luminance() > 0.5, "light text on dark panels from the start")
	DirAccess.remove_absolute(Settings.PATH)
	Settings.reset()
	Settings.apply(g)
	await process_frame
	var m: GameMenu = g.hud.menu
	var w: World = g.world
	var e: Economy = g.economy

	# Esc puts away one thing at a time, then opens the menu
	check(g.hud.bar.settle.visible, "the game starts on the settling screen")
	press(g, KEY_ESCAPE)
	check(not g.hud.bar.settle.visible and g.hud.bar.menu.visible, "Esc goes on to the building menu")
	g.set_speed(2.0)
	g.set_tool("house")
	press(g, KEY_ESCAPE)
	check(g.tool == "" and not m.visible, "Esc puts the tool away first")
	check(g.hud.bar.menu.visible, "the building menu is back")
	press(g, KEY_ESCAPE)
	check(not g.hud.bar.menu.visible and not m.visible, "then it closes the building menu")
	press(g, KEY_ESCAPE)
	check(m.visible and g.speed == 0.0 and g.rig.locked and not g.hud.play.visible, "then it opens the game menu: the game waits, the HUD is away")
	press(g, KEY_X)
	check(g.tool == "", "keys do nothing behind the menu")
	press(g, KEY_ESCAPE)
	check(not m.visible and g.speed == 2.0 and not g.rig.locked and g.hud.play.visible, "Esc closes it and the game goes on at its speed")
	g.set_tool("house")
	m.open()
	check(g.tool == "", "opened by its button, it puts the tool away")

	# every page
	for id: String in GameMenu.ENTRIES.keys().filter(func(k: String) -> bool: return k != "new") + ["home", "quit", ""]:
		m.show_page(id)
		check(m._body.get_child_count() > 0 and m._title.text != "", "page '%s' has something on it" % id)
		check(m._buttons.keys().filter(func(k: String) -> bool: return m._buttons[k].button_pressed) == ([id] if id else []), "page '%s' is marked in the list" % id)

	# the wheel zooms the world beside the settings, and nowhere else behind the menu
	await process_frame
	var mid := root.get_visible_rect().get_center()
	for at: Array in [["save", mid, false], ["save", Vector2(20, mid.y), false], ["settings", mid, false], ["settings", Vector2(20, mid.y), true]]:
		m.show_page(at[0])
		await process_frame
		var goal: float = g.rig._dist_goal
		wheel(at[1])
		check((g.rig._dist_goal != goal) == at[2], "wheel on '%s' at %s" % [at[0], at[1]])

	# the panels can be made bigger, but never so big that they outgrow the window
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1100, 900)]:
		for scale: Array in Settings.ROWS["ui_scale"]["choices"]:
			g.rig.ui_scale = scale[0]
			var room: Vector2 = Vector2(size) / (g.rig.hud_factor(size) * minf(size.x / 1280.0, size.y / 720.0))
			check(room.x > CameraRig.HUD_ROOM.x - 1.0 and room.y > CameraRig.HUD_ROOM.y - 1.0, "%s panels leave %s in a window of %s" % [scale[1], room, size])
	g.rig.ui_scale = 1.0
	m.show_page("")

	# saves
	e.gold = 1234.0
	var spot := _free(w, "house")
	var b := w.place("house", spot, 0)
	g._add_view(b)
	b["residents"] = 3.0
	g.played = 4000.0
	check(g.unsaved() == INF and g.at_stake(), "a town nobody saved is worth asking about")
	m.show_page("save")
	check(m._body.get_child_count() > 0, "the save page opens")
	buttons(m, "Save as a new one")[0].pressed.emit()
	var mine := saves().filter(func(p: String) -> bool: return p not in before)
	check(mine.size() == 1, "one more save: %s" % [mine])
	check(g.unsaved() < 5.0 and not g.at_stake(), "saved just now")
	var h := SaveGame.head(mine[0])
	check(h["ok"] and int(h["gold"]) == 1234 and int(h["people"]) == 3 and h["title"] == w.islands[b["island"]]["name"] and int(h["played"]) == 4000, "the list knows what is in it: %s" % [h])
	var two := SaveGame.fresh_path()
	check(two != mine[0], "the next one gets its own name")

	# a save from before saves had a head: one line
	var f := FileAccess.open(two, FileAccess.WRITE)
	f.store_string(JSON.stringify(SaveGame.pack(w, e, g.fleet.ships, g.army)))
	f.close()
	h = SaveGame.head(two)
	check(h["ok"] and int(h["gold"]) == 1234 and int(h["people"]) == 3, "an older save is listed too: %s" % [h])
	check(not SaveGame.read(two).is_empty(), "and can be read")

	# starting over, twice: what happens in one game must not leak into the next
	var fresh_gold: float = g._fresh["gold"]
	for round in 2:
		g._add_view(w.place("house", _free(w, "house"), 0))
		g._saved_at = -1
		m.open("new")
		check(m._steps.visible and not m._panel.visible and m._steps.step == 0, "New game shows its steps instead of the menu")
		m._steps.choice.merge({"which": "now", "sandbox": round == 1, "purse": 1, "telchines": -1 if round else 3}, true)
		m._steps.go_to(4)
		var start: Button = m._steps.next_button
		start.pressed.emit()
		await process_frame
		check(m.visible and start.text == "Give up this game?", "the first click only asks")
		start.pressed.emit()
		await process_frame
		await process_frame
		check(not m.visible and g.speed == 2.0, "the second one starts")
		check(w.buildings.size() == g._fresh["buildings"].size() and is_equal_approx(e.gold, fresh_gold) and g.played == 0.0, "a new game begins with nothing built")
		check(e.sandbox == (round == 1) and e.telchines == (0 if round else 3), "sandbox only where asked for, and there no Telchines unless they are")
		var isle := w.islands.find(w.islands[0])
		check(e.isle(isle).stock.get("wood", 0.0) == g._fresh["isles"].get(str(isle), {}).get("wood", 0.0), "with the first stock of wood")
		e.isle(isle).stock["wood"] = 999.0
	check(g.unsaved() == INF and not g.at_stake(), "nothing built, nothing to lose")

	# and back to the saved one
	m.open("load")
	for load_: Button in buttons(m, "Load"):
		check(Hud.HoverCard.words(load_).contains("Goes on from here"), "a save can be loaded")
	m._load_from(mine[0])
	check(not m.visible and int(e.gold) == 1234 and w.occupant.has(spot) and int(g.played) == 4000, "the town is back")
	m._load_from(two)
	check(int(e.gold) == 1234 and w.occupant.has(spot), "from the older save too")
	DirAccess.remove_absolute(mine[0])
	DirAccess.remove_absolute(two)

	# settings
	Settings.read()
	check(Settings.quality() == "Best" and Settings.of("far_detail") == 2, "at first everything is at its best")
	Settings.pick_quality("Fast")
	Settings.apply(g)
	check(g.rig.far_detail == 0 and Settings.quality() == "Fast", "one click for the fast picture")
	Settings.pick("shadow_map", 0)
	Settings.apply(g)
	check(not g.sun.shadow_enabled and Settings.quality() == "", "a mix of one's own")
	Settings.write("user://test_settings.cfg")
	Settings.reset()
	check(Settings.of("shadow_map") == 4096, "reset")
	Settings.read("user://test_settings.cfg")
	check(Settings.of("shadow_map") == 0 and Settings.of("plants") == 4, "kept between starts")
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "shadow_map", 77)
	cfg.set_value("settings", "fps_limit", "lots")
	cfg.save("user://test_settings.cfg")
	Settings.read("user://test_settings.cfg")
	check(Settings.of("shadow_map") == 4096 and Settings.of("fps_limit") == 0, "what is no choice is ignored")
	for old: Array in [[0, 0], [2048, 2048], [8192, 4096]]:  # what older games saved: an own choice stays, the first one of then becomes that of now
		cfg = ConfigFile.new()
		cfg.set_value("settings", "shadows", old[0])
		cfg.save("user://test_settings.cfg")
		Settings.read("user://test_settings.cfg")
		check(Settings.of("shadow_map") == old[1], "shadows of an older game: %d" % old[0])
	DirAccess.remove_absolute("user://test_settings.cfg")
	for key: String in Settings.ROWS:
		var r: Dictionary = Settings.ROWS[key]
		check(r["page"] in Settings.PAGES and r["choices"].any(func(c: Array) -> bool: return typeof(c[0]) == typeof(r["first"]) and c[0] == r["first"]), "%s starts on one of its choices" % key)
	Settings.reset()
	Settings.apply(g)

	# zooming out: the same pixels up close, finer further out, never coarser than before
	var rig: CameraRig = g.rig
	check(rig.rows == -2, "pixels grow a little when zooming in, as they start")
	rig._window = Vector2(1920, 1080)
	var little := rig.pixel_at(9.0)
	rig.rows = -1
	check(little > rig.pixel_at(40.0) and little <= rig.pixel_at(9.0) * 0.6, "about half as much as Coarse (%d, %d)" % [little, rig.pixel_at(9.0)])
	for win: Vector2 in [Vector2(1280, 720), Vector2(1920, 1080)]:  # their size in the world stays about the same nearer than 32
		rig._window = win
		var w32 := 32.0 * rig.pixel_at(32.0)
		for d in [9.0, 12.0, 16.0, 20.0, 25.0]:
			check(absf(d * rig.pixel_at(d) - w32) <= w32 * 0.2, "%s at %d: pixels %d, as big in the world as at 32" % [win, d, rig.pixel_at(d)])
	var sea_mat: ShaderMaterial
	for c in g.get_children():
		if c is MeshInstance3D and c.material_override is ShaderMaterial:
			var sea_m: ShaderMaterial = c.material_override
			if sea_m.shader and sea_m.shader.resource_path.ends_with("sea.gdshader"):
				sea_mat = sea_m
	rig.rows = -1
	rig._window = Vector2(1920, 1080)
	rig.set_view(Vector2(rig.position.x, rig.position.z), 40.0)
	check(sea_mat != null and is_equal_approx(float(sea_mat.get_shader_parameter("pixel_grow")), rig.pixel_grow()), "the sea knows the starting pixel size")
	rig.set_view(Vector2(rig.position.x, rig.position.z), 9.0)
	check(sea_mat != null and rig.pixel_grow() > 2.5 and is_equal_approx(float(sea_mat.get_shader_parameter("pixel_grow")), rig.pixel_grow()), "fully zoomed in, the sea is told the pixels have grown")
	rig.set_view(Vector2(rig.position.x, rig.position.z), 40.0)
	rig.rows = 340.0
	for win: Array in [[Vector2(1280, 720), 2, 1], [Vector2(1920, 1080), 3, 1], [Vector2(2560, 1440), 4, 1], [Vector2(3840, 2160), 6, 2]]:
		rig._window = win[0]
		var last := 99
		for d in [9.0, 32.0, 40.0, 42.0, 50.0, 64.0, 90.0, 160.0, 620.0]:
			var px := rig.pixel_at(d)
			check(px <= last and (d > 42.0 or px == win[1]), "%s at %d: %d" % [win[0], d, px])
			last = px
		check(last == win[2], "%s is sharp at the far end: %d" % [win[0], last])
		rig.far_detail = 1
		check(rig.pixel_at(620.0) == maxi(win[2], ceili(win[1] / 2.0)), "%s, finer" % [win[0]])
		rig.far_detail = 0
		check(rig.pixel_at(620.0) == win[1], "%s, pixelated" % [win[0]])
		rig.far_detail = 2
	for d in [40.0, 50.0, 90.0]:
		rig._window = Vector2(1920, 1080)
		rig.set_view(Vector2(100, 100), d)
		check(is_equal_approx(rig.cam.size / rig.view.size.y * rig._window.y / rig.pixel, d * CameraRig.SIZE_PER_DIST), "the window shows the same stretch of land whatever the pixels: %d" % d)

	# closing the window asks first when there is something to lose
	g._add_view(w.place("house", _free(w, "house"), 0))
	g._saved_at = -1
	g.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(m.visible and m.page == "quit", "closing the window opens the quit page")
	m.close()

	check(saves() == before, "the player's own saves are as they were")
	print("tests: %d failure(s)" % failures)
	quit(failures)


func _free(w: World, id: String) -> Vector2i:
	var c := Tile.from_plane(w.islands[0]["center"])
	for r in 40:
		for h in Tile.within(c, r):
			if w.check(id, h, 0).is_empty():
				return h
	return Vector2i.MAX
