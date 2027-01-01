extends SceneTree
## Previous-state mobile loads and exact in-memory v2 continuation.

const ORIGIN := Vector2(180, 140)
const DEST := Vector2(300, 140)
const TRUNK := Vector2(240, 140)
const SHORE := Vector2(180, 240)
const OPEN := Vector2(90, 80)

var ground := GardenGround.new(Rect2(0, 0, 600, 400), PackedVector2Array([
	Vector2(110, 260), Vector2(460, 260), Vector2(460, 350), Vector2(110, 350),
]))
var traits := TraitVector.new(0.125, 0.25, 0.5, 1)
var failures: Array[String] = []


func _initialize() -> void:
	_test_arrival()
	_test_shared_site()
	_test_full()
	_test_refusal()
	_test_continuation()
	_test_edits()
	_test_displaced_visitor()
	_test_pond_return()
	_test_shore_detour()
	_test_pulse_budget()
	_test_legacy()
	_test_validation()
	if failures.is_empty():
		print("Garden mobile tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		push_error("FAIL: " + description)


func _garden(origin := ORIGIN, stored := 0.0) -> GardenModel:
	var model := GardenModel.new(ground)
	_check(model.add_plant("red", "red", traits, stored, 1, origin)
		and model.add_plant("bell", "moonbell", traits, 1, 2, DEST)
		and model.add_source("seed", "red", "red", traits, 0.0, 3), "two established flowers and a seed")
	return model


func _carrier(model: GardenModel) -> void:
	_check(model.add_walker("carrier") and model.apply(model.plan_transfer("seed", "carrier")).accepted,
		"transfer to registered carrier")


func _reopen(model: GardenModel) -> GardenModel:
	var data: Variant = JSON.parse_string(GardenSnapshot.to_json(model))
	var reopened := GardenSnapshot.restore(data, ground)
	_check(reopened != null and GardenSnapshot.capture(reopened) == GardenSnapshot.capture(model),
		"exact motion and material round trip")
	return reopened


func _test_arrival() -> void:
	var model := _garden()
	var graph := model._circuit()
	for i in 20:
		var step := GardenStep.preflight(model, false)
		_check(step.frame.mobile_receipts.is_empty() and model.advance_step(false)
			and model.source_by_id("seed").charge == 0.0, "no request through the arrival step")
	var owner := model.source_by_id("seed").owner_id
	_check(model.walker_by_id(owner).position == DEST, "arrive on step 20")
	var plan := model.plan_planting("seed", OPEN)
	var before := GardenSnapshot.capture(model)
	var donor := model.plant_by_id("bell").charge
	var other := model.plant_by_id("red").charge
	var proposal := GardenStep.preflight(model, false)
	_check(proposal.frame.mobile_receipts["seed"] == donor / 16.0 and GardenSnapshot.capture(model) == before,
		"first request uses only the previous flower potential")
	_check(model.advance_step(false) and model._circuit() == graph, "a visitor does not rebuild stationary links")
	var seed := model.source_by_id("seed")
	_check(seed.charge == donor / 16.0 and seed.owner_id == owner
		and model.plant_by_id("bell").charge == donor - (donor - other) / 8.0 - seed.charge,
		"debit the actual receipt alongside the link")
	var prior := seed.charge
	donor = model.plant_by_id("bell").charge
	model.advance_step(false)
	_check(model.source_by_id("seed").charge == prior + (donor - prior / 0.25) / 16.0,
		"normalize by mobile capacity on the next transfer")
	var current := model.source_by_id("seed").charge
	_check(model.apply(plan).accepted and model.plant_by_id("seed").charge == current
		and model.plant_by_id("seed").traits.to_array() == traits.to_array()
		and not model.is_walker(owner), "charging preserves the selection and the live charge follows planting")


func _test_shared_site() -> void:
	var model := _garden()
	_check(model.add_plant("right", "red", traits, 0, 4, Vector2(420, 140))
		and model.add_source("other", "right", "red", traits, 0, 5), "second independent visitor")
	for i in 20:
		model.advance_step(false)
	var donor := model.plant_by_id("bell").charge
	var step := GardenStep.preflight(model, false)
	_check(step.frame.mobile_receipts == {"seed": donor / 16.0, "other": donor / 16.0}, "same donor, two loads")
	for i in 120:
		model.advance_step(false)
		var total := model.source_by_id("seed").charge + model.source_by_id("other").charge
		for id in model.plant_ids():
			total += model.plant_by_id(id).charge
		_check(absf(total - 1.0) < 1.0e-12, "source-free garden conserves stationary plus mobile charge")


func _test_full() -> void:
	var model := _garden()
	_carrier(model)
	_check(model.set_source_charge("seed", 0.25), "a carrier can be exactly full")
	var plan := model.plan_planting("seed", OPEN)
	var step := GardenStep.preflight(model, false)
	_check(step.frame.mobile_receipts.is_empty() and step.motion.is_empty(), "no load after matching")
	model.advance_step(false)
	_check(model.walker_by_id("carrier").position == ORIGIN and model.source_by_id("seed").charge == 0.25
		and model.plant_by_id("red").charge == 0.125 and model.preview(plan).accepted,
		"a full walker holds still despite a strong rise and remains selectable")
	var copy := _reopen(model)
	if copy != null:
		_check(not copy.preview(plan).accepted and copy.apply(copy.plan_planting("seed", OPEN)).accepted
			and copy.is_walker("carrier") and copy.walker_by_id("carrier") == null,
			"reload expires plans and preserves the reusable registration")

	model = _garden()
	for i in 20:
		model.advance_step(false)
	var owner := model.source_by_id("seed").owner_id
	plan = model.plan_planting("seed", OPEN)
	_check(model.set_source_charge("seed", 0.25)
		and model.add_plant("higher", "red", traits, 1, 4, Vector2(420, 140)), "stronger rise after arrival")
	model.advance_step(false)
	_check(model.walker_by_id(owner).position == DEST and model.walker_by_id(owner).site_id == "bell"
		and model.preview(plan).accepted, "a full automatic walker stays at the destination")
	_check(model.apply(model.plan_transplant("bell", Vector2(310, 100))).accepted
		and model.walker_by_id(owner).activity == WalkerState.Activity.STRANDED
		and _reopen(model) != null, "moving the visited root leaves the seed where it stood")
	_check(model.set_source_charge("seed", 0.0) and model.advance_step(false)
		and model.source_by_id("seed").charge == 0.0, "no remote charging from a moved donor")


func _test_refusal() -> void:
	var model := _garden(SHORE, 1.0)
	_carrier(model)
	var saved := GardenSnapshot.capture(model)
	saved["plants"][0]["condensation"] = 1.375
	saved["next_material_id"] = GardenModel.MAX_COUNTER
	model = GardenSnapshot.restore(saved, ground)
	_check(not model.advance_step(false) and GardenSnapshot.capture(model) == saved,
		"an unfunded bead cancels the receipt, donor debit and movement together")
	saved["next_material_id"] -= 1
	model = GardenSnapshot.restore(saved, ground)
	_check(model.advance_step(false) and model.source_by_id("seed").charge == 0.0625
		and model.plant_by_id("red").charge == 0.6875 and model.has_viable_lineage("dew"),
		"committed dark step pays ground and seed exactly once")


func _test_continuation() -> void:
	var model := _garden(ORIGIN, 0.1)
	_check(model.add_plant("oak", "broadleaf", traits, 0, 4, TRUNK), "detour")
	model.advance_step()
	var owner := model.source_by_id("seed").owner_id
	var snapshot := GardenSnapshot.capture(model)
	var moving: Dictionary = snapshot["walkers"][0]
	_check(moving["activity"] == "walking" and not moving.has("route") and not moving.has("charge"),
		"persist progress without a route or second material record")
	moving["position"][0] = -1
	_check(model.walker_by_id(owner).position.x > 0, "capture is detached")
	var copy := _reopen(model)
	for i in 50:
		if copy == null:
			return
		_check(copy.walker_by_id(owner).route == model.walker_by_id(owner).route, "rebuild remaining corners")
		model.advance_step()
		copy.advance_step()
		_check(GardenSnapshot.capture(copy) == GardenSnapshot.capture(model), "identical next step after reopen")
		copy = _reopen(copy)
	_check(model.source_by_id("seed").charge > 0.0, "comparison spans arrival and charging")
	if copy != null:
		_check(copy.apply(copy.plan_planting("seed", OPEN)).accepted and not copy.is_walker(owner),
			"an automatic owner still retires after reload")


func _test_edits() -> void:
	var model := _garden()
	model.advance_step()
	var owner := model.source_by_id("seed").owner_id
	_check(model.add_plant("oak", "broadleaf", traits, 0, 4, TRUNK), "replan after a trunk appears")
	var copy := _reopen(model)
	if copy == null:
		return
	for i in 5:
		model.advance_step()
		copy.advance_step()
	_check(GardenSnapshot.capture(copy) == GardenSnapshot.capture(model), "edit before save cannot change the next route")
	var remove := model.plan_compost("red")
	remove.confirmed = true
	_check(model.apply(remove).accepted and _reopen(model) != null, "a positioned orphan keeps walking")
	var spot := model.walker_by_id(owner).position
	var cover := model.plan_transplant("oak", spot)
	_check(model.apply(cover).reason == &"occupied", "a trunk cannot cover a valid walker position")
	remove = model.plan_compost("bell")
	remove.confirmed = true
	_check(model.apply(remove).accepted, "lose the target too")
	copy = _reopen(model)
	if copy != null:
		copy.advance_step()
		_check(copy.walker_by_id(owner).position == spot and copy.source_by_id("seed").charge == 0
			and copy.apply(copy.plan_planting("seed", OPEN)).accepted, "stranded orphan survives and can be planted")


func _test_displaced_visitor() -> void:
	var model := _garden()
	for i in 22:
		model.advance_step()
	var seed := model.source_by_id("seed")
	var plan := model.plan_planting("seed", OPEN)
	var moved := DEST + Vector2(60, 0)
	_check(seed.charge > 0 and model.apply(model.plan_transplant("bell", moved)).accepted,
		"move a donor partway through charging")
	var copy := _reopen(model)
	if copy == null:
		return
	for i in 10:
		model.advance_step()
		copy.advance_step()
		var state := model.walker_by_id(seed.owner_id)
		_check(state.position == DEST + Vector2(6 * (i + 1), 0) and state.rest_steps == 0
			and model.source_by_id("seed").charge == seed.charge and model.preview(plan).accepted,
			"walk from the actual spot without remote charging or losing the planting plan")
		_check(GardenSnapshot.capture(copy) == GardenSnapshot.capture(model), "same replay after donor edit")
		if i == 3:
			copy = _reopen(model)
			if copy == null:
				return
	_check(model.walker_by_id(seed.owner_id).site_id == "bell" and model.advance_step()
		and model.source_by_id("seed").charge > seed.charge, "resume charging only after reaching the new root")


func _test_pond_return() -> void:
	# 1/32 light exactly balances 1/4 discharge here. This seed cannot reach
	# the minimum weave charge, but still holds the parent's ordinary place.
	var model := GardenModel.new(ground, false)
	_check(model.add_plant("red", "red", traits, 0.125, 1, SHORE)
		and model.add_source("seed", "red", "red", traits, 0.05, 2), "steady shore")
	_carrier(model)
	for i in 4:
		var key := "z%d" % i
		_check(model.add_plant(key, "red", traits, 0.125, 1, SHORE + Vector2.RIGHT * 55 * (i + 1))
			and model.add_source(key + "seed", key, "red", traits, 0.05, i)
			and model.add_walker(key + "walker")
			and model.apply(model.plan_transfer(key + "seed", key + "walker")).accepted, "crowded shore")
	var held := model.plan_planting("seed", OPEN)
	for tick in 128:
		model.advance_step()
	var quiet := model.walker_by_id("carrier")
	_check(quiet.dormant_steps == 128 and not quiet.glowing() and quiet.position == SHORE
		and model.preview(held).accepted, "128 quiet steps keep a dormant, plantable seed")
	var data := GardenSnapshot.capture(model)
	for key in ["pulse_steps", "dormant_steps"]:
		var bad := data.duplicate(true)
		bad.walkers[0][key] = 129
		_check(GardenSnapshot.restore(bad, ground) == null, "reject inconsistent " + key)
	var calm := _reopen(model)
	_check(calm.apply(calm.plan_planting("z3seed", OPEN)).accepted, "retain four plus an empty registration")
	for tick in 10:
		calm.advance_step()
	_check(calm.walker_by_id("carrier").dormant_steps == 128, "four quiet seeds stay indefinitely")
	var copy := _reopen(model)
	model.advance_step()
	copy.advance_step()
	var trip := model.walker_by_id("carrier")
	_check(trip.activity == WalkerState.Activity.TO_POND and not trip.glowing()
		and trip.position == SHORE + Vector2.DOWN * 6 and model.preview(held).accepted
		and GardenSnapshot.capture(copy) == GardenSnapshot.capture(model), "step 129 heads to the closest shore")
	for i in 4:
		_check(model.walker_by_id("z%dwalker" % i).dormant_steps == 128, "only excess leaves in seed order")
	var planted := _reopen(model)
	_check(planted.apply(planted.plan_planting("seed", OPEN)).accepted and planted.advance_step()
		and planted.plant_by_id("seed").charge == 0.05, "planting wins before dissolution")
	model.advance_step(false)
	_check(model.walker_by_id("carrier").position == trip.position, "night pauses the last approach")
	copy = _reopen(model)
	var events := []
	model.sublimated.connect(func(id, point): events.append([id, point]))
	var proposal := GardenStep.preflight(model, true)
	_check(proposal.sublimations.has("seed") and events.is_empty() and model.preview(held).accepted,
		"preflight cannot send a ripple or release a seed")
	for i in 2:
		model.advance_step()
		copy.advance_step()
	_check(events == [["seed", Vector2(180,260)]] and model.walker_by_id("carrier") == null
		and model.source_by_id("seed") == null and not model.preview(held).accepted
		and model.cluster_ids().is_empty() and model.plant_by_id("red").lifecycle.ordinary_source_id.is_empty()
		and GardenSnapshot.capture(model) == GardenSnapshot.capture(copy), "one ripple, release, replay and renewal")


func _test_shore_detour() -> void:
	var origin := Vector2(300, 90)
	var trunk := Vector2(300, 218)
	var nav := WalkerNavigation.new(ground, PackedVector2Array([trunk]))
	var path := nav.shore_route(origin)
	_check(not path.is_empty() and path[-1].distance_to(trunk) > 40, "try another reachable landing")
	var prior := origin
	for point in path:
		_check(nav.is_clear(prior, point), "keep the dry footprint along the shore route")
		prior = point
	_check(prior.distance_to(ground.nearest_water(prior)) < 9, "arrive at the edge of the pond")


func _test_pulse_budget() -> void:
	var model := _garden()
	var pulses := 0
	for i in 90:
		model.advance_step()
		if model.source_by_id("seed") == null:
			break
		var state := model.walker_by_id(model.source_by_id("seed").owner_id)
		if state.glowing():
			pulses += 1
			_check(state.dormant_steps == 0 and state.activity in [WalkerState.Activity.AT_SITE,
				WalkerState.Activity.WEAVING], "only active visits can glow")
	_check(pulses > 8 and pulses <= 16 and model.cluster_by_id("seed") != null,
		"the combined charge and weave pulse stays within sixteen light steps")


func _test_legacy() -> void:
	var model := _garden()
	_carrier(model)
	var data := GardenSnapshot.capture(model)
	data["walkers"] = ["carrier", "empty"]
	var migrated := GardenSnapshot.restore(data, ground)
	_check(migrated != null and migrated.is_walker("empty") and migrated.walker_by_id("empty") == null,
		"preserve empty registrations")
	if migrated != null:
		var state := migrated.walker_by_id("carrier")
		_check(state.site_id == "red" and state.position == ORIGIN + WalkerNavigation.ROOT_OFFSET
			and migrated._walker_navigation().is_clear(state.position, state.position)
			and _reopen(migrated) != null, "migrate at the validated offset of the actual parent")
	data["plants"].remove_at(0)
	_check(GardenSnapshot.restore(data, ground) == null, "reject a legacy occupied walker without a parent or position")
	var structured := GardenSnapshot.capture(model)
	structured["walkers"][0]["position"] = [ORIGIN.x + 10, ORIGIN.y]
	_check(GardenSnapshot.restore(structured, ground) == null, "a visitor must be at its declared flower")
	structured = GardenSnapshot.capture(model)
	structured["walkers"][0].erase("position")
	_check(GardenSnapshot.restore(structured, ground) == null, "only the ID-only format gets a fallback")


func _test_validation() -> void:
	var model := _garden()
	model.advance_step()
	var saved := GardenSnapshot.capture(model)
	var invalid := {
		"id": ["red", "missing", null, 0],
		"seed_id": ["other", "red", null],
		"automatic": [null, 1, "true"],
		"position": [null, [180], [INF, 120], [0, 0], [180, 280], [180, 140]],
		"site_id": ["missing", "seed", null],
		"destination_id": ["", "red", "missing", 1],
		"activity": ["", "empty", "arrived", null, 1],
		"trip_start": [[1, 1], [180, 280], [NAN, 1], [181, 140]],
		"trip_distance": [-6, 5, 12, INF, null, "6", 120],
		"departure_potential": [null, -0.01, 1.01, NAN, "f64:000000000000f07f"],
	}
	for key in invalid:
		for value in invalid[key]:
			var bad := saved.duplicate(true)
			bad["walkers"][0][key] = value
			_check(GardenSnapshot.restore(bad, ground) == null, "reject malformed " + key)
		var missing := saved.duplicate(true)
		missing["walkers"][0].erase(key)
		_check(GardenSnapshot.restore(missing, ground) == null, "require " + key)
	var bad := saved.duplicate(true)
	bad["walkers"][0]["route"] = []
	_check(GardenSnapshot.restore(bad, ground) == null, "reject injected route")
	bad = saved.duplicate(true)
	bad["walkers"].append(bad["walkers"][0].duplicate(true))
	_check(GardenSnapshot.restore(bad, ground) == null and GardenSnapshot.capture(model) == saved,
		"duplicate roles fail without changing the original model")
