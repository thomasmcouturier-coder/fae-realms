class_name GardenInventory
extends RefCounted

const ResourceType = ResourcePickup.ResourceType
const SAVE_KEYS: Dictionary[int, String] = {
	ResourceType.FLOWER_SEED: "flower_seeds",
	ResourceType.TREE_SAPLING: "tree_saplings",
	ResourceType.MOON_SEED: "moonbell_seeds",
	ResourceType.TWILIGHT_DEW: "twilight_dew",
	ResourceType.WOODLAND_SEED: "woodland_seeds",
	ResourceType.PINE_SAPLING: "pine_saplings",
	ResourceType.FULGURITE: "fulgurites",
}

var _counts: Dictionary[int, int] = {}


func _init() -> void:
	for resource_type in SAVE_KEYS:
		_counts[resource_type] = 0
	_counts[ResourceType.FLOWER_SEED] = 3


func count(resource_type: int) -> int:
	return _counts[resource_type]


func set_count(resource_type: int, amount: int) -> void:
	if not _counts.has(resource_type) or amount < 0:
		push_error("Invalid garden inventory count for resource %d: %d." % [resource_type, amount])
		return
	_counts[resource_type] = amount


func capture() -> Dictionary:
	var saved := {}
	for resource_type in SAVE_KEYS:
		saved[SAVE_KEYS[resource_type]] = count(resource_type)
	return saved


func restore(garden: Dictionary) -> void:
	for resource_type in SAVE_KEYS:
		set_count(resource_type, int(garden.get(SAVE_KEYS[resource_type], 0)))
