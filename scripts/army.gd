class_name Army
extends RefCounted
## War on land. Barracks train squads; squads fight enemies that come within reach; watchtowers and pirate
## stockades shoot from their walls; pirates hold an island behind a stockade and raid your harbours from the sea.
## Called once per game second, after the economy. The view makes the nodes (make_squad, make_ship).

signal news(text: String)
signal removed(s: Squad)       # killed: the view drops it
signal fort_fallen(b: Dictionary)
signal ship_gone(s: Ship)      # a raiders' ship sailed off the map

const RAID_AFTER := 900.0      # no raids in the first 15 minutes...
const RAID_EVERY := 480.0      # ...then about one every 8 minutes, once citizens (tier 3) live on your islands
const LOOT_RATE := 2.0         # goods a raiding squad carries off per second at the harbour
const LOOT_MAX := 30.0         # a squad's arms are full
const HEAL := 1.5              # hit points per man per second near a barracks
const EAST_NAMES := ["Company of the Tiger", "Company of the Crane", "Company of the Dragon", "Company of the Tortoise", "Company of the Phoenix",
	"Company of the Leopard", "Company of the Serpent", "Company of the Ox", "Company of the Heron", "Company of the Bear"]
const NAMES := ["Lochos of Ares", "Lochos of Athena", "Lochos of Herakles", "Lochos of Achilles", "Lochos of Ajax",
	"Lochos of Leonidas", "Lochos of Theseus", "Lochos of Perseus", "Lochos of Hektor", "Lochos of Odysseus"]

var world: World
var economy: Economy
var sea: Sea
var ships: Array[Ship]
var squads: Array[Squad] = []
var training: Array = []       # [{"at": barracks, "kind": String, "left": seconds}]
var raids: Array = []          # [{"ship": Ship, "squads": [Squad], "harbour": Dictionary, "phase": String}]
var make_squad := Callable()   # (kind, Vector2, side) -> Squad: a new squad with its view
var make_ship := Callable()    # (kind, Vector2) -> Ship: a new ship with its view
var time := 0.0
var rng := RandomNumberGenerator.new()


func _init(w: World, e: Economy, s: Sea, list: Array[Ship]) -> void:
	world = w
	economy = e
	sea = s
	ships = list


func tick(dt := 1.0) -> void:
	time += dt
	_train(dt)
	_raid_spawn(dt)
	for s in squads.duplicate():
		if s.hp > 0.0 and s.aboard == null:
			_think(s, dt)
	_walls(dt)
	_raids(dt)
	for sh in ships.duplicate():
		if sh.has_meta("leaving") and sh.path.is_empty():
			ships.erase(sh)
			ship_gone.emit(sh)
	for s in squads.duplicate():
		if s.hp <= 0.0:
			_kill(s)
		else:
			s.lose_men()
	_draft()


# --- recruiting ---------------------------------------------------------------

## Why a barracks can't train this squad now ("" if it can): its cost on the island and the people to serve.
func train_problem(barracks: Dictionary, kind: String) -> String:
	var k: Dictionary = Squad.KINDS[kind]
	var lock := economy.lock_problem(barracks["type"], world.region(barracks["island"]))
	if lock:
		return lock
	var why := economy.cost_problem_of(k["cost"], barracks["island"])
	if why:
		return why
	if economy.sandbox:
		return ""
	var s := economy.isle(barracks["island"])
	for t in k["people"]:
		var spare: int = s.have.get(t, 0) - s.need.get(t, 0)
		if spare < k["people"][t]:
			return "Needs %d %s free of work (%d spare)" % [k["people"][t], economy.tiers[t]["name"], maxi(spare, 0)]
	return ""


func train(barracks: Dictionary, kind: String) -> bool:
	if train_problem(barracks, kind):
		return false
	economy.pay_cost(Squad.KINDS[kind]["cost"], barracks["island"])
	training.append({"at": barracks, "kind": kind, "left": float(Squad.KINDS[kind]["train"])})
	return true


func queue_of(barracks: Dictionary) -> Array:
	return training.filter(func(q): return is_same(q["at"], barracks))


