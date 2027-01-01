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


func _check_flower_swap(flower_scene: PackedScene) -> void:
	var flower := flower_scene.instantiate() as SacredPlant
	root.add_child(flower)
	flower.set_process(false)
	flower.charge = 0.2
	flower._process(0.2)
	_check(flower._flower.visible and not flower._charged_form.visible and flower._stem.scale.y < 1.0, "the ordinary flower withers by itself")
	flower._process(0.19)
	_check(flower._flower.visible and not flower._charged_form.visible and flower._stem.scale.y < 0.1, "the outgoing form nearly disappears before the swap")
	flower._process(0.13)
	_check(not flower._flower.visible and flower._charged_form.visible, "the charged form pops up alone")
	flower.charge = 0.0
	flower._process(0.4)
	_check(flower._flower.visible and not flower._charged_form.visible, "fading charge swaps back without showing both forms")
	flower.free()


func _check_adaptive_trees() -> void:
	var garden = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(garden)
	var elder: SanctuaryTree = garden.get_node("Tree")
	elder.global_position = Vector2(189, 410)
	elder.set_process(false)
	var younger: SanctuaryTree = garden.tree_scene.instantiate()
	garden._gardening.make_young(younger)
	garden.add_child(younger)
	younger.global_position = Vector2(319, 410)
	garden._placements.append(younger)
	garden._register_plant(younger, ResourcePickup.ResourceType.TREE_SAPLING, true)
	younger.set_process(false)
	var sprite: Sprite2D = younger.get_node("TreeSprite")
	var forest = garden.get_node("Pond/ForestLake")
	var young_scale := sprite.scale
	younger._shape.advance(2.5)
	_check(sprite.scale == young_scale and is_zero_approx(sprite.rotation), "a growing tree keeps its normal growth visual")
	garden._advance_lifecycles(garden.growth_duration)
	_check(forest._overlaps_water(younger), "the full-size tree would overlap the pond")
	var selectable_before := younger.is_drawn_at(younger.global_position + Vector2(120, -150))
	elder._shape.advance(2.5)
	younger._shape.advance(1.25)
	_check(is_equal_approx(younger._shape._amount, 0.5), "the younger crown changes gradually")
	younger._shape.advance(1.25)
	_check(is_equal_approx(younger._shape._amount, 1.0) and is_equal_approx(sprite.scale.x, 0.6) and is_zero_approx(sprite.rotation), "the younger broadleaf gains its own silhouette without distorting the sprite")
	_check(elder._shape._next_texture != younger._shape._next_texture, "the elder and younger tree have different artwork")
	_check(elder._shape._eyes.visible, "an elder in a grove has peeking eyes")
	_check(forest._overlaps_water(younger), "adaptive shape does not change pond framing")
	_check(younger.is_drawn_at(younger.global_position + Vector2(120, -150)) == selectable_before, "adaptive shape does not change tree selection")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(garden.capture_garden()))
	_check(GardenSave.valid(saved), "the adaptive grove needs no new save fields")
	garden.queue_free()
	await process_frame

	garden = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(garden)
	_check(garden.restore_garden(saved), "the grove reopens")
	elder = garden.get_node("Tree")
	younger = garden._placements[0]
	elder.set_process(false)
	younger.set_process(false)
	younger._shape.advance(2.5)
	_check(is_equal_approx(younger._shape._amount, 1.0), "saved plant order restores the same elder")
	elder.queue_free()
	younger._shape.advance(1.25)
	_check(is_equal_approx(younger._shape._amount, 0.5), "the remaining tree gradually resumes its full shape")
	younger._shape.advance(1.25)
	_check(is_equal_approx(younger._shape._amount, 1.0) and younger._shape._next_texture == younger._shape.BROADLEAF_FULL, "an isolated tree returns to its full silhouette")
	garden.queue_free()
	await process_frame


