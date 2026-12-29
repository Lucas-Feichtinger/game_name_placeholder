extends RefCounted
## What grows on the fields of the Jade isles, and what stands about on fields and pastures everywhere (flocks, hurdles,
## stooks, a scarecrow, troughs, a heron; user, 2026-12-25), one plant to a mesh, drawn many times over (Crops puts them there): tufts of
## rice and the earth bank round a paddy, bamboo, herbs in five colours, lacquer trees tapped for their sap, mulberry
## bushes. Made of GrownKit's pieces like the buildings. A number at the end of a name is its form.
## Use it with `const GrownCrops := preload("res://scripts/grown_crops.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const E := preload("res://scripts/grown_east.gd")
const T := preload("res://scripts/grown_things.gd")

const FORMS := {"rice": 3, "ricebank": 2, "canes": 3, "shoots": 1, "herb": 5, "tapped": 3, "mulberry": 3, "leafbasket": 1,
	"ewe": 4, "nanny": 4, "hurdle": 3, "trough": 1, "haycock": 1, "stook": 2, "flaxstook": 1, "strawman": 2, "grapebasket": 1, "heron": 1}
const BAMBOO := [Color("4a6a30"), Color("5f8438"), Color("789c42"), Color("93b352"), Color("aec868")]
const HERBS := [
	[Color("5c4a78"), Color("7a62a0"), Color("9278b8"), Color("a48ccc"), Color("bca8da")],   # lavender
	[Color("8c6a28"), Color("b48a30"), Color("d0a43c"), Color("e0ba54"), Color("ebd07c")],   # saffron
	[Color("5e7a70"), Color("7c9a8c"), Color("98b2a4"), Color("b2c6b8"), Color("cad8cc")],   # silver
	[Color("3c6638"), Color("528444"), Color("6ca050"), Color("88b862"), Color("a8cc7c")],   # mint
	[Color("7c3448"), Color("a0465a"), Color("be5c70"), Color("d2788a"), Color("e29aa8")]]   # red


## Whether this file has a plant of that name.
static func has(name: String) -> bool:
	return FORMS.has(name.rstrip("0123456789"))


static func build(b: Models.Builder, name: String) -> void:
	var form := int(name.right(1))
	match name.rstrip("0123456789"):
		"rice": _rice(b, form)
		"ricebank": _bank(b, form)
		"canes": _canes(b, form)
		"shoots": _shoots(b)
		"herb": _herb(b, form)
		"tapped": _tapped(b, form)
		"mulberry": _mulberry(b, form)
		"leafbasket":
			P.basket(b, Vector3.ZERO, 0.17, BAMBOO, 5)
		"ewe": _grazer(b, form, T.WOOL if form != 3 else T.BLACK, false)
		"nanny": _grazer(b, form, [T.MULE, GOAT, PIED, GOAT][form], true)
		"hurdle": _hurdle(b, form)
		"trough": _trough(b)
		"haycock":
			K.cyl(b, Vector3(0, -0.04, 0), Vector3(0, 0.3, 0), 0.34, 0.3, K.GRAIN, 3, K.mass(-0.1, 0.75), 9, null, null, 0.3)
			K.cyl(b, Vector3(0, 0.3, 0), Vector3(0.02, 0.68, 0), 0.31, 0.05, K.GRAIN, 4, K.mass(-0.1, 0.75), 9, null, null, 0.3)
			K.beam(b, Vector3(0.02, 0.6, 0), Vector3(0.05, 0.92, 0), 0.05, K.WOOD, 5)
			K.beam(b, Vector3(0.42, 0, 0.12), Vector3(0.22, 0.74, 0.2), 0.05, K.WOOD, 6)  # a fork leans on it
		"stook": T.stook(b, Vector3(0, -0.03, 0), 1.0 + 0.12 * form, K.GRAIN, 3 + form)
		"flaxstook": T.stook(b, Vector3(0, -0.03, 0), 0.95, FLAX, 5)
		"strawman": _strawman(b, form)
		"grapebasket":
			P.basket(b, Vector3.ZERO, 0.17, [Color("3a2148"), Color("50305f"), Color("674178"), Color("7d5590"), Color("966ca6")], 5)
			P.basket(b, Vector3(0.3, 0, 0.12), 0.14, [Color("6b7a34"), Color("84953e"), Color("9fae4c"), Color("b7c35e"), Color("cdd57c")], 9)
		"heron": _heron(b)


