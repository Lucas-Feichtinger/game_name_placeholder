extends RefCounted
## The tier 1 houses, 2x2, four looks (variant 0 to 3): how plain people lived in old Greece. Walls of mud brick under
## pale plaster on a foot of stones, small high windows, life in a yard rather than indoors.
## 0. the yard house (references/5ec6bd08….jpg, after Olynthos): a tiled house across the back, a porch on wooden posts, a
##    yard behind a low wall with a clay oven, a jar and a tree.
## 1. the flat-roofed house (references/8fd0dc58….jpg): two white blocks, a roof terrace with washing on a line, a ladder
##    up to it, beam ends in the walls, a red awning over the door.
## 2. the tall house (references/78be2d8b….jpg): two floors, a low wing, a vine arbour, vegetables.
## 3. the farmer's house: long and low, of field stone with whitewash round its door and windows, an open
##    stable at its end; hens in a woven pen, a hay stack. (It was a round straw hut for an hour: "looks
##    like a hut, not a greek farmers house", user, 2026-12-22.)
## Four more, because a city of four "looks pretty boring" (user, 2026-12-22):
## 4. the corner house: two wings round a yard with a well.
## 5. the dove house: long and low, beside it a slim white tower full of pigeon holes.
## 6. two little houses, one flat, one under straw, washing strung between them.
## 7. the straw house: a broad gable to the street under a deep roof of straw, a wood store at its side.
## Two more (user, 2026-12-24: "yes work on that polishing"):
## 8. the garden house: one room and a big walled garden with rows of vines, under a gate with a little roof of its own.
## 9. the stair house: a stable of field stones below, over it a plastered floor that juts out on beams, stone steps up.
## `e` (0 to 2) changes what stands in the yard and which tree; Models.building dyes roofs, walls and doors on top.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const Trees := preload("res://scripts/trees.gd")

const LEAF := [Color("3f5c34"), Color("50703c"), Color("668646"), Color("7e9c54"), Color("97b066")]


static func build(b: Models.Builder, _tier: int, variant: int, _far: int) -> void:
	var e := variant / 10 % 3
	match variant % 10:
		0: _yard_house(b, e)
		1: _flat_house(b, e)
		2: _tall_house(b, e)
		3: _farm_house(b, e)
		4: _corner_house(b, e)
		5: _dove_house(b, e)
		6: _two_houses(b, e)
		7: _straw_house(b, e)
		8: _garden_house(b, e)
		9: _stair_house(b, e)


static func _yard_house(b: Models.Builder, e: int) -> void:
	var h := 0.98
	var m := K.mass(-0.3, 1.3)
	var x0 := -1.4
	var x1 := 1.3
	var z0 := -1.4
	var z1 := -0.4
	var s: Array = P.room(b, x0, x1, z0, z1, 0.0, h, m, 10)
	P.gable(b, x0, x1, z0, z1, h, 0.46, "x", 30)
	P.chimney(b, Vector3(-0.9, h + 0.1, -1.05), 0.46, 45)
	P.sill(b, s[0][0], 0.42, 0.46, 0.22, 47)
	P.window(b, s[0][0], 0.42, 0.46, 0.22, 0.28, true, 1)
	P.door(b, s[0][0], 1.35, 0.34, 0.68, 50, P.BLUE)
	P.window(b, s[0][0], 2.2, 0.42, 0.2, 0.28, false, 2)
	P.window(b, s[2][0], 0.5, 0.46, 0.2, 0.26, true, 3)
	P.window(b, s[3][0], 0.5, 0.46, 0.2, 0.26, true, 4)
	for x: float in [0.6, 1.9]:
		P.window(b, s[1][0], x, 0.46, 0.2, 0.26, true, 5)
	# the porch, tiles on three rough posts
	P.lean(b, -0.42, 1.38, -0.42, 0.2, 0.94, 0.74, 60)
	for x: float in [-0.34, 0.48, 1.3]:
		K.beam(b, Vector3(x, 0, 0.12), Vector3(x, 0.7, 0.12), 0.085, K.WOOD, 65, m)
	P.pithos(b, Vector3(1.05, 0, -0.12), 0.6, 0.06, true, 70)
	# the yard wall with its gap for a gate
	P.yard_wall(b, Vector3(-1.45, 0, -0.35), Vector3(-1.45, 0, 1.4), 0.32, 80)
	P.yard_wall(b, Vector3(-1.45, 0, 1.42), Vector3(-0.3, 0, 1.42), 0.32, 95)
	P.yard_wall(b, Vector3(0.4, 0, 1.42), Vector3(1.45, 0, 1.42), 0.32, 110)
	P.yard_wall(b, Vector3(1.45, 0, 1.4), Vector3(1.45, 0, 0.3), 0.32, 125)
	for x: float in [-0.28, 0.38]:
		K.beam(b, Vector3(x, 0, 1.42), Vector3(x, 0.62, 1.42), 0.1, K.WOOD, 140, m)
	# a domed oven, a tree in the corner
	match e:
		0: _oven(b, Vector3(1.0, 0, 0.78), 150)
		1: _beds(b, Vector3(1.04, 0, 0.8), 0.5, 2, 150)
		2: _wood_pile(b, Vector3(1.08, 0, 0.86), 150)
	Trees.into(b, ["strawberry", "fig", "olive"][e], 0, Vector3(-1.0, 0, 0.72), [1.15, 0.98, 1.15][e])
	b.spot = Vector3(0.05, 0, 0.75)


static func _oven(b: Models.Builder, at: Vector3, salt: int) -> void:
	K.drum(b, at, 0.32, 0.31, 0.12, P.FIELD, salt, P.FIELD[3], 9, K.mass(-0.2, 0.5))
	K.lump(b, at + Vector3(0, 0.12, 0), Vector3(0.27, 0.32, 0.25), K.CLAY, salt + 1, K.mass(-0.2, 0.5), 9, 3)
	P.face(b, [at + Vector3(-0.1, 0.13, 0.265), at + Vector3(0.1, 0.13, 0.265), at + Vector3(0.08, 0.29, 0.25), at + Vector3(-0.08, 0.29, 0.25)], K.HOLE, Vector3.BACK)
	P.face(b, [at + Vector3(-0.07, 0.135, 0.27), at + Vector3(0.07, 0.135, 0.27), at + Vector3(0.0, 0.21, 0.27)], K.GLOW[3], Vector3.BACK)
	b.vent(at + Vector3(0, 0.44, 0), "hearth")


