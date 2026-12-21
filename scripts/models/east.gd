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


static func _shrine(b: Builder) -> void:
	b.box(Vector3(4.2, 0.2, 2.4), Vector3(0, 0, 0), STONE)
	var w := 1.6
	var y := 0.2
	for level in 3:
		_walls(b, Vector3(w, 0.7, w), Vector3(0.6, y, -0.2), EAST_WALL if level == 0 else EAST_RED)
		_east_roof(b, Vector3(w, 0.25, w), Vector3(0.6, y + 0.7, -0.2))
		y += 0.98
		w *= 0.72
	b.cyl(0.04, 0.5, Vector3(0.6, y, -0.2), Color("c9a03a"), 0.0, 6)  # finial
	for x in [-1.9, -0.9]:  # gate
		b.box(Vector3(0.14, 1.4, 0.14), Vector3(x, 0.2, 0.7), EAST_RED)
	b.box(Vector3(1.4, 0.12, 0.2), Vector3(-1.4, 1.6, 0.7), EAST_ROOF)
	b.cyl(0.18, 0.4, Vector3(-1.4, 0.2, -0.5), Color("5a5a5a"), 0.12, 8)  # incense burner
	b.ball(0.15, Vector3(-1.4, 1.0, -0.5), Color(0.85, 0.85, 0.85), 0.8)
	for i in 4:  # stone lanterns and moss along the platform
		var lp := Vector3(-1.9 + i * 1.25, 0.2, 1.05)
		b.box(Vector3(0.14, 0.3, 0.14), lp, Color("a8a49a"), 0.0, S.PLAIN)
		b.box(Vector3(0.22, 0.05, 0.22), lp + Vector3(0, 0.3, 0), Color("8a8478"), 0.0, S.PLAIN)
		_rock(b, Transform3D(), Vector3(-1.8 + i * 1.2, 0.18, -1.15), Vector3(0.25, 0.06, 0.1), MOSS.darkened(0.1), 190 + i)
	_tree(b, Vector3(1.7, 0.2, 0.75), 0.6, Color("c46a8a"), C.LEAF, 6)  # a flowering plum
	b.spot = Vector3(-1.4, 0.2, 0.1)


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
static func _paddyfarm(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.55, 0, -1.0))
	for x in [-0.75, 0.0, 0.75]:
		for z in [-0.4, 0.4]:
			_fb(b, f, Vector3(0.07, 0.42, 0.07), Vector3(x, 0.21, z), WOOD_DARK)
	_fb(b, f, Vector3(1.7, 0.06, 1.0), Vector3(0, 0.45, 0), Color("9a7650"))
	_fb(b, f, Vector3(1.55, 0.6, 0.8), Vector3(0, 0.78, -0.05), Color("b89a6a"), S.PLANKS)  # woven walls
	_fb(b, f, Vector3(0.3, 0.45, 0.02), Vector3(-0.35, 0.72, 0.36), INTERIOR)
	_old_roof(b, f * Transform3D(Basis(), Vector3(0, 0.48, -0.05)), 1.55, 0.8, 0.6, 0.48, true)
	for x in [-0.42, -0.28]:
		b.slab(Vector3(0.03, 0.6, 0.03), Transform3D(Basis(Vector3.RIGHT, 0.45), f * Vector3(x, 0.22, 0.62)), WOOD, S.PLAIN)
	var bed := Vector3(-0.75, 0, -0.35)  # the seedling bed
	_fb(b, Transform3D(), Vector3(1.1, 0.06, 1.3), bed + Vector3(0, 0.03, 0), Color("8a7458"))
	_fb(b, Transform3D(), Vector3(1.0, 0.02, 1.2), bed + Vector3(0, 0.06, 0), Color("6a9aa4"))
	for i in 20:
		b.card(bed + Vector3(-0.4 + (i % 5) * 0.2, 0.12, -0.45 + (i / 5) * 0.3), Vector2(0.16, 0.18), Color("9cc46a"), C.STALKS, Vector3.UP)
	for x in [0.1, 1.3]:  # the drying rack and its sheaves
		_fb(b, Transform3D(), Vector3(0.05, 0.85, 0.05), Vector3(x, 0.42, 0.35), Color("a8b060"))
	for y in [0.45, 0.78]:
		_fb(b, Transform3D(), Vector3(1.3, 0.04, 0.04), Vector3(0.7, y, 0.35), Color("a8b060"))
		for i in 6:
			_fb(b, Transform3D(), Vector3(0.12, 0.28, 0.08), Vector3(0.25 + i * 0.18, y - 0.15, 0.35), Color("d9bd62").darkened((i % 2) * 0.08))
	_fb(b, Transform3D(), Vector3(0.5, 0.3, 0.5), Vector3(-0.6, 0.15, 0.85), WOOD)  # the threshing tub
	_fb(b, Transform3D(), Vector3(0.42, 0.02, 0.42), Vector3(-0.6, 0.29, 0.85), Color("d9bd62"))
	b.cyl(0.25, 0.05, Vector3(-0.0, 0, 1.15), Color("c9a86a"), 0.28, 10, S.PLAIN)  # winnowing basket
	b.ball(0.12, Vector3(0.0, 0.04, 1.15), Color("e8dcb0"), 0.4, 7, S.PLAIN)
	var bf := Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3(1.6, 1.4, 1.6)), Vector3(0.95, 0, 1.15))  # the buffalo
	b.ball(0.2, bf * Vector3(0, 0.18, 0), Color("4a4a4e"), 0.7, 8, S.PLAIN)
	b.ball(0.08, bf * Vector3(0.22, 0.2, 0), Color("3a3a3e"), 1.0, 6, S.PLAIN)
	for sz in [-1, 1]:
		b.slab(Vector3(0.14, 0.025, 0.025), Transform3D(Basis(Vector3.UP, sz * 0.5), bf * Vector3(0.24, 0.28, sz * 0.08)), Color("d8ccb8"), S.PLAIN)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 0.3), Vector3(-0.2, 0, -1.4)])
	b.spot = Vector3(-0.6, 0, 0.5)  # threshing


