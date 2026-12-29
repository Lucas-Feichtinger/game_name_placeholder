class_name Crops
extends Wild
## What people grow and leave on the ground they work: wheat and flax in rows, vines on stakes, olive trees behind a
## dry-stone wall with a gate, sheep on the pastures, blocks of cut stone by the quarries. sow() works out one block of
## the map. The rows run on from tile to tile, and everything keeps inside the rounded outline that the land shader
## paints (shaders/worked.gdshaderinc, plot_at), so a field looks like one field and not like tiles. Results are kept
## per tile: after a change only tiles within 2 are sown again, and a grove is sown whole because its gate depends on
## the whole grove. After a change elsewhere, regated() says which groves have a new gate.

const TREES := ["pine", "pine", "oak", "oak", "cypress"]
const WALL := 0.53  # length of one piece of dry-stone wall

var kind := ""      # the building type being worked on
var _gates := {}    # tile of a grove -> its grove's gate, [tile x, tile y, edge]


static func sow(w: World, tiles: Array[Vector2i], changed: Array = [], kept: Variant = null) -> Dictionary:
	var cache: Dictionary = kept if kept is Dictionary else {}
	var full := changed.is_empty() or cache.is_empty()
	if full:
		cache.clear()
	var due := {} if full else _due(w, tiles, changed)
	var me := Crops.new()
	me.world = w
	me.land = w.land
	for h in tiles:
		if not full and not due.has(h):
			continue
		cache.erase(h)
		if w.occupant.has(h) and not w.is_road(h):
			me.found = {}
			me.r.seed = hash(h) + 1
			me.kind = w.occupant[h]["type"]
			me._work(h, w.types[me.kind]["ground"])
			cache[h] = _copy(me.found)
		elif w.woods.get(h, false):
			me.found = {}
			me.r.seed = hash(h) + 1
			me.kind = "trees"
			me._work(h, "forest")
			cache[h] = _copy(me.found)
	return _gather(tiles, cache)


## A tile's sown batches, copied so a later rebuild cannot rewrite the cache.
static func _copy(found: Dictionary) -> Dictionary:
	var out := {}
	for name: String in found:
		var src: Batch = found[name]
		var dst := Batch.new()
		dst.floats = src.floats.duplicate()
		dst.on = src.on.duplicate()
		out[name] = dst
	return out


## The chunk's crops, tile by tile in the same order a full sow walks them.
static func _gather(tiles: Array[Vector2i], kept: Dictionary) -> Dictionary:
	var all := {}
	for h in tiles:
		if not kept.has(h):
			continue
		var part: Dictionary = kept[h]
		for name: String in part:
			if not all.has(name):
				all[name] = Batch.new()
			var src: Batch = part[name]
			var dst: Batch = all[name]
			dst.floats.append_array(src.floats)
			dst.on.append_array(src.on)
	return all


## Tiles of this chunk that a change can alter: within 2, and every tile of a grove those reach. A farm placed or
## pulled down can move a gate anywhere in the chunk, so then every grove here is sown again.
static func _due(w: World, tiles: Array[Vector2i], changed: Array) -> Dictionary:
	var here := {}
	for h in tiles:
		here[h] = true
	var due := {}
	var groves := false
	for c in changed:
		var at: Vector2i = c
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var n := at + Vector2i(dx, dy)
				if here.has(n):
					due[n] = true
		var b: Dictionary = w.occupant.get(at, {})
		if b.is_empty() or b.get("type") == "olivegrove" or w.types.get(b.get("type", ""), {}).get("ground", "") == "grove":
			groves = true
	if groves:
		for h in tiles:
			if _is_grove(w, h):
				due[h] = true
	var grow: Array[Vector2i] = []
	for h in due:
		if _is_grove(w, h):
			grow.append(h)
	var seen := {}
	while not grow.is_empty():
		var h: Vector2i = grow.pop_back()
		if seen.has(h):
			continue
		seen[h] = true
		if here.has(h):
			due[h] = true
		for d in Tile.EDGES:
			var n: Vector2i = h + d
			if _is_grove(w, n) and not seen.has(n):
				grow.append(n)
	return due


