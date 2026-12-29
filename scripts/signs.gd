extends Control
## The round signs over the buildings: a red ! where something is wrong, a green arrow on a house that can move up,
## and while Alt is held what every workshop makes, with the goods waiting there as coins. They are drawn over the
## finished picture and not in it, so they stay whole and sharp. Zooming out they shrink much more slowly than the
## town under them; where they would cover each other only some are shown.

const Conquest := preload("res://scripts/conquest.gd")
const Keys := preload("res://scripts/keys.gd")
const IsleNames := preload("res://scripts/isle_names.gd")
const MARK := 0.67         # how big a marker is up close, in tiles ...
const BADGE := 1.02        # ... and the badge of a good
const CLOSE := 32.0        # from this distance on they shrink slower than the town ...
const SLOWER := 0.4        # ... by this power of the distance
const LEAST := [16.0, 25.0]  # never smaller than this (marker, badge), in HUD units
const BIGGEST := 1.5       # how much bigger they get closer up than CLOSE
const PIN := 1.45           # ... the pin with the ore over a free place for a mine
const GIFT := 0.5         # ... and what a house would get from the bakery in hand (the height of its sign)
const ROOFS := 14.0        # no roof is higher over its ground than this
const LOOT_ROW := 5         # signs side by side over the goods on the beach of the lair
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
	_harbours(mark)
	_places(mark)
	if game.preview.helps:
		_gifts(size_at(rig.dist, units, GIFT, 15.0))
		return  # the other signs would hide them
	var left := _spread(marks, mark, units, "marks")
	var near := _land_in_view(mark)
	for k in range(left.size() - 1, -1, -1):  # problems last, on top
		var m: Array = left[k]
		if near.has_point(m[0]["tiles"][0]) and (m[1] == "warn" or m[0].get("ready", false)):  # not over a house that has just moved up
			_sign(m[0], m[1], Art.sign(m[1]), mark, 0.0)
	if not goods and not Keys.held("goods"):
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
## They go as the islands' names come in, which tell the ores too (user, 2026-12-23: "hide ore signs when zooming out").
func _mine_pins(across: float) -> void:
	var there := 1.0 - IsleNames.seen(game.rig.dist)
	if there <= 0.0:
		return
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
			draw_colored_polygon([at + Vector2(-across * q[0], across * 0.36), at + Vector2(across * q[0], across * 0.36), tip - Vector2(0, across * q[1])], Color(q[2], there))
		draw_circle(at, across * 0.53, Color(Color("3a2622"), there))
		draw_circle(at, across * 0.5, Color(Color("e08a34"), there))  # an orange ring: the pale badge alone is lost on pale rock
		draw_texture_rect(Art.badge(ORE[s["ore"]]), Rect2(at - Vector2.ONE * across * 0.44, Vector2.ONE * across * 0.88), false, Color(1, 1, 1, there))
		shown.append([s, "spot", at, across])


## Over a harbour whose walls are hurt or that is fought for: how the walls stand, and how far it is taken.
func _harbours(across: float) -> void:
	var hit := func(b: Dictionary) -> bool: return b.has("hp")
	var list: Array = game.conquest.theirs + game.conquest.ours + game.conquest.forts.filter(hit) + game.conquest.their_forts.filter(hit)
	for b: Dictionary in list:
		var hurt: bool = (b["type"] != "warehouse" or Conquest.fortified(b)) and game.conquest.strength(b) < 0.999
		var held: float = b.get("siege", 0.0)
		if not hurt and held <= 0.0:
			continue
		var p := Tile.center(b["tiles"])
		var at: Vector2 = game.rig.on_screen(Vector3(p.x, 4.2, p.y))
		if not get_viewport_rect().grow(across * 2.0).has_point(at):
			continue
		var size_ := Vector2(across * 2.6, maxf(across * 0.26, 6.0))
		var y := at.y
		var bars := []
		if hurt:
			bars.append([game.conquest.strength(b), Color("c9b79a")])
		if held > 0.0:
			bars.append([held, UiTheme.GOOD if b.has("foreign") else UiTheme.BAD])
		for bar: Array in bars:
			var box := Rect2(Vector2(at.x - size_.x * 0.5, y), size_)
			draw_rect(box.grow(2.0), Color("3a2622"))
			draw_rect(Rect2(box.position, Vector2(size_.x * bar[0], size_.y)), bar[1])
			y += size_.y + 5.0
		shown.append([b, "harbour", at, size_.x])


