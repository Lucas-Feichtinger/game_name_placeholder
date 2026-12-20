class_name Models
## Models built from primitives and sprite cards in code, one mesh each, all with the pixel-art material
## (shaders/world.gdshader, textures from PixelArt). Faces get a surface texture: given explicitly, or
## guessed from the colour (wood browns become planks, light walls plaster, greens leaves...).
## shortcut: hand-made models could replace these later; keep the names so the game code doesn't change.

# Palette: warm, sun-bleached Aegean colours (see references/).
const WALL := Color("f0e6d2")       # whitewash
const CREAM := Color("f4e9d0")
const WALL_WARM := Color("e2cda3")
const HONEY := Color("dcc59a")      # honey limestone masonry
const RUBBLE := Color("c9b48c")
const ROOF := Color("b4593b")       # fired clay tiles
const ROOF_DARK := Color("8c4029")
const BRICK := Color("a4492f")
const THATCH := Color("c4a463")
const WOOD := Color("7d5637")
const WOOD_DARK := Color("4f3724")
const STONE := Color("aaa293")
const MARBLE := Color("f2eee6")
const DOOR := Color("5a3e28")
const WINDOW := Color("2b2a33")
const INTERIOR := Color("2a2226")   # dark doorways and window openings
const SHUTTERS := [Color("4d7591"), Color("6a8a58"), Color("b98445")]  # blue, sage green, ochre
const FLOWERS := [Color("d9432e"), Color("d8649a"), Color("f2eee0"), Color("e8b53a")]
const LEAF := Color("6f9a45")
const LEAF_DARK := Color("5a8442")
const OLIVE_LEAF := Color("a8b283")
const BARK := Color("6b4c38")
const CLAY := Color("c0724a")       # pots and amphorae
const EAST_ROOF := Color("46566a")
const EAST_RED := Color("a8322a")
const EAST_WALL := Color("efe6d4")
const JADE := Color("4fa37a")
const MOSS := Color("6f7f3a")
const MUD := Color("cfae84")       # earth render on rustic walls
const MUD_DAMP := Color("a88a66")

const Trees := preload("res://scripts/trees.gd")
const S := PixelArt.Surf
const C := PixelArt.Card

static var _cache := {}
static var _mat: ShaderMaterial


## One material for every model, the terrain and the plants.
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/world.gdshader")
		_mat.set_shader_parameter("surfaces", PixelArt.surfaces())
		_mat.set_shader_parameter("cards", PixelArt.cards())
	return _mat


## The surface texture a colour gets when none is given.
static func surface(c: Color) -> int:
	if c in [MARBLE]:
		return S.MARBLE
	if c in [STONE, WALL_WARM, HONEY, RUBBLE] or (c.s < 0.14 and c.v > 0.4 and c.v < 0.78):
		return S.STONE
	if c in [WOOD, WOOD_DARK, DOOR, BARK] or (c.h < 0.12 and c.s > 0.3 and c.v < 0.6):
		return S.PLANKS
	if c.g > c.r * 1.05 and c.g > c.b:
		return S.LEAVES
	if c.v > 0.8 and c.s < 0.25:
		return S.PLASTER
	return S.PLAIN


## Collects primitives and sprite cards into one mesh. Solid faces get texture coordinates in world units
## laid along the face: rows run level, columns run up the wall or up the roof slope.
class Builder:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var sizes := PackedVector2Array()  # UV2: card size, zero for solid faces
	var spot := Vector3(1.2, 0, 1.2)  # where the worker stands
	var green: Builder  # the trees in the yard (Trees.into): they have their own material

	func add(mesh: PrimitiveMesh, xf: Transform3D, c: Color, surf := -1) -> void:
		c.a = PixelArt.code(surf if surf >= 0 else Models.surface(c))
		var a := mesh.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var nb := xf.basis.inverse().transposed()
		for k in range(0, idx.size(), 3):
			var fn := (nb * (n[idx[k]] + n[idx[k + 1]] + n[idx[k + 2]])).normalized()
			var t := Vector3.UP.cross(fn)
			t = Vector3.RIGHT if t.length() < 0.05 else t.normalized()
			var bt := fn.cross(t)
			for j in 3:
				var p: Vector3 = xf * v[idx[k + j]]
				verts.append(p)
				normals.append((nb * n[idx[k + j]]).normalized())
				colors.append(c)
				uvs.append(Vector2(p.dot(t), p.dot(bt)))
				sizes.append(Vector2.ZERO)

	## One flat-shaded triangle (counter-clockwise seen from outside), textured like the other solid faces.
	func tri(p0: Vector3, p1: Vector3, p2: Vector3, c: Color, surf := -1) -> void:
		c.a = PixelArt.code(surf if surf >= 0 else Models.surface(c))
		var fn := (p1 - p0).cross(p2 - p0).normalized()  # outward, by the right-hand rule
		var t := Vector3.UP.cross(fn)
		t = Vector3.RIGHT if t.length() < 0.05 else t.normalized()
		var bt := fn.cross(t)
		for p in [p0, p2, p1]:  # Godot's front faces wind clockwise
			verts.append(p)
			normals.append(fn)
			colors.append(c)
			uvs.append(Vector2(p.dot(t), p.dot(bt)))
			sizes.append(Vector2.ZERO)

	func box(size: Vector3, pos: Vector3, c: Color, yaw := 0.0, surf := -1) -> void:
		var m := BoxMesh.new()
		m.size = size
		add(m, Transform3D(Basis(Vector3.UP, yaw), pos + Vector3(0, size.y * 0.5, 0)), c, surf)

	## A box placed by a full transform (its centre at xf.origin), e.g. a tilted roof slab.
	func slab(size: Vector3, xf: Transform3D, c: Color, surf := -1) -> void:
		var m := BoxMesh.new()
		m.size = size
		add(m, xf, c, surf)

	## Gable-shaped prism, ridge along x (simple roofs of the smaller buildings).
	func roof(size: Vector3, pos: Vector3, c: Color, yaw := 0.0, surf := -1) -> void:
		var m := PrismMesh.new()
		m.size = Vector3(size.z, size.y, size.x)
		if surf < 0:
			surf = S.THATCH if (c.h > 0.08 and c.h < 0.16 and c.s > 0.3 and c.v > 0.65) else S.TILES
		add(m, Transform3D(Basis(Vector3.UP, yaw + PI / 2), pos + Vector3(0, size.y * 0.5, 0)), c, surf)

	func cyl(r: float, h: float, pos: Vector3, c: Color, top := -1.0, segs := 8, surf := -1) -> void:
		var m := CylinderMesh.new()
		m.top_radius = r if top < 0.0 else top
		m.bottom_radius = r
		m.height = h
		m.radial_segments = segs
		m.rings = 1
		add(m, Transform3D(Basis(), pos + Vector3(0, h * 0.5, 0)), c, surf)

	func ball(r: float, pos: Vector3, c: Color, squash := 1.0, segs := 7, surf := -1) -> void:
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = segs
		m.rings = maxi(3, segs / 2)
		add(m, Transform3D(Basis().scaled(Vector3(1, squash, 1)), pos), c, surf)

	## A camera-facing sprite (PixelArt.Card), centred at pos; the normal sets how it is lit.
	func card(pos: Vector3, size: Vector2, c: Color, kind: int, normal := Vector3.UP) -> void:
		c.a = PixelArt.code(kind)
		var n := normal.normalized()
		for corner in [Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)]:  # clockwise = front face
			verts.append(pos)
			normals.append(n)
			colors.append(c)
			uvs.append(corner)
			sizes.append(size)

	## A row of columns from a to b standing on y.
	func columns(a: Vector3, b: Vector3, n: int, h: float, c := MARBLE, r := 0.09) -> void:
		for i in n:
			cyl(r, h, a.lerp(b, i / float(maxi(1, n - 1))), c, -1.0, 8)

	## Squeeze the model onto a plot of this size round (0, 0): per axis, scale down only if it is wider than the
	## plot, then shift it inside. Normals follow the squeeze; cards keep their size (they face the camera).
	func fit(plot: Vector2) -> void:
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p in verts + (green.verts if green else PackedVector3Array()):
			lo = lo.min(Vector2(p.x, p.z))
			hi = hi.max(Vector2(p.x, p.z))
		var k := Vector2(minf(1.0, plot.x / (hi.x - lo.x)), minf(1.0, plot.y / (hi.y - lo.y)))
		var half := plot * 0.5
		var shift := Vector2.ZERO
		for ax in 2:
			if lo[ax] * k[ax] < -half[ax]:
				shift[ax] = -half[ax] - lo[ax] * k[ax]
			elif hi[ax] * k[ax] > half[ax]:
				shift[ax] = half[ax] - hi[ax] * k[ax]
		if k == Vector2.ONE and shift == Vector2.ZERO:
			return
		for b: Builder in [self, green] if green else [self]:
			for i in b.verts.size():
				var p := b.verts[i]
				b.verts[i] = Vector3(p.x * k.x + shift.x, p.y, p.z * k.y + shift.y)
				var n := b.normals[i]
				b.normals[i] = Vector3(n.x / k.x, n.y, n.z / k.y).normalized()
		spot = Vector3(spot.x * k.x + shift.x, spot.y, spot.z * k.y + shift.y)

	func commit() -> ArrayMesh:
		if verts.is_empty() and green:  # nothing but trees
			var trees := green.commit()
			trees.surface_set_material(0, Trees.material())
			return trees
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = sizes
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, Models.material())
		if green:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, green.commit().surface_get_arrays(0))
			mesh.surface_set_material(1, Trees.material())
		return mesh


# --- buildings ---------------------------------------------------------------

## A mirror image of a model: x flipped, and each triangle's winding reversed so its faces still face out.
static func _mirror(src: ArrayMesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var simpler := {}
	for k in src.get_surface_count():
		var arrays := src.surface_get_arrays(k)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in verts.size():
			verts[i].x = -verts[i].x
			normals[i].x = -normals[i].x
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		var lods := {}
		if arrays[Mesh.ARRAY_INDEX]:
			arrays[Mesh.ARRAY_INDEX] = _turn_over(arrays[Mesh.ARRAY_INDEX])
			lods = src.get_meta("lods", {}).get(k, {}).duplicate()
			for far in lods:
				lods[far] = _turn_over(lods[far])
		else:
			var sizes: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
			for what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[what] = _turn_over(arrays[what], sizes)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		mesh.surface_set_material(k, _mirrored_skin(src.surface_get_material(k)))
		simpler[k] = lods
	mesh.set_meta("lods", simpler)
	return mesh


## The second and third corner of every triangle, swapped. Not those of cards (the ones with a size): they turn to the
## camera by themselves, and turned over they would show it their unlit back.
static func _turn_over(a: Variant, sizes := PackedVector2Array()) -> Variant:
	for i in range(0, a.size(), 3):
		if sizes and sizes[i].x > 0.0:
			continue
		var tmp: Variant = a[i + 1]
		a[i + 1] = a[i + 2]
		a[i + 2] = tmp
	return a


## The skin of a sculpted model knows which way each spot faces: on its mirror image that is mirrored too.
static func _mirrored_skin(m: ShaderMaterial) -> ShaderMaterial:
	if m in [material(), Trees.material()]:
		return m
	if not _cache.has(m):
		_cache[m] = m.duplicate()
		_cache[m].set_shader_parameter("flip", -1.0)
	return _cache[m]


## Adds a sculpted model (assets/models, see tools/houses) to a mesh, as a surface of its own, with its simpler
## versions for far away.
static func _add_sculpted(mesh: ArrayMesh, sculpted: String, at: Vector3) -> void:
	var src: ArrayMesh = load("res://assets/models/%s.res" % sculpted)
	var arrays := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] += at
	arrays[Mesh.ARRAY_VERTEX] = verts
	var k := mesh.get_surface_count()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], src.get_meta("lods", {}))
	mesh.surface_set_material(k, src.surface_get_material(0))
	mesh.set_meta("lods", {k: src.get_meta("lods", {})})


## The model for a building type ("house" uses the tier). Returns {"mesh": ArrayMesh, "spot": Vector3}.
## mirrored: left and right swapped (buildings placed with F).
## plot: the footprint's size on the ground (World.plot_size). Models laid out for the old hex plots are squeezed
## to fit it: each axis only as much as it needs, then shifted inside.
static func building(model: String, tier := 1, variant := 0, mirrored := false, plot := Vector2.ZERO) -> Dictionary:
	if mirrored:
		var mk := "%s%d_%d_m%s" % [model, tier, variant, plot]
		if not _cache.has(mk):
			var m: Dictionary = building(model, tier, variant, false, plot)
			_cache[mk] = {"mesh": _mirror(m["mesh"]), "spot": m["spot"] * Vector3(-1, 1, 1)}
		return _cache[mk]
	var key := "%s%d_%d%s" % [model, tier, variant, plot]
	if not _cache.has(key):
		var b := Builder.new()
		match model:
			"house": _house(b, tier, variant)
			"warehouse": _warehouse(b)
			"harbour": _harbour(b)
			"storehouse": _storehouse(b)
			"temple": _temple(b)
			"agora": _agora(b)
			"bathhouse": _bathhouse(b)
			"gymnasium": _gymnasium(b)
			"shipwright": _shipwright(b)
			"fishery": _fisher(b)
			"murexhut": _murexhut(b)
			"barn": _grainfarm(b)
			"vinehut": _vinefarm(b)
			"olivehut": _olivefarm(b)
			"flaxhut": _flaxfarm(b)
			"sheepfold": _sheepfarm(b)
			"goathut": _goatfarm(b)
			"clayshed": _claypit(b)
			"lumberjack": _lumberjack(b)
			"kiln": _charcoal(b)
			"coppermine": _coppermine(b)
			"tinmine": _tinmine(b)
			"quarry": _marblequarry(b, MARBLE)
			"limequarry": _limequarry(b, Color("d9cfae"))
			"smelter": _furnace(b, Color("7a3a2a"))
			"foundry": _furnace(b, Color("5a4a3a"))
			"architects": _architects(b)
			"jadehouse": _jadehouse(b, tier)
			"shrine": _shrine(b)
			"paddyhut": _paddyfarm(b)
			"bamboohut": _bamboocamp(b)
			"incensehut": _herbgarden(b)
			"lacquerhut": _lacquergrove(b)
			"mulberryhut": _mulberryfarm(b)
			"saltpans": _saltworks(b)
			"jademine": _jademine(b)
			"weaver": _weaver(b)
			"potter": _potter(b)
			"mill": _mill(b)
			"bakery": _bakery(b)
			"barracks": _barracks(b)
			"armoury": _armoury(b)
			"bowyer": _bowyer(b)
			"watchtower": _watchtower(b)
			"stockade": _stockade(b)
			"porcelainkiln": _porcelainworks(b)
			"incensemaker": _incenseworks(b)
			"lacquerworks": _lacquerworks(b)
			"silkworms": _silkworms(b)
			"silkweaver": _silkweaver(b)
			"jadecarver": _jadecarver(b)
			"winepress": _winepress(b)
			"olivepress": _oilpress(b)
			"sailmaker": _sailloft(b)
			"tailor": _tailor(b)
			"dyeworks": _dyeworks(b)
			"parchmenter": _parchment(b)
			"stonemason": _masonyard(b, Color("d9cfae"))
			"sculptor": _studio(b)
			"toolsmith": _smithy(b)
			_: push_error("no model for %s" % model)
		var hut := model == "house" and tier == 1
		if plot != Vector2.ZERO and not hut:
			b.fit(plot - Vector2(0.1, 0.1))
		var mesh := b.commit()
		if hut:
			_add_sculpted(mesh, "house1_%d" % variant, HUT_AT[variant])
		_cache[key] = {"mesh": mesh, "spot": b.spot}
	return _cache[key]


## Tier 1 houses, four layouts (picked at random by position). The houses themselves are sculpted models (house1_0 to
## house1_3); what stands round them on the plot of 3.2 x 3.2 is built here, the front at +z:
## 0. the stone hut with the reed roof at the back left, its door to the east: there a paved yard with a small well, a
##    low wall and a fig tree round it, an open stable with the donkey below; a kitchen garden at the front.
## 1. the mud house under the flat thatch at the back, a wide paved place before it, a bench on the left, a little tree
##    on the right, bushes and an herb bed round the edges.
## 2. the big stone house with the higher third at the back, the rest a front yard inside a low stone wall, with a
##    wooden arch for its gate and a path up to the door.
## 3. the round-ended hut at the back left, its porch to the east, a henhouse in a fenced run before that, a hay rick
##    and a woodpile at the back, laundry drying at the front.
const REED := Color("a68a54")  # the straw and reed about them, the shade of their thatch
const HUT_AT: Array[Vector3] = [Vector3(-0.7, 0, -0.7), Vector3(-0.02, 0, -0.84), Vector3(-0.02, 0, -0.74), Vector3(-0.6, 0, -0.76)]
const WATER := Color("5aa0c8")
const WATER_DEEP := Color("3f7fa8")


## Tier 2, farmers & craftsmen with money: a villa built around what such a household wants. Over the four hexes:
## at the back the family house, two storeys with a roof terrace and outside stair; in the middle a courtyard garden
## behind a portico of columns, clipped box, flower beds and water at its heart (a tiered fountain, a long pool with a
## statue, or a lily pond); on one side a spring house (krene) whose lion head pours into a basin and a stone runnel
## to the garden; on the other a little citrus orchard with a bench in its shade; in front a pillared gate between
## cypresses and a vine pergola over the table where they eat outside.
static func _villa(b: Builder, v: int) -> void:
	var fx := -1.0 if v == 1 else 1.0
	var wall: Color = [WALL, CREAM, HONEY][v]
	var shut: Color = SHUTTERS[v]
	var paving := Color("ddd2bb")

	# the family house at the back, one of three: two storeys with a side terrace, a single storey whose whole flat
	# roof is a terrace to sit out on, or a long low villa with a side wing and no upper floor
	match v:
		0:
			_walls(b, Vector3(1.6, 0.78, 0.95), Vector3(0, 0, -1.55), wall)
			b.box(Vector3(1.7, 0.06, 1.05), Vector3(0, 0.78, -1.55), ROOF, 0.0, S.TILES)
			var ux := -0.38 * fx
			_walls(b, Vector3(0.85, 0.62, 0.8), Vector3(ux, 0.84, -1.6), wall)
			_gable(b, Vector3(0.85, 0.34, 0.8), Vector3(ux, 1.46, -1.6), ROOF, 0.13)
			_window(b, Vector3(ux, 1.08, -1.2), 0.0, 0.2, 0.24, shut, true)
			for x in [0.32, 0.6]:  # the side terrace: parapet posts, a rail and a pot
				b.box(Vector3(0.05, 0.22, 0.05), Vector3(x * fx, 0.84, -1.12), wall, 0.0, S.PLAIN)
			b.box(Vector3(0.62, 0.04, 0.05), Vector3(0.48 * fx, 1.04, -1.12), wall.darkened(0.06), 0.0, S.PLAIN)
			_pot(b, Vector3(0.6 * fx, 0.84, -1.5), FLOWERS[(v + 1) % 4])
			_villa_stair(b, fx, wall)
		1:  # the roof terrace: a parapet all round, a vine-shaded corner, stools, pots, washing on a line
			_walls(b, Vector3(1.7, 0.8, 1.0), Vector3(0, 0, -1.55), wall)
			b.box(Vector3(1.74, 0.05, 1.04), Vector3(0, 0.8, -1.55), Color("d8cdb6"), 0.0, S.PLAIN)  # the beaten roof floor
			for side in [[Vector3(1.74, 0.16, 0.05), Vector3(0, 0.85, -1.05)], [Vector3(1.74, 0.16, 0.05), Vector3(0, 0.85, -2.05)],
					[Vector3(0.05, 0.16, 1.04), Vector3(0.85, 0.85, -1.55)], [Vector3(0.05, 0.16, 1.04), Vector3(-0.85, 0.85, -1.55)]]:
				b.box(side[0], side[1], wall, 0.0, S.PLASTER)
			b.box(Vector3(1.8, 0.03, 0.09), Vector3(0, 1.01, -1.05), wall.darkened(0.06), 0.0, S.PLAIN)  # the parapet's coping
			_pergola(b, Vector3(-0.45 * fx, 0.85, -1.65), Vector2(0.65, 0.6), true)
			for p in [Vector3(-0.3 * fx, 0.85, -1.4), Vector3(-0.6 * fx, 0.85, -1.4)]:
				b.cyl(0.06, 0.14, p, WOOD, -1.0, 7, S.PLAIN)  # stools under the vine
			b.box(Vector3(0.22, 0.2, 0.2), Vector3(-0.45 * fx, 0.85, -1.65), WOOD, 0.0, S.PLAIN)
			_pot(b, Vector3(0.7 * fx, 0.85, -1.2), FLOWERS[(v + 1) % 4])
			_pot(b, Vector3(0.7 * fx, 0.85, -1.9), FLOWERS[(v + 2) % 4])
			_laundry(b, Vector3(0.1 * fx, 0.85, -1.9), Vector3(0.6 * fx, 0.85, -1.9))
			_villa_stair(b, fx, wall)
		2:  # the long villa: a deep gabled main wing across the back and a lower wing at one side, no upper floor
			_walls(b, Vector3(1.75, 0.84, 1.05), Vector3(0.05 * fx, 0, -1.55), wall)
			_gable(b, Vector3(1.75, 0.4, 1.05), Vector3(0.05 * fx, 0.84, -1.55), ROOF, 0.14)
			var wx := -1.08 * fx
			_walls(b, Vector3(0.55, 0.66, 0.75), Vector3(wx, 0, -0.95), wall.darkened(0.03))
			_gable(b, Vector3(0.55, 0.28, 0.75), Vector3(wx, 0.66, -0.95), ROOF, 0.1)
			_window(b, Vector3(wx, 0.3, -0.575), 0.0, 0.18, 0.22, shut, true)
			b.box(Vector3(0.12, 0.5, 0.12), Vector3(0.62 * fx, 0.84, -1.7), HONEY, 0.0, S.STONE)  # a tall chimney
			_climber(b, Vector3(0.75 * fx, 0, -1.02), 0.8)
	_door(b, Vector3(-0.1 * fx, 0, -1.075 if v != 1 else -1.05), 0.0, shut)
	_window(b, Vector3(-0.55 * fx, 0.34, -1.075 if v != 1 else -1.05), 0.0, 0.2, 0.24, shut, false)
	_window(b, Vector3(0.45 * fx, 0.34, -1.075 if v != 1 else -1.05), 0.0, 0.2, 0.24, shut, true)
	if v != 2:
		_climber(b, Vector3(-0.78 * fx, 0, -1.07), 0.7)

	# the portico: a row of columns carrying a tiled lean-to along the front of the house
	for i in 5:
		var x := -0.72 + i * 0.36
		b.cyl(0.042, 0.6, Vector3(x, 0, -0.78), MARBLE, 0.036, 8, S.PLAIN)
		b.box(Vector3(0.1, 0.04, 0.1), Vector3(x, 0.6, -0.78), MARBLE, 0.0, S.PLAIN)
	b.box(Vector3(1.6, 0.06, 0.08), Vector3(0, 0.64, -0.78), wall, 0.0, S.PLAIN)
	b.slab(Vector3(1.66, 0.04, 0.4), Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 0.73, -0.92)), ROOF, S.TILES)

	# the garden, its own kind for each villa: a formal parterre, a kitchen garden, or a wild grove
	match v:
		0:
			_parterre(b, v, fx, paving)
		1:
			_kepos(b, fx)
		2:
			_grove(b, fx)

	# the front: a paved walk, a pillared gate between cypresses, a table under the vine pergola
	b.box(Vector3(0.34, 0.025, 1.1), Vector3(0, 0, 1.4), paving, 0.0, S.PLAIN)
	for sx in [-1, 1]:
		b.box(Vector3(0.14, 0.56, 0.14), Vector3(sx * 0.26, 0, 1.95), wall, 0.0, S.PLASTER)
		b.box(Vector3(0.18, 0.05, 0.18), Vector3(sx * 0.26, 0.56, 1.95), MARBLE, 0.0, S.PLAIN)
		_cypress(b, Vector3(sx * 0.72, 0, 1.4), 0.8)
		_low_wall(b, Vector3(sx * 0.34, 0, 1.95), Vector3(sx * 0.78, 0, 1.55))
		_pot(b, Vector3(sx * 0.18, 0, 1.75), FLOWERS[(v + 2) % 4])
	b.box(Vector3(0.66, 0.06, 0.16), Vector3(0, 0.6, 1.95), wall.darkened(0.04), 0.0, S.PLAIN)  # the lintel
	match v:
		0:  # a table under the vine pergola, and amphorae
			_pergola(b, Vector3(-0.48 * fx, 0, 1.05), Vector2(0.62, 0.55), true)
			b.box(Vector3(0.36, 0.3, 0.26), Vector3(-0.48 * fx, 0, 1.05), WOOD, 0.0, S.PLAIN)  # the table, a jug and a bowl on it
			_amphora(b, Vector3(-0.55 * fx, 0.3, 1.02), 0.45)
			b.cyl(0.05, 0.03, Vector3(-0.38 * fx, 0.3, 1.1), Color("c87a46"), 0.07, 8, S.PLAIN)
			for z in [0.85, 1.25]:
				b.box(Vector3(0.12, 0.18, 0.12), Vector3(-0.48 * fx, 0, z), WOOD_DARK, 0.0, S.PLAIN)
			_amphora(b, Vector3(0.55 * fx, 0, 1.2), 0.85)
			_amphora(b, Vector3(0.7 * fx, 0, 1.05), 0.7)
		1:  # the day's pickings in baskets, a hoe against the wall, a bench by the gate
			for p in [Vector3(-0.5 * fx, 0, 1.0), Vector3(-0.72 * fx, 0, 1.2)]:
				_basket(b, p)
			for k in 4:
				b.ball(0.035, Vector3(-0.5 * fx + cos(k * 1.6) * 0.05, 0.12, 1.0 + sin(k * 1.6) * 0.05), [Color("c43a2a"), Color("8fb05a"), Color("e0a030"), Color("6a2a5a")][k], 1.0, 5, S.PLAIN)
			_tool(b, Vector3(-0.85 * fx, 0, 1.45), 0.25 * fx, Color("8d8a82"))
			b.box(Vector3(0.12, 0.13, 0.45), Vector3(0.62 * fx, 0, 1.2), WOOD, 0.0, S.PLAIN)
			b.box(Vector3(0.16, 0.03, 0.5), Vector3(0.62 * fx, 0.13, 1.2), WOOD_DARK, 0.0, S.PLAIN)
		2:  # a whitewashed dovecote with doves on its roof, and a herm by the walk
			var dc := Vector3(-0.4 * fx, 0, 0.95)
			b.box(Vector3(0.3, 0.62, 0.3), dc, WALL, 0.0, S.PLASTER)
			b.cyl(0.25, 0.2, dc + Vector3(0, 0.62, 0), ROOF, 0.0, 4, S.PLAIN)
			for y in [0.3, 0.45]:
				for x in [-0.07, 0.07]:
					b.box(Vector3(0.045, 0.045, 0.01), dc + Vector3(x, y, 0.151), INTERIOR, 0.0, S.PLAIN)
			b.box(Vector3(0.34, 0.02, 0.06), dc + Vector3(0, 0.27, 0.17), WOOD, 0.0, S.PLAIN)  # the landing ledge
			for p in [Vector3(-0.05, 0.84, 0.02), Vector3(0.08, 0.7, 0.1), Vector3(0.1, 0.29, 0.18)]:
				b.ball(0.028, dc + p, Color("f4f2ec"), 1.2, 5, S.PLAIN)
			b.box(Vector3(0.09, 0.4, 0.09), Vector3(0.35 * fx, 0, 1.5), MARBLE, 0.0, S.PLAIN)  # a herm: a pillar with a head
			b.ball(0.055, Vector3(0.35 * fx, 0.45, 1.5), MARBLE, 1.1, 7, S.PLAIN)
			_bush(b, Vector3(0.62 * fx, 0, 1.15), 0.55, Color("5f8a44"))
	_tufts(b, [Vector3(-0.2, 0, 2.3), Vector3(0.25, 0, 2.25), Vector3(-1.5, 0, -0.6), Vector3(1.55, 0, 0.6), Vector3(0.1, 0, -2.3)])
	b.spot = Vector3(0, 0, -0.58)  # pacing under the portico


## The formal garden: a paved cross with clipped box and flower beds round a tiered fountain, a spring house with
## a lion-head spout on one side and a citrus row with a marble bench on the other.
static func _parterre(b: Builder, v: int, fx: float, paving: Color) -> void:
	# a paved cross, box at the corners, flower beds
	b.box(Vector3(1.9, 0.025, 0.34), Vector3(0, 0, -0.05), paving, 0.0, S.PLAIN)
	b.box(Vector3(0.34, 0.025, 1.9), Vector3(0, 0, 0.15), paving, 0.0, S.PLAIN)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var bed := Vector3(sx * 0.55, 0, 0.12 + sz * 0.42)
			b.box(Vector3(0.62, 0.06, 0.42), bed, Color("7a5a3e"), 0.0, S.PLAIN)  # dark garden earth with a stone edge
			b.ball(0.13, bed + Vector3(sx * 0.18, 0.05, sz * 0.1), LEAF_DARK, 0.85, 7, S.PLAIN)  # clipped box
			for k in 3:
				b.card(bed + Vector3(-0.18 + k * 0.16, 0.1, -sz * 0.08), Vector2(0.16, 0.12), FLOWERS[(k + v + (1 if sx > 0 else 0)) % 4], C.BLOOM, Vector3(0, 1, 0.3))
	# a tiered fountain at the crossing, clipped cones of box at its corners
	b.cyl(0.3, 0.16, Vector3(0, 0, 0.0), MARBLE, -1.0, 12, S.PLAIN)
	b.cyl(0.26, 0.02, Vector3(0, 0.15, 0.0), WATER, -1.0, 12, S.PLAIN)
	b.cyl(0.05, 0.34, Vector3(0, 0, 0.0), MARBLE, 0.04, 8, S.PLAIN)
	b.cyl(0.13, 0.05, Vector3(0, 0.34, 0.0), MARBLE, 0.15, 10, S.PLAIN)
	b.cyl(0.11, 0.015, Vector3(0, 0.385, 0.0), WATER, -1.0, 10, S.PLAIN)
	b.cyl(0.015, 0.12, Vector3(0, 0.39, 0.0), Color("bfe0f0"), 0.004, 5, S.PLAIN)  # the jet
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.cyl(0.07, 0.26, Vector3(sx * 0.27, 0, 0.05 + sz * 0.27), LEAF_DARK, 0.0, 8, S.PLAIN)

	# the spring house on one side: a stone front with a lion-head spout over a basin, a runnel to the garden
	var kx := -1.32 * fx
	b.box(Vector3(0.14, 0.6, 0.62), Vector3(kx - 0.12 * fx, 0, 0.05), HONEY, 0.0, S.STONE)
	b.box(Vector3(0.2, 0.05, 0.7), Vector3(kx - 0.1 * fx, 0.6, 0.05), MARBLE, 0.0, S.PLAIN)  # the cornice
	var ped := PrismMesh.new()  # a small pediment over the spring
	ped.size = Vector3(0.66, 0.16, 0.12)
	b.add(ped, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(kx - 0.1 * fx, 0.73, 0.05)), MARBLE, S.PLAIN)
	b.box(Vector3(0.08, 0.08, 0.08), Vector3(kx - 0.03 * fx, 0.36, 0.05), Color("c9a24a"), 0.0, S.PLAIN)  # the bronze lion head
	b.box(Vector3(0.025, 0.2, 0.025), Vector3(kx + 0.04 * fx, 0.16, 0.05), Color("bfe0f0"), 0.0, S.PLAIN)  # the stream
	b.box(Vector3(0.3, 0.16, 0.44), Vector3(kx + 0.12 * fx, 0, 0.05), MARBLE, 0.0, S.PLAIN)
	b.box(Vector3(0.24, 0.02, 0.38), Vector3(kx + 0.12 * fx, 0.15, 0.05), WATER, 0.0, S.PLAIN)
	b.box(Vector3(0.6, 0.04, 0.1), Vector3(kx + 0.55 * fx, 0, 0.1), Color("bdb39c"), 0.0, S.PLAIN)  # the runnel
	b.box(Vector3(0.6, 0.015, 0.05), Vector3(kx + 0.55 * fx, 0.035, 0.1), WATER, 0.0, S.PLAIN)
	_bush(b, Vector3(kx + 0.05 * fx, 0, 0.55), 0.6, Color("7aa04e"))
	b.card(Vector3(kx + 0.25 * fx, 0.1, -0.25), Vector2(0.2, 0.16), Color("8fb06a"), C.TUFT, Vector3.UP)  # ferns by the water

	# the citrus orchard on the other side, and a bench in the shade
	var ox := 1.3 * fx
	for p in [Vector3(ox, 0, -0.35), Vector3(ox - 0.15 * fx, 0, 0.4), Vector3(ox + 0.2 * fx, 0, 0.05)]:
		_tree(b, p, 0.48, Color("5e8c3e"), C.LEAF, 5)
		for k in 3:
			b.ball(0.035, p + Vector3(cos(k * 2.1) * 0.15, 0.55 + k * 0.04, sin(k * 2.1) * 0.15), Color("f0b43a") if v != 2 else Color("f2d24a"), 1.0, 5, S.PLAIN)
	b.box(Vector3(0.12, 0.14, 0.5), Vector3(ox - 0.45 * fx, 0, 0.1), MARBLE, 0.0, S.PLAIN)  # a marble bench
	b.box(Vector3(0.16, 0.035, 0.56), Vector3(ox - 0.45 * fx, 0.14, 0.1), MARBLE, 0.0, S.PLAIN)


## The kitchen garden (kepos): a long pool and statue between myrtle hedges on a gravel walk; vegetable beds
## (cabbages, onions, beans on canes) and a marble wellhead with its bucket and a fig on one side; herb beds,
## straw beehives and pomegranate trees on the other.
static func _kepos(b: Builder, fx: float) -> void:
	b.box(Vector3(0.6, 0.02, 1.15), Vector3(0, 0, 0.1), Color("cfc3a6"), 0.0, S.PLAIN)  # the gravel walk
	b.box(Vector3(0.3, 0.1, 0.86), Vector3(0, 0, 0.14), MARBLE, 0.0, S.PLAIN)
	b.box(Vector3(0.22, 0.02, 0.78), Vector3(0, 0.09, 0.14), WATER, 0.0, S.PLAIN)
	b.box(Vector3(0.16, 0.14, 0.16), Vector3(0, 0, -0.42), MARBLE, 0.0, S.PLAIN)  # the statue at the head
	b.cyl(0.045, 0.24, Vector3(0, 0.14, -0.42), MARBLE, 0.035, 8, S.PLAIN)
	b.ball(0.045, Vector3(0, 0.42, -0.42), MARBLE, 1.0, 6, S.PLAIN)
	for sx in [-1, 1]:  # clipped myrtle hedges along the walk
		b.box(Vector3(0.08, 0.13, 0.9), Vector3(sx * 0.33, 0, 0.14), LEAF_DARK, 0.0, S.PLAIN)
		for k in 4:
			b.ball(0.05, Vector3(sx * 0.33, 0.13, -0.2 + k * 0.23), LEAF_DARK.lightened(0.06), 0.7, 6, S.PLAIN)

	var vx := -0.78 * fx  # vegetables in three long beds
	for r in 3:
		var z := -0.4 + r * 0.38
		b.box(Vector3(0.58, 0.05, 0.22), Vector3(vx, 0, z), Color("6e4e34"), 0.0, S.PLAIN)
		for k in 4:
			var p := Vector3(vx - 0.21 + k * 0.14, 0.05, z)
			match r:
				0:  # cabbages
					b.ball(0.055, p, Color("8fb05a"), 0.75, 7, S.PLAIN)
				1:  # onions
					b.card(p + Vector3(0, 0.04, 0), Vector2(0.08, 0.15), Color("7a9a3a"), C.TUFT, Vector3.UP)
				2:  # beans climbing canes
					b.cyl(0.008, 0.34, p, WOOD, -1.0, 4, S.PLAIN)
					b.ball(0.045, p + Vector3(0, 0.22, 0), LEAF, 1.6, 6, S.PLAIN)
	var kx := -1.38 * fx  # the wellhead: a marble ring, a frame with its bucket on a rope
	b.cyl(0.14, 0.2, Vector3(kx, 0, 0.3), MARBLE, -1.0, 12, S.PLAIN)
	b.cyl(0.1, 0.01, Vector3(kx, 0.2, 0.3), WATER_DEEP, -1.0, 10, S.PLAIN)
	for z in [0.14, 0.46]:
		b.box(Vector3(0.04, 0.46, 0.04), Vector3(kx, 0, z), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(0.05, 0.04, 0.38), Vector3(kx, 0.46, 0.3), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.008, 0.16, 0.008), Vector3(kx, 0.3, 0.3), Color("c8b88e"), 0.0, S.PLAIN)
	b.cyl(0.04, 0.06, Vector3(kx, 0.25, 0.3), WOOD, 0.045, 7, S.PLAIN)
	_tree(b, Vector3(kx, 0, -0.45), 0.5, Color("4f7a34"), C.LEAF, 5)  # a fig behind it, broad and dark

	var hx := 0.72 * fx  # herb beds: lavender, thyme, sage and rosemary
	var herbs := [Color("9a84c8"), Color("a8b060"), Color("a8b89a"), Color("6a8a5a")]
	for k in 4:
		var p := Vector3(hx + (k % 2 - 0.5) * 0.3, 0, -0.32 + (k / 2) * 0.32)
		b.box(Vector3(0.26, 0.06, 0.26), p, Color("6e4e34"), 0.0, S.PLAIN)
		for n in 3:
			b.card(p + Vector3(-0.07 + n * 0.07, 0.1, (n % 2) * 0.05 - 0.02), Vector2(0.12, 0.12), herbs[k], C.BLOOM if k == 0 else C.TUFT, Vector3(0, 1, 0.3))
	var bx := 1.38 * fx  # straw beehives on a plank stand
	b.box(Vector3(0.18, 0.08, 0.62), Vector3(bx, 0, 0.42), WOOD_DARK, 0.0, S.PLAIN)
	for k in 3:
		var p := Vector3(bx, 0.08, 0.22 + k * 0.2)
		b.ball(0.075, p + Vector3(0, 0.06, 0), Color("c9a24a"), 1.25, 8, S.PLAIN)
		for y in [0.04, 0.1]:
			b.cyl(0.07, 0.012, p + Vector3(0, y, 0), Color("9a7a32"), -1.0, 8, S.PLAIN)
		b.box(Vector3(0.03, 0.025, 0.01), p + Vector3(-0.07 * fx, 0.015, 0), INTERIOR, 0.0, S.PLAIN)
	for p in [Vector3(1.0 * fx, 0, -0.62), Vector3(1.45 * fx, 0, -0.3)]:  # pomegranates, fruit red against the leaves
		_tree(b, p, 0.42, Color("5e8c3e"), C.LEAF, 4)
		for k in 3:
			b.ball(0.035, p + Vector3(cos(k * 2.1) * 0.14, 0.5 + k * 0.04, sin(k * 2.1) * 0.14), Color("c4322a"), 1.0, 5, S.PLAIN)


## The grove garden: a winding stepping-stone path, an irregular lily pond fed by a spring from a rock grotto,
## a great plane tree shading a curved marble bench, laurels round a small altar, and wildflowers in the grass.
static func _grove(b: Builder, fx: float) -> void:
	for k in 9:  # the path, stone by stone, from the gate round the pond to the portico
		var t := k / 8.0
		var p := Vector3(lerpf(0.05, -0.42, t) * fx + sin(t * 3.0) * 0.2 * fx, 0, lerpf(0.75, -0.55, t))
		b.cyl(0.075 + _r(k, 3) * 0.02, 0.025, p, Color("cdc4ae").darkened(_r(k, 4) * 0.08), -1.0, 7, S.PLAIN)
	var pond := [[Vector3(0.18 * fx, 0, 0.05), 0.3], [Vector3(0.45 * fx, 0, -0.12), 0.2], [Vector3(0.0, 0, 0.3), 0.18]]
	for d in pond:  # the bank first, then the water over it
		b.cyl(d[1] + 0.06, 0.04, d[0], Color("8a9a5a"), -1.0, 12, S.PLAIN)
	for d in pond:
		b.cyl(d[1], 0.02, d[0] + Vector3(0, 0.03, 0), WATER_DEEP, -1.0, 12, S.PLAIN)
	for k in 10:  # rocks round the edge
		var d: Array = pond[k % 3]
		var a := k * 2.3
		var p: Vector3 = d[0] + Vector3(cos(a) * (d[1] + 0.03), 0, sin(a) * (d[1] + 0.03))
		b.ball(0.035 + _r(k, 5) * 0.025, p + Vector3(0, 0.02, 0), STONE.lightened(_r(k, 6) * 0.15), 0.7, 6, S.PLAIN)
	for k in 5:  # lily pads and their flowers
		var p := Vector3((0.1 + _r(k, 8) * 0.3) * fx, 0.055, -0.05 + _r(k, 9) * 0.3)
		b.cyl(0.04, 0.008, p, LEAF, -1.0, 7, S.PLAIN)
		if k % 2 == 0:
			b.ball(0.018, p + Vector3(0, 0.015, 0), Color("f2b8c8"), 1.0, 5, S.PLAIN)

	var kx := -1.28 * fx  # the grotto: piled rocks, a dark niche, the spring running down to the pond
	for k in 5:
		_rock(b, Transform3D(), Vector3(kx + (_r(k, 11) - 0.5) * 0.35, 0.05 + (k % 3) * 0.12, -0.25 + _r(k, 12) * 0.4), Vector3(0.3, 0.26, 0.28), HONEY.darkened(0.1 + _r(k, 13) * 0.1), k)
	b.box(Vector3(0.05, 0.18, 0.14), Vector3(kx + 0.17 * fx, 0.08, -0.05), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(0.02, 0.12, 0.03), Vector3(kx + 0.2 * fx, 0.02, -0.05), Color("bfe0f0"), 0.0, S.PLAIN)
	b.box(Vector3(0.95, 0.025, 0.07), Vector3(kx + 0.68 * fx, 0, -0.05), WATER, 0.0, S.PLAIN)  # the rill
	for p in [Vector3(kx + 0.3 * fx, 0.05, 0.22), Vector3(kx + 0.25 * fx, 0.05, -0.32), Vector3(kx - 0.05 * fx, 0.3, 0.1)]:
		b.card(p, Vector2(0.2, 0.16), Color("7fa45a"), C.TUFT, Vector3.UP)  # ferns and moss in the wet
	b.box(Vector3(0.16, 0.18, 0.16), Vector3(kx + 0.35 * fx, 0, 0.5), HONEY, 0.0, S.STONE)  # a small altar, a flame on it
	b.ball(0.03, Vector3(kx + 0.35 * fx, 0.21, 0.5), Color("f0a03a"), 1.4, 5, S.PLAIN)
	for p in [Vector3(kx + 0.05 * fx, 0, 0.6), Vector3(kx + 0.62 * fx, 0, 0.62)]:
		_bush(b, p, 0.6, Color("4f7a3a"))  # laurels

	var ox := 1.22 * fx  # the plane tree, and a curved marble bench in its shade
	_tree(b, Vector3(ox, 0, -0.2), 0.78, Color("6a9440"), C.LEAF, 7)
	for k in 5:
		var a := -0.9 + k * 0.45
		var p := Vector3(ox - 0.05 * fx, 0, -0.2) + Vector3(-cos(a) * 0.45 * fx, 0, sin(a) * 0.45)
		b.box(Vector3(0.16, 0.12, 0.2), p, MARBLE, a * fx, S.PLAIN)
	for k in 26:  # wildflowers through the grass
		var p := Vector3((_r(k, 21) * 3.0 - 1.5), 0.06, -0.65 + _r(k, 22) * 1.35)
		if p.distance_to(Vector3(0.18 * fx, 0.06, 0.05)) > 0.42:
			b.card(p, Vector2(0.1, 0.09), FLOWERS[k % 4], C.BLOOM, Vector3(0, 1, 0.3))


## The outside stair up the villa's side wall to its terrace.
static func _villa_stair(b: Builder, fx: float, wall: Color) -> void:
	for i in 5:
		b.box(Vector3(0.2, 0.16 * (i + 1), 0.14), Vector3(0.95 * fx, 0, -1.2 - i * 0.14), wall.darkened(0.05), 0.0, S.PLASTER)


static func _hut(b: Builder, v: int) -> void:
	match v:
		0:
			var y := Vector3(0.07, 0, 0.85)  # the stable: open toward the path, a wattle back, a reed roof sloping away
			for z in [-0.5, 0.0, 0.5]:
				b.box(Vector3(0.06, 0.72, 0.06), y + Vector3(0.45, 0, z), BARK)
				b.box(Vector3(0.06, 0.5, 0.06), y + Vector3(1.4, 0, z), BARK)
			_wattle(b, y + Vector3(1.4, 0, -0.5), y + Vector3(1.4, 0, 0.5))
			b.slab(Vector3(1.1, 0.05, 1.2), Transform3D(Basis(Vector3.BACK, -0.23), y + Vector3(0.92, 0.64, 0)), REED, S.THATCH)
			b.box(Vector3(0.18, 0.16, 0.6), y + Vector3(1.22, 0, 0.1), WOOD)  # the manger, hay in it and heaped
			b.ball(0.12, y + Vector3(1.22, 0.18, 0.1), REED.lightened(0.1), 0.5, 6, S.PLAIN)
			b.ball(0.2, y + Vector3(1.15, 0, -0.32), REED.lightened(0.05), 0.7, 6, S.PLAIN)
			_beast(b, y + Vector3(0.9, 0, 0.2), PI, Color("8a7a6a"), Color("6a5a4a"))  # the donkey
			_low_wall(b, Vector3(0.3, 0, -1.45), Vector3(1.45, 0, -1.45))  # the low wall round the yard
			_low_wall(b, Vector3(1.45, 0, -1.45), Vector3(1.45, 0, 0.1))
			_flags(b, Vector3(0.82, 0, -0.65), Vector2(1.0, 1.3), 1)
			_flags(b, Vector3(0.27, 0, 0.75), Vector2(0.42, 1.5), 4)
			_well(b, Vector3(0.98, 0, -0.6))
			_garden_rows(b, Vector3(-0.9, 0, 0.85), 3)
			_tree(b, Vector3(1.15, 0, -1.15), 0.6, LEAF, C.LEAF, 6)
			_firewood(b, Vector3(0.8, 0, -1.32))
			_amphora(b, Vector3(0.36, 0, -1.2), 0.8)
			_amphora(b, Vector3(0.52, 0, -1.28), 0.65)
			_basket(b, Vector3(-0.3, 0, 1.3))
			_bush(b, Vector3(-1.4, 0, 0.3), 0.8, LEAF_DARK)
			_tufts(b, [Vector3(-1.4, 0, 1.45), Vector3(-0.15, 0, 1.48), Vector3(-0.35, 0, 0.35), Vector3(-1.45, 0, 0.85)])
			b.spot = Vector3(0.8, 0, -0.26)  # half a step clear to both sides, for whoever sweeps there
		1:
			_flags(b, Vector3(0.02, 0, 0.34), Vector2(1.7, 1.0), 2)  # the paved place
			b.box(Vector3(0.7, 0.18, 0.2), Vector3(-1.2, 0, 0.35), HONEY, PI / 2 + 0.3, S.PLAIN)  # a stone bench on the left
			_pot(b, Vector3(-0.42, 0, -0.1), FLOWERS[1])
			_pot(b, Vector3(0.66, 0, -0.08), FLOWERS[3])
			_tree(b, Vector3(1.2, 0, 0.45), 0.6, LEAF, C.LEAF, 6)  # the little tree, stones round it
			b.cyl(0.18, 0.05, Vector3(1.2, 0, 0.45), RUBBLE, 0.18, 8, S.PLAIN)
			for p in [Vector3(-1.4, 0, -0.05), Vector3(-1.3, 0, 0.95), Vector3(1.42, 0, 1.0), Vector3(-0.6, 0, 1.3), Vector3(0.72, 0, 1.32), Vector3(1.42, 0, -0.2), Vector3(1.4, 0, -1.35)]:
				_bush(b, p, 0.8, LEAF_DARK if int(p.x * 10) % 2 else LEAF)
			_garden_rows(b, Vector3(0.04, 0, 1.2), 2)  # an herb bed at the front
			_amphora(b, Vector3(-1.05, 0, 1.35), 0.75)
			_tufts(b, [Vector3(1.0, 0, 1.45), Vector3(-1.45, 0, -1.4), Vector3(-1.45, 0, 1.45)])
			b.spot = Vector3(0.2, 0, 0.35)
		2:
			var gate := -0.22  # the gate, in line with the door
			var ring := [Vector3(-1.05, 0, -0.55), Vector3(-1.5, 0, -0.3), Vector3(-1.5, 0, 1.05), Vector3(-1.1, 0, 1.5), Vector3(gate - 0.25, 0, 1.5)]
			for i in ring.size() - 1:  # the yard wall
				_low_wall(b, ring[i], ring[i + 1])
			ring = [Vector3(1.0, 0, -0.45), Vector3(1.5, 0, -0.2), Vector3(1.5, 0, 1.05), Vector3(1.1, 0, 1.5), Vector3(gate + 0.25, 0, 1.5)]
			for i in ring.size() - 1:
				_low_wall(b, ring[i], ring[i + 1])
			for x in [-0.25, 0.25]:  # the wooden arch over the gate
				b.box(Vector3(0.08, 0.62, 0.08), Vector3(gate + x, 0, 1.5), WOOD_DARK)
			for i in 7:
				var a := PI * i / 6.0
				b.slab(Vector3(0.1, 0.06, 0.08), Transform3D(Basis(Vector3.BACK, a - PI / 2), Vector3(gate + cos(a) * 0.25, 0.62 + sin(a) * 0.2, 1.5)), WOOD_DARK, S.PLAIN)
			b.box(Vector3(0.6, 0.05, 0.1), Vector3(gate, 0.6, 1.5), WOOD)
			_flags(b, Vector3(gate, 0, 0.72), Vector2(0.45, 1.5), 3)  # the path from the gate to the door
			_tree(b, Vector3(-1.1, 0, 0.55), 0.65, LEAF, C.LEAF, 7)
			_amphora(b, Vector3(-1.0, 0, -0.1), 0.8)
			_amphora(b, Vector3(-0.83, 0, -0.04), 0.65)
			_garden_rows(b, Vector3(0.88, 0, 0.8), 3)
			_pot(b, Vector3(0.15, 0, -0.08), FLOWERS[0])
			_pot(b, Vector3(0.12, 0, 1.25), FLOWERS[3])
			for p in [Vector3(-0.65, 0, 1.2), Vector3(0.45, 0, 1.3), Vector3(-1.3, 0, 1.0), Vector3(1.3, 0, 0.1)]:
				_bush(b, p, 0.7, LEAF if p.x > 0 else LEAF_DARK)
			b.spot = Vector3(-0.15, 0, 0.36)
		3:
			var first := b.verts.size()
			_hen_run(b)
			for i in range(first, b.verts.size()):
				b.verts[i] += Vector3(-0.1, 0, 0.78)
			b.ball(0.32, Vector3(1.15, 0, -1.15), REED, 1.1, 8, S.THATCH)  # a hay rick and a woodpile at the back
			b.cyl(0.03, 0.2, Vector3(1.15, 0.62, -1.15), WOOD_DARK, 0.02, 5, S.PLAIN)
			_firewood(b, Vector3(0.62, 0, -1.4))
			_tree(b, Vector3(1.12, 0, -0.35), 0.55, LEAF_DARK, C.LEAF, 5)
			_flags(b, Vector3(0.72, 0, -0.7), Vector2(0.5, 0.75), 5)  # the step out of the porch
			_laundry(b, Vector3(-1.35, 0, 0.75), Vector3(-0.25, 0, 1.25))
			_amphora(b, Vector3(0.4, 0, -0.2), 0.75)
			_basket(b, Vector3(-0.3, 0, 0.62))
			_bush(b, Vector3(-1.42, 0, 0.2), 0.8, LEAF_DARK)
			_tufts(b, [Vector3(0.0, 0, 1.45), Vector3(-1.4, 0, 1.4), Vector3(0.75, 0, -0.15), Vector3(-0.75, 0, 1.35)])
			b.spot = Vector3(-0.35, 0, 0.35)


## A kitchen garden: dug earth with rows of greens, centred at p.
static func _garden_rows(b: Builder, p: Vector3, rows: int) -> void:
	b.slab(Vector3(0.8, 0.03, rows * 0.24), Transform3D(Basis(), p + Vector3(0, 0.015, 0)), Color("7a5a3e"), S.PLAIN)
	for r in rows:
		for i in 4:
			b.card(p + Vector3(-0.3 + i * 0.2, 0.1, (r - (rows - 1) * 0.5) * 0.24), Vector2(0.2, 0.18), LEAF.lightened(0.05 * ((r + i) % 2)), C.BUSH, Vector3(0, 1, 0.3))


## Flagstones laid on the ground: a paved patch centred at p, size.x by size.y, uneven stones in warm greys.
static func _flags(b: Builder, p: Vector3, size: Vector2, s: int) -> void:
	var nx := maxi(2, int(size.x / 0.24))
	var nz := maxi(2, int(size.y / 0.24))
	for i in nx:
		for k in nz:
			var at := p + Vector3((i + 0.5) / nx * size.x - size.x * 0.5 + (_r(i * 7 + k, s + 150) - 0.5) * 0.04, 0.012, (k + 0.5) / nz * size.y - size.y * 0.5 + (_r(i * 7 + k, s + 151) - 0.5) * 0.04)
			var tone: Color = [Color("cfc4ae"), Color("bfb39b"), Color("d8cdb6"), Color("b5a990")][(i * 3 + k * 5 + s) % 4]
			b.slab(Vector3(size.x / nx - 0.03, 0.025, size.y / nz - 0.03), Transform3D(Basis(Vector3.UP, (_r(i + k * 5, s + 152) - 0.5) * 0.15), at), tone, S.PLAIN)


## A small well: a low curb of fitted stones round dark water, a slim wooden frame with a winch, a rope and a bucket.
static func _well(b: Builder, p: Vector3) -> void:
	b.cyl(0.1, 0.16, p, RUBBLE.darkened(0.1), 0.1, 8, S.PLAIN)
	for i in 8:  # the curb stones
		var a := i * TAU / 8.0
		b.slab(Vector3(0.07, 0.05, 0.045), Transform3D(Basis(Vector3.UP, -a), p + Vector3(cos(a) * 0.095, 0.17, sin(a) * 0.095)), [HONEY, RUBBLE, Color("d8cdb6")][i % 3], S.PLAIN)
	b.cyl(0.075, 0.01, p + Vector3(0, 0.15, 0), Color("2a3a40"), -1.0, 8, S.PLAIN)
	for x in [-0.12, 0.12]:
		b.box(Vector3(0.03, 0.38, 0.03), p + Vector3(x, 0.08, 0), WOOD_DARK, 0.0, S.PLAIN)
	b.slab(Vector3(0.24, 0.035, 0.035), Transform3D(Basis(), p + Vector3(0, 0.42, 0)), WOOD, S.PLAIN)  # the winch
	b.slab(Vector3(0.012, 0.012, 0.06), Transform3D(Basis(), p + Vector3(0.14, 0.42, 0.03)), WOOD_DARK, S.PLAIN)  # its handle
	b.box(Vector3(0.006, 0.16, 0.006), p + Vector3(0.03, 0.26, 0), Color("b8a070"), 0.0, S.PLAIN)
	b.cyl(0.03, 0.05, p + Vector3(0.03, 0.22, 0), WOOD, 0.035, 6, S.PLAIN)  # the bucket


## A hen: a plump body, a raised tail, a head with a red comb and wattle and a yellow beak; pecking ones lean
## forward with their head down.
static func _hen(b: Builder, p: Vector3, yaw: float, c: Color, pecking := false) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	var lean := 0.35 if pecking else 0.0
	b.ball(0.075, f * Vector3(0, 0.1, 0), c, 0.85, 6, S.PLAIN)
	b.ball(0.06, f * Vector3(-0.02, 0.09, 0), c.lightened(0.08), 0.7, 5, S.PLAIN)  # the breast
	for k in 2:  # the tail, raised
		b.slab(Vector3(0.05, 0.08, 0.015), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -0.6 - k * 0.3), f * Vector3(-0.075, 0.16 + k * 0.01, (k - 0.5) * 0.03)), c.darkened(0.2), S.PLAIN)
	var head := f * Vector3(0.07 + lean * 0.1, 0.17 - lean * 0.2, 0)
	b.ball(0.035, head, c, 1.0, 5, S.PLAIN)
	b.box(Vector3(0.035, 0.025, 0.012), head + Basis(Vector3.UP, yaw) * Vector3(0, 0.025, 0), Color("c8302a"), yaw, S.PLAIN)  # comb
	b.box(Vector3(0.012, 0.025, 0.012), head + Basis(Vector3.UP, yaw) * Vector3(0.015, -0.04, 0), Color("c8302a"), yaw, S.PLAIN)  # wattle
	b.box(Vector3(0.03, 0.012, 0.014), head + Basis(Vector3.UP, yaw) * Vector3(0.04, -0.008, 0), Color("e0a830"), yaw, S.PLAIN)  # beak
	for z in [-0.025, 0.025]:
		b.box(Vector3(0.012, 0.04, 0.012), f * Vector3(0, 0.0, z), Color("d8a040"), yaw, S.PLAIN)


## The hen run on the right hex: a little henhouse on a stone footing (wattle-and-daub walls, a thatched gable,
## an arched pop-hole with a slatted ramp, a nesting box with straw poking out, a rooster on the ridge), in a woven
## wattle fence following the hex with its gate open, on scratched earth with a trough, a water dish and grain.
static func _hen_run(b: Builder) -> void:
	b.slab(Vector3(1.1, 0.02, 1.1), Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.95, 0.01, 0.0)), Color("9a7a58"), S.PLAIN)  # scratched earth
	var ring := [Vector3(0.4, 0, 0.25), Vector3(0.4, 0, 0.62), Vector3(1.3, 0, 0.62), Vector3(1.62, 0, 0.0), Vector3(1.3, 0, -0.62), Vector3(0.4, 0, -0.62), Vector3(0.4, 0, -0.12)]
	for i in ring.size() - 1:
		_wattle(b, ring[i], ring[i + 1])
	b.slab(Vector3(0.03, 0.3, 0.36), Transform3D(Basis(Vector3.UP, 0.9), Vector3(0.28, 0.17, 0.2)), WOOD, S.PLAIN)  # the gate, swung open
	var c := Vector3(0.95, 0, -0.3)  # the henhouse
	b.box(Vector3(0.66, 0.1, 0.46), c, RUBBLE.darkened(0.05), 0.0, S.PLAIN)
	b.box(Vector3(0.6, 0.36, 0.4), c + Vector3(0, 0.1, 0), Color("e8dcc0"), 0.0, S.PLASTER)
	for x in [-0.3, 0.3]:
		for z in [-0.2, 0.2]:
			b.box(Vector3(0.045, 0.37, 0.045), c + Vector3(x, 0.1, z), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.62, 0.04, 0.42), c + Vector3(0, 0.44, 0), WOOD_DARK, 0.0, S.PLAIN)
	var lid := Transform3D(Basis(Vector3.RIGHT, -0.1), c + Vector3(0, 0.5, 0.02))  # a flat plank roof, leaning back
	b.slab(Vector3(0.76, 0.035, 0.56), lid, Color("9a7650"), S.PLANKS)
	for k in 5:  # board seams and a batten across
		b.slab(Vector3(0.008, 0.01, 0.56), lid * Transform3D(Basis(), Vector3(-0.3 + k * 0.15, 0.02, 0)), Color("5a3e28"), S.PLAIN)
	b.slab(Vector3(0.76, 0.02, 0.04), lid * Transform3D(Basis(), Vector3(0, 0.03, 0.12)), WOOD_DARK, S.PLAIN)
	b.box(Vector3(0.1, 0.13, 0.02), c + Vector3(-0.1, 0.12, 0.2), Color("2a2018"), 0.0, S.PLAIN)  # the pop-hole
	b.cyl(0.05, 0.02, c + Vector3(-0.1, 0.24, 0.2), Color("2a2018"), -1.0, 6, S.PLAIN)
	var ramp := Transform3D(Basis(Vector3.RIGHT, 0.6), c + Vector3(-0.1, 0.07, 0.36))
	b.slab(Vector3(0.1, 0.015, 0.3), ramp, WOOD, S.PLAIN)
	for k in 4:
		b.slab(Vector3(0.1, 0.012, 0.012), ramp * Transform3D(Basis(), Vector3(0, 0.012, -0.11 + k * 0.07)), WOOD_DARK, S.PLAIN)
	b.box(Vector3(0.16, 0.18, 0.3), c + Vector3(0.38, 0.12, 0), Color("9a7650"), 0.0, S.PLAIN)  # nesting box, lid, straw
	b.slab(Vector3(0.2, 0.025, 0.34), Transform3D(Basis(Vector3.BACK, -0.35), c + Vector3(0.39, 0.32, 0)), WOOD_DARK, S.PLAIN)
	for k in 3:
		b.slab(Vector3(0.08, 0.01, 0.02), Transform3D(Basis(Vector3.UP, k), c + Vector3(0.47, 0.22, -0.1 + k * 0.1)), THATCH.lightened(0.1), S.PLAIN)
	_hen(b, c + Vector3(0.05, 0.52, -0.02), 0.3, Color("8a3a20"))  # the rooster on the roof
	b.box(Vector3(0.3, 0.06, 0.08), Vector3(1.25, 0, 0.3), WOOD, 0.5, S.PLAIN)  # feed trough, grain in it and about
	b.box(Vector3(0.26, 0.01, 0.05), Vector3(1.25, 0.06, 0.3), Color("d8b860"), 0.5, S.PLAIN)
	b.cyl(0.08, 0.03, Vector3(0.65, 0, 0.1), Color("8a8478"), 0.09, 8, S.PLAIN)  # water dish
	b.cyl(0.065, 0.005, Vector3(0.65, 0.03, 0.1), Color("6a90a0"), -1.0, 8, S.PLAIN)
	for i in 12:
		b.box(Vector3(0.015, 0.01, 0.015), Vector3(0.6 + _r(i, 160) * 0.8, 0.02, 0.1 + _r(i, 161) * 0.4), Color("d8b860"), 0.0, S.PLAIN)
	var spots := [Vector3(0.6, 0, 0.35), Vector3(0.85, 0, 0.45), Vector3(1.05, 0, 0.15), Vector3(1.4, 0, 0.05), Vector3(0.75, 0, 0.15), Vector3(1.15, 0, 0.48)]
	for i in spots.size():
		_hen(b, spots[i], i * 1.9, [CREAM, Color("b06a3a"), Color("3a3430"), Color("c8a878")][i % 4], i % 2 == 0)


## Greek houses, after the reference pictures (references/): whitewash and honey limestone, tiled gable roofs
## with recognisable courses, painted shutters, stone sills and steps, pergolas with vines, pots and amphorae.
## Front is +z. Variants 0-2 mirror the layout and change walls, shutters and flowers, so streets don't repeat.
static func _house(b: Builder, tier: int, v: int) -> void:
	if tier == 1:
		_hut(b, v)
		return
	v = v % 3  # four layouts at tier 1, three looks above
	if tier == 2:
		_villa(b, v)
		return
	var fx := -1.0 if v == 1 else 1.0
	var wall: Color = [WALL, CREAM, HONEY][v]
	var shut: Color = SHUTTERS[v]
	var bloom: Color = FLOWERS[v]
	match tier:
		2:  # whitewashed farmhouse: tiled roof, walled yard with a fig tree
			var hx := -0.25 * fx
			_walls(b, Vector3(1.55, 0.86, 1.05), Vector3(hx, 0, -0.3), wall)
			_gable(b, Vector3(1.55, 0.44, 1.05), Vector3(hx, 0.86, -0.3), ROOF, 0.15)
			_door(b, Vector3(hx + 0.3 * fx, 0, 0.225), 0.0, shut if v == 0 else WOOD)
			_window(b, Vector3(hx - 0.35 * fx, 0.36, 0.225), 0.0, 0.22, 0.26, shut, true)
			_window(b, Vector3(hx + 0.775 * fx, 0.36, -0.3), PI / 2 * fx, 0.2, 0.24, shut, false)
			_climber(b, Vector3(hx + 0.62 * fx, 0, 0.24), 0.8)
			# yard: low stone wall, fig tree, amphorae
			var yx := 0.85 * fx
			_low_wall(b, Vector3(yx - 0.3 * fx, 0, 0.95), Vector3(yx + 0.35 * fx, 0, 0.95))
			_low_wall(b, Vector3(yx + 0.35 * fx, 0, 0.95), Vector3(yx + 0.35 * fx, 0, -0.75))
			_tree(b, Vector3(yx, 0, -0.35), 0.75, LEAF, C.LEAF, 7)
			_amphora(b, Vector3(yx - 0.1 * fx, 0, 0.6), 1.0)
			_amphora(b, Vector3(yx + 0.12 * fx, 0, 0.66), 0.8)
			match v:
				0: _pot(b, Vector3(hx - 0.7 * fx, 0, 0.45), bloom)
				1: _laundry(b, Vector3(-1.05, 0, 0.55), Vector3(-0.05, 0, 0.75))
				2: b.ball(0.24, Vector3(hx - 0.65 * fx, 0, 0.55), Color("c7a27a"), 0.9, 8, S.PLASTER)  # bread oven
			_pot(b, Vector3(hx + 0.62 * fx, 0, 0.42), FLOWERS[(v + 1) % 4])
			_tufts(b, [Vector3(-1.0, 0, 0.95), Vector3(0.1, 0, 0.95), Vector3(-0.9, 0, -0.9)])
		_:  # citizens and up: the reference house, growing with each tier
			var w := 2.0 + (tier - 3) * 0.15
			var d := 1.25
			_walls(b, Vector3(w, 0.86, d), Vector3(0, 0, -0.2), wall)
			# flat terrace roof over the ground floor: tiled ledge and a low parapet
			b.box(Vector3(w + 0.1, 0.06, d + 0.1), Vector3(0, 0.86, -0.2), ROOF, 0.0, S.TILES)
			var ux := -(w * 0.5 - 0.62) * fx
			var uw := 1.2
			_walls(b, Vector3(uw, 0.72, 0.92), Vector3(ux, 0.92, -0.36), wall)
			_gable(b, Vector3(uw, 0.36, 0.92), Vector3(ux, 1.64, -0.36), ROOF, 0.14)
			_window(b, Vector3(ux - 0.27, 1.17, 0.1), 0.0, 0.2, 0.24, shut, true)
			_window(b, Vector3(ux + 0.27, 1.17, 0.1), 0.0, 0.2, 0.24, shut, true)
			var tx := (w * 0.5 - 0.42) * fx  # the open terrace beside the upper floor
			b.box(Vector3(0.78, 0.16, 0.05), Vector3(tx, 0.92, 0.42), wall)  # parapet
			_pergola(b, Vector3(tx, 0.92, 0.0), Vector2(0.7, 0.78), tier >= 4)
			_pot(b, Vector3(tx + 0.2 * fx, 0.92, 0.25), bloom)
			# ground floor front
			_door(b, Vector3(-0.25 * fx, 0, 0.425), 0.0, shut if v != 2 else WOOD)
			_window(b, Vector3(0.35 * fx, 0.34, 0.425), 0.0, 0.24, 0.26, shut, true)
			_window(b, Vector3(-0.72 * fx, 0.34, 0.425), 0.0, 0.2, 0.26, shut, false)
			_climber(b, Vector3(-w * 0.5 * fx + 0.1 * fx, 0, 0.44), 1.5)
			_stairs(b, Vector3(w * 0.5 * fx + 0.12 * fx, 0, -0.2), fx)
			_pot(b, Vector3(0.0, 0, 0.62), FLOWERS[(v + 2) % 4])
			_bush(b, Vector3(0.75 * fx, 0, 0.78), 0.8, LEAF)
			if tier >= 4:  # columned porch along the front, under a tiled lean-to
				var pz := 0.86
				b.columns(Vector3(-w * 0.42, 0, pz), Vector3(w * 0.42, 0, pz), 4, 0.78, MARBLE, 0.07)
				b.box(Vector3(w + 0.1, 0.06, 0.1), Vector3(0, 0.78, pz), WOOD)
				b.slab(Vector3(w + 0.16, 0.05, 0.5), Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 0.88, pz - 0.2)), ROOF, S.TILES)
				b.box(Vector3(w + 0.02, 0.1, d + 0.02), Vector3(0, 0, -0.2), Color("a6533a"), 0.0, S.PLAIN)  # painted ochre-red plinth
			else:
				_lantern(b, Vector3(0.95 * fx, 0, 0.95))
			if tier >= 5:  # villa: cypresses, a statue and a purple awning
				_cypress(b, Vector3(-(w * 0.5 + 0.12) * fx, 0, -0.95), 1.9)
				_cypress(b, Vector3((w * 0.5 + 0.05) * fx, 0, -1.0), 1.5)
				b.box(Vector3(0.82, 0.03, 0.5), Vector3(tx, 1.56, 0.05), Color("7e3561"), 0.0, S.PLAIN)
				b.box(Vector3(0.22, 0.3, 0.22), Vector3(0.8 * fx, 0, 1.12), MARBLE)
				b.cyl(0.06, 0.32, Vector3(0.8 * fx, 0.3, 1.12), MARBLE, 0.05, 6)
				b.ball(0.06, Vector3(0.8 * fx, 0.68, 1.12), MARBLE, 1.0, 6)
			_tufts(b, [Vector3(-1.1, 0, 0.95), Vector3(1.15, 0, 0.9), Vector3(0.4, 0, 1.0)])
	b.spot = Vector3(0.75 * fx, 0, 0.95)


## Walls: limestone throughout, or rendered with a damp foot and weathering (flaked patches with stones
## showing, cracks, a stain under the eaves, moss low down), like the olive farm.
static func _walls(b: Builder, size: Vector3, pos: Vector3, c: Color) -> void:
	var stone := c in [HONEY, RUBBLE]
	b.box(size, pos, c, 0.0, S.STONE if stone else S.PLASTER)
	var s := int(absf(pos.x * 13.0 + pos.z * 7.0 + pos.y * 5.0) * 10.0) + int(size.x * 10.0)
	if stone:  # moss and lichen along the foot
		for i in 3:
			var x := (_r(s, 120 + i) - 0.5) * size.x * 0.8
			_rock(b, Transform3D(), pos + Vector3(x, 0.03, (size.z * 0.5 + 0.02) * (1 if i % 2 == 0 else -1)), Vector3(0.22, 0.06, 0.1), MOSS.darkened(0.1), s + i)
		return
	b.box(Vector3(size.x + 0.04, 0.16, size.z + 0.04), pos, c.darkened(0.2), 0.0, S.PLASTER)  # damp foot
	for side in 4:
		var yaw := side * PI / 2
		var along := size.x if side % 2 == 0 else size.z
		var out := (size.z if side % 2 == 0 else size.x) * 0.5
		var frame := Transform3D(Basis(Vector3.UP, yaw), pos + Basis(Vector3.UP, yaw) * Vector3(0, 0, out))
		_mud_face(b, frame, along, size.y, s + side, c)


## An old tiled (or reed) gable roof, ridge along x: two slabs, gable ends in wall colour, a round ridge
## capping, a fascia board, beam ends, antefixes on the eaves, moss and a few odd tiles, like the olive farm.
static func _gable(b: Builder, size: Vector3, pos: Vector3, c: Color, overhang: float, surf := S.TILES) -> void:
	var half := size.z * 0.5
	var drop := overhang * size.y / half
	var run := half + overhang
	var rise := size.y + drop
	var a := atan2(rise, run)
	var length := sqrt(run * run + rise * rise)
	var width := size.x + overhang * 2.0
	var thatch := surf == S.THATCH
	var gable := Color("e8dcc4") if c == THATCH else WALL
	var s := int(absf(pos.x * 11.0 + pos.z * 5.0 + pos.y * 3.0) * 10.0)
	var gm := PrismMesh.new()
	gm.size = Vector3(size.z, size.y, size.x)
	b.add(gm, Transform3D(Basis(Vector3.UP, PI / 2), pos + Vector3(0, size.y * 0.5, 0)), gable, S.PLASTER)
	for side in [1, -1]:
		var centre := pos + Vector3(0, size.y - rise * 0.5 + 0.03, side * run * 0.5)
		b.slab(Vector3(width, 0.06, length), Transform3D(Basis(Vector3.RIGHT, a * side), centre), c, surf)
		b.box(Vector3(width, 0.05, 0.04), pos + Vector3(0, -drop - 0.02, side * run), WOOD_DARK, 0.0, S.PLAIN)
		var n := int(width / 0.22)
		for i in n:
			var x := -width * 0.5 + (i + 0.5) * width / n
			if not thatch:  # antefixes standing on the eave
				b.box(Vector3(0.07, 0.09, 0.025), pos + Vector3(x, -drop + 0.03, side * (run - 0.01)), c.darkened(0.08), 0.0, S.PLAIN)
			if i % 2 == 0:  # beam ends
				b.box(Vector3(0.06, 0.06, overhang), pos + Vector3(x * size.x / width, -0.09, side * (half + overhang * 0.5)), WOOD_DARK, 0.0, S.PLAIN)
		for i in 4:  # moss and odd tiles
			var u := 0.3 + _r(s + i + side * 7, 50) * 0.55
			var p := pos + Vector3((_r(s + i + side * 7, 51) - 0.5) * size.x, size.y - u * rise + 0.07, side * u * run)
			if i < 3:
				_rock(b, Transform3D(), p, Vector3(0.2 + _r(s + i, 52) * 0.15, 0.04, 0.16), MOSS.lightened(_r(s + i, 53) * 0.15), s + i * 13 + side)
			elif not thatch:
				b.slab(Vector3(0.14, 0.03, 0.2), Transform3D(Basis(Vector3.RIGHT, a * side), p), c.darkened(0.2), S.PLAIN)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.06
	cap.bottom_radius = 0.06
	cap.height = width + 0.02
	cap.radial_segments = 6
	cap.rings = 1
	b.add(cap, Transform3D(Basis(Vector3.BACK, PI / 2), pos + Vector3(0, size.y + 0.02, 0)), c.darkened(0.2), S.PLAIN)


## A window on a wall: dark opening, stone sill, wooden lintel, shutters (open, or one closed),
## sometimes a flower box. yaw turns it onto a side wall.
static func _window(b: Builder, pos: Vector3, yaw: float, w: float, h: float, shut: Color, flowers: bool) -> void:
	var r := Basis(Vector3.UP, yaw)
	b.box(Vector3(w, h, 0.02), pos + r * Vector3(0, 0, 0.005), INTERIOR, yaw, S.PLAIN)
	b.box(Vector3(w + 0.1, 0.04, 0.07), pos + r * Vector3(0, -0.04, 0.02), HONEY, yaw, S.STONE)
	b.box(Vector3(w + 0.1, 0.05, 0.04), pos + r * Vector3(0, h, 0.01), WOOD, yaw, S.PLANKS)
	for side in [-1, 1]:
		b.box(Vector3(w * 0.5, h, 0.025), pos + r * Vector3(side * (w * 0.75 + 0.01), 0, 0.02), shut, yaw, S.BOARDS)
	if flowers:
		b.box(Vector3(w + 0.04, 0.06, 0.08), pos + r * Vector3(0, -0.1, 0.05), WOOD, yaw, S.PLANKS)
		b.card(pos + r * Vector3(0, -0.01, 0.09), Vector2(w + 0.08, 0.16), LEAF, C.BUSH, Vector3(0, 1, 0.4))
		b.card(pos + r * Vector3(0, 0.02, 0.1), Vector2(w + 0.04, 0.14), FLOWERS[0] if shut != SHUTTERS[2] else FLOWERS[1], C.BLOOM, Vector3(0, 1, 0.4))


## A door: stone jambs and lintel, painted or plain boards, a worn step.
static func _door(b: Builder, pos: Vector3, yaw: float, c: Color) -> void:
	var r := Basis(Vector3.UP, yaw)
	b.box(Vector3(0.28, 0.5, 0.03), pos + r * Vector3(0, 0.02, 0.01), c, yaw, S.BOARDS)
	for side in [-1, 1]:
		b.box(Vector3(0.05, 0.56, 0.05), pos + r * Vector3(side * 0.165, 0, 0.015), HONEY, yaw, S.PLAIN)  # plain: stone texture turns small turned pieces black
	b.box(Vector3(0.42, 0.07, 0.06), pos + r * Vector3(0, 0.54, 0.015), HONEY, yaw, S.PLAIN)
	b.box(Vector3(0.4, 0.04, 0.16), pos + r * Vector3(0, 0, 0.08), STONE, yaw, S.PLAIN)


## Posts, beams and slats over a terrace, grown over by a vine (with grapes for richer houses).
static func _pergola(b: Builder, pos: Vector3, size: Vector2, grapes: bool) -> void:
	var h := 0.62
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.box(Vector3(0.05, h, 0.05), pos + Vector3(sx * size.x * 0.5, 0, sz * size.y * 0.5), WOOD, 0.0, S.PLANKS)
	for sz in [-1, 1]:
		b.box(Vector3(size.x + 0.16, 0.05, 0.05), pos + Vector3(0, h, sz * size.y * 0.5), WOOD, 0.0, S.PLANKS)
	for i in 5:
		b.box(Vector3(0.04, 0.04, size.y + 0.16), pos + Vector3(-size.x * 0.5 + i * size.x / 4.0, h + 0.05, 0), WOOD.lightened(0.08), 0.0, S.PLANKS)
	for i in 6:  # leaves spilling over the slats
		var p := pos + Vector3((_r(i, 1) - 0.5) * size.x, h + 0.1, (_r(i, 2) - 0.5) * size.y)
		b.card(p, Vector2(0.34, 0.26), LEAF if i % 2 else LEAF_DARK, C.LEAF, Vector3(0, 1, 0.2))
	b.card(pos + Vector3(-size.x * 0.5, h * 0.5, size.y * 0.5 + 0.02), Vector2(0.18, 0.6), LEAF, C.VINE, Vector3(0, 0.4, 1))
	if grapes:
		for i in 3:
			b.ball(0.04, pos + Vector3(-0.2 + i * 0.2, h - 0.04, 0.15 - i * 0.12), Color("5b3a6a"), 1.3, 5, S.PLAIN)


## A climbing plant up a wall: strands of leaves.
static func _climber(b: Builder, pos: Vector3, height: float) -> void:
	var n := int(height / 0.25)
	for i in n:
		b.card(pos + Vector3(sin(i * 2.1) * 0.05, 0.14 + i * 0.22, 0.03), Vector2(0.2, 0.3), LEAF if i % 2 else LEAF_DARK, C.VINE, Vector3(0, 0.3, 1))
	b.card(pos + Vector3(0.04, 0.12, 0.05), Vector2(0.28, 0.22), LEAF_DARK, C.BUSH, Vector3(0, 1, 0.5))


## A terracotta pot with a plant and flowers.
static func _pot(b: Builder, pos: Vector3, flowers: Color) -> void:
	b.cyl(0.07, 0.12, pos, CLAY, 0.09, 8, S.PLAIN)
	b.card(pos + Vector3(0, 0.2, 0.01), Vector2(0.26, 0.2), LEAF, C.BUSH, Vector3(0, 1, 0.3))
	b.card(pos + Vector3(0, 0.24, 0.02), Vector2(0.22, 0.16), flowers, C.BLOOM, Vector3(0, 1, 0.3))


static func _amphora(b: Builder, pos: Vector3, s: float) -> void:
	b.cyl(0.04 * s, 0.06 * s, pos, CLAY.darkened(0.1), 0.1 * s, 8, S.PLAIN)
	b.ball(0.11 * s, pos + Vector3(0, 0.15 * s, 0), CLAY, 1.25, 8, S.PLAIN)
	b.cyl(0.035 * s, 0.1 * s, pos + Vector3(0, 0.26 * s, 0), CLAY, 0.045 * s, 6, S.PLAIN)


## A shrub: a few clumps of leaves.
static func _bush(b: Builder, pos: Vector3, s: float, c: Color) -> void:
	for i in 3:
		var o := Vector3((i - 1) * 0.17, 0.17 + (i % 2) * 0.06, (i % 2) * 0.06) * s
		b.card(pos + o, Vector2(0.38, 0.32) * s, c.lightened(0.06 * (i % 2)), C.BUSH, o + Vector3(0, 0.5, 0.3))


## Grass tufts at the foot of walls, so houses sit in the meadow.
static func _tufts(b: Builder, spots: Array) -> void:
	for p: Vector3 in spots:
		b.card(p + Vector3(0, 0.12, 0), Vector2(0.32, 0.26), Color("b5ad66"), C.TUFT, Vector3.UP)


## A small tree in a yard, its crown about h + 0.35 high: an olive, a tree in blossom, or a broad leafy one in this green.
static func _tree(b: Builder, pos: Vector3, h: float, c: Color, kind: int, _clumps: int) -> void:
	if kind == C.OLIVE:
		Trees.into(b, "olive", 2, pos, h + 0.35)
	elif c.r > c.g:
		Trees.into(b, "almond", 0, pos, h + 0.4, Color(1.0, 0.86, 0.94))
	else:
		var mid: Color = Trees.KINDS["plane"]["tones"][2]
		Trees.into(b, "plane", 2, pos, h + 0.35, Color(clampf(c.r / mid.r, 0.8, 1.15), clampf(c.g / mid.g, 0.85, 1.1), clampf(c.b / mid.b, 0.8, 1.15)))


static func _cypress(b: Builder, pos: Vector3, h: float) -> void:
	Trees.into(b, "cypress", 0 if pos.x < 0.0 else 1, pos, h)


## Steps up the side wall to the terrace.
static func _stairs(b: Builder, pos: Vector3, fx: float) -> void:
	for i in 6:
		b.box(Vector3(0.22, 0.15 * (i + 1), 0.16), pos + Vector3(0, 0, 0.38 - i * 0.16), WALL.darkened(0.04), 0.0, S.PLASTER)


static func _low_wall(b: Builder, from: Vector3, to: Vector3) -> void:
	var mid := (from + to) * 0.5
	var len := from.distance_to(to)
	var yaw := atan2(-(to - from).z, (to - from).x)
	b.box(Vector3(len, 0.3, 0.1), mid, RUBBLE, yaw, S.STONE)
	b.box(Vector3(len + 0.02, 0.04, 0.13), mid + Vector3(0, 0.3, 0), HONEY, yaw, S.PLAIN)  # plain: stone texture turns thin ends black


static func _firewood(b: Builder, pos: Vector3) -> void:
	for row in 3:
		for i in 3 - row:
			b.box(Vector3(0.09, 0.09, 0.4), pos + Vector3((i - (2 - row) * 0.5) * 0.1, row * 0.085, 0), BARK.lightened(0.05 * (i % 2)), 0.0, S.PLANKS)


static func _laundry(b: Builder, a: Vector3, c: Vector3) -> void:
	for p in [a, c]:
		b.box(Vector3(0.04, 0.55, 0.04), p, BARK)
	var mid := (a + c) * 0.5
	var yaw := atan2(-(c - a).z, (c - a).x)
	b.box(Vector3(a.distance_to(c), 0.015, 0.015), mid + Vector3(0, 0.52, 0), Color("d8d0bc"), yaw, S.PLAIN)
	var cloths := [Color("f2eee0"), SHUTTERS[0], Color("c46a4a")]
	for i in 3:
		var p := a.lerp(c, 0.25 + i * 0.25)
		b.box(Vector3(0.16, 0.2, 0.015), p + Vector3(0, 0.32, 0), cloths[i], yaw, S.PLAIN)


static func _lantern(b: Builder, pos: Vector3) -> void:
	b.box(Vector3(0.05, 0.55, 0.05), pos, WOOD_DARK, 0.0, S.PLANKS)
	b.box(Vector3(0.12, 0.13, 0.12), pos + Vector3(0, 0.55, 0), Color("f2c46a"), 0.0, S.PLAIN)
	b.box(Vector3(0.16, 0.04, 0.16), pos + Vector3(0, 0.68, 0), WOOD_DARK, 0.0, S.PLANKS)


## Repeatable 0..1 noise for scattering details.
static func _r(i: int, s: int) -> float:
	return float(posmod(hash(Vector2i(i, s)), 1000)) / 1000.0


static func _log() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.1
	m.bottom_radius = 0.1
	m.height = 0.9
	m.radial_segments = 6
	m.rings = 1
	return m


static func _furnace(b: Builder, roof: Color) -> void:
	_walls(b, Vector3(3.0, 1.2, 1.6), Vector3(-0.2, 0, -0.3), Color("cdb89a"))
	_gable(b, Vector3(3.0, 0.6, 1.6), Vector3(-0.2, 1.2, -0.3), roof, 0.12)
	_walls(b, Vector3(0.45, 2.2, 0.45), Vector3(1.0, 0, -0.6), HONEY)  # the chimney, soot-blackened at the top
	b.box(Vector3(0.47, 0.35, 0.47), Vector3(1.0, 1.9, -0.6), Color("3a3430"), 0.0, S.PLAIN)
	for i in 3:
		b.ball(0.12 + i * 0.05, Vector3(1.05 + i * 0.1, 2.35 + i * 0.25, -0.6 - i * 0.05), Color(0.78, 0.77, 0.74).lightened(i * 0.05), 0.8, 6, S.PLAIN)
	b.box(Vector3(0.6, 0.7, 0.05), Vector3(-0.2, 0, 0.51), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(0.5, 0.35, 0.06), Vector3(-0.2, 0, 0.52), Color("d9682a"), 0.0, S.PLAIN)  # the glow of the furnace mouth
	b.slab(Vector3(0.8, 0.1, 0.16), Transform3D(Basis(), Vector3(-0.2, 0.75, 0.52)), WOOD_DARK, S.PLAIN)  # lintel
	b.cyl(0.35, 0.5, Vector3(1.6, 0, 0.7), STONE, 0.25, 8, S.PLAIN)  # a crucible furnace in the yard
	b.cyl(0.2, 0.03, Vector3(1.6, 0.5, 0.7), Color("d9682a"), -1.0, 8, S.PLAIN)
	_woodpile(b, Vector3(-1.4, 0, 0.75), 3, 5)
	for i in 5:  # ore and ingots
		_rock(b, Transform3D(), Vector3(0.4 + (i % 3) * 0.18, 0.06, 0.85 + (i / 3) * 0.15), Vector3(0.16, 0.12, 0.14), roof.lightened(0.2), 130 + i)
	for i in 4:
		b.box(Vector3(0.2, 0.05, 0.08), Vector3(-0.85, 0.05 * (i / 2), 0.9 + (i % 2) * 0.1), Color("b8743a"), 0.0, S.PLAIN)
	_tool(b, Vector3(1.1, 0, 0.95), -0.25, Color("4a4a48"), Vector3(0.1, 0.04, 0.08))
	_cart(b, Vector3(2.0, 0, -0.1), 1.2)
	_tufts(b, [Vector3(-1.9, 0, 0.6), Vector3(2.2, 0, 0.9), Vector3(-1.6, 0, -1.2)])
	b.spot = Vector3(1.2, 0, 1.0)


static func _warehouse(b: Builder) -> void:
	b.box(Vector3(3.2, 1.3, 1.8), Vector3(-0.2, 0, -0.3), Color("c9a77a"))
	b.roof(Vector3(3.4, 0.8, 2.0), Vector3(-0.2, 1.3, -0.3), ROOF)
	b.box(Vector3(0.8, 0.9, 0.05), Vector3(-0.2, 0, 0.61), DOOR)
	for i in 4:
		b.box(Vector3(0.35, 0.35, 0.35), Vector3(0.8 + (i % 2) * 0.4, (i / 2) * 0.35, 0.9), WOOD)
	for i in 3:
		b.cyl(0.15, 0.45, Vector3(-1.4 + i * 0.35, 0, 0.95), Color("c27a4a"), 0.07, 6)
	b.spot = Vector3(0.2, 0, 1.1)


## The harbour, after references/game-feel.jpg: a limestone stoa (storehall behind a row of columns, tiled
## roof) on a flagstone quay, amphorae stacked in rows, sacks and crates, a wooden crane, mooring stones,
## an olive tree and a cypress. Front (+z) is the quay; the stone pier to the ships is added by the game
## (pier()), pointing at the water wherever it is.
static func _harbour(b: Builder) -> void:
	b.box(Vector3(5.6, 0.18, 2.9), Vector3(0, -0.06, 0), HONEY, 0.0, S.STONE)  # quay platform
	b.box(Vector3(5.5, 0.03, 2.8), Vector3(0, 0.12, 0), Color("e6dcc4"), 0.0, S.FLAGS)
	var y := 0.15
	# the stoa: back wall, colonnade, entablature, roof
	_walls(b, Vector3(4.2, 1.25, 0.8), Vector3(-0.4, y, -0.85), HONEY)
	for x in [-1.6, -0.4, 0.8]:
		b.box(Vector3(0.5, 0.75, 0.04), Vector3(x, y, -0.43), INTERIOR)  # dark doorways into the hall
	b.box(Vector3(4.4, 0.08, 1.5), Vector3(-0.4, y, -0.55), Color("d9ccb1"), 0.0, S.STONE)  # steps
	b.columns(Vector3(-2.35, y + 0.08, 0.05), Vector3(1.55, y + 0.08, 0.05), 7, 1.1, Color("eee6d4"), 0.08)
	b.box(Vector3(4.4, 0.2, 1.45), Vector3(-0.4, y + 1.2, -0.55), Color("e8dcc4"), 0.0, S.STONE)  # architrave
	b.box(Vector3(4.45, 0.05, 1.5), Vector3(-0.4, y + 1.33, -0.55), ROOF_DARK, 0.0, S.PLAIN)  # painted frieze
	_gable(b, Vector3(4.3, 0.55, 1.45), Vector3(-0.4, y + 1.4, -0.55), ROOF, 0.12)
	# a small office tower at the end, whitewashed
	_walls(b, Vector3(0.9, 1.7, 0.9), Vector3(2.15, y, -0.75), WALL)
	_gable(b, Vector3(0.9, 0.4, 0.9), Vector3(2.15, y + 1.7, -0.75), ROOF, 0.08)
	_door(b, Vector3(2.15, y, -0.29), 0.0, SHUTTERS[0])
	# goods on the quay
	for i in 9:
		_amphora(b, Vector3(-2.3 + (i % 5) * 0.24, y, 0.55 + (i / 5) * 0.26), 1.1)
	for i in 4:
		b.box(Vector3(0.34, 0.3, 0.34), Vector3(0.2 + (i % 2) * 0.38, y + (i / 2) * 0.3, 0.75), WOOD, 0.3 * (i % 2), S.BOARDS)
	for i in 3:
		b.ball(0.17, Vector3(-0.8 + i * 0.3, y + 0.12, 0.85), Color("d8c79a"), 0.75, 7, S.PLAIN)  # grain sacks
	# the crane: a mast with a jib and a net of goods hanging from it
	b.box(Vector3(0.12, 2.1, 0.12), Vector3(1.5, y, 0.95), WOOD, 0.0, S.PLANKS)
	b.slab(Vector3(0.08, 0.08, 1.4), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(1.5, y + 2.05, 1.45)), WOOD, S.PLANKS)
	b.box(Vector3(0.015, 0.7, 0.015), Vector3(1.5, y + 1.55, 2.0), Color("d8c79a"))
	b.ball(0.16, Vector3(1.5, y + 1.45, 2.0), Color("b5935a"), 0.9, 6, S.PLAIN)
	for x in [-2.5, -0.9, 0.9, 2.5]:  # mooring stones at the quay edge
		b.cyl(0.07, 0.22, Vector3(x, y, 1.32), STONE, 0.06, 6)
	_low_wall(b, Vector3(-2.75, y, -1.3), Vector3(-2.75, y, 0.2))
	_tree(b, Vector3(2.4, y, 0.55), 0.8, OLIVE_LEAF, C.OLIVE, 5)
	b.cyl(0.3, 0.12, Vector3(2.4, y, 0.55), RUBBLE, -1, 8)
	_cypress(b, Vector3(-2.55, y, -1.25), 1.9)
	_pot(b, Vector3(1.75, y, -0.2), FLOWERS[0])
	b.spot = Vector3(-0.3, y, 0.55)


## The stone pier from a harbour out to where ships tie up: a mole of rough blocks with a flagstone top,
## from the quay (z = 0) out along +z, reaching down to the sea bed (top at y = 0, depth below).
## A fishing rowboat, afloat at y 0: a planked hull, thwarts, oars shipped and a heap of net.
static func rowboat() -> ArrayMesh:
	if not _cache.has("rowboat"):
		var b := Builder.new()
		b.slab(Vector3(0.38, 0.16, 0.95), Transform3D(Basis(), Vector3(0, 0.02, 0)), Color("6e4a2e"), S.PLAIN)
		b.slab(Vector3(0.24, 0.16, 0.24), Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 0.02, 0.47)), Color("6e4a2e"), S.PLAIN)  # the bow
		b.slab(Vector3(0.3, 0.03, 0.85), Transform3D(Basis(), Vector3(0, 0.08, 0)), Color("4f7a8a"), S.PLAIN)  # painted inside
		b.slab(Vector3(0.4, 0.03, 0.97), Transform3D(Basis(), Vector3(0, 0.11, 0)), Color("8a6040"), S.PLAIN)  # gunwale
		for z in [-0.2, 0.15]:
			b.slab(Vector3(0.36, 0.03, 0.07), Transform3D(Basis(), Vector3(0, 0.12, z)), WOOD, S.PLAIN)
		for x in [-0.08, 0.08]:
			b.slab(Vector3(0.025, 0.02, 0.9), Transform3D(Basis(Vector3.UP, x), Vector3(x, 0.15, -0.05)), WOOD, S.PLAIN)  # oars
		b.ball(0.12, Vector3(0, 0.12, -0.33), Color("8a8a78"), 0.5, 6, S.PLAIN)  # the net
		_cache["rowboat"] = b.commit()
	return _cache["rowboat"]


static func pier(depth: float, length := 2.0) -> ArrayMesh:
	var key := "pier%d_%d" % [roundi(depth * 10.0), roundi(length * 4.0)]
	if not _cache.has(key):
		var b := Builder.new()
		var d := snappedf(depth, 0.1) + 0.2
		var l := snappedf(length, 0.25)
		b.box(Vector3(0.75, d, l), Vector3(0, -d + 0.06, l * 0.5), RUBBLE, 0.0, S.STONE)
		b.box(Vector3(0.7, 0.03, l), Vector3(0, 0.06, l * 0.5), Color("e6dcc4"), 0.0, S.FLAGS)
		for k in maxi(2, roundi(l / 0.8)):
			b.cyl(0.06, 0.2, Vector3(-0.28, 0.09, l - 0.12 - k * 0.8), STONE, 0.05, 6)
		b.box(Vector3(0.05, 0.6, 0.05), Vector3(0.25, 0.09, l - 0.1), WOOD_DARK, 0.0, S.PLANKS)  # a lamp at the end
		b.cyl(0.08, 0.1, Vector3(0.25, 0.69, l - 0.1), Color("caa24a"), 0.1, 6, S.PLAIN)
		_cache[key] = b.commit()
	return _cache[key]


static func _wheel() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.17
	m.bottom_radius = 0.17
	m.height = 0.05
	m.radial_segments = 8
	m.rings = 1
	return m


const ROCK_TONES := [Color("b9ae98"), Color("a89f8c"), Color("c8bca2"), Color("9d927e"), Color("b3a48a"), Color("bdb59c")]
const LICHEN := Color("cdc79a")
static var _rock_meshes := {}


## A rough, faceted stone: a very low-poly ball, squashed and tipped at random, so it has edges and points.
## Plain shading: the masonry texture turns black on faces this small (tiny faces pick a bad mip level).
static func _rock(b: Builder, frame: Transform3D, pos: Vector3, size: Vector3, c: Color, s: int) -> void:
	var key := Vector2i(4 + s % 2, 2 + (s / 2) % 2)
	if not _rock_meshes.has(key):
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = key.x
		m.rings = key.y
		_rock_meshes[key] = m
	var tip := Basis.from_euler(Vector3((_r(s, 31) - 0.5) * 0.7, _r(s, 32) * TAU, (_r(s, 33) - 0.5) * 0.7))
	b.add(_rock_meshes[key], Transform3D(frame.basis * tip * Basis.from_scale(size), frame * pos), c, S.PLAIN)


## A limestone rock the way Greek hillsides show it: horizontal beds weathered back into stepped ledges, each
## bed a ragged outline a little smaller and off-centre on the one below, broken edges, pale weathered tops,
## shaded undersides and soil-stained feet, a dark crack, and spots of orange and grey lichen.
static func _karst(b: Builder, p: Vector3, r: float, beds: int, s: int) -> void:
	const SIDE := [Color("cfc6b4"), Color("c0b6a2"), Color("d6c8aa"), Color("b9b0a0")]  # grey limestone, warm ochre beds
	const TOP := Color("e2dccd")
	var n := 5 + s % 3  # few sides: angular, not round
	var y := 0.0
	var c := p
	var outline := []
	for i in n:
		outline.append(0.6 + _r(i, s) * 0.7)
	for bed in beds:
		var h := r * (0.55 + _r(bed, s + 1) * 0.35) * (0.5 if r < 0.15 else 1.0)  # chips lie flat
		var shrink := 1.0 - bed * 0.24
		var low := []
		var high := []
		for i in n:
			var a := TAU * i / n + (_r(i, s + 2) - 0.5) * 0.7
			var rr: float = r * shrink * outline[i] * (0.9 + _r(i + bed * 9, s + 3) * 0.2)
			var dir := Vector3(cos(a), 0, sin(a))
			low.append(c + dir * rr + Vector3(0, y, 0))
			high.append(c + dir * rr * (0.8 + _r(i, s + 4) * 0.15) + Vector3(0, y + h * (0.7 + _r(i + bed, s + 5) * 0.6), 0))  # a broken top edge
		var side: Color = SIDE[(bed + s) % SIDE.size()]
		for i in n:
			var j := (i + 1) % n
			var tone := side.darkened(0.18) if bed == 0 else side  # stained at the foot
			b.tri(low[i], high[i], high[j], tone, S.ROCK)
			b.tri(low[i], high[j], low[j], tone.darkened(0.06), S.ROCK)
		var mid := Vector3.ZERO
		for q: Vector3 in high:
			mid += q / n
		mid.y += h * 0.08
		for i in n:  # the weathered top, slightly domed
			b.tri(mid, high[(i + 1) % n], high[i], TOP.darkened(_r(i, s + 6) * 0.06), S.ROCK)
		if _r(bed, s + 7) < 0.7:  # lichen on the top
			var k: int = int(_r(bed, s + 8) * n)
			var at: Vector3 = mid.lerp(high[k], 0.55) + Vector3(0, 0.005, 0)
			b.slab(Vector3(r * 0.22, 0.008, r * 0.16), Transform3D(Basis(Vector3.UP, k), at), Color("d89a3a") if _r(bed, s + 9) < 0.5 else Color("b8bca0"), S.PLAIN)
		c += Vector3((_r(bed, s + 10) - 0.5) * r * 0.35, 0, (_r(bed, s + 11) - 0.5) * r * 0.35)  # the next bed sits off-centre
		y += h
	if r > 0.2:  # a crack down the front
		var a := _r(s, s + 12) * TAU
		var at := p + Vector3(cos(a), 0, sin(a)) * r * 0.82
		b.slab(Vector3(0.015, y * 0.75, 0.02), Transform3D(Basis(Vector3.UP, -a), at + Vector3(0, y * 0.4, 0)), Color("6a6052"), S.PLAIN)


## Phrygana: the low grey-green scrub of Greek rock (thyme, sage, spiny burnet), a tuft or two of dry grass.
static func _phrygana(b: Builder, p: Vector3, s: float, k: int) -> void:
	var greens := [Color("8a9468"), Color("7a8a5a"), Color("9a9a70")]
	for i in 3:
		var o := Vector3(cos(i * 2.1 + k) * 0.08, 0, sin(i * 2.1 + k) * 0.08) * s
		b.card(p + o + Vector3(0, 0.09 * s, 0), Vector2(0.22, 0.18) * s, greens[(i + k) % 3], C.BUSH, Vector3(0, 1, 0.3))
	if k % 2 == 0:
		b.card(p + Vector3(0.12, 0.1, 0.05) * s, Vector2(0.2, 0.2) * s, Color("c9b06a"), C.TUFT, Vector3.UP)
	if k % 3 == 1:  # thyme in flower
		b.card(p + Vector3(-0.05, 0.12, -0.04) * s, Vector2(0.14, 0.1) * s, Color("b88ab8"), C.BLOOM, Vector3.UP)


static func _rock_tone(k: int) -> Color:
	return LICHEN if _r(k, 40) < 0.08 else ROCK_TONES[posmod(k * 7 + int(_r(k, 41) * 5.0), ROCK_TONES.size())]


## A dry-stone field wall along x from x0 to x1 (z = 0): rough rocks heaped without mortar, big ones below,
## smaller ones and the odd upright point on top, an uneven top line, moss and lichen, grass at the foot.
static func _drystone(b: Builder, x0: float, x1: float, s: int, frame := Transform3D()) -> void:
	var k := s * 53 + 1
	var x := x0
	while x < x1 - 0.03:  # the foot: big, flat-ish rocks
		var w := 0.15 + _r(k, 1) * 0.1
		var h := 0.18 + _r(k, 2) * 0.1
		_rock(b, frame, Vector3(minf(x + w * 0.5, x1 - 0.05), h * 0.45, (_r(k, 3) - 0.5) * 0.06), Vector3(w * 1.3, h, 0.22 + _r(k, 4) * 0.06), _rock_tone(k), k)
		x += w
		k += 1
	x = x0 + 0.05
	while x < x1 - 0.05:  # the top: smaller, uneven, some missing, some standing on end
		var w := 0.11 + _r(k, 5) * 0.09
		if _r(k, 6) > 0.12:
			var tall := _r(k, 7) < 0.15
			var h := (0.22 + _r(k, 8) * 0.08) if tall else (0.11 + _r(k, 9) * 0.08)
			var y := 0.2 + _r(k, 10) * 0.06 + h * 0.35
			_rock(b, frame, Vector3(x + w * 0.5, y, (_r(k, 11) - 0.5) * 0.05), Vector3(w * 1.25, h, 0.16 + _r(k, 12) * 0.05), _rock_tone(k + 3), k)
			if _r(k, 13) < 0.4:  # moss cushion on top
				_rock(b, frame, Vector3(x + w * 0.5, y + h * 0.42, 0.0), Vector3(w * 0.9, 0.04, 0.13), MOSS.lightened(_r(k, 14) * 0.18), k + 7)
			elif _r(k, 15) < 0.2:  # moss down the shady side
				_rock(b, frame, Vector3(x + w * 0.5, y - h * 0.2, -0.09), Vector3(w * 0.8, h * 0.8, 0.03), MOSS.darkened(0.12), k + 9)
		x += w
		k += 1
	for i in 2:
		var tx := lerpf(x0, x1, 0.25 + i * 0.5 + (_r(s, i) - 0.5) * 0.2)
		b.card(frame * Vector3(tx, 0.1, 0.14 * (1 if i == 0 else -1)), Vector2(0.26, 0.2), Color("b5ad66"), C.TUFT, Vector3.UP)


## Weathering on a mud-rendered wall face (frame x-y plane, facing +z, w wide, h high): patches where the
## render has flaked off and flat stones show, hairline cracks, a darker stain under the eaves, moss low down.
static func _mud_face(b: Builder, frame: Transform3D, w: float, h: float, s: int, wall := MUD) -> void:
	for i in 2:  # flaked patches
		var c := Vector3((_r(s, 60 + i) - 0.5) * (w - 0.4), 0.25 + _r(s, 62 + i) * (h - 0.45), 0.005)
		b.slab(Vector3(0.24, 0.16, 0.012), Transform3D(frame.basis, frame * c), MUD_DAMP.darkened(0.05), S.PLAIN)
		for j in 3:
			var o := Vector3((j - 1) * 0.075, (_r(s * 3 + j, 64 + i) - 0.5) * 0.06, 0.012)
			b.slab(Vector3(0.065, 0.045, 0.012), Transform3D(frame.basis, frame * (c + o)), ROCK_TONES[(s + i + j) % ROCK_TONES.size()], S.PLAIN)
	for i in 2:  # cracks
		var x := (_r(s, 70 + i) - 0.5) * (w - 0.3)
		var y := h * (0.45 + _r(s, 72 + i) * 0.35)
		for j in 3:
			b.slab(Vector3(0.012, 0.1, 0.008), Transform3D(frame.basis * Basis(Vector3.BACK, (j % 2 - 0.5) * 0.6), frame * Vector3(x + j * 0.025, y - j * 0.085, 0.005)), Color("8a7258"), S.PLAIN)
	b.slab(Vector3(w * 0.9, 0.06, 0.008), Transform3D(frame.basis, frame * Vector3(0, h - 0.05, 0.004)), wall.darkened(0.12), S.PLAIN)  # stain under the eaves
	if _r(s, 74) < 0.7:
		b.slab(Vector3(0.18 + _r(s, 75) * 0.2, 0.06, 0.012), Transform3D(frame.basis, frame * Vector3((_r(s, 76) - 0.5) * w * 0.7, 0.18, 0.026)), MOSS.darkened(0.1), S.PLAIN)


## An old Greek roof of fired clay over a frame: two pitched slabs of tiles, a round ridge capping, antefixes
## along the eaves, beam ends below, moss and a few odd tiles. Ridge along x, at height top; walls w by d.
static func _old_roof(b: Builder, f: Transform3D, w: float, d: float, wall_h: float, rise: float, thatch := false) -> void:
	var ov := 0.16
	var half := d * 0.5
	var a := atan2(rise, half)
	var run := half + ov
	var length := run / cos(a)
	var top := wall_h + rise
	for side in [1, -1]:
		var mid := Vector3(0, top - run * tan(a) * 0.5 + 0.04, side * run * 0.5)
		b.slab(Vector3(w + ov * 2.0, 0.07, length), Transform3D(f.basis * Basis(Vector3.RIGHT, a * side), f * mid), THATCH if thatch else Color("b0583a"), S.THATCH if thatch else S.TILES)
		var eave := Vector3(0, top - run * tan(a), side * run)
		var n := int((w + ov * 2.0) / 0.22)
		for i in n:  # antefixes standing on the eave, beam ends under it
			var x := -w * 0.5 - ov + (i + 0.5) * (w + ov * 2.0) / n
			if not thatch:
				b.slab(Vector3(0.07, 0.09, 0.025), Transform3D(f.basis, f * (eave + Vector3(x, 0.07, side * 0.01))), Color("a84e32"), S.PLAIN)
			if i % 2 == 0:
				b.slab(Vector3(0.06, 0.06, ov), Transform3D(f.basis, f * Vector3(x, wall_h - 0.02, side * (half + ov * 0.4))), WOOD_DARK, S.PLAIN)
		for i in 4:  # moss and odd tiles
			var u := 0.35 + _r(i + side * 7, 50) * 0.55
			var p := Vector3((_r(i + side * 7, 51) - 0.5) * w, top - u * run * tan(a) + 0.08, side * u * run)
			if i < 3:
				_rock(b, f, p, Vector3(0.2 + _r(i, 52) * 0.15, 0.04, 0.16), MOSS.lightened(_r(i, 53) * 0.15), i * 13 + side)
			else:
				b.slab(Vector3(0.14, 0.03, 0.2), Transform3D(f.basis * Basis(Vector3.RIGHT, a * side), f * p), Color("8c4029"), S.PLAIN)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.06
	cap.bottom_radius = 0.06
	cap.height = w + ov * 2.0
	cap.radial_segments = 6
	cap.rings = 1
	b.add(cap, Transform3D(f.basis * Basis(Vector3.BACK, PI / 2), f * Vector3(0, top + 0.05, 0)), THATCH.darkened(0.2) if thatch else ROOF_DARK, S.PLAIN)


## A branch: a tapering cylinder from a to b.
static func _limb(b: Builder, from: Vector3, to: Vector3, r0: float, r1: float, c: Color) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = from.distance_to(to)
	m.radial_segments = 5
	m.rings = 1
	var up := (to - from).normalized()
	var axis := Vector3.UP.cross(up)
	var basis := Basis() if axis.length() < 0.001 else Basis(axis.normalized(), Vector3.UP.angle_to(up))
	b.add(m, Transform3D(basis, (from + to) * 0.5), c, S.PLANKS if r0 > 0.05 else S.PLAIN)  # thin twigs: plain (see _drystone)


## An old olive tree; s = 1 is one as tall as a man and a half.
static func _olive_tree(b: Builder, pos: Vector3, s: float) -> void:
	Trees.into(b, "olive", int(pos.x < 0.0), pos, s)


## A barrel with its staves and hoops, full of olives.
static func _olive_barrel(b: Builder, pos: Vector3, s: float) -> void:
	b.cyl(0.13 * s, 0.32 * s, pos, WOOD, 0.12 * s, 10, S.PLAIN)
	for yy in [0.05, 0.26]:
		b.cyl(0.135 * s, 0.025 * s, pos + Vector3(0, yy * s, 0), Color("4a4038"), -1.0, 10, S.PLAIN)
	for i in 9:
		var a := i * 2.4
		var r := 0.03 + _r(i, 20) * 0.07
		b.ball(0.028 * s, pos + Vector3(cos(a) * r, 0.33, sin(a) * r) * s, Color("3a3040") if i % 3 else Color("5a6a2e"), 1.0, 4, S.PLAIN)


static func _basket(b: Builder, p: Vector3) -> void:
	b.cyl(0.11, 0.1, p, Color("b08a50"), 0.13, 8, S.PLAIN)
	b.cyl(0.135, 0.02, p + Vector3(0, 0.09, 0), Color("8f6c3c"), -1.0, 8, S.PLAIN)
	for i in 5:
		b.ball(0.025, p + Vector3(cos(i * 1.3) * 0.05, 0.11, sin(i * 1.3) * 0.05), Color("3a3040") if i % 2 else Color("5a6a2e"), 1.0, 4, S.PLAIN)


static func _wheel_stone() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.14
	m.bottom_radius = 0.14
	m.height = 0.09
	m.radial_segments = 9
	m.rings = 1
	return m


static func _temple(b: Builder) -> void:
	b.box(Vector3(5.6, 0.25, 2.6), Vector3(0, 0, 0), Color("ddd7c9"), 0.0, S.STONE)  # stylobate
	b.box(Vector3(5.4, 0.15, 2.4), Vector3(0, 0.25, 0), MARBLE)
	for i in 3:  # steps up to the door
		b.box(Vector3(1.4, 0.13, 0.25), Vector3(0, i * 0.13, 1.42 - i * 0.12), Color("e2dccf"), 0.0, S.PLAIN)
	_walls(b, Vector3(4.2, 1.6, 1.3), Vector3(0, 0.4, 0), Color("ebe5d8"))  # cella, its stucco weathered
	b.box(Vector3(0.7, 1.1, 0.05), Vector3(0, 0.4, 0.66), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(0.9, 0.12, 0.12), Vector3(0, 1.5, 0.66), MARBLE, 0.0, S.PLAIN)
	for z in [-1.0, 1.0]:
		b.columns(Vector3(-2.5, 0.4, z), Vector3(2.5, 0.4, z), 8, 1.7)
	b.box(Vector3(5.4, 0.3, 2.4), Vector3(0, 2.1, 0), MARBLE)
	for i in 12:  # triglyphs along the frieze
		for z in [-1.21, 1.21]:
			b.box(Vector3(0.12, 0.2, 0.02), Vector3(-2.45 + i * 0.445, 2.15, z), Color("8a8478"), 0.0, S.PLAIN)
	_gable(b, Vector3(5.4, 0.7, 2.4), Vector3(0, 2.4, 0), ROOF, 0.1)
	b.ball(0.22, Vector3(0, 0.4, 1.9), Color("8a7a6a"), 0.5, 8, S.PLAIN)  # an altar stone with a fire
	b.box(Vector3(0.5, 0.35, 0.35), Vector3(0, 0.0, 1.9), Color("d9cfae"), 0.0, S.PLAIN)
	b.ball(0.1, Vector3(0, 0.42, 1.9), Color("e8a040"), 1.2, 5, S.PLAIN)
	for x in [-2.2, 2.3]:
		_amphora(b, Vector3(x, 0.4, 1.0), 1.1)
	for i in 6:  # moss and grass in the joints of the stylobate
		_rock(b, Transform3D(), Vector3(-2.6 + i * 1.05, 0.02, 1.32 * (1 if i % 2 else -1)), Vector3(0.25, 0.06, 0.1), MOSS.darkened(0.1), 140 + i)
	_cypress(b, Vector3(-2.9, 0, -1.4), 1.9)
	_cypress(b, Vector3(2.9, 0, -1.3), 1.6)
	_tufts(b, [Vector3(-2.9, 0, 1.3), Vector3(2.9, 0, 1.4), Vector3(1.2, 0, 1.45)])
	b.spot = Vector3(0.0, 0.4, 1.5)


static func _agora(b: Builder) -> void:
	var awnings := [ROOF, Color("5f7fa8"), Color("6d8a3a"), Color("c9a03a")]
	for i in 4:
		var x := -1.8 + i * 1.2
		b.box(Vector3(0.05, 0.9, 0.05), Vector3(x - 0.4, 0, 0.2), WOOD, 0.0, S.PLAIN)
		b.box(Vector3(0.05, 0.9, 0.05), Vector3(x + 0.4, 0, 0.2), WOOD, 0.0, S.PLAIN)
		b.slab(Vector3(0.95, 0.04, 0.85), Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(x, 0.92, -0.05)), awnings[i], S.PLAIN)  # cloth awning
		for k in 4:  # its scalloped edge
			b.box(Vector3(0.2, 0.08, 0.02), Vector3(x - 0.33 + k * 0.22, 0.84, 0.37), awnings[i].darkened(0.1), 0.0, S.PLAIN)
		b.box(Vector3(0.8, 0.4, 0.4), Vector3(x, 0, -0.1), Color("c9a77a"), 0.0, S.PLAIN)  # the counter
		match i:  # the stall's wares
			0:
				for k in 3:
					_amphora(b, Vector3(x - 0.25 + k * 0.25, 0.4, -0.1), 0.6)
			1:
				for k in 3:
					b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - 0.05, 0.46 + k * 0.05, -0.2 + k * 0.1)), [Color("5f7fa8"), Color("ebe3cc"), Color("8e3b6e")][k], S.PLAIN)
			2:
				for k in 3:
					_basket(b, Vector3(x - 0.25 + k * 0.25, 0.4, -0.1))
			3:
				for k in 5:
					b.ball(0.06, Vector3(x - 0.25 + k * 0.12, 0.45, -0.1), Color("c98a4a"), 0.6, 6, S.PLAIN)
		_crate(b, Vector3(x + 0.25, 0, 0.45), i * 0.3)
		_sack(b, Vector3(x - 0.3, 0, 0.5))
	b.cyl(0.5, 0.25, Vector3(0, 0, 1.0), Color("ddd7c9"), -1, 12, S.PLAIN)  # fountain basin
	b.cyl(0.42, 0.02, Vector3(0, 0.25, 1.0), Color("5aa0c8"), -1, 12, S.PLAIN)
	b.cyl(0.08, 0.6, Vector3(0, 0, 1.0), MARBLE, 0.06, 8, S.PLAIN)
	b.cyl(0.18, 0.08, Vector3(0, 0.6, 1.0), MARBLE, 0.12, 8, S.PLAIN)
	for i in 6:
		_rock(b, Transform3D(), Vector3(cos(i) * 0.5, 0.03, 1.0 + sin(i) * 0.5), Vector3(0.14, 0.05, 0.1), MOSS.darkened(0.05), 150 + i)
	_olive_tree(b, Vector3(-2.3, 0, 1.0), 0.9)
	_pot(b, Vector3(1.5, 0, 1.1), FLOWERS[0])
	_pot(b, Vector3(1.75, 0, 1.0), FLOWERS[3])
	b.spot = Vector3(0.6, 0, 0.8)


static func _bathhouse(b: Builder) -> void:
	_walls(b, Vector3(5.6, 1.3, 2.4), Vector3(0, 0, -0.2), Color("ebe5d8"))
	b.ball(1.0, Vector3(0, 1.3, -0.2), Color("d8d2c6"), 0.7, 12, S.PLASTER)  # dome
	b.cyl(0.18, 0.15, Vector3(0, 1.98, -0.2), Color("c8c2b6"), 0.14, 8, S.PLAIN)  # its lantern
	for i in 5:
		_rock(b, Transform3D(), Vector3(cos(i * 1.3) * 0.75, 1.55, -0.2 + sin(i * 1.3) * 0.75), Vector3(0.2, 0.04, 0.14), MOSS.lightened(i * 0.03), 160 + i)
	b.columns(Vector3(-2.6, 0, 1.15), Vector3(2.6, 0, 1.15), 7, 1.3)
	b.box(Vector3(5.6, 0.2, 0.4), Vector3(0, 1.3, 1.1), Color("ddd7c9"))
	b.slab(Vector3(5.7, 0.05, 0.5), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 1.55, 1.05)), ROOF, S.TILES)
	b.box(Vector3(1.6, 0.12, 0.8), Vector3(-1.6, 0, 1.4), Color("ddd7c9"), 0.0, S.PLAIN)  # pool and its kerb
	b.box(Vector3(1.45, 0.02, 0.65), Vector3(-1.6, 0.12, 1.4), Color("4aa0c8"), 0.0, S.PLAIN)
	for i in 3:  # oil jars, towels drying
		_amphora(b, Vector3(0.6 + i * 0.25, 0, 1.5), 0.8)
	_laundry(b, Vector3(1.6, 0, 1.55), Vector3(2.6, 0, 1.55))
	_woodpile(b, Vector3(2.4, 0, -1.55), 3, 5)  # wood for the furnace under the hot room
	b.spot = Vector3(0.6, 0, 1.4)


static func _gymnasium(b: Builder) -> void:
	b.box(Vector3(6.0, 0.15, 2.4), Vector3(0, 0, -0.1), Color("d9c9a0"))  # sand court
	_walls(b, Vector3(6.0, 1.5, 0.2), Vector3(0, 0, -1.4), Color("ebe5d8"))  # the back wall of the colonnade
	b.columns(Vector3(-2.8, 0, -1.1), Vector3(2.8, 0, -1.1), 9, 1.5)
	b.box(Vector3(6.0, 0.25, 0.6), Vector3(0, 1.5, -1.2), MARBLE)
	_gable(b, Vector3(6.0, 0.35, 0.6), Vector3(0, 1.75, -1.2), ROOF, 0.1)
	b.box(Vector3(0.5, 0.4, 0.5), Vector3(2.2, 0, 0.6), MARBLE)
	b.cyl(0.13, 0.9, Vector3(2.2, 0.4, 0.6), MARBLE, 0.1, 6)  # statue of an athlete
	b.ball(0.13, Vector3(2.2, 1.4, 0.6), MARBLE)
	for i in 3:  # a discus, jumping weights, a javelin rack
		b.cyl(0.08, 0.02, Vector3(-1.5 + i * 0.3, 0.16, 0.5), Color("8a7a5a"), -1.0, 8, S.PLAIN)
	for i in 4:
		b.slab(Vector3(0.02, 1.1, 0.02), Transform3D(Basis(Vector3.FORWARD, 0.15), Vector3(-2.5 + i * 0.08, 0.55, -0.75)), WOOD, S.PLAIN)
	for i in 4:  # benches and oil jars along the wall
		b.box(Vector3(0.6, 0.2, 0.2), Vector3(-2.2 + i * 1.3, 0.15, -0.95), Color("d9cfae"), 0.0, S.PLAIN)
		_amphora(b, Vector3(-1.75 + i * 1.3, 0.15, -0.95), 0.7)
	for i in 6:  # footprints raked in the sand
		b.box(Vector3(0.5, 0.005, 0.03), Vector3(-1.2 + (i % 3) * 0.5, 0.15, 0.0 + (i / 3) * 0.3), Color("cdbc92"), 0.3, S.PLAIN)
	_cypress(b, Vector3(-3.1, 0, 0.9), 1.7)
	_tufts(b, [Vector3(-3.0, 0, 1.2), Vector3(3.0, 0, 1.1), Vector3(3.0, 0, -0.5)])
	b.spot = Vector3(-0.5, 0.15, 0.4)


static func _shipwright(b: Builder) -> void:
	_walls(b, Vector3(1.6, 1.1, 1.4), Vector3(-1.5, 0, -0.3), MUD)
	_gable(b, Vector3(1.6, 0.5, 1.4), Vector3(-1.5, 1.1, -0.3), ROOF, 0.12)
	b.box(Vector3(0.36, 0.6, 0.05), Vector3(-1.5, 0, 0.42), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.55, 0.09, 0.12), Vector3(-1.5, 0.62, 0.44), WOOD_DARK, 0.0, S.PLAIN)
	for x in [-0.4, 2.2]:
		b.box(Vector3(0.1, 1.6, 0.1), Vector3(x, 0, -0.2), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(2.8, 0.1, 0.1), Vector3(0.9, 1.6, -0.2), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(0.015, 0.9, 0.015), Vector3(0.9, 0.7, -0.2), Color("d8c79a"), 0.0, S.PLAIN)  # a rope down to the hull
	for i in 5:  # the slipway's sleepers
		b.box(Vector3(0.12, 0.08, 0.9), Vector3(-0.2 + i * 0.55, 0, 0.3), WOOD_DARK, 0.0, S.PLAIN)
	_hull(b, Vector3(0.9, 0.15, 0.3), 2.4)  # trireme on the slip
	for i in 4:  # its ribs, not yet planked at the stern
		b.slab(Vector3(0.04, 0.4, 0.7), Transform3D(Basis(), Vector3(-0.15 + i * 0.12, 0.5, 0.3)), Color("9a7048"), S.PLAIN)
	for i in 4:  # planks stacked to season
		b.box(Vector3(1.0, 0.04, 0.12), Vector3(-1.3, i * 0.045, 0.9 + (i % 2) * 0.02), Color("a07850").lightened(i * 0.04), 0.0, S.PLAIN)
	_woodpile(b, Vector3(2.4, 0, 0.9), 2, 4)
	_tub(b, Vector3(-0.5, 0, 1.0), 0.15, Color("2a2420"))  # pitch
	_tool(b, Vector3(1.9, 0, 1.1), -0.3, Color("6a6a68"), Vector3(0.1, 0.07, 0.03))
	_tufts(b, [Vector3(-2.3, 0, 0.8), Vector3(2.6, 0, -0.6)])
	b.spot = Vector3(0.6, 0, 1.0)


static func _hull(b: Builder, pos: Vector3, length: float) -> void:
	b.box(Vector3(length, 0.3, 0.6), pos, Color("6e4a2e"), 0.0, S.PLAIN)
	b.box(Vector3(length * 0.9, 0.12, 0.66), pos + Vector3(0, 0.3, 0), Color("8a6040"), 0.0, S.PLAIN)
	b.box(Vector3(length * 0.95, 0.04, 0.62), pos + Vector3(0, 0.12, 0), Color("c9b48a"), 0.0, S.PLAIN)  # a painted band
	for i in 2:  # eyes on the bow
		b.ball(0.05, pos + Vector3(length * 0.42, 0.18, (i - 0.5) * 0.62), MARBLE, 1.0, 5, S.PLAIN)
	b.box(Vector3(0.4, 0.2, 0.3), pos + Vector3(length * 0.55, 0.05, 0), Color("8a7f6a"), 0.0, S.PLAIN)  # ram


static func _architects(b: Builder) -> void:
	_walls(b, Vector3(3.2, 1.4, 1.6), Vector3(-0.2, 0, -0.4), WALL)
	_gable(b, Vector3(3.2, 0.6, 1.6), Vector3(-0.2, 1.4, -0.4), ROOF, 0.12)
	b.columns(Vector3(-1.6, 0, 0.6), Vector3(1.2, 0, 0.6), 5, 1.4)
	b.box(Vector3(3.2, 0.12, 0.6), Vector3(-0.2, 1.4, 0.45), ROOF_DARK)
	b.box(Vector3(0.45, 0.9, 0.05), Vector3(-0.2, 0, 0.41), WOOD_DARK, 0.0, S.PLAIN)
	for x in [-1.1, 0.7]:
		b.box(Vector3(0.3, 0.35, 0.05), Vector3(x, 0.5, 0.41), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(0.6, 0.5, 0.4), Vector3(1.6, 0, 0.8), WOOD, 0.0, S.PLAIN)  # drawing table
	b.box(Vector3(0.5, 0.02, 0.35), Vector3(1.6, 0.5, 0.8), Color("e9d9b0"), 0.0, S.PLAIN)
	for i in 3:  # a column drum, a capital and a block waiting for the masons
		b.cyl(0.18, 0.3, Vector3(-1.9 + i * 0.5, 0, 1.0), MARBLE, 0.18, 10, S.PLAIN)
	b.box(Vector3(0.45, 0.12, 0.45), Vector3(-0.9, 0, 1.1), MARBLE, 0.3, S.PLAIN)
	_rock(b, Transform3D(), Vector3(0.6, 0.12, 1.1), Vector3(0.4, 0.24, 0.3), Color("d9cfae"), 170)
	for i in 3:  # scroll racks
		b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.5, 0.6, 0.5)), Vector3(1.6, 0.55 + i * 0.03, 0.7 + i * 0.06)), Color("e9d9b0"), S.PLAIN)
	_pot(b, Vector3(-1.9, 0, 0.3), FLOWERS[1])
	_tufts(b, [Vector3(-2.0, 0, -1.3), Vector3(1.9, 0, -1.3)])
	b.spot = Vector3(1.6, 0, 1.25)


# --- the Jade isles ---------------------------------------------------------------

## Tiled roof with eaves that turn up at the corners, turned by yaw about pos. Moss on the tiles.
static func _east_roof(b: Builder, size: Vector3, pos: Vector3, c := EAST_ROOF, yaw := 0.0) -> void:
	var r := Basis(Vector3.UP, yaw)
	b.box(Vector3(size.x + 0.3, 0.06, size.z + 0.3), pos, c.darkened(0.15), yaw, S.PLAIN)
	b.roof(Vector3(size.x + 0.1, size.y, size.z + 0.1), pos + Vector3(0, 0.06, 0), c, yaw)
	for sx in [-1, 1]:
		for sz in [-1, 1]:  # the upturned corners
			b.slab(Vector3(0.16, 0.05, 0.1), Transform3D(r * Basis(Vector3.BACK, sx * 0.5), pos + r * Vector3(sx * (size.x * 0.5 + 0.16), 0.1, sz * (size.z * 0.5 + 0.12))), c.darkened(0.15), S.PLAIN)
	b.box(Vector3(size.x + 0.2, 0.06, 0.08), pos + Vector3(0, size.y + 0.04, 0), c.darkened(0.25), yaw, S.PLAIN)  # ridge
	for sx in [-1, 1]:  # ridge-end ornaments
		b.slab(Vector3(0.08, 0.12, 0.06), Transform3D(r * Basis(Vector3.BACK, sx * 0.4), pos + r * Vector3(sx * (size.x * 0.5 + 0.08), size.y + 0.1, 0)), c.darkened(0.3), S.PLAIN)
	var s := int(absf(pos.x * 7.0 + pos.z * 11.0) * 10.0)
	for i in 3:
		var u := 0.3 + _r(s + i, 54) * 0.5
		_rock(b, Transform3D(), pos + r * Vector3((_r(s + i, 55) - 0.5) * size.x, size.y * (1.0 - u) + 0.08, (1 if i % 2 else -1) * u * size.z * 0.5), Vector3(0.18, 0.04, 0.14), MOSS.lightened(_r(s + i, 56) * 0.15), s + i)


static func _jadehouse(b: Builder, tier: int) -> void:
	match tier:
		11:
			_walls(b, Vector3(1.5, 0.85, 1.2), Vector3(0, 0, -0.2), Color("b08a5a"))
			b.roof(Vector3(1.7, 0.55, 1.4), Vector3(0, 0.85, -0.2), Color("c9a86a"))
			b.box(Vector3(0.3, 0.55, 0.05), Vector3(0.25, 0, 0.42), DOOR)
		12:
			_walls(b, Vector3(1.6, 1.0, 1.3), Vector3(0, 0, -0.2), EAST_WALL)
			_east_roof(b, Vector3(1.6, 0.5, 1.3), Vector3(0, 1.0, -0.2))
			b.box(Vector3(0.34, 0.6, 0.05), Vector3(0, 0, 0.47), EAST_RED)
			for x in [-0.8, 0.8]:
				b.box(Vector3(0.1, 1.0, 0.1), Vector3(x, 0, 0.45), EAST_RED)
		_:
			b.box(Vector3(2.0, 0.15, 1.7), Vector3(0, 0, -0.2), STONE)
			_walls(b, Vector3(1.8, 1.0, 1.3), Vector3(0, 0.15, -0.25), EAST_WALL)
			for x in [-0.85, -0.3, 0.3, 0.85]:
				b.box(Vector3(0.1, 1.0, 0.1), Vector3(x, 0.15, 0.45), EAST_RED)
			_east_roof(b, Vector3(1.8, 0.35, 1.4), Vector3(0, 1.15, -0.25))
			_walls(b, Vector3(1.2, 0.7, 1.0), Vector3(0, 1.56, -0.25), EAST_WALL)
			_east_roof(b, Vector3(1.2, 0.4, 1.0), Vector3(0, 2.26, -0.25))
			b.ball(0.28, Vector3(-0.85, 0.3, 0.85), Color("c46a8a"), 0.9)  # flowering tree
	_pot(b, Vector3(0.55, 0, 0.6), FLOWERS[tier % 4])
	b.cyl(0.07, 0.16, Vector3(-0.45, 0.62, 0.55), Color("d9432e"), 0.05, 6, S.PLAIN)  # a paper lantern
	_tub(b, Vector3(-0.85, 0, 0.75), 0.15, Color("6a90a0"))
	_tufts(b, [Vector3(-1.0, 0, 0.9), Vector3(1.0, 0, 0.85), Vector3(0.9, 0, -1.0)])
	b.spot = Vector3(0.75, 0, 0.6)


static func _shrine(b: Builder) -> void:
	b.box(Vector3(4.2, 0.2, 2.4), Vector3(0, 0, 0), STONE)
	var w := 1.6
	var y := 0.2
	for level in 3:
		_walls(b, Vector3(w, 0.7, w), Vector3(0.6, y, -0.2), EAST_WALL if level == 0 else EAST_RED)
		_east_roof(b, Vector3(w, 0.25, w), Vector3(0.6, y + 0.7, -0.2))
		y += 0.98
		w *= 0.72
	b.cyl(0.04, 0.5, Vector3(0.6, y, -0.2), Color("c9a03a"), 0.0, 6)  # finial
	for x in [-1.9, -0.9]:  # gate
		b.box(Vector3(0.14, 1.4, 0.14), Vector3(x, 0.2, 0.7), EAST_RED)
	b.box(Vector3(1.4, 0.12, 0.2), Vector3(-1.4, 1.6, 0.7), EAST_ROOF)
	b.cyl(0.18, 0.4, Vector3(-1.4, 0.2, -0.5), Color("5a5a5a"), 0.12, 8)  # incense burner
	b.ball(0.15, Vector3(-1.4, 1.0, -0.5), Color(0.85, 0.85, 0.85), 0.8)
	for i in 4:  # stone lanterns and moss along the platform
		var lp := Vector3(-1.9 + i * 1.25, 0.2, 1.05)
		b.box(Vector3(0.14, 0.3, 0.14), lp, Color("a8a49a"), 0.0, S.PLAIN)
		b.box(Vector3(0.22, 0.05, 0.22), lp + Vector3(0, 0.3, 0), Color("8a8478"), 0.0, S.PLAIN)
		_rock(b, Transform3D(), Vector3(-1.8 + i * 1.2, 0.18, -1.15), Vector3(0.25, 0.06, 0.1), MOSS.darkened(0.1), 190 + i)
	_tree(b, Vector3(1.7, 0.2, 0.75), 0.6, Color("c46a8a"), C.LEAF, 6)  # a flowering plum
	b.spot = Vector3(-1.4, 0.2, 0.1)








# --- nature, crops and animals -------------------------------------------------

## Plants, crops, rocks and animals scattered over the terrain (one mesh per kind, drawn many times).
## Kinds with a white base colour (tuft, bloom) are tinted per instance by the terrain.
static func decor(kind: String) -> ArrayMesh:
	if kind in ["tree", "olive"]:  # for the pictures in the build menu; those on the land come from Trees
		return Trees.mesh("pine", 3) if kind == "tree" else Trees.mesh("olive", 0)
	var key := "decor_" + kind
	if not _cache.has(key):
		var b := Builder.new()
		match kind:
			"tuft":
				b.card(Vector3(0, 0.14, 0), Vector2(0.4, 0.34), Color.WHITE, C.TUFT, Vector3.UP)
			"bloom":
				b.card(Vector3(0, 0.16, 0), Vector2(0.34, 0.28), Color.WHITE, C.BLOOM, Vector3.UP)
			"clump":  # tall dry grass
				b.card(Vector3(0, 0.3, 0), Vector2(0.75, 0.66), Color.WHITE, C.CLUMP, Vector3(-0.2, 1, 0.3))
				b.card(Vector3(0.28, 0.22, 0.12), Vector2(0.56, 0.48), Color.WHITE, C.CLUMP, Vector3(-0.2, 1, 0.3))
			"broom":  # Spanish broom, golden in flower
				b.card(Vector3(0, 0.42, 0), Vector2(1.0, 0.95), Color.WHITE, C.BROOM, Vector3(-0.3, 1, 0.4))
				b.card(Vector3(0.36, 0.3, 0.16), Vector2(0.72, 0.68), Color.WHITE, C.BROOM, Vector3(-0.3, 1, 0.4))
			"scrub":  # evergreen maquis: mastic, kermes oak, arbutus
				b.card(Vector3(0, 0.42, 0), Vector2(1.06, 0.98), Color.WHITE, C.SCRUB, Vector3(-0.3, 1, 0.4))
				b.card(Vector3(-0.4, 0.28, 0.14), Vector2(0.74, 0.66), Color.WHITE, C.SCRUB, Vector3(-0.3, 1, 0.4))
			"oleander":
				b.card(Vector3(0, 0.46, 0), Vector2(1.0, 1.0), Color.WHITE, C.OLEANDER, Vector3(-0.3, 1, 0.4))
				b.card(Vector3(0.34, 0.34, -0.12), Vector2(0.8, 0.8), Color.WHITE, C.OLEANDER, Vector3(-0.3, 1, 0.4))
			"reeds":
				b.card(Vector3(0, 0.42, 0), Vector2(0.85, 0.98), Color.WHITE, C.REED, Vector3(0, 1, 0.3))
				b.card(Vector3(0.36, 0.32, 0.14), Vector2(0.7, 0.8), Color.WHITE, C.REED, Vector3(0, 1, 0.3))
			"thyme":
				b.card(Vector3(0, 0.1, 0), Vector2(0.62, 0.56), Color.WHITE, C.THYME, Vector3(-0.2, 1, 0.3))
			"drywall0", "drywall1", "drywall2", "drywall3":  # a short piece of wall, so it can follow a curve
				_drystone(b, -0.28, 0.28, int(kind.right(1)))
			"gate":  # stone gateposts, a plank gate with a brace
				for x in [-0.27, 0.27]:  # rough standing stones as posts, mossy on top
					_rock(b, Transform3D(), Vector3(x, 0.22, 0), Vector3(0.14, 0.5, 0.15), Color("b3a48a"), 3 if x < 0 else 5)
					_rock(b, Transform3D(), Vector3(x, 0.45, 0), Vector3(0.1, 0.04, 0.1), MOSS, 7)
				for yy in [0.1, 0.29]:
					b.box(Vector3(0.43, 0.045, 0.025), Vector3(0, yy, 0), WOOD, 0.0, S.PLAIN)
				for i in 5:
					b.box(Vector3(0.06, 0.3, 0.02), Vector3(-0.17 + i * 0.085, 0.05, 0.02), WOOD.lightened(0.06 * (i % 2)), 0.0, S.PLAIN)
				b.slab(Vector3(0.45, 0.035, 0.02), Transform3D(Basis(Vector3.BACK, 0.42), Vector3(0, 0.22, -0.015)), WOOD_DARK, S.PLAIN)
				for yy in [0.12, 0.31]:
					b.box(Vector3(0.05, 0.03, 0.035), Vector3(-0.21, yy, 0.0), Color("4a4a48"), 0.0, S.PLAIN)  # hinges
			"vine":  # a row of vines on stakes, with grapes
				for x in [-0.6, 0.0, 0.6]:
					b.box(Vector3(0.04, 0.48, 0.04), Vector3(x, 0, 0), WOOD, 0.0, S.PLANKS)
				b.box(Vector3(1.3, 0.02, 0.02), Vector3(0, 0.42, 0), WOOD, 0.0, S.PLAIN)
				for i in 6:
					b.card(Vector3(-0.55 + i * 0.22, 0.32, 0), Vector2(0.3, 0.34), LEAF if i % 2 else Color("6f9447"), C.LEAF, Vector3(0, 1, 0.4))
				for x in [-0.42, 0.04, 0.46]:
					b.ball(0.045, Vector3(x, 0.18, 0.08), Color("5b3a6a"), 1.4, 5, S.PLAIN)
			"wheat":  # a piece of a sown row of ripe wheat: thin straw stalks, each with a heavy bearded ear nodding at the top
				for i in 17:
					var x := -0.26 + i * 0.032 + (_r(i, 81) - 0.5) * 0.03
					var z := (0.05 if i % 2 else -0.05) + (_r(i, 82) - 0.5) * 0.05
					var tall := 0.36 + _r(i, 83) * 0.14
					var lean := Basis(Vector3.BACK, (_r(i, 84) - 0.5) * 0.25) * Basis(Vector3.RIGHT, (_r(i, 85) - 0.5) * 0.25)
					var straw := Color("c9a34e").darkened(_r(i, 86) * 0.15)
					b.slab(Vector3(0.016, tall, 0.016), Transform3D(lean, Vector3(x, 0, z) + lean * Vector3(0, tall * 0.5, 0)), straw, S.PLAIN)
					var top := Vector3(x, 0, z) + lean * Vector3(0, tall, 0)
					var nod := lean * Basis(Vector3.RIGHT, 0.35)  # the ear bends over with its weight
					b.slab(Vector3(0.036, 0.11, 0.03), Transform3D(nod, top + nod * Vector3(0, 0.05, 0)), Color("e2bb55").lightened(_r(i, 87) * 0.12), S.PLAIN)
					b.slab(Vector3(0.008, 0.07, 0.008), Transform3D(nod, top + nod * Vector3(0, 0.13, 0)), Color("ecd28a"), S.PLAIN)  # the awns
				for i in 2:  # a few green-gold leaves low down
					b.slab(Vector3(0.05, 0.1, 0.008), Transform3D(Basis(Vector3.UP, _r(i, 88) * 3.0) * Basis(Vector3.BACK, 0.5), Vector3(-0.12 + i * 0.24, 0.05, 0)), Color("a8a048"), S.PLAIN)
			"flax":
				for i in 2:
					b.card(Vector3(-0.1 + i * 0.2, 0.2, 0), Vector2(0.3, 0.4), Color("7f9a58"), C.TUFT, Vector3.UP)
				b.card(Vector3(0, 0.34, 0.02), Vector2(0.3, 0.2), Color("8fa8e0"), C.BLOOM, Vector3.UP)
			"block":
				b.box(Vector3(0.45, 0.3, 0.35), Vector3.ZERO, Color("e8e3d8"), 0.0, S.MARBLE)
			"clay":
				b.ball(0.3, Vector3.ZERO, Color("9a6235"), 0.5, 6, S.DIRT)
			"sheep":
				b.box(Vector3(0.45, 0.25, 0.28), Vector3(0, 0.15, 0), Color("f2efe6"), 0.0, S.LEAVES)
				b.box(Vector3(0.14, 0.14, 0.14), Vector3(0.28, 0.3, 0), Color("3b3028"), 0.0, S.PLAIN)
				for p in [Vector3(-0.15, 0, -0.08), Vector3(0.15, 0, 0.08)]:
					b.box(Vector3(0.05, 0.15, 0.05), p, Color("3b3028"), 0.0, S.PLAIN)
			"goat":
				b.box(Vector3(0.42, 0.22, 0.2), Vector3(0, 0.18, 0), Color("a87a4a"), 0.0, S.PLAIN)
				b.box(Vector3(0.12, 0.14, 0.12), Vector3(0.26, 0.34, 0), Color("8a5e34"), 0.0, S.PLAIN)
				b.box(Vector3(0.03, 0.1, 0.03), Vector3(0.25, 0.48, 0.03), Color("e8e0c8"), 0.0, S.PLAIN)
				for p in [Vector3(-0.14, 0, -0.06), Vector3(0.14, 0, 0.06)]:
					b.box(Vector3(0.05, 0.18, 0.05), p, Color("6b4a2b"), 0.0, S.PLAIN)
			"rice":
				b.card(Vector3(0, 0.16, 0), Vector2(0.34, 0.34), Color("8cc05a"), C.TUFT, Vector3.UP)
			"bamboo":
				for p in [Vector3(-0.15, 0, 0), Vector3(0.12, 0, 0.1), Vector3(0.02, 0, -0.15)]:
					b.cyl(0.04, 1.4, p, Color("7fae4a"), -1, 5, S.PLAIN)
					b.card(p + Vector3(0, 1.3, 0), Vector2(0.4, 0.4), Color("5f9a3a"), C.LEAF, Vector3.UP)
			"herb":
				b.card(Vector3(0, 0.12, 0), Vector2(0.3, 0.26), Color("5f8f3a"), C.BUSH, Vector3.UP)
				b.card(Vector3(0, 0.16, 0.01), Vector2(0.26, 0.2), Color("c0503a"), C.BLOOM, Vector3.UP)
			"lacquertree":
				_tree(b, Vector3.ZERO, 0.5, Color("6a7a3a"), C.LEAF, 7)
			"mulberry":
				_bush(b, Vector3.ZERO, 1.0, Color("5f8f3a"))
				b.ball(0.04, Vector3(0.12, 0.25, 0.1), Color("3a1a3a"), 1.0, 4, S.PLAIN)
		_cache[key] = b.commit()
	return _cache[key]


## The trireme, bow pointing along +x.
## Ships by kind: trade trireme, war trireme (red sail, shields), pirates (black sail), the Kraken.
static func ship(kind: String) -> ArrayMesh:
	if _cache.has("ship_" + kind):
		return _cache["ship_" + kind]
	var b := Builder.new()
	if kind == "kraken":
		var skin := Color("6a3f6e")
		b.ball(1.5, Vector3(0, 0.4, 0), skin, 1.25, 12)
		for e in [-1, 1]:
			b.ball(0.28, Vector3(1.25, 0.9, e * 0.55), Color("e9d36a"), 1.0, 8)
			b.ball(0.14, Vector3(1.48, 0.95, e * 0.55), Color("1e1a1a"), 1.0, 6)
		for i in 7:  # tentacles arching out of the water
			var a := i * TAU / 7.0 + 0.5
			var dir := Vector3(cos(a), 0, sin(a))
			for j in 9:
				var f := j / 8.0
				b.ball(0.42 - f * 0.28, dir * (1.4 + f * 3.0) + Vector3(0, sin(f * PI) * 2.2, 0), skin.lightened(f * 0.15), 1.0, 8)
	elif kind == "gaulos":
		_gaulos(b)
	else:
		var hull: Color = {"trade": Color("6e4a2e"), "warship": Color("5a3a26"), "pirate": Color("2e2a2a"), "raider": Color("3a2e26")}[kind]
		var sail: Color = {"trade": Color("f2ead6"), "warship": Color("b8432e"), "pirate": Color("26221f"), "raider": Color("6a2a22")}[kind]
		var stripe: Color = {"trade": ROOF, "warship": Color("e9d9b0"), "pirate": Color("a8322a"), "raider": Color("1e1a18")}[kind]
		var length := 3.4 if kind == "warship" else 3.0
		b.box(Vector3(length, 0.3, 0.6), Vector3(0, -0.15, 0), hull)
		b.box(Vector3(length * 0.9, 0.12, 0.66), Vector3(0, 0.15, 0), hull.lightened(0.2))
		b.box(Vector3(0.5, 0.2, 0.3), Vector3(length * 0.55, -0.1, 0), Color("b08a3a") if kind == "warship" else Color("8a7f6a"))  # ram
		b.box(Vector3(0.08, 1.8, 0.08), Vector3(0, 0.25, 0), WOOD)
		b.box(Vector3(0.05, 1.0, 1.2), Vector3(0.05, 0.85, 0), sail)
		b.box(Vector3(0.06, 0.15, 1.22), Vector3(0.06, 1.3, 0), stripe)
		for i in 6:
			for side in [-1, 1]:
				b.box(Vector3(0.05, 0.04, 0.6), Vector3(-1.0 + i * 0.35, 0.05, side * 0.55), Color("c9a06a"))
				if kind == "warship":
					b.cyl(0.13, 0.04, Vector3(-0.9 + i * 0.35, 0.3, side * 0.34), Color("c9a03a") if i % 2 else Color("b8432e"), 0.13, 8)
		b.box(Vector3(0.3, 0.5, 0.3), Vector3(-length * 0.47, 0.15, 0), hull.lightened(0.15))  # stern
		if kind in ["pirate", "raider"]:
			b.box(Vector3(0.02, 0.3, 0.4), Vector3(0, 1.9, 0), Color("1e1a1a"))  # flag
	_cache["ship_" + kind] = b.commit()
	return _cache["ship_" + kind]


## The gaulos, the round merchant ship: a deep tubby hull with no oars, a stern curling up into a goose neck, a
## low prow, one broad square sail with brails, two steering oars at the stern, amphorae and bales on deck.
static func _gaulos(b: Builder) -> void:
	var hull := Color("7a5232")
	var L := 3.3
	for k in 7:  # the hull in slices: fat amidships, rising at both ends
		var x := -L * 0.5 + (k + 0.5) * L / 7.0
		var f := 1.0 - pow(absf(x) / (L * 0.5), 2.0)
		var rise := (1.0 - f) * 0.25
		b.box(Vector3(L / 7.0 + 0.02, 0.42 + rise, 0.3 + f * 0.55), Vector3(x, -0.12 + rise * 0.5, 0), hull.lightened(0.04 * (k % 2)))
	b.box(Vector3(L * 0.86, 0.06, 0.82), Vector3(0, 0.12, 0), Color("a88058"))  # the deck
	b.box(Vector3(L * 0.86, 0.06, 0.05), Vector3(0, 0.12, 0.43), Color("e9d9b0"))  # a painted wale
	b.box(Vector3(L * 0.86, 0.06, 0.05), Vector3(0, 0.12, -0.43), Color("e9d9b0"))
	for k in 6:  # the stern curling up and forward: the goose neck
		var a := k / 5.0 * 2.2
		b.box(Vector3(0.14, 0.14, 0.14), Vector3(-L * 0.5 - 0.05 + sin(a) * 0.3 - 0.15, 0.2 + (1.0 - cos(a)) * 0.35, 0), hull.darkened(0.1))
	b.ball(0.08, Vector3(-L * 0.5 + 0.05, 0.95, 0), Color("c9a03a"), 1.0, 6)  # its gilded head
	b.box(Vector3(0.35, 0.18, 0.18), Vector3(L * 0.52, 0.12, 0), hull.darkened(0.05))  # the low prow
	for e in [-1, 1]:  # painted eyes on the bow
		b.box(Vector3(0.12, 0.08, 0.02), Vector3(L * 0.42, 0.02, e * 0.44), Color("f2ead6"))
		b.box(Vector3(0.05, 0.05, 0.025), Vector3(L * 0.43, 0.02, e * 0.445), Color("1e1a18"))
	for e in [-1, 1]:  # steering oars
		b.box(Vector3(0.7, 0.04, 0.05), Vector3(-L * 0.38, 0.0, e * 0.5), WOOD_DARK)
		b.box(Vector3(0.22, 0.04, 0.12), Vector3(-L * 0.65, -0.15, e * 0.5), WOOD_DARK)
	b.box(Vector3(0.1, 2.2, 0.1), Vector3(0.15, 0.2, 0), WOOD)  # the mast, yard and a broad square sail
	b.box(Vector3(0.08, 0.08, 1.9), Vector3(0.18, 1.95, 0), WOOD)
	b.box(Vector3(0.05, 1.25, 1.8), Vector3(0.22, 1.3, 0), Color("f0e2c0"))
	for k in 4:  # brails: lines down the sail, and a dyed band
		b.box(Vector3(0.06, 1.25, 0.02), Vector3(0.25, 1.3, -0.68 + k * 0.45), Color("d2c09a"))
	b.box(Vector3(0.06, 0.16, 1.81), Vector3(0.25, 1.75, 0), Color("a8322a"))
	for k in 5:  # amphorae in rows and a couple of bales
		b.cyl(0.08, 0.22, Vector3(-0.6 + (k % 3) * 0.22, 0.15, -0.18 + (k / 3) * 0.3), CLAY, 0.04, 8)
	b.box(Vector3(0.35, 0.2, 0.3), Vector3(0.85, 0.25, 0.12), Color("d8c79a"))
	b.box(Vector3(0.3, 0.18, 0.28), Vector3(0.95, 0.25, -0.2), Color("c9b48a"))
	b.box(Vector3(0.45, 0.3, 0.6), Vector3(-1.15, 0.3, 0), Color("8a6a48"))  # a little stern cabin


# --- war: barracks, armourer, bowyer, watchtower, and the pirates' stockade --------------------------------

const BRONZE := Color("b98d3e")


## A round shield standing or hung on edge: a bronze rim, a painted face and an emblem, facing yaw.
static func _shield(b: Builder, p: Vector3, yaw: float, r: float, face: Color, mark: Color) -> void:
	var f := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2)
	var out := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	for k in 3:
		var m := CylinderMesh.new()
		m.top_radius = [r, r * 0.84, r * 0.3][k]
		m.bottom_radius = m.top_radius
		m.height = 0.03
		m.radial_segments = 14
		m.rings = 1
		b.add(m, Transform3D(f, p + out * (k * 0.008)), [BRONZE, face, mark][k], S.PLAIN)


## A panoply on a cross-post: crested helmet, bronze cuirass, greaves at the foot, a shield leaning on it.
static func _panoply(b: Builder, p: Vector3, yaw: float, crest: Color, face: Color) -> void:
	b.box(Vector3(0.05, 0.85, 0.05), p, WOOD_DARK, yaw, S.PLAIN)
	b.box(Vector3(0.42, 0.04, 0.05), p + Vector3(0, 0.62, 0), WOOD_DARK, yaw, S.PLAIN)
	b.box(Vector3(0.26, 0.3, 0.16), p + Vector3(0, 0.36, 0), BRONZE, yaw, S.PLAIN)  # the cuirass
	b.box(Vector3(0.28, 0.06, 0.18), p + Vector3(0, 0.3, 0), BRONZE.darkened(0.15), yaw, S.PLAIN)
	b.ball(0.11, p + Vector3(0, 0.82, 0), BRONZE, 1.15, 10, S.PLAIN)  # the helmet and its crest
	b.box(Vector3(0.04, 0.1, 0.26), p + Vector3(0, 0.9, 0), crest, yaw, S.PLAIN)
	for s in [-1, 1]:
		b.box(Vector3(0.06, 0.2, 0.06), p + Basis(Vector3.UP, yaw) * Vector3(s * 0.07, 0, 0.1), BRONZE.darkened(0.08), yaw, S.PLAIN)
	_shield(b, p + Basis(Vector3.UP, yaw) * Vector3(0.24, 0.24, 0.1), yaw + 0.3, 0.2, face, Color("1e1a18"))


## A straw practice man: a post with a crossbar, a stuffed sack body and head, a battered old shield.
static func _dummy(b: Builder, p: Vector3, yaw: float, s: int) -> void:
	b.box(Vector3(0.05, 0.75, 0.05), p, WOOD_DARK, yaw, S.PLAIN)
	b.box(Vector3(0.36, 0.04, 0.04), p + Vector3(0, 0.55, 0), WOOD, yaw, S.PLAIN)
	b.ball(0.13, p + Vector3(0, 0.45, 0), Color("d8c08a"), 1.4, 8, S.PLAIN)
	b.ball(0.07, p + Vector3(0, 0.72, 0), Color("cdb47c"), 1.0, 6, S.PLAIN)
	for k in 3:  # straw poking out where the spears went in
		b.box(Vector3(0.012, 0.06, 0.012), p + Vector3(-0.05 + k * 0.05, 0.42 + _r(s, k) * 0.15, 0.13), Color("e8d49a"), yaw, S.PLAIN)
	if s % 2 == 0:
		_shield(b, p + Basis(Vector3.UP, yaw) * Vector3(-0.15, 0.4, 0.08), yaw, 0.15, Color("8a7a5a"), Color("5a4a3a"))


## An archery butt: straw bales with a painted target, arrows stuck in it.
static func _butt(b: Builder, p: Vector3, yaw: float, s: int) -> void:
	var f := Basis(Vector3.UP, yaw)
	b.box(Vector3(0.6, 0.22, 0.3), p, Color("d8c08a"), yaw, S.PLAIN)
	b.box(Vector3(0.55, 0.2, 0.28), p + Vector3(0, 0.22, 0), Color("cdb47c"), yaw, S.PLAIN)
	var face := p + f * Vector3(0, 0.25, 0.16)
	for k in 3:
		var m := CylinderMesh.new()
		m.top_radius = [0.2, 0.13, 0.06][k]
		m.bottom_radius = m.top_radius
		m.height = 0.02
		m.radial_segments = 12
		m.rings = 1
		b.add(m, Transform3D(f * Basis(Vector3.RIGHT, PI / 2), face + f * Vector3(0, 0, k * 0.006)), [Color("f0e6d2"), Color("b8302a"), Color("1e1a18")][k], S.PLAIN)
	for k in 4:
		var o := Vector3((_r(s, k) - 0.5) * 0.3, (_r(s, k + 9) - 0.5) * 0.28, 0.05)
		b.slab(Vector3(0.012, 0.012, 0.22), Transform3D(f, face + f * o), Color("c9a86a"), S.PLAIN)


## The barracks (strategeion): where citizens learn to fight in the phalanx. Over its six hexes: at the back, the
## soldiers' hall, plastered stone under a tiled roof with a pillared porch to the drill ground, shields hung
## along its wall and a rack of spears; at the back left a bronze trophy of captured armour beside a small altar
## of Ares; in front, the drill ground of beaten sand with straw men to thrust at, archery butts at the far end,
## a water trough, and the gate between two pillars hung with red banners.
static func _barracks(b: Builder) -> void:
	var hall := Vector3(0.95, 0, -1.1)
	_walls(b, Vector3(2.7, 0.8, 0.85), hall, LIME)
	b.box(Vector3(2.72, 0.16, 0.87), hall, Color("b8a890"), 0.0, S.STONE)  # a stone footing
	_gable(b, Vector3(2.7, 0.42, 0.85), hall + Vector3(0, 0.8, 0), ROOF, 0.16)
	b.box(Vector3(0.14, 0.4, 0.14), hall + Vector3(-1.0, 1.0, -0.15), HONEY, 0.0, S.STONE)  # the cook-fire chimney
	b.columns(hall + Vector3(-1.25, 0, 0.75), hall + Vector3(1.25, 0, 0.75), 6, 0.68, LIME.darkened(0.04), 0.06)
	b.box(Vector3(2.7, 0.06, 0.1), hall + Vector3(0, 0.68, 0.75), WOOD, 0.0, S.PLAIN)
	b.slab(Vector3(2.76, 0.04, 0.42), Transform3D(Basis(Vector3.RIGHT, 0.3), hall + Vector3(0, 0.79, 0.58)), ROOF, S.TILES)
	b.box(Vector3(2.7, 0.03, 0.4), hall + Vector3(0, 0, 0.6), Color("cfc3a6"), 0.0, S.PLAIN)  # the porch floor
	for k in 5:  # shields hung along the wall under the porch, each painted differently
		_shield(b, hall + Vector3(-1.05 + k * 0.52, 0.42, 0.44), 0.0, 0.14, [Color("e8e0c8"), Color("b8302a"), Color("1e1a18"), BRONZE, Color("e8e0c8")][k], [Color("1e1a18"), Color("e8e0c8"), Color("c9a03a"), Color("9a2e24"), Color("b8302a")][k])
	_door(b, hall + Vector3(0.1, 0, 0.43), 0.0, WOOD)
	for k in 7:  # a rack of spears leaning against the porch's end
		b.slab(Vector3(0.016, 1.0, 0.016), Transform3D(Basis(Vector3.BACK, 0.12), hall + Vector3(1.45 + k * 0.035, 0.48, 0.35 + (k % 2) * 0.05)), WOOD, S.PLAIN)
		b.box(Vector3(0.024, 0.06, 0.01), hall + Vector3(1.51 + k * 0.035, 0.98, 0.35 + (k % 2) * 0.05), Color("d8d2c4"), 0.0, S.PLAIN)
	b.box(Vector3(0.1, 0.06, 0.4), hall + Vector3(1.47, 0.55, 0.38), WOOD_DARK, 0.0, S.PLAIN)

	# the trophy and Ares's altar at the back left
	var tp := Vector3(-1.45, 0, -0.85)
	_panoply(b, tp, 0.4, Color("b8302a"), Color("1e1a18"))
	b.box(Vector3(0.3, 0.3, 0.3), tp + Vector3(0.55, 0, 0.15), HONEY, 0.2, S.STONE)
	b.box(Vector3(0.36, 0.05, 0.36), tp + Vector3(0.55, 0.3, 0.15), MARBLE, 0.2, S.PLAIN)
	b.ball(0.05, tp + Vector3(0.55, 0.38, 0.15), Color("f0a03a"), 1.5, 5, S.PLAIN)
	_cypress(b, tp + Vector3(-0.45, 0, -0.35), 1.3)
	_cypress(b, tp + Vector3(1.0, 0, -0.45), 1.1)

	# the drill ground: straw men in a row, archery butts at the far end, a water trough
	for k in 3:
		_dummy(b, Vector3(-1.75 + k * 0.55, 0, 0.55 + (k % 2) * 0.12), 0.0, k)
	_butt(b, Vector3(2.1, 0, 0.85), -1.3, 3)
	_butt(b, Vector3(2.15, 0, 0.1), -1.5, 7)
	for k in 3:  # spent arrows in the sand
		b.slab(Vector3(0.01, 0.01, 0.2), Transform3D(Basis(Vector3.UP, 1.4 + k * 0.2), Vector3(1.7 + k * 0.1, 0.02, 0.5 + k * 0.15)), Color("c9a86a"), S.PLAIN)
	b.box(Vector3(0.7, 0.18, 0.24), Vector3(0.1, 0, 0.25), HONEY, 0.0, S.STONE)  # the trough
	b.box(Vector3(0.62, 0.02, 0.17), Vector3(0.1, 0.17, 0.25), WATER, 0.0, S.PLAIN)
	_amphora(b, Vector3(0.55, 0, 0.18), 0.8)
	# the gate: two pillars with red banners at the front left
	for x in [-2.6, -1.9]:
		b.box(Vector3(0.16, 0.85, 0.16), Vector3(x, 0, 1.25), LIME, 0.0, S.PLASTER)
		b.box(Vector3(0.2, 0.05, 0.2), Vector3(x, 0.85, 1.25), MARBLE, 0.0, S.PLAIN)
		b.box(Vector3(0.14, 0.42, 0.02), Vector3(x, 0.38, 1.34), Color("a8322a"), 0.0, S.PLAIN)
		b.box(Vector3(0.06, 0.06, 0.025), Vector3(x, 0.56, 1.35), Color("c9a03a"), 0.0, S.PLAIN)
	_low_wall(b, Vector3(-1.82, 0, 1.3), Vector3(-0.6, 0, 1.55))
	_tufts(b, [Vector3(-2.8, 0, 0.3), Vector3(2.6, 0, 1.3), Vector3(-0.3, 0, 1.5), Vector3(2.5, 0, -1.4)])
	b.spot = Vector3(-0.6, 0, 0.95)  # the drill master, facing his straw men


## The armourer (hoplopoieion): a smithy for bronze. On the back hex the forge under a tiled roof on posts, its
## hearth glowing, leather bellows, a tall stone chimney; the anvil on its stump in front with a breastplate
## being beaten; on the right hex two finished panoplies on stands; on the left a lime-washed store with shields
## leaning on it; in the yard oxhide-shaped bronze ingots, a bundle of hides, the quench trough and a grindstone.
static func _armoury(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.0, 0, -1.25))
	_open_shed(b, f, 1.5, 0.9, 0.95, 1.3, LIME, 131)
	var hearth := f * Vector3(-0.35, 0, -0.15)
	b.box(Vector3(0.6, 0.35, 0.45), hearth, HONEY, 0.12, S.STONE)
	b.box(Vector3(0.42, 0.05, 0.3), hearth + Vector3(0, 0.35, 0), Color("e8702a"), 0.12, S.PLAIN)  # the coals
	b.ball(0.08, hearth + Vector3(0.05, 0.42, 0.02), Color("f6b04a"), 0.7, 6, S.PLAIN)
	b.box(Vector3(0.22, 1.4, 0.22), hearth + Vector3(-0.15, 0.3, -0.18), HONEY.darkened(0.05), 0.12, S.STONE)  # the chimney
	for i in 3:
		b.ball(0.07 + i * 0.04, hearth + Vector3(-0.12 + i * 0.05, 1.85 + i * 0.2, -0.2), Color(0.55, 0.53, 0.52).lightened(i * 0.12), 0.8, 6, S.PLAIN)
	b.ball(0.13, f * Vector3(-0.85, 0.22, -0.1), Color("7a5232"), 0.6, 8, S.PLAIN)  # the bellows, leather bags
	b.ball(0.13, f * Vector3(-0.85, 0.22, 0.15), Color("6a4628"), 0.6, 8, S.PLAIN)
	var anvil := f * Vector3(0.35, 0, 0.35)
	b.cyl(0.14, 0.28, anvil, Color("7a5a3a"), 0.13, 8, S.PLAIN)
	b.box(Vector3(0.3, 0.1, 0.14), anvil + Vector3(0, 0.28, 0), Color("4a4a50"), 0.12, S.PLAIN)
	b.box(Vector3(0.18, 0.05, 0.12), anvil + Vector3(0.02, 0.38, 0), BRONZE, 0.12, S.PLAIN)  # a breastplate taking shape
	_tool(b, f * Vector3(0.62, 0, 0.1), 0.2, Color("4a4a50"))
	b.box(Vector3(1.2, 0.04, 0.14), f * Vector3(0.1, 0.6, -0.35), WOOD, 0.12, S.PLAIN)  # a shelf of helmets
	for k in 4:
		b.ball(0.08, f * Vector3(-0.35 + k * 0.28, 0.7, -0.35), BRONZE.lightened(k * 0.03), 1.15, 8, S.PLAIN)
	# finished armour on the right hex
	_panoply(b, Vector3(0.75, 0, -0.15), -0.5, Color("b8302a"), Color("e8e0c8"))
	_panoply(b, Vector3(1.05, 0, 0.4), -0.7, Color("1e1a18"), Color("b8302a"))
	# the store on the left hex, shields stacked against it
	var st := Transform3D(Basis(Vector3.UP, PI / 3), Vector3(-0.95, 0, 0.05))
	_cottage(b, st, 0.85, 0.65, 0.62, 0.3, 133, LIME, Color("6f8590"), false, -0.15, [0.22])
	for k in 4:
		_shield(b, Vector3(-0.55 + k * 0.05, 0.17, 0.45 + k * 0.04), 0.5, 0.17, [Color("e8e0c8"), BRONZE, Color("b8302a"), Color("1e1a18")][k], Color("c9a03a"))
	# the yard: bronze ingots in the oxhide shape, hides, the quench trough and a grindstone
	for k in 4:
		var p := Vector3(-0.35 + (k % 2) * 0.32, (k / 2) * 0.05, 1.05 + (k / 2) * 0.05)
		b.box(Vector3(0.26, 0.05, 0.16), p, BRONZE.darkened(0.1), 0.0, S.PLAIN)
		for c in [-1, 1]:
			for d in [-1, 1]:
				b.box(Vector3(0.06, 0.05, 0.05), p + Vector3(c * 0.13, 0, d * 0.08), BRONZE.darkened(0.15), 0.0, S.PLAIN)
	for k in 3:
		b.slab(Vector3(0.42, 0.03, 0.3), Transform3D(Basis(Vector3.UP, 0.3 + k * 0.2), Vector3(0.45, 0.02 + k * 0.03, 1.15)), Color("a87a52").darkened(k * 0.07), S.PLAIN)
	b.box(Vector3(0.55, 0.18, 0.25), Vector3(0.62, 0, 0.55), HONEY, 0.4, S.STONE)
	b.box(Vector3(0.48, 0.02, 0.18), Vector3(0.62, 0.17, 0.55), Color("4a6070"), 0.4, S.PLAIN)
	b.cyl(0.04, 0.3, Vector3(-0.3, 0, 0.55), WOOD_DARK, -1.0, 6, S.PLAIN)  # the grindstone on its frame
	b.add(_wheel_stone(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.3, 0.32, 0.55)), STONE, S.PLAIN)
	_crate(b, Vector3(0.0, 0, 1.55), 0.3)
	_tufts(b, [Vector3(-0.9, 0, 1.0), Vector3(1.0, 0, 1.0), Vector3(0.0, 0, -2.0)])
	b.spot = f * Vector3(0.35, 0, 0.62)  # at the anvil


## The bowyer (toxopoios): bows of seasoned wood, sinew and horn. On the back hex an open shed with strung bows
## and quivers hung on its back wall and the bowyer's bench; on the left a rack where staves season in bundles;
## on the right a shaving horse with a stave clamped in it and a glue pot warming on a small fire; in front a
## straw butt full of arrows for testing, a basket of feathers and a stack of hides.
static func _bowyer(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, -0.1), Vector3(0.05, 0, -1.2))
	_open_shed(b, f, 1.4, 0.85, 0.95, 1.3, MUD, 141)
	for k in 4:  # strung bows on the back wall: the curved stave and its straight string
		var x := -0.5 + k * 0.33
		for j in 7:
			var a := (j - 3) / 3.0
			_fb(b, f, Vector3(0.03, 0.08, 0.025), Vector3(x + (1.0 - a * a) * 0.06, 0.55 + a * 0.22, -0.36), Color("7a5232").lightened(k * 0.04))
		_fb(b, f, Vector3(0.006, 0.46, 0.006), Vector3(x, 0.55, -0.35), Color("e8e0c8"))
	for k in 2:  # quivers on pegs
		_fb(b, f, Vector3(0.09, 0.3, 0.07), Vector3(0.42 + k * 0.16, 0.28, -0.33), Color("6a4a2e"))
		for j in 3:
			_fb(b, f, Vector3(0.01, 0.07, 0.01), Vector3(0.39 + k * 0.16 + j * 0.03, 0.47, -0.33), Color("e8e0c8"))
	_fb(b, f, Vector3(0.9, 0.06, 0.3), Vector3(-0.1, 0.36, 0.05), WOOD)  # the bench, a stave and horn laid on it
	for x in [-0.45, 0.25]:
		_fb(b, f, Vector3(0.06, 0.36, 0.25), Vector3(x, 0.18, 0.05), WOOD_DARK)
	_fb(b, f, Vector3(0.7, 0.03, 0.04), Vector3(-0.1, 0.41, 0.05), Color("a87a4a"))
	_fb(b, f, Vector3(0.14, 0.04, 0.05), Vector3(0.2, 0.41, 0.12), Color("e0d8c0"))
	# the seasoning rack on the left hex
	var rk := Vector3(-0.95, 0, 0.05)
	for x in [-0.35, 0.35]:
		b.box(Vector3(0.06, 0.9, 0.06), rk + Vector3(x, 0, 0), WOOD_DARK, 0.5, S.PLAIN)
	b.box(Vector3(0.85, 0.05, 0.06), rk + Vector3(0, 0.86, 0), WOOD_DARK, 0.5, S.PLAIN)
	for k in 4:  # bundles of staves leaning on the bar, tied with cord
		var p := rk + Basis(Vector3.UP, 0.5) * Vector3(-0.27 + k * 0.18, 0, 0.12)
		for j in 4:
			b.slab(Vector3(0.025, 0.9, 0.025), Transform3D(Basis(Vector3.RIGHT, -0.18), p + Vector3((j - 1.5) * 0.025, 0.44, 0.0)), Color("a8865a").darkened(_r(k, j) * 0.15), S.PLAIN)
		b.box(Vector3(0.12, 0.03, 0.06), p + Vector3(0, 0.45, -0.07), Color("c8b88e"), 0.5, S.PLAIN)
	# the shaving horse and glue pot on the right hex
	var hs := Vector3(0.9, 0, -0.1)
	b.box(Vector3(0.75, 0.08, 0.14), hs + Vector3(0, 0.3, 0), WOOD, -0.4, S.PLAIN)
	for x in [-0.3, 0.3]:
		b.box(Vector3(0.05, 0.3, 0.2), hs + Basis(Vector3.UP, -0.4) * Vector3(x, 0, 0), WOOD_DARK, -0.4, S.PLAIN)
	b.box(Vector3(0.12, 0.2, 0.12), hs + Basis(Vector3.UP, -0.4) * Vector3(0.12, 0.38, 0), WOOD_DARK, -0.4, S.PLAIN)  # the clamp head
	b.slab(Vector3(0.9, 0.03, 0.04), Transform3D(Basis(Vector3.UP, -0.4) * Basis(Vector3.BACK, 0.15), hs + Basis(Vector3.UP, -0.4) * Vector3(0.1, 0.46, 0)), Color("b8905a"), S.PLAIN)
	var gp := Vector3(0.95, 0, 0.6)
	for k in 3:  # three stones round a small fire, the glue pot on them
		b.ball(0.06, gp + Vector3(cos(k * 2.1) * 0.12, 0.04, sin(k * 2.1) * 0.12), STONE, 0.8, 6, S.PLAIN)
	b.ball(0.05, gp + Vector3(0, 0.05, 0), Color("e8702a"), 0.8, 5, S.PLAIN)
	b.cyl(0.09, 0.14, gp + Vector3(0, 0.1, 0), Color("3a3230"), 0.1, 8, S.PLAIN)
	b.cyl(0.075, 0.01, gp + Vector3(0, 0.24, 0), Color("a87a2a"), -1.0, 8, S.PLAIN)
	b.ball(0.05, gp + Vector3(0.05, 0.38, 0), Color(0.75, 0.74, 0.72), 0.8, 5, S.PLAIN)
	# the front: a test butt full of arrows, feathers, hides
	_butt(b, Vector3(-0.35, 0, 1.45), 0.15, 11)
	_basket(b, Vector3(0.4, 0, 1.15))
	for k in 4:
		b.card(Vector3(0.4 + (k - 1.5) * 0.04, 0.2, 1.15), Vector2(0.07, 0.1), Color("f2ede0") if k % 2 else Color("6a6a70"), C.TUFT, Vector3.UP)
	for k in 3:
		b.slab(Vector3(0.4, 0.03, 0.28), Transform3D(Basis(Vector3.UP, 0.8 + k * 0.25), Vector3(0.45, 0.02 + k * 0.03, 0.65)), Color("a87a52").darkened(k * 0.06), S.PLAIN)
	for k in 6:  # rough staves split from the log, waiting to be shaved
		b.slab(Vector3(0.05, 0.05, 0.85), Transform3D(Basis(Vector3.UP, 1.2 + k * 0.03), Vector3(0.75 + (k % 3) * 0.06, 0.03 + (k / 3) * 0.05, 1.45 + (k % 3) * 0.02)), WOOD.lightened(0.1 - k * 0.03), S.PLAIN)
	b.cyl(0.13, 0.5, Vector3(1.05, 0, 0.85), WOOD_DARK, 0.13, 8, S.PLANKS)  # the log they come from
	for k in 3:  # finished bows on a peg stand, waiting to be strung
		b.slab(Vector3(0.02, 0.62, 0.02), Transform3D(Basis(Vector3.BACK, 0.12 - k * 0.12), Vector3(-0.95 + k * 0.12, 0.33, 1.25)), Color("6b4a2b"), S.PLAIN)
	b.box(Vector3(0.45, 0.05, 0.08), Vector3(-0.83, 0.55, 1.22), WOOD_DARK, 0.0, S.PLAIN)
	_tufts(b, [Vector3(-0.85, 0, 0.9), Vector3(0.95, 0, 1.1), Vector3(-0.2, 0, -2.0)])
	b.spot = f * Vector3(-0.1, 0, 0.35)  # at the bench


## The watchtower (pyrgos): a square tower of fitted honey-coloured ashlar on the left hex, slit windows,
## a timber floor on corbels at the top behind merlons, a beacon brazier, its archer up there (the worker);
## a wooden stair up its side; on the right hex the guards' hut, a bench, a water jar, firewood and arrows.
static func _watchtower(b: Builder) -> void:
	var t := Vector3(-0.8, 0, 0)
	var h := 2.3
	b.box(Vector3(1.0, h, 1.0), t, MUD.lightened(0.08), 0.0, S.PLASTER)  # lime render over rubble
	b.box(Vector3(1.1, 0.45, 1.1), t, Color("a89a82"), 0.0, S.ROCK)  # a battered foot of rough stones
	for p in [Vector3(-0.3, 1.1, 0.505), Vector3(0.505, 1.75, -0.2), Vector3(0.2, 0.62, 0.505)]:  # flaked render showing the stones
		b.box(Vector3(0.22 if p.z > 0.5 else 0.02, 0.16, 0.02 if p.z > 0.5 else 0.22), t + p, Color("a89a82"), 0.0, S.ROCK)
	for y in [0.7, 1.4]:  # slit windows on the two faces the camera sees
		b.box(Vector3(0.06, 0.22, 0.02), t + Vector3(0, y, 0.505), INTERIOR, 0.0, S.PLAIN)
		b.box(Vector3(0.02, 0.22, 0.06), t + Vector3(0.505, y, 0.1), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(1.24, 0.08, 1.24), t + Vector3(0, h, 0), WOOD_DARK, 0.0, S.PLANKS)  # the fighting floor on corbels
	for k in 4:
		b.box(Vector3(0.08, 0.1, 0.1), t + Vector3(-0.45 + k * 0.3, h - 0.1, 0.56), WOOD_DARK, 0.0, S.PLAIN)
	for i in 4:  # merlons round the top, gaps between
		for side in 4:
			var o := Vector3(-0.5 + i * 0.33, 0, 0.58)
			var p := Basis(Vector3.UP, side * PI / 2) * o
			b.box(Vector3(0.18, 0.24, 0.08), t + Vector3(p.x, h + 0.08, p.z), HONEY.lightened(0.04), side * PI / 2, S.STONE)
	b.cyl(0.1, 0.12, t + Vector3(0.42, h + 0.08, -0.42), Color("4a4a50"), 0.14, 8, S.PLAIN)  # the beacon brazier
	b.ball(0.08, t + Vector3(0.42, h + 0.24, -0.42), Color("f0a03a"), 1.3, 6, S.PLAIN)
	for k in 8:  # the stair up the right side, on stone brackets
		b.box(Vector3(0.24, 0.05, 0.3), t + Vector3(0.62, 0.25 + k * 0.26, 0.35 - k * 0.1), WOOD, 0.0, S.PLANKS)
	b.box(Vector3(0.04, 0.45, 0.04), t + Vector3(0.74, 2.0, -0.4), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.02, 0.32, 0.5), t + Vector3(0.01, h + 0.5, 0), Color("a8322a"), 0.0, S.PLAIN)  # a red pennant on a pole
	b.box(Vector3(0.04, 0.75, 0.04), t + Vector3(-0.42, h + 0.08, 0.42), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.02, 0.18, 0.28), t + Vector3(-0.42, h + 0.62, 0.56), Color("a8322a"), 0.0, S.PLAIN)
	# the guards' hut on the right hex
	var hut := Transform3D(Basis(Vector3.UP, -0.25), Vector3(0.85, 0, -0.2))
	_cottage(b, hut, 0.85, 0.6, 0.55, 0.28, 151, MUD, Color("6f8590"), false, 0.0, [-0.28])
	b.box(Vector3(0.5, 0.14, 0.14), Vector3(0.7, 0, 0.45), WOOD, -0.25, S.PLAIN)  # a bench and the guards' things
	_amphora(b, Vector3(1.25, 0, 0.3), 0.9)
	_woodpile(b, Vector3(1.2, 0, -0.7), 2, 3)
	for k in 5:
		b.slab(Vector3(0.012, 0.36, 0.012), Transform3D(Basis(Vector3.BACK, 0.25 - k * 0.1), Vector3(0.25 + k * 0.03, 0.18, 0.55)), Color("c9a86a"), S.PLAIN)
	_tufts(b, [Vector3(-1.4, 0, 0.6), Vector3(0.2, 0, 0.75), Vector3(1.5, 0, 0.2)])
	b.spot = t + Vector3(0, h + 0.04, 0.2)  # the archer on top


## The pirates' stockade on an island they hold: a ring of pointed logs with a gate, a watch platform under a
## black flag, an upturned boat for a hut, a longhouse roofed with patched sails, their loot heaped about
## (amphorae, crates, a chest of silver), oars racked against the wall and a fire with a cauldron.
static func _stockade(b: Builder) -> void:
	var n := 76
	for k in n:  # the palisade: an unbroken oval of pointed logs, lower at the front, a gap for the gate
		var a := k * TAU / n
		if absf(wrapf(a - PI / 2, -PI, PI)) < 0.22:
			continue
		var p := Vector3(cos(a) * 2.75, 0, sin(a) * 1.5)
		var h := (0.62 if sin(a) > 0.3 else 0.9) + _r(k, 300) * 0.18
		var c := Color("7a5a42").darkened(_r(k, 301) * 0.25)
		b.cyl(0.1, h, p, c, 0.09, 6, S.PLANKS)
		b.cyl(0.085, 0.16, p + Vector3(0, h, 0), c.lightened(0.1), 0.0, 6, S.PLAIN)  # the sharpened point, fresh wood
	for y in [0.22, 0.5]:  # rails lashed along the inside
		for k in 24:
			var a0 := k * TAU / 24
			var a1 := (k + 1) * TAU / 24
			if absf(wrapf((a0 + a1) * 0.5 - PI / 2, -PI, PI)) < 0.35:
				continue
			var p0 := Vector3(cos(a0) * 2.62, y, sin(a0) * 1.38)
			var p1 := Vector3(cos(a1) * 2.62, y, sin(a1) * 1.38)
			b.slab(Vector3(0.05, 0.05, p0.distance_to(p1)), Transform3D(Basis.looking_at(p1 - p0), (p0 + p1) * 0.5), Color("4e3828"), S.PLAIN)
	for s in [-1, 1]:  # the gate posts, taller, a skull-white boar's jaw over the way in
		b.cyl(0.1, 1.2, Vector3(s * 0.45, 0, 1.48), Color("5a4030"), 0.09, 6, S.PLANKS)
	b.box(Vector3(1.0, 0.08, 0.1), Vector3(0, 1.1, 1.48), Color("5a4030"), 0.0, S.PLAIN)
	# the watch platform and the black flag
	var wp := Vector3(-1.9, 0, -0.45)
	for c in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		b.box(Vector3(0.07, 1.3, 0.07), wp + Vector3(c.x, 0, c.y), Color("5a4030"), 0.0, S.PLAIN)
	b.box(Vector3(0.7, 0.06, 0.7), wp + Vector3(0, 1.3, 0), Color("6a5040"), 0.0, S.PLANKS)
	b.box(Vector3(0.05, 0.9, 0.05), wp + Vector3(0.28, 1.3, -0.28), Color("3a2a1e"), 0.0, S.PLAIN)
	b.box(Vector3(0.02, 0.32, 0.5), wp + Vector3(0.28, 1.9, -0.05), Color("1e1a1a"), 0.0, S.PLAIN)
	b.box(Vector3(0.025, 0.08, 0.1), wp + Vector3(0.28, 2.0, -0.02), Color("e8e0c8"), 0.0, S.PLAIN)
	# the upturned boat on posts: their hut
	var hull := Vector3(0.75, 0, -0.75)
	for x in [-0.6, 0.6]:
		b.box(Vector3(0.08, 0.45, 0.08), hull + Vector3(x, 0, 0), Color("5a4030"), 0.0, S.PLAIN)
	b.add(_boat_hull(), Transform3D(Basis(Vector3.BACK, PI), hull + Vector3(0, 0.75, 0)), Color("3a2e26"), S.PLANKS)
	b.box(Vector3(1.5, 0.05, 0.08), hull + Vector3(0, 0.5, 0.3), Color("a8322a"), 0.0, S.PLAIN)  # a red wale stripe
	# the longhouse of patched sails at the back right
	var lh := Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.75, 0, 0.0))
	_fb(b, lh, Vector3(0.9, 0.5, 0.8), Vector3(0, 0.25, 0), Color("7a6a58"), S.PLANKS)
	for side in [-1, 1]:
		_fb(b, lh * Transform3D(Basis(Vector3.RIGHT, side * 0.7), Vector3()), Vector3(1.0, 0.04, 0.6), Vector3(0, 0.62 + 0.0, side * 0.2), Color("d8c8a8"))
	for k in 3:  # patches of red and black sailcloth
		_fb(b, lh * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3()), Vector3(0.22, 0.045, 0.2), Vector3(-0.3 + k * 0.3, 0.64, 0.2), [Color("a8322a"), Color("2e2a2a"), Color("6a2a22")][k])
	# the loot, the fire and the oars
	for k in 4:
		_amphora(b, Vector3(-0.6 + k * 0.2, 0, 0.25 + (k % 2) * 0.12), 0.8)
	_crate(b, Vector3(0.2, 0, 0.55), 0.4, Color("6a5040"))
	_crate(b, Vector3(0.25, 0.24, 0.5), 0.9, Color("7a6048"))
	b.box(Vector3(0.36, 0.22, 0.24), Vector3(-0.95, 0, 0.75), Color("5a3a22"), 0.3, S.PLAIN)  # the chest of silver, open
	b.box(Vector3(0.3, 0.04, 0.18), Vector3(-0.95, 0.22, 0.75), Color("d8d8d0"), 0.3, S.PLAIN)
	b.box(Vector3(0.36, 0.22, 0.04), Vector3(-0.98, 0.22, 0.62), Color("5a3a22"), 0.3, S.PLAIN)
	var fire := Vector3(0.5, 0, 0.05)
	for k in 6:
		b.ball(0.06, fire + Vector3(cos(k) * 0.18, 0.03, sin(k) * 0.18), STONE, 0.7, 6, S.PLAIN)
	b.ball(0.08, fire + Vector3(0, 0.06, 0), Color("e8702a"), 0.8, 6, S.PLAIN)
	b.cyl(0.13, 0.16, fire + Vector3(0, 0.15, 0), Color("2e2a2a"), 0.1, 8, S.PLAIN)
	for s in [-1, 1]:
		b.slab(Vector3(0.03, 0.55, 0.03), Transform3D(Basis(Vector3.BACK, s * 0.35), fire + Vector3(s * 0.15, 0.25, 0)), Color("4a3a2a"), S.PLAIN)
	for k in 5:  # oars racked against the palisade
		b.slab(Vector3(0.03, 1.1, 0.05), Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(-0.2 + k * 0.12, 0.52, -1.25)), Color("8a6a48"), S.PLAIN)
		b.box(Vector3(0.1, 0.25, 0.02), Vector3(-0.2 + k * 0.12, 0.0, -1.15), Color("8a6a48"), 0.0, S.PLAIN)
	_tufts(b, [Vector3(-2.4, 0, 0.6), Vector3(2.5, 0, -0.7), Vector3(-0.5, 0, -1.0), Vector3(1.2, 0, 1.0)])
	b.spot = Vector3(0, 0, 0)


static func _boat_hull() -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(1.6, 0.4, 0.75)
	return m


# --- the rustic kit: every small building is a cottage, a lean-to and a yard on its four hexes ---------
# The diamond of four hexes: back (0, -1.5), left (-0.87, 0), right (0.87, 0), front (0, 1.5).

## The main building across the back and left hexes, its front (+z) to the yard.
static func _main() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 3), Vector3(-0.5, 0, -0.8))


## The lean-to on the right hex, turned like the main building.
static func _side() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 3), Vector3(0.95, 0, 0.0))


const YARD := Vector3(0, 0, 1.35)  # the middle of the front hex
const LIME := Color("e8dfcb")      # whitewashed render, for town workshops


## A rustic cottage over frame f (front +z): rendered walls (mud or lime) with a damp foot and weathering, an
## old roof (tiles or thatch), a plank door with iron straps, a lintel and a stone step, windows with worn
## shutters on stone sills, a slit window in the end wall, a vine by the door, an amphora and a pot, grass.
static func _cottage(b: Builder, f: Transform3D, w: float, d: float, h: float, rise: float, s: int,
		wall := MUD, shutter := Color("6f8590"), thatch := false, door_x := -0.42, windows: Array = [0.15, 0.62]) -> void:
	b.slab(Vector3(w, h, d), Transform3D(f.basis, f * Vector3(0, h * 0.5, 0)), wall, S.PLASTER)
	var gm := PrismMesh.new()
	gm.size = Vector3(d, rise, w)
	b.add(gm, Transform3D(f.basis * Basis(Vector3.UP, PI / 2), f * Vector3(0, h + rise * 0.5, 0)), wall, S.PLASTER)
	b.slab(Vector3(w + 0.04, 0.16, d + 0.04), Transform3D(f.basis, f * Vector3(0, 0.08, 0)), wall.darkened(0.2), S.PLASTER)  # damp foot
	for side in 4:
		var yaw := side * PI / 2
		var along := w if side % 2 == 0 else d
		var out := (d if side % 2 == 0 else w) * 0.5
		_mud_face(b, f * Transform3D(Basis(Vector3.UP, yaw), Basis(Vector3.UP, yaw) * Vector3(0, 0, out)), along, h, side + s * 4, wall)
	_old_roof(b, f, w, d, h, rise, thatch)
	var door := Vector3(door_x, 0, d * 0.5 + 0.05)
	b.slab(Vector3(0.36, 0.6, 0.04), Transform3D(f.basis, f * (door + Vector3(0, 0.3, 0))), WOOD_DARK, S.PLAIN)
	for i in 4:
		b.slab(Vector3(0.012, 0.58, 0.01), Transform3D(f.basis, f * (door + Vector3(-0.13 + i * 0.087, 0.3, 0.025))), Color("3a2a1e"), S.PLAIN)
	for yy in [0.15, 0.45]:
		b.slab(Vector3(0.34, 0.03, 0.015), Transform3D(f.basis, f * (door + Vector3(0, yy, 0.028))), Color("4a4038"), S.PLAIN)  # iron straps
	b.slab(Vector3(0.6, 0.09, 0.14), Transform3D(f.basis, f * (door + Vector3(0, 0.66, 0.0))), WOOD_DARK, S.PLAIN)  # lintel
	_rock(b, f, door + Vector3(0, 0.03, 0.14), Vector3(0.5, 0.08, 0.24), Color("c8bca2"), 17 + s)  # step
	for wx in windows:
		var win := Vector3(wx, minf(0.42, h - 0.35), d * 0.5 + 0.05)
		b.slab(Vector3(0.22, 0.24, 0.04), Transform3D(f.basis, f * win), INTERIOR, S.PLAIN)
		b.slab(Vector3(0.36, 0.07, 0.13), Transform3D(f.basis, f * (win + Vector3(0, 0.16, 0))), WOOD_DARK, S.PLAIN)
		_rock(b, f, win + Vector3(0, -0.15, 0.04), Vector3(0.32, 0.05, 0.12), Color("c8bca2"), 23 + s)  # sill
		for sx in [-1, 1]:  # shutters, open, the paint worn
			b.slab(Vector3(0.11, 0.24, 0.02), Transform3D(f.basis * Basis(Vector3.UP, sx * 1.2), f * (win + Vector3(sx * 0.15, 0, 0.05))), shutter if sx < 0 else shutter.lightened(0.1), S.PLAIN)
	var end_win := Vector3(-w * 0.5 - 0.05, minf(0.48, h - 0.3), -0.05)  # a slit window in the end wall
	b.slab(Vector3(0.04, 0.2, 0.12), Transform3D(f.basis, f * end_win), INTERIOR, S.PLAIN)
	b.slab(Vector3(0.13, 0.06, 0.26), Transform3D(f.basis, f * (end_win + Vector3(0, 0.13, 0))), WOOD_DARK, S.PLAIN)
	for i in 5:  # a vine climbing the corner by the door
		b.card(f * Vector3(-w * 0.5 + 0.02, 0.15 + i * 0.17, d * 0.5 + 0.08), Vector2(0.24, 0.3), LEAF if i % 2 else LEAF_DARK, C.VINE, f.basis * Vector3(0.3, 0.3, 1))
	_amphora(b, f * (door + Vector3(-0.32, 0, 0.12)), 0.9)
	_pot(b, f * (door + Vector3(0.32, 0, 0.12)), FLOWERS[s % FLOWERS.size()])
	for i in 6:  # grass along the foot of the walls
		var p := f * Vector3(-w * 0.5 + i * w / 5.0, 0, (d * 0.5 + 0.1) * (1 if i % 2 else -1))
		b.card(p + Vector3(0, 0.12, 0), Vector2(0.3, 0.24), Color("b5ad66"), C.TUFT, Vector3.UP)


## An open shed over frame f: rendered back and side walls, timber posts and beam at the open front, a mossy
## tiled (or thatched) lean-to. Its floor is the frame's x from -sw/2 to sw/2, z from -sd/2 to sd/2.
static func _lean_to(b: Builder, f: Transform3D, sw: float, sd: float, sh: float, s: int, wall := MUD, thatch := false) -> void:
	b.slab(Vector3(sw, sh, 0.12), Transform3D(f.basis, f * Vector3(0, sh * 0.5, -sd * 0.5)), wall, S.PLASTER)
	b.slab(Vector3(0.12, sh * 0.85, sd * 0.8), Transform3D(f.basis, f * Vector3(sw * 0.5 - 0.06, sh * 0.425, -0.05)), wall, S.PLASTER)
	_mud_face(b, f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -sd * 0.5 - 0.06)), sw, sh, s, wall)
	_mud_face(b, f * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(sw * 0.5, 0, -0.05)), sd * 0.8, sh * 0.85, s + 1, wall)
	for x in [-sw * 0.5 + 0.06, sw * 0.5 - 0.06]:
		b.slab(Vector3(0.07, sh + 0.12, 0.07), Transform3D(f.basis, f * Vector3(x, (sh + 0.12) * 0.5, sd * 0.5)), WOOD, S.PLAIN)
	b.slab(Vector3(sw + 0.1, 0.07, 0.07), Transform3D(f.basis, f * Vector3(0, sh + 0.12, sd * 0.5)), WOOD_DARK, S.PLAIN)
	var tilt := atan2(0.22, sd)
	b.slab(Vector3(sw + 0.25, 0.06, sd + 0.35), Transform3D(f.basis * Basis(Vector3.RIGHT, tilt), f * Vector3(0, sh + 0.17, 0.0)),
		THATCH if thatch else Color("b0583a"), S.THATCH if thatch else S.TILES)
	for i in 3:
		_rock(b, f, Vector3(-0.35 + i * 0.3, sh + 0.24 - i * 0.03, -0.1 + i * 0.08), Vector3(0.2, 0.035, 0.16), MOSS.lightened(i * 0.05), 51 + i + s)


## The usual homestead: cottage on the back and left hexes, lean-to on the right hex.
static func _homestead(b: Builder, s: int, wall := MUD, shutter := Color("6f8590"), thatch := false) -> void:
	_cottage(b, _main(), 1.95, 1.1, 0.92, 0.5, s, wall, shutter, thatch)
	_lean_to(b, _side(), 0.95, 0.75, 0.62, s + 9, wall, thatch)


## A point under the lean-to (x across, z from back to front, in the shed's frame).
static func _in_shed(x: float, z: float, y := 0.0) -> Vector3:
	return _side() * Vector3(x, y, z)


static func _sack(b: Builder, p: Vector3, c := Color("d8c79a")) -> void:
	b.ball(0.13, p + Vector3(0, 0.1, 0), c, 0.8, 6, S.PLAIN)
	b.cyl(0.04, 0.06, p + Vector3(0, 0.19, 0), c.darkened(0.15), 0.02, 5, S.PLAIN)


static func _crate(b: Builder, p: Vector3, yaw := 0.0, c := WOOD) -> void:
	b.box(Vector3(0.3, 0.24, 0.3), p, c, yaw, S.PLAIN)
	b.box(Vector3(0.32, 0.03, 0.04), p + Vector3(0, 0.12, 0), c.darkened(0.2), yaw, S.PLAIN)


## A wooden tub, filled to the brim with something.
static func _tub(b: Builder, p: Vector3, r: float, fill: Color) -> void:
	b.cyl(r, 0.22, p, WOOD, r * 0.9, 10, S.PLAIN)
	b.cyl(r * 1.03, 0.025, p + Vector3(0, 0.16, 0), Color("4a4038"), -1.0, 10, S.PLAIN)
	b.cyl(r * 0.92, 0.02, p + Vector3(0, 0.2, 0), fill, -1.0, 10, S.PLAIN)


## A tool leaning at an angle: handle and a head (hoe, rake, axe, pick, shovel).
static func _tool(b: Builder, p: Vector3, lean: float, head: Color, head_size := Vector3(0.12, 0.03, 0.09)) -> void:
	b.slab(Vector3(0.025, 0.72, 0.025), Transform3D(Basis(Vector3.FORWARD, lean), p + Vector3(sin(-lean) * -0.33, 0.33, 0)), WOOD, S.PLAIN)
	b.box(head_size, p + Vector3(sin(-lean) * -0.7, 0.0, 0), head, 0.0, S.PLAIN)


## A woodpile: split logs stacked under a lean-to or against a wall.
static func _woodpile(b: Builder, p: Vector3, rows := 3, cols := 4) -> void:
	for r in rows:
		for c in cols - r % 2:
			b.add(_log_short(), Transform3D(Basis(Vector3.RIGHT, PI / 2), p + Vector3((c + (r % 2) * 0.5) * 0.12 - cols * 0.06, 0.06 + r * 0.1, 0)), Color("8a6040").lightened(_r(r * 7 + c, 80) * 0.12), S.PLAIN)


static func _log_short() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.055
	m.bottom_radius = 0.055
	m.height = 0.4
	m.radial_segments = 6
	m.rings = 1
	return m


## A two-wheeled cart, empty or loaded.
static func _cart(b: Builder, p: Vector3, yaw: float, load := Color(0, 0, 0, 0)) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	b.slab(Vector3(0.7, 0.06, 0.45), Transform3D(f.basis, f * Vector3(0, 0.25, 0)), WOOD, S.PLAIN)
	for z in [-0.22, 0.22]:
		b.slab(Vector3(0.7, 0.12, 0.03), Transform3D(f.basis, f * Vector3(0, 0.33, z)), WOOD_DARK, S.PLAIN)
		b.add(_wheel(), Transform3D(f.basis * Basis(Vector3.RIGHT, PI / 2), f * Vector3(0, 0.17, z * 1.2)), WOOD_DARK, S.PLAIN)
	b.slab(Vector3(0.65, 0.03, 0.03), Transform3D(f.basis * Basis(Vector3.BACK, -0.2), f * Vector3(-0.62, 0.2, 0)), WOOD, S.PLAIN)  # shaft on the ground
	if load.a > 0.0:
		for i in 4:
			b.ball(0.12, f * Vector3(-0.18 + (i % 2) * 0.32, 0.36 + (i / 2) * 0.08, -0.08 + (i / 2) * 0.12), load.lightened(_r(i, 81) * 0.1), 0.8, 6, S.PLAIN)


## A small sheep or goat: body, head, legs.
static func _beast(b: Builder, p: Vector3, yaw: float, wool: Color, head: Color) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	b.ball(0.16, f * Vector3(0, 0.22, 0), wool, 0.75, 7, S.PLAIN)
	b.ball(0.07, f * Vector3(0.19, 0.27, 0), head, 1.1, 5, S.PLAIN)
	for lx in [-0.08, 0.08]:
		for lz in [-0.06, 0.06]:
			b.box(Vector3(0.03, 0.14, 0.03), f * Vector3(lx, 0, lz), head, 0.0, S.PLAIN)


## A wattle fence: stakes with woven branches, from a to c.
static func _wattle(b: Builder, a: Vector3, c: Vector3) -> void:
	var n := maxi(2, int(a.distance_to(c) / 0.18))
	for i in n + 1:
		b.box(Vector3(0.03, 0.34, 0.03), a.lerp(c, i / float(n)), BARK, 0.0, S.PLAIN)
	var yaw := atan2(-(c - a).z, (c - a).x)
	for yy in [0.12, 0.22]:
		b.box(Vector3(a.distance_to(c), 0.05, 0.025), (a + c) * 0.5 + Vector3(0, yy, 0), Color("8a6a48"), yaw, S.PLAIN)


# --- farms ---------------------------------------------------------------------------------------

## The olive farm (see _homestead): shed with tools, jars and a sack; yard with a stone olive crusher
## (trapetum), barrels and baskets of olives, a hoe and an old olive tree.
static func _olivefarm(b: Builder) -> void:
	_homestead(b, 0)
	for i in 3:
		_amphora(b, _in_shed(-0.3 + i * 0.2, -0.2), 0.9)
	_sack(b, _in_shed(0.3, -0.15))
	_shed_tools(b)
	var crusher := YARD + Vector3(0.25, 0, -0.15)  # trapetum: a round stone basin and a millstone on a beam
	b.cyl(0.34, 0.2, crusher, Color("c8bca2"), 0.32, 10, S.PLAIN)
	b.cyl(0.28, 0.02, crusher + Vector3(0, 0.2, 0), Color("5a4a3a"), -1.0, 10, S.PLAIN)
	b.add(_wheel_stone(), Transform3D(Basis(Vector3.BACK, PI / 2), crusher + Vector3(0.12, 0.33, 0)), Color("bdb59c"), S.PLAIN)
	b.box(Vector3(0.8, 0.05, 0.05), crusher + Vector3(0, 0.31, 0), WOOD_DARK, 0.0, S.PLAIN)
	_olive_barrel(b, YARD + Vector3(-0.35, 0, 0.1), 1.0)
	_olive_barrel(b, YARD + Vector3(-0.55, 0, -0.15), 0.85)
	for p in [YARD + Vector3(-0.15, 0, 0.35), YARD + Vector3(0.45, 0, 0.3), YARD + Vector3(-0.6, 0, 0.3)]:
		_basket(b, p)
	b.slab(Vector3(0.025, 0.75, 0.025), Transform3D(Basis(Vector3.FORWARD, -0.35), YARD + Vector3(-0.1, 0.34, 0.12)), WOOD, S.PLAIN)  # hoe against the barrel
	b.box(Vector3(0.03, 0.1, 0.12), YARD + Vector3(0.03, 0.02, 0.12), Color("7a7670"), 0.0, S.PLAIN)
	_olive_tree(b, Vector3(-0.95, 0, 0.75), 0.9)
	_tufts(b, [YARD + Vector3(0.7, 0, 0.0), YARD + Vector3(-0.8, 0, -0.3), Vector3(0.9, 0, -0.9)])
	b.spot = YARD + Vector3(-0.1, 0, -0.35)


## Hoe, rake and sickle hung on the back wall of the lean-to, a hoe leaning on its post.
static func _shed_tools(b: Builder) -> void:
	var f := _side()
	for i in 3:
		var tx := -0.3 + i * 0.3
		b.slab(Vector3(0.025, 0.5, 0.025), Transform3D(f.basis, f * Vector3(tx, 0.4, -0.29)), WOOD, S.PLAIN)
		b.slab(Vector3([0.14, 0.2, 0.12][i], 0.04, 0.03), Transform3D(f.basis, f * Vector3(tx, [0.64, 0.66, 0.6][i], -0.27)), Color("7a7670"), S.PLAIN)
	b.slab(Vector3(0.025, 0.72, 0.025), Transform3D(f.basis * Basis(Vector3.RIGHT, 0.3), f * Vector3(0.415, 0.33, 0.475)), WOOD, S.PLAIN)
	b.slab(Vector3(0.12, 0.03, 0.09), Transform3D(f.basis, f * Vector3(0.415, 0.02, 0.6)), Color("7a7670"), S.PLAIN)




# --- workshops -----------------------------------------------------------------------------------



# --- woodland, mines and quarries ----------------------------------------------------------------







# --- by the water ----------------------------------------------------------------------------------

## Fishery / murex hut: nets hung under the lean-to, an upturned boat, oars, drying racks of fish (or vats of
## purple and heaps of shells for the murex dyers), baskets.
## The fishery: a whitewashed cottage on its two shore hexes, nets drying on poles and fish on a rack beside it,
## and a plank jetty on piles out over its two water hexes, with baskets, a bollard and rope (the boat moored
## at its end is added by the game at sea level).
static func _fisher(b: Builder) -> void:
	_cottage(b, _main(), 1.95, 1.1, 0.92, 0.5, 4, LIME, Color("6d7f8c"))
	var j := Transform3D(Basis(Vector3.UP, 0.52), Vector3(0.22, 0, 0.42))  # the jetty, from the door out to sea
	_fb(b, j, Vector3(0.45, 0.05, 1.7), Vector3(0, 0.08, 0), Color("9a7650"))
	for k in 6:
		_fb(b, j, Vector3(0.46, 0.01, 0.02), Vector3(0, 0.105, -0.7 + k * 0.28), Color("6e4a2e"))  # plank seams
	for z in [-0.55, 0.15, 0.8]:
		for x in [-0.2, 0.2]:
			b.cyl(0.04, 2.1, j * Vector3(x, -2.0, z), WOOD_DARK, 0.04, 6, S.PLAIN)  # piles, down into the sea
	b.cyl(0.05, 0.14, j * Vector3(0.17, 0.1, 0.75), WOOD_DARK, 0.06, 6, S.PLAIN)  # bollard and its rope
	b.ball(0.06, j * Vector3(0.05, 0.12, 0.6), Color("b8a070"), 0.4, 6, S.PLAIN)
	for i in 2:
		_basket(b, j * Vector3(-0.1, 0.1, 0.1 + i * 0.25))
	for i in 3:  # the catch in a basket
		b.ball(0.035, j * Vector3(-0.1 + i * 0.03, 0.27, 0.1), Color("9aa3a8"), 1.6, 4, S.PLAIN)
	for x in [-1.25, -0.6]:  # nets drying on poles by the cottage
		b.box(Vector3(0.04, 0.6, 0.04), Vector3(x, 0, 0.55), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(0.7, 0.03, 0.03), Vector3(-0.92, 0.58, 0.55), WOOD, 0.0, S.PLAIN)
	for i in 3:
		b.slab(Vector3(0.2, 0.42, 0.01), Transform3D(Basis(Vector3.UP, 0.15 * i), Vector3(-1.12 + i * 0.2, 0.37, 0.55)), Color("8a8a78").darkened(i * 0.05), S.PLAIN)
	for x in [0.25, 0.75]:  # fish drying on a rack behind
		b.box(Vector3(0.04, 0.45, 0.04), Vector3(x, 0, -1.35), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(0.56, 0.03, 0.03), Vector3(0.5, 0.43, -1.35), WOOD, 0.0, S.PLAIN)
	for i in 4:
		b.box(Vector3(0.05, 0.15, 0.02), Vector3(0.32 + i * 0.12, 0.27, -1.35), Color("9aa3a8"), 0.0, S.PLAIN)
	b.spot = j * Vector3(0.05, 0.1, 0.35)  # on the jetty






# --- buildings with a form of their own -----------------------------------------------------------
# Each says what it is at a glance; they share the rustic detail kit (_mud_face, _old_roof, _rock, props).

## A box in frame f, by its centre (in f's coordinates).
static func _fb(b: Builder, f: Transform3D, size: Vector3, centre: Vector3, c: Color, surf := S.PLAIN) -> void:
	b.slab(size, Transform3D(f.basis, f * centre), c, surf)


## Stone corner blocks up a wall corner (frame f, corner at x, z), alternating long and short.
static func _quoins(b: Builder, f: Transform3D, x: float, z: float, h: float, c := Color("d8ccb0")) -> void:
	var y := 0.06
	var k := 0
	while y + 0.1 < h:
		var w := 0.13 if k % 2 == 0 else 0.08
		_fb(b, f, Vector3(w, 0.1, w), Vector3(x - signf(x) * (w * 0.5 - 0.02), y + 0.05, z - signf(z) * (w * 0.5 - 0.02)), c.darkened(_r(k, int(x * 10) + 7) * 0.1))
		y += 0.115
		k += 1


## A rendered block with weathering on its four faces: w along x, d along z, h high, on frame f's floor.
static func _block(b: Builder, f: Transform3D, w: float, d: float, h: float, s: int, c: Color, y0 := 0.0) -> void:
	_fb(b, f, Vector3(w, h, d), Vector3(0, y0 + h * 0.5, 0), c, S.PLASTER)
	for side in 4:
		var yaw := side * PI / 2
		_mud_face(b, f * Transform3D(Basis(Vector3.UP, yaw), Basis(Vector3.UP, yaw) * Vector3(0, y0, (d if side % 2 == 0 else w) * 0.5)), w if side % 2 == 0 else d, h, s + side, c)


## An arched doorway on a wall facing +z in frame f: dark opening, plank doors, a ring of stone voussoirs.
static func _arch_door(b: Builder, f: Transform3D, p: Vector3, w: float, h: float, wood := WOOD_DARK) -> void:
	_fb(b, f, Vector3(w, h, 0.04), p + Vector3(0, h * 0.5, 0), wood)
	for i in 3:
		_fb(b, f, Vector3(0.012, h - 0.02, 0.01), p + Vector3(-w * 0.3 + i * w * 0.3, h * 0.5, 0.025), Color("3a2a1e"))
	for i in 7:  # the arch stones
		var a := PI * i / 6.0
		var q := p + Vector3(cos(a) * (w * 0.5 + 0.05), h - w * 0.12 + sin(a) * w * 0.3, 0.02)
		b.slab(Vector3(0.09, 0.08, 0.06), Transform3D(f.basis * Basis(Vector3.BACK, a - PI / 2), f * q), Color("d8ccb0").darkened(_r(i, 33) * 0.12), S.PLAIN)
	_rock(b, f, p + Vector3(0, 0.03, 0.12), Vector3(w + 0.1, 0.07, 0.2), Color("c8bca2"), 29)


## A window with shutters on a wall facing +z in frame f.
static func _win(b: Builder, f: Transform3D, p: Vector3, shutter: Color, arched := false) -> void:
	_fb(b, f, Vector3(0.2, 0.24, 0.04), p, INTERIOR)
	if arched:
		b.slab(Vector3(0.2, 0.04, 0.04), Transform3D(f.basis, f * (p + Vector3(0, 0.12, 0))), INTERIOR, S.PLAIN)
		for i in 5:
			var a := PI * i / 4.0
			b.slab(Vector3(0.06, 0.05, 0.05), Transform3D(f.basis * Basis(Vector3.BACK, a - PI / 2), f * (p + Vector3(cos(a) * 0.13, 0.12 + sin(a) * 0.1, 0.01))), Color("d8ccb0"), S.PLAIN)
	else:
		_fb(b, f, Vector3(0.3, 0.06, 0.1), p + Vector3(0, 0.15, 0.01), WOOD_DARK)
	_fb(b, f, Vector3(0.28, 0.04, 0.1), p + Vector3(0, -0.14, 0.03), Color("d8ccb0"))
	for sx in [-1, 1]:
		b.slab(Vector3(0.1, 0.24, 0.02), Transform3D(f.basis * Basis(Vector3.UP, sx * 1.1), f * (p + Vector3(sx * 0.14, 0, 0.05))), shutter if sx < 0 else shutter.lightened(0.1), S.PLAIN)


## Outside stairs of stone up a wall: n steps rising toward +x in frame f from p, with a timber rail.
static func _out_stair(b: Builder, f: Transform3D, p: Vector3, n: int, step := 0.12) -> void:
	for i in n:
		_fb(b, f, Vector3(0.16, step * (i + 1), 0.32), p + Vector3(i * 0.15, step * (i + 1) * 0.5, 0), Color("c8bca2").darkened((i % 3) * 0.04), S.PLAIN)
	for i in 3:
		_fb(b, f, Vector3(0.03, 0.35, 0.03), p + Vector3(i * n * 0.07, step * (i * n / 2.0 + 1) + 0.17, 0.15), WOOD_DARK)
	var run := Vector3(n * 0.15, n * step, 0)
	b.slab(Vector3(run.length(), 0.03, 0.03), Transform3D(f.basis * Basis(Vector3.BACK, atan2(run.y, run.x)), f * (p + run * 0.5 + Vector3(0, 0.38, 0.15))), WOOD, S.PLAIN)


## A mule or donkey: grey-brown body, long ears, a dark mane, legs; yaw turns it, it faces +x.
static func _mule(b: Builder, p: Vector3, yaw: float) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.5), p)
	var coat := Color("8a7a6a")
	b.slab(Vector3(0.42, 0.2, 0.18), Transform3D(f.basis, f * Vector3(0, 0.36, 0)), coat, S.PLAIN)
	b.slab(Vector3(0.16, 0.2, 0.1), Transform3D(f.basis * Basis(Vector3.BACK, 0.7), f * Vector3(0.24, 0.48, 0)), coat, S.PLAIN)  # neck
	b.slab(Vector3(0.16, 0.08, 0.08), Transform3D(f.basis * Basis(Vector3.BACK, -0.4), f * Vector3(0.33, 0.55, 0)), coat.darkened(0.1), S.PLAIN)  # head
	b.slab(Vector3(0.04, 0.05, 0.08), Transform3D(f.basis, f * Vector3(0.39, 0.52, 0)), Color("d8ccb8"), S.PLAIN)  # pale muzzle
	for z in [-0.03, 0.03]:
		b.slab(Vector3(0.025, 0.12, 0.02), Transform3D(f.basis * Basis(Vector3.BACK, -0.3), f * Vector3(0.27, 0.65, z)), coat.darkened(0.15), S.PLAIN)  # ears
	b.slab(Vector3(0.14, 0.03, 0.03), Transform3D(f.basis * Basis(Vector3.BACK, 0.7), f * Vector3(0.22, 0.58, 0)), Color("3a3028"), S.PLAIN)  # mane
	for lx in [-0.16, 0.16]:
		for lz in [-0.06, 0.06]:
			b.slab(Vector3(0.04, 0.27, 0.04), Transform3D(f.basis, f * Vector3(lx, 0.135, lz)), coat.darkened(0.2), S.PLAIN)
	b.slab(Vector3(0.03, 0.16, 0.03), Transform3D(f.basis * Basis(Vector3.BACK, 0.3), f * Vector3(-0.23, 0.32, 0)), Color("3a3028"), S.PLAIN)  # tail
	b.slab(Vector3(0.14, 0.04, 0.22), Transform3D(f.basis, f * Vector3(0.05, 0.47, 0)), Color("7a3a2a"), S.PLAIN)  # a red saddle cloth


# --- logging camp ---------------------------------------------------------------------------------

## The logging camp: a canvas tent with a fire, a long stack of logs held by stakes, and a saw bench where trunks
## are cut up with a two-man saw; trunks waiting, a chopping block with an axe, chips, stumps and a cart.
static func _lumberjack(b: Builder) -> void:
	# the tent, on the back hex
	var t := Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.1, 0, -1.2))
	var canvas := Color("d9cdb0")
	for side in [-1, 1]:
		b.slab(Vector3(0.9, 0.03, 0.62), Transform3D(t.basis * Basis(Vector3.RIGHT, side * 0.85), t * Vector3(0, 0.3, side * 0.21)), canvas.darkened(0.08 if side > 0 else 0.0), S.PLAIN)
	b.add(_tent_end(), Transform3D(t.basis * Basis(Vector3.UP, PI / 2), t * Vector3(-0.45, 0.0, 0)), canvas.darkened(0.04), S.PLAIN)
	b.add(_tent_end(), Transform3D(t.basis * Basis(Vector3.UP, PI / 2), t * Vector3(0.45, 0.0, 0)), INTERIOR, S.PLAIN)  # the open end, dark inside
	for x in [-0.5, 0.5]:
		_fb(b, t, Vector3(0.03, 0.66, 0.03), Vector3(x, 0.33, 0), WOOD_DARK)
	_fb(b, t, Vector3(1.1, 0.03, 0.03), Vector3(0, 0.64, 0), WOOD_DARK)  # ridge pole
	for i in 4:  # guy ropes to pegs
		var peg := Vector3((-0.4 + (i % 2) * 0.8), 0.02, (1 if i < 2 else -1) * 0.65)
		_fb(b, t, Vector3(0.03, 0.06, 0.03), peg, WOOD)
		var top := Vector3(peg.x, 0.45, peg.z * 0.4)
		var d := top - peg
		b.slab(Vector3(0.008, d.length(), 0.008), Transform3D(t.basis * Basis(Vector3.RIGHT, -atan2(d.z, d.y)), t * ((peg + top) * 0.5)), Color("c9b48a"), S.PLAIN)
	_fb(b, t, Vector3(0.5, 0.04, 0.3), Vector3(0.1, 0.02, 0), Color("7a5a3a"))  # a bedroll inside
	# the camp fire, ringed with stones, a pot on a tripod
	var fire := Vector3(0.75, 0, -0.75)
	for i in 7:
		_rock(b, Transform3D(), fire + Vector3(cos(i * 0.9) * 0.17, 0.03, sin(i * 0.9) * 0.17), Vector3(0.08, 0.06, 0.07), _rock_tone(i), 200 + i)
	b.cyl(0.1, 0.02, fire, Color("3a3028"), -1.0, 8, S.PLAIN)
	b.ball(0.05, fire + Vector3(0, 0.04, 0), Color("e8902a"), 1.4, 5, S.PLAIN)
	for a in 3:
		_limb(b, fire + Vector3(cos(a * TAU / 3), 0, sin(a * TAU / 3)) * 0.2, fire + Vector3(0, 0.42, 0), 0.012, 0.01, BARK)
	b.cyl(0.07, 0.1, fire + Vector3(0, 0.15, 0), Color("3a3a38"), 0.08, 8, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.4, 0.14, 0.14), fire + Vector3(-0.35, 0.07, 0.1), Color("8a6040"))  # a log to sit on
	# the stack of logs, on the left hex, held between stakes
	var pile := Transform3D(Basis(Vector3.UP, PI / 2 - 0.25), Vector3(-0.95, 0, 0.05))
	for r in 4:
		for c in 5 - r:
			var p := Vector3(0, 0.08 + r * 0.14, -0.3 + c * 0.15 + r * 0.075)
			b.add(_trunk(0.075, 1.15), Transform3D(pile.basis * Basis(Vector3.BACK, PI / 2), pile * p), Color("7a5a40").lightened(_r(r * 5 + c, 201) * 0.12), S.PLAIN)
			b.cyl(0.06, 0.01, pile * (p + Vector3(0.58, 0, 0)), Color("d8b888"), -1.0, 7, S.PLAIN)  # the cut ends
	for z in [-0.42, 0.42]:
		for x in [-0.45, 0.45]:
			_fb(b, pile, Vector3(0.04, 0.7, 0.04), Vector3(x, 0.35, z), BARK)
	# the saw bench, on the right hex: a trunk on two trestles, a two-man saw half through it
	var saw := Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.85, 0, 0.1))
	for x in [-0.35, 0.35]:
		for z in [-0.1, 0.1]:
			b.slab(Vector3(0.04, 0.45, 0.04), Transform3D(saw.basis * Basis(Vector3.RIGHT, z * 3.5), saw * Vector3(x, 0.2, z)), WOOD, S.PLAIN)
		_fb(b, saw, Vector3(0.06, 0.06, 0.28), Vector3(x, 0.4, 0), WOOD_DARK)
	b.add(_trunk(0.11, 1.3), Transform3D(saw.basis * Basis(Vector3.BACK, PI / 2), saw * Vector3(0.05, 0.53, 0)), Color("7a5a40"), S.PLAIN)
	_fb(b, saw, Vector3(0.02, 0.5, 0.012), Vector3(0.12, 0.5, 0.0), Color("9aa0a4"))  # the blade
	for y in [0.25, 0.76]:
		_fb(b, saw, Vector3(0.025, 0.025, 0.2), Vector3(0.12, y, 0), WOOD)  # its handles
	for i in 8:  # sawdust and chips under it
		b.ball(0.04, saw * Vector3(0.12 + (_r(i, 202) - 0.5) * 0.4, 0.0, (_r(i, 203) - 0.5) * 0.4), Color("d8b888"), 0.3, 5, S.PLAIN)
	for i in 4:  # cut rounds and split wood
		b.cyl(0.1, 0.12, saw * Vector3(-0.55 + i * 0.12, 0, 0.35 + (i % 2) * 0.1), Color("8a6040"), -1.0, 7, S.PLAIN)
	# trunks waiting on the front hex, bark on, branches lopped
	for i in 3:
		var y := 0.1 + (i / 2) * 0.17
		b.add(_trunk(0.1, 1.5), Transform3D(Basis(Vector3.UP, 0.15) * Basis(Vector3.BACK, PI / 2), Vector3(-0.15, y, 1.2 + (i % 2) * 0.22 + (i / 2) * 0.11)), BARK.lightened(0.05 * i), S.PLAIN)
		b.cyl(0.085, 0.01, Vector3(0.6, y, 1.08 + (i % 2) * 0.22 + (i / 2) * 0.11), Color("d8b888"), -1.0, 7, S.PLAIN)
	b.cyl(0.18, 0.25, Vector3(0.5, 0, 0.75), Color("a07850"), -1, 8, S.PLAIN)  # chopping block with an axe in it
	b.slab(Vector3(0.025, 0.45, 0.025), Transform3D(Basis(Vector3.BACK, 0.6), Vector3(0.6, 0.38, 0.75)), WOOD, S.PLAIN)
	b.box(Vector3(0.1, 0.07, 0.03), Vector3(0.5, 0.25, 0.75), Color("6a6a68"), 0.5, S.PLAIN)
	for i in 3:  # stumps where the camp was cleared
		var p: Vector3 = [Vector3(-0.6, 0, -0.75), Vector3(0.3, 0, 1.9), Vector3(-0.75, 0, 0.95)][i]
		b.cyl(0.12, 0.12 + i * 0.03, p, BARK, 0.1, 7, S.PLAIN)
		b.cyl(0.1, 0.01, p + Vector3(0, 0.12 + i * 0.03, 0), Color("c9a070"), -1.0, 7, S.PLAIN)
	_tufts(b, [Vector3(-0.3, 0, -0.5), Vector3(0.9, 0, 0.9), Vector3(-0.5, 0, 1.6), Vector3(0.6, 0, -1.6)])
	b.spot = Vector3(0.6, 0, 0.35)


static func _tent_end() -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(0.82, 0.62, 0.02)
	return m


static func _trunk(r: float, length: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r * 0.85
	m.bottom_radius = r
	m.height = length
	m.radial_segments = 7
	m.rings = 1
	return m


# --- mule mill --------------------------------------------------------------------------------------

## A mule mill, open to the sky as at Pompeii: an hourglass millstone on its base, a mule harnessed to the beam
## walking its worn ring inside a kerb of stones; a store for grain and flour on the right hex, sacks, a sieve on
## a bench, a cart.
static func _mill(b: Builder) -> void:
	var c := Vector3(-0.3, 0, -0.55)
	b.cyl(1.0, 0.08, c, Color("b8a888"), -1.0, 6, S.PLAIN)  # the floor, and the worn ring the mule walks
	b.cyl(0.85, 0.01, c + Vector3(0, 0.08, 0), Color("9a8868"), -1.0, 16, S.PLAIN)
	b.cyl(0.55, 0.012, c + Vector3(0, 0.08, 0), Color("b8a888"), -1.0, 16, S.PLAIN)
	b.cyl(0.32, 0.2, c + Vector3(0, 0.08, 0), Color("a8a090"), -1.0, 10, S.PLAIN)  # base
	b.cyl(0.14, 0.32, c + Vector3(0, 0.28, 0), Color("8a8478"), 0.28, 10, S.PLAIN)  # the hourglass stone
	b.cyl(0.28, 0.32, c + Vector3(0, 0.6, 0), Color("8a8478"), 0.14, 10, S.PLAIN)
	b.cyl(0.2, 0.02, c + Vector3(0, 0.92, 0), Color("ebe3cc"), -1.0, 10, S.PLAIN)  # grain in the hopper
	var yaw := -2.3  # the beam points out toward the front left, so the mule is in view
	var beam := Vector3(cos(yaw), 0, -sin(yaw))
	b.slab(Vector3(1.6, 0.06, 0.06), Transform3D(Basis(Vector3.UP, yaw), c + Vector3(0, 0.55, 0)), WOOD_DARK, S.PLAIN)  # the beam through the stone
	_mule(b, c + beam * 0.75 + Vector3(0, 0.08, 0), yaw - PI / 2)
	b.slab(Vector3(0.015, 0.015, 0.3), Transform3D(Basis(Vector3.UP, yaw), c + beam * 0.72 + Vector3(0, 0.5, 0)), Color("5a4030"), S.PLAIN)  # harness
	for i in 14:  # a low kerb of stones round the mule's path
		var a := i * TAU / 14
		_rock(b, Transform3D(), c + Vector3(cos(a), 0.1, sin(a)) * 1.0 + Vector3(0, 0.05, 0), Vector3(0.16, 0.12, 0.12), _rock_tone(i), 210 + i)
	_tool(b, c + Vector3(-0.6, 0.08, 0.55), -0.2, WOOD_DARK, Vector3(0.04, 0.04, 0.04))  # the driver's switch
	# the grain store on the right hex
	var st := Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.95, 0, 0.15))
	_block(b, st, 0.8, 0.7, 0.75, 31, MUD)
	_old_roof(b, st, 0.8, 0.7, 0.75, 0.32)
	_arch_door(b, st, Vector3(0, 0, 0.37), 0.32, 0.5)
	# the front hex: sacks of flour, a sieve on a bench, a cart
	for i in 5:
		_sack(b, Vector3(-0.55 + (i % 3) * 0.24, (i / 3) * 0.18, 1.0 + (i / 3) * 0.05), Color("efe6d0"))
	_fb(b, Transform3D(), Vector3(0.5, 0.05, 0.2), Vector3(0.15, 0.3, 1.55), WOOD)
	for x in [-0.07, 0.37]:
		_fb(b, Transform3D(), Vector3(0.04, 0.3, 0.15), Vector3(x, 0.15, 1.55), WOOD_DARK)
	b.cyl(0.11, 0.05, Vector3(0.15, 0.33, 1.55), Color("c9b48a"), -1.0, 10, S.PLAIN)  # the sieve
	_cart(b, Vector3(0.55, 0, 1.15), 2.4, Color("efe6d0"))
	_tufts(b, [Vector3(-0.9, 0, 0.85), Vector3(0.8, 0, -0.95), Vector3(-0.2, 0, 1.95)])
	b.spot = c + Vector3(0.75, 0.08, 0.3)


# --- grape farm (after references/grape-farm.jpg) ---------------------------------------------------

## A tall two-storey stone farmhouse with a steep mossy roof and chimney, a long low wing with a plank awning, an
## arched door with a vine over it; vine rows on posts on the right hex; the treading vat, crates of grapes and
## barrels in the yard; a low stone wall with flowers.
static func _vinefarm(b: Builder) -> void:
	var tower := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.1, 0, -1.15))
	_block(b, tower, 0.85, 0.8, 1.45, 41, Color("dccbae"))
	_fb(b, tower, Vector3(0.89, 0.16, 0.84), Vector3(0, 0.08, 0), Color("a8977a"), S.PLASTER)
	for x in [-0.425, 0.425]:
		for z in [-0.4, 0.4]:
			_quoins(b, tower, x, z, 1.45)
	_old_roof(b, tower, 0.85, 0.8, 1.45, 0.55)
	_fb(b, tower, Vector3(0.16, 0.4, 0.16), Vector3(0.25, 1.95, -0.1), Color("c8b898"), S.PLASTER)  # chimney
	_fb(b, tower, Vector3(0.2, 0.05, 0.2), Vector3(0.25, 2.16, -0.1), Color("b0583a"))
	_win(b, tower, Vector3(-0.15, 1.05, 0.42), Color("5f7f6a"))
	_win(b, tower, Vector3(0.22, 1.05, 0.42), Color("5f7f6a"))
	_arch_door(b, tower, Vector3(0.05, 0, 0.42), 0.32, 0.62)
	b.cyl(0.08, 0.02, tower * Vector3(0.05, 0.82, 0.43), Color("c8bca2"), -1.0, 10, S.PLAIN)  # a carved roundel over it
	for i in 5:  # the vine over the door
		b.card(tower * Vector3(-0.3 + i * 0.12, 0.72 + (i % 2) * 0.1, 0.46), Vector2(0.24, 0.22), LEAF if i % 2 else LEAF_DARK, C.VINE, tower.basis * Vector3(0, 0.3, 1))
	var wing := Transform3D(Basis(Vector3.UP, 0.5 + PI / 2), Vector3(-0.75, 0, -0.15))
	_block(b, wing, 1.25, 0.75, 0.78, 43, Color("dccbae"))
	_fb(b, wing, Vector3(1.29, 0.14, 0.79), Vector3(0, 0.07, 0), Color("a8977a"), S.PLASTER)
	_old_roof(b, wing, 1.25, 0.75, 0.78, 0.38)
	_fb(b, wing, Vector3(0.36, 0.55, 0.04), Vector3(0.2, 0.28, 0.39), WOOD_DARK)  # a barn door, half open
	b.slab(Vector3(0.18, 0.55, 0.03), Transform3D(wing.basis * Basis(Vector3.UP, -0.9), wing * Vector3(0.45, 0.28, 0.46)), WOOD, S.PLAIN)
	var aw := wing * Transform3D(Basis(), Vector3(-0.35, 0, 0.62))  # a plank awning on two posts
	for x in [-0.25, 0.25]:
		_fb(b, aw, Vector3(0.05, 0.6, 0.05), Vector3(x, 0.3, 0.18), WOOD)
	b.slab(Vector3(0.7, 0.04, 0.5), Transform3D(aw.basis * Basis(Vector3.RIGHT, 0.3), aw * Vector3(0, 0.64, 0.0)), Color("8a6a48"), S.PLAIN)
	for i in 6:
		_fb(b, aw, Vector3(0.01, 0.045, 0.5), Vector3(-0.3 + i * 0.12, 0.66, 0.0), Color("6a4e34"))
	for i in 2:
		_olive_barrel(b, aw * Vector3(-0.1 + i * 0.22, 0, 0.1), 0.9)
	# vine rows on the right hex
	for row in 3:
		var z0 := -0.45 + row * 0.35
		for k in 4:
			var p := Vector3(0.55 + k * 0.22, 0, z0 + k * 0.06)
			_fb(b, Transform3D(), Vector3(0.035, 0.5, 0.035), p + Vector3(0, 0.25, 0), BARK)
			b.card(p + Vector3(0.05, 0.36, 0), Vector2(0.3, 0.28), LEAF if (k + row) % 2 else LEAF_DARK, C.VINE, Vector3(0, 0.5, 1))
			for g in 2:
				b.ball(0.035, p + Vector3(0.06 + g * 0.05, 0.24, 0.05), Color("4a3a6a"), 1.3, 5, S.PLAIN)
		b.slab(Vector3(0.75, 0.012, 0.012), Transform3D(Basis(Vector3.UP, -0.27), Vector3(0.88, 0.46, z0 + 0.09)), Color("c9b48a"), S.PLAIN)  # the wire
	# the yard: treading vat, crates of grapes, barrels
	var vat := Vector3(-0.3, 0, 1.25)
	_tub(b, vat, 0.38, Color("4a3a6a"))
	for i in 2:
		b.slab(Vector3(0.82, 0.05, 0.06), Transform3D(Basis(Vector3.UP, 0.4 + i * 0.5), vat + Vector3(0, 0.26, 0)), WOOD_DARK, S.PLAIN)
	for i in 12:
		b.ball(0.04, vat + Vector3(cos(i) * 0.25 * _r(i, 220), 0.24, sin(i) * 0.25 * _r(i, 221)), Color("5b3a6a"), 1.0, 4, S.PLAIN)
	for i in 3:
		var p := Vector3(0.25 + i * 0.25, 0, 0.95 + (i % 2) * 0.2)
		_crate(b, p, 0.3 * i)
		for g in 4:
			b.ball(0.04, p + Vector3(-0.07 + (g % 2) * 0.14, 0.26, -0.07 + (g / 2) * 0.14), Color("5b3a6a"), 1.0, 4, S.PLAIN)
	_olive_barrel(b, Vector3(0.35, 0, 1.6), 1.0)
	b.slab(Vector3(0.025, 0.6, 0.025), Transform3D(Basis(Vector3.FORWARD, -0.3), Vector3(0.6, 0.28, 1.45)), WOOD, S.PLAIN)  # a shovel
	# a low stone wall with a planter of flowers along the left edge of the yard
	for i in 5:
		_rock(b, Transform3D(), Vector3(-0.85 + i * 0.1, 0.1, 1.55 + i * 0.12), Vector3(0.2, 0.2, 0.16), _rock_tone(i), 225 + i)
	for i in 3:
		b.card(Vector3(-0.75 + i * 0.12, 0.3, 1.6 + i * 0.13), Vector2(0.24, 0.2), FLOWERS[2], C.BLOOM, Vector3.UP)
	_tree(b, Vector3(0.65, 0, -1.25), 0.9, LEAF_DARK, C.LEAF, 8)
	_tufts(b, [Vector3(0.95, 0, 0.7), Vector3(-0.9, 0, 0.7), Vector3(0.2, 0, 1.95)])
	b.spot = Vector3(-0.05, 0, 0.75)


# --- bakery (after references/bakery.jpg) -----------------------------------------------------------

## A two-storey bakery: a stone ground floor with a big arched double door, a pink plastered upper floor with
## green shutters and an arched window, a tiled roof with a chimney pot, outside stairs to a porch; a tall round
## stone oven chimney beside a shingled lean-to over the bread oven (fire glowing), shelves of loaves, barrels, a
## peel, flour sacks, a bench, a cypress and a flowering oleander.
static func _bakery(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.15, 0, -0.75))
	var w := 1.45
	var d := 0.95
	_fb(b, f, Vector3(w, 0.65, d), Vector3(0, 0.325, 0), Color("c8bca2"), S.STONE)  # stone ground floor
	for i in 10:  # its stones, picked out
		_fb(b, f, Vector3(0.18, 0.09, 0.012), Vector3(-0.6 + (i % 5) * 0.3 + (i / 5) * 0.12, 0.16 + (i / 5) * 0.28, d * 0.5 + 0.006), Color("b0a488").darkened(_r(i, 230) * 0.1))
	_block(b, f, w, d, 0.6, 51, Color("d89a86"), 0.65)  # pink plaster upper floor
	_fb(b, f, Vector3(w + 0.06, 0.06, d + 0.06), Vector3(0, 0.66, 0), Color("b0a488"))  # string course
	_old_roof(b, f, w, d, 1.25, 0.45)
	_fb(b, f, Vector3(0.18, 0.35, 0.18), Vector3(0.45, 1.85, -0.15), Color("d89a86"), S.PLASTER)  # chimney with a little tiled hood
	b.cyl(0.16, 0.1, f * Vector3(0.45, 2.02, -0.15), Color("b0583a"), 0.0, 4, S.PLAIN)
	_arch_door(b, f, Vector3(-0.2, 0, d * 0.5 + 0.02), 0.45, 0.55)
	_win(b, f, Vector3(-0.3, 0.95, d * 0.5 + 0.02), Color("4f7a5a"))
	_win(b, f, Vector3(0.15, 0.95, d * 0.5 + 0.02), Color("4f7a5a"), true)
	# a porch on posts at the right end, reached by outside stairs
	var porch := f * Transform3D(Basis(), Vector3(w * 0.5 + 0.22, 0, 0.1))
	_fb(b, porch, Vector3(0.45, 0.06, 0.7), Vector3(0, 0.65, 0), Color("c8bca2"))
	_fb(b, porch, Vector3(0.45, 0.65, 0.7), Vector3(0, 0.325, 0), Color("b8ac92"), S.STONE)
	for z in [-0.3, 0.3]:
		_fb(b, porch, Vector3(0.07, 0.55, 0.07), Vector3(0.18, 0.95, z), Color("e8dcc4"))
	b.slab(Vector3(0.55, 0.04, 0.85), Transform3D(porch.basis * Basis(Vector3.BACK, -0.35), porch * Vector3(0.05, 1.28, 0)), Color("b0583a"), S.TILES)
	_out_stair(b, Transform3D(f.basis * Basis(Vector3.UP, PI / 2), f * Vector3(w * 0.5 + 0.22, 0, 0.95)), Vector3.ZERO, 5)
	b.slab(Vector3(0.03, 0.3, 0.25), Transform3D(f.basis, f * Vector3(w * 0.5 + 0.48, 1.0, 0.0)), Color("3a3430"), S.PLAIN)  # a bracket with a sign
	_fb(b, f, Vector3(0.2, 0.14, 0.02), Vector3(w * 0.5 + 0.52, 0.82, 0.08), Color("c98a4a"))
	# the oven: a round stone chimney on the left, a shingled lean-to over the oven mouth
	var ov := f * Vector3(-w * 0.5 - 0.35, 0, -0.1)
	b.cyl(0.24, 1.9, ov, Color("c8bca2"), 0.18, 9, S.PLASTER)
	b.cyl(0.2, 0.12, ov + Vector3(0, 1.9, 0), Color("b0583a"), 0.0, 6, S.PLAIN)
	for i in 3:
		b.ball(0.08 + i * 0.04, ov + Vector3(0.05 + i * 0.08, 2.1 + i * 0.22, -i * 0.04), Color(0.8, 0.79, 0.76).lightened(i * 0.05), 0.8, 6, S.PLAIN)
	var shed := Transform3D(f.basis, f * Vector3(-w * 0.5 - 0.35, 0, 0.55))
	_fb(b, shed, Vector3(0.6, 0.4, 0.3), Vector3(0, 0.2, -0.35), Color("b8ac92"), S.PLAIN)  # the oven body
	b.ball(0.24, shed * Vector3(0, 0.38, -0.35), Color("b8ac92"), 0.7, 8, S.PLAIN)
	_fb(b, shed, Vector3(0.22, 0.16, 0.04), Vector3(0, 0.18, -0.19), Color("e8702a"))  # the fire
	for x in [-0.32, 0.32]:
		_fb(b, shed, Vector3(0.05, 0.72, 0.05), Vector3(x, 0.36, 0.3), WOOD_DARK)
	b.slab(Vector3(0.85, 0.04, 0.9), Transform3D(shed.basis * Basis(Vector3.RIGHT, 0.32), shed * Vector3(0, 0.82, -0.05)), Color("8a7a68"), S.PLAIN)  # shingles
	for i in 7:
		_fb(b, shed, Vector3(0.85, 0.015, 0.03), Vector3(0, 0.86 - i * 0.04, 0.3 - i * 0.12), Color("6a5a4a"))
	for r in 2:  # shelves of loaves along the wall
		_fb(b, shed, Vector3(0.3, 0.03, 0.12), Vector3(-0.3, 0.3 + r * 0.22, -0.1), WOOD)
		for i in 3:
			b.ball(0.045, shed * Vector3(-0.4 + i * 0.09, 0.34 + r * 0.22, -0.1), Color("c98a4a"), 0.6, 6, S.PLAIN)
	b.slab(Vector3(0.025, 0.75, 0.025), Transform3D(shed.basis * Basis(Vector3.BACK, 0.25), shed * Vector3(0.3, 0.38, 0.05)), WOOD, S.PLAIN)  # the peel
	_fb(b, shed, Vector3(0.14, 0.02, 0.18), Vector3(0.39, 0.02, 0.05), WOOD)
	# the yard
	_olive_barrel(b, Vector3(0.0, 0, 0.75), 1.0)
	_tub(b, Vector3(0.25, 0, 0.9), 0.12, Color("6a90a0"))
	for i in 4:
		_sack(b, Vector3(-0.35 + (i % 2) * 0.2, 0, 1.3 + (i / 2) * 0.2), Color("efe6d0"))
	_fb(b, Transform3D(), Vector3(0.6, 0.05, 0.18), Vector3(0.4, 0.25, 1.4), WOOD)  # a bench
	for x in [0.15, 0.65]:
		_fb(b, Transform3D(), Vector3(0.05, 0.25, 0.15), Vector3(x, 0.125, 1.4), WOOD_DARK)
	_woodpile(b, Vector3(-0.85, 0, 0.75), 3, 4)
	_cypress(b, Vector3(-1.0, 0, -0.85), 1.9)
	for i in 4:  # an oleander in flower
		var p := Vector3(0.95, 0, 0.35)
		b.card(p + Vector3(cos(i * 1.6) * 0.12, 0.22 + (i % 2) * 0.15, sin(i * 1.6) * 0.1), Vector2(0.4, 0.36), LEAF_DARK, C.BUSH, Vector3(0, 1, 0.4))
		b.card(p + Vector3(cos(i * 1.6) * 0.14, 0.34 + (i % 2) * 0.15, sin(i * 1.6) * 0.12 + 0.05), Vector2(0.3, 0.24), FLOWERS[1], C.BLOOM, Vector3(0, 1, 0.4))
	_tufts(b, [Vector3(0.7, 0, 1.8), Vector3(-0.7, 0, 1.5)])
	b.spot = Vector3(-0.35, 0, 0.6)


# --- warehouse (after references/warehouse.jpg, warehouse1.jpg) -------------------------------------

## The inland warehouse: a stone and whitewash ground floor with a terracotta-plastered upper storey jutting out on
## timber joists, a balcony with a rail, outside stairs, shuttered round-topped windows, lanterns, climbing
## leaves, and the goods outside: crates, barrels, bales and a loaded cart.
static func _storehouse(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.25), Vector3(-0.2, 0, -0.7))
	var w := 1.7
	var d := 1.0
	_block(b, f, w, d, 0.72, 61, Color("ebe2d0"))  # ground floor, whitewashed over stone
	for i in 6:  # stone showing at the foot and corners
		_rock(b, f, Vector3(-0.8 + i * 0.32, 0.08, d * 0.5 + 0.02), Vector3(0.24, 0.16, 0.06), Color("a8a090"), 240 + i)
	for x in [-w * 0.5, w * 0.5]:
		for z in [-d * 0.5, d * 0.5]:
			_quoins(b, f, x, z, 0.72, Color("a8a090"))
	for i in 7:  # the joists under the jetty
		_fb(b, f, Vector3(0.07, 0.07, d + 0.3), Vector3(-0.78 + i * 0.26, 0.76, 0.05), WOOD_DARK)
	var up := f * Transform3D(Basis(), Vector3(0, 0, 0.12))
	_block(b, up, w + 0.1, d + 0.1, 0.62, 63, Color("c8704a"), 0.8)  # the terracotta upper floor
	_fb(b, up, Vector3(w + 0.14, 0.07, d + 0.14), Vector3(0, 0.82, 0), WOOD)
	_fb(b, up, Vector3(w + 0.14, 0.07, d + 0.14), Vector3(0, 1.42, 0), WOOD)
	for x in [-0.75, -0.25, 0.25, 0.75]:  # timber posts in the upper wall
		_fb(b, up, Vector3(0.06, 0.6, 0.02), Vector3(x, 1.12, (d + 0.1) * 0.5 + 0.01), WOOD_DARK)
	_old_roof(b, up, w + 0.1, d + 0.1, 1.45, 0.5)
	_fb(b, up, Vector3(0.16, 0.45, 0.16), Vector3(-0.6, 2.0, -0.2), Color("c8704a"), S.PLASTER)  # chimney
	_win(b, up, Vector3(-0.5, 1.1, (d + 0.1) * 0.5 + 0.02), Color("a07040"), true)
	_win(b, up, Vector3(0.5, 1.1, (d + 0.1) * 0.5 + 0.02), Color("a07040"), true)
	# the balcony across the middle of the upper floor
	_fb(b, up, Vector3(0.6, 0.05, 0.25), Vector3(0, 0.85, (d + 0.1) * 0.5 + 0.12), WOOD)
	for i in 6:
		_fb(b, up, Vector3(0.025, 0.25, 0.025), Vector3(-0.27 + i * 0.11, 0.98, (d + 0.1) * 0.5 + 0.23), Color("6a6a68"))
	_fb(b, up, Vector3(0.62, 0.03, 0.03), Vector3(0, 1.1, (d + 0.1) * 0.5 + 0.23), WOOD_DARK)
	_fb(b, up, Vector3(0.3, 0.5, 0.03), Vector3(0, 1.08, (d + 0.1) * 0.5 + 0.01), INTERIOR)
	# ground floor front: a wide plank door and a window, lanterns either side
	_fb(b, f, Vector3(0.5, 0.58, 0.04), Vector3(-0.35, 0.29, d * 0.5 + 0.02), WOOD_DARK)
	_fb(b, f, Vector3(0.012, 0.56, 0.02), Vector3(-0.35, 0.29, d * 0.5 + 0.045), Color("2a1e16"))
	_fb(b, f, Vector3(0.62, 0.08, 0.1), Vector3(-0.35, 0.62, d * 0.5 + 0.04), WOOD_DARK)
	_win(b, f, Vector3(0.45, 0.38, d * 0.5 + 0.02), Color("a07040"))
	for x in [-0.68, 0.0]:
		_fb(b, f, Vector3(0.02, 0.1, 0.12), Vector3(x, 0.52, d * 0.5 + 0.07), Color("3a3430"))
		_fb(b, f, Vector3(0.07, 0.1, 0.07), Vector3(x, 0.45, d * 0.5 + 0.12), Color("f0c060"))
	_out_stair(b, Transform3D(f.basis * Basis(Vector3.UP, PI), f * Vector3(w * 0.5 + 0.2, 0, -0.05)), Vector3.ZERO, 6)
	for i in 6:  # leaves climbing the corners
		b.card(f * Vector3(-w * 0.5 + 0.05, 0.2 + i * 0.2, d * 0.5 + 0.06), Vector2(0.26, 0.28), LEAF if i % 2 else LEAF_DARK, C.VINE, f.basis * Vector3(0.3, 0.3, 1))
	# the goods outside
	for i in 3:
		_crate(b, Vector3(-0.75 + i * 0.32, 0, 0.35), 0.1 * i, Color("b88a50"))
	_crate(b, Vector3(-0.6, 0.24, 0.35), 0.4, Color("c8a050"))
	for i in 3:
		_olive_barrel(b, Vector3(0.35 + i * 0.22, 0, 0.45 + (i % 2) * 0.15), 0.9)
	for i in 3:  # bales
		_fb(b, Transform3D(Basis(Vector3.UP, 0.3), Vector3()), Vector3(0.3, 0.18, 0.22), Vector3(-0.4 + i * 0.05, 0.09 + i * 0.18 * 0, 1.05 + i * 0.25), Color("d8c79a"))
	_cart(b, Vector3(0.35, 0, 1.25), 0.4, Color("d8c79a"))
	for i in 3:
		b.card(Vector3(-0.95 + i * 0.12, 0.15, 0.4), Vector2(0.3, 0.26), LEAF, C.BUSH, Vector3(0, 1, 0.3))
	_tufts(b, [Vector3(0.9, 0, 0.9), Vector3(-0.8, 0, 1.4), Vector3(0.0, 0, 1.95)])
	b.spot = Vector3(0.05, 0, 0.85)


# --- grain farm (after references/farm-wheat.jpg) ---------------------------------------------------

## An L-shaped farmstead round a courtyard: a tall main barn with a big arched door, a lower side wing with stable
## doors and stone corners, a tall stone chimney, a vine pergola over a table, and a threshing floor with a sledge;
## sheaves and sacks.
static func _grainfarm(b: Builder) -> void:
	var main := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.35, 0, -0.95))
	_block(b, main, 1.6, 0.85, 1.05, 71, Color("efe4cc"))
	for x in [-0.8, 0.8]:
		for z in [-0.425, 0.425]:
			_quoins(b, main, x, z, 1.05)
	_old_roof(b, main, 1.6, 0.85, 1.05, 0.5)
	_fb(b, main, Vector3(0.55, 0.75, 0.04), Vector3(0.1, 0.375, 0.44), Color("2a2a2e"))  # the big arched doorway, glazed dark
	for i in 4:
		_fb(b, main, Vector3(0.012, 0.75, 0.01), Vector3(-0.08 + i * 0.12, 0.375, 0.465), Color("5a5a5a"))
	for i in 7:
		var a := PI * i / 6.0
		b.slab(Vector3(0.09, 0.08, 0.06), Transform3D(main.basis * Basis(Vector3.BACK, a - PI / 2), main * Vector3(0.1 + cos(a) * 0.32, 0.72 + sin(a) * 0.15, 0.45)), Color("d8ccb0"), S.PLAIN)
	for sx in [-1, 1]:  # barn doors folded back
		b.slab(Vector3(0.22, 0.65, 0.03), Transform3D(main.basis * Basis(Vector3.UP, sx * 1.3), main * Vector3(0.1 + sx * 0.38, 0.33, 0.52)), WOOD, S.PLAIN)
	_fb(b, main, Vector3(0.24, 1.9, 0.24), Vector3(-0.72, 0.95, -0.25), Color("c8bca2"), S.STONE)  # tall stone chimney with a copper cap
	b.cyl(0.18, 0.15, main * Vector3(-0.72, 1.9, -0.25), Color("8a5a3a"), 0.0, 4, S.PLAIN)
	var wing := Transform3D(Basis(Vector3.UP, 0.5 - PI / 2), Vector3(0.75, 0, -0.1))
	_block(b, wing, 1.1, 0.7, 0.72, 73, Color("efe4cc"))
	for x in [-0.55, 0.55]:
		for z in [-0.35, 0.35]:
			_quoins(b, wing, x, z, 0.72)
	_old_roof(b, wing, 1.1, 0.7, 0.72, 0.35)
	for x in [-0.25, 0.25]:  # stable doors
		_fb(b, wing, Vector3(0.28, 0.5, 0.04), Vector3(x, 0.25, 0.37), WOOD)
		for k in 2:
			b.slab(Vector3(0.012, 0.5, 0.01), Transform3D(wing.basis * Basis(Vector3.BACK, (k - 0.5) * 1.0), wing * Vector3(x, 0.25, 0.395)), WOOD_DARK, S.PLAIN)
	# the courtyard: a pergola with a vine over a table, the threshing floor
	var pg := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.4, 0, 0.45))
	for x in [-0.35, 0.35]:
		for z in [-0.25, 0.25]:
			_fb(b, pg, Vector3(0.05, 0.75, 0.05), Vector3(x, 0.375, z), WOOD)
	for i in 5:
		_fb(b, pg, Vector3(0.04, 0.04, 0.65), Vector3(-0.36 + i * 0.18, 0.77, 0), WOOD_DARK)
	for i in 6:
		b.card(pg * Vector3(-0.3 + (i % 3) * 0.3, 0.82, -0.15 + (i / 3) * 0.3), Vector2(0.36, 0.3), LEAF if i % 2 else LEAF_DARK, C.VINE, Vector3.UP)
	_fb(b, pg, Vector3(0.5, 0.04, 0.25), Vector3(0, 0.3, 0), WOOD)
	for x in [-0.2, 0.2]:
		_fb(b, pg, Vector3(0.04, 0.3, 0.2), Vector3(x, 0.15, 0), WOOD_DARK)
	var floor := Vector3(0.3, 0, 1.25)
	b.cyl(0.55, 0.04, floor, Color("d2c3a0"), -1.0, 14, S.PLAIN)
	b.cyl(0.35, 0.005, floor + Vector3(0, 0.04, 0), Color("c4b48e"), -1.0, 14, S.PLAIN)
	for i in 12:
		_rock(b, Transform3D(), floor + Vector3(cos(i * TAU / 12) * 0.56, 0.03, sin(i * TAU / 12) * 0.56), Vector3(0.11, 0.07, 0.09), _rock_tone(i), 250 + i)
	b.box(Vector3(0.45, 0.05, 0.25), floor + Vector3(0.05, 0.04, 0.0), WOOD, 0.3, S.PLAIN)  # threshing sledge
	for i in 7:
		b.card(floor + Vector3(cos(i) * 0.3, 0.08, sin(i) * 0.3), Vector2(0.3, 0.16), Color("d9bd62"), C.STALKS, Vector3.UP)
	for i in 3:  # stooks of sheaves and sacks of grain
		var p := Vector3(-0.55 + i * 0.16, 0, 1.3 + i * 0.1)
		b.cyl(0.02, 0.38, p, Color("c9a850"), 0.12, 6, S.PLAIN)
		b.card(p + Vector3(0, 0.3, 0), Vector2(0.3, 0.42), Color("d9bd62"), C.STALKS, Vector3.UP)
	for i in 3:
		_sack(b, Vector3(0.75 + (i % 2) * 0.18, 0, 0.6 + i * 0.15))
	_tufts(b, [Vector3(-0.95, 0, 0.2), Vector3(0.95, 0, -0.95), Vector3(0.0, 0, 1.95)])
	b.spot = Vector3(-0.05, 0, 0.95)


## A workshop shed open along its whole front (+z in frame f) between timber posts, whitewashed or mud-rendered
## back and end walls, and one roof slope rising to the front so what stands inside is in view from above.
static func _open_shed(b: Builder, f: Transform3D, w: float, d: float, back_h: float, front_h: float, wall: Color, s: int) -> void:
	_fb(b, f, Vector3(w + 0.1, 0.06, d + 0.15), Vector3(0, 0.03, 0.05), Color("c8bca2"))  # a beaten floor on a stone sill
	_fb(b, f, Vector3(w, back_h, 0.12), Vector3(0, back_h * 0.5, -d * 0.5), wall, S.PLASTER)  # back wall
	_mud_face(b, f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -d * 0.5 - 0.06)), w, back_h, s, wall)
	_mud_face(b, f * Transform3D(Basis(), Vector3(0, 0, -d * 0.5 + 0.06)), w, back_h, s + 1, wall)
	for sx in [-1, 1]:  # end walls, rising to the front
		var x: float = sx * (w * 0.5 - 0.06)
		_fb(b, f, Vector3(0.12, back_h, d), Vector3(x, back_h * 0.5, 0), wall, S.PLASTER)
		var tri := PrismMesh.new()  # the rise from the back height to the front height
		tri.size = Vector3(d, front_h - back_h, 0.12)
		tri.left_to_right = 1.0
		b.add(tri, Transform3D(f.basis * Basis(Vector3.UP, -PI / 2), f * Vector3(x, back_h + (front_h - back_h) * 0.5, 0)), wall, S.PLASTER)
		_mud_face(b, f * Transform3D(Basis(Vector3.UP, sx * PI / 2), Vector3(sx * w * 0.5, 0, 0)), d, back_h, s + 2 + sx, wall)
		_quoins(b, f, sx * w * 0.5, -d * 0.5, back_h)
	for i in 4:  # the open front: posts on stone bases and a beam
		var x := -w * 0.5 + 0.06 + i * (w - 0.12) / 3.0
		_fb(b, f, Vector3(0.08, front_h, 0.08), Vector3(x, front_h * 0.5, d * 0.5), WOOD)
		_rock(b, f, Vector3(x, 0.04, d * 0.5), Vector3(0.16, 0.08, 0.16), Color("c8bca2"), s + 10 + i)
	_fb(b, f, Vector3(w + 0.1, 0.1, 0.1), Vector3(0, front_h, d * 0.5), WOOD_DARK)
	var run := Vector3(0, front_h - back_h, d + 0.4)  # the roof: one slope, from over the front posts down to the back wall
	var tilt := atan2(run.y, run.z)
	b.slab(Vector3(w + 0.3, 0.06, run.length()), Transform3D(f.basis * Basis(Vector3.RIGHT, -tilt), f * Vector3(0, (front_h + back_h) * 0.5 + 0.09, 0.0)), Color("b0583a"), S.TILES)
	for i in 9:  # antefixes along the front eave
		_fb(b, f, Vector3(0.07, 0.09, 0.025), Vector3(-w * 0.5 - 0.1 + i * (w + 0.2) / 8.0, front_h + 0.2, d * 0.5 + 0.2), Color("a84e32"))
	for i in 4:
		_rock(b, f, Vector3(-0.8 + i * 0.5, (front_h + back_h) * 0.5 + 0.15 - (i % 2) * 0.05, -0.1 + (i % 2) * 0.2), Vector3(0.22, 0.04, 0.16), MOSS.lightened(i * 0.04), s + 15 + i)


# --- weaver -----------------------------------------------------------------------------------------

## The weaver's workshop: a long whitewashed shed with its whole front open onto the yard between timber posts,
## its roof highest at the front so the looms stand in view: three upright warp-weighted looms with cloth growing
## down from the top beam and rows of clay weights, a weaver at work; skeins hung to dry, baskets of wool, a table
## of folded cloth, a dyed cloth line and bolts in the yard.
static func _weaver(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.05, 0, -0.7))
	var w := 2.0
	var d := 0.95
	var back_h := 0.95
	var front_h := 1.5
	_open_shed(b, f, w, d, back_h, front_h, LIME, 81)
	# three looms inside, each a different cloth
	var cloths := [Color("ebe3cc"), Color("6a8fc0"), Color("b5532f")]
	for i in 3:
		var lx := -0.6 + i * 0.6
		var lean := Basis(Vector3.RIGHT, -0.12)  # upright looms lean back against the wall
		var base := f * Vector3(lx, 0.06, 0.05)
		for sx in [-0.22, 0.22]:
			b.slab(Vector3(0.04, 0.95, 0.04), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(sx, 0.475, 0))), WOOD_DARK, S.PLAIN)
		b.slab(Vector3(0.52, 0.05, 0.05), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(0, 0.9, 0))), WOOD, S.PLAIN)  # top beam
		b.slab(Vector3(0.4, 0.42, 0.015), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(0, 0.67, 0.03))), cloths[i], S.PLAIN)  # the woven cloth
		for k in 3:  # a stripe in it
			b.slab(Vector3(0.4, 0.025, 0.016), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(0, 0.52 + k * 0.1, 0.035))), cloths[(i + 1) % 3].darkened(0.1), S.PLAIN)
		for k in 9:  # the warp threads running down to the weights
			b.slab(Vector3(0.006, 0.3, 0.006), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(-0.18 + k * 0.045, 0.32, 0.03))), Color("e8e0c8"), S.PLAIN)
			b.ball(0.025, base + f.basis * (lean * Vector3(-0.18 + k * 0.045, 0.16, 0.035)), Color("a8704a"), 1.2, 4, S.PLAIN)
		b.slab(Vector3(0.44, 0.03, 0.03), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(0, 0.38, 0.04))), WOOD, S.PLAIN)  # the heddle bar
		_basket(b, f * Vector3(lx + 0.28, 0.06, 0.3))
	for i in 5:  # skeins of dyed wool on a pole along the back wall
		_fb(b, f, Vector3(0.06, 0.18, 0.04), Vector3(-0.85 + i * 0.12, back_h - 0.25, -d * 0.5 + 0.1), [Color("6a8fc0"), Color("b5532f"), Color("d9bd62"), Color("7e3561"), Color("ebe3cc")][i])
	_fb(b, f, Vector3(0.7, 0.02, 0.02), Vector3(-0.61, back_h - 0.15, -d * 0.5 + 0.1), WOOD)
	# the yard: a table of folded cloth, bolts, baskets of wool, a cloth line
	var tbl := Vector3(0.35, 0, 0.95)
	_fb(b, Transform3D(), Vector3(0.6, 0.04, 0.32), tbl + Vector3(0, 0.34, 0), WOOD)
	for x in [-0.25, 0.25]:
		_fb(b, Transform3D(), Vector3(0.04, 0.34, 0.28), tbl + Vector3(x, 0.17, 0), WOOD_DARK)
	for i in 4:
		_fb(b, Transform3D(), Vector3(0.18, 0.04, 0.2), tbl + Vector3(-0.18 + (i % 2) * 0.24, 0.38 + (i / 2) * 0.04, 0), cloths[i % 3])
	for i in 3:
		b.add(_log_short(), Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.BACK, PI / 2), Vector3(-0.5, 0.06 + i * 0.1, 1.0 + i * 0.03)), cloths[i], S.PLAIN)
	for i in 2:
		var p := Vector3(-0.2 + i * 0.25, 0, 1.45)
		_basket(b, p)
		b.ball(0.08, p + Vector3(0, 0.12, 0), Color("f0ebdc"), 0.7, 6, S.PLAIN)  # fleece in it
	_laundry(b, Vector3(0.55, 0, 1.35), Vector3(0.95, 0, 0.35))
	_pot(b, f * Vector3(w * 0.5 + 0.15, 0, d * 0.5), FLOWERS[0])
	_tufts(b, [Vector3(0.95, 0, 0.6), Vector3(-0.9, 0, 0.8), Vector3(0.2, 0, 1.95)])
	b.spot = f * Vector3(-0.3, 0.06, 0.35)  # the weaver works between the looms, not in front of one


# --- potter -----------------------------------------------------------------------------------------

## A Greek pot: foot, round body, neck and lip, an optional painted band (black-figure ware), two handles if big.
static func _vase(b: Builder, p: Vector3, s: float, body: Color, band := Color(0, 0, 0, 0)) -> void:
	b.cyl(0.035 * s, 0.04 * s, p, body.darkened(0.1), 0.05 * s, 8, S.PLAIN)
	b.ball(0.1 * s, p + Vector3(0, 0.13 * s, 0), body, 1.15, 8, S.PLAIN)
	if band.a > 0.0:
		b.cyl(0.098 * s, 0.07 * s, p + Vector3(0, 0.1 * s, 0), band, 0.1 * s, 8, S.PLAIN)
	b.cyl(0.04 * s, 0.08 * s, p + Vector3(0, 0.23 * s, 0), body, 0.035 * s, 6, S.PLAIN)
	b.cyl(0.055 * s, 0.015 * s, p + Vector3(0, 0.31 * s, 0), band if band.a > 0.0 else body.darkened(0.08), -1.0, 8, S.PLAIN)
	if s >= 1.0:
		for sx in [-1, 1]:
			b.slab(Vector3(0.015, 0.09, 0.02) * s, Transform3D(Basis(Vector3.BACK, sx * 0.4), p + Vector3(sx * 0.08 * s, 0.24 * s, 0)), body.darkened(0.05), S.PLAIN)


## The potter's workshop: an open mud-rendered shed with the potter at the wheel (a pot rising on it) and a bench
## of fresh pale pots; a domed kiln of mud brick on the right hex, its stoke hole glowing and smoke at the vent,
## firewood stacked by it; drying shelves of greenware on the left; in the yard a clay settling pit, lumps of
## clay, finished black-figure jars and a heap of broken sherds.
static func _potter(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.1), Vector3(-0.15, 0, -1.0))
	_open_shed(b, f, 1.45, 0.85, 0.9, 1.35, MUD, 91)
	var wheel := f * Vector3(0.15, 0.06, 0.05)  # the wheel: a heavy turntable on a pivot, a pot rising on it
	b.cyl(0.05, 0.22, wheel, WOOD_DARK, 0.04, 6, S.PLAIN)
	b.cyl(0.22, 0.05, wheel + Vector3(0, 0.22, 0), WOOD, -1.0, 12, S.PLAIN)
	b.cyl(0.18, 0.01, wheel + Vector3(0, 0.27, 0), Color("6a4a30"), -1.0, 12, S.PLAIN)
	b.cyl(0.06, 0.06, wheel + Vector3(0, 0.27, 0), CLAY.lightened(0.15), 0.08, 8, S.PLAIN)
	b.cyl(0.08, 0.1, wheel + Vector3(0, 0.33, 0), CLAY.lightened(0.15), 0.05, 8, S.PLAIN)
	_fb(b, f, Vector3(0.25, 0.16, 0.2), Vector3(0.15, 0.14, -0.22), WOOD_DARK)  # the potter's stool
	b.cyl(0.12, 0.14, f * Vector3(-0.35, 0.06, 0.05), Color("9a8a7a"), 0.12, 8, S.PLAIN)  # a water tub and a lump of clay
	b.cyl(0.1, 0.01, f * Vector3(-0.35, 0.2, 0.05), Color("6a90a0"), -1.0, 8, S.PLAIN)
	b.ball(0.08, f * Vector3(0.5, 0.1, 0.0), Color("b07a5a"), 0.8, 6, S.PLAIN)
	_fb(b, f, Vector3(1.2, 0.04, 0.16), Vector3(0, 0.55, -0.32), WOOD)  # a shelf of fresh pots on the back wall
	for i in 6:
		_vase(b, f * Vector3(-0.5 + i * 0.2, 0.57, -0.32), 0.55, Color("d8b898"))
	# the kiln, on the right hex: a mud-brick dome on a stone base, stoke hole to the front, a vent on top
	var k := Vector3(0.9, 0, -0.05)
	b.cyl(0.48, 0.3, k, Color("a8977a"), 0.46, 10, S.PLAIN)
	b.ball(0.46, k + Vector3(0, 0.28, 0), Color("b8865a"), 0.85, 10, S.PLASTER)
	for i in 5:  # bricks and patches of fresh mud on the dome
		var a := i * 1.3
		b.slab(Vector3(0.14, 0.07, 0.02), Transform3D(Basis(Vector3.UP, -a + PI / 2) * Basis(Vector3.RIGHT, -0.5), k + Vector3(cos(a) * 0.38, 0.45 + (i % 2) * 0.12, sin(a) * 0.38)), Color("9a6a48"), S.PLAIN)
	b.cyl(0.1, 0.12, k + Vector3(0, 0.66, 0), Color("8a6a50"), 0.08, 8, S.PLAIN)  # the vent
	for i in 3:
		b.ball(0.07 + i * 0.04, k + Vector3(0.03 + i * 0.06, 0.85 + i * 0.2, -i * 0.04), Color(0.8, 0.79, 0.76).lightened(i * 0.05), 0.8, 6, S.PLAIN)
	_fb(b, Transform3D(Basis(Vector3.UP, -0.3), Vector3()), Vector3(0.32, 0.28, 0.2), k + Vector3(-0.1, 0.14, 0.42), Color("a8977a"))  # the stoke tunnel
	_fb(b, Transform3D(Basis(Vector3.UP, -0.3), Vector3()), Vector3(0.18, 0.16, 0.03), k + Vector3(-0.07, 0.1, 0.53), Color("e8702a"))  # the fire in it
	_woodpile(b, k + Vector3(0.3, 0, 0.62), 3, 3)  # beside the stoke hole, not in front of it
	# drying shelves of greenware on the left hex
	var sh := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.85, 0, 0.05))
	for x in [-0.4, 0.4]:
		_fb(b, sh, Vector3(0.05, 0.75, 0.05), Vector3(x, 0.375, 0), WOOD_DARK)
	for r in 3:
		_fb(b, sh, Vector3(0.9, 0.03, 0.25), Vector3(0, 0.12 + r * 0.27, 0), WOOD)
		for i in 4:
			_vase(b, sh * Vector3(-0.3 + i * 0.2, 0.135 + r * 0.27, 0), 0.6, Color("dcc0a0").darkened(r * 0.04))
	# the yard: a clay settling pit, finished jars, a heap of wasters
	var pit := Vector3(0.0, 0, 0.95)
	_fb(b, Transform3D(), Vector3(0.6, 0.1, 0.45), pit + Vector3(0, 0.05, 0), Color("a8977a"))
	_fb(b, Transform3D(), Vector3(0.5, 0.02, 0.35), pit + Vector3(0, 0.1, 0), Color("8a6a50"))
	for i in 3:
		b.ball(0.07, pit + Vector3(0.4 + i * 0.1, 0.04, 0.15 - i * 0.05), Color("a8704a"), 0.7, 6, S.PLAIN)
	for i in 4:
		_vase(b, Vector3(-0.55 + i * 0.22, 0, 1.4 + (i % 2) * 0.08), 1.0, Color("c87a46"), Color("2a2220"))
	for i in 10:
		b.slab(Vector3(0.07, 0.015, 0.05), Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, (_r(i, 270) - 0.5) * 1.2), Vector3(0.55, 0.03, 1.35) + Vector3((_r(i, 271) - 0.5) * 0.3, (i % 3) * 0.02, (_r(i, 272) - 0.5) * 0.25)), Color("c87a46") if i % 3 else Color("2a2220"), S.PLAIN)
	_tufts(b, [Vector3(-0.9, 0, 0.8), Vector3(0.9, 0, 0.7), Vector3(0.2, 0, 1.95)])
	b.spot = f * Vector3(0.15, 0.06, -0.15)  # at the wheel



# --- workshops on the square plot ----------------------------------------------------------------
# Laid out for 2×2 tiles: x and z from -1.5 to 1.5, the front (+z) toward the camera. Each trade's work steps get
# their own place on the plot, and the buildings are put round them (see DESIGN.md, "Workshop forms").

## A basket heaped with a crop or goods.
static func _heap_basket(b: Builder, p: Vector3, c: Color, s := 1.0) -> void:
	b.cyl(0.12 * s, 0.12 * s, p, Color("b08a50"), 0.15 * s, 8, S.PLAIN)
	b.cyl(0.155 * s, 0.02 * s, p + Vector3(0, 0.11 * s, 0), Color("8f6c3c"), -1.0, 8, S.PLAIN)
	b.ball(0.13 * s, p + Vector3(0, 0.12 * s, 0), c, 0.55, 7, S.PLAIN)


## A town house on two floors over frame f: a stone ground floor with corner blocks, a rendered upper floor, an
## old tiled roof; an arched door and shuttered windows to the front (+z).
static func _town_house(b: Builder, f: Transform3D, w: float, d: float, s: int, wall: Color, shutter: Color, door_x := 0.0) -> void:
	var h0 := 0.7
	var h1 := 0.62
	_block(b, f, w, d, h0, s, Color("d6c6a4"))
	_block(b, f, w, d, h1, s + 4, wall, h0)
	_fb(b, f, Vector3(w + 0.06, 0.05, d + 0.06), Vector3(0, h0, 0), Color("c8bca2"))  # a string course between the floors
	_old_roof(b, f, w, d, h0 + h1, 0.4)
	for sx in [-1, 1]:
		_quoins(b, f, sx * w * 0.5, d * 0.5, h0)
	_arch_door(b, f, Vector3(door_x, 0, d * 0.5 + 0.02), 0.34, 0.55)
	for x in [-w * 0.32, w * 0.32]:
		if absf(x - door_x) > 0.32:
			_win(b, f, Vector3(x, 0.4, d * 0.5 + 0.02), shutter, true)
		_win(b, f, Vector3(x, h0 + 0.32, d * 0.5 + 0.02), shutter)


## A rope coil lying on the ground.
static func _coil(b: Builder, p: Vector3, r := 0.14) -> void:
	b.cyl(r, 0.07, p, Color("b8a070"), -1.0, 10, S.PLAIN)
	b.cyl(r * 0.45, 0.075, p, Color("6a5a40"), -1.0, 8, S.PLAIN)


## A standing figure in stone: a base, legs, a torso, arms and a head (s scales it).
static func _statue(b: Builder, p: Vector3, s: float, c := MARBLE, yaw := 0.0) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p)
	_fb(b, f, Vector3(0.24, 0.12, 0.22), Vector3(0, 0.06, 0), c.darkened(0.08))
	for x in [-0.05, 0.05]:
		_fb(b, f, Vector3(0.07, 0.36, 0.08), Vector3(x, 0.3, 0.02 if x > 0 else -0.02), c)
	_fb(b, f, Vector3(0.2, 0.3, 0.12), Vector3(0, 0.62, 0), c)
	for x in [-0.13, 0.13]:
		_fb(b, f, Vector3(0.05, 0.28, 0.06), Vector3(x, 0.58, 0), c.darkened(0.04))
	b.ball(0.065 * s, f * Vector3(0, 0.85, 0), c, 1.1, 6, S.PLAIN)


## The wine press: the grapes are trodden in a raised vat, the must runs out of a spout into a sunken basin; the
## trodden skins go under a long lever beam held in a stone pier at the back, a stone hung on its tip pulling it
## down; the new wine works in big jars sunk to their shoulders along the front; the press house holds the jars.
static func _winepress(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.45, 0, -1.0))
	_cottage(b, f, 2.1, 0.9, 0.88, 0.46, 11, LIME, Color("6b3a6e"), false, 0.5, [-0.5])
	_climber(b, f * Vector3(0.95, 0, 0.47), 0.8)
	var v := Vector3(-0.75, 0, 0.35)  # the treading vat: rendered walls, purple must, grapes, a spout to the basin
	_fb(b, Transform3D(), Vector3(1.1, 0.3, 0.95), v + Vector3(0, 0.15, 0), Color("ddd0b4"), S.PLASTER)
	_fb(b, Transform3D(), Vector3(0.94, 0.02, 0.8), v + Vector3(0, 0.295, 0), Color("4a2440"))
	for i in 14:
		b.ball(0.04, v + Vector3((_r(i, 201) - 0.5) * 0.8, 0.31, (_r(i, 202) - 0.5) * 0.65), Color("5b3a6a").lightened(_r(i, 203) * 0.15), 1.0, 4, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.18, 0.05, 0.08), v + Vector3(0.6, 0.22, 0.2), Color("c8bca2"))
	b.cyl(0.2, 0.05, v + Vector3(0.82, 0, 0.2), Color("c8bca2"), -1.0, 10, S.PLAIN)
	b.cyl(0.15, 0.052, v + Vector3(0.82, 0, 0.2), Color("4a2440"), -1.0, 10, S.PLAIN)
	# the lever press on the right: pier, beam, press bed with the bundle of skins, guide posts, the hung stone
	var root := Vector3(1.15, 0.85, -1.3)
	var tip := Vector3(1.15, 0.45, 0.95)
	_block(b, Transform3D(Basis(), Vector3(1.15, 0, -1.3)), 0.45, 0.35, 1.0, 21, Color("d8ccb0"))
	_limb(b, root, tip, 0.07, 0.055, WOOD_DARK)
	var bed := Vector3(1.15, 0, -0.65)
	b.cyl(0.34, 0.12, bed, Color("c8bca2"), -1.0, 12, S.PLAIN)
	b.cyl(0.24, 0.2, bed + Vector3(0, 0.12, 0), Color("5a2a40"), -1.0, 10, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.5, 0.05, 0.5), bed + Vector3(0, 0.34, 0), WOOD)
	for i in 3:
		_fb(b, Transform3D(), Vector3(0.14, 0.1, 0.4), bed + Vector3(0, 0.42 + i * 0.1, 0), WOOD.darkened(i * 0.06))
	for x in [-0.17, 0.17]:
		_fb(b, Transform3D(), Vector3(0.07, 0.9, 0.07), Vector3(1.15 + x, 0.45, 0.05), WOOD)
	_fb(b, Transform3D(), Vector3(0.45, 0.06, 0.08), Vector3(1.15, 0.92, 0.05), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.015, 0.22, 0.015), tip + Vector3(0, -0.12, 0), Color("b8a070"))
	_rock(b, Transform3D(), tip + Vector3(0, -0.3, 0), Vector3(0.3, 0.24, 0.28), Color("b9ae98"), 205)
	for i in 5:  # the jars along the front, sunk to their shoulders; lids on some
		var p := Vector3(-1.25 + i * 0.36, 0, 1.25)
		b.cyl(0.16, 0.06, p, Color("8a6a4a"), 0.17, 10, S.PLAIN)
		b.cyl(0.15, 0.1, p + Vector3(0, 0.05, 0), CLAY, 0.1, 10, S.PLAIN)
		b.cyl(0.1, 0.02, p + Vector3(0, 0.15, 0), Color("2a1a22") if i % 2 else CLAY.darkened(0.2), -1.0, 8, S.PLAIN)
	for i in 3:
		_heap_basket(b, Vector3(0.05 + i * 0.28, 0, 0.85 - (i % 2) * 0.12), Color("5b3a6a"))
	for i in 3:
		_amphora(b, Vector3(-1.35 + i * 0.2, 0, -0.35), 0.9)
	_cypress(b, Vector3(0.4, 0, -0.35), 1.3)
	_tufts(b, [Vector3(1.45, 0, 0.5), Vector3(-1.45, 0, 1.45), Vector3(0.55, 0, 1.45)])
	b.spot = v + Vector3(-0.1, 0.3, 0.0)  # treading the grapes


## The oil press: a mule walks the stone crusher (trapetum) round on the front left, the mash goes into flat rope
## baskets stacked under a screw press in an open stone shed at the back right, the oil settles in three stepped
## tanks on the left and goes into jars by the shed.
static func _oilpress(b: Builder) -> void:
	var g := Transform3D(Basis(), Vector3(0.55, 0, -0.95))
	_open_shed(b, g, 1.8, 0.95, 0.95, 1.35, LIME, 141)
	var bed := g * Vector3(0.0, 0.06, 0.05)
	b.cyl(0.38, 0.12, bed, Color("c8bca2"), -1.0, 12, S.PLAIN)  # the press bed, with its run-off lip
	_fb(b, g, Vector3(0.1, 0.05, 0.25), Vector3(0, 0.12, 0.45), Color("c8bca2"))
	for i in 7:  # the stack of rope baskets full of mash
		b.cyl(0.24, 0.045, bed + Vector3(0, 0.12 + i * 0.05, 0), Color("a88a50") if i % 2 else Color("6a5a30"), -1.0, 10, S.PLAIN)
	_fb(b, g, Vector3(0.55, 0.05, 0.55), Vector3(0, 0.55, 0.05), WOOD)
	for x in [-0.36, 0.36]:
		_fb(b, g, Vector3(0.09, 1.12, 0.09), Vector3(x, 0.62, 0.05), WOOD_DARK)
	_fb(b, g, Vector3(0.9, 0.12, 0.14), Vector3(0, 1.15, 0.05), WOOD_DARK)
	b.cyl(0.055, 0.55, g * Vector3(0, 0.58, 0.05), WOOD, -1.0, 8, S.PLAIN)  # the screw and its thread
	for i in 5:
		b.cyl(0.075, 0.025, g * Vector3(0, 0.62 + i * 0.1, 0.05), WOOD.darkened(0.2), -1.0, 8, S.PLAIN)
	_fb(b, g, Vector3(0.7, 0.04, 0.04), Vector3(0, 0.98, 0.05), WOOD)  # the capstan bar
	for i in 4:
		_amphora(b, g * Vector3(0.55 + (i % 2) * 0.15, 0.06, -0.2 + (i / 2) * 0.2), 1.0)
	for i in 3:  # the settling tanks, each a step lower: the oil floats on the water and is skimmed off
		var hh := 0.45 - i * 0.12
		var p := Vector3(-1.05, 0, -1.15 + i * 0.55)
		_fb(b, Transform3D(), Vector3(0.8, hh, 0.5), p + Vector3(0, hh * 0.5, 0), Color("ddd0b4"), S.PLASTER)
		_fb(b, Transform3D(), Vector3(0.66, 0.02, 0.36), p + Vector3(0, hh - 0.01, 0), Color("9a8a2a").lightened(i * 0.08))
	_fb(b, Transform3D(), Vector3(0.025, 0.45, 0.025), Vector3(-0.75, 0.42, -0.62), WOOD)  # a ladle
	var c := Vector3(-0.5, 0, 0.85)  # the crusher: a stone basin, two upright stones on an axle, a pole to the mule
	b.cyl(0.52, 0.32, c, Color("c8bca2"), 0.5, 14, S.PLAIN)
	b.cyl(0.42, 0.02, c + Vector3(0, 0.32, 0), Color("4a4a2a"), -1.0, 14, S.PLAIN)
	b.cyl(0.07, 0.3, c + Vector3(0, 0.32, 0), Color("b9ae98"), -1.0, 8, S.PLAIN)
	for sx in [-1, 1]:
		b.add(_wheel_stone(), Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3(1.6, 1.0, 1.6)), c + Vector3(sx * 0.22, 0.5, 0)), Color("bdb59c"), S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.6, 0.05, 0.05), c + Vector3(0, 0.55, 0), WOOD_DARK)
	_limb(b, c + Vector3(0.3, 0.55, 0), Vector3(0.45, 0.5, 0.95), 0.03, 0.03, WOOD)
	_mule(b, Vector3(0.65, 0, 0.95), PI / 2)
	for i in 3:
		_olive_barrel(b, Vector3(1.0 + (i % 2) * 0.3, 0, 0.15 + i * 0.25), 0.9)
	_basket(b, Vector3(-1.3, 0, 1.3))
	_olive_tree(b, Vector3(1.25, 0, 1.25), 0.7)
	_tufts(b, [Vector3(-0.1, 0, 1.45), Vector3(-1.45, 0, 0.3)])
	b.spot = g * Vector3(-0.2, 0.06, 0.45)  # at the press


## The sail loft: a long rendered loft down the left side for the cloth; on the right a long table where a sail is
## laid out and sewn, a mast frame at the back with a finished sail hanging from its yard, rope coils and bolts of
## sailcloth at the front.
static func _sailloft(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-1.05, 0, -0.15))
	_cottage(b, f, 2.5, 0.85, 0.85, 0.42, 31, LIME, Color("6d7f8c"), false, 0.3, [-0.7, 0.85])
	var t := Vector3(0.25, 0, -0.1)  # the long table, the sail spread on it with its seams, twine
	for z in [-0.75, 0.0, 0.75]:
		for x in [-0.25, 0.25]:
			_fb(b, Transform3D(), Vector3(0.05, 0.34, 0.05), t + Vector3(x, 0.17, z), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.62, 0.04, 1.75), t + Vector3(0, 0.36, 0), WOOD)
	_fb(b, Transform3D(), Vector3(0.72, 0.012, 1.5), t + Vector3(0, 0.385, 0), Color("ebe3cc"))
	for i in 5:
		_fb(b, Transform3D(), Vector3(0.72, 0.014, 0.015), t + Vector3(0, 0.39, -0.6 + i * 0.3), Color("cfc4a8"))
	for sx in [-1, 1]:  # the cloth falling over the sides
		_fb(b, Transform3D(), Vector3(0.012, 0.16, 1.5), t + Vector3(sx * 0.36, 0.31, 0), Color("e2d9c0"))
	b.ball(0.05, t + Vector3(0.1, 0.42, 0.35), Color("b8a070"), 0.6, 5, S.PLAIN)
	var m := Vector3(1.2, 0, -1.25)  # the mast frame: a pole, a yard, the finished sail, a stay rope
	b.cyl(0.05, 2.0, m, WOOD, 0.04, 6, S.PLAIN)
	_fb(b, Transform3D(), Vector3(1.2, 0.05, 0.05), m + Vector3(-0.35, 1.85, 0.08), WOOD_DARK)
	for i in 3:
		_fb(b, Transform3D(Basis(Vector3.RIGHT, 0.06 - i * 0.06), Vector3()), Vector3(1.1, 0.36, 0.015), m + Vector3(-0.35, 1.64 - i * 0.36, 0.1 + i * 0.02), Color("ebe3cc").darkened(i * 0.03))
	_fb(b, Transform3D(), Vector3(1.1, 0.02, 0.02), m + Vector3(-0.35, 0.74, 0.16), Color("b8a070"))
	_limb(b, m + Vector3(0, 1.9, 0), Vector3(1.45, 0.0, -0.35), 0.008, 0.008, Color("b8a070"))
	_rock(b, Transform3D(), Vector3(1.42, 0.05, -0.35), Vector3(0.14, 0.1, 0.12), Color("b9ae98"), 33)
	for i in 3:
		_coil(b, Vector3(0.95 + (i % 2) * 0.28, 0.07 * (i / 2), 0.95 + (i % 2) * 0.1), 0.13)
	for i in 4:
		b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.2 + (i % 2) * 0.12, 0.06 + (i / 2) * 0.1, 1.2)), Color("e0d8c0").darkened((i % 2) * 0.05), S.PLAIN)
	_crate(b, Vector3(1.2, 0, 0.35), 0.3)
	_pot(b, f * Vector3(1.0, 0, 0.55), FLOWERS[1])
	_tufts(b, [Vector3(-0.55, 0, 1.45), Vector3(1.45, 0, 1.45), Vector3(0.5, 0, -1.4)])
	b.spot = t + Vector3(0.45, 0, 0.2)  # sewing at the table


## The tailor: a two-floor town house at the back with a timber balcony where cloth airs, a striped awning over the
## cutting table, a dressed figure and a rail of chitons in front, a line of washing by a fig tree and a bench.
static func _tailor(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.45, 0, -1.0))
	_town_house(b, f, 1.95, 0.95, 41, Color("eadcc0"), Color("5f7fa8"), -0.5)
	_fb(b, f, Vector3(1.4, 0.05, 0.32), Vector3(0.2, 0.72, 0.64), WOOD)  # the balcony, its posts, a rail with cloth
	for x in [-0.45, 0.85]:
		_fb(b, f, Vector3(0.06, 0.72, 0.06), Vector3(x, 0.36, 0.78), WOOD_DARK)
	_fb(b, f, Vector3(1.4, 0.04, 0.04), Vector3(0.2, 0.98, 0.79), WOOD_DARK)
	for i in 4:
		_fb(b, f, Vector3(0.22, 0.26, 0.015), Vector3(-0.25 + i * 0.3, 0.87, 0.81), [Color("b5532f"), Color("ebe3cc"), Color("6a8fc0"), Color("d9bd62")][i])
	var a := Vector3(0.45, 0, 0.35)  # the awning: four posts, a striped canvas sloping to the front
	for x in [-0.75, 0.75]:
		for z in [-0.35, 0.4]:
			var hh := 0.85 if z < 0 else 0.72
			_fb(b, Transform3D(), Vector3(0.05, hh, 0.05), a + Vector3(x, hh * 0.5, z), WOOD)
	for i in 6:
		_fb(b, Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3()), Vector3(0.27, 0.02, 0.85), a + Vector3(-0.67 + i * 0.27, 0.8, 0.02), Color("c0503a") if i % 2 else Color("efe6d4"))
	_fb(b, Transform3D(), Vector3(0.8, 0.04, 0.4), a + Vector3(0.1, 0.36, -0.05), WOOD)  # the cutting table
	for x in [-0.33, 0.33]:
		_fb(b, Transform3D(), Vector3(0.05, 0.36, 0.34), a + Vector3(0.1 + x, 0.18, -0.05), WOOD_DARK)
	_fb(b, Transform3D(Basis(Vector3.UP, 0.2), Vector3()), Vector3(0.5, 0.012, 0.3), a + Vector3(0.05, 0.385, -0.05), Color("6a8fc0"))
	_fb(b, Transform3D(Basis(Vector3.UP, -0.5), Vector3()), Vector3(0.12, 0.01, 0.02), a + Vector3(0.35, 0.4, 0.0), Color("6a6a68"))
	for i in 5:
		_fb(b, Transform3D(), Vector3(0.2, 0.05, 0.18), a + Vector3(0.65, 0.06 + i * 0.055, -0.2), [Color("ebe3cc"), Color("b5532f"), Color("6a8fc0"), Color("d9bd62"), Color("7e3561")][i])
	var d := Vector3(-0.45, 0, 0.5)  # a dressed figure: a wooden stand in a draped chiton
	_fb(b, Transform3D(), Vector3(0.04, 0.3, 0.04), d + Vector3(0, 0.15, 0), WOOD_DARK)
	b.cyl(0.11, 0.45, d + Vector3(0, 0.22, 0), Color("d9bd62"), 0.07, 8, S.PLAIN)
	b.ball(0.06, d + Vector3(0, 0.72, 0), WOOD, 1.0, 5, S.PLAIN)
	_fb(b, Transform3D(Basis(Vector3.BACK, 0.4), Vector3()), Vector3(0.05, 0.3, 0.09), d + Vector3(0.08, 0.52, 0.0), Color("b5532f"))
	for x in [-0.25, 0.65]:  # a rail of finished garments
		_fb(b, Transform3D(), Vector3(0.04, 0.7, 0.04), Vector3(x, 0.35, 1.2), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.95, 0.03, 0.03), Vector3(0.2, 0.68, 1.2), WOOD)
	for i in 4:
		_fb(b, Transform3D(), Vector3(0.18, 0.45, 0.02), Vector3(-0.12 + i * 0.22, 0.43, 1.2), [Color("ebe3cc"), Color("6a8fc0"), Color("efe6d4"), Color("b5532f")][i])
	_tree(b, Vector3(-1.15, 0, -0.85), 0.75, LEAF_DARK, C.LEAF, 7)  # the fig tree, a bench, the washing
	_fb(b, Transform3D(), Vector3(0.6, 0.05, 0.2), Vector3(-1.1, 0.22, -0.3), WOOD)
	for x in [-0.25, 0.25]:
		_fb(b, Transform3D(), Vector3(0.05, 0.22, 0.16), Vector3(-1.1 + x, 0.11, -0.3), WOOD_DARK)
	_laundry(b, Vector3(-1.4, 0, 0.3), Vector3(-1.0, 0, 1.4))
	_basket(b, Vector3(-0.85, 0, 1.0))
	_tufts(b, [Vector3(-1.45, 0, -1.45), Vector3(1.45, 0, 1.4), Vector3(-0.55, 0, 1.45)])
	b.spot = a + Vector3(0.1, 0, -0.35)  # cutting at the table


## The dyeworks: a stone bench along the back with three copper vats over fires (purple, blue, yellow) and a tall
## chimney at its end, steam rising; a frame of poles across the middle where the dyed lengths hang in every
## colour; a rinsing trough, puddles and baskets of dyestuff at the front; a small dye-stained store on the right.
static func _dyeworks(b: Builder) -> void:
	var bench := Vector3(-0.35, 0, -1.1)
	_block(b, Transform3D(Basis(), bench), 2.1, 0.62, 0.48, 51, Color("d8c8a8"))
	var dyes := [Color("7e3561"), Color("3a4a8a"), Color("d9a030")]
	for i in 3:
		var p := bench + Vector3(-0.65 + i * 0.65, 0.48, 0)
		b.cyl(0.25, 0.08, p, Color("b06a3a"), 0.24, 12, S.PLAIN)
		b.cyl(0.21, 0.01, p + Vector3(0, 0.07, 0), dyes[i], -1.0, 12, S.PLAIN)
		_fb(b, Transform3D(), Vector3(0.22, 0.16, 0.04), p + Vector3(0, -0.32, 0.31), Color("2a1a14"))  # the stoke hole
		_fb(b, Transform3D(), Vector3(0.14, 0.07, 0.02), p + Vector3(0, -0.37, 0.33), Color("e8742a"))
		for k in 2:
			b.ball(0.07 + k * 0.03, p + Vector3(0.03 * k, 0.2 + k * 0.17, -0.02 * k), Color(0.86, 0.85, 0.82).lightened(k * 0.04), 0.8, 6, S.PLAIN)
	var ch := bench + Vector3(-1.2, 0, -0.05)
	_block(b, Transform3D(Basis(), ch), 0.32, 0.32, 1.65, 53, Color("cdb894"))
	_fb(b, Transform3D(), Vector3(0.4, 0.06, 0.4), ch + Vector3(0, 1.66, 0), Color("b9ae98"))
	b.ball(0.11, ch + Vector3(0.05, 1.85, 0), Color(0.78, 0.77, 0.74), 0.8, 6, S.PLAIN)
	var s := Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(1.1, 0, -0.9))  # the dye store, its walls stained
	_cottage(b, s, 1.15, 0.72, 0.78, 0.36, 55, MUD, Color("3a4a8a"), true, 0.25, [])
	for i in 4:
		_fb(b, Transform3D(), Vector3(0.012, 0.25 + _r(i, 210) * 0.2, 0.12), Vector3(0.73, 0.15, -1.3 + i * 0.25), dyes[i % 3].darkened(0.2))
	for x in [-1.35, -0.05, 1.3]:  # the drying frame, long cloths hanging from it
		_fb(b, Transform3D(), Vector3(0.06, 1.45, 0.06), Vector3(x, 0.72, 0.15), WOOD)
	_fb(b, Transform3D(), Vector3(2.8, 0.05, 0.05), Vector3(0.0, 1.42, 0.15), WOOD_DARK)
	var cloth := [Color("7e3561"), Color("d9a030"), Color("3a4a8a"), Color("b5532f"), Color("6a8fc0"), Color("8e3b6e"), Color("c0503a"), Color("d9bd62")]
	for i in 8:
		var len := 0.75 + _r(i, 211) * 0.35
		_fb(b, Transform3D(Basis(Vector3.UP, (_r(i, 212) - 0.5) * 0.3)), Vector3(0.26, len, 0.015), Vector3(-1.2 + i * 0.34, 1.4 - len * 0.5, 0.17), cloth[i])
	_fb(b, Transform3D(), Vector3(1.3, 0.25, 0.38), Vector3(-0.55, 0.125, 1.05), Color("c8bca2"), S.PLASTER)  # the rinsing trough
	_fb(b, Transform3D(), Vector3(1.16, 0.02, 0.26), Vector3(-0.55, 0.24, 1.05), Color("5a7a9a"))
	_fb(b, Transform3D(), Vector3(0.3, 0.012, 0.22), Vector3(-0.75, 0.255, 1.05), Color("7e3561"))
	for i in 3:
		b.cyl(0.1 + _r(i, 213) * 0.08, 0.005, Vector3(-0.1 + i * 0.45, 0, 0.6 + _r(i, 214) * 0.2), dyes[i].darkened(0.25), -1.0, 8, S.PLAIN)
	_heap_basket(b, Vector3(0.75, 0, 1.0), Color("a8322a"))  # madder roots
	_heap_basket(b, Vector3(1.05, 0, 1.25), Color("4a6a3a"))  # woad leaves
	_heap_basket(b, Vector3(0.5, 0, 1.3), Color("d8c8b8"))  # murex shells
	b.slab(Vector3(0.025, 0.9, 0.025), Transform3D(Basis(Vector3.BACK, 0.5), bench + Vector3(0.35, 0.75, 0.25)), WOOD, S.PLAIN)
	_tufts(b, [Vector3(1.45, 0, 0.55), Vector3(-1.45, 0, 0.6), Vector3(0.2, 0, 1.45)])
	b.spot = bench + Vector3(0.1, 0, 0.6)  # at the vats


## The parchment maker: skins soak in two lime pits, are scraped over a sloping beam, then laced into frames to
## dry; the frames stand in rows across the front in the sun; the scrolls are rolled at a bench by the house.
static func _parchment(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.7, 0, -1.0))
	_cottage(b, f, 1.6, 0.95, 0.85, 0.44, 61, MUD, Color("8a6a3a"), false, 0.35, [-0.35])
	_fb(b, f, Vector3(0.5, 0.04, 0.22), Vector3(-0.35, 0.3, 0.68), WOOD)  # the bench of scrolls
	for x in [-0.55, -0.15]:
		_fb(b, f, Vector3(0.04, 0.3, 0.18), Vector3(x, 0.15, 0.68), WOOD_DARK)
	for i in 5:
		b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3(0.5, 0.75, 0.5)), f * Vector3(-0.35, 0.35 + (i / 3) * 0.05, 0.6 + (i % 3) * 0.07)), Color("eadcb4"), S.PLAIN)
	for i in 2:  # two lime pits with skins soaking
		var p := Vector3(0.55 + i * 0.6, 0, -1.15)
		_fb(b, Transform3D(), Vector3(0.52, 0.16, 0.52), p + Vector3(0, 0.08, 0), Color("c8bca2"), S.PLASTER)
		_fb(b, Transform3D(), Vector3(0.4, 0.02, 0.4), p + Vector3(0, 0.155, 0), Color("e8e6dc"))
		_fb(b, Transform3D(Basis(Vector3.UP, 0.4 + i), Vector3()), Vector3(0.26, 0.012, 0.2), p + Vector3(0.03, 0.17, 0.02), Color("c8a878"))
	var beam := Vector3(0.75, 0, -0.35)  # the scraping beam with a skin over it
	_limb(b, beam + Vector3(-0.4, 0.05, 0.0), beam + Vector3(0.3, 0.55, 0.0), 0.06, 0.05, WOOD)
	for x in [0.05, 0.2]:
		for z in [-0.08, 0.08]:
			_fb(b, Transform3D(), Vector3(0.04, 0.42, 0.04), beam + Vector3(x, 0.21, z), WOOD_DARK)
	_fb(b, Transform3D(Basis(Vector3.BACK, 0.62), Vector3()), Vector3(0.5, 0.015, 0.3), beam + Vector3(0.0, 0.36, 0.0), Color("d8b888"))
	for row in 2:  # the drying frames in two rows across the front
		for i in 4:
			if row == 1 and i == 3:
				continue
			var p := Vector3(-1.2 + i * 0.6 + row * 0.25, 0, 0.35 + row * 0.6)
			var lean := Basis(Vector3.RIGHT, -0.18)
			for x in [-0.22, 0.22]:
				_fb(b, Transform3D(lean, Vector3()), Vector3(0.04, 0.68, 0.04), p + Vector3(x, 0.34, 0), WOOD)
			_fb(b, Transform3D(lean, Vector3()), Vector3(0.5, 0.035, 0.035), p + Vector3(0, 0.64, -0.05), WOOD)
			_fb(b, Transform3D(lean, Vector3()), Vector3(0.5, 0.035, 0.035), p + Vector3(0, 0.12, 0.0), WOOD)
			_fb(b, Transform3D(lean, Vector3()), Vector3(0.36, 0.42, 0.012), p + Vector3(0, 0.38, -0.01), Color("efe2c0").darkened(_r(i + row * 4, 215) * 0.08))
			for k in 4:  # the lacing
				_fb(b, Transform3D(lean, Vector3()), Vector3(0.05, 0.006, 0.008), p + Vector3(-0.2, 0.2 + k * 0.12, -0.02), Color("8a7a5a"))
	_tub(b, Vector3(1.3, 0, 1.3), 0.13, Color("d8d0b8"))
	_tufts(b, [Vector3(1.45, 0, 0.3), Vector3(-1.45, 0, 1.45), Vector3(-0.2, 0, -0.3)])
	b.spot = beam + Vector3(0.45, 0, 0.1)  # scraping


## The stonemason's yard: rough blocks wait on the right where a shear-legs crane lifts them; they are squared on
## stone bankers under a thatched open shelter at the back; finished blocks and column drums are stacked at the
## front; a small hut holds the tools.
static func _masonyard(b: Builder, stone: Color) -> void:
	var sh := Transform3D(Basis(), Vector3(-0.55, 0, -0.9))
	for x in [-0.85, 0.0, 0.85]:
		for z in [-0.45, 0.45]:
			_fb(b, sh, Vector3(0.08, 0.95, 0.08), Vector3(x, 0.475, z), WOOD)
	_fb(b, sh, Vector3(1.85, 0.08, 0.08), Vector3(0, 0.95, 0.45), WOOD_DARK)
	_fb(b, sh, Vector3(1.85, 0.08, 0.08), Vector3(0, 0.95, -0.45), WOOD_DARK)
	_old_roof(b, sh, 1.75, 0.9, 0.95, 0.4, true)
	for i in 2:  # the bankers: stone benches, a block on each being squared
		var p := Vector3(-0.5 + i * 0.85, 0, 0.85 - i * 0.1)
		_fb(b, sh, Vector3(0.5, 0.34, 0.38), p + Vector3(0, 0.17, 0), Color("b9ae98"))
		_fb(b, sh, Vector3(0.38, 0.24, 0.28), p + Vector3(0, 0.46, 0), stone)
		_fb(b, sh, Vector3(0.2, 0.25, 0.29), p + Vector3(0.1, 0.46, 0), stone.darkened(0.12))  # the rough half
	for i in 12:
		b.ball(0.03, sh * Vector3((_r(i, 221) - 0.5) * 1.6, 0.01, (_r(i, 222) - 0.5) * 0.9), stone, 0.5, 4, S.PLAIN)
	_cottage(b, Transform3D(Basis(), Vector3(1.05, 0, -1.1)), 0.85, 0.7, 0.68, 0.32, 71, Color("d6c6a4"), Color("5a4a3a"), false, -0.15, [])
	var top := Vector3(1.0, 1.5, 0.55)  # the crane: two legs, a stay, a pulley, a block on the rope, a windlass
	_limb(b, Vector3(0.6, 0, 1.1), top, 0.05, 0.04, WOOD)
	_limb(b, Vector3(1.4, 0, 1.1), top, 0.05, 0.04, WOOD)
	_limb(b, top, Vector3(1.0, 0.0, -0.4), 0.01, 0.01, Color("b8a070"))
	b.cyl(0.06, 0.04, top + Vector3(0, -0.08, 0), WOOD_DARK, -1.0, 8, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.012, 0.85, 0.012), top + Vector3(0, -0.5, 0), Color("b8a070"))
	_fb(b, Transform3D(), Vector3(0.35, 0.25, 0.3), top + Vector3(0, -1.05, 0), stone.darkened(0.08))
	_fb(b, Transform3D(), Vector3(0.6, 0.06, 0.06), Vector3(1.0, 0.25, 1.1), WOOD_DARK)
	for i in 5:  # squared blocks stacked under the shelter, column drums, rough blocks waiting
		_fb(b, sh, Vector3(0.36, 0.2, 0.26), Vector3(-0.45 + (i % 3) * 0.38, 0.1 + (i / 3) * 0.2, -0.15), stone.darkened((i % 2) * 0.05))
	for i in 3:
		b.cyl(0.17, 0.18, Vector3(-1.25 + i * 0.36, 0, 1.35), stone.lightened(0.04), -1.0, 12, S.PLAIN)
	for i in 3:
		_rock(b, Transform3D(), Vector3(0.0 + i * 0.25, 0.14, 0.55 + (i % 2) * 0.25), Vector3(0.32, 0.27, 0.28), stone.darkened(0.1 + i * 0.04), 225 + i)
	_tool(b, Vector3(-0.2, 0, 1.0), -0.3, Color("6a6a68"), Vector3(0.1, 0.04, 0.04))
	_tufts(b, [Vector3(1.45, 0, 0.2), Vector3(-1.45, 0, 0.2), Vector3(0.25, 0, 1.45)])
	b.spot = sh * Vector3(-0.5, 0, 1.2)  # at the banker


## The sculptor's studio: a portico of marble columns before a lime-rendered studio at the back, a finished statue
## and a bust in its shade; on the front left a big figure being cut out of its block inside a timber scaffold; a
## finished statue on its plinth and a herm on the right, blocks and chips, a cypress.
static func _studio(b: Builder) -> void:
	_block(b, Transform3D(Basis(), Vector3(-0.25, 0, -1.25)), 2.3, 0.5, 1.0, 81, Color("d9b48a"))  # ochre render, so the marble shows
	var run := 2.5
	for i in 5:
		var x := -1.4 + i * 0.55
		b.cyl(0.07, 0.92, Vector3(x, 0.08, -0.7), MARBLE, 0.06, 8, S.PLAIN)
		_fb(b, Transform3D(), Vector3(0.17, 0.05, 0.17), Vector3(x, 1.02, -0.7), MARBLE)
	_fb(b, Transform3D(), Vector3(run, 0.08, 0.98), Vector3(-0.3, 0.04, -0.98), Color("bfb29a"))  # the floor
	_fb(b, Transform3D(), Vector3(run + 0.05, 0.12, 0.14), Vector3(-0.3, 1.1, -0.7), Color("ece6d8"))  # the beam
	_fb(b, Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3()), Vector3(run + 0.25, 0.06, 0.85), Vector3(-0.3, 1.28, -1.02), Color("b0583a"), S.TILES)
	for i in 10:
		_fb(b, Transform3D(), Vector3(0.07, 0.09, 0.025), Vector3(-1.5 + i * 0.27, 1.2, -0.58), Color("a84e32"))
	_statue(b, Vector3(-1.0, 0.08, -1.1), 1.1)
	b.cyl(0.07, 0.4, Vector3(0.1, 0.08, -1.1), MARBLE.darkened(0.05), -1.0, 8, S.PLAIN)
	b.ball(0.1, Vector3(0.1, 0.58, -1.1), MARBLE, 1.1, 6, S.PLAIN)  # a bust on a pillar
	var w := Vector3(-0.6, 0, 0.55)  # the figure in the block, in its scaffold
	_fb(b, Transform3D(), Vector3(0.5, 0.55, 0.45), w + Vector3(0, 0.275, 0), MARBLE.darkened(0.04))
	_fb(b, Transform3D(), Vector3(0.2, 0.32, 0.14), w + Vector3(0, 0.71, 0.04), MARBLE)
	_fb(b, Transform3D(), Vector3(0.3, 0.12, 0.2), w + Vector3(0.05, 0.6, -0.05), MARBLE.darkened(0.08))
	b.ball(0.07, w + Vector3(0, 0.95, 0.04), MARBLE, 1.1, 6, S.PLAIN)
	for x in [-0.38, 0.38]:
		for z in [-0.35, 0.35]:
			_fb(b, Transform3D(), Vector3(0.04, 1.05, 0.04), w + Vector3(x, 0.525, z), WOOD)
	_fb(b, Transform3D(), Vector3(0.85, 0.04, 0.2), w + Vector3(0, 0.62, -0.32), Color("9a7650"))
	_fb(b, Transform3D(), Vector3(0.8, 0.03, 0.03), w + Vector3(0, 1.02, 0.35), WOOD)
	for i in 14:
		b.ball(0.03, w + Vector3((_r(i, 231) - 0.5) * 1.0, 0.01, 0.35 + _r(i, 232) * 0.4), MARBLE, 0.5, 4, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.34, 0.3, 0.34), Vector3(0.75, 0.15, 0.2), Color("a89f8c"))  # a finished statue, a herm, blocks
	_statue(b, Vector3(0.75, 0.3, 0.2), 1.25, MARBLE, -0.3)
	_fb(b, Transform3D(), Vector3(0.14, 0.6, 0.14), Vector3(1.25, 0.3, 0.95), MARBLE.darkened(0.04))
	b.ball(0.09, Vector3(1.25, 0.68, 0.95), MARBLE, 1.1, 6, S.PLAIN)
	for i in 2:
		_fb(b, Transform3D(Basis(Vector3.UP, i * 0.4), Vector3()), Vector3(0.42, 0.3, 0.32), Vector3(0.35 + i * 0.4, 0.15, 1.2), MARBLE.darkened(0.06 + i * 0.03))
	_cypress(b, Vector3(1.35, 0, -0.45), 1.5)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 0.45), Vector3(-0.05, 0, 1.45)])
	b.spot = w + Vector3(0.45, 0, 0.45)  # carving


## The toolsmith: a stone smithy at the back left with a tall chimney, an open forge under a lean-to beside it,
## the hearth glowing, leather bellows; the anvil on a stump with a quench trough, a big grindstone on its frame,
## a rack of new tools, iron bars and charcoal at the front.
static func _smithy(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.75, 0, -1.0))
	_cottage(b, f, 1.45, 0.95, 0.85, 0.44, 91, Color("d6c6a4"), Color("5a4a3a"), false, -0.3, [0.3])
	var ch := f * Vector3(0.6, 0, -0.25)
	_block(b, Transform3D(Basis(), ch), 0.34, 0.34, 1.85, 93, Color("c8b48c"))
	_fb(b, Transform3D(), Vector3(0.42, 0.06, 0.42), ch + Vector3(0, 1.86, 0), Color("a89f8c"))
	b.ball(0.12, ch + Vector3(0.05, 2.02, 0), Color(0.62, 0.6, 0.58), 0.8, 6, S.PLAIN)
	var g := Transform3D(Basis(), Vector3(0.75, 0, -1.0))
	_lean_to(b, g, 1.35, 0.95, 0.85, 95, Color("d6c6a4"))
	var hearth := g * Vector3(-0.15, 0, -0.1)
	_fb(b, Transform3D(), Vector3(0.6, 0.45, 0.5), hearth + Vector3(0, 0.225, 0), Color("a89f8c"))
	_fb(b, Transform3D(), Vector3(0.4, 0.05, 0.3), hearth + Vector3(0, 0.47, 0), Color("e8742a"))
	_fb(b, Transform3D(), Vector3(0.2, 0.03, 0.15), hearth + Vector3(0, 0.5, 0), Color("f4c44a"))
	_fb(b, Transform3D(), Vector3(0.36, 0.5, 0.3), hearth + Vector3(0, 0.75, -0.12), Color("8a8478"))  # the hood
	b.ball(0.16, hearth + Vector3(0.48, 0.35, 0), Color("7a5236"), 0.6, 7, S.PLAIN)  # the bellows
	_fb(b, Transform3D(), Vector3(0.25, 0.04, 0.04), hearth + Vector3(0.3, 0.38, 0), WOOD_DARK)
	var an := Vector3(0.35, 0, -0.05)  # the anvil, the quench trough, the grindstone
	b.cyl(0.13, 0.26, an, WOOD_DARK, 0.12, 8, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.3, 0.1, 0.12), an + Vector3(0, 0.31, 0), Color("4a4a48"))
	_fb(b, Transform3D(), Vector3(0.1, 0.05, 0.08), an + Vector3(0.18, 0.33, 0), Color("4a4a48"))
	_fb(b, Transform3D(), Vector3(0.55, 0.22, 0.25), Vector3(0.95, 0.11, 0.2), Color("b9ae98"))
	_fb(b, Transform3D(), Vector3(0.45, 0.02, 0.15), Vector3(0.95, 0.21, 0.2), Color("3a4a5a"))
	var gs := Vector3(1.0, 0, 0.95)
	for z in [-0.12, 0.12]:
		_fb(b, Transform3D(), Vector3(0.05, 0.42, 0.05), gs + Vector3(0, 0.21, z), WOOD)
	b.add(_wheel_stone(), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(2.2, 1.0, 2.2)), gs + Vector3(0, 0.38, 0)), Color("b9ae98"), S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.04, 0.04, 0.4), gs + Vector3(0, 0.38, 0), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.04, 0.15, 0.04), gs + Vector3(0, 0.32, 0.22), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(1.2, 0.04, 0.04), Vector3(-0.85, 0.55, 0.3), WOOD)  # a rack of new tools
	for x in [-1.42, -0.28]:
		_fb(b, Transform3D(), Vector3(0.05, 0.6, 0.05), Vector3(x, 0.3, 0.3), WOOD_DARK)
	var heads := [Vector3(0.12, 0.03, 0.09), Vector3(0.04, 0.12, 0.06), Vector3(0.14, 0.03, 0.05)]
	for i in 6:
		b.slab(Vector3(0.025, 0.62, 0.025), Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(-1.35 + i * 0.19, 0.3, 0.38)), WOOD, S.PLAIN)
		_fb(b, Transform3D(), heads[i % 3], Vector3(-1.35 + i * 0.19, 0.04, 0.5), Color("6a6a68"))
	for i in 5:  # iron bars, charcoal
		_fb(b, Transform3D(), Vector3(0.6, 0.04, 0.04), Vector3(-0.2, 0.02 + (i / 3) * 0.04, 1.2 + (i % 3) * 0.05), Color("5a5552"))
	for i in 3:
		_sack(b, Vector3(-1.25 + i * 0.25, 0, 1.15 + (i % 2) * 0.15), Color("3a3430"))
	b.ball(0.2, Vector3(-0.75, 0, 1.3), Color("2a2622"), 0.5, 7, S.PLAIN)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 0.75), Vector3(0.2, 0, 1.45)])
	b.spot = an + Vector3(-0.1, 0, 0.3)  # at the anvil


## A ring of dry-stone wall round c (n sides of radius r), the side numbered gap left open for a gate.
static func _stone_ring(b: Builder, c: Vector3, r: float, n: int, s: int, gap := -1) -> void:
	for i in n:
		if i == gap:
			continue
		var p0 := c + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * r
		var p1 := c + Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n)) * r
		var half := p0.distance_to(p1) * 0.5 + 0.04
		_drystone(b, -half, half, s + i, Transform3D(Basis(Vector3.UP, atan2(-(p1 - p0).z, (p1 - p0).x)), (p0 + p1) * 0.5))


## A small island house: a whitewashed cube with a flat roof and a low parapet, a blue door and a window, a stone
## step and a pot; front +z in frame f.
static func _cube_house(b: Builder, f: Transform3D, w: float, d: float, h: float, s: int, door := Color("4d7591")) -> void:
	_block(b, f, w, d, h, s, WALL)
	_fb(b, f, Vector3(w + 0.08, 0.06, d + 0.08), Vector3(0, h + 0.03, 0), Color("e8e0cc"))
	for sx in [-1, 1]:
		_fb(b, f, Vector3(0.06, 0.1, d + 0.08), Vector3(sx * (w * 0.5 + 0.01), h + 0.11, 0), WALL)
	_fb(b, f, Vector3(w + 0.08, 0.1, 0.06), Vector3(0, h + 0.11, -d * 0.5 - 0.01), WALL)
	_fb(b, f, Vector3(0.3, 0.55, 0.04), Vector3(-w * 0.22, 0.275, d * 0.5 + 0.02), door)
	_fb(b, f, Vector3(0.4, 0.05, 0.1), Vector3(-w * 0.22, 0.6, d * 0.5 + 0.04), WOOD_DARK)
	_win(b, f, Vector3(w * 0.25, 0.45, d * 0.5 + 0.02), door)
	_rock(b, f, Vector3(-w * 0.22, 0.03, d * 0.5 + 0.14), Vector3(0.45, 0.07, 0.2), Color("c8bca2"), s)
	_fb(b, f, Vector3(w * 0.9, 0.12, d * 0.9), Vector3(0, 0.06, 0), Color("ddd5c2"))  # a whitewashed foot


## An A-frame hut of poles covered in bark and turf, its open end to the front (+z) of frame f.
static func _bark_hut(b: Builder, f: Transform3D, w: float, d: float, h: float, s: int) -> void:
	var a := atan2(h, w * 0.5)
	var side := Vector2(w * 0.5, h).length()
	for sx in [-1, 1]:
		b.slab(Vector3(side, 0.07, d), Transform3D(f.basis * Basis(Vector3.BACK, -sx * a), f * Vector3(sx * w * 0.25, h * 0.5, 0)), Color("6a5440"), S.PLANKS)
		for i in 3:
			_rock(b, f, Vector3(sx * w * (0.12 + i * 0.12), h * (0.75 - i * 0.24), (_r(s + i, 241) - 0.5) * d * 0.7), Vector3(0.26, 0.05, 0.22), MOSS.lightened(_r(s + i, 242) * 0.2), s + i)
	b.slab(Vector3(0.05, 0.05, d + 0.25), Transform3D(f.basis, f * Vector3(0, h + 0.02, 0)), WOOD_DARK, S.PLAIN)
	_fb(b, f, Vector3(w * 0.8, h * 0.8, 0.04), Vector3(0, h * 0.3, -d * 0.5 + 0.03), Color("5a4634"))  # the closed back
	_fb(b, f, Vector3(w * 0.35, h * 0.55, 0.02), Vector3(0, h * 0.25, d * 0.5 - 0.05), INTERIOR)


## Flax: pulled flax stands in stooks to dry at the back, bundles are retted (rotted soft) under stones in a pond on
## the left, then broken on a wooden brake and combed out on a heckle; the fibre is twisted into hanks by the hut.
static func _flaxfarm(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.85, 0, -0.95))
	_cottage(b, f, 1.25, 0.95, 0.78, 0.4, 101, MUD, Color("5f7fa8"), true, -0.25, [0.3])
	for row in 2:  # the stooks: bundles leaned together in cones
		for i in 3:
			var p := Vector3(-1.25 + i * 0.4 + row * 0.2, 0, -1.25 + row * 0.42)
			for k in 4:
				var a := k * TAU / 4 + row
				b.slab(Vector3(0.07, 0.48, 0.07), Transform3D(Basis(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP).normalized(), 0.3), p + Vector3(cos(a), 0, sin(a)) * 0.07 + Vector3(0, 0.23, 0)), Color("c4b070").darkened(k * 0.04), S.PLAIN)
			b.card(p + Vector3(0, 0.5, 0), Vector2(0.24, 0.2), Color("b9ab6c"), C.STALKS, Vector3.UP)
	var pond := Vector3(-0.7, 0, 0.75)  # the retting pond, stones holding the bundles under
	_fb(b, Transform3D(), Vector3(1.2, 0.02, 0.85), pond + Vector3(0, 0.01, 0), Color("5a7a6a"))
	for i in 12:
		var a := i * TAU / 12
		_rock(b, Transform3D(), pond + Vector3(cos(a) * 0.66, 0.05, sin(a) * 0.47), Vector3(0.2, 0.1, 0.16), _rock_tone(i), 250 + i)
	for i in 4:
		b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3(1.0, 1.6, 1.0)), pond + Vector3(-0.2 + (i % 2) * 0.35, 0.03, -0.2 + (i / 2) * 0.35)), Color("9a8a50"), S.PLAIN)
		_rock(b, Transform3D(), pond + Vector3(-0.2 + (i % 2) * 0.35, 0.09, -0.2 + (i / 2) * 0.35), Vector3(0.14, 0.09, 0.12), Color("a89f8c"), 262 + i)
	var brake := Vector3(0.65, 0, 0.35)  # the brake: a trough on legs, a hinged beater, broken stems under it
	for x in [-0.28, 0.28]:
		_fb(b, Transform3D(), Vector3(0.05, 0.3, 0.2), brake + Vector3(x, 0.15, 0), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.7, 0.08, 0.14), brake + Vector3(0, 0.34, 0), WOOD)
	b.slab(Vector3(0.75, 0.05, 0.06), Transform3D(Basis(Vector3.BACK, 0.35), brake + Vector3(0.0, 0.5, 0.03)), WOOD.lightened(0.08), S.PLAIN)
	for i in 6:
		b.slab(Vector3(0.35, 0.012, 0.012), Transform3D(Basis(Vector3.UP, _r(i, 245) * 2.0), brake + Vector3((_r(i, 246) - 0.5) * 0.5, 0.01, 0.25 + _r(i, 247) * 0.15)), Color("c4b070"), S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.4, 0.05, 0.14), Vector3(1.15, 0.32, 1.05), WOOD)  # the heckle: a board of iron teeth
	for x in [1.0, 1.3]:
		_fb(b, Transform3D(), Vector3(0.04, 0.32, 0.12), Vector3(x, 0.16, 1.05), WOOD_DARK)
	for i in 6:
		_fb(b, Transform3D(), Vector3(0.012, 0.07, 0.012), Vector3(1.03 + i * 0.05, 0.38, 1.05), Color("6a6a68"))
	for i in 4:  # hanks of fibre on a peg rail by the hut
		_fb(b, f, Vector3(0.08, 0.22, 0.05), Vector3(-0.45 + i * 0.13, 0.5, 0.52), Color("d8cfa8"))
	_fb(b, f, Vector3(0.6, 0.025, 0.025), Vector3(-0.25, 0.62, 0.52), WOOD)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 1.45), Vector3(0.05, 0, -0.2)])
	b.spot = brake + Vector3(-0.15, 0, 0.3)  # at the brake


## Sheep: a round fold of dry-stone wall with the flock inside fills the left and front, a gate to the yard; a
## thatched shepherd's hut on the back right, a shearing bench with fleeces, a washing tub, bales of wool.
static func _sheepfarm(b: Builder) -> void:
	var c := Vector3(-0.5, 0, 0.35)
	_stone_ring(b, c, 0.95, 10, 271, 0)
	for i in 6:
		var a := i * 1.05 + 0.4
		_beast(b, c + Vector3(cos(a), 0, sin(a)) * (0.25 + (i % 3) * 0.18), i * 1.9, Color("f0ebdc").darkened((i % 3) * 0.04), Color("3a3430"))
	b.card(c + Vector3(0.1, 0.12, -0.2), Vector2(0.3, 0.24), Color("b5ad66"), C.TUFT, Vector3.UP)
	_fb(b, Transform3D(), Vector3(0.04, 0.4, 0.04), c + Vector3(0.95, 0.2, 0.32), WOOD_DARK)  # the gate
	_fb(b, Transform3D(Basis(Vector3.UP, -0.9), Vector3()), Vector3(0.36, 0.25, 0.03), c + Vector3(1.05, 0.2, 0.48), WOOD)
	var f := Transform3D(Basis(), Vector3(0.9, 0, -1.0))
	_cottage(b, f, 1.15, 0.9, 0.75, 0.42, 273, MUD, Color("6f8590"), true, 0.2, [-0.25])
	var sb := Vector3(1.0, 0, 0.1)  # the shearing bench with a sheep on it, fleeces piled beside
	_fb(b, Transform3D(), Vector3(0.6, 0.05, 0.3), sb + Vector3(0, 0.28, 0), WOOD)
	for x in [-0.25, 0.25]:
		_fb(b, Transform3D(), Vector3(0.05, 0.28, 0.26), sb + Vector3(x, 0.14, 0), WOOD_DARK)
	_beast(b, sb + Vector3(0, 0.12, 0), 0.0, Color("e8e2d0"), Color("3a3430"))
	for i in 3:
		b.ball(0.15, sb + Vector3(-0.15 + i * 0.2, 0.06, 0.45), Color("f0ebdc").darkened(i * 0.03), 0.45, 7, S.PLAIN)
	_tub(b, Vector3(1.2, 0, 0.85), 0.2, Color("b8c8c8"))
	for i in 3:  # wool bales, tied
		var p := Vector3(0.45 + i * 0.32, 0, 1.3)
		_fb(b, Transform3D(), Vector3(0.28, 0.22, 0.22), p + Vector3(0, 0.11, 0), Color("e2d9c0"))
		_fb(b, Transform3D(), Vector3(0.02, 0.23, 0.23), p + Vector3(0, 0.11, 0), Color("8a7a5a"))
	b.slab(Vector3(0.025, 0.8, 0.025), Transform3D(Basis(Vector3.BACK, 0.15), f * Vector3(-0.75, 0.4, 0.55)), WOOD, S.PLAIN)  # the crook
	_tufts(b, [Vector3(-1.45, 0, -1.3), Vector3(0.0, 0, -1.4), Vector3(1.45, 0, 0.5)])
	b.spot = sb + Vector3(0.0, 0, -0.3)  # shearing


## Goats: a stone goat shed with a flat roof the goats climb on, a rocky outcrop on the left with goats on it,
## a milking stool and pails, cheeses drying on a shaded rack, a wattle pen at the front.
static func _goatfarm(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.55, 0, -1.0))
	_block(b, f, 1.7, 0.95, 0.7, 281, Color("cdb894"))
	_fb(b, f, Vector3(1.8, 0.08, 1.05), Vector3(0, 0.74, 0), Color("8a7a5a"))  # beams and packed earth on top
	_fb(b, f, Vector3(1.6, 0.03, 0.85), Vector3(0, 0.79, 0), Color("a08a64"))
	for i in 7:
		_fb(b, f, Vector3(0.06, 0.06, 0.12), Vector3(-0.8 + i * 0.27, 0.66, 0.53), WOOD_DARK)
	_arch_door(b, f, Vector3(-0.35, 0, 0.5), 0.36, 0.5)
	_win(b, f, Vector3(0.45, 0.4, 0.5), Color("6a8a58"))
	for i in 2:
		_beast(b, f * Vector3(-0.2 + i * 0.6, 0.8, -0.1 + i * 0.2), 0.8 + i * 2.3, Color("8a6a4a").darkened(i * 0.15), Color("3a2a1e"))
	_stairs(b, f * Vector3(0.95, 0, 0.1), 1.0)
	_karst(b, Vector3(-1.05, 0, -0.75), 0.42, 3, 285)  # the outcrop, a goat on top
	_beast(b, Vector3(-1.05, 0.42, -0.8), 2.0, Color("efe8d8"), Color("6a5a4a"))
	_phrygana(b, Vector3(-1.3, 0, -0.2), 0.8, 2)
	var p := Vector3(-0.35, 0, 0.75)  # the pen
	_wattle(b, p + Vector3(-1.05, 0, -0.5), p + Vector3(0.75, 0, -0.5))
	_wattle(b, p + Vector3(-1.05, 0, -0.5), p + Vector3(-1.05, 0, 0.6))
	_wattle(b, p + Vector3(-1.05, 0, 0.6), p + Vector3(0.75, 0, 0.6))
	for i in 3:
		_beast(b, p + Vector3(-0.7 + i * 0.4, 0, -0.1 + (i % 2) * 0.3), 0.6 + i * 1.7, [Color("8a6a4a"), Color("3a3430"), Color("d8ccb8")][i], Color("3a2a1e"))
	_fb(b, Transform3D(), Vector3(0.6, 0.06, 0.16), p + Vector3(-0.2, 0.15, 0.45), Color("8a7458"))  # a hay trough
	var r := Vector3(1.05, 0, 0.55)  # the cheese rack under a reed shade
	for x in [-0.3, 0.3]:
		for z in [-0.25, 0.25]:
			_fb(b, Transform3D(), Vector3(0.04, 0.8, 0.04), r + Vector3(x, 0.4, z), WOOD)
	_fb(b, Transform3D(), Vector3(0.75, 0.04, 0.65), r + Vector3(0, 0.82, 0), Color("c4a463"), S.THATCH)
	for k in 2:
		_fb(b, Transform3D(), Vector3(0.6, 0.03, 0.45), r + Vector3(0, 0.3 + k * 0.25, 0), Color("b08a50"))
		for i in 4:
			b.cyl(0.07, 0.06, r + Vector3(-0.2 + i * 0.13, 0.32 + k * 0.25, -0.08 + (i % 2) * 0.15), Color("f2ead0"), -1.0, 8, S.PLAIN)
	b.cyl(0.06, 0.12, Vector3(0.6, 0, 1.25), WOOD_DARK, -1.0, 6, S.PLAIN)  # milking stool and pails
	for i in 2:
		_tub(b, Vector3(0.95 + i * 0.25, 0, 1.3), 0.09, Color("f6f2e6"))
	_tufts(b, [Vector3(1.45, 0, -0.2), Vector3(-1.45, 0, 1.45), Vector3(0.2, 0, -0.35)])
	b.spot = Vector3(0.6, 0, 1.0)  # milking


## The clay pit: a pit cut into the ground on the left with stepped walls of red clay and a ladder, spoil heaps on
## its rim; clay is trodden soft with water in a puddling trough, cut into blocks and dried in rows; a small
## thatched store holds the dry clay.
static func _claypit(b: Builder) -> void:
	var c := Vector3(-0.55, 0, -0.35)
	var clay := Color("a8643e")
	for i in 3:  # the pit: each step down a little smaller and darker, the rim heaped round it
		_fb(b, Transform3D(), Vector3(1.6 - i * 0.35, 0.02, 1.4 - i * 0.3), c + Vector3(0.0, 0.012 + i * 0.002, 0.0), clay.darkened(0.08 + i * 0.1))
	for i in 10:
		var a := i * TAU / 10
		_rock(b, Transform3D(), c + Vector3(cos(a) * 0.85, 0.08, sin(a) * 0.76), Vector3(0.34, 0.2, 0.28), Color("b8754a").darkened(_r(i, 291) * 0.15), 290 + i)
	_fb(b, Transform3D(), Vector3(0.5, 0.06, 0.4), c + Vector3(0.1, 0.03, 0.05), Color("5a7a8a"))  # seep water in the bottom
	for x in [-0.08, 0.08]:  # a ladder out of the pit
		b.slab(Vector3(0.03, 0.7, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.9), c + Vector3(-0.3 + x, 0.2, 0.45)), WOOD, S.PLAIN)
	for i in 3:
		_fb(b, Transform3D(), Vector3(0.18, 0.02, 0.025), c + Vector3(-0.3, 0.08 + i * 0.12, 0.3 + i * 0.15), WOOD)
	_tool(b, c + Vector3(0.45, 0, 0.1), 0.3, Color("6a6a68"), Vector3(0.1, 0.12, 0.03))
	var f := Transform3D(Basis(), Vector3(1.0, 0, -1.05))
	_cottage(b, f, 1.0, 0.8, 0.72, 0.36, 293, Color("d0a479"), Color("8a6a3a"), true, 0.15, [])
	var t := Vector3(0.95, 0, -0.05)  # the puddling trough, the clay in it trodden smooth
	_fb(b, Transform3D(), Vector3(0.8, 0.2, 0.55), t + Vector3(0, 0.1, 0), WOOD)
	_fb(b, Transform3D(), Vector3(0.68, 0.02, 0.43), t + Vector3(0, 0.2, 0), Color("9a5a38"))
	_tub(b, t + Vector3(-0.55, 0, 0.1), 0.13, Color("5a7a8a"))
	for i in 12:  # the drying rows
		_fb(b, Transform3D(), Vector3(0.2, 0.1, 0.13), Vector3(-1.2 + (i % 6) * 0.27, 0.05, 0.85 + (i / 6) * 0.25), Color("c08a5a").lightened((i / 6) * 0.08))
	for i in 3:
		_fb(b, Transform3D(), Vector3(0.2, 0.1, 0.13), Vector3(0.55 + (i % 2) * 0.24, 0.05 + (i / 2) * 0.1, 0.75), Color("d0a070"))
	_basket(b, Vector3(1.2, 0, 1.25))
	_cart(b, Vector3(0.6, 0, 1.2), 0.2, clay)
	_tufts(b, [Vector3(1.45, 0, 0.55), Vector3(-1.45, 0, 1.45), Vector3(-1.45, 0, -1.4)])
	b.spot = t + Vector3(0.0, 0.2, 0.0)  # treading the clay


## The charcoal burner's camp: a turf-covered mound smoking as it burns on the left, an opened one on the right with
## the black charcoal raked out of it; billets stacked to dry at the back, a bark hut, sacks and a long rake.
static func _charcoal(b: Builder) -> void:
	_bark_hut(b, Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.0, 0, -1.0)), 0.9, 0.95, 0.8, 301)
	for i in 3:
		_firewood(b, Vector3(-1.1 + i * 0.42, 0, -1.25))
	_woodpile(b, Vector3(-0.2, 0, -1.25), 4, 6)
	var m := Vector3(-0.55, 0, 0.3)  # the burning mound: turf over a dome of stacked wood, smoke from vents
	b.ball(0.62, m, Color("4a3e30"), 0.62, 12, S.PLAIN)
	for i in 10:
		var a := i * 0.63
		_rock(b, Transform3D(), m + Vector3(cos(a) * 0.5, 0.12 + _r(i, 305) * 0.16, sin(a) * 0.5), Vector3(0.16, 0.06, 0.13), Color("5a5a34").lightened(_r(i, 306) * 0.15), 305 + i)
	for k in 2:
		var v := m + Vector3(-0.1 + k * 0.3, 0.38 - k * 0.05, 0.1 - k * 0.15)
		for i in 3:
			b.ball(0.06 + i * 0.035, v + Vector3(0.04 * i, 0.06 + i * 0.2, -0.03 * i), Color(0.8, 0.79, 0.76).lightened(i * 0.04), 0.8, 6, S.PLAIN)
	var o := Vector3(0.65, 0, 0.55)  # the opened mound: a black heap, the charcoal raked into rows
	b.ball(0.38, o, Color("26221e"), 0.45, 10, S.PLAIN)
	for i in 6:
		_rock(b, Transform3D(), o + Vector3(-0.45 + i * 0.18, 0.04, 0.42), Vector3(0.12, 0.06, 0.1), Color("2e2a26"), 312 + i)
	b.slab(Vector3(0.025, 0.95, 0.025), Transform3D(Basis(Vector3.BACK, 1.2), o + Vector3(0.1, 0.12, 0.6)), WOOD, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.04, 0.03, 0.2), o + Vector3(-0.32, 0.02, 0.6), Color("5a5552"))
	for i in 4:
		_sack(b, Vector3(-1.25 + i * 0.22, 0, 1.25 - (i % 2) * 0.12), Color("3a3430"))
	b.ball(0.12, Vector3(0.2, 0.0, -0.3), Color("3a3028"), 0.4, 6, S.PLAIN)  # the camp fire
	b.ball(0.05, Vector3(0.2, 0.04, -0.3), Color("e8742a"), 0.6, 5, S.PLAIN)
	b.cyl(0.13, 0.25, Vector3(1.3, 0, 0.0), WOOD_DARK, 0.12, 8, S.PLAIN)  # a chopping stump
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, -0.4), Vector3(0.1, 0, 1.4)])
	b.spot = m + Vector3(0.55, 0, 0.45)  # tending the mound


## The murex dyers on the shore: a flat-roofed white house, a great heap of crushed shells beside it (the smell is
## part of the job), stone slabs to crack the snails, tubs of live murex in sea water, a lead vat over a hearth
## under a reed shade simmering purple, purple cloth drying, an upturned boat.
static func _murexhut(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.85, 0, -1.0))
	_cube_house(b, f, 1.25, 0.95, 0.85, 321, Color("6a1f4f"))
	var h := Vector3(0.7, 0, -0.9)  # the shell heap
	for i in 22:
		var a := i * 2.39
		var r := 0.12 + (i % 7) * 0.08
		b.ball(0.07 + _r(i, 322) * 0.04, h + Vector3(cos(a) * r, 0.42 - r * 0.7 + _r(i, 323) * 0.05, sin(a) * r * 0.8), Color("e2d4c4").darkened(_r(i, 324) * 0.15), 1.2, 4, S.PLAIN)
	b.ball(0.55, h + Vector3(0, -0.1, 0), Color("d6c8b8"), 0.6, 9, S.PLAIN)
	var v := Vector3(-0.35, 0, 0.25)  # the vat on its hearth, under the shade
	_fb(b, Transform3D(), Vector3(0.6, 0.32, 0.6), v + Vector3(0, 0.16, 0), Color("a89f8c"))
	_fb(b, Transform3D(), Vector3(0.2, 0.12, 0.04), v + Vector3(0, 0.1, 0.31), Color("e8742a"))
	b.cyl(0.25, 0.12, v + Vector3(0, 0.32, 0), Color("7a7e80"), 0.26, 12, S.PLAIN)
	b.cyl(0.22, 0.01, v + Vector3(0, 0.43, 0), Color("5a1a48"), -1.0, 12, S.PLAIN)
	b.ball(0.08, v + Vector3(0.05, 0.6, 0), Color(0.86, 0.85, 0.82), 0.8, 6, S.PLAIN)
	for x in [-0.45, 0.45]:
		for z in [-0.4, 0.4]:
			_fb(b, Transform3D(), Vector3(0.04, 0.95, 0.04), v + Vector3(x, 0.475, z), WOOD)
	_fb(b, Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3()), Vector3(1.05, 0.04, 0.95), v + Vector3(0, 0.97, 0), Color("c4a463"), S.THATCH)
	for i in 2:  # the cracking slabs, crushed shells and purple stains
		_rock(b, Transform3D(), Vector3(0.45 + i * 0.4, 0.06, 0.2), Vector3(0.36, 0.12, 0.3), Color("a89f8c"), 330 + i)
		b.cyl(0.12, 0.004, Vector3(0.5 + i * 0.4, 0.12, 0.25), Color("6a1f4f"), -1.0, 7, S.PLAIN)
	for i in 3:
		_tub(b, Vector3(0.6 + i * 0.3, 0, 0.75 + (i % 2) * 0.1), 0.13, Color("4f7a8a"))
	_laundry(b, Vector3(-1.4, 0, 0.85), Vector3(-0.3, 0, 1.3))
	var boat := Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.BACK, PI), Vector3(0.8, 0.2, 1.3))  # upturned
	b.slab(Vector3(0.95, 0.12, 0.34), boat, Color("6e4a2e"), S.PLAIN)
	b.slab(Vector3(0.8, 0.08, 0.26), boat * Transform3D(Basis(), Vector3(0, -0.09, 0)), Color("4f7a8a"), S.PLAIN)
	_tufts(b, [Vector3(1.45, 0, 0.2), Vector3(-1.45, 0, 0.2), Vector3(0.0, 0, -0.45)])
	b.spot = v + Vector3(0.5, 0, 0.3)  # stirring the vat


## A mine's timbered mouth in the rock at the back of frame f: dark opening, posts, a lintel beam, rails.
static func _adit(b: Builder, f: Transform3D, ore: Color, s: int) -> void:
	for i in 9:  # the hillside of rock round the mouth
		var a := PI + i * PI / 8
		_rock(b, f, Vector3(cos(a) * 0.75, 0.3 + (i % 3) * 0.2, -0.35 + sin(a) * 0.35), Vector3(0.6, 0.75, 0.55), ROCK_TONES[(i + s) % ROCK_TONES.size()], s + i)
	_karst(b, f * Vector3(-0.2, 0, -0.55), 0.6, 3, s + 20)
	_fb(b, f, Vector3(0.48, 0.58, 0.1), Vector3(0, 0.29, 0.02), Color("1e1a16"))
	for x in [-0.27, 0.27]:
		_fb(b, f, Vector3(0.08, 0.66, 0.08), Vector3(x, 0.33, 0.08), WOOD_DARK)
	_fb(b, f, Vector3(0.7, 0.09, 0.12), Vector3(0, 0.68, 0.08), WOOD_DARK)
	for i in 3:
		_rock(b, f, Vector3(-0.5 + i * 0.5, 0.05, 0.25), Vector3(0.2, 0.1, 0.16), ore.darkened(0.2), s + 30 + i)
	for x in [-0.12, 0.12]:
		_fb(b, f, Vector3(0.03, 0.02, 1.2), Vector3(x, 0.01, 0.65), Color("5a4a3a"))
	for i in 6:
		_fb(b, f, Vector3(0.34, 0.02, 0.05), Vector3(0, 0.005, 0.15 + i * 0.2), WOOD_DARK)


## The copper mine: an adit into the hill at the back left, rails out to the sorting floor where ore is picked
## over at a table, a timber sluice where it is washed (the spoil below it stained green), ore in a cart and in
## baskets, a miners' hut on the right.
static func _coppermine(b: Builder) -> void:
	var ore := Color("4f8a6a")  # malachite green
	var f := Transform3D(Basis(), Vector3(-0.65, 0, -0.95))
	_adit(b, f, ore, 341)
	_cart(b, f * Vector3(0.0, 0, 0.95), PI / 2, Color("8a6a4a"))
	_cottage(b, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(1.05, 0, -0.75)), 1.3, 0.8, 0.72, 0.36, 343, MUD, Color("5a4a3a"), false, 0.2, [-0.3])
	var t := Vector3(-0.85, 0, 0.75)  # the sorting table, green ore on it
	_fb(b, Transform3D(), Vector3(0.7, 0.04, 0.4), t + Vector3(0, 0.34, 0), WOOD)
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.05, 0.34, 0.35), t + Vector3(x, 0.17, 0), WOOD_DARK)
	for i in 7:
		_rock(b, Transform3D(), t + Vector3(-0.25 + i * 0.08, 0.39, (_r(i, 345) - 0.5) * 0.25), Vector3(0.07, 0.05, 0.06), ore.lightened(_r(i, 346) * 0.2) if i % 2 else Color("8a6a4a"), 345 + i)
	for i in 2:
		_heap_basket(b, t + Vector3(-0.2 + i * 0.4, 0, 0.45), ore if i else Color("8a6a4a"))
	var s := Vector3(0.45, 0, 0.45)  # the sluice: a sloping timber trough on trestles, water running down
	b.slab(Vector3(0.22, 0.12, 1.1), Transform3D(Basis(Vector3.RIGHT, 0.25), s + Vector3(0, 0.38, 0)), WOOD, S.PLAIN)
	b.slab(Vector3(0.15, 0.02, 1.05), Transform3D(Basis(Vector3.RIGHT, 0.25), s + Vector3(0, 0.44, 0)), Color("6a9ab4"), S.PLAIN)
	for z in [-0.35, 0.35]:
		_fb(b, Transform3D(), Vector3(0.3, 0.55 - z * 0.4, 0.05), s + Vector3(0, (0.55 - z * 0.4) * 0.5, z), WOOD_DARK)
	_tub(b, s + Vector3(0, 0, -0.75), 0.2, Color("6a9ab4"))
	b.ball(0.32, s + Vector3(0.05, 0, 0.85), Color("6a8a6a"), 0.35, 8, S.PLAIN)  # green-stained tailings
	_tool(b, Vector3(1.25, 0, 0.6), -0.3, Color("6a6a68"), Vector3(0.18, 0.04, 0.04))
	for i in 5:
		_rock(b, Transform3D(), Vector3(1.0 + (i % 3) * 0.17, 0.06 + (i / 3) * 0.08, 1.15), Vector3(0.16, 0.13, 0.15), ore.darkened(_r(i, 347) * 0.2), 348 + i)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 0.2), Vector3(0.0, 0, 1.45)])
	b.spot = t + Vector3(0.0, 0, 0.35)  # sorting


## The tin mine: a square shaft framed in timber with a windlass over it, its rope down the hole, a bucket coming
## up; a grey spoil heap behind; a round washing pit (buddle) where the ore is swirled clean; a stone hut.
static func _tinmine(b: Builder) -> void:
	var ore := Color("8a8e94")
	var sh := Vector3(-0.5, 0, -0.35)
	_fb(b, Transform3D(), Vector3(0.75, 0.14, 0.75), sh + Vector3(0, 0.07, 0), WOOD_DARK)  # the collar of timbers
	_fb(b, Transform3D(), Vector3(0.5, 0.15, 0.5), sh + Vector3(0, 0.075, 0), Color("141210"))
	for z in [-0.42, 0.42]:
		_fb(b, Transform3D(), Vector3(0.08, 0.75, 0.08), sh + Vector3(0, 0.375, z), WOOD)
		_fb(b, Transform3D(), Vector3(0.06, 0.06, 0.25), sh + Vector3(0.0, 0.65, z + signf(z) * 0.1), WOOD_DARK)  # crank
	b.add(_log(), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(1.6, 0.5, 1.6)), sh + Vector3(0, 0.65, 0)), WOOD, S.PLAIN)
	b.cyl(0.07, 0.25, sh + Vector3(0, 0.56, 0), Color("b8a070"), -1.0, 8, S.PLAIN)  # rope wound on the drum
	_fb(b, Transform3D(), Vector3(0.012, 0.35, 0.012), sh + Vector3(0, 0.4, 0), Color("b8a070"))
	b.cyl(0.08, 0.13, sh + Vector3(0, 0.15, 0), WOOD, 0.09, 8, S.PLAIN)
	for i in 11:  # the spoil heap at the back
		var a := i * 2.4
		var r := 0.1 + (i % 4) * 0.15
		_rock(b, Transform3D(), Vector3(-0.2, 0, -1.15) + Vector3(cos(a) * r * 1.8, 0.35 - r * 0.6, sin(a) * r * 0.5), Vector3(0.34, 0.26, 0.3), _rock_tone(i).darkened(0.15), 360 + i)
	var bu := Vector3(0.55, 0, 0.6)  # the buddle: a round pit with a rendered rim, a sweep arm, muddy water
	b.cyl(0.5, 0.12, bu, Color("b9ae98"), 0.5, 14, S.PLAIN)
	b.cyl(0.42, 0.01, bu + Vector3(0, 0.12, 0), Color("7a8a8a"), -1.0, 14, S.PLAIN)
	b.cyl(0.05, 0.3, bu + Vector3(0, 0.12, 0), WOOD_DARK, -1.0, 6, S.PLAIN)
	_fb(b, Transform3D(Basis(Vector3.UP, 0.6), Vector3()), Vector3(0.75, 0.04, 0.04), bu + Vector3(0.0, 0.38, 0), WOOD)
	for i in 3:
		_fb(b, Transform3D(Basis(Vector3.UP, 0.6), Vector3()), Vector3(0.03, 0.15, 0.03), bu + Vector3(-0.25 + i * 0.25, 0.25, 0), WOOD_DARK)
	var f := Transform3D(Basis(), Vector3(1.0, 0, -0.95))
	_block(b, f, 0.9, 0.85, 0.72, 371, Color("c8b898"))
	_old_roof(b, f, 0.9, 0.85, 0.72, 0.34)
	_arch_door(b, f, Vector3(-0.15, 0, 0.44), 0.3, 0.48)
	for i in 6:  # ingots of black tin ore, a cart
		_rock(b, Transform3D(), Vector3(-1.25 + (i % 3) * 0.17, 0.06 + (i / 3) * 0.08, 0.95), Vector3(0.16, 0.13, 0.15), ore.darkened(_r(i, 372) * 0.3), 373 + i)
	_cart(b, Vector3(-0.55, 0, 1.25), 0.0, ore.darkened(0.3))
	_tool(b, Vector3(0.0, 0, 0.0), 0.3, Color("6a6a68"), Vector3(0.18, 0.04, 0.04))
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 0.3), Vector3(1.45, 0, -0.2)])
	b.spot = sh + Vector3(0.45, 0, 0.1)  # at the windlass


## The jade mine: jade is split out of a rock face at the back with bamboo scaffolding and ladders against it; the
## boulders come down on a bamboo sledge, and are washed in a stone trough so the green shows; an eastern shelter
## of red posts and a curved roof on the right holds the tools and the tea.
static func _jademine(b: Builder) -> void:
	for i in 4:
		_karst(b, Vector3(-1.05 + i * 0.6, 0, -1.15 + (i % 2) * 0.1), 0.55 + (i % 2) * 0.15, 3, 381 + i)
	for i in 3:  # jade veins showing in the face
		_rock(b, Transform3D(), Vector3(-0.8 + i * 0.6, 0.35 + (i % 2) * 0.15, -0.78), Vector3(0.22, 0.14, 0.08), JADE.lightened(i * 0.08), 385 + i)
	for x in [-0.9, -0.3, 0.3]:  # bamboo scaffold and ladders up the face
		_fb(b, Transform3D(), Vector3(0.04, 1.2, 0.04), Vector3(x, 0.6, -0.6), Color("a8b060"))
	_fb(b, Transform3D(), Vector3(1.4, 0.04, 0.04), Vector3(-0.3, 0.6, -0.6), Color("a8b060"))
	_fb(b, Transform3D(), Vector3(1.4, 0.04, 0.04), Vector3(-0.3, 1.1, -0.6), Color("a8b060"))
	_fb(b, Transform3D(), Vector3(1.3, 0.03, 0.25), Vector3(-0.3, 0.62, -0.72), Color("b8955a"))
	for x in [-0.08, 0.08]:
		b.slab(Vector3(0.03, 0.75, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.0 + x, 0.34, -0.45)), Color("a8b060"), S.PLAIN)
	var sl := Vector3(-0.75, 0, 0.35)  # a jade boulder on a bamboo sledge
	for x in [-0.15, 0.15]:
		_fb(b, Transform3D(), Vector3(0.04, 0.04, 0.8), sl + Vector3(x, 0.02, 0), Color("a8b060"))
	_rock(b, Transform3D(), sl + Vector3(0, 0.2, 0), Vector3(0.45, 0.32, 0.4), JADE.darkened(0.15), 389)
	_limb(b, sl + Vector3(0, 0.05, 0.4), sl + Vector3(0.1, 0.02, 0.95), 0.01, 0.01, Color("b8a070"))
	var tr := Vector3(0.0, 0, 0.95)  # the washing trough
	_fb(b, Transform3D(), Vector3(0.75, 0.25, 0.4), tr + Vector3(0, 0.125, 0), Color("8a8478"))
	_fb(b, Transform3D(), Vector3(0.63, 0.02, 0.28), tr + Vector3(0, 0.24, 0), Color("6a9ab4"))
	for i in 3:
		_rock(b, Transform3D(), tr + Vector3(-0.2 + i * 0.2, 0.26, 0), Vector3(0.12, 0.09, 0.1), JADE.lightened(0.1), 390 + i)
	var g := Transform3D(Basis(), Vector3(0.95, 0, 0.3))  # the shelter
	for x in [-0.4, 0.4]:
		for z in [-0.35, 0.35]:
			_fb(b, g, Vector3(0.07, 0.8, 0.07), Vector3(x, 0.4, z), EAST_RED)
	_fb(b, g, Vector3(0.9, 0.06, 0.8), Vector3(0, 0.03, 0), Color("a8a49a"))
	_east_roof(b, Vector3(0.85, 0.32, 0.75), g * Vector3(0, 0.8, 0), EAST_ROOF)
	_fb(b, g, Vector3(0.45, 0.25, 0.25), Vector3(-0.1, 0.12, -0.15), WOOD_DARK)
	b.cyl(0.06, 0.08, g * Vector3(-0.1, 0.25, -0.15), Color("d8d8c8"), 0.05, 6, S.PLAIN)  # a teapot
	for i in 3:
		_tool(b, g * Vector3(0.38, 0, -0.33 + i * 0.12), -0.2, Color("6a6a68"), Vector3(0.14, 0.04, 0.04))
	for i in 4:
		_heap_basket(b, Vector3(1.25 - (i % 2) * 0.3, 0, 1.0 + (i / 2) * 0.3), JADE.darkened(0.1 * i), 0.8)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(0.55, 0, 1.45), Vector3(-1.45, 0, 0.0)])
	b.spot = tr + Vector3(-0.1, 0, -0.35)  # washing the jade


## The marble quarry: the whole back is a cut face stepped down in benches, wedge slots along the next block to be
## split, a block on a sledge with rollers coming out, a lifting tripod, chips everywhere, a stone shelter.
static func _marblequarry(b: Builder, stone: Color) -> void:
	for step in 3:  # the benches, each lower and further forward
		var hh := 1.05 - step * 0.32
		var z := -1.25 + step * 0.32
		_fb(b, Transform3D(), Vector3(2.9 - step * 0.5, hh, 0.36), Vector3(-0.05 - step * 0.25, hh * 0.5, z), stone.darkened(0.16 + step * 0.05))  # cut faces greyed by weather
		_fb(b, Transform3D(), Vector3(2.9 - step * 0.5, 0.02, 0.3), Vector3(-0.05 - step * 0.25, hh + 0.005, z), Color("c8bca2").lightened(step * 0.05))
		for i in 6 - step:  # the joint lines of blocks taken out
			_fb(b, Transform3D(), Vector3(0.012, hh, 0.37), Vector3(-1.3 + i * 0.5 + step * 0.0, hh * 0.5, z), stone.darkened(0.22))
		_fb(b, Transform3D(), Vector3(2.9 - step * 0.5, 0.012, 0.37), Vector3(-0.05 - step * 0.25, hh - 0.12, z), stone.darkened(0.18))
	for i in 5:  # wedge slots along the bottom bench
		_fb(b, Transform3D(), Vector3(0.06, 0.06, 0.03), Vector3(-1.1 + i * 0.25, 0.32, -0.42), WOOD_DARK)
	_karst(b, Vector3(1.2, 0, -1.2), 0.45, 3, 401)
	var sl := Vector3(-0.55, 0, 0.45)  # a block on a sledge with rollers
	_fb(b, Transform3D(), Vector3(0.7, 0.06, 0.45), sl + Vector3(0, 0.12, 0), WOOD)
	for i in 3:
		b.add(_log_short(), Transform3D(Basis(Vector3.RIGHT, PI / 2), sl + Vector3(-0.3 + i * 0.3, 0.05, 0)), WOOD_DARK, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.6, 0.38, 0.4), sl + Vector3(0, 0.34, 0), stone)
	for i in 2:
		_limb(b, sl + Vector3(0.35, 0.2, -0.15 + i * 0.3), sl + Vector3(0.95, 0.05, -0.15 + i * 0.4), 0.008, 0.008, Color("b8a070"))
	var tp := Vector3(0.55, 0, 0.25)  # the tripod lifting a block
	for a in 3:
		_limb(b, tp + Vector3(cos(a * TAU / 3), 0, sin(a * TAU / 3)) * 0.38, tp + Vector3(0, 1.1, 0), 0.03, 0.02, WOOD)
	_fb(b, Transform3D(), Vector3(0.012, 0.45, 0.012), tp + Vector3(0, 0.85, 0), Color("b8a070"))
	_fb(b, Transform3D(), Vector3(0.3, 0.22, 0.26), tp + Vector3(0, 0.5, 0), stone.darkened(0.06))
	var g := Transform3D(Basis(), Vector3(1.05, 0, 1.05))  # a lean shelter of stone and boards
	_fb(b, g, Vector3(0.7, 0.55, 0.12), Vector3(0, 0.275, -0.25), Color("c8bca2"))
	_fb(b, g, Vector3(0.12, 0.55, 0.5), Vector3(0.3, 0.275, 0), Color("c8bca2"))
	b.slab(Vector3(0.85, 0.05, 0.7), Transform3D(Basis(Vector3.RIGHT, 0.2), g * Vector3(0, 0.62, 0.0)), Color("8a6a4a"), S.PLANKS)
	_tool(b, g * Vector3(-0.2, 0, -0.1), -0.2, Color("6a6a68"), Vector3(0.18, 0.04, 0.04))
	for i in 18:
		b.ball(0.035, Vector3((_r(i, 405) - 0.5) * 2.6, 0.01, -0.2 + _r(i, 406) * 1.5), stone, 0.5, 4, S.PLAIN)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(0.1, 0, 1.45), Vector3(1.45, 0, 0.3)])
	b.spot = Vector3(-0.6, 0, -0.2)  # driving the wedges


## The limestone quarry and lime kiln: a cut face in the rock on the left with blocks taken out, a round stone kiln
## on the right burning the stone to lime, fired through its arched mouth, smoke at the top; the burnt lime in white
## heaps and baskets at the front, a woodpile for the kiln.
static func _limequarry(b: Builder, stone: Color) -> void:
	for step in 2:
		var hh := 0.95 - step * 0.35
		_fb(b, Transform3D(), Vector3(1.5 - step * 0.35, hh, 0.45), Vector3(-0.72 - step * 0.17, hh * 0.5, -1.2 + step * 0.42), stone.darkened(step * 0.05))
		for i in 3:
			_fb(b, Transform3D(), Vector3(0.012, hh, 0.46), Vector3(-1.3 + i * 0.45, hh * 0.5, -1.2 + step * 0.42), stone.darkened(0.22))
	_karst(b, Vector3(-1.2, 0, -0.3), 0.32, 2, 411)
	for i in 4:
		_fb(b, Transform3D(Basis(Vector3.UP, i * 0.2), Vector3()), Vector3(0.32, 0.22, 0.24), Vector3(-1.1 + (i % 2) * 0.38, (i / 2) * 0.22, 0.25), stone.darkened((i % 3) * 0.03))
	var k := Vector3(0.75, 0, -0.65)  # the kiln: a stone drum, wider at the foot, an arched mouth, smoke
	b.cyl(0.62, 0.35, k, Color("b9ae98"), 0.56, 14, S.PLAIN)
	b.cyl(0.56, 0.75, k + Vector3(0, 0.35, 0), Color("c8bca2"), 0.48, 14, S.PLAIN)
	b.cyl(0.4, 0.02, k + Vector3(0, 1.1, 0), Color("3a3028"), -1.0, 12, S.PLAIN)
	for i in 3:
		b.ball(0.1 + i * 0.05, k + Vector3(0.05 * i, 1.2 + i * 0.22, -0.04 * i), Color(0.82, 0.81, 0.78).lightened(i * 0.04), 0.8, 6, S.PLAIN)
	for i in 6:  # stones of the drum
		_rock(b, Transform3D(), k + Vector3(cos(i * 1.05) * 0.6, 0.2 + (i % 3) * 0.25, sin(i * 1.05) * 0.58), Vector3(0.16, 0.1, 0.05), Color("a89f8c"), 415 + i)
	_arch_door(b, Transform3D(Basis(), k + Vector3(0, 0, 0.58)), Vector3(), 0.32, 0.36, Color("2a1a14"))
	_fb(b, Transform3D(), Vector3(0.22, 0.1, 0.05), k + Vector3(0, 0.08, 0.63), Color("e8742a"))
	_woodpile(b, Vector3(1.2, 0, 0.3), 3, 4)
	for i in 3:  # the burnt lime
		b.ball(0.22 - i * 0.03, Vector3(-0.1 + i * 0.4, 0, 1.0 + (i % 2) * 0.2), Color("f2f0e8"), 0.55, 8, S.PLAIN)
	for i in 2:
		_heap_basket(b, Vector3(0.95 + i * 0.3, 0, 1.15), Color("f2f0e8"), 0.9)
	_tool(b, Vector3(0.3, 0, 0.55), 0.3, Color("6a6a68"), Vector3(0.12, 0.03, 0.09))
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, -1.45), Vector3(0.35, 0, -1.45)])
	b.spot = k + Vector3(-0.15, 0, 0.95)  # firing the kiln


## An eastern hall over frame f (front +z): rendered walls on a stone footing, red posts and beam along the front,
## a curved tiled roof with upturned corners, a red door with a gold lintel, lattice windows, a paper lantern.
static func _east_hall(b: Builder, f: Transform3D, w: float, d: float, h: float, s: int, wall := EAST_WALL, roof := EAST_ROOF, door_x := -0.3) -> void:
	_fb(b, f, Vector3(w, h, d), Vector3(0, h * 0.5, 0), wall, S.PLASTER)
	_fb(b, f, Vector3(w + 0.06, 0.16, d + 0.06), Vector3(0, 0.08, 0), Color("8a8478"))
	for side in 4:
		var yaw := side * PI / 2
		_mud_face(b, f * Transform3D(Basis(Vector3.UP, yaw), Basis(Vector3.UP, yaw) * Vector3(0, 0, (d if side % 2 == 0 else w) * 0.5)), w if side % 2 == 0 else d, h, side + s * 4, wall)
	var n := maxi(2, int(w / 0.55))
	for i in n + 1:
		_fb(b, f, Vector3(0.07, h, 0.07), Vector3(-w * 0.5 + i * w / n, h * 0.5, d * 0.5 + 0.03), EAST_RED)
	_fb(b, f, Vector3(w + 0.1, 0.08, 0.08), Vector3(0, h - 0.04, d * 0.5 + 0.03), EAST_RED)
	_east_roof(b, Vector3(w, 0.42, d), f * Vector3(0, h, 0), roof, f.basis.get_euler().y)
	_fb(b, f, Vector3(0.34, 0.6, 0.04), Vector3(door_x, 0.3, d * 0.5 + 0.02), EAST_RED.darkened(0.2))
	_fb(b, f, Vector3(0.38, 0.06, 0.05), Vector3(door_x, 0.63, d * 0.5 + 0.03), Color("c9a03a"))
	_rock(b, f, Vector3(door_x, 0.03, d * 0.5 + 0.16), Vector3(0.45, 0.08, 0.22), Color("a8a49a"), 17 + s)
	for wx in [door_x + 0.5, door_x - 0.5]:
		if absf(wx) < w * 0.5 - 0.2:
			var win := Vector3(wx, 0.5, d * 0.5 + 0.02)
			_fb(b, f, Vector3(0.26, 0.26, 0.03), win, INTERIOR)
			for k in 3:
				_fb(b, f, Vector3(0.015, 0.26, 0.02), win + Vector3(-0.08 + k * 0.08, 0, 0.01), EAST_RED)
				_fb(b, f, Vector3(0.26, 0.015, 0.02), win + Vector3(0, -0.08 + k * 0.08, 0.01), EAST_RED)
	b.cyl(0.07, 0.16, f * Vector3(door_x + 0.28, h - 0.3, d * 0.5 + 0.14), Color("d9432e"), 0.05, 6, S.PLAIN)


## An open eastern pavilion over frame f: four red posts on a stone floor and a curved roof.
static func _pavilion(b: Builder, f: Transform3D, w: float, d: float, h: float, roof := EAST_ROOF) -> void:
	_fb(b, f, Vector3(w + 0.1, 0.07, d + 0.1), Vector3(0, 0.035, 0), Color("a8a49a"))
	for x in [-w * 0.5, w * 0.5]:
		for z in [-d * 0.5, d * 0.5]:
			_fb(b, f, Vector3(0.07, h, 0.07), Vector3(x, h * 0.5, z), EAST_RED)
	for z in [-d * 0.5, d * 0.5]:
		_fb(b, f, Vector3(w + 0.1, 0.07, 0.07), Vector3(0, h - 0.03, z), EAST_RED)
	_east_roof(b, Vector3(w, 0.34, d), f * Vector3(0, h, 0), roof, f.basis.get_euler().y)


## A stand of bamboo: green canes with joints, leaves at the top.
static func _bamboo(b: Builder, p: Vector3, n: int, h: float, s: int) -> void:
	for i in n:
		var q := p + Vector3((_r(i, s) - 0.5) * 0.4, 0, (_r(i, s + 1) - 0.5) * 0.3)
		var hh := h * (0.75 + _r(i, s + 2) * 0.35)
		b.cyl(0.03, hh, q, Color("8ab84e").darkened(_r(i, s + 3) * 0.2), 0.025, 5, S.PLAIN)
		for k in 3:
			b.cyl(0.034, 0.02, q + Vector3(0, hh * (0.3 + k * 0.25), 0), Color("6a8a3a"), -1.0, 5, S.PLAIN)
		b.card(q + Vector3(0, hh, 0), Vector2(0.4, 0.34), Color("7aa84a"), C.LEAF, Vector3(0, 1, 0.3))
	b.card(p + Vector3(0, h * 0.7, 0.05), Vector2(0.5, 0.4), Color("6a9a42"), C.LEAF, Vector3(0, 0.6, 1))


## The paddy farm: a thatched house on stilts at the back, a ladder up; a flooded seedling bed on the left, rice
## sheaves hanging to dry on a bamboo rack, a threshing tub and a winnowing basket, a water buffalo resting.
static func _paddyfarm(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.55, 0, -1.0))
	for x in [-0.75, 0.0, 0.75]:
		for z in [-0.4, 0.4]:
			_fb(b, f, Vector3(0.07, 0.42, 0.07), Vector3(x, 0.21, z), WOOD_DARK)
	_fb(b, f, Vector3(1.7, 0.06, 1.0), Vector3(0, 0.45, 0), Color("9a7650"))
	_fb(b, f, Vector3(1.55, 0.6, 0.8), Vector3(0, 0.78, -0.05), Color("b89a6a"), S.PLANKS)  # woven walls
	_fb(b, f, Vector3(0.3, 0.45, 0.02), Vector3(-0.35, 0.72, 0.36), INTERIOR)
	_old_roof(b, f * Transform3D(Basis(), Vector3(0, 0.48, -0.05)), 1.55, 0.8, 0.6, 0.48, true)
	for x in [-0.42, -0.28]:
		b.slab(Vector3(0.03, 0.6, 0.03), Transform3D(Basis(Vector3.RIGHT, 0.45), f * Vector3(x, 0.22, 0.62)), WOOD, S.PLAIN)
	var bed := Vector3(-0.75, 0, -0.35)  # the seedling bed
	_fb(b, Transform3D(), Vector3(1.1, 0.06, 1.3), bed + Vector3(0, 0.03, 0), Color("8a7458"))
	_fb(b, Transform3D(), Vector3(1.0, 0.02, 1.2), bed + Vector3(0, 0.06, 0), Color("6a9aa4"))
	for i in 20:
		b.card(bed + Vector3(-0.4 + (i % 5) * 0.2, 0.12, -0.45 + (i / 5) * 0.3), Vector2(0.16, 0.18), Color("9cc46a"), C.STALKS, Vector3.UP)
	for x in [0.1, 1.3]:  # the drying rack and its sheaves
		_fb(b, Transform3D(), Vector3(0.05, 0.85, 0.05), Vector3(x, 0.42, 0.35), Color("a8b060"))
	for y in [0.45, 0.78]:
		_fb(b, Transform3D(), Vector3(1.3, 0.04, 0.04), Vector3(0.7, y, 0.35), Color("a8b060"))
		for i in 6:
			_fb(b, Transform3D(), Vector3(0.12, 0.28, 0.08), Vector3(0.25 + i * 0.18, y - 0.15, 0.35), Color("d9bd62").darkened((i % 2) * 0.08))
	_fb(b, Transform3D(), Vector3(0.5, 0.3, 0.5), Vector3(-0.6, 0.15, 0.85), WOOD)  # the threshing tub
	_fb(b, Transform3D(), Vector3(0.42, 0.02, 0.42), Vector3(-0.6, 0.29, 0.85), Color("d9bd62"))
	b.cyl(0.25, 0.05, Vector3(-0.0, 0, 1.15), Color("c9a86a"), 0.28, 10, S.PLAIN)  # winnowing basket
	b.ball(0.12, Vector3(0.0, 0.04, 1.15), Color("e8dcb0"), 0.4, 7, S.PLAIN)
	var bf := Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3(1.6, 1.4, 1.6)), Vector3(0.95, 0, 1.15))  # the buffalo
	b.ball(0.2, bf * Vector3(0, 0.18, 0), Color("4a4a4e"), 0.7, 8, S.PLAIN)
	b.ball(0.08, bf * Vector3(0.22, 0.2, 0), Color("3a3a3e"), 1.0, 6, S.PLAIN)
	for sz in [-1, 1]:
		b.slab(Vector3(0.14, 0.025, 0.025), Transform3D(Basis(Vector3.UP, sz * 0.5), bf * Vector3(0.24, 0.28, sz * 0.08)), Color("d8ccb8"), S.PLAIN)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 0.3), Vector3(-0.2, 0, -1.4)])
	b.spot = Vector3(-0.6, 0, 0.5)  # threshing


## The bamboo cutter: a stand of bamboo on the back left, cut canes stacked on trestles and in bundles, a bench
## where they are split and trimmed, a hut walled with split bamboo on the back right, a carrying pole.
static func _bamboocamp(b: Builder) -> void:
	for i in 3:
		_bamboo(b, Vector3(-1.05 + i * 0.3, 0, -1.1 + (i % 2) * 0.3), 5, 1.6, 421 + i * 7)
	var f := Transform3D(Basis(), Vector3(0.85, 0, -1.0))
	_fb(b, f, Vector3(1.2, 0.75, 0.85), Vector3(0, 0.375, 0), Color("b8b070"), S.PLANKS)
	for i in 12:
		_fb(b, f, Vector3(0.02, 0.75, 0.01), Vector3(-0.55 + i * 0.1, 0.375, 0.43), Color("8a8a40"))
	_fb(b, f, Vector3(0.3, 0.55, 0.02), Vector3(-0.2, 0.275, 0.44), INTERIOR)
	_old_roof(b, f, 1.2, 0.85, 0.75, 0.42, true)
	for x in [-0.4, 0.5]:  # cut canes on trestles
		for z in [-0.15, 0.15]:
			b.slab(Vector3(0.04, 0.45, 0.04), Transform3D(Basis(Vector3.BACK, 0.3 if z < 0 else -0.3), Vector3(x, 0.2, 0.15 + z * 0.2)), WOOD_DARK, S.PLAIN)
	for i in 8:
		b.slab(Vector3(1.4, 0.05, 0.05), Transform3D(Basis(Vector3.BACK, PI / 2) * Basis(Vector3.BACK, PI / 2), Vector3(0.05, 0.4 + (i / 4) * 0.05, 0.05 + (i % 4) * 0.06)), Color("b8c060").darkened(_r(i, 430) * 0.15), S.PLAIN)
	for i in 3:  # bundles tied with cord
		var p := Vector3(-1.15 + i * 0.3, 0, 0.55)
		b.cyl(0.11, 1.0, p + Vector3(0, 0.0, 0), Color("a8b060").darkened(i * 0.05), -1.0, 7, S.PLAIN)
		b.cyl(0.115, 0.04, p + Vector3(0, 0.35, 0), Color("8a6a40"), -1.0, 7, S.PLAIN)
	var bench := Vector3(0.75, 0, 0.85)  # the splitting bench, strips and a blade
	_fb(b, Transform3D(), Vector3(0.7, 0.05, 0.3), bench + Vector3(0, 0.3, 0), WOOD)
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.05, 0.3, 0.26), bench + Vector3(x, 0.15, 0), WOOD_DARK)
	for i in 5:
		_fb(b, Transform3D(), Vector3(0.6, 0.012, 0.025), bench + Vector3(0, 0.335, -0.1 + i * 0.05), Color("d8d090"))
	_fb(b, Transform3D(), Vector3(0.14, 0.02, 0.04), bench + Vector3(0.2, 0.35, 0.1), Color("6a6a68"))
	b.slab(Vector3(1.0, 0.03, 0.03), Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.3, 0.04, 1.25)), Color("c9b48a"), S.PLAIN)
	for i in 2:
		_heap_basket(b, Vector3(-0.75 + i * 0.9, 0, 1.25 - i * 0.27), Color("d8d090"), 0.8)
	_tufts(b, [Vector3(1.45, 0, 0.3), Vector3(-1.45, 0, 1.45), Vector3(0.2, 0, -0.6)])
	b.spot = bench + Vector3(0, 0, -0.35)  # splitting cane


## The incense herb garden: raised beds of herbs in different colours across the front, bunches drying upside down
## under the eaves of an open drying shed at the back, a small hall, baskets of cut herbs, a water jar.
static func _herbgarden(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.85, 0, -1.05)), 1.25, 0.8, 0.78, 441)
	var g := Transform3D(Basis(), Vector3(0.75, 0, -1.05))
	_pavilion(b, g, 1.2, 0.75, 0.85, Color("5a6a4a"))
	_fb(b, g, Vector3(1.2, 0.03, 0.03), Vector3(0, 0.75, 0.3), WOOD_DARK)
	for i in 8:  # bunches hanging upside down
		var c: Color = [Color("8a9a4a"), Color("c0503a"), Color("b0a050"), Color("7a8a6a")][i % 4]
		_fb(b, g, Vector3(0.08, 0.2, 0.06), Vector3(-0.5 + i * 0.14, 0.62, 0.3), c)
	for i in 3:
		_fb(b, g, Vector3(0.9, 0.03, 0.4), Vector3(0, 0.2 + i * 0.2, -0.15), Color("c9a86a"))
	var colors := [Color("9ab84e"), Color("c0503a"), Color("b8a8d0"), Color("d9bd62")]
	for row in 2:  # the raised beds, edged with stones
		for i in 2:
			var p := Vector3(-0.75 + i * 1.1, 0, 0.1 + row * 0.75)
			_fb(b, Transform3D(), Vector3(0.95, 0.12, 0.55), p + Vector3(0, 0.06, 0), Color("6a4a32"), S.SOIL)
			for k in 8:
				_rock(b, Transform3D(), p + Vector3(-0.45 + (k % 4) * 0.3, 0.06, -0.28 + (k / 4) * 0.56), Vector3(0.12, 0.07, 0.08), _rock_tone(k), 445 + k + i * 9)
			for k in 6:
				b.card(p + Vector3(-0.32 + (k % 3) * 0.32, 0.25, -0.12 + (k / 3) * 0.24), Vector2(0.28, 0.26), colors[(row * 2 + i) % 4].darkened((k % 2) * 0.1), C.BUSH, Vector3(0, 1, 0.3))
	for i in 2:
		_heap_basket(b, Vector3(1.25, 0, 0.1 + i * 0.35), colors[i + 1], 0.8)
	b.cyl(0.12, 0.3, Vector3(-1.35, 0, -0.35), Color("6a5a4a"), 0.09, 8, S.PLAIN)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 1.45), Vector3(0.0, 0, -0.45)])
	b.spot = Vector3(-0.2, 0, 0.45)  # weeding between the beds


## The lacquer grove: lacquer trees on the left scored with slanting cuts, little cups catching the sap; a worker
## at the trees; the sap strained through cloth on a frame and stored in sealed jars in a hall at the back right.
static func _lacquergrove(b: Builder) -> void:
	for i in 3:
		var p := Vector3(-1.05 + (i % 2) * 0.55, 0, -1.0 + i * 0.75)
		_tree(b, p, 0.9, Color("4e6e3a"), C.LEAF, 7)
		for k in 3:  # the cuts and the cups
			_fb(b, Transform3D(Basis(Vector3.BACK, 0.5), Vector3()), Vector3(0.08, 0.015, 0.02), p + Vector3(0, 0.25 + k * 0.17, 0.05), Color("2a1a14"))
		b.cyl(0.035, 0.05, p + Vector3(0.0, 0.2, 0.07), Color("8a6a40"), -1.0, 6, S.PLAIN)
	_east_hall(b, Transform3D(Basis(), Vector3(0.65, 0, -1.0)), 1.55, 0.9, 0.82, 451, Color("d8c4a0"))
	var fr := Vector3(0.45, 0, 0.3)  # the straining frame
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.04, 0.5, 0.04), fr + Vector3(x, 0.25, 0), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.6, 0.02, 0.35), fr + Vector3(0, 0.45, 0), Color("e8dcc0"))
	_fb(b, Transform3D(), Vector3(0.3, 0.01, 0.2), fr + Vector3(0, 0.465, 0), Color("4a2418"))
	_tub(b, fr + Vector3(0, 0, 0.0), 0.15, Color("3a1a10"))
	for i in 5:  # sealed jars
		var p := Vector3(0.95 + (i % 3) * 0.22, 0, 0.85 + (i / 3) * 0.3)
		b.cyl(0.09, 0.22, p, Color("5a4030"), 0.06, 8, S.PLAIN)
		b.cyl(0.07, 0.03, p + Vector3(0, 0.22, 0), Color("c0503a"), -1.0, 6, S.PLAIN)
	_basket(b, Vector3(-0.2, 0, 1.15))
	_fb(b, Transform3D(), Vector3(0.12, 0.012, 0.03), Vector3(-0.1, 0.0, 0.8), Color("6a6a68"))
	_tufts(b, [Vector3(1.45, 0, 0.1), Vector3(-1.45, 0, 1.45), Vector3(0.4, 0, 1.45)])
	b.spot = Vector3(-0.65, 0, -0.1)  # tapping the trees


## The mulberry farm: rows of pollarded mulberry trees (stout knobbed trunks, a crown of leaves) with a ladder in
## one, baskets of leaves on a carrying pole, a hall at the back where the leaves are sorted on a long table.
static func _mulberryfarm(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.6, 0, -1.05)), 1.75, 0.8, 0.8, 461, EAST_WALL, Color("5a6a4a"), 0.2)
	for i in 4:
		var p := Vector3(-1.0 + (i % 2) * 0.75 + (i / 2) * 0.25, 0, 0.1 + (i / 2) * 0.75)
		_limb(b, p, p + Vector3(0, 0.45, 0), 0.08, 0.07, Color("6a5444"))
		b.ball(0.1, p + Vector3(0, 0.47, 0), Color("6a5444"), 0.7, 6, S.PLAIN)
		for k in 4:
			var a := k * TAU / 4 + i
			_limb(b, p + Vector3(0, 0.47, 0), p + Vector3(cos(a) * 0.18, 0.78, sin(a) * 0.18), 0.025, 0.015, Color("7a6454"))
			b.card(p + Vector3(cos(a) * 0.2, 0.82, sin(a) * 0.2), Vector2(0.36, 0.3), Color("5a8a3a").lightened(_r(k + i * 4, 462) * 0.1), C.LEAF, Vector3(cos(a), 1, sin(a)))
	for x in [-0.08, 0.08]:  # a ladder in a tree
		b.slab(Vector3(0.03, 0.8, 0.03), Transform3D(Basis(Vector3.BACK, -0.35), Vector3(-0.1 + x, 0.36, 0.95)), Color("a8b060"), S.PLAIN)
	var t := Vector3(1.0, 0, -0.8)  # the sorting table
	_fb(b, Transform3D(), Vector3(0.6, 0.04, 0.9), t + Vector3(0, 0.34, 0), WOOD)
	for z in [-0.4, 0.4]:
		_fb(b, Transform3D(), Vector3(0.55, 0.34, 0.05), t + Vector3(0, 0.17, z), WOOD_DARK)
	for i in 6:
		b.card(t + Vector3(-0.15 + (i % 2) * 0.3, 0.4, -0.3 + (i / 2) * 0.3), Vector2(0.22, 0.18), Color("6a9a42"), C.LEAF, Vector3.UP)
	for i in 2:
		_heap_basket(b, Vector3(0.75 + i * 0.6, 0, 0.6), Color("5a8a3a"))
	b.slab(Vector3(0.75, 0.025, 0.025), Transform3D(Basis(Vector3.BACK, 0.05), Vector3(1.05, 0.25, 0.6)), Color("c9b48a"), S.PLAIN)
	for i in 3:
		_heap_basket(b, Vector3(0.85 + i * 0.25, 0, 1.25), Color("6a9a42"), 0.8)
	_tufts(b, [Vector3(1.45, 0, 0.1), Vector3(-1.45, 0, 1.45), Vector3(-0.3, 0, -0.45)])
	b.spot = t + Vector3(-0.4, 0, 0.1)  # sorting leaves


## The salt works: a grid of shallow pans with earth banks fills the front, the brine whiter pan by pan; a channel
## brings sea water from the side; salt raked into white heaps, a boiling shed at the back with an iron pan over a
## fire and a chimney, sacks of salt.
static func _saltworks(b: Builder) -> void:
	for i in 6:
		var p := Vector3(-0.95 + (i % 3) * 0.72, 0, 0.15 + (i / 3) * 0.7)
		_fb(b, Transform3D(), Vector3(0.68, 0.07, 0.66), p + Vector3(0, 0.035, 0), Color("9a8468"))
		_fb(b, Transform3D(), Vector3(0.58, 0.02, 0.56), p + Vector3(0, 0.07, 0), [Color("5a8aa4"), Color("7aa0b4"), Color("9ab8c4"), Color("c4d4d8"), Color("e0e6e4"), Color("f4f2ec")][i])
	_fb(b, Transform3D(), Vector3(0.12, 0.03, 1.45), Vector3(1.38, 0.02, 0.5), Color("5a8aa4"))  # the channel
	for i in 3:
		b.ball(0.16, Vector3(-0.95 + i * 0.72, 0.05, -0.35), Color("f4f2ec"), 0.75, 7, S.PLAIN)
	var f := Transform3D(Basis(), Vector3(0.0, 0, -1.1))
	_fb(b, f, Vector3(1.9, 0.55, 0.12), Vector3(0, 0.275, -0.3), Color("cbb894"), S.PLASTER)
	for x in [-0.9, 0.0, 0.9]:
		_fb(b, f, Vector3(0.08, 0.85, 0.08), Vector3(x, 0.425, 0.3), EAST_RED)
	b.slab(Vector3(2.1, 0.06, 0.9), Transform3D(Basis(Vector3.RIGHT, 0.3), f * Vector3(0, 0.78, 0)), Color("c9a86a"), S.THATCH)
	_fb(b, f, Vector3(0.7, 0.25, 0.5), Vector3(-0.35, 0.125, 0), Color("8a8478"))  # the hearth and its pan
	_fb(b, f, Vector3(0.65, 0.06, 0.45), Vector3(-0.35, 0.28, 0), Color("4a4a48"))
	_fb(b, f, Vector3(0.55, 0.02, 0.35), Vector3(-0.35, 0.31, 0), Color("e8e6dc"))
	_fb(b, f, Vector3(0.2, 0.1, 0.04), Vector3(-0.35, 0.08, 0.26), Color("e8742a"))
	_fb(b, f, Vector3(0.2, 1.2, 0.2), Vector3(-0.85, 0.6, -0.2), Color("8a8478"))
	b.ball(0.1, f * Vector3(-0.82, 1.32, -0.2), Color(0.8, 0.79, 0.76), 0.8, 6, S.PLAIN)
	for i in 4:
		_sack(b, f * Vector3(0.35 + (i % 2) * 0.28, 0, -0.05 + (i / 2) * 0.25), Color("e8e2d4"))
	b.slab(Vector3(0.03, 0.75, 0.03), Transform3D(Basis(Vector3.FORWARD, 0.5), Vector3(0.05, 0.32, 0.5)), WOOD, S.PLAIN)  # a salt rake
	_fb(b, Transform3D(), Vector3(0.22, 0.05, 0.04), Vector3(-0.12, 0.0, 0.5), WOOD_DARK)
	_tufts(b, [Vector3(1.45, 0, -0.5), Vector3(-1.45, 0, -0.6), Vector3(1.45, 0, 1.45)])
	b.spot = Vector3(0.25, 0, 0.5)  # raking salt


## The porcelain works: a long dragon kiln climbs from the front left to the back right, stoke holes along its
## side and a chimney at its top; a hall at the back left with the potter's wheel by the door, pale ware drying on
## boards, stacks of clay saggars, blue-and-white pieces cooling, firewood.
static func _porcelainworks(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.85, 0, -1.05)), 1.25, 0.8, 0.8, 471)
	var a := Vector3(-0.95, 0, 0.95)
	var c := Vector3(0.95, 0, -0.6)
	var n := 6
	for i in n:  # the kiln: barrel-vaulted chambers, each a little higher up the slope
		var p := a.lerp(c, (i + 0.5) / n)
		var y := i * 0.07
		var yaw := atan2(-(c - a).z, (c - a).x)
		b.slab(Vector3(0.48, 0.22 + y, 0.5), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, (0.22 + y) * 0.5, 0)), Color("9a6a4a"), S.PLAIN)
		b.add(_log(), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2).scaled(Vector3(2.2, 0.42, 2.2)), p + Vector3(0, 0.22 + y, 0)), Color("8a5a3c").darkened((i % 2) * 0.06), S.PLAIN)
		_fb(b, Transform3D(Basis(Vector3.UP, yaw), Vector3()), Vector3(0.12, 0.12, 0.04), p + Vector3(0, 0.1, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.26), Color("e8742a") if i % 2 == 0 else Color("2a1a14"))
	_fb(b, Transform3D(), Vector3(0.26, 1.1, 0.26), c + Vector3(0.2, 0.55, -0.15), Color("8a6a4a"))
	for i in 2:
		b.ball(0.1 + i * 0.05, c + Vector3(0.22 + i * 0.05, 1.22 + i * 0.22, -0.15), Color(0.8, 0.79, 0.76), 0.8, 6, S.PLAIN)
	var w := Vector3(-0.35, 0, -0.45)  # the wheel by the hall door
	b.cyl(0.16, 0.22, w, WOOD_DARK, 0.14, 10, S.PLAIN)
	b.cyl(0.07, 0.08, w + Vector3(0, 0.22, 0), Color("e8eef4"), 0.05, 7, S.PLAIN)
	for r in 2:  # boards of drying ware
		_fb(b, Transform3D(), Vector3(0.9, 0.03, 0.25), Vector3(0.6, 0.3 + r * 0.25, 0.65), WOOD)
		for i in 5:
			b.cyl(0.05, 0.1, Vector3(0.25 + i * 0.17, 0.32 + r * 0.25, 0.65), Color("efece4") if r == 0 else Color("e8eef4"), 0.04, 7, S.PLAIN)
			if r == 1:
				b.cyl(0.052, 0.025, Vector3(0.25 + i * 0.17, 0.36 + r * 0.25, 0.65), Color("3a5a9a"), -1.0, 7, S.PLAIN)
	for x in [0.17, 1.03]:
		_fb(b, Transform3D(), Vector3(0.04, 0.55, 0.22), Vector3(x, 0.275, 0.65), WOOD_DARK)
	for i in 6:  # the saggars
		b.cyl(0.12, 0.12, Vector3(-1.3 + (i % 2) * 0.26, (i / 2) * 0.12, -0.15), Color("a88a6a"), -1.0, 8, S.PLAIN)
	_woodpile(b, Vector3(0.3, 0, 1.3), 3, 5)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 0.3)])
	b.spot = w + Vector3(0.1, 0, 0.3)  # at the wheel


## The incense maker: a foot-worked pounding lever beats bark and herbs to powder in a stone mortar; the paste is
## rolled onto sticks at a low table, and the sticks dry fanned out in round racks in the yard, their red tips up;
## coils of incense hang under the eaves of the hall.
static func _incenseworks(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.2, 0, -1.05))
	_east_hall(b, f, 2.2, 0.8, 0.82, 481, EAST_WALL, EAST_ROOF, -0.6)
	for i in 4:  # hanging coils
		b.cyl(0.09, 0.03, f * Vector3(0.1 + i * 0.25, 0.55, 0.55), Color("8a5a3a"), 0.04, 10, S.PLAIN)
		_fb(b, f, Vector3(0.01, 0.2, 0.01), Vector3(0.1 + i * 0.25, 0.68, 0.55), Color("b8a070"))
	var m := Vector3(-0.85, 0, 0.0)  # the pounding lever and mortar
	b.cyl(0.18, 0.25, m, Color("8a8478"), 0.15, 10, S.PLAIN)
	b.cyl(0.11, 0.01, m + Vector3(0, 0.25, 0), Color("8a5a3a"), -1.0, 8, S.PLAIN)
	b.slab(Vector3(1.1, 0.07, 0.08), Transform3D(Basis(Vector3.BACK, -0.2), m + Vector3(0.45, 0.45, 0)), WOOD, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.08, 0.25, 0.08), m + Vector3(0, 0.3, 0), WOOD_DARK)
	for z in [-0.1, 0.1]:
		_fb(b, Transform3D(), Vector3(0.05, 0.42, 0.05), m + Vector3(0.55, 0.21, z), WOOD_DARK)
	var t := Vector3(-0.85, 0, 0.85)  # the rolling table
	_fb(b, Transform3D(), Vector3(0.7, 0.04, 0.4), t + Vector3(0, 0.24, 0), WOOD)
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.05, 0.24, 0.35), t + Vector3(x, 0.12, 0), WOOD_DARK)
	for i in 10:
		_fb(b, Transform3D(), Vector3(0.012, 0.012, 0.3), t + Vector3(-0.25 + i * 0.05, 0.27, 0), Color("a8322a"))
	for k in 3:  # the drying racks: sticks fanned out round a hub
		var p := Vector3(0.05 + (k % 2) * 0.75, 0, 0.25 + (k / 2) * 0.75 + (k % 2) * 0.2)
		b.cyl(0.25, 0.04, p, Color("c9a86a"), -1.0, 12, S.PLAIN)
		for i in 16:
			var a := i * TAU / 16
			b.slab(Vector3(0.012, 0.4, 0.012), Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), 0.55), p + Vector3(cos(a) * 0.12, 0.2, sin(a) * 0.12)), Color("8a5a3a"), S.PLAIN)
			b.ball(0.015, p + Vector3(cos(a) * 0.24, 0.37, sin(a) * 0.24), Color("c0302a"), 1.0, 4, S.PLAIN)
	for i in 2:
		_sack(b, Vector3(1.25, 0, 0.0 + i * 0.3), Color("b06a3a"))
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, -0.45), Vector3(-0.2, 0, 1.45)])
	b.spot = m + Vector3(0.75, 0.0, 0.0)  # on the lever


## The lacquer works: a turner's lathe under a pavilion where the wooden cores are shaped, a low table where coat
## after coat is brushed on, racks of red and black ware drying in the yard, a closed damp room (the lacquer hardens
## in moist air) with its door shut, pots of lacquer.
static func _lacquerworks(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.65, 0, -1.05)), 1.65, 0.8, 0.85, 491, Color("c8a880"), EAST_ROOF, -0.2)
	var g := Transform3D(Basis(), Vector3(0.95, 0, -0.85))
	_pavilion(b, g, 0.85, 0.9, 0.85)
	_fb(b, g, Vector3(0.6, 0.06, 0.12), Vector3(0, 0.32, 0.0), WOOD_DARK)  # the lathe
	for x in [-0.25, 0.25]:
		_fb(b, g, Vector3(0.06, 0.32, 0.12), Vector3(x, 0.16, 0), WOOD_DARK)
	b.cyl(0.08, 0.14, g * Vector3(0, 0.38, 0), Color("c8a070"), 0.1, 8, S.PLAIN)
	for i in 6:
		_fb(b, g, Vector3(0.04, 0.02, 0.04), Vector3((_r(i, 492) - 0.5) * 0.6, 0.08, (_r(i, 493) - 0.2) * 0.5), Color("d8b888"))
	var t := Vector3(-0.6, 0, 0.1)  # the brushing table
	_fb(b, Transform3D(), Vector3(0.7, 0.04, 0.4), t + Vector3(0, 0.24, 0), WOOD_DARK)
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.05, 0.24, 0.35), t + Vector3(x, 0.12, 0), WOOD_DARK)
	for i in 3:
		b.cyl(0.08, 0.06, t + Vector3(-0.2 + i * 0.2, 0.26, 0), Color("8a1e16") if i != 1 else Color("1e1a1a"), 0.1, 8, S.PLAIN)
	for i in 2:
		b.cyl(0.07, 0.12, t + Vector3(0.45, 0, -0.1 + i * 0.2), Color("4a3a30"), 0.06, 8, S.PLAIN)
		b.cyl(0.06, 0.01, t + Vector3(0.45, 0.12, -0.1 + i * 0.2), Color("7a1a14") if i == 0 else Color("1e1a1a"), -1.0, 8, S.PLAIN)
	for r in 3:  # the drying racks
		var y := 0.25 + r * 0.25
		_fb(b, Transform3D(), Vector3(1.6, 0.03, 0.3), Vector3(0.45, y, 0.95), WOOD)
		for i in 7:
			var c := Color("8a1e16") if (i + r) % 2 else Color("1e1a1a")
			if i % 3 == 0:
				_fb(b, Transform3D(), Vector3(0.14, 0.08, 0.14), Vector3(-0.2 + i * 0.21, y + 0.015, 0.95), c)
			else:
				b.cyl(0.07, 0.06, Vector3(-0.2 + i * 0.21, y + 0.015, 0.95), c, 0.09, 8, S.PLAIN)
	for x in [-0.33, 1.23]:
		_fb(b, Transform3D(), Vector3(0.05, 0.85, 0.3), Vector3(x, 0.425, 0.95), WOOD_DARK)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 1.45), Vector3(-1.45, 0, 0.5)])
	b.spot = t + Vector3(0, 0, 0.35)  # brushing


## The silkworm house: a tall hall with its front open, the worms feeding on tiers of round bamboo trays stacked to
## the roof; leaves are chopped on a block outside, baskets of white cocoons, a stove keeps the house warm.
static func _silkworms(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.3, 0, -0.95))
	_fb(b, f, Vector3(2.2, 1.2, 0.12), Vector3(0, 0.6, -0.5), EAST_WALL, S.PLASTER)
	_mud_face(b, f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.56)), 2.2, 1.2, 501)
	for sx in [-1, 1]:
		_fb(b, f, Vector3(0.12, 1.2, 1.0), Vector3(sx * 1.05, 0.6, 0), EAST_WALL, S.PLASTER)
	for x in [-1.05, -0.35, 0.35, 1.05]:
		_fb(b, f, Vector3(0.08, 1.2, 0.08), Vector3(x, 0.6, 0.5), EAST_RED)
	_fb(b, f, Vector3(2.3, 0.08, 0.08), Vector3(0, 1.17, 0.5), EAST_RED)
	_east_roof(b, Vector3(2.2, 0.42, 1.0), f * Vector3(0, 1.2, 0), EAST_ROOF)
	for col in 3:  # the trays, five high in three racks
		var x := -0.7 + col * 0.7
		for z in [-0.35, 0.3]:
			_fb(b, f, Vector3(0.04, 1.1, 0.04), Vector3(x + 0.28, 0.55, z), Color("a8b060"))
			_fb(b, f, Vector3(0.04, 1.1, 0.04), Vector3(x - 0.28, 0.55, z), Color("a8b060"))
		for k in 5:
			b.cyl(0.27, 0.04, f * Vector3(x, 0.12 + k * 0.21, 0), Color("c9a86a"), -1.0, 12, S.PLAIN)
			b.cyl(0.22, 0.015, f * Vector3(x, 0.16 + k * 0.21, 0), Color("7da656"), -1.0, 10, S.PLAIN)
	var c := Vector3(0.55, 0, 0.55)  # the leaf block
	b.cyl(0.18, 0.35, c, WOOD_DARK, 0.17, 10, S.PLAIN)
	b.card(c + Vector3(0, 0.4, 0), Vector2(0.26, 0.2), Color("6a9a42"), C.LEAF, Vector3.UP)
	_fb(b, Transform3D(Basis(Vector3.UP, 0.4), Vector3()), Vector3(0.2, 0.02, 0.06), c + Vector3(0.05, 0.37, 0.05), Color("6a6a68"))
	for i in 3:
		_heap_basket(b, Vector3(-0.8 + i * 0.35, 0, 0.6 + (i % 2) * 0.2), Color("f6f2e6"), 0.9)
	for i in 2:
		_heap_basket(b, Vector3(1.1, 0, 0.95 + i * 0.35), Color("5a8a3a"))
	var s := Vector3(1.2, 0, -0.1)  # the stove
	_fb(b, Transform3D(), Vector3(0.4, 0.35, 0.4), s + Vector3(0, 0.175, 0), Color("8a8478"))
	_fb(b, Transform3D(), Vector3(0.14, 0.1, 0.03), s + Vector3(0, 0.12, 0.21), Color("e8742a"))
	_fb(b, Transform3D(), Vector3(0.12, 0.6, 0.12), s + Vector3(0.1, 0.65, -0.1), Color("6e665a"))
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(0.0, 0, 1.45), Vector3(1.45, 0, 0.45)])
	b.spot = c + Vector3(-0.3, 0, 0.1)  # chopping leaves


## The silk weaver: cocoons are softened in a basin of hot water and their thread wound onto a big reeling wheel;
## the silk is woven on a tall drawloom under a pavilion, a helper sitting up on its frame; skeins in bright colours
## hang to dry on a line of poles; a small hall at the back right.
static func _silkweaver(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(0.85, 0, -1.05)), 1.2, 0.8, 0.8, 511)
	var g := Transform3D(Basis(), Vector3(-0.65, 0, -0.75))
	_pavilion(b, g, 1.3, 1.1, 1.25)
	for x in [-0.4, 0.4]:  # the drawloom: a tall frame, the warp, the cloth, a seat up top
		for z in [-0.35, 0.35]:
			_fb(b, g, Vector3(0.05, 1.1, 0.05), Vector3(x, 0.55, z), WOOD_DARK)
	_fb(b, g, Vector3(0.85, 0.05, 0.8), Vector3(0, 1.08, 0), WOOD)
	for i in 14:
		_fb(b, g, Vector3(0.008, 0.6, 0.008), Vector3(-0.32 + i * 0.05, 0.75, -0.05), Color("f2e8c8"))
	_fb(b, g, Vector3(0.7, 0.012, 0.5), Vector3(0, 0.45, 0.05), Color("d9c06a"))
	for k in 3:
		_fb(b, g, Vector3(0.7, 0.014, 0.04), Vector3(0, 0.46, -0.1 + k * 0.12), Color("c0503a"))
	_fb(b, g, Vector3(0.75, 0.06, 0.08), Vector3(0, 0.38, 0.3), WOOD)
	var bs := Vector3(0.25, 0, 0.35)  # the basin and the reeling wheel
	_fb(b, Transform3D(), Vector3(0.45, 0.3, 0.45), bs + Vector3(0, 0.15, 0), Color("8a8478"))
	b.cyl(0.17, 0.01, bs + Vector3(0, 0.3, 0), Color("8aa4b0"), -1.0, 10, S.PLAIN)
	for i in 5:
		b.ball(0.03, bs + Vector3(-0.08 + i * 0.04, 0.31, (_r(i, 512) - 0.5) * 0.15), Color("f6f2e6"), 1.3, 4, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.14, 0.08, 0.03), bs + Vector3(0, 0.06, 0.23), Color("e8742a"))
	var wh := bs + Vector3(0.6, 0.5, 0)
	for z in [-0.18, 0.18]:
		_fb(b, Transform3D(), Vector3(0.05, 0.55, 0.05), wh + Vector3(0, -0.225, z), WOOD_DARK)
	for i in 6:
		var a := i * TAU / 6
		b.slab(Vector3(0.02, 0.5, 0.3), Transform3D(Basis(Vector3.BACK, a), wh + Vector3(cos(a + PI / 2) * 0.25, sin(a + PI / 2) * 0.25, 0)), Color("e8dcb0") if i % 2 else WOOD, S.PLAIN)
	for x in [-1.35, -0.35]:  # skeins drying on a line
		_fb(b, Transform3D(), Vector3(0.05, 0.8, 0.05), Vector3(x, 0.4, 1.2), Color("a8b060"))
	_fb(b, Transform3D(), Vector3(1.05, 0.03, 0.03), Vector3(-0.85, 0.78, 1.2), Color("a8b060"))
	for i in 6:
		_fb(b, Transform3D(), Vector3(0.08, 0.3, 0.04), Vector3(-1.22 + i * 0.15, 0.6, 1.2), [Color("c0503a"), Color("d9c06a"), Color("4fa37a"), Color("3a5a9a"), Color("e8a0b0"), Color("f2e8c8")][i])
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(0.4, 0, 1.45), Vector3(-1.45, 0, 0.35)])
	b.spot = bs + Vector3(0.0, 0, 0.35)  # reeling


## The jade carver: under a pavilion a treadle lapidary wheel grinds the stone with wet sand, a pot dripping water
## onto it; jade boulders wait in the yard, part-sawn; finished carvings sit on a display shelf at a small hall.
static func _jadecarver(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.7, 0, -1.05)), 1.55, 0.8, 0.82, 521, EAST_WALL, EAST_ROOF, 0.2)
	var g := Transform3D(Basis(), Vector3(0.85, 0, -0.65))
	_pavilion(b, g, 1.0, 0.9, 0.95)
	_fb(b, g, Vector3(0.7, 0.05, 0.35), Vector3(0, 0.4, 0), WOOD)  # the bench and wheel
	for x in [-0.3, 0.3]:
		_fb(b, g, Vector3(0.05, 0.4, 0.3), Vector3(x, 0.2, 0), WOOD_DARK)
	b.add(_wheel_stone(), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(1.4, 0.3, 1.4)), g * Vector3(0, 0.6, 0)), Color("8a8a8e"), S.PLAIN)
	_rock(b, g, Vector3(0.12, 0.5, 0.05), Vector3(0.12, 0.09, 0.1), JADE.lightened(0.1), 522)
	_fb(b, g, Vector3(0.04, 0.04, 0.4), Vector3(0, 0.6, 0), WOOD_DARK)
	_fb(b, g, Vector3(0.35, 0.03, 0.1), Vector3(0, 0.05, 0.25), WOOD)  # the treadle
	b.cyl(0.07, 0.12, g * Vector3(-0.25, 0.43, 0.05), Color("6a5a4a"), 0.05, 6, S.PLAIN)  # the water pot
	_fb(b, g, Vector3(0.35, 0.3, 0.06), Vector3(0, 0.15, -0.4), WOOD_DARK)  # the shelf of finished pieces
	for i in 4:
		_rock(b, g, Vector3(-0.12 + i * 0.08, 0.34, -0.4), Vector3(0.06, 0.09, 0.05), JADE.lightened(_r(i, 523) * 0.2), 524 + i)
	for i in 4:  # boulders in the yard, some sawn to show the green
		var p := Vector3(-1.0 + i * 0.45, 0, 0.65 + (i % 2) * 0.4)
		_rock(b, Transform3D(), p + Vector3(0, 0.15, 0), Vector3(0.38, 0.3, 0.34), Color("8a8a7a").darkened(i * 0.05), 530 + i)
		if i % 2 == 0:
			_fb(b, Transform3D(), Vector3(0.24, 0.2, 0.02), p + Vector3(0, 0.15, 0.17), JADE)
	_tub(b, Vector3(0.3, 0, 0.3), 0.14, Color("8aa4b0"))
	_sack(b, Vector3(1.25, 0, 0.6), Color("d8c89a"))  # abrasive sand
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 0.1), Vector3(0.0, 0, 1.45)])
	b.spot = g * Vector3(0, 0, 0.35)  # at the wheel
