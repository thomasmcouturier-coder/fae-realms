class_name GardenChronicle
extends RefCounted
## Durable event keys live in the garden. Only the current presentation consumes positions.

const LIMIT := 25
const FIRSTS := ["bud", "dew", "awake", "walk", "rare", "mythic", "kiara"]
const ACTIONS := ["plant", "move", "compost"]

class Moment:
	var key: String
	var origin: Vector2
	var source_id: String

var entries: Array[String] = []
var seen: Array[String] = []
var _moments: Array[Moment] = []
var revision := 0


## Earlier v2 files may already show these outcomes. Infer only visible history.
func remember_existing(garden: GardenModel) -> void:
	if garden.knows("moonbell"):
		first("bud", Vector2.INF)
	if garden.knows("dew"):
		first("dew", Vector2.INF)
	if not garden.cluster_ids().is_empty():
		first("walk", Vector2.INF)
	for id in garden.plant_ids():
		var plant := garden.plant_by_id(id)
		if plant.awake:
			first("awake", plant.position)
			first("dew", plant.position)
		if plant.kind == "moonbell":
			first("bud", plant.position)
	for id in garden.source_ids():
		var source := garden.source_by_id(id)
		if source.kind == "moonbell":
			first("bud", Vector2.INF)
		if source.kind == "dew":
			first("dew", Vector2.INF)
		if garden.is_walker(source.owner_id):
			first("walk", Vector2.INF)
	for kind in garden.discoveries():
		discovery(kind, Vector2.INF)
	entries.clear()
	_moments.clear()


func append(key: String) -> void:
	revision += 1
	entries.append(key)
	if entries.size() > LIMIT:
		entries.pop_front()


func first(key: String, origin: Vector2, source_id := "") -> void:
	var category := key.get_slice("/", 0)
	if category in seen:
		return
	seen.append(category)
	append(key)
	var moment := Moment.new()
	moment.key = key
	moment.origin = origin
	moment.source_id = source_id
	_moments.append(moment)


func discovery(kind: String, position: Vector2) -> void:
	if Botany.weight(kind) > 0 and Botany.rarity(kind) in [&"rare", &"mythic"]:
		first(String(Botany.rarity(kind)) + "/" + kind, position)


func take_moments() -> Array[Moment]:
	var batch := _moments
	_moments = []
	return batch


func capture() -> Dictionary:
	return {"entries": entries.duplicate(), "seen": seen.duplicate()}


static func restore(data: Variant, discoveries: Array[String] = []) -> GardenChronicle:
	if not data is Dictionary or data.size() != 2 or not data.get("entries") is Array \
			or not data.get("seen") is Array or data.entries.size() > LIMIT or data.seen.size() > FIRSTS.size():
		return null
	var logbook := GardenChronicle.new()
	for key in data.seen:
		if not key is String or key not in FIRSTS or key in logbook.seen:
			return null
		logbook.seen.append(key)
	var remaining := logbook.seen.duplicate()
	for key in data.entries:
		if not key is String or not _valid_entry(key, discoveries):
			return null
		var category: String = key.get_slice("/", 0)
		if category in FIRSTS:
			if category not in remaining:
				return null
			remaining.erase(category)
		logbook.entries.append(key)
	return logbook


static func _valid_entry(key: String, discoveries: Array[String]) -> bool:
	if key in ["bud", "dew", "awake", "walk", "awaken", "kiara"]:
		return true
	# Older v2 journals recorded ivy as the first Rare. Preserve that history
	# only with its Book entry. New climbing ivy has no weighted draw.
	if key == "rare/climbing_ivy":
		return "climbing_ivy" in discoveries
	if key.count("/") != 1:
		return false
	var action := key.get_slice("/", 0)
	var kind := key.get_slice("/", 1)
	if action in ACTIONS:
		return kind in ["red", "moonbell", "broadleaf", "pine"]
	return action in ["rare", "mythic"] and Botany.weight(kind) > 0 and Botany.rarity(kind) == action
