extends RefCounted
## The old lighthouse on a rock of its own (plans/neutral-places.md): given up long ago, but whole enough to be lit again.
## Such towers stood on Thasos from about 500 BC: bare worn stone, a fire of driftwood on the top. Here a square foot, an
## eight-sided middle and a round head, each narrower than the one below. The way up runs round the outside: a long flight
## along the front to the first ledge, a second one round the middle, a ladder to the fire. The wood goes up by the hoist
## from the stacks of driftwood on the right. The keeper's hut has half fallen in; his nets still hang on their poles.
##
## Front to the south (+z), the origin in the middle of the rock at the height of the ground. Unlit: the fire is the game's.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Trees := preload("res://scripts/trees.gd")
const S := PixelArt.Surf

const WORN := [Color("6c6d70"), Color("888783"), Color("a19d93"), Color("b6b0a2"), Color("c8c1b0")]     # grey limestone, bleached
const DAMP := [Color("5b6063"), Color("73787a"), Color("8a8d8b"), Color("9d9f99"), Color("afafa6")]     # ... and the darker blocks in it
const LICHEN := [Color("7d7450"), Color("948a5a"), Color("a99d66"), Color("bbae74"), Color("cabd84")]
const RENDER := [Color("b0a68f"), Color("c6bca3"), Color("d6cdb4"), Color("e0d8c1"), Color("e7e0cb")]   # what is left of the lime
const MOSS := [Color("4a5a34"), Color("5c6e3c"), Color("728346"), Color("889653"), Color("9fa865")]
const DRIFT := [Color("665f5c"), Color("857d77"), Color("a29a91"), Color("bab2a6"), Color("cfc7b9")]     # wood bleached by the sea
const OLD := [Color("5c5145"), Color("7b6e5a"), Color("958770"), Color("a99b82"), Color("bbad94")]       # old straw, gone grey
const BRONZE := [Color("4c3a2a"), Color("6d5230"), Color("8c6c3c"), Color("a98649"), Color("c4a25c")]
const PATINA := [Color("2f5a54"), Color("3f7468"), Color("558f7e"), Color("70a892"), Color("8fbfa8")]    # bronze gone green
const JOINT := Color("5a5759")
const GULL := [Color("b9bcc0"), Color("d2d3d2"), Color("e3e2dc"), Color("eae8e0"), Color("ebe9e2")]
const WING := [Color("5f6770"), Color("727b84"), Color("858f97"), Color("98a1a7"), Color("a9b1b4")]

const MID := Vector3(-2.5, 0, -3.25)   # the tower
const FOOT := 0.62                     # the ledges of the tower: top of its steps, first, second, the fire
const LEDGE1 := 3.2
const LEDGE2 := 6.0
const TOP := 8.1
const GROUND := -0.12                  # the land lies a little lower than y 0, sinking toward the beach
const HUT := Vector3(4.6, 0, -4.1)
const HUT_YAW := -0.13

## Ground nobody can walk on, in units from the middle: x, z, width, depth.
const BUILT: Array[Rect2] = [Rect2(-4.8, -5.6, 4.6, 4.75), Rect2(-0.2, -2.35, 1.0, 1.5), Rect2(-6.8, -5.4, 2.0, 2.8),  # tower, foot of the stair, rubble
	Rect2(0.9, -4.95, 2.0, 2.45), Rect2(3.0, -5.3, 3.2, 2.5), Rect2(3.2, -0.85, 2.7, 0.6), Rect2(5.9, -2.45, 0.9, 0.9)]  # wood, hut, nets, cistern
## Where the fire burns: in the basket on the top.
const FIRE := Vector3(MID.x, TOP + 0.62, MID.z)


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_ground(b)
	_tower(b)
	_flights(b)
	_head(b)
	_hoist(b)
	_rubble(b)
	_driftwood(b)
	_hut(b)
	_nets(b)
	_green(b)
	_birds(b)
	b.spot = Vector3(1.0, 0, -1.6)


# --- stone -------------------------------------------------------------------------------

static func at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## Courses of dressed stone up a tower. `line` gives the outline of one course: corners round it, seen from above against
## the clock from the front. Each stone has a tone and a depth of its own; some are green with moss or yellow with lichen.
static func courses(b: Models.Builder, line: Callable, y0: float, y1: float, n: int, salt: int, m: K.Mass, long := 0.62) -> void:
	for k in n:
		var a := lerpf(y0, y1, float(k) / n)
		var c := lerpf(y0, y1, float(k + 1) / n)
		var ring: Array = line.call((k + 0.5) / n, k)
		var next: Array = line.call((k + 1.5) / n, k + 1) if k < n - 1 else []
		for i in ring.size():
			var p: Vector3 = ring[i]
			var q: Vector3 = ring[(i + 1) % ring.size()]
			var w := p.distance_to(q)
			if w < 0.02:
				continue
			var d := (q - p) / w
			var out := d.cross(Vector3.UP)
			var f := Transform3D(Basis(d, Vector3.UP, out), Vector3(p.x, 0, p.z))
			P.panel(b, f, 0.0, w, a, c, -0.035, JOINT, S.ROCK)
			var parts := maxi(1, roundi(w / long))
			var x := 0.0
			for s in parts:
				var id := salt + k * 131 + i * 17 + s * 5
				var e := w if s == parts - 1 else clampf(w * (s + 1.0) / parts + (K.rnd(id, 3) - 0.5) * long * 0.45 + (0.25 * long if k % 2 else 0.0), x + 0.1, w - 0.1)
				if K.rnd(id, 5) < 0.035 and parts > 2:  # a stone has fallen out
					P.panel(b, f, x, e, a, c, -0.02, Color("4a4650"), S.ROCK)
				else:
					var ramp := WORN
					var chance := K.rnd(id, 7)
					if chance < 0.03 + 0.1 * (1.0 - m.tall(a)):
						ramp = MOSS
					elif chance < 0.32:
						ramp = DAMP
					elif chance > 0.93:
						ramp = LICHEN
					P.panel(b, f, x + 0.022, e - 0.022, a + 0.034, c - 0.004, 0.035 * K.rnd(id, 9), K.shade(ramp, m, (a + c) * 0.5, 0.2, id, 0.62), S.ROCK)
				x = e
		if next.is_empty() or next.size() != ring.size() or _apart(ring, next):
			cap(b, ring, c, K.shade(WORN, m, c, 1.0, salt + k, 0.2))


static func _apart(a: Array, c: Array) -> bool:
	for i in a.size():
		if (a[i] as Vector3).distance_to(c[i]) > 0.08:
			return true
	return false


static func cap(b: Models.Builder, ring: Array, y: float, col: Color, surf := S.ROCK) -> void:
	var mid := Vector3.ZERO
	for p: Vector3 in ring:
		mid += p / ring.size()
	mid.y = y
	for i in ring.size():
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % ring.size()]
		P.face(b, [mid, Vector3(p.x, y, p.z), Vector3(q.x, y, q.z)], col, Vector3.UP, surf)


