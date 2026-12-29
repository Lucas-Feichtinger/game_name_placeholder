extends RefCounted
## The lair of the Telchines on a rock of its own (plans/neutral-places.md): sea demons of the Greek islands with dogs' heads
## and flippers, smiths and sorcerers, who forged Poseidon's trident. Six-sided pillars of black wet stone, as cooled lava
## makes them, stand in a half ring; under them the sea cave. In its mouth on the right the forge: a hearth before a great
## upright scallop shell. On the left a pool and the slip with one of their dark boats. Before the forge the anvil on the
## stump of a pillar, and, hung on chains between two whale ribs, a trident with its third prong still missing.
## Toward the beach what they took from ships keeps strangers out: half a hull with its ribs, a prow, oars, rams, anchors.
##
## Front to the south (+z), the origin in the middle of the rock at the height of the ground. The forge is cold here: its
## green fire is the game's, so the model does for the deserted lair as well; so are gate() and breach().

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const S := PixelArt.Surf

const BLACK := [Color("1f222c"), Color("2b303c"), Color("3a414d"), Color("4c5561"), Color("616c77")]   # the rock
const NIGHT := [Color("14161e"), Color("1a1e28")]
const WET := [Color("2f3d45"), Color("41545b"), Color("567077"), Color("70929a"), Color("93b3b5")]     # ... where water stands on it
const KELP := [Color("2c3a24"), Color("3d5230"), Color("536a38"), Color("6d8242"), Color("8c9a50")]
const SHELL := [Color("8f7078"), Color("b8939a"), Color("d3b2b0"), Color("e2cac0"), Color("ead9cb")]
const BONE := [Color("7d766c"), Color("9d9585"), Color("bab19d"), Color("cec6b0"), Color("dcd5c0")]
const HULL := [Color("221f25"), Color("302b31"), Color("413a3e"), Color("564c4c"), Color("6f625d")]     # tarred planks
const GREY := [Color("4a4344"), Color("665c58"), Color("83776d"), Color("a09383"), Color("bbae9b")]     # ... and those the sun has bleached
const HIDE := [Color("37322f"), Color("4c4540"), Color("665c52"), Color("827566"), Color("9c8e7b")]
const BRONZE := [Color("6b4520"), Color("93652a"), Color("bd8a38"), Color("d8aa50"), Color("e8c672")]
const PATINA := [Color("28504c"), Color("36695f"), Color("488576"), Color("629f8c"), Color("86bba5")]
const IRON := [Color("454a57"), Color("5d6470"), Color("78808a"), Color("949ca3"), Color("b0b6b8")]

const R := 0.45            # a pillar, from its middle to a corner
const COLS := 19
const ROWS := 9
const GROUND := -0.12      # the land lies a little lower than y 0, sinking toward the beach
const FORGE := Vector3(0.55, 0, -2.35)
const ANVIL := Vector3(2.45, 0, -1.35)
const RIBS := Vector3(4.75, 0, -1.75)
const SLIP := Vector3(-3.15, 0, -1.35)

## Ground nobody can walk on, in units from the middle: x, z, width, depth.
const BUILT: Array[Rect2] = [Rect2(-7, -6, 14, 3.0), Rect2(-7, -3, 2.5, 2.2), Rect2(5.4, -3, 1.6, 1.2),  # the rock
	Rect2(-4.1, -3, 1.8, 3.3), Rect2(-1.9, -3, 3.3, 1.2), Rect2(1.6, -1.8, 1.7, 0.9), Rect2(3.2, -2.4, 3.1, 1.2),  # boat, forge, anvil, trident
	Rect2(-6.8, 0.5, 7.0, 1.0), Rect2(3.0, 0.3, 4.0, 1.2), Rect2(6.1, -0.6, 0.9, 0.9)]  # the wreck and the rampart
## Where the forge burns, and where the goods lie: an open place at the gap toward the beach.
const FIRE := Vector3(FORGE.x, 0.78, FORGE.z + 0.12)
const LOOT := Vector3(1.55, 0, 0.9)


static func build(b: Models.Builder, _tier: int, _variant: int, _far: int) -> void:
	_ground(b)
	_pillars(b)
	_cave(b)
	_forge(b)
	_anvil(b)
	_trident(b)
	_slip(b)
	_wreck(b)
	_rampart(b)
	_stores(b)
	_growth(b)
	b.spot = Vector3(1.3, 0, -1.2)


static func at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## How high the land lies here.
static func land(z: float) -> float:
	return GROUND + 0.02 - 0.06 * clampf((z + 2.0) / 3.0, 0.0, 1.2)


# --- the rock ----------------------------------------------------------------------------

## Where pillar (i, k) stands; k counts from the back.
static func _place(i: int, k: int) -> Vector2:
	return Vector2(-6.3 + (i + (0.5 if k % 2 else 0.0)) * R * sqrt(3.0), -5.37 + k * R * 1.5)


## How high it is there, 0 where none stands: a peak at the back left, a hump over the cave, a horn on the right, and an arm
## to the front on either side.
static func _high(i: int, k: int) -> float:
	var p := _place(i, k)
	if p.x > 6.4 or k < 0 or i < 0 or k >= ROWS or i >= COLS:
		return 0.0
	var h := 0.0
	for q: Array in [[-4.75, -4.55, 7.6, 1.9], [-3.5, -4.9, 5.0, 2.7], [-1.0, -4.0, 4.3, 4.3], [0.9, -5.0, 3.9, 3.2], [3.95, -4.95, 6.2, 1.7], [4.9, -4.8, 3.6, 2.6], [-5.9, -2.6, 3.0, 2.0], [-6.2, -1.2, 1.5, 1.5], [6.1, -3.2, 1.8, 1.7]]:
		h = maxf(h, q[2] * (1.0 - pow(p.distance_to(Vector2(q[0], q[1])) / q[3], 1.7)))
	var chance := K.rnd(i * 31 + k, 5)
	if p.distance_to(Vector2(2.75, -3.55)) < 0.62:  # a shelf beside the cave, where the idol stands
		return 1.75 + 0.1 * chance
	if absf(p.x - FORGE.x) < 1.15 and p.y > -3.0:  # room over the forge
		return 0.0
	h *= 0.82 + 0.26 * K.rnd((i + k / 2) / 2 * 31 + k / 2, 6) + 0.14 * chance  # two or three together, as they break
	if k == 0:  # the back is broken away unevenly
		h *= [0.0, 0.35, 0.8, 1.0, 0.55, 0.2, 0.9][int(K.rnd(i / 2, 9) * 6.99)]
	elif k == 1 and K.rnd(i / 2, 9) < 0.15:
		h *= 0.5
	if absf(p.x + 1.05) < 3.1 and p.y < -3.2 and k > 0:  # no hole in the roof of the cave, nor in its back
		h = maxf(h, _arch(p.x) + 0.6 + 0.3 * chance)
	if k == ROWS - 1 or h < 0.42 or (_in_cave(p) and h < _arch(p.x) + 0.5):
		return 0.0
	return h


static func _in_cave(p: Vector2) -> bool:
	return absf(p.x + 1.05) < 3.1 and p.y > -4.4


## The underside of the rock over the cave.
static func _arch(x: float) -> float:
	return 0.35 + 2.45 * pow(maxf(0.0, 1.0 - pow(absf(x + 1.05) / 3.15, 2.6)), 0.45)


