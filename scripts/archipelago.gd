extends RefCounted
## Makes the map of a new game (DESIGN.md 3.1 and 3.2): Thera, a Greek archipelago round it that differs from game to
## game, and the Jade isles to the east, Lianhua and Yushan with others round them. Every island gets a plan put together from the same pieces as the hand-made ones
## (IslandMaker.PLANS), is shaped alone on a small world of its own, measured, resized until it has the room its class
## promises, and only then set into the sea. The same choices always give the same map.
## Use it with `const Archipelago := preload("res://scripts/archipelago.gd")`.

const VERSION := 6  # goes into the saves: when islands come out differently than before, raise it
const OLDER := [2, 3, 4, 5]  # makers whose maps still come out as they did, for the saves: 2 and 3 had only the two hand-made Jade isles, 4 some goods on one island only, 5 no World.SITES
const TRIES := 6    # plans an island may use up before it falls back on a hand-made one
const SHAPES := ["ring", "crescent", "star", "chain", "scattered", "center"]  # how the large islands lie, Thera among them
const SITE_GAP := 16 # tiles of open sea a site wants round it: twice that before a start, six times to the next site
const EDGE := 12    # tiles of open sea round the whole map
const LARGE := 0
const MEDIUM := 1
const SMALL := 2
const CLASSES := ["large", "medium", "small"]
const ROOM := [0.4, 0.5, 0.52]  # buildable tiles to the square of the radius, as a first guess
const FALLBACK := ["Naxos", "Melos", "Skyros"]
const FALLBACK_EAST := ["Lianhua", "Yushan", "Skyros"]
## What the Jade isles are like, by class (_plan_east). They are dealt out one after the other, so a map has few twins.
const KINDS_EAST := [["terraces", "karst", "spine", "horseshoe"], ["lowland", "volcano", "neck", "karst"], ["pillars", "sands", "islet"]]
const SKETCH := [1.0, 1.0, 1.0]  # how far the farthest coast of an island is off, to its radius: for sketch()
const SKETCH_HAND := {"Thera": 150.0, "Lianhua": 110.0, "Yushan": 90.0}
const CROPS := ["grain", "olives", "flax", "grapes", "wool"]
const STAPLES := ["grain", "olives", "flax"]
const ORES := ["copper", "tin", "marble"]
const NAMES := ["Paros", "Andros", "Ios", "Siphnos", "Seriphos", "Keos", "Kythnos", "Tenos", "Delos", "Syros", "Amorgos",
	"Pholegandros", "Sikinos", "Kimolos", "Astypalaia", "Leros", "Patmos", "Kos", "Nisyros", "Syme", "Samos", "Ikaros", "Chios",
	"Lesbos", "Lemnos", "Thasos", "Skiathos", "Peparethos", "Aigina", "Salamis", "Gyaros", "Ithaka", "Zakynthos", "Naxos",
	"Melos", "Skyros", "Anaphe", "Kythos", "Imbros", "Tenedos", "Karpathos", "Kasos", "Telos", "Kalymnos", "Psara", "Hydrea",
	"Poros", "Leukas", "Kephallenia", "Samothrake", "Ikos", "Donoussa", "Herakleia", "Oliaros", "Rheneia", "Lebinthos"]
const NAMES_EAST := ["Penglai", "Yingzhou", "Fangzhang", "Taohua", "Longya", "Baisha", "Qingyun", "Yunwu", "Luming", "Songfeng",
	"Meihua", "Guishan", "Yueya", "Jinsha", "Hupo", "Zhenzhu", "Shuanglong", "Cuiping", "Fenghuang", "Haitang", "Lanting",
	"Zhuyu", "Heming", "Yulong"]
const CROPS_EAST := ["rice", "incense", "mulberry", "lacquer"]
const STAPLES_EAST := ["rice", "incense", "mulberry"]
const ORES_EAST := ["jade", "tin"]


## Fills the world with the map these choices give: {seed, size, island_size, fertile, variety, shape}: the
## four in the middle 0 to 2, shape one of SHAPES by number.
static func make(w: World, map: Dictionary) -> void:
	var r := World.rules()
	w.coast = 1 if int(map.get("maker", VERSION)) < 3 else 2  # maps from before keep their shores
	var seed_ := int(map["seed"])
	var got := {}
	if _maker and World.map_of(map) == _making:
		got = _finish()
	elif _kept.get("map", {}) == World.map_of(map):
		got = _kept
	stop()  # another one would only take the time away
	if got.is_empty():
		got = _shape_all(map, w.types)
	var jobs: Array[Dictionary] = got["jobs"]
	var size: Vector2i = got["size"]
	w.fill(size.x, size.y, World.T.DEEP)
	w.map_seed = seed_
	w.island.clear()
	w.islands = []
	w.summits.clear()
	w.stacks.clear()
	for k in IslandMaker.FIELDS:
		var a := PackedFloat32Array()
		a.resize(size.x * size.y)
		a.fill({"coast": -40.0, "high1": -40.0, "high2": -40.0, "wood": -1.0, "ramp1": IslandMaker.CLIFF_EDGE, "ramp2": IslandMaker.CLIFF_EDGE}.get(k, 0.0))
		w.fields[k] = a
	for j in jobs:
		_stamp(w, j)
	_fertile(w, jobs, seed_, map, r)


## The longest part: every island shaped, and its place in the sea found. {map, jobs, size}, or {} if it was dropped.
static func _shape_all(map: Dictionary, types: Dictionary) -> Dictionary:
	var r := World.rules()
	var rng := RandomNumberGenerator.new()
	var jobs := _jobs(map, rng)
	for j in jobs:
		j["coast"] = 1 if int(map.get("maker", VERSION)) < 3 else 2
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		if not _drop:
			_shape(jobs[i], types), jobs.size()))
	if _drop:
		return {}
	var size := _place(jobs, rng, SHAPES[int(map.get("shape", 0))], r.get_value("islands", "spread")[int(map["variety"])], float(r.get_value("islands", "gap")) * Tile.SIZE, float(r.get_value("islands", "sea_spread")))
	if int(map.get("maker", VERSION)) > 5:
		_add_sites(jobs, map, Vector2(size) * Tile.SIZE, types)
	return {"map": World.map_of(map), "jobs": jobs, "size": size}


# --- ahead of time, while the player still chooses ------------------------------------------

static var _maker: Thread    # shapes the islands of _making
static var _making := {}
static var _kept := {}       # what it made: make() takes it, so that nothing is done twice
static var _drop := false    # nobody wants what is being made


## Starts shaping the islands of these choices in the background, instead of any others.
static func begin(map: Dictionary) -> void:
	stop()
	_making = World.map_of(map)
	_maker = Thread.new()
	_maker.start(func() -> Dictionary:
		var w := World.new()
		w.load_types()
		return _shape_all(_making, w.types))


## The true chart of the islands of these choices, in the form of sketch(), or {} while it isn't ready.
static func chart(map: Dictionary) -> Dictionary:
	if _maker and not _maker.is_alive():
		_finish()
	if _kept.get("map", {}) != World.map_of(map) or map.is_empty():
		return {}
	var isles := []
	for j: Dictionary in _kept["jobs"]:
		if not j.has("post"):
			var isle: Dictionary = j["isle"]
			isles.append({"name": isle["name"], "at": j["at"], "r": isle["radius"] * 0.82, "class": World.class_of(isle), "east": isle["region"] == "east", "start": World.can_start(isle)})
	return {"size": Vector2(_kept["size"]) * Tile.SIZE, "isles": isles}


