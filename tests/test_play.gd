extends SceneTree
## Playing in the running game: dragging with a tool and letting go of it, the ledger, islands looked at while paused,
## a trade ship's whole round, and saves: with ships and soldiers under way, damaged ones, and what a load puts back.
## Run: python tests/run.py play

const FULL := 40.0  # wood that waits for the trade ship
var failures := 0
var g: Node
var w: World
var e: Economy
var hud: Hud
var debug: RefCounted  # debug_views.gd


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func press(key: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.pressed = true
	g._unhandled_input(ev)


## Moves the mouse over a tile, as the game sees it a frame later.
func point(h: Vector2i) -> void:
	var p := Tile.to_plane(h)
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_screen_transform() * g.rig.on_screen(Vector3(p.x, maxf(0.0, TerrainChunk.height_at(w, p)), p.y))
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	g._process(0.0)
	check(g.hover == h, "the mouse is over %s: %s" % [h, g.hover])


func button(pressed: bool, which := MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = which
	ev.pressed = pressed
	ev.position = root.get_mouse_position()
	g._unhandled_input(ev)


## n tiles in a row on open, even ground round the middle of the picture, for a building of the size given.
func row(id: String, n: int, step: int) -> Array[Vector2i]:
	for h: Vector2i in Tile.within(Tile.from_plane(w.islands[0]["center"]), 25):
		var out: Array[Vector2i] = []
		for k in n:
			var at := h + Vector2i(k * step, 0)
			if w.check(id, at, 0).is_empty() and w.level.get(at, 0) == w.level.get(h, 0):
				out.append(at)
		if out.size() == n:
			return out
	return []


func labels(under: Node) -> Array:
	return under.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _run() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py play")
		quit(1)
		return
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)  # the test says when a frame passes
	g.rig.set_process(false)
	w = g.world
	e = g.economy
	hud = g.hud
	debug = load("res://scripts/debug_views.gd").new(g)  # puts buildings somewhere
	hud.bar.toggle_menu()  # past the settling screen
	e.sandbox = true
	_dragging()
	_preview()
	_grove()
	_ledger()
	_paused()
	_smoke()
	await _panels()
	await _ships()
	_clocks()
	_damaged()
	print("tests: %d failure(s)" % failures)
	quit(failures)


# --- the mouse -------------------------------------------------------------------

func _dragging() -> void:
	var at := row("house", 4, 2)
	check(at.size() == 4, "room for a row of houses")
	g.rig.set_view(Tile.to_plane(at[1]), 40.0, TerrainChunk.height_at(w, Tile.to_plane(at[1])))
	for h in at:
		g._add_view(w.place("house", h, 0))
	g._process(0.0)
	var free := at[0] - Vector2i(1, 0)
	var standing := func() -> int: return at.filter(func(h: Vector2i) -> bool: return w.occupant.has(h)).size()

	# a drag that is broken off leaves nothing behind for the next time the tool is taken
	for way: String in ["right click", "Esc", "another tool"]:
		g.set_tool("demolish")
		point(free)
		button(true)
		check(g.painting, "holding the button pulls down whatever comes under the mouse")
		match way:
			"right click": button(true, MOUSE_BUTTON_RIGHT)
			"Esc": press(KEY_ESCAPE)
			"another tool": g.set_tool("move")
		check(not g.painting, "%s ends the drag" % way)
		g.set_tool("demolish")
		point(at[0])
		check(standing.call() == 4, "%s: nothing goes without a click" % way)
		button(false)
		g.set_tool("")

	# the box round soldiers and ships goes with a tool too
	button(true)
	check(g.drag_from != Vector2.INF, "a box is begun")
	hud.show_drag(Rect2(0, 0, 90, 90))
	g.set_tool("house")
	check(g.drag_from == Vector2.INF and not hud.drag_box.visible, "a tool taken puts the box away")
	button(false)
	g.set_tool("")

	# dragging still does what it should
	g.set_tool("upgrade")
	point(at[2])
	button(true)
	point(at[3])
	button(false)
	check(w.occupant[at[2]]["tier"] == 2 and w.occupant[at[3]]["tier"] == 2, "dragging across houses moves them up")
	g.set_tool("demolish")
	point(at[0])
	button(true)
	point(at[1])
	button(false)
	point(at[2])
	check(standing.call() == 2 and w.occupant.has(at[2]), "dragging pulls down two houses, and no more after letting go")
	g.set_tool("")

	# fields: laid by dragging; a moved one stays put and the mouse doesn't pick up the next
	var farm: Dictionary = debug._place_near("farm", at[1] + Vector2i(0, 5))
	var field := row("wheatfield", 6, 1)
	check(not farm.is_empty() and field.size() == 6, "a farm with room for fields")
	g.rig.set_view(Tile.to_plane(field[2]), 40.0, TerrainChunk.height_at(w, Tile.to_plane(field[2])))
	g.set_tool("wheatfield")
	point(field[0])
	button(true)
	point(field[1])
	point(field[2])
	button(false)
	point(field[3])
	var laid := range(6).filter(func(k: int) -> bool: return w.occupant.has(field[k]))
	check(laid == [0, 1, 2], "three fields laid by dragging: %s %s" % [laid, g.message])
	g.set_tool("move")
	point(field[0])
	button(true)
	button(false)
	check(not g.moving.is_empty(), "a field is picked up")
	point(field[4])
	button(true)
	check(g.tool == "move" and w.occupant.has(field[4]) and not w.occupant.has(field[0]), "and put down elsewhere")
	point(field[1])
	check(g.moving.is_empty() and w.occupant.has(field[1]), "with the button still down the next one stays where it is")
	button(false)
	g.set_tool("")


# --- the marks on the ground -----------------------------------------------------

func _preview() -> void:
	# the short way out for a harbour in hand never misses a place there is
	var bay := Tile.from_plane(w.harbours[0])
	var mid := Tile.from_plane(w.islands[0]["center"])
	var skipped := 0
	g.rot = 0
	for k in 60:
		var h: Vector2i = Vector2i(Vector2(bay).lerp(Vector2(mid), k / 30.0 - 0.5))
		if w.terrain.has(h) and not g.preview._by_the_sea(h):
			skipped += 1
			check(w.snap_quay("warehouse", h, false).is_empty() and g.preview._harbour_rot(h) < 0, "no harbour could go near %s" % h)
	check(skipped > 5, "far inland and out at sea nothing is tried: %d" % skipped)

	# the ground of the farms is drawn once, not for every tile the mouse moves
	var farm: Dictionary = w.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "farm")[0]
	g.set_tool("wheatfield")
	g.hover = w.hub(farm) + Vector2i(4, 0)
	g._refresh_preview()
	var drawn: Array = g.preview._reach_for
	check(drawn.size() == 2 and g.preview.reach.mesh.get_surface_count() == 1, "the farm's ground is shaded: %s" % [drawn])
	g.hover += Vector2i(1, 0)
	g._refresh_preview()
	check(is_same(g.preview._reach_for, drawn), "it stays as it is while the mouse moves")
	debug._place_near("farm", w.hub(farm))
	g._refresh_preview()
	check(g.preview._reach_for.size() == 3, "another farm is shaded too")
	g.set_tool("")
	check(g.preview.reach.mesh.get_surface_count() == 0, "and it goes with the tool")


