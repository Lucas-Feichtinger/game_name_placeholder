class_name UiTheme
## The look of everything that lies over the world, and the pieces its panels are made of: smooth, flat panels with
## round corners and a thin frame, little text, pictures and bars instead of lists. The colours come from a palette
## the player picks in the settings: paint() loads one, and the HUD is built again with it (repaint_hud in main.gd).
## Every colour means one thing: CHOSEN is what is picked, GOOD is fine, BAD is a problem or missing.

const FONT := preload("res://assets/fonts/Inter.ttf")
const TITLE_FONT := preload("res://assets/fonts/Cinzel.ttf")
const ROMAN := ["", "I", "II", "III", "IV", "V", "VI"]
const ROUND := 12     # corners of a panel ...
const ROUND_IN := 8   # ... and of what is in it

## name -> the panel and how solid it is, the tint of its buttons, wells and lines, text, soft text, headings, the
## frame, what is picked and the text on it, then fine and a problem, each as a bar and as text.
const PALETTES := {
	"parchment": {"panel": "eddfc2", "solid": 0.97, "veil": "3a2d1c", "ink": "2b2723", "soft": "66583f", "title": "2f2b27", "frame": "3a3733",
		"chosen": "3a3733", "on_chosen": "f8eed8", "good": "5d9433", "good_ink": "3a6a1b", "bad": "c9431f", "bad_ink": "a8290c"},
	"charcoal": {"panel": "1d1e20", "solid": 0.95, "veil": "ffffff", "ink": "f7f4ee", "soft": "b4b3af", "title": "fbeecb", "frame": "68665f",
		"chosen": "eddfc2", "on_chosen": "26241f", "good": "94d472", "good_ink": "a6de87", "bad": "e4633d", "bad_ink": "ff9c7f"},
	"terracotta": {"panel": "15110e", "solid": 0.95, "veil": "ffe9d0", "ink": "f8ecd9", "soft": "bba892", "title": "f6b98f", "frame": "a35a33",
		"chosen": "e6935f", "on_chosen": "2a1408", "good": "a5cf6e", "good_ink": "b4da83", "bad": "e0482f", "bad_ink": "ff9a88"},
}

static var palette := ""
static var light := false  # dark text on a bright panel
static var PANEL: Color
static var INK: Color
static var SOFT: Color
static var TITLE: Color
static var FRAME: Color
static var CHOSEN: Color
static var ON_CHOSEN: Color
static var GOOD: Color
static var GOOD_INK: Color
static var BAD: Color
static var BAD_INK: Color
static var WELL: Color   # buttons and the blocks that hold what belongs together
static var HOVER: Color
static var LINE: Color
static var METER: Color  # a bar that is neither good nor bad: how full a store is
static var _veil: Color
static var _cache := {}


static func _static_init() -> void:
	paint("parchment")


static func paint(name: String) -> void:
	var p: Dictionary = PALETTES[name]
	palette = name
	_cache.clear()
	PANEL = Color(Color(p["panel"]), p["solid"])
	light = PANEL.get_luminance() > 0.5
	_veil = Color(p["veil"])
	INK = Color(p["ink"])
	SOFT = Color(p["soft"])
	TITLE = Color(p["title"])
	FRAME = Color(p["frame"])
	CHOSEN = Color(p["chosen"])
	ON_CHOSEN = Color(p["on_chosen"])
	GOOD = Color(p["good"])
	GOOD_INK = Color(p["good_ink"])
	BAD = Color(p["bad"])
	BAD_INK = Color(p["bad_ink"])
	WELL = veil(0.075)
	HOVER = veil(0.16)
	LINE = veil(0.2 if light else 0.14)
	METER = Color(FRAME if light else SOFT, 0.75)


