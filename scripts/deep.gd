class_name Deep
extends RefCounted
## The dangers of the open sea. Pirates and the Kraken appear in the Deep and hunt ships there;
## warships hunt them back. Called once per game second, after the economy.

signal spawned(s: Ship)   # a new enemy: the view gives it a model
signal removed(s: Ship)   # sunk (hp <= 0) or sailed away
signal news(text: String)

const MAX_PIRATES := 2
const PIRATE_EVERY := 90.0      # average seconds between pirate sightings
const KRAKEN_AFTER := 1200.0    # the Kraken can rise only after 20 minutes of play...
const KRAKEN_EVERY := 600.0     # ...and then about once every 10 minutes
const LIFETIME := {"pirate": 240.0, "kraken": 300.0}
const LEASH := 30.0             # how far beyond the Deep enemies follow their prey
const REPAIR := 20.0            # hp per second while a ship waits at a warehouse

var world: World
var sea: Sea
var economy: Economy
var ships: Array[Ship]          # shared with the game: every ship on the map
var resume := Callable()        # sends a player ship back to its route after a fight
var time := 0.0
var rng := RandomNumberGenerator.new()


func _init(w: World, s: Sea, e: Economy, list: Array[Ship]) -> void:
	world = w
	sea = s
	economy = e
	ships = list


func tick(dt := 1.0) -> void:
	time += dt
	_spawn(dt)
	for s in ships.duplicate():
		if s.hp > 0 and s.kind != "raider":  # raiders' ships are steered by the Army
			_think(s, dt)
	for s in ships.duplicate():
		if s.hp <= 0:
			_sink(s)


func count(kind: String) -> int:
	return ships.filter(func(s): return s.kind == kind).size()


## Pirates come more often when Poseidon is angry and less when he is pleased.
func _spawn(dt: float) -> void:
	var rate: float = dt / PIRATE_EVERY * [1.0, 0.5, 2.0][economy.mood("poseidon")]  # index -1 = angry
	if count("pirate") < MAX_PIRATES and rng.randf() < rate:
		if spawn("pirate"):
			news.emit("Pirates sighted in the Deep")
	if time > KRAKEN_AFTER and count("kraken") == 0 and rng.randf() < dt / KRAKEN_EVERY:
		if spawn("kraken"):
			news.emit("The Kraken rises in the Deep! Send warships or keep your ships away")


## A new enemy on deep water inside the Deep (or at tile h). Null if no spot was found.
func spawn(kind: String, h := Vector2i.MAX) -> Ship:
	if h == Vector2i.MAX:
		h = _random_spot()
		if h == Vector2i.MAX:
			return null
	var s := Ship.new()
	s.set_kind(kind)
	s.position = Tile.to_world(h)
	ships.append(s)
	spawned.emit(s)
	return s


func _random_spot() -> Vector2i:
	var r := world.deep_rect()
	for i in 40:
		var h := Tile.from_plane(r.position + Vector2(rng.randf(), rng.randf()) * r.size)
		if sea.ids.has(h) and world.terrain[h] == World.T.DEEP:
			return h
	return Vector2i.MAX


func _think(s: Ship, dt: float) -> void:
	var k := s.stats()
	if not s.is_enemy() and s.wait > 0.0:
		s.hp = minf(k["hp"], s.hp + REPAIR * dt)  # repaired while loading
	var foe := target(s)
	if foe:
		s.fighting = true
		if s.plane_pos().distance_to(foe.plane_pos()) <= k["range"]:
			s.path = PackedVector2Array()
			foe.hp -= k["attack"] * dt
		else:
			s.path = sea.route(s.plane_pos(), foe.plane_pos())
		return
	if s.fighting:
		s.fighting = false
		s.path = PackedVector2Array()
		if not s.is_enemy() and resume.is_valid():
			resume.call(s)
	if s.is_enemy():
		s.age += dt
		if s.age > LIFETIME[s.kind]:
			ships.erase(s)
			removed.emit(s)
		elif s.path.is_empty():
			var h := _random_spot()
			if h != Vector2i.MAX:
				s.path = sea.route(s.plane_pos(), Tile.to_plane(h))
	elif s.escort and ships.has(s.escort):
		if s.plane_pos().distance_to(s.escort.plane_pos()) > 5.0:
			s.path = sea.route(s.plane_pos(), s.escort.plane_pos())
		else:
			s.path = PackedVector2Array()


## The nearest enemy this ship would attack, or null. Ships without weapons never attack.
## Pirates and the Kraken hunt only in and near the Deep.
func target(s: Ship) -> Ship:
	var k := s.stats()
	if k["attack"] <= 0:
		return null
	var hunt := world.deep_rect().grow(LEASH)
	var best: Ship = null
	var best_d: float = k["aggro"]
	for o in ships:
		if o.hp <= 0 or o.is_enemy() == s.is_enemy():
			continue
		if s.is_enemy() and not hunt.has_point(o.plane_pos()):
			continue
		var d := s.plane_pos().distance_to(o.plane_pos())
		if d <= best_d:
			best = o
			best_d = d
	return best


func _sink(s: Ship) -> void:
	ships.erase(s)
	for o in ships:
		if o.escort == s:
			o.escort = null
	if s.is_enemy():
		var bounty: int = s.stats()["bounty"]
		economy.gold += bounty
		if s.kind == "kraken" and economy.gods_awake:
			economy.favour["poseidon"] = minf(100.0, economy.favour.get("poseidon", Economy.FAVOUR_START) + 15.0)
		news.emit("%s defeated! +%d gold" % [s.stats()["name"], bounty])
	else:
		news.emit("Your %s was sunk%s" % [s.stats()["name"].to_lower(), ", its cargo is lost" if s.carried() > 0 else ""])
	removed.emit(s)
