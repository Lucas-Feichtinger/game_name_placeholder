extends RefCounted
## The houses of the Jade isles, 2x2, four looks each.
## Tier 11, rice farmers: straw, mud and bamboo. 0 a house on legs over a duck pond · 1 two huts at an angle round a yard with
## drying rice · 2 a round house with a cap of straw and a pig pen · 3 a long low house, melons growing over its roof.
## Tier 12, artisans and monks: green glazed roofs, red posts, pale walls. 0 a walled garden with a moon gate, the hall behind ·
## 1 a tower of two storeys with a gallery round it · 2 a hall and a wing at an angle, a pond with a red bridge between ·
## 3 a hall raised on a terrace under a pine, a tea pavilion before it.
## Tier 13 keeps its old look until the user gives it one.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf
const POND := Color("6f9f9c")
const CHARM := Color("b23c34")


static func build(b: Models.Builder, tier: int, variant: int, _far: int) -> void:
	if tier == 13:
		load("res://scripts/models/east.gd")._jadehouse(b, tier)
		b.fit(Vector2(3.1, 3.1))
		return
	if tier == 12:
		match variant % 4:
			0: _walled(b)
			1: _tower(b)
			2: _bridge(b)
			_: _terrace(b)
		return
	match variant % 4:
		0: _stilts(b)
		1: _two_huts(b)
		2: _round(b)
		_: _long(b)


# --- tier 11 ------------------------------------------------------------------------------

static func _charm(b: Models.Builder, f: Transform3D, x: float, y: float) -> void:
	for s: float in [-1.0, 1.0]:
		P.panel(b, f, x + s * 0.22 - 0.035, x + s * 0.22 + 0.035, y, y + 0.3, 0.05, CHARM)


static func _duck(b: Models.Builder, at: Vector3, s: float) -> void:
	K.lump(b, at, Vector3(0.12, 0.1, 0.08), P.WHITE, 5, null, 6, 2)
	K.beam(b, at + Vector3(0.09 * s, 0.05, 0), at + Vector3(0.11 * s, 0.17, 0), 0.055, P.WHITE, 6)
	K.beam(b, at + Vector3(0.13 * s, 0.17, 0), at + Vector3(0.18 * s, 0.16, 0), 0.04, K.GLOW, 7)


static func _pool(b: Models.Builder, at: Vector3, r: Vector2, salt: int) -> void:
	for i in 10:
		var a := i * TAU / 10.0
		var c := (i + 1) * TAU / 10.0
		P.face(b, [at + Vector3(0, 0.025, 0), at + Vector3(cos(a) * r.x, 0.025, sin(a) * r.y), at + Vector3(cos(c) * r.x, 0.025, sin(c) * r.y)], POND, Vector3.UP, Surf.PLAIN)
		K.rock(b, at + Vector3(cos(a) * r.x, -0.04, sin(a) * r.y), Vector3(0.14, 0.15, 0.12), salt + i)


static func _stilts(b: Models.Builder) -> void:
	_pool(b, Vector3(0.36, 0, 0.62), Vector2(0.98, 0.72), 20)
	E.stilts(b, -0.95, 1.05, -1.2, 0.34, 0.52, 40)
	var s := E.hut(b, -0.85, 0.95, -1.12, -0.14, 0.52, 1.18, 50)
	P.door(b, s[0][0], 1.1, 0.34, 0.5, 60, K.WOOD, true, 0.52)
	P.window(b, s[0][0], 0.45, 0.78, 0.26, 0.22, false, 62)
	_charm(b, s[0][0], 1.1, 0.68)
	E.thatch(b, -0.85, 0.95, -1.12, -0.14, 1.2, 0.78, 64, E.STRAW, 0.6, 0.26)
	for x: float in [-0.82, 0.1, 0.96]:  # the veranda
		E.cane(b, Vector3(x, 0.5, 0.28), Vector3(x, 1.12, 0.2), 0.05, E.DRY, 80, 2)
	E.cane(b, Vector3(-0.9, 0.76, 0.28), Vector3(1.02, 0.76, 0.28), 0.045, E.DRY, 84, 3)
	P.ladder(b, Vector3(-1.22, 0, 0.6), Vector3(-0.92, 0.54, 0.12), 86, 3)
	_duck(b, Vector3(0.1, 0.03, 0.8), 1.0)
	_duck(b, Vector3(0.72, 0.03, 0.98), -1.0)
	E.plot(b, -1.5, -0.76, 0.86, 1.5, 0.1, K.EARTH[1], Surf.SOIL, K.WOOD, 3, 90)
	E.tree(b, Vector3(1.34, 0, -1.2), 0.9, "plane")
	b.spot = Vector3(-0.6, 0, 0.66)


