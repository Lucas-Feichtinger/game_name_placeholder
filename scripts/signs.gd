extends Control
## The round signs over the buildings: a red ! where something is wrong, a green arrow on a house that can move up,
## and while Alt is held what every workshop makes, with the goods waiting there as coins. They are drawn over the
## finished picture and not in it, so they stay whole and sharp. Zooming out they shrink much more slowly than the
## town under them; where they would cover each other only some are shown.

const MARK := 0.67         # how big a marker is up close, in tiles ...
const BADGE := 1.02        # ... and the badge of a good
const CLOSE := 32.0        # from this distance on they shrink slower than the town ...
const SLOWER := 0.4        # ... by this power of the distance
const LEAST := [16.0, 25.0]  # never smaller than this (marker, badge), in HUD units
const BIGGEST := 1.5       # how much bigger they get closer up than CLOSE
const PIN := 1.45           # ... the pin with the ore over a free place for a mine
const GIFT := 0.5         # ... and what a house would get from the bakery in hand (the height of its sign)
const THIN_FROM := 90.0    # further out than this they can get in each other's way

const ORE := {"copper": "copper_ore", "tin": "tin", "jade": "jade_stone"}  # what lies in a mine spot -> the good that comes out

var game: Node
var goods := false  # show what is made without Alt (debug and tests)
var marks := []     # [building, "warn" or "up"], problems first
var shown := []     # what the last frame drew: [building, kind, where, size]
var _apart := {}    # kind of list -> [distance, turn of the list, what is left of it]
var _turn := 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_priority = 100  # after the camera has moved


func _process(_dt: float) -> void:
	if game.hud and not game.hud.menu.visible:
		queue_redraw()


## Which buildings need a marker. Called whenever that may have changed.
func update() -> void:
	var bad := []
	var up := []
	for b in game.world.buildings:
		if game.economy.problem(b):
			bad.append([b, "warn"])
		elif b.get("ready", false):
			up.append([b, "up"])
	marks = bad + up
	_turn += 1


## How big a sign is at a camera distance, in HUD units. `units` is how many of them a tile is wide at CLOSE.
static func size_at(dist: float, units: float, tiles: float, least: float) -> float:
	var close := tiles * units
	if dist < CLOSE:
		return close * minf(CLOSE / dist, BIGGEST)
	return maxf(close * pow(CLOSE / dist, SLOWER), least)


func _draw() -> void:
	shown.clear()
	var rig: CameraRig = game.rig
	var units := get_viewport_rect().size.y / (CLOSE * CameraRig.SIZE_PER_DIST)
	var mark := size_at(rig.dist, units, MARK, LEAST[0])
	_mine_pins(size_at(rig.dist, units, PIN, 32.0))
	if game.preview.helps:
		_gifts(size_at(rig.dist, units, GIFT, 15.0))
		return  # the other signs would hide them
	var left := _spread(marks, mark, units, "marks")
	for k in range(left.size() - 1, -1, -1):  # problems last, on top
		var m: Array = left[k]
		if m[1] == "warn" or m[0].get("ready", false):  # not over a house that has just moved up
			_sign(m[0], m[1], Art.sign(m[1]), mark, 0.0)
	if not goods and not Input.is_key_pressed(KEY_ALT):
		return
	var badge := size_at(rig.dist, units, BADGE, LEAST[1])
	var marked := {}
	for m in left:
		marked[m[0]["tiles"][0]] = true
	var makers: Array = game.world.buildings.filter(func(b: Dictionary) -> bool: return game.world.types[b["type"]].has("produce")).map(func(b: Dictionary) -> Array: return [b, "good"])
	for m: Array in _spread(makers, badge, units, "goods"):
		var b: Dictionary = m[0]
		var g: String = game.world.types[b["type"]]["produce"]["out"].keys()[0]
		_sign(b, g, Art.held_badge(g, int(b.get("held", {}).get(g, 0.0)), int(Economy.HOLD)), badge, (badge + mark) * 0.48 if marked.has(b["tiles"][0]) else 0.0)


