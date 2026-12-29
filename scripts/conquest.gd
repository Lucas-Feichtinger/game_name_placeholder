extends RefCounted
## Taking an island by force (plans/multiplayer.md, DESIGN.md 8.5): whoever holds an island's harbour takes the island. A
## fortified harbour has walls and archers, which must be broken first, from the sea or from the land. Then the attacker's
## soldiers stand in the ring round it with no defender left in there, and a bar fills.
## Each computer counts for its own harbours and tells the other how they stand (`heard` there). Called once per game
## second, after the army.
## Use it with `const Conquest := preload("res://scripts/conquest.gd")`.

const RING := 8.0        # so far round the harbour's gate they fight for it
const CALM := 10.0       # seconds without a blow before the walls are mended
const MENDED := 0.34     # broken walls hold again from this share on

signal news(text: String)
signal broken(b: Dictionary)  # a wall or a tower of ours has fallen
signal fallen(island: int)   # ours: it goes to the other player

var world: World
var army: Army
var struck := Callable()     # (first tile, damage): a blow on the walls of the other's harbour, for his computer to count
var theirs: Array[Dictionary] = []   # the other's harbours ...
var ours: Array[Dictionary] = []     # ... and ours
var forts: Array[Dictionary] = []    # walls, gates and towers, ours ...
var their_forts: Array[Dictionary] = []
var heard := {}              # first tile -> how it stands, as his computer says
var _gen := -1

static var _rules := World.rules()


static func rule(key: String) -> float:
	return float(_rules.get_value("harbour_fort", key, 0.0))


static func fortified(b: Dictionary) -> bool:
	return b.get("type") == "warehouse" and int(b.get("tier", 1)) > 1


## Whether its walls hold: then nobody takes it, and archers shoot from them.
static func walls(b: Dictionary) -> bool:
	return fortified(b) and not b.get("down", false)


func strength(b: Dictionary) -> float:
	return clampf(float(b.get("hp", full(b))) / full(b), 0.0, 1.0)


## What a harbour's walls, a city wall or a tower can take.
func full(b: Dictionary) -> float:
	return rule("walls") if b["type"] == "warehouse" else float(world.types[b["type"]].get("hp", 1.0))


## What soldiers go for by themselves: the other's harbours and what shoots at them.
func targets() -> Array:
	return theirs + their_forts.filter(func(b: Dictionary) -> bool: return world.types[b["type"]].has("guard"))


## Whether something can be broken: a harbour whose walls stand, a wall, a gate or a tower.
func stands(b: Dictionary) -> bool:
	return b["type"] in World.FORTS or walls(b)


## What fortifying a harbour costs in a region (user, 2026-12-23: "500 gold 12 wood 10 poros and 4 tools").
static func cost(region: String) -> Dictionary:
	return _rules.get_value("harbour_fort", "cost_east" if region == "east" else "cost", {})


## How long it must be held.
static func hold(b: Dictionary) -> float:
	return rule("hold_fort" if fortified(b) else "hold")


func _init(w: World, a: Army) -> void:
	world = w
	army = a


## The islands the two players began on can't be taken yet: their forts come with the next step.
func home(i: int) -> bool:
	return i == world.home or i == world.second


## The harbour that decides over an island of ours: the fortified one, else the first.
func main_of(i: int) -> Dictionary:
	var first := {}
	for b in world.of_type(i, "warehouse"):
		if fortified(b):
			return b
		if first.is_empty():
			first = b
	return first


## Whether blows on the other's walls get to him: in war, while he is there.
func can_fight() -> bool:
	return world.war and struck.is_valid()


## A harbour of the other's that still stands there.
func is_theirs(b: Dictionary) -> bool:
	return b.has("foreign") and (b["type"] == "warehouse" or b["type"] in World.FORTS) and is_same(world.occupant.get(b["tiles"][0]), b)


## A blow on a harbour's walls. Spears and arrows do little to them, machines and ships' rams all they can.
func strike(b: Dictionary, damage: float, heavy: bool) -> void:
	if not heavy:
		damage *= rule("by_hand")
	if b.has("foreign"):
		if struck.is_valid():
			struck.call(b["tiles"][0], damage)
	elif fortified(b) or b["type"] in World.FORTS:
		b["hp"] = maxf(0.0, float(b.get("hp", full(b))) - damage)
		b["hit_at"] = army.time


