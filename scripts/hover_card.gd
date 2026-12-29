extends PanelContainer
## The one card that explains what the mouse rests on: buildings, goods, people, gods, ships, soldiers, tools, buttons.
## on() ties a control to what its card says. That is a Dictionary, asked for anew while the card is open, so its
## numbers stay true; _build() lays it out, top to bottom, from whatever of this it holds:
##   pic, name, says, key            the headline: a picture, a name, one sentence, the key that does the same
##   lock: [icon, text]              what has to happen first
##   flow: {in, out, cycle}          goods in, goods out, and how much a minute
##   meters: [[word, 0..1, text, state]]
##   needs: [[icon, name, 0..1, text, what it gives, nice to have]]
##   rows: [[word, [fact, ...]]]     a fact is [icon or picture, number, what it counts, state]; a String is plain text
##   pics: [[word, [picture, ...]]]
##   list: [[picture, name, text]]
##   hint                            what a click does
## A state is -1 for bad, 0 for neither, 1 for good.
## It stands beside the panel the control belongs to (its "card_side"), never over it or its neighbours.

const Texts := preload("res://scripts/texts.gd")
const Telchines := preload("res://scripts/telchines.gd")
const WAIT := 0.14     # seconds the mouse has to rest before the first card shows ...
const WARM := 0.4      # ... and for how long after one closed the next comes at once
const REFRESH := 0.5
const WIDTH := 316.0
const WORD := 58.0     # the column of words in front of the facts
const EDGE := 8.0
const FIELD_WORDS := {"trees": "Forest", "olivepatch": "Trees", "vinepatch": "Vines", "lacquerpatch": "Trees", "mulberrypatch": "Bushes",
	"bamboopatch": "Bamboo", "sheeppasture": "Pasture", "goatpasture": "Pasture", "herbpatch": "Beds"}  # otherwise "Fields"
const GROWS := {"copper": "copper_ore", "mulberry": "leaves", "incense": "herbs", "jade": "jade_stone"}  # what an island has -> the good that shows it

var game: Node
var hud: CanvasLayer
var at: Control        # what the mouse is on
var _body := UiTheme.column(10)
var _wait := 0.0
var _gone := 99.0      # seconds since a card was open
var _seen := 0         # what is shown, as a hash: it is only laid out again when that changes
var _settle := 0       # frames until the card knows its size
var _width := WIDTH


func setup(g: Node, h: CanvasLayer) -> void:
	game = g
	hud = h
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10
	add_child(_body)


## From now on this control explains itself. `says` gives the card's Dictionary; an empty one shows no card.
func on(c: Control, says: Callable) -> void:
	c.set_meta("says", says)
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.mouse_entered.connect(func() -> void: _enter(c))
	c.mouse_exited.connect(func() -> void: _leave(c))


## What a control's card says, as plain words (for the tests).
static func words(c: Control) -> String:
	return _words(c.get_meta("says").call() if c.has_meta("says") else {})


static func _words(v: Variant) -> String:
	if v is Dictionary:
		return _words(v.values())
	if v is Array:
		return " ".join(PackedStringArray(v.map(_words)))
	return "" if v is Object or v == null else str(v)


## Shows a control's card at once (for pictures of the game).
func show_now(c: Control) -> void:
	at = c
	_show()


func _enter(c: Control) -> void:
	at = c
	if visible or _gone < WARM:
		_show()
	else:
		_wait = WAIT


func _leave(c: Control) -> void:
	if at == c:
		at = null


func _process(dt: float) -> void:
	if not is_instance_valid(at) or not at.is_visible_in_tree() or get_viewport().gui_is_dragging():
		at = null
		visible = false
		_gone += dt
		return
	if visible:
		_gone = 0.0
	if _settle > 0:
		_settle -= 1
		reset_size()
		_place()
		if _settle == 0:
			create_tween().tween_property(self, "modulate:a", 1.0, 0.08)
	_wait -= dt
	if _wait <= 0.0:
		_show()


