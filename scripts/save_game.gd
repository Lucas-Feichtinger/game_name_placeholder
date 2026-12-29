class_name SaveGame
## Writes and reads the whole game as JSON in the user folder. A save is two lines: a short head with what the list of
## saves shows (place, people, gold, time, a picture), then the game itself. Saves from before there were heads are one
## line and still load.

const PATH := "user://save.json"  # the quick save (F5)
const AUTOSAVE_PATH := "user://autosave.json"
const DIR := "user://saves"       # the saves made in the game menu
const VERSION := 6  # 6: packed terrain (5: new islands, 4: square tiles, 3: more islands, owners and soldiers); older saves cannot be converted
const ASIDE := ".old"  # what a save is called while the new one takes its place
const BUILDING_FIELDS := ["tier", "residents", "progress", "status", "god", "rot", "held", "hp", "down", "orders", "villa"]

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
	var data := _take(world, economy, ships, army, world.kinds())
	data["played"] = about.get("played", 0.0)
	var head := about.duplicate()
	head["version"] = VERSION
	head["time"] = int(Time.get_unix_time_from_system())
	_job_err = ""
	_job = WorkerThreadPool.add_task(func() -> void: _spill(path, head, _plain(data)))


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
	var game := JSON.stringify(data).to_utf8_buffer()
	head["size"] = game.size()  # so that a file cut off halfway is recognised from its head
	var all := (JSON.stringify(head) + "\n").to_utf8_buffer()
	all.append_array(game)
	var err := _swap_in(path, all)
	_job_err = "" if err == OK else "Could not save: " + error_string(err)
	return _job_err


## Writes a file beside the old one and puts it in its place only once it is complete, so a crash or a full disk never
## costs the old one. Godot's rename deletes the target first: the old file steps aside instead, and comes back if the
## new one can't take its place.
static func _swap_in(path: String, all: PackedByteArray) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer(all)
	f.flush()
	var err := f.get_error()
	if err == OK and f.get_length() != all.size():
		err = ERR_FILE_CANT_WRITE
	f.close()
	var had := FileAccess.file_exists(path)
	if err == OK and had:
		err = DirAccess.rename_absolute(path, path + ASIDE)
		had = err == OK
	if err == OK:
		err = DirAccess.rename_absolute(tmp, path)
		if had and err == OK:
			DirAccess.remove_absolute(path + ASIDE)
		elif had:
			DirAccess.rename_absolute(path + ASIDE, path)
	if err != OK:
		DirAccess.remove_absolute(tmp)
	return err


## The game stopped between the two renames of _swap_in: the old save is still there, under its other name.
static func _bring_back(path: String) -> void:
	if FileAccess.file_exists(path + ASIDE) and not FileAccess.file_exists(path):
		DirAccess.rename_absolute(path + ASIDE, path)


## The whole game as plain data.
static func pack(world: World, economy: Economy, ships: Array, army: Army = null) -> Dictionary:
	return _plain(_take(world, economy, ships, army, PackedByteArray(world.terrain.values())))


## The slow part of packing, which needs only what _take took: a worker does it for the autosave.
static func _plain(d: Dictionary) -> Dictionary:
	d["terrain"] = Marshalls.raw_to_base64(d["terrain"].compress(FileAccess.COMPRESSION_ZSTD))
	for row: Dictionary in d["buildings"]:
		row["tiles"] = row["tiles"].map(func(h: Vector2i) -> Array: return [h.x, h.y])
	var woods: Dictionary = d["woods"]
	var built: Dictionary = d["built"]
	d["woods"] = woods.keys().filter(func(h: Vector2i) -> bool: return not built.has(h)).map(func(h: Vector2i) -> Array: return [h.x, h.y, int(woods[h])])
	d.erase("built")
	return d


