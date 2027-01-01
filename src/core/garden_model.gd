class_name GardenModel
extends RefCounted
## Physical materials for one clearing. Planting and weaving both preserve the seed ID.

signal action_resolved(result: ActionResult)
signal sublimated(seed_id: String, shore: Vector2)

const MAX_VARIATION_SEED := 0xffffffff
const STATIONARY_CAPACITY := CircuitSolver.CAPACITY
const STEP_SECONDS := 0.25
const STARTER_ROOT := "starter_root"
const GENERATED_PREFIX := "grown/"
# Godot parses JSON numbers as doubles. Leave room for the next counter value.
const MAX_COUNTER := 9007199254740991

const CLOUDS := "nacreous_clouds"
const DEFAULT_WEATHER_SEED := 55
const CYCLE_STEPS := 960
const DUSK_STEPS := 128
const RESONANT_CHARGE := 0.75
var _weather_seed: int
var _weather_tick := 0
var _nacreous := false
var nacreous_clouds_active: bool:
	get: return _nacreous

var chronicle: GardenChronicle
var sanctuary := GardenSanctuary.new()
var harmony: AudioHarmonyState:
	get: return AudioHarmonyState.new(sanctuary)
var _ground: GardenGround
var _undergrowth: Dictionary[String, Cluster] = {}
var _patches := Botany.GroundIndex.new()
var _closed_sites: Dictionary[String, bool] = {}  # No reachable patch from this root.
var _graph: CircuitGraph
var _flow := PackedFloat64Array()  # Signed, in graph order. Only used by the bank view.
var _navigation: WalkerNavigation
var _automatic_departures: bool
var _walkers: Dictionary[String, WalkerState] = {}
var _owners: Dictionary[String, RefCounted] = {}
var _sources: Dictionary[String, Source] = {}
var _plants: Dictionary[String, Plant] = {}
var _discoveries: Dictionary[String, bool] = {}
var _next_planting_order := 0
var _next_material_id := 0
var _recovery: Dictionary[String, int] = {}


# Unlike a manually registered owner, this token retires when its seed leaves.
class AutomaticWalker:
	pass


class PhysicalMaterial:
	var id: String
	var kind: String
	var traits: TraitVector
	var charge: float
	var variation_seed: int

	func _init(material_id: String, species: String, history: TraitVector, stored: float, variation: int) -> void:
		id = material_id
		kind = species
		traits = history.copy()
		charge = stored
		variation_seed = variation


class Source extends PhysicalMaterial:
	var owner_id: String
	# A preview can hold this identity without getting a mutable material record.
	var ownership := RefCounted.new()

	func with_owner(next_owner_id: String) -> Source:
		var next := Source.new(id, kind, traits, charge, variation_seed)
		next.owner_id = next_owner_id
		return next


## A terminal material. It keeps the seed's history but has no ordinary place or circuit node.
class Cluster extends PhysicalMaterial:
	var position: Vector2
	var zone: String
	var growth_steps := 0
	var accent := false
	# Derived in weave order, including on reload. An offshoot keeps the
	# incoming seed's own age, traits, charge and inspectable identity.
	var host_id := ""
	var shared_root := false
	var wash_only := false

	# A null context denotes a pre-weighting v2 patch.
	var spawn: SpawnContext
	var revision := 0
	var matrix_kind := ""
	var discovery_count := 0
	var water_anchor := Vector2.INF

	func copy() -> Cluster:
		var result := Cluster.new(id, kind, traits, charge, variation_seed)
		result.position = position
		result.zone = zone
		result.growth_steps = growth_steps
		result.accent = accent
		result.host_id = host_id
		result.shared_root = shared_root
		result.wash_only = wash_only
		result.spawn = spawn
		result.revision = revision
		result.matrix_kind = matrix_kind
		result.discovery_count = discovery_count
		result.water_anchor = water_anchor
		return result


class Plant extends PhysicalMaterial:
	var vine_light := 0.0  # Normalized connected age, retained in the v2 progress field.
	var vine_kind := ""
	var variegated_slot := -1

	var berry_revision := Botany.MATRIX_REVISION
	var berry_trial: SpawnContext
	var berry_origin := Vector2.INF
	var has_berries := false
	var vine_steps: int:
		get:
			return floori(vine_light * Botany.VINE_STAGES)
	var position: Vector2
	var planting_order: int
	var lifecycle := PlantLifecycle.new()
	var awake := false
	var condensation := 0.0

	# A young vine starts on one side of the trunk. The opposite shoot
	# joins at the second stage. Slot numbers never change with the view.
	func ivy_slots() -> Array[int]:
		if kind != "broadleaf" or not awake or vine_kind != "climbing_ivy" or vine_steps == 0:
			return []
		if vine_steps == 1:
			return [(variation_seed >> 2) & 1]
		return [0, 1]

	func is_variegated(stalk_slot: int) -> bool:
		return stalk_slot == variegated_slot and stalk_slot in ivy_slots()

	func can_bear(seed_kind: String) -> bool:
		return lifecycle.is_mature() and (seed_kind == kind or (kind == "red" and seed_kind == "moonbell"))

	func copy() -> Plant:
		var plant := Plant.new(id, kind, traits, charge, variation_seed)
		plant.position = position
		plant.planting_order = planting_order
		plant.lifecycle = lifecycle.copy()
		plant.awake = awake
		plant.vine_light = vine_light
		plant.vine_kind = vine_kind
		plant.variegated_slot = variegated_slot
		plant.berry_revision = berry_revision
		plant.berry_trial = berry_trial
		plant.berry_origin = berry_origin
		plant.has_berries = has_berries
		plant.condensation = condensation
		return plant


