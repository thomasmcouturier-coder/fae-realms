extends SceneTree
## Visit every botanical table through the same public seed handoff and light clock.

const DONOR := Vector2(350, 165)
const TREE := DONOR + Vector2.LEFT * 108
var pond := PackedVector2Array([Vector2(100, 350), Vector2(600, 350),
	Vector2(600, 450), Vector2(100, 450)])
var ground := GardenGround.new(Rect2(0, 0, 700, 500), pond)
var traits := TraitVector.new(0.5, 0.125, 0.75, 1.0)
var failures := 0


func _initialize() -> void:
	_species()
	_partial_visitors()
	_carpet()
	_vines()
	_awakening()
	_fringe()
	_validation()
	if failures == 0:
		print("Seed walker tests passed.")
	quit(int(failures > 0))


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + message)


func _visitor(model: GardenModel, number: int) -> String:
	var id := "seed-%d" % number
	_check(model.add_source(id, "donor", "red", traits, WalkerState.CAPACITY, number)
		and model.apply(model.plan_transfer(id, "visitor")).accepted, "release " + id)
	return id


func _finish(model: GardenModel, id: String) -> GardenModel.Cluster:
	for i in 36:
		if model.source_by_id(id) == null:
			break
		_check(model.advance_step(), "weave " + id)
	var cluster := model.cluster_by_id(id)
	_check(cluster != null, "finish " + id)
	return cluster


func _copy(model: GardenModel) -> GardenModel:
	var saved := GardenSnapshot.to_json(model)
	var copy := GardenSnapshot.restore(JSON.parse_string(saved), model._ground)
	_check(copy != null and GardenSnapshot.to_json(copy) == saved, "exact v2 JSON")
	return copy


func _species() -> void:
	var counts := {Botany.MARSH: 6, Botany.SHADE: 13, Botany.NEEDLES: 6, Botany.MEADOW: 4}
	var seen := {}
	for zone in counts:
		for number in counts[zone]:
			var terrain := ground
			if zone != Botany.MEADOW:
				terrain = GardenGround.new(ground.bounds(), pond, PackedVector2Array([DONOR, Vector2(350, 300)]))
			var model := GardenModel.new(terrain)
			var origin := Vector2(350, 300) if zone == Botany.MARSH else DONOR
			_check(model.add_plant("donor", "red", traits, 1, 0, origin)
				and model.add_walker("visitor"), "establish donor")
			if zone == Botany.SHADE:
				_check(model.add_plant("oak", "broadleaf", traits, 1, number, TREE, true), "shade")
			var id := _visitor(model, number)
			var patch := _finish(model, id)
			if patch == null:
				continue
			var kind := patch.kind
			_check(patch.zone == zone and kind == Botany.SPECIES[zone][number] and not seen.has(kind)
				and model.knows(kind) and Botany.reading(kind).contains(Botany.NOTES[zone]), "species " + kind)
			seen[kind] = true
			_check(model.plant_by_id(id) == null and model.source_by_id(id) == null
				and model.cluster_ids() == [id] and patch.charge == 0.25, "terminal " + kind)
			if zone == Botany.SHADE:
				_check(model.plant_by_id("oak").vine_steps == 0, "weaving alone gives no vine credit")
			patch.position = Vector2.ZERO
			patch.kind = "red"
			_check(model.cluster_by_id(id).kind == kind and model.cluster_by_id(id).position != Vector2.ZERO,
				"cluster reads are detached")
			_copy(model)
	_check(seen.size() == 29, "all ground species")
	var edges := GardenModel.new(ground)
	_check(edges.add_plant("tree", "broadleaf", traits, 1, 0, Vector2(320, 200), true), "boundary tree")
	_check(Botany.habitat(ground, edges._circuit(), Vector2(320, 325)) == Botany.MARSH
		and Botany.habitat(ground, edges._circuit(), Vector2(480, 200)) == Botany.SHADE
		and Botany.habitat(ground, edges._circuit(), Vector2(481, 200)) == Botany.MEADOW,
		"shore beats shade and dry shade includes exactly 160 px")


func _partial_visitors() -> void:
	_check(WalkerState.matches_flower(0.0625, 0.26) and not WalkerState.matches_flower(0.062499, 0.25)
		and not WalkerState.matches_flower(0.0625, 0.2601), "minimum and tolerance boundaries")
	for voltage: float in [0.375, 0.75, 0.875]:
		var model := GardenModel.new(ground)
		# In darkness an isolated site and its visitor share a fixed total.
		var total := voltage * 1.25
		var initial := minf(total, 1)
		model.add_plant("donor", "red", traits, initial, 0, DONOR)
		model.add_walker("visitor")
		var id := _visitor(model, 1)
		model.set_source_charge(id, total - initial)
		for step in 32:
			model.advance_step(false)
		var donor := model.plant_by_id("donor").charge
		var held := model.source_by_id(id).charge
		_check(absf(voltage - donor) < 0.01 and WalkerState.matches_flower(held, donor)
			and absf(total - donor - held) < 1e-12, "match a sub-capacity donor")
		for step in 7:
			model.advance_step()
		_check(model.walker_by_id("visitor").rest_steps == 7 and model.source_by_id(id).charge == held,
			"rest remains latched as sunlight raises flower voltage")
		var copy := _copy(model)
		model.advance_step()
		copy.advance_step()
		var patch := model.cluster_by_id(id)
		_check(patch != null and patch.charge == held and patch.accent == (voltage >= 0.75)
			and GardenSnapshot.capture(copy) == GardenSnapshot.capture(model), "partial weave and tier")
		_copy(model)


