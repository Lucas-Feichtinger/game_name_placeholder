extends SceneTree
## A player who starts with nothing but the gold and wood of a new game on a generated map and builds up: Helots,
## Perioikoi, a clay island, Spartiates, then the Jade isles up to artisans who have all they want. It pays for everything,
## waits for locks, people, carriers and ships, and says how long each step took and what it waited for. So a change to
## the rules sheet that gets a player stuck, or makes a step endless, shows up here.
## Run: godot --headless --path . --script res://tests/test_player.gd [-- seed shape]   (exit code = number of failures)

const EVERY := 3        # seconds between two things it does on an island: a calm player
const MOST := 5 * 3600  # it gives up after so many seconds
const HOME := 0
const RESERVE := 150.0  # gold it doesn't spend
const LIMITS := {"first Perioikoi": 20, "a trireme": 95, "clay island": 100, "first Spartiates": 115, "Jade isles": 135,
	"first artisans": 170, "artisans with everything": 205, "copper tools": 230, "an olive press": 235}  # minutes, half as much again as five maps took on 2026-12-22

var failures := 0
var w: World
var e: Economy
var sea: Sea
var log_: Logistics
var yards: Shipyard
var ships: Array = []
var time := 0
var spent := [0, 0, 0]  # microseconds: economy, carriers and ships, thinking
var done := {}      # milestone -> minute
var waited := {}    # what for -> seconds
var towns := {}     # island -> {harbour, middle, tiles}
var tried := {}     # "island id" -> number of buildings when no place was found
var trip := {}      # the settling ship under way: {ship, island, tiles}
var clay_isle := -1
var jade_isle := -1
var maker := {}     # "west good" -> building


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	w = World.new()
	w.load_types()
	w.make_map(World.map_of({"seed": int(args[0]) if args else 3, "size": 1, "island_size": 1, "fertile": 1, "variety": 1, "shape": int(args[1]) if args.size() > 1 else 0}))
	e = Economy.new(w)
	sea = Sea.new(w)
	log_ = Logistics.new(w, e)
	yards = Shipyard.new(w, e, sea)
	yards.launch = _launch
	var rules := World.rules()
	e.gold = rules.get_value("start", "gold")
	e.isle(HOME).stock["wood"] = float(rules.get_value("start", "wood"))
	for id: String in w.types:
		for side in ["west", "east"]:
			if w.types[id].get("region", "west") in [side, "any"]:
				for g: String in w.types[id].get("produce", {}).get("out", {}):
					if not maker.has(side + g):
						maker[side + g] = id
	clay_isle = _nearest(func(i: int) -> bool: return "clay" in w.islands[i]["fertility"])
	jade_isle = _nearest(func(i: int) -> bool: return "mulberry" in w.islands[i]["fertility"])
	var spot := _harbour_spot(HOME)
	e.pay("warehouse", HOME)
	_settle(HOME, w.place("warehouse", spot[0], spot[1]))
	var began := Time.get_ticks_msec()
	var last := 0
	while time - last < 60 * 60 and time < MOST and e.gold > -1500.0 and not done.has_all(LIMITS.keys()):
		var before := done.size()
		_second()
		if time % EVERY == 0:
			var t := Time.get_ticks_usec()
			for i: int in towns.keys():
				_think(i)
			_voyages()
			spent[2] += Time.get_ticks_usec() - t
		if done.size() > before:
			last = time
		if time % 900 == 0:
			_report()
	_report()
	print("  milestones (minutes): ", done)
	var list := waited.keys()
	list.sort_custom(func(a: String, b: String) -> bool: return waited[a] > waited[b])
	for k: String in list.slice(0, 14):
		print("  waited %4d min: %s" % [waited[k] / 60, k])
	print("  played %d minutes in %.0f s: economy %.0f, carriers and ships %.0f, thinking %.0f" % [time / 60, (Time.get_ticks_msec() - began) / 1000.0, spent[0] / 1e6, spent[1] / 1e6, spent[2] / 1e6])
	for m: String in LIMITS:
		check(done.get(m, INF) <= LIMITS[m], "%s within %d minutes: %s" % [m, LIMITS[m], done.get(m, "never")])
	print("tests: %d failure(s)" % failures)
	for s: Ship in ships:
		s.free()
	quit(failures)


