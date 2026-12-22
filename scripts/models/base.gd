## The base of every model script: the palette, the one material, surface() and the Builder that collects a mesh.

# Palette: warm, sun-bleached Aegean colours (see references/).
const WALL := Color("f0e6d2")       # whitewash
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
const INTERIOR := Color("2a2226")   # dark doorways and window openings
const SHUTTERS := [Color("4d7591"), Color("6a8a58"), Color("b98445")]  # blue, sage green, ochre
const FLOWERS := [Color("d9432e"), Color("d8649a"), Color("f2eee0"), Color("e8b53a")]
const LEAF := Color("6f9a45")
const LEAF_DARK := Color("5a8442")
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

## How much later than the engine would a far version is taken. It takes one as soon as its error is under a pixel of the
## picture; but for the sun's own picture it reckons as if everything lay about a hundred times further off, so with
## less than this a house near by throws the shadow of its coarsest version, all chimneys and posts gone. So what throws
## shadows keeps its full shape in the picture at every zoom, and saves in the shadows past zoom 110.
const LATER := 256.0
const LATER_FLAT := 1.5  # for low plants, which throw none: grain from about zoom 140 on, where its colour is on the ground too

static var _cache := {}
static var _mat: ShaderMaterial
static var _shapes := {}  # primitive mesh arrays, keyed by shape
static var _box_mesh: BoxMesh  # one unit box; every box and slab scales its vertices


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


## Mesh arrays for one primitive shape. The mesh is built only the first time that shape is asked for.
static func _shape_arrays(key: Array, make: Callable) -> Array:
	if not _shapes.has(key):
		var mesh: PrimitiveMesh = make.call()
		_shapes[key] = mesh.get_mesh_arrays()
	return _shapes[key]


## Arrays of a mesh the model scripts still build themselves. Same geometry shares one cached copy.
static func _arrays_for(mesh: PrimitiveMesh) -> Array:
	var key := _mesh_key(mesh)
	if key.is_empty():
		return mesh.get_mesh_arrays()
	if not _shapes.has(key):
		_shapes[key] = mesh.get_mesh_arrays()
	return _shapes[key]


static func _mesh_key(mesh: PrimitiveMesh) -> Array:
	if mesh is BoxMesh:
		var b := mesh as BoxMesh
		return ["box", b.size, b.subdivide_width, b.subdivide_height, b.subdivide_depth]
	if mesh is CylinderMesh:
		var c := mesh as CylinderMesh
		return ["cyl", c.top_radius, c.bottom_radius, c.height, c.radial_segments, c.rings, c.cap_top, c.cap_bottom]
	if mesh is SphereMesh:
		var s := mesh as SphereMesh
		return ["ball", s.radius, s.height, s.radial_segments, s.rings, s.is_hemisphere]
	if mesh is PrismMesh:
		var p := mesh as PrismMesh
		return ["prism", p.size, p.left_to_right, p.subdivide_width, p.subdivide_height, p.subdivide_depth]
	return []


## Copy of cached arrays with vertices scaled. Normals stay as the source mesh made them: Godot's
## box and prism normals are not perfectly axis-aligned, and a scaled basis would move those normals and the UVs.
static func _scaled_arrays(src: Array, s: Vector3) -> Array:
	var out := src.duplicate()
	var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var vs := PackedVector3Array()
	vs.resize(v.size())
	if s.x == s.y and s.y == s.z:
		var k := s.x
		for i in v.size():
			vs[i] = v[i] * k
	else:
		for i in v.size():
			vs[i] = v[i] * s
	out[Mesh.ARRAY_VERTEX] = vs
	return out


static func _unit_box_arrays() -> Array:
	if _box_mesh == null:
		_box_mesh = BoxMesh.new()
		_box_mesh.size = Vector3.ONE
		_shapes["box-unit"] = _box_mesh.get_mesh_arrays()
	return _shapes["box-unit"]


