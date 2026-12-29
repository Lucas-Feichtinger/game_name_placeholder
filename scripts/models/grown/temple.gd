extends RefCounted
## The temple, 4x2 (references/bf6d533c….jpg): its gable to the front, four columns across on three steps, a broad stair
## up the middle, the closed room behind them. Painted, as Greek temples were: a frieze of blue and red under the
## white cornice, the gable's field blue with pale figures. Right of it the holy place inside a low wall: the altar
## with its fire outside the temple, where the offerings were burnt, a bronze statue, two cypresses.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Trees := preload("res://scripts/trees.gd")

const STONE := [Color("a79c8a"), Color("c2b69f"), Color("d5c9b0"), Color("e0d5be"), Color("e6dcc8")]  # pale, warm marble
const BRONZE := [Color("4a4030"), Color("6a5a3a"), Color("8a7446"), Color("a88e52"), Color("c4aa66")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_temple(b)
	_precinct(b)
	_riches(b)
	b.spot = Vector3(1.75, 0, 1.2)  # before the altar


static func _temple(b: Models.Builder) -> void:
	var x0 := -2.95
	var x1 := 0.25
	var z0 := -1.5
	var z1 := 1.0
	var step := 0.12
	var m := K.mass(-0.4, 2.6)
	for i in 3:  # three steps all round
		var q := i * 0.11
		for s: Array in P.sides(x0 + q, x1 - q, z0 + q, z1 - q):
			P.panel(b, s[0], 0.0, s[1], i * step - (0.3 if i == 0 else 0.0), (i + 1) * step, 0.0, STONE[1 + i % 2], PixelArt.Surf.PLASTER)
		P.face(b, [Vector3(x0 + q, (i + 1) * step, z1 - q), Vector3(x1 - q, (i + 1) * step, z1 - q), Vector3(x1 - q, (i + 1) * step, z0 + q), Vector3(x0 + q, (i + 1) * step, z0 + q)], STONE[3], Vector3.UP, PixelArt.Surf.PLASTER)
	var y := step * 3
	var xm := (x0 + x1) * 0.5
	P.stairs(b, Vector3(xm, 0, z1 + 0.32), Vector3(0, 0, -1), 0.56, y - 0.02, 1.1, 5, 20, STONE)
	for s in [-1.0, 1.0]:  # the cheeks of the stair, a bowl on each
		K.block(b, Transform3D(Basis(), Vector3(xm + s * 0.66, -0.2, z1 + 0.1)), Vector3(0.2, 0.52, 0.44), STONE, 27, m)
		K.cyl(b, Vector3(xm + s * 0.66, 0.32, z1 + 0.14), Vector3(xm + s * 0.66, 0.48, z1 + 0.14), 0.06, 0.13, BRONZE, 28, K.mass(0, 0.6), 7, null, K.GLOW[3])
	# the closed room, warm red to shoulder height, a tall bronze door
	var cx0 := x0 + 0.62
	var cx1 := x1 - 0.62
	var cz := z1 - 0.95
	var h := 1.4
	for s: Array in P.sides(cx0, cx1, z0 + 0.45, cz):
		P.wall(b, s[0], 0.0, s[1], y, y + h, m, 30, P.OCHRE)
		P.panel(b, s[0], 0.0, s[1], y, y + 0.42, 0.012, P.BRICK[2], PixelArt.Surf.PLASTER)
	var f: Transform3D = P.sides(cx0, cx1, z0 + 0.45, cz)[0][0]
	P.panel(b, f, (cx1 - cx0) * 0.5 - 0.26, (cx1 - cx0) * 0.5 + 0.26, y, y + 1.05, 0.03, K.HOLE)
	for s in [-1.0, 1.0]:
		P.panel(b, f, (cx1 - cx0) * 0.5 + s * 0.26, (cx1 - cx0) * 0.5 + s * 0.42, y, y + 1.1, 0.05, STONE[3], PixelArt.Surf.PLASTER)
	# the columns: four in front and behind, three down each side
	var cl := x0 + 0.4
	var cr := x1 - 0.4
	var zf := z1 - 0.4
	var zb := z0 + 0.4
	var spots := []
	for i in 4:
		spots.append(Vector3(lerpf(cl, cr, i / 3.0), y, zf))
		spots.append(Vector3(lerpf(cl, cr, i / 3.0), y, zb))
	for k: float in [0.333, 0.667]:
		spots.append(Vector3(cl, y, lerpf(zf, zb, k)))
		spots.append(Vector3(cr, y, lerpf(zf, zb, k)))
	for p: Vector3 in spots:
		K.cyl(b, p, p + Vector3(0, h - 0.16, 0), 0.135, 0.1, STONE, 50, K.mass(-0.6, y + h), 9, null, null, 0.05)
		K.cyl(b, p + Vector3(0, h - 0.16, 0), p + Vector3(0, h - 0.07, 0), 0.1, 0.18, STONE, 51, K.mass(-0.4, y + h), 9)
		K.block(b, Transform3D(Basis(), p + Vector3(0, h - 0.08, 0)), Vector3(0.36, 0.08, 0.36), STONE, 52, K.mass(-0.4, y + h), 0.05)
	# above them: the plain beam, the painted frieze, the cornice
	var g := 0.2
	var by := y + h
	var bx0 := cl - g
	var bx1 := cr + g
	var bz0 := zb - g
	var bz1 := zf + g
	for s: Array in P.sides(bx0, bx1, bz0, bz1):
		P.panel(b, s[0], 0.0, s[1], by, by + 0.15, 0.0, STONE[3], PixelArt.Surf.PLASTER)
		P.panel(b, s[0], 0.0, s[1], by + 0.15, by + 0.36, 0.0, P.BRICK[2], PixelArt.Surf.PLASTER)
		var n: int = roundi(s[1] / 0.36)
		for i in n + 1:  # blue between the red
			var x := clampf(s[1] * i / n, 0.08, s[1] - 0.08)
			P.panel(b, s[0], x - 0.08, x + 0.08, by + 0.15, by + 0.36, 0.015, P.BLUE[2], PixelArt.Surf.PLASTER)
		P.panel(b, s[0], -0.1, s[1] + 0.1, by + 0.36, by + 0.46, 0.1, STONE[4], PixelArt.Surf.PLASTER)
	P.face(b, [Vector3(bx0, by, bz0), Vector3(bx1, by, bz0), Vector3(bx1, by, bz1), Vector3(bx0, by, bz1)], K.WOOD[1], Vector3.DOWN)
	# the roof and its two gables, the field blue, the figures pale, a gilded ornament on the peak
	var t := by + 0.46
	var rise := 0.72
	P.gable(b, bx0, bx1, bz0, bz1, t, rise, "z", 70, P.BLUE.slice(1, 4), K.TILE, 0.14, 5)
	for s in [-1.0, 1.0]:  # white mouldings along the slants
		K.beam(b, Vector3(xm + s * ((bx1 - bx0) * 0.5 + 0.12), t - 0.02, bz1 + 0.12), Vector3(xm, t + rise + 0.02, bz1 + 0.12), 0.1, STONE.slice(2), 75, K.mass(t - 1.0, t + rise))
	# the gable's figures: the god in the middle with a spear and a gilded shield, two who kneel, two lying in the corners
	var gz := bz1 + 0.05
	var gm := K.mass(t - 1.0, t + 0.6)
	for q: Array in [[0.0, 0.34], [-0.32, 0.22], [0.32, 0.22]]:
		K.cyl(b, Vector3(xm + q[0], t + 0.03, gz), Vector3(xm + q[0], t + 0.03 + q[1], gz), 0.075, 0.05, STONE.slice(2), 80, gm, 6)
		K.lump(b, Vector3(xm + q[0], t + 0.02 + q[1], gz), Vector3(0.055, 0.12, 0.055), STONE.slice(2), 81, gm, 6, 2)
	K.beam(b, Vector3(xm + 0.13, t + 0.03, gz), Vector3(xm + 0.13, t + 0.46, gz), 0.045, T.BRONZE, 82)
	K.face_round(b, Vector3(xm - 0.07, t + 0.2, gz + 0.09), Vector3.BACK, 0.09, T.BRONZE[4], 83, 9)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(xm + s * 0.5, t + 0.09, gz), Vector3(xm + s * 0.78, t + 0.06, gz), 0.1, STONE.slice(2), 84, gm)
		K.lump(b, Vector3(xm + s * 0.5, t + 0.1, gz), Vector3(0.055, 0.12, 0.055), STONE.slice(2), 85, gm, 6, 2)
	K.cyl(b, Vector3(xm, t + rise + 0.05, bz1 + 0.12), Vector3(xm, t + rise + 0.3, bz1 + 0.12), 0.06, 0.13, K.GRAIN, 85, null, 6, null, K.GRAIN[4])
	for s in [-1.0, 1.0]:
		K.cyl(b, Vector3(xm + s * ((bx1 - bx0) * 0.5 + 0.1), t, bz1 + 0.12), Vector3(xm + s * ((bx1 - bx0) * 0.5 + 0.1), t + 0.18, bz1 + 0.12), 0.05, 0.09, K.GRAIN, 86, null, 6, null, K.GRAIN[4])


