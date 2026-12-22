extends SceneTree
## The landscape: islands apart from each other and off the map's edges, a harbour bay on each that ships can reach,
## rivers that run down to the sea, plateaus and mountains, a fine surface that agrees with the building rules, plots
## levelled under buildings, roads over bridges, and saves that bring it all back.
## godot --headless --path . --script tests/test_land.gd

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py land")
		quit(1)
		return
	_run.call_deferred()


func _run() -> void:
	var w := World.new()
	w.load_types()
	w.generate(42, 502, 135)
	var twin := World.new()
	twin.load_types()
	twin.generate(42, 502, 135)
	check(twin.terrain == w.terrain and twin.level == w.level and twin.water == w.water, "the same seed makes the same land")
	w.land = Land.new(w)
	var sea := Sea.new(w)
	_islands(w, sea)
	_rivers(w)
	_surface(w)
	_plots(w)
	_paint(w)
	_order(w)
	_bridges(w)
	_saves(w, twin)
	_small_maps()
	await _in_the_game()
	print("tests: %d failure(s)" % fails)
	quit(fails)


func _islands(w: World, sea: Sea) -> void:
	var near := {}
	for h: Vector2i in w.island:
		check(h.x >= 3 and h.y >= 3 and h.x < w.cols - 3 and h.y < w.rows - 3, "%s keeps off the map's edge at %s" % [w.islands[w.island[h]]["name"], h])
		for n in Tile.within(h, 5):
			if w.island.get(n, w.island[h]) != w.island[h]:
				near[w.island[h]] = w.island[n]
	check(near.is_empty(), "the islands lie at least five tiles apart: %s" % near)
	var docks: Array[Vector2i] = []
	for i in w.islands.size():
		var name: String = w.islands[i]["name"]
		var land := w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == i)
		var open := land.filter(func(h: Vector2i) -> bool: return w.terrain[h] in World.BUILDABLE).size()
		check(open > land.size() * 0.75, "most of %s can be built on: %d of %d" % [name, open, land.size()])
		check(land.any(func(h: Vector2i) -> bool: return w.terrain[h] == World.T.ROCK and w.level[h] >= 8), "%s has a mountain" % name)
		check(land.any(func(h: Vector2i) -> bool: return w.shelf.get(h, 0) >= 3 and w.terrain[h] == World.T.GRASS), "%s has a plateau to build on" % name)
		check(land.any(func(h: Vector2i) -> bool: return w.terrain[h] == World.T.SAND), "%s has a beach" % name)
		# a harbour fits at its main bay, with the open sea in reach
		var bay: Vector2 = w.harbours[i]
		var best := INF
		var dock := Vector2i.MAX
		for h: Vector2i in land:
			var d := Tile.to_plane(h).distance_to(bay)
			if d < best and d < 45.0:
				for r in 4:
					if w.check("warehouse", h, r).is_empty():
						var b := {"tiles": w.footprint("warehouse", h, r), "rot": r}
						if sea.has_dock(b):
							best = d
							dock = sea.dock(b)
		check(dock != Vector2i.MAX, "%s has room for a harbour at its bay" % name)
		docks.append(dock)
		var shore: String = "fishery"
		check(land.any(func(h: Vector2i) -> bool: return range(4).any(func(r: int) -> bool: return w.check(shore, h, r).is_empty())), "%s has a place for a fishery" % name)
	for i in docks.size():
		if docks[i] != Vector2i.MAX and docks[0] != Vector2i.MAX:
			check(not sea.path(docks[0], docks[i]).is_empty(), "ships can sail from %s to %s" % [w.islands[0]["name"], w.islands[i]["name"]])
	# cliffs: a harbour has no place on top of one
	var high := w.island.keys().filter(func(h: Vector2i) -> bool: return w.level[h] >= 4 and w.terrain[h] in World.BUILDABLE and Tile.neighbors(h).any(func(n: Vector2i) -> bool: return w.terrain[n] in World.WATER))
	check(high.all(func(h: Vector2i) -> bool: return range(4).all(func(r: int) -> bool: return not w.check("warehouse", h, r).is_empty() or w.footprint("warehouse", h, r).any(func(t: Vector2i) -> bool: return w.level[t] <= World.LOW_SHORE))), "no harbour on top of a sea cliff")