const GOAT := [Color("6b4a2b"), Color("86603a"), Color("a27848"), Color("bb925c"), Color("d0ac78")]
const PIED := [Color("8c8272"), Color("aa9f8c"), Color("c4baa4"), Color("d8cfba"), Color("e6dfcc")]
const FLAX := [Color("8d7f4e"), Color("a89a60"), Color("bfb274"), Color("d1c68a"), Color("e0d8a4")]


## A sheep or goat, its head to +x: 0 looks up, 1 and 3 graze, 2 lies in the grass.
static func _grazer(b: Models.Builder, form: int, coat: Array, goat: bool) -> void:
	var skin: Array = coat if goat else (T.MULE if form == 3 else T.BLACK)
	var y := 0.13 if form == 2 else 0.27
	var fat := 0.115 if goat else 0.15
	var m := K.mass(y - 0.2, y + 0.2)
	K.lump(b, Vector3(-0.08, y - fat, 0), Vector3(0.18, fat * 2.0, fat), coat, 3 + form, m, 8, 3)
	K.lump(b, Vector3(0.1, y - fat * 0.95, 0), Vector3(0.16, fat * 1.95, fat * 0.95), coat, 5 + form, m, 8, 3)
	if form != 2:
		for x: float in [-0.15, 0.14]:
			for z: float in [-0.06, 0.06]:
				K.beam(b, Vector3(x, 0, z), Vector3(x, 0.2, z), 0.05, skin, 7)
	var head := [Vector3(0.31, y + 0.13, 0), Vector3(0.33, 0.1, 0.03), Vector3(0.28, y + 0.1, 0.05), Vector3(0.33, 0.1, -0.04)][form] as Vector3
	K.beam(b, Vector3(0.18, y + 0.04, 0), head, 0.1, coat, 9, m)
	var down := form in [1, 3]
	K.block(b, Transform3D(Basis(Vector3.BACK, -1.0 if down else -0.35), head - Vector3(0, 0.05, 0)), Vector3(0.16, 0.11, 0.1), skin, 10, K.mass(head.y - 0.15, head.y + 0.12))
	for z in [-1.0, 1.0]:
		K.beam(b, head + Vector3(-0.05, 0.05, z * 0.04), head + Vector3(-0.08, 0.05, z * 0.11), 0.045, skin, 11)
		if goat:
			K.beam(b, head + Vector3(-0.03, 0.06, z * 0.03), head + Vector3(-0.15, 0.18, z * 0.06), 0.045, P.FIELD, 12)
	if goat:
		K.beam(b, Vector3(-0.24, y + 0.03, 0), Vector3(-0.3, y + 0.11, 0), 0.05, coat, 13)


## A piece of wattle fence, 0.53 long: willow woven round three stakes.
static func _hurdle(b: Models.Builder, form: int) -> void:
	var m := K.mass(-0.1, 0.42)
	for i in 3:
		var x := -0.22 + i * 0.22
		K.beam(b, Vector3(x, -0.08, 0), Vector3(x + 0.02 * (form - 1), 0.4 + 0.05 * K.rnd(i, form), 0), 0.055, K.BARK, i + form * 3, m)
	for k in 3:
		var y := 0.09 + k * 0.105
		for i in 2:
			var side := 0.03 if (i + k + form) % 2 else -0.03
			K.beam(b, Vector3(-0.29 + i * 0.29, y + 0.012 * (form - 1), side), Vector3(0.0 + i * 0.29, y - 0.012 * (form - 1), -side), 0.07, K.WOOD, 4 + i + k * 3, m)


