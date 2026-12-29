extends VBoxContainer
## The page "Multiplayer" of the home screen and the game menu: open a game to a friend, or join theirs by its address.
## Use it with `const MultiPage := preload("res://scripts/multi_page.gd")`.

const Net := preload("res://scripts/net.gd")
const MapSketch := preload("res://scripts/map_sketch.gd")
const Texts := preload("res://scripts/texts.gd")
const HoverCard := preload("res://scripts/hover_card.gd")

var menu: GameMenu
var game: Node      # main.gd, or home.gd on the home screen
var address := LineEdit.new()
var join_button: Button
var _says := UiTheme.prose("", 600.0)
var _live := VBoxContainer.new()
var _form := UiTheme.column(14)  # the home screen: open a game or join one
var _where := UiTheme.row(20)    # ... and then, for the one who joins: which island
var _chart := MapSketch.new()
var _about := UiTheme.column(8)
var take_button: Button
var _want := -1                  # the island clicked on


func setup(m: GameMenu) -> Control:
	menu = m
	game = m.game
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var net := Net.get_or_make(game.get_tree())
	if m.home:
		add_child(_form)
		_home()
		_choose()
		if not net.begin.is_connected(_begin):
			net.begin.connect(_begin)
	else:
		_live.add_theme_constant_override("separation", 12)
		add_child(_live)
	add_child(_says)
	net.changed.connect(refresh)
	tree_exiting.connect(func() -> void:
		if is_instance_valid(net) and net.changed.is_connected(refresh):
			net.changed.disconnect(refresh)
		if is_instance_valid(net) and net.begin.is_connected(_begin):
			net.begin.disconnect(_begin))
	refresh()
	return self


func _begin(next: Dictionary) -> void:
	game.start(next)


# --- the home screen ------------------------------------------------------------------------

func _home() -> void:
	var name_ := _field(Net.here.my_name, 18)
	name_.text_changed.connect(func(t: String) -> void:
		Net.here.my_name = t.strip_edges() if t.strip_edges() else "Player"
		Net.remember("name", Net.here.my_name))
	_form.add_child(_row("Your name", "What the other player sees.", [name_]))
	_form.add_child(_row("Your colour", "For your islands on the map and your soldiers. If both choose the same, the guest gets another.", [colours()]))
	_form.add_child(UiTheme.rule())
	_form.add_child(UiTheme.title("Host", 17))
	var fresh := UiTheme.button("New game", func() -> void:
		Net.open_next = true
		game.new_game())
	var saved := UiTheme.button("Load game", func() -> void:
		Net.open_next = true
		menu.show_page("load"))
	saved.disabled = SaveGame.all().is_empty()
	_form.add_child(_row("Open a game", "You choose the islands and the rules. The game shows the address your friend needs.", [fresh, saved]))
	_form.add_child(UiTheme.rule())
	_form.add_child(UiTheme.title("Join", 17))
	address = _field(Net.remembered("address", ""), 40)
	address.placeholder_text = "25.12.34.56"
	address.custom_minimum_size.x = 190
	address.text_submitted.connect(func(_t: String) -> void: _join())
	join_button = UiTheme.primary(UiTheme.button("Join", _join))
	_form.add_child(_row("Address of your friend", "Their game shows it as soon as it is open.", [address, join_button]))


## Which island to start on: the host's chart, and beside it what the one clicked on is like.
func _choose() -> void:
	_where.visible = false
	add_child(_where)
	_chart.custom_minimum_size = Vector2(330, 330)
	_chart.picking = true
	_chart.home = -1
	_chart.chosen.connect(func(i: int) -> void:
		_want = i
		refresh())
	_where.add_child(_chart)
	var col := UiTheme.column(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_where.add_child(col)
	_about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_about)
	take_button = UiTheme.primary(UiTheme.button("Start here", func() -> void: Net.here.pick(_want)))
	var leave := UiTheme.button("Cancel", func() -> void: Net.here.stop())
	for b: Button in [take_button, leave]:
		b.custom_minimum_size.y = 40
		col.add_child(b)


func _show_choice(net: Node) -> void:
	if not is_same(_chart.chart, net.chart):
		_chart.show_map(net.chart)
		_chart.host = net.chart["host"]
		_chart.home_ink = net.chart["inks"][0]
		_chart.host_ink = net.chart["inks"][1]
	var isles: Array = net.chart["isles"]
	if _want >= isles.size() or (_want >= 0 and not isles[_want]["start"]):  # taken meanwhile
		_want = -1
	_chart.home = _want
	_chart.queue_redraw()
	for c in _about.get_children():
		_about.remove_child(c)
		c.queue_free()
	take_button.disabled = _want < 0 or net.picked
	take_button.text = "Getting the islands ..." if net.picked else "Start here"
	_about.add_child(UiTheme.title("Pick your island" if _want < 0 else isles[_want]["name"], 20))
	if _want < 0:
		_about.add_child(UiTheme.prose("Click an island with a white dot. %s started on the one with its name." % net.other, 270.0))
		return
	_about.add_child(UiTheme.small(["Large island", "Medium island", "Small island"][isles[_want]["class"]]))
	_about.add_child(UiTheme.label("What grows here", UiTheme.INK, 15))
	var grows := HFlowContainer.new()
	for g: String in isles[_want]["grows"] + net.chart["thera"].filter(func(f: String) -> bool: return f not in isles[_want]["grows"]):
		var one := UiTheme.row(4)
		one.add_child(UiTheme.icon(g, 24))
		one.add_child(UiTheme.small(Texts.good_name(g)))
		one.custom_minimum_size.x = 125
		grows.add_child(one)
	_about.add_child(grows)


