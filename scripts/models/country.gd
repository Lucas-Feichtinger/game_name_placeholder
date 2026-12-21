extends "res://scripts/models/kit.gd"
## Farms, pits, mines and quarries: flax, sheep, goats, clay, charcoal, murex, copper, tin, jade, marble and limestone.


## A ring of dry-stone wall round c (n sides of radius r), the side numbered gap left open for a gate.
static func _stone_ring(b: Builder, c: Vector3, r: float, n: int, s: int, gap := -1) -> void:
	for i in n:
		if i == gap:
			continue
		var p0 := c + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * r
		var p1 := c + Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n)) * r
		var half := p0.distance_to(p1) * 0.5 + 0.04
		_drystone(b, -half, half, s + i, Transform3D(Basis(Vector3.UP, atan2(-(p1 - p0).z, (p1 - p0).x)), (p0 + p1) * 0.5))


## A small island house: a whitewashed cube with a flat roof and a low parapet, a blue door and a window, a stone
## step and a pot; front +z in frame f.
static func _cube_house(b: Builder, f: Transform3D, w: float, d: float, h: float, s: int, door := Color("4d7591")) -> void:
	_block(b, f, w, d, h, s, WALL)
	_fb(b, f, Vector3(w + 0.08, 0.06, d + 0.08), Vector3(0, h + 0.03, 0), Color("e8e0cc"))
	for sx in [-1, 1]:
		_fb(b, f, Vector3(0.06, 0.1, d + 0.08), Vector3(sx * (w * 0.5 + 0.01), h + 0.11, 0), WALL)
	_fb(b, f, Vector3(w + 0.08, 0.1, 0.06), Vector3(0, h + 0.11, -d * 0.5 - 0.01), WALL)
	_fb(b, f, Vector3(0.3, 0.55, 0.04), Vector3(-w * 0.22, 0.275, d * 0.5 + 0.02), door)
	_fb(b, f, Vector3(0.4, 0.05, 0.1), Vector3(-w * 0.22, 0.6, d * 0.5 + 0.04), WOOD_DARK)
	_win(b, f, Vector3(w * 0.25, 0.45, d * 0.5 + 0.02), door)
	_rock(b, f, Vector3(-w * 0.22, 0.03, d * 0.5 + 0.14), Vector3(0.45, 0.07, 0.2), Color("c8bca2"), s)
	_fb(b, f, Vector3(w * 0.9, 0.12, d * 0.9), Vector3(0, 0.06, 0), Color("ddd5c2"))  # a whitewashed foot


## An A-frame hut of poles covered in bark and turf, its open end to the front (+z) of frame f.
static func _bark_hut(b: Builder, f: Transform3D, w: float, d: float, h: float, s: int) -> void:
	var a := atan2(h, w * 0.5)
	var side := Vector2(w * 0.5, h).length()
	for sx in [-1, 1]:
		b.slab(Vector3(side, 0.07, d), Transform3D(f.basis * Basis(Vector3.BACK, -sx * a), f * Vector3(sx * w * 0.25, h * 0.5, 0)), Color("6a5440"), S.PLANKS)
		for i in 3:
			_rock(b, f, Vector3(sx * w * (0.12 + i * 0.12), h * (0.75 - i * 0.24), (_r(s + i, 241) - 0.5) * d * 0.7), Vector3(0.26, 0.05, 0.22), MOSS.lightened(_r(s + i, 242) * 0.2), s + i)
	b.slab(Vector3(0.05, 0.05, d + 0.25), Transform3D(f.basis, f * Vector3(0, h + 0.02, 0)), WOOD_DARK, S.PLAIN)
	_fb(b, f, Vector3(w * 0.8, h * 0.8, 0.04), Vector3(0, h * 0.3, -d * 0.5 + 0.03), Color("5a4634"))  # the closed back
	_fb(b, f, Vector3(w * 0.35, h * 0.55, 0.02), Vector3(0, h * 0.25, d * 0.5 - 0.05), INTERIOR)


