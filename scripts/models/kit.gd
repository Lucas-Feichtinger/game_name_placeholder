extends "res://scripts/models/base.gd"
## Shared model parts: every helper used by more than one group of models (house parts, rocks and walls, rustic props, form helpers).


# --- house parts and garden props ---------------------------------------------------------------

const WATER := Color("5aa0c8")


## Walls: limestone throughout, or rendered with a damp foot and weathering (flaked patches with stones
## showing, cracks, a stain under the eaves, moss low down), like the olive farm.
static func _walls(b: Builder, size: Vector3, pos: Vector3, c: Color) -> void:
	var stone := c in [HONEY, RUBBLE]
	b.box(size, pos, c, 0.0, S.STONE if stone else S.PLASTER)
	var s := int(absf(pos.x * 13.0 + pos.z * 7.0 + pos.y * 5.0) * 10.0) + int(size.x * 10.0)
	if stone:  # moss and lichen along the foot
		for i in 3:
			var x := (_r(s, 120 + i) - 0.5) * size.x * 0.8
			_rock(b, Transform3D(), pos + Vector3(x, 0.03, (size.z * 0.5 + 0.02) * (1 if i % 2 == 0 else -1)), Vector3(0.22, 0.06, 0.1), MOSS.darkened(0.1), s + i)
		return
	b.box(Vector3(size.x + 0.04, 0.16, size.z + 0.04), pos, c.darkened(0.2), 0.0, S.PLASTER)  # damp foot
	for side in 4:
		var yaw := side * PI / 2
		var along := size.x if side % 2 == 0 else size.z
		var out := (size.z if side % 2 == 0 else size.x) * 0.5
		var frame := Transform3D(Basis(Vector3.UP, yaw), pos + Basis(Vector3.UP, yaw) * Vector3(0, 0, out))
		_mud_face(b, frame, along, size.y, s + side, c)


## An old tiled (or reed) gable roof, ridge along x: two slabs, gable ends in wall colour, a round ridge
## capping, a fascia board, beam ends, antefixes on the eaves, moss and a few odd tiles, like the olive farm.
static func _gable(b: Builder, size: Vector3, pos: Vector3, c: Color, overhang: float, surf := S.TILES) -> void:
	var half := size.z * 0.5
	var drop := overhang * size.y / half
	var run := half + overhang
	var rise := size.y + drop
	var a := atan2(rise, run)
	var length := sqrt(run * run + rise * rise)
	var width := size.x + overhang * 2.0
	var thatch := surf == S.THATCH
	var gable := Color("e8dcc4") if c == THATCH else WALL
	var s := int(absf(pos.x * 11.0 + pos.z * 5.0 + pos.y * 3.0) * 10.0)
	var gm := PrismMesh.new()
	gm.size = Vector3(size.z, size.y, size.x)
	b.add(gm, Transform3D(Basis(Vector3.UP, PI / 2), pos + Vector3(0, size.y * 0.5, 0)), gable, S.PLASTER)
	for side in [1, -1]:
		var centre := pos + Vector3(0, size.y - rise * 0.5 + 0.03, side * run * 0.5)
		b.slab(Vector3(width, 0.06, length), Transform3D(Basis(Vector3.RIGHT, a * side), centre), c, surf)
		b.box(Vector3(width, 0.05, 0.04), pos + Vector3(0, -drop - 0.02, side * run), WOOD_DARK, 0.0, S.PLAIN)
		var n := int(width / 0.22)
		for i in n:
			var x := -width * 0.5 + (i + 0.5) * width / n
			if not thatch:  # antefixes standing on the eave
				b.box(Vector3(0.07, 0.09, 0.025), pos + Vector3(x, -drop + 0.03, side * (run - 0.01)), c.darkened(0.08), 0.0, S.PLAIN)
			if i % 2 == 0:  # beam ends
				b.box(Vector3(0.06, 0.06, overhang), pos + Vector3(x * size.x / width, -0.09, side * (half + overhang * 0.5)), WOOD_DARK, 0.0, S.PLAIN)
		for i in 4:  # moss and odd tiles
			var u := 0.3 + _r(s + i + side * 7, 50) * 0.55
			var p := pos + Vector3((_r(s + i + side * 7, 51) - 0.5) * size.x, size.y - u * rise + 0.07, side * u * run)
			if i < 3:
				_rock(b, Transform3D(), p, Vector3(0.2 + _r(s + i, 52) * 0.15, 0.04, 0.16), MOSS.lightened(_r(s + i, 53) * 0.15), s + i * 13 + side)
			elif not thatch:
				b.slab(Vector3(0.14, 0.03, 0.2), Transform3D(Basis(Vector3.RIGHT, a * side), p), c.darkened(0.2), S.PLAIN)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.06
	cap.bottom_radius = 0.06
	cap.height = width + 0.02
	cap.radial_segments = 6
	cap.rings = 1
	b.add(cap, Transform3D(Basis(Vector3.BACK, PI / 2), pos + Vector3(0, size.y + 0.02, 0)), c.darkened(0.2), S.PLAIN)


## A door: stone jambs and lintel, painted or plain boards, a worn step.
static func _door(b: Builder, pos: Vector3, yaw: float, c: Color) -> void:
	var r := Basis(Vector3.UP, yaw)
	b.box(Vector3(0.28, 0.5, 0.03), pos + r * Vector3(0, 0.02, 0.01), c, yaw, S.BOARDS)
	for side in [-1, 1]:
		b.box(Vector3(0.05, 0.56, 0.05), pos + r * Vector3(side * 0.165, 0, 0.015), HONEY, yaw, S.PLAIN)  # plain: stone texture turns small turned pieces black
	b.box(Vector3(0.42, 0.07, 0.06), pos + r * Vector3(0, 0.54, 0.015), HONEY, yaw, S.PLAIN)
	b.box(Vector3(0.4, 0.04, 0.16), pos + r * Vector3(0, 0, 0.08), STONE, yaw, S.PLAIN)


## A climbing plant up a wall: strands of leaves.
static func _climber(b: Builder, pos: Vector3, height: float) -> void:
	var n := int(height / 0.25)
	for i in n:
		b.card(pos + Vector3(sin(i * 2.1) * 0.05, 0.14 + i * 0.22, 0.03), Vector2(0.2, 0.3), LEAF if i % 2 else LEAF_DARK, C.VINE, Vector3(0, 0.3, 1))
	b.card(pos + Vector3(0.04, 0.12, 0.05), Vector2(0.28, 0.22), LEAF_DARK, C.BUSH, Vector3(0, 1, 0.5))