static func _pillars(b: Models.Builder) -> void:
	var m := K.mass(-1.2, 5.6)
	for k in ROWS:
		for i in COLS:
			var top := _high(i, k)
			if top <= 0.0:
				continue
			var p := _place(i, k)
			var foot := _arch(p.x) + 0.25 * (K.rnd(i + k * 40, 7) - 0.5) if _in_cave(p) else -0.4
			var c := Vector3(p.x, 0, p.y)
			var id := i * 53 + k * 7
			var tilt := Vector3((K.rnd(id, 2) - 0.5) * 0.16, 0, (K.rnd(id, 3) - 0.5) * 0.16)  # the head is cut off aslant
			var ring := []
			for s in 6:
				var a := TAU * s / 6.0 + PI / 6.0  # s: the corner between side s and side s + 1, right first, then to the back
				ring.append(Vector3(cos(a), 0, -sin(a)) * R)
			var head := ring.map(func(v: Vector3) -> Vector3: return _lean(c + v * 1.01 + Vector3(0, top + v.dot(tilt), 0)))
			for s in 6:
				var near := _beside(i, k, s)
				var there := _high(near.x, near.y)
				var bare := foot
				if there > 0.0:
					var q := _place(near.x, near.y)
					bare = maxf(foot, there - 0.12) if not _in_cave(q) or _in_cave(p) else foot
				var v0: Vector3 = ring[(s + 5) % 6]
				var v1: Vector3 = ring[s]
				var out := (v0 + v1).normalized()
				if bare > top - 0.02:
					continue
				var parts := maxi(1, roundi((top - bare) / 1.05))
				for e in parts:
					var y0 := lerpf(bare, top, float(e) / parts)
					var y1 := lerpf(bare, top, float(e + 1) / parts)
					var bulge := 1.0 + 0.04 * K.rnd(id + e, 11)
					var q := [_lean(c + v0 * bulge + Vector3(0, y0, 0)), _lean(c + v1 * bulge + Vector3(0, y0, 0)), _lean(c + v1 * bulge + Vector3(0, y1, 0)), _lean(c + v0 * bulge + Vector3(0, y1, 0))]
					if e == parts - 1:
						q[2] = head[s]
						q[3] = head[(s + 5) % 6]
					var col := K.shade(BLACK, m, (y0 + y1) * 0.5, 0.1, id + s * 3 + e, 0.42)
					if absf(p.x + 1.05) < 3.0 and p.y < -4.4 and y0 < _arch(p.x):  # the back of the cave
						col = NIGHT[id % 2]
					P.face(b, q, col, out, S.ROCK)
					if e == parts - 1 and top - bare > 0.4:  # the wet edge catches the light
						var drop := Vector3(0, 0.055, 0)
						var o := out * 0.012
						P.face(b, [q[3] + o, q[2] + o, q[2] + o - drop, q[3] + o - drop], WET[2 + id % 2], out)
			var lid := K.shade(BLACK, m, top, 1.0, id, 0.3)
			var chance := K.rnd(id, 13)
			var mid := _lean(c + Vector3(0, top, 0))
			for s in 6:
				P.face(b, [mid, head[s], head[(s + 1) % 6]], KELP[id % 2] if chance < 0.1 else lid, Vector3.UP + tilt, S.ROCK if chance >= 0.1 else S.DIRT)
				if chance > 0.7:  # a puddle in the hollow head
					P.face(b, [mid + Vector3(0, 0.012, 0), mid.lerp(head[s], 0.68) + Vector3(0, 0.012, 0), mid.lerp(head[(s + 1) % 6], 0.68) + Vector3(0, 0.012, 0)], WET[3 if chance > 0.88 else 2], Vector3.UP)


## The pillars fan out a little toward their heads.
static func _lean(p: Vector3) -> Vector3:
	return p + Vector3((p.x + 0.6) * 0.015, 0, -0.035) * maxf(p.y, 0.0)


## The pillar on side s of another: 0 right, 1 back right, 2 back left, 3 left, 4 front left, 5 front right.
static func _beside(i: int, k: int, s: int) -> Vector2i:
	var o := k % 2
	return [Vector2i(i + 1, k), Vector2i(i + o, k - 1), Vector2i(i + o - 1, k - 1), Vector2i(i - 1, k), Vector2i(i + o - 1, k + 1), Vector2i(i + o, k + 1)][s]


## The land round the work places, black shingle and trodden sand.
static func _ground(b: Models.Builder) -> void:
	for q: Array in [[-3.2, -1.2, 3.7, 1.7, "4b4a4e"], [2.0, -1.5, 3.4, 1.55, "4f4c4d"], [5.0, -0.9, 1.9, 1.3, "4b4a4e"], [1.35, 0.45, 1.9, 0.95, "6b6258"]]:
		T.patch(b, Vector3(q[0], -0.09 + (0.014 if q[4] != "4b4a4e" else 0.0) + (0.014 if q[2] < 2.0 else 0.0), q[1]), q[2], q[3], Color(q[4]), S.DIRT, int(q[2] * 9))


## Inside: the dark floor, a black pool on the left with a green gleam, stumps of pillars, chains from the roof.
static func _cave(b: Models.Builder) -> void:
	P.face(b, [Vector3(-4.3, 0.0, -5.2), Vector3(1.9, 0.0, -5.2), Vector3(1.9, 0.0, -3.1), Vector3(-4.3, 0.0, -2.9)], NIGHT[1], Vector3.UP, S.ROCK)
	for q: Array in [[0.0, 1.55, 1.25, "173039"], [0.012, 1.25, 0.95, "1f4a50"], [0.024, 0.6, 0.35, "2f6f6b"]]:
		var c := Vector3(-2.75, 0.03 + q[0], -3.35)
		for i in 12:
			var a0 := TAU * i / 12.0
			var a1 := TAU * (i + 1) / 12.0
			var r0 := 0.88 + 0.2 * K.rnd(i, 21)
			var r1 := 0.88 + 0.2 * K.rnd((i + 1) % 12, 21)
			P.face(b, [c, c + Vector3(cos(a0) * q[1] * r0, 0, sin(a0) * q[2] * r0), c + Vector3(cos(a1) * q[1] * r1, 0, sin(a1) * q[2] * r1)], Color(q[3]), Vector3.UP)
	for i in 9:  # stones round the pool
		var a := -0.5 + i * 0.52
		var c := Vector3(-2.75 - cos(a) * 1.6, -0.08, -3.35 + sin(a) * 1.25)
		if absf(c.x - SLIP.x) < 0.75 and c.z > -3.0:
			continue
		K.rock(b, c, Vector3(0.26, 0.2 + 0.12 * K.rnd(i, 3), 0.22), 30 + i, BLACK if i % 3 else WET)
	for q: Array in [[-0.95, -3.3, 0.5], [-0.7, -4.1, 0.9], [2.0, -2.75, 0.62], [-4.35, -2.35, 0.55], [-4.75, -1.75, 0.36], [1.95, -2.35, 0.34]]:
		pillar(b, Vector3(q[0], -0.2, q[1]), 0.36, q[2] + 0.2, 60 + int(q[0] * 9))
	chain(b, Vector3(-1.35, 2.5, -2.75), Vector3(-1.35, 1.25, -2.7), 0.0, 70)
	K.cyl(b, Vector3(-1.35, 0.98, -2.7), Vector3(-1.35, 1.22, -2.7), 0.12, 0.26, PATINA, 75, null, 9, null, K.HOLE)  # a cauldron on it


## A single stump, wet on top.
static func pillar(b: Models.Builder, p: Vector3, r: float, h: float, salt: int) -> void:
	K.cyl(b, p, p + Vector3(0, h, 0), r, r * 0.95, BLACK, salt, K.mass(p.y - 0.3, p.y + maxf(h * 1.5, 1.0)), 6, null, BLACK[3], 0.4)
	K.face_round(b, p + Vector3(0, h + 0.012, 0), Vector3.UP, r * 0.6, WET[2], salt, 6)


