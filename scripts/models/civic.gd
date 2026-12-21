extends "res://scripts/models/kit.gd"
## Civic and harbour buildings: furnace, warehouse, harbour, temple, agora, bathhouse, gymnasium, shipwright, architects.


static func _furnace(b: Builder, roof: Color) -> void:
	_walls(b, Vector3(3.0, 1.2, 1.6), Vector3(-0.2, 0, -0.3), Color("cdb89a"))
	_gable(b, Vector3(3.0, 0.6, 1.6), Vector3(-0.2, 1.2, -0.3), roof, 0.12)
	_walls(b, Vector3(0.45, 2.2, 0.45), Vector3(1.0, 0, -0.6), HONEY)  # the chimney, soot-blackened at the top
	b.box(Vector3(0.47, 0.35, 0.47), Vector3(1.0, 1.9, -0.6), Color("3a3430"), 0.0, S.PLAIN)
	for i in 3:
		b.ball(0.12 + i * 0.05, Vector3(1.05 + i * 0.1, 2.35 + i * 0.25, -0.6 - i * 0.05), Color(0.78, 0.77, 0.74).lightened(i * 0.05), 0.8, 6, S.PLAIN)
	b.box(Vector3(0.6, 0.7, 0.05), Vector3(-0.2, 0, 0.51), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(0.5, 0.35, 0.06), Vector3(-0.2, 0, 0.52), Color("d9682a"), 0.0, S.PLAIN)  # the glow of the furnace mouth
	b.slab(Vector3(0.8, 0.1, 0.16), Transform3D(Basis(), Vector3(-0.2, 0.75, 0.52)), WOOD_DARK, S.PLAIN)  # lintel
	b.cyl(0.35, 0.5, Vector3(1.6, 0, 0.7), STONE, 0.25, 8, S.PLAIN)  # a crucible furnace in the yard
	b.cyl(0.2, 0.03, Vector3(1.6, 0.5, 0.7), Color("d9682a"), -1.0, 8, S.PLAIN)
	_woodpile(b, Vector3(-1.4, 0, 0.75), 3, 5)
	for i in 5:  # ore and ingots
		_rock(b, Transform3D(), Vector3(0.4 + (i % 3) * 0.18, 0.06, 0.85 + (i / 3) * 0.15), Vector3(0.16, 0.12, 0.14), roof.lightened(0.2), 130 + i)
	for i in 4:
		b.box(Vector3(0.2, 0.05, 0.08), Vector3(-0.85, 0.05 * (i / 2), 0.9 + (i % 2) * 0.1), Color("b8743a"), 0.0, S.PLAIN)
	_tool(b, Vector3(1.1, 0, 0.95), -0.25, Color("4a4a48"), Vector3(0.1, 0.04, 0.08))
	_cart(b, Vector3(2.0, 0, -0.1), 1.2)
	_tufts(b, [Vector3(-1.9, 0, 0.6), Vector3(2.2, 0, 0.9), Vector3(-1.6, 0, -1.2)])
	b.spot = Vector3(1.2, 0, 1.0)


static func _warehouse(b: Builder) -> void:
	b.box(Vector3(3.2, 1.3, 1.8), Vector3(-0.2, 0, -0.3), Color("c9a77a"))
	b.roof(Vector3(3.4, 0.8, 2.0), Vector3(-0.2, 1.3, -0.3), ROOF)
	b.box(Vector3(0.8, 0.9, 0.05), Vector3(-0.2, 0, 0.61), DOOR)
	for i in 4:
		b.box(Vector3(0.35, 0.35, 0.35), Vector3(0.8 + (i % 2) * 0.4, (i / 2) * 0.35, 0.9), WOOD)
	for i in 3:
		b.cyl(0.15, 0.45, Vector3(-1.4 + i * 0.35, 0, 0.95), Color("c27a4a"), 0.07, 6)
	b.spot = Vector3(0.2, 0, 1.1)


