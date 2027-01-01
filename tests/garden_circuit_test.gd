extends SceneTree
## One clearing's geometry, electrical transitions, physical dew and in-memory v2.

const SHORE := Vector2(200, 280)
const INLAND := Vector2(100, 280)
var ground := GardenGround.new(Rect2(0, 0, 640, 480), PackedVector2Array([
	Vector2(220, 220), Vector2(260, 220), Vector2(260, 350), Vector2(220, 350),
]))
var traits := TraitVector.new(0.5, 0.25, 0.75, 1.0)
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_contact()
	_test_threads()
	_test_trees()
	_test_multi_hop()
	_test_dense_bank(false)
	_test_dense_bank(true)
	_test_growth()
	_test_first_bud()
	_test_dew(false, 0.0, 52)
	_test_dew(true, 0.0, 22)
	_test_dew(true, 1.0, 12)
	_test_dark()
	_test_preflight()
	_test_simultaneous_beads()
	_test_dew_refusals()
	_test_threshold_json()
	_test_snapshot()
	if failures.is_empty():
		print("Garden circuit tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _advance(model: GardenModel, steps: int, light := true) -> void:
	for i in steps:
		_check(model.advance_step(light), "commit circuit step")


func _reopen(model: GardenModel) -> GardenModel:
	var saved := GardenSnapshot.capture(model)
	var text := GardenSnapshot.to_json(model)
	var reopened := GardenSnapshot.restore(JSON.parse_string(text), ground)
	_check(reopened != null and GardenSnapshot.capture(reopened) == saved, "exact electrical round trip")
	return reopened


func _test_contact() -> void:
	for x in [184.0, 200.0, 207.99]:
		_check(CircuitGraph.contact_at(ground, Vector2(x, 280)) == Vector2(220, 280), "dry shore strip")
	for x in [183.99, 208.0, 210.0, 220.0, 240.0]:
		_check(not CircuitGraph.contact_at(ground, Vector2(x, 280)).is_finite(), "dry inland or wet footprint")
	_check(CircuitGraph.contact_at(ground, Vector2(200, 200)) == Vector2(220, 220), "nearest corner")
	# A larger dry footprint with a shorter reach. The right edge of this soil is x = 220.
	var radius := GardenGround.radius("broadleaf")
	for x in [179.9, 180.0, 187.9, 188.0, 190.0]:
		var hit := CircuitGraph.contact_at(ground, Vector2(x, 280), radius, 8.0)
		_check(hit.is_finite() == (x >= 180 and x < 188), "custom contact interval (32, 40]")
	for bad in [-1.0, 0.0, INF, NAN]:
		_check(not CircuitGraph.contact_at(ground, SHORE, bad).is_finite()
			and not CircuitGraph.contact_at(ground, SHORE, 12, bad).is_finite(), "invalid footprint or reach")
	var graph := CircuitGraph.new()
	graph.sites.append(CircuitGraph.Site.new("wide", Vector2(170, 280), false, radius))
	graph.sites.append(CircuitGraph.Site.new("tree", Vector2(170, 340), true, radius))
	graph.rebuild(ground)
	_check(graph.sites[0].contact == Vector2(220, 280) and graph.sites[1].contact == Vector2.INF,
		"rebuild uses the site's footprint and leaves relays ungrounded")
	var scene: PackedScene = load("res://pond_bank.tscn")
	var bank := scene.instantiate() as PondBank
	bank.position = Vector2(300, 100)
	root.add_child(bank)
	for y in range(266, 307):
		var point := Vector2(526, y)
		var contact := CircuitGraph.contact_at(bank.ground, point)
		_check(contact.is_finite() == (y >= 274 and y <= 299), "real north bank at y=%d" % y)
	bank.free()


func _test_threads() -> void:
	for distance in [39, 40, 140, 141]:
		var model := GardenModel.new(ground)
		model.add_plant("a", "red", traits, 1, 0, Vector2(60, 60))
		model.add_plant("b", "red", traits, 0, 1, Vector2(60 + distance, 60))
		model.advance_step(false)
		var expected := 0.125 if distance in [40, 140] else 0.0
		_check(model.plant_by_id("b").charge == expected, "thread boundary %d" % distance)
		_check(model.plant_by_id("a").condensation == 0, "inland pair stays dry")
	for offset in [9, 10]:
		var model := GardenModel.new(ground)
		model.add_plant("a", "red", traits, 1, 0, Vector2(60, 60))
		model.add_plant("b", "red", traits, 0, 1, Vector2(180, 60))
		model.shore_contact("a")
		model.add_plant("middle", "red", traits, 0, 2, Vector2(120, 60 + offset))
		model.advance_step(false)
		_check(model.plant_by_id("b").charge == (0.125 if offset == 10 else 0.0), "third flower clearance")
	var crossing := GardenModel.new(ground)
	for p in [Vector2(60, 60), Vector2(140, 140), Vector2(60, 140), Vector2(140, 60)]:
		crossing.add_plant(str(p), "red", traits, 1, 1, p)
	_check(crossing._circuit().links.size() == 6, "both diagonals conduct without a junction")
	for kind in ["red", "broadleaf"]:
		var model := GardenModel.new(ground)
		model.add_plant("a", kind, traits, 1, 0, Vector2(180, 280), kind == "broadleaf")
		model.add_plant("b", "red", traits, 0, 1, Vector2(300, 280))
		model.advance_step(false)
		_check(model.plant_by_id("b").charge == 0, "water blocks threads and roots")
	var preview := GardenModel.new(ground)
	preview.add_plant("oak", "broadleaf", traits, 0, 1, Vector2(180, 280))
	preview.add_plant("across", "red", traits, 1, 1, Vector2(300, 280))
	preview.add_plant("far", "red", traits, 1, 2, Vector2(19, 280))
	preview.add_source("drop", "across", "dew", traits, 0, 4)
	var wake := preview.plan_awakening("drop", "oak")
	_check(preview.preview(wake).accepted and preview.preview_relay(wake).is_empty()
		and preview.apply(wake).accepted and preview.thread_segments(true).is_empty(),
		"neither the preview nor the real relay links across water or beyond 160 px")


func _test_trees() -> void:
	var model := GardenModel.new(ground)
	model.add_plant("tree", "broadleaf", traits, 0.75, 1, Vector2(180, 100))
	model.add_plant("red", "red", traits, 0, 2, Vector2(100, 100))
	model.advance_step()
	_check(model.plant_by_id("tree").charge == 0.75 and model.plant_by_id("red").charge == 0.03125,
		"sleeping trees retain charge without relaying or generating")
	model = GardenModel.new(ground)
	_check(not model.add_plant("bad", "red", traits, 1, 0, INLAND, true), "only trees can be awake")
	model.add_plant("tree", "broadleaf", traits, 1, 1, Vector2(250, 100), true)
	model.add_plant("next", "broadleaf", traits, 0, 2, Vector2(410, 100), true)
	model.add_plant("far", "red", traits, 0, 3, Vector2(571, 100))
	for x in [90, 140, 190]:
		model.add_plant(str(x), "red", traits, 0, x, Vector2(x, 100))
	model = _reopen(model)
	if model == null:
		return
	model.advance_step()
	_check(model.plant_by_id("tree").charge == 0.1875 and model.plant_by_id("next").charge == 0.25,
		"four root links, including another relay, generate no light")
	_check(model.plant_by_id("90").charge == 0.21875, "roots reach 160 through other flowers")
	model.advance_step(false)
	_check(model.plant_by_id("far").charge == 0.03125, "roots stop beyond 160")


func _test_multi_hop() -> void:
	# Two dry 144 px relays between isolated flowers. With light off, all
	# received charge must come from the starting flower's single unit.
	var model := GardenModel.new(ground)
	for i in 4:
		var tree := i == 1 or i == 2
		_check(model.add_plant(str(i), "broadleaf" if tree else "red", traits,
			1 if i == 0 else 0, i, Vector2(70 + 144 * i, 90), tree), "three-hop site")
	_check(model._circuit().conductivity == PackedFloat64Array([0.1875, 0.25, 0.1875]),
		"flower to tree, root to root and tree to flower")
	var copy: GardenModel
	for step in range(1, 13):
		model.advance_step(false)
		var total := 0.0
		for i in 4:
			var charge := model.plant_by_id(str(i)).charge
			total += charge
			_check((charge > 0) == (step >= i), "no same-step forwarding")
		_check(absf(total - 1) < 1e-12, "no extra energy at a relay")
		if step == 3:
			var signals := model.link_signals(true)
			_check(signals.size() == 3 and signals[0].x > signals[1].x and signals[1].x > signals[2].x
				and BankFeedback.pulse_strength(signals[0]) > BankFeedback.pulse_strength(signals[1])
				and BankFeedback.pulse_strength(signals[1]) > BankFeedback.pulse_strength(signals[2])
				and BankFeedback.pulse_strength(signals[2]) > 0, "fading three-hop pulse")
			copy = _reopen(model)
		elif step > 3 and copy != null:
			copy.advance_step(false)
			_check(copy.link_signals(true) == model.link_signals(true), "exact flow after reload")
		if step == 8:
			_check(model.plant_by_id("2").charge > 0.18 and model.plant_by_id("3").charge > 0.10,
				"usable light at hops two and three in two seconds")
	_advance(model, 400, false)
	for state in model.link_signals(true):
		_check(BankFeedback.pulse_strength(state) < 1e-10, "no travelling glint at equilibrium")
	_check(model.apply(model.plan_transplant("1", Vector2(72, 394))).accepted
		and model.link_signals(true).size() == 1 and model.link_signals(true)[0].y == 0,
		"rebuilding the graph drops previous edge flows")


func _test_dense_bank(relay: bool) -> void:
	var scene: PackedScene = load("res://pond_bank.tscn")
	var bank := scene.instantiate() as PondBank
	root.add_child(bank)
	var model := GardenModel.new(bank.ground)
	bank.free()
	if relay:
		_check(model.add_plant("hub", "broadleaf", traits, 0, 1, Vector2(614, 190), true), "awake hub")
		for y in [290, 260]:
			for x in range(514, 715, 25):
				var spot := Vector2(x, y)
				_check(model.add_plant(str(spot), "red", traits, 0, 2, spot), "dry row placement")
	else:
		var centre := Vector2(610, 210)
		_check(model.add_plant("hub", "red", traits, 0, 1, centre), "flower hub")
		for i in 20:
			var spot := centre + (Vector2.from_angle(TAU * i / 20) * 80).round()
			_check(model.add_plant(str(i), "red", traits, 0, 2, spot), "dry ring placement")

	var graph := model._circuit()
	var spokes := 0
	for edge in graph.links:
		if edge.x == 0:
			spokes += 1
	_check(spokes == (18 if relay else 20), "all bank neighbours reach the hub")
	var stored := PackedFloat64Array()
	stored.resize(graph.sites.size())
	var residual := 0.0
	var conserved := true
	for step in 512:
		var frame := CircuitSolver.step(graph, stored, true, {})
		var balance := frame.light_input - frame.spill
		for i in stored.size():
			var change := frame.charge[i] - stored[i]
			balance -= change + frame.discharge[i]
			if step >= 480:
				residual = maxf(residual, absf(change))
		if absf(balance) > 1.0e-12:
			conserved = false
		stored = frame.charge
	_check(conserved, "dense bank accounts for every transfer, discharge and spill")
	_check(stored[0] > 0 and stored[0] < 1 and residual < 1.0e-8,
		"full-light bank settles with a %s hub" % ("relay" if relay else "flower"))


func _test_growth() -> void:
	var model := GardenModel.new(ground)
	model.add_owner("holder")
	model.add_source("bud", "holder", "moonbell", traits, 0.25, 1)
	model.apply(model.plan_planting("bud", SHORE))
	var growing := model._circuit()
	_advance(model, 31)
	_check(model._circuit() == growing, "growth reuses the graph until maturity")
	_check(not model.shore_contact("bud").is_finite(), "growing plants have no contact")
	model.advance_step()
	_check(model.shore_contact("bud") == Vector2(220, 280), "maturity invalidates cached geometry")
	var mature := model._circuit()
	_check(mature != growing, "maturity replaces the graph")
	_check(model.plant_by_id("bud").charge == 0.25, "preserve seed charge through final growth step")
	model.advance_step()
	_check(model.plant_by_id("bud").condensation == 0.0625, "first discharge on following step")
	_advance(model, 80)
	_check(model.has_viable_lineage("dew") and model._circuit() == mature, "dew and renewal reuse the graph")


func _test_first_bud() -> void:
	var model := GardenModel.new(ground)
	model.discover("moonbell")
	model.add_plant("inland", "red", traits, 0, 1, INLAND)
	model.add_owner("holder")
	# Lexical order, variation and proximity all favour the later plant.
	for row in [["z", 91, SHORE], ["a", 2, SHORE + Vector2(6, 50)]]:
		_check(model.add_source(row[0], "holder", "red", traits, 0.5, row[1])
			and model.apply(model.plan_planting(row[0], row[2])).accepted, "root simultaneous candidates")
	_advance(model, 31)
	_check(model.knows("moonbell") and not model.has_viable_lineage("moonbell"),
		"neither a sprout nor an inland parent supplies a bud")
	var data := GardenSnapshot.capture(model)
	data["next_material_id"] = GardenModel.MAX_COUNTER
	var exhausted := GardenSnapshot.restore(data, ground)
	_check(not exhausted.advance_step() and GardenSnapshot.capture(exhausted) == data,
		"without a bud ID even the final growth step must wait")
	var reopened := _reopen(model)
	model.advance_step()
	_check(reopened != null and reopened.advance_step() and GardenSnapshot.capture(reopened) == GardenSnapshot.capture(model),
		"stable result when reopened just before simultaneous maturity")
	var bud := model.source_by_id("grown/0")
	_check(model.source_ids().size() == 1 and bud != null and bud.owner_id == "z" and bud.kind == "moonbell",
		"the earliest planted eligible red alone grows a side bud despite discovery")
	if bud == null:
		return
	_check(bud.charge == 0 and bud.traits.to_array() == traits.to_array()
		and bud.variation_seed == "grown/0/moonbell/91".hash(), "bud inherits history with its own variation")
	_check(model.plant_by_id("z").charge == 0.5 and model.plant_by_id("z").lifecycle.ordinary_source_id.is_empty(),
		"maturity opens a side bud without conducting or using the ordinary place")
	model = _reopen(model)
	if model == null:
		return
	_advance(model, 3)
	_check(model.source_ids() == [bud.id], "both bank plants respect the existing bud after reload")
	_check(model.apply(model.plan_planting(bud.id, Vector2(350, 100))).accepted, "root the real side bud")
	_advance(model, 31)
	_check(model.source_ids().all(func(id): return model.source_by_id(id).kind != "moonbell"),
		"a growing moonbell prevents another side bud")
	_advance(model, 49)
	var ordinary := model.plant_by_id(bud.id).lifecycle.ordinary_source_id
	_check(not ordinary.is_empty() and model.source_by_id(ordinary).owner_id == bud.id,
		"moonbell matures and ripens its own seed")
	for id in model.source_ids():
		if model.source_by_id(id).kind == "moonbell":
			_check(id == ordinary, "a mature moonbell blocks further red side buds")
	var held := _trial(false, 0.0)
	held.add_owner("holder")
	held.add_source("violet", "holder", "moonbell", traits, 0, 99)
	var occupied := GardenSnapshot.capture(held)
	occupied["next_material_id"] = GardenModel.MAX_COUNTER
	held = GardenSnapshot.restore(occupied, ground)
	_check(held.advance_step() and held.source_ids() == ["violet"],
		"a viable source elsewhere prevents a bud without reserving a spare ID")


func _trial(linked: bool, initial: float) -> GardenModel:
	var model := GardenModel.new(ground)
	model.add_plant("shore", "red", traits, initial, 11, SHORE)
	if linked:
		model.add_plant("inland", "red", traits, 1.0, 22, INLAND)
	return model


func _test_dew(linked: bool, initial: float, steps: int) -> void:
	var model := _trial(linked, initial)
	_advance(model, steps - 1)
	_check(not model.has_viable_lineage("dew") and model.plant_by_id("shore").condensation > 0,
		"no early dew before step %d" % steps)
	var reopened := _reopen(model)
	model.advance_step()
	if reopened == null:
		return
	reopened.advance_step()
	_check(GardenSnapshot.capture(model) == GardenSnapshot.capture(reopened), "same bead and history after reload")
	var bead: GardenModel.Source
	for id in model.source_ids():
		if model.source_by_id(id).kind == "dew":
			bead = model.source_by_id(id)
	_check(bead != null and bead.owner_id == "shore", "physical dew on step %d" % steps)
	if bead == null:
		return
	_check(bead.traits.to_array() == traits.to_array() and bead.charge == 0.0, "uncharged inherited dew")
	_check(model.plant_by_id("shore").condensation == 0.0, "clear overshoot")
	_check(not model.add_source("duplicate", "shore", "dew", traits, 0, 1), "one bead per plant")
	_advance(model, 200)
	# Ordinary visitors can weave and renew independently of a held bead.
	var beads := model.source_ids().filter(func(id): return model.source_by_id(id).kind == "dew")
	_check(beads == [bead.id] and model.source_by_id(bead.id).owner_id == "shore"
		and model.plant_by_id("shore").condensation == 0, "held bead cannot prepay a second bead")
	var prior := model.plant_by_id("shore").charge
	model.advance_step(false)
	_check(model.plant_by_id("shore").charge < prior, "held bead still discharges")
	model.add_owner("altar")
	_check(model.apply(model.plan_transfer(bead.id, "altar")).accepted, "existing transfer frees the contact")
	model = _reopen(model)
	if model != null:
		prior = model.plant_by_id("shore").charge
		model.advance_step(false)
		_check(model.plant_by_id("shore").condensation == prior / 4, "fresh credit after transfer")


func _test_dark() -> void:
	var model := _trial(true, 0.0)
	model.add_starter_root()
	_advance(model, 4, false)
	_check(model.plant_by_id("inland").charge < 1 and model.plant_by_id("shore").condensation > 0,
		"darkness permits transfer and condensation")
	_check(not model.has_viable_lineage("moonbell"), "darkness holds back a new side bud")
	_check(model.plant_by_id("inland").lifecycle.renewal_steps == 0
		and GardenSnapshot.capture(model)["recovery"]["broadleaf"] == 0, "no dark renewal or recovery")


func _test_preflight() -> void:
	var model := _trial(false, 1)
	model.add_starter_root()
	var data := GardenSnapshot.capture(model)
	data["plants"][0]["renewal_steps"] = 47
	data["plants"][0]["condensation"] = 1.25
	data["recovery"]["broadleaf"] = 15
	data["next_material_id"] = GardenModel.MAX_COUNTER - 3
	model = GardenSnapshot.restore(data, ground)
	var clock := GardenClock.new(model)
	_check(clock.advance(0.25) == GardenClock.Result.STEP_REFUSED and clock.pending_seconds() == 0.25,
		"three remaining IDs cannot fund dew, renewal, recovery and a bud")
	_check(GardenSnapshot.capture(model) == data, "refusal preserves charge, progress and identity")
	data["next_material_id"] = GardenModel.MAX_COUNTER - 4
	model = GardenSnapshot.restore(data, ground)
	_check(model.advance_step(), "exactly four IDs suffice")
	var ids := model.source_ids()
	_check(ids.size() == 4 and model.source_by_id(ids[0]).kind == "dew" and model.source_by_id(ids[1]).kind == "red"
		and model.source_by_id(ids[2]).kind == "broadleaf" and model.source_by_id(ids[3]).kind == "moonbell",
		"stable allocation at the exact threshold")
	data["next_material_id"] = GardenModel.MAX_COUNTER
	model = GardenSnapshot.restore(data, ground)
	_check(not model.advance_step(false) and GardenSnapshot.capture(model) == data, "dark bead also needs an ID")
	data["next_material_id"] = GardenModel.MAX_COUNTER - 1
	model = GardenSnapshot.restore(data, ground)
	_check(model.advance_step(false) and model.source_ids().size() == 1 and model.has_viable_lineage("dew"),
		"darkness needs only the bead ID")


func _test_simultaneous_beads() -> void:
	var model := _trial(false, 1)
	model.add_plant("second", "red", traits, 1, 1, SHORE + Vector2(0, 50))
	model.add_starter_root()
	var data := GardenSnapshot.capture(model)
	for plant in data["plants"]:
		plant["condensation"] = 1.25
		plant["renewal_steps"] = 47
	data["recovery"]["broadleaf"] = 15
	data["next_material_id"] = GardenModel.MAX_COUNTER - 5
	model = GardenSnapshot.restore(data, ground)
	_check(not model.advance_step() and GardenSnapshot.capture(model) == data,
		"one missing ID refuses both beads, both seeds, recovery and the sole bud together")
	data["next_material_id"] -= 1
	model = GardenSnapshot.restore(data, ground)
	_check(model.advance_step() and model.source_ids().size() == 6, "exact simultaneous budget")
	var expected := [["dew", "shore"], ["dew", "second"], ["red", "shore"], ["red", "second"],
		["broadleaf", GardenModel.STARTER_ROOT], ["moonbell", "shore"]]
	for i in expected.size():
		var source := model.source_by_id("grown/" + str(data["next_material_id"] + i))
		_check(source != null and [source.kind, source.owner_id] == expected[i], "stable simultaneous IDs")
	_reopen(model)


func _test_dew_refusals() -> void:
	var model := _trial(true, 1)
	model.add_owner("altar")
	model.add_source("gift", "altar", "dew", traits, 0, 1)
	model.add_source("held", "inland", "dew", traits, 0, 2)
	var plan := model.plan_transfer("gift", "shore")
	_check(model.preview(plan).accepted, "empty shore can receive a bead")
	model.advance_step(false)
	var before := GardenSnapshot.capture(model)
	for action in [plan, model.plan_transfer("gift", "inland")]:
		_check(model.preview(action).reason == &"invalid_attachment"
			and model.apply(action).reason == &"invalid_attachment", "reject partial or occupied contact")
		_check(GardenSnapshot.capture(model) == before, "refusal preserves the bead and contact credit")


func _test_threshold_json() -> void:
	var model := _trial(false, 0)
	model.add_owner("altar")
	model.add_source("seed", "altar", "red", traits, 0.1, 7)
	var data := GardenSnapshot.capture(model)
	# One binary64 spacing below 1.5. The next dark discharge supplies exactly that spacing.
	data["plants"][0]["condensation"] = 1.5 - pow(2.0, -52)
	data["plants"][0]["charge"] = pow(2.0, -50)
	model = GardenSnapshot.restore(data, ground)
	var text := GardenSnapshot.to_json(model)
	_check(text.contains("f64:fffffffffffff73f") and text.contains("f64:9a9999999999b93f"),
		"exact little-endian condensation and source charge")
	var restored := _reopen(model)
	if restored == null:
		return
	_check(not restored.has_viable_lineage("dew"), "below threshold before discharge")
	restored.advance_step(false)
	_check(restored.has_viable_lineage("dew") and restored.plant_by_id("shore").condensation == 0,
		"first discharge after reload reaches the exact threshold")


func _test_snapshot() -> void:
	var model := _trial(true, 1)
	var data := GardenSnapshot.capture(model)
	for value in [-1, 1.5, 1.6, INF, NAN, true, "0", null, "f64:123", "f64:000000000000000x",
			"f64:000000000000f07f", "f64:000000000000f87f"]:
		var bad := data.duplicate(true)
		bad["plants"][0]["condensation"] = value
		_check(GardenSnapshot.restore(bad, ground) == null, "reject invalid condensation")
	for value in [true, 0, null]:
		var bad := data.duplicate(true)
		bad["plants"][0]["awake"] = value
		_check(GardenSnapshot.restore(bad, ground) == null, "reject invalid relay")
	data["plants"][1]["condensation"] = 0.5
	_check(GardenSnapshot.restore(data, ground) == null, "inland plant cannot have contact credit")
	data["plants"][1]["condensation"] = 0.0
	data["plants"][0]["growth_steps"] = 31
	data["plants"][0]["condensation"] = 0.25
	_check(GardenSnapshot.restore(data, ground) == null, "sprout cannot have contact credit")
	_advance(model, 12)
	data = GardenSnapshot.capture(model)
	data["plants"][0]["condensation"] = 0.5
	_check(GardenSnapshot.restore(data, ground) == null, "occupied bead cannot have credit")
	data["plants"][0]["condensation"] = 0.0
	var beads: Array = data["sources"].filter(func(source): return source["kind"] == "dew")
	var extra: Dictionary = beads[0].duplicate(true)
	extra["id"] = "extra"
	data["sources"].append(extra)
	_check(GardenSnapshot.restore(data, ground) == null, "reject two beads on one plant")
