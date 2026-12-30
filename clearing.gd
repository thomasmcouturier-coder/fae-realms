class_name GardenClearing
extends Node2D

const ResourceType = ResourcePickup.ResourceType
const PICKUP_SCENE: PackedScene = preload("res://pickup.tscn")
const GardenCapture := preload("res://garden_capture.gd")
const GardenObserver := preload("res://garden_observer.gd")
const PlantGrowth := preload("res://plant_growth.gd")
const Gardening := preload("res://gardening.gd")
const GardenRewards := preload("res://garden_rewards.gd")
const GardenInterface := preload("res://garden_interface.gd")
const GardenPickups := preload("res://garden_pickups.gd")
const GardenEvents := preload("res://garden_events.gd")
const PICKUP_RADIUS: float = PlantGrowth.PICKUP_RADIUS
const PICKUP_PLACEMENT_ATTEMPTS: int = 16
const REMOVE_PLANT: int = -1
const OBSERVE: int = -2
const SAVE_PATH: String = "user://garden.json"
## Short, because stopping the game from the Godot editor gives no chance to save.
const SAVE_INTERVAL: float = 5.0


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
@onready var _fulgurite_count: Label = $Interface/PlantingPanel/Margin/Contents/Actions/FulguriteCount/Count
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
var _preview := PlantingPreview.new()
const WIDE_REACH_BONUS: float = 60.0
var _pine_revealed: bool = false
## Kinds of pickup already explained in this session.
var _explained: Dictionary = {}
var _selected_resource: int = ResourcePickup.ResourceType.FLOWER_SEED
var _pending_clicks: Array[Array] = []
var _placements: Array[Node2D] = []
var messages := GardenMessages.new(self)
## The only way the rest of the garden learns where the player is.
var focus: PlayerFocus = FairyFocus.new(self)
var _growth := PlantGrowth.new(self)
var _gardening := Gardening.new(self)
var _rewards := GardenRewards.new(self)
var _interface := GardenInterface.new(self)
var _pickups := GardenPickups.new(self)
var _events := GardenEvents.new(self)
var _lifecycles: Array[PlantGrowth.Lifecycle]:
	get:
		return _growth.lifecycles
## Each entry holds the kind of gift and where it should appear.
var _pending_rewards: Array[Array] = []
var _rng := RandomNumberGenerator.new()
var _is_saving: bool = false
var _save_left: float = SAVE_INTERVAL
var _save_path: String = SAVE_PATH


func _init() -> void:
	child_entered_tree.connect(_on_child_entered_tree)
	child_exiting_tree.connect(_on_child_exiting_tree)


## Trees are told about the player while they are children of this clearing.
func _on_child_entered_tree(node: Node) -> void:
	if node is SanctuaryTree:
		node.focus = focus


func _on_child_exiting_tree(node: Node) -> void:
	if node is SanctuaryTree:
		node.focus = null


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
	_events.connect_signals()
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
			messages.say("Your saved garden could not be read, so a fresh one begins. The old file is kept.")
		elif restore_garden(garden):
			if GardenSave.primary_is_valid(_save_path):
				messages.say("Welcome back. Your garden waited for you.")
			else:
				messages.say("Your garden opened from its backup. Recent changes may be missing; the old file is kept.")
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
			messages.keep_visible()
			_pending_clicks.append([world_position, _selected_resource])


func _process(delta: float) -> void:
	messages.advance(delta)
	_hint_left -= delta
	if _hint_left <= 0.0:
		_hint_left = 0.5
		_ending.record(_web.grown_flowers())
		_hint.text = NextHint.text(self)
		_hint.visible = not _hint.text.is_empty()


func _physics_process(delta: float) -> void:
	_advance_lifecycles(delta)
	_rewards.give_sigil_rewards()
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
	_rewards.use_dew(target_position)


func _try_plant(target_position: Vector2, resource_type: int) -> void:
	if not focus.is_valid() or not is_instance_valid(pond):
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
	messages.say(GardenObserver.describe(self, target_position))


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
	return _pickups.create(resource_type)


func _try_spawn_pickup(resource_type: int, center: Vector2, distance: float) -> ResourcePickup:
	return _pickups.spawn(resource_type, center, distance)


func _on_thread_formed(flower: SacredPlant) -> void:
	_events.thread_formed(flower)


func _on_storm_started() -> void:
	_events.storm_started()


func _on_lightning_struck(tree: SanctuaryTree) -> void:
	_events.lightning_struck(tree)


func _on_pond_encircled(_flowers: Array[SacredPlant]) -> void:
	_events.pond_encircled()


## The first ring of flowers around the pond teaches every flower seed to walk home.
func _wake_walking_seeds() -> void:
	_events.wake_walking_seeds()


func widen_reach() -> void:
	if not reach_widened:
		reach_widened = true
		planting_reach += WIDE_REACH_BONUS


func _on_pond_light_changed(warmth: float) -> void:
	_events.pond_light_changed(warmth)


func _pickup_position_is_clear(drop_position: Vector2, radius: float) -> bool:
	return _pickups.position_is_clear(drop_position, radius)


func _is_clear(target_position: Vector2, radius: float, block_player: bool) -> bool:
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
	if not block_player:
		query.exclude = focus.excluded_bodies()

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
	_pickups.collect(pickup, quiet)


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
	_interface.toggle_resource(resource_type, message)


func _on_remove_button_pressed() -> void:
	_interface.select_remove()


func _on_observe_button_pressed() -> void:
	_interface.select_observe()


func _update_inventory_display() -> void:
	_interface.update_inventory()


func _report_error(message: String) -> void:
	push_error(message)
	messages.say(message)