static func is_making(map: Dictionary) -> bool:
	return _maker != null and _making == World.map_of(map)


static func _finish() -> Dictionary:
	_kept = _maker.wait_to_finish()
	_maker = null
	return _kept


## Forgets what was made ahead, and ends what is being made.
static func stop() -> void:
	if _maker:
		_drop = true
		_finish()
		_drop = false
	_kept = {}


## What is to be made: the three hand-made islands as they are, the others by class, the fort last.
static func _jobs(map: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var r := World.rules()
	var of := func(key: String, pick: String) -> float: return r.get_value("islands", key)[int(map[pick])]
	var seed_ := int(map["seed"])
	rng.seed = hash([seed_, "archipelago"])
	var names := NAMES.duplicate()
	for k in range(names.size() - 1, 0, -1):
		var n := rng.randi_range(0, k)
		var t: String = names[k]
		names[k] = names[n]
		names[n] = t

	var jobs: Array[Dictionary] = []
	jobs.append(_by_hand("Thera", 0))
	var spread: float = of.call("spread", "variety")
	for c in 3:
		var range_: Array = r.get_value("islands", CLASSES[c] + "_tiles")
		for k in int(of.call(CLASSES[c], "size")):
			var mid: float = (range_[0] + range_[1]) * 0.5
			var half: float = (range_[1] - range_[0]) * 0.5
			var tiles := maxf(mid + rng.randf_range(-1.0, 1.0) * half * minf(spread, 1.0), range_[0]) * float(of.call("size_factor", "island_size"))
			jobs.append({"class": c, "tiles": tiles, "seed": hash([seed_, jobs.size()]), "spread": spread,
				"town": r.get_value("islands", "town_room") if c == LARGE else 0.0,
				"isle": {"name": names.pop_back(), "region": "west", "fertility": [], "class": c}})
	for east: Array in [["Lianhua", 3], ["Yushan", 4]]:
		jobs.append(_by_hand(east[0], east[1]))
	if int(map.get("maker", VERSION)) > 3:
		_jobs_east(jobs, map, spread)
	var post: Dictionary = World.OUTPOSTS[0].duplicate()
	jobs.append({"post": post, "isle": {}})
	return jobs


## The Jade isles that differ from game to game. With dice of their own, so the Greek side doesn't change with them.
static func _jobs_east(jobs: Array[Dictionary], map: Dictionary, spread: float) -> void:
	var r := World.rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(map["seed"]), "jade"])
	var names := _shuffled(NAMES_EAST, rng)
	for c in 3:
		var range_: Array = r.get_value("islands", CLASSES[c] + "_tiles")
		var kinds := []
		for k in int(r.get_value("islands", "jade_" + CLASSES[c])[int(map["size"])]):
			if kinds.is_empty():
				kinds = _shuffled(KINDS_EAST[c], rng)
			var mid: float = (range_[0] + range_[1]) * 0.5
			var half: float = (range_[1] - range_[0]) * 0.5
			var tiles := maxf(mid + rng.randf_range(-1.0, 1.0) * half * minf(spread, 1.0), range_[0]) * float(r.get_value("islands", "size_factor")[int(map["island_size"])])
			jobs.append({"class": c, "tiles": tiles, "seed": hash([int(map["seed"]), "jade", c, k]), "spread": spread, "kind": kinds.pop_back(),
				"town": r.get_value("islands", "town_room") if c == LARGE else 0.0,
				"isle": {"name": names.pop_back(), "region": "east", "fertility": [], "class": c}})


static func _shuffled(from: Array, rng: RandomNumberGenerator) -> Array:
	var out := from.duplicate()
	for k in range(out.size() - 1, 0, -1):
		var n := rng.randi_range(0, k)
		var t: Variant = out[k]
		out[k] = out[n]
		out[n] = t
	return out


## Roughly the map that make() would give, at once, for the New game page: {size, isles: [{name, at, r, class, east, start}]}, in the
## units of the world. The islands are taken to be round, so the small ones may end up elsewhere.
static func sketch(map: Dictionary) -> Dictionary:
	var r := World.rules()
	var rng := RandomNumberGenerator.new()
	var jobs := _jobs(map, rng)
	for j in jobs:
		if j.has("post"):
			j["r"] = (j["post"]["half"] as Vector2).length()
		elif j.has("index"):
			j["r"] = SKETCH_HAND[j["isle"]["name"]]
		else:
			j["r"] = sqrt(j["tiles"] / ROOM[j["class"]]) * SKETCH[j["class"]]
	var size := _place(jobs, rng, SHAPES[int(map.get("shape", 0))], r.get_value("islands", "spread")[int(map["variety"])], float(r.get_value("islands", "gap")) * Tile.SIZE, float(r.get_value("islands", "sea_spread")))
	var isles := []
	for j in jobs:
		if not j.has("post"):
			isles.append({"name": j["isle"]["name"], "at": j["at"], "r": j["r"], "class": j.get("class", LARGE), "east": j["isle"]["region"] == "east", "start": World.can_start(j["isle"])})
	return {"size": Vector2(size) * Tile.SIZE, "isles": isles}


static func _by_hand(name: String, index: int) -> Dictionary:
	for isle: Dictionary in World.ISLANDS:
		if isle["name"] == name:
			return {"isle": isle.duplicate(true), "index": index}
	return {}


# --- one island --------------------------------------------------------------------------

## Makes the small world of one job: j["world"], with the island's middle at j["mid"] and its farthest coast j["r"] off.
static func _shape(j: Dictionary, types: Dictionary) -> void:
	if j.has("post"):
		j["mid"] = Vector2(24, 24) * Tile.SIZE
		j["post"]["center"] = j["mid"]
		var sw := _world(48, 48, types)
		sw.coast = j["coast"]
		sw.posts = [j["post"]]
		IslandMaker.make(sw, j.get("seed", 42))
		j["world"] = sw
		j["r"] = (j["post"]["half"] as Vector2).length()
		return
	var isle: Dictionary = j["isle"]
	if j.has("index"):  # hand-made: on the same noise as on the fixed map, so it looks the same
		var shape: Dictionary = IslandMaker.PLANS[isle["name"]]
		isle["dice"] = 42 * 31 + int(j["index"]) * 101
		_try(j, isle, shape, isle["radius"], 42, types, isle["center"])
		return
	var rng := RandomNumberGenerator.new()
	for attempt in TRIES + 1:
		var s := hash([j["seed"], attempt])
		rng.seed = s
		var shape: Dictionary
		if attempt == TRIES:
			shape = IslandMaker.PLANS[(FALLBACK_EAST if j.has("kind") else FALLBACK)[j["class"]]]
		elif j.has("kind"):
			shape = _plan_east(j["class"], j["kind"], rng, j["spread"])
		else:
			shape = _plan(j["class"], rng, j["spread"])
		var radius := sqrt(j["tiles"] / ROOM[j["class"]])
		isle["dice"] = absi(s) % 1000000
		for resize in 4:
			_try(j, isle, shape, radius, isle["dice"], types)
			var got: float = maxf(j["got"], 1.0)
			if absf(got / j["tiles"] - 1.0) < 0.05:
				break
			radius *= sqrt(j["tiles"] / got)
		IslandMaker._rivers(j["world"], 0, isle["dice"])  # only now: finding their way takes longer than all the rest
		j["attempts"] = attempt + 1
		if absf(j["got"] / j["tiles"] - 1.0) < 0.1 and IslandMaker.problems(j["world"], 0, Sea.new(j["world"]), j["class"] < SMALL, j["town"]).is_empty():
			return


