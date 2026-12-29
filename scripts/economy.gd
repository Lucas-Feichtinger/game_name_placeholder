class_name Economy
extends RefCounted
## Goods, money, workers and population, kept per island. Call tick() once per game second.
## Workplaces keep what they make (b["held"]) until a carrier from a harbour or warehouse collects it (see Logistics).
## shortcut: inputs are taken from the island's storage directly; deliver them by carrier too if that should matter.

signal house_upgraded(b: Dictionary)

const BASE_CAP := 50
const WAREHOUSE_CAP := 50   # per harbour
const HOLD := 5.0           # goods a workplace keeps of each output before it stops and waits for a carrier
const GROWTH := 0.5  # residents per second a house moves toward its target

## What one island has: its storage, its workers and how well its needs are met.
class Isle:
	var stock := {}   # good -> amount
	var have := {}    # tier -> residents
	var need := {}    # tier -> jobs
	var supply := {}  # tier -> {good: 0..1 share of demand that was met}
	var cap := BASE_CAP
	var tax := 0.0     # gold/min this island's houses pay, for the production screen
	var upkeep := 0.0  # gold/min its buildings cost

const GODS_ON := false  # shortcut: the gods' favour is parked (user, 2026-12-21); true brings back offerings, blessings and wrath
const FAVOUR_START := 50.0
const BLESSED := 60.0
const ANGRY := 15.0
const OFFER_EVERY := 20.0    # seconds between offerings at a temple
const FAVOUR_PER_OFFER := 2.0
const DECAY_PER_MIN := 2.0

var world: World
var tiers := {}  # int tier -> {name, base, tax, upgrade, needs: {good: {bonus, per_min, tax, optional, service}}} from data/gamerules.cfg
var gods := {}   # god id -> definition from data/gods.json
var isles := {}  # island index -> Isle
var gold := 5000.0
const SUPPLY_FADE := 20.0  # time constant (s) of the running average that says how well a good need is met
var income := 0.0  # gold per minute, measured last tick
var upgrades_on := true
var telchines := 2  # how strong the sea demons are, 0 to 3 (Telchines.LEVELS): picked with a new game or in the menu
var sandbox := false  # everything free: no build costs, no upkeep, nothing locked
var reached := 1  # the highest house tier (1-5) ever lived in on the Greek islands: unlocks buildings there
var reached_east := 1  # the same for the Jade isles (tiers 11-13, counted as 1-3)
var most := {}  # tier -> the most people of it that ever lived on all islands at once: some buildings wait for that (unlock_people)
var gods_awake := false
var favour := {}  # god id -> 0..100
var drafted := {}  # island -> {tier: people serving as soldiers}; they hold no other job (set by the Army)
var army_upkeep := 0.0  # gold/min the squads cost
var fleet_upkeep := 0.0  # ... and the ships
var _open := {}  # pid -> true for each workshop in business, looked up once before an island's houses have their turn
var _houses_turn := false
var _sums := {}     # ... and what those that are alike come to (_sum_of)
var sums := 0  # how often that was worked out so far
var _sorted := {}   # island -> its buildings sorted (_sort), as of world.gen _sorted_gen
var _sorted_gen := -1
var _halls := {}  # farm type -> the building that makes it work faster


func _init(w: World) -> void:
	world = w
	var r := World.rules()
	for sec in r.get_sections():  # [tierN] and its needs [tierN.good], in the sheet's order
		if not sec.begins_with("tier"):
			continue
		var part := sec.trim_prefix("tier").split(".")
		var t := int(part[0])
		if part.size() == 1:
			tiers[t] = {"name": r.get_value(sec, "name"), "base": r.get_value(sec, "residents"), "tax": r.get_value(sec, "tax"), "needs": {}}
			if r.has_section_key(sec, "upgrade"):
				tiers[t]["upgrade"] = r.get_value(sec, "upgrade")
		else:
			var n := {"bonus": r.get_value(sec, "residents", 0), "tax": r.get_value(sec, "tax", 0.0)}
			for k in ["optional", "service"]:
				if r.get_value(sec, k, false):
					n[k] = true
			if not n.has("service"):
				n["per_min"] = r.get_value(sec, "per_house", 0.0)
			tiers[t]["needs"][part[1]] = n
	gold = r.get_value("start", "gold", 5000)
	gods = JSON.parse_string(FileAccess.get_file_as_string("res://data/gods.json"))
	isle(world.home).stock["wood"] = float(r.get_value("start", "wood", 40))