## Flax: pulled flax stands in stooks to dry at the back, bundles are retted (rotted soft) under stones in a pond on
## the left, then broken on a wooden brake and combed out on a heckle; the fibre is twisted into hanks by the hut.
static func _flaxfarm(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.85, 0, -0.95))
	_cottage(b, f, 1.25, 0.95, 0.78, 0.4, 101, MUD, Color("5f7fa8"), true, -0.25, [0.3])
	for row in 2:  # the stooks: bundles leaned together in cones
		for i in 3:
			var p := Vector3(-1.25 + i * 0.4 + row * 0.2, 0, -1.25 + row * 0.42)
			for k in 4:
				var a := k * TAU / 4 + row
				b.slab(Vector3(0.07, 0.48, 0.07), Transform3D(Basis(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP).normalized(), 0.3), p + Vector3(cos(a), 0, sin(a)) * 0.07 + Vector3(0, 0.23, 0)), Color("c4b070").darkened(k * 0.04), S.PLAIN)
			b.card(p + Vector3(0, 0.5, 0), Vector2(0.24, 0.2), Color("b9ab6c"), C.STALKS, Vector3.UP)
	var pond := Vector3(-0.7, 0, 0.75)  # the retting pond, stones holding the bundles under
	_fb(b, Transform3D(), Vector3(1.2, 0.02, 0.85), pond + Vector3(0, 0.01, 0), Color("5a7a6a"))
	for i in 12:
		var a := i * TAU / 12
		_rock(b, Transform3D(), pond + Vector3(cos(a) * 0.66, 0.05, sin(a) * 0.47), Vector3(0.2, 0.1, 0.16), _rock_tone(i), 250 + i)
	for i in 4:
		b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3(1.0, 1.6, 1.0)), pond + Vector3(-0.2 + (i % 2) * 0.35, 0.03, -0.2 + (i / 2) * 0.35)), Color("9a8a50"), S.PLAIN)
		_rock(b, Transform3D(), pond + Vector3(-0.2 + (i % 2) * 0.35, 0.09, -0.2 + (i / 2) * 0.35), Vector3(0.14, 0.09, 0.12), Color("a89f8c"), 262 + i)
	var brake := Vector3(0.65, 0, 0.35)  # the brake: a trough on legs, a hinged beater, broken stems under it
	for x in [-0.28, 0.28]:
		_fb(b, Transform3D(), Vector3(0.05, 0.3, 0.2), brake + Vector3(x, 0.15, 0), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.7, 0.08, 0.14), brake + Vector3(0, 0.34, 0), WOOD)
	b.slab(Vector3(0.75, 0.05, 0.06), Transform3D(Basis(Vector3.BACK, 0.35), brake + Vector3(0.0, 0.5, 0.03)), WOOD.lightened(0.08), S.PLAIN)
	for i in 6:
		b.slab(Vector3(0.35, 0.012, 0.012), Transform3D(Basis(Vector3.UP, _r(i, 245) * 2.0), brake + Vector3((_r(i, 246) - 0.5) * 0.5, 0.01, 0.25 + _r(i, 247) * 0.15)), Color("c4b070"), S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.4, 0.05, 0.14), Vector3(1.15, 0.32, 1.05), WOOD)  # the heckle: a board of iron teeth
	for x in [1.0, 1.3]:
		_fb(b, Transform3D(), Vector3(0.04, 0.32, 0.12), Vector3(x, 0.16, 1.05), WOOD_DARK)
	for i in 6:
		_fb(b, Transform3D(), Vector3(0.012, 0.07, 0.012), Vector3(1.03 + i * 0.05, 0.38, 1.05), Color("6a6a68"))
	for i in 4:  # hanks of fibre on a peg rail by the hut
		_fb(b, f, Vector3(0.08, 0.22, 0.05), Vector3(-0.45 + i * 0.13, 0.5, 0.52), Color("d8cfa8"))
	_fb(b, f, Vector3(0.6, 0.025, 0.025), Vector3(-0.25, 0.62, 0.52), WOOD)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 1.45), Vector3(0.05, 0, -0.2)])
	b.spot = brake + Vector3(-0.15, 0, 0.3)  # at the brake


## Sheep: a round fold of dry-stone wall with the flock inside fills the left and front, a gate to the yard; a
## thatched shepherd's hut on the back right, a shearing bench with fleeces, a washing tub, bales of wool.
static func _sheepfarm(b: Builder) -> void:
	var c := Vector3(-0.5, 0, 0.35)
	_stone_ring(b, c, 0.95, 10, 271, 0)
	for i in 6:
		var a := i * 1.05 + 0.4
		_beast(b, c + Vector3(cos(a), 0, sin(a)) * (0.25 + (i % 3) * 0.18), i * 1.9, Color("f0ebdc").darkened((i % 3) * 0.04), Color("3a3430"))
	b.card(c + Vector3(0.1, 0.12, -0.2), Vector2(0.3, 0.24), Color("b5ad66"), C.TUFT, Vector3.UP)
	_fb(b, Transform3D(), Vector3(0.04, 0.4, 0.04), c + Vector3(0.95, 0.2, 0.32), WOOD_DARK)  # the gate
	_fb(b, Transform3D(Basis(Vector3.UP, -0.9), Vector3()), Vector3(0.36, 0.25, 0.03), c + Vector3(1.05, 0.2, 0.48), WOOD)
	var f := Transform3D(Basis(), Vector3(0.9, 0, -1.0))
	_cottage(b, f, 1.15, 0.9, 0.75, 0.42, 273, MUD, Color("6f8590"), true, 0.2, [-0.25])
	var sb := Vector3(1.0, 0, 0.1)  # the shearing bench with a sheep on it, fleeces piled beside
	_fb(b, Transform3D(), Vector3(0.6, 0.05, 0.3), sb + Vector3(0, 0.28, 0), WOOD)
	for x in [-0.25, 0.25]:
		_fb(b, Transform3D(), Vector3(0.05, 0.28, 0.26), sb + Vector3(x, 0.14, 0), WOOD_DARK)
	_beast(b, sb + Vector3(0, 0.12, 0), 0.0, Color("e8e2d0"), Color("3a3430"))
	for i in 3:
		b.ball(0.15, sb + Vector3(-0.15 + i * 0.2, 0.06, 0.45), Color("f0ebdc").darkened(i * 0.03), 0.45, 7, S.PLAIN)
	_tub(b, Vector3(1.2, 0, 0.85), 0.2, Color("b8c8c8"))
	for i in 3:  # wool bales, tied
		var p := Vector3(0.45 + i * 0.32, 0, 1.3)
		_fb(b, Transform3D(), Vector3(0.28, 0.22, 0.22), p + Vector3(0, 0.11, 0), Color("e2d9c0"))
		_fb(b, Transform3D(), Vector3(0.02, 0.23, 0.23), p + Vector3(0, 0.11, 0), Color("8a7a5a"))
	b.slab(Vector3(0.025, 0.8, 0.025), Transform3D(Basis(Vector3.BACK, 0.15), f * Vector3(-0.75, 0.4, 0.55)), WOOD, S.PLAIN)  # the crook
	_tufts(b, [Vector3(-1.45, 0, -1.3), Vector3(0.0, 0, -1.4), Vector3(1.45, 0, 0.5)])
	b.spot = sb + Vector3(0.0, 0, -0.3)  # shearing


