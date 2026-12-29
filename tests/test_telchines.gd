extends SceneTree
## Run: python tests/run.py telchines   (exit code = number of failures)
## The Telchines (scripts/telchines.gd): their ships rob trading ships and nothing else, their lair can be stormed and is
## manned again later, and the player chooses how strong they are. What two players see of them is in test_multiplayer.gd.

const Telchines := preload("res://scripts/telchines.gd")
const MAP := {"seed": 11, "size": 1, "island_size": 1, "fertile": 1, "variety": 1, "shape": 0}

var failures := 0
var g: Node
var t: Telchines
var mid: Vector2      # of their rock
var worst := 0        # the longest a second of theirs took, in microseconds


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	World.next = {"map": MAP, "sandbox": false}
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	while not g.is_processing():
		await process_frame
	g.set_process(false)
	t = g.telchines
	mid = t.lair()["center"]
	seed(7)
	_strengths()
	_chosen()
	_picked()
	_roaming()
	_robbing()
	_fights()
	_storm()
	_fetching()
	_back()
	_sent_away()
	_saves()
	print("tests: %d failure(s)" % failures)
	quit(failures)


## So many seconds of the game, as main.gd counts them. `each`: asked after every one.
func secs(n: int, each := Callable()) -> void:
	for k in n:
		for i in 8:
			for s: Ship in g.fleet.ships.duplicate():
				s._process(0.125)
			for s: Squad in g.army.squads.duplicate():
				s._process(0.125)
		g.fights.tick(1.0)
		g.army.tick(1.0)
		var from := Time.get_ticks_usec()
		t.tick(1.0)
		worst = maxi(worst, Time.get_ticks_usec() - from)
		g.places.tick(1.0)
		if each.is_valid():
			each.call()


## A new game with the Telchines this strong, from its first second.
func fresh(level: int, sandbox := false) -> void:
	g.new_game(sandbox, g.world.map, -1, level)
	g.economy.reached = 3
	secs(1)


func at_sea(from: Vector2, far: float) -> Vector2:
	for k in 64:
		var p := from + Vector2.from_angle(k * 0.7) * far
		if t._inside(p) == p and g.sea._open_run(from, p) and t._is_open(p):
			return p
	return from


## Open sea far from everything.
func wide() -> Vector2:
	for k in 500:
		var p := t._somewhere()
		if t._is_open(p) and p.distance_to(mid) > 80.0 and t._from_harbours(p) > 60.0 and at_sea(p, 30.0) != p:
			return p
	return Vector2.INF


func put(s: Ship, p: Vector2) -> Ship:
	s.position = Vector3(p.x, 0, p.y)
	s.path = PackedVector2Array()
	return s


func squad(kind: String, p: Vector2) -> Squad:
	return g._make_squad(kind, p, "player")


func harbour(i: int) -> Dictionary:
	var w: World = g.world
	for h: Vector2i in Tile.within(Tile.from_plane(w.harbours[i]), 40):
		if w.island.get(h, -1) == i and w.check("warehouse", h, 0).is_empty() and g.sea.has_dock({"tiles": w.footprint("warehouse", h, 0)}):
			var b := w.place("warehouse", h, 0)
			g._add_view(b)
			w.claim_island(i)
			return b
	return {}


## Breaks the walls and beats the guards with soldiers who can't lose.
func storm() -> Squad:
	var s := squad("hoplites", mid + Vector2(1.6, 5.0))
	t.hurt(1e6, "player")
	for k in 300:
		s.hp = s.max_hp()
		secs(1)
		if not t.alive():
			break
	return s


# --- the numbers of each strength --------------------------------------------------------------------

