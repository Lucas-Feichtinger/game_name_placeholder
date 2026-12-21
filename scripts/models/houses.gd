extends "res://scripts/models/kit.gd"
## Houses: the tier 1 yards round the sculpted huts, the tier 2 villas and their gardens, tier 3 houses.


## Tier 1 houses, four layouts (picked at random by position). The houses themselves are sculpted models (house1_0 to
## house1_3); what stands round them on the plot of 3.2 x 3.2 is built here, the front at +z:
## 0. the stone hut with the reed roof at the back left, its door to the east: there a paved yard with a small well, a
##    low wall and a fig tree round it, an open stable with the donkey below; a kitchen garden at the front.
## 1. the mud house under the flat thatch at the back, a wide paved place before it, a bench on the left, a little tree
##    on the right, bushes and an herb bed round the edges.
## 2. the big stone house with the higher third at the back, the rest a front yard inside a low stone wall, with a
##    wooden arch for its gate and a path up to the door.
## 3. the round-ended hut at the back left, its porch to the east, a henhouse in a fenced run before that, a hay rick
##    and a woodpile at the back, laundry drying at the front.
const REED := Color("a68a54")  # the straw and reed about them, the shade of their thatch
const HUT_AT: Array[Vector3] = [Vector3(-0.7, 0, -0.7), Vector3(-0.02, 0, -0.84), Vector3(-0.02, 0, -0.74), Vector3(-0.6, 0, -0.76)]
const WATER_DEEP := Color("3f7fa8")


## Tier 2, farmers & craftsmen with money: a villa built around what such a household wants. Over the four hexes:
## at the back the family house, two storeys with a roof terrace and outside stair; in the middle a courtyard garden
## behind a portico of columns, clipped box, flower beds and water at its heart (a tiered fountain, a long pool with a
## statue, or a lily pond); on one side a spring house (krene) whose lion head pours into a basin and a stone runnel
## to the garden; on the other a little citrus orchard with a bench in its shade; in front a pillared gate between
## cypresses and a vine pergola over the table where they eat outside.
static func _villa(b: Builder, v: int) -> void:
	var fx := -1.0 if v == 1 else 1.0
	var wall: Color = [WALL, CREAM, HONEY][v]
	var shut: Color = SHUTTERS[v]
	var paving := Color("ddd2bb")

	# the family house at the back, one of three: two storeys with a side terrace, a single storey whose whole flat
	# roof is a terrace to sit out on, or a long low villa with a side wing and no upper floor
	match v:
		0:
			_walls(b, Vector3(1.6, 0.78, 0.95), Vector3(0, 0, -1.55), wall)
			b.box(Vector3(1.7, 0.06, 1.05), Vector3(0, 0.78, -1.55), ROOF, 0.0, S.TILES)
			var ux := -0.38 * fx
			_walls(b, Vector3(0.85, 0.62, 0.8), Vector3(ux, 0.84, -1.6), wall)
			_gable(b, Vector3(0.85, 0.34, 0.8), Vector3(ux, 1.46, -1.6), ROOF, 0.13)
			_window(b, Vector3(ux, 1.08, -1.2), 0.0, 0.2, 0.24, shut, true)
			for x in [0.32, 0.6]:  # the side terrace: parapet posts, a rail and a pot
				b.box(Vector3(0.05, 0.22, 0.05), Vector3(x * fx, 0.84, -1.12), wall, 0.0, S.PLAIN)
			b.box(Vector3(0.62, 0.04, 0.05), Vector3(0.48 * fx, 1.04, -1.12), wall.darkened(0.06), 0.0, S.PLAIN)
			_pot(b, Vector3(0.6 * fx, 0.84, -1.5), FLOWERS[(v + 1) % 4])
			_villa_stair(b, fx, wall)
		1:  # the roof terrace: a parapet all round, a vine-shaded corner, stools, pots, washing on a line
			_walls(b, Vector3(1.7, 0.8, 1.0), Vector3(0, 0, -1.55), wall)
			b.box(Vector3(1.74, 0.05, 1.04), Vector3(0, 0.8, -1.55), Color("d8cdb6"), 0.0, S.PLAIN)  # the beaten roof floor
			for side in [[Vector3(1.74, 0.16, 0.05), Vector3(0, 0.85, -1.05)], [Vector3(1.74, 0.16, 0.05), Vector3(0, 0.85, -2.05)],
					[Vector3(0.05, 0.16, 1.04), Vector3(0.85, 0.85, -1.55)], [Vector3(0.05, 0.16, 1.04), Vector3(-0.85, 0.85, -1.55)]]:
				b.box(side[0], side[1], wall, 0.0, S.PLASTER)
			b.box(Vector3(1.8, 0.03, 0.09), Vector3(0, 1.01, -1.05), wall.darkened(0.06), 0.0, S.PLAIN)  # the parapet's coping
			_pergola(b, Vector3(-0.45 * fx, 0.85, -1.65), Vector2(0.65, 0.6), true)
			for p in [Vector3(-0.3 * fx, 0.85, -1.4), Vector3(-0.6 * fx, 0.85, -1.4)]:
				b.cyl(0.06, 0.14, p, WOOD, -1.0, 7, S.PLAIN)  # stools under the vine
			b.box(Vector3(0.22, 0.2, 0.2), Vector3(-0.45 * fx, 0.85, -1.65), WOOD, 0.0, S.PLAIN)
			_pot(b, Vector3(0.7 * fx, 0.85, -1.2), FLOWERS[(v + 1) % 4])
			_pot(b, Vector3(0.7 * fx, 0.85, -1.9), FLOWERS[(v + 2) % 4])
			_laundry(b, Vector3(0.1 * fx, 0.85, -1.9), Vector3(0.6 * fx, 0.85, -1.9))
			_villa_stair(b, fx, wall)
		2:  # the long villa: a deep gabled main wing across the back and a lower wing at one side, no upper floor
			_walls(b, Vector3(1.75, 0.84, 1.05), Vector3(0.05 * fx, 0, -1.55), wall)
			_gable(b, Vector3(1.75, 0.4, 1.05), Vector3(0.05 * fx, 0.84, -1.55), ROOF, 0.14)
			var wx := -1.08 * fx
			_walls(b, Vector3(0.55, 0.66, 0.75), Vector3(wx, 0, -0.95), wall.darkened(0.03))
			_gable(b, Vector3(0.55, 0.28, 0.75), Vector3(wx, 0.66, -0.95), ROOF, 0.1)
			_window(b, Vector3(wx, 0.3, -0.575), 0.0, 0.18, 0.22, shut, true)
			b.box(Vector3(0.12, 0.5, 0.12), Vector3(0.62 * fx, 0.84, -1.7), HONEY, 0.0, S.STONE)  # a tall chimney
			_climber(b, Vector3(0.75 * fx, 0, -1.02), 0.8)
	_door(b, Vector3(-0.1 * fx, 0, -1.075 if v != 1 else -1.05), 0.0, shut)
	_window(b, Vector3(-0.55 * fx, 0.34, -1.075 if v != 1 else -1.05), 0.0, 0.2, 0.24, shut, false)
	_window(b, Vector3(0.45 * fx, 0.34, -1.075 if v != 1 else -1.05), 0.0, 0.2, 0.24, shut, true)
	if v != 2:
		_climber(b, Vector3(-0.78 * fx, 0, -1.07), 0.7)

	# the portico: a row of columns carrying a tiled lean-to along the front of the house
	for i in 5:
		var x := -0.72 + i * 0.36
		b.cyl(0.042, 0.6, Vector3(x, 0, -0.78), MARBLE, 0.036, 8, S.PLAIN)
		b.box(Vector3(0.1, 0.04, 0.1), Vector3(x, 0.6, -0.78), MARBLE, 0.0, S.PLAIN)
	b.box(Vector3(1.6, 0.06, 0.08), Vector3(0, 0.64, -0.78), wall, 0.0, S.PLAIN)
	b.slab(Vector3(1.66, 0.04, 0.4), Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 0.73, -0.92)), ROOF, S.TILES)

	# the garden, its own kind for each villa: a formal parterre, a kitchen garden, or a wild grove
	match v:
		0:
			_parterre(b, v, fx, paving)
		1:
			_kepos(b, fx)
		2:
			_grove(b, fx)

	# the front: a paved walk, a pillared gate between cypresses, a table under the vine pergola
	b.box(Vector3(0.34, 0.025, 1.1), Vector3(0, 0, 1.4), paving, 0.0, S.PLAIN)
	for sx in [-1, 1]:
		b.box(Vector3(0.14, 0.56, 0.14), Vector3(sx * 0.26, 0, 1.95), wall, 0.0, S.PLASTER)
		b.box(Vector3(0.18, 0.05, 0.18), Vector3(sx * 0.26, 0.56, 1.95), MARBLE, 0.0, S.PLAIN)
		_cypress(b, Vector3(sx * 0.72, 0, 1.4), 0.8)
		_low_wall(b, Vector3(sx * 0.34, 0, 1.95), Vector3(sx * 0.78, 0, 1.55))
		_pot(b, Vector3(sx * 0.18, 0, 1.75), FLOWERS[(v + 2) % 4])
	b.box(Vector3(0.66, 0.06, 0.16), Vector3(0, 0.6, 1.95), wall.darkened(0.04), 0.0, S.PLAIN)  # the lintel
	match v:
		0:  # a table under the vine pergola, and amphorae
			_pergola(b, Vector3(-0.48 * fx, 0, 1.05), Vector2(0.62, 0.55), true)
			b.box(Vector3(0.36, 0.3, 0.26), Vector3(-0.48 * fx, 0, 1.05), WOOD, 0.0, S.PLAIN)  # the table, a jug and a bowl on it
			_amphora(b, Vector3(-0.55 * fx, 0.3, 1.02), 0.45)
			b.cyl(0.05, 0.03, Vector3(-0.38 * fx, 0.3, 1.1), Color("c87a46"), 0.07, 8, S.PLAIN)
			for z in [0.85, 1.25]:
				b.box(Vector3(0.12, 0.18, 0.12), Vector3(-0.48 * fx, 0, z), WOOD_DARK, 0.0, S.PLAIN)
			_amphora(b, Vector3(0.55 * fx, 0, 1.2), 0.85)
			_amphora(b, Vector3(0.7 * fx, 0, 1.05), 0.7)
		1:  # the day's pickings in baskets, a hoe against the wall, a bench by the gate
			for p in [Vector3(-0.5 * fx, 0, 1.0), Vector3(-0.72 * fx, 0, 1.2)]:
				_basket(b, p)
			for k in 4:
				b.ball(0.035, Vector3(-0.5 * fx + cos(k * 1.6) * 0.05, 0.12, 1.0 + sin(k * 1.6) * 0.05), [Color("c43a2a"), Color("8fb05a"), Color("e0a030"), Color("6a2a5a")][k], 1.0, 5, S.PLAIN)
			_tool(b, Vector3(-0.85 * fx, 0, 1.45), 0.25 * fx, Color("8d8a82"))
			b.box(Vector3(0.12, 0.13, 0.45), Vector3(0.62 * fx, 0, 1.2), WOOD, 0.0, S.PLAIN)
			b.box(Vector3(0.16, 0.03, 0.5), Vector3(0.62 * fx, 0.13, 1.2), WOOD_DARK, 0.0, S.PLAIN)
		2:  # a whitewashed dovecote with doves on its roof, and a herm by the walk
			var dc := Vector3(-0.4 * fx, 0, 0.95)
			b.box(Vector3(0.3, 0.62, 0.3), dc, WALL, 0.0, S.PLASTER)
			b.cyl(0.25, 0.2, dc + Vector3(0, 0.62, 0), ROOF, 0.0, 4, S.PLAIN)
			for y in [0.3, 0.45]:
				for x in [-0.07, 0.07]:
					b.box(Vector3(0.045, 0.045, 0.01), dc + Vector3(x, y, 0.151), INTERIOR, 0.0, S.PLAIN)
			b.box(Vector3(0.34, 0.02, 0.06), dc + Vector3(0, 0.27, 0.17), WOOD, 0.0, S.PLAIN)  # the landing ledge
			for p in [Vector3(-0.05, 0.84, 0.02), Vector3(0.08, 0.7, 0.1), Vector3(0.1, 0.29, 0.18)]:
				b.ball(0.028, dc + p, Color("f4f2ec"), 1.2, 5, S.PLAIN)
			b.box(Vector3(0.09, 0.4, 0.09), Vector3(0.35 * fx, 0, 1.5), MARBLE, 0.0, S.PLAIN)  # a herm: a pillar with a head
			b.ball(0.055, Vector3(0.35 * fx, 0.45, 1.5), MARBLE, 1.1, 7, S.PLAIN)
			_bush(b, Vector3(0.62 * fx, 0, 1.15), 0.55, Color("5f8a44"))
	_tufts(b, [Vector3(-0.2, 0, 2.3), Vector3(0.25, 0, 2.25), Vector3(-1.5, 0, -0.6), Vector3(1.55, 0, 0.6), Vector3(0.1, 0, -2.3)])
	b.spot = Vector3(0, 0, -0.58)  # pacing under the portico