func _check_mixed_grove() -> void:
	var garden = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(garden)
	var broadleaf: SanctuaryTree = garden.get_node("Tree")
	broadleaf.global_position = Vector2(200, 200)
	broadleaf.set_process(false)
	var pines: Array[SanctuaryTree] = []
	for spot in [Vector2(300, 200), Vector2(400, 200)]:
		var pine: SanctuaryTree = garden.pine_scene.instantiate()
		garden.add_child(pine)
		pine.global_position = spot
		garden._register_plant(pine, ResourcePickup.ResourceType.PINE_SAPLING, false)
		pine.set_process(false)
		pines.append(pine)
	for tree in [broadleaf, pines[0], pines[1]]:
		tree._shape.advance(2.5)
	_check(broadleaf._shape._eyes.visible and is_equal_approx(pines[0]._shape._amount, 1.0), "a pine and broadleaf can form a mixed grove")
	_check(pines[0]._shape._bat.visible and not pines[1]._shape._bat.visible, "nearby pines share one bat")
	var extra: SanctuaryTree = garden.tree_scene.instantiate()
	garden.add_child(extra)
	extra.global_position = Vector2(300, 250)
	garden._register_plant(extra, ResourcePickup.ResourceType.TREE_SAPLING, false)
	pines[0]._shape.advance(2.5)
	_check(pines[0]._shape._neighbour_count == 3 and pines[0]._shape._next_texture == pines[0]._shape.PINE_GROVE, "a dense mixed grove gives the pine a distinct forest form")
	extra.queue_free()
	pines[0].queue_free()
	broadleaf._shape.advance(0.5)
	pines[1]._shape.advance(0.5)
	_check(not broadleaf._shape._eyes.visible and not pines[1]._shape._bat.visible, "eyes and bats disappear when their grove separates")
	garden.queue_free()
	await process_frame


func _check_tree_art_proportions() -> void:
	var shape: GDScript = load("res://trees/tree_shape.gd")
	for family in [
		[shape.BROADLEAF_FULL, shape.BROADLEAF_YOUNG, shape.BROADLEAF_OPEN, shape.BROADLEAF_GROVE],
		[shape.PINE_FULL, shape.PINE_YOUNG, shape.PINE_WIND, shape.PINE_GROVE, shape.PINE_FULL_YOUNG]
	]:
		var elder_height: float = family[0].get_image().get_used_rect().size.y
		for art in family.slice(1):
			var bounds: Rect2i = art.get_image().get_used_rect()
			_check(absf(bounds.size.y / elder_height - 0.8) < 0.01 and bounds.end.y >= 395, "younger artwork is about 80 percent of its elder and stays anchored at the roots")


func _check_dense_pines() -> void:
	var garden = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(garden)
	var pines: Array[SanctuaryTree] = []
	for spot in [Vector2(200, 200), Vector2(280, 200), Vector2(200, 280), Vector2(280, 280)]:
		var pine: SanctuaryTree = garden.pine_scene.instantiate()
		pine.position = spot
		garden.add_child(pine)
		garden._register_plant(pine, ResourcePickup.ResourceType.PINE_SAPLING, false)
		pine.set_process(false)
		pines.append(pine)
	var forms := {}
	for index in range(pines.size() - 1, 0, -1):
		var shape = pines[index]._shape
		shape.advance(2.5)
		_check(shape._neighbour_count == 3, "the younger pine is in a dense grove")
		forms[shape._next_texture] = true
	_check(forms.size() == 3 and forms.has(pines[0]._shape.PINE_FULL_YOUNG), "a dense pine patch has three younger silhouettes, including a full canopy")
	garden.queue_free()
	await process_frame


