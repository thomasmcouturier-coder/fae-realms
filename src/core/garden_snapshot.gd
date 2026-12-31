class_name GardenSnapshot
extends RefCounted
## Phase 3A in-memory save format. File rotation and startup still belong to v1.

const VERSION := 2
const PATH := "user://garden_v2.json"
const FIELDS := ["version", "owners", "sources", "discoveries"]
const SOURCE_FIELDS := ["id", "owner_id", "kind", "traits", "charge"]


static func capture(model: GardenModel) -> Dictionary:
	var sources := []
	for id in model.source_ids():
		var source := model.source_by_id(id)
		sources.append({
			"id": source.id,
			"owner_id": source.owner_id,
			"kind": source.kind,
			"traits": source.traits.to_array(),
			"charge": source.charge,
		})
	return {
		"version": VERSION,
		"owners": model.owner_ids(),
		"sources": sources,
		"discoveries": model.discoveries(),
	}


## Build a separate candidate. Nothing is published until all references resolve.
static func restore(data: Variant) -> GardenModel:
	if not _matches(data, FIELDS):
		return null
	var version: Variant = data["version"]
	if not (version is float or version is int) or version != VERSION:
		return null
	if not data["owners"] is Array or not data["sources"] is Array or not data["discoveries"] is Array:
		return null
	var model := GardenModel.new()
	for id in data["owners"]:
		if not id is String or not model.add_owner(id):
			return null
	for entry in data["sources"]:
		if not _restore_source(model, entry):
			return null
	for kind in data["discoveries"]:
		if not kind is String or not model.discover(kind):
			return null
	return model


static func _restore_source(model: GardenModel, entry: Variant) -> bool:
	if not _matches(entry, SOURCE_FIELDS):
		return false
	for key in ["id", "owner_id", "kind"]:
		if not entry[key] is String:
			return false
	var charge: Variant = entry["charge"]
	if not (charge is float or charge is int):
		return false
	var traits := TraitVector.from_array(entry["traits"])
	return model.add_source(entry["id"], entry["owner_id"], entry["kind"], traits, charge)


## Reject fields the model would silently discard on the next save.
static func _matches(value: Variant, fields: Array) -> bool:
	return value is Dictionary and value.size() == fields.size() and value.has_all(fields)
