extends RefCounted
## Tier 1 buildings, grown the way the trees are. Each one is its own form: a dark core, then many small
## pieces, each with its own facing and a colour from a ramp. `scripts/grown_kit.gd` holds the pieces.

const K := preload("res://scripts/grown_kit.gd")
const Trees := preload("res://scripts/trees.gd")


static func olive(b: Models.Builder) -> void:
	# a fieldstone store at the back left, open to the crushing yard
	var hut := Transform3D(Basis(Vector3.UP, 0.15), Vector3(-0.55, 0, -0.7))
	K.hut_walls(b, hut, 1.15, 0.85, 0.78, K.STONE, 3, true)
	K.thatch_roof(b, hut, 1.15, 0.85, 0.78, 0.42, 3)
	# the trapetum: a stone ring, a dark basin, a millstone standing in it on a beam
	var crush := Vector3(0.48, 0, 0.32)
	for i in 12:
		var a := i * TAU / 12.0
		K.stone(b, crush + Vector3(cos(a) * 0.38, 0.1, sin(a) * 0.38), Vector3(0.14, 0.16, 0.1), 20 + i)
	K.disc(b, crush + Vector3(0, 0.07, 0), Vector3.UP, 0.3, [Color("4a3428"), Color("5a4030"), Color("6a4c38"), Color("6a4c38"), Color("7a5c44")], 30, 10)
	var face := Vector3(0.1, 0.25, 1).normalized()
	var hub := crush + Vector3(0, 0.32, 0)
	K.tube(b, [hub - face * 0.05, hub + face * 0.04], 0.2, 0.2, K.STONE, 31, 8)
	K.disc(b, hub + face * 0.045, face, 0.19, K.STONE, 32, 8)
	K.post(b, crush + Vector3(-0.34, 0, 0.08), 0.42, 0.035, K.WOOD, 33, 5)
	K.tube(b, [crush + Vector3(-0.34, 0.4, 0.08), hub + Vector3(0, 0.16, 0)], 0.025, 0.02, K.WOOD, 34, 4)
	for i in 3:
		K.barrel(b, Vector3(-0.15 + i * 0.22, 0, 0.85), 0.9, 30 + i)
	for i in 4:
		K.basket(b, Vector3(0.85 + (i % 2) * 0.22, 0, -0.15 + (i / 2) * 0.22), 40 + i)
	K.amphora(b, Vector3(-1.15, 0, 0.2), 0.9, 50)
	K.amphora(b, Vector3(-1.0, 0, 0.4), 0.7, 51)
	# a hoe against the basin
	K.tube(b, [crush + Vector3(-0.2, 0.02, 0.2), crush + Vector3(-0.05, 0.55, 0.12)], 0.012, 0.012, K.WOOD, 55, 4)
	Trees.into(b, "olive", 2, Vector3(1.05, 0, -0.95), 1.15)
	K.paving(b, Vector3(0.35, 0, 0.2), Vector2(1.3, 1.1), 60, K.STONE)
	K.bush(b, Vector3(-1.3, 0, 1.15), 0.8, "oak")
	K.tufts(b, [Vector3(1.3, 0, 0.9), Vector3(-1.35, 0, -1.2), Vector3(0.2, 0, 1.35)])
	b.spot = Vector3(0.15, 0, 0.45)


