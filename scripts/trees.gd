extends RefCounted
## The trees, each kind in a few forms and each form in three versions: 0 close up, 1 from about zoom 60 on, 2 from
## about zoom 205 on. A crown is made of boughs. Every bough is a dark lump with many small sprays of leaves on it; a
## spray faces outwards from its bough and so takes one clean step of the light, which is what makes it look painted.
## Use it with `const Trees := preload("res://scripts/trees.gd")`. The last form of every kind is a young tree.
##
## A form: "wood": the trunk and its branches, [points, thickness at the first point, at the last];
##         "boughs": [middle, radius, height from the middle up].

enum L { NEEDLE, ROUND = 3, OLIVE = 6, UPRIGHT = 9, BROAD = 12, FIR = 15, BLOSSOM = 18, FRUIT = 20 }  # three pictures each, but two of blossom and one of fruit

const CARD := 16
const MOST: Array[int] = [600, 140, 24]  # triangles a tree may have, per version

## leaf: its pictures, size: of a spray, tones: dark to light, inside: the dark of the crown, span: how far down the
## sides of a bough leaves grow (1 all the way round), dots: fruit, how many and in which colours
const KINDS := {
	"pine": {"leaf": L.NEEDLE, "size": Vector2(0.33, 0.27), "span": 0.68, "bark": Color("80543c"), "inside": Color("25402f"),
		"tones": [Color("2c4a33"), Color("3d613b"), Color("527841"), Color("6b8d48"), Color("829d50")]},
	"oak": {"leaf": L.ROUND, "size": Vector2(0.28, 0.25), "span": 0.86, "bark": Color("5c4a3e"), "inside": Color("1d362f"),
		"tones": [Color("213f36"), Color("2d533e"), Color("3c6745"), Color("4f7b4c"), Color("678d56")]},
	"cypress": {"leaf": L.UPRIGHT, "size": Vector2(0.21, 0.34), "span": 0.95, "bark": Color("6a5140"), "inside": Color("1c352d"),
		"tones": [Color("1f3d31"), Color("294f37"), Color("38623d"), Color("4a7543"), Color("61884b")]},
	"olive": {"leaf": L.OLIVE, "size": Vector2(0.3, 0.26), "span": 0.82, "bark": Color("76675a"), "inside": Color("4b5a45"),
		"tones": [Color("4f664f"), Color("637a5a"), Color("788c66"), Color("8e9d74"), Color("a4ae86")], "dots": [7, Color("3c3346")]},
	"plane": {"leaf": L.BROAD, "size": Vector2(0.4, 0.36), "span": 0.82, "bark": Color("b3a68c"), "inside": Color("35532f"),
		"tones": [Color("365a34"), Color("47703a"), Color("5b8541"), Color("70984a"), Color("85a854")]},
	"poplar": {"leaf": L.ROUND, "size": Vector2(0.24, 0.24), "span": 0.95, "bark": Color("cfcab9"), "inside": Color("47604a"),
		"tones": [Color("46664e"), Color("5b7c5c"), Color("73946d"), Color("8ea881"), Color("acbe9a")]},
	"fir": {"leaf": L.FIR, "size": Vector2(0.42, 0.27), "span": 0.6, "bark": Color("5b4a42"), "inside": Color("17302f"),
		"tones": [Color("16322f"), Color("21453d"), Color("30594a"), Color("467155"), Color("618a63")]},
	"strawberry": {"leaf": L.ROUND, "size": Vector2(0.23, 0.2), "span": 0.86, "bark": Color("8f4a35"), "inside": Color("27482c"),
		"tones": [Color("2d5232"), Color("3f6a38"), Color("568440"), Color("71994a"), Color("8dae57")], "dots": [16, Color("d8452c"), Color("f0902f"), Color("d8452c")]},
	"almond": {"leaf": L.BLOSSOM, "size": Vector2(0.26, 0.23), "span": 0.86, "bark": Color("5f4a44"), "inside": Color("9a6b7c"),
		"tones": [Color("b98296"), Color("d09fae"), Color("e3bcc5"), Color("f0d4d7"), Color("faeae6")]},
}

static var _forms := {}
static var _meshes := {}
static var _mat: ShaderMaterial


## How many forms a kind has; the last one is the young tree.
static func count(kind: String) -> int:
	return forms()[kind].size()


static func forms() -> Dictionary:
	if _forms.is_empty():
		_forms = _all_forms()
	return _forms