## A terracotta pot with a plant and flowers.
static func _pot(b: Builder, pos: Vector3, flowers: Color) -> void:
	b.cyl(0.07, 0.12, pos, CLAY, 0.09, 8, S.PLAIN)
	b.card(pos + Vector3(0, 0.2, 0.01), Vector2(0.26, 0.2), LEAF, C.BUSH, Vector3(0, 1, 0.3))
	b.card(pos + Vector3(0, 0.24, 0.02), Vector2(0.22, 0.16), flowers, C.BLOOM, Vector3(0, 1, 0.3))


static func _amphora(b: Builder, pos: Vector3, s: float) -> void:
	b.cyl(0.04 * s, 0.06 * s, pos, CLAY.darkened(0.1), 0.1 * s, 8, S.PLAIN)
	b.ball(0.11 * s, pos + Vector3(0, 0.15 * s, 0), CLAY, 1.25, 8, S.PLAIN)
	b.cyl(0.035 * s, 0.1 * s, pos + Vector3(0, 0.26 * s, 0), CLAY, 0.045 * s, 6, S.PLAIN)


## A shrub: a few clumps of leaves.
static func _bush(b: Builder, pos: Vector3, s: float, c: Color) -> void:
	for i in 3:
		var o := Vector3((i - 1) * 0.17, 0.17 + (i % 2) * 0.06, (i % 2) * 0.06) * s
		b.card(pos + o, Vector2(0.38, 0.32) * s, c.lightened(0.06 * (i % 2)), C.BUSH, o + Vector3(0, 0.5, 0.3))


## Grass tufts at the foot of walls, so houses sit in the meadow.
static func _tufts(b: Builder, spots: Array) -> void:
	for p: Vector3 in spots:
		b.card(p + Vector3(0, 0.12, 0), Vector2(0.32, 0.26), Color("b5ad66"), C.TUFT, Vector3.UP)


## A small tree in a yard, its crown about h + 0.35 high: an olive, a tree in blossom, or a broad leafy one in this green.
static func _tree(b: Builder, pos: Vector3, h: float, c: Color, kind: int, _clumps: int) -> void:
	if kind == C.OLIVE:
		Trees.into(b, "olive", 2, pos, h + 0.35)
	elif c.r > c.g:
		Trees.into(b, "almond", 0, pos, h + 0.4, Color(1.0, 0.86, 0.94))
	else:
		var mid: Color = Trees.KINDS["plane"]["tones"][2]
		Trees.into(b, "plane", 2, pos, h + 0.35, Color(clampf(c.r / mid.r, 0.8, 1.15), clampf(c.g / mid.g, 0.85, 1.1), clampf(c.b / mid.b, 0.8, 1.15)))


static func _cypress(b: Builder, pos: Vector3, h: float) -> void:
	Trees.into(b, "cypress", 0 if pos.x < 0.0 else 1, pos, h)


## Steps up the side wall to the terrace.
static func _stairs(b: Builder, pos: Vector3, fx: float) -> void:
	for i in 6:
		b.box(Vector3(0.22, 0.15 * (i + 1), 0.16), pos + Vector3(0, 0, 0.38 - i * 0.16), WALL.darkened(0.04), 0.0, S.PLASTER)


static func _low_wall(b: Builder, from: Vector3, to: Vector3) -> void:
	var mid := (from + to) * 0.5
	var len := from.distance_to(to)
	var yaw := atan2(-(to - from).z, (to - from).x)
	b.box(Vector3(len, 0.3, 0.1), mid, RUBBLE, yaw, S.STONE)
	b.box(Vector3(len + 0.02, 0.04, 0.13), mid + Vector3(0, 0.3, 0), HONEY, yaw, S.PLAIN)  # plain: stone texture turns thin ends black


static func _firewood(b: Builder, pos: Vector3) -> void:
	for row in 3:
		for i in 3 - row:
			b.box(Vector3(0.09, 0.09, 0.4), pos + Vector3((i - (2 - row) * 0.5) * 0.1, row * 0.085, 0), BARK.lightened(0.05 * (i % 2)), 0.0, S.PLANKS)


static func _laundry(b: Builder, a: Vector3, c: Vector3) -> void:
	for p in [a, c]:
		b.box(Vector3(0.04, 0.55, 0.04), p, BARK)
	var mid := (a + c) * 0.5
	var yaw := atan2(-(c - a).z, (c - a).x)
	b.box(Vector3(a.distance_to(c), 0.015, 0.015), mid + Vector3(0, 0.52, 0), Color("d8d0bc"), yaw, S.PLAIN)
	var cloths := [Color("f2eee0"), SHUTTERS[0], Color("c46a4a")]
	for i in 3:
		var p := a.lerp(c, 0.25 + i * 0.25)
		b.box(Vector3(0.16, 0.2, 0.015), p + Vector3(0, 0.32, 0), cloths[i], yaw, S.PLAIN)


## Repeatable 0..1 noise for scattering details.
static func _r(i: int, s: int) -> float:
	return float(posmod(hash(Vector2i(i, s)), 1000)) / 1000.0


static func _log() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.1
	m.bottom_radius = 0.1
	m.height = 0.9
	m.radial_segments = 6
	m.rings = 1
	return m



# --- rocks, dry-stone, render, old roofs, wheels and olive props ----------------------------------

static func _wheel() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.17
	m.bottom_radius = 0.17
	m.height = 0.05
	m.radial_segments = 8
	m.rings = 1
	return m


const ROCK_TONES := [Color("b9ae98"), Color("a89f8c"), Color("c8bca2"), Color("9d927e"), Color("b3a48a"), Color("bdb59c")]
const LICHEN := Color("cdc79a")
static var _rock_meshes := {}


## A rough, faceted stone: a very low-poly ball, squashed and tipped at random, so it has edges and points.
## Plain shading: the masonry texture turns black on faces this small (tiny faces pick a bad mip level).
static func _rock(b: Builder, frame: Transform3D, pos: Vector3, size: Vector3, c: Color, s: int) -> void:
	var key := Vector2i(4 + s % 2, 2 + (s / 2) % 2)
	if not _rock_meshes.has(key):
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = key.x
		m.rings = key.y
		_rock_meshes[key] = m
	var tip := Basis.from_euler(Vector3((_r(s, 31) - 0.5) * 0.7, _r(s, 32) * TAU, (_r(s, 33) - 0.5) * 0.7))
	b.add(_rock_meshes[key], Transform3D(frame.basis * tip * Basis.from_scale(size), frame * pos), c, S.PLAIN)


