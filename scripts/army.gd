class_name Army
extends RefCounted
## War on land. Barracks train squads; squads fight enemies that come within reach; watchtowers and the
## walls of the Telchines shoot. These hold a rock out at sea (Telchines), and on older maps an island behind a stockade.
## Called once per game second, after the economy. The view makes the nodes (make_squad).

signal news(text: String)
signal removed(s: Squad)       # killed: the view drops it
signal fort_fallen(b: Dictionary)
signal shot(b: Dictionary, s: Node3D)  # archers on a tower, a stockade or a harbour shoot at a squad or a ship

const SIGHT := 40.0             # how far off a charge looks for an enemy
const FALL_BACK := 12.0         # how far they fall back
const BATTLE := 22.0            # so far round a fallen squad it is all one battle
const Conquest := preload("res://scripts/conquest.gd")
const HEAL := 1.5              # hit points per man per second near a barracks
const EAST_NAMES := ["Company of the Tiger", "Company of the Crane", "Company of the Dragon", "Company of the Tortoise", "Company of the Phoenix",
	"Company of the Leopard", "Company of the Serpent", "Company of the Ox", "Company of the Heron", "Company of the Bear"]
const NAMES := ["Lochos of Ares", "Lochos of Athena", "Lochos of Herakles", "Lochos of Achilles", "Lochos of Ajax",
	"Lochos of Leonidas", "Lochos of Theseus", "Lochos of Perseus", "Lochos of Hektor", "Lochos of Odysseus"]

var world: World
var economy: Economy
var sea: Sea
var ships: Array[Ship]
var squads: Array[Squad] = []
var training: Array = []       # [{"at": barracks, "kind": String, "left": seconds}]
var make_squad := Callable()   # (kind, Vector2, side) -> Squad: a new squad with its view
var struck := Callable()       # (Squad, damage, Squad or Vector2): a hit on the other player's squad, for his computer to count
var struck_ship := Callable()  # (Ship, damage): the same for a ship of his
var conquest: RefCounted       # Conquest: harbours with walls, ours and the other player's
var telchines: RefCounted      # Telchines: their lair with its walls
var time := 0.0
var _spirit := {}              # island -> [when it was looked up, how content its people are, 0 to 100]


func _init(w: World, e: Economy, s: Sea, list: Array[Ship]) -> void:
	world = w
	economy = e
	sea = s
	ships = list


func tick(dt := 1.0) -> void:
	time += dt
	_spirits()
	_train(dt)
	for s in squads.duplicate():
		if s.hp > 0.0 and s.aboard == null and not s.remote:
			_think(s, dt)
	_walls(dt)
	for s in squads.duplicate():
		if s.remote:
			s.lose_men()
		elif s.hp <= 0.0:
			_kill(s)
		else:
			s.lose_men()
	_draft()


# --- recruiting ---------------------------------------------------------------

## Why a barracks can't train this squad now ("" if it can): its cost on the island and the people to serve.
func train_problem(barracks: Dictionary, kind: String) -> String:
	var k: Dictionary = Squad.KINDS[kind]
	var lock := economy.lock_problem(barracks["type"], world.region(barracks["island"]))
	if lock:
		return lock
	var why := economy.cost_problem_of(k["cost"], barracks["island"])
	if why:
		return why
	if economy.sandbox:
		return ""
	var s := economy.isle(barracks["island"])
	for t in k["people"]:
		var spare: int = s.have.get(t, 0) - s.need.get(t, 0)
		if spare < k["people"][t]:
			return "Needs %d %s free of work (%d spare)" % [k["people"][t], economy.tiers[t]["name"], maxi(spare, 0)]
	return ""


func train(barracks: Dictionary, kind: String) -> bool:
	if train_problem(barracks, kind):
		return false
	economy.pay_cost(Squad.KINDS[kind]["cost"], barracks["island"])
	training.append({"at": barracks, "kind": kind, "left": float(Squad.KINDS[kind]["train"])})
	return true


