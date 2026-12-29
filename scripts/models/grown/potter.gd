extends RefCounted
## The potter, 2x2: at the back right the kiln, a dome of clay with a vent on top and a glowing stoke hole, as Greek
## potters built them; left of it the open workshop with the wheel and shelves of pots; in front the vases for sale, black
## on orange and orange on black, one as tall as a man, and boards of raw bowls drying.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	T.hall(b, -1.42, 0.22, -1.42, -0.46, 1.26, 0.42, 3, false, 10)
	var back := Transform3D(Basis(), Vector3(-1.42, 0, -1.34))
	for y: float in [0.42, 0.78]:  # shelves of pots
		P.panel(b, back, 0.1, 1.5, y - 0.05, y, 0.1, K.WOOD[2])
		for i in 7:
			P.panel(b, back, 0.16 + i * 0.19, 0.29 + i * 0.19, y, y + 0.17, 0.11, [K.CLAY[3], T.BLACK[1], K.CLAY[2]][i % 3])
	# the wheel, a pot growing on it
	var w := Vector3(-0.62, 0, -0.42)
	K.drum(b, w, 0.13, 0.1, 0.24, P.FIELD, 50, null, 8)
	K.drum(b, w + Vector3(0, 0.24, 0), 0.26, 0.26, 0.07, K.WOOD, 51, K.WOOD[4], 11)
	K.cyl(b, w + Vector3(0, 0.31, 0), w + Vector3(0, 0.44, 0), 0.07, 0.12, T.RED_EARTH.slice(1), 52, null, 8, null, K.HOLE)
	# the kiln
	var k := Vector3(0.88, 0, -0.72)
	var m := K.mass(-0.2, 1.4)
	K.drum(b, k - Vector3(0, 0.2, 0), 0.62, 0.58, 0.62, P.FIELD, 60, null, 13, m)
	K.lump(b, k + Vector3(0, 0.38, 0), Vector3(0.58, 0.72, 0.58), K.CLAY, 62, m, 12, 4)
	K.cyl(b, k + Vector3(0, 1.02, 0), k + Vector3(0, 1.32, 0), 0.19, 0.15, K.CLAY, 64, m, 9, null, K.HOLE)
	b.vent(k + Vector3(0, 1.32, 0))
	var f := Transform3D(Basis(), k + Vector3(-0.05, 0, 0.6))
	K.block(b, Transform3D(Basis(), f.origin - Vector3(0, 0.1, 0.02)), Vector3(0.56, 0.52, 0.22), P.BRICK, 70, m, 0.2)
	P.arch(b, f.translated_local(Vector3(0, 0, 0.1)), 0.0, 0.15, 0.17, 0.18, 0.4, m, 72)
	P.panel(b, f, -0.15, 0.15, 0.0, 0.32, 0.105, K.GLOW[2])
	P.panel(b, f, -0.1, 0.1, 0.0, 0.17, 0.115, K.GLOW[4])
	T.logs(b, Vector3(1.32, 0, 0.12), 3, 2, 80)
	# the vases for sale on a step of stone
	K.block(b, Transform3D(Basis(Vector3.UP, 0.06), Vector3(-0.88, 0, 0.72)), Vector3(1.16, 0.16, 0.42), P.WHITE, 90, K.mass(-0.3, 0.3), 0.1)
	T.vase(b, Vector3(-1.26, 0.16, 0.74), 0.95, false, 100)
	T.vase(b, Vector3(-0.92, 0.16, 0.72), 0.8, true, 110)
	T.vase(b, Vector3(-0.6, 0.16, 0.7), 0.7, false, 120)
	T.vase(b, Vector3(0.02, 0, 0.62), 1.45, true, 130)
	# raw ones drying on boards
	P.turned(b, Vector3(0.88, 0, 0.88), -0.12, func() -> void:
		T.table(b, 1.0, 0.4, 0.3, 140)
		for i in 8:
			K.cyl(b, Vector3(-0.36 + (i % 4) * 0.24, 0.3, -0.09 + (i / 4) * 0.19), Vector3(-0.36 + (i % 4) * 0.24, 0.4, -0.09 + (i / 4) * 0.19), 0.05, 0.085, P.WHITE.slice(1), 145 + i, null, 7, null, P.WHITE[0]))
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 4:  # pots drying before they are fired
		T.vase(b, Vector3(-1.3 + i * 0.24, 0, 1.36), 0.5 - 0.06 * (i % 2), i % 2 == 0, 500 + i * 8)
	T.cat(b, Vector3(-0.1, 0, 1.34), 0.6, T.OX, 540)
	P.basket(b, Vector3(-0.92, 0, 0.3), 0.14, T.RED_EARTH, 545)
	b.spot = Vector3(-0.62, 0, -0.06)
