extends RefCounted
## The Telchines (user, 2026-12-24: "a pirate lair, the player can defeat but will respawn. defeating it will give you goods. While
## it is up pirates will roam the sea", "something a little more diving into mythology", "they only are on the sea no raiding
## players"; plans/neutral-places.md): sea demons with a walled forge on a rock of their own (World.SITES, "lair"). While it stands,
## their ships roam the sea and take goods out of the holds of trading ships. They never come near a harbour. Beaten, they are
## gone for a while, and what they made and stole lies on the beach for whoever beat them.
## Everything about the lair stands in its Places.state, so it is saved: alive, walls (how much they still take), down (broken),
## calm (seconds since the last blow), level (its strength, one of LEVELS), guards (squads left), beaten (how often), back (seconds
## until they return), won and last ("player" or "rival": who beat them, who struck last), loot (what lies on the beach), stolen
## (from each side), due (seconds until each sunk ship is replaced), ships (where those at sea are). The guards are saved with
## the squads. With two players the host's computer decides and tells the other one how it is (says, hear).
## Use it with `const Telchines := preload("res://scripts/telchines.gd")`.

const Sounds := preload("res://scripts/sounds.gd")
const Net := preload("res://scripts/net.gd")
const Texts := preload("res://scripts/texts.gd")
const Conquest := preload("res://scripts/conquest.gd")
const LEVELS := ["None", "Weak", "Normal", "Strong"]  # the choice of the player: Economy.telchines
const USUAL := 2
const OTHER := {"player": "rival", "rival": "player", "": ""}
const STARTS := {"alive": false, "walls": 0.0, "down": false, "calm": 0.0, "level": 0, "guards": 0, "beaten": 0, "back": 0.0, "won": "", "last": "",
	"loot": {}, "stolen": {"player": {}, "rival": {}}, "due": [], "ships": [], "began": false}
const TOLD := ["alive", "walls", "down", "level", "guards", "beaten", "back", "loot"]  # what the other player's computer needs to know
const LEG := 90.0         # they sail straight over open sea, so far at a time: looking for a way across the whole map takes too long
const LEGS := 14          # after so many of them they go somewhere else
const TURNS := [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2, PI]  # how far off the way to their goal
const FROM_COAST := 6.0   # so far out from every coast they sail ...
const FROM_EDGE := 12.0   # ... and from the edge of the map

signal news(text: String, at: Vector2)

static var _rules := World.rules()

var game: Node
var world: World
var tell := Callable()    # over the line, set by Net
var their_reached := 1    # the other player's Economy.reached
var _mind := {}           # Ship -> {goal, legs, prey, chase, stuck}: where it is going
var _asked := {}          # our ships that wait for the host's answer about the goods on the beach
var _wall := {}
var _harbours: Array[Rect2] = []
var _gen := -1
var _planned := false     # one of them has looked for a way this second: the others wait for the next, it takes a while


func _init(g: Node) -> void:
	game = g
	world = g.world


static func rule(key: String, first: Variant) -> Variant:
	return _rules.get_value("telchines", key, first)


## How strong they are where nobody has chosen.
static func usual(sandbox: bool) -> int:
	return 0 if sandbox else USUAL


## A number that depends on their strength (1 to 3).
static func by_level(key: String, level: int, first: Array) -> float:
	return float(rule(key, first)[clampi(level, 1, 3) - 1])


# --- the lair ------------------------------------------------------------------------------

## Their rock, {} on a map without one: then there are no Telchines.
func lair() -> Dictionary:
	var all: Array = game.places.sites("lair")
	return all[0] if all else {}


func state() -> Dictionary:
	var o := lair()
	var st: Dictionary = game.places.state(o) if o else {}
	if not st.has("alive"):
		st.merge(STARTS.duplicate(true))
	return st


func alive() -> bool:
	return state()["alive"]


## Whether their walls hold: then nobody gets in, and archers shoot from them.
func stands() -> bool:
	var st := state()
	return st["alive"] and not st["down"]


func full() -> float:
	return by_level("walls", int(state()["level"]), [600, 900, 1300])


func strength() -> float:
	return clampf(state()["walls"] / full(), 0.0, 1.0)


## The number World.ground gives for their rock.
func ground() -> int:
	return World.SITE_LAND + world.posts.find(lair())


