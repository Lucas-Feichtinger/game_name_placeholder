extends RefCounted
## Kythera, the Spartans' fort: an island of its own that nobody can build on (user, 2026-12-22: "very small just holding
## the fort", "brick style with many nice buildings towers weapons a pier and alot of details"). The real Kythera had a
## Spartan garrison and was where the merchant ships from Egypt and Libya put in.
## Sun-dried brick on a foot of stone, as Greek walls were, pale stone at corners and copings, dark red roofs, crimson cloth, bronze.
##
## The court lies at y = 0, SEA below it. In front (+z) the gate between two towers, a stair down the cliff, the quay with
## crane and armour stall, the timber pier. Behind the gate the court: on the left the barracks and the training ring, on
## the right the smithy; the bronze hoplite in the middle. A stair goes up to the citadel (y = HIGH), which stands higher
## so that it shows over the walls: the commander's hall, the great tower with its beacon, the treasury.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Trees := preload("res://scripts/trees.gd")
const S := PixelArt.Surf

const BRICKS := [Color("74432f"), Color("8f543b"), Color("a86a4a"), Color("ba7d5a"), Color("c9916d")]
const PALE := [Color("9c8d74"), Color("b8a88b"), Color("cdbd9d"), Color("dccdae"), Color("e6dabd")]   # corners, copings
const FOOT := [Color("6f6557"), Color("857a68"), Color("988c77"), Color("aa9d86"), Color("bbae96")]   # the stone below the brick
const ROOF := K.ROOF
const CRIMSON := [Color("5e1a20"), Color("7a2026"), Color("96282c"), Color("ac3230"), Color("c0463c")]
const BRONZE := [Color("6b4520"), Color("8f6128"), Color("b58135"), Color("cf9f4a"), Color("e6c06c")]
const FLOOR := [Color("c2a678"), Color("cbb085"), Color("d2b98e"), Color("d8c197")]

const SEA := -2.2
const QUAY := SEA + 0.42
const HIGH := 1.15     # the citadel over the court
const WALL_H := 1.35
const THICK := 0.62
const GATE := 0.8      # x of the gate, the stairs and the hall
## The corners of the wall, its outer line, round from the front left.
const RING := [Vector2(-3.9, 6.7), Vector2(5.5, 6.7), Vector2(9.0, 3.5), Vector2(9.2, -3.1), Vector2(6.6, -7.3), Vector2(-6.2, -7.3), Vector2(-9.3, -3.3), Vector2(-9.0, 3.5)]
const BOAT := Vector3(-0.35, SEA - 0.02, 15.2)
## Where the sea is built over, in units from the middle: ships go round. x, z, width, depth.
const BUILT := [Rect2(-3.6, 8.0, 9.2, 5.0), Rect2(0.9, 13.0, 1.8, 5.2)]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_ground(b)
	_walls(b)
	_gate(b)
	_citadel(b)
	_hall(b)
	_keep(b, Vector3(-4.7, HIGH, -4.9))
	_treasury(b)
	_barracks(b)
	_smithy(b)
	_court(b)
	_stair_and_quay(b)
	_pier(b)
	_green(b)


# --- pieces ------------------------------------------------------------------------------

## A box with the grain of its stuff on all sides, standing on xf.origin.
static func box(b: Models.Builder, xf: Transform3D, size: Vector3, ramp: Array, surf: int, salt: int, m: K.Mass = null) -> void:
	var h := size * 0.5
	if m == null:
		m = K.mass(xf.origin.y - size.y * 0.5, xf.origin.y + size.y * 1.1)
	var k := 0
	for f: Array in [[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP], [Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD]]:
		var n: Vector3 = f[0]
		var r: Vector3 = f[1] * h
		var u: Vector3 = f[2] * h
		var c := Vector3(0, h.y, 0) + n * h
		P.face(b, [xf * (c - r - u), xf * (c + r - u), xf * (c + r + u), xf * (c - r + u)], K.shade(ramp, m, (xf * c).y, n.y, salt + k, 0.12), (xf.basis * n).normalized(), surf)
		k += 1


static func at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## A wall of brick on a frame, in broad patches.
static func brick(b: Models.Builder, f: Transform3D, x0: float, x1: float, y0: float, y1: float, m: K.Mass, salt: int, z := 0.0, ramp := BRICKS) -> void:
	var nx := maxi(1, roundi((x1 - x0) / 1.1))
	var ny := maxi(1, roundi((y1 - y0) / 0.9))
	for k in ny:
		for i in nx:
			var a := lerpf(y0, y1, float(k) / ny)
			var c := lerpf(y0, y1, float(k + 1) / ny)
			P.panel(b, f, lerpf(x0, x1, float(i) / nx), lerpf(x0, x1, float(i + 1) / nx), a, c, z, K.shade(ramp, m, (a + c) * 0.5, 0.0, salt + i * 3 + k * 17, 0.14), S.BRICK)


## A room of brick from y0 to y1 with a foot of stone, pale stones at its corners and a pale line under the eaves.
static func room(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, salt: int, foot := 0.3) -> Array:
	var m := K.mass(y0 - 0.4, y1 + 0.2)
	var all := P.sides(x0, x1, z0, z1)
	for k in 4:
		var f: Transform3D = all[k][0]
		var w: float = all[k][1]
		brick(b, f, 0.0, w, y0 - 0.2, y1, m, salt + k * 31)
		if foot > 0.0:
			P.panel(b, f, -0.03, w + 0.03, y0 - 0.2, y0 + foot, 0.035, FOOT[2 + k % 2], S.ROCK)
		P.panel(b, f, -0.03, w + 0.03, y1 - 0.1, y1, 0.035, PALE[3], S.PLASTER)
		quoins(b, f, w, y0 + foot, y1 - 0.1)
	return all


static func quoins(b: Models.Builder, f: Transform3D, w: float, y0: float, y1: float) -> void:
	var n := maxi(2, roundi((y1 - y0) / 0.25))
	for i in n:
		var a := lerpf(y0, y1, float(i) / n)
		var c := lerpf(y0, y1, float(i + 1) / n) - 0.03
		var l := 0.24 if i % 2 else 0.14
		P.panel(b, f, 0.0, l, a, c, 0.02, PALE[2 + i % 2], S.PLASTER)
		P.panel(b, f, w - (0.38 - l), w, a, c, 0.02, PALE[3 - i % 2], S.PLASTER)


## Battlements along the outer edge of a frame, their feet at y.
static func merlons(b: Models.Builder, f: Transform3D, x0: float, x1: float, y: float, salt: int, thick := 0.17) -> void:
	var n := maxi(1, roundi((x1 - x0) / 0.58))
	var step := (x1 - x0) / n
	var m := K.mass(y - 0.6, y + 0.4)
	box(b, Transform3D(f.basis, f * Vector3((x0 + x1) * 0.5, y, -thick * 0.5)), Vector3(x1 - x0, 0.12, thick), BRICKS, S.BRICK, salt, m)
	for i in n:
		var o := f * Vector3(x0 + step * (i + 0.5), y + 0.1, -thick * 0.5)
		box(b, Transform3D(f.basis, o), Vector3(0.33, 0.24, thick), BRICKS, S.BRICK, salt + i * 5, m)
		box(b, Transform3D(f.basis, o + Vector3(0, 0.24, 0)), Vector3(0.38, 0.06, thick + 0.06), PALE, S.PLASTER, salt + i * 5 + 1, K.mass(y - 0.3, y + 0.4))


static func slit(b: Models.Builder, f: Transform3D, x: float, y: float, h := 0.34) -> void:
	P.panel(b, f, x - 0.1, x + 0.1, y - 0.05, y + h + 0.05, 0.015, PALE[2], S.PLASTER)
	P.panel(b, f, x - 0.045, x + 0.045, y, y + h, 0.025, K.HOLE)


## The Spartans' letter, for Lakedaimon.
static func lambda(b: Models.Builder, f: Transform3D, c: Vector3, s: float, col: Color) -> void:
	for e in [-1.0, 1.0]:
		P.face(b, [f * (c + Vector3(-0.09 * s if e > 0 else -0.0, 0.5 * s, 0)), f * (c + Vector3(0.0 if e > 0 else 0.09 * s, 0.5 * s, 0)), f * (c + Vector3(e * 0.42 * s + 0.1 * s, -0.45 * s, 0)), f * (c + Vector3(e * 0.42 * s - 0.1 * s, -0.45 * s, 0))], col, f.basis.z)


## A round shield flat on a frame: bronze rim, crimson face, the letter.
static func shield(b: Models.Builder, f: Transform3D, c: Vector3, r: float, salt: int, letter := true) -> void:
	K.face_round(b, f * c, f.basis.z, r, BRONZE[3], salt, 10)
	K.face_round(b, f * (c + Vector3(0, 0, 0.014)), f.basis.z, r * 0.8, CRIMSON[2 + salt % 2] if letter else BRONZE[2], salt, 10)
	if letter:
		lambda(b, f, c + Vector3(0, 0, 0.028), r * 1.05, BRONZE[4])
	else:
		K.face_round(b, f * (c + Vector3(0, 0, 0.028)), f.basis.z, r * 0.3, BRONZE[4], salt, 7)


