extends SceneTree
## Exercise the real user:// names only in a fresh child process with disposable app data.

const PATH := "user://garden_v2.json"
const BACKUP := PATH + ".backup"
const TEMP := PATH + ".tmp"
const LEGACY := ["user://garden.json", "user://garden.json.backup"]
const Status := GardenSaveV2.Status

var ground := GardenGround.new(Rect2(0, 0, 950, 600), PackedVector2Array([
	Vector2(40, 350), Vector2(900, 350), Vector2(900, 490), Vector2(40, 490),
]))
var traits := TraitVector.new(0.125, 0.25, 0.5, 1)
var failures: Array[String] = []
var store := TracedSave.new()


class TracedSave extends GardenSaveV2:
	var opened: Array[String] = []
	var corrupt_stage := false

	func _open(path: String, mode: FileAccess.ModeFlags) -> FileAccess:
		opened.append(path)
		if corrupt_stage and path == TEMP and mode == FileAccess.READ:
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string("{")
			file.close()
		return super._open(path, mode)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] != "--isolated-v2":
		_run_isolated()
		return
	if not args[1].get_file().begins_with("garden-save-v2") or not OS.get_user_data_dir().begins_with(args[1] + "/"):
		push_error("FAIL: user:// is outside the disposable test directory")
		quit(1)
		return
	for path: String in LEGACY:
		_put(path, "untouched " + path)
	_check(store.read(ground).status == Status.MISSING, "v1 alone is a fresh v2 slot")
	_test_round_trip()
	_test_write_failures()
	_test_recovery()
	_test_future()
	for path: String in LEGACY:
		_check(path not in store.opened and _text(path) == "untouched " + path, "no v1 access " + path)
	_check(TEMP in store.opened and BACKUP in store.opened and PATH in store.opened, "trace all slot files")
	if failures.is_empty():
		print("Garden v2 disk tests passed.")
	quit(int(not failures.is_empty()))


func _run_isolated() -> void:
	var sandbox := DirAccess.create_temp("garden-save-v2")
	if sandbox == null:
		push_error("FAIL: could not create an isolated user directory")
		quit(1)
		return
	var directory := sandbox.get_current_dir()
	for variable in ["APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME"]:
		OS.set_environment(variable, directory)
	var output := []
	var code := OS.execute(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://").trim_suffix("/"),
		"--script", get_script().resource_path, "--", "--isolated-v2", directory,
	], output, true)
	for line in output:
		print(line)
	quit(int(code != 0))


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		push_error("FAIL: " + description)


func _put(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null and file.store_string(contents), "write fixture " + path)
	if file != null:
		file.close()


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _garden() -> GardenModel:
	var g := GardenModel.new(ground)
	# Give one visitor a head start. The other four stay dormant through replay.
	for i in 5:
		var id := "red%d" % i
		_check(g.add_plant(id, "red", traits, 0.125, i, Vector2(600 + i * 55, 330))
			and g.add_source(id + "seed", id, "red", traits, 0.05, i)
			and g.add_walker(id + "walker")
			and g.apply(g.plan_transfer(id + "seed", id + "walker")).accepted, "register " + id)
		if i == 0:
			for tick in 10:
				_check(g.advance_step(), "age the first visitor")
	for i in WalkerState.DORMANT_LIMIT - 10:
		_check(g.advance_step(), "age shore visitors")

	var oak := Vector2(460, 150)
	_check(g.add_plant("oak", "broadleaf", traits, 1, 1, oak, true)
		and g.add_plant("a", "red", traits, 1, 0, oak + Vector2(-90, 0))
		and g.add_plant("b", "red", traits, 1, 0, oak + Vector2(90, 0))
		and g.add_plant("c", "moonbell", traits, 1, 0, oak + Vector2(0, 90)), "awake two-loop tree")
	g._plants.oak.vine_light = 0.75321987654321
	g._plants.oak.vine_kind = Botany.climber(1, true)
	g.discover(g._plants.oak.vine_kind)
	_check(g.add_plant("luna", "moonbell", traits, 1, 0, Vector2(365, 325))
		and g.add_plant("sol", "red", traits, 1, 0, Vector2(310, 249))
		and g.add_source("pearl", "sol", "dew", traits, 0, 0), "shore blooms and pearl")

	# Pre-10G snapshots share the same disk format but have no weather or gated draws.
	var gated := g.has_method("cloud_cycle")
	if gated:
		var data := GardenSnapshot.capture(g)
		# Start just before the first winning dusk with an older mixed-pool patch.
		data.weather.tick = 1791
		data.undergrowth.append({
			"id": "mixed", "kind": "flower_grass", "zone": "meadow", "position": [722, 161],
			"variation_seed": 17, "traits": traits.to_array(), "charge": 0.25, "growth_steps": 40,
			"colony": false, "revision": 1, "context": {
				"local_charge": 0.127456789012345, "has_sol_luna_pair": false,
				"distinct_circuit_count": 0, "tree_age_stage": 0, "is_night_or_reflected": true,
				"has_pine_link": false, "has_nearby_dew_pearl": false,
			},
		})
		data.discoveries.append("flower_grass")
		g = GardenSnapshot.restore(data, ground)
	_check(g != null and g.advance_step(), "publish the last approach and the next dew increment")
	if g == null:
		return null
	if gated:
		_check(g.add_owner("nursery") and g.add_source("pad", "nursery", "red", traits, 0.25, 12),
			"seed for the revision 2 waterlily")
		g._weave(g._sources.pad, Vector2(300, 324))
		_check(g.apply(g.plan_transplant("oak", Vector2(140, 120))).accepted
			and g.apply(g.plan_transplant("sol", Vector2(160, 210))).accepted, "close the historical gates")
		var snapshot := GardenSnapshot.capture(g)
		_check(snapshot.weather.nacreous and g.knows("nacreous_clouds") and g.knows("ghost_waterlily")
			and g.knows("variegated_porcelain_berry") and snapshot.undergrowth[0].revision == 1
			and snapshot.undergrowth[1].revision == 2 and snapshot.undergrowth[1].has("water_anchor"),
			"10G cloud, two Mythic discoveries, historical bough and mixed selector revisions")
	_check(g.walker_by_id("red0walker").activity == WalkerState.Activity.TO_POND
		and g.walker_by_id("red1walker").dormant_steps > 0
		and g.plant_by_id("luna").condensation > 0 and g.plant_by_id("oak").awake,
		"pond approach, dormancy, creeping dew and wakefulness are all live")
	return g