## The bamboo cutter: a stand of bamboo on the back left, cut canes stacked on trestles and in bundles, a bench
## where they are split and trimmed, a hut walled with split bamboo on the back right, a carrying pole.
static func _bamboocamp(b: Builder) -> void:
	for i in 3:
		_bamboo(b, Vector3(-1.05 + i * 0.3, 0, -1.1 + (i % 2) * 0.3), 5, 1.6, 421 + i * 7)
	var f := Transform3D(Basis(), Vector3(0.85, 0, -1.0))
	_fb(b, f, Vector3(1.2, 0.75, 0.85), Vector3(0, 0.375, 0), Color("b8b070"), S.PLANKS)
	for i in 12:
		_fb(b, f, Vector3(0.02, 0.75, 0.01), Vector3(-0.55 + i * 0.1, 0.375, 0.43), Color("8a8a40"))
	_fb(b, f, Vector3(0.3, 0.55, 0.02), Vector3(-0.2, 0.275, 0.44), INTERIOR)
	_old_roof(b, f, 1.2, 0.85, 0.75, 0.42, true)
	for x in [-0.4, 0.5]:  # cut canes on trestles
		for z in [-0.15, 0.15]:
			b.slab(Vector3(0.04, 0.45, 0.04), Transform3D(Basis(Vector3.BACK, 0.3 if z < 0 else -0.3), Vector3(x, 0.2, 0.15 + z * 0.2)), WOOD_DARK, S.PLAIN)
	for i in 8:
		b.slab(Vector3(1.4, 0.05, 0.05), Transform3D(Basis(Vector3.BACK, PI / 2) * Basis(Vector3.BACK, PI / 2), Vector3(0.05, 0.4 + (i / 4) * 0.05, 0.05 + (i % 4) * 0.06)), Color("b8c060").darkened(_r(i, 430) * 0.15), S.PLAIN)
	for i in 3:  # bundles tied with cord
		var p := Vector3(-1.15 + i * 0.3, 0, 0.55)
		b.cyl(0.11, 1.0, p + Vector3(0, 0.0, 0), Color("a8b060").darkened(i * 0.05), -1.0, 7, S.PLAIN)
		b.cyl(0.115, 0.04, p + Vector3(0, 0.35, 0), Color("8a6a40"), -1.0, 7, S.PLAIN)
	var bench := Vector3(0.75, 0, 0.85)  # the splitting bench, strips and a blade
	_fb(b, Transform3D(), Vector3(0.7, 0.05, 0.3), bench + Vector3(0, 0.3, 0), WOOD)
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.05, 0.3, 0.26), bench + Vector3(x, 0.15, 0), WOOD_DARK)
	for i in 5:
		_fb(b, Transform3D(), Vector3(0.6, 0.012, 0.025), bench + Vector3(0, 0.335, -0.1 + i * 0.05), Color("d8d090"))
	_fb(b, Transform3D(), Vector3(0.14, 0.02, 0.04), bench + Vector3(0.2, 0.35, 0.1), Color("6a6a68"))
	b.slab(Vector3(1.0, 0.03, 0.03), Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.3, 0.04, 1.25)), Color("c9b48a"), S.PLAIN)
	for i in 2:
		_heap_basket(b, Vector3(-0.75 + i * 0.9, 0, 1.25 - i * 0.27), Color("d8d090"), 0.8)
	_tufts(b, [Vector3(1.45, 0, 0.3), Vector3(-1.45, 0, 1.45), Vector3(0.2, 0, -0.6)])
	b.spot = bench + Vector3(0, 0, -0.35)  # splitting cane