static func mesh(kind: String, form: int, far := 0) -> ArrayMesh:
	var key := "%s%d_%d" % [kind, form, far]
	if not _meshes.has(key):
		_meshes[key] = _build(kind, form, far)
	return _meshes[key]


## The same light and the same shader as for everything else, with leaf pictures of their own.
static func material() -> ShaderMaterial:
	if _mat == null:
		var images: Array[Image] = []
		for id in 21:
			images.append(_picture(id))
		var leaves := Texture2DArray.new()
		leaves.create_from_images(images)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/world.gdshader")
		_mat.set_shader_parameter("surfaces", PixelArt.surfaces())
		_mat.set_shader_parameter("cards", leaves)
		_mat.set_shader_parameter("sway", 0.022)
	return _mat


# --- the forms -----------------------------------------------------------------------------

static func _all_forms() -> Dictionary:
	var v := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	return {
		"pine": [
			{"wood": [[[v.call(0, 0, 0), v.call(0.03, 0.7, 0), v.call(0.1, 1.3, 0.02)], 0.1, 0.06]],  # an umbrella
				"boughs": [[v.call(0.1, 2.08, -0.06), 0.5, 0.2], [v.call(-0.6, 1.84, 0.12), 0.4, 0.15], [v.call(0.8, 1.82, 0.12), 0.4, 0.15],
					[v.call(0.36, 1.86, -0.64), 0.38, 0.14], [v.call(0.14, 1.74, 0.62), 0.42, 0.15], [v.call(-0.42, 1.94, -0.5), 0.36, 0.14]]},
			{"wood": [[[v.call(-0.3, 0, 0), v.call(-0.16, 0.6, 0.02), v.call(0.2, 1.22, 0)], 0.1, 0.055]],  # bent by the wind
				"boughs": [[v.call(0.42, 1.92, 0), 0.48, 0.18], [v.call(1.08, 1.74, 0.1), 0.42, 0.14], [v.call(0.58, 1.68, 0.56), 0.38, 0.14],
					[v.call(0.74, 1.76, -0.54), 0.36, 0.14], [v.call(-0.2, 1.66, 0.08), 0.32, 0.12]]},
			{"wood": [[[v.call(0, 0, 0), v.call(-0.16, 0.62, 0.02), v.call(-0.42, 1.34, 0)], 0.09, 0.05], [[v.call(0.04, 0.1, 0), v.call(0.3, 0.8, 0), v.call(0.5, 1.5, -0.05)], 0.075, 0.045]],
				"boughs": [[v.call(-0.48, 1.94, 0), 0.46, 0.18], [v.call(-0.96, 1.7, 0.14), 0.34, 0.13], [v.call(-0.38, 1.66, 0.52), 0.36, 0.13],
					[v.call(0.58, 2.16, -0.1), 0.48, 0.18], [v.call(1.04, 1.94, 0.1), 0.34, 0.13], [v.call(0.5, 1.9, 0.46), 0.34, 0.13], [v.call(0.2, 1.92, -0.56), 0.32, 0.13]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.02, 0.55, 0)], 0.05, 0.035]],
				"boughs": [[v.call(0.02, 0.92, 0), 0.3, 0.24], [v.call(-0.2, 0.7, 0.1), 0.24, 0.15], [v.call(0.24, 0.72, 0.02), 0.24, 0.15]]},
		],
		"oak": [
			{"wood": [[[v.call(0, 0, 0), v.call(0.02, 0.5, 0), v.call(0, 0.85, 0)], 0.11, 0.07]],  # round
				"boughs": [[v.call(0, 1.4, -0.05), 0.5, 0.4], [v.call(-0.48, 1.05, 0.12), 0.42, 0.32], [v.call(0.5, 1.08, 0.06), 0.42, 0.33],
					[v.call(0.06, 0.94, 0.48), 0.42, 0.3], [v.call(0.04, 1.04, -0.5), 0.42, 0.32]]},
			{"wood": [[[v.call(-0.06, 0, 0), v.call(-0.34, 0.6, 0.06)], 0.085, 0.055], [[v.call(0.04, 0, 0.02), v.call(0.06, 0.75, -0.06)], 0.08, 0.05], [[v.call(0.1, 0, 0), v.call(0.44, 0.58, 0.04)], 0.08, 0.05]],
				"boughs": [[v.call(-0.58, 0.98, 0.08), 0.46, 0.34], [v.call(0.04, 1.26, -0.12), 0.48, 0.36], [v.call(0.66, 1.0, 0.04), 0.46, 0.34],
					[v.call(-0.14, 0.86, 0.46), 0.38, 0.27], [v.call(0.34, 0.82, 0.46), 0.34, 0.25], [v.call(-0.3, 0.98, -0.46), 0.36, 0.28]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.08, 0.6, 0), v.call(-0.02, 1.1, 0)], 0.1, 0.06]],  # taller, its top to one side
				"boughs": [[v.call(-0.12, 1.62, 0), 0.42, 0.36], [v.call(0.34, 1.32, 0.12), 0.42, 0.32], [v.call(-0.46, 1.18, 0.1), 0.38, 0.3],
					[v.call(0.1, 1.02, 0.4), 0.38, 0.28], [v.call(0.08, 1.2, -0.42), 0.38, 0.3]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0, 0.4, 0)], 0.05, 0.035]],
				"boughs": [[v.call(0, 0.74, 0), 0.3, 0.27], [v.call(0.17, 0.54, 0.1), 0.24, 0.18], [v.call(-0.18, 0.56, 0.04), 0.24, 0.18]]},
		],
		"cypress": [
			{"wood": [[[v.call(0, 0, 0), v.call(0, 0.4, 0)], 0.06, 0.05]],  # slim
				"boughs": [[v.call(0, 0.62, 0), 0.22, 0.46], [v.call(0.01, 1.2, 0), 0.23, 0.55], [v.call(0, 1.82, 0), 0.165, 0.52], [v.call(0, 2.32, 0), 0.085, 0.36]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0, 0.4, 0)], 0.08, 0.06]],  # broad and shaggy
				"boughs": [[v.call(-0.06, 0.62, 0.05), 0.34, 0.46], [v.call(0.12, 1.0, -0.04), 0.33, 0.52], [v.call(-0.07, 1.44, 0.02), 0.27, 0.5], [v.call(0.04, 1.9, 0), 0.18, 0.44], [v.call(0.02, 2.26, 0), 0.09, 0.26]]},
			{"wood": [[[v.call(-0.2, 0, 0), v.call(-0.2, 0.4, 0)], 0.055, 0.045], [[v.call(0.26, 0, 0.14), v.call(0.26, 0.4, 0.14)], 0.05, 0.04]],  # a pair
				"boughs": [[v.call(-0.2, 0.66, 0), 0.22, 0.48], [v.call(-0.2, 1.34, 0), 0.21, 0.6], [v.call(-0.19, 2.02, 0), 0.14, 0.56], [v.call(-0.19, 2.52, 0), 0.07, 0.3],
					[v.call(0.26, 0.58, 0.14), 0.19, 0.42], [v.call(0.26, 1.08, 0.14), 0.175, 0.48], [v.call(0.26, 1.58, 0.14), 0.095, 0.4]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0, 0.2, 0)], 0.035, 0.03]],
				"boughs": [[v.call(0, 0.4, 0), 0.14, 0.28], [v.call(0, 0.72, 0), 0.11, 0.32], [v.call(0, 0.98, 0), 0.055, 0.18]]},
		],
		"olive": [
			{"wood": [[[v.call(-0.05, 0, 0), v.call(-0.1, 0.28, 0.03), v.call(-0.3, 0.72, 0.02)], 0.13, 0.05], [[v.call(0.07, 0, 0.02), v.call(0.1, 0.3, -0.02), v.call(0.36, 0.7, 0.04)], 0.12, 0.05]],  # old, its trunk split
				"boughs": [[v.call(-0.48, 1.02, 0.06), 0.34, 0.24], [v.call(0.52, 1.0, 0.1), 0.34, 0.23], [v.call(0.04, 1.28, -0.16), 0.36, 0.24], [v.call(0.06, 0.94, 0.42), 0.28, 0.18]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.05, 0.22, 0), v.call(-0.02, 0.46, 0)], 0.16, 0.09]],  # wide
				"boughs": [[v.call(-0.62, 0.9, 0.04), 0.34, 0.22], [v.call(0.62, 0.92, 0), 0.34, 0.22], [v.call(-0.14, 1.16, -0.1), 0.34, 0.23], [v.call(0.26, 0.86, 0.42), 0.28, 0.18], [v.call(0.22, 1.1, -0.46), 0.28, 0.2]]},
			{"wood": [[[v.call(-0.22, 0, 0), v.call(-0.16, 0.3, 0.02), v.call(0.14, 0.66, 0)], 0.14, 0.07]],  # leaning
				"boughs": [[v.call(0.34, 1.16, 0), 0.36, 0.25], [v.call(0.76, 0.9, 0.12), 0.3, 0.2], [v.call(-0.14, 0.98, 0.1), 0.3, 0.2], [v.call(0.3, 0.88, 0.42), 0.26, 0.17]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.03, 0.34, 0)], 0.055, 0.04]],
				"boughs": [[v.call(0.02, 0.74, 0), 0.26, 0.19], [v.call(-0.18, 0.56, 0.08), 0.2, 0.13], [v.call(0.22, 0.58, 0.04), 0.2, 0.13]]},
		],
		"plane": [
			{"wood": [[[v.call(0, 0, 0), v.call(0.03, 0.5, 0), v.call(0, 1.05, 0)], 0.19, 0.12]],  # huge and round
				"boughs": [[v.call(0, 2.3, -0.05), 0.7, 0.5], [v.call(-0.84, 1.8, 0.1), 0.6, 0.42], [v.call(0.86, 1.84, 0.02), 0.6, 0.42], [v.call(0.1, 1.64, 0.8), 0.58, 0.38], [v.call(0.06, 1.84, -0.8), 0.58, 0.4]]},
			{"wood": [[[v.call(0, 0, 0), v.call(-0.04, 0.45, 0), v.call(0.06, 0.85, 0)], 0.21, 0.14]],  # old and spreading
				"boughs": [[v.call(0.1, 1.94, -0.1), 0.66, 0.42], [v.call(-0.96, 1.5, 0.08), 0.56, 0.36], [v.call(1.1, 1.56, 0.1), 0.56, 0.36], [v.call(-0.3, 1.42, 0.82), 0.52, 0.33], [v.call(0.62, 1.4, 0.8), 0.46, 0.3], [v.call(-0.3, 1.64, -0.8), 0.52, 0.34]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.04, 0.4, 0)], 0.07, 0.05]],
				"boughs": [[v.call(0.02, 0.84, 0), 0.34, 0.3], [v.call(-0.22, 0.64, 0.1), 0.26, 0.2], [v.call(0.26, 0.66, 0.04), 0.26, 0.2]]},
		],
		"poplar": [
			{"wood": [[[v.call(0, 0, 0), v.call(0.02, 0.9, 0)], 0.085, 0.06]],  # tall
				"boughs": [[v.call(0.02, 1.0, 0.02), 0.3, 0.4], [v.call(-0.05, 1.56, 0), 0.33, 0.5], [v.call(0.05, 2.14, 0), 0.27, 0.48], [v.call(0, 2.64, 0), 0.17, 0.4]]},
			{"wood": [[[v.call(0, 0, 0), v.call(-0.05, 0.6, 0), v.call(-0.16, 1.2, 0)], 0.08, 0.05], [[v.call(-0.04, 0.5, 0), v.call(0.24, 1.1, 0.02)], 0.055, 0.04]],  # forked
				"boughs": [[v.call(-0.22, 1.3, 0), 0.3, 0.44], [v.call(-0.24, 1.96, 0), 0.25, 0.46], [v.call(-0.22, 2.42, 0), 0.14, 0.34], [v.call(0.3, 1.2, 0.04), 0.27, 0.4], [v.call(0.32, 1.74, 0.02), 0.2, 0.4]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0, 0.45, 0)], 0.04, 0.03]],
				"boughs": [[v.call(0, 0.56, 0), 0.18, 0.24], [v.call(0.01, 0.9, 0), 0.14, 0.28]]},
		],
		"fir": [
			{"wood": [[[v.call(0, 0, 0), v.call(0, 0.5, 0)], 0.085, 0.07]],  # full
				"boughs": [[v.call(0, 0.5, 0), 0.72, 0.36], [v.call(0, 0.94, 0), 0.6, 0.36], [v.call(0, 1.38, 0), 0.47, 0.36], [v.call(0, 1.8, 0), 0.34, 0.34], [v.call(0, 2.18, 0), 0.21, 0.32], [v.call(0, 2.5, 0), 0.09, 0.28]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0, 0.7, 0)], 0.08, 0.065]],  # slim, bare at the foot
				"boughs": [[v.call(0.02, 0.8, 0), 0.5, 0.32], [v.call(-0.02, 1.22, 0), 0.44, 0.33], [v.call(0.02, 1.62, 0), 0.34, 0.32], [v.call(0, 1.98, 0), 0.24, 0.3], [v.call(0, 2.3, 0), 0.12, 0.28]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.05, 1.2, 0), v.call(0.12, 2.32, 0)], 0.085, 0.03], [[v.call(0.1, 2.0, 0), v.call(0.3, 2.16, 0.04)], 0.025, 0.012]],  # old, a storm left its top bare
				"boughs": [[v.call(0.05, 0.56, 0.02), 0.66, 0.3], [v.call(-0.06, 1.0, 0), 0.54, 0.32], [v.call(0.1, 1.4, -0.02), 0.42, 0.3], [v.call(0.06, 1.72, 0), 0.26, 0.3]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0, 0.2, 0)], 0.04, 0.03]],
				"boughs": [[v.call(0, 0.28, 0), 0.32, 0.22], [v.call(0, 0.56, 0), 0.22, 0.22], [v.call(0, 0.82, 0), 0.11, 0.22]]},
		],
		"strawberry": [
			{"wood": [[[v.call(-0.03, 0, 0), v.call(-0.14, 0.34, 0.02), v.call(-0.28, 0.62, 0)], 0.065, 0.035], [[v.call(0.04, 0, 0), v.call(0.1, 0.4, 0), v.call(0.3, 0.68, 0.02)], 0.06, 0.035]],
				"boughs": [[v.call(0.02, 1.08, -0.06), 0.34, 0.26], [v.call(-0.36, 0.84, 0.06), 0.28, 0.21], [v.call(0.38, 0.88, 0.04), 0.28, 0.21], [v.call(0.04, 0.8, 0.32), 0.26, 0.18]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.08, 0.3, 0), v.call(-0.06, 0.58, 0)], 0.07, 0.04]],
				"boughs": [[v.call(-0.16, 0.98, 0), 0.32, 0.25], [v.call(0.28, 0.78, 0.06), 0.28, 0.21], [v.call(-0.3, 0.7, 0.26), 0.24, 0.17]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.01, 0.2, 0)], 0.035, 0.025]],
				"boughs": [[v.call(0, 0.46, 0), 0.2, 0.18], [v.call(0.14, 0.32, 0.06), 0.16, 0.12], [v.call(-0.14, 0.34, 0.04), 0.16, 0.12]]},
		],
		"almond": [
			{"wood": [[[v.call(0, 0, 0), v.call(0.03, 0.4, 0), v.call(0, 0.62, 0)], 0.085, 0.06]],
				"boughs": [[v.call(0, 1.3, -0.06), 0.38, 0.28], [v.call(-0.46, 1.0, 0.08), 0.32, 0.23], [v.call(0.48, 1.04, 0.02), 0.32, 0.23], [v.call(0.06, 0.94, 0.42), 0.3, 0.2]]},
			{"wood": [[[v.call(-0.1, 0, 0), v.call(-0.04, 0.35, 0), v.call(0.12, 0.6, 0)], 0.08, 0.055]],
				"boughs": [[v.call(0.24, 1.2, 0), 0.36, 0.26], [v.call(-0.3, 1.0, 0.04), 0.32, 0.22], [v.call(0.62, 0.92, 0.14), 0.26, 0.18], [v.call(0.12, 0.9, 0.38), 0.26, 0.18]]},
			{"wood": [[[v.call(0, 0, 0), v.call(0.01, 0.34, 0)], 0.04, 0.03]],
				"boughs": [[v.call(0, 0.72, 0), 0.24, 0.19], [v.call(0.2, 0.56, 0.05), 0.18, 0.12], [v.call(-0.18, 0.56, 0.06), 0.18, 0.12]]},
		],
	}


