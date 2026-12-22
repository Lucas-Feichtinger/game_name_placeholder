class_name SaveGame
## Writes and reads the whole game as JSON in the user folder. A save is two lines: a short head with what the list of
## saves shows (place, people, gold, time, a picture), then the game itself. Saves from before there were heads are one
## line and still load.

const PATH := "user://save.json"  # the quick save (F5)
const AUTOSAVE_PATH := "user://autosave.json"
const DIR := "user://saves"       # the saves made in the game menu
const VERSION := 6  # 6: packed terrain (5: new islands, 4: square tiles, 3: more islands, owners and soldiers); older saves cannot be converted
const BUILDING_FIELDS := ["tier", "residents", "progress", "status", "god", "rot", "held", "hp", "orders", "villa"]

static var _job := -1  # autosave JSON+write still running, or -1
static var _job_err := ""


## Returns "" on success, otherwise what went wrong. `about` goes into the head: title, people, gold, tier, played
## (seconds), picture (a small JPG, base64).
static func write(world: World, economy: Economy, ships: Array, path := PATH, army: Army = null, about := {}) -> String:
	wait_write()
	var data := pack(world, economy, ships, army)
	data["played"] = about.get("played", 0.0)
	var head := about.duplicate()
	head["version"] = VERSION
	head["time"] = int(Time.get_unix_time_from_system())
	return _spill(path, head, data)


## Packs now; JSON and the file go to a worker. Callers that read the file wait with wait_write().
static func write_soon(world: World, economy: Economy, ships: Array, path := PATH, army: Army = null, about := {}) -> void:
	wait_write()
	var data := pack(world, economy, ships, army)
	data["played"] = about.get("played", 0.0)
	var head := about.duplicate()
	head["version"] = VERSION
	head["time"] = int(Time.get_unix_time_from_system())
	_job_err = ""
	_job = WorkerThreadPool.add_task(_spill.bind(path, head, data))


## True when no autosave write is in flight, or the worker has finished.
static func write_ready() -> bool:
	return _job < 0 or WorkerThreadPool.is_task_completed(_job)


## Waits for an autosave write still in flight. Returns "" on success, otherwise what went wrong.
static func wait_write() -> String:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
	return _job_err


static func _spill(path: String, head: Dictionary, data: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_job_err = "Could not save: " + error_string(FileAccess.get_open_error())
		return _job_err
	f.store_string(JSON.stringify(head) + "\n" + JSON.stringify(data))
	_job_err = "" if f.get_error() == OK else "Could not save: " + error_string(f.get_error())
	return _job_err


## The whole game as plain data.
static func pack(world: World, economy: Economy, ships: Array, army: Army = null) -> Dictionary:
	var terrain := PackedByteArray()
	var kinds: Array = world.terrain.values()  # same order as `for h in world.terrain`, without a lookup per tile
	terrain.resize(kinds.size())
	for ti in kinds.size():
		terrain[ti] = int(kinds[ti])
	var farm_at := {}  # first tile of a building -> its index, so a field finds its farm without a full scan
	for i in world.buildings.size():
		var tiles: Array = world.buildings[i]["tiles"]
		if not tiles.is_empty():
			farm_at[tiles[0]] = i
	var buildings := []
	for b in world.buildings:
		var row := {"type": b["type"], "tiles": b["tiles"].map(func(h): return [h.x, h.y])}
		for k in BUILDING_FIELDS:
			if b.has(k):
				var v = b[k]
				row[k] = v.duplicate(true) if v is Dictionary or v is Array else v
		if b.has("owner"):  # a field: the index of its farm
			var farm: Dictionary = b["owner"]
			var spot: Array = farm.get("tiles", [])
			row["owner"] = int(farm_at.get(spot[0], -1)) if not spot.is_empty() else -1
		buildings.append(row)
	var isles := {}
	var supply := {}  # how well each tier's needs are met: a slow average, which would start at 0 again
	for i in economy.isles:
		isles[str(i)] = economy.isles[i].stock.duplicate()
		supply[str(i)] = economy.isles[i].supply.duplicate(true)
	var ship_rows := []
	var own := ships.filter(func(s): return not s.is_enemy())
	for s: Ship in own:
		var h := Tile.from_plane(Vector2(s.position.x, s.position.z))
		ship_rows.append({"hex": [h.x, h.y], "stops": s.stops.map(func(b): return world.buildings.find(b) if not b.is_empty() else -1),
			"transfers": s.transfers.duplicate(true), "cargo": s.cargo.duplicate(), "leg": s.leg, "kind": s.kind, "hp": s.hp, "escort": own.find(s.escort),
			"pos": [s.position.x, s.position.z], "goto": [s.goto.x, s.goto.y] if s.goto != Vector2.INF else null, "name": s.title})
	var squad_rows := []
	if army:
		for s: Squad in army.squads:
			if s.kind == "raiders":  # a raid in progress is not saved
				continue
			squad_rows.append({"kind": s.kind, "side": s.side, "hp": s.hp, "pos": [s.position.x, s.position.z], "home": s.home,
				"title": s.title, "post": [s.post.x, s.post.y] if s.post != Vector2.INF else null, "aboard": own.find(s.aboard) if s.aboard else -1})
	return {"owners": world.islands.map(func(i): return i.get("owner", "")), "squads": squad_rows,
		"version": VERSION, "seed": world.map_seed, "cols": world.cols, "rows": world.rows,
		"terrain": Marshalls.raw_to_base64(terrain.compress(FileAccess.COMPRESSION_ZSTD)), "gold": economy.gold, "upgrades_on": economy.upgrades_on, "sandbox": economy.sandbox, "reached": economy.reached,
		"isles": isles, "supply": supply, "buildings": buildings, "ships": ship_rows,
		"gods_awake": economy.gods_awake, "favour": economy.favour.duplicate()}


## Every save there is, as paths, the newest first.
static func all() -> Array[String]:
	wait_write()
	var found: Array[String] = []
	for p: String in [PATH, AUTOSAVE_PATH]:
		if FileAccess.file_exists(p):
			found.append(p)
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			if f.get_extension() == "json":
				found.append(DIR.path_join(f))
	found.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	return found


## Whichever save was written last ("" if there is none).
static func newest() -> String:
	var found := all()
	return found[0] if found else ""


## A path for one more save.
static func fresh_path() -> String:
	var name := Time.get_datetime_string_from_system().replace(":", "").replace("T", "_")
	var path := DIR.path_join(name + ".json")
	var n := 2
	while FileAccess.file_exists(path):
		path = DIR.path_join("%s_%d.json" % [name, n])
		n += 1
	return path


## The head of a save: what is in it, without reading it all. "ok": whether this version can load it.
static func head(path: String) -> Dictionary:
	wait_write()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "time": 0}
	var d = JSON.parse_string(f.get_line())
	if not d is Dictionary:
		return {"ok": false, "time": FileAccess.get_modified_time(path)}
	if d.has("terrain"):  # from before there were heads: the line is the game itself
		var people := 0.0
		for b in d.get("buildings", []):
			people += b.get("residents", 0.0)
		d = {"version": d.get("version"), "people": people, "gold": d.get("gold", 0.0), "tier": d.get("reached", 1)}
	d["ok"] = _readable(d.get("version"))
	d["time"] = int(d.get("time", FileAccess.get_modified_time(path)))
	return d


