extends RefCounted
## The Telchines' stockade, 3x2, on Skyros in old games: sharpened trunks all round, and inside not a proper house: their chief lives in
## the stern of a ship set upright on land, its windows glowing; a lookout on crooked legs, a den of palm leaves, loot
## under a stolen sail.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf
const Lair := preload("res://scripts/models/grown/telchines_lair.gd")  # shells, tar and verdigris of the Telchines
const SEAFIRE := [Color("1f6b58"), Color("2f9a78"), Color("56c795"), Color("8fe6b4"), Color("aee6c0")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var m := K.mass(-0.2, 1.1)
	var rim := [Vector3(-0.34, 0, 1.44), Vector3(-2.24, 0, 1.4), Vector3(-2.28, 0, -1.4), Vector3(2.26, 0, -1.42), Vector3(2.24, 0, 1.38), Vector3(0.4, 0, 1.46)]
	for e in rim.size() - 1:
		var n := int(rim[e].distance_to(rim[e + 1]) / 0.21)
		for i in n:
			var at: Vector3 = rim[e].lerp(rim[e + 1], (i + 0.5) / n)
			var h: float = 0.74 + 0.2 * K.rnd(i, e + 3) + (0.24 if i in [0, n - 1] else 0.0)
			K.cyl(b, at - Vector3(0, 0.15, 0), at + Vector3(0, h, 0), 0.105, 0.09, K.BARK, 10 + i + e * 30, m, 5, null, null, 0.4)
			K.cyl(b, at + Vector3(0, h, 0), at + Vector3(0, h + 0.17, 0), 0.09, 0.0, K.WOOD, 11 + i, m, 5)
	# the gate: two great trunks, an ox skull between them
	for s in [-1.0, 1.0]:
		K.trunk(b, Vector3(0.03 + s * 0.42, -0.1, 1.42), Vector3(0.03 + s * 0.4, 1.34, 1.4), 0.12, 160 + int(s), m, 1, 7)
	K.beam(b, Vector3(-0.56, 1.26, 1.4), Vector3(0.62, 1.26, 1.4), 0.12, K.WOOD, 163, m)
	K.lump(b, Vector3(0.03, 1.06, 1.5), Vector3(0.09, 0.2, 0.07), P.WHITE, 164, null, 6, 2)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(0.03 + s * 0.08, 1.22, 1.5), Vector3(0.03 + s * 0.26, 1.36, 1.5), 0.05, P.WHITE, 165)
	# the captain's house: a stern, its curved end up
	var c := Vector3(0.62, 0, -0.72)
	for k in 5:
		var y := k * 0.26
		var w := 0.52 + 0.1 * k
		K.block(b, Transform3D(Basis(), c + Vector3(0, y, -0.04 * k)), Vector3(w * 2.0, 0.27, 0.86 + 0.07 * k), [K.BARK, K.WOOD][k % 2], 170 + k, K.mass(-0.3, 1.5))
	var f := Transform3D(Basis(), c + Vector3(0, 0, 0.56))
	P.panel(b, f, -0.16, 0.16, 0.0, 0.52, 0.02, K.HOLE)
	for x: float in [-0.5, 0.0, 0.5]:
		P.panel(b, f, x - 0.13, x + 0.13, 0.82, 1.06, 0.03, K.GLOW[3])
		P.panel(b, f, x - 0.015, x + 0.015, 0.82, 1.06, 0.04, K.WOOD[0])
	P.panel(b, f, -0.8, 0.8, 0.68, 0.76, 0.03, K.RED[2], Surf.PLASTER)
	for s in [-1.0, 1.0]:  # the sternposts sweep up and over
		K.beam(b, c + Vector3(s * 0.94, 1.26, 0.3), c + Vector3(s * 0.98, 1.66, 0.0), 0.12, K.WOOD, 176)
		K.beam(b, c + Vector3(s * 0.98, 1.66, 0.0), c + Vector3(s * 0.8, 1.94, -0.36), 0.1, K.WOOD, 177)
	K.sheet(b, c + Vector3(-0.9, 1.68, -0.5), c + Vector3(0.9, 1.68, -0.5), c + Vector3(-0.96, 1.36, 0.42), c + Vector3(0.96, 1.36, 0.42), 0.08, [Color("4a2428"), Color("5c2a2c"), Color("6e3232"), Color("803a38"), Color("8e4440")], 178, null, 5, 3)
	# on its ridge their trident of green bronze, as tall as a man, weed hanging from it
	var tri := c + Vector3(0, 2.02, -0.3)
	K.beam(b, c + Vector3(0, 1.4, -0.3), tri, 0.08, Lair.BRONZE, 180)
	K.beam(b, tri - Vector3(0.27, 0, 0), tri + Vector3(0.27, 0, 0), 0.09, Lair.PATINA, 181)
	for e: float in [-1.0, 0.0, 1.0]:
		var tip := tri + Vector3(e * 0.24, 0.46 if e else 0.58, 0)
		K.beam(b, tri + Vector3(e * 0.24, 0, 0), tip, 0.08, Lair.PATINA, 182)
		K.cyl(b, tip - Vector3(0, 0.04, 0), tip + Vector3(0, 0.16, 0), 0.09, 0.0, Lair.BRONZE, 183, null, 4)
	for e: float in [-0.16, 0.14]:
		K.beam(b, tri + Vector3(e, 0, 0.04), tri + Vector3(e * 1.2, -0.3 - e, 0.05), 0.05, Lair.KELP, 184)
	# the lookout
	var l := Vector3(-1.7, 0, -0.86)
	for i in 4:
		var d := Vector3([-1, 1, 1, -1][i], 0, [-1, -1, 1, 1][i])
		K.beam(b, l + d * 0.36, l + d * (0.24 + 0.05 * (i % 2)) + Vector3(0.05, 1.4, 0), 0.1, K.BARK, 184 + i, K.mass(-0.2, 2.0))
	K.block(b, Transform3D(Basis(), l + Vector3(0.03, 1.4, 0)), Vector3(0.8, 0.07, 0.8), K.WOOD, 188)
	K.cyl(b, l + Vector3(0.03, 1.94, 0), l + Vector3(0.03, 2.3, 0), 0.56, 0.05, K.REED, 189, null, 8, K.WOOD[0], null, 0.4)
	for i in 4:
		var d := Vector3([-1, 1, 1, -1][i], 0, [-1, -1, 1, 1][i])
		K.beam(b, l + d * 0.32 + Vector3(0.03, 1.44, 0), l + d * 0.32 + Vector3(0.03, 1.98, 0), 0.06, K.WOOD, 190 + i)
	P.ladder(b, l + Vector3(0.42, 0, 0.66), l + Vector3(0.24, 1.42, 0.4), 194, 6)
	# the den, the loot under a sail, the fire with its spit
	K.cyl(b, Vector3(1.72, 0, 0.62), Vector3(1.72, 0.92, 0.62), 0.5, 0.06, T.TURF, 200, null, 9, null, null, 0.5)
	P.face(b, [Vector3(1.5, 0.02, 1.12), Vector3(1.84, 0.02, 1.14), Vector3(1.68, 0.54, 0.84)], K.HOLE, Vector3(0, 0.4, 1))
	K.sheet(b, Vector3(-2.1, 0.9, 0.0), Vector3(-1.06, 0.8, 0.0), Vector3(-2.1, 0.44, 0.86), Vector3(-1.06, 0.4, 0.86), 0.06, K.CLOTH, 204, null, 4, 3)
	for q: Array in [[-1.08, 0.86, 0.38], [-2.08, 0.86, 0.42]]:
		K.beam(b, Vector3(q[0], 0, q[1]), Vector3(q[0], q[2], q[1]), 0.06, K.WOOD, 206)
	P.crate(b, Vector3(-1.78, 0, 0.42), 0.34, 0.2, 208)
	K.block(b, Transform3D(Basis(), Vector3(-1.28, 0, 0.62)), Vector3(0.4, 0.22, 0.26), K.WOOD, 210)
	K.lump(b, Vector3(-1.28, 0.2, 0.62), Vector3(0.17, 0.12, 0.1), T.BRONZE, 211, null, 7, 2)
	P.amphora(b, Vector3(-0.92, 0, 0.98), Vector3(0.5, 0.8, 0).normalized(), 212)
	K.fire(b, Vector3(-0.42, 0, 0.36), 1.3, 214)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(-0.42 + s * 0.38, 0, 0.36), Vector3(-0.42 + s * 0.38, 0.46, 0.36), 0.06, K.WOOD, 230)
	K.beam(b, Vector3(-0.86, 0.46, 0.36), Vector3(0.02, 0.46, 0.36), 0.05, K.METAL, 231)
	K.cyl(b, Vector3(-0.6, 0.46, 0.36), Vector3(-0.24, 0.46, 0.36), 0.1, 0.1, T.LOAF, 232, null, 7, T.LOAF[1], T.LOAF[1])
	_plunder(b, m)
	b.spot = Vector3(0.2, 0, 0.8)


