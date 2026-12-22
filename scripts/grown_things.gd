extends RefCounted
## Things that stand about the workplaces: animals, stalls, looms, vases, sheaves, tables. Made of GrownKit's pieces and
## GrownParts' colours. Those without an `at` are built round the origin, their front to +z: place them with P.turned.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")

const OX := [Color("3a2620"), Color("4c3228"), Color("613f30"), Color("754e3a"), Color("8a6048")]
const MULE := [Color("35302f"), Color("454040"), Color("575150"), Color("6a6462"), Color("7e7875")]
const BLACK := [Color("2c2624"), Color("38302c"), Color("453a34"), Color("52463e"), Color("5e5248")]
const RED_EARTH := [Color("6e3a28"), Color("8a4a32"), Color("a35c3e"), Color("b66e4c"), Color("c68260")]
const FLAX := [Color("8f8354"), Color("a89a64"), Color("bfb078"), Color("d0c28c"), Color("dcd0a0")]
const ROSE := [Color("9a4a3e"), Color("b85e4e"), Color("cc7560"), Color("d98874"), Color("e29c88")]
const LOAF := [Color("8a5528"), Color("a8692f"), Color("c4833c"), Color("d69a4e"), Color("e2b06a")]


## An ox or a mule, 0.62 at the shoulder, its head to +x.
static func beast(b: Models.Builder, ox: bool, salt: int) -> void:
	var c := OX if ox else MULE
	var m := K.mass(-0.1, 0.75)
	K.cyl(b, Vector3(-0.32, 0.46, 0), Vector3(0.26, 0.48, 0), 0.17 if ox else 0.14, 0.18 if ox else 0.15, c, salt, m, 8, c[2], c[2])
	for x: float in [-0.25, 0.2]:
		for z in [-0.09, 0.09]:
			K.beam(b, Vector3(x, 0, z), Vector3(x, 0.38, z), 0.08, c, salt + 1, m)
	if ox:
		K.beam(b, Vector3(0.22, 0.54, 0), Vector3(0.42, 0.55, 0), 0.17, c, salt + 2, m)
		K.block(b, Transform3D(Basis(Vector3.BACK, -0.35), Vector3(0.5, 0.4, 0)), Vector3(0.2, 0.18, 0.15), c, salt + 3, m)
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(0.43, 0.6, s * 0.07), Vector3(0.48, 0.72, s * 0.17), 0.045, P.WHITE, salt + 4)
	else:
		K.beam(b, Vector3(0.22, 0.54, 0), Vector3(0.42, 0.76, 0), 0.12, c, salt + 2, m)
		K.block(b, Transform3D(Basis(Vector3.BACK, -0.6), Vector3(0.5, 0.66, 0)), Vector3(0.24, 0.12, 0.11), c, salt + 3, m)
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(0.42, 0.8, s * 0.04), Vector3(0.4, 0.95, s * 0.06), 0.045, c, salt + 4, m)
		K.beam(b, Vector3(0.2, 0.64, 0), Vector3(0.38, 0.84, 0), 0.05, c.slice(0, 2), salt + 5)
	K.beam(b, Vector3(-0.34, 0.54, 0), Vector3(-0.42, 0.24, 0), 0.045, c, salt + 6, m)


## A market stall: a counter with baskets of goods under a striped awning on four sticks.
static func stall(b: Models.Builder, dye: Color, goods: Array, salt: int) -> void:
	K.block(b, Transform3D(Basis(), Vector3(0, 0, 0.26)), Vector3(0.95, 0.32, 0.28), K.WOOD, salt, K.mass(-0.2, 0.5))
	for i in 4:
		P.basket(b, Vector3(-0.33 + i * 0.22, 0.32, 0.26), 0.105, goods[i % goods.size()], salt + 3 + i * 3)
	for x: float in [-0.5, 0.5]:
		K.beam(b, Vector3(x, 0, -0.34), Vector3(x, 1.0, -0.34), 0.06, K.WOOD, salt + 20)
	P.awning(b, -0.56, 0.56, -0.38, 0.2, 1.05, 0.84, dye, salt + 22)


const FRUIT := [[Color("ec7c30"), Color("f2a044"), Color("f2a044")], [Color("b23c34"), Color("b23c34"), Color("d0604a")], [Color("668646"), Color("7e9c54"), Color("97b066")], [Color("d9b559"), Color("e8cb76"), Color("e8cb76")]]
const FISHES := [[Color("94a2a6"), Color("b6c0c0"), Color("c2cac8")], [Color("d9b559"), Color("e8cb76"), Color("e8cb76")], [Color("94a2a6"), Color("a8b4b6"), Color("b6c0c0")], [Color("4a3f50"), Color("57504c"), Color("66683f")]]
const CLOTHS := [[Color("38597e"), Color("477098"), Color("5a86ab")], [Color("b23c34"), Color("b23c34"), Color("d0604a")], [Color("d9b559"), Color("d9b559"), Color("e8cb76")], [Color("dccaa8"), Color("e7d8b9"), Color("eadfc6")]]