static func _precinct(b: Models.Builder) -> void:
	P.yard_wall(b, Vector3(0.55, 0, -1.45), Vector3(3.08, 0, -1.45), 0.34, 100)
	P.yard_wall(b, Vector3(3.05, 0, -1.4), Vector3(3.05, 0, 0.85), 0.34, 120)
	# the altar on its step, horned ends, the fire
	var a := Vector3(1.75, 0, 0.35)
	K.block(b, Transform3D(Basis(), a - Vector3(0, 0.1, 0)), Vector3(1.25, 0.2, 0.85), STONE, 140, K.mass(-0.3, 0.5), 0.1)
	K.block(b, Transform3D(Basis(), a + Vector3(0, 0.1, 0)), Vector3(0.9, 0.38, 0.5), STONE, 145, K.mass(-0.2, 0.7), 0.1)
	K.block(b, Transform3D(Basis(), a + Vector3(0, 0.22, 0)), Vector3(0.92, 0.1, 0.52), P.BRICK, 148, K.mass(-0.2, 0.6), 0.1)
	K.block(b, Transform3D(Basis(), a + Vector3(0, 0.48, 0)), Vector3(1.0, 0.08, 0.6), STONE, 150, K.mass(-0.6, 0.6), 0.1)
	for i in 3:
		K.beam(b, a + Vector3(-0.2 + i * 0.2, 0.59, -0.16), a + Vector3(-0.14 + i * 0.14, 0.62, 0.16), 0.07, K.BARK, 153 + i)
	K.lump(b, a + Vector3(0, 0.57, 0), Vector3(0.22, 0.12, 0.15), K.GLOW, 157, null, 7, 2)
	for i in 3:
		var o := Vector3(-0.11 + i * 0.11, 0, 0.02 * i)
		K.piece(b, [a + o + Vector3(-0.07, 0.62, 0.05), a + o + Vector3(0.07, 0.62, 0.05), a + o + Vector3(0.02, 0.92 + 0.12 * (i % 2), 0.05)], K.GLOW[3 + i % 2], Vector3(0, 0.6, 1))
	# the bronze god on his tall base
	var s := Vector3(1.35, 0, -0.85)
	K.block(b, Transform3D(Basis(), s - Vector3(0, 0.1, 0)), Vector3(0.52, 0.2, 0.52), STONE, 160, K.mass(-0.3, 0.8), 0.1)
	K.block(b, Transform3D(Basis(), s + Vector3(0, 0.1, 0)), Vector3(0.36, 0.55, 0.36), STONE, 163, K.mass(-0.3, 0.8), 0.1)
	var m := K.mass(0.4, 1.5)
	for k in [-1.0, 1.0]:
		K.beam(b, s + Vector3(k * 0.06, 0.65, 0), s + Vector3(k * 0.05, 0.98, 0), 0.09, BRONZE, 165, m)
	K.cyl(b, s + Vector3(0, 0.95, 0), s + Vector3(0, 1.28, 0), 0.09, 0.13, BRONZE, 167, m, 7, null, BRONZE[3])
	K.lump(b, s + Vector3(0, 1.29, 0), Vector3(0.08, 0.17, 0.08), BRONZE, 168, m, 6, 2)
	K.beam(b, s + Vector3(0.1, 1.22, 0), s + Vector3(0.32, 1.3, 0.05), 0.07, BRONZE, 169, m)
	K.beam(b, s + Vector3(0.32, 0.72, 0.05), s + Vector3(0.32, 1.62, 0.05), 0.045, BRONZE, 170, m)  # his spear
	K.beam(b, s + Vector3(-0.1, 1.2, 0), s + Vector3(-0.18, 0.94, 0.05), 0.07, BRONZE, 171, m)
	# offerings by the wall, trees
	for i in 2:
		P.amphora(b, Vector3(2.4 + i * 0.2, 0, -1.24), Vector3.UP, 180 + i * 5)
	Trees.into(b, "cypress", 0, Vector3(2.75, 0, -1.05), 2.2)
	Trees.into(b, "cypress", 1 % Trees.count("cypress"), Vector3(0.72, 0, -1.2), 1.8)


