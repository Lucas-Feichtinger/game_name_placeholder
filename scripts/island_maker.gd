class_name IslandMaker
## Shapes the islands. Each one follows a hand-made plan (PLANS: bays, capes, plateaus, mountain ranges, rivers),
## and noise roughens it, so every island has its own character and still looks grown, not drawn.
##
## The result is a handful of smooth fields, one value per tile (World.fields). The height of the land anywhere,
## also between tiles, comes from them through surface(), which turns the smooth plateau fields into sharp cliffs or
## gentle ramps. World reads its building rules off the tile middles; Land works out the fine surface that is drawn.

const COAST := 0.6      # an island's shore lies about this share of its radius from the middle
const PLATEAU := 2.2    # height of the first plateau, in world units (4 levels)
const UPLAND := 2.75    # the second plateau stands this much higher again (5 levels)
const SEA_CLIFF := 2.4  # height of the land behind a cliff coast
const BEACH := 0.11     # slope of the shore, above and below the water
const CLIFF_EDGE := 0.4 # half the width of a cliff's face on the map
const MARGIN := 11.0    # how far out to sea the fields are worked out
const STEP := 0.55      # height of one level (TerrainChunk.STEP)

## The plans. Places are shares of the coast radius from the island's middle: x east, y south (toward the camera).
## Angles in degrees: 0 east, 90 south, 180 west, 270 north.
##   bays:   [angle, radius, how deep it reaches in]: sheltered water, a sand beach, flat land behind: a harbour site
##   capes:  [angle, radius, how far it reaches out]
##   cliffs: [from angle, to angle]: stretches of cliff coast
##   high:   [x, y, half width, half depth, turn, level (1 plateau, 2 upland), [angles of its ramps]]
##   peaks:  [x, y, half width, half depth, turn, height]: a range of summits, highest in the middle
##   towers: [x, y, half width, half depth]: limestone pillars, as along the Li river (the east only)
##   rivers: [spring x, spring y, index of the bay it runs to, width]
##   open:   [x, y, radius]: kept free of woods, for towns
const PLANS := {
	"Thera": {"size": 1.1,
		"bays": [[82, 0.32, 0.5], [184, 0.2, 0.34], [-6, 0.24, 0.36]],
		"capes": [[126, 0.24, 0.16], [50, 0.2, 0.12], [222, 0.25, 0.08], [20, 0.18, 0.08]],
		"cliffs": [[106, 168], [34, 64], [206, 340]],
		"high": [[-0.14, -0.46, 0.76, 0.38, -8, 1, [64, 124]], [-0.2, -0.55, 0.54, 0.26, -8, 2, [72, 148]],
			[-0.46, 0.52, 0.19, 0.15, 24, 1, [-60]], [-0.48, 0.53, 0.12, 0.09, 24, 2, [-30]],
			[0.62, -0.34, 0.25, 0.2, 34, 1, [120, 225]], [0.58, 0.46, 0.22, 0.17, -24, 1, [150, 280]],
			[-0.66, 0.1, 0.16, 0.2, 10, 1, [0, 80]]],
		"peaks": [[-0.36, -0.6, 0.3, 0.2, -14, 14.0], [0.04, -0.68, 0.2, 0.13, 8, 10.0], [0.36, -0.6, 0.2, 0.15, 18, 8.5],
			[-0.14, -0.5, 0.1, 0.12, 0, 7.0], [0.72, 0.26, 0.1, 0.15, 12, 5.0]],
		"rivers": [[0.03, -0.5, 0, 1.0], [-0.56, -0.42, 1, 0.75]],
		"open": [[0.05, 0.22, 0.34]]},
	"Naxos": {"size": 1.05,
		"bays": [[188, 0.36, 0.46], [66, 0.24, 0.34]],
		"capes": [[230, 0.24, 0.16], [140, 0.22, 0.12], [20, 0.2, 0.1]],
		"cliffs": [[214, 400], [128, 150]],
		"high": [[0.22, -0.12, 0.56, 0.72, 12, 1, [95, 170, 235]], [0.28, -0.18, 0.36, 0.5, 12, 2, [110, 200]]],
		"peaks": [[0.36, -0.3, 0.2, 0.3, 12, 14.0], [0.3, 0.12, 0.16, 0.18, 0, 9.0], [-0.22, -0.62, 0.2, 0.13, -20, 6.5]],
		"rivers": [[0.1, -0.2, 0, 0.85]],
		"open": [[-0.35, 0.1, 0.3]]},
	"Kythos": {"size": 1.16,  # a crescent round a drowned crater, like Santorini
		"bays": [[96, 0.5, 0.95], [-20, 0.24, 0.24]],
		"capes": [[40, 0.24, 0.2], [146, 0.24, 0.2]],
		"cliffs": [[168, 332], [20, 60]],
		"high": [[-0.2, -0.46, 0.66, 0.4, -12, 1, [80, 20]]],
		"peaks": [[-0.34, -0.56, 0.36, 0.2, -14, 8.0]],
		"rivers": [],
		"open": [[0.45, -0.2, 0.3]]},
	"Lianhua": {"size": 1.12,  # wide wet lowlands for rice, with pillars of rock standing in them
		"bays": [[196, 0.38, 0.48], [74, 0.26, 0.36]],
		"capes": [[236, 0.22, 0.16], [120, 0.24, 0.14], [10, 0.22, 0.14]],
		"cliffs": [[300, 352]],
		"high": [[0.34, -0.42, 0.46, 0.34, 18, 1, [75, 130, 190]]],
		"peaks": [[0.42, -0.52, 0.3, 0.2, 18, 8.0]],
		"towers": [[-0.3, -0.42, 0.34, 0.24], [0.42, 0.34, 0.26, 0.2], [-0.2, 0.62, 0.2, 0.12]],
		"rivers": [[0.22, -0.4, 0, 1.0], [0.4, -0.3, 1, 0.8]],
		"open": [[-0.05, 0.08, 0.34]]},
	"Yushan": {"size": 1.07,  # the jade mountain: one great summit over stepped highlands
		"bays": [[212, 0.36, 0.42], [52, 0.26, 0.34]],
		"capes": [[170, 0.22, 0.14], [300, 0.24, 0.12]],
		"cliffs": [[238, 400], [86, 140]],
		"high": [[0.06, -0.08, 0.74, 0.64, 0, 1, [60, 130, 215]], [0.08, -0.16, 0.5, 0.42, 0, 2, [85, 200]]],
		"peaks": [[0.1, -0.24, 0.36, 0.3, 0, 15.0]],
		"towers": [[-0.52, 0.46, 0.2, 0.14]],
		"rivers": [[-0.16, -0.1, 0, 0.8]],
		"open": [[-0.42, 0.05, 0.28]]},
	"Melos": {"size": 1.18,  # low and gentle: clay, vines and olives
		"bays": [[292, 0.4, 0.42], [130, 0.28, 0.28]],
		"capes": [[250, 0.26, 0.14], [20, 0.26, 0.12]],
		"cliffs": [[30, 96]],
		"high": [[0.3, 0.24, 0.5, 0.4, 24, 1, [200, 260]]],
		"peaks": [[0.48, 0.34, 0.22, 0.18, 0, 4.5]],
		"rivers": [],
		"open": [[-0.2, 0.05, 0.4]]},
	"Skyros": {"size": 1.2,  # a fortress: cliffs all round and one beach
		"bays": [[98, 0.36, 0.36]],
		"capes": [[150, 0.24, 0.12], [50, 0.24, 0.12]],
		"cliffs": [[126, 420]],
		"high": [[0.0, -0.22, 0.78, 0.58, 0, 1, [92]]],
		"peaks": [[-0.26, -0.5, 0.34, 0.2, -10, 7.0]],
		"rivers": [],
		"open": [[0.0, 0.1, 0.45]]},
	"Anafi": {"size": 1.12,
		"bays": [[24, 0.4, 0.34]],
		"capes": [[70, 0.26, 0.14], [330, 0.26, 0.1]],
		"cliffs": [[150, 280]],
		"high": [[-0.3, -0.12, 0.44, 0.46, 0, 1, [20, 70]]],
		"peaks": [[-0.42, -0.24, 0.24, 0.24, 0, 5.5]],
		"rivers": [],
		"open": [[0.2, 0.15, 0.4]]},
}

