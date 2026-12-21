extends "res://scripts/models/kit.gd"
## Town workshops on the square plot: wine and oil presses, sail loft, tailor, dye works, parchment, mason, sculptor, smithy.


# --- workshops on the square plot ----------------------------------------------------------------
# Laid out for 2×2 tiles: x and z from -1.5 to 1.5, the front (+z) toward the camera. Each trade's work steps get
# their own place on the plot, and the buildings are put round them (see DESIGN.md, "Workshop forms").

## A town house on two floors over frame f: a stone ground floor with corner blocks, a rendered upper floor, an
## old tiled roof; an arched door and shuttered windows to the front (+z).
static func _town_house(b: Builder, f: Transform3D, w: float, d: float, s: int, wall: Color, shutter: Color, door_x := 0.0) -> void:
	var h0 := 0.7
	var h1 := 0.62
	_block(b, f, w, d, h0, s, Color("d6c6a4"))
	_block(b, f, w, d, h1, s + 4, wall, h0)
	_fb(b, f, Vector3(w + 0.06, 0.05, d + 0.06), Vector3(0, h0, 0), Color("c8bca2"))  # a string course between the floors
	_old_roof(b, f, w, d, h0 + h1, 0.4)
	for sx in [-1, 1]:
		_quoins(b, f, sx * w * 0.5, d * 0.5, h0)
	_arch_door(b, f, Vector3(door_x, 0, d * 0.5 + 0.02), 0.34, 0.55)
	for x in [-w * 0.32, w * 0.32]:
		if absf(x - door_x) > 0.32:
			_win(b, f, Vector3(x, 0.4, d * 0.5 + 0.02), shutter, true)
		_win(b, f, Vector3(x, h0 + 0.32, d * 0.5 + 0.02), shutter)


## A rope coil lying on the ground.
static func _coil(b: Builder, p: Vector3, r := 0.14) -> void:
	b.cyl(r, 0.07, p, Color("b8a070"), -1.0, 10, S.PLAIN)
	b.cyl(r * 0.45, 0.075, p, Color("6a5a40"), -1.0, 8, S.PLAIN)


## A standing figure in stone: a base, legs, a torso, arms and a head (s scales it).
static func _statue(b: Builder, p: Vector3, s: float, c := MARBLE, yaw := 0.0) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p)
	_fb(b, f, Vector3(0.24, 0.12, 0.22), Vector3(0, 0.06, 0), c.darkened(0.08))
	for x in [-0.05, 0.05]:
		_fb(b, f, Vector3(0.07, 0.36, 0.08), Vector3(x, 0.3, 0.02 if x > 0 else -0.02), c)
	_fb(b, f, Vector3(0.2, 0.3, 0.12), Vector3(0, 0.62, 0), c)
	for x in [-0.13, 0.13]:
		_fb(b, f, Vector3(0.05, 0.28, 0.06), Vector3(x, 0.58, 0), c.darkened(0.04))
	b.ball(0.065 * s, f * Vector3(0, 0.85, 0), c, 1.1, 6, S.PLAIN)


## The wine press: the grapes are trodden in a raised vat, the must runs out of a spout into a sunken basin; the
## trodden skins go under a long lever beam held in a stone pier at the back, a stone hung on its tip pulling it
## down; the new wine works in big jars sunk to their shoulders along the front; the press house holds the jars.
static func _winepress(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.45, 0, -1.0))
	_cottage(b, f, 2.1, 0.9, 0.88, 0.46, 11, LIME, Color("6b3a6e"), false, 0.5, [-0.5])
	_climber(b, f * Vector3(0.95, 0, 0.47), 0.8)
	var v := Vector3(-0.75, 0, 0.35)  # the treading vat: rendered walls, purple must, grapes, a spout to the basin
	_fb(b, Transform3D(), Vector3(1.1, 0.3, 0.95), v + Vector3(0, 0.15, 0), Color("ddd0b4"), S.PLASTER)
	_fb(b, Transform3D(), Vector3(0.94, 0.02, 0.8), v + Vector3(0, 0.295, 0), Color("4a2440"))
	for i in 14:
		b.ball(0.04, v + Vector3((_r(i, 201) - 0.5) * 0.8, 0.31, (_r(i, 202) - 0.5) * 0.65), Color("5b3a6a").lightened(_r(i, 203) * 0.15), 1.0, 4, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.18, 0.05, 0.08), v + Vector3(0.6, 0.22, 0.2), Color("c8bca2"))
	b.cyl(0.2, 0.05, v + Vector3(0.82, 0, 0.2), Color("c8bca2"), -1.0, 10, S.PLAIN)
	b.cyl(0.15, 0.052, v + Vector3(0.82, 0, 0.2), Color("4a2440"), -1.0, 10, S.PLAIN)
	# the lever press on the right: pier, beam, press bed with the bundle of skins, guide posts, the hung stone
	var root := Vector3(1.15, 0.85, -1.3)
	var tip := Vector3(1.15, 0.45, 0.95)
	_block(b, Transform3D(Basis(), Vector3(1.15, 0, -1.3)), 0.45, 0.35, 1.0, 21, Color("d8ccb0"))
	_limb(b, root, tip, 0.07, 0.055, WOOD_DARK)
	var bed := Vector3(1.15, 0, -0.65)
	b.cyl(0.34, 0.12, bed, Color("c8bca2"), -1.0, 12, S.PLAIN)
	b.cyl(0.24, 0.2, bed + Vector3(0, 0.12, 0), Color("5a2a40"), -1.0, 10, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.5, 0.05, 0.5), bed + Vector3(0, 0.34, 0), WOOD)
	for i in 3:
		_fb(b, Transform3D(), Vector3(0.14, 0.1, 0.4), bed + Vector3(0, 0.42 + i * 0.1, 0), WOOD.darkened(i * 0.06))
	for x in [-0.17, 0.17]:
		_fb(b, Transform3D(), Vector3(0.07, 0.9, 0.07), Vector3(1.15 + x, 0.45, 0.05), WOOD)
	_fb(b, Transform3D(), Vector3(0.45, 0.06, 0.08), Vector3(1.15, 0.92, 0.05), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.015, 0.22, 0.015), tip + Vector3(0, -0.12, 0), Color("b8a070"))
	_rock(b, Transform3D(), tip + Vector3(0, -0.3, 0), Vector3(0.3, 0.24, 0.28), Color("b9ae98"), 205)
	for i in 5:  # the jars along the front, sunk to their shoulders; lids on some
		var p := Vector3(-1.25 + i * 0.36, 0, 1.25)
		b.cyl(0.16, 0.06, p, Color("8a6a4a"), 0.17, 10, S.PLAIN)
		b.cyl(0.15, 0.1, p + Vector3(0, 0.05, 0), CLAY, 0.1, 10, S.PLAIN)
		b.cyl(0.1, 0.02, p + Vector3(0, 0.15, 0), Color("2a1a22") if i % 2 else CLAY.darkened(0.2), -1.0, 8, S.PLAIN)
	for i in 3:
		_heap_basket(b, Vector3(0.05 + i * 0.28, 0, 0.85 - (i % 2) * 0.12), Color("5b3a6a"))
	for i in 3:
		_amphora(b, Vector3(-1.35 + i * 0.2, 0, -0.35), 0.9)
	_cypress(b, Vector3(0.4, 0, -0.35), 1.3)
	_tufts(b, [Vector3(1.45, 0, 0.5), Vector3(-1.45, 0, 1.45), Vector3(0.55, 0, 1.45)])
	b.spot = v + Vector3(-0.1, 0.3, 0.0)  # treading the grapes


