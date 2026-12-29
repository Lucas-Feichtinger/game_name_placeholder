extends RefCounted
## The parchment maker, 2x2: skins stretched in frames stand in an arc round the paved yard, the light shining through
## them; the house behind is slim, with an open drying loft on top. At the side the lime pit and the scraping beam.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.9)
	var r: Array = P.room(b, -0.56, 0.56, -1.42, -0.66, 0.0, 0.94, m, 10)
	P.door(b, r[0][0], 0.36, 0.34, 0.6, 20, P.OCHRE)
	P.window(b, r[0][0], 0.84, 0.36, 0.22, 0.3, true, 21)
	P.window(b, r[2][0], 0.38, 0.36, 0.2, 0.28, true, 22)
	P.window(b, r[3][0], 0.38, 0.36, 0.2, 0.28, true, 23)
	P.window(b, r[1][0], 0.56, 0.36, 0.22, 0.28, true, 24)
	# the loft: posts and slats, skins hung inside
	K.block(b, Transform3D(Basis(), Vector3(0, 0.94, -1.04)), Vector3(1.3, 0.07, 0.94), K.WOOD, 25, m)
	for x: float in [-0.58, 0.0, 0.58]:
		for z: float in [-1.44, -0.62]:
			K.beam(b, Vector3(x, 0.98, z), Vector3(x, 1.52, z), 0.08, K.WOOD, 26, m)
	for i in 3:
		K.beam(b, Vector3(-0.6, 1.08 + i * 0.09, -0.62), Vector3(0.6, 1.08 + i * 0.09, -0.62), 0.045, K.WOOD, 30 + i, m)
	for i in 3:
		P.panel(b, Transform3D(Basis(), Vector3(-0.44 + i * 0.32, 1.02, -0.84)), 0.0, 0.24, 0.0, 0.44, 0.0, K.SACK[2 + i % 3], Surf.PLASTER)
	P.panel(b, Transform3D(Basis(), Vector3(-0.58, 1.0, -1.3)), 0.0, 1.16, 0.0, 0.5, 0.0, K.WOOD[0])
	P.gable(b, -0.6, 0.6, -1.46, -0.6, 1.52, 0.4, "x", 34, K.WOOD, K.TILE, 0.15, 3)
	# the frames, in an arc, each with a skin laced into it
	P.slabs(b, -1.4, 1.4, -0.4, 1.3, 0.016, true, 40)
	var skins := [K.SACK, T.LOAF, K.SACK, K.GRAIN, K.SACK]
	for i in 5:
		var a := deg_to_rad(-64.0 + i * 32.0)
		var at := Vector3(sin(a) * 1.22, 0, 0.92 - cos(a) * 1.08)
		P.turned(b, at, -a * 0.75, _frame.bind(b, skins[i], 0.94 - 0.1 * (i % 2), 50 + i * 9))
	# the lime pit and the beam
	T.vat(b, Vector3(-0.78, 0, 1.12), 0.34, 0.16, P.FIELD, Color("dcd6c4"), 100)
	K.sheet(b, Vector3(-0.98, 0.62, 1.0), Vector3(-0.62, 0.62, 1.0), Vector3(-0.98, 0.14, 1.06), Vector3(-0.62, 0.14, 1.06), 0.02, T.LOAF, 102, null, 2, 2)
	K.beam(b, Vector3(-1.2, 0.63, 1.0), Vector3(-0.42, 0.63, 1.0), 0.055, K.WOOD, 103)
	for x: float in [-1.18, -0.44]:
		K.beam(b, Vector3(x, 0, 1.0), Vector3(x, 0.62, 1.0), 0.06, K.WOOD, 104)
	K.trunk(b, Vector3(0.42, 0.1, 1.38), Vector3(0.5, 0.5, 0.96), 0.13, 106, null, 2, 7)
	K.sheet(b, Vector3(0.36, 0.62, 0.98), Vector3(0.64, 0.62, 0.98), Vector3(0.28, 0.24, 1.38), Vector3(0.58, 0.24, 1.38), -0.04, K.SACK, 107, null, 2, 2)
	P.basket(b, Vector3(1.12, 0, 1.2), 0.16, K.SACK, 110)
	for i in 3:
		K.cyl(b, Vector3(1.06 + i * 0.06, 0.18, 1.16 + 0.05 * (i % 2)), Vector3(1.0 + i * 0.12, 0.44, 1.18), 0.045, 0.045, K.SACK, 112 + i, null, 6, null, K.SACK[4])
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 5:  # finished sheets, rolled
		K.cyl(b, Vector3(-1.44, 0.07 + (i / 3) * 0.12, -1.1 + (i % 3) * 0.14 + (i / 3) * 0.07), Vector3(-1.0, 0.07 + (i / 3) * 0.12, -1.1 + (i % 3) * 0.14 + (i / 3) * 0.07), 0.066, 0.066, P.WHITE, 500 + i, null, 7, T.LOAF[4], T.LOAF[4])
	P.turned(b, Vector3(1.24, 0, -1.0), 2.4, func() -> void: T.sheep(b, T.GOAT, true, 508))
	P.basket(b, Vector3(0.0, 0, 0.16), 0.13, P.WHITE, 520)
	b.spot = Vector3(0.0, 0, 0.62)


static func _frame(b: Models.Builder, skin: Array, h: float, salt: int) -> void:
	var w := h * 0.42
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(s * w, 0, 0), Vector3(s * w, h + 0.06, -0.12), 0.07, K.WOOD, salt)
		K.beam(b, Vector3(s * w, h * 0.7, -0.08), Vector3(s * w, 0, -0.4), 0.05, K.WOOD, salt + 1)
	for y: float in [0.16, 1.0]:
		K.beam(b, Vector3(-w - 0.06, h * y, -0.12 * y), Vector3(w + 0.06, h * y, -0.12 * y), 0.06, K.WOOD, salt + 2)
	var pts := [[-0.72, 0.3], [-0.5, 0.42], [-0.6, 0.62], [-0.78, 0.86], [-0.2, 0.84], [0.0, 0.92], [0.2, 0.84], [0.78, 0.86], [0.6, 0.62], [0.5, 0.42], [0.72, 0.3], [0.0, 0.26]]
	for i in pts.size():
		var p: Array = pts[i]
		var q: Array = pts[(i + 1) % pts.size()]
		for n: float in [1.0, -1.0]:
			P.face(b, [Vector3(0, h * 0.58, -0.07 + 0.012 * n), Vector3(p[0] * w, p[1] * h, -0.12 * p[1] + 0.012 * n), Vector3(q[0] * w, q[1] * h, -0.12 * q[1] + 0.012 * n)], skin[3 if i % 3 else 4], Vector3(0, 0.2, n), PixelArt.Surf.PLASTER)
