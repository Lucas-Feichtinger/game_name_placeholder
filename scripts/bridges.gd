class_name Bridges
## Bridges: wherever a road runs over a river. A stone road crosses on arches with a parapet, a dirt path on a footbridge
## of planks and poles. Each tile carries one span, curved like the road drawn on land (shaders/worked.gdshaderinc) and
## rising from the bank to the deck, so any route over the water makes one connected bridge.

const CLEAR := 0.52   # how high the deck stands over the water
# in plain white light: the sun turns these greys to warm limestone
const STONE := Color("b0b4ae")
const STONE_DARK := Color("94978f")
const FLAGS := Color("bcbdb3")
const WOOD := Color("8f785c")
const WOOD_DARK := Color("635340")


static func is_bridge(world: World, h: Vector2i) -> bool:
	return world.terrain.get(h, 0) == World.T.RIVER and world.is_road(h)


## The spans in a tile, each [from, middle, to]: a quadratic curve whose ends lie on the tile's edges (or one in its
## middle, where more than two roads meet or the bridge ends). Toward land it reaches on until it stands on the bank.
static func spans(world: World, h: Vector2i) -> Array:
	var c := Tile.to_plane(h)
	var deck: float = world.water.get(h, 0.0) + CLEAR
	var ends: Array[Vector3] = []
	var on_land: Array[bool] = []
	for d in TerrainChunk.road_links(world, h):
		var p := c + Vector2(d) * Tile.SIZE * 0.5
		if is_bridge(world, h + d):
			ends.append(Vector3(p.x, (deck + world.water.get(h + d, 0.0) + CLEAR) * 0.5, p.y))
			on_land.append(false)
		else:
			var on := Vector2(d).normalized()
			var reach := 0.0
			while world.land and reach < 0.9 and world.land.bank_at(p + on * reach) < 0.45:
				reach += 0.15
			p += on * reach
			ends.append(Vector3(p.x, TerrainChunk.ground_at(world, p) + 0.02, p.y))
			on_land.append(true)
	if ends.size() == 2:
		var y := deck
		if on_land[0] and on_land[1]:
			y = 2.0 * maxf(deck, maxf(ends[0].y, ends[1].y) + 0.08) - (ends[0].y + ends[1].y) * 0.5  # a hump in the middle
		return [[ends[0], Vector3(c.x, y, c.y), ends[1]]]
	var mid := Vector3(c.x, deck, c.y)
	if ends.is_empty():
		return [[mid - Vector3(0.7, 0, 0), mid, mid + Vector3(0.7, 0, 0)]]
	return ends.map(func(e: Vector3) -> Array: return [mid, Vector3((c.x + e.x) * 0.5, deck, (c.y + e.z) * 0.5), e])


static func _point(span: Array, t: float) -> Vector3:
	return (span[0] as Vector3).lerp(span[1], t).lerp((span[1] as Vector3).lerp(span[2], t), t)


## How high the deck lies over a point, for whoever walks over it; -INF where there is no bridge.
static func deck_at(world: World, p: Vector2) -> float:
	var h := Tile.from_plane(p)
	if not world.is_road(h):
		return -INF
	var near := 0.8
	var y := -INF
	for n: Vector2i in [h] if is_bridge(world, h) else Tile.neighbors(h):
		if is_bridge(world, n):
			for span: Array in spans(world, n):
				for k in 9:
					var q := _point(span, k / 8.0)
					var d := Vector2(q.x, q.z).distance_to(p)
					if d < near:
						near = d
						y = q.y
	return y


## All the bridges on these tiles as one mesh, or null if there are none.
static func make(world: World, tiles: Array[Vector2i]) -> ArrayMesh:
	var b: Models.Builder = null
	for h in tiles:
		if is_bridge(world, h):
			if b == null:
				b = Models.Builder.new()
			var bed: float = world.water.get(h, 0.0) - 0.6
			for span: Array in spans(world, h):
				if world.occupant[h]["type"] == "road":
					_arch(b, span, bed, hash(h))
				else:
					_planks(b, span, bed, hash(h))
	return b.commit() if b else null


static func _r(i: int, s: int) -> float:
	return float(posmod(hash(Vector2i(i, s)), 1000)) / 1000.0


