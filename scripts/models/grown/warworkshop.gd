extends RefCounted
## The war workshop, 3x2: machines stand all over it, each as far as it has got. A trebuchet towers in the middle, its long arm
## just being hoisted in; before it a finished crossbow cart. A green roof on tall posts bends round the back of them,
## under it the benches, wheels in a row and ropes.

const Machines := preload("res://scripts/grown_machines.gd")
const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Surf := PixelArt.Surf


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	# the roof, two wings at an angle
	for q: Array in [[Vector3(-1.34, 0, -0.78), 0.36, 0.86], [Vector3(1.4, 0, -0.98), -0.12, 0.82]]:
		P.turned(b, q[0], q[1], func() -> void:
			var w: float = q[2]
			for x: float in [-w + 0.12, w - 0.12]:
				for z: float in [-0.34, 0.34]:
					E.post(b, Vector3(x, 0, z), 1.06, 1, 0.1)
			E.roof(b, Vector3(0, 1.08, 0), Vector2(w, 0.56), Vector2(w - 0.36, 0.0), 0.5, 1.4, 0.14, 0.07, E.JADE, Surf.TILES, 4, 4, 2)
			K.beam(b, Vector3(-w + 0.32, 1.6, 0), Vector3(w - 0.32, 1.6, 0), 0.11, E.RIDGE, 40)
			T.table(b, w * 1.1, 0.34, 0.34, 44))
	P.turned(b, Vector3(0.1, 0, 0.0), 0.4, func() -> void:
		Machines.trebuchet(b, false)
		K.beam(b, Vector3(0.1, 0.72, 0.9), Vector3(-0.02, 1.62, -0.78), 0.1, E.DRY, 60)  # the arm on its way up
		P.rope(b, Vector3(-0.02, 1.6, -0.74), Vector3(0.0, 1.32, 0.0), 0.0, 62, 1))
	P.turned(b, Vector3(1.46, 0, 0.72), 0.5, func() -> void: Machines.crossbow(b))
	for i in 3:  # wheels against the left wing, one lying
		Machines.wheel(b, Vector3(-2.12 + i * 0.13, 0.24, 0.16 + i * 0.03), 0.24, 80 + i * 8)
	K.cyl(b, Vector3(-1.3, 0, 0.62), Vector3(-1.3, 0.09, 0.62), 0.27, 0.27, K.BARK, 110, null, 10, null, K.WOOD[3])
	K.cyl(b, Vector3(-1.3, 0.09, 0.62), Vector3(-1.3, 0.13, 0.62), 0.07, 0.07, E.GOLD, 111, null, 6, null, E.GOLD[3])
	T.logs(b, Vector3(-1.86, 0, 1.2), 4, 2, 114)
	P.coil(b, Vector3(-0.72, 0, 1.2), 0.2, 124)
	P.coil(b, Vector3(-0.28, 0, 1.34), 0.16, 128)
	for i in 4:
		K.rock(b, Vector3(0.36 + (i % 2) * 0.24, 0.14 * (i / 3), 1.28 + 0.12 * (i / 2)), Vector3(0.14, 0.15, 0.13), 132 + i)
	E.banner(b, Vector3(0.22, 0, -1.42), 1.9, E.SILK[3], 140)
	# (user, 2026-12-25: "what are some buildings still not updated? do them now")
	T.sacks(b, Vector3(-0.3, 0, -1.36), 2, 500)
	T.brazier(b, Vector3(-2.2, 0, 0.98), 0.48, 504)
	E.lantern(b, Vector3(-1.4, 0.98, -0.2), 514)
	E.lantern(b, Vector3(1.4, 0.98, -0.36), 518)
	E.banner(b, Vector3(2.0, 0, 0.0), 1.2, [E.JADE[1], E.JADE[2], E.JADE[3]], 522)
	b.spot = Vector3(-0.5, 0, 0.7)
