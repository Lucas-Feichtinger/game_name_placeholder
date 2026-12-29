extends RefCounted
## The harbour: 4x3 tiles and a pier of two more, the sea in front (+z). Designed with the user on 2026-12-22 from
## references/mainharbour.jpg (the house with arches), building-example.jpg and house-tier-3.jpg (the roof on columns)
## and harbour-example.jpg (the quay wall and the wooden pier).
## Back left the big house: an arcade below, tall windows and a balcony above, a hipped tile roof; in the middle of
## its roof a hoist loft with a beam, pulley and rope, a crate hanging from it ("put the crane in the main building").
## Right of it a lower tile roof on columns with the goods under it. In front the open quay of pale slabs, ending in a
## straight stone wall, the sea right below. From it the pier, all timber and rope, with crates, barrels, a net rack.
## Its back row stands on land; the rest may stand in the water, so quay and wall go all the way round.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const Trees := preload("res://scripts/trees.gd")
const W := preload("res://scripts/grown_walls.gd")
const T := preload("res://scripts/grown_things.gd")

## Everything below is measured from the plot's back left corner: x 0..6.4, z 0..4.8, the pier on to z 8.
## A building stands on the middle of its tiles, so the whole is moved by this in the end.
const CORNER := Vector3(-3.3143, 0, -2.9714)
const WIDE := 6.4
const DEEP := 4.8
const PIER_X := 4.0
const SEA := -0.42  # the water, seen from the quay (Land.QUAY)
const BOAT := Vector3(5.2, 0, 6.5) + CORNER



## tier 2: fortified (user, 2026-12-23: "a fort upgrade for the harbour"), see _walls.
static func build(b: Models.Builder, tier: int, _variant: int, _far: int) -> void:
	_quay(b)
	_house(b, 0.45, 3.65, 0.35, 2.2)
	_store(b, 3.75, 6.1, 0.5, 2.35)
	_pier(b)
	_goods(b)
	_crane(b)
	if tier % 10 > 1:
		_walls(b, tier > 10)
	for i in b.verts.size():
		b.verts[i] += CORNER
	for v: Array in b.vents:
		v[0] += CORNER
	if tier % 10 < 2:  # its place is on the wall
		Trees.into(b, "cypress", 0, Vector3(0.2, 0, 0.3) + CORNER, 2.1)
	b.spot = Vector3(2.95, 0, 3.3) + CORNER  # beside the load coming down


# --- the walls ------------------------------------------------------------------------

## Walls round the harbour like the player's city walls (grown_walls.gd): two towers at the corners toward the sea with a
## great crossbow before them, a gap for the pier, and on both sides a gate for the carriers.
static func _walls(b: Models.Builder, east: bool) -> void:
	var t := W.THICK * 0.5
	var high := 0.62
	for w: Array in [[Vector3(1.1, 0, DEEP - t), Vector3(3.1, 0, DEEP - t)], [Vector3(4.9, 0, DEEP - t), Vector3(5.4, 0, DEEP - t)],  # the sea
			[Vector3(WIDE - t, 0, 3.8), Vector3(WIDE - t, 0, 3.2)], [Vector3(t, 0, 3.2), Vector3(t, 0, 3.8)]]:
		W.stretch(b, w[0], w[1], east, 800 + int(w[0].x * 7 + w[0].z * 13), high)
	for w: Array in [[Vector3(WIDE + t * 0.4, 0, 2.3), Vector3(WIDE + t * 0.4, 0, 0)], [Vector3(WIDE, 0, 0), Vector3(0, 0, 0)], [Vector3(-t * 0.4, 0, 0), Vector3(-t * 0.4, 0, 2.3)]]:  # the land
		W.stretch(b, w[0], w[1], east, 840 + int(w[0].x * 7 + w[0].z * 13), 0.8)
	for x: float in [-t * 0.4, WIDE + t * 0.4]:
		W.pier(b, Vector3(x, 0, 2.3), east, 870 + int(x), 0.95)
		W.pier(b, Vector3(x, 0, 0), east, 880 + int(x), 0.95)
		W.pier(b, Vector3(clampf(x, t, WIDE - t), 0, 3.3), east, 890 + int(x), 0.95)
	for x: float in [0.6, WIDE - 0.6]:
		W.tower(b, Vector3(x, 0, DEEP - 0.6), 0.56, 1.75, east, 900 + int(x) * 9, -1.7)
	W.flag(b, Vector3(1.06, 1.9, DEEP - 0.06), 1.45, east, 960)
	W.flag(b, Vector3(WIDE - 0.14, 1.9, DEEP - 0.06), 1.45, east, 965)


# --- the quay --------------------------------------------------------------------------

