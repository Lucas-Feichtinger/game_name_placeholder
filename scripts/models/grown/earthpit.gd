extends RefCounted
## The earth pit, 2x2: no house. The loam is cut out of the hill in three curved steps, like the seats of a small theatre
## open to the front; ladders go from step to step, and full baskets hang from carrying poles at the bottom.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const CUT := [Color("7a5a34"), Color("94703f"), Color("ad874e"), Color("c09a5e"), Color("cfac70")]
const TURF := [Color("5e6a34"), Color("74803c"), Color("8a9448"), Color("a0a858"), Color("b4ba6a")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var c := Vector3(0.12, 0, 0.62)
	for k in 3:  # from the lowest step in front to the rim
		var r0 := 0.92 + k * 0.38
		var h := 0.34 + k * 0.36
		var n := 9
		for i in n:
			var a0 := lerpf(-0.42, PI + 0.42, float(i) / n)
			var a1 := lerpf(-0.42, PI + 0.42, float(i + 1) / n)
			var wob := 0.94 + 0.12 * K.rnd(i, k + 3)
			var ring := []
			for e: Array in [[a0, r0], [a1, r0], [a1, r0 + 0.72], [a0, r0 + 0.72]]:
				var p := c + Vector3(cos(e[0]) * e[1], 0, -sin(e[0]) * e[1])
				ring.append(Vector3(clampf(p.x, -1.56, 1.56), 0, clampf(p.z, -1.56, 1.56)))
			var top := ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0, h * wob, 0))
			var out: Vector3 = c - (ring[0] + ring[1]) * 0.5
			var m := K.mass(-0.2, 1.2)
			P.face(b, [ring[0] - Vector3(0, 0.3, 0), ring[1] - Vector3(0, 0.3, 0), ring[1] + Vector3(0, h * wob * 0.55, 0), ring[0] + Vector3(0, h * wob * 0.55, 0)], K.shade(CUT, m, h * 0.3, 0.0, i + k * 9, 0.3), out, Surf.DIRT)
			P.face(b, [ring[0] + Vector3(0, h * wob * 0.55, 0), ring[1] + Vector3(0, h * wob * 0.55, 0), top[1], top[0]], K.shade(CUT, m, h * 0.9, 0.0, i + k * 9 + 5, 0.3), out, Surf.DIRT)
			P.face(b, top, K.shade(TURF if k == 2 else CUT, m, h + 0.3, 1.0, i * 3 + k, 0.25), Vector3.UP, Surf.GRASS if k == 2 else Surf.DIRT)
			for s: Array in [[ring[2], ring[3]], [ring[1], ring[2]], [ring[3], ring[0]]]:  # the back and the ends, down to the ground
				P.face(b, [s[0] - Vector3(0, 0.3, 0), s[1] - Vector3(0, 0.3, 0), s[1] + Vector3(0, h * wob, 0), s[0] + Vector3(0, h * wob, 0)], K.shade(CUT, m, h * 0.5, 0.0, i, 0.2), (s[0] + s[1]) * 0.5 - (ring[0] + ring[2]) * 0.5, Surf.DIRT)
	P.ladder(b, Vector3(-0.42, 0, 0.1), Vector3(-0.62, 0.46, -0.22), 60, 3)
	P.ladder(b, Vector3(0.56, 0.36, -0.3), Vector3(0.74, 0.86, -0.66), 64, 3)
	K.heap(b, Vector3(0.52, 0, 0.5), 0.3, 0.26, CUT, 70)
	for i in 2:  # a carrying pole on two forks, a basket at each end
		var at := Vector3(-0.62 + i * 0.3, 0, 0.62 + i * 0.52)
		E.cane(b, at + Vector3(-0.42, 0.46, 0), at + Vector3(0.42, 0.46, 0), 0.04, E.DRY, 74 + i, 2)
		for s: float in [-1.0, 1.0]:
			K.beam(b, at + Vector3(0.16 * s, 0, 0), at + Vector3(0.16 * s, 0.45, 0), 0.05, K.WOOD, 76)
			P.basket(b, at + Vector3(0.36 * s, 0.06, 0), 0.14, CUT, 78 + i * 3 + int(s))
			K.beam(b, at + Vector3(0.36 * s, 0.24, 0), at + Vector3(0.38 * s, 0.46, 0), 0.035, P.ROPE, 80)
	K.tool(b, Vector3(0.86, 0.02, 0.86), Vector3(0.62, 0.5, 0.62), "axe", 84)
	E.jar(b, Vector3(1.26, 0, 1.3), 0.8, K.CLAY, null, 86)
	K.bush(b, Vector3(-1.3, 0.96, -1.2), 1.1, "olive")
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	E.banner(b, Vector3(-1.46, 0, 1.42), 1.0, [P.OCHRE[1], P.OCHRE[2], P.OCHRE[3]], 500)
	P.basket(b, Vector3(-0.38, 0, 0.98), 0.14, E.LOAM, 504)
	P.basket(b, Vector3(0.22, 0, 1.1), 0.14, E.LOAM, 508)
	b.spot = Vector3(0.14, 0, 0.36)
