extends RefCounted
## The murex fishery, 2x2 on the shore: a hill of white shells is the first thing one sees, a plank way up it. Stone tanks
## step down beside it to the water, purple where the snails lie; a hut stands on the hill's shoulder and crab pots dry
## on a line across the yard.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var shell := [Color("a89c98"), Color("c6b9b0"), Color("dacdc0"), Color("e6dccc"), Color("e8e0d0")]
	for q: Array in [[0.7, -0.9, 0.86, 1.02, 0.62, 3], [1.14, -0.34, 0.42, 0.62, 0.46, 4], [0.24, -0.62, 0.42, 0.5, 0.4, 5]]:
		K.lump(b, Vector3(q[0], -0.12, q[1]), Vector3(q[2], q[3], q[4]), shell, 10 + q[5], null, 11, 4)
	for i in 9:  # single shells, some with purple in them
		var a := i * 0.9
		K.lump(b, Vector3(0.72 + cos(a) * (0.4 + 0.05 * i), 0.62 - 0.055 * i, -0.76 + absf(sin(a)) * 0.5), Vector3(0.09, 0.1, 0.07), T.PURPLE if i % 3 == 0 else shell, 20 + i, null, 5, 2)
	K.beam(b, Vector3(0.12, 0.05, 0.16), Vector3(0.66, 0.92, -0.74), 0.09, K.WOOD, 30)
	K.beam(b, Vector3(0.24, 0.05, 0.2), Vector3(0.78, 0.92, -0.7), 0.09, K.WOOD, 31)
	# the hut
	var m := K.mass(-0.3, 1.2)
	K.block(b, Transform3D(Basis(), Vector3(-0.86, -0.2, -0.94)), Vector3(1.16, 0.44, 0.96), P.FIELD, 34, m)
	var r: Array = P.room(b, -1.38, -0.34, -1.36, -0.54, 0.24, 0.96, m, 36, P.WHITE, 0.0)
	P.door(b, r[0][0], 0.3, 0.3, 0.52, 44, P.BLUE, false, 0.24)
	P.window(b, r[0][0], 0.76, 0.5, 0.2, 0.24, true, 46)
	P.window(b, r[2][0], 0.42, 0.5, 0.2, 0.24, true, 47)
	P.gable(b, -1.38, -0.34, -1.36, -0.54, 0.96, 0.42, "x", 48, P.WHITE, K.THATCH, 0.16, 3)
	for i in 6:
		K.lump(b, Vector3(-1.4 + i * 0.22, 1.4, -0.95), Vector3(0.08, 0.1, 0.08), shell, 56 + i, null, 5, 2)
	P.stairs(b, Vector3(-1.08, 0, -0.3), Vector3(0, 0, -1), 0.22, 0.24, 0.34, 2, 62)
	# the tanks, going down to the front
	for i in 3:
		P.basin(b, Vector3(-1.0 + i * 0.3, 0, 0.2 + i * 0.5), Vector2(0.72, 0.32), 0.36 - i * 0.11, 64 + i)
		var y := (0.36 - i * 0.11) * 0.7 + 0.014
		for k in 4:
			K.lump(b, Vector3(-1.24 + i * 0.3 + k * 0.16, y - 0.02, 0.2 + i * 0.5 + 0.06 * (k % 2)), Vector3(0.06, 0.05, 0.06), T.PURPLE, 68 + k + i * 5, null, 5, 1)
	# crab pots on their line
	for x: float in [0.36, 1.42]:
		K.beam(b, Vector3(x, 0, 0.46), Vector3(x, 0.9, 0.46), 0.07, K.WOOD, 86)
	P.rope(b, Vector3(0.36, 0.86, 0.46), Vector3(1.42, 0.86, 0.46), 0.06, 87, 3)
	for i in 3:
		var at := Vector3(0.58 + i * 0.31, 0.5, 0.46)
		K.cyl(b, at, at + Vector3(0, 0.26, 0), 0.13, 0.09, K.REED, 88 + i, null, 7, K.REED[0], K.HOLE, 0.4)
	# crushing block and lidded vats
	K.block(b, Transform3D(Basis(), Vector3(0.66, 0, 1.06)), Vector3(0.44, 0.26, 0.34), P.FIELD, 92)
	K.lump(b, Vector3(0.66, 0.25, 1.06), Vector3(0.17, 0.06, 0.12), T.PURPLE, 93, null, 7, 1)
	T.vat(b, Vector3(1.12, 0, 0.94), 0.2, 0.3, K.WOOD, T.PURPLE[2], 94, 8)
	T.vat(b, Vector3(1.32, 0, 1.3), 0.18, 0.26, K.WOOD, T.PURPLE[1], 96, 8)
	P.basket(b, Vector3(0.24, 0, 1.36), 0.16, shell, 98)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(-1.36, 0, 0.9), 0.15, P.WHITE, 500)
	P.basket(b, Vector3(-1.32, 0, 1.3), 0.14, T.PURPLE, 504)
	T.cat(b, Vector3(-0.16, 0, 0.3), 0.6, P.WHITE, 508)
	b.spot = Vector3(0.18, 0, 0.72)
