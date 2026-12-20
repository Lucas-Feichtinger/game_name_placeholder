extends RefCounted
## Every description in the game, from data/texts.json: one short sentence for each building, good, kind of people,
## ship and button. Names of buildings live in buildings.json, names of people in gamerules.cfg.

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


## [name, sentence, key] of a button or tool.
static func ui(id: String) -> Array:
	return all()["ui"].get(id, [id.capitalize(), "", ""])
