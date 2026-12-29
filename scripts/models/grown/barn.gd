extends RefCounted
## The grain farm, 2x2 (references/farm-wheat.jpg, farms.jpg): a big barn of ochre plaster, its wide arch full of straw, a
## lean-to beside it. Before it the threshing floor, a ring of flat stones where an ox pulls the sledge round and round
## over the grain; sheaves stand ready beside it.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var h := 1.28
	var m := K.mass(-0.3, 1.6)
	var x0 := -1.4
	var x1 := 0.62
	var s: Array = P.room(b, x0, x1, -1.42, -0.36, 0.0, h, m, 10, P.OCHRE.slice(1))
	P.gable(b, x0, x1, -1.42, -0.36, h, 0.62, "x", 30, P.OCHRE.slice(1), K.TILE, 0.15, 5)
	var f: Transform3D = s[0][0]
	P.panel(b, f, 0.62, 1.4, 0.0, 0.62, 0.035, K.HOLE)
	P.arch(b, f.translated_local(Vector3(0, 0, 0.04)), 1.01, 0.39, 0.39, 0.58, 1.06, m, 50)
	K.lump(b, f * Vector3(1.01, 0, 0.02), Vector3(0.36, 0.72, 0.16), K.GRAIN, 55, K.mass(-0.3, 0.9), 9, 3)  # straw to the top
	for s2 in [-1.0, 1.0]:  # the leaves of the gate, folded back
		P.panel(b, f, 1.01 + s2 * 0.42, 1.01 + s2 * 0.66, 0.0, 0.8, 0.06, K.WOOD[2], PixelArt.Surf.BOARDS)
	P.window(b, f, 0.18, 0.66, 0.2, 0.28, false, 1)
	P.window(b, f, 1.86, 0.66, 0.2, 0.28, false, 1)
	for q: Array in [[1, 0.5], [1, 1.5], [2, 0.53]]:
		P.window(b, s[q[0]][0], q[1], 0.66, 0.22, 0.3, true, 2)
	# the lean-to: hay under it, a fork leaning
	P.lean(b, x1 + 0.02, 1.5, -1.34, -0.4, 1.12, 0.82, 60)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(1.46, 0, -1.3)), 0.0, 0.84, -0.3, 1.02, 0.0, P.OCHRE[3], PixelArt.Surf.PLASTER)
	P.panel(b, Transform3D(Basis(), Vector3(x1, 0, -1.26)), 0.0, 0.84, -0.3, 1.0, 0.0, P.OCHRE[2], PixelArt.Surf.PLASTER)
	for x: float in [1.0, 1.42]:
		K.beam(b, Vector3(x, 0, -0.48), Vector3(x, 0.8, -0.48), 0.1, K.WOOD, 65, m)
	for i in 3:
		K.lump(b, Vector3(0.82 + i * 0.24, 0.0, -0.72), Vector3(0.16, 0.24, 0.16), K.SACK, 70 + i, null, 7, 2)
	# the threshing floor
	var c := Vector3(-0.5, 0, 0.66)
	K.drum(b, c - Vector3(0, 0.1, 0), 0.86, 0.85, 0.13, P.FIELD, 80, P.FIELD[4], 16, K.mass(-0.3, 0.1))
	K.drum(b, c, 0.7, 0.66, 0.06, K.GRAIN, 82, K.GRAIN[3], 14, K.mass(-0.2, 0.1))
	for i in 12:  # straw lying in the round
		var a := i * TAU / 12.0
		K.beam(b, c + Vector3(cos(a) * 0.42, 0.06, sin(a) * 0.42), c + Vector3(cos(a + 0.4) * 0.5, 0.08, sin(a + 0.4) * 0.5), 0.06, K.GRAIN.slice(2 + i % 2), 84 + i)
	K.beam(b, c, c + Vector3(0, 0.62, 0), 0.08, K.WOOD, 100)
	P.turned(b, c + Vector3(0.0, 0.05, 0.34), 0.0, func() -> void: T.beast(b, true, 110))
	K.block(b, Transform3D(Basis(Vector3.UP, 0.25), c + Vector3(-0.58, 0.07, 0.16)), Vector3(0.36, 0.06, 0.28), K.WOOD, 125, K.mass(-0.2, 0.3))
	P.rope(b, c + Vector3(-0.42, 0.13, 0.2), c + Vector3(-0.2, 0.46, 0.34), 0.02, 126, 2)
	for q: Array in [[0.82, 0.32, 1.0], [1.2, 0.5, 1.05], [0.9, 0.82, 0.95], [1.28, 1.0, 1.0]]:
		T.stook(b, Vector3(q[0], 0, q[1]), q[2], K.GRAIN, 130 + int(q[0] * 20))
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.hen(b, Vector3(-1.2, 0, 1.36), 0.3, false, 500)
	T.hen(b, Vector3(-0.86, 0, 1.42), 2.4, true, 504)
	T.hen(b, Vector3(-0.5, 0, 1.36), 4.0, false, 508)
	T.sacks(b, Vector3(1.24, 0, 0.02), 3, 512)
	b.spot = Vector3(0.62, 0, 1.22)
