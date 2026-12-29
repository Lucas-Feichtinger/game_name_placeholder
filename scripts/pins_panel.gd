extends PanelContainer
## Goods the player has pinned in the production ledger, top left: how much more or less an island has of one every minute,
## whichever island is in view (user, 2026-12-23: "I want to be able to pin production from islands"). The pins are in
## World.pins and go into the save. Use it with `const PinsPanel := preload("res://scripts/pins_panel.gd")`.

const MOST := 8  # that many fit between the top bar and the notices

var game: Node
var hud: CanvasLayer
var rows := []   # [button, the island's name, the number, the warning sign], one for each pin
var _col := UiTheme.column(1)
var _made := []  # the pins the rows were made for


func setup(g: Node, h: CanvasLayer) -> void:
	game = g
	hud = h
	visible = false
	add_theme_stylebox_override("panel", UiTheme.panel(6))
	set_meta("card_side", SIDE_RIGHT)
	add_child(_col)


func has(i: int, g: String) -> bool:
	return [i, g] in game.world.pins


func full() -> bool:
	return game.world.pins.size() >= MOST


## Puts a pin in or takes it out.
func toggle(i: int, g: String) -> void:
	var pins: Array = game.world.pins
	if has(i, g):
		pins.erase([i, g])
	elif not full() and game.world.is_mine(i):
		pins.append([i, g])
	refresh()
	if hud.production.visible:
		hud.production.refresh()


## Once a second, and when a pin comes or goes.
func refresh() -> void:
	var w: World = game.world
	w.pins = w.pins.filter(func(p: Array) -> bool: return w.is_mine(p[0]))  # an island lost takes its pins along
	visible = not w.pins.is_empty()
	if _made != w.pins:
		_made = w.pins.duplicate(true)
		_fill()
	var ledgers := {}
	for k in rows.size():
		var i: int = _made[k][0]
		if not ledgers.has(i):
			ledgers[i] = game.supply.ledgers[i] if game.supply.ledgers.has(i) else ProductionScreen.ledger(game.economy, w, i)
		var r: Dictionary = ledgers[i].get(_made[k][1], {})
		var net: float = r.get("net", 0.0)
		rows[k][1].text = w.islands[i]["name"]
		rows[k][2].text = UiTheme.signed(net, 2) if absf(net) > 0.005 else "0"
		rows[k][2].add_theme_color_override("font_color", UiTheme.GOOD_INK if net > 0.005 else UiTheme.BAD_INK if net < -0.005 else UiTheme.SOFT)
		rows[k][3].modulate.a = 1.0 if r.get("stalled", 0) or r.get("lacks", "") else 0.0
	seat()


func _fill() -> void:
	rows.clear()
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	for p: Array in _made:
		var i: int = p[0]
		var g: String = p[1]
		var b := UiTheme.button("", go.bind(i))
		b.custom_minimum_size = Vector2(186, 25)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiTheme.box(Color(UiTheme.INK, 0.0 if state == "normal" else 0.1), UiTheme.ROUND_IN, 3))
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				b.accept_event()
				toggle.call_deferred(i, g))
		hud.card.on(b, func() -> Dictionary:
			var out: Dictionary = hud.card.good(g, false, i)
			out["name"] = "%s on %s" % [out["name"], game.world.islands[i]["name"]]
			out["hint"] = "Click to go there, right-click to take the pin out"
			return out)
		var line := UiTheme.row(6)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(line)
		line.add_child(UiTheme.icon(g, 20))
		var name_ := UiTheme.small("")
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_.clip_text = true
		line.add_child(name_)
		var sign_ := UiTheme.icon("warn", 16)
		line.add_child(sign_)
		var net := UiTheme.label("", UiTheme.INK, 13)
		net.custom_minimum_size.x = 46
		net.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(net)
		for c: Control in line.get_children():
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_col.add_child(b)
		rows.append([b, name_, net, sign_])
	reset_size.call_deferred()


## To the island of a pin, with its ledger open.
func go(i: int) -> void:
	var at: Dictionary = game.supply.harbour(i)
	game.look(Tile.center(at["tiles"]) if at else game.world.islands[i]["center"], game.rig.dist)
	if hud.production.visible:
		hud.production.refresh(true)
	else:
		hud.production.toggle()
	hud.update_stats()


## Under the top bar at the left edge, or under the panel of the other player.
func seat() -> void:
	var over: Control = hud.players
	position = Vector2(10.0, over.position.y + (over.size.y + 8.0 if over.visible else 0.0))
