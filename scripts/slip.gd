extends RefCounted
## The ship on a shipwright's slip, as far as it has been built: the keel with stem and stern, the ribs, the planks from
## the keel up, and last the deck, the mast and the paint of its kind. Every rib and plank is a piece of its own.
## Use it with `const Slip := preload("res://scripts/slip.gd")`.

const STAGES := 12
const AT := Vector3(0.9, 0.12, 0.3)  # where the slip lies in the shipwright's model
const PARTS := 14                    # along the hull
const STRAKES := 6                   # planks from the keel to the rail
const WOOD: Array[Color] = [Color("6f4a2e"), Color("7e5636"), Color("8c623f"), Color("996d47"), Color("a6794f"), Color("b38658")]
const RIB := Color("a87c50")
const PAINT := {"trade": Color("b4593b"), "warship": Color("b8432e"), "gaulos": Color("e9d9b0"), "junk": Color("983630")}

static var _made := {}


## `share` of it is done, 0 to 1. The mesh changes STAGES times on the way.
static func stage(share: float) -> int:
	return clampi(int(share * STAGES), 0, STAGES - 1)


static func hull(kind: String, step: int) -> ArrayMesh:
	var key := "%s%d" % [kind, step]
	if not _made.has(key):
		_made[key] = _build(kind, step)
	return _made[key]


## A point of the hull's skin: u along it (-1 stern, 1 bow), v from the keel (0) to the rail (1), on side -1 or 1.
static func _skin(kind: String, u: float, v: float, side: float, out := 0.0) -> Vector3:
	var fat := kind in ["gaulos", "junk"]
	var half := (0.4 if fat else 0.29) * pow(maxf(0.0, 1.0 - pow(absf(u), 2.4 if fat else 3.0)), 0.6)
	var keel := 0.1 + 0.2 * pow(absf(u), 5.0)
	var rail := (0.62 if fat else 0.5) + 0.2 * u * u + (0.12 * u * u if u < 0.0 else 0.0)
	var a := v * PI * 0.5
	return Vector3(u * (1.2 if fat else 1.3), keel + (rail - keel) * (1.0 - cos(a)), side * (half * sin(a) + 0.015 + out))


static func _beam(b: Models.Builder, p: Vector3, q: Vector3, thick: float, c: Color) -> void:
	var d := q - p
	if d.length() < 0.005:
		return
	var x := d.normalized()
	var z := x.cross(Vector3.UP if absf(x.y) < 0.9 else Vector3.RIGHT).normalized()
	b.slab(Vector3(d.length() + thick * 0.4, thick, thick), Transform3D(Basis(x, z.cross(x), z), (p + q) * 0.5), c, Models.S.PLAIN)


static func _build(kind: String, step: int) -> ArrayMesh:
	var b := Models.Builder.new()
	var u := func(k: int) -> float: return -1.0 + 2.0 * k / PARTS
	# the keel, laid from the stern on; then stem and stern
	for k in PARTS if step else PARTS / 2:
		_beam(b, _skin(kind, u.call(k), 0.0, 0.0), _skin(kind, u.call(k + 1), 0.0, 0.0), 0.07, WOOD[0 if k % 2 else 1])
	if step >= 1:
		for e: float in [-1.0, 1.0]:
			_beam(b, _skin(kind, e, 0.0, 0.0), _skin(kind, e, 1.0, 0.0) + Vector3(e * 0.08, 0.1, 0), 0.07, WOOD[2])
	# ribs, from the middle outwards
	var ribs := clampi((step - 1) * 3, 0, PARTS)
	var order := range(1, PARTS)
	order.sort_custom(func(m: int, n: int) -> bool: return absi(m - PARTS / 2) < absi(n - PARTS / 2) or (absi(m - PARTS / 2) == absi(n - PARTS / 2) and m < n))
	for k: int in order.slice(0, ribs):
		for side: float in [-1.0, 1.0]:
			for j in 5:
				_beam(b, _skin(kind, u.call(k), j / 5.0, side, -0.02), _skin(kind, u.call(k), (j + 1) / 5.0, side, -0.02), 0.035, RIB.lightened(0.05 * (k % 2)))
	# planks, a strake at a time from the keel up; each is a shade of its own, lighter the higher it lies
	var planks := clampi(step - 4, 0, STRAKES)
	for s in planks:
		for k in PARTS:
			for side: float in [-1.0, 1.0]:
				var c: Color = WOOD[mini(s, WOOD.size() - 1)].lightened(((k * 7 + s * 5) % 4) * 0.025)
				if s == STRAKES - 1 and step >= STAGES - 1:
					c = PAINT[kind]
				var p := [_skin(kind, u.call(k), s / float(STRAKES), side), _skin(kind, u.call(k + 1), s / float(STRAKES), side),
					_skin(kind, u.call(k + 1), (s + 0.94) / STRAKES, side), _skin(kind, u.call(k), (s + 0.94) / STRAKES, side)]
				for t: Array in [[0, 1, 2], [0, 2, 3]]:
					var a: Vector3 = p[t[0]]
					var m: Vector3 = p[t[1]]
					var n: Vector3 = p[t[2]]
					if (m - a).cross(n - a).length() < 0.00001:
						continue
					b.tri(a, m, n, c, Models.S.PLAIN)
					b.tri(a, n, m, c.darkened(0.3), Models.S.PLAIN)  # the inside
	if step >= STAGES - 2:  # the deck, board by board, and the mast
		for k in range(2, PARTS - 1):
			var mid: float = u.call(k)
			var w := absf(_skin(kind, mid, 0.8, 1.0).z) * 2.0 - 0.04
			b.box(Vector3(2.4 / PARTS - 0.012, 0.03, w), _skin(kind, mid, 0.78, 0.0) * Vector3(1, 1, 0), Color("b98f60").darkened(0.05 * (k % 3)), 0.0, Models.S.PLAIN)
		if step == STAGES - 1:
			b.box(Vector3(0.06, 1.15, 0.06), Vector3(0.05, 0.4, 0), WOOD[1], 0.0, Models.S.PLAIN)
			for e: float in [-1.0, 1.0]:  # the eyes on the bow
				b.ball(0.05, _skin(kind, 0.8, 0.8, e, 0.005), Color("f2eee6"), 1.0, 6, Models.S.PLAIN)
				b.ball(0.025, _skin(kind, 0.81, 0.8, e, 0.045), Color("1e1a18"), 1.0, 5, Models.S.PLAIN)
	# struts that keep it upright
	if step >= 5:  # once the ribs they lean on are there
		for x: float in [-0.55, 0.0, 0.55]:
			for side: float in [-1.0, 1.0]:
				_beam(b, _skin(kind, x, 0.72, side, 0.01), Vector3(x * 1.25, 0.0, side * 0.56), 0.035, WOOD[0])
	return b.commit()