func _strengths() -> void:
	check(g.economy.telchines == 2 and Telchines.usual(true) == 0, "Normal unless one says so, none in Sandbox")
	for level in 4:
		fresh(level)
		var name: String = Telchines.LEVELS[level]
		check(t.alive() == (level > 0) and t.stands() == (level > 0), "%s: a lair or none" % name)
		check(t.guards().size() == [0, 1, 2, 3][level], "%s: %d squads of guards" % [name, t.guards().size()])
		secs(6)
		check(t.ours().size() == [0, 1, 2, 3][level], "%s: %d ships on a medium map" % [name, t.ours().size()])
		if level == 0:
			check(t.about()[0].contains("cold") and t.about()[1] == "It is deserted.", "the card says it is deserted: %s" % [t.about()])
			check(not (g.places._shown[t.lair()["name"]].get_node("Flame") as Node3D).visible, "without a fire")
			continue
		var might: float = [0.7, 1.0, 1.4][level - 1]
		check(t.state()["walls"] == [600, 900, 1300][level - 1], "%s: walls %s" % [name, t.state()["walls"]])
		for s: Ship in t.ours():
			check(is_equal_approx(s.hp, 90.0 * might) and s.level == level and s.might == might, "%s: a ship with %s" % [name, s.hp])
		for s: Squad in t.guards():
			check(is_equal_approx(s.hp, 8 * 28 * might) and s.alive() == 8 and s.order == "hold", "%s: guards with %s" % [name, s.hp])
		for size in 3:
			g.world.map["size"] = size
			check(t.most() == [[1, 1, 2], [1, 2, 3], [2, 3, 4]][size][level - 1], "%s, size %d: %d ships" % [name, size, t.most()])
		g.world.map["size"] = 1
		check((g.places._shown[t.lair()["name"]].get_node("Flame") as Node3D).visible, "its green fire burns")
	check(t.ours().any(func(s: Ship) -> bool: return s.bare) and t.ours().any(func(s: Ship) -> bool: return not s.bare), "some without a sail, some with one")


## The choice in a running game, and when the ships come out.
func _chosen() -> void:
	fresh(2)
	g.new_game(false, g.world.map, -1, 2)
	secs(20)
	check(t.alive() and t.ours().is_empty(), "no ships before the first Spartiates")
	t.their_reached = 3
	secs(1)
	check(t.ours().size() == 1, "one of the two players is enough")
	t.their_reached = 1
	fresh(0, true)
	secs(5)
	check(t.ours().is_empty(), "none in Sandbox")
	t.choose(1)
	check(g.message.contains("2:00"), "they are announced: %s" % g.message)
	secs(118)
	check(not t.alive(), "not yet")
	g.economy.reached = 1
	secs(4)
	check(t.alive() and t.ours().size() == 1 and int(t.state()["level"]) == 1, "there, and at sea at once in Sandbox")
	t.choose(3)
	secs(4)
	check(t.ours().size() == 3 and t.ours()[-1].level == 3 and t.ours()[0].level == 1, "new ships are stronger at once: %s" % [t.ours().map(func(s: Ship) -> int: return s.level)])
	check(int(t.state()["level"]) == 1 and t.guards().size() == 1 and t.full() == 600.0, "the lair only when they return")
	t.choose(1)
	t.ours()[0].hp = 0.0
	secs(400)
	check(t.ours().size() == 2, "too many: those that are sunk don't come back: %d" % t.ours().size())


## The rows on the setup page and in the menu.
func _picked() -> void:
	fresh(2)
	var menu: Control = g.hud.menu
	var at := func(root_: Node, name: String) -> Button:
		for b: Button in root_.find_children("*", "Button", true, false):
			if b.text == name and not b.is_queued_for_deletion():
				return b
		return null
	menu.open("new")
	var setup: Control = menu._steps
	setup.choice.merge({"which": "now", "sandbox": false, "telchines": -1}, true)
	setup.go_to(3)
	check(at.call(setup, "Strong") != null and not at.call(setup, "None").button_pressed and setup.picked()["telchines"] == 2, "Normal is picked at first")
	setup.choice["sandbox"] = true
	setup.go_to(3)
	check(at.call(setup, "None").button_pressed and not at.call(setup, "Strong").disabled and setup.picked()["telchines"] == 0, "None in Sandbox, but one may have them")
	setup.choice["telchines"] = 3
	check(setup.picked()["telchines"] == 3, "as strong as one likes")
	setup.choice["which"] = "first"
	setup.go_to(3)
	check(at.call(setup, "Strong").disabled, "the first eight islands have no lair")
	setup.choice.merge({"which": "new", "sandbox": false, "telchines": -1}, true)
	setup.leave()
	menu.open()
	var strong: Button = at.call(menu._body, "Strong")
	check(strong != null and at.call(menu._body, "Normal").button_pressed, "the menu shows how strong they are")
	if strong:
		strong.pressed.emit()
	check(g.economy.telchines == 3, "and changes it")
	menu.close()


# --- at sea ---------------------------------------------------------------------------------------------