func queue_of(barracks: Dictionary) -> Array:
	return training.filter(func(q): return is_same(q["at"], barracks))


## Takes a squad out of the training again. Its whole price comes back.
func cancel(q: Dictionary) -> void:
	for k in training.size():
		if is_same(training[k], q):
			training.remove_at(k)
			if not economy.sandbox:
				var cost: Dictionary = Squad.KINDS[q["kind"]]["cost"]
				var stock := economy.isle(q["at"]["island"]).stock
				for g: String in cost:
					if g == "gold":
						economy.gold += cost[g]
					else:
						stock[g] = stock.get(g, 0.0) + cost[g]
			return


func _train(dt: float) -> void:
	for q in training.duplicate():
		if not world.buildings.has(q["at"]):
			training.erase(q)
			continue
		if q != queue_of(q["at"])[0]:  # one at a time per barracks
			continue
		q["left"] -= dt
		if q["left"] <= 0.0:
			training.erase(q)
			var b: Dictionary = q["at"]
			var s: Squad = make_squad.call(q["kind"], _spot_near(b), "player")
			s.home = b["island"]
			news.emit("%s ready at the %s on %s" % [s.title, String(world.types[b["type"]]["name"]).get_slice(" (", 0).to_lower(), world.islands[b["island"]]["name"]])


## What a building trains or builds: squad kinds.
static func trained_at(type: String) -> Array:
	return Squad.KINDS.keys().filter(func(k: String) -> bool: return Squad.KINDS[k].has("train") and Squad.KINDS[k].get("at", "barracks") == type)


## Open ground just in front of a building, where a new squad forms up.
func _spot_near(b: Dictionary) -> Vector2:
	var c := world.hub(b)
	for r in range(2, 8):
		for h in Tile.within(c, r):
			if Tile.distance(h, c) == r and world.island.get(h, -1) == b["island"] and not world.occupant.has(h) \
					and world.terrain[h] != World.T.ROCK:
				return Tile.to_plane(h)
	return Tile.center(b["tiles"])


func add(s: Squad) -> void:
	if s.side == "player" and s.title.is_empty():
		var used := squads.map(func(o): return o.title)
		var east: bool = Squad.KINDS[s.kind].has("at")
		var free := (EAST_NAMES if east else NAMES).filter(func(n): return n not in used)
		s.title = free[0] if free else ("Company %d" if east else "Lochos %d") % (squads.size() + 1)
	elif s.title.is_empty():
		s.title = Squad.KINDS[s.kind]["name"]
	squads.append(s)


## Soldiers hold no other job, on the island they were raised from, and the squads cost upkeep.
func _draft() -> void:
	var d := {}
	var upkeep := 0.0
	for s in squads:
		if s.side != "player":
			continue
		upkeep += Squad.upkeep(s.kind)
		var by: Dictionary = d.get_or_add(s.home, {})
		for t in Squad.KINDS[s.kind]["people"]:
			by[t] = by.get(t, 0) + s.alive()
	economy.drafted = d
	economy.army_upkeep = upkeep


# --- fighting -----------------------------------------------------------------