# --- building them -------------------------------------------------------------------------

static func _r(i: int, s: int) -> float:
	return float(posmod(hash(Vector2i(i, s)), 10007)) / 10007.0


static func _build(kind: String, form: int, far: int) -> ArrayMesh:
	var b := Models.Builder.new()
	_grow(b, kind, form, far)
	var m := b.commit()
	m.surface_set_material(0, material())
	return m


## A tree in the yard of a building, this tall. It goes into the building's mesh, as the part with the leaves' material.
static func into(b: Models.Builder, kind: String, form: int, at: Vector3, tall: float, tint := Color.WHITE) -> void:
	var t := Models.Builder.new()
	_grow(t, kind, form, 1 if tall < 1.3 else 0)
	var high := 0.0
	for v in t.verts:
		high = maxf(high, v.y)
	if b.green == null:
		b.green = Models.Builder.new()
	for i in t.verts.size():
		b.green.verts.append(at + t.verts[i] * tall / high)
		b.green.colors.append(Color(t.colors[i].r * tint.r, t.colors[i].g * tint.g, t.colors[i].b * tint.b, t.colors[i].a))
		b.green.sizes.append(t.sizes[i] * tall / high)
	b.green.normals.append_array(t.normals)
	b.green.uvs.append_array(t.uvs)


