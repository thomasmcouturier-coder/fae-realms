extends Node2D

@export var fairy: CharacterBody2D
@export var pond: Area2D
@export var plant_scene: PackedScene
@export var tree_scene: PackedScene

@export var planting_bounds: Rect2 = Rect2(0, 0, 1152, 648)
@export var planting_reach: float = 150.0
@export var plant_radius: float = 12.0
@export var tree_radius: float = 74.0

@onready var _flower_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/FlowerButton
@onready var _tree_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/TreeButton
@onready var _message: Label = $Interface/PlantingPanel/Margin/Contents/Message

var flower_seed_count: int = 0
var tree_sapling_count: int = 0
var _selected_resource: int = ResourcePickup.ResourceType.FLOWER_SEED
var _pending_clicks: Array[Array] = []
var _placements: Array[Node2D] = []


func _ready() -> void:
	_flower_button.set_pressed_no_signal(true)
	_update_inventory_display()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var world_position: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			_pending_clicks.append([world_position, _selected_resource])


func _physics_process(_delta: float) -> void:
	while not _pending_clicks.is_empty():
		var click: Array = _pending_clicks.pop_front()
		_try_plant(click[0], click[1])


func _try_plant(target_position: Vector2, resource_type: int) -> void:
	if not is_instance_valid(fairy) or not is_instance_valid(pond):
		_report_error("Assign the Fairy and Pond in the Clearing Inspector.")
		return

	var has_water_shape := false
	for owner_id in pond.get_shape_owners():
		if not pond.is_shape_owner_disabled(owner_id) and pond.shape_owner_get_shape_count(owner_id) > 0:
			has_water_shape = true
			break
	if not has_water_shape:
		_report_error("Pond needs an enabled collision shape or collision polygon.")
		return

	if not pond.monitorable or (pond.collision_layer & 2) == 0:
		_report_error("Pond must be monitorable and use collision layer 2.")
		return

	var scene: PackedScene
	var radius: float
	match resource_type:
		ResourcePickup.ResourceType.FLOWER_SEED:
			if flower_seed_count < 1:
				_message.text = "Collect a flower seed before planting a flower."
				return
			scene = plant_scene
			radius = plant_radius
		ResourcePickup.ResourceType.TREE_SAPLING:
			if tree_sapling_count < 1:
				_message.text = "Collect a sapling before planting a tree."
				return
			scene = tree_scene
			radius = tree_radius
		_:
			_report_error("Unknown planting resource.")
			return

	if radius <= 0.0 or planting_bounds.size.x <= 2.0 * radius or planting_bounds.size.y <= 2.0 * radius:
		_report_error("Planting radius and bounds must define a valid area.")
		return
	if fairy.global_position.distance_to(target_position) > planting_reach:
		_message.text = "That spot is too far away. Move closer to plant."
		return
	if not planting_bounds.grow(-radius).has_point(target_position):
		_message.text = "That spot is outside the planting area."
		return
	if not _is_clear(target_position, radius, resource_type == ResourcePickup.ResourceType.TREE_SAPLING):
		_message.text = "There isn't enough space to plant there."
		return
	if scene == null or not scene.can_instantiate():
		_report_error("Assign a valid scene for the selected plant.")
		return

	var node := scene.instantiate()
	if node == null:
		_report_error("The selected plant scene could not be created.")
		return
	if resource_type == ResourcePickup.ResourceType.FLOWER_SEED:
		if not node is SacredPlant or not (node.get_node_or_null("Light") is Sprite2D) or not (node.get_node_or_null("Plant/PlantSprite") is Sprite2D):
			node.free()
			_report_error("The flower scene needs its SacredPlant script, PlantSprite and Light.")
			return
	else:
		if not node is SanctuaryTree:
			node.free()
			_report_error("The tree scene root needs the SanctuaryTree script.")
			return

	add_child(node)
	var planted := node as Node2D
	planted.global_position = target_position
	if planted is SacredPlant:
		planted.set_pond(pond)
		flower_seed_count -= 1
		_message.text = "Flower planted. Trees can give flowers shade."
	else:
		tree_sapling_count -= 1
		_message.text = "Tree planted. Nearby flowers respond to its shade."
	_placements.append(planted)
	_update_inventory_display()


func _is_clear(target_position: Vector2, radius: float, block_fairy: bool) -> bool:
	for planted in _placements:
		if is_instance_valid(planted):
			var other_radius := tree_radius if planted is SanctuaryTree else plant_radius
			if planted.global_position.distance_to(target_position) < radius + other_radius:
				return false

	var circle := CircleShape2D.new()
	circle.radius = radius

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, target_position)
	if not block_fairy:
		query.exclude = [fairy.get_rid()]

	# Trees must not be planted over the fairy; flowers can share its space.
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


func _on_seed_fairy_entered_pickup(pickup: ResourcePickup) -> void:
	if pickup.is_queued_for_deletion():
		return

	match pickup.resource_type:
		ResourcePickup.ResourceType.FLOWER_SEED:
			flower_seed_count += 1
			_message.text = "Collected a flower seed."
		ResourcePickup.ResourceType.TREE_SAPLING:
			tree_sapling_count += 1
			_message.text = "Collected a tree sapling."
		_:
			_report_error("Pickup has an unknown resource type.")
			return
	pickup.queue_free()
	_update_inventory_display()


func _on_flower_button_pressed() -> void:
	_selected_resource = ResourcePickup.ResourceType.FLOWER_SEED
	_message.text = "Flower selected. Click the ground near the fairy."
	_update_inventory_display()


func _on_tree_button_pressed() -> void:
	_selected_resource = ResourcePickup.ResourceType.TREE_SAPLING
	_message.text = "Tree selected. Click the ground near the fairy."
	_update_inventory_display()


func _update_inventory_display() -> void:
	var flower_selected := " (selected)" if _selected_resource == ResourcePickup.ResourceType.FLOWER_SEED else ""
	var tree_selected := " (selected)" if _selected_resource == ResourcePickup.ResourceType.TREE_SAPLING else ""
	_flower_button.text = "Flower: %d%s" % [flower_seed_count, flower_selected]
	_tree_button.text = "Tree: %d%s" % [tree_sapling_count, tree_selected]


func _report_error(message: String) -> void:
	push_error(message)
	_message.text = message
