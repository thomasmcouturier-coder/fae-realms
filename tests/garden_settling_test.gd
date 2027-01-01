extends SceneTree
## One physical seed through arrival, rest, local competition and weaving.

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
	_test_canopy_distribution()
	_test_canopy_reservations()
	_test_meadow_spread()
	_test_root_motivation()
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
	_check(step.clusters.has("seed") and not step.motion.has("seed") and model.preview(plan).accepted
		and GardenSnapshot.capture(model) == before, "a proposed patch does not spend the seed")
	var events := []
	model.action_resolved.connect(func(result): events.append(result))
	model.advance_step()
	copy.advance_step()
	var patch := model.cluster_by_id("seed")
	_check(events.is_empty() and patch != null and patch.position == step.clusters["seed"]
		and patch.charge == 0.25 and patch.variation_seed == 13 and patch.kind in Botany.WEIGHTS[Botany.MARSH] and patch.spawn != null
		and patch.traits.to_array() == traits.to_array() and patch.zone == Botany.MARSH,
		"eighth light step weaves the actual seed without a player event")
	_check(model.source_by_id("seed") == null and not model.is_walker(owner)
		and model.plant_by_id("parent").lifecycle.ordinary_source_id.is_empty()
		and model.plant_by_id("parent").lifecycle.renewal_steps == 0
		and model.discoveries() == [patch.kind] and model.preview(plan).reason == &"source_unavailable",
		"one release, one discovery and no stale authority")
	var after := GardenSnapshot.capture(model)
	_check(GardenSnapshot.capture(copy) == after and after["next_material_id"] == before["next_material_id"]
		and after["next_planting_order"] == before["next_planting_order"] and _reopen(model) != null,
		"reloaded choice needs neither a planting order nor a new material ID")
	_advance(model, 47)
	_check(model.plant_by_id("seed") == null and model.cluster_ids() == ["seed"]
		and not model.shore_contact("seed").is_finite() and not model.add_owner("seed"),
		"terminal cluster reserves its ID but cannot grow, conduct or reproduce")
	_check(model.plant_by_id("parent").lifecycle.renewal_steps == 47, "no renewal credit during rest")
	_advance(model, 1)
	_check(not model.plant_by_id("parent").lifecycle.ordinary_source_id.is_empty(), "renew on step 48")


func _test_charging() -> void:
	var model := _garden(0.0)
	_advance(model, 20)
	var owner := model.source_by_id("seed").owner_id
	for i in 200:
		model.advance_step()
		if model.walker_by_id(owner).rest_steps == 1:
			break
	var charge := model.source_by_id("seed").charge
	_check(charge < 0.25 and WalkerState.matches_flower(charge, model.walker_by_id(owner).departure_potential),
		"natural light charges the visitor to within tolerance")
	_advance(model, 6)
	_check(model.source_by_id("seed").charge == charge, "rest draws nothing even when voltage rises")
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
		var spot := step.clusters["seed"]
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


func _test_canopy_distribution() -> void:
	var origin := Vector2(320, 200)
	var tree := origin + Vector2.LEFT * CircuitGraph.ROOT_REACH
	for pine in [false, true]:
		var conifers := PackedVector2Array()
		if pine:
			conifers.append(tree)
		var terrain := GardenGround.new(Rect2(0, 0, 640, 500), PackedVector2Array([
			Vector2(100, 400), Vector2(500, 400), Vector2(500, 470), Vector2(100, 470)
		]), conifers)
		var model := GardenModel.new(terrain)
		if not pine:
			_check(model.add_plant("oak", "broadleaf", traits, 1, 0, tree, true), "awake canopy")
		_check(model.add_plant("donor", "red", traits, 1, 0, origin)
			and model.add_walker("carrier"), "donor at the dry reach boundary")
		var bands := {}
		var focal := 0
		for i in 8:
			var id := "seed%d" % i
			_check(model.add_source(id, "donor", "red", traits, 0.25, i)
				and model.apply(model.plan_transfer(id, "carrier")).accepted, "repeat full visitor")
			_advance(model, 7)
			var before := GardenSnapshot.to_json(model)
			var preview := model.preview_walk(id)
			var spot := preview.target_position
			_check(preview.destination == WalkPreview.Destination.CANOPY
				and preview.reason.contains("pines" if pine else "Broadleaf")
				and GardenSnapshot.to_json(model) == before, "read canopy without reserving")
			var distance := origin.distance_to(spot)
			bands[maxi(0, ceili((distance - 48) / 24))] = true
			_check(distance <= 144 and spot.distance_to(tree) <= 160, "stay sheltered within reach")
			if i == 0:
				_check(distance <= 48, "modest travel cost keeps the first weave local")
			if i == 1:
				_check(distance > 48 and model.preview(model.plan_planting(id, origin + Vector2.DOWN * 36)).accepted,
					"skip available but crowded inner soil")
			var copy := GardenSnapshot.restore(JSON.parse_string(before), terrain)
			_check(copy != null and copy.preview_walk(id).target_position == spot, "same choice after reload")
			for step in 25:
				if model.source_by_id(id) == null:
					break
				_check(model.advance_step(), "walk to canopy")
			var patch := model.cluster_by_id(id)
			_check(patch != null and patch.position == spot and patch.zone == (Botany.NEEDLES if pine else Botany.SHADE),
				"commit the previewed patch")
			if patch.accent:
				focal += 1
			for prior in i:
				var other := model.cluster_by_id("seed%d" % prior)
				var gap := spot.distance_to(other.position)
				_check(gap >= 24, "physical separation")
				if patch.accent and other.accent:
					_check(gap >= 80 and (patch.kind != other.kind or gap >= 96), "focal and species separation")
					if Botany.scarce(patch.kind, patch.revision) and Botany.scarce(other.kind, other.revision):
						_check(gap >= 130, "scarce pair separation")
		_check(bands.size() >= 3 and focal >= 4, "spread colonies across at least three bands")