## The harbour, after references/game-feel.jpg: a limestone stoa (storehall behind a row of columns, tiled
## roof) on a flagstone quay, amphorae stacked in rows, sacks and crates, a wooden crane, mooring stones,
## an olive tree and a cypress. Front (+z) is the quay; the stone pier to the ships is added by the game
## (pier()), pointing at the water wherever it is.
static func _harbour(b: Builder) -> void:
	b.box(Vector3(5.6, 0.18, 2.9), Vector3(0, -0.06, 0), HONEY, 0.0, S.STONE)  # quay platform
	b.box(Vector3(5.5, 0.03, 2.8), Vector3(0, 0.12, 0), Color("e6dcc4"), 0.0, S.FLAGS)
	var y := 0.15
	# the stoa: back wall, colonnade, entablature, roof
	_walls(b, Vector3(4.2, 1.25, 0.8), Vector3(-0.4, y, -0.85), HONEY)
	for x in [-1.6, -0.4, 0.8]:
		b.box(Vector3(0.5, 0.75, 0.04), Vector3(x, y, -0.43), INTERIOR)  # dark doorways into the hall
	b.box(Vector3(4.4, 0.08, 1.5), Vector3(-0.4, y, -0.55), Color("d9ccb1"), 0.0, S.STONE)  # steps
	b.columns(Vector3(-2.35, y + 0.08, 0.05), Vector3(1.55, y + 0.08, 0.05), 7, 1.1, Color("eee6d4"), 0.08)
	b.box(Vector3(4.4, 0.2, 1.45), Vector3(-0.4, y + 1.2, -0.55), Color("e8dcc4"), 0.0, S.STONE)  # architrave
	b.box(Vector3(4.45, 0.05, 1.5), Vector3(-0.4, y + 1.33, -0.55), ROOF_DARK, 0.0, S.PLAIN)  # painted frieze
	_gable(b, Vector3(4.3, 0.55, 1.45), Vector3(-0.4, y + 1.4, -0.55), ROOF, 0.12)
	# a small office tower at the end, whitewashed
	_walls(b, Vector3(0.9, 1.7, 0.9), Vector3(2.15, y, -0.75), WALL)
	_gable(b, Vector3(0.9, 0.4, 0.9), Vector3(2.15, y + 1.7, -0.75), ROOF, 0.08)
	_door(b, Vector3(2.15, y, -0.29), 0.0, SHUTTERS[0])
	# goods on the quay
	for i in 9:
		_amphora(b, Vector3(-2.3 + (i % 5) * 0.24, y, 0.55 + (i / 5) * 0.26), 1.1)
	for i in 4:
		b.box(Vector3(0.34, 0.3, 0.34), Vector3(0.2 + (i % 2) * 0.38, y + (i / 2) * 0.3, 0.75), WOOD, 0.3 * (i % 2), S.BOARDS)
	for i in 3:
		b.ball(0.17, Vector3(-0.8 + i * 0.3, y + 0.12, 0.85), Color("d8c79a"), 0.75, 7, S.PLAIN)  # grain sacks
	# the crane: a mast with a jib and a net of goods hanging from it
	b.box(Vector3(0.12, 2.1, 0.12), Vector3(1.5, y, 0.95), WOOD, 0.0, S.PLANKS)
	b.slab(Vector3(0.08, 0.08, 1.4), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(1.5, y + 2.05, 1.45)), WOOD, S.PLANKS)
	b.box(Vector3(0.015, 0.7, 0.015), Vector3(1.5, y + 1.55, 2.0), Color("d8c79a"))
	b.ball(0.16, Vector3(1.5, y + 1.45, 2.0), Color("b5935a"), 0.9, 6, S.PLAIN)
	for x in [-2.5, -0.9, 0.9, 2.5]:  # mooring stones at the quay edge
		b.cyl(0.07, 0.22, Vector3(x, y, 1.32), STONE, 0.06, 6)
	_low_wall(b, Vector3(-2.75, y, -1.3), Vector3(-2.75, y, 0.2))
	_tree(b, Vector3(2.4, y, 0.55), 0.8, OLIVE_LEAF, C.OLIVE, 5)
	b.cyl(0.3, 0.12, Vector3(2.4, y, 0.55), RUBBLE, -1, 8)
	_cypress(b, Vector3(-2.55, y, -1.25), 1.9)
	_pot(b, Vector3(1.75, y, -0.2), FLOWERS[0])
	b.spot = Vector3(-0.3, y, 0.55)


