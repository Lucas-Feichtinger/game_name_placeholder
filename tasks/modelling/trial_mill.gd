# Throwaway code of the trial in before_after.png (2026-12-21). Not part of the game: tasks/ is ignored by Godot.
# KIT.md says how the real functions look; take the method (shade, wall, roof, lump), not the code.
extends RefCounted
const G := preload("res://scripts/grown_kit.gd")
const Trees := preload("res://scripts/trees.gd")
const S := PixelArt.Surf
const PLASTER := [Color("8d7a68"), Color("b39c7c"), Color("d2bd95"), Color("dfcda3"), Color("ead9b2")]
const TILE := [Color("6b2f33"), Color("94402f"), Color("b9573a"), Color("cc6c44"), Color("dc8656")]
const STONE := [Color("6a6670"), Color("8b857f"), Color("aaa08c"), Color("bdb094"), Color("cfc3a4")]
const WOOD := [Color("41302f"), Color("5f4433"), Color("82603f"), Color("a47f52"), Color("c49f6a")]
const SACK := [Color("8c7c66"), Color("b3a07c"), Color("d0be94"), Color("dac79a"), Color("e6d4a8")]
const HIDE := [Color("4a3a38"), Color("664e42"), Color("836650"), Color("9f8062"), Color("b99a78")]
const DARK := Color("33272b")

static func rnd(i: int, s: int) -> float: return G.rnd(i, s)

static func shade(ramp: Array, tall: float, up: float, salt: int, jitter := 0.2) -> Color:
	return ramp[int(clampf(0.1 + clampf(tall, 0, 1) * 0.5 + (up * 0.5 + 0.5) * 0.28 + (rnd(salt, 24) - 0.5) * jitter, 0.0, 0.999) * 5.0)]

static func piece(b: Models.Builder, p: Array, col: Color, n: Vector3) -> void:
	col.a = PixelArt.code(S.PLAIN)
	for t in [0, 2, 1, 0, 3, 2]:
		b.verts.append(p[t]); b.normals.append(n.normalized()); b.colors.append(col); b.uvs.append(Vector2.ZERO); b.sizes.append(Vector2.ZERO)

## wall face of pieces, x..; xf: origin at foot middle, +z out
static func wall(b, xf: Transform3D, w: float, h: float, ramp: Array, salt: int, holes := []) -> void:
	var nx := maxi(2, roundi(w / 0.34)); var ny := maxi(2, roundi(h / 0.26))
	for y in ny:
		for x in nx:
			var x0 := -w/2 + w * x / nx; var x1 := x0 + w / nx; var y0 := h * y / ny; var y1 := h * (y + 1) / ny
			var j := func(k): return (rnd(salt * 7 + k, 5) - 0.5) * 0.07
			var a: float = j.call(x + y * 20) if x > 0 else 0.0; var c: float = j.call(x + 1 + y * 20) if x < nx - 1 else 0.0
			var d: float = j.call(x + 1 + (y+1) * 20) if x < nx - 1 else 0.0; var e: float = j.call(x + (y+1) * 20) if x > 0 else 0.0
			var bend := (x + 0.5) / nx * 2.0 - 1.0
			piece(b, [xf * Vector3(x0 + a, y0, 0), xf * Vector3(x1 + c, y0, 0), xf * Vector3(x1 + d, y1, 0), xf * Vector3(x0 + e, y1, 0)], shade(ramp, (y + 0.5) / ny, 0.0, salt + x * 5 + y * 31), xf.basis * Vector3(bend * 0.35, 0.18, 1))
	for o in holes:
		piece(b, [xf * Vector3(o[0]-o[2]/2, o[1], 0.015), xf * Vector3(o[0]+o[2]/2, o[1], 0.015), xf * Vector3(o[0]+o[2]/2, o[1]+o[3], 0.015), xf * Vector3(o[0]-o[2]/2, o[1]+o[3], 0.015)], DARK, xf.basis * Vector3.BACK)
		block(b, xf * Transform3D(Basis(), Vector3(o[0], o[1]+o[3]+0.04, 0.03)), Vector3(o[2]+0.16, 0.09, 0.09), WOOD, salt + 3)

