extends Node
## Two players over the network (user, 2026-12-23: "two players can just connect via IP address ... two people settling
## different islands"). Each computer runs its own player's towns, ships and soldiers, and shows the other's: what the
## other builds stands in World.foreign, his ships and squads are `remote`. The one who opened the game, the host, says
## which islands there are and by what rules, has the last word when both claim one, and keeps both games in his save.
## What goes over the line is lists that begin with a word, see _hear(). Who strikes the other's squad or ship tells him
## how hard; his computer counts it, knows how it stands, and says what is left.
## One node under the tree's root, so it lives on while the scene changes. Use it with `const Net := preload("res://scripts/net.gd")`.

signal changed            # the state, for whoever shows it
signal begin(next: Dictionary)  # the host has sent the game to join, as World.next

const PORT := 24565
const PROTOCOL := 8       # another number: the two games don't understand each other
const PATIENCE := 12.0    # seconds to find the host
const UNITS := 0.2        # seconds from one word on ships and squads to the next
const LEAD := 0.5         # they are told where they will be then, so that they glide
const TOWN := 0.5         # ... on buildings
const KEEP := 40.0        # ... and until the guest sends the host his whole game to keep
const ROWS := 350         # buildings in one message
const PER_FRAME := 40     # and how many of them are put up in a frame
## The colours a player can choose: [name, colour]. The first is what the soldiers wear anyway.
const COLOURS := [["Red", Color("c8402f")], ["Blue", Color("4a86cc")], ["Green", Color("4a9a4c")], ["Purple", Color("8d58bd")], ["Orange", Color("e58a2a")], ["Teal", Color("2ba59a")]]
const FILE := "user://multiplayer.cfg"

const MapSketch := preload("res://scripts/map_sketch.gd")
const ShipView := preload("res://scripts/ship_view.gd")

enum { OFF, OPEN, JOINING, LOADING, ON, LOST, CHOOSING }  # OPEN: waiting for a second player; CHOOSING: the guest picks an island

static var here: Node = null      # the connection, or null
static var open_next := false     # the next game that starts is open to a second player

var state := OFF
var is_host := false
var my_name := "Player"
var my_colour := 0       # one of COLOURS, as chosen on the page Multiplayer
var other := ""           # the other's name
var trouble := ""         # what went wrong last
var game: Node            # main.gd, once it runs
var offered := false      # the other offers peace
var asked := false        # ... or we do
var trade_offered := false  # the other would open his harbours if we open ours
var trade_asked := false    # ... or we would
var war_in := 0.0         # seconds until war breaks out that one of us has declared
var war_mine := false     # ... it was us
var war_warning := float(World.rules().get_value("trade", "war_warning", 120))
var chart := {}           # the guest: the islands to pick from, see _ask_where()
var picked := false       # ... and one is picked, the host hasn't answered yet
var other_people := 0
var other_tier := 1
var _peer: ENetMultiplayerPeer
var _to := 0              # the other's number
var _wait := 0.0
var _settle := 0.0        # seconds of ordinary play until the line may no longer be silent for long, see _bear()
var _said_no := false
var _hello := []          # a guest who came before the game was ready
var _sent := {}           # first tile -> what the other was told stands there
var _sent_gen := -1
var _sent_own := []
var _harbours := {}      # first tile of ours -> what was last said of it
var _slow := 0.0
var _clock := {"units": 0.0, "town": 0.0, "keep": 0.0, "stats": 0.0}
var _rows := []           # buildings of theirs still to be put up
var _next_nid := 1
var _ships := {}          # number -> their Ship
var _squads := {}         # number -> their Squad


# --- opening, joining, leaving -------------------------------------------------------------

## The connection, made when it is first asked for.
static func get_or_make(tree: SceneTree) -> Node:
	if not is_instance_valid(here):
		here = new()
		here.name = "Net"
		here.my_name = remembered("name", OS.get_environment("USERNAME") if OS.get_environment("USERNAME") else "Player")
		here.my_colour = clampi(int(remembered("colour", "0")), 0, COLOURS.size() - 1)
		tree.root.add_child(here)
	return here


static func on() -> bool:
	return is_instance_valid(here) and here.state == ON


static func remembered(key: String, first: String) -> String:
	var c := ConfigFile.new()
	c.load(FILE)
	return str(c.get_value("multiplayer", key, first))


static func remember(key: String, v: String) -> void:
	var c := ConfigFile.new()
	c.load(FILE)
	c.set_value("multiplayer", key, v)
	c.save(FILE)


