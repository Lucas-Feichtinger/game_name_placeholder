extends RefCounted
## The stonemason, 2x2: an open work hall on pale columns; before it, free in the yard, an arch half built, its stones
## still resting on the wooden frame; a column drum being smoothed, blocks sorted by size, a crane of three legs.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	T.hall(b, -1.42, 0.62, -1.42, -0.44, 1.32, 0.46, 4, true, 10)
	# in the hall: a slab on trestles, a relief leaning at the wall
	for x: float in [-1.0, -0.5]:
		K.block(b, Transform3D(Basis(), Vector3(x, 0, -0.72)), Vector3(0.12, 0.34, 0.36), K.WOOD, 50, K.mass(-0.2, 0.5))
	T.block(b, Vector3(-0.75, 0.34, -0.72), Vector3(0.86, 0.16, 0.42), 0.0, 52)
	T.block(b, Vector3(0.22, 0, -0.8), Vector3(0.42, 0.62, 0.14), 0.1, 55)
	P.panel(b, Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.22, 0, -0.72)), -0.13, 0.13, 0.14, 0.5, 0.0, P.BLUE[2], PixelArt.Surf.PLASTER)
	_arch(b, Vector3(0.82, 0, 0.5))
	# the crane behind it, a stone going up
	P.turned(b, Vector3(1.14, 0, -0.78), 0.2, func() -> void:
		T.tripod(b, 1.9, 0.42, 80)
		K.beam(b, Vector3(0, 1.6, 0), Vector3(0, 1.2, 0), 0.05, P.ROPE, 86)
		K.block(b, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, 0.96, 0)), Vector3(0.3, 0.24, 0.24), P.WHITE, 87, K.mass(0.4, 1.3)))
	# the yard: a drum lying, blocks by size
	K.cyl(b, Vector3(-1.22, 0.24, 0.5), Vector3(-0.72, 0.24, 0.42), 0.24, 0.23, P.WHITE, 90, K.mass(-0.3, 0.6), 11, P.WHITE[3], P.WHITE[4])
	for x: float in [-1.12, -0.8]:
		K.block(b, Transform3D(Basis(), Vector3(x, 0, 0.72)), Vector3(0.1, 0.09, 0.14), K.WOOD, 92)
	for q: Array in [[-1.24, 1.18, 0.36, 0.28], [-0.86, 1.2, 0.3, 0.22], [-0.54, 1.2, 0.24, 0.17]]:
		T.block(b, Vector3(q[0], 0, q[1]), Vector3(q[2], q[3], q[2] * 0.85), 0.08, 95 + int(q[2] * 30))
	# white dust and chips where they work, a capital half carved, a statue still in its block, hammer and chisel
	T.patch(b, Vector3(-0.3, 0.015, 0.95), 0.62, 0.42, P.WHITE[2], PixelArt.Surf.PLASTER, 100)
	for i in 6:
		K.block(b, Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(-0.52 + K.rnd(i, 101) * 0.75, 0, 0.72 + K.rnd(i, 102) * 0.5)), Vector3(0.09, 0.06, 0.08), P.WHITE, 103 + i)
	K.block(b, Transform3D(Basis(), Vector3(0.16, 0, 1.22)), Vector3(0.38, 0.26, 0.34), P.WHITE, 112, K.mass(-0.3, 0.9), 0.2)
	T.statue(b, Vector3(0.16, 0.22, 1.22), 0.72, T.MARBLE, null, 114, false)
	K.block(b, Transform3D(Basis(), Vector3(-0.3, 0, -0.12)), Vector3(0.3, 0.14, 0.3), P.WHITE, 120)
	K.cyl(b, Vector3(-0.3, 0.14, -0.12), Vector3(-0.3, 0.3, -0.12), 0.12, 0.22, P.WHITE, 121, null, 9, null, P.WHITE[4])
	P.ladder(b, Vector3(1.42, 0, 0.98), Vector3(1.3, 1.05, 0.56), 124, 4)
	b.spot = Vector3(-0.22, 0, 0.62)


static func _arch(b: Models.Builder, at: Vector3) -> void:
	var m := K.mass(-0.3, 1.7)
	var r := 0.4
	var spring := 0.72
	for s in [-1.0, 1.0]:  # the piers, three courses each
		for k in 3:
			K.block(b, Transform3D(Basis(), at + Vector3(s * (r + 0.13), k * 0.24, 0)), Vector3(0.28 - 0.015 * (k % 2), 0.235, 0.34), P.WHITE, 60 + k, m, 0.25)
	# the stones of the arch, from the left up over the middle; the rest is still missing
	for i in 7:
		if i in [5, 6]:
			continue
		var a := PI - (i + 0.5) * PI / 7.0
		var c := at + Vector3(cos(a) * (r + 0.13), spring + sin(a) * (r + 0.13), 0)
		K.block(b, Transform3D(Basis(Vector3.BACK, a - PI * 0.5), c - Vector3(cos(a), sin(a), 0) * 0.13), Vector3(0.22, 0.26, 0.34), P.WHITE, 66 + i, m, 0.3)
	# the frame of wood under it
	for i in 7:
		var a0 := PI * i / 7.0
		var a1 := PI * (i + 1) / 7.0
		K.beam(b, at + Vector3(cos(a0) * (r - 0.05), spring + sin(a0) * (r - 0.05), 0), at + Vector3(cos(a1) * (r - 0.05), spring + sin(a1) * (r - 0.05), 0), 0.08, K.WOOD, 74, m)
	K.beam(b, at + Vector3(-r + 0.04, spring - 0.02, 0), at + Vector3(r - 0.04, spring - 0.02, 0), 0.08, K.WOOD, 75, m)
	for x: float in [-0.3, 0.0, 0.3]:
		K.beam(b, at + Vector3(x, 0, 0), at + Vector3(x, spring + (0.32 if x == 0.0 else 0.18), 0), 0.08, K.WOOD, 76, m)
