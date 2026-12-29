extends RefCounted
## The Hall of Shennong, 3x2, the pride of the rice farmers: one great hall of straw, open all round on red posts, and what
## they have invented shown in it and through it. The winnowing fan stands under the high middle of the roof, chaff
## blowing out at its side; the seed drill comes out of the hall on the left, its even green rows running to the front;
## on the right a horse with a strap across its breast draws a cart with more sacks than any neck could pull.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	K.block(b, Transform3D(Basis(), Vector3(0.1, -0.2, -0.5)), Vector3(3.5, 0.3, 1.76), P.FIELD, 1, K.mass(-0.3, 0.2))
	for x: float in [-1.5, -0.52, 0.72, 1.7]:
		for z: float in [-1.24, 0.24]:
			E.post(b, Vector3(x, 0.08, z), 1.0, 5, 0.12)
	E.roof(b, Vector3(0.1, 1.08, -0.5), Vector2(1.92, 1.0), Vector2(0.9, 0.42), 0.46, 0.85, 0.05, 0.18, E.STRAW, Surf.THATCH, 10, 6, 2)
	for x: float in [-0.62, 0.0, 0.62]:  # a second roof stands on short posts over the first, so the chaff can fly
		E.post(b, Vector3(0.1 + x, 1.4, -0.16), 0.32, 40, 0.08)
	E.thatch(b, -0.66, 0.86, -0.82, -0.18, 1.72, 0.56, 50, E.FRESH, 0.5)
	E.lantern(b, Vector3(-0.52, 1.06, 0.38), 90)
	E.lantern(b, Vector3(0.72, 1.06, 0.38), 94)
	_fan(b, Vector3(0.12, 0.1, -0.06))
	_drill(b)
	_cart(b)
	E.banner(b, Vector3(-2.14, 0, -1.2), 1.7, E.SILK[1], 200)
	E.tree(b, Vector3(2.1, 0, -1.2), 1.1, "almond")
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 3:
		E.lantern(b, Vector3(0.0 + i * 0.72, 0.88, 0.54), 500 + i * 3)
	T.hen(b, Vector3(-0.4, 0, 0.9), 0.4, true, 512)
	T.hen(b, Vector3(-0.1, 0, 1.2), 2.6, false, 516)
	T.sacks(b, Vector3(1.96, 0, 1.38), 3, 520)
	E.stone_lantern(b, Vector3(0.0, 0, 1.44), 526)
	b.spot = Vector3(0.72, 0.1, 0.42)


## A round wooden drum with a crank, a hopper on top, clean grain running out below, chaff flying out at the left.
static func _fan(b: Models.Builder, c: Vector3) -> void:
	K.cyl(b, c + Vector3(0.12, 0.42, -0.16), c + Vector3(0.12, 0.42, 0.18), 0.34, 0.34, K.WOOD, 100, null, 12, K.WOOD[2], K.WOOD[3])
	K.face_round(b, c + Vector3(0.12, 0.42, 0.19), Vector3.BACK, 0.13, K.HOLE, 101, 8)
	for i in 4:
		var d := Vector3(cos(i * PI / 4.0 + 0.3), sin(i * PI / 4.0 + 0.3), 0) * 0.3
		K.beam(b, c + Vector3(0.12, 0.42, 0.2) - d, c + Vector3(0.12, 0.42, 0.2) + d, 0.04, E.LACQUER, 102 + i)
	K.beam(b, c + Vector3(0.12, 0.42, 0.22), c + Vector3(0.12, 0.42, 0.36), 0.05, K.METAL, 106)
	K.beam(b, c + Vector3(0.12, 0.42, 0.34), c + Vector3(0.28, 0.5, 0.34), 0.05, K.METAL, 107)
	K.block(b, Transform3D(Basis(), c + Vector3(-0.36, 0.14, 0)), Vector3(0.62, 0.42, 0.3), K.WOOD, 108, K.mass(0, 0.8))
	K.cyl(b, c + Vector3(-0.3, 0.56, 0), c + Vector3(-0.3, 0.84, 0), 0.1, 0.26, K.WOOD, 109, null, 4, null, K.GRAIN[3])
	P.basket(b, c + Vector3(-0.34, 0, 0.34), 0.16, K.GRAIN, 110)
	for i in 6:  # chaff
		var p := c + Vector3(-0.78 - i * 0.14, 0.42 + 0.1 * sin(i * 1.7) - i * 0.03, 0.05 * (i % 3 - 1))
		K.lump(b, p, Vector3(0.09, 0.06, 0.07), K.GRAIN, 114 + i, K.mass(0.0, 0.5), 5, 1)


## Three tubes under a hopper, a man behind it, and the rows it has sown.
static func _drill(b: Models.Builder) -> void:
	E.plot(b, -2.28, -0.96, 0.42, 1.5, 0.08, K.EARTH[1], Surf.SOIL, K.EARTH, 0, 130)
	for r in 5:
		for i in 5:
			var p := Vector3(-2.12 + r * 0.25, 0.08, 0.68 + i * 0.18)
			for s: float in [-1.0, 1.0]:
				P.face(b, [p + Vector3(-0.05, 0, 0), p + Vector3(0.05, 0, 0), p + Vector3(0.07 * s, 0.16, 0.02)], E.RICE[2 + (i + r) % 3], Vector3(0, 1, 0.6))
	var c := Vector3(-1.62, 0.08, 0.36)
	for x: float in [-0.24, 0.0, 0.24]:
		K.beam(b, c + Vector3(x, 0, 0.1), c + Vector3(x * 0.6, 0.36, -0.04), 0.06, E.DRY, 134)
	K.cyl(b, c + Vector3(0, 0.34, -0.04), c + Vector3(0, 0.56, -0.04), 0.14, 0.25, E.LACQUER, 135, null, 4, null, K.GRAIN[3])
	K.beam(b, c + Vector3(-0.36, 0.3, -0.04), c + Vector3(0.36, 0.3, -0.04), 0.07, K.WOOD, 136)
	P.turned(b, c + Vector3(0, 0, -0.42), 0.0, func() -> void:
		E.person(b, E.SILK[0], [Vector3(-0.16, 0.36, 0.28), Vector3(0.16, 0.36, 0.28)], 140))


static func _cart(b: Models.Builder) -> void:
	P.turned(b, Vector3(1.78, 0, 1.02), 0.12, func() -> void:
		T.beast(b, false, 150)
		K.block(b, Transform3D(Basis(), Vector3(0.24, 0.36, 0)), Vector3(0.09, 0.2, 0.36), E.LACQUER, 156))  # the strap across its breast
	P.turned(b, Vector3(0.8, 0, 1.06), PI / 2.0 + 0.12, func() -> void:
		P.cart(b, 160))
	for i in 3:
		K.lump(b, Vector3(0.6 + i * 0.17, 0.5 + 0.08 * (i % 2), 1.06 - 0.03 * i), Vector3(0.17, 0.2, 0.15), K.SACK, 170 + i, null, 6, 2)
	for z: float in [0.86, 1.18]:
		K.beam(b, Vector3(1.12, 0.32, z), Vector3(1.94, 0.42, z - 0.1), 0.05, K.WOOD, 175)
