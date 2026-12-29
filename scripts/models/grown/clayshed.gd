extends RefCounted
## The clay pit, 2x2: broad steps cut into a bank of red earth at the back right, wet clay shining at their foot, a long
## pole on a fork that lifts the bucket out. Left a small shed; in front bricks and balls of clay drying in rows.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	# the bank, three steps round the pit, higher to the back
	var red := T.RED_EARTH
	for q: Array in [[0.76, -1.24, 1.5, 0.5, 0.74, 0.02], [0.86, -0.82, 1.26, 0.44, 0.46, -0.04], [0.94, -0.44, 1.08, 0.4, 0.22, 0.03]]:
		K.block(b, Transform3D(Basis(Vector3.UP, q[5]), Vector3(q[0], -0.2, q[1])), Vector3(q[2], q[4] + 0.2, q[3]), red, 10 + int(q[4] * 30), K.mass(-0.3, 0.9), 0.3)
	for i in 5:
		K.rock(b, Vector3(0.12 + i * 0.32, 0.72 if i % 2 == 0 else 0.7, -1.3), Vector3(0.15, 0.12, 0.13), 20 + i, red)
	K.block(b, Transform3D(Basis(Vector3.UP, 0.1), Vector3(1.42, -0.2, -0.16)), Vector3(0.3, 0.52, 0.6), red, 26, K.mass(-0.3, 0.9), 0.3)
	# the wet clay
	P.face(b, [Vector3(0.38, 0.025, -0.2), Vector3(1.26, 0.025, -0.24), Vector3(1.34, 0.025, 0.24), Vector3(0.86, 0.025, 0.38), Vector3(0.38, 0.025, -0.2)].slice(0, 4), Color("7a3c2a"), Vector3.UP, PixelArt.Surf.PLASTER)
	P.face(b, [Vector3(0.62, 0.035, -0.1), Vector3(1.0, 0.035, -0.1), Vector3(1.0, 0.035, -0.03), Vector3(0.62, 0.035, -0.03)], Color("c68a72"), Vector3.UP, PixelArt.Surf.PLAIN)
	# the hoist: a fork, the long pole, a stone at one end, the bucket at the other
	var fork := Vector3(0.12, 0, 0.12)
	var m := K.mass(-0.2, 1.6)
	K.beam(b, fork, fork + Vector3(0, 1.02, 0), 0.12, K.WOOD, 30, m)
	for s in [-1.0, 1.0]:
		K.beam(b, fork + Vector3(0, 0.95, 0), fork + Vector3(0, 1.22, s * 0.12), 0.08, K.WOOD, 31, m)
	K.beam(b, fork + Vector3(-0.68, 0.72, 0.02), fork + Vector3(0.86, 1.56, -0.02), 0.09, K.WOOD, 33, m)
	K.rock(b, fork + Vector3(-0.68, 0.54, 0.02), Vector3(0.17, 0.2, 0.16), 34, P.FIELD)
	K.beam(b, fork + Vector3(0.84, 1.54, 0), fork + Vector3(0.84, 0.5, 0), 0.05, P.ROPE, 35, m)
	K.drum(b, fork + Vector3(0.84, 0.28, 0), 0.1, 0.13, 0.2, K.WOOD, 36, red[2], 8)
	# the shed
	var s: Array = P.room(b, -1.42, -0.48, -1.4, -0.66, 0.0, 0.9, m, 40)
	P.gable(b, -1.42, -0.48, -1.4, -0.66, 0.9, 0.36, "x", 60)
	P.door(b, s[0][0], 0.5, 0.36, 0.62, 65, K.WOOD, true)
	P.window(b, s[1][0], 0.47, 0.42, 0.2, 0.26, true, 1)
	P.window(b, s[2][0], 0.37, 0.42, 0.2, 0.26, true, 1)
	# bricks drying, balls of clay on a board
	for r in 3:
		for i in 4:
			K.block(b, Transform3D(Basis(Vector3.UP, 0.05), Vector3(-1.3 + i * 0.26, 0, 0.7 + r * 0.27)), Vector3(0.19, 0.11, 0.13), red.slice(1), 70 + i + r * 5, K.mass(-0.2, 0.2), 0.3)
	P.turned(b, Vector3(-1.02, 0, -0.02), 0.06, func() -> void: T.table(b, 0.8, 0.34, 0.3, 90))
	for i in 5:
		K.lump(b, Vector3(-1.32 + i * 0.15, 0.3, -0.02), Vector3(0.075, 0.12, 0.075), red.slice(1), 95 + i, null, 6, 2)
	# a barrow, loaded
	P.turned(b, Vector3(0.82, 0, 1.05), -0.9, func() -> void:
		K.block(b, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.18, 0)), Vector3(0.34, 0.12, 0.5), K.WOOD, 100, K.mass(-0.1, 0.4))
		K.cyl(b, Vector3(-0.03, 0.12, 0.34), Vector3(0.03, 0.12, 0.34), 0.12, 0.12, K.BARK, 101, null, 8, K.WOOD[3], K.WOOD[3])
		for e in [-1.0, 1.0]:
			K.beam(b, Vector3(e * 0.14, 0.22, -0.2), Vector3(e * 0.16, 0.26, -0.55), 0.05, K.WOOD, 102)
		K.lump(b, Vector3(0, 0.28, 0), Vector3(0.17, 0.16, 0.24), red, 104))
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.stack(b, Vector3(0.02, 0, 1.16), 4, 3, Vector3(0.14, 0.085, 0.24), P.BRICK, 500)
	P.pithos(b, Vector3(-1.32, 0, 0.42), 0.46, 0.04, false, 515)
	K.heap(b, Vector3(-0.6, 0, 0.5), 0.22, 0.18, T.RED_EARTH, 522)
	b.spot = Vector3(0.62, 0.02, 0.5)
