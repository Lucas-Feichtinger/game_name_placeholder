extends RefCounted
## The bamboo workshop, 2x2: raw green canes come in at the left front, are turned over a long bed of embers until they
## are straight and golden, and stand to dry in a tall rack behind it; under the reed roof canes are split and trimmed.

const E := preload("res://scripts/grown_east.gd")
const T := preload("res://scripts/grown_things.gd")
const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")

const RAW := [Color("4b5a34"), Color("647a3a"), Color("84994a"), Color("a0ae5a"), Color("bcc474")]     # freshly cut
const DRY := [Color("7a5a30"), Color("a17c3e"), Color("c4a052"), Color("d8b966"), Color("e6cd84")]     # smoked and dry
const RAW_DARK := [Color("38482c"), Color("4b5e30"), Color("647a3a"), Color("7b9044"), Color("a0ae5a")]
const STRAW := [Color("5e5644"), Color("7c7050"), Color("978a62"), Color("aea274"), Color("c2b888")]   # old grey reed
const CORD := [Color("7c2a30"), Color("94302f"), Color("b23c34"), Color("c24a3c"), Color("d0604a")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_shed(b)
	_rack(b)
	_fire(b)
	_raw(b)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 3:  # what is made of it: baskets, a hat
		P.basket(b, Vector3(0.02 + i * 0.34, 0, 1.2), 0.15, [P.OCHRE, K.GRAIN, P.GREEN][i], 500 + i * 4)
	E.cap(b, Vector3(1.24, 0.13, 1.24), 0.2, 0.16, 514, E.FRESH)
	T.cat(b, Vector3(0.94, 0, -0.42), 3.4, P.WHITE, 530)
	b.spot = Vector3(0.62, 0, 0.0)


## A cane from a to c: `n` lengths of slightly different tone, so its joints show; the cut end pale.
static func _cane(b: Models.Builder, a: Vector3, c: Vector3, r: float, ramp: Array, salt: int, n := 3, m: K.Mass = null) -> void:
	for k in n:
		var p := a.lerp(c, float(k) / n)
		var q := a.lerp(c, (k + 1.0) / n)
		K.cyl(b, p, q, r * 1.08, r * 0.94, ramp, salt + k * 3, m, 5, null, ramp[4] if k == n - 1 else null)


## Open to the front, its back and one side of woven bamboo, on posts of cane; in it the splitting bench.
static func _shed(b: Models.Builder) -> void:
	var x0 := -1.42
	var x1 := 0.18
	var z0 := -1.4
	var z1 := -0.46
	var h := 1.0
	var m := K.mass(-0.3, 1.2)
	P.panel(b, Transform3D(Basis(), Vector3(x0, 0, z0 + 0.05)), 0.0, x1 - x0, -0.3, h, 0.0, K.REED[1])
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(x1, 0, z0)), 0.0, x1 - x0, -0.3, h, 0.0, K.REED[2])
	for s: Array in P.sides(x0, x1, z0, z1).slice(2, 3):
		P.panel(b, s[0], 0.0, s[1], -0.3, h * 0.72, 0.0, K.REED[2])
	for x: float in [x0 + 0.05, (x0 + x1) * 0.5, x1 - 0.05]:
		_cane(b, Vector3(x, 0, z1 - 0.04), Vector3(x, h, z1 - 0.04), 0.065, DRY, 10 + int(x * 7), 3, m)
	_cane(b, Vector3(x0 - 0.12, h - 0.03, z1 - 0.04), Vector3(x1 + 0.12, h - 0.03, z1 - 0.04), 0.055, DRY, 20, 4, K.mass(0.2, 1.3))
	P.gable(b, x0, x1, z0, z1, h, 0.62, "x", 24, K.REED, STRAW, 0.15, 5)
	# canes hold the reed down, crossed over the ridge
	var zm := (z0 + z1) * 0.5
	for i in 4:
		var x := lerpf(x0 + 0.08, x1 - 0.08, i / 3.0)
		for s: float in [-1.0, 1.0]:
			var eave := Vector3(x, h - 0.09, zm + s * ((z1 - z0) * 0.5 + 0.17))
			var top := Vector3(x, h + 0.68, zm)
			K.beam(b, eave, top + (top - eave) * 0.2, 0.06, DRY, 25 + i, K.mass(0.5, 1.7))
	# the bench: a split cane on it, a heap of shavings before it
	for x: float in [-1.08, -0.42]:
		K.block(b, Transform3D(Basis(), Vector3(x, 0, -0.72)), Vector3(0.12, 0.3, 0.3), K.WOOD, 30, K.mass(-0.2, 0.5))
	K.block(b, Transform3D(Basis(), Vector3(-0.75, 0.3, -0.72)), Vector3(0.96, 0.07, 0.36), K.WOOD, 31, K.mass(-0.3, 0.45))
	_cane(b, Vector3(-1.2, 0.42, -0.76), Vector3(-0.62, 0.42, -0.76), 0.05, RAW, 32, 2)
	for s: float in [-1.0, 1.0]:  # its split halves gape
		K.beam(b, Vector3(-0.64, 0.42, -0.76), Vector3(-0.22, 0.42 + 0.05 * s + 0.03, -0.74 + 0.08 * s), 0.055, DRY, 35)
	K.heap(b, Vector3(-0.66, 0, -0.3), 0.24, 0.12, K.GRAIN, 38)


