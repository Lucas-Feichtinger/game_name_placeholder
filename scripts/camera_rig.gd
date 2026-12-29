class_name CameraRig
extends Node3D
## Pixel-art strategy camera. An orthographic camera draws the 3D world into a small SubViewport
## (about `rows` pixel rows), which is shown scaled up by a whole number with no smoothing, under the HUD.
## Further out than SHARPEN_FROM the pixels get finer step by step, so things keep their shape however small they are.
## The camera snaps to whole pixels and the picture is shifted by the leftover fraction, so panning
## is smooth and pixels never swim. WASD/arrows or middle-drag to pan, wheel to zoom, Q/E to turn 90 degrees.

const Keys := preload("res://scripts/keys.gd")
const MIN_DIST := 9.0
const MAX_DIST := 620.0
const PAN_SPEED := 1.1  # screen heights per second
const PITCH := 40.0     # degrees below the horizon
const TARGET_ROWS := 340.0
## Further out the pixels get finer only when a thing would have too few of them: at least about 7 to a unit of the world,
## never more than about 20 (user, 2026-12-22, at zoom 64: "there is this zoom, where everything looks too clean").
const SHARPEN_FROM := 34.0
## With `rows` < 0 (user, 2026-12-22: "like this at every zoom, maybe a bit more detailed"): nearer than this a picture
## pixel keeps its size in the world, so zooming in makes it bigger on the screen and a model always looks the same.
const GROW_FROM := 32.0
const GROW_LITTLE := 0.45  # rows -2: they grow about half as much (user, 2026-12-23: "the battles look a bit too pixelated close up")
const GROW_MOST := 8    # at most this many times bigger than the normal pixels
const MOST_ROWS := 1440.0   # a picture finer than this is not worth drawing (4K: pixels of 2 x 2 at the least)
const SIZE_PER_DIST := 0.69  # ortho height per unit of "dist" (matches the old perspective framing)

var bounds := Rect2()   # plane area the focus point stays in
var dist := 32.0
var yaw := 0.0
var cam := Camera3D.new()
var view := SubViewport.new()
var pixel := 2          # screen pixels per picture pixel
var rows := TARGET_ROWS  # setting: how fine the picture is up close
var far_detail := 2      # setting: how fine the pixels get far out. 0: not at all, 1: half their size, 2: as fine as the screen
var pan_speed := 1.0     # setting: how fast the keys move the camera
var zoom_step := ZOOM_STEP  # setting: how far one step of the wheel goes
var ui_scale := 1.0      # setting: size of the HUD
var locked := false      # the game menu is open: only the mouse still moves the camera
var fitted_at := -1      # the frame the picture last changed its size: it is blank until that frame is drawn
var _window := Vector2(1280, 720)
var _outline := ShaderMaterial.new()
var _lines := MeshInstance3D.new()
var _rect := TextureRect.new()
var _layer := CanvasLayer.new()
var _px_logical := 2.0  # HUD units per picture pixel
var _dist_goal := dist
var _yaw_goal := yaw
var _drag := false
var _anchor := Vector3.INF  # the ground point that stays under the mouse while a zoom eases in
const ZOOM_STEP := 1.15
const HIGHEST := 36.0  # nothing in the world stands higher over the sea ...
const DEEPEST := 11.0  # ... or lies deeper under it
const UI_FULL := 1.5  # up to this many times 1280x720 (1080p) the HUD keeps its size: a bigger window means more room
const UI_GROWTH := 0.45  # how much of a still bigger window it grows with
const HUD_ROOM := Vector2(1200, 684)  # what the HUD needs to fit: it never gets so big that the window has less
const ZOOM_EASE := 11.0  # how quickly a zoom settles (per second)

static var away := 0.0  # how far the lens is from the focus; kept current as the view moves
var _sea_mat: ShaderMaterial


func _ready() -> void:
	view.world_3d = get_viewport().find_world_3d()
	get_viewport().disable_3d = true  # the world is only drawn through the pixel view
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.current = true
	view.add_child(cam)
	add_child(view)
	var quad := _lines  # the outline pass sits right in front of the lens
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	quad.mesh = qm
	_outline.shader = load("res://shaders/outline.gdshader")
	_outline.render_priority = -100  # before the build preview and other see-through overlays
	quad.material_override = _outline
	quad.extra_cull_margin = 16384.0
	quad.position = Vector3(0, 0, -2)
	cam.add_child(quad)
	_rect.texture = view.get_texture()
	_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.layer = -1
	_layer.add_child(_rect)
	add_child(_layer)
	get_tree().root.size_changed.connect(resize)
	resize()
	_apply()