## The oil press: a mule walks the stone crusher (trapetum) round on the front left, the mash goes into flat rope
## baskets stacked under a screw press in an open stone shed at the back right, the oil settles in three stepped
## tanks on the left and goes into jars by the shed.
static func _oilpress(b: Builder) -> void:
	var g := Transform3D(Basis(), Vector3(0.55, 0, -0.95))
	_open_shed(b, g, 1.8, 0.95, 0.95, 1.35, LIME, 141)
	var bed := g * Vector3(0.0, 0.06, 0.05)
	b.cyl(0.38, 0.12, bed, Color("c8bca2"), -1.0, 12, S.PLAIN)  # the press bed, with its run-off lip
	_fb(b, g, Vector3(0.1, 0.05, 0.25), Vector3(0, 0.12, 0.45), Color("c8bca2"))
	for i in 7:  # the stack of rope baskets full of mash
		b.cyl(0.24, 0.045, bed + Vector3(0, 0.12 + i * 0.05, 0), Color("a88a50") if i % 2 else Color("6a5a30"), -1.0, 10, S.PLAIN)
	_fb(b, g, Vector3(0.55, 0.05, 0.55), Vector3(0, 0.55, 0.05), WOOD)
	for x in [-0.36, 0.36]:
		_fb(b, g, Vector3(0.09, 1.12, 0.09), Vector3(x, 0.62, 0.05), WOOD_DARK)
	_fb(b, g, Vector3(0.9, 0.12, 0.14), Vector3(0, 1.15, 0.05), WOOD_DARK)
	b.cyl(0.055, 0.55, g * Vector3(0, 0.58, 0.05), WOOD, -1.0, 8, S.PLAIN)  # the screw and its thread
	for i in 5:
		b.cyl(0.075, 0.025, g * Vector3(0, 0.62 + i * 0.1, 0.05), WOOD.darkened(0.2), -1.0, 8, S.PLAIN)
	_fb(b, g, Vector3(0.7, 0.04, 0.04), Vector3(0, 0.98, 0.05), WOOD)  # the capstan bar
	for i in 4:
		_amphora(b, g * Vector3(0.55 + (i % 2) * 0.15, 0.06, -0.2 + (i / 2) * 0.2), 1.0)
	for i in 3:  # the settling tanks, each a step lower: the oil floats on the water and is skimmed off
		var hh := 0.45 - i * 0.12
		var p := Vector3(-1.05, 0, -1.15 + i * 0.55)
		_fb(b, Transform3D(), Vector3(0.8, hh, 0.5), p + Vector3(0, hh * 0.5, 0), Color("ddd0b4"), S.PLASTER)
		_fb(b, Transform3D(), Vector3(0.66, 0.02, 0.36), p + Vector3(0, hh - 0.01, 0), Color("9a8a2a").lightened(i * 0.08))
	_fb(b, Transform3D(), Vector3(0.025, 0.45, 0.025), Vector3(-0.75, 0.42, -0.62), WOOD)  # a ladle
	var c := Vector3(-0.5, 0, 0.85)  # the crusher: a stone basin, two upright stones on an axle, a pole to the mule
	b.cyl(0.52, 0.32, c, Color("c8bca2"), 0.5, 14, S.PLAIN)
	b.cyl(0.42, 0.02, c + Vector3(0, 0.32, 0), Color("4a4a2a"), -1.0, 14, S.PLAIN)
	b.cyl(0.07, 0.3, c + Vector3(0, 0.32, 0), Color("b9ae98"), -1.0, 8, S.PLAIN)
	for sx in [-1, 1]:
		b.add(_wheel_stone(), Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3(1.6, 1.0, 1.6)), c + Vector3(sx * 0.22, 0.5, 0)), Color("bdb59c"), S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.6, 0.05, 0.05), c + Vector3(0, 0.55, 0), WOOD_DARK)
	_limb(b, c + Vector3(0.3, 0.55, 0), Vector3(0.45, 0.5, 0.95), 0.03, 0.03, WOOD)
	_mule(b, Vector3(0.65, 0, 0.95), PI / 2)
	for i in 3:
		_olive_barrel(b, Vector3(1.0 + (i % 2) * 0.3, 0, 0.15 + i * 0.25), 0.9)
	_basket(b, Vector3(-1.3, 0, 1.3))
	_olive_tree(b, Vector3(1.25, 0, 1.25), 0.7)
	_tufts(b, [Vector3(-0.1, 0, 1.45), Vector3(-1.45, 0, 0.3)])
	b.spot = g * Vector3(-0.2, 0.06, 0.45)  # at the press