## The formal garden: a paved cross with clipped box and flower beds round a tiered fountain, a spring house with
## a lion-head spout on one side and a citrus row with a marble bench on the other.
static func _parterre(b: Builder, v: int, fx: float, paving: Color) -> void:
	# a paved cross, box at the corners, flower beds
	b.box(Vector3(1.9, 0.025, 0.34), Vector3(0, 0, -0.05), paving, 0.0, S.PLAIN)
	b.box(Vector3(0.34, 0.025, 1.9), Vector3(0, 0, 0.15), paving, 0.0, S.PLAIN)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var bed := Vector3(sx * 0.55, 0, 0.12 + sz * 0.42)
			b.box(Vector3(0.62, 0.06, 0.42), bed, Color("7a5a3e"), 0.0, S.PLAIN)  # dark garden earth with a stone edge
			b.ball(0.13, bed + Vector3(sx * 0.18, 0.05, sz * 0.1), LEAF_DARK, 0.85, 7, S.PLAIN)  # clipped box
			for k in 3:
				b.card(bed + Vector3(-0.18 + k * 0.16, 0.1, -sz * 0.08), Vector2(0.16, 0.12), FLOWERS[(k + v + (1 if sx > 0 else 0)) % 4], C.BLOOM, Vector3(0, 1, 0.3))
	# a tiered fountain at the crossing, clipped cones of box at its corners
	b.cyl(0.3, 0.16, Vector3(0, 0, 0.0), MARBLE, -1.0, 12, S.PLAIN)
	b.cyl(0.26, 0.02, Vector3(0, 0.15, 0.0), WATER, -1.0, 12, S.PLAIN)
	b.cyl(0.05, 0.34, Vector3(0, 0, 0.0), MARBLE, 0.04, 8, S.PLAIN)
	b.cyl(0.13, 0.05, Vector3(0, 0.34, 0.0), MARBLE, 0.15, 10, S.PLAIN)
	b.cyl(0.11, 0.015, Vector3(0, 0.385, 0.0), WATER, -1.0, 10, S.PLAIN)
	b.cyl(0.015, 0.12, Vector3(0, 0.39, 0.0), Color("bfe0f0"), 0.004, 5, S.PLAIN)  # the jet
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.cyl(0.07, 0.26, Vector3(sx * 0.27, 0, 0.05 + sz * 0.27), LEAF_DARK, 0.0, 8, S.PLAIN)

	# the spring house on one side: a stone front with a lion-head spout over a basin, a runnel to the garden
	var kx := -1.32 * fx
	b.box(Vector3(0.14, 0.6, 0.62), Vector3(kx - 0.12 * fx, 0, 0.05), HONEY, 0.0, S.STONE)
	b.box(Vector3(0.2, 0.05, 0.7), Vector3(kx - 0.1 * fx, 0.6, 0.05), MARBLE, 0.0, S.PLAIN)  # the cornice
	var ped := PrismMesh.new()  # a small pediment over the spring
	ped.size = Vector3(0.66, 0.16, 0.12)
	b.add(ped, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(kx - 0.1 * fx, 0.73, 0.05)), MARBLE, S.PLAIN)
	b.box(Vector3(0.08, 0.08, 0.08), Vector3(kx - 0.03 * fx, 0.36, 0.05), Color("c9a24a"), 0.0, S.PLAIN)  # the bronze lion head
	b.box(Vector3(0.025, 0.2, 0.025), Vector3(kx + 0.04 * fx, 0.16, 0.05), Color("bfe0f0"), 0.0, S.PLAIN)  # the stream
	b.box(Vector3(0.3, 0.16, 0.44), Vector3(kx + 0.12 * fx, 0, 0.05), MARBLE, 0.0, S.PLAIN)
	b.box(Vector3(0.24, 0.02, 0.38), Vector3(kx + 0.12 * fx, 0.15, 0.05), WATER, 0.0, S.PLAIN)
	b.box(Vector3(0.6, 0.04, 0.1), Vector3(kx + 0.55 * fx, 0, 0.1), Color("bdb39c"), 0.0, S.PLAIN)  # the runnel
	b.box(Vector3(0.6, 0.015, 0.05), Vector3(kx + 0.55 * fx, 0.035, 0.1), WATER, 0.0, S.PLAIN)
	_bush(b, Vector3(kx + 0.05 * fx, 0, 0.55), 0.6, Color("7aa04e"))
	b.card(Vector3(kx + 0.25 * fx, 0.1, -0.25), Vector2(0.2, 0.16), Color("8fb06a"), C.TUFT, Vector3.UP)  # ferns by the water

	# the citrus orchard on the other side, and a bench in the shade
	var ox := 1.3 * fx
	for p in [Vector3(ox, 0, -0.35), Vector3(ox - 0.15 * fx, 0, 0.4), Vector3(ox + 0.2 * fx, 0, 0.05)]:
		_tree(b, p, 0.48, Color("5e8c3e"), C.LEAF, 5)
		for k in 3:
			b.ball(0.035, p + Vector3(cos(k * 2.1) * 0.15, 0.55 + k * 0.04, sin(k * 2.1) * 0.15), Color("f0b43a") if v != 2 else Color("f2d24a"), 1.0, 5, S.PLAIN)
	b.box(Vector3(0.12, 0.14, 0.5), Vector3(ox - 0.45 * fx, 0, 0.1), MARBLE, 0.0, S.PLAIN)  # a marble bench
	b.box(Vector3(0.16, 0.035, 0.56), Vector3(ox - 0.45 * fx, 0.14, 0.1), MARBLE, 0.0, S.PLAIN)


