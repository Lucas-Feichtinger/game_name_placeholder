class_name World
extends RefCounted
## Map data and building rules. No drawing here.

signal changed(tiles: Array)

enum T { DEEP, SHALLOW, SAND, GRASS, FOREST, ROCK, RIVER }
const Archipelago := preload("res://scripts/archipelago.gd")
const BUILDABLE := [T.SAND, T.GRASS, T.FOREST]
const WATER := [T.DEEP, T.SHALLOW]
const CLIFF := 2  # plateau steps between neighbouring land tiles that make a cliff instead of a slope
const LOW_SHORE := 1  # the highest level of a shore boats can land at
const STEEP := 3  # level steps between neighbouring tiles of one building that are too steep to build on
## Where the islands lie, in ground-plane units. Their shapes are planned in IslandMaker; land reaches roughly 0.6 x radius.
## West: the Greek islands. East: the Jade isles. This is the fixed map the game opens on; New game makes others (Archipelago).
const ISLANDS := [
	{"name": "Thera", "center": Vector2(119.7, 108.0), "radius": 134.0, "region": "west", "fertility": ["grain", "olives", "flax", "copper"], "owner": "player"},
	{"name": "Naxos", "center": Vector2(328.0, 70.0), "radius": 97.2, "region": "west", "fertility": ["wool", "grapes", "marble"]},
	{"name": "Kythos", "center": Vector2(341.0, 178.0), "radius": 47.5, "region": "west", "fertility": ["tin", "murex"]},
	{"name": "Lianhua", "center": Vector2(612.0, 82.0), "radius": 100.0, "region": "east", "fertility": ["rice", "mulberry", "incense", "tin"]},
	{"name": "Yushan", "center": Vector2(730.0, 154.0), "radius": 82.0, "region": "east", "fertility": ["rice", "lacquer", "jade", "tin"]},
	{"name": "Melos", "center": Vector2(258.0, 178.0), "radius": 42.0, "region": "west", "fertility": ["grapes", "olives", "clay"]},
	{"name": "Skyros", "center": Vector2(236.0, 34.0), "radius": 36.0, "region": "west", "fertility": ["marble", "copper", "wool"]},
	{"name": "Anafi", "center": Vector2(28.0, 26.0), "radius": 30.0, "region": "west", "fertility": ["olives", "murex"]},
]
## Small islands that belong to somebody else and are filled by one great model: nothing can be built on them, nobody
## settles them, ships sail round. They are not among `islands`. half: from the middle to the shore, high: the flat top.
## The model is a file in scripts/models/grown/ with its front to the south.
const OUTPOSTS := [
	{"name": "Kythera", "about": "Spartan fort", "model": "spartan_fort", "center": Vector2(238.4, 97.6), "half": Vector2(11.9, 9.7), "high": 2.05},
]
const REGION_NAMES := {"west": "the Greek islands", "east": "the Jade isles"}

## What New game chose for the map: {seed, size, island_size, fertile, variety, shape, maker}; {} is the fixed map.
var map := {}
static var next := {}  # the game to make once the scene is loaded again (Main.go_to)
var map_seed := 0
var coast := 2  # how the shores are drawn: 1 as in saves from before 2026-12-22, frayed; 2 in long easy lines
var noise_from := Vector2.ZERO  # where this world's corner lies on the noise: islands made one by one on small worlds
var posts: Array = []           # the OUTPOSTS of this map
var free_land := false          # sandbox: everything grows and is found everywhere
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
var outposts := {}  # Vector2i -> T: the land and shallows of the OUTPOSTS, and rock where quay and pier stand
var land: Land      # the fine surface made from the fields, once the game draws it
var island := {}    # land Vector2i -> index into islands
var islands: Array = []
var occupant := {}  # Vector2i -> building Dictionary
var buildings: Array[Dictionary] = []
var types := {}     # building id -> definition from data/buildings.json
var gen := 0        # bumped whenever buildings, their tiles or field owners change
var road_touch := {}  # tiles of the last change that are or were a road or path

var _igen := -1
var _next_pid := 1
var _by := {}          # island -> type -> Array of buildings
var _depots := {}      # island -> depots, in buildings order
var _depot_list: Array[Dictionary] = []
var _shops := {}       # island -> producers, in buildings order
var _warehouses := {}  # island -> harbour count
var _fields_of := {}   # producer pid -> field buildings placed for it
var _claims := {}      # producer pid -> claimed tiles
var _claim_taken := {} # area module -> unowned tiles already claimed
var _cover := {}       # island -> tile -> {service type: true}
var _walk_ready := false
var _walk_grids := {}  # island -> AStarGrid2D
var _walk_box := {}    # island -> Rect2i


