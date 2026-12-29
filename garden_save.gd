class_name GardenSave
extends RefCounted
## Reads and writes the garden file. What goes into it is decided by the clearing.

const VERSION: int = 1


## Writes a new file first and keeps the previous one, so a crash cannot lose the garden.
static func write(path: String, garden: Dictionary) -> bool:
	garden["version"] = VERSION
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_string(JSON.stringify(garden, "\t", false, true))
	file.close()
	if not stored:
		return false
	# Never replace a usable backup with a damaged primary after recovery.
	if FileAccess.file_exists(path) and _read_candidate(path).is_empty() and not _read_candidate(path + ".backup").is_empty():
		var damaged := path + ".damaged"
		var suffix := 1
		while FileAccess.file_exists(damaged):
			damaged = path + ".damaged." + str(suffix)
			suffix += 1
		if DirAccess.rename_absolute(path, damaged) != OK:
			return false
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path, path + ".backup") != OK:
		return false
	return DirAccess.rename_absolute(path + ".new", path) == OK


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".backup")


static func primary_is_valid(path: String) -> bool:
	return not _read_candidate(path).is_empty()


## Returns an empty dictionary if neither the garden nor its backup can be read.
static func read(path: String) -> Dictionary:
	for candidate: String in [path, path + ".backup"]:
		var garden := _read_candidate(candidate)
		if not garden.is_empty():
			return garden
	return {}


