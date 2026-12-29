class_name SettlePanel
extends PanelContainer
## The settling screen, where the building menu otherwise stands: the harbour to take and place, what grows on the
## island and what settling costs. It opens at the start of a game, and when the selected ship lies off a free island.

var game: Node
var hud: Hud
var target := {}    # what can be settled now (see settling() in fleet.gd)
var shut := false   # closed by the player; it opens again for another island or ship
var place: Button
var _who := ""
var _seen := ""


func setup(g: Node, h: Hud) -> void:
	game = g
	hud = h


## Looks at what can be settled now. True if anything on the screen changed.
func refresh() -> bool:
	target = game.fleet.settling()
	var who := "" if target.is_empty() else "%d %s" % [target["island"], target["ship"]]
	if who != _who:
		_who = who
		shut = false
	var why: String = "" if target.is_empty() else game.fleet.settle_problem(target)
	var seen := "%s %s %s %s" % [who, why, game.economy.sandbox, {} if target.is_empty() else game.fleet.settle_cost(target)]
	if seen == _seen:
		return false
	_seen = seen
	if not target.is_empty():
		_fill(why)
	return true


func _fill(why: String) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var i: int = target["island"]
	var ship: Ship = target["ship"]
	var whole := UiTheme.row(14)
	add_child(whole)

	place = hud._build_button("warehouse", 88)
	for link in place.pressed.get_connections():  # a colony's harbour comes out of the ship's hold
		place.pressed.disconnect(link["callable"])
	place.toggle_mode = false
	place.disabled = why != ""
	place.pressed.connect(func() -> void:
		if ship:
			game.fleet.found_colony(ship)
		else:
			game.set_tool("warehouse"))
	whole.add_child(place)

	var col := UiTheme.column(6)
	col.custom_minimum_size.x = 380
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	whole.add_child(col)
	col.add_child(UiTheme.title("Settle " + game.world.islands[i]["name"], 19))
	var grows := UiTheme.row(14)
	for f: String in game.world.islands[i]["fertility"]:
		var g: String = Hud.HoverCard.GROWS.get(f, f)
		var one := UiTheme.fact(g, "", Hud.Texts.good_name(g))
		hud.card.on(one, func() -> Dictionary: return hud.card.good(g))
		grows.add_child(one)
	col.add_child(grows)
	var costs := UiTheme.row(14)
	if game.economy.sandbox:
		costs.add_child(UiTheme.small("Free in sandbox", UiTheme.GOOD_INK))
	else:
		for f: Array in hud.card.price(game.fleet.settle_cost(target), -1 if ship else i):  # -1: the wood or the poles are in the hold, not on the island
			costs.add_child(UiTheme.fact(f[0], f[1], "", f[3]))
		if ship:
			costs.add_child(UiTheme.small("the %s from the %s" % [Hud.Texts.good_name(game.fleet.colony_good(ship, i)).to_lower(), ship.title]))
	col.add_child(costs)
	col.add_child(UiTheme.label(why if why else "Click the harbour, then the coast", UiTheme.BAD_INK if why else UiTheme.SOFT, 13))

	var close := UiTheme.shut(hud.bar.toggle_menu)
	hud.card.on(close, func() -> Dictionary: return Hud.HoverCard.plain("To the building menu", "", "B"))
	whole.add_child(close)
