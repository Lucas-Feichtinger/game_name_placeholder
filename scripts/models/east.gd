extends "res://scripts/models/kit.gd"
## The Jade isles: eastern houses, shrine, farms and workshops.


# --- the Jade isles ---------------------------------------------------------------

static func _jadehouse(b: Builder, tier: int) -> void:
	match tier:
		11:
			_walls(b, Vector3(1.5, 0.85, 1.2), Vector3(0, 0, -0.2), Color("b08a5a"))
			b.roof(Vector3(1.7, 0.55, 1.4), Vector3(0, 0.85, -0.2), Color("c9a86a"))
			b.box(Vector3(0.3, 0.55, 0.05), Vector3(0.25, 0, 0.42), DOOR)
		12:
			_walls(b, Vector3(1.6, 1.0, 1.3), Vector3(0, 0, -0.2), EAST_WALL)
			_east_roof(b, Vector3(1.6, 0.5, 1.3), Vector3(0, 1.0, -0.2))
			b.box(Vector3(0.34, 0.6, 0.05), Vector3(0, 0, 0.47), EAST_RED)
			for x in [-0.8, 0.8]:
				b.box(Vector3(0.1, 1.0, 0.1), Vector3(x, 0, 0.45), EAST_RED)
		_:
			b.box(Vector3(2.0, 0.15, 1.7), Vector3(0, 0, -0.2), STONE)
			_walls(b, Vector3(1.8, 1.0, 1.3), Vector3(0, 0.15, -0.25), EAST_WALL)
			for x in [-0.85, -0.3, 0.3, 0.85]:
				b.box(Vector3(0.1, 1.0, 0.1), Vector3(x, 0.15, 0.45), EAST_RED)
			_east_roof(b, Vector3(1.8, 0.35, 1.4), Vector3(0, 1.15, -0.25))
			_walls(b, Vector3(1.2, 0.7, 1.0), Vector3(0, 1.56, -0.25), EAST_WALL)
			_east_roof(b, Vector3(1.2, 0.4, 1.0), Vector3(0, 2.26, -0.25))
			b.ball(0.28, Vector3(-0.85, 0.3, 0.85), Color("c46a8a"), 0.9)  # flowering tree
	_pot(b, Vector3(0.55, 0, 0.6), FLOWERS[tier % 4])
	b.cyl(0.07, 0.16, Vector3(-0.45, 0.62, 0.55), Color("d9432e"), 0.05, 6, S.PLAIN)  # a paper lantern
	_tub(b, Vector3(-0.85, 0, 0.75), 0.15, Color("6a90a0"))
	_tufts(b, [Vector3(-1.0, 0, 0.9), Vector3(1.0, 0, 0.85), Vector3(0.9, 0, -1.0)])
	b.spot = Vector3(0.75, 0, 0.6)


## An eastern hall over frame f (front +z): rendered walls on a stone footing, red posts and beam along the front,
## a curved tiled roof with upturned corners, a red door with a gold lintel, lattice windows, a paper lantern.
static func _east_hall(b: Builder, f: Transform3D, w: float, d: float, h: float, s: int, wall := EAST_WALL, roof := EAST_ROOF, door_x := -0.3) -> void:
	_fb(b, f, Vector3(w, h, d), Vector3(0, h * 0.5, 0), wall, S.PLASTER)
	_fb(b, f, Vector3(w + 0.06, 0.16, d + 0.06), Vector3(0, 0.08, 0), Color("8a8478"))
	for side in 4:
		var yaw := side * PI / 2
		_mud_face(b, f * Transform3D(Basis(Vector3.UP, yaw), Basis(Vector3.UP, yaw) * Vector3(0, 0, (d if side % 2 == 0 else w) * 0.5)), w if side % 2 == 0 else d, h, side + s * 4, wall)
	var n := maxi(2, int(w / 0.55))
	for i in n + 1:
		_fb(b, f, Vector3(0.07, h, 0.07), Vector3(-w * 0.5 + i * w / n, h * 0.5, d * 0.5 + 0.03), EAST_RED)
	_fb(b, f, Vector3(w + 0.1, 0.08, 0.08), Vector3(0, h - 0.04, d * 0.5 + 0.03), EAST_RED)
	_east_roof(b, Vector3(w, 0.42, d), f * Vector3(0, h, 0), roof, f.basis.get_euler().y)
	_fb(b, f, Vector3(0.34, 0.6, 0.04), Vector3(door_x, 0.3, d * 0.5 + 0.02), EAST_RED.darkened(0.2))
	_fb(b, f, Vector3(0.38, 0.06, 0.05), Vector3(door_x, 0.63, d * 0.5 + 0.03), Color("c9a03a"))
	_rock(b, f, Vector3(door_x, 0.03, d * 0.5 + 0.16), Vector3(0.45, 0.08, 0.22), Color("a8a49a"), 17 + s)
	for wx in [door_x + 0.5, door_x - 0.5]:
		if absf(wx) < w * 0.5 - 0.2:
			var win := Vector3(wx, 0.5, d * 0.5 + 0.02)
			_fb(b, f, Vector3(0.26, 0.26, 0.03), win, INTERIOR)
			for k in 3:
				_fb(b, f, Vector3(0.015, 0.26, 0.02), win + Vector3(-0.08 + k * 0.08, 0, 0.01), EAST_RED)
				_fb(b, f, Vector3(0.26, 0.015, 0.02), win + Vector3(0, -0.08 + k * 0.08, 0.01), EAST_RED)
	b.cyl(0.07, 0.16, f * Vector3(door_x + 0.28, h - 0.3, d * 0.5 + 0.14), Color("d9432e"), 0.05, 6, S.PLAIN)