## A long crimson banner on a frame, a bronze rod at its top, a split foot, the letter on it.
static func banner(b: Models.Builder, f: Transform3D, x: float, y: float, w: float, h: float, z := 0.06) -> void:
	K.beam(b, f * Vector3(x - w * 0.62, y, z), f * Vector3(x + w * 0.62, y, z), 0.06, BRONZE, 5, K.mass(y - 0.3, y + 0.1))
	for i in 2:
		var a := x - w * 0.5 + i * w * 0.5
		P.panel(b, f, a, a + w * 0.5, y - h, y, z, CRIMSON[3 - i], S.PLASTER)
		P.face(b, [f * Vector3(a, y - h, z), f * Vector3(a + w * 0.5, y - h, z), f * Vector3(x + (w * 0.5) * (-1 if i == 0 else 1), y - h - 0.17, z)], CRIMSON[3 - i], f.basis.z, S.PLASTER)
	P.panel(b, f, x - w * 0.5, x + w * 0.5, y - 0.1, y - 0.06, z + 0.012, BRONZE[3])
	lambda(b, f, Vector3(x, y - h * 0.52, z + 0.015), w * 0.78, BRONZE[4])


## A flag streaming from a pole.
static func flag(b: Models.Builder, foot: Vector3, h: float, l: float, salt: int) -> void:
	var top := foot + Vector3(0, h, 0)
	K.beam(b, foot, top, 0.07, K.WOOD, salt, K.mass(foot.y - 0.5, top.y))
	K.lump(b, top, Vector3(0.07, 0.1, 0.07), BRONZE, salt + 1, null, 6, 2)
	for i in 4:
		for n: float in [1.0, -1.0]:
			var q := []
			for c: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
				var t: float = c[0] / 4.0
				q.append(top + Vector3(t * l, -0.06 - c[1] * lerpf(0.46, 0.26, t) - t * 0.08, sin(t * 5.0 + salt) * 0.09 + n * 0.01))
			P.face(b, q, CRIMSON[[3, 2, 4, 3][i]], Vector3(0, 0.2, n), S.PLASTER)


## Four slopes to a point over a box.
static func pyramid(b: Models.Builder, c: Vector3, half: float, rise: float, salt: int, over := 0.16) -> void:
	var h := half + over
	var q := [c + Vector3(-h, 0, h), c + Vector3(h, 0, h), c + Vector3(h, 0, -h), c + Vector3(-h, 0, -h)]
	var top := c + Vector3(0, rise, 0)
	var m := K.mass(c.y - 0.4, c.y + rise + 0.2)
	for i in 4:
		P.slope(b, q[i], q[(i + 1) % 4], top, top, 4, m, salt + i * 20, ROOF)
		K.beam(b, q[i], top, 0.08, ROOF.slice(1), salt + i, m)
	P.face(b, [q[0], q[1], q[2], q[3]], K.WOOD[0], Vector3.DOWN)
	K.lump(b, top - Vector3(0, 0.05, 0), Vector3(0.1, 0.24, 0.1), BRONZE, salt + 9, null, 7, 2)


## A square tower of brick: stone foot, slits, a corbelled top with battlements; `roof`: a roof on posts over it.
static func tower(b: Models.Builder, c: Vector3, half: float, h: float, roof: bool, salt: int, low := -1.0, yaw := 0.0) -> void:
	P.turned(b, c, yaw, func() -> void:
		var m := K.mass(low * 0.5, h + 0.3)
		for s: Array in P.sides(-half, half, -half, half):
			var f: Transform3D = s[0]
			var w: float = s[1]
			brick(b, f, 0.0, w, low, h, m, salt)
			P.panel(b, f, -0.07, w + 0.07, low, 0.36, 0.07, FOOT[2 + salt % 2], S.ROCK)
			P.panel(b, f, -0.07, w + 0.07, 0.36, 0.42, 0.06, PALE[2], S.PLASTER)
			quoins(b, f, w, 0.42, h - 0.12)
			slit(b, f, w * 0.5, h * 0.36)
			slit(b, f, w * 0.27, h * 0.68)
			slit(b, f, w * 0.73, h * 0.68)
			salt += 7
		box(b, at(Vector3(0, h - 0.1, 0)), Vector3(half * 2 + 0.2, 0.12, half * 2 + 0.2), PALE, S.PLASTER, salt, K.mass(h - 0.6, h + 0.1))
		var e := half + 0.1
		P.face(b, [Vector3(-e, h + 0.025, -e), Vector3(e, h + 0.025, -e), Vector3(e, h + 0.025, e), Vector3(-e, h + 0.025, e)], FLOOR[0], Vector3.UP, S.PLANKS)
		for s: Array in P.sides(-e, e, -e, e):
			merlons(b, s[0], 0.0, s[1], h, salt)
			salt += 7
		if roof:
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					K.beam(b, Vector3(x * (half - 0.12), h, z * (half - 0.12)), Vector3(x * (half - 0.12), h + 0.8, z * (half - 0.12)), 0.13, K.WOOD, salt, K.mass(h - 0.3, h + 0.9))
			pyramid(b, Vector3(0, h + 0.78, 0), half, 0.85, salt + 3))


## A round tower with battlements, for the corners that look out to sea.
static func round_tower(b: Models.Builder, c: Vector3, r: float, h: float, salt: int, low := -1.0) -> void:
	var n := 12
	var m := K.mass(c.y + low * 0.5, c.y + h + 0.3)
	for e: Array in [[low, 0.36, r + 0.09, r + 0.06, FOOT, S.ROCK], [0.36, h * 0.5, r, r, BRICKS, S.BRICK], [h * 0.5, h * 0.5 + 0.1, r + 0.04, r + 0.04, PALE, S.PLASTER], [h * 0.5 + 0.1, h - 0.12, r, r, BRICKS, S.BRICK], [h - 0.12, h + 0.02, r + 0.12, r + 0.12, PALE, S.PLASTER]]:
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var d0 := Vector3(cos(a0), 0, -sin(a0))
			var d1 := Vector3(cos(a1), 0, -sin(a1))
			var up := Vector3.UP
			P.face(b, [c + d0 * e[2] + up * e[0], c + d1 * e[2] + up * e[0], c + d1 * e[3] + up * e[1], c + d0 * e[3] + up * e[1]], K.shade(e[4], m, c.y + (e[0] + e[1]) * 0.5, 0.0, salt + i * 3, 0.12), (d0 + d1).normalized(), e[5])
	for i in n:
		var a := TAU * (i + 0.5) / n
		var d := Vector3(cos(a), 0, -sin(a))
		var wide := 2.0 * (r + 0.12) * sin(PI / n)
		var f := Transform3D(Basis(Vector3(-d.z, 0, d.x) * -1.0, Vector3.UP, d), c + d * (r + 0.12) * cos(PI / n))
		if i % 3 == 0:
			slit(b, Transform3D(f.basis, c + d * r * cos(PI / n)), 0.0, h * 0.62)
		box(b, Transform3D(f.basis, f * Vector3(0, h, -0.09)), Vector3(wide, 0.12, 0.17), BRICKS, S.BRICK, salt + i, K.mass(c.y + h - 0.6, c.y + h + 0.4))
		if i % 2 == 0:
			box(b, Transform3D(f.basis, f * Vector3(0, h + 0.1, -0.09)), Vector3(wide * 0.86, 0.24, 0.17), BRICKS, S.BRICK, salt + i, K.mass(c.y + h - 0.6, c.y + h + 0.4))
			box(b, Transform3D(f.basis, f * Vector3(0, h + 0.34, -0.09)), Vector3(wide * 0.95, 0.06, 0.23), PALE, S.PLASTER, salt + i, K.mass(c.y + h - 0.3, c.y + h + 0.4))
	K.face_round(b, c + Vector3(0, h + 0.03, 0), Vector3.UP, r + 0.1, P.SLAB[3], salt, n)


# --- weapons and gear --------------------------------------------------------------------

## The bolt thrower of the Greeks, about 1.2 long, looking to +z: a stock on a stand, a frame of bronze and wood, two arms
## swept back, a taut string, a bolt in the groove. Few stout parts, or it reads as a heap of sticks from afar.
static func ballista(b: Models.Builder, p: Vector3, yaw: float, salt: int, s := 1.0) -> void:
	P.turned(b, p, yaw, func() -> void:
		var m := K.mass(-0.3, 0.8 * s)
		K.beam(b, Vector3(0, 0, 0), Vector3(0, 0.4, 0) * s, 0.15 * s, K.BARK, salt, m)
		for e: Vector3 in [Vector3(-0.26, 0, 0.1), Vector3(0.26, 0, 0.1), Vector3(0, 0, -0.4)]:
			K.beam(b, e * s, Vector3(0, 0.3, 0) * s, 0.09 * s, K.BARK, salt + 1, m)
		box(b, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.38, 0) * s), Vector3(0.2, 0.13, 1.25) * s, K.BARK, S.BOARDS, salt + 4, m)
		box(b, at(Vector3(0, 0.36, 0.36) * s), Vector3(0.62, 0.42, 0.15) * s, K.WOOD, S.PLANKS, salt + 5, m)
		P.panel(b, at(Vector3(0, 0, 0.44) * s), -0.2 * s, 0.2 * s, 0.42 * s, 0.72 * s, 0.01, BRONZE[3])
		for e in [-1.0, 1.0]:
			K.beam(b, Vector3(e * 0.28, 0.58, 0.34) * s, Vector3(e * 0.72, 0.6, 0.06) * s, 0.1 * s, K.WOOD, salt + 7, m)
			K.beam(b, Vector3(e * 0.7, 0.6, 0.06) * s, Vector3(0, 0.56, -0.36) * s, 0.05, P.WHITE, salt + 8)
		K.beam(b, Vector3(0, 0.54, -0.36) * s, Vector3(0, 0.66, 0.66) * s, 0.06, P.WHITE, salt + 9)
		K.block(b, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.62, 0.72) * s), Vector3(0.12, 0.1, 0.24) * s, BRONZE, salt + 10))


