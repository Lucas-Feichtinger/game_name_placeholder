extends SceneTree
## Run: godot --headless --path . --script res://tests/test_battle.gd   (exit code = number of failures)
## How a battle looks: men pair off, blows land, arrows fly, the lost fall and stay lying, the winners cheer. Who wins and how
## fast is Army's business (test_army.gd).

const Rig := preload("res://scripts/rig.gd")
const BattleFx := preload("res://scripts/battle_fx.gd")

var failures := 0
var world: World
var stage := Node3D.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func squad(kind: String, at: Vector2, army: Army) -> Squad:
	var s := Squad.make(kind, world, at)
	s.set_process(false)
	stage.add_child(s)
	army.add(s)
	return s


func go(army: Army, secs: float, each := Callable()) -> void:
	for k in int(secs * 20.0):
		Rig.go_on(0.05)
		for s in army.squads.duplicate():
			s._process(0.05)
		if k % 20 == 19:
			army.tick(1.0)
		if each.is_valid():
			each.call()


func _run() -> void:
	seed(3)
	root.add_child(stage)
	world = World.new()
	world.load_types()
	world.generate(42, 502, 135)
	var c := Tile.from_plane(world.islands[0]["center"])
	var spot := Vector2i.MAX
	for d in 60:
		for h in Tile.within(c, d):
			if spot == Vector2i.MAX and Tile.distance(h, c) == d and Tile.within(h, 5).all(func(n: Vector2i) -> bool: return world.island.get(n, -1) == 0 and world.terrain[n] in [World.T.GRASS, World.T.SAND] and not world.cliff(h, n)):
				spot = h
	var economy := Economy.new(world)
	var ships: Array[Ship] = []
	var army := Army.new(world, economy, Sea.new(world), ships)
	army.removed.connect(func(s: Squad) -> void: s.queue_free())
	var mid := Tile.to_plane(spot)
	var mine := squad("hoplites", mid, army)
	var bows := squad("archers", mid + Vector2(0, -4), army)
	var foe := squad("raiders", mid + Vector2(0, 6), army)
	mine.title = "a"
	var seen := {"pairs": 0, "blows": {}, "crowd": 9.0, "wide": 0.0}
	go(army, 7.0, func() -> void:
		if not is_instance_valid(foe) or foe.hp <= 0.0:
			return
		for m in mine.men:
			if m.foe and is_instance_valid(m.foe):
				seen["pairs"] += 1
			seen["blows"][m.doing] = true
			seen["wide"] = maxf(seen["wide"], m.at.distance_to(mine.plane_pos())))
	check(seen["pairs"] > 0, "each man looks for a foe of his own")
	check(seen["blows"].has("hit1_spear") and seen["blows"].has("hit2_spear"), "they strike in two ways")
	check(seen["wide"] < 6.0, "and don't stray from their squad (%.1f)" % seen["wide"])
	var fx := BattleFx.of(stage)
	check(fx._next.get(fx._arrows, 0) > 0, "the archers' arrows fly")
	check(fx._next.get(fx._stains, 0) > 0, "there is blood on the ground")
	go(army, 25.0, func() -> void:
		seen["blows"]["cheer"] = seen["blows"].get("cheer", false) or mine.men.any(func(m: Worker) -> bool: return m.doing == "cheer_spear"))
	check(army.squads.size() == 2, "the raiders are beaten")
	check(seen["blows"]["cheer"], "and the hoplites cheer")
	var lie: int = fx._bodies.size()
	check(lie >= 3, "most raiders lie where they fell, the last may have run (%d)" % lie)
	check(mine.men.all(func(m: Worker) -> bool: return m.doing == "ease_spear"), "afterwards the men stand at ease again")
	check(mine._still, "and the squad sleeps")
	Rig.go_on(BattleFx.LIE + 10.0)
	fx._process(0.0)
	fx._process(0.0)
	check(fx._bodies.is_empty(), "after a while the fallen are gone")

	# two enemy squads: when the first is beaten nobody stops to cheer, the fight goes on
	mine.hp = mine.max_hp()
	mine.regain_men()
	var first := squad("raiders", mid + Vector2(0, 5), army)
	var second := squad("guards", mid + Vector2(1, 9), army)
	second.hp = second.max_hp()
	var early := [false]
	for k in 60:
		if not (army.squads.has(first) or army.squads.has(second)) or not army.squads.has(mine):
			break
		go(army, 1.0, func() -> void:
			if army.squads.has(mine) and (army.squads.has(first) and first.hp > 0.0 or army.squads.has(second) and second.hp > 0.0):
				if (mine.men + bows.men).any(func(m: Worker) -> bool: return m.doing.begins_with("cheer")):
					early[0] = true)
	check(not army.squads.has(first), "the first squad is beaten")
	check(not early[0], "nobody cheers while enemies are left")
	for s in army.squads.duplicate():
		army._drop(s)

	# without blood
	BattleFx.blood = false
	var before: int = fx._next.get(fx._stains, 0)
	fx.bleed(Vector3.ZERO, Vector2.RIGHT, 0.0, true)
	fx.stain(Vector3.ZERO, 1.0, 1.0, 0.0)
	check(fx._next.get(fx._stains, 0) == before, "with blood switched off none is spilt")
	BattleFx.blood = true

	# war machines shoot, and break down
	var cart := squad("crossbowcart", mid + Vector2(0, -6), army)
	var stones := squad("trebuchet", mid + Vector2(3, -8), army)
	var guards := squad("guards", mid + Vector2(0, 5), army)
	go(army, 12.0)
	check(fx._next.get(fx._stones, 0) > 0, "stones fly")
	stones.hp = 0.0
	army.tick(1.0)
	check(fx._bodies.any(func(e: Array) -> bool: return e[0].name.begins_with("Machine")), "the wreck stays lying")

	# paused, nothing moves
	guards = squad("guards", mid + Vector2(0, 5), army)
	go(army, 2.0)
	var was := guards.men.map(func(m: Worker) -> Vector2: return m.at)
	guards.game_speed = 0.0
	for k in 10:
		guards._process(0.05)
	check(was == guards.men.map(func(m: Worker) -> Vector2: return m.at), "in a pause every man stands still")

	# what a great battle costs a frame
	for s in army.squads.duplicate():
		army._drop(s)
	for k in 15:
		squad("hoplites", mid + Vector2(-14 + k * 2.0, -1), army)
		squad("guards", mid + Vector2(-14 + k * 2.0, 1), army)
	go(army, 3.0)
	var men := 0
	for s in army.squads:
		men += s.men.size()
	var t := Time.get_ticks_usec()
	for k in 40:
		Rig.go_on(0.016)
		for s in army.squads:
			s._process(0.016)
	var ms := (Time.get_ticks_usec() - t) / 40000.0
	print("%d men fighting: %.2f ms a frame" % [men, ms])
	check(ms < 12.0, "a battle of 240 men is quick enough (%.1f ms)" % ms)
	print("tests: %d failure(s)" % failures)
	quit(failures)
