extends RefCounted
## The tier 3 houses: they join into villas of up to four, 2x2 (World.join_villas; user, 2026-12-22: "the houses should
## connect and become a large connected villa with a courtyard and a more luxurious style"). After
## references/tier-3-courtyard.jpg (long tiled wings with columns, painted walls, small temple gables, the pool),
## tier-3-villa.jpg (the corner tower, purple bougainvillea, orange trees) and tier-3.jpg (fountain, hedged beds).
##
## A villa is drawn whole, round the middle of its houses, by the edges of its plan: the back range of two floors where
## no house stands behind, single-floor wings along the outer sides, a low wall with the gate in front; inside, the
## court: slabs, a pool or a fountain in its middle, beds between hedges. Its front is always the front of the picture.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const Trees := preload("res://scripts/trees.gd")
const T := preload("res://scripts/grown_things.gd")

const S := 3.2       # a house's plot
const RANGE := 1.12  # how deep the back range is
const WING := 0.95   # how wide the wings are
const PINK := Color(0.86, 0.36, 0.86)  # turns almond blossom into bougainvillea


## A house alone, for lists and previews.
static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	b.spot = villa(b, 1)[0]


## Draws the villa of this shape (bits: 1 back left, 2 back right, 4 front left, 8 front right). Returns where the
## people of each of the four places are.
static func villa(b: Models.Builder, shape: int) -> Array:
	var w := 2 if shape & 10 else 1
	var d := 2 if shape & 12 else 1
	var has := func(c: int, r: int) -> bool: return c >= 0 and c < w and r >= 0 and r < d and shape & (1 << (c + r * 2)) != 0
	var ox := -w * S * 0.5
	var oz := -d * S * 0.5
	# the back ranges: one over each run of houses with none behind them
	var ranges := []
	for r in d:
		var from := -1
		for c in w + 1:
			var open: bool = has.call(c, r) and not has.call(c, r - 1)
			if open and from < 0:
				from = c
			if not open and from >= 0:
				ranges.append([ox + from * S, ox + c * S, oz + r * S])
				from = -1
	ranges.sort_custom(func(a: Array, c: Array) -> bool: return a[1] - a[0] > c[1] - c[0] or (a[1] - a[0] == c[1] - c[0] and a[2] < c[2]))
	for i in ranges.size():
		_range(b, ranges[i][0], ranges[i][1], ranges[i][2], i == 0, 100 * i)
	# the wings along the outer sides, or low walls for a small villa
	for side: int in [-1, 1]:
		for c in w:
			var from := -1
			for r in d + 1:
				var open: bool = has.call(c, r) and not has.call(c + side, r)
				if open and from < 0:
					from = r
				if not open and from >= 0:
					var x := ox + (c + (1 if side > 0 else 0)) * S
					var z0 := oz + from * S + (RANGE if not has.call(c, from - 1) else 0.0)
					var z1 := oz + r * S
					if w * d == 1 or has.call(c, from - 1):  # in an elbow a wing would hide the court behind it
						_side_wall(b, x, side, z0, z1)
					else:
						_wing(b, x, side, z0, z1 - 0.1, has.call(c, r), 300 + side * 40 + from * 20 + c)
					from = -1
	# the front: a low wall and a hedge, one gate
	var fronts := []
	for r in d:
		var from := -1
		for c in w + 1:
			var open: bool = has.call(c, r) and not has.call(c, r + 1)
			if open and from < 0:
				from = c
			if not open and from >= 0:
				# (a wing stands at its end unless the villa is small or this is the inside of an elbow)
				var left: bool = w * d > 1 and not has.call(from - 1, r) and not (from == 1 and r == 1 and has.call(0, 0) and not has.call(0, 1))
				var right: bool = w * d > 1 and not has.call(c, r) and not (c == 1 and r == 1 and has.call(1, 0) and not has.call(1, 1) and w == 2)
				var x0 := ox + from * S + (WING if left else (-0.24 if has.call(from - 1, r) else 0.12))
				var x1 := ox + c * S - (WING if right else (-0.24 if has.call(c, r) else 0.12))
				fronts.append([x0, x1, oz + (r + 1) * S])
				from = -1
	for i in fronts.size():
		_front(b, fronts[i][0], fronts[i][1], fronts[i][2] - 0.2, i == fronts.size() - 1, 500 + i * 20)
	# the court's floor
	for r in d:
		for c in w:
			if has.call(c, r):
				var x0: float = ox + c * S + (0.0 if has.call(c - 1, r) else 0.12)
				var x1: float = ox + (c + 1) * S - (0.0 if has.call(c + 1, r) else 0.12)
				var z0: float = oz + r * S + (0.0 if has.call(c, r - 1) else 0.9)
				var z1: float = oz + (r + 1) * S - (0.0 if has.call(c, r + 1) else 0.1)
				P.slabs(b, x0, x1, z0, z1, 0.02, false, 600 + r * 7 + c * 3)
	return _court(b, shape, has, w, d, ox, oz)


