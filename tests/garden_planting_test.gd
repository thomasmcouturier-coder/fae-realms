extends SceneTree
## Read the existing polygon as data without constructing any nodes.

const BANK := Vector2(526, 292)
const INLAND := Vector2(500, 222)
const TREE := Vector2(392, 290)

var ground: GardenGround
var failures: Array[String] = []


func _initialize() -> void:
	_test_ground()
	_test_bank()
	if failures.is_empty():
		print("Garden planting tests passed.")
	quit(0 if failures.is_empty() else 1)


func _test_ground() -> void:
	var bounds := Rect2(0, 0, 400, 400)
	var square := PackedVector2Array([Vector2(100, 100), Vector2(200, 100), Vector2(200, 200), Vector2(100, 200)])
	var terrain := GardenGround.new(bounds, square)
	square.clear()
	_check(terrain.refusal(Vector2(88, 150), 12.0) == &"water", "touching the closing edge counts as water")
	_check(terrain.refusal(Vector2(87.9, 150), 12.0).is_empty(), "just beyond the footprint is dry")
	_check(terrain.refusal(Vector2(92, 92), 12.0) == &"water", "footprint clips a pond corner")
	var missing := GardenGround.new(bounds, square)
	_check(not missing.refusal(Vector2(150, 150), 12.0).is_empty(), "missing geometry cannot authorize placement")


func _test_bank() -> void:
	var scene: SceneState = load("res://clearing.tscn").get_state()
	var pond: Vector2 = _property(scene, &"Pond", &"position")
	var polygon: PackedVector2Array = _property(scene, &"WaterShape", &"polygon")
	ground = GardenGround.new(Rect2(0, 0, 1152, 648), Transform2D(0.0, pond) * polygon)
	_test_placement()
	_test_commit()
	_test_competition()
	_test_ownership()
	_test_snapshots()


func _property(scene: SceneState, node_name: StringName, key: StringName) -> Variant:
	for i in scene.get_node_count():
		if scene.get_node_name(i) == node_name:
			for j in scene.get_node_property_count(i):
				if scene.get_node_property_name(i, j) == key:
					return scene.get_node_property_value(i, j)
	_check(false, "missing fixture property " + node_name + "." + key)
	return null


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _garden() -> GardenModel:
	var model := GardenModel.new(ground)
	var traits := TraitVector.new(0.5, 0.25, 0.125, 1.0)
	_check(model.add_plant("parent", "red", traits, 0.0, 2, INLAND), "starting flower")
	_check(model.add_plant("tree", "broadleaf", traits, 0.0, 3, TREE), "starting broadleaf")
	_check(model.add_source("seed", "parent", "red", traits, 0.0, 0xffffffff), "ripe red")
	_check(model.add_source("sapling", "tree", "broadleaf", traits, 0.0, 4), "sapling")
	_check(model.add_source("bud", "parent", "moonbell", traits, 0.0, 5), "moonbell")
	_check(model.add_source("drop", "tree", "dew", traits, 0.0, 6), "held dew")
	_check(model.add_walker("walker"), "independent owner")
	return model


func _refused(model: GardenModel, action: GardenModel.Action, reason: StringName) -> void:
	var before := GardenSnapshot.capture(model)
	_check(model.preview(action).reason == reason, "preview refuses " + reason)
	var result := model.apply(action)
	_check(not result.accepted and result.reason == reason and result.changed_ids.is_empty(), "refuse " + reason)
	_check(GardenSnapshot.capture(model) == before, "no changes after " + reason)