static func _temple(b: Builder) -> void:
	b.box(Vector3(5.6, 0.25, 2.6), Vector3(0, 0, 0), Color("ddd7c9"), 0.0, S.STONE)  # stylobate
	b.box(Vector3(5.4, 0.15, 2.4), Vector3(0, 0.25, 0), MARBLE)
	for i in 3:  # steps up to the door
		b.box(Vector3(1.4, 0.13, 0.25), Vector3(0, i * 0.13, 1.42 - i * 0.12), Color("e2dccf"), 0.0, S.PLAIN)
	_walls(b, Vector3(4.2, 1.6, 1.3), Vector3(0, 0.4, 0), Color("ebe5d8"))  # cella, its stucco weathered
	b.box(Vector3(0.7, 1.1, 0.05), Vector3(0, 0.4, 0.66), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(0.9, 0.12, 0.12), Vector3(0, 1.5, 0.66), MARBLE, 0.0, S.PLAIN)
	for z in [-1.0, 1.0]:
		b.columns(Vector3(-2.5, 0.4, z), Vector3(2.5, 0.4, z), 8, 1.7)
	b.box(Vector3(5.4, 0.3, 2.4), Vector3(0, 2.1, 0), MARBLE)
	for i in 12:  # triglyphs along the frieze
		for z in [-1.21, 1.21]:
			b.box(Vector3(0.12, 0.2, 0.02), Vector3(-2.45 + i * 0.445, 2.15, z), Color("8a8478"), 0.0, S.PLAIN)
	_gable(b, Vector3(5.4, 0.7, 2.4), Vector3(0, 2.4, 0), ROOF, 0.1)
	b.ball(0.22, Vector3(0, 0.4, 1.9), Color("8a7a6a"), 0.5, 8, S.PLAIN)  # an altar stone with a fire
	b.box(Vector3(0.5, 0.35, 0.35), Vector3(0, 0.0, 1.9), Color("d9cfae"), 0.0, S.PLAIN)
	b.ball(0.1, Vector3(0, 0.42, 1.9), Color("e8a040"), 1.2, 5, S.PLAIN)
	for x in [-2.2, 2.3]:
		_amphora(b, Vector3(x, 0.4, 1.0), 1.1)
	for i in 6:  # moss and grass in the joints of the stylobate
		_rock(b, Transform3D(), Vector3(-2.6 + i * 1.05, 0.02, 1.32 * (1 if i % 2 else -1)), Vector3(0.25, 0.06, 0.1), MOSS.darkened(0.1), 140 + i)
	_cypress(b, Vector3(-2.9, 0, -1.4), 1.9)
	_cypress(b, Vector3(2.9, 0, -1.3), 1.6)
	_tufts(b, [Vector3(-2.9, 0, 1.3), Vector3(2.9, 0, 1.4), Vector3(1.2, 0, 1.45)])
	b.spot = Vector3(0.0, 0.4, 1.5)