# --- the house round it ------------------------------------------------------------------

## A painted wall: a field of colour in a pale frame, two or three figures in another.
static func _fresco(b: Models.Builder, f: Transform3D, x: float, y: float, w: float, h: float, salt: int) -> void:
	var dyes := [P.BLUE, P.BRICK, P.OCHRE]
	var field: Array = dyes[salt % 3]
	var ink: Array = dyes[(salt + 2) % 3]
	P.panel(b, f, x - w * 0.5 - 0.04, x + w * 0.5 + 0.04, y - 0.04, y + h + 0.04, 0.012, P.WHITE[4], PixelArt.Surf.PLASTER)
	P.panel(b, f, x - w * 0.5, x + w * 0.5, y, y + h, 0.02, field[2], PixelArt.Surf.PLASTER)
	P.panel(b, f, x - w * 0.5, x + w * 0.5, y, y + h * 0.2, 0.026, field[1], PixelArt.Surf.PLASTER)
	var n := maxi(1, roundi(w / 0.2))
	for i in n:
		var c := x + (i - (n - 1) * 0.5) * w / n
		var tall := h * (0.62 + K.rnd(i, salt) * 0.15)
		P.panel(b, f, c - 0.045, c + 0.045, y + h * 0.1, y + tall, 0.032, ink[3] if i % 2 == 0 else P.WHITE[4], PixelArt.Surf.PLAIN)
		P.panel(b, f, c - 0.028, c + 0.028, y + tall, y + tall + 0.07, 0.032, P.OCHRE[4], PixelArt.Surf.PLAIN)


