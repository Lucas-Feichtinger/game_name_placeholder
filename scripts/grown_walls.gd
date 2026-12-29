extends RefCounted
## The player's own fortifications, on purpose unlike the Spartans' brick fort (user, 2026-12-23: "they should have a
## different look than the neutral fort"). Greek: courses of pale cut stone, on top a white covered walk with loopholes under
## a roof of coral tiles, blue shutters, ochre cloth. Jade isles: rammed earth in stripes, a white parapet under green glazed
## tiles, red posts. City walls, gates, towers, the harbour tower and the fortified harbour are all put together from this.
## Use it with `const W := preload("res://scripts/grown_walls.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const E := preload("res://scripts/grown_east.gd")
const T := preload("res://scripts/grown_things.gd")
const Fort := preload("res://scripts/models/grown/spartan_fort.gd")
const S := PixelArt.Surf

const STONE := [Color("8f8672"), Color("aaa08a"), Color("c0b69e"), Color("d0c7af"), Color("ddd5bf")]
const OCHRE := [Color("8a5a20"), Color("b07a2a"), Color("cc9636"), Color("dfae4c"), Color("e6c06a")]
const THICK := 0.52
const HIGH := 1.05    # up to the walk
const TOP := 1.54     # ... and to the eaves of its roof
const LOW := -1.0
const HALF := 0.8     # half a tile


## A face of cut stone in courses, every second one set off by half a block.
static func stones(b: Models.Builder, f: Transform3D, w: float, y0: float, y1: float, salt: int, course := 0.3) -> void:
	var m := K.mass(-0.5, y1 + 0.3)
	var rows := maxi(1, roundi((y1 - y0) / course))
	for r in rows:
		var a := lerpf(y0, y1, float(r) / rows)
		var c := lerpf(y0, y1, float(r + 1) / rows)
		var n := maxi(1, roundi(w / 0.62))
		var off := 0.5 if r % 2 and n > 1 else 0.0
		for i in range(-1 if off else 0, n):
			var x0 := clampf((i + off) / n * w, 0.0, w)
			var x1 := clampf((i + 1 + off) / n * w, 0.0, w)
			if x1 - x0 > 0.02:
				var ramp: Array = P.WALL if K.rnd(i * 5 + r, salt + 91) < 0.12 else STONE  # here and there a darker block
				P.panel(b, f, x0, x1, a, c, 0.0, K.shade(ramp, m, (a + c) * 0.5, 0.0, salt + r * 7 + i * 3, 0.2), S.STONE)


static func body(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, east: bool, salt: int) -> void:
	if east:
		E.rammed(b, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, y0, (z0 + z1) * 0.5)), Vector3(x1 - x0, y1 - y0, z1 - z0), salt, 0.2)
		return
	for s: Array in P.sides(x0, x1, z0, z1):
		stones(b, s[0], s[1], y0, y1, salt)
		salt += 11
	P.face(b, [Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0)], P.SLAB[2], Vector3.UP, S.PLASTER)


static func loophole(b: Models.Builder, f: Transform3D, x: float, y: float) -> void:
	P.panel(b, f, x - 0.055, x + 0.055, y, y + 0.17, 0.012, K.HOLE)


## A foot of rough stones, moss on some (user, 2026-12-25: walls, gates and towers are next in the polishing).
static func foot(b: Models.Builder, f: Transform3D, w: float, east: bool, salt: int) -> void:
	var x := 0.0
	var i := 0
	while x < w - 0.05:
		var to := minf(w, x + 0.24 + 0.2 * K.rnd(i, salt))
		P.panel(b, f, x, to, -0.4, 0.13 + 0.09 * K.rnd(i, salt + 1), 0.035, T.TURF[1 + i % 2] if K.rnd(i, salt + 2) < 0.25 else (E.PLINTH if east else P.FIELD)[1 + i % 3], S.ROCK)
		x = to
		i += 1


## Stones that carry what juts out above, a row of them along a face.
static func corbels(b: Models.Builder, f: Transform3D, w: float, y: float, n: int, east: bool, salt: int) -> void:
	for i in n:
		K.block(b, Transform3D(f.basis, f * Vector3((i + 0.5) / n * w, y - 0.16, 0.05)), Vector3(0.12, 0.16, 0.12), E.LACQUER if east else STONE, salt + i)