## A grove over the edge of two blocks keeps one gate when olive farms come and go: it moves to the side of the farm,
## and the block it leaves is drawn anew too, though nothing was built there.
func _grove() -> void:
	var at := Vector2i.MAX
	for h: Vector2i in w.island:
		if posmod(h.x, TerrainChunk.SPAN) == 30 and w.check("olivegrove", h + Vector2i(-6, 0), 0).is_empty() and w.check("olivegrove", h + Vector2i(8, 0), 0).is_empty() \
				and range(-7, 12).all(func(x: int) -> bool: return range(-1, 5).all(func(y: int) -> bool: return w.terrain.get(h + Vector2i(x, y)) == World.T.GRASS and not w.occupant.has(h + Vector2i(x, y)))):
			at = h
			break
	check(at != Vector2i.MAX, "there is room for a grove over the edge of two blocks")
	if at == Vector2i.MAX:
		return
	var grove: Array[Vector2i] = []
	for x in 5:
		for y in 3:
			grove.append(at + Vector2i(x, y))
			w.add("olivepatch", [at + Vector2i(x, y)] as Array[Vector2i])
	var seen := {}  # block -> true, once the gate stood in it
	var one_gate := func(what: String) -> void:
		g._process(0.0)
		while not g._dirty_chunks.is_empty():
			g._process(0.0)
		var gates := []
		for key: Vector2i in [g._chunk_key(at), g._chunk_key(at + Vector2i(4, 0))]:
			var things: Dictionary = g.chunks[key]._things
			if not things.has("plant:gate"):
				continue
			var them: MultiMesh = things["plant:gate"][0].multimesh
			for k in them.instance_count:
				var p := Vector2(them.buffer[k * Wild.FLOATS + 3], them.buffer[k * Wild.FLOATS + 11])
				if grove.any(func(h: Vector2i) -> bool: return Tile.to_plane(h).distance_to(p) < 1.6):
					gates.append(p)
					seen[key] = true
		check(gates.size() == 1, "the grove has one gate after %s: %s" % [what, gates])
	one_gate.call("planting it")
	var right := w.place("olivegrove", at + Vector2i(8, 0), 0)
	one_gate.call("building a farm on its right")
	w.remove_at(right["tiles"][0])
	var left := w.place("olivegrove", at + Vector2i(-6, 0), 0)
	one_gate.call("building one on its left instead")
	w.place("olivegrove", at + Vector2i(8, 0), 0)
	w.remove_at(left["tiles"][0])
	one_gate.call("moving it back")
	check(seen.size() == 2, "the gate stood in both blocks: %s" % [seen.keys()])
	for h: Vector2i in grove + [right["tiles"][0]]:
		w.remove_at(h)


