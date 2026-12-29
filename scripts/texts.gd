extends RefCounted
## Every description in the game, from data/texts.json: one short sentence for each building, good, kind of people,
## ship and button. Names of buildings live in buildings.json, names of people in gamerules.cfg.

const Keys := preload("res://scripts/keys.gd")

static var _all := {}


static func all() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://data/texts.json"))
	return _all


static func building(id: String) -> String:
	return all()["buildings"].get(id, "")


static func good(g: String) -> String:
	return all()["goods"].get(g, ["", ""])[1]


static func good_name(g: String) -> String:
	return all()["goods"].get(g, [g.replace("_", " ").capitalize()])[0]


static func people(tier: int) -> String:
	return all()["people"].get(str(tier), "")


static func ship(kind: String) -> String:
	return all()["ships"].get(kind, "")


## [name, sentence, key] of a button or tool. The key is an action of keys.gd in the file, also in the sentence as {action}.
static func ui(id: String) -> Array:
	var t: Array = all()["ui"].get(id, [id.capitalize(), "", ""]).duplicate()
	for a: String in Keys.ACTIONS:
		t[1] = t[1].replace("{%s}" % a, Keys.word(a))
	if Keys.ACTIONS.has(t[2]):
		t[2] = Keys.word(t[2])
	return t