## Round stones stacked for the walls.
static func shot(b: Models.Builder, p: Vector3, salt: int) -> void:
	for q: Array in [[-0.13, 0.0, 0.08], [0.13, 0.0, 0.06], [0.0, 0.0, -0.13], [0.0, 0.2, 0.0]]:
		K.lump(b, p + Vector3(q[0], q[1], q[2]), Vector3(0.14, 0.23, 0.14), K.STONE, salt, K.mass(p.y - 0.1, p.y + 0.45), 7, 3)
		salt += 3


static func spear(b: Models.Builder, foot: Vector3, head: Vector3, salt: int) -> void:
	var d := (head - foot).normalized()
	K.beam(b, foot, head, 0.05, K.WOOD, salt, K.mass(foot.y - 0.6, head.y + 0.1))
	K.cyl(b, head, head + d * 0.2, 0.055, 0.008, BRONZE, salt, K.mass(head.y - 0.5, head.y + 0.1), 5)


## A rail with spears leaning on it and shields along its foot, facing +z.
static func rack(b: Models.Builder, p: Vector3, yaw: float, w: float, salt: int, shields := true) -> void:
	P.turned(b, p, yaw, func() -> void:
		for e in [-1.0, 1.0]:
			K.beam(b, Vector3(e * w * 0.5, 0, 0), Vector3(e * w * 0.5, 0.72, 0), 0.08, K.WOOD, salt)
		K.beam(b, Vector3(-w * 0.5, 0.64, 0), Vector3(w * 0.5, 0.64, 0), 0.07, K.WOOD, salt + 1)
		var n := maxi(3, roundi(w / 0.2))
		for i in n:
			var x := lerpf(-w * 0.42, w * 0.42, float(i) / (n - 1))
			spear(b, Vector3(x, 0, 0.16), Vector3(x + 0.02, 1.0 + 0.07 * (i % 2), -0.08), salt + i)
		if shields:
			for i in maxi(1, int(w / 0.42)):
				var x := (i - (maxi(1, int(w / 0.42)) - 1) * 0.5) * 0.42
				shield(b, Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(x, 0.2, 0.26)), Vector3.ZERO, 0.19, salt + i, i % 2 == 0))


## Armour on a post: a bronze cuirass with its leather flaps, a helmet with a crimson crest, a shield at its foot.
static func armour(b: Models.Builder, p: Vector3, yaw: float, salt: int, with_shield := true) -> void:
	P.turned(b, p, yaw, func() -> void:
		var m := K.mass(-0.1, 1.05)
		K.beam(b, Vector3(0, 0, 0), Vector3(0, 0.9, 0), 0.07, K.WOOD, salt, m)
		K.beam(b, Vector3(-0.15, 0.02, 0), Vector3(0.15, 0.02, 0), 0.07, K.WOOD, salt, m)
		K.cyl(b, Vector3(0, 0.3, 0), Vector3(0, 0.42, 0), 0.19, 0.14, CRIMSON, salt + 1, m, 8)
		K.cyl(b, Vector3(0, 0.4, 0), Vector3(0, 0.72, 0), 0.14, 0.18, BRONZE, salt + 2, K.mass(0.1, 0.8), 8, null, BRONZE[2])
		helmet(b, Vector3(0, 0.78, 0), salt + 5)
		if with_shield:
			shield(b, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0.24, 0.22, 0.14)), Vector3.ZERO, 0.2, salt))


static func helmet(b: Models.Builder, p: Vector3, salt: int, s := 1.0) -> void:
	var m := K.mass(p.y - 0.2, p.y + 0.28 * s)
	K.cyl(b, p, p + Vector3(0, 0.12, 0) * s, 0.09 * s, 0.1 * s, BRONZE, salt, m, 8)
	K.lump(b, p + Vector3(0, 0.12, 0) * s, Vector3(0.1, 0.11, 0.1) * s, BRONZE, salt + 1, m, 8, 2)
	P.panel(b, at(p), -0.055 * s, 0.055 * s, 0.03 * s, 0.09 * s, 0.1 * s, K.HOLE)
	for i in 4:  # the crest runs from the brow to the neck
		var a := lerpf(-0.75, 1.2, i / 3.0)
		K.block(b, Transform3D(Basis(Vector3.RIGHT, -a), p + Vector3(0, 0.15 + cos(a) * 0.07, -sin(a) * 0.09) * s), Vector3(0.05, 0.12, 0.09) * s, CRIMSON, salt + 2 + i, K.mass(p.y - 0.3, p.y + 0.3))


static func brazier(b: Models.Builder, p: Vector3, salt: int, h := 0.5) -> void:
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		K.beam(b, p + Vector3(cos(a) * 0.16, 0, sin(a) * 0.16), p + Vector3(cos(a) * 0.08, h, sin(a) * 0.08), 0.05, BRONZE, salt)
	K.cyl(b, p + Vector3(0, h - 0.06, 0), p + Vector3(0, h + 0.08, 0), 0.1, 0.19, BRONZE, salt + 1, null, 8, null, K.GLOW[1])
	flames(b, p + Vector3(0, h + 0.05, 0), 0.7, salt)


static func flames(b: Models.Builder, p: Vector3, s: float, salt: int) -> void:
	for i in 5:
		var a := i * TAU / 5.0 + salt
		var o := Vector3(cos(a), 0, sin(a)) * 0.09 * s if i else Vector3.ZERO
		K.cyl(b, p + o, p + o * 0.4 + Vector3(0, (0.42 if i == 0 else 0.26) * s, 0), 0.09 * s, 0.01, [K.GLOW[4]] if i == 0 else [K.GLOW[2 + i % 2]], salt + i, null, 5)


## A man of straw on a post, for sword practice.
static func dummy(b: Models.Builder, p: Vector3, yaw: float, salt: int) -> void:
	P.turned(b, p, yaw, func() -> void:
		K.beam(b, Vector3.ZERO, Vector3(0, 0.95, 0), 0.08, K.WOOD, salt)
		K.beam(b, Vector3(-0.32, 0.66, 0), Vector3(0.32, 0.66, 0), 0.07, K.WOOD, salt)
		K.cyl(b, Vector3(0, 0.28, 0), Vector3(0, 0.72, 0), 0.13, 0.17, K.GRAIN, salt, null, 7, null, K.GRAIN[3])
		K.cyl(b, Vector3(0, 0.46, 0), Vector3(0, 0.52, 0), 0.17, 0.17, P.ROPE, salt, null, 7)
		K.lump(b, Vector3(0, 0.76, 0), Vector3(0.1, 0.2, 0.1), K.SACK, salt, null, 7, 2)
		shield(b, at(Vector3(-0.3, 0.6, 0.06)), Vector3.ZERO, 0.17, salt, false))


# --- ground and walls --------------------------------------------------------------------

static func inside(p: Vector2, by := 0.0) -> bool:
	for i in RING.size():
		var a: Vector2 = RING[i]
		var d: Vector2 = (RING[(i + 1) % RING.size()] - a).normalized()
		if (p - a).dot(Vector2(-d.y, d.x)) > -by:
			return false
	return true


## The court of trodden sand in soft patches, a way of pale slabs from the gate to the stair.
static func _ground(b: Models.Builder) -> void:
	var step := 0.6
	for j in 20:
		for i in 32:
			var x := -9.6 + i * step
			var z := -4.8 + j * step
			if z < -3.2 or not inside(Vector2(x + step * 0.5, z + step * 0.5), 0.1):
				continue
			var t := sin(x * 0.9 + 1.0) * cos(z * 0.8) * 1.2 + K.rnd(i, j) * 1.4 + 1.2
			P.face(b, [Vector3(x, 0, z), Vector3(x + step, 0, z), Vector3(x + step, 0, z + step), Vector3(x, 0, z + step)], FLOOR[clampi(int(t), 0, 3)], Vector3.UP, S.DIRT)
	P.slabs(b, GATE - 0.75, GATE + 0.75, -1.2, 7.3, 0.02, true, 11)
	P.slabs(b, GATE - 1.5, GATE + 1.5, 0.1, 2.9, 0.025, true, 12)


static func _walls(b: Models.Builder) -> void:
	for i in RING.size():
		var a := Vector3(RING[i].x, 0, RING[i].y)
		var c := Vector3(RING[(i + 1) % RING.size()].x, 0, RING[(i + 1) % RING.size()].y)
		var up := HIGH if i in [3, 4, 5] else 0.0
		if i == 0:  # the front is open where the gate stands
			_curtain(b, a, Vector3(GATE - 2.1, 0, a.z), up, 300)
			_curtain(b, Vector3(GATE + 2.1, 0, a.z), c, up, 320)
		else:
			_curtain(b, a, c, up, 340 + i * 23)
	var salt := 500
	for i in RING.size():
		var p := Vector3(RING[i].x, 0, RING[i].y)
		p -= p.normalized() * 0.25
		if i in [0, 1, 3, 6]:
			var high := 2.5 if i < 2 else 2.9
			round_tower(b, p, 0.98, high, salt)
			var yaw := atan2(p.x, p.z)
			ballista(b, p + Vector3(0, high + 0.03, 0), yaw * (0.45 if i < 2 else 1.0), salt + 1, 1.4)
		else:
			tower(b, p, 0.88, 2.9 if i in [2, 7] else 3.5, true, salt, -1.0, [0, 0, 0.35, 0, 0.0, 0.0, 0, -0.35][i])
		salt += 40