## Everything as it is now, the land and the tiles still in the game's own form. (A building that moves gets a new list
## of tiles, so the lists can be shared.)
static func _take(world: World, economy: Economy, ships: Array, army: Army, terrain: PackedByteArray) -> Dictionary:
	var farm_at := {}  # first tile of a building -> its index, so a field finds its farm without a full scan
	for i in world.buildings.size():
		var tiles: Array = world.buildings[i]["tiles"]
		if not tiles.is_empty():
			farm_at[tiles[0]] = i
	var buildings := []
	for b in world.buildings:
		var row := {"type": b["type"], "tiles": b["tiles"]}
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
		ship_rows.append({"hex": [h.x, h.y], "stops": s.stops.map(func(b): return -1 if b.is_empty() else (b["market"] if b["market"] is String else [b["market"].x, b["market"].y]) if b.has("market") else world.buildings.find(b)),
			"plans": s.plans.duplicate(true), "cargo": s.cargo.duplicate(), "leg": s.leg, "kind": s.kind, "hp": s.hp, "escort": own.find(s.escort),
			"pos": [s.position.x, s.position.z], "goto": [s.goto.x, s.goto.y] if s.goto != Vector2.INF else null, "name": s.title, "spared": s.spared, "fetch": s.fetch,
			"with": own.find_custom(func(o: Ship) -> bool: return is_same(o.stops, s.stops))})  # the first ship on the same route
	var squad_rows := []
	if army:
		for s: Squad in army.squads:
			if s.kind == "raiders" or s.remote:  # a practice fight and the other player's are not saved
				continue
			squad_rows.append({"kind": s.kind, "side": s.side, "hp": s.hp, "might": s.might, "pos": [s.position.x, s.position.z], "home": s.home,
				"title": s.title, "post": [s.post.x, s.post.y] if s.post != Vector2.INF else null, "aboard": own.find(s.aboard) if s.aboard else -1,
				"order": "hold" if s.order == "back" else "free" if s.order == "follow" else s.order, "form": s.form, "abreast": s.abreast, "facing": null if is_nan(s.facing) else s.facing, "fire": s.fire})
	var training := []  # squads being trained: paid for already
	if army:
		for q in army.training:
			var at := int(farm_at.get(q["at"]["tiles"][0], -1))
			if at >= 0:
				training.append({"at": at, "kind": q["kind"], "left": q["left"]})
	var theirs := world.foreign.map(func(b: Dictionary) -> Array:  # what the other player built, so that it stands there while he is away
		return [b["type"], b["tiles"].map(func(h: Vector2i) -> Array: return [h.x, h.y]), b.get("rot", 0), b.get("tier", 0), b.get("villa", -1)])
	return {"home": world.home, "second": world.second, "rival": world.rival, "colour": world.colour, "rival_colour": world.rival_colour, "war": world.war, "trading": world.trading, "market": world.market.duplicate(true), "places": world.places.duplicate(true), "guest": world.guest_state, "pins": world.pins.duplicate(true), "start_gold": world.start_gold, "foreign": theirs,
		"owners": world.islands.map(func(i): return i.get("owner", "")), "squads": squad_rows, "training": training,
		"version": VERSION, "map": world.map, "coast": world.coast, "seed": world.map_seed, "cols": world.cols, "rows": world.rows,
		"woods": world.woods.duplicate(), "built": world.occupant.duplicate(),
		"terrain": terrain, "gold": economy.gold, "upgrades_on": economy.upgrades_on, "sandbox": economy.sandbox, "telchines": economy.telchines, "reached": economy.reached, "reached_east": economy.reached_east, "most": economy.most.duplicate(), "poles": true,
		"isles": isles, "supply": supply, "buildings": buildings, "ships": ship_rows,
		"gods_awake": economy.gods_awake, "favour": economy.favour.duplicate()}


## Every save there is, as paths, the newest first.
static func all() -> Array[String]:
	wait_write()
	var found: Array[String] = []
	for p: String in [PATH, AUTOSAVE_PATH]:
		_bring_back(p)
		if FileAccess.file_exists(p):
			found.append(p)
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			if f.ends_with(ASIDE):
				_bring_back(DIR.path_join(f.trim_suffix(ASIDE)))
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
	d["ok"] = _readable(d.get("version")) and f.get_length() - f.get_position() == int(d.get("size", f.get_length() - f.get_position()))  # older saves have no size
	d["time"] = int(d.get("time", FileAccess.get_modified_time(path)))
	return d


## The saved data, or {} if there is no usable save.
static func read(path := PATH) -> Dictionary:
	wait_write()
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var j := JSON.new()  # a file cut off halfway doesn't parse
	if j.parse(text.substr(text.find("\n") + 1) if text.contains("\n") else text) != OK:
		return {}
	var d = j.data
	if not (d is Dictionary and _readable(d.get("version"))
			and d.has_all(["seed", "cols", "rows", "terrain", "gold", "upgrades_on", "isles", "buildings", "ships"])):
		return {}
	if _unpack(str(d["terrain"]), int(d["cols"]) * int(d["rows"])).is_empty():  # damaged
		return {}
	return d