## Fits the HUD and the picture to the window; again after a setting changed.
func resize() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	if win.y <= 0.0:
		win = Vector2(1280, 720)
	_window = win
	var factor := hud_factor(win)
	if not is_equal_approx(get_tree().root.content_scale_factor, factor):
		get_tree().root.content_scale_factor = factor
	_fit_picture(true)


## How much bigger the HUD is drawn than the window stretches it. It is laid out for 1280x720 and keeps that
## size up to 1080p, so there the panels have room beside each other (user, 2026-12-23: "a normal screen size has not
## enough space for everything"). Beyond that it grows slowly (1440p: 1.22x, 4K: 1.67x). Small windows shrink it.
func hud_factor(win: Vector2) -> float:
	return hud_scale(win, ui_scale)


## The same for the home screen, which has no camera.
static func hud_scale(win: Vector2, ui: float) -> float:
	var stretch := maxf(minf(win.x / 1280.0, win.y / 720.0), 0.01)
	var wanted := (stretch if stretch < 1.0 else 1.0 + maxf(stretch - UI_FULL, 0.0) * UI_GROWTH) * ui
	return minf(wanted, minf(win.x / HUD_ROOM.x, win.y / HUD_ROOM.y)) / stretch


## What the last pass over the picture draws: the dark edges and the shadows of the clouds.
func show_outlines(on: bool, clouds := true) -> void:
	_lines.visible = on or clouds
	_outline.set_shader_parameter("lines", 1.0 if on else 0.0)
	_outline.set_shader_parameter("clouds", 1.0 if clouds else 0.0)


## Screen pixels per picture pixel at a distance: a whole number, about `rows` rows up close, finer the further out.
func pixel_at(d: float) -> int:
	var most := maxi(1, int(_window.y / (TARGET_ROWS if rows < 0 else rows)))
	if rows < 0 and d < GROW_FROM:
		return clampi(roundi(most * pow(GROW_FROM / d, 1.0 if rows == -1 else GROW_LITTLE)), most, most * GROW_MOST)
	var least := mini(most, [most, ceili(most / 2.0), 1][far_detail])
	least = clampi(ceili(_window.y / MOST_ROWS), least, most)
	return clampi(ceili(_window.y / (TARGET_ROWS if rows < 0 else rows) * SHARPEN_FROM / d), least, most)


## How much bigger the picture pixels are than at the starting zoom. Grow raises this when zooming in.
func pixel_grow() -> float:
	var most := maxi(1, int(_window.y / TARGET_ROWS))
	return float(pixel) / float(most)


## Picture size: the window in picture pixels, plus one spare on each side for the sub-pixel shift.
func _fit_picture(anyway := false) -> void:
	var px := pixel_at(maxf(dist, _dist_goal))  # never coarser than where the zoom comes from or goes to
	if px == pixel and not anyway:
		return
	pixel = px
	fitted_at = Engine.get_process_frames()
	view.size = Vector2i(ceili(_window.x / pixel) + 2, ceili(_window.y / pixel) + 2)
	_px_logical = get_viewport().get_visible_rect().size.y / _window.y * pixel
	_rect.size = Vector2(view.size) * _px_logical


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1.0 / zoom_step, e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(zoom_step, e.position)
		elif e.button_index == MOUSE_BUTTON_MIDDLE:
			_drag = e.pressed
	elif e is InputEventMouseMotion and _drag:
		var g := ground_at(e.position - e.relative)
		var h := ground_at(e.position)
		if g != Vector3.INF and h != Vector3.INF:
			position += g - h
			_clamp()
	elif e is InputEventKey and e.pressed and not e.echo and not locked:
		if Keys.hit("turn_left", e):
			_yaw_goal += PI / 2
		elif Keys.hit("turn_right", e):
			_yaw_goal -= PI / 2


func _process(dt: float) -> void:
	var v := Vector2(
		int(Keys.held("view_right") or _key(KEY_RIGHT)) - int(Keys.held("view_left") or _key(KEY_LEFT)),
		int(Keys.held("view_down") or _key(KEY_DOWN)) - int(Keys.held("view_up") or _key(KEY_UP)))
	if v != Vector2.ZERO and not locked:
		position += Vector3(v.x, 0, v.y).normalized().rotated(Vector3.UP, yaw) * PAN_SPEED * pan_speed * dist * dt
		_clamp()
	var k := 1.0 - exp(-dt * ZOOM_EASE)  # the same feel at any frame rate
	var was := dist
	dist = exp(lerpf(log(dist), log(_dist_goal), k))  # eased in log space: every wheel step feels the same
	if absf(dist - _dist_goal) < _dist_goal * 0.001:
		dist = _dist_goal
	if dist != was and _anchor != Vector3.INF:  # keep the point under the mouse in place, every frame
		var a := Vector3(_anchor.x, 0, _anchor.z)
		position = a + (position - a) * (dist / was)
		_clamp()
	if dist == _dist_goal:
		_anchor = Vector3.INF
	yaw = lerp_angle(yaw, _yaw_goal, 1.0 - exp(-dt * 10.0))
	_apply()


