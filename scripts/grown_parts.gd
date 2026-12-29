extends RefCounted
## The parts all the new buildings share (user, 2026-12-22: "done same as the new harbour"): walls of pale plaster, arches,
## windows, tile and straw roofs, timber decks, crates, jars, rope. Made of GrownKit's pieces; first drawn for the harbour.
## Walls hang on a frame (Transform3D): x along the wall, y up, z out of it. Buildings face the front, +z.

const K := preload("res://scripts/grown_kit.gd")

const WHITE := [Color("a08e78"), Color("c4b192"), Color("dccaa8"), Color("e7d8b9"), Color("eadfc6")]  # lime plaster
const BRICK := [Color("7a382c"), Color("94452f"), Color("a9523a"), Color("b86044"), Color("c26c4e")]
const SLAB := [Color("b3a588"), Color("beb092"), Color("c4b698"), Color("cabda0"), Color("cfc3a7")]   # the quay's floor: close to the earth round it, the first for the joints
const DECK := [Color("463833"), Color("5a483c"), Color("6f5b49"), Color("7f6a54"), Color("8e7860")]   # planks gone grey in salt and sun
const BOX := [Color("6b4a30"), Color("8a6540"), Color("b08a55"), Color("c49d66"), Color("d3b07a")]    # crates: paler than what they stand on
const ROPE := [Color("7d6440"), Color("967a4e"), Color("b0925e"), Color("c2a56e"), Color("d0b680")]   # hemp
const NET := [Color("4c5a5c"), Color("5f7070"), Color("748684"), Color("889a96"), Color("9cada6")]  # tarred nets, bleached grey-green
const WALL := [Color("7d7160"), Color("8f826d"), Color("a0937b"), Color("b0a288"), Color("c2b496")]
const OCHRE := [Color("9a5a38"), Color("b87648"), Color("ca8a58"), Color("d59a68"), Color("deaa7c")]
const BLUE := [Color("2c4766"), Color("38597e"), Color("477098"), Color("5a86ab"), Color("7a9fbd")]
const FIELD := [Color("776a58"), Color("8f806a"), Color("a5957b"), Color("b8a88c"), Color("c9ba9e")]  # field stones


## A flat face of four (or three) corners in order round it, turned to look along `n` whichever way they were given.
static func face(b: Models.Builder, p: Array, col: Color, n: Vector3, surf := -1) -> void:
	if ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).dot(n) < 0.0:
		p = p.duplicate()
		p.reverse()
	K.piece(b, p, col, n + Vector3(0, 0.3 if n.y < 0.5 else 0.0, 0), surf)


## An upright piece of wall on a frame: x along the wall, y up, z out of it.
static func panel(b: Models.Builder, f: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float, col: Color, surf := -1) -> void:
	face(b, [f * Vector3(x0, y0, z), f * Vector3(x1, y0, z), f * Vector3(x1, y1, z), f * Vector3(x0, y1, z)], col, f.basis.z, surf)


## A plastered wall in a few large patches of slightly different tone.
static func wall(b: Models.Builder, f: Transform3D, x0: float, x1: float, y0: float, y1: float, m: K.Mass, salt: int, ramp := WHITE) -> void:
	var nx := maxi(1, roundi((x1 - x0) / 0.8))
	for i in nx:
		var xa := lerpf(x0, x1, float(i) / nx)
		var xb := lerpf(x0, x1, float(i + 1) / nx)
		panel(b, f, xa, xb, y0, y1, 0.0, K.shade(ramp, m, (y0 + y1) * 0.5, 0.0, salt + i, 0.12), PixelArt.Surf.PLASTER)


## A round arch between two posts: the wall above it cut out, a brick band round it. r: half the opening.
static func arch(b: Models.Builder, f: Transform3D, x: float, r: float, half: float, spring: float, top: float, m: K.Mass, salt: int) -> void:
	var n := 6
	var white := K.shade(WHITE, m, (spring + top) * 0.5, 0.0, salt, 0.12)
	for i in n:
		var a0 := PI - PI * i / n
		var a1 := PI - PI * (i + 1) / n
		var p0 := Vector3(x + cos(a0) * r, spring + sin(a0) * r, 0)
		var p1 := Vector3(x + cos(a1) * r, spring + sin(a1) * r, 0)
		var q0 := Vector3(x - half if i == 0 else p0.x, top, 0)
		var q1 := Vector3(x + half if i == n - 1 else p1.x, top, 0)
		face(b, [f * p0, f * p1, f * q1, f * q0], white, f.basis.z, PixelArt.Surf.PLASTER)
		# the band of brick, a little proud of the wall, and the shaded inside of the arch
		var o0 := Vector3(x + cos(a0) * (r + 0.09), spring + sin(a0) * (r + 0.09), 0.02)
		var o1 := Vector3(x + cos(a1) * (r + 0.09), spring + sin(a1) * (r + 0.09), 0.02)
		face(b, [f * (p0 + Vector3(0, 0, 0.02)), f * (p1 + Vector3(0, 0, 0.02)), f * o1, f * o0], BRICK[2 + (i + salt) % 2], f.basis.z, PixelArt.Surf.PLASTER)
	for s in [-1.0, 1.0]:  # the wall beside the spring of the arch, down to the posts
		if half > r + 0.001:
			face(b, [f * Vector3(x + s * r, spring, 0), f * Vector3(x + s * half, spring, 0), f * Vector3(x + s * half, top, 0)], white, f.basis.z, PixelArt.Surf.PLASTER)