## The fields, one float per tile (the first kept out to MARGIN at sea):
##   coast   how far inland (+) or out to sea (-) a tile lies, in world units; the shoreline is 0
##   ground  height of the open land over the shore: a slow rise inland and gentle swells
##   high1, high2  distance inside (+) or outside (-) the edge of a plateau and of the upland on it
##   ramp1, ramp2  half the width of that edge: narrow is a cliff, wide is a slope
##   bluff   height the land behind a cliff coast is lifted to
##   peak    height of the mountains
##   wood    over 0: forest
##   wet     0 dry .. 1 lush: river banks, bays, hollows
const FIELDS := ["coast", "ground", "high1", "ramp1", "high2", "ramp2", "bluff", "peak", "wood", "wet"]


## A summit: a ridge of rock with flat, steep sides. Mountains are many of these grown into each other, all dipping the
## same way, which gives them the sharp crests and broad slanting faces of limestone.
class Summit:
	var at: Vector2
	var top: float
	var sides := PackedVector3Array()  # each side a plane: its fall along x and y, and how much later than the middle it begins

	func _init(p: Vector2, height: float, dip: float, r: RandomNumberGenerator, steep := 1.0) -> void:
		at = p
		top = height
		var ridge := sqrt(height) * r.randf_range(0.3, 0.75)  # half as long as the crest
		for c: Array in [[0.0, 0.95, 1.3, 0.0], [180.0, 2.3, 3.4, 0.0], [84.0, 1.7, 2.5, 1.0], [-92.0, 1.7, 2.5, 1.0],  # broad face, scarp, the two ends
				[48.0, 1.35, 2.0, 0.7], [128.0, 2.0, 2.9, 0.8], [-52.0, 1.3, 2.0, 0.7]]:  # and corners broken off
			var n := Vector2.from_angle(dip + deg_to_rad(c[0] + r.randf_range(-14.0, 14.0)))
			var fall := r.randf_range(c[1], c[2]) * steep
			sides.append(Vector3(n.x * fall, n.y * fall, fall * ridge * float(c[3]) * r.randf_range(0.75, 1.25)))

	## Raises a grid of heights to this summit where it stands higher. The grid's first value lies at `origin`,
	## `cell` units between values; only its rows from..to are there.
	func raise(heights: PackedFloat32Array, cols: int, from: int, to: int, origin: Vector2, cell: float) -> void:
		var n := sides.size()
		var reach := top * 1.2 + 3.0
		for j in range(maxi(from, ceili((at.y - reach - origin.y) / cell)), mini(to, floori((at.y + reach - origin.y) / cell) + 1)):
			var dy := origin.y + j * cell - at.y
			var x0 := -reach
			var x1 := reach
			for s in sides:  # where this row enters and leaves the summit's outline
				var room := top - dy * s.y + s.z
				if s.x > 0.001:
					x1 = minf(x1, room / s.x)
				elif s.x < -0.001:
					x0 = maxf(x0, room / s.x)
				elif room < 0.0:
					x1 = x0
			var row := (j - from) * cols
			for i in range(maxi(0, ceili((at.x + x0 - origin.x) / cell)), mini(cols, floori((at.x + x1 - origin.x) / cell) + 1)):
				var dx := origin.x + i * cell - at.x
				var down := 0.0
				for k in n:
					var s := sides[k]
					down = maxf(down, dx * s.x + dy * s.y - s.z)
				if top - down > heights[row + i]:
					heights[row + i] = top - down


