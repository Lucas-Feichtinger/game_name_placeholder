extends RefCounted
## The incense garden, 2x2: a round garden, and its drying house stands in the middle of the beds. A straw cap on six
## canes, open all round, bundles of herbs hanging from its edge; eight beds in a ring, each another colour.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const HERBS := [["7a5a9a", "9272b0", "a98cc4"], ["c8a03c", "dcb850", "e8cc70"], ["8aa49a", "a4baae", "bccec2"], ["6a8c38", "86a644", "a2bc56"], ["a84a5c", "c4627a", "d88498"]]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	for i in 9:  # the beds; the front one is left out for the path
		if i != 6:
			_bed(b, i * TAU / 9.0 + 0.17, 10 + i, HERBS[(i * 2) % 5])
	_pavilion(b)
	for i in 3:
		K.block(b, Transform3D(Basis(Vector3.UP, 0.2 * i), Vector3(-0.04 + 0.06 * (i % 2), -0.1, 0.86 + i * 0.27)), Vector3(0.34, 0.14, 0.2), P.FIELD, 80 + i, K.mass(-0.3, 0.1))
	P.basket(b, Vector3(0.34, 0, 0.62), 0.14, _ramp(HERBS[0]), 84)
	P.basket(b, Vector3(-1.38, 0, 1.38), 0.15, _ramp(HERBS[1]), 86)
	E.jar(b, Vector3(1.38, 0, 1.38), 0.75, K.CLAY, null, 88)
	E.tree(b, Vector3(1.34, 0, -1.34), 0.8, "almond")
	E.tree(b, Vector3(-1.36, 0, -1.36), 0.55, "olive")
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	E.stone_lantern(b, Vector3(-0.98, 0, 1.38), 500)
	E.stone_lantern(b, Vector3(1.0, 0, 1.44), 504)
	for i in 3:
		E.lantern(b, Vector3(-0.42 + i * 0.42, 0.72, 0.56), 508 + i * 3) if i != 1 else null
	E.banner(b, Vector3(-1.3, 0, -1.3), 1.1, [T.PURPLE[1], T.PURPLE[2], T.PURPLE[3]], 520)
	T.cat(b, Vector3(1.4, 0, -1.2), 2.4, P.WHITE, 524)
	b.spot = Vector3(-0.02, 0, 0.98)


static func _ramp(c: Array) -> Array:
	return [Color(c[0]).darkened(0.25), Color(c[0]), Color(c[1]), Color(c[1]), Color(c[2])]


## A wedge of raised earth between two rings, held by stones, thick with herbs.
static func _bed(b: Models.Builder, a: float, salt: int, herb: Array) -> void:
	var w := 0.27
	var pts := []
	for e: Array in [[0.86, -w], [0.86, w], [1.4, w * 0.92], [1.4, -w * 0.92]]:
		pts.append(Vector3(cos(a + e[1]) * e[0], 0.13, sin(a + e[1]) * e[0]))
	P.face(b, pts, K.EARTH[1], Vector3.UP)
	for k in 4:
		var p: Vector3 = pts[k]
		var q: Vector3 = pts[(k + 1) % 4]
		P.face(b, [p, q, q - Vector3(0, 0.33, 0), p - Vector3(0, 0.33, 0)], P.FIELD[1 + k % 3], (p + q) * 0.5 - (pts[0] + pts[2]) * 0.5)
	for i in 5:
		var r := 1.0 if i < 2 else 1.26
		var t: float = a + ([-0.13, 0.13, -0.17, 0.0, 0.17][i])
		K.lump(b, Vector3(cos(t) * r, 0.1, sin(t) * r), Vector3(0.14, 0.2 + 0.05 * K.rnd(i, salt), 0.14), _ramp(herb), salt * 7 + i, null, 6, 2)


static func _pavilion(b: Models.Builder) -> void:
	K.cyl(b, Vector3(0, -0.2, 0), Vector3(0, 0.08, 0), 0.7, 0.68, P.FIELD, 100, K.mass(-0.2, 0.3), 10, null, P.WALL[3])
	for i in 6:
		var a := i * TAU / 6.0
		E.cane(b, Vector3(cos(a) * 0.55, 0.06, sin(a) * 0.55), Vector3(cos(a) * 0.52, 1.12, sin(a) * 0.52), 0.055, E.DRY, 104 + i, 2, K.mass(0, 1.3))
		var h := a + PI / 6.0  # bundles hung to dry between the posts
		var p := Vector3(cos(h) * 0.58, 1.02, sin(h) * 0.58)
		K.cyl(b, p, p - Vector3(0, 0.38, 0), 0.045, 0.12, _ramp(HERBS[i % 5]), 120 + i, null, 6, null, null, 0.4)
	E.cap(b, Vector3(0, 1.14, 0), 0.84, 0.74, 130)
	K.cyl(b, Vector3(0, 0.08, 0), Vector3(0, 0.34, 0), 0.24, 0.28, K.WOOD, 140, null, 8, null, Color(HERBS[2][1]))
