class_name Sea
extends RefCounted
## Shortest sea routes between water tiles. Only water joined to the open sea counts (no inland lakes).

var astar := AStar2D.new()
var ids := {}  # sea Vector2i -> AStar point id
const ROOM := 0.45  # how far a straightened route keeps off the coast
var _world: World


func _init(world: World) -> void:
	_world = world
	# flood fill from the map's corners: open sea (an island may reach one corner, never all four)
	var todo: Array[Vector2i] = [Vector2i.ZERO, Vector2i(world.cols - 1, 0), Vector2i(0, world.rows - 1), Vector2i(world.cols - 1, world.rows - 1)]
	while todo:
		var h: Vector2i = todo.pop_back()
		if ids.has(h) or world.terrain.get(h, World.T.SAND) not in World.WATER:
			continue
		ids[h] = ids.size()
		astar.add_point(ids[h], Tile.to_plane(h))
		todo.append_array(Tile.neighbors(h))
	for h: Vector2i in ids:
		for n in Tile.neighbors(h):  # diagonally only where both tiles beside the step are sea too
			if ids.has(n) and ids[n] > ids[h] and ids.has(Vector2i(n.x, h.y)) and ids.has(Vector2i(h.x, n.y)):
				astar.connect_points(ids[h], ids[n])


func path(from: Vector2i, to: Vector2i) -> PackedVector2Array:
	if not ids.has(from) or not ids.has(to):
		return PackedVector2Array()
	return astar.get_point_path(ids[from], ids[to])


## A free route from one point on the sea to another: the tile path, then pulled straight wherever open water
## allows, so ships cut across instead of zig-zagging from tile centre to tile centre. Empty if either end is not sea.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := Tile.from_plane(from)
	var b := Tile.from_plane(to)
	if not ids.has(a) or not ids.has(b):
		return PackedVector2Array()
	return Tile.straighten(astar.get_point_path(ids[a], ids[b]), from, to, clear)


## Whether a straight run between two points stays on open sea with a little room either side.
func clear(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var side := d.orthogonal().normalized() * ROOM
	for k in int(d.length() / 0.3) + 1:
		var p := a + d * (k * 0.3 / maxf(d.length(), 0.001))
		for o in [Vector2.ZERO, side, -side]:
			if not ids.has(Tile.from_plane(p + o)):
				return false
	return true


func is_sea(p: Vector2) -> bool:
	return ids.has(Tile.from_plane(p))


## The water tile next to a building where ships tie up, in front of its quay and in the deeper water if there is a
## choice, or Vector2i.MAX if there is none.
func dock(b: Dictionary) -> Vector2i:
	var out := Vector2i.MAX
	var best := -INF
	var mid := Tile.center(b["tiles"])
	var front := Vector2(0, 1).rotated((int(b.get("rot", 0)) % Tile.TURNS) * TAU / Tile.TURNS)
	for h: Vector2i in b["tiles"]:
		for n in Tile.neighbors(h):
			if ids.has(n):
				var to := Tile.to_plane(n) - mid
				var score := to.normalized().dot(front) * 4.0 - absf(to.dot(front.orthogonal())) * 0.2 - (1.3 if n.x != h.x and n.y != h.y else 0.0)
				if not _world.fields.is_empty():
					score += clampf(-_world.fields["coast"][n.y * _world.cols + n.x] * 0.25, 0.0, 1.0)
				if score > best:
					best = score
					out = n
	return out


func has_dock(b: Dictionary) -> bool:
	return dock(b) != Vector2i.MAX
