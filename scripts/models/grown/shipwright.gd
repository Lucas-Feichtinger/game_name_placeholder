extends RefCounted
## The shipwright, 3x2: left the loft, stone below, boards above, a red-striped sail hanging out of it; the rest is the
## slip, heavy timbers running down to the front, and over it a frame of two trestles with a beam and a pulley. The ship on
## it is not part of the model: the game grows it there (scripts/slip.gd, Slip.AT). In front the pitch over its fire,
## bent ribs, a stack of planks.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_loft(b)
	_slip(b, Vector3(0.9, 0, 0.3))
	# pitch over a fire
	var p := Vector3(-1.82, 0, 0.42)
	K.fire(b, p, 0.95, 100)
	var top := p + Vector3(0, 0.78, 0)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		K.beam(b, p + Vector3(cos(a), 0, sin(a)) * 0.32, top, 0.055, K.WOOD, 110 + i)
	K.drum(b, p + Vector3(0, 0.24, 0), 0.14, 0.17, 0.2, K.METAL, 114, T.BLACK[0], 9)
	# ribs bent over steam, leaning on a rail; planks to season
	for x: float in [-1.36, -0.72]:
		K.beam(b, Vector3(x, 0, 0.06), Vector3(x, 0.56, 0.06), 0.08, K.WOOD, 120)
	K.beam(b, Vector3(-1.42, 0.54, 0.06), Vector3(-0.66, 0.54, 0.06), 0.08, K.WOOD, 121)
	for i in 4:
		var x := -1.28 + i * 0.16
		var last := Vector3(x, 0.02, 0.5)
		for k in 4:
			var v := (k + 1) / 4.0
			var q := Vector3(x, 0.02 + 0.86 * v, 0.5 - 0.44 * v * v)
			K.beam(b, last, q, 0.065, K.WOOD, 122 + i, K.mass(-0.2, 1.0))
			last = q
	for k in 4:
		for i in 3:
			K.block(b, Transform3D(Basis(Vector3.UP, 0.03 * (k - 1)), Vector3(-1.5 + 0.04 * k, k * 0.075, 1.12 + i * 0.13)), Vector3(1.3, 0.065, 0.115), K.WOOD.slice(1), 130 + i + k * 4, K.mass(-0.3, 0.4), 0.4)
	P.coil(b, Vector3(-0.5, 0, 1.2), 0.19, 150)
	# (user, 2026-12-25: "the next set of ... buildings") oars against the loft, a carved goose's head for a stern, an
	# anchor, logs still in their bark, a barrel of pitch, wood shavings under the bench
	for i in 4:
		var foot := Vector3(-0.6 + i * 0.045, 0, -1.3 + i * 0.24)
		K.beam(b, foot + Vector3(0.12, 0, 0), foot + Vector3(-0.04, 1.3, 0), 0.05, K.WOOD, 160 + i)
		K.block(b, Transform3D(Basis(Vector3.BACK, 0.12), foot + Vector3(-0.03, 1.2, 0)), Vector3(0.05, 0.32, 0.13), P.WHITE, 164 + i)
	T.patch(b, Vector3(-0.16, 0.012, 0.92), 0.5, 0.34, T.LOAF[4], PixelArt.Surf.SAND, 168)
	var g := Vector3(2.12, 0, 1.22)
	K.block(b, Transform3D(Basis(), g), Vector3(0.42, 0.12, 0.3), K.WOOD, 170)
	for q: Array in [[Vector3(0.0, 0.1, 0), Vector3(0.12, 0.42, 0)], [Vector3(0.12, 0.42, 0), Vector3(0.04, 0.7, 0)], [Vector3(0.04, 0.7, 0), Vector3(-0.14, 0.76, 0)]]:
		K.beam(b, g + q[0], g + q[1], 0.13, P.WHITE, 171)
	K.beam(b, g + Vector3(-0.14, 0.76, 0), g + Vector3(-0.32, 0.7, 0), 0.075, P.OCHRE, 174)
	T.logs(b, Vector3(1.52, 0, 1.36), 3, 2, 176)
	P.barrel(b, Vector3(-2.18, 0, 0.92), 186)
	var a := Vector3(0.0, 0, 1.36)  # the anchor
	K.beam(b, a + Vector3(-0.22, 0.06, 0), a + Vector3(0.26, 0.09, 0), 0.07, K.METAL, 190)
	K.beam(b, a + Vector3(0.26, 0.09, 0), a + Vector3(0.14, 0.09, -0.18), 0.06, K.METAL, 191)
	K.beam(b, a + Vector3(0.26, 0.09, 0), a + Vector3(0.14, 0.09, 0.13), 0.06, K.METAL, 192)
	K.beam(b, a + Vector3(-0.17, 0.1, -0.12), a + Vector3(-0.17, 0.1, 0.12), 0.065, K.WOOD, 193)
	b.spot = Vector3(0.6, 0, 1.16)