## The floor of pale slabs, close to the earth in tone and without dark joints; toward the land its slabs lie apart and
## the earth comes through. The wall round it goes down into the sea, a paler course along the top, fenders of timber.
static func _quay(b: Models.Builder) -> void:
	P.face(b, [Vector3(0.05, 0.01, 2.6), Vector3(WIDE - 0.05, 0.01, 2.6), Vector3(WIDE, 0.01, DEEP), Vector3(0, 0.01, DEEP)], P.SLAB[0], Vector3.UP, PixelArt.Surf.PLASTER)
	var rows := 10
	var dz := DEEP / rows
	for r in rows:
		var x := -0.35 * K.rnd(r, 1)
		var z0 := r * dz
		var k := 0
		while x < WIDE:
			var w := 0.5 + K.rnd(r * 17 + k, 2) * 0.45
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + w, WIDE)
			var land := minf(minf(x0, WIDE - x1) * 2.0, 9.0) + maxf(z0 - 1.6, 0.0) * 2.0 + minf(z0, 1.2)  # small near the land's edges
			if x1 - x0 > 0.1 and K.rnd(r * 31 + k, 3) < 0.35 + land:
				var tone: Color = P.SLAB[1 + int(K.rnd(r * 13 + k, 4) * 3.99)]
				P.face(b, [Vector3(x0, 0.02, z0), Vector3(x1 - 0.045, 0.02, z0), Vector3(x1 - 0.045, 0.02, z0 + dz - 0.045), Vector3(x0, 0.02, z0 + dz - 0.045)], tone, Vector3.UP, PixelArt.Surf.PLASTER)
			x += w
			k += 1
	var from := 1.6  # the back row is always on land
	var low := -1.7
	for side: Array in [[Vector3(0, 0, DEEP), Vector3(WIDE, 0, DEEP), Vector3.BACK], [Vector3(0, 0, from), Vector3(0, 0, DEEP), Vector3.LEFT], [Vector3(WIDE, 0, DEEP), Vector3(WIDE, 0, from), Vector3.RIGHT]]:
		var a: Vector3 = side[0]
		var c: Vector3 = side[1]
		var n: Vector3 = side[2]
		var parts := roundi(a.distance_to(c) / 0.8)
		for i in parts:
			var p := a.lerp(c, float(i) / parts)
			var q := a.lerp(c, float(i + 1) / parts)
			# the top course: broad pale blocks standing a little over the floor
			var mid := (p + q) * 0.5 - n * 0.13
			var along := (q - p).normalized()
			if n == Vector3.BACK or mid.z > 3.3:  # further back the sides are land more often than not
				K.block(b, Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), mid + Vector3(0, -0.14, 0)), Vector3(p.distance_to(q) - 0.015, 0.2, 0.3), P.WALL.slice(1), 700 + i, K.mass(-0.5, 0.15), 0.15)
			for y: Array in [[-0.14, -0.42, 3], [-0.42, low, 1]]:  # dry above, wet and dark at the water
				P.face(b, [p + Vector3(0, y[0], 0), q + Vector3(0, y[0], 0), q + Vector3(0, y[1], 0), p + Vector3(0, y[1], 0)], P.WALL[y[2] - (i % 2 if y[2] == 3 else 0)], n, PixelArt.Surf.ROCK)
	for x: float in [0.7, 1.9, 5.7]:  # timbers down the wall, so no hull rubs on the stone
		K.beam(b, Vector3(x, 0.04, DEEP + 0.05), Vector3(x, -1.2, DEEP + 0.05), 0.12, K.WOOD, 720 + int(x * 3), K.mass(-0.9, 0.3))
	for x: float in [1.3, 5.75]:  # mooring stones
		K.drum(b, Vector3(x, 0, DEEP - 0.42), 0.12, 0.1, 0.24, K.STONE, 730 + int(x), K.STONE[4], 7, K.mass(-0.3, 0.4))
	P.coil(b, Vector3(0.75, 0.02, DEEP - 0.55), 0.19, 735)


