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
	ResourceType.AFTERGLOW: "afterglow",
}
const STARTING_AFTERGLOW: int = 3
## The fairy's vessel holds only a little light, so storms stay worth watching.
const AFTERGLOW_CAPACITY: int = 7

var _counts: Dictionary[int, int] = {}


func _init() -> void:
	for resource_type in SAVE_KEYS:
		_counts[resource_type] = 0
	_counts[ResourceType.FLOWER_SEED] = 3
	_counts[ResourceType.AFTERGLOW] = STARTING_AFTERGLOW


func count(resource_type: int) -> int:
	return _counts[resource_type]


func has_room(resource_type: int) -> bool:
	return resource_type != ResourceType.AFTERGLOW or count(resource_type) < AFTERGLOW_CAPACITY


func set_count(resource_type: int, amount: int) -> void:
	if not _counts.has(resource_type) or amount < 0 or (resource_type == ResourceType.AFTERGLOW and amount > AFTERGLOW_CAPACITY):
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
	# Gardens saved before afterglow existed receive the same reserve as a new garden.
	if not garden.has(SAVE_KEYS[ResourceType.AFTERGLOW]):
		set_count(ResourceType.AFTERGLOW, STARTING_AFTERGLOW)