## An open eastern pavilion over frame f: four red posts on a stone floor and a curved roof.
static func _pavilion(b: Builder, f: Transform3D, w: float, d: float, h: float, roof := EAST_ROOF) -> void:
	_fb(b, f, Vector3(w + 0.1, 0.07, d + 0.1), Vector3(0, 0.035, 0), Color("a8a49a"))
	for x in [-w * 0.5, w * 0.5]:
		for z in [-d * 0.5, d * 0.5]:
			_fb(b, f, Vector3(0.07, h, 0.07), Vector3(x, h * 0.5, z), EAST_RED)
	for z in [-d * 0.5, d * 0.5]:
		_fb(b, f, Vector3(w + 0.1, 0.07, 0.07), Vector3(0, h - 0.03, z), EAST_RED)
	_east_roof(b, Vector3(w, 0.34, d), f * Vector3(0, h, 0), roof, f.basis.get_euler().y)


## A stand of bamboo: green canes with joints, leaves at the top.
static func _bamboo(b: Builder, p: Vector3, n: int, h: float, s: int) -> void:
	for i in n:
		var q := p + Vector3((_r(i, s) - 0.5) * 0.4, 0, (_r(i, s + 1) - 0.5) * 0.3)
		var hh := h * (0.75 + _r(i, s + 2) * 0.35)
		b.cyl(0.03, hh, q, Color("8ab84e").darkened(_r(i, s + 3) * 0.2), 0.025, 5, S.PLAIN)
		for k in 3:
			b.cyl(0.034, 0.02, q + Vector3(0, hh * (0.3 + k * 0.25), 0), Color("6a8a3a"), -1.0, 5, S.PLAIN)
		b.card(q + Vector3(0, hh, 0), Vector2(0.4, 0.34), Color("7aa84a"), C.LEAF, Vector3(0, 1, 0.3))
	b.card(p + Vector3(0, h * 0.7, 0.05), Vector2(0.5, 0.4), Color("6a9a42"), C.LEAF, Vector3(0, 0.6, 1))