func load_types(path := "res://data/buildings.json") -> void:
	types = JSON.parse_string(FileAccess.get_file_as_string(path))
	var r := rules()
	for id in types:  # the numbers come from the rules sheet
		if not r.has_section(id):
			continue
		var d: Dictionary = types[id]
		for k in ["unlock", "unlock_east", "unlock_people", "cost", "cost_east", "upkeep", "reach", "boost"]:  # reach: how far a service (or a workshop that gives one) reaches
			if r.has_section_key(id, k):
				d[k] = r.get_value(id, k)
		if r.has_section_key(id, "workers"):
			d["workers"] = {"count": r.get_value(id, "workers"), "tier": r.get_value(id, "worker_tier", 1)}
			if r.has_section_key(id, "worker_tier_east"):
				d["workers"]["tier_east"] = r.get_value(id, "worker_tier_east")
		if r.has_section_key(id, "makes"):
			d["produce"] = {"cycle": r.get_value(id, "seconds"), "out": r.get_value(id, "makes")}
			if r.get_value(id, "uses", {}):
				d["produce"]["in"] = r.get_value(id, "uses")
		if d.has("area"):
			d["area"]["tiles"] = r.get_value(id, "fields")
			d["area"]["radius"] = r.get_value(id, "field_radius")
	for id in types:  # on the Jade isles they build with bamboo poles
		var cost: Dictionary = types[id].get("cost", {})
		if cost.has("wood") and not types[id].has("cost_east"):
			var east := cost.duplicate()
			east.erase("wood")
			east["poles"] = east.get("poles", 0) + cost["wood"]
			types[id]["cost_east"] = east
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
	outposts.clear()
	posts = []
	harbours.clear()
	mine_spots = []
	spot_at = {}
	spot_clear = {}
	land = null
	island.clear()
	islands = [{"name": "Testos", "center": Vector2.ZERO, "radius": 1.0, "region": region,
		"fertility": ["grain", "flax", "wool", "grapes", "olives", "copper", "tin", "marble", "murex", "clay", "rice", "mulberry", "incense", "lacquer", "jade"]}]
	for r in rows:
		for c in cols:
			var h := Vector2i(c, r)
			terrain[h] = t
			island[h] = 0
	_drop_walk_grids()


func plane_size() -> Vector2:
	return Vector2(cols * Tile.W, rows * Tile.ROW)


## The map: every island shaped after its plan (see IslandMaker). Everything follows from the seed, so saves keep
## only the terrain.
func generate(seed_: int, c_: int, r_: int) -> void:
	fill(c_, r_, T.DEEP)
	map_seed = seed_
	island.clear()
	islands = ISLANDS.duplicate(true)
	posts = OUTPOSTS.duplicate(true)
	map = {}
	IslandMaker.make(self, seed_)
	find_mine_spots()
	_drop_walk_grids()


## A map as chosen on the New game page (see `map`).
func make_map(choices: Dictionary) -> void:
	Archipelago.make(self, choices)
	map = map_of(choices)
	find_mine_spots()
	_drop_walk_grids()


## The choices as whole numbers, however a save brought them.
static func map_of(choices: Dictionary) -> Dictionary:
	var out := {}
	for k: String in choices:
		out[k] = int(choices[k])
	if out:
		out["maker"] = int(choices.get("maker", Archipelago.VERSION))
	return out


## The outpost a point lies on or just off, or {}.
func outpost_at(p: Vector2) -> Dictionary:
	for o: Dictionary in posts:
		var q: Vector2 = (p - o["center"]).abs() - o["half"]
		if maxf(q.x, q.y) < 8.0:
			return o
	return {}


## Puts the outposts' tiles into the terrain: rock nobody builds on. Again after loading, as saves keep the terrain and an
## older one knows only the sea there.
func stand_outposts() -> void:
	for h: Vector2i in outposts:
		terrain[h] = outposts[h]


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
	if types[id].has("spots") and not _finding and spots_for(id, island.get(h, -1)):  # the nearest free spot
		var near := {}
		for s: Dictionary in spots_for(id, island[h], true):
			if Tile.distance(s["origin"], h) <= 6 and (near.is_empty() or Tile.distance(s["origin"], h) < Tile.distance(near["origin"], h)):
				near = s
		return [near["origin"], near["rot"]] if near else []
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


