extends RefCounted
## The linen weaver, 2x2: a wide hall open to the front, in it three upright looms, the warp hanging straight under clay
## weights, a cloth of another dye on each. In front long lengths of white linen drying on lines, a basin to wash them.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	T.hall(b, -1.42, 1.42, -1.42, -0.42, 1.4, 0.48, 4, true, 10)
	for i in 3:
		var dye: Array = [P.BLUE, P.WHITE, [K.RED[0], K.RED[1], K.RED[2], K.RED[2], K.RED[4]]][i]
		P.turned(b, Vector3(-0.92 + i * 0.92, 0, -0.5), 0.0, func() -> void: T.loom(b, dye, 60 + i * 20))
	# the lines: three posts, lengths of linen from them
	var m := K.mass(-0.2, 1.0)
	for x: float in [-1.36, -0.5, 0.36]:
		K.beam(b, Vector3(x, 0, 0.72), Vector3(x, 0.94, 0.72), 0.07, K.WOOD, 140, m)
	for i in 2:
		P.rope(b, Vector3(-1.36 + i * 0.86, 0.9, 0.72), Vector3(-0.5 + i * 0.86, 0.9, 0.72), 0.05, 142, 3)
		for k in 2:
			var x := -1.24 + i * 0.86 + k * 0.33
			for n: float in [1.0, -1.0]:
				P.face(b, [Vector3(x, 0.86, 0.72 + n * 0.03), Vector3(x + 0.28, 0.86, 0.72 + n * 0.03), Vector3(x + 0.29, 0.18, 0.78 + n * 0.03), Vector3(x - 0.01, 0.18, 0.78 + n * 0.03)], P.WHITE[4 if n > 0 else 2] if k == 0 or i == 1 else P.OCHRE[4], Vector3(0, 0.3, n), PixelArt.Surf.PLASTER)
	P.basin(b, Vector3(1.0, 0, 0.62), Vector2(0.62, 0.5), 0.26, 150)
	P.face(b, [Vector3(0.78, 0.27, 0.5), Vector3(1.08, 0.27, 0.56), Vector3(1.3, 0.3, 0.9), Vector3(1.02, 0.3, 0.92)], P.WHITE[4], Vector3.UP, PixelArt.Surf.PLASTER)  # a cloth over its rim
	for i in 3:
		P.basket(b, Vector3(0.62 + i * 0.3, 0, 1.22), 0.13, [[P.BLUE[2], P.BLUE[3], P.BLUE[4]], P.WHITE.slice(2), [K.RED[2], K.RED[2], K.RED[4]]][i], 160 + i * 4)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 3:  # yarn in all colours, the cat that plays with it
		P.basket(b, Vector3(-1.36 + i * 0.28, 0, 1.26), 0.12, [K.RED, P.GREEN, P.OCHRE][i], 500 + i * 4)
	T.cat(b, Vector3(-0.42, 0, 1.3), PI, T.COAL, 514)
	T.garland(b, Vector3(-1.3, 1.14, -0.36), Vector3(-0.56, 1.14, -0.36), 0.1, 520, 4)
	T.garland(b, Vector3(0.56, 1.14, -0.36), Vector3(1.3, 1.14, -0.36), 0.1, 534, 4)
	b.spot = Vector3(0.0, 0, 0.06)
