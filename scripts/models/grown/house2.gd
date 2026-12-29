extends RefCounted
## The tier 2 houses, 2x2, four looks (variant 0 to 3, planned with the user on 2026-12-22): the same families as at
## tier 1, grown richer. The money shows in the house, not in clutter round it: two full floors over most of the plot,
## smooth white plaster with a painted band along its foot, brick arches, pale columns instead of posts, slabs in the
## yard, and one special thing each. A house keeps its look's number when it moves up, so:
## 0. the yard house becomes the courtyard house: wings on three sides of a paved court, columns, a basin of water.
## 1. the flat-roofed house becomes the terrace house: a tall part beside a roof terrace under tiles on columns
##    (references/house-tier-3.jpg, smaller).
## 2. the tall house becomes the balcony house: open arches below, a long balcony full of flowers above.
## 3. the farmer's house becomes the merchant's: a shop to the street under a striped awning, the rooms above it.
## 4. the corner house grows a second floor and a hipped roof; its yard is a garden with clipped hedges.
## 5. the dove house becomes the tower house: three floors on a small foot, beside it a garden on the roof.
## 6. the two little houses become the double house: two tall gables side by side, steps up to the second floor.
## 7. the straw house becomes the porch house: its gable stands forward on four columns like a small temple's.
## 8. the garden house gets a hall of columns along its whole front and a long pool before it.
## 9. the stair house becomes the gallery house: two floors of wooden galleries under one big roof.
## `e` (0 to 2) changes the garden and its trees; Models.building dyes roofs, walls and doors on top.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const Trees := preload("res://scripts/trees.gd")


static func build(b: Models.Builder, _tier: int, variant: int, _far: int) -> void:
	var e := variant / 10 % 3
	match variant % 10:
		0: _courtyard(b, e)
		1: _terrace(b, e)
		2: _balcony(b, e)
		3: _merchant(b, e)
		4: _corner(b, e)
		5: _tower(b, e)
		6: _double(b, e)
		7: _porch(b, e)
		8: _garden(b, e)
		9: _gallery(b, e)


static func _courtyard(b: Models.Builder, e: int) -> void:
	var hi := 1.78
	var lo := 1.0
	var m := K.mass(-0.4, 2.0)
	var a: Array = P.fine_room(b, -1.42, 1.42, -1.42, -0.6, hi, m, 10, P.BRICK)
	P.gable(b, -1.42, 1.42, -1.42, -0.6, hi, 0.42, "x", 30)
	for s in [-1.0, 1.0]:
		var x0: float = -1.42 if s < 0 else 0.76
		var c: Array = P.fine_room(b, x0, x0 + 0.66, -0.6, 1.05, lo, m, 50 + int(s) * 9, P.BRICK)
		P.gable(b, x0, x0 + 0.66, -0.55, 1.05, lo, 0.32, "z", 70 + int(s) * 9)
		P.window(b, c[0][0], 0.33, 0.48, 0.24, 0.32, true, 1)
		P.window(b, c[2 if s < 0 else 3][0], 0.5, 0.5, 0.2, 0.28, true, 2)
		P.window(b, c[2 if s < 0 else 3][0], 1.15, 0.5, 0.2, 0.28, true, 2)
		P.door(b, c[3 if s < 0 else 2][0], 0.7, 0.3, 0.64, 90, K.WOOD)
	for x: float in [0.42, 1.0, 1.42, 1.84, 2.42]:
		P.window(b, a[0][0], x, 1.18, 0.2, 0.34, false, 3)
	for x: float in [0.5, 1.42, 2.34]:
		P.window(b, a[1][0], x, 1.18, 0.22, 0.34, true, 3)
		P.window(b, a[1][0], x, 0.5, 0.2, 0.28, false, 3)
	for k: int in [2, 3]:
		P.window(b, a[k][0], 0.41, 1.18, 0.2, 0.34, true, 4)
	P.chimney(b, Vector3(1.0, hi + 0.14, -1.2), 0.42, 95)
	# the colonnade across the back of the court, the door behind it
	P.door(b, a[0][0], 1.42, 0.36, 0.7, 100, P.BLUE)
	P.lean(b, -0.78, 0.78, -0.6, -0.12, 1.08, 0.88, 110)
	for x: float in [-0.62, -0.21, 0.21, 0.62]:
		P.column(b, Vector3(x, 0.02, -0.2), 0.8, 115 + int(x * 10))
	# the court: slabs, the basin, two pots; a low wall to the street, pale gateposts
	P.slabs(b, -0.76, 0.76, -0.6, 1.1, 0.02, false, 130)
	if e == 1:
		Trees.into(b, "olive", 0, Vector3(0, 0, 0.46), 1.2)
	elif e == 2:
		K.block(b, Transform3D(Basis(), Vector3(0, 0.02, 0.46)), Vector3(0.5, 0.26, 0.34), P.WHITE, 140, m, 0.05)
		P.amphora(b, Vector3(0.05, 0.28, 0.46), Vector3.UP, 142)
	else:
		P.basin(b, Vector3(0, 0.02, 0.5), Vector2(0.62, 0.4), 0.14, 140)
	for s in [-1.0, 1.0]:
		P.potted(b, Vector3(s * 0.56, 0.02, 0.86), 0.95, true, 150 + int(s) * 4)
		K.block(b, Transform3D(Basis(), Vector3(s * 0.4, 0, 1.12)), Vector3(0.16, 0.62, 0.16), P.WHITE, 160, m, 0.05)
		K.block(b, Transform3D(Basis(), Vector3(s * 0.4, 0.62, 1.12)), Vector3(0.22, 0.07, 0.22), P.WHITE, 161, m, 0.05)
		K.block(b, Transform3D(Basis(), Vector3(s * 0.6, 0, 1.12)), Vector3(0.3, 0.3, 0.12), P.WHITE, 162, m, 0.05)
	b.spot = Vector3(0, 0, 1.42)