func _second() -> void:
	time += 1
	var t0 := Time.get_ticks_usec()
	e.fleet_upkeep = ships.reduce(func(sum: float, s: Ship) -> float: return sum + Ship.upkeep(s.kind), 0.0)
	e.tick(1.0)
	yards.tick(1.0)
	var t1 := Time.get_ticks_usec()
	spent[0] += t1 - t0
	for k in 4:
		log_.tick(0.25)
		for s: Ship in ships:
			s._process(0.25)
	spent[1] += Time.get_ticks_usec() - t1


func _mark(what: String) -> void:
	if not done.has(what):
		done[what] = snappedf(time / 60.0, 0.1)
		print("  %5.1f min: %s, %d gold %+.0f" % [time / 60.0, what, e.gold, e.income])


func _report() -> void:
	for i: int in towns:
		var s := e.isle(i)
		print("  [%3d min] %s: people %s of %s jobs, gold %d %+.0f, wood %d poros %d poles %d earth %d clay %d; %s" % [time / 60, w.islands[i]["name"], s.have, s.need, e.gold, e.income,
			s.stock.get("wood", 0), s.stock.get("poros", 0), s.stock.get("poles", 0), s.stock.get("rammed_earth", 0), s.stock.get("clay", 0), towns[i].get("why", "")])


# --- what to do next ----------------------------------------------------------------------

## One thing on one island: whatever comes first in the list and isn't there yet. "" when something was done.
func _think(i: int) -> void:
	var why := _next(i)
	towns[i]["why"] = why
	if why:
		var k := "%s: %s" % [w.islands[i]["name"], why]
		waited[k] = waited.get(k, 0) + EVERY


func _next(i: int) -> String:
	var east := w.region(i) == "east"
	var houses := {}
	var filling := 0
	for b: Dictionary in _all(i, "jadehouse" if east else "house"):
		houses[b["tier"]] = houses.get(b["tier"], 0) + 1
		if b.get("residents", 0.0) < 1.9:
			filling += 1
	var base := 11 if east else 1
	if houses.has(base + 1):
		_mark("first artisans" if east else "first Perioikoi")
	if houses.has(3) and i == HOME:
		_mark("first Spartiates")
	if i == HOME and e.isle(i).stock.get("tools", 0.0) >= 1.0:
		_mark("copper tools")
	if i == HOME and _all(i, "olivepress"):
		_mark("an olive press")
	if east and houses.has(12) and _all(i, "jadehouse").any(func(b: Dictionary) -> bool: return b["tier"] == 12 and b.get("ready", false)):
		_mark("artisans with everything")
	var s := e.isle(i)
	for t: int in [base, base + 1]:  # every workshop its people first
		if s.need.get(t, 0) > s.have.get(t, 0):
			return _house(i, filling) if t == base else _move_up(i, base)
	var next := ""
	for step: Array in _plan(i, east, houses):
		if _all(i, step[0]).size() < step[1]:
			next = step[0]
			break
	var short := _missing(i, east, houses)
	if short:  # what the people lack comes first and pays for itself: without it houses empty and none moves up
		return _build(i, short, filling)
	if next == "":
		return _grow(i, east, houses, filling)
	var each: float = w.types[next].get("upkeep", 0.0)
	if each == 0.0 or e.gold + 15.0 * (e.income - each) > 700.0:
		return _build(i, next, filling)
	var why := _grow(i, east, houses, filling)  # it can't carry the upkeep yet: more people first
	return "waits for income for " + next if why == "grown" else why


