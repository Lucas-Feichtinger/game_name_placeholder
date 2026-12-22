extends SceneTree
## Four full tier 2 towns on the fixed map, Thera and Naxos, Lianhua and Yushan, that live off what their ships bring
## (plans/shipping-tier-2.md): thirty minutes with nothing missing, then the clay ship is taken away and the red ! has to
## come in time. Real islands, real sea lanes and plans; only the carriers on land are left out (goods go straight to store).
## Run: godot --headless --path . --script res://tests/test_four_towns.gd   (exit code = number of failures)

const TownPlan := preload("res://tests/town_plan.gd")
const Supply := preload("res://scripts/supply.gd")
const THERA := 0
const NAXOS := 1
const LIANHUA := 3
const YUSHAN := 4
const MELOS := 5
const STEP := 0.25  # seconds a ship moves at a time

class Ships:
	var ships: Array = []

	func own_ships() -> Array:
		return ships

	func on_route(_s: Ship) -> bool:
		return true

class Game:
	extends Node
	var world: World
	var economy: Economy
	var fleet := Ships.new()

var failures := 0
var game := Game.new()
var w: World
var e: Economy
var sea: Sea
var supply: RefCounted
var harbour := {}  # island -> its harbour
var spots := {}    # island -> its tiles, nearest to the middle of town first
var low := {}      # good -> [island, least it ever had]


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	w = World.new()
	w.load_types()
	w.generate(42, 502, 135)
	e = Economy.new(w)
	sea = Sea.new(w)
	game.world = w
	game.economy = e
	supply = Supply.new(game)
	# what each town makes and what it waits for, worked out from the rules sheet
	var naxos := TownPlan.sized(2, 24, ["clay", "olives", "bread", "chitons"])
	var yushan := TownPlan.sized(12, 24, ["silk", "ceramics", "incense"])
	var to_naxos: Dictionary = naxos[2].duplicate()
	to_naxos.erase("clay")
	var thera := TownPlan.sized(2, 24, ["clay"], to_naxos)
	var lianhua := TownPlan.sized(12, 24, ["clay"], yushan[2])
	var clay := {THERA: thera[2]["clay"], NAXOS: naxos[2]["clay"], LIANHUA: lianhua[2]["clay"]}
	var melos := TownPlan.sized(1, 4, [], {"clay": (clay[THERA] + clay[NAXOS] + clay[LIANHUA]) * 1.6})  # potters and kilns use more than their towns need until the stores are full
	print("  clay a minute: ", clay, ", to Naxos ", to_naxos, ", to Yushan ", yushan[2])
	for t: Array in [[THERA, thera], [NAXOS, naxos], [LIANHUA, lianhua], [YUSHAN, yushan], [MELOS, melos]]:
		_build(t[0], t[1][0], t[1][1])
	if failures:
		print("tests: %d failure(s)" % failures)
		quit(failures)
		return
	for b: Dictionary in w.buildings:
		if w.is_house(b["type"]):
			b["residents"] = e.max_residents(b["tier"], false)
	for i: int in harbour:
		for g in ["fish", "olives", "bread", "chitons", "pottery", "clay", "rice", "salt", "incense", "silk", "ceramics", "bamboo"]:
			e.isle(i).stock[g] = 40.0

	# the routes, as a player would plan them: how much of a load each stop gets
	_ship("trade", [MELOS, THERA, NAXOS], [["clay", 0, 80, 1, 40], ["clay", 0, 0, 2, Ship.ALL]])
	_ship("trade", [THERA, NAXOS], [["olives", 0, 40, 1, Ship.ALL], ["bread", 0, 40, 1, Ship.ALL], ["chitons", 0, 40, 1, Ship.ALL]])
	var clay_east := _ship("trade", [MELOS, LIANHUA], [["clay", 0, 80, 1, Ship.ALL]])
	_ship("junk", [LIANHUA, YUSHAN], [["silk", 0, 40, 1, Ship.ALL], ["ceramics", 0, 40, 1, Ship.ALL], ["incense", 0, 40, 1, Ship.ALL]])
	var gold := e.gold
	_run(5 * 60, false)
	gold = e.gold
	_run(30 * 60, true)
	var net := (e.gold - gold) / 30.0
	print("  thirty minutes: %+.0f gold a minute, least in store: %s" % [net, low])
	check(net > 0.0, "four supplied towns make money")
	for i: int in harbour:
		print("  %s: %s people, gets %s" % [w.islands[i]["name"], e.isle(i).have, _worst(i)])
		for b: Dictionary in w.buildings:
			if b["island"] == i and w.types[b["type"]].has("produce") and (e.speed(b) < 0.99 or b.get("status", "") != "Working"):
				print("    %s: %d%%, %s" % [b["type"], e.speed(b) * 100, b.get("status", "")])

	# one route less
	game.fleet.ships.erase(clay_east)
	clay_east.free()
	var warned := -1.0
	var empty := -1.0
	for t in 60 * 60:
		_second()
		supply.look(LIANHUA)
		if warned < 0.0 and "clay" in supply.shortage(LIANHUA).to_lower():
			warned = t / 60.0
			print("  the warning: ", supply.shortage(LIANHUA))
		if e.isle(LIANHUA).stock.get("clay", 0.0) < 0.5:
			empty = t / 60.0
			break
	print("  without the clay ship: the red ! after %.1f minutes, no clay after %.1f" % [warned, empty])
	check(warned >= 0.0 and empty - warned >= 5.0, "the red ! comes at least 5 minutes before the clay is gone")
	print("tests: %d failure(s)" % failures)
	for s: Ship in game.fleet.ships:
		s.free()
	game.free()
	quit(failures)


