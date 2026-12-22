extends RefCounted
## Things that lie about on the Greek islands, as Models.decor makes them: remains of older buildings, driftwood, wrecks;
## and the herbs that have a set of leaf pictures of their own (Models.material's twenty are all taken).
## Use it with `const WildThings := preload("res://scripts/wild_things.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")

enum Card { LAVENDER, ROCKROSE, ASPHODEL, POPPIES, THISTLE, ACANTHUS, CAPER, DAFFODIL }

## kind -> [picture, [height of a card's middle, its size, its place beside the root], ...]
const HERBS := {
	"lavender": [Card.LAVENDER, [0.26, Vector2(0.72, 0.6), Vector2.ZERO], [0.2, Vector2(0.54, 0.46), Vector2(0.3, 0.12)]],
	"rockrose": [Card.ROCKROSE, [0.34, Vector2(0.95, 0.78), Vector2.ZERO], [0.24, Vector2(0.66, 0.54), Vector2(0.38, 0.12)]],
	"asphodel": [Card.ASPHODEL, [0.4, Vector2(0.66, 0.9), Vector2.ZERO]],
	"poppies": [Card.POPPIES, [0.2, Vector2(0.66, 0.5), Vector2.ZERO], [0.16, Vector2(0.5, 0.38), Vector2(-0.3, 0.14)]],
	"thistle": [Card.THISTLE, [0.3, Vector2(0.6, 0.66), Vector2.ZERO]],
	"acanthus": [Card.ACANTHUS, [0.24, Vector2(0.86, 0.66), Vector2.ZERO]],
	"caper": [Card.CAPER, [0.12, Vector2(0.9, 0.8), Vector2.ZERO]],
	"daffodil": [Card.DAFFODIL, [0.2, Vector2(0.5, 0.48), Vector2.ZERO]],
}
const THINGS := ["ruin0", "ruin1", "ruin2", "driftwood0", "driftwood1", "wreck", "minespot"]
const OLD := [Color("6e6654"), Color("8a806a"), Color("a39a80"), Color("b8ae92"), Color("c8bfa4")]   # marble that has stood in the weather
const GREY := [Color("6e665c"), Color("8a8174"), Color("a59b8b"), Color("bab1a1"), Color("ccc4b4")]  # wood the sea has bleached

static var _mat: ShaderMaterial
static var _low: ShaderMaterial


static func has(kind: String) -> bool:
	return HERBS.has(kind) or kind in THINGS


static func material() -> ShaderMaterial:
	if _mat == null:
		var images: Array[Image] = []
		for id in Card.size():
			images.append(_card(id))
		var cards := Texture2DArray.new()
		cards.create_from_images(images)
		_mat = Models.material().duplicate()
		_mat.set_shader_parameter("cards", cards)
	return _mat


## For the herbs on the land: they stand in the shade of other things and cast none.
static func low_material() -> ShaderMaterial:
	if _low == null:
		_low = material().duplicate()
		_low.set_shader_parameter("shaded", 1.0)
	return _low