# --- the ledger ------------------------------------------------------------------

func _ledger() -> void:
	var led: ProductionScreen = hud.production
	press(KEY_P)
	check(led.visible and not hud.bar.menu.visible, "P opens the ledger, the building menu makes room")
	press(KEY_ESCAPE)
	check(not led.visible and hud.bar.menu.visible and not hud.bar._doors["production"].button_pressed, "Esc closes it like P: the menu is back, the button is off")

	# headings and order, on the empty second island
	g.rig.set_view(w.islands[1]["center"], 40.0)
	check(g.current_island() == 1, "looking at the second island")
	var s: Economy.Isle = e.isle(1)
	s.stock.clear()
	s.stock.merge({"fish": 9.0, "clay": 9.0, "pottery": 9.0, "charcoal": 9.0})
	for good: String in e.tiers[1]["needs"]:  # so that the house brings no new row, only another heading
		if not e.tiers[1]["needs"][good].get("service", false):
			s.stock[good] = 9.0
	led.toggle()
	check(heading(led, "fish") == StoragePanel.GROUPS[2], "fish nobody eats stands with the workshop goods: %s" % heading(led, "fish"))
	var home := place(1, "house")
	led.refresh()
	check(heading(led, "fish") == StoragePanel.GROUPS[0], "once people eat it, with their needs: %s" % heading(led, "fish"))
	check(heading(led, "clay") == StoragePanel.GROUPS[2], "the others stay")
	var potter := place(1, "potter")
	var uses: String = w.types["potter"]["produce"]["in"].keys()[-1]
	s.stock[uses] = 9.0
	s.stock["bread"] = 9.0
	led.refresh()  # the potter's goods are listed now
	led.toggle()
	led.toggle()
	check(not home.is_empty() and not potter.is_empty() and ProductionScreen.ledger(e, w, 1)[uses]["short"], "the potter uses up %s" % uses)
	check(order(led, 2)[0] == uses, "what runs short stands on top when the ledger opens: %s" % [order(led, 2)])
	w.remove_at(potter["tiles"][0])["node"].queue_free()
	var before := order(led, 2)
	var row_: Button = led._cells[uses][0]
	led.refresh()
	check(order(led, 2) == before and led._cells[uses][0] == row_, "no row jumps while it is open")
	led.toggle()
	led.toggle()
	var after := order(led, 2)
	var sorted := after.duplicate()
	sorted.sort()
	check(after == sorted, "nothing short any more: by name when it opens again: %s" % [after])

	# from tier V straight to the Jade isles, before the bar has followed
	led.pick(5)
	check(led.picked == 5, "tier V is open")
	var east := w.islands.find(w.islands.filter(func(i: Dictionary) -> bool: return i["region"] == "east")[0])
	g.rig.set_view(w.islands[east]["center"], 40.0)
	led.refresh()
	var tiers := e.tiers.keys().filter(func(t: int) -> bool: return t > 10).size()
	check(led._tab_of.keys().filter(func(t: int) -> bool: return t > 0).size() == tiers, "the tabs are those of the east: %s" % [led._tab_of.keys()])
	check(led.picked in led._tab_of, "and one of them is open: %d" % led.picked)
	led.pick(ProductionScreen.ALL)
	led.toggle()
	g.rig.set_view(w.islands[0]["center"], 40.0)

	_pins()

	# the storage shows the ledger's numbers
	hud.store_panel.toggle()
	var nets: Dictionary = ProductionScreen.ledger(e, w, 0)
	for good: String in hud.store_panel.cells:
		var net: float = nets.get(good, {}).get("net", 0.0)
		var said: String = hud.store_panel.cells[good]["net"].text
		check(said == "full" or said == (UiTheme.signed(net) if absf(net) >= 0.05 else ""), "%s: the storage says %s, the ledger %.2f" % [good, said, net])
	hud.store_panel.shut()