## A limestone rock the way Greek hillsides show it: horizontal beds weathered back into stepped ledges, each
## bed a ragged outline a little smaller and off-centre on the one below, broken edges, pale weathered tops,
## shaded undersides and soil-stained feet, a dark crack, and spots of orange and grey lichen.
static func _karst(b: Builder, p: Vector3, r: float, beds: int, s: int) -> void:
	const SIDE := [Color("cfc6b4"), Color("c0b6a2"), Color("d6c8aa"), Color("b9b0a0")]  # grey limestone, warm ochre beds
	const TOP := Color("e2dccd")
	var n := 5 + s % 3  # few sides: angular, not round
	var y := 0.0
	var c := p
	var outline := []
	for i in n:
		outline.append(0.6 + _r(i, s) * 0.7)
	for bed in beds:
		var h := r * (0.55 + _r(bed, s + 1) * 0.35) * (0.5 if r < 0.15 else 1.0)  # chips lie flat
		var shrink := 1.0 - bed * 0.24
		var low := []
		var high := []
		for i in n:
			var a := TAU * i / n + (_r(i, s + 2) - 0.5) * 0.7
			var rr: float = r * shrink * outline[i] * (0.9 + _r(i + bed * 9, s + 3) * 0.2)
			var dir := Vector3(cos(a), 0, sin(a))
			low.append(c + dir * rr + Vector3(0, y, 0))
			high.append(c + dir * rr * (0.8 + _r(i, s + 4) * 0.15) + Vector3(0, y + h * (0.7 + _r(i + bed, s + 5) * 0.6), 0))  # a broken top edge
		var side: Color = SIDE[(bed + s) % SIDE.size()]
		for i in n:
			var j := (i + 1) % n
			var tone := side.darkened(0.18) if bed == 0 else side  # stained at the foot
			b.tri(low[i], high[i], high[j], tone, S.ROCK)
			b.tri(low[i], high[j], low[j], tone.darkened(0.06), S.ROCK)
		var mid := Vector3.ZERO
		for q: Vector3 in high:
			mid += q / n
		mid.y += h * 0.08
		for i in n:  # the weathered top, slightly domed
			b.tri(mid, high[(i + 1) % n], high[i], TOP.darkened(_r(i, s + 6) * 0.06), S.ROCK)
		if _r(bed, s + 7) < 0.7:  # lichen on the top
			var k: int = int(_r(bed, s + 8) * n)
			var at: Vector3 = mid.lerp(high[k], 0.55) + Vector3(0, 0.005, 0)
			b.slab(Vector3(r * 0.22, 0.008, r * 0.16), Transform3D(Basis(Vector3.UP, k), at), Color("d89a3a") if _r(bed, s + 9) < 0.5 else Color("b8bca0"), S.PLAIN)
		c += Vector3((_r(bed, s + 10) - 0.5) * r * 0.35, 0, (_r(bed, s + 11) - 0.5) * r * 0.35)  # the next bed sits off-centre
		y += h
	if r > 0.2:  # a crack down the front
		var a := _r(s, s + 12) * TAU
		var at := p + Vector3(cos(a), 0, sin(a)) * r * 0.82
		b.slab(Vector3(0.015, y * 0.75, 0.02), Transform3D(Basis(Vector3.UP, -a), at + Vector3(0, y * 0.4, 0)), Color("6a6052"), S.PLAIN)


## Phrygana: the low grey-green scrub of Greek rock (thyme, sage, spiny burnet), a tuft or two of dry grass.
static func _phrygana(b: Builder, p: Vector3, s: float, k: int) -> void:
	var greens := [Color("8a9468"), Color("7a8a5a"), Color("9a9a70")]
	for i in 3:
		var o := Vector3(cos(i * 2.1 + k) * 0.08, 0, sin(i * 2.1 + k) * 0.08) * s
		b.card(p + o + Vector3(0, 0.09 * s, 0), Vector2(0.22, 0.18) * s, greens[(i + k) % 3], C.BUSH, Vector3(0, 1, 0.3))
	if k % 2 == 0:
		b.card(p + Vector3(0.12, 0.1, 0.05) * s, Vector2(0.2, 0.2) * s, Color("c9b06a"), C.TUFT, Vector3.UP)
	if k % 3 == 1:  # thyme in flower
		b.card(p + Vector3(-0.05, 0.12, -0.04) * s, Vector2(0.14, 0.1) * s, Color("b88ab8"), C.BLOOM, Vector3.UP)


static func _rock_tone(k: int) -> Color:
	return LICHEN if _r(k, 40) < 0.08 else ROCK_TONES[posmod(k * 7 + int(_r(k, 41) * 5.0), ROCK_TONES.size())]


## A dry-stone field wall along x from x0 to x1 (z = 0): rough rocks heaped without mortar, big ones below,
## smaller ones and the odd upright point on top, an uneven top line, moss and lichen, grass at the foot.
static func _drystone(b: Builder, x0: float, x1: float, s: int, frame := Transform3D()) -> void:
	var k := s * 53 + 1
	var x := x0
	while x < x1 - 0.03:  # the foot: big, flat-ish rocks
		var w := 0.15 + _r(k, 1) * 0.1
		var h := 0.18 + _r(k, 2) * 0.1
		_rock(b, frame, Vector3(minf(x + w * 0.5, x1 - 0.05), h * 0.45, (_r(k, 3) - 0.5) * 0.06), Vector3(w * 1.3, h, 0.22 + _r(k, 4) * 0.06), _rock_tone(k), k)
		x += w
		k += 1
	x = x0 + 0.05
	while x < x1 - 0.05:  # the top: smaller, uneven, some missing, some standing on end
		var w := 0.11 + _r(k, 5) * 0.09
		if _r(k, 6) > 0.12:
			var tall := _r(k, 7) < 0.15
			var h := (0.22 + _r(k, 8) * 0.08) if tall else (0.11 + _r(k, 9) * 0.08)
			var y := 0.2 + _r(k, 10) * 0.06 + h * 0.35
			_rock(b, frame, Vector3(x + w * 0.5, y, (_r(k, 11) - 0.5) * 0.05), Vector3(w * 1.25, h, 0.16 + _r(k, 12) * 0.05), _rock_tone(k + 3), k)
			if _r(k, 13) < 0.4:  # moss cushion on top
				_rock(b, frame, Vector3(x + w * 0.5, y + h * 0.42, 0.0), Vector3(w * 0.9, 0.04, 0.13), MOSS.lightened(_r(k, 14) * 0.18), k + 7)
			elif _r(k, 15) < 0.2:  # moss down the shady side
				_rock(b, frame, Vector3(x + w * 0.5, y - h * 0.2, -0.09), Vector3(w * 0.8, h * 0.8, 0.03), MOSS.darkened(0.12), k + 9)
		x += w
		k += 1
	for i in 2:
		var tx := lerpf(x0, x1, 0.25 + i * 0.5 + (_r(s, i) - 0.5) * 0.2)
		b.card(frame * Vector3(tx, 0.1, 0.14 * (1 if i == 0 else -1)), Vector2(0.26, 0.2), Color("b5ad66"), C.TUFT, Vector3.UP)


