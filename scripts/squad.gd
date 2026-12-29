class_name Squad
extends Node3D
## A squad of soldiers on land: the player orders squads, not single men. Its hit points are its men's together;
## as it takes damage, men fall from the back ranks. It marches in formation along a route, and fights whatever
## enemy comes within reach unless it is under a march order. Fighting is decided by Army.

signal arrived(s: Squad)

## men, hit points per man, damage per second, reach, how far it spots enemies, march speed (units/s), the share
## of damage its armour stops; walls: damage a second to buildings, where it differs; at: where it is trained (barracks
## unless told); machine: the crew pulls one; slots: how many of a ship's it takes up (1). For the player's: what it costs, whose people serve in it, training time; upkeep: [troops] in the rules sheet.
const KINDS := {
	"hoplites": {"name": "Hoplites", "men": 8, "hp": 30, "attack": 12, "range": 1.7, "aggro": 7, "speed": 2.0,
		"armour": 0.35, "cost": {"gold": 120, "armour": 8}, "people": {3: 8}, "train": 30, "side": "player",
		"about": "Spartiates in bronze: a wall of shields and spears. They hold the line and break any foe up close."},
	"archers": {"name": "Archers (Toxotai)", "men": 8, "hp": 18, "attack": 8, "range": 9.0, "aggro": 11, "speed": 2.3,
		"armour": 0.0, "cost": {"gold": 80, "bows": 8}, "people": {2: 8}, "train": 25, "side": "player",
		"about": "Perioikoi with bows. They shoot from 9 away; keep them behind the hoplites."},
	"spartans": {"name": "Spartans", "men": 8, "hp": 42, "attack": 17, "range": 1.7, "aggro": 7, "speed": 2.1,
		"armour": 0.42, "people": {}, "side": "player",
		"about": "Hired on Kythera, raised for nothing but war. Nobody holds a line longer or breaks one faster."},
	"warriors": {"name": "Warriors (Ji)", "men": 6, "hp": 20, "attack": 7, "range": 1.7, "aggro": 7, "speed": 2.2, "at": "fort",
		"armour": 0.1, "cost": {"gold": 60, "poles": 4}, "people": {12: 6}, "train": 20, "side": "player",
		"about": "Craftsmen with halberds and hide armour. Cheap and quick to raise, but no match for hoplites."},
	"crossbowcart": {"name": "Crossbow cart", "men": 6, "hp": 14, "attack": 8, "range": 11.0, "aggro": 13, "speed": 1.1, "at": "warworkshop",
		"armour": 0.0, "cost": {"gold": 150, "poles": 6, "bronze": 2}, "people": {12: 6}, "train": 45, "side": "player", "machine": true, "slots": 2,
		"about": "A great crossbow on wheels. It stops to shoot, far and hard, and is helpless up close."},
	"trebuchet": {"name": "Trebuchet", "men": 6, "hp": 14, "attack": 2, "walls": 10, "range": 14.0, "aggro": 16, "speed": 1.1, "at": "warworkshop",
		"armour": 0.0, "cost": {"gold": 250, "poles": 10, "bronze": 4}, "people": {12: 6}, "train": 60, "side": "player", "machine": true, "slots": 2,
		"about": "Its crew hauls on the ropes and stones fly at walls from out of reach. It hardly hits soldiers."},
	"raiders": {"name": "Telchines", "men": 6, "hp": 25, "attack": 9, "range": 1.7, "aggro": 8, "speed": 2.2,
		"armour": 0.1, "side": "pirates",
		"about": "Demons of the sea with mauls, and great shells for shields."},
	"guards": {"name": "Telchin guards", "men": 8, "hp": 28, "attack": 10, "range": 1.7, "aggro": 9, "speed": 1.8,
		"armour": 0.2, "side": "pirates",
		"about": "Telchines with tridents who guard their hold. While its walls stand they stay behind them; then they go for whoever comes near."},
}
## How a squad stands: its name, how far apart the men are (side by side, one behind the other), how far each may be out
## of line, how much the line opens in a fight, and how far a man leaves it. What it does to a fight: [battle] in the rules.
const FORMS := {
	"line": {"name": "Line", "gap": Vector2(0.5, 0.62), "loose": 1.0, "wide": 2.1, "leash": 2.6},
	"wall": {"name": "Shield wall", "gap": Vector2(0.36, 0.42), "loose": 0.15, "wide": 1.0, "leash": 0.45},
	"loose": {"name": "Loose order", "gap": Vector2(1.05, 1.05), "loose": 2.2, "wide": 1.2, "leash": 3.0},
	"wedge": {"name": "Wedge", "gap": Vector2(0.56, 0.56), "loose": 0.5, "wide": 1.6, "leash": 2.6},
}
const ORDERS := ["charge", "hold", "free", "follow", "back"]
const Rig := preload("res://scripts/rig.gd")
const Sounds := preload("res://scripts/sounds.gd")
const BattleFx := preload("res://scripts/battle_fx.gd")
const Figures := preload("res://scripts/figures.gd")
const WarRigs := preload("res://scripts/war_rigs.gd")
const CREW := {  # round a machine: as it rolls, and as it shoots
	"roll": [Vector3(-0.3, 0, 0.95), Vector3(0.3, 0, 0.95), Vector3(-0.72, 0, 0.1), Vector3(0.72, 0, 0.1), Vector3(-0.22, 0, -0.86), Vector3(0.22, 0, -0.86)],
	"crossbowcart": [Vector3(-0.25, 0, -0.72), Vector3(0.25, 0, -0.72), Vector3(-0.68, 0, 0.0), Vector3(0.68, 0, 0.05), Vector3(-0.75, 0, -0.65), Vector3(0.78, 0, -0.6)],
	"trebuchet": [Vector3(-0.36, 0, 0.78), Vector3(-0.12, 0, 0.84), Vector3(0.12, 0, 0.84), Vector3(0.36, 0, 0.78), Vector3(-0.55, 0, -0.95), Vector3(0.55, 0, -0.95)],
}
## How far a man's weapon reaches (between him and his foe).
const REACH := {"spear": 1.0, "pole": 0.94, "sword": 0.66, "bow": 0.55, "none": 0.5}
const TAKES_BLOW := 0.8    # a man his squad has lost falls to the next blow, or after so many seconds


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
var might := 1.0         # the Telchines': their health and blows times this
var lair := false        # a guard of the Telchines' lair, which both players see
var order := "free"      # one of ORDERS: free: they fight whom they see
var form := "line"       # one of FORMS
var abreast := 0         # men side by side, where the player drew the line; 0: as usual
var facing := NAN        # the way they look when nobody is about, or NAN
var leader: Squad = null # whom they follow
var fire := true         # archers and machines: may they shoot
var run_up := 0.0        # how far they have run in this charge
var shock_until := 0.0   # until then (Army.time) they strike as a charge does
var struck := ""         # "side" or "back" when they were last taken there ...
var struck_at := -99.0   # ... and when (Army.time)
var morale := 0.0        # 0 to 100: how content the people of their home are (Army._spirits); the Telchines have none
var livery := []         # [cloth, trim] of the other player's men, so that nobody takes them for ours
var remote := false      # the other player's: his computer moves it and says how it is (Net)
var nid := 0             # its number between the two computers
var haste := 1.0         # remote: how much faster it must go to be where it is over there
var post := Vector2.INF  # guards: the spot they hold and return to
var world: World
var game_speed := 1.0
var men: Array[Worker] = []
var dying: Array[Worker] = []  # lost already, but still on their feet until the blow lands
var _heading := 0.0
var _machine: MeshInstance3D
var _does := ""          # what the machine does
var _next_shot := 0.0
var _won := 0.0          # they cheer until then
var _anchor := Vector2.ZERO  # the middle of the line
var _wide := 1.0         # how far it has opened
var _still := false      # every man stands where he should and has nothing to do