static func _is_grove(w: World, h: Vector2i) -> bool:
	var b: Dictionary = w.occupant.get(h, {})
	return not b.is_empty() and w.types[b["type"]].get("ground", "") == "grove"


func _work(h: Vector2i, ground: String) -> void:
	var mid := Tile.to_plane(h)
	match ground:
		"field":
			var stands := pick(h, 33)  # here sheaves dry on a cleared spot, there a scarecrow
			for p in _rows(h, Vector2(0.53, 0.26), 0.55):
				if stands < 0.13 and p.distance_to(mid + Vector2(0, 0.1)) < 0.62 or stands > 0.95 and p.distance_to(mid) < 0.3:
					continue
				put("plant:wheat", _on(p), r.randf_range(-0.05, 0.05), r.randf_range(0.92, 1.08), h)
			if stands < 0.13:
				for q: Vector2 in [Vector2(-0.34, 0.0), Vector2(0.3, -0.12), Vector2(0.0, 0.32)]:
					plant("stook%d" % (r.randi() % 2), mid + q, r.randf_range(0.92, 1.08), h)
			elif stands > 0.95:
				put("plant:strawman0", _on(mid), r.randf_range(-0.4, 0.4), 1.15, h)
			for i in Tile.SIDES:  # stones cleared from the soil and dropped along its edge: heaps here and there, no wall
				if not _mine(h + Tile.EDGES[i]):
					var line := _border(h, i, -0.06)
					for k in 2:
						if r.randf() < 0.6:
							rock("chips" if r.randf() < 0.65 else "block", line[r.randi() % line.size()], r.randf_range(0.34, 0.62), 0.05, h, r.randf() * TAU)
		"flax":
			var dries := pick(h, 33) < 0.14
			if dries:
				for q: Vector2 in [Vector2(-0.34, 0.05), Vector2(0.32, -0.1), Vector2(0.02, 0.34)]:
					plant("flaxstook0", mid + q, r.randf_range(0.92, 1.08), h)
			for p in _rows(h, Vector2(0.3, 0.28), 0.53):
				if dries and p.distance_to(mid + Vector2(0, 0.1)) < 0.62:
					continue
				plant("flax", p + _off(0.05), r.randf_range(0.85, 1.15), h)
		"vines":
			for p in _rows(h, Vector2(1.2, 0.8), 0.6):
				put("plant:vine", _on(p), 0.0, 1.0, h)
			if pick(h, 34) < 0.3:  # the harvest stands between the rows
				var row := ceili(mid.y / 0.8) * 0.8 - 0.4
				put("plant:grapebasket0", _on(Vector2(mid.x + r.randf_range(-0.4, 0.4), row + sin(mid.x * 0.6 + row * 0.1) * 0.09)), r.randf_range(-0.3, 0.3), 1.0, h)
		"grove":
			var groves := 0
			for p in _rows(h, Vector2(1.2, 1.15), 0.62):
				groves += 1
				tree("olive", p + _off(0.14), h, groves, false, r.randf_range(0.54, 0.66))
			_scatter(h, "tuft", 2, 0.4, Color("b8a860"))
			_wall(h)
		"pasture", "goatpasture":
			_scatter(h, "tuft", 3, 0.6, Color("a9b25a") if ground == "pasture" else Color("c0ad62"))
			_scatter(h, "bloom", 1, 0.2, Color("f4f0e2"))
			var stock := "ewe" if ground == "pasture" else "nanny"
			var stands := pick(h, 33)
			if stands < 0.1:
				put("plant:trough0", _on(mid), r.randf_range(-0.5, 0.5), 1.0, h)
			elif stands < 0.2:
				plant("haycock0", near(mid, 0.2), r.randf_range(0.9, 1.1), h)
			elif stands < 0.85:
				var turn := r.randf() * TAU  # two graze side by side, now and then one alone
				var at := near(mid, 0.18)
				put("plant:%s%d" % [stock, 1 + 2 * (r.randi() % 2)] if r.randf() < 0.6 else "plant:%s0" % stock, _on(at), turn, r.randf_range(0.95, 1.1), h)
				if stands < 0.45:
					put("plant:%s%d" % [stock, r.randi() % 3], _on(at + Vector2.from_angle(-turn + PI * 0.5) * 0.42), turn + r.randf_range(-0.5, 0.5), r.randf_range(0.8, 1.0), h)
			_hurdles(h)
		"paddy":
			for p in _rows(h, Vector2(0.3, 0.3), 0.7):
				put("plant:rice%d" % (r.randi() % 3), _on(p + _off(0.03)), r.randf_range(-0.35, 0.35), r.randf_range(0.88, 1.12), h)
			_banks(h)
			var stands := pick(h, 33)
			if stands < 0.1:
				put("plant:heron0", _on(near(mid, 0.4)), r.randf() * TAU, 1.1, h)
			elif stands > 0.95:
				put("plant:strawman1", _on(mid), r.randf_range(-0.4, 0.4), 1.1, h)
		"bamboo":
			if world.types[kind].has("module_of"):
				for p in _rows(h, Vector2(0.6, 0.58), 0.52):
					plant("canes%d" % (r.randi() % 3), p + _off(0.16), r.randf_range(0.82, 1.12), h)
				if r.randf() < 0.5:
					plant("shoots0", near(mid, 0.5), 1.0, h)
		"herbs":  # one kind to a bed, so a garden is a patchwork
			var herb := int(pick(h, 31) * 4.99)
			for p in _rows(h, Vector2(0.36, 0.4), 0.56):
				plant("herb%d" % herb, p + _off(0.03), r.randf_range(0.88, 1.15), h)
		"lacquertrees":
			for p in _rows(h, Vector2(1.0, 1.0), 0.56):
				put("plant:tapped%d" % (r.randi() % 3), _on(p + _off(0.12)), r.randf_range(-0.7, 0.7), r.randf_range(0.9, 1.12), h, Color(1.0, 1.0, 0.9).lerp(Color(1.45, 0.78, 0.55), r.randf()))  # the cuts to the front, leaves on the turn
		"mulberries":
			for p in _rows(h, Vector2(1.0, 0.98), 0.56):
				plant("mulberry%d" % (r.randi() % 3), p + _off(0.08), r.randf_range(0.88, 1.1), h)
			if r.randf() < 0.3:
				plant("leafbasket0", near(mid, 0.55), 1.0, h)
		"forest":  # trees planted for a woodcutter
			for n in 2:
				tree(TREES[r.randi() % TREES.size()], near(mid, 0.7), h, n)
			_scatter(h, "scrub", 1, 0.35)
		"quarry":
			_scatter(h, "block", 2, 0.7)
		"clay":
			_scatter(h, "clay", 2, 0.8)
		# "garden", the ground under houses: nothing, their yards come with the house (tufts grew up through its floors)


