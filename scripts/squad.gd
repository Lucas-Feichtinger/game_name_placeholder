class_name Squad
extends Node3D
## A squad of soldiers on land: the player orders squads, not single men. Its hit points are its men's together;
## as it takes damage, men fall from the back ranks. It marches in formation along a route, and fights whatever
## enemy comes within reach unless it is under a march order. Fighting is decided by Army.

signal arrived(s: Squad)

## men, hit points per man, damage per second, reach, how far it spots enemies, march speed (units/s), the share
## of damage its armour stops; walls: damage a second to buildings, where it differs; at: where it is trained (barracks
## unless told); machine: the crew pulls one; slots: how many of a ship's it takes up (1). For the player's: what it costs, whose people serve in it, upkeep, training time.
const KINDS := {
	"hoplites": {"name": "Hoplites", "men": 8, "hp": 30, "attack": 12, "range": 1.7, "aggro": 7, "speed": 2.0,
		"armour": 0.35, "cost": {"gold": 120, "armour": 8}, "people": {3: 8}, "upkeep": 12, "train": 30, "side": "player",
		"about": "Spartiates in bronze: a wall of shields and spears. They hold the line and break raiders up close."},
	"archers": {"name": "Archers (Toxotai)", "men": 8, "hp": 18, "attack": 8, "range": 9.0, "aggro": 11, "speed": 2.3,
		"armour": 0.0, "cost": {"gold": 80, "bows": 8}, "people": {2: 8}, "upkeep": 8, "train": 25, "side": "player",
		"about": "Perioikoi with bows. They shoot from 9 away; keep them behind the hoplites."},
	"warriors": {"name": "Warriors (Ji)", "men": 6, "hp": 20, "attack": 7, "range": 1.7, "aggro": 7, "speed": 2.2, "at": "fort",
		"armour": 0.1, "cost": {"gold": 60, "poles": 4}, "people": {12: 6}, "upkeep": 6, "train": 20, "side": "player",
		"about": "Craftsmen with halberds and hide armour. Cheap and quick to raise, but no match for hoplites."},
	"crossbowcart": {"name": "Crossbow cart", "men": 6, "hp": 14, "attack": 8, "range": 11.0, "aggro": 13, "speed": 1.1, "at": "warworkshop",
		"armour": 0.0, "cost": {"gold": 150, "poles": 6, "bronze": 2}, "people": {12: 6}, "upkeep": 10, "train": 45, "side": "player", "machine": true, "slots": 2,
		"about": "A great crossbow on wheels. It stops to shoot, far and hard, and is helpless up close."},
	"trebuchet": {"name": "Trebuchet", "men": 6, "hp": 14, "attack": 2, "walls": 10, "range": 14.0, "aggro": 16, "speed": 1.1, "at": "warworkshop",
		"armour": 0.0, "cost": {"gold": 250, "poles": 10, "bronze": 4}, "people": {12: 6}, "upkeep": 14, "train": 60, "side": "player", "machine": true, "slots": 2,
		"about": "Its crew hauls on the ropes and stones fly at walls from out of reach. It hardly hits soldiers."},
	"raiders": {"name": "Pirate raiders", "men": 6, "hp": 25, "attack": 9, "range": 1.7, "aggro": 8, "speed": 2.2,
		"armour": 0.1, "bounty": 60, "side": "pirates",
		"about": "They land from a pirate ship, loot your harbour and sail off with what they carry."},
	"guards": {"name": "Stockade guards", "men": 8, "hp": 28, "attack": 10, "range": 1.7, "aggro": 9, "speed": 1.8,
		"armour": 0.2, "bounty": 80, "side": "pirates",
		"about": "Pirates guarding their stockade. Beat them and the stockade to free the island."},
}
const ROW := 4         # men side by side
const SPACING := 0.3   # between men
const Machines := preload("res://scripts/grown_machines.gd")
const CREW := [Vector3(-0.34, 0, 0.78), Vector3(0.34, 0, 0.78), Vector3(-0.62, 0, 0.3), Vector3(0.62, 0, 0.3), Vector3(-0.6, 0, -0.5), Vector3(0.6, 0, -0.5)]  # round a machine
const FALLEN_FOR := 8.0  # seconds a fallen soldier lies before he is gone