static func _read_candidate(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var garden: Dictionary = json.data
	if garden.get("version") != float(VERSION) or not valid(garden):
		return {}
	return garden


## Validate every value used by restoration before the live garden is changed.
static func valid(garden: Dictionary) -> bool:
	if garden.has("version") and garden["version"] != float(VERSION):
		return false
	if not _point(garden.get("fairy")):
		return false
	for key in ["flower_seeds", "tree_saplings", "moonbell_seeds", "twilight_dew"]:
		if not _integer(garden.get(key)) or garden[key] < 0:
			return false
	for key in ["woodland_seeds", "pine_saplings"]:
		if garden.has(key) and (not _integer(garden[key]) or garden[key] < 0):
			return false
	for key in ["knows_moonbells", "knows_dew"]:
		if not garden.get(key) is bool:
			return false
	for key in ["knows_woodland", "knows_pine", "pine_revealed", "seeds_walk", "wide_reach"]:
		if garden.has(key) and not garden[key] is bool:
			return false
	if not garden.get("book", []) is Array or not garden.get("book", []).all(func(type: Variant) -> bool: return _integer(type)):
		return false
	if garden.has("moon_phase") and (not _number(garden["moon_phase"]) or garden["moon_phase"] < 0.0 or garden["moon_phase"] > 1.0):
		return false
	if not garden.get("plants") is Array or not garden.get("pickups") is Array or not garden.get("pending_gifts") is Array or not garden.get("web") is Dictionary:
		return false
	var plants: Array = garden["plants"]
	var scene_names := {}
	for plant in plants:
		if not plant is Dictionary or not _integer(plant.get("type")) or not int(plant["type"]) in [0, 1, 2, 4, 5]:
			return false
		if not _point(plant.get("spot")) or not plant.get("is_mature") is bool:
			return false
		for key in ["growth", "next_drop"]:
			if not _number(plant.get(key)) or plant[key] < 0.0:
				return false
		if plant.has("woodland_progress") and (not _number(plant["woodland_progress"]) or plant["woodland_progress"] < 0.0 or plant["woodland_progress"] > 1.0):
			return false
		if plant.has("walking_charm") and (not plant["walking_charm"] is bool or int(plant["type"]) in [1, 5]):
			return false
		if plant.has("scene_name"):
			if not plant["scene_name"] is String or plant["scene_name"] != "Tree" or int(plant["type"]) != 1 or not plant["is_mature"] or scene_names.has(plant["scene_name"]):
				return false
			scene_names[plant["scene_name"]] = true
		if int(plant["type"]) in [1, 5]:
			if not plant.get("is_awake") is bool or not _number(plant.get("charge")) or plant["charge"] < 0.0 or plant["charge"] > 1.0:
				return false
			if plant.has("undergrowth") and (not _number(plant["undergrowth"]) or plant["undergrowth"] < 0.0 or plant["undergrowth"] > 1.0):
				return false
			if plant.has("pine_ground") and (int(plant["type"]) != 5 or not _number(plant["pine_ground"]) or plant["pine_ground"] < 0.0 or plant["pine_ground"] > 1.0):
				return false
	var ring_plants := {}
	var rings = garden.get("rings", [])
	if not rings is Array:
		return false
	for ring in rings:
		if not ring is Dictionary or not _integer(ring.get("plant")) or not _integer(ring.get("storms_left")) or not _integer(ring.get("strength")):
			return false
		var index := int(ring["plant"])
		if index < 0 or index >= plants.size() or ring_plants.has(index) or int(plants[index]["type"]) in [1, 5] or not plants[index]["is_mature"]:
			return false
		if ring["storms_left"] < 1 or ring["storms_left"] > 100 or ring["strength"] < 0 or ring["strength"] > 3:
			return false
		ring_plants[index] = true
		var arches = ring.get("arches", 0)
		var gift = ring.get("gift", false)
		if not _integer(arches) or arches < 0 or arches > 3 or not gift is bool:
			return false
		if (arches > 0 or gift) and ring["strength"] < 1 or gift and arches >= 3:
			return false
	if not _valid_creatures(garden, plants):
		return false
	var special_owners := {}
	for pickup in garden["pickups"]:
		if not pickup is Dictionary or not _integer(pickup.get("type")) or int(pickup["type"]) < 0 or int(pickup["type"]) >= ResourcePickup.ResourceType.size() or not _point(pickup.get("spot")):
			return false
		if not _integer(pickup.get("plant")) or not pickup.get("is_ripe") is bool:
			return false
		var owner := int(pickup["plant"])
		if owner < -1 or owner >= plants.size() or (pickup["is_ripe"] and owner < 0):
			return false
		if pickup.has("special") and not pickup["special"] is bool:
			return false
		if pickup.has("walking") and (not pickup["walking"] is bool or (pickup["walking"] and pickup["is_ripe"])):
			return false
		if pickup.has("ring") and (not _integer(pickup["ring"]) or not ring_plants.has(int(pickup["ring"])) or not pickup.get("walking", false)):
			return false
		if pickup.get("special", false):
			if owner < 0 or (not pickup["is_ripe"] and not pickup.get("walking", false)) or int(pickup["type"]) != 4 or int(plants[owner]["type"]) not in [0, 2] or special_owners.has(owner):
				return false
			special_owners[owner] = true
		elif pickup["is_ripe"] and int(pickup["type"]) != int(plants[owner]["type"]):
			return false
	for gift in garden["pending_gifts"]:
		if not gift is Dictionary or not _integer(gift.get("type")) or int(gift["type"]) not in [2, 3, 5, 6] or not _point(gift.get("spot")):
			return false
	return _valid_web(garden["web"], plants)


## Gardens saved before there were lanternwings have none of these lists.
static func _valid_creatures(garden: Dictionary, plants: Array) -> bool:
	for key in ["lanternwings", "cocoons", "storms", "mothmen"]:
		if not garden.get(key, []) is Array:
			return false
	for moth in garden.get("lanternwings", []):
		if not moth is Dictionary or not _point(moth.get("spot")) or not _point(moth.get("home")) or not _wings(moth.get("wings")) or not moth.get("carrying") is bool:
			return false
	for storm in garden.get("storms", []):
		if not storm is Dictionary or not _point(storm.get("spot")) or not _parents(storm.get("parents")):
			return false
	for mothman in garden.get("mothmen", []):
		if not mothman is Dictionary or not _point(mothman.get("spot")) or not _wings(mothman.get("wings")):
			return false
	var cocooned := {}
	for cocoon in garden.get("cocoons", []):
		if not cocoon is Dictionary or not _integer(cocoon.get("plant")) or not cocoon.get("ripe") is bool:
			return false
		var index := int(cocoon["plant"])
		if index < 0 or index >= plants.size() or cocooned.has(index) or int(plants[index]["type"]) not in [1, 5] or not plants[index]["is_awake"]:
			return false
		cocooned[index] = true
		if not _parents(cocoon.get("wings")):
			return false
	return true


static func _parents(value: Variant) -> bool:
	return value is Array and value.size() == 3 and value.all(_wings)


static func _wings(value: Variant) -> bool:
	return value is Array and value.size() == 4 and value.all(func(number: Variant) -> bool: return _number(number) and absf(float(number)) <= 4.0)


static func _valid_web(web: Dictionary, plants: Array) -> bool:
	if not web.get("threads") is Array or not web.get("loops") is Array:
		return false
	var edges := {}
	for pair in web["threads"]:
		if not _flower_indexes(pair, plants, 2) or pair.size() != 2:
			return false
		if plants[int(pair[0])]["spot"] == plants[int(pair[1])]["spot"]:
			return false
		edges[_edge_key(int(pair[0]), int(pair[1]))] = true
	for loop in web["loops"]:
		if not loop is Dictionary or not loop.get("is_sigil") is bool or not _flower_indexes(loop.get("flowers"), plants, 3):
			return false
		var flowers: Array = loop["flowers"]
		if loop["is_sigil"] and flowers.size() != 3:
			return false
		for index in range(flowers.size()):
			if not edges.has(_edge_key(int(flowers[index]), int(flowers[(index + 1) % flowers.size()]))):
				return false
		if loop.has("grove_history"):
			var history = loop["grove_history"]
			if loop["is_sigil"] or not history is Array or history.size() < 2:
				return false
			var previous: Array = []
			for stage in history:
				if not _flower_indexes(stage, plants, 3):
					return false
				if not previous.is_empty():
					if stage.size() != previous.size() + 1:
						return false
					var follows := false
					for index in range(stage.size()):
						var without_new: Array = stage.duplicate()
						without_new.remove_at(index)
						if without_new == previous:
							follows = true
							break
					if not follows:
						return false
				previous = stage
			if previous != loop["flowers"]:
				return false
	return true


static func _edge_key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


static func _flower_indexes(indexes: Variant, plants: Array, minimum: int) -> bool:
	if not indexes is Array or indexes.size() < minimum:
		return false
	var seen := {}
	for value in indexes:
		if not _integer(value) or int(value) < 0 or int(value) >= plants.size() or seen.has(int(value)):
			return false
		var plant: Dictionary = plants[int(value)]
		if int(plant["type"]) in [1, 5] or not plant["is_mature"]:
			return false
		seen[int(value)] = true
	return true


static func _point(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _number(value[0]) and _number(value[1]) and absf(float(value[0])) <= 1000000.0 and absf(float(value[1])) <= 1000000.0


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


static func _integer(value: Variant) -> bool:
	return _number(value) and float(value) == floorf(float(value))


## Moves the garden out of the way without deleting it.
static func set_aside(path: String, label: String) -> bool:
	for ending: String in ["", ".backup"]:
		if FileAccess.file_exists(path + ending):
			var target: String = path.get_basename() + "_" + label + "." + path.get_extension() + ending
			if DirAccess.rename_absolute(path + ending, target) != OK:
				return false
	return true