## The addresses a friend can use to reach this computer: [address, what it is], those of a private network first.
static func addresses() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		var p := a.split(".")
		if p.size() != 4 or a.begins_with("127.") or a.begins_with("169.254."):
			continue
		var n := int(p[0])
		var what := "Same house or network"
		if n == 25:
			what = "Hamachi"
		elif n == 26:
			what = "Radmin VPN"
		elif n == 100 and int(p[1]) in range(64, 128):
			what = "Tailscale"
		elif not (n == 10 or n == 192 and p[1] == "168" or n == 172 and int(p[1]) in range(16, 32)):
			what = "Internet"
		out.append([a, what])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[1] != "Same house or network" and y[1] == "Same house or network")
	return out


## Opens the running game to a second player. What went wrong, or "".
func open(port := PORT) -> String:
	stop()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port, 2)
	if err != OK:
		_peer = null
		trouble = "The game can't be opened: another program, or another copy of the game, uses port %d" % port
		changed.emit()
		return trouble
	is_host = true
	trouble = ""
	state = OPEN
	if is_instance_valid(game):
		choose_colour(my_colour)
	_peer.peer_disconnected.connect(_on_gone)
	changed.emit()
	return ""


## The player's own colour, also in the game that runs as long as nobody else is in it.
func choose_colour(k: int) -> void:
	my_colour = clampi(k, 0, COLOURS.size() - 1)
	remember("colour", str(my_colour))
	if is_instance_valid(game) and state in [OFF, OPEN]:
		game.world.colour = my_colour
		game.world.rival_colour = free_colour(game.world.rival_colour, my_colour)
		game.recolour()


## Looks for the game of a friend at an address, "1.2.3.4" or "1.2.3.4:port".
func join(address: String) -> String:
	stop()
	var at := address.strip_edges()
	var port := PORT
	if at.count(":") == 1:
		port = int(at.get_slice(":", 1))
		at = at.get_slice(":", 0)
	if at.is_empty() or (not at.is_valid_ip_address() and not at.contains(".") and at != "localhost"):
		trouble = "That is no address. It looks like 25.12.34.56"
		changed.emit()
		return trouble
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_client(at, port) != OK:
		_peer = null
		trouble = "%s can't be reached" % at
		changed.emit()
		return trouble
	is_host = false
	trouble = ""
	state = JOINING
	_wait = 0.0
	_to = 1
	_peer.peer_connected.connect(func(_id: int) -> void: _say(["hello", PROTOCOL, rules_code(), my_name, my_colour]))
	_peer.peer_disconnected.connect(_on_gone)
	changed.emit()
	return ""


## Ends it, telling the other. The guest hands over his game first.
func stop() -> void:
	if _peer:
		if state == ON and not is_host and is_instance_valid(game):
			_send_state(false)
		if _to and state != OFF:
			_say(["bye"])
		var p := _peer  # nothing that happens while it says goodbye may take it away
		p.peer_disconnected.disconnect(_on_gone)
		for k in 10:  # what was just said must still get out
			p.poll()
			OS.delay_msec(10)
		p.close()
	_peer = null
	_forget()
	state = OFF
	_to = 0
	other = ""
	changed.emit()


func _on_gone(id: int) -> void:
	if id != _to:
		return
	var name_ := other if other else "The host"
	var was := state
	_to = 0
	_take_away_units()
	if is_host:
		state = OPEN
		if was in [ON, LOADING]:
			_news("%s has left. Their town stays as it is until they come back" % name_)
	else:
		if was == ON:
			state = LOST
			_news("The connection to %s is gone. Your town is kept in their game: join again to go on" % name_)
			if is_instance_valid(game):
				game.set_speed(0.0)
		else:
			state = OFF
			if not _said_no:
				trouble = "%s has closed the game" % name_ if was != JOINING else "No game was found there"
		if _peer:
			_peer.close.call_deferred()  # we may be in the middle of its poll()
			_peer = null
	_forget()
	changed.emit()


func _forget() -> void:
	if is_instance_valid(game) and game.conquest:
		game.conquest.struck = Callable()
		game.conquest.heard = {}
	_sent = {}
	_sent_gen = -1
	_sent_own = []
	_harbours = {}
	_rows = []
	_hello = []
	offered = false
	asked = false
	trade_offered = false
	trade_asked = false
	war_in = 0.0
	war_mine = false
	if is_instance_valid(game) and game.market:
		game.market.forget()
	if is_instance_valid(game) and game.places:
		game.places.forget()
		game.telchines.forget()
	chart = {}
	picked = false
	_said_no = false


## The colour somebody wants, or the next that the other doesn't have.
static func free_colour(wanted: int, taken: int) -> int:
	wanted = clampi(wanted, 0, COLOURS.size() - 1)
	return wanted if wanted != taken else (wanted + 1) % COLOURS.size()


## What soldiers wear in a colour: [cloth, trim]. Empty for the first, which is their own.
static func livery(colour: int) -> Array:
	var c: Color = COLOURS[colour][1]
	return [] if colour == 0 else [c.lerp(Color("f2ead8"), 0.8), c.darkened(0.1)]


