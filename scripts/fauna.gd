extends Node3D
## The wild animals. The land is laid out in cells, and each cell may be home to a small company of the animals that suit
## it. On the Greek islands: wild goats on the rocks, hares and tortoises in the meadows, boars in the woods, storks by
## the water, gulls on the beach; gulls and an eagle in the air, dolphins off the coast. On the Jade isles: red-crowned
## cranes by the water, pandas in the bamboo, sika deer, golden monkeys, pheasants, turtles; flocks of egrets. They only
## decorate: nothing hunts them or is stopped by them. They keep away from what is built, and only those near the camera
## move. Use it with `const Fauna := preload("res://scripts/fauna.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const East := preload("res://scripts/wild_east.gd")

const LARGER := 1.35      # than the models are: a deer comes up to a man's shoulder
const CELL := 11          # tiles to a side of a home's cell
const SEEN := 150.0       # animals are drawn while the camera's zoom is below this ...
const NEAR := 26.0        # ... and within this and 0.9 x the zoom of where it looks
const FLOCK_SEEN := 260.0
const SLACK := 24.0       # how far the camera goes until the homes round it are looked up again

## Frames: 0 stands, 1 and 2 walk, 3 does what it likes best (feeds, sits, looks about). many: how many live together.
## pace: units a second, rests: seconds between two walks, roam: how far from home, tall: for the pictures and tests.
const KINDS := {
	"goat": {"side": "west", "many": [3, 5], "pace": 0.5, "rests": [3.0, 10.0], "roam": 3.8, "step": 0.18, "tall": 0.5},
	"hare": {"side": "west", "many": [2, 3], "pace": 1.1, "rests": [3.0, 9.0], "roam": 3.4, "step": 0.26, "tall": 0.24},
	"boar": {"side": "west", "many": [2, 4], "pace": 0.4, "rests": [3.0, 9.0], "roam": 2.8, "step": 0.16, "tall": 0.34},
	"tortoise": {"side": "west", "many": [1, 2], "pace": 0.05, "rests": [8.0, 24.0], "roam": 1.4, "step": 0.6, "tall": 0.16},
	"stork": {"side": "west", "many": [1, 3], "pace": 0.32, "rests": [4.0, 12.0], "roam": 3.0, "step": 0.3, "tall": 0.6},
	"gull": {"side": "west", "many": [3, 6], "pace": 0.4, "rests": [2.0, 8.0], "roam": 2.0, "step": 0.14, "tall": 0.2},
	"crane": {"side": "east", "many": [2, 4], "pace": 0.34, "rests": [3.0, 9.0], "roam": 3.2, "step": 0.3, "tall": 0.62},
	"deer": {"side": "east", "many": [3, 5], "pace": 0.55, "rests": [4.0, 12.0], "roam": 4.2, "step": 0.2, "tall": 0.56},
	"panda": {"side": "east", "many": [1, 2], "pace": 0.22, "rests": [8.0, 22.0], "roam": 2.0, "step": 0.3, "tall": 0.42},
	"monkey": {"side": "east", "many": [3, 5], "pace": 0.62, "rests": [2.0, 7.0], "roam": 2.6, "step": 0.16, "tall": 0.32},
	"pheasant": {"side": "east", "many": [1, 3], "pace": 0.4, "rests": [2.0, 6.0], "roam": 2.4, "step": 0.16, "tall": 0.24},
	"turtle": {"side": "east", "many": [1, 2], "pace": 0.06, "rests": [10.0, 26.0], "roam": 1.5, "step": 0.6, "tall": 0.14},
}

var game: Node
var homes: Array[Dictionary] = []   # {kind, at: Vector2, tile, animals: [], root: Node3D or null, gen}
var flocks: Array[Dictionary] = []
var pods: Array[Dictionary] = []    # dolphins: {root, at, backs, clock}

var _close: Array[Dictionary] = []  # the homes within _far of _from, and those with animals out
var _from := Vector2.INF
var _far := -1.0

static var _meshes := {}


func setup(g: Node) -> void:
	game = g
	name = "Fauna"
	var w: World = g.world
	homes = find_homes(w)
	for i in w.islands.size():
		var wide: float = w.islands[i]["radius"]
		if w.region(i) == "east":
			for k in 2:
				_flock(w, i, k, "egret", 5 + 2 * k)
		else:
			for k in 2 if wide > 60.0 else 1:
				_flock(w, i, k, "seagull", 3 + k)
			if wide > 60.0:
				_flock(w, i, 2, "eagle", 1)
			_pod(w, i)


## Where animals live on this map: always the same for the same land.
static func find_homes(w: World) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if w.fields.is_empty() or w.land == null:
		return out  # a test map
	for i in w.islands.size():
		var isle: Dictionary = w.islands[i]
		var lo := Tile.from_plane(isle["center"] - Vector2.ONE * float(isle["radius"])) / CELL
		var hi := Tile.from_plane(isle["center"] + Vector2.ONE * float(isle["radius"])) / CELL
		for cy in range(lo.y, hi.y + 1):
			for cx in range(lo.x, hi.x + 1):
				var c := Vector2i(cx, cy)
				for n in 5:  # a few tries at a spot somebody likes
					var h := c * CELL + Vector2i(int(Wild.pick(c, 500 + n) * CELL), int(Wild.pick(c, 520 + n) * CELL))
					if w.island.get(h, -1) != i:
						continue
					var kind := likes(w, h, Wild.pick(c, 540 + n))
					if kind:
						out.append({"kind": kind, "at": Tile.to_plane(h), "tile": h, "animals": [], "root": null, "gen": -1, "free": true})
						break
	return out