func _show() -> void:
	_wait = REFRESH
	var d: Dictionary = at.get_meta("says").call()
	if d.is_empty():
		visible = false
		return
	var seen := [at.get_instance_id(), d].hash()
	if visible and seen == _seen:
		return
	var fresh := not visible
	_seen = seen
	_build(d)
	visible = true
	_settle = 2
	if fresh:
		modulate.a = 0.0


# --- where it stands -----------------------------------------------------------

func _place() -> void:
	var screen := get_viewport_rect().size
	var c := at.get_global_rect()
	var side := SIDE_BOTTOM
	var box := c
	var p: Node = at
	while p is Control:
		if p.has_meta("card_side"):
			side = p.get_meta("card_side")
			box = p.get_global_rect()
			break
		p = p.get_parent()
	if side == SIDE_TOP:  # the bar and what stands on it: over both
		box.position.y = minf(box.position.y, screen.y - hud.bar.top())
	var mid := c.get_center() - size * 0.5
	var to := mid
	match side:
		SIDE_TOP: to.y = box.position.y - size.y - EDGE
		SIDE_BOTTOM: to.y = box.end.y + EDGE
		SIDE_LEFT: to.x = box.position.x - size.x - EDGE
		SIDE_RIGHT: to.x = box.end.x + EDGE
	if side == SIDE_RIGHT and to.x + size.x > screen.x:  # no room beside it: under the line the mouse is on
		to = Vector2(mid.x, c.end.y + EDGE if c.end.y + EDGE + size.y < screen.y else c.position.y - size.y - EDGE)
	var beside: Control = hud.panel
	if side == SIDE_TOP and beside.visible and Rect2(to, size).intersects(beside.get_rect()) and beside.position.x > size.x + 2.0 * EDGE:
		to.x = minf(to.x, beside.position.x - size.x - EDGE)  # not over the panel of what is selected
	position = to.clamp(Vector2(EDGE, EDGE), (screen - size - Vector2(EDGE, EDGE)).max(Vector2(EDGE, EDGE))).round()


# --- how it looks --------------------------------------------------------------

func _build(d: Dictionary) -> void:
	for c in _body.get_children():  # out at once, so the card shrinks to what it says now
		_body.remove_child(c)
		c.queue_free()
	_width = d.get("width", WIDTH)
	var room := _width - 28.0
	custom_minimum_size.x = _width if d.has("says") and d["says"] or d.size() > 3 else 0.0
	if d.get("says", "") or d.get("pic"):
		_body.add_child(UiTheme.headline(d.get("pic"), d["name"], d.get("says", ""), room, d.get("key", "")))
	elif d.has("name"):  # a word is enough
		var line := UiTheme.row(10)
		line.add_child(UiTheme.label(d["name"]))
		if d.get("key", ""):
			line.add_child(UiTheme.cap(d["key"]))
		_body.add_child(line)
	if d.has("lock"):
		var r := UiTheme.row(8)
		if d["lock"][0]:
			r.add_child(UiTheme.icon(d["lock"][0], 22))
		r.add_child(UiTheme.prose(d["lock"][1], room - 48.0, UiTheme.BAD_INK))
		var w := UiTheme.well(r, 8)
		w.add_theme_stylebox_override("panel", UiTheme.box(Color(UiTheme.BAD, 0.14), UiTheme.ROUND_IN, 8))
		_body.add_child(w)
	if d.has("flow"):
		_body.add_child(UiTheme.well(flow(d["flow"], d.get("speed", 1.0))))
	for m: Array in d.get("meters", []):
		_body.add_child(_meter(m))
	if d.get("needs", []):
		var grid := UiTheme.column(5)
		var extra := false
		for n: Array in d["needs"]:
			if n[5] and not extra:
				extra = true
				grid.add_child(UiTheme.section("Nice to have"))
			grid.add_child(_need(n))
		_body.add_child(UiTheme.well(grid))
	var rows := UiTheme.column(6)
	for r: Array in d.get("rows", []):
		rows.add_child(line(r[0], r[1], room))
	for r: Array in d.get("pics", []):
		rows.add_child(_pics(r[0], r[1], room))
	if rows.get_child_count():
		_body.add_child(rows)
	else:
		rows.free()
	for l: Array in d.get("list", []):
		var r := UiTheme.row(8)
		if l[0]:
			r.add_child(UiTheme.picture(l[0], Vector2(24, 24)))
		var name_ := UiTheme.label(l[1], UiTheme.INK, 13)
		r.add_child(name_)
		var what := UiTheme.prose(l[2], 40.0, UiTheme.SOFT, 12)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(what)
		_body.add_child(r)
	if d.get("hint", ""):
		_body.add_child(UiTheme.small(d["hint"]))


