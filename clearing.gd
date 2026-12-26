extends Node2D

@export var fairy: CharacterBody2D
@export var pond: Area2D
@export var plant_scene: PackedScene

@export var planting_bounds: Rect2 = Rect2(0, 0, 1152, 648)
@export var planting_reach: float = 150.0
@export var plant_radius: float = 12.0

var seed_count: int = 0
var _pending_clicks: Array[Vector2] = []
var _plants: Array[SacredPlant] = []


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_pending_clicks.append(get_global_mouse_position())


func _physics_process(_delta: float) -> void:
	while not _pending_clicks.is_empty():
		var target_position: Vector2 = _pending_clicks.pop_front()
		_try_plant(target_position)


func _try_plant(target_position: Vector2) -> void:
	print("PLANT DEBUG: radius=", plant_radius, " bounds=", planting_bounds, " reach=", planting_reach, " click=", target_position)

	if not is_instance_valid(fairy) or not is_instance_valid(pond) or plant_scene == null:
		push_error("Assign Fairy, Pond and Plant Scene in the Clearing Inspector.")
		return

	var water_shape := pond.get_node_or_null("WaterShape") as CollisionShape2D
	if water_shape == null or water_shape.shape == null or water_shape.disabled:
		push_error("Pond needs an enabled CollisionShape2D named WaterShape.")
		return

	if not pond.monitorable or (pond.collision_layer & 2) == 0:
		push_error("Pond must be monitorable and use collision layer 2.")
		return

	if plant_radius <= 0.0 or planting_bounds.size.x <= 2.0 * plant_radius or planting_bounds.size.y <= 2.0 * plant_radius:
		push_error("Plant radius and planting bounds must define a valid area.")
		return

	if seed_count < 1:
		print("You need a seed.")
		return

	if fairy.global_position.distance_to(target_position) > planting_reach:
		print("Fairy: ", fairy.global_position, " | Click: ", target_position, " | Distance: ", fairy.global_position.distance_to(target_position), " | Reach: ", planting_reach)
		print("That spot is too far away.")
		return

	if not planting_bounds.grow(-plant_radius).has_point(target_position):
		print("That spot is outside the planting area.")
		return

	if not _is_clear(target_position):
		print("That spot is blocked.")
		return

	if not plant_scene.can_instantiate():
		push_error("The plant scene cannot be created.")
		return

	var node := plant_scene.instantiate()
	if node == null:
		push_error("The plant scene could not be instantiated.")
		return

	var plant := node as SacredPlant
	if plant == null:
		node.free()
		push_error("The plant scene root needs the SacredPlant script.")
		return

	if not (plant.get_node_or_null("Light") is Sprite2D):
		plant.free()
		push_error("The plant scene needs a Sprite2D child named Light.")
		return

	add_child(plant)
	plant.global_position = target_position
	plant.set_pond(pond)
	_plants.append(plant)

	seed_count -= 1
	print("Planted! Shared seeds: ", seed_count)


func _is_clear(target_position: Vector2) -> bool:
	for plant in _plants:
		if is_instance_valid(plant) and plant.global_position.distance_to(target_position) < 2.0 * plant_radius:
			return false

	var circle := CircleShape2D.new()
	circle.radius = plant_radius

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, target_position)
	query.exclude = [fairy.get_rid()]

	# Layer 1: solid physics bodies, excluding the fairy.
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var space := get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return false

	# Layer 2: water areas.
	query.collision_mask = 2
	query.collide_with_bodies = false
	query.collide_with_areas = true

	return space.intersect_shape(query, 1).is_empty()


func _on_seed_fairy_entered_pickup(pickup: Area2D) -> void:
	if pickup.is_queued_for_deletion():
		return

	seed_count += 1
	print("Shared seeds: ", seed_count)
	pickup.queue_free()