class Action:
	var source_id: String
	var _ownership: RefCounted

	func _init(id: String, source: Source) -> void:
		source_id = id
		if source != null:
			_ownership = source.ownership


class Transfer extends Action:
	var target_id: String
	var _target: RefCounted


class Awakening extends Transfer:
	pass


class Placement extends Action:
	var position: Vector2


class Planting extends Placement:
	pass


class Transplant extends Placement:
	pass


class Compost extends Action:
	var attachments: Dictionary[String, RefCounted] = {}
	var loses_vine := false
	var loses_berries := false
	var confirmed := false


class ActionResult:
	var accepted: bool
	var reason: StringName
	var changed_ids: Array[String] = []
	var dissipates := false

	func _init(rejection: StringName = &"") -> void:
		accepted = rejection.is_empty()
		reason = rejection


func _init(ground: GardenGround = null, automatic_departures := true, weather_seed := DEFAULT_WEATHER_SEED) -> void:
	_weather_seed = weather_seed & MAX_VARIATION_SEED
	_ground = ground
	_automatic_departures = automatic_departures


func add_owner(id: String) -> bool:
	if not _available_id(id) or id.begins_with(GENERATED_PREFIX):
		return false
	_owners[id] = RefCounted.new()
	return true


func add_walker(id: String) -> bool:
	if not add_owner(id):
		return false
	_walkers[id] = null
	return true


func is_walker(id: String) -> bool:
	return _walkers.has(id)


func walker_by_id(id: String) -> WalkerState:
	var state: WalkerState = _walkers.get(id)
	return state.copy() if state != null else null


## Physical seed ID, independent of its current owner. No intent is installed.
func preview_walk(source_id: String) -> WalkPreview:
	var source: Source = _sources.get(source_id)
	if source == null or _ground == null:
		return null
	var walker: WalkerState = _walkers.get(source.owner_id)
	if walker == null and (not _automatic_departures or not _departure_refusal(source).is_empty()):
		return null
	return GardenStep.new().preview_walk(self, source, walker)


func add_starter_root(pines := false) -> bool:
	if _owners.has(STARTER_ROOT):
		return false
	_owners[STARTER_ROOT] = RefCounted.new()
	_recovery = {"red": 0, "broadleaf": 0}
	if pines:
		_recovery["pine"] = 0
	return true


func remove_owner(id: String) -> bool:
	if _plants.has(id) or id == STARTER_ROOT:
		return false
	for key in _sources:
		if _sources[key].owner_id == id:
			return false
	_walkers.erase(id)
	return _owners.erase(id)


func add_source(id: String, owner_id: String, kind: String, traits: TraitVector,
		charge: float, variation_seed: int) -> bool:
	if kind in [GardenSanctuary.SEED, Botany.ROSE] or owner_id == GardenSanctuary.OWNER:
		return false
	if id.begins_with(GENERATED_PREFIX) or owner_id == STARTER_ROOT or is_walker(owner_id):
		return false
	if not _owners.has(owner_id) or not _valid_material(id, kind, traits, charge, variation_seed):
		return false
	if _recovery.has(kind) and _holds(STARTER_ROOT, kind):
		return false
	var parent: Plant = _plants.get(owner_id)
	if kind == "dew" and not _can_hold_dew(owner_id):
		return false
	if parent != null and GardenGround.radius(kind) > 0.0:
		if not parent.can_bear(kind):
			return false
		if parent.kind == kind:
			if not parent.lifecycle.ordinary_source_id.is_empty() or parent.lifecycle.renewal_steps != 0:
				return false
			parent.lifecycle.ordinary_source_id = id
		elif _holds(owner_id, kind):
			return false
	_store_source(Source.new(id, kind, traits, charge, variation_seed), owner_id)
	return true


func _store_source(source: Source, owner_id: String) -> void:
	source.owner_id = owner_id
	_sources[source.id] = source
	_reset_recovery(source.kind)


func _holds(owner_id: String, kind: String) -> bool:
	for id in _sources:
		var source := _sources[id]
		if source.owner_id == owner_id and source.kind == kind:
			return true
	return false


