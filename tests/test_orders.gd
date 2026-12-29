extends SceneTree
## Run: godot --headless --path . --script res://tests/test_orders.gd   (exit code = number of failures)
## Orders and formations: what each does, that position beats numbers, and that a line drawn on the ground is a line.

const Rig := preload("res://scripts/rig.gd")

var failures := 0
var world: World
var economy: Economy
var army: Army
var stage := Node3D.new()
var mid := Vector2.ZERO


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


## A squad at so many units right and up of the middle, looking up (or down, for pirates).
func squad(kind: String, x: float, y: float, form := "line", order := "free") -> Squad:
	var s := Squad.make(kind, world, mid + Vector2(x, y))
	s.set_process(false)
	stage.add_child(s)
	army.add(s)
	s.turn_to(Vector2(0, 1) if s.side == "player" else Vector2(0, -1), true)
	s.form = form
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


func list(all: Array) -> Array[Squad]:
	var out: Array[Squad] = []
	out.assign(all)
	return out


## How much of its strength the first has left when one of the two is gone (0: it lost).
func duel(a: Squad, b: Squad, most := 120) -> float:
	for k in most:
		if not army.squads.has(a) or not army.squads.has(b):
			break
		go(1.0)
	var left := a.hp / a.max_hp() if army.squads.has(a) else 0.0
	clear()
	return left