## Rules that differ make two games that differ: both need the same numbers.
static func rules_code() -> int:
	var all := ""
	for f: String in ["res://data/gamerules.cfg", "res://data/buildings.json"]:
		all += FileAccess.get_file_as_string(f).replace("\r", "")
	return hash(all)


## The game runs: main.gd says so once it is ready.
func attach(g: Node) -> void:
	game = g
	g.tree_exiting.connect(func() -> void:
		if game == g:
			game = null
			_ships.clear()
			_squads.clear()
			if state != LOADING:
				stop())
	g.army.struck = func(t: Squad, dmg: float, by: Variant) -> void: _say(["hit", t.nid, dmg, by.nid if by is Squad else by])
	g.fights.struck = func(t: Ship, dmg: float) -> void: _say(["shot", t.nid, dmg])
	g.army.struck_ship = g.fights.struck
	g.world.trading = g.world.trading and not g.world.war
	if is_host:
		if _hello:
			var h := _hello
			_hello = []
			_hear(h)
	elif state == LOADING:
		_say(["ready", g.world.shape_code()])
		_link()


## How long the line may be silent before it counts as cut: a computer that makes its islands says nothing for a while,
## later a few seconds are enough.
func _bear(loading: bool) -> void:
	var p: ENetPacketPeer = _peer.get_peer(_to) if _peer and _to else null
	if p:
		p.set_timeout(32, 90000 if loading else 8000, 120000 if loading else 20000)


# --- the line ---------------------------------------------------------------------------------

func _say(what: Array, sure := true) -> void:
	if _peer == null or _to == 0 or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_peer.set_target_peer(_to)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if sure else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	_peer.transfer_channel = 0 if sure else 1
	var raw := var_to_bytes(what)
	var packed := raw.size() > 1200  # the first byte says whether it is packed
	if packed:
		var head := PackedByteArray([1])
		head.append_array(var_to_bytes(raw.size()))
		head.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
		_peer.put_packet(head)
	else:
		_peer.put_packet(PackedByteArray([0]) + raw)


static func _open_letter(p: PackedByteArray) -> Array:
	if p.size() < 2:
		return []
	var v: Variant
	if p[0] == 1:
		var n: Variant = bytes_to_var(p.slice(1, 9))
		if not n is int or n <= 0 or n > 64_000_000:
			return []
		v = bytes_to_var(p.slice(9).decompress(n, FileAccess.COMPRESSION_ZSTD))
	else:
		v = bytes_to_var(p.slice(1))
	return v if v is Array and not v.is_empty() and v[0] is String else []


func _process(dt: float) -> void:
	if _peer == null:
		return
	var line := _peer  # held until this is over, whatever becomes of _peer
	line.poll()
	while _peer and _peer.get_available_packet_count() > 0:
		var from := _peer.get_packet_peer()
		var letter := _open_letter(_peer.get_packet())
		if letter.is_empty():
			continue
		if is_host and letter[0] == "hello":
			if _to and _to != from:
				_refuse(from, "Somebody else is already playing there")
				continue
			_to = from
		if from == _to:
			_hear(letter)
	if _peer == null:
		return
	if state == JOINING:
		_wait += dt
		if _wait > PATIENCE or _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			_peer.close()
			_peer = null
			state = OFF
			trouble = "Nobody answers there. Is the game open, the address right, and the game allowed through the firewall?"
			changed.emit()
		return
	if state != ON or not is_instance_valid(game):
		return
	if war_in > 0.0 and game.speed > 0.0:
		war_in -= dt
		if war_in <= 0.0:
			war_in = 0.0
			if war_mine:
				_say(["war", true])
				_make_war(true)
				_news("You are at war with %s" % other)
	if _settle > 0.0:
		_settle -= minf(dt, 0.1)  # one long frame is not a while
		if _settle <= 0.0:
			_bear(false)
	if _rows:
		for k in mini(PER_FRAME, _rows.size()):
			_put_up(_rows[k])
		_rows = _rows.slice(PER_FRAME)
		if _rows.is_empty():
			game.finish_foreign()
	for k: String in _clock:
		_clock[k] += dt
	if _clock["units"] >= UNITS:
		_clock["units"] = 0.0
		_say(_units(), false)
	if _clock["town"] >= TOWN:
		_clock["town"] = 0.0
		_send_town()
	if _clock["stats"] >= 2.0:
		_clock["stats"] = 0.0
		var a: Dictionary = game.about()
		_say(["stats", a["people"], a["tier"], game.places.wish(), game.economy.reached])
	if not is_host and _clock["keep"] >= KEEP:
		_clock["keep"] = 0.0
		_send_state(true)


func _refuse(id: int, why: String) -> void:
	var was := _to
	_to = id
	_say(["no", why])
	_to = was
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if _peer and is_host:
			_peer.disconnect_peer(id))


