extends RefCounted
## The fishery, 2x2: its back row on the shore, its front row on the water. A small white hut with a tile roof and a
## blue door, beside it a tall rack where the catch dries in the sun. From the shore a timber deck on piles with a net
## hung up to dry, wicker traps, a basket of fish and rope: Greek fishermen worked with nets and traps, stones for
## weights. The game adds the boat right of the deck (BOAT).

const T := preload("res://scripts/grown_things.gd")
const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")

const BOAT := Vector3(1.05, 0, 0.8)
const FISH := [Color("7c8c94"), Color("94a2a6"), Color("a8b4b6"), Color("b6c0c0"), Color("c2cac8")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	P.turned(b, Vector3(-0.78, 0, -0.9), 0.12, func() -> void: _hut(b))
	P.turned(b, Vector3(0.78, 0, -0.85), -0.2, func() -> void: _rack(b))
	_deck(b)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(0.86, 0, 0.4), 0.16, T.TIN, 500)
	P.basket(b, Vector3(1.2, 0, 0.3), 0.14, T.TIN, 504)
	T.cat(b, Vector3(0.62, 0, 0.62), 0.6, P.OCHRE, 508)
	K.lump(b, Vector3(1.16, 0, 0.86), Vector3(0.34, 0.2, 0.26), P.NET, 512, null, 9, 3)
	for i in 4:
		K.block(b, Transform3D(Basis(), Vector3(0.94 + i * 0.14, 0.13 + 0.05 * (i % 2), 0.98)), Vector3(0.07, 0.08, 0.07), [K.RED, P.WHITE][i % 2], 513 + i)
	P.barrel(b, Vector3(1.32, 0, 1.36), 518)
	P.coil(b, Vector3(0.84, 0, 1.36), 0.17, 522)
	b.spot = Vector3(-0.35, 0.03, 0.55)  # on the deck


static func _hut(b: Models.Builder) -> void:
	var h := 0.92
	var m := K.mass(-0.3, 1.2)
	var s: Array = P.room(b, -0.62, 0.62, -0.42, 0.42, 0.0, h, m, 10)
	P.gable(b, -0.62, 0.62, -0.42, 0.42, h, 0.4, "x", 30)
	P.door(b, s[0][0], 0.86, 0.32, 0.64, 40, P.BLUE)
	P.window(b, s[0][0], 0.34, 0.4, 0.22, 0.26, false, 1)
	P.window(b, s[2][0], 0.42, 0.42, 0.2, 0.24, true, 2)
	P.window(b, s[1][0], 0.6, 0.42, 0.2, 0.24, true, 3)
	for i in 3:  # oars leaning on the corner
		K.beam(b, Vector3(-0.5 + i * 0.09, 0, 0.6), Vector3(-0.56 + i * 0.07, 1.05, 0.46), 0.05, K.WOOD, 45 + i)


## Two frames and three poles between them, fish hanging in rows, tails down.
static func _rack(b: Models.Builder) -> void:
	var m := K.mass(-0.3, 1.2)
	for x: float in [-0.52, 0.52]:
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(x, -0.1, s * 0.3), Vector3(x, 1.12, s * 0.02), 0.075, K.WOOD, 60, m)
	for r: Array in [[1.08, 0.0], [0.66, 0.16]]:
		K.beam(b, Vector3(-0.62, r[0], r[1]), Vector3(0.62, r[0], r[1]), 0.065, K.WOOD, 62, m)
		for i in 6:
			var at := Vector3(-0.42 + i * 0.168, r[0] - 0.05, r[1] + 0.05)
			var l := 0.24 + K.rnd(i, 63) * 0.06
			P.face(b, [at + Vector3(-0.05, 0, 0), at + Vector3(0.05, 0, 0), at + Vector3(0.055, -l * 0.6, 0.02), at + Vector3(-0.055, -l * 0.6, 0.02)], FISH[2 + i % 3], Vector3.BACK, PixelArt.Surf.PLAIN)
			P.face(b, [at + Vector3(-0.055, -l * 0.6, 0.02), at + Vector3(0.055, -l * 0.6, 0.02), at + Vector3(0.0, -l, 0.02)], FISH[0], Vector3.BACK, PixelArt.Surf.PLAIN)
	P.barrel(b, Vector3(-0.2, 0, 0.62), 70)  # brine
	P.basket(b, Vector3(0.28, 0, 0.6), 0.17, FISH, 75)


static func _deck(b: Models.Builder) -> void:
	var y := 0.03
	P.deck(b, -1.42, 0.22, -0.18, 1.46, y, 100, [[-1.4, 0.5, 0.3], [-1.4, 1.38, 0.42], [0.2, 0.5, 0.0], [0.2, 1.38, 0.42]])
	P.rope(b, Vector3(-1.4, y + 0.18, 0.5), Vector3(-1.4, y + 0.3, 1.38), 0.12, 130)
	# the net on its rail
	for x: float in [-1.2, -0.42]:
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(x, y, 0.95 + s * 0.17), Vector3(x, y + 0.84, 0.95), 0.07, K.WOOD, 135, K.mass(-0.4, 1.0))
	K.beam(b, Vector3(-1.3, y + 0.84, 0.95), Vector3(-0.32, y + 0.84, 0.95), 0.08, K.WOOD, 137, K.mass(0, 0.9))
	P.net(b, -1.16, -0.46, y + 0.86, 0.95, 0.66, 140)
	# wicker traps, a coil, fish
	for i in 3:
		var at := Vector3(-0.16 + (i % 2) * 0.26 - (0.12 if i == 2 else 0.0), y + (0.24 if i == 2 else 0.0), 1.2 - (0.02 if i == 2 else 0.0))
		K.cyl(b, at, at + Vector3(0, 0.24, 0), 0.13, 0.11, K.THATCH, 150 + i, K.mass(-0.2, 0.7), 7, null, K.HOLE, 0.5)
	P.coil(b, Vector3(0.0, y, 0.72), 0.17, 160)
	P.basket(b, Vector3(-1.15, y, 0.3), 0.16, FISH, 165)