static func build(b: Models.Builder, kind: String) -> void:
	if HERBS.has(kind):
		var it: Array = HERBS[kind]
		for k in range(1, it.size()):
			b.card(Vector3(it[k][2].x, it[k][0], it[k][2].y), it[k][1], Color.WHITE, it[0], Vector3(-0.2, 1, 0.3))
		return
	match kind:
		"ruin0":  # two columns still stand, one with its capital; drums and a block lie before them
			_floor(b, Vector2(1.0, 0.6))
			_column(b, Vector3(-0.6, 0.08, -0.3), 1.5, true, 1)
			_column(b, Vector3(0.12, 0.08, -0.36), 0.86, false, 5)
			_drum(b, Vector3(0.66, 0.14, 0.1), 0.7, 9)
			_drum(b, Vector3(0.3, 0.14, 0.46), -0.4, 12)
			K.block(b, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.12), Vector3(-0.44, 0.0, 0.5)), Vector3(0.6, 0.2, 0.3), OLD, 15)
		"ruin1":  # one column, and its fellow fallen in a row of drums
			_floor(b, Vector2(0.9, 0.7))
			_column(b, Vector3(-0.62, 0.08, 0.1), 1.24, false, 21)
			for k in 4:
				_drum(b, Vector3(-0.2 + k * 0.33, 0.14 - k * 0.015, 0.26 + 0.05 * sin(k * 2.0)), PI / 2.0 + 0.1 * (k % 3 - 1), 24 + k)
			K.block(b, Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.36, 0.0, -0.4)), Vector3(0.5, 0.26, 0.34), OLD, 30)
		"ruin2":  # the corner of a wall, an altar, a stump of a column
			for k in 5:
				K.block(b, Transform3D(Basis(Vector3.UP, 0.03 * (k % 3 - 1)), Vector3(-0.86 + k * 0.36, 0.0, -0.5)), Vector3(0.35, [0.7, 0.62, 0.44, 0.24, 0.22][k], 0.26), OLD, 40 + k)
			for k in 3:
				K.block(b, Transform3D(Basis(), Vector3(-0.9, 0.0, -0.22 + k * 0.34)), Vector3(0.26, [0.5, 0.34, 0.18][k], 0.33), OLD, 46 + k)
			K.block(b, Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.2, 0.0, 0.24)), Vector3(0.36, 0.34, 0.3), OLD, 50)
			K.block(b, Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.2, 0.34, 0.24)), Vector3(0.46, 0.07, 0.4), OLD, 51)
			_column(b, Vector3(0.8, 0.0, -0.1), 0.3, false, 52)
		"driftwood0":
			K.beam(b, Vector3(-0.6, 0.06, 0.05), Vector3(0.5, 0.1, -0.05), 0.12, GREY, 60)
			K.beam(b, Vector3(0.1, 0.08, 0.0), Vector3(0.34, 0.3, 0.16), 0.055, GREY, 61)
			K.beam(b, Vector3(0.48, 0.1, -0.05), Vector3(0.76, 0.24, -0.16), 0.06, GREY, 62)
		"driftwood1":
			K.beam(b, Vector3(-0.42, 0.05, -0.12), Vector3(0.42, 0.05, 0.1), 0.09, GREY, 64)
			K.beam(b, Vector3(-0.2, 0.05, 0.26), Vector3(0.24, 0.12, -0.18), 0.075, GREY, 65)
			K.beam(b, Vector3(-0.42, 0.05, -0.12), Vector3(-0.6, 0.2, -0.02), 0.045, GREY, 66)
		"minespot":  # a trial shaft: a timbered hole, a basket of ore, a pick, a stake with a red rag
			var m := K.mass(-0.1, 1.0)
			K.lump(b, Vector3(0, -0.1, -0.28), Vector3(0.72, 0.86, 0.5), [Color("a19d99"), Color("7d7a7a")], 100, K.mass(-0.1, 0.9), 9, 3)
			for s: float in [-1.0, 1.0]:
				K.beam(b, Vector3(0.3 * s, 0, 0.2), Vector3(0.24 * s, 0.72, 0.16), 0.1, K.WOOD, 101, m)
			K.beam(b, Vector3(-0.4, 0.74, 0.17), Vector3(0.4, 0.74, 0.17), 0.12, K.WOOD, 102, m)
			P.face(b, [Vector3(-0.27, 0, 0.19), Vector3(0.27, 0, 0.19), Vector3(0.22, 0.7, 0.16), Vector3(-0.22, 0.7, 0.16)], K.HOLE, Vector3.BACK)
			P.basket(b, Vector3(0.52, 0, 0.44), 0.15, P.FIELD, 104)
			K.beam(b, Vector3(-0.5, 0.0, 0.42), Vector3(-0.36, 0.5, 0.3), 0.045, K.WOOD, 105)
			K.beam(b, Vector3(-0.52, 0.42, 0.28), Vector3(-0.2, 0.54, 0.32), 0.05, K.METAL, 106)
			K.beam(b, Vector3(0.62, 0, 0.0), Vector3(0.62, 1.15, 0.0), 0.05, K.WOOD, 107)
			P.face(b, [Vector3(0.64, 1.1, 0.0), Vector3(0.98, 1.0, 0.04), Vector3(0.64, 0.86, 0.0)], Color("c03a2a"), Vector3.BACK)
		"wreck":  # a fishing boat, half in the sand: its keel, its ribs, a few planks still on one side
			K.beam(b, Vector3(0, 0.03, -0.95), Vector3(0, 0.03, 0.8), 0.09, GREY, 70)
			K.beam(b, Vector3(0, 0.03, 0.8), Vector3(0, 0.6, 1.12), 0.09, GREY, 71)
			for k in 6:
				var z := -0.8 + k * 0.29
				var w := 0.44 * sin((k + 1.2) / 7.4 * PI) + 0.06
				for s: float in [-1.0, 1.0]:
					var up: float = 0.42 if s < 0 else [0.3, 0.12, 0.38, 0.2, 0.36, 0.3][k]
					K.beam(b, Vector3(0, 0.04, z), Vector3(w * 0.8 * s, 0.1, z), 0.05, GREY, 72 + k)
					K.beam(b, Vector3(w * 0.8 * s, 0.1, z), Vector3(w * 1.15 * s, 0.1 + up, z), 0.045, GREY, 78 + k)
			for row in 3:
				for k in 4 - row:
					var z0 := -0.8 + k * 0.29
					var w0 := (0.44 * sin((k + 1.2) / 7.4 * PI) + 0.06) * (0.9 + row * 0.12)
					var w1 := (0.44 * sin((k + 2.2) / 7.4 * PI) + 0.06) * (0.9 + row * 0.12)
					P.face(b, [Vector3(-w0, 0.1 + row * 0.13, z0), Vector3(-w1, 0.1 + row * 0.13, z0 + 0.29), Vector3(-w1 - 0.03, 0.21 + row * 0.13, z0 + 0.29), Vector3(-w0 - 0.03, 0.21 + row * 0.13, z0)], GREY[1 + (row + k) % 3], Vector3(-1, 0.4, 0), PixelArt.Surf.BOARDS)