## The paddy farm: a thatched house on stilts at the back, a ladder up; a flooded seedling bed on the left, rice
## sheaves hanging to dry on a bamboo rack, a threshing tub and a winnowing basket, a water buffalo resting.
## The bamboo cutter: a stand of bamboo on the back left, cut canes stacked on trestles and in bundles, a bench
## where they are split and trimmed, a hut walled with split bamboo on the back right, a carrying pole.
## The incense herb garden: raised beds of herbs in different colours across the front, bunches drying upside down
## under the eaves of an open drying shed at the back, a small hall, baskets of cut herbs, a water jar.
## The lacquer grove: lacquer trees on the left scored with slanting cuts, little cups catching the sap; a worker
## at the trees; the sap strained through cloth on a frame and stored in sealed jars in a hall at the back right.
static func _lacquergrove(b: Builder) -> void:
	for i in 3:
		var p := Vector3(-1.05 + (i % 2) * 0.55, 0, -1.0 + i * 0.75)
		_tree(b, p, 0.9, Color("4e6e3a"), C.LEAF, 7)
		for k in 3:  # the cuts and the cups
			b.slab(Vector3(0.08, 0.015, 0.02), Transform3D(Basis(Vector3.BACK, 0.5), p + Vector3(0, 0.25 + k * 0.17, 0.05)), Color("2a1a14"), S.PLAIN)
		b.cyl(0.035, 0.05, p + Vector3(0.0, 0.2, 0.07), Color("8a6a40"), -1.0, 6, S.PLAIN)
	_east_hall(b, Transform3D(Basis(), Vector3(0.65, 0, -1.0)), 1.55, 0.9, 0.82, 451, Color("d8c4a0"))
	var fr := Vector3(0.45, 0, 0.3)  # the straining frame
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.04, 0.5, 0.04), fr + Vector3(x, 0.25, 0), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.6, 0.02, 0.35), fr + Vector3(0, 0.45, 0), Color("e8dcc0"))
	_fb(b, Transform3D(), Vector3(0.3, 0.01, 0.2), fr + Vector3(0, 0.465, 0), Color("4a2418"))
	_tub(b, fr + Vector3(0, 0, 0.0), 0.15, Color("3a1a10"))
	for i in 5:  # sealed jars
		var p := Vector3(0.95 + (i % 3) * 0.22, 0, 0.85 + (i / 3) * 0.3)
		b.cyl(0.09, 0.22, p, Color("5a4030"), 0.06, 8, S.PLAIN)
		b.cyl(0.07, 0.03, p + Vector3(0, 0.22, 0), Color("c0503a"), -1.0, 6, S.PLAIN)
	_basket(b, Vector3(-0.2, 0, 1.15))
	_fb(b, Transform3D(), Vector3(0.12, 0.012, 0.03), Vector3(-0.1, 0.0, 0.8), Color("6a6a68"))
	_tufts(b, [Vector3(1.45, 0, 0.1), Vector3(-1.45, 0, 1.45), Vector3(0.4, 0, 1.45)])
	b.spot = Vector3(-0.34, 0, 0.72)  # in front of the trees, over his basket


## The mulberry farm: rows of pollarded mulberry trees (stout knobbed trunks, a crown of leaves) with a ladder in
## one, baskets of leaves on a carrying pole, a hall at the back where the leaves are sorted on a long table.
## The salt works: a grid of shallow pans with earth banks fills the front, the brine whiter pan by pan; a channel
## brings sea water from the side; salt raked into white heaps, a boiling shed at the back with an iron pan over a
## fire and a chimney, sacks of salt.
## The porcelain works: a long dragon kiln climbs from the front left to the back right, stoke holes along its
## side and a chimney at its top; a hall at the back left with the potter's wheel by the door, pale ware drying on
## boards, stacks of clay saggars, blue-and-white pieces cooling, firewood.
## The incense maker: a foot-worked pounding lever beats bark and herbs to powder in a stone mortar; the paste is
## rolled onto sticks at a low table, and the sticks dry fanned out in round racks in the yard, their red tips up;
## coils of incense hang under the eaves of the hall.
## The lacquer works: a turner's lathe under a pavilion where the wooden cores are shaped, a low table where coat
## after coat is brushed on, racks of red and black ware drying in the yard, a closed damp room (the lacquer hardens
## in moist air) with its door shut, pots of lacquer.
static func _lacquerworks(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.65, 0, -1.05)), 1.65, 0.8, 0.85, 491, Color("c8a880"), EAST_ROOF, -0.2)
	var g := Transform3D(Basis(), Vector3(0.95, 0, -0.85))
	_pavilion(b, g, 0.85, 0.9, 0.85)
	_fb(b, g, Vector3(0.6, 0.06, 0.12), Vector3(0, 0.32, 0.0), WOOD_DARK)  # the lathe
	for x in [-0.25, 0.25]:
		_fb(b, g, Vector3(0.06, 0.32, 0.12), Vector3(x, 0.16, 0), WOOD_DARK)
	b.cyl(0.08, 0.14, g * Vector3(0, 0.38, 0), Color("c8a070"), 0.1, 8, S.PLAIN)
	for i in 6:
		_fb(b, g, Vector3(0.04, 0.02, 0.04), Vector3((_r(i, 492) - 0.5) * 0.6, 0.08, (_r(i, 493) - 0.2) * 0.5), Color("d8b888"))
	var t := Vector3(-0.6, 0, 0.1)  # the brushing table
	_fb(b, Transform3D(), Vector3(0.7, 0.04, 0.4), t + Vector3(0, 0.24, 0), WOOD_DARK)
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.05, 0.24, 0.35), t + Vector3(x, 0.12, 0), WOOD_DARK)
	for i in 3:
		b.cyl(0.08, 0.06, t + Vector3(-0.2 + i * 0.2, 0.26, 0), Color("8a1e16") if i != 1 else Color("1e1a1a"), 0.1, 8, S.PLAIN)
	for i in 2:
		b.cyl(0.07, 0.12, t + Vector3(0.45, 0, -0.1 + i * 0.2), Color("4a3a30"), 0.06, 8, S.PLAIN)
		b.cyl(0.06, 0.01, t + Vector3(0.45, 0.12, -0.1 + i * 0.2), Color("7a1a14") if i == 0 else Color("1e1a1a"), -1.0, 8, S.PLAIN)
	for r in 3:  # the drying racks
		var y := 0.25 + r * 0.25
		_fb(b, Transform3D(), Vector3(1.6, 0.03, 0.3), Vector3(0.45, y, 0.95), WOOD)
		for i in 7:
			var c := Color("8a1e16") if (i + r) % 2 else Color("1e1a1a")
			if i % 3 == 0:
				_fb(b, Transform3D(), Vector3(0.14, 0.08, 0.14), Vector3(-0.2 + i * 0.21, y + 0.015, 0.95), c)
			else:
				b.cyl(0.07, 0.06, Vector3(-0.2 + i * 0.21, y + 0.015, 0.95), c, 0.09, 8, S.PLAIN)
	for x in [-0.33, 1.23]:
		_fb(b, Transform3D(), Vector3(0.05, 0.85, 0.3), Vector3(x, 0.425, 0.95), WOOD_DARK)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 1.45), Vector3(-1.45, 0, 0.5)])
	b.spot = t + Vector3(0, 0, 0.35)  # brushing