## A hollowed trunk of water for the flock.
static func _trough(b: Models.Builder) -> void:
	for x: float in [-0.3, 0.3]:
		K.block(b, Transform3D(Basis(), Vector3(x, -0.03, 0)), Vector3(0.12, 0.13, 0.34), K.STONE, 3)
	K.block(b, Transform3D(Basis(), Vector3(0, 0.08, 0)), Vector3(0.96, 0.2, 0.32), K.BARK, 4, K.mass(-0.1, 0.32))
	P.face(b, [Vector3(-0.42, 0.285, 0.11), Vector3(0.42, 0.285, 0.11), Vector3(0.42, 0.285, -0.11), Vector3(-0.42, 0.285, -0.11)], Color("5f9fa8"), Vector3.UP)
	P.face(b, [Vector3(-0.3, 0.29, 0.02), Vector3(0.0, 0.29, 0.02), Vector3(0.0, 0.29, -0.05), Vector3(-0.3, 0.29, -0.05)], Color("a5d2cf"), Vector3.UP)


## A scarecrow in an old chiton; the other wears a broad straw hat and a blue coat, for the paddies.
static func _strawman(b: Models.Builder, form: int) -> void:
	var dye: Array = P.BLUE if form else K.RED
	K.beam(b, Vector3(0, -0.1, 0), Vector3(0, 0.86, 0), 0.06, K.WOOD, 3)
	K.beam(b, Vector3(-0.36, 0.62, 0), Vector3(0.36, 0.66, 0), 0.055, K.WOOD, 4)
	K.cyl(b, Vector3(0, 0.26, 0), Vector3(0, 0.7, 0), 0.17, 0.1, dye, 5, K.mass(0.1, 0.8), 7)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(s * 0.06, 0.62, 0), Vector3(s * 0.27, 0.6 + 0.02 * s, 0), 0.12, dye, 6)
		K.lump(b, Vector3(s * 0.35, 0.57, 0), Vector3(0.05, 0.11, 0.05), K.GRAIN, 7, null, 5, 2)
	K.lump(b, Vector3(0, 0.71, 0), Vector3(0.1, 0.2, 0.1), K.SACK, 8, null, 7, 3)
	if form:
		K.cyl(b, Vector3(0, 0.84, 0), Vector3(0, 1.02, 0), 0.26, 0.02, K.GRAIN, 9, null, 9)
	else:
		K.cyl(b, Vector3(0, 0.85, 0), Vector3(0, 0.88, 0), 0.2, 0.2, K.GRAIN, 9, null, 9, K.GRAIN[3])
		K.cyl(b, Vector3(0, 0.88, 0), Vector3(0, 0.97, 0), 0.1, 0.08, K.GRAIN, 10, null, 7, K.GRAIN[4])


## A white heron waiting in the water.
static func _heron(b: Models.Builder) -> void:
	K.beam(b, Vector3(0, -0.05, 0), Vector3(0, 0.26, 0), 0.045, T.BLACK, 2)
	K.lump(b, Vector3(-0.03, 0.22, 0), Vector3(0.15, 0.15, 0.08), P.WHITE, 3, null, 7, 3)
	K.beam(b, Vector3(0.08, 0.32, 0), Vector3(0.14, 0.44, 0), 0.055, P.WHITE, 4)
	K.beam(b, Vector3(0.14, 0.44, 0), Vector3(0.1, 0.56, 0), 0.05, P.WHITE, 5)
	K.beam(b, Vector3(0.09, 0.57, 0), Vector3(0.16, 0.58, 0), 0.065, P.WHITE, 6)
	K.beam(b, Vector3(0.16, 0.58, 0), Vector3(0.29, 0.55, 0), 0.045, P.OCHRE, 7)


## A blade: the shader draws both its sides.
static func _blade(b: Models.Builder, foot: Vector3, tip: Vector3, wide: float, col: Color) -> void:
	var side := (tip - foot).cross(Vector3.BACK).normalized() * wide
	P.face(b, [foot - side, foot + side, tip], col, Vector3(0, 1, 0.5))


