extends PanelContainer
## The small map, bottom left: on the edge of the screen, over the bar only where that reaches under it (user, 2026-12-23: "add a minimap on the bottom left, with islands and mark
## islands with a color a player has settled"): every island, those that are settled in the colour of their player; harbours,
## ships and soldiers; a frame round what the camera sees. Click or drag on it to go there.
## Use it with `const Minimap := preload("res://scripts/minimap.gd")`.

const HoverCard := preload("res://scripts/hover_card.gd")
const Conquest := preload("res://scripts/conquest.gd")
const Texts := preload("res://scripts/texts.gd")
const MOST := Vector2(188.0, 176.0)  # the longest it gets ...
const LOW := Vector2(212.0, 90.0)    # ... and for a map much wider than high
const PIN := 15.0                    # how big the signs of lighthouses, lairs and wrecks are
const SITE_ICONS := {"lighthouse": "lighthouse", "lair": "telchines_lair"}
const FINE := 2.0                    # points of the picture to one of the screen
const ROWS := 24                     # rows of it worked out in a frame
const EVERY := 4                     # frames until the marks are drawn again when nothing on it hurries
const COLOURS := {
	World.T.DEEP: Color("1d4257"), World.T.SHALLOW: Color("2f6478"), World.T.SAND: Color("e2cf9c"), World.T.GRASS: Color("a3ab58"),
	World.T.FOREST: Color("6f8a46"), World.T.ROCK: Color("9a958c"), World.T.RIVER: Color("4fa3b8"),
}
const JADE := {World.T.GRASS: Color("86ac64"), World.T.FOREST: Color("4d8450"), World.T.SAND: Color("dcd2ae")}

var game: Node
var hud: CanvasLayer
var face := TextureRect.new()
var marks := Control.new()
var _img: Image
var _tex: ImageTexture
var _row := 0            # the next row to work out
var _for: World          # the world it is drawn for, and ...
var _shape := []         # ... which of its maps
var _owners: ImageTexture
var _owned := []
var _held := false       # the button went down on it
var _pulse := false      # something on it beats: a siege, a wreck
var _seen: Transform3D   # the camera when the marks were last drawn
var _seen_size := 0.0


