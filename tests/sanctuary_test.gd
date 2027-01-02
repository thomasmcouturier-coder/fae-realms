extends "res://tests/pond_bank_input_test.gd"
## Real weighted meadow weaves, a living relay and the F5 clearing in disposable user data.

const SEED := GardenSanctuary.MATERIAL
const BASE := Vector2(370, 176)
const YARROW := BASE + Vector2(60, 100)
const THISTLE := BASE + Vector2(-60, 100)
const ROSE := BASE + Vector2(0, 65)
const CLEARING := preload("res://clearing.tscn")
var land := GardenGround.new(PondBank.BOUNDS, PackedVector2Array([
	Vector2(25, 480), Vector2(1100, 480), Vector2(1100, 600), Vector2(25, 600)]))
var cues: Array[StringName] = []


func _initialize() -> void:
	if preload("res://tests/isolated_profile.gd").ready(self):
		create_timer(50).timeout.connect(func(): push_error("FAIL: sanctuary timeout"); quit(1))
		_exercise.call_deferred()


func _exercise() -> void:
	_thresholds()
	_selection()
	_planting()
	_paws()
	_replay_timing()
	await _clearing()
	if failures.is_empty():
		print("Sanctuary tests passed.")
	quit(int(not failures.is_empty()))


func _weave(g: GardenModel, kind: String, point: Vector2, id: String) -> void:
	var zone := Botany.habitat(g._ground, g._circuit(), point)
	var facts := g.spawn_context(point)
	for n in 4096:
		if g._patches.weighted(zone, point, n, 0.25, facts, Vector2.INF, Botany.REVISION, g.discoveries()) == kind:
			_check(g.add_source(id, "nursery", "red", traits, 0.25, n), "prepare " + id)
			g._weave(g._sources[id], point)
			g._undergrowth[id].growth_steps = Botany.CARPET_STEPS
			_check(g.cluster_by_id(id).kind == kind, "committed meadow " + kind)
			return
	_check(false, "unreachable draw " + kind)


func _ivy(g: GardenModel, id: String, base: Vector2, charge := 0.5, variant := 0) -> void:
	_check(g.add_plant(id, "broadleaf", traits, charge, variant, base, true), "living host " + id)
	g._plants[id].vine_light = 0.75
	g._plants[id].vine_kind = Botany.climber(variant, false)
	g.discover(g._plants[id].vine_kind)


func _garden(yarrow := YARROW, thistle := THISTLE, charge := 0.5, terrain := land) -> GardenModel:
	var g := GardenModel.new(terrain)
	g.chronicle = GardenChronicle.new()
	g.add_owner("nursery")
	if yarrow.is_finite():
		_weave(g, "yarrow", yarrow, "y")
	if thistle.is_finite():
		_weave(g, "violet_thistle", thistle, "v")
	_ivy(g, "oak", BASE, charge)
	return g


func _copy(g: GardenModel) -> GardenModel:
	var json := GardenSnapshot.to_json(g)
	var copy := GardenSnapshot.restore(JSON.parse_string(json), g._ground)
	_check(copy != null and GardenSnapshot.to_json(copy) == json, "exact v2 round trip")
	return copy


func _remove(g: GardenModel, id: String) -> void:
	var plan := g.plan_compost(id)
	plan.confirmed = true
	_check(g.apply(plan).accepted, "remove " + id)


