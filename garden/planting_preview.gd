extends Node2D
## Shows the selected plant under the mouse before it is planted.

const SHADER := preload("res://garden/ghost.gdshader")

var clearing: LegacyGardenClearing
var _ghosts: Dictionary = {}


func _ready() -> void:
	z_index = 8


func _physics_process(_delta: float) -> void:
	for ghost: Sprite2D in _ghosts.values():
		ghost.hide()
	var type: int = clearing._selected_resource
	if type < 0 or type == ResourcePickup.ResourceType.TWILIGHT_DEW or clearing.inventory.count(type) < 1:
		return
	if get_viewport().gui_get_hovered_control() != null:
		return
	position = get_global_mouse_position()
	var ghost := _ghost_for(type)
	if ghost != null:
		ghost.show()
		(ghost.material as ShaderMaterial).set_shader_parameter("allowed", clearing._gardening.refusal(position, type).is_empty())


## A copy of the grown plant's drawing, placed as it would stand on this spot.
func _ghost_for(type: int) -> Sprite2D:
	if _ghosts.has(type):
		return _ghosts[type]
	var scene: PackedScene = clearing._gardening.scene_for(type)
	if scene == null:
		return null
	var model := scene.instantiate()
	var source := model.get_node_or_null("Plant/PlantSprite") as Sprite2D
	if source == null:
		source = model.get_node_or_null("TreeSprite") as Sprite2D
	var ghost: Sprite2D = null
	if source != null:
		ghost = Sprite2D.new()
		ghost.texture = source.texture
		ghost.offset = source.offset
		ghost.centered = source.centered
		var place := source.transform
		var parent := source.get_parent()
		while parent != model:
			place = (parent as Node2D).transform * place
			parent = parent.get_parent()
		ghost.transform = place
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		ghost.material = paint
		add_child(ghost)
		_ghosts[type] = ghost
	model.free()
	return ghost
