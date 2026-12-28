class_name GardenRestore
extends RefCounted


static func apply(world: GardenClearing, garden: Dictionary) -> bool:
	if not GardenSave.valid(garden):
		world._report_error("The saved garden has invalid data and was not opened.")
		return false
	for child in world.get_children():
		if child is ResourcePickup:
			child.queue_free()
	var scene_plants := {}
	for lifecycle in world._lifecycles:
		scene_plants[String(lifecycle.plant.name)] = lifecycle.plant
	world._lifecycles.clear()

	var scenes := {
		ResourcePickup.ResourceType.FLOWER_SEED: world.plant_scene,
		ResourcePickup.ResourceType.TREE_SAPLING: world.tree_scene,
		ResourcePickup.ResourceType.MOON_SEED: world.moonbell_scene,
		ResourcePickup.ResourceType.WOODLAND_SEED: world.woodland_scene,
		ResourcePickup.ResourceType.PINE_SAPLING: world.pine_scene,
	}
	var nodes: Array[Node2D] = []
	for entry in garden["plants"]:
		var type := int(entry["type"])
		var plant: Node2D = scene_plants.get(entry.get("scene_name", ""))
		if plant != null:
			scene_plants.erase(entry["scene_name"])
		else:
			plant = scenes[type].instantiate()
			if not entry["is_mature"]:
				world._make_young(plant)
			world.add_child(plant)
			world._placements.append(plant)
		plant.global_position = _from_pair(entry["spot"])
		world._register_plant(plant, type, not entry["is_mature"])
		var lifecycle := world._lifecycles[-1]
		lifecycle.growth_elapsed = entry["growth"]
		lifecycle.drop_timer = entry["next_drop"]
		lifecycle.woodland_progress = entry.get("woodland_progress", 0.0)
		lifecycle.walking_charm = entry.get("walking_charm", false)
		if plant is SacredPlant:
			plant.woodland_progress = lifecycle.woodland_progress
		if not lifecycle.is_mature:
			world._update_growth_visual(lifecycle)
		if plant is SanctuaryTree and entry["is_awake"]:
			plant.awaken()
			plant.charge = entry["charge"]
			plant.undergrowth.spread = entry.get("undergrowth", 0.0)
		if plant is SanctuaryTree and plant.is_pine:
			plant.get_node("PineGround")._amount = entry.get("pine_ground", 0.0)
		nodes.append(plant)
	for plant in scene_plants.values():
		plant.queue_free()

	if not world._web.restore(nodes, garden["web"]):
		return false
	world._pond_life.moon_phase = garden.get("moon_phase", 0.5)
	if world._web.pond_is_encircled:
		world._pond_life.wake(world._web.pond_warmth(), true)
	for lifecycle in world._lifecycles:
		lifecycle.is_settled = lifecycle.plant is SacredPlant and world._web.is_settled(lifecycle.plant)
	var rings := {}
	for entry in garden.get("rings", []):
		var index := int(entry["plant"])
		rings[index] = world._walking_seeds.add_ring(nodes[index], int(entry["storms_left"]), int(entry["strength"]))
		rings[index].gift = entry.get("gift", false)
		rings[index].arches = int(entry.get("arches", 0))
		rings[index]._shown_arches = rings[index].arches
		rings[index].queue_redraw()
		rings[index]._front.queue_redraw()
	var creatures := world._lanternwings
	for entry in garden.get("lanternwings", []):
		creatures.add_moth(_from_pair(entry["spot"]), _from_pair(entry["home"]), entry["wings"], entry["carrying"])
	for entry in garden.get("cocoons", []):
		var cocoon: Node2D = creatures.add_cocoon(nodes[int(entry["plant"])], entry["wings"], entry["ripe"])
		cocoon.age = 100.0
	for entry in garden.get("mothmen", []):
		creatures.add_mothman(_from_pair(entry["spot"]), entry["wings"])
	for entry in garden["pickups"]:
		var owner_index := int(entry["plant"])
		var special: bool = entry.get("special", false)
		if entry["is_ripe"]:
			world._ripen_seed(world._lifecycles[owner_index], special)
			continue
		var pickup := world._create_pickup(int(entry["type"]))
		world.add_child(pickup)
		pickup.global_position = _from_pair(entry["spot"])
		if entry.has("spark_origin"):
			pickup.set_spark_origin(_from_pair(entry["spark_origin"]))
		if owner_index >= 0:
			if special:
				world._lifecycles[owner_index].woodland_seed = pickup
			else:
				world._lifecycles[owner_index].drops.append(pickup)
		if entry.get("walking", false):
			world._walking_seeds.start(pickup)
			if entry.has("ring"):
				world._walking_seeds.join_ring(pickup, rings[int(entry["ring"])])
	for gift in garden["pending_gifts"]:
		world._pending_rewards.append([int(gift["type"]), _from_pair(gift["spot"])])
	world.fairy.global_position = _from_pair(garden["fairy"])
	world.inventory.restore(garden)
	world._pine_revealed = garden.get("pine_revealed", false)
	return true


static func _from_pair(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])
