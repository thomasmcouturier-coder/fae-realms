extends RefCounted
## Puts into words what the Observe tool sees at a spot.


static func describe(world: LegacyGardenClearing, target_position: Vector2) -> String:
	var creature: String = world._lanternwings.describe_at(target_position)
	if not creature.is_empty():
		return creature
	var chosen: Node2D
	for lifecycle in world._lifecycles:
		var plant: Node2D = lifecycle.plant
		if not is_instance_valid(plant) or plant.is_queued_for_deletion():
			continue
		if plant is SacredPlant and (
				plant.global_position.distance_to(target_position) <= world.plant_radius * 2.0
				or lifecycle.sprite.get_rect().has_point(lifecycle.sprite.to_local(target_position))):
			if chosen == null or chosen is SanctuaryTree or plant.global_position.y > chosen.global_position.y:
				chosen = plant
		elif plant is SanctuaryTree and chosen == null and plant.is_drawn_at(target_position):
			chosen = plant
	if chosen is SacredPlant:
		return _describe_flower(world, chosen)
	if chosen is SanctuaryTree:
		return _describe_tree(chosen)
	var altar := world._walking_seeds.altar_at(target_position)
	if altar != null:
		if altar.nexus_open:
			return "The fourth answer opened a gateway to a distant world. It no longer takes dew. Use Remove on its stones to gather one Fulgurite and return its ring seeds."
		if altar.anchor_detached:
			return "The flower is gone, but its answered altar remains. Use Remove on its stones to dismantle it and return its ring seeds."
		return "Walking seeds wait around this flower. Lightning can answer them and raise an altar."
	if world.query.is_water(target_position):
		if world._pond_life.is_awake:
			return "The pond is awake. Moisture reaches flowers connected to its ring; no new pond forms yet."
		return "The pond is resting. A connected ring of flowers around it can wake it."
	return "Select Observe, then click a flower, tree or pond."


static func _describe_flower(world: LegacyGardenClearing, flower: SacredPlant) -> String:
	var pond_water: float = world.query.pond_influence().get(flower, 0.0)
	var rain: float = world._web.rain
	var moisture := "dry"
	if pond_water > 0.05 and rain > 0.05:
		moisture = "watered by the pond and rain"
	elif pond_water > 0.05:
		moisture = "watered by the pond"
	elif rain > 0.05:
		moisture = "watered by rain"
	var shade := "in tree shade" if flower.is_shaded() else "outside tree shade"
	var energy := "carrying tree energy" if flower.charge > 0.05 else "not carrying tree energy"
	var text := "This flower is %s, %s and %s." % [moisture, shade, energy]
	var state = null
	for lifecycle in world._lifecycles:
		if lifecycle.plant == flower:
			state = lifecycle
			break
	if state != null and world.seeds_walk:
		text += " Its ripe seeds walk to the store."
	var ring: Node2D = world._walking_seeds.ring_at(flower)
	if ring != null:
		text += " It is an altar that the sky has answered." if ring.is_lasting() else " Walking seeds wait in a ring around it."
		if ring.nexus_open:
			text += " Its gateway is open and no longer takes dew."
		elif ring.arches >= ring.MAX_ARCHES:
			text += " Its three arches stand. Another answered lightning may open a ley-line gateway."
		if ring.gift:
			text += " Your gift of dew waits for the next storm."
		elif ring.is_lasting() and not ring.nexus_open and ring.arches < ring.MAX_ARCHES:
			text += " %d of 3 stone arches stand. A gift of dew would please the sky." % ring.arches
	if flower.is_mature and flower.seed_type != ResourcePickup.ResourceType.WOODLAND_SEED:
		if state != null:
			if is_instance_valid(state.woodland_seed) and not state.woodland_seed.is_queued_for_deletion():
				text += " A woodland seed is ready to collect."
			elif flower.moisture() > 0.05 and flower.is_shaded():
				text += " A woodland seed is forming (%d%%)." % int(state.woodland_progress * 100.0)
			elif state.woodland_progress > 0.0:
				text += " Woodland seed growth is paused until it has water and shade."
			else:
				text += " Water and tree shade together can nurture a woodland seed."
		if flower.charge > 0.05:
			text += " Tree energy helps it develop faster."
	return text


static func _describe_tree(tree: SanctuaryTree) -> String:
	var text := "This tree is awake and listening for lightning."
	if not tree.is_mature:
		text = "This tree is still growing."
	elif not tree.is_awake:
		text = "This living tree's magic is sleeping. Twilight dew can wake it."
	elif tree.charge > 0.05:
		text = "This tree holds lightning. It feeds nearby grown flowers and grows plants around its roots."
	if tree.is_pine and tree.is_mature:
		var ground := tree.get_node("PineGround")
		text += " Its woodland floor grows with a nearby grown flower." if ground._connected else " A nearby grown flower could nurture its woodland floor."
	return text