## Ivy up a face from its foot.
static func ivy(b: Models.Builder, f: Transform3D, x: float, h: float, salt: int) -> void:
	for i in 16:  # leaves flat on the stones, fewer the higher up
		var t := pow(K.rnd(i, salt + 3), 1.4)
		var wide := 0.12 + 0.13 * K.rnd(i, salt + 5)
		var at := x + (K.rnd(i, salt) - 0.5) * 0.5 * (1.1 - t * 0.8)
		var y := t * h
		P.panel(b, f, at - wide * 0.5, at + wide * 0.5, y, y + 0.09 + 0.09 * K.rnd(i, salt + 7), 0.03 + 0.002 * i, P.GREEN[i % 3], S.GRASS)
	for i in 3:
		K.lump(b, f * Vector3(x + (i - 1) * 0.16, -0.03, 0.06), Vector3(0.11, 0.14, 0.1), P.GREEN, salt + 30 + i, null, 6, 2)


## A torch in an iron ring on a face.
static func torch(b: Models.Builder, f: Transform3D, x: float, y: float, east: bool, salt: int) -> void:
	if east:
		K.beam(b, f * Vector3(x, y + 0.2, 0), f * Vector3(x, y + 0.2, 0.2), 0.05, E.LACQUER, salt)
		E.lantern(b, f * Vector3(x, y + 0.2, 0.18), salt + 1)
		return
	K.beam(b, f * Vector3(x, y - 0.1, 0.02), f * Vector3(x, y + 0.14, 0.13), 0.055, K.WOOD, salt)
	K.lump(b, f * Vector3(x, y + 0.12, 0.14), Vector3(0.07, 0.17, 0.07), K.GLOW, salt + 1, null, 6, 3)


## A cloth hanging down a face, a sign of gold on it.
static func cloth(b: Models.Builder, f: Transform3D, x: float, y0: float, y1: float, w: float, east: bool, salt: int) -> void:
	var ramp: Array = E.SILK[2] + [E.GOLD[4]] if east else OCHRE
	P.panel(b, f, x - w * 0.5, x + w * 0.5, y0, y1, 0.04, ramp[1], S.PLASTER)
	P.panel(b, f, x - w * 0.5, x + w * 0.5, y0, y0 + 0.06, 0.046, E.LACQUER[2] if east else P.BLUE[2], S.PLASTER)
	K.beam(b, f * Vector3(x - w * 0.5 - 0.04, y1, 0.05), f * Vector3(x + w * 0.5 + 0.04, y1, 0.05), 0.05, K.WOOD, salt)
	K.face_round(b, f * Vector3(x, lerpf(y0, y1, 0.58), 0.05), f.basis.z, w * 0.27, E.LACQUER[2] if east else P.BLUE[2], salt + 1, 8)


## What sets one stretch apart from the next (Main.fort_look): 0 nothing, 1 a cloth, 2 ivy, 3 a shield and a torch.
static func dress(b: Models.Builder, f: Transform3D, w: float, look: int, high: float, east: bool, salt: int) -> void:
	match look:
		1: cloth(b, f, w * 0.5, high - 0.62, high - 0.06, 0.34, east, salt)
		2:
			ivy(b, f, w * 0.3, high * 0.85, salt)
			ivy(b, f, w * 0.78, high * 0.45, salt + 20)
		3:
			T.shield(b, f * Vector3(w * 0.5, high * 0.62, 0.03), f.basis.z, 0.19, E.LACQUER if east else P.BLUE, T.BRONZE[4], salt)
			torch(b, f, w * 0.16, high * 0.6, east, salt + 4)