## The kitchen garden (kepos): a long pool and statue between myrtle hedges on a gravel walk; vegetable beds
## (cabbages, onions, beans on canes) and a marble wellhead with its bucket and a fig on one side; herb beds,
## straw beehives and pomegranate trees on the other.
static func _kepos(b: Builder, fx: float) -> void:
	b.box(Vector3(0.6, 0.02, 1.15), Vector3(0, 0, 0.1), Color("cfc3a6"), 0.0, S.PLAIN)  # the gravel walk
	b.box(Vector3(0.3, 0.1, 0.86), Vector3(0, 0, 0.14), MARBLE, 0.0, S.PLAIN)
	b.box(Vector3(0.22, 0.02, 0.78), Vector3(0, 0.09, 0.14), WATER, 0.0, S.PLAIN)
	b.box(Vector3(0.16, 0.14, 0.16), Vector3(0, 0, -0.42), MARBLE, 0.0, S.PLAIN)  # the statue at the head
	b.cyl(0.045, 0.24, Vector3(0, 0.14, -0.42), MARBLE, 0.035, 8, S.PLAIN)
	b.ball(0.045, Vector3(0, 0.42, -0.42), MARBLE, 1.0, 6, S.PLAIN)
	for sx in [-1, 1]:  # clipped myrtle hedges along the walk
		b.box(Vector3(0.08, 0.13, 0.9), Vector3(sx * 0.33, 0, 0.14), LEAF_DARK, 0.0, S.PLAIN)
		for k in 4:
			b.ball(0.05, Vector3(sx * 0.33, 0.13, -0.2 + k * 0.23), LEAF_DARK.lightened(0.06), 0.7, 6, S.PLAIN)

	var vx := -0.78 * fx  # vegetables in three long beds
	for r in 3:
		var z := -0.4 + r * 0.38
		b.box(Vector3(0.58, 0.05, 0.22), Vector3(vx, 0, z), Color("6e4e34"), 0.0, S.PLAIN)
		for k in 4:
			var p := Vector3(vx - 0.21 + k * 0.14, 0.05, z)
			match r:
				0:  # cabbages
					b.ball(0.055, p, Color("8fb05a"), 0.75, 7, S.PLAIN)
				1:  # onions
					b.card(p + Vector3(0, 0.04, 0), Vector2(0.08, 0.15), Color("7a9a3a"), C.TUFT, Vector3.UP)
				2:  # beans climbing canes
					b.cyl(0.008, 0.34, p, WOOD, -1.0, 4, S.PLAIN)
					b.ball(0.045, p + Vector3(0, 0.22, 0), LEAF, 1.6, 6, S.PLAIN)
	var kx := -1.38 * fx  # the wellhead: a marble ring, a frame with its bucket on a rope
	b.cyl(0.14, 0.2, Vector3(kx, 0, 0.3), MARBLE, -1.0, 12, S.PLAIN)
	b.cyl(0.1, 0.01, Vector3(kx, 0.2, 0.3), WATER_DEEP, -1.0, 10, S.PLAIN)
	for z in [0.14, 0.46]:
		b.box(Vector3(0.04, 0.46, 0.04), Vector3(kx, 0, z), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(0.05, 0.04, 0.38), Vector3(kx, 0.46, 0.3), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.008, 0.16, 0.008), Vector3(kx, 0.3, 0.3), Color("c8b88e"), 0.0, S.PLAIN)
	b.cyl(0.04, 0.06, Vector3(kx, 0.25, 0.3), WOOD, 0.045, 7, S.PLAIN)
	_tree(b, Vector3(kx, 0, -0.45), 0.5, Color("4f7a34"), C.LEAF, 5)  # a fig behind it, broad and dark

	var hx := 0.72 * fx  # herb beds: lavender, thyme, sage and rosemary
	var herbs := [Color("9a84c8"), Color("a8b060"), Color("a8b89a"), Color("6a8a5a")]
	for k in 4:
		var p := Vector3(hx + (k % 2 - 0.5) * 0.3, 0, -0.32 + (k / 2) * 0.32)
		b.box(Vector3(0.26, 0.06, 0.26), p, Color("6e4e34"), 0.0, S.PLAIN)
		for n in 3:
			b.card(p + Vector3(-0.07 + n * 0.07, 0.1, (n % 2) * 0.05 - 0.02), Vector2(0.12, 0.12), herbs[k], C.BLOOM if k == 0 else C.TUFT, Vector3(0, 1, 0.3))
	var bx := 1.38 * fx  # straw beehives on a plank stand
	b.box(Vector3(0.18, 0.08, 0.62), Vector3(bx, 0, 0.42), WOOD_DARK, 0.0, S.PLAIN)
	for k in 3:
		var p := Vector3(bx, 0.08, 0.22 + k * 0.2)
		b.ball(0.075, p + Vector3(0, 0.06, 0), Color("c9a24a"), 1.25, 8, S.PLAIN)
		for y in [0.04, 0.1]:
			b.cyl(0.07, 0.012, p + Vector3(0, y, 0), Color("9a7a32"), -1.0, 8, S.PLAIN)
		b.box(Vector3(0.03, 0.025, 0.01), p + Vector3(-0.07 * fx, 0.015, 0), INTERIOR, 0.0, S.PLAIN)
	for p in [Vector3(1.0 * fx, 0, -0.62), Vector3(1.45 * fx, 0, -0.3)]:  # pomegranates, fruit red against the leaves
		_tree(b, p, 0.42, Color("5e8c3e"), C.LEAF, 4)
		for k in 3:
			b.ball(0.035, p + Vector3(cos(k * 2.1) * 0.14, 0.5 + k * 0.04, sin(k * 2.1) * 0.14), Color("c4322a"), 1.0, 5, S.PLAIN)


