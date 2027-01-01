class_name BankInteraction
extends Control
## Transparent garden-sized input surface. Godot supplies bank-local GUI coordinates.
## The only lasting effects of a click are a model command or deliberate discovery.

signal planted(origin: Vector2, root: Vector2)
signal walk_preview_changed(walk: WalkPreview)

const Tool := FieldGuide.Tool
const Observation := preload("res://src/ui_guide/observation.gd")

var tool := Tool.NEUTRAL
var pointer := Vector2.INF
var hovered := ""
var selected_kind := ""
var fauna: FaunaView
var planting_triangle: PackedVector2Array:
	get:
		return _model.sanctuary.triangle(_model) if selected_kind == GardenSanctuary.SEED else PackedVector2Array()
var selected_id: String:
	get:
		return _plan.source_id if _plan != null else ""
var marked_root := Vector2.INF
var relay_root := Vector2.INF
var relay_targets := PackedVector2Array()
var _relay_id := ""
var walk_preview: WalkPreview:
	set(value):
		if walk_preview != value:
			walk_preview = value
			walk_preview_changed.emit(value)
var preview: GardenModel.ActionResult
var anticipated := Vector2.INF
var observation := ""
var notice := ""

var _model: GardenModel
var _ground: GardenGround
var _flora: FloraRenderer
var _guide: FieldGuide
var _plan: GardenModel.Action
var _review := false
var _through := false
var _cycled := ""
var _cycle_point := Vector2.INF
var _time := 0.0
var _notice_until := 0.0


func bind(model: GardenModel, ground: GardenGround, flora: FloraRenderer, guide: FieldGuide) -> void:
	var rebound := _model != null
	_model = model
	_ground = ground
	_flora = flora
	_guide = guide
	if rebound:
		_reset()
		pointer = Vector2.INF
		hovered = ""
		return
	guide.action.connect(choose)
	guide.confirm.connect(_confirm_compost)
	guide.cancel.connect(cancel)
	guide.fold.connect(_fold)
	mouse_exited.connect(leave)