## A tall window: dark inside, a brick arch over it, a pale sill, wooden shutters folded back.
static func window(b: Models.Builder, f: Transform3D, x: float, y: float, w: float, h: float, shutters: bool, salt: int) -> void:
	panel(b, f, x - w * 0.5, x + w * 0.5, y, y + h, 0.012, K.HOLE)
	panel(b, f, x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y + h, y + h + 0.09, 0.03, BRICK[3], PixelArt.Surf.PLASTER)
	panel(b, f, x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y - 0.06, y, 0.03, WHITE[4], PixelArt.Surf.PLASTER)
	if shutters:
		for s in [-1.0, 1.0]:
			panel(b, f, x + s * (w * 0.5 + 0.02), x + s * (w * 0.5 + 0.15), y, y + h, 0.03, K.WOOD[1 + (salt % 2)])
			panel(b, f, x + s * (w * 0.5 + 0.02), x + s * (w * 0.5 + 0.15), y + h * 0.42, y + h * 0.42 + 0.05, 0.04, K.WOOD[3])  # the batten
	if w > 0.19 and h > 0.27:  # a bar across the dark, a light rim where the wall is thick
		panel(b, f, x - 0.023, x + 0.023, y, y + h, 0.018, K.WOOD[1])
		panel(b, f, x + w * 0.5 - 0.045, x + w * 0.5, y, y + h, 0.016, WHITE[0], PixelArt.Surf.PLASTER)


## One slope of a tile roof, in rows from the eaves (e0 to e1) up to the ridge (r0 to r1), each row its own tone.
static func slope(b: Models.Builder, e0: Vector3, e1: Vector3, r0: Vector3, r1: Vector3, rows: int, m: K.Mass, salt: int, tiles := K.TILE) -> void:
	var n := (e1 - e0).cross(r0 - e0 if r0.distance_to(e0) > 0.01 else r1 - e0).normalized()
	if n.y < 0.0:
		n = -n
	for k in rows:
		var t0 := float(k) / rows
		var t1 := float(k + 1) / rows
		var q := [e0.lerp(r0, t0), e1.lerp(r1, t0), e1.lerp(r1, t1), e0.lerp(r0, t1)]
		if (q[2] as Vector3).distance_to(q[3]) < 0.01:
			q = [q[0], q[1], q[2]]
		face(b, q, K.shade(tiles, m, lerpf(e0.y, r0.y, (t0 + t1) * 0.5), n.y, salt + k * 3, 0.24), n)
	var drop := Vector3(0, 0.07, 0)  # the edge of the eaves
	var out := Vector3(n.x, 0, n.z).normalized()
	face(b, [e0, e1, e1 - drop, e0 - drop], tiles[0], out)
	_mended(b, e0, e1, r0, r1, rows, n, out, salt, tiles)


## What keeps a roof from being one flat red sheet (user, 2026-12-24: "yes work on that polishing"): tiles that were put
## in later and have another tone, always whole ones of a row, and round tile ends along the eaves; straw has patches only.
static func _mended(b: Models.Builder, e0: Vector3, e1: Vector3, r0: Vector3, r1: Vector3, rows: int, n: Vector3, out: Vector3, salt: int, tiles: Array) -> void:
	var long := e0.distance_to(e1)
	var clay: bool = tiles == K.TILE
	if long < 0.7 or rows < 3:
		return
	var wide := 0.15 if clay else 0.26
	for i in clampi(roundi(long * 1.7), 2, 5):
		var row := int(K.rnd(i, salt + 31) * rows * 0.99)
		var t0 := float(row) / rows
		var t1 := float(row + 1) / rows
		var span := e0.lerp(r0, t1).distance_to(e1.lerp(r1, t1))  # a hipped roof gets narrower
		if span < 0.6:
			continue
		var x := (long - span) * 0.5 + 0.12 + K.rnd(i, salt + 33) * (span - 0.24 - wide)
		var up := n * 0.014
		var side := (e1 - e0) / long
		var rise := (r0.lerp(r1, 0.5) - e0.lerp(e1, 0.5))
		face(b, [e0 + side * x + rise * t0 + up, e0 + side * (x + wide) + rise * t0 + up, e0 + side * (x + wide) + rise * t1 + up, e0 + side * x + rise * t1 + up],
			tiles[[1, 4, 1][i % 3]] if clay else tiles[[1, 4][i % 2]], n)
	if clay:
		var k := maxi(3, roundi(long / 0.24))
		for i in k:
			var at := e0.lerp(e1, (i + 0.5) / k) + out * 0.012
			var s := (e1 - e0) / long * 0.062
			face(b, [at - s + Vector3(0, 0.012, 0), at + s + Vector3(0, 0.012, 0), at + s - Vector3(0, 0.085, 0), at - s - Vector3(0, 0.085, 0)], tiles[3], out)


## A chimney: a plastered shaft, a collar of brick, a dark mouth.
static func chimney(b: Models.Builder, at: Vector3, h: float, salt: int, ramp := WHITE) -> void:
	var m := K.mass(at.y - 0.5, at.y + h + 0.3)
	K.block(b, Transform3D(Basis(), at), Vector3(0.22, h, 0.22), ramp, salt, m)
	K.block(b, Transform3D(Basis(), at + Vector3(0, h - 0.13, 0)), Vector3(0.27, 0.06, 0.27), BRICK, salt + 1, m)
	for q: Array in [[0.0, 0.1, 0.24, 0.05], [0.0, -0.1, 0.24, 0.05], [0.1, 0.0, 0.05, 0.16], [-0.1, 0.0, 0.05, 0.16]]:  # its rim
		K.block(b, Transform3D(Basis(), at + Vector3(q[0], h, q[1])), Vector3(q[2], 0.06, q[3]), ramp, salt + 2, m, 0.05)
	face(b, [at + Vector3(-0.08, h + 0.012, -0.08), at + Vector3(0.08, h + 0.012, -0.08), at + Vector3(0.08, h + 0.012, 0.08), at + Vector3(-0.08, h + 0.012, 0.08)], K.HOLE, Vector3.UP)