## What makes it the Telchines': a great shell over the gate, sea-green fire, shields of the robbed hung out in front,
## and round the yard their spoils and tridents.
static func _plunder(b: Models.Builder, m: K.Mass) -> void:
	# two ropes hold the trunks of the front together, planks nailed where one broke
	for run: Array in [[-2.2, -0.4], [0.46, 2.2]]:
		for y: float in [0.3, 0.58]:
			K.beam(b, Vector3(run[0], y, 1.53), Vector3(run[1], y + 0.02, 1.55), 0.06, P.ROPE, 300 + int(y * 10), m)
	for q: Array in [[-0.98, 0.5, 0.14], [1.62, 0.42, -0.12]]:
		K.block(b, Transform3D(Basis(Vector3.BACK, q[2]), Vector3(q[0], q[1] - 0.06, 1.58)), Vector3(0.62, 0.13, 0.06), Lair.GREY, 306, m)
	for q: Array in [[-1.86, 0.46, K.RED], [-1.42, 0.5, P.BLUE], [0.86, 0.5, P.OCHRE], [1.18, 0.44, K.RED]]:
		K.face_round(b, Vector3(q[0], q[1], 1.62), Vector3(0, 0.12, 1).normalized(), 0.2, Lair.BRONZE[2], 310, 9)
		K.face_round(b, Vector3(q[0], q[1], 1.635), Vector3(0, 0.12, 1).normalized(), 0.15, q[2][2], 311, 9)
		K.face_round(b, Vector3(q[0], q[1], 1.65), Vector3(0, 0.12, 1).normalized(), 0.055, Lair.BRONZE[4], 312, 6)
	# over the gate the shell, on its posts bowls of green fire, black cloths down both
	Lair.scallop(b, Transform3D(Basis(), Vector3(0.03, 1.36, 1.44)), 0.42, 320)
	for s in [-1.0, 1.0]:
		var top := Vector3(0.03 + s * 0.4, 1.34, 1.4)
		K.cyl(b, top, top + Vector3(0, 0.13, 0), 0.08, 0.17, Lair.PATINA, 324, null, 7, null, SEAFIRE[1])
		seafire(b, top + Vector3(0, 0.1, 0), 0.72, 326 + int(s))
		var f := Transform3D(Basis(), Vector3(0.03 + s * 0.6, 0, 1.56))
		P.panel(b, f, -0.12, 0.12, 0.5, 1.2, 0.0, Lair.HULL[2], Surf.PLASTER)
		P.panel(b, f, -0.12, 0.12, 0.56, 0.62, 0.012, Lair.PATINA[3], Surf.PLASTER)
		K.beam(b, f * Vector3(-0.16, 1.2, 0), f * Vector3(0.16, 1.2, 0), 0.05, K.WOOD, 330)
	# heads of hounds in green bronze on three of the tall trunks
	for p: Vector3 in [Vector3(-2.2, 1.18, 1.36), Vector3(2.16, 1.2, 1.36), Vector3(-0.5, 1.16, 1.42)]:
		Lair.hound(b, Transform3D(Basis(), p), 0.62, Lair.PATINA, 334)
	# tridents leaning by the gate, a barrel of bolts, sacks and a chest, coins spilling
	K.beam(b, Vector3(0.72, 0.5, 1.12), Vector3(1.32, 0.5, 1.12), 0.06, K.WOOD, 340)
	for x: float in [0.74, 1.3]:
		K.beam(b, Vector3(x, 0, 1.12), Vector3(x, 0.54, 1.12), 0.06, K.WOOD, 341)
	for i in 3:
		var foot := Vector3(0.84 + i * 0.18, 0, 1.24)
		var head := foot + Vector3(0.02, 0.92, -0.2)
		K.beam(b, foot, head, 0.05, Lair.HULL, 343 + i)
		K.beam(b, head - Vector3(0.09, 0, 0), head + Vector3(0.09, 0, 0), 0.05, Lair.PATINA, 344)
		for e in [-1.0, 0.0, 1.0]:
			K.beam(b, head + Vector3(e * 0.085, 0, 0), head + Vector3(e * 0.085, 0.2 if e else 0.25, 0), 0.045, Lair.PATINA, 345)
	T.sacks(b, Vector3(1.96, 0, -0.42), 3, 350)
	P.barrel(b, Vector3(1.94, 0, -0.98), 352)
	P.barrel(b, Vector3(1.66, 0, -1.12), 353)
	T.patch(b, Vector3(-1.24, 0.012, 0.92), 0.26, 0.13, T.BRONZE[3], Surf.PLASTER, 354)
	# fish drying between the lookout and the captain's house
	var a := Vector3(-1.12, 0, -0.62)
	var c := Vector3(-0.42, 0, -0.72)
	for p: Vector3 in [a, c]:
		K.beam(b, p, p + Vector3(0, 0.72, 0), 0.06, K.WOOD, 360)
	K.beam(b, a + Vector3(0, 0.68, 0), c + Vector3(0, 0.68, 0), 0.05, K.WOOD, 361)
	for i in 4:
		K.lump(b, a.lerp(c, (i + 0.6) / 4.2) + Vector3(0, 0.38, 0.02), Vector3(0.045, 0.27, 0.05), Lair.WET, 362 + i, null, 6, 3)
	for k in 2:  # the stolen sail had stripes, and it has been patched
		var x := -1.86 + k * 0.42
		P.face(b, [Vector3(x, 0.925, 0.03), Vector3(x + 0.15, 0.91, 0.03), Vector3(x + 0.15, 0.465, 0.84), Vector3(x, 0.48, 0.84)], K.RED[2], Vector3(0, 1, 0.6), Surf.PLASTER)
	T.dog(b, Vector3(0.52, 0, 0.34), 0.9, Lair.HIDE, 370)
	# green lamps under the stern's roof
	for s in [-1.0, 1.0]:
		K.lump(b, Vector3(0.62 + s * 0.86, 0.98, -0.02), Vector3(0.08, 0.17, 0.08), SEAFIRE.slice(2), 372, null, 6, 3)


## The Telchines' fire burns green.
static func seafire(b: Models.Builder, p: Vector3, s: float, salt: int) -> void:
	for i in 5:
		var turn := i * TAU / 5.0 + salt
		var o := Vector3(cos(turn), 0, sin(turn)) * 0.09 * s if i else Vector3.ZERO
		K.cyl(b, p + o, p + o * 0.4 + Vector3(0, (0.42 if i == 0 else 0.26) * s, 0), 0.09 * s, 0.01, [SEAFIRE[4 if i == 0 else 2 + i % 2]], salt + i, null, 5)
