class_name PixelArt
## The pixel-art look, generated in code:
## - surface textures (64 x 64 texels, 16 texels per world unit, so one texel is about one screen pixel
##   at the normal zoom), multiplied with the vertex colour: plaster, masonry, roof tiles, planks, ground...
## - sprite cards (16 x 16) for leaves, grass, flowers and vines, drawn as small camera-facing quads.
## Every value is a brightness factor around 1 (stored x0.8 so highlights up to 1.25 fit in a byte).
## A vertex carries its texture id in the colour alpha (see code()).

enum Surf { PLAIN, PLASTER, STONE, TILES, PLANKS, BOARDS, LEAVES, THATCH, GRASS, SAND, ROCK, CLIFF, COBBLE, DIRT, FIELD, MARBLE, FLAGS, SOIL, BRICK }
enum Card { LEAF, PINE, TUFT, BLOOM, CYPRESS, BUSH, VINE, OLIVE, STALKS, STONES, CLUMP, BROOM, REED, THYME, OLEANDER, SCRUB, FERN, PLUME, AZALEA, LOTUS }

const SIZE := 64
const CARD := 16

static var _surfaces: Texture2DArray
static var _cards: Texture2DArray


## Texture id -> vertex alpha (the shader reads it back as round((1 - a) * 20)).
static func code(id: int) -> float:
	return 1.0 - id / 20.0


static func surfaces() -> Texture2DArray:
	if _surfaces == null:
		var images: Array[Image] = []
		for id in Surf.size():
			images.append(_surface(id))
		_surfaces = Texture2DArray.new()
		_surfaces.create_from_images(images)
	return _surfaces


static func cards() -> Texture2DArray:
	if _cards == null:
		var images: Array[Image] = []
		for id in Card.size():
			images.append(_card(id))
		_cards = Texture2DArray.new()
		_cards.create_from_images(images)
	return _cards


# --- helpers -------------------------------------------------------------------

## Repeatable 0..1 hash.
static func _h(x: int, y: int, s: int) -> float:
	return float(posmod(hash(Vector3i(x, y, s)), 10007)) / 10007.0


## Smooth value noise that tiles over the texture size, 0..1.
static func _noise(x: float, y: float, cell: float, s: int, size := SIZE) -> float:
	var n := int(size / cell)
	var gx := x / cell
	var gy := y / cell
	var x0 := floori(gx)
	var y0 := floori(gy)
	var fx := gx - x0
	var fy := gy - y0
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := _h(posmod(x0, n), posmod(y0, n), s)
	var b := _h(posmod(x0 + 1, n), posmod(y0, n), s)
	var c := _h(posmod(x0, n), posmod(y0 + 1, n), s)
	var d := _h(posmod(x0 + 1, n), posmod(y0 + 1, n), s)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


## Tiling Voronoi: [distance to nearest point, distance to second nearest, id of the nearest cell].
static func _cells(x: int, y: int, cell: int, s: int) -> Array:
	var n := SIZE / cell
	var cx := x / cell
	var cy := y / cell
	var d1 := 1e9
	var d2 := 1e9
	var id := 0
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var gx := cx + ox
			var gy := cy + oy
			var wx := posmod(gx, n)
			var wy := posmod(gy, n)
			var p := Vector2(gx * cell + (0.2 + 0.6 * _h(wx, wy, s)) * cell, gy * cell + (0.2 + 0.6 * _h(wx, wy, s + 1)) * cell)
			var d := p.distance_to(Vector2(x + 0.5, y + 0.5))
			if d < d1:
				d2 = d1
				d1 = d
				id = wx + wy * 97
			elif d < d2:
				d2 = d
	return [d1, d2, id]


static func _put(img: Image, x: int, y: int, c: Color) -> void:
	img.set_pixel(x, y, Color(c.r * 0.8, c.g * 0.8, c.b * 0.8, c.a))


static func _grey(v: float) -> Color:
	return Color(v, v, v)


# --- surfaces -----------------------------------------------------------------

