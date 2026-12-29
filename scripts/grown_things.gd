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


# --- for the workplaces of the third tier (2026-12-23) -------------------------------------------

const ORE := [Color("2c5648"), Color("3c725c"), Color("529070"), Color("72aa88"), Color("96c2a2")]     # copper ore
const TIN := [Color("44474f"), Color("5c6068"), Color("787c80"), Color("969a9a"), Color("b0b2ae")]
const BRONZE := [Color("6e4426"), Color("935e2e"), Color("b87c3a"), Color("d29c4e"), Color("e4ba6c")]
const PURPLE := [Color("3c2146"), Color("572c60"), Color("74397c"), Color("8f5096"), Color("aa70ae")]
const MARBLE := [Color("a8a4a4"), Color("c4c0bc"), Color("d8d4cc"), Color("e4e0d6"), Color("eae6dc")]
const COAL := [Color("1f1c22"), Color("2a262c"), Color("363238"), Color("464248"), Color("58545a")]
const WOOL := [Color("9a9080"), Color("bcb29e"), Color("d4cab4"), Color("e0d8c4"), Color("e8e2d2")]
const GOAT := [Color("55483e"), Color("6e5e50"), Color("8d7a66"), Color("ab977e"), Color("c4b298")]
const TURF := [Color("566430"), Color("6a7a3a"), Color("809046"), Color("98a454"), Color("aeb664")]


## A sheep or goat, 0.36 at the back, its head to +x.
static func sheep(b: Models.Builder, coat: Array, horns: bool, salt: int) -> void:
	var face_ := BLACK if coat != BLACK else MULE
	var m := K.mass(0.05, 0.42)
	K.cyl(b, Vector3(-0.17, 0.26, 0), Vector3(0.15, 0.27, 0), 0.115 if horns else 0.14, 0.11 if horns else 0.13, coat, salt, m, 7, coat[2], coat[2], 0.35)
	for x: float in [-0.12, 0.1]:
		K.beam(b, Vector3(x, 0, 0), Vector3(x, 0.2, 0), 0.06, face_, salt + 1)
	K.block(b, Transform3D(Basis(Vector3.BACK, -0.4), Vector3(0.21, 0.29, 0)), Vector3(0.13, 0.12, 0.09), coat if horns else face_, salt + 2, m)
	if horns:
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(0.2, 0.41, s * 0.03), Vector3(0.11, 0.5, s * 0.06), 0.045, P.FIELD, salt + 3)


## An open vessel, full of something.
static func vat(b: Models.Builder, at: Vector3, r: float, h: float, ramp: Array, full: Color, salt: int, sides := 10) -> void:
	var m := K.mass(at.y - 0.2, at.y + h + 0.1)
	K.cyl(b, at, at + Vector3(0, h, 0), r * 0.95, r, ramp, salt, m, sides, null, ramp[4])
	K.face_round(b, at + Vector3(0, h + 0.012, 0), Vector3.UP, r * 0.8, full, salt, sides)


static func anvil(b: Models.Builder, at: Vector3, salt: int) -> void:
	K.trunk(b, at, at + Vector3(0, 0.24, 0), 0.15, salt, null, 1, 7)
	K.block(b, Transform3D(Basis(), at + Vector3(0, 0.24, 0)), Vector3(0.14, 0.08, 0.12), K.METAL, salt + 1)
	K.block(b, Transform3D(Basis(), at + Vector3(0.03, 0.32, 0)), Vector3(0.34, 0.08, 0.15), K.METAL, salt + 2, K.mass(0.0, 0.4))


## A pair of bellows on a frame, blowing to +x.
static func bellows(b: Models.Builder, salt: int) -> void:
	K.block(b, Transform3D(Basis(), Vector3(0, 0, 0)), Vector3(0.5, 0.2, 0.3), K.WOOD, salt)
	K.block(b, Transform3D(Basis(Vector3.BACK, 0.05), Vector3(-0.02, 0.2, 0)), Vector3(0.44, 0.14, 0.3), OX, salt + 1)
	K.block(b, Transform3D(Basis(Vector3.BACK, -0.16), Vector3(-0.02, 0.34, 0)), Vector3(0.5, 0.05, 0.32), K.WOOD, salt + 2)
	K.beam(b, Vector3(-0.2, 0.42, 0), Vector3(-0.52, 0.56, 0), 0.06, K.WOOD, salt + 3)
	K.beam(b, Vector3(0.24, 0.24, 0), Vector3(0.5, 0.2, 0), 0.08, K.METAL, salt + 4)