## What waits on the quay (user, 2026-12-25: "polish them"): by the house what goes inland, by the store what goes aboard.
## The middle and the ways in from both sides stay free for the carriers, and the corners for the towers.
static func _goods(b: Models.Builder) -> void:
	P.crate(b, Vector3(0.62, 0, 3.5), 0.38, 0.12, 1000)
	P.crate(b, Vector3(1.03, 0, 3.58), 0.34, -0.2, 1003)
	P.crate(b, Vector3(0.8, 0.38, 3.53), 0.28, 0.4, 1006)
	for i in 3:
		K.lump(b, Vector3(1.42 + (i % 2) * 0.24, 0.17 if i == 2 else 0.0, 3.5 + (i % 2) * 0.12), Vector3(0.17, 0.21, 0.14), K.SACK, 1010 + i, null, 7, 2)
	P.basket(b, Vector3(1.88, 0, 3.66), 0.15, P.GREEN, 1015)
	P.basket(b, Vector3(0.36, 0, 3.72), 0.14, P.OCHRE, 1019)
	# jars in a rack of beams, ready to go aboard
	for z: float in [3.42, 3.76]:
		K.beam(b, Vector3(4.86, 0.3, z), Vector3(5.86, 0.3, z), 0.055, K.WOOD, 1024)
	for x: float in [4.86, 5.36, 5.86]:
		K.beam(b, Vector3(x, 0, 3.42), Vector3(x, 0.34, 3.42), 0.06, K.WOOD, 1026)
		K.beam(b, Vector3(x, 0, 3.76), Vector3(x, 0.34, 3.76), 0.06, K.WOOD, 1027)
	for i in 4:
		P.amphora(b, Vector3(4.99 + i * 0.25, 0, 3.59), Vector3(0.05 * (i % 2), 1, 0).normalized(), 1030 + i * 5)
	# lamps on the arcade, plants in pots at its ends, a bench for those who wait
	for x: float in [0.52, 3.58]:
		P.potted(b, Vector3(x, 0, 2.42), 1.0, true, 1055 + int(x))
	K.block(b, Transform3D(Basis(), Vector3(1.35, 0, 2.5)), Vector3(0.62, 0.2, 0.2), P.WALL, 1062, K.mass(-0.2, 0.4))
	# a striped awning along the store's front, over what is sold right off the ships
	P.awning(b, 4.42, 5.6, 2.5, 2.98, 1.14, 0.94, P.BLUE[2], 1066)
	K.block(b, Transform3D(Basis(), Vector3(5.0, 0, 2.86)), Vector3(1.0, 0.28, 0.26), K.WOOD, 1075, K.mass(-0.3, 0.5))
	var sold := [T.FISHES[0], P.OCHRE, P.GREEN, K.RED]
	for i in 4:
		P.basket(b, Vector3(4.65 + i * 0.235, 0.28, 2.86), 0.105, sold[i], 1078 + i * 4)


## The crane at the edge of the quay: a mast with stays, a long arm out over the water, a treadwheel at its foot.
static func _crane(b: Models.Builder) -> void:
	var at := Vector3(5.12, 0, 4.24)
	var m := K.mass(-0.4, 2.2)
	K.block(b, Transform3D(Basis(), at), Vector3(0.44, 0.1, 0.44), P.WALL, 1100)
	K.beam(b, at, at + Vector3(0, 1.75, 0), 0.13, K.WOOD, 1101, m)
	for s: float in [-1.0, 1.0]:
		K.beam(b, at + Vector3(s * 0.3, 0, -0.26), at + Vector3(0, 1.1, 0), 0.075, K.WOOD, 1102, m)
	var tip := at + Vector3(0.3, 2.1, 1.25)
	K.beam(b, at + Vector3(-0.06, 0.95, -0.24), tip, 0.11, K.WOOD, 1104, m)
	K.beam(b, at + Vector3(0, 1.74, 0), tip - Vector3(0.05, 0.03, 0.2), 0.045, P.ROPE, 1105, m)
	K.beam(b, tip, tip - Vector3(0, 1.15, 0), 0.045, P.ROPE, 1106, m)
	for i in 2:  # a bale in its sling
		K.block(b, Transform3D(Basis(Vector3.UP, 0.3), tip - Vector3(0, 1.45 - 0.16 * i, 0)), Vector3(0.36, 0.15, 0.28), [K.SACK, P.BLUE][i], 1108 + i)
	T.wheel(b, at + Vector3(-0.42, 0.44, -0.06), Vector3(1, 0, 0), 0.42, 0.24, 1112)
	K.beam(b, at + Vector3(-0.42, 0.44, -0.06), at + Vector3(0.05, 0.44, -0.06), 0.08, K.WOOD, 1118, m)


# --- the main house --------------------------------------------------------------------