## The tint that lies over a panel, a share of it: dark on a bright one, light on a dark one.
static func veil(a: float) -> Color:
	return Color(_veil, a)


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = weight(450)
	t.default_font_size = 14
	t.set_stylebox("panel", "PanelContainer", panel(14))
	t.set_stylebox("panel", "TooltipPanel", panel(8))
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 13)

	t.set_type_variation("PictureButton", "Button")  # for a building's picture, which nearly fills it
	for type in ["Button", "PictureButton"]:
		var pad := 4 if type == "PictureButton" else 7
		t.set_stylebox("normal", type, box(WELL, ROUND_IN, pad))
		t.set_stylebox("hover", type, box(HOVER, ROUND_IN, pad, veil(0.45)))
		t.set_stylebox("pressed", type, box(CHOSEN, ROUND_IN, pad, CHOSEN))
		t.set_stylebox("hover_pressed", type, box(CHOSEN.lerp(ON_CHOSEN, 0.12), ROUND_IN, pad, CHOSEN))
		t.set_stylebox("disabled", type, box(veil(0.035), ROUND_IN, pad))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
	t.set_font("font", "Button", weight(550))
	for k in ["font_color", "font_hover_color", "font_focus_color"]:
		t.set_color(k, "Button", INK)
	for k in ["font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(k, "Button", ON_CHOSEN)
	t.set_color("font_disabled_color", "Button", Color(SOFT, 0.6))
	t.set_color("icon_pressed_color", "Button", Color.WHITE)
	t.set_constant("icon_max_width", "Button", 22)

	t.set_stylebox("background", "ProgressBar", box(veil(0.14), 4, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOOD, 4, 0))

	for type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, box(veil(0.06), 4, 4))
		t.set_stylebox("grabber", type, box(veil(0.3), 4, 4))
		t.set_stylebox("grabber_highlight", type, box(veil(0.45), 4, 4))
		t.set_stylebox("grabber_pressed", type, box(veil(0.6), 4, 4))

	for type in ["HSeparator", "VSeparator"]:
		var line := StyleBoxLine.new()
		line.color = LINE
		line.thickness = 1
		line.vertical = type == "VSeparator"
		t.set_stylebox("separator", type, line)
		t.set_constant("separation", type, 9 if type == "HSeparator" else 1)
	return t


# --- surfaces ----------------------------------------------------------------

## What a panel stands on: a flat round field in a thin frame. Big panels (`rich`) get a second, finer line inside
## it that steps back at the corners round a small square, the one ornament there is.
class Ground extends StyleBox:
	const IN := 5.0
	const STEP := 8.0
	var field := StyleBoxFlat.new()
	var line := Color.TRANSPARENT  # of the second line

	func _draw(ci: RID, r: Rect2) -> void:
		field.draw(ci, r)
		if line.a == 0.0:
			return
		var a := r.position + Vector2(IN, IN)
		var b := r.end - Vector2(IN, IN)
		var at := PackedVector2Array()
		for c: Array in [[a, Vector2(1, 1), false], [Vector2(b.x, a.y), Vector2(-1, 1), true], [b, Vector2(-1, -1), false], [Vector2(a.x, b.y), Vector2(1, -1), true]]:
			var p: Vector2 = c[0]
			var into: Vector2 = c[1] * STEP
			var turn := [p + Vector2(0, into.y), p + into, p + Vector2(into.x, 0)]
			if c[2]:
				turn.reverse()
			at.append_array(turn)
			RenderingServer.canvas_item_add_rect(ci, Rect2(p + c[1] * (STEP * 0.42) - Vector2(1.5, 1.5), Vector2(3, 3)), line)
		at.append(at[0])
		RenderingServer.canvas_item_add_polyline(ci, at, [line], 1.0, true)

	func _get_draw_rect(r: Rect2) -> Rect2:
		return r.grow(field.shadow_size + field.shadow_offset.length())

	func _get_minimum_size() -> Vector2:
		return Vector2.ZERO


## The ground of a panel, with `pad` round what it holds.
static func panel(pad: int, rich := false) -> StyleBox:
	var g := Ground.new()
	g.field = box(PANEL, ROUND, 0, FRAME)
	g.field.corner_detail = 12
	g.field.shadow_color = Color(0, 0, 0, 0.26)
	g.field.shadow_size = 12
	g.field.shadow_offset = Vector2(0, 4)
	if rich:
		g.line = Color(FRAME, 0.55)
	g.set_content_margin_all(pad)
	return g


