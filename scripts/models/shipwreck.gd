extends RefCounted
## A shipwreck adrift: a round trading ship on its side, half under water, the deck with its hatch turned to +z, the keel
## to the back. The stern has broken off and floats beside it; ribs stand in the open end. The mast lies on the water with
## a torn sail spread round it; crates, amphorae, a barrel and planks drift among it.
## The origin is on the waterline, in the middle of it all; the game may turn it, and rock it by a few degrees.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const L := preload("res://scripts/models/grown/telchines_lair.gd")
const S := PixelArt.Surf

const HALF := 1.75
const CELLS := 9
const PLANK := [Color("3f2c28"), Color("5e402e"), Color("7e583a"), Color("9c734a"), Color("b8905f")]
const WALE := [Color("7d6a5c"), Color("a18e76"), Color("c2ae8c"), Color("d8c7a2"), Color("e6d9b8")]
const LINEN := [Color("8d8684"), Color("b4aa9c"), Color("d2c7b0"), Color("e2d8c0"), Color("ebe3cf")]
const RED := [Color("5e2028"), Color("7c2a30"), Color("a03630"), Color("b84438"), Color("c85a48")]
const BROKEN := -0.42  # the hull goes from here to the bow


static func build(b: Models.Builder) -> void:
	_moved(b, Transform3D(Basis(Vector3.UP, 0.14) * Basis(Vector3.BACK, 0.1) * Basis(Vector3.RIGHT, 0.98), Vector3(0.1, 0.0, -0.45)), func() -> void: _bow(b))
	_moved(b, Transform3D(Basis(Vector3.UP, -0.75) * Basis(Vector3.BACK, -0.5) * Basis(Vector3.RIGHT, -0.3), Vector3(-0.7, -0.1, 0.05)), func() -> void: _stern(b))
	_rigging(b)
	_adrift(b)


## Builds a part and moves it to f.
static func _moved(b: Models.Builder, f: Transform3D, part: Callable) -> void:
	var first := b.verts.size()
	part.call()
	for i in range(first, b.verts.size()):
		b.verts[i] = f * b.verts[i]
		b.normals[i] = (f.basis * b.normals[i]).normalized()


## The hull upright, its keel at -0.42: half its width, bottom and rail at u (-1 stern, 1 bow).
static func _at(u: float) -> Vector3:
	var a := absf(u)
	return Vector3(0.56 * pow(maxf(0.0, 1.0 - pow(a, 2.7)), 0.7) + 0.03, -0.42 + 0.44 * pow(a, 4.0), 0.34 + 0.3 * pow(a, 2.4))


static func _skin(u: float, v: float, side: float) -> Vector3:
	var s := _at(u)
	return Vector3(u * HALF, lerpf(s.y, s.z, v), side * s.x * (0.25 + 0.75 * pow(v, 0.5)))


## One strake after the other from u0 to u1; where the hull is broken each ends somewhere else.
static func _strakes(b: Models.Builder, from: float, to: float, broken_low: bool, salt: int) -> void:
	var m := K.mass(-0.5, 0.75)
	var n := maxi(2, roundi((to - from) * CELLS * 0.5))
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var ragged := (K.rnd(k, salt + int(side)) - 0.35) * 0.26
			var a0 := from + (ragged if broken_low else 0.0)
			var a1 := to - (0.0 if broken_low else ragged)
			for i in n:
				var u0 := lerpf(a0, a1, float(i) / n)
				var u1 := lerpf(a0, a1, float(i + 1) / n)
				if k in [2, 3] and K.rnd(i * 5 + k, salt + 2 + int(side)) < 0.1:
					continue  # stove in
				var q := [_skin(u0, k / 5.0, side), _skin(u1, k / 5.0, side), _skin(u1, (k + 1) / 5.0, side), _skin(u0, (k + 1) / 5.0, side)]
				if side < 0.0:
					q = [q[1], q[0], q[3], q[2]]
				var ramp: Array = WALE if k == 4 else L.HULL if k == 0 else PLANK
				P.face(b, q, K.shade(ramp, m, (q[0] as Vector3).y + 0.25, 0.1, salt + i * 5 + k, 0.4), Vector3(0, 0.25 if k > 1 else -0.5, side), S.BOARDS)
				P.face(b, [q[1], q[0], q[3], q[2]], PLANK[0], Vector3(0, 0.3, -side), S.BOARDS)
			if k == 4:
				for i in n:
					K.beam(b, _skin(lerpf(a0, a1, float(i) / n), 1.0, side), _skin(lerpf(a0, a1, float(i + 1) / n), 1.0, side), 0.075, PLANK.slice(1), salt + 60 + i, m)


## Ribs that show where the planks are gone.
static func _ribs(b: Models.Builder, us: Array, salt: int) -> void:
	for u: float in us:
		for side: float in [-1.0, 1.0]:
			var pts := []
			for v: float in [0.0, 0.3, 0.65, 0.95 + 0.25 * K.rnd(int(u * 90), salt)]:
				pts.append(_skin(u, v, side) * Vector3(1, 1, 0.93))
			L.curve(b, pts, 0.055, 0.04, L.GREY, salt + int(u * 20), 5)