static func _house(b: Models.Builder, x0: float, x1: float, z0: float, z1: float) -> void:
	var floor1 := 1.32   # the balcony
	var eave := 2.4
	var ridge := 3.3
	var w := x1 - x0
	var d := z1 - z0
	var m := K.mass(-0.4, eave + 0.2)
	var all := P.sides(x0, x1, z0, z1)
	var front: Transform3D = all[0][0]
	var back: Transform3D = all[1][0]
	var left: Transform3D = all[2][0]
	# the arcade: five arches on square posts, behind them the shaded wall with its doors
	var bays := 5
	var half := w / bays * 0.5
	var r := half - 0.1
	var spring := 0.76
	var inside := Transform3D(Basis(), Vector3(x0, 0, z1 - 0.5))
	P.panel(b, inside, 0.0, w, 0.0, floor1, 0.0, P.WHITE[1], PixelArt.Surf.PLASTER)
	for i in bays:
		var x := half * (2 * i + 1)
		P.arch(b, front, x, r, half, spring, floor1, m, 100 + i * 7)
		if i != 2:
			P.panel(b, inside, x - 0.17, x + 0.17, 0.0, 0.8, 0.02, K.BARK[1] if i % 2 else K.HOLE)
	P.panel(b, inside, half * 5 - 0.24, half * 5 + 0.24, 0.0, 0.92, 0.02, K.HOLE)  # the middle one stands open
	for i in bays + 1:
		var x := clampf(half * 2 * i, 0.09, w - 0.09)
		K.block(b, Transform3D(Basis(), front * Vector3(x, 0, -0.1)), Vector3(0.2, spring, 0.2), P.WHITE, 140 + i, m, 0.1)
		K.block(b, Transform3D(Basis(), front * Vector3(x, spring - 0.05, -0.1)), Vector3(0.25, 0.06, 0.24), P.WHITE, 150 + i, K.mass(0, 0.6))
	# the walls round it, a course of stone at their foot
	for f: Array in all.slice(1):
		P.wall(b, f[0], 0.0, f[1], 0.0, floor1, m, 160)
		P.wall(b, f[0], 0.0, f[1], floor1, eave, m, 170)
		P.panel(b, f[0], 0.0, f[1], 0.0, 0.2, 0.02, P.WALL[2], PixelArt.Surf.STONE)
	P.wall(b, front, 0.0, w, floor1, eave, m, 180)
	# upstairs: tall windows in pairs, a brick line under the eaves
	for x: float in [0.36, 0.86, w - 0.86, w - 0.36]:
		P.window(b, front, x, floor1 + 0.2, 0.24, 0.5, false, int(x * 7))
	for f: Array in all.slice(2):
		for x: float in [0.45, d - 0.45]:
			P.window(b, f[0], x, floor1 + 0.24, 0.22, 0.44, true, int(x * 5))
	for x: float in [0.5, 1.6, 2.7]:
		P.window(b, back, x, floor1 + 0.24, 0.24, 0.44, true, int(x * 5))
		P.window(b, back, x, 0.45, 0.24, 0.36, false, int(x * 5))
	P.window(b, left, d * 0.5, 0.42, 0.26, 0.4, true, 2)
	for f: Array in all:
		P.panel(b, f[0], 0.0, f[1], eave - 0.16, eave - 0.07, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	# the balcony along the front: a floor of planks on beam ends, a rail
	K.block(b, Transform3D(Basis(), front * Vector3(w * 0.5, floor1 - 0.04, 0.13)), Vector3(w + 0.08, 0.07, 0.32), K.WOOD, 190, K.mass(0.4, 1.6))
	for i in 9:
		var x := lerpf(0.02, w - 0.02, i / 8.0)
		if absf(x - w * 0.5) < 0.35:
			continue  # open where the loads go up
		K.beam(b, front * Vector3(x, floor1, 0.26), front * Vector3(x, floor1 + 0.24, 0.26), 0.05, K.WOOD, 192 + i, K.mass(0.9, 1.7))
	for s: Array in [[0.0, w * 0.5 - 0.4], [w * 0.5 + 0.4, w]]:
		K.beam(b, front * Vector3(s[0], floor1 + 0.22, 0.26), front * Vector3(s[1], floor1 + 0.22, 0.26), 0.06, K.WOOD, 205, K.mass(0.9, 1.6))
	# the roof: hipped, with a short ridge
	var o := 0.2
	var a := Vector3(x0 - o, eave, z1 + o)
	var c := Vector3(x1 + o, eave, z1 + o)
	var e := Vector3(x1 + o, eave, z0 - o)
	var g := Vector3(x0 - o, eave, z0 - o)
	var zm := (z0 + z1) * 0.5
	var r0 := Vector3(x0 + d * 0.42, ridge, zm)
	var r1 := Vector3(x1 - d * 0.42, ridge, zm)
	var rm := K.mass(eave - 0.4, ridge + 0.2)
	P.slope(b, a, c, r0, r1, 5, rm, 220)
	P.slope(b, e, g, r1, r0, 5, rm, 240)
	P.slope(b, c, e, r1, r1, 5, rm, 260)
	P.slope(b, g, a, r0, r0, 5, rm, 280)
	K.beam(b, r0, r1, 0.1, K.TILE.slice(1), 300, K.mass(ridge - 0.5, ridge + 0.1))
	for h: Array in [[a, r0], [g, r0], [c, r1], [e, r1]]:
		K.beam(b, h[0], h[1], 0.08, K.TILE, 301, rm)
	K.block(b, Transform3D(Basis(), Vector3(x0 + 0.75, ridge - 0.35, zm - 0.25)), Vector3(0.24, 0.6, 0.24), P.BRICK, 305)  # the chimney
	b.vent(Vector3(x0 + 0.75, ridge + 0.26, zm - 0.25), "hearth")
	_hoist(b, front, w * 0.5, floor1, eave)
	# flowers over the rail, a painted band along the balcony, a gilded dolphin's tail on each end of the ridge
	for x: float in [0.36, w - 0.36]:
		P.sill(b, front, x, floor1 + 0.2, 0.26, 306 + int(x))
	P.panel(b, front, 0.0, w * 0.5 - 0.42, floor1 - 0.09, floor1 - 0.02, 0.3, P.BLUE[2], PixelArt.Surf.PLASTER)
	P.panel(b, front, w * 0.5 + 0.42, w, floor1 - 0.09, floor1 - 0.02, 0.3, P.BLUE[2], PixelArt.Surf.PLASTER)
	for r2: Array in [[r0, -1.0], [r1, 1.0]]:
		var q: Vector3 = r2[0]
		K.beam(b, q, q + Vector3(r2[1] * 0.05, 0.2, 0), 0.08, T.BRONZE, 310)
		K.beam(b, q + Vector3(r2[1] * 0.05, 0.2, 0), q + Vector3(r2[1] * 0.17, 0.3, 0), 0.06, T.BRONZE, 311)
		K.beam(b, q + Vector3(r2[1] * 0.05, 0.2, 0), q + Vector3(r2[1] * -0.09, 0.31, 0), 0.06, T.BRONZE, 312)


## The crane in the house: a loft over the middle bay, its gable through the roof, a stout beam out of it with a
## pulley, the rope down to a crate in the air and back to a windlass at the foot of the arcade.
static func _hoist(b: Models.Builder, front: Transform3D, x: float, floor1: float, eave: float) -> void:
	var half := 0.42
	var top := eave + 0.5
	var peak := top + 0.36
	var deep := 1.0
	var z := 0.05
	var m := K.mass(0.4, peak)
	var f := front.translated_local(Vector3(x, 0, 0))
	P.panel(b, f, -half, half, eave - 0.2, top, z, P.WHITE[3], PixelArt.Surf.PLASTER)
	P.face(b, [f * Vector3(-half, top, z), f * Vector3(half, top, z), f * Vector3(0, peak, z)], P.WHITE[4], Vector3.BACK, PixelArt.Surf.PLASTER)
	for s in [-1.0, 1.0]:  # its cheeks and its two small slopes
		P.face(b, [f * Vector3(s * half, eave - 0.2, z), f * Vector3(s * half, eave - 0.2, -deep), f * Vector3(s * half, top, -deep), f * Vector3(s * half, top, z)], P.WHITE[1 if s > 0 else 2], Vector3(s, 0, 0), PixelArt.Surf.PLASTER)
		P.slope(b, f * Vector3(s * (half + 0.12), top - 0.08, z + 0.12), f * Vector3(s * (half + 0.12), top - 0.08, -deep), f * Vector3(0, peak + 0.04, z + 0.12), f * Vector3(0, peak + 0.04, -deep), 2, K.mass(eave - 0.4, peak), 320 + int(s))
		K.beam(b, f * Vector3(s * (half + 0.1), top - 0.1, z + 0.13), f * Vector3(0, peak, z + 0.13), 0.07, K.WOOD, 330, m)  # the gable's edge in wood
	# the loading doors: tall, dark, from the balcony up into the gable, in a wooden frame
	P.panel(b, f, -0.2, 0.2, floor1 + 0.04, top + 0.02, z + 0.015, K.HOLE)
	for s in [-1.0, 1.0]:
		K.beam(b, f * Vector3(s * 0.24, floor1, z + 0.03), f * Vector3(s * 0.24, top + 0.04, z + 0.03), 0.08, K.WOOD, 335, m)
		P.panel(b, f, s * 0.29, s * 0.46, floor1 + 0.1, eave - 0.12, z + 0.03, K.WOOD[1], PixelArt.Surf.BOARDS)  # the leaves folded back
	K.beam(b, f * Vector3(-0.28, top + 0.06, z + 0.04), f * Vector3(0.28, top + 0.06, z + 0.04), 0.09, K.WOOD, 337, m)
	# the beam and its struts
	var y := top + 0.17
	var tip := f * Vector3(0, y, 1.12)
	K.beam(b, f * Vector3(0, y, -0.2), tip, 0.13, K.WOOD, 340, K.mass(y - 0.4, y + 0.1))
	for s in [-1.0, 1.0]:
		K.beam(b, f * Vector3(s * 0.22, y - 0.5, z + 0.05), f * Vector3(0, y - 0.03, 0.72), 0.07, K.WOOD, 342, m)
	# the pulley, the rope, the crate
	var hub := tip + Vector3(0, -0.2, -0.1)
	K.cyl(b, hub - Vector3(0.05, 0, 0), hub + Vector3(0.05, 0, 0), 0.13, 0.13, K.WOOD, 345, m, 8, K.WOOD[4], K.WOOD[4])
	K.block(b, Transform3D(Basis(), hub - Vector3(0, 0.04, 0)), Vector3(0.14, 0.24, 0.07), K.METAL, 346)
	var load := Vector3(hub.x, 0.95, hub.z + 0.12)
	K.beam(b, hub + Vector3(0, 0, 0.12), load + Vector3(0, 0.62, 0), 0.05, P.ROPE, 347, K.mass(0, 2.6))
	for s in [-1.0, 1.0]:  # the sling
		K.beam(b, load + Vector3(0, 0.62, 0), load + Vector3(s * 0.18, 0.4, 0.05), 0.045, P.ROPE, 348, K.mass(0, 2.0))
	P.crate(b, load, 0.4, 0.3, 350)
	K.beam(b, hub + Vector3(0, 0, -0.12), Vector3(hub.x - 0.62, 0.55, front.origin.z + 0.06), 0.045, P.ROPE, 352, K.mass(0, 2.6))  # made fast at a post


# --- the roof on columns ---------------------------------------------------------------

## Goods in the dry: a lean-to of tiles against the house's side, high at the back, on pale columns, open in front.
static func _store(b: Models.Builder, x0: float, x1: float, z0: float, z1: float) -> void:
	var low := 1.28
	var high := 1.95
	var m := K.mass(low - 0.5, high + 0.1)
	P.slope(b, Vector3(x0 - 0.08, low, z1 + 0.18), Vector3(x1 + 0.14, low, z1 + 0.18), Vector3(x0 - 0.08, high, z0 - 0.1), Vector3(x1 + 0.14, high, z0 - 0.1), 6, m, 400)
	var under := [Vector3(x0, low - 0.09, z1 + 0.16), Vector3(x1 + 0.12, low - 0.09, z1 + 0.16), Vector3(x1 + 0.12, high - 0.09, z0 - 0.08), Vector3(x0, high - 0.09, z0 - 0.08)]
	P.face(b, under, K.WOOD[0], Vector3.DOWN)
	P.face(b, [Vector3(x1 + 0.13, low - 0.08, z1 + 0.18), Vector3(x1 + 0.13, low, z1 + 0.18), Vector3(x1 + 0.13, high, z0 - 0.1), Vector3(x1 + 0.13, high - 0.1, z0 - 0.1)], K.TILE[1], Vector3.RIGHT)
	# the back wall, plastered, dim under the roof
	P.panel(b, Transform3D(Basis(), Vector3(x0, 0, z0)), 0.0, x1 - x0, 0.0, high - 0.1, 0.0, P.WHITE[1], PixelArt.Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(x1, 0, z0 - 0.04)), 0.0, x1 - x0, 0.0, high - 0.05, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	K.beam(b, Vector3(x0, low - 0.14, z1), Vector3(x1 + 0.08, low - 0.14, z1), 0.12, K.WOOD, 410, K.mass(0.4, 1.6))
	for x: float in [x0 + 0.12, lerpf(x0, x1, 0.36), lerpf(x0, x1, 0.68), x1]:
		P.column(b, Vector3(x, 0, z1), low - 0.14, 420 + int(x * 5))
	P.column(b, Vector3(x1, 0, lerpf(z0, z1, 0.45)), low + 0.12, 440)
	K.beam(b, Vector3(x1, low - 0.12, z1), Vector3(x1, high - 0.18, z0), 0.1, K.WOOD, 445, K.mass(0.4, 1.8))
	# three groups of goods, air between them
	P.crate(b, Vector3(x0 + 0.42, 0, z1 - 0.5), 0.42, 0.08, 450)
	P.crate(b, Vector3(x0 + 0.4, 0, z1 - 1.0), 0.42, -0.1, 453)
	P.crate(b, Vector3(x0 + 0.44, 0.42, z1 - 0.78), 0.36, 0.25, 456)
	for i in 4:
		P.amphora(b, Vector3(x0 + 1.0 + (i % 2) * 0.3, 0, z1 - 0.95 + (i / 2) * 0.32), Vector3(0, 1, -0.1).normalized(), 460 + i * 5)
	for i in 3:
		K.lump(b, Vector3(x1 - 0.55 + (i % 2) * 0.3 - (0.15 if i == 2 else 0.0) * -1.0, 0.17 if i == 2 else 0.0, z1 - 0.62 - (0.02 * i)), Vector3(0.18, 0.22, 0.15), K.SACK, 485 + i, null, 7, 2)


# --- the pier --------------------------------------------------------------------------

## All timber and rope (user, 2026-12-22: "more wood elements with rope on the pier ... crates and ropes and stuff").
## Stout piles stand up through both edges, bound with rope, ropes slung from one to the next. Its left side is where
## ships lie, so the goods stand on the right and at the end, and the way down the middle stays free.
static func _pier(b: Models.Builder) -> void:
	var z0 := DEEP - 0.02
	var z1 := 7.95
	var w := 0.74
	var y := 0.0
	var m := K.mass(-0.7, 0.35)
	var X := PIER_X
	var n := 21
	for i in n:  # the deck: broad planks across, each its own tone, some a little longer
		var a := lerpf(z0, z1, float(i) / n) + 0.008
		var c := lerpf(z0, z1, float(i + 1) / n) - 0.008
		var l := w + K.rnd(i, 501) * 0.05
		var r := w + K.rnd(i, 502) * 0.05
		var tone: Color = P.DECK[[2, 3, 2, 3, 3, 4, 2][int(K.rnd(i, 503) * 6.99)]]
		P.face(b, [Vector3(X - l, y, a), Vector3(X + r, y, a), Vector3(X + r, y, c), Vector3(X - l, y, c)], tone, Vector3.UP)
		for s: Array in [[-l, Vector3.LEFT], [r, Vector3.RIGHT]]:
			P.face(b, [Vector3(X + s[0], y, a), Vector3(X + s[0], y, c), Vector3(X + s[0], y - 0.06, c), Vector3(X + s[0], y - 0.06, a)], P.DECK[1], s[1])
	P.face(b, [Vector3(X - w, y, z1), Vector3(X + w, y, z1), Vector3(X + w, y - 0.07, z1), Vector3(X - w, y - 0.07, z1)], P.DECK[1], Vector3.BACK)
	P.face(b, [Vector3(X - w, y - 0.012, z0), Vector3(X + w, y - 0.012, z0), Vector3(X + w, y - 0.012, z1), Vector3(X - w, y - 0.012, z1)], P.DECK[1], Vector3.UP)  # dark between the planks
	for s in [-1.0, 1.0]:  # long timbers under both edges
		K.beam(b, Vector3(X + s * (w - 0.06), y - 0.19, z0), Vector3(X + s * (w - 0.06), y - 0.19, z1 - 0.03), 0.14, K.BARK, 505, m)
	var posts := [5.25, 6.1, 6.95, 7.8]
	for k in posts.size():
		var z: float = posts[k]
		K.beam(b, Vector3(X - w - 0.04, y - 0.3, z), Vector3(X + w + 0.04, y - 0.3, z), 0.12, K.BARK, 510 + k, m)
		for s in [-1.0, 1.0]:
			var tall := 0.42 + K.rnd(k * 2 + int(s), 511) * 0.1
			var at := Vector3(X + s * (w + 0.03), 0, z)
			K.cyl(b, at + Vector3(0, -1.7, 0), at + Vector3(0, tall, 0), 0.105, 0.095, K.BARK, 512 + k * 2 + int(s), m, 7, null, K.WOOD[4], 0.3)
			K.cyl(b, at + Vector3(0, tall - 0.24, 0), at + Vector3(0, tall - 0.1, 0), 0.13, 0.13, P.ROPE, 520 + k, K.mass(-0.3, 0.6), 7, P.ROPE[1], P.ROPE[3])  # bound with rope
			if k > 0:
				var before := Vector3(X + s * (w + 0.03), 0, posts[k - 1])
				if s > 0 or k == 2:  # on the ships' side only one length, the rest open to step across
					P.rope(b, before + Vector3(0, 0.3, 0), at + Vector3(0, tall - 0.17, 0), 0.13, 530 + k)
	for k in 3:  # crossed braces down to the water, seen from the side
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(X + s * (w - 0.02), y - 0.32, posts[k]), Vector3(X + s * (w - 0.02), y - 1.1, posts[k + 1]), 0.07, K.BARK, 540 + k, m)
	for z: float in [5.7, 7.35]:  # rope fenders hanging on the ships' side
		K.cyl(b, Vector3(X - w - 0.1, -0.08, z), Vector3(X - w - 0.1, -0.36, z), 0.08, 0.08, P.ROPE, 545, K.mass(-0.6, 0.0), 6, P.ROPE[3], P.ROPE[0])
	# the net rack, near the quay on the right, turned to the front: two posts, a rail, a net over it, red corks
	var nz := 5.42
	for x: float in [X - 0.02, X + 0.62]:
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(x, y, nz + s * 0.2), Vector3(x, y + 0.9, nz), 0.08, K.WOOD, 550, K.mass(-0.4, 1.0))
	K.beam(b, Vector3(X - 0.12, y + 0.9, nz), Vector3(X + 0.72, y + 0.9, nz), 0.09, K.WOOD, 552, K.mass(0, 0.9))
	for i in 6:  # its meshes: light and dark in turn, hanging in a belly
		for k in 7:
			var q := []
			for c: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var u: float = c[0] / 6.0
				var v: float = c[1] / 7.0
				q.append(Vector3(X + 0.02 + u * 0.56, y + 0.9 - v * (0.68 + 0.08 * sin(u * 7.0)), nz + 0.05 + sin(v * PI * 0.6) * 0.24))
			P.face(b, q, P.NET[3 if (i + k) % 2 else 0], Vector3(0, 0.4, 1))
	for i in 4:
		K.block(b, Transform3D(Basis(), Vector3(X + 0.08 + i * 0.15, y + 0.86, nz + 0.07)), Vector3(0.07, 0.08, 0.06), [K.RED[2], K.RED[2], K.RED[4], K.RED[4], K.RED[4]], 560 + i)
	# crates, big ones, stacked on the right halfway out, a barrel, a coil of rope beside them
	P.crate(b, Vector3(X + 0.42, y, 6.2), 0.42, 0.1, 570)
	P.crate(b, Vector3(X + 0.44, y, 6.68), 0.38, -0.15, 573)
	P.crate(b, Vector3(X + 0.43, y + 0.42, 6.28), 0.32, 0.35, 576)
	P.coil(b, Vector3(X - 0.05, y, 6.85), 0.2, 580)
	# at the end: two barrels, a coil, a basket of fish, a heap of net; the lamp on its post
	P.barrel(b, Vector3(X + 0.42, y, 7.5), 585)
	P.barrel(b, Vector3(X + 0.06, y, 7.66), 590)
	P.coil(b, Vector3(X - 0.4, y, 7.5), 0.19, 595)
	K.drum(b, Vector3(X - 0.44, y, 6.42), 0.14, 0.18, 0.18, K.THATCH, 600, K.METAL[4], 8)
	for i in 3:  # silver fish lying over its rim
		K.beam(b, Vector3(X - 0.54 + i * 0.09, y + 0.2, 6.34 + (i % 2) * 0.05), Vector3(X - 0.5 + i * 0.07, y + 0.22, 6.52), 0.05, [K.METAL[3], K.METAL[4], Color("bcc4c4"), Color("bcc4c4"), Color("bcc4c4")], 603 + i)
	var lamp := Vector3(X - w - 0.03, 0, 7.8)
	K.beam(b, lamp + Vector3(0, 0.4, 0), lamp + Vector3(0, 1.05, 0), 0.08, K.WOOD, 610, K.mass(0, 1.1))
	K.beam(b, lamp + Vector3(-0.02, 1.02, 0), lamp + Vector3(0.32, 1.02, 0), 0.07, K.WOOD, 611, K.mass(0.4, 1.1))
	K.block(b, Transform3D(Basis(), lamp + Vector3(0.28, 0.76, 0)), Vector3(0.14, 0.17, 0.14), K.GLOW, 612, K.mass(0.2, 0.9))
	K.block(b, Transform3D(Basis(), lamp + Vector3(0.28, 0.93, 0)), Vector3(0.19, 0.05, 0.19), K.METAL, 613)
	# a ladder down to the boat, and a line to it
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(X + w + 0.1, 0.12, 6.52 + s * 0.13), Vector3(X + w + 0.16, -0.8, 6.52 + s * 0.13), 0.06, K.WOOD, 620, m)
	for i in 3:
		K.beam(b, Vector3(X + w + 0.12, -0.06 - i * 0.17, 6.4), Vector3(X + w + 0.12, -0.06 - i * 0.17, 6.64), 0.05, K.WOOD, 622, m)