## Goats: a stone goat shed with a flat roof the goats climb on, a rocky outcrop on the left with goats on it,
## a milking stool and pails, cheeses drying on a shaded rack, a wattle pen at the front.
static func _goatfarm(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.55, 0, -1.0))
	_block(b, f, 1.7, 0.95, 0.7, 281, Color("cdb894"))
	_fb(b, f, Vector3(1.8, 0.08, 1.05), Vector3(0, 0.74, 0), Color("8a7a5a"))  # beams and packed earth on top
	_fb(b, f, Vector3(1.6, 0.03, 0.85), Vector3(0, 0.79, 0), Color("a08a64"))
	for i in 7:
		_fb(b, f, Vector3(0.06, 0.06, 0.12), Vector3(-0.8 + i * 0.27, 0.66, 0.53), WOOD_DARK)
	_arch_door(b, f, Vector3(-0.35, 0, 0.5), 0.36, 0.5)
	_win(b, f, Vector3(0.45, 0.4, 0.5), Color("6a8a58"))
	for i in 2:
		_beast(b, f * Vector3(-0.2 + i * 0.6, 0.8, -0.1 + i * 0.2), 0.8 + i * 2.3, Color("8a6a4a").darkened(i * 0.15), Color("3a2a1e"))
	_stairs(b, f * Vector3(0.95, 0, 0.1), 1.0)
	_karst(b, Vector3(-1.05, 0, -0.75), 0.42, 3, 285)  # the outcrop, a goat on top
	_beast(b, Vector3(-1.05, 0.42, -0.8), 2.0, Color("efe8d8"), Color("6a5a4a"))
	_phrygana(b, Vector3(-1.3, 0, -0.2), 0.8, 2)
	var p := Vector3(-0.35, 0, 0.75)  # the pen
	_wattle(b, p + Vector3(-1.05, 0, -0.5), p + Vector3(0.75, 0, -0.5))
	_wattle(b, p + Vector3(-1.05, 0, -0.5), p + Vector3(-1.05, 0, 0.6))
	_wattle(b, p + Vector3(-1.05, 0, 0.6), p + Vector3(0.75, 0, 0.6))
	for i in 3:
		_beast(b, p + Vector3(-0.7 + i * 0.4, 0, -0.1 + (i % 2) * 0.3), 0.6 + i * 1.7, [Color("8a6a4a"), Color("3a3430"), Color("d8ccb8")][i], Color("3a2a1e"))
	_fb(b, Transform3D(), Vector3(0.6, 0.06, 0.16), p + Vector3(-0.2, 0.15, 0.45), Color("8a7458"))  # a hay trough
	var r := Vector3(1.05, 0, 0.55)  # the cheese rack under a reed shade
	for x in [-0.3, 0.3]:
		for z in [-0.25, 0.25]:
			_fb(b, Transform3D(), Vector3(0.04, 0.8, 0.04), r + Vector3(x, 0.4, z), WOOD)
	_fb(b, Transform3D(), Vector3(0.75, 0.04, 0.65), r + Vector3(0, 0.82, 0), Color("c4a463"), S.THATCH)
	for k in 2:
		_fb(b, Transform3D(), Vector3(0.6, 0.03, 0.45), r + Vector3(0, 0.3 + k * 0.25, 0), Color("b08a50"))
		for i in 4:
			b.cyl(0.07, 0.06, r + Vector3(-0.2 + i * 0.13, 0.32 + k * 0.25, -0.08 + (i % 2) * 0.15), Color("f2ead0"), -1.0, 8, S.PLAIN)
	b.cyl(0.06, 0.12, Vector3(0.6, 0, 1.25), WOOD_DARK, -1.0, 6, S.PLAIN)  # milking stool and pails
	for i in 2:
		_tub(b, Vector3(0.95 + i * 0.25, 0, 1.3), 0.09, Color("f6f2e6"))
	_tufts(b, [Vector3(1.45, 0, -0.2), Vector3(-1.45, 0, 1.45), Vector3(0.2, 0, -0.35)])
	b.spot = Vector3(0.6, 0, 1.0)  # milking


## The clay pit: a pit cut into the ground on the left with stepped walls of red clay and a ladder, spoil heaps on
## its rim; clay is trodden soft with water in a puddling trough, cut into blocks and dried in rows; a small
## thatched store holds the dry clay.
static func _claypit(b: Builder) -> void:
	var c := Vector3(-0.55, 0, -0.35)
	var clay := Color("a8643e")
	for i in 3:  # the pit: each step down a little smaller and darker, the rim heaped round it
		_fb(b, Transform3D(), Vector3(1.6 - i * 0.35, 0.02, 1.4 - i * 0.3), c + Vector3(0.0, 0.012 + i * 0.002, 0.0), clay.darkened(0.08 + i * 0.1))
	for i in 10:
		var a := i * TAU / 10
		_rock(b, Transform3D(), c + Vector3(cos(a) * 0.85, 0.08, sin(a) * 0.76), Vector3(0.34, 0.2, 0.28), Color("b8754a").darkened(_r(i, 291) * 0.15), 290 + i)
	_fb(b, Transform3D(), Vector3(0.5, 0.06, 0.4), c + Vector3(0.1, 0.03, 0.05), Color("5a7a8a"))  # seep water in the bottom
	for x in [-0.08, 0.08]:  # a ladder out of the pit
		b.slab(Vector3(0.03, 0.7, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.9), c + Vector3(-0.3 + x, 0.2, 0.45)), WOOD, S.PLAIN)
	for i in 3:
		_fb(b, Transform3D(), Vector3(0.18, 0.02, 0.025), c + Vector3(-0.3, 0.08 + i * 0.12, 0.3 + i * 0.15), WOOD)
	_tool(b, c + Vector3(0.45, 0, 0.1), 0.3, Color("6a6a68"), Vector3(0.1, 0.12, 0.03))
	var f := Transform3D(Basis(), Vector3(1.0, 0, -1.05))
	_cottage(b, f, 1.0, 0.8, 0.72, 0.36, 293, Color("d0a479"), Color("8a6a3a"), true, 0.15, [])
	var t := Vector3(0.95, 0, -0.05)  # the puddling trough, the clay in it trodden smooth
	_fb(b, Transform3D(), Vector3(0.8, 0.2, 0.55), t + Vector3(0, 0.1, 0), WOOD)
	_fb(b, Transform3D(), Vector3(0.68, 0.02, 0.43), t + Vector3(0, 0.2, 0), Color("9a5a38"))
	_tub(b, t + Vector3(-0.55, 0, 0.1), 0.13, Color("5a7a8a"))
	for i in 12:  # the drying rows
		_fb(b, Transform3D(), Vector3(0.2, 0.1, 0.13), Vector3(-1.2 + (i % 6) * 0.27, 0.05, 0.85 + (i / 6) * 0.25), Color("c08a5a").lightened((i / 6) * 0.08))
	for i in 3:
		_fb(b, Transform3D(), Vector3(0.2, 0.1, 0.13), Vector3(0.55 + (i % 2) * 0.24, 0.05 + (i / 2) * 0.1, 0.75), Color("d0a070"))
	_basket(b, Vector3(1.2, 0, 1.25))
	_cart(b, Vector3(0.6, 0, 1.2), 0.2, clay)
	_tufts(b, [Vector3(1.45, 0, 0.55), Vector3(-1.45, 0, 1.45), Vector3(-1.45, 0, -1.4)])
	b.spot = t + Vector3(0.0, 0.2, 0.0)  # treading the clay


