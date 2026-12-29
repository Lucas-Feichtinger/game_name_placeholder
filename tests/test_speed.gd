extends SceneTree
## Run: godot --headless --path . --script res://tests/test_speed.gd   (exit code = number of failures)
## What a big town must not do over and over: it counts the work, not the milliseconds, so it says the same on every
## computer. How long it takes is measured by tests/speed.py.

var failures := 0
var g: Node
var w: World


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	World.next = SaveGame.way_to("res://tests/fixtures/town_838.json")
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	while not g.is_processing():
		await process_frame
	w = g.world
	check(w.buildings.size() > 700, "a big town (%d)" % w.buildings.size())
	Settings.pick("autosave", 0)
	_sea()
	_ways()
	_town()
	await _frames()
	_saving()
	check(is_same(Models.file("grown/mill"), Models.file("grown/mill")), "a model's script is compiled once")
	print("speed tests: %d failure(s)" % failures)
	quit(failures)


func _sea() -> void:
	var sea: Sea = g.sea
	var from := Tile.to_plane(sea.dock(w.of_type(w.home, "warehouse")[0]))
	var far := Vector2.INF
	for k in 400:  # a harbour's far side: somewhere no straight run leads to
		var p := from + Vector2.from_angle(k * 2.4) * (30.0 + k * 0.6)
		if sea.has(Tile.from_plane(p)) and not sea._open_run(from, p) and sea.route(from, p):
			far = p
			break
	check(far != Vector2.INF, "a way round the land")
	var before := sea.searches
	var one := sea.route(from, far)
	check(one == sea.route(from, far) and sea.searches == before, "a route that is known isn't searched for again")
	one.clear()
	check(not sea.route(from, far).is_empty(), "and nobody can spoil it")
	check(sea.route(from, from + (sea.route(from, far)[0] - from) * 0.5).size() == 1 and sea.searches == before, "open water needs no search")


func _ways() -> void:
	var a: Vector2i = w.hub(w.of_type(w.home, "house")[0])
	var spots := Tile.within(a, 14).filter(func(h: Vector2i) -> bool: return w.island.get(h, -1) == w.home and not w.occupant.has(h) and w.terrain[h] == World.T.GRASS and Tile.distance(a, h) > 8)
	var b: Vector2i = spots.filter(func(h: Vector2i) -> bool: return not w.march_route(Tile.to_plane(a), Tile.to_plane(h)).is_empty())[0]
	var before := w.searches
	for k in 20:
		w.march_route(Tile.to_plane(a), Tile.to_plane(b))
	check(w.searches == before, "squads that ask again get the way they had")
	var on: Vector2i = spots.filter(func(h: Vector2i) -> bool: return w.road_ok(h, w.home))[0]
	var road := w.road_path(b, on)
	before = w.searches
	check(road == w.road_path(b, on) and w.searches == before, "the click builds the road that was shown")
	w.gen += 1
	w.march_route(Tile.to_plane(a), Tile.to_plane(b))
	check(w.searches == before + 1, "after something was built they look anew")


func _town() -> void:
	var before: int = g.economy.sums
	g.economy.tick(1.0)
	var worked: int = g.economy.sums - before
	var houses: int = w.buildings.filter(func(b: Dictionary) -> bool: return w.is_house(b["type"])).size()
	check(houses > 100 and worked > 0 and worked < houses / 2, "houses that are alike are worked out once: %d sums for %d houses" % [worked, houses])
	w.ensure_index()
	var list: Array = w.of_type(w.home, "house")
	g.economy.tick(1.0)
	g.army.tick(1.0)
	w.ensure_index()
	check(is_same(list, w.of_type(w.home, "house")), "the lists of buildings are kept while nothing is built")


func _frames() -> void:
	g.look(Tile.center(w.of_type(w.home, "house")[0]["tiles"]), 20.0)
	await process_frame
	await process_frame
	check(g.fauna._close.size() < g.fauna.homes.size() / 2, "only animals near the camera are looked after: %d of %d homes" % [g.fauna._close.size(), g.fauna.homes.size()])
	var seen: Rect2i = g.signs._land_in_view(20.0)
	var all: Array = w.buildings
	var near := all.filter(func(b: Dictionary) -> bool: return seen.has_point(b["tiles"][0])).size()
	check(near > 0 and near < all.size() / 2, "signs are worked out for what is in view: %d of %d buildings" % [near, all.size()])


func _saving() -> void:
	var h: Vector2i = w.terrain.keys().filter(func(t: Vector2i) -> bool: return w.terrain[t] == World.T.FOREST)[0]
	w.kinds()
	w._fell(h)
	w.plant(w.terrain.keys().filter(func(t: Vector2i) -> bool: return w.terrain[t] == World.T.GRASS and not w.occupant.has(t) and t != h)[0])
	check(w.kinds() == PackedByteArray(w.terrain.values()), "the land kept for the autosave follows what is felled and planted")
