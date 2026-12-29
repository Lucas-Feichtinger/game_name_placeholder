extends RefCounted
## The bronze foundry, 3x2: a round furnace tower with a gallery stands free in the middle of the plot. Everything turns
## about it: the crucible that swings from its crane over the pit of moulds, the shed with copper left and tin right, and
## on rollers in front the bull that has just come out of the mould.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var c := Vector3(0.1, 0, -0.62)
	var m := K.mass(-0.3, 2.4)
	K.cyl(b, c - Vector3(0, 0.2, 0), c + Vector3(0, 1.2, 0), 0.74, 0.62, P.BRICK, 10, m, 12, null, null, 0.3)
	K.cyl(b, c + Vector3(0, 1.2, 0), c + Vector3(0, 2.1, 0), 0.54, 0.4, P.BRICK, 11, m, 12, null, null, 0.3)
	K.cyl(b, c + Vector3(0, 2.1, 0), c + Vector3(0, 2.26, 0), 0.46, 0.46, P.FIELD, 12, m, 12, null, K.GLOW[1])
	for y: float in [0.42, 0.86, 1.62]:
		var r := 0.76 - y * 0.115 if y < 1.0 else 0.52
		K.cyl(b, c + Vector3(0, y, 0), c + Vector3(0, y + 0.07, 0), r, r, K.METAL, 13, K.mass(-0.4, 2.0), 12)
	b.vent(c + Vector3(0, 2.3, 0), "coal")
	K.cyl(b, c + Vector3(0, 1.16, 0), c + Vector3(0, 1.23, 0), 0.94, 0.94, K.WOOD, 14, m, 12, K.WOOD[0], K.WOOD[3])
	for i in 9:
		var a := deg_to_rad(20.0) + i * TAU / 9.0
		var p := c + Vector3(cos(a), 0, sin(a)) * 0.88
		var q := c + Vector3(cos(a + TAU / 9.0), 0, sin(a + TAU / 9.0)) * 0.88
		K.beam(b, p + Vector3(0, 1.2, 0), p + Vector3(0, 1.5, 0), 0.06, K.WOOD, 16, m)
		K.beam(b, p + Vector3(0, 1.48, 0), q + Vector3(0, 1.48, 0), 0.055, K.WOOD, 17, m)
	var f := Transform3D(Basis(Vector3.UP, 0.2), c + Vector3(0.14, 0, 0.7))
	P.panel(b, f, -0.22, 0.22, 0.0, 0.42, 0.02, K.GLOW[2])
	P.panel(b, f, -0.14, 0.14, 0.0, 0.24, 0.03, K.GLOW[4])
	P.arch(b, f.translated_local(Vector3(0, 0, 0.034)), 0.0, 0.22, 0.32, 0.34, 0.66, m, 20)
	P.stairs(b, c + Vector3(-1.5, 0, 0.42), Vector3(1, 0, -0.12).normalized(), 0.94, 1.2, 0.34, 6, 24)
	# the crane and its crucible over the pit
	var k := Vector3(1.24, 0, -0.18)
	K.beam(b, k - Vector3(0, 0.1, 0), k + Vector3(0, 1.62, 0), 0.14, K.WOOD, 34, m)
	K.beam(b, k + Vector3(-0.32, 1.56, 0.16), k + Vector3(0.52, 1.56, 0.42), 0.11, K.WOOD, 35, m)
	K.beam(b, k + Vector3(0, 1.1, 0), k + Vector3(0.36, 1.52, 0.36), 0.08, K.WOOD, 36, m)
	var h := k + Vector3(0.46, 0, 0.4)
	for s in [-1.0, 1.0]:
		K.beam(b, h + Vector3(0, 1.5, 0), h + Vector3(s * 0.18, 1.02, 0), 0.05, K.METAL, 37)
	K.cyl(b, h + Vector3(0, 0.72, 0), h + Vector3(0, 1.04, 0), 0.13, 0.2, K.CLAY, 38, null, 9, K.CLAY[0], K.CLAY[1])
	K.face_round(b, h + Vector3(0, 1.052, 0), Vector3.UP, 0.15, K.GLOW[4], 39, 9)
	T.patch(b, h + Vector3(0, 0, 0.12), 0.74, 0.6, K.EARTH[4], Surf.SAND, 40)
	for i in 4:
		var at := h + Vector3([0.0, -0.42, 0.36, -0.1][i], 0, [0.0, 0.26, 0.3, 0.52][i])
		K.block(b, Transform3D(Basis(Vector3.UP, 0.2 * i), at), Vector3(0.28, 0.24 + 0.06 * (i % 2), 0.24), K.CLAY, 42 + i)
		K.face_round(b, at + Vector3(0, 0.255 + 0.06 * (i % 2), 0), Vector3.UP, 0.07, K.GLOW[3] if i == 0 else K.HOLE, 46 + i, 6)
	# the shed: copper on one side, tin on the other
	var r: Array = P.room(b, -2.26, -1.12, -1.42, -0.6, 0.0, 0.92, K.mass(-0.3, 1.1), 50)
	for s: Array in [[0.3, [Color("9a4e30"), Color("9a4e30"), Color("b8643c"), Color("cc7c4e"), Color("dc9668")]], [0.84, T.TIN]]:
		P.panel(b, r[0][0], s[0] - 0.2, s[0] + 0.2, 0.0, 0.66, 0.02, K.HOLE)
		for i in 4:
			K.block(b, Transform3D(Basis(Vector3.UP, 0.1 * i), Vector3(-2.26 + s[0] + (i % 2) * 0.17 - 0.08, (i / 2) * 0.1, -0.48)), Vector3(0.2, 0.09, 0.26), s[1], 60 + i)
	P.window(b, r[1][0], 0.56, 0.4, 0.24, 0.28, true, 64)
	P.window(b, r[2][0], 0.4, 0.4, 0.22, 0.28, true, 65)
	P.gable(b, -2.26, -1.12, -1.42, -0.6, 0.92, 0.42, "x", 66, P.WHITE, K.TILE, 0.15, 3)
	# the bull on its rollers
	P.turned(b, Vector3(-0.72, 0, 0.98), -0.12, func() -> void:
		for x: float in [-0.3, 0.05, 0.4]:
			K.trunk(b, Vector3(x, 0.08, -0.26), Vector3(x, 0.08, 0.26), 0.08, 80 + int(x * 9), null, 2, 6)
		K.block(b, Transform3D(Basis(), Vector3(0.03, 0.16, 0)), Vector3(1.0, 0.07, 0.4), K.WOOD, 84)
		_bull(b, 86))
	# scrap to melt, coal
	P.basket(b, Vector3(-1.94, 0, 0.62), 0.22, T.BRONZE, 100)
	T.shield(b, Vector3(-1.62, 0.26, 0.42), Vector3(0.2, 0.5, 1), 0.24, K.RED, T.BRONZE[4], 102)
	K.heap(b, Vector3(-1.86, 0, 1.22), 0.34, 0.24, T.COAL, 105)
	for q: Array in [[0.22, 1.3], [0.52, 1.34]]:
		T.vase(b, Vector3(q[0], 0, q[1]), 0.6, true, 106)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.stack(b, Vector3(1.96, 0, -1.2), 4, 3, Vector3(0.16, 0.09, 0.3), T.BRONZE, 500)
	T.stack(b, Vector3(1.96, 0, -0.8), 3, 2, Vector3(0.16, 0.09, 0.26), T.TIN, 514)
	P.ladder(b, Vector3(1.5, 0, -1.3), Vector3(1.12, 1.2, -1.2), 520, 5)
	T.brazier(b, Vector3(1.96, 0, 1.3), 0.46, 528)
	T.shield(b, Vector3(1.3, 0.2, 1.36), Vector3(0, 0.6, 1), 0.18, P.BLUE, T.BRONZE[4], 540)
	b.spot = Vector3(0.62, 0, 0.7)