static func block(b, xf: Transform3D, size: Vector3, ramp: Array, salt: int, soft := 0.35) -> void:
	var h := size * 0.5
	for f in [[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP], [Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD]]:
		var n: Vector3 = f[0]; var r: Vector3 = f[1] * h; var u: Vector3 = f[2] * h; var m := n * h
		piece(b, [xf * (m - r - u), xf * (m + r - u), xf * (m + r + u), xf * (m - r + u)], shade(ramp, 0.9 if n.y > 0 else 0.4, n.y, salt + int(n.x * 3 + n.z * 5)), xf.basis * (n + Vector3(0, soft, 0)))

static func roof(b, xf: Transform3D, w: float, d: float, wall_h: float, rise: float, ramp: Array, salt: int, ov := 0.2) -> void:
	var half := d / 2 + ov; var top := wall_h + rise; var fall := rise / (d / 2)
	for side in [1.0, -1.0]:
		var u := [xf * Vector3(-w/2 - ov, top - half * fall - 0.02, side * half), xf * Vector3(w/2 + ov, top - half * fall - 0.02, side * half), xf * Vector3(w/2 + ov, top - 0.02, 0), xf * Vector3(-w/2 - ov, top - 0.02, 0)]
		if side < 0: u = [u[1], u[0], u[3], u[2]]
		piece(b, u, ramp[1], xf.basis * Vector3(0, 0.8, side * 0.7))
		var rows := maxi(3, roundi(half * 1.2 / 0.24)); var cols := maxi(3, roundi((w + ov * 2) / 0.3))
		for r in rows:
			for c in cols + (r % 2):
				var x0 := -w/2 - ov + (w + ov*2) * (c - 0.5 * (r % 2)) / cols; var x1 := minf(x0 + (w + ov*2) / cols, w/2 + ov); x0 = maxf(x0, -w/2 - ov)
				var t0 := half * r / rows; var t1 := half * (r + 1.2) / rows
				var lift := 0.045 + rnd(r * 13 + c, salt) * 0.02
				var pp := [xf * Vector3(x0, top - t1 * fall + lift, side * t1), xf * Vector3(x1, top - t1 * fall + lift, side * t1), xf * Vector3(x1, top - t0 * fall + 0.01, side * t0), xf * Vector3(x0, top - t0 * fall + 0.01, side * t0)]
				if side < 0: pp = [pp[1], pp[0], pp[3], pp[2]]
				piece(b, pp, shade(ramp, 1.0 - (r + 0.5) / rows, 0.2, salt + r * 17 + c, 0.34), xf.basis * Vector3((rnd(c + r * 9, salt) - 0.5) * 0.4, 0.8, side * (0.7 + (r % 2) * 0.1)))
	for i in maxi(3, roundi(w / 0.3)):
		var k := maxi(3, roundi(w / 0.3))
		block(b, xf * Transform3D(Basis(), Vector3(-w/2 - ov*0.6 + (i + 0.5) * (w + ov*1.2) / k, top + 0.05, 0)), Vector3((w + ov*1.2) / k * 0.96, 0.11, 0.17), ramp, salt + 300 + i)

static func room(b, xf: Transform3D, w: float, d: float, h: float, ramp: Array, salt: int, front := [], right := [], rise := 0.0) -> void:
	wall(b, xf * Transform3D(Basis(), Vector3(0, 0, d/2)), w, h, ramp, salt, front)
	wall(b, xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -d/2)), w, h, ramp, salt + 100)
	wall(b, xf * Transform3D(Basis(Vector3.UP, PI/2), Vector3(w/2, 0, 0)), d, h, ramp, salt + 200, right)
	wall(b, xf * Transform3D(Basis(Vector3.UP, -PI/2), Vector3(-w/2, 0, 0)), d, h, ramp, salt + 300)
	for s in [-1.0, 1.0]:
		if rise > 0:
			var g := xf * Transform3D(Basis(Vector3.UP, s * PI/2), Vector3(s * w/2, h, 0))
			piece(b, [g * Vector3(-d/2, 0, 0), g * Vector3(d/2, 0, 0), g * Vector3(0, rise, 0), g * Vector3(0, rise, 0)], shade(ramp, 1.0, 0, salt), g.basis * Vector3(0, 0.2, 1))

