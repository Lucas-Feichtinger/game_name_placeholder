class_name Worker
extends Node3D
## One person on the map: somebody at work by a building, a carrier, or a soldier. The figure, its clothes and its
## movements come from figures.gd; this gives it a place, a look and something to do. Nothing here runs from frame to
## frame: the graphics card plays the movement until it is told another.
## Kinds of work: chop, hammer, dig, harvest, stir, carry, pray, wave, write, exercise, sweep; walk and haul (a carrier on
## its way, empty or with a load) are moved by the game.

const Rig := preload("res://scripts/rig.gd")
const Figures := preload("res://scripts/figures.gd")
const TALL := 1.2   # soldiers are drawn bigger than townspeople, or a fight could not be made out
const LIFT := 0.75  # and in front of the grass and flowers about them
const FAR := 200.0  # from here on a figure is too small to see

var kind := "carry":
	set(v):
		if v != kind:
			kind = v
			_show()
var active := true:
	set(v):
		if v != active:
			active = v
			_show()
var arms := "none"      # how a soldier fights: none, spear, sword, pole, bow (Figures.ARMY)
var doing := ""         # the movement that is playing
var until := 0.0        # a blow, a parry: until then (Rig.clock) nothing else begins
var down := false       # struck down
var _body := MeshInstance3D.new()
var _play := Vector4(0, 1, 0, 1)

# --- a soldier in his squad (squad.gd moves him)
var at := Vector2.INF   # where he stands in the world
var face := 0.0
var foe: Worker = null  # the man he fights
var squad: Squad = null
var soon := []          # a blow or an arrow that is on its way to him: [when, how it ends, from which way]
var loose := []         # his own that is about to land or leave the string: [when, from where]
var next := 0.0         # when he may strike again
var off := Vector2.ZERO # how far out of line he stands
var pace := 1.0
var doomed := 0.0       # his squad has lost him: he falls to the next blow, or at this moment


static func make(kind_: String, look: int, east := false) -> Worker:
	var w := Worker.new()
	look = absi(look)
	var tool := {"carry": "crate", "haul": "sack"}.get(kind_, Figures.TOOLS.get(kind_, "")) as String
	var who := look % Figures.GREEKS
	if east:
		who = Figures.GREEKS + look % (Figures.TOWN.size() - Figures.GREEKS)
	var dyes: Array = Figures.EAST_DYES if east else Figures.DYES
	var c := (look / 7) % dyes.size()
	w._wear(Figures.town_mesh(who, tool), dyes[c], dyes[(c + 1 + (look / 61) % (dyes.size() - 1)) % dyes.size()], look / 3, Figures.HAIRS[1] if east else Figures.HAIRS[(look / 11) % Figures.HAIRS.size()])
	w._body.set_instance_shader_parameter("lift", 0.3)
	w.kind = kind_
	w._show()
	return w


## A soldier of a squad kind (Squad.KINDS); i varies the shield, the face and the colours.
static func soldier(kind_: String, i: int) -> Worker:
	var w := Worker.new()
	var who := kind_ if Figures.ARMY.has(kind_) else "crew"
	var looks: Array = Figures.ARMY[who]
	var a: Array = looks[i % looks.size()]
	w.arms = a[5]
	var fade := 1.0 - 0.07 * (i * 5 % 4)  # one man's cloak is older than the next one's
	w._wear(Figures.soldier_mesh(who, i), a[6] * Color(fade, fade, fade), a[7] * Color(fade, fade, fade) if i % 5 or who != "hoplites" else Color("e6dfc8"), i * 7 + 1, Figures.HAIRS[(i * 3) % 3])
	w._own = [a[6] * Color(fade, fade, fade), a[7] * Color(fade, fade, fade) if i % 5 or who != "hoplites" else Color("e6dfc8")]
	w._body.scale = Vector3.ONE * TALL
	w._body.set_instance_shader_parameter("lift", LIFT)
	w.kind = "stand"
	w.active = false
	w.off = Vector2(sin(i * 12.9) * 0.09, sin(i * 78.2) * 0.1)
	w.pace = 0.92 + 0.16 * fposmod(sin(i * 37.7) * 43.7, 1.0)
	w._begin("ease_" + w.arms, Rig.clock - i * 1.37)
	return w


var _own := []  # a soldier's cloth and trim as he was made

## Back in his own colours.
func undress() -> void:
	if _own:
		dye(_own[0], _own[1])


## Other colours than he was made with: those of his player.
func dye(cloth: Color, trim: Color) -> void:
	for e: Array in [["cloth", cloth], ["trim", trim]]:
		_body.set_instance_shader_parameter(e[0], Vector3(e[1].r, e[1].g, e[1].b))


func _wear(mesh: ArrayMesh, cloth: Color, trim: Color, look: int, hair: Color) -> void:
	_body.mesh = mesh
	_body.visibility_range_end = FAR
	_body.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 1.9, 2.4))  # the shader moves him, the engine doesn't know
	var skin: Color = Figures.SKINS[look % Figures.SKINS.size()]
	for e: Array in [["cloth", cloth], ["trim", trim], ["skin", skin], ["hair", hair]]:
		_body.set_instance_shader_parameter(e[0], Vector3(e[1].r, e[1].g, e[1].b))
	add_child(_body)


## What he does goes with his kind and whether he is at it.
func _show() -> void:
	var what: String = {"walk": "walk_" + arms, "stand": "ease_" + arms}.get(kind, kind)
	do(what if active else "ease_" + arms)


## Begins a movement, unless it is playing already. `late`: how far into it, in seconds.
func do(what: String, late := -1.0, rate := 1.0) -> void:
	if what == doing:
		return
	_begin(what, Rig.clock - (late if late >= 0.0 else fposmod((get_instance_id() % 9973) * 0.37, 5.0)), rate)


## A movement that is done once, from its beginning: a blow, a parry. How long it takes.
func act(what: String, rate := 1.0) -> float:
	doing = ""
	_begin(what, Rig.clock, rate)
	var long: float = Figures.the_rig().moves[what]["secs"] / rate
	until = Rig.clock + long
	return long


func _begin(what: String, began: float, rate := 1.0) -> void:
	_body.set_instance_shader_parameter("was", _play)
	_body.set_instance_shader_parameter("since", Rig.clock if doing or until > 0.0 else -9.0)
	_play = Figures.the_rig().play(what, began, rate)
	_body.set_instance_shader_parameter("play", _play)
	doing = what


## Struck down: he falls and stays lying. `way`: where the blow went, in the world; `late`: seconds from now.
func fall(way := Vector2.ZERO, late := 0.0) -> void:
	down = true
	kind = "fallen"
	var ways := ["die_back", "die_spin", "die_side", "die_front"]
	doing = ""
	_begin(ways[absi(hash(get_instance_id())) % 4], Rig.clock + late, 0.9 + (get_instance_id() % 97) * 0.0026)
	if way != Vector2.ZERO:
		rotation.y = atan2(-way.x, -way.y)


## The ground takes him.
func sink() -> void:
	_body.set_instance_shader_parameter("gone", Rig.clock)