## The back range: two floors under one long roof, a colonnade before it with painted walls behind; the grandest one
## has a hall with a temple front in its middle and a tower at its left end.
static func _range(b: Models.Builder, xa: float, xb: float, zn: float, main: bool, salt: int) -> void:
	var x0 := xa + 0.1
	var x1 := xb - 0.1
	var z0 := zn + 0.1
	var z1 := zn + RANGE
	var hi := 2.0
	var m := K.mass(-0.4, 2.3)
	var s: Array = P.fine_room(b, x0, x1, z0, z1, hi, m, 10 + salt, P.BRICK)
	P.gable(b, x0, x1, z0, z1, hi, 0.46, "x", 30 + salt, P.WHITE, K.TILE, 0.14, 4)
	for f: Array in s:
		P.panel(b, f[0], 0.0, f[1], hi - 0.16, hi - 0.06, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	var w := x1 - x0
	var n := maxi(3, roundi(w / 0.62))
	var hall := 0.72 if w > 4.0 else 0.56  # half the hall's width
	var tower := 1.0 if main else 0.0
	for i in n:
		var x := w * (i + 0.5) / n
		if not (main and absf(x - w * 0.5) < hall + 0.1) and x > tower * 1.05:
			P.window(b, s[0][0], x, 1.42, 0.24, 0.36, false, i)
			if i % 2 == 0:
				P.sill(b, s[0][0], x, 1.42, 0.24, 180 + salt + i * 4)
		if x > tower * 1.05:
			P.window(b, s[1][0], w - x, 1.42, 0.24, 0.36, true, i)
		P.window(b, s[1][0], w - x, 0.5, 0.22, 0.3, false, i)
	for k: int in [2, 3]:
		if not (main and k == 2):
			P.window(b, s[k][0], 0.5, 1.42, 0.22, 0.36, true, k)
		P.window(b, s[k][0], 0.5, 0.5, 0.22, 0.3, true, k)
	# the colonnade
	var zc := z1 + 0.42
	P.chimney(b, Vector3(x1 - 0.42, hi + 0.16, z0 + 0.3), 0.42, 170 + salt)
	for e: float in [x0 + 0.0, x1 - 0.0]:  # gilded leaves at the ends of the ridge
		K.cyl(b, Vector3(e, hi + 0.46, (z0 + z1) * 0.5), Vector3(e, hi + 0.68, (z0 + z1) * 0.5), 0.05, 0.1, K.GRAIN, 176, null, 6, null, K.GRAIN[4])
	P.lean(b, x0 - 0.04, x1 + 0.04, z1, zc + 0.12, 1.28, 1.06, 60 + salt)
	K.beam(b, Vector3(x0, 0.98, zc), Vector3(x1, 0.98, zc), 0.11, P.WHITE, 65, K.mass(0.0, 1.0))
	var bays := roundi(w / 0.56)
	for i in bays + 1:
		var x := lerpf(x0 + 0.1, x1 - 0.1, float(i) / bays)
		if main and absf(x - (x0 + x1) * 0.5) < hall:
			continue
		P.column(b, Vector3(x, 0.02, zc), 0.92, 70 + salt + i)
	for i in bays:
		var x := lerpf(0.1, w - 0.1, (i + 0.5) / bays)
		if main and absf(x - w * 0.5) < hall + 0.1:
			continue
		if i % 3 == 1:
			P.panel(b, s[0][0], x - 0.15, x + 0.15, 0.0, 0.76, 0.03, K.HOLE)
		else:
			_fresco(b, s[0][0], x, 0.26, 0.38, 0.56, salt + i)
	if not main:
		return
	_hall(b, (x0 + x1) * 0.5, z1, zc, hall, salt)
	_tower(b, x0 - 0.02, z0 - 0.02, salt)


## The hall in the middle: four tall columns, a painted gable, its roof running back into the range's.
static func _hall(b: Models.Builder, x: float, z: float, zc: float, half: float, salt: int) -> void:
	var y := 1.42
	var zf := zc + 0.22
	var m := K.mass(-0.6, y + 0.6)
	K.block(b, Transform3D(Basis(), Vector3(x, 0, (z + zf) * 0.5 + 0.06)), Vector3(half * 2 + 0.2, 0.1, zf - z + 0.3), P.WHITE, 80, K.mass(-0.3, 0.2), 0.05)
	for i in 4:
		P.column(b, Vector3(lerpf(x - half + 0.08, x + half - 0.08, i / 3.0), 0.1, zf), y - 0.1, 81 + i)
	P.panel(b, Transform3D(Basis(), Vector3(x, 0, z)), -0.2, 0.2, 0.1, 1.16, 0.05, K.HOLE)
	for s in [-1.0, 1.0]:
		_fresco(b, Transform3D(Basis(), Vector3(x, 0, z + 0.02)), s * (half * 0.66), 0.4, 0.26, 0.66, 1 + int(s > 0))
	for f: Array in P.sides(x - half - 0.04, x + half + 0.04, z - 0.3, zf + 0.1):
		P.panel(b, f[0], 0.0, f[1], y, y + 0.1, 0.0, P.WHITE[4], PixelArt.Surf.PLASTER)
		P.panel(b, f[0], 0.0, f[1], y + 0.1, y + 0.26, 0.0, P.BLUE[2], PixelArt.Surf.PLASTER)
		P.panel(b, f[0], 0.0, f[1], y + 0.26, y + 0.33, 0.04, P.WHITE[4], PixelArt.Surf.PLASTER)
	P.gable(b, x - half - 0.04, x + half + 0.04, z - 0.5, zf + 0.1, y + 0.33, half * 0.62, "z", 90 + salt, P.BRICK.slice(1), K.TILE, 0.1, 3)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(x + s * (half + 0.12), y + 0.3, zf + 0.2), Vector3(x, y + 0.36 + half * 0.62, zf + 0.2), 0.08, P.WHITE.slice(2), 95, K.mass(0, y + 0.6))
	for q: Array in [[0.0, 0.3], [-0.2, 0.17], [0.2, 0.17]]:
		K.block(b, Transform3D(Basis(), Vector3(x + q[0], y + 0.34, zf + 0.12)), Vector3(0.1, q[1], 0.04), P.WHITE.slice(2), 97, K.mass(0, y + 0.5))
	# garlands from column to column, a gilded shield in the gable, fires at both sides, a mosaic before the steps
	for i in 3:
		var a := lerpf(x - half + 0.08, x + half - 0.08, i / 3.0)
		var c := lerpf(x - half + 0.08, x + half - 0.08, (i + 1) / 3.0)
		T.garland(b, Vector3(a + 0.05, y - 0.12, zf + 0.06), Vector3(c - 0.05, y - 0.12, zf + 0.06), 0.1, 820 + i * 10, 3)
	for s in [-1.0, 1.0]:
		T.brazier(b, Vector3(x + s * (half + 0.24), 0.02, zf + 0.12), 0.42, 860 + int(s) * 8)
	for q: Array in [[0.3, 0.2, P.BLUE[2], 0.026], [0.25, 0.15, P.WHITE[4], 0.031], [0.2, 0.1, P.BRICK[2], 0.036]]:
		P.face(b, [Vector3(x - q[0], q[3], zf + 0.4 - q[1]), Vector3(x + q[0], q[3], zf + 0.4 - q[1]), Vector3(x + q[0], q[3], zf + 0.4 + q[1]), Vector3(x - q[0], q[3], zf + 0.4 + q[1])], q[2], Vector3.UP, PixelArt.Surf.PLASTER)
	K.cyl(b, Vector3(x, y + 0.38 + half * 0.62, zf + 0.2), Vector3(x, y + 0.56 + half * 0.62, zf + 0.2), 0.05, 0.1, K.GRAIN, 98, null, 6, null, K.GRAIN[4])