static func lump(b, at: Vector3, r: Vector3, ramp: Array, salt: int, sides := 7, rings := 3) -> void:
	for k in rings:
		for s in sides:
			var q := []
			for e in [[s, k], [s + 1, k], [s + 1, k + 1], [s, k + 1]]:
				var v: float = float(e[1]) / rings * PI * 0.5; var a: float = e[0] * TAU / sides + salt
				var wob := 0.94 + rnd(e[0] % sides + e[1] * 9, salt) * 0.12
				q.append(at + Vector3(cos(a) * cos(v) * r.x, sin(v) * r.y, -sin(a) * cos(v) * r.z) * wob)
			var n: Vector3 = ((q[0] + q[1] + q[2] + q[3]) / 4 - at) / r
			piece(b, q, shade(ramp, n.y, n.y, salt + s * 3 + k * 11), n + Vector3(0, 0.2, 0))

static func cyl(b, at: Vector3, r0: float, r1: float, h: float, ramp: Array, salt: int, sides := 9, rows := 2, cap = null, t0 := 0.0, t1 := 1.0) -> void:
	for k in rows:
		for s in sides:
			var q := []
			for e in [[s, k], [s + 1, k], [s + 1, k + 1], [s, k + 1]]:
				var a: float = e[0] * TAU / sides; var f := float(e[1]) / rows
				q.append(at + Vector3(cos(a) * lerpf(r0, r1, f), h * f, -sin(a) * lerpf(r0, r1, f)))
			var m: Vector3 = (q[0] + q[1]) / 2 - at
			piece(b, q, shade(ramp, lerpf(t0, t1, (k + 0.5) / rows), 0, salt + s + k * 13), Vector3(m.x, r0 * 0.3, m.z))
	if cap != null:
		for s in sides:
			var a0 := s * TAU / sides; var a1 := (s + 1) * TAU / sides; var c := at + Vector3(0, h, 0)
			piece(b, [c, c + Vector3(cos(a0), 0, -sin(a0)) * r1, c + Vector3(cos(a1), 0, -sin(a1)) * r1, c], cap, Vector3.UP)

static func beam(b, p: Vector3, q: Vector3, t: float, ramp: Array, salt: int) -> void:
	var x := (q - p).normalized(); var z := x.cross(Vector3.UP if absf(x.y) < 0.95 else Vector3.RIGHT).normalized()
	block(b, Transform3D(Basis(x, z.cross(x), z), (p + q) / 2), Vector3((q - p).length() + t * 0.5, t, t), ramp, salt)

