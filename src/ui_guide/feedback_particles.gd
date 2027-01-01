extends MultiMeshInstance2D
## Grow only when a publication or event changes the upper bound.
## The route is always the last group so leaving can hide it immediately.

enum Shape { DOT, FOOT, GLINT, STAR }
var count := 0
var route_start := 0


func _init() -> void:
	z_index = 5
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://src/ui_guide/feedback_particles.gdshader")
	material = ink
	reserve(128)


func reserve(required: int) -> void:
	if required > multimesh.instance_count:
		multimesh.instance_count = maxi(required, multimesh.instance_count * 2)
		multimesh.visible_instance_count = 0
		route_start = 0


func put(at: Vector2, radius: float, tint: Color, shape := Shape.DOT, angle := 0.0) -> void:
	var axis := Vector2.from_angle(angle) * radius
	multimesh.set_instance_transform_2d(count, Transform2D(axis, -axis.orthogonal(), at))
	multimesh.set_instance_color(count, tint)
	multimesh.set_instance_custom_data(count, Color(shape, 0, 0, 0))
	count += 1


func finish() -> void:
	multimesh.visible_instance_count = count
	visible = count > 0