## Height of the land from the fields at one point: the one formula for tiles and for the fine surface.
static func surface(coast: float, ground: float, high1: float, ramp1: float, high2: float, ramp2: float, bluff: float, peak: float) -> float:
	var y := maxf(coast, -9.0) * BEACH
	if coast <= 0.0:
		return y if bluff < 0.05 else y - minf(bluff, 1.0) * minf(-coast * 0.35, 0.5)  # deep water under a cliff
	y = minf(y, 0.35)
	var t := clampf((coast - 1.0) / 8.0, 0.0, 1.0)
	y += ground * t * t * (3.0 - 2.0 * t)
	var land := clampf(coast / 1.0, 0.0, 1.0)  # plateaus and bluffs that reach the sea end in a wall at the water
	land = land * land * (3.0 - 2.0 * land)
	var s1 := clampf(high1 / ramp1 * 0.5 + 0.5, 0.0, 1.0)
	s1 = s1 * s1 * (3.0 - 2.0 * s1)
	var s2 := clampf(high2 / ramp2 * 0.5 + 0.5, 0.0, 1.0)
	s2 = s2 * s2 * (3.0 - 2.0 * s2)
	y += maxf(PLATEAU * s1 + UPLAND * s2, bluff) * land
	return y + peak * clampf(coast / 3.0, 0.0, 1.0)


## `from`: where on the noise the world's corner lies (World.noise_from), for noise in world units.
static func _noise(s: int, wave: float, octaves := 3, from := Vector2.ZERO) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.offset = Vector3(from.x, from.y, 0.0)
	n.seed = s
	n.frequency = 1.0 / wave
	n.fractal_octaves = octaves
	return n


static func _smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _at(angle: float, d: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(angle)) * d


## From a plan to the ground (both from the island's middle, in shares of its coast radius): a plan with "stretch",
## [factor, angle], is drawn out along that angle and narrowed across it. `back`: the other way round.
static func _drawn(plan: Dictionary, q: Vector2, back := false) -> Vector2:
	if not plan.has("stretch"):
		return q
	var turn := deg_to_rad(plan["stretch"][1])
	var f: float = plan["stretch"][0]
	var o := q.rotated(-turn)
	return (Vector2(o.x / f, o.y * f) if back else Vector2(o.x * f, o.y / f)).rotated(turn)


## Fills the world: fields, terrain, levels, island numbers and rivers (which can also be drawn later, _rivers).
static func make(w: World, seed_: int, with_rivers := true) -> void:
	var n := w.cols * w.rows
	var f := {}
	for k in FIELDS:
		var a := PackedFloat32Array()
		a.resize(n)
		f[k] = a
	f["coast"].fill(-40.0)
	f["ramp1"].fill(CLIFF_EDGE)
	f["ramp2"].fill(CLIFF_EDGE)
	f["high1"].fill(-40.0)
	f["high2"].fill(-40.0)
	f["wood"].fill(-1.0)
	var who := PackedInt32Array()
	who.resize(n)
	who.fill(-1)
	w.harbours.clear()
	w.summits.clear()
	for i in w.islands.size():
		_island(w, i, seed_, f, who)
	if w.coast > 1:
		_calm(w, f["coast"])
	_fill_ponds(w, f)
	_tidy(w, f["high1"])
	_tidy(w, f["high2"])
	for o: Dictionary in w.posts:
		_outpost(w, o, seed_, f, who)
	w.fields = f
	_tiles(w, seed_, who)
	w.rivers.clear()
	if with_rivers:
		for i in w.islands.size():
			_rivers(w, i, seed_)
	for o: Dictionary in w.posts:
		_give_away(w, o)


## What an island lacks to be played on: empty if it is good. `grand`: it needs a mountain and a plateau too. `town`: so
## many flat low tiles must lie within 30 tiles of its harbour bay.
static func problems(w: World, i: int, sea: Sea, grand := true, town := 0.0) -> Array[String]:
	var out: Array[String] = []
	var name: String = w.islands[i]["name"]
	var land := w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == i)
	var open := land.filter(func(h: Vector2i) -> bool: return w.terrain[h] in World.BUILDABLE).size()
	if open <= land.size() * 0.75:
		out.append("too little of %s can be built on: %d of %d" % [name, open, land.size()])
	if not land.any(func(h: Vector2i) -> bool: return w.terrain[h] == World.T.ROCK and (w.level[h] >= 8 or not grand)):
		out.append("%s has no mountain" % name)
	if grand and not land.any(func(h: Vector2i) -> bool: return w.shelf.get(h, 0) >= 3 and w.terrain[h] == World.T.GRASS):
		out.append("%s has no plateau to build on" % name)
	if not land.any(func(h: Vector2i) -> bool: return w.terrain[h] == World.T.SAND):
		out.append("%s has no beach" % name)
	if town > 0.0 and town_room(w, i) < town:
		out.append("%s has too little room for a town: %d" % [name, town_room(w, i)])
	if dock_at_bay(w, i, sea) == Vector2i.MAX:
		out.append("%s has no room for a harbour at its bay" % name)
	var shore: String = "fishery" if w.region(i) == "west" else "saltworks"
	if not land.any(func(h: Vector2i) -> bool: return range(4).any(func(r: int) -> bool: return w.check(shore, h, r).is_empty())):
		out.append("%s has no place for a %s" % [name, shore])
	return out


## Flat low tiles within 30 tiles of the island's harbour bay.
static func town_room(w: World, i: int) -> int:
	var n := 0
	for h in Tile.within(Tile.from_plane(w.harbours[i]), 30):
		if w.island.get(h, -1) == i and w.terrain[h] in World.BUILDABLE and w.level[h] <= 4:
			n += 1
	return n


