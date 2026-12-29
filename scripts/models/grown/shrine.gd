extends RefCounted
## The shrine, 3x2: a pagoda of three green roofs stands off the middle; the way to it comes in through a red gate at the
## front left and bends past the great bronze burner. A bell hangs in a pavilion at the right front, an old pine leans
## over the back.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const BRONZE := [Color("3c4a40"), Color("50604e"), Color("66765a"), Color("7e8c66"), Color("98a274")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_pagoda(b, Vector3(0.42, 0, -0.36))
	_gate(b)
	_bell(b, Vector3(1.76, 0, 0.72))
	_burner(b, Vector3(0.0, 0, 1.06))
	for q: Array in [[-1.72, 0.3], [-1.08, 0.12], [-0.7, 0.62]]:  # the way in, flag by flag
		K.block(b, Transform3D(Basis(Vector3.UP, q[1]), Vector3(q[0], -0.1, q[1])), Vector3(0.42, 0.13, 0.32), E.PLINTH, int(q[0] * 9), K.mass(-0.3, 0.1))
	for x: float in [-0.44, 1.16]:  # two lions
		_lion(b, Vector3(x, 0, 0.72), int(x * 10))
	E.stone_lantern(b, Vector3(-0.9, 0, -0.5), 200)
	E.stone_lantern(b, Vector3(-2.16, 0, -0.1), 204)
	E.tree(b, Vector3(-1.72, 0, -0.98), 2.0, "pine")
	E.tree(b, Vector3(2.02, 0, -1.02), 1.25, "almond")
	K.rock(b, Vector3(-1.12, 0, -1.2), Vector3(0.24, 0.3, 0.18), 210, E.PLINTH)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for q: Array in [[-1.46, 0.0], [2.2, -0.2], [-0.9, 1.42]]:
		E.stone_lantern(b, Vector3(q[0], 0, q[1]), 500 + int(q[0] * 9))
	for i in 3:  # rice cakes, fruit and flowers before the hall
		P.basket(b, Vector3(-1.4 + i * 0.26, 0, 0.42), 0.1, [P.WHITE, P.OCHRE, P.FLOWER][i], 530 + i * 4)
	b.spot = Vector3(0.44, 0, 1.24)


static func _pagoda(b: Models.Builder, c: Vector3) -> void:
	K.block(b, Transform3D(Basis(), c - Vector3(0, 0.3, 0)), Vector3(2.0, 0.52, 1.9), E.PLINTH, 1, K.mass(-0.2, 0.4))
	P.stairs(b, c + Vector3(0, 0, 1.16), Vector3(0, 0, -1), 0.24, 0.22, 0.5, 2, 5, E.PLINTH)
	var y := 0.22
	for k in 3:
		var r: float = [0.7, 0.52, 0.36][k]
		var h: float = [0.72, 0.54, 0.44][k]
		var s := E.hall(b, c.x - r, c.x + r, c.z - r, c.z + r, y + h, 10 + k * 40, y + (0.1 if k == 0 else 0.0), E.LIME if k == 0 else E.LACQUER)
		if k == 0:
			E.doors(b, s[0][0], r, y, 0.4, 0.5)
		for i in 2:
			E.lattice(b, s[0][0], r + (i * 2 - 1) * r * [0.66, 0.45, 0.42][k], y + h * 0.28, r * 0.42, h * 0.36, k + i)
		y += h
		if k < 2:
			E.skirt(b, c + Vector3(0, y, 0), Vector2(r + 0.36, r + 0.34), Vector2(r - 0.16, r - 0.16), 0.3, 14 + k * 40, 0.17)
			y += 0.24
		else:
			E.roof(b, c + Vector3(0, y, 0), Vector2(r + 0.32, r + 0.3), Vector2.ZERO, 0.5, 1.5, 0.17, 0.07, E.JADE, Surf.TILES, 130, 4, 3)
			y += 0.48
	K.cyl(b, c + Vector3(0, y - 0.06, 0), c + Vector3(0, y + 0.44, 0), 0.05, 0.03, E.GOLD, 140, null, 5, null, E.GOLD[3])
	for i in 3:
		K.cyl(b, c + Vector3(0, y + i * 0.13, 0), c + Vector3(0, y + 0.06 + i * 0.13, 0), 0.12 - i * 0.025, 0.12 - i * 0.025, E.GOLD, 141 + i, null, 6, E.GOLD[1], E.GOLD[4])