## The sail loft: a long rendered loft down the left side for the cloth; on the right a long table where a sail is
## laid out and sewn, a mast frame at the back with a finished sail hanging from its yard, rope coils and bolts of
## sailcloth at the front.
static func _sailloft(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-1.05, 0, -0.15))
	_cottage(b, f, 2.5, 0.85, 0.85, 0.42, 31, LIME, Color("6d7f8c"), false, 0.3, [-0.7, 0.85])
	var t := Vector3(0.25, 0, -0.1)  # the long table, the sail spread on it with its seams, twine
	for z in [-0.75, 0.0, 0.75]:
		for x in [-0.25, 0.25]:
			_fb(b, Transform3D(), Vector3(0.05, 0.34, 0.05), t + Vector3(x, 0.17, z), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.62, 0.04, 1.75), t + Vector3(0, 0.36, 0), WOOD)
	_fb(b, Transform3D(), Vector3(0.72, 0.012, 1.5), t + Vector3(0, 0.385, 0), Color("ebe3cc"))
	for i in 5:
		_fb(b, Transform3D(), Vector3(0.72, 0.014, 0.015), t + Vector3(0, 0.39, -0.6 + i * 0.3), Color("cfc4a8"))
	for sx in [-1, 1]:  # the cloth falling over the sides
		_fb(b, Transform3D(), Vector3(0.012, 0.16, 1.5), t + Vector3(sx * 0.36, 0.31, 0), Color("e2d9c0"))
	b.ball(0.05, t + Vector3(0.1, 0.42, 0.35), Color("b8a070"), 0.6, 5, S.PLAIN)
	var m := Vector3(1.2, 0, -1.25)  # the mast frame: a pole, a yard, the finished sail, a stay rope
	b.cyl(0.05, 2.0, m, WOOD, 0.04, 6, S.PLAIN)
	_fb(b, Transform3D(), Vector3(1.2, 0.05, 0.05), m + Vector3(-0.35, 1.85, 0.08), WOOD_DARK)
	for i in 3:
		_fb(b, Transform3D(Basis(Vector3.RIGHT, 0.06 - i * 0.06), Vector3()), Vector3(1.1, 0.36, 0.015), m + Vector3(-0.35, 1.64 - i * 0.36, 0.1 + i * 0.02), Color("ebe3cc").darkened(i * 0.03))
	_fb(b, Transform3D(), Vector3(1.1, 0.02, 0.02), m + Vector3(-0.35, 0.74, 0.16), Color("b8a070"))
	_limb(b, m + Vector3(0, 1.9, 0), Vector3(1.45, 0.0, -0.35), 0.008, 0.008, Color("b8a070"))
	_rock(b, Transform3D(), Vector3(1.42, 0.05, -0.35), Vector3(0.14, 0.1, 0.12), Color("b9ae98"), 33)
	for i in 3:
		_coil(b, Vector3(0.95 + (i % 2) * 0.28, 0.07 * (i / 2), 0.95 + (i % 2) * 0.1), 0.13)
	for i in 4:
		b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.2 + (i % 2) * 0.12, 0.06 + (i / 2) * 0.1, 1.2)), Color("e0d8c0").darkened((i % 2) * 0.05), S.PLAIN)
	_crate(b, Vector3(1.2, 0, 0.35), 0.3)
	_pot(b, f * Vector3(1.0, 0, 0.55), FLOWERS[1])
	_tufts(b, [Vector3(-0.55, 0, 1.45), Vector3(1.45, 0, 1.45), Vector3(0.5, 0, -1.4)])
	b.spot = t + Vector3(0.45, 0, 0.2)  # sewing at the table


