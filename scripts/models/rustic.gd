extends "res://scripts/models/kit.gd"
## Rustic workshops and farms: olive farm, fishery, logging camp, mule mill, vine farm, bakery, storehouse, grain farm, weaver, potter.


# --- the rustic kit: every small building is a cottage, a lean-to and a yard on its four hexes ---------
# The diamond of four hexes: back (0, -1.5), left (-0.87, 0), right (0.87, 0), front (0, 1.5).

## The main building across the back and left hexes, its front (+z) to the yard.
static func _main() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 3), Vector3(-0.5, 0, -0.8))


## The lean-to on the right hex, turned like the main building.
static func _side() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 3), Vector3(0.95, 0, 0.0))


const YARD := Vector3(0, 0, 1.35)  # the middle of the front hex


## The usual homestead: cottage on the back and left hexes, lean-to on the right hex.
static func _homestead(b: Builder, s: int, wall := MUD, shutter := Color("6f8590"), thatch := false) -> void:
	_cottage(b, _main(), 1.95, 1.1, 0.92, 0.5, s, wall, shutter, thatch)
	_lean_to(b, _side(), 0.95, 0.75, 0.62, s + 9, wall, thatch)


## A point under the lean-to (x across, z from back to front, in the shed's frame).
static func _in_shed(x: float, z: float, y := 0.0) -> Vector3:
	return _side() * Vector3(x, y, z)


# --- farms ---------------------------------------------------------------------------------------

## The olive farm (see _homestead): shed with tools, jars and a sack; yard with a stone olive crusher
## (trapetum), barrels and baskets of olives, a hoe and an old olive tree.
static func _olivefarm(b: Builder) -> void:
	_homestead(b, 0)
	for i in 3:
		_amphora(b, _in_shed(-0.3 + i * 0.2, -0.2), 0.9)
	_sack(b, _in_shed(0.3, -0.15))
	_shed_tools(b)
	var crusher := YARD + Vector3(0.25, 0, -0.15)  # trapetum: a round stone basin and a millstone on a beam
	b.cyl(0.34, 0.2, crusher, Color("c8bca2"), 0.32, 10, S.PLAIN)
	b.cyl(0.28, 0.02, crusher + Vector3(0, 0.2, 0), Color("5a4a3a"), -1.0, 10, S.PLAIN)
	b.add(_wheel_stone(), Transform3D(Basis(Vector3.BACK, PI / 2), crusher + Vector3(0.12, 0.33, 0)), Color("bdb59c"), S.PLAIN)
	b.box(Vector3(0.8, 0.05, 0.05), crusher + Vector3(0, 0.31, 0), WOOD_DARK, 0.0, S.PLAIN)
	_olive_barrel(b, YARD + Vector3(-0.35, 0, 0.1), 1.0)
	_olive_barrel(b, YARD + Vector3(-0.55, 0, -0.15), 0.85)
	for p in [YARD + Vector3(-0.15, 0, 0.35), YARD + Vector3(0.45, 0, 0.3), YARD + Vector3(-0.6, 0, 0.3)]:
		_basket(b, p)
	b.slab(Vector3(0.025, 0.75, 0.025), Transform3D(Basis(Vector3.FORWARD, -0.35), YARD + Vector3(-0.1, 0.34, 0.12)), WOOD, S.PLAIN)  # hoe against the barrel
	b.box(Vector3(0.03, 0.1, 0.12), YARD + Vector3(0.03, 0.02, 0.12), Color("7a7670"), 0.0, S.PLAIN)
	_olive_tree(b, Vector3(-0.95, 0, 0.75), 0.9)
	_tufts(b, [YARD + Vector3(0.7, 0, 0.0), YARD + Vector3(-0.8, 0, -0.3), Vector3(0.9, 0, -0.9)])
	b.spot = YARD + Vector3(-0.1, 0, -0.35)


## Hoe, rake and sickle hung on the back wall of the lean-to, a hoe leaning on its post.
static func _shed_tools(b: Builder) -> void:
	var f := _side()
	for i in 3:
		var tx := -0.3 + i * 0.3
		b.slab(Vector3(0.025, 0.5, 0.025), Transform3D(f.basis, f * Vector3(tx, 0.4, -0.29)), WOOD, S.PLAIN)
		b.slab(Vector3([0.14, 0.2, 0.12][i], 0.04, 0.03), Transform3D(f.basis, f * Vector3(tx, [0.64, 0.66, 0.6][i], -0.27)), Color("7a7670"), S.PLAIN)
	b.slab(Vector3(0.025, 0.72, 0.025), Transform3D(f.basis * Basis(Vector3.RIGHT, 0.3), f * Vector3(0.415, 0.33, 0.475)), WOOD, S.PLAIN)
	b.slab(Vector3(0.12, 0.03, 0.09), Transform3D(f.basis, f * Vector3(0.415, 0.02, 0.6)), Color("7a7670"), S.PLAIN)














# --- by the water ----------------------------------------------------------------------------------

## Fishery / murex hut: nets hung under the lean-to, an upturned boat, oars, drying racks of fish (or vats of
## purple and heaps of shells for the murex dyers), baskets.
## The fishery: a whitewashed cottage on its two shore hexes, nets drying on poles and fish on a rack beside it,
## and a plank jetty on piles out over its two water hexes, with baskets, a bollard and rope (the boat moored
## at its end is added by the game at sea level).
static func _fisher(b: Builder) -> void:
	_cottage(b, _main(), 1.95, 1.1, 0.92, 0.5, 4, LIME, Color("6d7f8c"))
	var j := Transform3D(Basis(Vector3.UP, 0.52), Vector3(0.22, 0, 0.42))  # the jetty, from the door out to sea
	_fb(b, j, Vector3(0.45, 0.05, 1.7), Vector3(0, 0.08, 0), Color("9a7650"))
	for k in 6:
		_fb(b, j, Vector3(0.46, 0.01, 0.02), Vector3(0, 0.105, -0.7 + k * 0.28), Color("6e4a2e"))  # plank seams
	for z in [-0.55, 0.15, 0.8]:
		for x in [-0.2, 0.2]:
			b.cyl(0.04, 2.1, j * Vector3(x, -2.0, z), WOOD_DARK, 0.04, 6, S.PLAIN)  # piles, down into the sea
	b.cyl(0.05, 0.14, j * Vector3(0.17, 0.1, 0.75), WOOD_DARK, 0.06, 6, S.PLAIN)  # bollard and its rope
	b.ball(0.06, j * Vector3(0.05, 0.12, 0.6), Color("b8a070"), 0.4, 6, S.PLAIN)
	for i in 2:
		_basket(b, j * Vector3(-0.1, 0.1, 0.1 + i * 0.25))
	for i in 3:  # the catch in a basket
		b.ball(0.035, j * Vector3(-0.1 + i * 0.03, 0.27, 0.1), Color("9aa3a8"), 1.6, 4, S.PLAIN)
	for x in [-1.25, -0.6]:  # nets drying on poles by the cottage
		b.box(Vector3(0.04, 0.6, 0.04), Vector3(x, 0, 0.55), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(0.7, 0.03, 0.03), Vector3(-0.92, 0.58, 0.55), WOOD, 0.0, S.PLAIN)
	for i in 3:
		b.slab(Vector3(0.2, 0.42, 0.01), Transform3D(Basis(Vector3.UP, 0.15 * i), Vector3(-1.12 + i * 0.2, 0.37, 0.55)), Color("8a8a78").darkened(i * 0.05), S.PLAIN)
	for x in [0.25, 0.75]:  # fish drying on a rack behind
		b.box(Vector3(0.04, 0.45, 0.04), Vector3(x, 0, -1.35), WOOD, 0.0, S.PLAIN)
	b.box(Vector3(0.56, 0.03, 0.03), Vector3(0.5, 0.43, -1.35), WOOD, 0.0, S.PLAIN)
	for i in 4:
		b.box(Vector3(0.05, 0.15, 0.02), Vector3(0.32 + i * 0.12, 0.27, -1.35), Color("9aa3a8"), 0.0, S.PLAIN)
	b.spot = j * Vector3(0.05, 0.1, 0.35)  # on the jetty