## Goods pinned in the ledger stay in view at the top left.
func _pins() -> void:
	var led: ProductionScreen = hud.production
	var pins: Control = hud.pins
	w.claim_island(1)
	check(not pins.visible, "no pins at first")
	led.toggle()
	led._cells["fish"][2].pressed.emit()
	check(w.pins == [[0, "fish"]] and pins.visible and pins.rows.size() == 1, "a click on the pin watches the good: %s" % [w.pins])
	check(is_equal_approx(led._cells["fish"][2].modulate.a, 1.0) and led._cells["olives"][2].modulate.a < 0.5, "its pin is in, the others are pale")
	g.rig.set_view(w.islands[1]["center"], 40.0)
	led.refresh(true)
	check(led._cells["fish"][2].modulate.a < 0.5, "on the next island it isn't pinned")
	led._cells["fish"][2].pressed.emit()
	led.toggle()
	hud.update_stats()
	check(pins.rows.size() == 2 and pins.rows[0][1].text == w.islands[0]["name"] and pins.rows[1][1].text == w.islands[1]["name"], "both show, wherever one looks")
	for k in 2:
		g.supply.look(k)
	pins.refresh()
	for k in 2:
		var net: float = ProductionScreen.ledger(e, w, k)["fish"]["net"]
		check(pins.rows[k][2].text == (UiTheme.signed(net, 2) if absf(net) > 0.005 else "0"), "the ledger's number: %s, %.2f" % [pins.rows[k][2].text, net])
	check(hud.card.words(pins.rows[0][0]).contains("on " + w.islands[0]["name"]), "the card is about its own island: %s" % hud.card.words(pins.rows[0][0]))
	pins.rows[0][0].pressed.emit()
	check(g.current_island() == 0 and led.visible, "a click goes there and opens the ledger")
	led.toggle()
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack(w, e, [])))
	check(d["pins"].size() == 2, "they are in the save")
	for good: String in ["olives", "wood", "poros", "tools", "clay", "flax", "bread", "wine"]:
		pins.toggle(0, good)
	check(w.pins.size() == pins.MOST, "no more than %d: %d" % [pins.MOST, w.pins.size()])
	w.claim_island(1, "")
	pins.refresh()
	check(w.pins.all(func(p: Array) -> bool: return p[0] == 0), "an island lost takes its pins along")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	pins.rows[0][0].gui_input.emit(click)
	await process_frame
	check(not pins.has(0, "fish"), "a right click takes one out")
	w.pins.clear()
	pins.refresh()
	check(not pins.visible, "and without any it is gone")


## A building on the first free spot of an island.
func place(i: int, id: String) -> Dictionary:
	for h: Vector2i in Tile.within(Tile.from_plane(w.islands[i]["center"]), 25):
		if w.island.get(h, -1) == i and w.check(id, h, 0).is_empty():
			var b := w.place(id, h, 0)
			g._add_view(b)
			return b
	return {}


## The heading a good's row stands under.
func heading(led: ProductionScreen, good: String) -> String:
	var last := ""
	for c in led._rows.get_children():
		if c is Label:
			last = c.text
		elif led._cells.has(good) and c == led._cells[good][0]:
			return last
	return ""


