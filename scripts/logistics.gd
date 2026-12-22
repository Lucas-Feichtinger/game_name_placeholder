class_name Logistics
extends RefCounted
## Carriers, as in Anno: every harbour and warehouse sends out its carriers to the workplaces in its reach.
## A carrier walks there (quicker on roads), takes what the building has made and carries it back into the
## island's storage. Call tick() every frame with game time.
## shortcut: carriers in transit are not saved; after loading, the goods they carried are gone. Wagons come later.

signal carrier_moved(c: Dictionary)  # a carrier was added, turned round or finished ("done")

const LOAD := 4.0          # goods one carrier takes
const DISPATCH_EVERY := 0.5

var world: World
var economy: Economy
## Each: {home, target: buildings; path: Array[Vector2i]; at: float, how far along the path (tiles);
##        back: bool, on the way home; load: {good: amount}; done: bool}
var carriers: Array[Dictionary] = []
var _clock := 0.0
var _busy := {}     # depot pid -> carriers out
var _paths := {}    # "depot:shop" -> {path, tiles, box, depot, shop}
var _waiting: Array[Dictionary] = []  # chosen pairs whose path is not ready yet
var _made := 0      # new paths this frame


func _init(w: World, e: Economy) -> void:
	world = w
	economy = e
	world.changed.connect(_on_changed)


func tick(dt: float) -> void:
	_made = 0
	_serve_waiting()
	_clock += dt
	if _clock >= DISPATCH_EVERY:
		_clock = 0.0
		_dispatch()
	for c in carriers.duplicate():
		if not _exists(c["home"]):
			_finish(c)
		elif not c["back"] and not _exists(c["target"]):
			_turn(c)  # the workplace was torn down: go home empty
		else:
			_walk(c, dt)


## Where a carrier is now: the tiles it is between and how far (0..1) from the first to the second.
func where(c: Dictionary) -> Array:
	var path: Array[Vector2i] = c["path"]
	if path.is_empty():
		var h: Vector2i = world.hub(c["home"])
		return [h, h, 0.0]
	var k := mini(int(c["at"]), path.size() - 1)
	return [path[k], path[mini(k + 1, path.size() - 1)], c["at"] - k]


func _exists(b: Dictionary) -> bool:
	return is_same(world.occupant.get(b["tiles"][0]), b)


func _walk(c: Dictionary, dt: float) -> void:
	var path: Array[Vector2i] = c["path"]
	if path.is_empty():
		return  # path not ready yet: wait a frame or two
	while dt > 0.0:
		var k := int(c["at"])
		if k >= path.size() - 1:
			_arrive(c)
			return
		var t := world.walk_time(path[k + 1])
		if path[k].x != path[k + 1].x and path[k].y != path[k + 1].y:
			t *= 1.4142  # a diagonal step is longer, as the route finder counts it
		var step := minf(dt / t, k + 1 - c["at"])
		c["at"] += step
		dt -= step * t


func _arrive(c: Dictionary) -> void:
	if not c["back"]:
		var held: Dictionary = c["target"].get("held", {})
		var room := LOAD
		for g in held.keys():
			var n := minf(held[g], room)
			if n > 0.0:
				c["load"][g] = c["load"].get(g, 0.0) + n
				held[g] -= n
				room -= n
		_turn(c)
		return
	var s := economy.isle(c["home"]["island"])
	for g in c["load"]:
		var had: float = s.stock.get(g, 0.0)
		s.stock[g] = maxf(had, minf(had + c["load"][g], economy.capacity(c["home"]["island"])))  # what is brought over the cap is lost
	_finish(c)


func _turn(c: Dictionary) -> void:
	c["target"]["claimed"] = false
	var path: Array[Vector2i] = []
	path.assign(c["path"].slice(0, int(c["at"]) + 1))
	path.reverse()
	c["path"] = path
	c["at"] = 0.0
	c["back"] = true
	carrier_moved.emit(c)


func _finish(c: Dictionary) -> void:
	if not c["back"]:
		c["target"]["claimed"] = false
	c["done"] = true
	carriers.erase(c)
	var pid: int = c["home"].get("_pid", -1)
	_busy[pid] = maxi(0, int(_busy.get(pid, 0)) - 1)
	carrier_moved.emit(c)