## The incense herb garden: raised beds of herbs in different colours across the front, bunches drying upside down
## under the eaves of an open drying shed at the back, a small hall, baskets of cut herbs, a water jar.
static func _herbgarden(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.85, 0, -1.05)), 1.25, 0.8, 0.78, 441)
	var g := Transform3D(Basis(), Vector3(0.75, 0, -1.05))
	_pavilion(b, g, 1.2, 0.75, 0.85, Color("5a6a4a"))
	_fb(b, g, Vector3(1.2, 0.03, 0.03), Vector3(0, 0.75, 0.3), WOOD_DARK)
	for i in 8:  # bunches hanging upside down
		var c: Color = [Color("8a9a4a"), Color("c0503a"), Color("b0a050"), Color("7a8a6a")][i % 4]
		_fb(b, g, Vector3(0.08, 0.2, 0.06), Vector3(-0.5 + i * 0.14, 0.62, 0.3), c)
	for i in 3:
		_fb(b, g, Vector3(0.9, 0.03, 0.4), Vector3(0, 0.2 + i * 0.2, -0.15), Color("c9a86a"))
	var colors := [Color("9ab84e"), Color("c0503a"), Color("b8a8d0"), Color("d9bd62")]
	for row in 2:  # the raised beds, edged with stones
		for i in 2:
			var p := Vector3(-0.75 + i * 1.1, 0, 0.1 + row * 0.75)
			_fb(b, Transform3D(), Vector3(0.95, 0.12, 0.55), p + Vector3(0, 0.06, 0), Color("6a4a32"), S.SOIL)
			for k in 8:
				_rock(b, Transform3D(), p + Vector3(-0.45 + (k % 4) * 0.3, 0.06, -0.28 + (k / 4) * 0.56), Vector3(0.12, 0.07, 0.08), _rock_tone(k), 445 + k + i * 9)
			for k in 6:
				b.card(p + Vector3(-0.32 + (k % 3) * 0.32, 0.25, -0.12 + (k / 3) * 0.24), Vector2(0.28, 0.26), colors[(row * 2 + i) % 4].darkened((k % 2) * 0.1), C.BUSH, Vector3(0, 1, 0.3))
	for i in 2:
		_heap_basket(b, Vector3(1.25, 0, 0.1 + i * 0.35), colors[i + 1], 0.8)
	b.cyl(0.12, 0.3, Vector3(-1.35, 0, -0.35), Color("6a5a4a"), 0.09, 8, S.PLAIN)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 1.45), Vector3(0.0, 0, -0.45)])
	b.spot = Vector3(-0.2, 0, 0.45)  # weeding between the beds