## The charcoal burner's camp: a turf-covered mound smoking as it burns on the left, an opened one on the right with
## the black charcoal raked out of it; billets stacked to dry at the back, a bark hut, sacks and a long rake.
static func _charcoal(b: Builder) -> void:
	_bark_hut(b, Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.0, 0, -1.0)), 0.9, 0.95, 0.8, 301)
	for i in 3:
		_firewood(b, Vector3(-1.1 + i * 0.42, 0, -1.25))
	_woodpile(b, Vector3(-0.2, 0, -1.25), 4, 6)
	var m := Vector3(-0.55, 0, 0.3)  # the burning mound: turf over a dome of stacked wood, smoke from vents
	b.ball(0.62, m, Color("4a3e30"), 0.62, 12, S.PLAIN)
	for i in 10:
		var a := i * 0.63
		_rock(b, Transform3D(), m + Vector3(cos(a) * 0.5, 0.12 + _r(i, 305) * 0.16, sin(a) * 0.5), Vector3(0.16, 0.06, 0.13), Color("5a5a34").lightened(_r(i, 306) * 0.15), 305 + i)
	for k in 2:
		var v := m + Vector3(-0.1 + k * 0.3, 0.38 - k * 0.05, 0.1 - k * 0.15)
		for i in 3:
			b.ball(0.06 + i * 0.035, v + Vector3(0.04 * i, 0.06 + i * 0.2, -0.03 * i), Color(0.8, 0.79, 0.76).lightened(i * 0.04), 0.8, 6, S.PLAIN)
	var o := Vector3(0.65, 0, 0.55)  # the opened mound: a black heap, the charcoal raked into rows
	b.ball(0.38, o, Color("26221e"), 0.45, 10, S.PLAIN)
	for i in 6:
		_rock(b, Transform3D(), o + Vector3(-0.45 + i * 0.18, 0.04, 0.42), Vector3(0.12, 0.06, 0.1), Color("2e2a26"), 312 + i)
	b.slab(Vector3(0.025, 0.95, 0.025), Transform3D(Basis(Vector3.BACK, 1.2), o + Vector3(0.1, 0.12, 0.6)), WOOD, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.04, 0.03, 0.2), o + Vector3(-0.32, 0.02, 0.6), Color("5a5552"))
	for i in 4:
		_sack(b, Vector3(-1.25 + i * 0.22, 0, 1.25 - (i % 2) * 0.12), Color("3a3430"))
	b.ball(0.12, Vector3(0.2, 0.0, -0.3), Color("3a3028"), 0.4, 6, S.PLAIN)  # the camp fire
	b.ball(0.05, Vector3(0.2, 0.04, -0.3), Color("e8742a"), 0.6, 5, S.PLAIN)
	b.cyl(0.13, 0.25, Vector3(1.3, 0, 0.0), WOOD_DARK, 0.12, 8, S.PLAIN)  # a chopping stump
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, -0.4), Vector3(0.1, 0, 1.4)])
	b.spot = m + Vector3(0.55, 0, 0.45)  # tending the mound


