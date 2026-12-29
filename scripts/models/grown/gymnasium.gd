extends RefCounted
## The gymnasium, 4x2: the running track bends round everything, red sand between pale kerbs, its starting beam to the
## front. Inside the bend lies the wrestling ring, on the outside of it a curved colonnade follows the runners, blue wall
## behind the columns; the winners stand in bronze and marble at the end.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var o := Vector3(-0.9, 0, 0.62)  # the middle of the bend
	var red := [Color("a2573a"), Color("b5663f"), Color("c27448")]
	var n := 10
	for lane in 3:  # the half circle, then the straights to the right
		var r0 := 0.86 + lane * 0.24
		for i in n:
			var a0 := PI * 0.5 + PI * i / n
			var a1 := PI * 0.5 + PI * (i + 1) / n
			var p := [o + Vector3(cos(a0) * r0 * 1.12, 0.02, -sin(a0) * r0), o + Vector3(cos(a1) * r0 * 1.12, 0.02, -sin(a1) * r0), o + Vector3(cos(a1) * (r0 + 0.22) * 1.12, 0.02, -sin(a1) * (r0 + 0.22)), o + Vector3(cos(a0) * (r0 + 0.22) * 1.12, 0.02, -sin(a0) * (r0 + 0.22))]
			if minf(p[2].z, p[3].z) < -1.5 or maxf(p[2].z, p[3].z) > 1.5:
				for k in 4:
					p[k].z = clampf(p[k].z, -1.5, 1.5)
			P.face(b, p, red[(lane + i) % 3], Vector3.UP, Surf.SAND)
		var z := o.z - r0 - 0.11
		P.face(b, [Vector3(-0.9, 0.02, z - 0.11), Vector3(2.0, 0.02, z - 0.11), Vector3(2.0, 0.02, z + 0.11), Vector3(-0.9, 0.02, z + 0.11)], red[lane], Vector3.UP, Surf.SAND)
	for lane in 3:  # kerbs across the start
		K.beam(b, Vector3(1.9, 0.03, o.z - 0.86 - lane * 0.24), Vector3(2.04, 0.03, o.z - 0.86 - lane * 0.24), 0.05, T.MARBLE, 8)
	K.beam(b, Vector3(2.04, 0.02, -0.98), Vector3(2.04, 0.02, -0.18), 0.09, T.MARBLE, 9)
	for z: float in [-0.94, -0.58, -0.22]:
		K.beam(b, Vector3(2.04, 0, z), Vector3(2.04, 0.5, z), 0.06, K.WOOD, 10)
	K.beam(b, Vector3(2.04, 0.42, -0.98), Vector3(2.04, 0.42, -0.18), 0.05, K.RED, 11)
	# the ring in the bend
	K.block(b, Transform3D(Basis(), o + Vector3(0.1, 0, 0.1)), Vector3(1.3, 0.09, 1.1), P.WHITE, 12)
	P.face(b, [o + Vector3(-0.46, 0.1, -0.36), o + Vector3(0.66, 0.1, -0.36), o + Vector3(0.66, 0.1, 0.56), o + Vector3(-0.46, 0.1, 0.56)], K.EARTH[4], Vector3.UP, Surf.SAND)
	# the colonnade along the back
	var m := K.mass(-0.3, 1.4)
	for part: Array in [[-2.6, -0.3, 0.98, 6], [-0.3, 1.2, 1.36, 4], [1.2, 2.96, 0.98, 5]]:
		var x0: float = part[0]
		var x1: float = part[1]
		var h: float = part[2]
		K.block(b, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, -0.2, -1.28)), Vector3(x1 - x0, 0.28, 0.5), P.FIELD, 14 + int(x0), m)
		P.panel(b, Transform3D(Basis(), Vector3(x0, 0, -1.44)), 0.0, x1 - x0, 0.08, h, 0.0, P.BLUE[2], Surf.PLASTER)
		P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(x1, 0, -1.5)), 0.0, x1 - x0, -0.2, h, 0.0, P.WHITE[2], Surf.PLASTER)
		for e: float in [x0, x1]:
			P.panel(b, Transform3D(Basis(Vector3.UP, PI / 2 if e == x1 else -PI / 2), Vector3(e, 0, -1.44 if e == x1 else -1.5)), 0.0, 0.06, 0.0, h, 0.0, P.WHITE[2], Surf.PLASTER)
		for i in part[3]:
			P.column(b, Vector3(lerpf(x0 + 0.14, x1 - 0.14, float(i) / (part[3] - 1)), 0.08, -1.1), h - 0.08, 20 + i + int(x0 * 3))
		K.block(b, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, h, -1.28)), Vector3(x1 - x0 + 0.02, 0.1, 0.52), T.MARBLE, 40 + int(x0), m)
		P.lean(b, x0 - 0.04, x1 + 0.04, -1.56, -0.96, h + 0.36, h + 0.1, 42 + int(x0))
		P.face(b, [Vector3(x0 - 0.04, h, -1.55), Vector3(x1 + 0.04, h, -1.55), Vector3(x1 + 0.04, h + 0.35, -1.55), Vector3(x0 - 0.04, h + 0.35, -1.55)], P.WHITE[1], Vector3.FORWARD, Surf.PLASTER)
	# seats in steps for those who watch, the winners, their poplar
	for k in 3:
		K.block(b, Transform3D(Basis(), Vector3(0.72, 0, 0.56 + k * 0.24)), Vector3(1.36, 0.13 + k * 0.13, 0.24), P.FIELD if k == 1 else P.WHITE, 60 + k, K.mass(-0.2, 0.6))
	K.block(b, Transform3D(Basis(), Vector3(2.0, 0, 0.62)), Vector3(0.42, 0.34, 0.42), T.MARBLE, 66)
	T.statue(b, Vector3(2.0, 0.34, 0.62), 0.94, T.BRONZE, null, 67)
	K.block(b, Transform3D(Basis(), Vector3(2.66, 0, 0.2)), Vector3(0.42, 0.34, 0.42), T.MARBLE, 76)
	T.statue(b, Vector3(2.66, 0.34, 0.2), 0.94, T.MARBLE, P.BLUE, 77, false)
	K.bush(b, Vector3(2.76, 0, 1.12), 2.4, "cypress")
	# discus, jumping weights, javelins, oil
	K.cyl(b, Vector3(2.12, 0.02, 1.26), Vector3(2.12, 0.08, 1.26), 0.17, 0.17, T.BRONZE, 86, null, 9, null, T.BRONZE[4])
	for i in 4:
		K.beam(b, Vector3(1.66 + i * 0.08, 0, -0.02), Vector3(1.6 + i * 0.1, 0.96, -0.1), 0.045, K.WOOD, 88 + i)
	for i in 3:
		T.vase(b, Vector3(1.62 + i * 0.2, 0, 1.36), 0.5, i % 2 == 0, 92 + i * 8)
	# (user, 2026-12-25: "continue with the next set of ... buildings") shields and cloths in the hall, garlands on its middle
	for x: float in [-2.13, -1.22, 1.68, 2.46]:
		T.shield(b, Vector3(x, 0.62, -1.42), Vector3.BACK, 0.17, K.RED if x < 0.0 else P.OCHRE, T.BRONZE[4], 200 + int(x * 7))
	for x: float in [-0.02, 0.92]:
		P.panel(b, Transform3D(Basis(), Vector3(x, 0, -1.42)), -0.13, 0.13, 0.3, 1.24, 0.0, K.RED[2], Surf.PLASTER)
		P.panel(b, Transform3D(Basis(), Vector3(x, 0, -1.41)), -0.13, 0.13, 0.36, 0.43, 0.0, T.BRONZE[4], Surf.PLASTER)
	for i in 3:
		var x := -0.16 + i * 0.407
		T.garland(b, Vector3(x + 0.05, 1.28, -0.99), Vector3(x + 0.36, 1.28, -0.99), 0.13, 210 + i * 10, 4)
	for x: float in [-0.3, 1.2]:  # gilded leaves on the corners of the high roof
		K.cyl(b, Vector3(x, 1.44, -0.98), Vector3(x, 1.66, -0.98), 0.045, 0.09, K.GRAIN, 240, null, 6, null, K.GRAIN[4])
	# the ring: ropes round it, a rake, a sack of sand to box with
	for x: float in [-1.42, -0.18]:
		for z: float in [0.22, 1.2]:
			K.beam(b, Vector3(x, 0.05, z), Vector3(x, 0.4, z), 0.07, K.WOOD, 244)
	P.rope(b, Vector3(-1.42, 0.36, 0.22), Vector3(-0.18, 0.36, 0.22), 0.05, 246)
	for x: float in [-1.42, -0.18]:
		P.rope(b, Vector3(x, 0.36, 0.22), Vector3(x, 0.36, 1.2), 0.05, 250)
	K.beam(b, Vector3(-2.72, 0, 0.7), Vector3(-2.72, 0.95, 0.7), 0.09, K.WOOD, 254)
	K.beam(b, Vector3(-2.76, 0.92, 0.7), Vector3(-2.3, 0.92, 0.7), 0.08, K.WOOD, 255)
	K.beam(b, Vector3(-2.36, 0.9, 0.7), Vector3(-2.36, 0.72, 0.7), 0.045, P.ROPE, 256)
	K.lump(b, Vector3(-2.36, 0.26, 0.7), Vector3(0.13, 0.46, 0.13), T.LOAF, 257, null, 8, 3)
	# cushions on the seats, prizes for the winners: a table with wreaths and a cup
	for i in 5:
		K.block(b, Transform3D(Basis(), Vector3(0.2 + i * 0.26, 0.26 if i % 2 else 0.39, 0.8 if i % 2 else 1.04)), Vector3(0.18, 0.05, 0.17), [K.RED, P.BLUE, P.OCHRE][i % 3], 260 + i)
	K.block(b, Transform3D(Basis(), Vector3(2.6, 0, -0.56)), Vector3(0.62, 0.3, 0.26), T.MARBLE, 266)
	K.cyl(b, Vector3(2.6, 0.3, -0.56), Vector3(2.6, 0.48, -0.56), 0.05, 0.12, T.BRONZE, 267, null, 8, null, T.BRONZE[1])
	for x: float in [2.4, 2.8]:
		K.cyl(b, Vector3(x, 0.3, -0.56), Vector3(x, 0.35, -0.56), 0.09, 0.09, P.GREEN, 268, null, 8, null, P.GREEN[4])
	for z: float in [-0.68, 1.3]:
		P.potted(b, Vector3(-2.82, 0, z), 1.1, z > 0.0, 270 + int(z * 3))
	b.spot = Vector3(0.4, 0, -0.4)
