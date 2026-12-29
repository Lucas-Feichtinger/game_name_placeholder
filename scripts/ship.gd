class_name Ship
extends Node3D
## A ship on the sea: the player's triremes and warships, and enemies.
## Moves along a path; fighting is decided by SeaFights.

signal arrived(ship: Ship)
signal departed(ship: Ship)

const SPEED := 7.0  # world units (about 4 tiles) per second
const LOAD_TIME := 2.0
const MAX_STOPS := 4
const ALL := 0  # in a plan: all of a good that is aboard
## hp, damage per second, attack range, how far it spots prey, speed factor, hold slots; cost and the house tier
## that unlocks it for the ones the player builds, and the side of the sea that builds it ("west" if not said).
const KINDS := {
	"trade": {"name": "Trireme", "hp": 100, "attack": 0, "range": 0, "aggro": 0, "speed": 1.0, "slots": 3,
		"cost": {"gold": 300, "wood": 10, "sails": 4}, "tier": 1},
	"gaulos": {"name": "Gaulos", "hp": 160, "attack": 0, "range": 0, "aggro": 0, "speed": 0.85, "slots": 6,
		"cost": {"gold": 600, "wood": 16, "sails": 8, "tools": 2}, "tier": 3},
	"warship": {"name": "War trireme", "hp": 180, "attack": 14, "range": 7, "aggro": 18, "speed": 1.2, "slots": 1,
		"cost": {"gold": 700, "wood": 12, "sails": 6, "tools": 4}, "tier": 2},
	"junk": {"name": "Junk", "hp": 180, "attack": 0, "range": 0, "aggro": 0, "speed": 0.8, "slots": 8,
		"cost": {"gold": 700, "poles": 24}, "tier": 2, "region": "east"},
	"pirate": {"name": "Ship of the Telchines", "hp": 90, "attack": 9, "range": 6, "aggro": 22, "speed": 1.1, "slots": 2, "bounty": 150},
	"kraken": {"name": "The Kraken", "hp": 900, "attack": 30, "range": 8, "aggro": 18, "speed": 0.35, "slots": 0, "bounty": 2000},
}
const COST: Dictionary = KINDS["trade"]["cost"]
const NAMES := ["Argo", "Nike", "Thalassa", "Eos", "Alkyone", "Delphis", "Zephyros", "Aura", "Galene", "Thetis",
	"Kymothoe", "Euploia", "Pontia", "Selene", "Halia", "Aktaia"]

const SECONDS := {"trade": ["trireme", 90.0], "gaulos": ["gaulos", 180.0], "warship": ["war_trireme", 150.0], "junk": ["junk", 210.0]}  # its name in the rules sheet, and the time to build one if that says nothing

static var _rules := World.rules()
static var SLOT := maxi(1, int(_rules.get_value("ships", "slot", 40)))  # a hold slot carries up to this much of one good, or one squad of soldiers

var kind := "trade"
var hp := 100.0
var fighting := false
var escort: Ship = null   # warships: the ship they guard instead of sailing a route
var bar: Node3D = null    # health bar, set by the view

var stops: Array = [{}, {}]  # warehouse buildings visited in order; {} = not set
var plans: Array = [new_plan(), new_plan()]  # what happens at each of those stops, see new_plan()
var stuck := {}              # good -> the stop that had no room for all of it the last time
var cargo := {}              # good -> amount on board; each good fills whole slots of SLOT
var troops: Array = []       # squads aboard, one slot each (Squad nodes, out of the scene while at sea)
var leg := 0                 # index of the stop we sail to or wait at
var path := PackedVector2Array()
var wait := 0.0
var assault := {}         # warships: the harbour whose walls it is to break
var goto := Vector2.INF  # a spot the player sent it to by right click; it anchors there and leaves its route
var title := ""           # the ship's own name, shown in its panel
var remote := false     # the other player's: his computer sails it (Net)
var told: Array = []    # ... and what he says it has aboard, see ShipView.aboard
var level := 0          # the Telchines': how strong it is (Telchines.LEVELS), ...
var might := 1.0        # ... its health and blows times this ...
var bare := false       # ... whether it is one of those without a sail, which only look different ...
var hunts := false      # ... and whether it is after a trading ship
var struck_by := ""     # the Telchines': "player" or "rival", whoever struck it last
var spared := 0.0       # seconds the Telchines still leave it alone
var fetch := false      # sent to the lair of the Telchines for what lies on the beach there
var nid := 0            # its number between the two computers
var earned := 0         # gold its last visit to a place of others brought, less what it paid there
var speed_mult := 1.0  # set from Poseidon's mood
var game_speed := 1.0  # 0 = paused