## A wheel of spokes and a wooden rim, its axle along `axis`.
static func wheel(b: Models.Builder, c: Vector3, axis: Vector3, r: float, wide: float, salt: int, paddles := false) -> void:
	var u := axis.cross(Vector3.UP).normalized()
	var m := K.mass(c.y - r - 0.2, c.y + r)
	var n := 10
	for i in n:
		var a0 := i * TAU / n
		var a1 := (i + 1) * TAU / n
		var p0 := c + (u * cos(a0) + Vector3.UP * sin(a0)) * r
		var p1 := c + (u * cos(a1) + Vector3.UP * sin(a1)) * r
		K.beam(b, p0, p1, wide, K.WOOD, salt + i, m)
		if i % 2 == 0 and i < n / 2 + 1:
			K.beam(b, p0, c * 2.0 - p0, 0.06, K.WOOD, salt + 20, m)
		if paddles:
			var o := (p0 - c).normalized()
			P.face(b, [p0 - axis * wide * 0.9, p0 + axis * wide * 0.9, p0 + axis * wide * 0.9 + o * 0.12, p0 - axis * wide * 0.9 + o * 0.12], K.WOOD[3], u * sin(a0) - Vector3.UP * cos(a0))
	K.cyl(b, c - axis * 0.2, c + axis * 0.2, 0.07, 0.07, K.BARK, salt + 30, m, 6, K.WOOD[4], K.WOOD[4])


## The timbered mouth of a mine, its front to +z.
static func mouth(b: Models.Builder, at: Vector3, w: float, h: float, salt: int, ramp := K.BARK) -> void:
	var m := K.mass(-0.3, h + 0.2)
	var f := Transform3D(Basis(), at)
	P.panel(b, f, -w * 0.5, w * 0.5, -0.1, h, -0.05, K.HOLE)
	for s in [-1.0, 1.0]:
		K.beam(b, at + Vector3(s * w * 0.56, 0, 0.04), at + Vector3(s * w * 0.48, h, 0.0), 0.15, ramp, salt + int(s), m)
		K.beam(b, at + Vector3(s * w * 0.46, 0, -0.12), at + Vector3(s * w * 0.4, h, -0.14), 0.1, ramp, salt + 5, m)
	K.beam(b, at + Vector3(-w * 0.72, h + 0.03, 0.02), at + Vector3(w * 0.72, h + 0.03, 0.02), 0.17, ramp, salt + 3, m)


## A stone figure standing on its base; h: the figure alone. `ramp` for the body, `dye` for a painted cloth or null.
static func statue(b: Models.Builder, at: Vector3, h: float, ramp: Array, dye: Variant, salt: int, arm := true) -> void:
	var m := K.mass(at.y - 0.2 * h, at.y + h)
	for s in [-1.0, 1.0]:
		K.beam(b, at + Vector3(s * 0.09 * h, 0, 0), at + Vector3(s * 0.06 * h, h * 0.48, 0), 0.12 * h, ramp, salt + int(s), m)
	K.cyl(b, at + Vector3(0, h * 0.42, 0), at + Vector3(0, h * 0.8, 0), h * 0.105, h * 0.15, ramp, salt + 3, m, 8, null, ramp[3])
	if dye != null:
		K.cyl(b, at + Vector3(0, h * 0.28, 0), at + Vector3(0, h * 0.52, 0), h * 0.18, h * 0.125, dye, salt + 4, m, 8)
	K.lump(b, at + Vector3(0, h * 0.84, 0), Vector3(h * 0.075, h * 0.16, h * 0.08), ramp, salt + 5, m, 7, 3)
	K.beam(b, at + Vector3(-0.15 * h, h * 0.77, 0), at + Vector3(-0.2 * h, h * 0.42, 0.06 * h), 0.08 * h, ramp, salt + 6, m)
	if arm:
		K.beam(b, at + Vector3(0.15 * h, h * 0.77, 0), at + Vector3(0.32 * h, h * 0.98, 0.05 * h), 0.08 * h, ramp, salt + 7, m)
	else:
		K.beam(b, at + Vector3(0.15 * h, h * 0.77, 0), at + Vector3(0.2 * h, h * 0.42, 0.06 * h), 0.08 * h, ramp, salt + 7, m)


