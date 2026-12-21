class_name Ship
extends Node3D
## A ship on the sea: the player's triremes and warships, and the pirates and the Kraken of the Deep.
## Moves along a path; fighting is decided by Deep.

signal arrived(ship: Ship)
signal departed(ship: Ship)

const SPEED := 7.0  # world units (about 4 tiles) per second
const LOAD_TIME := 2.0
const MAX_STOPS := 4
## hp, damage per second, attack range, how far it spots prey, speed factor, hold slots; cost and the house tier
## that unlocks it for the ones the player builds.
const KINDS := {
	"trade": {"name": "Trireme", "hp": 100, "attack": 0, "range": 0, "aggro": 0, "speed": 1.0, "slots": 3,
		"cost": {"gold": 300, "wood": 10, "sails": 4}, "tier": 1},
	"gaulos": {"name": "Gaulos", "hp": 160, "attack": 0, "range": 0, "aggro": 0, "speed": 0.85, "slots": 6,
		"cost": {"gold": 600, "wood": 16, "sails": 8, "tools": 2}, "tier": 3},
	"warship": {"name": "War trireme", "hp": 180, "attack": 14, "range": 7, "aggro": 18, "speed": 1.2, "slots": 1,
		"cost": {"gold": 700, "wood": 12, "sails": 6, "tools": 4}, "tier": 2},
	"raider": {"name": "Pirate raiders' ship", "hp": 120, "attack": 0, "range": 0, "aggro": 0, "speed": 1.0, "slots": 2, "bounty": 100},
	"pirate": {"name": "Pirates", "hp": 90, "attack": 9, "range": 6, "aggro": 22, "speed": 1.1, "slots": 2, "bounty": 150},
	"kraken": {"name": "The Kraken", "hp": 900, "attack": 30, "range": 8, "aggro": 18, "speed": 0.35, "slots": 0, "bounty": 2000},
}
const COST: Dictionary = KINDS["trade"]["cost"]
const NAMES := ["Argo", "Nike", "Thalassa", "Eos", "Alkyone", "Delphis", "Zephyros", "Aura", "Galene", "Thetis",
	"Kymothoe", "Euploia", "Pontia", "Selene", "Halia", "Aktaia"]

const SECONDS := {"trade": ["trireme", 90.0], "gaulos": ["gaulos", 180.0], "warship": ["war_trireme", 150.0]}  # its name in the rules sheet, and the time to build one if that says nothing

static var _rules := World.rules()
static var SLOT := maxi(1, int(_rules.get_value("ships", "slot", 40)))  # a hold slot carries up to this much of one good, or one squad of soldiers

var kind := "trade"
var hp := 100.0
var age := 0.0            # seconds an enemy has been around
var fighting := false
var escort: Ship = null   # warships: the ship they guard instead of sailing a route
var bar: Node3D = null    # health bar, set by the view

var stops: Array = [{}, {}]  # warehouse buildings visited in order; {} = not set
var transfers := {}          # good -> [stop where it is loaded, stop where it is unloaded]
var cargo := {}              # good -> amount on board; each good fills whole slots of SLOT
var troops: Array = []       # squads aboard, one slot each (Squad nodes, out of the scene while at sea)
var leg := 0                 # index of the stop we sail to or wait at
var path := PackedVector2Array()
var wait := 0.0
var goto := Vector2.INF  # a spot the player sent it to by right click; it anchors there and leaves its route
var title := ""           # the ship's own name, shown in its panel
var speed_mult := 1.0  # set from Poseidon's mood
var game_speed := 1.0  # 0 = paused


## Seconds a shipwright with all its workers needs for one.
static func build_time(k: String) -> float:
	return maxf(1.0, float(_rules.get_value("ships", SECONDS[k][0] + "_seconds", SECONDS[k][1])))


func stats() -> Dictionary:
	return KINDS[kind]


func is_enemy() -> bool:
	return kind in ["pirate", "kraken", "raider"]


func set_kind(k: String) -> void:
	kind = k
	hp = KINDS[k]["hp"]


func slots() -> int:
	return int(KINDS[kind]["slots"])


## Slots taken: every good fills ceil(amount / SLOT) of them, every squad one.
func used_slots() -> int:
	var n := troops.size()
	for g in cargo:
		n += ceili(cargo[g] / float(SLOT) - 0.001)
	return n


## How much more of a good fits: what its own slots still take, plus whole free slots.
func room(g: String) -> float:
	var others := troops.size()
	for h in cargo:
		if h != g:
			others += ceili(cargo[h] / float(SLOT) - 0.001)
	return maxf(0.0, (slots() - others) * SLOT - cargo.get(g, 0.0))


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


## Step a good through: not carried -> 1→2 -> 1→3 -> ... -> every other pair of stops -> not carried.
func cycle(g: String) -> void:
	var pairs := []
	for a in stops.size():
		for b in stops.size():
			if a != b:
				pairs.append([a, b])
	var next: int = pairs.find(transfers.get(g, [])) + 1
	if next < pairs.size():
		transfers[g] = pairs[next]
	else:
		transfers.erase(g)


func add_stop() -> void:
	if stops.size() < MAX_STOPS:
		stops.append({})


func remove_stop() -> void:
	if stops.size() <= 2:
		return
	stops.pop_back()
	var last := stops.size()
	for g in transfers.keys():
		if last in transfers[g]:
			transfers.erase(g)
	leg = leg % stops.size()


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


## World units per second at the moment: the kind's speed and Poseidon's mood.
func knots() -> float:
	return SPEED * speed_mult * float(KINDS[kind]["speed"])


func plane_pos() -> Vector2:
	return Vector2(position.x, position.z)
