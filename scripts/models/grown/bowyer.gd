extends RefCounted
## The bowyer, 2x2: the shooting lane goes slantwise from corner to corner, targets of straw before a bank of earth at
## its far end. The bowyer's shed is long, thin and open like a boathouse, staves of yew drying under its roof, and the
## bow in the clamp points down the lane.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	T.patch(b, Vector3(0.5, 0, 0.1), 0.86, 1.36, K.EARTH[4], Surf.SAND, 8)
	K.lump(b, Vector3(0.96, -0.1, -1.24), Vector3(0.62, 0.92, 0.34), T.TURF, 10, null, 10, 3)
	K.lump(b, Vector3(0.36, -0.1, -1.3), Vector3(0.44, 0.7, 0.28), T.TURF, 11, null, 9, 3)
	for q: Array in [[0.3, -0.84, 0.3, 0.06], [0.98, -0.72, 0.34, -0.12], [1.3, -0.06, 0.24, -0.3]]:
		_target(b, Vector3(q[0], 0, q[1]), q[2], q[3], 14 + int(q[0] * 10))
	# the shed along the left
	var m := K.mass(-0.3, 1.2)
	for z: float in [-1.36, -0.5, 0.36, 1.2]:
		K.beam(b, Vector3(-1.4, -0.1, z), Vector3(-1.4, 0.92, z), 0.1, K.WOOD, 40, m)
		K.beam(b, Vector3(-0.62, -0.1, z), Vector3(-0.62, 0.92, z), 0.1, K.WOOD, 41, m)
	P.panel(b, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-1.38, 0, 1.2)), 0.0, 2.56, -0.2, 0.9, 0.0, K.WOOD[1], Surf.BOARDS)
	P.panel(b, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-1.42, 0, -1.36)), 0.0, 2.56, -0.2, 0.9, 0.0, K.WOOD[2], Surf.BOARDS)
	P.gable(b, -1.44, -0.58, -1.4, 1.22, 0.94, 0.44, "z", 44, K.WOOD, K.TILE, 0.14, 3)
	for i in 7:  # staves leaning in a row along the open side
		var z := -1.14 + i * 0.2
		K.beam(b, Vector3(-0.5, 0, z), Vector3(-0.66, 0.96, z + 0.03), 0.05, K.WOOD if i % 2 else P.OCHRE, 60 + i)
	for i in 4:
		K.beam(b, Vector3(-1.26 + i * 0.14, 0.98, -1.3), Vector3(-1.26 + i * 0.14, 0.98, 1.1), 0.05, P.OCHRE, 68 + i)
	P.turned(b, Vector3(-1.02, 0, 0.72), PI / 2, func() -> void: T.table(b, 0.8, 0.34, 0.36, 72))
	K.fire(b, Vector3(-0.28, 0, 1.24), 0.9, 76)
	T.vat(b, Vector3(-0.28, 0.16, 1.24), 0.14, 0.14, K.CLAY, P.OCHRE[3], 88, 8)
	# the bow in its clamp, half bent
	var o := Vector3(0.02, 0.46, 0.46)
	K.trunk(b, o - Vector3(0, 0.46, 0), o - Vector3(0, 0.04, 0), 0.1, 90, null, 1, 6)
	var last := o + Vector3(-0.56, 0.0, 0.3)
	for i in 6:
		var u := lerpf(-1.0, 1.0, (i + 1) / 6.0)
		var p := o + Vector3(u * 0.56, 0.0, 0.3 * u * u)
		K.beam(b, last, p, 0.06, P.OCHRE, 92)
		last = p
	K.beam(b, o + Vector3(-0.56, 0, 0.3), o + Vector3(0.56, 0, 0.3), 0.045, P.WHITE, 93)
	# arrows in jars, feathers, finished bows on a stand
	for k in 2:
		var at := Vector3(0.46 + k * 0.36, 0, 1.3)
		K.cyl(b, at, at + Vector3(0, 0.3, 0), 0.1, 0.13, K.CLAY, 96 + k, null, 7, null, K.HOLE)
		for i in 4:
			var d := Vector3(cos(i * 1.6) * 0.07, 0, sin(i * 1.6) * 0.07)
			K.beam(b, at + d * 0.5 + Vector3(0, 0.1, 0), at + d * 1.5 + Vector3(0, 0.52, 0), 0.045, K.WOOD, 98)
			K.block(b, Transform3D(Basis(), at + d * 1.5 + Vector3(0, 0.48, 0)), Vector3(0.08, 0.11, 0.05), [K.RED, P.WHITE][i % 2], 99)
	P.basket(b, Vector3(1.26, 0, 1.14), 0.16, P.WHITE, 102)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.dog(b, Vector3(0.56, 0, -0.1), 0.5, T.OX, 500)
	for i in 5:  # staves to season
		K.beam(b, Vector3(0.02 + i * 0.09, 0, -0.42), Vector3(-0.02 + i * 0.09, 1.1, -0.62), 0.05, K.WOOD, 506 + i)
	P.basket(b, Vector3(1.0, 0, 0.12), 0.13, P.WHITE, 514)
	b.spot = Vector3(0.12, 0, 0.98)


static func _target(b: Models.Builder, at: Vector3, r: float, yaw: float, salt: int) -> void:
	P.turned(b, at, yaw, func() -> void:
		var c := Vector3(0, r + 0.2, 0)
		for s in [-1.0, 1.0]:
			K.beam(b, Vector3(s * r * 0.8, 0, 0.1), Vector3(s * r * 0.3, r * 2.0 + 0.2, -0.04), 0.06, K.WOOD, salt)
		K.beam(b, Vector3(0, 0, -0.4), Vector3(0, r * 1.7, -0.04), 0.06, K.WOOD, salt + 1)
		K.cyl(b, c - Vector3(0, 0, 0.04), c + Vector3(0, 0, 0.07), r, r, K.THATCH, salt + 2, null, 12, K.THATCH[1], P.WHITE[4])
		K.face_round(b, c + Vector3(0, 0, 0.076), Vector3.BACK, r * 0.7, K.RED[2], salt + 3, 12)
		K.face_round(b, c + Vector3(0, 0, 0.082), Vector3.BACK, r * 0.42, P.WHITE[4], salt + 4, 10)
		K.face_round(b, c + Vector3(0, 0, 0.088), Vector3.BACK, r * 0.18, K.RED[2], salt + 5, 8)
		for i in 2:
			var e := c + Vector3((i - 0.4) * r * 0.5, (0.3 - i * 0.5) * r, 0.08)
			K.beam(b, e, e + Vector3(0.05, 0.08, 0.3), 0.045, K.WOOD, salt + 6)
			K.block(b, Transform3D(Basis(), e + Vector3(0.05, 0.05, 0.28)), Vector3(0.05, 0.09, 0.08), P.BLUE, salt + 7))
