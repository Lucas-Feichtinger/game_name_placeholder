extends RefCounted
## The rice farm, 2x2: water runs downhill through the whole plot. A man treads the wheel that lifts it into the top terrace
## at the back left; from there it falls over two stone edges to the front right. The store stands on legs in the middle
## of the water, where no mouse gets at it. Before it rice dries on mats, and the buffalo rests.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const WATER := Color("7aa8a4")
const MUDDY := Color("8a9c84")


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	# the three terraces, each lower than the one behind it
	E.plot(b, -1.5, 0.1, -1.5, -0.62, 0.5, WATER, Surf.PLAIN, P.FIELD, 3, 1)
	E.plot(b, -0.02, 1.52, -1.3, 0.1, 0.3, MUDDY, Surf.PLAIN, P.FIELD, 0, 20)
	E.plot(b, 0.55, 1.52, 0.02, 1.0, 0.14, WATER, Surf.PLAIN, P.FIELD, 4, 40)
	for q: Array in [[Vector3(0.12, 0.52, -0.86), 0.3], [Vector3(1.2, 0.32, 0.12), 0.14]]:  # where it falls over the edge
		var at: Vector3 = q[0]
		P.face(b, [at + Vector3(-0.12, 0, -0.05), at + Vector3(0.12, 0, -0.05), at + Vector3(0.14, q[1] - at.y + 0.02, 0.1), at + Vector3(-0.14, q[1] - at.y + 0.02, 0.1)], P.WHITE[4], Vector3(0.3, 0.6, 1), Surf.PLAIN)
	_store(b)
	_wheel(b)
	E.mat(b, Vector3(-0.3, 0, 0.62), Vector2(0.72, 0.5), 0.12, K.GRAIN, 60)
	E.mat(b, Vector3(-0.12, 0, 1.24), Vector2(0.8, 0.46), -0.08, K.GRAIN, 62)
	P.basket(b, Vector3(0.42, 0, 1.3), 0.15, K.GRAIN, 64)
	T.stook(b, Vector3(0.92, 0, 1.3), 0.85, K.GRAIN, 66)
	T.stook(b, Vector3(1.28, 0, 1.36), 0.75, K.GRAIN, 68)
	P.turned(b, Vector3(-1.08, 0, 1.12), 0.35, func() -> void: T.beast(b, true, 70))
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.hen(b, Vector3(-1.2, 0, 0.62), 0.5, true, 500)
	T.hen(b, Vector3(-0.98, 0, 0.82), 2.8, false, 504)
	T.sacks(b, Vector3(0.7, 0, -1.44) + Vector3(0.4, 0, 0), 2, 508)
	b.spot = Vector3(-0.32, 0, 0.18)


## Thatched, walls of matting, on legs that stand in the middle terrace; a ladder down to the dry.
static func _store(b: Models.Builder) -> void:
	E.stilts(b, 0.2, 1.3, -1.12, -0.28, 0.82, 80)
	var s := E.hut(b, 0.27, 1.23, -1.05, -0.36, 0.82, 1.38, 90, K.REED)
	P.door(b, s[0][0], 0.34, 0.28, 0.4, 100, K.WOOD, true, 0.84)
	E.thatch(b, 0.27, 1.23, -1.05, -0.36, 1.4, 0.62, 110)
	P.ladder(b, Vector3(0.36, 0, 0.32), Vector3(0.6, 0.84, -0.28), 130, 4)


## The treadle wheel: paddles in a trough, a rail to hold on to.
static func _wheel(b: Models.Builder) -> void:
	var at := Vector3(-1.0, 0.44, -0.3)
	for x: float in [-0.26, 0.26]:
		K.beam(b, at + Vector3(x, -0.6, 0), at + Vector3(x, 0.78, 0), 0.075, K.WOOD, 140)
	E.cane(b, at + Vector3(-0.4, 0.76, 0), at + Vector3(0.4, 0.76, 0), 0.045, E.DRY, 141, 2)
	K.beam(b, at + Vector3(-0.32, 0, 0), at + Vector3(0.32, 0, 0), 0.1, K.BARK, 142)
	for i in 8:
		var d := Basis(Vector3.RIGHT, i * TAU / 8.0 + 0.2) * Vector3(0, 0.38, 0)
		K.beam(b, at, at + d, 0.05, K.WOOD, 143 + i)
		K.block(b, Transform3D(Basis(Vector3.RIGHT, i * TAU / 8.0 + 0.2), at + d - Vector3(0, 0.02, 0)), Vector3(0.34, 0.05, 0.13), E.DRY, 152 + i)
	P.face(b, [Vector3(-1.4, 0.03, -0.55), Vector3(-0.6, 0.03, -0.55), Vector3(-0.56, 0.03, 0.14), Vector3(-1.44, 0.03, 0.14)], WATER, Vector3.UP, Surf.PLAIN)
	for e: Array in [[Vector3(-1.46, 0, -0.56), Vector3(-1.46, 0, 0.2)], [Vector3(-1.46, 0, 0.2), Vector3(-0.54, 0, 0.2)], [Vector3(-0.54, 0, 0.2), Vector3(-0.54, 0, -0.56)]]:
		K.beam(b, e[0] + Vector3(0, 0.05, 0), e[1] + Vector3(0, 0.05, 0), 0.11, K.BARK, 165)