func _test_canopy_reservations() -> void:
	var index := Botany.GroundIndex.new()
	var local := DEST + Vector2.LEFT * 36
	var far := DEST + Vector2(-48, -72)
	var candidates := func(point: Vector2) -> bool: return point == local or point == far
	var pull := DEST + Vector2.LEFT * 120
	var earlier := local + Vector2(24, 12)
	var choose := func(reserved: PackedVector2Array) -> Vector2:
		return WalkerSettling.choose(DEST, 7, ground, CircuitGraph.new(), PackedFloat64Array(),
			candidates, pull, index, reserved)
	_check(choose.call(PackedVector2Array()) == local, "no competing claim")
	_check(choose.call(PackedVector2Array([earlier])) == far, "earlier seed reservation affects density")
	index.add(earlier, Botany.CARPET, false)
	_check(choose.call(PackedVector2Array()) == far, "low cover counts across hash cells")


func _test_meadow_spread() -> void:
	var index := Botany.GroundIndex.new()
	var local := DEST + Vector2.LEFT * 36
	var fringe := DEST + Vector2.LEFT * 72
	var candidates := func(point: Vector2) -> bool: return point == local or point == fringe
	var choose := func(reserved: PackedVector2Array) -> Vector2:
		return WalkerSettling.choose(DEST, 3, ground, CircuitGraph.new(), PackedFloat64Array(),
			candidates, Vector2.INF, index, reserved)
	index.add(DEST + Vector2(0, -36), Botany.CARPET, false)
	index.add(DEST + Vector2(0, 36), Botany.CARPET, false)
	_check(choose.call(PackedVector2Array()) == local, "sparse meadow stays close")
	var third := DEST + Vector2(24, 0)
	_check(choose.call(PackedVector2Array([third])) == fringe, "reservations spread simultaneous meadow arrivals")
	index.add(third, Botany.CARPET, false)
	_check(choose.call(PackedVector2Array()) == fringe, "prefer open fringe over saturated legal soil")


func _test_root_motivation() -> void:
	var pine := ORIGIN + Vector2.RIGHT * 160
	var terrain := GardenGround.new(ground.bounds(), ground._pond, PackedVector2Array([pine]))
	var g := GardenModel.new(terrain)
	_check(g.add_plant("donor", "red", traits, 1, 1, ORIGIN)
		and g.add_source("visitor", "donor", "red", traits, 0, 8), "isolated pine bed")
	var before := GardenSnapshot.to_json(g)
	_check(g.preview_walk("visitor").reason.contains("Gathering") and GardenSnapshot.to_json(g) == before,
		"pine pull works on flat light without a live relay")
	g.advance_step()
	var source := g.source_by_id("visitor")
	_check(g.is_walker(source.owner_id) and source.charge == 0
		and g.preview(g.plan_planting("visitor", OPEN)).accepted, "still plantable, no free tree charge")
	_advance(g, 48)
	_check(g.cluster_by_id("visitor") != null and g.cluster_by_id("visitor").zone == Botany.NEEDLES,
		"visitor charges and walks beneath the pine")
	g = GardenModel.new(terrain)
	g.add_plant("donor", "red", traits, 0.5, 1, ORIGIN)
	g.add_source("visitor", "donor", "red", traits, 0, 8)
	g.add_plant("bright", "red", traits, 1, 2, ORIGIN + Vector2.LEFT * 90)
	_check(g.preview_walk("visitor").target_id == "bright", "real rise outranks the opposing root pull")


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
	_check(model.cluster_by_id("seed").position == Vector2(36, 12)
		and GardenSnapshot.restore(GardenSnapshot.capture(model), strip) != null,
		"accept exactly touching flower footprints when no link is possible")
	_check(model.add_source("next", "red", "red", traits, 0.25, 12)
		and model.apply(model.plan_transfer("next", "visitor")).accepted, "return to a completely filled bank")
	_advance(model, 8)
	var young := model.cluster_by_id("next")
	_check(young != null and young.shared_root and young.host_id == "seed" and young.growth_steps == 0
		and model._patches.near(young.position, 24).size() == 1, "a young sprout uses the only root once")
	var saved := GardenSnapshot.capture(model)
	var restored := GardenSnapshot.restore(saved, strip)
	_check(restored != null and GardenSnapshot.capture(restored) == saved, "shared root replays")
	saved.undergrowth[-1].shared_root = "missing"
	_check(GardenSnapshot.restore(saved, strip) == null, "no forged enrichment over a missing host")


