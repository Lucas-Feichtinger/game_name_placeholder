extends RefCounted
## The goat farm, 2x2: a crag in the middle of everything. The hut leans on it with a roof of turf, so the goats walk
## from the rock onto the roof; round its foot the wattle pen, a milking stand and cheeses hung up to ripen.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	for q: Array in [[0.3, -0.98, 0.72, 1.16, 0.52, 3], [0.98, -0.86, 0.56, 0.84, 0.56, 4], [0.56, -0.44, 0.56, 0.62, 0.44, 5], [1.22, -0.4, 0.34, 0.4, 0.36, 6]]:
		K.lump(b, Vector3(q[0], -0.12, q[1]), Vector3(q[2], q[3], q[4]), K.STONE, 10 + q[5], K.mass(-0.2, 1.1), 7, 3)
	for q: Array in [[0.3, 1.02, -0.98, 0.28], [1.0, 0.7, -0.88, 0.24], [0.56, 0.49, -0.42, 0.24]]:  # grass on its ledges
		K.cyl(b, Vector3(q[0], q[1], q[2]), Vector3(q[0], q[1] + 0.05, q[2]), q[3], q[3] * 0.8, T.TURF, 16, K.mass(0, 1.0), 7, null, T.TURF[3])
	var m := K.mass(-0.3, 1.1)
	var r: Array = P.room(b, -1.38, -0.2, -1.38, -0.42, 0.0, 0.78, m, 20, P.FIELD, 0.0)
	P.door(b, r[0][0], 0.42, 0.34, 0.56, 24, K.RED)
	P.window(b, r[0][0], 0.88, 0.34, 0.2, 0.24, false, 25)
	P.window(b, r[2][0], 0.48, 0.34, 0.2, 0.24, true, 26)
	P.lean(b, -1.5, -0.1, -1.44, -0.28, 1.12, 0.8, 27, T.TURF, 4)
	P.face(b, [Vector3(-1.38, 0.7, -1.38), Vector3(-1.38, 0.7, -0.42), Vector3(-1.38, 1.08, -1.38)], P.FIELD[2], Vector3.LEFT, Surf.ROCK)
	P.panel(b, r[1][0], 0.0, 1.18, 0.7, 1.08, 0.0, P.FIELD[2], Surf.ROCK)
	P.turned(b, Vector3(-0.62, 0.98, -0.92), 0.5, func() -> void: T.sheep(b, T.WOOL, true, 30))
	P.turned(b, Vector3(0.3, 1.06, -0.98), 2.6, func() -> void: T.sheep(b, T.BLACK, true, 34))
	P.turned(b, Vector3(1.0, 0.74, -0.86), -0.4, func() -> void: T.sheep(b, T.GOAT, true, 38))
	P.turned(b, Vector3(0.56, 0.52, -0.42), 3.6, func() -> void: T.sheep(b, T.WOOL, true, 42))
	# the pen in front of the rock
	var rim := [Vector3(1.46, 0, 0.06), Vector3(1.48, 0, 0.8), Vector3(1.1, 0, 1.36), Vector3(0.36, 0, 1.4), Vector3(0.02, 0, 0.96)]
	for i in rim.size() - 1:
		var n := 3
		for k in n + 1:
			var at: Vector3 = (rim[i] as Vector3).lerp(rim[i + 1], float(k) / n)
			K.beam(b, at, at + Vector3(0, 0.36, 0), 0.055, K.BARK, 50 + i + k)
		for y: float in [0.1, 0.2, 0.3]:
			K.beam(b, rim[i] + Vector3(0, y, 0), rim[i + 1] + Vector3(0, y, 0), 0.06, K.REED, 54 + i)
	P.turned(b, Vector3(0.82, 0, 0.42), 0.3, func() -> void: T.sheep(b, T.GOAT, true, 60))
	P.turned(b, Vector3(0.62, 0, 0.98), -0.5, func() -> void: T.sheep(b, T.BLACK, true, 64))
	P.turned(b, Vector3(1.1, 0, 0.86), 2.4, func() -> void: T.sheep(b, T.WOOL, true, 68))
	# milk and cheese
	P.lean(b, -1.42, -0.42, 0.24, 0.96, 0.94, 0.74, 70, K.REED, 3)
	for x: float in [-1.34, -0.5]:
		K.beam(b, Vector3(x, 0, 0.88), Vector3(x, 0.72, 0.88), 0.07, K.WOOD, 72)
		K.beam(b, Vector3(x, 0, 0.3), Vector3(x, 0.9, 0.3), 0.07, K.WOOD, 73)
	P.turned(b, Vector3(-0.92, 0, 0.52), 0.0, func() -> void: T.table(b, 0.8, 0.3, 0.34, 74))
	for i in 3:
		K.cyl(b, Vector3(-1.18 + i * 0.26, 0.34, 0.54), Vector3(-1.18 + i * 0.26, 0.44, 0.54), 0.11, 0.11, K.GRAIN, 78 + i, K.mass(0, 0.5), 8, null, K.GRAIN[4])
	for i in 3:
		T.vat(b, Vector3(-1.3 + i * 0.36, 0, 1.18 + 0.1 * (i % 2)), 0.13, 0.22, K.WOOD, P.WHITE[4], 84 + i, 7)
	for i in 9:  # the turf of the roof grows and flowers
		var x := -1.4 + 1.2 * K.rnd(i, 90)
		var z := -1.36 + 1.0 * K.rnd(i, 91)
		var y := lerpf(1.12, 0.8, (z + 1.44) / 1.16)
		K.lump(b, Vector3(x, y, z), Vector3(0.1 + 0.05 * K.rnd(i, 92), 0.12, 0.08), T.TURF if i % 3 else P.FLOWER, 93 + i, null, 6, 2)
	b.spot = Vector3(-0.2, 0, 0.66)