# --- buildings with a form of their own -----------------------------------------------------------
# Each says what it is at a glance; they share the rustic detail kit (_mud_face, _old_roof, _rock, props).

## Outside stairs of stone up a wall: n steps rising toward +x in frame f from p, with a timber rail.
static func _out_stair(b: Builder, f: Transform3D, p: Vector3, n: int, step := 0.12) -> void:
	for i in n:
		_fb(b, f, Vector3(0.16, step * (i + 1), 0.32), p + Vector3(i * 0.15, step * (i + 1) * 0.5, 0), Color("c8bca2").darkened((i % 3) * 0.04), S.PLAIN)
	for i in 3:
		_fb(b, f, Vector3(0.03, 0.35, 0.03), p + Vector3(i * n * 0.07, step * (i * n / 2.0 + 1) + 0.17, 0.15), WOOD_DARK)
	var run := Vector3(n * 0.15, n * step, 0)
	b.slab(Vector3(run.length(), 0.03, 0.03), Transform3D(f.basis * Basis(Vector3.BACK, atan2(run.y, run.x)), f * (p + run * 0.5 + Vector3(0, 0.38, 0.15))), WOOD, S.PLAIN)


# --- logging camp ---------------------------------------------------------------------------------

## The logging camp: a canvas tent with a fire, a long stack of logs held by stakes, and a saw bench where trunks
## are cut up with a two-man saw; trunks waiting, a chopping block with an axe, chips, stumps and a cart.
static func _lumberjack(b: Builder) -> void:
	# the tent, on the back hex
	var t := Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.1, 0, -1.2))
	var canvas := Color("d9cdb0")
	for side in [-1, 1]:
		b.slab(Vector3(0.9, 0.03, 0.62), Transform3D(t.basis * Basis(Vector3.RIGHT, side * 0.85), t * Vector3(0, 0.3, side * 0.21)), canvas.darkened(0.08 if side > 0 else 0.0), S.PLAIN)
	b.add(_tent_end(), Transform3D(t.basis * Basis(Vector3.UP, PI / 2), t * Vector3(-0.45, 0.0, 0)), canvas.darkened(0.04), S.PLAIN)
	b.add(_tent_end(), Transform3D(t.basis * Basis(Vector3.UP, PI / 2), t * Vector3(0.45, 0.0, 0)), INTERIOR, S.PLAIN)  # the open end, dark inside
	for x in [-0.5, 0.5]:
		_fb(b, t, Vector3(0.03, 0.66, 0.03), Vector3(x, 0.33, 0), WOOD_DARK)
	_fb(b, t, Vector3(1.1, 0.03, 0.03), Vector3(0, 0.64, 0), WOOD_DARK)  # ridge pole
	for i in 4:  # guy ropes to pegs
		var peg := Vector3((-0.4 + (i % 2) * 0.8), 0.02, (1 if i < 2 else -1) * 0.65)
		_fb(b, t, Vector3(0.03, 0.06, 0.03), peg, WOOD)
		var top := Vector3(peg.x, 0.45, peg.z * 0.4)
		var d := top - peg
		b.slab(Vector3(0.008, d.length(), 0.008), Transform3D(t.basis * Basis(Vector3.RIGHT, -atan2(d.z, d.y)), t * ((peg + top) * 0.5)), Color("c9b48a"), S.PLAIN)
	_fb(b, t, Vector3(0.5, 0.04, 0.3), Vector3(0.1, 0.02, 0), Color("7a5a3a"))  # a bedroll inside
	# the camp fire, ringed with stones, a pot on a tripod
	var fire := Vector3(0.75, 0, -0.75)
	for i in 7:
		_rock(b, Transform3D(), fire + Vector3(cos(i * 0.9) * 0.17, 0.03, sin(i * 0.9) * 0.17), Vector3(0.08, 0.06, 0.07), _rock_tone(i), 200 + i)
	b.cyl(0.1, 0.02, fire, Color("3a3028"), -1.0, 8, S.PLAIN)
	b.ball(0.05, fire + Vector3(0, 0.04, 0), Color("e8902a"), 1.4, 5, S.PLAIN)
	for a in 3:
		_limb(b, fire + Vector3(cos(a * TAU / 3), 0, sin(a * TAU / 3)) * 0.2, fire + Vector3(0, 0.42, 0), 0.012, 0.01, BARK)
	b.cyl(0.07, 0.1, fire + Vector3(0, 0.15, 0), Color("3a3a38"), 0.08, 8, S.PLAIN)
	_fb(b, Transform3D(), Vector3(0.4, 0.14, 0.14), fire + Vector3(-0.35, 0.07, 0.1), Color("8a6040"))  # a log to sit on
	# the stack of logs, on the left hex, held between stakes
	var pile := Transform3D(Basis(Vector3.UP, PI / 2 - 0.25), Vector3(-0.95, 0, 0.05))
	for r in 4:
		for c in 5 - r:
			var p := Vector3(0, 0.08 + r * 0.14, -0.3 + c * 0.15 + r * 0.075)
			b.add(_trunk(0.075, 1.15), Transform3D(pile.basis * Basis(Vector3.BACK, PI / 2), pile * p), Color("7a5a40").lightened(_r(r * 5 + c, 201) * 0.12), S.PLAIN)
			b.cyl(0.06, 0.01, pile * (p + Vector3(0.58, 0, 0)), Color("d8b888"), -1.0, 7, S.PLAIN)  # the cut ends
	for z in [-0.42, 0.42]:
		for x in [-0.45, 0.45]:
			_fb(b, pile, Vector3(0.04, 0.7, 0.04), Vector3(x, 0.35, z), BARK)
	# the saw bench, on the right hex: a trunk on two trestles, a two-man saw half through it
	var saw := Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.85, 0, 0.1))
	for x in [-0.35, 0.35]:
		for z in [-0.1, 0.1]:
			b.slab(Vector3(0.04, 0.45, 0.04), Transform3D(saw.basis * Basis(Vector3.RIGHT, z * 3.5), saw * Vector3(x, 0.2, z)), WOOD, S.PLAIN)
		_fb(b, saw, Vector3(0.06, 0.06, 0.28), Vector3(x, 0.4, 0), WOOD_DARK)
	b.add(_trunk(0.11, 1.3), Transform3D(saw.basis * Basis(Vector3.BACK, PI / 2), saw * Vector3(0.05, 0.53, 0)), Color("7a5a40"), S.PLAIN)
	_fb(b, saw, Vector3(0.02, 0.5, 0.012), Vector3(0.12, 0.5, 0.0), Color("9aa0a4"))  # the blade
	for y in [0.25, 0.76]:
		_fb(b, saw, Vector3(0.025, 0.025, 0.2), Vector3(0.12, y, 0), WOOD)  # its handles
	for i in 8:  # sawdust and chips under it
		b.ball(0.04, saw * Vector3(0.12 + (_r(i, 202) - 0.5) * 0.4, 0.0, (_r(i, 203) - 0.5) * 0.4), Color("d8b888"), 0.3, 5, S.PLAIN)
	for i in 4:  # cut rounds and split wood
		b.cyl(0.1, 0.12, saw * Vector3(-0.55 + i * 0.12, 0, 0.35 + (i % 2) * 0.1), Color("8a6040"), -1.0, 7, S.PLAIN)
	# trunks waiting on the front hex, bark on, branches lopped
	for i in 3:
		var y := 0.1 + (i / 2) * 0.17
		b.add(_trunk(0.1, 1.5), Transform3D(Basis(Vector3.UP, 0.15) * Basis(Vector3.BACK, PI / 2), Vector3(-0.15, y, 1.2 + (i % 2) * 0.22 + (i / 2) * 0.11)), BARK.lightened(0.05 * i), S.PLAIN)
		b.cyl(0.085, 0.01, Vector3(0.6, y, 1.08 + (i % 2) * 0.22 + (i / 2) * 0.11), Color("d8b888"), -1.0, 7, S.PLAIN)
	b.cyl(0.18, 0.25, Vector3(0.5, 0, 0.75), Color("a07850"), -1, 8, S.PLAIN)  # chopping block with an axe in it
	b.slab(Vector3(0.025, 0.45, 0.025), Transform3D(Basis(Vector3.BACK, 0.6), Vector3(0.6, 0.38, 0.75)), WOOD, S.PLAIN)
	b.box(Vector3(0.1, 0.07, 0.03), Vector3(0.5, 0.25, 0.75), Color("6a6a68"), 0.5, S.PLAIN)
	for i in 3:  # stumps where the camp was cleared
		var p: Vector3 = [Vector3(-0.6, 0, -0.75), Vector3(0.3, 0, 1.9), Vector3(-0.75, 0, 0.95)][i]
		b.cyl(0.12, 0.12 + i * 0.03, p, BARK, 0.1, 7, S.PLAIN)
		b.cyl(0.1, 0.01, p + Vector3(0, 0.12 + i * 0.03, 0), Color("c9a070"), -1.0, 7, S.PLAIN)
	_tufts(b, [Vector3(-0.3, 0, -0.5), Vector3(0.9, 0, 0.9), Vector3(-0.5, 0, 1.6), Vector3(0.6, 0, -1.6)])
	b.spot = Vector3(0.6, 0, 0.35)


