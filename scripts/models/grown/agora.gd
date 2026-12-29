extends RefCounted
## The agora, 3x2: the open place of a Greek town, for buying and for talking. Across the back a stoa, a long tiled hall
## on columns with shop doors in its shade; at its end the small round tholos under a cone roof, where the weights and
## coins were kept. In the open middle a bronze statue on steps; three stalls under striped awnings, each its own dye.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Trees := preload("res://scripts/trees.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_stoa(b)
	_tholos(b, Vector3(1.72, 0, -0.86))
	_statue(b, Vector3(-0.22, 0, 0.34))
	P.turned(b, Vector3(-1.66, 0, 0.68), 0.3, func() -> void: T.stall(b, K.RED[2], T.FRUIT, 300))
	P.turned(b, Vector3(1.75, 0, 0.5), -0.4, func() -> void: T.stall(b, P.BLUE[2], T.FISHES, 340))
	P.turned(b, Vector3(0.86, 0, 0.98), -0.12, func() -> void: T.stall(b, P.OCHRE[2], T.CLOTHS, 380))
	P.slabs(b, -2.3, 2.3, -0.3, 1.5, 0.02, true, 420)
	P.potted(b, Vector3(0.72, 0.02, -0.12), 1.0, true, 430)
	# (user, 2026-12-25: "the next set of ... buildings") garlands along the hall, pennants to the round house, pots on a
	# carpet, baskets at the stalls, flowers round the speaker
	for i in 7:
		var x := lerpf(-2.15, 0.85, i / 7.0)
		if i % 2 == 0:
			T.garland(b, Vector3(x + 0.05, 1.12, -0.3), Vector3(x + 0.38, 1.12, -0.3), 0.12, 500 + i * 10, 4)
	var from := Vector3(-2.1, 1.42, -0.2)
	var to := Vector3(1.72, 1.86, -0.8)
	var last := from
	for i in 13:
		var t := (i + 1) / 13.0
		var p := from.lerp(to, t) - Vector3(0, sin(t * PI) * 0.12, -sin(t * PI) * 0.34)
		K.beam(b, last, p, 0.03, P.ROPE, 580)
		var c := (last + p) * 0.5
		for n: float in [1.0, -1.0]:
			P.face(b, [c + Vector3(-0.1, 0, n * 0.008), c + Vector3(0.1, 0, n * 0.008), c + Vector3(0.0, -0.22, 0.03 + n * 0.008)], [K.RED[2], P.WHITE[4], P.BLUE[3], P.OCHRE[3]][i % 4], Vector3(0, 0.3, n), PixelArt.Surf.PLASTER)
		last = p
	P.face(b, [Vector3(-2.2, 0.035, -0.16), Vector3(-1.2, 0.035, -0.16), Vector3(-1.2, 0.035, 0.22), Vector3(-2.2, 0.035, 0.22)], K.RED[1], Vector3.UP, PixelArt.Surf.PLASTER)
	P.face(b, [Vector3(-2.12, 0.04, -0.1), Vector3(-1.28, 0.04, -0.1), Vector3(-1.28, 0.04, 0.16), Vector3(-2.12, 0.04, 0.16)], P.OCHRE[3], Vector3.UP, PixelArt.Surf.PLASTER)
	for i in 4:
		T.vase(b, Vector3(-2.02 + i * 0.22, 0.04, 0.03), 0.42 + 0.1 * (i % 2), i % 2 == 0, 590 + i * 8)
	P.basket(b, Vector3(-2.2, 0.02, 1.2), 0.14, P.GREEN, 630)
	P.basket(b, Vector3(1.42, 0.02, 1.32), 0.13, K.RED, 634)
	P.basket(b, Vector3(2.24, 0.02, 1.0), 0.13, T.LOAF, 638)
	for s: float in [-1.0, 1.0]:
		P.potted(b, Vector3(-0.22 + s * 0.62, 0.02, 0.62), 0.8, true, 642 + int(s) * 4)
	b.spot = Vector3(-0.75, 0.02, 1.12)


static func _stoa(b: Models.Builder) -> void:
	var x0 := -2.25
	var x1 := 0.95
	var z0 := -1.46
	var wall := -0.92
	var h := 1.3
	var m := K.mass(-0.4, 1.5)
	var s: Array = P.fine_room(b, x0, x1, z0, wall, h, m, 10, P.BLUE)
	for i in 4:
		var x := 0.42 + i * 0.78
		P.panel(b, s[0][0], x - 0.17, x + 0.17, 0.0, 0.78, 0.03, K.HOLE)
		P.panel(b, s[0][0], x - 0.22, x + 0.22, 0.78, 0.86, 0.04, P.BRICK[2], PixelArt.Surf.PLASTER)
		P.window(b, s[1][0], x, 0.7, 0.2, 0.26, false, i)
	var zc := -0.38
	P.gable(b, x0, x1, z0, zc + 0.04, h, 0.5, "x", 30, P.WHITE, K.TILE, 0.12, 5)
	P.face(b, [Vector3(x0, h - 0.02, wall), Vector3(x1, h - 0.02, wall), Vector3(x1, h - 0.02, zc), Vector3(x0, h - 0.02, zc)], K.WOOD[1], Vector3.DOWN)
	for f: Array in P.sides(x0, x1, zc - 0.08, zc + 0.04):
		P.panel(b, f[0], 0.0, f[1], h - 0.18, h, 0.0, P.WHITE[4], PixelArt.Surf.PLASTER)
	for i in 8:
		P.column(b, Vector3(lerpf(x0 + 0.1, x1 - 0.1, i / 7.0), 0.0, zc), h - 0.18, 50 + i)