static func _try(j: Dictionary, isle: Dictionary, shape: Dictionary, radius: float, seed_: int, types: Dictionary, on_noise := Vector2.INF) -> void:
	var half := ceili((radius * IslandMaker.COAST * float(shape["size"]) * 1.45 * float(shape.get("stretch", [1.0])[0]) + IslandMaker.MARGIN) / Tile.SIZE) + 4
	var mid := Vector2(half, half) * Tile.SIZE
	if on_noise != Vector2.INF:  # the same fraction of a tile, and the noise read where the island lies on the fixed map
		mid += on_noise.posmod(Tile.SIZE)
	isle["plan"] = shape
	isle["radius"] = radius
	isle["center"] = mid
	var sw := _world(half * 2 + 2, half * 2 + 2, types)
	sw.coast = j["coast"]
	sw.islands = [isle]
	if on_noise != Vector2.INF:
		sw.noise_from = on_noise - mid
	IslandMaker.make(sw, seed_, on_noise != Vector2.INF)
	var open := 0
	var far := 0.0
	for h: Vector2i in sw.island:
		if sw.terrain[h] in World.BUILDABLE:
			open += 1
		if not sw.stacks.has(h):
			far = maxf(far, Tile.to_plane(h).distance_squared_to(mid))
	j["world"] = sw
	j["mid"] = mid
	j["r"] = sqrt(far)
	j["got"] = float(open)


static func _world(cols: int, rows: int, types: Dictionary) -> World:
	var sw := World.new()
	sw.types = types
	sw.fill(cols, rows, World.T.DEEP)
	sw.island.clear()
	sw.islands = []
	return sw


# --- plans -------------------------------------------------------------------------------

## A new plan for an island of a class, in the terms of IslandMaker.PLANS. Its harbour is always bay 0, with the town's
## plain behind it, and the high ground stands on the far side.
static func _plan(c: int, rng: RandomNumberGenerator, spread: float) -> Dictionary:
	var u := func(a: float, b: float) -> float: return (a + b) * 0.5 + rng.randf_range(-0.5, 0.5) * (b - a) * minf(spread, 1.25)
	var a0 := rng.randf_range(0.0, 360.0)
	var back := a0 + 180.0
	var kind: String
	match c:
		LARGE: kind = ["highland", "highland", "highland", "twin", "twin", "twin", "crescent", "long", "long"][rng.randi() % 9]
		MEDIUM: kind = ["gentle", "gentle", "crescent", "highland", "long"][rng.randi() % 5]
		_: kind = ["fortress", "rock", "rock"][rng.randi() % 3]
	var bays := [[a0, u.call(0.32, 0.4), u.call(0.38, 0.48)]]
	if kind == "crescent":
		bays = [[a0, u.call(0.4, 0.5), u.call(0.7, 0.9)]]
	elif kind == "twin":
		bays.append([a0 + rng.randf_range(110.0, 190.0) * [-1, 1][rng.randi() % 2], u.call(0.24, 0.34), u.call(0.34, 0.5)])
	for k in 2 if c == LARGE else 1 if c == MEDIUM and kind != "crescent" and rng.randf() < 0.6 else 0:
		var a := a0 + rng.randf_range(70.0, 290.0)
		if _apart(a, bays) > 68.0:
			bays.append([a, u.call(0.2, 0.28), u.call(0.24, 0.36)])

	var capes := []
	if kind == "long":  # drawn out to both sides of the harbour
		capes = [[a0 + u.call(72.0, 100.0), u.call(0.5, 0.62), u.call(0.3, 0.42)], [a0 - u.call(72.0, 100.0), u.call(0.5, 0.62), u.call(0.3, 0.42)]]
	elif kind == "crescent":  # the horns of the crescent
		capes = [[a0 + 52.0, 0.26, 0.22], [a0 - 52.0, 0.26, 0.22]]
	for k in rng.randi_range(4, 6) if c == LARGE else 3 if c == MEDIUM else 2:
		var a := rng.randf_range(0.0, 360.0)
		if _apart(a, bays) > 36.0 and (capes.is_empty() or _apart(a, capes) > 40.0):
			capes.append([a, u.call(0.2, 0.3), u.call(0.1, 0.2)])

	# drawn out: a long island across its harbour, the others a little in any direction
	var stretch: float = u.call(1.28, 1.48) if kind == "long" else u.call(1.05, 1.24)
	var along: float = a0 + 90.0 + u.call(-20.0, 20.0) if kind == "long" else rng.randf_range(0.0, 180.0)

	# cliffs in the widest stretches of coast between the bays
	var stretches := []
	var at := bays.map(func(b: Array) -> float: return fposmod(b[0], 360.0))
	at.sort()
	var keep := 28.0 if c == SMALL else 44.0
	for k in at.size():
		var from: float = at[k] + keep
		var to: float = (at[k + 1] if k + 1 < at.size() else at[0] + 360.0) - keep
		if to - from > 40.0:
			stretches.append([from, to])
	stretches.sort_custom(func(a: Array, b: Array) -> bool: return a[1] - a[0] > b[1] - b[0])
	var cliffs := []
	for s: Array in stretches.slice(0, 1 if kind == "gentle" else 2):
		var long := minf(s[1] - s[0], [150.0, 120.0 if kind != "gentle" else 70.0, 300.0 if kind == "fortress" else 170.0][c]) * rng.randf_range(0.75, 1.0)
		var from := rng.randf_range(s[0], s[1] - long)
		cliffs.append([from, from + long])

	var high := []
	var peaks := []
	var rivers := []
	var open := []
	var dir: float = back + u.call(-40.0, 40.0)
	match c:
		LARGE:
			var far: float = u.call(0.2, 0.36)
			var mid := IslandMaker._at(dir, far)
			var turn: float = dir + 90.0 + u.call(-25.0, 25.0)  # it lies across the island, behind the town
			var wide: float = u.call(0.52, 0.74)
			var tall: float = u.call(0.34, 0.5)
			var town := a0 - turn  # the way up from the harbour
			high.append([mid.x, mid.y, wide, tall, turn, 1, [town, town + u.call(60.0, 110.0), town - u.call(60.0, 110.0)]])
			if rng.randf() < 0.6:
				var up := IslandMaker._at(dir, far + 0.08)
				high.append([up.x, up.y, wide * 0.62, tall * 0.6, turn, 2, [town + u.call(-30.0, 30.0), town + 150.0]])
			for k in rng.randi_range(2, 3):  # tablelands of their own, round the plain
				var side: float = a0 + [-1, 1][k % 2] * rng.randf_range(52.0, 118.0)
				if _apart(side, bays) > 34.0:
					var p := IslandMaker._at(side, u.call(0.52, 0.72))
					var w: float = u.call(0.17, 0.26)
					var t: float = u.call(0.14, 0.2)
					var lies := rng.randf_range(0.0, 180.0)
					high.append([p.x, p.y, w, t, lies, 1, [rng.randf_range(0.0, 360.0), rng.randf_range(0.0, 360.0)]])
					if rng.randf() < 0.35:  # stepped
						high.append([p.x, p.y, w * 0.6, t * 0.6, lies, 2, [rng.randf_range(0.0, 360.0)]])
			var top := IslandMaker._at(dir, far + u.call(0.1, 0.24))
			peaks.append([top.x, top.y, u.call(0.24, 0.36), u.call(0.15, 0.24), turn, u.call(10.0, 14.0)])
			for k in rng.randi_range(2, 4):
				var p := IslandMaker._at(dir + [-1, 1][k % 2] * u.call(30.0, 105.0), u.call(0.45, 0.7))
				peaks.append([p.x, p.y, u.call(0.13, 0.22), u.call(0.11, 0.16), rng.randf_range(0.0, 180.0), u.call(5.5, 9.0)])
			for k in rng.randi_range(1, 2) if kind != "crescent" else 0:
				var from := mid + IslandMaker._at(turn, wide * [0.35, -0.4][k])
				rivers.append([from.x, from.y, mini(k, bays.size() - 1), u.call(0.75, 1.0)])
			if rivers.size() == 2 and rivers[1][2] == 0:
				rivers.pop_back()
			var plain := IslandMaker._at(a0, u.call(0.18, 0.3))
			open.append([plain.x, plain.y, u.call(0.34, 0.42)])
		MEDIUM:
			var far: float = u.call(0.3, 0.44)
			var mid := IslandMaker._at(dir, far)
			var turn: float = dir + 90.0 + u.call(-25.0, 25.0)
			high.append([mid.x, mid.y, u.call(0.42, 0.62), u.call(0.32, 0.42), turn, 1, [a0 - turn, a0 - turn + u.call(70.0, 120.0)]])
			var top := IslandMaker._at(dir, far + 0.14)
			peaks.append([top.x, top.y, u.call(0.22, 0.34), u.call(0.15, 0.2), turn, u.call(4.8, 6.0) if kind == "gentle" else u.call(6.0, 8.5)])
			if kind != "crescent" and rng.randf() < 0.3:
				rivers.append([mid.x, mid.y, 0, 0.7])
			var plain := IslandMaker._at(back if kind == "crescent" else a0, 0.1)
			open.append([plain.x, plain.y, u.call(0.32, 0.42)])
		_:
			var far: float = u.call(0.18, 0.3)
			var mid := IslandMaker._at(dir, far)
			var turn: float = dir + 90.0
			var big := 1.0 if kind == "fortress" else 0.72
			high.append([mid.x, mid.y, u.call(0.6, 0.76) * big, u.call(0.5, 0.6) * big, turn, 1, [a0 - turn, a0 - turn + 50.0]])
			var top := IslandMaker._at(dir, far + 0.26)
			peaks.append([top.x, top.y, u.call(0.24, 0.34), u.call(0.18, 0.24), turn, u.call(5.5, 7.0)])
			var plain := IslandMaker._at(a0, 0.14)
			open.append([plain.x, plain.y, u.call(0.38, 0.46)])
	return {"size": 1.1, "bays": bays, "capes": capes, "cliffs": cliffs, "high": high, "peaks": peaks, "rivers": rivers, "open": open, "kind": kind,
		"stretch": [stretch, along], "bend": u.call(0.17, 0.27), "ragged": u.call(1.1, 2.1)}


