extends RefCounted
## The bakery, 2x2, after the user's references/bakery.jpg: the coral upper floor over a pale ground floor with an arched
## gate, the tall chimney with its little tiled hat, and beside it, under a roof of wooden shingles, the oven with its
## glowing mouth. In front loaves for sale, wood for the fire, an oleander in flower; a cypress behind.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Trees := preload("res://scripts/trees.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var x0 := -0.38
	var x1 := 1.4
	var z0 := -1.4
	var z1 := -0.3
	var mid := 0.95
	var hi := 1.86
	var m := K.mass(-0.3, 2.0)
	var s: Array = P.room(b, x0, x1, z0, z1, 0.0, mid, m, 10)
	var u: Array = P.room(b, x0 - 0.03, x1 + 0.03, z0 - 0.02, z1 + 0.05, mid, hi, m, 30, T.ROSE, 0.0)
	P.face(b, [Vector3(x0, mid, z1), Vector3(x1, mid, z1), Vector3(x1, mid, z1 + 0.05), Vector3(x0, mid, z1 + 0.05)], K.WOOD[0], Vector3.DOWN)
	K.beam(b, Vector3(x0 - 0.05, mid, z1 + 0.06), Vector3(x1 + 0.05, mid, z1 + 0.06), 0.08, K.WOOD, 48, m)
	P.gable(b, x0 - 0.03, x1 + 0.03, z0, z1 + 0.05, hi, 0.5, "x", 50, T.ROSE)
	var f: Transform3D = s[0][0]
	P.panel(b, f, 0.42, 0.98, 0.0, 0.52, 0.03, K.WOOD[2], PixelArt.Surf.BOARDS)
	P.panel(b, f, 0.69, 0.72, 0.0, 0.72, 0.035, K.WOOD[0])
	P.arch(b, f.translated_local(Vector3(0, 0, 0.035)), 0.7, 0.28, 0.28, 0.5, 0.85, m, 60)
	P.window(b, f, 1.42, 0.4, 0.22, 0.3, false, 1)
	for x: float in [0.36, 0.94, 1.52]:
		P.window(b, u[0][0], x, mid + 0.26, 0.24, 0.38, true, 1)
	for q: Array in [[1, 0.5], [1, 1.3], [3, 0.55]]:
		P.window(b, u[q[0]][0], q[1], mid + 0.26, 0.24, 0.38, true, 1)
		P.window(b, s[q[0]][0], q[1], 0.42, 0.2, 0.28, false, 1)
	# the chimney: stone below, plaster above, a tiled hat on four stubs
	var c := Vector3(-0.62, 0, -1.02)
	K.block(b, Transform3D(Basis(), c - Vector3(0, 0.3, 0)), Vector3(0.46, 1.5, 0.46), P.FIELD, 80, m, 0.15)
	K.block(b, Transform3D(Basis(), c + Vector3(0, 1.2, 0)), Vector3(0.34, 1.12, 0.34), P.WHITE, 82, K.mass(0.6, 2.4), 0.1)
	K.block(b, Transform3D(Basis(), c + Vector3(0, 2.1, 0)), Vector3(0.42, 0.08, 0.42), P.BRICK, 83, K.mass(1.6, 2.4))
	K.block(b, Transform3D(Basis(), c + Vector3(0, 2.32, 0)), Vector3(0.24, 0.14, 0.24), [K.HOLE, K.HOLE], 84)
	for i in 4:
		var q := [Vector3(-0.25, 2.44, 0.25), Vector3(0.25, 2.44, 0.25), Vector3(0.25, 2.44, -0.25), Vector3(-0.25, 2.44, -0.25)]
		P.slope(b, c + q[i], c + q[(i + 1) % 4], c + Vector3(0, 2.68, 0), c + Vector3(0, 2.68, 0), 2, K.mass(2.2, 2.8), 85 + i * 5)
	b.vent(c + Vector3(0, 2.62, 0))
	# the oven under its shingle roof
	P.lean(b, -1.52, -0.34, -1.02, 0.12, 1.36, 1.02, 110, K.BARK, 5)
	for x: float in [-1.44, -0.5]:
		K.beam(b, Vector3(x, 0, 0.04), Vector3(x, 0.98, 0.04), 0.1, K.WOOD, 115, m)
	K.beam(b, Vector3(-1.5, 0.95, 0.04), Vector3(-0.42, 0.95, 0.04), 0.1, K.WOOD, 116, m)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(-0.8, 0, -1.0)), 0.0, 0.7, -0.3, 1.26, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-1.5, 0, -1.0)), 0.0, 0.6, -0.3, 1.1, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	var o := Vector3(-0.98, 0, -0.36)
	K.block(b, Transform3D(Basis(), o - Vector3(0, 0.1, 0)), Vector3(0.86, 0.42, 0.62), P.FIELD, 120, K.mass(-0.3, 0.7), 0.2)
	K.lump(b, o + Vector3(0, 0.32, 0), Vector3(0.4, 0.44, 0.3), P.BRICK, 124, K.mass(0.0, 0.8), 10, 3)
	var front := Transform3D(Basis(), o + Vector3(0, 0, 0.3))
	P.arch(b, front.translated_local(Vector3(0, 0, 0.02)), 0.0, 0.18, 0.2, 0.44, 0.66, K.mass(0, 0.8), 130)
	P.panel(b, front, -0.18, 0.18, 0.3, 0.6, 0.03, K.GLOW[2])
	P.panel(b, front, -0.13, 0.13, 0.3, 0.46, 0.04, K.GLOW[4])
	T.logs(b, Vector3(-1.18, 0, 0.4), 4, 2, 140)
	# loaves for sale
	P.turned(b, Vector3(0.78, 0, 0.62), 0.1, func() -> void:
		T.table(b, 1.05, 0.42, 0.36, 150)
		for i in 5:
			K.lump(b, Vector3(-0.4 + i * 0.2, 0.36, -0.08), Vector3(0.095, 0.11, 0.09), T.LOAF, 155 + i, null, 7, 2)
			K.lump(b, Vector3(-0.35 + i * 0.18, 0.36, 0.11), Vector3(0.09, 0.09, 0.07), T.LOAF.slice(1), 160 + i, null, 6, 2))
	# flour in sacks by the gate, bread in baskets, flowers upstairs, a sign with a golden loaf
	for i in 3:
		K.lump(b, Vector3(0.02 + (i % 2) * 0.23, 0.18 if i == 2 else 0.0, -0.08 + 0.1 * (i % 2)), Vector3(0.15, 0.21, 0.13), K.SACK if i != 1 else P.WHITE, 170 + i, null, 7, 3)
	P.basket(b, Vector3(1.26, 0, 0.06), 0.16, T.LOAF, 174)
	P.basket(b, Vector3(0.98, 0, -0.02), 0.13, T.LOAF.slice(1), 178)
	for x: float in [0.36, 1.52]:
		P.sill(b, u[0][0], x, mid + 0.26, 0.24, 182 + int(x * 3))
	K.beam(b, f * Vector3(0.18, 0.9, 0.0), f * Vector3(0.18, 0.9, 0.5), 0.055, K.WOOD, 190)
	P.turned(b, f * Vector3(0.18, 0.6, 0.34), 0.45, func() -> void:
		K.block(b, Transform3D(), Vector3(0.36, 0.28, 0.05), K.WOOD, 191)
		K.lump(b, Vector3(0, 0.07, 0.03), Vector3(0.13, 0.13, 0.05), T.LOAF.slice(1), 192, null, 8, 3))
	Trees.into(b, "almond", 0, Vector3(1.32, 0, 1.14), 0.72, Color(1.0, 0.62, 0.72))
	Trees.into(b, "cypress", 0, Vector3(-1.3, 0, -1.32), 2.2)
	b.spot = Vector3(-0.45, 0, 0.62)
