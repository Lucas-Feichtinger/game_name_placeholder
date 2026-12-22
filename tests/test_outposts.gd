extends SceneTree
## The islands of others (World.OUTPOSTS): nothing can be built there, ships go round, saves from before them load.
var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: " + what)


func _initialize() -> void:
	const Main := preload("res://scripts/main.gd")
	var w := World.new()
	w.load_types()
	w.generate(Main.MAP_SEED, Main.MAP_COLS, Main.MAP_ROWS)
	var sea := Sea.new(w)
	check(w.islands.size() == World.ISLANDS.size(), "an outpost is not one of the islands")
	for o: Dictionary in World.OUTPOSTS:
		var mid := Tile.from_plane(o["center"])
		var land := w.outposts.keys().filter(func(h: Vector2i) -> bool: return w.terrain[h] == World.T.ROCK)
		check(land.size() > 60 and land.size() < 260, "%s is small: %d tiles" % [o["name"], land.size()])
		for h: Vector2i in land:
			check(not w.island.has(h) and not sea.has(h), "%s belongs to nobody and is no sea" % h)
		for id: String in ["house", "warehouse", "farm", "path", "fishery"]:
			for h: Vector2i in Tile.within(mid, 13):
				for r in 4:
					if w.check(id, h, r).is_empty():
						check(false, "a %s can be built on %s at %s" % [id, o["name"], h])
		# a ship from one side to the other keeps off it, and one can come close to the pier
		for d: Vector2 in [Vector2(20, 0), Vector2(0, 24), Vector2(15, 17)]:
			var way := sea.route(o["center"] - d, o["center"] + d)
			check(not way.is_empty(), "there is a way round %s" % o["name"])
			var from: Vector2 = o["center"] - d
			for p in way:
				check(sea.clear(from, p) or from == way[0], "the way round %s stays on the sea" % o["name"])
				from = p
		var end: Rect2 = load("res://scripts/models/grown/%s.gd" % o["model"]).BUILT[-1]
		check(sea.is_sea(o["center"] + Vector2(end.end.x + 1.8, end.end.y - 1.0)), "a ship can lie beside the pier")
		var m: ArrayMesh = Models.building(o["model"])["mesh"]
		var box := m.get_aabb()
		check(box.size.x < o["half"].x * 2.0 and box.size.y < 14.0, "%s fits its rock" % o["name"])
	# a save from before the fort: only sea there
	var d := SaveGame.pack(w, Economy.new(w), [])
	var raw := PackedByteArray()
	for h: Vector2i in w.terrain:
		raw.append(World.T.DEEP if w.outposts.has(h) else w.terrain[h])
	d["terrain"] = Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_ZSTD))
	d = JSON.parse_string(JSON.stringify(d))
	SaveGame.restore(d, w, Economy.new(w))
	check(w.terrain[Tile.from_plane(World.OUTPOSTS[0]["center"])] == World.T.ROCK, "the fort stands in an older save too")
	print("tests: %d failure(s)" % fails)
	quit(fails)