## The murex dyers on the shore: a flat-roofed white house, a great heap of crushed shells beside it (the smell is
## part of the job), stone slabs to crack the snails, tubs of live murex in sea water, a lead vat over a hearth
## under a reed shade simmering purple, purple cloth drying, an upturned boat.
static func _murexhut(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.85, 0, -1.0))
	_cube_house(b, f, 1.25, 0.95, 0.85, 321, Color("6a1f4f"))
	var h := Vector3(0.7, 0, -0.9)  # the shell heap
	for i in 22:
		var a := i * 2.39
		var r := 0.12 + (i % 7) * 0.08
		b.ball(0.07 + _r(i, 322) * 0.04, h + Vector3(cos(a) * r, 0.42 - r * 0.7 + _r(i, 323) * 0.05, sin(a) * r * 0.8), Color("e2d4c4").darkened(_r(i, 324) * 0.15), 1.2, 4, S.PLAIN)
	b.ball(0.55, h + Vector3(0, -0.1, 0), Color("d6c8b8"), 0.6, 9, S.PLAIN)
	var v := Vector3(-0.35, 0, 0.25)  # the vat on its hearth, under the shade
	_fb(b, Transform3D(), Vector3(0.6, 0.32, 0.6), v + Vector3(0, 0.16, 0), Color("a89f8c"))
	_fb(b, Transform3D(), Vector3(0.2, 0.12, 0.04), v + Vector3(0, 0.1, 0.31), Color("e8742a"))
	b.cyl(0.25, 0.12, v + Vector3(0, 0.32, 0), Color("7a7e80"), 0.26, 12, S.PLAIN)
	b.cyl(0.22, 0.01, v + Vector3(0, 0.43, 0), Color("5a1a48"), -1.0, 12, S.PLAIN)
	b.ball(0.08, v + Vector3(0.05, 0.6, 0), Color(0.86, 0.85, 0.82), 0.8, 6, S.PLAIN)
	for x in [-0.45, 0.45]:
		for z in [-0.4, 0.4]:
			_fb(b, Transform3D(), Vector3(0.04, 0.95, 0.04), v + Vector3(x, 0.475, z), WOOD)
	_fb(b, Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3()), Vector3(1.05, 0.04, 0.95), v + Vector3(0, 0.97, 0), Color("c4a463"), S.THATCH)
	for i in 2:  # the cracking slabs, crushed shells and purple stains
		_rock(b, Transform3D(), Vector3(0.45 + i * 0.4, 0.06, 0.2), Vector3(0.36, 0.12, 0.3), Color("a89f8c"), 330 + i)
		b.cyl(0.12, 0.004, Vector3(0.5 + i * 0.4, 0.12, 0.25), Color("6a1f4f"), -1.0, 7, S.PLAIN)
	for i in 3:
		_tub(b, Vector3(0.6 + i * 0.3, 0, 0.75 + (i % 2) * 0.1), 0.13, Color("4f7a8a"))
	_laundry(b, Vector3(-1.4, 0, 0.85), Vector3(-0.3, 0, 1.3))
	var boat := Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.BACK, PI), Vector3(0.8, 0.2, 1.3))  # upturned
	b.slab(Vector3(0.95, 0.12, 0.34), boat, Color("6e4a2e"), S.PLAIN)
	b.slab(Vector3(0.8, 0.08, 0.26), boat * Transform3D(Basis(), Vector3(0, -0.09, 0)), Color("4f7a8a"), S.PLAIN)
	_tufts(b, [Vector3(1.45, 0, 0.2), Vector3(-1.45, 0, 0.2), Vector3(0.0, 0, -0.45)])
	b.spot = v + Vector3(0.5, 0, 0.3)  # stirring the vat


## A mine's timbered mouth in the rock at the back of frame f: dark opening, posts, a lintel beam, rails.
static func _adit(b: Builder, f: Transform3D, ore: Color, s: int) -> void:
	for i in 9:  # the hillside of rock round the mouth
		var a := PI + i * PI / 8
		_rock(b, f, Vector3(cos(a) * 0.75, 0.3 + (i % 3) * 0.2, -0.35 + sin(a) * 0.35), Vector3(0.6, 0.75, 0.55), ROCK_TONES[(i + s) % ROCK_TONES.size()], s + i)
	_karst(b, f * Vector3(-0.2, 0, -0.55), 0.6, 3, s + 20)
	_fb(b, f, Vector3(0.48, 0.58, 0.1), Vector3(0, 0.29, 0.02), Color("1e1a16"))
	for x in [-0.27, 0.27]:
		_fb(b, f, Vector3(0.08, 0.66, 0.08), Vector3(x, 0.33, 0.08), WOOD_DARK)
	_fb(b, f, Vector3(0.7, 0.09, 0.12), Vector3(0, 0.68, 0.08), WOOD_DARK)
	for i in 3:
		_rock(b, f, Vector3(-0.5 + i * 0.5, 0.05, 0.25), Vector3(0.2, 0.1, 0.16), ore.darkened(0.2), s + 30 + i)
	for x in [-0.12, 0.12]:
		_fb(b, f, Vector3(0.03, 0.02, 1.2), Vector3(x, 0.01, 0.65), Color("5a4a3a"))
	for i in 6:
		_fb(b, f, Vector3(0.34, 0.02, 0.05), Vector3(0, 0.005, 0.15 + i * 0.2), WOOD_DARK)


## The copper mine: an adit into the hill at the back left, rails out to the sorting floor where ore is picked
## over at a table, a timber sluice where it is washed (the spoil below it stained green), ore in a cart and in
## baskets, a miners' hut on the right.
static func _coppermine(b: Builder) -> void:
	var ore := Color("4f8a6a")  # malachite green
	var f := Transform3D(Basis(), Vector3(-0.65, 0, -0.95))
	_adit(b, f, ore, 341)
	_cart(b, f * Vector3(0.0, 0, 0.95), PI / 2, Color("8a6a4a"))
	_cottage(b, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(1.05, 0, -0.75)), 1.3, 0.8, 0.72, 0.36, 343, MUD, Color("5a4a3a"), false, 0.2, [-0.3])
	var t := Vector3(-0.85, 0, 0.75)  # the sorting table, green ore on it
	_fb(b, Transform3D(), Vector3(0.7, 0.04, 0.4), t + Vector3(0, 0.34, 0), WOOD)
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.05, 0.34, 0.35), t + Vector3(x, 0.17, 0), WOOD_DARK)
	for i in 7:
		_rock(b, Transform3D(), t + Vector3(-0.25 + i * 0.08, 0.39, (_r(i, 345) - 0.5) * 0.25), Vector3(0.07, 0.05, 0.06), ore.lightened(_r(i, 346) * 0.2) if i % 2 else Color("8a6a4a"), 345 + i)
	for i in 2:
		_heap_basket(b, t + Vector3(-0.2 + i * 0.4, 0, 0.45), ore if i else Color("8a6a4a"))
	var s := Vector3(0.45, 0, 0.45)  # the sluice: a sloping timber trough on trestles, water running down
	b.slab(Vector3(0.22, 0.12, 1.1), Transform3D(Basis(Vector3.RIGHT, 0.25), s + Vector3(0, 0.38, 0)), WOOD, S.PLAIN)
	b.slab(Vector3(0.15, 0.02, 1.05), Transform3D(Basis(Vector3.RIGHT, 0.25), s + Vector3(0, 0.44, 0)), Color("6a9ab4"), S.PLAIN)
	for z in [-0.35, 0.35]:
		_fb(b, Transform3D(), Vector3(0.3, 0.55 - z * 0.4, 0.05), s + Vector3(0, (0.55 - z * 0.4) * 0.5, z), WOOD_DARK)
	_tub(b, s + Vector3(0, 0, -0.75), 0.2, Color("6a9ab4"))
	b.ball(0.32, s + Vector3(0.05, 0, 0.85), Color("6a8a6a"), 0.35, 8, S.PLAIN)  # green-stained tailings
	_tool(b, Vector3(1.25, 0, 0.6), -0.3, Color("6a6a68"), Vector3(0.18, 0.04, 0.04))
	for i in 5:
		_rock(b, Transform3D(), Vector3(1.0 + (i % 3) * 0.17, 0.06 + (i / 3) * 0.08, 1.15), Vector3(0.16, 0.13, 0.15), ore.darkened(_r(i, 347) * 0.2), 348 + i)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 0.2), Vector3(0.0, 0, 1.45)])
	b.spot = t + Vector3(0.0, 0, 0.35)  # sorting