## The animal that would live on this tile, or "".
static func likes(w: World, h: Vector2i, dice: float) -> String:
	var t: int = w.terrain[h]
	var p := Tile.to_plane(h)
	if w.land.rise_at(p, 0.8).length() > 0.55:
		return ""
	var k := h.y * w.cols + h.x
	if w.region(w.island[h]) == "west":
		return _likes_west(w, t, p, k, dice)
	var high: bool = East.highland(w, w.island[h])
	match t:
		World.T.SAND:
			return "turtle" if dice < 0.34 and w.fields["coast"][k] < 4.0 else "crane" if dice > 0.8 else ""
		World.T.FOREST:
			if East.grove(p) and w.fields["peak"][k] < 0.8:
				return "panda" if dice < 0.6 and w.fields["wood"][k] < 0.05 else ""  # at the rim, where one sees them
			return ("monkey" if dice < 0.8 else "deer") if high else ("pheasant" if dice < 0.4 else "deer" if dice < 0.7 else "")
		World.T.GRASS:
			if w.fields["wood"][k] > -0.1 and East.grove(p):
				return "panda" if dice < 0.8 else ""
			if w.land.bank_at(p) < 5.0 or w.fields["wet"][k] > 0.8:
				return "crane" if dice < 0.5 else ""
			if high and w.fields["wood"][k] > -0.08:
				return "monkey" if dice < 0.7 else ""
			return "deer" if dice < 0.34 else "pheasant" if dice < 0.5 else ""
	return ""


static func _likes_west(w: World, t: int, p: Vector2, k: int, dice: float) -> String:
	match t:
		World.T.SAND:
			return "gull" if dice < 0.45 else ""
		World.T.FOREST:
			return "boar" if dice < 0.55 and w.fields["wood"][k] < 0.07 else ""
		World.T.GRASS:
			if w.land.bank_at(p) < 5.0:
				return "stork" if dice < 0.6 else ""
			if w.fields["high1"][k] > 0.0 or w.fields["peak"][k] > 0.1:
				return "goat" if dice < 0.6 else "hare" if dice < 0.7 else ""
			if w.fields["wood"][k] > -0.06:
				return "boar" if dice < 0.4 else "hare" if dice < 0.6 else ""
			return "goat" if dice < 0.26 else "hare" if dice < 0.44 else "tortoise" if dice < 0.6 else ""
	return ""


func _process(dt: float) -> void:
	if game == null:
		return
	var rig: CameraRig = game.rig
	var eye := Vector2(rig.position.x, rig.position.z)
	var speed: float = game.speed
	var reach: float = NEAR + rig.dist * 0.9 if rig.dist < SEEN else 0.0
	if eye.distance_to(_from) + reach > _far or _far > reach + SLACK * 2.0:  # most homes are far away: the few that could matter are looked up now and then
		_from = eye
		_far = reach + SLACK
		_close = homes.filter(func(home: Dictionary) -> bool: return home["root"] or eye.distance_to(home["at"]) < _far)
	for home in _close:
		var there: bool = eye.distance_to(home["at"]) < reach
		if there and home["gen"] != game.world.gen:  # what was built may have taken the place
			home["gen"] = game.world.gen
			home["free"] = _is_free(home["tile"])
		there = there and home["free"]
		if not there:
			if home["root"]:
				home["root"].queue_free()
				home["root"] = null
				home["animals"] = []
			continue
		if home["root"] == null:
			_arrive(home)
		for a: Dictionary in home["animals"]:
			_live(home, a, dt * speed)
	for d in pods:
		_dive(d, dt * speed, rig.dist < SEEN and eye.distance_to(d["at"]) < NEAR + rig.dist * 1.2)
	for f in flocks:
		f["root"].visible = rig.dist < FLOCK_SEEN and eye.distance_to(f["mid"]) < f["round"].x + 40.0 + rig.dist
		if f["root"].visible and speed > 0.0:
			_fly(f, dt)


## Nothing built within three tiles.
func _is_free(h: Vector2i) -> bool:
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var b: Dictionary = game.world.occupant.get(h + Vector2i(dx, dy), {})
			if b and game.world.types[b["type"]]["ground"] not in ["forest", "bamboo", "paddy"]:
				return false
	return true


func _arrive(home: Dictionary) -> void:
	var root := Node3D.new()
	add_child(root)
	home["root"] = root
	var kind: Dictionary = KINDS[home["kind"]]
	var h: Vector2i = home["tile"]
	var many := int(lerpf(kind["many"][0], kind["many"][1] + 0.99, Wild.pick(h, 560)))
	for n in many:
		var m := MeshInstance3D.new()
		m.visibility_range_end = 260.0
		root.add_child(m)
		var a := {"node": m, "frame": -1, "size": lerpf(0.88, 1.1, Wild.pick(h, 570 + n)) * (0.66 if n == many - 1 and many > 2 else 1.0),  # the last one is young
			"at": home["at"], "goal": home["at"], "turn": Wild.pick(h, 580 + n) * TAU, "rest": Wild.pick(h, 590 + n) * 6.0, "walked": 0.0, "mood": 0}
		a["at"] = _spot(home)
		a["goal"] = a["at"]
		home["animals"].append(a)
		_show(home["kind"], a, 0)


