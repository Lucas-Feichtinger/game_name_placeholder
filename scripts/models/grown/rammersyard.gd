extends RefCounted
## The rammer's yard, 2x2: a wall of rammed earth grows right across the plot in a bend, striped layer on layer. At its low
## end it still stands between boards and bamboo posts, two men on it pounding; finished blocks lie under straw mats.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	# the finished part, then lower and lower to where they work
	E.rammed(b, Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.88, 0, -1.12)), Vector3(1.1, 1.24, 0.4), 1)
	E.rammed(b, Transform3D(Basis(Vector3.UP, -0.1), Vector3(0.1, 0, -1.08)), Vector3(0.92, 0.94, 0.4), 12)
	E.rammed(b, Transform3D(Basis(Vector3.UP, -0.62), Vector3(0.82, 0, -0.62)), Vector3(0.88, 0.5, 0.42), 20)
	E.roof(b, Vector3(-0.88, 1.3, -1.12), Vector2(0.64, 0.38), Vector2(0.6, 0.0), 0.2, 0.9, 0.0, 0.08, E.STRAW, Surf.THATCH, 26, 4, 1)  # a cap of straw against the rain
	_frame(b)
	for i in 5:  # blocks set out to dry, some under mats
		var at: Vector3 = [Vector3(-1.2, 0, 0.2), Vector3(-0.72, 0, 0.16), Vector3(-0.98, 0.3, 0.18), Vector3(-1.2, 0, 0.72), Vector3(-0.7, 0, 0.74)][i]
		E.rammed(b, Transform3D(Basis(Vector3.UP, 0.08 * (i % 3 - 1)), at), Vector3(0.42, 0.29, 0.34), 60 + i * 3, 0.1)
	P.face(b, [Vector3(-1.46, 0.32, 0.52), Vector3(-0.44, 0.32, 0.52), Vector3(-0.42, 0.3, 0.96), Vector3(-1.48, 0.3, 0.96)], E.STRAW[3], Vector3.UP, Surf.THATCH)
	K.heap(b, Vector3(-0.02, 0, 0.92), 0.4, 0.3, E.RAMMED[0], 80)
	P.basket(b, Vector3(-0.4, 0, 1.32), 0.16, E.RAMMED[1], 82)
	for i in 4:
		E.cane(b, Vector3(-1.44, 0.06 + 0.1 * (i / 2), 1.24 + 0.14 * (i % 2)), Vector3(-0.72, 0.06 + 0.1 * (i / 2), 1.24 + 0.14 * (i % 2)), 0.055, E.DRY, 86 + i, 2)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	E.banner(b, Vector3(1.0, 0, -1.34), 1.3, [K.RED[1], K.RED[2], K.RED[3]], 500)
	T.stack(b, Vector3(-0.98, 0, -0.44), 4, 2, Vector3(0.2, 0.11, 0.22), E.RAMMED[0], 506)
	T.dog(b, Vector3(0.12, 0, -0.3), 0.3, T.LOAF, 516)
	E.stone_lantern(b, Vector3(1.36, 0, 1.42), 522)
	b.spot = Vector3(0.36, 0, 0.42)


## Boards between posts, loam in them, two men with rammers.
static func _frame(b: Models.Builder) -> void:
	P.turned(b, Vector3(1.0, 0, 0.42), PI / 2.0 - 0.1, func() -> void:
		E.rammed(b, Transform3D(), Vector3(1.24, 0.34, 0.36), 30)
		for z: float in [-0.24, 0.24]:
			for y: float in [0.04, 0.22, 0.4]:
				K.block(b, Transform3D(Basis(), Vector3(0, y, z)), Vector3(1.4, 0.16, 0.06), K.WOOD, 40 + int(y * 10), K.mass(-0.1, 0.8))
			for x: float in [-0.52, 0.0, 0.52]:
				E.cane(b, Vector3(x, 0, z * 1.35), Vector3(x, 0.86, z * 1.35), 0.05, E.DRY, 44, 2)
		for x: float in [-0.52, 0.0, 0.52]:
			K.beam(b, Vector3(x, 0.78, -0.34), Vector3(x, 0.78, 0.34), 0.045, P.ROPE, 48))
	for i in 2:
		var at := Vector3(0.98 + 0.04 * i, 0.36, 0.72 - i * 0.62)
		P.turned(b, at, -1.4 + i * 0.5, func() -> void:
			E.person(b, [Color("5a6e80"), Color("6e8494"), Color("8aa0ac")] if i else [Color("8c5a3a"), Color("a87048"), Color("be8a60")], [Vector3(-0.03, 0.34 + 0.1 * i, 0.16), Vector3(0.03, 0.42 + 0.1 * i, 0.16)], 50 + i * 6)
			K.beam(b, Vector3(0, 0.02 + 0.12 * i, 0.16), Vector3(0, 0.6 + 0.12 * i, 0.16), 0.045, K.WOOD, 56)
			K.block(b, Transform3D(Basis(), Vector3(0, 0.0 + 0.12 * i, 0.16)), Vector3(0.15, 0.13, 0.15), K.BARK, 57))
