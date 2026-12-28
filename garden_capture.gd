extends RefCounted
## Writes a garden down. GardenRestore reads it back.


## Only what cannot be worked out again. Moss, colours and the sky follow from this.
static func capture(world: GardenClearing) -> Dictionary:
	var nodes: Array[Node2D] = []
	var plants := []
	var pickups := []
	var dropped := {}
	var saved_plants := world._lifecycles.map(func(lifecycle) -> Variant: return lifecycle.plant).filter(func(plant: Variant) -> bool: return is_instance_valid(plant) and not plant.is_queued_for_deletion())
	for lifecycle in world._lifecycles:
		var plant: Node2D = lifecycle.plant
		if not is_instance_valid(plant) or plant.is_queued_for_deletion():
			continue
		var entry := {
			"type": lifecycle.resource_type,
			"spot": _to_pair(plant.global_position),
			"is_mature": lifecycle.is_mature,
			"growth": lifecycle.growth_elapsed,
			"next_drop": lifecycle.drop_timer,
			"woodland_progress": lifecycle.woodland_progress,
		}
		if lifecycle.walking_charm:
			entry["walking_charm"] = true
		if not plant in world._placements:
			entry["scene_name"] = String(plant.name)
		if plant is SanctuaryTree:
			entry["is_awake"] = plant.is_awake
			entry["charge"] = plant.charge
			entry["undergrowth"] = plant.undergrowth.spread
			if plant.is_pine:
				entry["pine_ground"] = plant.get_node("PineGround")._amount
		for drop in lifecycle.drops:
			if is_instance_valid(drop) and not drop.is_queued_for_deletion():
				dropped[drop] = true
				var drop_entry := {
					"type": drop.resource_type,
					"spot": _to_pair(drop.global_position),
					"plant": nodes.size(),
					"is_ripe": plant.is_ancestor_of(drop),
					"walking": drop.walking,
				}
				_save_membership(world, drop_entry, drop, saved_plants)
				pickups.append(drop_entry)
		if is_instance_valid(lifecycle.woodland_seed) and not lifecycle.woodland_seed.is_queued_for_deletion():
			dropped[lifecycle.woodland_seed] = true
			var seed_entry := {
				"type": ResourcePickup.ResourceType.WOODLAND_SEED,
				"spot": _to_pair(lifecycle.woodland_seed.global_position),
				"plant": nodes.size(),
				"is_ripe": plant.is_ancestor_of(lifecycle.woodland_seed),
				"special": true,
				"walking": lifecycle.woodland_seed.walking,
			}
			_save_membership(world, seed_entry, lifecycle.woodland_seed, saved_plants)
			pickups.append(seed_entry)
		nodes.append(plant)
		plants.append(entry)
	for pickup in world.get_tree().get_nodes_in_group("resource_pickups"):
		if world.is_ancestor_of(pickup) and not pickup.is_queued_for_deletion() and not dropped.has(pickup):
			var entry := {"type": pickup.resource_type, "spot": _to_pair(pickup.global_position), "plant": -1, "is_ripe": false, "walking": pickup.walking}
			if pickup.spark_origin != null:
				entry["spark_origin"] = _to_pair(pickup.spark_origin)
			_save_membership(world, entry, pickup, saved_plants)
			pickups.append(entry)
	var rings := []
	for ring in world._walking_seeds.rings():
		var index := saved_plants.find(ring.flower) if is_instance_valid(ring.flower) else -1
		if index >= 0:
			# A strike that no seed has answered yet counts, so reopening loses nothing.
			var strength: int = mini(ring.strength + int(ring.answer_pending), ring.MAX_STRENGTH)
			rings.append({"plant": index, "storms_left": ring.storms_left, "strength": strength, "gift": ring.gift, "arches": ring.arches})
	var creatures := world._lanternwings
	var cocoons := []
	for cocoon in creatures.cocoons:
		var index := saved_plants.find(cocoon.tree) if is_instance_valid(cocoon.tree) else -1
		if index >= 0:
			cocoons.append({"plant": index, "wings": cocoon.wings, "ripe": cocoon.ripe})
	var garden := {
		"rings": rings,
		"lanternwings": creatures.moths.map(func(moth: Node2D) -> Dictionary: return {"spot": _to_pair(moth.global_position), "home": _to_pair(moth.home), "wings": moth.wings, "carrying": moth.carrying}),
		"cocoons": cocoons,
		"mothmen": creatures.mothmen.map(func(mothman: Node2D) -> Dictionary: return {"spot": _to_pair(mothman.global_position), "wings": mothman.wings}),
		"fairy": _to_pair(world.fairy.global_position),
		"pine_revealed": world._pine_revealed,
		"moon_phase": world._pond_life.moon_phase,
		"knows_moonbells": world._moonbell_button.visible,
		"knows_dew": world._dew_button.visible,
		"knows_woodland": world._woodland_button.visible,
		"knows_pine": world._pine_button.visible,
		"plants": plants,
		"pickups": pickups,
		"pending_gifts": world._pending_rewards.map(func(gift: Array) -> Dictionary: return {"type": gift[0], "spot": _to_pair(gift[1])}),
		"web": world._web.capture(nodes),
	}
	garden.merge(world.inventory.capture())
	return garden


## A ring is named in the save by the index of its flower.
static func _save_membership(world: GardenClearing, entry: Dictionary, pickup: ResourcePickup, saved_plants: Array) -> void:
	var ring := world._walking_seeds.ring_of(pickup)
	if ring != null and is_instance_valid(ring.flower) and saved_plants.has(ring.flower):
		entry["ring"] = saved_plants.find(ring.flower)


static func _to_pair(spot: Vector2) -> Array:
	return [spot.x, spot.y]