func _meter(m: Array) -> HBoxContainer:
	var r := UiTheme.row(10)
	var w := UiTheme.small(m[0])
	w.custom_minimum_size.x = WORD
	r.add_child(w)
	r.add_child(UiTheme.meter(m[1], [UiTheme.BAD, UiTheme.METER, UiTheme.GOOD][m[3] + 1]))
	r.add_child(UiTheme.label(m[2], UiTheme.INK, 13))
	return r


func _need(n: Array) -> HBoxContainer:
	var r := UiTheme.row(8)
	r.add_child(UiTheme.icon(n[0], 20) if n[0] is String else UiTheme.picture(n[0], Vector2(20, 20)))
	var name_ := UiTheme.label(n[1], UiTheme.INK, 13)
	name_.custom_minimum_size.x = 82
	r.add_child(name_)
	r.add_child(UiTheme.meter(n[2], UiTheme.GOOD if n[2] >= 0.99 else UiTheme.METER if n[5] else UiTheme.BAD, 60.0))
	var l := UiTheme.label(n[3], UiTheme.INK, 12)
	l.custom_minimum_size.x = 34
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(l)
	var gives := UiTheme.label(n[4], UiTheme.SOFT, 11)
	gives.custom_minimum_size.x = 106
	r.add_child(gives)
	return r


## A word in front, and its facts (or plain text) after it.
static func line(word: String, facts: Variant, room: float, wide := WORD) -> HBoxContainer:
	var r := UiTheme.row(10)
	var left := room
	if word:
		r.add_child(_word(word, wide))
		left -= wide + 10.0
	if facts is String:
		r.add_child(_text(facts, left, 0))
		return r
	if facts.size() == 1 and facts[0][1] == "" and not facts[0][0]:  # words only, which may need a second line
		r.add_child(_text(facts[0][2], left, facts[0][3] if facts[0].size() > 3 else 0))
		return r
	var flow_ := HFlowContainer.new()
	flow_.add_theme_constant_override("h_separation", 12)
	flow_.add_theme_constant_override("v_separation", 4)
	flow_.custom_minimum_size.x = left
	for f: Array in facts:
		var state: int = f[3] if f.size() > 3 else 0
		var one := UiTheme.fact(f[0] if f[0] is String else "", f[1], f[2] if f.size() > 2 else "", state)
		if f[0] is Texture2D:
			var pic := UiTheme.picture(f[0], Vector2(22, 22))
			one.add_child(pic)
			one.move_child(pic, 0)
		flow_.add_child(one)
	r.add_child(flow_)
	return r


static func _text(text: String, wide: float, state: int) -> Label:
	var l := UiTheme.prose(text, wide, [UiTheme.BAD_INK, UiTheme.INK, UiTheme.GOOD_INK][state + 1], 13)
	l.custom_minimum_size.y = 20
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func _word(word: String, wide: float) -> Label:
	var w := UiTheme.small(word)
	w.custom_minimum_size = Vector2(wide, 20)
	w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	w.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return w


func _pics(word: String, list: Array, room: float) -> HBoxContainer:
	var r := UiTheme.row(10)
	r.add_child(_word(word, WORD))
	var flow_ := HFlowContainer.new()
	flow_.add_theme_constant_override("h_separation", 6)
	flow_.add_theme_constant_override("v_separation", 3)
	flow_.custom_minimum_size.x = room - WORD - 10.0
	for p: Texture2D in list:
		flow_.add_child(UiTheme.picture(p, Vector2(24, 24)))
	r.add_child(flow_)
	return r


