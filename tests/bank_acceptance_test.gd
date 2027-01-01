extends "res://tests/pond_bank_input_test.gd"
## Real input, scene publication and long-running starter gardens for Phase 3B.

const HIGH := Vector2(595, 143)
const BOOK := Vector2(1072, 605)


func _run() -> void:
	_charge_balance()
	_meadow_replay()
	_shade_journey()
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
	for step in 287:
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
	_check(model.cluster_ids().size() == 2, "both terminal stores appear at 71.75 seconds")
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
		_play(bank, 60, fps)
		_check(model.cluster_ids().size() == 2 and model.plant_ids().size() == 4, "first natural pair")
		var layer := bank.get_node("Undergrowth") as Node2D
		_check(layer.y_sort_enabled and layer.get_index() < bank.flora.get_index(), "separate root-sorted cover")
		for id in model.cluster_ids():
			var patch := model.cluster_by_id(id)
			var view := bank.flora.view_for(id) as UndergrowthView
			_check(patch.zone == Botany.MEADOW and model.knows(patch.kind) and view != null
				and view.position == patch.position and view.get_parent() == layer, "meadow publication")
		var saved := GardenSnapshot.to_json(model)
		var copy := GardenSnapshot.restore(JSON.parse_string(saved), bank.ground)
		_check(copy != null and GardenSnapshot.to_json(copy) == saved, "woven bank reopens exactly")
		_play(bank, 120, 0)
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
	_click(TEND)
	_click(MOVE)
	_click(SHORE)
	_click(Vector2(454, 196))
	_move(Vector2(685, 150))
	_check(model.plant_by_id("tree").awake and model.shore_contacts().is_empty(), "awake, inland pair")
	_play(bank, 240, 0)
	var tree := model.plant_by_id("tree")
	var view := bank.flora.view_for("tree") as BroadleafView
	_check(tree.vine_steps == Botany.VINE_STAGES and view.vine_steps == tree.vine_steps
		and model.plant_ids().size() == 3 and model.knows("climbing_ivy"), "natural vine progression")
	var shade := false
	for id in model.cluster_ids():
		if model.cluster_by_id(id).zone == Botany.SHADE:
			shade = true
	_check(shade, "inland woodland emerges from starter materials")
	_click(OBSERVE)
	_click(PondBank.BROADLEAF)
	_check(bank.interaction.observation.contains("Climbing ivy"), "inspect a clothed tree")
	_click(BOOK)
	_check("climbing_ivy" in bank.guide._entries, "Book includes climber")
	_escape()
	_click(TEND)
	_click(COMPOST)
	_click(PondBank.BROADLEAF)
	_check(bank.guide._text.contains("climbing vine"), "compost loss includes the vine")
	_click(CONFIRM)
	var restored := GardenSnapshot.restore(JSON.parse_string(GardenSnapshot.to_json(model)), bank.ground)
	_check(restored != null and restored.plant_by_id("tree") == null and restored.knows("climbing_ivy")
		and restored.cluster_ids() == model.cluster_ids(), "Book survives compost and reload")
	bank.free()


func _book_pages() -> void:
	var bank := _bank()
	for kind in Botany.NAMES:
		bank.model.discover(kind)
	bank._sync(true)
	var before := GardenSnapshot.capture(bank.model)
	_click(BOOK)
	var guide := bank.guide
	_check(guide._entries.size() == 33 and guide._back.disabled, "first page")
	for i in 8:
		_click(Vector2(1068, 548))
		_check(guide._page == i + 1 and guide._book.visible, "turn page")
	_click(Vector2(1068, 548))
	_check(guide._page == 8 and guide._next.disabled, "final partial page")
	_click(Vector2(786, 548))
	_check(guide._page == 7 and not guide._next.disabled, "previous")
	_click(FOLD)
	_check(guide.collapsed and not guide._book.visible and bank.interaction.tool == Tool.NEUTRAL, "fold Book")
	_click(TAB)
	_click(BOOK)
	_check(guide._page == 0, "reopen at first page")
	_click(bank.flora.source_anchor("seed"))
	_check(bank.interaction.tool == Tool.NEUTRAL and bank.interaction.selected_id.is_empty()
		and GardenSnapshot.capture(bank.model) == before, "outside press closes without selecting or mutating")
	bank.free()