func _run() -> void:
	seed(4)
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
	economy = Economy.new(world)
	var ships: Array[Ship] = []
	army = Army.new(world, economy, Sea.new(world), ships)
	army.removed.connect(func(s: Squad) -> void: s.queue_free())

	# formations: everybody has a place of his own, a wall is narrow, loose order wide, a wedge has one man at its tip
	for form: String in Squad.FORMS:
		for n in range(1, 9):
			var at := []
			for i in n:
				at.append(Squad.place(i, n, form))
			for i in n:
				for j in i:
					check(at[i].distance_to(at[j]) > 0.3, "%s of %d: men %d and %d have room" % [form, n, i, j])
	check(Squad.place(0, 8, "wedge").x == 0.0 and Squad.place(0, 8, "wedge").y > Squad.place(1, 8, "wedge").y, "one man leads the wedge")
	check(Squad.can_form("hoplites", "wall") and Squad.can_form("raiders", "wall") and not Squad.can_form("archers", "wall") and not Squad.can_form("trebuchet", "line"), "a wall needs shields, a machine no formation")

	# hold: they stay, and let an enemy who is near but out of reach be. At will they go for him
	var a := squad("hoplites", 0, 0, "line", "hold")
	var b := squad("guards", 0, 5, "line", "hold")
	var from := a.plane_pos()
	go(5.0)
	check(a.plane_pos() == from and not a.fighting, "holding, they stay where they are")
	army.command(list([a]), "free")
	go(4.0)
	check(a.fighting, "at will they go for him")
	clear()

	# charge: from far off, faster, and harder for the first moments
	a = squad("hoplites", 0, -6)
	b = squad("guards", 0, 6, "line", "hold")
	army.command(list([a]), "charge")
	check(a.target == b and not a.path.is_empty(), "a charge goes for an enemy out of sight of others")
	check(a.pace() > Squad.KINDS["hoplites"]["speed"], "and runs")
	var shock := false
	for k in 8:
		go(1.0)
		shock = shock or a.shock_until > army.time
	check(shock, "it hits home")
	clear()
	a = squad("hoplites", 0, 0)
	check(army.command(list([a]), "charge") != "" and a.order == "free", "with nobody there it says so")

	# fall back: away from him, turned to him again
	b = squad("guards", 0, 6, "line", "hold")
	army.command(list([a]), "back")
	go(9.0)
	check(a.plane_pos().distance_to(b.plane_pos()) > 11.0, "they fall back (%.1f)" % a.plane_pos().distance_to(b.plane_pos()))
	check(a.order == "hold" and a.path.is_empty() and a.look().dot((b.plane_pos() - a.plane_pos()).normalized()) > 0.7, "and hold there, facing him")
	clear()

	# follow: archers behind hoplites on the march
	a = squad("hoplites", 0, -4)
	var bow := squad("archers", 2, -6)
	army.command(list([a, bow]), "follow", a)
	check(bow.leader == a and a.leader == null, "one follows, not itself")
	a.path = world.march_route(a.plane_pos(), mid + Vector2(0, 6))
	a.ordered = true
	go(10.0)
	check(bow.plane_pos().distance_to(a.plane_pos()) < 3.6, "they keep up (%.1f)" % bow.plane_pos().distance_to(a.plane_pos()))
	army._drop(a)
	go(1.0)
	check(bow.order == "free" and bow.leader == null, "with the leader gone they are on their own")

	# hold fire
	b = squad("guards", 2, 6, "line", "hold")
	bow.fire = false
	var hp := b.hp
	go(3.0)
	check(b.hp == hp, "holding fire they don't shoot")
	bow.fire = true
	go(3.0)
	check(b.hp < hp, "and then they do")
	clear()

	# which side a blow comes from
	a = squad("hoplites", 0, 0, "wall", "hold")
	check(a.side_of(mid + Vector2(0, 3)) == "" and a.side_of(mid + Vector2(3, 0)) == "side" and a.side_of(mid + Vector2(-3, 0)) == "side" and a.side_of(mid + Vector2(0, -3)) == "back", "front, sides and back")
	b = squad("guards", 0, 3)
	var front := army.edge(b, a)
	b.position = Vector3(mid.x, 0, mid.y - 3)
	check(front < 1.0 and army.edge(b, a) >= 2.0, "a shield wall is strong in front and naked behind: %.2f, %.2f" % [front, army.edge(b, a)])
	bow = squad("archers", 0, 6)
	check(army.edge(bow, a) < 0.5, "arrows from the front hardly hurt it")
	a.form = "loose"
	check(army.edge(bow, a) < 0.5, "nor loose order")
	b.position = Vector3(mid.x, 0, mid.y + 3)
	check(army.edge(b, a) > 1.0, "which pays for it up close")
	b.shock_until = army.time + 5.0
	a.form = "wall"
	var stopped := army.edge(b, a)
	b.form = "wedge"
	check(stopped == front and army.edge(b, a) > 1.2, "a wall stops a charge, but not a wedge")
	clear()

	# position beats numbers: the same squads, met in front and behind
	var in_front := duel(squad("hoplites", 0, -1.2, "line", "hold"), squad("guards", 0, 1.2, "line", "free"))
	a = squad("hoplites", 0, -1.2, "line", "hold")
	squad("guards", 0, 1.2, "line", "free")
	squad("raiders", 0, -4.5, "line", "charge")
	go(3.0)
	check(a.struck == "back" or a.struck == "side", "a second squad takes them from behind")
	clear()
	check(in_front > 0.3, "one against one in front the hoplites win (%.2f left)" % in_front)
	var walled := duel(squad("hoplites", 0, -1.2, "wall", "hold"), squad("raiders", 0, 6, "line", "charge"))
	var open := duel(squad("hoplites", 0, -1.2, "loose", "hold"), squad("raiders", 0, 6, "line", "charge"))
	check(walled > open, "against a charge a wall stands better than loose order (%.2f, %.2f)" % [walled, open])

	# a line drawn: those with spears in front, archers behind, all facing up the screen when it is drawn left to right
	a = squad("hoplites", 3, 0)
	b = squad("hoplites", -3, 0)
	bow = squad("archers", 0, 0)
	var places := Army.line_up(list([a, b, bow]), mid + Vector2(-4, 0), mid + Vector2(4, 0))
	check(places.size() == 3 and places[0][0] == b and places[1][0] == a, "each goes to the side it stands on")
	check(places.all(func(p: Array) -> bool: return p[2].is_equal_approx(Vector2(0, -1))), "all look ahead")
	check(places[2][0] == bow and places[2][1].y > places[0][1].y + 1.0, "archers behind")
	var wide: int = places[0][3]
	check(Army.line_up(list([a, b, bow]), mid + Vector2(-2, 0), mid + Vector2(2, 0))[0][3] < wide, "a shorter line is deeper")
	check(army.march_to(places) == 3, "they march there")
	go(6.0)
	check(a.plane_pos().distance_to(places[1][1]) < 0.1 and a.look().y < -0.95 and a.abreast == wide, "and stand as drawn")
	for m in a.men:
		check(m.at.distance_to(a.plane_pos()) < 3.0, "every man in his place")
	print("tests: %d failure(s)" % failures)
	quit(failures)
