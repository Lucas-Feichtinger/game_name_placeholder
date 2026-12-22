extends RefCounted
## The war machines of the Jade isles, on wheels, their front to +z: as they march (scripts/squad.gd) and as they stand in the
## war workshop, finished or half built.
## Use it with `const Machines := preload("res://scripts/grown_machines.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const E := preload("res://scripts/grown_east.gd")

static var _cache := {}


static func mesh(kind: String) -> ArrayMesh:
	if not _cache.has(kind):
		var b := Models.Builder.new()
		if kind == "crossbowcart":
			crossbow(b)
		else:
			trebuchet(b)
		_cache[kind] = b.commit()
	return _cache[kind]


## A wheel with six spokes standing along z.
static func wheel(b: Models.Builder, at: Vector3, r: float, salt: int) -> void:
	K.cyl(b, at - Vector3(0.04, 0, 0), at + Vector3(0.04, 0, 0), r, r, K.BARK, salt, K.mass(at.y - r, at.y + r), 10)
	for s: float in [-1.0, 1.0]:
		K.face_round(b, at + Vector3(0.042 * s, 0, 0), Vector3(s, 0, 0), r * 0.98, K.WOOD[2], salt + 1, 10)
		for i in 3:
			var d := Vector3(0, cos(i * PI / 3.0), sin(i * PI / 3.0)) * r * 0.86
			K.beam(b, at + Vector3(0.05 * s, 0, 0) - d, at + Vector3(0.05 * s, 0, 0) + d, 0.04, K.WOOD, salt + 2 + i)
		K.face_round(b, at + Vector3(0.09 * s, 0, 0), Vector3(s, 0, 0), r * 0.24, E.GOLD[3], salt + 6, 6)


static func _chassis(b: Models.Builder, half: Vector2, y: float, r: float, salt: int) -> void:
	var m := K.mass(-0.1, y + 0.4)
	for s: float in [-1.0, 1.0]:
		K.beam(b, Vector3(half.x * s, y, -half.y), Vector3(half.x * s, y, half.y), 0.09, K.WOOD, salt, m)
		for z: float in [-0.7, 0.7]:
			wheel(b, Vector3((half.x + 0.1) * s, r, half.y * z), r, salt + 10)
	for z: float in [-0.9, 0.0, 0.9]:
		K.beam(b, Vector3(-half.x, y, half.y * z), Vector3(half.x, y, half.y * z), 0.08, K.WOOD, salt + 1, m)


## Three bows in one: a great crossbow on a cart, a sheaf of bolts beside it, a red shield board for its crew.
static func crossbow(b: Models.Builder) -> void:
	_chassis(b, Vector2(0.24, 0.42), 0.26, 0.17, 1)
	for s: float in [-1.0, 1.0]:
		K.beam(b, Vector3(0.12 * s, 0.28, 0.16), Vector3(0, 0.56, 0.1), 0.06, K.WOOD, 40)
	K.beam(b, Vector3(0, 0.56, -0.5), Vector3(0, 0.6, 0.46), 0.1, K.WOOD, 41, K.mass(0.2, 0.8))
	for k in 2:  # the bows, bent back, bound in red
		var z := 0.4 - k * 0.22
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0, 0.64, z), Vector3(0.3 * s, 0.66, z - 0.05), 0.065, E.LACQUER, 43 + k)
			K.beam(b, Vector3(0.3 * s, 0.66, z - 0.05), Vector3(0.52 * s, 0.68, z - 0.2), 0.05, E.LACQUER, 45 + k)
			K.beam(b, Vector3(0.52 * s, 0.68, z - 0.2), Vector3(0, 0.66, -0.2), 0.035, P.ROPE, 47)
	K.beam(b, Vector3(0, 0.68, -0.18), Vector3(0, 0.71, 0.62), 0.04, E.DRY, 48)
	K.beam(b, Vector3(0, 0.71, 0.6), Vector3(0, 0.715, 0.7), 0.06, E.GOLD, 49)
	P.panel(b, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(-0.3, 0.3, 0.3)), 0.0, 0.6, 0.0, 0.24, 0.0, E.LACQUER[3], PixelArt.Surf.BOARDS)
	for i in 4:
		K.beam(b, Vector3(-0.16 + i * 0.05, 0.32, -0.42), Vector3(-0.18 + i * 0.06, 0.58, -0.34), 0.03, E.DRY, 52 + i)


## The traction trebuchet: a long arm over a tall frame, a sling at one end, at the other the ropes a crew hangs on.
## `armed`: with its arm; without, a frame still waiting for it.
static func trebuchet(b: Models.Builder, armed := true) -> void:
	_chassis(b, Vector2(0.34, 0.56), 0.26, 0.18, 1)
	var top := 1.32
	var m := K.mass(0.0, 1.6)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.46, 0.46]:
			K.beam(b, Vector3(0.34 * s, 0.28, z), Vector3(0.2 * s, top, 0), 0.085, K.WOOD, 60, m)
		K.beam(b, Vector3(0.29 * s, 0.66, -0.3), Vector3(0.29 * s, 0.66, 0.3), 0.06, K.WOOD, 61, m)
	K.beam(b, Vector3(-0.28, top, 0), Vector3(0.28, top, 0), 0.11, E.LACQUER, 62)
	if not armed:
		return
	var tip := Vector3(0, 2.05, -1.02)  # thrown forward it swings over; at rest it hangs back
	var butt := Vector3(0, 1.0, 0.56)
	K.beam(b, butt, tip, 0.1, E.DRY, 63, m)
	for t: float in [0.2, 0.5, 0.8]:
		var p := butt.lerp(tip, t)
		K.block(b, Transform3D(Basis(Vector3.RIGHT, 0.6), p - Vector3(0, 0.07, 0)), Vector3(0.14, 0.14, 0.07), E.LACQUER, 64)
	K.beam(b, butt - Vector3(0.24, 0, 0), butt + Vector3(0.24, 0, 0), 0.07, K.WOOD, 65)
	for i in 4:
		K.beam(b, butt + Vector3(-0.21 + i * 0.14, 0, 0), Vector3(-0.27 + i * 0.18, 0.3, 0.78), 0.035, P.ROPE, 66 + i)
	for s: float in [-1.0, 1.0]:
		K.beam(b, tip, tip + Vector3(0.05 * s, -0.5, -0.14), 0.035, P.ROPE, 70)
	K.rock(b, tip + Vector3(0, -0.62, -0.14), Vector3(0.12, 0.14, 0.12), 72)
