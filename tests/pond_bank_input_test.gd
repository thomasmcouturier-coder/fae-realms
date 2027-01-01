extends SceneTree
## Real Viewport dispatch in a stationary bank. Supply active time only when needed.

const BANK: PackedScene = preload("res://pond_bank.tscn")
const INLAND := Vector2(526, 266)
const SHORE := Vector2(526, 292)
const WET := Vector2(526, 306)
const MOVE := Vector2(820, 606)
const COMPOST := Vector2(940, 606)
const BOOK := Vector2(1072, 605)
const CONFIRM := Vector2(1000, 550)
const FOLD := Vector2(1117, 606)
const TAB := Vector2(1146, 606)
const Tool := BankInteraction.Tool

var failures: Array[String] = []
var traits := TraitVector.new(0.25, 0.5, 0.75, 1.0)


class EmptyBank extends PondBank:
	func _register_starters(garden: GardenModel) -> bool:
		return garden.add_starter_root()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_planting()
	_test_socket_renewal()
	_test_socket_targets()
	_test_husks()
	_test_shore_clearance()
	_test_ownership()
	_test_walk_preview()
	_test_canopy_preview()
	_test_walking_seed()
	_test_charging_seed()
	_test_stranded_seed()
	_test_displaced_seed()
	_test_displaced_pair()
	_test_sublimation()
	_test_sheltered_walkers()
	_test_settling()
	_test_crowded_seed()
	_test_clouds()
	_test_guide()
	_test_observation()
	_test_awaken()
	_test_direct_dew()
	_test_bank_journey()
	_test_transplant()
	_test_compost()
	_test_overlap()
	_test_depth()
	_test_edges()
	_test_recovery()
	_test_banks()
	_test_canvas()
	if failures.is_empty():
		print("Pond bank input tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error("FAIL: " + message)


func _bank(offset := Vector2.ZERO, empty := false) -> PondBank:
	var bank := BANK.instantiate() as PondBank
	if empty:
		bank.set_script(EmptyBank)
	bank.position = offset
	root.add_child(bank)
	bank.set_process(false)
	return bank


func _move(spot: Vector2, through := false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = spot
	event.global_position = spot
	event.shift_pressed = through
	root.push_input(event, true)


func _click(spot: Vector2, through := false, button := MOUSE_BUTTON_LEFT) -> void:
	_move(spot, through)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = spot
		event.global_position = spot
		event.button_index = button
		event.shift_pressed = through
		event.pressed = down
		root.push_input(event, true)


func _escape() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.pressed = down
		root.push_input(event, true)


func _test_planting() -> void:
	var bank := _bank()
	var garden := bank.model
	var input := bank.interaction
	var before := GardenSnapshot.capture(garden)
	var anchor := bank.flora.source_anchor("seed")
	var sprite := bank.flora.view_for("seed")
	var flower := bank.flora.view_for("flower") as FlowerView
	var graph := garden._circuit()
	_check(sprite.show_behind_parent and sprite.global_position.is_equal_approx(anchor),
		"the resting seed sits at the anchor behind the socket rim")
	var over_petals := anchor - Vector2(8, 11)
	_move(over_petals)
	_check(bank.flora.targets_at(over_petals).size() == 2 and input.hovered == "seed", "source wins over petals")
	for i in 36:
		bank.flora.present(i * 0.2, 0)
		var resting := flower.position + flower.socket_pose.origin
		input.present(i * 0.2)
		_check(bank.flora.source_anchor("seed") == resting, "lifting never moves the pick point")
		var lifted := resting + Vector2.UP * 3
		_check(input.hovered == "seed" and not sprite.show_behind_parent
			and bank.flora.to_local(sprite.global_position).is_equal_approx(lifted),
			"motion and visual lift retain the same physical source")
	_move(Vector2(600, 100))
	_check(input.hovered.is_empty(), "open ground does not attract hits")
	_click(bank.flora.source_anchor("seed"))
	_check(input.selected_id == "seed", "neutral click immediately begins red placement")
	var plan := input._plan
	_move(INLAND)
	_check(input.preview != null and input.preview.accepted and input.anticipated == Vector2.INF,
		"inland ghost has no shore shoot")
	_move(SHORE)
	_check(input.preview != null and input.preview.accepted and input.anticipated == bank.ground.nearest_water(SHORE),
		"shore ghost predicts the nearest bank")
	_check(garden.shore_contact("seed") == Vector2.INF and garden.thread_segments().is_empty()
		and garden._circuit() == graph, "prediction cannot create a live contact or dirty topology")
	for pair in [[WET, &"water"], [PondBank.RED, &"occupied"], [Vector2(6, 110), &"outside_bounds"]]:
		_move(pair[0])
		_check(input.preview != null and input.preview.reason == pair[1]
			and not input.anticipated.is_finite(), "model refusal shown for " + str(pair[1]))
		_click(pair[0])
		_check(input._plan == plan and input.selected_id == "seed", "refused click retains the original plan")
	_check(GardenSnapshot.capture(garden) == before, "hover, selection, previews and refusals are read-only")
	_move(Vector2(-20, -40))
	_check(input.preview == null and input.hovered.is_empty() and input._plan == plan, "outside hides ghost")
	_move(SHORE)
	_check(plan != null and input._plan == plan and plan.position == SHORE, "motion updates one command")
	garden.set_source_charge("seed", 0.1875)
	_click(SHORE)
	var plant := garden.plant_by_id("seed")
	_check(plant != null and plant.position == SHORE and plant.variation_seed == 44
		and plant.charge == 0.1875 and plant.planting_order == 2, "current charge and original identity at commit")
	_check(input.selected_id.is_empty() and input.notice.is_empty() and input.preview == null
		and input.tool == Tool.NEUTRAL, "own synchronous spend returns quietly to neutral")
	_check(garden.source_ids() == ["sapling"] and garden.plant_by_id("flower").lifecycle.ordinary_source_id == ""
		and garden.knows("red"), "one spend frees only the parent's ordinary place and records discovery")
	_check(not is_instance_valid(sprite) and bank.flora.view_for("seed") is FlowerView,
		"the same material is already a sprout")
	for i in 4:
		bank._process(2)
	var segments := garden.thread_segments()
	_check(segments == PackedVector2Array([PondBank.RED, SHORE]), "only committed mature link is drawn")
	segments.clear()
	_check(garden.thread_segments().size() == 2, "segment data detached from graph")
	bank.free()


func _test_socket_renewal() -> void:
	var bank := _bank()
	var flora := bank.flora
	var parent := flora.view_for("flower") as FlowerView
	var initial := parent.resting_offset("red")
	_click(flora.source_anchor("seed"))
	_click(SHORE)
	for i in 20:
		bank._process(1)
	var bud := bank.model.source_by_id("grown/0")
	_check(bud != null and bud.kind == "moonbell" and bud.owner_id == "seed",
		"shore red carries the first real violet bud")
	if bud == null:
		bank.free()
		return
	var child := flora.view_for("seed") as FlowerView
	var offset := child.resting_offset("red")
	_check(initial.x * offset.x < 0 and initial.y != offset.y,
		"the starter and its first offspring carry their pods on different sides and heights")
	_check(parent.resting_offset("red") == initial
		and flora.source_anchor("grown/1") == parent.position + parent.socket_pose.origin,
		"the renewed seed returns to the same socket")
	for kind in ["moonbell", "dew"]:
		_check(offset.x * child.resting_offset(kind).x < 0, "the left socket stays clear of " + kind)
	for id in ["grown/3", bud.id, "grown/2"]:
		var anchor := flora.source_anchor(id)
		_move(anchor)
		bank._process(0)
		_check(bank.interaction.hovered == id and flora.source_anchor(id) == anchor,
			"each left flower attachment has its own stable target " + id)
		_check(flora.view_for(id).global_position.is_equal_approx(anchor + Vector2.UP * 3),
			"only the face rises on hover " + id)
	_check(not bank.model.knows("moonbell") and not bank.model.knows("dew"),
		"formation and pointing leave discoveries alone")
	_move(flora.source_anchor(bud.id))
	_check(bank.interaction.observation.contains("Moonbell bud") and bank.interaction.selected_id.is_empty(),
		"hover names the side bud before selection")
	_escape()
	_click(flora.source_anchor(bud.id))
	var plan := bank.interaction._plan
	_click(WET)
	bank._process(0.5)
	_check(plan != null and bank.interaction._plan == plan and bank.interaction.selected_id == bud.id,
		"the bud retains its ownership token through a blocked placement and circuit steps")
	_click(Vector2(698, 255))
	var bell := bank.model.plant_by_id(bud.id)
	_check(bell != null and bell.kind == "moonbell" and bell.variation_seed == bud.variation_seed
		and flora.view_for(bud.id) is FlowerView and not flora.source_anchor(bud.id).is_finite()
		and bank.water._crescent.is_empty() and bank.water._nights.has("seed"),
		"plant the selected bud with its own identity and release the attachment")
	_check(flora.view_for("grown/2") is Sprite2D and flora.view_for("grown/3") is Sprite2D
		and bank.model.plant_by_id("seed").lifecycle.ordinary_source_id == "grown/3",
		"using the bud leaves both other sources in place")
	bank.free()


# Exercise real viewport events against the transform used to draw each socket.
func _test_socket_targets() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var flora := bank.flora
	var variations := [5, 22, 6, 3, 1, 44]
	for i in variations.size():
		var id := "flower" + str(i)
		_check(bank.model.add_plant(id, "red", traits, 0, variations[i], Vector2(280 + i * 115, 225))
			and bank.model.add_source(id + "/seed", id, "red", traits, 0, 11), "socket fixture " + id)
	bank._process(0.25)
	var poses := {}
	for i in variations.size():
		var id := "flower" + str(i)
		var flower := flora.view_for(id) as FlowerView
		var seed := id + "/seed"
		var face := flora.view_for(seed)
		poses[flower.resting_offset("red").abs()] = true
		var center := flower.position + flower.socket_pose.origin
		var hits := flora.targets_at(center)
		_check(hits.size() == 1 and hits[0].id == seed and hits[0].anchor == center
			and face.global_position.is_equal_approx(center), "face and hit share the drawn socket " + id)
		var outward := Vector2.RIGHT * signf(center.x - flower.position.x)
		_move(center + outward * 15.1)
		_check(bank.interaction.hovered != seed, "outside the socket hit radius " + id)
		_move(center + outward * 14.9)
		bank._process(0)
		_check(bank.interaction.hovered == seed and flora.source_anchor(seed) == center
			and face.global_position.is_equal_approx(center + Vector2.UP * 3), "lift from either side " + id)
		_click(center)
		_check(bank.interaction.selected_id == seed, "click the socket while lifted " + id)
		_escape()
	_check(poses.size() == 6, "each shoot has a distinct reach and height even without its side")
	bank.free()


func _test_husks() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var flora := bank.flora
	var positions := {}
	for i in FlowerView.HUSKS.size():
		var id := "bell" + str(i)
		_check(bank.model.add_plant(id, "moonbell", traits, 0, i, Vector2(202 + 120 * i, 230))
			and bank.model.add_source(id + "seed", id, "moonbell", traits, 0, 12)
			and bank.model.add_source(id + "dew", id, "dew", traits, 0, 17), "moonbell fixture")
	bank._process(0.25)
	for i in FlowerView.HUSKS.size():
		var id := "bell" + str(i)
		var bell := flora.view_for(id) as FlowerView
		positions[bell.resting_offset("moonbell")] = true
		var seed := id + "seed"
		var center := flora.source_anchor(seed)
		var outward := Vector2.RIGHT * signf(center.x - bell.position.x)
		_move(center + outward * 15.1)
		_check(bank.interaction.hovered != seed, "15.1 px misses moonbell variant " + id)
		_move(center + outward * 14.9)
		_check(bank.interaction.hovered == seed, "14.9 px hits moonbell variant " + id)
		for frame in 8:
			flora.present(frame * 0.5, 0)
			var at := bell.position + bell.socket_pose.origin
			_move(at)
			bank.interaction.present(frame * 0.5)
			_check(flora.source_anchor(seed) == at and bank.interaction.hovered == seed
				and flora.view_for(seed).global_position.is_equal_approx(at + Vector2.UP * 3)
				and at.distance_to(flora.source_anchor(id + "dew")) > 29, "husks follow sway and clear dew")
		_click(flora.source_anchor(seed))
		_check(bank.interaction.selected_id == seed, "select ordinary moonbell seed")
		_escape()
	_check(positions.size() == 6, "six distinct husks")
	for i in FlowerView.HUSKS.size():
		var id := "bell" + str(i)
		var bell := flora.view_for(id) as FlowerView
		var original := bell.position
		for corner in [Vector2(12, 12), Vector2(1139, 40), Vector2(12, 635), Vector2(1139, 635)]:
			_check(bank.model.apply(bank.model.plan_transplant(id, corner)).accepted, "edge move")
			for frame in 12:
				flora.present(frame * 0.4, 0)
				var center := flora.source_anchor(id + "seed")
				_check(center == bell.position + bell.socket_pose.origin and PondBank.BOUNDS.grow(-20).has_point(center)
					and center.distance_to(flora.source_anchor(id + "dew")) >= 29, "edge husk and dew clearance")
		bank.model.apply(bank.model.plan_transplant(id, original))
	var edge := Vector2(12, 12)
	bank.model.apply(bank.model.plan_transplant("bell1", edge))
	var flower := flora.view_for("bell1") as FlowerView
	var anchor := flora.source_anchor("bell1seed")
	_check(anchor == edge + flower.socket_pose.origin and anchor.x > edge.x
		and anchor.distance_to(flora.source_anchor("bell1dew")) > 29, "edge turns the whole husk inward")
	_click(anchor)
	_click(INLAND)
	_check(bank.model.plant_by_id("bell1seed") != null and not flora.source_anchor("bell1seed").is_finite(),
		"an empty husk loses its hit")
	for i in 6:
		bank._process(2)
	var next := bank.model.plant_by_id("bell1").lifecycle.ordinary_source_id
	_check(next != "bell1seed" and flora.source_anchor(next) == edge + flower.socket_pose.origin,
		"renewed seed rests in the same husk")
	bank.free()


func _test_shore_clearance() -> void:
	for form in FlowerView.FORMS.size():
		# Without a brighter neighbour the ordinary seed stays in its cup.
		var bank := _bank(Vector2.ZERO, true)
		var flora := bank.flora
		_check(bank.model.add_plant("shore", "red", traits, 0, form, SHORE), "shore form %d" % form)
		for i in 14:
			bank._process(1)
		var ids: Dictionary[String, String] = {}
		for id in bank.model.source_ids():
			var source := bank.model.source_by_id(id)
			if source.owner_id == "shore":
				ids[source.kind] = id
		_check(ids.has_all(["red", "moonbell", "dew"]), "three real attachments on form %d" % form)
		if not ids.has_all(["red", "moonbell", "dew"]):
			bank.free()
			continue
		for frame in 16:
			bank._process(0.25)
			var canvas := flora.get_global_transform_with_canvas()
			for pair in [["red", "moonbell"], ["red", "dew"], ["moonbell", "dew"]]:
				var a: String = pair[0]
				var b: String = pair[1]
				var left := canvas * flora.source_anchor(ids[a])
				var right := canvas * flora.source_anchor(ids[b])
				var radii: float = FloraRenderer.HIT_RADII[a] + FloraRenderer.HIT_RADII[b]
				_check(left.distance_to(right) > maxf(22.0, radii + 3.0),
					"clear screen targets including hover margin on form %d, %s and %s" % [form, a, b])
		var bud := flora.source_anchor(ids["moonbell"])
		var dew := flora.source_anchor(ids["dew"])
		_move(bud)
		_click(dew + dew.direction_to(bud) * 10.9)
		_check(bank.interaction.selected_id == ids["dew"] and bank.interaction.preview == null,
			"the edge of dew is safe even after hovering the bud on form %d" % form)
		var before := GardenSnapshot.capture(bank.model)
		_click(bud)
		_check(bank.interaction.selected_id == ids["moonbell"], "switch directly from dew to the bud")
		_click(dew)
		_check(bank.interaction.selected_id == ids["dew"] and GardenSnapshot.capture(bank.model) == before,
			"switch back to dew without planting on the leaf")
		bank.free()


func _test_ownership() -> void:
	var bank := _bank()
	var input := bank.interaction
	var model := bank.model
	var seed := bank.flora.source_anchor("seed")
	_click(seed)
	_click(seed)
	_check(input.selected_id.is_empty(), "same physical source cancels")
	_click(seed)
	_click(bank.flora.source_anchor("sapling"))
	_check(input.selected_id == "sapling", "explicit switch to a specific sapling")
	_move(Vector2(526, 275))
	_check(input.preview != null and input.preview.accepted and input.anticipated == Vector2.INF,
		"a valid broadleaf in the flower strip has no shoot")
	_escape()
	_check(input.selected_id.is_empty() and model.discoveries().is_empty(), "Escape cancels without discovery")
	_click(seed)
	_move(INLAND)
	var old := input._plan
	model.add_walker("walker")
	model.apply(model.plan_transfer("seed", "walker"))
	_check(input.selected_id.is_empty() and input.preview == null and not input.notice.is_empty(),
		"external transfer invalidates while parent remembers")
	_check("red" in bank.flora.visible_kinds() and bank.flora.targets_at(seed).is_empty()
		and bank.flora.source_anchor("seed") == PondBank.RED,
		"the departing seed stays in Plant but leaves no target in the pod")
	model.apply(model.plan_transfer("seed", "flower"))
	_move(SHORE)
	_click(SHORE)
	_check(model.preview(old).reason == &"source_unavailable" and model.source_by_id("seed") != null
		and input.selected_id.is_empty(), "return and motion cannot refresh the original token")
	_click(seed)
	_click(seed, true)
	_check(model.plant_by_id("seed") != null and model.plant_by_id("seed").position.is_equal_approx(seed),
		"deliberate ground targeting under the selected source")
	bank.free()


func _walk_bank() -> PondBank:
	var bank := _bank(Vector2.ZERO, true)
	var garden := bank.model
	_check(garden.add_plant("low", "red", traits, 0, 22, Vector2(650, 212))
		and garden.add_source("child", "low", "red", traits, 0, 77)
		and garden.add_plant("high", "red", traits, 1, 1, Vector2(750, 212)), "walking fixture")
	bank._sync(true)
	return bank


func _test_walk_preview() -> void:
	var bank := _walk_bank()
	var input := bank.interaction
	var feedback := bank._feedback
	var model := bank.model
	var before := GardenSnapshot.to_json(model)
	var point := bank.flora.source_anchor("child")
	_move(point)
	var preview := input.walk_preview
	_check(input.hovered == "child" and preview != null and preview.target_id == "high"
		and bank.guide._text.contains(preview.reason) and input.observation.contains("0% charge")
		and feedback._walk_path == PackedVector2Array([Vector2(650, 212), Vector2(750, 212)])
		and feedback._halo == BankFeedback.AMBER, "the ripe seed and card share one uphill route")
	bank._process(0)
	var buffer := feedback._particles.multimesh
	var capacity := buffer.instance_count
	var nodes := feedback.get_child_count()
	_check(feedback._destination.visible and feedback._destination.position == preview.target_position
		and buffer.visible_instance_count >= 12 and feedback._links[0].visible,
		"retained halo, thread and batched footsteps")
	var card := bank.guide._note.get_global_rect()
	_check(not card.has_point(preview.target_position + Vector2.UP * 42),
		"the card leaves the destination petals visible")
	for i in 6:
		_move(point + Vector2(i % 2, 0))
		bank._process(1.0 / 60)
	_check(feedback._particles.multimesh == buffer and buffer.instance_count == capacity
		and feedback.get_child_count() == nodes, "presentation reuses route nodes and instance storage")
	_check(input.walk_preview == preview and GardenSnapshot.to_json(model) == before,
		"pointer motion and presentation reuse the reading without a simulation tick")
	_move(MOVE)
	_check(input.walk_preview == null and feedback._walk_path.is_empty() and not bank.guide._note.visible,
		"entering a guide control clears the path, halo and card immediately")
	_check(not feedback._destination.visible and buffer.visible_instance_count == feedback._particles.route_start,
		"exit hides geometry and route instances before the next presentation")
	_move(point)
	_click(point)
	_check(input.selected_id == "child" and input.walk_preview == null and feedback._walk_path.is_empty(),
		"a planting plan suppresses the route")
	_escape()
	bank._process(0.25)
	_move(bank.flora.source_anchor("child"))
	preview = input.walk_preview
	bank._process(0.25)
	var walker := model.walker_by_id(model.source_by_id("child").owner_id)
	_check(input.hovered == "child" and input.walk_preview != preview
		and input.walk_preview.origin == walker.position and feedback._walk_path[0] == walker.position,
		"a stationary pointer receives the next committed route")
	input.leave()
	_check(input.walk_preview == null and feedback._walk_path.is_empty() and input.observation.is_empty(),
		"leaving the bank clears all walking feedback")
	bank.free()


func _test_canopy_preview() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var model := bank.model
	var input := bank.interaction
	var donor := Vector2(495, 192)
	_check(model.add_plant("donor", "red", traits, 1, 0, donor)
		and model.add_source("child", "donor", "red", traits, WalkerState.CAPACITY, 7)
		and model.add_plant("tree", "broadleaf", traits, 1, 1, Vector2(597, 156), true), "canopy fixture")
	bank._process(2.0)
	_move(bank.flora.source_anchor("child"), true)
	var preview := input.walk_preview
	_check(preview != null and preview.destination == WalkPreview.Destination.CANOPY
		and bank._feedback._halo == BankFeedback.MINT and bank.guide._text.contains("Broadleaf")
		and bank._feedback._walk_path == PackedVector2Array([donor, preview.target_position]),
		"mint marks the dry patch beneath the awake tree")
	bank._process(2.0)
	_check(model.cluster_by_id("child").position == preview.target_position
		and input.walk_preview == null and bank._feedback._walk_path.is_empty(),
		"weaving retires the route even when the patch keeps the source ID")
	bank.free()


func _test_walking_seed() -> void:
	var bank := _walk_bank()
	var model := bank.model
	var input := bank.interaction
	var flora := bank.flora
	_click(flora.source_anchor("child"))
	var attached := input._plan
	_move(SHORE)
	bank._process(0.25)
	_check(input.selected_id.is_empty() and input.preview == null and not input.notice.is_empty()
		and model.preview(attached).reason == &"source_unavailable", "automatic departure cancels the pod plan")
	bank._process(0.25)
	_move(Vector2(673, 212))
	_check(input.hovered != "child", "committed position cannot lead the picture")
	bank._process(0.125)
	var point := flora.source_anchor("child")
	_check(input.hovered == "child" and point == Vector2(659, 212), "walker enters a still pointer between steps")
	_move(point - Vector2(30, 0))
	_move(point - Vector2(15.1, 0))
	_check(input.hovered != "child", "outside the unlifted 15 px moving hit")
	_move(point - Vector2(14.9, 0))
	_check(input.observation.contains("Walking") and input.observation.contains("0%") and not model.knows("red"),
		"inspect the moving face outside the committed hit without recording a discovery")
	_click(point)
	var plan := input._plan
	var owner := model.source_by_id("child").owner_id
	_click(WET)
	_move(SHORE)
	bank._process(0.25)
	var origin := flora.source_anchor("child")
	_check(input.selected_id == "child" and input._plan == plan and input.preview.accepted
		and origin != point and origin != model.walker_by_id(owner).position,
		"Plant captures one seed through refusal and continued travel")
	_click(SHORE)
	var sprout := model.plant_by_id("child")
	_check(sprout != null and sprout.position == SHORE and sprout.variation_seed == 77
		and sprout.traits.to_array() == traits.to_array() and not model.is_walker(owner)
		and model.plant_by_id("low").lifecycle.ordinary_source_id.is_empty()
		and flora.view_for("child") is FlowerView and not flora.source_anchor("child").is_finite()
		and bank._feedback._trails[-1].origin == origin and input.notice.is_empty(),
		"mid-walk planting starts at the displayed point and spends the actual seed once")
	bank.free()


func _test_charging_seed() -> void:
	var bank := _walk_bank()
	var model := bank.model
	var input := bank.interaction
	bank._process(1.375)
	_click(bank.flora.source_anchor("child"))
	var plan := input._plan
	_move(SHORE)
	bank._process(2)
	bank._process(1.5)
	var charge := model.source_by_id("child").charge
	_check(input.selected_id == "child" and input._plan == plan and input.preview.accepted and charge > 0,
		"neutral selection survives travel, arrival and charging")
	_click(SHORE)
	_check(model.plant_by_id("child").charge == charge and model.preview(plan).reason == &"source_unavailable",
		"plant with the latest charge after arrival")
	bank.free()

	bank = _walk_bank()
	model = bank.model
	input = bank.interaction
	_play(bank, 5, 0)
	_move(bank.flora.source_anchor("child"))
	_check(input.observation.contains("Charging") and input.selected_id.is_empty()
		and input.observation.contains("%d%%" % roundi(model.source_by_id("child").charge * 400)),
		"hover shows a charging visitor's actual percentage")
	model.set_source_charge("child", WalkerState.CAPACITY)
	bank._process(0.25)
	_check(input.observation.contains("100%") and input.observation.contains("Resting")
		and bank.flora.source_anchor("child") == Vector2(750, 212),
		"a full visitor stays in place with an updated reading")
	_escape()
	_click(bank.flora.source_anchor("child"))
	plan = input._plan
	_move(MOVE)
	_check(input.selected_id == "child" and model.apply(model.plan_transfer("child", "low")).accepted
		and input.selected_id.is_empty() and input.preview == null and not input.notice.is_empty()
		and model.preview(plan).reason == &"source_unavailable", "external return cancels even under a panel")
	bank.free()


func _test_stranded_seed() -> void:
	var bank := _walk_bank()
	var model := bank.model
	var input := bank.interaction
	bank._process(1.25)
	var point := bank.flora.source_anchor("child")
	_click(point)
	var plan := input._plan
	_move(SHORE)
	for id in ["low", "high"]:
		var loss := model.plan_compost(id)
		loss.confirmed = true
		_check(model.apply(loss).accepted, "remove a flower during travel")
	bank._process(0.75)
	_check(plan != null and input._plan == plan and input.preview.accepted
		and bank.flora.source_anchor("child") == point, "a stranded orphan keeps its plan and position")
	_escape()
	_move(point)
	_check(input.observation.contains("Off the path"), "inspect a stranded seed")
	_escape()
	_click(point)
	_click(point, true)
	_check(model.plant_by_id("child").position == point, "Shift plants in the soil beneath a walker")
	bank.free()


func _test_displaced_seed() -> void:
	var bank := _walk_bank()
	var model := bank.model
	var flora := bank.flora
	_play(bank, 5, 0)
	var seed := model.source_by_id("child")
	var point := flora.source_anchor(seed.id)
	var walker := flora.view_for(seed.id).get_parent()
	_click(MOVE)
	_click(point)
	_click(point + Vector2(68, 0))
	_click(point)
	_click(SHORE)
	_play(bank, 9, 60)
	_check(seed.charge > 0 and model.plant_by_id(seed.id).lifecycle.is_mature()
		and not model.is_walker(seed.owner_id) and not is_instance_valid(walker)
		and not flora.source_anchor(seed.id).is_finite() and flora.targets_at(point).is_empty(),
		"planting a lone displaced visitor leaves neither glow nor hit at its former site")
	bank.free()


func _test_displaced_pair() -> void:
	var bank := _bank()
	var model := bank.model
	var flora := bank.flora
	var input := bank.interaction
	var high := Vector2(595, 143)
	_click(flora.source_anchor("seed"))
	_click(SHORE)
	_play(bank, 12, 0)
	_click(flora.source_anchor("grown/1"))
	_click(high)
	_play(bank, 27, 0)
	_move(high)
	_check(input.observation.contains("Charging"), "two charging seeds at one root")
	_click(MOVE)
	_click(high)
	_click(high + Vector2(68, 0))
	_move(high)
	bank._process(0)
	var remaining := input.hovered
	var other := flora.view_for(remaining).get_parent() as FloraRenderer.WalkerView
	_check(input.observation.contains("Off the path") and other.visible and other._count.text == "×2"
		and other._count.get_global_transform().get_scale().is_equal_approx(Vector2.ONE),
		"one glow and a full-size count for two displaced visitors")
	_click(high, false, MOUSE_BUTTON_WHEEL_DOWN)
	bank._process(0)
	var id := input.hovered
	var selected := flora.view_for(id).get_parent() as FloraRenderer.WalkerView
	var seed := model.source_by_id(id)
	_check(remaining != id and selected.visible and not other.visible, "wheel reveals the other charged seed")
	_click(high)
	_click(INLAND)
	_check(not is_instance_valid(selected) and not model.is_walker(seed.owner_id)
		and model.source_by_id(id) == null and model.plant_by_id(id).charge == seed.charge
		and not flora.source_anchor(id).is_finite() and other.visible and not other._count.visible,
		"planting removes the exact visitor, its glow and the count immediately")
	_play(bank, 2, 60)
	_check(flora.source_anchor(remaining).x > high.x + 36 and not is_instance_valid(selected),
		"the surviving walker has left the old root")
	_play(bank, 10, 0)
	_check(model.plant_by_id(id).lifecycle.is_mature() and flora.view_for(id) is FlowerView
		and not is_instance_valid(other) and model.cluster_by_id(remaining) != null
		and not flora.source_anchor(remaining).is_finite(), "one mature flower and one weave, no ghost")
	bank.free()


func _test_sublimation() -> void:
	var bank := _walk_bank()
	var model := bank.model
	_play(bank, 5, 0)
	var owner := model.source_by_id("child").owner_id
	for id in ["high", "low"]:
		var remove := model.plan_compost(id)
		remove.confirmed = true
		_check(model.apply(remove).accepted, "clear the charging pair")
	# Four more idle seeds share the glade. Only the earliest excess ID returns.
	for i in 4:
		var key := "reserve%d" % i
		_check(model.add_plant(key, "red", traits, 0, i, Vector2(120 + 110 * i, 115))
			and model.add_source(key + "seed", key, "red", traits, 0, i)
			and model.add_walker(key + "walker")
			and model.apply(model.plan_transfer(key + "seed", key + "walker")).accepted, "extra walker")
		var retire := model.plan_compost(key)
		retire.confirmed = true
		_check(model.apply(retire).accepted, "strand extra visitor")
	_play(bank, 32, 0)
	var walker := bank.flora.view_for("child").get_parent() as FloraRenderer.WalkerView
	_check(walker.tucked and not walker.celebrating and walker.face.texture == walker.TUCKED
		and is_equal_approx(walker.face.get_rect().size.x * walker.face.global_scale.x, 14.0),
		"a long wait tucks the seed into a 14 px pose")
	_click(bank.flora.source_anchor("child"))
	bank._process(0.25)
	_check(model.walker_by_id(owner).activity == WalkerState.Activity.TO_POND
		and bank.interaction.selected_id == "child" and not walker.tucked
		and is_equal_approx(walker.face.get_rect().size.x * walker.face.global_scale.x, 15.4),
		"pond trip restores walking size and preserves the planting plan")
	var walking_scale := walker.scale.x
	var shrank := false
	for i in 60:
		if model.source_by_id("child") == null:
			break
		shrank = shrank or walker.scale.x < walking_scale
		bank._process(0.25)
	_check(shrank, "the seed still shrinks on the final approach")
	_check(not model.is_walker(owner) and not is_instance_valid(walker) and bank.water._returns.size() == 1
		and bank.interaction.selected_id.is_empty() and bank.interaction.notice.contains("pond"),
		"one spent seed retires the walker and its pending plan before the ripple")
	bank._process(2)
	_check(bank.water._returns.is_empty() and not bank.flora.source_anchor("child").is_finite(),
		"resonance fades with no remaining hit")
	bank.free()


func _test_sheltered_walkers() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var model := bank.model
	var input := bank.interaction
	var target := Vector2(900, 295)
	_check(model.add_plant("oak", "broadleaf", traits, 0, 58, Vector2(902, 421))
		and model.add_plant("bright", "red", traits, 1, 22, target), "sheltered donor")
	for side in [-1, 1]:
		var id := str(side)
		_check(model.add_plant(id, "red", traits, 0, 1, target + Vector2(50 * side, 0))
			and model.add_source(id + "s", id, "red", traits, 0, 3), "sheltered visitor")
	bank._process(2)
	var point := bank.flora.source_anchor("1s")
	var tree := bank.flora.view_for("oak")
	_move(point)
	_check(input.hovered == "oak" and tree.self_modulate.a == 1 and input.walk_preview == null,
		"a nearer canopy shields the walkers and their previews")
	_move(point, true)
	bank._process(0)
	_check(input.hovered == "1s" and tree.self_modulate.a < 1 and input.walk_preview.origin.x > target.x
		and input.walk_preview.target_position == target, "Shift reveals a covered walker and its last step")
	_click(point, true, MOUSE_BUTTON_WHEEL_DOWN)
	_check(input.hovered == "-1s" and input.walk_preview.origin.x < target.x
		and bank._feedback._walk_path[0] == input.walk_preview.origin, "wheel takes the other approach through the crown")
	_click(point, true, MOUSE_BUTTON_WHEEL_UP)
	_click(point, true)
	_check(input.selected_id == "1s", "Shift reaches the sheltered seed in neutral")
	_escape()
	bank._process(0.5)
	_move(target, true)
	_check(input.observation.contains("Charging") and input.selected_id.is_empty(), "Shift inspects through foliage")
	var top := input.hovered
	_click(target, true, MOUSE_BUTTON_WHEEL_DOWN)
	var other := input.hovered
	bank._process(0.125)
	_check(top in ["-1s", "1s"] and other in ["-1s", "1s"] and top != other
		and input.hovered == other and bank.flora.view_for(top).get_parent().modulate.a < 1,
		"wheel exposes either coincident walker without changing its depth")
	_click(target, true)
	_check(input.selected_id == other, "select the indicated visitor at its destination")
	_escape()
	_move(target)
	bank._process(0)
	_check(tree.self_modulate.a == 1, "releasing the selection closes the crown")
	bank.free()


func _test_settling() -> void:
	var bank := _bank()
	var model := bank.model
	var input := bank.interaction
	var high := Vector2(595, 143)
	_click(bank.flora.source_anchor("seed"))
	_click(SHORE)
	for i in 6:
		bank._process(2)
	_click(bank.flora.source_anchor("grown/1"))
	_click(high)
	_play(bank, 31, 0)
	var id := model.plant_by_id("seed").lifecycle.ordinary_source_id
	var owner := model.source_by_id(id).owner_id
	var charge := model.source_by_id(id).charge
	_check(charge < WalkerState.CAPACITY and charge > 0.24 and bank.flora.source_anchor(id) == high,
		"the actual visitor matches the donor within tolerance")
	var walker := bank.flora.view_for(id).get_parent() as FloraRenderer.WalkerView
	_check(walker.celebrating and walker.face.texture == walker.CHARGED
		and is_equal_approx(walker.face.get_rect().size.x * walker.face.global_scale.x, 19.6),
		"the charged visitor raises its arms around a 19.6 px face")
	_move(high)
	_check(input.observation.contains("Resting") and input.observation.contains("99%"), "read the rest window")
	if input.hovered != id:
		_click(high, false, MOUSE_BUTTON_WHEEL_DOWN)
	_click(high)
	var plan := input._plan
	_move(INLAND)
	bank._process(1.25)
	_check(input.selected_id == id and input.preview.accepted and model.walker_by_id(owner).rest_steps == 7,
		"the preview stays valid until the end of the rest window")
	var copy := GardenSnapshot.restore(JSON.parse_string(GardenSnapshot.to_json(model)), bank.ground)
	var patches := {}
	for source_id in model.source_ids():
		if model.is_walker(model.source_by_id(source_id).owner_id):
			patches[source_id] = model.preview_walk(source_id).target_position
	_check(patches.size() == 2 and patches.values()[0] != patches.values()[1],
		"hover queries honour both simultaneous patch reservations")
	bank._process(0.25)
	for source_id in patches:
		_check(model.cluster_by_id(source_id).position == patches[source_id], "previewed patch goes to the right seed")
	_check(copy != null and copy.advance_step() and GardenSnapshot.to_json(copy) == GardenSnapshot.to_json(model),
		"reopening on the last rest step gives both clusters identical patches, species and charges")
	_check(input.selected_id.is_empty() and input.preview == null and not bank._preview.visible
		and input.notice.contains("woven") and model.preview(plan).reason == &"source_unavailable",
		"weaving retires the command and hides its ghost on the same publication")
	_check(bank.flora.view_for(id) is UndergrowthView and not bank.flora.source_anchor(id).is_finite()
		and bank._feedback._trails.size() == 2 and not model.is_walker(owner)
		and model.plant_ids().size() == 4 and model.cluster_ids().size() == 2,
		"both visitors weave separate patches with a trail from the original site")
	var cluster := model.cluster_by_id(id)
	_click(INLAND)
	bank._process(0.6)
	_check(model.cluster_by_id(id).position != INLAND and bank._feedback._trails.is_empty(),
		"a stale click cannot move the cluster and trails fade")
	_move(cluster.position)
	_check(input.hovered == id and bank.guide._text == Botany.reading(cluster.kind), "hover names the habitat")
	_move(Vector2(702, 112))
	_check(input.observation.is_empty(), "leaving a patch clears its card")
	_click(BOOK)
	_check(input.tool == Tool.BOOK and bank.guide._book.visible and cluster.kind in bank.guide._entries,
		"first woven discovery opens the botanical book")
	_click(Vector2(940, 340))
	_check(input.tool == Tool.BOOK and input.selected_id.is_empty(), "book absorbs garden clicks")
	_escape()
	_check(not bank.guide._book.visible and model.source_by_id(id) == null,
		"discoveries do not become stock")
	_click(bank.flora.source_anchor("grown/0"))
	_click(cluster.position)
	_check(model.plant_by_id("grown/0") != null and model.cluster_by_id(id) != null,
		"ground cover cannot block a planting hit")
	_move(cluster.position)
	_check(input.hovered == "grown/0", "a planted bloom takes priority over the underlying cluster")
	_check(GardenSnapshot.restore(GardenSnapshot.capture(model), bank.ground) != null,
		"a saved flower may share a patch with established cover")
	bank.free()


func _test_crowded_seed() -> void:
	var bank := _bank()
	var model := bank.model
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_check(model.add_plant(str(side), "broadleaf", traits, 0, 4, PondBank.RED + side * 46),
			"crowd the starter's roots")
	_check(model.add_walker("visitor") and model.apply(model.plan_transfer("seed", "visitor")).accepted
		and model.set_source_charge("seed", 0.25), "full visitor behind the canopy")
	bank._process(2)
	_move(PondBank.RED, true)
	_check(bank.interaction.observation.contains("Waiting for room"), "blocked visitor remains inspectable")
	_click(PondBank.RED, true)
	var spot := Vector2(725, 165)
	_move(spot)
	bank._process(0.5)
	_check(bank.interaction.selected_id == "seed" and bank.interaction.preview.accepted,
		"another blocked search keeps the player's choice")
	_click(spot)
	_check(model.plant_by_id("seed").position == spot and model.plant_by_id("seed").charge == 0.25,
		"the player can move a blocked seed beyond its local search")
	bank.free()


func _test_clouds() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var g := bank.model
	_check(g.add_plant("sol", "red", traits, 0.75, 1, Vector2(500, 220))
		and g.add_plant("luna", "moonbell", traits, 0.75, 2, Vector2(580, 220)), "resonant pair")
	# The second cycle of the default seed wins. Mist can reveal it before dusk.
	g._weather_tick = GardenModel.CYCLE_STEPS
	bank.cool_mist = true
	bank.water.hide()
	bank._process(0.25)
	_check(g.nacreous_clouds_active and g.discoveries() == [GardenModel.CLOUDS],
		"mist is a bank input independent of water visibility")
	_click(BOOK)
	_check(bank.interaction.tool == Tool.BOOK and bank.guide._entries == [GardenModel.CLOUDS],
		"atmosphere can open the first page")
	bank.cool_mist = false
	bank._process(0.25)
	_check(not g.nacreous_clouds_active and bank.guide._entries == [GardenModel.CLOUDS],
		"the entry persists after the mist clears")
	bank.free()


func _test_guide() -> void:
	var bank := _bank()
	var input := bank.interaction
	var model := bank.model
	var guide := bank.guide
	var seed := bank.flora.source_anchor("seed")
	var before := GardenSnapshot.capture(model)
	_move(seed)
	_check(input.tool == Tool.NEUTRAL and guide._note.visible and guide._text.contains("0% charge")
		and guide._note.mouse_filter == Control.MOUSE_FILTER_IGNORE, "passive inspection in default mode")
	var over_card := guide.position + guide._note.get_rect().get_center()
	_move(over_card)
	_check(input.pointer == over_card and input.observation.is_empty(), "card does not shield soil")
	_click(seed)
	_move(INLAND)
	bank._process(0)
	_check(input.selected_id == "seed" and bank._preview.visible, "direct click picks up the seed")
	_move(MOVE)
	bank._process(0)
	_check(input.hovered.is_empty() and input.preview == null and not bank._preview.visible, "bar shields ground")
	_click(BOOK)
	_check(input.selected_id == "seed" and not guide._book.visible, "disabled Book absorbs clicks")
	_click(MOVE, false, MOUSE_BUTTON_RIGHT)
	_check(input.selected_id.is_empty() and GardenSnapshot.capture(model) == before, "right click over UI cancels")
	_click(MOVE)
	_click(PondBank.RED)
	_move(SHORE)
	_check(input.selected_id == "flower" and input.preview.accepted, "Move is a direct action")
	_click(SHORE, false, MOUSE_BUTTON_RIGHT)
	_check(input.tool == Tool.NEUTRAL and input.preview == null and GardenSnapshot.capture(model) == before,
		"cancel a pending move without applying it")
	_click(seed)
	_click(FOLD)
	_check(guide.collapsed and input.selected_id == "seed", "folding preserves the selection")
	_click(MOVE)
	_check(model.plant_by_id("seed") != null and model.plant_by_id("seed").position == MOVE,
		"plant at an uncovered former control")
	_click(TAB)
	_check(not guide.collapsed and model.knows("red") and model.discoveries().size() == 1,
		"planting records the species")
	_click(bank.flora.source_anchor("sapling"))
	_click(Vector2(120, 120))
	_check(model.plant_by_id("sapling") != null and bank.flora.view_for("sapling") is BroadleafView,
		"a real sapling becomes a young tree")
	bank.free()


func _check_attachment_sizes(bank: PondBank) -> void:
	var widths := {"seed": 13.2, "bud": 12.0, "sapling": 26.0, "pearl": 15.0}
	for id in widths:
		var sprite := bank.flora.view_for(id) as Sprite2D
		_check(sprite != null and is_equal_approx(sprite.get_rect().size.x * sprite.scale.x, widths[id]),
			"attached width of " + id)
	for id in ["seed", "bud"]:
		var anchor := bank.flora.source_anchor(id)
		# Approach from outside so the retention margin cannot mask a smaller hit radius.
		_move(anchor + Vector2.UP * 15.1)
		_check(bank.interaction.hovered != id, "outside the 15 px target of " + id)
		_move(anchor + Vector2.UP * 14.9)
		_check(bank.interaction.hovered == id, "forgiving 15 px target around " + id)


func _test_observation() -> void:
	var bank := _bank()
	var model := bank.model
	var input := bank.interaction
	model.add_source("bud", "flower", "moonbell", traits, 0.25, 123)
	model.add_source("pearl", "flower", "dew", traits, 0, 98)
	bank._process(0.25)
	_check_attachment_sizes(bank)
	var before := GardenSnapshot.capture(model)
	for sample in [[bank.flora.source_anchor("pearl"), "dew pearl"], [bank.flora.source_anchor("sapling"), "sapling"],
			[PondBank.BROADLEAF, "broadleaf"], [PondBank.STARTER_SITE, "old root"], [PondBank.RED, "petals"],
			[bank.flora.source_anchor("bud"), "100% charge"], [bank.flora.source_anchor("seed"), "0% charge"]]:
		_move(sample[0])
		_check(input.observation.contains(sample[1]) and input.selected_id.is_empty(), "hover " + str(sample[1]))
	_check(GardenSnapshot.capture(model) == before, "hover is read-only")
	_click(bank.flora.source_anchor("pearl"))
	_check(input.selected_id == "pearl", "click inspected dew to offer it")
	_click(PondBank.BROADLEAF, false, MOUSE_BUTTON_RIGHT)
	_check(input.selected_id.is_empty() and GardenSnapshot.capture(model) == before, "cancel a bead")
	_move(bank.flora.source_anchor("bud"))
	_click(bank.flora.source_anchor("bud"))
	_check(input.selected_id == "bud", "violet bud selectable beside dew and ordinary seed")
	_click(SHORE)
	var bell := model.plant_by_id("bud")
	_check(bell != null and bell.kind == "moonbell" and bell.traits.to_array() == traits.to_array()
		and bell.variation_seed == 123 and bell.charge == 0.25, "side bud provenance reaches the new moonbell")
	_check(model.source_by_id("seed") != null and model.source_by_id("pearl") != null,
		"ordinary seed and independent bead untouched")
	_move(SHORE)
	_check(input.observation.contains("unfolding"), "observe growing sprout")
	for i in 10:
		bank._process(2)
	_check(input.observation.contains("water"), "observation follows maturity and real shore contact")
	var ordinary := model.plant_by_id("bud").lifecycle.ordinary_source_id
	_escape()
	_click(bank.flora.source_anchor(ordinary))
	_click(Vector2(710, 200))
	_check(model.plant_by_id(ordinary) != null, "plant a moonbell's own seed")
	bank.free()


func _test_awaken() -> void:
	var bank := _bank()
	var model := bank.model
	var input := bank.interaction
	_click(bank.flora.source_anchor("seed"))
	_click(SHORE)
	for i in 7:
		bank._process(2)
	var bead := bank.flora.source_anchor("grown/2")
	var before := GardenSnapshot.capture(model)
	_move(bead)
	_check(input.tool == Tool.NEUTRAL and input.observation.contains("dew pearl"), "dew hover")
	_click(bead)
	_check(input.selected_id == "grown/2" and bank.guide._text.contains("Spend"), "select specific bead with cost")
	_escape()
	_check(GardenSnapshot.capture(model) == before and input.selected_id.is_empty(), "cancel awakening")
	_click(bead)
	model.add_owner("altar")
	model.apply(model.plan_transfer("grown/2", "altar"))
	model.apply(model.plan_transfer("grown/2", "seed"))
	_check(input.selected_id.is_empty() and not model.plant_by_id("tree").awake, "drop stale bead intent")
	_click(bead)
	_click(PondBank.BROADLEAF)
	var tree := bank.flora.view_for("tree") as BroadleafView
	_check(tree.awake and model.plant_by_id("tree").awake and bank.flora.view_for("grown/2") == null
		and bank._feedback.roots.size() == 4 and input.selected_id.is_empty(), "spend once, publish both root links")
	_click(PondBank.BROADLEAF)
	_check(input.observation.contains("relay") and model.source_by_id("sapling") != null, "inspect an awake tree")
	bank.free()


func _test_direct_dew() -> void:
	var offset := Vector2(-14, 8)
	var bank := _bank(offset)
	var input := bank.interaction
	var tree := bank.flora.view_for("tree") as BroadleafView
	_click(bank.flora.source_anchor("seed") + offset)
	_click(SHORE + offset)
	for i in 6:
		bank._process(2)
	bank._process(1.5)
	var bead := bank.flora.source_anchor("grown/2") + offset
	var before := GardenSnapshot.capture(bank.model)
	_click(bead)
	bank._process(0)
	_check(input.selected_id == "grown/2" and input.tool == Tool.NEUTRAL and tree.offering
		and bank.guide._text.contains("roots"), "direct dew shows root targets and cost")
	_click(bead)
	_check(input.selected_id.is_empty() and GardenSnapshot.capture(bank.model) == before, "repeat cancels dew")
	_click(bead)
	var plan := input._plan
	var graph := bank.model._circuit()
	_move(PondBank.BROADLEAF + Vector2.UP * 120 + offset)
	bank._process(0)
	_check(input.relay_root == PondBank.BROADLEAF and input.relay_targets == PackedVector2Array([PondBank.RED, SHORE])
		and tree.aimed and bank.model._circuit() == graph and bank._feedback.roots.is_empty(),
		"hover over the crown predicts two real dry links without changing the circuit")
	_click(PondBank.BROADLEAF + Vector2.UP * 120 + offset)
	_click(WET + offset)
	_check(not input.relay_root.is_finite() and input.relay_targets.is_empty(), "leaving the tree clears the preview")
	_check(input._plan == plan and GardenSnapshot.capture(bank.model) == before, "crown and pond cannot spend dew")
	var end := tree.position + tree._feeder(1)[-1] * tree._size
	_click(end + offset)
	_check(tree.awake and input.notice.contains("carry light") and input.selected_id.is_empty()
		and bank.model.knows("dew"), "direct offering at a feeder tip explains the relay")
	_click(FOLD + offset)
	_check(bank.guide.collapsed and not bank.guide._note.visible, "fold also uncovers the notice area")
	_click(TAB + offset)
	_check(bank.guide._note.visible, "unfold restores the unexpired notice")
	var donor := bank.flora.view_for("seed") as FlowerView
	_check(donor.shown_dew == 0 and bank.model.plant_by_id("seed").condensation == 0, "empty leaf after use")
	for i in 25:
		bank._process(0.25)
		_check(not bank.model.has_viable_lineage("dew"), "only fresh discharge can replace dew")
	_check(donor.shown_dew > 0.9 and not bank.model.has_viable_lineage("dew"), "replacement still joining")
	bank._process(0.25)
	_check(bank.model._holds("seed", "dew") and bank.flora.source_anchor("grown/3").is_finite(),
		"first replacement arrives 26 steps after use")
	_click(bank.flora.source_anchor("grown/3") + offset)
	_check(bank.guide._text.contains("No sleeping"), "explain why there are no eligible roots")
	_click(end + offset)
	_check(input.selected_id == "grown/3" and bank.model._holds("seed", "dew"), "awake tree cannot take another bead")
	bank.free()


# Drive the same gestures through the viewport, even when several steps share a frame.
func _play(bank: PondBank, seconds: float, fps: int) -> void:
	if fps == 0:
		bank._process(seconds)
		while bank.clock.has_backlog() and bank.clock.committed_steps > 0:
			bank._process(0)
	else:
		for frame in roundi(seconds * fps):
			bank._process(1.0 / fps)


func _test_bank_journey() -> void:
	var expected := ""
	for fps: int in [30, 60, 120, 0]:
		var bank := _bank()
		var model := bank.model
		_click(bank.flora.source_anchor("seed"))
		_click(WET)
		_click(SHORE)
		_play(bank, 13.5, fps)
		_click(bank.flora.source_anchor("grown/2"))
		_click(PondBank.BROADLEAF)
		_click(bank.flora.source_anchor("grown/0"))
		_click(Vector2(610, 222))
		_play(bank, 8, fps)
		var seed := model.plant_by_id("seed").lifecycle.ordinary_source_id
		_check(model.plant_by_id("tree").awake and model.thread_segments(true).size() == 4
			and model.thread_segments().size() == 6 and bank.water._crescent.is_empty(),
			"one bead wakes the relay and the moonbell closes a mixed triangle")
		_check(seed == "grown/4" and model.source_ids() == ["sapling", "grown/1", "grown/3", seed]
			and model.source_by_id("grown/3").kind == "dew" and model.plant_by_id("seed").condensation == 0,
			"only the shore replaces dew, with no triangle prize")
		_click(bank.flora.source_anchor(seed))
		var remote := Vector2(956, 190)
		_move(remote)
		var plan := bank.interaction._plan
		var saved := GardenSnapshot.to_json(model)
		var copy := GardenSnapshot.restore(JSON.parse_string(saved), bank.ground)
		_check(plan != null and plan.source_id == seed and copy != null
			and GardenSnapshot.to_json(copy) == saved and not copy.preview(plan).accepted,
			"reload in flight restores the committed bank and leaves the preview behind")
		_play(bank, 5, fps)
		var visitor := model.source_by_id(seed)
		_check(visitor.charge > 0 and bank.interaction._plan == plan, "same selection through landing and charging")
		if copy != null:
			for step in 20:
				_check(copy.advance_step(), "advance restored bank")
			_check(GardenSnapshot.to_json(copy) == GardenSnapshot.to_json(model), "identical landing and receipts")
		_click(remote)
		var sprout := model.plant_by_id(seed)
		_check(sprout != null and sprout.position == remote and sprout.charge == visitor.charge
			and not model.is_walker(visitor.owner_id), "one distant planting carries the live charge")
		_play(bank, 8, fps)
		_check(model.plant_by_id("grown/0").lifecycle.ordinary_source_id == "grown/5"
			and model.knows("red") and model.knows("moonbell") and model.knows("dew"),
			"moonbell renews and the three discoveries survive the journey")
		if expected.is_empty():
			expected = GardenSnapshot.to_json(model)
		_check(GardenSnapshot.to_json(model) == expected, "whole journey matches at %d FPS (0 for hitches)" % fps)
		bank.free()


func _test_transplant() -> void:
	var offset := Vector2(12, 8)
	var bank := _bank(offset)
	var input := bank.interaction
	var model := bank.model
	var flora := bank.flora
	var tree := flora.view_for("tree") as BroadleafView
	var anchor := tree.projection().anchor as Vector2
	var sapling := flora.source_anchor("sapling")
	_click(MOVE + offset)
	_click(PondBank.BROADLEAF + offset)
	var plan := input._plan
	_click(WET + offset)
	_check(plan != null and input._plan == plan and input.preview.reason == &"water"
		and flora.source_anchor("sapling") == sapling, "blocked tree keeps its plan, root and attachment")
	_escape()
	_check(input.selected_id.is_empty() and tree.position == PondBank.BROADLEAF, "cancel a move")
	_click(MOVE + offset)
	_click(PondBank.BROADLEAF + offset)
	var spot := Vector2(850, 448)
	_click(spot + offset)
	_check(tree.position == spot and tree.projection().anchor != anchor and flora.source_anchor("sapling") != sapling
		and flora.view_for("sapling").global_position.is_equal_approx(flora.source_anchor("sapling") + offset)
		and model.plant_by_id("tree").planting_order == 1, "move the same tree and recompute pose and anchors")
	_move(flora.source_anchor("sapling") + offset)
	_check(input.hovered == "sapling", "pick at the new depth")
	_click(MOVE + offset)
	_click(PondBank.RED + offset)
	_click(SHORE + offset)
	bank._process(1)
	_check(bank.water._nights.has("flower") and model.plant_by_id("flower").condensation > 0, "new reflected contact")
	_click(MOVE + offset)
	_click(SHORE + offset)
	_move(INLAND + offset)
	_check(input.preview != null and input.preview.dissipates, "inland cost predicted")
	_click(INLAND + offset)
	_check(bank.water._nights.is_empty() and model.plant_by_id("flower").condensation == 0
		and model.plant_by_id("flower").position == INLAND, "release contact and unfinished discharge")
	_click(MOVE + offset)
	_click(INLAND + offset)
	model.apply(model.plan_transplant("flower", PondBank.RED))
	_check(input.selected_id.is_empty() and not input.notice.is_empty(), "external move invalidates the plan")
	bank.free()


func _test_compost() -> void:
	var bank := _bank()
	var model := bank.model
	var input := bank.interaction
	_click(bank.flora.source_anchor("seed"))
	_click(SHORE)
	for i in 6:
		bank._process(2)
	_click(COMPOST)
	_click(SHORE)
	_check(bank.guide._text.contains("moonbell bud") and not bank.guide._text.contains("dew bead"),
		"exact current attachments before dew")
	_click(Vector2(825, 551))
	_check(model.plant_by_id("seed") != null and input.selected_id.is_empty(), "Keep cancels compost")
	_click(COMPOST)
	_click(SHORE)
	bank._process(2)
	_check(bank.guide._text.contains("dew bead") and input._review, "new bead refreshes losses")
	_click(CONFIRM)
	_check(not input._review and model.plant_by_id("seed") != null, "review does not compost")
	for i in 3:
		bank._process(2)
	_check(input._review and bank.guide._text.contains("red seed"), "ordinary renewal refreshes again")
	_click(CONFIRM)
	_click(SHORE)
	_check(model.plant_by_id("seed") != null, "garden clicks cannot confirm")
	_click(CONFIRM)
	_check(model.plant_by_id("seed") == null and bank.flora.view_for("grown/2") == null
		and bank.water._nights.is_empty() and input.tool == Tool.NEUTRAL
		and model.source_ids() == ["sapling", "grown/1"], "remove only the marked plant and its listed attachments")
	bank.free()


func _test_overlap() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var model := bank.model
	var input := bank.interaction
	# A high socket reaches the next flower's side bud. The deeper root still comes first.
	_check(model.add_plant("first", "red", traits, 0, 6, PondBank.RED)
		and model.add_source("seed", "first", "red", traits, 0, 44)
		and model.add_plant("second", "red", traits, 0, 22, PondBank.RED + Vector2(56, -1))
		and model.add_source("other", "second", "moonbell", traits, 0, 77), "overlap fixture")
	bank._process(0.25)
	var seed := bank.flora.source_anchor("seed")
	var bud := bank.flora.source_anchor("other")
	_check(seed.distance_to(bud) < 12, "the two small faces overlap before cycling")
	_move((seed + bud) / 2)
	_check(input.hovered == "seed", "deeper root wins an equidistant tie despite earlier insertion")
	_click(input.pointer, false, MOUSE_BUTTON_WHEEL_DOWN)
	_check(input.hovered == "other", "wheel exposes the other overlapping material")
	bank._process(0)
	var near := bank.flora.view_for("seed")
	var far := bank.flora.view_for("other")
	_check(near.get_parent().modulate.a < far.get_parent().modulate.a and near.z_index == far.z_index,
		"the covering face recedes locally without overriding plant depth")
	_click(input.pointer)
	_check(input.selected_id == "other", "click uses the indicated physical identity")
	_escape()
	_move(Vector2(640, 140))
	_move(seed)
	_check(input.hovered == "seed", "nearest material wins when approaching afresh")
	bank.free()


func _test_depth() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var model := bank.model
	var flora := bank.flora
	# Deliberately add the obscured plant last.
	_check(model.add_plant("oak", "broadleaf", traits, 0, 58, Vector2(902, 421))
		and model.add_plant("behind", "red", traits, 0, 69, Vector2(880, 295))
		and model.add_source("hidden", "behind", "red", traits, 0, 70), "depth fixture")
	bank._process(0.25)
	var tree := flora.view_for("oak")
	var flower := flora.view_for("behind")
	var seed := flora.view_for("hidden")
	var spot := flora.source_anchor("hidden")
	_check(flora.y_sort_enabled and flower.is_ancestor_of(seed)
		and flora.to_local(seed.global_position).is_equal_approx(spot), "attachment belongs to its root")
	for view in [tree, flower, seed.get_parent(), seed]:
		_check(view.z_index == 0 and not view.y_sort_enabled, "whole plants share one depth plane")
	for id in model.plant_ids():
		_check(flora.view_for(id).position == model.plant_by_id(id).position, "sort at the ecological root")
	_move(spot)
	_check(bank.interaction.hovered == "oak", "hidden seed cannot steal a neutral click")
	_click(spot)
	_check(model.knows("broadleaf") and not model.knows("red"), "inspect the foreground tree")
	_move(spot, true)
	bank._process(0)
	_check(bank.interaction.hovered == "hidden" and tree.self_modulate.a < 1, "Shift exposes a covered source")
	_click(spot, true)
	_check(bank.interaction.selected_id == "hidden", "deliberately select a sheltered seed")
	_click(spot)
	bank._process(0)
	_check(tree.self_modulate.a == 1 and bank.interaction.selected_id.is_empty(),
		"repeat click restores the covering tree")
	_click(COMPOST)
	_move(flower.position)
	_check(bank.interaction.hovered == "oak", "foreground tree is the default edit target")
	_click(flower.position, false, MOUSE_BUTTON_WHEEL_DOWN)
	_click(flower.position)
	bank._process(0)
	_check(bank.interaction.selected_id == "behind" and bank.interaction.marked_root == flower.position
		and bank.guide._text.contains("red seed"), "wheel deliberately chooses the covered root and its own losses")
	_escape()
	bank.free()


func _test_edges() -> void:
	var bank := _bank()
	var garden := bank.model
	garden.add_plant("edge", "red", traits, 0, 22, Vector2(12, 12))
	for kind in ["red", "moonbell", "dew"]:
		garden.add_source(kind, "edge", kind, traits, 0, 9)
	bank._process(0.25)
	var edge := bank.flora.view_for("edge") as FlowerView
	_check(edge.position + edge.socket_pose.origin == bank.flora.source_anchor("red")
		and bank.flora.view_for("red").show_behind_parent, "the socket turns inward with its seed")
	for kind in ["red", "moonbell", "dew"]:
		var spot := bank.flora.source_anchor(kind)
		_move(spot)
		_check(PondBank.BOUNDS.grow(-12).has_point(spot) and bank.interaction.hovered == kind,
			"edge attachment stays accessible " + kind)
	garden.add_plant("border", "red", traits, 0, 22, Vector2(105, 61))
	garden.add_source("sway", "border", "red", traits, 0, 15)
	bank._process(0.25)
	var anchor := bank.flora.source_anchor("sway")
	for i in 16:
		bank.flora.present(i * 0.4, 0)
		_check(anchor.distance_to(bank.flora.source_anchor("sway")) < 4, "edge shoots do not flip during sway")
	_check(garden.plant_by_id("edge").position == Vector2(12, 12), "visual correction preserves ecology")
	bank.free()


func _test_recovery() -> void:
	var bank := _bank(Vector2.ZERO, true)
	bank._process(2)
	bank._process(2)
	for id in ["grown/0", "grown/1"]:
		var spot := bank.flora.source_anchor(id)
		_click(spot)
		_check(bank.interaction.selected_id == id, "select the correct recovery cup")
		_click(INLAND if id == "grown/0" else Vector2(110, 100))
		_check(bank.model.plant_by_id(id) != null, "root a physical recovery offer")
	_check(bank.model.source_ids().is_empty(), "both offers spent exactly once")
	bank.free()


func _test_banks() -> void:
	var first := _bank()
	var offset := Vector2(90, 65)
	var second := _bank(offset)
	var point := second.flora.source_anchor("seed") + offset
	_click(point)
	_check(second.interaction.selected_id == "seed" and first.interaction.selected_id.is_empty(),
		"frontmost translated bank alone receives the click")
	_move(SHORE + offset)
	_check(second.interaction.pointer == SHORE and second.interaction.anticipated.is_finite(),
		"viewport to local garden coordinates")
	paused = true
	_click(SHORE + offset)
	_check(second.model.plant_ids().size() == 2 and second.interaction.selected_id == "seed",
		"paused input cannot plant or drop the plan")
	paused = false
	_click(SHORE + offset)
	_check(second.model.plant_by_id("seed") != null and second.model.plant_by_id("seed").position == SHORE
		and first.model.plant_ids().size() == 2, "resume commits to one garden")
	_click(second.flora.source_anchor("sapling") + offset)
	var refs := [weakref(second.interaction), weakref(second.model), weakref(second.guide),
		weakref(second.interaction._plan)]
	second.free()
	for ref in refs:
		_check(ref.get_ref() == null, "free an active bank without retaining a plan or model")
	_click(first.flora.source_anchor("seed"))
	_check(first.interaction.selected_id == "seed", "remaining garden still takes input")
	first.free()


func _test_canvas() -> void:
	var layer := CanvasLayer.new()
	layer.transform = Transform2D(0.0, Vector2(0.75, 0.75), 0.0, Vector2(50, 42))
	root.add_child(layer)
	var bank := BANK.instantiate() as PondBank
	bank.position = Vector2(35, 17)
	layer.add_child(bank)
	bank.set_process(false)
	var canvas := bank.get_global_transform_with_canvas()
	_click(canvas * MOVE)
	_check(bank.interaction.tool == Tool.MOVE, "guide follows its transformed canvas")
	_escape()
	_click(canvas * bank.flora.source_anchor("seed"))
	_move(canvas * SHORE)
	_check(bank.interaction.pointer.is_equal_approx(SHORE) and bank.interaction.anticipated.is_finite(),
		"nested scale and translation do not change contact")
	var overlay := Panel.new()
	overlay.position = bank.position + SHORE - Vector2(20, 20)
	overlay.size = Vector2(40, 40)
	layer.add_child(overlay)
	_click(canvas * SHORE)
	bank._process(0)
	_check(bank.interaction.preview == null and bank.interaction.selected_id == "seed",
		"an overlapping GUI panel suppresses a ghost and eats the click")
	bank.model.apply(bank.model.plan_planting("seed", INLAND))
	_check(bank.interaction.selected_id.is_empty() and not bank.interaction.notice.is_empty(),
		"another spend is noticed under the panel")
	layer.free()