static func fishery(b: Models.Builder) -> void:
	# the gear hut on the land half (z < 0), the jetty on the water half
	var hut := Transform3D(Basis(Vector3.UP, -0.2), Vector3(-0.45, 0, -0.85))
	K.hut_walls(b, hut, 1.05, 0.8, 0.72, K.PLASTER, 7)
	K.tiled_roof(b, hut, 1.05, 0.8, 0.72, 0.38, 7)
	# nets on poles beside the hut
	for x in [-1.2, -0.55]:
		K.post(b, Vector3(x, 0, -0.15), 0.55, 0.02, K.WOOD, 12, 4)
	K.tube(b, [Vector3(-1.2, 0.52, -0.15), Vector3(-0.55, 0.52, -0.15)], 0.015, 0.015, K.WOOD, 13, 4)
	for i in 4:
		var at := Vector3(-1.1 + i * 0.16, 0.32, -0.15)
		K.quad(b, at, Vector3(0.07, 0, 0), Vector3(0, 0.22, 0), K.tone(K.CLOTH, Vector3(0, 0, 1), 0.3, 14 + i))
	# fish drying on a rack
	K.post(b, Vector3(0.35, 0, -1.2), 0.42, 0.02, K.WOOD, 16, 4)
	K.post(b, Vector3(0.9, 0, -1.2), 0.42, 0.02, K.WOOD, 17, 4)
	K.tube(b, [Vector3(0.35, 0.4, -1.2), Vector3(0.9, 0.4, -1.2)], 0.015, 0.015, K.WOOD, 18, 4)
	for i in 5:
		K.slab(b, Transform3D(Basis(), Vector3(0.42 + i * 0.1, 0.28, -1.2)), Vector3(0.04, 0.1, 0.02), [Color("8a9098"), Color("9aa3a8"), Color("b0b6ba"), Color("c4c8cc"), Color("d0d4d6")], 19 + i)
	# the jetty, on the water tiles
	var j := Vector3(0.15, 0, 0.55)
	K.paving(b, j, Vector2(0.55, 1.7), 25, K.WOOD)
	for z in [-0.6, 0.1, 0.7]:
		for x in [-0.18, 0.18]:
			K.tube(b, [j + Vector3(x, -0.55, z), j + Vector3(x, 0.08, z)], 0.035, 0.03, K.WOOD, 26 + int(z * 10) + int(x * 10), 5)
	K.post(b, j + Vector3(0.2, 0.04, 0.7), 0.16, 0.04, K.WOOD, 28, 5)  # bollard
	K.basket(b, j + Vector3(-0.1, 0.04, 0.2), 30, Color("9aa3a8"))
	K.basket(b, j + Vector3(-0.08, 0.04, 0.45), 31, Color("9aa3a8"))
	K.tufts(b, [Vector3(1.2, 0, -1.2), Vector3(-1.35, 0, -1.3)])
	b.spot = j + Vector3(0, 0.05, 0.1)