## Goods in, an arrow, goods out, and how much a minute at a speed (1 = full).
static func flow(p: Dictionary, speed := 1.0) -> HBoxContainer:
	var r := UiTheme.row(6)
	for g: String in p.get("in", {}):
		if p["in"][g] != 1:
			r.add_child(UiTheme.label(UiTheme.plain(p["in"][g])))
		r.add_child(UiTheme.icon(g, 26))
	if p.has("in"):
		r.add_child(UiTheme.label("→", UiTheme.SOFT))
	for g: String in p["out"]:
		r.add_child(UiTheme.icon(g, 30))
		r.add_child(UiTheme.label(Texts.good_name(g)))
	r.add_child(UiTheme.spacer())
	r.add_child(UiTheme.small("%s / min" % String.num(60.0 / p["cycle"] * p["out"].values()[0] * speed, 1).pad_decimals(1)))
	return r


# --- what it says ----------------------------------------------------------------

## Goods and gold as facts, red where the island hasn't enough. island -1: nothing is checked.
func price(cost: Dictionary, island: int) -> Array:
	var out := []
	for g: String in cost:
		var have: float = game.economy.gold if g == "gold" else game.economy.isle(island).stock.get(g, 0.0) if island >= 0 else INF
		out.append([g, UiTheme.plain(cost[g]), "", -1 if have < cost[g] and not game.economy.sandbox else 0])
	return out


func ui(id: String) -> Dictionary:
	var t := Texts.ui(id)
	return {"name": t[0], "says": t[1], "key": t[2]}


## A plain card: a name, a sentence, a key.
static func plain(name_: String, says := "", key := "") -> Dictionary:
	return {"name": name_, "says": says, "key": key}


func _person(tier: int) -> String:
	return "person%d" % tier


## The people whose coming unlocks a building.
func _unlocker(id: String) -> String:
	return _person(game.economy.unlocker(id, game.world.region(game.current_island())))


## A building or field one could place: what it is for, what it takes and makes, what it costs and needs.
func building(id: String) -> Dictionary:
	var e: Economy = game.economy
	var w: World = game.world
	var d: Dictionary = w.types[id]
	var i: int = game.current_island()
	var out := {"pic": game.thumbs.get(id), "name": d["name"], "says": Texts.building(id)}
	var east: bool = w.region(i) == "east"
	var lock := e.lock_problem(id, w.region(i))
	if lock:
		out["lock"] = [_unlocker(id), lock]
	if d.has("produce"):
		out["flow"] = d["produce"]
	var rows := []
	rows.append(["Cost", [["", "free", "in sandbox", 1]] if e.sandbox else price(w.cost_of(id, w.region(i)), i) if d.get("cost") else [["", "free", ""]]])
	if d.get("upkeep", 0) and not e.sandbox:
		rows.append(["Upkeep", [["gold", UiTheme.plain(d["upkeep"]), "a minute"]]])
	if d.has("workers"):
		var t := e.worker_tier(d, i)
		var free: int = e.isle(i).have.get(t, 0) - e.isle(i).need.get(t, 0)
		rows.append(["Workers", [[_person(t), str(int(d["workers"]["count"])), e.tiers[t]["name"], -1 if free < d["workers"]["count"] else 0]]])
	if d.has("area"):
		var m: String = d["area"]["module"]
		rows.append([FIELD_WORDS.get(m, "Fields"), [[game.thumbs.get(m), str(int(d["area"]["tiles"])), "up to %d tiles away" % d["area"]["radius"]]]])
	if d.has("module_of"):
		rows.append(["Place", [["", "", "Up to %d tiles from a %s" % [w.types[d["module_of"]]["area"]["radius"], hud.name_of(d["module_of"]).to_lower()]]]])
	for what in ground(id, i):
		rows.append(["Ground" if rows.back()[0] != "Ground" else " ", [["", "", what[0], what[1]]]])
	if d.has("carriers"):
		rows.append(["Carriers", [["", str(int(d["carriers"])), "up to %d tiles away" % d["reach"]]]])
	elif d.has("reach"):
		rows.append(["Reach", [["", str(int(d["reach"])), "tiles"]]])
	if d.has("boosts"):
		rows.append(["Gives", d["boosts"].slice(0, 2).map(func(f: String) -> Array: return [game.thumbs.get(f), "", ""]) + [["", "+%d%%" % roundi(float(d["boost"]) * 100), "to farms with fields", 1]]])
	if d.get("guard") and not d.get("enemy", false):
		rows.append(["Arrows", [["", str(roundi(d["guard"]["range"] / Tile.W)), "tiles far"]]])
	if w.is_house(id):
		rows.append(["Room", [[_person(int(d["tier"])), str(int(e.max_residents(int(d["tier"])))), "people at first"]]])
	for t: int in e.tiers:  # what a bathhouse or a market is worth to the people around it
		if e.tiers[t]["needs"].get(id, {}).get("service", false) and (t > 10) == east:
			rows.append(["Gives", [[_person(t), gives(e.tiers[t]["needs"][id]), ""]]])
	for god: String in e.gods:
		if Economy.GODS_ON and d.has("domain") and e.gods[god]["domain"] == d["domain"]:
			rows.append(["God", [["god_" + god, "", e.gods[god]["name"]]]])
	out["rows"] = rows
	return out


