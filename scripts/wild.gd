class_name Wild
## What lies and grows on the land of itself: mountains of broken limestone, cliff faces, outcrops, boulders in the surf,
## woods, scrub, grass and flowers. grow() works out one block of the map; it only reads the world, so the blocks can be
## worked out on several threads at once. Everything follows from the place, so the same land always looks the same.

const Trees := preload("res://scripts/trees.gd")
const West := preload("res://scripts/wild_west.gd")  # and what the Greek islands have besides
const East := preload("res://scripts/wild_east.gd")  # what differs on the Jade isles
const FLOATS := 20  # per thing: a transform (12), a colour (4), a custom value (4), as MultiMesh takes them
## kind -> how far round its middle (in tiles) a building has to stay away for it to remain
const ROOM := {"slab": 1, "block": 1, "cliff": 0, "chips": 0, "round": 1, "karst": 0, "ruin": 1, "wreck": 1, "ore": 0, "minespot": 0}

var world: World
var land: Land
var found := {}  # mesh name -> Batch
var r := RandomNumberGenerator.new()

static var _noises := {}


## All the things of one shape in a block of the map.
class Batch:
	var floats := PackedFloat32Array()  # FLOATS each
	var on: Array[Vector2i] = []        # the tile each stands on
	var under := PackedFloat32Array()   # how high the ground lay under each when it was put there; not kept for crops


static func grow(w: World, tiles: Array[Vector2i]) -> Dictionary:
	var me := Wild.new()
	me.world = w
	me.land = w.land
	for h in tiles:
		if w.island.has(h):
			me.r.seed = hash(h)
			if w.stacks.has(h):
				if w.region(w.island[h]) == "east":
					East.stack(me, Tile.to_plane(h), h)
				else:
					me._stack(Tile.to_plane(h), h)
				continue
			if w.spot_at.has(h):
				if h == w.spot_at[h]["tiles"][0]:
					me._mine_spot(w.spot_at[h])
				continue
			me._rocks(h)
			me._marble(h)
			if not w.spot_clear.has(h) or w.terrain[h] == World.T.FOREST:
				me._plants(h)
	for o: Dictionary in w.posts:
		me._round_outpost(o, tiles)
	East.towers(me, tiles)
	for river in w.rivers:
		me._spring(river["line"], tiles)
	for batch: Batch in me.found.values():
		batch.under.resize(batch.on.size())
		for k in batch.on.size():
			batch.under[k] = w.land.height_at(Vector2(batch.floats[k * FLOATS + 3], batch.floats[k * FLOATS + 11]))
	return me.found


## Rocks at the foot of an outpost's cliffs and scrub on their rim; nothing before its quay.
func _round_outpost(o: Dictionary, tiles: Array[Vector2i]) -> void:
	var over := World.built_on(o)
	for h in tiles:
		if not world.outposts.has(h) or not is_same(world.outpost_at(Tile.to_plane(h)), o) or (o.has("kind") and Tile.to_plane(h).y > o["center"].y + World.SITE_BEACH.x):
			continue
		r.seed = hash(h) + 5
		for k in 3:
			var p := near(Tile.to_plane(h))
			if over.any(func(b: Rect2) -> bool: return b.grow(1.1).has_point(p - o["center"])):
				continue
			var c := world.field_at("coast", p)
			if c > -0.8 and c < 0.35 and r.randf() < 0.7:
				rock("block", p, r.randf_range(0.7, 1.7), 0.2, h, INF, 0.8)
			elif c > 0.9 and c < 1.9 and r.randf() < 0.3:
				rock("slab" if r.randf() < 0.5 else "chips", p, r.randf_range(0.5, 0.9), 0.1, h)
			elif c > 0.8 and c < 2.0 and r.randf() < 0.6:
				plant(["tuft", "thyme", "broom", "scrub"][r.randi() % 4], p, r.randf_range(0.7, 1.0), h)


