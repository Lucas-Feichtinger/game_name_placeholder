extends Node
## What the game sounds like, but for buildings going up (raising.gd). The user picked every sound on 2026-12-28 out of free
## samples (assets/sounds/README.md, the whole list: plans/sounds.md). None is sped up; one-shots are at most 2 seconds.
## Everything on the map is quieter the farther it is from where the camera looks and the farther out the zoom. Of the same
## sound only a few are heard at once: a battle of a hundred men is some single blows over the noise of the whole.
## Use it with `const Sounds := preload("res://scripts/sounds.gd")`: Sounds.at("clash", place), Sounds.ui("open").

const Rig := preload("res://scripts/rig.gd")
const FOLDER := "res://assets/sounds/"
const AROUND := "Around"  # the bus of the surroundings: they have a loudness of their own in the settings
const VOICES := 24        # so many one-shots at once
## name -> [files, loudness in dB, seconds until the next one, how many at once]
const ONE := {
	"clash": [["clash_1", "clash_2", "clash_3", "clash_4", "clash_5", "clash_6", "clash_7"], -7.0, 0.09, 4],
	"swing": [["swing_1"], -15.0, 0.5, 1],
	"fall": [["fall_1", "fall_2"], -9.0, 0.35, 2],
	"drop": [["drop_1"], -11.0, 0.3, 2],
	"bow": [["bow_1"], -11.0, 0.08, 3],
	"arrow": [["arrow_1"], -13.0, 0.1, 3],
	"bolt": [["bolt_1"], -6.0, 0.15, 2],
	"whirr": [["bolt_2"], -11.0, 0.3, 2],
	"sling": [["sling_1"], -5.0, 0.4, 2],
	"stone": [["stone_1"], -4.0, 0.3, 2],
	"gate": [["gate_1"], -2.0, 0.5, 2],
	"hull": [["hull_1"], -8.0, 0.7, 2],
	"ram": [["ram_1"], -5.0, 1.5, 1],
	"fire": [["fire_1"], -9.0, 0.8, 2],
	"wreck": [["wreck_1"], -3.0, 0.5, 2],
	"launch": [["launch_1"], -4.0, 0.5, 1],
	"load": [["load_1", "load_2", "load_3"], -11.0, 0.25, 3],
	"planks": [["planks_1"], -9.0, 0.2, 2],
	"down": [["down_1"], -6.0, 0.25, 2],
	"sow": [["sow_1"], -12.0, 0.14, 2],
	"dig": [["dig_1"], -11.0, 0.12, 2],
	"pave": [["pave_1"], -9.0, 0.12, 2],
	"leaves": [["leaves_1"], -12.0, 0.14, 2],
	"ready": [["ready_1"], -10.0, 0.25, 1],
	"draw": [["draw_1"], -9.0, 0.4, 1],
	"boots": [["boots_1", "boots_2"], -8.0, 0.25, 2],
	"win": [["win_1"], -6.0, 3.0, 1],
	"map": [["map_1", "map_2"], -7.0, 0.5, 1],
	"open": [["open_1", "open_2"], -13.0, 0.15, 1],
	"shut": [["shut_1"], -14.0, 0.15, 1],
	"gull": [["gull_1", "gull_2"], -17.0, 2.0, 1, AROUND],
	"surf": [["surf_1"], -10.0, 1.6, 3, AROUND],
	"sheep": [["sheep_1"], -15.0, 2.0, 1, AROUND],
	"goat": [["goat_1"], -16.0, 2.0, 1, AROUND],
	"donkey": [["donkey_1"], -18.0, 6.0, 1, AROUND],
	"boar": [["boar_1"], -18.0, 4.0, 1, AROUND],
	"pheasant": [["pheasant_1"], -18.0, 4.0, 1, AROUND],
	"mill": [["mill_1"], -15.0, 1.0, 1, AROUND],
	"wheel": [["wheel_1"], -17.0, 1.0, 1, AROUND],
	"treefall": [["treefall_1"], -13.0, 5.0, 1, AROUND],
}
## What runs on and on, louder and softer: name -> [loudness in dB, bus]
const LOOPS := {"din": [-3.0, "Master"], "march_bronze": [-10.0, "Master"], "march_light": [-12.0, "Master"],
	"wind": [-12.0, AROUND], "cicadas": [-17.0, AROUND], "crickets": [-17.0, AROUND], "kiln": [-10.0, AROUND]}
const WORK := {"mill": ["mill", "olivepress", "winepress"], "wheel": ["weaver", "silkworms", "silkweaver"],
	"kiln": ["charcoal", "smelter", "foundry", "potter", "porcelain", "bakery", "toolsmith"], "treefall": ["lumberjack"]}
const HERDS := {"sheeppasture": "sheep", "goatpasture": "goat", "warehouse": "donkey", "storehouse": "donkey"}
const WILD := {"goat": "goat", "boar": "boar", "pheasant": "pheasant", "gull": "gull"}
const LEAFY := ["trees", "olivepatch", "vinepatch", "bamboopatch", "lacquerpatch", "mulberrypatch"]
const HEARD := 210.0  # farther out than this nothing on the map is heard
const CLOSE := 85.0   # the surroundings only nearer than this

