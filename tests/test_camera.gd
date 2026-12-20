extends SceneTree
## Zoom eases smoothly and keeps the ground point under the mouse in place, in and out.

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL: " + what)


func _initialize() -> void:
	var rig := CameraRig.new()
	rig.bounds = Rect2(-500, -500, 1000, 1000)
	root.add_child(rig)
	await process_frame
	rig.set_view(Vector2(10, 20), 40.0)
	var mouse := Vector2(900, 200)
	var under := rig.ground_at(mouse)
	for f in [1.0 / CameraRig.ZOOM_STEP, CameraRig.ZOOM_STEP]:
		for n in 3:  # three wheel clicks
			rig._zoom(f, mouse)
		var steps := 0
		var last := rig.dist
		var smooth := true
		while rig.dist != rig._dist_goal and steps < 300:
			rig._process(1.0 / 60.0)
			smooth = smooth and absf(log(rig.dist / last)) < 0.1  # no frame jumps more than ~10%
			last = rig.dist
			steps += 1
		var now := rig.ground_at(mouse)
		check(steps > 5 and steps < 300, "zoom eases over several frames (%d)" % steps)
		check(smooth, "no jumps between frames")
		check(Vector2(now.x - under.x, now.z - under.z).length() < 0.05 * rig.dist, "the point under the mouse stays put (%s vs %s)" % [now, under])
	print("tests: %d failure(s)" % fails)
	quit(1 if fails else 0)
