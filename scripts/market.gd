extends RefCounted
## Buying and selling with others (user, 2026-12-24: "make a plan how the trading with other people will work, as well as
## neutrals"; plans/trading.md): the harbour of the other player and Kythera are stops on a route like one's own harbours.
## What a ship brings ashore there is sold, what it takes aboard is bought. What a place sells and buys stands on its
## board. Whoever owns the place settles the deal: this computer, or the other player's, who is asked over the line.
## A place of others is a stand-in for its harbour, {"market": its name, or the first tile of the harbour, ...}: it stays the
## same while the building behind it is told anew. What is kept lies in World.market, so it is saved with the world.
## Use it with `const Market := preload("res://scripts/market.gd")`.

const Net := preload("res://scripts/net.gd")
const HALF := 0.5        # a post with a full store pays half of what it pays when it has none, one sold out asks half as much more
const HIRE_REACH := 5.0  # how close to the pier a ship must lie to take soldiers aboard

static var _rules := World.rules()

var game: Node
var world: World
var economy: Economy
var theirs := {}         # island -> its board as the other player told it
var tell := Callable()   # over the line, set by Net
var asks := {}           # number -> what to do with the answer
var _stops := {}         # name or tile -> the stand-in
var _next_ask := 1
var _fair := {}
var _told := []


func _init(g: Node) -> void:
	game = g
	world = g.world
	economy = g.economy
	for o: Dictionary in _neutrals():
		post(o["name"])


static func rule(key: String, first: Variant, of := "trade") -> Variant:
	return _rules.get_value(of, key, first)


# --- places ----------------------------------------------------------------------------

## Whether a stop is a place of others.
static func is_market(b: Dictionary) -> bool:
	return b.has("market")


## Every place a ship can call at to trade: the posts of the neutrals, and the other player's harbours.
func places() -> Array:
	var out := []
	for o: Dictionary in _neutrals():
		var s := stop(o["name"])
		if s and _rules.has_section(o["name"].to_lower()):
			out.append(s)
	if world.trading:
		for b: Dictionary in world.foreign:
			if b["type"] == "warehouse" and world.owner(b["island"]) == "rival":
				out.append(stop(b["tiles"][0]))
	return out


## The stand-in for a place: of a post by its name, of a harbour by its first tile. {} if there is none.
func stop(key: Variant) -> Dictionary:
	if _stops.has(key):
		if key is Vector2i and world.occupant.get(key, {}).has("foreign"):  # it may have been turned or built anew
			_stops[key]["tiles"] = world.occupant[key]["tiles"]
			_stops[key]["rot"] = world.occupant[key].get("rot", 0)
		return _stops[key]
	var s := {}
	if key is String:
		for o: Dictionary in _neutrals():
			if o["name"] == key:
				var berth := _berth(o)
				if berth != Vector2i.MAX:
					s = {"market": key, "type": "warehouse", "tiles": [Tile.from_plane(o["center"])], "island": -1, "berth": berth}
	elif key is Vector2i:
		var b: Dictionary = world.occupant.get(key, {})
		s = {"market": key, "type": "warehouse", "tiles": b.get("tiles", [key]), "rot": b.get("rot", 0), "island": world.island.get(key, -1)}
	if s:
		_stops[key] = s
	return s


## The outposts that trade, and not the rocks soldiers can take (World.SITES).
func _neutrals() -> Array:
	return world.posts.filter(func(o: Dictionary) -> bool: return not o.has("kind"))


## The water beside the pier of an outpost.
func _berth(o: Dictionary) -> Vector2i:
	var end: Rect2 = load("res://scripts/models/grown/%s.gd" % o["model"]).BUILT[-1]
	var at := Tile.from_plane(o["center"] + Vector2(end.end.x + 1.8, end.end.y - 1.0))
	for d in 6:
		for h in Tile.within(at, d):
			if game.sea.has(h) and game.sea.is_free(Tile.to_plane(h)):
				return h
	return Vector2i.MAX


## Whether the place is still there.
func stands(b: Dictionary) -> bool:
	if b["market"] is String:
		return _stops.has(b["market"])
	var there: Dictionary = world.occupant.get(b["market"], {})
	return there.has("foreign") and there["type"] == "warehouse"


