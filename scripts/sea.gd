class_name Sea
extends RefCounted
## Shortest sea routes between water tiles. Only water joined to the open sea counts (no inland lakes).

var grid := AStarGrid2D.new()
var tiles: Array[Vector2i] = []  # open-sea tiles, in flood-fill order
var _open := PackedByteArray()  # one flag per tile, row-major
var _cols := 0
var _rows := 0
const ROOM := 0.45  # how far a straightened route keeps off the coast
const TRAIL := 12.0  # a way that led this near to something still leads to it
var _world: World
var _built := {}  # sea tiles with a quay, pier or jetty on them: ships go round
var _piers := {}  # all of those, as of world.gen _piers_gen
var _piers_gen := -1
var _blocked := Vector2i(-1, -1)  # the coarse and the fine sample that were on land when a run was last found blocked
var searches := 0  # routes that needed the search over the whole map (tests)
var _known := {}   # [tile, tile] -> [from, to, the route between them]: ships sail the same ones again and again
const KNOWN := 400  # so many at most


func _init(world: World) -> void:
	_world = world
	_cols = world.cols
	_rows = world.rows
	_open.resize(_cols * _rows)
	# flood fill from the map's corners: open sea (an island may reach one corner, never all four)
	# Mark a tile when it is queued, so each tile is looked at once.
	var todo: Array[Vector2i] = []
	for h: Vector2i in [Vector2i.ZERO, Vector2i(_cols - 1, 0), Vector2i(0, _rows - 1), Vector2i(_cols - 1, _rows - 1)]:
		if world.terrain.get(h, World.T.SAND) in World.WATER:
			_open[h.y * _cols + h.x] = 1
			todo.append(h)
			tiles.append(h)
	while todo:
		var h: Vector2i = todo.pop_back()
		for d: Vector2i in Tile.DIRS:
			var n: Vector2i = h + d
			if n.x < 0 or n.y < 0 or n.x >= _cols or n.y >= _rows:
				continue
			var i := n.y * _cols + n.x
			if _open[i] != 0:
				continue
			if world.terrain.get(n, World.T.SAND) not in World.WATER:
				_open[i] = 2
				continue
			_open[i] = 1
			tiles.append(n)
			todo.append(n)
	grid.region = Rect2i(0, 0, _cols, _rows)
	grid.cell_size = Vector2(Tile.SIZE, Tile.SIZE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	grid.update()
	for y in _rows:
		var row := y * _cols
		for x in _cols:
			if _open[row + x] != 1:
				grid.set_point_solid(Vector2i(x, y), true)


func has(h: Vector2i) -> bool:
	return h.x >= 0 and h.y >= 0 and h.x < _cols and h.y < _rows and _open[h.y * _cols + h.x] == 1


func path(from: Vector2i, to: Vector2i) -> PackedVector2Array:
	if not has(from) or not has(to):
		return PackedVector2Array()
	_go_round(from)
	return grid.get_point_path(from, to)


## Closes the sea tiles that are built on, and opens those that no longer are. A ship on one may still sail off it.
func _go_round(from: Vector2i) -> void:
	if _piers_gen != _world.gen:
		_piers_gen = _world.gen
		var were := _piers
		_piers = {}
		for b: Dictionary in _world.standing():
			if _world.types[b["type"]].has("quay") or _world.types[b["type"]].has("water"):
				for t: Vector2i in b["tiles"]:
					if has(t):
						_piers[t] = true
		if were != _piers:
			_known.clear()
	elif not _piers.has(from) and _built.size() == _piers.size():
		return  # as it was closed last time
	var now := _piers
	if _piers.has(from):
		now = _piers.duplicate()
		now.erase(from)
	for t: Vector2i in _built:
		if not now.has(t):
			grid.set_point_solid(t, false)
	for t: Vector2i in now:
		grid.set_point_solid(t, true)
	_built = now


## A free route from one point on the sea to another: the tile path, then pulled straight wherever open water
## allows, so ships cut across instead of zig-zagging from tile centre to tile centre. Empty if either end is not sea.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := Tile.from_plane(from)
	var b := Tile.from_plane(to)
	if not has(a) or not has(b):
		return PackedVector2Array()
	_go_round(a)
	if _open_run(from, to):  # nothing in between: what the search and the straightening would come to
		return PackedVector2Array([to])
	var key := [a, b]
	var was: Array = _known.get(key, [])
	if was and was[0] == from and was[1] == to:
		return was[2].duplicate()
	searches += 1
	var steps := grid.get_point_path(a, b)
	var out := _straighten(steps, from, to) if not steps.is_empty() else steps
	if _known.size() >= KNOWN:
		_known.clear()
	_known[key] = [from, to, out.duplicate()]
	return out


## The way to something that moves: on along `way`, which led to where it was a moment ago, from the first corner it can
## be seen from. Only one that got out of sight altogether is searched for again.
func follow(way: PackedVector2Array, from: Vector2, to: Vector2) -> PackedVector2Array:
	if way and way[-1].distance_to(to) < TRAIL and has(Tile.from_plane(from)) and has(Tile.from_plane(to)):
		_go_round(Tile.from_plane(from))
		if not _open_run(from, to):
			for k in way.size():
				if _open_run(way[k], to):
					var out := way.slice(0, k + 1)
					out.append(to)
					return out
	return route(from, to)


## Same corners as Tile.straighten, but a coarse sample rejects a blocked run before the 0.3 step check.
## 4.8 is a multiple of 0.3, so a coarse miss is also a miss of clear(). The runs tried after one another from one corner
## differ little, so the sample that was on land last time is looked at first.
func _straighten(pts: PackedVector2Array, from: Vector2, to: Vector2) -> PackedVector2Array:
	pts[0] = from
	if pts.size() == 1:
		pts.append(to)
	else:
		pts[pts.size() - 1] = to
	var out := PackedVector2Array()
	var i := 0
	var last := pts.size() - 1
	while i < last:
		var j := last
		_blocked = Vector2i(-1, -1)
		while j > i + 1 and not _open_run(pts[i], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j
	return out


func _open_run(a: Vector2, b: Vector2) -> bool:
	return _coarse(a, b) and clear(a, b)


func _coarse(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var side := d.orthogonal().normalized() * ROOM
	var n := int(d.length() / 4.8) + 1
	var inv := 4.8 / maxf(d.length(), 0.001)
	if _blocked.x >= 0 and _blocked.x < n and _on_land(a + d * (_blocked.x * inv), side):
		return false
	for k in n:
		if _on_land(a + d * (k * inv), side):
			_blocked.x = k
			return false
	return true


## Whether a straight run between two points stays on open sea with a little room either side.
func clear(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var side := d.orthogonal().normalized() * ROOM
	var n := int(d.length() / 0.3) + 1
	var inv := 0.3 / maxf(d.length(), 0.001)
	if _blocked.y >= 0 and _blocked.y < n and _on_land(a + d * (_blocked.y * inv), side):
		return false
	for k in n:
		if _on_land(a + d * (k * inv), side):
			_blocked.y = k
			return false
	return true


func _on_land(p: Vector2, side: Vector2) -> bool:
	return not _sea_at(p) or not _sea_at(p + side) or not _sea_at(p - side)


func _sea_at(p: Vector2) -> bool:
	var x := roundi(p.x / Tile.SIZE)
	var y := roundi(p.y / Tile.SIZE)
	return x >= 0 and y >= 0 and x < _cols and y < _rows and _open[y * _cols + x] == 1 and not _built.has(Vector2i(x, y))


## Whether a ship at p could get away: on the sea, on no quay or pier, and not shut in by any.
func is_free(p: Vector2) -> bool:
	var h := Tile.from_plane(p)
	return has(h) and not _world.occupant.has(h) and _world._open_water(h, [])


## The nearest place a ship can get away from, Vector2.INF if there is none near.
func free_spot(p: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for h in Tile.within(Tile.from_plane(p), 14):
		var q := Tile.to_plane(h)
		var d := q.distance_to(p)
		if d < best_d and has(h) and not _world.occupant.has(h) and _world._open_water(h, []):
			best = q
			best_d = d
	return best


func is_sea(p: Vector2) -> bool:
	return has(Tile.from_plane(p))


## The water tile next to a building where ships tie up, in front of its quay and in the deeper water if there is a
## choice, or Vector2i.MAX if there is none.
func dock(b: Dictionary) -> Vector2i:
	var out := Vector2i.MAX
	var best := -INF
	var mid := Tile.center(b["tiles"])
	var front := Vector2(0, 1).rotated((int(b.get("rot", 0)) % Tile.TURNS) * TAU / Tile.TURNS)
	if b.has("berth"):  # a place of others that has no harbour of ours
		return b["berth"]
	var berth := beside_pier(b)
	if berth:
		return berth[0]
	for h: Vector2i in b["tiles"]:
		for n in Tile.neighbors(h):
			if has(n) and n not in b["tiles"] and not _world.occupant.has(n):
				var to := Tile.to_plane(n) - mid
				var score := to.normalized().dot(front) * 4.0 - absf(to.dot(front.orthogonal())) * 0.2 - (1.3 if n.x != h.x and n.y != h.y else 0.0)
				if not _world.fields.is_empty():
					score += clampf(-_world.fields["coast"][n.y * _world.cols + n.x] * 0.25, 0.0, 1.0)
				if score > best:
					best = score
					out = n
	return out


## The tiles beside a harbour's pier where a ship can lie (see World.berths).
func beside_pier(b: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if b.has("type") and _world.types[b["type"]].has("quay") and b["tiles"].size() == 14:  # one from an older save may have no pier
		out = _world.berths(b["tiles"]).filter(func(t: Vector2i) -> bool: return has(t))
	return out


## The way to a harbour's dock. Beside a pier a ship comes in along it, so it lies alongside.
func to_dock(from: Vector2, b: Dictionary) -> PackedVector2Array:
	var at := dock(b)
	if at in beside_pier(b):
		var out: Vector2i = b["tiles"][13] - b["tiles"][12]
		for k: int in [2, 1]:
			var before := Tile.to_plane(at + out * k)
			if clear(before, Tile.to_plane(at)) and Tile.from_plane(from) != at:
				var way := route(from, before)
				if not way.is_empty():
					way.append(Tile.to_plane(at))
					return way
	return route(from, Tile.to_plane(at))


func has_dock(b: Dictionary) -> bool:
	return dock(b) != Vector2i.MAX