## The tower at the corner: a storey above the range, open to the air under its own roof; bougainvillea up its front.
static func _tower(b: Models.Builder, x: float, z: float, salt: int) -> void:
	var w := 1.0
	var d := 1.06
	var top := 2.62
	var m := K.mass(-0.4, 3.2)
	var s: Array = P.room(b, x, x + w, z, z + d, 0.0, top, m, 110 + salt, P.WHITE, 0.0)
	for f: Array in s:
		P.panel(b, f[0], 0.0, f[1], 0.1, 0.36, 0.014, P.BRICK[2], PixelArt.Surf.PLASTER)
		P.panel(b, f[0], -0.04, f[1] + 0.04, top - 0.03, top + 0.07, 0.04, P.WHITE[4], PixelArt.Surf.PLASTER)
		P.panel(b, f[0], -0.03, f[1] + 0.03, top - 0.13, top - 0.03, 0.03, P.BRICK[2], PixelArt.Surf.PLASTER)
	P.window(b, s[0][0], w * 0.5, 1.62, 0.26, 0.42, false, 1)
	P.sill(b, s[0][0], w * 0.5, 1.62, 0.26, 864)
	for k in 2:  # shields of the family beside it
		T.shield(b, s[0][0] * Vector3(w * (0.16 + 0.68 * k), 1.84, 0.02), Vector3(0, 0, 1), 0.11, P.BLUE if k else K.RED, T.BRONZE[4], 868 + k * 3)
	P.window(b, s[2][0], d * 0.5, 1.62, 0.26, 0.42, true, 1)
	P.window(b, s[1][0], w * 0.5, 1.62, 0.26, 0.42, true, 1)
	# the open storey: arches between corner posts, dark inside
	for f: Array in P.sides(x + 0.04, x + w - 0.04, z + 0.04, z + d - 0.04):
		P.panel(b, f[0], 0.0, f[1], top + 0.07, top + 0.62, -0.3, K.HOLE)
		for k in 2:
			P.arch(b, f[0], f[1] * (0.25 + 0.5 * k), f[1] * 0.25 - 0.06, f[1] * 0.25, top + 0.36, top + 0.66, m, 120 + k)
		for k in 3:
			var at := clampf(f[1] * 0.5 * k, 0.05, f[1] - 0.05)
			P.panel(b, f[0], at - 0.06, at + 0.06, top + 0.07, top + 0.38, 0.0, P.WHITE[4], PixelArt.Surf.PLASTER)
	var c := Vector3(x + w * 0.5, 0, z + d * 0.5)
	var e := top + 0.64
	var o := w * 0.5 + 0.11
	var q := [c + Vector3(-o, e, o), c + Vector3(o, e, o), c + Vector3(o, e, -o), c + Vector3(-o, e, -o)]
	var peak := c + Vector3(0, e + 0.46, 0)
	for i in 4:
		P.slope(b, q[i], q[(i + 1) % 4], peak, peak, 3, K.mass(e - 0.4, e + 0.6), 130 + i * 9)
		K.beam(b, q[i], peak, 0.07, K.TILE, 170, K.mass(e - 0.4, e + 0.6))
	K.cyl(b, peak - Vector3(0, 0.03, 0), peak + Vector3(0, 0.2, 0), 0.05, 0.09, K.GRAIN, 175, null, 6, null, K.GRAIN[4])