## A squad's turn: pick the nearest enemy in sight (a squad or a stockade or harbour), close in, strike.
## A squad under a march order keeps marching; guards don't stray far from their stockade.
func _think(s: Squad, dt: float) -> void:
	var k := s.stats()
	if s.target != null and not _valid(s.target):
		s.target = null
	if s.leader and (not is_instance_valid(s.leader) or s.leader.hp <= 0.0 or not squads.has(s.leader) or s.leader.aboard):
		s.leader = null
	if s.order == "follow" and s.leader == null:
		s.order = "free"
	var eyes: float = {"charge": SIGHT, "hold": k["range"] + (0.0 if s.ranged() else 0.9)}.get(s.order, k["aggro"])
	if s.target == null or _dist(s, s.target) > maxf(eyes, k["aggro"]) * 1.5 or (s.order == "hold" and _dist(s, s.target) > eyes):
		s.target = _nearest_foe(s, eyes)
	if s.target != null and s.ranged() and not s.fire:
		s.target = null
	if s.target == null:
		s.fighting = false
		if s.order == "charge":  # nobody left
			s.order = "free"
			s.path = PackedVector2Array()
		elif s.order == "follow" and not s.ordered:
			_keep_up(s)
		if s.side == "player" and not s.ordered:
			_heal(s, dt)
		elif s.kind == "guards" and s.path.is_empty() and s.post != Vector2.INF and s.plane_pos().distance_to(s.post) > 2.0:
			s.path = world.march_route(s.plane_pos(), s.post, s.side == "pirates")
		return
	if s.ordered:
		s.fighting = false
		return
	var d := _dist(s, s.target)
	if d <= k["range"]:
		if s.run_up >= Squad.rule("charge_run") and not s.fighting:
			s.shock_until = time + Squad.rule("charge_seconds")
			s.crash()
		s.run_up = 0.0
		s.fighting = true
		s.path = PackedVector2Array()
		_hit(s.target, Squad.blow(k["attack"] if s.target is Squad else k.get("walls", k["attack"])) * s.might * dt, s)
	elif s.order == "hold":  # they don't leave their place
		s.fighting = false
	else:
		s.fighting = false
		var at := _pos(s.target)
		if s.target is Dictionary and (s.target["type"] == "lair" or s.target["type"] in World.FORTS):  # up to it, not onto it
			at = _beside(s, s.target)
			if s.path.is_empty() or s.path[-1].distance_to(at) > 1.0:
				s.path = world.march_route(s.plane_pos(), at, s.side == "pirates")
		elif s.path.is_empty() or s.path[s.path.size() - 1].distance_to(at) > 1.0:
			s.path = world.march_route(s.plane_pos(), at.lerp(s.plane_pos(), minf(1.0, k["range"] * 0.6 / maxf(d, 0.01))), s.side == "pirates")
		if s.path.is_empty() and conquest and d > k["range"]:  # shut out: they break their way in
			var wall := in_the_way(s, at)
			if wall and not is_same(wall, s.target):
				s.target = wall


## Where to stand to strike at a wall or a tower: the tile before it that is the quickest to reach.
func _beside(s: Squad, b: Dictionary) -> Vector2:
	var spots := []
	for h: Vector2i in b["tiles"]:
		for n in Tile.neighbors(h):
			if n not in b["tiles"] and (n.x == h.x or n.y == h.y) and world.ground(n) == b["island"] and not world.walled(n, s.side == "pirates") and (world.sites.has(n) or world.terrain[n] != World.T.ROCK):
				spots.append(Tile.to_plane(n))
	spots.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_to(s.plane_pos()) < q.distance_to(s.plane_pos()))
	for p: Vector2 in spots.slice(0, 6):
		if p.distance_to(s.plane_pos()) < 0.4 or not world.march_route(s.plane_pos(), p, s.side == "pirates").is_empty():
			return p
	return world.gate(b)


## No way there: the wall, gate or tower that stands in it, the nearest to them and to where they want to go. {} if none.
func in_the_way(s: Squad, to: Vector2) -> Dictionary:
	if at_the_lair(s):
		return telchines.wall()
	var near := []  # [how far, piece]: only the best few are tried, for each takes a search for a way
	var list: Array = conquest.forts if s.side == "pirates" else conquest.their_forts if conquest.can_fight() else []
	for b: Dictionary in list:
		if b["island"] != world.island.get(Tile.from_plane(s.plane_pos()), -1):
			continue
		var at := Tile.center(b["tiles"])
		var d := at.distance_to(s.plane_pos()) + at.distance_to(to) * 0.5 - (2.0 if b["type"] == "gate" else 0.0)
		near.append([d, b])
	near.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for p: Array in near.slice(0, 4):
		if _dist(s, p[1]) < 2.0 or not world.march_route(s.plane_pos(), _beside(s, p[1]), s.side == "pirates").is_empty():
			return p[1]
	return {}