func _carpet() -> void:
	var model := GardenModel.new(ground)
	model.add_plant("donor", "red", traits, 1, 0, DONOR)
	model.add_walker("visitor")
	var first := _finish(model, _visitor(model, 1))
	_check(model.add_source("seed-2", "donor", "red", traits, 0.25, 2), "reserve next ordinary place")
	_check(first.accent and first.growth_steps == 0, "weave starts small")
	for step in 12:
		model.advance_step()
		_check(model.cluster_by_id(first.id).growth_steps == step + 1, "one carpet step per light step")
	model.advance_step(false)
	_check(model.cluster_by_id(first.id).growth_steps == 12, "no growth in darkness")
	var copy := _copy(model)
	for garden in [model, copy]:
		_check(garden.apply(garden.plan_transfer("seed-2", "visitor")).accepted, "second patch")
		_finish(garden, "seed-2")
	var accents := [first.position]
	if model.cluster_by_id("seed-2").accent:
		accents.append(model.cluster_by_id("seed-2").position)
	var cover := 0
	for number in range(3, 18):
		var patch := _finish(model, _visitor(model, number))
		_finish(copy, _visitor(copy, number))
		if patch.accent:
			for prior: Vector2 in accents:
				_check(patch.position.distance_to(prior) >= 52, "sparse accent spacing")
			accents.append(patch.position)
		else:
			cover += 1
	_check(cover > 0 and accents.size() > 1 and model.cluster_by_id(first.id).growth_steps == 96
		and GardenSnapshot.capture(model) == GardenSnapshot.capture(copy), "carpet and accents replay after reload")


func _vines() -> void:
	for mixed in [false, true]:
		var model := GardenModel.new(ground)
		model.add_plant("oak", "broadleaf", traits, 0, 0, TREE, true)
		model.add_plant("red", "red", traits, 1, 1, DONOR)
		model.add_plant("other", "moonbell" if mixed else "red", traits, 1, 2, TREE + Vector2.UP * 96)
		var pending := model.plan_compost("oak")
		pending.confirmed = true
		model.advance_step()
		_check(model.plant_by_id("oak").vine_steps == (2 if mixed else 1)
			and model.knows("porcelain_vine") and model.preview(pending).reason == &"losses_changed",
			"live traffic and diversity drive growth before any weave, prompting compost review")
		var copy := _copy(model)
		for i in 64:
			model.advance_step()
			copy.advance_step()
		_check(model.plant_by_id("oak").vine_steps <= 4 and GardenSnapshot.capture(model) == GardenSnapshot.capture(copy),
			"four-stage cap and fractional throughput survive replay")
		var remove := model.plan_compost("oak")
		remove.confirmed = true
		_check(model.apply(remove).accepted and _copy(model).knows("porcelain_vine"),
			"climber history survives tree removal")


func _awakening() -> void:
	var model := GardenModel.new(ground)
	_check(model.add_plant("donor", "red", traits, 1, 0, DONOR)
		and model.add_plant("tree", "broadleaf", traits, 1, 2, TREE)
		and model.add_source("dew", "donor", "dew", traits, 0, 0)
		and model.add_source("fresh", "donor", "red", traits, 0, 7), "sleeping tree and full flower")
	model.advance_step()
	_check(model.source_by_id("fresh").owner_id == "donor" and model.thread_segments(true).is_empty(),
		"sleeping tree cannot draw a seed")
	_check(model.apply(model.plan_awakening("dew", "tree")).accepted, "wake with a bead")
	model.advance_step()
	var owner := model.source_by_id("fresh").owner_id
	_check(model.is_walker(owner) and model.source_by_id("fresh").charge == 0, "pull gives no free charge")
	model.advance_step(false)
	_check(model.plant_by_id("donor").charge + model.source_by_id("fresh").charge == 1
		and model.plant_by_id("tree").charge == 1, "only donor pays")
	for i in 220:
		model.advance_step()
		var state := model.walker_by_id(owner)
		if state != null and state.activity == WalkerState.Activity.WEAVING:
			break
	var walker := model.walker_by_id(owner)
	_check(walker != null and walker.activity == WalkerState.Activity.WEAVING
		and walker.position.distance_to(TREE) < DONOR.distance_to(TREE)
		and walker.position.distance_to(DONOR) <= 6.001, "first visible step heads inland")
	if walker == null:
		return
	var copy := _copy(model)
	model.advance_step(false)
	copy.advance_step(false)
	_check(model.walker_by_id(owner).position == walker.position, "night pauses the weave")
	var patch := _finish(model, "fresh")
	_finish(copy, "fresh")
	_check(patch != null and patch.zone == Botany.SHADE
		and GardenSnapshot.capture(copy) == GardenSnapshot.capture(model), "shade trip resumes exactly")
	var stage := model.plant_by_id("tree").vine_steps
	_check(model.add_walker("visitor"), "repeat arrivals")
	for i in 7:
		_finish(model, _visitor(model, i))
	_check(model.plant_by_id("tree").vine_steps == stage, "idle saturated links cannot grow by patch count")
	_check(stage == 0 and not model.knows("nightshade"), "dark receipts do not advance a vine")