## The lacquer grove: lacquer trees on the left scored with slanting cuts, little cups catching the sap; a worker
## at the trees; the sap strained through cloth on a frame and stored in sealed jars in a hall at the back right.
static func _lacquergrove(b: Builder) -> void:
	for i in 3:
		var p := Vector3(-1.05 + (i % 2) * 0.55, 0, -1.0 + i * 0.75)
		_tree(b, p, 0.9, Color("4e6e3a"), C.LEAF, 7)
		for k in 3:  # the cuts and the cups
			_fb(b, Transform3D(Basis(Vector3.BACK, 0.5), Vector3()), Vector3(0.08, 0.015, 0.02), p + Vector3(0, 0.25 + k * 0.17, 0.05), Color("2a1a14"))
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
	b.spot = Vector3(-0.65, 0, -0.1)  # tapping the trees


## The mulberry farm: rows of pollarded mulberry trees (stout knobbed trunks, a crown of leaves) with a ladder in
## one, baskets of leaves on a carrying pole, a hall at the back where the leaves are sorted on a long table.
static func _mulberryfarm(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.6, 0, -1.05)), 1.75, 0.8, 0.8, 461, EAST_WALL, Color("5a6a4a"), 0.2)
	for i in 4:
		var p := Vector3(-1.0 + (i % 2) * 0.75 + (i / 2) * 0.25, 0, 0.1 + (i / 2) * 0.75)
		_limb(b, p, p + Vector3(0, 0.45, 0), 0.08, 0.07, Color("6a5444"))
		b.ball(0.1, p + Vector3(0, 0.47, 0), Color("6a5444"), 0.7, 6, S.PLAIN)
		for k in 4:
			var a := k * TAU / 4 + i
			_limb(b, p + Vector3(0, 0.47, 0), p + Vector3(cos(a) * 0.18, 0.78, sin(a) * 0.18), 0.025, 0.015, Color("7a6454"))
			b.card(p + Vector3(cos(a) * 0.2, 0.82, sin(a) * 0.2), Vector2(0.36, 0.3), Color("5a8a3a").lightened(_r(k + i * 4, 462) * 0.1), C.LEAF, Vector3(cos(a), 1, sin(a)))
	for x in [-0.08, 0.08]:  # a ladder in a tree
		b.slab(Vector3(0.03, 0.8, 0.03), Transform3D(Basis(Vector3.BACK, -0.35), Vector3(-0.1 + x, 0.36, 0.95)), Color("a8b060"), S.PLAIN)
	var t := Vector3(1.0, 0, -0.8)  # the sorting table
	_fb(b, Transform3D(), Vector3(0.6, 0.04, 0.9), t + Vector3(0, 0.34, 0), WOOD)
	for z in [-0.4, 0.4]:
		_fb(b, Transform3D(), Vector3(0.55, 0.34, 0.05), t + Vector3(0, 0.17, z), WOOD_DARK)
	for i in 6:
		b.card(t + Vector3(-0.15 + (i % 2) * 0.3, 0.4, -0.3 + (i / 2) * 0.3), Vector2(0.22, 0.18), Color("6a9a42"), C.LEAF, Vector3.UP)
	for i in 2:
		_heap_basket(b, Vector3(0.75 + i * 0.6, 0, 0.6), Color("5a8a3a"))
	b.slab(Vector3(0.75, 0.025, 0.025), Transform3D(Basis(Vector3.BACK, 0.05), Vector3(1.05, 0.25, 0.6)), Color("c9b48a"), S.PLAIN)
	for i in 3:
		_heap_basket(b, Vector3(0.85 + i * 0.25, 0, 1.25), Color("6a9a42"), 0.8)
	_tufts(b, [Vector3(1.45, 0, 0.1), Vector3(-1.45, 0, 1.45), Vector3(-0.3, 0, -0.45)])
	b.spot = t + Vector3(-0.4, 0, 0.1)  # sorting leaves


