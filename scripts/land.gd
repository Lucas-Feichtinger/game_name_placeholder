class_name Land
extends RefCounted
## The fine surface of the islands, four heights to a tile's side, made from World.fields: the same shape the
## building rules are read from, with craggy cliff lines, rivers cut in and building plots levelled.
## The land shader draws it from one height texture, and everything that stands or walks on the ground asks
## height_at(), so the picture and the game agree everywhere.

const RES := 4                              # heights per tile side
const CELL := Tile.SIZE / RES               # 0.4 units between heights
const FIRST := -(Tile.SIZE - CELL) * 0.5    # plane position of the first height (a tile's middle is at 0)
const NEAR := -8.0                          # fields further out to sea than this need no working out
const SEABED := -0.99
const SETTLE := 1.3                         # how far round a plot the ground is drawn to it
const FAR := 9.0                            # river distances are kept up to here

var world: World
var cols := 0
var rows := 0
var heights := PackedFloat32Array()   # the surface as it is now
var natural := PackedFloat32Array()   # ... and as it was before anything was built
var top := 0.0                        # the highest summit
var banks := PackedFloat32Array()     # distance to the nearest river's water edge (negative in the river)

# what the shaders read
var height_map: ImageTexture   # every height
var bank_map: ImageTexture     # every river distance
var shore_map: ImageTexture    # two per tile: distance from the shore, + inland, - out to sea
var cover_map: ImageTexture    # one per tile, read smoothly: R open to grow, G near rock, B lushness, A woods
var tile_map: ImageTexture     # one per tile, read exactly: R built ground, G the eight road links, B road kind, A 255 less the stone
var _cover: Image
var _stones := PackedByteArray()  # Wild.stone_code, one per tile
var _tiles: Image
var _open_cover: Image  # the cover map before anything stood on it
var east_x := 1e9        # plane x from which on the Jade isles lie; their ground, stone and sea have colours of their own
var gates := {}  # grove tile -> its grove's gate, as Crops.regated last found them

static var _crags: PackedFloat32Array  # tiling noise for the cliff lines and small bumps
const CRAGS := 256


func _init(w: World) -> void:
	world = w
	cols = w.cols * RES
	rows = w.rows * RES
	east_x = _find_east(w)
	var shore := []  # worked out on another core meanwhile
	var job := WorkerThreadPool.add_task(func() -> void: shore.append(_shore()))
	_raise()
	_cut_rivers()
	heights = natural.duplicate()
	_settle_all(w.standing())
	WorkerThreadPool.wait_for_task_completion(job)
	_draw_maps(shore[0])


## Halfway between the easternmost land of the west and the first of the Jade isles.
static func _find_east(w: World) -> float:
	var west := -1.0
	var east := 1e9
	for h: Vector2i in w.island:
		var x := h.x * Tile.SIZE
		if w.region(w.island[h]) == "east":
			east = minf(east, x)
		else:
			west = maxf(west, x)
	return east if east > 1e8 or west < 0.0 or west > east else lerpf(west, east, 0.6)


## Where a height sample lies on the ground plane.
static func place(i: int, j: int) -> Vector2:
	return Vector2(i, j) * CELL + Vector2(FIRST, FIRST)


## The fields at four times the detail, then the heights from them, worked out on all processor cores.
func _raise() -> void:
	if _crags.is_empty():
		var n := FastNoiseLite.new()
		n.seed = 77
		n.frequency = 0.09
		n.fractal_octaves = 3
		var img := n.get_seamless_image(CRAGS, CRAGS)
		img.convert(Image.FORMAT_RF)
		_crags = img.get_data().to_float32_array()
	var up := {}
	var lock := Mutex.new()
	var names := ["coast", "ground", "high1", "ramp1", "high2", "ramp2", "bluff"]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(k: int) -> void:
		var fine := _finer(world.fields[names[k]], RES)
		lock.lock()
		up[names[k]] = fine
		lock.unlock(), names.size()))
	var blocks := rows / RES
	var parts: Array = []
	parts.resize(blocks)
	top = SEABED
	var work := func(block: int) -> void:
		var part := _raise_rows(up, block * RES, (block + 1) * RES)
		var highest := SEABED
		for v in part:
			if v > highest:
				highest = v
		lock.lock()
		parts[block] = part
		top = maxf(top, highest)
		lock.unlock()
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, blocks))
	natural = PackedFloat32Array()
	for part: PackedFloat32Array in parts:
		natural.append_array(part)


