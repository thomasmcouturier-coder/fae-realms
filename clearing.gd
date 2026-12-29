class_name GardenClearing
extends Node2D

const ResourceType = ResourcePickup.ResourceType
const PICKUP_SCENE: PackedScene = preload("res://pickup.tscn")
const GardenCapture := preload("res://garden_capture.gd")
const GardenObserver := preload("res://garden_observer.gd")
const WingPattern := preload("res://wing_pattern.gd")
const PICKUP_RADIUS: float = 8.0
const PICKUP_PLACEMENT_ATTEMPTS: int = 16
const WALK_SPELL_COST: int = 1
const MAX_SPARKS_PER_TREE: int = 3
const REMOVE_PLANT: int = -1
const OBSERVE: int = -2
const WALK_SPELL: int = -3
const WOODLAND_GROW_TIME: float = 30.0
const SAVE_PATH: String = "user://garden.json"
## Short, because stopping the game from the Godot editor gives no chance to save.
const SAVE_INTERVAL: float = 5.0
const MESSAGE_TIME: float = 8.0
const SEED_PLENTY: int = 12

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
	var is_settled: bool = false
	var woodland_progress: float = 0.0
	var woodland_seed: ResourcePickup
	var walking_charm: bool = false


@export var fairy: CharacterBody2D
@export var pond: Area2D
@export var plant_scene: PackedScene
@export var tree_scene: PackedScene
@export var moonbell_scene: PackedScene
@export var woodland_scene: PackedScene
@export var pine_scene: PackedScene

@export var planting_bounds: Rect2 = Rect2(0, 0, 1152, 648)
@export var planting_reach: float = 150.0
@export var plant_radius: float = 12.0
@export var tree_radius: float = 32.0
@export_range(0.1, 120.0, 0.1) var growth_duration: float = 8.0
@export_range(0.1, 120.0, 0.1) var drop_interval_min: float = 30.0
@export_range(0.1, 120.0, 0.1) var drop_interval_max: float = 60.0
@export_range(1, 20, 1) var max_drops_per_plant: int = 1

@onready var _flower_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/FlowerButton
@onready var _tree_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/TreeButton
@onready var _moonbell_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/MoonbellButton
@onready var _web: LightWeb = $LightWeb
@onready var _pond_life: PondLife = $Pond/PondLife
@onready var _dew_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/DewButton
@onready var _woodland_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/WoodlandButton
@onready var _pine_button: Button = $Interface/PlantingPanel/Margin/Contents/Buttons/PineButton
@onready var _walk_button: Button = $Interface/PlantingPanel/Margin/Contents/Actions/WalkButton
@onready var _weather: Weather = $Weather
@onready var _message: Label = $Interface/PlantingPanel/Margin/Contents/Message
@onready var _new_garden_button: Button = $Interface/NewGardenButton
@onready var _new_garden_dialog: ConfirmationDialog = $Interface/NewGardenDialog
@onready var _walking_seeds: WalkingSeeds = $WalkingSeeds
@onready var _lanternwings: Node2D = $Lanternwings
@onready var _seed_store: Node2D = $SeedStore

var inventory := GardenInventory.new()
var _pine_revealed: bool = false
var _remove_asked: Node2D
## Kinds of pickup already explained in this session.
var _explained: Dictionary = {}
var _shown_message: String = ""
var _message_left: float = 0.0
var _selected_resource: int = ResourcePickup.ResourceType.FLOWER_SEED
var _pending_clicks: Array[Array] = []
var _placements: Array[Node2D] = []
var _lifecycles: Array[PlantLifecycle] = []
## Each entry holds the kind of gift and where it should appear.
var _pending_rewards: Array[Array] = []
var _rng := RandomNumberGenerator.new()
var _is_saving: bool = false
var _save_left: float = SAVE_INTERVAL
var _save_path: String = SAVE_PATH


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
	_web.pond = pond
	_web.fairy = fairy
	_web.thread_formed.connect(_on_thread_formed)
	_web.sigil_formed.connect(_on_sigil_formed)
	_web.pond_encircled.connect(_on_pond_encircled)
	_web.pond_ring_removed.connect(_pond_life.sleep)
	_web.pond_light_changed.connect(_on_pond_light_changed)
	_pond_life.web = _web
	_pond_life.mirrored_area = planting_bounds
	_walking_seeds.clearing = self
	_walking_seeds.store = _seed_store
	_walking_seeds.delivered.connect(_on_walking_seed_delivered)
	_weather.storm_gathering.connect(func() -> void: _message.text = "The sky grows dark. A storm is gathering.")
	_weather.storm_started.connect(_on_storm_started)
	_weather.lightning_struck.connect(_on_lightning_struck)
	_weather.storm_ended.connect(_walking_seeds.storm_passed)
	_weather.ring_struck.connect(_on_ring_struck)
	_lanternwings.clearing = self
	_weather.lanternwings = _lanternwings
	_weather.storm_started.connect(_lanternwings.storm_started)
	_weather.storm_ended.connect(_gather_dew)
	_weather.cocoon_struck.connect(_lanternwings.wake)
	_lanternwings.cocoon_spun.connect(func() -> void: _message.text = "Three lanternwings wrap themselves in silk. Something peeps out. The next storm will wake it.")
	_lanternwings.mothman_hatched.connect(func() -> void: _message.text = "The cocoon bursts, and a very small mothman falls out of the tree!")
	_walking_seeds.ring_formed.connect(func(_ring: Node2D) -> void: _message.text = "Three seeds tread a ring around the flower. They seem to be waiting for the sky.")
	_walking_seeds.gods_answered.connect(func(_ring: Node2D) -> void: _message.text = "The little ones creep back. The sky has answered, and their altar grows.")
	for child in get_children():
		if child is SanctuaryTree:
			_register_plant(child, ResourcePickup.ResourceType.TREE_SAPLING, false)
		elif child is SacredPlant:
			_register_plant(child, child.seed_type, false)
			_web.add_flower(child)
	# Tests add the clearing by hand, so they can never touch the player's garden.
	if get_tree().current_scene == self:
		_new_garden_button.show()
		_open_garden()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_garden()