## How many tiles of the front row of a harbour's quay stand in the water.
func quay_wet(id: String, tiles: Array) -> int:
	var edge: Array = types[id]["quay"]["edge"]
	return edge.slice(edge.size() / 2).filter(func(i) -> bool: return terrain.get(tiles[int(i)], T.DEEP) in WATER).size()


## The water tiles beside a harbour's pier where a ship can lie and get away again, the best first: left of it before
## right, where the harbour's own boat is, and the outer end before the inner.
func berths(tiles: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var side: Vector2i = tiles[0] - tiles[1]
	for s: Vector2i in [side, -side]:
		for i: int in [13, 12]:
			var t: Vector2i = tiles[i] + s
			if terrain.get(t, T.GRASS) in WATER and t not in tiles and not occupant.has(t) and _open_water(t, tiles):
				out.append(t)
	return out


## Whether the water round a tile goes on beyond a small pool, with `shut` built up.
func _open_water(from: Vector2i, shut: Array) -> bool:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while todo:
		var h: Vector2i = todo.pop_front()
		if Tile.distance(h, from) > 9:
			return true
		for d in Tile.EDGES:
			var n := h + d
			if not seen.has(n) and terrain.get(n, T.GRASS) in WATER and n not in shut and not occupant.has(n):
				seen[n] = true
				todo.append(n)
	return false


## A harbour from a save of before 2026-12-22 (3x2 tiles, all on land): moved to the nearest place on its island where
## the new one fits, half in the water. If nothing near is free it keeps its old tiles, and works as before.
func refit_harbour(b: Dictionary) -> void:
	var old: Array[Vector2i] = b["tiles"]
	if not types[b["type"]].has("quay") or old.size() == types[b["type"]]["footprint"].size():
		return
	for t in old:
		occupant.erase(t)
	var s := snap_quay(b["type"], Tile.from_plane(Tile.center(old)), int(b.get("rot", 0)) >= Tile.TURNS)
	if s and island.get(s[0], -1) == b["island"]:
		b["tiles"] = footprint(b["type"], s[0], s[1])
		b["rot"] = s[1]
	for t: Vector2i in b["tiles"]:
		occupant[t] = b
		if terrain[t] == T.FOREST:
			terrain[t] = T.GRASS
	if b["tiles"] != old:
		gen += 1
		_note_change(old, false)
		_note_change(b["tiles"], false)
		changed.emit(old)
		changed.emit(b["tiles"])


## Where a harbour would go near h: with its front row in the water and its house on land as far as the shore allows.
## [origin, rot], or [] if there is no such place within a few tiles.
func snap_quay(id: String, h: Vector2i, mirrored: bool) -> Array:
	var best := 1.0
	var out := []
	var edge: Array = types[id]["quay"]["edge"]
	for o in Tile.within(h, 5):
		for k in Tile.TURNS:
			var r := k + (Tile.TURNS if mirrored else 0)
			if not check(id, o, r).is_empty():
				continue
			var tiles := footprint(id, o, r)
			var mid := (Vector2(tiles[1]) + Vector2(tiles[6])) * 0.5  # the hand holds it by its house
			var dry := edge.slice(0, edge.size() / 2).filter(func(i) -> bool: return terrain.get(tiles[int(i)], T.DEEP) not in WATER).size()
			var score := 4.0 + quay_wet(id, tiles) + dry * 0.5 - 0.9 * mid.distance_to(Vector2(h))
			if score > best:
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
	var quay: Dictionary = types[id].get("quay", {})  # a harbour: its back on land, its pier in the sea, the quay between covers what the shore is there
	if not quay.is_empty():
		wet.assign((quay["edge"] + quay["sea"]).map(func(i): return int(i)))
		for i in fp.size():
			if terrain.has(fp[i]) and terrain[fp[i]] in WATER and i not in wet:
				return "Its back must stand on land"
			if terrain.has(fp[i]) and terrain[fp[i]] not in WATER and float(i) in quay["sea"]:
				return "Its pier must stand in the water"
		if quay_wet(id, fp) < 2:
			return "Its quay must reach the water"
		if berths(fp).is_empty():
			return "Ships can't get in here: too little open water by the pier"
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
	if types[id].has("fertility") and types[id]["fertility"] not in isl["fertility"] and not _moving and not free_land:  # a clay pit from when there was clay everywhere may still be moved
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
			if types[id].has("spots") and not _finding and spots_for(id, island[fp[0]]):  # an island without any (sandbox: all ores everywhere) takes them at any rock
				var s: Dictionary = spot_at.get(fp[0], {})
				if s.is_empty() or s["ore"] != types[id]["fertility"] or not fp.all(func(t: Vector2i) -> bool: return t in s["tiles"]):
					return "Only on the marked spots with %s in the rock" % types[id]["fertility"]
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
func walk_path(a: Vector2i, b: Vector2i, _limit := 6000) -> Array[Vector2i]:
	# Height does not change the cost: a step is the tile's walking time only.
	var isle: int = island.get(a, -1)
	if isle < 0 or island.get(b, -1) != isle:
		return [] as Array[Vector2i]
	if a == b:
		return [a] as Array[Vector2i]
	_ensure_walk_grids()
	if not _walk_grids.has(isle):
		return [] as Array[Vector2i]
	var grid: AStarGrid2D = _walk_grids[isle]
	if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b):
		return [] as Array[Vector2i]
	if grid.is_point_solid(a) or grid.is_point_solid(b):
		return [] as Array[Vector2i]
	var ids: Array = grid.get_id_path(a, b)
	var path: Array[Vector2i] = []
	path.assign(ids)
	return path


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
	ensure_index()
	var h := hub(b)
	for d in _depots.get(b["island"], []):
		var reach: int = types[d["type"]].get("reach", 0)
		if Tile.distance(h, hub(d)) <= reach:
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