## Where a river wells up: out from between boulders.
func _spring(line: PackedVector2Array, tiles: Array[Vector2i]) -> void:
	var h := Tile.from_plane(line[0])
	if h not in tiles:
		return
	r.seed = hash(h) + 9
	var down := (line[mini(4, line.size() - 1)] - line[0]).angle()
	for k in 7:
		var a := down + PI + lerpf(-1.9, 1.9, k / 6.0) + r.randf_range(-0.12, 0.12)
		var size := r.randf_range(1.1, 2.0) * (1.25 if k in [2, 3, 4] else 0.8)
		var p := line[0] + Vector2.from_angle(a) * (0.45 + size * 0.42)
		rock("slab" if k % 3 == 0 else "block", p, size, 0.06, Tile.from_plane(p), INF, 0.1)


## Soft noise for the things' patterns, 0..1.
static func drift(name: String, p: Vector2) -> float:
	return (_noises[name] as FastNoiseLite).get_noise_2dv(p) * 0.5 + 0.5


## Called once on the main thread before any growing starts.
static func prepare(seed_: int) -> void:
	Trees.forms()  # made now: threads that all made it at their first tree crashed the game now and then
	var k := 0
	for n: Array in [["stony", 0.055], ["strike", 0.012], ["thicket", 0.09], ["golden", 0.05], ["bloom", 0.07]]:
		var f := FastNoiseLite.new()
		f.seed = seed_ + 40 + k
		f.frequency = n[1]
		f.fractal_octaves = 3
		_noises[n[0]] = f
		k += 1


## A fixed random number for a tile, to pick the few that get something big.
static func pick(h: Vector2i, salt: int) -> float:
	return float(posmod(hash(Vector3i(h.x, h.y, salt)), 100003)) / 100003.0


## Whether a tile's number is the highest among all tiles within n: spreads big things evenly, never in a grid.
static func chief(h: Vector2i, n: int, salt: int) -> bool:
	var mine := pick(h, salt)
	for dy in range(-n, n + 1):
		for dx in range(-n, n + 1):
			if (dx or dy) and dx * dx + dy * dy <= n * n + 1 and pick(h + Vector2i(dx, dy), salt) > mine:
				return false
	return true


func put(mesh: String, at: Vector3, turn: float, size: float, tile: Vector2i, tint := Color.WHITE, custom := Color(0, 0, 0, 0), tall := 1.0) -> void:
	if not found.has(mesh):
		found[mesh] = Batch.new()
	if mesh.begins_with("rock:"):  # its stone is that of its island
		custom.g = _stone_of(world.island.get(tile, -1))
		custom.b = _rich
		custom.a = _ore
	var batch: Batch = found[mesh]
	var c := cos(turn) * size
	var s := sin(turn) * size
	batch.floats.append_array([c, 0.0, s, at.x, 0.0, size * tall, 0.0, at.y, -s, 0.0, c, at.z,
		tint.r, tint.g, tint.b, tint.a, custom.r, custom.g, custom.b, custom.a])
	batch.on.append(tile)


const ORES := ["copper", "tin", "marble", "jade"]  # in the order of their bits, as in shaders/stone.gdshaderinc
var _stones := {}
var _rich := 0.0  # 1: the rock being put down is a lump of ore ...
var _ore := 0.0   # ... of this kind, 1 for the first of ORES


## The stone of an island and the ores in it as one number: West.Stone, and 4, 8, 16, 32 for copper, tin, marble, jade.
static func stone_code(w: World, i: int) -> int:
	var code: int = West.stone(w, i)
	for k in ORES.size():
		if ORES[k] in w.islands[i]["fertility"]:
			code += 4 << k
	return code


## A place for a mine: lumps of the ore against the rock, and the trial shaft somebody has dug there.
func _mine_spot(spot: Dictionary) -> void:
	var keep := r.state
	var h: Vector2i = spot["tiles"][0]
	r.seed = hash(h) + 41
	var mid := Tile.center(spot["tiles"])
	var back := Vector2.ZERO  # to the rock
	for t: Vector2i in spot["tiles"]:
		for n in Tile.neighbors(t):
			if world.terrain.get(n) == World.T.ROCK or (world.cliff(t, n) and world.level.get(n, 0) > world.level.get(t, 0)):
				back += (Tile.to_plane(n) - mid).normalized()
	back = back.normalized() if back.length() > 0.1 else Vector2(0, -1)
	var at := mid + back * 0.55
	put("plant:minespot", Vector3(at.x, land.height_at(at) - 0.03, at.y), atan2(-back.x, -back.y), 1.0, Tile.from_plane(at) if Tile.from_plane(at) in spot["tiles"] else h)
	_rich = 1.0
	_ore = ORES.find(spot["ore"]) + 1.0
	for k in 6:
		var p := mid + back.rotated([-1.0, 1.0, -1.7, 1.5, 2.6, -2.7][k]) * r.randf_range(0.75, 1.15)
		var on := Tile.from_plane(p)
		rock("ore" if k < 4 else "chips", p, r.randf_range(0.75, 1.2) if k < 2 else r.randf_range(0.4, 0.7), 0.1, on if on in spot["tiles"] else h, r.randf() * TAU, 0.95)
	_rich = 0.0
	_ore = 0.0
	r.state = keep


