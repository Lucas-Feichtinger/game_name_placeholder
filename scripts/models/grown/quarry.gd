extends RefCounted
## The marble quarry, 2x2: a white face cut in two great steps, saw marks across it. On the lower step lies a youth of
## stone twice the size of a man, still half in the rock, as one does on Naxos; a block waits on a wagon at the ramp.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.6, 1.8)
	for q: Array in [[-1.5, -0.1, -1.5, -0.86, 1.7], [-0.1, 0.92, -1.5, -0.94, 1.46], [0.92, 1.5, -1.5, -0.8, 1.78], [-1.5, 0.56, -0.86, -0.2, 0.62], [0.56, 1.5, -0.86, -0.36, 0.86]]:
		K.block(b, Transform3D(Basis(), Vector3((q[0] + q[1]) * 0.5, -0.2, (q[2] + q[3]) * 0.5)), Vector3(q[1] - q[0], q[4] + 0.2, q[3] - q[2]), T.MARBLE, 10 + int(q[4] * 9), m, 0.3)
	for q: Array in [[-1.1, 0.72, 1.6, -0.855], [-0.62, 0.66, 1.62, -0.855], [0.3, 0.66, 1.4, -0.935], [0.62, 0.66, 1.4, -0.935], [1.2, 0.9, 1.7, -0.795]]:  # cuts and grey veins
		P.panel(b, Transform3D(Basis(), Vector3(q[0], 0, q[3])), -0.025, 0.025, q[1], q[2], 0.006, T.MARBLE[0])
		P.face(b, [Vector3(q[0] + 0.1, q[1] + 0.1, q[3] + 0.006), Vector3(q[0] + 0.16, q[1] + 0.1, q[3] + 0.006), Vector3(q[0] + 0.32, q[2] - 0.2, q[3] + 0.006), Vector3(q[0] + 0.28, q[2] - 0.2, q[3] + 0.006)], T.MARBLE[1], Vector3.BACK)
	K.bush(b, Vector3(-1.2, 1.7, -1.24), 1.0, "olive")
	K.lump(b, Vector3(1.2, 1.56, -1.2), Vector3(0.3, 0.16, 0.24), T.TURF, 20, null, 7, 2)
	# the lying youth: legs, body, head, arms, all still grown to the step
	var y := 0.62
	var g := K.mass(0.4, 1.0)
	K.block(b, Transform3D(Basis(), Vector3(-0.5, y, -0.5)), Vector3(1.7, 0.07, 0.5), T.MARBLE, 24, g)
	for z: float in [-0.59, -0.41]:
		K.cyl(b, Vector3(0.28, y + 0.13, z), Vector3(-0.42, y + 0.15, z), 0.075, 0.1, T.MARBLE, 25, g, 7, T.MARBLE[4])
	K.cyl(b, Vector3(-0.38, y + 0.15, -0.5), Vector3(-0.98, y + 0.18, -0.5), 0.14, 0.2, T.MARBLE, 27, g, 8, null, T.MARBLE[3])
	K.lump(b, Vector3(-1.18, y + 0.04, -0.5), Vector3(0.15, 0.27, 0.13), T.MARBLE, 28, g, 8, 3)
	for z: float in [-0.74, -0.26]:
		K.beam(b, Vector3(-0.92, y + 0.12, z), Vector3(-0.36, y + 0.1, z), 0.1, T.MARBLE, 29, g)
	# the saw in the rock, its frame and the sun sail over the masons
	for x: float in [0.72, 1.36]:
		K.beam(b, Vector3(x, 0.86, -0.6), Vector3(x, 1.4, -0.6), 0.07, K.WOOD, 32)
	K.beam(b, Vector3(0.66, 1.38, -0.6), Vector3(1.42, 1.38, -0.6), 0.07, K.WOOD, 33)
	K.beam(b, Vector3(0.7, 0.98, -0.6), Vector3(1.38, 0.98, -0.6), 0.05, K.METAL, 34)
	for q: Array in [[-1.44, 0.16], [-0.46, 0.16], [-1.44, 0.96], [-0.46, 0.96]]:
		K.beam(b, Vector3(q[0], 0, q[1]), Vector3(q[0], 0.92 if q[1] > 0.5 else 1.08, q[1]), 0.06, K.WOOD, 36)
	K.sheet(b, Vector3(-1.5, 1.08, 0.1), Vector3(-0.4, 1.08, 0.1), Vector3(-1.5, 0.92, 1.02), Vector3(-0.4, 0.92, 1.02), 0.08, K.CLOTH, 38, null, 4, 3)
	T.block(b, Vector3(-0.98, 0, 0.56), Vector3(0.6, 0.3, 0.42), 0.1, 40)
	# the wagon on the ramp
	P.turned(b, Vector3(0.66, 0, 0.6), 0.5, func() -> void:
		K.block(b, Transform3D(Basis(), Vector3(0, 0.2, 0)), Vector3(0.62, 0.09, 1.1), K.WOOD, 44)
		for x: float in [-0.36, 0.36]:
			for z: float in [-0.34, 0.34]:
				K.cyl(b, Vector3(x - 0.05, 0.19, z), Vector3(x + 0.05, 0.19, z), 0.19, 0.19, K.WOOD, 46, null, 8, K.WOOD[3], K.WOOD[3])
		T.block(b, Vector3(0, 0.29, -0.05), Vector3(0.5, 0.42, 0.72), 0.0, 48)
		P.rope(b, Vector3(-0.27, 0.72, -0.05), Vector3(0.27, 0.72, -0.05), -0.02, 49, 2)
		K.beam(b, Vector3(0, 0.22, 0.5), Vector3(0, 0.06, 1.0), 0.07, K.WOOD, 50))
	for q: Array in [[-0.2, 1.24, 0.3], [0.1, 0.2, 0.26], [-0.66, 1.34, 0.2]]:
		T.block(b, Vector3(q[0], 0, q[1]), Vector3(q[2], q[2] * 0.7, q[2] * 0.8), q[0], 52)
	K.heap(b, Vector3(1.24, 0, 0.12), 0.26, 0.16, T.MARBLE, 56)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.barrel(b, Vector3(1.42, 0, 0.66), 500)
	T.dog(b, Vector3(1.3, 0, 1.36), 2.6, T.GOAT, 504)
	b.spot = Vector3(-0.16, 0, 0.42)