static func _agora(b: Builder) -> void:
	var awnings := [ROOF, Color("5f7fa8"), Color("6d8a3a"), Color("c9a03a")]
	for i in 4:
		var x := -1.8 + i * 1.2
		b.box(Vector3(0.05, 0.9, 0.05), Vector3(x - 0.4, 0, 0.2), WOOD, 0.0, S.PLAIN)
		b.box(Vector3(0.05, 0.9, 0.05), Vector3(x + 0.4, 0, 0.2), WOOD, 0.0, S.PLAIN)
		b.slab(Vector3(0.95, 0.04, 0.85), Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(x, 0.92, -0.05)), awnings[i], S.PLAIN)  # cloth awning
		for k in 4:  # its scalloped edge
			b.box(Vector3(0.2, 0.08, 0.02), Vector3(x - 0.33 + k * 0.22, 0.84, 0.37), awnings[i].darkened(0.1), 0.0, S.PLAIN)
		b.box(Vector3(0.8, 0.4, 0.4), Vector3(x, 0, -0.1), Color("c9a77a"), 0.0, S.PLAIN)  # the counter
		match i:  # the stall's wares
			0:
				for k in 3:
					_amphora(b, Vector3(x - 0.25 + k * 0.25, 0.4, -0.1), 0.6)
			1:
				for k in 3:
					b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - 0.05, 0.46 + k * 0.05, -0.2 + k * 0.1)), [Color("5f7fa8"), Color("ebe3cc"), Color("8e3b6e")][k], S.PLAIN)
			2:
				for k in 3:
					_basket(b, Vector3(x - 0.25 + k * 0.25, 0.4, -0.1))
			3:
				for k in 5:
					b.ball(0.06, Vector3(x - 0.25 + k * 0.12, 0.45, -0.1), Color("c98a4a"), 0.6, 6, S.PLAIN)
		_crate(b, Vector3(x + 0.25, 0, 0.45), i * 0.3)
		_sack(b, Vector3(x - 0.3, 0, 0.5))
	b.cyl(0.5, 0.25, Vector3(0, 0, 1.0), Color("ddd7c9"), -1, 12, S.PLAIN)  # fountain basin
	b.cyl(0.42, 0.02, Vector3(0, 0.25, 1.0), Color("5aa0c8"), -1, 12, S.PLAIN)
	b.cyl(0.08, 0.6, Vector3(0, 0, 1.0), MARBLE, 0.06, 8, S.PLAIN)
	b.cyl(0.18, 0.08, Vector3(0, 0.6, 1.0), MARBLE, 0.12, 8, S.PLAIN)
	for i in 6:
		_rock(b, Transform3D(), Vector3(cos(i) * 0.5, 0.03, 1.0 + sin(i) * 0.5), Vector3(0.14, 0.05, 0.1), MOSS.darkened(0.05), 150 + i)
	_olive_tree(b, Vector3(-2.3, 0, 1.0), 0.9)
	_pot(b, Vector3(1.5, 0, 1.1), FLOWERS[0])
	_pot(b, Vector3(1.75, 0, 1.0), FLOWERS[3])
	b.spot = Vector3(0.6, 0, 0.8)


static func _bathhouse(b: Builder) -> void:
	_walls(b, Vector3(5.6, 1.3, 2.4), Vector3(0, 0, -0.2), Color("ebe5d8"))
	b.ball(1.0, Vector3(0, 1.3, -0.2), Color("d8d2c6"), 0.7, 12, S.PLASTER)  # dome
	b.cyl(0.18, 0.15, Vector3(0, 1.98, -0.2), Color("c8c2b6"), 0.14, 8, S.PLAIN)  # its lantern
	for i in 5:
		_rock(b, Transform3D(), Vector3(cos(i * 1.3) * 0.75, 1.55, -0.2 + sin(i * 1.3) * 0.75), Vector3(0.2, 0.04, 0.14), MOSS.lightened(i * 0.03), 160 + i)
	b.columns(Vector3(-2.6, 0, 1.15), Vector3(2.6, 0, 1.15), 7, 1.3)
	b.box(Vector3(5.6, 0.2, 0.4), Vector3(0, 1.3, 1.1), Color("ddd7c9"))
	b.slab(Vector3(5.7, 0.05, 0.5), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 1.55, 1.05)), ROOF, S.TILES)
	b.box(Vector3(1.6, 0.12, 0.8), Vector3(-1.6, 0, 1.4), Color("ddd7c9"), 0.0, S.PLAIN)  # pool and its kerb
	b.box(Vector3(1.45, 0.02, 0.65), Vector3(-1.6, 0.12, 1.4), Color("4aa0c8"), 0.0, S.PLAIN)
	for i in 3:  # oil jars, towels drying
		_amphora(b, Vector3(0.6 + i * 0.25, 0, 1.5), 0.8)
	_laundry(b, Vector3(1.6, 0, 1.55), Vector3(2.6, 0, 1.55))
	_woodpile(b, Vector3(2.4, 0, -1.55), 3, 5)  # wood for the furnace under the hot room
	b.spot = Vector3(0.6, 0, 1.4)