## What a building costs in a region.
func cost_of(id: String, in_region: String) -> Dictionary:
	var d: Dictionary = types[id]
	return d["cost_east"] if in_region == "east" and d.has("cost_east") else d.get("cost", {})


func region(island_index: int) -> String:
	return islands[island_index].get("region", "west") if island_index >= 0 else "west"


## The tile at the middle of a building, used for reach and area distances.
func hub(b: Dictionary) -> Vector2i:
	var h := Tile.from_plane(Tile.center(b["tiles"]))
	if terrain.get(h, T.DEEP) not in WATER:
		return h
	var mid := Tile.center(b["tiles"])  # the middle of a fishery or harbour may be on the water: its dry tile nearest to it
	var best: Vector2i = b["tiles"][0]
	for t: Vector2i in b["tiles"]:
		if terrain.get(t, T.DEEP) not in WATER and Tile.to_plane(t).distance_to(mid) < Tile.to_plane(best).distance_to(mid) - 0.01:
			best = t
	return best


## Where one gets to a building on foot: its middle, or for one that stands in the water its dry part.
func gate(b: Dictionary) -> Vector2:
	var mid := Tile.center(b["tiles"])
	return mid if terrain.get(Tile.from_plane(mid), T.DEEP) not in WATER else Tile.to_plane(hub(b))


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
	ensure_index()
	if b.get("_igen", -1) == gen and _claims.has(b.get("_pid", -1)):
		return _claims[b["_pid"]]
	# a preview while placing: every producer already standing chooses first
	return _claim_now(b, area, _claim_taken.get(area["module"], {}))


## How many field tiles were placed for this producer.
func owned(p: Dictionary) -> int:
	ensure_index()
	return _owned_total(p)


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


## Put a building on exact tiles without checking the rules (placing, loading saves). A load sets the owners of the
## fields itself: looking one up for every field took seconds in a big town.
func add(id: String, tiles: Array[Vector2i], find_owner := true) -> Dictionary:
	var b := {"type": id, "tiles": tiles, "island": island.get(tiles[0], -1)}
	if find_owner:
		_give_owner(b)
	if is_house(id):
		b["tier"] = int(types[id]["tier"])
	for h in tiles:
		occupant[h] = b
		if terrain[h] == T.FOREST:
			terrain[h] = T.GRASS  # building clears the trees
	buildings.append(b)
	gen += 1
	_note_change(tiles, false)
	changed.emit(tiles)
	return b


## A field goes to its farm (see field_owner); other buildings have no owner.
func _give_owner(b: Dictionary) -> void:
	if types[b["type"]].has("module_of"):
		var o := field_owner(b["type"], b["tiles"])
		if o:
			b["owner"] = o


