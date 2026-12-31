## Writes a LightWeb's threads, patterns and formation echoes down and reads them back.
## Contract:
## - Owned by one LightWeb as `_save`; LightWeb.capture/restore and _valid_grove_history
##   forward here. It holds no state of its own: restore writes straight into the web.
## - Threads and patterns depend on the order of planting, so they are saved as they are,
##   with flowers indexed into plants. When nexus_ring is present, the web alone uses
##   one more slot after the last plant, referring to that entry in the saved rings.
## - restore() brings links back without celebrating them or giving their gifts again; it
##   returns false (after push_error) when a saved pond ring has an invalid growth history.
class_name LightWebSave
extends RefCounted

var web: LightWeb


func _init(light_web: LightWeb) -> void:
	web = light_web


func capture(plants: Array[Node2D], rings: Array) -> Dictionary:
	var nodes := plants.duplicate()
	var saved := {}
	if web._nexus != null:
		saved["nexus_ring"] = rings.find(web._nexus)
		nodes.append(web._nexus)
	saved["threads"] = web.threads.map(func(thread: LightWeb.LightThread) -> Array: return [nodes.find(thread.a), nodes.find(thread.b)])
	saved["loops"] = web.loops.map(func(loop: LightWeb.LightLoop) -> Dictionary: return _capture_loop(loop, nodes))
	saved["echoes"] = web._formation_echoes.map(_capture_formation_echo)
	return saved


func _capture_formation_echo(echo: Dictionary) -> Dictionary:
	var color: Color = echo["color"]
	return {
		"path": _point_pairs(echo["path"]),
		"closed": echo["closed"],
		"color": [color.r, color.g, color.b, color.a],
		"star": _point_pairs(echo["star"]),
		"pentagram": _point_pairs(echo["pentagram"]),
	}


func _point_pairs(points: PackedVector2Array) -> Array:
	var pairs := []
	for point in points:
		pairs.append([point.x, point.y])
	return pairs


func _capture_loop(loop: LightWeb.LightLoop, plants: Array[Node2D]) -> Dictionary:
	var saved := {
		"flowers": loop.members.map(func(flower: LightMember) -> int: return plants.find(flower)),
		"is_sigil": loop.is_sigil,
	}
	if loop.grove_history.size() > 1:
		saved["grove_history"] = loop.grove_history.map(func(stage: Array) -> Array:
			return stage.map(func(flower: LightMember) -> int: return plants.find(flower)))
	return saved


func restore(nodes: Array[Node2D], saved: Dictionary) -> bool:
	var plants := nodes.duplicate()
	if web._nexus != null:
		plants.append(web._nexus)
	web._formation_echoes.clear()
	var echoes: Array = saved.get("echoes", [])
	for entry in echoes.slice(-LightWeb.MAX_FORMATION_ECHOES):
		var echo := {
			"path": _from_pairs(entry["path"]),
			"closed": entry["closed"],
			"color": Color(entry["color"][0], entry["color"][1], entry["color"][2], entry["color"][3]),
			"star": _from_pairs(entry.get("star", [])),
			"pentagram": _from_pairs(entry.get("pentagram", [])),
		}
		web._formation_echoes.append(echo)
	for plant in plants:
		if plant is SacredPlant:
			web._watch_removal(plant)
			if plant.is_mature:
				web._flowers.append(plant)
			else:
				web._growing.append(plant)
	for pair in saved["threads"]:
		web._add_thread(plants[int(pair[0])], plants[int(pair[1])])
	for entry in saved["loops"]:
		var flowers: Array[LightMember] = []
		for index in entry["flowers"]:
			flowers.append(plants[int(index)])
		if entry.has("grove_history") and (entry["is_sigil"] or not valid_grove_history(entry["grove_history"], flowers, plants)):
			push_error("The saved pond ring has an invalid growth history.")
			return false
		web._add_loop(flowers, entry["is_sigil"])
		if entry.has("grove_history"):
			_restore_grove_history(web.loops[-1], entry["grove_history"], plants)
		web.loops[-1].age = 1000.0
		web.pond_is_encircled = web.pond_is_encircled or not entry["is_sigil"]
	web._update_company()
	web._update_hint()
	return true


func _from_pairs(pairs: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for pair in pairs:
		points.append(Vector2(float(pair[0]), float(pair[1])))
	return points


func valid_grove_history(history: Variant, final_flowers: Array[LightMember], plants: Array[Node2D]) -> bool:
	if not history is Array or history.size() < 2:
		return false
	var previous: Array[LightMember] = []
	for stage in history:
		if not stage is Array or stage.size() < 3:
			return false
		var flowers: Array[LightMember] = []
		for value in stage:
			if not (value is int or value is float) or value != int(value):
				return false
			var index := int(value)
			if index < 0 or index >= plants.size() or not plants[index] is LightMember or plants[index] in flowers:
				return false
			flowers.append(plants[index])
		if not previous.is_empty():
			if flowers.size() != previous.size() + 1:
				return false
			var follows_previous := false
			for index in range(flowers.size()):
				var without_new := flowers.duplicate()
				without_new.remove_at(index)
				if without_new == previous:
					follows_previous = true
					break
			if not follows_previous:
				return false
		previous = flowers
	return previous == final_flowers


func _restore_grove_history(loop: LightWeb.LightLoop, history: Array, plants: Array[Node2D]) -> void:
	loop.grove_history.clear()
	for indexes in history:
		var flowers: Array[LightMember] = []
		for index in indexes:
			flowers.append(plants[int(index)])
		var previous_path := loop.path
		loop.members = flowers
		loop.path = web._closed_path(flowers)
		loop.grove_history.append(flowers.duplicate())
		if loop.grove_history.size() == 1:
			web._ground.add_grove(loop, WorldQuery.of(web))
		else:
			web._ground.reshape_grove(loop, previous_path, WorldQuery.of(web))
	loop.colors = web._blend_along(loop.path, loop.members, true)