## Weathering on a mud-rendered wall face (frame x-y plane, facing +z, w wide, h high): patches where the
## render has flaked off and flat stones show, hairline cracks, a darker stain under the eaves, moss low down.
static func _mud_face(b: Builder, frame: Transform3D, w: float, h: float, s: int, wall := MUD) -> void:
	for i in 2:  # flaked patches
		var c := Vector3((_r(s, 60 + i) - 0.5) * (w - 0.4), 0.25 + _r(s, 62 + i) * (h - 0.45), 0.005)
		b.slab(Vector3(0.24, 0.16, 0.012), Transform3D(frame.basis, frame * c), MUD_DAMP.darkened(0.05), S.PLAIN)
		for j in 3:
			var o := Vector3((j - 1) * 0.075, (_r(s * 3 + j, 64 + i) - 0.5) * 0.06, 0.012)
			b.slab(Vector3(0.065, 0.045, 0.012), Transform3D(frame.basis, frame * (c + o)), ROCK_TONES[(s + i + j) % ROCK_TONES.size()], S.PLAIN)
	for i in 2:  # cracks
		var x := (_r(s, 70 + i) - 0.5) * (w - 0.3)
		var y := h * (0.45 + _r(s, 72 + i) * 0.35)
		for j in 3:
			b.slab(Vector3(0.012, 0.1, 0.008), Transform3D(frame.basis * Basis(Vector3.BACK, (j % 2 - 0.5) * 0.6), frame * Vector3(x + j * 0.025, y - j * 0.085, 0.005)), Color("8a7258"), S.PLAIN)
	b.slab(Vector3(w * 0.9, 0.06, 0.008), Transform3D(frame.basis, frame * Vector3(0, h - 0.05, 0.004)), wall.darkened(0.12), S.PLAIN)  # stain under the eaves
	if _r(s, 74) < 0.7:
		b.slab(Vector3(0.18 + _r(s, 75) * 0.2, 0.06, 0.012), Transform3D(frame.basis, frame * Vector3((_r(s, 76) - 0.5) * w * 0.7, 0.18, 0.026)), MOSS.darkened(0.1), S.PLAIN)


## An old Greek roof of fired clay over a frame: two pitched slabs of tiles, a round ridge capping, antefixes
## along the eaves, beam ends below, moss and a few odd tiles. Ridge along x, at height top; walls w by d.
static func _old_roof(b: Builder, f: Transform3D, w: float, d: float, wall_h: float, rise: float, thatch := false) -> void:
	var ov := 0.16
	var half := d * 0.5
	var a := atan2(rise, half)
	var run := half + ov
	var length := run / cos(a)
	var top := wall_h + rise
	for side in [1, -1]:
		var mid := Vector3(0, top - run * tan(a) * 0.5 + 0.04, side * run * 0.5)
		b.slab(Vector3(w + ov * 2.0, 0.07, length), Transform3D(f.basis * Basis(Vector3.RIGHT, a * side), f * mid), THATCH if thatch else Color("b0583a"), S.THATCH if thatch else S.TILES)
		var eave := Vector3(0, top - run * tan(a), side * run)
		var n := int((w + ov * 2.0) / 0.22)
		for i in n:  # antefixes standing on the eave, beam ends under it
			var x := -w * 0.5 - ov + (i + 0.5) * (w + ov * 2.0) / n
			if not thatch:
				b.slab(Vector3(0.07, 0.09, 0.025), Transform3D(f.basis, f * (eave + Vector3(x, 0.07, side * 0.01))), Color("a84e32"), S.PLAIN)
			if i % 2 == 0:
				b.slab(Vector3(0.06, 0.06, ov), Transform3D(f.basis, f * Vector3(x, wall_h - 0.02, side * (half + ov * 0.4))), WOOD_DARK, S.PLAIN)
		for i in 4:  # moss and odd tiles
			var u := 0.35 + _r(i + side * 7, 50) * 0.55
			var p := Vector3((_r(i + side * 7, 51) - 0.5) * w, top - u * run * tan(a) + 0.08, side * u * run)
			if i < 3:
				_rock(b, f, p, Vector3(0.2 + _r(i, 52) * 0.15, 0.04, 0.16), MOSS.lightened(_r(i, 53) * 0.15), i * 13 + side)
			else:
				b.slab(Vector3(0.14, 0.03, 0.2), Transform3D(f.basis * Basis(Vector3.RIGHT, a * side), f * p), Color("8c4029"), S.PLAIN)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.06
	cap.bottom_radius = 0.06
	cap.height = w + ov * 2.0
	cap.radial_segments = 6
	cap.rings = 1
	b.add(cap, Transform3D(f.basis * Basis(Vector3.BACK, PI / 2), f * Vector3(0, top + 0.05, 0)), THATCH.darkened(0.2) if thatch else ROOF_DARK, S.PLAIN)


## A branch: a tapering cylinder from a to b.
static func _limb(b: Builder, from: Vector3, to: Vector3, r0: float, r1: float, c: Color) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = from.distance_to(to)
	m.radial_segments = 5
	m.rings = 1
	var up := (to - from).normalized()
	var axis := Vector3.UP.cross(up)
	var basis := Basis() if axis.length() < 0.001 else Basis(axis.normalized(), Vector3.UP.angle_to(up))
	b.add(m, Transform3D(basis, (from + to) * 0.5), c, S.PLANKS if r0 > 0.05 else S.PLAIN)  # thin twigs: plain (see _drystone)


## An old olive tree; s = 1 is one as tall as a man and a half.
static func _olive_tree(b: Builder, pos: Vector3, s: float) -> void:
	Trees.into(b, "olive", int(pos.x < 0.0), pos, s)


## A barrel with its staves and hoops, full of olives.
static func _olive_barrel(b: Builder, pos: Vector3, s: float) -> void:
	b.cyl(0.13 * s, 0.32 * s, pos, WOOD, 0.12 * s, 10, S.PLAIN)
	for yy in [0.05, 0.26]:
		b.cyl(0.135 * s, 0.025 * s, pos + Vector3(0, yy * s, 0), Color("4a4038"), -1.0, 10, S.PLAIN)
	for i in 9:
		var a := i * 2.4
		var r := 0.03 + _r(i, 20) * 0.07
		b.ball(0.028 * s, pos + Vector3(cos(a) * r, 0.33, sin(a) * r) * s, Color("3a3040") if i % 3 else Color("5a6a2e"), 1.0, 4, S.PLAIN)