## What soldiers and ships strike at: the wreck and the rampart toward the beach, as if it were a building.
func wall() -> Dictionary:
	if _wall.is_empty() and lair():
		var c := Tile.from_plane(lair()["center"])
		_wall = {"type": "lair", "tiles": range(-4, 5).map(func(x: int) -> Vector2i: return c + Vector2i(x, 1)), "island": ground(), "high": 1.8}
	return _wall


## Whether a point lies on or behind their walls while these hold: who is sent there storms them.
func behind(p: Vector2) -> bool:
	return not lair().is_empty() and off(p) <= 0.0 and p.y < lair()["center"].y + Tile.W * 1.5 and stands()


## The gap in it: shut while the walls hold.
func gate() -> Array:
	return wall().get("tiles", []).filter(func(h: Vector2i) -> bool: return world.sites.has(h))


## What bars it while they hold: tarred beams across, chains, a ram and a fence of oars. `broken`: what is left of it.
static func gate_mesh(broken := false) -> ArrayMesh:
	const Lair := preload("res://scripts/models/grown/telchines_lair.gd")
	var b := Models.Builder.new()
	if broken:
		Lair.breach(b)
	else:
		Lair.gate(b)
	return b.commit()


## The ground behind the gate, the places nearest to it first.
func court() -> Array:
	var out := []
	var todo: Array = gate().map(func(h: Vector2i) -> Vector2i: return h + Vector2i.UP)
	while todo:
		var h: Vector2i = todo.pop_front()
		if h not in out and h not in gate() and world.sites.has(h):
			out.append(h)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				todo.append(h + d)
	return out


func guards() -> Array:
	return game.army.squads.filter(func(s: Squad) -> bool: return s.lair and s.hp > 0.0 and not s.remote)


## They move in, with one squad more each time they were beaten.
func _rise(st: Dictionary) -> void:
	var level: int = game.economy.telchines
	st.merge({"alive": true, "level": level, "down": false, "calm": 0.0, "back": 0.0, "won": "", "last": "", "loot": {}, "due": []}, true)
	st["walls"] = full()
	_drive_out()
	var room := court()
	for k in int(by_level("guards", level, [1, 2, 3])) + mini(int(st["beaten"]), int(rule("more_guards", 3))):
		var at := Tile.to_plane(room[k % room.size()]) - Vector2(0, 0.5 * (k / room.size()))
		var g: Squad = game._make_squad("guards", at, "pirates")
		g.might = by_level("might", level, [0.7, 1.0, 1.4])
		g.hp = g.max_hp()
		g.post = at
		g.lair = true
		g.facing = 0.0
		g.turn_to(Vector2.DOWN, true)
	_keep_gate(st)


## Whoever stands behind the walls as they go up again is put outside.
func _drive_out() -> void:
	var room := court()
	for s: Squad in game.army.squads:
		if s.side == "player" and s.aboard == null and Tile.from_plane(s.plane_pos()) in room + gate():
			var out := Tile.to_plane(gate()[0] + Vector2i(0, 2))
			s.position = Vector3(out.x, TerrainChunk.height_at(world, out), out.y)
			s.path = PackedVector2Array()


## The gate as the walls are, and the guards: behind them they stay where they are, else they go for whoever comes.
func _keep_gate(st: Dictionary) -> void:
	world.shut.clear()
	if st["alive"] and not st["down"]:
		for h: Vector2i in gate():
			world.shut[h] = true
	for g: Squad in guards():
		g.order = "free" if st["down"] else "hold"


## A blow on the walls. Spears and arrows do little to them, as to all others.
func strike(damage: float, heavy: bool) -> void:
	if not heavy:
		damage *= Conquest.rule("by_hand")
	if game.places.keeps():
		hurt(damage, "player")
	elif tell.is_valid():
		tell.call(["lair", damage])


func hurt(damage: float, who: String) -> void:
	if not stands():
		return
	var st := state()
	st.merge({"walls": maxf(0.0, st["walls"] - damage), "calm": 0.0, "last": who}, true)
	if st["walls"] <= 0.0:
		st["down"] = true
		_keep_gate(st)
		news.emit("The walls of the Telchines are broken: go in!", lair()["center"])


