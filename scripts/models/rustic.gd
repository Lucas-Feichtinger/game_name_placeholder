extends "res://scripts/models/kit.gd"
## Rustic workshops and farms: olive farm, fishery, logging camp, mule mill, vine farm, bakery, storehouse, grain farm, weaver, potter.


# --- the rustic kit: every small building is a cottage, a lean-to and a yard on its four hexes ---------
# The diamond of four hexes: back (0, -1.5), left (-0.87, 0), right (0.87, 0), front (0, 1.5).

const YARD := Vector3(0, 0, 1.35)  # the middle of the front hex


# --- farms ---------------------------------------------------------------------------------------

# --- by the water ----------------------------------------------------------------------------------

# --- buildings with a form of their own -----------------------------------------------------------
# Each says what it is at a glance; they share the rustic detail kit (_mud_face, _old_roof, _rock, props).

# --- logging camp ---------------------------------------------------------------------------------

# --- mule mill --------------------------------------------------------------------------------------

# --- grape farm (after references/grape-farm.jpg) ---------------------------------------------------

## A tall two-storey stone farmhouse with a steep mossy roof and chimney, a long low wing with a plank awning, an
## arched door with a vine over it; vine rows on posts on the right hex; the treading vat, crates of grapes and
## barrels in the yard; a low stone wall with flowers.
static func _vinefarm(b: Builder) -> void:
	var tower := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.1, 0, -1.15))
	_block(b, tower, 0.85, 0.8, 1.45, 41, Color("dccbae"))
	_fb(b, tower, Vector3(0.89, 0.16, 0.84), Vector3(0, 0.08, 0), Color("a8977a"), S.PLASTER)
	for x in [-0.425, 0.425]:
		for z in [-0.4, 0.4]:
			_quoins(b, tower, x, z, 1.45)
	_old_roof(b, tower, 0.85, 0.8, 1.45, 0.55)
	_fb(b, tower, Vector3(0.16, 0.4, 0.16), Vector3(0.25, 1.95, -0.1), Color("c8b898"), S.PLASTER)  # chimney
	_fb(b, tower, Vector3(0.2, 0.05, 0.2), Vector3(0.25, 2.16, -0.1), Color("b0583a"))
	_win(b, tower, Vector3(-0.15, 1.05, 0.42), Color("5f7f6a"))
	_win(b, tower, Vector3(0.22, 1.05, 0.42), Color("5f7f6a"))
	_arch_door(b, tower, Vector3(0.05, 0, 0.42), 0.32, 0.62)
	b.cyl(0.08, 0.02, tower * Vector3(0.05, 0.82, 0.43), Color("c8bca2"), -1.0, 10, S.PLAIN)  # a carved roundel over it
	for i in 5:  # the vine over the door
		b.card(tower * Vector3(-0.3 + i * 0.12, 0.72 + (i % 2) * 0.1, 0.46), Vector2(0.24, 0.22), LEAF if i % 2 else LEAF_DARK, C.VINE, tower.basis * Vector3(0, 0.3, 1))
	var wing := Transform3D(Basis(Vector3.UP, 0.5 + PI / 2), Vector3(-0.75, 0, -0.15))
	_block(b, wing, 1.25, 0.75, 0.78, 43, Color("dccbae"))
	_fb(b, wing, Vector3(1.29, 0.14, 0.79), Vector3(0, 0.07, 0), Color("a8977a"), S.PLASTER)
	_old_roof(b, wing, 1.25, 0.75, 0.78, 0.38)
	_fb(b, wing, Vector3(0.36, 0.55, 0.04), Vector3(0.2, 0.28, 0.39), WOOD_DARK)  # a barn door, half open
	b.slab(Vector3(0.18, 0.55, 0.03), Transform3D(wing.basis * Basis(Vector3.UP, -0.9), wing * Vector3(0.45, 0.28, 0.46)), WOOD, S.PLAIN)
	var aw := wing * Transform3D(Basis(), Vector3(-0.35, 0, 0.62))  # a plank awning on two posts
	for x in [-0.25, 0.25]:
		_fb(b, aw, Vector3(0.05, 0.6, 0.05), Vector3(x, 0.3, 0.18), WOOD)
	b.slab(Vector3(0.7, 0.04, 0.5), Transform3D(aw.basis * Basis(Vector3.RIGHT, 0.3), aw * Vector3(0, 0.64, 0.0)), Color("8a6a48"), S.PLAIN)
	for i in 6:
		_fb(b, aw, Vector3(0.01, 0.045, 0.5), Vector3(-0.3 + i * 0.12, 0.66, 0.0), Color("6a4e34"))
	for i in 2:
		_olive_barrel(b, aw * Vector3(-0.1 + i * 0.22, 0, 0.1), 0.9)
	# vine rows on the right hex
	for row in 3:
		var z0 := -0.45 + row * 0.35
		for k in 4:
			var p := Vector3(0.55 + k * 0.22, 0, z0 + k * 0.06)
			_fb(b, Transform3D(), Vector3(0.035, 0.5, 0.035), p + Vector3(0, 0.25, 0), BARK)
			b.card(p + Vector3(0.05, 0.36, 0), Vector2(0.3, 0.28), LEAF if (k + row) % 2 else LEAF_DARK, C.VINE, Vector3(0, 0.5, 1))
			for g in 2:
				b.ball(0.035, p + Vector3(0.06 + g * 0.05, 0.24, 0.05), Color("4a3a6a"), 1.3, 5, S.PLAIN)
		b.slab(Vector3(0.75, 0.012, 0.012), Transform3D(Basis(Vector3.UP, -0.27), Vector3(0.88, 0.46, z0 + 0.09)), Color("c9b48a"), S.PLAIN)  # the wire
	# the yard: treading vat, crates of grapes, barrels
	var vat := Vector3(-0.3, 0, 1.25)
	_tub(b, vat, 0.38, Color("4a3a6a"))
	for i in 2:
		b.slab(Vector3(0.82, 0.05, 0.06), Transform3D(Basis(Vector3.UP, 0.4 + i * 0.5), vat + Vector3(0, 0.26, 0)), WOOD_DARK, S.PLAIN)
	for i in 12:
		b.ball(0.04, vat + Vector3(cos(i) * 0.25 * _r(i, 220), 0.24, sin(i) * 0.25 * _r(i, 221)), Color("5b3a6a"), 1.0, 4, S.PLAIN)
	for i in 3:
		var p := Vector3(0.25 + i * 0.25, 0, 0.95 + (i % 2) * 0.2)
		_crate(b, p, 0.3 * i)
		for g in 4:
			b.ball(0.04, p + Vector3(-0.07 + (g % 2) * 0.14, 0.26, -0.07 + (g / 2) * 0.14), Color("5b3a6a"), 1.0, 4, S.PLAIN)
	_olive_barrel(b, Vector3(0.35, 0, 1.6), 1.0)
	b.slab(Vector3(0.025, 0.6, 0.025), Transform3D(Basis(Vector3.FORWARD, -0.3), Vector3(0.6, 0.28, 1.45)), WOOD, S.PLAIN)  # a shovel
	# a low stone wall with a planter of flowers along the left edge of the yard
	for i in 5:
		_rock(b, Transform3D(), Vector3(-0.85 + i * 0.1, 0.1, 1.55 + i * 0.12), Vector3(0.2, 0.2, 0.16), _rock_tone(i), 225 + i)
	for i in 3:
		b.card(Vector3(-0.75 + i * 0.12, 0.3, 1.6 + i * 0.13), Vector2(0.24, 0.2), FLOWERS[2], C.BLOOM, Vector3.UP)
	_tree(b, Vector3(0.65, 0, -1.25), 0.9, LEAF_DARK, C.LEAF, 8)
	_tufts(b, [Vector3(0.95, 0, 0.7), Vector3(-0.9, 0, 0.7), Vector3(0.2, 0, 1.95)])
	b.spot = Vector3(-0.05, 0, 0.75)


# --- bakery (after references/bakery.jpg) -----------------------------------------------------------

# --- warehouse (after references/warehouse.jpg, warehouse1.jpg) -------------------------------------

# --- grain farm (after references/farm-wheat.jpg) ---------------------------------------------------

# --- weaver -----------------------------------------------------------------------------------------

# --- potter -----------------------------------------------------------------------------------------