## A box of flowers under a window of width w whose sill is at y.
static func sill(b: Models.Builder, f: Transform3D, x: float, y: float, w: float, salt: int) -> void:
	K.block(b, Transform3D(f.basis, f * Vector3(x, y - 0.13, 0.08)), Vector3(w + 0.1, 0.1, 0.13), K.WOOD, salt)
	for i in 2:
		K.lump(b, f * Vector3(x + (i - 0.5) * w * 0.55, y - 0.05, 0.09), Vector3(w * 0.36, 0.13, 0.08), GREEN if i == salt % 2 else FLOWER, salt + 2 + i, null, 6, 2)


## A crate of old boards, darker battens round its middle and over its lid.
static func crate(b: Models.Builder, at: Vector3, s: float, yaw: float, salt: int) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var m := K.mass(at.y - s * 0.4, at.y + s * 1.1)
	K.block(b, xf, Vector3(s, s, s), BOX, salt, m, 0.2)
	for y: float in [0.0, s - 0.07]:
		K.block(b, xf.translated_local(Vector3(0, y, 0)), Vector3(s + 0.03, 0.07, s + 0.03), K.WOOD.slice(1, 4), salt + 1, m)
	K.block(b, xf.translated_local(Vector3(0, s, 0)), Vector3(0.07, 0.015, s + 0.03), K.WOOD.slice(1, 4), salt + 2, m)


static func barrel(b: Models.Builder, at: Vector3, salt: int) -> void:
	var m := K.mass(at.y - 0.1, at.y + 0.5)
	K.cyl(b, at, at + Vector3(0, 0.22, 0), 0.14, 0.18, K.WOOD, salt, m, 8, null, null, 0.3)
	K.cyl(b, at + Vector3(0, 0.22, 0), at + Vector3(0, 0.44, 0), 0.18, 0.14, K.WOOD, salt + 1, m, 8, null, K.WOOD[3], 0.3)
	for y in [0.07, 0.33]:
		K.cyl(b, at + Vector3(0, y, 0), at + Vector3(0, y + 0.05, 0), 0.175, 0.175, K.METAL, salt + 3, m, 8)


## An amphora along `up`: a narrow foot, a round belly, the neck.
static func amphora(b: Models.Builder, at: Vector3, up: Vector3, salt: int) -> void:
	var m := K.mass(at.y - 0.1, at.y + 0.6)
	var p := [[0.0, 0.04], [0.22, 0.13], [0.4, 0.11], [0.5, 0.05], [0.6, 0.065]]
	for k in p.size() - 1:
		K.cyl(b, at + up * p[k][0], at + up * p[k + 1][0], p[k][1], p[k + 1][1], K.CLAY, salt + k, m, 6, null, K.HOLE if k == p.size() - 2 else null)


## A rope between two points, hanging through by `sag`.
static func rope(b: Models.Builder, from: Vector3, to: Vector3, sag: float, salt: int, parts := 4) -> void:
	var last := from
	for i in parts:
		var t := float(i + 1) / parts
		var p := from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		K.beam(b, last, p, 0.06, ROPE, salt, K.mass(minf(from.y, to.y) - sag - 0.5, maxf(from.y, to.y) + 0.1))
		last = p


## A coil of thick rope lying flat, its hollow dark.
static func coil(b: Models.Builder, at: Vector3, r: float, salt: int) -> void:
	K.cyl(b, at, at + Vector3(0, 0.07, 0), r, r, ROPE, salt, K.mass(at.y - 0.1, at.y + 0.2), 9, null, ROPE[2])
	K.cyl(b, at + Vector3(0, 0.07, 0), at + Vector3(0, 0.13, 0), r * 0.8, r * 0.8, ROPE, salt + 1, K.mass(at.y - 0.1, at.y + 0.2), 9, null, ROPE[4])
	K.face_round(b, at + Vector3(0, 0.135, 0), Vector3.UP, r * 0.4, K.EARTH[1], salt + 2, 6)


static func column(b: Models.Builder, at: Vector3, h: float, salt: int) -> void:
	var m := K.mass(-0.6, h)
	K.block(b, Transform3D(Basis(), at), Vector3(0.24, 0.09, 0.24), WHITE, salt, K.mass(-0.2, 0.3), 0.1)
	K.cyl(b, at + Vector3(0, 0.09, 0), at + Vector3(0, h - 0.08, 0), 0.095, 0.08, WHITE, salt + 1, m, 8, null, null, 0.08)
	K.block(b, Transform3D(Basis(), at + Vector3(0, h - 0.1, 0)), Vector3(0.24, 0.1, 0.24), WHITE, salt + 2, K.mass(-0.6, h), 0.1)


# --- whole masses ------------------------------------------------------------------------

## The four sides of a box as frames for walls: [front, back, left, right], each [frame, how long it is].
static func sides(x0: float, x1: float, z0: float, z1: float) -> Array:
	return [[Transform3D(Basis(), Vector3(x0, 0, z1)), x1 - x0], [Transform3D(Basis(Vector3.UP, PI), Vector3(x1, 0, z0)), x1 - x0],
		[Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(x0, 0, z0)), z1 - z0], [Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x1, 0, z1)), z1 - z0]]


## Four walls from y0 to y1 in patches of `ramp`; with a foot of stone if they start on the ground. Goes a little into
## the ground, for slopes.
static func room(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, m: K.Mass, salt: int, ramp := WHITE, foot := 0.2) -> Array:
	var all := sides(x0, x1, z0, z1)
	for k in 4:
		wall(b, all[k][0], 0.0, all[k][1], y0 - (0.3 if y0 < 0.01 else 0.0), y1, m, salt + k * 5, ramp)
		if foot > 0.0:
			panel(b, all[k][0], -0.02, all[k][1] + 0.02, y0 - 0.3, y0 + foot, 0.03, FIELD[1 + k % 2], PixelArt.Surf.ROCK)
	if y1 - y0 > 0.55 and ramp in [WHITE, OCHRE, K.PLASTER] and (foot > 0.0 or y0 > 0.01):  # not the smooth houses of the rich
		worn(b, all, y0 + foot, y1, m, salt, ramp, y0 < 0.01)
	return all