## The tin mine: a square shaft framed in timber with a windlass over it, its rope down the hole, a bucket coming
## up; a grey spoil heap behind; a round washing pit (buddle) where the ore is swirled clean; a stone hut.
static func _tinmine(b: Builder) -> void:
	var ore := Color("8a8e94")
	var sh := Vector3(-0.5, 0, -0.35)
	_fb(b, Transform3D(), Vector3(0.75, 0.14, 0.75), sh + Vector3(0, 0.07, 0), WOOD_DARK)  # the collar of timbers
	_fb(b, Transform3D(), Vector3(0.5, 0.15, 0.5), sh + Vector3(0, 0.075, 0), Color("141210"))
	for z in [-0.42, 0.42]:
		_fb(b, Transform3D(), Vector3(0.08, 0.75, 0.08), sh + Vector3(0, 0.375, z), WOOD)
		_fb(b, Transform3D(), Vector3(0.06, 0.06, 0.25), sh + Vector3(0.0, 0.65, z + signf(z) * 0.1), WOOD_DARK)  # crank
	b.add(_log(), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(1.6, 0.5, 1.6)), sh + Vector3(0, 0.65, 0)), WOOD, S.PLAIN)
	b.cyl(0.07, 0.25, sh + Vector3(0, 0.56, 0), Color("b8a070"), -1.0, 8, S.PLAIN)  # rope wound on the drum
	_fb(b, Transform3D(), Vector3(0.012, 0.35, 0.012), sh + Vector3(0, 0.4, 0), Color("b8a070"))
	b.cyl(0.08, 0.13, sh + Vector3(0, 0.15, 0), WOOD, 0.09, 8, S.PLAIN)
	for i in 11:  # the spoil heap at the back
		var a := i * 2.4
		var r := 0.1 + (i % 4) * 0.15
		_rock(b, Transform3D(), Vector3(-0.2, 0, -1.15) + Vector3(cos(a) * r * 1.8, 0.35 - r * 0.6, sin(a) * r * 0.5), Vector3(0.34, 0.26, 0.3), _rock_tone(i).darkened(0.15), 360 + i)
	var bu := Vector3(0.55, 0, 0.6)  # the buddle: a round pit with a rendered rim, a sweep arm, muddy water
	b.cyl(0.5, 0.12, bu, Color("b9ae98"), 0.5, 14, S.PLAIN)
	b.cyl(0.42, 0.01, bu + Vector3(0, 0.12, 0), Color("7a8a8a"), -1.0, 14, S.PLAIN)
	b.cyl(0.05, 0.3, bu + Vector3(0, 0.12, 0), WOOD_DARK, -1.0, 6, S.PLAIN)
	_fb(b, Transform3D(Basis(Vector3.UP, 0.6), Vector3()), Vector3(0.75, 0.04, 0.04), bu + Vector3(0.0, 0.38, 0), WOOD)
	for i in 3:
		_fb(b, Transform3D(Basis(Vector3.UP, 0.6), Vector3()), Vector3(0.03, 0.15, 0.03), bu + Vector3(-0.25 + i * 0.25, 0.25, 0), WOOD_DARK)
	var f := Transform3D(Basis(), Vector3(1.0, 0, -0.95))
	_block(b, f, 0.9, 0.85, 0.72, 371, Color("c8b898"))
	_old_roof(b, f, 0.9, 0.85, 0.72, 0.34)
	_arch_door(b, f, Vector3(-0.15, 0, 0.44), 0.3, 0.48)
	for i in 6:  # ingots of black tin ore, a cart
		_rock(b, Transform3D(), Vector3(-1.25 + (i % 3) * 0.17, 0.06 + (i / 3) * 0.08, 0.95), Vector3(0.16, 0.13, 0.15), ore.darkened(_r(i, 372) * 0.3), 373 + i)
	_cart(b, Vector3(-0.55, 0, 1.25), 0.0, ore.darkened(0.3))
	_tool(b, Vector3(0.0, 0, 0.0), 0.3, Color("6a6a68"), Vector3(0.18, 0.04, 0.04))
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 0.3), Vector3(1.45, 0, -0.2)])
	b.spot = sh + Vector3(0.45, 0, 0.1)  # at the windlass


