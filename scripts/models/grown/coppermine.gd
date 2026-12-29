extends RefCounted
## The copper mine, 2x2: a timbered mouth in a heap of rock streaked with green; beside it the hoist, a wheel as tall as
## two men over the shaft. A track of planks runs from the mouth to the front, the cart on it full of green ore.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_crag(b, K.STONE, T.ORE)
	T.mouth(b, Vector3(0.56, 0, -0.3), 0.6, 0.66, 30)
	K.beam(b, Vector3(0.32, 0.5, -0.24), Vector3(0.32, 0.4, -0.2), 0.08, K.GLOW, 36)
	# the hoist
	var m := K.mass(-0.2, 1.7)
	var c := Vector3(-0.86, 0, -0.78)
	T.vat(b, c, 0.46, 0.14, P.FIELD, K.HOLE, 40, 9)
	for z: float in [-0.44, 0.44]:
		for s in [-1.0, 1.0]:
			K.beam(b, c + Vector3(s * 0.52, 0, z), c + Vector3(s * 0.06, 1.3, z * 0.55), 0.1, K.WOOD, 42, m)
	T.wheel(b, c + Vector3(0, 1.26, 0), Vector3.BACK, 0.44, 0.1, 46)
	K.beam(b, c + Vector3(0.36, 1.2, 0), c + Vector3(0.36, 0.42, 0.0), 0.05, P.ROPE, 80)
	K.drum(b, c + Vector3(0.36, 0.2, 0.0), 0.12, 0.16, 0.22, K.WOOD, 81, T.ORE[2], 8)
	# the track and its cart
	for i in 7:
		K.block(b, Transform3D(Basis(Vector3.UP, 0.03 * (i % 3 - 1)), Vector3(0.52 - i * 0.03, 0, -0.1 + i * 0.24)), Vector3(0.6, 0.045, 0.11), K.BARK, 84 + i)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(0.56 + s * 0.19, 0.06, -0.2), Vector3(0.34 + s * 0.19, 0.06, 1.48), 0.06, K.WOOD, 92)
	P.turned(b, Vector3(0.41, 0.06, 0.84), -0.12, func() -> void:
		K.block(b, Transform3D(Basis(), Vector3(0, 0.13, 0)), Vector3(0.44, 0.26, 0.56), K.WOOD, 94)
		for x: float in [-0.24, 0.24]:
			for z: float in [-0.17, 0.17]:
				K.cyl(b, Vector3(x - 0.03, 0.1, z), Vector3(x + 0.03, 0.1, z), 0.1, 0.1, K.METAL, 95, null, 7, K.METAL[3], K.METAL[3])
		K.lump(b, Vector3(0, 0.36, 0), Vector3(0.2, 0.17, 0.26), T.ORE, 97, null, 7, 2))
	# washing the ore, heaps by size, props for the tunnel
	P.turned(b, Vector3(-0.72, 0, 0.42), 0.12, func() -> void:
		K.block(b, Transform3D(Basis(Vector3.BACK, 0.08), Vector3(0, 0.22, 0)), Vector3(1.0, 0.1, 0.36), K.WOOD, 100)
		P.face(b, [Vector3(-0.44, 0.29, -0.12), Vector3(0.44, 0.365, -0.12), Vector3(0.44, 0.365, 0.12), Vector3(-0.44, 0.29, 0.12)], P.WATER[3], Vector3.UP, Surf.PLAIN)
		for x: float in [-0.38, 0.38]:
			K.beam(b, Vector3(x, 0, 0), Vector3(x, 0.24, 0), 0.1, K.WOOD, 101))
	K.heap(b, Vector3(-1.16, 0, 1.06), 0.32, 0.3, T.ORE, 104)
	K.heap(b, Vector3(-0.56, 0, 1.16), 0.25, 0.2, K.STONE, 105)
	P.basket(b, Vector3(-0.18, 0, 1.24), 0.14, T.ORE, 106)
	T.logs(b, Vector3(1.24, 0, 0.72), 4, 2, 110)
	K.tool(b, Vector3(1.12, 0.0, 0.2), Vector3(1.2, 0.56, 0.02), "axe", 120)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(1.0, 0, 1.36), 0.16, T.ORE, 500)
	P.basket(b, Vector3(1.34, 0, 1.28), 0.15, T.ORE, 504)
	P.pithos(b, Vector3(-1.36, 0, -0.02), 0.44, 0.04, false, 508)
	T.brazier(b, Vector3(-0.9, 0, 0.0), 0.44, 516)
	b.spot = Vector3(0.0, 0, 0.12)


## The rock the mine goes into, veins of ore across its face.
static func _crag(b: Models.Builder, stone: Array, ore: Array) -> void:
	for q: Array in [[0.62, -1.02, 0.86, 1.44, 0.56, 3], [1.18, -0.68, 0.44, 0.94, 0.5, 4], [0.08, -0.84, 0.36, 0.8, 0.42, 5], [0.62, -0.72, 0.62, 1.06, 0.46, 6]]:
		K.lump(b, Vector3(q[0], -0.12, q[1]), Vector3(q[2], q[3], q[4]), stone, 10 + q[5], K.mass(-0.2, 1.4), 8, 3)
	for q: Array in [[0.12, 0.42, -0.46, 0.16], [1.1, 0.5, -0.24, 0.17], [0.86, 0.98, -0.44, 0.16], [0.36, 0.94, -0.42, 0.13], [1.3, 0.16, -0.2, 0.14]]:
		K.lump(b, Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.8, q[3] * 0.7), ore, 20 + int(q[0] * 9), null, 6, 2)
