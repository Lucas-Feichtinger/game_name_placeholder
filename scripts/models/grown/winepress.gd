extends RefCounted
## The winepress, 2x2: the lever press is the building. A tree trunk almost as long as the plot is hinged in a pier of
## stone, squeezes the sacks under its own small roof and is drawn down by a boulder at its far end. Juice runs into a
## basin in front, from there into jars sunk in the ground; behind lies the mound of the cellar.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.5)
	K.block(b, Transform3D(Basis(), Vector3(-1.28, -0.2, -0.36)), Vector3(0.42, 1.3, 0.62), P.FIELD, 10, m, 0.3)
	K.block(b, Transform3D(Basis(), Vector3(-1.28, 1.1, -0.36)), Vector3(0.5, 0.08, 0.7), P.WHITE, 11, m)
	K.cyl(b, Vector3(-1.2, 0.86, -0.36), Vector3(1.3, 0.72, -0.24), 0.15, 0.11, K.BARK, 12, K.mass(0.2, 1.1), 7, K.WOOD[4], K.WOOD[4], 0.4)
	# under the roof: the bed of the press, sacks of grapes with boards between, purple where they weep
	K.cyl(b, Vector3(-0.62, 0, -0.32), Vector3(-0.62, 0.22, -0.32), 0.5, 0.46, P.WHITE, 14, null, 10, null, P.WHITE[3])
	K.face_round(b, Vector3(-0.62, 0.232, -0.32), Vector3.UP, 0.4, T.PURPLE[2], 15, 10)
	for i in 3:
		K.cyl(b, Vector3(-0.62, 0.23 + i * 0.15, -0.32), Vector3(-0.62, 0.36 + i * 0.15, -0.32), 0.3, 0.32, K.SACK if i % 2 == 0 else T.ROSE, 16 + i, K.mass(0.1, 0.8), 9, null, K.SACK[2])
	K.block(b, Transform3D(Basis(), Vector3(-0.62, 0.66, -0.32)), Vector3(0.52, 0.08, 0.4), K.WOOD, 20)
	for x: float in [-1.0, -0.12]:
		for z: float in [-0.98, 0.26]:
			K.beam(b, Vector3(x, -0.1, z), Vector3(x, 1.42, z), 0.11, K.WOOD, 22, m)
	for z: float in [-0.98, 0.26]:
		K.beam(b, Vector3(-1.08, 1.42, z), Vector3(-0.04, 1.42, z), 0.1, K.WOOD, 24, m)
	P.gable(b, -1.1, -0.02, -1.0, 0.28, 1.46, 0.42, "x", 26, K.WOOD, K.TILE, 0.14, 3)
	# the stone at the far end, in its frame
	for z: float in [-0.52, 0.04]:
		K.beam(b, Vector3(1.12, 0, z), Vector3(1.1, 1.24, -0.24 + (z + 0.24) * 0.3), 0.09, K.WOOD, 30, m)
	K.beam(b, Vector3(1.1, 1.2, -0.42), Vector3(1.1, 1.2, -0.06), 0.1, K.WOOD, 31, m)
	K.beam(b, Vector3(1.1, 0.7, -0.24), Vector3(1.1, 0.44, -0.24), 0.06, P.ROPE, 32)
	K.rock(b, Vector3(1.1, 0.1, -0.24), Vector3(0.24, 0.38, 0.22), 33)
	P.rope(b, Vector3(1.1, 1.18, -0.24), Vector3(1.24, 0.75, -0.24), 0.0, 34, 1)
	# the basin and the jars
	K.block(b, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(-0.62, 0.12, 0.2)), Vector3(0.14, 0.06, 0.4), P.WHITE, 36)
	T.vat(b, Vector3(-0.62, 0, 0.66), 0.32, 0.22, P.FIELD, T.PURPLE[3], 37)
	for i in 5:
		P.pithos(b, Vector3(0.02 + (i % 3) * 0.44 + (i / 3) * 0.22, 0, 0.66 + (i / 3) * 0.44), 0.72, 0.24, i in [0, 2, 3], 40 + i * 10)
	P.basket(b, Vector3(-1.26, 0, 0.42), 0.17, T.PURPLE, 92)
	P.basket(b, Vector3(-1.2, 0, 0.86), 0.17, T.PURPLE, 94)
	P.amphora(b, Vector3(-0.98, 0.0, 1.24), Vector3(0.1, 1, 0).normalized(), 96)
	P.amphora(b, Vector3(-0.72, 0.0, 1.3), Vector3(-0.08, 1, 0).normalized(), 97)
	# the cellar behind: a mound of turf, an arch, barrels
	K.lump(b, Vector3(0.74, -0.1, -1.02), Vector3(0.8, 0.98, 0.56), T.TURF, 100, null, 10, 4)
	var f := Transform3D(Basis(), Vector3(0.38, 0, -0.5))
	P.wall(b, f, 0.0, 0.74, -0.2, 0.36, m, 104, P.FIELD)
	P.panel(b, f, 0.17, 0.57, 0.0, 0.52, 0.01, K.HOLE)
	P.arch(b, f.translated_local(Vector3(0, 0, 0.02)), 0.37, 0.2, 0.37, 0.36, 0.7, m, 105)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.barrel(b, Vector3(1.32, 0, 0.42), 500)
	P.barrel(b, Vector3(1.32, 0, 0.86), 504)
	P.turned(b, Vector3(1.2, 0, 1.3), 0.0, func() -> void: T.table(b, 0.5, 0.3, 0.28, 508))
	T.vase(b, Vector3(1.1, 0.28, 1.3), 0.4, true, 514)
	K.cyl(b, Vector3(1.3, 0.28, 1.32), Vector3(1.3, 0.37, 1.32), 0.035, 0.06, T.BRONZE, 522, null, 7, null, T.PURPLE[2])
	b.spot = Vector3(-0.2, 0, 1.12)
