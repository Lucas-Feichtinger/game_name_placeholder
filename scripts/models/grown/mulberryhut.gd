extends RefCounted
## The mulberry farm, 2x2: a covered walk with a green roof runs through the trees in an angle, from the back left round to the
## front right. The leaves are picked from ladders on both sides of it and laid out on round trays in its shade, layer
## over layer. No house: everything happens under that one roof and beside it.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const LEAVES := [Color("4a6a30"), Color("5f8438"), Color("789c42"), Color("93b352"), Color("aec868")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	K.block(b, Transform3D(Basis(), Vector3(-0.1, -0.2, -0.52)), Vector3(2.6, 0.29, 0.78), E.PLINTH, 1, K.mass(-0.3, 0.2))
	K.block(b, Transform3D(Basis(), Vector3(0.82, -0.2, 0.5)), Vector3(0.78, 0.29, 1.32), E.PLINTH, 5, K.mass(-0.3, 0.2))
	for x: float in [-1.28, -0.46, 0.4]:
		for z: float in [-0.8, -0.22]:
			E.post(b, Vector3(x, 0.08, z), 0.92, 10, 0.09)
	for p: Vector3 in [Vector3(1.12, 0.08, -0.8), Vector3(1.12, 0.08, 0.2), Vector3(0.52, 0.08, 0.2), Vector3(1.12, 0.08, 1.06), Vector3(0.52, 0.08, 1.06)]:
		E.post(b, p, 0.92, 20, 0.09)
	E.glazed(b, -1.26, 1.1, -0.8, -0.22, 1.0, 0.52, 30, 0.34, 0.2, 0.13)
	P.turned(b, Vector3(0.82, 0, 0.52), PI / 2.0, func() -> void:
		E.roof(b, Vector3(0, 0.94, 0), Vector2(0.78, 0.5), Vector2(0.6, 0.0), 0.46, 1.4, 0.12, 0.07, E.JADE, Surf.TILES, 60, 3, 3)
		K.beam(b, Vector3(-0.62, 1.43, 0), Vector3(0.6, 1.43, 0), 0.11, E.RIDGE, 80))
	for x: float in [-0.88, -0.04]:  # trays, three to a stand
		for k in 3:
			E.tray(b, Vector3(x, 0.16 + k * 0.24, -0.46), 0.3, LEAVES[2 + (k + int(x)) % 2], 90 + k * 3 + int(x * 10))
		for s: float in [-0.32, 0.32]:
			K.beam(b, Vector3(x + s, 0.08, -0.46), Vector3(x + s, 0.76, -0.46), 0.05, E.DRY, 110)
	for z: float in [0.3, 0.82]:
		E.tray(b, Vector3(0.82, 0.12, z), 0.27, LEAVES[3], 114 + int(z * 10))
	# the trees, low and round, with berries
	for q: Array in [[Vector3(-1.2, 0, 1.04), 0.95], [Vector3(-0.2, 0, 1.3), 0.72], [Vector3(-1.0, 0, -1.3), 1.45], [Vector3(-0.06, 0, -1.34), 1.35], [Vector3(0.98, 0, -1.28), 1.5]]:
		E.tree(b, q[0], q[1], "strawberry")
	P.ladder(b, Vector3(-0.66, 0, 1.16), Vector3(-1.02, 0.86, 0.98), 130, 5)
	P.basket(b, Vector3(-0.42, 0, 0.32), 0.17, LEAVES, 140)
	P.basket(b, Vector3(-1.3, 0, 0.3), 0.16, LEAVES, 142)
	P.basket(b, Vector3(0.24, 0, 0.5), 0.14, [Color("3c1a34"), Color("54243e"), Color("6e2e48"), Color("8a3c54"), Color("a04c60")], 144)
	E.lantern(b, Vector3(-0.46, 0.94, -0.06), 150)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(-1.32, 0, 0.9), 0.16, P.GREEN, 500)
	P.basket(b, Vector3(-1.2, 0, 1.24), 0.14, T.PURPLE, 504)
	E.stone_lantern(b, Vector3(0.24, 0, 1.36), 512)
	T.hen(b, Vector3(-0.9, 0, 1.44), 0.8, false, 516)
	b.spot = Vector3(-0.12, 0, 0.56)
