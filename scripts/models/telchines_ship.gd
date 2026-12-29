extends RefCounted
## The ship of the Telchines, bow to +x, the water at y 0. A long low hull of tarred planks that the sea has grown over:
## barnacles and weed at the waterline, scallop shells along the rail where others hang shields. The stem ends in a
## hound's head of bronze with open jaws; the sail stands lengthwise like the fin of a fish, torn sea-green skin between
## spines of bone; whale ribs arch over the stern, and from the last one hangs a green lantern.
## Without its sail (raider) it is rowed only, and three more ribs stand in its place.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const L := preload("res://scripts/models/grown/telchines_lair.gd")
const S := PixelArt.Surf

const HALF := 2.05
const CELLS := 14
const SKIN := [Color("2a5f5a"), Color("3d8072"), Color("56a08a"), Color("78bfa2"), Color("a2d8bc")]   # the sail
const HIDE := [Color("2f3d52"), Color("46607a"), Color("6484a0"), Color("86a6bc"), Color("a8c4d0")]   # their own skin
const GLOW := [Color("6fbf4a"), Color("a4e65c"), Color("dcff9a")]
## Where the green lantern hangs, for a light.
const LANTERN := HANG * SIZE

const SIZE := 0.9
const HANG := Vector3(-2.22, 1.02, 0.0)  # before SIZE
const DULL := [Color("4a3422"), Color("66492a"), Color("856230"), Color("a37c3a"), Color("c29a50")]  # bronze that has seen the sea


static func build(b: Models.Builder, sail: bool) -> void:
	_hull(b)
	_oars(b)
	_head(b)
	_stern(b)
	if sail:
		_fin(b)
	else:
		for k in 3:
			_rib(b, 0.75 - k * 0.62, 0.82 - 0.06 * k, 300 + k * 9)
	_crew(b)
	for i in b.verts.size():
		b.verts[i] *= SIZE


## At u along the hull (-1 stern, 1 bow): half its width, its bottom, its rail.
static func _at(u: float) -> Vector3:
	var a := absf(u)
	return Vector3(0.43 * (1.0 - pow(a, 3.0)) + 0.035, -0.3 + 0.36 * pow(a, 4.0), 0.2 + (0.4 if u < 0.0 else 0.3) * pow(a, 2.8))


static func _skin(u: float, v: float, side: float) -> Vector3:
	var s := _at(u)
	return Vector3(u * HALF, lerpf(s.y, s.z, v), side * s.x * (0.55 + 0.45 * pow(v, 0.6)))


static func _hull(b: Models.Builder) -> void:
	var m := K.mass(-0.35, 0.75)
	for i in CELLS:
		var u0 := -1.0 + 2.0 * i / CELLS
		var u1 := -1.0 + 2.0 * (i + 1) / CELLS
		for side: float in [-1.0, 1.0]:
			var a := u0 if side > 0.0 else u1
			var c := u1 if side > 0.0 else u0
			for k in 4:
				var q := [_skin(a, k / 4.0, side), _skin(c, k / 4.0, side), _skin(c, (k + 1) / 4.0, side), _skin(a, (k + 1) / 4.0, side)]
				var chance := K.rnd(i * 7 + k, 3 + int(side))
				var ramp: Array = L.HULL
				if k == 2 and chance < 0.45:
					ramp = L.KELP  # the slimy strake just over the water
				elif k == 3 and chance < 0.22:
					ramp = L.PATINA
				P.face(b, q, K.shade(ramp, m, (q[0] as Vector3).y, 0.0, 10 + i * 5 + k, 0.3), Vector3(0, 0.25, side), S.BOARDS)
			var rail := Vector3(0, 0.02, 0)
			P.face(b, [_skin(c, 0.4, side), _skin(a, 0.4, side), _skin(a, 1.0, side), _skin(c, 1.0, side)], L.HULL[1], Vector3(0, 0.4, -side), S.BOARDS)
			K.beam(b, _skin(a, 1.0, side) + rail, _skin(c, 1.0, side) + rail, 0.075, L.HULL.slice(1), 90 + i, m)
			# what has grown on it
			var at := _skin((u0 + u1) * 0.5, 0.62, side)
			var chance := K.rnd(i, 40 + int(side))
			if chance < 0.5 and absf(u0) < 0.8:
				for e in 2:
					K.lump(b, at + Vector3(0.11 * e - 0.05, -0.05 + 0.05 * e, side * 0.0), Vector3(0.075, 0.085, 0.06), L.BONE if e else L.SHELL, 110 + i * 2 + e, null, 5, 2)
			elif chance > 0.72:
				_weed(b, _skin((u0 + u1) * 0.5, 0.98, side) + Vector3(0, 0.03, side * 0.05), side, 0.34, 130 + i * 3)
		var d0 := _skin(u0, 0.62, 1.0)
		var d1 := _skin(u1, 0.62, 1.0)
		P.face(b, [d0, d1, d1 * Vector3(1, 1, -1), d0 * Vector3(1, 1, -1)], L.HULL[2 if i % 2 else 3], Vector3.UP, S.BOARDS)
	for k in 6:  # shells where others hang shields
		for side: float in [-1.0, 1.0]:
			var u := -0.52 + k * 0.215
			var p := _skin(u, 0.86, side) + Vector3(0, -0.06, side * 0.045)
			_shell(b, p, side, 0.29, 160 + k)