func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)


## How far the lens sits from the focus point (it only has to clear the scenery).
func lens_distance() -> float:
	return 80.0 + cam.size * 1.2


func _apply() -> void:
	_fit_picture()
	cam.size = dist * SIZE_PER_DIST * view.size.y * pixel / _window.y  # the window shows the same whatever the pixels' size
	var pitch := deg_to_rad(PITCH)
	var back := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, yaw)
	var basis := Basis.looking_at(-back, Vector3.UP)
	var pos := global_position + back * lens_distance()
	# snap to the pixel grid; show the remainder by shifting the picture
	var ws := cam.size / float(view.size.y)
	# It sees no nearer and no further than the picture goes. The engine spreads the shadow map over all of that, for this
	# kind of camera whatever the light's own range says: with 4000 of it one dot of the shadows was as big as a house,
	# and the ground fell into stripes of shade (user, 2026-12-23: "low and medium shaders look buggy").
	var slant := cam.size * 0.5 / tan(pitch)
	cam.near = maxf(1.0, lens_distance() - slant - HIGHEST / sin(pitch))
	cam.far = lens_distance() + slant + DEEPEST / sin(pitch)
	var fx := pos.dot(basis.x) / ws
	var fy := pos.dot(basis.y) / ws
	fx -= roundf(fx)
	fy -= roundf(fy)
	pos -= (basis.x * fx + basis.y * fy) * ws
	cam.global_transform = Transform3D(basis, pos)
	_rect.position = Vector2(-1.0 - fx, -1.0 + fy) * _px_logical
	_outline.set_shader_parameter("px_world", ws)
	Smoke.material().set_shader_parameter("px_world", ws)
	for m: ShaderMaterial in [Models.Trees.material(), TerrainChunk._low_material(), TerrainChunk._low_material(true), Models.WildThings.low_material()]:
		m.set_shader_parameter("px_world", ws)
		if m != Models.Trees.material():
			m.set_shader_parameter("bend", 0.34)
	_tell_sea()
	away = lens_distance()
	TerrainChunk.seen_from(away, get_tree())


## The sea dithers on a world grid. Once Grow has made those cells large on the screen they read as fragments, so the
## camera tells the water how far the pixels have grown.
func _tell_sea() -> void:
	if _sea_mat == null and get_parent():
		for c in get_parent().get_children():
			if c is MeshInstance3D:
				var m := (c as MeshInstance3D).material_override
				if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path.ends_with("sea.gdshader"):
					_sea_mat = m
					break
	if _sea_mat:
		_sea_mat.set_shader_parameter("pixel_grow", pixel_grow())


## Zoom keeping the ground point under the mouse roughly in place.
func _zoom(f: float, screen: Vector2) -> void:
	_anchor = ground_at(screen)
	_dist_goal = clampf(_dist_goal * f, MIN_DIST, MAX_DIST)


## Looks at a place. One that lies `high` over the sea is brought to the middle of the picture too: the camera aims at
## the point of the sea's plane hidden behind it.
func set_view(focus: Vector2, d: float, high := 0.0) -> void:
	position = Vector3(focus.x, 0, focus.y) + Vector3(0, 0, -high / tan(deg_to_rad(PITCH))).rotated(Vector3.UP, yaw)
	dist = d
	_dist_goal = d
	_apply()


## Something drawn over the picture of the world and under the HUD.
func lay_over(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(c)


## Where a point of the world is on the screen (HUD coordinates).
func on_screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p) * _px_logical + _rect.position


## Converting HUD coordinates to pixels of the 3D picture: (screen - picture_offset()) / picture_scale().
func picture_offset() -> Vector2:
	return _rect.position


func picture_scale() -> float:
	return _px_logical


## Where a screen point (HUD coordinates) hits the ground plane (y = 0.1), or Vector3.INF.
func ground_at(screen: Vector2) -> Vector3:
	var p := (screen - _rect.position) / _px_logical
	var from := cam.project_ray_origin(p)
	var dir := cam.project_ray_normal(p)
	if absf(dir.y) < 0.0001:
		return Vector3.INF
	var t := (0.1 - from.y) / dir.y
	return from + dir * t if t > 0.0 else Vector3.INF


func _clamp() -> void:
	position.x = clampf(position.x, bounds.position.x, bounds.end.x)
	position.z = clampf(position.z, bounds.position.y, bounds.end.y)