static func _two_huts(b: Models.Builder) -> void:
	var s := E.hut(b, -1.3, 0.2, -1.28, -0.38, 0.0, 0.76, 10)
	P.door(b, s[0][0], 0.95, 0.34, 0.54, 20, K.WOOD, true)
	P.window(b, s[0][0], 0.42, 0.32, 0.26, 0.22, false, 21)
	_charm(b, s[0][0], 0.95, 0.24)
	E.thatch(b, -1.3, 0.2, -1.28, -0.38, 0.78, 0.76, 24, E.STRAW, 0.5)
	P.turned(b, Vector3(0.98, 0, -0.1), PI / 2 - 0.12, func() -> void:
		E.hut(b, -0.55, 0.55, -0.36, 0.36, 0.0, 0.6, 40, K.REED)
		E.thatch(b, -0.55, 0.55, -0.36, 0.36, 0.62, 0.55, 46, E.FRESH, 0.0, 0.17))
	E.mat(b, Vector3(-0.36, 0, 0.42), Vector2(0.8, 0.5), 0.1, K.GRAIN, 60)
	E.mat(b, Vector3(-0.56, 0, 1.12), Vector2(0.7, 0.46), -0.12, K.GRAIN, 62)
	E.fence(b, Vector3(-1.48, 0, -0.1), Vector3(-1.48, 0, 1.46), 0.36, 64)
	E.fence(b, Vector3(-1.48, 0, 1.5), Vector3(-0.3, 0, 1.5), 0.36, 70)
	T.stook(b, Vector3(0.5, 0, 1.2), 0.9, K.GRAIN, 80)
	E.jar(b, Vector3(0.42, 0, -0.3), 0.8, K.CLAY, null, 84)
	E.tree(b, Vector3(1.26, 0, 1.24), 0.9, "strawberry")
	b.spot = Vector3(0.28, 0, 0.44)


static func _round(b: Models.Builder) -> void:
	var c := Vector3(-0.42, 0, -0.42)
	K.cyl(b, c - Vector3(0, 0.3, 0), c + Vector3(0, 0.78, 0), 0.86, 0.84, E.LOAM, 10, K.mass(-0.3, 1.0), 12, null, null, 0.14)
	K.cyl(b, c - Vector3(0, 0.3, 0), c + Vector3(0, 0.16, 0), 0.9, 0.89, P.FIELD, 14, K.mass(-0.3, 0.5), 12)
	E.cap(b, c + Vector3(0, 0.82, 0), 1.12, 1.05, 18)
	var f := Transform3D(Basis(Vector3.UP, 0.35), c + Vector3(sin(0.35), 0, cos(0.35)) * 0.86)
	P.door(b, f, 0.0, 0.36, 0.56, 30, K.WOOD, true)
	_charm(b, f, 0.0, 0.26)
	# the pen: a trough, two pigs
	E.fence(b, Vector3(0.62, 0, -1.46), Vector3(1.5, 0, -1.46), 0.34, 40)
	E.fence(b, Vector3(1.5, 0, -1.46), Vector3(1.5, 0, -0.1), 0.34, 46)
	E.fence(b, Vector3(1.5, 0, -0.08), Vector3(0.72, 0, 0.02), 0.34, 52)
	for i in 2:
		var p := Vector3(1.0 + i * 0.2, 0, -1.0 + i * 0.52)
		K.cyl(b, p + Vector3(-0.17, 0.18, 0), p + Vector3(0.17, 0.18, 0), 0.13, 0.13, T.ROSE, 60 + i, null, 7, T.ROSE[2], T.ROSE[3])
		K.beam(b, p + Vector3(0.17, 0.17, 0), p + Vector3(0.28, 0.15, 0), 0.11, T.ROSE, 62 + i)
	E.plot(b, 0.42, 1.5, 0.62, 1.46, 0.11, K.EARTH[1], Surf.SOIL, K.WOOD, 3, 70)
	T.logs(b, Vector3(-1.2, 0, 0.98), 4, 2, 90)
	E.jar(b, Vector3(-0.62, 0, 0.72), 0.85, K.CLAY, null, 94)
	b.spot = Vector3(0.12, 0, 0.92)


