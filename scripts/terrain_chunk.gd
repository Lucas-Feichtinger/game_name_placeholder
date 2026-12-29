class_name TerrainChunk
extends Node3D
## A block of the map, SPAN tiles a side: the ground, and everything that grows or lies on it.
## The ground is one grid mesh shared by all chunks, bent to shape and painted by shaders/land.gdshader from the maps
## in Land. Nothing in it follows the tiles.

const STEP := 0.55  # height of one level
const SPAN := 32    # tiles to a side (main.gd's CHUNK)
const COLORS := {
	"deep": Color("1f5e8a"), "shallow": Color("54b4bd"), "sand": Color("e4cf9b"), "grass": Color("aca763"),
	"forest": Color("8b8f55"), "rock": Color("cfc8b6"), "river": Color("5fb6b8"), "road": Color("c5a47a"), "paving": Color("d3bd93"),
	"marble": Color("e6e1d6"), "field": Color("86603e"), "vines": Color("a3a05a"), "grove": Color("94704c"),
	"flax": Color("93a874"), "pasture": Color("b3b068"), "goatpasture": Color("b8a96a"), "planks": Color("a87a4c"),
	"quarry": Color("ddd5c3"), "clay": Color("b07a4c"), "yard": Color("cdb68c"), "garden": Color("c4ae78"),
	"paddy": Color("6fae9c"), "bamboo": Color("7e9a4c"), "herbs": Color("8aa862"), "lacquertrees": Color("7a9050"),
	"mulberries": Color("8aa656"), "saltpan": Color("ebe7dc"), "drill": Color("d6c193"),
}
const S := PixelArt.Surf
const SURF := {
	"sand": S.GRASS, "grass": S.GRASS, "forest": S.GRASS, "pasture": S.GRASS, "goatpasture": S.GRASS,
	"grove": S.SOIL, "vines": S.GRASS, "flax": S.FIELD, "field": S.SOIL, "paddy": S.FIELD, "herbs": S.GRASS,
	"bamboo": S.GRASS, "lacquertrees": S.GRASS, "mulberries": S.GRASS,
	"rock": S.ROCK, "quarry": S.ROCK, "road": S.DIRT, "yard": S.DIRT, "clay": S.DIRT, "paving": S.COBBLE,
	"marble": S.MARBLE, "planks": S.PLANKS, "saltpan": S.SAND, "garden": S.GRASS, "drill": S.DIRT,
}
## The grounds under buildings and fields as the land shader draws them (shaders/worked.gdshaderinc), by the number it
## knows them by (0: open land). Each: how it is drawn, its two tones as they look in full sun, and the colour of the
## crop on it, for when one looks from too far away to see the plants.
enum Work { GRASS, EARTH, FURROWS, SETTS, SLABS, BOARDS, FLOODED, BEDROCK }
const WORKED := {
	"": [Work.GRASS, Color.BLACK, Color.BLACK],
	"paving": [Work.SETTS, Color("dac49a"), Color("cdb68b")], "marble": [Work.SETTS, Color("e2d2ad"), Color("d6c39b")],
	"planks": [Work.BOARDS, Color("b99468"), Color("9c7850")], "quarry": [Work.BEDROCK, Color("dfcda6"), Color("cfbb92")],
	"field": [Work.FURROWS, Color("8f6642"), Color("a67a50"), Color("b18141")], "grove": [Work.FURROWS, Color("9c7249"), Color("b48a5a")],
	"vines": [Work.FURROWS, Color("a98552"), Color("b79a5c")], "flax": [Work.FURROWS, Color("8a7a48"), Color("93904f"), Color("81804b")],
	"pasture": [Work.GRASS, Color(0.02, 0, 0), Color.BLACK], "goatpasture": [Work.GRASS, Color(0.22, 0, 0), Color.BLACK],
	"paddy": [Work.FLOODED, Color("6fa59a"), Color("8abdaa"), Color("73985a")], "saltpan": [Work.FLOODED, Color("cfdcd6"), Color("ebe6da")],
	"clay": [Work.EARTH, Color("b9784a"), Color("a2653c")], "yard": [Work.EARTH, Color("d3b581"), Color("c4a26c")],
	"garden": [Work.EARTH, Color("c8ae72"), Color("b39e62")], "drill": [Work.EARTH, Color("dcc591"), Color("cfb47d")],
	"road": [Work.EARTH, Color("c9aa74"), Color("b7945f")], "herbs": [Work.EARTH, Color("94964e"), Color("a3814e"), Color("727d41")],
	"bamboo": [Work.EARTH, Color("8b9448"), Color("7a7f40")], "lacquertrees": [Work.EARTH, Color("99984f"), Color("a88e52")],
	"mulberries": [Work.EARTH, Color("97a04e"), Color("a5914f")],
}
static var BUILT := WORKED.keys()
const DECOR := {
	"forest": ["tree", 3, 0.85], "grove": ["olive", 2, 1.0], "vines": ["vine", 2, 1.0], "field": ["wheat", 7, 1.0],
	"flax": ["flax", 7, 1.0], "rock": ["boulder", 1, 0.3], "quarry": ["block", 2, 0.7], "clay": ["clay", 2, 0.8],
	"pasture": ["sheep", 1, 0.7], "goatpasture": ["goat", 1, 0.7],
	"paddy": ["rice0", 8, 1.0], "bamboo": ["canes0", 3, 1.0], "herbs": ["herb0", 5, 1.0], "lacquertrees": ["tapped0", 2, 1.0],
	"mulberries": ["mulberry0", 3, 1.0],
}