func _roaming() -> void:
	fresh(3)
	var a := harbour(0)
	var b := harbour(range(1, g.world.islands.size()).filter(func(i: int) -> bool: return g.world.region(i) == "west" and g.world.owner(i) == "")[0])
	g.economy.sandbox = true
	for g_: String in ["wood", "fish"]:
		g.economy.isle(a["island"]).stock[g_] = 1e6
	for k in 3:
		var s: Ship = g.fleet._spawn_ship(g.sea.dock(a if k % 2 else b))
		s.stops = [a, b]
		s.set_aboard(0, "wood", 80)
		s.set_aboard(0, "fish", 30)
		g.fleet._sail(s)
	var near := [INF, 0.0, 0]  # the closest they came to a harbour, how far they got about, robberies
	var last := {}
	worst = 0
	secs(1500, func() -> void:
		for s: Ship in t.ours():
			near[0] = minf(near[0], t._from_harbours(s.plane_pos()))
			near[1] += s.plane_pos().distance_to(last.get(s, s.plane_pos()))
			last[s] = s.plane_pos()
			check(g.sea.is_sea(s.plane_pos()), "on the sea")
		if g.message.contains("robbed"):
			near[2] += 1
			g.message = ""
		for s: Squad in g.army.squads:
			check(s.side != "pirates" or (s.lair and g.world.ground(Tile.from_plane(s.plane_pos())) == t.ground()), "a landing at %s" % s.plane_pos())
		for s: Ship in g.fleet.own_ships():
			s.wait = minf(s.wait, 2.0)
			if s.wait <= 0.0 and s.path.is_empty():
				g.fleet._on_ship_departed(s))
	check(near[0] >= Telchines.keep_off(), "they keep out of harbours: %.1f" % near[0])
	check(near[1] / 1500.0 / 3.0 > 3.0, "always on the move: %.1f a second" % (near[1] / 1500.0 / 3.0))
	check(near[2] >= 2, "now and then they catch somebody: %d times" % near[2])
	check(g.fleet.own_ships().size() == 3 and g.fleet.own_ships().all(func(s: Ship) -> bool: return s.hp == 100.0), "and sink nobody")
	check(worst < 25000, "no second of theirs takes long: %.1f ms" % (worst / 1000.0))
	print("in 25 minutes: %d robberies, nearest to a harbour %.1f, longest second %.1f ms" % [near[2], near[0], worst / 1000.0])


func _robbing() -> void:
	fresh(2)
	harbour(0)
	secs(3)
	var p := wide()
	while t.ours().size() > 1:
		g.fleet.ships.erase(t.ours()[-1])
	t.state()["ships"].resize(1)
	var foe: Ship = put(t.ours()[0], p)
	var s: Ship = put(g.fleet._spawn_ship(Tile.from_plane(p)), at_sea(p, 12.0))
	s.goto = at_sea(p, 60.0)
	s.path = PackedVector2Array([s.goto])
	secs(5)
	check(not foe.hunts and foe.path != s.path, "an empty ship is left alone")
	s.cargo = {"wine": 12.0, "olives": 35.0}
	put(s, at_sea(p, 12.0)).path = PackedVector2Array([s.goto])
	put(foe, s.plane_pos() + (s.goto - s.plane_pos()).normalized() * 9.0)  # in its way
	secs(3)
	check(is_equal_approx(s.carried(), 27.0) and s.cargo["olives"] == 15.0, "20 goods are gone, of what it had most: %s" % s.cargo)
	check(s.spared > 290.0 and s.hp == 100.0 and s.goto != Vector2.INF and not s.path.is_empty(), "it sails on: %s, %s" % [s.spared, s.path])
	check(g.message.contains(s.title) and g.message.contains("20 olives") and g.news_from[1] != Vector2.INF, "the player is told: %s" % g.message)
	check(g.hud._hint_news.text.contains("click") and g.hud._hint_news.mouse_filter == Control.MOUSE_FILTER_STOP, "and can go there")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	g.hud._hint_news.gui_input.emit(click)
	check(Vector2(g.rig.position.x, g.rig.position.z).distance_to(g.news_from[1]) < 3.0, "with a click")
	check(t.state()["stolen"]["player"] == {"olives": 20.0}, "they keep count: %s" % t.state()["stolen"])
	for k in 280:
		put(foe, s.plane_pos() + Vector2(4, 0))
		t.tick(1.0)
	check(is_equal_approx(s.carried(), 27.0) and not foe.hunts, "five minutes it is left alone")
	for k in 30:
		put(foe, s.plane_pos() + Vector2(3, 0))
		t.tick(1.0)
	check(is_equal_approx(s.carried(), 7.0), "then no longer: %s" % s.cargo)
	# in a harbour nobody is robbed
	s.spared = 0.0
	s.cargo = {"wine": 40.0}
	put(s, t._harbours[0].position + Vector2(0, -6.0))
	put(foe, s.plane_pos() + Vector2(4, 0))
	t.tick(1.0)
	check(s.carried() == 40.0, "near a harbour it is safe")