func _open_garden() -> void:
	if GardenSave.exists(_save_path):
		var garden := GardenSave.read(_save_path)
		if garden.is_empty():
			if not GardenSave.set_aside(_save_path, "unreadable"):
				_report_error("Your saved garden could not be opened. It stays untouched, and this session is not saved.")
				return
			_message.text = "Your saved garden could not be read, so a fresh one begins. The old file is kept."
		elif restore_garden(garden):
			if GardenSave.primary_is_valid(_save_path):
				_message.text = "Welcome back. Your garden waited for you."
			else:
				_message.text = "Your garden opened from its backup. Recent changes may be missing; the old file is kept."
		else:
			_report_error("Your garden could not be fully opened. Its file stays untouched, and this session is not saved.")
			return
	_is_saving = true


func _save_garden() -> bool:
	_save_left = SAVE_INTERVAL
	if not _is_saving:
		return false
	if not GardenSave.write(_save_path, capture_garden()):
		_report_error("Your garden could not be saved just now. The game will try again.")
		return false
	return true


func _on_new_garden_button_pressed() -> void:
	_new_garden_dialog.popup_centered()


func _on_new_garden_confirmed() -> void:
	if not _save_garden():
		_report_error("Your garden could not be saved, so a new garden was not started.")
		return
	_is_saving = false
	if GardenSave.set_aside(_save_path, "previous"):
		get_tree().reload_current_scene()
	else:
		_report_error("The old garden could not be put aside, so it stays. Close the game and try again.")


func capture_garden() -> Dictionary:
	return GardenCapture.capture(self)


func restore_garden(garden: Dictionary) -> bool:
	if not GardenRestore.apply(self, garden):
		return false
	_moonbell_button.visible = garden["knows_moonbells"]
	_dew_button.visible = garden["knows_dew"]
	_woodland_button.visible = garden.get("knows_woodland", false)
	_pine_button.visible = garden.get("knows_pine", false)
	_update_inventory_display()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var world_position: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			_message_left = MESSAGE_TIME
			_pending_clicks.append([world_position, _selected_resource])