## Where a building has to stand: [[words, state]].
func ground(id: String, i: int) -> Array:
	var d: Dictionary = game.world.types[id]
	var out := []
	if d.has("water") or d.has("quay"):
		out.append(["Half on the shore, half on the water", 0])
	elif d.has("spots") and game.world.spots_for(id, i):
		var free: int = game.world.spots_for(id, i, true).size()
		out.append(["On a marked spot: %d free of %d" % [free, game.world.spots_for(id, i).size()], 0 if free else -1])
	elif d.has("requires"):
		out.append([{"coast": "At a low shore", "rock": "Against a mountain or a cliff", "forest": "Near forest"}.get(d["requires"], ""), 0])
	if d.has("fertility"):
		var isl: Dictionary = game.world.islands[i]
		var ok: bool = d["fertility"] in isl["fertility"]
		out.append([("%s has %s" if ok else "%s has no %s") % [isl["name"], d["fertility"]], 1 if ok else -1])
	return out


## What a need brings when it is met: "+2 people, +1 gold".
static func gives(n: Dictionary) -> String:
	var out := PackedStringArray()
	if n.get("bonus", 0):
		out.append("+%d %s" % [n["bonus"], "person" if n["bonus"] == 1 else "people"])
	if n.get("tax", 0.0):
		out.append("+%s gold" % UiTheme.plain(n["tax"]))
	return ", ".join(out)