func _rivers(w: World) -> void:
	check(w.rivers.size() >= 5, "the big islands have rivers: %d" % w.rivers.size())
	for r in w.rivers:
		var line: PackedVector2Array = r["line"]
		var level: PackedFloat32Array = r["level"]
		var name: String = w.islands[r["island"]]["name"]
		check(level[0] > 2.5, "a river on %s springs in the high ground: %.1f" % [name, level[0]])
		check(w.field_at("coast", line[line.size() - 1]) <= -1.0 and level[level.size() - 1] < 0.1, "... and runs into the sea")
		for k in range(1, level.size()):
			if level[k] > level[k - 1] + 0.001:
				check(false, "water never runs uphill on " + name)
				break
		for k in range(6, line.size()):  # past the spring, where it wells up thin
			var bed := w.land.natural_at(line[k])
			if w.field_at("coast", line[k]) > 1.0 and bed > level[k] - 0.05:
				check(false, "the river on %s has a bed under its water at %s: %.2f over %.2f" % [name, line[k], bed, level[k]])
				break
	for h: Vector2i in w.water:
		if w.terrain[h] != World.T.RIVER:
			check(false, "water only lies in rivers")
			break


## The fine surface and the rules read from the same fields must agree.
func _surface(w: World) -> void:
	var off := 0
	var wet := 0
	var steep := 0
	var n := 0
	for h: Vector2i in w.island:
		var p := Tile.to_plane(h)
		var y := w.land.height_at(p)
		if w.terrain[h] in World.BUILDABLE:
			n += 1
			if absf((y - 0.35) / TerrainChunk.STEP - w.level[h]) > 1.6:
				off += 1
			if y < 0.0:
				wet += 1
				check(w.field_at("coast", p) < 2.0, "no pits in the land: %s" % h)
			if w.land.rise_at(p, 0.8).length() > 1.3:
				steep += 1
	check(off < n * 0.01, "heights and levels agree on open land: %d of %d are off" % [off, n])
	check(wet < n * 0.005, "open land lies over the water: %d of %d do not" % [wet, n])
	check(steep < n * 0.02, "open land is no cliff face: %d of %d are" % [steep, n])
	check(w.land.top > 15.0, "the highest summit stands over 15: %.1f" % w.land.top)
	for p: Vector2 in [Vector2(120, 108), Vector2(330, 72), Vector2(612, 82)]:
		check(absf(TerrainChunk.height_at(w, p) - w.land.height_at(p)) < 0.001, "everyone asks the same surface")


## A building's plot is drawn to the plane it stands on, and goes back to the hill when it is gone.
func _plots(w: World) -> void:
	var spot := Vector2i.ZERO
	for h: Vector2i in w.island:  # on a slope
		if w.check("house", h, 0).is_empty() and w.land.rise_at(Tile.to_plane(h) + Vector2(0.8, 0.8), 1.2).length() > 0.25 and w.level[h] > 1:
			spot = h
			break
	check(spot != Vector2i.ZERO, "a house can stand on a slope")
	var before := w.land.heights.duplicate()
	var b := w.place("house", spot, 0)
	w.land.resettle(b["tiles"])
	var plane := w.land.plot_plane("house", b["tiles"])
	var c := Tile.center(b["tiles"])
	for o: Vector2 in [Vector2.ZERO, Vector2(1.2, 1.2), Vector2(-1.2, 1.2), Vector2(1.2, -1.2), Vector2(-1.2, -1.2)]:
		check(absf(w.land.height_at(c + o) - (plane.x + o.x * plane.y + o.y * plane.z)) < 0.12, "the plot lies on its plane at %s" % o)
	check(Vector2(plane.y, plane.z).length() <= tan(deg_to_rad(10.0)) + 0.001, "a building leans 10 degrees at most")
	w.remove_at(spot)
	w.land.resettle(b["tiles"])
	check(w.land.heights == before, "the hill comes back when the house is pulled down")