func isle(id: int) -> Isle:
	if not isles.has(id):
		isles[id] = Isle.new()
	return isles[id]


func capacity(island: int) -> int:
	return BASE_CAP + WAREHOUSE_CAP * world.warehouse_count(island)  # the harbour; an inland warehouse only sends carriers


## Most residents a house of this tier can hold; without optional needs it is the level that triggers the upgrade.
func max_residents(tier: int, optional := true) -> float:
	var t: Dictionary = tiers[tier]
	var m: float = t["base"]
	for g in t["needs"]:
		if optional or not t["needs"][g].get("optional", false):
			m += t["needs"][g]["bonus"]
	return m


## True when a building of this type on the same island is within its reach of the house.
func in_reach(house: Dictionary, type: String) -> bool:
	world.ensure_index()
	if world.types[type].has("reach"):
		return world.covered(house["island"], world.hub(house), type)
	var h := world.hub(house)
	for b in world.of_type(house["island"], type):
		if Tile.distance(h, world.hub(b)) <= 0:
			return true
	return false


## The houses a building of this type would help from a spot (user, 2026-12-22: "when placing down a baker houses should
## show that they are getting a buff"): [[house, what its tier gets from it]], without those that have one near already.
## `but`: the building being moved, whose own help doesn't count.
func would_help(type: String, isle_: int, at: Vector2i, but := {}) -> Array:
	var out := []
	var reach: int = world.types[type].get("reach", 0)
	if reach == 0 or not tiers.values().any(func(t: Dictionary) -> bool: return t["needs"].get(type, {}).get("service", false)):
		return out
	var others: Array = world.of_type(isle_, type).filter(func(b: Dictionary) -> bool: return not is_same(b, but)).map(func(b: Dictionary) -> Vector2i: return world.hub(b))
	for b in world.buildings:
		if b["island"] != isle_ or not world.is_house(b["type"]):
			continue
		var n: Dictionary = tiers[b.get("tier", 1)]["needs"].get(type, {})
		var h := world.hub(b)
		if n and Tile.distance(h, at) <= reach and not others.any(func(o: Vector2i) -> bool: return Tile.distance(h, o) <= reach):
			out.append([b, n])
	return out


## Gold per minute a house pays: residents x its tier's tax, plus a flat amount of gold for each need met
## (a full tier-1 house: 5 x 0.4 = 2, +1 fish, +1 olives, +2 temple = 6).
func house_tax(b: Dictionary, city := -1.0) -> float:
	var td: Dictionary = tiers[b.get("tier", 1)]
	var gold_: float = b.get("residents", 0.0) * td["tax"]
	for g in td["needs"]:
		gold_ += td["needs"][g].get("tax", 0.0) * need_met(b, g)
	return gold_ * (mult("city") if city < 0.0 else city)


## 0..1: how content the people of an island are: how much of what they need they have, each person counted once.
## Extras (optional needs) are left out. 0 where nobody lives.
func content(island: int) -> float:
	var people := 0.0
	var sum := 0.0
	for b: Dictionary in world.houses_on(island):
		var needs: Dictionary = tiers[b.get("tier", 1)]["needs"]
		var met := 0.0
		var n := 0
		for g: String in needs:
			if not needs[g].get("optional", false):
				met += need_met(b, g)
				n += 1
		var r: float = b.get("residents", 0.0)
		people += r
		sum += r * met / maxi(n, 1)
	return sum / people if people > 0.0 else 0.0


