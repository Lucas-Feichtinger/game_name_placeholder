extends RefCounted
## Woodcutter camp, 2x2, laid in a ring round the fire: a canvas tent (back left), a pile of trunks (back right),
## the high saw frame with a two-man saw (front left), the chopping block (front) and a stack of split wood (right).
## No house. Accent: the red blanket in the tent. The worker chops at the block.

const T := preload("res://scripts/grown_things.gd")
const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const Trees := preload("res://scripts/trees.gd")


## far: 0 near, 1 middle, 2 far (for now the game makes the far versions from the near one by itself).
static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	# four work places in a ring round the fire, each turned toward it (user, 2026-12-22: "not everything straight,
	# a circular pattern"), with open ground between them ("too cramped with things")
	var fire := Vector3(0.0, 0, -0.05)
	_fire(b, fire)
	P.turned(b, Vector3(-0.42, 0, -0.9), 0.32, _tent.bind(b, Vector3.ZERO))
	P.turned(b, Vector3(0.92, 0, -0.72), -0.42, _trunks.bind(b, Vector3.ZERO))
	P.turned(b, Vector3(-1.12, 0, 0.42), 0.22, _saw_frame.bind(b, Vector3.ZERO))
	P.turned(b, Vector3(0.18, 0, 1.0), 0.0, _block.bind(b, Vector3.ZERO))
	P.turned(b, Vector3(1.16, 0, 0.62), -0.85, _woodstack.bind(b, Vector3.ZERO))
	_ground(b)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.dog(b, Vector3(1.1, 0, 0.06), 2.7, T.GOAT, 500)
	P.basket(b, Vector3(0.36, 0, 0.36), 0.13, P.OCHRE, 506)
	T.stack(b, Vector3(1.24, 0, 1.4), 3, 3, Vector3(0.13, 0.1, 0.3), K.WOOD, 510)
	b.spot = Vector3(0.18, 0, 1.34)  # in front of the block, facing back toward it


## A: a ridge tent open to the front, its mouth showing the bed with the red blanket.
static func _tent(b: Models.Builder, at: Vector3) -> void:
	var w := 0.56   # half the width at the foot
	var h := 0.9    # the ridge
	var z0 := -0.52  # back
	var z1 := 0.42  # mouth
	var m := K.mass(0.0, h)
	var p := func(x: float, y: float, z: float) -> Vector3: return at + Vector3(x, y, z)
	# the dark inside first, so the mouth reads as an opening
	K.piece(b, [p.call(-w * 0.9, 0.02, z0 + 0.04), p.call(w * 0.9, 0.02, z0 + 0.04), p.call(0, h * 0.95, z0 + 0.04)], K.HOLE, Vector3.BACK)
	K.piece(b, [p.call(-w * 0.9, 0.015, z0), p.call(w * 0.9, 0.015, z0), p.call(w * 0.9, 0.015, z1), p.call(-w * 0.9, 0.015, z1)], K.EARTH[0], Vector3.UP)
	# the two sides, in folds from the ridge down to the pegged foot
	K.sheet(b, p.call(0, h, z1 + 0.04), p.call(0, h, z0), p.call(-w, 0.02, z1 + 0.1), p.call(-w, 0.02, z0 - 0.06), 0.05, K.CLOTH, 11, m, 4, 3)
	K.sheet(b, p.call(0, h, z0), p.call(0, h, z1 + 0.04), p.call(w, 0.02, z0 - 0.06), p.call(w, 0.02, z1 + 0.1), 0.05, K.CLOTH, 12, m, 4, 3)
	K.sheet(b, p.call(0, h, z0), p.call(0, h, z0), p.call(w, 0.02, z0 - 0.06), p.call(-w, 0.02, z0 - 0.06), 0.0, K.CLOTH, 13, m, 1, 2)  # the back
	# the flaps, tied back on both sides of the mouth
	for s in [-1.0, 1.0]:
		K.sheet(b, p.call(0, h * 0.98, z1 + 0.05), p.call(0, h * 0.98, z1 + 0.05), p.call(s * w * 0.95, 0.03, z1 + 0.14), p.call(s * w * 0.55, 0.03, z1 + 0.2), 0.0, K.CLOTH, 14 + int(s), m, 1, 2)
	# poles: the ridge sticks out a little, a pole at each end
	K.beam(b, p.call(0, h + 0.01, z0 - 0.12), p.call(0, h + 0.01, z1 + 0.16), 0.06, K.WOOD, 20)
	for z in [z0 - 0.05, z1 + 0.08]:
		K.beam(b, p.call(0, 0, z), p.call(0, h, z), 0.055, K.WOOD, 21)
	# guy ropes to pegs at the front corners
	for s in [-1.0, 1.0]:
		K.beam(b, p.call(0, h, z1 + 0.14), p.call(s * 0.38, 0.0, z1 + 0.42), 0.035, K.SACK, 22)
	# inside: a bed of straw with the red blanket turned down, a pack in the corner
	K.block(b, Transform3D(Basis(Vector3.UP, 0.05), p.call(-0.08, 0.02, -0.06)), Vector3(0.52, 0.1, 0.66), K.GRAIN, 30, K.mass(0.0, 0.4))
	K.block(b, Transform3D(Basis(Vector3.UP, 0.08), p.call(-0.08, 0.12, 0.06)), Vector3(0.54, 0.07, 0.44), K.RED, 31, K.mass(0.0, 0.25))