func _fringe() -> void:
	var model := GardenModel.new(ground)
	_check(model.add_plant("donor", "red", traits, 1, 0, DONOR) and model.add_walker("visitor"), "open meadow")
	for i in 24:
		var id := _visitor(model, i)
		for step in 8:
			model.advance_step()
		var visitor := model.walker_by_id("visitor")
		if visitor == null:
			continue
		_check(visitor.activity == WalkerState.Activity.WEAVING and visitor.weave_target.distance_to(DONOR) > 48
			and is_equal_approx(visitor.position.distance_to(DONOR), 6), "leave a full local patch on foot")
		var copy := _copy(model)
		var patch := _finish(model, id)
		_finish(copy, id)
		_check(patch != null and patch.position == visitor.weave_target and patch.position.distance_to(DONOR) <= 72
			and GardenSnapshot.capture(model) == GardenSnapshot.capture(copy), "first available outer band")
		for other in model.cluster_ids():
			if other != id:
				_check(patch.position.distance_to(model.cluster_by_id(other).position) >= 24, "distinct fringe patch")
		return
	_check(false, "could not reach the fringe")


func _validation() -> void:
	var model := GardenModel.new(ground)
	model.add_plant("donor", "red", traits, 1, 0, DONOR)
	model.add_plant("tree", "broadleaf", traits, 1, 3, TREE, true)
	model.add_walker("visitor")
	var saved := GardenSnapshot.capture(model)
	saved.erase("undergrowth")
	for plant in saved.plants:
		plant.erase("vine_steps")
		plant.erase("vine_light")
	_check(GardenSnapshot.restore(saved, ground) != null, "legacy v2")
	var id := _visitor(model, 1)
	for i in 8:
		model.advance_step()
	for pair in [["rest_steps", 7], ["weave_target", [35, 40]], ["weave_target", [310, 165]], ["position", [50, 50]]]:
		saved = GardenSnapshot.capture(model)
		saved.walkers[0][pair[0]] = pair[1]
		_check(GardenSnapshot.restore(saved, ground) == null, "bad weave " + pair[0])
	_finish(model, id)
	# A 10B bank can contain two close botanical accents and a six-stage vine.
	saved = GardenSnapshot.capture(model)
	for plant in saved.plants:
		plant.erase("vine_light")
	saved.plants[1].vine_steps = 6
	saved.discoveries.append("honeysuckle")
	saved.undergrowth.clear()
	for i in 2:
		var patch: Dictionary = GardenSnapshot.capture(model).undergrowth[0]
		patch.erase("growth_steps")
		patch.id = "old-%d" % i
		patch.position = [300, 150 + 24 * i]
		patch.variation_seed = i + 2
		patch.kind = Botany.species(Botany.SHADE, i + 2)
		saved.discoveries.append(patch.kind)
		saved.undergrowth.append(patch)
	var older := GardenSnapshot.restore(saved, ground)
	_check(older != null and older.plant_by_id("tree").vine_steps == 4
		and older.cluster_by_id("old-0").growth_steps == 96
		and older.cluster_by_id("old-0").accent and not older.cluster_by_id("old-1").accent
		and _copy(older).cluster_by_id("old-1").kind == "astilbe", "preserve 10B history and space accents")
	for pair in [["kind", "red"], ["id", "tree"], ["charge", 0.06], ["growth_steps", 97], ["zone", "vines"],
			["variation_seed", 4], ["position", [300, 320]]]:
		saved = GardenSnapshot.capture(model)
		saved.undergrowth[0][pair[0]] = pair[1]
		_check(GardenSnapshot.restore(saved, ground) == null, "bad patch " + pair[0])
	for key in model.discoveries():
		saved = GardenSnapshot.capture(model)
		saved.discoveries.erase(key)
		_check(GardenSnapshot.restore(saved, ground) == null, "missing discovery " + key)
	saved = GardenSnapshot.capture(model)
	saved.plants[1].vine_steps = 7
	_check(GardenSnapshot.restore(saved, ground) == null, "impossible vine progress")
