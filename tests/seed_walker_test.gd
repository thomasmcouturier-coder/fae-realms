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
	_colonies()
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
	var counts := {Botany.MARSH: 8, Botany.SHADE: 12, Botany.NEEDLES: 6, Botany.MEADOW: 5}
	var seen := {}
	var patterns := {}
	for zone in counts:
		var local := {}
		for number in 1024:
			if local.size() == counts[zone]:
				break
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
			_check(patch.zone == zone and kind in Botany.WEIGHTS[zone] and kind not in Botany.MYTHICS
				and model.knows(kind) and (kind == Botany.CRANBERRY or Botany.reading(kind).contains(Botany.NOTES[zone])), "species " + kind)
			local[kind] = true
			if seen.has(kind):
				continue
			var blueprint := BotanicalBlueprint.lookup(kind)
			_check(blueprint != null and blueprint == BotanicalBlueprint.lookup(kind), "shared art " + kind)
			_check(blueprint.sprite != null and blueprint.sprite.atlas == BotanicalAtlas.SHEET
				and blueprint.sprite == BotanicalAtlas.tile(kind), "shared atlas binding " + kind)
			var pattern := str([blueprint.stem, blueprint.foliage, blueprint.crown, blueprint.leaf,
				blueprint.petal, blueprint.height, blueprint.spread, blueprint.count, blueprint.detail])
			_check(not patterns.has(pattern), "distinct anatomy and palette " + kind)
			patterns[pattern] = true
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
		_check(local.size() == counts[zone], "all local species " + zone)
	_check(seen.size() == 30 and patterns.size() == 30, "all ungated ground species")
	for retired in ["ivy", "ampelopsis", "unknown", Botany.CARPET] + Botany.SPECIES[Botany.VINES]:
		_check(not seen.has(retired) and BotanicalBlueprint.lookup(retired) == null, "no ground fallback")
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
			and patch.matrix_kind in Botany.MATRIX and not model.knows(patch.matrix_kind)
			and GardenSnapshot.capture(copy) == GardenSnapshot.capture(model), "partial weave and tier")
		_copy(model)


func _carpet() -> void:
	var model := GardenModel.new(ground)
	model.add_plant("donor", "red", traits, 1, 0, DONOR)
	model.add_walker("visitor")
	var first := _finish(model, _visitor(model, 1))
	_check(model.add_source("seed-2", "donor", "red", traits, 0.25, 2), "reserve next ordinary place")
	_check(first.kind in Botany.WEIGHTS[Botany.MEADOW] and first.growth_steps == 0, "weave starts small")
	for step in 12:
		model.advance_step()
		_check(model.cluster_by_id(first.id).growth_steps == step + 1, "one carpet step per light step")
	model.advance_step(false)
	_check(model.cluster_by_id(first.id).growth_steps == 12, "no growth in darkness")
	var copy := _copy(model)
	for garden in [model, copy]:
		_check(garden.apply(garden.plan_transfer("seed-2", "visitor")).accepted, "second patch")
		_finish(garden, "seed-2")
	var accents := [first.position] if first.accent else []
	if model.cluster_by_id("seed-2").accent:
		accents.append(model.cluster_by_id("seed-2").position)
	var cover := 0
	for number in range(3, 38):
		var patch := _finish(model, _visitor(model, number))
		_finish(copy, _visitor(copy, number))
		if patch.accent:
			for prior: Vector2 in accents:
				_check(patch.position.distance_to(prior) >= 80, "colony spacing")
			accents.append(patch.position)
		else:
			cover += 1
	var bare := false
	for id in model.cluster_ids():
		var here := model.cluster_by_id(id)
		if here.kind == Botany.CARPET:
			bare = true
			_check(not here.accent and not model.knows(here.kind), "empty carpet has no generic sprig or discovery")
			continue
		for other_id in model.cluster_ids():
			var other := model.cluster_by_id(other_id)
			if other_id != id and other.kind == here.kind:
				_check(here.position.distance_to(other.position) >= 96, "exclude nearby duplicate species")
	_check(bare and _copy(model).cluster_ids() == model.cluster_ids(), "a saturated patch still takes the seed")
	var border := GardenModel.new(ground)
	var original := GardenModel.Cluster.new("first", "lavender", traits, 0.25, 1)
	original.position = DONOR
	original.accent = true
	border._record_cluster(original)
	_check(border._patches.choose(Botany.MEADOW, DONOR + Vector2(51,0), 1, 0.25) == "flower_grass"
		and border._patches.choose(Botany.MEADOW, DONOR + Vector2(109,0), 1, 0.25) == "flower_grass"
		and border._patches.choose(Botany.MEADOW, DONOR + Vector2(110,0), 1, 0.25) == "lavender"
		and border._patches.choose(Botany.MEADOW, DONOR + Vector2(0,-109), 1, 0.25) == "flower_grass",
		"exact spacing boundaries and deterministic alternative")
	_check(cover > 0 and accents.size() > 1 and model.cluster_by_id(first.id).growth_steps == 96
		and GardenSnapshot.capture(model) == GardenSnapshot.capture(copy), "carpet and accents replay after reload")