static func ring_of(r: float, n: int, turn := 0.0) -> Array:
	var out := []
	for i in n:
		var a := turn + TAU * i / n  # from the front
		out.append(MID + Vector3(sin(a), 0, cos(a)) * r)
	return out


## A square, its back left corner eaten away by `bite`.
static func square(h: float, bite := 0.0) -> Array:
	var out := [Vector3(-h, 0, h), Vector3(h, 0, h), Vector3(h, 0, -h)]
	if bite > 0.0:
		out.append_array([Vector3(-h + bite, 0, -h), Vector3(-h + bite, 0, -h + bite), Vector3(-h, 0, -h + bite)])
	else:
		out.append(Vector3(-h, 0, -h))
	return out.map(func(p: Vector3) -> Vector3: return MID + p)


## A ragged patch on a frame: lime that still holds, or the damp.
static func patch(b: Models.Builder, f: Transform3D, x: float, y: float, rx: float, ry: float, z: float, col: Color, surf: int, salt: int) -> void:
	var rim := []
	for i in 9:
		var a := i * TAU / 9.0
		var r := 0.62 + 0.5 * K.rnd(i, salt)
		rim.append(f * Vector3(x + cos(a) * rx * r, y + sin(a) * ry * r, z))
	for i in range(1, 8):
		P.face(b, [rim[0], rim[i], rim[i + 1]], col, f.basis.z, surf)


## A crack running down a wall in short zigzags.
static func crack(b: Models.Builder, f: Transform3D, from: Vector2, steps: int, salt: int, z := 0.045) -> void:
	var p := from
	for i in steps:
		var q := p + Vector2((0.16 if i % 2 else -0.13) + (K.rnd(i, salt) - 0.5) * 0.16, -0.2 - 0.12 * K.rnd(i, salt + 1))
		var w := 0.05 * (1.0 - 0.6 * float(i) / steps) + 0.018
		P.face(b, [f * Vector3(p.x - w, p.y, z), f * Vector3(p.x + w, p.y, z), f * Vector3(q.x + w, q.y, z), f * Vector3(q.x - w, q.y, z)], Color("413d46"), f.basis.z)
		p = q


## A squared stone that has fallen, lying as it fell.
static func fallen(b: Models.Builder, p: Vector3, size: Vector3, turn: Vector3, salt: int) -> void:
	var m := K.mass(p.y - 0.25, p.y + size.y * 1.3)
	K.block(b, Transform3D(Basis.from_euler(turn), p), size, WORN, salt, m, 0.25)
	if K.rnd(salt, 4) < 0.5:
		K.lump(b, p + Vector3(0, size.y * 0.86, 0), Vector3(size.x * 0.36, 0.06, size.z * 0.36), MOSS, salt + 1, null, 6, 1)


# --- the ground --------------------------------------------------------------------------

## Trodden earth between the places, a way of worn slabs from the beach to the foot of the stair, a branch to the hut.
static func _ground(b: Models.Builder) -> void:
	for q: Array in [[-1.6, -0.55, 3.3, 0.75, "a08a66"], [1.9, -2.4, 2.0, 1.3, "a08a66"], [4.2, -1.55, 1.9, 0.75, "9a8461"]]:
		T.patch(b, Vector3(q[0], land(q[1]), q[1]), q[2], q[3], Color(q[4]), S.DIRT, int(q[2] * 9))
	var i := 0
	for q: Array in [[1.5, 1.2], [1.12, 0.86], [1.55, 0.48], [1.05, 0.12], [1.5, -0.32], [1.02, -0.72], [1.75, -0.86], [2.35, -1.2], [2.95, -1.55], [3.4, -2.05], [4.0, -2.3]]:
		var c := Vector3(q[0], land(q[1]) + 0.035, q[1])
		var rim := []
		for k in 6:
			var a := TAU * k / 6.0 + i
			rim.append(c + Vector3(cos(a) * 1.25, 0, sin(a) * 0.85) * (0.21 + 0.09 * K.rnd(k, i)))
		for k in 6:
			P.face(b, [c, rim[k], rim[(k + 1) % 6]], [DAMP[3], WORN[3], WORN[2], DAMP[4]][i % 4], Vector3.UP, S.ROCK)
		i += 1


## How high the land lies here.
static func land(z: float) -> float:
	return GROUND + 0.02 - 0.06 * clampf((z + 2.0) / 3.0, 0.0, 1.2)


# --- the tower ---------------------------------------------------------------------------