## Lumps of marble at the foot of the rocks, where a quarry could stand: that one goes to any rock.
func _marble(h: Vector2i) -> void:
	if world.terrain[h] not in World.BUILDABLE or "marble" not in world.islands[world.island[h]]["fertility"] or not chief(h, 3, 640) or pick(h, 641) > 0.62:
		return
	if not Tile.neighbors(h).any(func(n: Vector2i) -> bool: return world.terrain.get(n, -1) == World.T.ROCK):
		return
	var keep := r.state
	r.seed = hash(h) + 41
	_rich = 1.0
	_ore = ORES.find("marble") + 1.0
	var p := near(Tile.to_plane(h), 0.4)
	for n in r.randi_range(2, 4):
		rock("chips" if n > 1 else "ore", p + Vector2.from_angle(r.randf() * TAU) * (r.randf_range(0.6, 0.9) if n else 0.0), r.randf_range(0.4, 1.0), 0.08, h, r.randf() * TAU, 0.9)
	_rich = 0.0
	_ore = 0.0
	r.state = keep


func _stone_of(i: int) -> float:
	if i < 0:
		return 0.0
	if not _stones.has(i):
		_stones[i] = float(stone_code(world, i))
	return _stones[i]


func plant(kind: String, p: Vector2, size: float, tile: Vector2i, tint := Color.WHITE) -> void:
	put("plant:" + kind, Vector3(p.x, land.height_at(p) - 0.02, p.y), r.randf() * TAU, size, tile, tint)


## A tree (see Trees). Form and shade follow from the place and n, its number on the tile, so they never change.
func tree(kind: String, p: Vector2, h: Vector2i, n: int, young := false, size := 0.0) -> void:
	var forms := Trees.count(kind)
	var form := forms - 1 if young else int(pick(h, 60 + n) * (forms - 1))
	if size == 0.0:
		size = lerpf(0.84, 1.14, pick(h, 70 + n))
	var tint := Color(0.9, 0.96, 0.98).lerp(Color(1.06, 1.0, 0.88), pick(h, 80 + n)) if kind != "almond" else Color.WHITE
	put("tree:%s%d" % [kind, form], Vector3(p.x, land.height_at(p) - 0.02, p.y), pick(h, 90 + n) * TAU, size, h, tint)


func near(mid: Vector2, far := 0.78) -> Vector2:
	return mid + Vector2(r.randf_range(-far, far), r.randf_range(-far, far))


func rock(kind: String, p: Vector2, size: float, sink: float, tile: Vector2i, turn := INF, bare := 0.4) -> void:
	if turn == INF:
		turn = (drift("strike", p) - 0.5) * 1.6 + r.randf_range(-0.22, 0.22)  # beds keep their direction over the island
	var y := land.height_at(p)
	var low := y
	for o: Vector2 in [Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4)]:
		low = minf(low, land.height_at(p + o * size))
	y = lerpf(low, y, 0.0 if size < 2.5 else 0.45)  # bedded into the slope; the great ones stand out of it
	put("rock:%s%d" % [kind, r.randi() % Rocks.KINDS[kind]], Vector3(p.x, y - sink * size, p.y), turn, size, tile, Color.WHITE, Color(bare, 0, 0, 0))