## A stone span: flagged deck, parapets of rough blocks, and an arch opened in both faces.
static func _arch(b: Models.Builder, span: Array, bed: float, s: int) -> void:
	const N := 10
	const HALF := 0.56
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	var under := PackedFloat32Array()
	for k in N + 1:
		var t := k / float(N)
		var p := _point(span, t)
		var along := _point(span, minf(t + 0.05, 1.0)) - _point(span, maxf(t - 0.05, 0.0))
		var side := Vector3(-along.z, 0, along.x).normalized() * HALF
		left.append(p - side)
		right.append(p + side)
		var x := (t - 0.5) / 0.36
		var crown := p.y - 0.17
		under.append(bed if absf(x) >= 1.0 else lerpf(bed + 0.45, crown, sqrt(1.0 - x * x)))
	for k in N:
		var l0 := left[k]
		var l1 := left[k + 1]
		var r0 := right[k]
		var r1 := right[k + 1]
		b.tri(l0, r1, l1, FLAGS, PixelArt.Surf.FLAGS)
		b.tri(l0, r0, r1, FLAGS, PixelArt.Surf.FLAGS)
		for e: Array in [[r0, r1, 1.0], [l1, l0, 1.0]]:
			var a: Vector3 = e[0]
			var c: Vector3 = e[1]
			var ua := under[k] if e[0] == r0 else under[k + 1]
			var uc := under[k + 1] if e[0] == r0 else under[k]
			var a2 := Vector3(a.x, ua, a.z)
			var c2 := Vector3(c.x, uc, c.z)
			b.tri(a, a2, c, STONE_DARK, PixelArt.Surf.STONE)
			b.tri(c, a2, c2, STONE_DARK, PixelArt.Surf.STONE)
		var y0 := Vector3(0, under[k] - l0.y, 0)  # the arch seen from below and through the opening
		var y1 := Vector3(0, under[k + 1] - l1.y, 0)
		if under[k] > bed or under[k + 1] > bed:
			b.tri(Vector3(l0.x, under[k], l0.z), Vector3(l1.x, under[k + 1], l1.z), Vector3(r1.x, under[k + 1], r1.z), STONE_DARK.darkened(0.2), PixelArt.Surf.PLAIN)
			b.tri(Vector3(l0.x, under[k], l0.z), Vector3(r1.x, under[k + 1], r1.z), Vector3(r0.x, under[k], r0.z), STONE_DARK.darkened(0.2), PixelArt.Surf.PLAIN)
	for side: Array in [left, right]:  # parapets: blocks of uneven length, a coping stone here and there standing higher
		var k := 0
		while k < N:
			var run := 1 + int(_r(k + s % 97, 3) * 1.9)
			var a: Vector3 = side[k]
			var c: Vector3 = side[mini(k + run, N)]
			var d := c - a
			var tall := 0.2 + _r(k + s % 89, 5) * 0.07
			var basis := Basis.looking_at(d.normalized(), Vector3.UP)
			b.slab(Vector3(0.15, tall, d.length() * 0.97), Transform3D(basis, (a + c) * 0.5 + Vector3(0, tall * 0.5 - 0.02, 0)), STONE.darkened(_r(k + s % 83, 7) * 0.12), PixelArt.Surf.PLAIN)
			k += run


## A wooden span: planks laid across two beams on poles, with a handrail.
static func _planks(b: Models.Builder, span: Array, bed: float, s: int) -> void:
	const HALF := 0.42
	var length := 0.0
	for k in 8:
		length += _point(span, k / 8.0).distance_to(_point(span, (k + 1) / 8.0))
	var n := maxi(3, roundi(length / 0.17))
	for k in n:
		var t := (k + 0.5) / n
		var p := _point(span, t)
		var along := (_point(span, minf(t + 0.05, 1.0)) - _point(span, maxf(t - 0.05, 0.0))).normalized()
		var basis := Basis.looking_at(along, Vector3.UP) * Basis(Vector3.UP, (_r(k + s % 71, 2) - 0.5) * 0.12)
		b.slab(Vector3(HALF * 2.0 * (0.94 + _r(k + s % 67, 3) * 0.14), 0.055, length / n * 0.84), Transform3D(basis, p), WOOD.darkened(_r(k + s % 61, 4) * 0.22), PixelArt.Surf.PLAIN)
	var posts := maxi(1, roundi(length / 0.8))
	for e in [-1.0, 1.0]:
		var last := Vector3.INF
		for k in posts + 1:
			var t := clampf(k / float(posts), 0.04, 0.96)
			var p := _point(span, t)
			var along := (_point(span, minf(t + 0.05, 1.0)) - _point(span, maxf(t - 0.05, 0.0))).normalized()
			var foot: Vector3 = p + Vector3(-along.z, 0, along.x).normalized() * e * (HALF - 0.03)
			b.box(Vector3(0.075, foot.y + 0.36 - bed, 0.075), Vector3(foot.x, bed, foot.z), WOOD_DARK, 0.0, PixelArt.Surf.PLAIN)
			var top := foot + Vector3(0, 0.32, 0)
			if last != Vector3.INF:
				var d := top - last
				b.slab(Vector3(0.05, 0.05, d.length() + 0.04), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (top + last) * 0.5), WOOD, PixelArt.Surf.PLAIN)
				b.slab(Vector3(0.06, 0.07, d.length() + 0.04), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (top + last) * 0.5 - Vector3(0, 0.38, 0)), WOOD_DARK, PixelArt.Surf.PLAIN)
			last = top