## The tailor: a two-floor town house at the back with a timber balcony where cloth airs, a striped awning over the
## cutting table, a dressed figure and a rail of chitons in front, a line of washing by a fig tree and a bench.
static func _tailor(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(0.45, 0, -1.0))
	_town_house(b, f, 1.95, 0.95, 41, Color("eadcc0"), Color("5f7fa8"), -0.5)
	_fb(b, f, Vector3(1.4, 0.05, 0.32), Vector3(0.2, 0.72, 0.64), WOOD)  # the balcony, its posts, a rail with cloth
	for x in [-0.45, 0.85]:
		_fb(b, f, Vector3(0.06, 0.72, 0.06), Vector3(x, 0.36, 0.78), WOOD_DARK)
	_fb(b, f, Vector3(1.4, 0.04, 0.04), Vector3(0.2, 0.98, 0.79), WOOD_DARK)
	for i in 4:
		_fb(b, f, Vector3(0.22, 0.26, 0.015), Vector3(-0.25 + i * 0.3, 0.87, 0.81), [Color("b5532f"), Color("ebe3cc"), Color("6a8fc0"), Color("d9bd62")][i])
	var a := Vector3(0.45, 0, 0.35)  # the awning: four posts, a striped canvas sloping to the front
	for x in [-0.75, 0.75]:
		for z in [-0.35, 0.4]:
			var hh := 0.85 if z < 0 else 0.72
			_fb(b, Transform3D(), Vector3(0.05, hh, 0.05), a + Vector3(x, hh * 0.5, z), WOOD)
	for i in 6:
		_fb(b, Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3()), Vector3(0.27, 0.02, 0.85), a + Vector3(-0.67 + i * 0.27, 0.8, 0.02), Color("c0503a") if i % 2 else Color("efe6d4"))
	_fb(b, Transform3D(), Vector3(0.8, 0.04, 0.4), a + Vector3(0.1, 0.36, -0.05), WOOD)  # the cutting table
	for x in [-0.33, 0.33]:
		_fb(b, Transform3D(), Vector3(0.05, 0.36, 0.34), a + Vector3(0.1 + x, 0.18, -0.05), WOOD_DARK)
	_fb(b, Transform3D(Basis(Vector3.UP, 0.2), Vector3()), Vector3(0.5, 0.012, 0.3), a + Vector3(0.05, 0.385, -0.05), Color("6a8fc0"))
	_fb(b, Transform3D(Basis(Vector3.UP, -0.5), Vector3()), Vector3(0.12, 0.01, 0.02), a + Vector3(0.35, 0.4, 0.0), Color("6a6a68"))
	for i in 5:
		_fb(b, Transform3D(), Vector3(0.2, 0.05, 0.18), a + Vector3(0.65, 0.06 + i * 0.055, -0.2), [Color("ebe3cc"), Color("b5532f"), Color("6a8fc0"), Color("d9bd62"), Color("7e3561")][i])
	var d := Vector3(-0.45, 0, 0.5)  # a dressed figure: a wooden stand in a draped chiton
	_fb(b, Transform3D(), Vector3(0.04, 0.3, 0.04), d + Vector3(0, 0.15, 0), WOOD_DARK)
	b.cyl(0.11, 0.45, d + Vector3(0, 0.22, 0), Color("d9bd62"), 0.07, 8, S.PLAIN)
	b.ball(0.06, d + Vector3(0, 0.72, 0), WOOD, 1.0, 5, S.PLAIN)
	_fb(b, Transform3D(Basis(Vector3.BACK, 0.4), Vector3()), Vector3(0.05, 0.3, 0.09), d + Vector3(0.08, 0.52, 0.0), Color("b5532f"))
	for x in [-0.25, 0.65]:  # a rail of finished garments
		_fb(b, Transform3D(), Vector3(0.04, 0.7, 0.04), Vector3(x, 0.35, 1.2), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.95, 0.03, 0.03), Vector3(0.2, 0.68, 1.2), WOOD)
	for i in 4:
		_fb(b, Transform3D(), Vector3(0.18, 0.45, 0.02), Vector3(-0.12 + i * 0.22, 0.43, 1.2), [Color("ebe3cc"), Color("6a8fc0"), Color("efe6d4"), Color("b5532f")][i])
	_tree(b, Vector3(-1.15, 0, -0.85), 0.75, LEAF_DARK, C.LEAF, 7)  # the fig tree, a bench, the washing
	_fb(b, Transform3D(), Vector3(0.6, 0.05, 0.2), Vector3(-1.1, 0.22, -0.3), WOOD)
	for x in [-0.25, 0.25]:
		_fb(b, Transform3D(), Vector3(0.05, 0.22, 0.16), Vector3(-1.1 + x, 0.11, -0.3), WOOD_DARK)
	_laundry(b, Vector3(-1.4, 0, 0.3), Vector3(-1.0, 0, 1.4))
	_basket(b, Vector3(-0.85, 0, 1.0))
	_tufts(b, [Vector3(-1.45, 0, -1.45), Vector3(1.45, 0, 1.4), Vector3(-0.55, 0, 1.45)])
	b.spot = a + Vector3(0.1, 0, -0.35)  # cutting at the table