func setup(g: Node, h: CanvasLayer) -> void:
	game = g
	hud = h
	anchor_top = 1
	anchor_bottom = 1
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_theme_stylebox_override("panel", UiTheme.panel(6))
	set_meta("card_side", SIDE_RIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/minimap.gdshader")
	face.material = mat
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_SCALE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.clip_contents = true
	marks.draw.connect(_draw_marks)
	add_child(marks)
	hud.card.on(self, _card)


## Points of the map to one unit of the world.
func scale_of() -> float:
	return face.custom_minimum_size.x / maxf(game.world.plane_size().x, 1.0)


func to_map(p: Vector2) -> Vector2:
	return p * scale_of()


func to_world(p: Vector2) -> Vector2:
	return (p / scale_of()).clamp(Vector2.ZERO, game.world.plane_size())


func _process(_dt: float) -> void:
	if game == null or game.world == null or game.world.cols == 0:
		return
	var w: World = game.world
	if _for != w or _shape != [w.cols, w.rows, w.map_seed, w.map]:
		_start(w)
	if _row < _img.get_height():
		_go_on(w)
	_colour(w)
	# on the edge, over the bar or the building menu where that is as wide
	var bar: Control = hud.bar.row
	var room: float = 10.0 if bar.get_global_rect().position.x >= 10.0 + size.x + 4.0 else hud.bar.foot() + 8.0
	var menu: Control = hud.bar.menu if hud.bar.menu.visible else hud.bar.settle if hud.bar.settle.visible else null
	if menu and menu.get_global_rect().position.x < global_position.x + size.x + 6.0:
		room = hud.play.size.y - menu.position.y + 8.0
	offset_left = 10.0
	offset_bottom = -room
	offset_top = offset_bottom - get_combined_minimum_size().y
	# Ships and soldiers cross a point of it in some seconds: so often is enough for them. The camera's
	# frame goes along with every picture.
	var rig: CameraRig = game.rig
	if _seen != rig.cam.global_transform or _seen_size != rig.cam.size or Engine.get_process_frames() % (2 if _pulse else EVERY) == 0:
		_seen = rig.cam.global_transform
		_seen_size = rig.cam.size
		marks.queue_redraw()


func _start(w: World) -> void:
	_for = w
	_shape = [w.cols, w.rows, w.map_seed, w.map.duplicate()]
	var plane := w.plane_size()
	var room := LOW if plane.x > plane.y * 1.8 else MOST
	var by := minf(room.x / plane.x, room.y / plane.y)
	face.custom_minimum_size = (plane * by).round()
	marks.custom_minimum_size = face.custom_minimum_size
	var n := Vector2i(face.custom_minimum_size * FINE)
	_img = Image.create(n.x, n.y, false, Image.FORMAT_RGBA8)
	_img.fill(Color(COLOURS[World.T.DEEP], 0.0))
	_tex = ImageTexture.create_from_image(_img)
	face.texture = _tex
	_row = 0
	_owned = []
	reset_size()


## Some more rows of the land. An island's number goes into the alpha, counted from 1.
func _go_on(w: World) -> void:
	var n := _img.get_size()
	for y in range(_row, mini(_row + ROWS, n.y)):
		var ty := int((y + 0.5) * w.rows / n.y)
		for x in n.x:
			var h := Vector2i(int((x + 0.5) * w.cols / n.x), ty)
			var i: int = w.island.get(h, -1)
			var t: int = World.T.SAND if w.sites.has(h) else w.terrain.get(h, World.T.DEEP)
			var c: Color = JADE.get(t, COLOURS[t]) if i >= 0 and w.region(i) == "east" else COLOURS[t]
			if i >= 0 and w.level.get(h, 0) > 3:
				c = c.lightened(minf((w.level[h] - 3) * 0.025, 0.3))
			c.a = (i + 1) / 255.0
			_img.set_pixel(x, y, c)
	_row += ROWS
	_tex.update(_img)


## The colours of those who hold the islands, when that has changed.
func _colour(w: World) -> void:
	var now := []
	for i in w.islands.size():
		now.append(game.colour_of(w.owner(i)))
	if now == _owned:
		return
	_owned = now
	var img := Image.create(64, 1, false, Image.FORMAT_RGBA8)
	for i in mini(now.size(), 64):
		img.set_pixel(i, 0, now[i])
	_owners = ImageTexture.create_from_image(img)
	face.material.set_shader_parameter("owners", _owners)


func _draw_marks() -> void:
	var w: World = game.world
	var mine: Color = game.colour_of("player")
	var theirs: Color = game.colour_of("rival")
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	_pulse = false
	for b: Dictionary in game.conquest.ours + game.conquest.theirs:  # harbours
		var p := to_map(w.gate(b))
		if b.get("foes", 0) or b.get("siege", 0.0) > 0.0:
			_pulse = true
			marks.draw_arc(p, 5.0 + beat * 3.0, 0, TAU, 20, Color(1, 1, 1, 0.9), 1.6, true)
		marks.draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5, 5)), Color("2a2226"))
		marks.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color("fff6df"))
	var men: Array = game.army.squads.filter(func(s: Squad) -> bool: return s.aboard == null and s.hp > 0.0)
	for s: Squad in men:  # the Telchines under the signs: that of their lair stands for its guards
		if s.side not in ["player", "rival"]:
			_dot(to_map(s.plane_pos()), 2.6, Color("1f1b1d"), true)
	for m: Array in _pins():
		if m[2].a > 0.0:  # held: in the colour of its player
			marks.draw_circle(m[0], PIN * 0.5 + 1.5, m[2], true, -1.0, true)
		marks.draw_texture_rect(m[1], Rect2(m[0] - Vector2.ONE * PIN * 0.5, Vector2.ONE * PIN), false)
		if m[4]:
			_pulse = true
			marks.draw_arc(m[0], PIN * 0.5 + 1.0 + beat * 3.0, 0, TAU, 20, Color(1, 1, 1, 0.9), 1.6, true)
	for s: Ship in game.fleet.ships:
		_dot(to_map(s.plane_pos()), 1.9, mine if not s.is_enemy() else Color("1f1b1d") if s.is_wild() else theirs)
	for s: Squad in men:
		if s.side in ["player", "rival"]:
			_dot(to_map(s.plane_pos()), 2.6, mine if s.side == "player" else theirs, true)
	# what the camera sees
	var see := PackedVector2Array()
	var screen: Vector2 = hud.play.size
	for c: Vector2 in [Vector2.ZERO, Vector2(screen.x, 0), screen, Vector2(0, screen.y), Vector2.ZERO]:
		var g: Vector3 = game.rig.ground_at(c)
		if g != Vector3.INF:
			see.append(to_map(Vector2(g.x, g.z)))
	if see.size() == 5:
		var least := 7.0  # so that it can still be seen when the camera is close
		var mid := (see[0] + see[2]) * 0.5
		if see[0].distance_to(see[1]) < least:
			var grow := least / maxf(see[0].distance_to(see[1]), 0.01)
			for k in see.size():
				see[k] = mid + (see[k] - mid) * grow
		marks.draw_polyline(see, Color(0, 0, 0, 0.55), 3.0, true)
		marks.draw_polyline(see, Color.WHITE, 1.4, true)


