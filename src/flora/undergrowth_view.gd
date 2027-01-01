class_name UndergrowthView
extends Sprite2D
## One cached illustration per cluster. Wind rotates the picture around the root.

const ATLAS := preload("res://art/flora/botany.png")
const CELL := 160
const STONE := 33

var kind: String
var _phase: float


static func region(index: int) -> Rect2:
	return Rect2(Vector2(index % 6, floori(index / 6.0)) * CELL, Vector2.ONE * CELL)


static func illustration(species: String) -> Rect2:
	return region(Botany.NAMES.keys().find(species))


func setup(cluster: GardenModel.Cluster) -> void:
	kind = cluster.kind
	position = cluster.position
	texture = ATLAS
	region_enabled = true
	region_rect = illustration(kind)
	centered = false
	offset = Vector2(-80, -143)
	_phase = (cluster.variation_seed % 991) * 0.41
	flip_h = (cluster.variation_seed & 64) != 0
	var width := 29.0 + 2 * sin(_phase)
	if kind in ["bank_moss", "sphagnum", "flower_grass", "ivy"]:
		width = 24.0 + 5 * cos(_phase)
	scale = Vector2.ONE * width / CELL


func sway(time: float) -> void:
	rotation = 0.043 * sin(time * 1.35 + _phase) + 0.018 * sin(time * 2.7 + _phase)