## Seconds a shipwright with all its workers needs for one.
static func build_time(k: String) -> float:
	return maxf(1.0, float(_rules.get_value("ships", SECONDS[k][0] + "_seconds", SECONDS[k][1])))


## Gold a minute for one, wherever it is.
static func upkeep(k: String) -> float:
	return float(_rules.get_value("ships", SECONDS[k][0] + "_upkeep", 0.0)) if SECONDS.has(k) else 0.0


func stats() -> Dictionary:
	return KINDS[kind]


## The name of its picture.
func icon() -> String:
	return "ship_raider" if bare else "ship_" + kind


## Its health when nothing is broken.
func full() -> float:
	return float(KINDS[kind]["hp"]) * might


## Not one of the player's own: the Telchines', and the other player's, whom one may be at peace with (SeaFights.hostile).
func is_enemy() -> bool:
	return remote or is_wild()


## No player's at all.
func is_wild() -> bool:
	return kind in ["pirate", "kraken"]


func set_kind(k: String) -> void:
	kind = k
	hp = KINDS[k]["hp"]


func slots() -> int:
	return int(KINDS[kind]["slots"])


## Slots its soldiers take: a squad one, a machine with its crew two.
func troop_slots() -> int:
	return troops.reduce(func(n: int, s: Squad) -> int: return n + Squad.room(s.kind), 0)


## Slots taken: every good fills ceil(amount / SLOT) of them, every squad what it needs.
func used_slots() -> int:
	var n := troop_slots()
	for g in cargo:
		n += ceili(cargo[g] / float(SLOT) - 0.001)
	return n


## How much more of a good fits: what its own slots still take, plus whole free slots.
func room(g: String) -> float:
	return room_in(cargo, g, slots() - troop_slots())


static func room_in(hold: Dictionary, g: String, free: int) -> float:
	for h in hold:
		if h != g:
			free -= ceili(hold[h] / float(SLOT) - 0.001)
	return maxf(0.0, free * SLOT - hold.get(g, 0.0))


## Puts up to n of a good aboard; returns how much went.
func load(g: String, n: float) -> float:
	n = minf(n, room(g))
	if n > 0.0:
		cargo[g] = cargo.get(g, 0.0) + n
	return n


## Takes up to n of a good off; returns how much came.
func unload(g: String, n: float) -> float:
	n = minf(n, cargo.get(g, 0.0))
	cargo[g] = cargo.get(g, 0.0) - n
	if cargo[g] <= 0.001:
		cargo.erase(g)
	return n


func carried() -> float:
	var n := 0.0
	for g in cargo:
		n += cargo[g]
	return n


# --- the route: what goes ashore and aboard at each stop ------------------------------

## ashore: good -> how much is brought ashore (ALL: whatever is aboard); aboard: good -> how much is taken aboard;
## keep: good -> how much always stays on the island.
static func new_plan() -> Dictionary:
	return {"ashore": {}, "aboard": {}, "keep": {}}


## Whether the route does anything with a good, or takes it aboard anywhere.
func planned(g: String) -> bool:
	return lands(g) or loads(g)


func lands(g: String) -> bool:
	return plans.any(func(p: Dictionary) -> bool: return p["ashore"].has(g))


func loads(g: String) -> bool:
	return plans.any(func(p: Dictionary) -> bool: return p["aboard"].has(g))


## Stop k takes n of a good aboard; 0: none. With two stops there is only one place it can be for, so the other one
## brings it ashore without being told.
func set_aboard(k: int, g: String, n: int) -> void:
	var p: Dictionary = plans[k]
	if n <= 0:
		p["aboard"].erase(g)
		p["keep"].erase(g)
		_prune()
		return
	var fresh: bool = not p["aboard"].has(g)
	p["aboard"][g] = mini(n, slots() * SLOT)
	p["ashore"].erase(g)
	if fresh and stops.size() == 2 and not plans[1 - k]["aboard"].has(g):
		plans[1 - k]["ashore"][g] = ALL


## Stop k brings n of a good ashore, or ALL of it.
func set_ashore(k: int, g: String, n: int) -> void:
	plans[k]["ashore"][g] = maxi(ALL, n)
	plans[k]["aboard"].erase(g)
	plans[k]["keep"].erase(g)


func set_keep(k: int, g: String, n: int) -> void:
	if n > 0:
		plans[k]["keep"][g] = n
	else:
		plans[k]["keep"].erase(g)


## What no stop takes aboard any more need not be brought ashore either.
func _prune() -> void:
	for p: Dictionary in plans:
		for g: String in p["ashore"].keys():
			if not loads(g):
				p["ashore"].erase(g)


