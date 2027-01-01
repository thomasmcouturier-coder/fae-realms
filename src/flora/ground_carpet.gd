class_name GroundCarpet
extends Sprite2D
## Each bank owns one transparent texture. Commit all changed radii in one paint.

const CARPET := preload("res://art/flora/carpet.png")
const ROWS := [Botany.MARSH, Botany.SHADE, Botany.NEEDLES, Botany.MEADOW]
const TILE := 320
var _tiles: Dictionary[String, Sprite2D] = {}
var _ages: Dictionary[String, int] = {}
var _dirty := false
var revisions := 0


static func radius(steps: int) -> float:
	return 4.0 + 35.0 * steps / Botany.CARPET_STEPS


func add_patch(cluster: GardenModel.Cluster) -> void:
	var tile := Sprite2D.new()
	var variation := cluster.variation_seed
	tile.texture = CARPET
	tile.position = cluster.position
	tile.region_enabled = true
	var cell := Vector2(variation % 4, ROWS.find(cluster.zone))
	tile.region_rect = Rect2(cell * TILE, Vector2.ONE * TILE)
	tile.scale = Vector2(0.25, 0.19 + 0.003 * ((variation >> 4) % 9))
	tile.rotation = 0.06 * (((variation >> 2) % 13) - 6)
	tile.flip_h = (variation & 64) != 0
	tile.flip_v = (variation & 8) != 0
	tile.use_parent_material = true
	$Canvas/Paint.add_child(tile)
	_tiles[cluster.id] = tile
	grow(cluster.id, cluster.growth_steps)


func grow(id: String, steps: int) -> void:
	if _ages.get(id, -1) == steps:
		return
	_ages[id] = steps
	_tiles[id].self_modulate.a = radius(steps) / 40.0
	_dirty = true


func flush() -> void:
	if _dirty:
		$Canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
		visible = true
		_dirty = false
		revisions += 1
