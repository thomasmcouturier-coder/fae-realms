extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	create_timer(10.0).timeout.connect(_on_timeout)
	call_deferred("_run")


func _on_timeout() -> void:
	push_error("Planting test timed out.")
	quit(1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _canvas_z(item: CanvasItem) -> int:
	var result := item.z_index
	while item.z_as_relative and item.get_parent() is CanvasItem:
		item = item.get_parent() as CanvasItem
		result += item.z_index
	return result


func _click(control: Control) -> void:
	_click_at(control.get_global_rect().get_center())


func _click_at(position: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		event.global_position = position
		root.push_input(event, true)


func _run() -> void:
	var world = load("res://clearing.tscn").instantiate()
	if world.get_script() == null:
		push_error("Clearing script did not load.")
		quit(1)
		return
	root.add_child(world)
	await process_frame
	await physics_frame

	var fairy := world.get_node("Fairy") as CharacterBody2D
	var flower_button := world.get_node("Interface/PlantingPanel/Margin/Contents/Buttons/FlowerButton") as Button
	var tree_button := world.get_node("Interface/PlantingPanel/Margin/Contents/Buttons/TreeButton") as Button
	var first_seed := world.get_node("Seed") as ResourcePickup
	var second_seed := world.get_node("FlowerSeed") as ResourcePickup
	var sapling := world.get_node("Sapling") as ResourcePickup

	_check(flower_button.button_pressed and not tree_button.button_pressed, "flower is selected initially")
	_check(world.flower_seed_count == 0 and world.tree_sapling_count == 0, "inventory starts empty")
	world._try_plant(Vector2(300, 184), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world._placements.is_empty(), "planting without a seed does nothing")
	world.flower_seed_count = 1
	world._try_plant(second_seed.global_position, ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.flower_seed_count == 1 and world._placements.is_empty(), "planting cannot cover a pickup")
	world.flower_seed_count = 0

	fairy.global_position = first_seed.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(world.flower_seed_count == 1, "walking over a seed collects it")
	fairy.global_position = Vector2(208, 284)
	second_seed._on_body_entered(fairy)
	second_seed._on_body_entered(fairy)
	sapling._on_body_entered(fairy)
	_check(world.flower_seed_count == 2 and world.tree_sapling_count == 1, "pickups count once and remain separate")
	_check(flower_button.text == "Flower: 2 (selected)" and tree_button.text == "Tree: 1", "buttons show inventory")

	_click(tree_button)
	_check(world._selected_resource == ResourcePickup.ResourceType.TREE_SAPLING, "tree button selects saplings")
	_check(tree_button.button_pressed and not flower_button.button_pressed, "tree selection is visible")
	_check(tree_button.text == "Tree: 1 (selected)", "selected plant is labelled")
	_check(world._pending_clicks.is_empty(), "clicking the interface does not queue planting")

	await physics_frame
	world._try_plant(fairy.global_position, ResourcePickup.ResourceType.TREE_SAPLING)
	_check(world.tree_sapling_count == 1 and world._placements.is_empty(), "tree cannot be planted over the fairy")
	_click_at(Vector2(310, 284))
	_click(flower_button)
	_check(world._pending_clicks.size() == 1, "clicking the world queues one planting action")
	await physics_frame
	await physics_frame
	_check(world.tree_sapling_count == 0 and world._placements.size() == 1, "valid tree planting spends one sapling")
	var growing_tree := world._placements[0] as SanctuaryTree
	_check(not growing_tree.is_mature, "new tree starts growing")
	world._advance_lifecycles(world.growth_duration)
	await physics_frame
	await physics_frame
	_check(growing_tree.is_mature, "tree finishes growing")
	_check(fairy.test_move(fairy.global_transform, Vector2(40, 0)), "planted tree blocks the fairy")
	world._try_plant(Vector2(300, 184), ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(Vector2(80, 284), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.flower_seed_count == 0 and world._placements.size() == 3, "two flowers can be planted")
	if world._placements.size() != 3:
		quit(1)
		return

	world._advance_lifecycles(world.growth_duration)
	await process_frame
	await process_frame
	var shaded_flower := world._placements[1] as SacredPlant
	var distant_flower := world._placements[2] as SacredPlant
	_check(shaded_flower.get_node("Plant/PlantSprite").modulate != Color.WHITE, "flower near tree is tinted")
	_check(distant_flower.get_node("Plant/PlantSprite").modulate == Color.WHITE, "distant flower keeps its colour")

	world.flower_seed_count = 1
	world._try_plant(Vector2(300, 184), ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(Vector2(5, 284), ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(Vector2(600, 284), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.flower_seed_count == 1 and world._placements.size() == 3, "blocked, out-of-bounds and distant spots spend nothing")

	fairy.global_position = Vector2(560, 240)
	world._try_plant(Vector2(608, 362), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.flower_seed_count == 1, "water cannot be planted on")
	world._try_plant(Vector2(608, 240), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.flower_seed_count == 0 and world._placements.size() == 4, "flower near pond can be planted")

	var pond_flower := world._placements[3] as SacredPlant
	world._advance_lifecycles(world.growth_duration)
	await process_frame
	_check(pond_flower.get_node("Light").visible, "pond light remains visible")
	var pond_sprite := world.get_node("Pond/PondSprite") as Sprite2D
	_check(_canvas_z(pond_sprite) < _canvas_z(pond_flower.get_node("Light")), "pond is drawn below the travelling light")
	_check(_canvas_z(pond_sprite) < _canvas_z(fairy.get_node("FairySprite")), "pond is drawn below the fairy")
	_check(_canvas_z(pond_sprite) < _canvas_z(world.get_node("Tree/TreeSprite")), "pond is drawn below the tree")
	var initial_light_position: Vector2 = pond_flower.get_node("Light").global_position
	pond_flower._process(0.5)
	_check(pond_flower.get_node("Light").global_position != initial_light_position, "pond light still travels")

	var distance_cases := [
		[Vector2(390, 362), true, "near the left edge"],
		[Vector2(826, 362), true, "near the right edge"],
		[Vector2(608, 281), true, "near the upper edge"],
		[Vector2(608, 443), true, "near the lower edge"],
		[Vector2(253, 362), true, "within reach of the left edge"],
		[Vector2(247, 362), false, "beyond reach of the left edge"],
		[Vector2(963, 362), true, "within reach of the right edge"],
		[Vector2(969, 362), false, "beyond reach of the right edge"],
		[Vector2(608, 144), true, "within reach of the upper edge"],
		[Vector2(608, 138), false, "beyond reach of the upper edge"],
		[Vector2(608, 580), true, "within reach of the lower edge"],
		[Vector2(608, 586), false, "beyond reach of the lower edge"],
	]
	for test_case in distance_cases:
		pond_flower.global_position = test_case[0]
		pond_flower._process(0.0)
		_check(pond_flower.get_node("Light").visible == test_case[1], test_case[2])

	var pond := world.get_node("Pond") as Area2D
	var water_shape := pond.get_node("WaterShape") as CollisionShape2D
	pond.global_position += Vector2(30, 20)
	pond.rotation = 0.3
	pond_flower.global_position = water_shape.to_global(Vector2(0, -228))
	pond_flower._process(0.0)
	_check(pond_flower.get_node("Light").visible, "range follows a moved and rotated pond")
	pond_flower.global_position = water_shape.to_global(Vector2(0, -361))
	pond_flower._process(0.0)
	_check(not pond_flower.get_node("Light").visible, "range respects the rotated shape's edge")
	pond.global_position = Vector2(608, 362)
	pond.rotation = 0.0
	pond_flower.global_position = Vector2(608, 240)

	var tree := world._placements[0] as SanctuaryTree
	tree.global_position = Vector2(500, 240)
	await process_frame
	_check(pond_flower.get_node("Plant/PlantSprite").modulate != Color.WHITE, "shade follows a moved tree")
	_check(pond_flower.get_node("Light").visible, "shade does not disable the pond light")
	tree.queue_free()
	await process_frame
	await process_frame
	_check(pond_flower.get_node("Plant/PlantSprite").modulate == Color.WHITE, "shade disappears with the tree")

	var polygon := CollisionPolygon2D.new()
	polygon.polygon = PackedVector2Array([
		Vector2(-100, -20), Vector2(100, -20),
		Vector2(100, 20), Vector2(-100, 20),
	])
	pond.add_child(polygon)
	water_shape.queue_free()
	await process_frame
	await physics_frame
	await physics_frame
	pond_flower.global_position = pond.global_position + Vector2(115, 0)
	pond_flower._process(0.0)
	_check(pond_flower.get_node("Light").visible, "range works with a collision polygon")
	pond_flower.global_position = pond.global_position + Vector2(263, 0)
	pond_flower._process(0.0)
	_check(not pond_flower.get_node("Light").visible, "polygon edge controls the range")

	world.flower_seed_count = 1
	fairy.global_position = Vector2(608, 240)
	world._try_plant(Vector2(608, 350), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.flower_seed_count == 1, "planting on a collision polygon is blocked")
	fairy.global_position = Vector2(720, 240)
	world._try_plant(Vector2(750, 240), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.flower_seed_count == 0, "planting works when water uses a collision polygon")

	polygon.polygon = PackedVector2Array([
		Vector2(-100, -50), Vector2(100, -50), Vector2(100, 50),
		Vector2(20, 50), Vector2(20, -10), Vector2(-20, -10),
		Vector2(-20, 50), Vector2(-100, 50),
	])
	pond_flower.water_reach = 10.0
	await physics_frame
	await physics_frame
	pond_flower.global_position = pond.global_position + Vector2(0, 35)
	pond_flower._process(0.0)
	_check(not pond_flower.get_node("Light").visible, "range respects a concave shoreline")
	pond_flower.global_position = pond.global_position + Vector2(15, 35)
	pond_flower._process(0.0)
	_check(pond_flower.get_node("Light").visible, "range reaches the nearby side of a concave shoreline")
	pond_flower.global_position = pond.global_position + Vector2(0, -40)
	pond_flower._process(0.0)
	_check(pond_flower.get_node("Light").visible, "points inside the water area are in range")

	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("Planting tests passed.")
		quit(0)
	else:
		print("%d planting test(s) failed." % failures.size())
		quit(1)