func _train(dt: float) -> void:
	for q in training.duplicate():
		if not world.buildings.has(q["at"]):
			training.erase(q)
			continue
		if q != queue_of(q["at"])[0]:  # one at a time per barracks
			continue
		q["left"] -= dt
		if q["left"] <= 0.0:
			training.erase(q)
			var b: Dictionary = q["at"]
			var s: Squad = make_squad.call(q["kind"], _spot_near(b), "player")
			s.home = b["island"]
			news.emit("%s ready at the %s on %s" % [s.title, String(world.types[b["type"]]["name"]).get_slice(" (", 0).to_lower(), world.islands[b["island"]]["name"]])


## What a building trains or builds: squad kinds.
static func trained_at(type: String) -> Array:
	return Squad.KINDS.keys().filter(func(k: String) -> bool: return Squad.KINDS[k].has("train") and Squad.KINDS[k].get("at", "barracks") == type)


## Open ground just in front of a building, where a new squad forms up.
func _spot_near(b: Dictionary) -> Vector2:
	var c := world.hub(b)
	for r in range(2, 8):
		for h in Tile.within(c, r):
			if Tile.distance(h, c) == r and world.island.get(h, -1) == b["island"] and not world.occupant.has(h) \
					and world.terrain[h] != World.T.ROCK:
				return Tile.to_plane(h)
	return Tile.center(b["tiles"])


func add(s: Squad) -> void:
	if s.side == "player" and s.title.is_empty():
		var used := squads.map(func(o): return o.title)
		var east: bool = Squad.KINDS[s.kind].has("at")
		var free := (EAST_NAMES if east else NAMES).filter(func(n): return n not in used)
		s.title = free[0] if free else ("Company %d" if east else "Lochos %d") % (squads.size() + 1)
	elif s.title.is_empty():
		s.title = Squad.KINDS[s.kind]["name"]
	squads.append(s)


## Soldiers hold no other job, on the island they were raised from, and the squads cost upkeep.
func _draft() -> void:
	var d := {}
	var upkeep := 0.0
	for s in squads:
		if s.side != "player":
			continue
		upkeep += Squad.KINDS[s.kind]["upkeep"]
		var by: Dictionary = d.get_or_add(s.home, {})
		for t in Squad.KINDS[s.kind]["people"]:
			by[t] = by.get(t, 0) + s.alive()
	economy.drafted = d
	economy.army_upkeep = upkeep


# --- fighting -----------------------------------------------------------------

## A squad's turn: pick the nearest enemy in sight (a squad or a stockade or harbour), close in, strike.
## A squad under a march order keeps marching; guards don't stray far from their stockade.
func _think(s: Squad, dt: float) -> void:
	var k := s.stats()
	if s.target != null and not _valid(s.target):
		s.target = null
	if s.target == null or _dist(s, s.target) > k["aggro"] * 1.5:
		s.target = _nearest_foe(s)
	if s.target == null:
		s.fighting = false
		if s.side == "player" and not s.ordered:
			_heal(s, dt)
		elif s.kind == "guards" and s.path.is_empty() and s.post != Vector2.INF and s.plane_pos().distance_to(s.post) > 2.0:
			s.path = world.march_route(s.plane_pos(), s.post)
		return
	if s.ordered:
		s.fighting = false
		return
	var d := _dist(s, s.target)
	if d <= k["range"]:
		s.fighting = true
		s.path = PackedVector2Array()
		_hit(s.target, (k["attack"] if s.target is Squad else k.get("walls", k["attack"])) * dt)
	else:
		s.fighting = false
		var at := _pos(s.target)
		if s.path.is_empty() or s.path[s.path.size() - 1].distance_to(at) > 1.0:
			s.path = world.march_route(s.plane_pos(), at.lerp(s.plane_pos(), minf(1.0, k["range"] * 0.6 / maxf(d, 0.01))))


func _nearest_foe(s: Squad) -> Variant:
	var k := s.stats()
	var best: Variant = null
	var best_d: float = k["aggro"]
	for o in squads:
		if o.side == s.side or o.hp <= 0.0 or o.aboard:
			continue
		var d := s.plane_pos().distance_to(o.plane_pos())
		if d <= best_d:
			best = o
			best_d = d
	if s.side == "player":  # the pirates' stockade
		for b in world.buildings:
			if world.types[b["type"]].get("enemy", false):
				var d := _dist(s, b)
				if d <= best_d:
					best = b
					best_d = d
	return best