## Why nobody trades there now, "" if they do.
func shut(b: Dictionary) -> String:
	if b["market"] is String:
		return ""
	if world.war:
		return "You are at war with %s" % world.rival
	if not Net.on():
		return "%s is away" % world.rival
	if not world.trading:
		return "No trade with %s yet" % world.rival
	return ""


func name_of(b: Dictionary) -> String:
	return b["market"] if b["market"] is String else "%s (%s)" % [world.islands[b["island"]]["name"], world.rival]


## A stop as SaveGame.pack wrote it.
func unpacked(v: Variant) -> Dictionary:
	return stop(v if v is String else Vector2i(int(v[0]), int(v[1])))


# --- what things are worth ----------------------------------------------------------------

## A fair price for one: twice what its makers and those of all that goes into it cost in upkeep.
func fair(g: String) -> int:
	if not _fair.has(g):
		_fair[g] = maxi(1, roundi(_making(g, 0) * float(rule("fair", 2.0))))
	return _fair[g]


func _making(g: String, deep: int) -> float:
	for id: String in world.types:
		var p: Dictionary = world.types[id].get("produce", {})
		if p.is_empty() or not p["out"].has(g) or deep > 8:
			continue
		var sum := float(world.types[id].get("upkeep", 0.0)) * float(p["cycle"]) / 60.0
		for from: String in p.get("in", {}):
			sum += _making(from, deep + 1) * float(p["in"][from])
		return sum / float(p["out"][g])
	return 1.0


# --- the neutrals ------------------------------------------------------------------------

## What a post has and has bought: {stock, got: good -> how much, credit: who -> gold traded, hire: seconds until soldiers
## can be hired again}.
func post(name_: String) -> Dictionary:
	var all: Dictionary = world.market.get_or_add("posts", {})
	if not all.has(name_):
		var p := {"stock": {}, "got": {}, "credit": {}, "hire": 0.0}
		for g: String in _sells(name_):
			p["stock"][g] = float(_room(name_))
		all[name_] = p
	return all[name_]


func _sells(name_: String) -> Dictionary:  # good -> how many come in a minute
	return rule("sells", {}, name_.to_lower())


func _buys(name_: String) -> Array:
	return rule("buys", [], name_.to_lower())


func _room(name_: String) -> int:
	return int(rule("room", 40, name_.to_lower()))


func me() -> String:
	return "guest" if is_instance_valid(Net.here) and Net.on() and not Net.here.is_host else "host"


## Gold traded with a post so far, and whether that has made friends.
func credit(name_: String, who := me()) -> float:
	return float(post(name_)["credit"].get(who, 0.0))


func friends(name_: String, who := me()) -> bool:
	return credit(name_, who) >= float(rule("friends", 12000, name_.to_lower()))


## What n of a good cost at a post, or bring there. The price moves with every one of them.
func _post_price(name_: String, g: String, n: float, buying: bool, who: String) -> float:
	var p := post(name_)
	var room := float(_room(name_))
	var kind := 0.9 if buying else 1.1
	if not friends(name_, who):
		kind = 1.0
	if buying:
		var sold := 1.0 - (float(p["stock"].get(g, 0.0)) - n * 0.5) / room  # half way through, on average
		return fair(g) * n * float(rule("charges", 1.4)) * (1.0 + HALF * clampf(sold, 0.0, 1.0)) * kind
	var full := (float(p["got"].get(g, 0.0)) + n * 0.5) / room
	return fair(g) * n * float(rule("pays", 0.6)) * (1.0 - HALF * clampf(full, 0.0, 1.0)) * kind


## Whether this computer keeps the store of the neutrals: the host's does.
func _keeps_posts() -> bool:
	return me() == "host"


