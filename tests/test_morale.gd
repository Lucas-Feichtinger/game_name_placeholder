extends SceneTree
## Run: godot --headless --path . --script res://tests/test_morale.gd   (exit code = number of failures)
## Morale: it comes from the people of the soldiers' home, makes them strike a little harder, and nobody runs.

const Rig := preload("res://scripts/rig.gd")

var failures := 0
var world: World
var army: Army
var stage := Node3D.new()
var mid := Vector2.ZERO
var ships: Array[Ship] = []
var said: Array[String] = []


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func squad(kind: String, x: float, y: float, order := "free") -> Squad:
	var s := Squad.make(kind, world, mid + Vector2(x, y))
	s.set_process(false)
	stage.add_child(s)
	army.add(s)
	s.turn_to(Vector2(0, 1) if s.side == "player" else Vector2(0, -1), true)
	s.order = order
	return s


func go(secs: float) -> void:
	for k in int(secs * 20.0):
		Rig.go_on(0.05)
		for s in army.squads.duplicate():
			s._process(0.05)
		if k % 20 == 19:
			army.tick(1.0)


func clear() -> void:
	for s in army.squads.duplicate():
		army._drop(s)


func one(s: Squad) -> Array[Squad]:
	return [s]


func _run() -> void:
	seed(5)
	Squad._rules.set_value("battle", "morale_buff", 0.15)  # its own number, whatever the rules sheet says
	root.add_child(stage)
	world = World.new()
	world.load_types()
	world.generate(42, 502, 135)
	var c := Tile.from_plane(world.islands[0]["center"])
	var spot := Vector2i.MAX
	for d in 60:
		for h in Tile.within(c, d):
			if spot == Vector2i.MAX and Tile.distance(h, c) == d and Tile.within(h, 7).all(func(n: Vector2i) -> bool: return world.island.get(n, -1) == 0 and world.terrain[n] in [World.T.GRASS, World.T.SAND] and not world.cliff(h, n)):
				spot = h
	mid = Tile.to_plane(spot)
	army = Army.new(world, Economy.new(world), Sea.new(world), ships)
	army.removed.connect(func(s: Squad) -> void: s.queue_free())
	army.news.connect(func(t: String) -> void: said.append(t))

	# where it comes from: nobody at home, nothing; people who lack something, some; people who have all, all of it
	var e := army.economy
	var a := squad("hoplites", 0, 0, "hold")
	go(1.0)
	check(a.morale == 0.0 and a.spirit() == 1.0, "with nobody living there it is 0: %.0f" % a.morale)
	var houses := []
	for h in Tile.within(spot + Vector2i(9, 0), 9):
		if houses.size() < 2 and world.check("house", h, 0).is_empty():
			houses.append(world.place("house", h, 0))
	check(houses.size() == 2, "room for two houses")
	for b: Dictionary in houses:
		b["residents"] = 5.0
	var goods := []
	for g: String in e.tiers[1]["needs"]:
		if not e.tiers[1]["needs"][g].get("service", false):
			goods.append(g)
	check(not goods.is_empty() and e.content(0) == 0.0, "they have nothing: %.2f" % e.content(0))
	e.isle(0).supply[1] = {goods[0]: 1.0}
	var some := e.content(0)
	check(some > 0.0 and some < 1.0, "one need met: %.2f" % some)
	for g: String in goods:
		e.isle(0).supply[1][g] = 1.0
	check(e.content(0) > some or goods.size() == 1, "all goods: %.2f" % e.content(0))
	some = e.content(0)
	houses[0]["residents"] = 0.0
	check(is_equal_approx(e.content(0), some), "an empty house doesn't count")
	check(e.content(1) == 0.0, "the people of one island are not those of another")
	go(6.0)
	check(is_equal_approx(a.morale, some * 100.0), "the squad has the morale of its home: %.0f" % a.morale)

	# what it does: they strike harder by up to so much; a wall's arrows and pirates get nothing from it
	var foe := squad("guards", 0, 6, "hold")
	var hits := []
	for m: float in [0.0, 50.0, 100.0]:
		a.morale = m
		foe.hp = foe.max_hp()
		army._hit(foe, 10.0, a)
		hits.append(foe.max_hp() - foe.hp)
	check(is_equal_approx(hits[2] / hits[0], 1.15) and is_equal_approx(hits[1] / hits[0], 1.075), "15 in 100 harder at the most: %s" % [hits])
	check(foe.morale == 0.0 and foe.spirit() == 1.0, "pirates have no town behind them")
	clear()

	# nobody runs: a lost fight is fought to the last man
	foe = squad("raiders", 0, 2)
	squad("hoplites", 0, 0)
	squad("hoplites", 3, 0)
	var at := foe.plane_pos()
	var far := 0.0
	var few := 9
	for k in 90:
		if not army.squads.has(foe):
			break
		go(1.0)
		if army.squads.has(foe):
			far = maxf(far, foe.plane_pos().distance_to(at))
			few = mini(few, foe.alive())
	check(not army.squads.has(foe) and few <= 1 and far < 5.0, "they fight to the last man: %d left, %.1f away" % [few, far])
	check(not said.any(func(t: String) -> bool: return "run" in t or "flee" in t), "nobody runs: %s" % [said])
	print("tests: %d failure(s)" % failures)
	quit(failures)