static func _tower(b: Models.Builder) -> void:
	# two broad steps under it, their edges broken away here and there
	var m := K.mass(-0.6, 1.4)
	courses(b, func(_t: float, _k: int) -> Array: return square(2.3), -0.4, 0.3, 1, 10, m, 0.8)
	courses(b, func(_t: float, _k: int) -> Array: return square(2.02, 0.35), 0.3, FOOT, 1, 20, m, 0.7)
	# the square foot, leaning in a little; its back left corner has come down
	m = K.mass(-0.2, LEDGE1 + 0.3)
	courses(b, func(t: float, k: int) -> Array: return square(lerpf(1.76, 1.56, t), [0.0, 0.0, 0.0, 0.0, 0.32, 0.55, 0.9][mini(k, 6)]), FOOT, LEDGE1, 7, 30, m)
	var front := Transform3D(Basis(), MID + Vector3(0, 0, 1.71))
	var right := Transform3D(Basis(Vector3.UP, PI * 0.5), MID + Vector3(1.71, 0, 0))
	for q: Array in [[0.85, 2.35, 0.62, 0.45, 3], [-0.05, 2.72, 0.7, 0.3, 5], [1.2, 1.6, 0.3, 0.42, 7]]:
		patch(b, front, q[0], q[1], q[2], q[3], 0.03 - 0.05 * (q[1] - 1.6), RENDER[3 if q[4] != 7 else 2], S.PLASTER, q[4])
	for q: Array in [[-0.7, 2.5, 0.65, 0.5, 9], [0.75, 1.75, 0.45, 0.6, 11]]:
		patch(b, right, q[0], q[1], q[2], q[3], 0.03 - 0.05 * (q[1] - 1.6), RENDER[2], S.PLASTER, q[4])
	crack(b, front, Vector2(1.05, 3.05), 7, 4)
	crack(b, right, Vector2(-0.2, 3.0), 5, 9)
	# a course that stands out under the ledge, parts of it gone
	var rim := square(1.72, 0.95)
	for i in [0, 1, 2]:
		_cornice(b, rim[i], rim[(i + 1) % rim.size()], LEDGE1 - 0.06, 0.16, 60 + i * 11, [[], [2], []][i])
	_parapet(b, MID + Vector3(1.62, 0, 1.62), MID + Vector3(1.62, 0, -1.62), LEDGE1 + 0.1, [0.3, 0.42, 0.34, 0.0, 0.12, 0.3], 90)
	_parapet(b, MID + Vector3(0.1, 0, 1.62), MID + Vector3(1.62, 0, 1.62), LEDGE1 + 0.1, [0.0, 0.16, 0.36], 96)
	# the eight-sided middle
	m = K.mass(LEDGE1 - 1.3, LEDGE2 + 0.3)
	courses(b, func(t: float, _k: int) -> Array: return ring_of(lerpf(1.14, 0.96, t), 8, PI / 8.0), LEDGE1, LEDGE2, 8, 130, m, 0.5)
	for q: Array in [[0, 0.02, 5.45, 0.4, 0.4, 21], [1, 0.05, 5.0, 0.34, 0.6, 23], [7, 0.0, 5.5, 0.3, 0.34, 25], [2, 0.0, 4.75, 0.3, 0.4, 27]]:
		patch(b, _side(8, q[0], 1.2 - (q[2] - LEDGE1) * 0.064), q[1], q[2], q[3], q[4], 0.0, RENDER[3 if q[0] != 2 else 2], S.PLASTER, q[5])
	var slit := _side(8, 0, 1.06)
	P.panel(b, slit, -0.16, 0.16, 5.02, 5.66, 0.03, WORN[4], S.PLASTER)
	P.panel(b, slit, -0.09, 0.09, 5.07, 5.58, 0.045, K.HOLE)
	crack(b, _side(8, 7, 1.08), Vector2(0.1, 5.85), 6, 14)
	var edge := ring_of(1.18, 8, PI / 8.0)
	for i in 8:
		_cornice(b, edge[i], edge[(i + 1) % 8], LEDGE2 - 0.05, 0.14, 170 + i * 7, [1] if i == 5 else [])
	for i in 8:
		P.face(b, [MID + Vector3(0, LEDGE2 + 0.09, 0), edge[i] + Vector3(0, LEDGE2 + 0.09, 0), edge[(i + 1) % 8] + Vector3(0, LEDGE2 + 0.09, 0)], [WORN[3], DAMP[3], WORN[3], WORN[2]][i % 4], Vector3.UP, S.ROCK)
	cap(b, square(1.7, 0.9), LEDGE1 + 0.1, JOINT)
	for i in 6:  # its floor of slabs
		for k in 7:
			var id := 1800 + i * 7 + k
			var x := -1.68 + k * 0.56 - (0.28 if i % 2 else 0.0)
			var z := -1.68 + i * 0.56
			var xa := maxf(x, -1.68)
			var xb := minf(x + 0.535, 1.68)
			if xb - xa < 0.1 or (z < -0.85 and xa < -0.75):
				continue
			var q := [Vector3(xa, 0, z), Vector3(xb, 0, z), Vector3(xb, 0, z + 0.535), Vector3(xa, 0, z + 0.535)]
			P.face(b, q.map(func(p: Vector3) -> Vector3: return MID + p + Vector3(0, LEDGE1 + 0.112, 0)), [WORN[2], WORN[3], DAMP[3], WORN[3], MOSS[3]][int(K.rnd(id, 3) * 4.2)], Vector3.UP, S.ROCK)
	_parapet(b, MID + Vector3(-1.62, 0, -0.5), MID + Vector3(-1.62, 0, 1.0), LEDGE1 + 0.1, [0.0, 0.2, 0.42], 99)


## The middle of one side of a tower of n sides, looking out of it; side 0 looks to the front, 1 is the next to the right.
static func _side(n: int, i: int, r: float) -> Transform3D:
	var yaw := TAU * i / n
	return Transform3D(Basis(Vector3.UP, yaw), MID + Basis(Vector3.UP, yaw) * Vector3(0, 0, r * cos(PI / n)))


static func _cornice(b: Models.Builder, p: Vector3, q: Vector3, y: float, h: float, salt: int, gone: Array) -> void:
	var w := p.distance_to(q)
	var d := (q - p) / w
	var n := maxi(1, roundi(w / 0.6))
	for i in n:
		if i in gone:
			continue
		var c := p + d * w * (i + 0.5) / n - d.cross(Vector3.UP) * 0.1
		K.block(b, Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), Vector3(c.x, y, c.z)), Vector3(w / n - 0.02, h, 0.3), WORN, salt + i, K.mass(y - 0.5, y + 0.2), 0.25)


## What still stands of a parapet: stones of these heights from p to q.
static func _parapet(b: Models.Builder, p: Vector3, q: Vector3, y: float, tall: Array, salt: int) -> void:
	var w := p.distance_to(q)
	var d := (q - p) / w
	for i in tall.size():
		if tall[i] <= 0.0:
			continue
		var c := p + d * w * (i + 0.5) / tall.size() - d.cross(Vector3.UP) * 0.02
		K.block(b, Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), Vector3(c.x, y, c.z)), Vector3(w / tall.size() - 0.03, tall[i], 0.2), WORN, salt + i * 3, K.mass(y - 0.6, y + 0.4), 0.3)