static func _long(b: Models.Builder) -> void:
	var s := E.hut(b, -1.24, 1.24, -0.72, 0.14, 0.0, 0.66, 10)
	P.door(b, s[0][0], 0.7, 0.32, 0.5, 20, K.WOOD, true)
	P.door(b, s[0][0], 1.84, 0.32, 0.5, 22, K.BARK)
	P.window(b, s[0][0], 1.28, 0.28, 0.26, 0.2, false, 24)
	_charm(b, s[0][0], 0.7, 0.2)
	E.thatch(b, -1.24, 1.24, -0.72, 0.14, 0.68, 0.74, 26, E.STRAW, 0.2)
	for i in 5:  # vines and melons over the straw
		var p := Vector3(0.3 + 0.2 * i, 0.9 + 0.12 * (i % 3), 0.1 - 0.2 * (i % 3))
		K.lump(b, p, Vector3(0.18, 0.09, 0.15), P.GREEN, 50 + i, null, 6, 2)
		if i % 2 == 0:
			K.lump(b, p + Vector3(0.06, 0.05, 0.08), Vector3(0.09, 0.11, 0.09), K.GRAIN, 56 + i, null, 6, 2)
	for x: float in [-1.36, -0.86]:  # washing behind the house, clear of the roof
		E.cane(b, Vector3(x, 0, 0.62), Vector3(x, 0.8, 0.62), 0.045, E.DRY, 60, 2)
	E.cane(b, Vector3(-1.44, 0.76, 0.62), Vector3(-0.78, 0.76, 0.62), 0.04, E.DRY, 62, 2)
	T.chiton(b, Vector3(-1.1, 0.74, 0.62), P.BLUE, 63, 0.9)
	E.plot(b, -0.42, 0.44, 0.74, 1.46, 0.11, K.EARTH[1], Surf.SOIL, K.WOOD, 3, 70)
	E.plot(b, 0.66, 1.48, 0.62, 1.46, 0.11, K.EARTH[1], Surf.SOIL, K.WOOD, 3, 80, P.GREEN)
	P.basket(b, Vector3(-1.2, 0, 1.28), 0.16, K.GRAIN, 90)
	T.stook(b, Vector3(-0.7, 0, -1.2), 0.9, K.GRAIN, 92)
	E.tree(b, Vector3(0.9, 0, -1.22), 1.3, "plane")
	b.spot = Vector3(-0.66, 0, 1.0)


# --- tier 12 ------------------------------------------------------------------------------

## A garden wall, white with a cap of green tiles.
static func _wall(b: Models.Builder, from: Vector3, to: Vector3, h: float, salt: int) -> void:
	var d := (to - from).normalized()
	var yaw := atan2(-d.z, d.x)
	var c := (from + to) * 0.5
	var l := from.distance_to(to)
	K.block(b, Transform3D(Basis(Vector3.UP, yaw), c - Vector3(0, 0.25, 0)), Vector3(l, h + 0.25, 0.13), E.LIME, salt, K.mass(-0.4, h + 0.1), 0.1)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(-d.z, 0, d.x) * s * 0.15
		P.face(b, [from + n + Vector3(0, h - 0.04, 0), to + n + Vector3(0, h - 0.04, 0), to + Vector3(0, h + 0.13, 0), from + Vector3(0, h + 0.13, 0)], E.JADE[2 if s > 0 else 3], n + Vector3(0, 0.14, 0), Surf.TILES)
	K.beam(b, from + Vector3(0, h + 0.13, 0), to + Vector3(0, h + 0.13, 0), 0.07, E.RIDGE, salt + 3)


