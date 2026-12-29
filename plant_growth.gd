## Grows the clearing's plants and ripens their seeds.
extends RefCounted

const PICKUP_RADIUS: float = 8.0
const WOODLAND_GROW_TIME: float = 30.0
const SEED_PLENTY: int = 12

class Lifecycle:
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
	var is_settled: bool = false
	var woodland_progress: float = 0.0
	var woodland_seed: ResourcePickup


var world: GardenClearing
var lifecycles: Array[Lifecycle] = []


func _init(clearing: GardenClearing) -> void:
	world = clearing


func register(plant: Node2D, resource_type: int, growing: bool) -> void:
	var sprite_path := "Plant/PlantSprite" if plant is SacredPlant else "TreeSprite"
	var sprite := plant.get_node_or_null(sprite_path) as Sprite2D
	if sprite == null:
		world._report_error("A plant needs its sprite before it can grow or produce seeds.")
		return

	var lifecycle := Lifecycle.new()
	lifecycle.plant = plant
	lifecycle.sprite = sprite
	lifecycle.resource_type = resource_type
	lifecycle.full_scale = sprite.scale
	lifecycle.full_position = sprite.position
	lifecycle.is_mature = not growing
	lifecycle.growth_elapsed = 0.0 if growing else world.growth_duration
	lifecycle.drop_timer = _next_drop_time()
	lifecycles.append(lifecycle)
	if growing:
		update_visual(lifecycle)


func advance(delta: float) -> void:
	for index in range(lifecycles.size() - 1, -1, -1):
		var lifecycle := lifecycles[index]
		if not is_instance_valid(lifecycle.plant) or lifecycle.plant.is_queued_for_deletion():
			lifecycles.remove_at(index)
			continue

		if not lifecycle.is_mature:
			_grow(lifecycle, delta)
			continue

		for drop_index in range(lifecycle.drops.size() - 1, -1, -1):
			var drop := lifecycle.drops[drop_index]
			if not is_instance_valid(drop) or drop.is_queued_for_deletion():
				lifecycle.drops.remove_at(drop_index)
		var settled := lifecycle.plant is SacredPlant and world._web.is_settled(lifecycle.plant)
		if settled and not lifecycle.is_settled:
			_gather_loose_seeds(lifecycle)
		lifecycle.is_settled = settled
		advance_woodland_seed(lifecycle, delta)
		var walks := _walks(lifecycle)
		if walks:
			_send_ripe_seeds_walking(lifecycle)
		if lifecycle.drops.size() >= (1 if settled else world.max_drops_per_plant):
			continue

		lifecycle.drop_timer -= delta
		if lifecycle.drop_timer <= 0.0:
			if _has_plenty(lifecycle):
				lifecycle.drop_timer = _next_drop_time()
			elif settled or walks:
				ripen(lifecycle)
				lifecycle.drop_timer = _next_drop_time()
			elif _try_drop_seed(lifecycle):
				lifecycle.drop_timer = _next_drop_time()
			else:
				lifecycle.drop_timer = 2.0


func update_visual(lifecycle: Lifecycle) -> void:
	var progress := clampf(lifecycle.growth_elapsed / world.growth_duration, 0.0, 1.0)
	var size := lerpf(0.25, 1.0, progress)
	lifecycle.sprite.scale = lifecycle.full_scale * size
	lifecycle.sprite.position = lifecycle.full_position * size


func advance_woodland_seed(lifecycle: Lifecycle, delta: float) -> void:
	if not lifecycle.plant is SacredPlant or lifecycle.resource_type == ResourcePickup.ResourceType.WOODLAND_SEED:
		return
	var flower := lifecycle.plant as SacredPlant
	if is_instance_valid(lifecycle.woodland_seed) and not lifecycle.woodland_seed.is_queued_for_deletion():
		return
	if flower.moisture() > 0.05 and flower.is_shaded():
		lifecycle.woodland_progress = minf(1.0, lifecycle.woodland_progress + delta * (1.0 + 2.0 * flower.charge) / WOODLAND_GROW_TIME)
	flower.woodland_progress = lifecycle.woodland_progress
	if lifecycle.woodland_progress >= 1.0:
		ripen(lifecycle, true)
		world._message.text = "A woodland seed has ripened and is walking to the store." if world.seeds_walk else "A woodland seed has ripened in the damp shade. Walk up to collect it."