## Distance from a squad to a squad, or to the nearest edge of a building.
func _dist(s: Squad, t: Variant) -> float:
	if t is Squad:
		return s.plane_pos().distance_to(t.plane_pos())
	var best := INF
	for h: Vector2i in t["tiles"]:
		best = minf(best, s.plane_pos().distance_to(Tile.to_plane(h)) - Tile.W * 0.5)
	return maxf(0.0, best)


func _pos(t: Variant) -> Vector2:
	return t.plane_pos() if t is Squad else world.gate(t)


func _valid(t: Variant) -> bool:
	if t is Squad:
		return is_instance_valid(t) and t.hp > 0.0 and squads.has(t) and t.aboard == null
	return world.buildings.has(t) and t.get("hp", 1.0) > 0.0


## Damage lands on a squad through its armour, or on a building's walls.
func _hit(t: Variant, dmg: float) -> void:
	if t is Squad:
		t.hp -= dmg * (1.0 - float(t.stats()["armour"]))
	else:
		t["hp"] = t.get("hp", float(world.types[t["type"]]["guard"]["hp"])) - dmg


## Watchtowers shoot pirates, as well as they are manned; stockades shoot the player's squads.
func _walls(dt: float) -> void:
	for b in world.buildings:
		var g: Dictionary = world.types[b["type"]].get("guard", {})
		if g.is_empty():
			continue
		var enemy: bool = world.types[b["type"]].get("enemy", false)
		var strength := 1.0 if enemy else economy.staffing(b["island"], economy.worker_tier(world.types[b["type"]], b["island"]))
		if strength <= 0.0:
			b["status"] = "No archers on the walls: short of workers"
			continue
		var best: Squad = null
		var best_d: float = g["range"]
		for s in squads:
			if s.aboard or s.hp <= 0.0 or (s.side == "player") != enemy:
				continue
			var d := _dist(s, b)
			if d <= best_d:
				best = s
				best_d = d
		b["status"] = ("Shooting at " + best.title.to_lower()) if best else ("Holding the island" if enemy else "Keeping watch")
		if best:
			_hit(best, g["attack"] * strength * dt)
	for b in world.buildings.duplicate():
		if world.types[b["type"]].get("enemy", false) and b.get("hp", 1.0) <= 0.0:
			_take_fort(b)


func _take_fort(b: Dictionary) -> void:
	var isle: int = b["island"]
	world.remove_at(b["tiles"][0])
	world.claim_island(isle, "")
	for s in squads.duplicate():
		if s.kind == "guards" and world.island.get(Tile.from_plane(s.plane_pos()), -1) == isle:
			s.hp = 0.0  # the last guards give up and flee into the hills
	economy.gold += 400
	news.emit("The pirate stockade on %s has fallen! +400 gold. Found a colony there with a ship" % world.islands[isle]["name"])
	fort_fallen.emit(b)


func _heal(s: Squad, dt: float) -> void:
	if s.hp >= s.max_hp():
		return
	for b in world.buildings:
		if b["type"] in ["barracks", "fort"] and Tile.distance(Tile.from_plane(s.plane_pos()), world.hub(b)) <= world.types[b["type"]]["reach"]:
			s.hp = minf(s.max_hp(), s.hp + HEAL * Squad.KINDS[s.kind]["men"] * dt)
			s.regain_men()
			return


func _kill(s: Squad) -> void:
	s.lose_men()
	if s.side == "player":
		news.emit("%s has fallen" % s.title)
	else:
		var bounty: int = Squad.KINDS[s.kind]["bounty"]
		economy.gold += bounty
		var back := ""
		if s.loot:
			var stock := _home_stock(s)
			for g in s.loot:
				stock[g] = stock.get(g, 0.0) + s.loot[g]
			back = ", the loot recovered"
		news.emit("%s beaten! +%d gold%s" % [Squad.KINDS[s.kind]["name"], bounty, back])
	_drop(s)


## A squad is gone, one way or another: nobody goes on fighting it, and the view drops it.
func _drop(s: Squad) -> void:
	squads.erase(s)
	for o in squads:
		if is_same(o.target, s):
			o.target = null
			o.fighting = false
	removed.emit(s)


## Where recovered loot goes: storage on the island the raiders stand on.
func _home_stock(s: Squad) -> Dictionary:
	return economy.isle(world.island.get(Tile.from_plane(s.plane_pos()), 0)).stock