## The same for a Jade isle of one of KINDS_EAST. Wet, wide plains and steep rock right beside them, as in the south of
## China: pillars like those along the Li river stand in and round most of them.
static func _plan_east(c: int, kind: String, rng: RandomNumberGenerator, spread: float) -> Dictionary:
	var u := func(a: float, b: float) -> float: return (a + b) * 0.5 + rng.randf_range(-0.5, 0.5) * (b - a) * minf(spread, 1.25)
	var a0 := rng.randf_range(0.0, 360.0)
	var back := a0 + 180.0
	var turn: float = a0 + 90.0 + u.call(-16.0, 16.0)  # across the harbour
	var hand: int = [-1, 1][rng.randi() % 2]
	var bays := [[a0, u.call(0.32, 0.4), u.call(0.38, 0.48)]]
	var capes := []
	var cliffs := []
	var high := []
	var peaks := []
	var towers := []
	var rivers := []
	var stretch := [u.call(1.04, 1.2), rng.randf_range(0.0, 180.0)]
	var ragged: float = u.call(1.0, 1.8)
	var plain := IslandMaker._at(a0, u.call(0.18, 0.28))
	var open := [[plain.x, plain.y, u.call(0.34, 0.42)]]
	var pillars := func(angle: float, d: float, wide: float, deep: float) -> void:
		var p := IslandMaker._at(angle, d)
		towers.append([p.x, p.y, wide, deep])
	match kind:
		"terraces":  # a great mountain; the land climbs to it in steps, and a river comes down through the rice
			bays.append([a0 + hand * u.call(95.0, 135.0), u.call(0.22, 0.3), u.call(0.28, 0.38)])
			var mid := IslandMaker._at(back, u.call(0.22, 0.32))
			var wide: float = u.call(0.62, 0.74)
			var tall: float = u.call(0.42, 0.5)
			high.append([mid.x, mid.y, wide, tall, turn, 1, [a0 - turn, a0 - turn + 75.0, a0 - turn - 75.0]])
			var up := IslandMaker._at(back, u.call(0.34, 0.4))
			high.append([up.x, up.y, wide * 0.66, tall * 0.62, turn, 2, [a0 - turn + hand * 35.0, a0 - turn + 160.0]])
			for s: int in [-1, 1]:  # more steps, down both sides
				var p := IslandMaker._at(a0 + s * u.call(72.0, 96.0), u.call(0.56, 0.68))
				if _apart(a0 + s * 84.0, bays) > 24.0:
					var w: float = u.call(0.19, 0.25)
					high.append([p.x, p.y, w, w * 0.8, turn, 1, [rng.randf_range(0.0, 360.0), rng.randf_range(0.0, 360.0)]])
					high.append([p.x, p.y, w * 0.6, w * 0.48, turn, 2, [rng.randf_range(0.0, 360.0)]])
			var top := IslandMaker._at(back, u.call(0.42, 0.5))
			peaks.append([top.x, top.y, u.call(0.26, 0.34), u.call(0.17, 0.23), turn, u.call(13.0, 16.0)])
			peaks.append([top.x + cos(deg_to_rad(turn)) * 0.34, top.y + sin(deg_to_rad(turn)) * 0.34, 0.16, 0.13, turn, u.call(7.0, 9.5)])
			rivers.append([mid.x, mid.y, 0, 1.0])
			var second := mid + IslandMaker._at(turn, wide * 0.4 * (1.0 if _apart(turn, [bays[1]]) < 90.0 else -1.0))
			rivers.append([second.x, second.y, 1, 0.75])
			cliffs = [[back - 60.0, back + 40.0]]
			pillars.call(a0 - hand * u.call(48.0, 62.0), 0.66, 0.16, 0.11)
		"karst":  # a flat wet plain with groups of pillars standing in it, as on Lianhua
			if c == LARGE:
				bays.append([a0 + hand * u.call(100.0, 150.0), u.call(0.24, 0.32), u.call(0.3, 0.4)])
			var mid := IslandMaker._at(back + hand * u.call(-40.0, -15.0), u.call(0.48, 0.56))
			high.append([mid.x, mid.y, u.call(0.38, 0.46), u.call(0.28, 0.34), turn, 1, [a0 - turn, a0 - turn + 70.0]])
			peaks.append([mid.x * 1.2, mid.y * 1.2, u.call(0.24, 0.3), 0.18, turn, u.call(7.0, 9.0)])
			var n := 4 if c == LARGE else 2
			var from: float = a0 + 62.0
			for k in n:
				var a: float = from + (236.0 / (n - 1)) * k + u.call(-14.0, 14.0)
				if _apart(a, bays) > 30.0:
					pillars.call(a, u.call(0.54, 0.7), u.call(0.22, 0.28) * (1.0 if c == LARGE else 1.35), u.call(0.15, 0.2) * (1.0 if c == LARGE else 1.35))
			rivers.append([mid.x * 0.9, mid.y * 0.9, 0, 1.0 if c == LARGE else 0.7])
			if c == LARGE:
				rivers.append([mid.x * 0.9 - 0.08, mid.y * 0.9, 1, 0.8])
			cliffs = [[back - 25.0, back + 35.0]]
		"spine":  # long and narrow, with one ridge from end to end, plains to both sides
			stretch = [u.call(1.42, 1.58), turn]
			bays.append([back + u.call(-16.0, 16.0), u.call(0.26, 0.32), u.call(0.24, 0.32)])
			var off := IslandMaker._at(back, u.call(0.2, 0.28))
			high.append([off.x, off.y, u.call(0.74, 0.84), u.call(0.24, 0.29), turn, 1, [a0 - turn, a0 - turn + 45.0, a0 - turn - 45.0, a0 - turn + 180.0]])
			for k in 5:
				var p := off + IslandMaker._at(turn, (k - 2) * 0.33) + IslandMaker._at(back, u.call(-0.04, 0.04))
				peaks.append([p.x, p.y, u.call(0.14, 0.2), u.call(0.12, 0.16), turn, u.call(11.0, 14.0) if k == 2 else u.call(6.5, 10.5)])
			rivers.append([off.x * 0.6 + cos(deg_to_rad(turn)) * 0.2, off.y * 0.6 + sin(deg_to_rad(turn)) * 0.2, 0, 0.9])
			for s: int in [-1, 1]:
				cliffs.append([turn + 90.0 + s * 90.0 - 24.0, turn + 90.0 + s * 90.0 + 24.0])
			pillars.call(turn, 0.86, 0.15, 0.13)
		"horseshoe":  # a drowned valley: hills all round a deep, quiet bay
			bays = [[a0, u.call(0.42, 0.5), u.call(0.86, 1.0)]]
			for s: int in [-1, 1]:
				capes.append([a0 + s * u.call(46.0, 56.0), u.call(0.28, 0.34), u.call(0.24, 0.32)])
				var p := IslandMaker._at(back - s * u.call(76.0, 92.0), u.call(0.6, 0.68))
				high.append([p.x, p.y, u.call(0.22, 0.27), u.call(0.17, 0.2), a0, 1, [rng.randf_range(0.0, 360.0), rng.randf_range(0.0, 360.0)]])
				peaks.append([p.x * 1.14, p.y * 1.14, 0.17, 0.13, a0, u.call(6.0, 9.0)])
			var mid := IslandMaker._at(back, u.call(0.54, 0.62))
			high.append([mid.x, mid.y, u.call(0.46, 0.56), u.call(0.25, 0.3), turn, 1, [a0 - turn, a0 - turn + 60.0]])
			peaks.append([mid.x * 1.14, mid.y * 1.14, u.call(0.28, 0.36), 0.16, turn, u.call(10.0, 13.0)])
			rivers.append([mid.x * 0.9, mid.y * 0.9, 0, 0.9])
			pillars.call(a0 + hand * 50.0, 0.94, 0.17, 0.13)
			cliffs = [[back - 70.0, back - 15.0], [back + 25.0, back + 75.0]]
			var in_ := IslandMaker._at(back, 0.22)
			open = [[in_.x, in_.y, 0.36]]
		"lowland":  # hardly over the sea: rice as far as one sees, and one knot of hills
			bays.append([a0 + hand * u.call(110.0, 170.0), u.call(0.24, 0.3), u.call(0.24, 0.32)])
			var mid := IslandMaker._at(back - hand * u.call(20.0, 45.0), u.call(0.5, 0.58))
			high.append([mid.x, mid.y, u.call(0.32, 0.38), u.call(0.26, 0.3), turn, 1, [a0 - turn, a0 - turn + 80.0]])
			peaks.append([mid.x * 1.12, mid.y * 1.12, u.call(0.2, 0.26), 0.17, turn, u.call(6.5, 8.5)])
			rivers.append([mid.x * 0.85, mid.y * 0.85, 0, 0.8])
			pillars.call(a0 - hand * u.call(66.0, 88.0), 0.68, 0.27, 0.21)
			open = [[plain.x * 0.6, plain.y * 0.6, 0.5]]
		"volcano":  # one cone in the middle with its crater, green slopes down to the beach on every side
			var mid := IslandMaker._at(back, u.call(0.16, 0.24))
			high.append([mid.x, mid.y, u.call(0.5, 0.56), u.call(0.46, 0.52), turn, 1, [a0 - turn, a0 - turn + 120.0, a0 - turn - 120.0]])
			high.append([mid.x, mid.y, 0.36, 0.34, turn, 2, [a0 - turn + 60.0]])
			var tall: float = u.call(9.5, 12.0)
			for k in 8:  # the rim, broken down on one side
				var p := mid + IslandMaker._at(k * 45.0 + 10.0, 0.17)
				peaks.append([p.x, p.y, 0.075, 0.06, k * 45.0 + 100.0, tall * (0.55 if k == rng.randi() % 8 else u.call(0.82, 1.0))])
			ragged *= 0.75
			stretch[0] = u.call(1.0, 1.1)
			cliffs = [[back - 30.0, back + 30.0]]
			open = [[cos(deg_to_rad(a0)) * 0.42, sin(deg_to_rad(a0)) * 0.42, 0.34]]
		"neck":  # two islands grown together by a strip of low land, a bay on either side of it
			stretch = [u.call(1.4, 1.52), turn]
			bays = [[a0, u.call(0.34, 0.4), u.call(0.6, 0.7)], [back + u.call(-10.0, 10.0), u.call(0.3, 0.36), u.call(0.52, 0.62)]]
			var one := IslandMaker._at(turn, u.call(0.54, 0.62) * hand)
			var other := -one
			high.append([one.x, one.y, u.call(0.32, 0.38), u.call(0.4, 0.48), turn, 1, [180.0 if hand > 0 else 0.0, a0 - turn]])
			peaks.append([one.x * 1.2, one.y * 1.2, 0.2, u.call(0.24, 0.3), turn, u.call(7.5, 10.5)])
			towers.append([other.x * 1.12, other.y * 1.12, u.call(0.24, 0.3), u.call(0.28, 0.34)])
			open = [[other.x * 0.6, other.y * 0.6, 0.3], [one.x * 0.35, one.y * 0.35, 0.2]]
			cliffs = [[(turn if hand > 0 else turn + 180.0) - 35.0, (turn if hand > 0 else turn + 180.0) + 35.0]]
		"pillars":  # rocks like dragon's teeth all round one beach
			for k in 3:
				pillars.call(back + (k - 1) * u.call(62.0, 78.0), u.call(0.66, 0.74), u.call(0.42, 0.5), u.call(0.3, 0.36))
			cliffs = [[a0 + 50.0, a0 + 310.0]]
			ragged = u.call(1.6, 2.4)
			open = [[plain.x * 0.4, plain.y * 0.4, 0.5]]
		"sands":  # flat and sandy, palms and one rock
			bays.append([back + u.call(-40.0, 40.0), u.call(0.26, 0.34), u.call(0.26, 0.36)])
			var p := IslandMaker._at(turn, 0.56 * hand)
			peaks.append([p.x, p.y, 0.2, 0.16, turn, u.call(4.5, 6.0)])
			stretch = [u.call(1.24, 1.42), turn]
			open = [[-p.x * 0.4, -p.y * 0.4, 0.5]]
		_:  # an islet: a table of rock with a hill on it
			var mid := IslandMaker._at(back, u.call(0.24, 0.32))
			high.append([mid.x, mid.y, u.call(0.52, 0.62), u.call(0.4, 0.46), turn, 1, [a0 - turn, a0 - turn + 55.0]])
			var top := IslandMaker._at(back, u.call(0.5, 0.56))
			peaks.append([top.x, top.y, u.call(0.26, 0.32), 0.2, turn, u.call(6.0, 8.0)])
			cliffs = [[back - 95.0, back + 95.0]]
	for k in rng.randi_range(3, 5) if c == LARGE else 2:
		var a := rng.randf_range(0.0, 360.0)
		if _apart(a, bays) > 38.0 and (capes.is_empty() or _apart(a, capes) > 40.0):
			capes.append([a, u.call(0.2, 0.28), u.call(0.1, 0.18)])
	return {"size": 1.1, "bays": bays, "capes": capes, "cliffs": cliffs, "high": high, "peaks": peaks, "towers": towers, "rivers": rivers, "open": open,
		"kind": kind, "stretch": stretch, "bend": u.call(0.15, 0.24), "ragged": ragged}