## Over a lighthouse that is being taken: how far it is. Over the lair: how its walls stand while they are broken, or the
## goods on its beach. Over a shipwreck a sign, so that one finds it on the wide sea.
func _places(across: float) -> void:
	for o: Dictionary in game.places.sites():
		var st: Dictionary = game.places.state(o)
		var lair: bool = o["kind"] == "lair"
		var at: Vector2 = game.rig.on_screen(game.places.fire_at(o) + Vector3(0, 3.2 if lair else 2.0, 0))
		var full: float = 0.0 if lair and not game.telchines.alive() else game.telchines.strength() if lair else st["bar"]
		if (full < 1.0 if lair else full > 0.0) and (not lair or game.telchines.alive()) and get_viewport_rect().grow(across * 2.0).has_point(at):
			var box := Rect2(at - Vector2(across * 1.3, 0), Vector2(across * 2.6, maxf(across * 0.26, 6.0)))
			draw_rect(box.grow(2.0), Color("3a2622"))
			draw_rect(Rect2(box.position, box.size * Vector2(full, 1.0)), UiTheme.GOOD if not lair and st["by"] == "player" else UiTheme.BAD)
			shown.append([o, "site", at, box.size.x])
		elif lair and game.telchines.loot():  # every good, in rows over the piles on the beach
			at = game.rig.on_screen(game.places.loot_at(o))
			var goods: Array = game.telchines.loot().keys()
			var rows := ceili(goods.size() / float(LOOT_ROW))
			if get_viewport_rect().grow(across * (rows + LOOT_ROW)).has_point(at):
				for k in goods.size():
					var row := k / LOOT_ROW
					var wide := mini(LOOT_ROW, goods.size() - row * LOOT_ROW)
					draw_texture_rect(Art.badge(goods[k]), Rect2(at + Vector2((k % LOOT_ROW - wide * 0.5) * across * 1.15, (row - rows) * across * 1.15), Vector2.ONE * across * 1.1), false)
				shown.append([o, "loot", at, across])
	for w: Dictionary in game.places.wrecks():
		var at: Vector2 = game.rig.on_screen(Vector3(w["x"], 1.6, w["z"]))
		if get_viewport_rect().grow(across).has_point(at):
			var wide := across * 1.5
			draw_texture_rect(Art.badge(w["good"]), Rect2(at - Vector2(wide * 0.5, wide), Vector2.ONE * wide), false)
			shown.append([w, "wreck", at, wide])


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


## The tiles whose buildings can have a sign in the picture, `across` wide: rather too many than too few. Most of a big
## town is out of view, and to ask the camera about every sign costs much more than this.
func _land_in_view(across: float) -> Rect2i:
	var rig: CameraRig = game.rig
	var seen := get_viewport_rect().grow(across)
	var box := Rect2()
	for corner: Vector2 in [seen.position, Vector2(seen.end.x, seen.position.y), seen.end, Vector2(seen.position.x, seen.end.y)]:
		var at := (corner - rig.picture_offset()) / rig.picture_scale()
		var from := rig.cam.project_ray_origin(at)
		var way := rig.cam.project_ray_normal(at)
		for high: float in [0.0, game.world.land.top + ROOFS]:
			var p := from + way * (high - from.y) / way.y
			box = box.expand(Vector2(p.x, p.z)) if box.size else Rect2(p.x, p.z, 0.001, 0.001)
	return Rect2i((box.position / Tile.SIZE).floor(), (box.size / Tile.SIZE).ceil()).grow(8)  # the biggest building is six tiles long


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