## The dyeworks: a stone bench along the back with three copper vats over fires (purple, blue, yellow) and a tall
## chimney at its end, steam rising; a frame of poles across the middle where the dyed lengths hang in every
## colour; a rinsing trough, puddles and baskets of dyestuff at the front; a small dye-stained store on the right.
static func _dyeworks(b: Builder) -> void:
	var bench := Vector3(-0.35, 0, -1.1)
	_block(b, Transform3D(Basis(), bench), 2.1, 0.62, 0.48, 51, Color("d8c8a8"))
	var dyes := [Color("7e3561"), Color("3a4a8a"), Color("d9a030")]
	for i in 3:
		var p := bench + Vector3(-0.65 + i * 0.65, 0.48, 0)
		b.cyl(0.25, 0.08, p, Color("b06a3a"), 0.24, 12, S.PLAIN)
		b.cyl(0.21, 0.01, p + Vector3(0, 0.07, 0), dyes[i], -1.0, 12, S.PLAIN)
		_fb(b, Transform3D(), Vector3(0.22, 0.16, 0.04), p + Vector3(0, -0.32, 0.31), Color("2a1a14"))  # the stoke hole
		_fb(b, Transform3D(), Vector3(0.14, 0.07, 0.02), p + Vector3(0, -0.37, 0.33), Color("e8742a"))
		for k in 2:
			b.ball(0.07 + k * 0.03, p + Vector3(0.03 * k, 0.2 + k * 0.17, -0.02 * k), Color(0.86, 0.85, 0.82).lightened(k * 0.04), 0.8, 6, S.PLAIN)
	var ch := bench + Vector3(-1.2, 0, -0.05)
	_block(b, Transform3D(Basis(), ch), 0.32, 0.32, 1.65, 53, Color("cdb894"))
	_fb(b, Transform3D(), Vector3(0.4, 0.06, 0.4), ch + Vector3(0, 1.66, 0), Color("b9ae98"))
	b.ball(0.11, ch + Vector3(0.05, 1.85, 0), Color(0.78, 0.77, 0.74), 0.8, 6, S.PLAIN)
	var s := Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(1.1, 0, -0.9))  # the dye store, its walls stained
	_cottage(b, s, 1.15, 0.72, 0.78, 0.36, 55, MUD, Color("3a4a8a"), true, 0.25, [])
	for i in 4:
		_fb(b, Transform3D(), Vector3(0.012, 0.25 + _r(i, 210) * 0.2, 0.12), Vector3(0.73, 0.15, -1.3 + i * 0.25), dyes[i % 3].darkened(0.2))
	for x in [-1.35, -0.05, 1.3]:  # the drying frame, long cloths hanging from it
		_fb(b, Transform3D(), Vector3(0.06, 1.45, 0.06), Vector3(x, 0.72, 0.15), WOOD)
	_fb(b, Transform3D(), Vector3(2.8, 0.05, 0.05), Vector3(0.0, 1.42, 0.15), WOOD_DARK)
	var cloth := [Color("7e3561"), Color("d9a030"), Color("3a4a8a"), Color("b5532f"), Color("6a8fc0"), Color("8e3b6e"), Color("c0503a"), Color("d9bd62")]
	for i in 8:
		var len := 0.75 + _r(i, 211) * 0.35
		_fb(b, Transform3D(Basis(Vector3.UP, (_r(i, 212) - 0.5) * 0.3)), Vector3(0.26, len, 0.015), Vector3(-1.2 + i * 0.34, 1.4 - len * 0.5, 0.17), cloth[i])
	_fb(b, Transform3D(), Vector3(1.3, 0.25, 0.38), Vector3(-0.55, 0.125, 1.05), Color("c8bca2"), S.PLASTER)  # the rinsing trough
	_fb(b, Transform3D(), Vector3(1.16, 0.02, 0.26), Vector3(-0.55, 0.24, 1.05), Color("5a7a9a"))
	_fb(b, Transform3D(), Vector3(0.3, 0.012, 0.22), Vector3(-0.75, 0.255, 1.05), Color("7e3561"))
	for i in 3:
		b.cyl(0.1 + _r(i, 213) * 0.08, 0.005, Vector3(-0.1 + i * 0.45, 0, 0.6 + _r(i, 214) * 0.2), dyes[i].darkened(0.25), -1.0, 8, S.PLAIN)
	_heap_basket(b, Vector3(0.75, 0, 1.0), Color("a8322a"))  # madder roots
	_heap_basket(b, Vector3(1.05, 0, 1.25), Color("4a6a3a"))  # woad leaves
	_heap_basket(b, Vector3(0.5, 0, 1.3), Color("d8c8b8"))  # murex shells
	b.slab(Vector3(0.025, 0.9, 0.025), Transform3D(Basis(Vector3.BACK, 0.5), bench + Vector3(0.35, 0.75, 0.25)), WOOD, S.PLAIN)
	_tufts(b, [Vector3(1.45, 0, 0.55), Vector3(-1.45, 0, 0.6), Vector3(0.2, 0, 1.45)])
	b.spot = bench + Vector3(0.1, 0, 0.6)  # at the vats