func stats() -> Dictionary:
	return KINDS[kind]


func max_hp() -> float:
	return float(KINDS[kind]["men"] * KINDS[kind]["hp"]) * might


func alive() -> int:
	return ceili(hp / (KINDS[kind]["hp"] * might) - 0.001)


func plane_pos() -> Vector2:
	return Vector2(position.x, position.z)


func is_enemy() -> bool:
	return side != "player"


static var _rules := World.rules()

static func rule(key: String) -> float:
	return float(_rules.get_value("battle", key, 1.0))


## The damage a second that an attack really does: all fights, on land and at sea, go at the pace of the rules sheet.
static func blow(attack: float) -> float:
	return attack * rule("pace")


## How much harder they strike for the town behind them, 1 as usual.
func spirit() -> float:
	return 1.0 + rule("morale_buff") * morale / 100.0


## Shoots from afar.
func ranged() -> bool:
	return KINDS[kind]["range"] > 3.0


## A shield wall needs shields; a machine has no formation at all.
static func can_form(kind_: String, form_: String) -> bool:
	if KINDS[kind_].has("machine"):
		return false
	return form_ != "wall" or Figures.ARMY[kind_][0][4] in ["aspis", "scallop"]


## Units a second, as it stands and with its orders.
func pace() -> float:
	var v: float = KINDS[kind]["speed"] * haste
	if form == "wall":
		v *= rule("wall_speed")
	elif form == "loose":
		v *= rule("loose_speed")
	return v * rule("charge_speed") if order == "charge" else v


