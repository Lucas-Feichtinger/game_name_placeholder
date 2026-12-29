extends RefCounted
## One tile of city wall. variant: which neighbours it joins, 1 north, 2 east, 4 south, 8 west; tier over 10: the Jade isles'.

const W := preload("res://scripts/grown_walls.gd")
const WAYS := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]


static func build(b: Models.Builder, tier: int, variant: int, _far: int) -> void:
	var east := tier > 10
	var joins := variant & 15
	var look := variant >> 4 & 3  # Main.fort_look: cloth, ivy, a shield
	if joins in [0, 2, 8, 10]:  # straight on, or the end of one
		W.stretch(b, Vector3(-W.HALF, 0, 0), Vector3(W.HALF, 0, 0), east, 3, W.HIGH, look)
	elif joins in [1, 4, 5]:
		W.stretch(b, Vector3(0, 0, W.HALF), Vector3(0, 0, -W.HALF), east, 5, W.HIGH, look)
	else:
		for k in 4:
			if joins & (1 << k):
				W.stretch(b, WAYS[k] * 0.2, WAYS[k] * W.HALF, east, 7 + k * 100, W.HIGH, 2 if look == 2 else 0)
		W.pier(b, Vector3.ZERO, east, 11)