## 0..1: how well one need of this house is met (goods: share of demand on its island; services: in reach or not).
func need_met(house: Dictionary, g: String) -> float:
	var t: int = house.get("tier", 1)
	if not tiers[t]["needs"].get(g, {}).get("service", false):
		return isle(house["island"]).supply.get(t, {}).get(g, 0.0)
	if world.types.get(g, {}).has("produce"):  # a workshop the neighbours like (bakery, potter): only while it works
		return 1.0 if _working_near(house, g) else 0.0
	if house.get("_ng", -1) == world.gen and house.get("_nm", {}).has(g):
		return house["_nm"][g]
	var v := 1.0 if in_reach(house, g) else 0.0
	if house.get("_ng", -1) != world.gen:
		house["_nm"] = {}
		house["_ng"] = world.gen
	house["_nm"][g] = v
	return v


## Whether a workshop of this type within its reach of the house is in business: staffed, and not stopped for want of
## what it uses. Its state changes every tick, so only which ones are near is kept with the house (as their pids).
func _working_near(house: Dictionary, type: String) -> bool:
	if _houses_turn:
		if house.get("_wg", -1) != world.gen:
			house["_near"] = {}
			house["_wg"] = world.gen
		if not house["_near"].has(type):
			house["_near"][type] = _pids_near(house, type)
		for pid in house["_near"][type]:
			if _open.has(pid):
				return true
		return false
	var h := world.hub(house)
	var reach: int = world.types[type].get("reach", 0)
	for b in world.of_type(house["island"], type):
		if Tile.distance(h, world.hub(b)) <= reach and in_business(b):
			return true
	return false


func _pids_near(house: Dictionary, type: String) -> PackedInt32Array:
	var h := world.hub(house)
	var reach: int = world.types[type].get("reach", 0)
	var pids := PackedInt32Array()
	for b in world.of_type(house["island"], type):
		if Tile.distance(h, world.hub(b)) <= reach:
			pids.append(b["_pid"])
	return pids


func in_business(b: Dictionary) -> bool:
	if speed(b) <= 0.0:
		return false
	var status: String = b.get("status", "")
	for g in world.types[b["type"]].get("produce", {}).get("in", {}):
		if status == "Waiting for " + g:
			return false
	return true


## Buildings name a worker level (1, 2, 3); on the Jade isles those are the eastern tiers 11, 12, 13.
func worker_tier(def: Dictionary, island: int) -> int:
	if world.region(island) == "east":
		return int(def["workers"].get("tier_east", def["workers"]["tier"])) + 10
	return int(def["workers"]["tier"])


## How far the people of a region have come (1-5). West and east each make their own way.
func reached_in(region: String) -> int:
	return reached_east if region == "east" else reached


func _reach(tier: int) -> void:
	if tier > 10:
		reached_east = maxi(reached_east, tier - 10)
	else:
		reached = maxi(reached, tier)


func staffing(island: int, tier: int) -> float:
	return _staff(isle(island), tier)


func _staff(s: Isle, tier: int) -> float:
	var need: int = s.need.get(tier, 0)
	return 1.0 if need == 0 else minf(1.0, s.have.get(tier, 0) / float(need))


## A cost is {"gold": n, <good>: n, ...}. Gold is shared; goods come from the given island.
func cost_problem_of(cost: Dictionary, island: int) -> String:
	if sandbox:
		return ""
	if cost.get("gold", 0) > 0 and gold < cost["gold"]:  # in debt one can still build what costs no gold
		return "Not enough gold"
	for g in cost:
		if g != "gold" and isle(island).stock.get(g, 0.0) < cost[g]:
			return "Not enough %s on this island" % g
	return ""


func pay_cost(cost: Dictionary, island: int) -> void:
	if sandbox:
		return
	var stock := isle(island).stock
	for g in cost:
		if g == "gold":
			gold -= cost[g]
		else:
			stock[g] = stock.get(g, 0.0) - cost[g]