## Finished poles standing in a frame, tied with red cord: the tallest thing here.
static func _rack(b: Models.Builder) -> void:
	var m := K.mass(-0.5, 2.0)
	for x: float in [0.52, 1.44]:
		_cane(b, Vector3(x, 0, -1.22), Vector3(x, 1.3, -1.22), 0.06, K.WOOD, 40, 1)
		_cane(b, Vector3(x, 0, -0.74), Vector3(x, 1.22, -1.2), 0.05, K.WOOD, 41, 1)
	for y: float in [0.5, 1.14]:
		K.beam(b, Vector3(0.44, y, -1.12), Vector3(1.5, y, -1.12), 0.08, K.WOOD, 42)
	for i in 9:
		var x := 0.6 + i * 0.095
		var top := 1.72 + 0.26 * K.rnd(i, 44)
		_cane(b, Vector3(x, 0, -0.86 + 0.06 * (i % 2)), Vector3(x + 0.03 * (K.rnd(i, 45) - 0.5), top, -1.12 + 0.05 * (i % 2)), 0.052, DRY, 46 + i, 4, m)
	K.beam(b, Vector3(0.52, 0.86, -0.93), Vector3(1.44, 0.86, -0.93), 0.06, CORD, 60)


## A trench of embers between low stones, canes lying over it on two trestles: green where they have not been yet.
static func _fire(b: Models.Builder) -> void:
	var z := 0.58
	for i in 5:
		for s: float in [-1.0, 1.0]:
			K.rock(b, Vector3(0.2 + i * 0.25, 0, z + 0.25 * s), Vector3(0.15, 0.13, 0.1), 70 + i + int(s))
	for i in 4:
		K.lump(b, Vector3(0.26 + i * 0.29, 0.0, z), Vector3(0.18, 0.09, 0.14), K.GLOW, 80 + i, K.mass(-0.08, 0.1), 6, 1)
	for i in 5:  # flames
		var at := Vector3(0.22 + i * 0.25, 0.04, z + 0.06 * (i % 2))
		K.piece(b, [at - Vector3(0.05, 0, 0), at + Vector3(0.05, 0, 0), at + Vector3(0.02, 0.17 + 0.07 * K.rnd(i, 86), 0)], K.GLOW[2 + i % 3], Vector3(0, 0.6, 1))
	for x: float in [-0.12, 1.4]:
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(x, 0, z + 0.3 * s), Vector3(x, 0.33, z + 0.2 * s), 0.07, K.WOOD, 90)
		K.beam(b, Vector3(x, 0.33, z - 0.32), Vector3(x, 0.33, z + 0.32), 0.08, K.WOOD, 91)
	for i in 3:
		var w := z - 0.2 + i * 0.2
		var half := 0.4 + 0.3 * i
		_cane(b, Vector3(-0.32, 0.41, w), Vector3(half, 0.41, w), 0.052, RAW, 94 + i, 2)
		_cane(b, Vector3(half, 0.41, w), Vector3(1.5, 0.41, w), 0.052, DRY, 100 + i, 2)


## Raw canes in a stack between stakes, leaves still on some of them.
static func _raw(b: Models.Builder) -> void:
	var m := K.mass(-0.15, 0.55)
	for row in 3:
		for i in 4 - row:
			var z := 0.64 + (i + row * 0.5) * 0.18
			var end := 0.08 * K.rnd(i + row * 5, 110)
			_cane(b, Vector3(-1.46 + end, 0.07 + row * 0.14, z), Vector3(-0.56 + end, 0.07 + row * 0.14, z), 0.074, RAW if (i + row) % 2 else RAW_DARK, 112 + i + row * 5, 3, m)
	for x: float in [-1.24, -0.76]:
		for z: float in [0.53, 1.3]:
			K.beam(b, Vector3(x, 0, z), Vector3(x, 0.4 if z < 1.0 else 0.2, z), 0.06, K.WOOD, 130)
	K.bush(b, Vector3(-1.36, 0, 0.2), 0.3, "olive")