## One second of the game: economy, instant carriers, ships.
func _second() -> void:
	e.tick(1.0)
	for b: Dictionary in w.buildings:
		var held: Dictionary = b.get("held", {})
		if held:
			var stock := e.isle(b["island"]).stock
			for g: String in held:
				stock[g] = maxf(stock.get(g, 0.0), minf(stock.get(g, 0.0) + held[g], e.capacity(b["island"])))
				held[g] = 0.0
	for s: Ship in game.fleet.ships:
		for k in int(1.0 / STEP):
			s._process(STEP)


func _run(seconds: int, strict: bool) -> void:
	for t in seconds:
		_second()
		if strict and t % 60 == 0:
			for i: int in harbour:
				var worst := _worst(i)
				check(worst[0] >= 0.99, "minute %d: %s gets only %d%% of its %s" % [t / 60, w.islands[i]["name"], worst[0] * 100, worst[1]])
				supply.look(i)
				check(supply.shortage(i) == "", "minute %d: %s warns: %s" % [t / 60, w.islands[i]["name"], supply.shortage(i)])
		if strict:
			for i: int in harbour:
				for g: String in e.isle(i).stock:
					var key := "%s %s" % [w.islands[i]["name"], g]
					if g in ["clay", "olives", "bread", "chitons", "silk", "ceramics", "incense"] and (i in [NAXOS, YUSHAN] or g == "clay"):
						low[key] = snappedf(minf(low.get(key, INF), e.isle(i).stock[g]), 0.1)


## The need that is met worst in a town: [share, its name].
func _worst(i: int) -> Array:
	var out := [1.0, ""]
	for b: Dictionary in w.buildings:
		if b["island"] == i and w.is_house(b["type"]):
			for g: String in e.tiers[b["tier"]]["needs"]:
				if not e.tiers[b["tier"]]["needs"][g].get("optional", false):
					var met := e.need_met(b, g)
					if met < out[0]:
						out = [met, g]
	return out


# --- building the towns ------------------------------------------------------------------