## More people. Moving houses up needs those below to go on working. "grown": the town is as big as it should get for now.
func _grow(i: int, east: bool, houses: Dictionary, filling: int) -> String:
	var base := 11 if east else 1
	var goal: Array = _goal(i, east, houses)
	if houses.get(base, 0) + houses.get(base + 1, 0) + houses.get(base + 2, 0) < goal[0]:
		return _house(i, filling)
	if houses.get(base + 1, 0) < goal[1]:
		return _move_up(i, base)
	if houses.get(base + 2, 0) < goal[2]:
		return _move_up(i, base + 1)
	return "grown"


## The buildings a town gets in this order: [type, how many].
func _plan(i: int, east: bool, houses: Dictionary) -> Array:
	var two: bool = houses.has(12 if east else 2)
	if i == clay_isle:
		return [["fishery", 1], ["claypit", 1 + int(done.has("first artisans"))]]
	if east:
		var out := [["bamboo", 1], ["bambooworks", 1], ["paddy", 1], ["saltworks", 1], ["incensegarden", 1], ["incensemaker", 1], ["earthpit", 1], ["rammersyard", 1]]
		if two:
			out += [["bambooworks", 2], ["shrine", 1], ["jiaodi", 1], ["mulberry", 2], ["silkworms", 1], ["silkweaver", 1], ["porcelain", 1]]
		return out
	var out := [["lumberjack", 1], ["fishery", 1], ["olivegrove", 1], ["temple", 1]]
	if two:
		out += [["lumberjack", 2], ["stonequarry", 1], ["stonemason", 1], ["flax", 1], ["weaver", 1], ["tailor", 1], ["farm", 1], ["mill", 1], ["bakery", 1], ["agora", 1], ["sailmaker", 1], ["shipwright", 1]]
		if e.isle(i).stock.get("clay", 0.0) > 5.0:
			out.append(["potter", 1])
		if houses.has(3) and done.has("artisans with everything"):  # the tools first: every other workshop of the Spartiates costs some
			out += [["charcoal", 1], ["coppermine", 1], ["smelter", 1], ["toolsmith", 1], ["olivepress", 1]]
	return out


## How many houses: [all, of the second tier, of the third].
func _goal(i: int, east: bool, houses: Dictionary) -> Array:
	if i == clay_isle:
		return [12, 0, 0]
	if east:
		return [20 if not houses.has(12) else 44, 1 if not houses.has(12) else 12, 0]
	if not houses.has(2):
		return [30, int(houses.get(1, 0) >= 26), 0]
	return [70, 30, 2 if _all(i, "potter") else 0]


## The first workshop missing for what the houses use up now.
func _missing(i: int, east: bool, houses: Dictionary) -> String:
	var want := {}
	for t: int in houses:
		for g: String in e.tiers[t]["needs"]:
			var n: Dictionary = e.tiers[t]["needs"][g]
			if n.has("per_min") and not n.get("optional", false) and not n.get("service", false):
				want[g] = want.get(g, 0.0) + houses[t] * n["per_min"]
	if i == HOME and _all(i, "sailmaker"):
		want["sails"] = 0.5  # the tailors would leave no linen for the sailmaker
	var todo := want.keys()
	while todo:
		var g: String = todo.pop_front()
		var id: String = maker.get(("east" if east else "west") + g, "")
		if id == "" or _all(i, id).is_empty():  # it doesn't come from here, or its first workshop is a step of the plan
			continue
		var p: Dictionary = w.types[id]["produce"]
		var each: float = 60.0 / p["cycle"] * p["out"][g]
		if _all(i, id).size() * each < want[g] - 0.01:
			return id
		for k: String in p.get("in", {}):
			want[k] = want.get(k, 0.0) + want[g] / p["out"][g] * p["in"][k]
			todo.append(k)
	return ""


func _all(i: int, id: String) -> Array:
	return w.of_type(i, id)


# --- building ------------------------------------------------------------------------------

