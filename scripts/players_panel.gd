extends PanelContainer
## Top left while the game is open to a second player: the address they need, then who they are, how big their town is, and
## whether there is war. Use it with `const PlayersPanel := preload("res://scripts/players_panel.gd")`.

const Net := preload("res://scripts/net.gd")
const HoverCard := preload("res://scripts/hover_card.gd")

var game: Node
var hud: CanvasLayer
var war_button := Button.new()
var trade_button := Button.new()
var _row := UiTheme.row(9)
var _spot := ColorRect.new()
var _name := UiTheme.title("", 15)
var _about := UiTheme.small("")
var _sure := false


func setup(g: Node, h: CanvasLayer) -> void:
	game = g
	hud = h
	visible = false
	add_theme_stylebox_override("panel", UiTheme.panel(9))
	set_meta("card_side", SIDE_BOTTOM)
	add_child(_row)
	_spot.custom_minimum_size = Vector2(6, 30)
	_row.add_child(_spot)
	var col := UiTheme.column(-3)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_name)
	col.add_child(_about)
	_row.add_child(col)
	trade_button = UiTheme.button("", func() -> void:
		Net.here.trade(not game.world.trading)
		refresh())
	trade_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(trade_button)
	hud.card.on(trade_button, func() -> Dictionary: return hud.card.ui("trade_close" if game.world.trading else "trade_open"))
	war_button = UiTheme.button("", _war)
	war_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(war_button)
	hud.card.on(war_button, func() -> Dictionary: return hud.card.ui("peace" if game.world.war else "war"))
	refresh()


func _process(_dt: float) -> void:  # the connection may be made or closed at any time
	if is_instance_valid(Net.here) and not Net.here.changed.is_connected(refresh):
		Net.here.changed.connect(refresh)
		refresh()
	if is_instance_valid(Net.here) and Net.here.war_in > 0.0 and war_button.visible:
		war_button.text = "War in %s" % UiTheme.clock(Net.here.war_in)


func _exit_tree() -> void:
	if is_instance_valid(Net.here) and Net.here.changed.is_connected(refresh):
		Net.here.changed.disconnect(refresh)


func _war() -> void:
	if game.world.war:
		Net.here.make_peace()
	elif _sure:
		_sure = false
		Net.here.declare_war()
	else:  # the first click asks
		_sure = true
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if is_instance_valid(self):
				_sure = false
				refresh())
	refresh()


func refresh() -> void:
	var net: Node = Net.here
	visible = is_instance_valid(net) and net.state in [net.OPEN, net.LOADING, net.ON, net.LOST]
	if not visible:
		return
	_spot.color = game.colour_of("player" if net.state == net.OPEN else "rival")
	war_button.visible = net.state == net.ON
	trade_button.visible = net.state == net.ON and not game.world.war and net.war_in <= 0.0
	match net.state:
		net.OPEN:
			var a: Array = net.addresses()
			_name.text = "Waiting for a friend"
			_about.text = "Address: %s" % a[0][0] if a else "This computer is in no network"
		net.LOADING:
			_name.text = net.other
			_about.text = "Choosing an island ..." if net.is_host and game.world.second < 0 else "Coming aboard ..."
		net.LOST:
			_name.text = net.other if net.other else game.world.rival
			_about.text = "Connection lost"
		net.ON:
			_name.text = net.other
			_about.text = "%s people, tier %s" % [UiTheme.thousands(net.other_people), UiTheme.ROMAN[clampi(net.other_tier, 1, 6)]]
			war_button.text = ("Accept peace" if net.offered else "Peace offered" if net.asked else "Offer peace") if game.world.war else "Sure?" if _sure else "Declare war"
			war_button.disabled = net.war_in > 0.0 or game.world.war and net.asked and not net.offered
			if net.war_in > 0.0:
				war_button.text = "War in %s" % UiTheme.clock(net.war_in)
			trade_button.text = "Close trade" if game.world.trading else "Accept trade" if net.trade_offered else "Trade offered" if net.trade_asked else "Open trade"
			trade_button.disabled = net.trade_asked and not net.trade_offered and not game.world.trading
	reset_size.call_deferred()


## Under the top bar, at the left edge.
func seat(y: float) -> void:
	position = Vector2(10.0, y)