## A word from the other side.
func _hear(w: Array) -> void:
	match w[0]:
		"hello":  # to the host: may I play? [protocol, rules, name]
			if state != OPEN:
				return
			if not is_instance_valid(game):
				_hello = w
				return
			var why := ""
			if int(w[1]) != PROTOCOL or int(w[2]) != rules_code():
				why = "The two games are not the same version. Give your friend a fresh copy of the game"
			elif game.world.second < 0 and game.world.starts().is_empty():
				why = "There is no free Greek island left for a second player"
			if why:
				_refuse(_to, why)
				_to = 0
				trouble = why
				changed.emit()
				return
			other = str(w[3]).left(24)
			game.world.rival = other
			game.world.rival_colour = free_colour(int(w[4]), game.world.colour)
			game.recolour()
			state = LOADING
			_bear(true)
			if game.world.second < 0:  # here for the first time
				_ask_where()
				_news("%s is choosing an island" % other)
			else:
				_say(["start", game.invitation(my_name)])
				_news("%s is coming aboard" % other)
			changed.emit()
		"where":  # to the guest: pick your island [the host's name, the chart]
			if state not in [JOINING, CHOOSING]:
				return
			trouble = "That island was just taken. Pick another one" if picked else ""
			state = CHOOSING
			picked = false
			other = str(w[1]).left(24)
			chart = w[2]
			changed.emit()
		"pick":  # to the host: I want this one
			if state != LOADING or game.world.second >= 0:
				return
			if game.world.starts().is_empty():
				_refuse(_to, "There is no free Greek island left for a second player")
				return
			if int(w[1]) not in game.world.starts():  # settled in the meantime
				_ask_where()
				return
			game.make_room_for_two(int(w[1]))
			_say(["start", game.invitation(my_name)])
			_news("%s is coming aboard" % other)
		"no":
			trouble = str(w[1])
			_said_no = true
			_news(trouble)
			changed.emit()
		"start":  # to the guest: these islands, these rules, and your game if you were here before
			if state not in [JOINING, CHOOSING]:
				return
			state = LOADING
			_bear(true)
			other = str(w[1]["name"]).left(24)
			changed.emit()
			begin.emit(w[1])
		"ready":  # to the host: my islands stand; are they the same?
			if state != LOADING:
				return
			if int(w[1]) != game.world.shape_code():
				trouble = "The islands came out differently on the two computers. Both need the same copy of the game"
				_refuse(_to, trouble)
				_news(trouble)
				state = OPEN
				_to = 0
				changed.emit()
				return
			_link()
		"bye":
			if _to:
				if is_host:
					_peer.disconnect_peer(_to)
				else:
					_on_gone(_to)
		"state":
			game.world.guest_state = str(w[1])
		"speed":
			game.set_speed(float(w[1]), true)
			_news("%s has paused the game" % other if float(w[1]) == 0.0 else "%s: speed %d×" % [other, int(w[1])])
		"rules":
			var level := int(w[2])
			if game.economy.telchines != level:
				_news("The Telchines are %s now" % game.Telchines.LEVELS[level].to_lower() if level else "The Telchines have left these waters")
			else:
				_news("Sandbox is %s" % ("on: everything is free" if w[1] else "off"))
			game.economy.telchines = level
			game.economy.sandbox = bool(w[1])
			game.hud.sandbox_button.set_pressed_no_signal(game.economy.sandbox)
			game.hud.update_details()
		"war":
			_make_war(bool(w[1]))
			_news("%s declares war on you!" % other if w[1] else "Peace with %s" % other)
		"war_soon": _expect_war(float(w[1]), false)
		"trade_offer":
			trade_offered = true
			_news("%s would trade with you" % other)
			changed.emit()
		"trade":
			_open_trade(bool(w[1]))
			_news("%s opens their harbours to your ships" % other if w[1] else "%s has closed their harbours to your ships" % other)
		"board": game.market.hear(w[1], w[2])
		"deal":
			var done: Dictionary = game.market.settle(w[2], str(w[3]), w[4], float(w[5]), "guest" if is_host else "host")
			_say(["done", w[1], done])
			_tell_deal(w[2], str(w[3]), done)
		"done": game.market.answered(int(w[1]), w[2])
		"places": game.places.hear(w[1], w[2])
		"wreck": game.places.asked(int(w[1]), int(w[2]), float(w[3]))
		"cargo": game.places.answered(int(w[1]), int(w[2]), str(w[3]), float(w[4]))
		"lair": game.telchines.hurt(float(w[1]), "rival")
		"fetch": game.telchines.asked(int(w[1]), w[2])
		"loot": game.telchines.answered(int(w[1]), w[2])
		"rob": game.telchines.robbed(int(w[1]), float(w[2]))
		"stolen": game.telchines.stolen(w[1])
		"bounty":
			game.economy.gold += int(w[1])
			_news("%s sunk! +%d gold" % [Ship.KINDS["pirate"]["name"], int(w[1])])
		"offer":
			offered = true
			_news("%s offers peace" % other)
			changed.emit()
		"stats":
			other_people = int(w[1])
			other_tier = int(w[2])
			game.places.their_wish = str(w[3])
			game.telchines.their_reached = int(w[4])
			changed.emit()
		"own": _their_islands(w[1])
		"lost": game.lose_island(int(w[1]))
		"wall":
			var hb: Dictionary = game.world.occupant.get(w[1], {})
			if game.world.war and hb and not hb.has("foreign"):
				game.conquest.strike(hb, float(w[2]), true)  # what hands can do was reckoned there
		"harbours":
			for h: Vector2i in w[1]:
				game.conquest.heard[h] = w[1][h]
			for b: Dictionary in game.conquest.theirs + game.conquest.their_forts:
				game.conquest.hear(b)
		"taken":
			_rows = _rows.filter(func(r: Array) -> bool: return game.world.island.get(r[0] if r.size() == 1 else r[1][0], -1) != int(w[1]))
			game.take_island(int(w[1]), w[2], w[3])
			if not is_host:
				_send_state(true)
		"town":
			for h: Vector2i in w[1]:
				_rows.append([h])
			_rows.append_array(w[2])
		"units": _their_units(w[1], w[2])
		"dead": _their_dead(w[1], int(w[2]))
		"hit":
			for s: Squad in game.army.squads:
				if s.nid == int(w[1]) and not s.remote:
					var by: Variant = w[3] if w[3] is Vector2 else _squads.get(w[3])
					game.army._hit(s, float(w[2]), by if by is Vector2 or is_instance_valid(by) else null)
		"shot":
			for s: Ship in game.fleet.ships:
				if s.nid == int(w[1]) and not s.remote:
					s.hp -= float(w[2])
					s.struck_by = "rival"