## A place in the home's reach where an animal can stand; where it is at if none was found.
func _spot(home: Dictionary) -> Vector2:
	var w: World = game.world
	var roam: float = KINDS[home["kind"]]["roam"]
	for n in 8:
		var p: Vector2 = home["at"] + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * roam
		var h := Tile.from_plane(p)
		if w.island.get(h, -1) == w.island[home["tile"]] and w.terrain[h] in World.BUILDABLE and not w.occupant.has(h) and w.land.rise_at(p, 0.6).length() < 0.6 and w.land.height_at(p) > 0.06 and w.land.bank_at(p) > 0.15:
			return p
	return home["at"]


func _live(home: Dictionary, a: Dictionary, dt: float) -> void:
	if dt <= 0.0:
		return
	var kind: Dictionary = KINDS[home["kind"]]
	if a["rest"] > 0.0:
		a["rest"] -= dt
		a["mood"] -= dt
		if a["mood"] <= 0.0:  # now it feeds, now it looks up
			a["mood"] = randf_range(1.2, 4.0)
			_show(home["kind"], a, 3 if a["frame"] != 3 or home["kind"] == "panda" else 0)
		if a["rest"] <= 0.0:
			a["goal"] = _spot(home)
		return
	var way: Vector2 = a["goal"] - a["at"]
	var d := way.length()
	if d < 0.05:
		a["rest"] = randf_range(kind["rests"][0], kind["rests"][1])
		a["mood"] = randf_range(0.3, 1.5)
		_show(home["kind"], a, 0)
		return
	var step := minf(d, float(kind["pace"]) * dt)
	a["at"] += way / d * step
	a["walked"] += step
	a["turn"] = lerp_angle(a["turn"], atan2(way.x, way.y), minf(1.0, dt * 5.0))
	_show(home["kind"], a, 1 + int(a["walked"] / (float(kind["step"]) * 0.5)) % 2)


func _show(kind: String, a: Dictionary, frame: int) -> void:
	var m: MeshInstance3D = a["node"]
	if a["frame"] != frame:
		a["frame"] = frame
		m.mesh = mesh(kind, frame)
	m.position = Vector3(a["at"].x, game.world.land.height_at(a["at"]), a["at"].y)
	m.rotation.y = a["turn"]
	m.scale = Vector3.ONE * float(a["size"]) * LARGER


# --- in the air and in the sea --------------------------------------------------------------

func _flock(w: World, i: int, k: int, kind: String, many: int) -> void:
	var root := Node3D.new()
	add_child(root)
	var birds := []
	for n in many:
		var m := MeshInstance3D.new()
		m.mesh = mesh(kind, 0)
		var row := (n + 1) / 2
		m.position = Vector3((row if n % 2 else -row) * 0.85, 0.1 * (n % 3), -row * 0.8)  # a wedge, one in front
		if kind == "seagull":  # gulls keep no order
			m.position = Vector3(sin(n * 2.4 + k) * 1.5, 0.5 * (n % 3), cos(n * 1.9) * 1.6)
		root.add_child(m)
		birds.append(m)
	var isle: Dictionary = w.islands[i]
	var share: Vector2 = {"egret": Vector2(0.42, 0.3), "seagull": Vector2(0.58, 0.5), "eagle": Vector2(0.16, 0.13)}[kind]
	var mid: Vector2 = isle["center"]
	if kind == "eagle":  # over the highest summit
		var top := 0.0
		for s: IslandMaker.Summit in w.summits:
			if s.top > top and w.island.get(Tile.from_plane(s.at), -1) == i:
				top = s.top
				mid = s.at
	flocks.append({"kind": kind, "root": root, "birds": birds, "mid": mid, "round": share * float(isle["radius"]) * (1.0 + (0.25 * k if kind == "egret" else 0.0)),
		"t": Wild.pick(Vector2i(i, k), 600) * TAU, "way": 1.0 if k == 0 else -1.0, "clock": 0.0})


## Dolphins off the coast: the first stretch of deep water found round the island that is wide enough for them.
func _pod(w: World, i: int) -> void:
	var isle: Dictionary = w.islands[i]
	for n in 96:
		var a := (Wild.pick(Vector2i(i, 3), 610) + n * 0.618) * TAU
		var p: Vector2 = isle["center"] + Vector2.from_angle(a) * float(isle["radius"]) * (0.62 + 0.04 * (n % 13))
		var h := Tile.from_plane(p)
		if [Vector2i.ZERO, Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(3, -3), Vector2i(-3, -3)].all(func(o: Vector2i) -> bool: return w.terrain.get(h + o, -1) == World.T.DEEP):
			pods.append({"at": p, "root": null, "clock": Wild.pick(h, 611) * 20.0, "backs": []})
			return


## They swim round their water and leap, one after the other.
func _dive(d: Dictionary, dt: float, seen: bool) -> void:
	if not seen:
		if d["root"]:
			d["root"].queue_free()
			d["root"] = null
			d["backs"] = []
		return
	if d["root"] == null:
		d["root"] = Node3D.new()
		add_child(d["root"])
		for n in 3:
			var m := MeshInstance3D.new()
			m.mesh = mesh("dolphin", 0)
			d["root"].add_child(m)
			d["backs"].append(m)
	d["clock"] += dt
	for n in 3:
		var t: float = d["clock"] * 0.34 - n * 0.32
		var r := 4.6 + 0.8 * sin(n * 2.1)
		var p: Vector2 = d["at"] + Vector2(cos(t), sin(t)) * r
		var leap := fmod(d["clock"] * 0.23 + 10.0 - n * 0.09, 1.0)  # a leap, then a while under water
		var m: MeshInstance3D = d["backs"][n]
		var arc := leap / 0.32
		m.visible = arc < 1.0
		m.position = Vector3(p.x, -0.3 + sin(minf(arc, 1.0) * PI) * 1.05, p.y)
		m.rotation = Vector3(-cos(minf(arc, 1.0) * PI) * 0.85, -t, 0.0)
		m.scale = Vector3.ONE * 1.25