## A stretch of wall from a to c, its middle line, with the covered walk on it. `ends`: its short sides are seen.
static func stretch(b: Models.Builder, a: Vector3, c: Vector3, east: bool, salt: int, high := HIGH, look := 0) -> void:
	var d := (c - a).normalized()
	var l := a.distance_to(c) * 0.5
	var t := THICK * 0.5
	var eave := high + TOP - HIGH
	P.turned(b, (a + c) * 0.5, atan2(-d.z, d.x), func() -> void:
		body(b, -l, l, -t, t, LOW, high, east, salt)
		var faces := P.sides(-l, l, -t, t)
		for k: int in [0, 1]:
			foot(b, faces[k][0], l * 2.0, east, salt + 31 + k * 7)
			if l > 0.5:
				corbels(b, faces[k][0], l * 2.0, high, 4, east, salt + 45 + k * 5)
				dress(b, faces[k][0], l * 2.0, look, high, east, salt + 200 + k * 40)
		var white: Array = E.LIME if east else P.WHITE
		Fort.box(b, Fort.at(Vector3(0, high, 0)), Vector3(l * 2.0, 0.07, THICK + 0.1), E.LACQUER if east else STONE, S.PLASTER, salt + 60, K.mass(high - 0.6, high + 0.1))
		var m := K.mass(high - 0.6, eave + 0.2)
		for s: Array in P.sides(-l, l, -t + 0.03, t - 0.03):
			P.wall(b, s[0], 0.0, s[1], high + 0.07, eave, m, salt + 61, white)
			if s[1] > THICK:
				var n := maxi(1, roundi(s[1] / 0.42))
				for i in n:
					loophole(b, s[0], (i + 0.5) / n * s[1], high + 0.13)
				P.panel(b, s[0], 0.0, s[1], eave - 0.1, eave - 0.03, 0.012, E.LACQUER[2] if east else P.BLUE[2], S.PLASTER)
		var ramp: Array = E.JADE if east else K.TILE
		var o := t + 0.09
		for z: float in [-o, o]:
			P.slope(b, Vector3(-l, eave - 0.05, z), Vector3(l, eave - 0.05, z), Vector3(-l, eave + 0.2, 0), Vector3(l, eave + 0.2, 0), 3, m, salt + 70 + int(z * 10), ramp)
		K.beam(b, Vector3(-l, eave + 0.2, 0), Vector3(l, eave + 0.2, 0), 0.07, E.RIDGE if east else ramp.slice(1), salt + 75, m)
		for x: float in [-l, l]:
			P.face(b, [Vector3(x, eave, t), Vector3(x, eave, -t), Vector3(x, eave + 0.17, 0)], white[2], Vector3(signf(x), 0, 0), S.PLASTER))


## The pier where walls meet or turn: a little broader and higher than the wall, under a small roof of its own.
static func pier(b: Models.Builder, at: Vector3, east: bool, salt: int, high := HIGH) -> void:
	P.turned(b, at, 0.0, func() -> void:
		var r := THICK * 0.5 + 0.07
		var eave := high + TOP - HIGH + 0.1
		body(b, -r, r, -r, r, LOW, high + 0.04, east, salt)
		for s: Array in P.sides(-r + 0.03, r - 0.03, -r + 0.03, r - 0.03):
			P.wall(b, s[0], 0.0, s[1], high + 0.04, eave, K.mass(high - 0.6, eave + 0.2), salt + 30, E.LIME if east else P.WHITE)
			loophole(b, s[0], s[1] * 0.5, high + 0.16)
		for s: Array in P.sides(-r, r, -r, r):
			foot(b, s[0], r * 2.0, east, salt + 35)
		K.lump(b, Vector3(0, eave + 0.28, 0), Vector3(0.06, 0.2, 0.06), OCHRE, salt + 39, null, 6, 2)
		cap(b, r, eave, 0.3, east, salt + 40))


## A roof with four sides over a square of half width r.
static func cap(b: Models.Builder, r: float, y: float, rise: float, east: bool, salt: int) -> void:
	if east:
		E.roof(b, Vector3(0, y, 0), Vector2(r + 0.2, r + 0.2), Vector2.ZERO, rise * 1.15, 1.45, 0.13, 0.07, E.JADE, S.TILES, salt, 3, 2)
	else:
		P.hip(b, -r, r, -r, r, y, rise, salt, 0.13, 3)