## What a plastered wall has to show besides its windows (user, 2026-12-23: "adding a bit more detail to walls, for example
## the warehouse has a boring wall"): corners of dressed stone, long and short in turn, a course under the eaves, damp
## over the foot, and here and there the plaster gone from the stones or bricks. All of it flat on the wall, under the windows.
static func worn(b: Models.Builder, all: Array, y0: float, y1: float, m: K.Mass, salt: int, ramp: Array, damp := true) -> void:
	for k in 4:
		var f: Transform3D = all[k][0]
		var w: float = all[k][1]
		panel(b, f, -0.02, w + 0.02, y1 - 0.09, y1 - 0.035, 0.02, ramp[1], PixelArt.Surf.PLASTER)  # not to the top: it would show through the roof
		if w < 0.7:
			continue
		if damp:
			var from := 0.0
			for i in 3:  # its edge goes up and down
				var to := w * (i + 0.8 + 0.4 * K.rnd(i, salt + k)) / 3.0 if i < 2 else w
				panel(b, f, from, to, y0, y0 + 0.05 + 0.1 * K.rnd(i, salt + k + 9), 0.006, ramp[1].lerp(ramp[2], 0.4), PixelArt.Surf.PLASTER)
				from = to
		var n := maxi(2, roundi((y1 - 0.09 - y0) / 0.17))
		for i in n:
			for end: int in 2:
				var long := 0.2 if (i + k + end) % 2 else 0.12
				var a := lerpf(y0, y1 - 0.09, float(i) / n)
				var c := lerpf(y0, y1 - 0.09, (i + 1.0) / n) - 0.02
				panel(b, f, 0.0 if end == 0 else w - long, long if end == 0 else w, a, c, 0.014, FIELD[3 + (i + k + end) % 2], PixelArt.Surf.PLASTER)
		if K.rnd(k, salt + 17) < 0.8:
			var brick := K.rnd(k, salt + 19) < 0.5
			var x := lerpf(0.36, w - 0.36, K.rnd(k, salt + 21))
			var y := y0 + 0.13 if K.rnd(k, salt + 23) < 0.5 else y1 - 0.24
			var size := 0.17 + 0.09 * K.rnd(k, salt + 25)
			var rim := []
			for i in 7:
				var a := i * TAU / 7.0
				var r := size * (0.7 + 0.5 * K.rnd(i, salt + k * 11))
				rim.append(f * Vector3(clampf(x + cos(a) * r * 1.35, 0.22, w - 0.22), clampf(y + sin(a) * r * 0.75, y0, y1 - 0.09), 0.009))
			for i in range(1, 6):
				face(b, [rim[0], rim[i], rim[i + 1]], BRICK[2] if brick else FIELD[1], f.basis.z, PixelArt.Surf.BRICK if brick else PixelArt.Surf.ROCK)
	var _unused := m


## A gable roof over a box. along: "x" or "z", the way its ridge runs. Fills the gables with `ramp`, tiles over them,
## boards along the slanting edges, a ridge.
static func gable(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, rise: float, along: String, salt: int, ramp := WHITE, tiles := K.TILE, over := 0.13, rows := 4) -> void:
	var m := K.mass(y - 0.4, y + rise + 0.2)
	var drop := over * rise / ((z1 - z0) * 0.5 if along == "x" else (x1 - x0) * 0.5)
	var e := y - drop + 0.035  # a finger over the walls, or their tops show through
	var t := y + rise + 0.035
	if along == "x":
		var zm := (z0 + z1) * 0.5
		for s in [-1.0, 1.0]:
			var x := x1 if s > 0 else x0
			face(b, [Vector3(x, y, z0), Vector3(x, y, z1), Vector3(x, y + rise, zm)], K.shade(ramp, m, y + rise * 0.4, 0.0, salt, 0.1), Vector3(s, 0, 0), PixelArt.Surf.PLASTER)
			slope(b, Vector3(x0 - over, e, z1 + over if s > 0 else z0 - over), Vector3(x1 + over, e, z1 + over if s > 0 else z0 - over), Vector3(x0 - over, t, zm), Vector3(x1 + over, t, zm), rows, m, salt + 7, tiles)
			for zz: float in [z0 - over, z1 + over]:
				K.beam(b, Vector3(x + s * over, e - 0.03, zz), Vector3(x + s * over, t - 0.03, zm), 0.06, K.WOOD, salt + 3, m)
		K.beam(b, Vector3(x0 - over, t, zm), Vector3(x1 + over, t, zm), 0.09, tiles.slice(1), salt + 4, K.mass(t - 0.6, t + 0.1))
	else:
		var xm := (x0 + x1) * 0.5
		for s in [-1.0, 1.0]:
			var z := z1 if s > 0 else z0
			face(b, [Vector3(x0, y, z), Vector3(x1, y, z), Vector3(xm, y + rise, z)], K.shade(ramp, m, y + rise * 0.4, 0.0, salt, 0.1), Vector3(0, 0, s), PixelArt.Surf.PLASTER)
			slope(b, Vector3(x1 + over if s > 0 else x0 - over, e, z0 - over), Vector3(x1 + over if s > 0 else x0 - over, e, z1 + over), Vector3(xm, t, z0 - over), Vector3(xm, t, z1 + over), rows, m, salt + 7, tiles)
			for xx: float in [x0 - over, x1 + over]:
				K.beam(b, Vector3(xx, e - 0.03, z + s * over), Vector3(xm, t - 0.03, z + s * over), 0.06, K.WOOD, salt + 3, m)
		K.beam(b, Vector3(xm, t, z0 - over), Vector3(xm, t, z1 + over), 0.09, tiles.slice(1), salt + 4, K.mass(t - 0.6, t + 0.1))