func _fly(f: Dictionary, dt: float) -> void:
	f["clock"] += dt
	var r: Vector2 = f["round"]
	var kind: String = f["kind"]
	f["t"] += f["way"] * dt * (1.4 if kind == "eagle" else 1.9) / r.x
	var t: float = f["t"]
	var p: Vector2 = f["mid"] + Vector2(cos(t) * r.x, sin(t) * r.y + sin(t * 3.0) * r.y * 0.18)
	var ahead: float = t + f["way"] * 0.02
	var q: Vector2 = f["mid"] + Vector2(cos(ahead) * r.x, sin(ahead) * r.y + sin(ahead * 3.0) * r.y * 0.18)
	var root: Node3D = f["root"]
	var y: float = maxf(game.world.land.height_at(p), 0.0) + (4.5 if kind == "eagle" else 5.5 if kind == "seagull" else 7.5)
	root.position = Vector3(p.x, lerpf(root.position.y, y, minf(1.0, dt * 0.6)) if root.position.y > 0.0 else y, p.y)
	root.rotation.y = atan2(q.x - p.x, q.y - p.y)
	for n in f["birds"].size():
		var beat: float = f["clock"] * 1.5 + n * 0.21
		var glides: bool = fmod(f["clock"] * 0.16 + n * 0.03, 1.0) > {"egret": 0.62, "seagull": 0.4, "eagle": 0.14}[kind]
		var frame: int = 1 if glides else [0, 1, 2, 1][int(beat * 4.0) % 4]
		f["birds"][n].mesh = mesh(kind, frame)


# --- the models: facing +z, standing on y = 0 ------------------------------------------------

## Makes them all while the game loads: together 70 ms, but up to ten of them would come in the frame the camera gets there.
static func prepare() -> void:
	for kind: String in KINDS:
		for frame in 4:
			mesh(kind, frame)


static func mesh(kind: String, frame: int) -> ArrayMesh:
	var key := "%s%d" % [kind, frame]
	if not _meshes.has(key):
		var b := Models.Builder.new()
		match kind:
			"crane": _crane(b, frame)
			"deer": _deer(b, frame)
			"panda": _panda(b, frame)
			"monkey": _monkey(b, frame)
			"pheasant": _pheasant(b, frame)
			"turtle": _turtle(b, frame)
			"egret": _egret(b, frame)
			"goat": _goat(b, frame)
			"hare": _hare(b, frame)
			"boar": _boar(b, frame)
			"tortoise": _tortoise(b, frame)
			"stork": _stork(b, frame)
			"gull": _gull(b, frame)
			"seagull": _wings(b, frame, Color("eceae6"), Color("a8b0b8"), Color("3a3c44"), 0.72)
			"eagle": _wings(b, frame, Color("6a4a30"), Color("7c5a3a"), Color("3e2c22"), 1.5)
			"dolphin": _dolphin(b)
		_meshes[key] = b.commit()
	return _meshes[key]


static func _ramp(c: Color) -> Array:
	return [c.darkened(0.42), c.darkened(0.24), c.darkened(0.08), c, c.lightened(0.12)]


## Legs of a four-footed animal: pairs swing against each other in frames 1 and 2.
static func _legs(b: Models.Builder, half: Vector2, y: float, thick: float, ramp: Array, frame: int) -> void:
	var swing: float = [0.0, 0.07, -0.07, 0.0][frame]
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			K.beam(b, Vector3(half.x * s, y, half.y * z), Vector3(half.x * s, 0.004 + absf(swing) * thick * 2.6, half.y * z + swing * s * z), thick, ramp, 3)


## White, with a black neck and tail and a red cap; frame 3: it lifts its wings and dances.
static func _crane(b: Models.Builder, frame: int) -> void:
	var white := _ramp(Color("e4e2dc"))
	var black := _ramp(Color("2c2c34"))
	var leg := _ramp(Color("4a4644"))
	for s: float in [-1.0, 1.0]:
		var lift: float = [0.0, 0.08, -0.08, 0.0][frame] * s
		K.beam(b, Vector3(0.03 * s, 0.3, 0), Vector3(0.03 * s, maxf(0.0, lift * 0.6), lift), 0.022, leg, 2)
	K.lump(b, Vector3(0, 0.27, -0.02), Vector3(0.085, 0.14, 0.15), white, 1)
	K.beam(b, Vector3(0, 0.35, -0.1), Vector3(0, 0.27, -0.24), 0.08, black, 4)  # the drooping tail
	K.beam(b, Vector3(0, 0.36, 0.08), Vector3(0, 0.46, 0.15), 0.055, black, 5)
	K.beam(b, Vector3(0, 0.46, 0.15), Vector3(0, 0.58, 0.13), 0.052, black, 6)
	K.beam(b, Vector3(0, 0.585, 0.11), Vector3(0, 0.58, 0.18), 0.055, white, 7)
	K.beam(b, Vector3(0, 0.615, 0.12), Vector3(0, 0.612, 0.165), 0.032, _ramp(Color("d8322a")), 8)
	K.beam(b, Vector3(0, 0.575, 0.18), Vector3(0, 0.56, 0.27), 0.018, _ramp(Color("8a845c")), 9)
	if frame == 3:
		for s: float in [-1.0, 1.0]:
			var root := Vector3(0.06 * s, 0.38, 0.03)
			b.tri(root, Vector3(0.34 * s, 0.6, 0.02), Vector3(0.05 * s, 0.38, -0.14), Color("e4e2dc"))
			b.tri(Vector3(0.34 * s, 0.6, 0.02), Vector3(0.36 * s, 0.52, -0.16), Vector3(0.05 * s, 0.38, -0.14), Color("2c2c34"))


