extends SceneTree
## Changing the keys on the Controls page: the game follows, cards and hints show the new key, two actions never share
## one, and the choice is kept between starts. Run: python tests/run.py keys

const Keys := preload("res://scripts/keys.gd")
const Texts := preload("res://scripts/texts.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	return e


## Clicks the key of an action on the page and presses another.
func change(m: GameMenu, id: String, to: Key) -> void:
	(m._body.find_child(id, true, false) as Button).pressed.emit()
	await process_frame
	check(m._asking == id, "%s waits for a key" % id)
	m._input(key(to))
	await process_frame


func _run() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py keys")
		quit(1)
		return
	var seen := {}
	for id: String in Keys.ACTIONS:
		check(not seen.has(Keys.code(id)) and Keys.code(id) not in Keys.TAKEN, "%s has a key of its own at first" % id)
		seen[Keys.code(id)] = true
		check(Keys.ACTIONS[id]["group"] in ["Building", "Camera", "Soldiers", "Game"], "%s stands on the page" % id)
	for id: String in Texts.all()["ui"]:
		var k: String = Texts.all()["ui"][id][2]
		check(k in ["", "Esc"] or Keys.ACTIONS.has(k), "the text of %s names an action, not a letter: %s" % [id, k])
		check(not Texts.ui(id)[1].contains("{"), "%s: %s" % [id, Texts.ui(id)[1]])

	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)
	var m: GameMenu = g.hud.menu
	m.open("controls")
	check(m.page == "settings" and m._tab == "Controls", "the page is there")
	for id: String in Keys.ACTIONS:
		check(m._body.find_child(id, true, false) is Button, "%s can be changed" % id)

	# a free key
	await change(m, "demolish", KEY_K)
	check(Keys.word("demolish") == "K" and Texts.ui("demolish")[2] == "K", "demolish is on K, on its card too")
	m.close()
	g._unhandled_input(key(KEY_X))
	check(g.tool == "", "X does nothing any more")
	g._unhandled_input(key(KEY_K))
	check(g.tool == "demolish", "K demolishes")
	g.set_tool("")

	# a key another action has: they swap
	m.open("controls")
	await change(m, "move", KEY_B)
	check(Keys.word("move") == "B" and Keys.word("build") == "M", "move and the building menu swap: %s, %s" % [Keys.word("move"), Keys.word("build")])
	check(m._body.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return "Building menu" in l.text and "M now" in l.text), "and the page says so")
	await change(m, "turn_left", KEY_K)
	check(Keys.word("turn_left") == "K" and Keys.word("demolish") == "Q", "a camera key swaps with one of the others too: %s" % Keys.word("demolish"))
	var goal: float = g.rig._yaw_goal
	g.rig.locked = false
	g.rig._unhandled_input(key(KEY_K))
	check(g.rig._yaw_goal != goal, "K turns the view")
	g.rig._yaw_goal = goal

	# what can't be had, and leaving it
	await change(m, "mirror", KEY_1)
	check(Keys.word("mirror") == "F" and m._asking == "mirror", "the number keys are taken, it goes on waiting")
	m._input(key(KEY_ESCAPE))
	await process_frame
	check(m._asking == "" and m.visible and Keys.word("mirror") == "F", "Esc leaves it as it was, and the menu open")
	var words := {}
	for id: String in Keys.ACTIONS:
		check(not words.has(Keys.word(id)), "no key twice: %s" % Keys.word(id))
		words[Keys.word(id)] = true

	# the hint under a building in hand
	await change(m, "turn", KEY_COMMA)
	m.close()
	g.set_tool("house")
	g.hud.update_info()
	var said: Array = g.hud._hint_head.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(Keys.word("turn") == "," and Keys.word("turn") in said and "R" not in said, "the hint shows the new key: %s" % [said])
	var rot: int = g.rot
	g._unhandled_input(key(KEY_COMMA))
	check(g.rot != rot, "and it turns the house")
	g.set_tool("")

	# kept between starts
	var was := Keys._own.duplicate()
	Settings.read()
	check(Keys._own == was and was.size() == 5, "the keys are kept: %s" % [Keys._own])
	var cfg := ConfigFile.new()
	cfg.set_value("keys", "move", int(KEY_X))
	cfg.set_value("keys", "copy", "rubbish")
	cfg.save("user://test_keys.cfg")
	Settings.read("user://test_keys.cfg")
	check(Keys.word("move") == "M" and Keys.word("copy") == "C", "a file with two on one key is not believed")
	Settings.read()

	# all back
	m.open("controls")
	var reset: Button = m._body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Reset keys")[0]
	check(not reset.disabled, "there is something to reset")
	reset.pressed.emit()
	reset.pressed.emit()
	for f in 3:
		await process_frame
	check(not Keys.changed() and Keys.word("demolish") == "X", "the first keys are back")
	m.close()
	Settings.read()
	check(not Keys.changed(), "and stay")
	print("keys: %d failure(s)" % failures)
	quit(1 if failures else 0)