func _test_placement() -> void:
	var model := _garden()
	for spot in [BANK, Vector2(526, 266), Vector2(526, 299), Vector2(1100, 600), Vector2(12, 12)]:
		_check(model.preview(model.plan_planting("seed", spot)).accepted, "open ground without reach limit")
	for spot in [Vector2(526, 306), Vector2(608, 362), Vector2(526, 300)]:
		_refused(model, model.plan_planting("seed", spot), &"water")
	_refused(model, model.plan_planting("sapling", BANK), &"water")
	for spot in [Vector2(11, 15), Vector2(1141, 50), Vector2(NAN, 100), Vector2(100, INF)]:
		_refused(model, model.plan_planting("seed", spot), &"outside_bounds")
	_refused(model, model.plan_planting("sapling", Vector2(31, 100)), &"outside_bounds")
	_refused(model, model.plan_planting("seed", INLAND + Vector2(23, 0)), &"occupied")
	_refused(model, model.plan_planting("seed", TREE + Vector2(43, 0)), &"occupied")
	_refused(model, model.plan_planting("sapling", TREE - Vector2(63, 0)), &"occupied")
	_check(model.preview(model.plan_planting("seed", TREE + Vector2(44, 0))).accepted, "touching roots fit")
	_refused(model, model.plan_planting("drop", BANK), &"not_plantable")
	_refused(model, model.plan_planting("missing", BANK), &"source_unavailable")
	_refused(model, null, &"source_unavailable")
	var selected := model.plan_planting("seed", BANK)
	selected.source_id = "bud"
	_refused(model, selected, &"source_unavailable")
	for invalid in [NAN, INF, -0.125]:
		_check(not model.set_source_charge("seed", invalid), "reject invalid charge")
	_check(model.source_by_id("seed").charge == 0.0, "invalid updates leave the seed intact")
	model.set_source_charge("seed", 1.25)
	_refused(model, model.plan_planting("seed", BANK), &"over_capacity")


func _test_commit() -> void:
	var model := _garden()
	var before := GardenSnapshot.capture(model)
	var observed := []
	# Signal handlers run synchronously. Check exactly what a listener can see.
	var listener := func(result: GardenModel.ActionResult) -> void:
		observed.append([result, GardenSnapshot.capture(model)])
	model.action_resolved.connect(listener)
	var cancelled := model.plan_planting("seed", BANK)
	_check(model.preview(cancelled).accepted, "a preview can be abandoned")
	cancelled = null
	_check(observed.is_empty() and GardenSnapshot.capture(model) == before, "no reservations or events")
	var action := model.plan_planting("seed", Vector2(526, 306))
	var refusal := model.apply(action)
	_check(observed == [[refusal, before]], "one refusal after no change")
	action.position = BANK
	_check(model.preview(action).accepted, "move the same selection to dry ground")
	_check(model.set_source_charge("seed", 0.1875), "charge can change while selected")
	var result := model.apply(action)
	_check(result.accepted and result.changed_ids == ["seed", "parent"], "one changed material and its former owner")
	_check(observed.size() == 2 and observed.back() == [result, GardenSnapshot.capture(model)], "publish complete state once")
	model.action_resolved.disconnect(listener)
	var plant := model.plant_by_id("seed")
	_check(plant.id == "seed" and plant.kind == "red" and plant.position == BANK, "same physical ID on dry ground")
	_check(plant.planting_order == 2 and plant.variation_seed == 0xffffffff, "only a commit advances order")
	_check(plant.charge == 0.1875 and plant.traits.to_array() == [0.5, 0.25, 0.125, 1.0], "live charge and history")
	plant.traits.storm = 0.0
	plant.position = INLAND
	_check(model.plant_by_id("seed").position == BANK and model.plant_by_id("seed").traits.storm == 0.5, "detached plant")
	_check(model.source_by_id("seed") == null and model.owner_ids().has("seed"), "now an owner, no loose copy")
	_check(not model.remove_owner("seed") and not model.add_source("seed", "parent", "red", plant.traits, 0, 7), "ID stays taken")
	_check(not model.set_source_charge("seed", 0.0), "a spent source cannot change the plant")
	_check(model.apply(model.plan_transfer("drop", "seed")).accepted, "the new plant can own material")
	_refused(model, action, &"source_unavailable")


