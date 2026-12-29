extends RefCounted
## The dye works, 2x2: six round vats sunk in one stone platform like a box of paints, right in the middle; high over
## them, from masts at the corners, hang long lengths of cloth, so one walks and works under colour. The house is only a
## narrow drying tower in the corner.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var dyes := [T.PURPLE, K.RED, P.BLUE, [Color("8a4a5c"), Color("a85c70"), Color("c47488"), Color("d690a0"), Color("e0a8b4")]]
	var m := K.mass(-0.3, 2.0)
	var r: Array = P.room(b, -1.42, -0.62, -1.42, -0.7, 0.0, 1.3, m, 10)
	P.door(b, r[0][0], 0.3, 0.32, 0.58, 18, P.OCHRE)
	P.window(b, r[0][0], 0.56, 0.84, 0.2, 0.28, true, 19)
	P.window(b, r[2][0], 0.36, 0.84, 0.2, 0.28, true, 20)
	P.window(b, r[1][0], 0.4, 0.84, 0.2, 0.28, true, 21)
	for x: float in [-1.38, -0.66]:
		for z: float in [-1.38, -0.74]:
			K.beam(b, Vector3(x, 1.28, z), Vector3(x, 1.86, z), 0.08, K.WOOD, 22, m)
	K.block(b, Transform3D(Basis(), Vector3(-1.02, 1.28, -1.06)), Vector3(0.92, 0.06, 0.84), K.WOOD, 23, m)
	P.hip(b, -1.42, -0.62, -1.42, -0.7, 1.88, 0.34, 24, 0.14, 3)
	for i in 2:
		_length(b, Vector3(-1.3 + i * 0.34, 1.82, -0.68), 0.26, 0.66, dyes[i * 2], 50 + i)
	# the platform with its vats
	K.block(b, Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.24, -0.2, 0.42)), Vector3(2.0, 0.46, 1.3), P.WHITE, 56, K.mass(-0.4, 0.5))
	var cols := [T.PURPLE[2], K.RED[2], P.BLUE[2], Color("b85c84"), K.GRAIN[3], T.PURPLE[0]]
	for i in 6:
		var at := Vector3(-0.42 + (i % 3) * 0.66 + (i / 3) * 0.02, 0.26, 0.12 + (i / 3) * 0.62)
		K.cyl(b, at, at + Vector3(0, 0.1, 0), 0.29, 0.27, P.BRICK, 60 + i, null, 11, null, P.BRICK[4])
		K.face_round(b, at + Vector3(0, 0.105, 0), Vector3.UP, 0.225, cols[i], 66 + i, 11)
	K.beam(b, Vector3(0.18, 0.34, 0.1), Vector3(0.44, 0.96, -0.12), 0.05, K.WOOD, 74)
	P.stairs(b, Vector3(-0.94, 0, 0.62), Vector3(1, 0, 0), 0.26, 0.26, 0.42, 2, 75)
	# the masts and the cloth
	for q: Array in [[-0.4, -1.3], [1.42, -1.3], [1.42, 1.3], [-0.42, -0.4]]:
		if q[1] > -0.5 and q[0] < 0.0:
			continue
		K.beam(b, Vector3(q[0], -0.1, q[1]), Vector3(q[0], 1.98, q[1]), 0.09, K.WOOD, 78, m)
	K.beam(b, Vector3(-0.44, 1.94, -1.3), Vector3(1.46, 1.94, -1.3), 0.07, K.WOOD, 80, m)
	K.beam(b, Vector3(1.42, 1.94, -1.34), Vector3(1.42, 1.94, 1.34), 0.07, K.WOOD, 81, m)
	for i in 4:
		_length(b, Vector3(-0.3 + i * 0.42, 1.92, -1.29), 0.34, 1.2 - 0.12 * (i % 3), dyes[i], 84 + i)
	for i in 4:
		P.turned(b, Vector3(1.42, 1.92, -0.94 + i * 0.56), PI / 2, _length.bind(b, Vector3(-0.2, 0, 0), 0.4, 1.1 - 0.14 * ((i + 1) % 3), dyes[(i + 2) % 4], 90 + i))
	# shells, bolts of cloth, white wool waiting
	K.heap(b, Vector3(-1.18, 0, -0.14), 0.24, 0.18, P.WHITE, 98)
	P.turned(b, Vector3(-1.2, 0, 1.0), 0.2, func() -> void: T.table(b, 0.6, 0.34, 0.32, 100))
	for i in 3:
		K.cyl(b, Vector3(-1.36 + i * 0.17, 0.4, 0.86), Vector3(-1.32 + i * 0.17, 0.4, 1.14), 0.075, 0.075, dyes[i] if i else P.WHITE, 104 + i, null, 7, P.WHITE[3], P.WHITE[3])
	P.basket(b, Vector3(-0.62, 0, 1.32), 0.17, P.WHITE, 108)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 3:  # raw wool that waits for its colour, and what has had it
		P.basket(b, Vector3(-0.06 + i * 0.36, 0, -0.62), 0.14, [T.WOOL, K.RED, P.BLUE][i], 500 + i * 4)
	T.sacks(b, Vector3(0.56, 0, -0.98), 2, 514, T.WOOL)
	P.amphora(b, Vector3(0.1, 0, 1.4), Vector3.UP, 518)
	P.amphora(b, Vector3(0.34, 0, 1.44), Vector3.UP, 523)
	b.spot = Vector3(-0.92, 0, 0.36)


## A length of cloth hanging from a pole, seen from both sides.
static func _length(b: Models.Builder, top: Vector3, w: float, h: float, dye: Array, salt: int) -> void:
	var n := maxi(2, roundi(w / 0.13))
	for i in n:
		var x0 := w * i / n
		var x1 := w * (i + 1) / n
		var z0 := 0.03 * (1 if i % 2 else -1)
		var z1 := -z0
		for s: float in [1.0, -1.0]:
			for k in 2:
				P.face(b, [top + Vector3(x0, -h * k * 0.5, z0 * k + 0.008 * s), top + Vector3(x1, -h * k * 0.5, z1 * k + 0.008 * s), top + Vector3(x1, -h * (k + 1) * 0.5, z1 * (k + 1) + 0.008 * s), top + Vector3(x0, -h * (k + 1) * 0.5, z0 * (k + 1) + 0.008 * s)], dye[clampi(3 - k + (i + salt) % 2, 0, 4)], Vector3(0.3 if i % 2 else -0.3, 0.2, s), Surf.PLASTER)