## A rock standing in the sea, with smaller ones about it.
func _stack(mid: Vector2, h: Vector2i) -> void:
	var size := r.randf_range(1.5, 2.7)
	put("rock:spire%d" % (r.randi() % Rocks.KINDS["spire"]), Vector3(mid.x, -0.3 * size, mid.y), r.randf_range(-0.6, 0.6), size, h, Color.WHITE, Color(0.7, 0, 0, 0))
	for k in r.randi_range(1, 3):
		_in_surf(mid + Vector2.from_angle(r.randf() * TAU) * size * r.randf_range(0.5, 0.8), r.randf_range(0.6, 1.3), h)


func _in_surf(p: Vector2, size: float, h: Vector2i) -> void:
	if land.height_at(p) < 0.0:
		put("rock:block%d" % (r.randi() % Rocks.KINDS["block"]), Vector3(p.x, -0.22 * size, p.y), r.randf_range(-0.5, 0.5), size, h, Color.WHITE, Color(1, 0, 0, 0))


func _rocks(h: Vector2i) -> void:
	var t: int = world.terrain[h]
	var k := h.y * world.cols + h.x
	var mid := Tile.to_plane(h)
	var peak: float = world.fields["peak"][k]
	var coast: float = world.fields["coast"][k]
	var p := mid + Vector2(r.randf_range(-0.7, 0.7), r.randf_range(-0.7, 0.7))
	if land.bank_at(p) < 0.9:
		return
	if t == World.T.ROCK and peak > 1.1:
		if land.rise_at(p, 0.8).length() > 1.2:
			return  # a bare face
		if chief(h, 2, 1):
			rock("slab", p, r.randf_range(1.8, 3.6), 0.12, h, INF, 0.5)
		elif r.randf() < 0.22:
			rock("slab" if r.randf() < 0.5 else "block", p, r.randf_range(1.0, 2.1), 0.08, h)
		elif r.randf() < 0.22:
			rock("chips", p, r.randf_range(0.7, 1.3), 0.02, h)
		return
	_cliff(h, mid, coast)
	if t == World.T.ROCK or t == World.T.RIVER:
		return
	if world.region(world.island[h]) == "east":
		East.boulders(self, h, mid, coast)
		return
	var stony := drift("stony", mid) + (0.16 if world.shelf.get(h, 0) >= 4 else 0.0) + clampf(peak, 0.0, 1.0) * 0.2
	if coast < 5.0 or world.fields["wet"][k] > 0.62:
		stony -= 0.16
	if stony > 0.6 and chief(h, 2, 3) and r.randf() < (stony - 0.5) * 4.0:  # beds breaking out of the meadow
		var size := r.randf_range(1.0, 2.3)
		rock("slab" if r.randf() < 0.72 else "block", p, size, 0.12, h, INF, 0.2)
		for n in r.randi_range(1, 3):
			var a := r.randf() * TAU
			rock("chips" if r.randf() < 0.6 else "block", p + Vector2.from_angle(a) * size * r.randf_range(0.6, 0.95), r.randf_range(0.5, 0.9), 0.06, h)
	elif stony > 0.56 and r.randf() < 0.16:
		rock("chips", p, r.randf_range(0.5, 1.0), 0.02, h)


## Blocks along a cliff's edge: columns of stone standing in its face, and what has fallen from it.
func _cliff(h: Vector2i, mid: Vector2, coast: float) -> void:
	var picks: Array = []  # the steepest places in the tile, not too close together
	for j in 3:
		for i in 3:
			var q := mid + Vector2(i - 1, j - 1) * 0.53 + Vector2(r.randf_range(-0.15, 0.15), r.randf_range(-0.15, 0.15))
			var g := land.rise_at(q, 0.4)
			if g.length() > 1.15:
				picks.append([g.length() + r.randf() * 0.3, q, g])
	picks.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var used: Array[Vector2] = []
	for c: Array in picks:
		var q: Vector2 = c[1]
		if used.size() >= 2 or used.any(func(u: Vector2) -> bool: return u.distance_to(q) < 0.95):
			continue
		var down := -(c[2] as Vector2).normalized()
		var low := land.height_at(q + down * 0.95)
		var high := land.height_at(q - down * 0.95)
		if high - low < 0.85 or land.bank_at(q) < 0.5 or (high - low > 3.2 and world.region(world.island[h]) == "east"):  # there a pillar stands
			continue
		used.append(q)
		low = maxf(low, -0.4)
		var size := (high - low + 0.32) * r.randf_range(0.94, 1.1)
		var at := q - down * size * 0.17
		put("rock:cliff%d" % (r.randi() % Rocks.KINDS["cliff"]), Vector3(at.x, low - 0.14, at.y), atan2(down.x, down.y) + r.randf_range(-0.16, 0.16), size, h, Color.WHITE, Color(0.35, 0, 0, 0))
		var foot := q + down * r.randf_range(0.9, 1.5)
		if r.randf() < 0.42:
			rock("block" if r.randf() < 0.6 else "chips", foot + down.orthogonal() * r.randf_range(-0.6, 0.6), r.randf_range(0.5, 1.15), 0.08, Tile.from_plane(foot))
		if coast < 3.0:  # boulders lying in the surf, the big ones close in
			for k in 3:
				if r.randf() < 0.38:
					var off := r.randf_range(1.2, 3.6)
					_in_surf(q + down * off + down.orthogonal() * r.randf_range(-0.9, 0.9), r.randf_range(0.5, 2.2 - off * 0.35), h)


