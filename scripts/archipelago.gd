extends RefCounted
## Makes the map of a new game (DESIGN.md 3.1): Thera, a Greek archipelago round it that differs from game to game, and
## the Jade isles to the east. Every island gets a plan put together from the same pieces as the hand-made ones
## (IslandMaker.PLANS), is shaped alone on a small world of its own, measured, resized until it has the room its class
## promises, and only then set into the sea. The same choices always give the same map.
## Use it with `const Archipelago := preload("res://scripts/archipelago.gd")`.

const VERSION := 3  # goes into the saves: when islands come out differently than before, raise it
const TRIES := 6    # plans an island may use up before it falls back on a hand-made one
const SHAPES := ["ring", "crescent", "star", "chain", "scattered", "center"]  # how the large islands lie, Thera among them
const EDGE := 12    # tiles of open sea round the whole map
const LARGE := 0
const MEDIUM := 1
const SMALL := 2
const CLASSES := ["large", "medium", "small"]
const ROOM := [0.4, 0.5, 0.52]  # buildable tiles to the square of the radius, as a first guess
const FALLBACK := ["Naxos", "Melos", "Skyros"]
const CROPS := ["grain", "olives", "flax", "grapes", "wool"]
const STAPLES := ["grain", "olives", "flax"]
const ORES := ["copper", "tin", "marble"]
const NAMES := ["Paros", "Andros", "Ios", "Siphnos", "Seriphos", "Keos", "Kythnos", "Tenos", "Delos", "Syros", "Amorgos",
	"Pholegandros", "Sikinos", "Kimolos", "Astypalaia", "Leros", "Patmos", "Kos", "Nisyros", "Syme", "Samos", "Ikaros", "Chios",
	"Lesbos", "Lemnos", "Thasos", "Skiathos", "Peparethos", "Aigina", "Salamis", "Gyaros", "Ithaka", "Zakynthos", "Naxos",
	"Melos", "Skyros", "Anaphe", "Kythos", "Imbros", "Tenedos", "Karpathos", "Kasos", "Telos", "Kalymnos", "Psara", "Hydrea",
	"Poros", "Leukas", "Kephallenia", "Samothrake", "Ikos", "Donoussa", "Herakleia", "Oliaros", "Rheneia", "Lebinthos"]


## Fills the world with the map these choices give: {seed, size, island_size, fertile, variety, shape}: the
## four in the middle 0 to 2, shape one of SHAPES by number.
static func make(w: World, map: Dictionary) -> void:
	var r := World.rules()
	w.coast = 1 if int(map.get("maker", VERSION)) < 3 else 2  # maps from before keep their shores
	var of := func(key: String, pick: String) -> float: return r.get_value("islands", key)[int(map[pick])]
	var seed_ := int(map["seed"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_, "archipelago"])
	var names := NAMES.duplicate()
	for k in range(names.size() - 1, 0, -1):
		var n := rng.randi_range(0, k)
		var t: String = names[k]
		names[k] = names[n]
		names[n] = t

	# what is to be made: the three hand-made islands as they are, the others by class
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
				"isle": {"name": names.pop_back(), "region": "west", "fertility": []}})
	for east: Array in [["Lianhua", 3], ["Yushan", 4]]:
		jobs.append(_by_hand(east[0], east[1]))
	var post: Dictionary = World.OUTPOSTS[0].duplicate()
	jobs.append({"post": post, "isle": {}})
	var types := w.types
	for j in jobs:
		j["coast"] = w.coast
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: _shape(jobs[i], types), jobs.size()))

	var size := _place(jobs, rng, SHAPES[int(map.get("shape", 0))], spread, float(r.get_value("islands", "gap")) * Tile.SIZE, float(r.get_value("islands", "sea_spread")))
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
		IslandMaker.make(sw, 42)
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
		var shape: Dictionary = IslandMaker.PLANS[FALLBACK[j["class"]]] if attempt == TRIES else _plan(j["class"], rng, j["spread"])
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


## Degrees between an angle and the nearest of some pieces.
static func _apart(a: float, pieces: Array) -> float:
	var best := 180.0
	for b: Array in pieces:
		best = minf(best, absf(rad_to_deg(angle_difference(deg_to_rad(a), deg_to_rad(b[0])))))
	return best


# --- the sea between them ----------------------------------------------------------------

## Gives every job its place (j["at"], the middle in plane units) and returns the size of the map in tiles.
## The map is about square: the Greek islands fill it but for a strip in the east, where the Jade isles lie one above the
## other. The large islands and Thera take the places of the chosen shape, the others the sea between them.
static func _place(jobs: Array[Dictionary], rng: RandomNumberGenerator, shape: String, spread: float, gap: float, wider: float) -> Vector2i:
	var edge := EDGE * Tile.SIZE
	var thera := jobs[0]
	var post: Dictionary = jobs[-1]
	var lianhua := jobs[-3]
	var yushan := jobs[-2]
	var big: Array[Dictionary] = [thera]
	var rest: Array[Dictionary] = [post]
	for j in jobs:
		if j.has("class"):
			(big if j["class"] == LARGE else rest).append(j)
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

## Crops on the large islands, ores on the others, and everything somewhere (DESIGN.md 3.1). The two islands nearest to
## home that are not large have clay, for tier 2, and marble, for tier 3.
static func _fertile(w: World, jobs: Array[Dictionary], seed_: int, map: Dictionary, r: ConfigFile) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_, "fertile"])
	var extra: float = r.get_value("islands", "extra_crop")[int(map["fertile"])]
	var second: float = r.get_value("islands", "two_crops")[int(map["fertile"])]
	var pick := func(from: Array) -> String: return from[rng.randi() % from.size()]
	var minor := jobs.filter(func(j: Dictionary) -> bool: return j.get("class", LARGE) != LARGE)
	var home: Vector2 = jobs[0]["isle"]["center"]
	minor.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return home.distance_to(a["isle"]["center"]) - a["r"] < home.distance_to(b["isle"]["center"]) - b["r"])
	for j in jobs:
		if not j.has("class"):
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


static func _add(has: Array, g: String) -> void:
	if g not in has:
		has.append(g)