## The upright loom of the Greeks: two leaning posts, the cloth growing down from the top beam, below it the bare
## threads pulled straight by a row of clay weights.
static func loom(b: Models.Builder, dye: Array, salt: int) -> void:
	var m := K.mass(-0.2, 1.1)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(s * 0.32, 0, 0.12), Vector3(s * 0.32, 1.12, -0.08), 0.075, K.WOOD, salt, m)
	K.beam(b, Vector3(-0.38, 1.06, -0.06), Vector3(0.38, 1.06, -0.06), 0.09, K.WOOD, salt + 1, m)
	P.face(b, [Vector3(-0.27, 1.02, 0.0), Vector3(0.27, 1.02, 0.0), Vector3(0.27, 0.56, 0.08), Vector3(-0.27, 0.56, 0.08)], dye[3], Vector3.BACK, PixelArt.Surf.PLASTER)
	P.face(b, [Vector3(-0.27, 0.72, 0.06), Vector3(0.27, 0.72, 0.06), Vector3(0.27, 0.64, 0.075), Vector3(-0.27, 0.64, 0.075)], P.WHITE[4], Vector3.BACK, PixelArt.Surf.PLASTER)
	for i in 5:
		var x := -0.22 + i * 0.11
		K.beam(b, Vector3(x, 0.56, 0.08), Vector3(x, 0.2, 0.12), 0.045, P.WHITE, salt + 3 + i)
		K.block(b, Transform3D(Basis(), Vector3(x, 0.12, 0.13)), Vector3(0.08, 0.1, 0.07), K.CLAY, salt + 9 + i)


## A table of boards on two trestles.
static func table(b: Models.Builder, w: float, d: float, h: float, salt: int) -> void:
	var m := K.mass(-0.2, h + 0.15)
	K.block(b, Transform3D(Basis(), Vector3(0, h - 0.06, 0)), Vector3(w, 0.06, d), K.WOOD, salt, m)
	for x in [-1.0, 1.0]:
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(x * w * 0.38, 0, s * d * 0.42), Vector3(x * w * 0.38, h - 0.04, s * d * 0.2), 0.06, K.WOOD, salt + 1, m)


## A painted vase: black figures on orange, or orange on black. s: 1 is knee-high.
static func vase(b: Models.Builder, at: Vector3, s: float, black: bool, salt: int) -> void:
	var m := K.mass(at.y - 0.1, at.y + 0.6 * s)
	var body := BLACK if black else K.CLAY
	var band := K.CLAY if black else BLACK
	var p := [[0.0, 0.1], [0.08, 0.06], [0.26, 0.17], [0.42, 0.18], [0.52, 0.09], [0.62, 0.07], [0.68, 0.11]]
	for k in p.size() - 1:
		var ramp: Array = band if k in [2, 5] else body
		K.cyl(b, at + Vector3(0, p[k][0] * s, 0), at + Vector3(0, p[k + 1][0] * s, 0), p[k][1] * s, p[k + 1][1] * s, ramp, salt + k, m, 8, null, K.HOLE if k == p.size() - 2 else null)
	for e in [-1.0, 1.0]:
		K.beam(b, at + Vector3(e * 0.15 * s, 0.44 * s, 0), at + Vector3(e * 0.12 * s, 0.6 * s, 0), 0.045 * maxf(1.0, s * 0.8), body, salt + 9)


## Bundles of straw or flax set up against each other to dry, tied at the neck.
static func stook(b: Models.Builder, at: Vector3, s: float, ramp: Array, salt: int) -> void:
	var m := K.mass(at.y - 0.1, at.y + 0.6 * s)
	K.cyl(b, at, at + Vector3(0, 0.36 * s, 0), 0.22 * s, 0.09 * s, ramp, salt, m, 7, null, null, 0.4)
	K.cyl(b, at + Vector3(0, 0.33 * s, 0), at + Vector3(0, 0.39 * s, 0), 0.11 * s, 0.11 * s, P.ROPE, salt + 1, m, 7)
	K.cyl(b, at + Vector3(0, 0.38 * s, 0), at + Vector3(0, 0.58 * s, 0), 0.09 * s, 0.19 * s, ramp, salt + 2, m, 7, null, ramp[4], 0.4)


## Split logs in a neat stack, their ends to the front.
static func logs(b: Models.Builder, at: Vector3, n: int, rows: int, salt: int) -> void:
	for k in rows:
		for i in n - k:
			var c := at + Vector3((i - (n - k - 1) * 0.5) * 0.17, 0.08 + k * 0.14, 0)
			K.trunk(b, c - Vector3(0, 0, 0.2), c + Vector3(0, 0, 0.2), 0.08, salt + i + k * 7, K.mass(-0.2, 0.5), 1, 6)