## Why a building can't stand at a new spot ("" if it can). Its own old tiles count as free.
var _moving := false
var mine_spots: Array[Dictionary] = []  # the places for mines: {ore, island, tiles, origin, rot}
var spot_at := {}                       # tile -> its mine spot
var spot_clear := {}                    # tiles round them where no wild tree or bush hides them
var _finding := false


## Looks for the places where mines can stand (user, 2026-12-22: "the mines cannot go anywhere except for limestone and
## marble"): against rock, with a way there from the island's harbour bay, well apart. Always the same for the same land.
func find_mine_spots() -> void:
	mine_spots = []
	spot_at = {}
	spot_clear = {}
	if fields.is_empty():
		return  # a test map: mines go to any rock there
	var many: Array = rules().get_value("islands", "mine_spots")
	var bounds: Array = [rules().get_value("islands", "medium_tiles")[1], rules().get_value("islands", "small_tiles")[1]]
	var mines := {}  # ore -> building
	for id: String in types:
		if types[id].has("spots"):
			mines[types[id]["fertility"]] = id
	var stood := occupant  # what stands on the land now doesn't matter
	occupant = {}
	_finding = true
	var by_island := {}
	var room := {}
	for h: Vector2i in island:
		if terrain[h] in BUILDABLE:
			var i: int = island[h]
			room[i] = room.get(i, 0) + 1
			if by_rock(h):
				if not by_island.has(i):
					by_island[i] = []
				by_island[i].append(h)
	for i in islands.size():
		var ores: Array = islands[i]["fertility"].filter(func(f: String) -> bool: return mines.has(f))
		if ores.is_empty() or not by_island.has(i):
			continue
		var way := _walkable_from(i)
		var size: int = 0 if room[i] > bounds[0] else 1 if room[i] > bounds[1] else 2
		var taken: Array[Vector2i] = []
		for ore: String in ores:
			var salt := 650 + hash(ore) % 1000
			var places: Array = by_island[i].duplicate()
			var worth := {}
			for h: Vector2i in places:
				worth[h] = _spot_worth(h) + Wild.pick(h, salt)
			places.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return worth[a] > worth[b])
			var got := 0
			for strict: int in [2, 1, 0]:  # with a way there and far apart; else closer together; else anywhere
				for h: Vector2i in places:
					if got >= (many[size] if strict else 1):
						break
					if strict and not way.has(h) or taken.any(func(o: Vector2i) -> bool: return Tile.distance(o, h) < [4, 5, 11][strict]):
						continue
					var at := snap(mines[ore], h, false)
					if at.is_empty():
						continue
					var tiles := footprint(mines[ore], at[0], at[1])
					if tiles.any(func(t: Vector2i) -> bool: return spot_at.has(t)):
						continue
					var spot := {"ore": ore, "island": i, "tiles": tiles, "origin": at[0], "rot": at[1]}
					mine_spots.append(spot)
					for t in tiles:
						spot_at[t] = spot
						for y in range(-1, 4):
							for x in range(-1, 2):
								spot_clear[t + Vector2i(x, y)] = true
					taken.append(h)
					got += 1
	_finding = false
	occupant = stood


## How good a place by the rock is for a mine to be seen and reached: the rock behind it, and open ground before it.
func _spot_worth(h: Vector2i) -> float:
	var out := 1.5 if range(-1, 2).any(func(x: int) -> bool: return terrain.get(h + Vector2i(x, -1), T.DEEP) == T.ROCK) else 0.0
	for y in range(-1, 6):
		for x in range(-2, 4):
			var n := h + Vector2i(x, y)
			var t: int = terrain.get(n, T.DEEP)
			if y < 0:
				out += 0.35 if t == T.ROCK or (level.get(n, 0) > level.get(h, 0) + 1) else 0.0
			elif t == T.ROCK or level.get(n, 0) > level.get(h, 0) + 1:
				out -= 0.3
			elif t == T.FOREST:
				out -= 0.12
	return out


## The tiles one gets to on foot from the island's main bay; bridges will cross the rivers.
func _walkable_from(i: int) -> Dictionary:
	var seen := {}
	if i >= harbours.size():
		return seen
	var from := Tile.from_plane(harbours[i])
	for d in 14:
		for h in Tile.within(from, d):
			if seen.is_empty() and island.get(h, -1) == i and terrain[h] in BUILDABLE:
				seen[h] = true
	var todo: Array = seen.keys()
	while todo:
		var h: Vector2i = todo.pop_back()
		for d in Tile.EDGES:
			var n := h + d
			if not seen.has(n) and island.get(n, -1) == i and (terrain[n] in BUILDABLE or terrain[n] == T.RIVER) and not cliff(h, n):
				seen[n] = true
				todo.append(n)
	return seen