## A single slope down to the front, from height `high` at z0 to `low` at z1: a porch, a shed. Dark underneath.
static func lean(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, high: float, low: float, salt: int, tiles := K.TILE, rows := 3) -> void:
	slope(b, Vector3(x0, low, z1), Vector3(x1, low, z1), Vector3(x0, high, z0), Vector3(x1, high, z0), rows, K.mass(low - 0.4, high + 0.2), salt, tiles)
	face(b, [Vector3(x0, low - 0.07, z1), Vector3(x1, low - 0.07, z1), Vector3(x1, high - 0.07, z0), Vector3(x0, high - 0.07, z0)], K.WOOD[0], Vector3.DOWN)
	for s in [-1.0, 1.0]:
		var x := x1 if s > 0 else x0
		face(b, [Vector3(x, low - 0.08, z1), Vector3(x, low, z1), Vector3(x, high, z0), Vector3(x, high - 0.08, z0)], tiles[0], Vector3(s, 0, 0))


## A door: dark opening or a leaf of boards in `ramp`, a wooden frame.
static func door(b: Models.Builder, f: Transform3D, x: float, w: float, h: float, salt: int, ramp := K.WOOD, open := false, y := 0.0) -> void:
	var m := K.mass(y - 0.5, y + h + 0.2)
	panel(b, f, x - w * 0.5, x + w * 0.5, y, y + h, 0.045, K.HOLE if open else ramp[2], PixelArt.Surf.BOARDS if not open else -1)
	for s in [-1.0, 1.0]:
		K.beam(b, f * Vector3(x + s * (w * 0.5 + 0.03), y, 0.04), f * Vector3(x + s * (w * 0.5 + 0.03), y + h, 0.04), 0.07, K.WOOD, salt, m)
	if not open:  # two bands, a ring; and a worn step before it
		for t: float in [0.2, 0.74]:
			panel(b, f, x - w * 0.5, x + w * 0.5, y + h * t, y + h * t + 0.05, 0.055, ramp[0])
		panel(b, f, x + w * 0.24, x + w * 0.24 + 0.05, y + h * 0.46, y + h * 0.46 + 0.07, 0.06, OCHRE[4])
	if y < 0.01:
		K.block(b, Transform3D(f.basis, f * Vector3(x, -0.06, 0.13)), Vector3(w + 0.16, 0.11, 0.22), SLAB, salt + 3)
	K.beam(b, f * Vector3(x - w * 0.5 - 0.08, y + h + 0.03, 0.05), f * Vector3(x + w * 0.5 + 0.08, y + h + 0.03, 0.05), 0.09, K.WOOD, salt + 1, m)


## Builds a part round the origin, then turns it by yaw (its front, +z, swings toward +x) and moves it to `at`.
static func turned(b: Models.Builder, at: Vector3, yaw: float, part: Callable) -> void:
	var first := b.verts.size()
	part.call()
	var turn := Basis(Vector3.UP, yaw)
	for i in range(first, b.verts.size()):
		b.verts[i] = turn * b.verts[i] + at
		b.normals[i] = turn * b.normals[i]


# --- things ------------------------------------------------------------------------------

## A big storage jar (pithos), standing or sunk in the ground by `sunk`, with a lid or its dark mouth open.
static func pithos(b: Models.Builder, at: Vector3, s: float, sunk: float, lid: bool, salt: int) -> void:
	var m := K.mass(at.y - 0.2, at.y + 0.75 * s)
	var o := at - Vector3(0, sunk, 0)
	var p := [[0.0, 0.1], [0.3, 0.26], [0.52, 0.25], [0.66, 0.15], [0.74, 0.18]]
	for k in p.size() - 1:
		K.cyl(b, o + Vector3(0, p[k][0] * s, 0), o + Vector3(0, p[k + 1][0] * s, 0), p[k][1] * s, p[k + 1][1] * s, K.CLAY, salt + k, m, 8, null, K.HOLE if k == p.size() - 2 and not lid else null)
	if lid:
		K.drum(b, o + Vector3(0, 0.74 * s, 0), 0.2 * s, 0.18 * s, 0.05, K.WOOD, salt + 9, K.WOOD[3], 8)


## A ladder leaning from its foot to its head.
static func ladder(b: Models.Builder, foot: Vector3, head: Vector3, salt: int, rungs := 5) -> void:
	var side := (head - foot).cross(Vector3.UP).normalized() * 0.13
	var m := K.mass(foot.y - 0.4, head.y)
	for s in [-1.0, 1.0]:
		K.beam(b, foot + side * s, head + side * s, 0.055, K.WOOD, salt, m)
	for i in rungs:
		var p := foot.lerp(head, (i + 0.7) / (rungs + 0.3))
		K.beam(b, p - side, p + side, 0.045, K.WOOD, salt + 1, m)


## Steps up along `dir` from the ground to height h, solid under them.
static func stairs(b: Models.Builder, foot: Vector3, dir: Vector3, run: float, h: float, wide: float, n: int, salt: int, ramp := FIELD) -> void:
	for i in n:
		var c := foot + dir * run * (i + 0.5) / n
		var y := h * (i + 1) / n
		K.block(b, Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), c), Vector3(wide, y, run / n + 0.005), ramp, salt + i, K.mass(-0.3, h + 0.2), 0.12)


