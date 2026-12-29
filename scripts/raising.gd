extends Node
## How a new building goes up (user, 2026-12-26: "something heavy is dropped on earth. And then some building rising up with
## nails and hammers"): it lands with a boom and dust, and grows with every stroke of the hammer until the last knock.
## The sounds were picked by the user on 2026-12-27 out of free samples (assets/sounds/README.md). They all share one
## beat, KNOCKS, so whoever makes a new one keeps to it.
## Use it with `const Raising := preload("res://scripts/raising.gd")`: play.bat starts without the editor's class list.

const BattleFx := preload("res://scripts/battle_fx.gd")
const KNOCKS := [0.51, 0.7, 0.87, 1.15]     # seconds: three strokes of the hammer and the last knock
const HEIGHTS := [0.24, 0.45, 0.65, 0.83, 1.0]  # how much of it stands: at once, and after each of them
const AGAIN := 3.0  # houses placed this soon after one another get the short sound
const STONE := ["stonequarry", "quarry", "stonemason", "sculptor", "coppermine", "tinmine", "jademine", "claypit", "earthpit", "smelter",
	"foundry", "charcoal", "porcelain", "saltworks", "rammersyard", "watchtower", "wall", "gate", "harbourtower", "stockade"]
const BIG := ["warehouse", "temple", "agora", "bathhouse", "gymnasium", "architects", "barracks", "shrine", "shennong", "jiaodi", "fort", "warworkshop"]
const HOUSE := ["house", "storehouse"]
const SOUNDS := ["house", "bamboo", "saw", "stone", "temple", "short"]

var game: Node
var last := ""          # the sound heard last (tests ask for it)
var _players := {}
var _house_at := -INF   # when the last house was placed


func _init(g: Node = null) -> void:
	game = g


func _ready() -> void:
	for s: String in SOUNDS:
		var path := "res://assets/sounds/build_%s.wav" % s
		if not ResourceLoader.exists(path):  # a game without its sounds is still a game
			continue
		var p := AudioStreamPlayer.new()
		p.stream = load(path)
		p.max_polyphony = 3
		add_child(p)
		_players[s] = p


## Which sound a building goes up with, "" for fields and roads: they are laid, not built.
static func sound_of(id: String, def: Dictionary) -> String:
	if def.has("module_of") or id in World.ROADS:
		return ""
	if id in BIG:
		return "temple"
	if id in STONE:
		return "stone"
	if def.get("region", "") == "east":
		return "bamboo"
	return "house" if id in HOUSE else "saw"


func play(sound: String) -> void:
	last = sound
	if _players.has(sound):
		_players[sound].play()


## Buildings just placed with one click go up together, with one sound.
func raise(list: Array) -> void:
	list = list.filter(func(b: Dictionary) -> bool: return b.has("node") and sound_of(b["type"], game.world.types[b["type"]]) != "")
	if list.is_empty():
		return
	var id: String = list[0]["type"]
	var sound := sound_of(id, game.world.types[id])
	if game.world.is_house(id):
		var now := Time.get_ticks_msec() / 1000.0
		if list.size() > 1 or now - _house_at < AGAIN:
			sound = "short"
		_house_at = now
	play(sound)
	for b: Dictionary in list:
		_grow(b["node"].get_child(0))  # the house alone: whoever works there keeps their size
		_dust(b, 2)


## A building set down somewhere else. The boom alone was not liked (user, 2026-12-28), so it goes up like a new one.
func land(b: Dictionary) -> void:
	if not b.has("node") or sound_of(b["type"], game.world.types[b["type"]]) == "":  # trees, fields, roads
		return
	play("short")
	_grow(b["node"].get_child(0))
	_dust(b, 2)


func _grow(node: Node3D) -> void:
	node.scale.y = HEIGHTS[0]
	var t := node.create_tween()  # goes with the node, if that is drawn anew or pulled down meanwhile
	var at := 0.0
	for k in KNOCKS.size():
		t.tween_interval(KNOCKS[k] - at)
		t.tween_property(node, "scale:y", HEIGHTS[k + 1], 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		at = KNOCKS[k] + 0.1


func _dust(b: Dictionary, n: int) -> void:
	var fx: Node3D = BattleFx.of(game.squad_root)
	for h: Vector2i in b["tiles"]:
		var p := Tile.to_plane(h)
		fx.dust(Vector3(p.x, TerrainChunk.height_at(game.world, p), p.y), n, 0.14)
