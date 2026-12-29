extends RefCounted
## The vineyard, 2x2 (references/grape-farm.jpg): the work goes on under a pergola of old vines that hangs full of grapes;
## a tall narrow house of ochre stands behind its end. In front, in the sun, the round treading vat with a frame to hold on
## to, and crates of grapes waiting.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.9)
	var r: Array = P.room(b, 0.42, 1.36, -1.42, -0.46, 0.0, 1.62, m, 10, P.OCHRE)
	P.gable(b, 0.42, 1.36, -1.42, -0.46, 1.62, 0.42, "z", 30, P.OCHRE, K.TILE, 0.14)
	P.door(b, r[0][0], 0.3, 0.32, 0.58, 40, P.GREEN)
	P.window(b, r[0][0], 0.7, 0.3, 0.18, 0.24, false, 41)
	P.window(b, r[0][0], 0.47, 1.02, 0.24, 0.34, true, 42)
	P.window(b, r[2][0], 0.48, 1.02, 0.22, 0.32, true, 43)
	P.window(b, r[3][0], 0.48, 1.02, 0.22, 0.32, true, 44)
	P.window(b, r[1][0], 0.47, 1.02, 0.22, 0.32, true, 45)
	# the pergola: posts, beams, leaves in bunches, grapes hanging through
	for x: float in [-1.42, -0.62, 0.2]:
		for z: float in [-1.34, -0.24]:
			K.beam(b, Vector3(x, -0.1, z), Vector3(x, 1.12, z), 0.09, K.WOOD, 50 + int(x * 3 + z))
	for z: float in [-1.34, -0.24]:
		K.beam(b, Vector3(-1.52, 1.12, z), Vector3(0.32, 1.12, z), 0.08, K.WOOD, 56)
	for i in 5:
		K.beam(b, Vector3(-1.42 + i * 0.4, 1.19, -1.46), Vector3(-1.42 + i * 0.4, 1.19, -0.1), 0.06, K.WOOD, 58 + i)
	for i in 16:  # the leaves lie on it, thick and uneven, with gaps
		if i in [6, 13]:
			continue
		var at := Vector3(-1.3 + (i % 4) * 0.47 + 0.14 * K.rnd(i, 5), 1.16, -1.26 + (i / 4) * 0.37 + 0.1 * K.rnd(i, 8))
		K.lump(b, at, Vector3(0.27 + 0.1 * K.rnd(i, 6), 0.12 + 0.12 * K.rnd(i, 7), 0.25), VINE, 60 + i, K.mass(0.95, 1.4), 7, 2)
	for i in 8:
		K.lump(b, Vector3(-1.3 + i * 0.21, 0.84 + 0.08 * (i % 2), -0.14 - 0.1 * (i % 3)), Vector3(0.075, 0.24, 0.07), T.PURPLE, 70 + i, null, 6, 2)
	for x: float in [-1.42, -0.62]:
		K.beam(b, Vector3(x + 0.1, 0, -0.2), Vector3(x + 0.02, 1.1, -0.2), 0.07, K.BARK, 80)
	# in its shade two barrels and a bench
	P.barrel(b, Vector3(-1.12, 0, -1.02), 84)
	P.barrel(b, Vector3(-0.72, 0, -1.08), 86)
	P.turned(b, Vector3(-0.28, 0, -0.84), 0.2, func() -> void: T.table(b, 0.5, 0.26, 0.26, 88))
	# the vat
	var v := Vector3(-0.72, 0, 0.78)
	T.vat(b, v, 0.6, 0.34, P.WHITE, T.PURPLE[2], 90, 12)
	for i in 5:
		K.lump(b, v + Vector3(cos(i * 1.3) * 0.32, 0.33, sin(i * 1.3) * 0.32), Vector3(0.13, 0.06, 0.13), T.PURPLE.slice(1) + [T.PURPLE[4]], 92 + i, null, 5, 1)
	for s in [-1.0, 1.0]:
		K.beam(b, v + Vector3(s * 0.7, 0, -0.1), v + Vector3(s * 0.7, 1.0, -0.1), 0.08, K.WOOD, 98)
	K.beam(b, v + Vector3(-0.8, 1.0, -0.1), v + Vector3(0.8, 1.0, -0.1), 0.08, K.WOOD, 99)
	for x: float in [-0.25, 0.2]:
		K.beam(b, v + Vector3(x, 1.0, -0.1), v + Vector3(x, 0.66, -0.1), 0.045, P.ROPE, 100)
	T.vat(b, v + Vector3(0.78, -0.02, 0.4), 0.16, 0.16, K.CLAY, T.PURPLE[1], 101, 7)
	for q: Array in [[0.62, 0.36, 0.1], [1.1, 0.3, -0.12], [1.16, 0.8, 0.2]]:
		K.block(b, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0, q[1])), Vector3(0.38, 0.2, 0.3), P.BOX, 104)
		K.lump(b, Vector3(q[0], 0.18, q[1]), Vector3(0.17, 0.12, 0.13), T.PURPLE, 106 + int(q[1] * 9), null, 6, 2)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 3:
		P.amphora(b, Vector3(0.98 + i * 0.22, 0, 1.38), Vector3(0.05 * (i - 1), 1, 0).normalized(), 500 + i * 5)
	T.dog(b, Vector3(-1.2, 0, 1.44), 0.2, T.GOAT, 520)
	b.spot = Vector3(0.36, 0, 0.98)


const VINE := [Color("37522e"), Color("4a6a36"), Color("5f823e"), Color("7a9a4a"), Color("96b058")]
