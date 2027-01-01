extends SceneTree
## Drive the scene adapter synchronously. Routed input has its own suite.

const BANK: PackedScene = preload("res://pond_bank.tscn")
const SHORE := Vector2(526, 292)
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_starters()
	_test_presentation()
	_test_context()
	_test_tree_poses()
	_test_cluster_context()
	_test_attachments()
	_test_walk()
	_test_corner()
	_test_contacts()
	_test_isolated_dew()
	_test_dew_motion()
	_test_isolation()
	_test_pause()
	_test_lifecycle()
	if failures.is_empty():
		print("Pond bank tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _bank(offset := Vector2.ZERO) -> PondBank:
	var bank := BANK.instantiate() as PondBank
	bank.position = offset
	root.add_child(bank)
	return bank


func _test_starters() -> void:
	var bank := _bank()
	var garden := bank.model
	_check_geometry(bank)
	_check(bank.water is BankWater and bank.flora.view_for("flower") is FlowerView
		and bank.flora.view_for("tree") is BroadleafView, "illustrated water and both planted views")
	_check(bank.flora.view_for("seed") is Sprite2D and bank.flora.view_for("sapling") is Sprite2D,
		"both physical starters visible")
	_check(bank.interaction is BankInteraction and bank.guide is FieldGuide
		and bank.interaction.get_rect() == PondBank.BOUNDS, "local input covers the illustrated bank")
	_check(not bank.is_physics_processing() and not "inventory" in bank and not "fairy" in bank
		and not bank.has_method("_save_garden") and not bank.has_method("_open_garden"),
		"no live clearing services")
	_check(garden.owner_ids() == [GardenModel.STARTER_ROOT, "flower", "tree"], "only three owners")
	_check(garden.plant_ids() == ["flower", "tree"] and garden.source_ids() == ["seed", "sapling"],
		"no second red or extra material")
	_check(GardenSnapshot.capture(garden)["recovery"] == {"red": 0, "broadleaf": 0},
		"both starter lineages registered")
	_check(garden.discoveries().is_empty(), "no initial discoveries")
	_check(garden.plant_by_id("flower").position == Vector2(500, 222)
		and garden.plant_by_id("tree").position == Vector2(392, 290), "northwestern starters")
	for pair in [["flower", "red", "seed"], ["tree", "broadleaf", "sapling"]]:
		var plant := garden.plant_by_id(pair[0])
		var source := garden.source_by_id(pair[2])
		_check(plant.kind == pair[1] and plant.lifecycle.is_mature(), "established " + pair[1])
		_check(plant.lifecycle.ordinary_source_id == source.id and source.owner_id == plant.id
			and source.kind == plant.kind, "attached ordinary " + pair[2])
		for material in [plant, source]:
			_check(material.charge == 0.0 and material.traits.to_array() == [0.0, 0.0, 0.0, 0.0], "neutral material")
	for spot in [SHORE, Vector2(526, 266), Vector2(526, 299), Vector2(1139, 635)]:
		_check(garden.preview(garden.plan_planting("seed", spot)).accepted, "valid garden ground")
	for spot in [Vector2(526, 300), Vector2(526, 306), Vector2(608, 362)]:
		_check(garden.preview(garden.plan_planting("seed", spot)).reason == &"water", "water footprint")
	for spot in [Vector2(1141, 600), Vector2(100, 637)]:
		_check(garden.preview(garden.plan_planting("seed", spot)).reason == &"outside_bounds", "fixed bounds")
	var before := GardenSnapshot.capture(garden)
	for i in 20:
		bank._process(1.0)
	before.weather.tick = 80
	before["plants"][0]["charge"] = 1.0
	_check(GardenSnapshot.capture(garden) == before, "only the flower charges, occupied places earn no credit")
	bank.free()


# Loading the packed data belongs only in this consistency test. Never instantiate v1.
func _check_geometry(bank: PondBank) -> void:
	var live: SceneState = load("res://tests/legacy/clearing_v1.tscn").get_state()
	var pond := _properties(live, "Pond")
	var shape := _properties(live, "Pond/WaterShape")
	var store := _properties(live, "SeedStore")
	var water: Polygon2D = bank.get_node("Water")
	var polygon: PackedVector2Array = shape["polygon"]
	var expected := _transform(pond) * _transform(shape) * polygon
	_check(water.transform * water.polygon == expected, "all water vertices agree in garden space")
	var edge := expected.duplicate()
	edge.append(expected[0])
	var reeds := bank.get_node("Reeds")
	var path: Curve2D = reeds.get_node("Canvas/Paint")._shore
	var rim := PackedVector2Array()
	for i in path.point_count:
		rim.append(path.get_point_position(i))
	_check(bank.get_node("Ground/Canvas/Paint")._shore == edge and rim == edge,
		"peat, moss and sedges use the same closed shoreline in garden space")
	var shelf := water.get_node("Shallows") as Sprite2D
	var canvas := shelf.get_node("Canvas") as SubViewport
	for vertex in polygon:
		_check(Rect2(Vector2.ZERO, canvas.size).has_point(vertex + water._shallows.position),
			"the static shelf covers the water mask")
	_check(water.clip_children == CanvasItem.CLIP_CHILDREN_AND_DRAW
		and water.get_node("Shallows").get_index() < water.get_node("Reflection").get_index()
		and water.get_index() < reeds.get_index() and reeds.get_index() < bank.flora.get_index(),
		"water clips the shelf under reflections and leaves reeds behind clickable plants")
	_check(PondBank.STARTER_SITE == store["position"], "starter root occupies the old store site")


func _properties(scene: SceneState, path: String) -> Dictionary:
	for i in scene.get_node_count():
		if str(scene.get_node_path(i)).trim_prefix("./") == path:
			var properties := {}
			for j in scene.get_node_property_count(i):
				properties[scene.get_node_property_name(i, j)] = scene.get_node_property_value(i, j)
			return properties
	_check(false, "missing live node " + path)
	return {}


func _transform(properties: Dictionary) -> Transform2D:
	return Transform2D(properties.get("rotation", 0.0), properties.get("scale", Vector2.ONE),
		properties.get("skew", 0.0), properties.get("position", Vector2.ZERO))


func _test_presentation() -> void:
	var bank := _bank()
	var garden := bank.model
	var tree := bank.flora.view_for("tree") as BroadleafView
	var flower := bank.flora.view_for("flower") as FlowerView
	var before := GardenSnapshot.capture(garden)
	var plan := garden.plan_planting("seed", SHORE)
	for frame in 12:
		bank.flora.present(frame * 0.4, 0.5)
		bank.water.present(frame * 0.4)
	_check(GardenSnapshot.capture(garden) == before and garden.preview(plan).accepted,
		"presentation preserves all material data and ownership tokens")
	_check(tree.position == PondBank.BROADLEAF and tree.facing.x > 0 and tree.facing.y > 0
		and tree.projection().anchor == bank.ground.nearest_water(tree.position)
		and garden.shore_contact("tree") == Vector2.INF, "tree reflection is independent of grounding")
	bank._process(0.375)
	_check(is_equal_approx(flower.shown_charge, 0.5 / 32), "halfway between two committed charges")
	bank._process(2.5)
	_check(bank.clock.has_backlog() and flower.shown_charge == garden.plant_by_id("flower").charge,
		"snap to latest commitment with backlog")
	bank._process(0)
	_check(flower.shown_charge == garden.plant_by_id("flower").charge, "no rewind after batch drain")
	_check(bank.flora.view_for("flower") == flower and bank.flora.view_for("tree") == tree,
		"same view instances across steps")
	var pose := tree.projection()
	_check(garden.apply(garden.plan_planting("sapling", Vector2(310, 290))).accepted, "plant nearby tree")
	var cached := tree._pose
	for i in 8:
		bank._process(1)
	_check(is_same(cached, tree._pose), "growth and maturity reuse the structural pose")
	_check(tree.projection().lean != pose.lean and tree.position == PondBank.BROADLEAF
		and garden.plant_by_id("tree").position == tree.position and garden.preview(plan).accepted,
		"new neighbour changes pose without moving roots or cancelling planting")
	bank.free()


func _test_context() -> void:
	var origin := Vector2(200, 280)
	var far := Vector2(500, 280)
	var left := origin + Vector2.LEFT * 64
	var right := origin + Vector2.RIGHT * 64
	var roots: Dictionary[int, Vector2] = {2: right, 1: left}
	var reversed: Dictionary[int, Vector2] = {1: left, 2: right}
	var young := BroadleafContext.posture(origin, 3, 33, far, 100, roots)
	_check(young.is_read_only() and young == BroadleafContext.posture(origin, 3, 33, far, 100, reversed)
		and young.branch_lean > 0 and young.scale_factor == 0.72, "nearest elder tie uses order, not iteration")
	var elder := BroadleafContext.posture(origin, 0, 33, far, 100, roots)
	_check(elder.scale_factor == 1.0 and roots == reversed, "an elder stays full size and inputs stay detached")
	var other := BroadleafContext.posture(origin, 0, 55, far, 100, roots)
	_check(other.crown_offset != elder.crown_offset and other.vine_lengths != elder.vine_lengths
		and other.branch_bias != elder.branch_bias, "variation changes the mature silhouette")
	roots.erase(1)
	roots[2] = origin + Vector2.RIGHT * 140
	var edge := BroadleafContext.posture(origin, 3, 33, far, 100, roots)
	_check(edge.scale_factor == 0.88 and edge.branch_lean < 0, "outer neighbour leans away from its elder")
	roots[2] += Vector2.RIGHT
	var dry := BroadleafContext.posture(origin, 3, 33, origin + Vector2.RIGHT * 55, 100, roots)
	var shore := BroadleafContext.posture(origin, 3, 33, origin + Vector2.RIGHT * 38, 100, roots)
	_check(dry.scale_factor == 1.0 and dry.water_opening == 0 and shore.water_opening > 0
		and shore.root_spread > dry.root_spread and shore.branch_lean < dry.branch_lean,
		"neighbour and water thresholds are independent")
	var water := origin + Vector2.UP * 38
	var first := BroadleafContext.posture(origin, 3, 94, water, 0, roots)
	var second := BroadleafContext.posture(origin, 3, 1099, water, 0, roots)
	_check(first.low == 1 and second.low == 1 and first.flip_h != second.flip_h
		and first.crown_size != second.crown_size and first.crown_offset != second.crown_offset
		and first.bough_span != second.bough_span and first.bough_offset != second.bough_offset,
		"both foliage clusters vary even on the lowest shoreline trees")


func _test_tree_poses() -> void:
	var bank := _bank()
	var garden := bank.model
	var traits := garden.plant_by_id("tree").traits
	# Identical seeds isolate the effect of age, neighbours and water.
	_check(garden.add_plant("elder", "broadleaf", traits, 0, 33, Vector2(130, 325))
		and garden.add_plant("young", "broadleaf", traits, 0, 33, Vector2(205, 325))
		and garden.add_plant("south", "broadleaf", traits, 0, 33, Vector2(608, 460))
		and garden.add_plant("east", "broadleaf", traits, 0, 33, Vector2(903, 421)),
		"grove and sightline fixture")
	bank._process(0.25)
	var elder := bank.flora.view_for("elder") as BroadleafView
	var young := bank.flora.view_for("young") as BroadleafView
	var south := bank.flora.view_for("south") as BroadleafView
	var east := bank.flora.view_for("east") as BroadleafView
	_check(young.projection().width < elder.projection().width and young.projection().lean > 0
		and elder.projection().lean < 0, "younger neighbour is smaller and crowns reach into open space")
	_check(south._pose.root_spread > elder._pose.root_spread and south.hit_at(Vector2.ZERO)
		and not south.hit_at(Vector2(0, -150)) and east.hit_at(Vector2(0, -150)),
		"wider low roots keep water open, side trees retain height and matching crown hits")
	var poses := bank.flora.projections()
	var before := GardenSnapshot.capture(garden)
	var restored := GardenSnapshot.restore(before, bank.ground)
	var plants: Array[GardenModel.Plant] = []
	for id in restored.plant_ids():
		plants.append(restored.plant_by_id(id))
	var second := _bank()
	second.flora.sync(plants, [], bank.ground, PondBank.STARTER_SITE, true)
	second.flora.present(3.4, 0)
	_check(second.flora.projections() == poses and GardenSnapshot.capture(garden) == before
		and (second.flora.view_for("young") as BroadleafView)._pose == young._pose
		and (second.flora.view_for("south") as BroadleafView)._pose == south._pose,
		"restored order and seeds reproduce the same poses independently of cosmetic time")
	var moved := second.flora.view_for("young") as BroadleafView
	var cached := moved._pose
	plants.reverse()
	second.flora.sync(plants, [], bank.ground, PondBank.STARTER_SITE, true)
	_check(is_same(cached, moved._pose), "reordered publication keeps the pose")
	var isolated := restored.plant_by_id("young")
	isolated.position = Vector2(235, 325)
	second.flora.sync([restored.plant_by_id("elder"), isolated], [], bank.ground, PondBank.STARTER_SITE, true)
	_check(moved._pose.scale_factor > cached.scale_factor, "moved tree gets room to grow")
	second.flora.sync([isolated], [], bank.ground, PondBank.STARTER_SITE, true)
	_check(moved._pose.scale_factor == 1.0, "removing the elder releases the younger tree")
	second.free()
	bank.free()


func _test_cluster_context() -> void:
	var bank := _bank()
	var g := bank.model
	var traits := TraitVector.new(0, 0, 0, 0)
	var center := Vector2(606, 200)
	for row in [["sun", center, "lavender"], ["edge", Vector2(1024, 202), "lavender"],
			["bare", Vector2(720, 180), ""], ["turf", Vector2(785, 180), "clover_turf"],
			["grass", Vector2(710, 235), "feather_reed_grass"], ["crowded", Vector2(742, 235), "feather_reed_grass"]]:
		var focal: bool = row[2] == "lavender"
		var patch := GardenModel.Cluster.new(row[0], "lavender" if focal else Botany.CARPET, traits, 0.25, 7)
		patch.position = row[1]
		patch.zone = Botany.MEADOW
		patch.matrix_kind = row[2]
		patch.accent = focal
		patch.growth_steps = 96
		g._record_cluster(patch)
	bank._sync(true)
	for id in ["bare", "turf", "crowded"]:
		var view := bank.flora.view_for(id) as UndergrowthView
		_check(view.get_child_count() == 0 and not view.visible and view.hit_at(Vector2.ZERO)
			and bank.carpet._patches.has(id), "inspectable wash without a dash or shadow " + id)
	var grass := bank.flora.view_for("grass") as UndergrowthView
	var forms := {}
	for seed in 16:
		forms[BotanicalAtlas.low_cover("feather_reed_grass", Botany.MEADOW, seed, 0)] = true
	_check(grass.visible and grass.roots.size() >= 2 and forms.size() >= 3, "sparse grasses have several forms")
	var sun := bank.flora.view_for("sun") as UndergrowthView
	var edge := bank.flora.view_for("edge") as UndergrowthView
	var pose := sun.context
	var stem := sun._shoots[0]
	var scale_before := stem.scale
	_check(edge.context.tint.r < pose.tint.r and edge.context.tint.b > edge.context.tint.r
		and edge.context.light < 0 and edge._shoots[0].self_modulate == ClusterContext.SHADE,
		"right margin is cooler and leans toward the opening")
	_check(pose.shoot(0).x > pose.shoot(15).x and pose.shoot(-15).y < 0 and pose.shoot(15).y > 0
		and absf(pose.shoot(-15).y) <= deg_to_rad(8), "tall centre and bounded outward lean")
	for i in 4:
		bank._process(0.25)
	bank.flora.focus("sun", "")
	bank._sync(true)
	_check(sun.context == pose and stem.scale == scale_before, "wind, charge, hover and growth reuse layout")
	_check(g.apply(g.plan_planting("sapling", center + Vector2.DOWN * 52)).accepted, "place a shading tree")
	var shaded := sun.context
	_check(shaded != pose and shaded.tint.r < pose.tint.r and stem.position == Vector2(sun.roots[0].x, sun.roots[0].y),
		"tree placement cools established shoots in place")
	var remove := g.plan_compost("sapling")
	remove.confirmed = true
	_check(g.apply(remove).accepted and sun.context != shaded and sun.context.tint == pose.tint
		and stem.scale == scale_before, "removal restores the original light and height without drift")
	var restored := sun.context
	g.add_owner("nursery")
	g.add_source("next", "nursery", "red", traits, 0.25, 44)
	g._weave(g._sources.next, center + Vector2.RIGHT * 100)
	bank._sync(true)
	_check(sun.context != restored and sun.context.shelter_right > restored.shelter_right
		and sun.context.shoot(15).x > restored.shoot(15).x and sun.context.width(15) < restored.width(15)
		and absf(sun.context.shoot(15).y) < absf(restored.shoot(15).y),
		"100 px neighbour makes the facing shoots taller, narrower and more upright")
	var fungi := GardenModel.Cluster.new("caps", "toadstools", traits, 0.25, 9)
	fungi.position = Vector2(920, 260)
	fungi.zone = Botany.NEEDLES
	fungi.accent = true
	g._record_cluster(fungi)
	bank._sync(true)
	var caps := bank.flora.view_for("caps") as UndergrowthView
	for mushroom in caps._shoots:
		_check(mushroom.get_instance_shader_parameter(&"wind_response") == 0.0
			and mushroom.use_parent_material and mushroom.texture.atlas == BotanicalAtlas.SHEET,
			"mushrooms stay anchored in the same grass batch")
	_check(caps._stamps[0].get_instance_shader_parameter(&"wind_response") != 0.0,
		"grass retains wind beside the mushrooms")
	bank.free()


func _test_attachments() -> void:
	var bank := _bank()
	var garden := bank.model
	var seed: WeakRef = weakref(bank.flora.view_for("seed"))
	_check(garden.add_walker("visitor") and garden.apply(garden.plan_transfer("seed", "visitor")).accepted,
		"walker takes the starter seed")
	var mobile := bank.flora.view_for("seed") as Sprite2D
	_check(seed.get_ref() == null and mobile != null and mobile.get_parent().get_parent() == bank.flora
		and bank.flora.source_anchor("seed") == PondBank.RED
		and garden.plant_by_id("flower").lifecycle.ordinary_source_id == "seed",
		"departed seed has no duplicate attached sprite")
	_check(garden.apply(garden.plan_transfer("seed", "flower")).accepted
		and not is_instance_valid(mobile) and bank.flora.view_for("flower").is_ancestor_of(bank.flora.view_for("seed")),
		"return restores only the attachment immediately")
	_check(garden.apply(garden.plan_planting("seed", SHORE)).accepted
		and bank.flora.view_for("seed") is FlowerView and bank.flora.view_for("seed").position == SHORE,
		"same ID switches from seed to rooted sprout without waiting for a tick")
	for i in 20:
		bank._process(1)
	var bud := bank.flora.view_for("grown/0")
	var bead := bank.flora.view_for("grown/2")
	var child := bank.flora.view_for("grown/3")
	_check(bead is Sprite2D and child is Sprite2D and bead.global_position.distance_to(child.global_position) > 20,
		"dew and renewed seed occupy distinct places")
	_check(garden.add_owner("offstage") and garden.apply(garden.plan_transfer("grown/2", "offstage")).accepted
		and bank.flora.view_for("grown/2") == null and bank.flora.view_for("grown/3") == child
		and bud is Sprite2D and bank.flora.view_for("grown/0") == bud,
		"removing the bead preserves the bud and ordinary seed")
	var recovery := GardenModel.new(bank.ground)
	recovery.add_starter_root()
	for i in PlantLifecycle.RECOVERY_STEPS:
		recovery.advance_step()
	bank.flora.sync([], [recovery.source_by_id("grown/0"), recovery.source_by_id("grown/1")],
		bank.ground, PondBank.STARTER_SITE, true)
	bank.flora.present(0, 0)
	_check(bank.flora.source_anchor("grown/0").x < PondBank.STARTER_SITE.x
		and bank.flora.source_anchor("grown/1").x > PondBank.STARTER_SITE.x,
		"two independent recovery offers on the starter root")
	bank.free()


func _test_walk() -> void:
	var bank := _bank(Vector2(21, 36))
	var garden := bank.model
	var flora := bank.flora
	garden.apply(garden.plan_planting("seed", SHORE))
	for i in 10:
		bank._process(2)
	var id := garden.plant_by_id("seed").lifecycle.ordinary_source_id
	var pod := flora.view_for(id)
	bank._process(0.25)
	var owner := garden.source_by_id(id).owner_id
	var first := garden.walker_by_id(owner)
	var face := flora.view_for(id) as Sprite2D
	_check(first != null and not is_instance_valid(pod) and face != null
		and is_equal_approx(face.get_rect().size.x * face.global_scale.x, 15.4)
		and flora.source_anchor(id) == first.position, "automatic departure unfolds a 15.4 px walking seed at the same root")
	var walker := face.get_parent() as FloraRenderer.WalkerView
	_check(walker.get_parent() == flora and walker.z_index == 0 and not walker.y_sort_enabled,
		"walker sorts as one independent root")
	flora.focus(id, "")
	_check(flora.view_for("seed").self_modulate.a < 1 and flora.source_anchor(id) == first.position,
		"the foreground stem reveals a focused walker without moving its hit")
	bank._process(0.25)
	_check(flora.view_for("seed").self_modulate.a == 1, "the bloom recovers when focus leaves")
	var second := garden.walker_by_id(owner)
	var before := GardenSnapshot.capture(garden)
	var start := face.rotation
	for i in 4:
		var point := first.position.lerp(second.position, i * 0.25)
		_check(point.is_equal_approx(flora.source_anchor(id)) and walker.position == flora.source_anchor(id),
			"root and hit follow the same substep in local space")
		if i < 3:
			bank._process(0.0625)
	var pose := face.transform
	flora.present(990, 0.75)
	_check(start != face.rotation and face.transform == pose and GardenSnapshot.capture(garden) == before,
		"distance drives the gait independently of time and without model writes")
	var restored := GardenSnapshot.restore(before, bank.ground)
	var motion: Dictionary[String, WalkerState] = {owner: restored.walker_by_id(owner)}
	flora.sync([], [restored.source_by_id(id)], bank.ground, PondBank.STARTER_SITE, true,
		PondBank.BOUNDS, {}, motion)
	flora.present(0, 0)
	_check(flora.source_anchor(id) == second.position, "restore drops the fractional pose even with the same ID")
	bank._sync(true)
	bank._process(2.25)
	var latest := garden.walker_by_id(owner).position
	_check(bank.clock.has_backlog() and flora.source_anchor(id) == latest, "backlog snaps to last commit")
	bank._process(0)
	_check(not bank.clock.has_backlog() and flora.source_anchor(id).distance_to(PondBank.RED)
		< latest.distance_to(PondBank.RED), "draining the final step cannot rewind a walker")
	bank._process(0.3125)
	_check(flora.source_anchor(id) == PondBank.RED and garden.source_by_id(id).charge == 0,
		"arrival has no early charge")
	bank._process(0.375)
	var receipt := garden.source_by_id(id).charge
	_check(receipt > 0 and is_equal_approx(walker.shown_charge, receipt / 2) and face.rotation == 0,
		"legs rest and the first real receipt interpolates")
	bank.free()


func _test_corner() -> void:
	var bank := _bank()
	for i in 4:
		bank._process(2)
	var garden := bank.model
	var traits := garden.plant_by_id("flower").traits
	_check(garden.add_plant("shore", "red", traits, 0, 2, SHORE)
		and garden.add_source("child", "shore", "red", traits, 0, 3)
		and garden.add_plant("trunk", "broadleaf", traits, 0, 4, Vector2(488, 266)), "detour fixture")
	for i in 8:
		bank._process(0.25)
	var corner := Vector2(540, 252)
	bank._process((SHORE.distance_to(corner) - 42.0) / 24.0)
	_check(bank.flora.source_anchor("child").is_equal_approx(corner),
		"interpolation spends the first part of a step reaching the actual bend")
	bank._process(0.125)
	_check(bank.flora.source_anchor("child").is_equal_approx(corner.move_toward(PondBank.RED, 3)),
		"distance after the bend belongs to the next segment")
	bank.free()


func _test_contacts() -> void:
	var bank := _bank(Vector2(150, 45))
	var garden := bank.model
	var traits := garden.plant_by_id("flower").traits
	_check(garden.add_plant("north", "red", traits, 1, 5, SHORE)
		and garden.add_plant("south", "red", traits, 1, 22, Vector2(612, 446))
		and garden.add_plant("bell", "moonbell", traits, 1, 33, Vector2(620, 280)), "opposite shore fixture")
	# Publish the established plants before sampling between two adjacent frames.
	bank._sync(true)
	bank._process(0.375)
	var points := garden.shore_contacts()
	_check(points.size() == 3 and bank.water._nights == {"north": points["north"], "south": points["south"]}
		and bank.water._crescent.is_empty()
		and not garden.has_viable_lineage("dew") and garden.source_ids() == ["seed", "sapling"],
		"only mature red contacts find night and an existing bell prevents a bud")
	for id in points:
		var flower := bank.flora.view_for(id) as FlowerView
		_check(flower.position + flower.contact == points[id] and points[id] == garden.shore_contact(id),
			"runner and pond use the circuit position even in a translated bank")
		var progress := garden.plant_by_id(id).condensation / CircuitSolver.DEW_THRESHOLD
		_check(progress > 0 and is_equal_approx(flower.shown_dew, progress * 0.5),
			"halves interpolate the actual discharge on either species")
	points.clear()
	_check(garden.shore_contacts().size() == 3, "publication leaves cached contacts private")
	var before := GardenSnapshot.capture(garden)
	bank.flora.present(700, 0.5)
	bank.water.present(700, SHORE)
	_check(GardenSnapshot.capture(garden) == before and not bank.flora.visible_kinds().has("dew"),
		"visual time cannot finish a bead or register a partial target")
	bank.free()


func _test_isolated_dew() -> void:
	var bank := _bank()
	var garden := bank.model
	var far := Vector2(700, 303)
	_check(garden.apply(garden.plan_planting("seed", far)).accepted, "root far from the starter")
	for i in 10:
		bank._process(2)
	bank._process(0.75)
	_check(garden.thread_segments().is_empty() and garden.shore_contact("seed").is_finite()
		and garden.has_viable_lineage("moonbell") and not garden.has_viable_lineage("dew"),
		"an unlinked red has a bud but no dew at 20.75 seconds")
	bank._process(0.25)
	_check(garden.has_viable_lineage("dew") and bank.flora.visible_kinds().has("dew"),
		"isolated dew reaches the leaf at 21 seconds")
	bank.free()


func _test_dew_motion() -> void:
	var bank := _bank()
	bank.model.apply(bank.model.plan_planting("seed", SHORE))
	var flower := bank.flora.view_for("seed") as FlowerView
	for i in 11:
		bank._process(1)
	var start := flower.shown_dew
	bank._process(0.25)
	var finish := bank.model.plant_by_id("seed").condensation / CircuitSolver.DEW_THRESHOLD
	_check(finish > start and is_equal_approx(flower.shown_dew, start), "no jump at a single tick")
	for frame in range(1, 4):
		bank._process(0.0625)
		_check(is_equal_approx(flower.shown_dew, lerpf(start, finish, frame / 4.0)),
			"dew interpolates between committed values each display frame")
	_check(flower.dew_position(0) == flower.contact and flower.dew_position(0.25) == Vector2.ZERO
		and flower.dew_position(0.85).is_equal_approx(flower.attachment("dew")), "contact, stem and leaf")
	for frame in 36:
		bank._process(0.0625)
		if flower.shown_dew > 0:
			_check(flower._drop.visible and flower._drop.position == flower.dew_position(flower.shown_dew)
				and not bank.model.has_viable_lineage("dew"), "only the cosmetic drop creeps up the stem")
	_check(not flower._drop.visible and flower.shown_dew == 0 and bank.model.has_viable_lineage("dew")
		and bank.flora.view_for("grown/2").material == FlowerView.pearl, "one clean handoff to the night pearl")
	bank.free()


func _test_isolation() -> void:
	var first := _bank(Vector2(400, 100))
	var second := _bank()
	_check(first.ground != second.ground and first.model != second.model and first.clock != second.clock,
		"independent collaborators")
	_check(first.flora != second.flora and first.flora.view_for("tree") != second.flora.view_for("tree")
		and first.water.material != second.water.material, "independent views and shader parameters")
	for path in ["Ground", "Water/Shallows", "Reeds"]:
		var layer := first.get_node(path) as Sprite2D
		var canvas := layer.get_node("Canvas") as SubViewport
		_check(layer.texture != second.get_node(path).texture and canvas.gui_disable_input
			and canvas.render_target_update_mode == SubViewport.UPDATE_ONCE,
			"each bank paints its own static, noninteractive " + path)
	_check(first.flora.source_anchor("seed") == second.flora.source_anchor("seed")
		and first.flora.projections() == second.flora.projections(), "offset leaves local artwork unchanged")
	var initial := GardenSnapshot.capture(second.model)
	_check(GardenSnapshot.capture(first.model) == initial, "same IDs and variation despite scene offset")
	var plan := first.model.plan_planting("seed", SHORE)
	_check(not second.model.apply(plan).accepted, "matching IDs do not share ownership tokens")
	_check(first.model.apply(plan).accepted, "garden coordinates ignore the scene offset")
	first._process(0.2)
	second._process(0.1)
	for i in 12:
		first._process(1)
	_check(first.model.source_by_id("grown/1") != null and GardenSnapshot.capture(second.model) == initial
		and first.water._nights.size() == 1 and second.water._nights.is_empty(),
		"planting and renewal advance only the first garden")
	_check(first.clock.pending_seconds() > 0.19 and second.clock.pending_seconds() == 0.1,
		"each scene retains its own remainder")
	var refs := [weakref(first), weakref(first.model), weakref(first.clock), weakref(first.ground),
		weakref(first.flora), weakref(first.flora.view_for("tree")), weakref(first.water.material),
		weakref(first.interaction), weakref(first.guide)]
	first.free()
	for ref in refs:
		_check(ref.get_ref() == null, "freeing the bank releases its collaborators")
	_check(second.model.apply(second.model.plan_planting("seed", SHORE)).accepted, "other bank stays usable")
	second._process(0.15)
	_check(second.model.plant_by_id("seed").lifecycle.growth_steps == 1, "other bank completes its own step")
	second.free()


func _test_pause() -> void:
	var bank := _bank()
	_check(bank.is_processing() and bank.can_process(), "Godot schedules idle updates")
	bank.model.apply(bank.model.plan_planting("seed", SHORE))
	bank._process(0.2)
	paused = true
	_check(not bank.can_process(), "the tree suspends the frame adapter")
	paused = false
	_check(bank.can_process() and bank.clock.pending_seconds() == 0.2, "resume with the saved fraction")
	bank._process(0.05)
	_check(bank.model.plant_by_id("seed").lifecycle.growth_steps == 1, "only active seconds count")
	bank.free()


func _test_lifecycle() -> void:
	var bank := _bank()
	var garden := bank.model
	_check(garden.apply(garden.plan_planting("seed", SHORE)).accepted, "plant the starter seed")
	for i in 7:
		bank._process(1)
	bank._process(0.99)
	_check(garden.plant_by_id("seed").lifecycle.growth_steps == 31 and bank.water._nights.is_empty()
		and not garden.has_viable_lineage("moonbell"), "no reflection or bud just before 8 seconds")
	var data: Variant = JSON.parse_string(GardenSnapshot.to_json(garden))
	var restored := GardenSnapshot.restore(data, bank.ground)
	_check(restored != null and GardenSnapshot.capture(restored) == GardenSnapshot.capture(garden),
		"committed partial growth and renewal survive JSON")
	bank._process(0.01)
	var bud := garden.source_by_id("grown/0")
	var flower := bank.flora.view_for("seed") as FlowerView
	_check(garden.plant_by_id("seed").lifecycle.is_mature() and bank.water._nights == {"seed": garden.shore_contact("seed")}
		and bank.water._crescent == "seed"
		and bud != null and bud.kind == "moonbell" and bud.owner_id == "seed" and flower.shown_dew == 0,
		"maturity, reflected night and violet bud coincide at 8 seconds")
	for i in 3:
		bank._process(1)
	bank._process(0.99)
	_check(garden.source_ids() == ["sapling", "grown/0"], "parent still renewing")
	bank._process(0.01)
	_check(garden.plant_by_id("flower").lifecycle.ordinary_source_id == "grown/1", "parent renews at 12 seconds")
	bank._process(1.49)
	_check(garden.source_ids() == ["sapling", "grown/0", "grown/1"] and flower.shown_dew > 0.9
		and not bank.flora.source_anchor("grown/2").is_finite(), "joining dew has no early target at step 53")
	bank._process(0.01)
	_check(flower.shown_dew == 0 and bank.flora.source_anchor("grown/2") == SHORE + flower.attachment("dew"),
		"the committed bead replaces both halves at the leaf")
	var bead := garden.source_by_id("grown/2")
	_check(bead != null and bead.kind == "dew" and bead.owner_id == "seed", "shore dew at 13.5 seconds")
	for i in 6:
		bank._process(1)
	bank._process(0.49)
	_check(garden.plant_by_id("seed").lifecycle.renewal_steps == 47, "new plant still renewing")
	bank._process(0.01)
	_check(garden.plant_by_id("seed").lifecycle.ordinary_source_id == "grown/3", "first offspring at 20 seconds")
	for i in 5:
		bank._process(1)
	_check(garden.source_by_id("grown/3").charge > 0, "history includes travel and charging")
	var expected := GardenSnapshot.capture(garden)
	bank.free()

	if restored != null:
		var clock := GardenClock.new(restored)
		_check(clock.pending_seconds() == 0, "reopen starts at the last completed step")
		for i in 69:
			clock.advance(GardenModel.STEP_SECONDS)
		_check(GardenSnapshot.capture(restored) == expected, "same outcome after reopening on step 31")
	for fps: int in [30, 60, 120]:
		var other := _bank()
		other.model.apply(other.model.plan_planting("seed", SHORE))
		for frame in 25 * fps:
			other._process(1.0 / fps)
		_check(GardenSnapshot.capture(other.model) == expected, "identical history at %d FPS" % fps)
		other.free()
	var hitched := _bank()
	hitched.model.apply(hitched.model.plan_planting("seed", SHORE))
	for delta in [0.125, 15.75, 0.025, 0.1, 1, 1, 1, 1, 0, 0, 0, 0]:
		hitched._process(delta)
	hitched._process(5)
	while hitched.clock.has_backlog():
		hitched._process(0)
	_check(GardenSnapshot.capture(hitched.model) == expected, "catch-up preserves order, IDs and variation")
	hitched.free()
