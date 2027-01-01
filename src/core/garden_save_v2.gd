class_name GardenSaveV2
extends RefCounted
## One synchronous writer for the isolated v2 slot. No startup or scene side effects.

const PATH := GardenSnapshot.PATH
const BACKUP := PATH + ".backup"
const TEMP := PATH + ".tmp"

enum Status { MISSING, INVALID, UNSUPPORTED, IO_ERROR, PRIMARY, BACKUP }


class Result:
	var status: Status
	var model: GardenModel

	func _init(state: Status, garden: GardenModel = null) -> void:
		status = state
		model = garden

	func blocks_write() -> bool:
		return status in [Status.UNSUPPORTED, Status.IO_ERROR]


## Recovery is read-only. A newer primary must not look like an older playable garden.
func read(ground: GardenGround = null) -> Result:
	var primary := _candidate(PATH, ground)
	if primary.status in [Status.PRIMARY, Status.UNSUPPORTED]:
		return primary
	var backup := _candidate(BACKUP, ground)
	return primary if backup.status == Status.MISSING else backup


func write(model: GardenModel) -> bool:
	if model == null:
		return false
	# Check both slots on every save, even without a preceding read in this process.
	var ground := model._ground
	var primary := _candidate(PATH, ground)
	if primary.blocks_write() or _candidate(BACKUP, ground).blocks_write():
		return false
	var json := GardenSnapshot.to_json(model)
	var file := _open(TEMP, FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_string(json)
	file.flush()
	var error := file.get_error()
	file.close()
	if not stored or error != OK or _candidate(TEMP, ground, json).model == null:
		DirAccess.remove_absolute(TEMP)
		return false

	# Only a validated primary can displace the backup. If interrupted between
	# renames, the previous primary remains loadable at BACKUP.
	if primary.model != null and DirAccess.rename_absolute(PATH, BACKUP) != OK:
		DirAccess.remove_absolute(TEMP)
		return false
	if DirAccess.rename_absolute(TEMP, PATH) != OK:
		DirAccess.remove_absolute(TEMP)
		return false
	return true


func _candidate(path: String, ground: GardenGround, expected := "") -> Result:
	# Check for absence before opening. Platforms can report a generic open
	# error for a missing file. A directory or a failed read is never a fresh slot.
	if not FileAccess.file_exists(path):
		var directory := DirAccess.open("user://")
		if directory == null or directory.dir_exists(path.get_file()):
			return Result.new(Status.IO_ERROR)
		if not directory.file_exists(path.get_file()):
			return Result.new(Status.MISSING)
	var file := _open(path, FileAccess.READ)
	if file == null:
		return Result.new(Status.IO_ERROR)
	var length := file.get_length()
	var bytes := file.get_buffer(length)
	var error := file.get_error()
	file.close()
	if error != OK or bytes.size() != length:
		return Result.new(Status.IO_ERROR)
	if not expected.is_empty() and bytes != expected.to_utf8_buffer():
		return Result.new(Status.INVALID)
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return Result.new(Status.INVALID)
	var version: Variant = json.data.get("version")
	if (version is float or version is int) and version > GardenSnapshot.VERSION:
		return Result.new(Status.UNSUPPORTED)
	var model := GardenSnapshot.restore(json.data, ground)
	if model == null:
		return Result.new(Status.INVALID)
	return Result.new(Status.BACKUP if path == BACKUP else Status.PRIMARY, model)


func _open(path: String, mode: FileAccess.ModeFlags) -> FileAccess:
	return FileAccess.open(path, mode)