## A wing of one floor along the outer side x (side -1 left, 1 right), its end to the front a small temple gable with
## two columns and a painted wall; `goes_on`: a house of the villa stands before it, so its end faces the court.
static func _wing(b: Models.Builder, x: float, side: int, z0: float, z1: float, goes_on: bool, salt: int) -> void:
	var x0 := x + 0.1 if side < 0 else x - WING
	var x1 := x + WING if side < 0 else x - 0.1
	var h := 1.12
	var ze := z1 - (0.0 if goes_on else 0.1)
	var porch := ze - 0.36
	var m := K.mass(-0.4, 1.4)
	var s: Array = P.fine_room(b, x0, x1, z0, porch, h, m, salt, P.BRICK)
	var wide := x1 - x0
	_fresco(b, s[0][0], wide * 0.5, 0.3, 0.5, 0.62, salt)
	for k in roundi((porch - z0) / 0.7):
		var at := 0.4 + k * 0.7
		if at < porch - z0 - 0.2:
			P.window(b, s[2][0], at, 0.52, 0.2, 0.3, true, k)
			P.window(b, s[3][0], at, 0.52, 0.2, 0.3, true, k)
	for cx: float in [x0 + 0.1, x1 - 0.1]:
		P.column(b, Vector3(cx, 0.02, ze - 0.06), h - 0.12, salt + 20)
	for f: Array in P.sides(x0, x1, porch - 0.05, ze + 0.02):
		P.panel(b, f[0], 0.0, f[1], h - 0.12, h, 0.0, P.WHITE[4], PixelArt.Surf.PLASTER)
	P.gable(b, x0, x1, z0, ze + 0.02, h, 0.34, "z", salt + 30, P.BLUE.slice(1, 4), K.TILE, 0.1, 3)
	for e in [-1.0, 1.0]:
		var xm := (x0 + x1) * 0.5
		K.beam(b, Vector3(xm + e * (wide * 0.5 + 0.08), h - 0.02, ze + 0.13), Vector3(xm, h + 0.38, ze + 0.13), 0.07, P.WHITE.slice(2), salt + 40, K.mass(0, h + 0.3))


## A villa of a single house has only low walls at its sides, a clipped hedge along them.
static func _side_wall(b: Models.Builder, x: float, side: int, z0: float, z1: float) -> void:
	var at := x - side * 0.17
	var l := z1 - z0 - 0.1
	K.block(b, Transform3D(Basis(), Vector3(at, -0.2, z0 + l * 0.5)), Vector3(0.14, 0.56, l), P.WHITE, 200, K.mass(-0.6, 0.5), 0.05)
	K.block(b, Transform3D(Basis(), Vector3(at, 0.36, z0 + l * 0.5)), Vector3(0.2, 0.06, l), P.WHITE, 201, K.mass(-0.6, 0.5), 0.05)
	_hedge(b, Vector3(at - side * 0.17, 0, z0 + 0.45), Vector3(at - side * 0.17, 0, z1 - 0.3), 205)