static func _tent_end() -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(0.82, 0.62, 0.02)
	return m


static func _trunk(r: float, length: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r * 0.85
	m.bottom_radius = r
	m.height = length
	m.radial_segments = 7
	m.rings = 1
	return m


# --- mule mill --------------------------------------------------------------------------------------

## A mule mill, open to the sky as at Pompeii: an hourglass millstone on its base, a mule harnessed to the beam
## walking its worn ring inside a kerb of stones; a store for grain and flour on the right hex, sacks, a sieve on
## a bench, a cart.
static func _mill(b: Builder) -> void:
	var c := Vector3(-0.3, 0, -0.55)
	b.cyl(1.0, 0.08, c, Color("b8a888"), -1.0, 6, S.PLAIN)  # the floor, and the worn ring the mule walks
	b.cyl(0.85, 0.01, c + Vector3(0, 0.08, 0), Color("9a8868"), -1.0, 16, S.PLAIN)
	b.cyl(0.55, 0.012, c + Vector3(0, 0.08, 0), Color("b8a888"), -1.0, 16, S.PLAIN)
	b.cyl(0.32, 0.2, c + Vector3(0, 0.08, 0), Color("a8a090"), -1.0, 10, S.PLAIN)  # base
	b.cyl(0.14, 0.32, c + Vector3(0, 0.28, 0), Color("8a8478"), 0.28, 10, S.PLAIN)  # the hourglass stone
	b.cyl(0.28, 0.32, c + Vector3(0, 0.6, 0), Color("8a8478"), 0.14, 10, S.PLAIN)
	b.cyl(0.2, 0.02, c + Vector3(0, 0.92, 0), Color("ebe3cc"), -1.0, 10, S.PLAIN)  # grain in the hopper
	var yaw := -2.3  # the beam points out toward the front left, so the mule is in view
	var beam := Vector3(cos(yaw), 0, -sin(yaw))
	b.slab(Vector3(1.6, 0.06, 0.06), Transform3D(Basis(Vector3.UP, yaw), c + Vector3(0, 0.55, 0)), WOOD_DARK, S.PLAIN)  # the beam through the stone
	_mule(b, c + beam * 0.75 + Vector3(0, 0.08, 0), yaw - PI / 2)
	b.slab(Vector3(0.015, 0.015, 0.3), Transform3D(Basis(Vector3.UP, yaw), c + beam * 0.72 + Vector3(0, 0.5, 0)), Color("5a4030"), S.PLAIN)  # harness
	for i in 14:  # a low kerb of stones round the mule's path
		var a := i * TAU / 14
		_rock(b, Transform3D(), c + Vector3(cos(a), 0.1, sin(a)) * 1.0 + Vector3(0, 0.05, 0), Vector3(0.16, 0.12, 0.12), _rock_tone(i), 210 + i)
	_tool(b, c + Vector3(-0.6, 0.08, 0.55), -0.2, WOOD_DARK, Vector3(0.04, 0.04, 0.04))  # the driver's switch
	# the grain store on the right hex
	var st := Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.95, 0, 0.15))
	_block(b, st, 0.8, 0.7, 0.75, 31, MUD)
	_old_roof(b, st, 0.8, 0.7, 0.75, 0.32)
	_arch_door(b, st, Vector3(0, 0, 0.37), 0.32, 0.5)
	# the front hex: sacks of flour, a sieve on a bench, a cart
	for i in 5:
		_sack(b, Vector3(-0.55 + (i % 3) * 0.24, (i / 3) * 0.18, 1.0 + (i / 3) * 0.05), Color("efe6d0"))
	_fb(b, Transform3D(), Vector3(0.5, 0.05, 0.2), Vector3(0.15, 0.3, 1.55), WOOD)
	for x in [-0.07, 0.37]:
		_fb(b, Transform3D(), Vector3(0.04, 0.3, 0.15), Vector3(x, 0.15, 1.55), WOOD_DARK)
	b.cyl(0.11, 0.05, Vector3(0.15, 0.33, 1.55), Color("c9b48a"), -1.0, 10, S.PLAIN)  # the sieve
	_cart(b, Vector3(0.55, 0, 1.15), 2.4, Color("efe6d0"))
	_tufts(b, [Vector3(-0.9, 0, 0.85), Vector3(0.8, 0, -0.95), Vector3(-0.2, 0, 1.95)])
	b.spot = c + Vector3(0.75, 0.08, 0.3)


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

