extends SceneTree
## Makes the late game the speed is measured in (tests/speed.py): a generated map with Greek and Jade towns of all tiers, with
## streets, city walls, workshops with their fields, warehouses, 26 ships on routes and 20 squads. It is written as a
## save, always the same one for the same choices. The islands are real, only what was built comes from here.
## Run: godot --headless --path . --script res://tests/speed/town.gd -- <save to write> [size 0-2] [seed] [buildings]

const TownPlan := preload("res://tests/town_plan.gd")
const Conquest := preload("res://scripts/conquest.gd")
## [side, its top tier, share of the buildings, how far the city wall is from the middle (0: none)]
const TOWNS := [["west", 3, 0.34, 21], ["west", 2, 0.16, 0], ["east", 13, 0.24, 17], ["west", 2, 0.08, 0], ["east", 12, 0.12, 0], ["west", 1, 0.06, 0]]
const ROUTES := [["trade", 0, 1], ["trade", 1, 0], ["gaulos", 0, 2], ["junk", 2, 4], ["trade", 3, 0], ["trade", 5, 0], ["junk", 4, 2], ["gaulos", 2, 0], ["trade", 5, 3], ["trade", 1, 3]]
const LOADS := {"west": ["wood", "fish", "olives", "bread", "chitons", "poros"], "east": ["rice", "salt", "incense", "silk", "ceramics", "poles"]}

var w := World.new()
var e: Economy
var sea: Sea
var spots := {}    # island -> its tiles, the nearest to the middle of town first
var middle := {}   # island -> the middle of town
var harbour := {}  # island -> its harbour
var from := {}     # "island id" -> how far down the spots nothing is free any more
var towns: Array[int] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var size := int(args[1]) if args.size() > 1 else 1
	var seed_ := int(args[2]) if args.size() > 2 else 3
	var goal := int(args[3]) if args.size() > 3 else 1900
	w.load_types()
	w.make_map(World.map_of({"seed": seed_, "size": size, "island_size": 2, "fertile": 2, "variety": 1, "shape": 0}))
	e = Economy.new(w)
	sea = Sea.new(w)
	var free := {"west": [], "east": []}
	for i in w.islands.size():
		free[w.region(i)].append(i)
	for side: String in free:  # the largest first, home before all
		free[side].sort_custom(func(a: int, b: int) -> bool: return a == w.home or (b != w.home and w.islands[a]["radius"] > w.islands[b]["radius"]))
	for t: Array in TOWNS:
		if free[t[0]].is_empty():
			continue
		var i: int = free[t[0]].pop_front()
		var before := w.buildings.size()
		_town(i, t[1], int(goal * t[2]), t[3])
		print("  %s: %d buildings, tier %d" % [w.islands[i]["name"], w.buildings.size() - before, t[1]])
	for b: Dictionary in w.buildings:
		if w.is_house(b["type"]):
			b["residents"] = e.max_residents(b["tier"], false)
	w.join_villas()
	e.gold = 200000.0
	e.reached = 3
	e.reached_east = 3
	e.telchines = 3
	for i: int in towns:
		for g: String in _goods():
			e.isle(i).stock[g] = 60.0
	for t in 180:  # three minutes, the goods brought to the store at once
		e.tick(1.0)
		for b: Dictionary in w.buildings:
			var stock := e.isle(b["island"]).stock
			for g: String in b.get("held", {}):
				if t < 175:  # what waits at the end is for the carriers
					stock[g] = minf(stock.get(g, 0.0) + b["held"][g], e.capacity(b["island"]))
					b["held"][g] = 0.0
	var ships := _ships()
	var army := Army.new(w, e, sea, [] as Array[Ship])
	_squads(army)
	var kinds := {}
	for b: Dictionary in w.buildings:
		var k: String = b["type"] + (str(b["tier"]) if w.is_house(b["type"]) else "")
		kinds[k] = kinds.get(k, 0) + 1
	print("  %d buildings on %d islands of %d, map %d x %d: %s" % [w.buildings.size(), towns.size(), w.islands.size(), w.cols, w.rows, kinds])
	print("  %d ships, %d squads" % [ships.size(), army.squads.size()])
	var why := SaveGame.write(w, e, ships, args[0], army, {"title": "The late game", "people": 0, "gold": int(e.gold), "tier": 3, "played": 36000.0})
	print("  written to ", args[0], " ", why)
	for s in ships + army.squads:
		s.free()
	quit(0 if why.is_empty() else 1)