## Shows the guest the islands: a chart as MapSketch draws it, with what grows on each, and which are free.
func _ask_where() -> void:
	var w: World = game.world
	var c := MapSketch.of_world(w)
	for i in w.islands.size():
		c["isles"][i]["grows"] = w.islands[i]["fertility"].duplicate()
		c["isles"][i]["start"] = i in w.starts()
	c["host"] = w.home
	c["inks"] = [COLOURS[w.rival_colour][1], COLOURS[w.colour][1]]  # the guest's, the host's
	c["thera"] = w.islands[0]["fertility"].duplicate()
	_say(["where", my_name, c])


## The guest takes an island.
func pick(i: int) -> void:
	if state == CHOOSING and not picked:
		picked = true
		trouble = ""
		_say(["pick", i])
		changed.emit()


## Both stand in the same world now: everything is told anew.
func _link() -> void:
	_forget()
	game.conquest.struck = func(at: Vector2i, dmg: float) -> void: _say(["wall", at, dmg])
	for b: Dictionary in game.world.foreign.duplicate():
		game.drop_foreign(b)
	_take_away_units()
	game.market.tell = _say
	game.places.tell = _say
	game.telchines.tell = _say
	state = ON
	_settle = 5.0  # what waited while the islands were made must be answered first, else the line counts as cut at once
	for k: String in _clock:
		_clock[k] = 0.0
	if is_host:
		_say(["rules", game.economy.sandbox, game.economy.telchines])
		_say(["speed", game.speed])
		if game.world.war:
			_say(["war", true])
		else:
			_say(["trade", game.world.trading])
	var says := "You play with %s now. They settle %s" % [other, game.world.islands[game.world.second if is_host else game.world.home]["name"]]
	if not is_host and game.world.colour != my_colour:
		says += ". %s is their colour, so you have %s" % [COLOURS[my_colour][0], COLOURS[game.world.colour][0].to_lower()]
	_news(says)
	changed.emit()


func _news(text: String) -> void:
	if is_instance_valid(game) and game.hud:
		game.message = text
		game.hud.update_info()


# --- what both share ------------------------------------------------------------------------

func tell_speed(v: float) -> void:
	if state == ON:
		_say(["speed", v])


func tell_rules() -> void:
	if state == ON:
		_say(["rules", game.economy.sandbox, game.economy.telchines])


## A ship of the Telchines that his ships struck last has gone down.
func tell_bounty(gold: int) -> void:
	if state == ON:
		_say(["bounty", gold])


## War breaks out after a while, so that the ships of traders can get away. Harbours close at once.
func declare_war() -> void:
	if state == ON and not game.world.war and war_in <= 0.0:
		_say(["war_soon", war_warning])
		_expect_war(war_warning, true)


func _expect_war(after: float, mine: bool) -> void:
	game.world.trading = false
	trade_offered = false
	trade_asked = false
	war_mine = war_mine or mine
	war_in = maxf(after, 0.01)
	_news("War with %s in %s" % [other, UiTheme.clock(after)] if mine else "%s declares war on you! It begins in %s" % [other, UiTheme.clock(after)])
	changed.emit()