## A two-storey bakery: a stone ground floor with a big arched double door, a pink plastered upper floor with
## green shutters and an arched window, a tiled roof with a chimney pot, outside stairs to a porch; a tall round
## stone oven chimney beside a shingled lean-to over the bread oven (fire glowing), shelves of loaves, barrels, a
## peel, flour sacks, a bench, a cypress and a flowering oleander.
static func _bakery(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.15, 0, -0.75))
	var w := 1.45
	var d := 0.95
	_fb(b, f, Vector3(w, 0.65, d), Vector3(0, 0.325, 0), Color("c8bca2"), S.STONE)  # stone ground floor
	for i in 10:  # its stones, picked out
		_fb(b, f, Vector3(0.18, 0.09, 0.012), Vector3(-0.6 + (i % 5) * 0.3 + (i / 5) * 0.12, 0.16 + (i / 5) * 0.28, d * 0.5 + 0.006), Color("b0a488").darkened(_r(i, 230) * 0.1))
	_block(b, f, w, d, 0.6, 51, Color("d89a86"), 0.65)  # pink plaster upper floor
	_fb(b, f, Vector3(w + 0.06, 0.06, d + 0.06), Vector3(0, 0.66, 0), Color("b0a488"))  # string course
	_old_roof(b, f, w, d, 1.25, 0.45)
	_fb(b, f, Vector3(0.18, 0.35, 0.18), Vector3(0.45, 1.85, -0.15), Color("d89a86"), S.PLASTER)  # chimney with a little tiled hood
	b.cyl(0.16, 0.1, f * Vector3(0.45, 2.02, -0.15), Color("b0583a"), 0.0, 4, S.PLAIN)
	_arch_door(b, f, Vector3(-0.2, 0, d * 0.5 + 0.02), 0.45, 0.55)
	_win(b, f, Vector3(-0.3, 0.95, d * 0.5 + 0.02), Color("4f7a5a"))
	_win(b, f, Vector3(0.15, 0.95, d * 0.5 + 0.02), Color("4f7a5a"), true)
	# a porch on posts at the right end, reached by outside stairs
	var porch := f * Transform3D(Basis(), Vector3(w * 0.5 + 0.22, 0, 0.1))
	_fb(b, porch, Vector3(0.45, 0.06, 0.7), Vector3(0, 0.65, 0), Color("c8bca2"))
	_fb(b, porch, Vector3(0.45, 0.65, 0.7), Vector3(0, 0.325, 0), Color("b8ac92"), S.STONE)
	for z in [-0.3, 0.3]:
		_fb(b, porch, Vector3(0.07, 0.55, 0.07), Vector3(0.18, 0.95, z), Color("e8dcc4"))
	b.slab(Vector3(0.55, 0.04, 0.85), Transform3D(porch.basis * Basis(Vector3.BACK, -0.35), porch * Vector3(0.05, 1.28, 0)), Color("b0583a"), S.TILES)
	_out_stair(b, Transform3D(f.basis * Basis(Vector3.UP, PI / 2), f * Vector3(w * 0.5 + 0.22, 0, 0.95)), Vector3.ZERO, 5)
	b.slab(Vector3(0.03, 0.3, 0.25), Transform3D(f.basis, f * Vector3(w * 0.5 + 0.48, 1.0, 0.0)), Color("3a3430"), S.PLAIN)  # a bracket with a sign
	_fb(b, f, Vector3(0.2, 0.14, 0.02), Vector3(w * 0.5 + 0.52, 0.82, 0.08), Color("c98a4a"))
	# the oven: a round stone chimney on the left, a shingled lean-to over the oven mouth
	var ov := f * Vector3(-w * 0.5 - 0.35, 0, -0.1)
	b.cyl(0.24, 1.9, ov, Color("c8bca2"), 0.18, 9, S.PLASTER)
	b.cyl(0.2, 0.12, ov + Vector3(0, 1.9, 0), Color("b0583a"), 0.0, 6, S.PLAIN)
	for i in 3:
		b.ball(0.08 + i * 0.04, ov + Vector3(0.05 + i * 0.08, 2.1 + i * 0.22, -i * 0.04), Color(0.8, 0.79, 0.76).lightened(i * 0.05), 0.8, 6, S.PLAIN)
	var shed := Transform3D(f.basis, f * Vector3(-w * 0.5 - 0.35, 0, 0.55))
	_fb(b, shed, Vector3(0.6, 0.4, 0.3), Vector3(0, 0.2, -0.35), Color("b8ac92"), S.PLAIN)  # the oven body
	b.ball(0.24, shed * Vector3(0, 0.38, -0.35), Color("b8ac92"), 0.7, 8, S.PLAIN)
	_fb(b, shed, Vector3(0.22, 0.16, 0.04), Vector3(0, 0.18, -0.19), Color("e8702a"))  # the fire
	for x in [-0.32, 0.32]:
		_fb(b, shed, Vector3(0.05, 0.72, 0.05), Vector3(x, 0.36, 0.3), WOOD_DARK)
	b.slab(Vector3(0.85, 0.04, 0.9), Transform3D(shed.basis * Basis(Vector3.RIGHT, 0.32), shed * Vector3(0, 0.82, -0.05)), Color("8a7a68"), S.PLAIN)  # shingles
	for i in 7:
		_fb(b, shed, Vector3(0.85, 0.015, 0.03), Vector3(0, 0.86 - i * 0.04, 0.3 - i * 0.12), Color("6a5a4a"))
	for r in 2:  # shelves of loaves along the wall
		_fb(b, shed, Vector3(0.3, 0.03, 0.12), Vector3(-0.3, 0.3 + r * 0.22, -0.1), WOOD)
		for i in 3:
			b.ball(0.045, shed * Vector3(-0.4 + i * 0.09, 0.34 + r * 0.22, -0.1), Color("c98a4a"), 0.6, 6, S.PLAIN)
	b.slab(Vector3(0.025, 0.75, 0.025), Transform3D(shed.basis * Basis(Vector3.BACK, 0.25), shed * Vector3(0.3, 0.38, 0.05)), WOOD, S.PLAIN)  # the peel
	_fb(b, shed, Vector3(0.14, 0.02, 0.18), Vector3(0.39, 0.02, 0.05), WOOD)
	# the yard
	_olive_barrel(b, Vector3(0.0, 0, 0.75), 1.0)
	_tub(b, Vector3(0.25, 0, 0.9), 0.12, Color("6a90a0"))
	for i in 4:
		_sack(b, Vector3(-0.35 + (i % 2) * 0.2, 0, 1.3 + (i / 2) * 0.2), Color("efe6d0"))
	_fb(b, Transform3D(), Vector3(0.6, 0.05, 0.18), Vector3(0.4, 0.25, 1.4), WOOD)  # a bench
	for x in [0.15, 0.65]:
		_fb(b, Transform3D(), Vector3(0.05, 0.25, 0.15), Vector3(x, 0.125, 1.4), WOOD_DARK)
	_woodpile(b, Vector3(-0.85, 0, 0.75), 3, 4)
	_cypress(b, Vector3(-1.0, 0, -0.85), 1.9)
	for i in 4:  # an oleander in flower
		var p := Vector3(0.95, 0, 0.35)
		b.card(p + Vector3(cos(i * 1.6) * 0.12, 0.22 + (i % 2) * 0.15, sin(i * 1.6) * 0.1), Vector2(0.4, 0.36), LEAF_DARK, C.BUSH, Vector3(0, 1, 0.4))
		b.card(p + Vector3(cos(i * 1.6) * 0.14, 0.34 + (i % 2) * 0.15, sin(i * 1.6) * 0.12 + 0.05), Vector2(0.3, 0.24), FLOWERS[1], C.BLOOM, Vector3(0, 1, 0.4))
	_tufts(b, [Vector3(0.7, 0, 1.8), Vector3(-0.7, 0, 1.5)])
	b.spot = Vector3(-0.35, 0, 0.6)