func _off(far: float) -> Vector2:
	return Vector2(r.randf_range(-far, far), r.randf_range(-far, far))


func _on(p: Vector2) -> Vector3:
	return Vector3(p.x, land.height_at(p) - 0.02, p.y)


func _scatter(h: Vector2i, what: String, count: int, chance: float, tint := Color.WHITE) -> void:
	for n in count:
		if r.randf() < chance:
			plant(what, near(Tile.to_plane(h), 0.62), r.randf_range(0.85, 1.2), h, tint)


func _mine(h: Vector2i) -> bool:
	return world.occupant.get(h, {}).get("type") == kind


## How deep inside the plot a point lies: 0.5 at its outline, 1 in the middle of a tile. The same vote of the four
## tiles around it that the land shader takes.
func _depth(p: Vector2) -> float:
	var u := p / Tile.SIZE
	var i := Vector2i(u.floor())
	var f := u - u.floor()
	return (1.0 - f.y) * ((1.0 - f.x) * float(_mine(i)) + f.x * float(_mine(i + Vector2i(1, 0)))) \
		+ f.y * ((1.0 - f.x) * float(_mine(i + Vector2i(0, 1))) + f.x * float(_mine(i + Vector2i(1, 1))))


## Places in a tile to plant at: a grid laid over the whole island, its rows bending a little, every other row shifted
## by half a step. Only those at least this deep in the plot.
func _rows(h: Vector2i, gap: Vector2, deep: float) -> PackedVector2Array:
	var lo := Tile.to_plane(h) - Vector2(Tile.SIZE, Tile.SIZE) * 0.5
	var out := PackedVector2Array()
	for j in range(ceili(lo.y / gap.y), ceili((lo.y + Tile.SIZE) / gap.y)):
		var shift := 0.5 if posmod(j, 2) else 0.0
		for i in range(ceili(lo.x / gap.x - shift), ceili((lo.x + Tile.SIZE) / gap.x - shift)):
			var p := Vector2((i + shift) * gap.x, j * gap.y)
			p.y += sin(p.x * 0.6 + p.y * 0.1) * 0.09
			if _depth(p) > deep:
				out.append(p)
	return out