## The places for a kind of mine on an island; `free`: only those nothing stands on.
func spots_for(id: String, i: int, free := false) -> Array:
	return mine_spots.filter(func(s: Dictionary) -> bool: return s["island"] == i and s["ore"] == types[id]["fertility"] and (not free or not s["tiles"].any(func(t: Vector2i) -> bool: return occupant.has(t))))


func check_move(b: Dictionary, origin: Vector2i, rot: int) -> String:
	for t: Vector2i in b["tiles"]:
		occupant.erase(t)
	_moving = true
	var why := check(b["type"], origin, rot)
	_moving = false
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
	if b.has("owner"):  # a field works for the farm it lies at now, as if it had just been laid there
		b.erase("owner")
		gen += 1  # its old farm must not count it any more
	_give_owner(b)
	gen += 1
	_note_change(old, b["type"] in ROADS)
	changed.emit(old)
	_note_change(b["tiles"], false)
	changed.emit(b["tiles"])


# --- villas: tier 3 houses side by side grow into one (user, 2026-12-22) ------------------

const VILLA := 3  # from this tier on

## The corner tile of a building nearest the map's origin, however it is turned.
func corner(b: Dictionary) -> Vector2i:
	return b["tiles"].reduce(func(m: Vector2i, t: Vector2i) -> Vector2i: return m.min(t))


func _in_villa(b: Dictionary) -> bool:
	return b.get("type") == "house" and int(b.get("tier", 1)) >= VILLA and b["tiles"].size() == 4


## The houses that make up the villa a house belongs to, from the back left to the front right. Only itself if it
## stands alone.
func villa(b: Dictionary) -> Array:
	var out := []
	if not b.has("villa"):
		return [b]
	var c := corner(b)
	for dy: int in [-2, 0, 2]:
		for dx: int in [-2, 0, 2]:
			var o: Dictionary = occupant.get(c + Vector2i(dx, dy), {})
			if o.get("villa", -1) == b["villa"] and corner(o) == c + Vector2i(dx, dy):
				out.append(o)
	return out


func villa_corner(houses: Array) -> Vector2i:
	return houses.map(corner).reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return a.min(b))


## Which places of the villa's 2x2 are taken: 1 back left, 2 back right, 4 front left, 8 front right.
func villa_shape(houses: Array) -> int:
	var lo := villa_corner(houses)
	var shape := 0
	for b: Dictionary in houses:
		var at := (corner(b) - lo) / 2
		shape |= 1 << (at.x + at.y * 2)
	return shape


## Whether these corners fit one villa: all within 2x2 houses, edge to edge, on ground of about one height.
func _fits_villa(corners: Array) -> bool:
	var lo: Vector2i = corners.reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return a.min(b))
	for c: Vector2i in corners:
		var d := c - lo
		if d.x > 2 or d.y > 2 or d.x % 2 or d.y % 2 or absi(level.get(c, 0) - level.get(corners[0], 0)) > 1:
			return false
		if corners.size() > 1 and not corners.any(func(o: Vector2i) -> bool: return absi(o.x - c.x) + absi(o.y - c.y) == 2):
			return false  # touching only at a corner
	return true