## Where ships would tie up at a harbour by the island's main bay, or Vector2i.MAX if none fits.
static func dock_at_bay(w: World, i: int, sea: Sea) -> Vector2i:
	var bay: Vector2 = w.harbours[i]
	var best := INF
	var dock := Vector2i.MAX
	for h in Tile.within(Tile.from_plane(bay), 28):
		var d := Tile.to_plane(h).distance_to(bay)
		if d < best and w.island.get(h, -1) == i:
			for r in 4:
				if w.check("warehouse", h, r).is_empty():
					var b := {"tiles": w.footprint("warehouse", h, r), "rot": r}
					if sea.has_dock(b):
						best = d
						dock = sea.dock(b)
	return dock


## Raises an outpost's rock out of the sea: a rounded rectangle with a ragged shore, cliffs all round, flat on top.
static func _outpost(w: World, o: Dictionary, seed_: int, f: Dictionary, who: PackedInt32Array) -> void:
	var mid: Vector2 = o["center"]
	var half: Vector2 = o["half"]
	if mid.x + half.x > w.cols * Tile.SIZE or mid.y + half.y > w.rows * Tile.SIZE:
		return  # a small test map
	var ragged := _noise(seed_ + 21, 5.0, 2)
	var lo := Tile.from_plane(mid - half - Vector2(MARGIN, MARGIN))
	var hi := Tile.from_plane(mid + half + Vector2(MARGIN, MARGIN))
	for y in range(maxi(lo.y, 0), mini(hi.y + 1, w.rows)):
		for x in range(maxi(lo.x, 0), mini(hi.x + 1, w.cols)):
			var p := Tile.to_plane(Vector2i(x, y))
			var q := ((p - mid) / half).abs()
			var c := (1.0 - pow(pow(q.x, 3.0) + pow(q.y, 3.0), 1.0 / 3.0)) * minf(half.x, half.y) + ragged.get_noise_2dv(p) * 1.1
			var k := y * w.cols + x
			if c <= f["coast"][k]:
				continue
			f["coast"][k] = c
			f["ground"][k] = 0.0
			f["high1"][k] = -40.0
			f["high2"][k] = -40.0
			f["wood"][k] = -1.0
			f["wet"][k] = 0.0
			f["bluff"][k] = o["high"] - 0.35 if c > -3.0 else 0.0
			if o.has("kind"):  # low: level under what is built, and a beach in the south
				f["bluff"][k] = (o["high"] - clampf(c * BEACH, 0.0, 0.35)) * (1.0 - smoothstep(World.SITE_BEACH.x, World.SITE_BEACH.y, p.y - mid.y)) if c > -3.0 else 0.0
			who[k] = -1


## What the outpost stands on belongs to no island and is closed to everybody; so is the water under its quay and pier.
static func _give_away(w: World, o: Dictionary) -> void:
	var mid: Vector2 = o["center"]
	var lo := Tile.from_plane(mid - o["half"] - Vector2(MARGIN, MARGIN))
	var hi := Tile.from_plane(mid + o["half"] + Vector2(MARGIN, MARGIN))
	var over := World.built_on(o)
	var open := {}  # of a site: where one can stand
	for y in range(maxi(lo.y, 0), mini(hi.y + 1, w.rows)):
		for x in range(maxi(lo.x, 0), mini(hi.x + 1, w.cols)):
			var h := Vector2i(x, y)
			if w.island.get(h, -1) >= 0:
				continue
			var p := Tile.to_plane(h) - mid
			var built := over.any(func(r: Rect2) -> bool: return r.grow(0.2 if o.has("kind") else 0.5).has_point(p) \
				or (o.has("kind") and Tile.from_plane(mid + r.get_center()) == h))  # soldiers walk close past what stands on a site
			if w.island.has(h) or built:
				w.island.erase(h)
				w.level.erase(h)
				w.shelf.erase(h)
				w.stacks.erase(h)
				w.outposts[h] = World.T.ROCK
				if not built and o.has("kind"):
					open[h] = true
			elif w.terrain[h] == World.T.SHALLOW:
				w.outposts[h] = World.T.SHALLOW
	w.stand_outposts()
	var from: Array[Vector2i] = [Tile.from_plane(mid + Vector2(0, World.SITE_BEACH.y))]
	while from and open:  # all that can be reached from the beach, and not past a corner only
		var h: Vector2i = from.pop_back()
		if open.erase(h):
			w.sites[h] = World.SITE_LAND + w.posts.find(o)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				from.append(h + d)


