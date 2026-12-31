class_name BankInteraction
extends Control
## Transparent garden-sized input surface. Godot supplies bank-local GUI coordinates.
## The only lasting effects of a click are a model command or deliberate discovery.

signal planted(origin: Vector2, root: Vector2)

enum Tool { NEUTRAL, OBSERVE, PLANT }
const Observation := preload("res://src/ui_guide/observation.gd")

var tool := Tool.NEUTRAL
var pointer := Vector2.INF
var hovered := ""
var selected_kind := ""
var selected_id: String:
	get:
		return _plan.source_id if _plan != null else ""
var preview: GardenModel.ActionResult
var anticipated := Vector2.INF
var filter_kind := ""
var observation := ""
var notice := ""

var _model: GardenModel
var _ground: GardenGround
var _flora: FloraRenderer
var _guide: FieldGuide
var _plan: GardenModel.Planting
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
	if not pointer.is_finite() or (_through and _plan != null):
		return hits
	for hit in _flora.targets_at(pointer, hovered):
		if hit.covered and tool != Tool.PLANT and hit.id != selected_id:
			continue
		if tool == Tool.PLANT or _plan != null:
			if GardenGround.radius(hit.kind) <= 0 or (filter_kind != "" and hit.kind != filter_kind):
				continue
		hits.append(hit)
	hits.sort_custom(_before)
	return hits


func cycle(direction: int) -> void:
	var ids: Array[String] = []
	for hit in _candidates():
		if not hit.owner_id.is_empty():
			ids.append(hit.id)
	if ids.size() >= 2:
		_cycled = ids[posmod(ids.find(hovered) + direction, ids.size())]
		_cycle_point = pointer
		_resolve()


func _pick() -> String:
	var hits := _candidates()
	if hits.is_empty():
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
	hovered = _pick()
	preview = null
	anticipated = Vector2.INF
	if _plan == null or not pointer.is_finite() or not hovered.is_empty():
		return
	_plan.position = pointer
	preview = _model.preview(_plan)
	if preview.reason == &"source_unavailable":
		_lost_source()
	elif preview.accepted and selected_kind in ["red", "moonbell"]:
		anticipated = CircuitGraph.contact_at(_ground, pointer, GardenGround.radius(selected_kind))


## Called on the bank's committed publications, even with the pointer over the guide.
func sync() -> void:
	if _plan != null and _model.preview(_plan).reason == &"source_unavailable":
		_lost_source()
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
	_flora.focus(hovered, selected_id, highlight)


func _update_guide() -> void:
	var available := _flora.visible_kinds()
	if filter_kind not in available:
		filter_kind = ""
	_guide.show_state(tool == Tool.OBSERVE, tool == Tool.PLANT, filter_kind,
		available, _model.discoveries(), observation, notice)


func _reset() -> void:
	_plan = null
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


func choose(next: Tool) -> void:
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
	if tool == Tool.PLANT:
		tool = Tool.NEUTRAL
	filter_kind = ""
	observation = ""
	_observed_id = ""
	_update_guide()


func _lost_source() -> void:
	_reset()
	notice = "It has left its resting place."
	_notice_until = _time + 2.25
	_update_guide()


func press() -> void:
	if not pointer.is_finite() or not can_process():
		return
	if _plan != null and _model.preview(_plan).reason == &"source_unavailable":
		_lost_source()
		return
	if hovered == selected_id and _plan != null:
		cancel()
		return
	var source := _model.source_by_id(hovered)
	if tool != Tool.OBSERVE and source != null and GardenGround.radius(source.kind) > 0:
		_reset()
		# Capture ownership exactly once per deliberate selection, including a switch.
		_plan = _model.plan_planting(source.id, pointer)
		selected_kind = source.kind
		_resolve()
	elif _plan != null:
		_plant()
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


func _plant() -> void:
	# apply() publishes synchronously. Take the intent out of the active slot so
	# our own successful spend cannot be reported as another owner's intervention.
	var request := _plan
	var origin := _flora.source_anchor(request.source_id)
	_plan = null
	request.position = pointer
	var result := _model.apply(request)
	if result.accepted:
		_model.discover(selected_kind)
		_reset()
		planted.emit(origin, request.position)
		_resolve()
	elif result.reason == &"source_unavailable":
		_lost_source()
	else:
		_plan = request
		_resolve()