func _can_hold_dew(owner_id: String) -> bool:
	var plant: Plant = _plants.get(owner_id)
	# A sprout can own transferred dew. Only a mature shore flower can produce it.
	return plant == null or (plant.condensation == 0.0 and not _holds(owner_id, "dew"))


## Register an established plant. Planting through apply() starts at zero growth.
func add_plant(id: String, kind: String, traits: TraitVector, charge: float,
		variation_seed: int, spot: Vector2, awake: bool = false) -> bool:
	if awake and kind != "broadleaf":
		return false
	if _recovery.has(kind) and _holds(STARTER_ROOT, kind):
		return false
	if id.begins_with(GENERATED_PREFIX) or not _valid_material(id, kind, traits, charge, variation_seed):
		return false
	if not _planting_refusal(kind, charge, spot).is_empty():
		return false
	var plant := Plant.new(id, kind, traits, charge, variation_seed)
	plant.awake = awake
	plant.lifecycle.growth_steps = PlantLifecycle.MATURITY_STEPS
	_root(plant, spot)
	return true


func _root(plant: Plant, spot: Vector2) -> void:
	plant.position = spot
	plant.planting_order = _next_planting_order
	_next_planting_order += 1
	_reset_recovery(plant.kind)
	_plants[plant.id] = plant
	_owners[plant.id] = RefCounted.new()
	_graph = null
	if plant.kind in ["broadleaf", "pine"]:
		_refresh_walkers(plant)


func _available_id(id: String) -> bool:
	return (id not in [STARTER_ROOT, GardenSanctuary.OWNER, GardenSanctuary.MATERIAL, GardenSanctuary.KIARA]
		and not id.strip_edges().is_empty() and not _owners.has(id)
		and not _sources.has(id) and not _undergrowth.has(id))


func _valid_material(id: String, kind: String, traits: TraitVector, charge: float, variation_seed: int) -> bool:
	return (
		_available_id(id) and not kind.strip_edges().is_empty()
		and traits != null and traits.is_valid() and _valid_charge(charge)
		and variation_seed >= 0 and variation_seed <= MAX_VARIATION_SEED
	)


func _valid_charge(charge: float) -> bool:
	return is_finite(charge) and charge >= 0.0


func _valid_source_charge(owner_id: String, charge: float) -> bool:
	if owner_id == STARTER_ROOT:
		return charge == 0.0
	return _valid_charge(charge) and (not is_walker(owner_id) or charge <= WalkerState.CAPACITY)


func set_source_charge(id: String, charge: float) -> bool:
	var source: Source = _sources.get(id)
	if source == null or source.kind == GardenSanctuary.SEED or not _valid_source_charge(source.owner_id, charge):
		return false
	var lost_charge := charge < source.charge
	source.charge = charge
	var walker: WalkerState = _walkers.get(source.owner_id)
	if walker != null and lost_charge:
		walker.rest_steps = 0
		walker.pulse_steps = 0
		walker.dormant_steps = 0
		if walker.activity == WalkerState.Activity.WEAVING:
			walker.strand()
	return true


func source_by_id(id: String) -> Source:
	var source: Source = _sources.get(id)
	return source.with_owner(source.owner_id) if source != null else null


func cluster_by_id(id: String) -> Cluster:
	return _undergrowth[id].copy() if _undergrowth.has(id) else null


func cluster_growth(id: String) -> int:
	return _undergrowth[id].growth_steps


func cluster_ids() -> Array[String]:
	return _undergrowth.keys()


func plant_by_id(id: String) -> Plant:
	var plant: Plant = _plants.get(id)
	return plant.copy() if plant != null else null


func owner_ids() -> Array[String]:
	return _owners.keys()


func source_ids() -> Array[String]:
	return _sources.keys()


func plant_ids() -> Array[String]:
	return _plants.keys()


func discover(kind: String, spot := Vector2.INF) -> bool:
	if kind.strip_edges().is_empty() or knows(kind):
		return false
	_discoveries[kind] = true
	if chronicle != null:
		chronicle.discovery(kind, spot)
	return true


func knows(kind: String) -> bool:
	return _discoveries.has(kind)


func discoveries() -> Array[String]:
	return _discoveries.keys()


func plan_transfer(source_id: String, target_id: String) -> Transfer:
	var action := Transfer.new(source_id, _sources.get(source_id))
	action.target_id = target_id
	action._target = _owners.get(target_id)
	return action


func plan_planting(source_id: String, position: Vector2) -> Planting:
	var action := Planting.new(source_id, _sources.get(source_id))
	action.position = position
	return action


func plan_awakening(bead_id: String, target_id := "") -> Awakening:
	var action := Awakening.new(bead_id, _sources.get(bead_id))
	aim_awakening(action, target_id)
	return action


## Only the destination changes as the pointer moves. Never reacquire the bead.
func aim_awakening(action: Awakening, target_id: String) -> void:
	if action.target_id != target_id:
		action.target_id = target_id
		action._target = _owners.get(target_id)


