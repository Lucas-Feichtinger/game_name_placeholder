class_name World
extends RefCounted
## Map data and building rules. No drawing here.

signal changed(tiles: Array)

enum T { DEEP, SHALLOW, SAND, GRASS, FOREST, ROCK, RIVER }
const BUILDABLE := [T.SAND, T.GRASS, T.FOREST]
const WATER := [T.DEEP, T.SHALLOW]
const CLIFF := 2  # plateau steps between neighbouring land tiles that make a cliff instead of a slope
const LOW_SHORE := 1  # the highest level of a shore boats can land at
const STEEP := 3  # level steps between neighbouring tiles of one building that are too steep to build on
## Where the islands lie, in ground-plane units. Their shapes are planned in IslandMaker; land reaches roughly 0.6 x radius.
## West: the Greek islands. East, across the open water of the Deep: the Jade isles.
const ISLANDS := [
	{"name": "Thera", "center": Vector2(119.7, 108.0), "radius": 134.0, "region": "west", "fertility": ["grain", "olives", "copper"], "owner": "player"},
	{"name": "Naxos", "center": Vector2(328.0, 70.0), "radius": 97.2, "region": "west", "fertility": ["wool", "grapes", "marble"]},
	{"name": "Kythos", "center": Vector2(341.0, 178.0), "radius": 47.5, "region": "west", "fertility": ["tin", "murex"]},
	{"name": "Lianhua", "center": Vector2(612.0, 82.0), "radius": 100.0, "region": "east", "fertility": ["rice", "mulberry", "incense"]},
	{"name": "Yushan", "center": Vector2(730.0, 154.0), "radius": 82.0, "region": "east", "fertility": ["rice", "lacquer", "jade"]},
	{"name": "Melos", "center": Vector2(258.0, 178.0), "radius": 42.0, "region": "west", "fertility": ["grapes", "olives", "clay"]},
	{"name": "Skyros", "center": Vector2(236.0, 34.0), "radius": 36.0, "region": "west", "fertility": ["marble", "copper", "wool"], "owner": "pirates"},
	{"name": "Anafi", "center": Vector2(28.0, 26.0), "radius": 30.0, "region": "west", "fertility": ["olives", "murex"]},
]
const REGION_NAMES := {"west": "the Greek islands", "east": "the Jade isles"}

var map_seed := 0
var cols := 0
var rows := 0
# shortcut: dictionaries keyed by tile are fine for a few islands; switch to packed arrays when the full east-west map arrives (M7).
var terrain := {}   # Vector2i -> T
var level := {}     # land Vector2i -> height step (0 = shore level); see TerrainChunk.STEP
var shelf := {}     # land Vector2i -> how many of its levels a plateau adds; where this jumps between neighbours there is a cliff
var fields := {}    # the smooth shape of the land, one float per tile each (IslandMaker.FIELDS); empty on test maps
var rivers: Array[Dictionary] = []  # {island, line: points downstream, level: water height, half: half the width at each}
var water := {}     # river Vector2i -> height of the water there
var harbours: Array[Vector2] = []   # per island, the head of its main bay
var summits: Array = []             # the mountains, IslandMaker.Summit each
var stacks := {}    # Vector2i -> true: single rocks standing in the sea
var land: Land      # the fine surface made from the fields, once the game draws it
var island := {}    # land Vector2i -> index into islands
var islands: Array = []
var occupant := {}  # Vector2i -> building Dictionary
var buildings: Array[Dictionary] = []
var types := {}     # building id -> definition from data/buildings.json


