extends RefCounted
## The barracks, 3x2: a drill yard closed on three sides by low rooms, so the rooms are its wall; a gate tower with a red
## banner breaks the row at one corner. In the sand straw men with shields stand for the enemy, spears wait in racks.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.3, 1.0)
	T.patch(b, Vector3(0.14, 0, 0.46), 1.5, 0.84, K.EARTH[4], Surf.SAND, 5)
	var back: Array = P.room(b, -1.3, 2.26, -1.42, -0.72, 0.0, 0.76, m, 10)
	for i in 5:
		P.door(b, back[0][0], 0.42 + i * 0.68, 0.28, 0.5, 20 + i, K.RED)
	for i in 4:
		P.window(b, back[0][0], 0.76 + i * 0.68, 0.32, 0.16, 0.2, false, 26 + i)
		P.window(b, back[1][0], 0.5 + i * 0.8, 0.36, 0.2, 0.24, true, 30 + i)
	P.gable(b, -1.3, 2.26, -1.42, -0.72, 0.76, 0.34, "x", 34, P.WHITE, K.TILE, 0.14, 3)
	var side: Array = P.room(b, 1.66, 2.26, -0.66, 1.06, 0.0, 0.7, m, 50)
	P.gable(b, 1.66, 2.26, -0.6, 1.06, 0.7, 0.28, "z", 60, P.WHITE, K.TILE, 0.12, 3)
	for i in 3:
		P.door(b, side[2][0], 0.34 + i * 0.52, 0.26, 0.48, 66 + i, K.RED)
	P.window(b, side[0][0], 0.3, 0.32, 0.2, 0.24, true, 70)
	# the gate tower
	var t := Vector3(-1.82, 0, -0.98)
	var tw: Array = P.room(b, t.x - 0.44, t.x + 0.44, t.z - 0.44, t.z + 0.44, 0.0, 1.62, K.mass(-0.3, 1.9), 74, P.FIELD, 0.0)
	P.panel(b, tw[0][0], 0.24, 0.64, 0.0, 0.62, 0.03, K.WOOD[2], Surf.BOARDS)
	P.arch(b, tw[0][0].translated_local(Vector3(0, 0, 0.02)), 0.44, 0.22, 0.24, 0.56, 0.86, m, 80)
	for k: int in [0, 2, 3]:
		P.window(b, tw[k][0], 0.44, 1.12, 0.22, 0.28, false, 82 + k)
	K.block(b, Transform3D(Basis(), t + Vector3(0, 1.6, 0)), Vector3(1.04, 0.09, 1.04), P.WHITE, 86)
	P.hip(b, t.x - 0.44, t.x + 0.44, t.z - 0.44, t.z + 0.44, 1.68, 0.4, 88, 0.12, 3)
	P.panel(b, tw[0][0], 0.7, 0.86, 0.5, 1.5, 0.04, K.RED[2], Surf.PLASTER)
	_banner(b, Vector3(-2.2, 0, 0.44), 1.5, 100)
	_banner(b, Vector3(1.42, 0, -0.5), 1.3, 104)
	# straw men with shields, a ring of ropes
	for i in 3:
		var at := Vector3(-0.72 + i * 0.68, 0, 0.0 + 0.1 * (i % 2))
		K.beam(b, at, at + Vector3(0, 0.62, 0), 0.07, K.WOOD, 108)
		K.cyl(b, at + Vector3(0, 0.24, 0), at + Vector3(0, 0.58, 0), 0.11, 0.14, K.THATCH, 109 + i, null, 7, null, K.THATCH[3], 0.4)
		K.lump(b, at + Vector3(0, 0.58, 0), Vector3(0.085, 0.17, 0.085), K.SACK, 112 + i, null, 7, 2)
		K.beam(b, at + Vector3(-0.24, 0.48, 0), at + Vector3(0.24, 0.48, 0), 0.06, K.THATCH, 115)
		T.shield(b, at + Vector3(-0.16, 0.38, 0.12), Vector3(0, 0, 1), 0.14, [P.BLUE, T.BLACK, K.GRAIN][i], P.WHITE[4], 116 + i * 3)
	# racks: spears, shields; a trophy; benches and the cauldron
	P.turned(b, Vector3(-1.72, 0, 0.88), 0.14, func() -> void:
		for x: float in [-0.44, 0.44]:
			K.beam(b, Vector3(x, 0, 0), Vector3(x, 0.52, 0), 0.075, K.WOOD, 126)
		K.beam(b, Vector3(-0.5, 0.5, 0), Vector3(0.5, 0.5, 0), 0.07, K.WOOD, 127)
		for i in 5:
			K.beam(b, Vector3(-0.34 + i * 0.17, 0, 0.16), Vector3(-0.34 + i * 0.17, 0.92, -0.06), 0.045, K.WOOD, 128 + i)
			K.beam(b, Vector3(-0.34 + i * 0.17, 0.92, -0.06), Vector3(-0.34 + i * 0.17, 1.06, -0.09), 0.055, K.METAL.slice(2) + [K.METAL[4], K.METAL[4]], 133))
	for i in 3:
		T.shield(b, Vector3(-0.86 + i * 0.42, 0.2, 1.18), Vector3(0, 0.55, 1), 0.2, K.RED, T.BRONZE[4], 140 + i * 3)
	T.panoply(b, Vector3(0.94, 0, 0.98), K.RED, 150)
	T.vat(b, Vector3(1.22, 0.12, 0.34), 0.2, 0.22, K.METAL, K.EARTH[0], 160, 9)
	K.fire(b, Vector3(1.22, 0, 0.34), 1.0, 162)
	K.block(b, Transform3D(Basis(), Vector3(0.42, 0, 1.28)), Vector3(0.66, 0.16, 0.16), K.WOOD, 176)
	# (user, 2026-12-25: "the next set of ... buildings") shields on the wall between the doors, fires in bowls, a flag on
	# the tower, the war drum, helmets on a shelf
	for i in 4:
		T.shield(b, Vector3(-0.54 + i * 0.68, 0.62, -0.7), Vector3.BACK, 0.11, K.RED if i % 2 else P.BLUE, T.BRONZE[4], 200 + i * 3)
	T.brazier(b, Vector3(-1.22, 0, -0.3), 0.46, 214)
	T.brazier(b, Vector3(2.12, 0, 1.32), 0.46, 224)
	var top := t + Vector3(0, 2.05, 0)
	K.beam(b, top, top + Vector3(0, 0.72, 0), 0.055, K.WOOD, 234)
	K.sheet(b, top + Vector3(0.03, 0.7, 0), top + Vector3(0.28, 0.66, 0.05), top + Vector3(0.03, 0.4, 0), top + Vector3(0.28, 0.38, 0.05), 0.0, K.RED, 235, null, 2, 2)
	K.sheet(b, top + Vector3(0.28, 0.66, 0.05), top + Vector3(0.54, 0.6, -0.02), top + Vector3(0.28, 0.38, 0.05), top + Vector3(0.54, 0.42, -0.02), 0.0, K.RED, 236, null, 2, 2)
	K.cyl(b, Vector3(-2.12, 0.05, 1.3), Vector3(-2.12, 0.34, 1.34), 0.2, 0.2, K.RED, 238, null, 10, null, K.SACK[4])
	K.cyl(b, Vector3(-2.12, 0.29, 1.33), Vector3(-2.12, 0.36, 1.34), 0.215, 0.215, P.ROPE, 239, null, 10, null, K.SACK[3])
	K.block(b, Transform3D(Basis(), Vector3(1.38, 0.0, 0.84)), Vector3(0.2, 0.34, 0.62), K.WOOD, 240)
	for i in 3:
		K.lump(b, Vector3(1.38, 0.34, 0.65 + i * 0.19), Vector3(0.08, 0.15, 0.08), T.BRONZE, 242 + i, null, 7, 3)
		K.block(b, Transform3D(Basis(), Vector3(1.38, 0.47, 0.65 + i * 0.19)), Vector3(0.18, 0.06, 0.045), K.RED, 246 + i)
	b.spot = Vector3(0.3, 0, 0.52)


static func _banner(b: Models.Builder, at: Vector3, h: float, salt: int) -> void:
	K.beam(b, at - Vector3(0, 0.1, 0), at + Vector3(0, h, 0), 0.06, K.WOOD, salt)
	K.beam(b, at + Vector3(-0.04, h - 0.06, 0), at + Vector3(0.4, h - 0.06, 0), 0.05, K.WOOD, salt + 1)
	K.sheet(b, at + Vector3(0.04, h - 0.08, 0), at + Vector3(0.38, h - 0.08, 0), at + Vector3(0.04, h - 0.72, 0.02), at + Vector3(0.38, h - 0.66, 0.02), 0.0, K.RED, salt + 2, null, 2, 2)
	for s: float in [-1.0, 1.0]:  # the lambda
		P.panel(b, Transform3D(Basis(Vector3.BACK, s * 0.4), at + Vector3(0.21, h - 0.24, 0.035)), -0.025, 0.025, -0.28, 0.0, 0.0, K.GRAIN[4])