## Once a second.
func tick(dt: float) -> void:
	if _keeps_posts():
		for o: Dictionary in _neutrals():
			var name_: String = o["name"]
			var p := post(name_)
			var room := float(_room(name_))
			for g: String in _sells(name_):
				p["stock"][g] = minf(room, float(p["stock"].get(g, room)) + float(_sells(name_)[g]) * dt / 60.0)
			for g: String in p["got"].keys():
				p["got"][g] = maxf(0.0, float(p["got"][g]) - float(rule("uses", 3.0, name_.to_lower())) * dt / 60.0)
			p["hire"] = maxf(0.0, float(p["hire"]) - dt)
	for s: Ship in game.fleet.own_ships():  # a place was gone for a while, or the line was cut: on with it
		if game.fleet.on_route(s) and s.path.is_empty() and s.wait <= 0.0 and not s.fighting:
			game.fleet._sail(s)
	if tell.is_valid():
		var now := [_my_boards(), world.market["posts"] if _keeps_posts() else {}]
		if now != _told:
			_told = now.duplicate(true)
			tell.call(["board", now[0], now[1]])


## The other player's boards, and the neutrals' stores if he keeps them.
func hear(boards: Dictionary, posts: Dictionary) -> void:
	theirs = boards
	if not _keeps_posts():
		for name_: String in posts:
			world.market["posts"][name_] = posts[name_]


func forget() -> void:
	theirs = {}
	tell = Callable()
	_told = []
	var open := asks.values()
	asks = {}
	for act: Callable in open:  # the deal didn't happen
		act.call({})


# --- the boards of the players --------------------------------------------------------------

## What the player offers on an island: good -> {"above": sell what is over that, -1: don't; "until": buy until there is so
## much, 0: don't; "price": percent of the fair one}.
func board(i: int) -> Dictionary:
	return world.market.get_or_add("boards", {}).get_or_add(i, {})


func offer(i: int, g: String) -> Dictionary:
	return board(i).get(g, {"above": -1, "until": 0, "price": 100})


func set_offer(i: int, g: String, what: String, n: int) -> void:
	var o := offer(i, g).duplicate()
	o[what] = n
	var cap: int = economy.capacity(i)
	o["above"] = clampi(o["above"], -1, cap)
	o["until"] = clampi(o["until"], 0, cap)
	o["price"] = clampi(o["price"], 50, 200)
	if o["above"] >= 0 and o["until"] > o["above"]:  # never buys what it would sell again at once
		if what == "until":
			o["above"] = o["until"]
		else:
			o["until"] = o["above"]
	if o["above"] < 0 and o["until"] <= 0:
		board(i).erase(g)
	else:
		board(i)[g] = o


## [what one costs, how much is left to sell, how much is still wanted] of a good on an island of ours.
func _offered(i: int, g: String) -> Array:
	var o := offer(i, g)
	var have: float = economy.isle(i).stock.get(g, 0.0)
	return [maxi(1, roundi(fair(g) * o["price"] / 100.0)), maxf(0.0, floorf(have - o["above"])) if o["above"] >= 0 else 0.0, maxf(0.0, floorf(o["until"] - have))]


func _my_boards() -> Dictionary:
	var out := {}
	for i: int in world.market.get("boards", {}):
		if not world.is_mine(i):
			continue
		var one := {"sells": {}, "buys": {}}
		for g: String in board(i):
			var now := _offered(i, g)
			if offer(i, g)["above"] >= 0:
				one["sells"][g] = [int(now[1]), now[0]]
			if offer(i, g)["until"] > 0:
				one["buys"][g] = [int(now[2]), now[0]]
		out[i] = one
	return out


## What a place sells and buys now: {"sells": {good: [how much is left, the price of the next one]}, "buys": {good: [how
## much it still wants, what it pays]}}.
func shown(b: Dictionary) -> Dictionary:
	if b["market"] is Vector2i:
		return theirs.get(b["island"], {"sells": {}, "buys": {}})
	var name_: String = b["market"]
	var p := post(name_)
	var out := {"sells": {}, "buys": {}}
	for g: String in _sells(name_):
		out["sells"][g] = [int(p["stock"].get(g, 0.0)), roundi(_post_price(name_, g, 1.0, true, me()))]
	for g: String in _buys(name_):
		out["buys"][g] = [int(ceilf(_room(name_) - float(p["got"].get(g, 0.0)))), roundi(_post_price(name_, g, 1.0, false, me()))]
	return out