static func _grow(b: Models.Builder, kind: String, form: int, far: int) -> void:
	var k: Dictionary = KINDS[kind]
	var f: Dictionary = forms()[kind][form]
	var boughs: Array = f["boughs"]
	if far < 2:
		for w: Array in f["wood"]:
			_tube(b, w[0], w[1], w[2], k["bark"], 6 if far == 0 else 3)
		if far == 0:
			for i in boughs.size():  # a limb from the nearest end of the wood to every bough
				var to: Vector3 = boughs[i][0] - Vector3(0, boughs[i][2] * 0.3, 0)
				var from := Vector3.INF
				for w: Array in f["wood"]:
					if w[0][-1].distance_to(to) < from.distance_to(to):
						from = w[0][-1]
				if Vector2(to.x - from.x, to.z - from.z).length() > 0.12:
					_tube(b, [from, from.lerp(to, 0.5) - Vector3(0, 0.06, 0), to], 0.042, 0.02, (k["bark"] as Color).lightened(0.05 * (i % 2)), 3)
		for i in boughs.size():
			_inside(b, boughs[i], k["inside"], 6 if far == 0 else 4, kind == "fir")
	var low := INF
	var high := -INF
	var area := 0.0
	for g: Array in boughs:
		low = minf(low, g[0].y - g[2])
		high = maxf(high, g[0].y + g[2])
		area += g[1] * (g[1] + g[2])
	var dots: Array = k.get("dots", [0])
	var room: int = (MOST[far] - b.verts.size() / 3) / 2 - (dots[0] if far == 0 else 0)
	var wanted: float = area * 330.0 * 0.075 / (k["size"].x * k["size"].y) if far == 0 else 1e9  # small trees need fewer
	var sprays := mini(room, maxi(int(wanted), 24))
	var done := 0
	var upto := 0.0
	for i in boughs.size():
		upto += boughs[i][1] * (boughs[i][1] + boughs[i][2]) / area
		var n := int(round(sprays * upto)) - done
		done += n
		_leaves(b, kind, boughs[i], n, i + form * 17, low, high, far, sprays)
	if far == 0:
		for j: int in dots[0]:
			var g: Array = boughs[j % boughs.size()]
			var a := j * 2.39996 + form
			var y := 0.55 - _r(j, 71) * 0.8
			var out := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			b.card(g[0] + out * Vector3(g[1], g[2], g[1]) * 1.25, Vector2(0.085, 0.085), dots[1 + j % (dots.size() - 1)], L.FRUIT, out + Vector3(0, 0.5, 0))