## Eligible neighbours only. No hypothetical site enters the live graph.
func preview_relay(action: Awakening) -> PackedVector2Array:
	var points := PackedVector2Array()
	if preview(action).accepted:
		var root := _plants[action.target_id].position
		for site in _circuit().sites:
			if CircuitGraph.root_can_link(_ground, root, site.position):
				points.append(site.position)
	return points


func plan_transplant(id: String, position: Vector2) -> Transplant:
	var action := Transplant.new(id, null)
	action._ownership = _owners.get(id)
	action.position = position
	return action


func plan_compost(id: String) -> Compost:
	var action := Compost.new(id, null)
	action._ownership = _owners.get(id)
	action.attachments = _attachments(id)
	action.loses_vine = _plants.has(id) and _plants[id].vine_steps > 0
	action.loses_berries = _plants.has(id) and _plants[id].has_berries
	return action


func _attachments(owner: String) -> Dictionary[String, RefCounted]:
	var attached: Dictionary[String, RefCounted] = {}
	for id in _sources:
		if _sources[id].owner_id == owner:
			attached[id] = _sources[id].ownership
	return attached


func preview(action: Action) -> ActionResult:
	if action == null or action._ownership == null:
		return ActionResult.new(&"source_unavailable")
	if action is Transplant or action is Compost:
		return _preview_edit(action)
	var source: Source = _sources.get(action.source_id)
	if source == null or source.ownership != action._ownership:
		return ActionResult.new(&"source_unavailable")
	if source.kind == GardenSanctuary.SEED:
		if not action is Planting:
			return ActionResult.new(&"invalid_attachment")
		return ActionResult.new(sanctuary.refusal(self, action.position))
	if action is Planting:
		if source.kind == "pine":
			return ActionResult.new(&"not_plantable")
		return ActionResult.new(_planting_refusal(source.kind, source.charge, action.position))
	if action is Transfer:
		if action._target == null or _owners.get(action.target_id) != action._target:
			return ActionResult.new(&"target_unavailable")
		if source.owner_id == action.target_id:
			return ActionResult.new(&"already_owned")
		if action is Awakening:
			var tree: Plant = _plants.get(action.target_id)
			if source.kind != "dew" or tree == null or tree.kind != "broadleaf":
				return ActionResult.new(&"cannot_awaken")
			if tree.awake or not tree.lifecycle.is_mature():
				return ActionResult.new(&"cannot_awaken")
			return ActionResult.new()
		return ActionResult.new(_transfer_refusal(source, action.target_id))
	return ActionResult.new(&"unknown_action")


func _preview_edit(action: Action) -> ActionResult:
	var plant: Plant = _plants.get(action.source_id)
	if plant == null or _owners[plant.id] != action._ownership:
		return ActionResult.new(&"source_unavailable")
	if action is Compost:
		if action.attachments != _attachments(plant.id) or action.loses_vine != (plant.vine_steps > 0) \
				or action.loses_berries != plant.has_berries:
			return ActionResult.new(&"losses_changed")
		return ActionResult.new() if action.confirmed else ActionResult.new(&"confirmation_required")
	var move := action as Transplant
	var radius := GardenGround.radius(plant.kind)
	var result := ActionResult.new(_placement_refusal(move.position, radius, plant.id))
	if result.accepted and plant.condensation > 0:
		result.dissipates = not CircuitGraph.contact_at(_ground, move.position, radius).is_finite()
	return result


func _transfer_refusal(source: Source, target: String) -> StringName:
	if target == GardenSanctuary.OWNER:
		return &"invalid_attachment"
	if target == STARTER_ROOT or source.owner_id == STARTER_ROOT:
		return &"starter_attached"
	if source.kind == "dew" and not _can_hold_dew(target):
		return &"invalid_attachment"
	if is_walker(target):
		var reason := _departure_refusal(source)
		if not reason.is_empty():
			return reason
		return &"walker_occupied" if _holds(target, "red") else &""
	if is_walker(source.owner_id):
		var parent: Plant = _plants.get(target)
		if parent == null or parent.lifecycle.ordinary_source_id != source.id:
			return &"wrong_parent"
	elif GardenGround.radius(source.kind) > 0.0 and (_plants.has(source.owner_id) or _plants.has(target)):
		return &"invalid_attachment"
	return &""


func _departure_refusal(source: Source) -> StringName:
	var parent: Plant = _plants.get(source.owner_id)
	if source.kind != "red" or parent == null or parent.lifecycle.ordinary_source_id != source.id:
		return &"cannot_walk"
	return &"over_capacity" if source.charge > WalkerState.CAPACITY else &""