func load_types(path := "res://data/buildings.json") -> void:
	types = JSON.parse_string(FileAccess.get_file_as_string(path))
	var r := rules()
	for id in types:  # the numbers come from the rules sheet
		if not r.has_section(id):
			continue
		var d: Dictionary = types[id]
		for k in ["unlock", "cost", "upkeep"]:
			if r.has_section_key(id, k):
				d[k] = r.get_value(id, k)
		if r.has_section_key(id, "workers"):
			d["workers"] = {"count": r.get_value(id, "workers"), "tier": r.get_value(id, "worker_tier", 1)}
		if r.has_section_key(id, "makes"):
			d["produce"] = {"cycle": r.get_value(id, "seconds"), "out": r.get_value(id, "makes")}
			if r.get_value(id, "uses", {}):
				d["produce"]["in"] = r.get_value(id, "uses")
		if d.has("area"):
			d["area"]["tiles"] = r.get_value(id, "fields")
			d["area"]["radius"] = r.get_value(id, "field_radius")
	for id in types:
		var fp: Array[Vector2i] = []
		for p in types[id]["footprint"]:
			fp.append(Vector2i(p[0], p[1]))
		types[id]["footprint"] = fp


## data/gamerules.cfg: every number the player may tweak (costs, upkeep, workers, production, needs, taxes).
static func rules(wrong: Array[String] = []) -> ConfigFile:
	return read_rules(FileAccess.get_file_as_string("res://data/gamerules.cfg"), wrong)


## The sheet is edited by hand, so it is read line by line: a comma left out between two goods and a decimal comma are
## put right, and a line that still makes no sense goes into `wrong` without spoiling those after it.
## Numbers come back as floats, so 1 / 20 never rounds down to 0.
static func read_rules(text: String, wrong: Array[String]) -> ConfigFile:
	var r := ConfigFile.new()
	var content := RegEx.create_from_string('^(?:[^;"]|"[^"]*")*')  # up to the note, if there is one
	var no_comma := RegEx.create_from_string('([0-9.])\\s+"')
	var decimal_comma := RegEx.create_from_string('([0-9]),([0-9])')
	var section := ""
	var lines := text.split("\n")
	for i in lines.size():
		var line := content.search(lines[i]).get_string().strip_edges()
		if line.begins_with("[") and line.ends_with("]"):
			section = line.trim_prefix("[").trim_suffix("]").strip_edges()
			continue
		if line.is_empty() and (lines[i].strip_edges().is_empty() or ";" in lines[i]):
			continue
		var value := line.substr(line.find("=") + 1).strip_edges()
		if not value.begins_with('"'):
			value = decimal_comma.sub(no_comma.sub(value, '$1, "', true), "$1.$2", true)
		var json := JSON.new()
		if "=" in line and section and json.parse(value) == OK and json.data != null:
			r.set_value(section, line.get_slice("=", 0).strip_edges(), json.data)
		else:
			wrong.append("line %d:  %s" % [i + 1, lines[i].strip_edges()])
	return r


## A flat map that is all one island (used by tests).
func fill(c_: int, r_: int, t: T, region := "west") -> void:
	cols = c_
	rows = r_
	terrain.clear()
	level.clear()
	shelf.clear()
	fields = {}
	rivers.clear()
	water.clear()
	harbours.clear()
	land = null
	island.clear()
	islands = [{"name": "Testos", "center": Vector2.ZERO, "radius": 1.0, "region": region,
		"fertility": ["grain", "wool", "grapes", "olives", "copper", "tin", "marble", "murex", "rice", "mulberry", "incense", "lacquer", "jade"]}]
	for r in rows:
		for c in cols:
			var h := Vector2i(c, r)
			terrain[h] = t
			island[h] = 0


func plane_size() -> Vector2:
	return Vector2(cols * Tile.W, rows * Tile.ROW)


## The map: every island shaped after its plan (see IslandMaker). Everything follows from the seed, so saves keep
## only the terrain.
func generate(seed_: int, c_: int, r_: int) -> void:
	fill(c_, r_, T.DEEP)
	map_seed = seed_
	island.clear()
	islands = ISLANDS.duplicate(true)
	IslandMaker.make(self, seed_)


## A field's value at any point, smoothly between the tiles.
func field_at(name: String, p: Vector2) -> float:
	var f: PackedFloat32Array = fields[name]
	var gx := clampf(p.x / Tile.SIZE, 0.0, cols - 1.001)
	var gy := clampf(p.y / Tile.SIZE, 0.0, rows - 1.001)
	var k := int(gy) * cols + int(gx)
	var fx := gx - int(gx)
	var fy := gy - int(gy)
	return lerpf(lerpf(f[k], f[k + 1], fx), lerpf(f[k + cols], f[k + cols + 1], fx), fy)