## Low plants and crops: they cast no shadow but stand in the shade of others, and drop out when zoomed far out.
const LOW := ["tuft", "bloom", "clump", "thyme", "reeds", "fern", "plume", "lotus", "lavender", "asphodel", "poppies", "thistle", "acanthus", "daffodil", "wheat", "flax", "ricebank0", "ricebank1", "shoots0", "rice0", "rice1", "rice2", "herb0", "herb1", "herb2", "herb3", "herb4"]
const SOWN := ["wheat", "flax", "rice0", "rice1", "rice2", "herb0", "herb1", "herb2", "herb3", "herb4"]  # those of them that are crops
## How far from the camera small things are still drawn (the camera stands 80 + 0.83 x its zoom away), and from where
## on trees are drawn in their simpler versions (about zoom 50 and 205).
const SEEN := {"hurdle": 420.0, "grapebasket": 260.0, "heron": 300.0, "chips": 260.0, "scrub": 420.0, "broom": 420.0, "oleander": 420.0, "azalea": 420.0, "rockrose": 420.0, "caper": 300.0, "driftwood": 260.0, "round": 420.0, "block": 420.0, "cliff": 520.0}
const Trees := preload("res://scripts/trees.gd")
const WildThings := preload("res://scripts/wild_things.gd")
## The crops of all fields go at once, by the camera's zoom and not by each block's own distance, or fields would change
## in pieces. Before that, from CROP_PAINT on, their colour is painted on the ground below them, so nobody sees them go.
const CROP_PAINT := 180.0
const CROP_END := 225.0
const TREE_MID := 120.0
const TREE_FAR := 250.0

static var _crops_seen := true
static var _grids := {}
static var _low_mat: ShaderMaterial   # for low plants that grow wild
static var _sown_mat: ShaderMaterial  # the same for crops
static var _land_mat: ShaderMaterial

var world: World
var tiles: Array[Vector2i] = []
var _ground := MeshInstance3D.new()
var _far := MeshInstance3D.new()
var _bridges := MeshInstance3D.new()


static func height(world_: World, h: Vector2i) -> float:
	return height_at(world_, Tile.to_plane(h))


## How high one stands at any point: the ground, or the deck of a bridge.
static func height_at(world_: World, p: Vector2) -> float:
	var y := ground_at(world_, p)
	if world_.land and world_.land.bank_at(p) < 0.5:
		y = maxf(y, Bridges.deck_at(world_, p))
	return y


## The ground's height at any point.
static func ground_at(world_: World, p: Vector2) -> float:
	if world_.land:
		return world_.land.height_at(p)
	return 0.1 + world_.level.get(Tile.from_plane(p), 0) * STEP  # test maps have no fine surface


## A ground's base colour with its surface texture id in the alpha.
static func color(ground: String) -> Color:
	var c: Color = COLORS[ground]
	c.a = PixelArt.code(SURF.get(ground, S.PLAIN))
	return c


