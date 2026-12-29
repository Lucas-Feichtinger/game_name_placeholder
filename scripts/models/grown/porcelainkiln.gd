extends RefCounted
## The porcelain kiln, 2x2: a dragon kiln climbs across the whole plot, from its fire at the front left to its chimney at the
## back right, five humps with glowing holes under a green roof that steps up with it. On one side of it white ware dries
## on boards, on the other the painters have their table and the great blue and white jars.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf

const BRICKS := [Color("6e4a3c"), Color("8c604a"), Color("a6785c"), Color("bb8f70"), Color("cda588")]
const WHITEWARE := [Color("a6acb0"), Color("c4c8c8"), Color("d8dad6"), Color("e2e3de"), Color("eaeae6")]
const COBALT := [Color("27406e"), Color("34548c"), Color("4468a4"), Color("5a80b8"), Color("7898c8")]


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	P.turned(b, Vector3(0.0, 0, 0.0), 0.0, func() -> void: _kiln(b))
	# the drying boards, back left
	for k in 2:
		var o := Vector3(-0.96 + k * 0.1, 0, -1.22 + k * 0.52)
		for x: float in [-0.44, 0.44]:
			K.block(b, Transform3D(Basis(), o + Vector3(x, 0, 0)), Vector3(0.08, 0.32 - k * 0.1, 0.24), K.WOOD, 200 + k)
		K.block(b, Transform3D(Basis(), o + Vector3(0, 0.32 - k * 0.1, 0)), Vector3(1.08, 0.05, 0.28), K.WOOD, 202 + k)
		for i in 4:
			var at := o + Vector3(-0.39 + i * 0.26, 0.37 - k * 0.1, 0)
			K.cyl(b, at, at + Vector3(0, 0.13, 0), 0.05, 0.115, WHITEWARE, 204 + k * 5 + i, null, 7, null, WHITEWARE[2])
	E.tree(b, Vector3(-1.36, 0, 0.06), 0.9, "pine")
	# the painters, front right: a low table, finished jars, the tallest as high as a man
	P.turned(b, Vector3(0.62, 0, 1.18), -0.2, func() -> void: T.table(b, 0.8, 0.36, 0.28, 220))
	E.jar(b, Vector3(0.42, 0.28, 1.2), 0.6, WHITEWARE, COBALT, 224)
	E.jar(b, Vector3(0.78, 0.28, 1.12), 0.5, COBALT, WHITEWARE, 230)
	E.jar(b, Vector3(1.28, 0, 0.62), 1.5, WHITEWARE, COBALT, 236)
	E.jar(b, Vector3(1.36, 0, 1.24), 1.05, WHITEWARE, COBALT, 242)
	E.jar(b, Vector3(0.92, 0, 0.42), 0.85, COBALT, WHITEWARE, 248)
	T.logs(b, Vector3(-1.26, 0, 1.3), 3, 2, 254)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	for i in 4:  # blue and white, set out to be admired
		E.jar(b, Vector3(-0.72 + i * 0.26, 0, 1.44), 0.38 + 0.08 * (i % 2), [P.WHITE[2], P.WHITE[3], P.WHITE[4], P.WHITE[4], P.WHITE[4]], [P.BLUE, E.LACQUER, P.BLUE, E.JADE][i], 500 + i * 6)
	E.banner(b, Vector3(-1.42, 0, -0.2), 1.2, [P.BLUE[1], P.BLUE[2], P.BLUE[3]], 528)
	b.spot = Vector3(0.26, 0, 0.84)


static func _kiln(b: Models.Builder) -> void:
	var from := Vector3(-0.86, 0, 0.92)
	var to := Vector3(0.96, 0, -0.98)
	var d := (to - from).normalized()
	var yaw := atan2(d.x, d.z)
	var side := Vector3(d.z, 0, -d.x)  # to the front right
	if side.z < 0.0:
		side = -side
	for i in 5:
		var c := from.lerp(to, (i + 0.4) / 5.0)
		var y := 0.02 + i * 0.13
		K.block(b, Transform3D(Basis(Vector3.UP, yaw), c - Vector3(0, 0.3, 0)), Vector3(0.92, y + 0.4, 0.56), P.FIELD, 10 + i, K.mass(-0.3, 0.9))
		K.lump(b, c + Vector3(0, y + 0.08, 0), Vector3(0.42, 0.44, 0.4), BRICKS, 20 + i, K.mass(y - 0.2, y + 0.6), 9, 3)
		var hole := c + side * 0.43 + Vector3(0, y + 0.16, 0)
		K.face_round(b, hole + side * 0.02, side, 0.12, K.GLOW[1], 30 + i, 6)
		K.face_round(b, hole + side * 0.035, side, 0.07, K.GLOW[4], 40 + i, 6)
	# the mouth, a fire in it
	var mouth := from - d * 0.3
	K.lump(b, mouth + Vector3(0, 0, 0.0), Vector3(0.3, 0.34, 0.28), BRICKS, 50, null, 8, 2)
	K.face_round(b, mouth - d * 0.27 + Vector3(0, 0.15, 0), -d, 0.15, K.GLOW[3], 52, 7)
	K.lump(b, mouth - d * 0.36, Vector3(0.12, 0.07, 0.1), K.GLOW, 53, null, 6, 1)
	# three roofs on posts, each a step higher
	for i in 3:
		var c := from.lerp(to, [0.2, 0.5, 0.8][i])
		var y: float = [1.0, 1.24, 1.48][i]
		P.turned(b, c, yaw + PI / 2.0, func() -> void:
			for x: float in [-0.3, 0.3]:
				for z: float in [-0.56, 0.56]:
					E.post(b, Vector3(x, -0.1, z), y + 0.08, 60 + i, 0.08)
			E.roof(b, Vector3(0, y, 0), Vector2(0.5, 0.72), Vector2(0.5, 0.0), 0.32, 1.3, 0.05, 0.07, E.JADE, Surf.TILES, 70 + i * 10, 2, 2)
			K.beam(b, Vector3(-0.5, y + 0.34, 0), Vector3(0.5, y + 0.34, 0), 0.1, E.RIDGE, 80 + i))
	var top := to + d * 0.3
	K.block(b, Transform3D(Basis(Vector3.UP, yaw), top - Vector3(0, 0.2, 0)), Vector3(0.42, 2.26, 0.36), BRICKS, 100, K.mass(-0.2, 2.2))
	K.block(b, Transform3D(Basis(Vector3.UP, yaw), top + Vector3(0, 2.04, 0)), Vector3(0.5, 0.1, 0.44), P.FIELD, 105, K.mass(1.5, 2.2))
	b.vent(top + Vector3(0, 2.14, 0), "coal")
