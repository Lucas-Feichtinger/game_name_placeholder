extends RefCounted
## What the player's islands run short of, and which of them could help each other out by ship. It looks at one island a
## second. A shortage is written on the island's first harbour ("short"), which gets the red ! (Economy.problem).
## Use it with `const Supply := preload("res://scripts/supply.gd")`.

const Texts := preload("res://scripts/texts.gd")
const EVEN := 0.05  # a minute: less than this is neither too much nor too little
const TIPS := 5

var game: Node
var ledgers := {}  # island -> ProductionScreen.ledger of it, as it was when last looked at
var _turn := 0


func _init(g: Node) -> void:
	game = g


func forget() -> void:
	ledgers.clear()


func tick() -> void:
	var mine := own()
	for i: int in ledgers.keys():
		if i not in mine:
			ledgers.erase(i)
	if mine.is_empty():
		return
	_turn = (_turn + 1) % mine.size()
	look(mine[_turn])


## The player's islands with a harbour.
func own() -> Array:
	var out := []
	for b: Dictionary in game.world.buildings:
		if b["type"] == "warehouse" and game.world.is_mine(b["island"]) and b["island"] not in out:
			out.append(b["island"])
	return out


func harbour(i: int) -> Dictionary:
	for b: Dictionary in game.world.buildings:
		if b["type"] == "warehouse" and b["island"] == i:
			return b
	return {}


func look(i: int) -> void:
	ledgers[i] = ProductionScreen.ledger(game.economy, game.world, i)
	var at := harbour(i)
	if at:
		at["short"] = shortage(i)


## What an island makes of a good and uses of it a minute. Workshops that stand still make nothing.
func _flow(r: Dictionary) -> Array:
	var works: float = 1.0 - float(r["stalled"]) / maxi(1, r["makers"].size())
	return [r["made"] * works, r["houses"] + r["work"]]


## Whether a ship on its way round brings this good to the island.
func shipped(i: int, g: String) -> bool:
	for s: Ship in game.fleet.own_ships():
		if s.kind == "warship" or not game.fleet.on_route(s) or not s.loads(g):
			continue
		for k in s.stops.size():
			if s.stops[k]["island"] == i and s.plans[k]["ashore"].has(g):
				return true
	return false


## In a few words what runs out within the next minutes ("" if nothing). Only goods the island has had before: what
## its people are still waiting for the first time is no alarm, nor is what only its own workshops pass on to each other.
func shortage(i: int) -> String:
	var warn: float = World.rules().get_value("trade", "warn_minutes", 6)
	var stock: Dictionary = game.economy.isle(i).stock
	var found := []  # [minutes, words]
	for g: String in ledgers.get(i, {}):
		var r: Dictionary = ledgers[i][g]
		if r["houses"] < EVEN and r["makers"]:  # flour, herbs...: mills that could grind more than the farms grow always run dry; if it matters, bread runs out
			continue
		var flow := _flow(r)
		var gap: float = flow[1] - flow[0]
		if gap < EVEN or not stock.has(g):
			continue
		var left: float = stock[g] / gap
		var name: String = Texts.good_name(g)
		if stock[g] < 0.5:
			found.append([0.0, "%s: none left%s" % [name, ", the ship brings too little" if shipped(i, g) else ""]])
		elif left <= warn and not shipped(i, g):
			found.append([left, "%s: %d min left" % [name, ceili(left)]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if found.is_empty():
		return ""
	return found[0][1] + (" (and %d more)" % (found.size() - 1) if found.size() > 1 else "")


## What one island makes too much of and another lacks, while no ship brings it: {good, from, to (islands), rate},
## the biggest gap first.
func tips() -> Array:
	var out := []
	for to: int in ledgers:
		for g: String in ledgers[to]:
			var need := _flow(ledgers[to][g])
			var gap: float = need[1] - need[0]
			if gap < EVEN or shipped(to, g):
				continue
			var best := {}
			for from: int in ledgers:
				if from == to or not ledgers[from].has(g):
					continue
				var have := _flow(ledgers[from][g])
				var rate := minf(gap, have[0] - have[1])
				if rate >= EVEN and rate > best.get("rate", 0.0):
					best = {"good": g, "from": from, "to": to, "rate": rate}
			if best:
				out.append(best)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rate"] > b["rate"])
	return out.slice(0, TIPS)


## The ship that would take a tip on: one whose route calls at both islands already, else one without a route.
func carrier(tip: Dictionary) -> Ship:
	var free: Ship = null
	for s: Ship in game.fleet.own_ships():
		if s.kind == "warship" or s.escort:
			continue
		if game.fleet.route_ok(s):
			var calls := s.stops.map(func(b: Dictionary) -> int: return b["island"])
			if tip["from"] in calls and tip["to"] in calls:
				return s
		elif free == null and s.stops.all(func(b: Dictionary) -> bool: return b.is_empty()):
			free = s
	return free


## Plans a tip: a slot of the good from the one harbour to the other. A new route waits for "Set sail".
func take(tip: Dictionary) -> Ship:
	var s := carrier(tip)
	if s == null:
		return null
	if not game.fleet.route_ok(s):
		game.fleet.plan_stop(s, 0, harbour(tip["from"]))
		game.fleet.plan_stop(s, 1, harbour(tip["to"]))
	var calls := s.stops.map(func(b: Dictionary) -> int: return b["island"])
	var k := calls.find(tip["from"])
	s.set_aboard(k, tip["good"], Ship.SLOT)
	s.set_ashore(calls.find(tip["to"]), tip["good"], Ship.ALL)
	if _flow(ledgers[tip["from"]][tip["good"]])[1] > 0.0:  # its own people use it too
		s.set_keep(k, tip["good"], Ship.SLOT / 2)
	return s