## The goods under a heading, from top to bottom.
func order(led: ProductionScreen, group: int) -> Array:
	var goods := led._cells.keys().filter(func(good: String) -> bool: return heading(led, good) == StoragePanel.GROUPS[group])
	goods.sort_custom(func(a: String, b: String) -> bool: return led._cells[a][0].get_index() < led._cells[b][0].get_index())
	return goods


# --- paused ----------------------------------------------------------------------

func _paused() -> void:
	g._process(0.0)
	hud.store_panel.toggle()
	g.set_speed(0.0)
	g._process(0.1)
	check(hud.island_title.text == w.islands[0]["name"], "on the first island: %s" % hud.island_title.text)
	g.rig.set_view(w.islands[2]["center"], 40.0)
	g._process(0.1)
	check(hud.island_title.text == w.islands[2]["name"], "paused, the top bar follows the camera: %s" % hud.island_title.text)
	check(hud.store_panel._room.text.begins_with(w.islands[2]["name"]), "so does the open storage: %s" % hud.store_panel._room.text)
	var post: Dictionary = World.OUTPOSTS[0]
	g.rig.set_view(post["center"], 40.0)
	g._process(0.1)
	check(hud.island_title.text == post["name"], "and an outpost: %s" % hud.island_title.text)
	hud.island_title.text = "?"
	g._process(0.1)
	check(hud.island_title.text == "?", "nothing is worked out anew while the camera rests")
	hud.store_panel.shut()
	var east := w.islands.find(w.islands.filter(func(i: Dictionary) -> bool: return i["region"] == "east")[0])
	g.rig.set_view(w.islands[east]["center"], 40.0)
	g._process(0.1)
	check(hud.bar._region == "east", "the building menu shows the east")
	g.rig.set_view(w.islands[0]["center"], 40.0)
	g._process(0.1)

	# building while paused is worth an autosave; sitting in the game menu is not
	g.autosave_clock = 0.0
	g._process(5.0)
	check(g.autosave_clock == 5.0, "the autosave counts on while paused: %.1f" % g.autosave_clock)
	hud.menu.open()
	g._process(5.0)
	check(g.autosave_clock == 5.0, "but not in the game menu")
	hud.menu.close()
	g.set_speed(1.0)


# --- what is selected ------------------------------------------------------------

func _panels() -> void:
	var barracks := place(0, "barracks")
	e.sandbox = false
	e.reached = 5
	e.gold = 0.0
	e.isle(0).stock.clear()
	g.selected = barracks
	g._selection_changed()
	var red := func() -> int: return hud.panel.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
		return l.text == UiTheme.plain(Squad.KINDS["hoplites"]["cost"]["gold"]) and l.get_theme_color("font_color") == UiTheme.BAD_INK).size()
	check(red.call() > 0, "a price nobody can pay is red")
	e.gold = 100000.0
	hud.update_details()
	check(red.call() == 0, "and no longer once there is enough")
	var house := place(0, "house")
	g.selected = house
	g._selection_changed()
	hud.sandbox_button.button_pressed = true
	check("free" in labels(hud.panel), "switching to sandbox changes the open panel at once")
	var temple := place(0, "temple")
	g.selected = temple
	g._selection_changed()
	check(labels(hud.panel).any(func(t: String) -> bool: return t.begins_with("houses within")) and "Gives" in labels(hud.panel), "a temple shows its reach and its gift: %s" % [labels(hud.panel)])
	g._select_none()
	for god: String in e.gods:
		var pics: Array = hud.card.good(e.gods[god]["offering"]).get("pics", [["", []]])
		check(Economy.GODS_ON or not pics[0][1].has(Art.icon("god_" + god, 26)), "no god on a good's card while they are parked")

	# Q and E turn the view wherever they are printed on the keyboard
	var goal: float = g.rig._yaw_goal
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_Q
	ev.keycode = KEY_A
	ev.pressed = true
	g.rig._unhandled_input(ev)
	check(g.rig._yaw_goal != goal, "the key left of W turns the view")
	g.rig._yaw_goal = goal

	# a save that can't be deleted
	SaveGame.write(w, e, [], SaveGame.DIR.path_join("gone.json"))
	hud.menu.open("save")
	while not hud.menu._save_wait.is_empty():
		hud.menu._pump_saves(99)
	DirAccess.remove_absolute(SaveGame.DIR.path_join("gone.json"))
	var bin: Button = hud.menu._body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "✕")[0]
	bin.pressed.emit()
	check(bin.text == "Sure", "it asks first")
	bin.pressed.emit()
	await process_frame
	check(labels(hud.menu._body).any(func(t: String) -> bool: return t.begins_with("Could not delete it")), "it says so when a save can't be deleted: %s" % [labels(hud.menu._body)])
	hud.menu.close()