## The way it looks.
func look() -> Vector2:
	return Vector2(sin(_heading), cos(_heading))


func turn_to(way: Vector2, at_once := false) -> void:
	_heading = atan2(way.x, way.y)
	if at_once:
		rotation.y = _heading
	_still = false


## Where a blow from there takes it: "" from the front, "side" or "back".
func side_of(from: Vector2) -> String:
	var to := from - plane_pos()
	if to.length() < 0.05:
		return ""
	var a := absf(look().angle_to(to))
	return "" if a < 1.05 else "side" if a < 2.2 else "back"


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
		s._machine = MeshInstance3D.new()
		s._machine.name = "Machine"
		s._machine.mesh = WarRigs.mesh(kind_)
		s._machine.custom_aabb = AABB(Vector3(-2, -0.5, -3), Vector3(4, 5, 6))
		s.add_child(s._machine)
		s._machine.set_instance_shader_parameter("lift", Worker.LIFT)
		s._machine_does("ease")
	for i in KINDS[kind_]["men"]:
		s._join(i)
	return s


func set_livery(cloth: Color, trim: Color) -> void:
	livery = [cloth, trim]
	for m in men:
		m.dye(cloth, trim)


## Back in the clothes of their kind.
func undress() -> void:
	livery = []
	for i in men.size():
		men[i].undress()


func _join(i: int) -> void:
	var m := Worker.soldier(kind, i)
	m.top_level = true  # each man goes his own way; the squad only says where to
	m.squad = self
	if livery:
		m.dye(livery[0], livery[1])
	add_child(m)
	men.append(m)


## Where man i stands in the formation, in the squad's frame (front is +z, the way it faces).
func slot(i: int) -> Vector3:
	if _machine:
		var spots: Array = CREW[kind if fighting else "roll"]
		return spots[i % spots.size()]
	var p := place(i, maxi(men.size(), 1), form, abreast)  # as men fall the others close up
	return Vector3(p.x, 0, p.y)


## Where man i of n stands in a formation, `across` men side by side (0: as usual).
static func place(i: int, n: int, form_: String, across := 0) -> Vector2:
	var gap: Vector2 = FORMS[form_]["gap"]
	if form_ == "wedge":  # one, two, three men, and so on
		var row := 0
		var first := 0
		while first + row + 1 <= i:
			first += row + 1
			row += 1
		return Vector2((i - first - (mini(row + 1, n - first) - 1) * 0.5) * gap.x, (1.0 - row) * gap.y)
	var c := usual(n) if across <= 0 else clampi(across, 1, n)
	var ranks := ceili(n / float(c))
	var r := i / c
	return Vector2((i % c - (mini(c, n - r * c) - 1) * 0.5) * gap.x, ((ranks - 1) * 0.5 - r) * gap.y)


## Two ranks.
static func usual(n: int) -> int:
	return ceili(n * 0.5)


## How much room side by side it takes.
func width() -> float:
	if _machine:
		return 2.0
	var n := maxi(men.size(), 1)
	return ((3 if form == "wedge" else usual(n) if abreast <= 0 else mini(abreast, n)) - 1) * FORMS[form]["gap"].x


