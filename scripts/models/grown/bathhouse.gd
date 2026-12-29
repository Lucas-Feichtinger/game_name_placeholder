extends RefCounted
## The bathhouse, 4x2: three domes of different size stand together like bubbles at the back, each room hotter than the
## last; from under them the water steps down into a long pool that is open to the sky, two lions pouring, and a grove of
## palms closes the other end.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const WATER := 0.19  # a hair over the pool's water


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.5)
	var tiles := [Color("6f8f94"), Color("86a8aa"), Color("9cbcbc"), Color("b2cecb"), Color("c4dad4")]
	for q: Array in [[-2.2, -0.82, 0.72, 0.86, 10], [-0.86, -0.72, 0.86, 1.04, 20], [0.36, -0.86, 0.62, 0.76, 30]]:
		var c := Vector3(q[0], 0, q[1])
		var r: float = q[2]
		var h: float = q[3]
		K.cyl(b, c - Vector3(0, 0.2, 0), c + Vector3(0, h, 0), r, r, P.WHITE, q[4], m, 12)
		K.cyl(b, c, c + Vector3(0, 0.3, 0), r + 0.02, r + 0.02, P.BLUE, q[4] + 1, m, 12)
		K.cyl(b, c + Vector3(0, h - 0.04, 0), c + Vector3(0, h + 0.08, 0), r + 0.08, r + 0.08, T.MARBLE, q[4] + 2, m, 12, T.MARBLE[0], T.MARBLE[3])
		K.lump(b, c + Vector3(0, h + 0.08, 0), Vector3(r * 0.96, r * 0.86, r * 0.96), tiles, q[4] + 3, K.mass(h - 0.4, h + r), 12, 4)
		K.cyl(b, c + Vector3(0, h + r * 0.88, 0), c + Vector3(0, h + r * 0.88 + 0.12, 0), 0.13, 0.11, T.MARBLE, q[4] + 4, null, 8, null, K.HOLE)
		b.vent(c + Vector3(0, h + r * 0.88 + 0.16, 0), "steam")
		for i in 6:  # ribs of blue tiles up the dome
			var a := 0.27 + i * TAU / 6.0
			var last := Vector3.INF
			for k in 4:
				var up := k * 0.42
				var at := c + Vector3(cos(a) * cos(up) * r * 0.95, h + 0.09 + sin(up) * r * 0.86, sin(a) * cos(up) * r * 0.95)
				if last != Vector3.INF:
					K.beam(b, last, at, 0.06, P.BLUE, q[4] + 40 + k)
				last = at
		for i in 5:  # round panes in the dome
			var a := 0.5 + i * TAU / 7.0
			var p := c + Vector3(cos(a) * r * 0.74, h + 0.08 + r * 0.55, sin(a) * r * 0.74)
			K.face_round(b, p + Vector3(cos(a), 0.7, sin(a)) * 0.03, Vector3(cos(a), 0.7, sin(a)), 0.09, P.WATER[1], q[4] + 5 + i, 6)
		var f := Transform3D(Basis(), c + Vector3(0, 0, r * 0.97))
		P.panel(b, f, -0.15, 0.15, 0.0, 0.56, 0.02, K.HOLE)
		P.arch(b, f.translated_local(Vector3(0, 0, 0.03)), 0.0, 0.15, 0.2, 0.52, 0.76, m, q[4] + 8)
	# the changing hall, its gable to the front
	var r2: Array = P.room(b, 1.14, 2.02, -1.42, -0.5, 0.0, 0.96, m, 50, P.OCHRE)
	P.gable(b, 1.14, 2.02, -1.42, -0.1, 0.96, 0.4, "z", 60, P.WHITE, K.TILE, 0.12, 3)
	P.door(b, r2[0][0], 0.44, 0.34, 0.6, 66, P.BLUE)
	P.window(b, r2[3][0], 0.44, 0.4, 0.22, 0.28, true, 68)
	for x: float in [1.2, 1.96]:
		P.column(b, Vector3(x, 0, -0.18), 0.94, 70 + int(x))
	P.face(b, [Vector3(1.14, 0.95, -0.5), Vector3(2.02, 0.95, -0.5), Vector3(2.02, 0.95, -0.1), Vector3(1.14, 0.95, -0.1)], K.WOOD[0], Vector3.DOWN)
	# the pool: a low rim with a band of mosaic, steps, two lions
	P.slabs(b, -2.96, 2.1, 0.02, 1.42, 0.02, true, 76)
	P.basin(b, Vector3(-0.72, 0, 0.72), Vector2(3.4, 0.84), 0.2, 80)
	for i in 14:
		P.panel(b, Transform3D(Basis(), Vector3(-2.42 + i * 0.25, 0.05, 1.202)), 0.0, 0.12, 0.0, 0.1, 0.0, P.BLUE[2 + i % 2])
	for i in 3:
		K.block(b, Transform3D(Basis(), Vector3(0.84, 0.0, 0.72)), Vector3(0.2 + i * 0.14, 0.17 - i * 0.05, 0.8), T.MARBLE, 84 + i)
	for x: float in [-1.52, -0.1]:
		K.block(b, Transform3D(Basis(), Vector3(x, 0, 0.18)), Vector3(0.3, 0.3, 0.3), P.WHITE, 88)
		P.turned(b, Vector3(x, 0.3, 0.18), 0.0, _lion.bind(b, 90 + int(x * 5)))
		P.panel(b, Transform3D(Basis(), Vector3(x, 0, 0.36)), -0.05, 0.05, 0.14, 0.4, 0.0, P.WATER[4])
	# the garden: palms and lemons in tubs, a bench, towels
	T.palm(b, Vector3(2.5, 0, -0.98), 1.7, 130)
	T.palm(b, Vector3(2.48, 0, 0.36), 1.3, 160)
	T.palm(b, Vector3(2.42, 0, 0.98), 1.0, 190)
	for i in 4:
		K.lump(b, Vector3(2.8 - 0.1 * (i % 2), 0, -1.2 + i * 0.56), Vector3(0.24, 0.24 + 0.06 * (i % 2), 0.24), P.GREEN, 220 + i, null, 7, 2)
	for q: Array in [[2.1, 0.0], [1.62, 0.36]]:
		P.potted(b, Vector3(q[0], 0, q[1]), 1.1, false, 100 + int(q[1] * 8))
	K.block(b, Transform3D(Basis(), Vector3(1.94, 0, 1.24)), Vector3(0.7, 0.18, 0.2), T.MARBLE, 106)
	for i in 3:
		K.block(b, Transform3D(Basis(), Vector3(1.74 + i * 0.2, 0.18, 1.24)), Vector3(0.15, 0.08, 0.17), [P.WHITE, P.BLUE, K.RED][i], 108 + i)
	# dolphins of mosaic in the water, petals on it, warm air over it (user, 2026-12-25: "the next set of ... buildings")
	for q: Array in [[-1.66, 0.78, 1.0], [-0.72, 0.66, -1.0], [0.2, 0.8, 1.0]]:
		var at := Vector3(q[0], WATER, q[1])
		var s: float = q[2]
		P.face(b, [at + Vector3(-0.2 * s, 0, 0.02), at + Vector3(-0.02 * s, 0, -0.1), at + Vector3(0.19 * s, 0, -0.01), at + Vector3(0.0, 0, 0.05)], P.BLUE[1], Vector3.UP)
		P.face(b, [at + Vector3(-0.18 * s, 0, 0.02), at + Vector3(-0.31 * s, 0, -0.08), at + Vector3(-0.29 * s, 0, 0.1)], P.BLUE[1], Vector3.UP)
		P.face(b, [at + Vector3(-0.04 * s, 0, -0.08), at + Vector3(0.05 * s, 0, -0.07), at + Vector3(-0.05 * s, 0, -0.19)], P.BLUE[0], Vector3.UP)
	for i in 7:
		var at := Vector3(-2.2 + K.rnd(i, 300) * 2.8, WATER + 0.006, 0.42 + K.rnd(i, 301) * 0.6)
		P.face(b, [at + Vector3(-0.05, 0, 0), at + Vector3(0, 0, -0.05), at + Vector3(0.05, 0, 0), at + Vector3(0, 0, 0.05)], P.FLOWER[3], Vector3.UP)
	b.vent(Vector3(-0.72, 0.3, 0.72), "steam")
	# a striped cloth against the sun over a couch, flowers between the domes
	P.awning(b, 1.18, 1.98, 0.3, 0.86, 0.98, 0.8, P.BLUE[2], 310)
	K.block(b, Transform3D(Basis(), Vector3(1.58, 0, 0.64)), Vector3(0.62, 0.17, 0.26), K.WOOD, 320)
	K.block(b, Transform3D(Basis(), Vector3(1.58, 0.17, 0.64)), Vector3(0.6, 0.05, 0.24), K.RED, 321)
	K.block(b, Transform3D(Basis(), Vector3(1.34, 0.2, 0.64)), Vector3(0.13, 0.08, 0.22), P.WHITE, 322)
	for x: float in [-1.52, -0.1]:
		P.potted(b, Vector3(x - 0.34, 0, 0.12), 0.8, true, 326 + int(x * 3))
	P.amphora(b, Vector3(-2.76, 0, 0.12), Vector3.UP, 112)
	P.amphora(b, Vector3(-2.72, 0, 0.42), Vector3.UP, 116)
	T.logs(b, Vector3(-2.88, 0, -1.3), 2, 2, 120)
	b.spot = Vector3(0.74, 0, 0.1)


static func _lion(b: Models.Builder, salt: int) -> void:
	var c := K.GRAIN
	var m := K.mass(0.0, 0.42)
	K.beam(b, Vector3(0, 0.12, -0.12), Vector3(0, 0.2, 0.06), 0.14, c, salt, m)
	for x in [-1.0, 1.0]:
		K.beam(b, Vector3(x * 0.055, 0, 0.09), Vector3(x * 0.05, 0.16, 0.07), 0.055, c, salt + 1, m)
	K.lump(b, Vector3(0, 0.18, 0.09), Vector3(0.12, 0.22, 0.1), P.OCHRE, salt + 2, m, 7, 3)
	K.block(b, Transform3D(Basis(), Vector3(0, 0.22, 0.15)), Vector3(0.1, 0.1, 0.09), c, salt + 3, m)