## A tower round `at`: a body as the walls, over it a white guard room with shutters and a roof.
static func tower(b: Models.Builder, at: Vector3, r: float, high: float, east: bool, salt: int, low := LOW) -> void:
	P.turned(b, at, 0.0, func() -> void:
		body(b, -r, r, -r, r, low, high, east, salt)
		for s: Array in P.sides(-r, r, -r, r):
			for y: float in [0.62, high - 0.5]:
				loophole(b, s[0], s[1] * 0.5, y)
			foot(b, s[0], r * 2.0, east, salt + 33)
			corbels(b, s[0], r * 2.0, high, 5 if r > 0.6 else 4, east, salt + 36)
			if not east:  # dressed stones up the corners
				for i in int((high - 0.3) / 0.3):
					var wide := 0.24 if i % 2 else 0.15
					for x: float in [0.0, r * 2.0 - wide]:
						P.panel(b, s[0], x, x + wide, 0.2 + i * 0.3, 0.47 + i * 0.3, 0.016, STONE[4 if i % 2 else 3], S.PLASTER)
		Fort.box(b, Fort.at(Vector3(0, high, 0)), Vector3(r * 2 + 0.2, 0.1, r * 2 + 0.2), E.LACQUER if east else K.WOOD, S.BOARDS, salt + 50, K.mass(high - 0.6, high + 0.2))
		var eave := high + 0.78
		var q := r + 0.05
		if east:  # an open guard room: a low parapet, red posts
			for s: Array in P.sides(-q, q, -q, q):
				P.wall(b, s[0], 0.0, s[1], high + 0.1, high + 0.36, K.mass(high - 0.4, eave), salt + 52, E.LIME)
			P.face(b, [Vector3(-q, high + 0.11, q), Vector3(q, high + 0.11, q), Vector3(q, high + 0.11, -q), Vector3(-q, high + 0.11, -q)], K.WOOD[1], Vector3.UP, S.PLANKS)
			for x: float in [-q + 0.06, q - 0.06]:
				for z: float in [-q + 0.06, q - 0.06]:
					E.post(b, Vector3(x, high + 0.1, z), eave - high - 0.1, salt + 53, 0.1)
			K.lump(b, Vector3(0, high + 0.12, 0), Vector3(0.16, 0.34, 0.16), E.LACQUER, salt + 54)
		else:
			var m := K.mass(high - 0.5, eave + 0.2)
			for s: Array in P.sides(-q, q, -q, q):
				P.wall(b, s[0], 0.0, s[1], high + 0.1, eave, m, salt + 52)
				P.panel(b, s[0], 0.0, s[1], eave - 0.13, eave - 0.05, 0.015, P.BLUE[2], S.PLASTER)
				for x: float in [0.28, 0.72] if r > 0.5 else [0.5]:
					P.window(b, s[0], s[1] * x, high + 0.24, 0.2, 0.3, true, salt + int(x * 9))
		var rise := 0.62 if r > 0.5 else 0.45
		cap(b, q, eave, rise, east, salt + 60)
		K.cyl(b, Vector3(0, eave + rise - 0.02, 0), Vector3(0, eave + rise + 0.24, 0), 0.075, 0.03, OCHRE, salt + 90, null, 7, null, OCHRE[4]))


## A long cloth on a pole.
static func flag(b: Models.Builder, foot: Vector3, h: float, east: bool, salt: int) -> void:
	if east:
		E.banner(b, foot, h, E.SILK[2], salt)
		return
	K.beam(b, foot, foot + Vector3(0, h, 0), 0.06, K.WOOD, salt, K.mass(foot.y - 0.4, foot.y + h))
	K.lump(b, foot + Vector3(0, h, 0), Vector3(0.06, 0.09, 0.06), OCHRE, salt + 1, null, 6, 2)
	for i in 4:
		for n: float in [1.0, -1.0]:
			var q := []
			for c: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
				var t: float = c[0] / 4.0
				q.append(foot + Vector3(t * 0.7, h - 0.05 - c[1] * lerpf(0.4, 0.3, t) - t * 0.05, sin(t * 5.0 + salt) * 0.07 + n * 0.01))
			P.face(b, q, OCHRE[[3, 2, 4, 3][i]], Vector3(0, 0.2, n), S.PLASTER)