## Behind the squad it follows, and off again when that has moved on.
func _keep_up(s: Squad) -> void:
	var l := s.leader
	var at := l.plane_pos() - l.look() * 2.2
	if s.plane_pos().distance_to(at) > (1.2 if s.path.is_empty() else 0.4):
		s.path = world.march_route(s.plane_pos(), at, s.side == "pirates")
		if s.path.is_empty():
			s.path = world.march_route(s.plane_pos(), l.plane_pos(), s.side == "pirates")
	else:
		s.path = PackedVector2Array()
		s.facing = atan2(l.look().x, l.look().y)


## Soldiers fight for the town they come from: the better its people live, the harder they strike (user, 2026-12-23:
## "morale should come from the people living in the town"). Looked up every few seconds, once for each town.
func _spirits() -> void:
	var towns := {}
	for s in squads:
		if s.side == "player" and not s.remote:
			if not towns.has(s.home):
				var known: Array = _spirit.get(s.home, [-INF, 0.0])
				if time - known[0] >= 5.0:
					known = [time, economy.content(s.home) * 100.0]
					_spirit[s.home] = known
				towns[s.home] = known[1]
			s.morale = towns[s.home]


## A way of some length in about this direction, empty if there is none.
func _route_off(s: Squad, way: Vector2) -> PackedVector2Array:
	for far: float in [1.0, 0.6]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var path := world.march_route(s.plane_pos(), s.plane_pos() + way.rotated(turn) * FALL_BACK * far, s.side == "pirates")
			if not path.is_empty():
				return path
	return PackedVector2Array()


# --- orders -------------------------------------------------------------------------

## An order for squads: one of Squad.ORDERS; `whom`: the squad to follow. Why it can't be done, or "".
func command(list: Array[Squad], order: String, whom: Squad = null) -> String:
	if order == "follow":
		list = list.filter(func(s: Squad) -> bool: return s != whom)
	if list.is_empty():
		return ""
	if order == "charge" and not list.any(func(s: Squad) -> bool: return _nearest_foe(s, SIGHT) != null):
		return "No enemy in sight to charge"
	for s in list:
		s.remove_meta("board")
		s.leader = whom if order == "follow" else null
		s.order = order
		s.ordered = false
		s.path = PackedVector2Array()
		s.run_up = 0.0
		match order:
			"charge":
				s.target = _nearest_foe(s, SIGHT)
				s.facing = NAN
			"hold": s.facing = atan2(s.look().x, s.look().y)
			"free", "follow": s.facing = NAN
			"back": _fall_back(s)
		_think(s, 0.0)
	return ""


## Away from the nearest enemy, turned to him again when they get there.
func _fall_back(s: Squad) -> void:
	var foe: Variant = _nearest_foe(s, SIGHT)
	var way := -s.look()
	if foe != null and _pos(foe).distance_to(s.plane_pos()) > 0.05:
		way = (s.plane_pos() - _pos(foe)).normalized()
	s.target = null
	s.fighting = false
	s.facing = atan2(-way.x, -way.y)
	s.path = _route_off(s, way)
	s.ordered = not s.path.is_empty()
	if not s.ordered:
		s.order = "hold"


func form_up(list: Array[Squad], form: String) -> void:
	for s in list:
		if Squad.can_form(s.kind, form):
			s.form = form
			s.turn_to(s.look())