## What n of a good would cost at a place or bring there now, as far as it has or wants so much.
func quote(b: Dictionary, g: String, n: float, buying: bool) -> int:
	var row: Array = shown(b)["sells" if buying else "buys"].get(g, [0, 0])
	n = minf(n, float(row[0]))
	if n <= 0.0 or economy.sandbox:
		return 0
	return roundi(_post_price(b["market"], g, n, buying, me())) if b["market"] is String else roundi(n * row[1])


# --- a visit -------------------------------------------------------------------------------

## A ship lies at a place of others: first it sells, then it buys what still fits, as the plan of this stop says.
func visit(s: Ship, k: int) -> void:
	var at: Dictionary = s.stops[k]
	for g: String in s.stuck.keys():
		if s.stuck[g] == k:
			s.stuck.erase(g)
	if shut(at):
		s.wait = Ship.LOAD_TIME
		return
	var plan: Dictionary = s.plans[k]
	var sell := {}
	for g: String in plan["ashore"]:
		var n: float = s.cargo.get(g, 0.0)
		if plan["ashore"][g] != Ship.ALL:
			n = minf(n, plan["ashore"][g])
		if n > 0.0:
			sell[g] = n
	s.wait = INF  # until all is settled
	s.earned = 0
	_ask(at["market"], "sell", sell, func(done: Dictionary) -> void:
		var gold := 0
		for g: String in done:
			gold += int(done[g][1])
		economy.gold += gold
		if not is_instance_valid(s) or s.hp <= 0.0:
			return
		s.earned += gold
		for g: String in sell:
			var n: float = done.get(g, [0.0, 0])[0]
			s.unload(g, n)
			if n < sell[g] - 0.5:
				s.stuck[g] = k
		_buy(s, k, at, plan))


func _buy(s: Ship, k: int, at: Dictionary, plan: Dictionary) -> void:
	var want := {}
	var free := s.cargo.duplicate()
	if k < s.plans.size() and is_same(s.plans[k], plan):
		var full: Dictionary = s.forecast()[k]["leave"]
		for g: String in plan["aboard"]:
			var n := floorf(minf(minf(plan["aboard"][g], full.get(g, 0.0) - s.cargo.get(g, 0.0)), Ship.room_in(free, g, s.slots() - s.troop_slots())))
			if n >= 1.0:
				want[g] = n
				free[g] = free.get(g, 0.0) + n
	_ask(at["market"], "buy", want, func(done: Dictionary) -> void:
		var gold := 0
		for g: String in done:
			gold += int(done[g][1])
		economy.gold -= gold
		if not is_instance_valid(s) or s.hp <= 0.0:
			return
		s.earned -= gold
		for g: String in done:
			s.load(g, done[g][0])
		s.wait = Ship.LOAD_TIME if s.goto == Vector2.INF else 0.0)


## Asks whoever owns the place; `act` gets good -> [how much, gold]. Nothing wanted: nobody is asked.
func _ask(place: Variant, kind: String, what: Dictionary, act: Callable) -> void:
	if what.is_empty():
		act.call({})
	elif place is String and _keeps_posts():
		act.call(settle(place, kind, what, economy.gold, me()))
	elif tell.is_valid():
		asks[_next_ask] = act
		tell.call(["deal", _next_ask, place, kind, what, economy.gold])
		_next_ask += 1
	else:
		act.call({})


func answered(n: int, done: Dictionary) -> void:
	if asks.has(n):
		var act: Callable = asks[n]
		asks.erase(n)
		act.call(done)