static func _flat_house(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.3, 1.75)
	var hi := 1.62
	var lo := 0.96
	var a: Array = P.room(b, -1.4, -0.08, -1.4, -0.22, 0.0, hi, m, 10)
	var c: Array = P.room(b, -0.08, 1.36, -1.3, -0.3, 0.0, lo, m, 30)
	_flat_roof(b, -1.4, -0.08, -1.4, -0.22, hi, 50)
	_flat_roof(b, -0.08, 1.36, -1.3, -0.3, lo, 60)
	for i in 4:  # beam ends under the roofs
		K.beam(b, Vector3(-1.2 + i * 0.31, hi - 0.16, -0.3), Vector3(-1.2 + i * 0.31, hi - 0.16, -0.1), 0.08, K.WOOD, 70 + i, m)
	P.window(b, a[0][0], 0.36, 1.02, 0.2, 0.32, true, 1)
	P.window(b, a[0][0], 0.96, 1.02, 0.2, 0.32, true, 1)
	P.door(b, a[0][0], 0.66, 0.36, 0.68, 80, K.WOOD)
	P.window(b, a[2][0], 0.6, 1.0, 0.2, 0.3, true, 2)
	P.window(b, a[1][0], 0.66, 1.0, 0.2, 0.3, true, 2)
	P.window(b, c[0][0], 1.1, 0.42, 0.22, 0.28, false, 3)
	P.window(b, c[3][0], 0.5, 0.42, 0.2, 0.28, true, 3)
	P.window(b, c[1][0], 0.7, 0.42, 0.2, 0.28, true, 3)
	# on the upper roof: mats with fruit in the sun, a jar in the corner, the hatch down
	K.block(b, Transform3D(Basis(Vector3.UP, 0.1), Vector3(-1.0, hi + 0.02, -0.62)), Vector3(0.46, 0.04, 0.34), K.REED, 101, K.mass(hi - 0.3, hi + 0.1))
	K.lump(b, Vector3(-1.0, hi + 0.05, -0.62), Vector3(0.17, 0.06, 0.12), P.OCHRE if e != 1 else P.BRICK, 102, null, 7, 2)
	K.block(b, Transform3D(Basis(), Vector3(-0.42, hi + 0.02, -0.6)), Vector3(0.32, 0.08, 0.32), K.WOOD, 103, K.mass(hi - 0.3, hi + 0.2))
	P.pithos(b, Vector3(-1.14, hi + 0.02, -1.12), 0.4, 0.0, true, 104)
	P.amphora(b, Vector3(-0.8, hi + 0.02, -1.16), Vector3.UP, 108)
	P.sill(b, a[0][0], 0.96, 1.02, 0.2, 112)
	# the awning over the lower door, red cloth on two sticks
	P.door(b, c[0][0], 0.42, 0.32, 0.64, 85, K.WOOD, true)
	for x: float in [0.08, 0.72]:
		K.beam(b, Vector3(x, 0, 0.18), Vector3(x, 0.66, 0.18), 0.055, K.WOOD, 90, m)
	for i in 5:
		var xa := 0.02 + i * 0.152
		P.face(b, [Vector3(xa, 0.64, 0.24), Vector3(xa + 0.152, 0.64, 0.24), Vector3(xa + 0.152, 0.84, -0.28), Vector3(xa, 0.84, -0.28)], K.RED[2] if i % 2 == 0 else P.WHITE[4], Vector3(0, 1, 0.4), PixelArt.Surf.PLASTER)
	# on the terrace: washing on a line, a jar; the ladder up to it
	var z := -0.82
	if e == 0:
		for x: float in [0.12, 1.24]:
			K.beam(b, Vector3(x, lo, z), Vector3(x, lo + 0.62, z), 0.05, K.WOOD, 95, K.mass(lo - 0.4, lo + 0.7))
		P.rope(b, Vector3(0.12, lo + 0.58, z), Vector3(1.24, lo + 0.58, z), 0.05, 97)
	elif e == 1:  # a roof of reeds on four sticks
		for x: float in [0.08, 1.2]:
			for zz: float in [-1.16, -0.46]:
				K.beam(b, Vector3(x, lo, zz), Vector3(x, lo + 0.6, zz), 0.055, K.WOOD, 95, K.mass(lo - 0.4, lo + 0.7))
		P.lean(b, -0.02, 1.32, -1.26, -0.36, lo + 0.72, lo + 0.56, 96, K.REED, 3)
	else:  # figs drying on mats, jars
		for x: float in [0.32, 0.86]:
			K.block(b, Transform3D(Basis(), Vector3(x, lo + 0.02, -0.72)), Vector3(0.42, 0.04, 0.5), K.REED, 95, K.mass(lo - 0.3, lo + 0.1))
			K.lump(b, Vector3(x, lo + 0.06, -0.72), Vector3(0.16, 0.06, 0.2), P.OCHRE, 96)
		P.amphora(b, Vector3(1.2, lo + 0.02, -1.08), Vector3.UP, 97)
		P.amphora(b, Vector3(0.98, lo + 0.02, -1.14), Vector3.UP, 98)
	for q: Array in [] if e else [[0.22, 0.3, 0.36, P.BLUE], [0.56, 0.2, 0.28, P.WHITE], [0.82, 0.32, 0.38, P.OCHRE]]:
		P.face(b, [Vector3(q[0], lo + 0.56, z + 0.03), Vector3(q[0] + q[1], lo + 0.55, z + 0.03), Vector3(q[0] + q[1], lo + 0.56 - q[2], z + 0.06), Vector3(q[0], lo + 0.56 - q[2], z + 0.06)], q[3][3], Vector3(0, 0.3, 1), PixelArt.Surf.PLASTER)
		P.face(b, [Vector3(q[0], lo + 0.56, z + 0.02), Vector3(q[0] + q[1], lo + 0.55, z + 0.02), Vector3(q[0] + q[1], lo + 0.56 - q[2], z + 0.05), Vector3(q[0], lo + 0.56 - q[2], z + 0.05)], q[3][2], Vector3(0, 0.3, -1), PixelArt.Surf.PLASTER)
	P.ladder(b, Vector3(1.12, 0, 0.22), Vector3(1.12, lo + 0.22, -0.26), 100, 5)
	# in front: a bench with jars, a little olive, a low bed of herbs
	K.block(b, Transform3D(Basis(Vector3.UP, 0.25), Vector3(-1.05, 0, 0.42)), Vector3(0.62, 0.2, 0.22), P.FIELD, 110, K.mass(-0.3, 0.5))
	P.amphora(b, Vector3(-1.2, 0.2, 0.44), Vector3.UP, 113)
	P.amphora(b, Vector3(-0.92, 0.2, 0.38), Vector3.UP, 118)
	_beds(b, Vector3(1.0, 0, 1.1), 0.62, 2, 125)
	Trees.into(b, ["olive", "almond", "cypress"][e], 0, Vector3(-1.05, 0, 1.12), [1.05, 1.0, 1.6][e])
	b.spot = Vector3(0.05, 0, 0.75)