## The marks on the ground under what stands there: a loaded game has those of everything in it, a harbour's water too,
## and none of what stood there before.
func _paint(w: World) -> void:
	var open := [w.land._cover.get_data(), w.land._tiles.get_data()]
	var quay: Array = []
	for h: Vector2i in w.island:
		for r in 4 if quay.is_empty() else 0:
			if quay.is_empty() and w.check("warehouse", h, r).is_empty():
				quay = [h, r]
	check(not quay.is_empty(), "a harbour can stand")
	var b := w.place("warehouse", quay[0], quay[1])
	check(b["tiles"].any(func(h: Vector2i) -> bool: return not w.island.has(h)), "... partly on the water")
	w.land.reset()  # as when a game with it is loaded
	var loaded := [w.land._cover.get_data(), w.land._tiles.get_data()]
	check(loaded != open, "a harbour marks the ground")
	w.land.resettle(b["tiles"])
	check([w.land._cover.get_data(), w.land._tiles.get_data()] == loaded, "a loaded game paints the ground under a harbour, on the water as well")
	w.remove_at(quay[0])
	w.land.reset()
	check([w.land._cover.get_data(), w.land._tiles.get_data()] == open, "nothing is left of a harbour the loaded game does not have")
	w.place("warehouse", quay[0], quay[1])
	w.land.resettle(b["tiles"])
	w.remove_at(quay[0])
	w.land.resettle(b["tiles"])
	check([w.land._cover.get_data(), w.land._tiles.get_data()] == open, "... nor of one that is pulled down")


## The ground between houses close together is the same whichever was built first, and again after loading.
func _order(w: World) -> void:
	var spots: Array[Vector2i] = []
	for h: Vector2i in w.island:
		if spots.is_empty() and w.level[h] > 1 and w.land.rise_at(Tile.to_plane(h) + Vector2(1.6, 1.6), 2.0).length() > 0.25 \
				and [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)].all(func(o: Vector2i) -> bool: return w.check("house", h + o, 0).is_empty()):
			spots = [h, h + Vector2i(2, 0), h + Vector2i(0, 2), h + Vector2i(2, 2)]
	check(spots.size() == 4, "four houses fit on a slope")
	var first := PackedFloat32Array()
	for order: Array in [[0, 1, 2, 3], [3, 2, 1, 0], [2, 0, 3, 1]]:
		for k: int in order:
			w.land.resettle(w.place("house", spots[k], 0)["tiles"])
		if first.is_empty():
			first = w.land.heights.duplicate()
		check(w.land.heights == first, "the ground between houses does not depend on which came first: %s" % [order])
		w.land.reset()
		check(w.land.heights == first, "... and is the same when the game is loaded")
		for h in spots:
			w.remove_at(h)
		w.land.reset()


func _bridges(w: World) -> void:
	var line: PackedVector2Array = w.rivers[0]["line"]
	var made := 0
	for k in range(line.size() / 3, line.size() - 12, 8):
		var side := (line[k + 1] - line[k - 1]).normalized().orthogonal()
		var a := Tile.from_plane(line[k] - side * 6.0)
		var b := Tile.from_plane(line[k] + side * 6.0)
		if not w.road_ok(a, 0) or not w.road_ok(b, 0):
			continue
		var path := w.road_path(a, b)
		var over := path.filter(func(h: Vector2i) -> bool: return w.terrain[h] == World.T.RIVER)
		if path.is_empty() or over.is_empty():
			continue
		made += 1
		check(over.size() <= 5, "a road crosses where the river is narrow: %d tiles" % over.size())
		var placed := []
		for h in path:
			if not w.occupant.has(h):
				check(w.check("road", h, 0).is_empty(), "the road may be built at %s: %s" % [h, w.check("road", h, 0)])
				w.place("road", h, 0)
				placed.append(h)
		check(Bridges.make(w, path) != null, "a bridge is drawn")
		for h: Vector2i in over:
			var y := TerrainChunk.height_at(w, Tile.to_plane(h))
			check(y > w.water[h] + 0.2, "one walks over the water, not through it: %.2f over %.2f" % [y, w.water[h]])
			check(w.walk_time(h) == World.ROAD_TIME, "a bridge is as quick as the road")
		for h: Vector2i in placed:
			w.remove_at(h)
	check(made >= 2, "roads find their way over the river: %d" % made)
	var wet: Vector2i = w.water.keys()[0]
	check(not w.road_ok(wet, w.island[wet]), "no road starts in a river")
	check(not w.check("house", wet, 0).is_empty(), "no house stands in a river")


