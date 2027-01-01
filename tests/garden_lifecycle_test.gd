extends SceneTree
## Explicit 4 Hz steps, no scene instances, clock, files or live garden.

const RED := Vector2(80, 100)
const TREE := Vector2(190, 100)
const BANK := Vector2(80, 200)
const FAR := Vector2(320, 100)
const ROOT := GardenModel.STARTER_ROOT

var ground := GardenGround.new(Rect2(0, 0, 500, 400), PackedVector2Array([
	Vector2(200, 250), Vector2(300, 250), Vector2(300, 350), Vector2(200, 350),
]))
var traits := TraitVector.new(0.5, 0.875, 0.25, 1.0)
var failures: Array[String] = []


func _initialize() -> void:
	_check(GardenModel.STEP_SECONDS == 0.25, "one full-light step is a quarter second")
	_test_light()
	_test_walker()
	_test_recovery()
	_test_continuation()
	_test_invalid_lifecycle()
	_test_counters()
	if failures.is_empty():
		print("Garden lifecycle tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _bank() -> GardenModel:
	var model := GardenModel.new(ground)
	_check(model.add_starter_root() and not model.add_starter_root(), "one starter root")
	_check(model.add_plant("flower", "red", traits, 1.0, 22, RED), "mature flower")
	_check(model.add_plant("tree", "broadleaf", traits, 0.0, 33, TREE), "mature sleeping tree")
	_check(model.add_source("seed", "flower", "red", traits, 0.125, 44), "one red seed")
	_check(model.add_source("sapling", "tree", "broadleaf", traits, 0.0, 55), "one sapling")
	_check(model.add_walker("walker"), "empty walker")
	return model


func _advance(model: GardenModel, count: int, full_light: bool = true) -> void:
	for i in count:
		model.advance_step(full_light)


func _life(model: GardenModel, id: String) -> PlantLifecycle:
	return model.plant_by_id(id).lifecycle


func _reopen(model: GardenModel) -> GardenModel:
	var saved := JSON.stringify(GardenSnapshot.capture(model), "", true, true)
	var reopened := GardenSnapshot.restore(JSON.parse_string(saved), ground)
	_check(reopened != null, "restore through JSON")
	if reopened != null:
		_check(GardenSnapshot.capture(reopened) == GardenSnapshot.capture(model), "exact round trip")
	return reopened


func _test_light() -> void:
	var model := _bank()
	_check(not model.add_source("extra", "flower", "red", traits, 0, 1), "no duplicate ordinary seed")
	_advance(model, 160)
	_check(model.source_ids() == ["seed", "sapling"], "occupied places stay quiet")
	_check(model.apply(model.plan_planting("seed", BANK)).accepted, "plant red")
	_check(model.apply(model.plan_planting("sapling", FAR)).accepted, "plant tree")
	var just_planted := GardenSnapshot.capture(model)
	_advance(model, 80, false)
	just_planted.weather.tick += 80
	_check(GardenSnapshot.capture(model) == just_planted, "charge cannot substitute for light")
	_advance(model, 31)
	for id in ["seed", "sapling"]:
		_check(not _life(model, id).is_mature() and _life(model, id).growth_steps == 31, "still growing at 31")
	model.advance_step()
	for id in ["seed", "sapling"]:
		_check(_life(model, id).is_mature() and _life(model, id).renewal_steps == 0, "mature at 32")
	_advance(model, 15)
	_check(model.source_ids().is_empty() and _life(model, "tree").renewal_steps == 47, "no prepayment at 47")
	model.advance_step()
	_check(model.source_ids().size() == 2, "both parents renew at 48")
	for id in ["flower", "tree"]:
		var child := model.source_by_id(_life(model, id).ordinary_source_id)
		_check(child.owner_id == id and child.kind == model.plant_by_id(id).kind, "attached ordinary material")
		_check(child.traits.to_array() == traits.to_array() and child.charge == 0.0, "copy traits without energy")
		_check(child.variation_seed >= 0 and child.variation_seed <= 0xffffffff, "unsigned variation")
		_check(_life(model, id).renewal_steps == 0, "no advance while occupied")
	_check(model.plant_by_id("flower").charge == 1.0, "production leaves stored charge untouched")
	_advance(model, 31)
	_check(model.source_ids().size() == 2, "no offspring of the new plants at step 79")
	model.advance_step()
	_check(model.source_ids().size() == 4, "first offspring at 80")
	var settled := GardenSnapshot.capture(model)
	_life(model, "seed").ordinary_source_id = ""
	_advance(model, 96)
	settled.weather.tick += 96
	_check(GardenSnapshot.capture(model) == settled, "detached lifecycle and no stockpiling")


func _test_walker() -> void:
	var model := _bank()
	model.add_source("bud", "flower", "moonbell", traits, 0, 1)
	model.add_plant("second", "red", traits, 0, 2, FAR)
	model.add_owner("altar")
	for id in ["sapling", "bud"]:
		_check(not model.apply(model.plan_transfer(id, "walker")).accepted, "only ordinary reds depart")
	_check(not model.apply(model.plan_transfer("seed", "altar")).accepted, "a transfer cannot spend a seed")
	_check(not model.apply(model.plan_transfer("bud", "altar")).accepted, "side bud stays attached")
	_check(not model.apply(model.plan_transfer("sapling", "altar")).accepted, "sapling stays attached")
	_advance(model, PlantLifecycle.RENEWAL_STEPS)  # Ripen the competing seed before the visitor departs.
	var stale := model.plan_planting("seed", BANK)
	_check(model.apply(model.plan_transfer("seed", "walker")).accepted, "depart")
	_advance(model, 100, false)
	_advance(model, WalkerState.REST_STEPS - 1)
	_check(model.walker_by_id("walker").rest_steps == 7, "return remains possible until the weave")
	_check(_life(model, "flower").ordinary_source_id == "seed", "non-owning origin follows the walker")
	_check(_life(model, "flower").renewal_steps == 0 and model.source_ids().size() == 4, "walker blocks renewal")
	_check(not model.add_source("duplicate", "flower", "red", traits, 0, 1), "walker blocks registration too")
	var other := _life(model, "second").ordinary_source_id
	_check(not model.apply(model.plan_transfer(other, "walker")).accepted, "one physical seed per walker")
	_check(not model.apply(model.plan_transfer("seed", "second")).accepted, "cannot return to a different parent")
	model.set_source_charge("seed", 0.1875)
	_check(model.apply(model.plan_transfer("seed", "flower")).accepted, "return")
	var returned := model.source_by_id("seed")
	_check(returned.owner_id == "flower" and returned.charge == 0.1875 and returned.variation_seed == 44, "same seed")
	_check(returned.traits.to_array() == traits.to_array() and not model.preview(stale).accepted, "history and fresh token")
	_check(model.apply(model.plan_transfer("seed", "walker")).accepted, "depart again")
	model = _reopen(model)
	if model == null:
		return
	var before := GardenSnapshot.capture(model)
	var cancelled := model.plan_planting("seed", BANK)
	_check(model.preview(cancelled).accepted, "can abandon a walker preview")
	cancelled = null
	_check(not model.apply(model.plan_planting("seed", RED)).accepted, "reject occupied ground")
	_check(GardenSnapshot.capture(model) == before, "failure leaves the whole family unchanged")
	var competing := model.plan_transfer("seed", "flower")
	var planting := model.plan_planting("seed", BANK)
	model.set_source_charge("seed", 0.25)
	var observed := []
	var listener := func(result: GardenModel.ActionResult) -> void:
		observed.append([result, GardenSnapshot.capture(model)])
	model.action_resolved.connect(listener)
	var result := model.apply(planting)
	model.action_resolved.disconnect(listener)
	_check(result.accepted and result.changed_ids == ["seed", "walker", "flower"], "include the released parent")
	_check(observed == [[result, GardenSnapshot.capture(model)]], "publish once after the entire transformation")
	var plant := model.plant_by_id("seed")
	_check(plant.charge == 0.25 and plant.variation_seed == 44 and plant.traits.to_array() == traits.to_array(), "history")
	_check(_life(model, "flower").ordinary_source_id.is_empty(), "place released")
	_check(not model.apply(competing).accepted and not model.apply(planting).accepted, "spent once")
	_advance(model, 47)
	_check(_life(model, "flower").ordinary_source_id.is_empty(), "walking cannot prepay renewal")
	model.advance_step()
	_check(not _life(model, "flower").ordinary_source_id.is_empty(), "48 fresh steps after walking")
	_check(model.apply(model.plan_planting("bud", Vector2(390, 200))).accepted, "side bud deliberately used")
	_advance(model, 80)
	var moon := model.source_by_id(_life(model, "bud").ordinary_source_id)
	_check(moon.kind == "moonbell" and moon.owner_id == "bud", "moonbells renew their own ordinary seed")


func _test_recovery() -> void:
	for missing in ["red", "broadleaf"]:
		var model := GardenModel.new(ground)
		model.add_starter_root()
		model.add_walker("empty")
		model.discover(missing)
		model.discover("moonbell")
		var other := "broadleaf" if missing == "red" else "red"
		model.add_plant("survivor", other, traits, 0, 42, RED)
		_advance(model, 15)
		_advance(model, 6, false)
		_check(model.source_ids().is_empty() and model.knows(missing), "discovery alone at 15")
		model = _reopen(model)
		if model == null:
			return
		model.advance_step()
		_check(model.source_ids().size() == 1, "only missing lineage recovers at 16")
		var source := model.source_by_id(model.source_ids()[0])
		_check(source.owner_id == ROOT and source.kind == missing, "correct recovery source")
		_check(source.traits.to_array() == [0.0, 0.0, 0.0, 0.0] and source.charge == 0, "neutral recovery")
		_check(not model.apply(model.plan_transfer(source.id, "empty")).accepted, "recovery stays attached")
		_advance(model, 31)
		_check(model.source_ids() == [source.id], "no repeated recovery and no moonbell")
		_check(model.apply(model.plan_planting(source.id, BANK)).accepted, "plant the recovery offer")
		_advance(model, 16)
		_check(model.has_viable_lineage(missing) and model.source_ids().size() == 1, "sprout blocks recovery")
		_check(model.source_by_id(model.source_ids()[0]).owner_id == "survivor", "only the mature plant renewed")
		_check(model.knows(missing) and not model.has_viable_lineage("moonbell"), "discovery independent")

	var empty := GardenModel.new(ground)
	empty.add_starter_root()
	_advance(empty, 15)
	var both := _reopen(empty)
	if both == null:
		return
	both.advance_step()
	_check(both.source_ids().size() == 2 and both.has_viable_lineage("red")
		and both.has_viable_lineage("broadleaf"), "two independent recoveries")
	_check(_reopen(both) != null, "two offers survive together")
	var detached := GardenSnapshot.capture(both)
	detached["recovery"]["red"] = 15
	_check(GardenSnapshot.capture(both)["recovery"]["red"] == 0, "detached starter progress")
	var multiple := GardenSnapshot.capture(both)
	var extra: Dictionary = multiple["sources"][0].duplicate(true)
	extra["id"] = "extra"
	multiple["sources"].append(extra)
	_reject(multiple, "duplicate recovery offer")
	multiple["sources"].pop_back()
	multiple["sources"][0]["kind"] = "moonbell"
	_reject(multiple, "moonbell from starter root")
	multiple = GardenSnapshot.capture(both)
	multiple["recovery"].clear()
	_reject(multiple, "recovery offer without its root")
	empty.add_owner("survivor")
	empty.add_source("found", "survivor", "red", traits, 0, 1)
	_check(GardenSnapshot.capture(empty)["recovery"]["red"] == 0, "reset when viability returns")
	empty.advance_step()
	_check(empty.source_ids().size() == 2 and empty.has_viable_lineage("broadleaf"), "recheck before producing")

	# A structured walker cannot claim to stand on a missing site. Compost
	# clears that reference and preserves the seed's actual garden position.
	var garden := _bank()
	garden.apply(garden.plan_transfer("seed", "walker"))
	var orphan := GardenSnapshot.capture(garden)
	orphan["plants"].remove_at(0)
	_reject(orphan, "dangling walker site")
	var remove := garden.plan_compost("flower")
	remove.confirmed = true
	_check(garden.apply(remove).accepted, "remove the parent of a positioned walker")
	var lone := _reopen(garden)
	_check(lone != null and lone.walker_by_id("walker").position == RED,
		"no required back-reference to an absent parent")
	if lone != null:
		_advance(lone, 32)
		_check(lone.source_ids() == ["seed", "sapling"], "a walker alone preserves red viability")
		_check(lone.apply(lone.plan_planting("seed", BANK)).accepted, "plant after origin is gone")


func _test_continuation() -> void:
	var first := _bank()
	var independent := _bank()
	var untouched := GardenSnapshot.capture(independent)
	first.apply(first.plan_planting("seed", BANK))
	first.apply(first.plan_planting("sapling", FAR))
	_advance(first, 23)
	var second := _reopen(first)
	if second == null:
		return
	for count in [9, 15, 1, 32]:
		_advance(first, count)
		_advance(second, count)
		_check(GardenSnapshot.capture(first) == GardenSnapshot.capture(second), "identical progress, IDs and seeds")
	_check(GardenSnapshot.capture(independent) == untouched, "simultaneous gardens stay independent")
	var ripe := _life(first, "flower").ordinary_source_id
	_check(first.apply(first.plan_planting(ripe, Vector2(350, 210))).accepted, "root generated material")
	var resumed := _reopen(first)
	if resumed != null:
		_advance(resumed, 48)
		_check(resumed.plant_by_id(ripe) != null and resumed.source_by_id(ripe) == null, "no ID reuse after reload")


func _reject(data: Dictionary, reason: String) -> void:
	_check(GardenSnapshot.restore(data, ground) == null, "reject " + reason)


func _test_invalid_lifecycle() -> void:
	var model := _bank()
	model.add_plant("other", "red", traits, 0, 1, FAR)
	var good := GardenSnapshot.capture(model)
	var fields := {
		"ordinary_source_id": ["", "sapling", "missing", "tree", null, 12],
		"growth_steps": [-1, 31, 33, 1.5, null, INF, true],
		"renewal_steps": [-1, 1, 48, 1.5, null, INF, true],
	}
	for key in fields:
		for value in fields[key]:
			var bad := good.duplicate(true)
			bad["plants"][0][key] = value
			_reject(bad, key)
	for recovery in [null, [], {"red": 1}, {"red": 0, "broadleaf": 0, "moonbell": 0}]:
		var bad := good.duplicate(true)
		bad["recovery"] = recovery
		_reject(bad, "invalid starter root")
	for value in [-1, 1, 0.5, 16, "1", NAN, null]:
		var bad := good.duplicate(true)
		bad["recovery"] = {"red": value, "broadleaf": 0}
		_reject(bad, "invalid or unnecessary recovery")
	var invalid := good.duplicate(true)
	invalid["sources"][1]["owner_id"] = "walker"
	_reject(invalid, "walking sapling")
	invalid = good.duplicate(true)
	invalid["sources"][0]["owner_id"] = "other"
	_reject(invalid, "another parent holding the seed")
	model.apply(model.plan_transfer("seed", "walker"))
	invalid = GardenSnapshot.capture(model)
	invalid["plants"][2]["ordinary_source_id"] = "seed"
	_reject(invalid, "two parents claiming one walker")
	invalid = GardenSnapshot.capture(model)
	var extra: Dictionary = invalid["sources"][0].duplicate(true)
	extra["id"] = "another"
	invalid["sources"].append(extra)
	_reject(invalid, "two red seeds on a walker")
	invalid = GardenSnapshot.capture(model)
	invalid["walkers"].clear()
	_reject(invalid, "absent walker")
	invalid = GardenSnapshot.capture(model)
	invalid["walkers"].append("flower")
	_reject(invalid, "conflicting owner roles")
	model.apply(model.plan_planting("seed", BANK))
	invalid = GardenSnapshot.capture(model)
	invalid["plants"].back()["renewal_steps"] = 1
	_reject(invalid, "growing plant with renewal credit")
	_advance(model, 48)
	invalid = GardenSnapshot.capture(model)
	invalid["next_material_id"] = 0
	_reject(invalid, "generated ID beyond the counter")
	for id in ["grown/", "grown/-1", "grown/01", "grown/1.5", "grown/9999999999999999999999999"]:
		invalid = GardenSnapshot.capture(model)
		invalid["plants"].back()["id"] = id
		_reject(invalid, "malformed generated ID")


func _test_counters() -> void:
	var model := _bank()
	_check(not model.add_owner("grown/0") and not model.add_walker("grown/1"), "reserve generated IDs")
	_check(not model.add_source("grown/2", "flower", "dew", traits, 0, 2), "reserve generated source IDs")
	_check(not model.add_plant("grown/3", "red", traits, 0, 3, FAR), "reserve generated plant IDs")
	var saved := GardenSnapshot.capture(model)
	for value in [-1, 1.25, true, "2", null, NAN, INF, 9007199254740992]:
		for key in ["next_planting_order", "next_material_id"]:
			var bad := saved.duplicate(true)
			bad[key] = value
			_reject(bad, key)
		var invalid := saved.duplicate(true)
		invalid["plants"][0]["planting_order"] = value
		_reject(invalid, "invalid order")
	var duplicate := saved.duplicate(true)
	duplicate["plants"][1]["planting_order"] = 0
	_reject(duplicate, "duplicate order")
	saved["next_planting_order"] = 1
	_reject(saved, "next order already taken")
	saved["plants"][0]["planting_order"] = 2
	saved["plants"][1]["planting_order"] = 8
	saved["next_planting_order"] = 9007199254740990
	saved["next_material_id"] = 4294967297
	var gaps := GardenSnapshot.restore(saved, ground)
	_check(gaps != null, "leading, internal and trailing gaps")
	if gaps == null:
		return
	gaps = _reopen(gaps)
	if gaps == null:
		return
	_check(gaps.plant_by_id("flower").planting_order == 2 and gaps.plant_by_id("tree").planting_order == 8,
		"historical orders keep their gaps")
	_check(gaps.apply(gaps.plan_planting("seed", BANK)).accepted, "last exact order")
	_check(gaps.plant_by_id("seed").planting_order == 9007199254740990, "exact chronology")
	_check(not gaps.apply(gaps.plan_planting("sapling", FAR)).accepted, "no rounding past JSON precision")
	_advance(gaps, 48)
	_check(gaps.source_by_id("grown/4294967297") != null, "separate material counter")
	_check(_reopen(gaps) != null, "large counters survive JSON")

	var limit := GardenModel.new(ground)
	limit.add_starter_root()
	_advance(limit, 15)
	var last := GardenSnapshot.capture(limit)
	last["next_material_id"] = GardenModel.MAX_COUNTER - 1
	limit = GardenSnapshot.restore(last, ground)
	_check(not limit.advance_step() and GardenSnapshot.capture(limit) == last, "no partial step on ID exhaustion")