## The house tier (1-5) whose people unlock a building: its own "unlock", else its workers' tier, else the
## lowest tier that wants it as a service, else 1.
func unlock_tier(id: String, region := "west") -> int:
	var d: Dictionary = world.types.get(id, {})
	if d.has("module_of"):
		return unlock_tier(d["module_of"], region)
	if region == "east" and d.has("unlock_east"):
		return int(d["unlock_east"])
	if d.has("unlock"):
		return int(d["unlock"])
	if d.has("workers"):
		return int(d["workers"]["tier"]) % 10
	var best := 1
	for t in tiers:
		if tiers[t]["needs"].has(id) and tiers[t]["needs"][id].get("service", false):
			best = t % 10 if best == 1 else mini(best, t % 10)
	return best


## The house tier (1-5, 11-13) whose people unlock a building in a region. One that stands on one side only goes by that.
func unlocker(id: String, region := "west") -> int:
	var own: String = world.types.get(id, {}).get("region", "west")
	var side := region if own == "any" else own
	return unlock_tier(id, side) + (10 if side == "east" else 0)


## Why a building can't be built yet in a region ("" if it can): the people it waits for. Never locked in sandbox.
func lock_problem(id: String, region := "west") -> String:
	var t := unlocker(id, region)
	if sandbox:
		return ""
	if t % 10 <= reached_in("east" if t > 10 else "west"):
		var want := int(world.types.get(id, {}).get("unlock_people", 0))
		if want <= int(most.get(t, 0)):
			return ""
		return "Unlocks when %d %s live on your islands (%d so far)" % [want, tiers[t]["name"], int(most.get(t, 0))]
	return "Unlocks when %s live on your islands" % tiers[t]["name"]


## What a new harbour on the Jade isles has in store: they build with bamboo poles, and nobody can make the first of them.
func first_poles(island: int) -> void:
	if world.region(island) == "east":
		var stock := isle(island).stock
		stock["poles"] = maxf(stock.get("poles", 0.0), float(World.rules().get_value("start", "colony_poles", 30)))


func cost_problem(id: String, island: int) -> String:
	return cost_problem_of(world.cost_of(id, world.region(island)), island)


func pay(id: String, island: int) -> void:
	pay_cost(world.cost_of(id, world.region(island)), island)


# --- gods ------------------------------------------------------------------

## Favour moves between 0 and 100. Gods wake up once citizens (tier 3) live anywhere.
func mood(god: String) -> int:
	if not gods_awake:
		return 0
	var f: float = favour.get(god, FAVOUR_START)
	return 1 if f >= BLESSED else -1 if f < ANGRY else 0


## Speed (or tax) factor for buildings in a god's domain: blessed, neutral or angry.
func mult(domain: String) -> float:
	if not gods_awake:
		return 1.0
	for god in gods:
		if gods[god]["domain"] == domain:
			match mood(god):
				1: return 1.2 if domain == "city" else 1.25
				-1: return 0.8 if domain == "city" else 0.5
	return 1.0


func _tick_gods(dt: float) -> void:
	if not GODS_ON:
		gods_awake = false  # also for saves made while they were awake
		return
	if not gods_awake:
		for b in world.buildings:
			if world.is_house(b["type"]) and b["tier"] in [3, 4, 5]:  # Greek citizens and up
				gods_awake = true
				for god in gods:
					favour[god] = FAVOUR_START
				break
	for b in world.buildings:
		if b["type"] != "temple":
			continue
		if not b.has("god"):
			b["status"] = "Not dedicated to a god yet"
			continue
		if not gods_awake:
			b["status"] = "The gods are silent until Spartiates (tier 3) live on your islands"
			continue
		var offering: String = gods[b["god"]]["offering"]
		var stock := isle(b["island"]).stock
		b["progress"] = b.get("progress", 0.0) + dt / OFFER_EVERY
		if b["progress"] >= 1.0:
			if stock.get(offering, 0.0) >= 1.0:
				stock[offering] -= 1.0
				favour[b["god"]] = minf(100.0, favour[b["god"]] + FAVOUR_PER_OFFER)
				b["progress"] = 0.0
				b["status"] = "Receiving offerings of " + offering
			else:
				b["progress"] = 1.0
				b["status"] = "No %s for the offerings" % offering
	if gods_awake:
		for god in gods:
			favour[god] = maxf(0.0, favour[god] - DECAY_PER_MIN / 60.0 * dt)


