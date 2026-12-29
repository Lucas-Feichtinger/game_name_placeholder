class_name SeaFights
extends RefCounted
## Fights between ships: warships attack enemies they spot, follow the ship they escort, and are repaired in harbour.
## Called once per game second, after the economy.

signal removed(s: Ship)   # sunk
signal news(text: String)
signal bounty(gold: int)   # won by the other player: a ship of the Telchines that his struck last

const Conquest := preload("res://scripts/conquest.gd")
const REPAIR := 20.0            # hp per second while a ship waits at a warehouse
const NEAR := 8.0               # the Telchines fight only warships that attack within this

var sea: Sea
var economy: Economy
var ships: Array[Ship]          # shared with the game: every ship on the map
var struck := Callable()        # (Ship, damage): a hit on a ship of the other player, for his computer to count
var conquest: RefCounted        # Conquest
var telchines: RefCounted       # Telchines
var resume := Callable()        # sends a player ship back to its route after a fight
var _searched := 0              # Sea.searches when this second began


func _init(s: Sea, e: Economy, list: Array[Ship]) -> void:
	sea = s
	economy = e
	ships = list


func tick(dt := 1.0) -> void:
	_searched = sea.searches
	for s in ships.duplicate():
		if s.hp > 0 and not s.remote:
			_think(s, dt)
	for s in ships.duplicate():
		if s.hp <= 0 and not s.remote:
			_sink(s)


func _think(s: Ship, dt: float) -> void:
	var k := s.stats()
	if not s.is_enemy() and s.wait > 0.0:
		s.hp = minf(s.full(), s.hp + REPAIR * dt)  # repaired while loading
	var foe := target(s)
	if foe:
		s.fighting = true
		if s.plane_pos().distance_to(foe.plane_pos()) <= k["range"]:
			s.path = PackedVector2Array()
			if foe.remote:
				struck.call(foe, Squad.blow(k["attack"]) * s.might * dt)
			else:
				foe.hp -= Squad.blow(k["attack"]) * s.might * dt
				foe.struck_by = "player"
		else:
			s.path = sea.route(s.plane_pos(), foe.plane_pos())
		return
	if s.assault and _storm(s, dt):
		return
	if s.fighting:
		s.fighting = false
		s.path = PackedVector2Array()
		if not s.is_enemy() and resume.is_valid():
			resume.call(s)
	if s.escort and ships.has(s.escort):
		if s.plane_pos().distance_to(s.escort.plane_pos()) > 5.0:
			if sea.searches == _searched:  # one long search a second; the others sail on and have theirs in the next
				s.path = sea.follow(s.path, s.plane_pos(), s.escort.plane_pos())
		else:
			s.path = PackedVector2Array()


## Breaks the walls of the harbour or the lair it was sent at. False when there is nothing left to break.
func _storm(s: Ship, dt: float) -> bool:
	var b := s.assault
	if b["type"] == "lair":
		if not telchines.stands():
			s.assault = {}
			s.goto = s.plane_pos()
			return false
		s.fighting = telchines.off(s.plane_pos()) <= s.stats()["range"]
		if s.fighting:
			s.path = PackedVector2Array()
			telchines.strike(Squad.blow(s.stats()["attack"]) * dt, true)
		elif s.path.is_empty():
			s.path = sea.route(s.plane_pos(), telchines.beach())
		return true
	if conquest == null or not conquest.can_fight() or not conquest.is_theirs(b) or not Conquest.walls(b):
		s.assault = {}
		s.goto = s.plane_pos()  # it stays where it is
		return false
	var d := INF
	for h: Vector2i in b["tiles"]:
		d = minf(d, s.plane_pos().distance_to(Tile.to_plane(h)))
	s.fighting = d <= s.stats()["range"]
	if s.fighting:
		s.path = PackedVector2Array()
		conquest.strike(b, Squad.blow(s.stats()["attack"]) * dt, true)
	elif s.path.is_empty():
		s.path = sea.to_dock(s.plane_pos(), b)
		if s.path.is_empty():
			s.assault = {}
			return false
	return true


## The nearest enemy this ship would attack, or null. Ships without weapons never attack, and those of the Telchines only
## warships that fight close by: trading ships they rob (Telchines).
func target(s: Ship) -> Ship:
	var k := s.stats()
	if k["attack"] <= 0:
		return null
	var best: Ship = null
	var best_d: float = NEAR if s.kind == "pirate" else k["aggro"]
	for o in ships:
		if o.hp <= 0 or not hostile(s, o) or (s.kind == "pirate" and (o.stats()["attack"] <= 0 or not o.fighting)):
			continue
		var d := s.plane_pos().distance_to(o.plane_pos())
		if d <= best_d:
			best = o
			best_d = d
	return best


## Whether two ships fight: the Telchines against every player, and the two players in war.
func hostile(a: Ship, b: Ship) -> bool:
	if a.is_wild() or b.is_wild():
		return a.is_wild() != b.is_wild()
	return economy.world.war and a.remote != b.remote


func _sink(s: Ship) -> void:
	ships.erase(s)
	for o in ships:
		if o.escort == s:
			o.escort = null
	if s.is_enemy():
		var won: int = s.stats()["bounty"]
		if s.struck_by == "rival":
			bounty.emit(won)
		else:
			economy.gold += won
			news.emit("%s sunk! +%d gold" % [s.stats()["name"], won])
	else:
		news.emit("Your %s was sunk%s" % [s.stats()["name"].to_lower(), ", its cargo is lost" if s.carried() > 0 else ""])
	removed.emit(s)
