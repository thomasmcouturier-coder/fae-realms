class_name GardenModel
extends RefCounted
## Physical materials for one clearing. A seed becomes a rooted owner with the same ID.

signal action_resolved(result: ActionResult)

const MAX_VARIATION_SEED := 0xffffffff
const STATIONARY_CAPACITY := 1.0

var _ground: GardenGround
var _owners: Dictionary[String, RefCounted] = {}
var _sources: Dictionary[String, Source] = {}
var _plants: Dictionary[String, Plant] = {}
var _discoveries: Dictionary[String, bool] = {}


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


class Plant extends PhysicalMaterial:
	var position: Vector2
	var planting_order: int

	func copy() -> Plant:
		var plant := Plant.new(id, kind, traits, charge, variation_seed)
		plant.position = position
		plant.planting_order = planting_order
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


class Planting extends Action:
	var position: Vector2


class ActionResult:
	var accepted: bool
	var reason: StringName
	var changed_ids: Array[String] = []

	func _init(rejection: StringName = &"") -> void:
		accepted = rejection.is_empty()
		reason = rejection


func _init(ground: GardenGround = null) -> void:
	_ground = ground


func add_owner(id: String) -> bool:
	if not _available_id(id):
		return false
	_owners[id] = RefCounted.new()
	return true


func remove_owner(id: String) -> bool:
	if _plants.has(id):
		return false
	for source in _sources.values():
		if source.owner_id == id:
			return false
	return _owners.erase(id)


func add_source(id: String, owner_id: String, kind: String, traits: TraitVector,
		charge: float, variation_seed: int) -> bool:
	if not _owners.has(owner_id) or not _valid_material(id, kind, traits, charge, variation_seed):
		return false
	var source := Source.new(id, kind, traits, charge, variation_seed)
	source.owner_id = owner_id
	_sources[id] = source
	return true


## Starting plants and snapshot restore use the same placement rules as planting.
func add_plant(id: String, kind: String, traits: TraitVector, charge: float,
		variation_seed: int, spot: Vector2) -> bool:
	if not _valid_material(id, kind, traits, charge, variation_seed):
		return false
	if not _planting_refusal(kind, charge, spot).is_empty():
		return false
	_root(Plant.new(id, kind, traits, charge, variation_seed), spot)
	return true


func _root(plant: Plant, spot: Vector2) -> void:
	plant.position = spot
	# Dictionary insertion order is preserved in the snapshot's plants array.
	plant.planting_order = _plants.size()
	_plants[plant.id] = plant
	_owners[plant.id] = RefCounted.new()


func _available_id(id: String) -> bool:
	return not id.strip_edges().is_empty() and not _owners.has(id) and not _sources.has(id)


func _valid_material(id: String, kind: String, traits: TraitVector, charge: float, variation_seed: int) -> bool:
	return (
		_available_id(id) and not kind.strip_edges().is_empty()
		and traits != null and traits.is_valid() and _valid_charge(charge)
		and variation_seed >= 0 and variation_seed <= MAX_VARIATION_SEED
	)


func _valid_charge(charge: float) -> bool:
	return is_finite(charge) and charge >= 0.0


func set_source_charge(id: String, charge: float) -> bool:
	var source: Source = _sources.get(id)
	if source == null or not _valid_charge(charge):
		return false
	source.charge = charge
	return true


func source_by_id(id: String) -> Source:
	var source: Source = _sources.get(id)
	return source.with_owner(source.owner_id) if source != null else null


func plant_by_id(id: String) -> Plant:
	var plant: Plant = _plants.get(id)
	return plant.copy() if plant != null else null


func owner_ids() -> Array[String]:
	return _owners.keys()


func source_ids() -> Array[String]:
	return _sources.keys()


func plant_ids() -> Array[String]:
	return _plants.keys()


func discover(kind: String) -> bool:
	if kind.strip_edges().is_empty() or knows(kind):
		return false
	_discoveries[kind] = true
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


func preview(action: Action) -> ActionResult:
	if action == null or action._ownership == null:
		return ActionResult.new(&"source_unavailable")
	var source: Source = _sources.get(action.source_id)
	if source == null or source.ownership != action._ownership:
		return ActionResult.new(&"source_unavailable")
	if action is Planting:
		return ActionResult.new(_planting_refusal(source.kind, source.charge, action.position))
	if action is Transfer:
		if action._target == null or _owners.get(action.target_id) != action._target:
			return ActionResult.new(&"target_unavailable")
		if source.owner_id == action.target_id:
			return ActionResult.new(&"already_owned")
		return ActionResult.new()
	return ActionResult.new(&"unknown_action")


func _planting_refusal(kind: String, charge: float, spot: Vector2) -> StringName:
	var radius := GardenGround.radius(kind)
	if radius == 0.0:
		return &"not_plantable"
	if charge > STATIONARY_CAPACITY:
		return &"over_capacity"
	if _ground == null:
		return &"missing_ground"
	var reason := _ground.refusal(spot, radius)
	if not reason.is_empty():
		return reason
	for id in _plants:
		var plant := _plants[id]
		if spot.distance_to(plant.position) < radius + GardenGround.radius(plant.kind):
			return &"occupied"
	return &""


func apply(action: Action) -> ActionResult:
	var result := preview(action)
	if result.accepted:
		var source := _sources[action.source_id]
		# No callbacks or fallible placement checks between validation and publication.
		if action is Planting:
			var plant := Plant.new(source.id, source.kind, source.traits, source.charge, source.variation_seed)
			_sources.erase(source.id)
			_root(plant, action.position)
			result.changed_ids = [source.id, source.owner_id]
		elif action is Transfer:
			_sources[source.id] = source.with_owner(action.target_id)
			result.changed_ids = [source.id, source.owner_id, action.target_id]
	action_resolved.emit(result)
	return result