func tick(dt: float) -> void:
	world.ensure_index()
	if _sorted_gen != world.gen:
		_sorted_gen = world.gen
		_sorted.clear()
		var by_isle := _by_isle()
		for i in by_isle:
			_sorted[i] = _sort(i, by_isle[i])
	for i in _sorted:
		for b: Dictionary in _sorted[i]["houses"]:
			_reach(int(b.get("tier", 1)))
	var money := 0.0
	for i in _sorted:
		money += _tick_sorted(i, _sorted[i], dt)
	for i in isles.keys():
		if not _sorted.has(i):  # its last building is gone: nobody lives, works or pays there any more
			_tick_isle(i, [], dt)
	_count_most()
	_tick_gods(dt)
	if not sandbox:
		money -= (army_upkeep + fleet_upkeep) / 60.0 * dt
	gold += money
	income = money / dt * 60.0


func _by_isle() -> Dictionary:
	var by_isle := {}
	for b in world.buildings:
		if not by_isle.has(b["island"]):
			by_isle[b["island"]] = []
		by_isle[b["island"]].append(b)
	return by_isle


## The buildings of an island by what the tick wants of them. It stays the same until something is built or pulled down:
## that is a long list to walk through every second in a big town.
func _sort(i: int, list: Array) -> Dictionary:
	var houses: Array[Dictionary] = []
	var producers: Array[Dictionary] = []
	var jobs := {}  # tier of the people -> how many of them the workplaces want
	var upkeep := PackedFloat64Array()  # a minute, of those that cost any
	for b in list:
		var def: Dictionary = world.types[b["type"]]
		if world.is_house(b["type"]):
			houses.append(b)
		elif def.has("produce"):
			producers.append(b)
		if def.has("workers"):  # workshops and manned towers
			var t := worker_tier(def, i)
			jobs[t] = jobs.get(t, 0) + int(def["workers"]["count"])
		if def.get("upkeep", 0):
			upkeep.append(def["upkeep"] / 60.0)
	return {"houses": houses, "producers": producers, "jobs": jobs, "upkeep": upkeep}


## After a load, for a game that may still be paused: the people and jobs of its islands, and nothing of the last game's money.
func start_figures() -> void:
	income = 0.0
	drafted = {}
	army_upkeep = 0.0
	fleet_upkeep = 0.0
	var by_isle := _by_isle()
	for i in by_isle:
		_count(i, _sort(i, by_isle[i]))


## Who lives on an island and how many of them its workplaces want.
func _count(i: int, sorted: Dictionary) -> void:
	var s := isle(i)
	s.have.clear()
	s.need.clear()
	var people := {}
	for b: Dictionary in sorted["houses"]:
		var t: int = b.get("tier", 1)
		people[t] = people.get(t, 0.0) + b.get("residents", 0.0)
	for t in people:  # rounded once: houses at 7.99 must not each lose a worker
		s.have[t] = int(people[t] + 0.01)
	s.need.merge(sorted["jobs"])
	for t in drafted.get(i, {}):  # soldiers come out of the workforce
		s.have[t] = maxi(0, s.have.get(t, 0) - int(drafted[i][t]))


func _tick_isle(i: int, list: Array, dt: float) -> float:
	return _tick_sorted(i, _sort(i, list), dt)


