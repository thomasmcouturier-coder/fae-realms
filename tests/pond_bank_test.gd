extends SceneTree
## Drive the scene adapter synchronously. Routed input has its own suite.

const BANK: PackedScene = preload("res://pond_bank.tscn")
const SHORE := Vector2(526, 292)
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_starters()
	_test_presentation()
	_test_attachments()
	_test_isolation()
	_test_pause()
	_test_lifecycle()
	if failures.is_empty():
		print("Pond bank tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _bank(offset := Vector2.ZERO) -> PondBank:
	var bank := BANK.instantiate() as PondBank
	bank.position = offset
	root.add_child(bank)
	return bank


func _test_starters() -> void:
	var bank := _bank()
	var garden := bank.model
	_check_geometry(bank)
	_check(bank.water is BankWater and bank.flora.view_for("flower") is FlowerView
		and bank.flora.view_for("tree") is BroadleafView, "illustrated water and both planted views")
	_check(bank.flora.view_for("seed") is Sprite2D and bank.flora.view_for("sapling") is Sprite2D,
		"both physical starters visible")
	_check(bank.interaction is BankInteraction and bank.guide is FieldGuide
		and bank.interaction.get_rect() == PondBank.BOUNDS, "local input covers the illustrated bank")
	_check(not bank.is_physics_processing() and not "inventory" in bank and not "fairy" in bank
		and not bank.has_method("_save_garden") and not bank.has_method("_open_garden"),
		"no live clearing services")
	_check(garden.owner_ids() == [GardenModel.STARTER_ROOT, "flower", "tree"], "only three owners")
	_check(garden.plant_ids() == ["flower", "tree"] and garden.source_ids() == ["seed", "sapling"],
		"no second red or extra material")
	_check(GardenSnapshot.capture(garden)["recovery"] == {"red": 0, "broadleaf": 0},
		"both starter lineages registered")
	_check(garden.discoveries().is_empty(), "no initial discoveries")
	_check(garden.plant_by_id("flower").position == Vector2(500, 222)
		and garden.plant_by_id("tree").position == Vector2(392, 290), "northwestern starters")
	for pair in [["flower", "red", "seed"], ["tree", "broadleaf", "sapling"]]:
		var plant := garden.plant_by_id(pair[0])
		var source := garden.source_by_id(pair[2])
		_check(plant.kind == pair[1] and plant.lifecycle.is_mature(), "established " + pair[1])
		_check(plant.lifecycle.ordinary_source_id == source.id and source.owner_id == plant.id
			and source.kind == plant.kind, "attached ordinary " + pair[2])
		for material in [plant, source]:
			_check(material.charge == 0.0 and material.traits.to_array() == [0.0, 0.0, 0.0, 0.0], "neutral material")
	for spot in [SHORE, Vector2(526, 266), Vector2(526, 299), Vector2(1139, 635)]:
		_check(garden.preview(garden.plan_planting("seed", spot)).accepted, "valid garden ground")
	for spot in [Vector2(526, 300), Vector2(526, 306), Vector2(608, 362)]:
		_check(garden.preview(garden.plan_planting("seed", spot)).reason == &"water", "water footprint")
	for spot in [Vector2(1141, 600), Vector2(100, 637)]:
		_check(garden.preview(garden.plan_planting("seed", spot)).reason == &"outside_bounds", "fixed bounds")
	var before := GardenSnapshot.capture(garden)
	for i in 20:
		bank._process(1.0)
	before["plants"][0]["charge"] = 1.0
	_check(GardenSnapshot.capture(garden) == before, "only the flower charges, occupied places earn no credit")
	bank.free()


# Loading the packed data belongs only in this consistency test. Never instantiate v1.
func _check_geometry(bank: PondBank) -> void:
	var live: SceneState = load("res://clearing.tscn").get_state()
	var pond := _properties(live, "Pond")
	var shape := _properties(live, "Pond/WaterShape")
	var store := _properties(live, "SeedStore")
	var water: Polygon2D = bank.get_node("Water")
	var polygon: PackedVector2Array = shape["polygon"]
	var expected := _transform(pond) * _transform(shape) * polygon
	_check(water.transform * water.polygon == expected, "all water vertices agree in garden space")
	_check(PondBank.STARTER_SITE == store["position"], "starter root occupies the old store site")


func _properties(scene: SceneState, path: String) -> Dictionary:
	for i in scene.get_node_count():
		if str(scene.get_node_path(i)).trim_prefix("./") == path:
			var properties := {}
			for j in scene.get_node_property_count(i):
				properties[scene.get_node_property_name(i, j)] = scene.get_node_property_value(i, j)
			return properties
	_check(false, "missing live node " + path)
	return {}


func _transform(properties: Dictionary) -> Transform2D:
	return Transform2D(properties.get("rotation", 0.0), properties.get("scale", Vector2.ONE),
		properties.get("skew", 0.0), properties.get("position", Vector2.ZERO))


func _test_presentation() -> void:
	var bank := _bank()
	var garden := bank.model
	var tree := bank.flora.view_for("tree") as BroadleafView
	var flower := bank.flora.view_for("flower") as FlowerView
	var before := GardenSnapshot.capture(garden)
	var plan := garden.plan_planting("seed", SHORE)
	for frame in 12:
		bank.flora.present(frame * 0.4, 0.5)
		bank.water.present(frame * 0.4)
	_check(GardenSnapshot.capture(garden) == before and garden.preview(plan).accepted,
		"presentation preserves all material data and ownership tokens")
	_check(tree.position == PondBank.BROADLEAF and tree.facing.x > 0 and tree.facing.y > 0
		and tree.projection().anchor == bank.ground.nearest_water(tree.position)
		and garden.shore_contact("tree") == Vector2.INF, "tree reflection is independent of grounding")
	bank._process(0.375)
	_check(is_equal_approx(flower.shown_charge, 0.5 / 32), "halfway between two committed charges")
	bank._process(2.5)
	_check(bank.clock.has_backlog() and flower.shown_charge == garden.plant_by_id("flower").charge,
		"snap to latest commitment with backlog")
	bank._process(0)
	_check(flower.shown_charge == garden.plant_by_id("flower").charge, "no rewind after batch drain")
	_check(bank.flora.view_for("flower") == flower and bank.flora.view_for("tree") == tree,
		"same view instances across steps")
	var pose := tree.projection()
	_check(garden.apply(garden.plan_planting("sapling", Vector2(310, 290))).accepted, "plant nearby tree")
	for i in 8:
		bank._process(1)
	_check(tree.projection().lean != pose.lean and tree.position == PondBank.BROADLEAF
		and garden.plant_by_id("tree").position == tree.position and garden.preview(plan).accepted,
		"new mature neighbour changes pose without moving roots or cancelling planting")
	bank.free()


func _test_attachments() -> void:
	var bank := _bank()
	var garden := bank.model
	var seed: WeakRef = weakref(bank.flora.view_for("seed"))
	_check(garden.add_walker("visitor") and garden.apply(garden.plan_transfer("seed", "visitor")).accepted,
		"walker takes the starter seed")
	_check(seed.get_ref() == null and bank.flora.view_for("seed") == null
		and garden.plant_by_id("flower").lifecycle.ordinary_source_id == "seed",
		"departed seed has no duplicate attached sprite")
	_check(garden.apply(garden.plan_transfer("seed", "flower")).accepted
		and bank.flora.view_for("seed") is Sprite2D, "return restores the attachment immediately")
	_check(garden.apply(garden.plan_planting("seed", SHORE)).accepted
		and bank.flora.view_for("seed") is FlowerView and bank.flora.view_for("seed").position == SHORE,
		"same ID switches from seed to rooted sprout without waiting for a tick")
	for i in 20:
		bank._process(1)
	var bead := bank.flora.view_for("grown/1")
	var child := bank.flora.view_for("grown/2")
	_check(bead is Sprite2D and child is Sprite2D and bead.position.distance_to(child.position) > 20,
		"dew and renewed seed occupy distinct places")
	_check(garden.add_owner("offstage") and garden.apply(garden.plan_transfer("grown/1", "offstage")).accepted
		and bank.flora.view_for("grown/1") == null and bank.flora.view_for("grown/2") == child,
		"removing one attachment preserves the other")
	var recovery := GardenModel.new(bank.ground)
	recovery.add_starter_root()
	for i in PlantLifecycle.RECOVERY_STEPS:
		recovery.advance_step()
	bank.flora.sync([], [recovery.source_by_id("grown/0"), recovery.source_by_id("grown/1")],
		bank.ground, PondBank.STARTER_SITE, true)
	bank.flora.present(0, 0)
	_check(bank.flora.view_for("grown/0").position.x < PondBank.STARTER_SITE.x
		and bank.flora.view_for("grown/1").position.x > PondBank.STARTER_SITE.x,
		"two independent recovery offers on the starter root")
	bank.free()


func _test_isolation() -> void:
	var first := _bank(Vector2(400, 100))
	var second := _bank()
	_check(first.ground != second.ground and first.model != second.model and first.clock != second.clock,
		"independent collaborators")
	_check(first.flora != second.flora and first.flora.view_for("tree") != second.flora.view_for("tree")
		and first.water.material != second.water.material, "independent views and shader parameters")
	_check(first.flora.view_for("seed").position == second.flora.view_for("seed").position
		and first.flora.projections() == second.flora.projections(), "offset leaves local artwork unchanged")
	var initial := GardenSnapshot.capture(second.model)
	_check(GardenSnapshot.capture(first.model) == initial, "same IDs and variation despite scene offset")
	var plan := first.model.plan_planting("seed", SHORE)
	_check(not second.model.apply(plan).accepted, "matching IDs do not share ownership tokens")
	_check(first.model.apply(plan).accepted, "garden coordinates ignore the scene offset")
	first._process(0.2)
	second._process(0.1)
	for i in 12:
		first._process(1)
	_check(first.model.source_by_id("grown/0") != null and GardenSnapshot.capture(second.model) == initial,
		"planting and renewal advance only the first garden")
	_check(first.clock.pending_seconds() > 0.19 and second.clock.pending_seconds() == 0.1,
		"each scene retains its own remainder")
	var refs := [weakref(first), weakref(first.model), weakref(first.clock), weakref(first.ground),
		weakref(first.flora), weakref(first.flora.view_for("tree")), weakref(first.water.material),
		weakref(first.interaction), weakref(first.guide)]
	first.free()
	for ref in refs:
		_check(ref.get_ref() == null, "freeing the bank releases its collaborators")
	_check(second.model.apply(second.model.plan_planting("seed", SHORE)).accepted, "other bank stays usable")
	second._process(0.15)
	_check(second.model.plant_by_id("seed").lifecycle.growth_steps == 1, "other bank completes its own step")
	second.free()


func _test_pause() -> void:
	var bank := _bank()
	_check(bank.is_processing() and bank.can_process(), "Godot schedules idle updates")
	bank.model.apply(bank.model.plan_planting("seed", SHORE))
	bank._process(0.2)
	paused = true
	_check(not bank.can_process(), "the tree suspends the frame adapter")
	paused = false
	_check(bank.can_process() and bank.clock.pending_seconds() == 0.2, "resume with the saved fraction")
	bank._process(0.05)
	_check(bank.model.plant_by_id("seed").lifecycle.growth_steps == 1, "only active seconds count")
	bank.free()


func _test_lifecycle() -> void:
	var bank := _bank()
	var garden := bank.model
	_check(garden.apply(garden.plan_planting("seed", SHORE)).accepted, "plant the starter seed")
	for i in 7:
		bank._process(1)
	bank._process(0.99)
	_check(garden.plant_by_id("seed").lifecycle.growth_steps == 31, "growing just before 8 seconds")
	var data: Variant = JSON.parse_string(GardenSnapshot.to_json(garden))
	var restored := GardenSnapshot.restore(data, bank.ground)
	_check(restored != null and GardenSnapshot.capture(restored) == GardenSnapshot.capture(garden),
		"committed partial growth and renewal survive JSON")
	bank._process(0.01)
	_check(garden.plant_by_id("seed").lifecycle.is_mature(), "mature at 8 seconds")
	for i in 3:
		bank._process(1)
	bank._process(0.99)
	_check(garden.source_ids() == ["sapling"], "parent still renewing")
	bank._process(0.01)
	_check(garden.plant_by_id("flower").lifecycle.ordinary_source_id == "grown/0", "parent renews at 12 seconds")
	bank._process(1.49)
	_check(garden.source_ids() == ["sapling", "grown/0"], "no early bead at step 53")
	bank._process(0.01)
	var bead := garden.source_by_id("grown/1")
	_check(bead != null and bead.kind == "dew" and bead.owner_id == "seed", "shore dew at 13.5 seconds")
	for i in 6:
		bank._process(1)
	bank._process(0.49)
	_check(garden.plant_by_id("seed").lifecycle.renewal_steps == 47, "new plant still renewing")
	bank._process(0.01)
	_check(garden.plant_by_id("seed").lifecycle.ordinary_source_id == "grown/2", "first offspring at 20 seconds")
	var expected := GardenSnapshot.capture(garden)
	bank.free()

	if restored != null:
		var clock := GardenClock.new(restored)
		_check(clock.pending_seconds() == 0, "reopen starts at the last completed step")
		for i in 49:
			clock.advance(GardenModel.STEP_SECONDS)
		_check(GardenSnapshot.capture(restored) == expected, "same outcome after reopening on step 31")
	for fps: int in [30, 60, 120]:
		var other := _bank()
		other.model.apply(other.model.plan_planting("seed", SHORE))
		for frame in 20 * fps:
			other._process(1.0 / fps)
		_check(GardenSnapshot.capture(other.model) == expected, "identical history at %d FPS" % fps)
		other.free()
	var hitched := _bank()
	hitched.model.apply(hitched.model.plan_planting("seed", SHORE))
	for delta in [0.125, 15.75, 0.025, 0.1, 1, 1, 1, 1, 0, 0, 0, 0]:
		hitched._process(delta)
	_check(GardenSnapshot.capture(hitched.model) == expected, "catch-up preserves order, IDs and variation")
	hitched.free()