## A guard was struck: the last one to do so has beaten them.
func struck_by(s: Squad) -> void:
	state()["last"] = "rival" if s.remote else "player"


## Broken walls are mended once everybody has left and nobody strikes.
func _mend(st: Dictionary, dt: float) -> void:
	st["calm"] += dt
	if st["walls"] >= full() or st["calm"] < Conquest.CALM or game.army.squads.any(func(s: Squad) -> bool: return s.side != "pirates" and s.aboard == null and world.ground(Tile.from_plane(s.plane_pos())) == ground()):
		return
	st["walls"] = minf(full(), st["walls"] + Conquest.rule("repair") * dt)
	st["down"] = st["down"] and strength() < Conquest.MENDED


## Archers on the walls: at soldiers, and at warships that attack, never at a trading ship. The other player's computer only
## shows it.
func _arrows(dt: float) -> void:
	if not stands():
		return
	var best: Node3D = null
	var best_d := float(rule("arrow_range", 8.0))
	for s: Squad in game.army.squads:
		if s.side != "pirates" and s.aboard == null and s.hp > 0.0 and game.army._dist(s, wall()) <= best_d:
			best = s
			best_d = game.army._dist(s, wall())
	for s: Ship in game.fleet.ships:
		if s.hp > 0.0 and s.fighting and not s.is_wild() and off(s.plane_pos()) <= best_d:
			best = s
			best_d = off(s.plane_pos())
	if best == null:
		return
	var dmg := Squad.blow(float(rule("arrows", 8.0))) * by_level("might", int(state()["level"]), [0.7, 1.0, 1.4]) * dt
	if game.places.keeps():
		if best is Squad:
			game.army._hit(best, dmg, Tile.center(wall()["tiles"]))
		elif best.remote:
			game.army.struck_ship.call(best, dmg)
		else:
			best.hp -= dmg
	wall()["node"] = game.places._shown.get(lair()["name"])
	game.army.shot.emit(wall(), best)


## How far a point is from the shore of their rock.
func off(p: Vector2) -> float:
	var o := lair()
	return ((p - o["center"]).abs() - o["half"]).max(Vector2.ZERO).length()


## Where ships lie off their beach.
func beach() -> Vector2:
	return game.sea.free_spot(lair()["center"] + Vector2(0, lair()["half"].y + 3.0))


func _fall(st: Dictionary) -> void:
	st.merge({"alive": false, "won": st["last"] if st["last"] else "player", "beaten": int(st["beaten"]) + 1, "back": float(rule("return", 1800.0)), "due": [], "guards": 0}, true)
	var goods: Array = rule("goods_of", ["copper", "tools", "bronze"])
	var n := int(by_level("goods", int(st["level"]), [30, 40, 60]))
	var loot := {}
	for k in goods.size():
		loot[goods[k]] = float(n / goods.size() + (1 if k < n % goods.size() else 0))
	_add(loot, st["stolen"][st["won"]])
	st["loot"] = loot
	st["stolen"][st["won"]] = {}
	for s in ours():
		game.fleet.ships.erase(s)
		s.hp = 0.0
		if Net.on():
			Net.here.tell_dead(s)
		game.fleet._on_ship_removed(s)
	st["ships"] = []
	_keep_gate(st)
	_say_fall(st)


func _say_fall(st: Dictionary) -> void:
	if st["won"] == "player":
		Sounds.ui("win")
		news.emit("The Telchines are beaten and their ships gone! %s lie on the beach of %s: send a ship" % [_words(st["loot"]), lair()["name"]], lair()["center"])
	else:
		news.emit("%s has beaten the Telchines: the sea is safe for a while" % world.rival, lair()["center"])


static func _add(to: Dictionary, more: Dictionary) -> void:
	for g: String in more:
		to[g] = to.get(g, 0.0) + more[g]


## "14 copper, 13 copper tools".
static func _words(goods: Dictionary) -> String:
	return ", ".join(goods.keys().filter(func(g: String) -> bool: return goods[g] >= 0.5).map(func(g: String) -> String: return "%d %s" % [roundi(goods[g]), Texts.good_name(g).to_lower()]))


## The time until they come back runs down. True when it is over.
func _wait(st: Dictionary, dt: float) -> bool:
	var was: float = st["back"]
	st["back"] = maxf(0.0, was - dt)
	var warning := float(rule("warning", 120.0))
	if was > warning and st["back"] <= warning:
		_say_soon(st)
	return st["back"] <= 0.0