func _tick_sorted(i: int, sorted: Dictionary, dt: float) -> float:
	var s := isle(i)
	s.cap = capacity(i)
	var houses: Array[Dictionary] = sorted["houses"]
	var producers: Array[Dictionary] = sorted["producers"]

	_count(i, sorted)
	for b in producers:
		_produce(b, s, dt)
	_consume(s, houses, dt)

	_open.clear()
	for b in producers:  # only a workshop with a reach can be one the neighbours like
		if world.types[b["type"]].has("reach") and in_business(b):
			_open[b["_pid"]] = true
	_houses_turn = true
	_sums.clear()
	var money := 0.0
	var tax_mult := mult("city")
	for b in houses:
		money += _house_tick(b, dt, tax_mult)
	_houses_turn = false
	var tax := money
	if not sandbox:
		for each: float in sorted["upkeep"]:
			money -= each * dt
	s.tax = tax / dt * 60.0
	s.upkeep = (tax - money) / dt * 60.0
	return money


## Remembers how many people of each tier have lived on all islands together.
func _count_most() -> void:
	var now := {}
	for i in isles:
		for t: int in isles[i].have:
			now[t] = now.get(t, 0) + isles[i].have[t] + int(drafted.get(i, {}).get(t, 0))
	for t: int in now:
		most[t] = maxi(int(most.get(t, 0)), now[t])


## What a hall in reach adds to a farm's speed (0.25: a quarter), as far as the hall has its people. Two don't add up.
func boost(b: Dictionary) -> float:
	if _halls.is_empty():
		for id: String in world.types:
			for farm: String in world.types[id].get("boosts", []):
				_halls[farm] = id
		_halls[""] = ""
	if not _halls.has(b["type"]):
		return 0.0
	var hall: String = _halls[b["type"]]
	if not world.covered(b["island"], world.hub(b), hall):
		return 0.0
	var def: Dictionary = world.types[hall]
	return float(def.get("boost", 0.0)) * staffing(b["island"], worker_tier(def, b["island"]))


## How fast a workplace works right now, 1 = its listed cycle: its staffing, the fields or forest it has, and its
## god's favour. Production per minute is out / cycle * 60 * speed; the production screen uses the same number.
func speed(b: Dictionary) -> float:
	var def: Dictionary = world.types[b["type"]]
	return _staff(isle(b["island"]), worker_tier(def, b["island"])) * _area(b) * mult(def.get("domain", "")) * (1.0 + boost(b))


func _area(b: Dictionary) -> float:
	if not world.types[b["type"]].has("area"):
		return 1.0
	var a := world.area_tiles(b)
	return minf(1.0, a.x / float(a.y))


func _produce(b: Dictionary, s: Isle, dt: float) -> void:
	var def: Dictionary = world.types[b["type"]]
	var p: Dictionary = def["produce"]
	var r := _staff(s, worker_tier(def, b["island"]))
	var area := _area(b)
	var progress: float = b.get("progress", 0.0)
	if progress < 1.0:
		progress += dt / p["cycle"] * speed(b)
		if absf(progress - 1.0) < 0.000001:  # fifteen fifteenths are a whole round: rounding must not cost another second
			progress = 1.0
		if area < 1.0:
			var a := world.area_tiles(b)
			b["status"] = ("Needs more forest (%d/%d)" if def["area"]["module"] == "trees" else "Needs more fields (%d/%d)") % [a.x, a.y]
		else:
			b["status"] = "Working" if r >= 1.0 else "Short of workers (%d%%)" % int(r * 100)
	if progress >= 1.0:
		var over := minf(progress - 1.0, 1.0)  # the rest of this second goes into the next round...
		progress = 1.0  # ...unless the workshop has to wait: then nothing is saved up
		var inputs: Dictionary = p.get("in", {})
		var outputs: Dictionary = p["out"]
		var missing := ""
		for g in inputs:
			if s.stock.get(g, 0.0) < inputs[g]:
				missing = g
		if missing:
			b["status"] = "Waiting for " + missing
		else:
			var held: Dictionary = b.get_or_add("held", {})
			if outputs.keys().any(func(g): return held.get(g, 0.0) + outputs[g] > HOLD):
				var cap := capacity(b["island"])
				var full: Array = outputs.keys().filter(func(g): return s.stock.get(g, 0.0) >= cap)
				if full:  # carriers leave goods whose storage is full
					b["status"] = "Storage full of %s (%d): use some, ship it away or build another harbour" % [full[0], cap]
				else:
					b["status"] = "Waiting for a carrier" if world.depot_near(b) else "No harbour or warehouse in reach"
			else:
				for g in inputs:
					s.stock[g] -= inputs[g]
				for g in outputs:
					held[g] = held.get(g, 0.0) + outputs[g]
				progress = over
	b["progress"] = progress