static func _floor(b: Models.Builder, half: Vector2) -> void:
	for i in 3:
		for j in 2:
			if i == 2 and j == 1:
				continue  # this slab is gone
			K.block(b, Transform3D(Basis(Vector3.UP, 0.02 * (i - j)), Vector3((i - 1) * half.x * 0.66, -0.12, (j - 0.5) * half.y)), Vector3(half.x * 0.64, 0.2, half.y * 0.97), OLD, 80 + i * 2 + j)


static func _column(b: Models.Builder, at: Vector3, tall: float, whole: bool, salt: int) -> void:
	var y := 0.0
	var k := 0
	while y < tall:
		var h := minf(0.36, tall - y)
		K.cyl(b, at + Vector3(0.012 * (k % 2), y, 0), at + Vector3(0.012 * (k % 2), y + h, 0), 0.15 - y * 0.02, 0.145 - y * 0.02, OLD, salt + k, null, 8, null, OLD[3])
		y += h
		k += 1
	if whole:
		K.cyl(b, at + Vector3(0, tall, 0), at + Vector3(0, tall + 0.1, 0), 0.13, 0.21, OLD, salt + 7, null, 8)
		K.block(b, Transform3D(Basis(), at + Vector3(0, tall + 0.1, 0)), Vector3(0.44, 0.09, 0.44), OLD, salt + 8)


static func _drum(b: Models.Builder, at: Vector3, turn: float, salt: int) -> void:
	var d := Vector3(cos(turn), 0, sin(turn)) * 0.15
	K.cyl(b, at - d, at + d, 0.145, 0.145, OLD, salt, null, 8, OLD[2], OLD[3])


# --- the leaf pictures: in their own colours, as PixelArt's wild plants ---------------------

static func _r(k: int, n: int, s: int) -> float:
	return PixelArt._h(k, n, s)


