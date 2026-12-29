extends SceneTree
## Run: godot --headless --script res://tests/test_sandbox.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	var w := World.new()
	w.load_types()
	w.fill(12, 12, World.T.GRASS)
	var e := Economy.new(w)
	e.gold = 0
	check(e.cost_problem("temple", 0) == "Not enough gold", "normally a temple costs gold")
	e.sandbox = true
	check(e.cost_problem("temple", 0) == "", "sandbox: nothing is too dear")
	e.pay("temple", 0)
	check(e.gold == 0 and e.isle(0).stock.get("wood", 0.0) >= 0.0, "sandbox: paying takes nothing")
	w.place("temple", Vector2i(3, 3), 0)
	e.tick(60.0)
	check(e.gold >= 0.0, "sandbox: no upkeep")
	for id: String in w.types:  # up to 2026-12-23 Greek tier 3 had 2 to 5, from before the houses grew
		var of: Dictionary = w.types[id]
		if of.has("produce") and of["unlock"] in [2, 3]:
			check(of["workers"]["count"] >= 15 and of["workers"]["count"] <= 30, "%s employs %d" % [id, of["workers"]["count"]])
	# buildings unlock with the people who work or want them; sandbox unlocks everything
	e.sandbox = false
	e.reached = 1
	check(e.lock_problem("fishery") == "" and e.lock_problem("temple") == "" and e.lock_problem("path") == "", "tier 1 buildings are open from the start")
	for id in ["road", "shipwright", "flax", "weaver", "stonequarry", "stonemason", "claypit", "potter"]:
		check(e.unlock_tier(id) == 2, "%s waits for tier 2" % id)
	for id in ["charcoal", "vineyard", "winepress", "olivepress", "goats", "goatpasture", "parchment", "architects", "coppermine", "sculptor", "quarry"]:
		check(e.unlock_tier(id) == 3, "%s waits for tier 3" % id)
	for id in ["sheep", "sheeppasture", "murex", "dyeworks"]:
		check(e.unlock_tier(id) == 4, "%s waits for tier 4" % id)
	for id: String in w.types:  # everything Greek from tier 2 on, but not what makes the first poros, nor fields
		var d: Dictionary = w.types[id]
		if d.get("region", "west") == "east" or d.has("module_of") or not d.has("cost") or d.get("unlock", 1) < 2:
			continue
		check((w.cost_of(id, "west").get("poros", 0) > 0) == (id not in ["stonequarry", "stonemason"]), "%s needs poros stone: %s" % [id, w.cost_of(id, "west")])
		if d["unlock"] == 3 and d.has("produce"):
			check((w.cost_of(id, "west").get("tools", 0) > 0) == (id not in ["charcoal", "coppermine", "smelter", "toolsmith"]), "%s needs copper tools: %s" % [id, w.cost_of(id, "west")])
	for id: String in w.types:
		check(not w.cost_of(id, "east").has("poros") or w.types[id].get("region", "west") == "west", "%s takes no poros on the Jade isles" % id)
	check(not e.tiers[2]["needs"].has("statues") and e.tiers[2]["needs"].has("pottery") and e.tiers[3]["needs"].has("statues"), "tier 2 wants clay pots, statues are for tier 3")
	check(e.unlock_tier("tinmine") == 3, "tin is only for bronze: the tin mine waits for tier 3")
	check(Economy.new(w).gold == World.rules().get_value("start", "gold"), "a new game starts with the sheet's gold")
	# a full tier-1 house pays its people's tax and the gold of each need met, as the sheet says
	var tw := World.new()
	tw.load_types()
	tw.fill(20, 20, World.T.GRASS)
	var te := Economy.new(tw)
	var home := tw.place("house", Vector2i(3, 3), 0)
	home["residents"] = 5.0
	var sup: Dictionary = te.isle(home["island"]).supply
	sup[1] = {}
	var due: float = 5.0 * te.tiers[1]["tax"]
	check(is_equal_approx(te.house_tax(home, 1.0), due), "full house, no needs: its people's tax")
	sup[1] = {"fish": 1.0}
	due += te.tiers[1]["needs"]["fish"]["tax"]
	check(is_equal_approx(te.house_tax(home, 1.0), due), "fish adds its gold")
	sup[1] = {"fish": 1.0, "olives": 1.0}
	due += te.tiers[1]["needs"]["olives"]["tax"]
	check(is_equal_approx(te.house_tax(home, 1.0), due), "olives add theirs")
	tw.place("temple", Vector2i(7, 3), 0)
	due += te.tiers[1]["needs"]["temple"]["tax"]
	check(is_equal_approx(te.house_tax(home, 1.0), due), "a temple in reach adds its gold")
	check(e.lock_problem("mill").begins_with("Unlocks when Perioikoi live"), "a mill waits for Perioikoi")
	check(e.unlock_tier("bathhouse") == 3 and e.unlock_tier("agora") == 2 and e.unlock_tier("smelter") == 3, "services unlock with the tier that wants them")
	check(e.unlock_tier("wheatfield") == e.unlock_tier("farm"), "fields unlock with their farm")
	check(e.unlock_tier("farm") == 2 and e.unlock_tier("vineyard") == 3 and e.unlock_tier("vinepatch") == 3, "grain waits for tier 2, vines for tier 3 (set in gamerules.cfg)")
	w.place("house", Vector2i(7, 7), 0)["tier"] = 2
	e.tick(1.0)
	check(e.reached == 2 and e.lock_problem("mill") == "", "tier 2 houses unlock the mill")
	check(e.lock_problem("smelter") != "", "but not tier 3 buildings")
	e.sandbox = true
	check(e.lock_problem("smelter") == "", "sandbox: nothing is locked")
	var hut := w.place("house", Vector2i(2, 9), 0)
	hut["residents"] = 0.0
	hut["ready"] = false
	e.sandbox = true
	check(e.upgrade_problem(hut) == "" and e.upgrade(hut) and hut["tier"] == 2, "sandbox: an empty house upgrades at once")
	e.sandbox = false
	check(e.upgrade_problem(hut) != "", "outside sandbox it must be ready first")
	e.sandbox = true
	var path := "user://test_sandbox.json"
	SaveGame.write(w, e, [], path)
	var e2 := Economy.new(w)
	SaveGame.restore(SaveGame.read(path), w, e2)
	check(e2.sandbox, "sandbox survives save and load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("tests: %d failure(s)" % failures)
	quit(failures)
