class_name Rocks
## Limestone formations: angular blocks cut out of boxes by random planes, set together with their beds all tilted the
## same way, as in references/rocky-area.jpg. Each kind has a few shapes, a unit across, standing on y = 0 with a foot
## below it. shaders/rock.gdshader paints them.

const KINDS := {  # kind -> how many shapes
	"slab": 5,    # broad tilted beds breaking out of the ground
	"block": 4,   # chunky boulders
	"cliff": 5,   # a piece of cliff face: upright columns, flat on top; its front faces +z; one unit tall
	"spire": 3,   # a sea stack: a broken crest with buttresses, half as tall again as wide
	"chips": 3,   # a few small stones
	"ore": 3,     # a broken lump at a place for a mine
	"karst": 4,   # the Jade isles: a pillar of upright columns with round heads, up to 1.72 times as tall as it is wide
	"round": 4,   # a boulder the rain has rounded, with a smaller one leaning on it
}

## The columns of each karst pillar: x, z, width, depth, height. Wild also reads where their heads are, to plant them.
const KARST := [
	[[0.0, 0.0, 0.52, 0.48, 1.7], [-0.3, 0.1, 0.42, 0.42, 1.12], [0.28, 0.14, 0.4, 0.38, 0.78], [0.1, -0.25, 0.44, 0.38, 1.3]],
	[[-0.22, 0.0, 0.44, 0.46, 1.44], [0.26, -0.04, 0.42, 0.42, 1.72], [0.02, 0.24, 0.42, 0.34, 0.68], [-0.04, -0.24, 0.5, 0.32, 1.0]],
	[[0.0, 0.0, 0.66, 0.6, 1.4], [0.22, 0.2, 0.44, 0.36, 1.0], [-0.28, 0.18, 0.38, 0.36, 0.66]],
	[[0.0, 0.0, 0.44, 0.42, 1.72], [-0.2, 0.14, 0.34, 0.32, 1.02], [0.2, 0.1, 0.32, 0.32, 0.6]],
]

static var _meshes := {}
static var _mat: ShaderMaterial


static func material(gain := Vector3.ZERO) -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/rock.gdshader")
	if gain != Vector3.ZERO:
		_mat.set_shader_parameter("sun_gain", gain)
	return _mat


static func mesh(kind: String, shape: int) -> ArrayMesh:
	var key := "%s%d" % [kind, shape]
	if not _meshes.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = hash(key)
		var m := _Cut.new(r)
		match kind:
			"slab": _slab(m, r)
			"block", "ore": _block(m, r)
			"cliff": _cliff(m, r)
			"spire": _spire(m, r)
			"chips": _chips(m, r)
			"karst": _karst(m, r, KARST[shape])
			"round": _round(m, r)
		_meshes[key] = m.commit()
	return _meshes[key]


## The tilt all beds share: down to the front left, so their broad tops catch the sun.
static func _dip(r: RandomNumberGenerator, steep := 1.0) -> Basis:
	return Basis(Vector3(0.45, 0, 1).normalized(), r.randf_range(0.2, 0.38) * steep) * Basis(Vector3.UP, r.randf_range(-0.25, 0.25))


static func _slab(m: _Cut, r: RandomNumberGenerator) -> void:
	var size := Vector3(r.randf_range(0.8, 1.0), r.randf_range(0.42, 0.6), r.randf_range(0.62, 0.8))
	m.add(size, Transform3D(_dip(r), Vector3(0, size.y * 0.18, 0)), 9, 0.2)
	for k in r.randi_range(1, 3):  # smaller beds broken off beside it
		var s := size * r.randf_range(0.32, 0.55)
		var a := r.randf_range(-0.4, PI + 0.4)
		m.add(s, Transform3D(_dip(r), Vector3(cos(a) * size.x * 0.52, s.y * 0.1, sin(a) * size.z * 0.5)), 7, 0.24)


static func _block(m: _Cut, r: RandomNumberGenerator) -> void:
	var size := Vector3(r.randf_range(0.66, 0.84), r.randf_range(0.62, 0.8), r.randf_range(0.6, 0.78))
	m.add(size, Transform3D(_dip(r, 0.8), Vector3(0, size.y * 0.22, 0)), 13, 0.3)
	if r.randf() < 0.7:
		var s := size * r.randf_range(0.34, 0.5)
		var a := r.randf_range(0, PI)
		m.add(s, Transform3D(_dip(r), Vector3(cos(a) * size.x * 0.56, s.y * 0.15, sin(a) * size.z * 0.5)), 8, 0.3)