## A great round shield, its face along `n`, a ring and a boss of another tone.
static func shield(b: Models.Builder, c: Vector3, n: Vector3, r: float, ramp: Array, mark: Color, salt: int) -> void:
	n = n.normalized()
	K.cyl(b, c, c + n * 0.05, r, r * 0.94, BRONZE, salt, null, 10, BRONZE[1], BRONZE[3])
	K.face_round(b, c + n * 0.056, n, r * 0.78, ramp[2], salt + 1, 10)
	K.face_round(b, c + n * 0.062, n, r * 0.34, mark, salt + 2, 8)


## Helmet, cuirass and greaves on a post: 0.95 tall.
static func panoply(b: Models.Builder, at: Vector3, crest: Array, salt: int) -> void:
	var m := K.mass(at.y - 0.1, at.y + 1.0)
	K.block(b, Transform3D(Basis(), at), Vector3(0.28, 0.06, 0.28), K.WOOD, salt)
	K.beam(b, at + Vector3(0, 0.05, 0), at + Vector3(0, 0.4, 0), 0.07, K.WOOD, salt + 1)
	K.cyl(b, at + Vector3(0, 0.34, 0), at + Vector3(0, 0.66, 0), 0.12, 0.17, BRONZE, salt + 2, m, 8, null, BRONZE[2])
	K.lump(b, at + Vector3(0, 0.7, 0), Vector3(0.1, 0.2, 0.11), BRONZE, salt + 3, m, 7, 3)
	P.panel(b, Transform3D(Basis(), at + Vector3(0, 0.7, 0.112)), -0.035, 0.035, 0.0, 0.09, 0.0, K.HOLE)
	K.block(b, Transform3D(Basis(), at + Vector3(0, 0.87, -0.02)), Vector3(0.05, 0.1, 0.28), crest, salt + 4)


## Ground of one colour with a frayed edge, just over the yard: sand, chips, ash.
static func patch(b: Models.Builder, at: Vector3, rx: float, rz: float, col: Color, surf: int, salt: int) -> void:
	var rim := []
	for i in 11:
		var a := i * TAU / 11.0
		var r := 0.86 + 0.24 * K.rnd(i, salt)
		rim.append(at + Vector3(cos(a) * rx * r, 0.02, -sin(a) * rz * r))
	for i in 11:
		P.face(b, [at + Vector3(0, 0.02, 0), rim[i], rim[(i + 1) % 11]], col, Vector3.UP, surf)

## A date palm: a ringed trunk and a crown of long leaves that hang over.
static func palm(b: Models.Builder, at: Vector3, h: float, salt: int) -> void:
	var m := K.mass(at.y - 0.3, at.y + h)
	var top := at + Vector3(0.1, h, 0)
	for k in 4:
		K.cyl(b, at.lerp(top, k / 4.0), at.lerp(top, (k + 1) / 4.0), 0.095, 0.07, K.BARK, salt + k, m, 6, null, null, 0.35)
	for i in 11:
		var a := i * TAU / 11.0 + 0.2 * K.rnd(i, salt)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.09
		var up := 0.3 - 0.16 * (i % 2)
		var p1 := top + d * 0.32 + Vector3(0, up, 0)
		var p2 := top + d * 0.62 + Vector3(0, up - 0.24, 0)
		var col: Color = P.GREEN[2 + (i + salt) % 3]
		P.face(b, [top, p1 - side, p1 + side], col, Vector3(0, 1, 0) - d * 0.3)
		P.face(b, [p1 - side, p1 + side, p2 + side * 0.2, p2 - side * 0.2], P.GREEN[1 + (i + salt) % 3], Vector3(0, 1, 0) + d * 0.5)
	for i in 3:
		K.lump(b, top + Vector3(cos(i * 2.1), -1.6, sin(i * 2.1)) * 0.1, Vector3(0.07, 0.12, 0.07), P.OCHRE, salt + 20 + i, null, 5, 2)


## A garland of leaves from one point to another, hanging `sag` low, flowers in its middle.
static func garland(b: Models.Builder, from: Vector3, to: Vector3, sag: float, salt: int, parts := 5) -> void:
	var last := from
	for k in range(1, parts + 1):
		var t := float(k) / parts
		var p := from.lerp(to, t) - Vector3(0, sin(t * PI) * sag, 0)
		K.beam(b, last, p, 0.07, P.GREEN, salt + k)
		last = p
	K.lump(b, from.lerp(to, 0.5) - Vector3(0, sag + 0.06, 0), Vector3(0.08, 0.12, 0.07), P.FLOWER, salt + 9, null, 6, 2)