func _finer(field: PackedFloat32Array, times: int) -> PackedFloat32Array:
	var img := Image.create_from_data(world.cols, world.rows, false, Image.FORMAT_RF, field.to_byte_array())
	img.resize(world.cols * times, world.rows * times, Image.INTERPOLATE_CUBIC)
	return img.get_data().to_float32_array()


func _raise_rows(up: Dictionary, from: int, to: int) -> PackedFloat32Array:
	var coast: PackedFloat32Array = up["coast"]
	var ground: PackedFloat32Array = up["ground"]
	var high1: PackedFloat32Array = up["high1"]
	var ramp1: PackedFloat32Array = up["ramp1"]
	var high2: PackedFloat32Array = up["high2"]
	var ramp2: PackedFloat32Array = up["ramp2"]
	var bluff: PackedFloat32Array = up["bluff"]
	var peak := PackedFloat32Array()  # the mountains, sharper than one value per tile could hold them
	peak.resize((to - from) * cols)
	for s: IslandMaker.Summit in world.summits:
		s.raise(peak, cols, from, to, Vector2(FIRST, FIRST), CELL)
	var out := PackedFloat32Array()
	out.resize((to - from) * cols)
	out.fill(SEABED)
	var at := 0
	for j in range(from, to):
		var row := (j % CRAGS) * CRAGS
		var row2 := ((j * 2 + 91) % CRAGS) * CRAGS
		for i in cols:
			var k := j * cols + i
			var c := coast[k]
			if c > NEAR:
				var crag := _crags[row + i % CRAGS] - 0.5
				var fine := _crags[row2 + (i * 2 + 37) % CRAGS] - 0.5
				var r1 := maxf(ramp1[k], 0.28)
				var r2 := maxf(ramp2[k], 0.28)
				var steep := 1.0 if minf(r1, r2) < 1.5 or bluff[k] > 0.8 else 0.35
				var jag := (crag * 1.5 + fine * 0.5) * steep  # cliff lines are broken, ramps only a little uneven
				var y := IslandMaker.surface(c + jag * 0.7 * minf(bluff[k], 1.0), ground[k], high1[k] + jag, r1, high2[k] + jag * 1.1, r2, bluff[k], peak[at])
				if c > 1.0:
					y += (crag * 0.16 + fine * 0.07) * (1.0 + minf(peak[at], 2.0) * 0.8)
				out[at] = y
			at += 1
	return out


## Cuts each river's bed into the land: the bed under its water level, then banks back up to the meadow.
func _cut_rivers() -> void:
	banks.resize(natural.size())
	banks.fill(FAR)
	var beds: Array = []
	beds.resize(world.rivers.size())
	var lock := Mutex.new()
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(n: int) -> void:
		var bed := _bed(world.rivers[n])
		lock.lock()
		beds[n] = bed
		lock.unlock(), beds.size()))
	for bed: Dictionary in beds:
		var nearest := {}
		for k: int in bed:
			if bed[k].x < banks[k]:
				banks[k] = bed[k].x
				nearest[k] = Vector2(bed[k].y, bed[k].z)
		for k: int in nearest:
			var d := banks[k]
			var water: float = nearest[k].x
			var wide: float = nearest[k].y
			var was := natural[k]
			if d <= 0.0:
				natural[k] = minf(was, water - 0.1 - 0.35 * minf(1.0, -d / wide))
			else:
				var bank := smoothstep(0.0, 1.0 + clampf(was - water, 0.0, 2.5) * 0.5, d)  # higher land gets wider banks
				natural[k] = lerpf(minf(was, water - 0.1), maxf(was, water + 0.05) if d < 1.2 and was > 0.0 else was, bank)