## Links of iron from one point to another, every second one turned, hanging through by `sag`.
static func chain(b: Models.Builder, from: Vector3, to: Vector3, sag: float, salt: int, thick := 0.085, ramp := IRON) -> void:
	var n := maxi(2, roundi(from.distance_to(to) / 0.17))
	var last := from
	for i in n:
		var t := float(i + 1) / n
		var p := from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var d := (p - last).normalized()
		var side := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized()
		if i % 2:
			side = d.cross(side)
		var mid := (last + p) * 0.5
		var l := last.distance_to(p) * 0.62
		K.block(b, Transform3D(Basis(side, d, side.cross(d)), mid - d * l), Vector3(thick * 1.7 if i % 2 == 0 else thick * 0.8, l * 2.0, thick * 0.8 if i % 2 == 0 else thick * 1.7), ramp, salt + i, K.mass(minf(from.y, to.y) - sag - 0.6, maxf(from.y, to.y) + 0.3), 0.5)
		last = p


# --- the smithy --------------------------------------------------------------------------

## The hearth of black blocks, cold coals with a crust of verdigris, behind it the shell that keeps the wind off.
static func _forge(b: Models.Builder) -> void:
	P.turned(b, FORGE, 0.0, func() -> void:
		var m := K.mass(-0.5, 0.95)
		for q: Array in [[-0.62, 0.05, 0.42, 0.56, 1.05], [0.62, 0.0, 0.4, 0.5, 1.1], [0.0, -0.42, 0.9, 0.6, 0.36], [0.0, 0.46, 0.86, 0.4, 0.26], [-0.22, 0.02, 0.44, 0.42, 0.7], [0.22, 0.02, 0.44, 0.42, 0.7]]:
			K.block(b, at(Vector3(q[0], -0.15, q[1]), 0.05 * (q[0] - q[1])), Vector3(q[2], q[3] + 0.15, q[4]), BLACK, 100 + int(q[0] * 9 + q[1] * 5), m, 0.4)
		K.lump(b, Vector3(0, 0.38, 0.02), Vector3(0.46, 0.22, 0.38), [Color("23262c"), Color("30353a"), Color("40484a"), Color("5a6663"), Color("76877f")], 110, null, 9, 2)
		for i in 7:
			var a := i * 2.4
			K.rock(b, Vector3(cos(a) * 0.3, 0.47 + 0.05 * (i % 2), 0.05 + sin(a) * 0.24), Vector3(0.11, 0.1, 0.1), 112 + i, PATINA if i % 3 == 0 else BLACK)
		scallop(b, Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.42, -0.42)), 1.35, 120))
	P.turned(b, FORGE + Vector3(-1.45, 0, 0.25), 0.25, func() -> void:  # bellows of hide with a rib for a lever
		_bellows(b, 140))


## Two boards with hide in folds between them, blowing to +x into the hearth.
static func _bellows(b: Models.Builder, salt: int) -> void:
	for x: float in [-0.35, 0.25]:
		pillar(b, Vector3(x, -0.25, 0), 0.17, 0.5, salt + int(x * 9))
	var m := K.mass(0.0, 0.95)
	var parts := [[-0.62, 0.34], [-0.5, 0.42], [-0.38, 0.31], [-0.24, 0.38], [-0.1, 0.26], [0.06, 0.31], [0.2, 0.18], [0.42, 0.1]]
	for i in parts.size() - 1:  # the folds open light and close dark
		K.cyl(b, Vector3(parts[i][0], 0.52, 0), Vector3(parts[i + 1][0], 0.52, 0), parts[i][1], parts[i + 1][1], HIDE.slice(2) if i % 2 == 0 else HIDE.slice(0, 3), salt + 2 + i, m, 9, null, null, 0.05)
	K.cyl(b, Vector3(-0.7, 0.52, 0), Vector3(-0.6, 0.52, 0), 0.4, 0.4, GREY, salt + 11, m, 9, GREY[3], GREY[3])
	K.cyl(b, Vector3(0.4, 0.48, 0), Vector3(0.92, 0.42, 0), 0.09, 0.06, PATINA, salt + 12, m, 7)
	K.beam(b, Vector3(-0.74, 0.3, 0), Vector3(-0.86, 1.3, 0.06), 0.09, BONE, salt + 13, m)


## The shell of a scallop standing on its hinge, `s` high: ribs that fan out, light and dark in turn, bands across.
static func scallop(b: Models.Builder, f: Transform3D, s: float, salt: int, ramp := SHELL) -> void:
	var n := 11
	var bands := [0.12, 0.5, 0.8, 1.0]
	var spot := func(i: float, t: float) -> Vector3:
		var a := lerpf(-1.18, 1.18, i / n)
		var edge := 1.0 + (0.05 if int(roundf(i)) % 2 else -0.02) * (1.0 if t > 0.9 else 0.0)
		var bowl := 0.2 * sin(t * PI * 0.62) * cos(a * 0.8)  # hollow toward the front
		return f * (Vector3(sin(a) * 0.92, cos(a) * 0.5 + 0.5 * cos(a * 0.55), 0) * t * s * edge + Vector3(0, 0, -bowl * s + (0.035 if int(roundf(i)) % 2 else 0.0) * s))
	for i in n:
		for k in 3:
			var q := [spot.call(float(i), bands[k]), spot.call(float(i + 1), bands[k]), spot.call(float(i + 1), bands[k + 1]), spot.call(float(i), bands[k + 1])]
			var tone := clampi(1 + k + (1 if i % 2 else 0), 0, 4)
			var col: Color = ramp[tone]
			if k == 0:
				col = col.lerp(PATINA[1], 0.55)  # stained by what burns before it
			P.face(b, q, col, f.basis.z + Vector3(0, 0.2, 0), S.PLASTER)
			P.face(b, q.map(func(p: Vector3) -> Vector3: return p - f.basis.z * 0.05), ramp[maxi(0, tone - 2)], -f.basis.z, S.PLASTER)
	for e in [-1.0, 1.0]:  # the two ears at the hinge
		P.face(b, [f * (Vector3(0, 0.0, 0.02) * s), f * (Vector3(e * 0.34, 0.02, 0.02) * s), f * (Vector3(e * 0.26, 0.2, 0.0) * s), f * (Vector3(0, 0.16, 0.0) * s)], ramp[2], f.basis.z, S.PLASTER)


## The great anvil, as long as a man is tall twice over, on the stump of a pillar; its hammer leans on it.
static func _anvil(b: Models.Builder) -> void:
	pillar(b, ANVIL - Vector3(0, 0.25, 0), 0.52, 0.6, 150)
	P.turned(b, ANVIL + Vector3(0, 0.34, 0), 0.12, func() -> void:
		var m := K.mass(-0.35, 0.62)
		K.block(b, at(Vector3.ZERO), Vector3(0.72, 0.13, 0.46), IRON, 155, m)
		K.block(b, at(Vector3(0, 0.12, 0)), Vector3(0.42, 0.17, 0.3), IRON, 156, m)
		K.block(b, at(Vector3(0.1, 0.28, 0)), Vector3(0.95, 0.24, 0.44), IRON, 157, m, 0.1)
		K.cyl(b, Vector3(-0.36, 0.42, 0), Vector3(-0.92, 0.47, 0), 0.15, 0.03, IRON, 158, m, 7)
		P.face(b, [Vector3(-0.36, 0.524, -0.2), Vector3(0.56, 0.524, -0.2), Vector3(0.56, 0.524, 0.2), Vector3(-0.36, 0.524, 0.2)], IRON[4], Vector3.UP)
		# on it the prong that is still to be joined on
		K.beam(b, Vector3(-0.2, 0.57, 0.02), Vector3(0.5, 0.57, -0.04), 0.09, BRONZE, 160, K.mass(0.1, 0.65))
		K.cyl(b, Vector3(0.44, 0.57, -0.04), Vector3(0.8, 0.57, -0.07), 0.13, 0.015, BRONZE, 161, K.mass(0.1, 0.7), 4))
	K.beam(b, ANVIL + Vector3(0.95, 0.0, 0.5), ANVIL + Vector3(0.52, 0.86, 0.28), 0.085, BONE, 165)
	K.block(b, Transform3D(Basis(Vector3.UP, 0.4), ANVIL + Vector3(0.97, -0.12, 0.52)), Vector3(0.44, 0.27, 0.27), IRON, 166, null, 0.3)


