extends RefCounted
## The toolsmith, 2x2: a roof on stout posts with the forge in its very middle and no walls to the street, so the whole
## work is seen; tools hang in a row along the eave all the way round, and what is for sale leans on racks outside.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.5)
	var x0 := -1.2
	var x1 := 0.86
	var z0 := -1.36
	var z1 := 0.12
	P.panel(b, Transform3D(Basis(), Vector3(x0, 0, z0 + 0.12)), 0.0, x1 - x0, -0.3, 1.16, 0.0, P.FIELD[1], Surf.ROCK)
	K.block(b, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, -0.2, z0 + 0.05)), Vector3(x1 - x0, 1.36, 0.14), P.FIELD, 10, m)
	for x: float in [x0, -0.17, x1]:
		K.beam(b, Vector3(x, -0.1, z1), Vector3(x, 1.12, z1), 0.13, K.WOOD, 12, m)
	for x: float in [x0, x1]:
		K.beam(b, Vector3(x, -0.1, -0.62), Vector3(x, 1.12, -0.62), 0.13, K.WOOD, 13, m)
		K.beam(b, Vector3(x, 1.14, z0), Vector3(x, 1.14, z1), 0.1, K.WOOD, 14, m)
	K.beam(b, Vector3(x0 - 0.1, 1.14, z1), Vector3(x1 + 0.1, 1.14, z1), 0.11, K.WOOD, 15, m)
	P.hip(b, x0, x1, z0, z1, 1.2, 0.62, 16, 0.18, 4)
	P.face(b, [Vector3(x0, 1.18, z0), Vector3(x1, 1.18, z0), Vector3(x1, 1.18, z1), Vector3(x0, 1.18, z1)], K.WOOD[0], Vector3.DOWN)
	# the forge under its hood, the chimney through the roof
	var c := Vector3(-0.2, 0, -0.82)
	K.block(b, Transform3D(Basis(), c), Vector3(0.74, 0.42, 0.56), P.BRICK, 30)
	K.lump(b, c + Vector3(0, 0.42, 0.06), Vector3(0.26, 0.12, 0.18), K.GLOW, 31, null, 8, 1)
	K.cyl(b, c + Vector3(0, 0.76, -0.06), c + Vector3(0, 1.2, -0.06), 0.42, 0.2, P.WHITE, 32, m, 4, null, null)
	K.block(b, Transform3D(Basis(), c + Vector3(0, 1.3, -0.06)), Vector3(0.36, 0.94, 0.36), P.WHITE, 33, K.mass(0.8, 2.4))
	K.block(b, Transform3D(Basis(), c + Vector3(0, 2.24, -0.06)), Vector3(0.44, 0.08, 0.44), P.BRICK, 34)
	P.face(b, [c + Vector3(-0.13, 2.33, -0.19), c + Vector3(0.13, 2.33, -0.19), c + Vector3(0.13, 2.33, 0.07), c + Vector3(-0.13, 2.33, 0.07)], K.HOLE, Vector3.UP)
	b.vent(c + Vector3(0, 2.34, -0.06), "coal")
	P.turned(b, Vector3(-0.88, 0, -0.84), 0.0, func() -> void: T.bellows(b, 36))
	T.anvil(b, Vector3(0.24, 0, -0.2), 40)
	T.vat(b, Vector3(0.6, 0, -0.62), 0.17, 0.3, K.WOOD, P.WATER[1], 44, 8)
	# tools along the eave
	for i in 7:
		var at := Vector3(lerpf(x0 + 0.2, x1 - 0.14, i / 6.0), 1.06, z1 + 0.09)
		_hanging(b, at, i % 4, 50 + i)
	# outside: the sale, a grindstone, a wheel to mend
	P.turned(b, Vector3(-0.74, 0, 0.86), 0.12, func() -> void:
		for x: float in [-0.5, 0.5]:
			K.beam(b, Vector3(x, 0, 0), Vector3(x, 0.72, -0.1), 0.07, K.WOOD, 60)
		K.beam(b, Vector3(-0.56, 0.66, -0.09), Vector3(0.56, 0.66, -0.09), 0.07, K.WOOD, 61)
		for i in 4:
			K.tool(b, Vector3(-0.36 + i * 0.24, 0.02, 0.2), Vector3(-0.36 + i * 0.24, 0.72, 0.0), "axe", 62 + i))
	K.cyl(b, Vector3(0.36, 0.42, 0.86), Vector3(0.48, 0.42, 0.86), 0.26, 0.26, K.STONE, 70, null, 10, K.STONE[4], K.STONE[4])
	for z: float in [0.68, 1.04]:
		K.beam(b, Vector3(0.42, 0, z), Vector3(0.42, 0.46, 0.86), 0.07, K.WOOD, 71)
	K.block(b, Transform3D(Basis(), Vector3(0.42, 0, 0.86)), Vector3(0.24, 0.14, 0.44), K.WOOD, 72)
	T.wheel(b, Vector3(1.28, 0.4, -0.3), Vector3(1, 0.3, 0).normalized(), 0.36, 0.08, 74)
	P.basket(b, Vector3(1.22, 0, 0.46), 0.18, T.COAL, 96)
	P.crate(b, Vector3(1.14, 0, 1.08), 0.32, 0.2, 97)
	for i in 3:
		K.beam(b, Vector3(1.02 + i * 0.11, 0.36, 0.96), Vector3(1.04 + i * 0.1, 0.36, 1.24), 0.07, K.METAL, 99 + i)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.cat(b, Vector3(-0.3, 0, 1.36), 1.2, T.TIN, 500)
	for i in 3:  # hoes and picks for sale
		K.beam(b, Vector3(-1.4 + i * 0.3, 0.03, 1.4), Vector3(-1.24 + i * 0.3, 0.03, 1.18) + Vector3(0, 0, 0.0), 0.05, K.WOOD, 504 + i)
		K.block(b, Transform3D(Basis(Vector3.UP, 0.9), Vector3(-1.22 + i * 0.3, 0.0, 1.16)), Vector3(0.05, 0.07, 0.2), T.BRONZE, 508 + i)
	P.barrel(b, Vector3(1.42, 0, -1.0), 514)
	b.spot = Vector3(0.02, 0, 0.38)