## The parchment maker: skins soak in two lime pits, are scraped over a sloping beam, then laced into frames to
## dry; the frames stand in rows across the front in the sun; the scrolls are rolled at a bench by the house.
static func _parchment(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.7, 0, -1.0))
	_cottage(b, f, 1.6, 0.95, 0.85, 0.44, 61, MUD, Color("8a6a3a"), false, 0.35, [-0.35])
	_fb(b, f, Vector3(0.5, 0.04, 0.22), Vector3(-0.35, 0.3, 0.68), WOOD)  # the bench of scrolls
	for x in [-0.55, -0.15]:
		_fb(b, f, Vector3(0.04, 0.3, 0.18), Vector3(x, 0.15, 0.68), WOOD_DARK)
	for i in 5:
		b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3(0.5, 0.75, 0.5)), f * Vector3(-0.35, 0.35 + (i / 3) * 0.05, 0.6 + (i % 3) * 0.07)), Color("eadcb4"), S.PLAIN)
	for i in 2:  # two lime pits with skins soaking
		var p := Vector3(0.55 + i * 0.6, 0, -1.15)
		_fb(b, Transform3D(), Vector3(0.52, 0.16, 0.52), p + Vector3(0, 0.08, 0), Color("c8bca2"), S.PLASTER)
		_fb(b, Transform3D(), Vector3(0.4, 0.02, 0.4), p + Vector3(0, 0.155, 0), Color("e8e6dc"))
		_fb(b, Transform3D(Basis(Vector3.UP, 0.4 + i), Vector3()), Vector3(0.26, 0.012, 0.2), p + Vector3(0.03, 0.17, 0.02), Color("c8a878"))
	var beam := Vector3(0.75, 0, -0.35)  # the scraping beam with a skin over it
	_limb(b, beam + Vector3(-0.4, 0.05, 0.0), beam + Vector3(0.3, 0.55, 0.0), 0.06, 0.05, WOOD)
	for x in [0.05, 0.2]:
		for z in [-0.08, 0.08]:
			_fb(b, Transform3D(), Vector3(0.04, 0.42, 0.04), beam + Vector3(x, 0.21, z), WOOD_DARK)
	_fb(b, Transform3D(Basis(Vector3.BACK, 0.62), Vector3()), Vector3(0.5, 0.015, 0.3), beam + Vector3(0.0, 0.36, 0.0), Color("d8b888"))
	for row in 2:  # the drying frames in two rows across the front
		for i in 4:
			if row == 1 and i == 3:
				continue
			var p := Vector3(-1.2 + i * 0.6 + row * 0.25, 0, 0.35 + row * 0.6)
			var lean := Basis(Vector3.RIGHT, -0.18)
			for x in [-0.22, 0.22]:
				_fb(b, Transform3D(lean, Vector3()), Vector3(0.04, 0.68, 0.04), p + Vector3(x, 0.34, 0), WOOD)
			_fb(b, Transform3D(lean, Vector3()), Vector3(0.5, 0.035, 0.035), p + Vector3(0, 0.64, -0.05), WOOD)
			_fb(b, Transform3D(lean, Vector3()), Vector3(0.5, 0.035, 0.035), p + Vector3(0, 0.12, 0.0), WOOD)
			_fb(b, Transform3D(lean, Vector3()), Vector3(0.36, 0.42, 0.012), p + Vector3(0, 0.38, -0.01), Color("efe2c0").darkened(_r(i + row * 4, 215) * 0.08))
			for k in 4:  # the lacing
				_fb(b, Transform3D(lean, Vector3()), Vector3(0.05, 0.006, 0.008), p + Vector3(-0.2, 0.2 + k * 0.12, -0.02), Color("8a7a5a"))
	_tub(b, Vector3(1.3, 0, 1.3), 0.13, Color("d8d0b8"))
	_tufts(b, [Vector3(1.45, 0, 0.3), Vector3(-1.45, 0, 1.45), Vector3(-0.2, 0, -0.3)])
	b.spot = beam + Vector3(0.45, 0, 0.1)  # scraping


## The stonemason's yard: rough blocks wait on the right where a shear-legs crane lifts them; they are squared on
## stone bankers under a thatched open shelter at the back; finished blocks and column drums are stacked at the
## front; a small hut holds the tools.
static func _masonyard(b: Builder, stone: Color) -> void:
	var sh := Transform3D(Basis(), Vector3(-0.55, 0, -0.9))
	for x in [-0.85, 0.0, 0.85]:
		for z in [-0.45, 0.45]:
			_fb(b, sh, Vector3(0.08, 0.95, 0.08), Vector3(x, 0.475, z), WOOD)
	_fb(b, sh, Vector3(1.85, 0.08, 0.08), Vector3(0, 0.95, 0.45), WOOD_DARK)
	_fb(b, sh, Vector3(1.85, 0.08, 0.08), Vector3(0, 0.95, -0.45), WOOD_DARK)
	_old_roof(b, sh, 1.75, 0.9, 0.95, 0.4, true)
	for i in 2:  # the bankers: stone benches, a block on each being squared
		var p := Vector3(-0.5 + i * 0.85, 0, 0.85 - i * 0.1)
		_fb(b, sh, Vector3(0.5, 0.34, 0.38), p + Vector3(0, 0.17, 0), Color("b9ae98"))
		_fb(b, sh, Vector3(0.38, 0.24, 0.28), p + Vector3(0, 0.46, 0), stone)
		_fb(b, sh, Vector3(0.2, 0.25, 0.29), p + Vector3(0.1, 0.46, 0), stone.darkened(0.12))  # the rough half
	for i in 12:
		b.ball(0.03, sh * Vector3((_r(i, 221) - 0.5) * 1.6, 0.01, (_r(i, 222) - 0.5) * 0.9), stone, 0.5, 4, S.PLAIN)
	_cottage(b, Transform3D(Basis(), Vector3(1.05, 0, -1.1)), 0.85, 0.7, 0.68, 0.32, 71, Color("d6c6a4"), Color("5a4a3a"), false, -0.15, [])
	var top := Vector3(1.0, 1.5, 0.55)  # the crane: two legs, a stay, a pulley, a block on the rope, a windlass
	_limb(b, Vector3(0.6, 0, 1.1), top, 0.05, 0.04, WOOD)
	_limb(b, Vector3(1.4, 0, 1.1), top, 0.05, 0.04, WOOD)
	_limb(b, top, Vector3(1.0, 0.0, -0.4), 0.01, 0.01, Color("b8a070"))
	b.cyl(0.06, 0.04, top + Vector3(0, -0.08, 0), WOOD_DARK, -1.0, 8, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.012, 0.85, 0.012), top + Vector3(0, -0.5, 0), Color("b8a070"))
	_fb(b, Transform3D(), Vector3(0.35, 0.25, 0.3), top + Vector3(0, -1.05, 0), stone.darkened(0.08))
	_fb(b, Transform3D(), Vector3(0.6, 0.06, 0.06), Vector3(1.0, 0.25, 1.1), WOOD_DARK)
	for i in 5:  # squared blocks stacked under the shelter, column drums, rough blocks waiting
		_fb(b, sh, Vector3(0.36, 0.2, 0.26), Vector3(-0.45 + (i % 3) * 0.38, 0.1 + (i / 3) * 0.2, -0.15), stone.darkened((i % 2) * 0.05))
	for i in 3:
		b.cyl(0.17, 0.18, Vector3(-1.25 + i * 0.36, 0, 1.35), stone.lightened(0.04), -1.0, 12, S.PLAIN)
	for i in 3:
		_rock(b, Transform3D(), Vector3(0.0 + i * 0.25, 0.14, 0.55 + (i % 2) * 0.25), Vector3(0.32, 0.27, 0.28), stone.darkened(0.1 + i * 0.04), 225 + i)
	_tool(b, Vector3(-0.2, 0, 1.0), -0.3, Color("6a6a68"), Vector3(0.1, 0.04, 0.04))
	_tufts(b, [Vector3(1.45, 0, 0.2), Vector3(-1.45, 0, 0.2), Vector3(0.25, 0, 1.45)])
	b.spot = sh * Vector3(-0.5, 0, 1.2)  # at the banker