func _build(i: int, id: String, filling: int) -> String:
	var side := w.region(i)
	var why := e.lock_problem(id, side)
	if why:
		return "%s: %s" % [id, why]
	var hands: Dictionary = w.types[id].get("workers", {})
	if hands:
		var t := e.worker_tier(w.types[id], i)
		var free: float = e.isle(i).have.get(t, 0) - e.isle(i).need.get(t, 0)
		if free < hands["count"] * 0.6:  # it starts with a little over half its people
			return _house(i, filling) if t % 10 == 1 else _move_up(i, t - 1)
	why = _cost(w.cost_of(id, side), i)
	if why:
		return why
	var b := _put(i, id)
	if b.is_empty():
		return "no room for " + id if tried.has("%d %s" % [i, id]) else "saves for a warehouse and " + id
	e.pay_cost(w.cost_of(id, side), i)
	var area: Dictionary = w.types[id].get("area", {})
	if area:  # fields, or the trees that the forest is short of
		for k in area["tiles"] - w.area_tiles(b).x:
			if _put(i, area["module"], w.hub(b)):
				e.pay_cost(w.cost_of(area["module"], side), i)
	return ""


func _cost(cost: Dictionary, i: int) -> String:
	for g: String in cost:
		if g == "gold" and e.gold - RESERVE < cost[g]:
			return "waits for gold"
		if g != "gold" and e.isle(i).stock.get(g, 0.0) < cost[g]:
			return "waits for " + g
	return ""


func _house(i: int, filling: int) -> String:
	if filling >= 6:
		return "waits for people to move in"
	var id := "jadehouse" if w.region(i) == "east" else "house"
	var why := _cost(w.cost_of(id, w.region(i)), i)
	if why:
		return why
	if _put(i, id).is_empty():
		return "no room for houses"
	e.pay(id, i)
	return ""


func _move_up(i: int, from: int) -> String:
	var why := ""
	for b: Dictionary in _all(i, "jadehouse" if from > 10 else "house"):
		if b["tier"] == from:
			var p := e.upgrade_problem(b)
			if p == "":
				if e.isle(i).have.get(from, 0) - b["residents"] < e.isle(i).need.get(from, 0) * 0.85:  # the workshops need them where they are
					return _house(i, 0) if from % 10 == 1 else "its workshops need every %s" % e.tiers[from]["name"]
				e.upgrade(b)
				return ""
			if why == "" or not p.begins_with("Needs"):
				why = p
	return "a house to move up: " + why


## The harbour, then town round a middle a little inland, and work outside it but in reach of a depot.
func _settle(i: int, harbour: Dictionary) -> void:
	w.claim_island(i)
	var hub := w.hub(harbour)
	var best := hub
	var most := -1.0
	for h: Vector2i in Tile.within(hub, 22):
		if h.x % 2 or h.y % 2 or w.island.get(h, -1) != i or Tile.distance(h, hub) < 9:
			continue
		var n := 0.0
		for d: Vector2i in Tile.within(h, 9):
			if w.island.get(d, -1) == i and w.terrain[d] in World.BUILDABLE:
				n += 1.0
		n -= Tile.distance(h, hub) * 4.0
		if n > most:
			best = h
			most = n
	var tiles: Array = w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == i)
	tiles.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return Tile.distance(p, best) < Tile.distance(q, best))
	towns[i] = {"harbour": harbour, "middle": best, "tiles": tiles}