## A scallop on the side of the hull, its hinge below.
static func _shell(b: Models.Builder, p: Vector3, side: float, s: float, salt: int) -> void:
	for i in 6:
		var a0 := lerpf(-1.25, 1.25, i / 6.0)
		var a1 := lerpf(-1.25, 1.25, (i + 1) / 6.0)
		var q := [p, p + Vector3(sin(a0) * 0.62, cos(a0) * 0.92, 0) * s, p + Vector3(sin(a1) * 0.62, cos(a1) * 0.92, 0) * s]
		var mid: Vector3 = (q[1] + q[2]) * 0.5 + Vector3(0, -0.3 * s, side * 0.06)
		var tone := 3 if (i + salt) % 2 else 1
		P.face(b, [q[0], q[1], mid], L.SHELL[tone], Vector3(-0.3, 0.3, side))
		P.face(b, [q[0], mid, q[2]], L.SHELL[tone], Vector3(0.3, 0.3, side))
		P.face(b, [mid, q[1], q[2]], L.SHELL[tone + 1], Vector3(0, 0.8, side))


## Weed over the rail, its ends in the water.
static func _weed(b: Models.Builder, p: Vector3, side: float, l: float, salt: int) -> void:
	for i in 3:
		var x := (i - 1) * 0.085
		var ll := l * (0.75 + 0.5 * K.rnd(i, salt))
		var bow := 0.03 * (1 if i % 2 else -1)
		var out := Vector3(0, 0, side * 0.02)
		var q := [p + Vector3(x - 0.035 * side, 0, 0), p + Vector3(x + 0.035 * side, 0, 0), p + Vector3(x + 0.03 * side + bow, -ll, 0) + out, p + Vector3(x - 0.03 * side + bow, -ll, 0) + out]
		P.face(b, [q[3], q[2], q[1], q[0]], L.KELP[2 + i % 2], Vector3(0, 0.2, side))


## Black oars, their blades green bronze, all at one stroke.
static func _oars(b: Models.Builder) -> void:
	var m := K.mass(-0.3, 0.4)
	for k in 7:
		for side: float in [-1.0, 1.0]:
			var x := -1.12 + k * 0.33
			var foot := Vector3(x, 0.2, side * 0.4)
			var tip := Vector3(x - 0.3, -0.04, side * 1.08)
			K.beam(b, foot, tip, 0.05, L.GREY, 200 + k, m)
			var d := (tip - foot).normalized()
			K.beam(b, tip - d * 0.2, tip + d * 0.04, 0.095, L.PATINA, 210 + k, m)


## The hound of the bow: a neck of planks sheathed in green bronze, the head in bright bronze, its jaws open.
static func _head(b: Models.Builder) -> void:
	var m0 := K.mass(0.4, 0.8)
	L.curve(b, [Vector3(1.72, 0.12, 0), Vector3(1.98, 0.38, 0), Vector3(2.06, 0.62, 0), Vector3(2.08, 0.8, 0)], 0.18, 0.24, L.PATINA, 230, 7)
	var f := Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.22), Vector3(2.1, 0.76, 0))
	var s := 2.15
	K.lump(b, f * (Vector3(0, 0.0, 0.33) * s), Vector3(0.11, 0.12, 0.13), [K.DARK, K.DARK, K.DARK, L.HULL[2], L.HULL[3]], 238, null, 6, 2)  # its nose
	for i in 9:  # a collar with spikes
		var a := i * TAU / 9.0
		var out := Vector3(cos(a), 0, sin(a))
		K.block(b, Transform3D(Basis(Vector3.UP, -a), Vector3(2.06, 0.55, 0) + out * 0.24), Vector3(0.07, 0.11, 0.17), DULL.slice(1), 239 + i, m0)
		K.cyl(b, Vector3(2.06, 0.6, 0) + out * 0.26, Vector3(2.06, 0.62, 0) + out * 0.4, 0.035, 0.003, L.BONE.slice(2), 239, null, 4)
	L.hound(b, f, s, DULL, 240)
	for e: float in [-1.0, 1.0]:  # green where the spray gets at it: the ears and the brow
		K.cyl(b, f * (Vector3(e * 0.085, 0.15, -0.035) * s), f * (Vector3(e * 0.135, 0.36, -0.07) * s), 0.075 * s, 0.012, L.PATINA, 245, null, 4)
	K.cyl(b, f * (Vector3(0, 0.13, -0.11) * s), f * (Vector3(0, 0.17, 0.07) * s), 0.075 * s, 0.05 * s, L.PATINA, 246, null, 6)
	var m := K.mass(0.6, 1.4)
	K.cyl(b, f * (Vector3(0, 0.0, 0.04) * s), f * (Vector3(0, -0.12, 0.26) * s), 0.06 * s, 0.035 * s, DULL, 250, m, 6, null, DULL[3])
	for e: float in [-1.0, 1.0]:  # its teeth
		for z: float in [0.19, 0.28]:
			K.cyl(b, f * (Vector3(e * 0.045, -0.0, z) * s), f * (Vector3(e * 0.045, -0.06, z + 0.01) * s), 0.016 * s, 0.002, L.BONE.slice(2), 252, null, 4)
	for i in 4:  # a mane of weed down its neck
		L.weed(b, Vector3(1.86 - 0.07 * i, 0.94 - 0.17 * i, 0.0), 0.34, (PI * 0.5 if i % 2 else -PI * 0.5) * 0.0 + (0.0 if i % 2 else PI), 3, 260 + i * 4)
	# the ram under it, three blades
	L.ram(b, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(1.8, 0.02, 0)), 0.8, 280)