func _test_competition() -> void:
	var model := _garden()
	_check(model.add_plant("right", "red", traits, 0, 1, Vector2(400, 160))
		and model.add_source("another", "right", "red", traits, 0.25, 13), "second full walker")
	_advance(model, 27)
	var saved := GardenSnapshot.capture(model)
	saved["next_planting_order"] = GardenModel.MAX_COUNTER
	saved["next_material_id"] = GardenModel.MAX_COUNTER
	model = GardenSnapshot.restore(saved, ground)
	saved["sources"].reverse()
	var reversed := GardenSnapshot.restore(saved, ground)
	_check(model.advance_step() and reversed.advance_step()
		and GardenSnapshot.capture(model) == GardenSnapshot.capture(reversed),
		"simultaneous proposals ignore source order even with both counters exhausted")
	var a := model.cluster_by_id("another")
	var b := model.cluster_by_id("seed")
	_check(model.cluster_ids() == ["another", "seed"] and a.position.distance_to(b.position) >= 24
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
	_check(not model.walker_by_id("carrier").glowing() and model.walker_by_id("carrier").dormant_steps > 0,
		"closed soil tucks the arms even at full charge")
	_check(model._closed_sites.has("red"), "exhausted root records its unsuccessful search")
	var reopened := _reopen(model)
	_advance(model, 2)
	_advance(reopened, 2)
	_check(GardenSnapshot.capture(reopened) == GardenSnapshot.capture(model), "rebuilding the cached failure is exact")
	var move := model.plan_transplant(str(Vector2.RIGHT), Vector2(420, 70))
	_check(model.apply(move).accepted, "open one dry patch")
	model.advance_step(false)
	_check(model.source_by_id("seed") != null, "no retry in darkness")
	model.advance_step()
	_check(model.cluster_by_id("seed").position.x > center.x and model.is_walker("carrier")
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
	_check(model.apply(model.plan_transplant("parent", OPEN)).accepted, "both flowers outside recovery range")
	_advance(model, 12)
	_check(model.walker_by_id(owner).activity == WalkerState.Activity.STRANDED
		and model.source_by_id("seed").charge == 0.25 and _reopen(model) != null, "no settling while stranded")
	var remove_donor := model.plan_compost("donor")
	remove_donor.confirmed = true
	_check(model.apply(remove_donor).accepted
		and model.add_source("replacement", "parent", "moonbell", traits, 0, 22)
		and model.apply(model.plan_planting("replacement", DEST)).accepted, "replant under the visitor")
	_advance(model, PlantLifecycle.MATURITY_STEPS)
	_check(model.walker_by_id(owner).activity == WalkerState.Activity.STRANDED, "no visit to an immature sprout")
	var copy := _reopen(model)
	if copy != null:
		_advance(model, WalkerState.REST_STEPS)
		_check(model.walker_by_id(owner).site_id == "replacement" and model.walker_by_id(owner).rest_steps == 7,
			"replacement at the same spot starts a fresh rest after arrival")
		model.advance_step()
		_advance(copy, WalkerState.REST_STEPS + 1)
		_check(model.cluster_by_id("seed") != null and GardenSnapshot.capture(copy) == GardenSnapshot.capture(model),
			"recovered seed weaves exactly once on both sides of a reload")
	model = _garden()
	_advance(model, 27)
	var remove := model.plan_compost("parent")
	remove.confirmed = true
	_check(model.apply(remove).accepted and model.advance_step() and model.cluster_by_id("seed") != null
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
	saved["sources"][0]["charge"] = 0.06249999999999999
	_check(GardenSnapshot.restore(saved, ground) == null, "a seed below the minimum cannot bank rest")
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
		_check(GardenSnapshot.capture(model) == expected, "identical weaving at %d FPS" % fps)
	var hitched := _garden()
	var clock := GardenClock.new(hitched)
	clock.advance(7.5)
	for i in 3:
		clock.advance(0)
	_check(GardenSnapshot.capture(hitched) == expected, "catch-up preserves the complete rest window")
