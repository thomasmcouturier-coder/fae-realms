extends "res://tests/pond_bank_input_test.gd"
## Real input, scene publication and long-running starter gardens for Phase 3B.

const HIGH := Vector2(595, 143)


func _run() -> void:
	_charge_balance()
	_meadow_replay()
	_shade_journey()
	_shore_donor()
	_book_pages()
	if failures.is_empty():
		print("Bank acceptance tests passed.")
	quit(0 if failures.is_empty() else 1)


func _stored(model: GardenModel) -> float:
	var total := 0.0
	for id in model.plant_ids():
		total += model.plant_by_id(id).charge
	for id in model.source_ids():
		total += model.source_by_id(id).charge
	for id in model.cluster_ids():
		total += model.cluster_by_id(id).charge
	return total


func _charge_balance() -> void:
	var bank := _bank()
	var model := bank.model
	_check(model.apply(model.plan_planting("seed", SHORE)).accepted, "shore planting")
	for step in 178:
		if step == 48:
			_check(model.apply(model.plan_planting("grown/1", HIGH)).accepted, "inland planting")
		var frame := GardenStep.preflight(model, true).frame
		var expected := _stored(model) + frame.light_input - frame.spill
		for drained in frame.discharge:
			expected -= drained
		_check(model.advance_step() and absf(_stored(model) - expected) < 1e-12, "charge step %d" % step)
		var json := GardenSnapshot.to_json(model)
		var copy := GardenSnapshot.restore(JSON.parse_string(json), bank.ground)
		_check(copy != null and GardenSnapshot.to_json(copy) == json, "round trip step %d" % step)
	_check(model.cluster_ids().size() == 2, "both terminal stores appear at 44.5 seconds")
	bank.free()


func _meadow_replay() -> void:
	var expected := ""
	for fps in [30, 60, 120, 0]:
		var bank := _bank()
		var model := bank.model
		_click(bank.flora.source_anchor("seed"))
		_click(SHORE)
		_play(bank, 12, fps)
		_click(bank.flora.source_anchor("grown/1"))
		_click(HIGH)
		_play(bank, 33, fps)
		_check(model.cluster_ids().size() == 2 and model.plant_ids().size() == 4, "first natural pair")
		var layer := bank.get_node("Undergrowth") as Node2D
		_check(layer.y_sort_enabled and layer.get_index() < bank.flora.get_index()
			and layer.get_child_count() == model.cluster_ids().size(), "one root-sorted view per patch")
		for id in model.cluster_ids():
			var patch := model.cluster_by_id(id)
			var view := bank.flora.view_for(id) as UndergrowthView
			_check(patch.zone == Botany.MEADOW and model.knows(patch.kind) == patch.accent and view != null
				and view.visible and not model.knows(patch.matrix_kind)
				and view.position == patch.position and view.get_parent() == layer, "meadow publication")
		var saved := GardenSnapshot.to_json(model)
		var copy := GardenSnapshot.restore(JSON.parse_string(saved), bank.ground)
		_check(copy != null and GardenSnapshot.to_json(copy) == saved, "woven bank reopens exactly")
		var first := bank.flora.view_for(model.cluster_ids()[0]) as UndergrowthView
		_check(first.unfurl > 0.2 and first.unfurl < 0.25, "small initial shoot")
		var radius := first.radius
		var version := bank.carpet.revisions
		_move(first.position)
		for frame in 12:
			bank._process(0)
		bank._sync(true)
		_check(bank.carpet.revisions == version, "hover and wind do not repaint the carpet")
		_check(bank._feedback._trails.size() == 2 and is_equal_approx(
			bank._feedback._trails[0].started, 44.5), "weave time survives hitch catch-up")
		_play(bank, 6, 0)
		_check(bank._feedback._trails.is_empty(), "expired trails stay gone")
		_check(bank.carpet.revisions == version + 3, "one refresh for each changed eight-step batch")
		_check(first.unfurl == 1.0 and first.radius > radius and first.radius < 29,
			"six-second accent over a slower carpet")
		_play(bank, 114, 0)
		_check(first.radius == 88.0, "bounded spread")
		_check(first not in bank.flora._unfurling, "mature plants leave the CPU animation loop")
		for id in model.cluster_ids():
			var patch := model.cluster_by_id(id)
			var view := bank.flora.view_for(id) as UndergrowthView
			if not patch.accent:
				_check(view.get_child_count() == view.roots.size() and view.hit_at(Vector2.ZERO)
					and view.visible and view.blueprint.layer == &"matrix",
					"one tuft per low root without stray shadows")
				for stamp in view._stamps:
					_check(stamp.texture != BotanicalAtlas.tile("shadow") and stamp.texture != BotanicalAtlas.tile("clover_turf"),
						"no flat meadow stamps")
				continue
			_check(view.visible and view.blueprint.layer == &"focal", "only focal shoots")
			_check(view.roots.size() in [2, 3, 4] and view._stamps.size() == view.roots.size() * 4,
				"each colony shares atlas plants, two tufts and one shadow per root")
			for item in view._stamps:
				_check(item.use_parent_material and item.texture.atlas == BotanicalAtlas.SHEET, "one batch")
			if view.unfurl >= 1:
				for root in view.roots:
					_check(view.hit_at(Vector2(root.x, root.y) + Vector2.UP * 14 * root.z), "inspect every shoot")
		var recent := 0
		for id in model.cluster_ids():
			if model.cluster_growth(id) * GardenModel.STEP_SECONDS < BankFeedback.TRAIL_SECONDS:
				recent += 1
		_check(bank._feedback._trails.size() == recent, "only recent weaves show a trail after catch-up")
		if copy != null:
			for i in 480:
				_check(copy.advance_step(), "advance reopened bank")
			_check(GardenSnapshot.to_json(copy) == GardenSnapshot.to_json(model), "same renewal after replay")
		_check(model.plant_ids().size() == 4 and model.cluster_ids().size() > 2, "no autonomous bloom cloning")
		if expected.is_empty():
			expected = GardenSnapshot.to_json(model)
		_check(GardenSnapshot.to_json(model) == expected, "matching bank at %d FPS (0 for hitches)" % fps)
		bank.free()