# --- plants --------------------------------------------------------------------------------

const BLOOMS := [Color("d8402c"), Color("e0492f"), Color("d8402c"), Color("f4f0e2"), Color("ecc33c"), Color("a884c4")]


func _plants(h: Vector2i) -> void:
	var t: int = world.terrain[h]
	var k := h.y * world.cols + h.x
	var mid := Tile.to_plane(h)
	var wood: float = world.fields["wood"][k]
	var wet: float = world.fields["wet"][k]
	var peak: float = world.fields["peak"][k]
	var coast: float = world.fields["coast"][k]
	var east: bool = world.region(world.island[h]) == "east"
	if east:
		East.plants(self, h)
		return
	West.more(self, h)
	var bank := land.bank_at(mid)
	if bank < 2.6:
		_riverside(mid, h)
		if t == World.T.RIVER:
			return
	var slope := land.rise_at(mid, 0.7).length()
	if t == World.T.ROCK:
		if peak > 1.1 and peak < 7.0 and r.randf() < 0.16:
			tree("fir" if r.randf() < 0.75 else "pine", near(mid), h, 0)
		if r.randf() < 0.3:
			plant("scrub" if r.randf() < 0.6 else "broom", near(mid), r.randf_range(0.55, 0.9), h)
		if r.randf() < 0.35:
			plant("clump", near(mid), r.randf_range(0.6, 0.95), h)
		return
	if slope > 1.0:  # the lip of a cliff: scrub hanging over it
		if r.randf() < 0.5:
			var up := land.rise_at(mid, 0.5).normalized()
			plant("scrub" if r.randf() < 0.7 else "broom", mid + up * r.randf_range(0.5, 0.9), r.randf_range(0.6, 0.95), h)
		return
	if t == World.T.SAND:
		if coast > 2.4 and r.randf() < 0.3:
			plant("clump", near(mid), r.randf_range(0.5, 0.8), h)
		if coast > 2.0 and r.randf() < 0.05:
			plant("bloom", near(mid), 1.0, h, Color("f6f2e6"))
		return
	if t == World.T.FOREST:
		var high := peak  # the woods at the foot of the mountains are fir woods
		for d: Vector2i in Tile.DIRS:
			for far: int in [3, 6]:
				var o := h + d * far
				if o.x >= 0 and o.y >= 0 and o.x < world.cols and o.y < world.rows:
					high = maxf(high, world.fields["peak"][o.y * world.cols + o.x] * (0.6 if far == 3 else 0.35))
		for n in 2:  # few, for their crowns are wide
			var p := near(mid, 0.85)
			var deep := world.field_at("wood", p)
			if deep < 0.012:  # the wood's edge follows its own line, not the tiles
				if r.randf() < 0.45:
					plant("scrub", p, r.randf_range(0.6, 1.0), h)
				continue
			if n == 1 and r.randf() < 0.15:
				continue
			var kind := _tree(wet, high)
			var edge := pick(h, 50 + n) if deep < 0.07 else 1.0
			if edge < 0.3 and high < 0.5:
				kind = "strawberry"
			tree(kind, p, h, n, edge > 0.3 and edge < 0.55)
		if r.randf() < 0.3:
			plant("scrub", near(mid), r.randf_range(0.5, 0.85), h)
		return
	# open meadow
	if wood > -0.09 and r.randf() < 0.34:  # scrub and young trees along the edge of the woods
		plant("scrub" if r.randf() < 0.75 else "broom", near(mid), r.randf_range(0.6, 1.05), h)
		if r.randf() < 0.22:
			tree(_tree(wet, peak), near(mid), h, 0, true)
	if bank > 0.9 and bank < 3.6 and slope < 0.5 and chief(h, 1, 7):  # by the rivers
		if pick(h, 8) < 0.4:
			tree("plane", near(mid, 0.4), h, 3)
		elif pick(h, 8) < 0.7:
			var turn := pick(h, 9) * TAU
			for n in 3 + int(pick(h, 10) * 2.0):  # poplars stand in company
				var p := mid + Vector2.from_angle(turn + n * 2.4) * (0.5 + n * 0.42)
				if land.bank_at(p) > 0.7 and world.island.has(Tile.from_plane(p)):
					tree("poplar", p, h, n, n == 2)
	var thicket := drift("thicket", mid)
	if thicket > 0.63:
		for n in 2:
			if r.randf() < (thicket - 0.56) * 4.0:
				plant("broom" if r.randf() < 0.45 else "scrub", near(mid), r.randf_range(0.6, 1.1), h)
	elif chief(h, 3, 5):  # trees standing alone: olives in the open, a cypress here and there
		var pick_ := r.randf()
		if pick_ < 0.62:
			tree("olive", near(mid, 0.5), h, 4)
		elif pick_ < 0.76:
			tree("cypress", near(mid, 0.5), h, 4)
		elif pick_ < 0.86:
			tree("almond", near(mid, 0.5), h, 4)
	var golden := drift("golden", mid) - wet * 0.22 + 0.06
	if golden > 0.55:
		for n in 4:
			if r.randf() < (golden - 0.5) * 3.2:
				plant("clump", near(mid), r.randf_range(0.6, 1.1), h)
	elif r.randf() < 0.3:
		plant("tuft", near(mid), r.randf_range(0.9, 1.3), h, Color("98a552").lerp(Color("c9b45e"), clampf(1.1 - wet, 0.0, 1.0)))
	if drift("stony", mid) > 0.55 and r.randf() < 0.22:
		plant("thyme", near(mid), r.randf_range(0.8, 1.3), h)
	var bloom := drift("bloom", mid)
	if bloom > 0.6:
		var tint: Color = BLOOMS[int(drift("strike", mid * 3.0) * 11.0) % BLOOMS.size()]  # one kind to a drift
		for n in 3:
			if r.randf() < (bloom - 0.55) * 4.0:
				plant("bloom", near(mid), r.randf_range(0.9, 1.3), h, tint if r.randf() < 0.85 else Color("f4f0e2"))


