extends RefCounted
## The tower: stands alone or in the city wall, one tile. variant as citywall.gd (walls run into its sides).

const W := preload("res://scripts/grown_walls.gd")


static func build(b: Models.Builder, tier: int, _variant: int, _far: int) -> void:
	W.tower(b, Vector3.ZERO, 0.66, 2.15, tier > 10, 31)
	var f := Transform3D(Basis(), Vector3(-0.66, 0, 0.66))
	W.cloth(b, f, 0.66, 0.98, 1.86, 0.4, tier > 10, 50)
	W.torch(b, f, 0.2, 0.9, tier > 10, 54)
	W.torch(b, f, 1.12, 0.9, tier > 10, 58)
	W.ivy(b, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.66, 0, 0.66)), 0.9, 1.3, 62)
	W.flag(b, Vector3(0.52, 2.2, 0.76), 1.5, tier > 10, 44)