## Works out the fields round one island.
static func _island(w: World, index: int, seed_: int, f: Dictionary, who: PackedInt32Array) -> void:
	var isle: Dictionary = w.islands[index]
	var plan: Dictionary = isle["plan"] if isle.has("plan") else PLANS[isle["name"]]
	var mid: Vector2 = isle["center"]
	var R: float = isle["radius"] * COAST * plan["size"]
	var s: int = isle.get("dice", seed_ * 31 + index * 101)
	# shape noises follow the island's size, so a small island is as finely shaped as a big one
	var bend_x := _noise(s + 1, 1.15, 2)
	var bend_y := _noise(s + 2, 1.15, 2)
	var ragged := _noise(s + 3, 0.62, 3)
	var nibble := _noise(s + 9, 0.34, 2)
	# land noises are in world units: a hill is a hill on every island
	var swell := _noise(seed_ + 3, 42.0, 2, w.noise_from)
	var edge := _noise(seed_ + 6, 26.0, 3, w.noise_from)
	var edge2 := _noise(seed_ + 16, 22.0, 3, w.noise_from)
	var strike := _noise(seed_ + 4, 60.0, 1, w.noise_from)
	var knolls := _noise(seed_ + 2, 30.0, 2, w.noise_from)
	var bluffs := _noise(seed_ + 5, 34.0, 2, w.noise_from)
	var woods := _noise(seed_ + 1, 30.0, 4, w.noise_from)
	var damp := _noise(seed_ + 8, 48.0, 2, w.noise_from)

	var bays: Array = []
	for b: Array in plan["bays"]:
		bays.append([_at(b[0], 1.02 - b[2] * 0.5), b[1], b[2], _at(b[0], 1.0)])
	w.harbours.append(mid + _drawn(plan, _at(plan["bays"][0][0], 1.02 - plan["bays"][0][2] * 0.5 - plan["bays"][0][1] * 0.8)) * R)
	var capes: Array = []
	for b: Array in plan["capes"]:
		capes.append([_at(b[0], 0.92), b[1], b[2]])
	var highs: Array = []
	for h: Array in plan["high"]:
		var turn := deg_to_rad(h[4])
		var ramps: Array = []
		for a: float in h[6]:
			var rim := Vector2(cos(deg_to_rad(a)) * h[2], sin(deg_to_rad(a)) * h[3]).rotated(turn) + Vector2(h[0], h[1])
			ramps.append(rim * R)
		highs.append([Vector2(h[0], h[1]), Vector2(1.0 / h[2], 1.0 / h[3]), -turn, minf(h[2], h[3]) * R, h[5], ramps])
	var bend: float = plan.get("bend", 0.17)         # how far the noise bends the plan ...
	var rough: float = plan.get("ragged", 1.0) * 0.16  # ... and frays its coast
	var nibbled := 0.55
	if w.coast > 1:  # long sweeps of beach, no curls ("beaches get built too swirly", user, 2026-12-22)
		bend *= 0.62
		rough *= 0.6
		nibbled = 0.25
	var to_world := func(q: Vector2) -> Vector2:  # a place in the plan, bent as the island is
		return mid + _drawn(plan, q - Vector2(bend_x.get_noise_2dv(q), bend_y.get_noise_2dv(q)) * bend) * R
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var first := w.summits.size()
	var summit := func(p: Vector2, top: float, steep := 1.0) -> void:
		for b: Array in bays:
			if (p - mid).distance_to(_drawn(plan, b[0]) * R) < b[1] * R * 1.2 + top * 0.5:
				return
		var dip := deg_to_rad(166.0 + strike.get_noise_2dv(p) * 60.0 + rng.randf_range(-12.0, 12.0))  # broad faces to the left, into the sun
		w.summits.append(Summit.new(p, top, dip, rng, steep))
	for a: Array in plan["peaks"]:
		var cell := 5.2
		var wide: float = a[2] * R
		var deep: float = a[3] * R
		for gy in range(-ceili(deep / cell), ceili(deep / cell) + 1):
			for gx in range(-ceili(wide / cell), ceili(wide / cell) + 1):
				var o := Vector2(gx + (0.5 if posmod(gy, 2) else 0.0), gy) + Vector2(rng.randf_range(-0.36, 0.36), rng.randf_range(-0.36, 0.36))
				if gx == 0 and gy == 0:
					o = Vector2.ZERO
				var far := (o * cell / Vector2(wide, deep)).length()
				if far > 1.0 or (far > 0.3 and rng.randf() < 0.14):
					continue
				summit.call(to_world.call(Vector2(a[0], a[1]) + (o * cell / R).rotated(deg_to_rad(a[4]))), a[5] * (0.22 + 0.78 * _smooth(1.0 - far * 0.9)) * (1.0 if far == 0.0 else rng.randf_range(0.6, 0.98)))
	var span := ceili(R / 21.0)  # bare rocky knolls in the open: stone for quarries
	for gy in range(-span, span + 1):
		for gx in range(-span, span + 1):
			var p := mid + (Vector2(gx, gy) + Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))) * 21.0
			var q := (p - mid) / R
			if q.length() > 0.74 or knolls.get_noise_2dv(p) < 0.02 or plan["open"].any(func(o: Array) -> bool: return q.distance_to(Vector2(o[0], o[1])) < o[2] * 0.8):
				continue
			for n in rng.randi_range(2, 5):
				summit.call(p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 4.5), rng.randf_range(1.8, 4.2))
	for t: Array in plan.get("towers", []):  # pillars, one in most cells of a loose grid, each its own height
		var cell := 8.5
		var wide: float = t[2] * R
		var deep: float = t[3] * R
		for gy in range(-ceili(deep / cell), ceili(deep / cell) + 1):
			for gx in range(-ceili(wide / cell), ceili(wide / cell) + 1):
				var o := (Vector2(gx, gy) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))) * cell
				if (o / Vector2(wide, deep)).length() < 1.0 and rng.randf() < 0.72:
					summit.call(to_world.call(Vector2(t[0], t[1]) + o / R), rng.randf_range(5.0, 11.0), 2.6)

	var coast: PackedFloat32Array = f["coast"]
	var ground: PackedFloat32Array = f["ground"]
	var high1: PackedFloat32Array = f["high1"]
	var ramp1: PackedFloat32Array = f["ramp1"]
	var high2: PackedFloat32Array = f["high2"]
	var ramp2: PackedFloat32Array = f["ramp2"]
	var bluff: PackedFloat32Array = f["bluff"]
	var peak: PackedFloat32Array = f["peak"]
	var wood: PackedFloat32Array = f["wood"]
	var wet: PackedFloat32Array = f["wet"]

	var reach := R * 1.45 * maxf(1.0, plan.get("stretch", [1.0])[0]) + MARGIN
	var lo := Tile.from_plane(mid - Vector2(reach, reach))
	var hi := Tile.from_plane(mid + Vector2(reach, reach))
	for k in range(first, w.summits.size()):
		(w.summits[k] as Summit).raise(peak, w.cols, 0, w.rows, Vector2.ZERO, Tile.SIZE)
	for ty in range(maxi(0, lo.y), mini(w.rows, hi.y + 1)):
		for tx in range(maxi(0, lo.x), mini(w.cols, hi.x + 1)):
			var p := Vector2(tx, ty) * Tile.SIZE
			var q0 := _drawn(plan, (p - mid) / R, true)
			var q := q0 + Vector2(bend_x.get_noise_2dv(q0), bend_y.get_noise_2dv(q0)) * bend
			var d := q.length()
			if d > 1.5:
				continue
			var e := 1.0 - d + ragged.get_noise_2dv(q0) * rough * _smooth((d - 0.3) / 0.5)
			var shelter := 0.0  # 1 in and round a bay: low, sandy, open
			var bite := 1.0 + nibble.get_noise_2dv(q0) * nibbled  # no bay is a circle
			for b: Array in bays:
				var o: Vector2 = q - b[0]
				var r := o.length() / float(b[1])
				if o.dot(b[3]) > 0.0:  # its mouth, a little narrower, always open to the sea
					r = minf(r, absf(o.dot((b[3] as Vector2).orthogonal())) / (float(b[1]) * 0.6))
				shelter = maxf(shelter, _smooth((1.75 - r) / 0.75))
				r *= bite
				if r < 1.0:
					e -= b[2] * 1.15 * _smooth(1.0 - r)
			for b: Array in capes:
				var r := q.distance_to(b[0]) / float(b[1])
				if r < 1.0:
					e += b[2] * _smooth(1.0 - r)
			var k := ty * w.cols + tx
			var c := e * R
			if c <= coast[k]:
				continue
			coast[k] = c
			who[k] = index
			if c < -MARGIN:
				continue
			# cliff coast: along the planned stretches and wherever the noise says so, never in a bay
			var angle := fposmod(rad_to_deg(q0.angle()), 360.0)
			var steep := _smooth((bluffs.get_noise_2dv(p) - 0.1) / 0.16)
			for a: Array in plan["cliffs"]:
				var into := minf(fposmod(angle - a[0], 360.0), fposmod(a[1] - angle, 360.0))
				if fposmod(angle - a[0], 360.0) <= a[1] - a[0]:
					steep = maxf(steep, _smooth(into / 7.0) * _smooth((bluffs.get_noise_2dv(p) + 0.42) / 0.3))
			steep *= 1.0 - shelter
			bluff[k] = SEA_CLIFF * steep * (0.75 + 0.35 * edge2.get_noise_2dv(p)) * (1.0 - _smooth((c - 5.0) / 20.0))
			if c < -2.0:
				continue
			# the plateaus: distance to the nearest planned edge, roughened; ramps open where the plan has them
			var m1 := -40.0
			var m2 := -40.0
			var r1 := 0.0
			var r2 := 0.0
			for h: Array in highs:
				var o: Vector2 = ((q - h[0]) as Vector2).rotated(h[2]) * (h[1] as Vector2)
				var m: float = (1.0 - o.length()) * h[3]
				if h[4] == 1:
					m1 = maxf(m1, m)
				else:
					m2 = maxf(m2, m)
				for rim: Vector2 in h[5]:
					var open := _smooth(1.45 - (q0 * R).distance_to(rim) / 10.0)
					if h[4] == 1:
						r1 = maxf(r1, open)
					else:
						r2 = maxf(r2, open)
			m1 += edge.get_noise_2dv(p) * 7.0 - shelter * 9.0
			m2 += edge2.get_noise_2dv(p) * 6.0 - shelter * 12.0
			high1[k] = m1
			high2[k] = minf(m2, m1 - 2.5)  # the upland always stands on the plateau, a step back from its edge
			ramp1[k] = lerpf(CLIFF_EDGE, 6.5, r1)
			ramp2[k] = lerpf(CLIFF_EDGE, 6.0, r2)
			var mt := peak[k]
			ground[k] = 0.1 + 0.9 * _smooth(c / (R * 0.7)) + swell.get_noise_2dv(p) * 0.75 * (1.0 - shelter * 0.7)
			var clearing := 0.0
			for o: Array in plan["open"]:
				clearing = maxf(clearing, _smooth((1.25 - q.distance_to(Vector2(o[0], o[1])) / float(o[2])) / 0.5))
			wood[k] = woods.get_noise_2dv(p) - 0.12 + 0.12 * _smooth(m1 / 8.0) + 0.16 * _smooth(mt / 1.5) - clearing * 0.45 - shelter * 0.3
			wet[k] = clampf((0.36 if isle["region"] == "west" else 0.58) + damp.get_noise_2dv(p) * 0.55 + shelter * 0.3 - _smooth(m1 / 6.0) * 0.26 - _smooth(mt) * 0.2, 0.0, 1.0)