func _thresholds() -> void:
	for d in [140.0, 140.01]:
		for side in [-1, 1]:
			var edge := BASE + Vector2(d * side, 0)
			var g := _garden(edge if side > 0 else YARROW, edge if side < 0 else THISTLE)
			_check(g.advance_step() and (g.source_by_id(SEED) != null) == (d == 140.0), "inclusive reach " + str(d))
	for q in [0.49, 0.49999, 0.5]:
		var g := _garden(YARROW, THISTLE, q)
		_check(g.advance_step() and (g.source_by_id(SEED) != null) == (q >= 0.5), "committed relay " + str(q))
	var dark := _garden()
	_check(dark.advance_step(false) and dark.advance_step(true, true) and dark.source_by_id(SEED) == null, "inactive or night")
	dark._weather_tick = GardenModel.CYCLE_STEPS - GardenModel.DUSK_STEPS - 1
	_check(dark.advance_step() and dark.source_by_id(SEED) == null, "twilight")
	for g in [_garden(Vector2.INF), _garden(YARROW, Vector2.INF)]:
		g.discover("yarrow")
		g.discover("violet_thistle")
		_check(g.advance_step() and g.source_by_id(SEED) == null, "the Book cannot replace a patch")
	for vine in ["", "porcelain_vine", "honeysuckle"]:
		var g := _garden()
		g._plants.oak.vine_kind = vine
		_check(g.advance_step() and g.source_by_id(SEED) == null, "no real ivy " + vine)
	var missing := _garden()
	_remove(missing, "oak")
	_check(missing.advance_step() and missing.source_by_id(SEED) == null, "no host")
	for table in [Botany.WEIGHTS, Botany.MATRIX_WEIGHTS, Botany.REVISION_TWO_WEIGHTS, Botany.MIXED_WEIGHTS, Botany.SPECIES]:
		for zone in table:
			_check(Botany.ROSE not in table[zone], "rose stays out of every pool")


func _selection() -> void:
	var g := _garden()
	_ivy(g, "earlier_name", BASE + Vector2(0, 67), 0.5, 4)
	_check(g.advance_step() and g.sanctuary.tree_id == "oak" and g.sanctuary.stalk_slot == 0,
		"planting order then first living stalk")
	var old := g.plan_planting(SEED, ROSE)
	_remove(g, "oak")
	_check(g.sanctuary.tree_id.is_empty() and g.source_by_id(SEED) != null, "unbound seed survives host")
	g = _copy(g)
	g.advance_step()
	_check(g.sanctuary.tree_id == "earlier_name" and g.source_ids().count(SEED) == 1, "bind again after reopening")
	_check(not g.apply(old).accepted, "old intent cannot plant a different trio")
	var young := _garden()
	young._plants.oak.variation_seed = 4
	young._plants.oak.vine_light = 0.25
	young.advance_step()
	_check(young.sanctuary.stalk_slot == 1, "a right-hand shoot is a real selectable stalk")
	young._plants.oak.vine_light = 0.5
	young.advance_step()
	_check(young.apply(young.plan_planting(SEED, ROSE)).accepted and _copy(young).plant_by_id("oak").is_variegated(1)
		and not young.plant_by_id("oak").is_variegated(0), "a younger neighbour cannot steal the binding")
	var line := _garden(BASE + Vector2(120, 0), BASE - Vector2(120, 0))
	line.advance_step()
	_check(line.source_by_id(SEED) != null and not line.apply(line.plan_planting(SEED, BASE + Vector2(65, 0))).accepted,
		"collinear offer remains available")
	var room := _garden(BASE + Vector2(100, 0), BASE - Vector2(100, 0))
	_ivy(room, "second", BASE + Vector2(0, 90))
	room.advance_step()
	_check(room.sanctuary.tree_id == "second", "prefer a plantable triangle")
	var ties := GardenModel.new(land)
	ties.add_owner("nursery")
	_weave(ties, "yarrow", YARROW, "z")
	_weave(ties, "yarrow", BASE + Vector2(105, -25), "a")
	_weave(ties, "violet_thistle", THISTLE, "v")
	_ivy(ties, "oak", BASE)
	ties.advance_step()
	_check(ties.sanctuary.yarrow_id == "a", "stable patch ID before weave order")


