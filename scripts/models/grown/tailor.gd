extends RefCounted
## The tailor, 2x2: a two-floor house with a shop below, two dressed figures at its door; beside it the cutting table
## under a tiled porch; in the yard clothes of every dye on a line.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var hi := 1.86
	var m := K.mass(-0.3, 2.0)
	var s: Array = P.fine_room(b, -1.4, 0.12, -1.4, -0.34, hi, m, 10, P.OCHRE)
	P.gable(b, -1.4, 0.12, -1.4, -0.34, hi, 0.46, "z", 30)
	var f: Transform3D = s[0][0]
	P.panel(b, f, 0.0, 1.52, 0.98, 1.06, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	for x: float in [0.42, 1.1]:
		P.window(b, f, x, 1.2, 0.24, 0.4, true, 1)
	P.panel(b, f, 0.56, 0.96, 0.0, 0.62, 0.03, P.BLUE[2], PixelArt.Surf.BOARDS)
	P.arch(b, f.translated_local(Vector3(0, 0, 0.035)), 0.76, 0.2, 0.2, 0.58, 0.82, m, 50)
	for q: Array in [[1, 0.42], [1, 1.1], [2, 0.53], [3, 0.4]]:
		P.window(b, s[q[0]][0], q[1], 1.2, 0.22, 0.38, true, 1)
	P.window(b, s[2][0], 0.53, 0.46, 0.22, 0.3, true, 1)
	# the two figures by the door, dressed
	for q: Array in [[-1.16, K.RED], [-0.12, P.BLUE]]:
		var at := Vector3(q[0], 0, -0.06)
		K.drum(b, at, 0.12, 0.1, 0.06, K.WOOD, 60, K.WOOD[3], 7)
		K.beam(b, at, at + Vector3(0, 0.86, 0), 0.06, K.WOOD, 61)
		T.chiton(b, at + Vector3(0, 0.74, 0.02), q[1], 62, 1.15)
		K.lump(b, at + Vector3(0, 0.76, 0), Vector3(0.07, 0.15, 0.07), K.WOOD, 63, null, 6, 2)
	# the porch with the cutting table
	P.lean(b, 0.16, 1.5, -1.3, -0.24, 1.3, 1.0, 70, K.TILE, 4)
	P.panel(b, Transform3D(Basis(), Vector3(0.14, 0, -1.22)), 0.0, 1.32, -0.3, 1.2, 0.0, P.WHITE[1], PixelArt.Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(1.46, 0, -1.26)), 0.0, 1.32, -0.3, 1.22, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	for x: float in [0.32, 0.88, 1.44]:
		P.column(b, Vector3(x, 0, -0.34), 0.94, 80 + int(x * 5))
	P.turned(b, Vector3(0.88, 0, -0.62), 0.0, func() -> void: T.table(b, 1.0, 0.36, 0.42, 90))
	P.face(b, [Vector3(0.5, 0.43, -0.76), Vector3(1.0, 0.43, -0.76), Vector3(1.0, 0.43, -0.48), Vector3(0.5, 0.43, -0.48)], P.BLUE[3], Vector3.UP, PixelArt.Surf.PLASTER)
	P.face(b, [Vector3(0.5, 0.43, -0.43), Vector3(0.78, 0.43, -0.43), Vector3(0.78, 0.16, -0.41), Vector3(0.5, 0.16, -0.41)], P.BLUE[2], Vector3.BACK, PixelArt.Surf.PLASTER)
	for i in 3:  # bolts of cloth at its end
		K.cyl(b, Vector3(1.24, 0.48 + (0.12 if i == 2 else 0.0), -0.72 + (i % 2) * 0.14 + (0.07 if i == 2 else 0.0)), Vector3(1.5, 0.48 + (0.12 if i == 2 else 0.0), -0.72 + (i % 2) * 0.14 + (0.07 if i == 2 else 0.0)), 0.065, 0.065, [K.RED, P.OCHRE, P.WHITE][i], 95 + i, null, 7, P.WHITE[3], P.WHITE[3])
	# clothes on a line across the yard
	for x: float in [-1.1, 0.22, 1.42]:
		K.beam(b, Vector3(x, 0, 0.86), Vector3(x, 1.02, 0.86), 0.07, K.WOOD, 110, K.mass(-0.2, 1.1))
	var dyes := [P.OCHRE, K.RED, P.WHITE, P.BLUE, K.RED, [P.GREEN[0], P.GREEN[1], P.GREEN[2], P.GREEN[2], P.GREEN[3]]]
	for i in 2:
		P.rope(b, Vector3(-1.1 + i * 1.32, 0.98, 0.86), Vector3(0.22 + i * 1.2, 0.98, 0.86), 0.06, 112 + i, 4)
		for k in 3:
			T.chiton(b, Vector3(-0.86 + i * 1.28 + k * 0.4, 0.92, 0.86), dyes[i * 3 + k], 115, 0.92)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 5:  # bolts of cloth on a low bench
		K.cyl(b, Vector3(-1.42 + (i % 3) * 0.17 + (i / 3) * 0.085, 0.24 + (i / 3) * 0.15, 0.42), Vector3(-1.42 + (i % 3) * 0.17 + (i / 3) * 0.085, 0.24 + (i / 3) * 0.15, 0.86), 0.085, 0.085, [K.RED, P.WHITE, P.BLUE, P.OCHRE, P.GREEN][i], 500 + i, null, 7, P.WHITE[4], P.WHITE[4])
	K.block(b, Transform3D(Basis(), Vector3(-1.25, 0, 0.64)), Vector3(0.56, 0.15, 0.48), K.WOOD, 506)
	K.beam(b, Vector3(-0.62, 0, 0.6), Vector3(-0.62, 0.7, 0.6), 0.06, K.WOOD, 508)  # a dress on its stand
	T.chiton(b, Vector3(-0.62, 0.74, 0.62), T.PURPLE, 510, 1.0)
	P.potted(b, Vector3(1.4, 0, 1.38), 0.9, true, 512)
	b.spot = Vector3(0.6, 0, 0.1)