func _say_soon(st: Dictionary) -> void:
	news.emit("Green smoke over %s: the Telchines return in %s%s" % [lair()["name"], UiTheme.clock(st["back"]), ". Goods still on the beach will be theirs" if loot() else ""], lair()["center"])


func _say_back() -> void:
	news.emit("The Telchines are back on %s" % lair()["name"], lair()["center"])


# --- how strong they are ---------------------------------------------------------------------

## The player's choice, one of LEVELS: new ships at once, the lair when they return. None sends all away.
func choose(level: int) -> void:
	var was: int = game.economy.telchines
	game.economy.telchines = level
	if Net.on():
		Net.here.tell_rules()
	var st := state()
	if was == level or lair().is_empty():
		return
	if level == 0:
		for s in ours():
			game.fleet.ships.erase(s)
			game.fleet._on_ship_removed(s)
		for g: Squad in guards():
			game.army._drop(g)
		if st["alive"]:
			st["back"] = 0.0
		st.merge({"alive": false, "due": [], "ships": [], "guards": 0}, true)
		_keep_gate(st)
		game.places.show()
		news.emit("The Telchines have left these waters", Vector2.INF)
	elif was == 0:
		st["back"] = maxf(st["back"], float(rule("warning", 120.0)))
		_say_soon(st)


## What the cards say of the lair, as Places.about.
func about() -> Array:
	var st := state()
	if st["alive"]:
		var n := int(st["guards"])
		return [Texts.ui("site_lair")[1], "Their walls %s, %s." % ["are broken" if st["down"] else "stand at %d%%" % ceili(strength() * 100.0), "no guards are left" if n == 0 else "%d squad%s of guards behind them" % [n, "" if n == 1 else "s"]], Texts.ui("site_lair_in" if st["down"] else "site_lair_how")[1]]
	var who := "It is deserted." if game.economy.telchines == 0 or st["back"] <= 0.0 else "It is deserted, but the Telchines return in %s." % UiTheme.clock(st["back"])
	return [Texts.ui("site_forge")[1], who, "%s lie on the beach: send a ship there to fetch them." % _words(loot()) if loot() else ""]


# --- the goods on the beach --------------------------------------------------------------------

## What lies there for us.
func loot() -> Dictionary:
	var st := state()
	return st["loot"] if st["won"] == "player" else {}


## Whether a ship lies off the beach, near enough to load.
func reaches(s: Ship) -> bool:
	return not lair().is_empty() and s.plane_pos().y > lair()["center"].y + World.SITE_BEACH.x and off(s.plane_pos()) <= float(rule("fetch_reach", 6.0))


## What of it fits into a ship's hold.
func fits(s: Ship) -> Dictionary:
	var hold := s.cargo.duplicate()
	var out := {}
	for g: String in loot():
		var n := minf(loot()[g], Ship.room_in(hold, g, s.slots() - s.troop_slots()))
		if n >= 0.5:
			out[g] = n
			hold[g] = hold.get(g, 0.0) + n
	return out


## A ship of ours takes the goods aboard, as much as it can.
func fetch(s: Ship) -> void:
	s.fetch = false
	var want := fits(s)
	if want.is_empty() or not reaches(s):
		return
	if game.places.keeps():
		_aboard(s, _give(want))
	elif tell.is_valid() and not _asked.has(s.nid):
		_asked[s.nid] = true
		tell.call(["fetch", s.nid, want])


func _give(want: Dictionary) -> Dictionary:
	var lies: Dictionary = state()["loot"]
	var out := {}
	for g: String in want:
		if lies.has(g):
			out[g] = minf(want[g], lies[g])
			lies[g] -= out[g]
			if lies[g] < 0.5:
				lies.erase(g)
	return out


func _aboard(s: Ship, goods: Dictionary) -> void:
	for g: String in goods:
		s.load(g, goods[g])
	if goods:
		news.emit("The %s has taken aboard %s%s" % [s.title, _words(goods), ". The rest still lies on the beach" if loot() else ""], s.plane_pos())
		_refresh(s)


func _refresh(s: Ship) -> void:
	if s == game.fleet.selected_ship:
		game.hud.update_details()