## One tool on its peg: a hammer, a sickle, tongs, a spade.
static func _hanging(b: Models.Builder, at: Vector3, kind: int, salt: int) -> void:
	var steel := [K.METAL[1], K.METAL[2], K.METAL[3], K.METAL[4], K.METAL[4]]
	match kind:
		0:
			K.beam(b, at, at - Vector3(0, 0.3, 0), 0.045, K.WOOD, salt)
			K.block(b, Transform3D(Basis(), at - Vector3(0, 0.36, 0)), Vector3(0.18, 0.09, 0.08), steel, salt + 1)
		1:
			K.beam(b, at, at - Vector3(0, 0.14, 0), 0.05, K.WOOD, salt)
			K.beam(b, at - Vector3(0, 0.14, 0), at - Vector3(0.1, 0.28, 0), 0.05, steel, salt + 1)
			K.beam(b, at - Vector3(0.1, 0.28, 0), at - Vector3(-0.03, 0.4, 0), 0.05, steel, salt + 1)
		2:
			for s in [-1.0, 1.0]:
				K.beam(b, at + Vector3(s * 0.06, 0, 0), at + Vector3(-s * 0.03, -0.38, 0), 0.045, steel, salt)
		_:
			K.beam(b, at, at - Vector3(0, 0.22, 0), 0.045, K.WOOD, salt)
			K.block(b, Transform3D(Basis(), at - Vector3(0, 0.42, 0)), Vector3(0.15, 0.2, 0.045), steel, salt + 1)
