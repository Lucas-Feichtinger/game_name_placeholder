extends SceneTree
## The sheet of numbers the player edits by hand: small slips are put right, a line that makes no sense is named.
## Run: godot --headless --path . --script res://tests/test_rules.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	var wrong: Array[String] = []
	var r := World.rules(wrong)
	check(wrong.is_empty(), "the sheet can be read: %s" % [wrong])
	var w := World.new()
	w.load_types()
	for id: String in w.types:
		if not (w.types[id].has("module_of") or w.types[id].get("enemy", false)):  # a field goes with its farm
			check(r.has_section(id) and w.types[id].has("unlock") and w.types[id].has("cost"), "%s has its numbers" % id)

	var slips := {
		"cost = {\"gold\": 250, \"wood\": 8 \"poros\": 4}": {"gold": 250.0, "wood": 8.0, "poros": 4.0},  # no comma
		"cost = {\"gold\": 250,\"wood\":8}   ; a note": {"gold": 250.0, "wood": 8.0},
		"tax = 0,3": 0.3,
		"tax=0.3": 0.3,
		"uses = {\"wood\": 0,5, \"clay\": 1}": {"wood": 0.5, "clay": 1.0},
		"uses = {}": {},
		"optional = true": true,
		"name = \"Fishers; 1,2 and \"": "Fishers; 1,2 and ",
	}
	for line: String in slips:
		wrong.clear()
		r = World.read_rules("[a]\r\n%s\r\nupkeep = 7\r\n\r\n[b]  ; B\r\nupkeep = 9\r\n" % line, wrong)
		var key := line.get_slice("=", 0).strip_edges()
		check(wrong.is_empty() and typeof(r.get_value("a", key, null)) == typeof(slips[line]) and r.get_value("a", key) == slips[line], "%s: %s" % [line, r.get_value("a", key, null)])
		check(r.get_value("a", "upkeep", 0) == 7.0 and r.get_value("b", "upkeep", 0) == 9.0, "%s: what follows is read too" % line)

	for line: String in ["tax = abc", "tax =", "tax 3", "workers = 3 4", "cost = {\"gold\": 250", "cost = {\"gold: 250}", "cost = {gold: 250}", "[b"]:
		wrong.clear()
		r = World.read_rules("; notes\n[a]\n%s\nupkeep = 7\n" % line, wrong)
		check(wrong.size() == 1 and wrong[0] == "line 3:  " + line, "%s is named: %s" % [line, wrong])
		check(r.get_value("a", "upkeep", 0) == 7.0, "%s does not spoil the next line" % line)
	print("tests: %d failure(s)" % failures)
	quit(failures)
