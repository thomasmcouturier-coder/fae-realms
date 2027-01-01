extends SceneTree
## One physical seed through arrival, rest, local competition and rooting.

const ORIGIN := Vector2(160, 160)
const DEST := Vector2(280, 160)
const OPEN := Vector2(80, 80)
var ground := GardenGround.new(Rect2(0, 0, 560, 400), PackedVector2Array([
	Vector2(110, 220), Vector2(460, 220), Vector2(460, 350), Vector2(110, 350),
]))
var traits := TraitVector.new(0.125, 0.25, 0.5, 1)
var failures: Array[String] = []


func _initialize() -> void:
	_test_window()
	_test_charging()
	_test_choice()
	_test_narrow_bank()
	_test_competition()
	_test_blocked()
	_test_interruption()
	_test_snapshot()
	_test_clock()
	if failures.is_empty():
		print("Garden settling tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		push_error("FAIL: " + description)


func _advance(model: GardenModel, count: int, light := true) -> void:
	for i in count:
		_check(model.advance_step(light), "commit step %d" % i)


func _garden(charge := 0.25, variation := 13) -> GardenModel:
	var model := GardenModel.new(ground)
	_check(model.add_plant("parent", "red", traits, 0, 1, ORIGIN)
		and model.add_plant("donor", "moonbell", traits, 1, 2, DEST)
		and model.add_source("seed", "parent", "red", traits, charge, variation), "establish linked pair")
	return model


func _reopen(model: GardenModel) -> GardenModel:
	var restored := GardenSnapshot.restore(JSON.parse_string(GardenSnapshot.to_json(model)), ground)
	_check(restored != null and GardenSnapshot.capture(restored) == GardenSnapshot.capture(model),
		"exact continuation through v2 JSON")
	return restored


func _test_window() -> void:
	var model := _garden()
	_advance(model, 20)
	var owner := model.source_by_id("seed").owner_id
	var arrival := model.walker_by_id(owner)
	_check(arrival.activity == WalkerState.Activity.AT_SITE and arrival.position == DEST
		and arrival.rest_steps == 0, "even an already full walker cannot root on arrival")
	var plan := model.plan_planting("seed", OPEN)
	_advance(model, 3)
	_advance(model, 9, false)
	_check(model.walker_by_id(owner).rest_steps == 3 and model.preview(plan).accepted,
		"darkness pauses the rest window")
	var copy := _reopen(model)
	_advance(model, 4)
	_advance(copy, 4)
	var before := GardenSnapshot.capture(model)
	var step := GardenStep.preflight(model, true)
	_check(step.sprouts.has("seed") and not step.motion.has("seed") and model.preview(plan).accepted
		and GardenSnapshot.capture(model) == before, "a proposed patch does not spend the seed")
	var events := []
	model.action_resolved.connect(func(result): events.append(result))
	model.advance_step()
	copy.advance_step()
	var sprout := model.plant_by_id("seed")
	_check(events.is_empty() and sprout != null and sprout.position == step.sprouts["seed"]
		and sprout.charge == 0.25 and sprout.variation_seed == 13 and sprout.kind == "red"
		and sprout.traits.to_array() == traits.to_array() and sprout.lifecycle.growth_steps == 0,
		"eighth light step converts the actual seed without a player event or early growth")
	_check(model.source_by_id("seed") == null and not model.is_walker(owner)
		and model.plant_by_id("parent").lifecycle.ordinary_source_id.is_empty()
		and model.plant_by_id("parent").lifecycle.renewal_steps == 0
		and model.discoveries().is_empty() and model.preview(plan).reason == &"source_unavailable",
		"one release, no discovery and no stale authority")
	var after := GardenSnapshot.capture(model)
	_check(GardenSnapshot.capture(copy) == after and after["next_material_id"] == before["next_material_id"]
		and after["next_planting_order"] == before["next_planting_order"] + 1 and _reopen(model) != null,
		"reloaded choice uses one order and no new material ID")
	_advance(model, 31)
	_check(not model.plant_by_id("seed").lifecycle.is_mature()
		and not model.shore_contact("seed").is_finite(), "sprout has no early contact")
	_advance(model, 1)
	_check(model.plant_by_id("seed").lifecycle.is_mature() and model.shore_contact("seed").is_finite(),
		"normal growth reaches the preferred shore patch")
	_advance(model, 15)
	_check(model.plant_by_id("parent").lifecycle.renewal_steps == 47, "no renewal credit during rest")
	_advance(model, 1)
	_check(not model.plant_by_id("parent").lifecycle.ordinary_source_id.is_empty(), "renew on step 48")


func _test_charging() -> void:
	var model := _garden(0.0)
	_advance(model, 20)
	var owner := model.source_by_id("seed").owner_id
	for i in 200:
		model.advance_step()
		if model.source_by_id("seed").charge == WalkerState.CAPACITY:
			break
	_check(model.source_by_id("seed").charge == 0.25 and model.walker_by_id(owner).rest_steps == 0,
		"natural sunlight fills the seed exactly, without counting the last receipt as rest")
	_advance(model, 7)
	var manual := model.plan_planting("seed", OPEN)
	_check(model.walker_by_id(owner).rest_steps == 7 and model.apply(manual).accepted,
		"player can plant on the last frame of rest")
	_advance(model, 1)
	_check(model.plant_by_id("seed").position == OPEN and model.plant_ids().size() == 3,
		"manual planting prevents autonomous duplication")


func _test_choice() -> void:
	var spots := []
	for variation in [3, 4, 3]:
		var model := _garden(0.25, variation)
		# Keep the two potentials distinct through the search.
		_advance(model, 20, false)
		_advance(model, 7)
		var step := GardenStep.preflight(model, true)
		var spot := step.sprouts["seed"]
		spots.append(spot)
		_check(step.frame.charge[1] > step.frame.charge[0]
			and spot.distance_to(DEST) <= 48 and spot.distance_to(DEST) >= CircuitGraph.THREAD_MIN
			and CircuitGraph.contact_at(ground, spot).is_finite()
			and model.preview(model.plan_planting("seed", spot)).accepted,
			"prefer a link to the strongest flower and shore contact among valid spots")
	_check(spots[0] == spots[2] and spots[0] != spots[1], "only seed variation breaks equal scores")
	var graph := CircuitGraph.new()
	graph.sites.append(CircuitGraph.Site.new("strong", DEST, false))
	graph.sites.append(CircuitGraph.Site.new("blocker", Vector2(220, 160), false))
	var charge := PackedFloat64Array([1.0, 0.5])
	_check(graph.flower_potential_at(ground, ORIGIN, charge) == 0.5
		and graph.flower_potential_at(ground, ORIGIN + Vector2(0, 48), charge) == 1.0,
		"a third bloom blocks the stronger potential only on the obstructed thread")


func _test_narrow_bank() -> void:
	# Only one other centre on the grid clears both the pond and the bounds.
	var strip := GardenGround.new(Rect2(0, 0, 49, 25), PackedVector2Array([
		Vector2(23, 0), Vector2(25, 0), Vector2(25, 2), Vector2(23, 2),
	]))
	var model := GardenModel.new(strip)
	_check(model.add_plant("red", "red", traits, 1, 1, Vector2(12, 12))
		and model.add_source("seed", "red", "red", traits, 0.25, 9)
		and model.add_walker("visitor") and model.apply(model.plan_transfer("seed", "visitor")).accepted,
		"visitor on a narrow bank")
	_advance(model, 8)
	_check(model.plant_by_id("seed").position == Vector2(36, 12)
		and GardenSnapshot.restore(GardenSnapshot.capture(model), strip) != null,
		"accept exactly touching flower footprints when no link is possible")


func _test_competition() -> void:
	var model := _garden()
	_check(model.add_plant("right", "red", traits, 0, 1, Vector2(400, 160))
		and model.add_source("another", "right", "red", traits, 0.25, 13), "second full walker")
	_advance(model, 27)
	var saved := GardenSnapshot.capture(model)
	saved["next_planting_order"] = GardenModel.MAX_COUNTER - 1
	var short := GardenSnapshot.restore(saved, ground)
	_check(not short.advance_step() and GardenSnapshot.capture(short) == saved,
		"insufficient planting orders refuse the entire step including rest and charge")
	saved["next_planting_order"] -= 1
	saved["next_material_id"] = GardenModel.MAX_COUNTER
	model = GardenSnapshot.restore(saved, ground)
	saved["sources"].reverse()
	var reversed := GardenSnapshot.restore(saved, ground)
	_check(model.advance_step() and reversed.advance_step()
		and GardenSnapshot.capture(model) == GardenSnapshot.capture(reversed),
		"simultaneous proposals ignore source order and need no free material IDs")
	var a := model.plant_by_id("another")
	var b := model.plant_by_id("seed")
	_check(a.planting_order < b.planting_order and a.position.distance_to(b.position) >= 24
		and _reopen(model) != null, "reserve distinct valid spots in seed ID order")


func _test_blocked() -> void:
	var model := GardenModel.new(ground)
	var center := Vector2(200, 106)
	_check(model.add_plant("red", "red", traits, 1, 1, center)
		and model.add_source("seed", "red", "red", traits, 0.25, 9)
		and model.add_walker("carrier") and model.apply(model.plan_transfer("seed", "carrier")).accepted,
		"registered full visitor")
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_check(model.add_plant(str(direction), "broadleaf", traits, 0, 2, center + direction * 46),
			"four trunks close every local patch")
	var plan := model.plan_planting("seed", OPEN)
	_advance(model, 14)
	_check(model.preview(plan).accepted and model.source_by_id("seed").charge == 0.25
		and model.walker_by_id("carrier").rest_steps == 8
		and model.plant_by_id("red").lifecycle.ordinary_source_id == "seed",
		"blocked rest saturates without spending, moving or releasing the parent")
	model = _reopen(model)
	var move := model.plan_transplant(str(Vector2.RIGHT), Vector2(420, 70))
	_check(model.apply(move).accepted, "open one dry patch")
	model.advance_step(false)
	_check(model.source_by_id("seed") != null, "no retry in darkness")
	model.advance_step()
	_check(model.plant_by_id("seed").position.x > center.x and model.is_walker("carrier")
		and model.walker_by_id("carrier") == null and _reopen(model) != null,
		"retry in light uses the opening and leaves a reusable owner")


func _test_interruption() -> void:
	var model := _garden()
	_advance(model, 27)
	var owner := model.source_by_id("seed").owner_id
	model.set_source_charge("seed", 0.125)
	_check(model.walker_by_id(owner).rest_steps == 0 and _reopen(model) != null, "lost charge resets rest")
	model.set_source_charge("seed", 0.25)
	_advance(model, 7)
	_check(model.apply(model.plan_transplant("donor", Vector2(440, 90))).accepted
		and model.walker_by_id(owner).rest_steps == 0, "losing a site clears progress synchronously")
	_advance(model, 12)
	_check(model.walker_by_id(owner).activity == WalkerState.Activity.STRANDED
		and model.source_by_id("seed").charge == 0.25 and _reopen(model) != null, "no settling while stranded")
	model = _garden()
	_advance(model, 27)
	var remove := model.plan_compost("parent")
	remove.confirmed = true
	_check(model.apply(remove).accepted and model.advance_step() and model.plant_by_id("seed") != null
		and _reopen(model) != null, "a visitor can finish resting even if its parent is gone")


func _test_snapshot() -> void:
	var model := _garden()
	model.advance_step()
	var saved := GardenSnapshot.capture(model)
	saved["walkers"][0]["rest_steps"] = 1
	_check(GardenSnapshot.restore(saved, ground) == null, "a moving seed cannot save credited rest")
	_advance(model, 23)
	saved = GardenSnapshot.capture(model)
	for invalid in [-1, 1.5, 9, "2", null, true]:
		saved["walkers"][0]["rest_steps"] = invalid
		_check(GardenSnapshot.restore(saved, ground) == null, "reject invalid rest %s" % str(invalid))
	saved["walkers"][0]["rest_steps"] = 2
	saved["sources"][0]["charge"] = 0.24999999999999994
	_check(GardenSnapshot.restore(saved, ground) == null, "a partial seed cannot bank rest")
	saved["walkers"][0].erase("rest_steps")
	var legacy := GardenSnapshot.restore(saved, ground)
	_check(legacy != null and legacy.walker_by_id(saved["walkers"][0]["id"]).rest_steps == 0,
		"older v2 visitors reopen without credit")


func _test_clock() -> void:
	var reference := _garden()
	_advance(reference, 30)
	var expected := GardenSnapshot.capture(reference)
	for fps in [30, 60, 120]:
		var model := _garden()
		var clock := GardenClock.new(model)
		for frame in int(fps * 7.5):
			clock.advance(1.0 / fps)
		_check(GardenSnapshot.capture(model) == expected, "identical rooting and growth at %d FPS" % fps)
	var hitched := _garden()
	var clock := GardenClock.new(hitched)
	clock.advance(7.5)
	for i in 3:
		clock.advance(0)
	_check(GardenSnapshot.capture(hitched) == expected, "catch-up preserves the complete rest window")