func _colonies() -> void:
	var sizes := {}
	for variation in 256:
		var center := Vector2(350, 337)
		var roots := Botany.rhizomes(variation, center, ground)
		_check(roots.size() in [2, 3, 4] and roots == Botany.rhizomes(variation, center, ground),
			"stable near-shore layout")
		sizes[roots.size()] = true
		for i in roots.size():
			var point := Vector2(roots[i].x, roots[i].y)
			_check(roots[i].z >= 0.65 and roots[i].z <= 1.10 and ground.refusal(center + point, 2).is_empty(),
				"scaled root stays dry")
			for j in i:
				var distance := point.distance_to(Vector2(roots[j].x, roots[j].y))
				_check(distance >= 18 and distance <= 34, "each pair has room")
	_check(sizes.size() == 3, "all colony sizes occur")
	var grid := Botany.GroundIndex.new()
	grid.add(Vector2(63, 63), "lavender", true)
	_check(grid.choose(Botany.MEADOW, Vector2(172, 63), 1, 0.25) == "flower_grass"
		and grid.choose(Botany.MEADOW, Vector2(173, 63), 1, 0.25) == "lavender",
		"two cells away and exact 110 px boundary")
	var old := GardenModel.new(ground)
	for i in 2:
		var patch := GardenModel.Cluster.new("old%d" % i, "lavender", traits, 0.25, 1)
		patch.position = DONOR + Vector2(100 * i, 0)
		patch.zone = Botany.MEADOW
		patch.accent = true
		old._record_cluster(patch)
	old.discover("lavender")
	var data := GardenSnapshot.capture(old)
	_check(GardenSnapshot.restore(data, ground) == null, "reject overlapping new colonies")
	for patch in data.undergrowth:
		patch.erase("colony")
		patch.accent = true
	var migrated := GardenSnapshot.restore(data, ground)
	_check(migrated != null and migrated.cluster_by_id("old0").accent and not migrated.cluster_by_id("old1").accent
		and _copy(migrated).knows("lavender"), "validate old spacing, then preserve material and discovery")