func _planting() -> void:
	var g := _garden()
	_check(g.advance_step() and g.source_by_id(SEED).kind == GardenSanctuary.SEED, "guaranteed offer")
	var stale := GardenSnapshot.capture(g)
	stale.sanctuary.yarrow_id = "v"
	_check(GardenSnapshot.restore(stale, land) == null, "reject a mismatched living anchor")
	_check(not g.apply(g.plan_transfer(SEED, "nursery")).accepted and not g.set_source_charge(SEED, 0.5),
		"the physical offer cannot be detached or charged")
	g._plants.oak.charge = 0.0
	g.advance_step(true, true)
	g = _copy(g)
	_check(g.source_ids().count(SEED) == 1 and not g.knows("kiara") and g.harmony.chords.is_empty()
		and not g.plant_by_id("oak").is_variegated(0), "no early reveal or shadow loss")
	var before := GardenSnapshot.to_json(g)
	for spot in [BASE, BASE + Vector2(0, 18), YARROW, THISTLE, (YARROW + THISTLE) / 2,
			(BASE + YARROW) / 2, (BASE + THISTLE) / 2, BASE + Vector2(90, 92), Vector2.INF]:
		var attempt := g.plan_planting(SEED, spot)
		_check(not g.preview(attempt).accepted and not g.apply(attempt).accepted
			and GardenSnapshot.to_json(g) == before, "unspent on edge, blocked or outside")
	var wet := GardenGround.new(PondBank.BOUNDS, PackedVector2Array([ROSE + Vector2(-5, -5),
		ROSE + Vector2(5, -5), ROSE + Vector2(5, 5), ROSE + Vector2(-5, 5)]))
	var damp := _garden(YARROW, THISTLE, 0.5, wet)
	damp.advance_step()
	_check(damp.apply(damp.plan_planting(SEED, ROSE)).reason == &"water", "wet triangle interior")
	var plan := g.plan_planting(SEED, ROSE)
	_check(g.apply(plan).accepted and not g.apply(plan).accepted, "one transaction despite repeat")
	_check(g.cluster_by_id(SEED).kind == Botany.ROSE and g.source_by_id(SEED) == null
		and BotanicalBlueprint.lookup(Botany.ROSE).flower_count == 1 and g.sanctuary.resident_id == &"kiara",
		"single rose, spent source, one kitten")
	_check(g.plant_by_id("oak").is_variegated(0) and not g.plant_by_id("oak").is_variegated(1)
		and g.harmony.chords.keys() == [&"kiara"] and g.harmony.chords.is_read_only(), "one stalk and warm chord")
	_check(g.chronicle.entries.count("kiara") == 1 and g.chronicle.take_moments().size() == 1, "one encounter")
	g = _copy(g)
	_check(g.chronicle.take_moments().is_empty() and g.advance_step() and g.harmony.chords.size() == 1
		and g.source_by_id(SEED) == null, "no replay or second offer")
	for key in ["tree_id", "thistle_id", "resident_id", "stalk_slot", "flower_count", "is_variegated"]:
		var bad := GardenSnapshot.capture(g)
		bad.sanctuary[key] = 3 if key in ["flower_count", "stalk_slot"] else "lost"
		_check(GardenSnapshot.restore(bad, land) == null, "reject corrupt " + key)
	_check(g.apply(g.plan_transplant("oak", Vector2(580, 160))).accepted and _copy(g).sanctuary.resting,
		"historical planting survives later host movement")
	_remove(g, "oak")
	g = _copy(g)
	_check(not g.sanctuary.resting and g.sanctuary.tree_id.is_empty() and g.knows("kiara")
		and g.harmony.chords.is_empty() and g.cluster_by_id(SEED) != null, "retreat preserves rose and encounter")


func _replay_timing() -> void:
	var reference := ""
	for fps in [30, 60, 120, 0]:
		var g := _garden()
		var clock := GardenClock.new(g)
		if fps == 0:
			clock.advance(4.0)
			while clock.has_backlog():
				clock.advance(0.0)
		else:
			for frame in 4 * fps:
				clock.advance(1.0 / fps)
		g = _copy(g)
		_check(g.apply(g.plan_planting(SEED, ROSE)).accepted, "plant after clock replay")
		for i in 12:
			g.advance_step()
		var saved := GardenSnapshot.to_json(_copy(g))
		if reference.is_empty():
			reference = saved
		_check(saved == reference, "sanctuary continuity at " + str(fps))