## The saved data, or {} if there is no usable save.
static func read(path := PATH) -> Dictionary:
	wait_write()
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var d = JSON.parse_string(text.substr(text.find("\n") + 1) if text.contains("\n") else text)
	if not (d is Dictionary and _readable(d.get("version"))
			and d.has_all(["seed", "cols", "rows", "terrain", "gold", "upgrades_on", "isles", "buildings", "ships"])):
		return {}
	return d


## Version 6 writes packed terrain; version 5 still loads, with the old character-string terrain.
static func _readable(version) -> bool:
	if version == null:
		return false
	var v := int(version)
	return v == VERSION or v == 5


## Rebuild map, buildings and storage from saved data. Ships are rebuilt by the caller (they are scene nodes).
static func restore(d: Dictionary, world: World, economy: Economy) -> void:
	if world.fields.is_empty() or world.map_seed != int(d["seed"]) or world.cols != int(d["cols"]) or world.rows != int(d["rows"]):
		world.generate(int(d["seed"]), int(d["cols"]), int(d["rows"]))  # the same map otherwise: only what was built on it changes
	_restore_terrain(d["terrain"], world)
	world.stand_outposts()
	var owners: Array = d.get("owners", [])
	for k in mini(owners.size(), world.islands.size()):
		world.islands[k]["owner"] = owners[k]
	world.occupant.clear()
	world.buildings.clear()
	for row in d["buildings"]:
		var tiles: Array[Vector2i] = []
		for p in row["tiles"]:
			tiles.append(Vector2i(p[0], p[1]))
		var b := world.add(row["type"], tiles)
		for k in BUILDING_FIELDS:
			if row.has(k):
				b[k] = row[k]
		for k in ["tier", "rot", "villa"]:
			if b.has(k):
				b[k] = int(b[k])
	for k in d["buildings"].size():  # fields back to their farms, once all are standing
		var f: Dictionary = world.buildings[k]
		f.erase("owner")
		if int(d["buildings"][k].get("owner", -1)) >= 0:
			f["owner"] = world.buildings[int(d["buildings"][k]["owner"])]
	for b in world.buildings.duplicate():
		world.refit_harbour(b)
	economy.gold = d["gold"]
	economy.upgrades_on = d["upgrades_on"]
	economy.sandbox = d.get("sandbox", false)  # older saves have none
	economy.reached = int(d.get("reached", 1))
	economy.gods_awake = d.get("gods_awake", false)
	economy.favour = d.get("favour", {})
	economy.isles.clear()
	for k in d["isles"]:
		var s := economy.isle(int(k))
		s.stock = d["isles"][k]
		for tier: int in economy.tiers:
			s.supply[tier] = {}
			for g: String in economy.tiers[tier]["needs"]:
				if not d.has("supply"):  # an older save: what is in storage counts as met
					s.supply[tier][g] = 1.0 if s.stock.get(g, 0.0) > 0.0 else 0.0
				elif d["supply"].get(k, {}).get(str(tier), {}).has(g):
					s.supply[tier][g] = d["supply"][k][str(tier)][g]
	world.gen += 1
	world._drop_walk_grids()  # same map: generate is skipped, and the walk grids still hold the last game's terrain


## Packed ZSTD+base64, or the old one-character-per-tile string. Same tile order as pack: for h in world.terrain.
static func _restore_terrain(t: String, world: World) -> void:
	var n := world.terrain.size()
	if t.length() == n and _digits(t):
		var i := 0
		for h in world.terrain:
			world.terrain[h] = t.unicode_at(i) - 48
			i += 1
		return
	var raw := Marshalls.base64_to_raw(t).decompress(n, FileAccess.COMPRESSION_ZSTD)
	var i := 0
	for h in world.terrain:
		world.terrain[h] = raw[i]
		i += 1


static func _digits(t: String) -> bool:
	for i in t.length():
		var c := t.unicode_at(i)
		if c < 48 or c > 54:
			return false
	return true