static func lumberjack(b: Models.Builder) -> void:
	# an A-frame tent at the back, open to the front: a ridge along z and a cloth down each side
	var t := Transform3D(Basis(Vector3.UP, -0.2), Vector3(-0.15, 0, -0.7))
	K.tube(b, [t * Vector3(0, 0.64, -0.52), t * Vector3(0, 0.64, 0.22)], 0.025, 0.022, K.WOOD, 6, 5)
	for z in [-0.48, 0.16]:
		K.tube(b, [t * Vector3(-0.5, 0.05, z), t * Vector3(0, 0.64, z)], 0.02, 0.016, K.WOOD, 7, 4)
		K.tube(b, [t * Vector3(0.5, 0.05, z), t * Vector3(0, 0.64, z)], 0.02, 0.016, K.WOOD, 8, 4)
	K.quad(b, t * Vector3(0, 0.22, -0.38), t.basis * Vector3(0.2, 0, 0), t.basis * Vector3(0, 0.14, 0), K.DARK)
	for side in [-1.0, 1.0]:
		var n := (t.basis * Vector3(side, 0.9, 0)).normalized()
		for i in 8:
			var z := -0.48 + i * 0.09
			var sag := 0.045 * sin(i / 7.0 * PI)
			var a: Vector3 = t * Vector3(0, 0.6, z)
			var foot: Vector3 = t * Vector3(side * (0.5 + K.rnd(i, 11) * 0.05), 0.04, z)
			var mid: Vector3 = (a + foot) * 0.5 + t.basis * Vector3(side * 0.02, -sag, 0)
			var col := K.tone(K.CLOTH, n, 0.4, 9 + i + int(side) * 3)
			if i % 3 == 0:
				col = col.darkened(0.14)
			var w := 0.055
			var along := t.basis * Vector3(0, 0, w)
			K.face(b, a - along, a + along, mid + along, mid - along, col)
			K.face(b, mid - along, mid + along, foot + along * 0.75, foot - along * 0.75, col.darkened(0.06))
	K.quad(b, t * Vector3(0.32, 0.26, 0.24), t.basis * Vector3(0.07, 0, 0), t.basis * Vector3(0, 0.2, 0), K.tone(K.CLOTH, Vector3(0, 0, 1), 0.3, 19))
	# the fire, ringed with stones, in front of the tent
	var fire := Vector3(0.55, 0, -0.15)
	for i in 7:
		K.stone(b, fire + Vector3(cos(i * 0.9) * 0.18, 0.04, sin(i * 0.9) * 0.18), Vector3(0.07, 0.05, 0.06), 40 + i)
	K.stone(b, fire + Vector3(0, 0.04, 0), Vector3(0.08, 0.04, 0.08), 48, [Color("c45a28"), Color("e07830"), Color("e8902a"), Color("f0a040"), Color("f0c060")])
	# the log stack on the left, cut ends toward the front
	var pile := Vector3(-1.05, 0, 0.15)
	for r in 3:
		for k in 4:
			var x := -0.26 + k * 0.18 + (0.09 if r == 1 else 0.0)
			K.log(b, pile + Vector3(x, 0.07 + r * 0.15, -0.36), pile + Vector3(x, 0.07 + r * 0.15, 0.36), 0.06, 50 + r * 5 + k)
	# the saw bench
	var saw := Transform3D(Basis(Vector3.UP, -0.4), Vector3(0.75, 0, 0.25))
	for x in [-0.32, 0.32]:
		K.post(b, saw * Vector3(x, 0, -0.1), 0.38, 0.02, K.WOOD, 70, 4)
		K.post(b, saw * Vector3(x, 0, 0.1), 0.38, 0.02, K.WOOD, 71, 4)
		K.tube(b, [saw * Vector3(x, 0.38, -0.12), saw * Vector3(x, 0.38, 0.12)], 0.02, 0.02, K.WOOD, 72, 4)
	K.tube(b, [saw * Vector3(-0.55, 0.46, 0), saw * Vector3(0.55, 0.46, 0)], 0.09, 0.08, K.BARK, 73, 6)
	K.slab(b, Transform3D(saw.basis, saw * Vector3(0.1, 0.46, 0)), Vector3(0.015, 0.42, 0.01), [K.IRON, K.IRON, K.IRON, K.IRON, K.IRON], 74)
	# trunks waiting, chopping block
	K.log(b, Vector3(-0.15, 0.07, 1.02), Vector3(0.55, 0.07, 1.1), 0.07, 80)
	K.log(b, Vector3(0.0, 0.2, 0.95), Vector3(0.62, 0.22, 1.16), 0.055, 81)
	K.tube(b, [Vector3(0.35, 0, 0.55), Vector3(0.35, 0.22, 0.55)], 0.16, 0.14, K.BARK, 84, 6)
	K.tube(b, [Vector3(0.45, 0.22, 0.55), Vector3(0.62, 0.48, 0.5)], 0.012, 0.012, K.WOOD, 85, 4)
	K.tufts(b, [Vector3(-0.2, 0, -0.3), Vector3(1.2, 0, 0.9), Vector3(-1.2, 0, 1.2)])
	b.spot = Vector3(0.4, 0, 0.35)


