extends RefCounted
## The mirror maker, 2x2: the furnace stands in the middle under a pointed green roof on six posts, its chimney coming out
## of the top, and the work goes round it: clay moulds in a fan on the left, the pour in front, on the right the wheel
## where mirrors are polished; the finished ones stand on lacquered stands and flash in the sun.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const SHINE := [Color("b08a3c"), Color("caa450"), Color("deb964"), Color("e8ca7c"), Color("e8d28e")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	var c := Vector3(-0.08, 0, -0.5)
	K.cyl(b, c - Vector3(0, 0.3, 0), c + Vector3(0, 0.1, 0), 0.98, 0.96, E.PLINTH, 1, K.mass(-0.3, 0.3), 12, null, E.PLINTH[3])
	K.cyl(b, c + Vector3(0, 0.08, 0), c + Vector3(0, 0.72, 0), 0.4, 0.28, E.LOAM, 3, K.mass(0, 0.9), 9)
	K.cyl(b, c + Vector3(0, 0.7, 0), c + Vector3(0, 1.98, 0), 0.17, 0.13, E.LOAM, 5, K.mass(0, 1.9), 7, null, K.HOLE)
	P.panel(b, Transform3D(Basis(), c + Vector3(-0.15, 0, 0.39)), 0.0, 0.3, 0.12, 0.42, 0.0, K.GLOW[2])
	K.lump(b, c + Vector3(0, 0.1, 0.42), Vector3(0.18, 0.09, 0.12), K.GLOW, 7, null, 7, 1)
	for i in 6:
		var a := i * TAU / 6.0
		E.post(b, c + Vector3(cos(a) * 0.82, 0.08, sin(a) * 0.76), 0.92, 9 + i, 0.09)
	E.roof(b, c + Vector3(0, 1.02, 0), Vector2(1.08, 0.98), Vector2(0.2, 0.18), 0.6, 1.45, 0.18, 0.07, E.JADE, Surf.TILES, 20, 4, 3)
	E._hips(b, c + Vector3(0, 1.02, 0), Vector2(1.08, 0.98), Vector2(0.2, 0.18), 0.6, 0.18, 24)
	b.vent(c + Vector3(0, 1.98, 0), "coal")
	for i in 6:  # moulds laid out to cool, the metal still red in the last two
		var a := 2.35 + i * 0.36
		var r := 1.36 if i % 2 else 1.02
		var at := c + Vector3(cos(a) * r - 0.1, 0, sin(a) * r + 0.74)
		at = at.clamp(Vector3(-1.4, 0, -1.4), Vector3(1.4, 0, 1.4))
		K.cyl(b, at, at + Vector3(0, 0.1, 0), 0.19, 0.17, K.CLAY, 70 + i, null, 8, null, K.CLAY[1])
		K.face_round(b, at + Vector3(0, 0.106, 0), Vector3.UP, 0.12, K.GLOW[2] if i < 2 else SHINE[2], 80 + i, 8)
	_mirror(b, Vector3(1.22, 0, 0.98), 0.32, -0.25, 100)
	_mirror(b, Vector3(0.72, 0, 1.3), 0.21, 0.1, 110)
	_mirror(b, Vector3(1.32, 0, 0.24), 0.23, -0.5, 120)
	# the polisher at his wheel
	K.block(b, Transform3D(Basis(), Vector3(0.38, 0, 0.72)), Vector3(0.34, 0.28, 0.24), K.WOOD, 130)
	K.cyl(b, Vector3(0.38, 0.42, 0.64), Vector3(0.38, 0.42, 0.8), 0.16, 0.16, K.STONE, 131, null, 9, K.STONE[2], K.STONE[3])
	P.basket(b, Vector3(-0.12, 0, 1.32), 0.15, SHINE, 134)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	E.lantern(b, Vector3(-0.72, 0.78, 0.36), 500)
	E.lantern(b, Vector3(0.6, 0.78, 0.36), 504)
	T.cat(b, Vector3(0.8, 0, 0.72), 2.2, T.COAL, 508)
	E.jar(b, Vector3(-1.4, 0, 0.42), 0.55, P.BLUE, P.WHITE, 512)
	b.spot = Vector3(0.0, 0, 0.62)


## A round mirror on its stand; its back carries a boss and a ring.
static func _mirror(b: Models.Builder, at: Vector3, r: float, yaw: float, salt: int) -> void:
	P.turned(b, at, yaw, func() -> void:
		var c := Vector3(0, r + 0.24, 0)
		var n := Vector3(0, 0.35, 1).normalized()
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(s * r * 0.8, 0, 0.1), c + Vector3(s * r * 0.6, -r * 0.5, -0.04), 0.06, E.LACQUER, salt)
		K.beam(b, Vector3(-r, 0.06, 0.1), Vector3(r, 0.06, 0.1), 0.07, E.LACQUER, salt + 1)
		K.cyl(b, c - n * 0.05, c, r, r, SHINE, salt + 2, null, 12, SHINE[1], SHINE[2])
		K.face_round(b, c + n * 0.006, n, r * 0.84, Color("b4bfae"), salt + 4, 12)
		P.face(b, [c + n * 0.014 + Vector3(-r * 0.5, r * 0.02, 0), c + n * 0.014 + Vector3(-r * 0.1, r * 0.5, 0), c + n * 0.014 + Vector3(r * 0.12, r * 0.42, 0), c + n * 0.014 + Vector3(-r * 0.36, -r * 0.16, 0)], Color("dfe2d2"), n, Surf.PLAIN))