## The jade mine: jade is split out of a rock face at the back with bamboo scaffolding and ladders against it; the
## boulders come down on a bamboo sledge, and are washed in a stone trough so the green shows; an eastern shelter
## of red posts and a curved roof on the right holds the tools and the tea.
static func _jademine(b: Builder) -> void:
	for i in 4:
		_karst(b, Vector3(-1.05 + i * 0.6, 0, -1.15 + (i % 2) * 0.1), 0.55 + (i % 2) * 0.15, 3, 381 + i)
	for i in 3:  # jade veins showing in the face
		_rock(b, Transform3D(), Vector3(-0.8 + i * 0.6, 0.35 + (i % 2) * 0.15, -0.78), Vector3(0.22, 0.14, 0.08), JADE.lightened(i * 0.08), 385 + i)
	for x in [-0.9, -0.3, 0.3]:  # bamboo scaffold and ladders up the face
		_fb(b, Transform3D(), Vector3(0.04, 1.2, 0.04), Vector3(x, 0.6, -0.6), Color("a8b060"))
	_fb(b, Transform3D(), Vector3(1.4, 0.04, 0.04), Vector3(-0.3, 0.6, -0.6), Color("a8b060"))
	_fb(b, Transform3D(), Vector3(1.4, 0.04, 0.04), Vector3(-0.3, 1.1, -0.6), Color("a8b060"))
	_fb(b, Transform3D(), Vector3(1.3, 0.03, 0.25), Vector3(-0.3, 0.62, -0.72), Color("b8955a"))
	for x in [-0.08, 0.08]:
		b.slab(Vector3(0.03, 0.75, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.0 + x, 0.34, -0.45)), Color("a8b060"), S.PLAIN)
	var sl := Vector3(-0.75, 0, 0.35)  # a jade boulder on a bamboo sledge
	for x in [-0.15, 0.15]:
		_fb(b, Transform3D(), Vector3(0.04, 0.04, 0.8), sl + Vector3(x, 0.02, 0), Color("a8b060"))
	_rock(b, Transform3D(), sl + Vector3(0, 0.2, 0), Vector3(0.45, 0.32, 0.4), JADE.darkened(0.15), 389)
	_limb(b, sl + Vector3(0, 0.05, 0.4), sl + Vector3(0.1, 0.02, 0.95), 0.01, 0.01, Color("b8a070"))
	var tr := Vector3(0.0, 0, 0.95)  # the washing trough
	_fb(b, Transform3D(), Vector3(0.75, 0.25, 0.4), tr + Vector3(0, 0.125, 0), Color("8a8478"))
	_fb(b, Transform3D(), Vector3(0.63, 0.02, 0.28), tr + Vector3(0, 0.24, 0), Color("6a9ab4"))
	for i in 3:
		_rock(b, Transform3D(), tr + Vector3(-0.2 + i * 0.2, 0.26, 0), Vector3(0.12, 0.09, 0.1), JADE.lightened(0.1), 390 + i)
	var g := Transform3D(Basis(), Vector3(0.95, 0, 0.3))  # the shelter
	for x in [-0.4, 0.4]:
		for z in [-0.35, 0.35]:
			_fb(b, g, Vector3(0.07, 0.8, 0.07), Vector3(x, 0.4, z), EAST_RED)
	_fb(b, g, Vector3(0.9, 0.06, 0.8), Vector3(0, 0.03, 0), Color("a8a49a"))
	_east_roof(b, Vector3(0.85, 0.32, 0.75), g * Vector3(0, 0.8, 0), EAST_ROOF)
	_fb(b, g, Vector3(0.45, 0.25, 0.25), Vector3(-0.1, 0.12, -0.15), WOOD_DARK)
	b.cyl(0.06, 0.08, g * Vector3(-0.1, 0.25, -0.15), Color("d8d8c8"), 0.05, 6, S.PLAIN)  # a teapot
	for i in 3:
		_tool(b, g * Vector3(0.38, 0, -0.33 + i * 0.12), -0.2, Color("6a6a68"), Vector3(0.14, 0.04, 0.04))
	for i in 4:
		_heap_basket(b, Vector3(1.25 - (i % 2) * 0.3, 0, 1.0 + (i / 2) * 0.3), JADE.darkened(0.1 * i), 0.8)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(0.55, 0, 1.45), Vector3(-1.45, 0, 0.0)])
	b.spot = tr + Vector3(-0.1, 0, -0.35)  # washing the jade