func _test_competition() -> void:
	var model := _garden()
	var first := model.plan_planting("seed", BANK)
	var overlap := model.plan_planting("bud", BANK + Vector2(20, 0))
	var other := model.plan_planting("sapling", Vector2(100, 200))
	var transfer := model.plan_transfer("seed", "walker")
	for action in [first, overlap, other, transfer]:
		_check(model.preview(action).accepted, "compatible before commitment")
	model.set_source_charge("bud", 0.125)
	_check(model.apply(first).accepted, "first planting wins")
	_refused(model, overlap, &"occupied")
	_check(model.source_by_id("bud").charge == 0.125, "blocked material keeps charge")
	_refused(model, transfer, &"source_unavailable")
	_check(model.apply(other).accepted, "unrelated planting stays valid")
	overlap.position = Vector2(900, 120)
	_check(model.apply(overlap).accepted and model.plant_by_id("bud").kind == "moonbell", "use the bud elsewhere")
	_check(model.plant_ids() == ["parent", "tree", "seed", "sapling", "bud"], "successful order only")


func _test_ownership() -> void:
	var model := _garden()
	var old := model.plan_planting("seed", BANK)
	_refused(_garden(), old, &"source_unavailable")
	var walk := model.plan_transfer("seed", "walker")
	_check(model.set_source_charge("seed", 0.125) and model.apply(walk).accepted, "transfer survives charge changes")
	_refused(model, old, &"source_unavailable")
	_check(model.apply(model.plan_transfer("seed", "parent")).accepted, "return to parent")
	_refused(model, old, &"source_unavailable")
	model.apply(model.plan_transfer("seed", "walker"))
	var from_walker := model.plan_planting("seed", BANK)
	_check(model.set_source_charge("seed", 0.25) and model.apply(from_walker).accepted, "plant directly from walker")
	var plant := model.plant_by_id("seed")
	_check(plant.charge == 0.25 and plant.variation_seed == 0xffffffff and plant.traits.dew == 0.25, "walker history")
	_check(model.remove_owner("walker"), "walker no longer holds material")


func _test_snapshots() -> void:
	var model := _garden()
	model.set_source_charge("seed", 0.1875)
	model.apply(model.plan_planting("seed", BANK))
	model.apply(model.plan_transfer("drop", "seed"))
	var pending := model.plan_planting("sapling", Vector2(230.5, 250.25))
	var saved := GardenSnapshot.capture(model)
	var text := JSON.stringify(saved, "", true, true)
	var reopened := GardenSnapshot.restore(JSON.parse_string(text), ground)
	_check(reopened != null, "load plants before their attachments")
	if reopened == null:
		return
	_check(JSON.stringify(GardenSnapshot.capture(reopened), "", true, true) == text, "stable JSON with plants")
	_check(reopened.source_by_id("drop").owner_id == "seed", "rooted owner survives reload")
	var restored := reopened.plant_by_id("seed")
	_check(restored.charge == 0.1875 and restored.variation_seed == 0xffffffff, "charge and variation survive reload")
	_refused(reopened, pending, &"source_unavailable")
	_check(reopened.apply(reopened.plan_planting("sapling", pending.position)).accepted, "fresh planting after reload")
	_check(reopened.plant_by_id("sapling").planting_order == 3, "order continues after restore")
	_check(GardenSnapshot.restore(saved) == null, "cannot bypass placement by omitting terrain")
	var bad_fields := {
		"id": ["tree", "walker", "drop", null, ""],
		"kind": ["dew", "unknown", "broadleaf", 0],
		"charge": [1.1, NAN, -1],
		"variation_seed": [1.5, -1, "0", 4294967296],
		"traits": [[0, 0, true, 0], [0, 1.1, 0, 0]],
		"position": [null, [1], [100, 100, 100], [true, 100], ["500", 222], [NAN, INF],
			[500, 222], [526, 306], [11, 80]],
	}
	for field in bad_fields:
		for value in bad_fields[field]:
			var invalid := saved.duplicate(true)
			invalid["plants"][2][field] = value
			_check(GardenSnapshot.restore(invalid, ground) == null, "reject invalid plant " + field)
	saved["plants"][2]["traits"][1] = 0.0
	saved["plants"][2]["position"][0] = 42
	_check(JSON.stringify(GardenSnapshot.capture(model), "", true, true) == text, "snapshot fully detached")