func _check_grove_size() -> void:
	_check(TreeGroves.depth_for(2) == 0.0 and is_equal_approx(TreeGroves.depth_for(3), 0.2) and TreeGroves.depth_for(7) == 1.0 and TreeGroves.depth_for(9) == 1.0, "groves deepen evenly from three to seven trees")
	var garden = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(garden)
	var trees: Array[SanctuaryTree] = [garden.get_node("Tree")]
	trees[0].global_position = Vector2(100, 150)
	for spot in [Vector2(240, 150), Vector2(380, 150), Vector2(520, 150), Vector2(660, 150), Vector2(800, 150)]:
		var tree: SanctuaryTree = garden.tree_scene.instantiate()
		garden.add_child(tree)
		tree.global_position = spot
		garden._register_plant(tree, ResourcePickup.ResourceType.TREE_SAPLING, false)
		trees.append(tree)
	for tree in trees:
		tree.set_process(false)
		tree._shape.advance(5.0)
	var watched = trees[1]._shape
	var builds: int = TreeGroves.of(garden).builds
	for tree in trees:
		tree._shape.advance(0.5)
	_check(TreeGroves.of(garden).builds == builds, "an unchanged garden reuses its grove map")
	_check(watched._grove_size == 6 and watched._neighbour_count == 2, "a chain of linked trees is one grove")
	_check(trees[5]._shape._next_texture == trees[5]._shape.BROADLEAF_OPEN and not trees[5]._shape.sprite.flip_h, "the grove's open end reaches into the gap")
	_check(trees[0]._shape.grove_stretch().y > watched.grove_stretch().y, "the elder stays tallest")
	var texture: Texture2D = watched._next_texture
	var stretch: Vector2 = watched.grove_stretch()
	var shade: float = watched.deep_shade()
	var shadow: float = watched.shadow_strength()
	var far: SanctuaryTree = garden.tree_scene.instantiate()
	garden.add_child(far)
	far.global_position = Vector2(940, 150)
	garden._register_plant(far, ResourcePickup.ResourceType.TREE_SAPLING, false)
	far.set_process(false)
	watched.advance(0.5)
	_check(watched._depth > 0.8 and watched._depth < 1.0, "a distant tree deepens the grove gradually")
	watched.advance(5.0)
	_check(watched._grove_size == 7 and watched._neighbour_count == 2 and watched._next_texture == texture, "a tree keeps its local form when a distant tree joins")
	_check(watched.grove_stretch().x > stretch.x and watched.grove_stretch().y > stretch.y and watched.deep_shade() > shade and watched.shadow_strength() > shadow, "a tree still evolves as its whole grove grows")

	var patches: Array[SanctuaryTree] = []
	for spot in [Vector2(100, 700), Vector2(240, 700), Vector2(520, 700), Vector2(660, 700)]:
		var tree: SanctuaryTree = garden.tree_scene.instantiate()
		garden.add_child(tree)
		tree.global_position = spot
		garden._register_plant(tree, ResourcePickup.ResourceType.TREE_SAPLING, false)
		tree.set_process(false)
		patches.append(tree)
	patches[0]._shape.advance(5.0)
	_check(patches[0]._shape._grove_size == 2 and patches[0]._shape.shadow_strength() == 0.0, "a pair casts no grove shade")
	var link: SanctuaryTree = garden.tree_scene.instantiate()
	garden.add_child(link)
	link.global_position = Vector2(380, 700)
	garden._register_plant(link, ResourcePickup.ResourceType.TREE_SAPLING, false)
	link.set_process(false)
	patches[0]._shape.advance(5.0)
	patches[3]._shape.advance(5.0)
	_check(patches[0]._shape._grove_size == 5 and patches[3]._shape._grove_size == 5, "one linking tree joins two patches into a grove")
	_check(patches[0]._shape.shadow_strength() > 0.0, "a grove pools shade under its trees")
	link.queue_free()
	patches[0]._shape.advance(0.5)
	_check(patches[0]._shape._grove_size == 2, "removing the link splits the grove again")
	garden.queue_free()
	await process_frame


