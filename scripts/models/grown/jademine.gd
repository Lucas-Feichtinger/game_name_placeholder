extends RefCounted
## The jade mine, 2x2, on the Jade isles: the mountain is half open like a cut fruit, green inside; a red gate stands
## before the cave. The largest boulder ever found lies on a sledge in front, hung with rope and prayer slips, and a
## stream runs down past it where the pebbles are washed.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.2, 1.5)
	for q: Array in [[0.7, -1.06, 0.8, 1.5, 0.5, 3], [1.26, -0.66, 0.34, 1.0, 0.44, 4], [0.12, -0.96, 0.42, 1.1, 0.42, 5], [-0.42, -1.16, 0.4, 0.66, 0.34, 6]]:
		K.lump(b, Vector3(q[0], -0.12, q[1]), Vector3(q[2], q[3], q[4]), T.TIN, 10 + q[5], m, 8, 3)
	K.lump(b, Vector3(0.7, 0.0, -0.72), Vector3(0.46, 0.86, 0.2), E.JADE.slice(1) + [Color("9cc4ac")], 18, null, 9, 3)
	P.face(b, [Vector3(0.42, 0, -0.44), Vector3(0.98, 0, -0.44), Vector3(0.94, 0.56, -0.46), Vector3(0.7, 0.68, -0.46), Vector3(0.46, 0.56, -0.46)].slice(0, 4), Color("20403a"), Vector3.BACK)
	for q: Array in [[0.16, 0.5, -0.56], [1.2, 0.56, -0.24], [0.3, 0.9, -0.6], [1.12, 0.96, -0.5]]:
		K.lump(b, Vector3(q[0], q[1], q[2]), Vector3(0.14, 0.12, 0.1), E.JADE, 20 + int(q[0] * 9), null, 6, 2)
	# the gate
	for s in [-1.0, 1.0]:
		E.post(b, Vector3(0.7 + s * 0.42, 0, -0.2), 1.0, 24, 0.12)
	K.beam(b, Vector3(0.12, 0.96, -0.2), Vector3(1.28, 0.96, -0.2), 0.12, E.LACQUER, 26)
	K.beam(b, Vector3(0.02, 1.14, -0.2), Vector3(1.38, 1.14, -0.2), 0.14, E.RIDGE, 27)
	E.lantern(b, Vector3(0.7, 0.92, -0.18), 28)
	# the hoist: a tripod of bamboo over the slope, a great basket
	P.turned(b, Vector3(-0.98, 0, -0.62), 0.0, func() -> void:
		for i in 3:
			var a := i * TAU / 3.0 + 0.5
			E.cane(b, Vector3(cos(a) * 0.46, -0.1, sin(a) * 0.42), Vector3(-cos(a) * 0.05, 1.56, -sin(a) * 0.05), 0.055, E.DRY, 32 + i, 3, m)
		K.cyl(b, Vector3(0, 1.46, 0), Vector3(0, 1.56, 0), 0.12, 0.12, P.ROPE, 36, null, 7)
		K.beam(b, Vector3(0, 1.46, 0), Vector3(0, 0.62, 0), 0.05, P.ROPE, 37)
		P.basket(b, Vector3(0, 0.3, 0), 0.24, E.JADE, 38))
	# the boulder on its sledge
	P.turned(b, Vector3(0.62, 0, 0.72), 0.2, func() -> void:
		for z: float in [-0.3, 0.3]:
			K.beam(b, Vector3(-0.72, 0.08, z), Vector3(0.7, 0.08, z), 0.12, K.WOOD, 42)
			K.beam(b, Vector3(-0.72, 0.08, z), Vector3(-0.88, 0.24, z), 0.1, K.WOOD, 43)
		for x: float in [-0.44, 0.0, 0.44]:
			K.beam(b, Vector3(x, 0.17, -0.38), Vector3(x, 0.17, 0.38), 0.08, K.WOOD, 44)
		K.lump(b, Vector3(0, 0.18, 0), Vector3(0.56, 0.74, 0.38), E.JADE, 46, K.mass(0.0, 0.95), 7, 3)
		for x: float in [-0.24, 0.22]:
			P.rope(b, Vector3(x, 0.22, 0.4), Vector3(x * 0.6, 0.92, 0.06), -0.05, 49, 2)
		for i in 3:
			P.panel(b, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(-0.16 + i * 0.16, 0.5, 0.36)), -0.04, 0.04, 0.0, 0.2, 0.03, E.LIME[4], Surf.PLASTER))
	# the stream and its pebbles
	for i in 4:
		var a := Vector3(-0.3 - i * 0.06, 0.022, -0.5 + i * 0.5)
		P.face(b, [a + Vector3(-0.17, 0, 0), a + Vector3(0.17, 0, 0), a + Vector3(0.12, 0, 0.51), a + Vector3(-0.24, 0, 0.51)], P.WATER[2 + i % 2], Vector3.UP, Surf.PLAIN)
		for s in [-1.0, 1.0]:
			K.rock(b, a + Vector3(s * 0.25 - 0.03, -0.03, 0.2 + 0.1 * s), Vector3(0.12, 0.11, 0.13), 60 + i * 3 + int(s))
	E.tray(b, Vector3(-0.88, 0, 0.42), 0.26, E.JADE[3], 76)
	E.tray(b, Vector3(-0.96, 0, 0.98), 0.22, E.JADE[4], 78)
	P.basket(b, Vector3(-1.32, 0, 0.72), 0.17, E.JADE, 80)
	E.stone_lantern(b, Vector3(-1.3, 0, 1.28), 82)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	E.stone_lantern(b, Vector3(1.38, 0, 1.38), 500)
	for i in 3:
		K.rock(b, Vector3(0.62 + i * 0.26, 0, 1.44), Vector3(0.11, 0.13, 0.1), 504 + i, E.JADE)
	P.basket(b, Vector3(1.3, 0, 0.06), 0.15, E.JADE, 508)
	E.banner(b, Vector3(-1.4, 0, -1.3), 1.2, [E.JADE[1], E.JADE[2], E.JADE[3]], 512)
	b.spot = Vector3(-0.02, 0, 0.12)