## Red-brown with rows of white spots; frame 3 grazes.
static func _deer(b: Models.Builder, frame: int) -> void:
	var coat := _ramp(Color("b06a3a"))
	var pale := _ramp(Color("e2c8a0"))
	_legs(b, Vector2(0.05, 0.13), 0.24, 0.035, coat, frame)
	K.lump(b, Vector3(0, 0.2, 0), Vector3(0.085, 0.17, 0.2), coat, 1)
	for i in 5:  # spots
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(0.012, 0.022, 0.024), Vector3(0.072 * s, 0.285 + 0.02 * (i % 2), -0.12 + i * 0.058), Color("f2e4c8"))
	K.beam(b, Vector3(0, 0.3, -0.18), Vector3(0, 0.25, -0.22), 0.045, pale, 4)
	var head := Vector3(0, 0.49, 0.27) if frame != 3 else Vector3(0, 0.07, 0.36)
	K.beam(b, Vector3(0, 0.3, 0.15), head, 0.07, coat, 5)
	K.beam(b, head, head + (Vector3(0, -0.03, 0.12) if frame != 3 else Vector3(0, -0.045, 0.09)), 0.065, coat, 6)
	for s: float in [-1.0, 1.0]:
		K.beam(b, head + Vector3(0.025 * s, 0.03, -0.01), head + Vector3(0.08 * s, 0.055, -0.03), 0.03, pale, 7)
		K.beam(b, head + Vector3(0.02 * s, 0.03, 0.0), head + Vector3(0.06 * s, 0.16, -0.05), 0.018, _ramp(Color("8a6a48")), 8)
		K.beam(b, head + Vector3(0.045 * s, 0.1, -0.03), head + Vector3(0.05 * s, 0.15, 0.04), 0.016, _ramp(Color("8a6a48")), 9)


## Frame 3 sits upright with a cane of bamboo in its paws.
static func _panda(b: Models.Builder, frame: int) -> void:
	var white := _ramp(Color("e2ddd0"))
	var black := _ramp(Color("2e2c32"))
	var head := Vector3(0, 0.26, 0.2)
	if frame == 3:
		K.lump(b, Vector3(0, 0.0, -0.02), Vector3(0.15, 0.3, 0.14), white, 1)
		K.lump(b, Vector3(0, 0.17, -0.01), Vector3(0.145, 0.1, 0.13), black, 2)  # the dark band over the shoulders
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0.09 * s, 0.05, 0.06), Vector3(0.12 * s, 0.045, 0.24), 0.085, black, 3)
			K.beam(b, Vector3(0.12 * s, 0.22, 0.04), Vector3(0.03 * s, 0.17, 0.17), 0.07, black, 4)
		K.beam(b, Vector3(-0.1, 0.08, 0.2), Vector3(0.08, 0.36, 0.18), 0.024, _ramp(Color("7ea044")), 5)
		b.tri(Vector3(0.08, 0.36, 0.18), Vector3(0.18, 0.34, 0.2), Vector3(0.09, 0.32, 0.18), Color("8fb450"))
		b.tri(Vector3(0.08, 0.36, 0.18), Vector3(0.12, 0.45, 0.18), Vector3(0.04, 0.38, 0.18), Color("a4c25c"))
		head = Vector3(0, 0.27, 0.03)
	else:
		_legs(b, Vector2(0.09, 0.13), 0.16, 0.085, black, frame)
		K.lump(b, Vector3(0, 0.1, -0.05), Vector3(0.14, 0.22, 0.2), white, 1)
		K.lump(b, Vector3(0, 0.11, 0.1), Vector3(0.135, 0.2, 0.09), black, 2)
	K.lump(b, head - Vector3(0, 0.04, 0), Vector3(0.105, 0.19, 0.1), white, 6)
	for s: float in [-1.0, 1.0]:
		K.lump(b, head + Vector3(0.08 * s, 0.1, -0.01), Vector3(0.04, 0.06, 0.03), black, 7)
		b.box(Vector3(0.042, 0.05, 0.02), head + Vector3(0.042 * s, 0.03, 0.084), Color("26242a"))
	b.box(Vector3(0.04, 0.026, 0.03), head + Vector3(0, 0.0, 0.092), Color("26242a"))


## A golden snub-nosed monkey: orange mane, blue face, long tail; frame 3 sits.
static func _monkey(b: Models.Builder, frame: int) -> void:
	var gold := _ramp(Color("d8882c"))
	var dark := _ramp(Color("7a4a26"))
	var head := Vector3(0, 0.2, 0.12)
	if frame == 3:
		K.lump(b, Vector3(0, 0.0, 0), Vector3(0.075, 0.2, 0.07), gold, 1)
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0.05 * s, 0.03, 0.03), Vector3(0.06 * s, 0.05, 0.12), 0.035, dark, 2)
			K.beam(b, Vector3(0.06 * s, 0.14, 0.02), Vector3(0.045 * s, 0.06, 0.11), 0.03, dark, 3)
		head = Vector3(0, 0.2, 0.02)
	else:
		_legs(b, Vector2(0.045, 0.075), 0.12, 0.034, dark, frame)
		K.lump(b, Vector3(0, 0.09, 0), Vector3(0.065, 0.12, 0.12), gold, 1)
	K.beam(b, Vector3(0, 0.12, -0.08), Vector3(0, 0.2 if frame != 3 else 0.02, -0.22), 0.028, gold, 4)
	K.lump(b, head - Vector3(0, 0.03, 0), Vector3(0.068, 0.13, 0.06), gold, 5)
	b.box(Vector3(0.062, 0.06, 0.02), head + Vector3(0, -0.005, 0.052), Color("8fb4d4"))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(0.014, 0.016, 0.01), head + Vector3(0.016 * s, 0.028, 0.064), Color("26242a"))