## A good: how much there is and how that changes, who makes it and who wants it. With `pick`, a click builds its maker.
func good(g: String, pick := false, isle := -1) -> Dictionary:  # isle: another one than that in view
	var e: Economy = game.economy
	var w: World = game.world
	var i: int = isle if isle >= 0 else game.current_island()
	if g == "gold":
		return gold()
	var have: float = e.isle(i).stock.get(g, 0.0)
	var room := e.capacity(i)
	var r: Dictionary = ProductionScreen.ledger(e, w, i).get(g, {})
	var net: float = r.get("net", 0.0)
	var out := {"pic": Art.icon(g, 46), "name": Texts.good_name(g), "says": Texts.good(g),
		"meters": [["Stored", have / maxf(1.0, room), "%d / %d" % [int(have), room], 0]]}
	var rows := []
	var sums := []
	for part: Array in [["made", 1.0, "made"], ["houses", -1.0, "houses"], ["work", -1.0, "workshops"]]:
		if r.get(part[0], 0.0) > 0.0:
			sums.append(["", UiTheme.signed(r[part[0]] * part[1], 2), part[2]])
	if sums:
		rows.append(["A minute", sums])
		if sums.size() > 1:
			rows.append(["Change", [["", UiTheme.signed(net, 2), "", 1 if net > 0.005 else -1 if net < -0.005 else 0]]])
	if r.get("lacks", ""):
		rows.append(["Held back", [[r["lacks"], "", "not enough " + Texts.good_name(r["lacks"]).to_lower(), -1]]])
	if r.get("stalled", 0):
		rows.append(["Trouble", [["warn", "%d of %d" % [r["stalled"], r["makers"].size()], "workshop" + ("" if r["makers"].size() == 1 else "s"), -1]]])
	var maker := BottomBar.maker_of(w, w.region(i), g)
	if maker:
		rows.append(["Made by", [[game.thumbs.get(maker), "", hud.name_of(maker).get_slice(" (", 0)]]])
		var lock := e.lock_problem(maker, w.region(i))
		if lock:
			out["lock"] = [_unlocker(maker), lock]
		elif pick:
			out["hint"] = "Click to build one"
	else:
		rows.append(["Made by", [["", "", "Nobody here: bring it by ship", -1]]])
	out["rows"] = rows
	var to := []
	for t: int in e.tiers:
		if (t > 10) == (w.region(i) == "east") and e.tiers[t]["needs"].has(g) and t % 10 <= maxi(e.reached_in(w.region(i)) + 1, 1 if not e.sandbox else 5):
			to.append(Art.icon(_person(t), 26))
	for god: String in e.gods:
		if Economy.GODS_ON and e.gods[god]["offering"] == g:
			to.append(Art.icon("god_" + god, 26))
	for id: String in w.types:
		var d: Dictionary = w.types[id]
		if d.get("region", "west") in ["any", w.region(i)] and d.get("produce", {}).get("in", {}).has(g):
			to.append(game.thumbs.get(id))
	if to:
		out["pics"] = [["Goes to", to]]
	return out


func gold() -> Dictionary:
	var e: Economy = game.economy
	var tax := 0.0
	var upkeep := 0.0
	for i in e.isles:
		tax += e.isles[i].tax
		upkeep += e.isles[i].upkeep
	var out := ui("gold")
	out["pic"] = Art.icon("gold", 46)
	var rows := [["Taxes", [["", UiTheme.signed(tax, 0), "a minute", 1 if tax > 0.0 else 0]]],
		["Upkeep", [["", UiTheme.signed(-upkeep, 0), "a minute"]]]]
	if e.army_upkeep > 0.0 and not e.sandbox:
		rows.append(["Soldiers", [["", UiTheme.signed(-e.army_upkeep, 0), "a minute"]]])
	if e.fleet_upkeep > 0.0 and not e.sandbox:
		rows.append(["Ships", [["", UiTheme.signed(-e.fleet_upkeep, 0), "a minute"]]])
	rows.append(["Together", [["", UiTheme.signed(e.income, 0), "a minute", 1 if e.income >= 0.0 else -1]]])
	out["rows"] = rows
	return out