## The grove garden: a winding stepping-stone path, an irregular lily pond fed by a spring from a rock grotto,
## a great plane tree shading a curved marble bench, laurels round a small altar, and wildflowers in the grass.
static func _grove(b: Builder, fx: float) -> void:
	for k in 9:  # the path, stone by stone, from the gate round the pond to the portico
		var t := k / 8.0
		var p := Vector3(lerpf(0.05, -0.42, t) * fx + sin(t * 3.0) * 0.2 * fx, 0, lerpf(0.75, -0.55, t))
		b.cyl(0.075 + _r(k, 3) * 0.02, 0.025, p, Color("cdc4ae").darkened(_r(k, 4) * 0.08), -1.0, 7, S.PLAIN)
	var pond := [[Vector3(0.18 * fx, 0, 0.05), 0.3], [Vector3(0.45 * fx, 0, -0.12), 0.2], [Vector3(0.0, 0, 0.3), 0.18]]
	for d in pond:  # the bank first, then the water over it
		b.cyl(d[1] + 0.06, 0.04, d[0], Color("8a9a5a"), -1.0, 12, S.PLAIN)
	for d in pond:
		b.cyl(d[1], 0.02, d[0] + Vector3(0, 0.03, 0), WATER_DEEP, -1.0, 12, S.PLAIN)
	for k in 10:  # rocks round the edge
		var d: Array = pond[k % 3]
		var a := k * 2.3
		var p: Vector3 = d[0] + Vector3(cos(a) * (d[1] + 0.03), 0, sin(a) * (d[1] + 0.03))
		b.ball(0.035 + _r(k, 5) * 0.025, p + Vector3(0, 0.02, 0), STONE.lightened(_r(k, 6) * 0.15), 0.7, 6, S.PLAIN)
	for k in 5:  # lily pads and their flowers
		var p := Vector3((0.1 + _r(k, 8) * 0.3) * fx, 0.055, -0.05 + _r(k, 9) * 0.3)
		b.cyl(0.04, 0.008, p, LEAF, -1.0, 7, S.PLAIN)
		if k % 2 == 0:
			b.ball(0.018, p + Vector3(0, 0.015, 0), Color("f2b8c8"), 1.0, 5, S.PLAIN)

	var kx := -1.28 * fx  # the grotto: piled rocks, a dark niche, the spring running down to the pond
	for k in 5:
		_rock(b, Transform3D(), Vector3(kx + (_r(k, 11) - 0.5) * 0.35, 0.05 + (k % 3) * 0.12, -0.25 + _r(k, 12) * 0.4), Vector3(0.3, 0.26, 0.28), HONEY.darkened(0.1 + _r(k, 13) * 0.1), k)
	b.box(Vector3(0.05, 0.18, 0.14), Vector3(kx + 0.17 * fx, 0.08, -0.05), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(0.02, 0.12, 0.03), Vector3(kx + 0.2 * fx, 0.02, -0.05), Color("bfe0f0"), 0.0, S.PLAIN)
	b.box(Vector3(0.95, 0.025, 0.07), Vector3(kx + 0.68 * fx, 0, -0.05), WATER, 0.0, S.PLAIN)  # the rill
	for p in [Vector3(kx + 0.3 * fx, 0.05, 0.22), Vector3(kx + 0.25 * fx, 0.05, -0.32), Vector3(kx - 0.05 * fx, 0.3, 0.1)]:
		b.card(p, Vector2(0.2, 0.16), Color("7fa45a"), C.TUFT, Vector3.UP)  # ferns and moss in the wet
	b.box(Vector3(0.16, 0.18, 0.16), Vector3(kx + 0.35 * fx, 0, 0.5), HONEY, 0.0, S.STONE)  # a small altar, a flame on it
	b.ball(0.03, Vector3(kx + 0.35 * fx, 0.21, 0.5), Color("f0a03a"), 1.4, 5, S.PLAIN)
	for p in [Vector3(kx + 0.05 * fx, 0, 0.6), Vector3(kx + 0.62 * fx, 0, 0.62)]:
		_bush(b, p, 0.6, Color("4f7a3a"))  # laurels

	var ox := 1.22 * fx  # the plane tree, and a curved marble bench in its shade
	_tree(b, Vector3(ox, 0, -0.2), 0.78, Color("6a9440"), C.LEAF, 7)
	for k in 5:
		var a := -0.9 + k * 0.45
		var p := Vector3(ox - 0.05 * fx, 0, -0.2) + Vector3(-cos(a) * 0.45 * fx, 0, sin(a) * 0.45)
		b.box(Vector3(0.16, 0.12, 0.2), p, MARBLE, a * fx, S.PLAIN)
	for k in 26:  # wildflowers through the grass
		var p := Vector3((_r(k, 21) * 3.0 - 1.5), 0.06, -0.65 + _r(k, 22) * 1.35)
		if p.distance_to(Vector3(0.18 * fx, 0.06, 0.05)) > 0.42:
			b.card(p, Vector2(0.1, 0.09), FLOWERS[k % 4], C.BLOOM, Vector3(0, 1, 0.3))


## The outside stair up the villa's side wall to its terrace.
static func _villa_stair(b: Builder, fx: float, wall: Color) -> void:
	for i in 5:
		b.box(Vector3(0.2, 0.16 * (i + 1), 0.14), Vector3(0.95 * fx, 0, -1.2 - i * 0.14), wall.darkened(0.05), 0.0, S.PLASTER)