## Degrees between an angle and the nearest of some pieces.
static func _apart(a: float, pieces: Array) -> float:
	var best := 180.0
	for b: Array in pieces:
		best = minf(best, absf(rad_to_deg(angle_difference(deg_to_rad(a), deg_to_rad(b[0])))))
	return best


# --- the sea between them ----------------------------------------------------------------

## Gives every job its place (j["at"], the middle in plane units) and returns the size of the map in tiles.
## The map is about square: the Greek islands fill it but for a strip in the east, which the Jade isles have. The large
## islands and Thera take the places of the chosen shape, the others the sea between them. The Jade isles lie scattered.
static func _place(jobs: Array[Dictionary], rng: RandomNumberGenerator, shape: String, spread: float, gap: float, wider: float) -> Vector2i:
	var edge := EDGE * Tile.SIZE
	var thera := jobs[0]
	var post: Dictionary = jobs[-1]
	var second := jobs.find_custom(func(j: Dictionary) -> bool: return j["isle"].get("name", "") == "Lianhua")
	var lianhua := jobs[second]
	var yushan := jobs[second + 1]
	var jade_big: Array[Dictionary] = [lianhua, yushan]
	var jade_rest: Array[Dictionary] = []
	var big: Array[Dictionary] = [thera]
	var rest: Array[Dictionary] = [post]
	for j in jobs:
		if j.has("class") and j["isle"]["region"] == "east":
			(jade_big if j["class"] == LARGE else jade_rest).append(j)
		elif j.has("class"):
			(big if j["class"] == LARGE else rest).append(j)
	if jade_big.size() + jade_rest.size() > 2:
		return _place_both(big, rest, jade_big, jade_rest, thera, post, rng, shape, spread, gap, wider, edge)
	var strip: float = lianhua["r"] * 2.0 + gap * 1.2  # what the Jade isles take of the width
	var area := 0.0
	for j: Dictionary in big + rest:
		area += PI * pow(j["r"] + gap * 0.5, 2.0)
	var side := maxf(strip * 0.5 + sqrt(strip * strip * 0.25 + area / 0.62), (lianhua["r"] + yushan["r"]) * 2.0 + gap + edge * 2.0)
	while true:
		for attempt in 4:
			if _lay_out(big, rest, thera, post, rng, shape, spread, gap, wider, Vector2(side - strip, side), edge):
				var x: float = side - edge - lianhua["r"]
				lianhua["at"] = Vector2(x, edge + lianhua["r"] + (side * 0.5 - edge - lianhua["r"]) * 0.35)
				yushan["at"] = Vector2(x + (lianhua["r"] - yushan["r"]) * rng.randf_range(-0.8, 0.8), side - edge - yushan["r"] - (side * 0.5 - edge - yushan["r"]) * 0.35)
				return Vector2i.ONE * ceili(side / Tile.SIZE)
		side *= 1.02
	return Vector2i.ZERO