func _shade_journey() -> void:
	var bank := _bank()
	var model := bank.model
	_click(bank.flora.source_anchor("seed"))
	_click(SHORE)
	_play(bank, 13.5, 0)
	_click(bank.flora.source_anchor("grown/2"))
	_click(PondBank.BROADLEAF)
	# Release the drain so the inland blooms can saturate and feed their visitors.
	_click(MOVE)
	_click(SHORE)
	_click(Vector2(454, 196))
	_move(Vector2(685, 150))
	_check(model.plant_by_id("tree").awake and model.shore_contacts().is_empty(), "awake, inland pair")
	_play(bank, 120, 0)
	var young := model.plant_by_id("tree")
	_check(young.vine_light > 0 and young.vine_steps == 0 and young.vine_kind.is_empty(),
		"two minutes of connected light still show young bark")
	_play(bank, 180, 0)
	var tree := model.plant_by_id("tree")
	var view := bank.flora.view_for("tree") as BroadleafView
	_check(tree.vine_steps == 1 and view.vine_steps == tree.vine_steps
		and model.plant_ids().size() == 3 and model.knows(tree.vine_kind), "natural vine progression")
	var shade := false
	for id in model.cluster_ids():
		if model.cluster_by_id(id).zone == Botany.SHADE:
			shade = true
	_check(shade, "inland woodland emerges from starter materials")
	_move(PondBank.BROADLEAF)
	_check(bank.interaction.observation.contains(Botany.NAMES[tree.vine_kind]), "inspect a clothed tree")
	_click(BOOK)
	_check(tree.vine_kind in bank.guide._entries, "Book includes climber")
	_escape()
	_click(COMPOST)
	_click(PondBank.BROADLEAF)
	_check(bank.guide._text.contains("climbing vine"), "compost loss includes the vine")
	_click(CONFIRM)
	var restored := GardenSnapshot.restore(JSON.parse_string(GardenSnapshot.to_json(model)), bank.ground)
	_check(restored != null and restored.plant_by_id("tree") == null and restored.knows(tree.vine_kind)
		and restored.cluster_ids() == model.cluster_ids(), "Book survives compost and reload")
	bank.free()


func _shore_donor() -> void:
	var bank := _bank()
	_click(bank.flora.source_anchor("seed"))
	_click(SHORE)
	_play(bank, 13.5, 0)
	_click(bank.flora.source_anchor("grown/2"))
	_click(PondBank.BROADLEAF)
	_play(bank, 50, 0)
	var model := bank.model
	_check(model.shore_contact("seed").is_finite() and model.cluster_ids().size() >= 2,
		"the connected shore drain no longer strands every visitor")
	for id in model.cluster_ids():
		var patch := model.cluster_by_id(id)
		_check(patch.charge >= WalkerState.MIN_CHARGE and patch.charge < WalkerState.CAPACITY,
			"natural patch retains the real partial charge")
		var view := bank.flora.view_for(id) as UndergrowthView
		_check(bank.carpet.revisions > 0 and view.radius > 4 and view.is_visible_in_tree()
			and not patch.accent and view.roots.size() >= 2 and view._stamps.size() == view.roots.size()
			and view.unfurl == 1.0 and view._stamps[0].texture.atlas == BotanicalAtlas.SHEET
			and not model.knows(patch.matrix_kind), "dim shore seeds grow real cover without a discovery")
	bank.free()


func _book_pages() -> void:
	var bank := _bank()
	for kind in Botany.NAMES:
		bank.model.discover(kind)
	bank._sync(true)
	var before := GardenSnapshot.capture(bank.model)
	_click(BOOK)
	var guide := bank.guide
	_check(guide._entries.size() == Botany.NAMES.size() and guide._back.disabled, "first page")
	var last := ceili(float(Botany.NAMES.size()) / FieldGuide.PAGE_SIZE) - 1
	for i in last:
		_click(Vector2(1068, 548))
		_check(guide._page == i + 1 and guide._book.visible, "turn page")
	_click(Vector2(1068, 548))
	_check(guide._page == last and guide._next.disabled, "final page")
	_click(Vector2(786, 548))
	_check(guide._page == last - 1 and not guide._next.disabled, "previous")
	_click(FOLD)
	_check(guide.collapsed and not guide._book.visible and bank.interaction.tool == Tool.NEUTRAL, "fold Book")
	_click(TAB)
	_click(BOOK)
	_check(guide._page == 0, "reopen at first page")
	_click(bank.flora.source_anchor("seed"))
	_check(bank.interaction.tool == Tool.NEUTRAL and bank.interaction.selected_id.is_empty()
		and GardenSnapshot.capture(bank.model) == before, "outside press closes without selecting or mutating")
	bank.free()
