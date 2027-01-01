extends SceneTree
## Structural edits, ownership conflicts and committed v2 state.

const INLAND := Vector2(526, 266)
const SHORE := Vector2(526, 292)
const WET := Vector2(526, 306)
var traits := TraitVector.new(0.5, 0.25, 0.75, 1)
var ground: GardenGround
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bank := preload("res://pond_bank.tscn").instantiate() as PondBank
	root.add_child(bank)
	ground = bank.ground
	bank.free()
	_test_awaken()
	_test_replacement()
	_test_recondensation()
	_test_move()
	_test_compost()
	_test_walker()
	if failures.is_empty():
		print("Garden tending tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error("FAIL: " + message)


func _advance(model: GardenModel, count: int) -> void:
	for i in count:
		_check(model.advance_step(), "light step")


func _restore(model: GardenModel) -> GardenModel:
	var copy := GardenSnapshot.restore(JSON.parse_string(GardenSnapshot.to_json(model)), ground)
	_check(copy != null and GardenSnapshot.capture(copy) == GardenSnapshot.capture(model), "round trip after edit")
	return copy


func _refuse(model: GardenModel, action: GardenModel.Action, reason: StringName) -> void:
	var before := GardenSnapshot.capture(model)
	_check(model.preview(action).reason == reason and model.apply(action).reason == reason
		and GardenSnapshot.capture(model) == before, "atomic refusal " + str(reason))


func _compost(model: GardenModel, id: String) -> GardenModel.Compost:
	var plan := model.plan_compost(id)
	plan.confirmed = true
	return plan


func _test_awaken() -> void:
	var model := GardenModel.new(ground)
	_check(model.add_plant("red", "red", traits, 1, 2, Vector2(100, 130))
		and model.add_plant("oak", "broadleaf", traits, 0, 3, Vector2(260, 130))
		and model.add_source("drop", "red", "dew", traits, 0, 4)
		and model.add_source("child", "oak", "broadleaf", traits, 0, 5)
		and model.apply(model.plan_planting("child", Vector2(420, 130))).accepted
		and model.add_owner("altar"), "tree and sapling fixture")
	var graph := model._circuit()
	for target in ["red", "child", "altar"]:
		_refuse(model, model.plan_awakening("drop", target),
			&"already_owned" if target == "red" else &"cannot_awaken")
	_refuse(model, model.plan_awakening("drop", "missing"), &"target_unavailable")
	var old := model.plan_awakening("drop", "oak")
	for owner in ["child", "red"]:
		_check(model.apply(model.plan_transfer("drop", owner)).accepted, "generic transfers still allow sprouts")
	_refuse(model, old, &"source_unavailable")
	var wake := model.plan_awakening("drop", "oak")
	var spend := model.plan_transfer("drop", "altar")
	var events: Array[GardenModel.ActionResult] = []
	model.action_resolved.connect(func(result: GardenModel.ActionResult) -> void: events.append(result))
	_check(model.preview(wake).accepted and events.is_empty() and model._circuit() == graph
		and not model.plant_by_id("oak").awake, "preview has no side effects")
	var targets := model.preview_relay(wake)
	_check(targets == PackedVector2Array([Vector2(100, 130)]), "include 160 px, exclude growing trees")
	targets.clear()
	_check(model.preview_relay(wake).size() == 1 and model._circuit() == graph, "detached relay preview")
	_check(model.apply(wake).accepted and events.size() == 1 and events[0].changed_ids == ["drop", "red", "oak"]
		and model.source_by_id("drop") == null and model.plant_by_id("oak").awake
		and model.thread_segments(true).size() == 2 and model._circuit() != graph, "one publication and a dry link at 160")
	_refuse(model, spend, &"source_unavailable")
	_refuse(model, wake, &"source_unavailable")
	_check(model.preview_relay(wake).is_empty(), "a spent bead cannot preview a relay")
	_check(model.add_source("next", "red", "dew", traits, 0, 6), "bead place reopened")
	_refuse(model, model.plan_awakening("next", "oak"), &"cannot_awaken")
	_refuse(model, model.plan_awakening("next", "red"), &"already_owned")
	var resumed := _restore(model)
	_advance(resumed, 1)
	_check(resumed.plant_by_id("oak").charge == CircuitGraph.RELAY_TRANSFER and resumed.shore_contact("oak") == Vector2.INF,
		"relay resumes without light input or grounding")
	_advance(resumed, 31)
	_refuse(resumed, resumed.plan_awakening("drop", "child"), &"source_unavailable")
	var target := resumed.plan_awakening("next", "child")
	_check(resumed.apply(resumed.plan_transplant("child", Vector2(421, 130))).accepted, "move target")
	_refuse(resumed, target, &"target_unavailable")
	var tree := resumed.plant_by_id("oak")
	_check(resumed.apply(resumed.plan_transplant("oak", Vector2(260, 440))).accepted
		and resumed.plant_by_id("oak").awake and resumed.plant_by_id("oak").charge == tree.charge
		and resumed.thread_segments(true).is_empty(), "moving a relay breaks distant links")
	_restore(resumed)


func _test_replacement() -> void:
	var model := GardenModel.new(ground)
	model.add_plant("red", "red", traits, 1, 1, SHORE)
	model.add_plant("oak", "broadleaf", traits, 0, 3, PondBank.BROADLEAF)
	model.add_source("drop", "red", "dew", traits, 0, 4)
	model.add_source("seed", "red", "red", traits, 0, 5)
	_refuse(model, model.plan_awakening("seed", "oak"), &"cannot_awaken")
	var wake := model.plan_awakening("drop", "oak")
	var move := model.plan_transplant("oak", Vector2(350, 225))
	var remove := _compost(model, "oak")
	_check(model.apply(remove).accepted and model.add_plant("oak", "broadleaf", traits, 0, 3, PondBank.BROADLEAF),
		"replace a tree with the same label and location")
	_refuse(model, wake, &"target_unavailable")
	_refuse(model, remove, &"source_unavailable")
	_refuse(model, move, &"source_unavailable")
	_check(model.apply(model.plan_awakening("drop", "oak")).accepted, "deliberate new aim")
	_advance(model, 1)
	_check(model.plant_by_id("red").condensation == 0.25, "donor can immediately condense again")
	_restore(model)


func _test_recondensation() -> void:
	var model := GardenModel.new(ground)
	model.add_plant("bell", "moonbell", traits, 1, 5, SHORE)
	model.add_plant("tree", "broadleaf", traits, 0, 6, PondBank.BROADLEAF)
	model.add_owner("altar")
	_advance(model, 60)
	var bead := model.source_by_id("grown/0")
	_check(bead != null and bead.kind == "dew", "hold real shore dew")
	_check(model.apply(model.plan_awakening(bead.id, "tree")).accepted
		and model.plant_by_id("bell").condensation == 0 and not model.has_viable_lineage("dew"),
		"no credit at awakening")
	model = _restore(model)
	var discharged := 0.0
	for i in 60:
		discharged += model.plant_by_id("bell").charge * CircuitGraph.DISCHARGE
		_advance(model, 1)
		if discharged >= CircuitSolver.DEW_THRESHOLD:
			break
		_check(not model.has_viable_lineage("dew") and model.plant_by_id("bell").condensation == discharged,
			"fresh discharge alone advances the replacement")
	_check(model._holds("bell", "dew") and model.plant_by_id("bell").condensation == 0,
		"a new bead forms only on crossing the threshold")
	for id in model.source_ids():
		if model.source_by_id(id).kind == "dew":
			_check(id != bead.id and model.apply(model.plan_transfer(id, "altar")).accepted
				and model.plant_by_id("bell").condensation == 0, "detachment also leaves an empty contact")


func _test_move() -> void:
	var model := GardenModel.new(ground)
	_check(model.add_plant("first", "red", traits, 1, 1, PondBank.RED)
		and model.add_plant("second", "red", traits, 1, 44, INLAND), "full dry pair")
	var move := model.plan_transplant("second", SHORE)
	var rival := model.plan_transplant("second", Vector2(620, 210))
	var before := GardenSnapshot.capture(model)
	for test in [[WET, &"water"], [Vector2(6, 110), &"outside_bounds"], [PondBank.RED, &"occupied"]]:
		move.position = test[0]
		_refuse(model, move, test[1])
	move.position = SHORE
	_check(model.preview(move).accepted and GardenSnapshot.capture(model) == before, "cancel leaves original intact")
	_check(model.apply(move).accepted and model.shore_contact("second").is_finite()
		and model.plant_by_id("second").condensation == 0 and model._next_planting_order == 2, "new contact")
	_refuse(model, rival, &"source_unavailable")
	_advance(model, 11)
	var plant := model.plant_by_id("second")
	_check(plant.condensation > 0 and not model._holds("second", "dew"), "no early bead")
	var partial := _restore(model)
	_advance(model, 1)
	_check(model._holds("second", "dew"), "fully charged transplant forms a real bead on step 12")
	_advance(model, 36)
	var full := GardenSnapshot.capture(model)
	_check(model.apply(model.plan_transplant("second", INLAND)).accepted, "move with all three attachments")
	full.plants[1].position = [INLAND.x, INLAND.y]
	_check(GardenSnapshot.capture(model) == full and model.source_ids().size() == 4
		and not model.shore_contact("second").is_finite(), "only the position changed")
	_restore(model)
	var near := partial.plan_transplant("second", SHORE + Vector2(1, 0))
	_check(partial.apply(near).accepted and partial.plant_by_id("second").condensation == plant.condensation,
		"skip own footprint and retain shore progress")
	var unfinished := _restore(partial)
	var inland := partial.plan_transplant("second", INLAND)
	partial._next_planting_order = GardenModel.MAX_COUNTER
	_advance(partial, 1)
	var current := partial.plant_by_id("second")
	_check(partial._holds("second", "dew") and not partial.preview(inland).dissipates
		and partial.apply(inland).accepted and partial.plant_by_id("second").charge == current.charge
		and partial.plant_by_id("second").lifecycle.renewal_steps == current.lifecycle.renewal_steps,
		"newly committed bead travels even at order exhaustion")
	_restore(partial)
	inland = unfinished.plan_transplant("second", INLAND)
	_check(unfinished.preview(inland).dissipates and unfinished.apply(inland).dissipates
		and unfinished.plant_by_id("second").condensation == 0, "inland clears only unfinished discharge")
	_restore(unfinished)


func _test_compost() -> void:
	var model := GardenModel.new(ground)
	model.add_starter_root()
	model.add_plant("first", "red", traits, 1, 1, SHORE)
	model.add_plant("tree", "broadleaf", traits, 0, 2, PondBank.BROADLEAF)
	model.add_plant("last", "red", traits, 1, 3, Vector2(700, 303))
	model.discover("moonbell")
	_refuse(model, model.plan_compost("first"), &"confirmation_required")
	var stale := _compost(model, "first")
	_advance(model, 1)
	_refuse(model, stale, &"losses_changed")
	stale = _compost(model, "first")
	_advance(model, 40)
	_refuse(model, stale, &"losses_changed")
	stale = _compost(model, "first")
	_advance(model, 7)
	_refuse(model, stale, &"losses_changed")
	var losses := _compost(model, "first")
	var bud := model.plan_planting("grown/0", INLAND)
	_check(losses.attachments.size() == 3 and model.apply(losses).accepted
		and not model.has_viable_lineage("moonbell") and model.knows("moonbell"), "remove only owned materials")
	_refuse(model, losses, &"source_unavailable")
	_refuse(model, bud, &"source_unavailable")
	var resumed := _restore(model)
	_advance(resumed, 1)
	_check(resumed._holds("last", "moonbell"), "next eligible shore red restores the lineage")
	resumed.apply(_compost(resumed, "tree"))
	_advance(resumed, 3)
	resumed.apply(_compost(resumed, "last"))
	resumed = _restore(resumed)
	_advance(resumed, 13)
	_check(resumed._holds(GardenModel.STARTER_ROOT, "broadleaf") and not resumed.has_viable_lineage("red"),
		"broadleaf alone reaches 16")
	_advance(resumed, 3)
	_check(resumed._holds(GardenModel.STARTER_ROOT, "red") and resumed._next_planting_order == 3,
		"red also recovers with a trailing order gap")
	_restore(resumed)


func _test_walker() -> void:
	var model := GardenModel.new(ground)
	model.add_starter_root()
	model.add_plant("parent", "red", traits, 1, 1, INLAND)
	model.add_source("seed", "parent", "red", traits, 0.25, 8)
	model.add_walker("walker")
	var prior := _compost(model, "parent")
	model.apply(model.plan_transfer("seed", "walker"))
	_check(model.apply(model.plan_transplant("parent", SHORE)).accepted
		and model.plant_by_id("parent").lifecycle.ordinary_source_id == "seed", "move remembers walker")
	_refuse(model, prior, &"source_unavailable")
	var away := _compost(model, "parent")
	model.apply(model.plan_transfer("seed", "parent"))
	_refuse(model, away, &"losses_changed")
	var attached := _compost(model, "parent")
	model.apply(model.plan_transfer("seed", "walker"))
	model.apply(model.plan_transfer("seed", "parent"))
	_refuse(model, attached, &"losses_changed")
	model.apply(model.plan_transfer("seed", "walker"))
	var plant := model.plan_planting("seed", INLAND)
	_check(model.apply(_compost(model, "parent")).changed_ids == ["parent"] and model.preview(plant).accepted,
		"walker keeps its ownership token")
	var resumed := _restore(model)
	_advance(resumed, 20)
	_check(not resumed._holds(GardenModel.STARTER_ROOT, "red") and resumed.source_by_id("seed").owner_id == "walker"
		and resumed.apply(resumed.plan_planting("seed", INLAND)).accepted, "orphan blocks recovery and can still root")
	_restore(resumed)