## To the host: a ship of the other player wants the goods it has won.
func asked(ship: int, want: Dictionary) -> void:
	tell.call(["loot", ship, _give(want) if state()["won"] == "rival" else {}])


func answered(ship: int, goods: Dictionary) -> void:
	_asked.erase(ship)
	for s: Ship in game.fleet.own_ships():
		if s.nid == ship:
			_aboard(s, goods)


# --- their ships -------------------------------------------------------------------------------

func ours() -> Array:
	return game.fleet.ships.filter(func(s: Ship) -> bool: return s.kind == "pirate" and not s.remote)


## How many there are to be.
func most() -> int:
	var level: int = game.economy.telchines
	return int(by_level(["ships_small", "ships_medium", "ships_large"][clampi(int(world.map.get("size", 1)), 0, 2)], level, [1, 2, 3])) if level else 0


func _launch(level: int, at: Vector2, bare: bool) -> Ship:
	var s: Ship = game.fleet._make_ship("pirate", at)
	s.level = level
	s.might = by_level("might", level, [0.7, 1.0, 1.4])
	s.hp = s.full()
	s.bare = bare
	game.fleet.repaint()
	game.fleet._update_bar(s)
	return s


## New ones come from the lair, from the first Spartiates on; in sandbox at once.
func _fleet(st: Dictionary, dt: float) -> void:
	var now := ours()
	for k in st["ships"].size() - now.size():  # sunk since the last second
		st["due"].append(float(rule("ship_again", 300.0)))
	st["due"] = st["due"].map(func(t: float) -> float: return t - dt).filter(func(t: float) -> bool: return t > 0.0)
	if game.economy.sandbox or maxi(game.economy.reached, their_reached) >= 3:
		if now.size() + st["due"].size() < most():
			now.append(_launch(game.economy.telchines, game.sea.free_spot(beach() + Vector2(randf_range(-6.0, 6.0), 1.0)), now.size() > 0 and not now[-1].bare))
			if not st["began"]:
				news.emit("Ships of the Telchines roam the sea now: they rob trading ships. War triremes can escort yours", lair()["center"])
			st["began"] = true
	while st["due"] and now.size() + st["due"].size() > most():
		st["due"].pop_back()
	_planned = false
	for s: Ship in now:
		_steer(s, dt)
	st["ships"] = now.map(func(s: Ship) -> Dictionary: return {"x": s.position.x, "z": s.position.z, "hp": s.hp, "level": s.level, "bare": s.bare})
	for s: Variant in _mind.keys():
		if s not in now:
			_mind.erase(s)


## After loading: their ships are where they were.
func take_up() -> void:
	_mind.clear()
	_asked.clear()
	if lair():
		for g: Squad in game.army.squads:
			g.lair = g.kind == "guards" and g.post != Vector2.INF and is_same(world.outpost_at(g.post), lair())
		for row: Dictionary in state()["ships"]:
			_launch(int(row["level"]), Vector2(row["x"], row["z"]), row["bare"]).hp = row["hp"]
	_keep_gate(state())


## One of their ships goes on: after a trading ship it sees, else over the open sea.
func _steer(s: Ship, dt: float) -> void:
	var m: Dictionary = _mind.get_or_add(s, {"goal": Vector2.INF, "legs": 0, "prey": null, "chase": 0.0, "stuck": 0})
	var at := s.plane_pos()
	if s.fighting:  # with a warship: SeaFights says where to, but not into a harbour
		m["prey"] = null
		s.hunts = false
		var from := at
		for k in s.path.size():
			var to := _short_of_harbours(from, s.path[k])
			if to != s.path[k]:
				s.path = s.path.slice(0, k)
				s.path.append(to)
				break
			from = to
		return
	var prey: Ship = m["prey"] if is_instance_valid(m["prey"]) and _is_prey(s, m["prey"], s.stats()["aggro"] * 1.5) else null
	if prey == null:
		m["chase"] = 0.0
		var best: float = s.stats()["aggro"]
		for o: Ship in game.fleet.ships:
			if at.distance_to(o.plane_pos()) < best and _is_prey(s, o, best):
				prey = o
				best = at.distance_to(o.plane_pos())
	m["chase"] += dt
	if prey and at.distance_to(prey.plane_pos()) <= float(rule("rob_reach", 5.0)):
		_rob(s, prey)
		m["goal"] = _inside(at + (at - prey.plane_pos()).normalized() * LEG)
		m["legs"] = 0
		prey = null
	elif prey and m["chase"] > float(rule("chase", 45.0)):  # too fast for them
		prey.spared = float(rule("chase", 45.0))
		prey = null
	if s.hunts and prey == null:
		s.path = PackedVector2Array()
	s.hunts = prey != null
	m["prey"] = prey
	if prey:
		var ahead := Net.ahead(prey.plane_pos(), prey.path, prey.knots())
		s.path = PackedVector2Array([_short_of_harbours(at, ahead if game.sea._open_run(at, ahead) else prey.plane_pos())])
	elif s.path.is_empty() or (_from_harbours(at) < keep_off() and _from_harbours(s.path[-1]) < keep_off()):  # a harbour was built here
		_roam(s, m)