static func _surface(id: int) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	match id:
		Surf.PLASTER: _plaster(img)
		Surf.STONE: _masonry(img)
		Surf.TILES: _tiles(img)
		Surf.PLANKS: _planks(img, false)
		Surf.BOARDS: _planks(img, true)
		Surf.LEAVES: _leaves(img)
		Surf.THATCH: _thatch(img)
		Surf.GRASS: _grass(img)
		Surf.SAND: _sand(img)
		Surf.ROCK: _rock(img)
		Surf.CLIFF: _cliff(img)
		Surf.COBBLE: _cobble(img)
		Surf.DIRT: _dirt(img)
		Surf.FIELD: _field(img)
		Surf.MARBLE: _marble(img)
		Surf.FLAGS: _flags(img)
		Surf.SOIL: _soil(img)
		Surf.BRICK: _brick(img)
		_:
			img.fill(_grey(0.8))
	img.generate_mipmaps()
	return img


## Whitewash: almost flat, soft stains, a few chips and hairline cracks.
static func _plaster(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var v := 1.0 + (_noise(x, y, 16, 1) - 0.5) * 0.06 + (_noise(x, y, 4, 2) - 0.5) * 0.025
			var stain := _noise(x, y, 8, 3)
			var c := _grey(v)
			if stain > 0.72:
				c = Color(v * 0.95, v * 0.93, v * 0.88)
			if _h(x, y, 4) < 0.005:
				c = Color(0.86, 0.82, 0.76)  # chipped, the stone shows
			_put(img, x, y, c)
	for k in 4:  # hairline cracks
		var p := Vector2i(int(_h(k, 0, 5) * SIZE), int(_h(k, 1, 5) * SIZE))
		for i in 7:
			_put(img, posmod(p.x, SIZE), posmod(p.y, SIZE), Color(0.84, 0.8, 0.76))
			p += Vector2i(1 if _h(k, i, 6) < 0.5 else 0, 1)


## Honey limestone blocks in courses: dark mortar, a lit upper edge, a shaded lower edge.
static func _masonry(img: Image) -> void:
	var course := 5
	for row in ceili(SIZE / float(course)):
		var high := mini(course, SIZE - row * course)  # the topmost course is cut a little lower, or a stripe stays unpainted
		var shift := int(_h(row, 0, 10) * 8)
		var x := 0
		var cuts := [0]
		while x < SIZE:
			x += 5 + int(_h(row, x, 11) * 5)
			cuts.append(mini(x, SIZE))
		for b in cuts.size() - 1:
			var tone := 0.86 + _h(row, b, 12) * 0.2
			var warm := (_h(row, b, 13) - 0.5) * 0.06
			for yy in high:
				for xx in range(cuts[b], cuts[b + 1]):
					var px := posmod(xx + shift, SIZE)
					var py := row * course + yy
					var v := tone + (_h(px, py, 14) - 0.5) * 0.05
					if yy == 0 or xx == cuts[b]:
						v = 0.66
					elif yy == 1:
						v += 0.07
					elif yy == high - 1:
						v -= 0.07
					_put(img, px, py, Color(v + warm, v, v - warm))


## Courses of sun-dried brick, 7 x 3 texels with thin mud joints only a little darker, some bricks burnt redder or bleached.
static func _brick(img: Image) -> void:
	for y in SIZE:
		var row := y / 4
		for x in SIZE:
			var xx := posmod(x + (4 if row % 2 else 0), SIZE)
			var t := _h(xx / 8, row, 120)
			var v := 0.93 + t * 0.12 + (_h(x, y, 121) - 0.5) * 0.04
			var c := Color(v, v, v)
			if _h(xx / 8, row, 122) < 0.16:
				c = Color(v * 0.92, v * 0.80, v * 0.76)
			elif t > 0.88:
				c = Color(v * 1.05, v * 1.06, v * 1.04)
			if y % 4 == 0 or xx % 8 == 0:
				c = Color(0.80, 0.79, 0.78)
			elif y % 4 == 3:
				c = c * 1.05
			_put(img, x, y, c)


## Clay roof tiles: courses of 3 texels running along the roof, each with a shadow under the course above,
## a body and a lit lip; tiles 4 texels wide with a groove; some tiles darker or mossy.
## Greek barrel tiles: columns of round caps over hollow pans running down the slope (texture y runs up it),
## with a bright lip and a shadow where each course overlaps the one below. Some tiles burnt dark, some mossy.
static func _tiles(img: Image) -> void:
	for y in SIZE:
		var course := y / 4
		var r := y % 4
		for x in SIZE:
			var col := x % 5
			var tile := x / 5
			var v: float = [0.7, 0.82, 0.96, 1.14, 1.02][col]  # pan, pan, cap side, cap highlight, cap
			if r == 0:
				v *= 1.1 if col >= 2 else 1.0  # the lip of the tile above
			elif r == 3:
				v *= 0.78  # shadow under the next course's lip
			var t := _h(tile, course, 20)
			var c := Color(v * (0.97 + t * 0.06), v, v)
			if t < 0.1:
				c = Color(v * 0.84, v * 0.8, v * 0.8)  # burnt tile
			elif t > 0.94 and col < 2:
				c = Color(v * 0.86, v * 0.98, v * 0.7)  # moss in the pans
			_put(img, x, y, c)


## Boards 4 texels high (or wide) with seams, grain and the odd knot.
static func _planks(img: Image, vertical: bool) -> void:
	for y in SIZE:
		for x in SIZE:
			var a := x if vertical else y
			var b := y if vertical else x
			var board := a / 4
			var v := 0.92 + sin(b * 0.45 + board * 1.7) * 0.05 + (_h(x, y, 30) - 0.5) * 0.06
			if a % 4 == 0:
				v = 0.66
			elif posmod(b - int(_h(board, 0, 31) * SIZE), SIZE) == 0:
				v = 0.72  # board end
			elif _h(board, b / 3, 32) < 0.02:
				v = 0.78  # knot
			_put(img, x, y, _grey(v))


## Dense foliage: clusters in four shades, lit from the upper left.
static func _leaves(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _noise(x, y, 4, 40) * 0.7 + _h(x, y, 41) * 0.3
			var v: float = [0.7, 0.86, 1.0, 1.12][clampi(int(n * 4.0), 0, 3)]
			_put(img, x, y, Color(v, v, v * 0.95))


## Reed thatch: straws along the slope, tied in bundles.
static func _thatch(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var v := 0.92 + (_h(x, 0, 50) - 0.5) * 0.18 + (_h(x, y / 2, 51) - 0.5) * 0.06
			if y % 8 == 0:
				v = 0.72
			elif y % 8 == 1:
				v = 1.08
			_put(img, x, y, Color(v, v * 0.98, v * 0.92))


## Dry meadow: soft patches and little blade marks (a dark stroke with a lit tip).
static func _grass(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var v := 1.0 + (_noise(x, y, 16, 60) - 0.5) * 0.1 + (_noise(x, y, 4, 61) - 0.5) * 0.06
			_put(img, x, y, Color(v, v, v * 0.97))
	for k in 140:
		var x := int(_h(k, 0, 62) * SIZE)
		var y := int(_h(k, 1, 62) * SIZE)
		var dark := Color(0.82, 0.86, 0.78)
		_put(img, x, y, dark)
		_put(img, x, posmod(y + 1, SIZE), dark)
		_put(img, x, posmod(y - 1, SIZE), Color(1.1, 1.1, 1.0))


static func _sand(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var v := 1.0 + (_noise(x, y, 8, 70) - 0.5) * 0.06
			var h := _h(x, y, 71)
			if h < 0.04:
				v = 0.9
			elif h > 0.985:
				v = 1.1
			_put(img, x, y, _grey(v))
		# ripples
	for y in range(0, SIZE, 6):
		for x in SIZE:
			if _noise(x, y, 8, 72) > 0.5:
				_put(img, x, posmod(y + int(_noise(x, 0, 16, 73) * 3), SIZE), _grey(0.93))


## Cracked limestone pavement.
## Weathered limestone: mottled light and shade, a few dark fissures, sparse lichen.
static func _rock(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _noise(x, y, 16, 80) * 0.6 + _noise(x, y, 6, 82) * 0.4
			var v: float = [0.8, 0.9, 1.0, 1.1][clampi(int(n * 4.0), 0, 3)]
			var c := _cells(x, y, 21, 83)
			if c[1] - c[0] < 0.8 and _noise(x, y, 8, 84) > 0.45:
				v = 0.66  # a fissure
			var col := _grey(v)
			if _h(x / 2, y / 2, 85) > 0.97:
				col = Color(v * 0.95, v * 0.98, v * 0.78)  # lichen
			_put(img, x, y, col)


## Earth and rock layers on the side of a terrace or cliff.
static func _cliff(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var yy := y + int(_noise(x, y, 16, 90) * 4.0)
			var band := yy / 5
			var v := 0.84 + _h(band, 0, 91) * 0.18 + (_h(x, y, 92) - 0.5) * 0.06
			if yy % 5 == 0:
				v = 0.72
			if _h(x / 3, y / 2, 93) < 0.03:
				v = 1.08  # a stone in the bank
			_put(img, x, y, _grey(v))


## Cobbles: rounded stones with dark joints and a lit top edge.
static func _cobble(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var c := _cells(x, y, 7, 100)
			var gap: float = c[1] - c[0]
			var v := 0.9 + float(posmod(int(c[2]) * 53, 13)) / 100.0
			if gap < 1.1:
				v = 0.68
			else:
				var up := _cells(x, posmod(y - 1, SIZE), 7, 100)
				if up[1] - up[0] < 1.1:
					v += 0.1
			_put(img, x, y, _grey(v))


static func _dirt(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var v := 0.96 + (_noise(x, y, 8, 110) - 0.5) * 0.12
			var h := _h(x, y, 111)
			if h < 0.02:
				v = 1.12
				_put(img, x, posmod(y + 1, SIZE), _grey(0.8))
			_put(img, x, y, _grey(v))


static func _field(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var v: float = [0.78, 0.95, 1.06, 1.0][y % 4] + (_h(x, y, 120) - 0.5) * 0.08
			_put(img, x, y, _grey(v))


## Polished slabs with faint grey veins.
static func _marble(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var v := 0.99 + _h(x / 16, y / 16, 130) * 0.04
			if x % 16 == 0 or y % 16 == 0:
				v = 0.84
			var vein := absf(_noise(x, y, 16, 131) - 0.5)
			var c := _grey(v)
			if vein < 0.02:
				c = Color(v * 0.9, v * 0.91, v * 0.95)
			_put(img, x, y, c)


## Big worn limestone flags, like an old Greek path: each slab its own shade, a lit top edge,
## dark joints with dry grass growing in them.
static func _flags(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var c := _cells(x, y, 8, 140)
			var gap: float = c[1] - c[0]
			var id := int(c[2])
			var v := 0.86 + float(posmod(id * 37, 13)) / 55.0 + (_noise(x, y, 4, 141) - 0.5) * 0.08
			var warm := float(posmod(id * 11, 5)) / 100.0  # some slabs honey, some grey
			var col := Color(v + warm, v * 0.98 + warm * 0.5, v * 0.93 - warm * 0.5)
			if gap < 1.2:
				col = Color(0.55, 0.53, 0.46)
				if _h(x, y, 142) < 0.25:
					col = Color(0.68, 0.74, 0.46)  # grass in the joint
			else:
				var up := _cells(x, posmod(y - 1, SIZE), 8, 140)
				var down := _cells(x, posmod(y + 1, SIZE), 8, 140)
				if up[1] - up[0] < 1.2:
					col = col.lightened(0.1)  # lit upper edge
				elif down[1] - down[0] < 1.2:
					col = col.darkened(0.08)
				elif _h(x, y, 143) < 0.02:
					col = col.darkened(0.12)  # pits in the stone
			_put(img, x, y, col)


## Rich dark soil, freshly worked: crumbly clods with a lit top and a shadowed foot, faint furrows,
## a few pale pebbles and bits of straw.
static func _soil(img: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var v := 0.9 + (_noise(x, y, 6, 150) - 0.5) * 0.3
			if y % 8 == 0:
				v -= 0.12  # furrow
			var c := _cells(x, y, 4, 151)
			if c[1] - c[0] < 0.9:
				v -= 0.16
			else:
				var up := _cells(x, posmod(y - 1, SIZE), 4, 151)
				if up[1] - up[0] < 0.9:
					v += 0.2  # lit top of a clod
			var col := Color(v, v * 0.96, v * 0.9)
			var r := _h(x, y, 152)
			if r < 0.012:
				col = Color(1.25, 1.2, 1.1)  # pebble
			elif r < 0.03 and x % 3 != 0:
				col = Color(1.35, 1.25, 0.8)  # straw
			_put(img, x, y, col)


# --- cards --------------------------------------------------------------------

static func _card(id: int) -> Image:
	var img := Image.create(CARD, CARD, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match id:
		Card.LEAF: _clump(img, Vector2(8, 8), Vector2(7, 7), 0.0, 200)
		Card.PINE: _clump(img, Vector2(8, 9), Vector2(7.6, 4.6), 0.0, 210, true)
		Card.OLIVE: _olive_leaves(img, 220)
		Card.BUSH: _clump(img, Vector2(8, 10), Vector2(7.5, 5.8), 0.0, 230)
		Card.TUFT: _tuft(img, 240, 7)
		Card.STALKS: _tuft(img, 250, 9, true)
		Card.BLOOM: _bloom(img)
		Card.CYPRESS: _cypress(img)
		Card.VINE: _vine(img)
		Card.STONES: _stones(img)
		Card.CLUMP: _grass_clump(img)
		Card.BROOM: _shrub(img, 300, [Color("3f4c36"), Color("55673f"), Color("7b8446"), Color("a39c4c")], [Color("e9c22e"), Color("f6dc58")], 0.36)
		Card.REED: _reeds(img)
		Card.THYME: _cushion(img)
		Card.OLEANDER: _shrub(img, 330, [Color("3a5238"), Color("527046"), Color("6f9054"), Color("94ac68")], [Color("d9668c"), Color("f2a6b8")], 0.22)
		Card.SCRUB: _shrub(img, 360, [Color("3c4a34"), Color("53653f"), Color("74824a"), Color("979a58")], [], 0.0)
		Card.FERN: _fern(img)
		Card.PLUME: _plumes(img)
		Card.AZALEA: _shrub(img, 390, [Color("2c4a34"), Color("3f6640"), Color("5b8449"), Color("7fa45a")], [Color("d8487e"), Color("f08cb0")], 0.42)
		Card.LOTUS: _lotus(img)
	img.generate_mipmaps()
	return img


## A clump of foliage: a ragged blob, four shades lit from the upper left, optional holes.
static func _clump(img: Image, c: Vector2, r: Vector2, holes: float, s: int, needles := false) -> void:
	for y in CARD:
		for x in CARD:
			var p := (Vector2(x + 0.5, y + 0.5) - c) / r
			var edge := 1.0 + (_h(x, y, s) - 0.5) * 0.45
			if p.length() > edge:
				continue
			if holes > 0.0 and p.length() > 0.35 and _h(x, y, s + 1) < holes:
				continue
			var light := -p.x * 0.18 - p.y * 0.3 + (_h(x / 2, y / 2, s + 2) - 0.5) * 0.5
			if needles:
				light += 0.15 if (y + int(_h(x / 2, 0, s + 3) * 2.0)) % 2 == 0 else -0.1
			var v: float = [0.72, 0.88, 1.0, 1.14][clampi(int((light + 0.5) * 3.2), 0, 3)]
			_put(img, x, y, Color(v, v, v * 0.94, 1.0))


## Olive foliage: many narrow leaves in short strokes, silver undersides and darker tops, with gaps
## where the twigs show through.
static func _olive_leaves(img: Image, s: int) -> void:
	for k in 70:
		var c := Vector2(1.5 + _h(k, 0, s) * 13.0, 2.0 + _h(k, 1, s) * 11.0)
		if ((c - Vector2(8, 7.5)) / Vector2(7, 6)).length() > 1.0:
			continue
		var d := Vector2i(1, 1) if _h(k, 2, s) < 0.5 else Vector2i(1, -1)
		var silver := _h(k, 3, s) < 0.35 + (8.0 - c.y) * 0.04  # more silver on the sunlit top
		var col := Color(1.2, 1.22, 1.12, 1.0) if silver else Color(0.78, 0.84, 0.72, 1.0)
		for i in 3:
			var p := Vector2i(c) + d * i
			if p.x >= 0 and p.x < CARD and p.y >= 0 and p.y < CARD:
				_put(img, p.x, p.y, col if i < 2 else col.darkened(0.1))
	for k in 5:  # twigs
		var p := Vector2i(4 + int(_h(k, 5, s) * 8.0), 7 + int(_h(k, 6, s) * 7.0))
		_put(img, p.x, p.y, Color(0.55, 0.45, 0.38, 1.0))
		_put(img, p.x, mini(p.y + 1, CARD - 1), Color(0.55, 0.45, 0.38, 1.0))


## Blades of grass growing from the bottom edge; darker at the root, lit at the tip.
static func _tuft(img: Image, s: int, blades: int, heads := false) -> void:
	for k in blades:
		var x := 2.0 + _h(k, 0, s) * 11.0
		var lean := (_h(k, 1, s) - 0.5) * 0.6
		var height := 5 + int(_h(k, 2, s) * (9.0 if heads else 7.0))
		for i in height:
			var px := clampi(int(x + lean * i), 0, CARD - 1)
			var py := CARD - 1 - i
			var v := lerpf(0.92, 1.15, float(i) / height)
			_put(img, px, py, Color(v, v, v * 0.92, 1.0))
		if heads:
			var px := clampi(int(x + lean * height), 0, CARD - 2)
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				_put(img, px + d.x, CARD - 1 - height + d.y, Color(1.18, 1.1, 0.8, 1.0))


## Five little flower heads: a light petal ring and a darker heart, tinted per instance.
static func _bloom(img: Image) -> void:
	for k in 5:
		var x := 2 + int(_h(k, 0, 260) * 11.0)
		var y := 2 + int(_h(k, 1, 260) * 8.0)
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			_put(img, x + d.x, y + d.y, Color(1.15, 1.15, 1.15, 1.0))
		_put(img, x + 1, y + 1, Color(0.8, 0.75, 0.5, 1.0))


## A cypress: a tall dark flame, lit on the left edge.
static func _cypress(img: Image) -> void:
	for y in CARD:
		var t := (y + 0.5) / CARD
		var half := 6.8 * pow(sin(PI * clampf(t * 0.98 + 0.02, 0.0, 1.0)), 0.8) * (0.55 + 0.45 * t)
		for x in CARD:
			var dx := x + 0.5 - 8.0
			if absf(dx) > half + (_h(x, y, 270) - 0.5):
				continue
			var light := -dx / maxf(half, 1.0) * 0.4 + (_h(x / 2, y, 271) - 0.5) * 0.5
			var v: float = [0.7, 0.86, 1.0, 1.12][clampi(int((light + 0.5) * 3.2), 0, 3)]
			_put(img, x, y, Color(v, v, v * 0.94, 1.0))


## A hanging strand of leaves for walls, pergolas and fences.
static func _vine(img: Image) -> void:
	for y in CARD:
		var w := 3.0 + _noise(0, y, 4, 280, CARD) * 4.0
		var cx := 8.0 + sin(y * 0.6) * 1.5
		for x in CARD:
			if absf(x + 0.5 - cx) > w or _h(x, y, 281) < 0.18:
				continue
			var v: float = [0.72, 0.9, 1.05][clampi(int(_h(x / 2, y / 2, 282) * 3.0), 0, 2)]
			_put(img, x, y, Color(v, v, v * 0.94, 1.0))


## A few stones in the grass: rounded, lit from above, with a dark foot.
static func _stones(img: Image) -> void:
	for st: Vector3 in [Vector3(5, 11, 3.6), Vector3(11, 12, 2.6), Vector3(9, 8, 2.0)]:
		for y in CARD:
			for x in CARD:
				var p := Vector2(x + 0.5 - st.x, (y + 0.5 - st.y) * 1.4) / st.z
				if p.length() > 1.0:
					continue
				var v := 1.12 if p.y < -0.35 else (0.95 if p.y < 0.45 else 0.72)
				v += (_h(x, y, 290) - 0.5) * 0.12
				_put(img, x, y, Color(v, v * 0.98, v * 0.94, 1.0))


# The wild plants carry their own colours (the others are tinted by the vertex colour), so these are drawn on white.

const SUNNY := Color(1.55, 1.25, 0.92)  # what full sun and sky do to a colour (the light in main.gd)


## A colour as it should look in full sun, undoing what the light and the shader (x1.25) do to it.
static func _own(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < CARD and y >= 0 and y < CARD:
		var l := c.srgb_to_linear()
		img.set_pixel(x, y, Color(l.r / SUNNY.r * 0.8, l.g / SUNNY.g * 0.8, l.b / SUNNY.b * 0.8, 1.0))


## Dry grass standing in a clump: blades fanning out from one root, dark below, straw above, pale at the tips.
static func _grass_clump(img: Image) -> void:
	for k in 15:
		var lean := (_h(k, 0, 300) - 0.5) * 2.0
		var tall := 8.0 + _h(k, 1, 300) * 7.0 - absf(lean) * 3.0
		var x := 8.0 + lean * 1.8
		for i in int(tall):
			var t := i / tall
			var px := int(x + lean * t * t * 4.6)
			var c := Color("7c6a38") if t < 0.25 else Color("a88f48") if t < 0.5 else Color("cbb05c") if t < 0.8 else Color("e6d28c")
			if k % 4 == 0:
				c = c.darkened(0.14)
			_own(img, px, CARD - 1 - i, c)


## A bushy shrub of upright twigs in four tones, dark inside and sunlit at the top left, with blossoms on its tips.
static func _shrub(img: Image, s: int, tones: Array, blossoms: Array, share: float) -> void:
	for k in 46:
		var a := _h(k, 0, s) * PI
		var d := sqrt(_h(k, 1, s))
		var x := int(8.0 + cos(a) * d * 7.2)
		var y := int(13.5 - sin(a) * d * 10.5)
		var light := (8.0 - x) * 0.05 + (9.0 - y) * 0.11 + (_h(k, 2, s) - 0.5) * 0.9
		var tone: Color = tones[clampi(int((light + 1.0) * 2.0), 0, 3)]
		for i in 2 + int(_h(k, 3, s) * 3.0):  # a twig: a short stroke upward
			_own(img, x + (1 if i > 2 and _h(k, 4, s) > 0.5 else 0), y - i + 2, tone)
		if blossoms and _h(k, 5, s) < share and y < 11:
			_own(img, x, y - 2, blossoms[0])
			_own(img, x + 1, y - 2, blossoms[1])
			if _h(k, 6, s) > 0.5:
				_own(img, x, y - 3, blossoms[1])


## Reeds at the water's edge: thin stalks, long leaves, dark feathery heads.
static func _reeds(img: Image) -> void:
	for k in 8:
		var x := 2.0 + k * 1.7 + (_h(k, 0, 310) - 0.5)
		var lean := (_h(k, 1, 310) - 0.4) * 0.22
		var tall := 8 + int(_h(k, 2, 310) * 6.0)
		for i in tall:
			_own(img, int(x + lean * i), CARD - 1 - i, Color("6f7c42") if i < 4 else Color("94985a") if k % 2 else Color("7f8c4e"))
		if k % 3 != 2:
			for i in 3:
				_own(img, int(x + lean * tall), CARD - 1 - tall - i, Color("7a5a4a") if i else Color("9c7a5e"))
			_own(img, int(x + lean * tall) + 1, CARD - 1 - tall, Color("5e4440"))


## A fern: fronds arching out of one heart, each with its leaflets hanging on both sides.
static func _fern(img: Image) -> void:
	for k in 7:
		var lean := (k - 3) / 3.0
		var tall := 12.0 - absf(lean) * 4.0
		for i in int(tall):
			var t := i / tall
			var x := int(8.0 + lean * (t * 7.4))
			var y := int(15.0 - sin(t * 2.0) * tall * 0.98)
			_own(img, x, y, Color("4c6c34") if t < 0.35 else Color("7ea24a"))
			if i % 2 == 0 and t > 0.2:
				var w := 2 if t < 0.7 else 1
				for d in range(1, w + 1):
					_own(img, x - d, y + d - 1, Color("5f8a40"))
					_own(img, x + d, y + d - 1, Color("456a36"))


## Silver grass: green blades with tall pale plumes nodding over them to one side.
static func _plumes(img: Image) -> void:
	for k in 12:
		var lean := (_h(k, 0, 400) - 0.5) * 1.8
		for i in 6 + int(_h(k, 1, 400) * 3.0):
			_own(img, int(8.0 + lean * (1.0 + i * i * 0.07)), CARD - 1 - i, Color("5f7a40") if i < 3 else Color("93a559") if k % 2 else Color("7a9150"))
	for k in 5:
		var x := 4.0 + k * 1.9
		var tall := 9 + int(_h(k, 2, 400) * 3.0)
		for i in range(5, tall):
			_own(img, int(x + i * 0.12), CARD - 1 - i, Color("a8a468"))
		for i in 4:
			var px := int(x + (tall + i) * 0.12 + i * i * 0.12)
			_own(img, px, CARD - 1 - tall - i, Color("dccdb0"))
			_own(img, px + 1, CARD - 1 - tall - i + 1, Color("b9a184"))


## Lotus: round leaves lying on the water, two flowers over them.
static func _lotus(img: Image) -> void:
	for l: Vector3 in [Vector3(4, 12, 3.4), Vector3(11.5, 12.6, 3.6), Vector3(8, 9.6, 2.8), Vector3(13.4, 9.4, 2.0)]:
		for y in CARD:
			for x in CARD:
				var p := Vector2(x + 0.5 - l.x, (y + 0.5 - l.y) * 1.9) / l.z
				if p.length() < 1.0:
					_own(img, x, y, Color("5c9a5e") if p.y < -0.2 else Color("3f7c50") if p.length() < 0.75 else Color("2f6448"))
	for f: Vector2i in [Vector2i(6, 6), Vector2i(12, 7)]:
		for i in 3:
			_own(img, f.x, f.y + 2 + i, Color("4a7c4a"))
		for d: Array in [[0, 0, "fbe6ea"], [-1, 0, "f0a8bc"], [1, 0, "f0a8bc"], [0, -1, "f6c4d0"], [-1, 1, "e07e9c"], [0, 1, "f0a8bc"], [1, 1, "e07e9c"], [-2, 0, "e896ae"], [2, 0, "d97394"], [0, -2, "e896ae"]]:
			_own(img, f.x + d[0], f.y + d[1], Color(d[2]))


## A low cushion of thyme: grey-green, sprinkled violet.
static func _cushion(img: Image) -> void:
	for y in range(8, CARD):
		for x in CARD:
			var p := Vector2((x - 7.5) / 7.4, (y - 15.0) / 6.4)
			if p.length() > 1.0 + (_h(x, y, 320) - 0.5) * 0.3:
				continue
			var light := -p.x * 0.3 - p.y * 0.8 + (_h(x, y, 321) - 0.5) * 0.6
			var c := Color("59643f") if light < 0.15 else Color("7c865a") if light < 0.55 else Color("9aa170")
			if _h(x, y, 322) < 0.2 and y < 14:
				c = Color("9a6fa8") if _h(x, y, 323) < 0.6 else Color("c49ccb")
			_own(img, x, y, c)
