extends RefCounted
## The charcoal burner, 2x2: no house, only two great heaps. The one behind burns under earth and turf and smokes from
## its top, a ladder on it; the other is still being built, its logs on end in a ring. A burner sleeps beside them in a
## tent of bark; black sacks and coal stand ready.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var c := Vector3(0.56, 0, -0.56)
	K.lump(b, c - Vector3(0, 0.1, 0), Vector3(0.94, 1.36, 0.9), [K.EARTH[0], K.EARTH[1], K.EARTH[2], T.TURF[1], T.TURF[2]], 10, null, 12, 4)
	K.cyl(b, c + Vector3(0, 1.2, 0), c + Vector3(0, 1.34, 0), 0.17, 0.13, K.STONE, 12, null, 7, null, K.HOLE)
	b.vent(c + Vector3(0, 1.36, 0), "coal")
	for a: float in [-0.2, 0.75, 1.75]:  # vents at its foot, the fire inside
		var at := c + Vector3(sin(a) * 0.9, 0, cos(a) * 0.86)
		K.block(b, Transform3D(Basis(Vector3.UP, a), at), Vector3(0.3, 0.26, 0.2), K.STONE, 14 + int(a * 3))
		P.panel(b, Transform3D(Basis(Vector3.UP, a), at), -0.09, 0.09, 0.0, 0.18, 0.105, K.GLOW[2])
	P.ladder(b, c + Vector3(-0.86, 0.02, 0.72), c + Vector3(-0.28, 1.12, 0.22), 20, 5)
	# the open one
	var o := Vector3(-0.72, 0, 0.64)
	for ring: Array in [[0.56, 13, 0.62], [0.36, 9, 0.74], [0.15, 5, 0.84]]:
		for i in ring[1]:
			var a: float = i * TAU / ring[1] + ring[0]
			if ring[0] > 0.5 and i in [9, 10]:
				continue
			var foot: Vector3 = o + Vector3(cos(a), 0, sin(a)) * ring[0]
			K.trunk(b, foot, o + Vector3(cos(a), 0, sin(a)) * ring[0] * 0.62 + Vector3(0, ring[2], 0), 0.085, 30 + i + int(ring[0] * 40), K.mass(-0.2, 0.9), 1, 5)
	# the tent of bark
	var t := Vector3(-1.0, 0, -0.9)
	K.cyl(b, t, t + Vector3(0, 1.1, 0), 0.52, 0.06, K.BARK, 70, null, 9, null, null, 0.5)
	for i in 3:
		K.beam(b, t + Vector3(cos(i * 2.1) * 0.08, 1.0, sin(i * 2.1) * 0.08), t + Vector3(cos(i * 2.1) * 0.2, 1.3, sin(i * 2.1) * 0.2), 0.05, K.WOOD, 72 + i)
	P.face(b, [t + Vector3(-0.1, 0.02, 0.54), t + Vector3(0.26, 0.02, 0.5), t + Vector3(0.05, 0.66, 0.24)], K.HOLE, Vector3(0.1, 0.3, 1))
	# coal and sacks
	K.heap(b, Vector3(0.52, 0, 0.98), 0.34, 0.24, T.COAL, 80)
	for q: Array in [[0.98, 0.72], [1.24, 0.5], [1.26, 0.92], [1.06, 1.18]]:
		K.lump(b, Vector3(q[0], 0, q[1]), Vector3(0.15, 0.36, 0.14), T.COAL.slice(1) + [T.COAL[4]], 84 + int(q[1] * 9), null, 7, 3)
	T.logs(b, Vector3(-1.2, 0, -0.1), 3, 2, 90)
	T.vat(b, Vector3(-0.28, 0, -0.56), 0.17, 0.3, K.WOOD, P.WATER[1], 98, 8)
	K.beam(b, Vector3(0.12, 0.02, 1.36), Vector3(0.98, 0.05, 1.4), 0.05, K.WOOD, 99)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.sacks(b, Vector3(-1.2, 0, 1.36), 2, 500, T.COAL)
	P.pithos(b, Vector3(-0.42, 0, 1.44), 0.4, 0.05, false, 504)
	b.spot = Vector3(-0.02, 0, 0.5)