## The ways a road leaves its tile: to roads across its edges, across a corner only where no edge leads there too;
## a dead end turns to the building it serves.
static func road_links(world_: World, h: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in Tile.DIRS:
		if world_.is_road(h + d) and (d.x == 0 or d.y == 0 or not (world_.is_road(h + Vector2i(d.x, 0)) or world_.is_road(h + Vector2i(0, d.y)))):
			out.append(d)
	if out.size() <= 1:
		for d in Tile.EDGES:
			if world_.occupant.has(h + d) and not world_.is_road(h + d) and d not in out:
				out.append(d)
				break
	return out


## The one material for the ground, reading the world's maps.
static func land_material(world_: World, gain := Vector3(1.55, 1.25, 0.92)) -> ShaderMaterial:
	if _land_mat == null:
		_land_mat = ShaderMaterial.new()
		_land_mat.shader = load("res://shaders/land.gdshader")
		var kinds := PackedInt32Array()
		var tones := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for k in 32:
			var it: Array = WORKED[BUILT[mini(k, BUILT.size() - 1)]]
			kinds.append(it[0])
			for t in 3:
				var c: Color = it[1 + t] if it.size() > 1 + t else Color.BLACK
				tones[t].append(Vector3(c.r, c.g, c.b))
		_land_mat.set_shader_parameter("built_kind", kinds)
		_land_mat.set_shader_parameter("built_a", tones[0])
		_land_mat.set_shader_parameter("built_b", tones[1])
		_land_mat.set_shader_parameter("built_crop", tones[2])
		_land_mat.set_shader_parameter("sun_gain", gain)
	var land := world_.land
	for m in ["height_map", "bank_map", "shore_map", "cover_map", "tile_map"]:
		_land_mat.set_shader_parameter(m, land.get(m))
	_land_mat.set_shader_parameter("east_x", land.east_x)
	return _land_mat


static func _low_material(sown := false) -> ShaderMaterial:
	if _low_mat == null:
		_low_mat = Models.material().duplicate()
		_low_mat.set_shader_parameter("shaded", 1.0)
		_sown_mat = _low_mat.duplicate()
	return _sown_mat if sown else _low_mat


## Tells the fields how far off the camera is (CameraRig, whenever the view moves).
static func seen_from(away: float, tree: SceneTree) -> void:
	if _land_mat:
		_land_mat.set_shader_parameter("crop_paint", smoothstep(CROP_PAINT, CROP_END - 8.0, away))
	var seen := away < CROP_END
	if seen != _crops_seen:
		_crops_seen = seen
		tree.set_group("crops", "visible", seen)


## A setting: of the low plants that grow wild only every `every`-th is drawn. Fields stay as they are.
static func thin_out(every: int) -> void:
	_low_material().set_shader_parameter("every", every)
	WildThings.low_material().set_shader_parameter("every", every)


## A flat grid over one chunk, `cells` to a tile's side, with its corner at the chunk's first height.
static func _grid(cells: int) -> ArrayMesh:
	if not _grids.has(cells):
		var n := SPAN * cells
		var step := Tile.SIZE / cells
		var verts := PackedVector3Array()
		verts.resize((n + 1) * (n + 1))
		var idx := PackedInt32Array()
		idx.resize(n * n * 6)
		var t := 0
		for j in n + 1:
			for i in n + 1:
				var v := j * (n + 1) + i
				verts[v] = Vector3(i * step, 0, j * step)
				if i < n and j < n:
					for q in ([v, v + 1, v + n + 1, v + 1, v + n + 2, v + n + 1] if (i + j) % 2 == 0 else [v, v + 1, v + n + 2, v, v + n + 2, v + n + 1]):
						idx[t] = q
						t += 1
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_grids[cells] = m
	return _grids[cells]


func _ready() -> void:
	var corner := tiles[0]
	for h in tiles:
		corner = corner.min(h)
	var at := Tile.to_plane(corner) + Vector2(Land.FIRST, Land.FIRST)
	for g: MeshInstance3D in [_ground, _far]:
		g.mesh = _grid(4 if g == _ground else 1)
		g.material_override = land_material(world)
		g.position = Vector3(at.x, 0, at.y)
		g.custom_aabb = AABB(Vector3(0, -2, 0), Vector3(SPAN * Tile.SIZE, 26, SPAN * Tile.SIZE))
		add_child(g)
	_ground.visibility_range_end = 340.0  # zoomed far out a coarser grid will do
	_far.visibility_range_begin = 340.0
	add_child(_bridges)
	rebuild()


var wild := {}           # what nature put here (see Wild), before buildings cleared some of it
var _things := {}        # mesh name -> its MultiMeshInstance3Ds (near, and far for trees)
var _sown := {}          # tile -> that tile's last Crops.sow batches
var _near := [{}, {}, {}]  # _beside() within 1 and 2 tiles, tile -> what it found, while this block is rebuilt
static var _young := {}  # _is_young(), by name
var _worked := {}        # tiles beside a building, now or once: the ground there may have been drawn to its plot


## Rebuild the plants of this chunk. `changed` is the tiles that moved since the last rebuild; empty means sow all.
func rebuild(changed: Array = []) -> void:
	_near = [{}, {}, {}]
	if wild.is_empty():
		wild = Wild.grow(world, tiles)
	_mark_worked(changed)
	if changed.is_empty() and _worked.is_empty() and _things.is_empty() and not tiles.any(_felled):  # nothing was ever built here: all as it grew
		_sown.clear()
		for name: String in wild:
			_show(name, (wild[name] as Wild.Batch).floats)
		return
	var all := Crops.sow(world, tiles, changed, _sown)
	_keep_low(all)
	for name: String in wild:
		var batch: Wild.Batch = wild[name]
		var kind := name.get_slice(":", 1).rstrip("0123456789")
		var room: int = Wild.ROOM.get(kind, 0)
		var stays := PackedByteArray()
		stays.resize(batch.on.size())
		var floats := batch.floats
		var moved := false
		var gone := 0
		for k in batch.on.size():
			var h := batch.on[k]
			if (name.begins_with("tree:") and _beside(h) and not _is_young(name)) or _taken(h, room) or (name.begins_with("tree:") and _felled(h)) or (name.begins_with("rock:") and _cut(h)) or (kind in ["reeds", "oleander", "lotus"] and _by_bridge(h)):
				gone += 1
			else:
				stays[k] = 1
				if _worked.has(h):
					var up := _lift(batch, k, kind)
					if absf(up) > 0.001:
						if not moved:
							moved = true
							floats = floats.duplicate()  # the wild keeps its own
						floats[k * Wild.FLOATS + 7] += up
		if gone or all.has(name):
			var kept: PackedFloat32Array = (all[name] as Wild.Batch).floats if all.has(name) else PackedFloat32Array()
			for k in stays.size():
				if stays[k]:
					kept.append_array(floats.slice(k * Wild.FLOATS, (k + 1) * Wild.FLOATS))
			floats = kept
		_show(name, floats)
	for name: String in all:
		if not wild.has(name):
			_show(name, (all[name] as Wild.Batch).floats)
	for name: String in _things:
		if not wild.has(name) and not all.has(name):
			_show(name, PackedFloat32Array())
	_bridges.mesh = Bridges.make(world, tiles)


## Notes the tiles round what was built or pulled down; without `changed` round everything that stands here.
func _mark_worked(changed: Array) -> void:
	if changed.is_empty():
		changed = []
		for h in tiles:
			if world.occupant.has(h) or world.woods.has(h):
				changed.append(h)
		var lo: Vector2i = tiles[0]  # and in the strip round the block
		var hi: Vector2i = tiles[0]
		for h in tiles:
			lo = lo.min(h)
			hi = hi.max(h)
		for y in range(lo.y - 2, hi.y + 3):
			for x in range(lo.x - 2, hi.x + 3):
				var h := Vector2i(x, y)
				if (x < lo.x or x > hi.x or y < lo.y or y > hi.y) and world.occupant.has(h):
					changed.append(h)
	for h: Vector2i in changed:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				_worked[h + Vector2i(dx, dy)] = true


## How far the ground under a wild thing has been moved since it was put there: bushes and rocks beside a plot go with
## it. A piece of cliff stands in the face, from its foot to its top, and stays.
func _lift(batch: Wild.Batch, k: int, kind: String) -> float:
	if kind in ["cliff", "spire", "karst"]:
		return 0.0
	return world.land.height_at(Vector2(batch.floats[k * Wild.FLOATS + 3], batch.floats[k * Wild.FLOATS + 11])) - batch.under[k]


## Trees beside a building or a road stand as young ones, so that they hide nothing: here they are added in that form
## (rebuild leaves out the tall ones), both those that grow wild and those a woodcutter planted.
func _keep_low(all: Dictionary) -> void:
	for source: Dictionary in [wild, all]:
		for name: String in source.keys():
			if not name.begins_with("tree:") or _is_young(name):
				continue
			var kind := name.get_slice(":", 1).rstrip("0123456789")
			if source == all and kind == "olive":
				continue  # a grove is what one wants to see there
			var batch: Wild.Batch = source[name]
			var kept := Wild.Batch.new()
			for k in batch.on.size():
				var h := batch.on[k]
				var floats := batch.floats.slice(k * Wild.FLOATS, (k + 1) * Wild.FLOATS)
				if not _beside(h):
					if source == all:
						kept.floats.append_array(floats)
						kept.on.append(h)
				elif source == wild and _beside(h, 1) and Wild.pick(h, 130 + k % 7) < 0.45:
					continue  # close by only some are left
				elif source == all or not (_taken(h, 0) or _felled(h)):
					var small := "tree:%s%d" % [kind, Trees.count(kind) - 1]
					if not all.has(small):
						all[small] = Wild.Batch.new()
					if source == wild and _worked.has(h):
						floats[7] += _lift(batch, k, kind)
					for i in [0, 2, 5, 8, 10]:  # the young form at its own size, whatever the tall one's was
						floats[i] *= 0.95 / batch.floats[k * Wild.FLOATS + 5]
					all[small].floats.append_array(floats)
					all[small].on.append(h)
			if source == all:
				all[name] = kept


func _is_young(name: String) -> bool:
	if not _young.has(name):
		var kind := name.get_slice(":", 1).rstrip("0123456789")
		_young[name] = name == "tree:%s%d" % [kind, Trees.count(kind) - 1]
	return _young[name]


## Whether a building stands within n tiles, or a road on a neighbouring one. Planted trees and groves don't count.
func _beside(h: Vector2i, n := 2) -> bool:
	var known: Dictionary = _near[n]  # many plants stand on one tile
	if not known.has(h):
		known[h] = _look_beside(h, n)
	return known[h]


func _look_beside(h: Vector2i, n: int) -> bool:
	for dy in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var b: Dictionary = world.occupant.get(h + Vector2i(dx, dy), {})
			if b and world.types[b["type"]]["ground"] not in ["forest", "grove"] and (maxi(absi(dx), absi(dy)) < 2 or not b["type"] in World.ROADS):
				return true
	return false


## Whether the woods that stood here at first have been cleared.
func _felled(h: Vector2i) -> bool:
	if world.woods.has(h):  # built on once, or planted since: those trees are Crops'
		return true
	return world.terrain[h] == World.T.GRASS and (world.fields["wood"] as PackedFloat32Array)[h.y * world.cols + h.x] > 0.0


func _by_bridge(h: Vector2i) -> bool:
	return Tile.neighbors(h).any(func(n: Vector2i) -> bool: return Bridges.is_bridge(world, n))


## Whether a quarry has cut into the rock here.
func _cut(h: Vector2i) -> bool:
	return Tile.neighbors(h).any(func(n: Vector2i) -> bool: return world.occupant.has(n) and world.types[world.occupant[n]["type"]]["ground"] == "quarry")


func _taken(h: Vector2i, room: int) -> bool:
	if room == 0:
		return world.occupant.has(h)
	for dy in range(-room, room + 1):
		for dx in range(-room, room + 1):
			if world.occupant.has(h + Vector2i(dx, dy)):
				return true
	return false


func _show(name: String, buffer: PackedFloat32Array) -> void:
	var kind := name.get_slice(":", 1)
	if name.begins_with("tree:") and not _things.has(name):
		if buffer.is_empty():
			return
		var sort := kind.rstrip("0123456789")
		var from: Array[float] = [0.0, TREE_MID, TREE_FAR, 0.0]
		_things[name] = []
		for far in 3:
			var mmi := _many(Trees.mesh(sort, int(kind.trim_prefix(sort)), far))
			mmi.visibility_range_begin = from[far]
			mmi.visibility_range_end = from[far + 1]
			_things[name].append(mmi)
	elif not _things.has(name):
		_things[name] = [_many(Rocks.mesh(kind.rstrip("0123456789"), int(kind.right(1))) if name.begins_with("rock:") else Models.decor(kind))]
		var mmi: MultiMeshInstance3D = _things[name][0]
		mmi.visibility_range_end = SEEN.get(kind.rstrip("0123456789"), 0.0)
		if kind in LOW:
			mmi.material_override = WildThings.low_material() if WildThings.HERBS.has(kind) else _low_material(kind in SOWN)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 230.0
			if kind in SOWN:
				mmi.visibility_range_end = 0.0
				mmi.visible = _crops_seen
				mmi.add_to_group("crops")
	for mmi: MultiMeshInstance3D in _things[name]:
		mmi.multimesh.instance_count = buffer.size() / Wild.FLOATS
		if buffer:
			mmi.multimesh.buffer = buffer


func _many(mesh: Mesh) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = MultiMesh.new()
	mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mmi.multimesh.use_colors = true
	mmi.multimesh.use_custom_data = true
	mmi.multimesh.mesh = mesh
	add_child(mmi)
	return mmi