static func mill(b: Models.Builder) -> void:
	# tiles: A back left, B back right, C front left, D front right
	# B + part of D: the granary, two floors, its gable to the front
	var g := Transform3D(Basis(Vector3.UP, PI/2), Vector3(0.85, 0, -0.5))
	room(b, g, 2.0, 1.35, 0.75, STONE, 11, [], [], 0)
	room(b, g.translated(Vector3(0, 0.75, 0)), 2.0, 1.35, 0.7, PLASTER, 12, [], [[0, 0.12, 0.36, 0.46]], 0.62)
	wall(b, Transform3D(Basis(), Vector3(0.85, 0, 0.505)), 1.35, 0.75, STONE, 19, [[0.0, 0, 0.5, 0.6]])
	roof(b, g, 2.0, 1.35, 1.45, 0.62, TILE, 13)
	beam(b, Vector3(0.85, 2.0, 0.6), Vector3(0.85, 2.0, 1.05), 0.09, WOOD, 14)
	beam(b, Vector3(0.85, 1.95, 1.0), Vector3(0.85, 1.35, 1.0), 0.035, WOOD, 15)
	lump(b, Vector3(0.85, 1.1, 1.0), Vector3(0.15, 0.24, 0.13), SACK, 16, 6)
	for z in [-0.9, 0.1]: # side shed roof on the right is out of plot; small windows left
		piece(b, [Vector3(0.165, 1.0, z - 0.12), Vector3(0.165, 1.0, z + 0.12), Vector3(0.165, 1.28, z + 0.12), Vector3(0.165, 1.28, z - 0.12)], DARK, Vector3.LEFT)
	# A: the mill in its ring, the mule at the beam
	var m := Vector3(-0.82, 0, -0.62)
	for i in 14:
		var a := i * TAU / 14; block(b, Transform3D(Basis(Vector3.UP, -a + PI/2), m + Vector3(cos(a), 0, sin(a)) * 0.74 + Vector3(0, 0.05, 0)), Vector3(0.31, 0.12 + rnd(i, 3) * 0.05, 0.16), STONE, 20 + i)
	cyl(b, m, 0.42, 0.36, 0.3, STONE, 40, 10, 1, STONE[1], 0.1, 0.4)
	cyl(b, m + Vector3(0, 0.3, 0), 0.31, 0.15, 0.32, STONE, 41, 10, 1, null, 0.3, 0.7)
	cyl(b, m + Vector3(0, 0.62, 0), 0.15, 0.36, 0.34, STONE, 42, 10, 1, Color("d2b05e"), 0.5, 0.9)
	beam(b, m + Vector3(-0.1, 0.66, 0.05), m + Vector3(-0.35, 0.62, 0.95), 0.08, WOOD, 43)
	var mu := m + Vector3(-0.02, 0, 0.98)
	lump(b, mu + Vector3(0, 0.3, 0), Vector3(0.36, 0.2, 0.17), HIDE, 50, 7); block(b, Transform3D(Basis(), mu + Vector3(0, 0.27, 0)), Vector3(0.56, 0.12, 0.24), HIDE, 51)
	for x in [-0.22, 0.22]:
		for z in [-0.08, 0.08]: beam(b, mu + Vector3(x, 0, z), mu + Vector3(x, 0.25, z), 0.07, HIDE, 52)
	beam(b, mu + Vector3(0.28, 0.38, 0), mu + Vector3(0.46, 0.6, 0), 0.13, HIDE, 53); block(b, Transform3D(Basis(Vector3.BACK, -0.5), mu + Vector3(0.55, 0.58, 0)), Vector3(0.26, 0.13, 0.12), HIDE, 54)
	for z in [-0.04, 0.04]: beam(b, mu + Vector3(0.47, 0.64, z), mu + Vector3(0.45, 0.8, z), 0.04, HIDE, 55)
	# C, D: cart with sacks, sieve table, jars
	var t := Vector3(-0.15, 0, 1.18)
	lump(b, Vector3(0.12, 0, 0.98), Vector3(0.2, 0.34, 0.17), SACK, 60, 6); lump(b, Vector3(0.4, 0, 1.28), Vector3(0.2, 0.3, 0.18), SACK, 61, 6); lump(b, Vector3(0.0, 0, 1.33), Vector3(0.2, 0.27, 0.17), SACK, 62, 6)
	var c := Vector3(1.05, 0, 1.12)
	for x in [-0.36, 0.3]: beam(b, Vector3(1.3 + x * 0.6, 0, 1.0), Vector3(1.3 + x * 0.6, 0.4, 1.0), 0.06, WOOD, 63)
	block(b, Transform3D(Basis(), Vector3(1.25, 0.42, 1.05)), Vector3(0.6, 0.07, 0.42), WOOD, 64); cyl(b, Vector3(1.25, 0.45, 1.05), 0.2, 0.22, 0.09, WOOD, 65, 8, 1, Color("ddcfa8"))
	var k := Vector3(-0.95, 0, 1.2)
	block(b, Transform3D(Basis(Vector3.BACK, 0.12), k + Vector3(0, 0.34, 0)), Vector3(0.85, 0.08, 0.5), WOOD, 70)
	for z in [-0.24, 0.24]: block(b, Transform3D(Basis(Vector3.BACK, 0.12), k + Vector3(0, 0.45, z)), Vector3(0.85, 0.16, 0.05), WOOD, 71)
	for z in [-0.31, 0.31]:
		var c0 := k + Vector3(0.05, 0.25, z)
		for i in 8: beam(b, c0 + Vector3(cos(i * TAU / 8), sin(i * TAU / 8), 0) * 0.24, c0 + Vector3(cos((i + 1) * TAU / 8), sin((i + 1) * TAU / 8), 0) * 0.24, 0.06, WOOD, 72 + i)
		beam(b, c0 + Vector3(-0.22, 0, 0), c0 + Vector3(0.22, 0, 0), 0.045, WOOD, 73); beam(b, c0 + Vector3(0, -0.22, 0), c0 + Vector3(0, 0.22, 0), 0.045, WOOD, 73)
	for x in [-0.22, 0.12]: lump(b, k + Vector3(x, 0.38, 0), Vector3(0.2, 0.24, 0.19), SACK, 80 + int(x * 10), 6)
	G.bush(b, Vector3(1.4, 0, -1.42), 1.2, "oak"); Trees.into(b, "olive", 1, Vector3(-1.2, 0, -1.3), 1.25)
	b.spot = Vector3(-0.2, 0, 0.35)