static func warehouse(b: Models.Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.15, 0, -0.35))
	K.hut_walls(b, f, 1.55, 0.95, 0.7, K.STONE, 11)
	# the upper storey, set forward on joists
	var up := f * Transform3D(Basis(), Vector3(0, 0.7, 0.08))
	for i in 6:
		K.tube(b, [f * Vector3(-0.7 + i * 0.28, 0.68, -0.4), f * Vector3(-0.7 + i * 0.28, 0.68, 0.55)], 0.03, 0.03, K.WOOD, 20 + i, 4)
	K.hut_walls(b, up, 1.65, 1.05, 0.58, K.PLASTER, 12)
	K.tiled_roof(b, up, 1.65, 1.05, 0.58, 0.48, 12)
	# chimney
	K.tube(b, [up * Vector3(-0.5, 0.55, -0.2), up * Vector3(-0.5, 1.15, -0.2)], 0.1, 0.08, K.TILE, 30, 5)
	# outside stair
	var stair := f * Vector3(0.95, 0, 0.1)
	for i in 6:
		K.slab(b, Transform3D(f.basis, stair + f.basis * Vector3(i * 0.14, 0.06 * (i + 1), 0)), Vector3(0.16, 0.12 * (i + 1), 0.28), K.STONE, 40 + i)
	# balcony
	K.slab(b, Transform3D(up.basis, up * Vector3(0, 0.02, 0.62)), Vector3(0.7, 0.04, 0.22), K.WOOD, 45)
	for i in 5:
		K.post(b, up * Vector3(-0.28 + i * 0.14, 0.04, 0.7), 0.22, 0.012, K.WOOD, 46 + i, 4)
	# goods
	for i in 3:
		K.crate(b, Vector3(-0.7 + i * 0.32, 0, 0.7), 0.1 * i, 50 + i)
	K.crate(b, Vector3(-0.55, 0.24, 0.7), 0.3, 54)
	for i in 3:
		K.barrel(b, Vector3(0.4 + i * 0.24, 0, 0.75), 0.85, 60 + i)
	for i in 3:
		K.sack(b, Vector3(-0.2 + i * 0.18, 0, 1.15), 70 + i)
	K.bush(b, Vector3(-1.2, 0, 1.15), 0.7, "oak")
	K.tufts(b, [Vector3(1.2, 0, 1.2), Vector3(0.2, 0, 1.4)])
	b.spot = Vector3(0.1, 0, 0.85)


static func harbour(b: Models.Builder) -> void:
	var y := 0.12
	# the quay, flagstones
	K.paving(b, Vector3(0, y, 0.2), Vector2(4.4, 2.6), 2, K.STONE)
	# the stoa at the back
	var hall := Transform3D(Basis(), Vector3(-0.35, y, -0.85))
	K.hut_walls(b, hall, 3.6, 0.7, 1.15, K.STONE, 5, false)
	# three dark doorways
	for x in [-1.2, 0.0, 1.2]:
		K.quad(b, Vector3(-0.35 + x, y + 0.4, -0.48), Vector3(0.22, 0, 0), Vector3(0, 0.4, 0), K.DARK)
	# columns
	for i in 7:
		var x := -1.9 + i * 0.52
		K.tube(b, [Vector3(x, y, 0.05), Vector3(x, y + 1.05, 0.05)], 0.07, 0.06, K.MARBLE, 10 + i, 6)
	K.slab(b, Transform3D(Basis(), Vector3(-0.35, y + 1.2, -0.4)), Vector3(3.8, 0.12, 1.2), K.MARBLE, 18)
	K.tiled_roof(b, Transform3D(Basis(), Vector3(-0.35, y, -0.4)), 3.7, 1.15, 1.28, 0.45, 5)
	# the office tower
	var tower := Transform3D(Basis(), Vector3(1.85, y, -0.7))
	K.hut_walls(b, tower, 0.75, 0.7, 1.45, K.PLASTER, 8)
	K.tiled_roof(b, tower, 0.75, 0.7, 1.45, 0.32, 8)
	# goods and the crane
	for i in 8:
		K.amphora(b, Vector3(-1.8 + (i % 4) * 0.22, y, 0.55 + (i / 4) * 0.24), 0.85, 30 + i)
	for i in 3:
		K.crate(b, Vector3(0.3 + (i % 2) * 0.32, y + (i / 2) * 0.26, 0.7), 0.2, 40 + i)
	for i in 3:
		K.sack(b, Vector3(-0.6 + i * 0.22, y, 0.85), 50 + i)
	K.post(b, Vector3(1.35, y, 0.85), 1.7, 0.05, K.WOOD, 60, 5)
	K.tube(b, [Vector3(1.35, y + 1.65, 0.85), Vector3(1.35, y + 1.9, 1.55)], 0.03, 0.025, K.WOOD, 61, 4)
	K.sack(b, Vector3(1.35, y + 1.15, 1.5), 62)
	Trees.into(b, "olive", 0, Vector3(2.05, y, 0.45), 1.2)
	Trees.into(b, "cypress", 0, Vector3(-2.15, y, -1.15), 1.7)
	K.tufts(b, [Vector3(-2.1, y, 1.2), Vector3(2.1, y, 1.15)])
	b.spot = Vector3(-0.2, y, 0.55)