## The sculptor's studio: a portico of marble columns before a lime-rendered studio at the back, a finished statue
## and a bust in its shade; on the front left a big figure being cut out of its block inside a timber scaffold; a
## finished statue on its plinth and a herm on the right, blocks and chips, a cypress.
static func _studio(b: Builder) -> void:
	_block(b, Transform3D(Basis(), Vector3(-0.25, 0, -1.25)), 2.3, 0.5, 1.0, 81, Color("d9b48a"))  # ochre render, so the marble shows
	var run := 2.5
	for i in 5:
		var x := -1.4 + i * 0.55
		b.cyl(0.07, 0.92, Vector3(x, 0.08, -0.7), MARBLE, 0.06, 8, S.PLAIN)
		_fb(b, Transform3D(), Vector3(0.17, 0.05, 0.17), Vector3(x, 1.02, -0.7), MARBLE)
	_fb(b, Transform3D(), Vector3(run, 0.08, 0.98), Vector3(-0.3, 0.04, -0.98), Color("bfb29a"))  # the floor
	_fb(b, Transform3D(), Vector3(run + 0.05, 0.12, 0.14), Vector3(-0.3, 1.1, -0.7), Color("ece6d8"))  # the beam
	_fb(b, Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3()), Vector3(run + 0.25, 0.06, 0.85), Vector3(-0.3, 1.28, -1.02), Color("b0583a"), S.TILES)
	for i in 10:
		_fb(b, Transform3D(), Vector3(0.07, 0.09, 0.025), Vector3(-1.5 + i * 0.27, 1.2, -0.58), Color("a84e32"))
	_statue(b, Vector3(-1.0, 0.08, -1.1), 1.1)
	b.cyl(0.07, 0.4, Vector3(0.1, 0.08, -1.1), MARBLE.darkened(0.05), -1.0, 8, S.PLAIN)
	b.ball(0.1, Vector3(0.1, 0.58, -1.1), MARBLE, 1.1, 6, S.PLAIN)  # a bust on a pillar
	var w := Vector3(-0.6, 0, 0.55)  # the figure in the block, in its scaffold
	_fb(b, Transform3D(), Vector3(0.5, 0.55, 0.45), w + Vector3(0, 0.275, 0), MARBLE.darkened(0.04))
	_fb(b, Transform3D(), Vector3(0.2, 0.32, 0.14), w + Vector3(0, 0.71, 0.04), MARBLE)
	_fb(b, Transform3D(), Vector3(0.3, 0.12, 0.2), w + Vector3(0.05, 0.6, -0.05), MARBLE.darkened(0.08))
	b.ball(0.07, w + Vector3(0, 0.95, 0.04), MARBLE, 1.1, 6, S.PLAIN)
	for x in [-0.38, 0.38]:
		for z in [-0.35, 0.35]:
			_fb(b, Transform3D(), Vector3(0.04, 1.05, 0.04), w + Vector3(x, 0.525, z), WOOD)
	_fb(b, Transform3D(), Vector3(0.85, 0.04, 0.2), w + Vector3(0, 0.62, -0.32), Color("9a7650"))
	_fb(b, Transform3D(), Vector3(0.8, 0.03, 0.03), w + Vector3(0, 1.02, 0.35), WOOD)
	for i in 14:
		b.ball(0.03, w + Vector3((_r(i, 231) - 0.5) * 1.0, 0.01, 0.35 + _r(i, 232) * 0.4), MARBLE, 0.5, 4, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.34, 0.3, 0.34), Vector3(0.75, 0.15, 0.2), Color("a89f8c"))  # a finished statue, a herm, blocks
	_statue(b, Vector3(0.75, 0.3, 0.2), 1.25, MARBLE, -0.3)
	_fb(b, Transform3D(), Vector3(0.14, 0.6, 0.14), Vector3(1.25, 0.3, 0.95), MARBLE.darkened(0.04))
	b.ball(0.09, Vector3(1.25, 0.68, 0.95), MARBLE, 1.1, 6, S.PLAIN)
	for i in 2:
		_fb(b, Transform3D(Basis(Vector3.UP, i * 0.4), Vector3()), Vector3(0.42, 0.3, 0.32), Vector3(0.35 + i * 0.4, 0.15, 1.2), MARBLE.darkened(0.06 + i * 0.03))
	_cypress(b, Vector3(1.35, 0, -0.45), 1.5)
	_tufts(b, [Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 0.45), Vector3(-0.05, 0, 1.45)])
	b.spot = w + Vector3(0.45, 0, 0.45)  # carving