## Would like to trade, takes the other's offer, or closes the harbours again.
func trade(open_: bool) -> void:
	if state != ON or game.world.war or war_in > 0.0:
		return
	if not open_:
		_say(["trade", false])
		_open_trade(false)
		_news("Your harbours are closed to %s" % other)
	elif trade_offered:
		_say(["trade", true])
		_open_trade(true)
		_news("You trade with %s now. Put their harbour on a route, and set up your own market" % other)
	else:
		trade_asked = true
		_say(["trade_offer"])
		_news("You offer %s to trade" % other)
		changed.emit()


func _open_trade(on_: bool) -> void:
	game.world.trading = on_
	trade_offered = false
	trade_asked = false
	changed.emit()


## What the other's ship did at a harbour of ours.
func _tell_deal(place: Variant, kind: String, done: Dictionary) -> void:
	if not place is Vector2i or done.is_empty():
		return
	var gold := 0
	var goods := PackedStringArray()
	for g: String in done:
		gold += int(done[g][1])
		goods.append("%d %s" % [int(done[g][0]), game.hud.nice(g).to_lower()])
	_news("%s %s %s for %s gold" % [other, "bought" if kind == "buy" else "sold you", ", ".join(goods), UiTheme.thousands(gold)])
	game.hud.update_stats()


## Offers peace, or takes the other's offer.
func make_peace() -> void:
	if state != ON or not game.world.war:
		return
	if offered:
		_say(["war", false])
		_make_war(false)
		_news("Peace with %s" % other)
	else:
		asked = true
		_say(["offer"])
		_news("You offer %s peace" % other)
		changed.emit()


func _make_war(on_: bool) -> void:
	game.world.war = on_
	game.world.trading = false
	trade_offered = false
	trade_asked = false
	war_in = 0.0
	war_mine = false
	offered = false
	asked = false
	if not on_:
		for s: Squad in game.army.squads:
			if s.target is Squad:
				s.target = null
				s.fighting = false
	changed.emit()


## An island of ours has fallen: all that stands there goes to the other.
func tell_taken(i: int, rows: Array, stock: Dictionary) -> void:
	_say(["taken", i, rows, stock])
	if not is_host:
		_send_state(true)


# --- towns ------------------------------------------------------------------------------------

func _send_town() -> void:
	var w: World = game.world
	var own := range(w.islands.size()).filter(w.is_mine)
	if own != _sent_own:
		_sent_own = own
		_say(["own", own])
	var how := {}  # how our harbours stand
	for b: Dictionary in w.buildings:
		if (b["type"] == "warehouse" or (b["type"] in World.FORTS and (b.has("hp") or _harbours.has(b["tiles"][0])))) and w.is_mine(b["island"]):
			var says: Array = game.conquest.says(b)
			if _harbours.get(b["tiles"][0]) != says:
				_harbours[b["tiles"][0]] = says
				how[b["tiles"][0]] = says
	if how:
		_say(["harbours", how])
	_slow += TOWN
	if w.gen == _sent_gen and _slow < 2.0:
		return
	_slow = 0.0
	_sent_gen = w.gen
	var gone := []
	var rows := []
	var now := {}
	for b in w.buildings:
		if w.types[b["type"]].get("enemy", false) or not w.is_mine(b["island"]):
			continue
		var key: Vector2i = b["tiles"][0]
		var row := [b["type"], b["tiles"], b.get("rot", 0), b.get("tier", 0), b.get("villa", -1), game._fire_lit(b)]
		now[key] = hash(row)
		if _sent.get(key) != now[key]:
			rows.append(row)
	for h: Vector2i in w.woods:
		if w.woods[h] and w.is_mine(w.island.get(h, -1)):
			now[h] = 1
			if _sent.get(h) != 1:
				rows.append(["trees", [h], 0, 0, -1, false])
	for key: Vector2i in _sent:
		if not now.has(key):
			gone.append(key)
	_sent = now
	if gone or rows:
		_say(["town", gone, rows.slice(0, ROWS)])
		for k in range(ROWS, rows.size(), ROWS):
			_say(["town", [], rows.slice(k, k + ROWS)])


