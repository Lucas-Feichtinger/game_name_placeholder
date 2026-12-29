extends Control
## The question in the middle of the screen before something big that can't be undone. The game waits behind it, except
## with two players. Esc, a click beside it or its first button leave everything as it is.
## Use it with `const AskPanel := preload("res://scripts/ask_panel.gd")`.

const Net := preload("res://scripts/net.gd")
const WIDTH := 420.0

var game: Node
var yes: Button
var no: Button
var box := PanelContainer.new()
var _do: Callable
var _speed := 1.0  # what the game goes back to


func setup(g: Node) -> void:
	game = g
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false  # else the wheel would zoom the world behind it
	var shade := ColorRect.new()
	shade.color = GameMenu.SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.mouse_force_pass_scroll_events = false
	box.add_theme_stylebox_override("panel", UiTheme.panel(20, true))
	add_child(box)


## Asks. facts: [[icon, number, what], ...], what is at stake. act is called when the player says yes.
func ask(title: String, text: String, facts: Array, yes_text: String, no_text: String, act: Callable) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var col := UiTheme.column(14)
	box.add_child(col)
	var head := UiTheme.title(title, 22)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	col.add_child(UiTheme.prose(text, WIDTH, UiTheme.INK, 14))
	var row := UiTheme.row(22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for f: Array in facts:
		row.add_child(UiTheme.fact(f[0], f[1], f[2], -1))
	if facts:
		col.add_child(UiTheme.well(row))
	var buttons := UiTheme.row(10)
	no = UiTheme.primary(UiTheme.button(no_text, close))
	yes = UiTheme.button(yes_text, _agree)
	yes.add_theme_color_override("font_color", UiTheme.BAD_INK)
	for b: Button in [no, yes]:
		b.custom_minimum_size.y = 38
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(b)
	col.add_child(buttons)
	_do = act
	if visible:
		return
	_speed = game.speed
	if not Net.on():
		game.set_speed(0.0)
	game.rig.locked = true
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	_do = Callable()
	game.rig.locked = false
	if not Net.on():
		game.set_speed(_speed)


func _agree() -> void:
	var act := _do
	close()
	if act.is_valid():
		act.call()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		close()