static func _terrace(b: Models.Builder, e: int) -> void:
	var hi := 2.1
	var lo := 1.08
	var m := K.mass(-0.4, 2.2)
	var a: Array = P.fine_room(b, -1.42, -0.12, -1.38, -0.12, hi, m, 10, P.OCHRE)
	P.gable(b, -1.42, -0.12, -1.38, -0.12, hi, 0.42, "z", 30)
	var c: Array = P.fine_room(b, -0.12, 1.42, -1.32, 0.12, lo, m, 50, P.OCHRE)
	P.panel(b, a[0][0], 0.0, 1.3, 1.06, 1.15, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	P.panel(b, a[2][0], 0.0, 1.26, 1.06, 1.15, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	for x: float in [0.34, 0.96]:
		P.window(b, a[0][0], x, 1.36, 0.24, 0.42, true, 1)
	# the front door under an arch of brick
	P.arch(b, (a[0][0] as Transform3D).translated_local(Vector3(0, 0, 0.02)), 0.65, 0.22, 0.22, 0.6, 0.84, m, 80)
	P.panel(b, a[0][0], 0.43, 0.87, 0.0, 0.62, 0.03, P.BLUE[2], PixelArt.Surf.BOARDS)
	for i in 5:  # the round top of the door
		var a0 := PI * i / 5.0
		var a1 := PI * (i + 1) / 5.0
		P.face(b, [a[0][0] * Vector3(0.65, 0.6, 0.035), a[0][0] * Vector3(0.65 + cos(a0) * 0.22, 0.6 + sin(a0) * 0.22, 0.035), a[0][0] * Vector3(0.65 + cos(a1) * 0.22, 0.6 + sin(a1) * 0.22, 0.035)], P.BLUE[1], Vector3.BACK, PixelArt.Surf.BOARDS)
	for q: Array in [[2, 0.4], [2, 0.92], [1, 0.4], [1, 0.92]]:
		P.window(b, a[q[0]][0], q[1], 1.36, 0.22, 0.4, true, 2)
	P.window(b, a[2][0], 0.65, 0.5, 0.22, 0.3, true, 2)
	for x: float in [0.4, 1.14]:
		P.window(b, c[0][0], x, 0.48, 0.26, 0.36, true, 3)
		P.window(b, c[1][0], x, 0.48, 0.22, 0.32, true, 3)
	P.window(b, c[3][0], 0.72, 0.48, 0.24, 0.32, true, 3)
	# the terrace: slabs behind a parapet, tiles on six pale columns, a table and pots
	P.slabs(b, -0.1, 1.4, -1.3, 0.1, lo + 0.02, false, 90)
	for q: Array in [[Vector3(0.65, lo, 0.08), Vector3(1.62, 0.2, 0.12)], [Vector3(0.65, lo, -1.28), Vector3(1.62, 0.2, 0.12)], [Vector3(1.38, lo, -0.6), Vector3(0.12, 0.2, 1.3)]]:
		K.block(b, Transform3D(Basis(), q[0]), q[1], P.WHITE, 95, K.mass(lo - 0.8, lo + 0.25), 0.05)
	P.panel(b, c[0][0], -0.04, 1.58, lo - 0.1, lo - 0.02, 0.03, P.BRICK[2], PixelArt.Surf.PLASTER)
	var y := lo + 0.02
	for x: float in [0.12, 0.68, 1.26]:
		P.column(b, Vector3(x, y, -0.34), 0.72, 100 + int(x * 10))
		P.column(b, Vector3(x, y, -1.16), 0.86, 110 + int(x * 10))
	if e == 1:  # open to the sky, beams with a vine
		for i in 5:
			K.beam(b, Vector3(0.06 + i * 0.32, y + 0.82, -1.3), Vector3(0.06 + i * 0.32, y + 0.8, -0.22), 0.06, K.WOOD, 120 + i, K.mass(1.2, 2.2))
		for q: Array in [[0.3, -1.0], [0.72, -0.6], [1.14, -0.95]]:
			K.bush(b, Vector3(q[0], y + 0.76, q[1]), 0.8, "plane")
	else:
		P.lean(b, -0.1, 1.46, -1.36, -0.16, 2.12, 1.86, 120, K.TILE, 4)
	K.beam(b, Vector3(-0.08, y + 0.74, -0.34), Vector3(1.42, y + 0.74, -0.34), 0.09, K.WOOD, 125, K.mass(1.2, 2.2))
	K.block(b, Transform3D(Basis(), Vector3(0.7, y, -0.68)), Vector3(0.42, 0.22, 0.28), K.WOOD, 126, K.mass(0.9, 1.5))
	for x: float in [0.12, 1.2]:
		P.potted(b, Vector3(x, y, -0.08), 0.85, x < 0.5, 130 + int(x * 5))
	# in front: slabs to the door, a cypress, pots
	P.slabs(b, -1.2, 0.5, 0.0, 1.05, 0.02, true, 140)
	P.potted(b, Vector3(-0.38, 0, 0.1), 1.05, true, 150)
	P.potted(b, Vector3(-1.2, 0, 0.1), 1.05, true, 154)
	Trees.into(b, ["cypress", "judas", "olive"][e], 0, Vector3(1.12 if e else 1.22, 0, 0.78 if e else 0.62), [1.55, 1.0, 0.95][e])
	b.spot = Vector3(-0.2, 0.02, 0.8)


static func _balcony(b: Models.Builder, e: int) -> void:
	var mid := 1.12
	var hi := 2.08
	var m := K.mass(-0.4, 2.2)
	var x0 := -1.4
	var x1 := 1.12
	var z0 := -1.4
	var z1 := -0.12
	var w := x1 - x0
	var all: Array = P.sides(x0, x1, z0, z1)
	for k: int in [1, 2, 3]:  # the front below is open
		P.wall(b, all[k][0], 0.0, all[k][1], -0.3, mid, m, 10 + k * 5)
		P.panel(b, all[k][0], 0.0, all[k][1], 0.1, 0.36, 0.012, P.BRICK[2], PixelArt.Surf.PLASTER)
		P.panel(b, all[k][0], 0.0, all[k][1], -0.3, 0.1, 0.03, P.FIELD[3], PixelArt.Surf.PLASTER)
	for f: Array in all:
		P.wall(b, f[0], 0.0, f[1], mid, hi, m, 30, P.OCHRE.slice(1))
		P.panel(b, f[0], 0.0, f[1], hi - 0.13, hi - 0.03, 0.02, P.WHITE[4], PixelArt.Surf.PLASTER)
	var front: Transform3D = all[0][0]
	P.arcade(b, front, w, 4, 0.62, mid, 0.42, m, 50, P.BRICK)
	P.panel(b, front, w * 0.625 - 0.18, w * 0.625 + 0.18, 0.0, 0.76, -0.4, P.BLUE[2], PixelArt.Surf.BOARDS)
	P.panel(b, front, w * 0.125 - 0.12, w * 0.125 + 0.12, 0.42, 0.72, -0.4, K.HOLE)
	P.panel(b, front, w * 0.875 - 0.12, w * 0.875 + 0.12, 0.42, 0.72, -0.4, K.HOLE)
	P.balcony(b, front, -0.04, w + 0.04, mid + 0.04, 0.4, e != 2, 100)
	for i in 4:
		var x := w * (0.125 + 0.25 * i)
		if i in [1, 2]:  # doors out to it
			P.panel(b, front, x - 0.14, x + 0.14, mid + 0.06, mid + 0.68, 0.02, K.HOLE)
			P.panel(b, front, x - 0.19, x + 0.19, mid + 0.68, mid + 0.77, 0.03, P.BRICK[3], PixelArt.Surf.PLASTER)
		else:
			P.window(b, front, x, mid + 0.3, 0.24, 0.38, true, 1)
	for x: float in [0.4, 1.26, 2.12]:
		P.window(b, all[1][0], x, mid + 0.28, 0.24, 0.4, true, 2)
		P.window(b, all[1][0], x, 0.5, 0.2, 0.3, false, 2)
	for k: int in [2, 3]:
		for x: float in [0.36, 0.92]:
			P.window(b, all[k][0], x, mid + 0.28, 0.22, 0.4, true, 3)
		P.window(b, all[k][0], 0.5, 0.5, 0.2, 0.3, true, 3)
	P.hip(b, x0, x1, z0, z1, hi, 0.62, 200)
	P.chimney(b, Vector3(-0.95, hi + 0.2, -1.0), 0.5, 290)
	# in front: slabs, a bench, one olive in the corner
	P.slabs(b, -1.3, 0.9, -0.05, 0.98, 0.02, true, 300)
	K.block(b, Transform3D(Basis(), Vector3(1.32, 0, -0.55)), Vector3(0.22, 0.22, 0.7), P.WHITE, 310, K.mass(-0.3, 0.5))
	P.pithos(b, Vector3(1.34, 0, 0.06), 0.5, 0.04, true, 315)
	Trees.into(b, ["olive", "almond", "cypress"][e], 0, Vector3(1.08, 0, 1.08), [0.92, 1.0, 1.7][e])
	b.spot = Vector3(-0.5, 0.02, 0.7)


static func _merchant(b: Models.Builder, e: int) -> void:
	var mid := 1.08
	var hi := 2.02
	var m := K.mass(-0.4, 2.2)
	var x0 := -1.42
	var x1 := 0.5
	var z0 := -1.36
	var z1 := 0.1
	var a: Array = P.fine_room(b, x0, x1, z0, z1, mid, m, 10, P.BLUE)
	var up: Array = P.room(b, x0, x1, z0, z1, mid, hi, m, 30, P.WHITE, 0.0)
	for f: Array in up:
		P.panel(b, f[0], 0.0, f[1], mid - 0.02, mid + 0.08, 0.03, P.BRICK[2], PixelArt.Surf.PLASTER)
	P.gable(b, x0, x1, z0, z1, hi, 0.5, "x", 50)
	# the shop: its whole front open, shelves in the dark, the counter with the day's goods, the awning
	var f: Transform3D = a[0][0]
	P.panel(b, f, 0.14, 1.3, 0.0, 0.86, 0.035, K.HOLE)
	for y: float in [0.5, 0.72]:
		P.panel(b, f, 0.2, 1.24, y, y + 0.04, 0.05, K.WOOD[2])
		for i in 5:
			P.panel(b, f, 0.26 + i * 0.2, 0.36 + i * 0.2, y + 0.04, y + 0.15, 0.05, [K.CLAY[3], P.BLUE[3], K.CLAY[2], K.GRAIN[3], P.WHITE[3]][(i + int(y * 10)) % 5])
	K.beam(b, f * Vector3(0.08, 0.9, 0.05), f * Vector3(1.36, 0.9, 0.05), 0.1, K.WOOD, 60, m)
	K.block(b, Transform3D(Basis(), f * Vector3(0.72, 0, 0.72)), Vector3(1.24, 0.32, 0.27), K.WOOD, 62, K.mass(-0.3, 0.6))
	var goods := [[K.GLOW[2], K.GLOW[3], K.GLOW[3]], [Color("4a3f50"), Color("57504c"), Color("66683f")], K.GRAIN.slice(2), [P.GREEN[2], P.GREEN[3], P.GREEN[4]], [K.RED[2], K.RED[2], K.RED[4]]]
	for i in 5:
		P.basket(b, f * Vector3(0.24 + i * 0.24, 0.32, 0.72), 0.11, goods[i], 65 + i * 3)
	P.awning(b, x0 + 0.06, x0 + 1.4, z1 + 0.03, z1 + 0.52, 1.04, 0.8, P.BLUE[2], 85)
	P.door(b, f, 1.62, 0.32, 0.68, 90, K.WOOD)
	for x: float in [0.34, 0.96, 1.58]:
		P.window(b, up[0][0], x, mid + 0.28, 0.24, 0.42, true, 1)
		P.window(b, up[1][0], x, mid + 0.28, 0.22, 0.4, true, 1)
	for k: int in [2, 3]:
		for x: float in [0.42, 1.04]:
			P.window(b, up[k][0], x, mid + 0.28, 0.22, 0.4, true, 2)
	P.window(b, a[2][0], 0.72, 0.5, 0.22, 0.3, true, 2)
	P.window(b, a[1][0], 0.96, 0.5, 0.22, 0.3, true, 2)
	P.chimney(b, Vector3(-1.05, hi + 0.2, -1.05), 0.44, 95)
	P.sill(b, up[0][0], 0.34, mid + 0.28, 0.24, 96)
	P.sill(b, up[0][0], 1.58, mid + 0.28, 0.24, 98)
	# the store beside it, on columns: what he trades in
	P.lean(b, x1 + 0.02, 1.48, z0, -0.2, 1.22, 0.92, 100)
	P.panel(b, Transform3D(Basis(), Vector3(x1, 0, z0 + 0.06)), 0.0, 0.94, -0.3, 1.12, 0.0, P.WHITE[1], PixelArt.Surf.PLASTER)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI), Vector3(1.44, 0, z0 + 0.02)), 0.0, 0.94, -0.3, 1.14, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
	for x: float in [0.94, 1.4]:
		P.column(b, Vector3(x, 0, -0.3), 0.84, 105 + int(x * 5))
	P.crate(b, Vector3(0.8, 0, -0.7), 0.36, 0.1, 110)
	P.crate(b, Vector3(1.2, 0, -0.76), 0.34, -0.1, 113)
	P.crate(b, Vector3(0.98, 0.36, -0.76), 0.28, 0.25, 116)
	# the street side: slabs, a few jars for sale, a tree in the corner
	P.slabs(b, -1.42, 1.3, 0.15, 1.2, 0.02, true, 120)
	for i in 3:
		var p := Vector3(0.62 + i * 0.27, 0.02, 0.22)
		match e:
			0: P.amphora(b, p, Vector3.UP, 130 + i * 5)
			1: P.basket(b, p, 0.13, [K.GRAIN.slice(2), P.OCHRE, P.GREEN][i], 130 + i * 5)
			2: P.pithos(b, p, 0.36 + 0.08 * (i % 2), 0.0, i != 1, 130 + i * 7)
	Trees.into(b, ["strawberry", "cypress", "judas"][e], 0, Vector3(1.28 if e == 0 else 1.18, 0, 1.2 if e == 0 else 1.1), [0.8, 1.5, 0.95][e])
	b.spot = Vector3(-0.3, 0.02, 1.25)