static func _hut(b: Builder, v: int) -> void:
	match v:
		0:
			var y := Vector3(0.07, 0, 0.85)  # the stable: open toward the path, a wattle back, a reed roof sloping away
			for z in [-0.5, 0.0, 0.5]:
				b.box(Vector3(0.06, 0.72, 0.06), y + Vector3(0.45, 0, z), BARK)
				b.box(Vector3(0.06, 0.5, 0.06), y + Vector3(1.4, 0, z), BARK)
			_wattle(b, y + Vector3(1.4, 0, -0.5), y + Vector3(1.4, 0, 0.5))
			b.slab(Vector3(1.1, 0.05, 1.2), Transform3D(Basis(Vector3.BACK, -0.23), y + Vector3(0.92, 0.64, 0)), REED, S.THATCH)
			b.box(Vector3(0.18, 0.16, 0.6), y + Vector3(1.22, 0, 0.1), WOOD)  # the manger, hay in it and heaped
			b.ball(0.12, y + Vector3(1.22, 0.18, 0.1), REED.lightened(0.1), 0.5, 6, S.PLAIN)
			b.ball(0.2, y + Vector3(1.15, 0, -0.32), REED.lightened(0.05), 0.7, 6, S.PLAIN)
			_beast(b, y + Vector3(0.9, 0, 0.2), PI, Color("8a7a6a"), Color("6a5a4a"))  # the donkey
			_low_wall(b, Vector3(0.3, 0, -1.45), Vector3(1.45, 0, -1.45))  # the low wall round the yard
			_low_wall(b, Vector3(1.45, 0, -1.45), Vector3(1.45, 0, 0.1))
			_flags(b, Vector3(0.82, 0, -0.65), Vector2(1.0, 1.3), 1)
			_flags(b, Vector3(0.27, 0, 0.75), Vector2(0.42, 1.5), 4)
			_well(b, Vector3(0.98, 0, -0.6))
			_garden_rows(b, Vector3(-0.9, 0, 0.85), 3)
			_tree(b, Vector3(1.15, 0, -1.15), 0.6, LEAF, C.LEAF, 6)
			_firewood(b, Vector3(0.8, 0, -1.32))
			_amphora(b, Vector3(0.36, 0, -1.2), 0.8)
			_amphora(b, Vector3(0.52, 0, -1.28), 0.65)
			_basket(b, Vector3(-0.3, 0, 1.3))
			_bush(b, Vector3(-1.4, 0, 0.3), 0.8, LEAF_DARK)
			_tufts(b, [Vector3(-1.4, 0, 1.45), Vector3(-0.15, 0, 1.48), Vector3(-0.35, 0, 0.35), Vector3(-1.45, 0, 0.85)])
			b.spot = Vector3(0.8, 0, -0.26)  # half a step clear to both sides, for whoever sweeps there
		1:
			_flags(b, Vector3(0.02, 0, 0.34), Vector2(1.7, 1.0), 2)  # the paved place
			b.box(Vector3(0.7, 0.18, 0.2), Vector3(-1.2, 0, 0.35), HONEY, PI / 2 + 0.3, S.PLAIN)  # a stone bench on the left
			_pot(b, Vector3(-0.42, 0, -0.1), FLOWERS[1])
			_pot(b, Vector3(0.66, 0, -0.08), FLOWERS[3])
			_tree(b, Vector3(1.2, 0, 0.45), 0.6, LEAF, C.LEAF, 6)  # the little tree, stones round it
			b.cyl(0.18, 0.05, Vector3(1.2, 0, 0.45), RUBBLE, 0.18, 8, S.PLAIN)
			for p in [Vector3(-1.4, 0, -0.05), Vector3(-1.3, 0, 0.95), Vector3(1.42, 0, 1.0), Vector3(-0.6, 0, 1.3), Vector3(0.72, 0, 1.32), Vector3(1.42, 0, -0.2), Vector3(1.4, 0, -1.35)]:
				_bush(b, p, 0.8, LEAF_DARK if int(p.x * 10) % 2 else LEAF)
			_garden_rows(b, Vector3(0.04, 0, 1.2), 2)  # an herb bed at the front
			_amphora(b, Vector3(-1.05, 0, 1.35), 0.75)
			_tufts(b, [Vector3(1.0, 0, 1.45), Vector3(-1.45, 0, -1.4), Vector3(-1.45, 0, 1.45)])
			b.spot = Vector3(0.2, 0, 0.35)
		2:
			var gate := -0.22  # the gate, in line with the door
			var ring := [Vector3(-1.05, 0, -0.55), Vector3(-1.5, 0, -0.3), Vector3(-1.5, 0, 1.05), Vector3(-1.1, 0, 1.5), Vector3(gate - 0.25, 0, 1.5)]
			for i in ring.size() - 1:  # the yard wall
				_low_wall(b, ring[i], ring[i + 1])
			ring = [Vector3(1.0, 0, -0.45), Vector3(1.5, 0, -0.2), Vector3(1.5, 0, 1.05), Vector3(1.1, 0, 1.5), Vector3(gate + 0.25, 0, 1.5)]
			for i in ring.size() - 1:
				_low_wall(b, ring[i], ring[i + 1])
			for x in [-0.25, 0.25]:  # the wooden arch over the gate
				b.box(Vector3(0.08, 0.62, 0.08), Vector3(gate + x, 0, 1.5), WOOD_DARK)
			for i in 7:
				var a := PI * i / 6.0
				b.slab(Vector3(0.1, 0.06, 0.08), Transform3D(Basis(Vector3.BACK, a - PI / 2), Vector3(gate + cos(a) * 0.25, 0.62 + sin(a) * 0.2, 1.5)), WOOD_DARK, S.PLAIN)
			b.box(Vector3(0.6, 0.05, 0.1), Vector3(gate, 0.6, 1.5), WOOD)
			_flags(b, Vector3(gate, 0, 0.72), Vector2(0.45, 1.5), 3)  # the path from the gate to the door
			_tree(b, Vector3(-1.1, 0, 0.55), 0.65, LEAF, C.LEAF, 7)
			_amphora(b, Vector3(-1.0, 0, -0.1), 0.8)
			_amphora(b, Vector3(-0.83, 0, -0.04), 0.65)
			_garden_rows(b, Vector3(0.88, 0, 0.8), 3)
			_pot(b, Vector3(0.15, 0, -0.08), FLOWERS[0])
			_pot(b, Vector3(0.12, 0, 1.25), FLOWERS[3])
			for p in [Vector3(-0.65, 0, 1.2), Vector3(0.45, 0, 1.3), Vector3(-1.3, 0, 1.0), Vector3(1.3, 0, 0.1)]:
				_bush(b, p, 0.7, LEAF if p.x > 0 else LEAF_DARK)
			b.spot = Vector3(-0.15, 0, 0.36)
		3:
			var first := b.verts.size()
			_hen_run(b)
			for i in range(first, b.verts.size()):
				b.verts[i] += Vector3(-0.1, 0, 0.78)
			b.ball(0.32, Vector3(1.15, 0, -1.15), REED, 1.1, 8, S.THATCH)  # a hay rick and a woodpile at the back
			b.cyl(0.03, 0.2, Vector3(1.15, 0.62, -1.15), WOOD_DARK, 0.02, 5, S.PLAIN)
			_firewood(b, Vector3(0.62, 0, -1.4))
			_tree(b, Vector3(1.12, 0, -0.35), 0.55, LEAF_DARK, C.LEAF, 5)
			_flags(b, Vector3(0.72, 0, -0.7), Vector2(0.5, 0.75), 5)  # the step out of the porch
			_laundry(b, Vector3(-1.35, 0, 0.75), Vector3(-0.25, 0, 1.25))
			_amphora(b, Vector3(0.4, 0, -0.2), 0.75)
			_basket(b, Vector3(-0.3, 0, 0.62))
			_bush(b, Vector3(-1.42, 0, 0.2), 0.8, LEAF_DARK)
			_tufts(b, [Vector3(0.0, 0, 1.45), Vector3(-1.4, 0, 1.4), Vector3(0.75, 0, -0.15), Vector3(-0.75, 0, 1.35)])
			b.spot = Vector3(-0.35, 0, 0.35)


