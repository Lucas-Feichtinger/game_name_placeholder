extends RefCounted
## The bamboo cutter, 2x2: a clearing in the bamboo. Living canes stand round the back in a bow; the only roof is a small
## straw one tied to them. Cut poles lean together in a great green cone, and in the middle one is being sawn on a trestle.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const LEAF := [Color("4a6a30"), Color("5f8438"), Color("789c42"), Color("93b352"), Color("aec868")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	for i in 13:  # the bow of living bamboo, thicker at the left
		var a := lerpf(-0.35, 2.5, i / 12.0)
		var r := 1.34 - 0.2 * (i % 2)
		_stem(b, Vector3(cos(a) * r - 0.02, 0, -sin(a) * r * 0.98 + 0.02), 1.7 + 0.5 * K.rnd(i, 3), 10 + i)
	_cone(b)
	_shelter(b)
	# the pole on its trestles, sawn through
	for x: float in [-0.62, 0.16]:
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(x, 0, 0.72 + 0.2 * s), Vector3(x, 0.42, 0.72 - 0.1 * s), 0.07, K.WOOD, 60)
	E.cane(b, Vector3(-1.2, 0.4, 0.72), Vector3(-0.1, 0.4, 0.72), 0.075, E.RAW, 62, 3)
	E.cane(b, Vector3(-0.06, 0.4, 0.72), Vector3(0.56, 0.36, 0.74), 0.075, E.RAW, 66, 2)
	K.tool(b, Vector3(-0.08, 0.34, 0.5), Vector3(-0.08, 0.62, 1.0), "saw", 70)
	for i in 5:  # a bundle ready to go, tied twice
		E.cane(b, Vector3(-1.36, 0.08 + 0.13 * (i / 3), 1.14 + 0.15 * (i % 3) + 0.07 * (i / 3)), Vector3(0.12, 0.08 + 0.13 * (i / 3), 1.14 + 0.15 * (i % 3) + 0.07 * (i / 3)), 0.074, E.RAW if i % 2 else E.RAW_DARK, 74 + i, 3)
	for x: float in [-1.0, -0.3]:
		K.block(b, Transform3D(Basis(), Vector3(x, 0.04, 1.29)), Vector3(0.06, 0.25, 0.5), P.ROPE, 80)
	K.heap(b, Vector3(0.46, 0, 1.24), 0.2, 0.09, LEAF, 82)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	E.lantern(b, Vector3(-0.98, 0.86, -0.36), 500)
	for i in 5:  # shoots in a tray, a panda who came for them
		K.lump(b, Vector3(-1.34 + i * 0.12, 0.04, 0.06), Vector3(0.05, 0.16, 0.05), E.RAW, 504 + i, null, 6, 2)
	var pan := Vector3(-0.3, 0, -0.06) + Vector3(0.5, 0, 0)
	K.lump(b, pan, Vector3(0.17, 0.32, 0.15), P.WHITE.slice(3) + P.WHITE.slice(3), 512, null, 8, 3)
	K.lump(b, pan + Vector3(0, 0.26, 0.05), Vector3(0.11, 0.18, 0.1), P.WHITE.slice(3) + P.WHITE.slice(3), 513, null, 7, 3)
	for s: float in [-1.0, 1.0]:
		K.lump(b, pan + Vector3(s * 0.09, 0.4, 0.03), Vector3(0.04, 0.07, 0.035), T.COAL, 514, null, 6, 2)
		K.lump(b, pan + Vector3(s * 0.14, 0.0, 0.12), Vector3(0.07, 0.12, 0.09), T.COAL, 516, null, 6, 2)
		P.face(b, [pan + Vector3(s * 0.02, 0.33, 0.15), pan + Vector3(s * 0.065, 0.33, 0.14), pan + Vector3(s * 0.065, 0.38, 0.135), pan + Vector3(s * 0.02, 0.38, 0.145)], K.HOLE, Vector3.BACK)
	E.cane(b, pan + Vector3(-0.16, 0.12, 0.2), pan + Vector3(0.12, 0.34, 0.2), 0.045, E.RAW, 518, 3)
	b.spot = Vector3(-0.32, 0, 0.42)


static func _stem(b: Models.Builder, at: Vector3, h: float, salt: int) -> void:
	var lean := Vector3(K.rnd(salt, 1) - 0.5, 0, K.rnd(salt, 2) - 0.5) * 0.3
	E.cane(b, at - Vector3(0, 0.1, 0), at + lean + Vector3(0, h, 0), 0.055, E.RAW, salt, 3, K.mass(-0.3, h))
	for i in 3:  # tufts of narrow leaves
		var p := at + lean * (0.55 + i * 0.22) + Vector3(0, h * (0.55 + i * 0.2), 0)
		for s in 3:
			var a := s * TAU / 3.0 + salt + i
			var d := Vector3(cos(a), 0, sin(a) * 0.8) * 0.27
			d.x = clampf(p.x + d.x, -1.66, 1.66) - p.x
			d.z = clampf(p.z + d.z, -1.66, 1.66) - p.z
			P.face(b, [p + Vector3(0, 0.1, 0), p + d + Vector3(0.05, -0.1, 0), p + d * 0.5 + Vector3(-0.09, 0.02, 0.06)], LEAF[1 + (i + s) % 4], Vector3(0.2, 1, 0.6))


static func _cone(b: Models.Builder) -> void:
	var c := Vector3(0.98, 0, 0.62)
	for i in 14:
		var a := i * TAU / 14.0
		var foot := c + Vector3(cos(a) * 0.52, 0, sin(a) * 0.5)
		var top := c + Vector3(-cos(a) * 0.12, 1.62 + 0.22 * K.rnd(i, 30), -sin(a) * 0.12)
		E.cane(b, foot, top, 0.062, [E.RAW, E.RAW_DARK, E.RAW, E.DRY][i % 4], 90 + i * 4, 2, K.mass(-0.3, 1.9))
	K.cyl(b, c + Vector3(0, 1.2, 0), c + Vector3(0, 1.3, 0), 0.2, 0.17, P.ROPE, 150, null, 8)


## A scrap of thatch tied between the stems, tools and a water jar under it.
static func _shelter(b: Models.Builder) -> void:
	for x: float in [-0.92, -0.04]:
		E.cane(b, Vector3(x, 0, -0.42), Vector3(x, 0.98, -0.42), 0.055, E.DRY, 160, 2)
	E.roof(b, Vector3(-0.48, 1.0, -0.66), Vector2(0.66, 0.44), Vector2(0.62, 0.0), 0.34, 0.9, 0.0, 0.14, E.FRESH, Surf.THATCH, 162, 4, 2)
	E.cane(b, Vector3(-1.16, 1.36, -0.66), Vector3(0.2, 1.36, -0.66), 0.06, E.DRY, 170, 3)
	K.block(b, Transform3D(Basis(), Vector3(-0.62, 0, -0.62)), Vector3(0.5, 0.24, 0.26), K.WOOD, 172)
	E.jar(b, Vector3(-0.16, 0, -0.6), 0.8, K.CLAY, null, 174)
	K.tool(b, Vector3(-0.7, 0.26, -0.56), Vector3(-0.42, 0.62, -0.62), "axe", 178)