## One building of theirs, as _send_town told it; [first tile] alone: it is gone.
func _put_up(row: Array) -> void:
	var w: World = game.world
	if row.size() == 1:
		var old: Dictionary = w.occupant.get(row[0], {})
		if old.has("foreign"):
			game.drop_foreign(old)
		if w.woods.get(row[0], false) and not w.is_mine(w.island.get(row[0], -1)):
			w.unplant(row[0])
		return
	if not w.types.has(row[0]):
		return
	var tiles: Array[Vector2i] = []
	tiles.assign(row[1])
	var known := {"rot": int(row[2]), "lit": bool(row[5])}
	if int(row[3]) > 0:
		known["tier"] = int(row[3])
	if int(row[4]) >= 0:
		known["villa"] = int(row[4])
	var there: Dictionary = w.occupant.get(tiles[0], {})
	if there.has("foreign") and there["type"] == row[0] and there["tiles"] == tiles and there.get("rot", 0) == known["rot"] \
			and there.get("tier", 0) == known.get("tier", 0) and there.get("villa", -1) == known.get("villa", -1):
		there["lit"] = known["lit"]  # only its fire has gone out, or burns again
		game.light_foreign(there)
		return
	for h in tiles:
		var o: Dictionary = w.occupant.get(h, {})
		if o.has("foreign"):
			game.drop_foreign(o)
		elif not o.is_empty() or not w.terrain.has(h):
			return
	if row[0] == "trees":
		if not w.woods.get(tiles[0], false):
			w.plant(tiles[0])
		return
	game.put_foreign(row[0], tiles, known)


## The islands the other holds. When both claim one, it is the host's.
func _their_islands(list: Array) -> void:
	var w: World = game.world
	for i in w.islands.size():
		if i in list:
			if w.is_mine(i):
				if is_host:
					_say(["lost", i])
					continue
				game.lose_island(i)
			w.claim_island(i, "rival")
		elif w.owner(i) == "rival":
			w.claim_island(i, "")
	game.hud.update_stats()


# --- ships and soldiers -----------------------------------------------------------------------

func _nid(o: Node) -> int:
	if o.nid == 0:
		o.nid = _next_nid
		_next_nid += 1
	return o.nid


## Where something on its way will be in a moment.
static func ahead(at: Vector2, path: PackedVector2Array, far: float) -> Vector2:
	for p in path:
		var d := at.distance_to(p)
		if d >= far:
			return at.lerp(p, far / maxf(d, 0.001))
		far -= d
		at = p
	return at


## Our ships and soldiers; from the host also the Telchines' ships and the guards of their lair.
func _units() -> Array:
	var ships := []
	for s: Ship in game.fleet.ships:
		if not s.remote and s.kind != "kraken":
			var to := ahead(s.plane_pos(), s.path if s.wait <= 0.0 else PackedVector2Array(), s.knots() * LEAD * game.speed)
			ships.append([_nid(s), s.kind, s.plane_pos(), to, s.rotation.y, s.hp, s.title, s.fighting, ShipView.aboard(s), s.level, s.might, s.hunts, s.bare])
	var squads := []
	for s: Squad in game.army.squads:
		if (s.side == "player" or (s.lair and not s.remote)) and s.aboard == null:
			var foe: int = 0 if not s.target is Squad or not is_instance_valid(s.target) else s.target.nid if s.target.remote else -_nid(s.target)  # one of his, or below 0 one from here
			var to := ahead(s.plane_pos(), s.path, s.pace() * LEAD * game.speed)
			squads.append([_nid(s), s.kind, s.plane_pos(), to, s._heading, s.hp, s.form, s.abreast, s.order, s.fighting,
				s.shock_until > game.army.time, foe, s.morale, s.title, s.might])
	return ["units", ships, squads]


