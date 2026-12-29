extends RefCounted
## The armourer, 2x2: the finished armour is the front of the house. A stepped stand of bronze runs across the plot like
## the benches of a theatre, two rows of cuirasses and crested helmets on it; the smith works above and behind them on a
## terrace at the forge, under a roof on two columns, and a great shield is being painted at the side.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.8)
	K.block(b, Transform3D(Basis(), Vector3(0, -0.2, -0.78)), Vector3(2.94, 0.5, 1.4), P.FIELD, 10, K.mass(-0.3, 0.5), 0.3)
	P.face(b, [Vector3(-1.44, 0.306, -1.44), Vector3(1.44, 0.306, -1.44), Vector3(1.44, 0.306, -0.1), Vector3(-1.44, 0.306, -0.1)], P.SLAB[3], Vector3.UP, Surf.PLASTER)
	# the forge, a cube of stone, a fat chimney
	var r: Array = P.room(b, -1.38, -0.42, -1.4, -0.56, 0.3, 1.24, m, 12, P.FIELD, 0.0)
	P.panel(b, r[0][0], 0.2, 0.76, 0.3, 0.86, 0.02, K.HOLE)
	P.panel(b, r[0][0], 0.28, 0.68, 0.36, 0.56, 0.03, K.GLOW[2])
	P.panel(b, r[0][0], 0.36, 0.6, 0.38, 0.48, 0.04, K.GLOW[4])
	P.arch(b, r[0][0].translated_local(Vector3(0, 0, 0.045)), 0.48, 0.28, 0.34, 0.8, 1.14, m, 14)
	P.window(b, r[2][0], 0.42, 0.72, 0.22, 0.26, true, 16)
	P.hip(b, -1.38, -0.42, -1.4, -0.56, 1.24, 0.4, 18, 0.14, 3)
	K.block(b, Transform3D(Basis(), Vector3(-1.1, 1.2, -1.12)), Vector3(0.34, 0.86, 0.34), P.BRICK, 40, m)
	K.block(b, Transform3D(Basis(), Vector3(-1.1, 2.06, -1.12)), Vector3(0.42, 0.08, 0.42), P.WHITE, 41)
	b.vent(Vector3(-1.1, 2.16, -1.12), "coal")
	# the porch over the bench
	for x: float in [0.0, 1.32]:
		P.column(b, Vector3(x, 0.3, -0.34), 0.94, 44 + int(x))
		K.beam(b, Vector3(x, 0.3, -1.3), Vector3(x, 1.24, -1.3), 0.11, K.WOOD, 48, m)
	P.panel(b, Transform3D(Basis(), Vector3(-0.42, 0, -1.34)), 0.0, 1.84, 0.3, 1.24, 0.0, P.WHITE[2], Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(1.42, 0, -1.38)), 0.0, 1.84, 0.3, 1.24, 0.0, P.WHITE[2], Surf.PLASTER)
	K.beam(b, Vector3(-0.34, 1.26, -0.34), Vector3(1.42, 1.26, -0.34), 0.11, K.WOOD, 50, m)
	P.lean(b, -0.36, 1.5, -1.46, -0.16, 1.66, 1.28, 52)
	P.face(b, [Vector3(1.42, 1.2, -1.38), Vector3(1.42, 1.2, -0.3), Vector3(1.42, 1.56, -1.38)], P.WHITE[2], Vector3.RIGHT, Surf.PLASTER)
	T.anvil(b, Vector3(0.42, 0.3, -0.7), 56)
	T.shield(b, Vector3(0.94, 0.86, -1.3), Vector3(0, 0, 1), 0.23, P.BLUE, T.BRONZE[4], 60)
	T.shield(b, Vector3(0.36, 0.9, -1.3), Vector3(0, 0, 1), 0.2, K.RED, P.WHITE[4], 64)
	P.barrel(b, Vector3(1.18, 0.3, -0.86), 68)
	P.stairs(b, Vector3(1.24, 0, 0.18), Vector3(0, 0, -1), 0.34, 0.3, 0.42, 3, 70)
	# the stand
	K.block(b, Transform3D(Basis(), Vector3(-0.36, 0, 0.16)), Vector3(2.0, 0.3, 0.4), K.WOOD, 74)
	K.block(b, Transform3D(Basis(), Vector3(-0.36, 0, 0.56)), Vector3(2.0, 0.12, 0.42), K.WOOD, 75)
	var crests := [K.RED, P.BLUE, K.RED, T.BLACK, K.RED, P.WHITE]
	for i in 6:
		var back := i < 3
		T.panoply(b, Vector3(-1.04 + (i % 3) * 0.66 + (0.0 if back else 0.12), 0.3 if back else 0.12, 0.14 if back else 0.58), crests[i], 80 + i * 6)
	# the great shield on its frame, half painted
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(1.12 + s * 0.3, 0, 1.12), Vector3(1.12 + s * 0.06, 0.98, 0.84), 0.07, K.WOOD, 130)
	T.shield(b, Vector3(1.12, 0.52, 1.04), Vector3(0, 0.3, 1), 0.44, K.RED, T.BRONZE[4], 132)
	for i in 3:
		T.vat(b, Vector3(0.5 + i * 0.2, 0, 1.36), 0.08, 0.09, K.CLAY, [K.RED[2], T.BLACK[1], P.WHITE[4]][i], 140 + i, 6)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	K.block(b, Transform3D(Basis(), Vector3(-0.92, 0, 1.18)), Vector3(1.0, 0.24, 0.24), K.WOOD, 500)  # helmets, freshly crested
	for i in 4:
		K.lump(b, Vector3(-1.28 + i * 0.24, 0.24, 1.18), Vector3(0.085, 0.16, 0.085), T.BRONZE, 502 + i, null, 7, 3)
		K.block(b, Transform3D(Basis(), Vector3(-1.28 + i * 0.24, 0.38, 1.18)), Vector3(0.05, 0.07, 0.2), [K.RED, P.BLUE, K.RED, P.WHITE][i], 508 + i)
	T.brazier(b, Vector3(1.38, 0, 0.46), 0.44, 514)
	b.spot = Vector3(0.62, 0, 1.0)