## A whale's rib arching over the deck from rail to rail at x, h over it.
static func _rib(b: Models.Builder, x: float, h: float, salt: int) -> void:
	var u := x / HALF
	var w := _skin(u, 1.0, 1.0).z + 0.02
	var y := _at(u).z
	L.curve(b, [Vector3(x, y - 0.12, w), Vector3(x - 0.05, y + h * 0.5, w * 1.12), Vector3(x - 0.13, y + h * 0.92, w * 0.62), Vector3(x - 0.16, y + h, 0.0)], 0.062, 0.045, L.BONE, salt)
	L.curve(b, [Vector3(x, y - 0.12, -w), Vector3(x - 0.05, y + h * 0.5, -w * 1.12), Vector3(x - 0.13, y + h * 0.92, -w * 0.62), Vector3(x - 0.16, y + h, 0.0)], 0.062, 0.045, L.BONE, salt + 5)


static func _stern(b: Models.Builder) -> void:
	for k in 3:
		_rib(b, -0.98 - k * 0.32, 0.78 + 0.1 * k, 310 + k * 11)
	K.beam(b, Vector3(-1.1, 1.03, 0), Vector3(-1.82, 1.44, 0), 0.07, L.BONE, 345)  # the spine that joins them
	# the stern post curls up and back like a tail, its end a fluke
	L.curve(b, [Vector3(-1.86, 0.2, 0), Vector3(-2.2, 0.62, 0), Vector3(-2.3, 1.12, 0), Vector3(-2.12, 1.5, 0), Vector3(-1.86, 1.62, 0)], 0.12, 0.07, L.HULL.slice(1), 350)
	for e: float in [-1.0, 1.0]:
		for up: float in [1.0, -1.0]:
			P.face(b, [Vector3(-1.95, 1.62, 0), Vector3(-1.62, 1.6, e * 0.1), Vector3(-1.36, 1.72, e * 0.42), Vector3(-1.78, 1.66, e * 0.22)], L.PATINA[4 if up > 0.0 else 1], Vector3(0, up, 0.1 * e))
	# the lantern
	L.chain(b, Vector3(-2.24, 1.4, 0), HANG + Vector3(0, 0.16, 0), 0.0, 360, 0.04)
	var c := HANG
	for y: float in [-0.16, 0.13]:
		K.cyl(b, c + Vector3(0, y, 0), c + Vector3(0, y + 0.05, 0), 0.13, 0.11, L.BRONZE, 365, null, 7, L.BRONZE[1], L.BRONZE[3])
	K.cyl(b, c + Vector3(0, -0.12, 0), c + Vector3(0, 0.14, 0), 0.1, 0.085, [GLOW[1], GLOW[1], GLOW[1], GLOW[2], GLOW[2]], 366, null, 7)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		K.beam(b, c + Vector3(cos(a) * 0.11, -0.13, sin(a) * 0.11), c + Vector3(cos(a) * 0.1, 0.15, sin(a) * 0.1), 0.025, L.PATINA, 368 + i)
	for e: float in [-1.0, 1.0]:  # two steering oars
		K.beam(b, Vector3(-1.5, 0.62, e * 0.3), Vector3(-2.05, -0.12, e * 0.52), 0.06, L.GREY, 374)
		K.beam(b, Vector3(-1.86, 0.1, e * 0.46), Vector3(-2.12, -0.2, e * 0.54), 0.15, L.HULL.slice(1), 375)


