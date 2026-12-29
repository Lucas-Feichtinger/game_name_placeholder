extends RefCounted
## The tin mine, 2x2: water does the work. From a barrel on the tall headframe a wooden flume zigzags down across the
## whole plot and washes the grey sand into three tubs, each lower than the one before; the shaft lies under the frame.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.2, 2.2)
	for q: Array in [[1.02, -1.12, 0.6, 0.9, 0.46, 3], [0.46, -1.24, 0.4, 0.62, 0.34, 4], [1.36, -0.7, 0.24, 0.5, 0.36, 5]]:
		K.lump(b, Vector3(q[0], -0.1, q[1]), Vector3(q[2], q[3], q[4]), T.TIN, 10 + q[5], K.mass(-0.3, 1.0), 7, 3)
	# the headframe over the shaft
	var c := Vector3(-0.78, 0, -0.84)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			K.beam(b, c + Vector3(x * 0.56, -0.1, z * 0.5), c + Vector3(x * 0.26, 1.72, z * 0.24), 0.11, K.WOOD, 14, m)
	for y: float in [0.62, 1.2]:
		var w := lerpf(0.56, 0.26, y / 1.72)
		for z in [-1.0, 1.0]:
			K.beam(b, c + Vector3(-w, y, z * w * 0.9), c + Vector3(w, y, z * w * 0.9), 0.08, K.WOOD, 16, m)
		for x in [-1.0, 1.0]:
			K.beam(b, c + Vector3(x * w, y, -w * 0.9), c + Vector3(x * w, y, w * 0.9), 0.08, K.WOOD, 17, m)
	K.beam(b, c + Vector3(-0.5, 0.05, 0.46), c + Vector3(0.36, 1.16, 0.32), 0.07, K.WOOD, 18, m)
	T.vat(b, c, 0.4, 0.12, P.FIELD, K.HOLE, 20, 8)
	K.block(b, Transform3D(Basis(), c + Vector3(0, 1.72, 0)), Vector3(0.74, 0.07, 0.68), K.WOOD, 21, m)
	T.vat(b, c + Vector3(0, 1.79, 0), 0.27, 0.36, K.WOOD, P.WATER[3], 22, 9)
	K.beam(b, c + Vector3(0, 1.7, 0), c + Vector3(0, 0.5, 0), 0.05, K.METAL, 24)
	K.drum(b, c + Vector3(0, 0.3, 0), 0.12, 0.15, 0.22, K.WOOD, 25, T.TIN[3], 7)
	P.ladder(b, c + Vector3(0.74, 0, 0.36), c + Vector3(0.34, 1.7, 0.2), 26, 7)
	# the flume: from the barrel to the right, then back to the left and into the tubs
	var run := [Vector3(-0.44, 1.7, -0.56), Vector3(1.24, 1.08, -0.16), Vector3(1.24, 0.98, 0.16), Vector3(-0.3, 0.52, 0.56)]
	for i: int in [0, 1, 2]:
		_flume(b, run[i], run[i + 1], 30 + i * 9)
	for q: Array in [[0.34, 1.36, -0.38], [1.2, 1.02, 0.0], [0.44, 0.7, 0.38]]:
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(q[0] - 0.12 * s, 0, q[2] + s * 0.24), Vector3(q[0] + 0.05 * s, q[1], q[2] + s * 0.06), 0.08, K.WOOD, 60, m)
	for i in 3:
		T.vat(b, Vector3(-0.54 - i * 0.4, 0, 0.62 + i * 0.28), 0.25, 0.4 - i * 0.12, K.WOOD, [P.WATER[2], T.TIN[3], T.TIN[2]][i], 64 + i, 9)
	K.heap(b, Vector3(0.16, 0, 1.14), 0.34, 0.26, T.TIN, 70)
	for i in 3:
		K.lump(b, Vector3(0.74 + i * 0.27, 0, 1.12 - 0.12 * (i % 2)), Vector3(0.14, 0.32, 0.13), K.SACK, 72 + i, null, 7, 3)
	K.cyl(b, Vector3(-0.2, 0.02, 1.38), Vector3(-0.2, 0.09, 1.38), 0.17, 0.19, K.WOOD, 76, null, 9, null, P.NET[3])
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 3:
		P.basket(b, Vector3(-1.34 + i * 0.32, 0, 0.12), 0.14, T.TIN, 500 + i * 4)
	P.barrel(b, Vector3(1.34, 0, 0.8), 514)
	T.brazier(b, Vector3(-0.3, 0, 0.06), 0.42, 518)
	b.spot = Vector3(-0.42, 0, 1.2)


static func _flume(b: Models.Builder, a: Vector3, c: Vector3, salt: int) -> void:
	var side := (c - a).cross(Vector3.UP).normalized() * 0.1
	var up := Vector3(0, 0.08, 0)
	P.face(b, [a - side, c - side, c + side, a + side], P.WATER[3], Vector3.UP, Surf.PLAIN)
	for s in [-1.0, 1.0]:
		K.beam(b, a + side * s + up * 0.2, c + side * s + up * 0.2, 0.08, K.WOOD, salt, K.mass(0.0, 1.9))
	P.face(b, [a - side - up, c - side - up, c + side - up, a + side - up], K.WOOD[1], Vector3.DOWN)
