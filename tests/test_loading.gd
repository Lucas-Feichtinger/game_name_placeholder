extends SceneTree
## Loading ships by hand: the storage opens beside the hold of a ship at the quay, clicks move goods both ways and none
## gets lost, and it closes when the ship sails.
## Run: godot --headless --path . --script res://tests/test_loading.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func button(under: Node, text: String) -> Button:
	for b: Button in under.find_children("*", "Button", true, false):
		if b.text == text and not b.is_queued_for_deletion():
			return b
	return null


## The slots of a hold with something in them that can be clicked.
func slots(store: StoragePanel) -> Array:
	return store._dock.find_children("*", "GridContainer", true, false)[0].get_children().filter(func(b: Button) -> bool: return not b.disabled)


func _run() -> void:
	Ship.SLOT = 20  # its own number, whatever the rules sheet says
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
	var hud: Hud = g.hud
	var store: StoragePanel = hud.store_panel
	hud.bar.toggle_menu()
	g.rig.position = Vector3(w.islands[0]["center"].x, 0, w.islands[0]["center"].y)
	var harbour: Dictionary = debug._place_near("warehouse", Tile.from_plane(w.harbours[0]))
	check(not harbour.is_empty(), "room for a harbour")
	var stock: Dictionary = e.isle(0).stock
	stock.clear()
	stock.merge({"wood": 45.0, "fish": 30.0, "olives": 12.0})
	var ship: Ship = g.fleet._spawn_ship(g.sea.dock(harbour))
	var total := func(good: String) -> float: return stock.get(good, 0.0) + ship.cargo.get(good, 0.0)

	# a ship at the quay opens the storage, its hold on top and not in its own panel too
	g.fleet.selected_ship = ship
	g._selection_changed()
	check(store.visible and store.ship == ship, "selecting a ship at the quay opens the storage to load it")
	check(button(hud.panel, "Load and unload") == null, "its panel doesn't show the hold a second time")
	check(store.cells.keys().size() == 3, "only goods that can go aboard: %s" % [store.cells.keys()])

	# loading: a slot's worth, five, all; the tool in hand never changes
	store.cells["wood"]["button"].pressed.emit()
	check(ship.cargo.get("wood") == 20.0 and stock["wood"] == 25.0 and g.tool == "", "a click loads 20: %s" % ship.cargo)
	store.amount = 5
	store.cells["fish"]["button"].pressed.emit()
	check(ship.cargo["fish"] == 5.0, "or 5")
	store.amount = 0
	store.cells["wood"]["button"].pressed.emit()
	check(ship.cargo["wood"] == 40.0 and stock["wood"] == 5.0, "or as much as fits: %s" % ship.cargo)
	store.cells["olives"]["button"].pressed.emit()
	check(not ship.cargo.has("olives") and g.message.contains("full"), "a full ship says so: %s" % g.message)
	store.cells["fish"]["button"].pressed.emit()
	check(ship.cargo["fish"] == 20.0, "a slot that is not full takes more of the same")
	check(total.call("wood") == 45.0 and total.call("fish") == 30.0, "nothing gets lost")

	# unloading: a slot, everything, and no more than there is room for
	store.amount = Ship.SLOT
	store.refresh()
	check(slots(store).size() == 3, "three slots taken: %d" % slots(store).size())
	slots(store)[0].pressed.emit()
	check(ship.cargo["wood"] == 20.0 and stock["wood"] == 25.0, "a click on a slot unloads it")
	button(store, "Unload all").pressed.emit()
	check(ship.cargo.is_empty() and stock["wood"] == 45.0 and stock["fish"] == 30.0, "all of it at once")
	ship.cargo = {"wood": 20.0}
	stock["wood"] = float(e.capacity(0)) - 3.0
	store.ashore("wood", true)
	check(ship.cargo["wood"] == 17.0 and stock["wood"] == float(e.capacity(0)), "only as far as there is room")
	store.ashore("wood")
	check(ship.cargo["wood"] == 17.0 and g.message.begins_with("No room"), "a full store says so: %s" % g.message)
	stock["olives"] = 0.0
	store.refresh()
	check(store.cells.has("olives"), "a good that has run out keeps its place under the mouse")

	# closed by hand it stays closed, and the ship's panel has a button to open it
	store.shut()
	hud.update_stats()
	hud.update_details()
	check(not store.visible, "closed by hand it stays closed")
	var again := button(hud.panel, "Load and unload")
	check(again != null, "the ship's panel then shows the hold and a button")
	again.pressed.emit()
	check(store.visible and store.ship == ship, "which opens it again")

	# another ship at the same quay, picked by its name; the harbour's own panel loads the ships too
	var other: Ship = g.fleet._spawn_ship(g.sea.dock(harbour), "gaulos")
	hud.update_stats()
	button(store, other.title).pressed.emit()
	check(g.fleet.selected_ship == other and store.ship == other, "the other ship at the quay can be picked")
	g._select_none()
	check(not store.visible, "nothing selected: it closes")
	g.selected = harbour
	g._selection_changed()
	check(store.visible and store.ship == ship, "a click on the harbour loads the first ship there")
	var kept: Button = store.cells["wood"]["button"]
	stock["wood"] = stock.get("wood", 0.0) + 1.0
	store.refresh()
	check(store.cells.get("wood", {}).get("button") == kept, "the harbour's storage keeps its rows when only the numbers change")
	button(store, other.title).pressed.emit()
	check(store.ship == other and g.selected == harbour, "and the others by their names")
	hud.update_stats()
	check(store.ship == other, "it stays with the ship picked")
	g._select_none()

	# opened by its button it is the storage as ever, with the ships to pick from
	store.toggle()
	check(store.visible and store.ship == null, "the storage alone")
	store.cells["wood"]["button"].pressed.emit()
	check(g.tool == "lumberjack" and ship.cargo["wood"] == 17.0, "where a click still takes the building: %s" % g.tool)
	g.set_tool("")
	button(store, ship.title).pressed.emit()
	check(store.ship == ship, "and a click on a ship's name loads it")
	store.shut()

	# it goes when the ship sails, comes when it arrives, and leaves ships on their route alone
	g.fleet.selected_ship = ship
	g._selection_changed()
	check(store.visible, "open again")
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1100, 900)]:
		root.size = size
		hud.update_stats()
		for f in 5:
			await process_frame
		var at := store.get_global_rect()
		check(root.get_visible_rect().encloses(at) and not at.intersects(hud.panel.get_global_rect()) and not at.intersects(hud.bar.row.get_global_rect()),
			"at %s it lies over nothing: %s, the ship's panel %s" % [size, at, hud.panel.get_global_rect()])
	root.size = Vector2i(1280, 720)
	var far: Vector2 = Tile.to_plane(g.sea.tiles.filter(func(h: Vector2i) -> bool: return Tile.to_plane(h).distance_to(ship.plane_pos()) > 30.0 and Tile.within(h, 3).all(func(n: Vector2i) -> bool: return g.sea.has(n)))[0])
	var berth := ship.position
	g.fleet.order_ship(ship, Vector3(far.x, 0, far.y))
	hud.update_stats()
	check(not store.visible and store.ship == null, "it closes when the ship sails")
	ship.path = PackedVector2Array()
	ship.position = berth
	hud.update_stats()
	check(store.visible and store.ship == ship, "and opens when it has arrived")
	ship.wait = 2.0
	hud.update_stats()
	check(not store.visible, "a ship calling on its route is left alone")
	ship.wait = 0.0
	hud.update_stats()
	ships_gone(g, ship)
	await process_frame
	await process_frame
	hud.update_stats()
	hud.update_details()
	check(store.ship == null and not store.visible, "a ship that is gone takes it along")

	print("tests: %d failure(s)" % failures)
	quit(failures)


func ships_gone(g: Node, s: Ship) -> void:
	g.fleet.ships.erase(s)
	g.fleet._on_ship_removed(s)