func _goods() -> Array:
	var out := {}
	for id: String in w.types:
		for part: String in ["in", "out"]:
			for g: String in w.types[id].get("produce", {}).get(part, {}):
				out[g] = true
	return out.keys()


# --- a town ----------------------------------------------------------------------------

func _town(i: int, top: int, goal: int, wall: int) -> void:
	w.claim_island(i)
	towns.append(i)
	var east := w.region(i) == "east"
	middle[i] = _middle(i)
	var tiles: Array = w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == i)
	var c: Vector2i = middle[i]
	tiles.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return [Tile.distance(p, c), p.x, p.y] < [Tile.distance(q, c), q.x, q.y])
	spots[i] = tiles
	var began := w.buildings.size()
	harbour[i] = _put(i, "warehouse")
	if harbour[i].is_empty():
		push_error("no harbour on " + w.islands[i]["name"])
	# streets: every nine tiles, blocks of eight by eight between them
	var streets := int(sqrt(goal) * 0.5)
	for h: Vector2i in tiles:
		var out := maxi(absi(h.x - c.x), absi(h.y - c.y))
		if (out <= streets and (posmod(h.x - c.x, 9) == 0 or posmod(h.y - c.y, 9) == 0)) or (out <= maxi(streets, wall) + 4 and (h.x == c.x or h.y == c.y)):
			var id := "road" if out <= streets / 2 else "path"
			if w.check(id, h, 0).is_empty():
				w.place(id, h, 0)
	if wall:
		_wall(i, c, wall)
	for id: String in ["shrine", "jiaodi", "shennong", "fort", "warworkshop"] if east else ["temple", "agora", "bathhouse", "gymnasium", "barracks", "shipwright"]:
		if top % 10 > 1 or id == "temple":
			_put(i, id)
	# as many houses as give the number of buildings that is wanted, with all the workshops they need
	var houses := 8
	var plan: Array = []
	for n in range(4, 400, 4):
		var p := TownPlan.sized(top, n)
		var all := 0
		for t: int in p[0]:
			all += p[0][t]
		for id: String in p[1]:
			all += p[1][id] * (1 + (int(w.types[id].get("area", {}).get("tiles", 0)) if w.types[id].get("area", {}).get("module", "trees") != "trees" else 0))
		if all + w.buildings.size() - began > goal and plan:
			break
		plan = p
		houses = n
	for id: String in ["storehouse", "storehouse"]:
		_put(i, id)
	var tiers: Array = plan[0].keys()
	tiers.sort()
	tiers.reverse()
	for t: int in tiers:
		for k in plan[0][t]:
			var b := _put(i, "jadehouse" if east else "house")
			if b:
				b["tier"] = t if k % 3 or t % 10 >= top % 10 else t + 1  # a rich town: more in the upper tiers than its workshops need
	var made := 0
	for id: String in plan[1]:
		if not w.types[id].has("produce"):
			continue
		for k in plan[1][id]:
			var b := _put(i, id)
			if b.is_empty():
				continue
			made += 1
			var area: Dictionary = w.types[id].get("area", {})
			if area and area["module"] != "trees":
				for n in area["tiles"]:
					_put(i, area["module"], w.hub(b))
			w.ensure_index()
			if not w.depot_near(b):
				_put(i, "storehouse", w.hub(b))
	print("    %d houses of tier %d, %d workshops" % [houses, top, made])


## A square of city wall round the town, with a gate where a street goes through and a tower every nine tiles.
func _wall(i: int, c: Vector2i, r: int) -> void:
	var ring: Array[Vector2i] = []
	for k in range(-r, r):
		ring.append_array([c + Vector2i(k, -r), c + Vector2i(r, k), c + Vector2i(-k, r), c + Vector2i(-r, -k)])
	for h in ring:
		var o := h - c
		var id := w.wall_piece(h, i)
		if id == "wall" and (absi(o.x) == absi(o.y) or (posmod(o.x + o.y, 9) == 4)):
			id = "watchtower"
		if id in ["wall", "gate", "watchtower"] and w.check(id, h, 0).is_empty():
			if w.occupant.has(h):
				w.remove_at(h)
			w.place(id, h, 0)