## The same with an archipelago on either side: each gets as much of the map's width as its islands need.
static func _place_both(big: Array, rest: Array, jade_big: Array, jade_rest: Array, thera: Dictionary, post: Dictionary, rng: RandomNumberGenerator, shape: String, spread: float, gap: float, wider: float, edge: float) -> Vector2i:
	var area := [0.0, 0.0]
	var widest := 0.0
	for j: Dictionary in big + rest:
		area[0] += PI * pow(j["r"] + gap * 0.5, 2.0)
	for j: Dictionary in jade_big + jade_rest:
		area[1] += PI * pow(j["r"] + gap * 0.5, 2.0)
		widest = maxf(widest, j["r"])
	var side := sqrt((area[0] + area[1]) / 0.62)
	while true:
		var strip := maxf(side * area[1] / (area[0] + area[1]), widest * 2.0 + gap + edge * 2.0)
		for attempt in 6:
			if _lay_out(big, rest, thera, post, rng, shape, spread, gap, wider, Vector2(side - strip, side), edge) \
					and _lay_out(jade_big, jade_rest, jade_big[0], {}, rng, "scattered", spread, gap, wider, Vector2(strip, side), edge):
				for j: Dictionary in jade_big + jade_rest:
					j["at"].x += side - strip
				return Vector2i.ONE * ceili(side / Tile.SIZE)
		side *= 1.02
	return Vector2i.ZERO