func _process(dt: float) -> void:
	dt *= game_speed
	if aboard:
		for m in men:
			m.at = Vector2.INF
		return
	if dt <= 0.0 and men and men[0].at != Vector2.INF:
		return
	var here := plane_pos()
	var moving := false
	if not path.is_empty():
		var to := path[0] - here
		var step: float = pace() * dt
		if order == "charge":
			run_up += step
		if to.length() > 0.01:
			_heading = atan2(to.x, to.y)
		if to.length() <= step:
			here = path[0]
			path.remove_at(0)
			if path.is_empty():
				ordered = false
				if order == "back":
					order = "hold"
				if not is_nan(facing):
					_heading = facing
				arrived.emit(self)
		else:
			here += to.normalized() * step
		moving = true
	elif fighting and target != null:
		var to := _target_pos() - here
		if to.length() > 0.01:
			_heading = atan2(to.x, to.y)
	elif not is_nan(facing) and target == null:
		_heading = facing
	if not moving:
		run_up = 0.0
	rotation.y = lerp_angle(rotation.y, _heading, minf(1.0, dt * (2.5 if form == "wall" else 6.0)))
	position = Vector3(here.x, TerrainChunk.height_at(world, here), here.y)
	if moving or fighting or dying or absf(angle_difference(rotation.y, _heading)) > 0.01:
		_still = false
	if _still:
		return
	if _machine:
		_serve(moving)
	_still = true
	_anchor = here
	_wide = 1.0
	if fighting and form != "wall" and target is Squad and not _machine and (men.is_empty() or men[0].arms != "bow"):  # the lines open up, so that each man has room for his fight; a wall stays a wall
		var foe := _target_pos()
		_anchor = (here + foe) * 0.5 - (foe - here).normalized() * 1.0
		_wide = FORMS[form]["wide"]
	var charge := not fighting and not _machine and form != "wall" and (order in ["charge", "back"] or (not ordered and target != null))
	for i in men.size():
		_lead(men[i], i, dt, moving, charge)
	for m: Worker in dying.duplicate():
		_lead(m, 0, dt, false, false)
		if not m.down and Rig.clock >= m.doomed:
			_strike_down(m, Vector2.from_angle(randf() * TAU) if m.foe == null or not is_instance_valid(m.foe) else (m.at - m.foe.at).normalized())


func _target_pos() -> Vector2:
	return target.plane_pos() if target is Squad else Tile.center(target["tiles"])


# --- each man for himself ---------------------------------------------------------------------

