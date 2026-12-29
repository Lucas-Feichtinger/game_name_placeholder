extends PanelContainer
## The battle menu, bottom right, while soldiers of yours are picked (user, 2026-12-23: "a battle menu should be on the
## bottom right so the player can interact with the squads selected and give them orders"): a card for every squad, the
## orders, the formations. Each has a key (Keys, group "Soldiers") and a card that explains it.
## Use it with `const BattleMenu := preload("res://scripts/battle_menu.gd")`.

const Keys := preload("res://scripts/keys.gd")
const HoverCard := preload("res://scripts/hover_card.gd")
const ORDERS := ["charge", "hold", "free", "follow", "back"]
const FORMS := ["line", "wall", "loose", "wedge"]
const WIDE := 62.0
const CARDS := 5      # squads in a row

var game: Node
var hud: CanvasLayer
var order_buttons := {}
var form_buttons := {}
var fire_button: Deed
var practice := Button.new()
var _cards := GridContainer.new()
var _head := UiTheme.title("", 15)
var _shown := []
var _live := []       # [squad, card, strength, label]


## A picture drawn in the ink of the panel over a word.
class Deed extends Button:
	var what := ""
	var word := ""

	func _init(what_: String, word_: String) -> void:
		what = what_
		word = word_
		custom_minimum_size = Vector2(WIDE, 56)
		focus_mode = Control.FOCUS_NONE
		toggle_mode = true

	func _draw() -> void:
		var ink := get_theme_color("font_disabled_color" if disabled else "font_pressed_color" if button_pressed else "font_color", "Button")
		var f := get_theme_font("font", "Button")
		draw_string(f, Vector2(0, size.y - 8), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, ink)
		draw_set_transform(Vector2(size.x * 0.5, 22), 0.0, Vector2.ONE)
		_picture(ink, Color(ink, 0.45))

	func _arrow(a: Vector2, b: Vector2, ink: Color, w := 2.5) -> void:
		var d := (b - a).normalized()
		var n := d.orthogonal()
		draw_line(a, b - d * 4.0, ink, w, true)
		draw_colored_polygon(PackedVector2Array([b, b - d * 7.0 + n * 5.0, b - d * 7.0 - n * 5.0]), ink)

	func _men(form: String, ink: Color, shields := false) -> void:
		for i in 8:
			var p := Squad.place(i, 8, form)
			var k: float = {"line": 20.0, "wall": 20.0, "loose": 13.0, "wedge": 12.5}[form]
			var at := Vector2(p.x, -p.y - (0.4 if form == "wedge" else 0.0)) * k
			draw_circle(at, 2.7, ink, true, -1.0, true)
			if shields:
				draw_arc(at + Vector2(0, 0.6), 5.2, -PI * 0.88, -PI * 0.12, 8, ink, 1.8, true)

	func _picture(ink: Color, faint: Color) -> void:
		match what:
			"line": _men("line", ink)
			"wall": _men("wall", ink, true)
			"loose": _men("loose", ink)
			"wedge": _men("wedge", ink)
			"charge":
				for x: float in [-10.0, 0.0, 10.0]:
					_arrow(Vector2(x, 11 - absf(x) * 0.2), Vector2(x, -12 + absf(x) * 0.5), ink)
			"hold":
				draw_circle(Vector2.ZERO, 11.0, ink, false, 2.5, true)
				draw_line(Vector2(-4.5, 6), Vector2(0, -6), ink, 2.5, true)
				draw_line(Vector2(4.5, 6), Vector2(0, -6), ink, 2.5, true)
			"free":
				for s: float in [-1.0, 1.0]:  # two crossed swords
					draw_line(Vector2(-9 * s, -10), Vector2(8 * s, 9), ink, 2.5, true)
					draw_line(Vector2(9.5 * s, 3), Vector2(3 * s, 9), ink, 2.5, true)
			"follow":
				draw_circle(Vector2(0, -9), 3.5, ink, true, -1.0, true)
				for x: float in [-9.0, 0.0, 9.0]:
					draw_circle(Vector2(x, 10), 2.7, faint, true, -1.0, true)
				_arrow(Vector2(0, 6), Vector2(0, -4), ink)
			"back":
				draw_arc(Vector2(0, -2), 8.0, -PI, 0.0, 12, ink, 2.5, true)
				draw_line(Vector2(8, -2), Vector2(8, 8), ink, 2.5, true)
				_arrow(Vector2(-8, -2), Vector2(-8, 12), ink)
			"fire":
				draw_arc(Vector2(-6, 0), 12.0, -PI * 0.42, PI * 0.42, 14, ink, 2.5, true)
				var top := Vector2(-6, 0) + Vector2.from_angle(-PI * 0.42) * 12.0
				draw_line(top, Vector2(top.x, -top.y), faint, 1.5, true)
				_arrow(Vector2(-8, 0), Vector2(13, 0), ink, 2.0)
				if button_pressed:
					draw_line(Vector2(-13, 12), Vector2(13, -12), ink, 3.0, true)