func _planting_refusal(kind: String, charge: float, spot: Vector2) -> StringName:
	if _next_planting_order >= MAX_COUNTER:
		return &"order_exhausted"
	var radius := GardenGround.radius(kind)
	if radius == 0.0:
		return &"not_plantable"
	if charge > STATIONARY_CAPACITY:
		return &"over_capacity"
	return _placement_refusal(spot, radius)


func _placement_refusal(spot: Vector2, radius: float, moving := "") -> StringName:
	if _ground == null:
		return &"missing_ground"
	var reason := _ground.refusal(spot, radius)
	if not reason.is_empty():
		return reason
	for id in _plants:
		if id == moving:
			continue
		var plant := _plants[id]
		if spot.distance_to(plant.position) < radius + GardenGround.radius(plant.kind):
			return &"occupied"
	if sanctuary.resident_id == GardenSanctuary.KIARA:
		if spot.distance_to(_undergrowth[GardenSanctuary.MATERIAL].position) < radius + GardenGround.FLOWER_RADIUS:
			return &"occupied"
	# A new trunk cannot invalidate a committed walker position between steps.
	if radius == GardenGround.radius("broadleaf"):
		for state: WalkerState in _walkers.values():
			if state != null and spot.distance_to(state.position) <= radius + WalkerNavigation.RADIUS:
				return &"occupied"
	return &""


func apply(action: Action) -> ActionResult:
	var result := preview(action)
	if result.accepted:
		# No callbacks or fallible placement checks between validation and publication.
		var id := action.source_id
		if action is Compost:
			result.changed_ids = [id]
			for key in action.attachments:
				_sources.erase(key)
				result.changed_ids.append(key)
			var removed := _plants[id]
			_plants.erase(id)
			sanctuary.check_anchors(self)
			_owners.erase(id)
			_graph = null
			_refresh_walkers(removed)
			if chronicle != null:
				chronicle.append("compost/" + removed.kind)
		elif action is Transplant:
			if _plants[id].position != action.position:
				_plants[id].position = action.position
				sanctuary.check_anchors(self)
				_refresh_walkers(_plants[id])
				if chronicle != null:
					chronicle.append("move/" + _plants[id].kind)
			if result.dissipates:
				_plants[id].condensation = 0.0
			_changed_root(id)
			result.changed_ids = [id]
		elif action is Planting and id == GardenSanctuary.MATERIAL:
			result.changed_ids = sanctuary._plant(self, action.position)
		elif action is Planting:
			result.changed_ids = _plant_source(_sources[id], action.position)
			if chronicle != null:
				chronicle.append("plant/" + _plants[id].kind)
		elif action is Transfer:
			var source := _sources[id]
			result.changed_ids = [source.id, source.owner_id, action.target_id]
			# Both ordinary detachment and awakening reopen an empty bead place.
			if source.kind == "dew" and _plants.has(source.owner_id):
				_plants[source.owner_id].condensation = 0.0
			if action is Awakening:
				_sources.erase(id)
				_plants[action.target_id].awake = true
				_changed_root(action.target_id)
				if chronicle != null:
					if "awake" in chronicle.seen:
						chronicle.append("awaken")
					else:
						chronicle.first("awake", _plants[action.target_id].position)
			else:
				if is_walker(action.target_id):
					var parent := _plants[source.owner_id]
					_walkers[action.target_id] = WalkerState.new(parent.id, parent.position)
					if chronicle != null:
						chronicle.first("walk", parent.position, source.id)
				elif is_walker(source.owner_id):
					_release_walker(source.owner_id)
				_sources[id] = source.with_owner(action.target_id)
	action_resolved.emit(result)
	return result


# Invalidate competing edits and transfer destinations, even after a round trip.
# Attached sources retain their own tokens. Neither charge nor growth is an edit.
func _changed_root(id: String) -> void:
	_owners[id] = RefCounted.new()
	_graph = null


func _plant_source(source: Source, spot: Vector2) -> Array[String]:
	var plant := Plant.new(source.id, source.kind, source.traits, source.charge, source.variation_seed)
	var changed := _consume_source(source)
	_root(plant, spot)
	return changed


# Strongest dry root in range, stable planting-order ties. In shade the
# sheltering broadleaf determines which component can feed this patch.
func spawn_context(spot: Vector2, night_phase := false) -> SpawnContext:
	if _ground == null:
		return SpawnContext.new(0.0, false, 0, 0, night_phase)
	var graph := _circuit()
	var shelter := -1
	if not CircuitGraph.contact_at(_ground, spot).is_finite():
		for i in graph.sites.size():
			var site := graph.sites[i]
			if site.relay and CircuitGraph.root_can_link(_ground, spot, site.position):
				shelter = i
				break
	var best := -1
	var charge := -1.0
	for i in graph.sites.size():
		var site := graph.sites[i]
		if shelter >= 0 and not graph.connected(shelter, i):
			continue
		var stored := _plants[site.id].charge
		if stored > charge and CircuitGraph.root_can_link(_ground, spot, site.position):
			best = i
			charge = stored
	return _sample(spot, best, shelter, maxf(charge, 0), night_phase)