## Where the most land to build on lies close together.
func _middle(i: int) -> Vector2i:
	var best := Vector2i.ZERO
	var most := -INF
	for h: Vector2i in w.island:
		if w.island[h] == i and h.x % 4 == 0 and h.y % 4 == 0:
			var n := 0
			for d: Vector2i in Tile.within(h, 16):
				if w.island.get(d, -1) == i and w.terrain[d] in World.BUILDABLE:
					n += 1
			if n > most:
				best = h
				most = n
	return best


## Puts a building on the nearest place to the middle of town, or to `near`, where the rules allow it.
func _put(i: int, id: String, near := Vector2i.MAX) -> Dictionary:
	var d: Dictionary = w.types[id]
	var area: Dictionary = d.get("area", {})
	var key := "%d %s" % [i, id]
	var list: Array = spots[i]
	var first: int = from.get(key, 0)
	if near != Vector2i.MAX:
		list = Tile.within(near, w.types[d["module_of"]]["area"]["radius"] if d.has("module_of") else 9)
		first = 0
	for k in range(first, list.size()):
		var h: Vector2i = list[k]
		if w.occupant.has(h) or not w.terrain.has(h):
			continue
		for rot in (4 if d.has("requires") or d.has("quay") else 1):
			if w.check(id, h, rot).is_empty() and (area.is_empty() or area["module"] == "trees" or _room(h, area)):
				if near == Vector2i.MAX:
					from[key] = k
				return w.place(id, h, rot)
	return {}


## Whether a farm here still finds land for its fields.
func _room(h: Vector2i, area: Dictionary) -> bool:
	var free := 0
	for t: Vector2i in Tile.within(h, area["radius"] - 1):
		if w.terrain.get(t, -1) in World.BUILDABLE and not w.occupant.has(t):
			free += 1
	return free >= area["tiles"] * w.types[area["module"]]["footprint"].size() * 2


# --- ships and soldiers ------------------------------------------------------------------

func _ships() -> Array:
	var out := []
	for k in 26:
		var r: Array = ROUTES[k % ROUTES.size()]
		var a: int = towns[r[1] % towns.size()]
		var z: int = towns[r[2] % towns.size()]
		var s := Ship.new()
		s.set_kind(r[0] if k < 22 else "warship")
		s.title = "Ship %d" % k
		s.stops = [harbour[a], harbour[z]]
		s.plans = [Ship.new_plan(), Ship.new_plan()]
		if k < 22:
			for q: Array in [[0, a], [1, z]]:
				var good: String = LOADS[w.region(q[1])][(k + q[0]) % 6]
				s.set_aboard(q[0], good, 40)
				s.set_keep(q[0], good, 10)
		else:
			s.escort = out[k - 22]
		s.leg = k % 2
		var way := sea.to_dock(Tile.to_plane(sea.dock(s.stops[1 - s.leg])), s.stops[s.leg])
		var at := way[0].lerp(way[mini(1, way.size() - 1)], fmod(k * 0.37, 1.0))  # already under way, spread over the sea
		s.position = Vector3(at.x, 0, at.y)
		out.append(s)
	return out


func _squads(army: Army) -> void:
	var c: Vector2i = middle[towns[0]]
	var kinds := ["hoplites", "archers", "hoplites", "spartans", "warriors", "crossbowcart"]
	var open: Array = Tile.within(c, 60).filter(func(h: Vector2i) -> bool: return w.island.get(h, -1) == towns[0] and not w.occupant.has(h) and w.terrain[h] in [World.T.GRASS, World.T.SAND] and Tile.distance(h, c) > 24)
	open.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return [Tile.distance(p, c), p.x, p.y] < [Tile.distance(q, c), q.x, q.y])
	var at := []
	for h: Vector2i in open:
		if at.size() < 20 and at.all(func(o: Vector2i) -> bool: return Tile.distance(o, h) >= 3) and (at.is_empty() or Tile.distance(at[0], h) < 14):
			at.append(h)
	for k in at.size():
		var s := Squad.new()
		s.kind = kinds[k % kinds.size()]
		s.side = "player"
		s.hp = s.max_hp()
		s.home = towns[0]
		s.title = "Squad %d" % (k + 1)
		var p := Tile.to_plane(at[k])
		s.position = Vector3(p.x, 0, p.y)
		army.squads.append(s)