static func _hedge(b: Models.Builder, from: Vector3, to: Vector3, salt: int, h := 0.2) -> void:
	var d := to - from
	var n := maxi(1, roundi(d.length() / 0.4))
	for i in n:
		K.block(b, Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), from.lerp(to, (i + 0.5) / n)), Vector3(d.length() / n + 0.01, h * (0.94 + 0.12 * K.rnd(i, salt)), 0.15), P.GREEN, salt + i * 3, K.mass(-0.1, h * 1.3), 0.35)


## The low wall to the street; with the gate: two tall pillars with bowls, cypresses beside them.
static func _front(b: Models.Builder, x0: float, x1: float, z: float, gate: bool, salt: int) -> void:
	var xm := (x0 + x1) * 0.5
	var gap := 0.4 if gate else 0.0
	for s: Array in [[x0, xm - gap], [xm + gap, x1]]:
		var l: float = s[1] - s[0]
		K.block(b, Transform3D(Basis(), Vector3((s[0] + s[1]) * 0.5, -0.2, z)), Vector3(l, 0.5, 0.14), P.WHITE, salt, K.mass(-0.6, 0.45), 0.05)
		K.block(b, Transform3D(Basis(), Vector3((s[0] + s[1]) * 0.5, 0.3, z)), Vector3(l, 0.06, 0.2), P.WHITE, salt + 1, K.mass(-0.6, 0.45), 0.05)
	if not gate:
		return
	for s in [-1.0, 1.0]:
		var p := Vector3(xm + s * gap, 0, z)
		K.block(b, Transform3D(Basis(), p - Vector3(0, 0.2, 0)), Vector3(0.2, 0.92, 0.2), P.WHITE, salt + 5, K.mass(-0.5, 0.8), 0.05)
		K.block(b, Transform3D(Basis(), p + Vector3(0, 0.72, 0)), Vector3(0.28, 0.07, 0.28), P.WHITE, salt + 6, K.mass(-0.5, 0.8), 0.05)
		P.potted(b, p + Vector3(0, 0.79, 0), 0.62, true, salt + 7)


# --- the court ---------------------------------------------------------------------------