func setup(g: Node, h: CanvasLayer) -> void:
	game = g
	hud = h
	visible = false
	set_meta("card_side", SIDE_LEFT)
	add_theme_stylebox_override("panel", UiTheme.panel(11, true))
	for a: String in ["anchor_left", "anchor_right", "anchor_top", "anchor_bottom"]:
		set(a, 1.0)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	mouse_force_pass_scroll_events = false
	var col := UiTheme.column(7)
	add_child(col)
	var top := UiTheme.row(6)
	col.add_child(top)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_head)
	practice = UiTheme.button("Practice fight", func() -> void: game.practice_fight())
	practice.add_theme_font_size_override("font_size", 12)
	top.add_child(practice)
	hud.card.on(practice, func() -> Dictionary: return hud.card.ui("practice"))
	var all := UiTheme.button("All", func() -> void: game.pick_army())
	all.add_theme_font_size_override("font_size", 12)
	top.add_child(all)
	hud.card.on(all, func() -> Dictionary: return hud.card.ui("army"))
	_cards.columns = CARDS
	_cards.add_theme_constant_override("h_separation", 5)
	_cards.add_theme_constant_override("v_separation", 5)
	col.add_child(_cards)
	col.add_child(UiTheme.rule())
	var row := UiTheme.row(5)
	col.add_child(row)
	for id: String in ORDERS:
		order_buttons[id] = _deed(id, "order_" + id, func() -> void: game.give_order(id), row)
	row = UiTheme.row(5)
	col.add_child(row)
	for id: String in FORMS:
		form_buttons[id] = _deed(id, "form_" + id, func() -> void: game.give_form(id), row)
	fire_button = _deed("fire", "order_fire", func() -> void: game.toggle_fire(), row)


func _deed(what: String, id: String, act: Callable, into: Control) -> Deed:
	var b := Deed.new(what, hud.card.ui(id)["name"])
	b.pressed.connect(func() -> void:
		act.call()
		refresh())
	into.add_child(b)
	hud.card.on(b, func() -> Dictionary: return hud.card.ui(id))
	return b


## Once a second and after every order: who is picked, how they are, what they have been told.
func refresh() -> void:
	var list: Array[Squad] = game._my_squads()
	var was := visible
	visible = not list.is_empty() and not hud.big_open() and not hud.store_panel.visible
	if not visible:
		return
	if list != _shown:
		_lay(list)
	_head.text = list[0].title if list.size() == 1 else "%d squads" % list.size()
	practice.visible = game.economy.sandbox
	for e: Array in _live:
		var s: Squad = e[0]
		e[2].value = s.hp / s.max_hp()
		UiTheme.tint(e[2], UiTheme.GOOD if s.hp > s.max_hp() * 0.5 else UiTheme.BAD)
		e[3].text = str(s.alive())
		e[3].add_theme_color_override("font_color", UiTheme.BAD_INK if game.army.time - s.struck_at < 2.0 else UiTheme.INK)
	for id: String in order_buttons:
		order_buttons[id].set_pressed_no_signal(list.all(func(s: Squad) -> bool: return s.order == id))
		order_buttons[id].queue_redraw()
	for id: String in form_buttons:
		var can := list.filter(func(s: Squad) -> bool: return Squad.can_form(s.kind, id))
		form_buttons[id].disabled = can.is_empty()
		form_buttons[id].set_pressed_no_signal(not can.is_empty() and can.all(func(s: Squad) -> bool: return s.form == id))
		form_buttons[id].queue_redraw()
	var bows := list.filter(func(s: Squad) -> bool: return s.ranged())
	fire_button.disabled = bows.is_empty()
	fire_button.set_pressed_no_signal(not bows.is_empty() and bows.all(func(s: Squad) -> bool: return not s.fire))
	fire_button.queue_redraw()
	seat()
	if not was:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.1)


## In the corner itself, or over the bottom bar where that reaches so far.
func seat() -> void:
	if not is_inside_tree():
		return
	var bar: Control = hud.bar.row
	var wide := get_combined_minimum_size().x
	var over := bar.position.x + bar.size.x > get_viewport_rect().size.x - wide - Hud.GAP * 2.0
	offset_right = -Hud.GAP
	offset_left = -Hud.GAP
	offset_bottom = -(hud.bar.foot() + 8.0 if over else Hud.GAP)
	offset_top = offset_bottom
	reset_size.call_deferred()


## How much of the screen's foot it covers, for the panel above it.
func top() -> float:
	return -offset_bottom + get_combined_minimum_size().y if visible else 0.0


func _lay(list: Array[Squad]) -> void:
	_shown = list.duplicate()
	_live.clear()
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	_cards.visible = list.size() > 1
	for s in list:
		var b := Button.new()
		b.theme_type_variation = "PictureButton"
		b.icon = Art.icon("squad_" + s.kind, 34)
		b.add_theme_constant_override("icon_max_width", 34)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(WIDE, 50)
		b.focus_mode = Control.FOCUS_NONE
		var men := UiTheme.label("", UiTheme.INK, 12)
		men.position = Vector2(41, 12)
		b.add_child(men)
		var m := UiTheme.meter(1.0, UiTheme.GOOD, WIDE - 12.0)
		m.custom_minimum_size.y = 5
		m.position = Vector2(6, 41)
		m.size = Vector2(WIDE - 12.0, 5)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(m)
		b.pressed.connect(func() -> void: game.pick_squad(s, Input.is_key_pressed(KEY_SHIFT)))
		_cards.add_child(b)
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(s.title, "%s. The bar is their strength. Click to pick only this squad, Shift and click to leave it out." % said(s, game.army.time)))
		_live.append([s, b, m, men])


## What a squad is doing, in two or three words.
static func said(s: Squad, now: float) -> String:
	if now - s.struck_at < 2.0:
		return "Struck in the back" if s.struck == "back" else "Struck in the side"
	if s.shock_until > now:
		return "The charge hits home"
	if s.fighting:
		return "Fighting"
	if s.order == "back":
		return "Falling back"
	if s.order == "charge":
		return "Charging"
	if not s.path.is_empty():
		return "Following" if s.order == "follow" else "Marching"
	if s.ranged() and not s.fire:
		return "Holding fire"
	return {"hold": "Holding their ground", "follow": "Following"}.get(s.order, "Standing guard")