# --- ships -----------------------------------------------------------------------

## Lets the game run without waiting for it: `until` says when it is enough.
func sail(list: Array, until: Callable, most := 4000) -> bool:
	for k in most:
		if until.call():
			return true
		for s: Ship in list:
			s._process(0.1)
		if k % 10 == 0:
			g.fleet._draw_ship_marks()
	return false


func _ships() -> void:
	var quays := []
	for i in 3:
		w.claim_island(i)
		var b := {}
		for h in Tile.within(Tile.from_plane(w.harbours[i]), 14):
			var at := w.snap_quay("warehouse", h, false)
			if at and w.island[at[0]] == i:
				b = w.place("warehouse", at[0], at[1])
				g._add_view(b)
				break
		check(not b.is_empty(), "a harbour on %s" % w.islands[i]["name"])
		quays.append(b)
	var dock := func(k: int) -> Vector2: return Tile.to_plane(g.sea.dock(quays[k]))
	var ship: Ship = g.fleet._spawn_ship(g.sea.dock(quays[0]))
	e.isle(0).stock.clear()
	e.isle(1).stock.clear()
	e.isle(0).stock["wood"] = FULL
	var wood := func() -> float: return e.isle(0).stock.get("wood", 0.0) + e.isle(1).stock.get("wood", 0.0) + ship.cargo.get("wood", 0.0)

	# the whole round: the route picked with the mouse's tool, loaded at the first stop, unloaded at the second, and back
	g.fleet.selected_ship = ship
	g._selection_changed()
	for k in 2:
		g.fleet.pick_stop(k)
		g.hover = quays[k]["tiles"][0]
		g._apply()
	ship.set_aboard(0, "wood", ship.slots() * Ship.SLOT)
	check(g.tool == "" and g.fleet.route_ok(ship) and ship.leg == 0 and not ship.path.is_empty() or ship.wait > 0.0, "with both stops it sets off")
	check(sail([ship], func() -> bool: return ship.leg == 1 and ship.wait <= 0.0), "it leaves the first harbour")
	check(ship.cargo.get("wood", 0.0) == minf(FULL, ship.slots() * Ship.SLOT) and wood.call() == FULL, "loaded: %s" % ship.cargo)
	check(ship.path[-1].distance_to(dock.call(1)) < 0.1, "bound for the second")
	g.fleet._draw_ship_marks()
	var dots: int = g.fleet.courses.multimesh.instance_count
	var for_: Array = g.fleet._courses_for
	ship._process(0.001)
	g.fleet._draw_ship_marks()
	check(dots > 20 and is_same(g.fleet._courses_for, for_), "%d dots mark its course, and are not laid anew for every step" % dots)
	check(sail([ship], func() -> bool: return ship.leg == 1 and ship.wait > 0.0), "it gets there")
	g.fleet._draw_ship_marks()
	check(g.fleet.courses.multimesh.instance_count == 0, "no course is left at the quay: %d" % g.fleet.courses.multimesh.instance_count)
	check(ship.cargo.is_empty() and e.isle(1).stock.get("wood", 0.0) == FULL, "all of it unloaded: %s" % e.isle(1).stock)
	e.isle(0).stock["wood"] = 5.0
	check(sail([ship], func() -> bool: return e.isle(1).stock["wood"] > FULL), "and round again")
	check(wood.call() == FULL + 5.0, "nothing lost on the way: %.1f" % wood.call())

	# another harbour for the stop it is sailing to
	check(sail([ship], func() -> bool: return ship.leg == 1 and ship.wait <= 0.0 and not ship.path.is_empty()), "on the way to the second stop once more")
	for k in 20:
		ship._process(0.1)
	g.fleet.pick_stop(0)
	g.hover = quays[2]["tiles"][0]
	g._apply()
	check(ship.path[-1].distance_to(dock.call(1)) < 0.1, "another first stop changes nothing for now")
	g.fleet.pick_stop(0)
	g.hover = quays[0]["tiles"][0]
	g._apply()
	g.fleet.pick_stop(1)
	g.hover = quays[2]["tiles"][0]
	g._apply()
	check(ship.leg == 1 and ship.path[-1].distance_to(dock.call(2)) < 0.1, "the stop it sails to is another harbour: it turns at once")

	# the ledger is open: loading by hand makes it go
	var other: Ship = g.fleet._spawn_ship(g.sea.dock(quays[0]))
	hud.production.toggle()
	g._select_none()
	g.fleet.selected_ship = other
	g._selection_changed()
	check(hud.production.visible and not hud.store_panel.visible, "with the ledger open the storage stays shut")
	hud.panel.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Load and unload")[0].pressed.emit()
	check(hud.store_panel.visible and hud.store_panel.ship == other and not hud.production.visible, "'Load and unload' opens it all the same")
	hud.store_panel.shut()

	# a tool that picks something for a ship goes with it
	for tool: String in ["stop1", "escort"]:
		var lost: Ship = g.fleet._spawn_ship(g.sea.dock(quays[1]), "warship")
		g._select_none()
		g.fleet.selected_ship = lost
		g.set_tool(tool)
		lost.hp = 0.0
		g.fights._sink(lost)
		check(g.tool == "", "its ship is gone, so is '%s'" % tool)
		check(g.message.contains("sunk"), "and the news of it stays: %s" % g.message)
	await process_frame
	_under_way(ship, other, quays)