## The samples near a river -> (distance to its water's edge, water level there, half its width there).
func _bed(r: Dictionary) -> Dictionary:
	var line: PackedVector2Array = r["line"]
	var level: PackedFloat32Array = r["level"]
	var half: PackedFloat32Array = r["half"]
	var out := {}
	for n in line.size():
		var at := (line[n] - Vector2(FIRST, FIRST)) / CELL
		var mid := Vector2i(at.round())
		var reach := ceili((3.6 + half[n]) / CELL) + 1
		for j in range(maxi(0, mid.y - reach), mini(rows, mid.y + reach + 1)):
			for i in range(maxi(0, mid.x - reach), mini(cols, mid.x + reach + 1)):
				var d := (Vector2(i, j) * CELL + Vector2(FIRST, FIRST)).distance_to(line[n]) - half[n]
				if d < 3.6:
					var k := j * cols + i
					if not out.has(k) or d < out[k].x:
						out[k] = Vector3(d, level[n], half[n])
	return out


# --- asking for heights --------------------------------------------------------------

func height_at(p: Vector2) -> float:
	var gx := clampf((p.x - FIRST) / CELL, 0.0, cols - 1.001)
	var gy := clampf((p.y - FIRST) / CELL, 0.0, rows - 1.001)
	var i := int(gx)
	var j := int(gy)
	var k := j * cols + i
	var fx := gx - i
	var fy := gy - j
	return lerpf(lerpf(heights[k], heights[k + 1], fx), lerpf(heights[k + cols], heights[k + cols + 1], fx), fy)


## The height the land had at a point before building.
func natural_at(p: Vector2) -> float:
	var i := clampi(roundi((p.x - FIRST) / CELL), 0, cols - 1)
	var j := clampi(roundi((p.y - FIRST) / CELL), 0, rows - 1)
	return natural[j * cols + i]


## Distance from a point to the nearest river's water (negative in it, FAR if there is none near).
func bank_at(p: Vector2) -> float:
	var i := clampi(roundi((p.x - FIRST) / CELL), 0, cols - 1)
	var j := clampi(roundi((p.y - FIRST) / CELL), 0, rows - 1)
	return banks[j * cols + i]


## Which way and how steeply the land rises at a point.
func rise_at(p: Vector2, step := 0.5) -> Vector2:
	return Vector2(height_at(p + Vector2(step, 0)) - height_at(p - Vector2(step, 0)),
		height_at(p + Vector2(0, step)) - height_at(p - Vector2(0, step))) / (2.0 * step)


# --- building on it --------------------------------------------------------------------

const QUAY := 0.42  # a harbour's quay over the sea: always the same, so its pier, boat and wall meet the water

## The plane a building stands on: fitted through the natural ground of its plot, leaning with the hill by half the
## slope and at most 10 degrees; level at the water. Returns Vector3(height at the plot's middle, rise along x, rise
## along y).
func plot_plane(id: String, tiles: Array) -> Vector3:
	var b: Dictionary = world.occupant.get(tiles[0], {})
	if b.has("villa") and is_same(b["tiles"], tiles):  # the houses of a villa stand on one plane
		var all := []
		for o: Dictionary in world.villa(b):
			all.append_array(o["tiles"])
		if all.size() > tiles.size():
			var plane := _fitted(id, all)
			var off := Tile.center(tiles) - Tile.center(all)
			return Vector3(plane.x + off.x * plane.y + off.y * plane.z, plane.y, plane.z)
	return _fitted(id, tiles)


func _fitted(id: String, tiles: Array) -> Vector3:
	var c := Tile.center(tiles)
	var at := PackedVector3Array()  # offset from the middle, height
	var mean := Vector3.ZERO
	for t: Vector2i in tiles:
		if world.terrain.get(t, World.T.DEEP) in World.WATER:
			continue  # a jetty's tiles: the shore half sets the height
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				var p := Tile.to_plane(t) + Vector2(ox, oy) * 0.55
				at.append(Vector3(p.x - c.x, p.y - c.y, maxf(natural_at(p), 0.12)))
				mean += at[at.size() - 1]
	if at.is_empty():
		return Vector3(0.2, 0, 0)
	mean /= at.size()
	var def: Dictionary = world.types[id]
	if def.has("quay"):
		return Vector3(QUAY, 0, 0)
	if def.has("water"):
		return Vector3(minf(mean.z, 0.45), 0, 0)
	var sxx := 0.01
	var syy := 0.01
	var sxy := 0.0
	var sxh := 0.0
	var syh := 0.0
	for p in at:
		var d := p - mean
		sxx += d.x * d.x
		syy += d.y * d.y
		sxy += d.x * d.y
		sxh += d.x * d.z
		syh += d.y * d.z
	var det := sxx * syy - sxy * sxy
	var lean := Vector2(sxh * syy - syh * sxy, syh * sxx - sxh * sxy) / det
	var height := mean.z - lean.x * mean.x - lean.y * mean.y
	lean = (lean * 0.5).limit_length(tan(deg_to_rad(10.0)))
	return Vector3(height, lean.x, lean.y)