## The long flight along the front from the right up to the first ledge, solid underneath with a small vault through it,
## then the second one round three sides of the middle.
static func _flights(b: Models.Builder) -> void:
	var n := 13
	var x0 := MID.x + 3.05
	var x1 := MID.x - 1.45
	var z := MID.z + 2.06
	var wide := 0.62
	var run := (x0 - x1) / n
	var top := LEDGE1 + 0.1
	var m := K.mass(-0.7, LEDGE1 + 1.6)
	for i in n:
		var y := top * (i + 1) / n
		var x := x0 - run * (i + 0.5)
		var foot := -0.3
		var broken := 0.1 if i in [3, 9] else 0.0
		K.block(b, at(Vector3(x, foot, z - broken * 0.5)), Vector3(run + 0.004, y - foot - 0.075, wide - broken), WORN, 200 + i * 3, m, 0.22)
		K.block(b, at(Vector3(x + 0.02, y - 0.08, z + 0.02 - broken * 0.5)), Vector3(run + 0.05, 0.08, wide + 0.07 - broken), [WORN[3], WORN[3], WORN[4], WORN[4], RENDER[2]], 201 + i * 3, K.mass(y - 0.3, y))
	# its side to the front in courses, cut off along the steps
	var side := Transform3D(Basis(), Vector3(0, 0, z + wide * 0.5 + 0.01))
	var rows := 11
	for k in rows:
		var a := lerpf(-0.3, top - 0.08, float(k) / rows)
		var c := lerpf(-0.3, top - 0.08, float(k + 1) / rows)
		var xr := x0 - run * maxf(0.0, ceilf((c + 0.08) / top * n) - 1.0)  # up to the first step that is as high
		var x := x1 - 0.65
		var i := 0
		while x < xr - 0.08:
			var id := 1500 + k * 19 + i
			var e := minf(x + 0.42 + 0.34 * K.rnd(id, 1), xr)
			if xr - e < 0.2:
				e = xr
			var ramp := MOSS if K.rnd(id, 2) < 0.12 * (1.0 - float(k) / rows) else DAMP if K.rnd(id, 2) < 0.4 else WORN
			P.panel(b, side, x, e, a, c, -0.004, JOINT, S.ROCK)
			P.panel(b, side, x + 0.022, e - 0.022, a + 0.034, c, 0.0, K.shade(ramp, K.mass(-0.8, LEDGE1 + 0.9), (a + c) * 0.5, 0.2, id, 0.62), S.ROCK)
			x = e
			i += 1
	_vault(b, side, x0 - run * 7.6, 0.42)
	# the landing at its head, held up by a pier of stone
	K.block(b, at(Vector3(x1 - 0.32, -0.3, z)), Vector3(0.66, top + 0.22, wide), WORN, 260, m, 0.2)
	K.block(b, at(Vector3(x1 - 0.32, top - 0.08, z)), Vector3(0.74, 0.09, wide + 0.08), WORN, 261, K.mass(top - 0.5, top))
	var flank := Transform3D(Basis(), Vector3(0, 0, z + wide * 0.5 + 0.02))
	for q: Array in [[x1 - 0.1, 2.2, 0.34, 0.5, 31], [x1 + 1.0, 1.75, 0.5, 0.3, 33]]:
		patch(b, flank, q[0], q[1], q[2], q[3], 0.0, RENDER[2], S.PLASTER, q[4])
	for q: Array in [[x0 - 0.6, 0.12, 0.4, 0.2, 35], [x0 - 3.7, 0.2, 0.5, 0.3, 37], [x1 - 0.2, 0.25, 0.4, 0.35, 39]]:
		patch(b, flank, q[0], q[1], q[2], q[3], 0.006, MOSS[1], S.ROCK, q[4])
	crack(b, flank, Vector2(x1 + 0.35, 2.55), 6, 41, 0.012)
	# round the middle: single stones let into the wall, from the left side past the front to the right; one is broken off
	var turn := PI * 1.3
	var steps := 13
	for i in steps:
		var a := -PI * 0.72 + turn * (i + 0.5) / steps
		var y := lerpf(LEDGE1 + 0.1, LEDGE2 + 0.09, (i + 1.0) / steps)
		var dir := Vector3(sin(a), 0, cos(a))
		var out := 0.3 if i == 8 else 0.6
		var c := MID + dir * (0.96 + out * 0.5)
		K.block(b, Transform3D(Basis(Vector3.UP, a), Vector3(c.x, y - 0.17, c.z)), Vector3(turn / steps * 1.42, 0.17, out), WORN, 280 + i * 3, K.mass(y - 0.42, y + 0.02), 0.25)
		P.face(b, [c + Vector3(0, y - 0.17, 0) + dir * out * 0.5 + dir.cross(Vector3.UP) * 0.2, c + Vector3(0, y - 0.17, 0) + dir * out * 0.5 - dir.cross(Vector3.UP) * 0.2, c + Vector3(0, y - 0.17, 0) - dir * out * 0.5 - dir.cross(Vector3.UP) * 0.2, c + Vector3(0, y - 0.17, 0) - dir * out * 0.5 + dir.cross(Vector3.UP) * 0.2], WORN[0], Vector3.DOWN, S.ROCK)


## A low vault in the side of the stair, where the keeper had his oil: dark inside, a ring of long stones round it.
static func _vault(b: Models.Builder, f: Transform3D, x: float, r: float) -> void:
	var spring := 0.42
	var arc := [Vector3(x + r, -0.3, 0.012), Vector3(x + r, spring, 0.012)]
	for i in range(1, 7):
		arc.append(Vector3(x + cos(PI * i / 6.0) * r, spring + sin(PI * i / 6.0) * r, 0.012))
	arc.append(Vector3(x - r, -0.3, 0.012))
	for i in range(1, arc.size() - 1):
		P.face(b, [f * arc[0], f * arc[i], f * arc[i + 1]], K.HOLE, f.basis.z)
	for i in 7:
		var a := PI * (i + 0.5) / 7.0
		var d := Vector3(cos(a), sin(a), 0)
		var t := Vector3(-sin(a), cos(a), 0) * (r * 0.2)
		var c := Vector3(x, spring, 0.03)
		P.face(b, [f * (c + d * r * 0.98 - t), f * (c + d * (r + 0.2) - t * 1.4), f * (c + d * (r + 0.2) + t * 1.4), f * (c + d * r * 0.98 + t)], WORN[2 + (i % 3 + 1) / 2], f.basis.z, S.ROCK)
	P.pithos(b, f * Vector3(x - 0.1, -0.1, 0.12), 0.62, 0.0, false, 1700)


## The round head with its door, the platform on corbels, the basket for the fire.
static func _head(b: Models.Builder) -> void:
	var y0 := LEDGE2 + 0.09
	var m := K.mass(y0 - 1.0, TOP + 0.2)
	courses(b, func(t: float, _k: int) -> Array: return ring_of(lerpf(0.7, 0.6, t), 10, 0.0), y0, TOP - 0.2, 6, 330, m, 0.46)
	var door := _side(10, 1, 0.74)
	door.origin = MID + Basis(Vector3.UP, 0.42) * Vector3(0, 0, 0.7)
	door.basis = Basis(Vector3.UP, 0.42)
	P.panel(b, door, -0.23, 0.23, y0, y0 + 0.86, 0.03, WORN[4], S.PLASTER)
	P.panel(b, door, -0.15, 0.15, y0, y0 + 0.74, 0.045, K.HOLE)
	patch(b, _side(10, 9, 0.72), 0.0, y0 + 0.75, 0.3, 0.42, 0.02, RENDER[3], S.PLASTER, 43)
	for i in 10:  # corbels
		var a := TAU * i / 10.0
		var dir := Vector3(sin(a), 0, cos(a))
		K.block(b, Transform3D(Basis(Vector3.UP, a), MID + dir * 0.8 + Vector3(0, TOP - 0.34, 0)), Vector3(0.18, 0.2, 0.36), WORN, 350 + i, K.mass(TOP - 1.0, TOP), 0.2)
	var edge := ring_of(1.08, 10, PI / 10.0)
	var under := edge.duplicate()
	for i in 10:
		var p: Vector3 = edge[i]
		var q: Vector3 = under[(i + 1) % 10]
		var d := (q - p).normalized()
		P.face(b, [Vector3(p.x, TOP - 0.16, p.z), Vector3(q.x, TOP - 0.16, q.z), Vector3(q.x, TOP, q.z), Vector3(p.x, TOP, p.z)], WORN[3 - i % 2], d.cross(Vector3.UP), S.ROCK)
		var tall: float = [0.12, 0.24, 0.0, 0.0, 0.34, 0.5, 0.44, 0.52, 0.26, 0.0][i]  # the parapet, broken where the hoist stands
		if tall > 0.0:
			_parapet(b, p, q, TOP, [tall], 370 + i * 3)
	cap(b, edge, TOP, K.EARTH[2].lerp(WORN[1], 0.6))
	var down := edge.duplicate()
	down.reverse()
	var mid := MID + Vector3(0, TOP - 0.16, 0)
	for i in 10:
		var p: Vector3 = down[i]
		var q: Vector3 = down[(i + 1) % 10]
		P.face(b, [mid, Vector3(p.x, mid.y, p.z), Vector3(q.x, mid.y, q.z)], WORN[0], Vector3.DOWN, S.ROCK)
	K.face_round(b, MID + Vector3(0, TOP + 0.012, 0), Vector3.UP, 0.62, Color("4f4a4c"), 5, 9)  # soot
	basket(b, MID + Vector3(0, TOP, 0), 400)
	# the ladder from the second ledge, a rung missing
	P.ladder(b, MID + Vector3(-0.62, y0, 1.02), MID + Vector3(-0.42, TOP + 0.32, 0.92), 420, 6)


