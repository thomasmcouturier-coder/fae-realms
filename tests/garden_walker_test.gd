extends SceneTree
## Pure 4 Hz proposals, swept navigation and physical ownership. No live scene.

const SHORE := Vector2(526, 292)
const INLAND := Vector2(500, 222)
const TRUNK := Vector2(488, 266)
const CORNER := Vector2(540, 252)
const OPEN := Vector2(230, 120)

var ground: GardenGround
var traits := TraitVector.new(0.5, 0.875, 0.25, 1.0)
var failures: Array[String] = []


func _initialize() -> void:
	var bank := preload("res://pond_bank.tscn").get_state()
	var pond: PackedVector2Array
	var offset: Vector2
	for i in bank.get_node_count():
		if bank.get_node_name(i) == &"Water":
			for j in bank.get_node_property_count(i):
				match bank.get_node_property_name(i, j):
					&"polygon": pond = bank.get_node_property_value(i, j)
					&"position": offset = bank.get_node_property_value(i, j)
	ground = GardenGround.new(PondBank.BOUNDS, Transform2D(0.0, offset) * pond)
	_test_sweep()
	_test_thresholds()
	_test_competition()
	_test_recovery()
	_test_trip(false, 13)
	_test_trip(true, 16)
	_test_preview()
	_test_edits()
	_test_refusal()
	_test_clock()
	_test_capacity()
	_test_offers()
	if failures.is_empty():
		print("Garden walker tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		push_error("FAIL: " + description)


func _test_sweep() -> void:
	var terrain := GardenGround.new(Rect2(0, 0, 320, 260), PackedVector2Array([
		Vector2(100, 100), Vector2(200, 100), Vector2(200, 200), Vector2(100, 200),
	]))
	var nav := WalkerNavigation.new(terrain)
	var a := Vector2(91, 98)
	var b := Vector2(98, 91)
	_check(nav.is_clear(a, a) and nav.is_clear(b, b) and not nav.is_clear(a, b),
		"clear endpoints cannot cut across a wet corner")
	_check(not nav.is_clear(Vector2(92, 70), Vector2(92, 230))
		and nav.is_clear(Vector2(91.99, 70), Vector2(91.99, 230)), "8 px along the closing edge")
	_check(not nav.is_clear(Vector2(7, 10), a) and nav.is_clear(Vector2(8, 10), a)
		and nav.route(Vector2.INF, b).is_empty() and not nav.is_clear(a, Vector2(10, NAN)),
		"inset bounds and invalid endpoints")
	_check(nav.route(a, Vector2(120, 120)).is_empty(), "no snapping out of water")
	a = Vector2(70, 150)
	b = Vector2(230, 150)
	var path := nav.route(a, b)
	_check(path.size() > 1 and path[-1] == b and nav.route(a, b) == path, "repeatable detour around water")
	for corner in path:
		_check(nav.is_clear(a, corner), "sweep every shortcut")
		a = corner
	nav = WalkerNavigation.new(ground, PackedVector2Array([Vector2(100, 100)]))
	a = Vector2(97, 139.95)
	b = Vector2(103, 139.95)
	_check(nav.is_clear(a, a) and nav.is_clear(b, b) and not nav.is_clear(a, b),
		"even one six-pixel step can graze a trunk between endpoints")


func _pair() -> CircuitGraph:
	var graph := CircuitGraph.new()
	graph.sites.append(CircuitGraph.Site.new("shore", SHORE, false))
	graph.sites.append(CircuitGraph.Site.new("inland", INLAND, false))
	graph.rebuild(ground)
	return graph


func _test_thresholds() -> void:
	_check(WalkerSteering.STEP_DISTANCE / GardenModel.STEP_SECONDS == 24.0, "24 px per active second")
	var graph := _pair()
	var nav := WalkerNavigation.new(ground)
	var start := WalkerState.new("shore", SHORE)
	var steering := WalkerSteering.new(graph, PackedFloat64Array([0.25, 0.25]), nav)
	_check(steering.propose(start).activity == WalkerState.Activity.AT_SITE, "flat field rests")
	steering = WalkerSteering.new(graph, PackedFloat64Array([0.25, 0.374999]), nav)
	_check(steering.propose(start).position == SHORE, "just below departure")
	steering = WalkerSteering.new(graph, PackedFloat64Array([0.25, 0.375]), nav)
	var departed := steering.propose(start)
	_check(departed.destination_id == "inland" and departed.departure_potential == 0.25
		and start.position == SHORE and start.route.is_empty(), "inclusive departure and detached input")
	steering = WalkerSteering.new(graph, PackedFloat64Array([0.75, 0.3125]), nav)
	var continued := steering.propose(departed)
	_check(continued.activity == WalkerState.Activity.WALKING and continued.position != departed.position,
		"continue at 1/16 above departure even when the origin surges")
	steering = WalkerSteering.new(graph, PackedFloat64Array([0.0, 0.312499]), nav)
	var stopped := steering.propose(continued)
	_check(stopped.activity == WalkerState.Activity.STRANDED and stopped.position == continued.position
		and stopped.route.is_empty() and stopped.destination_id.is_empty(), "below continuation stops in place")
	steering = WalkerSteering.new(graph, PackedFloat64Array([0.25, 0.35]), nav)
	_check(steering.propose(stopped).position == stopped.position, "a restart needs the full rise")
	graph.sites[1].position = SHORE - Vector2(36, 48)
	steering = WalkerSteering.new(graph, PackedFloat64Array([0.0, 1.0]), nav)
	for i in 10:
		start = steering.propose(start)
	_check(start.position == graph.sites[1].position and start.activity == WalkerState.Activity.AT_SITE,
		"a 60 px diagonal takes exactly ten steps")


func _test_competition() -> void:
	var terrain := GardenGround.new(Rect2(0, 0, 300, 150), PackedVector2Array([
		Vector2(265, 110), Vector2(285, 110), Vector2(285, 130), Vector2(265, 130),
	]))
	var origin := Vector2(88, 75)
	var graph := CircuitGraph.new()
	graph.sites.append(CircuitGraph.Site.new("origin", origin, false))
	graph.sites.append(CircuitGraph.Site.new("z", Vector2(212, 75), false))
	graph.sites.append(CircuitGraph.Site.new("a", Vector2(32, 75), false))
	graph.rebuild(terrain)
	graph.links.reverse()
	var walker := WalkerState.new("origin", origin)
	var nav := WalkerNavigation.new(terrain)
	var steering := WalkerSteering.new(graph, PackedFloat64Array([0.0, 0.5, 0.5]), nav)
	_check(steering.propose(walker).destination_id == "z", "planting order wins regardless of link order or name")
	var barrier := PackedVector2Array([Vector2(150, 39), Vector2(150, 111)])
	nav = WalkerNavigation.new(terrain, barrier)
	steering = WalkerSteering.new(graph, PackedFloat64Array([0.0, 1.0, 0.5]), nav)
	_check(steering.propose(walker).destination_id == "a", "exclude an unreachable stronger rise")
	steering = WalkerSteering.new(graph, PackedFloat64Array([0.0, 1.0, 0.0]), nav)
	_check(steering.propose(walker).position == origin, "stay when no route qualifies")


func _test_recovery() -> void:
	var graph := CircuitGraph.new()
	var origin := Vector2(240, 130)
	for spec in [["relay", 35], ["dim", 50], ["far", 141], ["older", 140], ["newer", -140]]:
		graph.sites.append(CircuitGraph.Site.new(spec[0], origin + Vector2(spec[1], 0), spec[0] == "relay"))
	var levels := PackedFloat64Array([1.0, 0.124, 1.0, 0.125, 0.5])
	var state := WalkerState.new("", origin)
	state.strand()
	state.departure_potential = 1.0
	var steering := WalkerSteering.new(graph, levels, WalkerNavigation.new(ground))
	var next := steering.propose(state)
	_check(next.destination_id == "older" and next.position == origin + Vector2(6, 0)
		and state.position == origin and state.departure_potential == 1.0,
		"bare ground uses the inclusive 140 px reach and rise, skips relays and breaks ties by planting order")
	var blocked := PackedVector2Array([graph.sites[3].position])
	steering = WalkerSteering.new(graph, levels, WalkerNavigation.new(ground, blocked))
	_check(steering.propose(state).destination_id == "newer", "skip a blocked recovery route")


func _garden(detour := false) -> GardenModel:
	var model := GardenModel.new(ground)
	_check(model.add_plant("shore", "red", traits, 0, 1, SHORE)
		and model.add_plant("inland", "red", traits, 1, 2, INLAND)
		and model.add_source("seed", "shore", "red", traits, 0.1875, 3), "ordinary shore seed")
	if detour:
		_check(model.add_plant("oak", "broadleaf", traits, 0, 4, TRUNK), "blocking trunk")
	return model


func _test_trip(detour: bool, steps: int) -> void:
	var model := _garden(detour)
	var graph := model._circuit()
	var nav := model._walker_navigation()
	var route := nav.route(SHORE, INLAND)
	var expected := PackedVector2Array([CORNER, INLAND]) if detour else PackedVector2Array([INLAND])
	_check(route == expected, "reference route %s, got %s" % [expected, route])
	var stale := model.plan_planting("seed", OPEN)
	var review := model.plan_compost("shore")
	review.confirmed = true
	var before := GardenSnapshot.capture(model)
	var preview := model.preview_walk("seed")
	_check(preview != null and preview.origin == SHORE and preview.route == expected
		and preview.destination == WalkPreview.Destination.FLOWER and preview.target_id == "inland"
		and preview.target_position == INLAND and preview.reason == "Drawn toward a brighter flower.",
		"preview starts at the root and includes every swept corner")
	var detached := preview.route
	detached.clear()
	_check(preview.route == expected and model.preview_walk("seed").route == expected
		and GardenSnapshot.capture(model) == before and model.preview(stale).accepted,
		"a preview exposes no live route, handoff or v2 state")
	var proposed := GardenStep.preflight(model, true)
	_check(proposed.motion.has("seed") and GardenSnapshot.capture(model) == before
		and model.preview(stale).accepted, "uncommitted departure is invisible")
	var live: GardenModel.Planting
	for i in range(1, steps + 1):
		_check(model.advance_step(), "commit step %d" % i)
		var seed := model.source_by_id("seed")
		var walker := model.walker_by_id(seed.owner_id)
		_check(walker != null and model._circuit() == graph and model._walker_navigation() == nav,
			"motion reuses stationary geometry")
		if walker == null:
			return
		if i == 1:
			_check(not model.preview(stale).accepted and model.preview(review).reason == &"losses_changed",
				"departure replaces ownership once and changes the compost losses")
			live = model.plan_planting("seed", OPEN)
		var distance := i * 6.0
		var spot := SHORE.move_toward(INLAND, distance)
		if detour:
			var first := SHORE.distance_to(CORNER)
			spot = SHORE.move_toward(CORNER, distance) if distance <= first else CORNER.move_toward(INLAND, distance - first)
		_check(walker.position.distance_to(spot) < 0.001 and (walker.position == INLAND) == (i == steps),
			"6 px including the corner remainder on step %d, expected %s got %s" % [i, spot, walker.position])
		if i < steps:
			var saved := GardenSnapshot.to_json(model)
			var remaining := model.preview_walk("seed")
			_check(remaining.origin == walker.position and remaining.target_id == walker.destination_id
				and remaining.route == walker.route and remaining.target_position == INLAND
				and GardenSnapshot.to_json(model) == saved and preview.route == expected,
				"the published walk matches the remaining preview and leaves prior readings intact")
		_check(model.preview(live).accepted and seed.charge == 0.1875 and seed.variation_seed == 3
			and seed.traits.to_array() == traits.to_array(), "motion retains token, charge and history")
		walker.position = Vector2.ZERO
		walker.route.clear()
	var owner := model.source_by_id("seed").owner_id
	var arrived := model.walker_by_id(owner)
	_check(arrived.activity == WalkerState.Activity.AT_SITE and arrived.site_id == "inland"
		and arrived.position == INLAND and arrived.route.is_empty(), "arrive exactly at the flower")
	for i in WalkerState.REST_STEPS - 1:
		model.advance_step()
	_check(model.walker_by_id(owner).rest_steps == 7 and model.source_by_id("seed").charge == 0.1875
		and model.plant_by_id("shore").lifecycle.ordinary_source_id == "seed",
		"a weaker destination cannot drain the seed or release its place during rest")
	var patch := model.preview_walk("seed")
	var unattended := GardenSnapshot.restore(GardenSnapshot.capture(model), ground)
	_check(unattended != null and unattended.preview_walk("seed").route == patch.route
		and unattended.advance_step() and unattended.cluster_by_id("seed") != null
		and patch.destination == WalkPreview.Destination.PATCH
		and patch.target_position == unattended.cluster_by_id("seed").position
		and unattended.preview_walk("seed") == null
		and unattended.cluster_by_id("seed").charge == 0.1875 and not unattended.is_walker(owner)
		and unattended.plant_by_id("shore").lifecycle.ordinary_source_id.is_empty(),
		"without player intervention the visitor weaves on the eighth step")
	_check(model.apply(live).accepted and not model.is_walker(owner) and model.walker_by_id(owner) == null
		and model.plant_by_id("shore").lifecycle.ordinary_source_id.is_empty(), "explicit planting retires the walk")


func _test_preview() -> void:
	var model := GardenModel.new(ground)
	var donor := Vector2(350, 165)
	_check(model.add_plant("donor", "red", traits, 1, 0, donor)
		and model.add_source("child", "donor", "red", traits, 0, 7)
		and model.add_plant("peer", "red", traits, 1, 2, donor + Vector2.RIGHT * 100)
		and model.add_source("dew", "donor", "dew", traits, 0, 1), "flat inland fixture")
	_check(model.preview_walk("missing") == null and model.preview_walk("donor") == null
		and model.preview_walk("dew") == null, "only physical walking seeds have a preview")
	var flat := model.preview_walk("child")
	_check(flat.reason == "The nearby flowers hold equal light." and flat.route.is_empty()
		and not flat.target_position.is_finite() and model.advance_step()
		and model.source_by_id("child").owner_id == "donor", "flat field has no phantom trip")
	_check(model.add_plant("tree", "broadleaf", traits, 1, 1, donor + Vector2.LEFT * 108, true),
		"an awake canopy can draw a visitor from the saturated donor")
	var gathering := model.preview_walk("child")
	_check(gathering.reason == "Gathering light before weaving." and gathering.route.is_empty()
		and model.advance_step() and model.preview_walk("child").reason.contains("Charging"),
		"no invented patch before the seed charges")
	model.set_source_charge("child", WalkerState.CAPACITY)
	for i in WalkerState.REST_STEPS - 1:
		_check(model.preview_walk("child").route.is_empty() and model.advance_step(), "rest before choosing soil")
	var before := GardenSnapshot.to_json(model)
	var canopy := model.preview_walk("child")
	_check(canopy.destination == WalkPreview.Destination.CANOPY and canopy.reason.contains("Broadleaf")
		and canopy.route == PackedVector2Array([canopy.target_position]) and canopy.origin == donor
		and canopy.target_position.x < donor.x and GardenSnapshot.to_json(model) == before,
		"preview the actual dry patch without reserving it")
	model.advance_step()
	var walker := model.walker_by_id(model.source_by_id("child").owner_id)
	_check(walker.weave_target == canopy.target_position and model.preview_walk("child").origin == walker.position
		and model.preview_walk("child").route == canopy.route, "canopy walker follows the proposed weave")

	# A rise of exactly 1/8 now falls below threshold after the first exchange.
	model = GardenModel.new(ground)
	model.add_plant("dim", "red", traits, 0, 3, donor)
	model.add_plant("light", "red", traits, WalkerSteering.DEPARTURE_RISE, 2, donor + Vector2.RIGHT * 80)
	model.add_source("child", "dim", "red", traits, 0, 5)
	_check(model.preview_walk("child").route.is_empty() and model.advance_step()
		and model.source_by_id("child").owner_id == "dim", "use proposed voltages, not stale charge")


func _compost(model: GardenModel, id: String) -> void:
	var plan := model.plan_compost(id)
	plan.confirmed = true
	_check(model.apply(plan).accepted, "compost " + id)


func _test_edits() -> void:
	var model := _garden()
	model.add_owner("walker/seed")
	model.advance_step()
	var owner := model.source_by_id("seed").owner_id
	_check(owner != "walker/seed" and not model.is_walker("walker/seed"), "never replace a registered owner")
	var selected := model.plan_planting("seed", OPEN)
	var nav := model._walker_navigation()
	var from := model.walker_by_id(owner).position
	_check(model.add_plant("oak", "broadleaf", traits, 0, 4, TRUNK), "new obstacle on a live route")
	var preview := model.preview_walk("seed")
	model.advance_step()
	var rerouted := model.walker_by_id(owner)
	_check(preview.origin == from and preview.route == rerouted.route, "preview replans around a new trunk")
	_check(model._walker_navigation() != nav and rerouted.route == PackedVector2Array([CORNER, INLAND])
		and rerouted.position.is_equal_approx(from.move_toward(CORNER, 6.0)), "replan from current position")
	_compost(model, "inland")
	_check(model.preview_walk("seed").route.is_empty(), "compost immediately removes the destination")
	model.advance_step()
	var stranded := model.walker_by_id(owner)
	_check(stranded.activity == WalkerState.Activity.STRANDED and stranded.position == rerouted.position
		and stranded.route.is_empty() and model.preview(selected).accepted
		and model.source_by_id("seed").charge == 0.1875, "lost target leaves a plantable seed in place")
	_check(model.apply(model.plan_transplant("oak", Vector2(100, 140))).accepted
		and model.add_plant("new", "moonbell", traits, 1, 5, INLAND), "new reachable neighbour")
	model.advance_step()
	var resumed := model.walker_by_id(owner)
	_check(resumed.destination_id == "new" and resumed.route == PackedVector2Array([INLAND])
		and resumed.position.is_equal_approx(stranded.position.move_toward(INLAND, 6.0)), "resume without snapping")
	_compost(model, "shore")
	model.advance_step()
	_check(model.walker_by_id(owner).position != resumed.position and model.has_viable_lineage("red")
		and model.apply(selected).accepted and not model.apply(selected).accepted
		and model.plant_by_id("seed").charge == 0.1875, "departed seed survives parent and can be spent just once")


func _test_refusal() -> void:
	var data := GardenSnapshot.capture(_garden())
	data["next_material_id"] = GardenModel.MAX_COUNTER
	var model := GardenSnapshot.restore(data, ground)
	var selected := model.plan_planting("seed", OPEN)
	_check(not model.advance_step() and GardenSnapshot.capture(model) == data
		and model.preview(selected).accepted, "bud ID exhaustion also refuses departure")
	_check(model.advance_step(false) and not model.preview(selected).accepted, "stored gradient acts in darkness")
	var owner := model.source_by_id("seed").owner_id
	var before := model.walker_by_id(owner)
	var saved := GardenSnapshot.capture(model)
	_check(not model.advance_step() and GardenSnapshot.capture(model) == saved
		and model.walker_by_id(owner).position == before.position and model.walker_by_id(owner).route == before.route,
		"refused light step cannot advance an existing walk")


func _test_clock() -> void:
	var reference := _garden(true)
	var clock := GardenClock.new(reference)
	clock.advance(3.25)
	clock.advance(0.0)
	var owner := reference.source_by_id("seed").owner_id
	var expected := reference.walker_by_id(owner)
	for fps in [30, 60, 120]:
		var model := _garden(true)
		clock = GardenClock.new(model)
		for frame in 3 * fps:
			clock.advance(1.0 / fps)
		clock.advance(0.25)
		var actual := model.walker_by_id(owner)
		_check(actual.position == expected.position and actual.route == expected.route
			and GardenSnapshot.capture(model) == GardenSnapshot.capture(reference), "same as catch-up at %d FPS" % fps)


func _test_capacity() -> void:
	var model := _garden()
	model.add_walker("carrier")
	var transfer := model.plan_transfer("seed", "carrier")
	_check(model.preview(transfer).accepted and model.set_source_charge("seed", 0.250001), "charge before transfer")
	_check(model.preview(transfer).reason == &"over_capacity" and model.apply(transfer).reason == &"over_capacity"
		and model.walker_by_id("carrier") == null, "preview and commit check the current charge")
	model.advance_step()
	_check(model.source_by_id("seed").owner_id == "shore" and model.source_by_id("seed").charge == 0.250001,
		"automatic departure cannot clip an overfull seed")
	_check(model.set_source_charge("seed", 0.25) and model.apply(transfer).accepted, "exactly full can depart")
	var selected := model.plan_planting("seed", OPEN)
	_check(not model.set_source_charge("seed", 0.250001) and model.source_by_id("seed").charge == 0.25
		and model.preview(selected).accepted, "no overcharging on a walker")
	var saved := GardenSnapshot.capture(model)
	saved["sources"][0]["charge"] = 0.250001
	_check(GardenSnapshot.restore(saved, ground) == null, "reject overfull mobile material at the existing boundary")
	_check(model.apply(model.plan_transfer("seed", "shore")).accepted and model.walker_by_id("carrier") == null
		and model.is_walker("carrier") and not model.preview(selected).accepted, "return leaves a reusable owner")
	model.add_owner("walker")
	model.add_owner("altar")
	_check(model.add_source("other", "altar", "red", traits, 0.75, 42)
		and model.apply(model.plan_transfer("other", "walker")).accepted
		and model.set_source_charge("other", 1.25), "roles, not owner names, limit transfers and charge")


func _test_offers() -> void:
	var model := GardenModel.new(ground)
	model.add_starter_root()
	model.add_owner("visitor")
	for i in PlantLifecycle.RECOVERY_STEPS:
		model.advance_step()
	var saved := GardenSnapshot.capture(model)
	for i in saved["sources"].size():
		var offer: Dictionary = saved["sources"][i]
		_check(not model.set_source_charge(offer.id, 0.01) and not model.add_plant("extra", offer.kind, traits, 0, 1, OPEN)
			and not model.add_source("extra", "visitor", offer.kind, traits, 0, 1), "offers stay neutral and unique")
		var values := {"id": "fake", "charge": 0.01, "traits": traits.to_array(),
			"variation_seed": offer.variation_seed ^ 1}
		for field in values:
			var bad := saved.duplicate(true)
			bad["sources"][i][field] = values[field]
			_check(GardenSnapshot.restore(bad, ground) == null, "reject altered recovery " + field)
		var duplicate := saved.duplicate(true)
		var extra := offer.duplicate(true)
		extra.id = "extra"
		extra.owner_id = "visitor"
		duplicate["sources"].append(extra)
		_check(GardenSnapshot.restore(duplicate, ground) == null, "no offer alongside another viable source")
	_check(GardenSnapshot.capture(model) == saved, "invalid changes leave both offers attached")