# --- warehouse (after references/warehouse.jpg, warehouse1.jpg) -------------------------------------

## The inland warehouse: a stone and whitewash ground floor with a terracotta-plastered upper storey jutting out on
## timber joists, a balcony with a rail, outside stairs, shuttered round-topped windows, lanterns, climbing
## leaves, and the goods outside: crates, barrels, bales and a loaded cart.
static func _storehouse(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.25), Vector3(-0.2, 0, -0.7))
	var w := 1.7
	var d := 1.0
	_block(b, f, w, d, 0.72, 61, Color("ebe2d0"))  # ground floor, whitewashed over stone
	for i in 6:  # stone showing at the foot and corners
		_rock(b, f, Vector3(-0.8 + i * 0.32, 0.08, d * 0.5 + 0.02), Vector3(0.24, 0.16, 0.06), Color("a8a090"), 240 + i)
	for x in [-w * 0.5, w * 0.5]:
		for z in [-d * 0.5, d * 0.5]:
			_quoins(b, f, x, z, 0.72, Color("a8a090"))
	for i in 7:  # the joists under the jetty
		_fb(b, f, Vector3(0.07, 0.07, d + 0.3), Vector3(-0.78 + i * 0.26, 0.76, 0.05), WOOD_DARK)
	var up := f * Transform3D(Basis(), Vector3(0, 0, 0.12))
	_block(b, up, w + 0.1, d + 0.1, 0.62, 63, Color("c8704a"), 0.8)  # the terracotta upper floor
	_fb(b, up, Vector3(w + 0.14, 0.07, d + 0.14), Vector3(0, 0.82, 0), WOOD)
	_fb(b, up, Vector3(w + 0.14, 0.07, d + 0.14), Vector3(0, 1.42, 0), WOOD)
	for x in [-0.75, -0.25, 0.25, 0.75]:  # timber posts in the upper wall
		_fb(b, up, Vector3(0.06, 0.6, 0.02), Vector3(x, 1.12, (d + 0.1) * 0.5 + 0.01), WOOD_DARK)
	_old_roof(b, up, w + 0.1, d + 0.1, 1.45, 0.5)
	_fb(b, up, Vector3(0.16, 0.45, 0.16), Vector3(-0.6, 2.0, -0.2), Color("c8704a"), S.PLASTER)  # chimney
	_win(b, up, Vector3(-0.5, 1.1, (d + 0.1) * 0.5 + 0.02), Color("a07040"), true)
	_win(b, up, Vector3(0.5, 1.1, (d + 0.1) * 0.5 + 0.02), Color("a07040"), true)
	# the balcony across the middle of the upper floor
	_fb(b, up, Vector3(0.6, 0.05, 0.25), Vector3(0, 0.85, (d + 0.1) * 0.5 + 0.12), WOOD)
	for i in 6:
		_fb(b, up, Vector3(0.025, 0.25, 0.025), Vector3(-0.27 + i * 0.11, 0.98, (d + 0.1) * 0.5 + 0.23), Color("6a6a68"))
	_fb(b, up, Vector3(0.62, 0.03, 0.03), Vector3(0, 1.1, (d + 0.1) * 0.5 + 0.23), WOOD_DARK)
	_fb(b, up, Vector3(0.3, 0.5, 0.03), Vector3(0, 1.08, (d + 0.1) * 0.5 + 0.01), INTERIOR)
	# ground floor front: a wide plank door and a window, lanterns either side
	_fb(b, f, Vector3(0.5, 0.58, 0.04), Vector3(-0.35, 0.29, d * 0.5 + 0.02), WOOD_DARK)
	_fb(b, f, Vector3(0.012, 0.56, 0.02), Vector3(-0.35, 0.29, d * 0.5 + 0.045), Color("2a1e16"))
	_fb(b, f, Vector3(0.62, 0.08, 0.1), Vector3(-0.35, 0.62, d * 0.5 + 0.04), WOOD_DARK)
	_win(b, f, Vector3(0.45, 0.38, d * 0.5 + 0.02), Color("a07040"))
	for x in [-0.68, 0.0]:
		_fb(b, f, Vector3(0.02, 0.1, 0.12), Vector3(x, 0.52, d * 0.5 + 0.07), Color("3a3430"))
		_fb(b, f, Vector3(0.07, 0.1, 0.07), Vector3(x, 0.45, d * 0.5 + 0.12), Color("f0c060"))
	_out_stair(b, Transform3D(f.basis * Basis(Vector3.UP, PI), f * Vector3(w * 0.5 + 0.2, 0, -0.05)), Vector3.ZERO, 6)
	for i in 6:  # leaves climbing the corners
		b.card(f * Vector3(-w * 0.5 + 0.05, 0.2 + i * 0.2, d * 0.5 + 0.06), Vector2(0.26, 0.28), LEAF if i % 2 else LEAF_DARK, C.VINE, f.basis * Vector3(0.3, 0.3, 1))
	# the goods outside
	for i in 3:
		_crate(b, Vector3(-0.75 + i * 0.32, 0, 0.35), 0.1 * i, Color("b88a50"))
	_crate(b, Vector3(-0.6, 0.24, 0.35), 0.4, Color("c8a050"))
	for i in 3:
		_olive_barrel(b, Vector3(0.35 + i * 0.22, 0, 0.45 + (i % 2) * 0.15), 0.9)
	for i in 3:  # bales
		_fb(b, Transform3D(Basis(Vector3.UP, 0.3), Vector3()), Vector3(0.3, 0.18, 0.22), Vector3(-0.4 + i * 0.05, 0.09 + i * 0.18 * 0, 1.05 + i * 0.25), Color("d8c79a"))
	_cart(b, Vector3(0.35, 0, 1.25), 0.4, Color("d8c79a"))
	for i in 3:
		b.card(Vector3(-0.95 + i * 0.12, 0.15, 0.4), Vector2(0.3, 0.26), LEAF, C.BUSH, Vector3(0, 1, 0.3))
	_tufts(b, [Vector3(0.9, 0, 0.9), Vector3(-0.8, 0, 1.4), Vector3(0.0, 0, 1.95)])
	b.spot = Vector3(0.05, 0, 0.85)