## One try at laying the Greek islands out in a sea of `size`. False if one of them found no room.
static func _lay_out(big: Array, rest: Array, thera: Dictionary, post: Dictionary, rng: RandomNumberGenerator, shape: String, spread: float, gap: float, wider: float, size: Vector2, edge: float) -> bool:
	var set_ := []
	var spots := _shape_spots(shape, big.size(), rng)
	var middle := size * 0.5
	for k in big.size():
		var j: Dictionary = big[k]
		var room: Vector2 = size * 0.5 - Vector2.ONE * (edge + j["r"])
		var p := Vector2.INF
		if spots:
			var off := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 0.09 * spread  # no compass drew it
			p = size * 0.5 + (spots[k] + off).clamp(-Vector2.ONE, Vector2.ONE) * room
			if _free(p, j, set_) < gap:
				return false
		elif shape == "center":  # huddled round the middle, home on one side of it
			if j == thera:
				p = middle + Vector2.from_angle(rng.randf() * TAU) * (j["r"] + gap) * rng.randf_range(0.8, 1.1)
			else:
				p = _spot(j, set_, rng, size, edge, gap, 60, func(at: Vector2, _free: float) -> float: return -at.distance_to(middle))
				if p == Vector2.INF:
					return false
		elif j == thera:
			p = Vector2(edge + j["r"] + room.x * 0.25, size.y * 0.5 + room.y * rng.randf_range(-0.5, 0.5))
		else:  # as far from the others as it gets
			p = _spot(j, set_, rng, size, edge, gap, 24, func(_at: Vector2, free: float) -> float: return free)
			if p == Vector2.INF:
				return false
		j["at"] = p
		set_.append(j)
	for j: Dictionary in rest:
		var p: Vector2
		if j == post:  # the fort lies on the way out of home, to the east
			p = _spot(j, set_, rng, size, edge, gap * 0.7, 24, func(at: Vector2, _free: float) -> float:
				return -at.distance_to(thera["at"]) - (0.0 if at.x > thera["at"].x + thera["r"] * 0.6 else 2000.0))
		else:
			p = _spot(j, set_, rng, size, edge, gap * rng.randf_range(1.0, wider), 1, func(_at: Vector2, _free: float) -> float: return 0.0)
		if p == Vector2.INF:
			return false
		j["at"] = p
		set_.append(j)
	return true


## Open water between an island at p and the nearest of those that have their place.
static func _free(p: Vector2, j: Dictionary, set_: Array) -> float:
	var free := INF
	for o: Dictionary in set_:
		free = minf(free, p.distance_to(o["at"]) - o["r"] - j["r"])
	return free


## The best of the first `few` random places with enough water round them, or Vector2.INF.
static func _spot(j: Dictionary, set_: Array, rng: RandomNumberGenerator, size: Vector2, edge: float, gap: float, few: int, worth: Callable) -> Vector2:
	var best := Vector2.INF
	var best_d := -INF
	var keep: float = edge + j["r"]
	for k in 400:
		var p := Vector2(rng.randf_range(keep, size.x - keep), rng.randf_range(keep, size.y - keep))
		var free := _free(p, j, set_)
		if free < gap:
			continue
		var d: float = worth.call(p, free)
		if d > best_d:
			best = p
			best_d = d
		few -= 1
		if few <= 0:
			break
	return best


## Where the large islands of a shape lie, -1 to 1 across the Greek sea each way; the first is Thera's place. Empty:
## scattered and center, which look for their places one by one. Every map turns or mirrors its shape a little differently.
static func _shape_spots(shape: String, n: int, rng: RandomNumberGenerator) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var turn := rng.randf_range(-0.3, 0.3)
	match shape:
		"ring":
			for k in n:
				out.append(Vector2.from_angle(PI + turn + k * TAU / n))
		"star":  # home in the middle
			out.append(Vector2.ZERO)
			for k in n - 1:
				out.append(Vector2.from_angle(PI * 0.75 + turn * 0.6 + k * TAU / (n - 1)) * 1.15)
		"crescent":  # open to the east, home in the middle of the bow
			for k in n:
				var step := (k + 1) / 2 * (1 if k % 2 else -1)
				var a := PI + step * deg_to_rad(250.0) / (n - 1)
				out.append(Vector2(cos(a) * 1.05 + 0.05, sin(a)))
		"chain":  # from the south-west to the north-east, swinging a little
			for k in n:
				var t := -1.0 + 2.0 * k / (n - 1)
				out.append(Vector2(t, -t) + Vector2(0.5, 0.5) * sin(t * PI) * 0.45)
	if rng.randf() < 0.5:
		for k in out.size():
			out[k].y = -out[k].y
	return out


## The World.SITES, put into the sea when the islands lie in it already, so those don't change with them: on the Greek side or
## between the two, clear of every coast and not off one where somebody may begin, and from all of those as equally far as it goes.
static func _add_sites(jobs: Array[Dictionary], map: Dictionary, size: Vector2, types: Dictionary) -> void:
	var r := World.rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(map["seed"]), "sites"])
	var jade: float = jobs.filter(func(j: Dictionary) -> bool: return j["isle"].get("region") == "east").reduce(func(x: float, j: Dictionary) -> float: return minf(x, j["at"].x - j["r"]), size.x)
	var starts := jobs.filter(func(j: Dictionary) -> bool: return j["isle"].has("name") and World.can_start(j["isle"]))
	var new: Array[Dictionary] = []
	for kind: String in World.SITES:
		for n in int(r.get_value("places", "lighthouses")[int(map["size"])]) if kind == "lighthouse" else 1:
			var j := {"post": World.site(kind, n), "isle": {}, "coast": jobs[0]["coast"], "seed": rng.randi() % 1000}
			_shape(j, types)
			var near: float = SITE_GAP * Tile.SIZE
			while not j.has("at"):
				var best := INF
				for k in 1500:
					var p := Vector2(rng.randf_range(0.0, jade), rng.randf_range(0.0, size.y))
					var off: float = minf(minf(p.x, p.y), size.y - p.y) - j["r"]
					if off < minf(near, EDGE * Tile.SIZE) or _free(p, j, jobs) < near or _free(p, j, starts) < near * 2.0 or _free(p, j, new) < near * 6.0:
						continue
					var ways := starts.map(func(s: Dictionary) -> float: return p.distance_to(s["at"]))
					var worth: float = ways.max() - ways.min()
					if worth < best:
						best = worth
						j["at"] = p
				near *= 0.85  # a narrow sea
			new.append(j)
	jobs.append_array(new)


## Sets a job's small world into the big one.
static func _stamp(w: World, j: Dictionary) -> void:
	var sw: World = j["world"]
	var off := Vector2i(((j["at"] - j["mid"]) / Tile.SIZE).round())
	var by := Vector2(off) * Tile.SIZE
	var index := w.islands.size()
	var coast: PackedFloat32Array = sw.fields["coast"]
	var cells := PackedInt32Array()  # from, to: pairs of places in the two grids
	for y in range(maxi(0, -off.y), mini(sw.rows, w.rows - off.y)):
		for x in range(maxi(0, -off.x), mini(sw.cols, w.cols - off.x)):
			var k := y * sw.cols + x
			if coast[k] > -IslandMaker.MARGIN:
				cells.append(k)
				cells.append((y + off.y) * w.cols + x + off.x)
				var t: int = sw.terrain[Vector2i(x, y)]
				if t != World.T.DEEP:
					w.terrain[Vector2i(x, y) + off] = t
	for name: String in IslandMaker.FIELDS:
		var from: PackedFloat32Array = sw.fields[name]
		var to: PackedFloat32Array = w.fields[name]
		for k in range(0, cells.size(), 2):
			to[cells[k + 1]] = from[cells[k]]
		w.fields[name] = to
	for h: Vector2i in sw.level:
		w.level[h + off] = sw.level[h]
	for h: Vector2i in sw.shelf:
		w.shelf[h + off] = sw.shelf[h]
	for h: Vector2i in sw.stacks:
		w.stacks[h + off] = true
	for h: Vector2i in sw.water:
		w.water[h + off] = sw.water[h]
	for h: Vector2i in sw.outposts:
		w.outposts[h + off] = sw.outposts[h]
	for h: Vector2i in sw.sites:
		w.sites[h + off] = World.SITE_LAND + w.posts.size()
	for h: Vector2i in sw.island:
		w.island[h + off] = index
	for s: IslandMaker.Summit in sw.summits:
		s.at += by
		w.summits.append(s)
	for r: Dictionary in sw.rivers:
		var line: PackedVector2Array = r["line"]
		for k in line.size():
			line[k] += by
		r["line"] = line
		r["island"] = index
		w.rivers.append(r)
	j.erase("world")
	if j.has("post"):
		j["post"]["center"] += by
		w.posts.append(j["post"])
		return
	w.harbours.append(sw.harbours[0] + by)
	j["isle"]["center"] += by
	j["isle"].erase("dice")
	w.islands.append(j["isle"])