## Joins the tier 3 houses into villas of up to four, 2x2: villas that stand stay as they are, a new house goes to the
## biggest one beside it with room for it. Returns the houses whose villa is another than before.
func join_villas() -> Array:
	var all := buildings.filter(_in_villa)
	for b: Dictionary in buildings:
		if b.has("villa") and not _in_villa(b):
			b.erase("villa")
			b.erase("villa_was")
	var groups := {}  # id -> corners
	var at := {}
	for b: Dictionary in all:
		at[corner(b)] = b
		if b.has("villa"):
			b["villa"] = int(b["villa"])
			groups[b["villa"]] = groups.get(b["villa"], []) + [corner(b)]
	for id: int in groups.keys():
		if not _fits_villa(groups[id]):  # something was pulled down in the middle of it
			for c: Vector2i in groups[id]:
				at[c].erase("villa")
			groups.erase(id)
	var loose := at.keys().filter(func(c: Vector2i) -> bool: return not at[c].has("villa"))
	loose.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y * cols + a.x < b.y * cols + b.x)
	for c: Vector2i in loose:  # whole blocks first
		var block := [c, c + Vector2i(2, 0), c + Vector2i(0, 2), c + Vector2i(2, 2)]
		if block.all(func(q: Vector2i) -> bool: return at.has(q) and not at[q].has("villa") and at[q]["island"] == at[c]["island"]) and _fits_villa(block):
			var id := c.y * cols + c.x
			for q: Vector2i in block:
				at[q]["villa"] = id
			groups[id] = block
	for c: Vector2i in loose:
		if at[c].has("villa"):
			continue
		var mine := [c]
		var beside := []
		for d in Tile.EDGES:
			var o: Dictionary = at.get(c + d * 2, {})
			if o.has("villa") and o["island"] == at[c]["island"] and o["villa"] not in beside:
				beside.append(o["villa"])
		beside.sort_custom(func(a: int, b: int) -> bool: return groups[a].size() > groups[b].size() or (groups[a].size() == groups[b].size() and a < b))
		var id := c.y * cols + c.x
		for g: int in beside:
			if _fits_villa(mine + groups[g]):
				mine += groups[g]
				groups.erase(g)
		for q: Vector2i in mine:
			at[q]["villa"] = id
		groups[id] = mine
	var out := []
	for b: Dictionary in all:
		var of := villa(b)
		var now := [corner(of[0]), villa_shape(of)]
		if b.get("villa_was") != now:
			b["villa_was"] = now
			out.append(b)
	return out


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
	gen += 1
	_note_change(b["tiles"], b["type"] in ROADS)
	changed.emit(b["tiles"])
	return b


## Rebuild the building index, field claims and service coverage when gen has moved.
func ensure_index() -> void:
	if _igen == gen:
		return
	_by.clear()
	_depots.clear()
	_depot_list.clear()
	_shops.clear()
	_warehouses.clear()
	_fields_of.clear()
	_claims.clear()
	_claim_taken.clear()
	_cover.clear()
	var producers := {}  # area module -> producers in buildings order
	for b in buildings:
		if not b.has("_pid"):
			b["_pid"] = _next_pid
			_next_pid += 1
		b["_igen"] = gen
	for b in buildings:
		var isle: int = b["island"]
		var id: String = b["type"]
		if not _by.has(isle):
			_by[isle] = {}
		if not _by[isle].has(id):
			_by[isle][id] = []
		_by[isle][id].append(b)
		var def: Dictionary = types[id]
		if def.has("carriers"):
			if not _depots.has(isle):
				_depots[isle] = []
			_depots[isle].append(b)
			_depot_list.append(b)
		if def.has("produce"):
			if not _shops.has(isle):
				_shops[isle] = []
			_shops[isle].append(b)
		if id == "warehouse":
			_warehouses[isle] = int(_warehouses.get(isle, 0)) + 1
		if b.has("owner"):
			var op: int = b["owner"].get("_pid", -1)
			if op >= 0:
				if not _fields_of.has(op):
					_fields_of[op] = []
				_fields_of[op].append(b)
		var area: Dictionary = def.get("area", {})
		if not area.is_empty():
			var mod: String = area["module"]
			if not producers.has(mod):
				producers[mod] = []
			producers[mod].append(b)
		if def.has("reach") and not def.has("carriers"):
			_mark_cover(b)
	for mod in producers:
		var reserved := {}  # extras older producers reserved, as the old claim walk did
		for b in producers[mod]:
			var area: Dictionary = types[b["type"]]["area"]
			var got := _claim_now(b, area, reserved)
			_claims[b["_pid"]] = got
			# Later producers see tiles - owned, counting fields even after the farm has moved away.
			# While every owned field is still in radius, the claim itself is that reserved set.
			if _owned_in_radius(b, area) == _owned_total(b):
				for h in got:
					reserved[h] = true
			else:
				var want: int = maxi(0, int(area["tiles"]) - _owned_total(b))
				for h in _nearest_area(b, area, reserved, want):
					reserved[h] = true
		_claim_taken[mod] = reserved
	_igen = gen


func _owned_total(b: Dictionary) -> int:
	var n := 0
	for f in _fields_of.get(b.get("_pid", -1), []):
		n += f["tiles"].size()
	return n