static var here: Node = null

var game: Node
var count := {}          # name -> how often it was heard (tests ask for it)
var level := {}          # loop -> how loud it is wanted now, 0 to 1
var _files := {}
var _voices: Array[AudioStreamPlayer] = []
var _says := {}          # voice -> the name it plays
var _next := {}          # name -> when it may be heard again, seconds of real time
var _last := {}          # name -> the file heard last
var _loops := {}
var _due: Array = []     # [when (Rig.clock), name, place], what is still in the air
var _tick := 0.0
var _slow := 0.0
var _herd := 4.0
var _reached := []
var _was := {}           # which screens were open
var _fought := {}        # ships that were already fighting


func _init(g: Node = null) -> void:
	game = g


## The bus of the surroundings, made when it is first asked for.
static func bus() -> int:
	var i := AudioServer.get_bus_index(AROUND)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, AROUND)
	return i


func _ready() -> void:
	bus()
	here = self
	for name_: String in ONE:
		for f: String in ONE[name_][0]:
			if ResourceLoader.exists(FOLDER + f + ".wav"):  # a game without its sounds is still a game
				_files[f] = load(FOLDER + f + ".wav")
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	for name_: String in LOOPS:
		if not ResourceLoader.exists(FOLDER + name_ + ".ogg"):
			continue
		var s: AudioStreamOggVorbis = load(FOLDER + name_ + ".ogg")
		s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = LOOPS[name_][1]
		p.volume_db = -80.0
		add_child(p)
		_loops[name_] = p
		level[name_] = 0.0


func _exit_tree() -> void:
	if here == self:
		here = null


# --- asked for by others -------------------------------------------------------------------------

## A sound at a place on the map; `when` (Rig.clock): not yet, but then.
static func at(name_: String, place: Vector3, when := 0.0) -> void:
	if not is_instance_valid(here):
		return
	if when > Rig.clock:
		if here._due.size() < 200:
			here._due.append([when, name_, place])
	else:
		here._play(name_, here.hears(Vector2(place.x, place.z)))


## A sound that comes from no place: buttons, orders, news.
static func ui(name_: String) -> void:
	if is_instance_valid(here):
		here._play(name_, 1.0)


## A ship is loaded: a few things are put down while it lies there.
static func cargo(ship: Node3D) -> void:
	for k in 3:
		at("load", ship.position, Rig.clock + 0.01 + k * 0.6)


## A field, a road or trees are laid.
static func lay(id: String, place: Vector3) -> void:
	at("pave" if id == "road" else "dig" if id == "path" else "leaves" if id in LEAFY else "sow", place)


# --- how loud ------------------------------------------------------------------------------------

## How well something at this place is heard, 0 to 1.
func hears(p: Vector2) -> float:
	var rig: CameraRig = game.rig
	if rig.dist > HEARD:
		return 0.0
	var far := p.distance_to(Vector2(rig.position.x, rig.position.z)) / (12.0 + rig.dist * 1.1)
	return clampf(1.0 - far * far, 0.0, 1.0) * minf(1.0, 24.0 / rig.dist) * clampf((HEARD - rig.dist) / 60.0, 0.0, 1.0)


func _play(name_: String, gain: float) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var how: Array = ONE[name_]
	if gain < 0.02 or now < _next.get(name_, 0.0):
		return false
	var free: AudioStreamPlayer = null
	var same := 0
	for v in _voices:
		if not v.playing:
			free = v
		elif _says.get(v) == name_:
			same += 1
	if free == null or same >= how[3]:
		return false
	var files: Array = how[0].filter(func(f: String) -> bool: return _files.has(f) and (how[0].size() == 1 or f != _last.get(name_)))
	if files.is_empty():
		return false
	var f: String = files.pick_random()
	_last[name_] = f
	_next[name_] = now + how[2]
	_says[free] = name_
	count[name_] = count.get(name_, 0) + 1
	free.stream = _files[f]
	free.bus = how[4] if how.size() > 4 else "Master"
	free.volume_db = how[1] + linear_to_db(gain) + randf_range(-2.0, 0.0)
	free.play()
	return true


# --- what goes on by itself ----------------------------------------------------------------------

func _process(dt: float) -> void:
	if game == null or not game.is_processing():
		return
	if _due:
		for e: Array in _due.filter(func(d: Array) -> bool: return d[0] <= Rig.clock):
			_due.erase(e)
			_play(e[1], hears(Vector2(e[2].x, e[2].z)))
	_screens()
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.2
		_reached = [game.economy.reached, game.economy.reached_east]
		_battle()
		_ships()
	_slow -= dt
	if _slow <= 0.0:
		_slow = 0.6
		_land()
	for name_: String in _loops:
		var p: AudioStreamPlayer = _loops[name_]
		var now := db_to_linear(p.volume_db - LOOPS[name_][0])
		now = move_toward(now, level[name_], dt * 0.8)
		p.volume_db = LOOPS[name_][0] + linear_to_db(maxf(now, 0.0001))
		if now > 0.005 and not p.playing:
			p.play(randf() * p.stream.get_length())
		elif now <= 0.005 and p.playing:
			p.stop()