## The marble quarry: the whole back is a cut face stepped down in benches, wedge slots along the next block to be
## split, a block on a sledge with rollers coming out, a lifting tripod, chips everywhere, a stone shelter.
static func _marblequarry(b: Builder, stone: Color) -> void:
	for step in 3:  # the benches, each lower and further forward
		var hh := 1.05 - step * 0.32
		var z := -1.25 + step * 0.32
		_fb(b, Transform3D(), Vector3(2.9 - step * 0.5, hh, 0.36), Vector3(-0.05 - step * 0.25, hh * 0.5, z), stone.darkened(0.16 + step * 0.05))  # cut faces greyed by weather
		_fb(b, Transform3D(), Vector3(2.9 - step * 0.5, 0.02, 0.3), Vector3(-0.05 - step * 0.25, hh + 0.005, z), Color("c8bca2").lightened(step * 0.05))
		for i in 6 - step:  # the joint lines of blocks taken out
			_fb(b, Transform3D(), Vector3(0.012, hh, 0.37), Vector3(-1.3 + i * 0.5 + step * 0.0, hh * 0.5, z), stone.darkened(0.22))
		_fb(b, Transform3D(), Vector3(2.9 - step * 0.5, 0.012, 0.37), Vector3(-0.05 - step * 0.25, hh - 0.12, z), stone.darkened(0.18))
	for i in 5:  # wedge slots along the bottom bench
		_fb(b, Transform3D(), Vector3(0.06, 0.06, 0.03), Vector3(-1.1 + i * 0.25, 0.32, -0.42), WOOD_DARK)
	_karst(b, Vector3(1.2, 0, -1.2), 0.45, 3, 401)
	var sl := Vector3(-0.55, 0, 0.45)  # a block on a sledge with rollers
	_fb(b, Transform3D(), Vector3(0.7, 0.06, 0.45), sl + Vector3(0, 0.12, 0), WOOD)
	for i in 3:
		b.add(_log_short(), Transform3D(Basis(Vector3.RIGHT, PI / 2), sl + Vector3(-0.3 + i * 0.3, 0.05, 0)), WOOD_DARK, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.6, 0.38, 0.4), sl + Vector3(0, 0.34, 0), stone)
	for i in 2:
		_limb(b, sl + Vector3(0.35, 0.2, -0.15 + i * 0.3), sl + Vector3(0.95, 0.05, -0.15 + i * 0.4), 0.008, 0.008, Color("b8a070"))
	var tp := Vector3(0.55, 0, 0.25)  # the tripod lifting a block
	for a in 3:
		_limb(b, tp + Vector3(cos(a * TAU / 3), 0, sin(a * TAU / 3)) * 0.38, tp + Vector3(0, 1.1, 0), 0.03, 0.02, WOOD)
	_fb(b, Transform3D(), Vector3(0.012, 0.45, 0.012), tp + Vector3(0, 0.85, 0), Color("b8a070"))
	_fb(b, Transform3D(), Vector3(0.3, 0.22, 0.26), tp + Vector3(0, 0.5, 0), stone.darkened(0.06))
	var g := Transform3D(Basis(), Vector3(1.05, 0, 1.05))  # a lean shelter of stone and boards
	_fb(b, g, Vector3(0.7, 0.55, 0.12), Vector3(0, 0.275, -0.25), Color("c8bca2"))
	_fb(b, g, Vector3(0.12, 0.55, 0.5), Vector3(0.3, 0.275, 0), Color("c8bca2"))
	b.slab(Vector3(0.85, 0.05, 0.7), Transform3D(Basis(Vector3.RIGHT, 0.2), g * Vector3(0, 0.62, 0.0)), Color("8a6a4a"), S.PLANKS)
	_tool(b, g * Vector3(-0.2, 0, -0.1), -0.2, Color("6a6a68"), Vector3(0.18, 0.04, 0.04))
	for i in 18:
		b.ball(0.035, Vector3((_r(i, 405) - 0.5) * 2.6, 0.01, -0.2 + _r(i, 406) * 1.5), stone, 0.5, 4, S.PLAIN)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(0.1, 0, 1.45), Vector3(1.45, 0, 0.3)])
	b.spot = Vector3(-0.6, 0, -0.2)  # driving the wedges


## The limestone quarry and lime kiln: a cut face in the rock on the left with blocks taken out, a round stone kiln
## on the right burning the stone to lime, fired through its arched mouth, smoke at the top; the burnt lime in white
## heaps and baskets at the front, a woodpile for the kiln.
static func _limequarry(b: Builder, stone: Color) -> void:
	for step in 2:
		var hh := 0.95 - step * 0.35
		_fb(b, Transform3D(), Vector3(1.5 - step * 0.35, hh, 0.45), Vector3(-0.72 - step * 0.17, hh * 0.5, -1.2 + step * 0.42), stone.darkened(step * 0.05))
		for i in 3:
			_fb(b, Transform3D(), Vector3(0.012, hh, 0.46), Vector3(-1.3 + i * 0.45, hh * 0.5, -1.2 + step * 0.42), stone.darkened(0.22))
	_karst(b, Vector3(-1.2, 0, -0.3), 0.32, 2, 411)
	for i in 4:
		_fb(b, Transform3D(Basis(Vector3.UP, i * 0.2), Vector3()), Vector3(0.32, 0.22, 0.24), Vector3(-1.1 + (i % 2) * 0.38, (i / 2) * 0.22, 0.25), stone.darkened((i % 3) * 0.03))
	var k := Vector3(0.75, 0, -0.65)  # the kiln: a stone drum, wider at the foot, an arched mouth, smoke
	b.cyl(0.62, 0.35, k, Color("b9ae98"), 0.56, 14, S.PLAIN)
	b.cyl(0.56, 0.75, k + Vector3(0, 0.35, 0), Color("c8bca2"), 0.48, 14, S.PLAIN)
	b.cyl(0.4, 0.02, k + Vector3(0, 1.1, 0), Color("3a3028"), -1.0, 12, S.PLAIN)
	for i in 3:
		b.ball(0.1 + i * 0.05, k + Vector3(0.05 * i, 1.2 + i * 0.22, -0.04 * i), Color(0.82, 0.81, 0.78).lightened(i * 0.04), 0.8, 6, S.PLAIN)
	for i in 6:  # stones of the drum
		_rock(b, Transform3D(), k + Vector3(cos(i * 1.05) * 0.6, 0.2 + (i % 3) * 0.25, sin(i * 1.05) * 0.58), Vector3(0.16, 0.1, 0.05), Color("a89f8c"), 415 + i)
	_arch_door(b, Transform3D(Basis(), k + Vector3(0, 0, 0.58)), Vector3(), 0.32, 0.36, Color("2a1a14"))
	_fb(b, Transform3D(), Vector3(0.22, 0.1, 0.05), k + Vector3(0, 0.08, 0.63), Color("e8742a"))
	_woodpile(b, Vector3(1.2, 0, 0.3), 3, 4)
	for i in 3:  # the burnt lime
		b.ball(0.22 - i * 0.03, Vector3(-0.1 + i * 0.4, 0, 1.0 + (i % 2) * 0.2), Color("f2f0e8"), 0.55, 8, S.PLAIN)
	for i in 2:
		_heap_basket(b, Vector3(0.95 + i * 0.3, 0, 1.15), Color("f2f0e8"), 0.9)
	_tool(b, Vector3(0.3, 0, 0.55), 0.3, Color("6a6a68"), Vector3(0.12, 0.03, 0.09))
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, -1.45), Vector3(0.35, 0, -1.45)])
	b.spot = k + Vector3(-0.15, 0, 0.95)  # firing the kiln