# --- what grows where ----------------------------------------------------------------------

## Crops on the large islands, ores on the others, and everything somewhere (DESIGN.md 3.1, 3.2). The two islands nearest to
## home that are not large have clay, for tier 2, and marble, for tier 3.
static func _fertile(w: World, jobs: Array[Dictionary], seed_: int, map: Dictionary, r: ConfigFile) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_, "fertile"])
	var extra: float = r.get_value("islands", "extra_crop")[int(map["fertile"])]
	var second: float = r.get_value("islands", "two_crops")[int(map["fertile"])]
	var pick := func(from: Array) -> String: return from[rng.randi() % from.size()]
	var west := func(j: Dictionary) -> bool: return j["isle"].get("region", "") == "west"
	var minor := jobs.filter(func(j: Dictionary) -> bool: return west.call(j) and j.get("class", LARGE) != LARGE)
	var home: Vector2 = jobs[0]["isle"]["center"]
	minor.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return home.distance_to(a["isle"]["center"]) - a["r"] < home.distance_to(b["isle"]["center"]) - b["r"])
	for j in jobs:
		if not j.has("class") or not west.call(j):
			continue
		var has: Array = j["isle"]["fertility"]
		var near := minor.find(j)
		match int(j["class"]):
			LARGE:
				has.append_array(STAPLES)
				var missing: String = pick.call(STAPLES)
				has.erase(missing)
				if rng.randf() < extra:
					has.append(pick.call([missing, "grapes", "wool"]))
			MEDIUM:
				for k in 2 if rng.randf() < second else 1:
					_add(has, pick.call(["grapes", "grapes", "grapes", "wool", "wool", "wool", "olives", "grain", "flax"]))
				if near > 1:
					has.append(pick.call(ORES) if rng.randf() < 0.5 else "murex")
					if rng.randf() < 0.3:
						has.append("clay")
			SMALL:
				if rng.randf() < 0.5:
					has.append(pick.call(["grapes", "wool"]))
				if near > 1:
					has.append(pick.call(ORES))
					if rng.randf() < 0.25:
						_add(has, pick.call(ORES))
				if rng.randf() < 0.35:
					has.append("murex")
		if near in [0, 1]:
			has.append(["clay", "marble"][near])
	for g: String in CROPS + ORES + ["murex", "clay"]:  # what no island got goes where the least grows
		if jobs.any(func(j: Dictionary) -> bool: return j.has("isle") and g in j["isle"].get("fertility", [])):
			continue
		var few: Array = minor.slice(2)
		few.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["isle"]["fertility"].size() < b["isle"]["fertility"].size())
		few[0]["isle"]["fertility"].append(g)
	rng.seed = hash([seed_, "jade fertile"])
	for j in jobs:  # Lianhua and Yushan have everything already, so nothing can be missing
		if not j.has("class") or west.call(j):
			continue
		var has: Array = j["isle"]["fertility"]
		match int(j["class"]):
			LARGE:  # a town's first crops, two of the three, and now and then one more
				has.append_array(STAPLES_EAST)
				var missing: String = pick.call(STAPLES_EAST)
				has.erase(missing)
				if rng.randf() < extra:
					has.append(pick.call([missing, "lacquer"]))
			MEDIUM:
				for k in 2 if rng.randf() < second else 1:
					_add(has, pick.call(["lacquer", "lacquer", "mulberry", "mulberry", "incense", "rice"]))
				if rng.randf() < 0.5:
					has.append(pick.call(ORES_EAST))
			SMALL:
				if rng.randf() < 0.5:
					has.append(pick.call(["incense", "lacquer"]))
				has.append(pick.call(ORES_EAST))
	if int(map.get("maker", VERSION)) > 4:
		_for_two(jobs, minor, CROPS + ORES + ["murex", "clay"])
		_for_two(jobs, jobs.filter(func(j: Dictionary) -> bool: return j.has("class") and j["class"] != LARGE and not west.call(j)), CROPS_EAST + ORES_EAST)


## Two players can share the islands out so that each has every good on islands of his own (user, 2026-12-23: "at least
## enough islands so every player can have the one for each resource"): the islands are dealt to two sides, and a side that
## lacks a good gets it on one of its islands that are not large. minor: those of a region, the first ones first.
static func _for_two(jobs: Array[Dictionary], minor: Array, goods: Array) -> void:
	var region: String = minor[0]["isle"]["region"]
	var all := jobs.filter(func(j: Dictionary) -> bool: return j["isle"].get("region", "") == region)
	var sides := [[minor[0]], [minor[1]]]  # one each to begin with, so that both have where to put something
	var hands := all.filter(func(j: Dictionary) -> bool: return not j.has("class"))
	for k in hands.size():  # Thera; Lianhua and Yushan
		sides[k % 2].append(hands[k])
	var grows := func(j: Dictionary, g: String) -> bool: return g in j["isle"]["fertility"]
	var taken := func(j: Dictionary) -> bool: return sides.any(func(s: Array) -> bool: return s.any(func(o: Dictionary) -> bool: return is_same(o, j)))
	var rare := goods.map(func(g: String) -> Array: return [all.filter(grows.bind(g)).size(), goods.find(g), g])
	rare.sort()  # the rarest first, while there is still a choice of islands
	for row: Array in rare:
		var g: String = row[2]
		for side: Array in sides:
			if side.any(grows.bind(g)):
				continue
			var best := {}
			var most := 0
			for j: Dictionary in all:  # a free island that grows it, best one with more that this side lacks
				if grows.call(j, g) and not taken.call(j):
					var n: int = j["isle"]["fertility"].filter(func(f: String) -> bool: return not side.any(grows.bind(f))).size()
					if n > most:
						most = n
						best = j
			if best:
				side.append(best)
				continue
			for j: Dictionary in minor:  # none: it grows on the poorest that is free or this side's
				var own := side.any(func(o: Dictionary) -> bool: return is_same(o, j))
				if (own or not taken.call(j)) and (best.is_empty() or j["isle"]["fertility"].size() < best["isle"]["fertility"].size()):
					best = j
			best["isle"]["fertility"].append(g)
			if not taken.call(best):
				side.append(best)


static func _add(has: Array, g: String) -> void:
	if g not in has:
		has.append(g)