## A stretch of wall: brick outside and inside, the walk on it, battlements, shields hung out over the sea.
static func _curtain(b: Models.Builder, a: Vector3, c: Vector3, up: float, salt: int) -> void:
	var d := (c - a).normalized()
	var f := Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), a)
	var w := a.distance_to(c)
	var h := WALL_H + up
	var m := K.mass(-0.8, h + 0.3)
	brick(b, f, 0.0, w, 0.3, h, m, salt)
	P.panel(b, f, 0.0, w, -1.0, 0.34, 0.06, FOOT[2], S.ROCK)
	P.panel(b, f, 0.0, w, 0.34, 0.4, 0.05, PALE[2], S.PLASTER)
	P.panel(b, f, 0.0, w, h - 0.08, h, 0.04, PALE[3], S.PLASTER)
	var back := Transform3D(Basis(-d, Vector3.UP, -f.basis.z), c - f.basis.z * THICK)
	brick(b, back, 0.0, w, 0.0, h, K.mass(-0.6, h + 0.5), salt + 7)
	P.panel(b, back, 0.0, w, h - 0.08, h, 0.03, PALE[2], S.PLASTER)
	P.face(b, [f * Vector3(0, h, 0), f * Vector3(w, h, 0), f * Vector3(w, h, -THICK), f * Vector3(0, h, -THICK)], P.SLAB[2], Vector3.UP, S.PLASTER)
	merlons(b, f, 0.9, w - 0.9, h, salt + 9)
	var n := maxi(1, roundi((w - 2.4) / 1.15))
	for i in n:
		var x := lerpf(1.35, w - 1.35, 0.5 if n == 1 else float(i) / (n - 1))
		if i % 2 == 0:
			shield(b, f, Vector3(x, h - 0.36, 0.05), 0.23, salt + i)
		else:
			slit(b, f, x, h - 0.62)
		if (i + salt) % 3 == 0:  # a buttress
			box(b, Transform3D(f.basis, f * Vector3(x + 0.55, -1.0, 0.1)), Vector3(0.3, h + 0.55, 0.24), BRICKS, S.BRICK, salt + i, m)


## The gatehouse: a round arch in a brick front between two tall towers with crimson banners, bronze-studded doors
## standing open, the great shield over it.
static func _gate(b: Models.Builder) -> void:
	var z := 6.95
	var h := 2.35
	var f := at(Vector3(GATE - 0.9, 0, z))
	var m := K.mass(-0.6, h + 0.4)
	var r := 0.56
	var spring := 0.72
	# the front and, turned about, the side to the court
	for s: Array in [[f, 90], [Transform3D(Basis(Vector3.UP, PI), Vector3(GATE + 0.9, 0, z - 1.3)), 120]]:
		var g: Transform3D = s[0]
		_arch(b, g, 0.9, r, 0.9, spring, 1.5, m, s[1])
		for e in [-1.0, 1.0]:
			brick(b, g, 0.9 + e * r if e > 0 else 0.0, 1.8 if e > 0 else 0.9 - r, 0.0, spring, m, s[1] + 3)
		brick(b, g, 0.0, 1.8, 1.5, h, m, s[1] + 5)
		P.panel(b, g, 0.0, 1.8, 1.5, 1.57, 0.035, PALE[3], S.PLASTER)
		for x: float in [0.3, 1.5]:
			P.window(b, g, x, 1.72, 0.2, 0.34, false, 3)
		merlons(b, g, 0.0, 1.8, h, s[1] + 8)
	shield(b, f, Vector3(0.9, 1.94, 0.06), 0.36, 2)
	P.face(b, [Vector3(GATE - 0.9, h, z), Vector3(GATE + 0.9, h, z), Vector3(GATE + 0.9, h, z - 1.3), Vector3(GATE - 0.9, h, z - 1.3)], FLOOR[0], Vector3.UP, S.PLANKS)
	P.face(b, [Vector3(GATE - 0.9, 1.45, z - 0.1), Vector3(GATE + 0.9, 1.45, z - 0.1), Vector3(GATE + 0.9, 1.45, z - 1.2), Vector3(GATE - 0.9, 1.45, z - 1.2)], K.HOLE, Vector3.DOWN)
	for e in [-1.0, 1.0]:
		P.face(b, [Vector3(GATE + e * r, 0, z), Vector3(GATE + e * r, 0, z - 1.3), Vector3(GATE + e * r, 1.3, z - 1.3), Vector3(GATE + e * r, 1.3, z)], BRICKS[0], Vector3(-e, 0, 0), S.BRICK)
		# a door leaf, folded in
		var leaf := Transform3D(Basis(Vector3.UP, -e * 1.25), Vector3(GATE + e * (r - 0.05), 0, z - 0.16))
		box(b, leaf.translated_local(Vector3(-e * 0.24, 0.02, 0)), Vector3(0.5, 1.02, 0.07), K.WOOD, S.BOARDS, 140, K.mass(-0.4, 1.3))
		for y: float in [0.22, 0.54, 0.86]:
			box(b, leaf.translated_local(Vector3(-e * 0.24, y, 0)), Vector3(0.52, 0.07, 0.1), BRONZE, S.PLAIN, 141)
		var tx: float = GATE + e * 1.62
		tower(b, Vector3(tx, 0, z - 0.5), 0.8, 3.3, false, 160 + int(e * 20))
		banner(b, at(Vector3(tx, 0, z + 0.3)), 0.0, 2.85, 0.62, 1.55, 0.09)
		flag(b, Vector3(tx, 3.3, z - 0.5), 1.35, 0.95, 21 + int(e))
		brazier(b, Vector3(GATE + e * 0.98, 0.0, z + 0.62), 30, 0.55)


## GrownParts.arch in brick.
static func _arch(b: Models.Builder, f: Transform3D, x: float, r: float, half: float, spring: float, top: float, m: K.Mass, salt: int) -> void:
	var n := 8
	for i in n:
		var a0 := PI - PI * i / n
		var a1 := PI - PI * (i + 1) / n
		var p0 := Vector3(x + cos(a0) * r, spring + sin(a0) * r, 0)
		var p1 := Vector3(x + cos(a1) * r, spring + sin(a1) * r, 0)
		var q0 := Vector3(x - half if i == 0 else p0.x, top, 0)
		var q1 := Vector3(x + half if i == n - 1 else p1.x, top, 0)
		P.face(b, [f * p0, f * p1, f * q1, f * q0], K.shade(BRICKS, m, (spring + top) * 0.5, 0.0, salt, 0.1), f.basis.z, S.BRICK)
		var o0 := Vector3(x + cos(a0) * (r + 0.13), spring + sin(a0) * (r + 0.13), 0.03)
		var o1 := Vector3(x + cos(a1) * (r + 0.13), spring + sin(a1) * (r + 0.13), 0.03)
		P.face(b, [f * (p0 + Vector3(0, 0, 0.03)), f * (p1 + Vector3(0, 0, 0.03)), f * o1, f * o0], PALE[2 + i % 2], f.basis.z, S.PLASTER)
	for s in [-1.0, 1.0]:
		if half > r + 0.001:
			P.face(b, [f * Vector3(x + s * r, spring, 0), f * Vector3(x + s * half, spring, 0), f * Vector3(x + s * half, top, 0)], K.shade(BRICKS, m, spring, 0.0, salt, 0.1), f.basis.z, S.BRICK)


# --- the citadel -------------------------------------------------------------------------

## The upper court: a wall of blind arches holds it up, a broad stair in the middle.
static func _citadel(b: Models.Builder) -> void:
	var z := -2.75
	var step := 0.6
	for j in 8:
		for i in 32:
			var x := -9.6 + i * step
			var zz := z - (j + 1) * step
			if inside(Vector2(x + step * 0.5, zz + step * 0.5), 0.1):
				P.face(b, [Vector3(x, HIGH, zz), Vector3(x + step, HIGH, zz), Vector3(x + step, HIGH, zz + step), Vector3(x, HIGH, zz + step)], P.SLAB[1 + int(K.rnd(i, j + 40) * 3.99)], Vector3.UP, S.PLASTER)
	var m := K.mass(-0.7, HIGH + 0.5)
	for side: Array in [[-8.9, GATE - 1.05], [GATE + 1.05, 8.9]]:
		var x0: float = side[0]
		var x1: float = side[1]
		var f := at(Vector3(x0, 0, z))
		var w := x1 - x0
		var n := roundi(w / 1.35)
		var half := w / n * 0.5
		P.panel(b, f, 0.0, w, 0.0, HIGH, -0.22, BRICKS[0], S.BRICK)
		for i in n:
			_arch(b, f, half * (2 * i + 1), half - 0.2, half, 0.42, HIGH, m, 200 + i)
			for e in [-1.0, 1.0]:
				var xm: float = half * (2 * i + 1) + e * half
				brick(b, f, minf(xm, xm - e * 0.2), maxf(xm, xm - e * 0.2), 0.0, 0.42, m, 210 + i)
				P.face(b, [f * Vector3(xm - e * 0.2, 0, 0), f * Vector3(xm - e * 0.2, 0, -0.22), f * Vector3(xm - e * 0.2, 0.42, -0.22), f * Vector3(xm - e * 0.2, 0.42, 0)], BRICKS[1], Vector3(-e, 0, 0), S.BRICK)
			if i % 2 == 0:  # what is kept under them
				P.barrel(b, f * Vector3(half * (2 * i + 1) - 0.14, 0, 0.02), 220 + i)
				P.pithos(b, f * Vector3(half * (2 * i + 1) + 0.2, 0, 0.08), 0.62, 0.0, true, 230 + i)
			else:
				P.crate(b, f * Vector3(half * (2 * i + 1), 0, 0.12), 0.36, 0.2, 240 + i)
		box(b, at(f * Vector3(w * 0.5, HIGH - 0.03, -0.06)), Vector3(w, 0.1, 0.3), PALE, S.PLASTER, 250, K.mass(0, HIGH + 0.2))
		for i in roundi(w / 0.42):  # the parapet: short pale posts with a rail
			K.block(b, at(f * Vector3((i + 0.5) * w / roundi(w / 0.42), HIGH + 0.07, -0.06)), Vector3(0.12, 0.2, 0.12), PALE, 260 + i, K.mass(HIGH - 0.4, HIGH + 0.4))
		box(b, at(f * Vector3(w * 0.5, HIGH + 0.27, -0.06)), Vector3(w, 0.07, 0.2), PALE, S.PLASTER, 251, K.mass(0.4, HIGH + 0.4))
	# the stair, between two low brick cheeks with bronze bowls on them
	var steps := 7
	for i in steps:
		var y := HIGH * (steps - i) / steps
		box(b, at(Vector3(GATE, 0, z + (i + 0.5) * 0.22 - 0.02)), Vector3(1.75, y, 0.24), PALE, S.PLASTER, 270 + i, K.mass(-0.6, HIGH + 0.3))
	for e in [-1.0, 1.0]:
		box(b, at(Vector3(GATE + e * 0.98, 0, z + 0.75)), Vector3(0.26, 0.62, 1.6), BRICKS, S.BRICK, 280)
		box(b, at(Vector3(GATE + e * 0.98, 0.62, z + 0.75)), Vector3(0.34, 0.07, 1.68), PALE, S.PLASTER, 281)
		brazier(b, Vector3(GATE + e * 0.98, 0.69, z + 1.3), 285, 0.34)
		banner(b, at(Vector3(GATE + e * 1.75, 0, z)), 0.0, HIGH - 0.08, 0.36, 0.62, 0.1)


