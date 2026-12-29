class_name GardenClearing
extends Node2D

const ResourceType = ResourcePickup.ResourceType
const PICKUP_SCENE: PackedScene = preload("res://pickup.tscn")
const GardenCapture := preload("res://garden_capture.gd")
const GardenObserver := preload("res://garden_observer.gd")
const WingPattern := preload("res://wing_pattern.gd")
const PlantGrowth := preload("res://plant_growth.gd")
const Gardening := preload("res://gardening.gd")
const PICKUP_RADIUS: float = PlantGrowth.PICKUP_RADIUS
const PICKUP_PLACEMENT_ATTEMPTS: int = 16
const REMOVE_PLANT: int = -1
const OBSERVE: int = -2
const SAVE_PATH: String = "user://garden.json"
## Short, because stopping the game from the Godot editor gives no chance to save.
const SAVE_INTERVAL: float = 5.0
const MESSAGE_TIME: float = 8.0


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
@onready var _weather: Weather = $Weather
@onready var _message: Label = $Interface/PlantingPanel/Margin/Contents/Message
@onready var _new_garden_button: Button = $Interface/NewGardenButton
@onready var _new_garden_dialog: ConfirmationDialog = $Interface/NewGardenDialog
@onready var _walking_seeds: WalkingSeeds = $WalkingSeeds
@onready var _lanternwings: Node2D = $Lanternwings
@onready var _seed_store: Node2D = $SeedStore
@onready var _hint: Label = $Interface/PlantingPanel/Margin/Contents/Hint

const NextHint := preload("res://next_hint.gd")
const Ending := preload("res://ending.gd")
## Seconds between the hatching and the closing moment, so that it can be watched.
const ENDING_DELAY: float = 11.0
var _ending := Ending.new()
var _hint_left: float = 0.0

var inventory := GardenInventory.new()
## Once earned, ripe flower seeds get up and walk by themselves.
var seeds_walk: bool = false
var reach_widened: bool = false
const PlantingPreview := preload("res://planting_preview.gd")
const ReachRipple := preload("res://reach_ripple.gd")
var _preview := PlantingPreview.new()
const WIDE_REACH_BONUS: float = 60.0
var _pine_revealed: bool = false
## Kinds of pickup already explained in this session.
var _explained: Dictionary = {}
var _shown_message: String = ""
var _message_left: float = 0.0
var _selected_resource: int = ResourcePickup.ResourceType.FLOWER_SEED
var _pending_clicks: Array[Array] = []
var _placements: Array[Node2D] = []
var _growth := PlantGrowth.new(self)
var _gardening := Gardening.new(self)
var _lifecycles: Array[PlantGrowth.Lifecycle]:
	get:
		return _growth.lifecycles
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
	_preview.clearing = self
	add_child(_preview)
	_ending.clearing = self
	add_child(_ending)
	var book := Button.new()
	book.text = "Book"
	book.custom_minimum_size = Vector2(90, 48)
	book.pressed.connect(_ending.show_book)
	$Interface/PlantingPanel/Margin/Contents/Actions.add_child(book)
	_lanternwings.storm_hatched.connect(func() -> void: get_tree().create_timer(ENDING_DELAY).timeout.connect(_ending.show_moment))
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
	_lanternwings.storm_hatched.connect(func() -> void: _message.text = "The storm wakes the cocoon, and a very small storm climbs out of it!")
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
	if _ending._picking != null:
		return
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
	_hint_left -= delta
	if _hint_left <= 0.0:
		_hint_left = 0.5
		_ending.record(_web.grown_flowers())
		_hint.text = NextHint.text(self)
		_hint.visible = not _hint.text.is_empty()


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
		if not reach_widened:
			widen_reach()
			var ripple := ReachRipple.new()
			ripple.fairy = fairy
			ripple.reach = planting_reach
			add_child(ripple)
			_message.text = "The tree wakes and listens for a storm. Its roots carry your magic farther now."
		_update_inventory_display()


func _try_plant(target_position: Vector2, resource_type: int) -> void:
	if not is_instance_valid(fairy) or not is_instance_valid(pond):
		_report_error("Assign the Fairy and Pond in the Clearing Inspector.")
		return
	match resource_type:
		REMOVE_PLANT:
			_try_remove_plant(target_position)
		OBSERVE:
			_observe(target_position)
		ResourceType.TWILIGHT_DEW:
			_try_use_dew(target_position)
		_:
			_gardening.plant(target_position, resource_type)


func _observe(target_position: Vector2) -> void:
	_message.text = GardenObserver.describe(self, target_position)


func _try_remove_plant(target_position: Vector2) -> void:
	_gardening.remove(target_position)


func _register_plant(plant: Node2D, resource_type: int, growing: bool) -> void:
	_growth.register(plant, resource_type, growing)


func _advance_lifecycles(delta: float) -> void:
	_growth.advance(delta)