## Two whale ribs lean together; from them the trident hangs on chains over the pit it is cooled in. Two prongs are done.
static func _trident(b: Models.Builder) -> void:
	for e in [-1.0, 1.0]:
		curve(b, [RIBS + Vector3(e * 1.3, -0.2, -0.05), RIBS + Vector3(e * 1.52, 0.9, -0.05), RIBS + Vector3(e * 1.3, 1.95, 0.0), RIBS + Vector3(e * 0.72, 2.75, 0.02), RIBS + Vector3(-e * 0.22, 3.12, 0.05 * e)], 0.19, 0.09, BONE, 180 + int(e))
	K.cyl(b, RIBS + Vector3(-0.17, 3.0, 0.02), RIBS + Vector3(0.17, 3.0, 0.02), 0.14, 0.14, P.ROPE, 185, null, 8, P.ROPE[2], P.ROPE[2])
	K.cyl(b, RIBS + Vector3(0, -0.2, 0.05), RIBS + Vector3(0, 0.24, 0.05), 0.56, 0.54, BLACK, 186, null, 10, null, BLACK[3], 0.4)
	K.face_round(b, RIBS + Vector3(0, 0.255, 0.05), Vector3.UP, 0.42, Color("1f4a50"), 187, 10)
	K.face_round(b, RIBS + Vector3(-0.08, 0.265, 0.12), Vector3.UP, 0.18, Color("3a7f78"), 188, 7)
	P.turned(b, RIBS + Vector3(0, 0, 0.06), 0.1, func() -> void:
		var m := K.mass(-0.2, 2.6)
		K.cyl(b, Vector3(0.02, 0.2, 0), Vector3(0, 1.38, 0), 0.075, 0.075, IRON, 190, m, 7)  # the shaft is still raw
		K.cyl(b, Vector3(0, 1.26, 0), Vector3(0, 1.5, 0), 0.13, 0.13, BRONZE, 191, K.mass(0.6, 1.7), 8, BRONZE[1], BRONZE[4])
		K.beam(b, Vector3(-0.5, 1.5, 0), Vector3(0.5, 1.5, 0), 0.15, BRONZE, 192, K.mass(0.8, 1.7))
		for q: Array in [[0.0, 2.5, true], [-0.5, 2.28, true], [0.5, 1.72, false]]:
			var top: float = q[1]
			K.beam(b, Vector3(q[0], 1.48, 0), Vector3(q[0], top - 0.3 if q[2] else top, 0), 0.13, BRONZE if q[2] else IRON, 193, K.mass(0.9, 2.5))
			if q[2]:
				for s in [1.0, -1.0]:  # the barbed head
					P.face(b, [Vector3(q[0], top, 0), Vector3(q[0] - 0.2, top - 0.44, 0), Vector3(q[0], top - 0.32, 0.06 * s), Vector3(q[0], top - 0.32, 0.06 * s)], BRONZE[4 if s > 0 else 1], Vector3(-0.2, 0, s))
					P.face(b, [Vector3(q[0], top, 0), Vector3(q[0] + 0.2, top - 0.44, 0), Vector3(q[0], top - 0.32, 0.06 * s), Vector3(q[0], top - 0.32, 0.06 * s)], BRONZE[3 if s > 0 else 0], Vector3(0.2, 0, s)))
	for e in [-1.0, 1.0]:
		chain(b, RIBS + Vector3(e * 0.6, 2.72, 0.04), RIBS + Vector3(e * 0.36, 1.6, 0.06), 0.0, 200 + int(e) * 9)


## A bent timber, rib or stem through these points, thinner toward its end.
static func curve(b: Models.Builder, line: Array, r0: float, r1: float, ramp: Array, salt: int, sides := 6) -> void:
	var lo := INF
	var hi := -INF
	for p: Vector3 in line:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var m := K.mass(lo - 0.3 * (hi - lo), hi)
	var n := line.size() - 1
	for i in n:
		var a := lerpf(r0, r1, float(i) / n)
		var c := lerpf(r0, r1, float(i + 1) / n)
		var d: Vector3 = (line[i + 1] - line[i]).normalized()
		K.cyl(b, line[i] - d * a * 0.25, line[i + 1], a, c, ramp, salt + i, m, sides, null, ramp[3] if i == n - 1 else null)


# --- the boat ----------------------------------------------------------------------------

## Greased timbers run from the pool to the front; on them one of their boats, narrow and black, a dog's head on its stem.
static func _slip(b: Models.Builder) -> void:
	P.turned(b, SLIP, -0.16, func() -> void:
		for e in [-1.0, 1.0]:
			K.beam(b, Vector3(e * 0.42, -0.04, -1.6), Vector3(e * 0.42, 0.0, 1.75), 0.13, HULL, 210, K.mass(-0.3, 0.12))
		for i in 7:
			var z := -1.4 + i * 0.5
			K.cyl(b, Vector3(-0.66 - 0.08 * (i % 2), 0.09, z), Vector3(0.66 + 0.06 * (i % 3), 0.09, z), 0.085, 0.085, BONE if i % 3 == 0 else K.BARK, 212 + i, K.mass(-0.2, 0.25), 7, K.WOOD[3], K.WOOD[3])
		_boat(b, Transform3D(Basis(Vector3.RIGHT, 0.03), Vector3(0, 0.2, -0.05))))


static func _boat(b: Models.Builder, f: Transform3D) -> void:
	var half := 1.5
	var n := 9
	var m := K.mass(-0.25, 0.75)
	var skin := func(u: float, v: float, side: float) -> Vector3:
		var a := absf(u)
		var wide := 0.42 * (1.0 - pow(a, 2.6))
		var low := 0.34 * pow(a, 4.0)
		var rail := 0.4 + 0.34 * pow(a, 2.4)
		return f * Vector3(side * (wide * (0.35 + 0.65 * pow(v, 0.6)) + 0.03), lerpf(low, rail, v), u * half)
	for i in n:
		var u0 := -1.0 + 2.0 * i / n
		var u1 := -1.0 + 2.0 * (i + 1) / n
		for side: float in [-1.0, 1.0]:
			for k in 3:
				var q := [skin.call(u0, k / 3.0, side), skin.call(u1, k / 3.0, side), skin.call(u1, (k + 1) / 3.0, side), skin.call(u0, (k + 1) / 3.0, side)]
				P.face(b, q, PATINA[2 + i % 2] if k == 2 else K.shade(HULL, m, 0.1 + k * 0.2, 0.0, 230 + i * 3 + k, 0.4), Vector3(side, 0.2, 0), S.BOARDS if k < 2 else S.PLASTER)
			P.face(b, [skin.call(u0, 0.15, side), skin.call(u1, 0.15, side), skin.call(u1, 1.0, side), skin.call(u0, 1.0, side)], HULL[1], Vector3(-side, 0.4, 0), S.BOARDS)
			K.beam(b, skin.call(u0, 1.0, side), skin.call(u1, 1.0, side), 0.075, HULL.slice(1), 260 + i, m)
		P.face(b, [skin.call(u0, 0.3, -1.0), skin.call(u1, 0.3, -1.0), skin.call(u1, 0.3, 1.0), skin.call(u0, 0.3, 1.0)], HULL[1 + i % 2], Vector3.UP, S.BOARDS)
	for z: float in [-0.65, 0.05, 0.7]:
		K.block(b, f * Transform3D(Basis(), Vector3(0, 0.36, z)), Vector3(0.74, 0.05, 0.17), GREY, 270, m)
	for e in [-1.0, 1.0]:  # oars shipped along it
		K.beam(b, f * Vector3(e * 0.16, 0.45, -1.0), f * Vector3(e * 0.12, 0.45, 0.8), 0.05, GREY, 272)
	# stern and stem; the stem ends in the head
	curve(b, [f * Vector3(0, 0.45, -1.42), f * Vector3(0, 0.85, -1.62), f * Vector3(0, 1.18, -1.52), f * Vector3(0, 1.24, -1.28)], 0.075, 0.05, HULL.slice(1), 275)
	curve(b, [f * Vector3(0, 0.35, 1.4), f * Vector3(0, 0.8, 1.6), f * Vector3(0, 1.1, 1.62)], 0.09, 0.1, HULL.slice(1), 280)
	hound(b, f * Transform3D(Basis(), Vector3(0, 1.12, 1.62)), 1.45, PATINA, 285)