func _paws() -> void:
	# Sample each painted plate as well as the mapping used to draw it.
	var art := FaunaView.ART.get_image()
	for p: Vector2i in [Vector2i(339, 324), Vector2i(384, 321), Vector2i(447, 336), Vector2i(198, 399)]:
		var pigment := art.get_pixelv(p)
		_check(pigment.a > 0.95 and pigment.r > 0.78 and pigment.g > 0.70 and pigment.b > 0.46
			and pigment.r > pigment.g and pigment.g > pigment.b, "pale straw markings in both poses")
	for limb in FaunaView.PAWS:
		var color := FaunaView.marking(limb)
		_check(color == (FaunaView.STRAW if limb == &"left_front" else
			(FaunaView.DOT if limb == &"right_back" else Color.TRANSPARENT)), "anatomical marking " + limb)
		for phase in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE]:
			_check(FaunaView.paw(limb, -1, phase.x, phase.y) == FaunaView.paw(limb, 1, phase.x, phase.y) * Vector2(-1, 1),
				"mirror the same paw through curl, crouch and leap")


func _open_world() -> GardenClearing:
	var world := CLEARING.instantiate() as GardenClearing
	world.audio_cue.connect(func(e: AudioCueEvent): cues.append(e.cue))
	root.add_child(world)
	world.set_process(false)
	return world


func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://playtest/sanctuary-test/" + name + ".png")


func _clearing() -> void:
	var bank := _bank()
	var garden := _garden(YARROW, THISTLE, 0.5, bank.ground)
	bank.free()
	_check(garden.add_plant("shore", "red", traits, 0.8, 22, SHORE)
		and garden.add_source("pearl", "shore", "dew", traits, 0, 7), "real dew pearl for the pond check")
	garden.advance_step()
	_check(GardenSaveV2.new().write(garden), "save physical offer")
	var world := _open_world()
	var at := world.flora.source_anchor(SEED)
	_check(at.is_finite() and world.flora.view_for(SEED).texture == BotanicalAtlas.tile("white_rose_seed"), "slot 53")
	_click(at)
	_move(ROSE)
	world._present()
	_check(world._feedback.triangle == world.model.sanctuary.triangle(world.model)
		and world.interaction.preview.accepted, "glimmer and live planting preview")
	await _capture("triangle")
	_escape()
	_check(world.interaction.selected_id.is_empty() and world.model.source_by_id(SEED) != null, "cancel keeps the seed")
	_click(at)
	_click(BASE + Vector2(74, 65))
	_check(world.interaction.selected_id == SEED, "outside click holds seed")
	_click(ROSE)
	_check(cues == [&"kiara"] and world.guide._entries.count("kiara") == 1, "single cue and pressed portrait")
	var tree := world.flora.view_for("oak") as BroadleafView
	_check(tree.ivy_stalks == {0: BotanicalAtlas.tile(Botany.IVY), 1: BotanicalAtlas.tile("climbing_ivy")}
		and world.flora.view_for(SEED).roots.size() == 1, "slot 49 on one stalk and slot 48 on one root")
	_move(world.fauna.position)
	_check(world.interaction.observation == "Kiara\nPurring softly in the warm sunbeam", "hover card")
	var before := GardenSnapshot.to_json(world.model)
	world._visual_time = 1.9
	world._present()
	_check(world.water.kiara.leap > 0.9 and world.fauna.visible and before == GardenSnapshot.to_json(world.model)
		and world.model.source_by_id("pearl").owner_id == "shore",
		"starlight chase has no simulation effect")
	var spirit := world.water.kiara
	_check(spirit.show_behind_parent and spirit.get_parent() == world.water.get_node("Reflection")
		and spirit._spirit.material is ShaderMaterial and not spirit._spirit.flip_h,
		"one translucent silhouette beneath the surface ripples")
	await _capture("sunbeam")
	world._visual_time = 5.3
	world._present()
	_check(spirit.facing == -1 and spirit._spirit.flip_h and world.fauna.facing == 1, "only the pond turns to chase the next star")
	_click(BOOK)
	world.guide._turn_page(1)
	await _capture("book")
	_check(world._save_garden(), "save after encounter")
	world.free()
	world = _open_world()
	_check(cues == [&"kiara"] and world.fauna.visible and world.water.kiara.visible
		and GardenSnapshot.to_json(world.model) == before, "F5 restores without another cue")
	_remove(world.model, "oak")
	_check(world.fauna.visible and not world.water.kiara.visible, "gentle retreat starts")
	world._visual_time += 2
	world._present()
	_check(not world.fauna.visible and world.model.knows("kiara"), "departed from bank, remembered in Book")
	world.free()
