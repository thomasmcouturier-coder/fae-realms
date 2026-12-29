extends RefCounted

const ResourceType = ResourcePickup.ResourceType
const ReachRipple := preload("res://reach_ripple.gd")
const WingPattern := preload("res://wing_pattern.gd")
const SeedRing := preload("res://seed_ring.gd")

var world: GardenClearing


func _init(clearing: GardenClearing) -> void:
	world = clearing


func use_dew(target_position: Vector2) -> void:
	if world.inventory.count(ResourceType.TWILIGHT_DEW) < 1:
		world._message.text = "Different flowers in one triangle leave twilight dew, and gather more after each storm."
		return
	for ring in world._walking_seeds.rings():
		if ring.covers(target_position):
			_give_dew(ring)
			return
	_wake_tree(target_position)


func _give_dew(ring: SeedRing) -> void:
	if ring.nexus_open:
		world._message.text = "The open gateway no longer takes dew."
	elif not ring.is_lasting():
		world._message.text = "This ring still waits for the sky. Gifts are for altars that lightning has answered."
	elif ring.gift:
		world._message.text = "A drop of dew already waits here for the next storm."
	elif world.fairy.global_position.distance_to(ring.global_position) > world.planting_reach:
		world._message.text = "Move closer to the altar to leave your gift."
	else:
		world.inventory.set_count(ResourceType.TWILIGHT_DEW, world.inventory.count(ResourceType.TWILIGHT_DEW) - 1)
		ring.gift = true
		world._message.text = "You leave dew on the altar. The next storm will answer it."
		world._update_inventory_display()


func gather_dew() -> void:
	for loop in world._web.loops:
		if not loop.is_sigil or loop.flowers.all(func(flower: SacredPlant) -> bool: return flower.seed_type == loop.flowers[0].seed_type):
			continue
		var center := Vector2.ZERO
		for flower in loop.flowers:
			center += flower.global_position / loop.flowers.size()
		if world._pending_rewards.any(func(gift: Array) -> bool: return gift[0] == ResourceType.TWILIGHT_DEW and gift[1].distance_to(center) < 90.0):
			continue
		if world.get_tree().get_nodes_in_group("resource_pickups").any(func(pickup: ResourcePickup) -> bool: return world.is_ancestor_of(pickup) and not pickup.is_queued_for_deletion() and pickup.resource_type == ResourceType.TWILIGHT_DEW and pickup.global_position.distance_to(center) < 90.0):
			continue
		world._pending_rewards.append([ResourceType.TWILIGHT_DEW, center])
		world._message.text = "The storm leaves fresh dew in your triangles of different flowers."


func _wake_tree(target_position: Vector2) -> void:
	var dew := world.inventory.count(ResourceType.TWILIGHT_DEW)
	var tree: SanctuaryTree = null
	for node in world.get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree and node.is_drawn_at(target_position):
			if tree == null or node.global_position.y > tree.global_position.y:
				tree = node
	if tree == null:
		world._message.text = "Twilight dew is for trees. Click a grown tree to wake it."
	elif tree.is_awake:
		world._message.text = "This tree is already awake. Another one may still be sleeping."
	elif world.fairy.global_position.distance_to(tree.global_position) > world.planting_reach:
		world._message.text = "Move closer to the tree's roots to give it the dew."
	else:
		world.inventory.set_count(ResourceType.TWILIGHT_DEW, dew - 1)
		tree.awaken()
		world._message.text = "The tree drinks the dew and wakes. It is listening for a storm."
		if not world.reach_widened:
			world.widen_reach()
			var ripple := ReachRipple.new()
			ripple.fairy = world.fairy
			ripple.reach = world.planting_reach
			world.add_child(ripple)
			world._message.text = "The tree wakes and listens for a storm. Its roots carry your magic farther now."
		world._update_inventory_display()


func give_sigil_rewards() -> void:
	for index in range(world._pending_rewards.size() - 1, -1, -1):
		for distance in [0.0, 24.0, 48.0, 72.0]:
			var pickup := world._try_spawn_pickup(world._pending_rewards[index][0], world._pending_rewards[index][1], distance)
			if pickup != null:
				var type: int = world._pending_rewards[index][0]
				var sprite := pickup.get_node(ResourcePickup.SPRITE_NAMES[type]) as Sprite2D
				var full_scale := sprite.scale
				sprite.scale = Vector2.ZERO
				pickup.create_tween().tween_property(sprite, "scale", full_scale, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				world._pending_rewards.remove_at(index)
				break


func sigil_formed(flowers: Array[SacredPlant], center: Vector2) -> void:
	if flowers.any(func(flower: SacredPlant) -> bool: return flower.seed_type != flowers[0].seed_type):
		world._pending_rewards.append([ResourceType.TWILIGHT_DEW, center])
		world._message.text = "Different lights flow together and leave a drop of twilight dew!"
	elif flowers[0].gives_moon_seed:
		world._pending_rewards.append([ResourceType.MOON_SEED, center])
		world._message.text = "The light flows in a circle. A sigil awakens and leaves a gift!"
	elif flowers[0].seed_type == ResourceType.MOON_SEED:
		world._message.text = "Moonlight circles between the bells. What else could it circle?"
	else:
		world._message.text = "Light circles between the flowers."


func ring_struck(ring: SeedRing) -> void:
	if ring.nexus_open:
		return
	if not world._walking_seeds.can_strike_ring(ring):
		world._message.text = "Three altars already answer in this territory. These seeds keep circling, but the lightning passes them by."
		return
	var seeds: int = world._walking_seeds.ring_size(ring)
	if is_instance_valid(ring.flower) and not ring.flower.is_queued_for_deletion():
		ring.source_type = ring.flower.seed_type
		ring.remember_links(world._web.neighbours_of(ring.flower))
	var gift_waiting := ring.gift
	world._walking_seeds.strike_ring(ring, gift_waiting)
	world._message.text = "Lightning touches the seed ring! The little ones run to hide."
	if not gift_waiting:
		return
	ring.gift = false
	var raises_arch: bool = ring.arches < ring.MAX_ARCHES
	var gift_number: int = ring.arches if raises_arch else randi_range(ring.MAX_ARCHES, 1000000)
	var wings: Array = WingPattern.numbers(ring.source_type, ring.source_links, seeds, gift_number)
	world._lanternwings.add_moth(ring.global_position + Vector2(0, -20), ring.global_position, wings)
	if raises_arch:
		ring.arches += 1
		world._message.text = "The third arch closes the stone circle, and a lanternwing hatches!" if ring.arches == ring.MAX_ARCHES else "The sky takes your gift. A stone arch rises, and a lanternwing hatches!"
	else:
		world._message.text = "The sky takes your gift, and another lanternwing hatches!"


func ring_answered(ring: SeedRing) -> void:
	if ring.nexus_open:
		world._gardening.absorb_altar_flower(ring)
		world._message.text = "A fourth answer opens the gateway. The flower slips through, leaving a Fulgurite behind in its heart."
	else:
		world._message.text = "The little ones creep back. The sky has answered, and their altar grows."
