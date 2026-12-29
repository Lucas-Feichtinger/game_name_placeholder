extends SceneTree
## Run: godot --headless --path . --script res://tests/test_workers.gd   (exit code = number of failures)
## People and soldiers: the graphics card plays their movements, so no figure costs a script anything from frame to frame.
## Their poses keep them on the ground, and every kind of work and every soldier has all it needs.

const Rig := preload("res://scripts/rig.gd")
const Figures := preload("res://scripts/figures.gd")
const WarRigs := preload("res://scripts/war_rigs.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var r: Rig = Figures.the_rig()
	for kind: String in ["chop", "hammer", "dig", "harvest", "stir", "carry", "pray", "wave", "write", "exercise", "sweep", "walk", "haul"]:
		for east in [false, true]:
			var w := Worker.make(kind, 3, east)
			root.add_child(w)
			check(w.doing == ("walk_none" if kind == "walk" else kind), "%s: at work it does its work" % kind)
			check(not w.is_processing() and w.get_child_count() == 1, "%s: one mesh and no script running" % kind)
			w.active = false
			check(w.doing == "ease_none", "%s: idle it stands at ease" % kind)
			w.active = true
			check(w.doing != "ease_none", "%s: work again, it moves again" % kind)
			w.free()
	var world := World.new()
	world.load_types()
	for def: Dictionary in world.types.values():
		check(not def.has("work") or r.moves.has(def["work"]), "a movement for %s" % def.get("work"))

	# in no pose does a foot sink into the ground, or a standing man float
	var low := {}
	for name: String in r.moves:
		var m: Dictionary = r.moves[name]
		var least := 9.0
		for f in m["n"]:
			var x := r.stand(m["pose"].call(float(f) / m["n"]))
			for foot: String in ["sr", "sl"]:
				least = minf(least, (x[r.bone(foot)] * Vector3(0, -Figures.SHIN, 0)).y)
		low[name] = least
		check(least > -0.05, "%s: his feet stay above the ground (%.3f)" % [name, least])
		if name.begins_with("ease") or name.begins_with("guard") or name.begins_with("walk"):
			check(least < 0.03, "%s: and on it (%.3f)" % [name, least])

	# every soldier can walk, run, stand, guard, strike in two ways, parry, be hurt and cheer
	for kind: String in Squad.KINDS:
		var s := Worker.soldier(kind, 1)
		for what in ["ease_", "walk_", "run_"] + ([] if s.arms == "none" else ["guard_", "hit1_", "hit2_", "block_", "hurt_", "cheer_"]):
			check(r.moves.has(what + s.arms), "%s: a movement %s%s" % [kind, what, s.arms])
		var other := Worker.soldier(kind, 2)
		check(kind in ["crossbowcart", "trebuchet"] or other._body.mesh != s._body.mesh, "%s: not all alike" % kind)
		s.free()
		other.free()
	for kind in ["crossbowcart", "trebuchet"]:
		for what in ["ease", "roll", "shoot", "broken"]:
			check(WarRigs.rig(kind).moves.has(what), "the %s can %s" % [kind, what])
		check(WarRigs.mesh(kind).get_surface_count() == 1, "the %s is one mesh" % kind)

	# struck down he falls once, and lies
	var s := Worker.soldier("hoplites", 0)
	root.add_child(s)
	s.fall(Vector2(1, 0))
	check(s.down and s.doing.begins_with("die_") and not r.moves[s.doing]["loop"], "struck down he falls, once")
	var x := r.stand(r.moves[s.doing]["pose"].call(1.0))
	check(x[r.bone("head")].origin.y < 0.2, "and lies on the ground")
	s.free()

	# what it is for: a thousand of them share their meshes
	var meshes := {}
	for k in 1000:
		var w := Worker.make("chop", k)
		meshes[w._body.mesh] = true
		w.free()
	check(meshes.size() <= Figures.GREEKS, "a thousand figures, %d meshes" % meshes.size())
	print("tests: %d failure(s)" % failures)
	quit(failures)
