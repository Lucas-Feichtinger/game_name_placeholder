extends RefCounted
## The harbour tower, 2x2 tiles at the coast, its front (+z) to the sea: a broad tower with a great crossbow on its platform
## that reaches ships far out, behind it a guard room, a fire that warns the town.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const E := preload("res://scripts/grown_east.gd")
const W := preload("res://scripts/grown_walls.gd")
const Fort := preload("res://scripts/models/grown/spartan_fort.gd")
const S := PixelArt.Surf


static func build(b: Models.Builder, tier: int, _variant: int, _far: int) -> void:
	var east := tier > 10
	var r := 1.18
	var h := 1.75
	W.body(b, -r - 0.12, r + 0.12, -r - 0.12, r + 0.12, -1.4, 0.35, east, 1)  # a step at its foot
	W.body(b, -r, r, -r, r, 0.3, h, east, 60)
	for s: Array in P.sides(-r, r, -r, r):
		for x: float in [0.25, 0.75]:
			W.loophole(b, s[0], s[1] * x, 0.95)
		if not east:
			P.panel(b, s[0], 0.0, s[1], h - 0.2, h - 0.1, 0.015, P.BLUE[2], S.PLASTER)
	# the platform: planks, a white parapet, low toward the sea
	Fort.box(b, Fort.at(Vector3(0, h, 0)), Vector3(r * 2 + 0.26, 0.1, r * 2 + 0.26), E.LACQUER if east else K.WOOD, S.BOARDS, 110, K.mass(h - 0.6, h + 0.2))
	var q := r + 0.1
	P.face(b, [Vector3(-q, h + 0.11, q), Vector3(q, h + 0.11, q), Vector3(q, h + 0.11, -q), Vector3(-q, h + 0.11, -q)], P.DECK[3], Vector3.UP, S.PLANKS)
	for w: Array in [[-q, q, q - 0.14, q, 0.24], [-q, -q + 0.14, -q, q, 0.4], [q - 0.14, q, -q, q, 0.4]]:
		var c := Vector3((w[0] + w[1]) * 0.5, h + 0.1, (w[2] + w[3]) * 0.5)
		Fort.box(b, Fort.at(c), Vector3(w[1] - w[0], w[4], w[3] - w[2]), E.LIME if east else P.WHITE, S.PLASTER, 120 + int(w[0] * 9))
		Fort.box(b, Fort.at(c + Vector3(0, w[4], 0)), Vector3(w[1] - w[0] + 0.06, 0.06, w[3] - w[2] + 0.06), E.JADE if east else K.TILE, S.TILES, 130 + int(w[0] * 9))
	# the guard room along the back
	var z1 := -0.42
	var y0 := h + 0.1
	var y1 := y0 + 0.8
	var m := K.mass(y0 - 0.4, y1 + 0.2)
	for s: Array in P.sides(-q, q, -q, z1):
		P.wall(b, s[0], 0.0, s[1], y0, y1, m, 140, E.LIME if east else P.WHITE)
	var front: Transform3D = P.sides(-q, q, -q, z1)[0][0]
	P.panel(b, front, q - 0.2, q + 0.2, y0, y0 + 0.6, 0.02, K.HOLE)
	for x: float in [0.45, q * 2 - 0.45]:
		if east:
			E.lattice(b, front, x, y0 + 0.24, 0.34, 0.3, 150)
		else:
			P.window(b, front, x, y0 + 0.24, 0.22, 0.32, true, 150)
	if east:
		E.glazed(b, -q, q, -q, z1, y1, 0.5, 160)
	else:
		P.gable(b, -q, q, -q, z1, y1, 0.42, "x", 160, P.WHITE, K.TILE, 0.14, 3)
	Fort.ballista(b, Vector3(0, h + 0.11, 0.45), 0.0, 170, 1.75)
	Fort.brazier(b, Vector3(-q + 0.4, h + 0.11, 0.0), 180, 0.5)
	for i in 3:
		K.beam(b, Vector3(q - 0.42 + i * 0.07, h + 0.16, -0.15), Vector3(q - 0.38 + i * 0.07, h + 0.16, 0.6), 0.05, K.WOOD, 190 + i)  # bolts
	W.flag(b, Vector3(q - 0.12, h + 0.1, q - 0.1), 1.9, east, 200)
	# (user, 2026-12-25: walls, gates and towers are next in the polishing) a foot of rough stones, a cloth and shields to
	# the front, moorings, a chest of bolts, buckets against fire, gold on the roof
	for s: Array in P.sides(-r, r, -r, r):
		W.corbels(b, s[0], r * 2.0, h, 7, east, 210)
	for s: Array in P.sides(-r - 0.12, r + 0.12, -r - 0.12, r + 0.12):
		W.foot(b, s[0], r * 2.0 + 0.24, east, 218)
	var face := Transform3D(Basis(), Vector3(-r, 0, r))
	W.cloth(b, face, r, 0.62, h - 0.24, 0.56, east, 222)
	for x: float in [0.5, r * 2.0 - 0.5]:
		W.T.shield(b, face * Vector3(x, 1.18, 0.03), Vector3.BACK, 0.2, E.LACQUER if east else P.BLUE, W.T.BRONZE[4], 226 + int(x * 3))
		W.torch(b, face, x + (0.26 if x < r else -0.26), 0.78, east, 232 + int(x * 3))
	W.ivy(b, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(r, 0, r)), 1.7, 1.1, 240)
	Fort.box(b, Fort.at(Vector3(-q + 0.36, h + 0.11, 0.72)), Vector3(0.36, 0.2, 0.26), K.WOOD, S.BOARDS, 250)
	for i in 2:
		K.drum(b, Vector3(-q + 0.86 + i * 0.22, h + 0.11, -0.22), 0.07, 0.09, 0.14, K.WOOD, 252 + i, P.WATER[2], 7)
	for x: float in [-q + 0.1, q - 0.1]:
		K.cyl(b, Vector3(x, y1 + (0.5 if east else 0.42), (z1 - q) * 0.5), Vector3(x, y1 + 0.72, (z1 - q) * 0.5), 0.05, 0.09, W.OCHRE, 256, null, 6, null, W.OCHRE[4])
	b.spot = Vector3(0.72, h + 0.11, 0.62)  # beside the crossbow