static func _basket(b: Builder, p: Vector3) -> void:
	b.cyl(0.11, 0.1, p, Color("b08a50"), 0.13, 8, S.PLAIN)
	b.cyl(0.135, 0.02, p + Vector3(0, 0.09, 0), Color("8f6c3c"), -1.0, 8, S.PLAIN)
	for i in 5:
		b.ball(0.025, p + Vector3(cos(i * 1.3) * 0.05, 0.11, sin(i * 1.3) * 0.05), Color("3a3040") if i % 2 else Color("5a6a2e"), 1.0, 4, S.PLAIN)


static func _wheel_stone() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.14
	m.bottom_radius = 0.14
	m.height = 0.09
	m.radial_segments = 9
	m.rings = 1
	return m



# --- the Jade isles: the eastern roof --------------------------------------------------------------

## Tiled roof with eaves that turn up at the corners, turned by yaw about pos. Moss on the tiles.
static func _east_roof(b: Builder, size: Vector3, pos: Vector3, c := EAST_ROOF, yaw := 0.0) -> void:
	var r := Basis(Vector3.UP, yaw)
	b.box(Vector3(size.x + 0.3, 0.06, size.z + 0.3), pos, c.darkened(0.15), yaw, S.PLAIN)
	b.roof(Vector3(size.x + 0.1, size.y, size.z + 0.1), pos + Vector3(0, 0.06, 0), c, yaw)
	for sx in [-1, 1]:
		for sz in [-1, 1]:  # the upturned corners
			b.slab(Vector3(0.16, 0.05, 0.1), Transform3D(r * Basis(Vector3.BACK, sx * 0.5), pos + r * Vector3(sx * (size.x * 0.5 + 0.16), 0.1, sz * (size.z * 0.5 + 0.12))), c.darkened(0.15), S.PLAIN)
	b.box(Vector3(size.x + 0.2, 0.06, 0.08), pos + Vector3(0, size.y + 0.04, 0), c.darkened(0.25), yaw, S.PLAIN)  # ridge
	for sx in [-1, 1]:  # ridge-end ornaments
		b.slab(Vector3(0.08, 0.12, 0.06), Transform3D(r * Basis(Vector3.BACK, sx * 0.4), pos + r * Vector3(sx * (size.x * 0.5 + 0.08), size.y + 0.1, 0)), c.darkened(0.3), S.PLAIN)
	var s := int(absf(pos.x * 7.0 + pos.z * 11.0) * 10.0)
	for i in 3:
		var u := 0.3 + _r(s + i, 54) * 0.5
		_rock(b, Transform3D(), pos + r * Vector3((_r(s + i, 55) - 0.5) * size.x, size.y * (1.0 - u) + 0.08, (1 if i % 2 else -1) * u * size.z * 0.5), Vector3(0.18, 0.04, 0.14), MOSS.lightened(_r(s + i, 56) * 0.15), s + i)



# --- the rustic kit: cottage, lean-to, yard props and the shared form helpers ----------------------

const LIME := Color("e8dfcb")      # whitewashed render, for town workshops


## A rustic cottage over frame f (front +z): rendered walls (mud or lime) with a damp foot and weathering, an
## old roof (tiles or thatch), a plank door with iron straps, a lintel and a stone step, windows with worn
## shutters on stone sills, a slit window in the end wall, a vine by the door, an amphora and a pot, grass.
static func _cottage(b: Builder, f: Transform3D, w: float, d: float, h: float, rise: float, s: int,
		wall := MUD, shutter := Color("6f8590"), thatch := false, door_x := -0.42, windows: Array = [0.15, 0.62]) -> void:
	b.slab(Vector3(w, h, d), Transform3D(f.basis, f * Vector3(0, h * 0.5, 0)), wall, S.PLASTER)
	var gm := PrismMesh.new()
	gm.size = Vector3(d, rise, w)
	b.add(gm, Transform3D(f.basis * Basis(Vector3.UP, PI / 2), f * Vector3(0, h + rise * 0.5, 0)), wall, S.PLASTER)
	b.slab(Vector3(w + 0.04, 0.16, d + 0.04), Transform3D(f.basis, f * Vector3(0, 0.08, 0)), wall.darkened(0.2), S.PLASTER)  # damp foot
	for side in 4:
		var yaw := side * PI / 2
		var along := w if side % 2 == 0 else d
		var out := (d if side % 2 == 0 else w) * 0.5
		_mud_face(b, f * Transform3D(Basis(Vector3.UP, yaw), Basis(Vector3.UP, yaw) * Vector3(0, 0, out)), along, h, side + s * 4, wall)
	_old_roof(b, f, w, d, h, rise, thatch)
	var door := Vector3(door_x, 0, d * 0.5 + 0.05)
	b.slab(Vector3(0.36, 0.6, 0.04), Transform3D(f.basis, f * (door + Vector3(0, 0.3, 0))), WOOD_DARK, S.PLAIN)
	for i in 4:
		b.slab(Vector3(0.012, 0.58, 0.01), Transform3D(f.basis, f * (door + Vector3(-0.13 + i * 0.087, 0.3, 0.025))), Color("3a2a1e"), S.PLAIN)
	for yy in [0.15, 0.45]:
		b.slab(Vector3(0.34, 0.03, 0.015), Transform3D(f.basis, f * (door + Vector3(0, yy, 0.028))), Color("4a4038"), S.PLAIN)  # iron straps
	b.slab(Vector3(0.6, 0.09, 0.14), Transform3D(f.basis, f * (door + Vector3(0, 0.66, 0.0))), WOOD_DARK, S.PLAIN)  # lintel
	_rock(b, f, door + Vector3(0, 0.03, 0.14), Vector3(0.5, 0.08, 0.24), Color("c8bca2"), 17 + s)  # step
	for wx in windows:
		var win := Vector3(wx, minf(0.42, h - 0.35), d * 0.5 + 0.05)
		b.slab(Vector3(0.22, 0.24, 0.04), Transform3D(f.basis, f * win), INTERIOR, S.PLAIN)
		b.slab(Vector3(0.36, 0.07, 0.13), Transform3D(f.basis, f * (win + Vector3(0, 0.16, 0))), WOOD_DARK, S.PLAIN)
		_rock(b, f, win + Vector3(0, -0.15, 0.04), Vector3(0.32, 0.05, 0.12), Color("c8bca2"), 23 + s)  # sill
		for sx in [-1, 1]:  # shutters, open, the paint worn
			b.slab(Vector3(0.11, 0.24, 0.02), Transform3D(f.basis * Basis(Vector3.UP, sx * 1.2), f * (win + Vector3(sx * 0.15, 0, 0.05))), shutter if sx < 0 else shutter.lightened(0.1), S.PLAIN)
	var end_win := Vector3(-w * 0.5 - 0.05, minf(0.48, h - 0.3), -0.05)  # a slit window in the end wall
	b.slab(Vector3(0.04, 0.2, 0.12), Transform3D(f.basis, f * end_win), INTERIOR, S.PLAIN)
	b.slab(Vector3(0.13, 0.06, 0.26), Transform3D(f.basis, f * (end_win + Vector3(0, 0.13, 0))), WOOD_DARK, S.PLAIN)
	for i in 5:  # a vine climbing the corner by the door
		b.card(f * Vector3(-w * 0.5 + 0.02, 0.15 + i * 0.17, d * 0.5 + 0.08), Vector2(0.24, 0.3), LEAF if i % 2 else LEAF_DARK, C.VINE, f.basis * Vector3(0.3, 0.3, 1))
	_amphora(b, f * (door + Vector3(-0.32, 0, 0.12)), 0.9)
	_pot(b, f * (door + Vector3(0.32, 0, 0.12)), FLOWERS[s % FLOWERS.size()])
	for i in 6:  # grass along the foot of the walls
		var p := f * Vector3(-w * 0.5 + i * w / 5.0, 0, (d * 0.5 + 0.1) * (1 if i % 2 else -1))
		b.card(p + Vector3(0, 0.12, 0), Vector2(0.3, 0.24), Color("b5ad66"), C.TUFT, Vector3.UP)