static func _court(b: Models.Builder, shape: int, has: Callable, w: int, d: int, ox: float, oz: float) -> Array:
	var spots := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for i in 4:
		spots[i] = Vector3(ox + (i % 2 + 0.5) * S, 0.02, oz + (i / 2 + 0.5) * S)
	match shape:
		1:  # one house: a round fountain, an orange tree and flowers
			_fountain(b, Vector3(0.0, 0.02, 0.62), 0.36, 700)
			for s in [-1.0, 1.0]:
				P.potted(b, Vector3(s * 0.98, 0.02, 0.32), 1.0, true, 705 + int(s) * 3)
			_orange(b, Vector3(1.0, 0.02, 0.98), 0.85)
			_climber(b, Vector3(-1.0, 0, -0.02), 1.3)
			spots[0] = Vector3(-0.62, 0.02, 1.12)
		3:  # two side by side: the pool between them
			P.basin(b, Vector3(0, 0.02, 0.76), Vector2(1.35, 0.42), 0.13, 710)
			K.drum(b, Vector3(0, 0.05, 0.76), 0.08, 0.06, 0.4, P.WHITE, 712, null, 7, K.mass(-0.2, 0.6))
			K.cyl(b, Vector3(0, 0.42, 0.76), Vector3(0, 0.53, 0.76), 0.09, 0.21, P.WHITE, 713, K.mass(-0.3, 0.6), 9, null, P.WATER[4])
			for s in [-1.0, 1.0]:
				_bed(b, Vector3(s * 1.62, 0.02, 0.62), Vector2(0.72, 0.66), true, 715 + int(s) * 5)
			_climber(b, Vector3(ox + 0.66, 0, oz + 1.3), 1.5)
			spots[0] = Vector3(-0.62, 0.02, 1.2)
			spots[1] = Vector3(0.62, 0.02, 1.2)
		5:  # two deep: a long basin like a mirror
			P.basin(b, Vector3(0, 0.02, 0.75), Vector2(0.62, 2.1), 0.12, 720)
			for z: float in [-0.65, 2.2]:
				for s in [-1.0, 1.0]:
					P.potted(b, Vector3(s * 0.46, 0.02, z), 1.0, true, 725 + int(s * 3 + z))
			_climber(b, Vector3(ox + 0.66, 0, oz + 1.3), 1.5)
			spots[0] = Vector3(0.0, 0.02, -0.95)
			spots[2] = Vector3(0.0, 0.02, 2.5)
		15:  # four: the great court
			_pool(b, Vector3(0, 0.02, 0.42), 0.62, 730)
			for s in [-1.0, 1.0]:
				_bed(b, Vector3(s * 1.52, 0.02, -0.66), Vector2(0.86, 0.72), true, 735 + int(s) * 5)
				_bed(b, Vector3(s * 1.52, 0.02, 1.86), Vector2(0.86, 0.9), true, 745 + int(s) * 5)
				Trees.into(b, "cypress", 0, Vector3(s * 0.78, 0, 2.72), 1.35)
			_climber(b, Vector3(ox + 0.66, 0, oz + 1.3), 1.5)
			spots = [Vector3(-0.5, 0.02, -1.02), Vector3(0.5, 0.02, -1.02), Vector3(-0.5, 0.02, 1.76), Vector3(0.5, 0.02, 2.2)]
		_:  # three: a fountain in the elbow, a bed in each arm that has room
			for r in d:
				for c in w:
					if not has.call(c, r):
						continue
					var x0: float = ox + c * S + (0.0 if has.call(c - 1, r) else WING + 0.1)
					var x1: float = ox + (c + 1) * S - (0.0 if has.call(c + 1, r) else WING + 0.1)
					var z0: float = oz + r * S + (0.0 if has.call(c, r - 1) else RANGE + 0.66)
					var z1: float = oz + (r + 1) * S - (0.0 if has.call(c, r + 1) else 0.4)
					var mid := Vector3((x0 + x1) * 0.5, 0.02, (z0 + z1) * 0.5)
					var arms := int(has.call(c - 1, r)) + int(has.call(c + 1, r)) + int(has.call(c, r - 1)) + int(has.call(c, r + 1))
					if arms == 2:
						_fountain(b, mid, 0.5, 750)
						spots[c + r * 2] = mid + Vector3(0, 0, 0.78)
					else:
						_bed(b, mid + Vector3(0, 0, -0.12), Vector2(minf(0.8, x1 - x0 - 0.5), minf(0.7, z1 - z0 - 0.5)), true, 755 + c + r * 5)
						spots[c + r * 2] = mid + Vector3(0, 0, minf(0.62, (z1 - z0) * 0.5 - 0.1))
			_climber(b, Vector3(ox + 0.66, 0, oz + 1.3) if has.call(0, 0) else Vector3(0.66, 0, oz + 1.3), 1.5)
	if shape in [3, 5]:  # room for the dog that watches it
		var at: Vector3 = spots[2 if has.call(0, d - 1) and d > 1 else 0]
		T.dog(b, at + Vector3(-0.8, 0, 0.12), 1.4, T.GOAT, 880)
	return spots


## A pool of four round bays, like a leaf of clover: pale rim, the water light where the sky lies on it.
static func _pool(b: Models.Builder, at: Vector3, r: float, salt: int) -> void:
	var bays := [Vector3(-r * 1.02, 0, 0), Vector3(r * 1.02, 0, 0), Vector3(0, 0, -r * 0.62), Vector3(0, 0, r * 0.62)]
	for q: Vector3 in bays:
		K.drum(b, at + q, r + 0.12, r + 0.1, 0.12, P.WHITE, salt, P.WHITE[4], 12, K.mass(-0.3, 0.2))
	for q: Vector3 in bays:
		K.face_round(b, at + q + Vector3(0, 0.13, 0), Vector3.UP, r, P.WATER[2], salt, 12)
	for q: Array in [[-0.9, -0.25, 0.5, 0.08], [0.2, 0.3, 0.7, 0.07], [-0.3, -0.6, 0.4, 0.06]]:
		var c := at + Vector3(q[0] * r, 0.14, q[1] * r)
		P.face(b, [c, c + Vector3(q[2] * r, 0, 0), c + Vector3(q[2] * r, 0, q[3]), c + Vector3(0, 0, q[3])], P.WATER[4], Vector3.UP, PixelArt.Surf.PLAIN)
	K.drum(b, at + Vector3(0, 0.1, 0), 0.1, 0.07, 0.34, P.WHITE, salt + 3, null, 7, K.mass(-0.3, 0.5))
	K.cyl(b, at + Vector3(0, 0.42, 0), at + Vector3(0, 0.52, 0), 0.1, 0.22, P.WHITE, salt + 4, K.mass(-0.3, 0.6), 9, null, P.WATER[4])