## A two-wheeled cart, its shafts to the front on the ground, sacks or straw on it.
static func cart(b: Models.Builder, salt: int, straw := false) -> void:
	var m := K.mass(-0.1, 0.6)
	K.block(b, Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.26, 0)), Vector3(0.5, 0.07, 0.8), K.WOOD, salt, m)
	for s in [-1.0, 1.0]:
		K.block(b, Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(s * 0.24, 0.32, 0)), Vector3(0.05, 0.14, 0.8), K.WOOD, salt + 1, m)
		K.cyl(b, Vector3(s * 0.3, 0.24, -0.06), Vector3(s * 0.36, 0.24, -0.06), 0.24, 0.24, K.BARK, salt + 2, m, 9, K.WOOD[3], K.WOOD[3])
		K.beam(b, Vector3(s * 0.2, 0.24, 0.36), Vector3(s * 0.15, 0.04, 0.95), 0.055, K.WOOD, salt + 3, m)
	if straw:
		K.lump(b, Vector3(0, 0.32, -0.02), Vector3(0.24, 0.26, 0.38), K.GRAIN, salt + 4)
	else:
		for i in 3:
			K.lump(b, Vector3(-0.08 + 0.15 * (i % 2), 0.32, -0.22 + i * 0.2), Vector3(0.15, 0.18, 0.13), K.SACK, salt + 5 + i, null, 6, 2)


## A wall of field stones with a pale coping, from one point to another.
static func yard_wall(b: Models.Builder, from: Vector3, to: Vector3, h: float, salt: int) -> void:
	var d := (to - from).normalized()
	var n := maxi(1, roundi(from.distance_to(to) / 0.7))
	for i in n:
		var p := from.lerp(to, (i + 0.5) / n)
		var l := from.distance_to(to) / n
		var hh := h * (0.94 + K.rnd(i, salt) * 0.12)
		K.block(b, Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), p - Vector3(0, 0.2, 0)), Vector3(l + 0.005, hh + 0.2, 0.17), FIELD, salt + i * 3, K.mass(-0.3, h * 1.3), 0.25)
		K.block(b, Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), p + Vector3(0, hh, 0)), Vector3(l + 0.005, 0.05, 0.22), WHITE, salt + i * 3 + 1, K.mass(-0.4, h * 1.5), 0.1)


## A timber deck over the water on piles: planks across x, dark between them, a beam along each edge.
static func deck(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, salt: int, piles: Array) -> void:
	var m := K.mass(y - 0.7, y + 0.35)
	var n := maxi(2, roundi((z1 - z0) / 0.15))
	for i in n:
		var a := lerpf(z0, z1, float(i) / n) + 0.008
		var c := lerpf(z0, z1, float(i + 1) / n) - 0.008
		var l := x0 - K.rnd(i, salt) * 0.05
		var r := x1 + K.rnd(i, salt + 1) * 0.05
		face(b, [Vector3(l, y, a), Vector3(r, y, a), Vector3(r, y, c), Vector3(l, y, c)], DECK[[2, 3, 2, 3, 3, 4, 2][int(K.rnd(i, salt + 2) * 6.99)]], Vector3.UP)
	face(b, [Vector3(x0, y - 0.012, z0), Vector3(x1, y - 0.012, z0), Vector3(x1, y - 0.012, z1), Vector3(x0, y - 0.012, z1)], DECK[1], Vector3.UP)
	face(b, [Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y - 0.07, z1), Vector3(x0, y - 0.07, z1)], DECK[1], Vector3.BACK)
	for x: float in [x0 + 0.05, x1 - 0.05]:
		K.beam(b, Vector3(x, y - 0.18, z0), Vector3(x, y - 0.18, z1 - 0.03), 0.13, K.BARK, salt + 4, m)
	K.beam(b, Vector3(x0 + 0.02, y - 0.17, z1 - 0.06), Vector3(x1 - 0.02, y - 0.17, z1 - 0.06), 0.12, K.BARK, salt + 5, m)
	for i in piles.size():  # [x, z, how high above the deck]
		var at := Vector3(piles[i][0], y, piles[i][1])
		var tall: float = piles[i][2]
		K.cyl(b, at - Vector3(0, 1.6, 0), at + Vector3(0, tall, 0), 0.1, 0.09, K.BARK, salt + 10 + i, m, 7, null, K.WOOD[4], 0.3)
		if tall > 0.25:
			K.cyl(b, at + Vector3(0, tall - 0.2, 0), at + Vector3(0, tall - 0.08, 0), 0.125, 0.125, ROPE, salt + 20 + i, K.mass(y - 0.3, y + 0.6), 7, ROPE[1], ROPE[3])


## A net hanging from a rail, facing the front: light and dark meshes in turn, red corks along the top.
static func net(b: Models.Builder, x0: float, x1: float, y: float, z: float, drop: float, salt: int) -> void:
	var nx := maxi(3, roundi((x1 - x0) / 0.095))
	var ny := maxi(3, roundi(drop / 0.1))
	for i in nx:
		for k in ny:
			var q := []
			for c: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var u: float = float(c[0]) / nx
				var v: float = float(c[1]) / ny
				q.append(Vector3(lerpf(x0, x1, u), y - v * (drop + 0.08 * sin(u * 7.0 + salt)), z + 0.05 + sin(v * PI * 0.6) * 0.22))
			face(b, q, NET[3 if (i + k) % 2 else 0], Vector3(0, 0.4, 1))
	for i in maxi(2, nx / 2 + 1):
		K.block(b, Transform3D(Basis(), Vector3(lerpf(x0 + 0.05, x1 - 0.05, float(i) / maxi(1, nx / 2)), y - 0.04, z + 0.07)), Vector3(0.07, 0.08, 0.06), [K.RED[2], K.RED[2], K.RED[4], K.RED[4], K.RED[4]], salt + i)