## An open shed over frame f: rendered back and side walls, timber posts and beam at the open front, a mossy
## tiled (or thatched) lean-to. Its floor is the frame's x from -sw/2 to sw/2, z from -sd/2 to sd/2.
static func _lean_to(b: Builder, f: Transform3D, sw: float, sd: float, sh: float, s: int, wall := MUD, thatch := false) -> void:
	b.slab(Vector3(sw, sh, 0.12), Transform3D(f.basis, f * Vector3(0, sh * 0.5, -sd * 0.5)), wall, S.PLASTER)
	b.slab(Vector3(0.12, sh * 0.85, sd * 0.8), Transform3D(f.basis, f * Vector3(sw * 0.5 - 0.06, sh * 0.425, -0.05)), wall, S.PLASTER)
	_mud_face(b, f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -sd * 0.5 - 0.06)), sw, sh, s, wall)
	_mud_face(b, f * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(sw * 0.5, 0, -0.05)), sd * 0.8, sh * 0.85, s + 1, wall)
	for x in [-sw * 0.5 + 0.06, sw * 0.5 - 0.06]:
		b.slab(Vector3(0.07, sh + 0.12, 0.07), Transform3D(f.basis, f * Vector3(x, (sh + 0.12) * 0.5, sd * 0.5)), WOOD, S.PLAIN)
	b.slab(Vector3(sw + 0.1, 0.07, 0.07), Transform3D(f.basis, f * Vector3(0, sh + 0.12, sd * 0.5)), WOOD_DARK, S.PLAIN)
	var tilt := atan2(0.22, sd)
	b.slab(Vector3(sw + 0.25, 0.06, sd + 0.35), Transform3D(f.basis * Basis(Vector3.RIGHT, tilt), f * Vector3(0, sh + 0.17, 0.0)),
		THATCH if thatch else Color("b0583a"), S.THATCH if thatch else S.TILES)
	for i in 3:
		_rock(b, f, Vector3(-0.35 + i * 0.3, sh + 0.24 - i * 0.03, -0.1 + i * 0.08), Vector3(0.2, 0.035, 0.16), MOSS.lightened(i * 0.05), 51 + i + s)


static func _sack(b: Builder, p: Vector3, c := Color("d8c79a")) -> void:
	b.ball(0.13, p + Vector3(0, 0.1, 0), c, 0.8, 6, S.PLAIN)
	b.cyl(0.04, 0.06, p + Vector3(0, 0.19, 0), c.darkened(0.15), 0.02, 5, S.PLAIN)


static func _crate(b: Builder, p: Vector3, yaw := 0.0, c := WOOD) -> void:
	b.box(Vector3(0.3, 0.24, 0.3), p, c, yaw, S.PLAIN)
	b.box(Vector3(0.32, 0.03, 0.04), p + Vector3(0, 0.12, 0), c.darkened(0.2), yaw, S.PLAIN)


## A wooden tub, filled to the brim with something.
static func _tub(b: Builder, p: Vector3, r: float, fill: Color) -> void:
	b.cyl(r, 0.22, p, WOOD, r * 0.9, 10, S.PLAIN)
	b.cyl(r * 1.03, 0.025, p + Vector3(0, 0.16, 0), Color("4a4038"), -1.0, 10, S.PLAIN)
	b.cyl(r * 0.92, 0.02, p + Vector3(0, 0.2, 0), fill, -1.0, 10, S.PLAIN)


## A tool leaning at an angle: handle and a head (hoe, rake, axe, pick, shovel).
static func _tool(b: Builder, p: Vector3, lean: float, head: Color, head_size := Vector3(0.12, 0.03, 0.09)) -> void:
	b.slab(Vector3(0.025, 0.72, 0.025), Transform3D(Basis(Vector3.FORWARD, lean), p + Vector3(sin(-lean) * -0.33, 0.33, 0)), WOOD, S.PLAIN)
	b.box(head_size, p + Vector3(sin(-lean) * -0.7, 0.0, 0), head, 0.0, S.PLAIN)


## A woodpile: split logs stacked under a lean-to or against a wall.
static func _woodpile(b: Builder, p: Vector3, rows := 3, cols := 4) -> void:
	for r in rows:
		for c in cols - r % 2:
			b.add(_log_short(), Transform3D(Basis(Vector3.RIGHT, PI / 2), p + Vector3((c + (r % 2) * 0.5) * 0.12 - cols * 0.06, 0.06 + r * 0.1, 0)), Color("8a6040").lightened(_r(r * 7 + c, 80) * 0.12), S.PLAIN)


static func _log_short() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.055
	m.bottom_radius = 0.055
	m.height = 0.4
	m.radial_segments = 6
	m.rings = 1
	return m