## Settles buildings one after the other from the back left to the front right, wherever it is asked for: where the
## ground between two of them is drawn to both, the later one has the last word, so the order must never change.
func _settle_all(all: Array, clip := Rect2i()) -> void:
	var order := {}  # its first tile on the map -> building
	for b: Dictionary in all:
		var first: int = world.cols * world.rows
		for t: Vector2i in b["tiles"]:
			first = mini(first, t.y * world.cols + t.x)
		order[first] = b
	var firsts := order.keys()
	firsts.sort()
	for k: int in firsts:
		settle(order[k], clip)


## Draws the ground round a building to its plot, so it stands on the hill instead of hanging over it.
## Only inside `clip` (in tiles), if given.
func settle(b: Dictionary, clip := Rect2i()) -> void:
	if not world.types[b["type"]].has("model"):
		return  # fields and roads follow the land
	var tiles: Array = b["tiles"]
	var plane := plot_plane(b["type"], tiles)
	var c := Tile.center(tiles)
	var lo := Vector2(INF, INF)
	var hi := -lo
	for t: Vector2i in tiles:
		if world.terrain.get(t, World.T.DEEP) in World.WATER:
			continue
		lo = lo.min(Tile.to_plane(t) - Vector2(0.8, 0.8))
		hi = hi.max(Tile.to_plane(t) + Vector2(0.8, 0.8))
	if lo.x > hi.x:
		return
	var a := Vector2i(((lo - Vector2(SETTLE + FIRST, SETTLE + FIRST)) / CELL).floor()).maxi(0)
	var z := Vector2i(((hi + Vector2(SETTLE - FIRST, SETTLE - FIRST)) / CELL).ceil()).min(Vector2i(cols - 1, rows - 1))
	if clip.size != Vector2i.ZERO:
		a = a.max(clip.position * RES)
		z = z.min(clip.end * RES - Vector2i.ONE)
	for j in range(a.y, z.y + 1):
		for i in range(a.x, z.x + 1):
			var p := place(i, j)
			var out := Vector2(maxf(maxf(lo.x - p.x, p.x - hi.x), 0.0), maxf(maxf(lo.y - p.y, p.y - hi.y), 0.0)).length()
			if out >= SETTLE:
				continue
			var k := j * cols + i
			if natural[k] < 0.02 and out > 0.0:
				continue  # the water beside a quay stays water
			var want := plane.x + (p.x - c.x) * plane.y + (p.y - c.y) * plane.z - 0.02
			var ease := smoothstep(0.15, SETTLE, out)
			if world.types[b["type"]].has("quay") and out > 0.0:  # the beach beside a quay keeps its slope: no foam up the wall
				ease = maxf(ease, 1.0 - smoothstep(0.02, 0.3, natural[k]))
			heights[k] = lerpf(want, heights[k], ease)


## Works the ground out again round tiles where something was built, moved or pulled down, and shows it.
func resettle(tiles: Array) -> void:
	var patches := {}  # changes far apart are worked out on their own
	for t: Vector2i in tiles:
		var key := t / 12
		patches[key] = (patches[key] as Rect2i).merge(Rect2i(t, Vector2i.ONE)) if patches.has(key) else Rect2i(t, Vector2i.ONE)
	for key in patches:
		_resettle(patches[key])
	_show()