func _test_round_trip() -> void:
	var g := _garden()
	if g == null:
		return
	var first := GardenSnapshot.to_json(g)
	_check(store.write(g) and not FileAccess.file_exists(BACKUP) and not FileAccess.file_exists(TEMP)
		and _text(PATH) == first and "f64:9a9999999999a93f" in first, "exact little-endian 0.05 and snapshot")
	var loaded := store.read(ground)
	_check(loaded.status == Status.PRIMARY and loaded.model != null
		and GardenSnapshot.to_json(loaded.model) == first, "byte-identical Book, gates, weather and electrical values")
	if loaded.model == null:
		return
	var ripples := []
	loaded.model.sublimated.connect(func(id, shore): ripples.append([id, shore]))
	for i in 8:
		_check(g.advance_step() and loaded.model.advance_step()
			and GardenSnapshot.to_json(loaded.model) == GardenSnapshot.to_json(g), "exact replay step %d" % i)
	_check(ripples == [["red0seed", Vector2(600, 350)]], "exactly one sublimation after restore")
	_check(store.write(g) and _text(BACKUP) == first and _text(PATH) == GardenSnapshot.to_json(g),
		"rotate the previous complete garden")


func _test_write_failures() -> void:
	var before := [_text(PATH), _text(BACKUP)]
	var g := GardenModel.new(ground)
	_check(DirAccess.make_dir_absolute(TEMP) == OK, "block the staging path")
	_check(not store.write(g) and [_text(PATH), _text(BACKUP)] == before, "failed open keeps both generations")
	_check(DirAccess.remove_absolute(TEMP) == OK, "release staging path")
	store.corrupt_stage = true
	_check(not store.write(g) and [_text(PATH), _text(BACKUP)] == before, "truncated write cannot rotate")
	store.corrupt_stage = false
	g._next_planting_order = -1
	_check(not store.write(g) and [_text(PATH), _text(BACKUP)] == before and not FileAccess.file_exists(TEMP),
		"well-formed staged JSON must also pass snapshot validation")


func _test_recovery() -> void:
	var good := _text(BACKUP)
	var broken: Dictionary = JSON.parse_string(good)
	broken.sources[0].owner_id = "missing"
	for damage: String in [good.left(80), JSON.stringify(broken), ""]:
		_put(PATH, damage)
		var recovered := store.read(ground)
		_check(recovered.status == Status.BACKUP and GardenSnapshot.to_json(recovered.model) == good
			and _text(PATH) == damage and _text(BACKUP) == good, "read-only fallback on damaged primary")
		if recovered.model == null:
			return
		store.corrupt_stage = true
		_check(not store.write(recovered.model) and _text(PATH) == damage and _text(BACKUP) == good,
			"failed recovery save keeps the only good copy")
		store.corrupt_stage = false
		_check(recovered.model.discover("recovered") and store.write(recovered.model)
			and _text(PATH) == GardenSnapshot.to_json(recovered.model) and _text(BACKUP) == good,
			"repair without rotating damage")
	var previous := _text(PATH)
	_put(TEMP, good)
	_check(DirAccess.rename_absolute(PATH, BACKUP) == OK, "interrupt between renames")
	var result := store.read(ground)
	_check(result.status == Status.BACKUP and GardenSnapshot.to_json(result.model) == previous,
		"missing primary falls back to the last commit, ignoring stale staging")
	_check(store.write(GardenModel.new(ground)) and _text(BACKUP) == previous and not FileAccess.file_exists(TEMP),
		"successful retry keeps the recovered generation")
	var newest := GardenSnapshot.to_json(GardenModel.new(ground))
	_check(store.write(result.model) and _text(BACKUP) == newest and _text(PATH) == previous,
		"after successful repair the next save resumes ordinary rotation")


func _test_future() -> void:
	var current := _text(PATH)
	var backup := _text(BACKUP)
	var future := '{"version":3,"unknown":["later"]}'
	_put(PATH, future)
	_check(store.read(ground).status == Status.UNSUPPORTED, "no downgrade to an older valid backup")
	var fresh := TracedSave.new()
	_check(not store.write(GardenModel.new(ground)) and not fresh.write(GardenModel.new(ground))
		and fresh.opened == [PATH] and _text(PATH) == future and _text(BACKUP) == backup,
		"autosave and fresh writers respect future primary")
	_put(PATH, current)
	_put(BACKUP, future)
	_check(store.read(ground).status == Status.PRIMARY and not store.write(GardenModel.new(ground))
		and _text(PATH) == current and _text(BACKUP) == future, "rotation cannot overwrite a future backup")
	_put(PATH, "{")
	_check(store.read(ground).status == Status.UNSUPPORTED and not store.write(GardenModel.new(ground))
		and _text(PATH) == "{" and _text(BACKUP) == future, "protect the only remaining future save")
	_put(BACKUP, "[]")
	var invalid := store.read(ground)
	_check(invalid.status == Status.INVALID and invalid.model == null, "no partially restored garden when both fail")
