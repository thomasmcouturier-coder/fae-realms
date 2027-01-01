class_name BankInteraction
extends Control
## Transparent garden-sized input surface. Godot supplies bank-local GUI coordinates.
## The only lasting effects of a click are a model command or deliberate discovery.

signal planted(origin: Vector2, root: Vector2)

const Tool := FieldGuide.Tool
const Task := FieldGuide.Task
const Observation := preload("res://src/ui_guide/observation.gd")

var tool := Tool.NEUTRAL
var task := Task.AWAKEN
var pointer := Vector2.INF
var hovered := ""
var selected_kind := ""
var selected_id: String:
	get:
		return _plan.source_id if _plan != null else ""
var marked_root := Vector2.INF
var relay_root := Vector2.INF
var relay_targets := PackedVector2Array()
var _relay_id := ""
var preview: GardenModel.ActionResult
var anticipated := Vector2.INF
var filter_kind := ""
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
var _observed_id := ""
var _time := 0.0
var _notice_until := 0.0


func bind(model: GardenModel, ground: GardenGround, flora: FloraRenderer, guide: FieldGuide) -> void:
	_model = model
	_ground = ground
	_flora = flora
	_guide = guide
	guide.observe.connect(choose.bind(Tool.OBSERVE))
	guide.plant.connect(choose.bind(Tool.PLANT))
	guide.book.connect(choose.bind(Tool.BOOK))
	guide.tend.connect(choose.bind(Tool.TEND))
	guide.task_requested.connect(_choose_task)
	guide.confirm.connect(_confirm_compost)
	guide.cancel.connect(cancel)
	guide.filter_requested.connect(_filter)
	guide.fold.connect(_fold)
	mouse_exited.connect(leave)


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
		if tool == Tool.TEND:
			if task == Task.AWAKEN:
				if hit.kind == "dew" or (_plan != null and _flora.view_for(hit.id) is BroadleafView):
					hits.append(hit)
			elif hit.owner_id.is_empty() and hit.id != GardenModel.STARTER_ROOT:
				hits.append(hit)
			continue
		# Before placement Shift can reach a physical source through the canopy.
		# With a planting plan it already means bare ground, even under that seed.
		if hit.covered and tool != Tool.PLANT and hit.id != selected_id and not _through:
			continue
		# A direct selection stays neutral. Any other exposed material can
		# replace it, including a bead over otherwise plantable ground.
		if tool == Tool.PLANT:
			if GardenGround.radius(hit.kind) <= 0 or (filter_kind != "" and hit.kind != filter_kind):
				continue
		elif _plan != null and hit.owner_id.is_empty():
			if not offering or not _flora.view_for(hit.id) is BroadleafView:
				continue
		hits.append(hit)
	hits.sort_custom(_before)
	return hits


func cycle(direction: int) -> void:
	var ids: Array[String] = []
	for hit in _candidates():
		if not hit.owner_id.is_empty() or tool == Tool.TEND or _plan is GardenModel.Awakening:
			ids.append(hit.id)
	if ids.size() >= 2:
		_cycled = ids[posmod(ids.find(hovered) + direction, ids.size())]
		_cycle_point = pointer
		_resolve()


func _pick() -> String:
	var hits := _candidates()
	if hits.is_empty():
		return _flora.cluster_at(pointer) if tool == Tool.OBSERVE else ""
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
	if tool == Tool.OBSERVE and hovered != old and (_flora.has_cluster(hovered) or _flora.has_cluster(old)):
		_update_guide()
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
	if not _observed_id.is_empty():
		observation = Observation.subject(_model, _observed_id)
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
	var highlight := ""
	if tool == Tool.PLANT:
		highlight = "*" if filter_kind.is_empty() else filter_kind
	elif tool == Tool.TEND and task == Task.AWAKEN:
		highlight = "dew"
	marked_root = Vector2.INF
	if _plan is GardenModel.Awakening:
		marked_root = relay_root
	elif tool == Tool.TEND:
		var editing := _plan is GardenModel.Transplant or _plan is GardenModel.Compost
		var view := _flora.view_for(selected_id if editing else hovered)
		if view is FlowerView or view is BroadleafView:
			marked_root = view.position
	_flora.focus(hovered, selected_id, highlight)