## The commander's hall: a brick hall behind a porch of four crimson columns, a pale gable with the great shield.
static func _hall(b: Models.Builder) -> void:
	var x0 := GATE - 1.95
	var x1 := GATE + 1.95
	var z0 := -6.5
	var z1 := -4.35
	var porch := -3.55
	var top := HIGH + 1.55
	box(b, at(Vector3(GATE, HIGH - 0.02, (z0 + porch) * 0.5 + 0.05)), Vector3(4.3, 0.16, porch - z0 + 0.35), PALE, S.PLASTER, 400)
	var all := room(b, x0, x1, z0, z1, HIGH + 0.14, top, 410)
	var front: Transform3D = all[0][0]
	P.door(b, front, 1.95, 0.62, 1.0, 420, [CRIMSON[0], CRIMSON[1], CRIMSON[1], CRIMSON[2], CRIMSON[2]], false, HIGH + 0.14)
	for y: float in [0.35, 0.7]:
		P.panel(b, front, 1.66, 2.24, HIGH + y, HIGH + y + 0.06, 0.06, BRONZE[3])
	for x: float in [0.6, 3.3]:
		banner(b, front, x, top - 0.2, 0.42, 0.72)
	for k: int in [2, 3]:
		for x: float in [0.55, 1.4]:
			P.window(b, all[k][0], x, HIGH + 0.6, 0.24, 0.44, false, 4)
	for x: float in [0.8, 1.95, 3.1]:
		P.window(b, all[1][0], x, HIGH + 0.6, 0.24, 0.44, false, 4)
	for i in 4:
		var p := Vector3(lerpf(x0 + 0.2, x1 - 0.2, i / 3.0), HIGH + 0.14, porch - 0.16)
		var m := K.mass(HIGH - 0.4, top)
		K.block(b, at(p), Vector3(0.36, 0.1, 0.36), PALE, 430 + i)
		K.cyl(b, p + Vector3(0, 0.1, 0), p + Vector3(0, 1.16, 0), 0.12, 0.15, CRIMSON, 434 + i, m, 9, null, null, 0.1)
		K.cyl(b, p + Vector3(0, 1.14, 0), p + Vector3(0, 1.24, 0), 0.16, 0.22, K.DARK if false else BRONZE, 438 + i, m, 9)
		K.block(b, at(p + Vector3(0, 1.22, 0)), Vector3(0.42, 0.1, 0.42), PALE, 442 + i)
	box(b, at(Vector3(GATE, top - 0.1, (z0 + porch) * 0.5)), Vector3(4.02, 0.16, porch - z0 + 0.06), PALE, S.PLASTER, 446, K.mass(HIGH, top + 0.2))
	P.gable(b, x0, x1, z0, porch, top + 0.05, 0.92, "z", 450, PALE, ROOF, 0.2, 5)
	var g := at(Vector3(GATE, 0, porch + 0.012))
	shield(b, g, Vector3(0, top + 0.42, 0.01), 0.3, 2)
	for e in [-1.0, 1.0]:
		spear(b, g * Vector3(e * 1.15, top + 0.12, 0.05), g * Vector3(e * 0.35, top + 0.34, 0.05), 460)
		K.lump(b, Vector3(GATE + e * 2.05, top + 0.0, porch + 0.12), Vector3(0.12, 0.3, 0.12), BRONZE, 462, null, 6, 2)
	K.lump(b, Vector3(GATE, top + 1.0, porch + 0.12), Vector3(0.14, 0.36, 0.12), BRONZE, 463, null, 6, 2)


## The great tower: a broad lower part, a wooden gallery all round, a narrower one above, the beacon burning on top.
static func _keep(b: Models.Builder, c: Vector3) -> void:
	var low := 2.75
	var top := 4.7
	P.turned(b, c, 0.0, func() -> void:
		var all := room(b, -1.2, 1.2, -1.2, 1.2, 0.0, low, 600, 0.45)
		var f: Transform3D = all[0][0]
		P.door(b, f, 1.2, 0.5, 0.85, 610)
		for k in 4:
			var g: Transform3D = all[k][0]
			for x: float in [0.55, 1.85]:
				slit(b, g, x, 1.15, 0.42)
			if k:
				slit(b, g, 1.2, 0.7, 0.42)
		banner(b, f, 1.2, low - 0.2, 0.7, 1.15)
		# the gallery
		box(b, at(Vector3(0, low - 0.02, 0)), Vector3(3.0, 0.1, 3.0), K.WOOD, S.PLANKS, 620, K.mass(low - 0.5, low + 0.2))
		for s: Array in P.sides(-1.45, 1.45, -1.45, 1.45):
			var g: Transform3D = s[0]
			for i in 6:
				var x := lerpf(0.04, 2.86, i / 5.0)
				K.beam(b, g * Vector3(x, low + 0.06, 0), g * Vector3(x, low + 0.42, 0), 0.07, K.WOOD, 625 + i, K.mass(low - 0.3, low + 0.6))
				if i % 2 == 0:
					K.beam(b, g * Vector3(x, low - 0.42, -0.24), g * Vector3(x, low - 0.04, -0.02), 0.09, K.WOOD, 630 + i, K.mass(low - 0.8, low + 0.2))
			K.beam(b, g * Vector3(0, low + 0.4, 0), g * Vector3(2.9, low + 0.4, 0), 0.08, K.WOOD, 635, K.mass(low - 0.3, low + 0.6))
			for x: float in [0.65, 1.45, 2.25]:
				shield(b, g, Vector3(x, low + 0.24, 0.05), 0.2, int(x * 10), x < 2.0 and x > 1.0)
		var up := room(b, -0.85, 0.85, -0.85, 0.85, low, top, 640, 0.0)
		for k in 4:
			P.door(b, up[k][0], 0.5, 0.36, 0.7, 645, K.WOOD, k % 2 == 0, low + 0.08)
			P.window(b, up[k][0], 1.15, low + 0.3, 0.26, 0.42, true, k)
			P.window(b, up[k][0], 0.85, low + 1.22, 0.26, 0.38, false, k)
		box(b, at(Vector3(0, top - 0.04, 0)), Vector3(2.0, 0.12, 2.0), PALE, S.PLASTER, 650, K.mass(top - 0.6, top + 0.1))
		for s: Array in P.sides(-1.0, 1.0, -1.0, 1.0):
			merlons(b, s[0], 0.0, 2.0, top + 0.08, 655)
		K.cyl(b, Vector3(0, top + 0.08, 0), Vector3(0, top + 0.42, 0), 0.3, 0.42, BRONZE, 660, null, 10, null, K.GLOW[1])
		for i in 5:
			K.beam(b, Vector3(cos(i * 1.3) * 0.3, top + 0.4, sin(i * 1.3) * 0.3), Vector3(-cos(i * 1.3) * 0.1, top + 0.62, -sin(i * 1.3) * 0.1), 0.08, K.BARK, 661 + i)
		flames(b, Vector3(0, top + 0.4, 0), 2.1, 3))
	flag(b, c + Vector3(-0.85, top + 0.1, -0.85), 1.9, 1.3, 7)