func _vines() -> void:
	# Even three bright neighbours of both kinds cannot age a tree in two minutes.
	var grove := GardenModel.new(ground)
	var base_point := Vector2(300, 170)
	_check(grove.add_plant("oak", "broadleaf", traits, 1, 0, base_point, true)
		and grove.add_plant("a", "red", traits, 1, 0, base_point + Vector2.LEFT * 90)
		and grove.add_plant("b", "moonbell", traits, 1, 0, base_point + Vector2.RIGHT * 90)
		and grove.add_plant("c", "red", traits, 1, 0, base_point + Vector2.UP * 90), "well-fed oak")
	for minute in range(1, 14):
		for tick in 240:
			grove.advance_step()
		if minute in [2, 5, 8, 12, 13]:
			var stages := {2: 0, 5: 1, 8: 2, 12: 3, 13: 4}
			_check(grove.plant_by_id("oak").vine_steps == stages[minute], "fastest tree at minute %d" % minute)
	# Two flower links alone do not unlock the high-charge species.
	for bright in [false, true]:
		var pair := GardenModel.new(ground)
		var y := 160.0 if bright else 325.0
		var base := Vector2(350, y)
		pair.add_plant("tree", "broadleaf", traits, 0, 2, base + Vector2.UP * 54)
		pair.add_plant("west", "red", traits, 0, 3, base + Vector2.LEFT * 112)
		pair.add_plant("east", "moonbell", traits, 0, 4, base + Vector2.RIGHT * 112)
		for i in 24:
			pair.advance_step()
		_check(pair.plant_by_id("tree").vine_light == 0, "a sleeping tree never ages")
		pair.add_owner("holder")
		pair.add_source("drop", "holder", "dew", traits, 0, 8)
		_check(pair.apply(pair.plan_awakening("drop", "tree")).accepted, "awaken connected tree")
		for i in 820:
			pair.advance_step()
		var tree := pair.plant_by_id("tree")
		_check((tree.charge >= Botany.RICH_CHARGE) == bright and
			tree.vine_kind == ("nightshade" if bright else "honeysuckle"), "tier at emergence")
		var before := tree.vine_light
		_check(pair.apply(pair.plan_transplant("tree", Vector2(82, 52))).accepted, "disconnect")
		pair.advance_step()
		_check(pair.plant_by_id("tree").vine_light == before and
			_copy(pair).plant_by_id("tree").vine_kind == tree.vine_kind, "disconnect holds progress and identity")
	for mixed in [false, true]:
		var model := GardenModel.new(ground)
		model.add_plant("oak", "broadleaf", traits, 0, 0, TREE, true)
		for step in 12:
			model.advance_step()
		_check(model.plant_by_id("oak").vine_light == 0, "isolated tree stays young")
		model.add_plant("red", "red", traits, 1, 1, DONOR)
		model.add_plant("other", "moonbell" if mixed else "red", traits, 1, 2, TREE + Vector2.UP * 96)
		var pending := model.plan_compost("oak")
		pending.confirmed = true
		model.advance_step()
		var age := model.plant_by_id("oak").vine_light
		_check(age == (1.25 if mixed else 1.125) / Botany.AGE_STEPS and model.plant_by_id("oak").vine_steps == 0
			and model.discoveries().is_empty(), "gradual connected age, capped diversity bonus")
		model.advance_step(false)
		_check(model.plant_by_id("oak").vine_light == age, "darkness pauses connected age")
		var copy := _copy(model)
		for i in Botany.AGE_STEPS:
			model.advance_step()
			copy.advance_step()
			if i == 960:
				_check(model.plant_by_id("oak").vine_steps == 1 and model.knows("porcelain_vine")
					and model.preview(pending).reason == &"losses_changed", "first climber prompts review")
		_check(model.plant_by_id("oak").vine_steps == 4 and GardenSnapshot.capture(model) == GardenSnapshot.capture(copy),
			"four-stage cap and fractional tree age survive replay")
		var remove := model.plan_compost("oak")
		remove.confirmed = true
		_check(model.apply(remove).accepted and _copy(model).knows("porcelain_vine"),
			"climber history survives tree removal")
	for variant in [0, 2]:
		var single := GardenModel.new(ground)
		single.add_plant("oak", "broadleaf", traits, 1, variant, TREE, true)
		single.add_plant("donor", "red", traits, 1, 1, DONOR)
		for step in Botany.AGE_STEPS / Botany.VINE_STAGES:
			single.advance_step()
		_check(single.plant_by_id("oak").vine_kind == ("climbing_ivy" if variant == 0 else "honeysuckle"),
			"one bright flower cannot yield a rich climber")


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
	var age := model.plant_by_id("tree").vine_light
	_check(model.add_walker("visitor"), "repeat arrivals")
	for i in 7:
		_finish(model, _visitor(model, i))
	_check(model.plant_by_id("tree").vine_light > age and not model.knows("nightshade"),
		"connected age grows even at equilibrium, without qualifying for rich vines")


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
				_check(patch.position.distance_to(model.cluster_by_id(other).position) >= WalkerSettling.SEPARATION, "distinct fringe patch")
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
		plant.erase("vine_kind")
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
		plant.erase("vine_kind")
	saved.plants[1].vine_steps = 6
	saved.discoveries.append("honeysuckle")
	saved.undergrowth.clear()
	for i in 2:
		var patch: Dictionary = GardenSnapshot.capture(model).undergrowth[0]
		patch.erase("discovery_count")
		patch.erase("matrix_kind")
		patch.erase("revision")
		patch.erase("context")
		patch.erase("growth_steps")
		patch.erase("colony")
		patch.id = "old-%d" % i
		patch.position = [300, 150 + 24 * i]
		patch.variation_seed = i + 2
		patch.kind = Botany.species(Botany.SHADE, i + 2)
		if patch.kind not in saved.discoveries:
			saved.discoveries.append(patch.kind)
		saved.undergrowth.append(patch)
	var older := GardenSnapshot.restore(saved, ground)
	_check(older != null and older.plant_by_id("tree").vine_steps == 4
		and older.cluster_by_id("old-0").growth_steps == 96
		and older.cluster_by_id("old-0").accent and not older.cluster_by_id("old-1").accent
		and _copy(older).knows("astilbe"), "preserve 10B history and space accents")
	var wrong_vine := GardenSnapshot.capture(older)
	wrong_vine.plants[1].vine_kind = "climbing_ivy"
	wrong_vine.discoveries.append("climbing_ivy")
	_check(GardenSnapshot.restore(wrong_vine, ground) == null, "climber must match the tree variation")
	# A formerly detached 10C vine retains its material and charge but never paints a scrap.
	saved = GardenSnapshot.capture(model)
	saved.undergrowth[0].erase("colony")
	saved.undergrowth[0].erase("discovery_count")
	saved.undergrowth[0].erase("matrix_kind")
	saved.undergrowth[0].erase("revision")
	saved.undergrowth[0].erase("context")
	saved.undergrowth[0].kind = "ampelopsis"
	saved.discoveries = ["ampelopsis"]
	for plant in saved.plants:
		plant.erase("vine_kind")
	var migrated := GardenSnapshot.restore(saved, ground)
	_check(migrated != null and migrated.cluster_by_id(id).kind == "wood_sorrel"
		and _copy(migrated).cluster_by_id(id).charge == 0.25, "migrate 10C scraps to real ground flora")
	for pair in [["kind", "red"], ["id", "tree"], ["charge", 0.06], ["growth_steps", 97], ["zone", "vines"],
			["variation_seed", 4], ["colony", not model.cluster_by_id(id).accent], ["position", [300, 320]]]:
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