## Whether it is a ship they rob: one for trade, with goods aboard, out at sea and in plain sight.
func _is_prey(s: Ship, o: Ship, sight: float) -> bool:
	return not o.is_wild() and o.stats()["attack"] <= 0 and o.hp > 0.0 and o.spared <= 0.0 and o.wait <= 0.0 and _bears(o) \
		and game.fleet.ships.has(o) and s.plane_pos().distance_to(o.plane_pos()) <= sight and _from_harbours(o.plane_pos()) > keep_off() and game.sea._open_run(s.plane_pos(), o.plane_pos())


func _bears(o: Ship) -> bool:
	return o.told.any(func(what: String) -> bool: return not what.begins_with("squad ")) if o.remote else o.carried() >= 1.0


## They take goods out of its hold and leave it alone for a while. It sails on, and its route with it.
func _rob(s: Ship, o: Ship) -> void:
	o.spared = float(rule("spare", 300.0))
	var n := by_level("steal", s.level, [10, 20, 30])
	if o.remote:
		if tell.is_valid():
			tell.call(["rob", o.nid, n])
	else:
		_add(state()["stolen"]["player"], _taken(o, n))


## So much at most goes out of our ship's hold, of what it has most of first.
func _taken(o: Ship, n: float) -> Dictionary:
	var out := {}
	var goods := o.cargo.keys()
	goods.sort_custom(func(a: String, b: String) -> bool: return o.cargo[a] > o.cargo[b])
	for g: String in goods:
		var part := o.unload(g, minf(n, o.cargo[g]))
		if part > 0.0:
			out[g] = part
			n -= part
	if out:
		news.emit("The Telchines have robbed the %s of %s. It sails on" % [o.title, _words(out)], o.plane_pos())
		_refresh(o)
	return out


## To the guest: they have caught a ship of his. What they took goes back to the host, who keeps count of it.
func robbed(ship: int, n: float) -> void:
	for s: Ship in game.fleet.own_ships():
		if s.nid == ship:
			tell.call(["stolen", _taken(s, n)])


func stolen(goods: Dictionary) -> void:
	_add(state()["stolen"]["rival"], goods)


## On over the open sea in straight lines, round what lies in the way.
func _roam(s: Ship, m: Dictionary) -> void:
	var at := s.plane_pos()
	if m["goal"] == Vector2.INF or m["legs"] >= LEGS or at.distance_to(m["goal"]) < 15.0:
		m["goal"] = _somewhere()
		m["legs"] = 0
	if _planned:
		return
	_planned = true
	m["legs"] += 1
	var way: Vector2 = m["goal"] - at
	var first := 1.0 if randf() < 0.5 else -1.0
	for turn: float in TURNS:
		for far: float in [clampf(way.length(), 10.0, LEG), 25.0]:
			var to := at + way.normalized().rotated(turn * first) * far
			if _inside(to) == to and _is_open(to) and game.sea._open_run(at, to) and _short_of_harbours(at, to) == to:
				s.path = PackedVector2Array([to])
				m["stuck"] = 0
				return
	m["goal"] = Vector2.INF
	m["stuck"] += 1
	if m["stuck"] % 10 == 0:  # in a corner: a short way out is quickly found
		s.path = game.sea.route(at, game.sea.free_spot(at + Vector2.from_angle(randf() * TAU) * 15.0))