## The fire basket: a stout ring on three feet, bars bent outward, old ash and a few charred ends in it.
static func basket(b: Models.Builder, p: Vector3, salt: int) -> void:
	var m := K.mass(p.y - 0.3, p.y + 1.0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		K.beam(b, p + Vector3(cos(a) * 0.46, 0, sin(a) * 0.46), p + Vector3(cos(a) * 0.24, 0.42, sin(a) * 0.24), 0.1, BRONZE, salt + i, m)
	K.cyl(b, p + Vector3(0, 0.36, 0), p + Vector3(0, 0.48, 0), 0.26, 0.33, PATINA, salt + 5, m, 9, null, K.DARK)
	for i in 9:
		var a := TAU * i / 9.0
		var d := Vector3(cos(a), 0, sin(a))
		K.beam(b, p + d * 0.32 + Vector3(0, 0.45, 0), p + d * 0.52 + Vector3(0, 0.88, 0), 0.075, BRONZE if i % 3 else PATINA, salt + 10 + i, m)
		var e := Vector3(cos(a + TAU / 9.0), 0, sin(a + TAU / 9.0))
		K.beam(b, p + d * 0.5 + Vector3(0, 0.82, 0), p + e * 0.5 + Vector3(0, 0.82, 0), 0.085, PATINA if i % 4 else BRONZE, salt + 20 + i, m)
	K.lump(b, p + Vector3(0, 0.45, 0), Vector3(0.32, 0.13, 0.32), [Color("5a5658"), Color("6d696a"), Color("807c7a"), Color("96918c"), Color("a8a39c")], salt + 40, null, 8, 1)
	for i in 3:
		var a := i * 2.2 + 0.4
		K.beam(b, p + Vector3(cos(a) * 0.3, 0.52, sin(a) * 0.3), p + Vector3(-cos(a) * 0.2, 0.68, -sin(a) * 0.2), 0.09, [K.DARK, Color("3a3234"), Color("4a4040")], salt + 41 + i)


## The boom that brings up the wood: stepped at the edge of the platform, leaning out over the stacks on the right.
static func _hoist(b: Models.Builder) -> void:
	var foot := MID + Vector3(0.55, TOP, 0.0)
	var tip := MID + Vector3(3.15, TOP + 1.15, 0.18)
	var m := K.mass(TOP - 0.8, TOP + 1.6)
	K.beam(b, foot, tip, 0.15, DRIFT, 450, m)
	K.beam(b, foot + Vector3(-0.1, 0, 0), foot + Vector3(0.15, 1.35, 0.02), 0.13, DRIFT, 451, m)  # the king post
	P.rope(b, foot + Vector3(0.14, 1.3, 0.02), tip - Vector3(0.2, 0.0, 0.02), 0.04, 452, 3)
	P.rope(b, foot + Vector3(0.14, 1.3, 0.02), MID + Vector3(-0.72, TOP + 0.3, -0.5), 0.05, 453, 3)
	var hub := tip + Vector3(-0.08, -0.22, 0)
	K.cyl(b, hub - Vector3(0, 0, 0.06), hub + Vector3(0, 0, 0.06), 0.15, 0.15, PATINA, 455, m, 9, PATINA[3], PATINA[3])
	K.beam(b, hub + Vector3(0, 0.2, 0), hub, 0.07, BRONZE, 456, m)
	var load := Vector3(hub.x + 0.14, 4.1, hub.z)
	K.beam(b, hub + Vector3(0.14, 0, 0), load + Vector3(0, 0.62, 0), 0.05, P.ROPE, 457, K.mass(0, 9))
	bundle(b, load, 0.2, 460)
	# the rope comes down to a windlass among the stacks
	var w := Vector3(hub.x - 0.3, 0, hub.z + 0.95)
	K.beam(b, hub + Vector3(-0.14, 0, 0), w + Vector3(0, 0.55, 0), 0.05, P.ROPE, 470, K.mass(0, 9))
	for e in [-1.0, 1.0]:
		K.beam(b, w + Vector3(e * 0.36, 0, -0.18), w + Vector3(e * 0.36, 0.62, 0), 0.09, DRIFT, 471)
		K.beam(b, w + Vector3(e * 0.36, 0, 0.18), w + Vector3(e * 0.36, 0.62, 0), 0.09, DRIFT, 472)
	K.cyl(b, w + Vector3(-0.42, 0.5, 0), w + Vector3(0.42, 0.5, 0), 0.08, 0.08, DRIFT, 473, null, 7, DRIFT[4], DRIFT[4])
	K.cyl(b, w + Vector3(-0.18, 0.5, 0), w + Vector3(0.14, 0.5, 0), 0.14, 0.14, P.ROPE, 474, null, 8, P.ROPE[1], P.ROPE[1])
	for a in [0.4, 0.4 + PI * 0.5]:
		var d := Vector3(0, cos(a), sin(a)) * 0.26
		K.beam(b, w + Vector3(0.46, 0.5, 0) - d, w + Vector3(0.46, 0.5, 0) + d, 0.055, DRIFT, 475)


## Driftwood tied together, hanging in a sling.
static func bundle(b: Models.Builder, p: Vector3, yaw: float, salt: int) -> void:
	P.turned(b, p, yaw, func() -> void:
		for i in 6:
			var o := Vector3(0, [0.0, 0.0, 0.0, 0.12, 0.12, 0.23][i], [-0.13, 0.0, 0.13, -0.07, 0.07, 0.0][i])
			K.cyl(b, o + Vector3(-0.44 - 0.1 * K.rnd(i, salt), 0.08, 0), o + Vector3(0.44 + 0.1 * K.rnd(i, salt + 1), 0.08 + 0.05 * (i % 2), 0), 0.075, 0.06, DRIFT, salt + i, K.mass(-0.2, 0.5), 5, DRIFT[4], DRIFT[4])
		for e in [-1.0, 1.0]:
			K.beam(b, Vector3(e * 0.24, 0.0, 0.2), Vector3(0, 0.64, 0), 0.045, P.ROPE, salt + 8)
			K.beam(b, Vector3(e * 0.24, 0.0, -0.2), Vector3(0, 0.64, 0), 0.045, P.ROPE, salt + 9))


# --- round the tower ---------------------------------------------------------------------

## What came down from the broken corner lies on the left, half grown over.
static func _rubble(b: Models.Builder) -> void:
	for q: Array in [[-5.15, 0.0, -4.7, 0.62, 0.36, 0.44, 0.2, 0.5, 0.12], [-5.7, -0.05, -4.05, 0.5, 0.34, 0.42, 0.0, -0.4, 0.3], [-5.05, -0.04, -3.75, 0.46, 0.34, 0.38, -0.25, 0.9, 0.0],
			[-5.35, 0.28, -4.4, 0.52, 0.32, 0.4, 0.35, 0.1, -0.3], [-6.2, -0.06, -3.2, 0.56, 0.34, 0.4, 0.0, 0.35, -0.12], [-5.4, -0.08, -2.7, 0.42, 0.32, 0.36, 0.2, -0.7, 0.1], [-6.35, -0.1, -4.9, 0.6, 0.36, 0.44, 0.1, 1.1, 0.0]]:
		fallen(b, Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8]), 500 + int(q[0] * 13 + q[2] * 7))
	for q: Array in [[-4.95, -2.2, 0.16], [-5.9, -2.45, 0.14], [-6.6, -3.9, 0.2], [-5.55, -5.25, 0.22], [-4.85, -4.2, 0.2]]:
		K.rock(b, Vector3(q[0], -0.02, q[1]), Vector3(q[2] * 1.3, q[2], q[2]), 520 + int(q[1] * 9), WORN)
	# a drum of the old parapet that rolled to the front
	K.cyl(b, Vector3(-5.35, 0.2, -0.75), Vector3(-4.95, 0.2, -0.45), 0.24, 0.24, WORN, 530, null, 9, WORN[3], WORN[3])
	# the low wall that once ran round the place
	for q: Array in [[-6.7, -1.7, -6.75, -0.5, 0.3], [-6.65, 0.0, -6.0, 0.95, 0.24], [-5.5, 1.1, -4.2, 1.25, 0.34], [-3.6, 1.2, -2.7, 1.2, 0.2]]:
		var from := Vector3(q[0], 0, q[1])
		var to := Vector3(q[2], 0, q[3])
		var n := maxi(1, roundi(from.distance_to(to) / 0.42))
		for i in n:
			for k in 2:
				if k == 1 and K.rnd(i, int(q[0] * 9)) < 0.45:
					continue
				var p := from.lerp(to, (i + 0.5) / n) + Vector3(0.04 * k, q[4] * 0.55 * k - 0.03, 0.03 * (i % 2))
				K.rock(b, p, Vector3(0.25, q[4] * 0.75, 0.19), 540 + i * 3 + k + int(q[1] * 17), P.FIELD if (i + k) % 3 else MOSS)