# --- grain farm (after references/farm-wheat.jpg) ---------------------------------------------------

## An L-shaped farmstead round a courtyard: a tall main barn with a big arched door, a lower side wing with stable
## doors and stone corners, a tall stone chimney, a vine pergola over a table, and a threshing floor with a sledge;
## sheaves and sacks.
static func _grainfarm(b: Builder) -> void:
	var main := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.35, 0, -0.95))
	_block(b, main, 1.6, 0.85, 1.05, 71, Color("efe4cc"))
	for x in [-0.8, 0.8]:
		for z in [-0.425, 0.425]:
			_quoins(b, main, x, z, 1.05)
	_old_roof(b, main, 1.6, 0.85, 1.05, 0.5)
	_fb(b, main, Vector3(0.55, 0.75, 0.04), Vector3(0.1, 0.375, 0.44), Color("2a2a2e"))  # the big arched doorway, glazed dark
	for i in 4:
		_fb(b, main, Vector3(0.012, 0.75, 0.01), Vector3(-0.08 + i * 0.12, 0.375, 0.465), Color("5a5a5a"))
	for i in 7:
		var a := PI * i / 6.0
		b.slab(Vector3(0.09, 0.08, 0.06), Transform3D(main.basis * Basis(Vector3.BACK, a - PI / 2), main * Vector3(0.1 + cos(a) * 0.32, 0.72 + sin(a) * 0.15, 0.45)), Color("d8ccb0"), S.PLAIN)
	for sx in [-1, 1]:  # barn doors folded back
		b.slab(Vector3(0.22, 0.65, 0.03), Transform3D(main.basis * Basis(Vector3.UP, sx * 1.3), main * Vector3(0.1 + sx * 0.38, 0.33, 0.52)), WOOD, S.PLAIN)
	_fb(b, main, Vector3(0.24, 1.9, 0.24), Vector3(-0.72, 0.95, -0.25), Color("c8bca2"), S.STONE)  # tall stone chimney with a copper cap
	b.cyl(0.18, 0.15, main * Vector3(-0.72, 1.9, -0.25), Color("8a5a3a"), 0.0, 4, S.PLAIN)
	var wing := Transform3D(Basis(Vector3.UP, 0.5 - PI / 2), Vector3(0.75, 0, -0.1))
	_block(b, wing, 1.1, 0.7, 0.72, 73, Color("efe4cc"))
	for x in [-0.55, 0.55]:
		for z in [-0.35, 0.35]:
			_quoins(b, wing, x, z, 0.72)
	_old_roof(b, wing, 1.1, 0.7, 0.72, 0.35)
	for x in [-0.25, 0.25]:  # stable doors
		_fb(b, wing, Vector3(0.28, 0.5, 0.04), Vector3(x, 0.25, 0.37), WOOD)
		for k in 2:
			b.slab(Vector3(0.012, 0.5, 0.01), Transform3D(wing.basis * Basis(Vector3.BACK, (k - 0.5) * 1.0), wing * Vector3(x, 0.25, 0.395)), WOOD_DARK, S.PLAIN)
	# the courtyard: a pergola with a vine over a table, the threshing floor
	var pg := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.4, 0, 0.45))
	for x in [-0.35, 0.35]:
		for z in [-0.25, 0.25]:
			_fb(b, pg, Vector3(0.05, 0.75, 0.05), Vector3(x, 0.375, z), WOOD)
	for i in 5:
		_fb(b, pg, Vector3(0.04, 0.04, 0.65), Vector3(-0.36 + i * 0.18, 0.77, 0), WOOD_DARK)
	for i in 6:
		b.card(pg * Vector3(-0.3 + (i % 3) * 0.3, 0.82, -0.15 + (i / 3) * 0.3), Vector2(0.36, 0.3), LEAF if i % 2 else LEAF_DARK, C.VINE, Vector3.UP)
	_fb(b, pg, Vector3(0.5, 0.04, 0.25), Vector3(0, 0.3, 0), WOOD)
	for x in [-0.2, 0.2]:
		_fb(b, pg, Vector3(0.04, 0.3, 0.2), Vector3(x, 0.15, 0), WOOD_DARK)
	var floor := Vector3(0.3, 0, 1.25)
	b.cyl(0.55, 0.04, floor, Color("d2c3a0"), -1.0, 14, S.PLAIN)
	b.cyl(0.35, 0.005, floor + Vector3(0, 0.04, 0), Color("c4b48e"), -1.0, 14, S.PLAIN)
	for i in 12:
		_rock(b, Transform3D(), floor + Vector3(cos(i * TAU / 12) * 0.56, 0.03, sin(i * TAU / 12) * 0.56), Vector3(0.11, 0.07, 0.09), _rock_tone(i), 250 + i)
	b.box(Vector3(0.45, 0.05, 0.25), floor + Vector3(0.05, 0.04, 0.0), WOOD, 0.3, S.PLAIN)  # threshing sledge
	for i in 7:
		b.card(floor + Vector3(cos(i) * 0.3, 0.08, sin(i) * 0.3), Vector2(0.3, 0.16), Color("d9bd62"), C.STALKS, Vector3.UP)
	for i in 3:  # stooks of sheaves and sacks of grain
		var p := Vector3(-0.55 + i * 0.16, 0, 1.3 + i * 0.1)
		b.cyl(0.02, 0.38, p, Color("c9a850"), 0.12, 6, S.PLAIN)
		b.card(p + Vector3(0, 0.3, 0), Vector2(0.3, 0.42), Color("d9bd62"), C.STALKS, Vector3.UP)
	for i in 3:
		_sack(b, Vector3(0.75 + (i % 2) * 0.18, 0, 0.6 + i * 0.15))
	_tufts(b, [Vector3(-0.95, 0, 0.2), Vector3(0.95, 0, -0.95), Vector3(0.0, 0, 1.95)])
	b.spot = Vector3(-0.05, 0, 0.95)