static func temple(b: Models.Builder) -> void:
	# the stylobate, courses of marble
	for step in 3:
		var s := 1.0 - step * 0.06
		K.slab(b, Transform3D(Basis(), Vector3(0, 0.08 + step * 0.1, 0)), Vector3(5.6 * s, 0.1, 2.4 * s), K.MARBLE, 3 + step)
	var y := 0.38
	# the cella
	var cella := Transform3D(Basis(), Vector3(0, y, -0.1))
	K.hut_walls(b, cella, 3.2, 1.0, 1.35, K.MARBLE, 6)
	# columns along both long sides
	for z in [-1.05, 0.95]:
		for i in 8:
			var x := -2.45 + i * 0.7
			K.tube(b, [Vector3(x, y, z), Vector3(x, y + 1.45, z)], 0.08, 0.065, K.MARBLE, 20 + i + int(z * 3), 7)
	K.slab(b, Transform3D(Basis(), Vector3(0, y + 1.5, -0.05)), Vector3(5.2, 0.12, 2.2), K.MARBLE, 40)
	K.tiled_roof(b, Transform3D(Basis(), Vector3(0, y, -0.05)), 5.0, 2.1, 1.55, 0.55, 6)
	# the altar in front
	K.slab(b, Transform3D(Basis(), Vector3(0, y + 0.15, 1.2)), Vector3(0.45, 0.3, 0.35), K.STONE, 50)
	K.stone(b, Vector3(0, y + 0.38, 1.2), Vector3(0.12, 0.08, 0.12), 51, [Color("c45a28"), Color("e07830"), Color("e8902a"), Color("f0a040"), Color("f0c060")])
	K.amphora(b, Vector3(-1.6, y, 0.7), 0.9, 55)
	K.amphora(b, Vector3(1.6, y, 0.7), 0.85, 56)
	Trees.into(b, "cypress", 1, Vector3(-2.9, 0, -1.2), 1.8)
	Trees.into(b, "cypress", 0, Vector3(2.9, 0, -1.15), 1.6)
	K.tufts(b, [Vector3(-2.8, 0, 1.2), Vector3(2.8, 0, 1.15)])
	b.spot = Vector3(0, y, 1.15)


