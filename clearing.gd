extends Node2D

const PICKUP_SCENE: PackedScene = preload("res://pickup.tscn")
const PICKUP_RADIUS: float = 8.0
const PICKUP_PLACEMENT_ATTEMPTS: int = 16

class PlantLifecycle:
	var plant: Node2D
	var sprite: Sprite2D
	var resource_type: int
	var full_scale: Vector2
	var full_position: Vector2
	var growth_elapsed: float = 0.0
	var is_mature: bool = false
	var drop_timer: float = 0.0
	var drops: Array[ResourcePickup] = []
	var waiting_for_space: bool = false


@export var fairy: CharacterBody2D
@export var pond: Area2D
@export var plant_scene: PackedScene
@export var tree_scene: PackedScene

@export var planting_bounds: Rect2 = Rect2(0, 0, 1152, 648)
@export var planting_reach: float = 150.0
@export var plant_radius: float = 12.0
@export var tree_radius: float = 74.0
@export_range(0.1, 120.0, 0.1) var growth_duration: float = 8.0
@export_range(0.1, 120.0, 0.1) var drop_interval_min: float = 8.0
@export_range(0.1, 120.0, 0.1) var drop_interval_max: float = 16.0
@export_range(1, 20, 1) var max_drops_per_plant: int = 3

@onready var _flower_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/FlowerButton
@onready var _tree_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/TreeButton
@onready var _message: Label = $Interface/PlantingPanel/Margin/Contents/Message