## A kitchen garden: dug earth with rows of greens, centred at p.
static func _garden_rows(b: Builder, p: Vector3, rows: int) -> void:
	b.slab(Vector3(0.8, 0.03, rows * 0.24), Transform3D(Basis(), p + Vector3(0, 0.015, 0)), Color("7a5a3e"), S.PLAIN)
	for r in rows:
		for i in 4:
			b.card(p + Vector3(-0.3 + i * 0.2, 0.1, (r - (rows - 1) * 0.5) * 0.24), Vector2(0.2, 0.18), LEAF.lightened(0.05 * ((r + i) % 2)), C.BUSH, Vector3(0, 1, 0.3))


## Flagstones laid on the ground: a paved patch centred at p, size.x by size.y, uneven stones in warm greys.
static func _flags(b: Builder, p: Vector3, size: Vector2, s: int) -> void:
	var nx := maxi(2, int(size.x / 0.24))
	var nz := maxi(2, int(size.y / 0.24))
	for i in nx:
		for k in nz:
			var at := p + Vector3((i + 0.5) / nx * size.x - size.x * 0.5 + (_r(i * 7 + k, s + 150) - 0.5) * 0.04, 0.012, (k + 0.5) / nz * size.y - size.y * 0.5 + (_r(i * 7 + k, s + 151) - 0.5) * 0.04)
			var tone: Color = [Color("cfc4ae"), Color("bfb39b"), Color("d8cdb6"), Color("b5a990")][(i * 3 + k * 5 + s) % 4]
			b.slab(Vector3(size.x / nx - 0.03, 0.025, size.y / nz - 0.03), Transform3D(Basis(Vector3.UP, (_r(i + k * 5, s + 152) - 0.5) * 0.15), at), tone, S.PLAIN)


## A small well: a low curb of fitted stones round dark water, a slim wooden frame with a winch, a rope and a bucket.
static func _well(b: Builder, p: Vector3) -> void:
	b.cyl(0.1, 0.16, p, RUBBLE.darkened(0.1), 0.1, 8, S.PLAIN)
	for i in 8:  # the curb stones
		var a := i * TAU / 8.0
		b.slab(Vector3(0.07, 0.05, 0.045), Transform3D(Basis(Vector3.UP, -a), p + Vector3(cos(a) * 0.095, 0.17, sin(a) * 0.095)), [HONEY, RUBBLE, Color("d8cdb6")][i % 3], S.PLAIN)
	b.cyl(0.075, 0.01, p + Vector3(0, 0.15, 0), Color("2a3a40"), -1.0, 8, S.PLAIN)
	for x in [-0.12, 0.12]:
		b.box(Vector3(0.03, 0.38, 0.03), p + Vector3(x, 0.08, 0), WOOD_DARK, 0.0, S.PLAIN)
	b.slab(Vector3(0.24, 0.035, 0.035), Transform3D(Basis(), p + Vector3(0, 0.42, 0)), WOOD, S.PLAIN)  # the winch
	b.slab(Vector3(0.012, 0.012, 0.06), Transform3D(Basis(), p + Vector3(0.14, 0.42, 0.03)), WOOD_DARK, S.PLAIN)  # its handle
	b.box(Vector3(0.006, 0.16, 0.006), p + Vector3(0.03, 0.26, 0), Color("b8a070"), 0.0, S.PLAIN)
	b.cyl(0.03, 0.05, p + Vector3(0.03, 0.22, 0), WOOD, 0.035, 6, S.PLAIN)  # the bucket


## A hen: a plump body, a raised tail, a head with a red comb and wattle and a yellow beak; pecking ones lean
## forward with their head down.
static func _hen(b: Builder, p: Vector3, yaw: float, c: Color, pecking := false) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	var lean := 0.35 if pecking else 0.0
	b.ball(0.075, f * Vector3(0, 0.1, 0), c, 0.85, 6, S.PLAIN)
	b.ball(0.06, f * Vector3(-0.02, 0.09, 0), c.lightened(0.08), 0.7, 5, S.PLAIN)  # the breast
	for k in 2:  # the tail, raised
		b.slab(Vector3(0.05, 0.08, 0.015), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -0.6 - k * 0.3), f * Vector3(-0.075, 0.16 + k * 0.01, (k - 0.5) * 0.03)), c.darkened(0.2), S.PLAIN)
	var head := f * Vector3(0.07 + lean * 0.1, 0.17 - lean * 0.2, 0)
	b.ball(0.035, head, c, 1.0, 5, S.PLAIN)
	b.box(Vector3(0.035, 0.025, 0.012), head + Basis(Vector3.UP, yaw) * Vector3(0, 0.025, 0), Color("c8302a"), yaw, S.PLAIN)  # comb
	b.box(Vector3(0.012, 0.025, 0.012), head + Basis(Vector3.UP, yaw) * Vector3(0.015, -0.04, 0), Color("c8302a"), yaw, S.PLAIN)  # wattle
	b.box(Vector3(0.03, 0.012, 0.014), head + Basis(Vector3.UP, yaw) * Vector3(0.04, -0.008, 0), Color("e0a830"), yaw, S.PLAIN)  # beak
	for z in [-0.025, 0.025]:
		b.box(Vector3(0.012, 0.04, 0.012), f * Vector3(0, 0.0, z), Color("d8a040"), yaw, S.PLAIN)