func _run() -> void:
	_check_tree_art_proportions()
	await _check_adaptive_trees()
	await _check_mixed_grove()
	await _check_dense_pines()
	await _check_grove_size()
	var world = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	if world.get_script() == null:
		push_error("Clearing script did not load.")
		quit(1)
		return
	_check_flower_swap(world.plant_scene)
	root.add_child(world)
	await process_frame
	await physics_frame

	var fairy := world.get_node("Fairy") as CharacterBody2D
	var flower_button := world.get_node("Interface/PlantingPanel/Margin/Contents/Buttons/FlowerButton") as Button
	var tree_button := world.get_node("Interface/PlantingPanel/Margin/Contents/Buttons/TreeButton") as Button
	var observe_button := world.get_node("Interface/PlantingPanel/Margin/Contents/Actions/ObserveButton") as Button
	var flower_seed := world.get_node("FlowerSeed") as ResourcePickup
	var sapling := world.get_node("Sapling") as ResourcePickup

	_check(flower_button.button_pressed and not tree_button.button_pressed, "flower is selected initially")
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 3 and world.inventory.count(ResourcePickup.ResourceType.TREE_SAPLING) == 0, "a fresh garden starts with three flower seeds")
	_check(get_nodes_in_group("resource_pickups").size() == 2, "a fresh garden has one flower seed and one sapling to collect")
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 0)
	world._try_plant(Vector2(300, 184), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world._placements.is_empty(), "planting without a seed does nothing")
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world._try_plant(flower_seed.global_position, ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 1 and world._placements.is_empty(), "planting cannot cover a pickup")
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 0)

	fairy.global_position = flower_seed.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 1, "walking over a seed collects it")
	fairy.global_position = Vector2(208, 284)
	sapling._on_body_entered(fairy)
	sapling._on_body_entered(fairy)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 1 and world.inventory.count(ResourcePickup.ResourceType.TREE_SAPLING) == 1, "pickups count once and remain separate")
	_check(flower_button.text == "Flower: 1 (selected)" and tree_button.text == "Tree: 1", "buttons show inventory")

	_click(tree_button)
	_check(world._selected_resource == ResourcePickup.ResourceType.TREE_SAPLING, "tree button selects saplings")
	_check(tree_button.button_pressed and not flower_button.button_pressed, "tree selection is visible")
	_check(tree_button.text == "Tree: 1 (selected)", "selected plant is labelled")
	_check(world._pending_clicks.is_empty(), "clicking the interface does not queue planting")

	await physics_frame
	_click_at(Vector2(310, 284))
	_check(world._pending_clicks.size() == 1, "clicking the world queues one planting action")
	await physics_frame
	await physics_frame
	_check(world.inventory.count(ResourcePickup.ResourceType.TREE_SAPLING) == 0 and world._placements.size() == 1, "valid tree planting spends one sapling")
	var growing_tree := world._placements[0] as SanctuaryTree
	_check(world._selected_resource == ResourcePickup.ResourceType.TREE_SAPLING and tree_button.button_pressed, "planting keeps the selected seed active")
	_click(tree_button)
	_check(world._selected_resource == world.OBSERVE and observe_button.button_pressed and not tree_button.button_pressed, "clicking the selected seed again switches to Observe")
	_click(flower_button)
	_check(not growing_tree.is_mature, "new tree starts growing")
	world._advance_lifecycles(world.growth_duration)
	await physics_frame
	await physics_frame
	_check(growing_tree.is_mature, "tree finishes growing")
	_check(not fairy.test_move(fairy.global_transform, Vector2(70, 0)), "a planted tree never blocks the fairy")
	_check(world._is_clear(Vector2(355, 284), world.plant_radius, false), "flowers can grow under a tree crown")
	_check(not world._is_clear(Vector2(340, 284), world.plant_radius, false), "flowers cannot cover the trunk")
	_check(not world._is_clear(Vector2(355, 284), world.tree_radius, true), "trees still need room between trunks")
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 2)
	world._try_plant(Vector2(300, 184), ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(Vector2(80, 284), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 0 and world._placements.size() == 3, "two flowers can be planted")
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

	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world._try_plant(Vector2(300, 184), ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(Vector2(5, 284), ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(Vector2(600, 284), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 1 and world._placements.size() == 3, "blocked, out-of-bounds and distant spots spend nothing")

	fairy.global_position = Vector2(560, 240)
	world._try_plant(Vector2(608, 362), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 1, "water cannot be planted on")
	world._try_plant(Vector2(608, 240), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 0 and world._placements.size() == 4, "flower near pond can be planted")

	var pond_flower := world._placements[3] as SacredPlant
	world._advance_lifecycles(world.growth_duration)
	await process_frame
	var pond_sprite := world.get_node("Pond/PondSprite") as Sprite2D
	_check(_canvas_z(pond_sprite) < _canvas_z(fairy.get_node("FairySprite")), "pond is drawn below the fairy")
	_check(_canvas_z(pond_sprite) < _canvas_z(world.get_node("Tree/TreeSprite")), "pond is drawn below the tree")
	var pond := world.get_node("Pond") as Area2D
	var water_shape := pond.get_node("WaterShape") as CollisionPolygon2D

	var tree := world._placements[0] as SanctuaryTree
	tree.global_position = Vector2(500, 240)
	await process_frame
	_check(pond_flower.get_node("Plant/PlantSprite").modulate != Color.WHITE, "shade follows a moved tree")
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

	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	fairy.global_position = Vector2(608, 240)
	world._try_plant(Vector2(608, 350), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 1, "planting on a collision polygon is blocked")
	fairy.global_position = Vector2(720, 240)
	world._try_plant(Vector2(750, 240), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 0, "planting works when water uses a collision polygon")

	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("Planting tests passed.")
		quit(0)
	else:
		print("%d planting test(s) failed." % failures.size())
		quit(1)