## A golden pheasant: yellow crest, red breast, a long barred tail; frame 3 pecks.
static func _pheasant(b: Models.Builder, frame: int) -> void:
	var red := _ramp(Color("c23a24"))
	var gold := _ramp(Color("eab43a"))
	for s: float in [-1.0, 1.0]:
		var lift: float = [0.0, 0.04, -0.04, 0.0][frame] * s
		K.beam(b, Vector3(0.022 * s, 0.08, 0), Vector3(0.022 * s, 0.0, lift), 0.016, gold, 2)
	K.lump(b, Vector3(0, 0.06, 0), Vector3(0.05, 0.1, 0.09), red, 1)
	b.box(Vector3(0.085, 0.03, 0.09), Vector3(0, 0.13, -0.04), Color("2f6a5a"))
	K.beam(b, Vector3(0, 0.12, -0.07), Vector3(0, 0.15, -0.34), 0.035, _ramp(Color("a87a44")), 3)
	K.beam(b, Vector3(0, 0.13, -0.08), Vector3(0, 0.12, -0.22), 0.05, gold, 4)
	var head := Vector3(0, 0.2, 0.09) if frame != 3 else Vector3(0, 0.05, 0.15)
	K.beam(b, Vector3(0, 0.12, 0.06), head, 0.04, red, 5)
	K.beam(b, head + Vector3(0, 0.012, 0.02), head + Vector3(0, 0.016, -0.045), 0.045, gold, 6)
	b.box(Vector3(0.014, 0.012, 0.03), head + Vector3(0, -0.006, 0.035), Color("d8b060"))


## Frame 3 draws in its head.
static func _turtle(b: Models.Builder, frame: int) -> void:
	var skin := _ramp(Color("7c8a54"))
	K.lump(b, Vector3(0, 0.02, 0), Vector3(0.12, 0.1, 0.15), _ramp(Color("6a5a34")), 1)
	for q: Vector2 in [Vector2(0, 0), Vector2(0.05, 0.06), Vector2(-0.05, 0.06), Vector2(0.05, -0.06), Vector2(-0.05, -0.06)]:
		b.box(Vector3(0.05, 0.012, 0.055), Vector3(q.x, 0.108 - q.length() * 0.42, q.y), Color("94824c"))
	var swing: float = [0.0, 0.04, -0.04, 0.0][frame]
	for s: float in [-1.0, 1.0]:
		K.beam(b, Vector3(0.08 * s, 0.03, 0.08), Vector3(0.18 * s, 0.015, 0.13 + swing * s), 0.045, skin, 2)
		K.beam(b, Vector3(0.07 * s, 0.03, -0.1), Vector3(0.12 * s, 0.015, -0.17 - swing * s), 0.04, skin, 3)
	if frame != 3:
		K.beam(b, Vector3(0, 0.05, 0.12), Vector3(0, 0.075, 0.22), 0.055, skin, 4)


## In flight: wings up, level, down.
static func _egret(b: Models.Builder, frame: int) -> void:
	var white := _ramp(Color("eae8e2"))
	K.beam(b, Vector3(0, 0, -0.18), Vector3(0, 0, 0.18), 0.1, white, 1)
	K.beam(b, Vector3(0, 0.02, 0.16), Vector3(0, 0.05, 0.28), 0.05, white, 2)
	K.beam(b, Vector3(0, 0.05, 0.28), Vector3(0, 0.045, 0.4), 0.022, _ramp(Color("e0b040")), 3)
	K.beam(b, Vector3(0, 0, -0.18), Vector3(0, -0.01, -0.42), 0.026, _ramp(Color("3a3a40")), 4)
	var up: float = [0.3, 0.06, -0.2][frame]
	for s: float in [-1.0, 1.0]:
		var a := Vector3(0.04 * s, 0.03, 0.12)
		var c := Vector3(0.04 * s, 0.03, -0.12)
		var e := Vector3(0.34 * s, 0.03 + up * 0.7, 0.14)
		var d := Vector3(0.32 * s, 0.03 + up * 0.7, -0.1)
		var tip := Vector3(0.68 * s, 0.03 + up * (0.8 if frame == 0 else 1.0), -0.02)
		for t: Array in [[a, e, d], [a, d, c], [e, tip, d]]:
			b.tri(t[0], t[1], t[2], Color("e8e6e0"))