static func _gymnasium(b: Builder) -> void:
	b.box(Vector3(6.0, 0.15, 2.4), Vector3(0, 0, -0.1), Color("d9c9a0"))  # sand court
	_walls(b, Vector3(6.0, 1.5, 0.2), Vector3(0, 0, -1.4), Color("ebe5d8"))  # the back wall of the colonnade
	b.columns(Vector3(-2.8, 0, -1.1), Vector3(2.8, 0, -1.1), 9, 1.5)
	b.box(Vector3(6.0, 0.25, 0.6), Vector3(0, 1.5, -1.2), MARBLE)
	_gable(b, Vector3(6.0, 0.35, 0.6), Vector3(0, 1.75, -1.2), ROOF, 0.1)
	b.box(Vector3(0.5, 0.4, 0.5), Vector3(2.2, 0, 0.6), MARBLE)
	b.cyl(0.13, 0.9, Vector3(2.2, 0.4, 0.6), MARBLE, 0.1, 6)  # statue of an athlete
	b.ball(0.13, Vector3(2.2, 1.4, 0.6), MARBLE)
	for i in 3:  # a discus, jumping weights, a javelin rack
		b.cyl(0.08, 0.02, Vector3(-1.5 + i * 0.3, 0.16, 0.5), Color("8a7a5a"), -1.0, 8, S.PLAIN)
	for i in 4:
		b.slab(Vector3(0.02, 1.1, 0.02), Transform3D(Basis(Vector3.FORWARD, 0.15), Vector3(-2.5 + i * 0.08, 0.55, -0.75)), WOOD, S.PLAIN)
	for i in 4:  # benches and oil jars along the wall
		b.box(Vector3(0.6, 0.2, 0.2), Vector3(-2.2 + i * 1.3, 0.15, -0.95), Color("d9cfae"), 0.0, S.PLAIN)
		_amphora(b, Vector3(-1.75 + i * 1.3, 0.15, -0.95), 0.7)
	for i in 6:  # footprints raked in the sand
		b.box(Vector3(0.5, 0.005, 0.03), Vector3(-1.2 + (i % 3) * 0.5, 0.15, 0.0 + (i / 3) * 0.3), Color("cdbc92"), 0.3, S.PLAIN)
	_cypress(b, Vector3(-3.1, 0, 0.9), 1.7)
	_tufts(b, [Vector3(-3.0, 0, 1.2), Vector3(3.0, 0, 1.1), Vector3(3.0, 0, -0.5)])
	b.spot = Vector3(-0.5, 0.15, 0.4)


static func _shipwright(b: Builder) -> void:
	_walls(b, Vector3(1.6, 1.1, 1.4), Vector3(-1.5, 0, -0.3), MUD)
	_gable(b, Vector3(1.6, 0.5, 1.4), Vector3(-1.5, 1.1, -0.3), ROOF, 0.12)
	b.box(Vector3(0.36, 0.6, 0.05), Vector3(-1.5, 0, 0.42), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.55, 0.09, 0.12), Vector3(-1.5, 0.62, 0.44), WOOD_DARK, 0.0, S.PLAIN)
	for x in [-0.4, 2.2]:
		b.box(Vector3(0.1, 1.6, 0.1), Vector3(x, 0, -0.2), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(2.8, 0.1, 0.1), Vector3(0.9, 1.6, -0.2), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(0.015, 0.9, 0.015), Vector3(0.9, 0.7, -0.2), Color("d8c79a"), 0.0, S.PLAIN)  # a rope down to the hull
	for i in 5:  # the slipway's sleepers
		b.box(Vector3(0.12, 0.08, 0.9), Vector3(-0.2 + i * 0.55, 0, 0.3), WOOD_DARK, 0.0, S.PLAIN)
	_hull(b, Vector3(0.9, 0.15, 0.3), 2.4)  # trireme on the slip
	for i in 4:  # its ribs, not yet planked at the stern
		b.slab(Vector3(0.04, 0.4, 0.7), Transform3D(Basis(), Vector3(-0.15 + i * 0.12, 0.5, 0.3)), Color("9a7048"), S.PLAIN)
	for i in 4:  # planks stacked to season
		b.box(Vector3(1.0, 0.04, 0.12), Vector3(-1.3, i * 0.045, 0.9 + (i % 2) * 0.02), Color("a07850").lightened(i * 0.04), 0.0, S.PLAIN)
	_woodpile(b, Vector3(2.4, 0, 0.9), 2, 4)
	_tub(b, Vector3(-0.5, 0, 1.0), 0.15, Color("2a2420"))  # pitch
	_tool(b, Vector3(1.9, 0, 1.1), -0.3, Color("6a6a68"), Vector3(0.1, 0.07, 0.03))
	_tufts(b, [Vector3(-2.3, 0, 0.8), Vector3(2.6, 0, -0.6)])
	b.spot = Vector3(0.6, 0, 1.0)


