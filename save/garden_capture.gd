extends RefCounted
## Writes a garden down. GardenRestore reads it back.


## Only what cannot be worked out again. Moss, colours and the sky follow from this.
static func capture(world: LegacyGardenClearing) -> Dictionary:
	var nodes: Array[Node2D] = []
	var plants := []
	var pickups := []
	var dropped := {}
	var saved_plants := world._lifecycles.map(func(lifecycle) -> Variant: return lifecycle.plant).filter(func(plant: Variant) -> bool: return is_instance_valid(plant) and not plant.is_queued_for_deletion())
	# Pickups and the light web must use exactly the same order as the saved rings.
	var ring_nodes: Array = world._walking_seeds.rings().filter(func(ring) -> bool:
		return ring.anchor_detached or (is_instance_valid(ring.flower) and ring.flower in saved_plants))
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
		if not plant in world._placements:
			entry["scene_name"] = String(plant.name)
		if plant is SacredPlant:
			# Carried light is not saved; allow a full rest if it vanishes on reopening.
			entry["moth_rest_left"] = maxf(plant.moth_rest_left, plant.MOTH_REST_TIME if plant.charge > 0.05 else 0.0)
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
				_save_membership(world, drop_entry, drop, ring_nodes)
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
			_save_membership(world, seed_entry, lifecycle.woodland_seed, ring_nodes)
			pickups.append(seed_entry)
		nodes.append(plant)
		plants.append(entry)
	for pickup in world.get_tree().get_nodes_in_group("resource_pickups"):
		if world.is_ancestor_of(pickup) and not pickup.is_queued_for_deletion() and not dropped.has(pickup):
			var entry := {"type": pickup.resource_type, "spot": _to_pair(pickup.global_position), "plant": -1, "is_ripe": false, "walking": pickup.walking}
			_save_membership(world, entry, pickup, ring_nodes)
			pickups.append(entry)
	var rings := []
	for ring in ring_nodes:
		var index := saved_plants.find(ring.flower) if is_instance_valid(ring.flower) else -1
		rings.append({
			"plant": index,
			"spot": _to_pair(ring.global_position),
			"source_type": ring.source_type,
			"source_links": ring.source_links.map(func(link: Vector2) -> Array: return _to_pair(link)),
			"detached": ring.anchor_detached,
			"source_seed_returned": ring.source_seed_returned,
			"storms_left": ring.storms_left,
			"strength": ring.strength,
			"answers": maxi(ring.answered_strikes, ring.strength),
			"answer_pending": ring.answer_pending,
			"answer_gifted": ring.answer_gifted,
			"nexus_open": ring.nexus_open,
			"gift": ring.gift,
			"arches": ring.arches,
		})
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
		"storms": creatures.storms.map(func(storm: Node2D) -> Dictionary: return {"spot": _to_pair(storm.global_position), "parents": storm.parents}),
		"fairy": _to_pair(world.focus.save_point()),
		"pine_revealed": world._pine_revealed,
		"seeds_walk": world.seeds_walk,
		"wide_reach": world.reach_widened,
		"book": world._ending.found.duplicate(),
		"moon_phase": world._pond_life.moon_phase,
		"knows_moonbells": world._moonbell_button.visible,
		"knows_dew": world._dew_button.visible,
		"knows_woodland": world._woodland_button.visible,
		"knows_pine": world._pine_button.visible,
		"plants": plants,
		"pickups": pickups,
		"pending_gifts": world._pending_rewards.map(func(gift: Array) -> Dictionary: return {"type": gift[0], "spot": _to_pair(gift[1])}),
		"web": world._web.capture(nodes, ring_nodes),
	}
	garden.merge(world.inventory.capture())
	return garden


## Ring pickups use a ring index so detached altars remain saveable.
static func _save_membership(world: LegacyGardenClearing, entry: Dictionary, pickup: ResourcePickup, ring_nodes: Array) -> void:
	var ring := world._walking_seeds.ring_of(pickup)
	if ring != null and ring_nodes.has(ring):
		entry["ring_index"] = ring_nodes.find(ring)


static func _to_pair(spot: Vector2) -> Array:
	return [spot.x, spot.y]
