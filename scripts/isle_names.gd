extends Control
## The islands' names with what grows on them, over the picture when the camera is far out. Like the signs and the lanes
## they are drawn over the finished picture, so they stay readable.

const FROM := 200.0   # camera distance at which they are there ...
const FADE := 40.0    # ... and over how much they come in
const ICON := 20.0
const TEXT := 14
const HoverCard := preload("res://scripts/hover_card.gd")

var game: Node
var shown := []       # what the last frame drew: [island, plate]


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_priority = 100


func _process(_dt: float) -> void:
	if game.hud and not game.hud.menu.visible:
		queue_redraw()


## How clearly they show at a camera distance: 0 not at all, 1 fully.
static func seen(dist: float) -> float:
	return clampf((dist - FROM) / FADE, 0.0, 1.0)


func _draw() -> void:
	shown.clear()
	var see := seen(game.rig.dist)
	if see <= 0.0:
		return
	for i in game.world.islands.size():
		var isle: Dictionary = game.world.islands[i]
		var at: Vector2 = game.rig.on_screen(Vector3(isle["center"].x, 0.0, isle["center"].y)).round()
		var wide: float = UiTheme.TITLE_FONT.get_string_size(isle["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT).x
		var goods: Array = isle["fertility"]
		var box := Rect2(at, Vector2.ZERO).grow_individual(maxf(wide, goods.size() * ICON) * 0.5 + 7.0, 22.0, maxf(wide, goods.size() * ICON) * 0.5 + 7.0, 24.0)
		if not get_viewport_rect().intersects(box):
			continue
		var mine: bool = game.world.is_mine(i)
		draw_style_box(UiTheme.box(Color(UiTheme.CHOSEN if mine else UiTheme.PANEL, 0.88 * see), 7, 0, Color(UiTheme.FRAME, see)), box)
		draw_string(UiTheme.TITLE_FONT, at + Vector2(-wide * 0.5, -6.0), isle["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, Color(UiTheme.ON_CHOSEN if mine else UiTheme.INK, see))
		var holder: Color = game.colour_of(game.world.owner(i))
		if holder.a > 0.0:  # a stripe in the colour of its player
			draw_rect(Rect2(box.position + Vector2(6, -2), Vector2(box.size.x - 12, 5)), Color(holder, see))
		var x := at.x - goods.size() * ICON * 0.5
		for f: String in goods:
			draw_texture_rect(Art.icon(HoverCard.GROWS.get(f, f), int(ICON)), Rect2(x, at.y, ICON, ICON), false, Color(1, 1, 1, see))
			x += ICON
		shown.append([i, box])
