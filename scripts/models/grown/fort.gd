extends RefCounted
## The fort, 4x2: a ring of rammed earth, its corners towers of different height. The gate tower with two green roofs stands
## off the middle of the front; from it the wall climbs to the tall watchtower at the back right. Inside, on the drill
## ground, halberds in racks, straw men to strike at, and a big drum.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_wall(b, Vector3(-2.9, 0, -1.3), Vector3(1.9, 0, -1.3), 0.72, 1)
	_wall(b, Vector3(-2.94, 0, -1.3), Vector3(-2.94, 0, 1.24), 0.62, 30)
	_wall(b, Vector3(2.92, 0, -0.7), Vector3(2.92, 0, 1.24), 0.62, 50)
	_wall(b, Vector3(-2.94, 0, 1.3), Vector3(-1.3, 0, 1.3), 0.5, 70)
	_wall(b, Vector3(0.1, 0, 1.3), Vector3(2.94, 0, 1.3), 0.5, 90)
	_gate(b, Vector3(-0.6, 0, 1.06))
	_tower(b, Vector3(2.46, 0, -1.06), 1.5, 0.84, 160)
	_tower(b, Vector3(-2.62, 0, -1.06), 0.98, 0.72, 200)
	for x: float in [-1.7, -1.1]:  # straw men
		K.beam(b, Vector3(x, 0, -0.3), Vector3(x, 0.66, -0.3), 0.06, K.WOOD, 240)
		K.beam(b, Vector3(x - 0.22, 0.46, -0.3), Vector3(x + 0.22, 0.46, -0.3), 0.07, E.FRESH, 241)
		K.cyl(b, Vector3(x, 0.24, -0.3), Vector3(x, 0.54, -0.3), 0.1, 0.13, E.FRESH, 242, null, 6, null, E.FRESH[3])
		K.lump(b, Vector3(x, 0.56, -0.3), Vector3(0.09, 0.15, 0.09), E.FRESH, 243, null, 6, 2)
	P.turned(b, Vector3(0.9, 0, -0.86), 0.0, func() -> void: _halberds(b, 260))
	E.drum(b, Vector3(1.76, 0, 0.2), 0.3, 280)
	E.banner(b, Vector3(-2.3, 0, 0.8), 1.5, E.SILK[3], 290)
	E.banner(b, Vector3(2.36, 0, 0.78), 1.5, E.SILK[3], 296)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	# the yard: tents, fires, a table with maps, weapons ready
	for i in 2:
		var at := Vector3(-0.5 + i * 0.86, 0, -0.62)
		for s: float in [-1.0, 1.0]:
			P.face(b, [at + Vector3(s * 0.34, 0, -0.26), at + Vector3(s * 0.34, 0, 0.26), at + Vector3(0, 0.52, 0.26), at + Vector3(0, 0.52, -0.26)], (E.LIME[3] if s < 0 else E.LIME[1]) if i else (E.LACQUER[3] if s < 0 else E.LACQUER[1]), Vector3(s, 0.6, 0), PixelArt.Surf.PLASTER)
		P.face(b, [at + Vector3(-0.34, 0, 0.255), at + Vector3(0.34, 0, 0.255), at + Vector3(0, 0.52, 0.255)], E.LIME[2] if i else E.LACQUER[2], Vector3.BACK, PixelArt.Surf.PLASTER)
		P.face(b, [at + Vector3(-0.1, 0, 0.262), at + Vector3(0.1, 0, 0.262), at + Vector3(0, 0.38, 0.262)], K.HOLE, Vector3.BACK)
		K.beam(b, at + Vector3(0, 0.52, -0.3), at + Vector3(0, 0.52, 0.32), 0.05, K.WOOD, 500)
	T.brazier(b, Vector3(-1.5, 0, 0.36), 0.5, 504)
	T.brazier(b, Vector3(1.4, 0, 0.36), 0.5, 514)
	P.turned(b, Vector3(1.3, 0, -0.42), 0.0, func() -> void: T.table(b, 0.62, 0.34, 0.28, 524))
	P.face(b, [Vector3(1.06, 0.3, -0.54), Vector3(1.5, 0.3, -0.54), Vector3(1.5, 0.3, -0.3), Vector3(1.06, 0.3, -0.3)], P.WHITE[4], Vector3.UP, PixelArt.Surf.PLASTER)
	for i in 3:
		T.shield(b, Vector3(-2.1 + i * 0.36, 0.18, 0.62), Vector3(0, 0.6, 1), 0.16, [E.LACQUER, E.JADE, E.GOLD][i], T.BRONZE[4], 530 + i * 3)
	T.sacks(b, Vector3(1.9, 0, -0.5), 3, 542)
	b.spot = Vector3(0.1, 0, 0.1)


