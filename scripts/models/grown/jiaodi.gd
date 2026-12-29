extends RefCounted
## The jiaodi ring, 3x2: everything looks at the round of sand in the middle, where two wrestlers in horned caps have each
## other by the shoulders. Benches stand round it in a broken ring, people on them; two green roofs set at an angle keep
## off the sun behind, and the great drum beats at the right front.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const SAND := [Color("a8905c"), Color("c0a66c"), Color("d2ba7e"), Color("dec892"), Color("e6d4a6")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var c := Vector3(-0.06, 0, 0.3)
	K.cyl(b, c - Vector3(0, 0.3, 0), c + Vector3(0, 0.14, 0), 1.06, 1.04, E.PLINTH, 1, K.mass(-0.3, 0.3), 14)
	K.face_round(b, c + Vector3(0, 0.145, 0), Vector3.UP, 1.02, E.LACQUER[2], 2, 14)
	K.face_round(b, c + Vector3(0, 0.155, 0), Vector3.UP, 0.92, SAND[3], 3, 14)
	K.face_round(b, c + Vector3(0, 0.162, 0), Vector3.UP, 0.4, SAND[2], 4, 10)
	for i in 2:
		_wrestler(b, c + Vector3((i * 2 - 1) * 0.2, 0.15, 0.04), PI / 2.0 if i == 0 else -PI / 2.0, i, 10 + i * 12)
	_stand(b, Vector3(-1.52, 0, -0.82), 0.62, 40)
	_stand(b, Vector3(1.26, 0, -0.94), -0.42, 80)
	for q: Array in [[Vector3(-1.62, 0, 0.72), 1.35], [Vector3(-1.02, 0, 1.3), 2.7]]:  # benches in the open
		P.turned(b, q[0], q[1], func() -> void: _bench(b, 2, 120 + int(q[1] * 10)))
	E.drum(b, Vector3(1.5, 0, 0.9), 0.36, 150)
	P.turned(b, Vector3(1.5, 0, 1.36), PI, func() -> void:
		E.person(b, E.SILK[3], [Vector3(-0.2, 0.5, 0.12), Vector3(0.18, 0.38, 0.2)], 160))
	E.banner(b, Vector3(-0.42, 0, -1.4), 1.8, E.SILK[3], 170)
	E.banner(b, Vector3(0.24, 0, -1.4), 1.8, E.SILK[0], 176)
	E.banner(b, Vector3(2.12, 0, 0.36), 1.4, E.SILK[2], 182)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for x: float in [-2.1, 2.1]:
		T.brazier(b, Vector3(x, 0, 0.02 if x < 0.0 else 0.2), 0.5, 500 + int(x) * 9)
	for i in 4:
		E.lantern(b, Vector3([-1.96, -1.28, 1.2, 1.9][i], 0.82, -0.42), 530 + i * 3)
	b.spot = Vector3(0.62, 0.16, 0.66)


## Broad, bare to the waist, leaning in; horns on his cap.
static func _wrestler(b: Models.Builder, at: Vector3, yaw: float, i: int, salt: int) -> void:
	P.turned(b, at, yaw, func() -> void:
		var skin := [Color("9c6a4a"), Color("b47c56"), Color("c48c64"), Color("d29c74"), Color("dcaa84")]
		var belt: Array = E.SILK[3] if i else E.SILK[0]
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0.12 * s, 0, -0.08 * s - 0.08), Vector3(0.05 * s, 0.26, -0.04), 0.1, skin, salt)
		K.cyl(b, Vector3(0, 0.22, -0.05), Vector3(0, 0.32, -0.02), 0.12, 0.125, [belt[0], belt[0], belt[1], belt[1], belt[2]], salt + 1, null, 7)
		K.cyl(b, Vector3(0, 0.3, -0.03), Vector3(0, 0.52, 0.08), 0.115, 0.14, skin, salt + 2, null, 7, null, skin[3])
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0.13 * s, 0.48, 0.07), Vector3(0.13 * s, 0.46, 0.3), 0.075, skin, salt + 3)
			K.beam(b, Vector3(0.05 * s, 0.68, 0.14), Vector3(0.13 * s, 0.8, 0.16), 0.05, P.WHITE, salt + 4)
		K.lump(b, Vector3(0, 0.52, 0.13), Vector3(0.08, 0.17, 0.08), skin, salt + 5, null, 6, 2)
		K.lump(b, Vector3(0, 0.6, 0.12), Vector3(0.085, 0.1, 0.085), K.BARK, salt + 6, null, 6, 1))


static func _bench(b: Models.Builder, people: int, salt: int) -> void:
	K.block(b, Transform3D(Basis(), Vector3(0, 0.14, 0)), Vector3(0.9, 0.06, 0.2), K.WOOD, salt)
	for x: float in [-0.36, 0.36]:
		K.block(b, Transform3D(Basis(), Vector3(x, 0, 0)), Vector3(0.08, 0.15, 0.18), K.WOOD, salt + 1)
	for i in people:
		var x := -0.26 + i * 0.5 / maxi(1, people - 1)
		var up := (i + salt) % 2 == 0
		P.turned(b, Vector3(x, 0.18, 0), 0.1 * (i - 1), func() -> void:
			E.person(b, E.SILK[(i + salt) % 4], [Vector3(-0.16, 0.4 if up else 0.12, 0.08), Vector3(0.16, 0.42 if up else 0.12, 0.08)], salt + 4 + i * 6, true))


## A roof of green tiles on four posts, a bench of people under it.
static func _stand(b: Models.Builder, at: Vector3, yaw: float, salt: int) -> void:
	P.turned(b, at, yaw, func() -> void:
		for x: float in [-0.52, 0.52]:
			for z: float in [-0.3, 0.26]:
				E.post(b, Vector3(x, 0, z), 0.92, salt, 0.08)
		E.roof(b, Vector3(0, 0.94, -0.02), Vector2(0.72, 0.48), Vector2(0.44, 0.0), 0.42, 1.4, 0.12, 0.07, E.JADE, Surf.TILES, salt + 4, 3, 2)
		K.beam(b, Vector3(-0.46, 1.38, -0.02), Vector3(0.46, 1.38, -0.02), 0.1, E.RIDGE, salt + 30)
		_bench(b, 3, salt + 6))