## Where squads stand on a line from a to b (their left end to their right): [[squad, place, way they face, men abreast], ...].
## Those who fight up close share the front, archers and machines stand behind them.
static func line_up(list: Array[Squad], a: Vector2, b: Vector2) -> Array:
	var right := (b - a).normalized() if a != b else Vector2.RIGHT
	var ahead := Vector2(right.y, -right.x)
	var out := []
	var back := 0.0
	for kind_ in 3:
		var row := list.filter(func(s: Squad) -> bool: return (2 if s.stats().has("machine") else 1 if s.ranged() else 0) == kind_)
		if row.is_empty():
			continue
		row.sort_custom(func(p: Squad, q: Squad) -> bool: return p.plane_pos().dot(right) < q.plane_pos().dot(right))
		var share := a.distance_to(b) / row.size()
		var wide := []
		for s: Squad in row:
			var n := maxi(s.men.size(), 1)
			var gap: float = Squad.FORMS[s.form]["gap"].x
			var across := clampi(roundi((share - 0.7) / gap) + 1, mini(2, n), n)
			wide.append([across, 2.4 if kind_ == 2 else maxf(share, (across - 1) * gap + 0.7)])
		var x: float = -wide.reduce(func(sum: float, w: Array) -> float: return sum + w[1], 0.0) * 0.5
		for i in row.size():
			out.append([row[i], (a + b) * 0.5 + right * (x + wide[i][1] * 0.5) - ahead * back, ahead, wide[i][0]])
			x += wide[i][1]
		back += 2.3
	return out


## They march to the places line_up gave them. How many can get there.
func march_to(places: Array) -> int:
	var n := 0
	for p: Array in places:
		var s: Squad = p[0]
		var path := world.march_route(s.plane_pos(), p[1], s.side == "pirates")
		if path.is_empty() and s.plane_pos().distance_to(p[1]) > 0.5:
			path = world.march_route(s.plane_pos(), (places[0][1] as Vector2), s.side == "pirates")
		if path.is_empty() and s.plane_pos().distance_to(p[1]) > 0.5:
			continue
		s.path = path
		s.ordered = not path.is_empty()
		s.target = null
		s.fighting = false
		s.leader = null
		s.facing = atan2(p[2].x, p[2].y)
		s.abreast = p[3]
		if s.order != "hold":
			s.order = "free"
		if path.is_empty():
			s.turn_to(p[2])
		s.remove_meta("board")
		n += 1
	return n


## Whether two squads fight: the Telchines against every player, and the two players in war. Only those of the lair know the
## other player's soldiers: of the rest his computer knows nothing.
func hostile(a: Squad, b: Squad) -> bool:
	if a.side == b.side:
		return false
	if "pirates" in [a.side, b.side]:
		return not (a.remote or b.remote) or (a if a.side == "pirates" else b).lair
	return world.war


## Whether a squad of the player's stands on the Telchines' rock while their walls hold.
func at_the_lair(s: Squad) -> bool:
	return telchines != null and s.side == "player" and world.ground(Tile.from_plane(s.plane_pos())) == telchines.ground() and telchines.stands()


## Whether archers on a wall shoot at a squad; `pirates`: it is the Telchines' stockade.
func hostile_wall(pirates: bool, s: Squad) -> bool:
	if s.remote and s.side != "pirates":
		return world.war and not pirates
	return (s.side == "player") == pirates


func _nearest_foe(s: Squad, sight: float) -> Variant:
	var best: Variant = null
	var best_d := INF
	for o in squads:
		if not hostile(s, o) or o.hp <= 0.0 or o.aboard:
			continue
		var d := s.plane_pos().distance_to(o.plane_pos())
		if d > sight:
			continue
		if d <= best_d:
			best = o
			best_d = d
	if at_the_lair(s) and _dist(s, telchines.wall()) <= minf(sight, best_d):
		best = telchines.wall()
	elif s.side == "player":  # the Telchines' stockade
		for b in world.foes():
			var d := _dist(s, b)
			if d <= sight and d <= best_d:
				best = b
				best_d = d
		if conquest and conquest.can_fight():  # the walls of the other player's harbours
			for b: Dictionary in conquest.targets():
				if conquest.stands(b) and world.island.get(Tile.from_plane(s.plane_pos()), -1) == b["island"]:
					var d := _dist(s, b)
					if d <= sight and d <= best_d and conquest.is_theirs(b):
						best = b
						best_d = d
	return best


