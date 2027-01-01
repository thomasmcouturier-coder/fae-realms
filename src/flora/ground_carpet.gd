class_name GroundCarpet
extends Sprite2D
## One cached, premultiplied wash beneath the pond and all focal colonies.

const MAX_RADIUS := 88.0
const OPACITY := 0.40
const TINTS := {
	Botany.MARSH: Color("3b5e54"),
	Botany.SHADE: Color("38593d"),
	Botany.NEEDLES: Color("5c4938"),
	Botany.MEADOW: Color("4c6b42"),
}

class Wash:
	var center: Vector2
	var tint: Color
	var age := -1

var _patches: Dictionary[String, Wash] = {}
var _dirty := false
var revisions := 0
@onready var _paint: Node2D = $Canvas/Paint


func _ready() -> void:
	# Limit the opacity of the combined surface, including dense overlaps.
	self_modulate = Color(OPACITY, OPACITY, OPACITY, OPACITY)
	_paint.draw.connect(_draw_wash)


static func radius(steps: int) -> float:
	return lerpf(4.0, MAX_RADIUS, clampf(float(steps) / Botany.CARPET_STEPS, 0.0, 1.0))


func add_patch(cluster: GardenModel.Cluster) -> void:
	var wash := Wash.new()
	wash.center = cluster.position
	wash.tint = TINTS[cluster.zone]
	_patches[cluster.id] = wash
	grow(cluster.id, cluster.growth_steps)


func grow(id: String, steps: int) -> void:
	var wash := _patches[id]
	if wash.age != steps:
		wash.age = steps
		_dirty = true


func _draw_wash() -> void:
	for wash in _patches.values():
		var extent := Vector2.ONE * radius(wash.age)
		_paint.draw_rect(Rect2(wash.center - extent, extent * 2.0), wash.tint)


func clear_garden() -> void:
	_patches.clear()
	_dirty = false
	visible = false


func flush() -> void:
	if _dirty:
		_paint.queue_redraw()
		$Canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
		visible = true
		_dirty = false
		revisions += 1