## The land's height at any point, before rivers and buildings changed it.
func height_between(p: Vector2) -> float:
	return IslandMaker.surface(field_at("coast", p), field_at("ground", p), field_at("high1", p), field_at("ramp1", p),
		field_at("high2", p), field_at("ramp2", p), field_at("bluff", p), field_at("peak", p))


## The island a point belongs to, or the one with the nearest center when it is at sea.
func nearest_island(p: Vector2) -> int:
	var h := Tile.from_plane(p)
	if island.has(h):
		return island[h]
	var best := 0
	for i in islands.size():
		if p.distance_to(islands[i]["center"]) < p.distance_to(islands[best]["center"]):
			best = i
	return best


## rot 0-3 turns the building in 90° steps; 4-7 is the same turn of its mirror image (left and right swapped).
func footprint(id: String, origin: Vector2i, rot: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p: Vector2i in types[id]["footprint"]:
		if rot >= Tile.TURNS:
			p = Vector2i(-p.x, p.y)
		out.append(origin + Tile.rotate(p, rot))
	return out


## The ground a building's footprint covers, unturned: its width and depth in plane units.
func plot_size(id: String) -> Vector2:
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector2i in types[id]["footprint"]:
		lo = Vector2i(mini(lo.x, p.x), mini(lo.y, p.y))
		hi = Vector2i(maxi(hi.x, p.x), maxi(hi.y, p.y))
	return Vector2(hi - lo + Vector2i.ONE) * Tile.SIZE


## Whether two dry land tiles have a cliff between them: the sharp edge of a plateau. Hills and the gentle
## sides of plateaus slope; mountains don't count either, they are one faceted surface.
func cliff(a: Vector2i, b: Vector2i) -> bool:
	for h in [a, b]:
		if terrain.get(h, T.DEEP) not in BUILDABLE:
			return false
	return absi(shelf.get(a, 0) - shelf.get(b, 0)) >= CLIFF


## Whether a tile has rock face beside it: a mountain, or a cliff rising inland.
func by_rock(h: Vector2i) -> bool:
	return Tile.neighbors(h).any(func(n): return terrain.get(n) == T.ROCK or (cliff(h, n) and level.get(n, 0) > level.get(h, 0)))


## Where a building that snaps would go near h: quarries and mines against rock (their cut face or tunnel heap,
## both on the model's right-hand tile towards the back, turned to the cliff or mountain), fisheries half on the
## water. Of the spots and turns that fit within a tile or two, the closest, and for rock the one facing it best.
## [origin, rot], or [] if none fits.
func snap(id: String, h: Vector2i, mirrored: bool) -> Array:
	var rocky: bool = types[id].get("requires") == "rock"
	var best := 0.0 if rocky else -INF
	var out := []
	for o in Tile.within(h, 1 if rocky else 2):
		for k in Tile.TURNS:
			var r := k + (Tile.TURNS if mirrored else 0)
			if not check(id, o, r).is_empty():
				continue
			var score := -0.3 * Tile.distance(o, h) - (0.01 if r != k else 0.0)
			if rocky:
				var tiles := footprint(id, o, r)
				var c := Tile.center(tiles)
				var face := Basis(Vector3.UP, -k * TAU / Tile.TURNS) * Vector3(-1.0 if r >= Tile.TURNS else 1.0, 0, -0.35).normalized()
				for t in tiles:
					for n in Tile.neighbors(t):
						if terrain.get(n) == T.ROCK or (cliff(t, n) and level.get(n, 0) > level.get(t, 0)):
							score += Vector2(face.x, face.z).dot((Tile.to_plane(n) - c).normalized())
			if score > best:
				best = score
				out = [o, r]
	return out


## Where a harbour would go near h: with as much of its quay on the water as the shore allows, at least two tiles.
## [origin, rot], or [] if there is no such place within two tiles.
func snap_quay(id: String, h: Vector2i, mirrored: bool) -> Array:
	var best := 1.0
	var out := []
	for o in Tile.within(h, 2):
		for k in Tile.TURNS:
			var r := k + (Tile.TURNS if mirrored else 0)
			if not check(id, o, r).is_empty():
				continue
			var front := Tile.rotate(Vector2i(0, 1), k)
			var tiles := footprint(id, o, r)
			var wet := tiles.filter(func(t: Vector2i) -> bool: return t + front not in tiles and terrain.get(t + front, T.DEEP) in WATER).size()
			var score := wet - 0.3 * Tile.distance(o, h)
			if wet >= 2 and score > best:
				best = score
				out = [o, r]
	return out


## "" if the building fits, otherwise the reason it doesn't.
func check(id: String, origin: Vector2i, rot: int) -> String:
	var fp := footprint(id, origin, rot)
	var wet: Array = types[id].get("water", []).map(func(i): return int(i))  # footprint tiles on the water (a fishery's jetty)
	for i in fp.size():
		if not wet.is_empty() and terrain.has(fp[i]) and (i in wet) != (terrain[fp[i]] in WATER):
			return "Must stand half on the shore, half on the water"
	for h in fp:
		if terrain.get(h) == T.RIVER and id in ROADS:
			continue  # on a bridge
		if not terrain.has(h) or (terrain[h] not in BUILDABLE and not (terrain[h] in WATER and not wet.is_empty())):
			return "Can't build on water or mountains"
		if occupant.has(h):
			return "Something is already built here"
		for k in fp:
			if Tile.distance(h, k) == 1 and (cliff(h, k) or absi(level.get(h, 0) - level.get(k, 0)) >= STEEP):
				return "Too steep: a cliff runs through here" if cliff(h, k) else "Too steep to build on"
	var isl: Dictionary = islands[island[fp[0]]]
	var belongs: String = types[id].get("region", "west")
	if belongs != "any" and belongs != isl.get("region", "west"):
		return "Only on " + REGION_NAMES[belongs]
	if types[id].has("fertility") and types[id]["fertility"] not in isl["fertility"]:
		return "%s has no %s" % [isl["name"], types[id]["fertility"]]
	match types[id].get("requires", ""):
		"coast":
			var shore := fp.filter(func(h): return Tile.neighbors(h).any(func(n): return terrain.get(n, T.DEEP) in WATER))
			if shore.is_empty():
				return "Must be built at the coast"
			if not shore.any(func(h): return level.get(h, 0) <= LOW_SHORE):
				return "The cliffs are too high here: build where the shore is low"
		"rock":
			if not fp.any(by_rock):
				return "Must be built next to rock or at the foot of a cliff"
	if types[id].has("module_of"):
		var parent: String = types[id]["module_of"]
		var radius: int = types[parent]["area"]["radius"]
		if not buildings.any(func(b): return b["type"] == parent and Tile.distance(fp[0], hub(b)) <= radius):
			return "Must be within %d tiles of a %s" % [radius, types[parent]["name"]]
	return ""


## Whether a road may run through a tile: open, dry land on the same island, or road already.
const ROADS := ["path", "road"]  # dirt path, stone road


func is_road(h: Vector2i) -> bool:
	return occupant.has(h) and occupant[h]["type"] in ROADS


func road_ok(h: Vector2i, isle: int, bridge := false) -> bool:
	if island.get(h, -1) != isle:
		return false
	if occupant.has(h):
		return is_road(h)
	return terrain.get(h, T.DEEP) in BUILDABLE or (bridge and terrain.get(h) == T.RIVER)


const BRIDGE := 4.0  # what a tile over a river costs a road's route, in tiles of open ground: it crosses where it is quick


## The road route from a to b (both included), or [] if there is none. Prefers gentle slopes and existing roads, goes
## around buildings, water and mountains, and bridges a river where its banks are low.
func road_path(a: Vector2i, b: Vector2i, limit := 6000) -> Array[Vector2i]:
	var isle: int = island.get(a, -1)
	if not road_ok(a, isle) or not road_ok(b, isle):
		return [] as Array[Vector2i]
	return _route(a, b, limit, func(from: Vector2i, to: Vector2i) -> float:
		if not road_ok(to, isle, true) or cliff(from, to):
			return -1.0
		var step := absi(level.get(to, 0) - level.get(from, 0))
		var wet: bool = terrain[to] == T.RIVER
		if step > 1 and (wet or terrain[from] == T.RIVER):
			return -1.0  # a gorge or a waterfall
		return 0.4 if occupant.has(to) else (BRIDGE if wet else 1.0) + step * 1.5)


## The way a carrier walks from a to b over its island: quick on roads, slow through mountains,
## rivers and other buildings' yards. [] only if the sea is in the way.
func walk_path(a: Vector2i, b: Vector2i, limit := 6000) -> Array[Vector2i]:
	var isle: int = island.get(a, -1)
	return _route(a, b, limit, func(from: Vector2i, to: Vector2i) -> float:
		if island.get(to, -1) != isle or terrain.get(to, T.DEEP) in WATER:
			return -1.0
		return walk_time(to) / ROAD_TIME + absi(level.get(to, 0) - level.get(from, 0)) * (4.0 if cliff(from, to) else 0.5))  # scrambling up a cliff


const WALK_TIME := 0.7  # seconds a carrier takes per tile over open ground
const ROAD_TIME := 0.3  # ... along a stone road
const PATH_TIME := 0.45  # ... along a dirt path


## Seconds a carrier needs to cross a tile.
func walk_time(h: Vector2i) -> float:
	var o: Dictionary = occupant.get(h, {})
	if o.get("type") == "road":
		return ROAD_TIME
	if o.get("type") == "path":
		return PATH_TIME
	match terrain.get(h, T.GRASS):
		T.ROCK: return WALK_TIME * 3.0
		T.RIVER: return WALK_TIME * 2.5
		T.FOREST: return WALK_TIME * 1.4
	return WALK_TIME * (1.6 if not o.is_empty() else 1.0)  # squeezing past other buildings


## Whether a depot (harbour or warehouse) on the same island has this building in its carriers' reach.
func depot_near(b: Dictionary) -> bool:
	var h := hub(b)
	for d in buildings:
		var reach: int = types[d["type"]].get("reach", 0)
		if types[d["type"]].has("carriers") and d["island"] == b["island"] and Tile.distance(h, hub(d)) <= reach:
			return true
	return false


## A* over tiles; step(from, to) gives the cost of a move, or < 0 if it is blocked. Diagonal moves cost √2 times as
## much, and may not squeeze between two blocked tiles.
func _route(a: Vector2i, b: Vector2i, limit: int, step: Callable) -> Array[Vector2i]:
	var came := {a: a}
	var cost := {a: 0.0}
	var heap: Array = [[Tile.distance(a, b) * 0.4, a]]  # binary heap of [estimate, tile]
	var seen := 0
	while not heap.is_empty() and seen < limit:
		var cur: Vector2i = _heap_pop(heap)[1]
		seen += 1
		if cur == b:
			var path: Array[Vector2i] = [b]
			while path[0] != a:
				path.push_front(came[path[0]])
			return path
		for n in Tile.neighbors(cur):
			var s: float = step.call(cur, n)
			if s < 0.0:
				continue
			if n.x != cur.x and n.y != cur.y:
				if step.call(cur, Vector2i(n.x, cur.y)) < 0.0 and step.call(cur, Vector2i(cur.x, n.y)) < 0.0:
					continue
				s *= 1.4142
			var c: float = cost[cur] + s
			if c < cost.get(n, INF):
				cost[n] = c
				came[n] = cur
				_heap_push(heap, [c + Tile.distance(n, b) * 0.4, n])
	return [] as Array[Vector2i]


static func _heap_push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var up := (i - 1) / 2
		if heap[up][0] <= heap[i][0]:
			break
		var tmp: Array = heap[up]
		heap[up] = heap[i]
		heap[i] = tmp
		i = up


static func _heap_pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if not heap.is_empty():
		heap[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < heap.size() and heap[l][0] < heap[m][0]:
				m = l
			if r < heap.size() and heap[r][0] < heap[m][0]:
				m = r
			if m == i:
				break
			var tmp: Array = heap[m]
			heap[m] = heap[i]
			heap[i] = tmp
			i = m
	return top


## The open sea between the Greek islands and the Jade isles, where pirates and the Kraken live.
func deep_rect() -> Rect2:
	return Rect2(410, 0, 125, plane_size().y) if plane_size().x > 700 else Rect2()


## Houses are the building types that start at a population tier.
func is_house(id: String) -> bool:
	return types[id].has("tier")


## Who holds an island: "player", "pirates", or "" while nobody has settled it.
func owner(i: int) -> String:
	return islands[i].get("owner", "") if i >= 0 and i < islands.size() else ""


func is_mine(i: int) -> bool:
	return owner(i) == "player"


func claim_island(i: int, who := "player") -> void:
	islands[i]["owner"] = who


## The island's state for the map and the hint: yours, free to settle, or held by pirates.
func owner_text(i: int) -> String:
	match owner(i):
		"player": return "your island"
		"pirates": return "held by pirates"
	return "unsettled"


## Soldiers march over open land: not into the sea, up mountains or over a cliff.
func can_march(from: Vector2i, to: Vector2i) -> bool:
	return island.has(to) and island.get(from, -1) == island[to] and terrain[to] != T.ROCK and not cliff(from, to)


## A route for soldiers between two points on one island: the tile path, pulled straight where open land allows
## (the way ships cut across the sea). Empty if there is no way.
func march_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := Tile.from_plane(from)
	var b := Tile.from_plane(to)
	if not island.has(a) or not island.has(b) or island[a] != island[b] or terrain[b] == T.ROCK:
		return PackedVector2Array()
	var steps := _route(a, b, 8000, func(f: Vector2i, n: Vector2i) -> float:
		return walk_time(n) / WALK_TIME if can_march(f, n) else -1.0)
	if steps.is_empty():
		return PackedVector2Array()
	return Tile.straighten(PackedVector2Array(steps.map(Tile.to_plane)), from, to, _open_line)


## Whether a straight march between two points crosses only open land, with no cliff in the way.
func _open_line(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var last := Tile.from_plane(a)
	for k in int(d.length() / 0.4) + 1:
		var h := Tile.from_plane(a + d * (k * 0.4 / maxf(d.length(), 0.001)))
		if h != last:
			if not can_march(last, h) or walk_time(h) > WALK_TIME * 1.5:  # keeps to open ground, round woods and yards
				return false
			last = h
	return true


func region(island_index: int) -> String:
	return islands[island_index].get("region", "west") if island_index >= 0 else "west"


## The tile at the middle of a building, used for reach and area distances.
func hub(b: Dictionary) -> Vector2i:
	var h := Tile.from_plane(Tile.center(b["tiles"]))
	return b["tiles"][0] if terrain.get(h, T.DEEP) in WATER else h  # a fishery's middle may be on the water: its shore tile


## How many area tiles (fields, pasture, trees...) a producer works, and how many it wants.
func area_tiles(b: Dictionary) -> Vector2i:
	var area: Dictionary = types[b["type"]].get("area", {})
	if area.is_empty():
		return Vector2i.ZERO
	return Vector2i(claim(b).size(), area["tiles"])


## The area tiles a producer works: first the fields placed for it (their "owner"), then the nearest unowned tiles in
## its radius (natural forest, fields whose farm is gone) that no older producer of the same kind already works.
## A field serves one producer only, so a new farm right next to an old one keeps its own fields.
func claim(b: Dictionary) -> Array[Vector2i]:
	var area: Dictionary = types[b["type"]].get("area", {})
	if area.is_empty():
		return []
	var own: Array[Vector2i] = []
	var c := hub(b)
	for f in buildings:
		if is_same(f.get("owner"), b) and Tile.distance(f["tiles"][0], c) <= area["radius"]:
			for h in f["tiles"]:
				own.append(h)
	own.resize(mini(own.size(), area["tiles"]))
	if own.size() >= area["tiles"]:
		return own
	var taken := {}
	for h in own:
		taken[h] = true
	for o in buildings:  # older producers choose first among the unowned
		if is_same(o, b):
			break
		var oa: Dictionary = types[o["type"]].get("area", {})
		if oa.get("module") == area["module"]:
			for h in _nearest_area(o, oa, taken, maxi(0, oa["tiles"] - owned(o))):
				taken[h] = true
	own.append_array(_nearest_area(b, area, taken, area["tiles"] - own.size()))
	return own


## How many field tiles were placed for this producer.
func owned(p: Dictionary) -> int:
	var n := 0
	for f in buildings:
		n += f["tiles"].size() if is_same(f.get("owner"), p) else 0
	return n


## The producer a new field belongs to: the newest one of its kind in reach that still wants fields, else the nearest.
func field_owner(id: String, tiles: Array[Vector2i]) -> Dictionary:
	var parent: String = types[id]["module_of"]
	var radius: int = types[parent]["area"]["radius"]
	var near := buildings.filter(func(p): return p["type"] == parent and Tile.distance(tiles[0], hub(p)) <= radius)
	for k in range(near.size() - 1, -1, -1):
		if owned(near[k]) < types[parent]["area"]["tiles"]:
			return near[k]
	near.sort_custom(func(x, y): return Tile.distance(tiles[0], hub(x)) < Tile.distance(tiles[0], hub(y)))
	return near[0] if near else {}


func _nearest_area(b: Dictionary, area: Dictionary, taken: Dictionary, want := -1) -> Array[Vector2i]:
	var c := hub(b)
	var hs: Array[Vector2i] = []
	for h in Tile.within(c, area["radius"]):
		var o: Dictionary = occupant.get(h, {})
		var free: bool = o.get("type") == area["module"] and not o.has("owner")
		if not taken.has(h) and (free or (area["module"] == "trees" and o.is_empty() and terrain.get(h) == T.FOREST)):
			hs.append(h)
	hs.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return Tile.distance(x, c) < Tile.distance(y, c))
	hs.resize(mini(hs.size(), area["tiles"] if want < 0 else want))
	return hs


func place(id: String, origin: Vector2i, rot: int) -> Dictionary:
	var b := add(id, footprint(id, origin, rot))
	b["rot"] = rot
	return b


## Put a building on exact tiles without checking the rules (placing, loading saves).
func add(id: String, tiles: Array[Vector2i]) -> Dictionary:
	var b := {"type": id, "tiles": tiles, "island": island.get(tiles[0], -1)}
	if types[id].has("module_of"):
		var o := field_owner(id, tiles)
		if o:
			b["owner"] = o
	if is_house(id):
		b["tier"] = int(types[id]["tier"])
	for h in tiles:
		occupant[h] = b
		if terrain[h] == T.FOREST:
			terrain[h] = T.GRASS  # building clears the trees
	buildings.append(b)
	changed.emit(tiles)
	return b


## Why a building can't stand at a new spot ("" if it can). Its own old tiles count as free.
func check_move(b: Dictionary, origin: Vector2i, rot: int) -> String:
	for t: Vector2i in b["tiles"]:
		occupant.erase(t)
	var why := check(b["type"], origin, rot)
	for t: Vector2i in b["tiles"]:
		occupant[t] = b
	if why.is_empty() and island[origin] != b["island"]:
		return "It can only move on its own island"
	return why


## Moves a building with everything in it. It stays the same dictionary, so carriers, temples and routes still know it.
func move(b: Dictionary, origin: Vector2i, rot: int) -> void:
	var old: Array = b["tiles"]
	for t: Vector2i in old:
		occupant.erase(t)
	b["tiles"] = footprint(b["type"], origin, rot)
	b["rot"] = rot
	for t: Vector2i in b["tiles"]:
		occupant[t] = b
		if terrain[t] == T.FOREST:
			terrain[t] = T.GRASS
	changed.emit(old)
	changed.emit(b["tiles"])


func remove_at(h: Vector2i) -> Dictionary:
	if not occupant.has(h):
		return {}
	var b: Dictionary = occupant[h]
	for t: Vector2i in b["tiles"]:
		occupant.erase(t)
	buildings.erase(b)
	for f in buildings:  # its fields are free for a neighbour again
		if is_same(f.get("owner"), b):
			f.erase("owner")
	changed.emit(b["tiles"])
	return b
