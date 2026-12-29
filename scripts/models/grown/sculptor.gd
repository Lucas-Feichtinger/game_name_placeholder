extends RefCounted
## The sculptor, 2x2: the giant he works on stands in the open in a scaffold, finished down to the hips, rough block
## below. His workshop is only a lean roof at the foot of the scaffold; what is done waits along the front on bases.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var g := Vector3(0.44, 0, -0.62)
	K.block(b, Transform3D(Basis(Vector3.UP, 0.08), g - Vector3(0, 0.1, 0)), Vector3(0.86, 0.72, 0.72), T.MARBLE, 10, K.mass(-0.3, 1.2), 0.3)
	K.block(b, Transform3D(Basis(Vector3.UP, -0.05), g + Vector3(0, 0.6, 0)), Vector3(0.64, 0.42, 0.52), T.MARBLE, 11, K.mass(-0.3, 1.4), 0.3)
	var m := K.mass(0.6, 2.4)
	K.cyl(b, g + Vector3(0, 0.98, 0), g + Vector3(0, 1.34, 0), 0.24, 0.2, P.BLUE, 12, m, 9)
	K.cyl(b, g + Vector3(0, 1.3, 0), g + Vector3(0, 1.8, 0), 0.2, 0.32, T.MARBLE, 13, m, 9, null, T.MARBLE[3])
	K.lump(b, g + Vector3(0, 1.88, 0.02), Vector3(0.15, 0.32, 0.16), T.MARBLE, 14, m, 9, 4)
	K.lump(b, g + Vector3(0, 2.02, -0.03), Vector3(0.17, 0.2, 0.17), [Color("5a3a24"), Color("6a4428"), Color("7a5030"), Color("8a5c38"), Color("966842")], 15, m, 8, 2)
	K.beam(b, g + Vector3(-0.32, 1.72, 0), g + Vector3(-0.42, 1.24, 0.1), 0.15, T.MARBLE, 16, m)
	K.beam(b, g + Vector3(0.32, 1.72, 0), g + Vector3(0.6, 1.98, 0.12), 0.15, T.MARBLE, 17, m)
	K.beam(b, g + Vector3(0.6, 1.98, 0.12), g + Vector3(0.52, 2.34, 0.1), 0.13, T.MARBLE, 18, m)
	# the scaffold round it, a plank floor at his chest
	for x: float in [-0.66, 0.74]:
		for z: float in [-0.62, 0.56]:
			K.beam(b, g + Vector3(x, -0.1, z), g + Vector3(x, 2.0, z), 0.075, K.WOOD, 20, K.mass(-0.2, 2.2))
	for y: float in [0.72, 1.16]:
		K.beam(b, g + Vector3(-0.7, y, 0.56), g + Vector3(0.78, y, 0.56), 0.065, K.WOOD, 22, K.mass(-0.2, 2.2))
		K.beam(b, g + Vector3(-0.66, y, -0.62), g + Vector3(-0.66, y, 0.56), 0.065, K.WOOD, 23, K.mass(-0.2, 2.2))
		K.beam(b, g + Vector3(0.74, y, -0.62), g + Vector3(0.74, y, 0.56), 0.065, K.WOOD, 24, K.mass(-0.2, 2.2))
	K.block(b, Transform3D(Basis(), g + Vector3(0.04, 1.2, 0.46)), Vector3(1.5, 0.05, 0.28), K.WOOD, 25)
	P.ladder(b, g + Vector3(0.96, 0, 0.78), g + Vector3(0.66, 1.3, 0.6), 26, 6)
	# the lean-to: shelves of plaster heads, a bench
	P.panel(b, Transform3D(Basis(), Vector3(-1.42, 0, -1.3)), 0.0, 1.06, -0.2, 1.04, 0.0, P.OCHRE[2], Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(-0.36, 0, -1.34)), 0.0, 1.06, -0.2, 1.1, 0.0, P.OCHRE[2], Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-1.44, 0, -1.34)), 0.0, 0.9, -0.2, 0.92, 0.0, P.OCHRE[2], Surf.PLASTER)
	P.lean(b, -1.5, -0.34, -1.4, -0.26, 1.16, 0.88, 30)
	for x: float in [-1.4, -0.44]:
		K.beam(b, Vector3(x, 0, -0.34), Vector3(x, 0.88, -0.34), 0.09, K.WOOD, 34)
	K.block(b, Transform3D(Basis(), Vector3(-0.9, 0.56, -1.2)), Vector3(0.9, 0.05, 0.2), K.WOOD, 35)
	for i in 4:
		K.lump(b, Vector3(-1.22 + i * 0.22, 0.61, -1.18), Vector3(0.07, 0.17, 0.07), T.MARBLE, 36 + i, null, 6, 2)
	P.turned(b, Vector3(-0.92, 0, -0.62), 0.0, func() -> void: T.table(b, 0.76, 0.3, 0.34, 40))
	for i in 3:
		T.vat(b, Vector3(-1.14 + i * 0.22, 0.34, -0.62), 0.075, 0.07, K.CLAY, [P.BLUE[2], K.RED[2], K.GRAIN[3]][i], 44 + i, 6)
	# finished works: a youth, a horse's head, a bust
	K.block(b, Transform3D(Basis(), Vector3(-1.12, 0, 0.72)), Vector3(0.42, 0.26, 0.42), P.FIELD, 50)
	T.statue(b, Vector3(-1.12, 0.26, 0.72), 0.86, T.MARBLE, K.RED, 51, false)
	K.block(b, Transform3D(Basis(), Vector3(-0.3, 0, 0.98)), Vector3(0.4, 0.3, 0.34), P.FIELD, 60)
	K.beam(b, Vector3(-0.42, 0.28, 0.98), Vector3(-0.3, 0.66, 0.98), 0.19, T.MARBLE, 61)
	K.beam(b, Vector3(-0.32, 0.68, 0.98), Vector3(-0.08, 0.52, 0.98), 0.15, T.MARBLE, 62)
	K.beam(b, Vector3(-0.52, 0.34, 0.98), Vector3(-0.38, 0.76, 0.98), 0.07, P.OCHRE, 63)
	K.block(b, Transform3D(Basis(), Vector3(0.62, 0, 1.12)), Vector3(0.32, 0.44, 0.3), P.FIELD, 64)
	K.lump(b, Vector3(0.62, 0.44, 1.12), Vector3(0.18, 0.14, 0.12), T.MARBLE, 65, null, 7, 2)
	K.lump(b, Vector3(0.62, 0.55, 1.12), Vector3(0.09, 0.24, 0.1), T.MARBLE, 66, null, 7, 3)
	K.heap(b, Vector3(0.12, 0, 0.12), 0.3, 0.12, T.MARBLE, 67)
	T.block(b, Vector3(1.26, 0, 0.66), Vector3(0.4, 0.4, 0.36), 0.2, 68)
	K.bush(b, Vector3(-1.4, 0, 1.3), 0.8, "cypress")
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	K.block(b, Transform3D(Basis(), Vector3(-1.2, 0, 0.06)), Vector3(0.3, 0.3, 0.3), P.WHITE, 500)
	T.statue(b, Vector3(-1.2, 0.3, 0.06), 0.78, T.MARBLE, null, 502, false)
	T.patch(b, Vector3(-0.1, 0.012, 1.0), 0.62, 0.42, P.WHITE[2], PixelArt.Surf.PLASTER, 512)
	for i in 5:
		K.block(b, Transform3D(Basis(Vector3.UP, i * 1.1), Vector3(-0.3 + K.rnd(i, 520) * 0.8, 0, 1.0 + K.rnd(i, 521) * 0.4)), Vector3(0.09, 0.06, 0.08), P.WHITE, 522 + i)
	P.potted(b, Vector3(1.4, 0, 1.36), 1.0, true, 530)
	b.spot = Vector3(-0.22, 0, 0.36)