func _build(i: int, houses: Dictionary, make: Dictionary) -> void:
	w.claim_island(i)
	var east := w.region(i) == "east"
	var town := _middle(i)
	var tiles: Array = w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == i)
	tiles.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return Tile.distance(p, town) < Tile.distance(q, town))
	spots[i] = tiles
	harbour[i] = _put(i, "warehouse")
	check(not harbour[i].is_empty() and sea.has_dock(harbour[i]), "%s has a harbour" % w.islands[i]["name"])
	for id: String in ["shrine", "jiaodi"] if east else ["temple"] + (["agora"] if houses.has(2) else []):
		_put(i, id)
	var tiers := houses.keys()
	tiers.sort()
	tiers.reverse()
	for t: int in tiers:
		for k in houses[t]:
			var h := _put(i, "jadehouse" if east else "house")
			if h:
				h["tier"] = t
	for id: String in make:
		if not w.types[id].has("produce"):
			continue
		for k in make[id]:
			var b := _put(i, id)
			var area: Dictionary = w.types[id].get("area", {})
			if b and area and area["module"] != "trees":
				for n in area["tiles"]:
					_put(i, area["module"], w.hub(b))
	for id in ["storehouse", "storehouse"]:
		_put(i, id)
	print("  %s: houses %s, works %s" % [w.islands[i]["name"], houses, make])


## Where the most land to build on lies close together.
func _middle(i: int) -> Vector2i:
	var best := Vector2i.ZERO
	var most := -1
	for h: Vector2i in w.island:
		if w.island[h] == i and h.x % 4 == 0 and h.y % 4 == 0:
			var n := 0
			for d: Vector2i in Tile.within(h, 11):
				if w.island.get(d, -1) == i and w.terrain[d] in World.BUILDABLE:
					n += 1
			if n > most:
				best = h
				most = n
	return best


## Puts a building on the nearest place to the middle of town, or to `near`, where the rules allow it.
func _put(i: int, id: String, near := Vector2i.MAX) -> Dictionary:
	var area: Dictionary = w.types[id].get("area", {})
	var list: Array = spots[i] if near == Vector2i.MAX else Tile.within(near, w.types[w.types[id]["module_of"]]["area"]["radius"])
	for h: Vector2i in list:
		if w.occupant.has(h) or not w.terrain.has(h):
			continue
		for rot in (4 if w.types[id].has("requires") or w.types[id].has("quay") else 1):
			if w.check(id, h, rot) == "" and (area.is_empty() or area["module"] == "trees" or _room(h, area)):
				return w.place(id, h, rot)
	check(false, "%s has no place left for %s" % [w.islands[i]["name"], id])
	return {}


## Whether a farm here still finds land for its fields.
func _room(h: Vector2i, area: Dictionary) -> bool:
	var free := 0
	for t: Vector2i in Tile.within(h, area["radius"] - 1):
		if w.terrain.get(t, -1) in World.BUILDABLE and not w.occupant.has(t):
			free += 1
	return free >= area["tiles"] * w.types[area["module"]]["footprint"].size() * 2


# --- ships ---------------------------------------------------------------------------------

## A ship with its route. `loads`: [good, stop that loads it, how much, stop that gets it, how much of it].
func _ship(kind: String, isles: Array, loads: Array) -> Ship:
	var s := Ship.new()
	s.set_kind(kind)
	s.stops = isles.map(func(i: int) -> Dictionary: return harbour[i])
	s.plans = isles.map(func(_i: int) -> Dictionary: return Ship.new_plan())
	for l: Array in loads:
		if l[2]:
			s.set_aboard(l[1], l[0], l[2])
			s.set_keep(l[1], l[0], 20)  # a plan that takes everything starves the town it comes from
		s.set_ashore(l[3], l[0], l[4])
	var at := Tile.to_plane(sea.dock(s.stops[0]))
	s.position = Vector3(at.x, 0, at.y)
	s.arrived.connect(func(o: Ship) -> void:
		e.trade(o, o.leg)
		o.wait = Ship.LOAD_TIME)
	s.departed.connect(func(o: Ship) -> void:
		o.leg = (o.leg + 1) % o.stops.size()
		o.path = sea.to_dock(o.plane_pos(), o.stops[o.leg]))
	e.trade(s, 0)
	s.wait = Ship.LOAD_TIME
	game.fleet.ships.append(s)
	return s