## Driftwood sorted to dry: two stacks between stakes, a heap of crooked roots, a chopping block with its axe.
static func _driftwood(b: Models.Builder) -> void:
	for s: Array in [[1.75, -4.35, 0.08, 4, 6], [2.3, -3.1, -0.16, 2, 4]]:
		P.turned(b, Vector3(s[0], -0.08, s[1]), s[2], func() -> void:
			var m := K.mass(-0.3, 1.2)
			for r: int in s[3]:
				for i: int in s[4] - (1 if r == s[3] - 1 else 0):
					var id: int = 560 + r * 11 + i + int(s[0] * 40)
					var thick := 0.125 + 0.02 * K.rnd(id, 2)
					var x: float = (i - (s[4] - 1) * 0.5) * 0.265 + (0.12 if r % 2 else 0.0)
					var l := 0.5 + 0.2 * (K.rnd(id, 1) - 0.5)
					var ramp: Array = [DRIFT, DRIFT, K.BARK, K.WOOD, OLD][int(K.rnd(id, 6) * 4.99)]
					K.cyl(b, Vector3(x + 0.06 * (K.rnd(id, 4) - 0.5), 0.12 + r * 0.225, -l), Vector3(x, 0.12 + r * 0.225, l), thick * 0.85, thick, ramp, id, m, 6, DRIFT[2], null, 0.3)
					K.face_round(b, Vector3(x, 0.12 + r * 0.225, l + 0.004), Vector3.BACK, thick, DRIFT[1], id, 6)
					K.face_round(b, Vector3(x, 0.12 + r * 0.225, l + 0.008), Vector3.BACK, thick * 0.72, [K.WOOD[4], DRIFT[4], K.WOOD[3]][int(K.rnd(id, 8) * 2.99)], id, 6)
			for e in [-1.0, 1.0]:
				K.beam(b, Vector3(e * (s[4] * 0.1325 + 0.13), 0, 0.3), Vector3(e * (s[4] * 0.1325 + 0.09), 0.3 + s[3] * 0.2, 0.3), 0.085, K.BARK, 600))
	var o := Vector3(2.45, -0.05, -1.95)
	for i in 5:  # roots and branches, as the sea left them
		var a := i * 1.27 + 0.4
		var d := Vector3(cos(a), 0, sin(a) * 0.8)
		var mid := o + d * 0.1 + Vector3(0, 0.26 + 0.06 * (i % 3), 0)
		K.cyl(b, o + d * 0.62 + Vector3(0, 0.03, 0), mid, 0.055, 0.085, DRIFT, 610 + i, K.mass(-0.2, 0.7), 5, DRIFT[3])
		K.cyl(b, mid, o - d * 0.36 + Vector3(0, 0.5 + 0.12 * (i % 2), 0), 0.08, 0.035, DRIFT, 620 + i, K.mass(-0.2, 0.7), 5)
	K.drum(b, Vector3(0.95, 0, -1.55), 0.2, 0.18, 0.28, K.BARK, 630, K.WOOD[3], 8)
	K.tool(b, Vector3(1.28, 0.58, -1.42), Vector3(0.99, 0.32, -1.53), "axe", 631)