## A solid block that stands on the bottom edge of the screen: a thin frame at its sides, a strong line on top.
static func block(side: int, over: int, under: int) -> StyleBoxFlat:
	var s := box(Color(PANEL, 1.0), 0, 0)
	s.corner_radius_top_left = ROUND
	s.corner_radius_top_right = ROUND
	s.corner_detail = 12
	s.border_color = FRAME
	s.border_width_left = 1
	s.border_width_right = 1
	s.border_width_top = 3
	s.shadow_color = Color(0, 0, 0, 0.26)
	s.shadow_size = 10
	s.content_margin_left = side
	s.content_margin_right = side
	s.content_margin_top = over
	s.content_margin_bottom = under
	return s


## A panel that leans on such a block: round on the far side only, open where the two meet.
static func wing(pad: int, side: int) -> StyleBox:
	var g: Ground = panel(pad)
	if side == SIDE_LEFT:
		g.field.corner_radius_top_right = 0
		g.field.corner_radius_bottom_right = 0
		g.field.border_width_right = 0
	else:
		g.field.corner_radius_top_left = 0
		g.field.corner_radius_bottom_left = 0
		g.field.border_width_left = 0
	return g


## A round box in one colour, with a thin border if it gets one.
static func box(bg: Color, radius := ROUND_IN, pad := 8, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(1)
	return s


## The badge of a tier: a Roman numeral on a round field, n units across.
static func badge(n: int) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(CHOSEN, n / 2, 0, CHOSEN)
	s.corner_detail = 16
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(n, n)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ring := Panel.new()
	var r := box(Color(0, 0, 0, 0), n / 2, 0, Color(ON_CHOSEN, 0.55))
	r.corner_detail = 16
	r.set_expand_margin_all(-3)
	ring.add_theme_stylebox_override("panel", r)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ring)
	var l := title("", n / 2.4)
	l.name = "Numeral"
	l.add_theme_color_override("font_color", ON_CHOSEN)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


# --- words -------------------------------------------------------------------

static func weight(w: int) -> FontVariation:
	var key := "w%d" % w
	if not _cache.has(key):
		var f := FontVariation.new()
		f.base_font = FONT
		f.variation_opentype = {"wght": w}
		_cache[key] = f
	return _cache[key]


static func title(text: String, size := 18) -> Label:
	var l := label(text, TITLE, size)
	var f := FontVariation.new()
	f.base_font = TITLE_FONT
	f.variation_opentype = {"wght": 600}
	l.add_theme_font_override("font", f)
	return l


static func label(text: String, color := INK, size := 14) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func small(text: String, color := SOFT) -> Label:
	return label(text, color, 12)