## Version 6 writes packed terrain; version 5 still loads, with the old character-string terrain.
static func _readable(version) -> bool:
	if version == null:
		return false
	var v := int(version)
	return v == VERSION or v == 5


## The fixed map the game has beside the made ones: Greek islands, then the Jade isles (square tiles of 1.6).
const FIXED := {"seed": 42, "cols": 502, "rows": 135}


## What World.next must be for a save to be loaded on its own map: {map, load, coast}. {} if it can't be loaded, or was made
## on a map this version doesn't make any more. `d`: the save, if it has been read already.
static func way_to(path: String, d := {}) -> Dictionary:
	if d.is_empty():
		d = read(path)
	if d.is_empty():
		return {}
	var map := World.map_of(d.get("map", {}))
	if map.get("maker", 0) in World.Archipelago.OLDER + [World.Archipelago.VERSION] or (map.is_empty() and FIXED.keys().all(func(k: String) -> bool: return int(d[k]) == FIXED[k])):
		return {"map": map, "load": path, "coast": int(d.get("coast", 1)), "home": int(d.get("home", 0)), "second": int(d.get("second", -1))}
	return {}


## Whether a save was made on the map this world is.
static func fits(d: Dictionary, world: World) -> bool:
	return World.map_of(d.get("map", {})) == world.map and (not world.map.is_empty() or int(d.get("coast", 1)) == world.coast) and world.home == int(d.get("home", 0)) and world.second == int(d.get("second", -1)) and world.map_seed == int(d["seed"]) and world.cols == int(d["cols"]) and world.rows == int(d["rows"])


## Rebuild map, buildings and storage from saved data. Ships are rebuilt by the caller (they are scene nodes).
static func restore(d: Dictionary, world: World, economy: Economy) -> void:
	if world.fields.is_empty() or not fits(d, world):  # the same map otherwise: only what was built on it changes
		if d.get("map", {}):
			world.make_map(d["map"])
		else:
			world.coast = int(d.get("coast", 1))
			world.generate(int(d["seed"]), int(d["cols"]), int(d["rows"]))
		world.set_home(int(d.get("home", 0)))
		world.set_second(int(d.get("second", -1)))
	_restore_terrain(d["terrain"], world)
	world.woods.clear()
	for row: Array in d.get("woods", []):  # older saves have none
		world.woods[Vector2i(int(row[0]), int(row[1]))] = int(row[2]) == 1
	world.stand_outposts()
	var owners: Array = d.get("owners", [])
	for k in mini(owners.size(), world.islands.size()):
		world.islands[k]["owner"] = owners[k]
	world.occupant.clear()
	world.buildings.clear()
	world.foreign.clear()
	world.rival = d.get("rival", "the other player")
	world.colour = int(d.get("colour", 0))
	world.rival_colour = int(d.get("rival_colour", 1))
	world.war = d.get("war", false)
	world.trading = d.get("trading", false)
	world.market.clear()
	world.market.merge(d.get("market", {}).duplicate(true))
	var boards := {}  # JSON knows only words as keys, and no whole numbers
	for i in world.market.get("boards", {}):
		boards[int(i)] = {}
		for g: String in world.market["boards"][i]:
			boards[int(i)][g] = {}
			for k: String in world.market["boards"][i][g]:
				boards[int(i)][g][k] = int(world.market["boards"][i][g][k])
	if boards:
		world.market["boards"] = boards
	world.places.clear()
	world.places.merge(d.get("places", {}).duplicate(true))  # older saves have none
	for w: Dictionary in world.places.get("wrecks", []):
		w["id"] = int(w["id"])
	world.guest_state = d.get("guest", "")
	world.pins = d.get("pins", []).map(func(p: Array) -> Array: return [int(p[0]), str(p[1])]).filter(func(p: Array) -> bool: return p[0] < world.islands.size())
	world.start_gold = int(d.get("start_gold", -1))
	for row in d["buildings"]:
		var tiles: Array[Vector2i] = []
		for p in row["tiles"]:
			tiles.append(Vector2i(p[0], p[1]))
		var b := world.add(row["type"], tiles, false)
		for k in BUILDING_FIELDS:
			if row.has(k):
				b[k] = row[k]
		for k in ["tier", "rot", "villa"]:
			if b.has(k):
				b[k] = int(b[k])
	for k in d["buildings"].size():  # fields back to their farms, once all are standing
		var f: Dictionary = world.buildings[k]
		if int(d["buildings"][k].get("owner", -1)) >= 0:
			f["owner"] = world.buildings[int(d["buildings"][k]["owner"])]
	for b in world.buildings.duplicate():
		world.refit_harbour(b)
	for row: Array in d.get("foreign", []):
		var tiles: Array[Vector2i] = []
		for p in row[1]:
			tiles.append(Vector2i(p[0], p[1]))
		var known := {"rot": int(row[2]), "lit": false}
		if int(row[3]) > 0:
			known["tier"] = int(row[3])
		if int(row[4]) >= 0:
			known["villa"] = int(row[4])
		if row[0] == "trees":
			world.plant(tiles[0])
			continue
		world.add_foreign(row[0], tiles, known)
	economy.gold = d["gold"]
	economy.upgrades_on = d["upgrades_on"]
	economy.sandbox = d.get("sandbox", false)  # older saves have none
	economy.telchines = int(d.get("telchines", 0 if d.get("peaceful", false) else 2))  # peace from pirates, in older saves
	economy.reached = int(d.get("reached", 1))
	economy.reached_east = int(d.get("reached_east", 1))  # older saves have none: the houses that stand tell it
	economy.most = {}
	for t in d.get("most", {}):  # JSON keys are strings
		economy.most[int(t)] = int(d["most"][t])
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
	economy.start_figures()
	world._drop_walk_grids()  # same map: generate is skipped, and the walk grids still hold the last game's terrain