var kind := "hoplites"
var side := "player"
var title := ""          # the squad's own name, shown in its panel
var hp := 0.0
var home := 0            # the island whose people serve in it and who pay for it
var path := PackedVector2Array()
var ordered := false     # marching under the player's order: it does not stop to fight on the way
var target: Variant = null  # the Squad or the building (Dictionary) it fights
var fighting := false
var aboard: Ship = null  # the ship carrying it, or null when it stands on land
var loot := {}           # raiders: goods carried off
var post := Vector2.INF  # guards: the spot they hold and return to
var world: World
var game_speed := 1.0
var men: Array[Worker] = []
var _heading := 0.0


func stats() -> Dictionary:
	return KINDS[kind]


func max_hp() -> float:
	return float(KINDS[kind]["men"] * KINDS[kind]["hp"])


func alive() -> int:
	return ceili(hp / KINDS[kind]["hp"] - 0.001)


func plane_pos() -> Vector2:
	return Vector2(position.x, position.z)


func is_enemy() -> bool:
	return side != "player"


## How many slots of a ship it takes up.
static func room(kind_: String) -> int:
	return int(KINDS[kind_].get("slots", 1))


## A squad at full strength with its men in formation.
static func make(kind_: String, w: World, at: Vector2) -> Squad:
	var s := Squad.new()
	s.kind = kind_
	s.side = KINDS[kind_]["side"]
	s.world = w
	s.hp = s.max_hp()
	s.position = Vector3(at.x, TerrainChunk.height_at(w, at), at.y)
	if KINDS[kind_].has("machine"):
		var mi := MeshInstance3D.new()
		mi.name = "Machine"
		mi.mesh = Machines.mesh(kind_)
		s.add_child(mi)
	for i in KINDS[kind_]["men"]:
		var m := Worker.soldier(kind_, i)
		s.add_child(m)
		s.men.append(m)
	s._place_men()
	return s


## Where man i stands in the formation, in the squad's frame (front is +z, the way it faces).
func slot(i: int) -> Vector3:
	if KINDS[kind].has("machine"):
		return CREW[i % CREW.size()]
	var n: int = KINDS[kind]["men"]
	var row := i / ROW
	var col := i % ROW
	var across := mini(ROW, n - row * ROW)
	return Vector3((col - (across - 1) * 0.5) * SPACING, 0, -row * SPACING * 1.15 + (i % 2) * 0.03)


func _place_men() -> void:
	for i in men.size():
		men[i].position = slot(i)


func _process(dt: float) -> void:
	dt *= game_speed
	if aboard:
		return
	var here := plane_pos()
	var moving := false
	if not path.is_empty():
		var to := path[0] - here
		var step: float = KINDS[kind]["speed"] * dt
		if to.length() > 0.01:
			_heading = atan2(to.x, to.y)
		if to.length() <= step:
			here = path[0]
			path.remove_at(0)
			if path.is_empty():
				ordered = false
				arrived.emit(self)
		else:
			here += to.normalized() * step
		moving = true
	elif fighting and target != null:
		var at: Vector2 = target.plane_pos() if target is Squad else Tile.center(target["tiles"])
		var to := at - here
		if to.length() > 0.01:
			_heading = atan2(to.x, to.y)
	rotation.y = lerp_angle(rotation.y, _heading, minf(1.0, dt * 6.0))
	position = Vector3(here.x, TerrainChunk.height_at(world, here), here.y)
	var pose := "march" if moving else ("shoot" if kind == "archers" else "dig" if KINDS[kind].has("machine") else "thrust") if fighting else "stand"
	for i in men.size():
		var m := men[i]
		var g := global_transform * slot(i)  # each man on the ground under his own feet
		m.position = slot(i) + Vector3(0, TerrainChunk.height_at(world, Vector2(g.x, g.z)) - position.y, 0)
		m.kind = pose
		m.active = pose != "stand"


## Men fall from the back as hit points run out; the fallen lie on the ground for a while.
func lose_men() -> void:
	while men.size() > maxi(alive(), 0):
		var m: Worker = men.pop_back()
		var at := m.global_transform
		remove_child(m)
		if get_parent():
			get_parent().add_child(m)
			m.global_transform = at
			m.fall()
			get_tree().create_timer(FALLEN_FOR).timeout.connect(m.queue_free)
		else:
			m.queue_free()


## Men come back as a wounded squad heals.
func regain_men() -> void:
	while men.size() < alive():
		var m := Worker.soldier(kind, men.size())
		add_child(m)
		men.append(m)
	_place_men()
