extends Control
## A small sea chart of the islands a new game would have: drawn from Archipelago.sketch() or from the fixed map, so it
## changes at once with every choice. Only a sketch: the coasts are made up, and small islands may end up elsewhere.
## Use it with `const MapSketch := preload("res://scripts/map_sketch.gd")`.

const SEA := Color("2f7fae")
const SHALLOW := Color("6cc3d0")
const SAND := Color("ecd9a4")
const LAND := Color("a3ab58")
const WOODS := Color("5f8540")
const JADE := Color("5d9a5c")
const ROCK := Color("a9a49c")
const HOME := Color("d2552d")

signal chosen(i: int)

var chart := {}  # {size, isles: [{name, at, r, class, east, start: whether a town can begin there}]}
var home := 0       # the island with the red dot, -1 for none
var host := -1      # ... and the other player's
var home_ink := HOME
var host_ink := HOME
var picking := false  # a click on an island that can be started on picks it
var _over := -1     # the one under the mouse


## The fixed map in the same form.
static func fixed() -> Dictionary:
	var isles := []
	for i: Dictionary in World.ISLANDS:
		isles.append({"name": i["name"], "at": i["center"], "r": i["radius"] * 0.82, "class": World.class_of(i), "east": i["region"] == "east", "start": World.can_start(i)})
	return {"size": Vector2(803, 232), "isles": isles}


## The islands of a running game.
static func of_world(w: World) -> Dictionary:
	if w.map.is_empty():
		return fixed()
	var isles := []
	for i: Dictionary in w.islands:
		isles.append({"name": i["name"], "at": i["center"], "r": i["radius"] * 0.82, "class": World.class_of(i), "east": i.get("region", "west") == "east", "start": World.can_start(i)})
	return {"size": w.plane_size(), "isles": isles}


func show_map(c: Dictionary) -> void:
	chart = c
	_over = -1
	queue_redraw()


## Units of the world to pixels: [scale, where the corner lies].
func _fit() -> Array:
	var room := size - Vector2(16, 16)
	var scale_: float = minf(room.x / chart["size"].x, room.y / chart["size"].y)
	return [scale_, (size - chart["size"] * scale_) * 0.5]


## The island at a point that can be picked, or -1. Small ones on the chart get a little more room to hit.
func isle_at(p: Vector2) -> int:
	if chart.is_empty():
		return -1
	var fit := _fit()
	var best := -1
	var near := INF
	for i in chart["isles"].size():
		var isle: Dictionary = chart["isles"][i]
		var d: float = p.distance_to(fit[1] + isle["at"] * fit[0]) - maxf(isle["r"] * fit[0], 8.0)
		if isle["start"] and d < 4.0 and d < near:
			near = d
			best = i
	return best


func _gui_input(e: InputEvent) -> void:
	if not picking:
		return
	if e is InputEventMouseMotion:
		_point_at(isle_at(e.position))
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := isle_at(e.position)
		if i >= 0:
			accept_event()
			chosen.emit(i)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_point_at(-1)


func _point_at(i: int) -> void:
	if i == _over:
		return
	_over = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if i >= 0 else CURSOR_ARROW
	queue_redraw()