static func _cliff(m: _Cut, r: RandomNumberGenerator) -> void:
	var n := r.randi_range(2, 3)
	var x := -0.46
	for k in n:  # columns side by side, some standing out, some broken off lower down
		var wide := 0.92 / n * r.randf_range(0.85, 1.2)
		var tall := r.randf_range(0.82, 1.06)
		var deep := r.randf_range(0.5, 0.66)
		var lean := Basis(Vector3.RIGHT, r.randf_range(-0.16, -0.05)) * Basis(Vector3.UP, r.randf_range(-0.3, 0.3)) * Basis(Vector3.BACK, r.randf_range(-0.07, 0.07))
		var out := r.randf_range(-0.08, 0.12)
		if r.randf() < 0.45:  # two beds, the upper one set back
			var low := tall * r.randf_range(0.42, 0.62)
			m.add(Vector3(wide * 1.06, low + 0.2, deep), Transform3D(lean, Vector3(x + wide * 0.5, low * 0.5 - 0.1, out + 0.06)), 6, 0.13)
			m.add(Vector3(wide, tall - low + 0.1, deep), Transform3D(lean, Vector3(x + wide * 0.5, (low + tall) * 0.5 - 0.02, out - 0.05)), 6, 0.14)
		else:
			m.add(Vector3(wide, tall + 0.2, deep), Transform3D(lean, Vector3(x + wide * 0.5, tall * 0.5 - 0.1, out)), 8, 0.14)
		x += 0.92 / n
	for k in r.randi_range(1, 2):  # fallen blocks at the foot
		var s := Vector3.ONE * r.randf_range(0.16, 0.28)
		m.add(s, Transform3D(_dip(r), Vector3(r.randf_range(-0.4, 0.4), s.y * 0.25, r.randf_range(0.34, 0.46))), 8, 0.3)


## A crest: a block with a long slope to the left, a steep drop to the right and a broken ridge between them.
static func _crest(m: _Cut, r: RandomNumberGenerator, size: Vector3, at: Vector3) -> void:
	var e := size * 0.5
	var planes: Array[Plane] = []
	for c: Array in [[Vector3(-0.6, 0.78, 0.2), 0.34], [Vector3(0.88, 0.46, 0.1), 0.5], [Vector3(0.12, 0.6, 0.79), 0.56], [Vector3(-0.1, 0.66, -0.74), 0.56], [Vector3(-0.4, 0.5, 0.77), 0.66], [Vector3(0.58, 0.4, 0.71), 0.66], [Vector3(0.3, 0.92, -0.25), 0.72]]:
		var n: Vector3 = (c[0] + Vector3(r.randf_range(-0.12, 0.12), r.randf_range(-0.1, 0.1), r.randf_range(-0.12, 0.12))).normalized()
		planes.append(Plane(n, (absf(n.x) * e.x + absf(n.y) * e.y + absf(n.z) * e.z) * c[1] * r.randf_range(0.92, 1.08)))
	m.add(size, Transform3D(Basis(Vector3.UP, r.randf_range(-0.3, 0.3)), at + Vector3(0, e.y - size.y * 0.16, 0)), 5, 0.16, planes)


static func _spire(m: _Cut, r: RandomNumberGenerator) -> void:
	var tall := r.randf_range(1.3, 1.65)
	_crest(m, r, Vector3(0.7, tall, 0.58), Vector3(0, 0, -0.04))
	m.add(Vector3(0.42, tall * 0.72, 0.4), Transform3D(_dip(r, 0.5), Vector3(-0.28, tall * 0.22, 0.1)), 9, 0.22)
	for k in r.randi_range(2, 4):  # buttresses round its foot
		var a := r.randf_range(-0.3, PI + 0.3)
		var t := tall * r.randf_range(0.28, 0.5)
		m.add(Vector3(0.36, t, 0.32), Transform3D(_dip(r), Vector3(cos(a) * 0.4, t * 0.2, sin(a) * 0.32)), 7, 0.22)


static func _chips(m: _Cut, r: RandomNumberGenerator) -> void:
	for k in r.randi_range(3, 5):
		var s := Vector3(1.0, 0.7, 0.85) * r.randf_range(0.2, 0.4)
		m.add(s, Transform3D(_dip(r), Vector3(r.randf_range(-0.4, 0.4), s.y * 0.12, r.randf_range(-0.36, 0.36))), 6, 0.28)


static func _karst(m: _Cut, r: RandomNumberGenerator, columns: Array) -> void:
	for c: Array in columns:
		var size := Vector3(c[2], c[4] + 0.4, c[3])
		var e := size * 0.5
		var planes: Array[Plane] = []
		var turn := r.randf() * TAU
		for k in 5:  # no corners: upright facets, a little narrower towards the head
			var n := Vector3(cos(turn + k * TAU / 5.0), r.randf_range(0.02, 0.09), sin(turn + k * TAU / 5.0)).normalized()
			planes.append(Plane(n, (absf(n.x) * e.x + absf(n.z) * e.z) * r.randf_range(0.76, 0.9) + n.y * e.y * 0.4))
		for k in 6:  # the round head
			var a := turn + 0.5 + k * TAU / 6.0
			var n := Vector3(cos(a) * 0.72, r.randf_range(0.5, 0.95), sin(a) * 0.72).normalized()
			planes.append(Plane(n, e.y * n.y + (absf(n.x) * e.x + absf(n.z) * e.z) * r.randf_range(-0.12, 0.16)))
		m.add(size, Transform3D(Basis(Vector3.BACK, r.randf_range(-0.04, 0.04)), Vector3(c[0], (c[4] - 0.4) * 0.5, c[1])), 3, 0.1, planes)
	for k in 3:  # what has come down lies round the foot
		var a := r.randf() * TAU
		var s := Vector3(1.0, 0.7, 0.9) * r.randf_range(0.16, 0.26)
		m.add(s, Transform3D(_dip(r), Vector3(cos(a) * 0.5, s.y * 0.2, sin(a) * 0.46)), 9, 0.24)