## Distance from a squad to a squad, or to the nearest edge of a building.
func _dist(s: Squad, t: Variant) -> float:
	if t is Squad:
		return s.plane_pos().distance_to(t.plane_pos())
	var best := INF
	for h: Vector2i in t["tiles"]:
		best = minf(best, s.plane_pos().distance_to(Tile.to_plane(h)) - Tile.W * 0.5)
	return maxf(0.0, best)


func _pos(t: Variant) -> Vector2:
	return t.plane_pos() if t is Squad else Tile.center(t["tiles"]) if t["type"] == "lair" else world.gate(t)


func _valid(t: Variant) -> bool:
	if t is Squad:
		return is_instance_valid(t) and t.hp > 0.0 and squads.has(t) and t.aboard == null and (world.war or not t.remote or t.side == "pirates")
	if t["type"] == "lair":
		return telchines.stands()
	if t.has("foreign"):
		return conquest != null and conquest.can_fight() and conquest.is_theirs(t) and conquest.stands(t)
	return world.still_here(t) and t.get("hp", 1.0) > 0.0


## Damage lands on a squad through its armour, or on a building's walls. `by`: the squad that strikes, or the place the
## arrows come from.
func _hit(t: Variant, dmg: float, by: Variant = null) -> void:
	if t is Squad and t.remote:  # his computer knows how it stands and what it can bear
		if by != null and dmg > 0.0:
			struck.call(t, dmg, by)
		return
	if t is Squad:
		if by != null:
			dmg *= edge(by, t)
		if by is Squad:
			dmg *= by.spirit()
		dmg *= 1.0 - float(t.stats()["armour"])
		t.hp -= dmg
		if t.lair and by is Squad:
			telchines.struck_by(by)
	elif t["type"] == "lair":
		telchines.strike(dmg, by is Squad and by.stats().has("machine"))
	elif t["type"] == "warehouse" or t["type"] in World.FORTS:
		conquest.strike(t, dmg, by is Squad and by.stats().has("machine"))
	else:
		t["hp"] = t.get("hp", float(world.types[t["type"]]["guard"]["hp"])) - dmg


## How much harder or softer a blow is for where it comes from and how both stand: position beats numbers.
func edge(by: Variant, t: Squad) -> float:
	var at: Vector2 = by.plane_pos() if by is Squad else by
	var far: bool = not by is Squad or by.ranged()
	var side := t.side_of(at)
	var m := 1.0
	if side:
		m *= Squad.rule(side)
		t.struck = side
		t.struck_at = time
	match t.form:
		"wall": m *= 1.0 if side else Squad.rule("wall_arrows" if far else "wall_front")
		"loose": m *= Squad.rule("loose_arrows" if far else "loose_blows")
		"wedge": m *= Squad.rule("wedge_side") if side == "side" else 1.0
	if by is Squad and not far:
		if by.form == "wall":
			m *= Squad.rule("wall_strike")
		if by.shock_until > time:
			if by.form == "wedge":
				m *= Squad.rule("wedge_charge")
			if t.form != "wall" or side or by.form == "wedge":  # a wall of shields stops a charge
				m *= Squad.rule("charge")
	return m


