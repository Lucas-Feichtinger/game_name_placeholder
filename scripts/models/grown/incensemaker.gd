extends RefCounted
## The incense maker, 2x2: sticks dry in the sun all over the place, spread in red and yellow fans like flowers. Between
## them stand two small straw roofs, set anyhow: under the larger the mortar with its long treadle, under the other the
## bench where the sticks are rolled. A coil of incense burns on a pole to show how good it is.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const RED := [Color("7c2a30"), Color("9c332f"), Color("bc4034"), Color("cf5440"), Color("dc6c50")]
const YELLOW := [Color("a07a28"), Color("c09434"), Color("d8ae44"), Color("e6c25a"), Color("e8ce78")]
const FANS := [[0.42, 0.62, 0.36, 0], [1.16, 0.4, 0.33, 1], [0.98, 1.16, 0.38, 0], [0.16, 1.26, 0.32, 1], [-0.62, 1.24, 0.36, 0], [-1.3, 1.02, 0.3, 1], [1.3, -0.4, 0.28, 0]]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	for i in FANS.size():
		_fan(b, Vector3(FANS[i][0], 0, FANS[i][1]), FANS[i][2], YELLOW if FANS[i][3] else RED, 10 + i * 10)
	P.turned(b, Vector3(-0.78, 0, -0.6), 0.18, func() -> void: _mortar(b))
	P.turned(b, Vector3(0.86, 0, -1.08), -0.2, func() -> void: _bench(b))
	var at := Vector3(0.12, 0, -0.42)  # the coil
	E.cane(b, at, at + Vector3(0, 1.3, 0), 0.05, E.DRY, 160, 3)
	E.cane(b, at + Vector3(0, 1.26, 0), at + Vector3(0.34, 1.26, 0.06), 0.045, E.DRY, 163, 1)
	for k in 3:
		K.cyl(b, at + Vector3(0.3, 0.84 + k * 0.11, 0.06), at + Vector3(0.3, 0.9 + k * 0.11, 0.06), 0.21 - k * 0.06, 0.2 - k * 0.06, YELLOW, 165 + k, null, 9, YELLOW[1], YELLOW[3])
	b.vent(at + Vector3(0.32, 1.3, 0.04), "hearth")
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	E.stone_lantern(b, Vector3(-1.4, 0, 0.42), 500)
	P.basket(b, Vector3(0.42, 0, 0.12), 0.14, T.PURPLE, 504)
	T.cat(b, Vector3(-1.2, 0, 1.44), 0.5, T.GOAT, 512)
	b.spot = Vector3(-0.42, 0, 0.42)


## A bundle twisted open: sticks out in a ring, tied in the middle, their dyed ends up.
static func _fan(b: Models.Builder, at: Vector3, r: float, ramp: Array, salt: int) -> void:
	var n := 11
	var neck := at + Vector3(0, 0.16, 0)
	for i in n:
		var a0 := i * TAU / n
		var a1 := (i + 0.86) * TAU / n
		var p0 := at + Vector3(cos(a0) * r, 0.34, sin(a0) * r)
		var p1 := at + Vector3(cos(a1) * r, 0.34, sin(a1) * r)
		P.face(b, [neck, p0, p1], ramp[2 + int(K.rnd(i, salt) * 2.9)], Vector3(0, 1, 0.2))
		P.face(b, [p0, p1, p1 - Vector3(0, 0.08, 0), p0 - Vector3(0, 0.08, 0)], ramp[1], p0 - at)
	K.cyl(b, at, neck, r * 0.5, 0.07, E.DRY, salt + 3, null, 7)
	K.lump(b, neck, Vector3(0.08, 0.07, 0.08), ramp, salt + 4, null, 6, 1)


static func _mortar(b: Models.Builder) -> void:
	for x: float in [-0.56, 0.56]:
		for z: float in [-0.42, 0.42]:
			E.cane(b, Vector3(x, -0.1, z), Vector3(x, 0.98, z), 0.06, E.DRY, 100, 2, K.mass(-0.2, 1.2))
	E.thatch(b, -0.56, 0.56, -0.42, 0.42, 1.0, 0.58, 104)
	K.cyl(b, Vector3(-0.34, 0, 0.14), Vector3(-0.34, 0.26, 0.14), 0.2, 0.24, K.STONE, 130, null, 8, null, RED[2])
	K.beam(b, Vector3(-0.36, 0.52, 0.14), Vector3(0.7, 0.24, 0.14), 0.09, K.WOOD, 131)  # trodden at its far end, it falls into the mortar
	K.beam(b, Vector3(-0.34, 0.22, 0.14), Vector3(-0.34, 0.62, 0.14), 0.1, K.WOOD, 132)
	K.block(b, Transform3D(Basis(), Vector3(0.24, 0, 0.14)), Vector3(0.1, 0.32, 0.26), K.WOOD, 133)
	for i in 2:
		K.lump(b, Vector3(0.1 + i * 0.3, 0, -0.26), Vector3(0.16, 0.24, 0.14), K.SACK, 134 + i, null, 6, 2)


static func _bench(b: Models.Builder) -> void:
	for x: float in [-0.46, 0.46]:
		E.cane(b, Vector3(x, -0.1, 0.24), Vector3(x, 0.82, 0.24), 0.055, E.DRY, 140, 2)
		E.cane(b, Vector3(x, -0.1, -0.26), Vector3(x, 0.82, -0.26), 0.055, E.DRY, 142, 2)
	E.thatch(b, -0.46, 0.46, -0.26, 0.24, 0.84, 0.42, 144, E.FRESH, 0.36, 0.16)
	T.table(b, 0.7, 0.34, 0.34, 150)
	for i in 3:
		E.cane(b, Vector3(-0.24 + i * 0.2, 0.38, -0.12), Vector3(-0.24 + i * 0.2, 0.38, 0.16), 0.04, [RED, YELLOW, RED][i], 154 + i, 1)