func _sample(spot: Vector2, best: int, shelter: int, charge: float, night_phase: bool) -> SpawnContext:
	var graph := _circuit()
	var red := false
	var moonbell := false
	var reflected := false
	if best >= 0:
		for i in graph.sites.size():
			if not graph.connected(best, i):
				continue
			var site := graph.sites[i]
			match _plants[site.id].kind:
				"red":
					red = true
					reflected = reflected or site.contact.is_finite()
				"moonbell":
					moonbell = true
	var pearl := false
	for bead in _sources.values():
		if bead.kind == "dew" and _plants.has(bead.owner_id) \
				and _plants[bead.owner_id].position.distance_to(spot) <= Botany.PEARL_DISTANCE:
			pearl = true
			break
	return SpawnContext.new(charge, red and moonbell,
		graph.circuit_count(shelter) if shelter >= 0 else 0,
		_plants[graph.sites[shelter].id].vine_steps if shelter >= 0 else 0,
		night_phase, best >= 0 and graph.pine_link(_ground, spot, best), pearl, reflected, _nacreous)


func _record_cluster(cluster: Cluster) -> void:
	_undergrowth[cluster.id] = cluster
	if cluster.shared_root:
		return  # The host already owns this footprint.
	_closed_sites.clear()  # Even a neighbour's new bed can extend a route.
	if cluster.water_anchor.is_finite():
		# Preserve the approach for historical draws. Only the pad occupies space.
		_patches.add(cluster.position, Botany.CARPET, false, cluster.id, true)
		_patches.add(cluster.water_anchor, cluster.kind, true, cluster.id)
		return
	if not cluster.accent:
		var older := cluster.revision < Botany.FORM_REVISION
		var key := cluster.matrix_kind if cluster.kind == Botany.CARPET else cluster.kind
		cluster.wash_only = older and key in ["", "clover_turf"]
		var best := INF
		for patch in _patches.near(cluster.position, Botany.NURSERY_RADIUS):
			if Botany.is_pad(patch.kind):
				continue
			var distance := patch.position.distance_to(cluster.position)
			if older:
				if distance < 48:
					cluster.wash_only = true
				continue
			# Prefer the nearest focal over a grass bed. No chains of offshoots.
			if not _undergrowth[patch.id].host_id.is_empty():
				continue
			var cost := distance + (0.0 if patch.accent else Botany.NURSERY_RADIUS)
			if cost < best:
				best = cost
				cluster.host_id = patch.id
	_patches.add(cluster.position, cluster.kind, cluster.accent, cluster.id, cluster.wash_only)


# Stable weave order includes any earlier claim in this same step.
func _weave(source: Source, spot: Vector2, night_phase := false) -> void:
	var zone := Botany.habitat(_ground, _circuit(), spot)
	var context := spawn_context(spot, night_phase)
	var pad := _ground.shallow_anchor(spot) if zone == Botany.MARSH else Vector2.INF
	var host := _patches.root_at(spot)
	var kind := Botany.CARPET if not host.is_empty() else _patches.weighted(zone, spot,
		source.variation_seed, source.charge, context, pad, Botany.REVISION, discoveries())
	var cluster := Cluster.new(source.id, kind, source.traits, source.charge, source.variation_seed)
	cluster.position = spot
	cluster.shared_root = not host.is_empty()
	cluster.host_id = host
	cluster.zone = zone
	cluster.spawn = context
	cluster.revision = Botany.REVISION
	cluster.discovery_count = _discoveries.size()
	cluster.matrix_kind = Botany.matrix_kind(zone, spot, source.variation_seed)
	cluster.accent = kind != Botany.CARPET
	if Botany.is_pad(kind):
		cluster.water_anchor = pad
	_consume_source(source)
	_record_cluster(cluster)
	if kind != Botany.CARPET:
		discover(kind, cluster.water_anchor if cluster.water_anchor.is_finite() else spot)


## One release path for a deliberate planting and a visitor finishing its weave.
func _consume_source(source: Source) -> Array[String]:
	var changed: Array[String] = [source.id, source.owner_id]
	_sources.erase(source.id)
	var parent: Plant = _plants.get(source.owner_id)
	if is_walker(source.owner_id):
		_release_walker(source.owner_id)
		# Look up the origin only on spending a departed seed. Its parent may be gone.
		for id in _plants:
			if _plants[id].lifecycle.ordinary_source_id == source.id:
				parent = _plants[id]
				changed.append(id)
				break
	if parent != null and parent.lifecycle.ordinary_source_id == source.id:
		parent.lifecycle.ordinary_source_id = ""
	return changed


func _release_walker(id: String) -> void:
	if _owners[id] is AutomaticWalker:
		_walkers.erase(id)
		_owners.erase(id)
	else:
		_walkers[id] = null