static func _card(id: int) -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var dot := func(x: int, y: int, c: String) -> void: PixelArt._own(img, x, y, Color(c))
	match id:
		Card.LAVENDER:
			for k in 15:
				var lean := (_r(k, 0, 500) - 0.5) * 2.0
				var tall := 8 + int(_r(k, 1, 500) * 5.0 - absf(lean) * 2.0)
				for i in tall:
					var x := int(8.0 + lean * (1.6 + i * 0.42))
					if i > tall - 5:
						dot.call(x, 15 - i, "b79ae0" if i == tall - 1 else "8f6cc4" if (i + k) % 2 else "7552ac")
					else:
						dot.call(x, 15 - i, "5e7048" if i < 3 else "7f9062")
		Card.ROCKROSE:
			PixelArt._shrub(img, 520, [Color("4a5a3c"), Color("62744a"), Color("80905c"), Color("a0ab74")], [Color("e8a0c0"), Color("f8dce6")], 0.0)
			for k in 7:
				var x := 2 + int(_r(k, 0, 521) * 11.0)
				var y := 3 + int(_r(k, 1, 521) * 7.0)
				for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					dot.call(x + d.x, y + d.y, "f2b8d0" if d.y <= 0 else "d888ac")
				dot.call(x, y, "f4d048")
		Card.ASPHODEL:
			for k in 9:
				var lean := (k - 4) * 0.5
				for i in 6:
					dot.call(int(8.0 + lean * (0.4 + i * 0.32)), 15 - i, "5c7440" if i < 3 else "86a056")
			for q: Vector3i in [Vector3i(5, 13, 0), Vector3i(9, 15, 1), Vector3i(12, 11, 2)]:
				for i in range(3, q.y):
					dot.call(q.x, 15 - i, "8a8458")
				for i in 5:
					dot.call(q.x + (1 if i % 2 else -1), 16 - q.y + i, "fbf4ee" if i < 3 else "eccfc8")
					dot.call(q.x, 16 - q.y + i, "f6e6de" if i % 2 else "d8a8a0")
		Card.POPPIES:
			for k in 12:
				for i in 3 + int(_r(k, 0, 540) * 4.0):
					dot.call(1 + int(_r(k, 1, 540) * 14.0), 15 - i, "6f8a44" if k % 2 else "8aa455")
			for k in 6:
				var x := 1 + int(k * 2.3 + _r(k, 2, 540) * 2.0)
				var y := 4 + int(_r(k, 3, 540) * 5.0)
				for i in range(y + 2, 15):
					dot.call(x, i, "7a8f4c")
				for d: Array in [[0, 0, "e8402c"], [1, 0, "d0301f"], [0, 1, "b82818"], [1, 1, "3a1a18"], [-1, 0, "f0604a"], [0, -1, "f0604a"], [1, -1, "e8402c"]]:
					dot.call(x + d[0], y + d[1], d[2])
		Card.THISTLE:
			for q: Vector2i in [Vector2i(4, 9), Vector2i(8, 13), Vector2i(12, 8)]:
				for i in q.y - 2:
					dot.call(q.x, 15 - i, "8c9a72")
					if i % 3 == 1:
						dot.call(q.x - 1, 14 - i, "a8b48c")
						dot.call(q.x + 1, 15 - i, "76845e")
				var y := 15 - q.y
				for d: Array in [[0, -1, "b8c4ec"], [-1, 0, "93a4dc"], [0, 0, "8294d0"], [1, 0, "6a7cbc"], [0, 1, "5a6aa8"], [-1, 1, "7a8cc8"], [1, 1, "50609c"], [-1, -1, "a4b2e4"], [1, -1, "8898d4"]]:
					dot.call(q.x + d[0], y + d[1], d[2])
		Card.ACANTHUS:
			for k in 8:  # broad lobed leaves arching out, a flower spike in the middle
				var lean := (k - 3.5) / 3.5
				for i in 9:
					var t := i / 9.0
					var x := int(8.0 + lean * t * 7.6)
					var y := int(15.0 - sin(t * 2.3) * (8.0 - absf(lean) * 2.5))
					dot.call(x, y, "7fa04e" if i > 3 else "4f7038")
					dot.call(x, y + 1, "5c7e3e")
					if i % 2 == 0:
						dot.call(x + (1 if lean > 0 else -1), y - 1, "9ab862")
			for i in 8:
				dot.call(8, 1 + i, "f0e4ec" if i % 2 else "a87a9c")
				dot.call(7, 1 + i, "c49cb8" if i % 2 else "f4ecf0")
		Card.CAPER:
			for k in 11:  # strands hanging down, round leaves, a few white flowers
				var x := 1.0 + k * 1.35
				var from := int(absf(k - 5.0) * 0.5)
				for i in 6 + int(_r(k, 0, 570) * 8.0):
					var px := int(x + sin(i * 0.7 + k) * 0.8)
					dot.call(px, from + i, "8fae5a" if i < 3 else "6c8c48" if (i + k) % 3 else "4c6a3c")
					if i % 2 == 0:
						dot.call(px + 1, from + i, "55763e")
				if k % 4 == 1:
					dot.call(int(x), from + 3, "ffffff")
					dot.call(int(x) + 1, from + 3, "f4dcec")
					dot.call(int(x), from + 4, "d8a0c8")
		Card.DAFFODIL:
			for k in 8:
				for i in 5 + int(_r(k, 0, 580) * 3.0):
					dot.call(int(4.0 + k * 1.1 + (k - 3.5) * i * 0.14), 15 - i, "8a9c78" if i > 2 else "6c805c")
			for q: Vector2i in [Vector2i(5, 6), Vector2i(10, 5)]:
				for i in 4:
					dot.call(q.x, q.y + 2 + i, "7c906a")
				for d: Vector2i in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
					dot.call(q.x + d.x, q.y + d.y, "fdfaf2" if d.length() > 0.5 else "f0e8b0")
	img.generate_mipmaps()
	return img