## One man's next step: to his place in the line, or at his foe.
func _lead(m: Worker, i: int, dt: float, moving: bool, charge: bool) -> void:
	var s: Vector3 = slot(i) + (Vector3(m.off.x, 0, m.off.y) * FORMS[form]["loose"] if not _machine else Vector3.ZERO)
	var place := _anchor + Vector2(s.x * _wide, s.z).rotated(-rotation.y)
	if m.at == Vector2.INF or m.at.distance_to(place) > 9.0:  # new, or just come ashore
		m.at = place
		m.face = rotation.y
	if m.soon and Rig.clock >= m.soon[0]:
		_struck(m)
		if m.down:
			return
	if m.loose and Rig.clock >= m.loose[0]:
		_let_go(m)
	if not fighting:
		m.foe = null
	var goal := m.at if m.doomed > 0.0 else place
	var look := rotation.y
	var close := false
	if fighting and target is Squad and not _machine:
		_find_foe(m)
		if m.foe:
			var to := m.foe.at - m.at
			var far := to.length()
			var reach: float = REACH[m.arms]
			if m.arms != "bow" or far < 1.0:
				look = atan2(to.x, to.y)
				close = far < reach * 1.15
				if far > reach or far < reach * 0.45:
					goal = m.foe.at - to / maxf(far, 0.01) * reach * 0.9
					var leash: float = FORMS[form]["leash"] * (0.6 if order == "hold" and form != "wall" else 1.0)
					if goal.distance_to(place) > leash:
						goal = place + (goal - place).limit_length(leash)
				else:
					goal = m.at
				if form != "wall":
					goal += _apart(m, goal, men, i) + _apart(m, goal, target.men, i)
	elif fighting and not _machine and m.arms != "bow":  # at a wall, side by side
		var to := (_target_pos() - plane_pos()).normalized()
		goal = _at_wall(place, to)
		look = atan2(to.x, to.y)
		close = m.at.distance_to(goal) < 0.35
	elif _machine:
		look += _turned_to_work(i, moving)
	var step := goal - m.at
	var fast: float = maxf(pace(), KINDS[kind]["speed"] * 0.8) * m.pace * (1.35 if charge or fighting or step.length() > 0.5 else 1.08)
	if m.until > Rig.clock:
		fast *= 0.25  # in the middle of a blow
	var way := step.limit_length(fast * dt)
	m.at += way
	var pace := way.length() / dt if dt > 0.0 else 0.0
	var walks := step.length() > 0.06 and pace > 0.15
	if walks and not (fighting and m.foe and close):
		look = atan2(step.x, step.y)
	m.face = lerp_angle(m.face, look, minf(1.0, dt * 9.0))
	if walks or moving or fighting or m.foe or absf(angle_difference(m.face, look)) > 0.02 or m.until > Rig.clock or _won > Rig.clock or m.soon:
		_still = false
	m.position = Vector3(m.at.x, TerrainChunk.height_at(world, m.at), m.at.y)
	m.rotation.y = m.face
	if m.until > Rig.clock:
		return
	if _machine:
		_crew_does(m, i, walks or moving)
	elif walks or moving:
		var run := pace > 1.5 and (charge or fighting)
		m.do(("run_" if run else "walk_") + m.arms, -1.0, clampf(pace / (1.9 if run else 0.95), 0.75, 1.9))
		if run and randf() < dt * 1.6:
			_puff(m.position)
	elif fighting:
		m.do("guard_" + m.arms)
		if m.doomed <= 0.0 and Rig.clock >= m.next and (close or m.arms == "bow"):
			_attack(m, close)
	elif Rig.clock < _won and target == null:
		m.do("cheer_" + m.arms)
	elif (target != null and not ordered) or form == "wall" or not is_nan(facing) and order == "hold" and m.arms == "spear":  # shields up
		m.do("guard_" + m.arms)
	else:
		m.do("ease_" + m.arms)


## Before the wall of the building they storm, never inside it.
func _at_wall(place: Vector2, to: Vector2) -> Vector2:
	var tiles: Array = target["tiles"]
	var p := place
	for k in 24:
		if Tile.from_plane(p + to * 0.7) not in tiles:
			break
		p -= to * 0.15
	for k in 14:
		if Tile.from_plane(p + to * 0.85) in tiles:
			break
		p += to * 0.15
	return p


## Away from everybody who stands closer than an arm's length: nobody fights on top of another.
func _apart(m: Worker, goal: Vector2, all: Array[Worker], i: int) -> Vector2:
	var out := Vector2.ZERO
	for o in all:
		if o != m and o != m.foe and o.at.distance_squared_to(goal) < 0.4:
			out += (goal - o.at + Vector2(0.01 * (i + 1), 0.0)).normalized() * 0.2
	return out.limit_length(0.3)


func _fx() -> BattleFx:
	return BattleFx.of(get_parent())


func _puff(at_: Vector3) -> void:
	var fx := _fx()
	if fx:
		fx.dust(at_, 1, 0.06)


## Every man looks for a foe of his own: the nearest whom not too many are at already.
func _find_foe(m: Worker) -> void:
	if m.foe and is_instance_valid(m.foe) and not m.foe.down and m.foe.at != Vector2.INF and is_instance_valid(m.foe.squad) and (m.foe.squad == target or m.foe.at.distance_to(m.at) < 1.6):
		return
	m.foe = null
	var best := INF
	var all: Array = target.dying + target.men
	if m.arms != "bow":  # whoever else comes at him is as good a foe
		for s in get_parent().get_children():
			if s is Squad and s != target and s.side != side and target is Squad and s.side == target.side and s.hp > 0.0 and s.aboard == null and s.plane_pos().distance_squared_to(plane_pos()) < 16.0:
				all += s.dying + s.men
	for o: Worker in all:
		if o.at == Vector2.INF:
			continue
		var d := o.at.distance_to(m.at) + (randf() * 3.0 if m.arms == "bow" else 0.0)
		for mate in men:
			if mate != m and is_instance_valid(mate.foe) and mate.foe == o:
				d += 0.9
		if d < best:
			best = d
			m.foe = o


