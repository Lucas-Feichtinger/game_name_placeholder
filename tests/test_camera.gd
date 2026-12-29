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
	rig.rows = -1
	rig._window = Vector2(1920, 1080)
	rig.set_view(Vector2(10, 20), 40.0)
	check(absf(rig.pixel_grow() - 1.0) < 0.01, "at the starting zoom the pixels are the starting size")
	rig.set_view(Vector2(10, 20), 9.0)
	check(rig.pixel_grow() > 2.5, "fully zoomed in, Grow makes the pixels bigger (%.2f)" % rig.pixel_grow())
	# A field never lies bare: where the plants are gone their colour is painted on the ground, and all fields change at once.
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/land.gdshader")
	TerrainChunk._land_mat = mat
	var ears: Array[Node3D] = [Node3D.new(), Node3D.new()]
	for e in ears:
		e.add_to_group("crops")
		root.add_child(e)
	for d in [9.0, 60.0, 150.0, 174.0, 176.0, 300.0, 620.0, 176.0, 174.0, 60.0]:
		rig.set_view(Vector2(10, 20), d)
		check(ears[0].visible == ears[1].visible and (ears[0].visible or mat.get_shader_parameter("crop_paint") == 1.0), "a field lies bare at zoom %d" % d)
		check(d > 100.0 or (ears[0].visible and mat.get_shader_parameter("crop_paint") == 0.0), "the painted crop shows up close at zoom %d" % d)
	check(ears[0].visible, "the crops did not come back")
	TerrainChunk._land_mat = null
	# The shadow map lies over all the camera sees, from near to far: 4000 of that made stripes of shade (2026-12-23).
	for d: float in [9.0, 40.0, 150.0, 620.0]:
		rig.set_view(Vector2(10, 20), d)
		var deep: float = rig.cam.far - rig.cam.near
		check(deep < rig.cam.size * 1.3 + 75.0, "at zoom %d the camera sees %d deep, too much for its shadows" % [d, deep])
		for y: float in [CameraRig.HIGHEST, 1.0 - CameraRig.DEEPEST]:  # the top and the foot of the picture, on the highest rock and the sea's floor
			for s: float in [-0.5, 0.5]:
				var at: Vector3 = rig.cam.project_ray_origin(Vector2(rig.view.size.x * 0.5, rig.view.size.y * (0.5 + s)))
				var way: Vector3 = rig.cam.project_ray_normal(Vector2(rig.view.size.x * 0.5, rig.view.size.y * (0.5 + s)))
				var away := (y - (at - way * rig.cam.near).y) / way.y
				check(away >= rig.cam.near - 0.1 and away <= rig.cam.far + 0.1, "at zoom %d what lies at %d is cut off (%.1f of %.1f to %.1f)" % [d, y, away, rig.cam.near, rig.cam.far])
	# The outline pass reads depth and normals. With the pre-pass off it drew ridge lines all over the grass (2026-12-22).
	check(ProjectSettings.get_setting("rendering/driver/depth_prepass/enable", true), "the depth pre-pass must stay on")
	print("tests: %d failure(s)" % fails)
	quit(1 if fails else 0)