static func _wall(b: Models.Builder, from: Vector3, to: Vector3, h: float, salt: int) -> void:
	var d := (to - from).normalized()
	var l := from.distance_to(to)
	var xf := Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), (from + to) * 0.5 - Vector3(0, 0.2, 0))
	E.rammed(b, xf, Vector3(l, h + 0.2, 0.3), salt, 0.2)
	var n := maxi(2, roundi(l / 0.36))
	for i in n:
		K.block(b, Transform3D(xf.basis, from.lerp(to, (i + 0.5) / n) + Vector3(0, h, 0)), Vector3(0.2, 0.14, 0.3), E.RAMMED[1], salt + 8 + i, K.mass(-0.3, h + 0.3))


static func _gate(b: Models.Builder, c: Vector3) -> void:
	for x: float in [-0.52, 0.52]:
		E.rammed(b, Transform3D(Basis(), c + Vector3(x, -0.2, 0)), Vector3(0.44, 1.12, 0.72), 110, 0.2)
	E.rammed(b, Transform3D(Basis(), c + Vector3(0, 0.68, 0)), Vector3(0.62, 0.24, 0.72), 120, 0.12)
	P.panel(b, Transform3D(Basis(), c + Vector3(-0.3, 0, 0.3)), 0.0, 0.6, 0.0, 0.68, 0.0, K.HOLE)
	for s: float in [-1.0, 1.0]:  # the leaves stand open
		P.panel(b, Transform3D(Basis(Vector3.UP, -s * 1.1), c + Vector3(s * 0.3, 0, 0.37)), -0.0 if s < 0 else -0.28, 0.28 if s < 0 else 0.0, 0.0, 0.64, 0.0, E.LACQUER[3], Surf.BOARDS)
	var s := E.hall(b, c.x - 0.6, c.x + 0.6, c.z - 0.28, c.z + 0.28, 1.42, 124, 0.92)
	for x: float in [0.32, 0.88]:
		E.lattice(b, s[0][0], x, 1.04, 0.32, 0.22, 130)
	E.glazed(b, c.x - 0.6, c.x + 0.6, c.z - 0.28, c.z + 0.28, 1.44, 0.5, 134, 0.36, 0.22, 0.16)


static func _tower(b: Models.Builder, c: Vector3, h: float, w: float, salt: int) -> void:
	E.rammed(b, Transform3D(Basis(), c - Vector3(0, 0.2, 0)), Vector3(w, h + 0.2, w * 0.92), salt, 0.22)
	K.block(b, Transform3D(Basis(), c + Vector3(0, h, 0)), Vector3(w + 0.14, 0.08, w * 0.92 + 0.14), K.WOOD, salt + 10, K.mass(0, h + 0.3))
	var r := w * 0.42
	for x: float in [-r, r]:
		for z: float in [-r, r]:
			E.post(b, c + Vector3(x, h + 0.06, z), 0.44, salt + 11, 0.08)
	E.roof(b, c + Vector3(0, h + 0.5, 0), Vector2(r + 0.2, r + 0.2), Vector2.ZERO, 0.42, 1.45, 0.13, 0.07, E.JADE, Surf.TILES, salt + 14, 3, 2)
	K.beam(b, c + Vector3(-r, h + 0.24, r), c + Vector3(r, h + 0.24, r), 0.05, E.LACQUER, salt + 30)


## The ji: a spear point and a cross blade on one shaft, five in a rack.
static func _halberds(b: Models.Builder, salt: int) -> void:
	for y: float in [0.3, 0.62]:
		K.beam(b, Vector3(-0.62, y, 0), Vector3(0.62, y, 0), 0.06, E.LACQUER, salt)
	for x: float in [-0.6, 0.6]:
		K.beam(b, Vector3(x, 0, 0), Vector3(x, 0.7, 0), 0.07, E.LACQUER, salt + 1)
	for i in 5:
		var x := -0.44 + i * 0.22
		K.beam(b, Vector3(x, 0, 0.12), Vector3(x, 1.02, -0.02), 0.045, K.WOOD, salt + 2 + i)
		K.beam(b, Vector3(x, 1.02, -0.02), Vector3(x, 1.18, -0.04), 0.05, K.METAL, salt + 3)
		K.beam(b, Vector3(x, 0.98, 0.0), Vector3(x + 0.13, 1.0, 0.02), 0.045, K.METAL, salt + 4)