## A dog's head looking to +z: skull, long muzzle, upright ears, pale eyes. s 1: half as long as a man is tall.
static func hound(b: Models.Builder, f: Transform3D, s: float, ramp: Array, salt: int) -> void:
	var m := K.mass((f * Vector3(0, -0.15 * s, 0)).y, (f * Vector3(0, 0.36 * s, 0)).y)
	K.cyl(b, f * (Vector3(0, 0.06, -0.12) * s), f * (Vector3(0, 0.1, 0.1) * s), 0.12 * s, 0.13 * s, ramp, salt, m, 7, ramp[1], ramp[2])
	K.cyl(b, f * (Vector3(0, 0.07, 0.08) * s), f * (Vector3(0, 0.02, 0.34) * s), 0.095 * s, 0.055 * s, ramp, salt + 1, m, 6, null, K.DARK)
	for e in [-1.0, 1.0]:
		K.cyl(b, f * (Vector3(e * 0.08, 0.16, -0.03) * s), f * (Vector3(e * 0.12, 0.38, -0.08) * s), 0.06 * s, 0.01, ramp, salt + 2, m, 4)
		K.face_round(b, f * (Vector3(e * 0.085, 0.155, 0.14) * s), f.basis * Vector3(e * 0.7, 0.5, 0.6), 0.042 * s, Color("d8e0a0"), salt + 3, 5)


# --- what keeps strangers out ------------------------------------------------------------

## Half a merchant ship, set on its keel along the edge: ribs like teeth, a few strakes still on them, at the gap its prow
## with the painted eye.
static func _wreck(b: Models.Builder) -> void:
	var y := land(0.9)
	var bent := func(x: float) -> float: return 0.95 - 0.028 * (x + 3.6) * (x + 3.6)
	var last := Vector3(-6.5, y + 0.05, bent.call(-6.5))
	for i in 6:  # the keel
		var x := -6.5 + (i + 1) * 0.86
		var p := Vector3(x, y + 0.05, bent.call(x))
		K.beam(b, last, p, 0.2, HULL, 300 + i, K.mass(y - 0.2, y + 0.4))
		last = p
	for i in 9:
		var x := -6.35 + i * 0.58
		var z: float = bent.call(x)
		var tall: float = [1.3, 1.95, 1.6, 0.78, 0.55, 0.7, 1.0, 1.75, 1.45][i]
		var lean := 0.12 * (K.rnd(i, 4) - 0.5)
		# they sweep out to the left and hook back at the tip, like claws
		var line := [Vector3(x + 0.16, y, z), Vector3(x - 0.1 - lean, y + 0.3 * tall, z + 0.2), Vector3(x - 0.2 - lean, y + 0.62 * tall, z + 0.28), Vector3(x - 0.08 + lean, y + 0.88 * tall, z + 0.24), Vector3(x + 0.2 + lean, y + 1.04 * tall, z + 0.14)]
		if tall < 0.9:
			line = line.slice(0, 3)  # broken off
		curve(b, line, 0.135, 0.06, BONE if i % 4 == 1 else GREY, 310 + i * 5, 6)
	for q: Array in [[0.3, 0.32, -6.45, -3.0, 0.32], [0.55, 0.42, -5.9, -4.0, 0.3], [0.55, 0.42, -3.1, -1.6, 0.3], [0.86, 0.44, -2.7, -1.5, 0.26]]:  # strakes: height, how far out, from, to, width
		var from: float = q[2]
		var to: float = q[3]
		var n := maxi(1, roundi((to - from) / 0.7))
		for i in n:
			var xa := lerpf(from, to, float(i) / n)
			var xb := lerpf(from, to, float(i + 1) / n) - 0.02
			var za: float = bent.call(xa) + q[1] - 0.02
			var zb: float = bent.call(xb) + q[1] - 0.02
			var a := [Vector3(xa, y + q[0] - q[4] * 0.5, za + 0.07), Vector3(xb, y + q[0] - q[4] * 0.5, zb + 0.07), Vector3(xb, y + q[0] + q[4] * 0.42, zb + 0.09), Vector3(xa, y + q[0] + q[4] * 0.42, za + 0.09)]
			P.face(b, a, HULL[2 + (i + int(q[0] * 10)) % 3], Vector3(0, 0.1, 1), S.BOARDS)
			P.face(b, a.map(func(p: Vector3) -> Vector3: return p - Vector3(0, 0, 0.05)), HULL[1], Vector3.FORWARD, S.BOARDS)
	_prow(b, at(Vector3(-0.95, y, 0.72), 0.12), 340)


## The bow of a ship upright beside the gap, cut off behind: its flanks meet in a stem that curls over, an eye on each.
static func _prow(b: Models.Builder, f: Transform3D, salt: int) -> void:
	var m := K.mass(-0.5, 1.7)
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var t0 := k / 5.0
			var t1 := (k + 1) / 5.0
			var w0 := 0.16 + 0.4 * t0
			var w1 := 0.16 + 0.4 * t1
			var x0 := 0.62 + 0.28 * t0
			var x1 := 0.62 + 0.28 * t1
			var ramp: Array = [HULL, HULL, HULL, HULL, PATINA][k]
			P.face(b, [f * Vector3(-0.75, t0 * 1.35, side * w0), f * Vector3(x0, t0 * 1.35, 0.0), f * Vector3(x1, t1 * 1.35, 0.0), f * Vector3(-0.75, t1 * 1.35 + 0.02, side * w1)], K.shade(ramp, m, t0 * 1.35, 0.0, salt + k, 0.3), f.basis * Vector3(0.45, 0.15, side), S.BOARDS if k != 4 else S.PLASTER)
			P.face(b, [f * Vector3(-0.75, t0 * 1.35, side * w0 * 0.88), f * Vector3(x0 - 0.1, t0 * 1.35, 0.0), f * Vector3(x1 - 0.1, t1 * 1.35, 0.0), f * Vector3(-0.75, t1 * 1.35, side * w1 * 0.88)], HULL[1], f.basis * Vector3(-0.45, 0.2, -side), S.BOARDS)
		K.beam(b, f * Vector3(-0.78, 1.36, side * 0.56), f * Vector3(0.88, 1.38, 0.0), 0.09, GREY, salt + 8, m)
		var n := f.basis * Vector3(0.36, 0.1, side).normalized()
		var eye := f * Vector3(0.18, 0.92, side * 0.235)
		K.face_round(b, eye + n * 0.03, n, 0.21, P.WHITE[4], salt + 9, 9)
		K.face_round(b, eye + n * 0.045, n, 0.115, K.DARK, salt + 10, 8)
	P.face(b, [f * Vector3(-0.7, 0.95, -0.46), f * Vector3(0.7, 0.95, 0), f * Vector3(-0.7, 0.95, 0.46)], HULL[3], Vector3.UP, S.BOARDS)
	curve(b, [f * Vector3(0.6, 0.0, 0), f * Vector3(0.86, 0.9, 0), f * Vector3(0.98, 1.5, 0), f * Vector3(0.9, 2.05, 0), f * Vector3(0.6, 2.3, 0), f * Vector3(0.4, 2.12, 0)], 0.12, 0.085, GREY, salt + 12)
	ram(b, f * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.62, 0.2, 0)), 0.85, salt + 20)