## The harbour's rowing boat, afloat at y 0, its bow toward +z: a planked hull, two thwarts, the oars laid in.
static func boat(b: Models.Builder) -> void:
	var l := 0.95
	var n := 8
	var m := K.mass(-0.25, 0.3)
	var rim := func(t: float) -> Vector3: return Vector3(0.3 * pow(sin(PI * clampf(t * 0.86 + 0.14, 0.0, 1.0)), 0.7), 0.17 + 0.12 * pow(absf(t * 2.0 - 1.0), 2.5), (t * 2.0 - 1.0) * l)
	for i in n:
		var p: Vector3 = rim.call(float(i) / n)
		var q: Vector3 = rim.call(float(i + 1) / n)
		for s in [-1.0, 1.0]:
			var out := Vector3(s, 0, 0)
			var pr := p * Vector3(s, 1, 1)
			var qr := q * Vector3(s, 1, 1)
			var pk := Vector3(pr.x * 0.6, -0.15, pr.z * 0.92)
			var qk := Vector3(qr.x * 0.6, -0.15, qr.z * 0.92)
			P.face(b, [pr, qr, qk, pk], K.WOOD[1 + i % 2], out)
			P.face(b, [pr * Vector3(0.84, 1, 0.97), qr * Vector3(0.84, 1, 0.97), Vector3(qk.x * 0.8, 0.02, qk.z), Vector3(pk.x * 0.8, 0.02, pk.z)], K.WOOD[2], -out)
			P.face(b, [pr, qr, qr * Vector3(0.84, 1, 0.97), pr * Vector3(0.84, 1, 0.97)], K.WOOD[4], Vector3.UP)
		P.face(b, [Vector3(-p.x * 0.8, 0.03, p.z), Vector3(p.x * 0.8, 0.03, p.z), Vector3(q.x * 0.8, 0.03, q.z), Vector3(-q.x * 0.8, 0.03, q.z)], K.WOOD[1], Vector3.UP)
	var st: Vector3 = rim.call(0.0)
	for s in [-1.0, 1.0]:  # the stern board, inside and out
		P.face(b, [st * Vector3(-1, 1, 1), st, Vector3(st.x * 0.6, -0.15, st.z * 0.92), Vector3(-st.x * 0.6, -0.15, st.z * 0.92)], K.WOOD[2], Vector3(0, 0, s))
	for z: float in [-0.4, 0.2]:
		K.block(b, Transform3D(Basis(), Vector3(0, 0.1, z)), Vector3(0.5, 0.05, 0.14), K.WOOD, 640, m)
	for s in [-1.0, 1.0]:
		K.beam(b, Vector3(s * 0.1, 0.2, -0.75), Vector3(s * 0.13, 0.22, 0.62), 0.05, K.WOOD, 641, K.mass(-0.3, 0.3))
	K.face_round(b, Vector3(0, 0.06, -0.62), Vector3.UP, 0.12, K.SACK[3], 643, 7)
