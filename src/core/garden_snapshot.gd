class_name GardenSnapshot
extends RefCounted
## In-memory save format. File rotation and startup still belong to v1.

const VERSION := 2
const PATH := "user://garden_v2.json"
const FIELDS := ["version", "owners", "plants", "sources", "discoveries"]
const MATERIAL_FIELDS := ["id", "kind", "traits", "charge", "variation_seed"]
const SOURCE_FIELDS := MATERIAL_FIELDS + ["owner_id"]
const PLANT_FIELDS := MATERIAL_FIELDS + ["position"]


static func capture(model: GardenModel) -> Dictionary:
	var owners: Array[String] = []
	var plants := []
	for id in model.owner_ids():
		var plant := model.plant_by_id(id)
		if plant == null:
			owners.append(id)
		else:
			var entry := _material(plant)
			entry["position"] = [plant.position.x, plant.position.y]
			plants.append(entry)
	var sources := []
	for id in model.source_ids():
		var source := model.source_by_id(id)
		var entry := _material(source)
		entry["owner_id"] = source.owner_id
		sources.append(entry)
	return {
		"version": VERSION,
		"owners": owners,
		"plants": plants,
		"sources": sources,
		"discoveries": model.discoveries(),
	}


static func _material(material: GardenModel.PhysicalMaterial) -> Dictionary:
	return {
		"id": material.id,
		"kind": material.kind,
		"traits": material.traits.to_array(),
		"charge": material.charge,
		"variation_seed": material.variation_seed,
	}


## Restore against the clearing's terrain. Only publish after every reference resolves.
static func restore(data: Variant, ground: GardenGround = null) -> GardenModel:
	if not _matches(data, FIELDS):
		return null
	var version: Variant = data["version"]
	if not _number(version) or version != VERSION:
		return null
	for key in ["owners", "plants", "sources", "discoveries"]:
		if not data[key] is Array:
			return null
	var model := GardenModel.new(ground)
	for id in data["owners"]:
		if not id is String or not model.add_owner(id):
			return null
	for entry in data["plants"]:
		if not _restore_material(model, entry, true):
			return null
	for entry in data["sources"]:
		if not _restore_material(model, entry, false):
			return null
	for kind in data["discoveries"]:
		if not kind is String or not model.discover(kind):
			return null
	return model


static func _restore_material(model: GardenModel, entry: Variant, rooted: bool) -> bool:
	if not _matches(entry, PLANT_FIELDS if rooted else SOURCE_FIELDS):
		return false
	if not entry["id"] is String or not entry["kind"] is String or not _number(entry["charge"]):
		return false
	var variation: Variant = entry["variation_seed"]
	if not _number(variation) or variation != floor(variation):
		return false
	if variation < 0 or variation > GardenModel.MAX_VARIATION_SEED:
		return false
	var traits := TraitVector.from_array(entry["traits"])
	if rooted:
		var xy: Variant = entry["position"]
		if not xy is Array or xy.size() != 2 or not _number(xy[0]) or not _number(xy[1]):
			return false
		var spot := Vector2(xy[0], xy[1])
		return model.add_plant(entry["id"], entry["kind"], traits, entry["charge"], int(variation), spot)
	if not entry["owner_id"] is String:
		return false
	return model.add_source(entry["id"], entry["owner_id"], entry["kind"], traits, entry["charge"], int(variation))


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


## Reject fields the model would silently discard on the next save.
static func _matches(value: Variant, fields: Array) -> bool:
	return value is Dictionary and value.size() == fields.size() and value.has_all(fields)