## The treasury and the quarters beside it: a brick house with a flat roof to walk on, a pergola, jars.
static func _treasury(b: Models.Builder) -> void:
	var x0 := 3.75
	var x1 := 6.35
	var z0 := -6.4
	var z1 := -4.5
	var y := HIGH + 1.35
	var all := room(b, x0, x1, z0, z1, HIGH, y, 700)
	P.door(b, all[0][0], 0.75, 0.42, 0.8, 705, P.BLUE.slice(0, 5), false, HIGH)
	P.window(b, all[0][0], 1.75, HIGH + 0.45, 0.28, 0.42, true, 2)
	P.window(b, all[2][0], 0.95, HIGH + 0.45, 0.28, 0.42, true, 2)
	P.window(b, all[3][0], 0.95, HIGH + 0.45, 0.28, 0.42, true, 2)
	P.face(b, [Vector3(x0, y - 0.02, z0), Vector3(x1, y - 0.02, z0), Vector3(x1, y - 0.02, z1), Vector3(x0, y - 0.02, z1)], FLOOR[2], Vector3.UP, S.PLASTER)
	for s: Array in P.sides(x0 - 0.03, x1 + 0.03, z0 - 0.03, z1 + 0.03):
		box(b, Transform3D(s[0].basis, s[0] * Vector3(s[1] * 0.5, y - 0.02, -0.08)), Vector3(s[1], 0.2, 0.16), BRICKS, S.BRICK, 710)
		box(b, Transform3D(s[0].basis, s[0] * Vector3(s[1] * 0.5, y + 0.18, -0.08)), Vector3(s[1] + 0.04, 0.05, 0.2), PALE, S.PLASTER, 711)
	for x: float in [x0 + 0.95, x1 - 0.25]:
		for z: float in [z0 + 0.25, z1 - 0.3]:
			K.beam(b, Vector3(x, y, z), Vector3(x, y + 0.72, z), 0.08, K.WOOD, 715)
	P.awning(b, x0 + 0.85, x1 - 0.15, z0 + 0.15, z1 - 0.2, y + 0.82, y + 0.66, CRIMSON[3], 720)
	P.potted(b, Vector3(x0 + 0.35, y, z1 - 0.35), 1.0, true, 730)
	P.potted(b, Vector3(x0 + 0.35, HIGH, z1 + 0.28), 1.1, false, 731)
	T.vase(b, Vector3(x1 - 0.35, HIGH, z1 + 0.3), 0.75, true, 732)
	P.pithos(b, Vector3(x1 - 0.85, HIGH, z1 + 0.35), 0.8, 0.0, true, 733)
	ballista(b, Vector3(7.35, HIGH, -3.75), 0.9, 740)
	shot(b, Vector3(6.5, HIGH, -3.35), 741)
	ballista(b, Vector3(-7.5, HIGH, -3.9), -0.9, 745)
	shot(b, Vector3(-6.75, HIGH, -3.3), 746)


# --- the court ---------------------------------------------------------------------------

## The barracks: a long house of two floors along the left wall, its gable to the front, doors and a gallery to the court.
static func _barracks(b: Models.Builder) -> void:
	var x0 := -7.85
	var x1 := -5.75
	var z0 := -1.7
	var z1 := 3.1
	var y := 2.0
	var all := room(b, x0, x1, z0, z1, 0.0, y, 800)
	P.gable(b, x0, x1, z0, z1, y, 0.85, "z", 810, BRICKS, ROOF, 0.18, 4)
	var side: Transform3D = all[3][0]
	var w: float = all[3][1]
	for i in 4:
		var x := w * (i + 0.5) / 4.0
		P.door(b, side, x - 0.18, 0.4, 0.78, 820 + i, [CRIMSON[0], CRIMSON[1], CRIMSON[1], CRIMSON[2], CRIMSON[2]])
		P.window(b, side, x, 1.38, 0.24, 0.36, true, i)
		shield(b, side, Vector3(x + 0.33, 0.62, 0.05), 0.2, i, i % 2 == 0)
	P.balcony(b, side, 0.12, w - 0.12, 1.16, 0.62, false, 830)
	for i in 5:
		var x := lerpf(0.2, w - 0.2, i / 4.0)
		K.beam(b, side * Vector3(x, 0, 0.56), side * Vector3(x, 1.12, 0.56), 0.1, K.WOOD, 840 + i, K.mass(-0.3, 1.3))
	for x: float in [0.9, 2.5, 3.9]:  # cloaks hung out over the rail
		P.panel(b, side, x, x + 0.34, 1.05, 1.44, 0.66, CRIMSON[2 + int(x) % 2], S.PLASTER)
	var front: Transform3D = all[0][0]
	P.door(b, front, 0.62, 0.42, 0.8, 850)
	P.window(b, front, 1.5, 0.5, 0.24, 0.36, true, 1)
	for x: float in [0.62, 1.48]:
		P.window(b, front, x, 1.38, 0.24, 0.36, true, 2)
	shield(b, at(Vector3((x0 + x1) * 0.5, 0, z1 + 0.012)), Vector3(0, y + 0.3, 0.01), 0.22, 2)
	for x: float in [0.8, 2.4, 4.0]:
		P.window(b, all[2][0], x, 1.3, 0.24, 0.36, false, 2)
	box(b, at(Vector3(x0 + 0.5, y + 0.2, z0 + 1.0)), Vector3(0.36, 0.95, 0.36), BRICKS, S.BRICK, 860, K.mass(1.5, 3.4))
	box(b, at(Vector3(x0 + 0.5, y + 1.15, z0 + 1.0)), Vector3(0.44, 0.08, 0.44), PALE, S.PLASTER, 861)
	T.table(b, 0.01, 0.01, 0.01, 862)


## The smithy: a brick house with a great chimney, in front of it the open forge under a roof on posts: fire, bellows,
## anvil, a trough; what was made stands out in the court.
static func _smithy(b: Models.Builder) -> void:
	var x0 := 4.95
	var x1 := 7.85
	var z0 := -1.75
	var z1 := 0.55
	var y := 1.5
	var all := room(b, x0, x1, z0, z1, 0.0, y, 900)
	P.gable(b, x0, x1, z0, z1, y, 0.85, "x", 910, BRICKS, ROOF, 0.18, 4)
	P.door(b, all[2][0], 1.1, 0.46, 0.85, 915)
	P.window(b, all[3][0], 1.1, 0.6, 0.28, 0.4, true, 1)
	for k in 3:  # the chimney, narrower as it rises
		box(b, at(Vector3(x1 - 0.55, 0.9 + k * 0.85, z0 + 0.65)), Vector3(0.78 - k * 0.12, 0.86, 0.72 - k * 0.12), BRICKS, S.BRICK, 920 + k, K.mass(0.2, 3.8))
	box(b, at(Vector3(x1 - 0.55, 3.44, z0 + 0.65)), Vector3(0.64, 0.1, 0.58), PALE, S.PLASTER, 924)
	K.lump(b, Vector3(x1 - 0.55, 3.5, z0 + 0.65), Vector3(0.18, 0.06, 0.16), [K.GLOW[0], K.GLOW[1]], 925)
	# the open forge
	P.lean(b, x0 - 0.1, x1 + 0.1, z1, z1 + 0.85, 1.52, 1.3, 930, ROOF, 2)
	for x: float in [x0 + 0.05, (x0 + x1) * 0.5, x1 - 0.05]:
		K.beam(b, Vector3(x, 0, z1 + 0.78), Vector3(x, 1.28, z1 + 0.78), 0.12, K.WOOD, 940, K.mass(-0.3, 1.2))
	box(b, at(Vector3(x1 - 0.75, 0, z1 + 0.62)), Vector3(1.0, 0.5, 0.62), FOOT, S.ROCK, 945)
	K.lump(b, Vector3(x1 - 0.75, 0.48, z1 + 0.7), Vector3(0.34, 0.12, 0.22), [K.GLOW[1], K.GLOW[2], K.GLOW[3]], 946)
	flames(b, Vector3(x1 - 0.75, 0.54, z1 + 0.7), 0.9, 4)
	P.face(b, [Vector3(x1 - 1.3, 0.5, z1 + 0.04), Vector3(x1 - 0.2, 0.5, z1 + 0.04), Vector3(x1 - 0.35, 1.2, z1 + 0.04), Vector3(x1 - 1.15, 1.2, z1 + 0.04)], K.GLOW[0], Vector3.BACK)
	box(b, at(Vector3(x0 + 1.25, 0, z1 + 1.05)), Vector3(0.26, 0.26, 0.26), K.BARK, S.BOARDS, 950)
	K.block(b, at(Vector3(x0 + 1.25, 0.26, z1 + 1.05)), Vector3(0.16, 0.08, 0.14), K.METAL, 951)
	K.block(b, at(Vector3(x0 + 1.28, 0.34, z1 + 1.05)), Vector3(0.42, 0.11, 0.17), K.METAL, 952)
	P.basin(b, Vector3(x0 + 0.42, 0, z1 + 0.95), Vector2(0.4, 0.3), 0.26, 953)
	for i in 5:  # blades on the wall
		K.beam(b, all[0][0] * Vector3(0.35 + i * 0.19, 0.55, 0.05), all[0][0] * Vector3(0.35 + i * 0.19, 0.98, 0.05), 0.055, BRONZE if i % 2 else K.METAL, 955 + i)
	K.beam(b, all[0][0] * Vector3(0.2, 1.02, 0.05), all[0][0] * Vector3(1.25, 1.02, 0.05), 0.06, K.WOOD, 959)
	# finished armour in a row, helmets on a table, ingots
	for i in 4:
		armour(b, Vector3(4.55 + i * 0.68, 0, 2.95 - i * 0.05), -0.1, 960 + i * 9, i % 2 == 0)
	P.turned(b, Vector3(7.55, 0, 2.55), -0.5, func() -> void:
		T.table(b, 0.9, 0.42, 0.4, 990)
		for i in 3:
			helmet(b, Vector3(-0.28 + i * 0.28, 0.4, 0), 991 + i, 0.95))
	for i in 6:
		K.block(b, at(Vector3(4.62 + (i % 3) * 0.2, 0.09 * (i / 3), 1.05 + 0.12 * (i / 3)), 0.0), Vector3(0.17, 0.09, 0.34), BRONZE, 995 + i)