## A blow or an arrow. How it ends is settled as it begins: the other man feels it when it lands.
func _attack(m: Worker, close: bool) -> void:
	var fx := _fx()
	if fx == null:
		return
	var what := "hit1_" if randf() < 0.55 else "hit2_"
	if m.arms == "bow":
		what = "hit2_" if close else "hit1_"
	var rate := randf_range(0.9, 1.15)
	var long := m.act(what + m.arms, rate)
	m.next = Rig.clock + long + randf_range(0.1, 0.9)
	if m.arms == "bow" and not close:
		m.next = Rig.clock + long + randf_range(0.0, 0.5)
		var from := m.position + Vector3(sin(m.face) * 0.3, 0.55, cos(m.face) * 0.3)
		m.loose = [Rig.clock + Figures.LOOSE * long, from]
		return
	var lands := Rig.clock + Figures.STRIKE * long
	if randf() < 0.2:
		Sounds.at("swing", m.position)
	if target is Squad:
		_threaten(m.foe, m, lands)
	else:
		m.loose = [lands, Vector3.INF]


## The arrow leaves the string; an axe or a spear comes down on a wall; the machine shoots.
func _let_go(m: Worker) -> void:
	var from: Vector3 = m.loose[1]
	m.loose = []
	var fx := _fx()
	if fx == null or target == null or not fighting:
		return
	if _machine:
		_shoot()
	elif from == Vector3.INF:
		fx.splinters(m.position + Vector3(sin(m.face) * 0.75, 0.45, cos(m.face) * 0.75), Vector2(sin(m.face), cos(m.face)), m.position.y)
		Sounds.at("clash", m.position)
	elif target is Squad:
		if m.foe and is_instance_valid(m.foe) and not m.foe.down:
			_arrow(fx, from, m.foe)
		m.foe = null
	else:
		var p := Tile.to_plane(target["tiles"].pick_random()).lerp(m.at, 0.08)
		fx.arrow(from, Vector3(p.x, TerrainChunk.height_at(world, p) + randf_range(0.3, 1.0), p.y), true)


## What becomes of the man who is struck at: he falls if his squad has lost him, else he parries, bleeds, or is lucky.
func _threaten(foe: Worker, by: Worker, lands: float) -> void:
	if foe == null or not is_instance_valid(foe) or foe.soon:
		return
	var luck := randf()
	foe.soon = [lands, "die" if foe.doomed > 0.0 else "block" if luck < 0.45 else "hurt" if luck < 0.72 else "knocked" if luck < 0.76 else "", (foe.at - by.at).normalized()]


func _struck(m: Worker) -> void:
	var how: String = m.soon[1]
	var way: Vector2 = m.soon[2]
	m.soon = []
	var fx := _fx()
	var chest := m.position + Vector3(0, 0.5, 0)
	if m.doomed > 0.0:
		_strike_down(m, way)
		return
	match how:
		"block":
			m.act("block_" + m.arms)
			if fx:
				fx.sparks(chest - Vector3(way.x, 0, way.y) * 0.2, way, m.position.y)
		"hurt", "knocked":
			if how == "knocked":
				m.act("knocked")
				_puff(m.position)
			else:
				m.act("hurt_" + m.arms)
			if fx:
				fx.bleed(chest, way, m.position.y, false)