## The people of a tier: how many live and work here, what they want and how well they get it, what moving up costs
## and what their people unlock.
func people(tier: int) -> Dictionary:
	var e: Economy = game.economy
	var w: World = game.world
	var i: int = game.current_island()
	var s: Economy.Isle = e.isle(i)
	var td: Dictionary = e.tiers[tier]
	var out := {"pic": Art.icon(_person(tier), 46), "name": td["name"], "says": Texts.people(tier), "width": 404.0}
	var n: int = s.have.get(tier, 0)
	var jobs: int = s.need.get(tier, 0)
	if not e.sandbox and tier % 10 > e.reached_in("east" if tier > 10 else "west"):
		out["lock"] = [_person(tier - 1), "Not here yet. Meet the needs of a tier %s house and move it up." % UiTheme.ROMAN[tier % 10 - 1]]
	else:
		var here := [[_person(tier), str(n), "people"], ["", str(jobs), "jobs"]]
		if jobs > 0:
			here.append(["", "%d too few" % (jobs - n), "build houses", -1] if jobs > n else ["", "%d free" % (n - jobs), "for more workshops", 1])
		out["rows"] = [[w.islands[i]["name"], here]]
	var houses: Array = w.buildings.filter(func(h: Dictionary) -> bool: return h["type"] in ["house", "jadehouse"] and h.get("tier", 1) == tier and h.get("island", -1) == i)
	var needs := []
	var order: Array = td["needs"].keys()
	order = order.filter(func(g: String) -> bool: return not td["needs"][g].get("optional", false)) + order.filter(func(g: String) -> bool: return td["needs"][g].get("optional", false))
	for g: String in order:
		var nd: Dictionary = td["needs"][g]
		var met := 0.0
		var service: bool = nd.get("service", false)
		if service:  # the houses that have it, by the economy's own rule (a workshop counts only while it works)
			met = houses.filter(func(h: Dictionary) -> bool: return e.need_met(h, g) >= 0.99).size()
		elif houses:
			met = e.need_met(houses[0], g) * houses.size()  # goods are shared out evenly
		met = met / houses.size() if houses else 0.0
		needs.append([game.thumbs.get(g) if service else g, hud.name_of(g).get_slice(" (", 0) if service else Texts.good_name(g), met,
			"%d%%" % roundi(met * 100) if houses else "–", gives(nd), nd.get("optional", false)])
	out["needs"] = needs
	var rows: Array = out.get("rows", [])
	rows.append(["Each pays", [["gold", UiTheme.plain(td["tax"]) if td["tax"] >= 0.1 else String.num(td["tax"], 2), "a minute"]]])
	if td.get("upgrade"):
		rows.append(["Moving up", price(td["upgrade"], i)])
	out["rows"] = rows
	var ids := BottomBar.tools_of(w, e, w.region(i), tier % 10)
	if ids:
		out["pics"] = [["Unlocks", ids.map(func(id: String) -> Texture2D: return game.thumbs.get(id))]]
	return out


func god(id: String) -> Dictionary:
	var e: Economy = game.economy
	var g: Dictionary = e.gods[id]
	var says: String = g["title"]
	var out := {"pic": Art.icon("god_" + id, 46), "name": g["name"], "says": says[0].to_upper() + says.substr(1) + "."}
	var mood := e.mood(id)
	if e.gods_awake:
		out["meters"] = [["Favour", e.favour.get(id, 0.0) / 100.0, "%d / 100" % int(e.favour.get(id, 0.0)), mood]]
	else:
		out["lock"] = [_person(3), "Silent until Spartiates live on your islands"]
	out["rows"] = [["Offering", [[g["offering"], "", Texts.good_name(g["offering"])]]],
		["From %d" % int(Economy.BLESSED), [["", "", g["blessing"], 1 if mood > 0 else 0]]],
		["Below %d" % int(Economy.ANGRY), [["", "", g["wrath"], -1 if mood < 0 else 0]]]]
	return out


## How the load of a ship slows it, in words.
static func load_rule() -> String:
	var light := 0.0
	while light < 1.0 and Ship.burden_at(light + 0.01) >= 0.9999:
		light += 0.01
	return "Up to %d%% of its hold a ship sails at full speed. With more it gets slower, down to %d%% when it is full. Soldiers weigh too." % [roundi(light * 100), roundi(Ship.burden_at(1.0) * 100)]