func tick(dt := 1.0) -> void:
	if _gen != world.gen:
		_gen = world.gen
		theirs.assign(world.foreign.filter(func(b: Dictionary) -> bool: return b["type"] == "warehouse"))
		ours.assign(world.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "warehouse" and world.is_mine(b["island"])))
		forts.assign(world.buildings.filter(func(b: Dictionary) -> bool: return b["type"] in World.FORTS and world.is_mine(b["island"])))
		their_forts.assign(world.foreign.filter(func(b: Dictionary) -> bool: return b["type"] in World.FORTS))
	for b in theirs + their_forts:
		hear(b)
	for b in forts.duplicate():
		if b.has("hp"):
			if b["hp"] <= 0.0:
				broken.emit(b)
			elif army.time - float(b.get("hit_at", -INF)) > CALM:
				b["hp"] = float(b["hp"]) + rule("repair") * dt
				if b["hp"] >= full(b):
					b.erase("hp")
	for i in world.islands.size():
		if world.is_mine(i):
			var main := main_of(i)
			for b: Dictionary in world.of_type(i, "warehouse").duplicate():
				b["main"] = is_same(b, main)
				_mend(b, dt)
				if _besieged(b, dt):
					fallen.emit(i)
					break


## What his computer last said of this harbour.
func hear(b: Dictionary) -> void:
	var how: Array = heard.get(b["tiles"][0], [])
	if how.size() == 1:  # a wall or a tower
		b["hp"] = float(how[0])
	elif how:
		b["hp"] = float(how[0])
		b["down"] = bool(how[1])
		b["siege"] = float(how[2])
		b["main"] = bool(how[3])
		b["foes"] = int(how[4])


## The same of ours, for his.
func says(b: Dictionary) -> Array:
	if b["type"] != "warehouse":
		return [snappedf(float(b.get("hp", full(b))), 1.0)]
	return [snappedf(float(b.get("hp", rule("walls"))), 1.0), b.get("down", false), snappedf(b.get("siege", 0.0), 0.001), b.get("main", false), b.get("foes", 0)]


func _in_ring(b: Dictionary, foes: bool) -> int:
	var at := world.gate(b)
	var n := 0
	for s in army.squads:
		if s.hp > 0.0 and s.aboard == null and (s.remote and world.war if foes else s.side == "player" and not s.remote) and s.plane_pos().distance_to(at) <= RING:
			n += 1
	return n


func _mend(b: Dictionary, dt: float) -> void:
	if not fortified(b):
		return
	var hp := float(b.get("hp", rule("walls")))
	var name_: String = world.islands[b["island"]]["name"]
	if hp <= 0.0 and not b.get("down", false):
		b["down"] = true
		news.emit("The walls of your harbour on %s are broken!" % name_)
	if hp < rule("walls") and army.time - float(b.get("hit_at", -INF)) > CALM and not b.get("foes", 0):
		b["hp"] = minf(rule("walls"), hp + rule("repair") * dt)
		if b.get("down", false) and strength(b) >= MENDED:
			b["down"] = false
			news.emit("The walls of your harbour on %s stand again" % name_)


## Goes on with the fight for one of our harbours. True when it is lost.
func _besieged(b: Dictionary, dt: float) -> bool:
	var was: float = b.get("siege", 0.0)
	var foes := _in_ring(b, true) if b["main"] and world.foreign else 0
	if foes and not b.get("foes", 0) and was <= 0.0:
		news.emit("%s attacks your harbour on %s!" % [world.rival, world.islands[b["island"]]["name"]])
	b["foes"] = foes
	if home(b["island"]) or (foes == 0 and was <= 0.0):
		b["siege"] = 0.0
		return false
	if foes == 0:
		was -= dt / hold(b)
	elif not walls(b) and _in_ring(b, false) == 0:
		was += dt / hold(b)
	b["siege"] = clampf(was, 0.0, 1.0)
	return was >= 0.9999


## Archers on the walls of a harbour, as Army._walls reads a tower's.
static func guard() -> Dictionary:
	return {"attack": rule("arrows"), "range": rule("arrow_range")}