func _saves(w: World, v: World) -> void:
	var e := Economy.new(w)
	var spot: Vector2i = w.island.keys().filter(func(h: Vector2i) -> bool: return w.terrain[h] == World.T.FOREST and w.check("house", h, 0).is_empty())[0]
	w.place("house", spot, 0)
	check(SaveGame.write(w, e, [], "user://land_test.json").is_empty(), "the game is saved")
	var d := SaveGame.read("user://land_test.json")
	SaveGame.restore(d, v, Economy.new(v))
	check(v.terrain == w.terrain and v.terrain[spot] == World.T.GRASS, "a save keeps what was cleared")
	check(v.occupant.has(spot) and not v.fields.is_empty(), "... and what was built")
	check(str(d["terrain"]).length() < w.terrain.size(), "terrain is packed")
	var old := d.duplicate(true)
	old["version"] = 5
	var chars := PackedStringArray()
	for h in w.terrain:
		chars.append(str(w.terrain[h]))
	old["terrain"] = "".join(chars)
	var of := FileAccess.open("user://land_test_v5.json", FileAccess.WRITE)
	of.store_string(JSON.stringify(old))
	of.close()
	var d5 := SaveGame.read("user://land_test_v5.json")
	check(not d5.is_empty(), "a version-5 save still loads")
	var v5 := World.new()
	v5.load_types()
	SaveGame.restore(d5, v5, Economy.new(v5))
	check(v5.terrain == w.terrain, "a version-5 string save restores terrain")
	DirAccess.remove_absolute("user://land_test_v5.json")
	d["version"] = 4
	var f := FileAccess.open("user://land_test.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	check(SaveGame.read("user://land_test.json").is_empty(), "saves from the old islands are turned away")
	DirAccess.remove_absolute("user://land_test.json")


## Maps cut smaller than the plans (as some tests use) still work.
func _small_maps() -> void:
	var w := World.new()
	w.load_types()
	w.generate(42, 150, 130)
	w.land = Land.new(w)
	check(w.island.size() > 3000, "a smaller map has its islands too: %d" % w.island.size())


## The same things done with the mouse in the running game: a harbour that moves up to the water by itself, a road over
## the river, fields, a house on a hillside; then saved, pulled down and loaded again.
func _in_the_game() -> void:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)  # the mouse must not move the hover tile under the test
	var w: World = g.world
	g.economy.sandbox = true
	g.set_tool("warehouse")
	var bay: Vector2 = w.harbours[0]
	var quay := Vector2i.MAX
	for d in 30:
		for h in Tile.within(Tile.from_plane(bay), d):
			if quay == Vector2i.MAX and w.snap_quay("warehouse", h, false):
				quay = h
	g.hover = quay
	g._refresh_preview()
	check(w.check("warehouse", g.origin, g.rot).is_empty(), "the harbour finds its place at the bay")
	var front := Tile.rotate(Vector2i(0, 1), g.rot)
	var tiles := w.footprint("warehouse", g.origin, g.rot)
	check(tiles.filter(func(t: Vector2i) -> bool: return t + front not in tiles and w.terrain[t + front] in World.WATER).size() >= 2, "... with its quay on the water")
	g._apply()
	var harbour: Dictionary = w.occupant.get(tiles[0], {})
	check(harbour.get("type") == "warehouse" and g.sea.has_dock(harbour), "the harbour is built: " + g.message)
	check(harbour["node"].position.y > 0.1 and harbour["node"].position.y < 0.6, "its quay stands just over the water: %.2f" % harbour["node"].position.y)

	g.set_tool("road")
	var river: PackedVector2Array = w.rivers[0]["line"]
	var wet := []
	for k in range(river.size() / 2, river.size() - 15, 5):
		var side := (river[k + 1] - river[k - 1]).normalized().orthogonal() * 6.0
		var ends := [Tile.from_plane(river[k] - side), Tile.from_plane(river[k] + side)]
		if wet.is_empty() and ends.all(func(h: Vector2i) -> bool: return w.road_ok(h, 0)) and not w.road_path(ends[0], ends[1]).is_empty():
			for h: Vector2i in ends:
				g.hover = h
				g._road_click()
			wet = w.water.keys().filter(func(h: Vector2i) -> bool: return w.is_road(h))
	check(not wet.is_empty(), "two clicks lay a road over the river: " + g.message)
	g.set_tool("")

	var slope := Vector2i.MAX
	for h: Vector2i in w.island:
		if slope == Vector2i.MAX and w.island[h] == 0 and w.level[h] > 1 and w.check("house", h, 0).is_empty() and w.land.rise_at(Tile.to_plane(h) + Vector2(0.8, 0.8), 1.2).length() > 0.25:
			slope = h
	g.set_tool("house")
	g.hover = slope
	g.rot = 0
	g._refresh_preview()
	g._apply()
	g._process(0.0)
	_drain(g)
	var house: Dictionary = w.occupant[slope]
	check(absf(w.land.height_at(Tile.center(house["tiles"])) - house["node"].position.y) < 0.15, "the ground comes up to the house")
	g.set_tool("wheatfield")
	var chunk: TerrainChunk = g.chunks[g._chunk_key(slope)]
	var field: Array[Vector2i] = []
	for h in Tile.within(slope + Vector2i(0, 6), 8):
		if field.size() < 4 and g._chunk_key(h) == g._chunk_key(slope) and w.terrain.get(h) == World.T.GRASS and not w.occupant.has(h):
			w.add("wheatfield", [h] as Array[Vector2i])
			field.append(h)
	g._process(0.0)
	_drain(g)
	check(chunk._things.has("plant:wheat") and chunk._things["plant:wheat"][0].multimesh.instance_count > 0, "wheat grows on the field")
	_nearest_chunk(g)
	check(not Wild.grow(w, chunk.tiles).is_empty() and chunk._taken(slope, 0), "nothing wild grows where the house stands")

	g.save_game()
	var before := w.land.heights.duplicate()
	g.hover = slope
	g.set_tool("demolish")
	g._apply()
	g._process(0.0)
	_drain(g)
	check(w.land.heights != before and not w.occupant.has(slope), "the house is pulled down")
	g.load_game()
	check(g.message == "Game loaded", "the save loads: " + g.message)
	check(w.occupant.has(slope) and w.land.heights == before, "house and plot are back")
	check(wet.all(func(h: Vector2i) -> bool: return w.is_road(h)), "... and the bridge")
	g._process(0.0)
	_drain(g)
	g.queue_free()
	await process_frame


