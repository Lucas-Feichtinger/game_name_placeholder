extends RefCounted
## The mill, 2x2 (the user's own example: "the mill with the mule and stone as well as a storage and other details"): a
## tall white granary at the back right, a hoist in its gable; left of it, in full view, the mill, its bell stone under
## the hourglass that holds the grain, and the mule that walks round it at the beam. Flour sacks and a sieving table.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var h := 1.72
	var m := K.mass(-0.3, 1.9)
	var x0 := 0.12
	var x1 := 1.38
	var z1 := -0.28
	var s: Array = P.room(b, x0, x1, -1.4, z1, 0.0, h, m, 10)
	P.gable(b, x0, x1, -1.4, z1, h, 0.5, "z", 30)
	var f: Transform3D = s[0][0]
	P.panel(b, f, 0.0, 1.26, 0.92, 1.0, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	P.panel(b, f, 0.42, 0.84, 0.0, 0.6, 0.03, K.WOOD[2], PixelArt.Surf.BOARDS)
	P.arch(b, f.translated_local(Vector3(0, 0, 0.035)), 0.63, 0.21, 0.21, 0.56, 0.82, m, 50)
	P.door(b, f, 0.63, 0.34, 0.52, 55, K.WOOD, true, 1.12)
	for q: Array in [[2, 0.56, 1.14], [3, 0.56, 1.14], [1, 0.63, 1.14], [2, 0.56, 0.4], [3, 0.56, 0.4]]:
		P.window(b, s[q[0]][0], q[1], q[2], 0.2, 0.32, true, 1)
	var xm := (x0 + x1) * 0.5
	var y := h + 0.22
	K.beam(b, Vector3(xm, y, z1 - 0.1), Vector3(xm, y, z1 + 0.62), 0.11, K.WOOD, 60, K.mass(y - 0.4, y + 0.1))
	K.beam(b, Vector3(xm, y - 0.05, z1 + 0.55), Vector3(xm, 0.98, z1 + 0.55), 0.05, P.ROPE, 61, K.mass(0, 2.0))
	K.lump(b, Vector3(xm, 0.68, z1 + 0.55), Vector3(0.17, 0.32, 0.15), K.SACK, 62, null, 8, 3)
	# the mill: a kerb, the bell stone, the hourglass full of grain, the beam through it
	var c := Vector3(-0.68, 0, -0.1)
	K.drum(b, c - Vector3(0, 0.1, 0), 0.5, 0.48, 0.32, P.FIELD, 80, P.FIELD[4], 12, K.mass(-0.3, 0.4))
	K.face_round(b, c + Vector3(0, 0.225, 0), Vector3.UP, 0.43, P.WHITE[4], 81, 12)  # the flour
	var mm := K.mass(0.0, 1.1)
	K.cyl(b, c + Vector3(0, 0.22, 0), c + Vector3(0, 0.6, 0), 0.32, 0.15, P.FIELD, 82, mm, 10)
	K.cyl(b, c + Vector3(0, 0.6, 0), c + Vector3(0, 0.98, 0), 0.15, 0.32, P.FIELD, 83, mm, 10, null, P.FIELD[4])
	K.lump(b, c + Vector3(0, 0.96, 0), Vector3(0.25, 0.12, 0.25), K.GRAIN, 84, null, 9, 2)
	K.beam(b, c + Vector3(-0.36, 0.62, -0.2), c + Vector3(0.76, 0.62, 0.42), 0.09, K.WOOD, 85, mm)
	# the ring it has trodden, the mule on it, harnessed to the beam
	K.drum(b, c - Vector3(0, 0.1, 0), 0.98, 0.98, 0.112, K.EARTH.slice(2), 86, K.EARTH[4], 18, K.mass(-0.3, 0.1))
	P.turned(b, c + Vector3(0.34, 0, 0.78), 0.2, func() -> void: T.beast(b, false, 90))
	P.rope(b, c + Vector3(0.74, 0.62, 0.42), c + Vector3(0.52, 0.5, 0.7), 0.03, 105, 2)
	# flour: sacks along the wall, the sieving table
	for i in 3:
		K.lump(b, Vector3(0.28 + i * 0.05, 0.0 if i < 2 else 0.26, z1 + 0.2 + i * 0.1), Vector3(0.15, 0.3, 0.13), K.SACK, 110 + i, null, 7, 3)
	P.turned(b, Vector3(1.05, 0, 0.7), -0.15, func() -> void: T.table(b, 0.72, 0.42, 0.36, 120))
	K.cyl(b, Vector3(0.95, 0.36, 0.7), Vector3(0.95, 0.45, 0.7), 0.17, 0.17, K.WOOD, 125, null, 9, null, P.WHITE[4])
	K.lump(b, Vector3(1.25, 0.36, 0.72), Vector3(0.13, 0.1, 0.12), P.WHITE.slice(2), 126, null, 7, 2)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.sacks(b, Vector3(-1.2, 0, 1.24), 3, 500)
	P.basket(b, Vector3(-0.78, 0, 1.3), 0.14, K.GRAIN.slice(2), 506)
	T.hen(b, Vector3(-1.2, 0, -1.2), 0.4, true, 510)
	T.hen(b, Vector3(-0.8, 0, -1.0), 2.6, false, 514)
	T.hen(b, Vector3(-0.45, 0, 1.4), 1.2, false, 518)
	b.spot = Vector3(1.0, 0, 1.14)
