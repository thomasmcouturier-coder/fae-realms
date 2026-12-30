extends Node2D
## An opaque, low-growing shoreline form for a tree that would hide the water.

const BROADLEAF: Texture2D = preload("res://placeholder_art/tree_art/broadleaf_shore.png")
const PINE: Texture2D = preload("res://placeholder_art/tree_art/pine_shore.png")

var tree: SanctuaryTree
var pond_center: Vector2
var _art_rect: Rect2i


func _ready() -> void:
	var texture := PINE if tree.is_pine else BROADLEAF
	_art_rect = texture.get_image().get_used_rect()


func contains_spot(spot: Vector2) -> bool:
	return to_local(spot).length() < 42.0


func _art_placement() -> Rect2:
	var growth := clampf(tree.get_node("TreeSprite").scale.x / 0.6, 0.25, 1.0)
	var water_bottom := to_local(pond_center).y + 68.0
	var top := minf(-48.0 * growth, maxf(-80.0 * growth, water_bottom))
	var height := -top
	var width := height * float(_art_rect.size.x) / float(_art_rect.size.y)
	return Rect2(-width * 0.5, top, width, height)


func _draw() -> void:
	if _art_rect.size.y <= 0:
		return
	var placement := _art_placement()
	var texture := PINE if tree.is_pine else BROADLEAF
	draw_texture_rect_region(texture, placement, _art_rect)
	if tree.is_awake:
		draw_circle(Vector2(0, placement.position.y), 6.0 + 5.0 * tree.charge, Color(0.84, 0.80, 1.0, 0.35 + 0.35 * tree.charge))