func _fights() -> void:
	fresh(2)
	secs(3)
	var p := wide()
	var foe: Ship = put(t.ours()[0], p)
	foe.hp = 20.0
	var war: Ship = put(g.fleet._spawn_ship(Tile.from_plane(p), "warship"), at_sea(p, 6.0))
	war.goto = war.plane_pos()
	g.fights.tick(1.0)
	check(war.fighting, "a warship goes for them")
	var gold: float = g.economy.gold
	g.fights.tick(1.0)
	g.fights.tick(1.0)
	check(war.hp < war.full(), "they fight back: %s" % war.hp)
	for k in 10:
		g.fights.tick(1.0)
	check(not is_instance_valid(foe) or not g.fleet.ships.has(foe), "it is sunk")
	check(g.economy.gold == gold + 150.0 and g.message.contains("150"), "for a bounty: %s" % g.message)
	put(war, g.sea.free_spot(g.world.harbours[0]))
	secs(290)
	check(t.ours().size() == 1, "one less for a while")
	secs(15)
	check(t.ours().size() == 2, "after five minutes another one comes")
	# struck last by the other player: it is his
	var won := []
	var to := func(n: int) -> void: won.append(n)
	g.fights.bounty.connect(to)
	t.ours()[0].struck_by = "rival"
	t.ours()[0].hp = 0.0
	gold = g.economy.gold
	g.fights.tick(1.0)
	check(won == [150] and g.economy.gold == gold, "the bounty is whoever's struck last")
	g.fights.bounty.disconnect(to)


# --- the lair -----------------------------------------------------------------------------------------------

func _storm() -> void:
	fresh(2)
	var w: World = g.world
	var gate: Array = t.gate()
	check(gate.size() == 1 and t.court().size() >= 4, "a gate and a court: %s, %s" % [gate, t.court().size()])
	var beach := mid + Vector2(1.6, 5.0)
	check(w.march_route(beach, Tile.to_plane(t.court()[0])).is_empty() and not w.march_route(beach, Tile.to_plane(t.court()[0]), true).is_empty(), "nobody gets in but themselves")
	var s := squad("hoplites", beach)
	secs(20)
	check(s.target is Dictionary and s.target["type"] == "lair" and s.fighting, "soldiers go for the walls by themselves: %s" % [s.target])
	check(t.state()["walls"] < 900.0 and t.state()["walls"] > 700.0, "slowly: %s" % t.state()["walls"])
	check(s.hp < s.max_hp() and t.guards().size() == 2 and t.guards().all(func(o: Squad) -> bool: return o.hp == o.max_hp()), "archers shoot, the guards wait behind")
	g.selected_squads.assign([s])
	g.order_squads(Vector3(mid.x, 0, mid.y))
	check(g.message == "Storm the lair!" and s.target is Dictionary, "a click on it says the same: %s" % g.message)
	g.fleet._draw_ship_marks()
	g.hud.update_details()
	g.army._drop(s)
	var hurt: float = t.state()["walls"]
	secs(5)
	check(t.state()["walls"] == hurt, "not mended at once")
	secs(20)
	check(t.state()["walls"] > hurt, "but when all is quiet")
	# a warship does it too, and is shot at; a trading ship is not
	var war: Ship = g.fleet._spawn_ship(Tile.from_plane(t.beach()), "warship")
	var trade: Ship = g.fleet._spawn_ship(Tile.from_plane(t.beach()))
	hurt = t.state()["walls"]
	put(trade, t.beach())
	put(war, t.beach())
	secs(3)
	check(war.hp == war.full(), "no arrows at a ship that only lies there")
	g.fleet.order_ship(war, Vector3(mid.x, 0, mid.y))
	check(war.assault.get("type") == "lair", "sent there it attacks")
	secs(20)
	check(t.state()["walls"] < hurt and war.hp < war.full() and trade.hp == trade.full(), "its ram breaks them, and they shoot back: %s, %s" % [t.state()["walls"], war.hp])
	war.hp = war.full()
	t.state()["walls"] = 5.0
	secs(3)
	check(not t.stands() and t.alive() and g.message.contains("go in"), "broken: %s" % g.message)
	check(not w.march_route(beach, Tile.to_plane(t.court()[0])).is_empty(), "open")
	var forge: Node3D = g.places._shown[t.lair()["name"]]
	check(forge.get_node("Breach").visible and not forge.get_node("Gate").visible, "one sees the breach")
	check(war.assault.is_empty(), "it has done its part")
	check(t.about()[1].contains("broken") and t.about()[2].contains("open"), "the card says so: %s" % [t.about()])
	t.state()["stolen"] = {"player": {"wine": 25.0, "copper": 5.0}, "rival": {"fish": 9.0}}
	secs(4)
	var ship: Ship = t.ours()[0]
	s = squad("spartans", beach)
	for k in 200:
		s.hp = s.max_hp()
		secs(1)
		if not t.alive():
			break
	check(not t.alive() and t.guards().is_empty(), "the guards are beaten")
	check(t.ours().is_empty() and not g.fleet.ships.has(ship), "and all their ships are gone")
	check(t.loot() == {"copper": 19.0, "tools": 13.0, "bronze": 13.0, "wine": 25.0}, "40 goods and what they stole from us: %s" % t.loot())
	check(g.message.contains("beaten") and g.news_from[1] == mid, "news: %s" % g.message)
	check(g.places._shown[t.lair()["name"]].get_node("Loot").get_child_count() == 4, "it lies on the beach")
	var pile: Vector3 = g.places._shown[t.lair()["name"]].get_node("Loot").global_position
	check(g.places.loot_at(t.lair()).distance_to(pile) < 2.0, "its signs stand over it: %s, %s" % [g.places.loot_at(t.lair()), pile])
	check(t.about()[0].contains("cold") and t.about()[1].contains("return in") and t.about()[2].contains("25 wine"), "the card says when they return: %s" % [t.about()])
	secs(400)
	check(t.ours().is_empty(), "no ship of theirs is out")


