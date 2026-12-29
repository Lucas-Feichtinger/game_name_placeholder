extends RefCounted
## The silkworm house, 2x2: one tall warm house in the middle of the plot, three floors, each with its own green roof and
## open louvres, for the worms want air. The work hangs on it all round: a gallery of trays along the front, straw frames
## full of cocoons leaning at its left side, the cauldron and the reel at its right.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const COCOON := [Color("b0a070"), Color("ccbc8a"), Color("dccfa2"), Color("e4dab6"), Color("eae2c6")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var x0 := -0.7
	var x1 := 0.66
	var s := E.hall(b, x0, x1, -1.04, 0.02, 0.8, 10)
	E.doors(b, s[0][0], 0.68, 0.08, 0.4, 0.54, true)
	E.skirt(b, Vector3(-0.02, 0.82, -0.51), Vector2(0.98, 0.82), Vector2(0.56, 0.42), 0.24, 20, 0.13)
	var m := E.hall(b, x0 + 0.1, x1 - 0.1, -0.94, -0.08, 1.52, 50, 1.02)
	_louvres(b, m, 1.1, 0.3, 60)
	E.skirt(b, Vector3(-0.02, 1.54, -0.51), Vector2(0.86, 0.7), Vector2(0.46, 0.32), 0.22, 70, 0.13)
	var t := E.hall(b, x0 + 0.22, x1 - 0.22, -0.84, -0.18, 2.06, 90, 1.72)
	_louvres(b, t, 1.77, 0.2, 100)
	E.glazed(b, x0 + 0.22, x1 - 0.22, -0.84, -0.18, 2.08, 0.46, 110, 0.4, 0.22)
	# trays on a long stand before the door's left, white with worms
	for x: float in [-1.36, -0.42]:
		K.beam(b, Vector3(x, 0, 0.5), Vector3(x, 0.78, 0.5), 0.06, E.DRY, 150)
	for k in 2:
		for i in 2:
			E.tray(b, Vector3(-1.12 + i * 0.46, 0.14 + k * 0.34, 0.5), 0.23, [Color("b8c48c"), Color("dfe0c8")][(i + k) % 2], 152 + k * 2 + i)
	E.cane(b, Vector3(-1.44, 0.8, 0.5), Vector3(-0.34, 0.8, 0.5), 0.045, E.DRY, 158, 2)
	# frames of straw, cocoons sitting in them like fruit
	for i in 3:
		P.turned(b, [Vector3(-1.16, 0, -0.86), Vector3(-1.2, 0, -0.26), Vector3(1.2, 0, -1.12)][i], [0.5, 0.3, -0.5][i], func() -> void:
			P.face(b, [Vector3(-0.26, 0.02, 0.12), Vector3(0.26, 0.02, 0.12), Vector3(0.26, 0.82, -0.1), Vector3(-0.26, 0.82, -0.1)], E.FRESH[1], Vector3(0, 0.3, 1), Surf.THATCH)
			P.face(b, [Vector3(-0.26, 0.02, 0.11), Vector3(0.26, 0.02, 0.11), Vector3(0.26, 0.82, -0.11), Vector3(-0.26, 0.82, -0.11)], E.FRESH[0], Vector3(0, 0, -1), Surf.THATCH)
			for x: float in [-0.27, 0.27]:
				K.beam(b, Vector3(x, 0, 0.12), Vector3(x, 0.86, -0.11), 0.05, E.DRY, 160)
			for k in 9:
				var p := Vector3(-0.16 + (k % 3) * 0.16, 0.16 + (k / 3) * 0.25, 0.09 - (k / 3) * 0.07)
				K.lump(b, p, Vector3(0.065, 0.09, 0.06), COCOON if k % 4 else E.GOLD, 162 + k, null, 5, 1))
	# the cauldron on its hearth, the reel beside it
	var c := Vector3(1.12, 0, 0.42)
	K.cyl(b, c, c + Vector3(0, 0.28, 0), 0.32, 0.28, E.PLINTH, 180, null, 8)
	K.cyl(b, c + Vector3(0, 0.28, 0), c + Vector3(0, 0.44, 0), 0.24, 0.31, K.METAL, 181, null, 8, null, COCOON[2])
	P.panel(b, Transform3D(Basis(), c + Vector3(-0.1, 0, 0.3)), 0.0, 0.2, 0.03, 0.18, 0.02, K.GLOW[3])
	b.vent(c + Vector3(0, 0.46, 0), "steam")
	for z: float in [1.0, 1.36]:
		K.beam(b, Vector3(0.92, 0, z), Vector3(0.92, 0.46, z), 0.07, E.LACQUER, 190)
	K.cyl(b, Vector3(0.92, 0.44, 1.02), Vector3(0.92, 0.44, 1.34), 0.24, 0.24, COCOON, 191, null, 6, E.LACQUER[2], E.LACQUER[3])
	P.basket(b, Vector3(0.36, 0, 1.3), 0.17, COCOON, 194)
	P.basket(b, Vector3(-1.32, 0, 1.24), 0.16, COCOON, 196)
	P.slabs(b, -0.36, 0.4, 0.1, 1.0, 0.02, true, 198)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	P.basket(b, Vector3(-1.2, 0, 0.92), 0.15, P.GREEN, 500)
	P.basket(b, Vector3(-0.86, 0, 1.0), 0.14, T.WOOL, 504)
	E.stone_lantern(b, Vector3(-0.24, 0, 1.38), 508)
	T.cat(b, Vector3(1.3, 0, -0.3), 3.2, T.GOAT, 512)
	b.spot = Vector3(0.62, 0, 0.62)


static func _louvres(b: Models.Builder, sides: Array, y: float, h: float, salt: int) -> void:
	for f: Array in [sides[0], sides[2], sides[3]]:
		P.panel(b, f[0], 0.1, f[1] - 0.1, y, y + h, 0.02, E.PAPER)
		var n := maxi(2, roundi(h / 0.1))
		for i in n:
			P.panel(b, f[0], 0.1, f[1] - 0.1, y + h * (i + 0.1) / n, y + h * (i + 0.55) / n, 0.035, E.LACQUER[1 + (i + salt) % 2])