func _resettle(patch: Rect2i) -> void:
	var clip := patch.grow(2).intersection(Rect2i(0, 0, world.cols, world.rows))
	for j in range(clip.position.y * RES, clip.end.y * RES):
		for i in range(clip.position.x * RES, clip.end.x * RES):
			heights[j * cols + i] = natural[j * cols + i]
	var near := {}  # the buildings that reach into it, by their first tile
	for y in range(clip.position.y - 1, clip.end.y + 1):
		for x in range(clip.position.x - 1, clip.end.x + 1):
			var h := Vector2i(x, y)
			var b: Dictionary = world.occupant.get(h, {})
			if not b.is_empty():
				near[b["tiles"][0]] = b
			if clip.has_point(h):
				_draw_tile(h)
	_settle_all(near.values(), clip)


## Starts again from the natural land and everything that stands on it now (a loaded game).
func reset() -> void:
	heights = natural.duplicate()
	_settle_all(world.standing())
	_draw_all()
	_show()
	gates = {}
	Crops.regated(world, world.occupant.keys())  # so that the first change afterwards does not find every gate new


func _show() -> void:
	height_map.update(Image.create_from_data(cols, rows, false, Image.FORMAT_RF, heights.to_byte_array()))
	cover_map.update(_cover)
	tile_map.update(_tiles)


# --- the maps the shaders read ------------------------------------------------------------

func _draw_maps(shore: PackedFloat32Array) -> void:
	height_map = ImageTexture.create_from_image(Image.create_from_data(cols, rows, false, Image.FORMAT_RF, heights.to_byte_array()))
	var img := Image.create_from_data(cols, rows, false, Image.FORMAT_RF, banks.to_byte_array())
	img.convert(Image.FORMAT_RH)
	bank_map = ImageTexture.create_from_image(img)
	img = Image.create_from_data(world.cols, world.rows, false, Image.FORMAT_RF, shore.to_byte_array())
	img.resize(world.cols * 2, world.rows * 2, Image.INTERPOLATE_CUBIC)
	img.convert(Image.FORMAT_RH)
	shore_map = ImageTexture.create_from_image(img)
	# nearness to rock: every rock tile, spread softly over the ground around it
	var rock := PackedByteArray()
	rock.resize(world.cols * world.rows)
	for h: Vector2i in world.island:
		if world.terrain[h] == World.T.ROCK:
			rock[h.y * world.cols + h.x] = 255
	var near := Image.create_from_data(world.cols, world.rows, false, Image.FORMAT_L8, rock)
	near.resize(world.cols / 2, world.rows / 2, Image.INTERPOLATE_BILINEAR)
	near.resize(world.cols, world.rows, Image.INTERPOLATE_CUBIC)
	var soft := near.get_data()
	var wet: PackedFloat32Array = world.fields["wet"]
	var bytes := PackedByteArray()
	bytes.resize(world.cols * world.rows * 4)
	for k in world.cols * world.rows:
		bytes[k * 4 + 1] = maxi(soft[k], rock[k])
		bytes[k * 4 + 2] = int(wet[k] * 255.0)
	_open_cover = Image.create_from_data(world.cols, world.rows, false, Image.FORMAT_RGBA8, bytes)
	_draw_all()
	cover_map = ImageTexture.create_from_image(_cover)
	tile_map = ImageTexture.create_from_image(_tiles)


