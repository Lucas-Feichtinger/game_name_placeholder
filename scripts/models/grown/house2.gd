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

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const Trees := preload("res://scripts/trees.gd")


static func build(b: Models.Builder, _tier: int, variant: int, _far: int) -> void:
	match variant % 4:
		0: _courtyard(b)
		1: _terrace(b)
		2: _balcony(b)
		3: _merchant(b)


static func _courtyard(b: Models.Builder) -> void:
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
	# the colonnade across the back of the court, the door behind it
	P.door(b, a[0][0], 1.42, 0.36, 0.7, 100, P.BLUE)
	P.lean(b, -0.78, 0.78, -0.6, -0.12, 1.08, 0.88, 110)
	for x: float in [-0.62, -0.21, 0.21, 0.62]:
		P.column(b, Vector3(x, 0.02, -0.2), 0.8, 115 + int(x * 10))
	# the court: slabs, the basin, two pots; a low wall to the street, pale gateposts
	P.slabs(b, -0.76, 0.76, -0.6, 1.1, 0.02, false, 130)
	P.basin(b, Vector3(0, 0.02, 0.5), Vector2(0.62, 0.4), 0.14, 140)
	for s in [-1.0, 1.0]:
		P.potted(b, Vector3(s * 0.56, 0.02, 0.86), 0.95, true, 150 + int(s) * 4)
		K.block(b, Transform3D(Basis(), Vector3(s * 0.4, 0, 1.12)), Vector3(0.16, 0.62, 0.16), P.WHITE, 160, m, 0.05)
		K.block(b, Transform3D(Basis(), Vector3(s * 0.4, 0.62, 1.12)), Vector3(0.22, 0.07, 0.22), P.WHITE, 161, m, 0.05)
		K.block(b, Transform3D(Basis(), Vector3(s * 0.6, 0, 1.12)), Vector3(0.3, 0.3, 0.12), P.WHITE, 162, m, 0.05)
	b.spot = Vector3(0, 0, 1.42)


static func _terrace(b: Models.Builder) -> void:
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
	P.lean(b, -0.1, 1.46, -1.36, -0.16, 2.12, 1.86, 120, K.TILE, 4)
	K.beam(b, Vector3(-0.08, y + 0.74, -0.34), Vector3(1.42, y + 0.74, -0.34), 0.09, K.WOOD, 125, K.mass(1.2, 2.2))
	K.block(b, Transform3D(Basis(), Vector3(0.7, y, -0.68)), Vector3(0.42, 0.22, 0.28), K.WOOD, 126, K.mass(0.9, 1.5))
	for x: float in [0.12, 1.2]:
		P.potted(b, Vector3(x, y, -0.08), 0.85, x < 0.5, 130 + int(x * 5))
	# in front: slabs to the door, a cypress, pots
	P.slabs(b, -1.2, 0.5, 0.0, 1.05, 0.02, true, 140)
	P.potted(b, Vector3(-0.38, 0, 0.1), 1.05, true, 150)
	P.potted(b, Vector3(-1.2, 0, 0.1), 1.05, true, 154)
	Trees.into(b, "cypress", 0, Vector3(1.22, 0, 0.62), 1.55)
	b.spot = Vector3(-0.2, 0.02, 0.8)


static func _balcony(b: Models.Builder) -> void:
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
	P.balcony(b, front, -0.04, w + 0.04, mid + 0.04, 0.4, true, 100)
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
	K.block(b, Transform3D(Basis(), Vector3(-0.95, hi + 0.2, -1.0)), Vector3(0.22, 0.56, 0.22), P.WHITE, 290, K.mass(1.6, 3.0))
	# in front: slabs, a bench, one olive in the corner
	P.slabs(b, -1.3, 0.9, -0.05, 0.98, 0.02, true, 300)
	K.block(b, Transform3D(Basis(), Vector3(1.32, 0, -0.55)), Vector3(0.22, 0.22, 0.7), P.WHITE, 310, K.mass(-0.3, 0.5))
	P.pithos(b, Vector3(1.34, 0, 0.06), 0.5, 0.04, true, 315)
	Trees.into(b, "olive", 0, Vector3(1.08, 0, 1.08), 0.92)
	b.spot = Vector3(-0.5, 0.02, 0.7)


static func _merchant(b: Models.Builder) -> void:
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
		P.amphora(b, Vector3(0.62 + i * 0.27, 0.02, 0.22), Vector3.UP, 130 + i * 5)
	Trees.into(b, "strawberry", 0, Vector3(1.28, 0, 1.2), 0.8)
	b.spot = Vector3(-0.3, 0.02, 1.25)
