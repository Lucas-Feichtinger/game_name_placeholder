extends RefCounted
## The lacquer plantation, 2x2, on the Jade isles: the trees are the workshop. Six straight trunks stand in uneven rows
## with dark cuts like ladders up them and a shell cup under each; between them planks to climb, and only a roof of
## thatch without walls where the sap is strained through twisted cloth.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var spots := [[-1.2, -1.14, 2.3], [-0.42, -1.24, 2.5], [0.44, -1.1, 2.2], [1.2, -1.2, 2.45], [0.98, -0.16, 2.3], [-0.12, -0.36, 2.35]]
	for i in spots.size():
		var at := Vector3(spots[i][0], 0, spots[i][1])
		var h: float = spots[i][2]
		var m := K.mass(-0.3, h)
		K.cyl(b, at - Vector3(0, 0.1, 0), at + Vector3(0.04 * (i % 3 - 1), h * 0.72, 0), 0.115, 0.075, MOTTLED, 10 + i, m, 7, null, null, 0.35)
		for k in 3:  # the cuts, a V each, sap running black
			var y := 0.34 + k * 0.24
			for s in [-1.0, 1.0]:
				K.beam(b, at + Vector3(s * 0.1, y + 0.08, 0.07), at + Vector3(0.0, y, 0.12), 0.05, SAP, 20 + k)
		T.vat(b, at + Vector3(0.0, 0.2, 0.15), 0.06, 0.07, P.WHITE, SAP[0], 30 + i, 6)
		for k in 3:
			var a := k * 2.1 + i
			K.beam(b, at + Vector3(0, h * 0.6, 0), at + Vector3(cos(a) * 0.3, h * 0.82, sin(a) * 0.26), 0.055, MOTTLED, 36 + k, m)
		K.bush(b, at + Vector3(0, h * 0.62, 0), 2.1, "plane")
	K.beam(b, Vector3(0.46, 0.66, -0.94), Vector3(1.16, 0.66, -1.04), 0.07, E.DRY, 44)
	K.beam(b, Vector3(-1.2, 0.6, -0.96), Vector3(-0.42, 0.6, -1.06), 0.07, E.DRY, 45)
	# the roof on canes, the straining frame under it
	for q: Array in [[-1.38, 0.06], [-0.5, 0.06], [-1.38, 0.8], [-0.5, 0.8]]:
		E.cane(b, Vector3(q[0], -0.1, q[1]), Vector3(q[0], 0.94, q[1]), 0.05, E.DRY, 46, 2)
	E.thatch(b, -1.36, -0.52, 0.1, 0.78, 0.98, 0.46, 50, E.STRAW, 0.34, 0.16)
	K.beam(b, Vector3(-1.3, 0.76, 0.44), Vector3(-0.58, 0.76, 0.44), 0.06, K.WOOD, 100)
	for k in 4:
		var y0 := 0.74 - k * 0.1
		K.beam(b, Vector3(-0.94 + 0.05 * (1 if k % 2 else -1), y0, 0.44), Vector3(-0.94 - 0.05 * (1 if k % 2 else -1), y0 - 0.1, 0.44), 0.13 - k * 0.018, P.WHITE, 102 + k)
	T.vat(b, Vector3(-0.94, 0, 0.44), 0.24, 0.26, K.WOOD, SAP[1], 106, 9)
	# sealed jars in a rack, a tub to stir
	for i in 5:
		E.jar(b, Vector3(0.36 + (i % 3) * 0.36 + (i / 3) * 0.18, 0, 0.62 + (i / 3) * 0.34), 0.72, T.BLACK, E.LACQUER, 110 + i * 5)
		K.cyl(b, Vector3(0.36 + (i % 3) * 0.36 + (i / 3) * 0.18, 0.4, 0.62 + (i / 3) * 0.34), Vector3(0.36 + (i % 3) * 0.36 + (i / 3) * 0.18, 0.47, 0.62 + (i / 3) * 0.34), 0.1, 0.09, K.SACK, 112 + i, null, 6, null, K.SACK[4])
	T.vat(b, Vector3(-0.24, 0, 1.18), 0.27, 0.22, K.WOOD, SAP[2], 140, 9)
	K.beam(b, Vector3(-0.24, 0.2, 1.18), Vector3(-0.02, 0.76, 1.1), 0.05, E.DRY, 141)
	P.basket(b, Vector3(-1.26, 0, 1.24), 0.15, P.WHITE, 142)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 3:
		E.jar(b, Vector3(-0.72 + i * 0.32, 0, -0.62), 0.44, T.COAL, E.LACQUER, 500 + i * 6)
	T.dog(b, Vector3(0.96, 0, 0.42), 2.8, T.LOAF, 520)
	E.stone_lantern(b, Vector3(1.3, 0, 1.36), 526)
	b.spot = Vector3(0.12, 0, 0.12)


const MOTTLED := [Color("5a5450"), Color("756c62"), Color("918678"), Color("ab9f8c"), Color("c2b69e")]
const SAP := [Color("2a1a1e"), Color("3c2024"), Color("54282a"), Color("6a3230"), Color("7c3c38")]