## What stands in the open: the bronze hoplite, the training ring, racks, the well, engines, stores.
static func _court(b: Models.Builder) -> void:
	_hoplite(b, Vector3(GATE, 0, 1.5))
	# the ring: raked sand in a circle of stones
	var c := Vector3(-2.95, 0, 1.35)
	K.face_round(b, c + Vector3(0, 0.03, 0), Vector3.UP, 1.72, P.FIELD[3], 3, 18)
	K.face_round(b, c + Vector3(0, 0.045, 0), Vector3.UP, 1.6, Color("dfca9c"), 3, 18)
	for i in 18:
		if i in [4, 5]:
			continue  # the way in, from the front
		var a := TAU * i / 18.0 + 0.1
		K.block(b, at(c + Vector3(cos(a), 0, -sin(a)) * 1.7, a + PI * 0.5), Vector3(0.5, 0.17, 0.17), PALE, 1000 + i, K.mass(-0.2, 0.3))
	dummy(b, c + Vector3(-0.75, 0.04, -0.75), 0.3, 1020)
	dummy(b, c + Vector3(0.35, 0.04, -1.0), 0.0, 1021)
	dummy(b, c + Vector3(-1.05, 0.04, 0.35), 0.6, 1022)
	P.turned(b, c + Vector3(1.0, 0.04, -0.45), -0.35, func() -> void:  # a target of straw
		for e in [-1.0, 1.0]:
			K.beam(b, Vector3(e * 0.25, 0, 0.1), Vector3(0, 0.95, -0.1), 0.06, K.WOOD, 1030)
		for q: Array in [[0.34, K.GRAIN[3], 0.0], [0.23, CRIMSON[3], 0.015], [0.11, P.WHITE[4], 0.03]]:
			K.face_round(b, Vector3(0, 0.52, 0.12 + q[2]), Vector3(0, 0.1, 1), q[0], q[1], 1, 10)
		K.beam(b, Vector3(0.06, 0.55, 0.14), Vector3(0.14, 0.62, 0.5), 0.045, K.WOOD, 1031))
	rack(b, Vector3(-3.0, 0, -0.95), 0.0, 1.5, 1040)
	rack(b, Vector3(-4.7, 0, 4.1), 0.35, 1.1, 1050)
	rack(b, Vector3(3.15, 0, -1.6), 0.0, 1.3, 1060)
	# two engines ready to be brought to the wall, their stones and bolts
	ballista(b, Vector3(-2.35, 0, 4.75), -0.25, 1070, 1.25)
	ballista(b, Vector3(3.75, 0, 4.7), 0.25, 1080, 1.25)
	shot(b, Vector3(-1.25, 0, 5.2), 1090)
	shot(b, Vector3(2.75, 0, 5.3), 1093)
	# the well
	var w := Vector3(-6.75, 0, 4.35)
	K.cyl(b, w, w + Vector3(0, 0.42, 0), 0.42, 0.4, FOOT, 1100, null, 10, null, PALE)
	K.face_round(b, w + Vector3(0, 0.43, 0), Vector3.UP, 0.28, P.WATER[0], 2, 10)
	for e in [-1.0, 1.0]:
		K.beam(b, w + Vector3(e * 0.36, 0.3, 0), w + Vector3(e * 0.36, 1.05, 0), 0.08, K.WOOD, 1101)
	P.slope(b, w + Vector3(-0.5, 0.98, 0.34), w + Vector3(0.5, 0.98, 0.34), w + Vector3(-0.5, 1.25, 0), w + Vector3(0.5, 1.25, 0), 2, K.mass(0.7, 1.4), 1102, ROOF)
	P.slope(b, w + Vector3(0.5, 0.98, -0.34), w + Vector3(-0.5, 0.98, -0.34), w + Vector3(0.5, 1.25, 0), w + Vector3(-0.5, 1.25, 0), 2, K.mass(0.7, 1.4), 1103, ROOF)
	K.beam(b, w + Vector3(0, 1.0, 0), w + Vector3(0, 0.55, 0), 0.05, P.ROPE, 1104)
	# stores by the right wall
	for q: Array in [[7.3, 4.0, 0.46], [6.8, 4.35, 0.38], [7.25, 3.55, 0.36]]:
		P.crate(b, Vector3(q[0], 0, q[1]), q[2], q[0], 1110 + int(q[1] * 9))
	for q: Array in [[6.3, 4.75], [5.95, 5.05], [6.1, 4.4]]:
		P.barrel(b, Vector3(q[0], 0, q[1]), 1120 + int(q[0] * 9))
	for i in 5:  # spears in a barrel
		spear(b, Vector3(6.1, 0.3, 4.4), Vector3(6.1 + cos(i * 1.3) * 0.16, 1.15, 4.4 + sin(i * 1.3) * 0.14), 1130 + i)
	P.stairs(b, Vector3(8.0, 0, 1.9), Vector3(0.05, 0, -1).normalized(), 1.5, WALL_H, 0.5, 8, 1140, PALE)
	P.stairs(b, Vector3(-8.25, 0, 3.2), Vector3(0, 0, -1), 1.4, WALL_H, 0.01, 1, 1150, PALE)


## The hoplite of bronze, twice as tall as a man, on a plinth: shield on the arm, spear raised, the crest crimson.
static func _hoplite(b: Models.Builder, p: Vector3) -> void:
	box(b, at(p), Vector3(1.5, 0.16, 1.5), PALE, S.PLASTER, 1200)
	box(b, at(p + Vector3(0, 0.16, 0)), Vector3(1.0, 0.62, 1.0), BRICKS, S.BRICK, 1201)
	box(b, at(p + Vector3(0, 0.78, 0)), Vector3(1.14, 0.1, 1.14), PALE, S.PLASTER, 1202)
	for s: Array in P.sides(p.x - 0.5, p.x + 0.5, p.z - 0.5, p.z + 0.5):
		lambda(b, s[0], Vector3(0.5, p.y + 0.46, 0.02), 0.36, BRONZE[4])
	var o := p + Vector3(0, 0.88, 0)
	var m := K.mass(o.y - 0.2, o.y + 1.5)
	K.beam(b, o + Vector3(-0.2, 0, -0.1), o + Vector3(-0.08, 0.58, 0), 0.14, BRONZE, 1210, m)
	K.beam(b, o + Vector3(0.18, 0, 0.18), o + Vector3(0.08, 0.58, 0), 0.14, BRONZE, 1211, m)
	K.cyl(b, o + Vector3(0, 0.46, 0), o + Vector3(0, 0.7, 0), 0.24, 0.17, BRONZE, 1212, m, 8)
	K.cyl(b, o + Vector3(0, 0.66, 0), o + Vector3(0, 1.08, 0), 0.17, 0.24, BRONZE, 1213, m, 8, null, BRONZE[2])
	P.face(b, [o + Vector3(-0.22, 1.08, -0.18), o + Vector3(0.22, 1.08, -0.18), o + Vector3(0.36, 0.1, -0.42), o + Vector3(-0.36, 0.1, -0.42)], CRIMSON[2], Vector3(0, 0.2, -1), S.PLASTER)
	P.face(b, [o + Vector3(-0.22, 1.08, -0.17), o + Vector3(0.22, 1.08, -0.17), o + Vector3(0.36, 0.1, -0.41), o + Vector3(-0.36, 0.1, -0.41)], CRIMSON[1], Vector3(0, 0.2, 1), S.PLASTER)
	helmet(b, o + Vector3(0, 1.1, 0), 1220, 1.55)
	K.beam(b, o + Vector3(0.22, 1.0, 0), o + Vector3(0.5, 1.2, 0.05), 0.11, BRONZE, 1221, m)
	spear(b, o + Vector3(0.5, 0.35, 0.12), o + Vector3(0.52, 2.15, -0.02), 1222)
	K.beam(b, o + Vector3(-0.22, 1.0, 0), o + Vector3(-0.36, 0.78, 0.18), 0.11, BRONZE, 1223, m)
	shield(b, Transform3D(Basis(Vector3.UP, -0.3), o + Vector3(-0.3, 0.74, 0.3)), Vector3.ZERO, 0.38, 2)


# --- down to the sea ---------------------------------------------------------------------

