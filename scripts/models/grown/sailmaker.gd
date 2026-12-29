extends RefCounted
## The sailmaker, 2x2: a loft of boards on a stone ground floor, a sail hanging out of its upper door; in front, seen from
## afar, a mast with a great sail hoisted to dry, a red emblem painted half on it. Beside it the long table where the
## cloths are sewn together, vats of paint, coils of rope.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var mid := 0.92
	var hi := 1.72
	var m := K.mass(-0.3, 1.9)
	var x0 := -1.42
	var x1 := 0.5
	var z0 := -1.42
	var z1 := -0.42
	var s: Array = P.room(b, x0, x1, z0, z1, 0.0, mid, m, 10)
	for f: Array in P.sides(x0 - 0.05, x1 + 0.05, z0 - 0.03, z1 + 0.08):  # the loft, upright boards
		var n := roundi(f[1] / 0.3)
		for i in n:
			P.panel(b, f[0], f[1] * i / n, f[1] * (i + 1) / n, mid, hi, 0.0, K.WOOD[2 + int(K.rnd(i, 30) * 1.99)], PixelArt.Surf.BOARDS)
	K.beam(b, Vector3(x0 - 0.08, mid, z1 + 0.09), Vector3(x1 + 0.08, mid, z1 + 0.09), 0.1, K.WOOD, 40, m)
	P.gable(b, x0 - 0.05, x1 + 0.05, z0, z1 + 0.08, hi, 0.46, "x", 45, K.WOOD.slice(1, 4))
	var f0: Transform3D = s[0][0]
	P.door(b, f0, 0.5, 0.4, 0.62, 60, P.BLUE)
	P.window(b, f0, 1.1, 0.4, 0.24, 0.28, false, 1)
	P.window(b, f0, 1.6, 0.4, 0.24, 0.28, false, 1)
	var up := Transform3D(Basis(), Vector3(x0, 0, z1 + 0.08))
	P.door(b, up, 1.3, 0.6, 0.62, 65, K.WOOD, true, mid + 0.06)
	for n: float in [1.0, -1.0]:  # the sail out of the loft
		P.face(b, [up * Vector3(1.06, 1.42, 0.07 + n * 0.02), up * Vector3(1.54, 1.42, 0.07 + n * 0.02), up * Vector3(1.6, 0.5, 0.34 + n * 0.02), up * Vector3(1.02, 0.46, 0.3 + n * 0.02)], P.WHITE[4 if n > 0 else 1], Vector3(0, 0.3, n), PixelArt.Surf.PLASTER)
	for q: Array in [[1, 0.5], [1, 1.4]]:
		P.window(b, s[q[0]][0], q[1], 0.4, 0.22, 0.28, true, 2)
	_mast(b, Vector3(0.98, 0, 0.42))
	# the sewing table, a sail running over it onto the ground
	P.turned(b, Vector3(-0.72, 0, 0.62), 0.08, func() -> void:
		T.table(b, 1.3, 0.44, 0.36, 100)
		P.face(b, [Vector3(-0.5, 0.375, -0.18), Vector3(0.34, 0.375, -0.18), Vector3(0.34, 0.375, 0.23), Vector3(-0.5, 0.375, 0.23)], P.WHITE[4], Vector3.UP, PixelArt.Surf.PLASTER)
		P.face(b, [Vector3(-0.5, 0.375, 0.23), Vector3(0.34, 0.375, 0.23), Vector3(0.4, 0.04, 0.42), Vector3(-0.56, 0.04, 0.42)], P.WHITE[3], Vector3(0, 0.5, 1), PixelArt.Surf.PLASTER)
		P.face(b, [Vector3(-0.1, 0.38, -0.18), Vector3(-0.06, 0.38, -0.18), Vector3(-0.05, 0.38, 0.235), Vector3(-0.1, 0.38, 0.235)], P.WHITE[1], Vector3.UP, PixelArt.Surf.PLAIN))
	for i in 5:  # rolls of cloth stacked at the wall
		var y := 0.09 + (i / 3) * 0.16
		var z := -0.16 + (i % 3) * 0.18 + (i / 3) * 0.09
		K.cyl(b, Vector3(-0.16, y, z), Vector3(0.5, y, z), 0.09, 0.09, [P.WHITE, K.RED, P.WHITE, P.BLUE, P.OCHRE][i], 170 + i, K.mass(-0.2, 0.5), 7, P.WHITE[4], P.WHITE[4])
	var last := Vector3(-1.42, 2.02, -0.3)  # little flags from the roof to the mast
	for i in 9:
		var t := (i + 1) / 9.0
		var p := Vector3(-1.42, 2.02, -0.3).lerp(Vector3(0.96, 2.5, 0.42), t) - Vector3(0, sin(t * PI) * 0.22, 0)
		K.beam(b, last, p, 0.03, P.ROPE, 180)
		var c := (last + p) * 0.5
		for n: float in [1.0, -1.0]:
			P.face(b, [c + Vector3(-0.09, 0, n * 0.008), c + Vector3(0.09, 0, n * 0.008), c + Vector3(0.01, -0.2, 0.03 + n * 0.008)], [K.RED[2], P.WHITE[4], P.BLUE[3]][i % 3], Vector3(0, 0.3, n), PixelArt.Surf.PLASTER)
		last = p
	P.coil(b, Vector3(-1.3, 0, 1.24), 0.2, 120)
	P.coil(b, Vector3(0.3, 0, 1.28), 0.17, 124)
	b.spot = Vector3(-0.42, 0, 1.24)


