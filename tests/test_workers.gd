extends SceneTree
## Run: godot --headless --path . --script res://tests/test_workers.gd   (exit code = number of failures)
## Figures cost nothing while they stand idle or are out of the picture, and never freeze: they move again as soon as
## there is work or the camera comes back.

var failures := 0
var cam := Camera3D.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func look(p: Vector3) -> void:
	cam.position = p + Vector3(0, 12, 12)
	cam.look_at(p)
	await frames(2)


func frames(n: int) -> void:
	for k in n:
		await process_frame


## Everything about a figure that moves.
func pose(w: Worker) -> Array:
	return [w.position, w.rotation, w._body.transform, w._hip.transform, w._arm.transform, w._arm2.transform, w._legs[0].transform, w._legs[1].transform]


## Whether the figure moves within a few frames.
func moves(w: Worker) -> bool:
	var was := pose(w)
	await frames(4)
	return pose(w) != was


func _run() -> void:
	root.add_child(cam)
	CameraRig.away = 20.0
	await look(Vector3.ZERO)
	var far := Vector3(500, 0, 0)

	for kind: String in ["chop", "carry", "sweep", "stir", "walk"]:
		var w := Worker.make(kind, 3)
		w.position = Vector3(1, 0, 0)
		root.add_child(w)
		check(await moves(w), "%s: at work it moves" % kind)
		w.active = false
		await frames(2)
		check(not w.is_processing() and not await moves(w), "%s: idle it sleeps" % kind)
		check(w._legs[0].rotation == Vector3.ZERO and w._body.position == Vector3.ZERO, "%s: standing straight, not frozen in mid-stride" % kind)
		if kind in ["carry", "sweep"]:
			check(w.position == Vector3(1, 0, 0), "%s: back at its spot" % kind)
		w.active = false
		check(not w.is_processing(), "%s: told again that it is idle, it sleeps on" % kind)
		w.active = true
		check(await moves(w), "%s: work again, it moves again" % kind)

		await look(far)  # out of the picture
		check(not await moves(w), "%s: out of the picture it isn't animated" % kind)
		await look(Vector3.ZERO)
		check(await moves(w), "%s: back in the picture it moves" % kind)
		check(w.position.distance_to(Vector3(1, 0, 0)) < 0.6, "%s: and hasn't wandered off" % kind)

		await look(far)  # the work ends and starts while nobody looks
		w.active = false
		await frames(2)
		await look(Vector3.ZERO)
		check(w._legs[0].rotation == Vector3.ZERO and w._hip.rotation == Vector3.ZERO, "%s: idle since we looked away: it stands idle" % kind)
		await look(far)
		w.active = true
		await frames(2)
		await look(Vector3.ZERO)
		check(await moves(w), "%s: at work since we looked away: it works" % kind)
		w.free()

	# just beside the picture it still moves (its shadow may be seen); its place is the one the game gave it
	var c := Worker.make("walk", 1)
	root.add_child(c)
	await look(far)
	c.position = far
	check(await moves(c) and c.position == far, "a carrier walked into the picture strides")

	# soldiers change what they do without being told to wake up
	var s := Worker.soldier("hoplites", 0)
	s.position = far
	root.add_child(s)
	await frames(2)
	check(not s.is_processing(), "a soldier at ease sleeps")
	for what in ["march", "thrust", "shoot"]:
		s.kind = what
		s.active = true
		check(await moves(s), "and wakes to %s" % what)
	s.kind = "stand"
	s.active = false
	await frames(2)
	s.fall()
	await frames(2)
	check(s._body.rotation.x < -1.0, "struck down from standing he lies on the ground")

	# hidden (aboard a ship) and shown again
	c.visible = false
	check(not await moves(c), "hidden it isn't animated")
	c.visible = true
	check(await moves(c), "shown again it moves")

	# what it is for: a thousand of them
	var crowd: Array[Worker] = []
	for k in 1000:
		var w := Worker.make("chop", k)
		w.active = false
		w.position = far
		root.add_child(w)
		crowd.append(w)
	await frames(3)
	check(not crowd.any(func(w: Worker) -> bool: return w.is_processing()), "a thousand idle figures cost nothing")
	for w in crowd:
		w.free()
	c.free()
	s.free()
	print("tests: %d failure(s)" % failures)
	quit(failures)
