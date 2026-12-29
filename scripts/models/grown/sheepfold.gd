extends RefCounted
## The sheep farm, 2x2: one round fold of dry stone fills the plot, as shepherds on the islands build them; the low
## house with its long straw roof is bent into the back of the ring, a plane tree throws shade on the shearing.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var c := Vector3(0.1, 0, 0.26)
	var n := 15
	for i in n:
		var a := deg_to_rad(-50.0) + i * TAU * 0.92 / n
		var a1 := deg_to_rad(-50.0) + (i + 1) * TAU * 0.92 / n
		if i in [4, 5, 6, 7]:  # there the house closes it
			continue
		var p0 := c + Vector3(cos(a) * 1.36, 0, -sin(a) * 1.2)
		var p1 := c + Vector3(cos(a1) * 1.36, 0, -sin(a1) * 1.2)
		P.yard_wall(b, p0, p1, 0.36, 10 + i * 3)
	K.beam(b, c + Vector3(0.62, 0.1, 1.06), c + Vector3(0.9, 0.1, 0.92), 0.06, K.WOOD, 60)  # the gate
	K.beam(b, c + Vector3(0.6, 0.28, 1.06), c + Vector3(0.9, 0.28, 0.92), 0.06, K.WOOD, 61)
	var m := K.mass(-0.3, 0.9)
	var r: Array = P.room(b, -1.2, 0.5, -1.4, -0.62, 0.0, 0.66, m, 62, P.FIELD, 0.0)
	P.door(b, r[0][0], 0.52, 0.32, 0.52, 64, P.BLUE)
	P.window(b, r[0][0], 1.02, 0.26, 0.2, 0.24, true, 65)
	P.panel(b, r[0][0], 1.24, 1.62, 0.0, 0.48, 0.02, K.HOLE)
	P.gable(b, -1.2, 0.5, -1.4, -0.62, 0.66, 0.5, "x", 66, P.FIELD, K.THATCH, 0.18, 3)
	E.tree(b, Vector3(1.12, 0, -0.98), 1.9, "oak")
	# the flock, the shepherd's dog, one sheep on the shearing board
	for q: Array in [[-0.62, 0.2, 0.3, 0], [-0.3, 0.72, 2.7, 0], [0.16, 0.3, -0.4, 0], [-0.86, 0.72, -1.0, 0], [0.18, 0.98, 0.5, 0], [-0.24, -0.1, 3.4, 1], [0.6, 0.66, 1.9, 0]]:
		P.turned(b, Vector3(q[0], 0, q[1]), q[2], func() -> void: T.sheep(b, T.BLACK if q[3] else T.WOOL, false, 80 + int(q[0] * 20)))
	K.block(b, Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.86, 0, -0.3)), Vector3(0.62, 0.12, 0.44), K.WOOD, 90)
	P.turned(b, Vector3(0.86, 0.12, -0.3), 0.3, func() -> void: T.sheep(b, T.ROSE, false, 92))
	for i in 3:
		K.lump(b, Vector3(1.28 - (i % 2) * 0.1, 0, -0.42 + i * 0.26), Vector3(0.17, 0.24, 0.15), T.WOOL, 96 + i, null, 7, 2)
	K.block(b, Transform3D(Basis(), Vector3(-0.9, 0, -0.32)), Vector3(0.62, 0.14, 0.2), P.WHITE, 99)
	P.face(b, [Vector3(-1.16, 0.15, -0.39), Vector3(-0.64, 0.15, -0.39), Vector3(-0.64, 0.15, -0.25), Vector3(-1.16, 0.15, -0.25)], P.WATER[2], Vector3.UP, Surf.PLAIN)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.sacks(b, Vector3(1.24, 0, -1.1), 3, 500, T.WOOL)
	P.basket(b, Vector3(1.0, 0, -0.76), 0.14, T.WOOL, 506)
	T.dog(b, Vector3(-1.2, 0, 1.4), 0.4, T.BLACK, 510)
	b.spot = Vector3(0.46, 0, -0.08)