## Collects primitives and sprite cards into one mesh. Solid faces get texture coordinates in world units
## laid along the face: rows run level, columns run up the wall or up the roof slope.
class Builder:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var sizes := PackedVector2Array()  # UV2: card size, zero for solid faces
	var spot := Vector3(1.2, 0, 1.2)  # where the worker stands
	var vents := []  # where smoke or steam rises: [place, kind] (Smoke.KINDS)
	var green: Builder  # the trees in the yard (Trees.into): they have their own material

	func vent(at: Vector3, kind := "wood") -> void:
		vents.append([at, kind])

	func add(mesh: PrimitiveMesh, xf: Transform3D, c: Color, surf := -1) -> void:
		_add_arrays(Models._arrays_for(mesh), xf, c, surf)

	func _add_arrays(a: Array, xf: Transform3D, c: Color, surf := -1) -> void:
		c.a = PixelArt.code(surf if surf >= 0 else Models.surface(c))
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
		_add_arrays(Models._scaled_arrays(Models._unit_box_arrays(), size), Transform3D(Basis(Vector3.UP, yaw), pos + Vector3(0, size.y * 0.5, 0)), c, surf)

	## A box placed by a full transform (its centre at xf.origin), e.g. a tilted roof slab.
	func slab(size: Vector3, xf: Transform3D, c: Color, surf := -1) -> void:
		_add_arrays(Models._scaled_arrays(Models._unit_box_arrays(), size), xf, c, surf)

	## Gable-shaped prism, ridge along x (simple roofs of the smaller buildings).
	func roof(size: Vector3, pos: Vector3, c: Color, yaw := 0.0, surf := -1) -> void:
		var ps := Vector3(size.z, size.y, size.x)
		# A prism scaled from its proportions is not always bit-identical, so the cache keeps the sized arrays.
		var arrays: Array = Models._shape_arrays(["prism", ps, 0.5, 0, 0, 0], func() -> PrimitiveMesh:
			var m := PrismMesh.new()
			m.size = ps
			return m
		)
		if surf < 0:
			surf = S.THATCH if (c.h > 0.08 and c.h < 0.16 and c.s > 0.3 and c.v > 0.65) else S.TILES
		_add_arrays(arrays, Transform3D(Basis(Vector3.UP, yaw + PI / 2), pos + Vector3(0, size.y * 0.5, 0)), c, surf)

	func cyl(r: float, h: float, pos: Vector3, c: Color, top := -1.0, segs := 8, surf := -1) -> void:
		var top_r := r if top < 0.0 else top
		# Cylinder vertices are not a bit-exact scale of a unit cylinder, so the cache keeps the sized arrays.
		var arrays: Array = Models._shape_arrays(["cyl", top_r, r, h, segs, 1, true, true], func() -> PrimitiveMesh:
			var m := CylinderMesh.new()
			m.top_radius = top_r
			m.bottom_radius = r
			m.height = h
			m.radial_segments = segs
			m.rings = 1
			return m
		)
		_add_arrays(arrays, Transform3D(Basis(), pos + Vector3(0, h * 0.5, 0)), c, surf)

	func ball(r: float, pos: Vector3, c: Color, squash := 1.0, segs := 7, surf := -1) -> void:
		var rings := maxi(3, segs / 2)
		var unit: Array = Models._shape_arrays(["ball-unit", segs, rings], func() -> PrimitiveMesh:
			var m := SphereMesh.new()
			m.radius = 1.0
			m.height = 2.0
			m.radial_segments = segs
			m.rings = rings
			return m
		)
		_add_arrays(Models._scaled_arrays(unit, Vector3(r, r, r)), Transform3D(Basis().scaled(Vector3(1, squash, 1)), pos), c, surf)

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
		for v: Array in vents:
			v[0] = Vector3(v[0].x * k.x + shift.x, v[0].y, v[0].z * k.y + shift.y)

	func commit(later := LATER) -> ArrayMesh:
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
		var lods := _far_versions(arrays, later)
		if not lods.is_empty():  # the engine only takes far versions of a surface that has an index list itself
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(verts.size()))
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		mesh.surface_set_material(0, Models.material())
		if not lods.is_empty():
			mesh.set_meta("lods", {0: lods})
		if green:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, green.commit().surface_get_arrays(0))
			mesh.surface_set_material(1, Trees.material())
		return mesh

	## Simpler triangles for far away, indexing this surface's own vertices. Leaf cards are left out of them:
	## up close the full mesh draws, and a card's corners all sit on one point, which a simplifier would throw away.
	func _far_versions(arrays: Array, later: float) -> Dictionary:
		var n := verts.size()
		if n < 360 or not ClassDB.class_exists("ImporterMesh"):
			return {}
		var idx := PackedInt32Array()
		var i := 0
		while i < n:
			if sizes[i].x == 0.0:
				idx.append(i)
				idx.append(i + 1)
				idx.append(i + 2)
			i += 3
		if idx.size() < 360:
			return {}
		var indexed := arrays.duplicate()
		indexed[Mesh.ARRAY_INDEX] = idx
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, indexed)
		im.generate_lods(60.0, 25.0, [])
		var lods := {}
		for k in im.get_surface_lod_count(0):
			var idc: PackedInt32Array = im.get_surface_lod_indices(0, k)
			if idc.size() >= 24 and idc.size() < idx.size():
				lods[im.get_surface_lod_size(0, k) * later] = idc
		return lods
