extends RefCounted
## What grows on the fields of the Jade isles, one plant to a mesh, drawn many times over (Crops puts them there): tufts of
## rice and the earth bank round a paddy, bamboo, herbs in five colours, lacquer trees tapped for their sap, mulberry
## bushes. Made of GrownKit's pieces like the buildings. A number at the end of a name is its form.
## Use it with `const GrownCrops := preload("res://scripts/grown_crops.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const E := preload("res://scripts/grown_east.gd")

const FORMS := {"rice": 3, "ricebank": 2, "canes": 3, "shoots": 1, "herb": 5, "tapped": 3, "mulberry": 3, "leafbasket": 1}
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


static func _herb(b: Models.Builder, form: int) -> void:
	K.lump(b, Vector3(0, -0.02, 0), Vector3(0.16, 0.14, 0.15), BAMBOO, form, K.mass(-0.05, 0.3), 6, 1)
	K.lump(b, Vector3(0.01, 0.06, 0), Vector3(0.14, 0.17, 0.13), HERBS[form], form * 7 + 2, K.mass(0.0, 0.24), 6, 2)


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
	for i in 5:
		var a := i * TAU / 5.0 + form
		K.lump(b, Vector3(cos(a) * 0.27, 0.36 + 0.09 * (i % 3), sin(a) * 0.27), Vector3(0.05, 0.07, 0.05), berry, 20 + i, null, 5, 1)
