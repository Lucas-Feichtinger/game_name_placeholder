extends RefCounted
## A gate in the city wall, one tile: two piers, the way between them, over it a room with a roof. variant as citywall.gd.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const E := preload("res://scripts/grown_east.gd")
const W := preload("res://scripts/grown_walls.gd")
const S := PixelArt.Surf


static func build(b: Models.Builder, tier: int, variant: int, _far: int) -> void:
	var east := tier > 10
	P.turned(b, Vector3.ZERO, PI * 0.5 if (variant & 15) in [1, 4, 5] else 0.0, func() -> void:
		var t := 0.4
		var y := 1.2     # the lintel
		var high := 1.42
		for s: float in [-1.0, 1.0]:
			W.body(b, minf(s * 0.5, s * W.HALF), maxf(s * 0.5, s * W.HALF), -t, t, W.LOW, high, east, 21 + int(s) * 9)
			var leaf := Transform3D(Basis(Vector3.UP, -s * 1.15), Vector3(s * 0.49, 0.02, t - 0.04))
			P.panel(b, leaf, -0.42 if s > 0 else 0.0, 0.0 if s > 0 else 0.42, 0.0, y - 0.04, 0.02, E.LACQUER[3] if east else K.WOOD[2], S.BOARDS)
			for q: float in [0.18, 0.56, 0.94]:  # bands of iron, or gold nails
				P.panel(b, leaf, -0.42 if s > 0 else 0.0, 0.0 if s > 0 else 0.42, q, q + 0.06, 0.03, E.GOLD[2] if east else K.METAL[1])
			P.panel(b, leaf, -0.42 if s > 0 else 0.0, 0.0 if s > 0 else 0.42, 0.0, y - 0.04, -0.02, E.LACQUER[1] if east else K.WOOD[1], S.BOARDS)
		W.body(b, -0.5, 0.5, -t, t, y, high, east, 40)
		for face: Array in [P.sides(-W.HALF, W.HALF, -t, t)[0], P.sides(-W.HALF, W.HALF, -t, t)[1]]:
			var f: Transform3D = face[0]
			for x: float in [0.0, W.HALF * 2.0 - 0.3]:
				W.foot(b, f.translated_local(Vector3(x, 0, 0)), 0.3, east, 70 + int(x * 5))
			for x: float in [0.27, W.HALF * 2.0 - 0.27]:  # a frame round the opening, fire beside it
				P.panel(b, f, x - 0.05, x + 0.05, 0.0, y, 0.03, E.LACQUER[3] if east else W.STONE[4], W.S.PLASTER)
			P.panel(b, f, 0.22, W.HALF * 2.0 - 0.22, y, y + 0.13, 0.035, E.LACQUER[3] if east else W.STONE[4], W.S.PLASTER)
			for x: float in [0.11, W.HALF * 2.0 - 0.11]:
				W.torch(b, f, x, 0.84, east, 80 + int(x * 7))
			W.T.shield(b, f * Vector3(W.HALF, y + 0.1, 0.04), f.basis.z, 0.17, E.LACQUER if east else P.BLUE, W.T.BRONZE[4], 90)
		P.face(b, [Vector3(-0.5, y, t), Vector3(0.5, y, t), Vector3(0.5, y, -t), Vector3(-0.5, y, -t)], K.HOLE, Vector3.DOWN)
		var eave := high + 0.5
		var m := K.mass(high - 0.5, eave + 0.2)
		for s: Array in P.sides(-0.74, 0.74, -t, t):
			P.wall(b, s[0], 0.0, s[1], high, eave, m, 50, E.LIME if east else P.WHITE)
			if not east:
				P.panel(b, s[0], 0.0, s[1], high, high + 0.08, 0.015, P.BLUE[2], S.PLASTER)
				if s[1] > 1.0:
					W.cloth(b, s[0], 0.36, high - 0.52, high + 0.12, 0.2, false, 95)
					W.cloth(b, s[0], s[1] - 0.36, high - 0.52, high + 0.12, 0.2, false, 97)
			for x: float in [0.22, 0.5, 0.78] if s[1] > 1.0 else [0.5]:
				W.loophole(b, s[0], x * s[1], high + 0.18)
		if east:
			E.glazed(b, -0.74, 0.74, -t, t, eave, 0.42, 60)
		else:
			P.gable(b, -0.74, 0.74, -t, t, eave, 0.36, "x", 60, P.WHITE, K.TILE, 0.14, 3))
