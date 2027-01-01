class_name PondBank
extends Node2D
## Garden space is local to this scene, even when several banks share a viewport.

const BOUNDS := Rect2(0, 0, 1152, 648)
const RED := Vector2(500, 222)
const BROADLEAF := Vector2(392, 290)
const STARTER_SITE := Vector2(108, 480)

@export var weather_seed := GardenModel.DEFAULT_WEATHER_SEED
# Optional sky inputs. The bank still supplies light for growth and weaving.
@export var night_phase := false
@export var cool_mist := false

var ground: GardenGround
var model: GardenModel
var fauna: FaunaView
var clock: GardenClock

@onready var carpet: GroundCarpet = $Carpet
@onready var _wind: ShaderMaterial = $Undergrowth.material
@onready var flora: FloraRenderer = $FloraRenderer
@onready var water: BankWater = $Water
@onready var interaction: BankInteraction = $GardenInput
@onready var guide: FieldGuide = $FieldGuide
@onready var _feedback: BankFeedback = $PointerFeedback
@onready var _preview: BankPreview = $PlantingPreview
var _visual_time := 0.0


func _ready() -> void:
	fauna = FaunaView.new()
	add_child(fauna)
	interaction.fauna = fauna
	var boundary := water.transform * water.polygon
	# The two woodland margins can shelter a needle bed. A dry connection
	# to a live circuit is needed for ghost-pipes, even beneath a pine.
	var margins := PackedVector2Array([Vector2(132, 214), Vector2(1008, 259)])
	var floor_edge := PackedVector2Array([
		Vector2(122, 330), Vector2(188, 224), Vector2(330, 164), Vector2(475, 106),
		Vector2(690, 105), Vector2(867, 184), Vector2(984, 283), Vector2(1024, 412),
		Vector2(875, 525), Vector2(660, 556), Vector2(384, 510), Vector2(199, 436),
	])
	ground = GardenGround.new(BOUNDS, boundary, margins, floor_edge)
	var garden := _initial_garden()
	if garden == null:
		set_process(false)
		push_error("Could not establish the pond bank starters.")
		return
	# Paint the fixed shoreline once on either side of the live water.
	$Ground/Canvas/Paint.set_shore(boundary)
	$Reeds/Canvas/Paint.set_shore(boundary)
	interaction.planted.connect(_feedback.settle)
	interaction.walk_preview_changed.connect(_feedback.show_walk)
	_install(garden)


func _initial_garden() -> GardenModel:
	var garden := GardenModel.new(ground, true, weather_seed)
	return garden if _register_starters(garden) else null


func _install(garden: GardenModel) -> void:
	model = garden
	clock = GardenClock.new(model)
	interaction.bind(model, ground, flora, guide)
	model.action_resolved.connect(_on_action)
	model.sublimated.connect(_on_sublimation)
	_sync(true)


func _register_starters(garden: GardenModel) -> bool:
	var neutral := TraitVector.new(0, 0, 0, 0)
	return (
		garden.add_starter_root()
		and garden.add_plant("flower", "red", neutral, 0, 22, RED)
		and garden.add_plant("tree", "broadleaf", neutral, 0, 33, BROADLEAF)
		and garden.add_source("seed", "flower", "red", neutral, 0, 44)
		and garden.add_source("sapling", "tree", "broadleaf", neutral, 0, 55)
	)


func _on_sublimation(id: String, shore: Vector2) -> void:
	water.receive_seed(shore, _visual_time + GardenModel.STEP_SECONDS - clock.pending_seconds())
	if interaction.selected_id == id:
		interaction.seed_returned()


func _on_action(result: GardenModel.ActionResult) -> void:
	if result.accepted:
		_sync(true)


func _sync(snap: bool, from_step := false) -> void:
	var plants: Array[GardenModel.Plant] = []
	var sources: Array[GardenModel.Source] = []
	var walkers: Dictionary[String, WalkerState] = {}
	for id in model.plant_ids():
		var plant := model.plant_by_id(id)
		plants.append(plant)
	# A cluster keeps the seed ID. Capture its last visible anchor before removing the walker.
	for id in model.cluster_ids():
		if flora.has_cluster(id):
			var age := model.cluster_growth(id)
			flora.sync_growth(id, age, snap)
			carpet.grow(id, age)
			continue
		var cluster := model.cluster_by_id(id)
		if from_step and flora.source_anchor(id).is_finite():
			# Draining a hitch can publish an entire season of old roots in one frame.
			var age := clock.pending_seconds() + cluster.growth_steps * GardenModel.STEP_SECONDS
			if age < BankFeedback.TRAIL_SECONDS:
				_feedback.settle(flora.source_anchor(id), cluster.position, _visual_time - age)
		var layer: Node2D = $Undergrowth
		if Botany.is_pad(cluster.kind):
			layer = water.pads
		elif cluster.kind == Botany.IRIS:
			water.reflect_iris(ground.nearest_water(cluster.position))
		flora.add_cluster(carpet, layer, cluster, ground)
	carpet.flush()
	for id in model.source_ids():
		var source := model.source_by_id(id)
		sources.append(source)
		if model.is_walker(source.owner_id):
			walkers[source.owner_id] = model.walker_by_id(source.owner_id)
	var contacts := model.shore_contacts()
	flora.seed_margin = model.sanctuary.margin(model) if model._sources.has(GardenSanctuary.MATERIAL) else Vector2.INF
	var rose := model.cluster_by_id(GardenSanctuary.MATERIAL)
	fauna.sync(model.sanctuary, rose.position if rose != null else Vector2.ZERO, ground)
	water.kiara.bind(fauna.resident_id, fauna.position)
	flora.sync(plants, sources, ground, STARTER_SITE, snap, BOUNDS, contacts, walkers)
	water.sync(plants, sources, contacts, flora.projections(), model.nacreous_clouds_active)
	_feedback.sync_links(model, snap)
	interaction.sync()
	_present()


func _present() -> void:
	_wind.set_shader_parameter(&"wind_time", _visual_time)
	flora.present(_visual_time, clock.step_fraction())
	fauna.present(_visual_time)
	interaction.present(_visual_time)
	_feedback.show_triangle(interaction.planting_triangle)
	var point := interaction.pointer
	var on_water := point.is_finite() and ground.nearest_water(point) == point
	water.present(_visual_time, point if on_water else Vector2.INF)
	_feedback.present(_visual_time, clock.step_fraction(), point, point.is_finite() and not on_water and interaction.hovered.is_empty(),
		interaction.relay_root, interaction.relay_targets)
	_preview.present(interaction)


func _process(delta: float) -> void:
	# Publish the frame endpoint first so a ripple can be backdated through catch-up.
	var before := _visual_time
	_visual_time += delta
	var result := clock.advance(delta, night_phase, cool_mist)
	if result != GardenClock.Result.OK:
		_visual_time = before
	if clock.committed_steps > 0:
		# Skip intermediate pictures after a hitch. Reset both interpolation endpoints
		# to avoid blending across a skipped step or rewinding on the next frame.
		_sync(clock.committed_steps > 1 or clock.has_backlog(), true)
	elif result == GardenClock.Result.OK:
		_present()
	match result:
		GardenClock.Result.INVALID_DELTA:
			push_error("Rejected invalid pond bank delta: %s" % delta)
		GardenClock.Result.STEP_REFUSED:
			set_process(false)
			push_error("Pond bank simulation stopped with an uncommitted step.")