static func _walled(b: Models.Builder) -> void:
	var s := E.hall(b, -1.05, 1.05, -1.18, -0.3, 0.92, 10)
	E.doors(b, s[0][0], 1.05, 0.08, 0.42, 0.58)
	for x: float in [0.4, 1.7]:
		E.lattice(b, s[0][0], x, 0.32, 0.36, 0.34, 20)
	E.glazed(b, -1.05, 1.05, -1.18, -0.3, 0.94, 0.66, 30)
	E.lantern(b, Vector3(-0.42, 0.88, -0.14), 100)
	E.lantern(b, Vector3(0.42, 0.88, -0.14), 104)
	_wall(b, Vector3(-1.46, 0, -0.2), Vector3(-1.46, 0, 1.44), 0.46, 110)
	_wall(b, Vector3(1.46, 0, -0.2), Vector3(1.46, 0, 1.44), 0.46, 114)
	_wall(b, Vector3(-1.5, 0, 1.44), Vector3(-0.5, 0, 1.44), 0.46, 118)
	_wall(b, Vector3(0.62, 0, 1.44), Vector3(1.5, 0, 1.44), 0.46, 122)
	# the moon gate
	var f := Transform3D(Basis(), Vector3(-0.52, 0, 1.51))
	K.block(b, Transform3D(Basis(), Vector3(0.06, -0.2, 1.44)), Vector3(1.14, 1.2, 0.13), E.LIME, 126, K.mass(-0.3, 1.1), 0.08)
	E.moon(b, f, 0.58, 0.4, 0.34, Color("56704c"))
	E.glazed(b, -0.46, 0.58, 1.4, 1.48, 1.0, 0.2, 130, 0.2, 0.12, 0.08)
	P.slabs(b, -0.26, 0.3, -0.2, 1.36, 0.02, false, 160)
	_pool(b, Vector3(0.86, 0, 0.58), Vector2(0.38, 0.42), 164)
	E.tree(b, Vector3(-0.86, 0, 0.5), 1.15, "almond")
	E.stone_lantern(b, Vector3(-1.1, 0, 1.06), 176)
	b.spot = Vector3(0.02, 0, 0.6)


static func _tower(b: Models.Builder) -> void:
	var s := E.hall(b, -0.86, 0.7, -1.06, 0.18, 0.84, 10)
	E.doors(b, s[0][0], 0.78, 0.08, 0.42, 0.56)
	E.lattice(b, s[0][0], 0.28, 0.3, 0.3, 0.32, 20)
	E.lattice(b, s[0][0], 1.28, 0.3, 0.3, 0.32, 21)
	E.skirt(b, Vector3(-0.08, 0.86, -0.44), Vector2(1.08, 0.92), Vector2(0.62, 0.46), 0.3, 24)
	var u := E.hall(b, -0.66, 0.5, -0.86, -0.02, 1.76, 50, 1.12)
	for x: float in [0.3, 0.86]:
		E.lattice(b, u[0][0], x, 1.3, 0.36, 0.3, 60)
	E.glazed(b, -0.66, 0.5, -0.86, -0.02, 1.78, 0.6, 70, 0.4, 0.22)
	E.lantern(b, Vector3(-0.42, 0.8, 0.36), 100)
	E.lantern(b, Vector3(0.26, 0.8, 0.36), 104)
	# a covered walk leads off to the right
	for z: float in [-0.7, 0.3]:
		E.post(b, Vector3(1.4, 0, z), 0.62, 110)
	E.roof(b, Vector3(1.22, 0.64, -0.2), Vector2(0.38, 0.76), Vector2(0.0, 0.5), 0.26, 1.3, 0.08, 0.06, E.JADE, Surf.TILES, 112, 2, 2)
	K.block(b, Transform3D(Basis(), Vector3(1.2, 0, -0.2)), Vector3(0.44, 0.1, 1.2), E.PLINTH, 114)
	P.slabs(b, -1.4, 1.0, 0.5, 1.4, 0.02, true, 116)
	P.potted(b, Vector3(-0.62, 0, 0.52), 1.1, true, 130)
	P.potted(b, Vector3(0.46, 0, 0.52), 1.1, true, 134)
	P.turned(b, Vector3(-0.1, 0, 1.12), 0.1, func() -> void: T.table(b, 0.5, 0.36, 0.26, 138))
	E.stone_lantern(b, Vector3(1.24, 0, 1.2), 150)
	E.tree(b, Vector3(-1.2, 0, 0.9), 1.2, "pine")
	b.spot = Vector3(0.36, 0, 0.98)