## A two-wheeled cart, empty or loaded.
static func _cart(b: Builder, p: Vector3, yaw: float, load := Color(0, 0, 0, 0)) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	b.slab(Vector3(0.7, 0.06, 0.45), Transform3D(f.basis, f * Vector3(0, 0.25, 0)), WOOD, S.PLAIN)
	for z in [-0.22, 0.22]:
		b.slab(Vector3(0.7, 0.12, 0.03), Transform3D(f.basis, f * Vector3(0, 0.33, z)), WOOD_DARK, S.PLAIN)
		b.add(_wheel(), Transform3D(f.basis * Basis(Vector3.RIGHT, PI / 2), f * Vector3(0, 0.17, z * 1.2)), WOOD_DARK, S.PLAIN)
	b.slab(Vector3(0.65, 0.03, 0.03), Transform3D(f.basis * Basis(Vector3.BACK, -0.2), f * Vector3(-0.62, 0.2, 0)), WOOD, S.PLAIN)  # shaft on the ground
	if load.a > 0.0:
		for i in 4:
			b.ball(0.12, f * Vector3(-0.18 + (i % 2) * 0.32, 0.36 + (i / 2) * 0.08, -0.08 + (i / 2) * 0.12), load.lightened(_r(i, 81) * 0.1), 0.8, 6, S.PLAIN)


## A small sheep or goat: body, head, legs.
static func _beast(b: Builder, p: Vector3, yaw: float, wool: Color, head: Color) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	b.ball(0.16, f * Vector3(0, 0.22, 0), wool, 0.75, 7, S.PLAIN)
	b.ball(0.07, f * Vector3(0.19, 0.27, 0), head, 1.1, 5, S.PLAIN)
	for lx in [-0.08, 0.08]:
		for lz in [-0.06, 0.06]:
			b.box(Vector3(0.03, 0.14, 0.03), f * Vector3(lx, 0, lz), head, 0.0, S.PLAIN)


## A wattle fence: stakes with woven branches, from a to c.
static func _wattle(b: Builder, a: Vector3, c: Vector3) -> void:
	var n := maxi(2, int(a.distance_to(c) / 0.18))
	for i in n + 1:
		b.box(Vector3(0.03, 0.34, 0.03), a.lerp(c, i / float(n)), BARK, 0.0, S.PLAIN)
	var yaw := atan2(-(c - a).z, (c - a).x)
	for yy in [0.12, 0.22]:
		b.box(Vector3(a.distance_to(c), 0.05, 0.025), (a + c) * 0.5 + Vector3(0, yy, 0), Color("8a6a48"), yaw, S.PLAIN)







## A box in frame f, by its centre (in f's coordinates).
static func _fb(b: Builder, f: Transform3D, size: Vector3, centre: Vector3, c: Color, surf := S.PLAIN) -> void:
	b.slab(size, Transform3D(f.basis, f * centre), c, surf)


## Stone corner blocks up a wall corner (frame f, corner at x, z), alternating long and short.
static func _quoins(b: Builder, f: Transform3D, x: float, z: float, h: float, c := Color("d8ccb0")) -> void:
	var y := 0.06
	var k := 0
	while y + 0.1 < h:
		var w := 0.13 if k % 2 == 0 else 0.08
		_fb(b, f, Vector3(w, 0.1, w), Vector3(x - signf(x) * (w * 0.5 - 0.02), y + 0.05, z - signf(z) * (w * 0.5 - 0.02)), c.darkened(_r(k, int(x * 10) + 7) * 0.1))
		y += 0.115
		k += 1


## A rendered block with weathering on its four faces: w along x, d along z, h high, on frame f's floor.
static func _block(b: Builder, f: Transform3D, w: float, d: float, h: float, s: int, c: Color, y0 := 0.0) -> void:
	_fb(b, f, Vector3(w, h, d), Vector3(0, y0 + h * 0.5, 0), c, S.PLASTER)
	for side in 4:
		var yaw := side * PI / 2
		_mud_face(b, f * Transform3D(Basis(Vector3.UP, yaw), Basis(Vector3.UP, yaw) * Vector3(0, y0, (d if side % 2 == 0 else w) * 0.5)), w if side % 2 == 0 else d, h, s + side, c)


## An arched doorway on a wall facing +z in frame f: dark opening, plank doors, a ring of stone voussoirs.
static func _arch_door(b: Builder, f: Transform3D, p: Vector3, w: float, h: float, wood := WOOD_DARK) -> void:
	_fb(b, f, Vector3(w, h, 0.04), p + Vector3(0, h * 0.5, 0), wood)
	for i in 3:
		_fb(b, f, Vector3(0.012, h - 0.02, 0.01), p + Vector3(-w * 0.3 + i * w * 0.3, h * 0.5, 0.025), Color("3a2a1e"))
	for i in 7:  # the arch stones
		var a := PI * i / 6.0
		var q := p + Vector3(cos(a) * (w * 0.5 + 0.05), h - w * 0.12 + sin(a) * w * 0.3, 0.02)
		b.slab(Vector3(0.09, 0.08, 0.06), Transform3D(f.basis * Basis(Vector3.BACK, a - PI / 2), f * q), Color("d8ccb0").darkened(_r(i, 33) * 0.12), S.PLAIN)
	_rock(b, f, p + Vector3(0, 0.03, 0.12), Vector3(w + 0.1, 0.07, 0.2), Color("c8bca2"), 29)


## A window with shutters on a wall facing +z in frame f.
static func _win(b: Builder, f: Transform3D, p: Vector3, shutter: Color, arched := false) -> void:
	_fb(b, f, Vector3(0.2, 0.24, 0.04), p, INTERIOR)
	if arched:
		b.slab(Vector3(0.2, 0.04, 0.04), Transform3D(f.basis, f * (p + Vector3(0, 0.12, 0))), INTERIOR, S.PLAIN)
		for i in 5:
			var a := PI * i / 4.0
			b.slab(Vector3(0.06, 0.05, 0.05), Transform3D(f.basis * Basis(Vector3.BACK, a - PI / 2), f * (p + Vector3(cos(a) * 0.13, 0.12 + sin(a) * 0.1, 0.01))), Color("d8ccb0"), S.PLAIN)
	else:
		_fb(b, f, Vector3(0.3, 0.06, 0.1), p + Vector3(0, 0.15, 0.01), WOOD_DARK)
	_fb(b, f, Vector3(0.28, 0.04, 0.1), p + Vector3(0, -0.14, 0.03), Color("d8ccb0"))
	for sx in [-1, 1]:
		b.slab(Vector3(0.1, 0.24, 0.02), Transform3D(f.basis * Basis(Vector3.UP, sx * 1.1), f * (p + Vector3(sx * 0.14, 0, 0.05))), shutter if sx < 0 else shutter.lightened(0.1), S.PLAIN)