func _fetching() -> void:
	var s: Ship = g.fleet.own_ships().filter(func(o: Ship) -> bool: return o.kind == "trade")[0]
	put(s, wide())
	s.cargo = {"wood": float(Ship.SLOT * 2)}  # room for one good
	s.path = PackedVector2Array()
	check(not t.reaches(s), "too far away")
	put(s, t.beach())
	s.goto = s.plane_pos()
	secs(5)
	check(s.carried() == Ship.SLOT * 2 and t.loot()["wine"] == 25.0, "a ship that just lies there takes nothing")
	g._select_none()
	g.fleet.selected_ship = s
	g._selection_changed()
	var b: Button = null
	for one: Button in g.hud.panel.find_children("*", "Button", true, false):
		if one.text.begins_with("Fetch the goods"):
			b = one
	check(b != null and not b.disabled, "there is a button for it")
	if b:
		b.pressed.emit()
	check(s.used_slots() == 3 and t.loot().size() == 3, "what fits is aboard: %s, %s left" % [s.cargo, t.loot()])
	s.cargo = {}
	put(s, at_sea(t.beach(), 20.0))
	g.fleet.order_ship(s, Vector3(mid.x, 0, mid.y))
	check(s.fetch, "sent there it is to fetch them")
	secs(20)
	check(t.loot().is_empty() and s.carried() > 20.0 and not s.fetch, "and does so by itself: %s" % s.cargo)
	secs(1)
	check(g.places._shown[t.lair()["name"]].get_node("Loot").get_child_count() == 0 or g.places._shown[t.lair()["name"]].get_node("Loot").get_meta("goods") == [], "nothing is left lying")
	check(t.about()[2] == "", "nor on the card")


func _back() -> void:
	var st := t.state()
	st["loot"] = {"tools": 4.0}
	st["back"] = 122.0
	var s := squad("hoplites", Tile.to_plane(t.court()[0]))
	g.message = ""
	secs(3)
	check(g.message.contains("return in") and g.message.contains("beach"), "a warning two minutes before: %s" % g.message)
	secs(115)
	check(not t.alive() and not t.loot().is_empty(), "not yet")
	var said := []  # all their news: they may rob a ship off the beach in the same moment
	var hear := func(text: String, _at: Vector2) -> void: said.append(text)
	t.news.connect(hear)
	secs(5)
	t.news.disconnect(hear)
	check(t.alive() and t.stands() and said.any(func(text: String) -> bool: return text.contains("are back")), "they are back: %s" % [said])
	check(t.guards().size() == 3 and t.loot().is_empty(), "with one squad more, and the goods are theirs")
	check(s.plane_pos().y > mid.y + 2.4, "who stood in the court is outside: %s" % (s.plane_pos() - mid))
	g.army._drop(s)
	for k in 5:
		s = storm()
		g.army._drop(s)
		check(not t.alive() and st["back"] > 1700.0, "beaten again, for half an hour")
		st["back"] = 1.0
		secs(2)
	check(t.guards().size() == 5, "never more than three squads more: %d" % t.guards().size())