## The plot's outline from the middle of a tile's outer edge i on to the middle of the next outer edge, clockwise:
## straight along a straight border, rounded at the corners. `inset`: how far inside the true outline.
func _border(h: Vector2i, i: int, inset: float) -> PackedVector2Array:
	var j := (i + 1) % Tile.SIDES
	var next := h
	var next_i := j
	if _mine(h + Tile.EDGES[j]):
		next = h + Tile.EDGES[j]
		next_i = i
		if _mine(next + Tile.EDGES[i]):
			next += Tile.EDGES[i]
			next_i = (i + 3) % Tile.SIDES
	var out := Vector2(Tile.EDGES[i])
	var out2 := Vector2(Tile.EDGES[next_i])
	var half := Tile.SIZE * 0.5
	var a := Tile.to_plane(h) + out * (half - inset)
	var b := Tile.to_plane(next) + out2 * (half - inset)
	var c := Tile.to_plane(h) + (out + Vector2(Tile.EDGES[j])) * half - out * inset
	if next_i != i:
		c -= out2 * inset
	var pts := PackedVector2Array()
	for k in 9:
		pts.append(a.lerp(c, k / 8.0).lerp(c.lerp(b, k / 8.0), k / 8.0))
	return pts


## The low earth bank round a paddy that keeps the water in, following its outline.
func _banks(h: Vector2i) -> void:
	for i in Tile.SIDES:
		if _mine(h + Tile.EDGES[i]):
			continue
		var line := _border(h, i, 0.1)
		for k in range(1, line.size(), 2):
			var along := (line[k] - line[k - 1]).normalized()
			put("plant:ricebank%d" % (r.randi() % 2), _on(line[k]), atan2(-along.y, along.x), r.randf_range(0.9, 1.1), h)


## The wattle fence round a pasture. Here and there one hurdle has been lifted out, for the herdsman.
func _hurdles(h: Vector2i) -> void:
	for i in Tile.SIDES:
		if _mine(h + Tile.EDGES[i]):
			continue
		var line := _border(h, i, 0.13)
		var length := 0.0
		for k in line.size() - 1:
			length += line[k].distance_to(line[k + 1])
		var count := maxi(1, roundi(length / WALL))
		var at := 0.0
		var n := 0
		for k in line.size() - 1:
			var step := line[k].distance_to(line[k + 1])
			while n < count and (n + 0.5) * length / count <= at + step:
				var p := line[k].lerp(line[k + 1], ((n + 0.5) * length / count - at) / maxf(step, 0.001))
				var along := (line[k + 1] - line[k]).normalized()
				if n != 1 or pick(h, 40 + i) > 0.12:
					put("plant:hurdle%d" % (r.randi() % 3), _on(p), atan2(-along.y, along.x), length / count / WALL, h)
				n += 1
			at += step