func _consume(s: Isle, houses: Array[Dictionary], dt: float) -> void:
	var before := s.supply.duplicate(true)
	s.supply.clear()
	var counts := {}  # every house eats the same, however many live in it
	for b in houses:
		var tier: int = b.get("tier", 1)
		counts[tier] = counts.get(tier, 0) + 1
	for t in tiers:
		var count: int = counts.get(t, 0)
		s.supply[t] = {}
		for g in tiers[t]["needs"]:
			if tiers[t]["needs"].get(g, {}).get("service", false):
				continue
			var want: float = count * tiers[t]["needs"][g]["per_min"] / 60.0 * dt
			var have: float = s.stock.get(g, 0.0)
			if want <= 0.0:
				s.supply[t][g] = 1.0 if have > 0.0 else 0.0
			else:
				var got := minf(have, want)
				s.stock[g] = have - got
				var was: float = before.get(t, {}).get(g, 0.0)
				var avg := lerpf(was, got / want, minf(1.0, dt / SUPPLY_FADE))  # a running average: goods arrive in lumps
				s.supply[t][g] = got / want if absf(avg - got / want) < 0.01 else avg


## A house grows or shrinks, and pays. Returns the gold.
func _house_tick(b: Dictionary, dt: float, tax_mult: float) -> float:
	var sum := _sum_of(b, b.get("tier", 1))
	var r := move_toward(b.get("residents", 0.0), sum[0], GROWTH * dt)
	b["residents"] = r
	b["ready"] = sum[2] and r >= sum[3]  # the player upgrades it (U)
	return (r * sum[4] + sum[1]) * tax_mult / 60.0 * dt


## _sum of a house. Those of one tier on one island that have the same services near by come to the same, so while the
## houses have their turn each such sum is done once.
func _sum_of(b: Dictionary, t: int) -> Array:
	if not _houses_turn:
		return _sum(b, t)
	if b.get("_sg", -1) != world.gen or b["_st"] != t:
		_look_round(b, t)
	var key: int = b["_always"]
	for w: Array in b["_shops"]:
		for pid: int in w[1]:
			if _open.has(pid):
				key |= w[0]
				break
	if not _sums.has(key):
		_sums[key] = _sum(b, t)
	return _sums[key]


## Notes which services a house has near: one bit for each of its needs. The workshops among them count only while they
## work, so those are kept aside: [[bit, their pids]].
func _look_round(b: Dictionary, t: int) -> void:
	var bits := t << 32
	var shops := []
	var bit := 1
	var needs: Dictionary = tiers[t]["needs"]
	for g: String in needs:
		if needs[g].get("service", false):
			if world.types.get(g, {}).has("produce"):
				shops.append([bit, _pids_near(b, g)])
			elif need_met(b, g) > 0.0:
				bits |= bit
		bit <<= 1
	b["_sg"] = world.gen
	b["_st"] = t
	b["_always"] = bits
	b["_shops"] = shops


## What a house of this tier comes to with its needs met as they are now: [how many people want to live in it, gold for
## the needs, whether it may move up once it is full, when it counts as full, gold a head].
func _sum(b: Dictionary, t: int) -> Array:
	sums += 1
	var def: Dictionary = tiers[t]
	var target: float = def["base"]
	var need_gold := 0.0
	var all_met := true  # every need a house can't do without; optional bonuses must not make up for a missing one
	for g in def["needs"]:
		var met := need_met(b, g)
		target += def["needs"][g]["bonus"] * met
		need_gold += def["needs"][g].get("tax", 0.0) * met
		if met < 0.99 and not def["needs"][g].get("optional", false):
			all_met = false
	return [target, need_gold, def.has("upgrade") and all_met, max_residents(t, false) - 0.01, def["tax"]]