static func _hull(b: Builder, pos: Vector3, length: float) -> void:
	b.box(Vector3(length, 0.3, 0.6), pos, Color("6e4a2e"), 0.0, S.PLAIN)
	b.box(Vector3(length * 0.9, 0.12, 0.66), pos + Vector3(0, 0.3, 0), Color("8a6040"), 0.0, S.PLAIN)
	b.box(Vector3(length * 0.95, 0.04, 0.62), pos + Vector3(0, 0.12, 0), Color("c9b48a"), 0.0, S.PLAIN)  # a painted band
	for i in 2:  # eyes on the bow
		b.ball(0.05, pos + Vector3(length * 0.42, 0.18, (i - 0.5) * 0.62), MARBLE, 1.0, 5, S.PLAIN)
	b.box(Vector3(0.4, 0.2, 0.3), pos + Vector3(length * 0.55, 0.05, 0), Color("8a7f6a"), 0.0, S.PLAIN)  # ram


static func _architects(b: Builder) -> void:
	_walls(b, Vector3(3.2, 1.4, 1.6), Vector3(-0.2, 0, -0.4), WALL)
	_gable(b, Vector3(3.2, 0.6, 1.6), Vector3(-0.2, 1.4, -0.4), ROOF, 0.12)
	b.columns(Vector3(-1.6, 0, 0.6), Vector3(1.2, 0, 0.6), 5, 1.4)
	b.box(Vector3(3.2, 0.12, 0.6), Vector3(-0.2, 1.4, 0.45), ROOF_DARK)
	b.box(Vector3(0.45, 0.9, 0.05), Vector3(-0.2, 0, 0.41), WOOD_DARK, 0.0, S.PLAIN)
	for x in [-1.1, 0.7]:
		b.box(Vector3(0.3, 0.35, 0.05), Vector3(x, 0.5, 0.41), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(0.6, 0.5, 0.4), Vector3(1.6, 0, 0.8), WOOD, 0.0, S.PLAIN)  # drawing table
	b.box(Vector3(0.5, 0.02, 0.35), Vector3(1.6, 0.5, 0.8), Color("e9d9b0"), 0.0, S.PLAIN)
	for i in 3:  # a column drum, a capital and a block waiting for the masons
		b.cyl(0.18, 0.3, Vector3(-1.9 + i * 0.5, 0, 1.0), MARBLE, 0.18, 10, S.PLAIN)
	b.box(Vector3(0.45, 0.12, 0.45), Vector3(-0.9, 0, 1.1), MARBLE, 0.3, S.PLAIN)
	_rock(b, Transform3D(), Vector3(0.6, 0.12, 1.1), Vector3(0.4, 0.24, 0.3), Color("d9cfae"), 170)
	for i in 3:  # scroll racks
		b.add(_log_short(), Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.5, 0.6, 0.5)), Vector3(1.6, 0.55 + i * 0.03, 0.7 + i * 0.06)), Color("e9d9b0"), S.PLAIN)
	_pot(b, Vector3(-1.9, 0, 0.3), FLOWERS[1])
	_tufts(b, [Vector3(-2.0, 0, -1.3), Vector3(1.9, 0, -1.3)])
	b.spot = Vector3(1.6, 0, 1.25)
