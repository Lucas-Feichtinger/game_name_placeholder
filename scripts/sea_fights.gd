class_name SeaFights
extends RefCounted
## Fights between ships: warships attack enemies they spot, follow the ship they escort, and are repaired in harbour.
## Called once per game second, after the economy.

signal removed(s: Ship)   # sunk
signal news(text: String)

const REPAIR := 20.0            # hp per second while a ship waits at a warehouse

var sea: Sea
var economy: Economy
var ships: Array[Ship]          # shared with the game: every ship on the map
var resume := Callable()        # sends a player ship back to its route after a fight


func _init(s: Sea, e: Economy, list: Array[Ship]) -> void:
	sea = s
	economy = e
	ships = list


func tick(dt := 1.0) -> void:
	for s in ships.duplicate():
		if s.hp > 0 and s.kind != "raider":  # raiders' ships are steered by the Army
			_think(s, dt)
	for s in ships.duplicate():
		if s.hp <= 0:
			_sink(s)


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
	if s.escort and ships.has(s.escort):
		if s.plane_pos().distance_to(s.escort.plane_pos()) > 5.0:
			s.path = sea.route(s.plane_pos(), s.escort.plane_pos())
		else:
			s.path = PackedVector2Array()


## The nearest enemy this ship would attack, or null. Ships without weapons never attack.
func target(s: Ship) -> Ship:
	var k := s.stats()
	if k["attack"] <= 0:
		return null
	var best: Ship = null
	var best_d: float = k["aggro"]
	for o in ships:
		if o.hp <= 0 or o.is_enemy() == s.is_enemy():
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
		news.emit("%s defeated! +%d gold" % [s.stats()["name"], bounty])
	else:
		news.emit("Your %s was sunk%s" % [s.stats()["name"].to_lower(), ", its cargo is lost" if s.carried() > 0 else ""])
	removed.emit(s)
