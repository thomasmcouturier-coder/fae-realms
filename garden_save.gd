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
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path, path + ".backup") != OK:
		return false
	return DirAccess.rename_absolute(path + ".new", path) == OK


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".backup")


## Returns an empty dictionary if neither the garden nor its backup can be read.
static func read(path: String) -> Dictionary:
	for candidate: String in [path, path + ".backup"]:
		if not FileAccess.file_exists(candidate):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(candidate)) != OK or not json.data is Dictionary:
			continue
		var garden: Dictionary = json.data
		if garden.get("version") == float(VERSION) and garden.get("plants") is Array:
			return garden
	return {}


## Moves the garden out of the way without deleting it.
static func set_aside(path: String, label: String) -> bool:
	for ending: String in ["", ".backup"]:
		if FileAccess.file_exists(path + ending):
			var target: String = path.get_basename() + "_" + label + "." + path.get_extension() + ending
			if DirAccess.rename_absolute(path + ending, target) != OK:
				return false
	return true