## The salt works: a grid of shallow pans with earth banks fills the front, the brine whiter pan by pan; a channel
## brings sea water from the side; salt raked into white heaps, a boiling shed at the back with an iron pan over a
## fire and a chimney, sacks of salt.
static func _saltworks(b: Builder) -> void:
	for i in 6:
		var p := Vector3(-0.95 + (i % 3) * 0.72, 0, 0.15 + (i / 3) * 0.7)
		_fb(b, Transform3D(), Vector3(0.68, 0.07, 0.66), p + Vector3(0, 0.035, 0), Color("9a8468"))
		_fb(b, Transform3D(), Vector3(0.58, 0.02, 0.56), p + Vector3(0, 0.07, 0), [Color("5a8aa4"), Color("7aa0b4"), Color("9ab8c4"), Color("c4d4d8"), Color("e0e6e4"), Color("f4f2ec")][i])
	_fb(b, Transform3D(), Vector3(0.12, 0.03, 1.45), Vector3(1.38, 0.02, 0.5), Color("5a8aa4"))  # the channel
	for i in 3:
		b.ball(0.16, Vector3(-0.95 + i * 0.72, 0.05, -0.35), Color("f4f2ec"), 0.75, 7, S.PLAIN)
	var f := Transform3D(Basis(), Vector3(0.0, 0, -1.1))
	_fb(b, f, Vector3(1.9, 0.55, 0.12), Vector3(0, 0.275, -0.3), Color("cbb894"), S.PLASTER)
	for x in [-0.9, 0.0, 0.9]:
		_fb(b, f, Vector3(0.08, 0.85, 0.08), Vector3(x, 0.425, 0.3), EAST_RED)
	b.slab(Vector3(2.1, 0.06, 0.9), Transform3D(Basis(Vector3.RIGHT, 0.3), f * Vector3(0, 0.78, 0)), Color("c9a86a"), S.THATCH)
	_fb(b, f, Vector3(0.7, 0.25, 0.5), Vector3(-0.35, 0.125, 0), Color("8a8478"))  # the hearth and its pan
	_fb(b, f, Vector3(0.65, 0.06, 0.45), Vector3(-0.35, 0.28, 0), Color("4a4a48"))
	_fb(b, f, Vector3(0.55, 0.02, 0.35), Vector3(-0.35, 0.31, 0), Color("e8e6dc"))
	_fb(b, f, Vector3(0.2, 0.1, 0.04), Vector3(-0.35, 0.08, 0.26), Color("e8742a"))
	_fb(b, f, Vector3(0.2, 1.2, 0.2), Vector3(-0.85, 0.6, -0.2), Color("8a8478"))
	b.ball(0.1, f * Vector3(-0.82, 1.32, -0.2), Color(0.8, 0.79, 0.76), 0.8, 6, S.PLAIN)
	for i in 4:
		_sack(b, f * Vector3(0.35 + (i % 2) * 0.28, 0, -0.05 + (i / 2) * 0.25), Color("e8e2d4"))
	b.slab(Vector3(0.03, 0.75, 0.03), Transform3D(Basis(Vector3.FORWARD, 0.5), Vector3(0.05, 0.32, 0.5)), WOOD, S.PLAIN)  # a salt rake
	_fb(b, Transform3D(), Vector3(0.22, 0.05, 0.04), Vector3(-0.12, 0.0, 0.5), WOOD_DARK)
	_tufts(b, [Vector3(1.45, 0, -0.5), Vector3(-1.45, 0, -0.6), Vector3(1.45, 0, 1.45)])
	b.spot = Vector3(0.25, 0, 0.5)  # raking salt