func _update_guide() -> void:
	var available := _flora.visible_kinds()
	if filter_kind not in available:
		filter_kind = ""
	var reading := _tend_text() if tool == Tool.TEND else observation
	if tool == Tool.OBSERVE and _flora.has_cluster(hovered):
		reading = Observation.subject(_model, hovered)
	if tool == Tool.NEUTRAL and _plan is GardenModel.Awakening and not _guide.collapsed:
		reading = "Spend this bead to wake a broadleaf.\nTouch the golden roots of a sleeping tree."
		if not _flora.has_sleeping_tree():
			reading = "No sleeping broadleaf is ready.\nLet a sapling grow before offering dew."
	_guide.show_state(tool, filter_kind, available, _model.discoveries(),
		notice if not notice.is_empty() else reading, task, _plan is GardenModel.Compost, _review)


func _reset() -> void:
	_clear_relay()
	_plan = null
	_review = false
	marked_root = Vector2.INF
	task = Task.AWAKEN
	selected_kind = ""
	tool = Tool.NEUTRAL
	filter_kind = ""
	_observed_id = ""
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


func _filter(kind: String) -> void:
	grab_focus()
	leave()
	filter_kind = "" if kind == filter_kind else kind
	_update_guide()


func _fold() -> void:
	grab_focus()
	leave()
	_guide.collapsed = not _guide.collapsed
	if tool in [Tool.PLANT, Tool.BOOK]:
		tool = Tool.NEUTRAL
	filter_kind = ""
	observation = ""
	_observed_id = ""
	_update_guide()


func _lost_source() -> void:
	var cluster := _model.cluster_by_id(selected_id)
	_reset()
	notice = "It has left its resting place."
	if cluster != null:
		notice = "The seed has woven " + Botany.NAMES[cluster.kind] + "."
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
	if tool == Tool.TEND or (_plan is GardenModel.Awakening and (source == null or source.kind == "dew")):
		_tend()
		_update_guide()
		return
	if hovered == selected_id and _plan != null:
		cancel()
		return
	if tool == Tool.NEUTRAL and source != null and source.kind == "dew":
		_reset()
		_plan = _model.plan_awakening(source.id)
	elif tool != Tool.OBSERVE and source != null and GardenGround.radius(source.kind) > 0:
		_reset()
		# Capture ownership exactly once per deliberate selection, including a switch.
		_plan = _model.plan_planting(source.id, pointer)
		selected_kind = source.kind
		_resolve()
	elif _plan != null:
		_place()
	elif tool == Tool.PLANT:
		cancel()
		return
	else:
		notice = ""
		_observed_id = hovered
		observation = Observation.subject(_model, hovered)
		var plant := _model.plant_by_id(hovered)
		if source != null:
			_model.discover(source.kind)
		elif plant != null:
			_model.discover(plant.kind)
		elif tool == Tool.OBSERVE and hovered.is_empty():
			observation = Observation.terrain(_ground, pointer)
	_update_guide()


func _stale() -> bool:
	return _plan != null and _model.preview(_plan).reason == &"source_unavailable"


func _choose_task(next: FieldGuide.Task) -> void:
	grab_focus()
	leave()
	_reset()
	tool = Tool.TEND
	task = next
	_update_guide()


func _tend_text() -> String:
	if task == Task.AWAKEN:
		if _plan == null:
			return "Choose a dew bead on a leaf"
		if not _flora.has_sleeping_tree():
			return "No mature sleeping tree is ready"
		return "Spend this bead at a sleeping tree’s roots"
	if task == Task.TRANSPLANT:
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
	if task == Task.AWAKEN:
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
	elif task == Task.TRANSPLANT:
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
		if not moving:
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