## The yards round the four sculpted tier 1 huts. The huts themselves stay as they are.
static func yard(b: Models.Builder, v: int) -> void:
	match v:
		0:
			_stable(b)
			K.low_wall(b, Vector3(0.25, 0, -1.25), Vector3(1.2, 0, -1.25), 10)
			K.low_wall(b, Vector3(1.2, 0, -1.25), Vector3(1.2, 0, 0.0), 11)
			K.paving(b, Vector3(0.8, 0, -0.6), Vector2(0.9, 1.1), 12)
			_well(b, Vector3(0.95, 0, -0.55))
			_garden(b, Vector3(-0.85, 0, 0.85), 3)
			Trees.into(b, "plane", 2, Vector3(1.1, 0, -1.1), 0.9)
			K.amphora(b, Vector3(0.35, 0, -1.15), 0.7, 20)
			K.basket(b, Vector3(-0.25, 0, 1.25), 21)
			K.bush(b, Vector3(-1.3, 0, 0.3), 0.7)
			K.tufts(b, [Vector3(-1.35, 0, 1.35), Vector3(-0.2, 0, 1.4)])
			b.spot = Vector3(0.75, 0, -0.2)
		1:
			K.paving(b, Vector3(0.02, 0, 0.3), Vector2(1.5, 0.9), 13)
			K.slab(b, Transform3D(Basis(Vector3.UP, 0.3), Vector3(-1.15, 0.08, 0.3)), Vector3(0.65, 0.16, 0.18), K.STONE, 14)
			Trees.into(b, "almond", 2, Vector3(1.15, 0, 0.4), 0.85)
			for p in [Vector3(-1.3, 0, 0.0), Vector3(-1.2, 0, 0.9), Vector3(1.3, 0, 1.0), Vector3(0.6, 0, 1.25)]:
				K.bush(b, p, 0.65)
			_garden(b, Vector3(0.05, 0, 1.15), 2)
			K.amphora(b, Vector3(-1.0, 0, 1.25), 0.7, 16)
			b.spot = Vector3(0.15, 0, 0.3)
		2:
			K.low_wall(b, Vector3(-1.0, 0, -0.4), Vector3(-1.4, 0, 1.05), 17)
			K.low_wall(b, Vector3(-1.4, 0, 1.05), Vector3(-0.4, 0, 1.4), 18)
			K.low_wall(b, Vector3(0.9, 0, -0.35), Vector3(1.4, 0, 1.05), 19)
			K.low_wall(b, Vector3(1.4, 0, 1.05), Vector3(0.4, 0, 1.4), 20)
			for x in [-0.18, 0.18]:
				K.post(b, Vector3(x, 0, 1.4), 0.55, 0.03, K.WOOD, 21, 4)
			K.tube(b, [Vector3(-0.22, 0.55, 1.4), Vector3(0.22, 0.55, 1.4)], 0.025, 0.025, K.WOOD, 22, 4)
			K.paving(b, Vector3(0, 0, 0.7), Vector2(0.4, 1.3), 23)
			Trees.into(b, "plane", 2, Vector3(-1.05, 0, 0.5), 0.95)
			K.amphora(b, Vector3(-0.95, 0, -0.05), 0.75, 24)
			_garden(b, Vector3(0.85, 0, 0.75), 3)
			K.bush(b, Vector3(-0.6, 0, 1.15), 0.6)
			K.bush(b, Vector3(0.4, 0, 1.2), 0.55, "almond")
			b.spot = Vector3(-0.1, 0, 0.35)
		3:
			_henhouse(b)
			K.stone(b, Vector3(1.1, 0.2, -1.1), Vector3(0.4, 0.35, 0.4), 30, K.THATCH)
			K.tube(b, [Vector3(-0.2, 0.02, -1.3), Vector3(0.35, 0.02, -1.25)], 0.04, 0.035, K.BARK, 31, 5)
			K.tube(b, [Vector3(-0.15, 0.1, -1.28), Vector3(0.3, 0.1, -1.22)], 0.035, 0.03, K.BARK, 32, 5)
			Trees.into(b, "oak", 3, Vector3(1.05, 0, -0.3), 0.8)
			K.paving(b, Vector3(0.65, 0, -0.65), Vector2(0.45, 0.65), 33)
			_laundry(b, Vector3(-1.25, 0, 0.7), Vector3(-0.3, 0, 1.15))
			K.basket(b, Vector3(-0.25, 0, 0.55), 34)
			K.bush(b, Vector3(-1.3, 0, 0.15), 0.7)
			K.tufts(b, [Vector3(0.0, 0, 1.35), Vector3(-1.3, 0, 1.3)])
			b.spot = Vector3(-0.3, 0, 0.3)


static func _stable(b: Models.Builder) -> void:
	var y := Vector3(0.05, 0, 0.65)
	for z in [-0.32, 0.0, 0.32]:
		K.post(b, y + Vector3(0.35, 0, z), 0.6, 0.025, K.BARK, 80, 4)
		K.post(b, y + Vector3(1.05, 0, z), 0.44, 0.025, K.BARK, 81, 4)
	K.thatch_roof(b, Transform3D(Basis(Vector3.BACK, -0.2), y + Vector3(0.7, 0, 0)), 0.8, 0.75, 0.5, 0.18, 82)
	K.stone(b, y + Vector3(1.05, 0.1, 0.05), Vector3(0.16, 0.12, 0.4), 83, K.REED)
	# the donkey: a few blocks, sized against a person
	K.slab(b, Transform3D(Basis(Vector3.UP, PI), y + Vector3(0.85, 0.28, 0.15)), Vector3(0.42, 0.16, 0.16), K.BARK, 84)
	K.slab(b, Transform3D(Basis(Vector3.UP, PI), y + Vector3(0.62, 0.38, 0.15)), Vector3(0.12, 0.1, 0.08), K.BARK, 85)