## A basket, filled with something of the colours in `fill`.
static func basket(b: Models.Builder, at: Vector3, r: float, fill: Array, salt: int) -> void:
	K.drum(b, at, r * 0.8, r, r * 1.1, K.THATCH, salt, null, 8)
	K.lump(b, at + Vector3(0, r * 0.9, 0), Vector3(r * 0.92, r * 0.5, r * 0.92), fill, salt + 1, null, 7, 1)


# --- for the better-off ------------------------------------------------------------------

const WATER := [Color("2f7f94"), Color("3b93a6"), Color("4ba7b6"), Color("63b9c2"), Color("7cc2c8")]
const FLOWER := [Color("a8324a"), Color("c0405a"), Color("d65a72"), Color("e27f92"), Color("e8a0aa")]
const GREEN := [Color("3f5c34"), Color("50703c"), Color("668646"), Color("7e9c54"), Color("97b066")]


## A room of smooth plaster with a painted band along its foot. Returns its sides, for doors and windows.
static func fine_room(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y1: float, m: K.Mass, salt: int, band: Array, ramp := WHITE) -> Array:
	var all := room(b, x0, x1, z0, z1, 0.0, y1, m, salt, ramp, 0.0)
	for f: Array in all:
		panel(b, f[0], 0.0, f[1], -0.3, 0.1, 0.03, FIELD[3], PixelArt.Surf.PLASTER)
		panel(b, f[0], 0.0, f[1], 0.1, 0.36, 0.012, band[2], PixelArt.Surf.PLASTER)
	return all


## A hipped roof over a box, its ridge along x.
static func hip(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, rise: float, salt: int, over := 0.16, rows := 4) -> void:
	var m := K.mass(y - 0.4, y + rise + 0.2)
	var a := Vector3(x0 - over, y, z1 + over)
	var c := Vector3(x1 + over, y, z1 + over)
	var e := Vector3(x1 + over, y, z0 - over)
	var g := Vector3(x0 - over, y, z0 - over)
	var zm := (z0 + z1) * 0.5
	var r0 := Vector3(x0 + (z1 - z0) * 0.45, y + rise, zm)
	var r1 := Vector3(x1 - (z1 - z0) * 0.45, y + rise, zm)
	slope(b, a, c, r0, r1, rows, m, salt)
	slope(b, e, g, r1, r0, rows, m, salt + 20)
	slope(b, c, e, r1, r1, rows, m, salt + 40)
	slope(b, g, a, r0, r0, rows, m, salt + 60)
	K.beam(b, r0, r1, 0.09, K.TILE.slice(1), salt + 80, K.mass(y + rise - 0.5, y + rise + 0.1))
	for h: Array in [[a, r0], [g, r0], [c, r1], [e, r1]]:
		K.beam(b, h[0], h[1], 0.07, K.TILE, salt + 81, m)


## An open ground floor: arches on square posts along a frame, the shaded wall behind them `deep` back.
static func arcade(b: Models.Builder, f: Transform3D, w: float, bays: int, spring: float, top: float, deep: float, m: K.Mass, salt: int, band: Array) -> void:
	var half := w / bays * 0.5
	panel(b, f, 0.0, w, -0.3, top, -deep, WHITE[1], PixelArt.Surf.PLASTER)
	panel(b, f, 0.0, w, 0.0, 0.34, -deep + 0.01, band[1], PixelArt.Surf.PLASTER)
	for i in bays:
		arch(b, f, half * (2 * i + 1), half - 0.09, half, spring, top, m, salt + i * 7)
	for i in bays + 1:
		var x := clampf(half * 2 * i, 0.09, w - 0.09)
		K.block(b, Transform3D(f.basis, f * Vector3(x, -0.3, -0.09)), Vector3(0.18, spring + 0.3, 0.18), WHITE, salt + 40 + i, m, 0.1)
		K.block(b, Transform3D(f.basis, f * Vector3(x, spring - 0.05, -0.09)), Vector3(0.23, 0.06, 0.22), WHITE, salt + 50 + i, K.mass(0, 0.6))


## A wooden balcony along a frame from x0 to x1, its floor at y, flowers hanging over the rail.
static func balcony(b: Models.Builder, f: Transform3D, x0: float, x1: float, y: float, out: float, flowers: bool, salt: int) -> void:
	var m := K.mass(y - 0.6, y + 0.45)
	K.block(b, Transform3D(f.basis, f * Vector3((x0 + x1) * 0.5, y - 0.06, out * 0.5)), Vector3(x1 - x0, 0.07, out), K.WOOD, salt, m)
	var n := maxi(2, roundi((x1 - x0) / 0.36))
	for i in n + 1:
		var x := lerpf(x0 + 0.03, x1 - 0.03, float(i) / n)
		K.beam(b, f * Vector3(x, y, out - 0.04), f * Vector3(x, y + 0.27, out - 0.04), 0.05, K.WOOD, salt + 1 + i, m)
		if i % 2 == 0:
			K.beam(b, f * Vector3(x, y - 0.3, 0.02), f * Vector3(x, y - 0.07, out - 0.06), 0.06, K.WOOD, salt + 20 + i, m)
	K.beam(b, f * Vector3(x0, y + 0.26, out - 0.04), f * Vector3(x1, y + 0.26, out - 0.04), 0.065, K.WOOD, salt + 40, m)
	if flowers:
		for i in n:
			if i % 3 == 1:
				continue
			var at := f * Vector3(lerpf(x0 + 0.03, x1 - 0.03, (i + 0.5) / n), y + 0.12, out + 0.02)
			K.lump(b, at, Vector3(0.15, 0.15, 0.09), GREEN, salt + 50 + i, null, 6, 2)
			K.lump(b, at + Vector3(0, 0.06, 0.03), Vector3(0.12, 0.13, 0.08), FLOWER, salt + 60 + i, null, 5, 2)