func _owned_in_radius(b: Dictionary, area: Dictionary) -> int:
	var n := 0
	var c := hub(b)
	for f in _fields_of.get(b.get("_pid", -1), []):
		if Tile.distance(f["tiles"][0], c) <= area["radius"]:
			n += f["tiles"].size()
	return n


func of_type(isle: int, id: String) -> Array:
	ensure_index()
	return _by.get(isle, {}).get(id, [])


func warehouse_count(isle: int) -> int:
	ensure_index()
	return int(_warehouses.get(isle, 0))


func depots() -> Array[Dictionary]:
	ensure_index()
	return _depot_list


func shops_on(isle: int) -> Array:
	ensure_index()
	return _shops.get(isle, [])


## True when a building of this type on the same island reaches the tile.
func covered(isle: int, h: Vector2i, type: String) -> bool:
	ensure_index()
	return _cover.get(isle, {}).get(h, {}).has(type)


func _mark_cover(b: Dictionary) -> void:
	var reach: int = types[b["type"]].get("reach", 0)
	var c := hub(b)
	var isle: int = b["island"]
	if not _cover.has(isle):
		_cover[isle] = {}
	var tiles: Dictionary = _cover[isle]
	var id: String = b["type"]
	for dy in range(-reach - 1, reach + 2):
		for dx in range(-reach - 1, reach + 2):
			var h := c + Vector2i(dx, dy)
			if Tile.distance(h, c) <= reach:
				if not tiles.has(h):
					tiles[h] = {}
				tiles[h][id] = true


func _claim_now(b: Dictionary, area: Dictionary, older: Dictionary) -> Array[Vector2i]:
	var own: Array[Vector2i] = []
	var c := hub(b)
	for f in _fields_of.get(b.get("_pid", -1), []):
		if Tile.distance(f["tiles"][0], c) <= area["radius"]:
			for h in f["tiles"]:
				own.append(h)
	own.resize(mini(own.size(), area["tiles"]))
	if own.size() >= area["tiles"]:
		return own
	var taken := older.duplicate()
	for h in own:
		taken[h] = true
	own.append_array(_nearest_area(b, area, taken, area["tiles"] - own.size()))
	return own


func _drop_walk_grids() -> void:
	_walk_ready = false
	_walk_grids.clear()
	_walk_box.clear()


## Builds the carriers' walking grids now, while the game loads, instead of at the first dispatch (73 ms on the start map).
func prepare_walking() -> void:
	_ensure_walk_grids()


func _ensure_walk_grids() -> void:
	if _walk_ready:
		return
	for i in islands.size():
		_build_walk_grid(i)
	_walk_ready = true


func _build_walk_grid(isle: int) -> void:
	var minx := 2147483647
	var miny := 2147483647
	var maxx := -2147483648
	var maxy := -2147483648
	var any := false
	for h in island:
		if island[h] != isle:
			continue
		any = true
		minx = mini(minx, h.x)
		miny = mini(miny, h.y)
		maxx = maxi(maxx, h.x)
		maxy = maxi(maxy, h.y)
	if not any:
		return
	var box := Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1)
	_walk_box[isle] = box
	var grid := AStarGrid2D.new()
	grid.region = box
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_AT_LEAST_ONE_WALKABLE
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	_walk_grids[isle] = grid
	for y in range(box.position.y, box.position.y + box.size.y):
		for x in range(box.position.x, box.position.x + box.size.x):
			_store_walk_cell(isle, Vector2i(x, y))


func _store_walk_cell(isle: int, h: Vector2i) -> void:
	if not _walk_grids.has(isle):
		return
	var grid: AStarGrid2D = _walk_grids[isle]
	if not grid.is_in_boundsv(h):
		return
	var blocked: bool = island.get(h, -1) != isle or terrain.get(h, T.DEEP) in WATER
	grid.set_point_solid(h, blocked)
	if not blocked:
		grid.set_point_weight_scale(h, walk_time(h) / ROAD_TIME)


func _note_change(tiles: Array, was_road: bool) -> void:
	road_touch.clear()
	for t in tiles:
		if was_road or is_road(t):
			road_touch[t] = true
		_refresh_walk_point(t)


func _refresh_walk_point(h: Vector2i) -> void:
	if not _walk_ready:
		return
	for isle in _walk_box:
		if (_walk_box[isle] as Rect2i).has_point(h):
			_store_walk_cell(isle, h)
