extends SceneTree
## The wild land on both sides of the sea: each has its own trees, plants, stone and animals.
## Run: python tests/run.py eastland

const Trees := preload("res://scripts/trees.gd")
const Fauna := preload("res://scripts/fauna.gd")
const GREEK := ["olive", "almond", "strawberry", "plane", "poplar", "fir", "cypress", "oak", "pine"]
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for kind: String in Fauna.KINDS:
		for frame in 4:
			var box := Fauna.mesh(kind, frame).get_aabb()
			check(box.position.y > -0.03 and box.end.y < 0.7 and box.end.y > 0.08, "%s %d stands on the ground: %s" % [kind, frame, box])
			check(Fauna.mesh(kind, frame).surface_get_array_len(0) / 3 < 500, "%s %d is a small model" % [kind, frame])
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	while not g.is_processing():
		await process_frame
	g.set_process(false)
	var w: World = g.world
	var x: float = w.land.east_x
	for h: Vector2i in w.island:
		if (h.x * Tile.SIZE > x) != (w.region(w.island[h]) == "east"):
			check(false, "the line between the two sides of the sea runs between the islands, not at %s" % h)
			break
	var pillars := 0
	for chunk: TerrainChunk in g.chunks.values():
		for name: String in chunk.wild:
			var kind := name.get_slice(":", 1).rstrip("0123456789")
			var batch: Wild.Batch = chunk.wild[name]
			for n in batch.on.size():
				var east: bool = w.region(w.island.get(batch.on[n], 0)) == "east"
				if kind == "karst":
					pillars += 1
				if name.begins_with("tree:"):
					check(Trees.KINDS[kind].has("east") == east, "%s belongs to the %s" % [kind, "Jade isles" if Trees.KINDS[kind].has("east") else "Greek islands"])
					if Trees.KINDS[kind].has("east") != east:
						break
				elif kind in ["karst", "round", "fern", "plume", "azalea", "lotus"]:
					check(east, "%s only on the Jade isles" % kind)
	check(pillars > 20, "pillars of karst stand on the isles and in the sea: %d" % pillars)

	# --- ores ---
	check(Wild.stone_code(w, 0) & 4 and not Wild.stone_code(w, 0) & (8 | 16 | 32), "Thera shows copper and nothing else")
	for i in w.islands.size():
		for k in Wild.ORES.size():
			check((Wild.stone_code(w, i) & (4 << k) != 0) == (Wild.ORES[k] in w.islands[i]["fertility"]), "%s and %s" % [w.islands[i]["name"], Wild.ORES[k]])
	var lumps := {}
	for chunk: TerrainChunk in g.chunks.values():
		for name: String in chunk.wild:
			var batch: Wild.Batch = chunk.wild[name]
			for n in batch.on.size() if name.begins_with("rock:") else 0:
				if batch.floats[n * Wild.FLOATS + 18] > 0.5:
					lumps[w.island[batch.on[n]]] = true
	for i: int in lumps:
		check(Wild.stone_code(w, i) >= 4, "ore lies only where there is some")
	check(lumps.has(0) and lumps.size() >= 4, "lumps of ore on the islands: %s" % [lumps.keys()])

	# mines only on their spots (user, 2026-12-22); quarries at any rock
	var ids := {"copper": "coppermine", "tin": "tinmine", "jade": "jademine"}
	for i in w.islands.size():
		for ore: String in ids:
			var spots := w.spots_for(ids[ore], i)
			check(spots.is_empty() == (ore not in w.islands[i]["fertility"]), "%s: %d spots for %s" % [w.islands[i]["name"], spots.size(), ore])
			for s: Dictionary in spots:
				check(w.check(ids[ore], s["origin"], s["rot"]) == "", "a mine fits on its spot")
	check(w.spots_for("coppermine", 0).size() == 5, "five for copper on Thera")
	var at_rock: Array = w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == 0 and w.check("stonequarry", h, 0) == "")
	var off := at_rock.filter(func(h: Vector2i) -> bool: return not w.spot_at.has(h))
	check(off.size() > 100, "limestone quarries go to any rock: %d places" % off.size())
	check(off.all(func(h: Vector2i) -> bool: return w.check("coppermine", h, 0).begins_with("Only on the marked spots")), "copper mines don't")
	var spot: Dictionary = w.spots_for("coppermine", 0)[0]
	check(w.snap("coppermine", spot["origin"] + Vector2i(2, 2), false) == [spot["origin"], spot["rot"]], "a mine jumps to the spot near the mouse")
	var before := w.mine_spots.map(func(s: Dictionary) -> Vector2i: return s["origin"])
	var taken: Array[Vector2i] = []
	taken.assign(spot["tiles"])
	w.add("coppermine", taken)
	check(w.spots_for("coppermine", 0, true).size() == 4, "a spot with a mine on it is taken")
	w.find_mine_spots()
	check(before == w.mine_spots.map(func(s: Dictionary) -> Vector2i: return s["origin"]), "the spots are the same whatever is built")
	w.remove_at(spot["origin"])

	# --- animals ---
	var fauna: Node3D = g.fauna
	var kinds := {}
	for home: Dictionary in fauna.homes:
		kinds[home["kind"]] = kinds.get(home["kind"], 0) + 1
		check(w.region(w.island[home["tile"]]) == Fauna.KINDS[home["kind"]]["side"] and w.terrain[home["tile"]] in World.BUILDABLE, "a %s lives on land on its own side of the sea" % home["kind"])
	for kind: String in Fauna.KINDS:
		check(kind in kinds, "%s has a home" % kind)
	check(fauna.homes.any(func(o: Dictionary) -> bool: return w.island[o["tile"]] == 0), "animals on the main island")
	check(kinds.size() == Fauna.KINDS.size(), "every kind has a home: %s" % kinds)
	check(fauna.flocks.filter(func(f: Dictionary) -> bool: return f["kind"] == "egret").size() == 4 and fauna.flocks.any(func(f: Dictionary) -> bool: return f["kind"] == "eagle"), "flocks over the islands")
	check(fauna.pods.size() >= 4, "dolphins off the coasts: %d" % fauna.pods.size())
	var home: Dictionary = fauna.homes[0]
	g.rig.set_view(home["at"], 30.0)
	g.speed = 1.0
	for k in 400:
		fauna._process(0.1)
	check(home["root"] != null and home["animals"].size() >= 1, "they are there when one looks")
	for h2: Dictionary in fauna.homes:
		for a: Dictionary in h2["animals"]:
			check(a["at"].distance_to(h2["at"]) <= Fauna.KINDS[h2["kind"]]["roam"] + 0.1 and w.island.has(Tile.from_plane(a["at"])), "a %s stays near its home, on land" % h2["kind"])
	var stood: Vector2 = home["animals"][0]["at"]
	g.speed = 0.0
	for k in 100:
		fauna._process(0.1)
	check(home["animals"][0]["at"] == stood, "nothing moves while the game is paused")
	g.speed = 1.0
	w.add("path", [home["tile"]] as Array[Vector2i])
	fauna._process(0.1)
	check(home["root"] == null, "they leave when something is built there")
	g.rig.set_view(Vector2(-900, -900), 30.0)
	fauna._process(0.1)
	check(fauna.homes.all(func(o: Dictionary) -> bool: return o["root"] == null), "and none are kept when nobody looks")
	print("tests: %d failure(s)" % failures)
	quit(failures)
