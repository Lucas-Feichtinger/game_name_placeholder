extends RefCounted
## Ships built from the pieces of scripts/grown_kit.gd, bow to +x, the water at y 0.
## Use it with `const Ships := preload("res://scripts/grown_ships.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const E := preload("res://scripts/grown_east.gd")
const P := preload("res://scripts/grown_parts.gd")
const Surf := PixelArt.Surf

const HALF := 2.1  # half the junk's length
const CELLS := 12
const STRAKES := 6


## The junk: a broad flat-bottomed hull with a square bow and a high stern, a cabin with a green roof on it, and three
## ribbed sails of bamboo matting that open like fans. Jars, baskets of clay and bundles of poles on deck.
static func junk(b: Models.Builder) -> void:
	_hull(b)
	# the cabin on the stern, its roof, a lantern over the rudder
	E.hall(b, -1.86, -1.12, -0.36, 0.36, 1.02, 200, 0.5)
	E.glazed(b, -1.86, -1.12, -0.36, 0.36, 1.02, 0.34, 220, 0.3, 0.16, 0.12)
	K.beam(b, Vector3(-2.02, 0.6, 0.3), Vector3(-2.2, 1.16, 0.3), 0.05, E.LACQUER, 240)
	E.lantern(b, Vector3(-2.22, 1.16, 0.3), 241, 0.8)
	K.beam(b, Vector3(-2.1, 0.75, 0), Vector3(-2.24, -0.3, 0), 0.08, K.WOOD, 243)
	P.panel(b, Transform3D(Basis(), Vector3(-2.52, 0, 0.03)), 0.0, 0.34, -0.3, 0.28, 0.0, K.WOOD[2], Surf.BOARDS)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(-2.18, 0, -0.03)), 0.0, 0.34, -0.3, 0.28, 0.0, K.WOOD[1], Surf.BOARDS)
	# the masts, the tallest in the middle, the first leaning over the bow
	_sail(b, Vector3(1.42, 0.2, 0), Vector3(1.56, 1.95, 0), 1.3, 0.55, 5, 0.5, 300)
	_sail(b, Vector3(0.38, 0.1, 0), Vector3(0.36, 2.9, 0), 1.95, 0.62, 7, 0.42, 340)
	_sail(b, Vector3(-0.86, 0.1, 0), Vector3(-0.92, 2.1, 0), 1.15, 0.85, 4, 0.36, 380)
	# the cargo
	var deck := 0.14
	for k in 3:
		E.jar(b, Vector3(-0.42 + k * 0.27, deck, 0.36), 0.52, E.LIME, E.SILK[0] + E.SILK[0], 420 + k * 6)
	for k in 2:
		K.block(b, Transform3D(Basis(Vector3.UP, 0.2 * k), Vector3(0.78 + 0.02 * k, deck + 0.2 * k, 0.3)), Vector3(0.32, 0.2, 0.3), K.WOOD, 440 + k)
		K.heap(b, Vector3(0.7 + k * 0.36, deck + 0.02, -0.33), 0.16, 0.18, K.CLAY, 446 + k)
	for k in 5:
		E.cane(b, Vector3(-0.6, deck + 0.05 + 0.08 * (k / 3), -0.44 + 0.09 * (k % 3) + 0.045 * (k / 3)), Vector3(0.42, deck + 0.05 + 0.08 * (k / 3), -0.42 + 0.09 * (k % 3) + 0.045 * (k / 3)), 0.042, E.DRY, 450 + k * 4, 3)


## How far the hull reaches at u along it (-1 stern, 1 bow): half its width, its bottom, its rail.
static func _at(u: float) -> Vector3:
	var a := absf(u)
	if u > 0.0:
		return Vector3(0.66 * (1.0 - 0.42 * pow(a, 4.0)), -0.32 + 0.5 * pow(a, 3.0), 0.3 + 0.4 * pow(a, 3.0))
	return Vector3(0.66 * (1.0 - 0.24 * pow(a, 4.0)), -0.32 + 0.34 * pow(a, 3.0), 0.3 + 0.46 * a * a)


static func _skin(u: float, v: float, side: float) -> Vector3:
	var s := _at(u)
	return Vector3(u * HALF, lerpf(s.y, s.z, v), side * s.x * (0.7 + 0.3 * pow(v, 0.6)))