## What the city has given its god (user, 2026-12-25: "polish them"): gilded shields on the beam, garlands from column to
## column, tripods with fire by the stair, a floor with a painted border in
## the holy place, a table of offerings, a marble maiden across from the bronze god.
static func _riches(b: Models.Builder) -> void:
	var front := 0.8  # the front of the beam, see _temple
	var y := 1.76
	var cl := -2.55
	var cr := -0.15
	for i in 4:
		var x := lerpf(cl, cr, i / 3.0)
		K.face_round(b, Vector3(x, y + 0.255, front + 0.035), Vector3.BACK, 0.13, T.BRONZE[4], 200 + i, 10)
		K.face_round(b, Vector3(x, y + 0.255, front + 0.045), Vector3.BACK, 0.06, P.BRICK[2], 204 + i, 8)
		if i == 3:
			continue
		var to := lerpf(cl, cr, (i + 1) / 3.0)
		var last := Vector3(x + 0.12, y - 0.2, front + 0.0)
		for k in range(1, 6):  # a garland, flowers in its middle
			var t := k / 5.0
			var p := Vector3(lerpf(x + 0.12, to - 0.12, t), y - 0.2 - sin(t * PI) * 0.17, front)
			K.beam(b, last, p, 0.075, P.GREEN, 210 + i * 6 + k)
			last = p
		K.lump(b, Vector3((x + to) * 0.5, y - 0.44, front + 0.02), Vector3(0.09, 0.13, 0.06), P.FLOWER, 240 + i, null, 6, 2)
	for s: float in [-1.0, 1.0]:  # the tripods
		var at := Vector3(-1.35 + s * 1.2, 0, 1.28)
		for i in 3:
			var a := i * TAU / 3.0 + 0.5
			K.beam(b, at + Vector3(cos(a) * 0.15, 0, sin(a) * 0.15), at + Vector3(cos(a) * 0.1, 0.42, sin(a) * 0.1), 0.05, T.BRONZE, 250 + i)
		K.cyl(b, at + Vector3(0, 0.38, 0), at + Vector3(0, 0.5, 0), 0.08, 0.17, T.BRONZE, 254, null, 8, null, K.GLOW[3])
		K.fire(b, Vector3(-1.35 + s * 1.2, 0.5, 1.28), 0.55, 256 + int(s))
	# the floor round the altar, bordered in blue and red
	for q: Array in [[0.62, 2.98, -0.5, 1.12, P.BLUE[2], 0.022], [0.7, 2.9, -0.42, 1.04, STONE[3], 0.026], [0.86, 2.74, -0.26, 0.88, P.BRICK[2], 0.03], [0.91, 2.69, -0.21, 0.83, STONE[2], 0.034]]:
		P.face(b, [Vector3(q[0], q[5], q[2]), Vector3(q[1], q[5], q[2]), Vector3(q[1], q[5], q[3]), Vector3(q[0], q[5], q[3])], q[4], Vector3.UP, PixelArt.Surf.PLASTER)
	# offerings: a low table with bread, fruit and a jug
	K.block(b, Transform3D(Basis(), Vector3(2.62, 0, -0.62)), Vector3(0.56, 0.24, 0.24), STONE, 270, K.mass(-0.3, 0.6))
	P.basket(b, Vector3(2.46, 0.24, -0.62), 0.09, T.LOAF, 272)
	P.basket(b, Vector3(2.7, 0.24, -0.62), 0.09, K.RED, 276)
	# the marble maiden
	K.block(b, Transform3D(Basis(), Vector3(2.05, 0, -0.95)), Vector3(0.34, 0.46, 0.34), STONE, 280, K.mass(-0.3, 0.8), 0.1)
	T.statue(b, Vector3(2.05, 0.46, -0.95), 0.86, T.MARBLE, P.BLUE, 284)