## The sprays of one bough, from its top down its sides, unevenly placed and sized.
static func _leaves(b: Models.Builder, kind: String, bough: Array, n: int, s: int, low: float, high: float, far: int, sprays: int) -> void:
	var k: Dictionary = KINDS[kind]
	var r := Vector3(bough[1], bough[2], bough[1])
	var span: float = k["span"]
	var pictures := 2 if k["leaf"] == L.BLOSSOM else 3
	# fewer sprays are bigger ones, so that the crown stays as full as it is close up
	var grow: float = [1.0, 1.7, 2.75][far] if far else 1.0
	if far == 1:
		grow = clampf(sqrt(170.0 / sprays), 1.25, 1.95)
	for j in n:
		var y := 1.0 - (j + 0.5) * 2.0 * span / n + (_r(s * 7 + j, 21) - 0.5) * 0.3
		y = clampf(y, -0.98, 0.98)
		var a := j * 2.39996 + s * 1.7 + (_r(s * 5 + j, 22) - 0.5) * 1.1
		var flat := sqrt(1.0 - y * y)
		if kind == "fir":  # a tier: a skirt, widest at its foot
			y = 0.8 - (j + 0.5) * 1.15 / n
			flat = clampf(1.0 - (y + 0.35) * 0.72, 0.12, 1.05)
		var out := Vector3(cos(a) * flat, y, sin(a) * flat)
		var at: Vector3 = bough[0] + out * r * (0.9 + _r(s * 3 + j, 23) * 0.24)
		var faces := Vector3(out.x / r.x, out.y / r.y * 0.8, out.z / r.z).normalized() + Vector3(0, 0.16, 0)
		if kind == "fir":
			faces = Vector3(cos(a), 0.55, sin(a))
		var tall := (at.y - low) / (high - low)
		if kind == "fir":  # the edge of a tier is in the sun, what lies under the tier above is dark
			tall = tall * 0.4 + clampf((0.55 - y) * 1.1, 0.0, 1.0) * 0.75 - 0.12 + clampf(tall - 0.8, 0.0, 0.2) * 2.0
			out.y = 0.0
		var sunny := clampf(0.1 + tall * 0.5 + (out.y * 0.5 + 0.5) * 0.28 + (_r(s * 11 + j, 24) - 0.5) * 0.44, 0.0, 0.999)
		var size: Vector2 = k["size"] * (0.78 + _r(j, s + 25) * 0.5) * grow
		if bough[1] < 0.25 and kind != "cypress":
			size *= 0.82
		if kind in ["cypress", "poplar", "fir"]:  # narrow tops need narrow sprays
			size.x = minf(size.x, maxf(bough[1] * 1.7, 0.12) * (1.5 if far == 2 else 1.0))
		if kind == "poplar" and far:
			size = size.min(Vector2(1.25, 1.5) * bough[1] * far)
		b.card(at, size, k["tones"][int(sunny * 5.0)], k["leaf"] + int(_r(s + j * 3, 26) * pictures), faces)


