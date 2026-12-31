class_name GardenModel
extends RefCounted
## Material ownership for one clearing. Callers supply stable IDs.
## The garden can know a species even when none of its seeds are available.

signal action_resolved(result: ActionResult)

var _owners: Dictionary[String, Owner] = {}
var _sources: Dictionary[String, Source] = {}
var _discoveries: Dictionary[String, bool] = {}


class Owner:
	var id: String

	func _init(owner_id: String) -> void:
		id = owner_id


class Source:
	var id: String
	var owner_id: String
	var kind: String
	var traits: TraitVector
	var charge: float

	func _init(source_id: String, owner: String, material: String, history: TraitVector, stored: float) -> void:
		id = source_id
		owner_id = owner
		kind = material
		traits = history.copy()
		charge = stored

	func with_owner(next_owner_id: String) -> Source:
		return Source.new(id, next_owner_id, kind, traits, charge)


## A preview is local to the exact source and destination it saw. Never save it.
class Transfer:
	var _source: Source
	var _target: Owner

	func _init(source: Source, target: Owner) -> void:
		_source = source
		_target = target


class ActionResult:
	var accepted: bool
	var reason: StringName
	var changed_ids: Array[String] = []

	func _init(rejection: StringName = &"") -> void:
		accepted = rejection.is_empty()
		reason = rejection


func add_owner(id: String) -> bool:
	if not _available_id(id):
		return false
	_owners[id] = Owner.new(id)
	return true


func remove_owner(id: String) -> bool:
	for source in _sources.values():
		if source.owner_id == id:
			return false
	return _owners.erase(id)


func add_source(id: String, owner_id: String, kind: String, traits: TraitVector, charge: float) -> bool:
	if not _available_id(id) or not _owners.has(owner_id) or kind.strip_edges().is_empty():
		return false
	if traits == null or not traits.is_valid() or not is_finite(charge) or charge < 0.0:
		return false
	_sources[id] = Source.new(id, owner_id, kind, traits, charge)
	return true


func _available_id(id: String) -> bool:
	return not id.strip_edges().is_empty() and not _owners.has(id) and not _sources.has(id)


## Return a detached value. A preview, renderer or save cannot change ownership.
func source_by_id(id: String) -> Source:
	var source: Source = _sources.get(id)
	if source == null:
		return null
	return source.with_owner(source.owner_id)


func owner_ids() -> Array[String]:
	return _owners.keys()


func source_ids() -> Array[String]:
	return _sources.keys()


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
	return Transfer.new(_sources.get(source_id), _owners.get(target_id))


func preview(action: Transfer) -> ActionResult:
	if action == null or action._source == null or _sources.get(action._source.id) != action._source:
		return ActionResult.new(&"source_unavailable")
	if action._target == null or _owners.get(action._target.id) != action._target:
		return ActionResult.new(&"target_unavailable")
	if action._source.owner_id == action._target.id:
		return ActionResult.new(&"already_owned")
	return ActionResult.new()


func apply(action: Transfer) -> ActionResult:
	var result := preview(action)
	if result.accepted:
		var source := action._source
		var target_id := action._target.id
		# Replacing the record invalidates competing previews even if the seed returns.
		_sources[source.id] = source.with_owner(target_id)
		result.changed_ids = [source.id, source.owner_id, target_id]
	action_resolved.emit(result)
	return result