static func _hull(b: Models.Builder) -> void:
	var m := K.mass(-0.5, 0.7)
	for k in CELLS:
		var u0 := -1.0 + 2.0 * k / CELLS
		var u1 := -1.0 + 2.0 * (k + 1) / CELLS
		for side: float in [-1.0, 1.0]:
			var a := u0 if side > 0.0 else u1
			var c := u1 if side > 0.0 else u0
			for s in STRAKES:
				var v0 := s / float(STRAKES)
				var v1 := (s + 1.0) / STRAKES
				var ramp: Array = E.LACQUER if s == STRAKES - 2 else E.JADE if s == STRAKES - 1 else K.WOOD
				var q := [_skin(a, v0, side), _skin(c, v0, side), _skin(c, v1, side), _skin(a, v1, side)]
				K.piece(b, q, K.shade(ramp, m, (q[0] as Vector3).y, 0.0, 10 + k * 7 + s, 0.25), Vector3(0.0, 0.25, side), Surf.BOARDS if ramp == K.WOOD else Surf.PLASTER)
			# the inside of the rail, and the rail itself
			var up0 := _skin(a, 1.0, side)
			var up1 := _skin(c, 1.0, side)
			var in0 := Vector3(up0.x, up0.y - 0.18, up0.z)
			var in1 := Vector3(up1.x, up1.y - 0.18, up1.z)
			K.piece(b, [in1, in0, up0, up1], K.WOOD[1], Vector3(0, 0.3, -side), Surf.BOARDS)
			K.beam(b, up0, up1, 0.07, K.WOOD, 90 + k, K.mass(-0.2, 0.6))
		var d0 := _skin(u0, 1.0, 1.0) - Vector3(0, 0.17, 0)
		var d1 := _skin(u1, 1.0, 1.0) - Vector3(0, 0.17, 0)
		K.piece(b, [d0, d1, d1 * Vector3(1, 1, -1), d0 * Vector3(1, 1, -1)], K.WOOD[3 if k % 3 else 2], Vector3.UP, Surf.BOARDS)
	for e: float in [-1.0, 1.0]:  # the flat bow and stern
		for s in STRAKES:
			var lo := _skin(e, s / float(STRAKES), 1.0)
			var hi := _skin(e, (s + 1.0) / STRAKES, 1.0)
			var f := Vector3(1, 1, -1)
			var q := [lo, lo * f, hi * f, hi] if e > 0.0 else [lo * f, lo, hi, hi * f]
			K.piece(b, q, E.LACQUER[2] if s >= STRAKES - 2 else K.WOOD[1 + s % 2], Vector3(e, 0.3, 0), Surf.PLASTER if s >= STRAKES - 2 else Surf.BOARDS)
		K.beam(b, _skin(e, 1.0, -1.0), _skin(e, 1.0, 1.0), 0.09, K.WOOD, 120)
	for side: float in [-1.0, 1.0]:  # the eyes it finds its way with
		var at := _skin(0.86, 0.62, side) + Vector3(0, 0, side * 0.02)
		K.face_round(b, at, Vector3(0.2, 0.1, side), 0.13, E.LIME[4], 130, 9)
		K.face_round(b, at + Vector3(0.005, 0, side * 0.012), Vector3(0.2, 0.1, side), 0.065, K.DARK, 131, 7)


## A mast with its sail: panels of matting between bamboo battens that spread upwards like the ribs of a fan. `wide` at
## the foot, from `low` over the deck to nearly the top, turned by `yaw` out of the ship's length.
static func _sail(b: Models.Builder, foot: Vector3, top: Vector3, wide: float, low: float, panels: int, yaw: float, salt: int) -> void:
	K.cyl(b, foot, top, 0.06, 0.035, K.WOOD, salt, K.mass(0.0, top.y), 6, null, E.GOLD[3])
	var turn := Basis(Vector3.UP, yaw)
	var high := top.y - 0.42 - foot.y
	var at := func(s: float, t: float) -> Vector3:
		var w := wide * (1.0 - 0.3 * t * t)
		var on_mast := foot.lerp(top, lerpf(low, high, t) / (top.y - foot.y))
		var x := (s - 0.27) * w
		return on_mast + turn * Vector3(-x, x * lerpf(0.04, 0.5, t), 0.07 + 0.13 * wide * sin(s * PI))
	var m := K.mass(foot.y, top.y)
	var out := turn * Vector3(0, 0, 1)
	for k in panels:
		var t0 := float(k) / panels
		var t1 := (k + 1.0) / panels
		for i in 4:
			var q := [at.call(i / 4.0, t0), at.call((i + 1) / 4.0, t0), at.call((i + 1) / 4.0, t1), at.call(i / 4.0, t1)]
			var col := K.shade(E.FRESH if k % 2 else E.DRY, m, (q[0] as Vector3).y + 0.4, 0.4, salt + 10 + k * 5 + i, 0.18)
			K.piece(b, [q[1], q[0], q[3], q[2]], col, out + Vector3(0, 0.4, 0), Surf.THATCH)
			K.piece(b, q, col.darkened(0.12), -out + Vector3(0, 0.4, 0), Surf.THATCH)
	for k in panels + 1:
		var t := float(k) / panels
		for i in 3:
			K.beam(b, at.call(i / 3.0 * 1.06 - 0.03, t), at.call((i + 1) / 3.0 * 1.06 - 0.03, t), 0.06 if k in [0, panels] else 0.045, E.LACQUER if k in [0, panels] else K.WOOD, salt + 60 + k)
	P.panel(b, Transform3D(Basis(Vector3.UP, 0.5), top), 0.0, 0.36, 0.0, 0.13, 0.0, E.LACQUER[3], Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, 0.5 + PI), top + Basis(Vector3.UP, 0.5) * Vector3(0.36, 0, 0)), 0.0, 0.36, 0.0, 0.13, 0.0, E.LACQUER[3], Surf.PLASTER)