## A bronze ram pointing to +z: a sleeve and three broad blades one over the other.
static func ram(b: Models.Builder, f: Transform3D, s: float, salt: int) -> void:
	var m := K.mass((f * Vector3.ZERO).y - 0.4 * s, (f * Vector3(0, 0.36, 0)).y)
	K.block(b, f * Transform3D(Basis(), Vector3(0, -0.12, 0) * s), Vector3(0.26, 0.4, 0.5) * s, PATINA, salt, m, 0.3)
	for y: float in [-0.12, 0.05, 0.22]:  # broad at the root, a blunt edge in front
		var w := 0.19 if y < 0.0 else 0.23
		var q := [Vector3(-0.13, y, 0.2) * s, Vector3(0.13, y, 0.2) * s, Vector3(w, y, 0.62) * s, Vector3(-w, y, 0.62) * s]
		var up := Vector3(0, 0.075, 0) * s
		P.face(b, q.map(func(p: Vector3) -> Vector3: return f * (p + up)), BRONZE[2], f.basis.y)
		P.face(b, [f * q[3], f * q[2], f * (q[2] + up), f * (q[3] + up)], BRONZE[4], f.basis.z)
		for e: Array in [[0, 3, -1.0], [1, 2, 1.0]]:
			P.face(b, [f * q[e[0]], f * q[e[1]], f * (q[e[1]] + up), f * (q[e[0]] + up)], BRONZE[1], f.basis.x * e[2])
	K.block(b, f * Transform3D(Basis(), Vector3(0, -0.12, 0.34) * s), Vector3(0.1, 0.38, 0.36) * s, BRONZE, salt + 2, m, 0.2)


## A wooden anchor with a stock of lead and a ring, standing on its arms as it leans. Its middle line lies along f's y.
static func anchor(b: Models.Builder, f: Transform3D, s: float, salt: int) -> void:
	var m := K.mass((f * Vector3.ZERO).y - 0.3, (f * Vector3(0, 1.7, 0) * 1.0).y)
	K.beam(b, f * (Vector3(0, 0.0, 0) * s), f * (Vector3(0, 1.45, 0) * s), 0.16 * s, IRON, salt, m)
	K.beam(b, f * (Vector3(0, 1.18, -0.55) * s), f * (Vector3(0, 1.18, 0.55) * s), 0.14 * s, K.WOOD, salt + 1, m)
	for e in [-1.0, 1.0]:
		K.beam(b, f * (Vector3(0, 0.02, 0) * s), f * (Vector3(e * 0.42, 0.16, 0) * s), 0.15 * s, IRON, salt + 2, m)
		K.beam(b, f * (Vector3(e * 0.42, 0.16, 0) * s), f * (Vector3(e * 0.62, 0.48, 0) * s), 0.13 * s, IRON, salt + 3, m)
		P.face(b, [f * (Vector3(e * 0.4, 0.42, 0.06) * s), f * (Vector3(e * 0.84, 0.36, 0.06) * s), f * (Vector3(e * 0.68, 0.72, 0.06) * s)], IRON[3], f.basis.z)
		P.face(b, [f * (Vector3(e * 0.4, 0.42, 0.0) * s), f * (Vector3(e * 0.84, 0.36, 0.0) * s), f * (Vector3(e * 0.68, 0.72, 0.0) * s)], IRON[1], -f.basis.z)
	for i in 8:  # the ring
		var a := TAU * i / 8.0
		var c := TAU * (i + 1) / 8.0
		K.beam(b, f * ((Vector3(0, 1.6, 0) + Vector3(cos(a), sin(a), 0) * 0.15) * s), f * ((Vector3(0, 1.6, 0) + Vector3(cos(c), sin(c), 0) * 0.15) * s), 0.06 * s, IRON, salt + 5 + i, m)


## Right of the gap: stumps of pillars and an anchor. What is broken when the walls are stormed is in gate() and breach().
static func _rampart(b: Models.Builder) -> void:
	for q: Array in [[3.4, 0.9, 0.44, 0.72], [4.13, 1.02, 0.4, 0.2], [4.85, 0.95, 0.42, 0.6], [5.6, 0.9, 0.42, 0.36], [6.27, 0.58, 0.42, 0.72], [6.5, -0.15, 0.38, 0.5]]:
		pillar(b, Vector3(q[0], -0.35, q[1]), q[2], q[3] + 0.35, 380 + int(q[0] * 9))
	anchor(b, Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -0.22), Vector3(4.1, 0.12, 1.05)), 1.05, 440)


## An oar from its foot to the tip of its blade.
static func oar(b: Models.Builder, foot: Vector3, head: Vector3, i: int) -> void:
	K.beam(b, foot, head, 0.075, GREY, 420 + i, K.mass(-0.8, 1.8))
	var d := (head - foot).normalized()
	var side := d.cross(Vector3.BACK if absf(d.z) < 0.7 else Vector3.UP).normalized()
	K.block(b, Transform3D(Basis(side, d, side.cross(d)), head - d * 0.05), Vector3(0.22, 0.5, 0.05), [GREY, P.OCHRE, PATINA, GREY][i % 4], 430 + i, K.mass(0.0, 2.6))


## The gap while their walls hold: tarred beams and chains across it, beside it a ram on its stump and a fence of oars.
static func gate(b: Models.Builder) -> void:
	var z := Tile.W
	var y := land(z)
	var m := K.mass(y - 0.3, y + 1.8)
	for x: float in [0.25, 2.95]:
		K.cyl(b, Vector3(x, y - 0.1, z), Vector3(x, y + 1.35, z), 0.13, 0.1, HULL, int(x * 10.0), m, 7)
	for k in 4:
		var low := y + 0.18 + 0.29 * k
		K.cyl(b, Vector3(0.1, low, z + 0.1), Vector3(3.1, low + 0.05 * (k % 2), z + 0.1), 0.13, 0.12, HULL if k % 2 else GREY, 20 + k, m, 7)
	chain(b, Vector3(0.2, y + 1.25, z + 0.26), Vector3(3.0, y + 1.25, z + 0.26), 0.45, 31)
	chain(b, Vector3(0.2, y + 0.5, z + 0.26), Vector3(3.0, y + 0.9, z + 0.26), 0.15, 47)
	ram(b, Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.RIGHT, -0.2), Vector3(3.4, 0.86, 0.8)), 0.95, 400)
	for i in 7:  # oars rammed in crosswise, their blades up
		var foot := Vector3(4.85 + i * 0.27, -0.2, 0.62 - 0.07 * i)
		oar(b, foot, foot + Vector3([0.42, -0.4, 0.36, -0.44, 0.4, -0.36, 0.3][i], [1.75, 1.6, 2.0, 1.85, 1.6, 1.95, 1.5][i], 0.2 + 0.05 * (i % 2)), i)
	P.rope(b, Vector3(4.85, 0.78, 0.76), Vector3(6.6, 0.72, 0.4), 0.05, 438)
	chain(b, Vector3(4.15, 1.72, 0.76), Vector3(3.3, 0.74, 0.72), 0.16, 460)