## Why a house can't move up a tier now ("" if it can).
func upgrade_problem(b: Dictionary) -> String:
	var def: Dictionary = tiers[b.get("tier", 1)]
	if not def.has("upgrade"):
		return "Already the highest tier"
	if sandbox:  # any house, any time, free
		return ""
	if not b.get("ready", false):
		var missing := PackedStringArray()
		for g in def["needs"]:
			if not def["needs"][g].get("optional", false) and need_met(b, g) < 0.99:
				missing.append(g.capitalize())
		return ("Needs " + ", ".join(missing)) if missing else "Still filling up with residents"
	return cost_problem_of(def["upgrade"], b["island"])


## Moves a ready house up a tier, paying its upgrade. True if it did.
func upgrade(b: Dictionary) -> bool:
	if not upgrade_problem(b).is_empty():
		return false
	pay_cost(tiers[b["tier"]]["upgrade"], b["island"])
	b["tier"] += 1
	b["ready"] = false
	_reach(int(b["tier"]))
	house_upgraded.emit(b)
	return true


## What is wrong with a building, for the warning over it ("" if nothing): a workplace not working,
## or a temple without a god or offerings.
func problem(b: Dictionary) -> String:
	var status: String = b.get("status", "")
	if world.types[b["type"]].has("produce"):
		return "" if status in ["", "Working", "Starting"] else status
	if b["type"] == "temple" and GODS_ON and (not b.has("god") or status.begins_with("No ")):
		return status if status else "Not dedicated to a god yet"
	if b["type"] == "shipwright" and b.get("orders", []) and speed(b) < 0.995:
		return "Short of workers (%d%%)" % int(speed(b) * 100)
	return ""


## By hand at a harbour: up to n of a good from the island's storage into the ship. Returns how much went.
func hand_load(ship: Ship, island: int, g: String, n: float) -> float:
	var stock := isle(island).stock
	var got := ship.load(g, floorf(minf(n, stock.get(g, 0.0))))
	stock[g] = stock.get(g, 0.0) - got
	return got


## ... and back: up to n of a good off the ship into storage, as far as storage has room.
func hand_unload(ship: Ship, island: int, g: String, n: float) -> float:
	var stock := isle(island).stock
	var got := ship.unload(g, minf(n, maxf(0.0, capacity(island) - stock.get(g, 0.0))))
	stock[g] = stock.get(g, 0.0) + got
	return got


## Ship at stop i: first ashore, then aboard, as its plan for this stop says. It never takes what the island is to keep,
## and what found no room ashore is not loaded a second time.
func trade(ship: Ship, i: int) -> void:
	var at: int = ship.stops[i]["island"]
	var plan: Dictionary = ship.plans[i]
	ship.earned = 0
	for g: String in ship.stuck.keys():
		if ship.stuck[g] == i:
			ship.stuck.erase(g)
	for g: String in ship.cargo.keys():
		var n: float = ship.cargo[g]
		if plan["ashore"].has(g):
			if plan["ashore"][g] != Ship.ALL:
				n = minf(n, plan["ashore"][g])
			if hand_unload(ship, at, g, n) < n - 0.001:
				ship.stuck[g] = i
		elif not ship.planned(g):  # nothing the route knows: off with it
			hand_unload(ship, at, g, n)
	var full: Dictionary = ship.forecast()[i]["leave"]
	for g: String in plan["aboard"]:
		var want := minf(plan["aboard"][g], full.get(g, 0.0) - ship.cargo.get(g, 0.0))
		var spare: float = isle(at).stock.get(g, 0.0) - plan["keep"].get(g, 0)
		hand_load(ship, at, g, maxf(0.0, minf(want, spare)))