## A round fountain: a basin, a stem, a bowl running over.
static func _fountain(b: Models.Builder, at: Vector3, r: float, salt: int) -> void:
	K.drum(b, at, r + 0.1, r + 0.08, 0.16, P.WHITE, salt, P.WHITE[4], 11, K.mass(-0.3, 0.3))
	K.face_round(b, at + Vector3(0, 0.17, 0), Vector3.UP, r, P.WATER[2], salt, 11)
	K.drum(b, at + Vector3(0, 0.12, 0), 0.09, 0.07, 0.4, P.WHITE, salt + 1, null, 7, K.mass(-0.2, 0.6))
	K.cyl(b, at + Vector3(0, 0.48, 0), at + Vector3(0, 0.6, 0), 0.1, 0.24, P.WHITE, salt + 2, K.mass(-0.3, 0.7), 9, null, P.WATER[4])
	P.face(b, [at + Vector3(-r * 0.7, 0.18, r * 0.35), at + Vector3(-r * 0.1, 0.18, r * 0.35), at + Vector3(-r * 0.1, 0.18, r * 0.52), at + Vector3(-r * 0.7, 0.18, r * 0.52)], P.WATER[4], Vector3.UP, PixelArt.Surf.PLAIN)


## A bed: clipped hedges round flowers, an orange tree in the middle.
static func _bed(b: Models.Builder, at: Vector3, size: Vector2, tree: bool, salt: int) -> void:
	var h := size * 0.5
	P.face(b, [at + Vector3(-h.x, 0.03, -h.y), at + Vector3(h.x, 0.03, -h.y), at + Vector3(h.x, 0.03, h.y), at + Vector3(-h.x, 0.03, h.y)], P.GREEN[1], Vector3.UP, PixelArt.Surf.GRASS)
	for q: Array in [[-1, -1, 1, -1], [-1, 1, 1, 1], [-1, -1, -1, 1], [1, -1, 1, 1]]:
		_hedge(b, at + Vector3(q[0] * h.x, 0, q[1] * h.y), at + Vector3(q[2] * h.x, 0, q[3] * h.y), salt, 0.17)
	for q: Array in [[-0.55, 0.5], [0.5, 0.55], [0.1, 0.62], [-0.6, -0.3], [0.62, -0.2]]:
		K.lump(b, at + Vector3(q[0] * h.x, 0.04, q[1] * h.y), Vector3(0.1, 0.15, 0.09), P.FLOWER, salt + 9 + int(q[0] * 9), null, 5, 2)
	if tree:
		_orange(b, at + Vector3(0, 0, -h.y * 0.2), 1.05)


## An orange tree, its fruit big enough to be seen.
static func _orange(b: Models.Builder, at: Vector3, tall: float) -> void:
	Trees.into(b, "strawberry", 0, at, tall)
	for i in 11:
		var a := -0.35 + K.rnd(i, 801) * (PI + 0.7)  # on the side one sees
		var up := (i % 4) / 3.0
		var r := 0.56 * tall * sqrt(1.0 - up * up * 0.75)
		K.lump(b, at + Vector3(cos(a) * r, tall * (0.52 + up * 0.44), sin(a) * r), Vector3(0.065, 0.08, 0.065), [K.GLOW[2], K.GLOW[2], K.GLOW[3]], 803 + i, null, 5, 1)


## Bougainvillea climbing the front of the tower.
static func _climber(b: Models.Builder, foot: Vector3, tall: float) -> void:
	Trees.into(b, "almond", 0, foot, tall, PINK)
	Trees.into(b, "almond", 0, foot + Vector3(0.12, tall * 0.55, -0.12), tall * 0.62, PINK)