## A ship one can build, or one of the Telchines' of a strength (Telchines.LEVELS).
func ship(kind: String, why := "", level := 2) -> Dictionary:
	var k: Dictionary = Ship.KINDS[kind]
	var might := Telchines.by_level("might", level, [0.7, 1.0, 1.4]) if kind == "pirate" else 1.0
	var out := {"pic": Art.icon("ship_" + kind, 46), "name": k["name"], "says": Texts.ship(kind)}
	if why:
		out["lock"] = ["", why]
	var rows := [["Cost", price(k["cost"], game.current_island())]] if k.has("cost") and not game.economy.sandbox else []
	if k["slots"]:
		rows.append(["Hold", [["", str(int(k["slots"])), "slots for %d goods each" % Ship.SLOT if k["slots"] > 1 else "slot for %d goods" % Ship.SLOT]]])
	if Ship.SECONDS.has(kind) and not game.economy.sandbox:
		rows.append(["Takes", [["", UiTheme.clock(Ship.build_time(kind)), "to build with all workers"]]])
		rows.append(["Upkeep", [["gold", UiTheme.plain(Ship.upkeep(kind)), "a minute"]]])
	var held: float = game.places.sail() if kind != "pirate" else 1.0
	rows.append(["Speed", [["", UiTheme.plain(Ship.SPEED * k["speed"] * held / Tile.W), "tiles a second" + (" with your lighthouse" if held > 1.0 else "")]]])
	if k["slots"] and kind != "pirate" and Ship.burden_at(1.0) < 0.995:
		rows.append(["Full hold", [["", "%d%%" % roundi(Ship.burden_at(1.0) * 100), "of its speed"]]])
	rows.append(["Hull", [["", str(roundi(k["hp"] * might)), ""]]])
	if k["attack"]:
		rows.append(["Attack", [["", UiTheme.plain(Squad.blow(k["attack"]) * might), "a second, %d tiles far" % roundi(k["range"] / Tile.W)]]])
	if kind == "pirate":
		rows.append(["Steals", [["", str(int(Telchines.by_level("steal", level, [10, 20, 30]))), "goods from a ship at most"]]])
	out["rows"] = rows
	return out


## A squad one can train.
func squad(kind: String, why := "") -> Dictionary:
	var k: Dictionary = Squad.KINDS[kind]
	var out := {"pic": Art.icon("squad_" + kind, 46), "name": k["name"], "says": k["about"]}
	if why:
		out["lock"] = ["", why]
	var rows := []
	if k.has("cost"):
		rows.append(["Cost", price(k["cost"], game.current_island()) + [["", str(int(k["train"])), "seconds"]]])
		rows.append(["Serving", k["people"].keys().map(func(t: int) -> Array: return [_person(t), str(int(k["people"][t])), game.economy.tiers[t]["name"]])])
		rows.append(["Upkeep", [["gold", UiTheme.plain(Squad.upkeep(kind)), "a minute"]]])
	rows.append(["Attack", [["", UiTheme.plain(Squad.blow(k["attack"])), "a second, " + ("%d tiles far" % roundi(k["range"] / Tile.W) if k["range"] > 3 else "close up")]]])
	if k.has("walls"):
		rows.append(["Walls", [["", UiTheme.plain(Squad.blow(k["walls"])), "a second on buildings"]]])
	rows.append(["Armour", [["", "%d%%" % int(k["armour"] * 100), "of every blow"]]])
	out["rows"] = rows
	return out


## An island: what it has.
func island(i: int) -> Dictionary:
	var post: Dictionary = game.world.outpost_at(Vector2(game.rig.position.x, game.rig.position.z))
	if post.has("kind"):
		return {"name": post["name"], "says": " ".join(game.places.about(post)).strip_edges()}
	if post:
		return {"name": post["name"], "says": "A %s. Ships can trade at its pier: put it on a route in the trading screen." % post["about"]}
	var isl: Dictionary = game.world.islands[i]
	var own: String = game.world.owner_text(i)
	return {"name": isl["name"], "says": own[0].to_upper() + own.substr(1) + ".",
		"rows": [["It has", isl["fertility"].map(func(f: String) -> Array: return [GROWS.get(f, f), "", Texts.good_name(GROWS.get(f, f))])]]}


## Problems, or houses ready to move up: [[building, what]].
func notices(kind: String, list: Array) -> Dictionary:
	var out := ui(kind)
	out["hint"] = out["says"]
	out["says"] = ""
	out["width"] = 330.0
	out["list"] = list.slice(0, 9).map(func(l: Array) -> Array: return [game.thumbs.get(l[0]["type"]), hud.name_of(l[0]["type"]).get_slice(" (", 0), l[1]])
	if list.size() > 9:
		out["list"].append([null, "and %d more" % (list.size() - 9), ""])
	return out