## The porcelain works: a long dragon kiln climbs from the front left to the back right, stoke holes along its
## side and a chimney at its top; a hall at the back left with the potter's wheel by the door, pale ware drying on
## boards, stacks of clay saggars, blue-and-white pieces cooling, firewood.
static func _porcelainworks(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(-0.85, 0, -1.05)), 1.25, 0.8, 0.8, 471)
	var a := Vector3(-0.95, 0, 0.95)
	var c := Vector3(0.95, 0, -0.6)
	var n := 6
	for i in n:  # the kiln: barrel-vaulted chambers, each a little higher up the slope
		var p := a.lerp(c, (i + 0.5) / n)
		var y := i * 0.07
		var yaw := atan2(-(c - a).z, (c - a).x)
		b.slab(Vector3(0.48, 0.22 + y, 0.5), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, (0.22 + y) * 0.5, 0)), Color("9a6a4a"), S.PLAIN)
		b.add(_log(), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2).scaled(Vector3(2.2, 0.42, 2.2)), p + Vector3(0, 0.22 + y, 0)), Color("8a5a3c").darkened((i % 2) * 0.06), S.PLAIN)
		_fb(b, Transform3D(Basis(Vector3.UP, yaw), Vector3()), Vector3(0.12, 0.12, 0.04), p + Vector3(0, 0.1, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.26), Color("e8742a") if i % 2 == 0 else Color("2a1a14"))
	_fb(b, Transform3D(), Vector3(0.26, 1.1, 0.26), c + Vector3(0.2, 0.55, -0.15), Color("8a6a4a"))
	for i in 2:
		b.ball(0.1 + i * 0.05, c + Vector3(0.22 + i * 0.05, 1.22 + i * 0.22, -0.15), Color(0.8, 0.79, 0.76), 0.8, 6, S.PLAIN)
	var w := Vector3(-0.35, 0, -0.45)  # the wheel by the hall door
	b.cyl(0.16, 0.22, w, WOOD_DARK, 0.14, 10, S.PLAIN)
	b.cyl(0.07, 0.08, w + Vector3(0, 0.22, 0), Color("e8eef4"), 0.05, 7, S.PLAIN)
	for r in 2:  # boards of drying ware
		_fb(b, Transform3D(), Vector3(0.9, 0.03, 0.25), Vector3(0.6, 0.3 + r * 0.25, 0.65), WOOD)
		for i in 5:
			b.cyl(0.05, 0.1, Vector3(0.25 + i * 0.17, 0.32 + r * 0.25, 0.65), Color("efece4") if r == 0 else Color("e8eef4"), 0.04, 7, S.PLAIN)
			if r == 1:
				b.cyl(0.052, 0.025, Vector3(0.25 + i * 0.17, 0.36 + r * 0.25, 0.65), Color("3a5a9a"), -1.0, 7, S.PLAIN)
	for x in [0.17, 1.03]:
		_fb(b, Transform3D(), Vector3(0.04, 0.55, 0.22), Vector3(x, 0.275, 0.65), WOOD_DARK)
	for i in 6:  # the saggars
		b.cyl(0.12, 0.12, Vector3(-1.3 + (i % 2) * 0.26, (i / 2) * 0.12, -0.15), Color("a88a6a"), -1.0, 8, S.PLAIN)
	_woodpile(b, Vector3(0.3, 0, 1.3), 3, 5)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 0.3)])
	b.spot = w + Vector3(0.1, 0, 0.3)  # at the wheel