## The sail: spines of bone spread from the foot of the mast like those of a fin, torn skin between them.
static func _fin(b: Models.Builder) -> void:
	var foot := Vector3(0.28, 0.12, 0)
	var turn := Basis(Vector3.UP, 0.5)
	var spines := [[-1.12, 1.55], [-0.7, 1.95], [-0.3, 2.3], [0.1, 2.35], [0.5, 1.95], [0.92, 1.4]]  # how far it leans to the bow, how long
	var m := K.mass(0.2, 2.4)
	var out := turn * Vector3(0, 0.25, 1)
	var on := func(i: float, t: float) -> Vector3:
		var k := clampi(int(i), 0, spines.size() - 2)
		var f := i - k
		var a: float = lerpf(spines[k][0], spines[k + 1][0], f)
		var l: float = lerpf(spines[k][1], spines[k + 1][1], f)
		var p := Vector3(sin(a), cos(a), 0) * l * t
		return foot + turn * (p + Vector3(0, 0.0, 0.03 * sin(t * PI * 0.9)))
	for i in spines.size() - 1:
		for e in 2:  # two strips between two spines, the edge cut in between them
			var i0 := i + e * 0.5
			var i1 := i0 + 0.5
			var edge0: float = 0.96 if e == 0 else 0.7 + 0.1 * K.rnd(i, 8)
			var edge1: float = 0.96 if e == 1 else 0.7 + 0.1 * K.rnd(i, 8)
			for k in 4:
				if [[1, 0, 2], [3, 1, 2]].has([i, e, k]):  # a hole
					continue
				var t0 := 0.16 + k * 0.21
				var t1 := t0 + 0.21
				var q := [on.call(i0, minf(t0, edge0)), on.call(i1, minf(t0, edge1)), on.call(i1, minf(t1, edge1)), on.call(i0, minf(t1, edge0))]
				var y: float = ((q[0] as Vector3).y + (q[2] as Vector3).y) * 0.5
				var col := K.shade(SKIN, m, y, 0.3 if e else -0.2, 400 + i * 9 + k, 0.24)
				P.face(b, q, col, out, S.PLASTER)
				P.face(b, [q[1], q[0], q[3], q[2]].map(func(p: Vector3) -> Vector3: return p - turn * Vector3(0, 0, 0.035)), col.darkened(0.12), -out + Vector3(0, 0.5, 0), S.PLASTER)
	for i in spines.size():
		var pts := []
		for t: float in [0.0, 0.35, 0.7, 1.0]:
			pts.append(on.call(float(i) if i < spines.size() - 1 else i - 0.001, t))
		L.curve(b, pts, 0.055, 0.03, L.BONE, 440 + i * 4, 5)
	K.cyl(b, foot - Vector3(0, 0.15, 0), foot + Vector3(0, 0.2, 0), 0.13, 0.1, L.PATINA, 470, null, 7, null, L.PATINA[3])


## Two of them: one at the steering oars, one in the bow with a trident.
static func _crew(b: Models.Builder) -> void:
	for q: Array in [[-1.3, 0.4, PI * 0.5 - 0.4, 480], [1.28, 0.2, PI * 0.5 + 0.5, 500]]:
		P.turned(b, Vector3(q[0], q[1], 0), q[2], func() -> void:
			var m := K.mass(-0.1, 0.5)
			K.cyl(b, Vector3(0, 0, 0), Vector3(0, 0.2, 0), 0.12, 0.1, L.KELP, q[3], m, 7)
			K.cyl(b, Vector3(0, 0.18, 0), Vector3(0, 0.4, 0.02), 0.1, 0.13, HIDE, q[3] + 1, m, 7, null, HIDE[3])
			L.hound(b, Transform3D(Basis(), Vector3(0, 0.42, 0.04)), 0.72, HIDE, q[3] + 2)
			for e: float in [-1.0, 1.0]:
				K.beam(b, Vector3(e * 0.12, 0.34, 0), Vector3(e * 0.16, 0.2, 0.2), 0.06, HIDE, q[3] + 6))
	var p := Vector3(1.36, 0.2, 0.22)
	K.beam(b, p, p + Vector3(0.05, 0.85, 0), 0.045, L.GREY, 520)
	K.beam(b, p + Vector3(0.05, 0.85, -0.12), p + Vector3(0.05, 0.85, 0.12), 0.045, L.BRONZE, 521)
	for z: float in [-0.12, 0.0, 0.12]:
		K.cyl(b, p + Vector3(0.05, 0.85, z), p + Vector3(0.06, 1.12 if z == 0.0 else 1.05, z), 0.03, 0.005, L.BRONZE.slice(1), 522, null, 4)