func _inside(p: Vector2) -> Vector2:
	return p.clamp(Vector2.ONE * FROM_EDGE, world.plane_size() - Vector2.ONE * FROM_EDGE)


func _is_open(p: Vector2) -> bool:
	return world.fields.is_empty() or world.field_at("coast", p) <= -FROM_COAST


## Where to next: often where trading ships are or sail to, else anywhere at sea.
func _somewhere() -> Vector2:
	if randf() < float(rule("lanes", 0.7)):
		var there := []
		for o: Ship in game.fleet.ships:
			if not o.is_wild() and o.stats()["attack"] <= 0:
				there.append(o.plane_pos())
				if not o.path.is_empty():
					there.append(o.plane_pos().lerp(o.path[0], randf()))
					there.append(o.path[randi() % o.path.size()])
		there = there.filter(func(p: Vector2) -> bool: return _from_harbours(p) > keep_off() + 6.0)
		if there:
			return there.pick_random()
	var p := Vector2.ZERO
	for k in 40:
		p = _inside(Vector2(randf(), randf()) * world.plane_size())
		if _is_open(p):
			break
	return p


# --- harbours: they keep out ----------------------------------------------------------------------

static func keep_off() -> float:
	return float(rule("keep_off", 14.0))


## How far a point is from the nearest harbour of a player.
func _from_harbours(p: Vector2) -> float:
	if _gen != world.gen:
		_gen = world.gen
		_harbours.clear()
		for b: Dictionary in world.standing():
			if b["type"] == "warehouse":
				var r := Rect2(Tile.to_plane(b["tiles"][0]), Vector2.ZERO)
				for h: Vector2i in b["tiles"]:
					r = r.expand(Tile.to_plane(h))
				_harbours.append(r.grow(Tile.W * 0.5))
	var best := INF
	for r in _harbours:
		best = minf(best, p.distance_to(p.clamp(r.position, r.end)))
	return best


## How far they can go on a straight way before they come too near to one. On the way out of a harbour nothing stops them.
func _short_of_harbours(from: Vector2, to: Vector2) -> Vector2:
	var n := ceili(from.distance_to(to) / 2.0)
	var last := from
	var gap := _from_harbours(from)
	for k in n:
		var p := from.lerp(to, float(k + 1) / n)
		var now := _from_harbours(p)
		if now < keep_off() + 1.0 and now < gap:
			return last
		last = p
		gap = now
	return to


# --- each second ----------------------------------------------------------------------------------

func tick(dt := 1.0) -> void:
	for s: Ship in game.fleet.ships:
		s.spared = maxf(0.0, s.spared - dt)
	if lair().is_empty():
		return
	var st := state()
	if game.places.keeps():
		if st["alive"]:
			_mend(st, dt)
			st["guards"] = guards().size()
			_keep_gate(st)
			_fleet(st, dt)
			if st["down"] and st["guards"] == 0:
				_fall(st)
		elif game.economy.telchines:
			var new: bool = st["back"] <= 0.0  # the game begins
			if _wait(st, dt):
				_rise(st)
				if not new:
					_say_back()
	elif not st["alive"] and game.economy.telchines:
		_wait(st, dt)
	_arrows(dt)
	for s: Ship in game.fleet.own_ships():
		if s.fetch and s.path.is_empty():
			fetch(s)


# --- two players ----------------------------------------------------------------------------------

## How it stands, for the other player's computer, seen from here.
func says() -> Dictionary:
	var st := state()
	var out := {"won": st["won"]}
	for k: String in TOLD:
		out[k] = st[k]
	return out


## To the guest: how the host says it stands. `known`: it is not the first word.
func hear(now: Dictionary, known: bool) -> void:
	var st := state()
	var was := st.duplicate()
	for k: String in TOLD:
		st[k] = now[k]
	st["won"] = OTHER[now["won"]]
	_keep_gate(st)
	if not known:
		return
	if st["alive"] and not was["alive"]:
		_drive_out()
		_say_back()
	elif was["alive"] and not st["alive"] and st["won"]:
		_say_fall(st)
	elif st["down"] and not was["down"]:
		news.emit("The walls of the Telchines are broken: go in!", lair()["center"])


func forget() -> void:
	tell = Callable()
	their_reached = 1
	_asked.clear()