static func _tholos(b: Models.Builder, at: Vector3) -> void:
	var n := 12
	var h := 1.12
	var r := 0.46
	var m := K.mass(-0.4, 1.4)
	K.drum(b, at - Vector3(0, 0.2, 0), 0.68, 0.66, 0.28, P.WHITE, 100, P.WHITE[3], 14, K.mass(-0.5, 0.3))
	K.cyl(b, at + Vector3(0, 0.08, 0), at + Vector3(0, h, 0), r, r, P.WHITE, 101, m, n, null, null, 0.08)
	K.cyl(b, at + Vector3(0, 0.08, 0), at + Vector3(0, 0.36, 0), r + 0.012, r + 0.012, P.BRICK.slice(1, 4), 102, m, n)
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		P.column(b, at + Vector3(sin(a) * 0.58, 0.08, cos(a) * 0.58), h - 0.16, 110 + i)
	P.panel(b, Transform3D(Basis(), at + Vector3(0, 0, r)), -0.15, 0.15, 0.08, 0.82, 0.03, P.BLUE[1], PixelArt.Surf.BOARDS)
	K.cyl(b, at + Vector3(0, h - 0.1, 0), at + Vector3(0, h + 0.05, 0), 0.7, 0.72, P.WHITE, 120, m, 14)
	for k in 3:  # the cone of tiles, ring over ring
		var r0 := 0.8 - k * 0.25
		for i in 14:
			var a0 := i * TAU / 14.0
			var a1 := (i + 1) * TAU / 14.0
			var y0 := h + 0.02 + k * 0.2
			var q := [at + Vector3(sin(a0) * r0, y0, cos(a0) * r0), at + Vector3(sin(a1) * r0, y0, cos(a1) * r0), at + Vector3(sin(a1) * (r0 - 0.25), y0 + 0.2, cos(a1) * (r0 - 0.25)), at + Vector3(sin(a0) * (r0 - 0.25), y0 + 0.2, cos(a0) * (r0 - 0.25))]
			P.face(b, q, K.shade(K.TILE, K.mass(h - 0.3, h + 0.8), y0 + 0.1, 0.7, 130 + i + k * 5, 0.24), Vector3(sin((a0 + a1) * 0.5), 1.1, cos((a0 + a1) * 0.5)))
	K.cyl(b, at + Vector3(0, h + 0.56, 0), at + Vector3(0, h + 0.82, 0), 0.06, 0.1, K.GRAIN, 180, null, 6, null, K.GRAIN[4])


static func _statue(b: Models.Builder, at: Vector3) -> void:
	const BRONZE := [Color("4a4030"), Color("6a5a3a"), Color("8a7446"), Color("a88e52"), Color("c4aa66")]
	for i in 3:
		K.block(b, Transform3D(Basis(), at + Vector3(0, i * 0.1 - 0.1, 0)), Vector3(0.95 - i * 0.2, 0.2, 0.8 - i * 0.18), P.WHITE, 200 + i, K.mass(-0.5, 0.5), 0.08)
	K.block(b, Transform3D(Basis(), at + Vector3(0, 0.3, 0)), Vector3(0.36, 0.42, 0.32), P.WHITE, 205, K.mass(-0.3, 0.8), 0.08)
	var y := 0.72
	var m := K.mass(y - 0.2, y + 0.9)
	for k in [-1.0, 1.0]:
		K.beam(b, at + Vector3(k * 0.07, y, 0.03 * k), at + Vector3(k * 0.05, y + 0.36, 0), 0.1, BRONZE, 210, m)
	K.cyl(b, at + Vector3(0, y + 0.32, 0), at + Vector3(0, y + 0.68, 0), 0.1, 0.15, BRONZE, 212, m, 7, null, BRONZE[3])
	K.lump(b, at + Vector3(0, y + 0.7, 0), Vector3(0.09, 0.19, 0.09), BRONZE, 213, m, 6, 2)
	K.beam(b, at + Vector3(0.12, y + 0.62, 0), at + Vector3(0.36, y + 0.82, 0.05), 0.08, BRONZE, 214, m)  # his arm raised to speak
	K.beam(b, at + Vector3(-0.13, y + 0.6, 0), at + Vector3(-0.18, y + 0.32, 0.08), 0.08, BRONZE, 215, m)
	K.beam(b, at + Vector3(-0.12, y + 0.66, 0.08), at + Vector3(0.08, y + 0.36, 0.1), 0.09, BRONZE.slice(2), 216, m)  # the cloak over his shoulder
