extends RefCounted
## The silk weaver, 2x2: buildings stand round a court on three sides, and silk hangs in long bands across it. At
## the back left the loom tower, open to the front, with the draw loom as high as two floors in it; a low dye house runs
## down the right side; a gallery joins them. In the court lie the vats.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const VATS := [["2c4766", "477098"], ["7c2a30", "b23c34"], ["b08432", "e0b752"]]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_loom_tower(b)
	P.turned(b, Vector3(1.12, 0, 0.12), -PI / 2.0, func() -> void:  # the dye house looks into the court
		var s := E.hall(b, -0.6, 1.0, -0.34, 0.28, 0.66, 100)
		for x: float in [0.4, 1.2]:
			E.lattice(b, s[0][0], x, 0.2, 0.36, 0.3, 110)
		E.glazed(b, -0.6, 1.0, -0.34, 0.28, 0.68, 0.44, 114, 0.3, 0.17, 0.12))
	K.block(b, Transform3D(Basis(), Vector3(0.72, -0.2, -1.12)), Vector3(1.3, 0.29, 0.6), E.PLINTH, 130, K.mass(-0.3, 0.2))
	for x: float in [0.4, 0.92, 1.42]:
		E.post(b, Vector3(x, 0.08, -0.86), 0.66, 131, 0.08)
	E.roof(b, Vector3(0.78, 0.76, -1.12), Vector2(0.78, 0.42), Vector2(0.62, 0.0), 0.36, 1.35, 0.1, 0.07, E.JADE, Surf.TILES, 134, 3, 2)
	# silk over the court, between two frames, below the sight of the loom
	for i in 4:
		var x := -1.02 + i * 0.4
		var dye: Array = E.SILK[i]
		var top := Vector3(x, 0.8, 0.3)
		var low := Vector3(x + 0.04, 0.8, 1.38)
		for k in 5:
			var p := top.lerp(low, k / 5.0) - Vector3(0, 0.4 * sin(k / 5.0 * PI), 0)
			var q := top.lerp(low, (k + 1) / 5.0) - Vector3(0, 0.4 * sin((k + 1) / 5.0 * PI), 0)
			for n: float in [1.0, -1.0]:
				P.face(b, [p + Vector3(-0.14, 0, 0), p + Vector3(0.14, 0, 0), q + Vector3(0.14, 0, 0), q + Vector3(-0.14, 0, 0)], dye[[2, 1, 1, 2, 2][k]], Vector3(0, n, 0.5 * n), Surf.PLASTER)
	for z: float in [0.3, 1.38]:
		for x: float in [-1.24, 0.42]:
			E.post(b, Vector3(x, -0.1, z), 0.96, 140, 0.08)
		K.beam(b, Vector3(-1.34, 0.83, z), Vector3(0.52, 0.83, z), 0.07, E.LACQUER, 141)
	for i in 3:
		var at: Vector3 = [Vector3(0.56, 0, 0.46), Vector3(0.62, 0, 0.98), Vector3(0.22, 0, -0.36)][i]
		K.cyl(b, at, at + Vector3(0, 0.27, 0), 0.2, 0.23, K.WOOD, 150 + i, null, 8, null, Color(VATS[i][1]))
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 4:  # skeins of silk hung in the sun, finished bolts by the door
		K.cyl(b, Vector3(-1.38 + i * 0.2, 0.09, 0.02), Vector3(-1.38 + i * 0.2, 0.09, 0.26), 0.085, 0.085, [E.LACQUER, E.GOLD, E.JADE, P.BLUE][i], 500 + i, null, 7, P.WHITE[4], P.WHITE[4])
	E.stone_lantern(b, Vector3(-1.42, 0, 1.3), 506)
	T.cat(b, Vector3(0.0, 0, 0.08), 0.6, P.WHITE, 510)
	E.banner(b, Vector3(1.42, 0, 1.46), 1.2, [E.LACQUER[2], E.LACQUER[3], E.LACQUER[4]], 514)
	b.spot = Vector3(0.2, 0, 0.72)


static func _loom_tower(b: Models.Builder) -> void:
	var x0 := -1.32
	var x1 := 0.06
	var z0 := -1.28
	var z1 := -0.36
	var h := 1.72
	var m := K.mass(-0.3, h)
	K.block(b, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, -0.3, (z0 + z1) * 0.5)), Vector3(x1 - x0 + 0.16, 0.38, z1 - z0 + 0.16), E.PLINTH, 1, K.mass(-0.3, 0.2))
	P.panel(b, Transform3D(Basis(), Vector3(x0, 0, z0 + 0.05)), 0.0, x1 - x0, 0.0, h, 0.0, E.LIME[1], Surf.PLASTER)
	var all := P.sides(x0, x1, z0, z1)
	for k: int in [1, 2, 3]:
		P.panel(b, all[k][0], 0.0, all[k][1], 0.0, h, 0.0, K.shade(E.LIME, m, 0.9, 0.0, k, 0.1), Surf.PLASTER)
		P.panel(b, all[k][0], 0.0, all[k][1], 0.86, 0.96, 0.03, E.LACQUER[2], Surf.PLASTER)
		E.lattice(b, all[k][0], all[k][1] * 0.5, 1.12, 0.4, 0.34, k)
	for x: float in [x0, x1]:
		for z: float in [z0, z1]:
			E.post(b, Vector3(x, 0, z), h, 10, 0.11)
	K.beam(b, Vector3(x0, h - 0.1, z1), Vector3(x1, h - 0.1, z1), 0.12, E.LACQUER, 12)
	E.glazed(b, x0, x1, z0, z1, h, 0.62, 20, 0.42, 0.23)
	# the draw loom: a frame, the bright warp falling from its top, the cloth on the beam, the boy who pulls the cords
	var c := Vector3((x0 + x1) * 0.5, 0.08, z1 - 0.26)
	for s: float in [-0.42, 0.42]:
		K.beam(b, c + Vector3(s, 0, 0), c + Vector3(s, 1.4, 0), 0.08, K.WOOD, 60, m)
	for y: float in [0.34, 0.92, 1.36]:
		K.beam(b, c + Vector3(-0.48, y, 0), c + Vector3(0.48, y, 0), 0.08, K.WOOD, 61, m)
	for i in 6:
		P.panel(b, Transform3D(Basis(), c + Vector3(-0.36 + i * 0.12, 0, 0.03)), 0.0, 0.1, 0.38, 1.3, 0.0, [E.GOLD[4], E.LIME[4], E.SILK[3][1]][i % 3], Surf.PLASTER)
	P.face(b, [c + Vector3(-0.36, 0.38, 0.05), c + Vector3(0.36, 0.38, 0.05), c + Vector3(0.36, 0.26, 0.34), c + Vector3(-0.36, 0.26, 0.34)], E.SILK[3][1], Vector3(0, 1, 0.5), Surf.PLASTER)
	P.face(b, [c + Vector3(-0.36, 0.33, 0.17), c + Vector3(0.36, 0.33, 0.17), c + Vector3(0.36, 0.31, 0.24), c + Vector3(-0.36, 0.31, 0.24)], E.GOLD[4], Vector3(0, 1, 0.5), Surf.PLASTER)
	K.cyl(b, c + Vector3(-0.4, 0.24, 0.34), c + Vector3(0.4, 0.24, 0.34), 0.07, 0.07, E.LACQUER, 70)