func _put(i: int, id: String, near := Vector2i.MAX) -> Dictionary:
	var d: Dictionary = w.types[id]
	if near != Vector2i.MAX:
		return _first(id, Tile.within(near, w.types[d["module_of"]]["area"]["radius"]), func(_h: Vector2i) -> bool: return true)
	var key := "%d %s" % [i, id]
	if tried.get(key, -1) == w.gen:
		return {}
	var middle: Vector2i = towns[i]["middle"]
	var tiles: Array = towns[i]["tiles"]
	var out := {}
	if not d.has("produce"):  # houses, temple, agora: in town
		out = _first(id, tiles, func(_h: Vector2i) -> bool: return true)
	else:
		var depots := w.depots().filter(func(b: Dictionary) -> bool: return b["island"] == i).map(func(b: Dictionary) -> Vector2i: return w.hub(b))
		var outside := func(h: Vector2i) -> bool: return Tile.distance(h, middle) >= 9
		out = _first(id, tiles, func(h: Vector2i) -> bool: return outside.call(h) and depots.any(func(o: Vector2i) -> bool: return Tile.distance(o, h) <= 10))
		if out.is_empty() and not _both(id, i):
			return {}
		if out.is_empty():  # nothing free in reach of the carriers: further out, with a warehouse beside it
			out = _first(id, tiles, outside)
			if out:
				var hub := w.hub(out)
				if _first("storehouse", Tile.within(hub, 9), func(h: Vector2i) -> bool: return Tile.distance(h, hub) >= 5):
					e.pay("storehouse", i)
	if out.is_empty():
		tried[key] = w.gen
	return out


## Whether a warehouse and the workshop beside it can be paid for together.
func _both(id: String, i: int) -> bool:
	var sum: Dictionary = w.cost_of(id, w.region(i)).duplicate()
	var more: Dictionary = w.cost_of("storehouse", w.region(i))
	for g: String in more:
		sum[g] = sum.get(g, 0) + more[g]
	return _cost(sum, i) == ""


## Whether a building would fell trees that a woodcutter lives on: building on trees removes them.
func _wanted(id: String, h: Vector2i) -> bool:
	if not w.footprint(id, h, 0).any(func(t: Vector2i) -> bool: return w.terrain.get(t, -1) == World.T.FOREST):
		return false
	return w.of_type(w.island.get(h, -1), "lumberjack").any(func(b: Dictionary) -> bool: return Tile.distance(w.hub(b), h) <= w.types["lumberjack"]["area"]["radius"])


## Puts a building on the first tile of a list that suits it.
func _first(id: String, list: Array, fits: Callable) -> Dictionary:
	var d: Dictionary = w.types[id]
	var area: Dictionary = d.get("area", {})
	for h: Vector2i in list:
		if w.occupant.has(h) or not w.terrain.has(h) or not fits.call(h) or _wanted(id, h):
			continue
		for rot in (4 if d.has("requires") else 1):
			if w.check(id, h, rot) == "" and (area.is_empty() or _room(h, area)) and (id != "shipwright" or sea.has_dock({"type": id, "tiles": w.footprint(id, h, rot)})):
				return w.place(id, h, rot)
	return {}


func _room(h: Vector2i, area: Dictionary) -> bool:
	var free := 0
	var wood: bool = area["module"] == "trees"
	for t: Vector2i in Tile.within(h, area["radius"] - (0 if wood else 1)):
		if not w.occupant.has(t) and (w.terrain.get(t, -1) == World.T.FOREST if wood else w.terrain.get(t, -1) in World.BUILDABLE):
			free += 1
	return free >= area["tiles"] * (0.5 if wood else w.types[area["module"]]["footprint"].size() * 1.5)


# --- ships and colonies ----------------------------------------------------------------------

func _launch(yard: Dictionary, kind: String) -> Ship:
	var s := Ship.new()
	s.set_kind(kind)
	s.title = "Argo"
	var at := Tile.to_plane(sea.dock(yard))
	s.position = Vector3(at.x, 0, at.y)
	s.arrived.connect(_arrived)
	s.departed.connect(func(o: Ship) -> void:
		o.leg = (o.leg + 1) % o.stops.size()
		o.path = sea.to_dock(o.plane_pos(), o.stops[o.leg]))
	ships.append(s)
	_mark("a trireme")
	return s