static func _loft(b: Models.Builder) -> void:
	var mid := 0.9
	var hi := 1.66
	var m := K.mass(-0.3, 1.9)
	var x0 := -2.24
	var x1 := -0.72
	var z0 := -1.42
	var z1 := -0.42
	var s: Array = P.room(b, x0, x1, z0, z1, 0.0, mid, m, 10)
	for f: Array in P.sides(x0 - 0.05, x1 + 0.05, z0 - 0.03, z1 + 0.08):
		var n := roundi(f[1] / 0.3)
		for i in n:
			P.panel(b, f[0], f[1] * i / n, f[1] * (i + 1) / n, mid, hi, 0.0, K.WOOD[2 + int(K.rnd(i, 30) * 1.99)], PixelArt.Surf.BOARDS)
	K.beam(b, Vector3(x0 - 0.08, mid, z1 + 0.09), Vector3(x1 + 0.08, mid, z1 + 0.09), 0.1, K.WOOD, 40, m)
	P.gable(b, x0 - 0.05, x1 + 0.05, z0, z1 + 0.08, hi, 0.52, "z", 45, K.WOOD.slice(1, 4))
	var f0: Transform3D = s[0][0]
	P.panel(b, f0, 0.44, 1.08, 0.0, 0.52, 0.03, K.HOLE)
	P.arch(b, f0.translated_local(Vector3(0, 0, 0.035)), 0.76, 0.32, 0.32, 0.46, 0.84, m, 55)
	var up := Transform3D(Basis(), Vector3(x0, 0, z1 + 0.08))
	P.door(b, up, 0.76, 0.6, 0.6, 60, K.WOOD, true, mid + 0.06)
	for i in 5:  # the sail, red and white
		var a := 0.52 + i * 0.1
		for n: float in [1.0, -1.0]:
			P.face(b, [up * Vector3(a, 1.4, 0.07 + n * 0.02), up * Vector3(a + 0.1, 1.4, 0.07 + n * 0.02), up * Vector3(a + 0.11, 0.72, 0.24 + n * 0.02), up * Vector3(a + 0.01, 0.72, 0.24 + n * 0.02)], (K.RED[2] if i % 2 == 0 else P.WHITE[4]).darkened(0.0 if n > 0 else 0.2), Vector3(0, 0.3, n), PixelArt.Surf.PLASTER)
	for q: Array in [[1, 0.42], [1, 1.1], [2, 0.5]]:
		P.window(b, s[q[0]][0], q[1], 0.4, 0.22, 0.28, true, 1)


static func _slip(b: Models.Builder, c: Vector3) -> void:
	var m := K.mass(-0.3, 0.4)
	for i in 6:  # sleepers across, two ways of timber along
		K.beam(b, c + Vector3(-1.3 + i * 0.52, 0.03, -0.52), c + Vector3(-1.3 + i * 0.52, 0.03, 0.62), 0.12, K.BARK, 200 + i, m)
	for z: float in [-0.24, 0.24]:
		K.beam(b, c + Vector3(-1.42, 0.09, z), c + Vector3(1.42, 0.09, z), 0.1, K.WOOD, 210, m)
	for x: float in [-1.0, 0.0, 1.0]:  # shores that hold the hull upright
		for s in [-1.0, 1.0]:
			K.beam(b, c + Vector3(x, 0, s * 0.72), c + Vector3(x, 0.52, s * 0.36), 0.07, K.WOOD, 212, K.mass(-0.2, 0.7))
	# the frame over it
	var y := 1.86
	var t := K.mass(-0.3, 2.0)
	for x: float in [-1.42, 1.42]:
		for s in [-1.0, 1.0]:
			K.beam(b, c + Vector3(x, -0.1, -0.3 + s * 0.62), c + Vector3(x, y, -0.3 + s * 0.06), 0.13, K.WOOD, 220 + int(x), t)
		K.beam(b, c + Vector3(x, 0.8, -0.66), c + Vector3(x, 0.8, 0.06), 0.09, K.WOOD, 224, t)
	K.beam(b, c + Vector3(-1.6, y, -0.3), c + Vector3(1.48, y, -0.3), 0.15, K.WOOD, 226, K.mass(1.0, 2.0))
	var hub := c + Vector3(0.3, y - 0.24, -0.3)
	K.cyl(b, hub - Vector3(0.05, 0, 0), hub + Vector3(0.05, 0, 0), 0.12, 0.12, K.WOOD, 228, t, 8, K.WOOD[4], K.WOOD[4])
	K.beam(b, hub + Vector3(0, 0, 0.1), hub + Vector3(0, -0.62, 0.1), 0.05, P.ROPE, 229, t)
	P.rope(b, hub + Vector3(0, 0, -0.1), c + Vector3(1.38, 0.5, -0.86), 0.06, 230, 3)