## A roof of beaten earth behind a low parapet.
static func _flat_roof(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, salt: int) -> void:
	P.face(b, [Vector3(x0, y + 0.02, z0), Vector3(x1, y + 0.02, z0), Vector3(x1, y + 0.02, z1), Vector3(x0, y + 0.02, z1)], K.EARTH[4], Vector3.UP, PixelArt.Surf.PLASTER)
	var m := K.mass(y - 0.8, y + 0.2)
	for q: Array in [[Vector3((x0 + x1) * 0.5, y, z1 - 0.05), Vector3(x1 - x0 + 0.04, 0.13, 0.12)], [Vector3((x0 + x1) * 0.5, y, z0 + 0.05), Vector3(x1 - x0 + 0.04, 0.13, 0.12)],
			[Vector3(x0 + 0.05, y, (z0 + z1) * 0.5), Vector3(0.12, 0.13, z1 - z0)], [Vector3(x1 - 0.05, y, (z0 + z1) * 0.5), Vector3(0.12, 0.13, z1 - z0)]]:
		K.block(b, Transform3D(Basis(), q[0]), q[1], P.WHITE, salt, m, 0.05)


## Vegetables in rows on dug earth, an edge of stones.
static func _beds(b: Models.Builder, at: Vector3, w: float, rows: int, salt: int) -> void:
	for r in rows:
		var z := at.z + (r - (rows - 1) * 0.5) * 0.34
		K.block(b, Transform3D(Basis(), Vector3(at.x, -0.02, z)), Vector3(w + 0.16, 0.08, 0.24), K.EARTH.slice(0, 4), salt + r, K.mass(-0.1, 0.15))
		var n := roundi(w / 0.17)
		for i in n:
			K.lump(b, Vector3(at.x + (i - (n - 1) * 0.5) * 0.17, 0.05, z), Vector3(0.075, 0.11 + 0.04 * (r % 2), 0.075), LEAF, salt + 5 + i + r * 9, null, 5, 2)


## Split wood, stacked between two stakes.
static func _wood_pile(b: Models.Builder, at: Vector3, salt: int) -> void:
	for x: float in [-0.36, 0.36]:
		K.beam(b, at + Vector3(x, 0, 0), at + Vector3(x, 0.5, 0), 0.06, K.WOOD, salt, K.mass(-0.2, 0.6))
	for r in 3:
		for i in 4 - r % 2:
			var p := at + Vector3((i - (3 - r % 2) * 0.5) * 0.165, 0.07 + r * 0.13, 0)
			K.trunk(b, p - Vector3(0, 0, 0.17), p + Vector3(0, 0, 0.17), 0.075, salt + r * 4 + i, K.mass(-0.2, 0.6), 1, 6)