## The keeper's hut: rough stone with flakes of render, a roof of old straw. Its right half has come down: the ridge pole
## sticks out over it with bare rafters, the gable is a heap of stones.
static func _hut(b: Models.Builder) -> void:
	P.turned(b, HUT, HUT_YAW, func() -> void:
		var m := K.mass(-0.3, 1.1)
		var h := 0.95
		var x0 := -1.45
		var x1 := 1.4
		var z0 := -1.0
		var z1 := 0.95
		var t := 0.24
		# walls as rows of stones; how high each stretch still stands
		_rough(b, Vector3(x0, 0, z1), Vector3(x1, 0, z1), [h, h, h, h, h, 0.72, 0.42, 0.2], t, m, 700)
		_rough(b, Vector3(x1, 0, z1), Vector3(x1, 0, z0), [0.2, 0.34, 0.5, 0.42, 0.66], t, m, 730)
		_rough(b, Vector3(x1, 0, z0), Vector3(x0, 0, z0), [0.66, 0.8, h, h, h, h, h], t, m, 760)
		_rough(b, Vector3(x0, 0, z0), Vector3(x0, 0, z1), [h, h, h, h, h], t, m, 790)
		P.face(b, [Vector3(x0, 0.03, z0), Vector3(x1, 0.03, z0), Vector3(x1, 0.03, z1), Vector3(x0, 0.03, z1)], K.EARTH[2], Vector3.UP, S.DIRT)
		var front := at(Vector3(0, 0, z1 + 0.05))
		patch(b, front, -1.05, 0.62, 0.34, 0.28, 0.0, P.OCHRE[3], S.PLASTER, 51)
		patch(b, front, 0.18, 0.7, 0.24, 0.2, 0.0, P.OCHRE[3], S.PLASTER, 53)
		P.door(b, front, -0.42, 0.42, 0.72, 800, [P.BLUE[1], P.BLUE[2], P.BLUE[2], P.BLUE[3], P.BLUE[3]], true)
		var leaf := Transform3D(Basis(Vector3.UP, -0.9) * Basis(Vector3.BACK, 0.07), Vector3(-0.2, 0.0, z1 + 0.1))  # hangs by one hinge
		P.panel(b, leaf, 0.0, 0.4, 0.0, 0.68, 0.0, P.BLUE[3], S.BOARDS)
		P.panel(b, Transform3D(leaf.basis * Basis(Vector3.UP, PI), leaf.origin), -0.4, 0.0, 0.0, 0.68, 0.0, P.BLUE[1], S.BOARDS)
		# the left half of the roof still holds
		var ridge := 1.78
		var zm := (z0 + z1) * 0.5
		for s in [-1.0, 1.0]:
			P.face(b, [Vector3(x0 - 0.08, h, z0 - 0.08), Vector3(x0 - 0.08, h, z1 + 0.08), Vector3(x0 - 0.08, ridge - 0.08, zm)], P.FIELD[2], Vector3(-1, 0, 0), S.ROCK)
			var ze := z1 + 0.28 if s > 0 else z0 - 0.28
			var rm := K.mass(h - 0.5, ridge + 0.1)
			for k in 5:  # courses of straw, frayed below, the torn edge at the right not straight
				var xr := 0.12 + 0.4 * K.rnd(k, 5 + int(s)) - 0.05 * k
				var parts := 13
				for i in parts:
					var id := 810 + k * 17 + i + int(s) * 90
					var t0 := (k - 0.1 - 0.62 * K.rnd(id, 2)) / 5.0
					var t1 := (k + 1.2) / 5.0
					var lift := 0.05 + 0.03 * K.rnd(id, 4)
					var sink := -0.07 * sin(PI * float(i) / parts)  # it sags between the walls
					var e0 := Vector3(0, lerpf(h - 0.12, ridge, t0) + lift + sink, lerpf(ze, zm, t0))
					var e1 := Vector3(0, lerpf(h - 0.12, ridge, minf(t1, 1.0)) + sink, lerpf(ze, zm, minf(t1, 1.0)))
					var xa := lerpf(x0 - 0.22, xr, float(i) / parts)
					var xb := lerpf(x0 - 0.22, xr, float(i + 1) / parts) + 0.02
					P.face(b, [e0 + Vector3(xa, 0, 0), e0 + Vector3(xb, 0, 0), e1 + Vector3(xb, 0, 0), e1 + Vector3(xa, 0, 0)], K.shade(OLD, rm, e0.y + 0.1, 0.4, id, 0.6), Vector3((K.rnd(id, 5) - 0.5) * 0.5, 0.8, s), S.THATCH)
					P.face(b, [e0 + Vector3(xa, 0, 0), e0 + Vector3(xb, 0, 0), e0 + Vector3(xb, -0.06, -0.02 * s), e0 + Vector3(xa, -0.06, -0.02 * s)], OLD[0], Vector3(0, 0, s), S.THATCH)
			for i in 4:  # moss on it
				var up := 0.12 + 0.7 * K.rnd(i, 71 + int(s))
				K.lump(b, Vector3(lerpf(x0, 0.1, K.rnd(i, 73 + int(s))), lerpf(h - 0.12, ridge, up), lerpf(ze, zm, up)), Vector3(0.2, 0.11, 0.15), MOSS, 845 + i, null, 6, 2)
			P.face(b, [Vector3(x0 - 0.2, h - 0.3, ze), Vector3(0.2, h - 0.3, ze), Vector3(0.2, ridge - 0.2, zm), Vector3(x0 - 0.2, ridge - 0.2, zm)], K.WOOD[0], Vector3(0, -1, 0))
			for x: float in [0.42, 0.78, 1.12]:  # bare rafters, one broken
				var up := 0.55 if x > 1.0 and s > 0 else 1.0
				K.beam(b, Vector3(x, h - 0.16, ze), Vector3(x + 0.03, lerpf(h - 0.16, ridge - 0.02, up), lerpf(ze, zm, up)), 0.085, DRIFT, 840 + int(x * 9), K.mass(0.3, 1.9))
		K.beam(b, Vector3(x0 - 0.34, ridge, zm), Vector3(1.42, ridge - 0.07, zm), 0.13, DRIFT, 850, K.mass(0.6, 1.9))
		for i in 5:  # a crest of straw with weights on it
			K.lump(b, Vector3(x0 + 0.02 + i * 0.32, ridge - 0.04, zm), Vector3(0.2, 0.14, 0.15), OLD, 851 + i, null, 6, 2)
		# the fallen gable: stones and straw inside and out
		for i in 9:
			var a := i * 2.4
			var r := 0.12 + 0.085 * i
			K.rock(b, Vector3(1.32 + cos(a) * r * 0.7, 0.0, 0.42 + sin(a) * r), Vector3(0.2, 0.16 + 0.1 * K.rnd(i, 2), 0.17), 860 + i, WORN if i % 3 else P.FIELD)
		K.lump(b, Vector3(0.72, 0.02, -0.05), Vector3(0.5, 0.3, 0.45), OLD, 870, null, 8, 2)
		K.beam(b, Vector3(0.5, 0.2, 0.55), Vector3(1.75, 0.08, 0.95), 0.09, DRIFT, 871)
		# his bench by the door, a jar, a broken one
		K.block(b, at(Vector3(-1.12, 0.24, z1 + 0.3)), Vector3(0.62, 0.07, 0.24), DRIFT, 875, K.mass(-0.2, 0.4))
		for x: float in [-1.35, -0.89]:
			K.rock(b, Vector3(x, 0, z1 + 0.3), Vector3(0.1, 0.25, 0.11), 876)
		P.pithos(b, Vector3(0.55, 0, z1 + 0.42), 0.78, 0.1, false, 880)
		P.amphora(b, Vector3(1.05, 0.1, z1 + 0.62), Vector3(0.85, 0.12, 0.4).normalized(), 885))


## A wall of rough stones without mortar from p to q; `tall`: how high each stretch of it stands.
static func _rough(b: Models.Builder, p: Vector3, q: Vector3, tall: Array, thick: float, m: K.Mass, salt: int) -> void:
	var w := p.distance_to(q)
	var d := (q - p) / w
	var step := w / tall.size()
	for i in tall.size():
		var rows := maxi(1, roundi(tall[i] / 0.24))
		for k in rows:
			var id := salt + i * 5 + k * 23
			var y: float = tall[i] * k / rows
			var l := step + 0.02 + (0.08 if k < rows - 1 else 0.0) * K.rnd(id, 2)
			var c := p + d * (step * (i + 0.5) + (0.12 * step if k % 2 else -0.06 * step)) + d.cross(Vector3.UP) * 0.03 * (K.rnd(id, 1) - 0.5)
			var ramp := MOSS if K.rnd(id, 3) < (0.16 if k == 0 else 0.05) else P.FIELD if K.rnd(id, 4) < 0.45 else WORN
			K.block(b, Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), Vector3(c.x, y - (0.25 if k == 0 else 0.0), c.z)), Vector3(l, tall[i] / rows + (0.25 if k == 0 else 0.0) - 0.012, thick + 0.05 * K.rnd(id, 6)), ramp, id, m, 0.34)