# A snapshot can be taken immediately after an edit. Retire lost references
# and rebuild affected routes from the current position without taking a step.
func _refresh_walkers(changed: Plant) -> void:
	var trunk := changed.kind in ["broadleaf", "pine"]
	if trunk:
		_navigation = null
	for state: WalkerState in _walkers.values():
		if state == null:
			continue
		if state.activity == WalkerState.Activity.TO_POND:
			if trunk and not state.to_pond(_walker_navigation()):
				state.strand()
				state.dormant_steps = WalkerState.DORMANT_LIMIT
			continue
		if state.site_id == changed.id:
			if state.activity in [WalkerState.Activity.AT_SITE, WalkerState.Activity.WEAVING]:
				state.strand()
			state.site_id = ""
		if state.activity != WalkerState.Activity.WALKING:
			continue
		if trunk or state.destination_id == changed.id:
			var target: Plant = _plants.get(state.destination_id)
			if target == null:
				state.strand()
			else:
				state.replan(_walker_navigation(), target.position)


func _walker_navigation() -> WalkerNavigation:
	if _navigation == null:
		var trunks := PackedVector2Array()
		for id in _plants:
			if _plants[id].kind in ["broadleaf", "pine"]:
				trunks.append(_plants[id].position)
		_navigation = WalkerNavigation.new(_ground, trunks)
	return _navigation


func _circuit() -> CircuitGraph:
	if _graph == null:
		_closed_sites.clear()
		_graph = CircuitGraph.new()
		var pines := PackedVector2Array()
		for id in _plants:
			var plant := _plants[id]
			if not plant.lifecycle.is_mature() or (plant.kind == "broadleaf" and not plant.awake):
				continue
			if plant.kind == "pine":
				pines.append(plant.position)
				continue
			_graph.sites.append(CircuitGraph.Site.new(id, plant.position, plant.awake,
				GardenGround.radius(plant.kind)))
		_graph.rebuild(_ground, pines)
		_flow.clear()
	return _graph


## Consecutive pairs of garden positions. Keep the cached sites and edge indices private.
func thread_segments(roots := false) -> PackedVector2Array:
	var graph := _circuit()
	var points := PackedVector2Array()
	for edge in graph.links:
		var a := graph.sites[edge.x]
		var b := graph.sites[edge.y]
		if (a.relay or b.relay) == roots:
			points.append(a.position)
			points.append(b.position)
	return points


## Same ordering as thread_segments. X is mean potential and Y is actual signed transfer.
func link_signals(roots := false) -> PackedVector2Array:
	var graph := _circuit()
	var signals := PackedVector2Array()
	for i in graph.links.size():
		var edge := graph.links[i]
		var a := graph.sites[edge.x]
		var b := graph.sites[edge.y]
		if (a.relay or b.relay) == roots:
			var mean := (_plants[a.id].charge + _plants[b.id].charge) * 0.5
			signals.append(Vector2(mean, 0.0 if _flow.is_empty() else _flow[i]))
	return signals


## A detached garden-space point for the current mature contact, or Vector2.INF.
func shore_contact(id: String) -> Vector2:
	for site in _circuit().sites:
		if site.id == id:
			return site.contact
	return Vector2.INF


## A single pass for consumers that need all contacts. No live sites leave the model.
func shore_contacts() -> Dictionary[String, Vector2]:
	var contacts: Dictionary[String, Vector2] = {}
	for site in _circuit().sites:
		if site.contact.is_finite():
			contacts[site.id] = site.contact
	return contacts


# Each four-minute cycle has one stable ticket, even if cool mist and
# twilight overlap. Never sample shader time or advance a global RNG.
func cloud_cycle(tick: int) -> bool:
	var cycle := floori(tick / float(CYCLE_STEPS))
	return posmod(hash([CLOUDS, cycle, _weather_seed]), 10) == 0


static func at_dusk(tick: int) -> bool:
	return tick % CYCLE_STEPS >= CYCLE_STEPS - DUSK_STEPS


func _clouds_at(tick: int, cool_mist: bool) -> bool:
	if tick == 0 or not cloud_cycle(tick):
		return false
	if at_dusk(tick):
		return true
	if not cool_mist:
		return false
	# The alternative trigger needs both mature flowers charged in the
	# same component at the beginning of the frame.
	var graph := _circuit()
	var blooms := {}
	for i in graph.sites.size():
		var plant := _plants[graph.sites[i].id]
		if graph.sites[i].relay or plant.charge < RESONANT_CHARGE:
			continue
		var component := graph.component_id(i)
		if blooms.has(component) and blooms[component] != plant.kind:
			return true
		blooms[component] = plant.kind
	return false