## Everything a ship has with it is there again after loading.
func _under_way(ship: Ship, other: Ship, quays: Array) -> void:
	var guard: Ship = g.fleet._spawn_ship(g.sea.dock(quays[0]), "warship")
	guard.escort = ship
	guard.hp = 77.0
	var at := Tile.to_plane(g.army.shore(other))
	var squad: Squad = g._make_squad("archers", at, "player")
	squad.hp = squad.max_hp() * 0.5
	check(g.army.embark(other, [squad]) == 1, "archers go aboard")
	var far: Vector2 = Tile.to_plane(g.sea.dock(quays[1]))
	g.fleet.order_ship(other, Vector3(far.x, 0, far.y))
	ship.cargo = {"wood": 12.0, "fish": 3.0}
	var had := {"name": ship.title, "pos": ship.plane_pos(), "leg": ship.leg, "plans": ship.plans.duplicate(true), "end": ship.path[-1], "other": other.title, "hp": squad.hp, "squad": squad.title}
	var barracks: Dictionary = w.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "barracks")[0]
	check(g.army.train(barracks, "hoplites"), "hoplites in training")
	g.army.training[0]["left"] = 12.0
	var held := row("house", 1, 1)[0]
	w.place("house", held, 0)
	g.save_game()
	check(g.message == "Game saved", "saved: " + g.message)

	# things in hand and lit up while loading belong to the old game
	ship.cargo.clear()
	ship.stops = [{}, {}]
	g.set_tool("move")
	g.hover = held
	g._apply()
	check(not g.moving.is_empty(), "a house in hand")
	press(KEY_F9)
	check(g.message == "Game loaded", "loaded: " + g.message)
	check(g.tool == "" and g.moving.is_empty(), "the hand is empty after loading")
	var by_name := {}
	for s: Ship in g.fleet.ships:
		by_name[s.title] = s
	check(g.fleet.ships.size() == 3 and by_name.has(had["name"]) and by_name.has(had["other"]), "the ships are back: %s" % [by_name.keys()])
	var now: Ship = by_name[had["name"]]
	check(now != ship and now.cargo == {"wood": 12.0, "fish": 3.0}, "cargo: %s" % now.cargo)
	check(now.plans == had["plans"] and now.leg == had["leg"], "what it carries where: %s" % [now.plans])
	check(now.stops.map(func(b: Dictionary) -> int: return b.get("island", -1)) == [0, 2] and now.stops.all(func(b: Dictionary) -> bool: return is_same(w.occupant.get(b["tiles"][0]), b)), "its stops are harbours that stand")
	check(now.plane_pos().distance_to(had["pos"]) < 0.01 and now.path[-1].distance_to(had["end"]) < 0.1, "it sails on from where it was")
	var guards: Array = g.fleet.ships.filter(func(s: Ship) -> bool: return s.kind == "warship")
	check(guards.size() == 1 and guards[0].escort == now and guards[0].hp == 77.0, "the war trireme guards it still")
	var carrier: Ship = by_name[had["other"]]
	check(carrier.goto.distance_to(far) < 0.01 and not carrier.path.is_empty(), "the other goes on to where it was sent")
	check(carrier.troops.size() == 1, "soldiers aboard: %s" % [carrier.troops])
	if carrier.troops:
		var q: Squad = carrier.troops[0]
		check(q.aboard == carrier and not q.visible and q.title == had["squad"] and is_equal_approx(q.hp, had["hp"]) and q in g.army.squads, "the same squad, still below deck")
	var queue: Array = g.army.queue_of(w.occupant[barracks["tiles"][0]])
	check(queue.size() == 1 and queue[0]["kind"] == "hoplites" and queue[0]["left"] == 12.0, "the hoplites go on training: %s" % [queue.size()])
	check(sail([now], func() -> bool: return now.leg == 1 and now.wait > 0.0), "the trade ship reaches its stop")
	check(e.isle(2).stock.get("wood", 0.0) >= 12.0, "and unloads there: %s" % e.isle(2).stock)


