extends "res://tests/pond_bank_input_test.gd"
## F5 exercises the actual inherited scene, routed GUI and disposable user:// files.

const SCENE := preload("res://clearing.tscn")
const PATH := GardenSaveV2.PATH
const BACKUP := GardenSaveV2.BACKUP
const Status := GardenSaveV2.Status
const LEGACY := ["user://garden.json", "user://garden.json.backup"]
const PINE := Vector2(132, 214)

var cues: Array[StringName] = []


class FailReplacement extends GardenSaveV2:
	var attempts := 0

	func write(model: GardenModel) -> bool:
		attempts += 1
		return attempts == 1 and super.write(model)


func _initialize() -> void:
	if preload("res://tests/isolated_profile.gd").ready(self):
		create_timer(30).timeout.connect(func(): push_error("FAIL: integration timeout"); quit(1))
		_run.call_deferred()


func _open() -> GardenClearing:
	var world := SCENE.instantiate() as GardenClearing
	world.audio_cue.connect(func(event: AudioCueEvent):
		_check(event.position.is_finite(), "cue has a garden position")
		cues.append(event.cue))
	root.add_child(world)
	world.set_process(false)
	return world


func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null and file.store_string(text), "write fixture " + path)
	file.close()


func _advance(world: GardenClearing, ticks: int) -> void:
	for tick in ticks:
		world._process(GardenModel.STEP_SECONDS)


func _source(g: GardenModel, kind: String, owner: String) -> String:
	for id in g.source_ids():
		var source := g.source_by_id(id)
		if source.kind == kind and source.owner_id == owner:
			return id
	return ""


func _test_first_start() -> GardenClearing:
	_check(not FileAccess.file_exists(PATH) and not FileAccess.file_exists(BACKUP)
		and not FileAccess.file_exists(GardenSaveV2.TEMP), "clean disposable profile")
	var world := _open()
	_check(load(ProjectSettings.get_setting("application/run/main_scene")) == SCENE, "F5 points to the clearing")
	_check(world.load_status == Status.MISSING and world.clock != null and world._is_saving, "first start")
	for legacy in ["Fairy", "LightWeb", "SeedStore", "Interface/PlantingPanel", "FlowerSeed", "WalkingSeeds"]:
		_check(not world.has_node(legacy), "retired " + legacy)
	var g := world.model
	_check(g.plant_ids() == ["flower", "tree"] and g.plant_by_id("flower").lifecycle.is_mature()
		and not g.plant_by_id("tree").awake and g.source_by_id("sapling").owner_id == "tree"
		and g.chronicle.entries.is_empty() and cues.is_empty(), "quiet starters")
	var initial := GardenSnapshot.to_json(g)
	_check(FileAccess.file_exists(PATH) and FileAccess.get_file_as_string(PATH) == initial
		and not FileAccess.file_exists(BACKUP) and world.guide.chronicle._notice.is_empty(),
		"fresh clearing saves before the first tick without a warning")
	_click(world.flora.source_anchor("seed"))
	_click(WET)
	_check(g.chronicle.entries.is_empty() and world.interaction.selected_id == "seed", "refusal stays quiet")
	_click(SHORE)
	_check(g.chronicle.entries == ["plant/red"], "commit via real input")
	_advance(world, 19)
	_check(FileAccess.file_exists(PATH) and FileAccess.get_file_as_string(PATH) == initial
		and not FileAccess.file_exists(BACKUP), "no early rotation")
	_advance(world, 1)
	var saved := GardenSnapshot.to_json(g)
	_check(FileAccess.get_file_as_string(PATH) == saved and FileAccess.file_exists(BACKUP)
		and FileAccess.get_file_as_string(BACKUP) == initial, "exact five-second autosave")
	world.free()
	world = _open()
	_check(world.load_status == Status.PRIMARY and world._is_saving
		and GardenSnapshot.to_json(world.model) == saved, "F5 reloads the autosave without a close notification")
	return world