static func _round(m: _Cut, r: RandomNumberGenerator) -> void:
	for k in 2:
		var s := Vector3(r.randf_range(0.78, 0.95), r.randf_range(0.56, 0.7), r.randf_range(0.66, 0.82)) * (1.0 if k == 0 else r.randf_range(0.36, 0.5))
		var a := r.randf_range(0.2, PI - 0.2)
		var planes: Array[Plane] = []
		for i in 14:  # spread evenly over a ball
			var y := 0.98 - i * 1.15 / 14.0
			var n := Vector3(cos(i * 2.4 + k) * sqrt(1.0 - y * y), y, sin(i * 2.4 + k) * sqrt(1.0 - y * y))
			planes.append(Plane(n, (n * s * 0.5).length() * r.randf_range(0.98, 1.06)))
		m.add(s, Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3.ZERO if k == 0 else Vector3(cos(a) * 0.5, -0.04, sin(a) * 0.42)) .translated(Vector3(0, s.y * 0.24, 0)), 0, 0.0, planes)


## Blocks cut to shape and collected into one mesh.
class _Cut:
	var r: RandomNumberGenerator
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	func _init(rng: RandomNumberGenerator) -> void:
		r = rng

	## A box of this size, its edges and corners cut away by `cuts` planes, each biting in by up to `bite` of its size.
	## `first`: planes to cut by before the random ones.
	func add(size: Vector3, at: Transform3D, cuts: int, bite: float, first: Array[Plane] = []) -> void:
		var e := size * 0.5
		var faces: Array = []
		for ax in 3:
			for s in [-1.0, 1.0]:
				var u := (ax + 1) % 3
				var v := (ax + 2) % 3
				var f := PackedVector3Array()
				for c in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
					var p := Vector3()
					p[ax] = s * e[ax]
					p[u] = c[0] * e[u] * s
					p[v] = c[1] * e[v]
					f.append(p)
				faces.append(f)
		for plane in first:
			faces = _slice(faces, plane)
		for k in cuts:
			# most cuts take an edge or corner off the top and sides; a few shave a whole side to a new angle
			var n := Vector3(r.randf_range(-1, 1), r.randf_range(-0.25, 1.0), r.randf_range(-1, 1)).normalized()
			var far := absf(n.x) * e.x + absf(n.y) * e.y + absf(n.z) * e.z
			faces = _slice(faces, Plane(n, far * (1.0 - bite * r.randf_range(0.35, 1.0) * 1.5)))
		var lo := INF
		var hi := -INF
		for f: PackedVector3Array in faces:
			for p in f:
				var y := (at * p).y
				lo = minf(lo, y)
				hi = maxf(hi, y)
		for f: PackedVector3Array in faces:
			if f.size() < 3:
				continue
			var tone := r.randf()
			var a := at * f[0]
			var nn := Vector3.ZERO
			for k in range(1, f.size() - 1):
				nn += (at * f[k] - a).cross(at * f[k + 1] - a)
			nn = nn.normalized()
			for k in range(1, f.size() - 1):
				for q: Vector3 in [f[0], f[k + 1], f[k]]:  # clockwise is the front in Godot
					var p := at * q
					verts.append(p)
					normals.append(nn)
					colors.append(Color(tone, clampf(p.y / maxf(hi, 0.01), 0.0, 1.0), 0.0))

	## Keeps the part of a convex solid below a plane, and closes the cut with a new face.
	func _slice(faces: Array, plane: Plane) -> Array:
		var out: Array = []
		var rim := PackedVector3Array()
		for f: PackedVector3Array in faces:
			var g := PackedVector3Array()
			for k in f.size():
				var a := f[k]
				var b := f[(k + 1) % f.size()]
				var da := plane.distance_to(a)
				var db := plane.distance_to(b)
				if da <= 0.0:
					g.append(a)
				if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
					var x := a.lerp(b, da / (da - db))
					g.append(x)
					rim.append(x)
			if g.size() >= 3:
				out.append(g)
		if rim.size() >= 3:
			var mid := Vector3.ZERO
			for p in rim:
				mid += p / rim.size()
			var u := (rim[0] - mid).normalized()
			var v := plane.normal.cross(u)
			var order := Array(rim)
			order.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2((a - mid).dot(v), (a - mid).dot(u)) < atan2((b - mid).dot(v), (b - mid).dot(u)))
			var cap := PackedVector3Array()
			for p: Vector3 in order:
				if cap.is_empty() or p.distance_to(cap[cap.size() - 1]) > 0.001:
					cap.append(p)
			if cap.size() >= 3:
				out.append(cap)
		return out

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(0, Rocks.material())
		return m