## A tunic on a stick through its arms, hung from its middle: how clothes were shown and dried.
static func chiton(b: Models.Builder, top: Vector3, dye: Array, salt: int, s := 1.0) -> void:
	for n: float in [1.0, -1.0]:
		var o := Vector3(0, 0, 0.02 * n)
		var c: Color = dye[3] if n > 0 else dye[2]
		P.face(b, [top + Vector3(-0.2, 0, 0) * s + o, top + Vector3(0.2, 0, 0) * s + o, top + Vector3(0.2, -0.12, 0) * s + o, top + Vector3(-0.2, -0.12, 0) * s + o], c, Vector3(0, 0.2, n), PixelArt.Surf.PLASTER)
		P.face(b, [top + Vector3(-0.11, -0.12, 0) * s + o, top + Vector3(0.11, -0.12, 0) * s + o, top + Vector3(0.16, -0.5, 0) * s + o, top + Vector3(-0.16, -0.5, 0) * s + o], c, Vector3(0, 0.2, n), PixelArt.Surf.PLASTER)
		P.face(b, [top + Vector3(-0.12, -0.26, 0) * s + o * 1.5, top + Vector3(0.12, -0.26, 0) * s + o * 1.5, top + Vector3(0.12, -0.31, 0) * s + o * 1.5, top + Vector3(-0.12, -0.31, 0) * s + o * 1.5], P.OCHRE[4], Vector3(0, 0.2, n), PixelArt.Surf.PLASTER)
	var _unused := salt


## Three legs, a rope over a wheel at the top: what heavy blocks hang from. Its middle at the origin.
static func tripod(b: Models.Builder, h: float, foot: float, salt: int) -> void:
	var m := K.mass(-0.2, h)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		K.beam(b, Vector3(cos(a) * foot, -0.1, sin(a) * foot), Vector3(-cos(a) * 0.05, h, -sin(a) * 0.05), 0.1, K.WOOD, salt + i, m)
	K.cyl(b, Vector3(0, h - 0.06, 0), Vector3(0, h + 0.04, 0), 0.13, 0.13, P.ROPE, salt + 4, null, 7)
	K.cyl(b, Vector3(-0.05, h - 0.26, 0), Vector3(0.05, h - 0.26, 0), 0.1, 0.1, K.WOOD, salt + 5, m, 8, K.WOOD[4], K.WOOD[4])


## A squared block of pale stone.
static func block(b: Models.Builder, at: Vector3, size: Vector3, yaw: float, salt: int) -> void:
	K.block(b, Transform3D(Basis(Vector3.UP, yaw), at), size, P.WHITE, salt, K.mass(at.y - 0.4, at.y + size.y + 0.15), 0.25)


## A roof of tiles on posts, open to the front: a gable along x, its back wall plastered.
static func hall(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, h: float, rise: float, posts: int, stone: bool, salt: int) -> void:
	var m := K.mass(-0.3, h + 0.2)
	P.panel(b, Transform3D(Basis(), Vector3(x0, 0, z0 + 0.06)), 0.0, x1 - x0, -0.3, h, 0.0, P.WHITE[1], PixelArt.Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(x1, 0, z0)), 0.0, x1 - x0, -0.3, h, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	for i in maxi(2, roundi((x1 - x0) / 0.8)):
		P.window(b, Transform3D(Basis(Vector3.UP, PI), Vector3(x1, 0, z0)), (x1 - x0) * (i + 0.5) / maxi(2, roundi((x1 - x0) / 0.8)), 0.6, 0.22, 0.28, true, i)
	for s: Array in P.sides(x0, x1, z0, z0 + 0.06).slice(2):
		P.panel(b, s[0], 0.0, s[1], -0.3, h, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	P.gable(b, x0, x1, z0, z1, h, rise, "x", salt)
	P.face(b, [Vector3(x0, h - 0.02, z0), Vector3(x1, h - 0.02, z0), Vector3(x1, h - 0.02, z1), Vector3(x0, h - 0.02, z1)], K.WOOD[0], Vector3.DOWN)
	K.beam(b, Vector3(x0 - 0.05, h - 0.12, z1 - 0.06), Vector3(x1 + 0.05, h - 0.12, z1 - 0.06), 0.12, K.WOOD, salt + 5, m)
	for i in posts:
		var at := Vector3(lerpf(x0 + 0.1, x1 - 0.1, float(i) / (posts - 1)), 0, z1 - 0.06)
		if stone:
			P.column(b, at, h - 0.12, salt + 10 + i)
		else:
			K.beam(b, at, at + Vector3(0, h - 0.12, 0), 0.12, K.WOOD, salt + 10 + i, m)