func _tree(wet: float, peak: float) -> String:
	var pick_ := r.randf()
	if peak > 0.5:
		return "fir" if pick_ < 0.72 else "pine" if pick_ < 0.92 else "cypress"
	if wet > 0.5:
		return "oak" if pick_ < 0.66 else "pine" if pick_ < 0.9 else "cypress"
	return "pine" if pick_ < 0.52 else "oak" if pick_ < 0.84 else "cypress" if pick_ < 0.95 else "strawberry"


## Reeds in the shallows, oleander and lush grass on the banks.
func _riverside(mid: Vector2, h: Vector2i) -> void:
	for n in 4:
		var p := near(mid)
		var d := land.bank_at(p)
		if land.rise_at(p, 0.4).length() > 0.9 or land.rise_at(p, 1.4).length() > 0.5:
			continue  # not on rocks or where the water falls
		if d > -0.3 and d < 0.28 and r.randf() < 0.34:
			plant("reeds", p, r.randf_range(0.75, 1.15), h)
		elif d > 0.5 and d < 1.7 and r.randf() < 0.13:
			plant("oleander", p, r.randf_range(0.75, 1.15), h)
		elif d > 0.4 and d < 2.6 and r.randf() < 0.34:
			plant("tuft", p, r.randf_range(1.0, 1.5), h, Color("8fab4c"))