## The hen run on the right hex: a little henhouse on a stone footing (wattle-and-daub walls, a thatched gable,
## an arched pop-hole with a slatted ramp, a nesting box with straw poking out, a rooster on the ridge), in a woven
## wattle fence following the hex with its gate open, on scratched earth with a trough, a water dish and grain.
static func _hen_run(b: Builder) -> void:
	b.slab(Vector3(1.1, 0.02, 1.1), Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.95, 0.01, 0.0)), Color("9a7a58"), S.PLAIN)  # scratched earth
	var ring := [Vector3(0.4, 0, 0.25), Vector3(0.4, 0, 0.62), Vector3(1.3, 0, 0.62), Vector3(1.62, 0, 0.0), Vector3(1.3, 0, -0.62), Vector3(0.4, 0, -0.62), Vector3(0.4, 0, -0.12)]
	for i in ring.size() - 1:
		_wattle(b, ring[i], ring[i + 1])
	b.slab(Vector3(0.03, 0.3, 0.36), Transform3D(Basis(Vector3.UP, 0.9), Vector3(0.28, 0.17, 0.2)), WOOD, S.PLAIN)  # the gate, swung open
	var c := Vector3(0.95, 0, -0.3)  # the henhouse
	b.box(Vector3(0.66, 0.1, 0.46), c, RUBBLE.darkened(0.05), 0.0, S.PLAIN)
	b.box(Vector3(0.6, 0.36, 0.4), c + Vector3(0, 0.1, 0), Color("e8dcc0"), 0.0, S.PLASTER)
	for x in [-0.3, 0.3]:
		for z in [-0.2, 0.2]:
			b.box(Vector3(0.045, 0.37, 0.045), c + Vector3(x, 0.1, z), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.62, 0.04, 0.42), c + Vector3(0, 0.44, 0), WOOD_DARK, 0.0, S.PLAIN)
	var lid := Transform3D(Basis(Vector3.RIGHT, -0.1), c + Vector3(0, 0.5, 0.02))  # a flat plank roof, leaning back
	b.slab(Vector3(0.76, 0.035, 0.56), lid, Color("9a7650"), S.PLANKS)
	for k in 5:  # board seams and a batten across
		b.slab(Vector3(0.008, 0.01, 0.56), lid * Transform3D(Basis(), Vector3(-0.3 + k * 0.15, 0.02, 0)), Color("5a3e28"), S.PLAIN)
	b.slab(Vector3(0.76, 0.02, 0.04), lid * Transform3D(Basis(), Vector3(0, 0.03, 0.12)), WOOD_DARK, S.PLAIN)
	b.box(Vector3(0.1, 0.13, 0.02), c + Vector3(-0.1, 0.12, 0.2), Color("2a2018"), 0.0, S.PLAIN)  # the pop-hole
	b.cyl(0.05, 0.02, c + Vector3(-0.1, 0.24, 0.2), Color("2a2018"), -1.0, 6, S.PLAIN)
	var ramp := Transform3D(Basis(Vector3.RIGHT, 0.6), c + Vector3(-0.1, 0.07, 0.36))
	b.slab(Vector3(0.1, 0.015, 0.3), ramp, WOOD, S.PLAIN)
	for k in 4:
		b.slab(Vector3(0.1, 0.012, 0.012), ramp * Transform3D(Basis(), Vector3(0, 0.012, -0.11 + k * 0.07)), WOOD_DARK, S.PLAIN)
	b.box(Vector3(0.16, 0.18, 0.3), c + Vector3(0.38, 0.12, 0), Color("9a7650"), 0.0, S.PLAIN)  # nesting box, lid, straw
	b.slab(Vector3(0.2, 0.025, 0.34), Transform3D(Basis(Vector3.BACK, -0.35), c + Vector3(0.39, 0.32, 0)), WOOD_DARK, S.PLAIN)
	for k in 3:
		b.slab(Vector3(0.08, 0.01, 0.02), Transform3D(Basis(Vector3.UP, k), c + Vector3(0.47, 0.22, -0.1 + k * 0.1)), THATCH.lightened(0.1), S.PLAIN)
	_hen(b, c + Vector3(0.05, 0.52, -0.02), 0.3, Color("8a3a20"))  # the rooster on the roof
	b.box(Vector3(0.3, 0.06, 0.08), Vector3(1.25, 0, 0.3), WOOD, 0.5, S.PLAIN)  # feed trough, grain in it and about
	b.box(Vector3(0.26, 0.01, 0.05), Vector3(1.25, 0.06, 0.3), Color("d8b860"), 0.5, S.PLAIN)
	b.cyl(0.08, 0.03, Vector3(0.65, 0, 0.1), Color("8a8478"), 0.09, 8, S.PLAIN)  # water dish
	b.cyl(0.065, 0.005, Vector3(0.65, 0.03, 0.1), Color("6a90a0"), -1.0, 8, S.PLAIN)
	for i in 12:
		b.box(Vector3(0.015, 0.01, 0.015), Vector3(0.6 + _r(i, 160) * 0.8, 0.02, 0.1 + _r(i, 161) * 0.4), Color("d8b860"), 0.0, S.PLAIN)
	var spots := [Vector3(0.6, 0, 0.35), Vector3(0.85, 0, 0.45), Vector3(1.05, 0, 0.15), Vector3(1.4, 0, 0.05), Vector3(0.75, 0, 0.15), Vector3(1.15, 0, 0.48)]
	for i in spots.size():
		_hen(b, spots[i], i * 1.9, [CREAM, Color("b06a3a"), Color("3a3430"), Color("c8a878")][i % 4], i % 2 == 0)