## He falls, and stays lying where he fell.
func _strike_down(m: Worker, way: Vector2, late := 0.0) -> void:
	dying.erase(m)
	men.erase(m)
	var at_ := m.position
	var fx := _fx()
	remove_child(m)
	if fx == null:
		m.queue_free()
		return
	get_parent().add_child(m)
	m.top_level = true
	m.position = at_
	m.fall(way, late)
	fx.lay(m)
	var when := Rig.clock + late
	fx.bleed(at_ + Vector3(0, 0.5, 0), way, at_.y, true, when)
	fx.dust(at_ + Vector3(way.x, 0, way.y) * 0.25, 3, 0.08, when + 0.55)
	Sounds.at("fall", at_, when)
	Sounds.at("drop", at_, when + 0.55)
	fx.stain(at_ + Vector3(way.x, 0, way.y) * 0.3, randf_range(0.17, 0.27), 7.0, when + 0.8)


## Something shot at one of them from the walls: it lands near a man, or in him.
func shot_at(from: Vector3) -> void:
	var fx := _fx()
	var all := dying + men
	if fx == null or all.is_empty():
		return
	var m: Worker = all[0] if dying else all.pick_random()
	if m.at != Vector2.INF:
		_arrow(fx, from, m)


func _arrow(fx: BattleFx, from: Vector3, m: Worker) -> void:
	var hits := m.soon.is_empty() and (m.doomed > 0.0 or randf() < 0.35)
	var to := m.position + Vector3(0, 0.45, 0)
	if not hits:
		var p := m.at + Vector2.from_angle(randf() * TAU) * randf_range(0.2, 0.6)
		to = Vector3(p.x, TerrainChunk.height_at(world, p) + 0.09, p.y)
	var lands := fx.arrow(from, to, not hits)
	if hits:
		m.soon = [lands, "die" if m.doomed > 0.0 else "block" if m.arms == "spear" and randf() < 0.6 else "hurt", Vector2(to.x - from.x, to.z - from.z).normalized()]


# --- the machine and its crew -----------------------------------------------------------------

func _machine_does(what: String, rate := 1.0) -> void:
	var r: Rig = WarRigs.rig(kind)
	var play := r.play(what, Rig.clock, rate)
	if _does:
		_machine.set_instance_shader_parameter("was", _machine.get_meta("play"))
		_machine.set_instance_shader_parameter("since", Rig.clock)
	_machine.set_instance_shader_parameter("play", play)
	_machine.set_meta("play", play)
	_does = what


func _serve(moving: bool) -> void:
	if moving or not fighting:
		var what := "roll" if moving else "ease"
		if _does != what:
			_machine_does(what)
		return
	if Rig.clock < _next_shot or absf(angle_difference(rotation.y, _heading)) > 0.12 or target == null:
		return
	_machine_does("shoot")
	var long: float = WarRigs.rig(kind).moves["shoot"]["secs"]
	_next_shot = Rig.clock + long + randf_range(0.0, 0.4)
	if kind == "trebuchet":  # it is heard to throw one second after its sound begins
		Sounds.at("sling", position, Rig.clock + maxf(0.0, WarRigs.LOOSE[kind] * long - 1.0))
	for m in men:
		m.until = 0.0
		m.doing = ""
	men[0].loose = [Rig.clock + WarRigs.LOOSE[kind] * long, Vector3.INF] if men else []


## Which way each of the crew faces, seen from the machine's front.
func _turned_to_work(i: int, moving: bool) -> float:
	if moving or not fighting:
		return 0.0
	if kind == "trebuchet":
		return PI if i < 4 else 0.0
	return [0.0, 0.0, PI / 2, -PI / 2, 0.0, 0.0][i % 6]


func _crew_does(m: Worker, i: int, walks: bool) -> void:
	if walks:
		m.do("walk_none" if i < 2 else "push", -1.0, 1.25)
		return
	var t: float = Rig.clock - (_next_shot - WarRigs.rig(kind).moves["shoot"]["secs"])
	if not fighting or _does != "shoot":
		m.do("ease_none")
	elif kind == "trebuchet" and i < 4 and t < 0.4:
		m.act("ropes")
	elif kind == "crossbowcart" and i < 2 and t > 1.3 and t < 3.6:
		m.do("crank")
	elif t < 1.4 and i >= 4:
		m.do("wave")
	else:
		m.do("ease_none")