## True distance to the shoreline in world units, + inland and - out to sea, up to 14. The coast field only says
## which side a place is on; near the line its slope tells how far, and from there the distance is passed on.
func _shore() -> PackedFloat32Array:
	const REACH := 14.0
	const D := Tile.SIZE
	const X := Tile.SIZE * 1.4142
	var coast: PackedFloat32Array = world.fields["coast"]
	var w := world.cols
	var h := world.rows
	var d := PackedFloat32Array()
	d.resize(w * h)
	d.fill(REACH)
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var k := y * w + x
			var c := coast[k]
			if absf(c) < 9.0 and ((c > 0.0) != (coast[k + 1] > 0.0) or (c > 0.0) != (coast[k - 1] > 0.0) or (c > 0.0) != (coast[k + w] > 0.0) or (c > 0.0) != (coast[k - w] > 0.0)):
				var slope := Vector2(coast[k + 1] - coast[k - 1], coast[k + w] - coast[k - w]).length() / (2.0 * D)
				d[k] = minf(absf(c) / maxf(slope, 0.2), D)
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var k := y * w + x
			d[k] = minf(minf(d[k], minf(d[k - 1], d[k - w]) + D), minf(d[k - w - 1], d[k - w + 1]) + X)
	for y in range(h - 2, 0, -1):
		for x in range(w - 2, 0, -1):
			var k := y * w + x
			d[k] = minf(minf(d[k], minf(d[k + 1], d[k + w]) + D), minf(d[k + w + 1], d[k + w - 1]) + X)
	for k in w * h:
		if coast[k] <= 0.0:
			d[k] = -d[k]
	for x in w:  # the outermost tiles have no neighbours to learn from
		d[x] = d[x + w]
		d[(h - 1) * w + x] = d[(h - 2) * w + x]
	for y in h:
		d[y * w] = d[y * w + 1]
		d[y * w + w - 1] = d[y * w + w - 2]
	return d


## The marks of every tile, begun afresh. What stands out on the water (a harbour) is marked too.
func _draw_all() -> void:
	if _stones.is_empty():  # the stone of every tile, and of the shallows round it
		_stones.resize(world.cols * world.rows)
		var of := {}
		for h: Vector2i in world.island:
			var i: int = world.island[h]
			if not of.has(i):
				of[i] = Wild.stone_code(world, i)
			if of[i]:
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						var o := h + Vector2i(dx, dy)
						if o.x >= 0 and o.y >= 0 and o.x < world.cols and o.y < world.rows:
							_stones[o.y * world.cols + o.x] = of[i]
	_cover = _open_cover.duplicate()
	_tiles = Image.create(world.cols, world.rows, false, Image.FORMAT_RGBA8)
	for h: Vector2i in world.island:
		_draw_tile(h)
	for h: Vector2i in world.occupant:
		if not world.island.has(h):
			_draw_tile(h)
	for k in _stones.size():  # the shallows that carry nothing else
		if _stones[k] and not world.island.has(Vector2i(k % world.cols, k / world.cols)):
			var h := Vector2i(k % world.cols, k / world.cols)
			var m := _tiles.get_pixelv(h)
			m.a8 = 255 - _stones[k]
			_tiles.set_pixelv(h, m)


## One tile's marks on the cover and tile maps.
func _draw_tile(h: Vector2i) -> void:
	var t: int = world.terrain.get(h, World.T.DEEP)
	var o: Dictionary = world.occupant.get(h, {})
	if o.is_empty() and not world.island.has(h):  # open water is as it was
		_cover.set_pixelv(h, _open_cover.get_pixelv(h))
		var s := _stones[h.y * world.cols + h.x]
		_tiles.set_pixelv(h, Color(0, 0, 0, 1.0 - s / 255.0 if s else 0.0))
		return
	var ground: String = world.types[o["type"]]["ground"] if not o.is_empty() else ""
	var wood: float = (world.fields["wood"] as PackedFloat32Array)[h.y * world.cols + h.x]
	var c := _cover.get_pixelv(h)
	c.r = 1.0  # nothing built: the woods' own edge shows
	c.a = clampf(wood * 1.6 + 0.5, 0.0, 1.0)
	if ground == "forest" or (o.is_empty() and world.woods.get(h, false)):
		c.a = 0.8  # planted
	elif not o.is_empty() or t == World.T.RIVER or (t == World.T.GRASS and wood > 0.0):  # ... or the woods were cleared
		c.r = 0.0
	_cover.set_pixelv(h, c)
	var m := Color(0, 0, 0, 1.0 - _stones[h.y * world.cols + h.x] / 255.0)
	if world.is_road(h):
		var links := 0
		var dirs := TerrainChunk.road_links(world, h)
		for i in Tile.DIRS.size():
			if Tile.DIRS[i] in dirs:
				links |= 1 << i
		m.g8 = links
		m.b8 = 3 if t == World.T.RIVER else 1 if o["type"] == "path" else 2
	elif ground:
		m.r8 = maxi(0, TerrainChunk.BUILT.find(ground))
	_tiles.set_pixelv(h, m)