## Greek houses, after the reference pictures (references/): whitewash and honey limestone, tiled gable roofs
## with recognisable courses, painted shutters, stone sills and steps, pergolas with vines, pots and amphorae.
## Front is +z. Variants 0-2 mirror the layout and change walls, shutters and flowers, so streets don't repeat.
static func _house(b: Builder, tier: int, v: int) -> void:
	if tier == 1:
		_hut(b, v)
		return
	v = v % 3  # four layouts at tier 1, three looks above
	if tier == 2:
		_villa(b, v)
		return
	var fx := -1.0 if v == 1 else 1.0
	var wall: Color = [WALL, CREAM, HONEY][v]
	var shut: Color = SHUTTERS[v]
	var bloom: Color = FLOWERS[v]
	match tier:
		2:  # whitewashed farmhouse: tiled roof, walled yard with a fig tree
			var hx := -0.25 * fx
			_walls(b, Vector3(1.55, 0.86, 1.05), Vector3(hx, 0, -0.3), wall)
			_gable(b, Vector3(1.55, 0.44, 1.05), Vector3(hx, 0.86, -0.3), ROOF, 0.15)
			_door(b, Vector3(hx + 0.3 * fx, 0, 0.225), 0.0, shut if v == 0 else WOOD)
			_window(b, Vector3(hx - 0.35 * fx, 0.36, 0.225), 0.0, 0.22, 0.26, shut, true)
			_window(b, Vector3(hx + 0.775 * fx, 0.36, -0.3), PI / 2 * fx, 0.2, 0.24, shut, false)
			_climber(b, Vector3(hx + 0.62 * fx, 0, 0.24), 0.8)
			# yard: low stone wall, fig tree, amphorae
			var yx := 0.85 * fx
			_low_wall(b, Vector3(yx - 0.3 * fx, 0, 0.95), Vector3(yx + 0.35 * fx, 0, 0.95))
			_low_wall(b, Vector3(yx + 0.35 * fx, 0, 0.95), Vector3(yx + 0.35 * fx, 0, -0.75))
			_tree(b, Vector3(yx, 0, -0.35), 0.75, LEAF, C.LEAF, 7)
			_amphora(b, Vector3(yx - 0.1 * fx, 0, 0.6), 1.0)
			_amphora(b, Vector3(yx + 0.12 * fx, 0, 0.66), 0.8)
			match v:
				0: _pot(b, Vector3(hx - 0.7 * fx, 0, 0.45), bloom)
				1: _laundry(b, Vector3(-1.05, 0, 0.55), Vector3(-0.05, 0, 0.75))
				2: b.ball(0.24, Vector3(hx - 0.65 * fx, 0, 0.55), Color("c7a27a"), 0.9, 8, S.PLASTER)  # bread oven
			_pot(b, Vector3(hx + 0.62 * fx, 0, 0.42), FLOWERS[(v + 1) % 4])
			_tufts(b, [Vector3(-1.0, 0, 0.95), Vector3(0.1, 0, 0.95), Vector3(-0.9, 0, -0.9)])
		_:  # citizens and up: the reference house, growing with each tier
			var w := 2.0 + (tier - 3) * 0.15
			var d := 1.25
			_walls(b, Vector3(w, 0.86, d), Vector3(0, 0, -0.2), wall)
			# flat terrace roof over the ground floor: tiled ledge and a low parapet
			b.box(Vector3(w + 0.1, 0.06, d + 0.1), Vector3(0, 0.86, -0.2), ROOF, 0.0, S.TILES)
			var ux := -(w * 0.5 - 0.62) * fx
			var uw := 1.2
			_walls(b, Vector3(uw, 0.72, 0.92), Vector3(ux, 0.92, -0.36), wall)
			_gable(b, Vector3(uw, 0.36, 0.92), Vector3(ux, 1.64, -0.36), ROOF, 0.14)
			_window(b, Vector3(ux - 0.27, 1.17, 0.1), 0.0, 0.2, 0.24, shut, true)
			_window(b, Vector3(ux + 0.27, 1.17, 0.1), 0.0, 0.2, 0.24, shut, true)
			var tx := (w * 0.5 - 0.42) * fx  # the open terrace beside the upper floor
			b.box(Vector3(0.78, 0.16, 0.05), Vector3(tx, 0.92, 0.42), wall)  # parapet
			_pergola(b, Vector3(tx, 0.92, 0.0), Vector2(0.7, 0.78), tier >= 4)
			_pot(b, Vector3(tx + 0.2 * fx, 0.92, 0.25), bloom)
			# ground floor front
			_door(b, Vector3(-0.25 * fx, 0, 0.425), 0.0, shut if v != 2 else WOOD)
			_window(b, Vector3(0.35 * fx, 0.34, 0.425), 0.0, 0.24, 0.26, shut, true)
			_window(b, Vector3(-0.72 * fx, 0.34, 0.425), 0.0, 0.2, 0.26, shut, false)
			_climber(b, Vector3(-w * 0.5 * fx + 0.1 * fx, 0, 0.44), 1.5)
			_stairs(b, Vector3(w * 0.5 * fx + 0.12 * fx, 0, -0.2), fx)
			_pot(b, Vector3(0.0, 0, 0.62), FLOWERS[(v + 2) % 4])
			_bush(b, Vector3(0.75 * fx, 0, 0.78), 0.8, LEAF)
			if tier >= 4:  # columned porch along the front, under a tiled lean-to
				var pz := 0.86
				b.columns(Vector3(-w * 0.42, 0, pz), Vector3(w * 0.42, 0, pz), 4, 0.78, MARBLE, 0.07)
				b.box(Vector3(w + 0.1, 0.06, 0.1), Vector3(0, 0.78, pz), WOOD)
				b.slab(Vector3(w + 0.16, 0.05, 0.5), Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 0.88, pz - 0.2)), ROOF, S.TILES)
				b.box(Vector3(w + 0.02, 0.1, d + 0.02), Vector3(0, 0, -0.2), Color("a6533a"), 0.0, S.PLAIN)  # painted ochre-red plinth
			else:
				_lantern(b, Vector3(0.95 * fx, 0, 0.95))
			if tier >= 5:  # villa: cypresses, a statue and a purple awning
				_cypress(b, Vector3(-(w * 0.5 + 0.12) * fx, 0, -0.95), 1.9)
				_cypress(b, Vector3((w * 0.5 + 0.05) * fx, 0, -1.0), 1.5)
				b.box(Vector3(0.82, 0.03, 0.5), Vector3(tx, 1.56, 0.05), Color("7e3561"), 0.0, S.PLAIN)
				b.box(Vector3(0.22, 0.3, 0.22), Vector3(0.8 * fx, 0, 1.12), MARBLE)
				b.cyl(0.06, 0.32, Vector3(0.8 * fx, 0.3, 1.12), MARBLE, 0.05, 6)
				b.ball(0.06, Vector3(0.8 * fx, 0.68, 1.12), MARBLE, 1.0, 6)
			_tufts(b, [Vector3(-1.1, 0, 0.95), Vector3(1.15, 0, 0.9), Vector3(0.4, 0, 1.0)])
	b.spot = Vector3(0.75 * fx, 0, 0.95)


## A window on a wall: dark opening, stone sill, wooden lintel, shutters (open, or one closed),
## sometimes a flower box. yaw turns it onto a side wall.
static func _window(b: Builder, pos: Vector3, yaw: float, w: float, h: float, shut: Color, flowers: bool) -> void:
	var r := Basis(Vector3.UP, yaw)
	b.box(Vector3(w, h, 0.02), pos + r * Vector3(0, 0, 0.005), INTERIOR, yaw, S.PLAIN)
	b.box(Vector3(w + 0.1, 0.04, 0.07), pos + r * Vector3(0, -0.04, 0.02), HONEY, yaw, S.STONE)
	b.box(Vector3(w + 0.1, 0.05, 0.04), pos + r * Vector3(0, h, 0.01), WOOD, yaw, S.PLANKS)
	for side in [-1, 1]:
		b.box(Vector3(w * 0.5, h, 0.025), pos + r * Vector3(side * (w * 0.75 + 0.01), 0, 0.02), shut, yaw, S.BOARDS)
	if flowers:
		b.box(Vector3(w + 0.04, 0.06, 0.08), pos + r * Vector3(0, -0.1, 0.05), WOOD, yaw, S.PLANKS)
		b.card(pos + r * Vector3(0, -0.01, 0.09), Vector2(w + 0.08, 0.16), LEAF, C.BUSH, Vector3(0, 1, 0.4))
		b.card(pos + r * Vector3(0, 0.02, 0.1), Vector2(w + 0.04, 0.14), FLOWERS[0] if shut != SHUTTERS[2] else FLOWERS[1], C.BLOOM, Vector3(0, 1, 0.4))


## Posts, beams and slats over a terrace, grown over by a vine (with grapes for richer houses).
static func _pergola(b: Builder, pos: Vector3, size: Vector2, grapes: bool) -> void:
	var h := 0.62
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.box(Vector3(0.05, h, 0.05), pos + Vector3(sx * size.x * 0.5, 0, sz * size.y * 0.5), WOOD, 0.0, S.PLANKS)
	for sz in [-1, 1]:
		b.box(Vector3(size.x + 0.16, 0.05, 0.05), pos + Vector3(0, h, sz * size.y * 0.5), WOOD, 0.0, S.PLANKS)
	for i in 5:
		b.box(Vector3(0.04, 0.04, size.y + 0.16), pos + Vector3(-size.x * 0.5 + i * size.x / 4.0, h + 0.05, 0), WOOD.lightened(0.08), 0.0, S.PLANKS)
	for i in 6:  # leaves spilling over the slats
		var p := pos + Vector3((_r(i, 1) - 0.5) * size.x, h + 0.1, (_r(i, 2) - 0.5) * size.y)
		b.card(p, Vector2(0.34, 0.26), LEAF if i % 2 else LEAF_DARK, C.LEAF, Vector3(0, 1, 0.2))
	b.card(pos + Vector3(-size.x * 0.5, h * 0.5, size.y * 0.5 + 0.02), Vector2(0.18, 0.6), LEAF, C.VINE, Vector3(0, 0.4, 1))
	if grapes:
		for i in 3:
			b.ball(0.04, pos + Vector3(-0.2 + i * 0.2, h - 0.04, 0.15 - i * 0.12), Color("5b3a6a"), 1.3, 5, S.PLAIN)


static func _lantern(b: Builder, pos: Vector3) -> void:
	b.box(Vector3(0.05, 0.55, 0.05), pos, WOOD_DARK, 0.0, S.PLANKS)
	b.box(Vector3(0.12, 0.13, 0.12), pos + Vector3(0, 0.55, 0), Color("f2c46a"), 0.0, S.PLAIN)
	b.box(Vector3(0.16, 0.04, 0.16), pos + Vector3(0, 0.68, 0), WOOD_DARK, 0.0, S.PLANKS)