## Nets hung over poles to dry long ago, one torn and trailing; floats and a heap of net below, a basket.
static func _nets(b: Models.Builder) -> void:
	var z := -0.62
	for e: Array in [[3.35, 1.28, 0.05], [4.55, 1.2, -0.04], [5.7, 1.34, 0.09]]:
		K.beam(b, Vector3(e[0], -0.1, z), Vector3(e[0] + e[2], e[1], z), 0.1, DRIFT, 900 + int(e[0]))
	K.beam(b, Vector3(3.25, 1.12, z), Vector3(4.6, 1.08, z), 0.075, DRIFT, 905)
	K.beam(b, Vector3(4.5, 1.08, z + 0.02), Vector3(5.86, 1.17, z + 0.02), 0.075, DRIFT, 906)
	P.net(b, 3.42, 4.5, 1.06, z, 0.72, 910)
	P.net(b, 4.68, 5.2, 1.06, z, 0.42, 920)
	K.lump(b, Vector3(5.55, 0, z + 0.32), Vector3(0.42, 0.2, 0.3), P.NET, 930, null, 8, 2)
	for i in 3:
		K.lump(b, Vector3(5.28 + i * 0.24, 0.1 + 0.05 * (i % 2), z + 0.52), Vector3(0.08, 0.1, 0.08), [K.RED[2], K.RED[4]], 931 + i, null, 5, 2)
	P.basket(b, Vector3(3.0, 0, -0.35), 0.2, P.NET, 940)
	# the cistern, a slab half over it
	var c := Vector3(6.35, 0, -2.0)
	K.cyl(b, c - Vector3(0, 0.2, 0), c + Vector3(0, 0.36, 0), 0.44, 0.42, WORN, 950, K.mass(-0.4, 0.6), 10, null, WORN[4], 0.35)
	K.face_round(b, c + Vector3(0, 0.375, 0), Vector3.UP, 0.29, Color("2f5c66"), 2, 9)
	K.block(b, Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.05), c + Vector3(-0.24, 0.38, -0.05)), Vector3(0.42, 0.07, 0.7), DRIFT, 951)


# --- what lives here now -----------------------------------------------------------------

static func _green(b: Models.Builder) -> void:
	Trees.into(b, "pine", 1, Vector3(-6.15, 0, -5.45), 2.5)
	for q: Array in [[-4.75, -5.75, 0.9], [-0.05, -0.85, 0.6], [-5.0, -1.35, 0.8], [2.75, -5.6, 1.0], [6.55, -4.9, 1.1], [6.45, -3.3, 0.75], [-6.75, 0.45, 0.8], [0.35, -5.7, 0.9], [5.9, 0.55, 0.7]]:
		K.bush(b, Vector3(q[0], -0.02, q[1]), q[2], "olive" if K.rnd(int(q[0] * 10), 3) < 0.4 else "oak")
	# what has taken root in the ledges
	for q: Array in [[-0.95, LEDGE1 + 0.1, -4.55, 0.65], [-3.2, LEDGE1 + 0.1, -4.45, 0.75], [-1.55, LEDGE2 + 0.09, -3.95, 0.5], [-4.25, 0.3, -1.25, 0.5], [-3.95, 2.35, -4.75, 0.7]]:
		K.bush(b, Vector3(q[0], q[1] - 0.03, q[2]), q[3], "oak")
	for q: Array in [[-0.92, LEDGE1, -2.3, 0.5], [-0.92, LEDGE1, -3.4, 0.34], [-2.0, LEDGE1, -1.62, 0.3]]:  # hanging down the walls
		for i in 3:
			K.lump(b, Vector3(q[0] + 0.05, q[1] - q[3] * (i + 0.7), q[2] + 0.1 * (i % 2)), Vector3(0.1, q[3] * 0.75, 0.2 - 0.04 * i), MOSS, 980 + i, null, 6, 2)


## Gulls: on the parapet, the boom, the hut, the poles, one on her nest on the broken corner.
static func _birds(b: Models.Builder) -> void:
	for q: Array in [[MID.x - 0.62, TOP + 0.42, MID.z + 0.8, -0.5], [MID.x + 2.5, TOP + 1.0, MID.z + 0.13, 0.3], [MID.x + 1.62, LEDGE1 + 0.52, MID.z + 0.8, 1.2], [HUT.x - 0.95, 1.9, HUT.z - 0.2, -0.9],
			[HUT.x + 1.3, 1.82, HUT.z + 0.1, 0.8], [4.55, 1.22, -0.62, 0.5], [-5.15, 0.46, -0.6, 0.4], [0.35, 0.03, 0.55, -1.0], [-0.35, 0.03, 0.95, 0.9], [-5.95, 0.32, 0.92, -0.4]]:
		gull(b, Vector3(q[0], q[1], q[2]), q[3], 1000 + int(q[0] * 11))
	var nest := MID + Vector3(-1.2, 1.95 + 0.42, -1.15)
	K.lump(b, nest, Vector3(0.24, 0.12, 0.24), OLD, 1050, null, 8, 1)
	gull(b, nest + Vector3(0, 0.02, 0), -1.2, 1051, false)


static func gull(b: Models.Builder, p: Vector3, yaw: float, salt: int, legs := true) -> void:
	P.turned(b, p, yaw, func() -> void:
		var y := 0.1 if legs else 0.03
		var m := K.mass(y - 0.1, y + 0.3)
		if legs:
			for e in [-1.0, 1.0]:
				K.beam(b, Vector3(e * 0.035, 0, 0), Vector3(e * 0.035, y + 0.03, 0), 0.03, [Color("c88a3c")], salt)
		K.cyl(b, Vector3(0, y + 0.07, -0.13), Vector3(0, y + 0.12, 0.13), 0.06, 0.085, GULL, salt + 1, m, 6, GULL[1], GULL[3], 0.05)
		K.lump(b, Vector3(0, y + 0.15, 0.13), Vector3(0.065, 0.13, 0.07), GULL, salt + 2, m, 6, 2)
		K.beam(b, Vector3(0, y + 0.21, 0.18), Vector3(0, y + 0.19, 0.28), 0.035, [Color("d8952f")], salt + 3)
		for e in [-1.0, 1.0]:
			P.face(b, [Vector3(e * 0.085, y + 0.06, 0.1), Vector3(e * 0.03, y + 0.2, 0.06), Vector3(0.0, y + 0.15, -0.22), Vector3(e * 0.05, y + 0.07, -0.24)], WING[3], Vector3(e, 0.6, 0))
		P.face(b, [Vector3(-0.045, y + 0.09, -0.12), Vector3(0.045, y + 0.09, -0.12), Vector3(0.03, y + 0.1, -0.3), Vector3(-0.03, y + 0.1, -0.3)], Color("3c4048"), Vector3.UP))