## Beside the tent: a fire in its ring, the kettle hanging from a tripod over it.
static func _fire(b: Models.Builder, at: Vector3) -> void:
	K.fire(b, at, 1.1, 40)
	var top := at + Vector3(0, 0.62, 0)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		K.beam(b, at + Vector3(cos(a), 0, sin(a)) * 0.28, top, 0.04, K.WOOD, 41 + i)
	K.beam(b, top, top - Vector3(0, 0.3, 0), 0.02, K.METAL, 45)
	K.drum(b, at + Vector3(0, 0.2, 0), 0.1, 0.12, 0.14, K.METAL, 46, K.METAL[1], 8, K.mass(0.0, 0.6))


## B: three rows of long trunks, their pale cut ends to the front, held by stakes.
static func _trunks(b: Models.Builder, at: Vector3) -> void:
	var r := 0.155
	var m := K.mass(0.0, 1.0)
	var rows := [3, 2, 1]  # the pile of trunks: the camp's outline
	for k in rows.size():
		var n: int = rows[k]
		for i in n:
			var x := (i - (n - 1) * 0.5) * r * 2.02
			var y := r + k * r * 1.74
			var back := at.z - 0.5 - K.rnd(i + k * 7, 50) * 0.08
			var front := at.z + 0.42 + K.rnd(i + k * 7, 51) * 0.12
			var s := r * (0.92 + K.rnd(i + k * 7, 52) * 0.14)
			K.trunk(b, Vector3(at.x + x, y, back), Vector3(at.x + x + (K.rnd(i, 53) - 0.5) * 0.04, y, front), s, 54 + i + k * 9, m, 1)
	for sx in [-1.0, 1.0]:  # stakes at the sides
		for z in [-0.35, 0.3]:
			var foot := at + Vector3(sx * (r * 3.2 + 0.03), 0, z)
			K.beam(b, foot, foot + Vector3(sx * 0.05, 0.62, 0), 0.06, K.WOOD, 70 + int(z * 10))


## C: the high saw frame along the left edge, its trunk pointing at the camera so the cut end shows. Two trestles,
## the long saw standing in the trunk near its front end, sawdust below.
static func _saw_frame(b: Models.Builder, at: Vector3) -> void:
	var top := 1.08
	var m := K.mass(0.0, top + 0.2)
	for z in [-0.42, 0.42]:
		for s in [-1.0, 1.0]:  # legs splayed to the sides, crossing at the top
			K.beam(b, at + Vector3(s * 0.3, 0, z), at + Vector3(-s * 0.05, top + 0.1, z + s * 0.02), 0.07, K.WOOD, 80 + int(z * 10) + int(s), m)
		K.beam(b, at + Vector3(-0.22, 0.42, z), at + Vector3(0.22, 0.42, z), 0.05, K.WOOD, 84, m)  # a brace
	K.trunk(b, at + Vector3(0.04, top + 0.15, -0.72), at + Vector3(-0.03, top + 0.15, 0.66), 0.18, 85, K.mass(top - 0.15, top + 0.62), 2, 9)
	# a plank already sawn off, leaning against the front trestle
	K.block(b, Transform3D(Basis(Vector3.RIGHT, 0.55), at + Vector3(0.32, 0.0, -0.05)), Vector3(0.24, 0.045, 0.8), K.WOOD, 86)
	K.tool(b, at + Vector3(0.0, 0.42, 0.34), at + Vector3(0.0, top + 0.66, 0.34), "saw", 87)
	K.heap(b, at + Vector3(0.05, 0, 0.32), 0.36, 0.07, K.GRAIN, 88)  # sawdust


