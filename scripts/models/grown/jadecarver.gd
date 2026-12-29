extends RefCounted
## The jade carver, 2x2, on the Jade isles: a white garden wall with a round moon door runs through the middle of the
## plot, and one looks through it at the pine and the rock. Before the wall stands the great disc of jade on its dark
## stand; the grinding wheels turn under a swung roof that rides on the end of the wall.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.2)
	# the wall, thick, with its door
	var z := -0.3
	for part: Array in [[-0.5, -0.36], [0.9, 1.46]]:
		K.block(b, Transform3D(Basis(), Vector3((part[0] + part[1]) * 0.5, -0.2, z)), Vector3(part[1] - part[0], 1.18, 0.16), E.LIME, 10, m)
	var o := Vector3(0.27, 0.5, z)
	for i in 12:  # the ring of wall round the opening
		var a0 := i * TAU / 12.0
		var a1 := (i + 1) * TAU / 12.0
		for s: float in [1.0, -1.0]:
			var q := [o + Vector3(cos(a0) * 0.46, sin(a0) * 0.46, 0.08 * s), o + Vector3(cos(a1) * 0.46, sin(a1) * 0.46, 0.08 * s), _square(o, a1, 0.08 * s), _square(o, a0, 0.08 * s)]
			P.face(b, q, E.LIME[3], Vector3(0, 0, s), Surf.PLASTER)
		K.beam(b, o + Vector3(cos(a0) * 0.45, sin(a0) * 0.45, 0), o + Vector3(cos(a1) * 0.45, sin(a1) * 0.45, 0), 0.09 if a0 < PI else 0.07, E.PLINTH, 14 + i, m)
	for s: float in [1.0, -1.0]:
		P.face(b, [Vector3(-0.56, 0.98, z), Vector3(1.52, 0.98, z), Vector3(1.52, 0.9 + 0.0, z + 0.2 * s), Vector3(-0.56, 0.9, z + 0.2 * s)].map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0.12 if absf(p.z - z) < 0.01 else 0.05, 0)), E.JADE[2 if s > 0 else 1], Vector3(0, 0.8, s), Surf.TILES)
	K.beam(b, Vector3(-0.56, 1.1, z), Vector3(1.52, 1.1, z), 0.09, E.RIDGE, 28)
	# the garden behind it
	E.tree(b, Vector3(1.0, 0, -1.0), 1.15, "cloudpine")
	K.rock(b, Vector3(0.2, -0.05, -0.92), Vector3(0.24, 0.7, 0.22), 30, T.TIN)
	K.rock(b, Vector3(0.36, -0.05, -0.86), Vector3(0.2, 0.3, 0.18), 31, T.TIN)
	# the workshop at the wall's end, open to the front
	for q: Array in [[-1.38, -1.3], [-0.5, -1.3], [-1.38, 0.34], [-0.5, 0.34]]:
		E.post(b, Vector3(q[0], 0, q[1]), 1.12, 34)
	P.panel(b, Transform3D(Basis(), Vector3(-1.38, 0, -1.28)), 0.0, 0.88, 0.0, 1.1, 0.0, E.LIME[2], Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(-0.5, 0, -1.32)), 0.0, 0.88, 0.0, 1.1, 0.0, E.LIME[2], Surf.PLASTER)
	for s: float in [1.0, -1.0]:
		P.panel(b, Transform3D(Basis(Vector3.UP, PI / 2 * s), Vector3(-1.38 + 0.02 * s, 0, 0.34 if s > 0 else -1.3)), 0.0, 1.64, 0.0, 1.1, 0.0, E.LIME[2], Surf.PLASTER)
	E.lattice(b, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-1.4, 0, -1.3)), 0.82, 0.36, 0.7, 0.44, 40)
	E.glazed(b, -1.38, -0.5, -1.3, 0.34, 1.14, 0.56, 42, 0.44, 0.12)
	for i in 2:  # the wheels, their treadles
		var at := Vector3(-1.0, 0, -0.72 + i * 0.62)
		K.block(b, Transform3D(Basis(), at), Vector3(0.44, 0.3, 0.3), K.WOOD, 110 + i)
		K.cyl(b, at + Vector3(0.24, 0.42, 0), at + Vector3(0.3, 0.42, 0), 0.17, 0.17, K.STONE, 112 + i, null, 9, K.STONE[4], K.STONE[4])
		K.lump(b, at + Vector3(-0.06, 0.3, 0), Vector3(0.11, 0.12, 0.09), E.JADE, 114 + i, null, 6, 2)
	# the disc
	var c := Vector3(1.0, 0.62, 0.62)
	K.block(b, Transform3D(Basis(), Vector3(1.0, 0, 0.62)), Vector3(0.96, 0.12, 0.34), K.BARK, 120)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(1.0 + s * 0.36, 0.1, 0.62), Vector3(1.0 + s * 0.32, 0.44, 0.62), 0.09, K.BARK, 121)
	for i in 16:
		var a0 := i * TAU / 16.0
		var a1 := (i + 1) * TAU / 16.0
		for s: float in [1.0, -1.0]:
			P.face(b, [c + Vector3(cos(a0) * 0.17, sin(a0) * 0.17, 0.05 * s), c + Vector3(cos(a1) * 0.17, sin(a1) * 0.17, 0.05 * s), c + Vector3(cos(a1) * 0.5, sin(a1) * 0.42, 0.05 * s), c + Vector3(cos(a0) * 0.5, sin(a0) * 0.42, 0.05 * s)], E.JADE[2 + i % 3], Vector3(0, 0.1, s), Surf.PLASTER)
		P.face(b, [c + Vector3(cos(a0) * 0.5, sin(a0) * 0.42, 0.05), c + Vector3(cos(a1) * 0.5, sin(a1) * 0.42, 0.05), c + Vector3(cos(a1) * 0.5, sin(a1) * 0.42, -0.05), c + Vector3(cos(a0) * 0.5, sin(a0) * 0.42, -0.05)], E.JADE[1], Vector3(cos(a0), sin(a0), 0))
	# a horse half out of its stone, raw pieces, a lantern
	K.lump(b, Vector3(-0.52, 0, 0.98), Vector3(0.3, 0.3, 0.22), E.JADE, 130, null, 7, 2)
	K.beam(b, Vector3(-0.42, 0.22, 0.98), Vector3(-0.3, 0.6, 0.98), 0.15, E.JADE, 131)
	K.beam(b, Vector3(-0.32, 0.6, 0.98), Vector3(-0.12, 0.5, 0.98), 0.12, E.JADE, 132)
	P.basket(b, Vector3(-1.24, 0, 0.86), 0.18, E.JADE, 134)
	for i in 3:
		K.rock(b, Vector3(-1.24 + i * 0.22, 0, 1.3), Vector3(0.12, 0.14, 0.1), 136 + i, E.JADE)
	E.stone_lantern(b, Vector3(1.36, 0, 1.2), 140)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(0.1, 0, 0.2), 0.14, E.JADE, 500)
	P.basket(b, Vector3(0.46, 0, 0.12), 0.13, P.WHITE, 504)
	E.lantern(b, Vector3(-0.92, 0.9, 0.36), 508)
	T.cat(b, Vector3(0.6, 0, 1.4), 2.6, T.COAL, 512)
	K.block(b, Transform3D(Basis(), Vector3(-0.1, 0, 1.4)), Vector3(0.24, 0.26, 0.24), E.LACQUER, 516)  # a small seal on its stand
	K.block(b, Transform3D(Basis(), Vector3(-0.1, 0.26, 1.4)), Vector3(0.14, 0.12, 0.14), E.JADE, 517)
	K.lump(b, Vector3(-0.1, 0.37, 1.4), Vector3(0.07, 0.11, 0.05), E.JADE, 518, null, 7, 2)
	b.spot = Vector3(0.2, 0, 0.9)


## Where the ring's outer edge meets the square of the wall round the opening.
static func _square(o: Vector3, a: float, z: float) -> Vector3:
	var d := Vector2(cos(a), sin(a))
	var k := 1.0 / maxf(absf(d.x) / 0.63, absf(d.y) / (0.5 if d.y > 0 else 0.7))
	return o + Vector3(d.x * k, d.y * k, z)