## The silkworm house: a tall hall with its front open, the worms feeding on tiers of round bamboo trays stacked to
## the roof; leaves are chopped on a block outside, baskets of white cocoons, a stove keeps the house warm.
## The silk weaver: cocoons are softened in a basin of hot water and their thread wound onto a big reeling wheel;
## the silk is woven on a tall drawloom under a pavilion, a helper sitting up on its frame; skeins in bright colours
## hang to dry on a line of poles; a small hall at the back right.
## The jade carver: under a pavilion a treadle lapidary wheel grinds the stone with wet sand, a pot dripping water
## onto it; jade boulders wait in the yard, part-sawn; finished carvings sit on a display shelf at a small hall.
static func _jadecarver(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.7, 0, -1.05)), 1.55, 0.8, 0.82, 521, EAST_WALL, EAST_ROOF, 0.2)
	var g := Transform3D(Basis(), Vector3(0.85, 0, -0.65))
	_pavilion(b, g, 1.0, 0.9, 0.95)
	_fb(b, g, Vector3(0.7, 0.05, 0.35), Vector3(0, 0.4, 0), WOOD)  # the bench and wheel
	for x in [-0.3, 0.3]:
		_fb(b, g, Vector3(0.05, 0.4, 0.3), Vector3(x, 0.2, 0), WOOD_DARK)
	b.add(_wheel_stone(), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(1.4, 0.3, 1.4)), g * Vector3(0, 0.6, 0)), Color("8a8a8e"), S.PLAIN)
	_rock(b, g, Vector3(0.12, 0.5, 0.05), Vector3(0.12, 0.09, 0.1), JADE.lightened(0.1), 522)
	_fb(b, g, Vector3(0.04, 0.04, 0.4), Vector3(0, 0.6, 0), WOOD_DARK)
	_fb(b, g, Vector3(0.35, 0.03, 0.1), Vector3(0, 0.05, 0.25), WOOD)  # the treadle
	b.cyl(0.07, 0.12, g * Vector3(-0.25, 0.43, 0.05), Color("6a5a4a"), 0.05, 6, S.PLAIN)  # the water pot
	_fb(b, g, Vector3(0.35, 0.3, 0.06), Vector3(0, 0.15, -0.4), WOOD_DARK)  # the shelf of finished pieces
	for i in 4:
		_rock(b, g, Vector3(-0.12 + i * 0.08, 0.34, -0.4), Vector3(0.06, 0.09, 0.05), JADE.lightened(_r(i, 523) * 0.2), 524 + i)
	for i in 4:  # boulders in the yard, some sawn to show the green
		var p := Vector3(-1.0 + i * 0.45, 0, 0.65 + (i % 2) * 0.4)
		_rock(b, Transform3D(), p + Vector3(0, 0.15, 0), Vector3(0.38, 0.3, 0.34), Color("8a8a7a").darkened(i * 0.05), 530 + i)
		if i % 2 == 0:
			_fb(b, Transform3D(), Vector3(0.24, 0.2, 0.02), p + Vector3(0, 0.15, 0.17), JADE)
	_tub(b, Vector3(0.3, 0, 0.3), 0.14, Color("8aa4b0"))
	_sack(b, Vector3(1.25, 0, 0.6), Color("d8c89a"))  # abrasive sand
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 0.1), Vector3(0.0, 0, 1.45)])
	b.spot = g * Vector3(0, 0, 0.35)  # at the wheel