## The dark inside of a bough: two low cones back to back (a fir's tier: one cone on a flat foot).
static func _inside(b: Models.Builder, bough: Array, c: Color, sides: int, cone: bool) -> void:
	var mid: Vector3 = bough[0]
	var r: float = bough[1] * 0.92
	var h: float = bough[2]
	var rim := -h * (0.35 if cone else 0.12)
	for i in sides:
		var p := mid + Vector3(cos(i * TAU / sides) * r, rim, sin(i * TAU / sides) * r)
		var q := mid + Vector3(cos((i + 1) * TAU / sides) * r, rim, sin((i + 1) * TAU / sides) * r)
		b.tri(q, p, mid + Vector3(0, h * 0.8, 0), c, PixelArt.Surf.LEAVES)
		b.tri(p, q, mid + Vector3(0, -h * (0.2 if cone else 0.75), 0), c, PixelArt.Surf.LEAVES)


## A tapering, bending piece of wood through these points, thickening into the ground. No caps: nobody sees them.
static func _tube(b: Models.Builder, points: Array, r0: float, r1: float, c: Color, sides: int) -> void:
	c.a = PixelArt.code(PixelArt.Surf.PLANKS if r0 > 0.05 else PixelArt.Surf.PLAIN)
	var pts := points.duplicate()
	var radii: Array[float] = []
	for i in pts.size():
		radii.append(lerpf(r0, r1, i / float(pts.size() - 1)))
	if pts[0].y == 0.0:  # a trunk: a swollen foot, and a root end below the ground for slopes
		pts[0] += Vector3(0, -0.15, 0)
		radii[0] = r0 * 1.45
	var along := 0.0
	for i in pts.size() - 1:
		var d: Vector3 = pts[i + 1] - pts[i]
		for s in sides:
			var corners := []
			for e: Vector2i in [Vector2i(i, s), Vector2i(i + 1, s), Vector2i(i + 1, s + 1), Vector2i(i, s + 1)]:
				var a := e.y * TAU / sides
				var o := Vector3(cos(a), 0, sin(a))
				o = (o - d.normalized() * o.dot(d.normalized())).normalized()
				corners.append([pts[e.x] + o * radii[e.x], o, Vector2(along + d.length() * (e.x - i), e.y * 0.09)])
			for t: int in [0, 2, 1, 0, 3, 2]:
				b.verts.append(corners[t][0])
				b.normals.append(corners[t][1])
				b.colors.append(c)
				b.uvs.append(corners[t][2])
				b.sizes.append(Vector2.ZERO)
		along += d.length()