func _join() -> void:
	if Net.here.state in [Net.JOINING, Net.LOADING]:
		Net.here.stop()
		return
	Net.remember("address", address.text.strip_edges())
	Net.here.join(address.text)


func _row(name_: String, about: String, right: Array) -> Control:
	var row := UiTheme.row(10)
	var col := UiTheme.column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(UiTheme.label(name_, UiTheme.INK, 15))
	var p := UiTheme.small(about)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(p)
	row.add_child(col)
	for c: Control in right:
		c.custom_minimum_size = Vector2(maxf(c.custom_minimum_size.x, 110), 38)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(c)
	return row


static func _field(text: String, most: int) -> LineEdit:
	var f := LineEdit.new()
	f.text = text
	f.max_length = most
	for look: String in ["normal", "focus"]:
		f.add_theme_stylebox_override(look, UiTheme.box(UiTheme.WELL, UiTheme.ROUND_IN, 6, UiTheme.FRAME if look == "focus" else UiTheme.LINE))
	f.add_theme_color_override("font_color", UiTheme.INK)
	f.add_theme_color_override("caret_color", UiTheme.INK)
	f.add_theme_color_override("font_placeholder_color", Color(UiTheme.SOFT, 0.6))
	f.custom_minimum_size.x = 190
	return f


## A button for each colour, the chosen one in a frame.
static func colours() -> Control:
	var row := UiTheme.row(6)
	for k in Net.COLOURS.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(34, 34)
		b.tooltip_text = Net.COLOURS[k][0]
		b.set_meta("colour", k)
		b.pressed.connect(func() -> void:
			Net.here.choose_colour(k)
			_mark_colour(row))
		row.add_child(b)
	_mark_colour(row)
	return row


static func _mark_colour(row: Control) -> void:
	for b: Button in row.get_children():
		var c: Color = Net.COLOURS[b.get_meta("colour")][1]
		var on: bool = b.get_meta("colour") == Net.here.my_colour
		b.set_pressed_no_signal(on)
		for look: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := UiTheme.box(c.lightened(0.12) if look.begins_with("hover") else c, 8, 0, UiTheme.INK if on else Color(UiTheme.PANEL, 0.0))
			s.set_border_width_all(3 if on else 0)
			b.add_theme_stylebox_override(look, s)


# --- in the game ------------------------------------------------------------------------------

func _in_game() -> void:
	for c in _live.get_children():
		_live.remove_child(c)
		c.queue_free()
	var net: Node = Net.here
	match net.state:
		net.ON:
			_live.add_child(_row("You play with %s" % net.other, "The game goes on while this menu is open. %s" % ("Your save keeps both towns." if net.is_host else "Your town is kept in the save of %s." % net.other),
				[UiTheme.button("Leave", func() -> void:
					net.stop())]))
		net.OPEN, net.LOADING when net.is_host:
			_live.add_child(_row("Your game is open", "Tell your friend one of these addresses. They choose Multiplayer on the home screen, then Join.", [UiTheme.button("Close it", func() -> void: net.stop())]))
			_live.add_child(address_list())
			if net.state == net.OPEN:
				_live.add_child(_row("Your colour", "For your islands on the map and your soldiers.", [colours()]))
		net.LOST:
			_live.add_child(_row("The connection is gone", "Go to the home screen and join again: your town is kept in the other game.", []))
		_:
			_live.add_child(_row("Play with a friend", "Opens this game to a second player, who settles an island of their own.", [UiTheme.primary(UiTheme.button("Open this game", func() -> void: net.open()))]))
			_live.add_child(_row("Your colour", "For your islands on the map and your soldiers.", [colours()]))


## The addresses of this computer, each with a button that copies it.
static func address_list() -> Control:
	var col := UiTheme.column(6)
	for a: Array in Net.addresses():
		var row := UiTheme.row(10)
		var l := UiTheme.label(a[0], UiTheme.INK, 16)
		l.custom_minimum_size.x = 150
		row.add_child(l)
		var what := UiTheme.small(a[1])
		what.custom_minimum_size.x = 160
		what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(what)
		var copy := UiTheme.button("Copy")
		copy.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(a[0])
			copy.text = "Copied")
		copy.custom_minimum_size.x = 80
		row.add_child(copy)
		col.add_child(row)
	if col.get_child_count() == 0:
		col.add_child(UiTheme.small("This computer is in no network. Start Hamachi first."))
	return col


func refresh() -> void:
	var net: Node = Net.here
	if not menu.home:
		_in_game()
	else:
		_form.visible = net.state != net.CHOOSING
		_where.visible = not _form.visible
		if _where.visible:
			_show_choice(net)
		else:
			_want = -1
		join_button.text = "Cancel" if net.state in [net.JOINING, net.LOADING] else "Join"
		address.editable = join_button.text == "Join"
	_says.visible = net.state != net.CHOOSING or net.trouble != ""
	var bad: bool = net.trouble != ""
	_says.text = net.trouble if bad else "Looking for the game ..." if net.state == net.JOINING else "Found it: getting the islands ..." if net.state == net.LOADING and menu.home \
		else "Not in the same house? Both start Hamachi (or Radmin VPN, Tailscale) and join the same network there. Both need the same version of the game." if menu.home or net.state in [net.OFF, net.OPEN] else ""
	_says.add_theme_color_override("font_color", UiTheme.BAD_INK if bad else UiTheme.SOFT)