static func _tall_house(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.3, 1.9)
	var hi := 1.72
	var lo := 0.92
	var a: Array = P.room(b, -1.38, -0.12, -1.38, -0.3, 0.0, hi, m, 10)
	P.gable(b, -1.38, -0.12, -1.38, -0.3, hi, 0.42, "z", 30)
	var c: Array = P.room(b, -0.12, 1.32, -1.32, -0.62, 0.0, lo, m, 45)
	P.lean(b, -0.1, 1.44, -1.44, -0.5, 1.3, 0.9, 60, K.TILE, 4)
	P.panel(b, c[1][0], 0.0, 1.44, lo, 1.22, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	P.face(b, [Vector3(1.32, lo, -0.62), Vector3(1.32, lo, -1.32), Vector3(1.32, 1.22, -1.32)], P.WHITE[2], Vector3.RIGHT, PixelArt.Surf.PLASTER)
	# a brick band between the floors, windows, doors
	P.panel(b, a[0][0], 0.0, 1.26, 0.94, 1.02, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	P.panel(b, a[2][0], 0.0, 1.08, 0.94, 1.02, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	for x: float in [0.33, 0.93]:
		P.window(b, a[0][0], x, 1.14, 0.22, 0.34, true, 1)
	P.door(b, a[0][0], 0.78, 0.36, 0.68, 70, P.BLUE)
	P.window(b, a[0][0], 0.3, 0.42, 0.2, 0.28, false, 2)
	P.window(b, a[2][0], 0.54, 1.14, 0.2, 0.32, true, 2)
	P.window(b, a[1][0], 0.63, 1.14, 0.2, 0.32, true, 2)
	P.window(b, a[3][0], 0.3, 1.2, 0.2, 0.28, false, 2)
	P.door(b, c[0][0], 0.95, 0.32, 0.62, 75, K.WOOD)
	P.window(b, c[0][0], 0.48, 0.4, 0.2, 0.26, false, 3)
	P.window(b, c[1][0], 0.7, 0.42, 0.2, 0.28, true, 3)
	P.window(b, c[3][0], 0.35, 0.42, 0.2, 0.28, true, 3)
	P.chimney(b, Vector3(0.95, 1.05, -1.1), 0.42, 85)
	P.sill(b, a[0][0], 0.33, 1.14, 0.22, 87)
	# a bench of stone by the door
	K.block(b, Transform3D(Basis(), Vector3(-0.98, 0, -0.1)), Vector3(0.5, 0.2, 0.2), P.FIELD, 90, K.mass(-0.3, 0.5))
	# right of it the arbour: four posts, a table under the vine
	for x: float in [0.32, 1.32]:
		for z: float in [-0.12, 0.62]:
			K.beam(b, Vector3(x, 0, z), Vector3(x, 0.78, z), 0.07, K.WOOD, 100, m)
	for z: float in [-0.12, 0.62]:
		K.beam(b, Vector3(0.22, 0.8, z), Vector3(1.42, 0.8, z), 0.07, K.WOOD, 102, m)
	for i in 4:
		K.beam(b, Vector3(0.38 + i * 0.29, 0.86, -0.22), Vector3(0.38 + i * 0.29, 0.86, 0.72), 0.05, K.WOOD, 104, m)
	if e == 1:  # reeds instead of the vine
		P.lean(b, 0.2, 1.46, -0.26, 0.76, 0.98, 0.9, 106, K.REED, 3)
	for q: Array in [] if e == 1 else [[0.5, 0.02, 1.0], [0.9, 0.1, 0.9], [1.22, 0.42, 0.8]]:
		K.bush(b, Vector3(q[0], 0.8, q[1]), q[2] * 0.75, ["plane", "plane", "judas"][e])
	K.block(b, Transform3D(Basis(), Vector3(0.82, 0, 0.42)), Vector3(0.42, 0.26, 0.26), K.WOOD, 108, K.mass(-0.2, 0.4))
	_beds(b, Vector3(0.78, 0, 1.22), 0.86, 1, 110)
	P.pithos(b, Vector3(0.02, 0, -0.38), 0.5, 0.05, true, 125)
	Trees.into(b, ["almond", "strawberry", "olive"][e], 0, Vector3(-1.12, 0, 1.12), [0.9, 1.0, 1.0][e])
	b.spot = Vector3(-0.45, 0, 0.45)


static func _farm_house(b: Models.Builder, e: int) -> void:
	var h := 1.02
	var m := K.mass(-0.3, 1.2)
	var x0 := -1.4
	var x1 := 0.42
	var z0 := -1.38
	var z1 := -0.3
	var s := P.sides(x0, x1, z0, z1)
	for f: Array in s:  # field stones, lighter toward the eaves, bigger ones at the corners
		var n := roundi(f[1] / 0.5)
		for i in n:
			P.panel(b, f[0], f[1] * i / n, f[1] * (i + 1) / n, -0.3, 0.45, 0.0, P.FIELD[1 + int(K.rnd(i, 10) * 1.99)], PixelArt.Surf.ROCK)
			P.panel(b, f[0], f[1] * i / n, f[1] * (i + 1) / n, 0.45, h, 0.0, P.FIELD[2 + int(K.rnd(i, 11) * 1.99)], PixelArt.Surf.ROCK)
		for x: float in [0.0, f[1] - 0.16]:
			for k in 3:
				P.panel(b, f[0], x, x + 0.16, k * 0.3, k * 0.3 + 0.24, 0.02, P.WALL[3 + k % 2], PixelArt.Surf.PLASTER)
	P.gable(b, x0, x1, z0, z1, h, 0.46, "x", 30, P.FIELD)
	P.chimney(b, Vector3(-0.95, h + 0.12, -1.05), 0.44, 50)
	# whitewash round the door and the windows, blue shutters and door
	P.panel(b, s[0][0], 0.64, 1.16, 0.0, 0.8, 0.015, P.WHITE[4], PixelArt.Surf.PLASTER)
	P.door(b, s[0][0], 0.9, 0.34, 0.66, 55, P.BLUE)
	for q: Array in [[s[0][0], 0.32], [s[0][0], 1.5], [s[1][0], 0.5], [s[1][0], 1.3], [s[2][0], 0.54]]:
		P.panel(b, q[0], q[1] - 0.18, q[1] + 0.18, 0.36, 0.78, 0.01, P.WHITE[4], PixelArt.Surf.PLASTER)
		P.window(b, q[0], q[1], 0.44, 0.2, 0.26, false, 3)
	# the stable at its end: tiles on posts, straw on the ground, a manger
	P.lean(b, x1 + 0.02, 1.5, z0 + 0.05, z1 + 0.05, 1.05, 0.76, 60)
	for x: float in [0.98, 1.42]:
		K.beam(b, Vector3(x, 0, z1 - 0.02), Vector3(x, 0.72, z1 - 0.02), 0.09, K.WOOD, 65, m)
	P.panel(b, Transform3D(Basis(), Vector3(x1, 0, z0 + 0.1)), 0.0, 1.05, -0.2, 0.96, 0.0, P.FIELD[1], PixelArt.Surf.ROCK)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(1.47, 0, z0 + 0.06)), 0.0, 1.05, -0.2, 0.98, 0.0, P.FIELD[2], PixelArt.Surf.ROCK)
	K.lump(b, Vector3(0.82, 0, -0.72), Vector3(0.3, 0.3, 0.24), K.GRAIN, 70)
	K.block(b, Transform3D(Basis(), Vector3(1.24, 0, -0.62)), Vector3(0.24, 0.24, 0.4), K.WOOD, 72, K.mass(-0.2, 0.5))
	K.beam(b, Vector3(-1.05, 0, 0.12), Vector3(-0.98, 0.92, -0.26), 0.05, K.WOOD, 75)  # a rake and a fork by the wall
	K.beam(b, Vector3(-1.22, 0, 0.1), Vector3(-1.2, 0.86, -0.26), 0.05, K.WOOD, 76)
	# the hay stack on its pole
	var y := Vector3(-1.1, 0, 1.0)
	if e:
		Trees.into(b, ["", "fig", "poplar"][e], 0, y, [0.0, 0.84, 1.8][e])
		if e == 1:
			_beds(b, Vector3(0.88, 0, 0.66), 0.72, 3, 110)
		else:
			_wood_pile(b, Vector3(1.0, 0, 0.3), 110)
			P.turned(b, Vector3(0.6, 0, 0.98), 1.75, func() -> void: P.cart(b, 130, true))
		P.pithos(b, Vector3(0.28, 0, -0.06), 0.5, 0.06, false, 190)
		b.spot = Vector3(-0.35, 0, 0.42)
		return
	K.cyl(b, y, y + Vector3(0, 0.42, 0), 0.36, 0.42, K.GRAIN, 110, K.mass(-0.3, 1.1), 9, null, null, 0.4)
	K.cyl(b, y + Vector3(0, 0.42, 0), y + Vector3(0, 1.0, 0), 0.42, 0.05, K.GRAIN, 112, K.mass(-0.3, 1.1), 9, null, null, 0.4)
	K.beam(b, y + Vector3(0, 0.9, 0), y + Vector3(0, 1.26, 0), 0.055, K.WOOD, 114)
	# the pen: a woven fence round it, three hens
	var last := Vector3.ZERO
	for i in 8:
		var a := -0.3 + i * 0.66
		var p := Vector3(0.88 + sin(a) * 0.55, 0, 0.62 + cos(a) * 0.5)
		K.beam(b, p - Vector3(0, 0.1, 0), p + Vector3(0, 0.36, 0), 0.055, K.WOOD, 120 + i, K.mass(-0.2, 0.4))
		if i > 0:
			for k in 2:
				K.beam(b, last + Vector3(0, 0.1 + k * 0.15, 0), p + Vector3(0, 0.1 + k * 0.15, 0), 0.06, K.BARK.slice(1), 130 + i, K.mass(-0.2, 0.4))
		last = p
	for q: Array in [[0.72, 0.6, 0.4, 3], [1.05, 0.75, 2.2, 1], [0.95, 0.4, 4.0, 3]]:
		_hen(b, Vector3(q[0], 0, q[1]), q[2], q[3], 150 + int(q[2] * 5))
	# a storage jar by the wall
	P.pithos(b, Vector3(0.28, 0, -0.06), 0.5, 0.06, false, 190)
	b.spot = Vector3(-0.35, 0, 0.42)


static func _hen(b: Models.Builder, at: Vector3, yaw: float, tone: int, salt: int) -> void:
	var white := [K.BARK[1], K.BARK[2], P.OCHRE[1], P.WHITE[3], P.WHITE[4]]
	var d := Basis(Vector3.UP, yaw)
	K.lump(b, at + Vector3(0, 0.06, 0), Vector3(0.1, 0.13, 0.08), [white[tone], white[tone]], salt, null, 6, 2)
	K.block(b, Transform3D(d, at + d * Vector3(0.08, 0.12, 0)), Vector3(0.06, 0.12, 0.05), [white[tone], white[tone]], salt + 1)
	K.block(b, Transform3D(d, at + d * Vector3(0.09, 0.24, 0)), Vector3(0.06, 0.04, 0.03), K.RED, salt + 2)


static func _corner_house(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.3, 1.35)
	var a: Array = P.room(b, -1.4, 1.35, -1.4, -0.55, 0.0, 1.0, m, 10)
	P.gable(b, -1.4, 1.35, -1.4, -0.55, 1.0, 0.42, "x", 30)
	var c: Array = P.room(b, -1.4, -0.5, -0.55, 1.05, 0.0, 0.94, m, 40)
	P.gable(b, -1.4, -0.5, -0.6, 1.05, 0.94, 0.44, "z", 60)
	P.window(b, c[0][0], 0.45, 0.44, 0.24, 0.3, true, 1)
	P.window(b, c[2][0], 0.45, 0.46, 0.2, 0.26, true, 2)
	P.window(b, c[2][0], 1.1, 0.46, 0.2, 0.26, true, 2)
	P.door(b, c[3][0], 0.95, 0.34, 0.66, 70, K.WOOD)
	P.door(b, a[0][0], 1.55, 0.36, 0.7, 75, P.BLUE)
	P.window(b, a[0][0], 2.25, 0.46, 0.22, 0.28, true, 3)
	for x: float in [0.6, 1.4, 2.2]:
		P.window(b, a[1][0], x, 0.46, 0.2, 0.26, true, 3)
	P.window(b, a[3][0], 0.42, 0.46, 0.2, 0.26, true, 4)
	P.chimney(b, Vector3(0.85, 1.12, -1.1), 0.42, 80)
	P.sill(b, c[0][0], 0.45, 0.44, 0.24, 84)
	# the well, or what they have instead
	var w := Vector3(1.04, 0, 0.42)
	if e == 1:
		_oven(b, w, 90)
	else:
		K.drum(b, w, 0.29, 0.27, 0.3, P.FIELD, 90, K.HOLE, 9, K.mass(-0.2, 0.5))
		for x: float in [-0.27, 0.27]:
			K.beam(b, w + Vector3(x, 0, 0), w + Vector3(x, 0.78, 0), 0.06, K.WOOD, 95, m)
		K.beam(b, w + Vector3(-0.34, 0.78, 0), w + Vector3(0.34, 0.78, 0), 0.07, K.WOOD, 96, m)
		K.beam(b, w + Vector3(0, 0.44, 0), w + Vector3(0, 0.76, 0), 0.03, P.ROPE, 97)
		K.drum(b, w + Vector3(0, 0.32, 0), 0.07, 0.09, 0.13, K.WOOD, 98, K.HOLE, 7)
	P.pithos(b, Vector3(0.95, 0, -0.34), 0.5, 0.05, true, 100)
	P.yard_wall(b, Vector3(0.35, 0, 1.42), Vector3(1.45, 0, 1.42), 0.28, 110)
	Trees.into(b, ["fig", "strawberry", "almond"][e], 0, Vector3(1.04, 0, 1.02), [0.7, 0.8, 0.8][e])
	b.spot = Vector3(0.18, 0, 0.62)


static func _dove_house(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.3, 1.25)
	var a: Array = P.room(b, -1.4, 0.5, -1.36, -0.36, 0.0, 0.92, m, 10)
	P.gable(b, -1.4, 0.5, -1.36, -0.36, 0.92, 0.44, "x", 30)
	P.door(b, a[0][0], 0.95, 0.34, 0.66, 50, P.BLUE)
	for x: float in [0.4, 1.5]:
		P.window(b, a[0][0], x, 0.42, 0.22, 0.28, true, 1)
		P.window(b, a[1][0], x, 0.42, 0.2, 0.28, true, 1)
	P.window(b, a[2][0], 0.5, 0.42, 0.2, 0.28, true, 2)
	P.chimney(b, Vector3(-1.05, 1.02, -1.02), 0.42, 55)
	P.sill(b, a[0][0], 0.4, 0.42, 0.22, 57)
	# the tower: rows of holes with a ledge under each, tiles on top
	var hi := 1.78
	var t: Array = P.room(b, 0.54, 1.36, -1.3, -0.48, 0.0, hi, K.mass(-0.3, 1.9), 60)
	P.gable(b, 0.54, 1.36, -1.3, -0.48, hi, 0.3, "x", 70, P.WHITE, K.TILE, 0.12, 3)
	P.door(b, t[0][0], 0.41, 0.28, 0.54, 75, K.WOOD)
	for f: Array in t:
		for r in 3:
			var y := 0.94 + r * 0.26
			P.panel(b, f[0], 0.1, 0.72, y - 0.045, y, 0.05, P.BRICK[3], PixelArt.Surf.PLASTER)
			for i in 3:
				P.panel(b, f[0], 0.16 + i * 0.2, 0.26 + i * 0.2, y, y + 0.12, 0.015, K.HOLE)
	for q: Array in [[Vector3(-0.9, 1.4, -0.86), 1.0], [Vector3(-0.62, 1.4, -0.86), -1.0], [Vector3(0.8, 2.12, -0.89), 1.0], [Vector3(-0.7, 0, 0.2), 1.0], [Vector3(-0.95, 0, 0.34), -1.0]]:
		_dove(b, q[0], q[1])
	match e:
		0:
			_beds(b, Vector3(0.95, 0, 0.72), 0.78, 3, 90)
		1:  # beehives of straw on a bench
			K.block(b, Transform3D(Basis(), Vector3(0.95, 0, 0.5)), Vector3(1.0, 0.16, 0.34), K.WOOD, 90, K.mass(-0.2, 0.3))
			for x: float in [0.62, 0.95, 1.28]:
				K.lump(b, Vector3(x, 0.16, 0.5), Vector3(0.15, 0.3, 0.15), K.GRAIN, 92 + int(x * 9), null, 8, 4)
			K.bush(b, Vector3(0.7, 0, 1.12), 0.8, "judas")
			K.bush(b, Vector3(1.2, 0, 1.08), 0.8, "judas")
		2:
			_wood_pile(b, Vector3(1.0, 0, 0.34), 90)
			P.crate(b, Vector3(1.2, 0, 1.0), 0.32, 0.2, 110)
			P.crate(b, Vector3(0.82, 0, 1.08), 0.28, -0.2, 114)
	Trees.into(b, ["olive", "strawberry", "fig"][e], 0, Vector3(-1.05, 0, 1.0), [1.1, 1.05, 0.92][e])
	b.spot = Vector3(-0.12, 0, 0.62)


static func _dove(b: Models.Builder, at: Vector3, s: float) -> void:
	K.lump(b, at + Vector3(0, 0.03, 0), Vector3(0.08, 0.08, 0.055), P.WHITE.slice(3) + P.WHITE.slice(3), 5, null, 6, 2)
	K.block(b, Transform3D(Basis(), at + Vector3(0.07 * s, 0.08, 0)), Vector3(0.05, 0.06, 0.045), P.WHITE.slice(3) + P.WHITE.slice(3), 6)


static func _two_houses(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.3, 1.3)
	var a: Array = P.room(b, -1.42, -0.2, -1.38, -0.36, 0.0, 1.04, m, 10)
	_flat_roof(b, -1.42, -0.2, -1.38, -0.36, 1.04, 30)
	P.door(b, a[0][0], 0.82, 0.34, 0.68, 40, P.BLUE)
	P.window(b, a[0][0], 0.34, 0.46, 0.22, 0.28, true, 1)
	P.window(b, a[2][0], 0.5, 0.46, 0.2, 0.28, true, 1)
	for x: float in [0.32, 0.9]:
		P.window(b, a[1][0], x, 0.46, 0.2, 0.28, false, 1)
	for i in 3:
		K.beam(b, Vector3(-1.2 + i * 0.4, 0.88, -0.44), Vector3(-1.2 + i * 0.4, 0.88, -0.24), 0.08, K.WOOD, 45 + i, m)
	if e == 1:
		P.pithos(b, Vector3(-1.1, 1.05, -1.0), 0.42, 0.0, true, 48)
		P.pithos(b, Vector3(-0.74, 1.05, -1.06), 0.36, 0.0, true, 52)
	else:
		P.chimney(b, Vector3(-1.12, 1.06, -1.1), 0.3, 48)
		P.basket(b, Vector3(-0.62, 1.06, -1.0), 0.15, P.OCHRE, 50)
		P.basket(b, Vector3(-0.72, 1.06, -0.66), 0.13, LEAF, 54)
	# the other, nearer the street, under straw
	var c: Array = P.room(b, 0.2, 1.34, -1.0, 0.32, 0.0, 0.86, m, 60, P.OCHRE if e == 2 else P.WHITE)
	P.gable(b, 0.2, 1.34, -1.0, 0.32, 0.86, 0.62, "z", 80, P.OCHRE if e == 2 else P.WHITE, K.THATCH, 0.17)
	P.door(b, c[0][0], 0.57, 0.36, 0.62, 90, K.WOOD, e == 1)
	P.panel(b, c[0][0], 0.47, 0.67, 0.98, 1.16, 0.015, K.HOLE)
	for x: float in [0.4, 0.95]:
		P.window(b, c[2][0], x, 0.4, 0.2, 0.26, true, 2)
		P.window(b, c[3][0], x, 0.4, 0.2, 0.26, true, 2)
	# washing from one to the other
	P.rope(b, Vector3(-0.98, 0.86, -0.3), Vector3(0.2, 0.84, 0.24), 0.03, 100)
	for q: Array in [[0.18, 0.2, 0.3, P.BLUE], [0.44, 0.16, 0.22, P.WHITE], [0.66, 0.2, 0.3, K.RED]]:
		var p := Vector3(-0.98, 0.83, -0.27).lerp(Vector3(0.2, 0.81, 0.27), q[0])
		var o := Vector3(-0.98, 0.83, -0.27).lerp(Vector3(0.2, 0.81, 0.27), q[0] + q[1])
		var d := Vector3(0, -q[2], 0.02)
		P.face(b, [p, o, o + d, p + d], q[3][3], Vector3(-0.4, 0.3, 1), PixelArt.Surf.PLASTER)
		P.face(b, [p, o, o + d, p + d], q[3][2], Vector3(0.4, 0.3, -1), PixelArt.Surf.PLASTER)
	if e == 2:
		_hen(b, Vector3(-0.98, 0, 0.42), 0.6, 3, 110)
		_hen(b, Vector3(0.9, 0, 0.9), 2.4, 1, 114)
	else:
		_beds(b, Vector3(0.95, 0, 1.0), 0.78, 2, 110)
	Trees.into(b, ["strawberry", "cypress", "olive"][e], 0, Vector3(-1.1, 0, 1.06), [1.05, 1.7, 1.0][e])
	b.spot = Vector3(-0.22, 0, 0.98)


static func _straw_house(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.3, 1.2)
	var x0 := -1.12
	var x1 := 0.62
	var a: Array = P.room(b, x0, x1, -1.34, 0.12, 0.0, 0.8, m, 10)
	P.gable(b, x0, x1, -1.34, 0.12, 0.8, 0.92, "z", 30, P.WHITE, K.THATCH, 0.2, 5)
	P.door(b, a[0][0], 0.87, 0.4, 0.66, 50, P.BLUE)
	for x: float in [0.36, 1.38]:
		P.window(b, a[0][0], x, 0.36, 0.22, 0.26, true, 1)
		P.window(b, a[1][0], x, 0.36, 0.2, 0.26, true, 1)
	P.window(b, a[0][0], 0.87, 1.02, 0.2, 0.24, false, 2)
	for x: float in [0.4, 1.05]:
		P.window(b, a[2][0], x, 0.36, 0.2, 0.26, true, 2)
	K.beam(b, a[0][0] * Vector3(0.0, 0.8, 0.02), a[0][0] * Vector3(1.74, 0.8, 0.02), 0.08, K.WOOD, 55, m)
	# the store at its side
	P.lean(b, x1 + 0.2, 1.52, -1.3, -0.2, 0.92, 0.7, 60, K.THATCH)
	for z: float in [-1.2, -0.28]:
		K.beam(b, Vector3(1.44, 0, z), Vector3(1.44, 0.74, z), 0.08, K.WOOD, 64, m)
	_wood_pile(b, Vector3(1.08, 0, -0.56), 66)
	K.block(b, Transform3D(Basis(), Vector3(-0.78, 0, 0.32)), Vector3(0.56, 0.18, 0.2), K.WOOD, 90, K.mass(-0.2, 0.4))  # a bench
	match e:
		0:
			_beds(b, Vector3(0.98, 0, 0.72), 0.78, 3, 100)
		1:
			P.pithos(b, Vector3(0.8, 0, 0.34), 0.55, 0.05, true, 100)
			P.pithos(b, Vector3(1.2, 0, 0.3), 0.62, 0.05, false, 106)
			P.basket(b, Vector3(0.98, 0, 0.72), 0.15, K.GRAIN.slice(2), 112)
		2:
			_oven(b, Vector3(1.02, 0, 0.62), 100)
	Trees.into(b, ["fig", "olive", "strawberry"][e], 0, Vector3(-1.06, 0, 1.04), [0.88, 1.0, 1.0][e])
	b.spot = Vector3(-0.05, 0, 0.9)


static func _garden_house(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.3, 1.3)
	var a: Array = P.room(b, -1.4, 0.3, -1.4, -0.55, 0.0, 0.96, m, 10, P.OCHRE if e == 1 else P.WHITE)
	P.gable(b, -1.4, 0.3, -1.4, -0.55, 0.96, 0.4, "x", 30, P.OCHRE if e == 1 else P.WHITE)
	P.chimney(b, Vector3(-1.05, 1.1, -1.1), 0.4, 40)
	P.door(b, a[0][0], 0.98, 0.34, 0.66, 50, P.BLUE)
	P.window(b, a[0][0], 0.42, 0.44, 0.22, 0.28, true, 1)
	P.sill(b, a[0][0], 0.42, 0.44, 0.22, 54)
	for x: float in [0.45, 1.2]:
		P.window(b, a[1][0], x, 0.44, 0.2, 0.28, true, 1)
	P.window(b, a[2][0], 0.42, 0.44, 0.2, 0.28, true, 2)
	# a shed of reeds at its side: jars and a basket in the shade
	P.lean(b, 0.32, 1.42, -1.4, -0.62, 0.94, 0.72, 60, K.REED, 3)
	for x: float in [0.5, 1.34]:
		K.beam(b, Vector3(x, 0, -0.68), Vector3(x, 0.7, -0.68), 0.075, K.WOOD, 64, m)
	P.pithos(b, Vector3(0.66, 0, -1.0), 0.52, 0.05, true, 66)
	P.pithos(b, Vector3(1.08, 0, -1.04), 0.46, 0.05, false, 72)
	P.basket(b, Vector3(0.95, 0, -0.62), 0.14, P.OCHRE, 78)
	# the wall round the garden, its gate with tiles on it
	P.yard_wall(b, Vector3(-1.45, 0, -0.5), Vector3(-1.45, 0, 1.42), 0.34, 80)
	P.yard_wall(b, Vector3(-1.45, 0, 1.44), Vector3(-0.92, 0, 1.44), 0.34, 90)
	P.yard_wall(b, Vector3(-0.28, 0, 1.44), Vector3(1.45, 0, 1.44), 0.34, 100)
	P.yard_wall(b, Vector3(1.45, 0, 1.42), Vector3(1.45, 0, -0.5), 0.34, 115)
	for x: float in [-0.9, -0.3]:
		K.block(b, Transform3D(Basis(), Vector3(x, 0, 1.44)), Vector3(0.15, 0.74, 0.15), P.WHITE, 130, m)
	P.gable(b, -0.94, -0.26, 1.36, 1.52, 0.74, 0.16, "x", 134, P.WHITE, K.TILE, 0.06, 2)
	# a path of slabs to the door, the garden beside it
	for i in 4:
		K.block(b, Transform3D(Basis(Vector3.UP, 0.12 * (i % 3 - 1)), Vector3(-0.56 + 0.04 * (i % 2), -0.05, -0.2 + i * 0.4)), Vector3(0.34, 0.08, 0.28), P.SLAB, 140 + i)
	for r in 3:  # rows of vines on stakes
		var x := 0.06 + r * 0.5
		if e == 2:
			K.block(b, Transform3D(Basis(), Vector3(x, -0.03, 0.5)), Vector3(0.26, 0.09, 1.4), K.EARTH.slice(0, 4), 150 + r, K.mass(-0.1, 0.15))
			for i in 6:
				K.lump(b, Vector3(x, 0.05, -0.08 + i * 0.23), Vector3(0.1, 0.13 + 0.05 * (r % 2), 0.1), LEAF, 155 + i + r * 7, null, 6, 2)
			continue
		for z: float in [-0.12, 0.5, 1.12]:
			K.beam(b, Vector3(x, 0, z), Vector3(x, 0.46, z), 0.055, K.WOOD, 150, m)
		K.beam(b, Vector3(x, 0.4, -0.12), Vector3(x, 0.4, 1.12), 0.045, K.WOOD, 152, m)
		for z: float in [0.18, 0.8]:
			K.lump(b, Vector3(x, 0.14, z), Vector3(0.15, 0.36, 0.26), LEAF, 160 + r * 5 + int(z * 4), null, 7, 3)
			K.lump(b, Vector3(x + 0.1, 0.17, z + 0.08), Vector3(0.06, 0.13, 0.06), [Color("4a3050"), Color("6a4470"), Color("825a86")], 170 + r, null, 5, 2)
	Trees.into(b, ["fig", "olive", "almond"][e], 0, Vector3(-1.08, 0, 0.42), [0.72, 0.8, 0.8][e])
	b.spot = Vector3(-0.58, 0, 0.72)


static func _stair_house(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.3, 1.9)
	var x0 := -1.36
	var x1 := 0.62
	var z0 := -1.38
	var z1 := -0.3
	var mid := 0.86
	var hi := 1.72
	for f: Array in P.sides(x0 + 0.08, x1 - 0.08, z0 + 0.08, z1 - 0.08):  # below: field stones
		var n := roundi(f[1] / 0.5)
		for i in n:
			P.panel(b, f[0], f[1] * i / n, f[1] * (i + 1) / n, -0.3, 0.42, 0.0, P.FIELD[1 + int(K.rnd(i, 10) * 1.99)], PixelArt.Surf.ROCK)
			P.panel(b, f[0], f[1] * i / n, f[1] * (i + 1) / n, 0.42, mid, 0.0, P.FIELD[2 + int(K.rnd(i, 11) * 1.99)], PixelArt.Surf.ROCK)
	var front: Transform3D = P.sides(x0 + 0.08, x1 - 0.08, z0 + 0.08, z1 - 0.08)[0][0]
	# the stable: a wide dark mouth, half a gate, straw spilling out
	P.panel(b, front, 0.16, 0.78, 0.0, 0.64, 0.02, K.HOLE)
	K.beam(b, front * Vector3(0.08, 0.68, 0.05), front * Vector3(0.86, 0.68, 0.05), 0.1, K.WOOD, 20, m)
	P.panel(b, front, 0.16, 0.78, 0.04, 0.34, 0.06, K.WOOD[2], PixelArt.Surf.BOARDS)
	K.beam(b, front * Vector3(0.14, 0.34, 0.07), front * Vector3(0.8, 0.34, 0.07), 0.06, K.WOOD, 21, m)
	K.lump(b, front * Vector3(0.6, 0, 0.2), Vector3(0.24, 0.1, 0.14), K.GRAIN, 22, null, 7, 2)
	# above: the plastered floor, on beam ends
	for i in 6:
		var x := lerpf(x0 + 0.1, x1 - 0.1, i / 5.0)
		K.beam(b, Vector3(x, mid - 0.05, z1 - 0.2), Vector3(x, mid - 0.05, z1 + 0.05), 0.085, K.WOOD, 24 + i, m)
	P.face(b, [Vector3(x0, mid, z0), Vector3(x1, mid, z0), Vector3(x1, mid, z1), Vector3(x0, mid, z1)], K.WOOD[0], Vector3.DOWN)
	var up: Array = P.room(b, x0, x1, z0, z1, mid, hi, m, 40, P.OCHRE if e == 2 else P.WHITE, 0.0)
	P.panel(b, up[0][0], -0.02, x1 - x0 + 0.02, mid, mid + 0.07, 0.025, K.WOOD[2])
	P.gable(b, x0, x1, z0, z1, hi, 0.46, "x", 60, P.OCHRE if e == 2 else P.WHITE, K.TILE if e != 1 else K.THATCH, 0.13 if e != 1 else 0.18)
	P.chimney(b, Vector3(-0.95, hi + 0.14, -1.08), 0.4, 70)
	for x: float in [0.36, 0.98]:
		P.window(b, up[0][0], x, mid + 0.3, 0.24, 0.34, true, 1)
	P.sill(b, up[0][0], 0.98, mid + 0.3, 0.24, 74)
	P.door(b, up[0][0], 1.64, 0.32, 0.62, 76, P.BLUE, false, mid)
	for x: float in [0.45, 1.5]:
		P.window(b, up[1][0], x, mid + 0.3, 0.22, 0.32, true, 2)
	for k: int in [2, 3]:
		P.window(b, up[k][0], 0.54, mid + 0.3, 0.22, 0.32, true, 2)
	# the steps along the front up to a landing before the door; under it a niche for wood
	P.stairs(b, Vector3(1.4, 0, z1 + 0.28), Vector3(-1, 0, 0), 0.86, mid, 0.42, 6, 80)
	K.block(b, Transform3D(Basis(), Vector3(0.28, 0, z1 + 0.28)), Vector3(0.54, mid, 0.42), P.FIELD, 92, K.mass(-0.3, 1.0), 0.12)
	P.potted(b, Vector3(0.1, mid, z1 + 0.42), 0.7, true, 94)
	# a store of reeds against its side
	P.lean(b, x1 + 0.04, 1.46, z0 + 0.02, z1 - 0.12, 0.98, 0.74, 100, K.REED, 3)
	for z: float in [z0 + 0.12, z1 - 0.16]:
		K.beam(b, Vector3(1.38, 0, z), Vector3(1.38, 0.76, z), 0.08, K.WOOD, 104, m)
	_wood_pile(b, Vector3(1.0, 0, -0.98), 106)
	# in front: what they live on
	match e:
		0:
			P.turned(b, Vector3(0.7, 0, 1.02), 1.75, func() -> void: P.cart(b, 130, true))
		1:
			_beds(b, Vector3(0.8, 0, 0.98), 0.86, 2, 130)
		2:
			_oven(b, Vector3(1.0, 0, 0.92), 130)
			_hen(b, Vector3(0.42, 0, 0.8), 0.8, 3, 140)
			_hen(b, Vector3(0.5, 0, 1.14), 2.6, 1, 144)
	Trees.into(b, ["olive", "almond", "fig"][e], 0, Vector3(-1.06, 0, 1.04), [0.95, 0.95, 0.8][e])
	b.spot = Vector3(-0.35, 0, 0.55)