## Watchtowers shoot Telchines, as well as they are manned; stockades shoot the player's squads.
func _walls(dt: float) -> void:
	for b in world.guards():
		var g: Dictionary = world.types[b["type"]].get("guard", {})
		if Conquest.walls(b):
			_shoot(b, Conquest.guard(), 1.0)
			continue
		if g.is_empty():
			continue
		var enemy: bool = world.types[b["type"]].get("enemy", false)
		var strength := 1.0 if enemy else economy.staffing(b["island"], economy.worker_tier(world.types[b["type"]], b["island"]))
		if strength <= 0.0:
			b["status"] = "No archers on the walls: short of workers"
			continue
		if not enemy:
			var at: Node3D = _shoot(b, g, strength)
			b["status"] = "Keeping watch" if at == null else "Shooting at " + (at.title if at.title else at.stats()["name"])
			continue
		var best: Squad = null
		var best_d: float = g["range"]
		for s in squads:
			if s.aboard or s.hp <= 0.0 or not hostile_wall(enemy, s):
				continue
			var d := _dist(s, b)
			if d <= best_d:
				best = s
				best_d = d
		b["status"] = ("Shooting at " + best.title) if best else ("Holding the island" if enemy else "Keeping watch")
		if best:
			_hit(best, Squad.blow(g["attack"]) * strength * dt, Tile.center(b["tiles"]))
			shot.emit(b, best)
	for b in world.foes().duplicate():
		if b.get("hp", 1.0) <= 0.0:
			_take_fort(b)


## Archers on a tower or a harbour's walls shoot at the nearest enemy in reach, on land or at sea. `g`: attack and range; a
## harbour tower also has "sea" and "ships", with which it hits ships harder and further, and those first.
func _shoot(b: Dictionary, g: Dictionary, strength: float) -> Node3D:
	var at := world.gate(b)
	var best: Squad = null
	var best_d: float = g["range"]
	for s in squads:
		if s.aboard == null and s.hp > 0.0 and hostile_wall(false, s):
			var d := _dist(s, b)
			if d <= best_d:
				best = s
				best_d = d
	var ship: Ship = null
	var ship_d: float = g.get("ships", best_d)
	for s in ships:
		if s.hp > 0.0 and (s.is_wild() or (s.remote and world.war)):
			var d := s.plane_pos().distance_to(at) - 3.0  # it lies off the quay
			if d <= ship_d:
				ship = s
				ship_d = d
	if ship:
		var dmg := Squad.blow(g.get("sea", g["attack"])) * strength
		if not ship.remote:
			ship.hp -= dmg
			ship.struck_by = "player"
		elif struck_ship.is_valid():
			struck_ship.call(ship, dmg)
		shot.emit(b, ship)
		return ship
	if best:
		_hit(best, Squad.blow(g["attack"]) * strength, Tile.center(b["tiles"]))
		shot.emit(b, best)
	return best


func _take_fort(b: Dictionary) -> void:
	var isle: int = b["island"]
	world.remove_at(b["tiles"][0])
	world.claim_island(isle, "")
	for s in squads.duplicate():
		if s.kind == "guards" and world.island.get(Tile.from_plane(s.plane_pos()), -1) == isle:
			s.hp = 0.0  # the last guards give up and flee into the hills
	economy.gold += 400
	news.emit("The Telchines' stockade on %s has fallen! +400 gold. Found a colony there with a ship" % world.islands[isle]["name"])
	fort_fallen.emit(b)


func _heal(s: Squad, dt: float) -> void:
	if s.hp >= s.max_hp():
		return
	for b: Dictionary in world.everywhere("barracks") + world.everywhere("fort"):
		if Tile.distance(Tile.from_plane(s.plane_pos()), world.hub(b)) <= world.types[b["type"]]["reach"]:
			s.hp = minf(s.max_hp(), s.hp + HEAL * Squad.KINDS[s.kind]["men"] * dt)
			s.regain_men()
			return


func _kill(s: Squad) -> void:
	s.lose_men()
	_victory(s)
	if s.side == "player":
		news.emit("%s has fallen" % s.title)
	else:
		news.emit("%s beaten!" % Squad.KINDS[s.kind]["name"])
	_drop(s)