## Saves from before the Jade isles built with bamboo poles: the bamboo in store there becomes poles, at least as many
## as a new harbour brings. Older ones still had fisheries and clay pits there: they go, for their full price. Returns what was taken away. Call once the ships are back:
## they find their harbours by number.
static func settle_east(d: Dictionary, world: World, economy: Economy) -> Array[Dictionary]:
	var gone: Array[Dictionary] = []
	if d.has("poles"):
		return gone
	for b in world.buildings.duplicate():
		if world.region(b["island"]) != "east":
			continue
		if b["type"] == "warehouse" and world.is_mine(b["island"]):
			var store := economy.isle(b["island"]).stock
			if store.get("bamboo", 0.0) > 0.0:
				store["poles"] = store.get("poles", 0.0) + store["bamboo"]
				store.erase("bamboo")
			economy.first_poles(b["island"])
		if d.has("reached_east") or b["type"] not in ["fishery", "claypit"]:
			continue
		var stock := economy.isle(b["island"]).stock
		for given: Dictionary in [b.get("held", {}), world.types[b["type"]]["cost"]]:
			for g: String in given:
				if g == "gold":
					economy.gold += given[g]
				else:
					stock[g] = stock.get(g, 0.0) + given[g]
		gone.append(world.remove_at(b["tiles"][0]))
	return gone


## Planted trees were fields of their own before 2026-12-25: they become forest. Call once everything that counts the
## buildings by number is back.
static func root_trees(world: World) -> Array[Dictionary]:
	var gone: Array[Dictionary] = []
	for b in world.buildings.duplicate():
		if b["type"] == "trees":
			gone.append(world.remove_at(b["tiles"][0]))
			world.plant(b["tiles"][0])
	return gone


## The squads in training back to their barracks. Call after restore().
static func restore_training(d: Dictionary, army: Army, world: World) -> void:
	army.training.clear()
	for row in d.get("training", []):  # older saves have none
		army.training.append({"at": world.buildings[int(row["at"])], "kind": row["kind"], "left": float(row["left"])})


## Packed ZSTD+base64, or the old one-character-per-tile string. Same tile order as pack: for h in world.terrain.
static func _restore_terrain(t: String, world: World) -> void:
	var raw := _unpack(t, world.terrain.size())
	var i := 0
	for h in world.terrain:
		world.terrain[h] = raw[i]
		i += 1


## A kind for each of n tiles, or nothing if that is not what the text holds.
static func _unpack(t: String, n: int) -> PackedByteArray:
	var raw := PackedByteArray()
	if t.length() == n and _digits(t):
		raw = t.to_ascii_buffer()
		for i in n:
			raw[i] -= 48
		return raw
	var packed := Marshalls.base64_to_raw(t)
	if not packed.is_empty() and n > 0:
		raw = packed.decompress(n, FileAccess.COMPRESSION_ZSTD)
	return raw if raw.size() == n else PackedByteArray()


static func _digits(t: String) -> bool:
	for i in t.length():
		var c := t.unicode_at(i)
		if c < 48 or c > 54:
			return false
	return true