## Orders ships, loads them with what a colony needs and sends them out: first for clay, then to the Jade isles.
func _voyages() -> void:
	if trip:
		return
	var to := clay_isle if not towns.has(clay_isle) else jade_isle if done.has("first Spartiates") and not towns.has(jade_isle) else -1
	var yard: Array = _all(HOME, "shipwright")
	if to < 0 or yard.is_empty():
		return
	var free := ships.filter(func(s: Ship) -> bool: return s.stops[0].is_empty())
	var stock := e.isle(HOME).stock
	if free.is_empty():
		if Shipyard.orders(yard[0]).is_empty():
			var why := _cost(Ship.KINDS["trade"]["cost"], HOME)
			if why == "":
				why = yards.problem(yard[0], "trade")
			if why == "":
				yards.order(yard[0], "trade")
			else:
				waited["a ship: " + why] = waited.get("a ship: " + why, 0) + EVERY
		return
	if stock.get("wood", 0.0) < 40.0 or stock.get("poros", 0.0) < 4.0 or e.gold < 300.0 + RESERVE * 4:
		waited["wood and gold for a colony"] = waited.get("wood and gold for a colony", 0) + EVERY
		return
	var s: Ship = free[0]
	e.hand_load(s, HOME, "wood", 40.0)
	e.hand_load(s, HOME, "poros", 4.0)  # its clay pits need some, and there is no stonemason
	var spot := _harbour_spot(to)
	check(not spot.is_empty(), "%s has a place for a harbour" % w.islands[to]["name"])
	trip = {"ship": s, "island": to, "spot": spot}
	s.path = sea.route(s.plane_pos(), Tile.to_plane(sea.dock({"type": "warehouse", "tiles": w.footprint("warehouse", spot[0], spot[1])})))
	check(not s.path.is_empty(), "there is a way by sea to " + w.islands[to]["name"])


func _arrived(s: Ship) -> void:
	if trip and trip["ship"] == s:
		var i: int = trip["island"]
		e.gold -= w.types["warehouse"]["cost"]["gold"]
		s.unload("wood", 10.0)
		_settle(i, w.place("warehouse", trip["spot"][0], trip["spot"][1]))
		e.first_poles(i)
		e.hand_unload(s, i, "poros", 4.0)
		e.hand_unload(s, i, "wood", 40.0)
		trip = {}
		_mark("clay island" if i == clay_isle else "Jade isles")
		_route(s, i)
		return
	e.trade(s, s.leg)
	s.wait = Ship.LOAD_TIME


## The colony's ship stays on its route: wood and olives out, clay back; to the Jade isles clay out by way of the clay island.
func _route(s: Ship, i: int) -> void:
	var stops := [HOME, clay_isle] if i == clay_isle else [clay_isle, jade_isle]
	s.stops = stops.map(func(k: int) -> Dictionary: return towns[k]["harbour"])
	s.plans = [Ship.new_plan(), Ship.new_plan()]
	if i == clay_isle:
		s.set_aboard(0, "wood", 20)
		s.set_keep(0, "wood", 30)
		s.set_aboard(0, "olives", 20)
		s.set_keep(0, "olives", 20)
		s.set_aboard(1, "clay", 40)
	else:
		s.set_aboard(0, "clay", 80)
	s.leg = 0
	s.path = sea.to_dock(s.plane_pos(), s.stops[0])


func _nearest(fits: Callable) -> int:
	var best := -1
	for i in range(1, w.islands.size()):
		if fits.call(i) and w.owner(i) == "" and (best < 0 or w.islands[i]["center"].distance_to(w.islands[HOME]["center"]) < w.islands[best]["center"].distance_to(w.islands[HOME]["center"])):
			best = i
	return best


## The harbour nearest to the head of an island's bay: [tile, turns].
func _harbour_spot(i: int) -> Array:
	var bay := Tile.from_plane(w.harbours[i])
	for d in 25:
		for h: Vector2i in Tile.within(bay, d):
			if Tile.distance(h, bay) == d:
				for rot in 4:
					if w.check("warehouse", h, rot) == "" and w.island.get(w.footprint("warehouse", h, rot)[0], -1) == i and sea.has_dock({"type": "warehouse", "tiles": w.footprint("warehouse", h, rot)}):
						return [h, rot]
	return []