static func _stair_and_quay(b: Models.Builder) -> void:
	# the way down the cliff
	var n := 11
	var z0 := 7.55
	var run := 0.27
	P.slabs(b, GATE - 1.0, GATE + 1.0, 6.9, z0, 0.03, false, 21)
	for i in n:
		var y := lerpf(0.0, QUAY, (i + 0.5) / n)
		box(b, at(Vector3(GATE, SEA - 1.0, z0 + (i + 0.5) * run)), Vector3(1.7, y - SEA + 1.0, run + 0.01), PALE, S.PLASTER, 1300 + i, K.mass(SEA - 1.0, 0.6))
	for e in [-1.0, 1.0]:
		for k in 3:  # cheeks stepping down with it
			var z := z0 + (k + 0.5) * n * run / 3.0
			var y := lerpf(0.34, QUAY + 0.62, k / 2.0)
			box(b, at(Vector3(GATE + e * 1.0, SEA - 1.0, z)), Vector3(0.32, y - SEA + 1.0, n * run / 3.0), BRICKS, S.BRICK, 1320 + k, K.mass(SEA - 1.5, 0.8))
			box(b, at(Vector3(GATE + e * 1.0, y, z)), Vector3(0.4, 0.07, n * run / 3.0 + 0.04), PALE, S.PLASTER, 1325 + k, K.mass(QUAY - 1, 0.6))
		brazier(b, Vector3(GATE + e * 1.0, QUAY + 0.69, z0 + n * run - 0.5), 1330, 0.36)
	# the quay
	var x0 := -3.6
	var x1 := 5.6
	var a := 9.7
	var c := 12.9
	P.slabs(b, x0, x1, a, c, QUAY + 0.02, false, 31)
	for s: Array in P.sides(x0, x1, 8.6, c):
		var f: Transform3D = s[0]
		var w: float = s[1]
		for i in roundi(w / 0.8):
			var u := w / roundi(w / 0.8)
			P.panel(b, f, i * u, (i + 1) * u, QUAY - 0.3, QUAY, 0.0, P.WALL[2 + i % 2], S.ROCK)
			P.panel(b, f, i * u, (i + 1) * u, QUAY - 1.6, QUAY - 0.3, 0.0, P.WALL[1], S.ROCK)
			if s != P.sides(x0, x1, 8.6, c)[1]:
				box(b, Transform3D(f.basis, f * Vector3((i + 0.5) * u, QUAY - 0.12, -0.13)), Vector3(u - 0.015, 0.2, 0.3), PALE, S.PLASTER, 1340 + i, K.mass(QUAY - 0.6, QUAY + 0.2))
	P.face(b, [Vector3(x0, QUAY, 8.6), Vector3(x1, QUAY, 8.6), Vector3(x1, QUAY, a), Vector3(x0, QUAY, a)], P.SLAB[2], Vector3.UP, S.PLASTER)
	# the watchtower at its left end, the light of the harbour on it
	tower(b, Vector3(-2.75, QUAY, 11.0), 0.68, 2.3, true, 1360, -1.4)
	banner(b, at(Vector3(-2.75, QUAY, 11.68)), 0.0, 1.95, 0.46, 1.0, 0.09)
	flames(b, Vector3(-2.75, QUAY + 2.35, 11.0), 1.3, 2)
	# the crane: a mast with a long arm, a crate of spears hanging from it
	var p := Vector3(-0.95, QUAY, 12.15)
	box(b, at(p), Vector3(0.6, 0.16, 0.6), K.WOOD, S.PLANKS, 1370)
	K.beam(b, p + Vector3(0, 0.1, 0), p + Vector3(0, 1.9, 0), 0.17, K.WOOD, 1371, K.mass(p.y - 0.3, p.y + 2.1))
	K.beam(b, p + Vector3(0.45, 1.35, -0.5), p + Vector3(-0.75, 2.25, 0.85), 0.12, K.WOOD, 1372, K.mass(p.y, p.y + 2.3))
	K.beam(b, p + Vector3(0, 0.9, 0), p + Vector3(-0.4, 1.9, 0.45), 0.09, K.WOOD, 1373)
	K.beam(b, p + Vector3(-0.73, 2.2, 0.83), p + Vector3(-0.73, 0.82, 0.83), 0.055, P.ROPE, 1374)
	P.rope(b, p + Vector3(0.45, 1.35, -0.5), p + Vector3(0.1, 0.35, -0.05), 0.06, 1375)
	K.cyl(b, p + Vector3(-0.1, 0.42, 0.13), p + Vector3(0.12, 0.42, 0.13), 0.12, 0.12, P.ROPE, 1376, null, 8, K.WOOD[3], K.WOOD[3])
	P.crate(b, p + Vector3(-0.73, 0.4, 0.83), 0.42, 0.3, 1377)
	# the armourer's stall, where the trade will be done
	P.turned(b, Vector3(3.55, QUAY, 11.1), 0.0, func() -> void:
		K.block(b, at(Vector3(0, 0, 0.3)), Vector3(1.9, 0.4, 0.4), K.WOOD, 1380, K.mass(-0.2, 0.6))
		P.panel(b, at(Vector3(-0.95, 0, 0.5)), 0.0, 1.9, 0.06, 0.4, 0.012, CRIMSON[2], S.PLASTER)
		lambda(b, at(Vector3(0, 0.23, 0.53)), Vector3.ZERO, 0.26, BRONZE[4])
		for i in 3:
			helmet(b, Vector3(-0.7 + i * 0.32, 0.4, 0.3), 1385 + i, 1.05)
		for i in 3:
			K.beam(b, Vector3(0.28 + i * 0.2, 0.44, 0.16), Vector3(0.34 + i * 0.2, 0.44, 0.46), 0.06, BRONZE if i % 2 == 0 else K.METAL, 1390 + i)
		for x: float in [-1.05, 1.05]:
			K.beam(b, Vector3(x, 0, -0.55), Vector3(x, 1.25, -0.55), 0.08, K.WOOD, 1394)
		P.awning(b, -1.15, 1.15, -0.6, 0.5, 1.32, 1.0, CRIMSON[3], 1395)
		for i in 3:
			shield(b, at(Vector3(-0.66 + i * 0.66, 0.7, -0.5)), Vector3.ZERO, 0.24, i, i != 1))
	armour(b, Vector3(5.0, QUAY, 11.35), 0.0, 1400)
	armour(b, Vector3(2.15, QUAY, 10.75), 0.1, 1410, false)
	rack(b, Vector3(3.5, QUAY, 9.95), 0.0, 1.4, 1420, false)
	for q: Array in [[4.95, 12.2, 0.46], [4.45, 12.4, 0.36], [5.0, 12.2, 0.0], [-1.75, 10.3, 0.42], [-1.3, 10.05, 0.34]]:
		if q[2] > 0.0:
			P.crate(b, Vector3(q[0], QUAY, q[1]), q[2], q[0] * 2.0, 1430 + int(q[0] * 7))
	P.crate(b, Vector3(4.92, QUAY + 0.46, 12.2), 0.34, 0.5, 1445)
	for q: Array in [[3.75, 12.45], [3.4, 12.25], [-0.6, 10.2]]:
		P.barrel(b, Vector3(q[0], QUAY, q[1]), 1450 + int(q[0] * 7))
	for i in 3:
		P.amphora(b, Vector3(-0.25 + i * 0.24, QUAY, 10.05 + 0.1 * (i % 2)), Vector3(0.05, 1, -0.1).normalized(), 1460 + i)
	P.coil(b, Vector3(0.35, QUAY + 0.02, 12.35), 0.2, 1470)
	for x: float in [-2.2, 3.0, 5.2]:
		K.drum(b, Vector3(x, QUAY, 12.6), 0.12, 0.1, 0.24, K.STONE, 1475 + int(x), K.STONE[4], 7)
	for x: float in [-3.2, -1.6, 4.4]:
		K.beam(b, Vector3(x, QUAY + 0.02, c + 0.05), Vector3(x, SEA - 0.7, c + 0.05), 0.12, K.WOOD, 1480)


static func _pier(b: Models.Builder) -> void:
	var y := QUAY + 0.02
	var x0 := 1.05
	var x1 := 2.55
	P.deck(b, x0, x1, 12.85, 18.0, y, 1500, [[x0, 14.0, 0.5], [x1, 14.0, 0.5], [x0, 15.6, 0.5], [x1, 15.6, 0.5], [x0, 17.9, 0.95], [x1, 17.9, 0.95], [x0, 16.8, 0.1], [x1, 16.8, 0.5]])
	for q: Array in [[x1, 14.0, 15.6], [x1, 15.6, 16.8], [x1, 16.8, 17.9], [x0, 14.0, 15.6]]:
		P.rope(b, Vector3(q[0], y + 0.42, q[1]), Vector3(q[0], y + 0.42, q[2]), 0.13, 1510)
	for x: float in [x0, x1]:  # bronze fire bowls light the end
		K.cyl(b, Vector3(x, y + 0.93, 17.9), Vector3(x, y + 1.08, 17.9), 0.08, 0.17, BRONZE, 1515, null, 8, null, K.GLOW[1])
		flames(b, Vector3(x, y + 1.04, 17.9), 0.7, 1)
	for e: Array in [[x0 - 0.12, -1.0], [x1 + 0.12, 1.0]]:  # two flags where one steps off it
		flag(b, Vector3(e[0], y, 13.05), 1.9, 0.85, 1520 + int(e[1]))
	P.crate(b, Vector3(2.2, y, 14.75), 0.4, 0.15, 1530)
	P.crate(b, Vector3(2.22, y, 16.2), 0.34, -0.2, 1531)
	P.crate(b, Vector3(2.2, y + 0.4, 14.75), 0.28, 0.6, 1532)
	P.barrel(b, Vector3(1.35, y, 16.25), 1533)
	P.coil(b, Vector3(1.4, y, 14.6), 0.18, 1534)
	P.coil(b, Vector3(2.1, y, 17.3), 0.18, 1535)
	K.block(b, at(Vector3(1.42, y, 17.2), 0.1), Vector3(0.36, 0.22, 1.0), P.BOX, 1540)  # a long chest of spears, open
	for i in 4:
		spear(b, Vector3(1.3 + i * 0.08, y + 0.25, 16.75), Vector3(1.32 + i * 0.08, y + 0.27, 17.7), 1541 + i)


## Cypresses and shrubs, inside and on the rock round the walls.
static func _green(b: Models.Builder) -> void:
	var i := 0
	for q: Array in [[-2.0, HIGH, -3.55, 1.9], [3.45, HIGH, -3.6, 1.9], [-1.75, HIGH, -6.2, 2.3], [3.3, HIGH, -6.3, 2.1], [-4.95, 0, -1.95, 1.7], [4.35, 0, -1.9, 1.7], [-5.0, 0, 5.3, 1.6], [7.75, 0, 2.95, 0.0]]:
		if q[3] > 0.0:
			Trees.into(b, "cypress", i % 2, Vector3(q[0], q[1], q[2]), q[3])
		i += 1
	Trees.into(b, "olive", 0, Vector3(4.45, 0, 5.75), 1.25)