## Text that runs over several lines, `width` wide.
static func prose(text: String, width: float, color := SOFT, size := 13) -> Label:
	var l := label(text, color, size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


## A heading over a group of cells or rows.
static func section(text: String) -> Label:
	var l := label(text, SOFT, 12)
	l.add_theme_font_override("font", weight(600))
	return l


## A number with a gap at the thousands, so that 12 824 reads at a glance.
static func thousands(n: float) -> String:
	var s := str(absi(int(n)))
	var out := ""
	while s.length() > 3:
		out = "\u2009" + s.right(3) + out
		s = s.left(-3)
	return ("−" if int(n) < 0 else "") + s + out


## A number with its sign: +2.0, −0.5.
static func signed(v: float, digits := 1) -> String:
	return ("+" if v >= 0.0 else "−") + String.num(absf(v), digits).pad_decimals(digits)


## An amount without needless zeros: 4, 0.3.
static func clock(seconds: float) -> String:
	var s := ceili(seconds)
	return "%d:%02d" % [s / 60, s % 60]


static func plain(v: float) -> String:
	return str(snappedf(v, 0.1)).trim_suffix(".0")


# --- pictures ----------------------------------------------------------------

## An icon (Art.icon: a good, person, god, squad, ship or sign), px square, that lets clicks and hovers through to
## what holds it.
static func icon(name: String, px := 22) -> TextureRect:
	var t := picture(Art.icon(name, px), Vector2(px, px))
	t.size = Vector2(px, px)
	return t


## A picture scaled into a box, keeping its shape.
static func picture(tex: Texture2D, box_: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = box_
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# --- pieces of a panel -------------------------------------------------------

static func row(gap := 8) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	return r


static func column(gap := 8) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	return c


## A block inside a panel that holds what belongs together.
static func well(inside: Control, pad := 9) -> PanelContainer:
	var w := PanelContainer.new()
	w.add_theme_stylebox_override("panel", box(WELL, ROUND_IN, pad))
	w.add_child(inside)
	return w


## How every card and panel begins: a picture, a name, the old Greek word for it if there is one, and one sentence.
static func headline(pic: Texture2D, name: String, says: String, width: float, key := "") -> HBoxContainer:
	var head := row(12)
	if pic:
		var p := picture(pic, Vector2(46, 46))
		p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		head.add_child(p)
	var room := width - (58.0 if pic else 0.0)
	var col := column(1)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(col)
	var top := row(8)
	col.add_child(top)
	var l := title(name.get_slice(" (", 0), 17)
	top.add_child(l)
	if " (" in name:
		var old := small(name.get_slice(" (", 1).trim_suffix(")"))
		old.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(old)
	if key:
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(gap)
		top.add_child(cap(key))
	if says:
		col.add_child(prose(says, room))
	return head


## A key of the keyboard.
static func cap(key: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(veil(0.05), 5, 0, Color(FRAME, 0.6))
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.border_width_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(key, INK, 11)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## One fact: an icon, its number and what it counts. `state` colours the number: -1 bad, 0 plain, 1 good.
static func fact(icon_: String, value: String, what := "", state := 0) -> HBoxContainer:
	var r := row(5)
	if icon_:
		r.add_child(icon(icon_, 20))
	if value:
		r.add_child(label(value, [BAD_INK, INK, GOOD_INK][state + 1]))
	if what:
		var w := small(what)
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(w)
	return r


## A bar from 0 to 1.
static func meter(value: float, color := GOOD, wide := 110.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.max_value = 1.0
	p.step = 0.001
	p.value = value
	p.show_percentage = false
	p.custom_minimum_size = Vector2(wide, 7)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint(p, color)
	return p


static func tint(p: ProgressBar, color: Color) -> void:
	if p.get_meta("tint", Color.TRANSPARENT) != color:
		p.set_meta("tint", color)
		p.add_theme_stylebox_override("fill", box(color, 4, 0))


## A short word on a coloured field: how something stands. `state` as in fact().
static func pill(text: String, state := 0) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := small(text)
	l.name = "Word"
	p.add_child(l)
	set_pill(p, text, state)
	return p


static func set_pill(p: PanelContainer, text: String, state: int) -> void:
	var l: Label = p.get_node("Word")
	l.text = text
	p.visible = text != ""
	if p.get_meta("state", 9) == state:
		return
	p.set_meta("state", state)
	var s := box([Color(BAD, 0.2), veil(0.1), Color(GOOD, 0.24)][state + 1], 10, 0)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	l.add_theme_color_override("font_color", [BAD_INK, INK, GOOD_INK][state + 1])


## A line across a panel.
static func rule() -> HSeparator:
	return HSeparator.new()


## A line between the groups of a bar.
static func divide() -> VSeparator:
	return VSeparator.new()


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func button(text: String, act := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if act.is_valid():
		b.pressed.connect(act)
	return b


## Makes a button the one that matters on its page.
static func primary(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", box(CHOSEN, ROUND_IN, 7))
	b.add_theme_stylebox_override("hover", box(CHOSEN.lerp(ON_CHOSEN, 0.18), ROUND_IN, 7))
	b.add_theme_stylebox_override("pressed", box(CHOSEN.lerp(ON_CHOSEN, 0.3), ROUND_IN, 7))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, ON_CHOSEN)
	return b


## The button that closes a panel.
static func shut(act: Callable) -> Button:
	var b := button("✕", act)
	b.custom_minimum_size = Vector2(30, 30)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 13)
	return b