## The seed hangs on the swaying stem, but is collected by walking up to the plant.
func ripen(lifecycle: Lifecycle, is_special: bool = false) -> void:
	var type := ResourcePickup.ResourceType.WOODLAND_SEED if is_special else lifecycle.resource_type
	var pickup := world._create_pickup(type)
	if pickup == null:
		return
	lifecycle.sprite.get_parent().add_child(pickup)
	if is_special:
		lifecycle.woodland_seed = pickup
	else:
		lifecycle.drops.append(pickup)
	for child in pickup.get_children():
		if child is Sprite2D and child.visible:
			var full_scale: Vector2 = child.scale * 0.8
			child.position = Vector2(-9 if is_special else 9, -13)
			child.scale = Vector2.ZERO
			pickup.create_tween().tween_property(child, "scale", full_scale, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _next_drop_time() -> float:
	return world._rng.randf_range(world.drop_interval_min, world.drop_interval_max)


func _walks(lifecycle: Lifecycle) -> bool:
	return world.seeds_walk and lifecycle.plant is SacredPlant


func _grow(lifecycle: Lifecycle, delta: float) -> void:
	lifecycle.growth_elapsed = minf(lifecycle.growth_elapsed + delta * (1.0 + world._weather.rain), world.growth_duration)
	update_visual(lifecycle)
	if lifecycle.growth_elapsed < world.growth_duration:
		return
	if lifecycle.plant is SanctuaryTree:
		if not _tree_has_space_to_mature(lifecycle.plant):
			if not lifecycle.waiting_for_space:
				world._message.text = "The growing tree needs room to finish."
				lifecycle.waiting_for_space = true
			return
		var tree := lifecycle.plant as SanctuaryTree
		var tree_shape := tree.get_node("TreeBody/CollisionShape2D") as CollisionShape2D
		tree_shape.disabled = false
		tree.is_mature = true
		tree.add_to_group("shade_trees")
	elif lifecycle.plant is SacredPlant:
		lifecycle.plant.is_mature = true
		world._web.add_flower(lifecycle.plant)
	lifecycle.is_mature = true


func _send_ripe_seeds_walking(lifecycle: Lifecycle) -> void:
	var ripe: Array[ResourcePickup] = lifecycle.drops.duplicate()
	if is_instance_valid(lifecycle.woodland_seed):
		ripe.append(lifecycle.woodland_seed)
	for pickup in ripe:
		if is_instance_valid(pickup) and not pickup.is_queued_for_deletion() and lifecycle.plant.is_ancestor_of(pickup):
			pickup.reparent(world, true)
			world._walking_seeds.start(pickup)


## Plants rest while there are already plenty of their seeds. Walking seeds only
## count while loose, so that a full store never stops them from forming rings.
func _has_plenty(lifecycle: Lifecycle) -> bool:
	var count := 0 if _walks(lifecycle) else world.inventory.count(lifecycle.resource_type)
	for pickup: ResourcePickup in world.get_tree().get_nodes_in_group("resource_pickups"):
		if pickup.resource_type == lifecycle.resource_type and not pickup.is_queued_for_deletion() and world.is_ancestor_of(pickup):
			count += 1
	return count >= SEED_PLENTY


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
	return world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _try_drop_seed(lifecycle: Lifecycle) -> bool:
	var parent_radius := world.tree_radius if lifecycle.plant is SanctuaryTree else world.plant_radius
	var pickup := world._try_spawn_pickup(lifecycle.resource_type, lifecycle.plant.global_position, parent_radius + PICKUP_RADIUS + 4.0)
	if pickup == null:
		return false
	lifecycle.drops.append(pickup)
	return true


## Seeds already lying around a plant drift to the fairy when its grove settles.
func _gather_loose_seeds(lifecycle: Lifecycle) -> void:
	for pickup: ResourcePickup in lifecycle.drops.duplicate():
		if pickup.walking:
			continue
		pickup.fairy_entered_pickup.disconnect(world._on_seed_fairy_entered_pickup)
		pickup.remove_from_group("resource_pickups")
		world._add_to_inventory(pickup.resource_type)
		var start := pickup.global_position
		var tween := pickup.create_tween()
		tween.tween_method(func(progress: float) -> void:
			var target := world.fairy.global_position + Vector2(0, -40) if is_instance_valid(world.fairy) else start
			pickup.global_position = start.lerp(target, progress) + Vector2(0, -30.0 * sin(PI * progress))
			pickup.modulate.a = 1.0 - smoothstep(0.8, 1.0, progress)
		, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(pickup.queue_free)
		lifecycle.drops.erase(pickup)
	world._update_inventory_display()