## The signs of what lies out at sea: [where on the small map, picture, colour behind it, the site or wreck, whether it is fought
## for or new]. One at the edge stands a little further in, so that it is whole, with the ring that beats round it.
func _pins() -> Array:
	var out := []
	var room := Vector2.ONE * (PIN * 0.5 + 5.0)
	var end: Vector2 = (marks.custom_minimum_size - room).max(room)
	for o: Dictionary in game.places.sites():
		if o["kind"] == "lair" and World.post_model(o).is_empty():
			continue  # a bare rock so far
		var st: Dictionary = game.places.state(o)
		var lair: bool = o["kind"] == "lair"
		out.append([to_map(o["center"]).clamp(room, end), Art.icon(SITE_ICONS[o["kind"]], int(PIN)), game.colour_of(st["owner"] if not lair else "pirates" if game.telchines.alive() else ""), o,
			not game.telchines.loot().is_empty() if lair else st["bar"] > 0.0])
	for w: Dictionary in game.places.wrecks():
		out.append([to_map(Vector2(w["x"], w["z"])).clamp(room, end), Art.icon("shipwreck", int(PIN)), Color("3a2622"), w, true])
	return out


## The sign under a point of the small map, [] if none.
func _pin_at(p: Vector2) -> Array:
	var best := []
	for m: Array in _pins():
		if p.distance_to(m[0]) <= PIN * 0.6 and (best.is_empty() or p.distance_to(m[0]) < p.distance_to(best[0])):
			best = m
	return best


func _dot(p: Vector2, r: float, c: Color, edge := false) -> void:
	if edge:  # soldiers: a small diamond
		for q: Array in [[r + 1.2, Color("fff6df")], [r, c]]:
			marks.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -q[0]), p + Vector2(q[0], 0), p + Vector2(0, q[0]), p + Vector2(-q[0], 0)]), q[1])
		return
	marks.draw_circle(p, r + 1.0, Color("fff6df"))
	marks.draw_circle(p, r, c)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_held = e.pressed
		if e.pressed:
			var pin := _pin_at(e.position - marks.position)
			_go_there(pin[0] + marks.position if pin else e.position)
		accept_event()
	elif e is InputEventMouseMotion and _held:
		_go_there(e.position)
		accept_event()


func _go_there(p: Vector2) -> void:
	game.look(to_world(p - marks.position), game.rig.dist)


## The island under the mouse and who holds it.
func _card() -> Dictionary:
	var pin := _pin_at(get_local_mouse_position() - marks.position)
	if pin and pin[3].has("kind"):
		return HoverCard.plain(pin[3]["name"], " ".join(game.places.about(pin[3])).strip_edges() + " Click to go there.")
	if pin:
		return HoverCard.plain(Texts.ui("wreck")[0], "%d %s. %s Click to go there." % [pin[3]["n"], Texts.good_name(pin[3]["good"]).to_lower(), Texts.ui("wreck")[1]])
	var h := Tile.from_plane(to_world(get_local_mouse_position() - marks.position))
	var i: int = game.world.island.get(h, -1)
	if i < 0:
		return HoverCard.plain("Map", "Click or drag to go there. Settled islands have the colour of their player.")
	return HoverCard.plain(game.world.islands[i]["name"], game.world.owner_text(i).left(1).to_upper() + game.world.owner_text(i).substr(1) + ". Click to go there.")
