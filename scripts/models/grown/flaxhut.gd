extends RefCounted
## The flax farm, 2x2: a low cottage of field stone; along the right side the long pool where the bundles soak under
## stones until the fibre comes loose; in front the flax set up in rows to dry, and a frame with combed fibre hanging.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var h := 0.95
	var m := K.mass(-0.3, 1.2)
	var x0 := -1.4
	var x1 := 0.28
	var s: Array = P.room(b, x0, x1, -1.38, -0.44, 0.0, h, m, 10)
	P.gable(b, x0, x1, -1.38, -0.44, h, 0.42, "x", 30)
	P.door(b, s[0][0], 0.98, 0.34, 0.66, 40, P.BLUE)
	P.window(b, s[0][0], 0.42, 0.42, 0.22, 0.28, true, 1)
	for q: Array in [[1, 0.5], [1, 1.2], [2, 0.47], [3, 0.47]]:
		P.window(b, s[q[0]][0], q[1], 0.44, 0.2, 0.26, true, 1)
	# the pool: bundles lying in it, stones on them, a plank across
	var c := Vector3(0.98, 0, 0.0)
	P.basin(b, c, Vector2(0.72, 2.3), 0.16, 60)
	for i in 5:
		var z := -0.92 + i * 0.42
		if i == 2:
			continue
		K.cyl(b, c + Vector3(-0.26, 0.12, z), c + Vector3(0.26, 0.12, z + 0.04), 0.09, 0.08, T.FLAX, 65 + i, K.mass(-0.1, 0.3), 7, T.FLAX[4], T.FLAX[4], 0.4)
		K.rock(b, c + Vector3(0.02, 0.18, z), Vector3(0.1, 0.08, 0.08), 72 + i)
	K.block(b, Transform3D(Basis(), c + Vector3(0, 0.16, -0.08)), Vector3(1.05, 0.05, 0.2), K.WOOD, 80, K.mass(-0.2, 0.3))
	# drying in rows
	for r in 2:
		for i in 4:
			T.stook(b, Vector3(-1.26 + i * 0.4 + r * 0.12, 0, 0.72 + r * 0.44), 0.88, T.FLAX, 90 + i * 3 + r * 13)
	# a frame with the combed fibre
	for x: float in [-1.3, -0.5]:
		K.beam(b, Vector3(x, 0, 0.12), Vector3(x, 0.78, 0.12), 0.07, K.WOOD, 130, m)
	K.beam(b, Vector3(-1.38, 0.76, 0.12), Vector3(-0.42, 0.76, 0.12), 0.07, K.WOOD, 131, m)
	for i in 4:
		K.cyl(b, Vector3(-1.18 + i * 0.19, 0.72, 0.14), Vector3(-1.18 + i * 0.19, 0.34, 0.16), 0.05, 0.085, T.FLAX.slice(1), 133 + i, K.mass(0.1, 0.8), 6, null, null, 0.3)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(-0.3, 0, -0.06), 0.14, T.FLAX, 500)
	P.potted(b, Vector3(1.44, 0, -0.62), 0.8, true, 504)
	T.cat(b, Vector3(0.28, 0, -0.04), 0.4, P.WHITE, 510)
	b.spot = Vector3(0.22, 0, 0.5)