## The last enemy far and wide has fallen: only now do the others cheer (user, 2026-12-23: "if a fight goes on a unit will
## stop to cheer?"). As long as anybody is left to fight, they go for him.
func _victory(beaten: Squad) -> void:
	var here := beaten.plane_pos()
	var near := squads.filter(func(o: Squad) -> bool: return o != beaten and o.hp > 0.0 and o.aboard == null and o.plane_pos().distance_to(here) < BATTLE)
	if near.any(func(o: Squad) -> bool: return o.side == beaten.side):
		return
	for o: Squad in near:
		if not (o.target is Dictionary):  # a stockade still stands
			o.cheer()


## A squad is gone, one way or another: nobody goes on fighting it, and the view drops it.
func _drop(s: Squad) -> void:
	squads.erase(s)
	s.target = null  # it may be seen a moment longer
	s.fighting = false
	for o in squads:
		if is_same(o.target, s):
			o.target = null
			o.fighting = false
	removed.emit(s)


# --- the stockade of older maps -------------------------------------------------

## The stockade and its guards on every island the Telchines hold. Called once on a new game.
func garrison() -> void:
	for i in world.islands.size():
		if world.owner(i) != "pirates":
			continue
		var c := Tile.from_plane(world.islands[i]["center"])
		for r in 40:
			var done := false
			for h in Tile.within(c, r):
				if Tile.distance(h, c) != r or world.check("stockade", h, 0):
					continue
				var b := world.place("stockade", h, 0)
				b["hp"] = float(world.types["stockade"]["guard"]["hp"])
				for k in 2:
					var g: Squad = make_squad.call("guards", _spot_near(b), "pirates")
					g.post = g.plane_pos()
				done = true
				break
			if done:
				break


# --- ships and soldiers ---------------------------------------------------------

## Squads within reach of a ship lying off their island's coast go aboard, a slot each, machines two.
func embark(ship: Ship, list: Array) -> int:
	var n := 0
	for s: Squad in list:
		if s.side != "player" or s.aboard or ship.used_slots() + Squad.room(s.kind) > ship.slots():
			continue
		if s.plane_pos().distance_to(ship.plane_pos()) > BOARD_REACH:
			continue
		s.aboard = ship
		s.path = PackedVector2Array()
		s.target = null
		s.fighting = false
		s.visible = false
		ship.troops.append(s)
		n += 1
	return n


const BOARD_REACH := 9.0  # how far from the ship soldiers can be to go aboard or be landed


## The nearest land tile within reach of the ship, or Vector2i.MAX.
func shore(ship: Ship) -> Vector2i:
	var c := Tile.from_plane(ship.plane_pos())
	for r in range(1, int(BOARD_REACH / Tile.W) + 2):
		for h in Tile.within(c, r):
			if Tile.distance(h, c) == r and (world.sites.has(h) or (world.island.has(h) and world.terrain[h] != World.T.ROCK and not world.occupant.has(h))):
				return h
	return Vector2i.MAX


## Lands every squad aboard on the nearest shore, side by side.
func land(ship: Ship) -> int:
	var h := shore(ship)
	if h == Vector2i.MAX:
		return 0
	var n := 0
	for s: Squad in ship.troops:
		var at := Tile.to_plane(h) + Vector2((n % 3) * 0.9, (n / 3) * 0.9)
		if world.ground(Tile.from_plane(at)) < 0:
			at = Tile.to_plane(h)
		s.aboard = null
		s.position = Vector3(at.x, TerrainChunk.height_at(world, at), at.y)
		s.visible = true
		n += 1
	ship.troops.clear()
	return n


## A ship went down: whoever was aboard goes down with it.
func lost_with(ship: Ship) -> void:
	for s: Squad in ship.troops:
		_drop(s)
	if ship.troops:
		news.emit("%d squad%s drowned with the ship" % [ship.troops.size(), "" if ship.troops.size() == 1 else "s"])
	ship.troops.clear()