# --- weaver -----------------------------------------------------------------------------------------

## The weaver's workshop: a long whitewashed shed with its whole front open onto the yard between timber posts,
## its roof highest at the front so the looms stand in view: three upright warp-weighted looms with cloth growing
## down from the top beam and rows of clay weights, a weaver at work; skeins hung to dry, baskets of wool, a table
## of folded cloth, a dyed cloth line and bolts in the yard.
static func _weaver(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.05, 0, -0.7))
	var w := 2.0
	var d := 0.95
	var back_h := 0.95
	var front_h := 1.5
	_open_shed(b, f, w, d, back_h, front_h, LIME, 81)
	# three looms inside, each a different cloth
	var cloths := [Color("ebe3cc"), Color("6a8fc0"), Color("b5532f")]
	for i in 3:
		var lx := -0.6 + i * 0.6
		var lean := Basis(Vector3.RIGHT, -0.12)  # upright looms lean back against the wall
		var base := f * Vector3(lx, 0.06, 0.05)
		for sx in [-0.22, 0.22]:
			b.slab(Vector3(0.04, 0.95, 0.04), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(sx, 0.475, 0))), WOOD_DARK, S.PLAIN)
		b.slab(Vector3(0.52, 0.05, 0.05), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(0, 0.9, 0))), WOOD, S.PLAIN)  # top beam
		b.slab(Vector3(0.4, 0.42, 0.015), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(0, 0.67, 0.03))), cloths[i], S.PLAIN)  # the woven cloth
		for k in 3:  # a stripe in it
			b.slab(Vector3(0.4, 0.025, 0.016), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(0, 0.52 + k * 0.1, 0.035))), cloths[(i + 1) % 3].darkened(0.1), S.PLAIN)
		for k in 9:  # the warp threads running down to the weights
			b.slab(Vector3(0.006, 0.3, 0.006), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(-0.18 + k * 0.045, 0.32, 0.03))), Color("e8e0c8"), S.PLAIN)
			b.ball(0.025, base + f.basis * (lean * Vector3(-0.18 + k * 0.045, 0.16, 0.035)), Color("a8704a"), 1.2, 4, S.PLAIN)
		b.slab(Vector3(0.44, 0.03, 0.03), Transform3D(f.basis * lean, base + f.basis * (lean * Vector3(0, 0.38, 0.04))), WOOD, S.PLAIN)  # the heddle bar
		_basket(b, f * Vector3(lx + 0.28, 0.06, 0.3))
	for i in 5:  # skeins of dyed wool on a pole along the back wall
		_fb(b, f, Vector3(0.06, 0.18, 0.04), Vector3(-0.85 + i * 0.12, back_h - 0.25, -d * 0.5 + 0.1), [Color("6a8fc0"), Color("b5532f"), Color("d9bd62"), Color("7e3561"), Color("ebe3cc")][i])
	_fb(b, f, Vector3(0.7, 0.02, 0.02), Vector3(-0.61, back_h - 0.15, -d * 0.5 + 0.1), WOOD)
	# the yard: a table of folded cloth, bolts, baskets of wool, a cloth line
	var tbl := Vector3(0.35, 0, 0.95)
	_fb(b, Transform3D(), Vector3(0.6, 0.04, 0.32), tbl + Vector3(0, 0.34, 0), WOOD)
	for x in [-0.25, 0.25]:
		_fb(b, Transform3D(), Vector3(0.04, 0.34, 0.28), tbl + Vector3(x, 0.17, 0), WOOD_DARK)
	for i in 4:
		_fb(b, Transform3D(), Vector3(0.18, 0.04, 0.2), tbl + Vector3(-0.18 + (i % 2) * 0.24, 0.38 + (i / 2) * 0.04, 0), cloths[i % 3])
	for i in 3:
		b.add(_log_short(), Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.BACK, PI / 2), Vector3(-0.5, 0.06 + i * 0.1, 1.0 + i * 0.03)), cloths[i], S.PLAIN)
	for i in 2:
		var p := Vector3(-0.2 + i * 0.25, 0, 1.45)
		_basket(b, p)
		b.ball(0.08, p + Vector3(0, 0.12, 0), Color("f0ebdc"), 0.7, 6, S.PLAIN)  # fleece in it
	_laundry(b, Vector3(0.55, 0, 1.35), Vector3(0.95, 0, 0.35))
	_pot(b, f * Vector3(w * 0.5 + 0.15, 0, d * 0.5), FLOWERS[0])
	_tufts(b, [Vector3(0.95, 0, 0.6), Vector3(-0.9, 0, 0.8), Vector3(0.2, 0, 1.95)])
	b.spot = f * Vector3(-0.3, 0.06, 0.35)  # the weaver works between the looms, not in front of one


# --- potter -----------------------------------------------------------------------------------------

## A Greek pot: foot, round body, neck and lip, an optional painted band (black-figure ware), two handles if big.
static func _vase(b: Builder, p: Vector3, s: float, body: Color, band := Color(0, 0, 0, 0)) -> void:
	b.cyl(0.035 * s, 0.04 * s, p, body.darkened(0.1), 0.05 * s, 8, S.PLAIN)
	b.ball(0.1 * s, p + Vector3(0, 0.13 * s, 0), body, 1.15, 8, S.PLAIN)
	if band.a > 0.0:
		b.cyl(0.098 * s, 0.07 * s, p + Vector3(0, 0.1 * s, 0), band, 0.1 * s, 8, S.PLAIN)
	b.cyl(0.04 * s, 0.08 * s, p + Vector3(0, 0.23 * s, 0), body, 0.035 * s, 6, S.PLAIN)
	b.cyl(0.055 * s, 0.015 * s, p + Vector3(0, 0.31 * s, 0), band if band.a > 0.0 else body.darkened(0.08), -1.0, 8, S.PLAIN)
	if s >= 1.0:
		for sx in [-1, 1]:
			b.slab(Vector3(0.015, 0.09, 0.02) * s, Transform3D(Basis(Vector3.BACK, sx * 0.4), p + Vector3(sx * 0.08 * s, 0.24 * s, 0)), body.darkened(0.05), S.PLAIN)