static func _bow(b: Models.Builder) -> void:
	_strakes(b, BROKEN, 1.0, true, 10)
	_ribs(b, [BROKEN - 0.14, BROKEN - 0.02, BROKEN + 0.1], 40)
	K.beam(b, Vector3(-0.95, -0.44, 0), Vector3(1.25, -0.44, 0), 0.12, PLANK, 50)  # the keel
	L.curve(b, [Vector3(1.2, -0.42, 0), Vector3(1.62, -0.1, 0), Vector3(1.8, 0.45, 0), Vector3(1.9, 0.92, 0), Vector3(1.78, 1.14, 0)], 0.1, 0.075, PLANK.slice(1), 55)
	# the deck, with the hatch open on the dark hold
	var m := K.mass(0.0, 0.5)
	for i in 8:
		var u0 := lerpf(BROKEN + 0.06, 0.9, i / 8.0)
		var u1 := lerpf(BROKEN + 0.06, 0.9, (i + 1) / 8.0)
		var hatch := i in [2, 3]
		for k in 7:
			if hatch and k in [2, 3, 4] or (i == 0 and k in [1, 4, 5]) or (i == 1 and k == 5):
				continue
			var y := 0.2
			var w0 := _skin(u0, 0.8, 1.0).z
			var w1 := _skin(u1, 0.8, 1.0).z
			var z0 := -1.0 + k * 2.0 / 7.0
			var z1 := z0 + 2.0 / 7.0
			P.face(b, [Vector3(u0 * HALF, y, z1 * w0), Vector3(u1 * HALF, y, z1 * w1), Vector3(u1 * HALF, y, z0 * w1), Vector3(u0 * HALF, y, z0 * w0)], K.shade(K.WOOD, m, 0.25, 0.6, 70 + k * 5 + i / 3, 0.5), Vector3.UP, S.BOARDS)
	var h0 := lerpf(BROKEN + 0.06, 0.9, 0.25) * HALF
	var h1 := lerpf(BROKEN + 0.06, 0.9, 0.5) * HALF
	P.face(b, [Vector3(h0, 0.05, 0.2), Vector3(h1, 0.05, 0.2), Vector3(h1, 0.05, -0.2), Vector3(h0, 0.05, -0.2)], K.HOLE, Vector3.UP)
	for e: float in [-1.0, 1.0]:
		K.beam(b, Vector3(h0, 0.23, e * 0.19), Vector3(h1, 0.23, e * 0.19), 0.07, PLANK.slice(1), 90)
		K.beam(b, Vector3(h0 if e < 0 else h1, 0.23, -0.19), Vector3(h0 if e < 0 else h1, 0.23, 0.19), 0.07, PLANK.slice(1), 92)
		# the painted eye
		var n := Vector3(0.35, 0.0, e).normalized()
		var at := _skin(0.72, 0.62, e) + n * 0.02
		K.face_round(b, at, n, 0.13, WALE[4], 95, 8)
		K.face_round(b, at + n * 0.015, n, 0.07, K.DARK, 96, 7)
	K.cyl(b, Vector3(0.3, 0.2, 0), Vector3(0.3, 0.62, 0.02), 0.075, 0.07, K.WOOD, 98, null, 7, null, K.WOOD[4])  # the stump of the mast
	for q: Array in [[-0.3, 0.25, 1.0], [0.75, 0.2, -1.0], [0.2, 0.35, -1.0]]:  # shells of the sea on the side it lay in the water with
		K.lump(b, _skin(q[0], q[1], q[2]) - Vector3(0, 0.04, 0), Vector3(0.09, 0.08, 0.07), L.BONE, 99, null, 5, 2)


## The piece of the stern, its neck curling up like a goose's.
static func _stern(b: Models.Builder) -> void:
	_strakes(b, -1.0, -0.55, false, 120)
	_ribs(b, [-0.62, -0.5], 150)
	L.curve(b, [Vector3(-1.62, 0.2, 0), Vector3(-1.98, 0.62, 0), Vector3(-2.02, 1.05, 0), Vector3(-1.78, 1.3, 0), Vector3(-1.52, 1.2, 0)], 0.13, 0.075, PLANK.slice(1), 160)
	K.lump(b, Vector3(-1.46, 1.1, 0), Vector3(0.11, 0.12, 0.09), L.BRONZE, 166, null, 6, 2)
	P.face(b, [Vector3(-1.6, 0.26, 0.2), Vector3(-1.0, 0.24, 0.46), Vector3(-1.0, 0.24, -0.46), Vector3(-1.6, 0.26, -0.2)], K.WOOD[2], Vector3.UP, S.BOARDS)
	K.beam(b, Vector3(-1.1, 0.5, 0.5), Vector3(-1.9, -0.2, 0.62), 0.06, L.GREY, 168)