func _process(delta: float) -> void:
	if _message.text != _shown_message:
		_shown_message = _message.text
		_message_left = MESSAGE_TIME
	_message_left -= delta
	_message.modulate.a = clampf(_message_left, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_advance_lifecycles(delta)
	_give_sigil_rewards()
	_pond_life.cloud_cover = _weather.cloud_cover()
	_web.rain = _weather.rain
	_save_left -= delta
	if _save_left <= 0.0:
		_save_garden()
	while not _pending_clicks.is_empty():
		var click: Array = _pending_clicks.pop_front()
		_try_plant(click[0], click[1])


## Dew goes on an altar as a gift, or else to a sleeping tree.
func _try_use_dew(target_position: Vector2) -> void:
	if inventory.count(ResourceType.TWILIGHT_DEW) < 1:
		_message.text = "Different flowers in one triangle leave twilight dew, and gather more after each storm."
		return
	for ring in _walking_seeds.rings():
		if ring.covers(target_position):
			_try_give_dew(ring)
			return
	_try_wake_tree(target_position)


func _try_give_dew(ring: Node2D) -> void:
	if not ring.is_lasting():
		_message.text = "This ring still waits for the sky. Gifts are for altars that lightning has answered."
	elif ring.arches >= ring.MAX_ARCHES:
		_message.text = "The stone circle is whole. It asks for nothing more."
	elif ring.gift:
		_message.text = "A drop of dew already waits here for the next storm."
	elif fairy.global_position.distance_to(ring.global_position) > planting_reach:
		_message.text = "Move closer to the altar to leave your gift."
	else:
		inventory.set_count(ResourceType.TWILIGHT_DEW, inventory.count(ResourceType.TWILIGHT_DEW) - 1)
		ring.gift = true
		_message.text = "You leave dew on the altar. The next storm will answer it."
		_update_inventory_display()


## After a storm, each triangle of different flowers holds one fresh drop.
func _gather_dew() -> void:
	for loop in _web.loops:
		if not loop.is_sigil or loop.flowers.all(func(flower: SacredPlant) -> bool: return flower.seed_type == loop.flowers[0].seed_type):
			continue
		var center := Vector2.ZERO
		for flower in loop.flowers:
			center += flower.global_position / loop.flowers.size()
		if _pending_rewards.any(func(gift: Array) -> bool: return gift[0] == ResourceType.TWILIGHT_DEW and gift[1].distance_to(center) < 90.0):
			continue
		if get_tree().get_nodes_in_group("resource_pickups").any(func(pickup: ResourcePickup) -> bool: return is_ancestor_of(pickup) and not pickup.is_queued_for_deletion() and pickup.resource_type == ResourceType.TWILIGHT_DEW and pickup.global_position.distance_to(center) < 90.0):
			continue
		_pending_rewards.append([ResourceType.TWILIGHT_DEW, center])
		_message.text = "The storm leaves fresh dew in your triangles of different flowers."


func _try_wake_tree(target_position: Vector2) -> void:
	var dew := inventory.count(ResourceType.TWILIGHT_DEW)
	var tree: SanctuaryTree = null
	for node in get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree and node.is_drawn_at(target_position):
			# The tree with the lowest roots is drawn in front.
			if tree == null or node.global_position.y > tree.global_position.y:
				tree = node
	if tree == null:
		_message.text = "Twilight dew is for trees. Click a grown tree to wake it."
	elif tree.is_awake:
		_message.text = "This tree is already awake. Another one may still be sleeping."
	elif fairy.global_position.distance_to(tree.global_position) > planting_reach:
		_message.text = "Move closer to the tree's roots to give it the dew."
	else:
		inventory.set_count(ResourceType.TWILIGHT_DEW, dew - 1)
		tree.awaken()
		_message.text = "The tree drinks the dew and wakes. It is listening for a storm."
		_update_inventory_display()


func _try_plant(target_position: Vector2, resource_type: int) -> void:
	if not is_instance_valid(fairy) or not is_instance_valid(pond):
		_report_error("Assign the Fairy and Pond in the Clearing Inspector.")
		return
	if resource_type == REMOVE_PLANT:
		_try_remove_plant(target_position)
		return
	if resource_type == OBSERVE:
		_observe(target_position)
		return
	if resource_type == WALK_SPELL:
		_try_walk_spell(target_position)
		return
	if resource_type == ResourcePickup.ResourceType.TWILIGHT_DEW:
		_try_use_dew(target_position)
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
			if inventory.count(resource_type) < 1:
				_message.text = "Collect a flower seed before planting a flower."
				return
			scene = plant_scene
			radius = plant_radius
		ResourcePickup.ResourceType.TREE_SAPLING:
			if inventory.count(resource_type) < 1:
				_message.text = "Collect a sapling before planting a tree."
				return
			scene = tree_scene
			radius = tree_radius
		ResourcePickup.ResourceType.PINE_SAPLING:
			if inventory.count(resource_type) < 1:
				_message.text = "A charged tree may reveal a pine sapling."
				return
			scene = pine_scene
			radius = tree_radius
		ResourcePickup.ResourceType.MOON_SEED:
			if inventory.count(resource_type) < 1:
				_message.text = "Collect a moonbell seed before planting a moonbell."
				return
			scene = moonbell_scene
			radius = plant_radius
		ResourcePickup.ResourceType.WOODLAND_SEED:
			if inventory.count(resource_type) < 1:
				_message.text = "Collect a woodland seed before planting it."
				return
			scene = woodland_scene
			radius = plant_radius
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
	var is_tree := resource_type in [ResourcePickup.ResourceType.TREE_SAPLING, ResourcePickup.ResourceType.PINE_SAPLING]
	if not _is_clear(target_position, radius, is_tree) or not _pickup_position_is_clear(target_position, radius):
		_message.text = "There isn't enough space to plant there."
		return
	if scene == null or not scene.can_instantiate():
		_report_error("Assign a valid scene for the selected plant.")
		return

	var node := scene.instantiate()
	if node == null:
		_report_error("The selected plant scene could not be created.")
		return
	if not is_tree:
		if not node is SacredPlant or node.seed_type != resource_type or not (node.get_node_or_null("Plant/PlantSprite") is Sprite2D):
			node.free()
			_report_error("The flower scene needs its SacredPlant script, matching seed type and PlantSprite.")
			return
	else:
		var tree_body := node.get_node_or_null("TreeBody") as StaticBody2D
		var tree_shape := node.get_node_or_null("TreeBody/CollisionShape2D") as CollisionShape2D
		if not node is SanctuaryTree or not (node.get_node_or_null("TreeSprite") is Sprite2D) or tree_body == null or tree_shape == null or tree_shape.shape == null:
			node.free()
			_report_error("The tree scene needs its SanctuaryTree script, TreeSprite and trunk collision.")
			return

	_make_young(node)
	add_child(node)
	var planted := node as Node2D
	planted.global_position = target_position
	inventory.set_count(resource_type, inventory.count(resource_type) - 1)
	if planted is SacredPlant:
		_web.expect_flower(planted)
		if resource_type == ResourcePickup.ResourceType.MOON_SEED:
			_message.text = "Moonbell planted. Its light will reach far."
		elif resource_type == ResourcePickup.ResourceType.WOODLAND_SEED:
			_message.text = "Woodland flower planted. It will grow its own seeds."
		else:
			_message.text = "Flower planted. It will grow and drop seeds."
	else:
		if resource_type == ResourcePickup.ResourceType.PINE_SAPLING:
			_message.text = "Pine planted. A nearby grown flower may nurture its woodland floor."
		else:
			_message.text = "Tree planted. It will grow and drop saplings."
	_placements.append(planted)
	_register_plant(planted, resource_type, true)
	_update_inventory_display()


func _try_walk_spell(target_position: Vector2) -> void:
	var chosen: PlantLifecycle
	for lifecycle in _lifecycles:
		if not lifecycle.plant is SacredPlant or lifecycle.plant.is_queued_for_deletion():
			continue
		if lifecycle.plant.global_position.distance_to(target_position) <= plant_radius * 2.0 or lifecycle.sprite.get_rect().has_point(lifecycle.sprite.to_local(target_position)):
			if chosen == null or lifecycle.plant.global_position.y > chosen.plant.global_position.y:
				chosen = lifecycle
	if chosen == null:
		_message.text = "Select Seed spell, then click a grown flower."
	elif not chosen.is_mature:
		_message.text = "This flower is still growing. Try the spell when it matures."
	elif fairy.global_position.distance_to(chosen.plant.global_position) > planting_reach:
		_message.text = "Move closer to the flower to cast the seed spell."
	else:
		if chosen.walking_charm:
			chosen.walking_charm = false
			_message.text = "This flower's seeds will stay here again."
			return
		var afterglow := inventory.count(ResourceType.AFTERGLOW)
		if afterglow < WALK_SPELL_COST:
			_message.text = "The seed spell needs a spark of afterglow. Storms leave some beside the trees they charge."
			return
		inventory.set_count(ResourceType.AFTERGLOW, afterglow - WALK_SPELL_COST)
		chosen.walking_charm = true
		_message.text = "A spark of afterglow wakes the seeds. This flower will send ripe seeds to the store."
		_update_inventory_display()


func _observe(target_position: Vector2) -> void:
	_message.text = GardenObserver.describe(self, target_position)


func _try_remove_plant(target_position: Vector2) -> void:
	var chosen: PlantLifecycle
	for lifecycle in _lifecycles:
		var plant := lifecycle.plant
		if not is_instance_valid(plant) or plant.is_queued_for_deletion():
			continue
		var hit := plant.global_position.distance_to(target_position) <= plant_radius * 2.0
		if plant is SanctuaryTree:
			var sprite := plant.get_node("TreeSprite") as Sprite2D
			hit = hit or (plant.is_drawn_at(target_position) if plant.lake_framed() else sprite.get_rect().has_point(sprite.to_local(target_position)))
		if not hit:
			continue
		if chosen == null:
			chosen = lifecycle
		elif plant is SacredPlant and chosen.plant is SanctuaryTree:
			chosen = lifecycle
		elif (plant is SacredPlant) == (chosen.plant is SacredPlant) and plant.global_position.y > chosen.plant.global_position.y:
			chosen = lifecycle
	if chosen == null:
		_message.text = "Select Remove, then click a flower or tree."
		return
	var plant := chosen.plant
	if fairy.global_position.distance_to(plant.global_position) > planting_reach:
		_message.text = "Move closer to the plant's roots to remove it."
		return
	var ring := _walking_seeds.ring_at(plant)
	var is_altar := ring != null and ring.is_lasting()
	# Altars and grown trees take a long time to make, so one stray click keeps them.
	if (is_altar or (plant is SanctuaryTree and plant.is_mature)) and _remove_asked != plant:
		_remove_asked = plant
		_message.text = "This altar and its stones would be lost. Click it again to remove it." if is_altar else "This tree took a long time to grow. Click it again to remove it."
		return
	_remove_asked = null
	# Ripe seeds would otherwise disappear with their parent plant.
	for drop in chosen.drops:
		if is_instance_valid(drop) and not drop.is_queued_for_deletion() and plant.is_ancestor_of(drop):
			_add_to_inventory(drop.resource_type)
			drop.remove_from_group("resource_pickups")
			drop.queue_free()
	if is_instance_valid(chosen.woodland_seed) and not chosen.woodland_seed.is_queued_for_deletion() and plant.is_ancestor_of(chosen.woodland_seed):
		_add_to_inventory(chosen.woodland_seed.resource_type)
		chosen.woodland_seed.remove_from_group("resource_pickups")
		chosen.woodland_seed.queue_free()
	_add_to_inventory(chosen.resource_type)
	if ring != null and ring.gift:
		ring.gift = false
		_add_to_inventory(ResourceType.TWILIGHT_DEW)
	var freed: bool = plant is SanctuaryTree and _lanternwings.release(plant)
	_lifecycles.erase(chosen)
	_placements.erase(plant)
	var pond_was_awake := _pond_life.is_awake
	# Removing it from the tree updates the light web before a save can run.
	remove_child(plant)
	plant.queue_free()
	_message.text = "The plant is removed and its seed is returned."
	if freed:
		_message.text = "The sapling returns to you, and the three lanternwings flutter free."
	if pond_was_awake and not _pond_life.is_awake:
		_message.text = "The seed returns to you. The pond rests as its ring opens."
	_update_inventory_display()


func _make_young(plant: Node) -> void:
	plant.is_mature = false
	if plant is SanctuaryTree:
		plant.get_node("TreeBody/CollisionShape2D").disabled = true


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
			lifecycle.growth_elapsed = minf(lifecycle.growth_elapsed + delta * (1.0 + _weather.rain), growth_duration)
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
				_web.add_flower(lifecycle.plant)
			lifecycle.is_mature = true
			continue

		for drop_index in range(lifecycle.drops.size() - 1, -1, -1):
			var drop := lifecycle.drops[drop_index]
			if not is_instance_valid(drop) or drop.is_queued_for_deletion():
				lifecycle.drops.remove_at(drop_index)
		var settled := lifecycle.plant is SacredPlant and _web.is_settled(lifecycle.plant)
		if settled and not lifecycle.is_settled:
			_gather_loose_seeds(lifecycle)
		lifecycle.is_settled = settled
		_advance_woodland_seed(lifecycle, delta)
		if lifecycle.walking_charm:
			for drop in lifecycle.drops:
				if is_instance_valid(drop) and not drop.is_queued_for_deletion() and lifecycle.plant.is_ancestor_of(drop):
					_send_seed_walking(drop)
			if is_instance_valid(lifecycle.woodland_seed) and not lifecycle.woodland_seed.is_queued_for_deletion() and lifecycle.plant.is_ancestor_of(lifecycle.woodland_seed):
				_send_seed_walking(lifecycle.woodland_seed)
		if lifecycle.drops.size() >= (1 if settled else max_drops_per_plant):
			continue

		lifecycle.drop_timer -= delta
		if lifecycle.drop_timer <= 0.0:
			if _has_plenty(lifecycle):
				lifecycle.drop_timer = _rng.randf_range(drop_interval_min, drop_interval_max)
			elif settled or lifecycle.walking_charm:
				_ripen_seed(lifecycle)
				lifecycle.drop_timer = _rng.randf_range(drop_interval_min, drop_interval_max)
			elif _try_drop_seed(lifecycle):
				lifecycle.drop_timer = _rng.randf_range(drop_interval_min, drop_interval_max)
			else:
				lifecycle.drop_timer = 2.0


## Plants rest while there are already plenty of their seeds. Walking seeds only
## count while loose, so that a full store never stops them from forming rings.
func _has_plenty(lifecycle: PlantLifecycle) -> bool:
	var count := 0 if lifecycle.walking_charm else inventory.count(lifecycle.resource_type)
	for pickup: ResourcePickup in get_tree().get_nodes_in_group("resource_pickups"):
		if pickup.resource_type == lifecycle.resource_type and not pickup.is_queued_for_deletion() and is_ancestor_of(pickup):
			count += 1
	return count >= SEED_PLENTY


func _update_growth_visual(lifecycle: PlantLifecycle) -> void:
	var progress := clampf(lifecycle.growth_elapsed / growth_duration, 0.0, 1.0)
	var size := lerpf(0.25, 1.0, progress)
	lifecycle.sprite.scale = lifecycle.full_scale * size
	lifecycle.sprite.position = lifecycle.full_position * size


func _advance_woodland_seed(lifecycle: PlantLifecycle, delta: float) -> void:
	if not lifecycle.plant is SacredPlant or lifecycle.resource_type == ResourcePickup.ResourceType.WOODLAND_SEED:
		return
	var flower := lifecycle.plant as SacredPlant
	if is_instance_valid(lifecycle.woodland_seed) and not lifecycle.woodland_seed.is_queued_for_deletion():
		return
	if flower.water > 0.05 and flower.is_shaded():
		lifecycle.woodland_progress = minf(1.0, lifecycle.woodland_progress + delta * (1.0 + 2.0 * flower.charge) / WOODLAND_GROW_TIME)
	flower.woodland_progress = lifecycle.woodland_progress
	if lifecycle.woodland_progress >= 1.0:
		_ripen_seed(lifecycle, true)
		_message.text = "A woodland seed has ripened and is walking to the store." if lifecycle.walking_charm else "A woodland seed has ripened in the damp shade. Walk up to collect it."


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
	var pickup := _try_spawn_pickup(lifecycle.resource_type, lifecycle.plant.global_position, parent_radius + PICKUP_RADIUS + 4.0)
	if pickup == null:
		return false
	lifecycle.drops.append(pickup)
	return true


## Seeds already lying around a plant drift to the fairy when its grove settles.
func _gather_loose_seeds(lifecycle: PlantLifecycle) -> void:
	for pickup: ResourcePickup in lifecycle.drops.duplicate():
		if pickup.walking:
			continue
		pickup.fairy_entered_pickup.disconnect(_on_seed_fairy_entered_pickup)
		pickup.remove_from_group("resource_pickups")
		_add_to_inventory(pickup.resource_type)
		var start := pickup.global_position
		var tween := pickup.create_tween()
		tween.tween_method(func(progress: float) -> void:
			var target := fairy.global_position + Vector2(0, -40) if is_instance_valid(fairy) else start
			pickup.global_position = start.lerp(target, progress) + Vector2(0, -30.0 * sin(PI * progress))
			pickup.modulate.a = 1.0 - smoothstep(0.8, 1.0, progress)
		, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(pickup.queue_free)
		lifecycle.drops.erase(pickup)
	_update_inventory_display()


func _send_seed_walking(pickup: ResourcePickup) -> void:
	pickup.reparent(self, true)
	_walking_seeds.start(pickup)


func _on_walking_seed_delivered(pickup: ResourcePickup) -> void:
	_on_seed_fairy_entered_pickup(pickup, true)


## The seed hangs on the swaying stem, but is collected by walking up to the plant.
func _ripen_seed(lifecycle: PlantLifecycle, is_special: bool = false) -> void:
	var type := ResourcePickup.ResourceType.WOODLAND_SEED if is_special else lifecycle.resource_type
	var pickup := _create_pickup(type)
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


func _create_pickup(resource_type: int) -> ResourcePickup:
	var node := PICKUP_SCENE.instantiate()
	var pickup := node as ResourcePickup
	if pickup == null:
		if node != null:
			node.free()
		_report_error("The seed pickup scene needs the ResourcePickup script.")
		return null
	pickup.resource_type = resource_type as ResourcePickup.ResourceType
	for type in ResourcePickup.SPRITE_NAMES:
		pickup.get_node(ResourcePickup.SPRITE_NAMES[type]).visible = type == resource_type
	pickup.fairy_entered_pickup.connect(_on_seed_fairy_entered_pickup)
	return pickup


func _try_spawn_pickup(resource_type: int, center: Vector2, distance: float) -> ResourcePickup:
	var start := _rng.randi_range(0, PICKUP_PLACEMENT_ATTEMPTS - 1)
	for attempt in range(PICKUP_PLACEMENT_ATTEMPTS):
		var angle := TAU * float((start + attempt) % PICKUP_PLACEMENT_ATTEMPTS) / float(PICKUP_PLACEMENT_ATTEMPTS)
		var drop_position := center + Vector2.from_angle(angle) * distance
		if not planting_bounds.grow(-PICKUP_RADIUS).has_point(drop_position):
			continue
		if not _is_clear(drop_position, PICKUP_RADIUS, true) or not _pickup_position_is_clear(drop_position, PICKUP_RADIUS):
			continue

		var pickup := _create_pickup(resource_type)
		if pickup == null:
			return null
		add_child(pickup)
		pickup.global_position = drop_position
		return pickup
	return null


func _give_sigil_rewards() -> void:
	for index in range(_pending_rewards.size() - 1, -1, -1):
		for distance in [0.0, 24.0, 48.0, 72.0]:
			var pickup := _try_spawn_pickup(_pending_rewards[index][0], _pending_rewards[index][1], distance)
			if pickup != null:
				var type: int = _pending_rewards[index][0]
				if type == ResourceType.AFTERGLOW:
					pickup.set_spark_origin(_pending_rewards[index][1])
				var sprite := pickup.get_node(ResourcePickup.SPRITE_NAMES[type]) as Sprite2D
				var full_scale := sprite.scale
				sprite.scale = Vector2.ZERO
				pickup.create_tween().tween_property(sprite, "scale", full_scale, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_pending_rewards.remove_at(index)
				break


func _on_thread_formed(flower: SacredPlant) -> void:
	_message.text = "A thread of light links your flowers."
	for other in _web.neighbours_of(flower):
		if flower.shares_color_with(other):
			_message.text = "Different flowers link, and begin to share their colours."
			return


func _on_sigil_formed(flowers: Array[SacredPlant], center: Vector2) -> void:
	if flowers.any(func(flower: SacredPlant) -> bool: return flower.seed_type != flowers[0].seed_type):
		_pending_rewards.append([ResourcePickup.ResourceType.TWILIGHT_DEW, center])
		_message.text = "Different lights flow together and leave a drop of twilight dew!"
	elif flowers[0].gives_moon_seed:
		_pending_rewards.append([ResourcePickup.ResourceType.MOON_SEED, center])
		_message.text = "The light flows in a circle. A sigil awakens and leaves a gift!"
	elif flowers[0].seed_type == ResourcePickup.ResourceType.MOON_SEED:
		_message.text = "Moonlight circles between the bells. What else could it circle?"
	else:
		_message.text = "Light circles between the flowers."


func _on_storm_started() -> void:
	if get_tree().get_nodes_in_group("awake_trees").is_empty():
		_message.text = "Rain falls, and young plants grow faster. The trees are still asleep."
	else:
		_message.text = "Rain falls, and young plants grow faster. The awake trees reach for the sky."


func _on_ring_struck(ring: Node2D) -> void:
	var seeds: int = _walking_seeds.ring_size(ring)
	_walking_seeds.strike_ring(ring)
	_message.text = "Lightning touches the seed ring! The little ones run to hide."
	if not ring.gift:
		return
	ring.gift = false
	var links: Array = _web.neighbours_of(ring.flower).map(func(other: SacredPlant) -> Vector2: return other.global_position - ring.flower.global_position)
	var wings: Array = WingPattern.numbers(ring.flower.seed_type, links, seeds, ring.arches)
	ring.arches += 1
	_lanternwings.add_moth(ring.global_position + Vector2(0, -20), ring.global_position, wings)
	_message.text = "The sky takes your gift. A stone arch rises, and a lanternwing hatches!"
	if ring.arches >= ring.MAX_ARCHES:
		_message.text = "The third arch closes the stone circle, and a third lanternwing hatches!"


func _on_lightning_struck(tree: SanctuaryTree) -> void:
	_walking_seeds.startle(tree.global_position)
	# Collecting afterglow never takes charge from the tree. An uncollected
	# tree keeps only a few sparks, so an idle garden does not fill with them.
	if waiting_sparks(tree.global_position) < MAX_SPARKS_PER_TREE:
		_pending_rewards.append([ResourcePickup.ResourceType.AFTERGLOW, tree.global_position])
	if not _pine_revealed:
		_pine_revealed = true
		_pending_rewards.append([ResourcePickup.ResourceType.PINE_SAPLING, tree.global_position])
		_message.text = "Lightning stirs a pine sapling among the roots."
		return
	for node in get_children():
		if node is SacredPlant and node.is_mature and node.global_position.distance_to(tree.global_position) <= tree.shade_radius and not _web._crosses_water(tree.global_position, node.global_position):
			_message.text = "Lightning settles in the tree. Its charge flows to your flowers, and something stirs among the roots."
			return
	_message.text = "Lightning settles in the tree. Something stirs among the roots. Flowers in its shade could share the charge."


func waiting_sparks(tree_position: Vector2) -> int:
	var count := _pending_rewards.filter(func(gift: Array) -> bool: return gift[0] == ResourcePickup.ResourceType.AFTERGLOW and gift[1].is_equal_approx(tree_position)).size()
	for node in get_tree().get_nodes_in_group("resource_pickups"):
		if node is ResourcePickup and not node.is_queued_for_deletion() and node.spark_origin != null and node.spark_origin.is_equal_approx(tree_position):
			count += 1
	return count


func _on_pond_encircled(_flowers: Array[SacredPlant]) -> void:
	_pond_life.wake(_web.pond_warmth())
	_message.text = "The pond wakes, reflects %s and sends moisture along its flower links." % _pond_life.sky_name()


func _on_pond_light_changed(warmth: float) -> void:
	var before := _pond_life.sky_name()
	_pond_life.warmth = warmth
	if _pond_life.is_awake and _pond_life.sky_name() != before:
		_message.text = "Your flowers change the sky in the pond. It turns into %s." % _pond_life.sky_name()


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


func _on_seed_fairy_entered_pickup(pickup: ResourcePickup, quiet: bool = false) -> void:
	if pickup.is_queued_for_deletion():
		return
	if not inventory.has_room(pickup.resource_type):
		_message.text = "Your vessel already holds all the afterglow it can. This spark will wait here until you use some."
		return

	var explanation := ""
	match pickup.resource_type:
		ResourcePickup.ResourceType.FLOWER_SEED:
			explanation = "Collected a flower seed."
		ResourcePickup.ResourceType.TREE_SAPLING:
			explanation = "Collected a tree sapling."
		ResourcePickup.ResourceType.MOON_SEED:
			explanation = "Collected a moonbell seed. Its light reaches far, perhaps even around the pond."
		ResourcePickup.ResourceType.TWILIGHT_DEW:
			explanation = "Collected twilight dew. A sleeping tree might like to drink it."
		ResourcePickup.ResourceType.WOODLAND_SEED:
			explanation = "Collected a woodland seed. Select it to grow a woodland flower."
		ResourcePickup.ResourceType.PINE_SAPLING:
			explanation = "Collected a pine sapling. Select Pine to plant it."
		ResourcePickup.ResourceType.AFTERGLOW:
			explanation = "Collected afterglow. The tree keeps its charge; the spark can power a spell."
		_:
			_report_error("Pickup has an unknown resource type.")
			return
	# Each kind is explained once; after that the counters say enough.
	if not quiet and not _explained.has(pickup.resource_type):
		_explained[pickup.resource_type] = true
		_message.text = explanation
	for lifecycle in _lifecycles:
		if lifecycle.woodland_seed == pickup:
			lifecycle.woodland_seed = null
			lifecycle.woodland_progress = 0.0
			lifecycle.plant.woodland_progress = 0.0
			break
	_add_to_inventory(pickup.resource_type)
	pickup.queue_free()
	_update_inventory_display()


func _add_to_inventory(resource_type: int) -> void:
	inventory.set_count(resource_type, inventory.count(resource_type) + 1)


func _on_flower_button_pressed() -> void:
	_selected_resource = ResourcePickup.ResourceType.FLOWER_SEED
	_message.text = "Flower selected. Click the ground near the fairy."
	_update_inventory_display()


func _on_tree_button_pressed() -> void:
	_selected_resource = ResourcePickup.ResourceType.TREE_SAPLING
	_message.text = "Tree selected. Click the ground near the fairy."
	_update_inventory_display()


func _on_moonbell_button_pressed() -> void:
	_selected_resource = ResourcePickup.ResourceType.MOON_SEED
	_message.text = "Moonbell selected. Click the ground near the fairy."
	_update_inventory_display()


func _on_dew_button_pressed() -> void:
	_selected_resource = ResourcePickup.ResourceType.TWILIGHT_DEW
	_message.text = "Twilight dew selected. Click a sleeping tree to wake it, or an altar to leave a gift."
	_update_inventory_display()


func _on_woodland_button_pressed() -> void:
	_selected_resource = ResourcePickup.ResourceType.WOODLAND_SEED
	_message.text = "Woodland seed selected. Click the ground near the fairy."
	_update_inventory_display()


func _on_pine_button_pressed() -> void:
	_selected_resource = ResourcePickup.ResourceType.PINE_SAPLING
	_message.text = "Pine selected. Click the ground near the fairy."
	_update_inventory_display()


func _on_remove_button_pressed() -> void:
	_selected_resource = REMOVE_PLANT
	_remove_asked = null
	_message.text = "Remove selected. Click a nearby plant to return its seed."
	_update_inventory_display()


func _on_observe_button_pressed() -> void:
	_selected_resource = OBSERVE
	_message.text = "Observe selected. Click a flower, tree or pond to see what it is doing."
	_update_inventory_display()


func _on_walk_button_pressed() -> void:
	_selected_resource = WALK_SPELL
	_message.text = "Seed spell selected. Click a nearby grown flower. Starting costs one afterglow; stopping is free."
	_update_inventory_display()


func _update_inventory_display() -> void:
	var flower_seed_count := inventory.count(ResourceType.FLOWER_SEED)
	var tree_sapling_count := inventory.count(ResourceType.TREE_SAPLING)
	var moonbell_seed_count := inventory.count(ResourceType.MOON_SEED)
	var twilight_dew_count := inventory.count(ResourceType.TWILIGHT_DEW)
	var woodland_seed_count := inventory.count(ResourceType.WOODLAND_SEED)
	var pine_sapling_count := inventory.count(ResourceType.PINE_SAPLING)
	var flower_selected := " (selected)" if _selected_resource == ResourcePickup.ResourceType.FLOWER_SEED else ""
	var tree_selected := " (selected)" if _selected_resource == ResourcePickup.ResourceType.TREE_SAPLING else ""
	var moonbell_selected := " (selected)" if _selected_resource == ResourcePickup.ResourceType.MOON_SEED else ""
	_flower_button.text = "Flower: %d%s" % [flower_seed_count, flower_selected]
	_tree_button.text = "Tree: %d%s" % [tree_sapling_count, tree_selected]
	_moonbell_button.text = "Moonbell: %d%s" % [moonbell_seed_count, moonbell_selected]
	var dew_selected := " (selected)" if _selected_resource == ResourcePickup.ResourceType.TWILIGHT_DEW else ""
	_dew_button.text = "Dew: %d%s" % [twilight_dew_count, dew_selected]
	var woodland_selected := " (selected)" if _selected_resource == ResourcePickup.ResourceType.WOODLAND_SEED else ""
	_woodland_button.text = "Woodland: %d%s" % [woodland_seed_count, woodland_selected]
	var pine_selected := " (selected)" if _selected_resource == ResourcePickup.ResourceType.PINE_SAPLING else ""
	_pine_button.text = "Pine: %d%s" % [pine_sapling_count, pine_selected]
	if moonbell_seed_count > 0:
		_moonbell_button.show()
	if twilight_dew_count > 0:
		_dew_button.show()
	if woodland_seed_count > 0:
		_woodland_button.show()
	if pine_sapling_count > 0:
		_pine_button.show()
	_walk_button.text = "Seed spell\nAfterglow %d/%d" % [inventory.count(ResourceType.AFTERGLOW), GardenInventory.AFTERGLOW_CAPACITY]


func _report_error(message: String) -> void:
	push_error(message)
	_message.text = message
