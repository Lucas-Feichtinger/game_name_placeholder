extends RefCounted
## The limestone quarry, 2x2; the game turns its back right corner to the rock. There the face, high steps of pale stone
## with the lines of the saw and wedges in a crack; left of it a crane of three legs with a block in the air; in front an ox
## before a sledge on rollers, and the finished blocks in a stack.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")

const LIME := [Color("a89c84"), Color("bdb096"), Color("cfc2a6"), Color("dccfb4"), Color("e6dbc2")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.6)
	# the face in steps, each cut into blocks
	for q: Array in [[0.12, 1.58, -1.55, -1.12, 1.42], [0.34, 1.58, -1.12, -0.7, 0.94], [0.62, 1.58, -0.7, -0.3, 0.48]]:
		var n := roundi((q[1] - q[0]) / 0.5)
		for i in n:
			var a := lerpf(q[0], q[1], float(i) / n)
			var c := lerpf(q[0], q[1], float(i + 1) / n)
			var h: float = q[4] * (0.96 + K.rnd(i, int(q[4] * 10)) * 0.08)
			K.block(b, Transform3D(Basis(), Vector3((a + c) * 0.5, -0.2, (q[2] + q[3]) * 0.5)), Vector3(c - a - 0.03, h + 0.2, q[3] - q[2]), LIME, 10 + i + int(q[4] * 40), m, 0.2)
			P.panel(b, Transform3D(Basis(), Vector3(a, 0, q[3])), 0.0, c - a - 0.03, h - 0.46, h - 0.42, 0.012, LIME[0])  # the saw's line
	for i in 3:
		K.beam(b, Vector3(0.86 + i * 0.14, 0.9, -0.9), Vector3(0.86 + i * 0.14, 1.06, -0.9), 0.06, K.WOOD, 40 + i)
	# the crane with its block
	P.turned(b, Vector3(-0.78, 0, -0.72), 0.3, func() -> void:
		T.tripod(b, 1.72, 0.62, 50)
		K.beam(b, Vector3(0, 1.42, 0), Vector3(0, 0.98, 0), 0.05, P.ROPE, 57, m)
		for e in [-1.0, 1.0]:
			K.beam(b, Vector3(0, 0.98, 0), Vector3(e * 0.18, 0.8, 0), 0.05, P.ROPE, 58, m)
		K.block(b, Transform3D(Basis(Vector3.UP, 0.2), Vector3(0, 0.5, 0)), Vector3(0.44, 0.32, 0.34), LIME, 59, K.mass(0.2, 0.9)))
	# the ox and the sledge
	P.turned(b, Vector3(-0.62, 0, 0.72), PI + 0.12, func() -> void:
		T.beast(b, true, 70)
		for e in [-1.0, 1.0]:
			P.rope(b, Vector3(0.2, 0.44, e * 0.19), Vector3(-0.72, 0.14, e * 0.18), 0.03, 80, 2)
			K.beam(b, Vector3(-0.7, 0.12, e * 0.18), Vector3(-1.4, 0.12, e * 0.18), 0.1, K.WOOD, 82)
		for i in 3:
			K.cyl(b, Vector3(-0.82 - i * 0.24, 0.05, -0.28), Vector3(-0.82 - i * 0.24, 0.05, 0.28), 0.055, 0.055, K.BARK, 84 + i, null, 6, K.WOOD[4], K.WOOD[4])
		K.block(b, Transform3D(Basis(), Vector3(-1.06, 0.17, 0)), Vector3(0.52, 0.34, 0.36), LIME, 88, K.mass(-0.2, 0.7)))
	# the stack
	for q: Array in [[1.0, 0.0, 0.92, 0.06], [1.0, 0.0, 1.28, -0.04], [1.42, 0.0, 1.06, 0.1], [1.06, 0.26, 1.08, 0.2]]:
		K.block(b, Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1], q[2])), Vector3(0.4, 0.26, 0.32), LIME, 100 + int(q[2] * 20), K.mass(-0.3, 0.6), 0.25)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.turned(b, Vector3(-0.86, 0, 0.14), 0.1, func() -> void: T.beast(b, false, 500))  # the mule that carries it away
	for z: float in [-0.02, 0.3]:
		P.basket(b, Vector3(-0.98, 0.32, z), 0.13, P.WHITE, 510)
	P.barrel(b, Vector3(-0.2, 0, -1.36), 516)
	for i in 3:
		T.block(b, Vector3(-1.3 + i * 0.36, 0 , -1.34), Vector3(0.3, 0.2, 0.24), 0.1 * i, 520 + i)
	b.spot = Vector3(0.52, 0, 0.12)