## Draws the coast out into long, easy lines: what is narrower than a few tiles, a hook, a spit or a slit, melts away.
## Only the strip along the shore is worked on.
static func _calm(w: World, coast: PackedFloat32Array) -> void:
	const FAR := 4
	var strip := PackedInt32Array()
	for y in range(FAR, w.rows - FAR):
		for x in range(FAR, w.cols - FAR):
			var k := y * w.cols + x
			if absf(coast[k]) < 9.0:
				strip.append(k)
	for step: int in [1, w.cols, 1, w.cols]:  # twice across, twice down
		var was := coast.duplicate()
		for k in strip:
			var sum := was[k] * 1.4
			for o in range(1, FAR + 1):
				sum += (clampf(was[k - o * step], -14.0, 14.0) + clampf(was[k + o * step], -14.0, 14.0)) * (1.3 - o * 0.22)
			coast[k] = sum / 7.4
	var seen := {}  # what is left standing alone in the sea, a few tiles of it, sinks
	for k in strip:
		if coast[k] <= 0.0 or seen.has(k):
			continue
		var lot := PackedInt32Array([k])
		seen[k] = true
		var at := 0
		while at < lot.size() and lot.size() < 90:
			for o: int in [-1, 1, -w.cols, w.cols]:
				var n := lot[at] + o
				if n >= 0 and n < coast.size() and coast[n] > 0.0 and not seen.has(n):
					seen[n] = true
					lot.append(n)
			at += 1
		if at == lot.size():
			for n in lot:
				coast[n] = -3.0