func _sent_away() -> void:
	secs(3)
	check(not t.ours().is_empty(), "ships are out")
	t.choose(0)
	check(t.ours().is_empty() and t.guards().is_empty() and not t.alive() and g.world.shut.is_empty(), "None sends all away")
	secs(3000)
	check(not t.alive() and t.ours().is_empty(), "for good")


# --- saves -----------------------------------------------------------------------------------------------------

func again() -> Dictionary:
	var path := "user://telchines.json"
	check(g.save_game(path) == "", "saved")
	SaveGame.wait_write()
	g.new_game(false, g.world.map, -1, 0)
	secs(1)
	g.load_game(path)
	return SaveGame.read(path)


func _saves() -> void:
	fresh(3)
	secs(4)
	var s: Ship = g.fleet._spawn_ship(Tile.from_plane(t.beach()))
	s.spared = 100.0
	t.hurt(300.0, "player")
	t.state()["stolen"]["player"] = {"wine": 3.0}
	t.ours()[0].hp = 50.0
	t.ours()[2].hp = 0.0
	g.fights.tick(1.0)
	t.tick(1.0)
	t.guards()[0].hp = 100.0
	s.fetch = true
	var at: Vector2 = t.ours()[0].plane_pos()
	var bare := t.ours().map(func(o: Ship) -> bool: return o.bare)
	again()
	check(g.economy.telchines == 3 and t.alive() and t.stands() and t.state()["walls"] == 1000.0, "the lair stands as it stood: %s" % t.state()["walls"])
	check(t.guards().size() == 3 and t.guards().any(func(o: Squad) -> bool: return o.hp == 100.0) and t.guards()[0].might == 1.4 and t.guards()[0].order == "hold", "with its guards")
	check(t.ours().size() == 2 and t.ours()[0].plane_pos().distance_to(at) < 0.1 and t.ours()[0].hp == 50.0 and t.ours()[0].level == 3 and t.ours().map(func(o: Ship) -> bool: return o.bare) == bare, "their ships are where they were")
	check(t.state()["stolen"]["player"] == {"wine": 3.0} and t.state()["due"] == [299.0], "and what they stole is known, and when the next ship comes: %s" % [t.state()["due"]])
	check(g.fleet.own_ships()[0].spared == 99.0 and g.fleet.own_ships()[0].fetch, "a robbed ship is still spared")
	check(not g.world.shut.is_empty(), "the gate is shut")
	secs(3)
	check(t.ours().size() == 2, "no more and no fewer")
	t.hurt(1e6, "player")
	again()
	check(t.alive() and not t.stands() and g.world.shut.is_empty() and t.guards()[0].order == "free", "broken walls stay broken")
	g.army._drop(storm())
	var lay := t.loot().duplicate()
	var left: float = t.state()["back"]
	again()
	check(not t.alive() and t.loot() == lay and is_equal_approx(t.state()["back"], left) and t.ours().is_empty() and t.guards().is_empty(), "beaten: the goods lie there, the time runs on: %s" % t.loot())
	secs(2)
	check(not t.alive() and t.state()["back"] == left - 2.0, "from where it was")
	# saves from before: with pirates or in peace, and one from today, where the lair was only a rock
	var d := again()
	for peace: bool in [false, true]:
		var old := d.duplicate(true)
		old.erase("telchines")
		old["peaceful"] = peace
		old["places"] = {"sites": {t.lair()["name"]: {"owner": "", "by": "", "bar": 0.0}}}
		old["squads"].append({"kind": "raiders", "side": "pirates", "hp": 90.0, "pos": [g.world.harbours[0].x, g.world.harbours[0].y], "home": 0, "title": "Pirate raiders"})
		g._take_up(old)
		secs(2)
		check(g.economy.telchines == (0 if peace else 2) and t.alive() != peace, "an old save %s: %d" % ["in peace" if peace else "with pirates", g.economy.telchines])
		check(g.army.squads.all(func(o: Squad) -> bool: return o.kind != "raiders"), "nobody is left of a raid")