# --- the pirates of Skyros ------------------------------------------------------

## The stockade and its guards on every island the pirates hold. Called once on a new game.
func garrison() -> void:
	for i in world.islands.size():
		if world.owner(i) != "pirates":
			continue
		var c := Tile.from_plane(world.islands[i]["center"])
		for r in 40:
			var done := false
			for h in Tile.within(c, r):
				if Tile.distance(h, c) != r or world.check("stockade", h, 0):
					continue
				var b := world.place("stockade", h, 0)
				b["hp"] = float(world.types["stockade"]["guard"]["hp"])
				for k in 2:
					var g: Squad = make_squad.call("guards", _spot_near(b), "pirates")
					g.post = g.plane_pos()
				done = true
				break
			if done:
				break


# --- raids ----------------------------------------------------------------------

## Once citizens live on your islands, a pirate ship now and then lands raiders near one of your harbours.
func _raid_spawn(dt: float) -> void:
	if economy.sandbox or economy.reached < 3 or time < RAID_AFTER or not raids.is_empty():
		return
	if rng.randf() < dt / RAID_EVERY:
		raid()


## A raid on a random harbour of yours (or the one given): returns false if there is none to reach.
func raid(target := {}) -> bool:
	var harbours := world.buildings.filter(func(b): return b["type"] == "warehouse" and world.is_mine(b["island"]) and sea.has_dock(b))
	if harbours.is_empty():
		return false
	var hb: Dictionary = target if not target.is_empty() else harbours[rng.randi() % harbours.size()]
	var landing := _landing(hb)
	if landing.is_empty():
		return false
	var start := _offshore(landing[1], 30.0)
	if start == Vector2.INF:
		return false
	var ship: Ship = make_ship.call("raider", start)
	ship.path = sea.route(start, landing[1])
	var r := {"ship": ship, "squads": [], "harbour": hb, "phase": "sailing", "land": landing[0], "anchor": landing[1]}
	raids.append(r)
	news.emit("A pirate ship is making for your harbour on %s! Raise soldiers or build watchtowers" % world.islands[hb["island"]]["name"])
	return true


## Where raiders come ashore near a harbour: a beach tile away from the quay, and the water just off it.
func _landing(hb: Dictionary) -> Array:
	var c := world.hub(hb)
	for r in range(4, 16):
		for h in Tile.within(c, r):
			if Tile.distance(h, c) != r or world.island.get(h, -1) != hb["island"] or world.occupant.has(h) or world.terrain[h] == World.T.ROCK:
				continue
			for n in Tile.neighbors(h):
				if sea.has(n):
					return [Tile.to_plane(h), Tile.to_plane(n)]
	return []


func _offshore(p: Vector2, dist: float) -> Vector2:
	for k in 24:
		var a := k * TAU / 24.0
		var q := p + Vector2(cos(a), sin(a)) * dist
		var h := Tile.from_plane(q)
		if sea.has(h) and world.terrain[h] == World.T.DEEP:
			return q
	return Vector2.INF


## A raid's course: sail in, land the raiders, loot the harbour, carry it back aboard, sail off.
func _raids(dt: float) -> void:
	for r in raids.duplicate():
		var ship = r["ship"]  # untyped: once sunk it is freed, and a freed ship fits no type
		var crew: Array = r["squads"].filter(func(s): return is_instance_valid(s) and squads.has(s))
		r["squads"] = crew
		var sunk: bool = not is_instance_valid(ship) or not ships.has(ship) or ship.hp <= 0.0
		match r["phase"]:
			"sailing":
				if sunk:
					raids.erase(r)
				elif ship.path.is_empty():
					for k in 2:
						var side: Vector2 = r["land"] + Vector2(k * 0.8, 0)
						if not world.island.has(Tile.from_plane(side)):  # not into the water beside a narrow landing
							side = r["land"]
						var s: Squad = make_squad.call("raiders", side, "pirates")
						s.path = world.march_route(s.plane_pos(), world.gate(r["harbour"]))
						s.ordered = false
						crew.append(s)
					r["phase"] = "ashore"
			"ashore":
				if crew.is_empty():
					news.emit("The raiders are beaten off")
					if not sunk:
						_sail_off(ship)
					raids.erase(r)
					continue
				var done := true
				for s: Squad in crew:
					if s.fighting:
						done = false
						continue
					if not world.buildings.has(r["harbour"]):
						continue
					var at := world.gate(r["harbour"])
					if s.plane_pos().distance_to(at) < 3.5 and _carried(s) < LOOT_MAX:
						_loot(s, r["harbour"], dt)
						done = false
					elif _carried(s) < LOOT_MAX:  # still on the way there
						if s.path.is_empty():
							s.path = world.march_route(s.plane_pos(), at)
						done = done and s.path.is_empty()  # no way there: they give up
				if done:
					r["phase"] = "leaving"
					for s: Squad in crew:
						s.path = world.march_route(s.plane_pos(), r["land"])
			"leaving":
				var all_back := true
				for s: Squad in crew:
					if s.plane_pos().distance_to(r["land"]) > 1.5:
						all_back = false
						if s.path.is_empty() and not s.fighting:
							s.path = world.march_route(s.plane_pos(), r["land"])
				if crew.is_empty() or all_back:
					var took := 0.0
					for s: Squad in crew:
						took += _carried(s)
						_drop(s)
					if crew:
						news.emit("The pirates %s with %d goods" % ["slipped away" if sunk else "sailed off", int(took)])
					if not sunk:
						_sail_off(ship)
					raids.erase(r)


