extends SceneTree
## The isolated model needs no scene, project save or user data.

var failures: Array[String] = []
var resolved: Array[GardenModel.ActionResult] = []


func _initialize() -> void:
	_test_transfers()
	_test_independent_values()
	_test_save_fixture()
	_test_json_round_trip()
	_test_invalid_saves()
	if failures.is_empty():
		print("Garden model tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _garden() -> GardenModel:
	var model := GardenModel.new()
	for id in ["flower", "walker", "altar"]:
		_check(model.add_owner(id), "each owner has a distinct ID")
	var traits := TraitVector.new(0.0, 0.125, 0.75, 1.0)
	_check(model.add_source("seed", "flower", "red", traits, 0.25, 17), "register one physical seed")
	return model


func _test_transfers() -> void:
	var model := _garden()
	model.action_resolved.connect(func(result: GardenModel.ActionResult) -> void: resolved.append(result))
	var before := GardenSnapshot.capture(model)
	var first := model.plan_transfer("seed", "walker")
	var competing := model.plan_transfer("seed", "altar")
	_check(model.preview(first).accepted and model.preview(competing).accepted, "previews reserve nothing")
	_check(resolved.is_empty() and GardenSnapshot.capture(model) == before, "cancelling a preview needs no rollback")
	_check(not model.remove_owner("flower"), "removal cannot orphan an owned seed")
	_check(not model.apply(model.plan_transfer("missing", "walker")).accepted, "unknown seed rejected")
	_check(not model.apply(model.plan_transfer("seed", "missing")).accepted, "unknown target rejected")
	_check(not model.apply(model.plan_transfer("seed", "flower")).accepted, "no transfer to the current owner")
	_check(GardenSnapshot.capture(model) == before, "refused actions change nothing")

	var result := model.apply(first)
	_check(result.accepted and result.changed_ids == ["seed", "flower", "walker"], "commit names just the affected IDs")
	_check(resolved.size() == 4 and resolved.back() == result, "one result per request including refusals")
	_check(not model.apply(first).accepted and not model.apply(competing).accepted, "a seed cannot be spent twice")
	var seed := model.source_by_id("seed")
	_check(seed.owner_id == "walker" and seed.charge == 0.25, "one new owner, same charge")
	_check(seed.traits.to_array() == [0.0, 0.125, 0.75, 1.0], "force history follows the seed")

	_check(model.apply(model.plan_transfer("seed", "flower")).accepted, "the seed can come back")
	_check(model.preview(first).reason == &"source_unavailable", "returning does not revive an old preview")
	var remove_target := model.plan_transfer("seed", "altar")
	_check(model.remove_owner("altar") and model.add_owner("altar"), "replace an empty target")
	_check(model.apply(remove_target).reason == &"target_unavailable", "a replacement cannot receive an earlier action")

	var other := _garden()
	var local := model.plan_transfer("seed", "walker")
	var count := resolved.size()
	_check(not other.apply(local).accepted and resolved.size() == count, "matching IDs in other gardens are isolated")
	_check(model.source_by_id("seed").owner_id == "flower", "a stale request leaves the source available")


func _test_independent_values() -> void:
	var model := GardenModel.new()
	_check(model.discover("moonbell") and not model.discover("moonbell"), "a discovery is recorded once")
	_check(model.knows("moonbell") and model.source_ids().is_empty(), "discovery survives without stock")
	_check(model.add_owner("tree"), "register an owner")
	var traits := TraitVector.new(0.2, 0.4, 0.6, 0.8)
	_check(model.add_source("fruit", "tree", "red", traits, 0.0, 42), "a source can precede discovery")
	_check(not model.knows("red"), "a source does not set the discovery flag")
	traits.storm = 0.9
	var copy := model.source_by_id("fruit")
	copy.traits.dew = 1.0
	copy.owner_id = "other"
	var saved := GardenSnapshot.capture(model)
	saved["sources"][0]["traits"][2] = 0.0
	saved["discoveries"].clear()
	var fruit := model.source_by_id("fruit")
	_check(fruit.traits.to_array() == [0.2, 0.4, 0.6, 0.8], "neither input nor snapshots can rewrite provenance")
	_check(fruit.owner_id == "tree" and model.knows("moonbell"), "external edits cannot change model state")


func _test_save_fixture() -> void:
	# Independent of capture(). Owner order must not affect stable references.
	const FIXTURE := '''{
		"version": 2,
		"owners": ["altar", "flower"],
		"walkers": [],
		"recovery": {},
		"next_planting_order": 0,
		"next_material_id": 0,
		"plants": [],
		"sources": [
			{"id": "dew-a", "owner_id": "altar", "kind": "dew", "traits": [1, 0.5, 0.25, 0], "charge": 0, "variation_seed": 9},
			{"id": "seed-b", "owner_id": "flower", "kind": "red", "traits": [0, 0, 0, 1], "charge": 0.75, "variation_seed": 17}
		],
		"discoveries": ["moonbell"]
	}'''
	var model := GardenSnapshot.restore(JSON.parse_string(FIXTURE))
	_check(model != null, "load a hand-written fixture with a pending offering")
	if model == null:
		return
	var bead := model.source_by_id("dew-a")
	_check(bead.owner_id == "altar" and bead.kind == "dew" and bead.charge == 0.0, "dew and charge are distinct")
	_check(bead.traits.storm == 1.0 and bead.traits.dew == 0.5, "storm and dew order is stable")
	_check(bead.traits.shadow == 0.25 and bead.traits.bloom == 0.0, "shadow and bloom order is stable")
	_check(model.source_by_id("seed-b").owner_id == "flower" and model.knows("moonbell"), "resolve stable IDs")


func _test_json_round_trip() -> void:
	var model := _garden()
	model.discover("moonbell")
	model.add_source("bead", "altar", "dew", TraitVector.new(1.0, 0.5, 0.2, 0.0), 0.0, 55)
	var preview := model.plan_transfer("seed", "walker")
	var saved := GardenSnapshot.capture(model)
	_check(saved["version"] == 2 and GardenSnapshot.PATH == "user://garden_v2.json", "a distinct v2 format and path")
	_check(not saved.has("fairy") and not saved.has("flower_seeds"), "no fairy position or inventory")
	var text := JSON.stringify(saved, "", true, true)
	var reopened := GardenSnapshot.restore(JSON.parse_string(text))
	_check(reopened != null, "a v2 JSON fixture loads")
	if reopened == null:
		return
	_check(JSON.stringify(GardenSnapshot.capture(reopened), "", true, true) == text, "v2 round trip is stable")
	_check(reopened.knows("moonbell") and reopened.source_by_id("bead").owner_id == "altar", "discovery and held dew persist")
	_check(not reopened.apply(preview).accepted, "previews expire across reload")
	_check(reopened.apply(reopened.plan_transfer("seed", "walker")).accepted, "reopened source remains available")
	var moved := GardenSnapshot.restore(GardenSnapshot.capture(reopened))
	_check(moved != null and moved.source_by_id("seed").owner_id == "walker", "committed owner persists")


func _test_invalid_saves() -> void:
	var model := _garden()
	var good := GardenSnapshot.capture(model)
	var invalid := good.duplicate(true)
	invalid["sources"].append(invalid["sources"][0].duplicate(true))
	invalid["sources"][1]["owner_id"] = "altar"
	_check(GardenSnapshot.restore(invalid) == null, "two owners claiming one seed are rejected")
	for bad_version in [1, 3, "2", null, true, 2.5]:
		invalid = good.duplicate(true)
		invalid["version"] = bad_version
		_check(GardenSnapshot.restore(invalid) == null, "reject invalid or unsupported version")
	for bad_owners in [["flower", "flower"], ["flower", "seed"], ["flower", " "], [42], null]:
		invalid = good.duplicate(true)
		invalid["owners"] = bad_owners
		_check(GardenSnapshot.restore(invalid) == null, "reject invalid, conflicting or duplicate IDs")
	for bad_discoveries in [["red", "red"], [" "], [null], "red"]:
		invalid = good.duplicate(true)
		invalid["discoveries"] = bad_discoveries
		_check(GardenSnapshot.restore(invalid) == null, "reject invalid or duplicate discoveries")
	for malformed in [null, [], {}, {"version": 2}]:
		_check(GardenSnapshot.restore(malformed) == null, "reject malformed root")
	for missing in good["sources"][0].keys():
		invalid = good.duplicate(true)
		invalid["sources"][0].erase(missing)
		_check(GardenSnapshot.restore(invalid) == null, "reject a missing field " + missing)
	var bad_fields := {
		"id": ["", 3, null],
		"owner_id": ["unregistered", null],
		"kind": [false, " "],
		"charge": [-0.1, NAN, INF, "1", null],
		"variation_seed": [-1, 1.25, 4294967296, NAN, INF, true, null],
		"traits": [null, 1, [], [0, 1, 0], [0, 1, 0, 0, 1], [0, "1", 0, 0], [false, 0, 0, 0],
			[-0.01, 0, 0, 0], [0, 1.01, 0, 0], [0, 0, NAN, 0], [0, 0, 0, INF]],
	}
	for field in bad_fields:
		for bad_value in bad_fields[field]:
			invalid = good.duplicate(true)
			invalid["sources"][0][field] = bad_value
			_check(GardenSnapshot.restore(invalid) == null, "reject malformed " + field)
	invalid = good.duplicate(true)
	invalid["fairy"] = [0, 0]
	_check(GardenSnapshot.restore(invalid) == null, "unknown data cannot silently disappear on save")
	_check(GardenSnapshot.capture(model) == good, "failed restores leave the current model intact")