# A hold can also be cancelled while the pointer is over a guide control.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if has_focus() and is_visible_in_tree() and (_plan != null or tool != Tool.NEUTRAL):
			cancel()
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not can_process() or _model == null:
		return
	if event is InputEventMouseMotion:
		point(event.position, event.shift_pressed)
	elif event is InputEventMouseButton and event.pressed:
		point(event.position, event.shift_pressed)
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				grab_focus()
				press()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				cycle(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		accept_event()
	elif event is InputEventKey and not event.echo:
		if event.keycode == KEY_ESCAPE and event.pressed:
			cancel()
			accept_event()
		elif event.keycode == KEY_SHIFT:
			point(pointer, event.pressed)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_WM_MOUSE_EXIT, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		leave()


func leave() -> void:
	point(Vector2.INF)


func point(spot: Vector2, through := false) -> void:
	if not Rect2(Vector2.ZERO, size).has_point(spot):
		spot = Vector2.INF
	if not spot.is_finite() or spot.distance_to(_cycle_point) > 4:
		_cycled = ""
	pointer = spot
	_through = through
	_resolve()


func _before(a: FloraRenderer.Target, b: FloraRenderer.Target) -> bool:
	if a.owner_id.is_empty() != b.owner_id.is_empty():
		return not a.owner_id.is_empty()
	if a.owner_id.is_empty() and a.depth != b.depth:
		return a.depth > b.depth
	if a.direct != b.direct:
		return a.direct
	if a.distance != b.distance:
		return a.distance < b.distance
	if a.depth != b.depth:
		return a.depth > b.depth
	return a.id < b.id


func _candidates() -> Array[FloraRenderer.Target]:
	var hits: Array[FloraRenderer.Target] = []
	if tool == Tool.BOOK or not pointer.is_finite() or (_through and _plan is GardenModel.Placement):
		return hits
	if _plan is GardenModel.Transplant or _plan is GardenModel.Compost:
		return hits
	var offering := _plan is GardenModel.Awakening
	for hit in _flora.targets_at(pointer, hovered, offering):
		if tool in [Tool.MOVE, Tool.COMPOST]:
			if hit.owner_id.is_empty() and hit.id != GardenModel.STARTER_ROOT:
				hits.append(hit)
			continue
		# Before placement Shift can reach a physical source through the canopy.
		# With a planting plan it already means bare ground, even under that seed.
		if hit.covered and hit.id != selected_id and not _through:
			continue
		# A direct selection stays neutral. Any other exposed material can
		# replace it, including a bead over otherwise plantable ground.
		if _plan != null and hit.owner_id.is_empty():
			if not offering or not _flora.view_for(hit.id) is BroadleafView:
				continue
		hits.append(hit)
	hits.sort_custom(_before)
	return hits


func cycle(direction: int) -> void:
	var ids: Array[String] = []
	for hit in _candidates():
		if not hit.owner_id.is_empty() or tool in [Tool.MOVE, Tool.COMPOST] or _plan is GardenModel.Awakening:
			ids.append(hit.id)
	if ids.size() >= 2:
		_cycled = ids[posmod(ids.find(hovered) + direction, ids.size())]
		_cycle_point = pointer
		_resolve()


func _pick() -> String:
	if selected_kind == GardenSanctuary.SEED:
		return "" # All clicks test the root, including those beneath another attachment.
	if tool == Tool.NEUTRAL and _plan == null and fauna != null and fauna.hit_at(pointer) and not _through:
		return GardenSanctuary.KIARA
	var hits := _candidates()
	if hits.is_empty():
		if tool == Tool.NEUTRAL and _plan == null and pointer.is_finite():
			return _flora.cluster_at(pointer)
		return ""
	var best := hits[0]
	for hit in hits:
		if hit.id == _cycled:
			return hit.id
		# A little hysteresis between equally good moving targets. A direct hit wins.
		if hit.id == hovered and hit.direct == best.direct and not hit.owner_id.is_empty():
			if hit.distance < best.distance + 2.0:
				best = hit
	return best.id


func _resolve() -> void:
	var old := hovered
	hovered = _pick()
	if hovered != old:
		_update_guide()
	if not observation.is_empty():
		_guide.place_card(pointer)
	preview = null
	anticipated = Vector2.INF
	if _plan is GardenModel.Awakening:
		_model.aim_awakening(_plan, hovered)
		var result := _model.preview(_plan)
		if result.reason == &"source_unavailable":
			_lost_source()
		elif not result.accepted:
			_clear_relay()
		elif hovered != _relay_id:
			_relay_id = hovered
			relay_root = _model.plant_by_id(hovered).position
			relay_targets = _model.preview_relay(_plan)
		return
	if not _plan is GardenModel.Placement or not pointer.is_finite() or not hovered.is_empty():
		return
	_plan.position = pointer
	preview = _model.preview(_plan)
	if preview.reason == &"source_unavailable":
		_lost_source()
	elif preview.accepted and selected_kind in ["red", "moonbell"]:
		anticipated = CircuitGraph.contact_at(_ground, pointer, GardenGround.radius(selected_kind))


func _clear_relay() -> void:
	_relay_id = ""
	relay_root = Vector2.INF
	relay_targets = PackedVector2Array()


## Called on the bank's committed publications, even with the pointer over the guide.
func sync() -> void:
	_clear_relay()
	if _stale():
		_lost_source()
	elif _plan is GardenModel.Compost and _model.preview(_plan).reason == &"losses_changed":
		_refresh_losses()
	_update_guide()


func present(time: float) -> void:
	_time = time
	if not notice.is_empty() and time >= _notice_until:
		notice = ""
		_update_guide()
	if pointer.is_finite():
		if get_viewport().gui_get_hovered_control() != self:
			leave()
		else:
			_resolve()
	marked_root = Vector2.INF
	if _plan is GardenModel.Awakening:
		marked_root = relay_root
	elif tool in [Tool.MOVE, Tool.COMPOST]:
		var editing := _plan is GardenModel.Transplant or _plan is GardenModel.Compost
		var view := _flora.view_for(selected_id if editing else hovered)
		if view is FlowerView or view is BroadleafView or view is PineView:
			marked_root = view.position
	_flora.focus(hovered, selected_id)


func _update_guide() -> void:
	# _resolve only refreshes the reading when the resolved hit changes. sync()
	# refreshes it on publication, even if the seed is still under the pointer.
	var inspect := tool == Tool.NEUTRAL and _plan == null and not hovered.is_empty()
	walk_preview = _model.preview_walk(hovered) if inspect else null
	observation = ""
	var reading := notice
	if tool in [Tool.MOVE, Tool.COMPOST]:
		reading = _edit_text()
	elif _plan is GardenModel.Awakening and notice.is_empty():
		reading = "Spend this bead to wake a broadleaf.\nTouch the golden roots of a sleeping tree."
		if not _flora.has_sleeping_tree():
			reading = "No sleeping broadleaf is ready.\nLet a sapling grow before offering dew."
	elif inspect:
		observation = Observation.subject(_model, hovered, walk_preview)
		if not observation.is_empty():
			reading = observation
	_guide.show_state(tool, _model.discoveries(), reading, _plan is GardenModel.Compost,
		_review, pointer if not observation.is_empty() else Vector2.INF, walk_preview)


func _reset() -> void:
	walk_preview = null
	_clear_relay()
	_plan = null
	_review = false
	marked_root = Vector2.INF
	selected_kind = ""
	tool = Tool.NEUTRAL
	observation = ""
	notice = ""
	_cycled = ""
	preview = null
	anticipated = Vector2.INF


func cancel() -> void:
	_reset()
	_resolve()
	_update_guide()


func choose(next: FieldGuide.Tool) -> void:
	grab_focus()
	leave()
	var same := tool == next
	_reset()
	if not same:
		tool = next
	_update_guide()


func _fold() -> void:
	grab_focus()
	leave()
	_guide.collapsed = not _guide.collapsed
	if tool == Tool.BOOK:
		tool = Tool.NEUTRAL
	observation = ""
	_update_guide()


func seed_returned() -> void:
	_reset()
	notice = "The seed returned to the pond."
	_notice_until = _time + 2.25


func _lost_source() -> void:
	var cluster := _model.cluster_by_id(selected_id)
	_reset()
	notice = "It has left its resting place."
	if cluster != null:
		notice = "The seed has woven " + Botany.NAMES.get(cluster.kind, "soft ground cover") + "."
	_notice_until = _time + 2.25
	_update_guide()


func press() -> void:
	if not pointer.is_finite() or not can_process():
		return
	if tool == Tool.BOOK:
		cancel()
		return
	if _stale():
		_lost_source()
		return
	var source := _model.source_by_id(hovered)
	if tool in [Tool.MOVE, Tool.COMPOST] or (_plan is GardenModel.Awakening and (source == null or source.kind == "dew")):
		_tend()
		_update_guide()
		return
	if hovered == selected_id and _plan != null:
		cancel()
		return
	if tool == Tool.NEUTRAL and source != null and source.kind == "dew":
		_reset()
		_plan = _model.plan_awakening(source.id)
	elif source != null and (source.kind == GardenSanctuary.SEED or GardenGround.radius(source.kind) > 0):
		_reset()
		# Capture ownership exactly once per deliberate selection, including a switch.
		_plan = _model.plan_planting(source.id, pointer)
		selected_kind = source.kind
		_resolve()
	elif _plan != null:
		_place()
	else:
		notice = ""
		var plant := _model.plant_by_id(hovered)
		if plant != null:
			_model.discover(plant.kind)
		elif hovered.is_empty():
			notice = Observation.terrain(_ground, pointer)
			_notice_until = _time + 2.25
	_update_guide()


func _stale() -> bool:
	return _plan != null and _model.preview(_plan).reason == &"source_unavailable"


func _edit_text() -> String:
	if tool == Tool.MOVE:
		return "Choose a plant to move" if _plan == null else "Choose new soil. All attachments travel too."
	if _plan == null:
		return "Choose a plant to review its loss"
	return Observation.losses(_model, _plan, _review)


func _tend() -> void:
	if _plan is GardenModel.Compost:
		return
	if _plan is GardenModel.Transplant:
		_place()
		return
	if hovered.is_empty():
		return
	if _plan is GardenModel.Awakening:
		if hovered == selected_id:
			cancel()
		elif _model.source_by_id(hovered) != null:
			notice = ""
			_clear_relay()
			_plan = _model.plan_awakening(hovered)
		elif not _touching_roots():
			notice = "Touch the roots at the foot of the tree."
			_notice_until = _time + 1.5
		elif _commit():
			_model.discover("dew")
			notice = "The sleeping roots stir.\nThey carry light between plants now."
			_notice_until = _time + 3.5
		elif _plan != null:
			notice = "Only mature sleeping broadleaves can wake"
			_notice_until = _time + 2.25
	elif tool == Tool.MOVE:
		selected_kind = _model.plant_by_id(hovered).kind
		_plan = _model.plan_transplant(hovered, pointer)
		_resolve()
	else:
		_plan = _model.plan_compost(hovered)
		_guide.collapsed = false
		_resolve()


func _touching_roots() -> bool:
	var tree := _flora.view_for(hovered) as BroadleafView
	return tree != null and tree.root_hit(pointer - tree.position)


func _refresh_losses() -> void:
	_plan = _model.plan_compost(selected_id)
	_review = true


func _confirm_compost() -> void:
	if not _plan is GardenModel.Compost or not can_process():
		return
	if _stale():
		_lost_source()
		return
	if _model.preview(_plan).reason == &"losses_changed":
		_refresh_losses()
	elif _review:
		_review = false
	else:
		_plan.confirmed = true
		if not _commit() and _plan != null:
			_refresh_losses()
	_update_guide()


func _place() -> void:
	var request := _plan as GardenModel.Placement
	var moving := request is GardenModel.Transplant
	var origin := _flora.view_for(selected_id).position if moving else _flora.source_anchor(selected_id)
	var kind := selected_kind
	request.position = pointer
	if _commit():
		if not moving and kind != GardenSanctuary.SEED:
			_model.discover(kind)
		planted.emit(origin, request.position)
	_resolve()


func _commit() -> bool:
	# apply() publishes synchronously. Take the intent out of the active slot so
	# our own successful spend cannot be reported as another owner's intervention.
	var request := _plan
	_plan = null
	var result := _model.apply(request)
	if result.accepted:
		_reset()
	elif result.reason == &"source_unavailable":
		_lost_source()
	else:
		_plan = request
	return result.accepted
