extends RefCounted
## The olive press, 2x2: a round house of field stone under a cone of straw; the oil comes out of the screw press beside
## it and steps down through three basins, each lower than the one before, to the jars bedded in sand in front.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var c := Vector3(-0.66, 0, -0.62)
	var m := K.mass(-0.2, 1.2)
	K.cyl(b, c - Vector3(0, 0.2, 0), c + Vector3(0, 0.92, 0), 0.82, 0.78, P.FIELD, 10, m, 14, null, null, 0.3)
	K.cyl(b, c + Vector3(0, 0.8, 0), c + Vector3(0, 0.9, 0), 0.82, 0.82, P.WHITE, 11, m, 14)
	K.cyl(b, c + Vector3(0, 0.84, 0), c + Vector3(0, 1.3, 0), 0.94, 0.5, K.THATCH, 12, K.mass(0.6, 1.8), 14, K.WOOD[0], null, 0.4)
	K.cyl(b, c + Vector3(0, 1.3, 0), c + Vector3(0, 1.8, 0), 0.52, 0.07, K.THATCH, 13, K.mass(0.6, 1.8), 14, null, null, 0.4)
	K.cyl(b, c + Vector3(0, 1.74, 0), c + Vector3(0, 1.92, 0), 0.1, 0.05, P.ROPE, 14, null, 7, null, P.ROPE[4])
	var f := Transform3D(Basis(Vector3.UP, 0.16), c + Vector3(0.13, 0, 0.8))
	P.panel(b, f, -0.24, 0.24, 0.0, 0.62, 0.0, K.HOLE)
	for s in [-1.0, 1.0]:
		K.beam(b, f * Vector3(s * 0.27, 0, 0), f * Vector3(s * 0.27, 0.64, 0), 0.09, K.WOOD, 16, m)
	K.beam(b, f * Vector3(-0.36, 0.68, 0), f * Vector3(0.36, 0.68, 0), 0.1, K.WOOD, 17, m)
	K.lump(b, f * Vector3(0.05, 0.0, 0.0), Vector3(0.18, 0.3, 0.1), [Color("5a4a3a"), Color("5a4a3a"), Color("6a5a44"), Color("6a5a44"), Color("7a6a50")], 18)  # mats piled inside
	# the screw press under a small tiled roof
	var p := Vector3(0.98, 0, -0.9)
	for x: float in [-0.44, 0.44]:
		for z: float in [-0.44, 0.4]:
			K.beam(b, p + Vector3(x, -0.1, z), p + Vector3(x, 1.3, z), 0.09, K.WOOD, 20, m)
	P.hip(b, p.x - 0.44, p.x + 0.44, p.z - 0.44, p.z + 0.4, 1.32, 0.36, 22, 0.14, 3)
	K.cyl(b, p, p + Vector3(0, 0.3, 0), 0.38, 0.34, P.WHITE, 30, null, 9, null, P.WHITE[3])
	for i in 4:
		K.cyl(b, p + Vector3(0, 0.31 + i * 0.1, 0), p + Vector3(0, 0.39 + i * 0.1, 0), 0.26, 0.26, K.REED if i % 2 else P.ROPE, 32 + i, K.mass(0.1, 0.8), 8, null, K.REED[3])
	K.block(b, Transform3D(Basis(), p + Vector3(0, 0.72, 0)), Vector3(0.62, 0.1, 0.2), K.WOOD, 37)
	K.cyl(b, p + Vector3(0, 0.8, 0), p + Vector3(0, 1.28, 0), 0.075, 0.075, K.BARK, 38, null, 6, null, null, 0.5)
	K.beam(b, p + Vector3(-0.3, 1.0, 0.22), p + Vector3(0.3, 1.0, -0.2), 0.055, K.WOOD, 39)
	# the three basins
	var gold := [Color("a88a28"), Color("c4a436"), Color("d6b844")]
	for i in 3:
		var q := Vector3(0.7 + i * 0.18, 0, -0.06 + i * 0.52)
		var h := 0.52 - i * 0.15
		K.block(b, Transform3D(Basis(Vector3.UP, 0.2), q - Vector3(0, 0.1, 0)), Vector3(0.62, h + 0.1, 0.46), P.WHITE, 42 + i * 3, K.mass(-0.3, 0.7))
		var g := Transform3D(Basis(Vector3.UP, 0.2), q + Vector3(0, h + 0.012, 0))
		P.face(b, [g * Vector3(-0.23, 0, -0.15), g * Vector3(0.23, 0, -0.15), g * Vector3(0.23, 0, 0.15), g * Vector3(-0.23, 0, 0.15)], gold[i], Vector3.UP, Surf.PLAIN)
		P.panel(b, g, -0.05, 0.05, -0.13, 0.0, 0.236, gold[2], Surf.PLAIN)
	# jars in their bed of sand, mats, a mill stone
	T.patch(b, Vector3(-0.72, 0, 0.94), 0.72, 0.5, K.EARTH[4], Surf.SAND, 50)
	for i in 6:
		P.amphora(b, Vector3(-1.16 + (i % 3) * 0.32, -0.04, 0.74 + (i / 3) * 0.36), Vector3(0.12 * K.rnd(i, 4), 1, -0.1).normalized(), 52 + i * 5)
	for i in 3:
		K.cyl(b, Vector3(0.16, i * 0.06, 1.22), Vector3(0.16, i * 0.06 + 0.05, 1.22), 0.22, 0.22, K.REED, 84 + i, null, 8, null, K.REED[1 + i])
	K.cyl(b, Vector3(-1.36, 0.28, 0.24), Vector3(-1.26, 0.3, 0.3), 0.27, 0.27, K.STONE, 88, null, 10, K.STONE[2], K.STONE[4])
	K.bush(b, Vector3(1.34, 0, 0.36), 1.0, "olive")
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.cat(b, Vector3(1.4, 0, -0.02), 3.6, T.OX, 500)
	P.basket(b, Vector3(-1.3, 0, 1.4), 0.14, T.TURF, 504)
	P.amphora(b, Vector3(-0.98, 0, 1.42), Vector3.UP, 508)
	b.spot = Vector3(0.28, 0, 0.66)