## The mast fell to the front: it lies on the swell with its yard, the sail torn and spread on the water.
static func _rigging(b: Models.Builder) -> void:
	var foot := Vector3(0.62, 0.16, 0.28)
	var head := Vector3(1.32, 0.02, 1.95)
	K.cyl(b, foot, head, 0.065, 0.04, K.WOOD, 180, K.mass(-0.2, 0.3), 7, K.WOOD[4], K.WOOD[3])
	K.beam(b, Vector3(0.12, 0.1, 1.62), Vector3(2.05, 0.05, 1.02), 0.075, K.WOOD, 182, K.mass(-0.2, 0.3))
	var m := K.mass(-0.04, 0.16)
	var a0 := Vector3(0.18, 0.0, 1.54)  # along the yard, and away from it toward the hull
	var along := Vector3(1.75, 0, -0.55)
	var away := Vector3(-0.42, 0, -1.05)
	var at := func(i: int, k: int) -> Vector3:
		var p := a0 + along * (i / 6.0) + away * (k / 4.0) * (1.0 - 0.1 * (i % 2))
		return p + Vector3(0, 0.035 + 0.055 * sin(i * 1.7 + k * 2.1) + (0.05 if k == 0 else 0.0) + 0.04 * (k % 2), 0)
	for i in 6:
		for k in 4:
			if [Vector2i(1, 2), Vector2i(4, 1), Vector2i(5, 3), Vector2i(0, 3), Vector2i(2, 3)].has(Vector2i(i, k)):
				continue  # torn away
			var q := [at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1), at.call(i, k + 1)]
			var n := ((q[1] - q[0]) as Vector3).cross(q[3] - q[0]).normalized()
			n = -n if n.y < 0.0 else n
			var col := K.shade(RED if k == 1 else LINEN, m, ((q[0] + q[2]) as Vector3).y * 0.5, n.x * 0.8 + 0.5, 190 + i * 5 + k, 0.35)
			P.face(b, q if (q[1] - q[0]).cross(q[3] - q[0]).y > 0.0 else [q[1], q[0], q[3], q[2]], col, n + Vector3(0, 0.4, 0), S.PLASTER)
	P.rope(b, Vector3(1.3, 0.1, 1.9), Vector3(1.75, 0.55, 0.05), 0.1, 220)


static func _adrift(b: Models.Builder) -> void:
	for q: Array in [[-0.35, -0.2, 1.05, 0.4, 0.5, 0.18], [-1.35, -0.22, 0.95, 0.42, -0.3, -0.22], [2.15, -0.18, 0.25, 0.36, 0.9, 0.2], [-0.95, -0.2, 1.75, 0.34, 0.2, -0.15]]:  # crates, tilted
		var f := Transform3D(Basis(Vector3.UP, q[4]) * Basis(Vector3.RIGHT, q[5]) * Basis(Vector3.BACK, q[5] * 0.8), Vector3(q[0], q[1], q[2]))
		_moved(b, f, func() -> void: P.crate(b, Vector3.ZERO, q[3], 0.0, 230 + int(q[0] * 9)))
	for q: Array in [[0.05, 2.1, 0.3], [-0.75, 0.6, 2.2], [-1.85, 1.5, -0.6], [2.1, 1.65, 1.2]]:  # amphorae, bobbing
		_jar(b, Vector3(q[0], 0.0, q[1]), Vector3(cos(q[2]), 0.12, sin(q[2])).normalized(), 260 + int(q[0] * 9))
	_moved(b, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 1.3), Vector3(2.2, 0.0, -0.75)), func() -> void: P.barrel(b, Vector3(0, -0.2, 0), 290))
	for q: Array in [[-1.95, 0.55, 0.3, 0.9], [-0.1, 2.5, -0.35, 0.8], [1.6, 2.15, 0.7, 0.7], [-1.9, -0.75, -0.5, 0.8], [2.55, 0.85, 1.3, 0.75]]:  # planks
		K.block(b, Transform3D(Basis(Vector3.UP, q[2]) * Basis(Vector3.BACK, 0.05), Vector3(q[0], -0.03, q[1])), Vector3(q[3], 0.07, 0.15), PLANK.slice(0, 4), 300 + int(q[0] * 9), K.mass(-0.1, 0.08), 0.4)


## An amphora lying in the water, its mouth up a little.
static func _jar(b: Models.Builder, p: Vector3, up: Vector3, salt: int) -> void:
	var m := K.mass(p.y - 0.1, p.y + 0.3)
	var parts := [[-0.42, 0.035], [-0.3, 0.06], [-0.08, 0.17], [0.12, 0.175], [0.2, 0.13], [0.28, 0.07], [0.42, 0.065], [0.47, 0.1]]
	for k in parts.size() - 1:
		K.cyl(b, p + up * parts[k][0], p + up * parts[k + 1][0], parts[k][1], parts[k + 1][1], WALE.slice(0, 4) if k == 3 else K.CLAY.slice(0, 4), salt + k, m, 7, null, K.HOLE if k == 6 else null)
	var side := up.cross(Vector3.UP).normalized()
	for e: float in [-1.0, 1.0]:
		K.beam(b, p + up * 0.18 + side * 0.13 * e, p + up * 0.36 + side * 0.15 * e, 0.042, K.CLAY, salt + 9)
		K.beam(b, p + up * 0.36 + side * 0.15 * e, p + up * 0.42 + side * 0.06 * e, 0.042, K.CLAY, salt + 10)