## The Greek wild goat: brown with a dark stripe along its back, a beard and great swept-back horns; frame 3 grazes.
static func _goat(b: Models.Builder, frame: int) -> void:
	var coat := _ramp(Color("a87a4e"))
	var dark := _ramp(Color("4a3628"))
	var horn := _ramp(Color("6e5c48"))
	_legs(b, Vector2(0.055, 0.11), 0.2, 0.038, dark, frame)
	K.lump(b, Vector3(0, 0.16, 0), Vector3(0.09, 0.18, 0.18), coat, 1)
	K.beam(b, Vector3(0, 0.325, -0.14), Vector3(0, 0.335, 0.13), 0.035, dark, 2)
	K.beam(b, Vector3(0, 0.3, -0.16), Vector3(0, 0.34, -0.21), 0.035, dark, 3)
	var head := Vector3(0, 0.43, 0.22) if frame != 3 else Vector3(0, 0.08, 0.3)
	K.beam(b, Vector3(0, 0.28, 0.13), head, 0.08, coat, 4)
	K.beam(b, head, head + (Vector3(0, -0.04, 0.12) if frame != 3 else Vector3(0, -0.02, 0.09)), 0.07, coat, 5)
	if frame != 3:
		K.beam(b, head + Vector3(0, -0.04, 0.08), head + Vector3(0, -0.12, 0.07), 0.028, dark, 6)
	for s: float in [-1.0, 1.0]:
		var a := head + Vector3(0.025 * s, 0.035, 0.0)
		K.beam(b, a, a + Vector3(0.03 * s, 0.13, -0.04), 0.03, horn, 7)
		K.beam(b, a + Vector3(0.03 * s, 0.13, -0.04), a + Vector3(0.05 * s, 0.15, -0.16), 0.024, horn, 8)


## Long ears; stretched out in frames 1 and 2, sitting up in frame 3.
static func _hare(b: Models.Builder, frame: int) -> void:
	var coat := _ramp(Color("b0885a"))
	var pale := _ramp(Color("e4d8c2"))
	if frame == 3:
		K.lump(b, Vector3(0, 0, -0.01), Vector3(0.05, 0.16, 0.055), coat, 1)
		K.lump(b, Vector3(0, 0.13, 0.02), Vector3(0.034, 0.065, 0.042), coat, 2)
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0.014 * s, 0.18, 0.01), Vector3(0.024 * s, 0.29, -0.01), 0.022, coat, 3)
	else:
		var hop: float = [0.0, 0.05, 0.01, 0.0][frame]
		K.lump(b, Vector3(0, 0.03 + hop, -0.02), Vector3(0.048, 0.1, 0.09), coat, 1)
		K.lump(b, Vector3(0, 0.08 + hop, 0.08), Vector3(0.034, 0.065, 0.044), coat, 2)
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0.014 * s, 0.13 + hop, 0.07), Vector3(0.026 * s, 0.22 + hop, 0.0 if frame else 0.05), 0.022, coat, 3)
			K.beam(b, Vector3(0.03 * s, 0.05 + hop, 0.05), Vector3(0.03 * s, 0.004, 0.05 + (0.1 if frame == 1 else 0.0)), 0.022, coat, 4)
			K.beam(b, Vector3(0.035 * s, 0.05 + hop, -0.07), Vector3(0.035 * s, 0.004, -0.07 - (0.1 if frame == 1 else 0.0)), 0.03, coat, 5)
	K.lump(b, Vector3(0, 0.05, -0.12 if frame != 3 else -0.07), Vector3(0.022, 0.04, 0.02), pale, 6)


## Dark and bristly, the shoulders higher than the rump, white tusks; frame 3 roots in the ground.
static func _boar(b: Models.Builder, frame: int) -> void:
	var coat := _ramp(Color("5e4a3c"))
	var dark := _ramp(Color("3a2e28"))
	_legs(b, Vector2(0.06, 0.11), 0.14, 0.042, dark, frame)
	K.lump(b, Vector3(0, 0.09, -0.05), Vector3(0.095, 0.18, 0.15), coat, 1)
	K.lump(b, Vector3(0, 0.1, 0.07), Vector3(0.1, 0.23, 0.12), coat, 2)
	K.beam(b, Vector3(0, 0.27, -0.12), Vector3(0, 0.335, 0.08), 0.03, dark, 3)  # the bristles
	var nose := Vector3(0, 0.14, 0.34) if frame != 3 else Vector3(0, 0.035, 0.3)
	K.beam(b, Vector3(0, 0.21, 0.13), Vector3(0, 0.21, 0.13).lerp(nose, 0.6), 0.115, coat, 4)
	K.beam(b, Vector3(0, 0.21, 0.13).lerp(nose, 0.5), nose, 0.065, dark, 5)
	for s: float in [-1.0, 1.0]:
		K.beam(b, Vector3(0.05 * s, 0.25, 0.14), Vector3(0.07 * s, 0.32, 0.12), 0.035, dark, 6)
		b.box(Vector3(0.014, 0.04, 0.014), Vector3(0.036 * s, 0.0, 0).lerp(Vector3(0.036 * s, nose.y, nose.z), 1.0) - Vector3(0, 0.01, 0.05), Color("ece4d0"))


## A high domed shell in yellow and black; frame 3 has drawn in its head.
static func _tortoise(b: Models.Builder, frame: int) -> void:
	var skin := _ramp(Color("8a7a50"))
	K.lump(b, Vector3(0, 0.025, 0), Vector3(0.085, 0.125, 0.11), _ramp(Color("a8843e")), 1)
	for q: Vector3 in [Vector3(0, 0.146, 0), Vector3(0.045, 0.12, 0.05), Vector3(-0.045, 0.12, 0.05), Vector3(0.045, 0.12, -0.05), Vector3(-0.045, 0.12, -0.05), Vector3(0.072, 0.075, 0), Vector3(-0.072, 0.075, 0)]:
		b.box(Vector3(0.034, 0.014, 0.036), q, Color("3e3424"))
	var swing: float = [0.0, 0.03, -0.03, 0.0][frame]
	for s: float in [-1.0, 1.0]:
		K.beam(b, Vector3(0.055 * s, 0.04, 0.06), Vector3(0.09 * s, 0.004, 0.09 + swing * s), 0.034, skin, 2)
		K.beam(b, Vector3(0.055 * s, 0.04, -0.06), Vector3(0.085 * s, 0.004, -0.09 - swing * s), 0.034, skin, 3)
	if frame != 3:
		K.beam(b, Vector3(0, 0.05, 0.09), Vector3(0, 0.085, 0.16), 0.036, skin, 4)