## Young rice in a tuft, its tips light; one form already bends under its ears.
static func _rice(b: Models.Builder, form: int) -> void:
	for i in 5:
		var a := (i - 2) * 0.34 + (form - 1) * 0.12
		var tall := 0.27 + 0.07 * K.rnd(i, form + 4)
		_blade(b, Vector3((i - 2) * 0.02, 0, 0.02 * (i % 2)), Vector3(sin(a) * tall * 0.75, cos(a) * tall, 0.05 * (i % 3 - 1)), 0.035, E.RICE[1 + (i + form) % 4])
	if form == 2:
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0.05 * s, 0.24, 0.02), Vector3(0.15 * s, 0.2, 0.05), 0.04, K.GRAIN, 9)


## A piece of the low earth bank that holds the water, grass on its crown.
static func _bank(b: Models.Builder, form: int) -> void:
	var m := K.mass(-0.1, 0.16)
	for i in 2:
		K.lump(b, Vector3(-0.14 + i * 0.28, -0.04, 0), Vector3(0.22, 0.15 + 0.03 * ((i + form) % 2), 0.13), K.EARTH, 3 + i + form * 5, m, 6, 2)
	for i in 3:
		_blade(b, Vector3(-0.18 + i * 0.17, 0.08, 0.03), Vector3(-0.2 + i * 0.18, 0.2, 0.05), 0.03, E.RICE[1 + i % 2])


static func _canes(b: Models.Builder, form: int) -> void:
	for i in 4 - form % 2:
		var a := i * TAU / 4.0 + form
		var foot := Vector3(cos(a) * 0.13, -0.05, sin(a) * 0.13)
		var h := 1.5 + 0.5 * K.rnd(i, form + 11)
		var top := foot + Vector3(cos(a) * 0.17, h, sin(a) * 0.17)
		E.cane(b, foot, top, 0.045, E.RAW if (i + form) % 3 else E.RAW_DARK, 7 + i * 5 + form * 31, 3, K.mass(-0.3, 2.0))
		for k in 3:
			var p := foot.lerp(top, 0.5 + k * 0.23)
			for s in 3:
				var t := s * TAU / 3.0 + i + k * 0.9 + form
				var d := Vector3(cos(t), 0, sin(t)) * (0.3 - 0.04 * k)
				P.face(b, [p + Vector3(0, 0.09, 0), p + d + Vector3(0, -0.13, 0), p + d * 0.45 + Vector3(0, 0.03, 0) + d.rotated(Vector3.UP, 1.57) * 0.35], BAMBOO[1 + (i + k + s) % 4], Vector3(0, 1, 0.3))


## New shoots coming up between the canes.
static func _shoots(b: Models.Builder) -> void:
	for i in 3:
		var at := Vector3(-0.12 + i * 0.12, -0.02, 0.07 * (i % 2))
		K.cyl(b, at, at + Vector3(0.02, 0.2 + 0.09 * (i % 2), 0), 0.055, 0.01, [K.EARTH[1], K.EARTH[2], E.RAW[1], E.RAW[2], E.RAW[3]], 3 + i, null, 5)