## D, along the front edge: split wood stacked in a low, neat wall, every billet's end to the front, bark on top.
static func _woodstack(b: Models.Builder, at: Vector3) -> void:
	var w := 0.6
	var h := 0.36
	var d := 0.32
	var m := K.mass(-0.2, h)
	K.block(b, Transform3D(Basis(), at + Vector3(0, 0, -0.02)), Vector3(w - 0.04, h, d - 0.04), K.BARK, 100, m)
	var rows := 4
	for k in rows:  # the split ends, row by row, offset like masonry
		var y0 := k * h / rows
		var y1 := y0 + h / rows - 0.015
		var n := 4 if k % 2 == 0 else 3
		for i in n:
			var x0 := -w * 0.5 + (i + (0.0 if k % 2 == 0 else 0.5)) * w / 4.0 + 0.01
			var x1 := x0 + w / 4.0 - 0.02
			var z := d * 0.5 + K.rnd(i * 3 + k, 102) * 0.025
			var col := K.shade(K.WOOD, m, (y0 + y1) * 0.5, 0.0, 103 + i + k * 13, 0.5)
			var q := [at + Vector3(x0, y0, z), at + Vector3(x1, y0, z), at + Vector3(x1, y1, z), Vector3.ZERO, at + Vector3(x0, y1, z)]
			K.piece(b, [q[0], q[1], q[2], q[4]], col, Vector3(0, 0.25, 1))
	for i in 2:  # bark slabs laid over the top
		var x := -w * 0.5 + (i + 0.5) * w / 2.0
		K.block(b, Transform3D(Basis(Vector3.BACK, 0.06 * (i - 0.5)), at + Vector3(x, h, 0)), Vector3(w / 2.0 + 0.05, 0.05, d + 0.08), K.BARK, 112 + i, K.mass(h - 0.3, h + 0.05))
	for x in [-w * 0.5 - 0.05, w * 0.5 + 0.05]:  # stakes at its ends
		K.beam(b, at + Vector3(x, 0, 0.1), at + Vector3(x, h + 0.1, 0.08), 0.06, K.WOOD, 110)


## D: the chopping block, the axe in it, a split billet on top, wedges and chips round it.
static func _block(b: Models.Builder, at: Vector3) -> void:
	K.drum(b, at, 0.23, 0.2, 0.32, K.BARK, 120, K.WOOD[3], 9)
	K.tool(b, at + Vector3(0.36, 0.02, 0.18), at + Vector3(0.06, 0.38, 0.02), "axe", 121)
	K.block(b, Transform3D(Basis(Vector3.UP, 0.7), at + Vector3(-0.08, 0.32, -0.02)), Vector3(0.12, 0.12, 0.26), K.WOOD, 122)
	for i in 2:  # billets lying where they fell
		var a := 0.6 + i * 1.7
		K.block(b, Transform3D(Basis(Vector3.UP, a), at + Vector3(cos(a), 0, sin(a)) * 0.34), Vector3(0.11, 0.1, 0.27), K.WOOD, 124 + i)


## A stump of a felled tree, and a young pine in the corner, so the plot doesn't end in a hard edge.
static func _ground(b: Models.Builder) -> void:
	K.drum(b, Vector3(-0.5, 0, 0.36), 0.15, 0.13, 0.15, K.BARK, 141, K.WOOD[3], 7)
	Trees.into(b, "pine", Trees.count("pine") - 1, Vector3(-1.32, 0, -1.38), 1.0)