## Water the sea can't reach is a hole in the plan, not a lake: it is filled up to the land around it.
static func _fill_ponds(w: World, f: Dictionary) -> void:
	var coast: PackedFloat32Array = f["coast"]
	var open := PackedByteArray()
	open.resize(coast.size())
	var stack := PackedInt32Array([0])
	open[0] = 1
	while not stack.is_empty():
		var k := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		var x := k % w.cols
		for n: int in [k - 1 if x else -1, k + 1 if x < w.cols - 1 else -1, k - w.cols, k + w.cols]:
			if n >= 0 and n < coast.size() and not open[n] and coast[n] <= 0.0:
				open[n] = 1
				stack.append(n)
	var holes: Array[int] = []
	for k in coast.size():
		if coast[k] <= 0.0 and not open[k]:
			holes.append(k)
	while not holes.is_empty():  # from the rim inward
		var left: Array[int] = []
		var filled := {}
		for k in holes:
			var sum := 0.0
			var n := 0
			for o: int in [-1, 1, -w.cols, w.cols, -w.cols - 1, -w.cols + 1, w.cols - 1, w.cols + 1]:
				if coast[k + o] > 0.0:
					sum += coast[k + o]
					n += 1
			if n:
				filled[k] = sum / n
			else:
				left.append(k)
		for k: int in filled:
			coast[k] = filled[k]
		if filled.is_empty():
			break
		holes = left


## Takes away what the noise leaves of a plateau's edge: bits of it (or gaps in it) only a few tiles across, which would
## look like molehills.
static func _tidy(w: World, high: PackedFloat32Array) -> void:
	const FEW := 22
	var around := [-1, 1, -w.cols, w.cols, -w.cols - 1, -w.cols + 1, w.cols - 1, w.cols + 1]
	var seen := PackedByteArray()
	seen.resize(high.size())
	for start in range(w.cols + 1, high.size() - w.cols - 1):
		if seen[start] or high[start] < -3.0 or (high[start] <= 0.0 and high[start - 1] <= 0.0 and high[start - w.cols] <= 0.0):
			continue  # seen already, or open land not at the foot of an edge
		var up := high[start] > 0.0
		var patch := PackedInt32Array([start])
		seen[start] = 1
		var at := 0
		while at < patch.size() and (up or patch.size() < FEW):
			for o: int in around:
				var n := patch[at] + o
				if n >= 0 and n < high.size() and not seen[n] and (high[n] > 0.0) == up:
					seen[n] = 1
					patch.append(n)
			at += 1
		if patch.size() < FEW:
			for k in patch:
				high[k] = -0.5 if up else 0.5  # just outside, or just inside


## Reads the building rules off the middle of every tile: what it is, how high it lies, where the cliffs run.
static func _tiles(w: World, seed_: int, who: PackedInt32Array) -> void:
	var f := w.fields
	var coast: PackedFloat32Array = f["coast"]
	var ground: PackedFloat32Array = f["ground"]
	var high1: PackedFloat32Array = f["high1"]
	var ramp1: PackedFloat32Array = f["ramp1"]
	var high2: PackedFloat32Array = f["high2"]
	var ramp2: PackedFloat32Array = f["ramp2"]
	var bluff: PackedFloat32Array = f["bluff"]
	var peak: PackedFloat32Array = f["peak"]
	var wood: PackedFloat32Array = f["wood"]
	w.stacks.clear()
	var sands := _noise(seed_ + 11, 14.0, 2, w.noise_from)
	var shelves := _noise(seed_ + 12, 30.0, 2, w.noise_from)
	for ty in w.rows:
		for tx in w.cols:
			var k := ty * w.cols + tx
			var c := coast[k]
			if c <= -2.0:
				if c > -7.5 + shelves.get_noise_2d(tx * Tile.SIZE, ty * Tile.SIZE) * 4.0 + minf(bluff[k], 1.0) * 2.5:
					w.terrain[Vector2i(tx, ty)] = World.T.SHALLOW
				# a sea stack off the cliffs here and there: rock that ships sail round
				if c < -3.2 and c > -8.0 and bluff[k] > 1.5 and tx > 5 and ty > 5 and tx < w.cols - 6 and ty < w.rows - 6 and Wild.chief(Vector2i(tx, ty), 5, 77):
					w.terrain[Vector2i(tx, ty)] = World.T.ROCK
					w.island[Vector2i(tx, ty)] = who[k]
					w.level[Vector2i(tx, ty)] = 0
					w.stacks[Vector2i(tx, ty)] = true
				continue
			var h := Vector2i(tx, ty)
			if c <= 0.0:
				w.terrain[h] = World.T.SHALLOW
				continue
			w.island[h] = who[k]
			var y := surface(c, ground[k], high1[k], ramp1[k], high2[k], ramp2[k], bluff[k], peak[k])
			var s1 := _smooth(high1[k] / ramp1[k] * 0.5 + 0.5)
			var s2 := _smooth(high2[k] / ramp2[k] * 0.5 + 0.5)
			var shelf := maxf(PLATEAU * s1 + UPLAND * s2, bluff[k] * _smooth(c))
			w.level[h] = maxi(0, roundi((y - 0.35) / STEP))
			var step := roundi(shelf / STEP)
			if step > 0:
				w.shelf[h] = step
			var face := false  # in the face of a cliff
			if (s1 > 0.02 and s1 < 0.98) or (s2 > 0.02 and s2 < 0.98) or (bluff[k] > 0.8 and c < 2.0):
				var p := Tile.to_plane(h)
				var rise := Vector2(w.height_between(p + Vector2(0.6, 0)) - w.height_between(p - Vector2(0.6, 0)), w.height_between(p + Vector2(0, 0.6)) - w.height_between(p - Vector2(0, 0.6))) / 1.2
				face = rise.length() > 0.8
			if peak[k] > 0.8 or face:
				w.terrain[h] = World.T.ROCK
			elif bluff[k] < 0.5 and shelf < 0.6 and c < 3.4 + sands.get_noise_2d(tx * Tile.SIZE, ty * Tile.SIZE) * 3.2:
				w.terrain[h] = World.T.SAND
			elif wood[k] > 0.0:
				w.terrain[h] = World.T.FOREST
			else:
				w.terrain[h] = World.T.GRASS


