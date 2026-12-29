extends RefCounted
## The lacquer workshop, 2x2, on the Jade isles: dark and red. A hall of black posts stands across the corner with its
## doors open on the drying cupboard; the painters sit outside on mats behind a folding screen of gold, and the bowls
## they have done are stacked in towers wherever there is room.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var dark := [Color("2c2226"), Color("3a2c2e"), Color("4a3838"), Color("5a4642"), Color("6a5450")]
	var m := K.mass(-0.3, 1.3)
	var h: Array = E.hall(b, -1.26, 0.72, -1.32, -0.48, 1.02, 10, 0.08, [dark[1], dark[2], dark[3], dark[4], dark[4]])
	P.panel(b, h[0][0], 0.66, 1.34, 0.1, 0.82, 0.03, K.HOLE)
	for y: float in [0.26, 0.46, 0.66]:
		P.panel(b, h[0][0], 0.7, 1.3, y, y + 0.03, 0.045, dark[4])
		for i in 3:
			P.panel(b, h[0][0], 0.76 + i * 0.19, 0.88 + i * 0.19, y + 0.03, y + 0.12, 0.05, E.LACQUER[3 + i % 2])
	for s: float in [0.0, 1.0]:  # the doors, folded open
		K.block(b, Transform3D(Basis(), Vector3(-0.68 + s * 0.84, 0.08, -0.3)), Vector3(0.06, 0.76, 0.36), E.LACQUER, 40, m)
	E.lattice(b, h[0][0], 0.32, 0.32, 0.34, 0.42, 42)
	E.lattice(b, h[0][0], 1.66, 0.32, 0.34, 0.42, 44)
	E.lattice(b, h[3][0], 0.42, 0.32, 0.36, 0.42, 46)
	E.lattice(b, h[2][0], 0.42, 0.32, 0.36, 0.42, 48)
	E.glazed(b, -1.26, 0.72, -1.32, -0.48, 1.04, 0.56, 50, 0.5, 0.2)
	for x: float in [-0.86, 0.34]:
		E.lantern(b, Vector3(x, 0.98, -0.3), 120 + int(x * 3))
	# the screen in five leaves, half of them gilded
	for i in 5:
		var x0 := -0.34 + i * 0.3
		var z0 := 0.12 + (0.1 if i % 2 else 0.0)
		var z1 := 0.12 + (0.0 if i % 2 else 0.1)
		for n: float in [1.0, -1.0]:
			P.face(b, [Vector3(x0, 0, z0 + 0.015 * n), Vector3(x0 + 0.29, 0, z1 + 0.015 * n), Vector3(x0 + 0.29, 0.82, z1 + 0.015 * n), Vector3(x0, 0.82, z0 + 0.015 * n)], E.LACQUER[1], Vector3(0, 0.1, n), Surf.PLASTER)
			P.face(b, [Vector3(x0 + 0.04, 0.12, z0 + 0.024 * n), Vector3(x0 + 0.25, 0.12, z1 + 0.024 * n), Vector3(x0 + 0.25, 0.74, z1 + 0.024 * n), Vector3(x0 + 0.04, 0.74, z0 + 0.024 * n)], E.GOLD[3] if i < 3 else dark[3], Vector3(0, 0.1, n), Surf.PLASTER)
		if i < 3:
			K.lump(b, Vector3(x0 + 0.15, 0.3 + 0.12 * i, 0.2), Vector3(0.07, 0.1, 0.03), E.JADE, 126 + i, null, 5, 2)
	# the painters' mat, a low table, bowls in towers
	E.mat(b, Vector3(0.42, 0, 0.72), Vector2(1.3, 0.8), 0.06, E.FRESH, 130)
	K.block(b, Transform3D(Basis(), Vector3(0.42, 0.1, 0.68)), Vector3(0.74, 0.12, 0.36), dark, 132)
	for i in 3:
		T.vat(b, Vector3(0.2 + i * 0.22, 0.22, 0.68), 0.07, 0.06, E.LACQUER, [E.GOLD[4], E.LACQUER[4], dark[0]][i], 134 + i, 7)
	for q: Array in [[-1.24, 0.3, 5, 0.17], [-0.86, 0.62, 3, 0.2], [-1.3, 0.86, 4, 0.15], [1.28, -0.7, 5, 0.16], [1.3, -0.24, 3, 0.18]]:
		for k in q[2]:
			var at := Vector3(q[0], k * 0.115, q[1])
			K.cyl(b, at, at + Vector3(0, 0.1, 0), q[3] * 0.55, q[3], E.LACQUER if k % 2 == 0 else [dark[0], dark[1], dark[2], dark[3], dark[4]], 140 + k + int(q[1] * 9), K.mass(-0.2, 0.7), 8, null, E.GOLD[2] if k == q[2] - 1 else null)
	K.block(b, Transform3D(Basis(Vector3.UP, 0.1), Vector3(-0.82, 0, 1.22)), Vector3(0.62, 0.32, 0.36), E.LACQUER, 170)
	K.block(b, Transform3D(Basis(Vector3.UP, 0.1), Vector3(-0.82, 0.32, 1.22)), Vector3(0.66, 0.06, 0.4), dark, 171)
	P.panel(b, Transform3D(Basis(Vector3.UP, 0.1), Vector3(-0.8, 0, 1.4)), -0.1, 0.1, 0.12, 0.26, 0.004, E.GOLD[3])
	T.vat(b, Vector3(1.3, 0, 1.2), 0.18, 0.3, dark, E.LACQUER[2], 174, 9)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 3:  # bowls and boxes, red and black
		K.cyl(b, Vector3(0.26 + i * 0.26, 0, 1.38), Vector3(0.26 + i * 0.26, 0.11, 1.38), 0.06, 0.11, E.LACQUER if i % 2 == 0 else T.COAL, 500 + i, null, 8, null, E.LACQUER[1] if i % 2 else T.COAL[1])
	E.stone_lantern(b, Vector3(1.4, 0, 0.36), 506)
	E.jar(b, Vector3(1.36, 0, -1.26), 0.6, T.COAL, E.LACQUER, 510)
	b.spot = Vector3(0.98, 0, 1.0)