# --- saves -----------------------------------------------------------------------

## Smoke rises while a fire has work: not from an empty house, nor from a kiln that waits for its clay.
func _smoke() -> void:
	var b := debug._place_near("potter", Tile.from_plane(w.islands[0]["center"])) as Dictionary
	check(not b.is_empty() and b["node"].has_meta("smokes"), "the potter's kiln has smoke")
	var smoke: Smoke = b["node"].get_meta("smokes")[0]
	b["status"] = "Waiting for clay"
	g._update_workers()
	check(not smoke.burning, "none while it waits for clay")
	b["status"] = "Working"
	check(g._fire_lit(b) == (e.speed(b) > 0.0), "but at work it smokes")
	var house := debug._place_near("house", Tile.from_plane(w.islands[0]["center"])) as Dictionary
	house["residents"] = 0.0
	check(not g._fire_lit(house), "an empty house has a cold hearth")
	house["residents"] = 2.0
	check(g._fire_lit(house), "one with people in it a warm one")


func _clocks() -> void:
	g.played = 4000.0
	g.save_game()
	g.army.time = 9.0
	g.load_game()
	check(g.army.time == 4000.0, "after a load the army knows how old the game is: %.0f" % g.army.time)
	g.new_game(false)
	check(g.army.time == 0.0, "and a new game starts them anew")


func _damaged() -> void:
	for p in SaveGame.all():
		DirAccess.remove_absolute(p)
	g.load_game()
	check(g.message == "No save found", "without a save it says so: " + g.message)
	e.gold = 777.0
	g.save_game()
	var text := FileAccess.get_file_as_string(SaveGame.PATH)
	var old := text.replace("\"version\":%d" % SaveGame.VERSION, "\"version\":3")
	check(old != text, "an older version of the save")
	for bad: Array in [[old, "older version"], [text.left(text.length() / 2), "damaged"], ["", "damaged"]]:
		OS.delay_msec(1100)  # a file's date knows whole seconds
		DirAccess.make_dir_recursive_absolute(SaveGame.DIR)
		var p := SaveGame.DIR.path_join("bad.json")
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(bad[0])
		f.close()
		e.gold = 1.0
		check(SaveGame.newest() == p, "the bad one is the newest")
		g.load_game(p)
		check(e.gold == 1.0 and g.message.contains(bad[1]), "picked by hand it says what is wrong with it: " + g.message)
		press(KEY_F9)
		check(e.gold == 777.0 and g.message.contains(bad[1]), "F9 goes on to the next one, and says so: " + g.message)
	DirAccess.remove_absolute(SaveGame.PATH)
	e.gold = 5.0
	press(KEY_F9)
	check(e.gold == 5.0 and g.message.contains("can't be loaded"), "with only a damaged one the game goes on: " + g.message)