func _run() -> void:
	var world := _test_first_start()
	for path: String in LEGACY:
		_put(path, "personal v1 " + path)
	var g := world.model
	_advance(world, 12)
	_check(g.shore_contact("seed").is_finite() and cues == [&"bud"] and world._feedback._sparks.size() == 1,
		"first violet bud with a ripple and audio hook")
	_advance(world, 22)
	_check(cues == [&"bud", &"dew"], "pearl follows shore contact")
	_click(world.flora.source_anchor(_source(g, "dew", "seed")))
	_click(PondBank.BROADLEAF)
	_check(g.plant_by_id("tree").awake and cues.count(&"awake") == 1, "awaken by offering at roots")
	_advance(world, 60)
	_check(cues.count(&"walk") == 1 and cues.count(&"dew") == 1, "one departure and no repeated dew cue")
	_test_woodland(world)
	_test_chronicle(world)
	var exact := GardenSnapshot.to_json(g)
	world.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(FileAccess.get_file_as_string(PATH) == exact, "close saves immediately")
	world.free()
	cues.clear()
	world = _open()
	_check(world.load_status == Status.PRIMARY and GardenSnapshot.to_json(world.model) == exact
		and world._feedback._sparks.is_empty() and cues.is_empty(), "exact reopen without replaying ceremonies")
	_check(world.flora.view_for("sapling") is BroadleafView and world.model.spawn_context(PINE).has_pine_link,
		"restore planted terrain and views")
	_check(g.advance_step() and world.model.advance_step()
		and GardenSnapshot.to_json(g) == GardenSnapshot.to_json(world.model), "same next step")
	world._sync(true)
	_check(world.model.discover("cotton_grass", SHORE) and world.model.discover(Botany.IRIS, SHORE),
		"later Book entries")
	world._sync(true)
	_check(cues.is_empty() and world.model.chronicle.entries.count("move/broadleaf") == 25,
		"no firsts after eviction or reload")
	_check(world._save_garden(), "make a backup")
	world.free()
	_put(PATH, "{")
	world = _open()
	_check(world.load_status == Status.BACKUP and GardenSnapshot.to_json(world.model) == exact
		and FileAccess.get_file_as_string(BACKUP) == exact, "recovery preserves the good copy")
	_test_reset(world)
	world.free()
	_test_saved_pine()
	_test_earlier_v2()
	_test_legacy_ivy()
	_test_protection()
	_test_first_write_retry()
	for path: String in LEGACY:
		_check(FileAccess.get_file_as_string(path) == "personal v1 " + path, "untouched v1 " + path)
	if failures.is_empty():
		print("Clearing v2 tests passed.")
	quit(int(not failures.is_empty()))


func _test_woodland(world: GardenClearing) -> void:
	var g := world.model
	_click(world.flora.source_anchor("sapling"))
	_click(Vector2(940, 330))
	_check(g.plant_by_id("sapling") != null, "broadleaf planted")
	_check(not g.has_viable_lineage("pine") and not g._recovery.has("pine"), "no pine offer before storms")
	_check(g.add_plant("pair1", "red", traits, 1, 1, PINE + Vector2(64, 0))
		and g.add_plant("pair2", "red", traits, 1, 2, PINE + Vector2(128, 0)), "dry linked flowers")
	_check(g.spawn_context(PINE).has_pine_link and Botany.habitat(world.ground, g._circuit(), PINE) == Botany.NEEDLES,
		"fixed conifers still shelter Ghost-Pipes")
	_weave(world, "ghost_pipe", PINE)
	_weave(world, "poppy", Vector2(625, 144))
	_check(cues.count(&"mythic") == 1 and cues.count(&"rare") == 1, "first Mythic and Rare each have a cue")


func _weave(world: GardenClearing, kind: String, point: Vector2) -> void:
	var g := world.model
	var zone := Botany.habitat(world.ground, g._circuit(), point)
	var context := g.spawn_context(point)
	for variant in 4096:
		if g._patches.weighted(zone, point, variant, 0.25, context, Vector2.INF, Botany.REVISION, g.discoveries()) == kind:
			g.add_owner("nursery")
			_check(g.add_source(kind, "nursery", "red", traits, 0.25, variant), "seed for " + kind)
			g._weave(g._sources[kind], point)
			world._sync(true)
			_check(g.knows(kind) and world.flora.has_cluster(kind), "live patch and Book " + kind)
			return
	_check(false, "no eligible draw for " + kind)


