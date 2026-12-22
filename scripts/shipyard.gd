class_name Shipyard
extends RefCounted
## Building ships: a shipwright works off its orders one after the other. They are kept on the building itself,
## b["orders"] = [{"kind", "left": seconds of work}], so they are saved and move with it. The work goes as fast as the
## yard has workers. In sandbox a ship is there at once.

signal news(text: String)

const KINDS := ["trade", "gaulos", "warship", "junk"]  # what shipwrights build, each side of the sea its own
const MOST := 4                                 # orders a yard takes, the one on the slip included

var world: World
var economy: Economy
var sea: Sea
var launch: Callable  # (yard, kind) -> Ship: puts the finished ship on the water


func _init(w: World, e: Economy, s: Sea) -> void:
	world = w
	economy = e
	sea = s


## What this yard builds: Greek ships in the west, junks on the Jade isles.
func kinds(b: Dictionary) -> Array:
	return KINDS.filter(func(k: String) -> bool: return Ship.KINDS[k].get("region", "west") == world.region(b["island"]))


static func orders(b: Dictionary) -> Array:
	return b.get("orders", [])


## Why a yard can't take this order now ("" if it can).
func problem(b: Dictionary, kind: String) -> String:
	var tier := int(Ship.KINDS[kind]["tier"])
	if not sea.has_dock(b):
		return "No open water next to this shipwright"
	if kind not in kinds(b):
		return "Only on " + World.REGION_NAMES[Ship.KINDS[kind].get("region", "west")]
	var side := world.region(b["island"])
	if not economy.sandbox and economy.reached_in(side) < tier:
		return "Unlocks when %s live on your islands" % economy.tiers[tier + 10 if side == "east" else tier]["name"]
	if orders(b).size() >= MOST:
		return "%d ships are ordered here already" % MOST
	return economy.cost_problem_of(Ship.KINDS[kind]["cost"], b["island"])


func order(b: Dictionary, kind: String) -> bool:
	if problem(b, kind):
		return false
	economy.pay_cost(Ship.KINDS[kind]["cost"], b["island"])
	b.get_or_add("orders", []).append({"kind": kind, "left": Ship.build_time(kind)})
	if economy.sandbox:
		tick(0.0)
	return true


## Takes back an order; its whole price comes back.
func cancel(b: Dictionary, k: int) -> void:
	if k >= orders(b).size():
		return
	var kind: String = orders(b)[k]["kind"]
	orders(b).remove_at(k)
	if economy.sandbox:
		return
	var cost: Dictionary = Ship.KINDS[kind]["cost"]
	var stock := economy.isle(b["island"]).stock
	for g: String in cost:
		if g == "gold":
			economy.gold += cost[g]
		else:
			stock[g] = stock.get(g, 0.0) + cost[g]


## The yard is pulled down: everything ordered there is paid back.
func scrap(b: Dictionary) -> void:
	while orders(b):
		cancel(b, 0)


## How much of a ship is done, 0 to 1.
static func done(o: Dictionary) -> float:
	return clampf(1.0 - o["left"] / Ship.build_time(o["kind"]), 0.0, 1.0)


## Seconds until the ship on the slip is finished at the speed they work now, INF if nobody works.
func eta(b: Dictionary) -> float:
	var v := economy.speed(b)
	return orders(b)[0]["left"] / v if v > 0.0 and orders(b) else INF


func tick(dt: float) -> void:
	for b in world.buildings:
		if b["type"] != "shipwright" or orders(b).is_empty():
			continue
		var o: Dictionary = orders(b)[0]
		o["left"] = maxf(0.0, o["left"] - dt * economy.speed(b))
		while orders(b) and (economy.sandbox or orders(b)[0]["left"] <= 0.0) and sea.has_dock(b):
			var ready: Dictionary = orders(b).pop_front()
			var s: Ship = launch.call(b, ready["kind"])
			news.emit("The %s is finished at the shipwright on %s. V goes there" % [s.title, world.islands[b["island"]]["name"]])