## The deal at a place this computer looks after. kind: what the visitor does, "sell", "buy" or "hire"; purse: the gold he has.
func settle(place: Variant, kind: String, what: Dictionary, purse: float, who: String) -> Dictionary:
	if kind == "hire":
		return _settle_hire(place, purse, who)
	var out := {}
	var harbour: Dictionary = {} if place is String else world.occupant.get(place, {})
	if place is Vector2i and (harbour.get("type") != "warehouse" or not world.is_mine(harbour["island"]) or world.war or not world.trading):
		return out
	for g: String in what:
		var n := maxf(0.0, float(what[g]))
		var one := 0
		if place is String:
			var p := post(place)
			if kind == "buy":
				n = minf(n, floorf(p["stock"].get(g, 0.0))) if _sells(place).has(g) else 0.0
			else:
				n = minf(n, _room(place) - float(p["got"].get(g, 0.0))) if g in _buys(place) else 0.0
		else:
			var now := _offered(harbour["island"], g)
			one = now[0]
			n = minf(n, now[1] if kind == "buy" else now[2])
		var pays := purse if kind == "buy" else INF if place is String else maxf(0.0, economy.gold)  # whoever pays must have it
		var gold := 0
		while n > 0.0:
			gold = 0 if economy.sandbox else roundi(_post_price(place, g, n, kind == "buy", who)) if place is String else roundi(n * one)
			if gold <= pays:
				break
			n = floorf(minf(n - 1.0, n * pays / gold + 1.0)) if pays > 0.0 else 0.0
		if n <= 0.0:
			continue
		out[g] = [n, gold]
		if place is String:
			var p := post(place)
			if kind == "buy":
				p["stock"][g] -= n
				purse -= gold
			else:
				p["got"][g] = p["got"].get(g, 0.0) + n
			p["credit"][who] = credit(place, who) + gold
		else:
			var stock := economy.isle(harbour["island"]).stock
			stock[g] = stock.get(g, 0.0) + (-n if kind == "buy" else n)
			economy.gold += gold if kind == "buy" else -gold
			if kind == "buy":
				purse -= gold
	return out


# --- soldiers for hire ------------------------------------------------------------------------

## The post whose pier a ship lies at, "" if none.
func post_at(s: Ship) -> String:
	if s.path.is_empty() or s.wait > 0.0:
		for o: Dictionary in _neutrals():
			var b := stop(o["name"])
			if b and s.plane_pos().distance_to(Tile.to_plane(b["berth"])) < HIRE_REACH:
				return o["name"]
	return ""


func hire_kind(name_: String) -> String:
	return rule("soldiers", "", name_.to_lower())


func hire_price(name_: String) -> int:
	return 0 if economy.sandbox else int(rule("soldiers_gold", 5000, name_.to_lower()))


func hire_problem(s: Ship, name_: String) -> String:
	if not economy.sandbox and not friends(name_):
		return "%s sends its men only with friends: trade for %s gold more" % [name_, UiTheme.thousands(ceili(float(rule("friends", 12000, name_.to_lower())) - credit(name_)))]
	if float(post(name_)["hire"]) > 0.0:
		return "The next are ready in %s" % UiTheme.clock(post(name_)["hire"])
	if s.slots() - s.used_slots() < 1:
		return "They need an empty slot in the hold"
	if economy.gold < hire_price(name_):
		return "Not enough gold"
	return ""


## A squad comes aboard.
func hire(s: Ship, name_: String) -> void:
	if hire_problem(s, name_) or s.has_meta("hiring"):
		return
	s.set_meta("hiring", true)
	_ask(name_, "hire", {hire_kind(name_): 1.0}, func(done: Dictionary) -> void:
		if is_instance_valid(s):
			s.remove_meta("hiring")
		for kind: String in done:
			economy.gold -= int(done[kind][1])
			if not is_instance_valid(s) or s.hp <= 0.0:
				continue
			var q: Squad = game._make_squad(kind, s.plane_pos(), "player")
			q.home = world.second if me() == "guest" else world.home
			if s.slots() - s.used_slots() >= 1:
				q.aboard = s
				q.visible = false
				s.troops.append(q)
			game.message = "%s come aboard the %s" % [q.title, s.title]
		if done.is_empty():
			game.message = "They stay at home this time"
		game.hud.update_info()
		game.hud.update_stats()
		game.hud.update_details())


func _settle_hire(place: Variant, purse: float, who: String) -> Dictionary:
	var kind := hire_kind(place) if place is String else ""
	if kind.is_empty() or float(post(place)["hire"]) > 0.0 or purse < hire_price(place) or not (economy.sandbox or friends(place, who)):
		return {}
	post(place)["hire"] = float(rule("soldiers_every", 600, place.to_lower()))
	return {kind: [1.0, hire_price(place)]}