## Sends idle carriers to the workplace in reach with the most goods waiting.
func _dispatch() -> void:
	world.ensure_index()
	for d in world.depots():
		var def: Dictionary = world.types[d["type"]]
		if int(_busy.get(d.get("_pid", -1), 0)) >= int(def["carriers"]):
			continue
		var best := {}
		var most := 0.0
		var hub := world.hub(d)
		var cap := economy.capacity(d["island"])
		var stock := economy.isle(d["island"]).stock
		for b in world.shops_on(d["island"]):
			if b.get("claimed", false) or Tile.distance(hub, world.hub(b)) > def["reach"]:
				continue
			var n := 0.0
			for g in b.get("held", {}):
				if stock.get(g, 0.0) < cap:
					n += b["held"][g]
			if n >= 1.0 and n > most:
				most = n
				best = b
		if best.is_empty():
			continue
		var key := _pair(d, best)
		if not _paths.has(key) and _made >= 1:
			best["claimed"] = true
			_waiting.append({"home": d, "target": best})
			_hold(d, 1)  # a queued trip counts as a carrier out, so the depot can't queue past its carriers
			continue
		var path := _path_for(d, best)
		if path.is_empty():
			continue
		_send(d, best, path)


func _send(d: Dictionary, best: Dictionary, path: Array[Vector2i]) -> void:
	best["claimed"] = true
	var c := {"home": d, "target": best, "path": path, "at": 0.0, "back": false, "load": {}, "done": false}
	carriers.append(c)
	var pid: int = d.get("_pid", -1)
	_busy[pid] = int(_busy.get(pid, 0)) + 1
	carrier_moved.emit(c)


func _hold(d: Dictionary, n: int) -> void:
	var pid: int = d.get("_pid", -1)
	_busy[pid] = maxi(0, int(_busy.get(pid, 0)) + n)


func _pair(d: Dictionary, b: Dictionary) -> String:
	return "%d:%d" % [d.get("_pid", -1), b.get("_pid", -1)]


func _path_for(d: Dictionary, b: Dictionary) -> Array[Vector2i]:
	world.ensure_index()
	var key := _pair(d, b)
	if _paths.has(key):
		return _paths[key]["path"]
	if _made >= 1:
		return [] as Array[Vector2i]
	var path := world.walk_path(world.hub(d), world.hub(b))
	_made += 1
	if path.is_empty():
		return path
	var tiles := {}
	for h in path:
		tiles[h] = true
	var a := path[0]
	var z := path[path.size() - 1]
	var box := Rect2i(mini(a.x, z.x) - 4, mini(a.y, z.y) - 4, absi(a.x - z.x) + 9, absi(a.y - z.y) + 9)
	_paths[key] = {"path": path, "tiles": tiles, "box": box, "depot": d, "shop": b}
	return path


func _serve_waiting() -> void:
	if _waiting.is_empty():
		return
	_waiting.sort_custom(func(x, y): return Tile.distance(world.hub(x["home"]), world.hub(x["target"])) < Tile.distance(world.hub(y["home"]), world.hub(y["target"])))
	var left: Array[Dictionary] = []
	var sent := false
	for w in _waiting:
		var d: Dictionary = w["home"]
		var b: Dictionary = w["target"]
		if not _exists(d) or not _exists(b):
			_hold(d, -1)
			if _exists(b):
				b["claimed"] = false
			continue
		if sent or _made >= 1:
			left.append(w)
			continue
		var path := _path_for(d, b)
		_hold(d, -1)  # leaves the queue: _send counts it again as a carrier out
		if path.is_empty():
			b["claimed"] = false
			continue
		_send(d, b, path)
		sent = true
	_waiting = left


func cached_path(d: Dictionary, b: Dictionary) -> Array:
	world.ensure_index()
	var key := _pair(d, b)
	return _paths[key]["path"] if _paths.has(key) else []


func remember_path(d: Dictionary, b: Dictionary) -> Array[Vector2i]:
	return _path_for(d, b)


func _on_changed(tiles: Array) -> void:
	var drop: Array[String] = []
	for key in _paths:
		var e: Dictionary = _paths[key]
		var d: Dictionary = e["depot"]
		var b: Dictionary = e["shop"]
		if not _exists(d) or not _exists(b):
			drop.append(key)
			continue
		var gone := false
		for t in tiles:
			if e["tiles"].has(t):
				gone = true
				break
			if e["box"].has_point(t) and (world.road_touch.has(t) or world.is_road(t)):
				gone = true
				break
			if t in d["tiles"] or t in b["tiles"]:
				gone = true
				break
		if gone:
			drop.append(key)
	for key in drop:
		_paths.erase(key)
	var keep: Array[Dictionary] = []
	for w in _waiting:
		if _exists(w["home"]) and _exists(w["target"]):
			keep.append(w)
			continue
		_hold(w["home"], -1)
		if _exists(w["target"]):
			w["target"]["claimed"] = false
	_waiting = keep