## A floor of pale slabs; ragged where it meets the earth if asked, else out to its edges.
static func slabs(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, ragged: bool, salt: int) -> void:
	if not ragged:
		face(b, [Vector3(x0, y - 0.008, z0), Vector3(x1, y - 0.008, z0), Vector3(x1, y - 0.008, z1), Vector3(x0, y - 0.008, z1)], SLAB[0], Vector3.UP, PixelArt.Surf.PLASTER)
	var rows := maxi(1, roundi((z1 - z0) / 0.42))
	var dz := (z1 - z0) / rows
	for r in rows:
		var x := x0 - 0.3 * K.rnd(r, salt)
		var k := 0
		while x < x1 - 0.05:
			var w := 0.42 + K.rnd(r * 17 + k, salt + 1) * 0.3
			var a := maxf(x, x0)
			var c := minf(x + w, x1)
			var rim := r == rows - 1 or a <= x0 + 0.01 or c >= x1 - 0.01
			if c - a > 0.08 and not (ragged and rim and K.rnd(r * 31 + k, salt + 2) < 0.22):
				var za := z0 + r * dz
				face(b, [Vector3(a, y, za), Vector3(c - 0.045, y, za), Vector3(c - 0.045, y, za + dz - 0.045), Vector3(a, y, za + dz - 0.045)], SLAB[1 + int(K.rnd(r * 13 + k, salt + 3) * 3.99)], Vector3.UP, PixelArt.Surf.PLASTER)
			x += w
			k += 1


## A basin with a pale rim, full of water.
static func basin(b: Models.Builder, at: Vector3, size: Vector2, h: float, salt: int) -> void:
	var m := K.mass(at.y - 0.4, at.y + h + 0.1)
	for q: Array in [[Vector3(0, 0, size.y * 0.5), Vector3(size.x + 0.12, h, 0.12)], [Vector3(0, 0, -size.y * 0.5), Vector3(size.x + 0.12, h, 0.12)], [Vector3(size.x * 0.5, 0, 0), Vector3(0.12, h, size.y)], [Vector3(-size.x * 0.5, 0, 0), Vector3(0.12, h, size.y)]]:
		K.block(b, Transform3D(Basis(), at + q[0]), q[1], WHITE, salt, m, 0.08)
	var y := at.y + h * 0.7
	face(b, [at * Vector3(1, 0, 1) + Vector3(-size.x * 0.5, y, -size.y * 0.5), at * Vector3(1, 0, 1) + Vector3(size.x * 0.5, y, -size.y * 0.5), at * Vector3(1, 0, 1) + Vector3(size.x * 0.5, y, size.y * 0.5), at * Vector3(1, 0, 1) + Vector3(-size.x * 0.5, y, size.y * 0.5)], WATER[2], Vector3.UP, PixelArt.Surf.PLAIN)
	face(b, [at * Vector3(1, 0, 1) + Vector3(-size.x * 0.3, y + 0.01, -size.y * 0.2), at * Vector3(1, 0, 1) + Vector3(size.x * 0.1, y + 0.01, -size.y * 0.2), at * Vector3(1, 0, 1) + Vector3(size.x * 0.1, y + 0.01, -size.y * 0.02), at * Vector3(1, 0, 1) + Vector3(-size.x * 0.3, y + 0.01, -size.y * 0.02)], WATER[4], Vector3.UP, PixelArt.Surf.PLAIN)


## A clay pot with a clipped green ball or flowers in it.
static func potted(b: Models.Builder, at: Vector3, s: float, flowers: bool, salt: int) -> void:
	K.cyl(b, at, at + Vector3(0, 0.2 * s, 0), 0.1 * s, 0.15 * s, K.CLAY, salt, null, 7, null, K.EARTH[1])
	K.lump(b, at + Vector3(0, 0.17 * s, 0), Vector3(0.18, 0.28, 0.17) * s, GREEN, salt + 1, null, 7, 3)
	if flowers:
		K.lump(b, at + Vector3(0, 0.3 * s, 0.03), Vector3(0.13, 0.19, 0.13) * s, FLOWER, salt + 2, null, 6, 2)


## An awning of striped cloth from the wall (y1, z0) down to its front edge (y0, z1), on two sticks.
static func awning(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y1: float, y0: float, dye: Color, salt: int) -> void:
	var n := maxi(3, roundi((x1 - x0) / 0.17))
	n += 1 - n % 2
	for i in n:
		var a := lerpf(x0, x1, float(i) / n)
		var c := lerpf(x0, x1, float(i + 1) / n)
		var col := dye if i % 2 == 0 else WHITE[4]
		face(b, [Vector3(a, y0, z1), Vector3(c, y0, z1), Vector3(c, y1, z0), Vector3(a, y1, z0)], col, Vector3(0, 1, 0.4), PixelArt.Surf.PLASTER)
		face(b, [Vector3(a, y0, z1), Vector3(c, y0, z1), Vector3(c, y0 - 0.1, z1 + 0.01), Vector3(a, y0 - 0.1, z1 + 0.01)], col.darkened(0.12), Vector3.BACK, PixelArt.Surf.PLASTER)
	face(b, [Vector3(x0, y0 - 0.01, z1), Vector3(x1, y0 - 0.01, z1), Vector3(x1, y1 - 0.01, z0), Vector3(x0, y1 - 0.01, z0)], WHITE[1], Vector3.DOWN, PixelArt.Surf.PLASTER)
	for x: float in [x0 + 0.03, x1 - 0.03]:
		K.beam(b, Vector3(x, 0, z1 - 0.03), Vector3(x, y0, z1 - 0.03), 0.055, K.WOOD, salt)