## The toolsmith: a stone smithy at the back left with a tall chimney, an open forge under a lean-to beside it,
## the hearth glowing, leather bellows; the anvil on a stump with a quench trough, a big grindstone on its frame,
## a rack of new tools, iron bars and charcoal at the front.
static func _smithy(b: Builder) -> void:
	var f := Transform3D(Basis(), Vector3(-0.75, 0, -1.0))
	_cottage(b, f, 1.45, 0.95, 0.85, 0.44, 91, Color("d6c6a4"), Color("5a4a3a"), false, -0.3, [0.3])
	var ch := f * Vector3(0.6, 0, -0.25)
	_block(b, Transform3D(Basis(), ch), 0.34, 0.34, 1.85, 93, Color("c8b48c"))
	_fb(b, Transform3D(), Vector3(0.42, 0.06, 0.42), ch + Vector3(0, 1.86, 0), Color("a89f8c"))
	b.ball(0.12, ch + Vector3(0.05, 2.02, 0), Color(0.62, 0.6, 0.58), 0.8, 6, S.PLAIN)
	var g := Transform3D(Basis(), Vector3(0.75, 0, -1.0))
	_lean_to(b, g, 1.35, 0.95, 0.85, 95, Color("d6c6a4"))
	var hearth := g * Vector3(-0.15, 0, -0.1)
	_fb(b, Transform3D(), Vector3(0.6, 0.45, 0.5), hearth + Vector3(0, 0.225, 0), Color("a89f8c"))
	_fb(b, Transform3D(), Vector3(0.4, 0.05, 0.3), hearth + Vector3(0, 0.47, 0), Color("e8742a"))
	_fb(b, Transform3D(), Vector3(0.2, 0.03, 0.15), hearth + Vector3(0, 0.5, 0), Color("f4c44a"))
	_fb(b, Transform3D(), Vector3(0.36, 0.5, 0.3), hearth + Vector3(0, 0.75, -0.12), Color("8a8478"))  # the hood
	b.ball(0.16, hearth + Vector3(0.48, 0.35, 0), Color("7a5236"), 0.6, 7, S.PLAIN)  # the bellows
	_fb(b, Transform3D(), Vector3(0.25, 0.04, 0.04), hearth + Vector3(0.3, 0.38, 0), WOOD_DARK)
	var an := Vector3(0.35, 0, -0.05)  # the anvil, the quench trough, the grindstone
	b.cyl(0.13, 0.26, an, WOOD_DARK, 0.12, 8, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.3, 0.1, 0.12), an + Vector3(0, 0.31, 0), Color("4a4a48"))
	_fb(b, Transform3D(), Vector3(0.1, 0.05, 0.08), an + Vector3(0.18, 0.33, 0), Color("4a4a48"))
	_fb(b, Transform3D(), Vector3(0.55, 0.22, 0.25), Vector3(0.95, 0.11, 0.2), Color("b9ae98"))
	_fb(b, Transform3D(), Vector3(0.45, 0.02, 0.15), Vector3(0.95, 0.21, 0.2), Color("3a4a5a"))
	var gs := Vector3(1.0, 0, 0.95)
	for z in [-0.12, 0.12]:
		_fb(b, Transform3D(), Vector3(0.05, 0.42, 0.05), gs + Vector3(0, 0.21, z), WOOD)
	b.add(_wheel_stone(), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(2.2, 1.0, 2.2)), gs + Vector3(0, 0.38, 0)), Color("b9ae98"), S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.04, 0.04, 0.4), gs + Vector3(0, 0.38, 0), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(0.04, 0.15, 0.04), gs + Vector3(0, 0.32, 0.22), WOOD_DARK)
	_fb(b, Transform3D(), Vector3(1.2, 0.04, 0.04), Vector3(-0.85, 0.55, 0.3), WOOD)  # a rack of new tools
	for x in [-1.42, -0.28]:
		_fb(b, Transform3D(), Vector3(0.05, 0.6, 0.05), Vector3(x, 0.3, 0.3), WOOD_DARK)
	var heads := [Vector3(0.12, 0.03, 0.09), Vector3(0.04, 0.12, 0.06), Vector3(0.14, 0.03, 0.05)]
	for i in 6:
		b.slab(Vector3(0.025, 0.62, 0.025), Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(-1.35 + i * 0.19, 0.3, 0.38)), WOOD, S.PLAIN)
		_fb(b, Transform3D(), heads[i % 3], Vector3(-1.35 + i * 0.19, 0.04, 0.5), Color("6a6a68"))
	for i in 5:  # iron bars, charcoal
		_fb(b, Transform3D(), Vector3(0.6, 0.04, 0.04), Vector3(-0.2, 0.02 + (i / 3) * 0.04, 1.2 + (i % 3) * 0.05), Color("5a5552"))
	for i in 3:
		_sack(b, Vector3(-1.25 + i * 0.25, 0, 1.15 + (i % 2) * 0.15), Color("3a3430"))
	b.ball(0.2, Vector3(-0.75, 0, 1.3), Color("2a2622"), 0.5, 7, S.PLAIN)
	_tufts(b, [Vector3(1.45, 0, 1.45), Vector3(-1.45, 0, 0.75), Vector3(0.2, 0, 1.45)])
	b.spot = an + Vector3(-0.1, 0, 0.3)  # at the anvil