func _test_chronicle(world: GardenClearing) -> void:
	var book := world.model.chronicle
	var panel := world.guide.chronicle
	_check(book.seen.size() == 6 and "mythic/ghost_pipe" in book.entries and "rare/poppy" in book.entries,
		"genuine discoveries and firsts")
	_check(panel._panel.position.y == 487 and panel._panel.get_rect().end.y == 610, "38 px below the log")
	_click(Vector2(95, 505))
	_check(panel.folded and world.interaction.selected_id.is_empty(), "fold without garden click")
	for i in 28:
		var target := Vector2(940 + i % 2 * 20, 322)
		_check(world.model.apply(world.model.plan_transplant("sapling", target)).accepted, "commit a move")
	_check(book.entries.size() == 25 and book.entries[0] == "move/broadleaf" and panel._unread,
		"evict oldest without clearing firsts, light folded tab")
	_click(Vector2(81, 590))
	_click(Vector2(421, 507))
	_check(not panel.folded and panel._offset > 0, "browse older entries")
	_move(Vector2(660, 160))
	panel._process(10.0)
	_check(panel._panel.modulate.a > 0.65 and panel._panel.modulate.a < 0.8, "gentle fade")
	var bad := GardenSnapshot.capture(world.model)
	bad.chronicle.entries.append("move/pine")
	_check(GardenSnapshot.restore(bad, world.ground) == null and book.entries.size() == 25, "bounded detached snapshot")
	bad = GardenSnapshot.capture(world.model)
	bad.chronicle.entries[0] = "plant/unknown"
	_check(GardenSnapshot.restore(bad, world.ground) == null, "invalid chronicle key")
	bad = GardenSnapshot.capture(world.model)
	bad.chronicle.seen.append("walk")
	_check(GardenSnapshot.restore(bad, world.ground) == null, "duplicate first flag")


func _test_reset(world: GardenClearing) -> void:
	var before := world.model
	var saved := GardenSnapshot.to_json(before)
	_check(DirAccess.make_dir_absolute(GardenSaveV2.TEMP) == OK, "block staging")
	_click(Vector2(1050, 33))
	_check(world._dialog.visible, "New garden asks before replacing")
	world._dialog.hide()
	world._dialog.confirmed.emit()
	_check(world.model == before and GardenSnapshot.to_json(world.model) == saved, "blocked save keeps live garden")
	_check(DirAccess.remove_absolute(GardenSaveV2.TEMP) == OK, "release staging")
	var failing := FailReplacement.new()
	world.saves = failing
	_check(not world.new_garden() and failing.attempts == 2 and world.model == before
		and FileAccess.get_file_as_string(PATH) == saved,
		"second write failure keeps the live garden and first save")
	world.saves = GardenSaveV2.new()
	_check(world.new_garden() and world.model != before and world.model.chronicle.entries.is_empty()
		and not world.flora.has_cluster("ghost_pipe") and not world.carpet.visible
		and world.model.plant_ids() == ["flower", "tree"] and FileAccess.get_file_as_string(BACKUP) == saved
		and FileAccess.get_file_as_string(PATH) == GardenSnapshot.to_json(world.model), "guarded fresh garden")
	_click(world.flora.source_anchor("seed"))
	_click(SHORE)
	_check(world.model.chronicle.entries == ["plant/red"], "input rebinds once after reset")


func _test_saved_pine() -> void:
	var bank := _bank()
	var g := bank.model
	# A 3C.2 save with its first pine still at the root must remain loadable.
	g._recovery["pine"] = 0
	var id := g._produce("pine", GardenModel.STARTER_ROOT, null)
	_check(GardenSaveV2.new().write(g), "save older pine offer")
	bank.free()
	var world := _open()
	g = world.model
	_check(world.load_status == Status.PRIMARY and g.source_by_id(id) != null
		and not world.flora.source_anchor(id).is_finite()
		and not g.apply(g.plan_planting(id, PINE)).accepted, "retain but defer old pine sapling")
	world.free()
	bank = _bank()
	g = bank.model
	g._recovery["pine"] = 0
	_check(g.add_plant("old_pine", "pine", traits, 0, 22, Vector2(280, 108))
		and GardenSaveV2.new().write(g), "older planted pine")
	bank.free()
	world = _open()
	_advance(world, PlantLifecycle.RENEWAL_STEPS)
	_check(world.flora.view_for("old_pine") is PineView and _source(world.model, "pine", "old_pine").is_empty(),
		"existing pine survives without issuing new saplings")
	world.free()