## The bolt or the stone leaves the machine.
func _shoot() -> void:
	var fx := _fx()
	if fx == null or target == null:
		return
	var from: Vector3 = global_transform * WarRigs.MUZZLE[kind]
	if target is Squad:
		var all: Array = target.dying + target.men
		all = all.filter(func(o: Worker) -> bool: return o.at != Vector2.INF)
		if all.is_empty():
			return
		var m: Worker = all[0] if target.dying else all.pick_random()
		var p: Vector2 = m.at if kind == "crossbowcart" else m.at + Vector2.from_angle(randf() * TAU) * 0.4
		var ground := TerrainChunk.height_at(world, p)
		if kind == "crossbowcart":
			var lands := fx.arrow(from, Vector3(p.x, ground + 0.36, p.y), false, 2.0, 17.0)
			m.soon = [lands, "knocked", Vector2(p - plane_pos()).normalized()]
		else:
			var lands := fx.stone(from, Vector3(p.x, ground + 0.1, p.y), ground, false)
			for o: Worker in all:
				if o.at.distance_to(p) < 0.8:
					o.soon = [lands, "knocked", (o.at - p).normalized()]
		return
	var hub: Vector2 = Tile.to_plane(target["tiles"].pick_random())
	var near := hub.lerp(plane_pos(), 0.06)
	var up := TerrainChunk.height_at(world, near)
	if kind == "crossbowcart":
		var lands := fx.arrow(from, Vector3(near.x, up + randf_range(0.5, 1.0), near.y), true, 2.0, 17.0)
		fx.burst(Vector3(near.x, up + 0.8, near.y), Vector3(0, 1, 0), 5, 0.9, 0.05, 1.5, BattleFx.CHIPS, up, lands)
	else:
		fx.stone(from, Vector3(near.x, up + randf_range(0.6, 1.1), near.y), up, true)


# --- losses -----------------------------------------------------------------------------------

## Men fall as hit points run out, those in the thick of it first: to the next blow or arrow that reaches them, or after
## a moment. The last of a squad fall at once, for it is gone after this.
func lose_men() -> void:
	while men.size() > maxi(alive(), 0):
		var m: Worker = men[-1]
		for o in men:
			if o.soon and not m.soon or (is_instance_valid(o.foe) and o.foe != null) and not m.soon and m.foe == null:
				m = o
		men.erase(m)
		if m.at == Vector2.INF or get_parent() == null:  # nobody has seen him yet: a squad from a saved game
			m.queue_free()
			continue
		m.doomed = Rig.clock + TAKES_BLOW * randf_range(0.6, 1.4)
		dying.append(m)
	if hp > 0.0:
		return
	var way := Vector2.from_angle(randf() * TAU)
	for m: Worker in dying.duplicate():
		if m.foe and is_instance_valid(m.foe):
			way = (m.at - m.foe.at).normalized()
		_strike_down(m, way, randf() * 0.7)
	if _machine and get_parent() and is_inside_tree():
		var at_ := _machine.global_transform
		remove_child(_machine)
		get_parent().add_child(_machine)
		_machine.top_level = true
		_machine.global_transform = at_
		_machine_does("broken")
		_fx().lay(_machine)
		_fx().splinters(at_.origin + Vector3(0, 0.6, 0), Vector2.ZERO, at_.origin.y, 14)
		_fx().dust(at_.origin, 6, 0.14)
		_machine = null


## A charge goes home: the first men it meets are thrown over.
func crash() -> void:
	var fx := _fx()
	if fx == null or not target is Squad:
		return
	var n := 0
	for m in men:
		_find_foe(m)
		if n < 3 and m.foe and m.foe.soon.is_empty() and m.foe.at != Vector2.INF and target.form != "wall":
			m.foe.soon = [Rig.clock + 0.15 + n * 0.12, "knocked", (m.foe.at - m.at).normalized()]
			n += 1
		if m.at != Vector2.INF:
			fx.dust(m.position, 2, 0.1)


## The enemy it fought is beaten: they cheer.
func cheer() -> void:
	_won = Rig.clock + 3.5
	_still = false


## Men come back as a wounded squad heals.
func regain_men() -> void:
	while men.size() < alive():
		_join(men.size())
	_still = false


## Gold a minute for a squad of the player's.
static func upkeep(k: String) -> float:
	return float(_rules.get_value("troops", k + "_upkeep", 0.0))