static func _bull(b: Models.Builder, salt: int) -> void:
	var c := T.BRONZE
	var m := K.mass(0.1, 0.95)
	var o := Vector3(0, 0.23, 0)
	K.cyl(b, o + Vector3(-0.34, 0.38, 0), o + Vector3(0.28, 0.42, 0), 0.16, 0.2, c, salt, m, 9, c[2], c[2])
	for x: float in [-0.27, 0.22]:
		for z in [-0.1, 0.1]:
			K.beam(b, o + Vector3(x, 0, z), o + Vector3(x, 0.32, z), 0.08, c, salt + 1, m)
	K.beam(b, o + Vector3(0.24, 0.5, 0), o + Vector3(0.46, 0.5, 0), 0.19, c, salt + 2, m)
	K.block(b, Transform3D(Basis(Vector3.BACK, -0.3), o + Vector3(0.54, 0.34, 0)), Vector3(0.2, 0.2, 0.16), c, salt + 3, m)
	for s in [-1.0, 1.0]:
		K.beam(b, o + Vector3(0.48, 0.56, s * 0.07), o + Vector3(0.54, 0.72, s * 0.18), 0.05, c, salt + 4, m)
	K.beam(b, o + Vector3(-0.36, 0.46, 0), o + Vector3(-0.46, 0.14, 0), 0.05, c, salt + 6, m)