static func _bridge(b: Models.Builder) -> void:
	var s := E.hall(b, -1.24, 0.42, -1.2, -0.38, 0.88, 10)
	E.doors(b, s[0][0], 0.84, 0.08, 0.42, 0.56)
	E.lattice(b, s[0][0], 0.36, 0.3, 0.34, 0.32, 20)
	E.lattice(b, s[0][0], 1.32, 0.3, 0.34, 0.32, 21)
	E.glazed(b, -1.24, 0.42, -1.2, -0.38, 0.9, 0.62, 30)
	P.turned(b, Vector3(1.02, 0, -0.42), -PI / 2, func() -> void:  # the wing looks into the court
		var w := E.hall(b, -0.76, 0.76, -0.32, 0.3, 0.7, 60)
		E.lattice(b, w[0][0], 0.44, 0.22, 0.36, 0.3, 70)
		E.lattice(b, w[0][0], 1.1, 0.22, 0.36, 0.3, 71)
		E.glazed(b, -0.76, 0.76, -0.32, 0.3, 0.72, 0.46, 76, 0.32, 0.18, 0.12))
	_pool(b, Vector3(-0.2, 0, 0.72), Vector2(1.06, 0.4), 120)
	for i in 4:  # the bridge, in a bow
		var z := 0.36 + i * 0.24
		var y: float = [0.1, 0.24, 0.24, 0.1][i]
		K.block(b, Transform3D(Basis(Vector3.RIGHT, [-0.45, -0.12, 0.12, 0.45][i]), Vector3(-0.42, y, z)), Vector3(0.44, 0.06, 0.27), E.DRY, 140 + i, K.mass(0, 0.4))
		for x: float in [-0.64, -0.2]:
			K.beam(b, Vector3(x, y, z), Vector3(x, y + 0.24, z), 0.05, E.LACQUER, 146)
	for x: float in [-0.64, -0.2]:
		for i in 3:
			K.beam(b, Vector3(x, [0.34, 0.48, 0.48, 0.34][i], 0.36 + i * 0.24), Vector3(x, [0.34, 0.48, 0.48, 0.34][i + 1], 0.6 + i * 0.24), 0.05, E.LACQUER, 150)
	E.stone_lantern(b, Vector3(0.94, 0, 1.24), 160)
	E.tree(b, Vector3(-1.3, 0, 1.22), 0.95, "almond")
	K.rock(b, Vector3(0.34, 0, 0.74), Vector3(0.16, 0.34, 0.13), 170, E.PLINTH)
	E.lantern(b, Vector3(-0.82, 0.84, -0.2), 172)
	b.spot = Vector3(0.36, 0, 1.24)


static func _terrace(b: Models.Builder) -> void:
	K.block(b, Transform3D(Basis(), Vector3(0.24, -0.3, -0.62)), Vector3(2.4, 0.66, 1.62), E.PLINTH, 10, K.mass(-0.2, 0.5))
	P.stairs(b, Vector3(0.2, 0, 0.56), Vector3(0, 0, -1), 0.4, 0.36, 0.6, 3, 14, E.PLINTH)
	var s := E.hall(b, -0.6, 1.14, -1.22, -0.32, 1.2, 20, 0.36)
	E.doors(b, s[0][0], 0.8, 0.36, 0.44, 0.56, true)
	E.lattice(b, s[0][0], 0.3, 0.6, 0.34, 0.34, 30)
	E.lattice(b, s[0][0], 1.34, 0.6, 0.34, 0.34, 31)
	E.glazed(b, -0.6, 1.14, -1.22, -0.32, 1.22, 0.68, 36, 0.42, 0.26, 0.2)
	for x: float in [-0.5, 1.02]:
		E.lantern(b, Vector3(x, 1.16, -0.14), 70)
	# the tea pavilion, four posts and a pointed roof
	var c := Vector3(-0.98, 0, 0.98)
	K.block(b, Transform3D(Basis(), c - Vector3(0, 0.2, 0)), Vector3(0.86, 0.3, 0.86), E.PLINTH, 80, K.mass(-0.2, 0.3))
	for x: float in [-0.32, 0.32]:
		for z: float in [-0.32, 0.32]:
			E.post(b, c + Vector3(x, 0.1, z), 0.72, 84, 0.08)
	E.glazed(b, c.x - 0.32, c.x + 0.32, c.z - 0.32, c.z + 0.32, 0.82, 0.46, 90, 0.6, 0.2, 0.14)
	K.drum(b, c + Vector3(0, 0.1, 0), 0.14, 0.2, 0.2, K.WOOD, 110, K.WOOD[3], 8)
	E.jar(b, Vector3(1.0, 0, 0.62), 0.9, E.LIME, E.SILK[0] + E.SILK[0].slice(0, 2), 114)
	E.stone_lantern(b, Vector3(0.3, 0, 1.24), 118)
	E.tree(b, Vector3(-1.22, 0, -1.0), 1.7, "pine")
	K.rock(b, Vector3(1.24, 0, 1.2), Vector3(0.24, 0.42, 0.18), 124, E.PLINTH)
	b.spot = Vector3(-0.2, 0, 0.98)