## The potter's workshop: an open mud-rendered shed with the potter at the wheel (a pot rising on it) and a bench
## of fresh pale pots; a domed kiln of mud brick on the right hex, its stoke hole glowing and smoke at the vent,
## firewood stacked by it; drying shelves of greenware on the left; in the yard a clay settling pit, lumps of
## clay, finished black-figure jars and a heap of broken sherds.
static func _potter(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.1), Vector3(-0.15, 0, -1.0))
	_open_shed(b, f, 1.45, 0.85, 0.9, 1.35, MUD, 91)
	var wheel := f * Vector3(0.15, 0.06, 0.05)  # the wheel: a heavy turntable on a pivot, a pot rising on it
	b.cyl(0.05, 0.22, wheel, WOOD_DARK, 0.04, 6, S.PLAIN)
	b.cyl(0.22, 0.05, wheel + Vector3(0, 0.22, 0), WOOD, -1.0, 12, S.PLAIN)
	b.cyl(0.18, 0.01, wheel + Vector3(0, 0.27, 0), Color("6a4a30"), -1.0, 12, S.PLAIN)
	b.cyl(0.06, 0.06, wheel + Vector3(0, 0.27, 0), CLAY.lightened(0.15), 0.08, 8, S.PLAIN)
	b.cyl(0.08, 0.1, wheel + Vector3(0, 0.33, 0), CLAY.lightened(0.15), 0.05, 8, S.PLAIN)
	_fb(b, f, Vector3(0.25, 0.16, 0.2), Vector3(0.15, 0.14, -0.22), WOOD_DARK)  # the potter's stool
	b.cyl(0.12, 0.14, f * Vector3(-0.35, 0.06, 0.05), Color("9a8a7a"), 0.12, 8, S.PLAIN)  # a water tub and a lump of clay
	b.cyl(0.1, 0.01, f * Vector3(-0.35, 0.2, 0.05), Color("6a90a0"), -1.0, 8, S.PLAIN)
	b.ball(0.08, f * Vector3(0.5, 0.1, 0.0), Color("b07a5a"), 0.8, 6, S.PLAIN)
	_fb(b, f, Vector3(1.2, 0.04, 0.16), Vector3(0, 0.55, -0.32), WOOD)  # a shelf of fresh pots on the back wall
	for i in 6:
		_vase(b, f * Vector3(-0.5 + i * 0.2, 0.57, -0.32), 0.55, Color("d8b898"))
	# the kiln, on the right hex: a mud-brick dome on a stone base, stoke hole to the front, a vent on top
	var k := Vector3(0.9, 0, -0.05)
	b.cyl(0.48, 0.3, k, Color("a8977a"), 0.46, 10, S.PLAIN)
	b.ball(0.46, k + Vector3(0, 0.28, 0), Color("b8865a"), 0.85, 10, S.PLASTER)
	for i in 5:  # bricks and patches of fresh mud on the dome
		var a := i * 1.3
		b.slab(Vector3(0.14, 0.07, 0.02), Transform3D(Basis(Vector3.UP, -a + PI / 2) * Basis(Vector3.RIGHT, -0.5), k + Vector3(cos(a) * 0.38, 0.45 + (i % 2) * 0.12, sin(a) * 0.38)), Color("9a6a48"), S.PLAIN)
	b.cyl(0.1, 0.12, k + Vector3(0, 0.66, 0), Color("8a6a50"), 0.08, 8, S.PLAIN)  # the vent
	for i in 3:
		b.ball(0.07 + i * 0.04, k + Vector3(0.03 + i * 0.06, 0.85 + i * 0.2, -i * 0.04), Color(0.8, 0.79, 0.76).lightened(i * 0.05), 0.8, 6, S.PLAIN)
	_fb(b, Transform3D(Basis(Vector3.UP, -0.3), Vector3()), Vector3(0.32, 0.28, 0.2), k + Vector3(-0.1, 0.14, 0.42), Color("a8977a"))  # the stoke tunnel
	_fb(b, Transform3D(Basis(Vector3.UP, -0.3), Vector3()), Vector3(0.18, 0.16, 0.03), k + Vector3(-0.07, 0.1, 0.53), Color("e8702a"))  # the fire in it
	_woodpile(b, k + Vector3(0.3, 0, 0.62), 3, 3)  # beside the stoke hole, not in front of it
	# drying shelves of greenware on the left hex
	var sh := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.85, 0, 0.05))
	for x in [-0.4, 0.4]:
		_fb(b, sh, Vector3(0.05, 0.75, 0.05), Vector3(x, 0.375, 0), WOOD_DARK)
	for r in 3:
		_fb(b, sh, Vector3(0.9, 0.03, 0.25), Vector3(0, 0.12 + r * 0.27, 0), WOOD)
		for i in 4:
			_vase(b, sh * Vector3(-0.3 + i * 0.2, 0.135 + r * 0.27, 0), 0.6, Color("dcc0a0").darkened(r * 0.04))
	# the yard: a clay settling pit, finished jars, a heap of wasters
	var pit := Vector3(0.0, 0, 0.95)
	_fb(b, Transform3D(), Vector3(0.6, 0.1, 0.45), pit + Vector3(0, 0.05, 0), Color("a8977a"))
	_fb(b, Transform3D(), Vector3(0.5, 0.02, 0.35), pit + Vector3(0, 0.1, 0), Color("8a6a50"))
	for i in 3:
		b.ball(0.07, pit + Vector3(0.4 + i * 0.1, 0.04, 0.15 - i * 0.05), Color("a8704a"), 0.7, 6, S.PLAIN)
	for i in 4:
		_vase(b, Vector3(-0.55 + i * 0.22, 0, 1.4 + (i % 2) * 0.08), 1.0, Color("c87a46"), Color("2a2220"))
	for i in 10:
		b.slab(Vector3(0.07, 0.015, 0.05), Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, (_r(i, 270) - 0.5) * 1.2), Vector3(0.55, 0.03, 1.35) + Vector3((_r(i, 271) - 0.5) * 0.3, (i % 3) * 0.02, (_r(i, 272) - 0.5) * 0.25)), Color("c87a46") if i % 3 else Color("2a2220"), S.PLAIN)
	_tufts(b, [Vector3(-0.9, 0, 0.8), Vector3(0.9, 0, 0.7), Vector3(0.2, 0, 1.95)])
	b.spot = f * Vector3(0.15, 0.06, -0.15)  # at the wheel
