extends RefCounted
## The copper smelter, 3x2: a line that runs from left to right. Ore and coal in bays, three furnaces in one thick wall of
## clay with a chimney higher than any house, the bellows blowing into them from the side, and before their mouths the
## floor where the copper is poured into bars with the shape of an ox hide.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.5)
	var clay := [Color("7c4c36"), Color("9c6444"), Color("b87c56"), Color("c99268"), Color("d6a67c")]
	K.block(b, Transform3D(Basis(), Vector3(-0.42, -0.2, -0.96)), Vector3(2.3, 1.16, 0.96), clay, 10, m, 0.3)
	K.block(b, Transform3D(Basis(), Vector3(-0.42, 0.94, -0.96)), Vector3(2.4, 0.1, 1.04), P.FIELD, 11, m)
	for i in 3:  # the mouths, a dome over each
		var x := -1.2 + i * 0.78
		var f := Transform3D(Basis(), Vector3(x, 0, -0.48))
		P.panel(b, f, -0.22, 0.22, 0.0, 0.46, 0.012, K.GLOW[1])
		P.panel(b, f, -0.17, 0.17, 0.0, 0.22, 0.02, K.GLOW[3])
		P.arch(b, f.translated_local(Vector3(0, 0, 0.026)), 0.0, 0.22, 0.34, 0.34, 0.68, m, 14 + i)
		for s in [-1.0, 1.0]:
			K.block(b, Transform3D(Basis(), Vector3(x + s * 0.33, 0, -0.42)), Vector3(0.14, 0.8, 0.2), P.BRICK, 18 + i, m)
		K.lump(b, Vector3(x, 0.98, -0.98), Vector3(0.34, 0.36, 0.38), clay, 22 + i, K.mass(0.5, 1.5), 9, 3)
		K.cyl(b, Vector3(x, 1.28, -0.98), Vector3(x, 1.42, -0.98), 0.12, 0.1, P.BRICK, 25 + i, null, 7, null, K.HOLE)
	var c := Vector3(1.2, 0, -0.98)  # the chimney
	K.cyl(b, c - Vector3(0, 0.2, 0), c + Vector3(0, 0.9, 0), 0.5, 0.42, P.FIELD, 30, K.mass(-0.4, 1.2), 9, null, null, 0.3)
	K.cyl(b, c + Vector3(0, 0.9, 0), c + Vector3(0, 2.1, 0), 0.4, 0.3, clay, 31, K.mass(0.2, 3.0), 9, null, null, 0.3)
	K.cyl(b, c + Vector3(0, 2.1, 0), c + Vector3(0, 2.8, 0), 0.3, 0.25, P.BRICK, 32, K.mass(0.2, 3.0), 9, null, null, 0.3)
	for y: float in [0.86, 2.06, 2.7]:
		var r := lerpf(0.47, 0.29, y / 2.8)
		K.cyl(b, c + Vector3(0, y, 0), c + Vector3(0, y + 0.1, 0), r, r, P.BRICK, 33, K.mass(0.2, 3.0), 9, null, K.HOLE if y > 2.5 else P.BRICK[3])
	b.vent(c + Vector3(0, 2.84, 0), "coal")
	K.block(b, Transform3D(Basis(), Vector3(0.78, 0.5, -0.98)), Vector3(0.3, 0.3, 0.4), clay, 36, m)
	# two pairs of bellows and the wheel in its channel
	P.turned(b, Vector3(1.94, 0, -0.98), PI, func() -> void: T.bellows(b, 40))
	P.turned(b, Vector3(1.94, 0, -0.5), PI, func() -> void: T.bellows(b, 46))
	P.basin(b, Vector3(1.94, 0, 0.42), Vector2(0.6, 1.16), 0.16, 50)
	T.wheel(b, Vector3(1.94, 0.6, 0.42), Vector3.RIGHT, 0.5, 0.12, 52, true)
	for x: float in [1.7, 2.18]:
		K.beam(b, Vector3(x, 0, 0.42), Vector3(x, 0.66, 0.42), 0.12, K.WOOD, 70)
	# the bays
	for x: float in [-2.24, -1.62, -1.0]:
		K.block(b, Transform3D(Basis(), Vector3(x, 0, 0.62)), Vector3(0.08, 0.42, 0.86), K.WOOD, 72)
	K.block(b, Transform3D(Basis(), Vector3(-1.62, 0, 0.22)), Vector3(1.3, 0.46, 0.08), K.WOOD, 73)
	K.lump(b, Vector3(-1.93, 0, 0.62), Vector3(0.28, 0.36, 0.36), T.ORE, 74, null, 8, 3)
	K.lump(b, Vector3(-1.31, 0, 0.62), Vector3(0.28, 0.34, 0.36), T.COAL, 75, null, 8, 3)
	# the casting floor: hides of copper, two still hot
	T.patch(b, Vector3(0.42, 0, 0.72), 1.02, 0.66, K.EARTH[3], Surf.SAND, 76)
	for i in 6:
		_hide(b, Vector3(-0.22 + (i % 3) * 0.6, 0.02, 0.5 + (i / 3) * 0.5), 0.1 * (K.rnd(i, 3) - 0.5), K.GLOW if i in [1, 2] else [Color("7a3a26"), Color("9a4e30"), Color("b8643c"), Color("cc7c4e"), Color("dc9668")], 78 + i)
	for i in 4:
		_hide(b, Vector3(-2.0, 0.0 + i * 0.09, 1.34), 0.06 * (i % 2), [Color("7a3a26"), Color("9a4e30"), Color("b8643c"), Color("cc7c4e"), Color("dc9668")], 86 + i)
	T.vat(b, Vector3(-0.72, 0, 1.3), 0.18, 0.28, K.WOOD, P.WATER[1], 92, 8)
	K.beam(b, Vector3(-0.66, 0.02, 0.2), Vector3(0.1, 0.05, 0.12), 0.05, K.METAL, 94)
	K.heap(b, Vector3(1.22, 0, 1.24), 0.26, 0.2, T.COAL, 95)
	# (user, 2026-12-25: "the next set of ... buildings") molten copper runs out of two mouths, a roof over the bays, tongs
	# and ladles on a rail, bricks and sacks, a ladder up to the domes
	for x: float in [-0.42, 0.36]:
		P.panel(b, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x, 0.02, -0.3)), -0.075, 0.075, -0.56, 0.12, 0.0, K.EARTH[1], Surf.SAND)
		P.panel(b, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x, 0.03, -0.3)), -0.035, 0.035, -0.54, 0.12, 0.0, K.GLOW[3])
	P.lean(b, -2.34, -0.9, 0.12, 0.86, 1.02, 0.78, 200, K.BARK, 4)
	for x: float in [-2.26, -0.98]:
		K.beam(b, Vector3(x, 0, 0.8), Vector3(x, 0.78, 0.8), 0.08, K.WOOD, 206)
		K.beam(b, Vector3(x, 0, 0.2), Vector3(x, 0.98, 0.2), 0.08, K.WOOD, 207)
	for i in 3:
		for k in 3:
			K.block(b, Transform3D(Basis(), Vector3(-2.2 + k * 0.17, i * 0.08, -0.22 - 0.02 * (i % 2))), Vector3(0.155, 0.075, 0.26), P.BRICK, 210 + i * 3 + k)
	K.lump(b, Vector3(-1.52, 0.0, 1.34), Vector3(0.13, 0.2, 0.12), K.SACK, 222, null, 7, 2)
	for x: float in [0.9, 1.5]:
		K.beam(b, Vector3(x, 0, -0.1), Vector3(x, 0.7, -0.1), 0.065, K.WOOD, 224)
	K.beam(b, Vector3(0.84, 0.68, -0.1), Vector3(1.56, 0.68, -0.1), 0.06, K.WOOD, 226)
	for i in 4:
		K.beam(b, Vector3(0.98 + i * 0.15, 0.68, -0.07), Vector3(0.98 + i * 0.15, 0.26, -0.05), 0.045, K.METAL, 227 + i)
		if i % 2:
			K.lump(b, Vector3(0.98 + i * 0.15, 0.16, -0.05), Vector3(0.07, 0.12, 0.07), K.METAL, 231 + i, null, 7, 2)
	P.ladder(b, Vector3(-1.74, 0, -0.62), Vector3(-1.62, 1.02, -0.86), 236, 5)
	b.spot = Vector3(0.06, 0, 0.1)


## An ingot like an ox hide: a slab whose four corners are drawn out.
static func _hide(b: Models.Builder, at: Vector3, yaw: float, ramp: Array, salt: int) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	K.block(b, xf, Vector3(0.3, 0.08, 0.2), ramp, salt, K.mass(at.y - 0.15, at.y + 0.1))
	for x in [-1.0, 1.0]:
		K.block(b, xf.translated_local(Vector3(x * 0.17, 0, 0)), Vector3(0.11, 0.08, 0.34), ramp, salt + 1, K.mass(at.y - 0.15, at.y + 0.1))