## White with black wing ends, red beak and legs; frame 3 looks for frogs.
static func _stork(b: Models.Builder, frame: int) -> void:
	var white := _ramp(Color("e6e4de"))
	var red := _ramp(Color("cc4a2c"))
	for s: float in [-1.0, 1.0]:
		var lift: float = [0.0, 0.08, -0.08, 0.0][frame] * s
		K.beam(b, Vector3(0.028 * s, 0.28, 0), Vector3(0.028 * s, maxf(0.0, lift * 0.6), lift), 0.022, red, 2)
	K.lump(b, Vector3(0, 0.25, -0.02), Vector3(0.08, 0.13, 0.14), white, 1)
	K.beam(b, Vector3(0, 0.32, -0.08), Vector3(0, 0.27, -0.21), 0.09, _ramp(Color("2c2a30")), 3)
	var head := Vector3(0, 0.52, 0.14) if frame != 3 else Vector3(0, 0.2, 0.24)
	K.beam(b, Vector3(0, 0.33, 0.08), head, 0.05, white, 4)
	K.beam(b, head, head + (Vector3(0, -0.03, 0.17) if frame != 3 else Vector3(0, -0.15, 0.08)), 0.026, red, 5)


static func _gull(b: Models.Builder, frame: int) -> void:
	var white := _ramp(Color("eceae6"))
	for s: float in [-1.0, 1.0]:
		var lift: float = [0.0, 0.03, -0.03, 0.0][frame] * s
		K.beam(b, Vector3(0.018 * s, 0.07, 0), Vector3(0.018 * s, 0.0, lift), 0.014, _ramp(Color("d89a3c")), 2)
	K.lump(b, Vector3(0, 0.055, 0), Vector3(0.045, 0.085, 0.085), white, 1)
	b.box(Vector3(0.094, 0.034, 0.12), Vector3(0, 0.1, -0.03), Color("a4acb6"))
	K.beam(b, Vector3(0, 0.11, -0.07), Vector3(0, 0.1, -0.15), 0.036, _ramp(Color("33343c")), 3)
	var head := Vector3(0, 0.17, 0.07) if frame != 3 else Vector3(0, 0.07, 0.12)
	K.beam(b, Vector3(0, 0.12, 0.05), head, 0.045, white, 4)
	K.beam(b, head + Vector3(0, 0.0, 0.015), head + Vector3(0, -0.012, 0.07), 0.018, _ramp(Color("e8a83c")), 5)


## A bird in the air: body, upper side of the wings and their tips each in their colour. Frames as the egret's.
static func _wings(b: Models.Builder, frame: int, body: Color, wing: Color, tips: Color, size: float) -> void:
	K.beam(b, Vector3(0, 0, -0.14) * size, Vector3(0, 0, 0.14) * size, 0.09 * size, _ramp(body), 1)
	K.beam(b, Vector3(0, 0.01, 0.13) * size, Vector3(0, 0.005, 0.22) * size, 0.05 * size, _ramp(body.lightened(0.1)), 2)
	b.tri(Vector3(0, 0.01, -0.12) * size, Vector3(0.07, 0.01, -0.27) * size, Vector3(-0.07, 0.01, -0.27) * size, body.darkened(0.1))
	var up: float = [0.3, 0.05, -0.18][frame]
	for s: float in [-1.0, 1.0]:
		var a := Vector3(0.03 * s, 0.03, 0.1) * size
		var c := Vector3(0.03 * s, 0.03, -0.09) * size
		var e := Vector3(0.36 * s, 0.03 + up * 0.7, 0.12) * size
		var d := Vector3(0.33 * s, 0.03 + up * 0.7, -0.07) * size
		var tip := Vector3(0.68 * s, 0.03 + up * (0.8 if frame == 0 else 1.0), -0.02) * size
		b.tri(a, e, d, wing)
		b.tri(a, d, c, wing)
		b.tri(e, tip, d, tips)


static func _dolphin(b: Models.Builder) -> void:
	var back := _ramp(Color("56708c"))
	var pale := _ramp(Color("c8d2d8"))
	K.beam(b, Vector3(0, 0, -0.1), Vector3(0, 0.02, 0.24), 0.2, back, 1)
	K.beam(b, Vector3(0, -0.055, -0.08), Vector3(0, -0.045, 0.22), 0.14, pale, 2)
	K.beam(b, Vector3(0, 0.01, 0.22), Vector3(0, -0.02, 0.36), 0.14, back, 3)
	K.beam(b, Vector3(0, -0.03, 0.34), Vector3(0, -0.05, 0.46), 0.055, back, 4)
	K.beam(b, Vector3(0, 0, -0.08), Vector3(0, -0.03, -0.36), 0.12, back, 5)
	b.tri(Vector3(0, 0.08, 0.08), Vector3(0, 0.23, -0.06), Vector3(0, 0.08, -0.08), Color("46607c"))
	for s: float in [-1.0, 1.0]:
		b.tri(Vector3(0, -0.03, -0.34), Vector3(0.17 * s, -0.04, -0.5), Vector3(0, -0.03, -0.44), Color("46607c"))
		b.tri(Vector3(0.08 * s, -0.04, 0.16), Vector3(0.22 * s, -0.12, 0.02), Vector3(0.08 * s, -0.04, 0.06), Color("46607c"))