## Propose first. No charge, progress or physical material changes before preflight.
func advance_step(full_light: bool = true, night_phase := false, cool_mist := false) -> bool:
	var step := GardenStep.preflight(self, full_light, cool_mist, night_phase)
	if step == null:
		return false
	_weather_tick = step.weather_tick
	_nacreous = step.nacreous
	if _nacreous:
		discover(CLOUDS)
	_commit_circuit(step.frame)
	if full_light:
		_commit_growth(step, night_phase)
	for site in step.closed_sites:
		_closed_sites[site] = true
	for id in step.motion:
		_commit_motion(_sources[id], step.motion[id])
	for id in step.clusters:
		_weave(_sources[id], step.clusters[id], night_phase)
	for id in step.sublimations:
		_consume_source(_sources[id])
	sanctuary.check_anchors(self)
	if step.daylight:
		sanctuary.offer(self)
	for id in step.sublimations:
		sublimated.emit(id, step.sublimations[id])
	return true


func _commit_circuit(frame: CircuitSolver.Frame) -> void:
	var graph := _circuit()
	_flow = frame.flow
	for i in graph.sites.size():
		_plants[graph.sites[i].id].charge = frame.charge[i]
	for id in frame.mobile_receipts:
		_sources[id].charge += frame.mobile_receipts[id]
	for id in frame.condensation:
		_plants[id].condensation = frame.condensation[id]
	for id in frame.beads:
		_produce("dew", id, _plants[id])


func _commit_growth(step: GardenStep, night_phase: bool) -> void:
	for patch in _undergrowth.values():
		patch.growth_steps = mini(Botany.CARPET_STEPS, patch.growth_steps + 1)
	for id in step.vine_light:
		var tree := _plants[id]
		tree.vine_light = step.vine_light[id]
		if tree.vine_kind.is_empty() and tree.vine_steps > 0:
			tree.vine_kind = Botany.climber(tree.variation_seed, step.rich_trees.has(id))
			discover(tree.vine_kind)
	for id in step.berry_hosts:
		var tree := _plants[id]
		var host := step.berry_hosts[id]
		var context := _sample(tree.position, host, host, tree.charge, night_phase)
		if not Botany.eligible(Botany.BERRY, context):
			continue
		tree.berry_trial = context
		tree.berry_origin = tree.position
		tree.has_berries = Botany.berry_wins(tree.position, tree.variation_seed)
		if tree.has_berries:
			discover(Botany.BERRY, tree.position)
	for id in step.lifecycle:
		if not _plants[id].lifecycle.is_mature() and step.lifecycle[id].is_mature():
			_graph = null
		_plants[id].lifecycle = step.lifecycle[id]
	for id in step.offspring:
		var plant := _plants[id]
		plant.lifecycle.ordinary_source_id = _produce(plant.kind, id, plant)
	_recovery = step.recovery
	for kind in step.offers:
		_produce(kind, STARTER_ROOT, null)
	if not step.bud_parent.is_empty() and not has_viable_lineage("moonbell"):
		_produce("moonbell", step.bud_parent, _plants[step.bud_parent])


func _commit_motion(source: Source, state: WalkerState) -> void:
	var owner := source.owner_id
	if not is_walker(owner):
		if chronicle != null:
			chronicle.first("walk", _plants[owner].position, source.id)
		# Preserve the grown/ sequence and any existing registration.
		owner = "walker/" + source.id
		var suffix := 0
		while not _available_id(owner):
			suffix += 1
			owner = "walker/%s/%d" % [source.id, suffix]
		_owners[owner] = AutomaticWalker.new()
		_sources[source.id] = source.with_owner(owner)
	_walkers[owner] = state


func has_viable_lineage(kind: String, excluding_source := "") -> bool:
	for id in _plants:
		if _plants[id].kind == kind:
			return true
	for id in _sources:
		if id != excluding_source and _sources[id].kind == kind:
			return true
	return false


func _reset_recovery(kind: String) -> void:
	if _recovery.has(kind):
		_recovery[kind] = 0


func _produce(kind: String, owner_id: String, parent: Plant) -> String:
	var id := GENERATED_PREFIX + str(_next_material_id)
	_next_material_id += 1
	var traits := parent.traits if parent != null else TraitVector.new(0, 0, 0, 0)
	var variation := _variation(id, kind, parent)
	_store_source(Source.new(id, kind, traits, 0.0, variation), owner_id)
	if chronicle != null and parent != null:
		if kind == "dew":
			chronicle.first("dew", parent.position, id)
		elif kind == "moonbell" and parent.kind == "red":
			chronicle.first("bud", parent.position, id)
	return id


func _variation(id: String, kind: String, parent: Plant) -> int:
	var origin := str(parent.variation_seed) if parent != null else STARTER_ROOT
	return ("%s/%s/%s" % [id, kind, origin]).hash()


func _valid_offer(source: Source) -> bool:
	return (_recovery.has(source.kind) and source.id.begins_with(GENERATED_PREFIX)
		and source.traits.to_array() == [0.0, 0.0, 0.0, 0.0]
		and source.variation_seed == _variation(source.id, source.kind, null)
		and not has_viable_lineage(source.kind, source.id))
