extends RefCounted
## The warehouse, 2x2 (references/warehouse.jpg, warehouse1.jpg): a tall store at the back left, its white ground floor
## under an ochre upper floor that juts out on beam ends, a loft door in the gable with a hoist beam and a sack on the
## rope. Right of it a low open shed with bales. In front, on open ground: a row of storage jars sunk in the earth, as
## Greek stores kept oil and grain, and a cart of straw.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var x0 := -1.3
	var x1 := 0.5
	var z0 := -1.35
	var z1 := 0.05
	var mid := 1.1    # where the upper floor begins
	var top := 2.05
	var out := 0.17   # how far it juts out
	var xm := (x0 + x1) * 0.5
	var m := K.mass(-0.3, top + 0.4)
	var low: Array = P.room(b, x0, x1, z0, z1, 0.0, mid, m, 10)
	var up: Array = P.room(b, x0 - 0.08, x1 + 0.08, z0, z1 + out, mid, top, m, 40, P.OCHRE, 0.0)
	P.face(b, [Vector3(x0 - 0.08, mid, z0), Vector3(x1 + 0.08, mid, z0), Vector3(x1 + 0.08, mid, z1 + out), Vector3(x0 - 0.08, mid, z1 + out)], K.WOOD[0], Vector3.DOWN)
	for i in 6:  # the beam ends that carry it
		var x := lerpf(x0 + 0.05, x1 - 0.05, i / 5.0)
		K.beam(b, Vector3(x, mid - 0.08, z1 - 0.1), Vector3(x, mid - 0.08, z1 + out + 0.05), 0.1, K.WOOD, 60 + i, m)
	K.beam(b, Vector3(x0 - 0.1, mid + 0.03, z1 + out + 0.02), Vector3(x1 + 0.1, mid + 0.03, z1 + out + 0.02), 0.08, K.WOOD, 67, m)
	P.gable(b, x0 - 0.08, x1 + 0.08, z0, z1 + out, top, 0.62, "z", 70, P.OCHRE, K.TILE, 0.15)
	# below: a wide arched gate, one leaf open, a small window
	var f: Transform3D = low[0][0]
	P.panel(b, f, 0.52, 1.12, 0.0, 0.66, 0.03, K.HOLE)
	P.arch(b, f.translated_local(Vector3(0, 0, 0.035)), 0.82, 0.3, 0.3, 0.62, 0.95, m, 80)
	P.panel(b, f, 0.52, 0.8, 0.0, 0.64, 0.045, K.WOOD[2], PixelArt.Surf.BOARDS)
	P.window(b, f, 0.24, 0.42, 0.2, 0.3, false, 1)
	P.window(b, f, 1.5, 0.42, 0.2, 0.3, false, 2)
	# above: the loft door, shutters, the hoist
	var u: Transform3D = up[0][0]
	var c := (x1 - x0) * 0.5 + 0.08
	P.door(b, u, c, 0.42, 0.68, 90, K.WOOD, true, mid + 0.08)
	for s in [-1.0, 1.0]:
		P.window(b, u, c + s * 0.62, mid + 0.26, 0.22, 0.38, true, 3)
	P.window(b, low[2][0], 0.7, 0.45, 0.24, 0.32, true, 4)
	P.window(b, up[2][0], 0.45, mid + 0.26, 0.22, 0.38, true, 5)
	P.window(b, up[2][0], 1.1, mid + 0.26, 0.22, 0.38, true, 6)
	P.window(b, up[3][0], 0.45, mid + 0.26, 0.22, 0.38, true, 7)
	P.window(b, up[1][0], 0.5, mid + 0.26, 0.22, 0.38, true, 8)
	P.window(b, up[1][0], 1.4, mid + 0.26, 0.22, 0.38, true, 9)
	var y := top + 0.3
	var tip := Vector3(xm, y, z1 + out + 0.62)
	K.beam(b, Vector3(xm, y, z1), tip, 0.12, K.WOOD, 95, K.mass(y - 0.4, y + 0.1))
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(xm + s * 0.24, y - 0.42, z1 + out + 0.04), Vector3(xm, y - 0.03, z1 + out + 0.4), 0.06, K.WOOD, 96, m)
	var hub := tip - Vector3(0, 0.16, 0.08)
	K.cyl(b, hub - Vector3(0.05, 0, 0), hub + Vector3(0.05, 0, 0), 0.11, 0.11, K.WOOD, 97, m, 8, K.WOOD[4], K.WOOD[4])
	K.beam(b, hub + Vector3(0, 0, 0.1), Vector3(xm, 1.18, hub.z + 0.1), 0.05, P.ROPE, 98, K.mass(0, 2.6))
	K.lump(b, Vector3(xm, 0.86, hub.z + 0.1), Vector3(0.19, 0.34, 0.17), K.SACK, 99, null, 8, 3)
	# the shed against its side: tiles on two posts, bales and crates in the dry
	P.lean(b, x1 + 0.02, 1.52, -1.3, -0.25, 1.02, 0.8, 110)
	for x: float in [0.98, 1.45]:
		K.beam(b, Vector3(x, 0, -0.34), Vector3(x, 0.74, -0.34), 0.1, K.WOOD, 115, m)
	P.panel(b, Transform3D(Basis(), Vector3(x1, 0, -1.28)), 0.0, 1.0, -0.2, 0.92, 0.0, P.WHITE[1], PixelArt.Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(1.5, 0, -1.3)), 0.0, 1.0, -0.2, 0.94, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	P.crate(b, Vector3(0.8, 0, -0.62), 0.38, 0.1, 120)
	P.crate(b, Vector3(1.22, 0, -0.66), 0.36, -0.12, 123)
	P.crate(b, Vector3(0.98, 0.38, -0.7), 0.3, 0.3, 126)
	# the jars, sunk to their shoulders, two under lids
	for i in 4:
		P.pithos(b, Vector3(0.62 + (i % 2) * 0.46 + (i / 2) * 0.2, 0, 0.5 + (i / 2) * 0.46), 0.78, 0.2, i in [1, 2], 130 + i * 10)
	for s in [-1.0, 1.0]:
		P.sill(b, u, c + s * 0.62, mid + 0.26, 0.22, 170 + int(s))
	P.barrel(b, Vector3(0.32, 0, 0.3), 174)  # by the gate: a barrel, sacks, a lamp on the wall
	for i in 3:
		K.lump(b, Vector3(-1.2 + (i % 2) * 0.23, 0.17 if i == 2 else 0.0, 0.2), Vector3(0.15, 0.2, 0.13), K.SACK, 176 + i, null, 7, 3)
	K.beam(b, f * Vector3(0.44, 0.86, 0.0), f * Vector3(0.44, 0.86, 0.2), 0.05, K.METAL, 179)
	K.block(b, Transform3D(Basis(), f * Vector3(0.44, 0.68, 0.18)), Vector3(0.1, 0.14, 0.1), K.GLOW, 179)
	P.turned(b, Vector3(-0.98, 0, 0.72), 0.45, func() -> void: P.cart(b, 180, true))
	b.spot = Vector3(-0.1, 0, 1.0)