var flower_seed_count: int = 0
var tree_sapling_count: int = 0
var _selected_resource: int = ResourcePickup.ResourceType.FLOWER_SEED
var _pending_clicks: Array[Array] = []
var _placements: Array[Node2D] = []
var _lifecycles: Array[PlantLifecycle] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_flower_button.set_pressed_no_signal(true)
	_update_inventory_display()
	if growth_duration <= 0.0 or drop_interval_min <= 0.0 or drop_interval_max < drop_interval_min or max_drops_per_plant < 1:
		_report_error("Growth and seed drop settings must be positive, with maximum interval at least minimum interval.")
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	if planting_bounds.size.x <= 2.0 * PICKUP_RADIUS or planting_bounds.size.y <= 2.0 * PICKUP_RADIUS:
		_report_error("Planting bounds must be large enough for seed pickups.")
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	_rng.randomize()
	for child in get_children():
		if child is SanctuaryTree:
			_register_plant(child, ResourcePickup.ResourceType.TREE_SAPLING, false)
		elif child is SacredPlant:
			child.set_pond(pond)
			_register_plant(child, ResourcePickup.ResourceType.FLOWER_SEED, false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var world_position: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			_pending_clicks.append([world_position, _selected_resource])


func _physics_process(delta: float) -> void:
	_advance_lifecycles(delta)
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
	if not _is_clear(target_position, radius, resource_type == ResourcePickup.ResourceType.TREE_SAPLING) or not _pickup_position_is_clear(target_position, radius):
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
		var tree_body := node.get_node_or_null("TreeBody") as StaticBody2D
		var tree_shape := node.get_node_or_null("TreeBody/CollisionShape2D") as CollisionShape2D
		if not node is SanctuaryTree or not (node.get_node_or_null("TreeSprite") is Sprite2D) or tree_body == null or tree_shape == null or tree_shape.shape == null:
			node.free()
			_report_error("The tree scene needs its SanctuaryTree script, TreeSprite and trunk collision.")
			return

	if node is SacredPlant:
		node.is_mature = false
	elif node is SanctuaryTree:
		node.is_mature = false
		var tree_shape := node.get_node("TreeBody/CollisionShape2D") as CollisionShape2D
		tree_shape.disabled = true
	add_child(node)
	var planted := node as Node2D
	planted.global_position = target_position
	if planted is SacredPlant:
		planted.set_pond(pond)
		flower_seed_count -= 1
		_message.text = "Flower planted. It will grow and drop seeds."
	else:
		tree_sapling_count -= 1
		_message.text = "Tree planted. It will grow and drop saplings."
	_placements.append(planted)
	_register_plant(planted, resource_type, true)
	_update_inventory_display()


func _register_plant(plant: Node2D, resource_type: int, growing: bool) -> void:
	var sprite_path := "Plant/PlantSprite" if plant is SacredPlant else "TreeSprite"
	var sprite := plant.get_node_or_null(sprite_path) as Sprite2D
	if sprite == null:
		_report_error("A plant needs its sprite before it can grow or produce seeds.")
		return

	var lifecycle := PlantLifecycle.new()
	lifecycle.plant = plant
	lifecycle.sprite = sprite
	lifecycle.resource_type = resource_type
	lifecycle.full_scale = sprite.scale
	lifecycle.full_position = sprite.position
	lifecycle.is_mature = not growing
	lifecycle.growth_elapsed = 0.0 if growing else growth_duration
	lifecycle.drop_timer = _rng.randf_range(drop_interval_min, drop_interval_max)
	_lifecycles.append(lifecycle)
	if growing:
		_update_growth_visual(lifecycle)


func _advance_lifecycles(delta: float) -> void:
	for index in range(_lifecycles.size() - 1, -1, -1):
		var lifecycle := _lifecycles[index]
		if not is_instance_valid(lifecycle.plant) or lifecycle.plant.is_queued_for_deletion():
			_lifecycles.remove_at(index)
			continue

		if not lifecycle.is_mature:
			lifecycle.growth_elapsed = minf(lifecycle.growth_elapsed + delta, growth_duration)
			_update_growth_visual(lifecycle)
			if lifecycle.growth_elapsed < growth_duration:
				continue
			if lifecycle.plant is SanctuaryTree:
				if not _tree_has_space_to_mature(lifecycle.plant):
					if not lifecycle.waiting_for_space:
						_message.text = "The growing tree needs room to finish."
						lifecycle.waiting_for_space = true
					continue
				var tree := lifecycle.plant as SanctuaryTree
				var tree_shape := tree.get_node("TreeBody/CollisionShape2D") as CollisionShape2D
				tree_shape.disabled = false
				tree.is_mature = true
				tree.add_to_group("shade_trees")
			elif lifecycle.plant is SacredPlant:
				lifecycle.plant.is_mature = true
			lifecycle.is_mature = true
			continue

		for drop_index in range(lifecycle.drops.size() - 1, -1, -1):
			var drop := lifecycle.drops[drop_index]
			if not is_instance_valid(drop) or drop.is_queued_for_deletion():
				lifecycle.drops.remove_at(drop_index)
		if lifecycle.drops.size() >= max_drops_per_plant:
			continue

		lifecycle.drop_timer -= delta
		if lifecycle.drop_timer <= 0.0:
			if _try_drop_seed(lifecycle):
				lifecycle.drop_timer = _rng.randf_range(drop_interval_min, drop_interval_max)
			else:
				lifecycle.drop_timer = 2.0


func _update_growth_visual(lifecycle: PlantLifecycle) -> void:
	var progress := clampf(lifecycle.growth_elapsed / growth_duration, 0.0, 1.0)
	var size := lerpf(0.25, 1.0, progress)
	lifecycle.sprite.scale = lifecycle.full_scale * size
	lifecycle.sprite.position = lifecycle.full_position * size


func _tree_has_space_to_mature(tree: SanctuaryTree) -> bool:
	var body := tree.get_node("TreeBody") as StaticBody2D
	var collision := body.get_node("CollisionShape2D") as CollisionShape2D
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collision.shape
	query.transform = collision.global_transform
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [body.get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _try_drop_seed(lifecycle: PlantLifecycle) -> bool:
	var parent_radius := tree_radius if lifecycle.plant is SanctuaryTree else plant_radius
	var distance := parent_radius + PICKUP_RADIUS + 4.0
	var start := _rng.randi_range(0, PICKUP_PLACEMENT_ATTEMPTS - 1)
	for attempt in range(PICKUP_PLACEMENT_ATTEMPTS):
		var angle := TAU * float((start + attempt) % PICKUP_PLACEMENT_ATTEMPTS) / float(PICKUP_PLACEMENT_ATTEMPTS)
		var drop_position := lifecycle.plant.global_position + Vector2.from_angle(angle) * distance
		if not planting_bounds.grow(-PICKUP_RADIUS).has_point(drop_position):
			continue
		if not _is_clear(drop_position, PICKUP_RADIUS, true) or not _pickup_position_is_clear(drop_position, PICKUP_RADIUS):
			continue

		var node := PICKUP_SCENE.instantiate()
		if node == null:
			_report_error("The seed pickup scene could not be created.")
			return false
		var pickup := node as ResourcePickup
		if pickup == null:
			node.free()
			_report_error("The seed pickup scene needs the ResourcePickup script.")
			return false
		pickup.resource_type = lifecycle.resource_type
		pickup.get_node("SeedSprite").visible = lifecycle.resource_type == ResourcePickup.ResourceType.FLOWER_SEED
		pickup.get_node("SaplingSprite").visible = lifecycle.resource_type == ResourcePickup.ResourceType.TREE_SAPLING
		pickup.fairy_entered_pickup.connect(_on_seed_fairy_entered_pickup)
		add_child(pickup)
		pickup.global_position = drop_position
		lifecycle.drops.append(pickup)
		return true
	return false


func _pickup_position_is_clear(drop_position: Vector2, radius: float) -> bool:
	for node in get_tree().get_nodes_in_group("resource_pickups"):
		if node is ResourcePickup and not node.is_queued_for_deletion():
			if node.global_position.distance_to(drop_position) < radius + PICKUP_RADIUS:
				return false
	return true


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