func _draw() -> void:
	draw_style_box(UiTheme.box(SEA, UiTheme.ROUND_IN, 0, UiTheme.FRAME), Rect2(Vector2.ZERO, size))
	for k in range(1, 6):  # the lines of a chart
		draw_line(Vector2(size.x * k / 6.0, 1), Vector2(size.x * k / 6.0, size.y - 1), Color(1, 1, 1, 0.07))
		draw_line(Vector2(1, size.y * k / 6.0), Vector2(size.x - 1, size.y * k / 6.0), Color(1, 1, 1, 0.07))
	if chart.is_empty():
		return
	var fit := _fit()
	var scale_: float = fit[0]
	var off: Vector2 = fit[1]
	for k: int in [_over, home] if picking else []:  # a pale ring round the one pointed at and the one picked
		if k >= 0:
			var isle: Dictionary = chart["isles"][k]
			_blob(off + isle["at"] * scale_, maxf(isle["r"] * scale_, 3.0) + 8.0, hash(isle["name"]), Color(1, 1, 1, 0.9 if k == home else 0.6))
	for i: Dictionary in chart["isles"]:
		var at: Vector2 = off + i["at"] * scale_
		var r: float = maxf(i["r"] * scale_, 3.0)
		var dice := hash(i["name"])
		_blob(at, r * 1.0 + 4.0, dice, Color(SHALLOW, 0.65))
		_blob(at, r, dice, SAND)
		_blob(at, r - maxf(1.0, r * 0.1), dice, JADE if i["east"] else LAND)
		if r > 5.0:
			_blob(at + Vector2.from_angle(dice % 7) * r * 0.36, r * 0.36, dice + 3, WOODS)
			_blob(at + Vector2.from_angle(dice % 7 + 2.4) * r * 0.36, r * 0.27, dice + 5, ROCK)
	for i in chart["isles"].size():
		var spot: Vector2 = off + chart["isles"][i]["at"] * scale_
		if i == home or i == host:
			draw_circle(spot, 6.5, Color.WHITE)
			draw_circle(spot, 5.0, home_ink if i == home else host_ink)
		elif picking and chart["isles"][i]["start"]:
			draw_circle(spot, 3.5, Color.WHITE)
	var named := []
	for k: int in [host, home, _over] if picking else []:
		if k >= 0 and k not in named:
			named.append(k)
			_name(chart["isles"][k]["name"], off + chart["isles"][k]["at"] * scale_)


## An island's name on a small sign above its middle, kept inside the chart.
func _name(text: String, at: Vector2) -> void:
	var font := get_theme_default_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
	var box := Rect2(at + Vector2(-wide * 0.5, -31), Vector2(wide, 20))
	box.position = box.position.clamp(Vector2(3, 3), size - box.size - Vector2(3, 3))
	draw_style_box(UiTheme.box(UiTheme.PANEL, 4, 0, UiTheme.FRAME), box)
	draw_string(font, box.position + Vector2(6, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiTheme.INK)


func _blob(at: Vector2, r: float, dice: int, c: Color) -> void:
	var p := PackedVector2Array()
	for k in 28:
		var a := k * TAU / 28.0
		p.append(at + Vector2.from_angle(a) * r * (0.9 + 0.12 * sin(a * 2.0 + dice % 11) + 0.08 * sin(a * 3.0 + dice % 17) + 0.05 * sin(a * 5.0 + dice % 5)))
	draw_colored_polygon(p, c)


## A shape of an archipelago as a small picture for its button: how the large islands lie.
class Mark extends Control:
	const SPOTS := {
		"ring": [Vector2(-1, 0), Vector2(-0.3, -0.95), Vector2(0.8, -0.6), Vector2(0.8, 0.6), Vector2(-0.3, 0.95)],
		"crescent": [Vector2(-0.9, 0), Vector2(-0.5, -0.8), Vector2(-0.5, 0.8), Vector2(0.45, -0.95), Vector2(0.45, 0.95)],
		"star": [Vector2(0, 0), Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.8), Vector2(-0.8, 0.8)],
		"chain": [Vector2(-1, 0.9), Vector2(-0.6, 0.25), Vector2(0, 0), Vector2(0.6, -0.25), Vector2(1, -0.9)],
		"scattered": [Vector2(-0.9, 0.3), Vector2(-0.2, -0.9), Vector2(0.9, -0.3), Vector2(0.15, 0.35), Vector2(0.7, 1.0)],
		"center": [Vector2(-0.45, 0.1), Vector2(0.1, -0.4), Vector2(0.45, 0.2), Vector2(0, 0.55), Vector2(-0.15, 0.0)],
	}
	var shape := "ring"
	var ink := Color.WHITE

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		for k in SPOTS[shape].size():
			draw_circle(size * 0.5 + SPOTS[shape][k] * r * 0.74, r * (0.24 if k else 0.3), ink)