## The hold on a round where every island has enough: for each stop {arrive, off, leave, short}, all good -> amount.
## off is brought ashore there, short no longer fits. The second round counts: the first starts with an empty hold.
func forecast() -> Array:
	var hold := {}
	var out := []
	for time in 2:
		out.clear()
		for p: Dictionary in plans:
			var one := {"arrive": hold.duplicate(), "off": {}, "short": {}}
			for g: String in p["ashore"]:
				if hold.has(g):
					var n: float = hold[g] if p["ashore"][g] == ALL else minf(hold[g], p["ashore"][g])
					one["off"][g] = n
					hold[g] -= n
					if hold[g] <= 0.001:
						hold.erase(g)
			for g: String in p["aboard"]:
				var want: float = p["aboard"][g]
				if not lands(g):  # it never leaves the ship: no more each round
					want = maxf(0.0, want - hold.get(g, 0.0))
				var n := minf(want, room_in(hold, g, slots()))
				if n < want:
					one["short"][g] = want - n
				if n > 0.0:
					hold[g] = hold.get(g, 0.0) + n
			one["leave"] = hold.duplicate()
			out.append(one)
	return out


## Routes from before every stop had its own plan: good -> [stop where it is loaded, stop where it is unloaded], as
## much as there was. The goods of a stop share the hold.
func take_transfers(old: Dictionary) -> void:
	for g: String in old:
		var from := int(old[g][0])
		var to := int(old[g][1])
		if maxi(from, to) >= plans.size():
			continue
		var beside: int = old.values().filter(func(t: Array) -> bool: return int(t[0]) == from).size()
		plans[from]["aboard"][g] = maxi(1, slots() / beside) * SLOT
		plans[to]["ashore"][g] = ALL


## The plans of a save (JSON knows no whole numbers).
func take_plans(rows: Array) -> void:
	plans.clear()
	for k in stops.size():
		var p := new_plan()
		for part: String in p:
			var had: Dictionary = rows[k].get(part, {}) if k < rows.size() else {}
			for g: String in had:
				p[part][g] = int(had[g])
		plans.append(p)


func add_stop(harbour := {}) -> void:
	if stops.size() < MAX_STOPS:
		stops.append(harbour)
		plans.append(new_plan())


## Takes stop k off the route with its plan; the last one unless told.
func remove_stop(k := stops.size() - 1) -> void:
	if stops.size() <= 2:
		return
	stops.remove_at(k)
	plans.remove_at(k)
	_prune()
	stop_gone(k)


## Stop k is off the route: on to the one that follows. Also for the other ships on the same route.
func stop_gone(k: int) -> void:
	stuck.clear()
	if leg > k or (leg == k and wait > 0.0):  # lying there it goes on to the one that follows
		leg -= 1
	leg = posmod(leg, stops.size())


func _process(dt: float) -> void:
	dt *= game_speed
	position.y = sin(Time.get_ticks_msec() * 0.002 + position.x) * 0.04  # gentle bob
	if wait > 0.0:
		wait -= dt
		if wait <= 0.0:
			departed.emit(self)
		return
	if path.is_empty():
		return
	var here := Vector2(position.x, position.z)
	var to := path[0] - here
	var step := knots() * dt
	if path.size() == 1:  # ease in to the last spot instead of stopping dead
		step *= clampf(to.length() / 1.5, 0.3, 1.0)
	if to.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-to.y, to.x), minf(1.0, dt * 6.0))
	if to.length() <= step:
		here = path[0]
		path.remove_at(0)
		if path.is_empty():
			arrived.emit(self)
	else:
		here += to.normalized() * step
	position.x = here.x
	position.z = here.y


## World units per second at the moment: the kind's speed, Poseidon's mood, and how deep it lies.
func knots() -> float:
	return SPEED * speed_mult * float(KINDS[kind]["speed"]) * burden()


## How full its hold is, 0 to 1: goods by their amount, soldiers by their slots. The other player's by the slots he told.
func load_share() -> float:
	if slots() <= 0:
		return 0.0
	return clampf(float(told.size()) if remote else carried() / SLOT + troop_slots(), 0.0, slots()) / slots()


## What is left of its speed under its load (user, 2026-12-25: "ships should become slower when loaded too much"): all of it
## up to a share of the hold, from there on less and less, down to what a full one makes.
func burden() -> float:
	return 1.0 if is_wild() else burden_at(load_share())


static func burden_at(share: float) -> float:
	var free := clampf(float(_rules.get_value("ships", "light", 0.5)), 0.0, 0.99)
	var full := clampf(float(_rules.get_value("ships", "full_speed", 0.65)), 0.1, 1.0)
	return lerpf(1.0, full, clampf((share - free) / (1.0 - free), 0.0, 1.0))


func plane_pos() -> Vector2:
	return Vector2(position.x, position.z)