static func _gate(b: Models.Builder) -> void:
	P.turned(b, Vector3(-1.7, 0, 1.02), -0.2, func() -> void:
		for x: float in [-0.44, 0.44]:
			K.block(b, Transform3D(Basis(), Vector3(x, -0.1, 0)), Vector3(0.24, 0.22, 0.24), E.PLINTH, 150)
			E.post(b, Vector3(x, 0.1, 0), 1.3, 151, 0.13)
		K.beam(b, Vector3(-0.62, 0.96, 0), Vector3(0.62, 0.96, 0), 0.09, E.LACQUER, 152)
		K.beam(b, Vector3(-0.6, 1.24, 0), Vector3(0.6, 1.24, 0), 0.12, E.LACQUER, 153)
		P.panel(b, Transform3D(Basis(), Vector3(-0.15, 0, 0.05)), 0.0, 0.3, 1.0, 1.2, 0.02, E.GOLD[3], Surf.PLASTER)
		E.glazed(b, -0.52, 0.52, -0.08, 0.08, 1.34, 0.28, 154, 0.12, 0.16, 0.12))


static func _bell(b: Models.Builder, c: Vector3) -> void:
	K.block(b, Transform3D(Basis(), c - Vector3(0, 0.2, 0)), Vector3(0.94, 0.32, 0.94), E.PLINTH, 160, K.mass(-0.2, 0.3))
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.34, 0.34]:
			E.post(b, c + Vector3(x, 0.1, z), 0.84, 161, 0.09)
	E.glazed(b, c.x - 0.34, c.x + 0.34, c.z - 0.34, c.z + 0.34, 0.94, 0.44, 162, 0.56, 0.2, 0.14)
	K.cyl(b, c + Vector3(0, 0.36, 0), c + Vector3(0, 0.7, 0), 0.22, 0.15, BRONZE, 170, null, 8, K.HOLE, BRONZE[3])
	K.beam(b, c + Vector3(-0.42, 0.5, 0.0), c + Vector3(-0.24, 0.5, 0.0), 0.08, K.WOOD, 171)


static func _burner(b: Models.Builder, c: Vector3) -> void:
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		K.beam(b, c + Vector3(cos(a) * 0.2, 0, sin(a) * 0.2), c + Vector3(cos(a) * 0.17, 0.2, sin(a) * 0.17), 0.08, BRONZE, 180)
	K.cyl(b, c + Vector3(0, 0.16, 0), c + Vector3(0, 0.4, 0), 0.19, 0.29, BRONZE, 181, null, 9, null, K.EARTH[2])
	for i in 5:
		K.beam(b, c + Vector3(-0.14 + i * 0.07, 0.38, 0.04 * (i % 2)), c + Vector3(-0.14 + i * 0.07, 0.56, 0.04 * (i % 2)), 0.045, E.LACQUER, 182 + i)
	b.vent(c + Vector3(0, 0.56, 0), "hearth")


static func _lion(b: Models.Builder, at: Vector3, salt: int) -> void:
	K.block(b, Transform3D(Basis(), at), Vector3(0.28, 0.16, 0.34), E.PLINTH, salt)
	var m := K.mass(0.0, 0.6)
	K.lump(b, at + Vector3(0, 0.16, -0.05), Vector3(0.12, 0.24, 0.14), E.PLINTH, salt + 1, m, 6, 2)
	K.lump(b, at + Vector3(0, 0.32, 0.08), Vector3(0.13, 0.17, 0.12), E.PLINTH, salt + 2, m, 6, 2)
	K.beam(b, at + Vector3(0, 0.16, 0.12), at + Vector3(0, 0.3, 0.1), 0.1, E.PLINTH, salt + 3, m)
