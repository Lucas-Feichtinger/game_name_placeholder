extends Control
## The trade routes on the sea: a line from harbour to harbour with the goods that go along it, those one way above the
## line and those back below. Seen from far out, and at any distance while the trading screen is open. Drawn over the
## picture like the signs, so lines and goods stay readable however small the islands are.

const FROM := 85.0      # camera distance at which they are there ...
const FADE := 15.0      # ... and over how much they come in
const ICON := 24.0
const MOST := 5         # goods shown one way
const KEEP := 10        # frames in which goods and troubles stay as they are; the lines themselves follow the camera

var game: Node
var shown := []         # what the last frame drew: [harbour, harbour, goods there, goods back, state]
var _ways := {}         # [quay, quay] -> the way over the sea
var _gen := -1
var _legs := []         # legs() as of frame _legs_at, for [the picked ship, world.gen] in _legs_of
var _legs_of := []
var _legs_at := 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_priority = 100


func _process(_dt: float) -> void:
	if game.hud and not game.hud.menu.visible:
		queue_redraw()


## Every stretch between two harbours once, whoever sails it: [harbour, harbour, goods there, goods back, state].
## state: 2 the route of the picked ship, 1 all well, 0 something is wrong with it.
func legs() -> Array:
	var trade: Control = game.hud.trade
	var picked: Variant = trade.ship if trade.visible else game.fleet.selected_ship
	var by := {}
	for s: Ship in game.fleet.own_ships():
		if s.kind == "warship" or not game.fleet.route_ok(s):
			continue
		var state := 2 if is_instance_valid(picked) and is_same(picked.stops, s.stops) else 0 if game.fleet.route_problem(s) else 1
		var cast := s.forecast()
		for k in s.stops.size():
			var a: Dictionary = s.stops[k]
			var b: Dictionary = s.stops[(k + 1) % s.stops.size()]
			var ta: Vector2i = a["tiles"][0]
			var tb: Vector2i = b["tiles"][0]
			if ta == tb:
				continue
			var back := tb < ta
			var leg: Array = by.get_or_add([tb, ta] if back else [ta, tb], [b if back else a, a if back else b, {}, {}, 1])
			for g: String in cast[k]["leave"]:
				leg[3 if back else 2][g] = true
			leg[4] = 2 if 2 in [state, leg[4]] else mini(state, leg[4])
	return by.values()


## The way between two harbours. One new one a frame at most: null until its turn has come.
func way(a: Dictionary, b: Dictionary) -> Variant:
	if _gen != game.world.gen:
		_gen = game.world.gen
		_ways.clear()
	var key := [a["tiles"][0], b["tiles"][0]]
	if not _ways.has(key):
		if _made:
			return null
		_made = true
		var from: Vector2 = Tile.to_plane(game.sea.dock(a))
		var points := PackedVector2Array([from])
		points.append_array(game.sea.route(from, Tile.to_plane(game.sea.dock(b))))
		_ways[key] = points
	return _ways[key]


var _made := false


func _draw() -> void:
	shown.clear()
	_made = false
	var rig: CameraRig = game.rig
	var see: float = 1.0 if game.hud and game.hud.trade and game.hud.trade.visible else clampf((rig.dist - FROM) / FADE, 0.0, 1.0)
	if see <= 0.0:
		return
	var goods := []  # over all the lines
	var picked: Ship = game.fleet.selected_ship
	if _legs_of != [picked, game.world.gen] or game.hud.trade.visible or Engine.get_process_frames() - _legs_at >= KEEP:
		_legs = legs()
		_legs_of = [picked, game.world.gen]
		_legs_at = Engine.get_process_frames()
	for leg: Array in _legs:
		var points: Variant = way(leg[0], leg[1])
		if points == null or points.size() < 2:
			continue
		var line := PackedVector2Array()
		var long := 0.0
		for p: Vector2 in points:
			line.append(rig.on_screen(Vector3(p.x, 0.0, p.y)))
			if line.size() > 1:
				long += line[-1].distance_to(line[-2])
		var color: Color = [UiTheme.BAD, UiTheme.PANEL if UiTheme.light else UiTheme.INK, Color(1.0, 0.85, 0.3)][leg[4]]
		draw_polyline(line, Color(0.1, 0.15, 0.17, 0.6 * see), 5.0, true)
		draw_polyline(line, Color(color, see), 2.5, true)
		for end: Vector2 in [line[0], line[-1]]:
			draw_circle(end, 5.0, Color(0.1, 0.15, 0.17, see), true, -1.0, true)
			draw_circle(end, 3.5, Color(color, see), true, -1.0, true)
		goods.append([leg, line, long])
		shown.append(leg)
	for one: Array in goods:
		var mid := _along(one[1], one[2] * 0.5)
		var east: bool = one[1][-1].x >= one[1][0].x
		for side in 2:
			var names: Array = one[0][2 + side].keys().slice(0, MOST)
			if names and one[2] > ICON * 1.6:
				_row(names, mid + Vector2(0, -ICON * 0.8 if side == 0 else ICON * 0.8), east == (side == 0), see)


## Goods side by side on a small plate, an arrow at the end they go to.
func _row(names: Array, at: Vector2, right: bool, see: float) -> void:
	var wide := names.size() * ICON + 14.0
	var box := Rect2(at - Vector2(wide, ICON) * 0.5, Vector2(wide, ICON)).grow(2.0)
	draw_style_box(UiTheme.box(Color(UiTheme.PANEL, 0.9 * see), 7, 0, Color(UiTheme.FRAME, see)), box)
	var x := box.position.x + (3.0 if right else 14.0)
	for g: String in names:
		draw_texture_rect(Art.icon(g, int(ICON)), Rect2(x, at.y - ICON * 0.5, ICON, ICON), false, Color(1, 1, 1, see))
		x += ICON
	var tip := Vector2(box.end.x - 4.0 if right else box.position.x + 4.0, at.y)
	var back := Vector2(-6.0 if right else 6.0, 0.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + back + Vector2(0, 5), tip + back - Vector2(0, 5)]), Color(UiTheme.INK, see))


func _along(line: PackedVector2Array, far: float) -> Vector2:
	for k in range(1, line.size()):
		var leg := line[k - 1].distance_to(line[k])
		if far <= leg and leg > 0.0:
			return line[k - 1].lerp(line[k], far / leg)
		far -= leg
	return line[-1]