func _carried(s: Squad) -> float:
	var n := 0.0
	for g in s.loot:
		n += s.loot[g]
	return n


## Raiders take the goods the harbour holds most of.
func _loot(s: Squad, hb: Dictionary, dt: float) -> void:
	var stock := economy.isle(hb["island"]).stock
	var best := ""
	for g in stock:
		if stock[g] >= 1.0 and (best == "" or stock[g] > stock[best]):
			best = g
	if best == "":
		return
	var n := minf(LOOT_RATE * dt, stock[best])
	stock[best] -= n
	s.loot[best] = s.loot.get(best, 0.0) + n


func _sail_off(ship: Ship) -> void:
	var away := _offshore(ship.plane_pos(), 60.0)
	ship.path = sea.route(ship.plane_pos(), away) if away != Vector2.INF else PackedVector2Array()
	ship.set_meta("leaving", true)


# --- ships and soldiers ---------------------------------------------------------

## Squads within reach of a ship lying off their island's coast go aboard, a slot each, machines two.
func embark(ship: Ship, list: Array) -> int:
	var n := 0
	for s: Squad in list:
		if s.side != "player" or s.aboard or ship.used_slots() + Squad.room(s.kind) > ship.slots():
			continue
		if s.plane_pos().distance_to(ship.plane_pos()) > BOARD_REACH:
			continue
		s.aboard = ship
		s.path = PackedVector2Array()
		s.target = null
		s.fighting = false
		s.visible = false
		ship.troops.append(s)
		n += 1
	return n


const BOARD_REACH := 9.0  # how far from the ship soldiers can be to go aboard or be landed


## The nearest land tile within reach of the ship, or Vector2i.MAX.
func shore(ship: Ship) -> Vector2i:
	var c := Tile.from_plane(ship.plane_pos())
	for r in range(1, int(BOARD_REACH / Tile.W) + 2):
		for h in Tile.within(c, r):
			if Tile.distance(h, c) == r and world.island.has(h) and world.terrain[h] != World.T.ROCK and not world.occupant.has(h):
				return h
	return Vector2i.MAX


## Lands every squad aboard on the nearest shore, side by side.
func land(ship: Ship) -> int:
	var h := shore(ship)
	if h == Vector2i.MAX:
		return 0
	var n := 0
	for s: Squad in ship.troops:
		var at := Tile.to_plane(h) + Vector2((n % 3) * 0.9, (n / 3) * 0.9)
		if not world.island.has(Tile.from_plane(at)):
			at = Tile.to_plane(h)
		s.aboard = null
		s.position = Vector3(at.x, TerrainChunk.height_at(world, at), at.y)
		s.visible = true
		n += 1
	ship.troops.clear()
	return n


## A ship went down: whoever was aboard goes down with it.
func lost_with(ship: Ship) -> void:
	for s: Squad in ship.troops:
		_drop(s)
	if ship.troops:
		news.emit("%d squad%s drowned with the ship" % [ship.troops.size(), "" if ship.troops.size() == 1 else "s"])
	ship.troops.clear()