static func _corner(b: Models.Builder, e: int) -> void:
	var hi := 1.82
	var m := K.mass(-0.4, 2.0)
	var a: Array = P.fine_room(b, -1.42, 1.38, -1.42, -0.52, hi, m, 10, P.BLUE)
	P.hip(b, -1.42, 1.38, -1.42, -0.52, hi, 0.46, 30, 0.13)
	var c: Array = P.fine_room(b, -1.42, -0.42, -0.52, 0.98, 1.62, m, 50, P.BLUE)
	P.gable(b, -1.42, -0.42, -0.55, 0.98, 1.62, 0.4, "z", 130)
	for f: Array in [a[0], a[1], a[2], a[3], c[0], c[2], c[3]]:
		P.panel(b, f[0], 0.0, f[1], 0.94, 1.02, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
	P.window(b, c[0][0], 0.5, 1.12, 0.26, 0.38, true, 1)
	P.window(b, c[0][0], 0.5, 0.48, 0.24, 0.3, true, 1)
	for z: float in [0.4, 1.08]:
		P.window(b, c[2][0], z, 1.12, 0.22, 0.34, true, 2)
		P.window(b, c[3][0], z, 1.12, 0.22, 0.34, true, 2)
	P.window(b, c[2][0], 0.75, 0.48, 0.2, 0.28, false, 2)
	for x: float in [1.3, 1.82, 2.36]:
		P.window(b, a[0][0], x, 1.16, 0.22, 0.36, true, 3)
	for x: float in [0.5, 1.4, 2.3]:
		P.window(b, a[1][0], x, 1.16, 0.22, 0.36, true, 3)
	P.window(b, a[3][0], 0.45, 1.16, 0.22, 0.36, true, 3)
	P.sill(b, c[0][0], 0.5, 1.12, 0.26, 145)
	P.sill(b, a[0][0], 2.36, 1.16, 0.22, 147)
	# a colonnade along the house to the door
	P.door(b, a[0][0], 1.5, 0.36, 0.7, 150, P.BLUE)
	P.lean(b, -0.4, 1.44, -0.52, 0.0, 1.0, 0.82, 160)
	for x: float in [-0.24, 0.3, 0.84, 1.36]:
		P.column(b, Vector3(x, 0.02, -0.08), 0.74, 170 + int(x * 10))
	P.slabs(b, -0.4, 1.42, -0.52, 0.5, 0.02, false, 180)
	# the garden
	match e:
		0:
			for x: float in [0.62, 1.0, 1.36]:
				K.lump(b, Vector3(x, 0, 0.72), Vector3(0.2, 0.26, 0.15), P.GREEN, 190 + int(x * 10), null, 7, 3)
				K.lump(b, Vector3(x, 0, 1.36), Vector3(0.2, 0.26, 0.15), P.GREEN, 195 + int(x * 10), null, 7, 3)
			K.lump(b, Vector3(1.0, 0, 1.04), Vector3(0.3, 0.12, 0.14), P.FLOWER, 200, null, 7, 2)
		1:
			P.basin(b, Vector3(0.98, 0, 1.02), Vector2(0.62, 0.42), 0.16, 190)
			P.potted(b, Vector3(0.56, 0, 0.68), 0.9, true, 194)
			P.potted(b, Vector3(1.38, 0, 0.68), 0.9, true, 198)
		2:
			Trees.into(b, "almond", 0, Vector3(1.0, 0, 1.0), 1.25)
	Trees.into(b, "cypress", 0, Vector3(-0.98, 0, 1.3), 1.2)
	b.spot = Vector3(0.24, 0.02, 0.34)


static func _tower(b: Models.Builder, e: int) -> void:
	var hi := 2.36
	var lo := 1.08
	var m := K.mass(-0.4, 2.5)
	var t: Array = P.fine_room(b, -1.38, -0.28, -1.34, -0.24, hi, m, 10, P.OCHRE)
	P.hip(b, -1.38, -0.28, -1.34, -0.24, hi, 0.46, 30, 0.14)
	var c: Array = P.fine_room(b, -0.28, 1.42, -1.34, 0.0, lo, K.mass(-0.4, 1.4), 120, P.OCHRE)
	for f: Array in t:
		for y: float in [0.98, 1.66]:
			P.panel(b, f[0], 0.0, f[1], y, y + 0.07, 0.02, P.BRICK[2], PixelArt.Surf.PLASTER)
		P.window(b, f[0], 0.55, 1.84, 0.34, 0.34, false, 1)
	for k: int in [0, 1, 2]:
		P.window(b, t[k][0], 0.32, 1.18, 0.2, 0.34, true, 1)
		P.window(b, t[k][0], 0.8, 1.18, 0.2, 0.34, true, 1)
	P.window(b, t[2][0], 0.55, 0.5, 0.2, 0.3, false, 2)
	P.door(b, t[0][0], 0.55, 0.36, 0.7, 150, P.BLUE)
	P.awning(b, -1.22, -0.44, -0.2, 0.22, 0.98, 0.8, K.RED[2], 155)
	for x: float in [0.36, 0.86, 1.36]:
		P.window(b, c[0][0], x, 0.48, 0.24, 0.36, true, 3)
		P.window(b, c[1][0], x, 0.48, 0.22, 0.32, true, 3)
	P.window(b, c[3][0], 0.7, 0.48, 0.22, 0.32, true, 3)
	for x: float in [0.36, 1.36]:
		P.sill(b, c[0][0], x, 0.48, 0.24, 157 + int(x * 3))
	# the garden on the roof
	P.slabs(b, -0.26, 1.4, -1.32, -0.02, lo + 0.02, false, 160)
	for q: Array in [[Vector3(0.57, lo, -0.04), Vector3(1.74, 0.18, 0.12)], [Vector3(0.57, lo, -1.3), Vector3(1.74, 0.18, 0.12)], [Vector3(1.38, lo, -0.67), Vector3(0.12, 0.18, 1.3)]]:
		K.block(b, Transform3D(Basis(), q[0]), q[1], P.WHITE, 165, K.mass(lo - 0.8, lo + 0.25), 0.05)
	var y := lo + 0.02
	if e == 1:  # a cloth against the sun
		for x: float in [0.1, 1.2]:
			for z: float in [-1.16, -0.3]:
				K.beam(b, Vector3(x, y, z), Vector3(x, y + 0.66, z), 0.055, K.WOOD, 170, K.mass(0.9, 1.9))
		K.sheet(b, Vector3(0.04, y + 0.68, -1.2), Vector3(1.26, y + 0.68, -1.2), Vector3(0.04, y + 0.62, -0.24), Vector3(1.26, y + 0.62, -0.24), 0.05, K.RED, 172)
		K.block(b, Transform3D(Basis(), Vector3(0.66, y, -0.7)), Vector3(0.5, 0.18, 0.34), K.WOOD, 176, K.mass(0.9, 1.5))
	else:
		for q: Array in [[0.0, -1.1], [0.42, -1.12], [0.84, -1.1], [1.2, -0.9], [1.2, -0.46]]:
			P.potted(b, Vector3(q[0], y, q[1]), 1.15, int(q[0] * 10) % 4 != 0, 170 + int(q[0] * 30))
		K.block(b, Transform3D(Basis(), Vector3(0.46, y, -0.5)), Vector3(0.44, 0.2, 0.28), K.WOOD, 190, K.mass(0.9, 1.5))
	# the street
	P.slabs(b, -1.4, 1.2, 0.0, 1.1, 0.02, true, 200)
	P.potted(b, Vector3(0.2, 0, 0.14), 1.05, true, 210)
	P.potted(b, Vector3(0.86, 0, 0.14), 1.05, true, 214)
	Trees.into(b, ["strawberry", "olive", "judas"][e], 0, Vector3(1.1, 0, 0.98), [1.0, 1.0, 1.0][e])
	b.spot = Vector3(-0.2, 0.02, 0.86)


static func _double(b: Models.Builder, e: int) -> void:
	var m := K.mass(-0.4, 2.2)
	var a: Array = P.fine_room(b, -1.42, -0.02, -1.38, 0.0, 1.92, m, 10, P.BRICK)
	P.gable(b, -1.42, -0.02, -1.38, 0.0, 1.92, 0.48, "z", 30, P.WHITE, K.TILE, 0.1)
	var c: Array = P.fine_room(b, -0.02, 1.4, -1.38, -0.3, 1.66, m, 60, P.BRICK, P.OCHRE)
	P.gable(b, -0.02, 1.4, -1.38, -0.3, 1.66, 0.46, "z", 80, P.OCHRE, K.TILE, 0.1)
	# left: doors out to a small balcony over an arch
	P.arch(b, (a[0][0] as Transform3D).translated_local(Vector3(0, 0, 0.02)), 0.7, 0.24, 0.24, 0.6, 0.86, m, 100)
	P.panel(b, a[0][0], 0.46, 0.94, 0.0, 0.62, 0.03, P.BLUE[2], PixelArt.Surf.BOARDS)
	P.balcony(b, a[0][0], 0.14, 1.26, 1.06, 0.34, e != 1, 110)
	P.panel(b, a[0][0], 0.54, 0.86, 1.08, 1.68, 0.02, K.HOLE)
	P.panel(b, a[0][0], 0.49, 0.91, 1.68, 1.77, 0.03, P.BRICK[3], PixelArt.Surf.PLASTER)
	for x: float in [0.28, 1.12]:
		P.window(b, a[0][0], x, 1.3, 0.18, 0.32, true, 1)
	for z: float in [0.36, 1.0]:
		P.window(b, a[2][0], z, 1.2, 0.22, 0.38, true, 2)
		P.window(b, a[2][0], z, 0.5, 0.2, 0.3, false, 2)
	for x: float in [0.4, 1.0]:
		P.window(b, a[1][0], x, 1.2, 0.22, 0.38, true, 2)
		P.window(b, c[1][0], x, 1.06, 0.22, 0.36, true, 2)
	# right: stone steps up its front to a door on the second floor
	P.door(b, c[0][0], 1.08, 0.32, 0.6, 140, P.BLUE, false, 0.84)
	P.window(b, c[0][0], 0.46, 1.0, 0.22, 0.36, true, 3)
	P.window(b, c[3][0], 0.56, 1.0, 0.22, 0.36, true, 3)
	P.stairs(b, Vector3(0.1, 0, -0.1), Vector3(1, 0, 0), 0.78, 0.8, 0.38, 6, 150)
	K.block(b, Transform3D(Basis(), Vector3(1.14, 0, -0.1)), Vector3(0.52, 0.82, 0.38), P.FIELD, 160, K.mass(-0.3, 1.0), 0.12)
	P.potted(b, Vector3(1.3, 0.82, 0.0), 0.7, true, 162)
	# in front
	P.slabs(b, -1.36, 1.0, 0.1, 1.15, 0.02, true, 170)
	match e:
		0:
			P.potted(b, Vector3(-1.26, 0, 0.5), 1.0, true, 180)
			P.pithos(b, Vector3(1.24, 0, 0.42), 0.55, 0.04, true, 184)
		1:
			P.crate(b, Vector3(1.22, 0, 0.44), 0.34, 0.1, 180)
			P.barrel(b, Vector3(0.86, 0, 0.36), 184)
		2:
			P.basin(b, Vector3(1.16, 0, 0.5), Vector2(0.42, 0.34), 0.2, 180)
	Trees.into(b, ["almond", "olive", "fig"][e], 0, Vector3(1.08, 0, 1.08), [1.0, 1.0, 0.86][e])
	b.spot = Vector3(-0.35, 0.02, 0.85)


static func _porch(b: Models.Builder, e: int) -> void:
	var hi := 1.56
	var m := K.mass(-0.4, 1.9)
	var x0 := -1.16
	var x1 := 1.16
	var a: Array = P.fine_room(b, x0, x1, -1.4, -0.22, hi, m, 10, P.BRICK)
	P.gable(b, x0, x1, -1.4, 0.36, hi, 0.6, "z", 30, P.WHITE, K.TILE, 0.14, 5)
	# the porch: four columns, a beam with a painted band, the gable with a disc in it
	for x: float in [-1.02, -0.36, 0.36, 1.02]:
		P.column(b, Vector3(x, 0.1, 0.24), 1.34, 50 + int(x * 10))
	K.block(b, Transform3D(Basis(), Vector3(0, hi - 0.14, 0.26)), Vector3(x1 - x0, 0.16, 0.2), P.WHITE, 60, m, 0.05)
	P.face(b, [Vector3(x0, hi - 0.14, -0.22), Vector3(x1, hi - 0.14, -0.22), Vector3(x1, hi - 0.14, 0.2), Vector3(x0, hi - 0.14, 0.2)], K.WOOD[0], Vector3.DOWN)
	P.panel(b, Transform3D(Basis(), Vector3(x0, 0, 0.37)), 0.0, x1 - x0, hi - 0.1, hi, 0.0, P.BLUE[2], PixelArt.Surf.PLASTER)
	P.face(b, [Vector3(-0.8, hi + 0.08, 0.372), Vector3(0.8, hi + 0.08, 0.372), Vector3(0, hi + 0.5, 0.372)], P.BLUE[2], Vector3.BACK, PixelArt.Surf.PLASTER)
	K.face_round(b, Vector3(0, hi + 0.23, 0.385), Vector3.BACK, 0.12, P.OCHRE[3], 64, 8)
	for x: float in [x0 - 0.1, 0.0, x1 + 0.1]:  # clay leaves on the corners and the peak of the roof
		K.block(b, Transform3D(Basis(), Vector3(x, hi + (0.62 if x == 0.0 else -0.04), 0.46)), Vector3(0.12, 0.2, 0.06), P.BRICK, 70, K.mass(hi - 0.4, hi + 0.9))
	K.block(b, Transform3D(Basis(), Vector3(0, -0.2, 0.06)), Vector3(x1 - x0 + 0.1, 0.3, 0.72), P.WALL, 74, K.mass(-0.3, 0.3), 0.08)
	K.block(b, Transform3D(Basis(), Vector3(0, -0.2, 0.52)), Vector3(1.0, 0.25, 0.24), P.WALL, 76, K.mass(-0.3, 0.3), 0.08)
	P.door(b, a[0][0], 1.16, 0.42, 0.86, 80, P.BLUE, false, 0.1)
	for x: float in [0.44, 1.88]:
		P.window(b, a[0][0], x, 0.62, 0.26, 0.42, true, 1)
	for k: int in [2, 3]:
		for z: float in [0.32, 0.86]:
			P.window(b, a[k][0], z, 0.96, 0.22, 0.36, true, 2)
	for x: float in [0.5, 1.16, 1.82]:
		P.window(b, a[1][0], x, 0.96, 0.22, 0.36, true, 2)
	P.slabs(b, -0.62, 0.62, 0.66, 1.4, 0.02, true, 90)
	for s: float in [-1.0, 1.0]:
		if e == 1:
			K.lump(b, Vector3(s * 1.08, 0, 0.74), Vector3(0.34, 0.28, 0.16), P.GREEN, 100 + int(s), null, 8, 3)
			P.potted(b, Vector3(s * 0.84, 0, 1.12), 1.1, true, 104 + int(s) * 3)
		Trees.into(b, ["cypress", "olive", "judas"][e], 0, Vector3(s * 1.14, 0, 1.08), [1.7, 0.9, 1.05][e])
	b.spot = Vector3(0, 0.02, 0.98)


static func _garden(b: Models.Builder, e: int) -> void:
	var lo := 1.06
	var hi := 1.86
	var m := K.mass(-0.4, 2.1)
	# a tall middle, two lower wings, one hall of columns before all three
	var a: Array = P.fine_room(b, -0.62, 0.62, -1.42, -0.5, hi, m, 10, P.BLUE)
	P.hip(b, -0.62, 0.62, -1.42, -0.5, hi, 0.4, 30, 0.13, 3)
	for s: float in [-1.0, 1.0]:
		var x0 := -1.44 if s < 0 else 0.62
		var c: Array = P.fine_room(b, x0, x0 + 0.82, -1.38, -0.5, lo, m, 50 + int(s) * 9, P.BLUE)
		P.lean(b, x0 - (0.08 if s < 0 else 0.0), x0 + 0.82 + (0.08 if s > 0 else 0.0), -1.46, -0.5, 1.42, 1.1, 70 + int(s) * 9)
		P.panel(b, c[1][0], 0.0, 0.82, lo, 1.36, 0.0, P.WHITE[2], PixelArt.Surf.PLASTER)
		var out: Array = c[2 if s < 0 else 3]
		var end := -1.44 if s < 0 else 1.44
		P.face(b, [Vector3(end, lo, -0.5), Vector3(end, lo, -1.38), Vector3(end, 1.38, -1.38)], P.WHITE[2], Vector3(s, 0, 0), PixelArt.Surf.PLASTER)
		P.window(b, out[0], 0.44, 0.48, 0.22, 0.34, true, 2)
		P.window(b, c[0][0], 0.41, 0.44, 0.24, 0.36, true, 1)
		P.window(b, c[1][0], 0.41, 0.48, 0.22, 0.32, true, 1)
	for x: float in [0.34, 0.9]:
		P.window(b, a[0][0], x, 1.34, 0.22, 0.34, true, 3)
		P.window(b, a[1][0], x, 1.24, 0.22, 0.34, true, 3)
	P.door(b, a[0][0], 0.62, 0.42, 0.78, 100, P.BLUE)
	P.lean(b, -1.52, 1.52, -0.5, 0.08, 1.16, 0.92, 110, K.TILE, 3)
	for i in 6:
		P.column(b, Vector3(-1.4 + i * 0.56, 0.06, -0.02), 0.82, 115 + i * 4)
	K.beam(b, Vector3(-1.48, 0.9, -0.02), Vector3(1.48, 0.9, -0.02), 0.09, P.WHITE, 140, m)
	K.block(b, Transform3D(Basis(), Vector3(0, -0.2, -0.2)), Vector3(3.0, 0.27, 0.66), P.WALL, 142, K.mass(-0.3, 0.3), 0.08)
	# the garden: slabs round a long pool, hedges at the ends, pots at its corners
	P.slabs(b, -1.3, 1.3, 0.14, 1.42, 0.02, true, 150)
	match e:
		2:
			P.basin(b, Vector3(0, 0.02, 0.8), Vector2(0.7, 0.7), 0.16, 160)
			K.block(b, Transform3D(Basis(), Vector3(0, 0.1, 0.8)), Vector3(0.18, 0.44, 0.18), P.WHITE, 164, m, 0.05)
			K.drum(b, Vector3(0, 0.54, 0.8), 0.2, 0.26, 0.08, P.WHITE, 165, P.BLUE[4], 9)
		_:
			P.basin(b, Vector3(0, 0.02, 0.8), Vector2(1.36, 0.46), 0.13, 160)
	for s: float in [-1.0, 1.0]:
		P.potted(b, Vector3(s * 0.86, 0.02, 0.46), 0.95, e != 1, 170 + int(s) * 4)
		P.potted(b, Vector3(s * 0.86, 0.02, 1.16), 0.95, e != 1, 180 + int(s) * 4)
		for z: float in [0.42, 0.8]:
			K.lump(b, Vector3(s * 1.3, 0, z), Vector3(0.15, 0.3, 0.2), P.GREEN, 190 + int(s) + int(z * 9), null, 7, 3)
		Trees.into(b, ["cypress", "olive", "almond"][e], 0, Vector3(s * 1.26, 0, 1.24), [1.3, 0.7, 0.7][e])
	b.spot = Vector3(0, 0.02, 0.3)


static func _gallery(b: Models.Builder, e: int) -> void:
	var one := 0.84
	var two := 1.52
	var hi := 2.2
	var m := K.mass(-0.4, 2.5)
	var x0 := -1.38
	var x1 := 0.84
	var z0 := -1.4
	var z1 := -0.42
	var w := x1 - x0
	var a: Array = P.fine_room(b, x0, x1, z0, z1, hi, m, 10, P.OCHRE)
	var f: Transform3D = a[0][0]
	P.hip(b, x0, x1, z0, z1 + 0.36, hi, 0.5, 30, 0.12)
	P.chimney(b, Vector3(-0.8, hi + 0.24, -1.1), 0.36, 40)
	# posts from the ground to the eaves, two galleries between them
	for i in 5:
		var x := lerpf(x0 + 0.04, x1 - 0.04, i / 4.0)
		K.block(b, Transform3D(Basis(), Vector3(x, 0, z1 + 0.4)), Vector3(0.15, 0.12, 0.15), P.WHITE, 44 + i)
		K.beam(b, Vector3(x, 0.1, z1 + 0.4), Vector3(x, hi + 0.02, z1 + 0.4), 0.085, K.WOOD, 50 + i, m)
	P.balcony(b, f, 0.0, w, one, 0.42, e != 1, 60)
	P.balcony(b, f, 0.0, w, two, 0.42, e == 0, 80)
	K.beam(b, Vector3(x0, hi - 0.02, z1 + 0.4), Vector3(x1, hi - 0.02, z1 + 0.4), 0.09, K.WOOD, 100, m)
	for y: float in [one, two]:
		P.panel(b, f, w * 0.5 - 0.15, w * 0.5 + 0.15, y + 0.02, y + 0.58, 0.02, K.HOLE)
		P.panel(b, f, w * 0.5 - 0.2, w * 0.5 + 0.2, y + 0.58, y + 0.66, 0.03, P.BRICK[3], PixelArt.Surf.PLASTER)
		for x: float in [0.4, w - 0.4]:
			P.window(b, f, x, y + 0.24, 0.24, 0.32, true, 1)
	if e:  # washing or a carpet over the rail
		for q: Array in [[0.24, 0.34, P.BLUE], [1.5, 0.3, K.RED]]:
			P.panel(b, f, q[0], q[0] + q[1], two - 0.14, two + 0.3, 0.45, q[2][3], PixelArt.Surf.PLASTER)
			P.panel(b, f, q[0], q[0] + q[1], two - 0.08, two - 0.03, 0.46, P.WHITE[4], PixelArt.Surf.PLASTER)
	P.door(b, f, w * 0.5, 0.38, 0.68, 110, P.BLUE)
	for x: float in [0.4, w - 0.4]:
		P.window(b, f, x, 0.42, 0.24, 0.32, true, 2)
	for y: float in [0.48, one + 0.22, two + 0.2]:
		for x: float in [0.42, 1.11, 1.8]:
			P.window(b, a[1][0], x, y, 0.22, 0.34, y > 0.6, 2)
		for k: int in [2, 3]:
			P.window(b, a[k][0], 0.49, y, 0.22, 0.34, y > 0.6, 3)
	# a low wing at its side, a terrace on it
	var c: Array = P.fine_room(b, x1, 1.42, z0 + 0.06, z1 - 0.06, one, K.mass(-0.4, 1.3), 120, P.OCHRE)
	P.window(b, c[3][0], 0.43, 0.46, 0.22, 0.3, true, 2)
	P.slabs(b, x1, 1.4, z0 + 0.08, z1 - 0.08, one + 0.02, false, 130)
	for q: Array in [[Vector3((x1 + 1.42) * 0.5, one, z1 - 0.1), Vector3(1.44 - x1, 0.18, 0.1)], [Vector3(1.38, one, (z0 + z1) * 0.5), Vector3(0.1, 0.18, 0.86)]]:
		K.block(b, Transform3D(Basis(), q[0]), q[1], P.WHITE, 135, K.mass(0.2, 1.2), 0.05)
	P.potted(b, Vector3(1.16, one + 0.02, -0.72), 0.9, true, 138)
	# the street side: slabs, a bench, jars, a tree
	P.slabs(b, -1.4, 1.2, 0.05, 1.12, 0.02, true, 150)
	K.block(b, Transform3D(Basis(), Vector3(-1.0, 0, 0.2)), Vector3(0.6, 0.2, 0.22), P.WHITE, 160, K.mass(-0.3, 0.5))
	match e:
		0: P.basin(b, Vector3(1.12, 0, 0.42), Vector2(0.44, 0.36), 0.2, 164)
		1:
			P.pithos(b, Vector3(1.14, 0, 0.0), 0.6, 0.04, true, 164)
			P.pithos(b, Vector3(1.2, 0, 0.42), 0.5, 0.04, false, 170)
		2:
			P.crate(b, Vector3(1.14, 0, 0.1), 0.36, 0.15, 164)
			P.barrel(b, Vector3(1.18, 0, 0.5), 168)
	Trees.into(b, ["fig", "cypress", "olive"][e], 0, Vector3(1.12, 0, 1.14), [0.8, 1.5, 0.85][e])
	b.spot = Vector3(-0.15, 0.02, 0.7)