## The dry-stone wall round an olive grove, following its outline, with a gate on the side nearest the farm.
func _wall(h: Vector2i) -> void:
	for i in Tile.SIDES:
		if _mine(h + Tile.EDGES[i]):
			continue
		var g := _gate(h)
		var gate := Tile.to_plane(Vector2i(g.x, g.y)) + Vector2(Tile.EDGES[g.z]) * (Tile.SIZE * 0.5 - 0.12)
		var line := _border(h, i, 0.12)
		if g == Vector3i(h.x, h.y, i):
			var along := Vector2(Tile.EDGES[i]).orthogonal()
			put("plant:gate", _on(gate), atan2(-along.y, along.x), 1.35, h)
		var length := 0.0
		for k in line.size() - 1:
			length += line[k].distance_to(line[k + 1])
		var count := maxi(1, roundi(length / WALL))
		var at := 0.0
		var n := 0
		for k in line.size() - 1:
			var step := line[k].distance_to(line[k + 1])
			while n < count and (n + 0.5) * length / count <= at + step:
				var p := line[k].lerp(line[k + 1], ((n + 0.5) * length / count - at) / maxf(step, 0.001))
				var along := (line[k + 1] - line[k]).normalized()
				if p.distance_to(gate) > 0.62:
					put("plant:drywall%d" % (r.randi() % 4), _on(p) - Vector3(0, 0.03, 0), atan2(-along.y, along.x) + (PI if r.randf() < 0.5 else 0.0), 1.0, h)
				n += 1
			at += step


## A grove's gate: [tile x, tile y, edge], of all its outer edges the one nearest an olive farm.
func _gate(h: Vector2i) -> Vector3i:
	if not _gates.has(h):
		_find_gate(world, h, _gates)
	return _gates[h]


## Works out the gate of the grove round h and enters it in `gates` for each of its tiles. Two blocks that share a grove
## must come to the same gate, so nothing here may depend on which of its tiles was asked first.
static func _find_gate(w: World, h: Vector2i, gates: Dictionary) -> void:
	var kind_: String = w.occupant[h]["type"]
	var grove := {h: true}
	var todo: Array[Vector2i] = [h]
	var sum := h
	while not todo.is_empty():
		var t: Vector2i = todo.pop_back()
		for d in Tile.EDGES:
			if not grove.has(t + d) and w.occupant.get(t + d, {}).get("type") == kind_:
				grove[t + d] = true
				sum += t + d
				todo.append(t + d)
	var mid := Vector2(sum) * Tile.SIZE / grove.size()
	var farm := Vector2.ZERO
	var best := INF
	for b in w.standing():
		if b["type"] == w.types[kind_]["module_of"] and b["island"] == w.island[h]:
			var d := Tile.center(b["tiles"]).distance_to(mid)
			if d < best:
				best = d
				farm = Tile.center(b["tiles"])
	var order := grove.keys()
	order.sort()
	var gate := Vector3i.ZERO
	best = INF
	for t: Vector2i in order:
		for i in Tile.SIDES:
			if not grove.has(t + Tile.EDGES[i]):
				var d := (Tile.to_plane(t) + Vector2(Tile.EDGES[i]) * 0.8).distance_to(farm)
				if d < best:
					best = d
					gate = Vector3i(t.x, t.y, i)
	for t: Vector2i in grove:
		gates[t] = gate


## The tiles of all groves whose gate is another one since the last call. A farm built, moved or pulled down, or a tile
## more or less, moves the gate at the far side of a grove too, perhaps in a block that nothing changed in: main.gd has
## these blocks rebuilt as well.
static func regated(w: World, changed: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not changed.any(func(h: Vector2i) -> bool: return not w.occupant.has(h) or _is_grove(w, h) or w.occupant[h]["type"] == "olivegrove"):
		return out
	var gates := {}
	for b in w.standing():
		if w.types[b["type"]].get("ground", "") == "grove":
			for h: Vector2i in b["tiles"]:
				if not gates.has(h):
					_find_gate(w, h, gates)
	for h: Vector2i in gates:
		if w.land.gates.get(h) != gates[h]:
			out.append(h)
	w.land.gates = gates
	return out
