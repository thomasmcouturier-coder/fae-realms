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
	# Check the actual bytes with the load path before rotating either good file.
	if not stored or _read_candidate(path + ".new").is_empty():
		DirAccess.remove_absolute(path + ".new")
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
	for key in ["woodland_seeds", "pine_saplings", "fulgurites"]:
		if not _optional(garden, key, func(value: Variant) -> bool: return _integer(value) and value >= 0):
			return false
	for key in ["knows_moonbells", "knows_dew"]:
		if not garden.get(key) is bool:
			return false
	for key in ["knows_woodland", "knows_pine", "pine_revealed", "seeds_walk", "wide_reach"]:
		if not _optional(garden, key, func(value: Variant) -> bool: return value is bool):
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
		if plant.has("moth_rest_left") and (int(plant["type"]) in [1, 5] or not _number(plant["moth_rest_left"]) or plant["moth_rest_left"] < 0.0 or plant["moth_rest_left"] > SacredPlant.MOTH_REST_TIME):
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
	var open_nexus_count := 0
	for ring in rings:
		if not ring is Dictionary or not _integer(ring.get("plant")) or not _integer(ring.get("storms_left")) or not _integer(ring.get("strength")):
			return false
		var index := int(ring["plant"])
		var detached: Variant = ring.get("detached", false)
		if not detached is bool or (index < 0) != detached:
			return false
		if index >= plants.size() or index < -1:
			return false
		if index >= 0:
			if ring_plants.has(index) or int(plants[index]["type"]) in [1, 5] or not plants[index]["is_mature"]:
				return false
		elif not _point(ring.get("spot")):
			return false
		if ring.has("source_type") and not _integer(ring["source_type"]):
			return false
		var source_type := int(ring.get("source_type", plants[index]["type"] if index >= 0 else -1))
		if source_type not in [0, 2, 4] or (index >= 0 and source_type != int(plants[index]["type"])):
			return false
		if ring.has("source_links") and (not ring["source_links"] is Array or not ring["source_links"].all(_point)):
			return false
		if ring.has("source_seed_returned") and not ring["source_seed_returned"] is bool:
			return false
		var answers = ring.get("answers", ring["strength"])
		var pending = ring.get("answer_pending", false)
		var answer_gifted = ring.get("answer_gifted", false)
		var nexus_open = ring.get("nexus_open", false)
		if not _integer(answers) or answers < ring["strength"] or answers > 4 or ring["strength"] != mini(int(answers), 3):
			return false
		if not pending is bool or not answer_gifted is bool or (answer_gifted and not pending):
			return false
		if not nexus_open is bool or nexus_open != (answers >= 4) or (nexus_open and (pending or int(ring.get("arches", 0)) != 3)):
			return false
		if nexus_open:
			open_nexus_count += 1
			if open_nexus_count > 1:
				return false
		if ring.has("spot") and not _point(ring["spot"]):
			return false
		if ring["storms_left"] < 1 or ring["storms_left"] > 100 or ring["strength"] < 0 or ring["strength"] > 3:
			return false
		if index >= 0:
			ring_plants[index] = true
		var arches = ring.get("arches", 0)
		var gift = ring.get("gift", false)
		if not _integer(arches) or arches < 0 or arches > 3 or not gift is bool or (nexus_open and gift):
			return false
		# The first strike makes an altar immediately. Its strength rises on return.
		if (arches > 0 or gift) and ring["strength"] < 1 and not pending:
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
		if pickup.has("ring_index") and (
			not _integer(pickup["ring_index"])
			or int(pickup["ring_index"]) < 0
			or int(pickup["ring_index"]) >= rings.size()
			or not pickup.get("walking", false)
			or pickup.has("ring")
		):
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
	return _valid_web(garden["web"], plants, rings)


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


static func _valid_web(web: Dictionary, plants: Array, rings: Array) -> bool:
	if not web.get("threads") is Array or not web.get("loops") is Array:
		return false
	var echoes = web.get("echoes", [])
	# Older gardens could accumulate more echoes than we display today.
	if not echoes is Array:
		return false
	for echo in echoes:
		if not echo is Dictionary or not echo.get("closed") is bool:
			return false
		if not _valid_saved_points(echo.get("path"), 2, 2048):
			return false
		var color = echo.get("color")
		if not color is Array or color.size() != 4 or not color.all(
			func(component: Variant) -> bool: return _number(component) and float(component) >= 0.0 and float(component) <= 1.0
		):
			return false
		var star = echo.get("star", [])
		var pentagram = echo.get("pentagram", [])
		if not _valid_saved_points(star, 0, 13) or star.size() not in [0, 13]:
			return false
		if not _valid_saved_points(pentagram, 0, 6) or pentagram.size() not in [0, 6]:
			return false
	# A single extra endpoint is legal only for a detached, open nexus.
	var members := plants.duplicate()
	if web.has("nexus_ring"):
		var value = web["nexus_ring"]
		if not _integer(value) or value < 0 or value >= rings.size():
			return false
		var nexus: Dictionary = rings[int(value)]
		if not nexus.get("nexus_open", false) or not nexus.get("detached", false):
			return false
		members.append({"spot": nexus["spot"]})
	var edges := {}
	for pair in web["threads"]:
		if not _member_indexes(pair, members, 2) or pair.size() != 2:
			return false
		if members[int(pair[0])]["spot"] == members[int(pair[1])]["spot"]:
			return false
		edges[_edge_key(int(pair[0]), int(pair[1]))] = true
	for loop in web["loops"]:
		if not loop is Dictionary or not loop.get("is_sigil") is bool or not _member_indexes(loop.get("flowers"), plants if loop["is_sigil"] else members, 3):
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
				if not _member_indexes(stage, members, 3):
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


static func _member_indexes(indexes: Variant, members: Array, minimum: int) -> bool:
	if not indexes is Array or indexes.size() < minimum:
		return false
	var seen := {}
	for value in indexes:
		if not _integer(value) or int(value) < 0 or int(value) >= members.size() or seen.has(int(value)):
			return false
		var member: Dictionary = members[int(value)]
		if member.has("type") and (int(member["type"]) in [1, 5] or not member["is_mature"]):
			return false
		seen[int(value)] = true
	return true


## A key that new versions added: a missing key is valid (the feature starts fresh);
## a present key must pass the check. Use this for every new save key.
static func _optional(data: Dictionary, key: String, check: Callable) -> bool:
	return not data.has(key) or check.call(data[key])


static func _point(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _number(value[0]) and _number(value[1]) and absf(float(value[0])) <= 1000000.0 and absf(float(value[1])) <= 1000000.0


static func _valid_saved_points(value: Variant, minimum: int, maximum: int) -> bool:
	return value is Array and value.size() >= minimum and value.size() <= maximum and value.all(_point)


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