func _their_units(ships: Array, squads: Array) -> void:
	var seen := {}
	for r: Array in ships:
		seen[r[0]] = true
		var s: Variant = _ships.get(r[0])
		if not is_instance_valid(s):
			if not Ship.KINDS.has(r[1]):
				continue
			s = game.fleet._make_ship(r[1], r[2], true)
			s.nid = r[0]
			s.title = str(r[6])
			s.level = int(r[9])
			s.might = float(r[10])
			if r[12]:
				s.bare = true
				game.fleet.repaint()
			if not s.is_wild():
				(s.bar.material_override as StandardMaterial3D).albedo_color = game.colour_of("rival")
			_ships[r[0]] = s
		s.remove_meta("unseen")
		s.hp = float(r[5])
		s.fighting = bool(r[7])
		s.told = r[8]
		s.hunts = bool(r[11])
		if s.plane_pos().distance_to(r[2]) > 9.0:
			s.position = Vector3(r[2].x, 0, r[2].y)
		var way: Vector2 = r[3] - s.plane_pos()
		if way.length() < 0.08 or game.speed <= 0.0:
			s.path = PackedVector2Array()
			s.rotation.y = lerp_angle(s.rotation.y, r[4], 0.4)
		else:
			s.path = PackedVector2Array([r[3], r[3] + way.normalized() * 0.5])  # the second so that it doesn't slow down for the first
			s.speed_mult = 1.0
			s.speed_mult = clampf(way.length() / (LEAD * game.speed) / maxf(s.knots(), 0.01), 0.1, 4.0)
	for id in _ships.keys():
		if not seen.has(id) and _unseen(_ships[id]):
			_ship_gone(id)
	seen.clear()
	for r: Array in squads:
		seen[r[0]] = true
		var s: Variant = _squads.get(r[0])
		if not is_instance_valid(s):
			if not Squad.KINDS.has(r[1]):
				continue
			var side: String = "pirates" if Squad.KINDS[r[1]]["side"] == "pirates" else "rival"
			s = game._make_squad(r[1], r[2], side)
			s.remote = true
			s.lair = side == "pirates"
			s.might = float(r[14])
			s.nid = r[0]
			s.title = str(r[13])
			s.turn_to(Vector2(sin(r[4]), cos(r[4])), true)
			if side == "rival":
				((s.get_meta("bar") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = game.colour_of("rival")
			_squads[r[0]] = s
		s.remove_meta("unseen")
		s.hp = maxf(float(r[5]), 0.01)
		s.regain_men()
		s.form = r[6]
		s.abreast = int(r[7])
		s.order = r[8]
		s.shock_until = game.army.time + 1.0 if r[10] else 0.0
		s.morale = float(r[12])
		s.target = null
		if r[11] < 0 and is_instance_valid(_squads.get(-r[11])):
			s.target = _squads[-r[11]]
		for o: Squad in game.army.squads:
			if r[11] > 0 and o.nid == r[11] and not o.remote:
				s.target = o
		s.fighting = bool(r[9]) and s.target != null
		if s.plane_pos().distance_to(r[2]) > 7.0:
			s.position = Vector3(r[2].x, 0, r[2].y)
			for m: Worker in s.men:
				m.at = Vector2.INF
		var way: Vector2 = r[3] - s.plane_pos()
		if way.length() < 0.12 or game.speed <= 0.0:
			s.path = PackedVector2Array()
			s.facing = r[4]
			s.haste = 1.0
		else:
			s.path = PackedVector2Array([r[3]])
			s.facing = NAN
			s.haste = 1.0
			s.haste = clampf(way.length() / (LEAD * game.speed) / maxf(s.pace(), 0.01), 0.2, 3.0)
	for id in _squads.keys():
		if not seen.has(id) and _unseen(_squads[id]):
			if is_instance_valid(_squads[id]) and game.army.squads.has(_squads[id]):
				game.army._drop(_squads[id])  # went aboard
			_squads.erase(id)


## Whether nothing has been said of it for a while: that it has fallen may come later than that it is no longer there.
static func _unseen(o: Variant) -> bool:
	if not is_instance_valid(o):
		return true
	if not o.has_meta("unseen"):
		o.set_meta("unseen", Time.get_ticks_msec())
	return Time.get_ticks_msec() - int(o.get_meta("unseen")) > 1200


func _ship_gone(id: int, sunk := false) -> void:
	var s: Variant = _ships.get(id)
	_ships.erase(id)
	if is_instance_valid(s) and game.fleet.ships.has(s):
		game.fleet.ships.erase(s)
		if sunk:
			s.hp = 0.0
		game.fleet._on_ship_removed(s)


func _their_dead(what: String, id: int) -> void:
	if what == "ship":
		if is_instance_valid(_ships.get(id)) and not _ships[id].is_wild():
			_news("A ship of %s has gone down" % other)
		_ship_gone(id, true)
		return
	var s: Variant = _squads.get(id)
	_squads.erase(id)
	if is_instance_valid(s) and game.army.squads.has(s):
		s.hp = 0.0
		s.lose_men()
		game.army._victory(s)
		_news("%s beaten!" % s.title if s.side == "pirates" else "%s of %s: beaten!" % [s.title, other])
		game.army._drop(s)


## A squad or ship of ours has fallen.
func tell_dead(o: Node) -> void:
	if state == ON and o.nid and not o.remote:
		_say(["dead", "ship" if o is Ship else "squad", o.nid])


func _take_away_units() -> void:
	if is_instance_valid(game):
		for id in _ships.keys():
			_ship_gone(id)
		for s: Variant in _squads.values():
			if is_instance_valid(s) and game.army.squads.has(s):
				game.army._drop(s)
	_ships.clear()
	_squads.clear()


# --- keeping the guest's game --------------------------------------------------------------------

func _send_state(soon: bool) -> void:
	var d: Dictionary = game.packed()
	if not soon:
		_say(["state", pack_state(d)])
		return
	WorkerThreadPool.add_task(func() -> void:
		var text := pack_state(d)
		(func() -> void: _say(["state", text])).call_deferred())


static func pack_state(d: Dictionary) -> String:
	var raw := JSON.stringify(d).to_utf8_buffer()
	return "%d:%s" % [raw.size(), Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_ZSTD))]


static func open_state(text: String) -> Dictionary:
	var n := int(text.get_slice(":", 0))
	if n <= 0 or n > 200_000_000:
		return {}
	var d: Variant = JSON.parse_string(Marshalls.base64_to_raw(text.get_slice(":", 1)).decompress(n, FileAccess.COMPRESSION_ZSTD).get_string_from_utf8())
	return d if d is Dictionary else {}