static func _mast(b: Models.Builder, at: Vector3) -> void:
	var m := K.mass(-0.3, 2.6)
	for s: float in [0.0, PI * 0.5]:
		K.beam(b, at + Vector3(cos(s) * 0.4, 0.05, sin(s) * 0.4), at - Vector3(cos(s) * 0.4, -0.05, sin(s) * 0.4), 0.13, K.WOOD, 130, m)
	K.cyl(b, at, at + Vector3(0, 2.55, 0), 0.08, 0.055, K.WOOD, 132, m, 7, null, K.WOOD[4])
	var y := 2.3
	K.beam(b, at + Vector3(-0.62, y, 0.05), at + Vector3(0.5, y, 0.05), 0.08, K.WOOD, 134, m)
	var x0 := at.x - 0.58
	var x1 := at.x + 0.46
	var n := 4
	for k in n:  # the sail, bellied a little by the wind
		var v0 := float(k) / n
		var v1 := float(k + 1) / n
		var z := func(v: float) -> float: return at.z + 0.08 + sin(v * PI) * 0.2
		for i in 4:
			var a := lerpf(x0, x1, i / 4.0)
			var c := lerpf(x0, x1, (i + 1) / 4.0)
			for s: float in [1.0, -1.0]:
				P.face(b, [Vector3(a, y - v0 * 1.4, z.call(v0) + s * 0.02), Vector3(c, y - v0 * 1.4, z.call(v0) + s * 0.02), Vector3(c, y - v1 * 1.4, z.call(v1) + s * 0.02), Vector3(a, y - v1 * 1.4, z.call(v1) + s * 0.02)], P.WHITE[4 if s > 0 and (i + k) % 2 == 0 else (3 if s > 0 else 1)], Vector3(0, 0.25, s), PixelArt.Surf.PLASTER)
	# the emblem: a red sun, its right half still only drawn
	var o := Vector3((x0 + x1) * 0.5, y - 0.68, at.z + 0.33)
	for i in 10:
		var a0 := PI * 0.5 + i * TAU / 10.0
		var a1 := PI * 0.5 + (i + 1) * TAU / 10.0
		var done := i < 6
		P.face(b, [o, o + Vector3(cos(a0) * 0.24, sin(a0) * 0.24, 0), o + Vector3(cos(a1) * 0.24, sin(a1) * 0.24, 0)], K.RED[2] if done else P.OCHRE[4], Vector3(0, 0.25, 1), PixelArt.Surf.PLASTER)
	for s in [-1.0, 1.0]:
		P.rope(b, at + Vector3(s * 0.05, 2.48, 0), at + Vector3(s * 0.55, 0.04, -0.4), 0.0, 150, 1)
	P.ladder(b, at + Vector3(-0.42, 0, 0.62), at + Vector3(-0.2, 1.3, 0.34), 155, 5)
	for i in 2:  # paint
		K.drum(b, at + Vector3(0.16 + i * 0.28, 0, 0.72), 0.12, 0.13, 0.2, K.WOOD, 160 + i, [K.RED[2], P.BLUE[2]][i], 8)
