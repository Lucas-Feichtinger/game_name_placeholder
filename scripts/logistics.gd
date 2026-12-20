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


func _init(w: World, e: Economy) -> void:
	world = w
	economy = e


func tick(dt: float) -> void:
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
	var k := mini(int(c["at"]), path.size() - 1)
	return [path[k], path[mini(k + 1, path.size() - 1)], c["at"] - k]


func _exists(b: Dictionary) -> bool:
	return is_same(world.occupant.get(b["tiles"][0]), b)


func _walk(c: Dictionary, dt: float) -> void:
	var path: Array[Vector2i] = c["path"]
	while dt > 0.0:
		var k := int(c["at"])
		if k >= path.size() - 1:
			_arrive(c)
			return
		var t := world.walk_time(path[k + 1])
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
	carrier_moved.emit(c)


## Sends idle carriers to the workplace in reach with the most goods waiting.
func _dispatch() -> void:
	for d in world.buildings:
		var def: Dictionary = world.types[d["type"]]
		if not def.has("carriers") or carriers.filter(func(c): return is_same(c["home"], d)).size() >= def["carriers"]:
			continue
		var best := {}
		var most := 0.0
		var hub := world.hub(d)
		var cap := economy.capacity(d["island"])
		var stock := economy.isle(d["island"]).stock
		for b in world.buildings:
			if b["island"] != d["island"] or b.get("claimed", false) or Tile.distance(hub, world.hub(b)) > def["reach"]:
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
		var path := world.walk_path(hub, world.hub(best))
		if path.is_empty():
			continue
		best["claimed"] = true
		var c := {"home": d, "target": best, "path": path, "at": 0.0, "back": false, "load": {}, "done": false}
		carriers.append(c)
		carrier_moved.emit(c)