## A pin with its ore over every free place for a mine (user, 2026-12-22: "add a icon so it is easy to see the mines").
func _mine_pins(across: float) -> void:
	var w: World = game.world
	var seen := get_viewport_rect().grow(across)
	for s in w.mine_spots:
		if s["tiles"].any(func(t: Vector2i) -> bool: return w.occupant.has(t)):
			continue
		if not s.has("top"):
			var c := Tile.center(s["tiles"])
			s["top"] = Vector3(c.x, TerrainChunk.height_at(w, c) + 1.5, c.y)
		var tip: Vector2 = game.rig.on_screen(s["top"])
		if not seen.has_point(tip):
			continue
		var at := tip - Vector2(0, across * 0.72)
		for q: Array in [[0.3, 0.0, Color("3a2622")], [0.21, 0.07, Color("c98a3c")]]:  # the point under the badge, dark round it
			draw_colored_polygon([at + Vector2(-across * q[0], across * 0.36), at + Vector2(across * q[0], across * 0.36), tip - Vector2(0, across * q[1])], q[2])
		draw_circle(at, across * 0.53, Color("3a2622"))
		draw_circle(at, across * 0.5, Color("e08a34"))  # an orange ring: the pale badge alone is lost on pale rock
		draw_texture_rect(Art.badge(ORE[s["ore"]]), Rect2(at - Vector2.ONE * across * 0.44, Vector2.ONE * across * 0.88), false)
		shown.append([s, "spot", at, across])


## Over each house that the building in hand would help: how many people and how much gold it gets.
func _gifts(high: float) -> void:
	var font: Font = get_theme_default_font()
	var size := maxi(8, roundi(high * 0.8))
	for p: Array in game.preview.helps:
		var node: Node3D = p[0].get("node") if is_instance_valid(p[0].get("node")) else null
		var mid := Tile.center(p[0]["tiles"])
		var top: float = node.global_position.y + float(node.get_meta("top", 1.6)) if node else TerrainChunk.height_at(game.world, mid) + 1.6
		var at: Vector2 = game.rig.on_screen(Vector3(mid.x, top + 0.2, mid.y))
		var parts := []  # [icon, text]
		if p[1].get("bonus", 0):
			parts.append(["person%d" % int(p[0].get("tier", 1)), "+%d" % p[1]["bonus"]])
		if p[1].get("tax", 0.0):
			parts.append(["gold", "+" + UiTheme.plain(p[1]["tax"])])
		var wide := high * 0.4
		for q: Array in parts:
			q.append(font.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
			wide += high * 1.05 + q[2]
		var box := Rect2(at - Vector2(wide * 0.5, high * 1.2), Vector2(wide, high * 1.2)).abs()
		if parts.is_empty() or not get_viewport_rect().intersects(box):
			continue
		draw_rect(box.grow(2.0), Color("2c2322"))
		draw_rect(box, Color("4f7a3a"))
		var x := box.position.x + high * 0.15
		for q: Array in parts:
			draw_texture_rect(Art.icon(q[0], 22), Rect2(x, box.position.y + high * 0.1, high, high), false)
			x += high * 1.02
			draw_string(font, Vector2(x, box.position.y + high * 0.6 + size * 0.36), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("fff6dc"))
			x += q[2] + high * 0.03
		shown.append([p[0], "gift", at, wide])


## One sign, `size` across, over a building's roof and `up` higher. A taller picture has its coins on top.
func _sign(b: Dictionary, kind: String, tex: Texture2D, across: float, up: float) -> void:
	if not is_instance_valid(b.get("node")):
		return
	var rig: CameraRig = game.rig
	var node: Node3D = b["node"]
	var at: Vector2 = rig.on_screen(node.global_position + Vector3(0, node.get_meta("top", 1.6) + 0.5, 0)) - Vector2(0, up)
	if not get_viewport_rect().grow(across).has_point(at):
		return
	var tall := across * tex.get_height() / tex.get_width()
	draw_texture_rect(tex, Rect2(at.x - across * 0.5, at.y + across * 0.5 - tall, across, tall), false)
	shown.append([b, kind, at, across])


## Far out: only as many of them as have room next to each other, the first in the list before the others. It goes by
## where the buildings stand and not by the picture, so nothing flickers while the camera moves.
func _spread(list: Array, across: float, units: float, what: String) -> Array:
	var dist: float = game.rig.dist
	if dist < THIN_FROM:
		return list
	var was: Array = _apart.get(what, [0.0, -1, []])
	if was[0] == dist and (was[1] == _turn):
		return was[2]
	var room := across * lerpf(0.8, 2.0, clampf((dist - 130.0) / 300.0, 0.0, 1.0)) / (units * CLOSE / dist)  # in tiles
	var taken := {}
	var out := []
	for m: Array in list:
		var p := Tile.center(m[0]["tiles"]) * Vector2(1.0, 0.7)  # seen from above at a slant
		var cell := Vector2i((p / room).floor())
		var free := true
		for x in range(-1, 2):
			for y in range(-1, 2):
				for q: Vector2 in taken.get(cell + Vector2i(x, y), []):
					free = free and q.distance_to(p) >= room
		if free:
			taken.get_or_add(cell, []).append(p)
			out.append(m)
	_apart[what] = [dist, _turn, out]
	return out