func _chunk_mid(ch: TerrainChunk) -> Vector2:
	var corner: Vector2i = ch.tiles[0]
	for t in ch.tiles:
		corner = corner.min(t)
	return Tile.to_plane(corner) + Vector2(TerrainChunk.SPAN, TerrainChunk.SPAN) * Tile.SIZE * 0.5


## Rebuild every dirty chunk, one a frame, as play does.
func _drain(g: Node) -> void:
	for _i in 80:
		if g._dirty_chunks.is_empty():
			return
		g._process(0.0)
	check(g._dirty_chunks.is_empty(), "dirty chunks finish rebuilding")


## One dirty chunk a frame, the one nearest the camera first.
func _nearest_chunk(g: Node) -> void:
	var keys: Array = g.chunks.keys()
	check(keys.size() >= 2, "there are two chunks to dirty")
	if keys.size() < 2:
		return
	var cam := Vector2(g.rig.position.x, g.rig.position.z)
	var near: Vector2i = keys[0]
	var far: Vector2i = keys[0]
	var near_d := INF
	var far_d := -1.0
	for key: Vector2i in keys:
		var d := cam.distance_squared_to(_chunk_mid(g.chunks[key]))
		if d < near_d:
			near_d = d
			near = key
		if d > far_d:
			far_d = d
			far = key
	check(near != far, "a near chunk and a far chunk")
	g._dirty_chunks.clear()
	g._on_changed([g.chunks[near].tiles[0], g.chunks[far].tiles[0]])
	var marked: int = g._dirty_chunks.size()
	check(marked >= 2, "both chunks are dirty: %d" % marked)
	var waiting: Array = g._dirty_chunks.keys()
	g._process(0.0)
	check(g._dirty_chunks.size() == marked - 1, "one dirty chunk is rebuilt in a frame: %d of %d left" % [g._dirty_chunks.size(), marked])
	var rebuilt := Vector2i.MAX
	var rebuilt_d := INF
	var nearest_d := INF
	for key: Vector2i in waiting:
		var d := cam.distance_squared_to(_chunk_mid(g.chunks[key]))
		nearest_d = minf(nearest_d, d)
		if not g._dirty_chunks.has(key):
			rebuilt = key
			rebuilt_d = d
	check(rebuilt != Vector2i.MAX and is_equal_approx(rebuilt_d, nearest_d), "the nearer chunk is rebuilt first")
	_drain(g)