## Whoever moved up reached a tier nobody had lived in before.
func risen() -> void:
	var now := [game.economy.reached, game.economy.reached_east]
	if _reached and (now[0] > _reached[0] or now[1] > _reached[1]):
		ui("win")
	_reached = now


func _screens() -> void:
	var now := {"big": game.hud.big_open() or game.hud.menu.visible, "build": game.hud.bar.menu.visible}
	if _was and now != _was and game.tool == "":
		ui("open" if (now["big"] and not _was["big"]) or (now["build"] and not _was["build"] and not _was["big"]) else "shut")
	_was = now


## The noise of the fight and the tread of those who march.
func _battle() -> void:
	var din := 0.0
	var bronze := 0.0
	var light := 0.0
	if game.speed > 0.0:
		for s: Squad in game.army.squads:
			if s.aboard or s.hp <= 0.0:
				continue
			var h := hears(s.plane_pos())
			if h <= 0.0:
				continue
			if s.fighting:
				din += h * s.alive() / 34.0
			elif s.path and not Squad.KINDS[s.kind].get("machine", false):
				if s.ranged() or s.kind == "warriors":
					light += h * s.alive() / 16.0
				else:
					bronze += h * s.alive() / 16.0
	level["din"] = clampf(din, 0.0, 1.0)
	level["march_bronze"] = clampf(bronze, 0.0, 1.0)
	level["march_light"] = clampf(light, 0.0, 1.0)


func _ships() -> void:
	if game.speed <= 0.0:
		return
	var fight := {}
	for s: Ship in game.fleet.ships:
		if not s.fighting or s.hp <= 0.0 or not s.path.is_empty():
			continue
		fight[s] = true
		if not _fought.has(s):
			at("ram", s.position)
		elif randf() < 0.14:
			at("fire" if s.is_wild() else "hull", s.position)
	_fought = fight


## Wind, insects, surf, beasts and workshops round the place the camera looks at.
func _land() -> void:
	var rig: CameraRig = game.rig
	var near := clampf((CLOSE - rig.dist) / 50.0, 0.0, 1.0)
	var w: World = game.world
	var eye := Vector2(rig.position.x, rig.position.z)
	var wide := 5.0 + rig.dist * 0.3
	var land := 0
	for k in 9:
		if w.island.has(Tile.from_plane(eye if k == 8 else eye + Vector2.from_angle(k * TAU / 8.0) * wide)):
			land += 1
	var share := land / 9.0
	var shore := 1.0 - absf(share - 0.5) * 2.0
	var east: bool = w.islands.size() > 0 and w.region(w.nearest_island(eye)) == "east"
	level["wind"] = near * (0.55 + 0.45 * clampf(w.land.height_at(eye) / 8.0, 0.0, 1.0))
	var warm := near * clampf(share * 1.6 - 0.6, 0.0, 1.0)
	level["cicadas"] = 0.0 if east else warm
	level["crickets"] = warm if east else 0.0
	level["kiln"] = 0.0
	if near <= 0.0:
		return
	if shore > 0.05:
		_play("surf", near * shore * randf_range(0.6, 1.0))
	var beasts := []
	var far := 10.0 + rig.dist * 0.45
	for b: Dictionary in w.buildings:
		var id: String = b["type"]
		if not (HERDS.has(id) or WORK.values().any(func(l: Array) -> bool: return id in l)):
			continue
		var p := Tile.to_plane(b["tiles"][0])
		if p.distance_squared_to(eye) > far * far:
			continue
		if HERDS.has(id):
			beasts.append([HERDS[id], p])
			continue
		if game.speed <= 0.0 or not game._fire_lit(b):
			continue
		var h := near * hears(p)
		for name_: String in WORK:
			if id in WORK[name_]:
				if name_ == "kiln":
					level["kiln"] = maxf(level["kiln"], h)
				elif name_ != "treefall" or randf() < 0.04:
					_play(name_, h)
	_herd -= 0.6
	if _herd > 0.0 or game.speed <= 0.0:
		return
	_herd = randf_range(5.0, 14.0)
	for home: Dictionary in game.fauna._close:
		if home["root"] and WILD.has(home["kind"]) and eye.distance_to(home["at"]) < far:
			beasts.append([WILD[home["kind"]], home["at"]])
	for f: Dictionary in game.fauna.flocks:
		if f["kind"] == "seagull" and f["root"].visible:
			var p := Vector2(f["root"].position.x, f["root"].position.z)
			if p.distance_to(eye) < far * 1.5:
				beasts.append(["gull", p])
	if beasts:
		var kinds := {}  # one of each kind has the same chance, however many there are
		for e: Array in beasts:
			if not kinds.has(e[0]) or randf() < 0.3:
				kinds[e[0]] = e[1]
		var kind: String = kinds.keys().pick_random()
		_play(kind, near * hears(kinds[kind]))