# --- rivers --------------------------------------------------------------------------

## Each planned river finds its own way from its spring to its bay: downhill where it can, wandering on the flat.
## It ends up as a smooth line with a water level that never rises, and the tiles it covers become river.
static func _rivers(w: World, index: int, seed_: int) -> void:
	var isle: Dictionary = w.islands[index]
	var plan: Dictionary = isle["plan"] if isle.has("plan") else PLANS[isle["name"]]
	var R: float = isle["radius"] * COAST * plan["size"]
	var coast: PackedFloat32Array = w.fields["coast"]
	var wet: PackedFloat32Array = w.fields["wet"]
	var wander := _noise(seed_ + 21, 17.0, 2, w.noise_from)
	for r: Array in plan["rivers"]:
		var b: Array = plan["bays"][r[2]]
		var mouth: Vector2 = isle["center"] + _drawn(plan, _at(b[0], 1.02 - b[2] * 0.5)) * R
		var spring := Tile.from_plane(isle["center"] + _drawn(plan, Vector2(r[0], r[1])) * R)
		if not w.island.has(spring):
			continue  # off the edge of a smaller map
		var path := w._route(spring, Tile.from_plane(mouth), 30000, func(from: Vector2i, to: Vector2i) -> float:
			if to.x < 0 or to.y < 0 or to.x >= w.cols or to.y >= w.rows:
				return -1.0
			var k := to.y * w.cols + to.x
			if coast[k] <= -1.0:
				return 1.0 if Tile.to_plane(to).distance_to(mouth) < b[1] * R * 1.3 else 14.0
			if w.island.get(to, -1) != index:
				return -1.0
			var up := height_of(w, to) - height_of(w, from)
			var cost := 1.0 + absf(wander.get_noise_2dv(Tile.to_plane(to))) * 16.0 + maxf(0.0, up) * 9.0  # it follows the noise's winding zero lines
			if coast[k] < 5.0 and Tile.to_plane(to).distance_to(mouth) > b[1] * R * 1.4:
				cost += 5.0  # not along the beach
			return cost + maxf(0.0, w.fields["peak"][k] - 1.0) * 1.5)
		if path.size() < 8:
			continue
		var pts := PackedVector2Array([Tile.to_plane(path[0])])
		for k in range(3, path.size() - 2, 3):  # every third tile, nudged off the line, then rounded: no grid left in it
			var side := (Tile.to_plane(path[k + 1]) - Tile.to_plane(path[k - 1])).normalized().orthogonal()
			pts.append(Tile.to_plane(path[k]) + side * (float(posmod(hash(path[k]), 100)) / 50.0 - 1.0) * 1.1)
		pts.append(Tile.to_plane(path[path.size() - 1]))
		for pass_ in 3:
			var soft := PackedVector2Array([pts[0]])
			for k in pts.size() - 1:
				soft.append(pts[k].lerp(pts[k + 1], 0.25))
				soft.append(pts[k].lerp(pts[k + 1], 0.75))
			soft.append(pts[pts.size() - 1])
			pts = soft
		# even steps along it, down to just outside the shore
		var line := PackedVector2Array()
		var carry := 0.0
		for k in pts.size() - 1:
			var len_ := pts[k].distance_to(pts[k + 1])
			while carry < len_:
				line.append(pts[k].lerp(pts[k + 1], carry / len_))
				carry += 0.8
			carry -= len_
		var end := line.size()
		for k in line.size():
			if w.field_at("coast", line[k]) < -2.2:
				end = k + 1
				break
		line = line.slice(0, end)
		var level := PackedFloat32Array()
		var half := PackedFloat32Array()
		var y := INF
		for k in line.size():
			var along := k / float(line.size())
			var land := w.height_between(line[k])
			y = minf(y, maxf(land - 0.16, -0.02))  # water never runs uphill; at the shore it meets the sea
			level.append(y)
			half.append(lerpf(0.5, 1.35, smoothstep(0.0, 0.9, along)) * r[3] * (1.0 + 0.16 * wander.get_noise_2dv(line[k] * 2.3)) * smoothstep(-1.5, 6.0, k))  # it wells up narrow
		w.rivers.append({"island": index, "line": line, "level": level, "half": half})
		for k in line.size():
			for h in Tile.within(Tile.from_plane(line[k]), 2):
				var d := Tile.to_plane(h).distance_to(line[k])
				if w.island.get(h, -1) == index and d < half[k] + 0.7:  # no tile beside the river reaches into it
					w.terrain[h] = World.T.RIVER
					w.water[h] = minf(level[k], w.water.get(h, INF))
					w.level[h] = maxi(0, roundi((w.water[h] - 0.2) / STEP))
			for h in Tile.within(Tile.from_plane(line[k]), 5):  # green banks
				if h.x >= 0 and h.y >= 0 and h.x < w.cols and h.y < w.rows:
					var d := Tile.to_plane(h).distance_to(line[k])
					var i := h.y * w.cols + h.x
					wet[i] = maxf(wet[i], 1.05 - smoothstep(half[k], half[k] + 5.5, d))


## The land's height at the middle of a tile, from the fields.
static func height_of(w: World, h: Vector2i) -> float:
	var f := w.fields
	var k := h.y * w.cols + h.x
	return surface(f["coast"][k], f["ground"][k], f["high1"][k], f["ramp1"][k], f["high2"][k], f["ramp2"][k], f["bluff"][k], f["peak"][k])