## A mule or donkey: grey-brown body, long ears, a dark mane, legs; yaw turns it, it faces +x.
static func _mule(b: Builder, p: Vector3, yaw: float) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.5), p)
	var coat := Color("8a7a6a")
	b.slab(Vector3(0.42, 0.2, 0.18), Transform3D(f.basis, f * Vector3(0, 0.36, 0)), coat, S.PLAIN)
	b.slab(Vector3(0.16, 0.2, 0.1), Transform3D(f.basis * Basis(Vector3.BACK, 0.7), f * Vector3(0.24, 0.48, 0)), coat, S.PLAIN)  # neck
	b.slab(Vector3(0.16, 0.08, 0.08), Transform3D(f.basis * Basis(Vector3.BACK, -0.4), f * Vector3(0.33, 0.55, 0)), coat.darkened(0.1), S.PLAIN)  # head
	b.slab(Vector3(0.04, 0.05, 0.08), Transform3D(f.basis, f * Vector3(0.39, 0.52, 0)), Color("d8ccb8"), S.PLAIN)  # pale muzzle
	for z in [-0.03, 0.03]:
		b.slab(Vector3(0.025, 0.12, 0.02), Transform3D(f.basis * Basis(Vector3.BACK, -0.3), f * Vector3(0.27, 0.65, z)), coat.darkened(0.15), S.PLAIN)  # ears
	b.slab(Vector3(0.14, 0.03, 0.03), Transform3D(f.basis * Basis(Vector3.BACK, 0.7), f * Vector3(0.22, 0.58, 0)), Color("3a3028"), S.PLAIN)  # mane
	for lx in [-0.16, 0.16]:
		for lz in [-0.06, 0.06]:
			b.slab(Vector3(0.04, 0.27, 0.04), Transform3D(f.basis, f * Vector3(lx, 0.135, lz)), coat.darkened(0.2), S.PLAIN)
	b.slab(Vector3(0.03, 0.16, 0.03), Transform3D(f.basis * Basis(Vector3.BACK, 0.3), f * Vector3(-0.23, 0.32, 0)), Color("3a3028"), S.PLAIN)  # tail
	b.slab(Vector3(0.14, 0.04, 0.22), Transform3D(f.basis, f * Vector3(0.05, 0.47, 0)), Color("7a3a2a"), S.PLAIN)  # a red saddle cloth


## A workshop shed open along its whole front (+z in frame f) between timber posts, whitewashed or mud-rendered
## back and end walls, and one roof slope rising to the front so what stands inside is in view from above.
static func _open_shed(b: Builder, f: Transform3D, w: float, d: float, back_h: float, front_h: float, wall: Color, s: int) -> void:
	_fb(b, f, Vector3(w + 0.1, 0.06, d + 0.15), Vector3(0, 0.03, 0.05), Color("c8bca2"))  # a beaten floor on a stone sill
	_fb(b, f, Vector3(w, back_h, 0.12), Vector3(0, back_h * 0.5, -d * 0.5), wall, S.PLASTER)  # back wall
	_mud_face(b, f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -d * 0.5 - 0.06)), w, back_h, s, wall)
	_mud_face(b, f * Transform3D(Basis(), Vector3(0, 0, -d * 0.5 + 0.06)), w, back_h, s + 1, wall)
	for sx in [-1, 1]:  # end walls, rising to the front
		var x: float = sx * (w * 0.5 - 0.06)
		_fb(b, f, Vector3(0.12, back_h, d), Vector3(x, back_h * 0.5, 0), wall, S.PLASTER)
		var tri := PrismMesh.new()  # the rise from the back height to the front height
		tri.size = Vector3(d, front_h - back_h, 0.12)
		tri.left_to_right = 1.0
		b.add(tri, Transform3D(f.basis * Basis(Vector3.UP, -PI / 2), f * Vector3(x, back_h + (front_h - back_h) * 0.5, 0)), wall, S.PLASTER)
		_mud_face(b, f * Transform3D(Basis(Vector3.UP, sx * PI / 2), Vector3(sx * w * 0.5, 0, 0)), d, back_h, s + 2 + sx, wall)
		_quoins(b, f, sx * w * 0.5, -d * 0.5, back_h)
	for i in 4:  # the open front: posts on stone bases and a beam
		var x := -w * 0.5 + 0.06 + i * (w - 0.12) / 3.0
		_fb(b, f, Vector3(0.08, front_h, 0.08), Vector3(x, front_h * 0.5, d * 0.5), WOOD)
		_rock(b, f, Vector3(x, 0.04, d * 0.5), Vector3(0.16, 0.08, 0.16), Color("c8bca2"), s + 10 + i)
	_fb(b, f, Vector3(w + 0.1, 0.1, 0.1), Vector3(0, front_h, d * 0.5), WOOD_DARK)
	var run := Vector3(0, front_h - back_h, d + 0.4)  # the roof: one slope, from over the front posts down to the back wall
	var tilt := atan2(run.y, run.z)
	b.slab(Vector3(w + 0.3, 0.06, run.length()), Transform3D(f.basis * Basis(Vector3.RIGHT, -tilt), f * Vector3(0, (front_h + back_h) * 0.5 + 0.09, 0.0)), Color("b0583a"), S.TILES)
	for i in 9:  # antefixes along the front eave
		_fb(b, f, Vector3(0.07, 0.09, 0.025), Vector3(-w * 0.5 - 0.1 + i * (w + 0.2) / 8.0, front_h + 0.2, d * 0.5 + 0.2), Color("a84e32"))
	for i in 4:
		_rock(b, f, Vector3(-0.8 + i * 0.5, (front_h + back_h) * 0.5 + 0.15 - (i % 2) * 0.05, -0.1 + (i % 2) * 0.2), Vector3(0.22, 0.04, 0.16), MOSS.lightened(i * 0.04), s + 15 + i)



# --- town props -----------------------------------------------------------------------------------

## A basket heaped with a crop or goods.
static func _heap_basket(b: Builder, p: Vector3, c: Color, s := 1.0) -> void:
	b.cyl(0.12 * s, 0.12 * s, p, Color("b08a50"), 0.15 * s, 8, S.PLAIN)
	b.cyl(0.155 * s, 0.02 * s, p + Vector3(0, 0.11 * s, 0), Color("8f6c3c"), -1.0, 8, S.PLAIN)
	b.ball(0.13 * s, p + Vector3(0, 0.12 * s, 0), c, 0.55, 7, S.PLAIN)