static func _well(b: Models.Builder, p: Vector3) -> void:
	for i in 8:
		var a := i * TAU / 8.0
		K.stone(b, p + Vector3(cos(a) * 0.1, 0.1, sin(a) * 0.1), Vector3(0.07, 0.08, 0.05), 90 + i)
	K.quad(b, p + Vector3(0, 0.14, 0), Vector3(0.06, 0, 0), Vector3(0, 0, 0.06), Color("2a3a40"))
	for x in [-0.11, 0.11]:
		K.post(b, p + Vector3(x, 0.08, 0), 0.32, 0.015, K.WOOD, 100, 4)
	K.tube(b, [p + Vector3(-0.12, 0.4, 0), p + Vector3(0.12, 0.4, 0)], 0.015, 0.015, K.WOOD, 101, 4)
	K.tube(b, [p + Vector3(0, 0.4, 0), p + Vector3(0.02, 0.22, 0)], 0.006, 0.006, K.WOOD, 102, 3)


static func _garden(b: Models.Builder, p: Vector3, rows: int) -> void:
	K.slab(b, Transform3D(Basis(), p + Vector3(0, 0.015, 0)), Vector3(0.7, 0.03, rows * 0.22), [Color("5a3e28"), Color("6a4a30"), Color("7a5a3e"), Color("8a6848"), Color("9a7854")], 110)
	for r in rows:
		for i in 4:
			b.card(p + Vector3(-0.24 + i * 0.16, 0.08, (r - (rows - 1) * 0.5) * 0.2), Vector2(0.12, 0.1), K.tone([Color("3a5a2a"), Color("4a6e34"), Color("5a8240"), Color("6a9448"), Color("7aa854")], Vector3.UP, 0.1, r * 4 + i), K.C.TUFT, Vector3.UP)


static func _henhouse(b: Models.Builder) -> void:
	var c := Vector3(0.85, 0, 0.55)
	K.hut_walls(b, Transform3D(Basis(), c), 0.55, 0.4, 0.42, K.PLASTER, 120)
	K.thatch_roof(b, Transform3D(Basis(), c), 0.55, 0.4, 0.42, 0.18, 120)
	K.quad(b, c + Vector3(-0.08, 0.12, 0.22), Vector3(0.05, 0, 0), Vector3(0, 0.06, 0), K.DARK)
	# a short wattle run
	K.low_wall(b, c + Vector3(-0.4, 0, 0.35), c + Vector3(0.5, 0, 0.45), 121)
	K.low_wall(b, c + Vector3(0.5, 0, 0.45), c + Vector3(0.55, 0, -0.35), 122)
	# a hen
	K.slab(b, Transform3D(Basis(Vector3.UP, 0.4), c + Vector3(0.15, 0.08, -0.1)), Vector3(0.1, 0.08, 0.07), [Color("c4a050"), Color("d4b060"), Color("e0c070"), Color("e8d080"), Color("f0dc90")], 123)


static func _laundry(b: Models.Builder, a: Vector3, c: Vector3) -> void:
	K.post(b, a, 0.55, 0.015, K.WOOD, 130, 4)
	K.post(b, c, 0.55, 0.015, K.WOOD, 131, 4)
	K.tube(b, [a + Vector3(0, 0.5, 0), c + Vector3(0, 0.5, 0)], 0.008, 0.008, K.WOOD, 132, 3)
	var mid := (a + c) * 0.5 + Vector3(0, 0.38, 0)
	K.quad(b, mid, (c - a).normalized() * 0.2, Vector3(0, 0.12, 0), K.tone([Color("c8d0d8"), Color("d8e0e6"), Color("e8eef2"), Color("f2f4f6"), Color("f8f8f8")], Vector3(0, 0, 1), 0.4, 133))