## The incense maker: a foot-worked pounding lever beats bark and herbs to powder in a stone mortar; the paste is
## rolled onto sticks at a low table, and the sticks dry fanned out in round racks in the yard, their red tips up;
## coils of incense hang under the eaves of the hall.
static func _incenseworks(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.2, 0, -1.05))
	_east_hall(b, f, 2.2, 0.8, 0.82, 481, EAST_WALL, EAST_ROOF, -0.6)
	for i in 4:  # hanging coils
		b.cyl(0.09, 0.03, f * Vector3(0.1 + i * 0.25, 0.55, 0.55), Color("8a5a3a"), 0.04, 10, S.PLAIN)
		_fb(b, f, Vector3(0.01, 0.2, 0.01), Vector3(0.1 + i * 0.25, 0.68, 0.55), Color("b8a070"))
	var m := Vector3(-0.85, 0, 0.0)  # the pounding lever and mortar
	b.cyl(0.18, 0.25, m, Color("8a8478"), 0.15, 10, S.PLAIN)
	b.cyl(0.11, 0.01, m + Vector3(0, 0.25, 0), Color("8a5a3a"), -1.0, 8, S.PLAIN)
	b.slab(Vector3(1.1, 0.07, 0.08), Transform3D(Basis(Vector3.BACK, -0.2), m + Vector3(0.45, 0.45, 0)), WOOD, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.08, 0.25, 0.08), m + Vector3(0, 0.3, 0), WOOD_DARK)
	for z in [-0.1, 0.1]:
		_fb(b, Transform3D(), Vector3(0.05, 0.42, 0.05), m + Vector3(0.55, 0.21, z), WOOD_DARK)
	var t := Vector3(-0.85, 0, 0.85)  # the rolling table
	_fb(b, Transform3D(), Vector3(0.7, 0.04, 0.4), t + Vector3(0, 0.24, 0), WOOD)
	for x in [-0.3, 0.3]:
		_fb(b, Transform3D(), Vector3(0.05, 0.24, 0.35), t + Vector3(x, 0.12, 0), WOOD_DARK)
	for i in 10:
		_fb(b, Transform3D(), Vector3(0.012, 0.012, 0.3), t + Vector3(-0.25 + i * 0.05, 0.27, 0), Color("a8322a"))
	for k in 3:  # the drying racks: sticks fanned out round a hub
		var p := Vector3(0.05 + (k % 2) * 0.75, 0, 0.25 + (k / 2) * 0.75 + (k % 2) * 0.2)
		b.cyl(0.25, 0.04, p, Color("c9a86a"), -1.0, 12, S.PLAIN)
		for i in 16:
			var a := i * TAU / 16
			b.slab(Vector3(0.012, 0.4, 0.012), Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), 0.55), p + Vector3(cos(a) * 0.12, 0.2, sin(a) * 0.12)), Color("8a5a3a"), S.PLAIN)
			b.ball(0.015, p + Vector3(cos(a) * 0.24, 0.37, sin(a) * 0.24), Color("c0302a"), 1.0, 4, S.PLAIN)
	for i in 2:
		_sack(b, Vector3(1.25, 0, 0.0 + i * 0.3), Color("b06a3a"))
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, -0.45), Vector3(-0.2, 0, 1.45)])
	b.spot = m + Vector3(0.75, 0.0, 0.0)  # on the lever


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
static func _silkworms(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.3, 0, -0.95))
	_fb(b, f, Vector3(2.2, 1.2, 0.12), Vector3(0, 0.6, -0.5), EAST_WALL, S.PLASTER)
	_mud_face(b, f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.56)), 2.2, 1.2, 501)
	for sx in [-1, 1]:
		_fb(b, f, Vector3(0.12, 1.2, 1.0), Vector3(sx * 1.05, 0.6, 0), EAST_WALL, S.PLASTER)
	for x in [-1.05, -0.35, 0.35, 1.05]:
		_fb(b, f, Vector3(0.08, 1.2, 0.08), Vector3(x, 0.6, 0.5), EAST_RED)
	_fb(b, f, Vector3(2.3, 0.08, 0.08), Vector3(0, 1.17, 0.5), EAST_RED)
	_east_roof(b, Vector3(2.2, 0.42, 1.0), f * Vector3(0, 1.2, 0), EAST_ROOF)
	for col in 3:  # the trays, five high in three racks
		var x := -0.7 + col * 0.7
		for z in [-0.35, 0.3]:
			_fb(b, f, Vector3(0.04, 1.1, 0.04), Vector3(x + 0.28, 0.55, z), Color("a8b060"))
			_fb(b, f, Vector3(0.04, 1.1, 0.04), Vector3(x - 0.28, 0.55, z), Color("a8b060"))
		for k in 5:
			b.cyl(0.27, 0.04, f * Vector3(x, 0.12 + k * 0.21, 0), Color("c9a86a"), -1.0, 12, S.PLAIN)
			b.cyl(0.22, 0.015, f * Vector3(x, 0.16 + k * 0.21, 0), Color("7da656"), -1.0, 10, S.PLAIN)
	var c := Vector3(0.55, 0, 0.55)  # the leaf block
	b.cyl(0.18, 0.35, c, WOOD_DARK, 0.17, 10, S.PLAIN)
	b.card(c + Vector3(0, 0.4, 0), Vector2(0.26, 0.2), Color("6a9a42"), C.LEAF, Vector3.UP)
	_fb(b, Transform3D(Basis(Vector3.UP, 0.4), Vector3()), Vector3(0.2, 0.02, 0.06), c + Vector3(0.05, 0.37, 0.05), Color("6a6a68"))
	for i in 3:
		_heap_basket(b, Vector3(-0.8 + i * 0.35, 0, 0.6 + (i % 2) * 0.2), Color("f6f2e6"), 0.9)
	for i in 2:
		_heap_basket(b, Vector3(1.1, 0, 0.95 + i * 0.35), Color("5a8a3a"))
	var s := Vector3(1.2, 0, -0.1)  # the stove
	_fb(b, Transform3D(), Vector3(0.4, 0.35, 0.4), s + Vector3(0, 0.175, 0), Color("8a8478"))
	_fb(b, Transform3D(), Vector3(0.14, 0.1, 0.03), s + Vector3(0, 0.12, 0.21), Color("e8742a"))
	_fb(b, Transform3D(), Vector3(0.12, 0.6, 0.12), s + Vector3(0.1, 0.65, -0.1), Color("6e665a"))
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(0.0, 0, 1.45), Vector3(1.45, 0, 0.45)])
	b.spot = c + Vector3(-0.3, 0, 0.1)  # chopping leaves