## Lavender in spikes, saffron in open cups, bushy sage, mint in tiers, red lilies on stalks.
static func _herb(b: Models.Builder, form: int) -> void:
	var c: Array = HERBS[form]
	var m := K.mass(-0.05, 0.34)
	match form:
		0:
			K.lump(b, Vector3(0, -0.02, 0), Vector3(0.14, 0.15, 0.13), HERBS[2], 1, m, 6, 2)
			for i in 5:
				var a := i * TAU / 5.0
				var foot := Vector3(cos(a) * 0.07, 0.1, sin(a) * 0.07)
				K.cyl(b, foot, foot * 1.7 + Vector3(0, 0.15, 0), 0.045, 0.015, c, 2 + i, m, 5)
		1:
			for i in 5:
				_blade(b, Vector3((i - 2) * 0.03, 0, 0), Vector3((i - 2) * 0.09, 0.15, 0.03 * (i % 2)), 0.03, BAMBOO[1 + i % 3])
			for q: Vector3 in [Vector3(-0.08, 0.1, 0.05), Vector3(0.08, 0.12, 0.03), Vector3(0.0, 0.16, -0.06)]:
				K.cyl(b, q, q + Vector3(0, 0.09, 0), 0.02, 0.07, c, 3, m, 6, c[4], K.RED[3])
		2:
			for q: Vector3 in [Vector3(-0.07, -0.02, 0.03), Vector3(0.08, -0.02, 0.0), Vector3(0.0, 0.03, -0.05)]:
				K.lump(b, q, Vector3(0.09, 0.2, 0.09), c, 4 + int(q.x * 50), m, 6, 2)
		3:
			for k in 3:
				K.cyl(b, Vector3(0, 0.02 + k * 0.09, 0), Vector3(0, 0.12 + k * 0.09, 0), 0.15 - k * 0.04, 0.05, c, 5 + k * 3, m, 6)
		4:
			K.lump(b, Vector3(0, -0.02, 0), Vector3(0.14, 0.12, 0.13), BAMBOO, 6, m, 6, 2)
			for q: Vector3 in [Vector3(-0.08, 0.2, 0.03), Vector3(0.07, 0.25, 0.04), Vector3(0.01, 0.19, -0.07)]:
				K.beam(b, q * Vector3(0.6, 0, 0.6), q, 0.045, BAMBOO, 7)
				K.lump(b, q, Vector3(0.055, 0.09, 0.055), c, 8, m, 6, 2)


## A lacquer tree: a bare pale trunk with dark cuts, a shell cup under them, a flat crown.
static func _tapped(b: Models.Builder, form: int) -> void:
	var bark := [Color("5a5650"), Color("757066"), Color("908a7c"), Color("a8a292"), Color("beb8a6")]
	var lean := Vector3(0.1 * (form - 1), 0, 0.03)
	var m := K.mass(-0.2, 1.1)
	K.cyl(b, Vector3(0, -0.1, 0), lean * 0.5 + Vector3(0, 0.5, 0), 0.095, 0.075, bark, 3 + form, m, 7)
	K.cyl(b, lean * 0.5 + Vector3(0, 0.5, 0), lean + Vector3(0, 0.98, 0), 0.075, 0.055, bark, 5 + form, m, 7)
	for k in 3:  # the cuts, one over the other, black with sap
		var y := 0.24 + k * 0.17
		var c := lean * (y * 0.9)
		for s: float in [-1.0, 1.0]:
			K.beam(b, c + Vector3(0.075 * s, y + 0.05, 0.05), c + Vector3(0, y, 0.088), 0.035, [Color("2c1c1c"), Color("3a2020"), Color("4a2622"), Color("5c2c26"), Color("6e342a")], 8 + k)
	K.lump(b, Vector3(0, 0.14, 0.1), Vector3(0.06, 0.05, 0.05), E.LIME, 12, null, 6, 1)
	for i in 3 + form % 2:
		var a := i * TAU / (3.0 + form % 2) + form
		K.beam(b, lean + Vector3(0, 0.86, 0), lean + Vector3(cos(a) * 0.3, 1.1, sin(a) * 0.3), 0.05, bark, 15 + i, m)
	E.tree(b, lean + Vector3(0, 0.78, 0), 0.72 + 0.08 * form, "plane")


## A clipped mulberry bush on a short stem, dark berries among the leaves.
static func _mulberry(b: Models.Builder, form: int) -> void:
	E.tree(b, Vector3(0, -0.04, 0), 0.78 + 0.09 * form, "plane")
	var berry := [Color("3c1a34"), Color("54243e"), Color("6e2e48"), Color("8a3c54"), Color("a04c60")]
	for i in 8:
		var a := i * TAU / 8.0 + form
		var out := 0.4 - 0.07 * (i % 2)
		K.lump(b, Vector3(cos(a) * out, 0.38 + 0.14 * (i % 2), sin(a) * out), Vector3(0.06, 0.1, 0.06), berry, 20 + i, null, 6, 2)