# --- the leaf pictures ---------------------------------------------------------------------

## One spray of leaves. The leaves at the back are painted first and dark, those in front last and light.
static func _picture(id: int) -> Image:
	var img := Image.create(CARD, CARD, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if id == L.FRUIT:
		_dab(img, Vector2(7.5, 7.5), 6.5, 1.0)
		return img
	var leaf: int = L.BLOSSOM if id >= L.BLOSSOM else id / 3 * 3
	var s := 500 + id * 10
	var many: int = {L.NEEDLE: 9, L.ROUND: 15, L.OLIVE: 26, L.UPRIGHT: 13, L.BROAD: 9, L.FIR: 13, L.BLOSSOM: 19}[leaf]
	for i in many:
		var back := 1.0 - i / float(many - 1)  # 1 for the hindmost, 0 for the foremost
		var a := _r(i, s) * TAU
		var out := sqrt(_r(i, s + 1)) * lerpf(0.5, 1.0, back)
		var p := Vector2(8, 8) + Vector2(cos(a), sin(a)) * out * Vector2(5.6, 5.2)
		var v := lerpf(1.12, 0.74, back) - (p.y - 8.0) * 0.022 - (p.x - 8.0) * 0.008
		match leaf:
			L.NEEDLE:  # a tuft: needles fanning up and outwards from its foot
				for n in 7:
					var d := Vector2.from_angle(-PI / 2 + (n - 3) * 0.48)
					_stroke(img, p + Vector2(0, 1.5), d, 4.2 - absf(n - 3) * 0.35, v * (1.06 if n % 2 == 0 else 0.9))
			L.ROUND:
				_dab(img, p, 2.0 + _r(i, s + 2) * 0.6, v)
			L.OLIVE:
				_stroke(img, p, Vector2.from_angle(-PI / 2 + (_r(i, s + 3) - 0.5) * 2.6), 4.0, v * (1.1 if _r(i, s + 4) < 0.4 else 0.95))
			L.UPRIGHT:
				for w in 2:
					_stroke(img, Vector2(8.0 + (p.x - 8.0) * 0.95 + w, p.y + 3.0), Vector2(0, -1), 6.5 - w * 1.5, v * (1.0 - w * 0.12))
			L.BROAD:  # a lobed leaf: a wide middle and three points
				_dab(img, p, 2.5, v)
				for d: Vector2 in [Vector2(-1, -0.3), Vector2(1, -0.3), Vector2(0, -1)]:
					_stroke(img, p + d * 2.0, d, 1.6, v * 1.04)
			L.FIR:  # the edge of a bough: a lit ridge that sinks to both sides, ragged tips hanging from it
				if i == 0:
					for x in CARD:
						var off := absf(x - 7.5)
						var ridge := 3.0 + off * off * 0.085
						var hang := 7.6 - off * 0.45 + (_r(x / 2, s + 5) - 0.5) * 5.0
						for y in int(hang):
							_dot(img, Vector2i(x, int(ridge) + y), 1.16 if y < 2 else 1.0 if y < hang * 0.55 else 0.74)
			L.BLOSSOM:
				_dab(img, p, 1.7, v)
				if i % 3 == 0:
					_dot(img, Vector2i(p), v * 0.72)
	return img


static func _dot(img: Image, p: Vector2i, v: float) -> void:
	if p.x >= 0 and p.y >= 0 and p.x < CARD and p.y < CARD:
		v = clampf(v, 0.4, 1.24) * 0.8
		img.set_pixel(p.x, p.y, Color(v, v, v, 1.0))


static func _stroke(img: Image, from: Vector2, d: Vector2, length: float, v: float) -> void:
	for i in int(ceil(length)):
		_dot(img, Vector2i((from + d * i).round()), v)


## A round leaf: lit at its upper left, darker at its lower right.
static func _dab(img: Image, p: Vector2, r: float, v: float) -> void:
	for y in range(int(p.y - r) - 1, int(p.y + r) + 2):
		for x in range(int(p.x - r) - 1, int(p.x + r) + 2):
			var q := (Vector2(x, y) - p) / r
			if q.length() < 1.0:
				_dot(img, Vector2i(x, y), v * (1.1 if q.x + q.y < -0.55 else 0.84 if q.x + q.y > 0.75 else 1.0))