const SPLIT := [Color("a8794a"), Color("c7975c"), Color("deb478"), Color("eccb92"), Color("f4ddb0")]  # wood where it has just been broken


## A beam that broke off at `to`: pale splinters stand out of its end.
static func stump(b: Models.Builder, from: Vector3, to: Vector3, r: float, ramp: Array, salt: int) -> void:
	K.cyl(b, from, to, r, r * 0.95, ramp, salt, null, 7, SPLIT[2], SPLIT[2])
	var d := (to - from).normalized()
	var side := d.cross(Vector3.UP if absf(d.y) < 0.8 else Vector3.BACK).normalized()
	var up := side.cross(d)
	for i in 4:
		var a := i * TAU / 4.0 + salt
		var o := (side * cos(a) + up * sin(a)) * r * 0.55
		K.cyl(b, to + o - d * 0.03, to + o * 1.3 + d * (0.16 + 0.2 * K.rnd(i, salt)), r * 0.42, 0.0, SPLIT, salt + i, null, 4)


## ... and once they are broken: stumps, the beams in pieces before the gap, the oars mown down, the ram off its stump.
## All of it lies so low that one walks over it.
static func breach(b: Models.Builder) -> void:
	var z := Tile.W
	var y := land(z)
	stump(b, Vector3(0.22, y - 0.1, z), Vector3(0.02, y + 0.72, z + 0.16), 0.13, HULL, 600)
	stump(b, Vector3(2.98, y - 0.1, z), Vector3(3.2, y + 0.5, z + 0.2), 0.13, HULL, 610)
	stump(b, Vector3(-0.1, y + 0.3, z + 0.12), Vector3(0.62, y + 0.12, z + 0.42), 0.12, GREY, 620)
	stump(b, Vector3(3.3, y + 0.36, z + 0.1), Vector3(2.6, y + 0.1, z + 0.5), 0.12, HULL, 630)
	for q: Array in [[0.35, 0.95, 0.5, 1.15], [1.35, 0.62, -0.35, 1.0], [2.35, 1.05, 0.95, 1.1], [1.75, -0.35, 0.2, 0.8], [-0.55, 0.85, 1.2, 0.7]]:  # x, z, which way, how long
		var way: Vector3 = Vector3(cos(q[2]), 0, sin(q[2])) * q[3] * 0.5
		var c := Vector3(q[0], y + 0.05, z + q[1])
		stump(b, c - way, c + way, 0.11, HULL if int(q[0] * 10) % 2 else GREY, 640 + int(q[0] * 20))
	for i in 16:  # splinters all about
		var p := Vector3(-0.7 + 4.4 * K.rnd(i, 71), y + 0.02, z - 0.5 + 1.8 * K.rnd(i, 72))
		var a := TAU * K.rnd(i, 73)
		K.beam(b, p, p + Vector3(cos(a), 0.12, sin(a)) * (0.2 + 0.22 * K.rnd(i, 74)), 0.055, SPLIT, 700 + i)
	for i in 9:  # and black stone from the stumps of the pillars
		var p := Vector3(2.7 + 3.6 * K.rnd(i, 75), y - 0.04, z - 0.1 + 1.1 * K.rnd(i, 76))
		K.lump(b, p, Vector3(0.12, 0.17, 0.12) * (0.8 + 0.9 * K.rnd(i, 77)), BLACK.slice(1) + BLACK.slice(4), 720 + i, null, 6, 2)
	for i in 7:  # the oars: three broken off short, the others flat on the beach
		var foot := Vector3(4.85 + i * 0.27, -0.2, 0.62 - 0.07 * i)
		if i % 2 == 0:
			stump(b, foot, foot + Vector3(0.1 * (1 - i % 4), 0.62 + 0.09 * i, 0.12), 0.045, GREY, 740 + i)
		var lie := Vector3(4.35 + i * 0.36, y + 0.03, z + 0.15 + 0.1 * (i % 3))
		oar(b, lie, lie + Vector3([0.5, -0.5, 0.2, 0.7, -0.3, 0.4, -0.1][i], 0.04, 1.35 + 0.15 * (i % 2)), i)
	ram(b, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.25) * Basis(Vector3.BACK, 0.9), Vector3(3.45, y + 0.12, z + 0.75)), 0.95, 400)
	chain(b, Vector3(0.05, y + 0.62, z + 0.24), Vector3(0.75, y + 0.06, z + 1.25), 0.1, 460)
	chain(b, Vector3(3.15, y + 0.42, z + 0.24), Vector3(2.0, y + 0.06, z + 1.35), 0.1, 470)


# --- stores ------------------------------------------------------------------------------

## A bar of copper or bronze as they were shipped: like the hide of an ox, its four legs drawn out.
static func ingot(b: Models.Builder, p: Vector3, yaw: float, s: float, ramp: Array, salt: int) -> void:
	P.turned(b, p, yaw, func() -> void:
		var h := 0.09
		var rim := []
		for q: Array in [[0.34, 0.24], [0.27, 0.0], [0.34, -0.24], [0.0, -0.15], [-0.34, -0.24], [-0.27, 0.0], [-0.34, 0.24], [0.0, 0.15]]:
			rim.append(Vector3(q[0], 0, q[1]) * s)
		var top: Color = ramp[3 + salt % 2]
		for i in 8:
			var u: Vector3 = rim[i]
			var v: Vector3 = rim[(i + 1) % 8]
			P.face(b, [u, v, v + Vector3(0, h, 0), u + Vector3(0, h, 0)], ramp[1 + i % 2], (u + v).normalized())
			P.face(b, [Vector3(0, h, 0), u + Vector3(0, h, 0), v + Vector3(0, h, 0)], top, Vector3.UP))


static func _stores(b: Models.Builder) -> void:
	for i in 11:  # three stacks by the way from the boat to the forge
		var k := i if i < 5 else i - 5 if i < 9 else i - 9
		var p: Vector3 = [Vector3(0.62, 0, -0.95), Vector3(0.52, 0, -0.38), Vector3(-0.5, 0, -1.3)][0 if i < 5 else 1 if i < 9 else 2]
		ingot(b, p + Vector3(0.02 * (i % 2), -0.1 + 0.1 * k, 0), 0.12 + 0.22 * (K.rnd(i, 3) - 0.5), 1.05, PATINA if i in [1, 3, 6] else BRONZE, 480 + i)
	ingot(b, Vector3(1.25, -0.1, -0.55), 0.7, 0.95, BRONZE, 490)
	P.turned(b, Vector3(2.78, 1.78, -3.62), 0.0, func() -> void:
		var first := b.verts.size()
		_idol(b, Vector3.ZERO)
		for i in range(first, b.verts.size()):  # a head taller than a man
			b.verts[i] *= 1.25)
	# jars out of some ship, one broken
	for q: Array in [[-5.35, -0.55, 0.95], [-4.85, -0.25, 0.8]]:
		P.pithos(b, Vector3(q[0], -0.12, q[1]), q[2], 0.0, false, 495 + int(q[0]))
	P.amphora(b, Vector3(-4.6, 0.02, 0.2), Vector3(0.9, 0.1, -0.35).normalized(), 499)