## A bowl of fire on three legs of bronze, h tall.
static func brazier(b: Models.Builder, at: Vector3, h: float, salt: int) -> void:
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		K.beam(b, at + Vector3(cos(a) * 0.15, 0, sin(a) * 0.15), at + Vector3(cos(a) * 0.1, h - 0.08, sin(a) * 0.1), 0.05, BRONZE, salt + i)
	K.cyl(b, at + Vector3(0, h - 0.12, 0), at + Vector3(0, h, 0), 0.08, 0.17, BRONZE, salt + 4, null, 8, null, K.GLOW[3])
	K.fire(b, at + Vector3(0, h, 0), 0.55, salt + 5)


# --- life about the buildings (user, 2026-12-25: "what are some buildings still not updated? do them now") ---------------

## Animals that lie or stand about and belong to the model. `yaw`: which way they look, +x at 0.
static func hen(b: Models.Builder, at: Vector3, yaw: float, dark: bool, salt: int) -> void:
	var c: Array = LOAF.slice(0, 2) + LOAF.slice(0, 2) if dark else P.WHITE.slice(3) + P.WHITE.slice(3)
	var d := Basis(Vector3.UP, yaw)
	K.lump(b, at + Vector3(0, 0.05, 0), Vector3(0.1, 0.13, 0.08), c, salt, null, 6, 2)
	K.block(b, Transform3D(d, at + d * Vector3(0.08, 0.11, 0)), Vector3(0.06, 0.12, 0.05), c, salt + 1)
	K.block(b, Transform3D(d, at + d * Vector3(0.09, 0.23, 0)), Vector3(0.06, 0.045, 0.045), K.RED, salt + 2)


static func cat(b: Models.Builder, at: Vector3, yaw: float, c: Array, salt: int) -> void:
	var d := Basis(Vector3.UP, yaw)
	K.lump(b, at, Vector3(0.09, 0.2, 0.075), c, salt, null, 7, 3)
	K.lump(b, at + d * Vector3(0.05, 0.16, 0), Vector3(0.06, 0.1, 0.058), c, salt + 1, null, 6, 2)
	for s: float in [-1.0, 1.0]:
		P.face(b, [at + d * Vector3(0.05, 0.24, s * 0.012), at + d * Vector3(0.05, 0.24, s * 0.055), at + d * Vector3(0.05, 0.31, s * 0.045)], c[1], d * Vector3(1, 0, 0))
	K.beam(b, at + d * Vector3(-0.07, 0.03, 0), at + d * Vector3(-0.12, 0.03, 0.13), 0.045, c, salt + 2)


static func dog(b: Models.Builder, at: Vector3, yaw: float, c: Array, salt: int) -> void:
	var d := Basis(Vector3.UP, yaw)
	K.beam(b, at + d * Vector3(-0.15, 0.2, 0), at + d * Vector3(0.12, 0.23, 0), 0.12, c, salt)
	for x: float in [-0.13, 0.1]:
		for z: float in [-0.04, 0.04]:
			K.beam(b, at + d * Vector3(x, 0, z), at + d * Vector3(x, 0.19, z), 0.045, c, salt + 1)
	K.block(b, Transform3D(d, at + d * Vector3(0.2, 0.25, 0)), Vector3(0.16, 0.11, 0.1), c, salt + 2)
	K.beam(b, at + d * Vector3(-0.16, 0.24, 0), at + d * Vector3(-0.26, 0.35, 0), 0.045, c, salt + 3)


## Sacks, the third and every one after it on top.
static func sacks(b: Models.Builder, at: Vector3, n: int, salt: int, ramp: Array = K.SACK) -> void:
	for i in n:
		K.lump(b, at + [Vector3(-0.13, 0, 0), Vector3(0.14, 0, 0.04), Vector3(0.0, 0.17, 0.01), Vector3(0.02, 0, 0.22)][i], Vector3(0.15, 0.21, 0.13), ramp, salt + i, null, 7, 3)


## Bricks or ingots in a tidy stack.
static func stack(b: Models.Builder, at: Vector3, wide: int, high: int, size: Vector3, ramp: Array, salt: int) -> void:
	for y in high:
		for x in wide - y % 2:
			K.block(b, Transform3D(Basis(), at + Vector3((x - (wide - y % 2 - 1) * 0.5) * (size.x + 0.012), y * size.y, 0)), size * Vector3(1, 0.96, 1), ramp, salt + y * wide + x, K.mass(-0.2, high * size.y + 0.2))
