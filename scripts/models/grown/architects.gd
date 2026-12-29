extends RefCounted
## The architects' guild, 3x2: a round reading room under a dome in the middle, two low wings with columns running out
## from it at an angle, so the guild opens its arms round a floor of marble. On that floor a plan is drawn at full size,
## a giant compass standing on it; before it the wooden model of a temple on its table, and a crane at the side.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.7)
	var c := Vector3(0, 0, -0.78)
	K.cyl(b, c - Vector3(0, 0.2, 0), c + Vector3(0, 0.12, 0), 0.82, 0.78, P.FIELD, 10, null, 14, null, P.WHITE[3])
	K.cyl(b, c, c + Vector3(0, 1.14, 0), 0.66, 0.66, P.WHITE, 11, m, 14)
	K.cyl(b, c + Vector3(0, 1.14, 0), c + Vector3(0, 1.26, 0), 0.76, 0.76, T.MARBLE, 12, m, 14, null, T.MARBLE[3])
	K.lump(b, c + Vector3(0, 1.26, 0), Vector3(0.68, 0.56, 0.68), K.TILE, 13, K.mass(1.0, 1.9), 14, 4)
	K.cyl(b, c + Vector3(0, 1.76, 0), c + Vector3(0, 1.88, 0), 0.16, 0.14, T.MARBLE, 14, null, 9, null, K.HOLE)
	var f := Transform3D(Basis(), c + Vector3(0, 0, 0.67))
	P.panel(b, f, -0.18, 0.18, 0.1, 0.72, 0.01, K.HOLE)
	P.arch(b, f.translated_local(Vector3(0, 0, 0.02)), 0.0, 0.18, 0.24, 0.7, 0.98, m, 16)
	for s: float in [-1.0, 1.0]:
		P.column(b, c + Vector3(s * 0.34, 0.1, 0.72), 1.08, 20 + int(s))
		P.turned(b, Vector3(s * 1.36, 0, -0.62), -s * 0.34, _wing.bind(b, 24 if s > 0 else 54))
	# the drawing floor
	P.slabs(b, -1.1, 1.1, 0.1, 1.34, 0.02, false, 84)
	for q: Array in [[-0.7, 0.3, 0.7, 0.3], [-0.7, 1.1, 0.7, 1.1], [-0.7, 0.3, -0.7, 1.1], [0.7, 0.3, 0.7, 1.1], [-0.2, 0.3, -0.2, 1.1], [0.2, 0.3, 0.2, 1.1]]:
		var a := Vector3(q[0], 0.026, q[1])
		var e := Vector3(q[2], 0.026, q[3])
		var side := (e - a).cross(Vector3.UP).normalized() * 0.026
		P.face(b, [a - side, e - side, e + side, a + side], P.BLUE[1], Vector3.UP)
	K.beam(b, Vector3(-0.44, 0.03, 0.5), Vector3(-0.06, 1.06, 0.62), 0.075, T.BRONZE, 88)
	K.beam(b, Vector3(0.36, 0.03, 0.72), Vector3(-0.02, 1.06, 0.62), 0.075, T.BRONZE, 89)
	K.cyl(b, Vector3(-0.04, 1.04, 0.62), Vector3(-0.04, 1.18, 0.62), 0.07, 0.05, T.BRONZE, 90, null, 7, null, T.BRONZE[4])
	# the model on its table
	P.turned(b, Vector3(1.5, 0, 0.72), -0.16, _model.bind(b))
	# the crane, a drum hanging from it; capitals in a row
	P.turned(b, Vector3(-1.72, 0, 0.5), 0.3, func() -> void:
		T.tripod(b, 1.5, 0.4, 100)
		K.beam(b, Vector3(0, 1.24, 0), Vector3(0, 0.76, 0), 0.05, P.ROPE, 105)
		K.cyl(b, Vector3(0, 0.44, 0), Vector3(0, 0.74, 0), 0.19, 0.19, P.WHITE, 106, null, 10, P.WHITE[1], P.WHITE[4]))
	for i in 3:
		var at := Vector3(-1.9 + i * 0.38, 0, 1.22)
		K.cyl(b, at, at + Vector3(0, 0.16 + i * 0.03, 0), 0.1, 0.1 + i * 0.03, T.MARBLE, 108 + i, null, 8)
		K.block(b, Transform3D(Basis(), at + Vector3(0, 0.16 + i * 0.03, 0)), Vector3(0.3, 0.07, 0.3), T.MARBLE, 111 + i)
	# (user, 2026-12-25: "the next set of ... buildings") garlands round the round hall, a gilded ball on it; a scaffold with
	# a mason's basket at the right wing; plans in a basket, samples of coloured stone, a small marble muse
	for i in 5:
		var a0 := PI * (0.12 + i * 0.152)
		var a1 := PI * (0.12 + (i + 1) * 0.152)
		T.garland(b, c + Vector3(cos(a0) * 0.72, 1.12, sin(a0) * 0.72), c + Vector3(cos(a1) * 0.72, 1.12, sin(a1) * 0.72), 0.1, 200 + i * 10, 3)
	K.lump(b, c + Vector3(0, 1.88, 0), Vector3(0.1, 0.2, 0.1), T.BRONZE, 256, null, 8, 3)
	P.turned(b, Vector3(1.62, 0, -0.1), -0.34, func() -> void:
		for x: float in [-0.5, 0.0, 0.5]:
			for z: float in [-0.12, 0.14]:
				K.beam(b, Vector3(x, 0, z), Vector3(x, 1.2, z), 0.055, K.WOOD, 260)
		for z: float in [-0.12, 0.14]:
			K.beam(b, Vector3(-0.56, 0.72, z), Vector3(0.56, 0.72, z), 0.055, K.WOOD, 262)
		K.block(b, Transform3D(Basis(), Vector3(0, 0.74, 0.01)), Vector3(1.12, 0.05, 0.3), P.DECK, 264)
		P.basket(b, Vector3(0.28, 0.79, 0.0), 0.1, P.WHITE, 265)
		K.block(b, Transform3D(Basis(), Vector3(-0.24, 0.79, 0.0)), Vector3(0.26, 0.13, 0.18), P.WHITE, 268)
		P.ladder(b, Vector3(-0.32, 0, 0.42), Vector3(-0.32, 0.84, 0.16), 269, 4))
	K.drum(b, Vector3(0.98, 0, 1.22), 0.11, 0.14, 0.24, K.THATCH, 276, K.HOLE, 8)
	for i in 4:
		K.beam(b, Vector3(0.93 + i * 0.035, 0.1, 1.2 + 0.03 * (i % 2)), Vector3(0.86 + i * 0.08, 0.5 + 0.05 * (i % 2), 1.18), 0.06, [P.WHITE, P.BLUE, P.WHITE, K.SACK][i], 278 + i)
	for i in 4:
		K.block(b, Transform3D(Basis(), Vector3(-0.94 + (i % 2) * 0.2, 0, -0.02 + (i / 2) * 0.16)), Vector3(0.17, 0.09, 0.14), [P.BRICK, T.MARBLE, P.GREEN, P.BLUE][i], 284 + i)
	K.block(b, Transform3D(Basis(), Vector3(-2.1, 0, -0.02)), Vector3(0.32, 0.34, 0.32), P.WHITE, 290)
	T.statue(b, Vector3(-2.1, 0.34, -0.02), 0.74, T.MARBLE, P.OCHRE, 292)
	b.spot = Vector3(0.62, 0, 0.94)