## One of them in green bronze: a dog's head on a seal's body, flippers folded, a small trident in one.
static func _idol(b: Models.Builder, p: Vector3) -> void:
	P.turned(b, p, -0.12, func() -> void:
		var m := K.mass(-0.3, 1.5)
		K.cyl(b, Vector3(0, 0, 0), Vector3(0, 0.12, 0), 0.38, 0.34, BLACK, 500, null, 8, null, WET[2])
		K.cyl(b, Vector3(0, 0.1, 0), Vector3(0, 0.5, 0), 0.3, 0.25, PATINA, 501, m, 9)
		K.cyl(b, Vector3(0, 0.5, 0), Vector3(0, 0.95, 0), 0.25, 0.17, PATINA, 502, m, 9, null, PATINA[3])
		K.cyl(b, Vector3(0, 0.9, 0), Vector3(0, 1.06, 0.03), 0.15, 0.12, PATINA, 503, m, 8)
		for e in [-1.0, 1.0]:
			P.face(b, [Vector3(e * 0.2, 0.88, 0.05), Vector3(e * 0.42, 0.5, 0.16), Vector3(e * 0.3, 0.26, 0.24), Vector3(e * 0.17, 0.62, 0.18)], PATINA[4 if e < 0 else 3], Vector3(e * 0.4, 0.3, 1))
			P.face(b, [Vector3(e * 0.2, 0.88, 0.02), Vector3(e * 0.42, 0.5, 0.13), Vector3(e * 0.3, 0.26, 0.21), Vector3(e * 0.17, 0.62, 0.15)], PATINA[1], Vector3(e * 0.4, 0.0, -1))
			K.block(b, at(Vector3(e * 0.2, 0.08, 0.3), e * 0.4), Vector3(0.26, 0.07, 0.3), PATINA, 505, m)
		hound(b, at(Vector3(0, 1.06, 0.04)), 1.25, PATINA, 510)
		K.beam(b, Vector3(0.42, 0.08, 0.2), Vector3(0.42, 1.35, 0.14), 0.06, BRONZE, 520, m)
		K.beam(b, Vector3(0.26, 1.35, 0.14), Vector3(0.58, 1.35, 0.14), 0.06, BRONZE, 521, K.mass(0.5, 1.6))
		for x: float in [0.26, 0.42, 0.58]:
			K.cyl(b, Vector3(x, 1.35, 0.14), Vector3(x, 1.68 if x == 0.42 else 1.6, 0.14), 0.045, 0.01, BRONZE, 522, K.mass(0.5, 1.6), 4))


# --- what the sea has left on it ---------------------------------------------------------

## A bunch of weed hanging from p, its strips `l` long, facing yaw.
static func weed(b: Models.Builder, p: Vector3, l: float, yaw: float, n: int, salt: int) -> void:
	var f := at(p, yaw)
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.13
		var ll := l * (0.55 + 0.6 * K.rnd(i, salt))
		var w := 0.055 + 0.02 * K.rnd(i, salt + 1)
		var bow := 0.07 * (1 if i % 2 else -1)
		var tone := 1 + int(K.rnd(i, salt + 2) * 3.0)
		var q := [Vector3(x - w, 0.03, 0.02), Vector3(x + w, 0.03, 0.02), Vector3(x + w + bow, -ll * 0.55, 0.06), Vector3(x - w + bow, -ll * 0.55, 0.06), Vector3(x + bow * 0.3, -ll, 0.04)]
		for s in [1.0, -1.0]:
			P.face(b, [f * q[0], f * q[1], f * q[2], f * q[3]], KELP[tone], f.basis.z * s + Vector3(0, 0.2, 0))
			P.face(b, [f * q[3], f * q[2], f * q[4]], KELP[tone - 1], f.basis.z * s)
	K.lump(b, p + Vector3(0, -0.02, 0), Vector3(n * 0.075, 0.09, 0.1), KELP, salt + 5, null, 7, 1)


## A sea snail's shell, lying: turns that narrow to a point.
static func conch(b: Models.Builder, p: Vector3, yaw: float, s: float, salt: int) -> void:
	P.turned(b, p, yaw, func() -> void:
		var m := K.mass(-0.1 * s, 0.42 * s)
		for q: Array in [[0.0, 0.2, 0.2, 0.17], [0.2, 0.36, 0.15, 0.115], [0.36, 0.5, 0.095, 0.06], [0.5, 0.66, 0.05, 0.01]]:
			K.cyl(b, Vector3(q[0], 0.17, 0) * s, Vector3(q[1], 0.17, 0) * s, q[2] * s, q[3] * s, SHELL, salt + int(q[0] * 10), m, 7)
		K.cyl(b, Vector3(-0.22, 0.13, 0.04) * s, Vector3(0.0, 0.17, 0) * s, 0.07 * s, 0.2 * s, SHELL, salt + 7, m, 7, P.OCHRE[2])
		P.face(b, [Vector3(-0.2, 0.06, 0.13) * s, Vector3(0.14, 0.05, 0.205) * s, Vector3(0.1, 0.24, 0.21) * s, Vector3(-0.12, 0.22, 0.17) * s], Color("c9796a"), Vector3(0, 0.2, 1)))


static func _growth(b: Models.Builder) -> void:
	# weed from the lip of the cave, from ledges, ribs and timbers
	for i in 9:
		var x := -3.75 + i * 0.62
		if absf(x - FORGE.x) < 0.7:
			continue
		weed(b, Vector3(x, _arch(x) + 0.35, _lip(x) + 0.05), 0.5 + 0.4 * K.rnd(i, 61), 0.0, 3 + i % 2, 540 + i * 7)
	for q: Array in [[-6.1, 0.95, -0.55, 0.7, 0.2, 4], [-5.55, 1.7, -1.8, 0.9, 0.3, 4], [5.6, 1.1, -2.55, 0.7, 0.0, 4], [3.55, 2.2, -4.15, 0.9, 0.1, 4], [-1.55, 1.36, 1.26, 0.6, 0.12, 3], [4.85, 0.3, 1.34, 0.4, 0.1, 3],
			[-5.2, 0.98, 1.36, 0.6, 0.0, 3], [-2.45, 0.9, 1.3, 0.6, 0.1, 3], [6.05, 1.2, -1.72, 0.7, 0.2, 3], [3.4, 1.35, -1.72, 0.55, -0.2, 3], [6.2, 0.58, 1.02, 0.45, 0.3, 3], [2.0, 0.42, -2.42, 0.4, 0.2, 3]]:
		weed(b, Vector3(q[0], q[1], q[2]), q[3], q[4], q[5], 600 + int(q[0] * 17))
	for q: Array in [[-6.6, 0.3, 0.32], [-1.9, 0.05, 0.2], [-2.0, -0.5, 0.16], [6.7, 0.7, 0.24], [2.95, -0.75, 0.2], [-4.1, -0.7, 0.2], [0.35, -0.95, 0.15], [5.85, -0.35, 0.2], [2.7, 1.25, 0.18]]:  # loose stones
		K.rock(b, Vector3(q[0], land(q[1]) - 0.04, q[1]), Vector3(q[2] * 1.2, q[2] * 0.9, q[2]), 640 + int(q[0] * 9), BLACK)
	conch(b, Vector3(-5.9, -0.1, 0.0), 0.5, 1.25, 660)
	conch(b, Vector3(-1.3, -0.1, -0.35), -0.4, 0.8, 680)
	for q: Array in [[-4.35, 0.42, -2.1, 0.55, 0.3, -0.5], [6.0, 0.0, -0.75, 0.5, -0.3, -0.9], [2.35, 0.0, -0.2, 0.4, 0.4, -1.2], [-5.05, 2.0, -2.35, 0.5, 0.2, -0.5]]:
		scallop(b, Transform3D(Basis(Vector3.UP, q[4]) * Basis(Vector3.RIGHT, q[5]), Vector3(q[0], q[1], q[2])), q[3], 690)


## How far the rock over the cave reaches to the front at x.
static func _lip(x: float) -> float:
	var z := -4.4
	for k in ROWS:
		for i in COLS:
			var p := _place(i, k)
			if absf(p.x - x) < 0.4 and _in_cave(p) and _high(i, k) > 0.0:
				z = maxf(z, p.y + R * 0.87)
	return z
