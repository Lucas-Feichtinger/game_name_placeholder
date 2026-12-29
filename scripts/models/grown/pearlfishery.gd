extends RefCounted
## The pearl fishery, 2x2, its front row on the water. A green pavilion stands on tall legs right over the waterline; from it
## a crooked jetty leads out to a raft, where a diver with a rope round his waist is going down. On the shore side the
## oysters are opened on a low table, and their shells have grown into a shining hill.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const NACRE := [Color("9c96a0"), Color("bcb6bc"), Color("d2ccd0"), Color("e0dcde"), Color("eae6e4")]
const SHELL := [Color("5e5a60"), Color("7a747a"), Color("989096"), Color("b4acb0"), Color("ccc6c8")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_pavilion(b)
	_raft(b)
	# the hill of shells and what grows out of it
	K.heap(b, Vector3(-1.08, 0, -1.06), 0.48, 0.52, SHELL, 60)
	for i in 9:
		var a := i * 2.4
		var r := 0.08 + 0.042 * i
		K.lump(b, Vector3(-1.08 + cos(a) * r, 0.5 - r * 0.86, -1.06 + sin(a) * r * 0.9), Vector3(0.1, 0.06, 0.09), NACRE, 62 + i, null, 6, 1)
	P.turned(b, Vector3(1.0, 0, -1.08), -0.16, func() -> void: T.table(b, 0.8, 0.42, 0.26, 80))
	for i in 3:  # pearls sorted by size, on dark cloth
		var at := Vector3(0.76 + i * 0.25, 0.27, -1.1 - i * 0.03)
		K.cyl(b, at, at + Vector3(0, 0.08, 0), 0.07, 0.11, E.LACQUER, 84 + i, null, 7, null, K.HOLE)
		for k in 3:
			K.lump(b, at + Vector3(cos(k * 2.1) * 0.04, 0.07, sin(k * 2.1) * 0.04), Vector3(0.045, 0.07, 0.045), [Color("c8c2c4"), Color("d8d2d2"), Color("e4e0de"), Color("eae8e6"), Color("eae8e6")], 88 + i * 3 + k, null, 5, 1)
	P.basket(b, Vector3(1.34, 0, -0.62), 0.17, SHELL, 100)
	P.basket(b, Vector3(0.36, 0, -1.26), 0.16, SHELL, 102)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(-1.2, 0, 0.98), 0.15, P.WHITE, 500)
	P.basket(b, Vector3(-0.88, 0, 1.16), 0.14, T.PURPLE, 504)
	E.jar(b, Vector3(1.3, 0, 0.16), 0.56, E.JADE, null, 512)
	T.cat(b, Vector3(-1.36, 0, 1.36), 0.4, P.OCHRE, 520)
	b.spot = Vector3(0.9, 0, -0.62)


static func _pavilion(b: Models.Builder) -> void:
	var y := 0.44
	for x: float in [-0.98, -0.42, 0.14]:
		for z: float in [-0.5, 0.42]:
			K.cyl(b, Vector3(x, -1.3, z), Vector3(x, y, z), 0.075, 0.065, K.BARK, 1, K.mass(-0.6, 0.7), 6)
	K.block(b, Transform3D(Basis(), Vector3(-0.42, y - 0.08, -0.04)), Vector3(1.4, 0.1, 1.16), K.WOOD, 4, K.mass(-0.3, 0.7))
	for x: float in [-0.98, 0.14]:
		for z: float in [-0.44, 0.4]:
			E.post(b, Vector3(x, y, z), 0.8, 6, 0.09)
	E.glazed(b, -0.98, 0.14, -0.44, 0.4, y + 0.82, 0.54, 10, 0.42, 0.22, 0.16)
	K.beam(b, Vector3(-1.04, y + 0.28, 0.48), Vector3(0.2, y + 0.28, 0.48), 0.05, E.LACQUER, 40)
	K.beam(b, Vector3(-1.04, y + 0.28, -0.44), Vector3(-1.04, y + 0.28, 0.48), 0.05, E.LACQUER, 41)
	P.panel(b, Transform3D(Basis(), Vector3(-0.98, 0, -0.42)), 0.0, 1.12, y, y + 0.7, 0.0, E.LIME[2], Surf.PLASTER)
	P.basket(b, Vector3(-0.72, y + 0.02, 0.1), 0.15, SHELL, 44)
	E.lantern(b, Vector3(0.14, y + 0.76, 0.5), 46)
	P.stairs(b, Vector3(-0.42, 0, -0.92), Vector3(0, 0, 1), 0.38, y - 0.04, 0.5, 3, 48, K.WOOD)


## Jetty, raft and diver.
static func _raft(b: Models.Builder) -> void:
	for q: Array in [[Vector3(0.44, 0, 0.36), 0.0], [Vector3(0.62, 0, 0.72), 0.5]]:
		K.block(b, Transform3D(Basis(Vector3.UP, q[1]), q[0] + Vector3(0, 0.02, 0)), Vector3(0.5, 0.07, 0.44), P.DECK, 110, K.mass(-0.3, 0.3))
		K.cyl(b, q[0] + Vector3(0.2, -1.2, 0.1), q[0] + Vector3(0.2, 0.24, 0.1), 0.06, 0.055, K.BARK, 112, null, 6, null, K.WOOD[3])
	for i in 6:
		E.cane(b, Vector3(0.36 + i * 0.17, 0.02, 0.94), Vector3(0.36 + i * 0.17, 0.02, 1.52), 0.08, E.DRY if i % 2 else E.RAW, 114 + i, 2, K.mass(-0.2, 0.3))
	K.beam(b, Vector3(0.3, 0.1, 1.06), Vector3(1.28, 0.1, 1.06), 0.05, P.ROPE, 122)
	K.beam(b, Vector3(0.3, 0.1, 1.4), Vector3(1.28, 0.1, 1.4), 0.05, P.ROPE, 123)
	P.turned(b, Vector3(1.0, 0.1, 1.2), -1.2, func() -> void:
		E.person(b, E.SILK[1], [Vector3(-0.05, 0.3, 0.22), Vector3(0.05, 0.3, 0.22)], 126))
	P.rope(b, Vector3(0.78, 0.38, 1.12), Vector3(-0.06, 0.0, 1.2), 0.04, 132, 3)
	# the diver: head and arms still over the water
	K.lump(b, Vector3(-0.2, 0.0, 1.2), Vector3(0.07, 0.13, 0.07), [Color("9c6a4a"), Color("b98058"), Color("cc946a"), Color("dba67c"), Color("e4b68e")], 134, null, 6, 2)
	K.lump(b, Vector3(-0.2, 0.07, 1.19), Vector3(0.075, 0.075, 0.07), K.BARK, 135, null, 6, 1)
	for k in 8:
		var a := k * TAU / 8.0
		K.beam(b, Vector3(-0.2 + cos(a) * 0.24, 0.0, 1.2 + sin(a) * 0.16), Vector3(-0.2 + cos(a + 0.6) * 0.24, 0.0, 1.2 + sin(a + 0.6) * 0.16), 0.035, P.WHITE, 136)
	E.tray(b, Vector3(0.52, 0.1, 1.24), 0.15, SHELL[2], 140)