func _test_earlier_v2() -> void:
	var bank := _bank()
	_check(bank.model.apply(bank.model.plan_planting("seed", SHORE)).accepted, "prepare earlier bank")
	for i in 54:
		bank._process(GardenModel.STEP_SECONDS)
	_check(bank.model.chronicle == null and GardenSaveV2.new().write(bank.model), "pre-Chronicle snapshot")
	bank.free()
	cues.clear()
	var world := _open()
	_check(world.load_status == Status.PRIMARY and "bud" in world.model.chronicle.seen
		and "dew" in world.model.chronicle.seen and world.model.chronicle.entries.is_empty()
		and cues.is_empty(), "earlier v2 gets no invented log lines or retroactive cues")
	_check(world._save_garden(), "publish upgraded v2")
	world.free()


func _test_legacy_ivy() -> void:
	var bank := _bank()
	var data := GardenSnapshot.capture(bank.model)
	data.chronicle = {"entries": ["rare/climbing_ivy"], "seen": ["rare"]}
	_check(GardenSnapshot.restore(data, bank.ground) == null, "historical ivy requires its discovery")
	data.discoveries.append("climbing_ivy")
	for key in ["rare/unknown", "rare/yarrow", "mythic/climbing_ivy"]:
		data.chronicle.entries[0] = key
		_check(GardenSnapshot.restore(data, bank.ground) == null, "reject false first " + key)
	data.chronicle.entries[0] = "rare/climbing_ivy"
	bank.free()
	var saved := JSON.stringify(data)
	_put(PATH, saved)
	_put(BACKUP, saved)
	cues.clear()
	var world := _open()
	_check(world.load_status == Status.PRIMARY and world._is_saving and cues.is_empty()
		and world.model.chronicle.capture() == data.chronicle, "open historical ivy without replay")
	_check(world._save_garden() and FileAccess.get_file_as_string(BACKUP) == saved, "rotate valid ivy primary")
	world.free()
	_put(PATH, "{")
	world = _open()
	_check(world.load_status == Status.BACKUP and world._is_saving and world._save_garden()
		and world.model.chronicle.capture() == data.chronicle, "recover from historical ivy backup")
	world.free()
	world = _open()
	_check(world.load_status == Status.PRIMARY and world.model.chronicle.capture() == data.chronicle
		and cues.is_empty(), "ivy history survives rewrite and reopen")
	world.free()


func _test_protection() -> void:
	var future := '{"version":3}'
	_put(PATH, future)
	var world := _open()
	_advance(world, 24)
	world.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(not world._is_saving and not world.new_garden() and FileAccess.get_file_as_string(PATH) == future,
		"future save survives periodic, close and New Garden attempts")
	world.free()
	_put(PATH, "{")
	_put(BACKUP, "[]")
	world = _open()
	_advance(world, 20)
	world.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(world.load_status == Status.INVALID and not world._is_saving
		and FileAccess.get_file_as_string(PATH) == "{" and FileAccess.get_file_as_string(BACKUP) == "[]",
		"no fresh write, autosave or close save over two damaged generations")
	world.free()


func _test_first_write_retry() -> void:
	_check(DirAccess.remove_absolute(PATH) == OK and DirAccess.remove_absolute(BACKUP) == OK
		and DirAccess.make_dir_absolute(GardenSaveV2.TEMP) == OK, "block only the initial stage")
	var world := _open()
	_check(world.load_status == Status.MISSING and world._is_saving and not FileAccess.file_exists(PATH)
		and world.guide.chronicle._notice.contains("try again"), "failed first write keeps autosave active")
	_check(DirAccess.remove_absolute(GardenSaveV2.TEMP) == OK, "allow retry")
	_advance(world, 20)
	_check(FileAccess.get_file_as_string(PATH) == GardenSnapshot.to_json(world.model), "retry writes live progress")
	world.free()
