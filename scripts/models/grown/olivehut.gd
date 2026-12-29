extends RefCounted
## The olive grove's farm, 2x2 (references/game-feel.jpg for the tree). Laid in a loose ring, like the woodcutter camp:
## a big old olive tree with cloths spread under it, a ladder and the long sticks the olives are beaten down with; a
## small store of field stone; the crushing basin with its two stones on a pole; the press, a long beam that weights of
## stone pull down on a stack of filled baskets, the oil running into a jar.

const T := preload("res://scripts/grown_things.gd")
const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const Trees := preload("res://scripts/trees.gd")

const OLIVES := [Color("3c3346"), Color("4a3f50"), Color("57504c"), Color("66683f"), Color("7a7c4a")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	P.turned(b, Vector3(-0.85, 0, -0.95), 0.18, func() -> void: _store(b))
	_tree(b, Vector3(0.52, 0, -0.72))
	P.turned(b, Vector3(-0.9, 0, 0.8), 0.3, func() -> void: _mill(b))
	P.turned(b, Vector3(0.74, 0, 1.04), -0.12, func() -> void: _press(b))
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(1.2, 0, -0.1), 0.16, T.TURF, 500)
	P.basket(b, Vector3(1.42, 0, 0.28), 0.14, T.PURPLE, 504)
	P.basket(b, Vector3(-0.9, 0, -0.1), 0.13, T.TURF, 508)
	P.turned(b, Vector3(1.22, 0, -1.2), 0.6, func() -> void: T.sheep(b, T.GOAT, true, 512))
	b.spot = Vector3(0.1, 0, 0.05)  # under the tree


static func _store(b: Models.Builder) -> void:
	var m := K.mass(-0.3, 1.2)
	for s: Array in P.sides(-0.55, 0.55, -0.42, 0.42):
		var n := 3
		for i in n:
			P.panel(b, s[0], s[1] * i / n, s[1] * (i + 1) / n, -0.3, 0.82, 0.0, K.shade(P.FIELD, m, 0.45, 0.0, 10 + i, 0.3), PixelArt.Surf.ROCK)
	P.gable(b, -0.55, 0.55, -0.42, 0.42, 0.82, 0.36, "x", 20, P.FIELD)
	var f: Transform3D = P.sides(-0.55, 0.55, -0.42, 0.42)[0][0]
	P.door(b, f, 0.42, 0.34, 0.62, 30, K.WOOD, true)
	for i in 3:
		P.amphora(b, Vector3(0.14 + i * 0.2, 0, 0.56 + (i % 2) * 0.05), Vector3(0, 1, -0.16).normalized(), 40 + i * 5)


static func _tree(b: Models.Builder, at: Vector3) -> void:
	# the cloths, olives lying on them
	for q: Array in [[Vector3(-0.72, 0.02, 0.62), Vector3(0.42, 0.02, 0.8), Vector3(0.6, 0.02, -0.1), Vector3(-0.6, 0.02, -0.2)], [Vector3(-0.1, 0.03, 0.4), Vector3(0.82, 0.03, 0.3), Vector3(0.78, 0.03, -0.5), Vector3(-0.05, 0.03, -0.6)]]:
		P.face(b, [at + q[0], at + q[1], at + q[2], at + q[3]], P.WHITE[3], Vector3.UP, PixelArt.Surf.PLASTER)
	for i in 14:
		var a := K.rnd(i, 50) * TAU
		var r := 0.3 + K.rnd(i, 51) * 0.4
		K.block(b, Transform3D(Basis(Vector3.UP, a), at + Vector3(cos(a) * r - 0.05, 0.03, sin(a) * r * 0.7 + 0.22)), Vector3(0.09, 0.05, 0.07), OLIVES, 52 + i)
	Trees.into(b, "olive", 0, at, 1.95)
	P.ladder(b, at + Vector3(-0.62, 0, 0.42), at + Vector3(-0.2, 1.25, 0.1), 60, 6)
	K.beam(b, at + Vector3(0.62, 0, 0.62), at + Vector3(0.28, 1.5, 0.25), 0.045, K.WOOD, 65)  # a stick left leaning
	P.basket(b, at + Vector3(-0.85, 0, 0.5), 0.17, OLIVES, 67)


## The crushing basin: a round trough of stone, two half-round stones running in it on a pole.
static func _mill(b: Models.Builder) -> void:
	var m := K.mass(-0.3, 0.8)
	K.drum(b, Vector3.ZERO, 0.46, 0.5, 0.34, P.FIELD, 80, P.FIELD[4], 11, m)
	K.face_round(b, Vector3(0, 0.345, 0), Vector3.UP, 0.4, OLIVES[2], 81, 11)
	K.drum(b, Vector3(0, 0.3, 0), 0.13, 0.11, 0.24, P.FIELD, 82, P.FIELD[3], 7, m)
	for s in [-1.0, 1.0]:
		K.cyl(b, Vector3(s * 0.17, 0.5, 0), Vector3(s * 0.33, 0.5, 0), 0.2, 0.15, P.FIELD, 84, K.mass(0, 0.8), 9, P.FIELD[2], P.FIELD[3])
	K.beam(b, Vector3(-0.78, 0.56, 0), Vector3(0.78, 0.56, 0), 0.075, K.WOOD, 86, K.mass(0, 0.7))
	K.beam(b, Vector3(0, 0.4, 0), Vector3(0, 0.76, 0), 0.08, K.WOOD, 87, K.mass(0, 0.8))


## The beam press: two posts hold one end of the beam, stones hang from the other, the baskets are squeezed between.
static func _press(b: Models.Builder) -> void:
	var m := K.mass(-0.3, 1.1)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(-0.68, -0.1, s * 0.15), Vector3(-0.68, 0.92, s * 0.15), 0.1, K.WOOD, 100, m)
	K.beam(b, Vector3(-0.68, 0.88, -0.22), Vector3(-0.68, 0.88, 0.22), 0.1, K.WOOD, 101, m)
	K.beam(b, Vector3(-0.8, 0.74, 0), Vector3(0.78, 0.6, 0), 0.13, K.WOOD, 102, K.mass(0.1, 0.8))
	K.drum(b, Vector3(-0.2, 0, 0), 0.3, 0.28, 0.16, P.FIELD, 104, P.FIELD[4], 9, m)
	for i in 4:  # the flat baskets
		K.drum(b, Vector3(-0.2 + (i % 2) * 0.02, 0.16 + i * 0.1, 0), 0.19, 0.19, 0.09, K.THATCH, 106 + i, K.THATCH[3], 8, K.mass(-0.1, 0.8))
	for x: float in [0.5, 0.72]:  # the weights
		K.beam(b, Vector3(x, 0.6, 0), Vector3(x, 0.34, 0), 0.05, P.ROPE, 112)
		K.block(b, Transform3D(Basis(Vector3.UP, x), Vector3(x, 0.08, 0)), Vector3(0.2, 0.27, 0.24), P.FIELD, 114, K.mass(-0.2, 0.5))
	P.pithos(b, Vector3(-0.16, 0, 0.42), 0.42, 0.1, false, 120)
