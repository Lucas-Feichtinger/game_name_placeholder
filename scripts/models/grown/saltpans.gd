extends RefCounted
## The salt works, 2x2: no house at all. In the middle a tall tower of brushwood under a straw cap, through which the brine
## drips and grows strong; round it, in an uneven ring, the pans from grey water to white salt, and one fire under a
## kettle where the last of it boils away.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const SALT := [Color("9c9a9c"), Color("bebcb8"), Color("d4d2cc"), Color("e2e0d8"), Color("eae8e0")]
const BRUSH := [Color("4a3c30"), Color("645040"), Color("7e6850"), Color("968062"), Color("ac9876")]
const PANS := [[-1.5, -0.62, -1.48, -0.56, "93b4b4", 0], [0.66, 1.52, -1.5, -0.78, "a4bcb8", 0], [0.78, 1.52, -0.66, 0.3, "b8cac2", 1], [0.42, 1.5, 0.46, 1.46, "d6d8cc", 3], [-0.62, 0.3, 0.84, 1.5, "e0dfd4", 2]]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	for k in PANS.size():
		var p: Array = PANS[k]
		E.plot(b, p[0], p[1], p[2], p[3], 0.13, Color(p[4]), Surf.PLAIN, K.WOOD if k % 2 else P.WALL, 0, 10 + k * 5)
		for i: int in p[5]:  # raked into cones
			var at := Vector3(lerpf(p[0] + 0.28, p[1] - 0.26, (i + 0.5) / p[5]), 0.13, lerpf(p[2] + 0.28, p[3] - 0.28, [0.5, 0.0, 1.0][i]))
			K.cyl(b, at, at + Vector3(0, 0.4, 0), 0.24, 0.03, SALT, 40 + k * 3 + i, K.mass(0.0, 0.5), 7)
	_tower(b)
	_kettle(b)
	K.beam(b, Vector3(0.72, 0.16, 1.32), Vector3(1.36, 0.42, 0.7), 0.05, K.WOOD, 60)  # the rake
	K.beam(b, Vector3(0.6, 0.17, 1.22), Vector3(0.84, 0.17, 1.42), 0.07, K.WOOD, 61)
	for i in 3:
		P.basket(b, [Vector3(0.44, 0, 0.2), Vector3(0.56, 0, -0.08), Vector3(-0.86, 0, 1.36)][i], 0.15, SALT, 64 + i * 2)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.sacks(b, Vector3(-0.2, 0, 0.42), 2, 500, P.WHITE)
	E.lantern(b, Vector3(-0.02, 0.98, -0.3), 504)
	b.spot = Vector3(0.22, 0, 0.62)


static func _tower(b: Models.Builder) -> void:
	var c := Vector3(-0.02, 0, -0.52)
	var m := K.mass(-0.2, 1.9)
	for x: float in [-0.44, 0.44]:
		for z: float in [-0.34, 0.34]:
			K.beam(b, c + Vector3(x * 1.2, -0.2, z * 1.2), c + Vector3(x * 0.9, 1.72, z * 0.9), 0.09, K.WOOD, 70, m)
	K.block(b, Transform3D(Basis(), c), Vector3(1.24, 0.16, 1.0), K.WOOD, 74, m)
	P.face(b, [c + Vector3(-0.54, 0.17, -0.42), c + Vector3(0.54, 0.17, -0.42), c + Vector3(0.54, 0.17, 0.42), c + Vector3(-0.54, 0.17, 0.42)], Color("8fb0b0"), Vector3.UP, Surf.PLAIN)
	for k in 4:  # bundles of twigs, layer on layer, white where the salt sets
		var y := 0.34 + k * 0.33
		for i in 5:
			var x := -0.38 + i * 0.19
			var wide := 0.42 - k * 0.02
			K.cyl(b, c + Vector3(x, y + 0.05 * (i % 2), -wide), c + Vector3(x, y + 0.05 * (i % 2), wide), 0.12, 0.13, BRUSH, 80 + k * 7 + i, m, 5, null, SALT[3] if (i + k) % 3 == 0 else BRUSH[3], 0.4)
		K.beam(b, c + Vector3(-0.5, y - 0.1, 0.36), c + Vector3(0.5, y - 0.1, 0.36), 0.06, K.WOOD, 110 + k, m)
	E.thatch(b, c.x - 0.42, c.x + 0.42, c.z - 0.32, c.z + 0.32, 1.74, 0.42, 120, E.STRAW, 0.4)
	P.ladder(b, c + Vector3(-0.98, 0, 0.36), c + Vector3(-0.5, 1.45, 0.3), 140, 6)
	E.cane(b, c + Vector3(0.5, 0.34, 0.1), Vector3(1.0, 0.2, -0.3), 0.05, E.RAW, 145, 2)  # the pipe to the pans


## An iron pan on a mud hearth, steam over it, a mat on two canes against the wind.
static func _kettle(b: Models.Builder) -> void:
	var c := Vector3(-1.04, 0, 0.42)
	K.cyl(b, c, c + Vector3(0, 0.3, 0), 0.4, 0.34, E.LOAM, 150, null, 9)
	K.cyl(b, c + Vector3(0, 0.3, 0), c + Vector3(0, 0.4, 0), 0.34, 0.42, K.METAL, 151, K.mass(0.0, 0.5), 9, null, SALT[2])
	P.panel(b, Transform3D(Basis(), c + Vector3(-0.12, 0, 0.375)), 0.0, 0.24, 0.02, 0.2, 0.02, K.GLOW[2])
	K.lump(b, c + Vector3(0, 0, 0.42), Vector3(0.14, 0.05, 0.08), K.GLOW, 152, null, 6, 1)
	b.vent(c + Vector3(0, 0.44, 0), "steam")
	T.logs(b, Vector3(-1.28, 0, 1.12), 3, 2, 160)
	P.panel(b, Transform3D(Basis(Vector3.UP, 0.25), c + Vector3(-0.5, 0, -0.48)), 0.0, 0.9, 0.0, 0.72, 0.0, K.REED[2])
	P.panel(b, Transform3D(Basis(Vector3.UP, 0.25 + PI), c + Vector3(0.37, 0, -0.71)), 0.0, 0.9, 0.0, 0.72, 0.0, K.REED[1])
	for x: float in [-0.5, 0.37]:
		E.cane(b, c + Vector3(x, 0, -0.48 - (x + 0.5) * 0.26), c + Vector3(x, 0.84, -0.48 - (x + 0.5) * 0.26), 0.05, E.DRY, 170, 2)