func _advance_woodland_seed(lifecycle: PlantGrowth.Lifecycle, delta: float) -> void:
	_growth.advance_woodland_seed(lifecycle, delta)


func _ripen_seed(lifecycle: PlantGrowth.Lifecycle, is_special: bool = false) -> void:
	_growth.ripen(lifecycle, is_special)


func _on_walking_seed_delivered(pickup: ResourcePickup) -> void:
	_on_seed_fairy_entered_pickup(pickup, true)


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
	var raises_arch: bool = ring.arches < ring.MAX_ARCHES
	var gift_number: int = ring.arches if raises_arch else randi_range(ring.MAX_ARCHES, 1000000)
	var wings: Array = WingPattern.numbers(ring.flower.seed_type, links, seeds, gift_number)
	_lanternwings.add_moth(ring.global_position + Vector2(0, -20), ring.global_position, wings)
	if raises_arch:
		ring.arches += 1
		_message.text = "The third arch closes the stone circle, and a lanternwing hatches!" if ring.arches == ring.MAX_ARCHES else "The sky takes your gift. A stone arch rises, and a lanternwing hatches!"
	else:
		_message.text = "The sky takes your gift, and another lanternwing hatches!"


func _on_lightning_struck(tree: SanctuaryTree) -> void:
	_walking_seeds.startle(tree.global_position)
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


func _on_pond_encircled(_flowers: Array[SacredPlant]) -> void:
	_pond_life.wake(_web.pond_warmth())
	_message.text = "The pond wakes, reflects %s and sends moisture along its flower links." % _pond_life.sky_name()
	if not seeds_walk:
		_wake_walking_seeds()
		_message.text = "The pond wakes, and all around the garden your flower seeds grow little legs!"


## The first ring of flowers around the pond teaches every flower seed to walk home.
func _wake_walking_seeds() -> void:
	seeds_walk = true
	for lifecycle in _lifecycles:
		for pickup: ResourcePickup in lifecycle.drops:
			if lifecycle.plant is SacredPlant and is_instance_valid(pickup) and not pickup.is_queued_for_deletion() and not pickup.walking and pickup.get_parent() == self:
				_walking_seeds.start(pickup)


func widen_reach() -> void:
	if not reach_widened:
		reach_widened = true
		planting_reach += WIDE_REACH_BONUS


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
	# A store that is already full lets further walking seeds slip away.
	if not quiet or inventory.count(pickup.resource_type) < PlantGrowth.SEED_PLENTY:
		_add_to_inventory(pickup.resource_type)
	pickup.queue_free()
	_update_inventory_display()


func _add_to_inventory(resource_type: int) -> void:
	inventory.set_count(resource_type, inventory.count(resource_type) + 1)


func _on_flower_button_pressed() -> void:
	_toggle_resource_selection(ResourcePickup.ResourceType.FLOWER_SEED, "Flower selected. Click the ground near the fairy.")


func _on_tree_button_pressed() -> void:
	_toggle_resource_selection(ResourcePickup.ResourceType.TREE_SAPLING, "Tree selected. Click the ground near the fairy.")


func _on_moonbell_button_pressed() -> void:
	_toggle_resource_selection(ResourcePickup.ResourceType.MOON_SEED, "Moonbell selected. Click the ground near the fairy.")


func _on_dew_button_pressed() -> void:
	_toggle_resource_selection(ResourcePickup.ResourceType.TWILIGHT_DEW, "Twilight dew selected. Click a sleeping tree to wake it, or an altar to leave a gift.")


func _on_woodland_button_pressed() -> void:
	_toggle_resource_selection(ResourcePickup.ResourceType.WOODLAND_SEED, "Woodland seed selected. Click the ground near the fairy.")


func _on_pine_button_pressed() -> void:
	_toggle_resource_selection(ResourcePickup.ResourceType.PINE_SAPLING, "Pine selected. Click the ground near the fairy.")


func _toggle_resource_selection(resource_type: int, message: String) -> void:
	if _selected_resource == resource_type:
		_on_observe_button_pressed()
		return
	_selected_resource = resource_type
	_message.text = message
	_update_inventory_display()


func _on_remove_button_pressed() -> void:
	_selected_resource = REMOVE_PLANT
	_gardening.remove_asked = null
	$Interface/PlantingPanel/Margin/Contents/Actions/RemoveButton.set_pressed_no_signal(true)
	_message.text = "Remove selected. Click a nearby plant to return its seed, or a flying creature to let it go."
	_update_inventory_display()


func _on_observe_button_pressed() -> void:
	_selected_resource = OBSERVE
	$Interface/PlantingPanel/Margin/Contents/Actions/ObserveButton.set_pressed_no_signal(true)
	_message.text = "Observe selected. Click a flower, tree or pond to see what it is doing."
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


func _report_error(message: String) -> void:
	push_error(message)
	_message.text = message
