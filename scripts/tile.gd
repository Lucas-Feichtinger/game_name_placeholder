class_name Tile
## Square-tile grid math (the map was hexes until 2026-12-18).
## Tiles are Vector2i(x, y) on the ground plane: plane x = world x, plane y = world z. A tile is SIZE across.
## Eight neighbours: four across the edges, four across the corners (diagonal moves cost √2).

const SIZE := 1.6            # a tile's side: about the area of the old hexes, so islands and buildings kept their size
const W := SIZE              # width of a tile (old name, still used for "half a tile" and speeds per tile)
const ROW := SIZE            # distance between rows
const SIDES := 4             # edges (and corners) of a tile
const TURNS := 4             # a building turns in 90° steps; TURNS..2*TURNS-1 are the mirrored turns
## Neighbour across edge i, which runs from corner i to corner i+1 (corner 0 top left, clockwise).
const EDGES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
]


static func to_plane(h: Vector2i) -> Vector2:
	return Vector2(h) * SIZE


static func to_world(h: Vector2i, y := 0.0) -> Vector3:
	var p := to_plane(h)
	return Vector3(p.x, y, p.y)


static func from_plane(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x / SIZE), roundi(p.y / SIZE))


## Turn an offset around (0, 0) by 90-degree steps (x toward y, the way buildings turn).
static func rotate(h: Vector2i, steps: int) -> Vector2i:
	for i in posmod(steps, TURNS):
		h = Vector2i(-h.y, h.x)
	return h


## Distance in tiles, rounded: straight and diagonal steps measured as they really are, so reaches are round.
static func distance(a: Vector2i, b: Vector2i) -> int:
	return roundi(Vector2(a - b).length())


static func neighbors(h: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in DIRS:
		out.append(h + d)
	return out


## All tiles within distance n of h (h included): a round patch.
static func within(h: Vector2i, n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r2 := (n + 0.5) * (n + 0.5)
	for dy in range(-n, n + 1):
		for dx in range(-n, n + 1):
			if dx * dx + dy * dy < r2:
				out.append(h + Vector2i(dx, dy))
	return out


## Corner i (0 = top left, clockwise) of the tile centered at plane point c, scaled by s.
static func corner(c: Vector2, i: int, s := 1.0) -> Vector2:
	const K := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	return c + K[posmod(i, SIDES)] * (SIZE * 0.5 * s)


## Which corner sector an offset from a tile's middle points into: i, between corners i and i+1.
static func sector(off: Vector2) -> int:
	return posmod(int(floor((rad_to_deg(atan2(off.y, off.x)) + 135.0) / 90.0)), SIDES)


## Plane center of a group of tiles (a building's footprint).
static func center(tiles: Array) -> Vector2:
	var c := Vector2.ZERO
	for h: Vector2i in tiles:
		c += to_plane(h)
	return c / tiles.size()


## A tile path made walkable: its ends moved onto the exact start and goal, then pulled straight wherever
## clear(a, b) says a straight run is free, so ships and soldiers cut across instead of zig-zagging.
static func straighten(pts: PackedVector2Array, from: Vector2, to: Vector2, clear: Callable) -> PackedVector2Array:
	pts[0] = from
	if pts.size() == 1:
		pts.append(to)
	else:
		pts[pts.size() - 1] = to
	var out := PackedVector2Array()
	var i := 0
	while i < pts.size() - 1:
		var j := pts.size() - 1
		while j > i + 1 and not clear.call(pts[i], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j
	return out