## A low wing of columns, a wall with drawings behind them.
static func _wing(b: Models.Builder, salt: int) -> void:
	var m := K.mass(-0.3, 1.0)
	K.block(b, Transform3D(Basis(), Vector3(0, -0.2, 0)), Vector3(1.4, 0.3, 0.96), P.FIELD, salt, m)
	P.panel(b, Transform3D(Basis(), Vector3(-0.64, 0, -0.3)), 0.0, 1.28, 0.1, 0.92, 0.0, P.WHITE[2], Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(0.64, 0, -0.36)), 0.0, 1.28, 0.1, 0.92, 0.0, P.WHITE[2], Surf.PLASTER)
	for i in 2:
		P.panel(b, Transform3D(Basis(), Vector3(-0.44 + i * 0.5, 0, -0.29)), 0.0, 0.36, 0.36, 0.7, 0.0, K.SACK[4], Surf.PLASTER)
		P.panel(b, Transform3D(Basis(), Vector3(-0.44 + i * 0.5, 0, -0.28)), 0.08, 0.28, 0.44, 0.6, 0.0, P.BLUE[3])
	for i in 4:
		P.column(b, Vector3(-0.56 + i * 0.373, 0.1, 0.34), 0.84, salt + 5 + i)
	K.block(b, Transform3D(Basis(), Vector3(0, 0.92, 0)), Vector3(1.36, 0.1, 0.86), T.MARBLE, salt + 10, m)
	P.gable(b, -0.66, 0.66, -0.42, 0.42, 1.02, 0.28, "x", salt + 12, P.WHITE, K.TILE, 0.1, 3)


## A temple of pale wood, half its roof off.
static func _model(b: Models.Builder) -> void:
	T.table(b, 1.1, 0.72, 0.36, 92)
	K.block(b, Transform3D(Basis(), Vector3(0, 0.37, 0)), Vector3(0.9, 0.06, 0.56), P.BOX, 93)
	K.block(b, Transform3D(Basis(), Vector3(0, 0.43, 0)), Vector3(0.52, 0.26, 0.28), P.BOX, 94)
	for x: float in [-0.38, -0.13, 0.13, 0.38]:
		for z: float in [-0.22, 0.22]:
			K.beam(b, Vector3(x, 0.42, z), Vector3(x, 0.68, z), 0.06, [P.BOX[2], P.BOX[3], P.BOX[4], P.BOX[4], P.BOX[4]], 95)
	P.gable(b, -0.42, 0.02, -0.26, 0.26, 0.7, 0.17, "x", 96, P.BOX, P.BOX, 0.03, 2)