## The silk weaver: cocoons are softened in a basin of hot water and their thread wound onto a big reeling wheel;
## the silk is woven on a tall drawloom under a pavilion, a helper sitting up on its frame; skeins in bright colours
## hang to dry on a line of poles; a small hall at the back right.
static func _silkweaver(b: Builder) -> void:
	_east_hall(b, Transform3D(Basis(), Vector3(0.85, 0, -1.05)), 1.2, 0.8, 0.8, 511)
	var g := Transform3D(Basis(), Vector3(-0.65, 0, -0.75))
	_pavilion(b, g, 1.3, 1.1, 1.25)
	for x in [-0.4, 0.4]:  # the drawloom: a tall frame, the warp, the cloth, a seat up top
		for z in [-0.35, 0.35]:
			_fb(b, g, Vector3(0.05, 1.1, 0.05), Vector3(x, 0.55, z), WOOD_DARK)
	_fb(b, g, Vector3(0.85, 0.05, 0.8), Vector3(0, 1.08, 0), WOOD)
	for i in 14:
		_fb(b, g, Vector3(0.008, 0.6, 0.008), Vector3(-0.32 + i * 0.05, 0.75, -0.05), Color("f2e8c8"))
	_fb(b, g, Vector3(0.7, 0.012, 0.5), Vector3(0, 0.45, 0.05), Color("d9c06a"))
	for k in 3:
		_fb(b, g, Vector3(0.7, 0.014, 0.04), Vector3(0, 0.46, -0.1 + k * 0.12), Color("c0503a"))
	_fb(b, g, Vector3(0.75, 0.06, 0.08), Vector3(0, 0.38, 0.3), WOOD)
	var bs := Vector3(0.25, 0, 0.35)  # the basin and the reeling wheel
	_fb(b, Transform3D(), Vector3(0.45, 0.3, 0.45), bs + Vector3(0, 0.15, 0), Color("8a8478"))
	b.cyl(0.17, 0.01, bs + Vector3(0, 0.3, 0), Color("8aa4b0"), -1.0, 10, S.PLAIN)
	for i in 5:
		b.ball(0.03, bs + Vector3(-0.08 + i * 0.04, 0.31, (_r(i, 512) - 0.5) * 0.15), Color("f6f2e6"), 1.3, 4, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.14, 0.08, 0.03), bs + Vector3(0, 0.06, 0.23), Color("e8742a"))
	var wh := bs + Vector3(0.6, 0.5, 0)
	for z in [-0.18, 0.18]:
		_fb(b, Transform3D(), Vector3(0.05, 0.55, 0.05), wh + Vector3(0, -0.225, z), WOOD_DARK)
	for i in 6:
		var a := i * TAU / 6
		b.slab(Vector3(0.02, 0.5, 0.3), Transform3D(Basis(Vector3.BACK, a), wh + Vector3(cos(a + PI / 2) * 0.25, sin(a + PI / 2) * 0.25, 0)), Color("e8dcb0") if i % 2 else WOOD, S.PLAIN)
	for x in [-1.35, -0.35]:  # skeins drying on a line
		_fb(b, Transform3D(), Vector3(0.05, 0.8, 0.05), Vector3(x, 0.4, 1.2), Color("a8b060"))
	_fb(b, Transform3D(), Vector3(1.05, 0.03, 0.03), Vector3(-0.85, 0.78, 1.2), Color("a8b060"))
	for i in 6:
		_fb(b, Transform3D(), Vector3(0.08, 0.3, 0.04), Vector3(-1.22 + i * 0.15, 0.6, 1.2), [Color("c0503a"), Color("d9c06a"), Color("4fa37a"), Color("3a5a9a"), Color("e8a0b0"), Color("f2e8c8")][i])
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(0.4, 0, 1.45), Vector3(-1.45, 0, 0.35)])
	b.spot = bs + Vector3(0.0, 0, 0.35)  # reeling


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
