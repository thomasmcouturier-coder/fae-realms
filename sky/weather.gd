class_name Weather
extends Node2D
## Brings a gentle storm now and then. Rain helps young plants, and lightning only
## visits awake trees and seed rings. Nothing is ever damaged.

signal storm_gathering
signal storm_started
signal storm_ended
signal lightning_struck(tree: SanctuaryTree)
signal ring_struck(ring: Node2D)
signal cocoon_struck(cocoon: Node2D)

enum Phase { CALM, GATHERING, STORM, CLEARING }

@export var pond: Node2D
## Knows whether a cocoon is waiting to be woken.
var lanternwings: Node
## Seconds of calm between two storms.
@export var calm_min: float = 70.0
@export var calm_max: float = 140.0
## How long the sky darkens as a sign before the rain.
@export var gathering_duration: float = 12.0
@export var storm_duration: float = 30.0
@export var clearing_duration: float = 10.0
@export_range(0.0, 0.8, 0.05) var storm_darkness: float = 0.35

const BOLT_TIME: float = 1.8
const TREE_TOP := Vector2(0, -205)

var phase: Phase = Phase.CALM
## How hard it rains, from 0 to 1.
var rain: float = 0.0
var _darkness: float = 0.0
var _phase_left: float = 0.0
var _strike_left: float = 0.0
var _time: float = 0.0
var _bolt := PackedVector2Array()
var _bolt_age: float = BOLT_TIME
var _mote_texture: GradientTexture2D
var _rng := RandomNumberGenerator.new()
## Random place, starting height and depth of every raindrop.
var _drops: Array[Vector3] = []


func _ready() -> void:
	_rng.randomize()
	for index in range(150):
		_drops.append(Vector3(_rng.randf(), _rng.randf(), _rng.randf()))
	_mote_texture = LightWeb.make_mote_texture()
	_phase_left = _rng.randf_range(calm_min, calm_max)


func _process(delta: float) -> void:
	advance(delta)
	if _darkness > 0.0 or _bolt_age < BOLT_TIME:
		queue_redraw()


func advance(delta: float) -> void:
	_time += delta
	_bolt_age += delta
	_phase_left -= delta
	if _phase_left <= 0.0:
		_start_phase((phase + 1) % Phase.size() as Phase)
	var is_dark := phase == Phase.GATHERING or phase == Phase.STORM
	_darkness = move_toward(_darkness, storm_darkness if is_dark else 0.0, delta * storm_darkness / (gathering_duration if is_dark else clearing_duration))
	rain = move_toward(rain, 1.0 if phase == Phase.STORM else 0.0, delta / 4.0)
	if phase == Phase.STORM:
		_strike_left -= delta
		if _strike_left <= 0.0:
			_strike_left = _rng.randf_range(6.0, 9.0)
			_strike()


## How much of the sky is hidden by storm clouds, from 0 to 1.
func cloud_cover() -> float:
	return _darkness / storm_darkness if storm_darkness > 0.0 else rain


func _start_phase(next: Phase) -> void:
	phase = next
	match phase:
		Phase.CALM:
			_phase_left = _rng.randf_range(calm_min, calm_max)
			queue_redraw()
		Phase.GATHERING:
			_phase_left = gathering_duration
			storm_gathering.emit()
		Phase.STORM:
			_phase_left = storm_duration
			_strike_left = 5.0
			storm_started.emit()
		Phase.CLEARING:
			_phase_left = clearing_duration
			storm_ended.emit()


## A gift on an altar and then a waiting cocoon are always answered first.
## Otherwise every seed ring gets the same chance as every awake tree.
func _strike() -> void:
	var rings := get_tree().get_nodes_in_group("seed_rings").filter(func(ring: Node) -> bool: return not ring.is_queued_for_deletion())
	for ring in rings:
		if ring.gift:
			_strike_ring(ring)
			return
	var cocoon: Node2D = lanternwings.waking_cocoon() if lanternwings != null else null
	var trees := get_tree().get_nodes_in_group("awake_trees").size()
	if cocoon == null and not rings.is_empty():
		var pick := _rng.randi_range(0, rings.size() + trees - 1)
		if pick < rings.size():
			_strike_ring(rings[pick])
			return
	var target: SanctuaryTree = cocoon.tree if cocoon != null else _choose_lightning_tree()
	if target == null:
		return
	target.receive_lightning()
	_show_lightning_at(to_local(target.global_position) + TREE_TOP)
	lightning_struck.emit(target)
	if cocoon != null:
		cocoon_struck.emit(cocoon)


func _strike_ring(ring: Node2D) -> void:
	_show_lightning_at(to_local(ring.global_position))
	ring_struck.emit(ring)


## The tree with the least charge attracts the lightning, so every awake tree gets a turn.
func _choose_lightning_tree() -> SanctuaryTree:
	var target: SanctuaryTree = null
	for node in get_tree().get_nodes_in_group("awake_trees"):
		if node is SanctuaryTree and (target == null or node.charge < target.charge):
			target = node
	return target


func _show_lightning_at(local_position: Vector2) -> void:
	_bolt = _make_bolt(local_position)
	_bolt_age = 0.0


func _make_bolt(end: Vector2) -> PackedVector2Array:
	var start := Vector2(end.x + _rng.randf_range(-70.0, 70.0), -30.0)
	var points := PackedVector2Array([start])
	var steps := maxi(3, int(start.distance_to(end) / 18.0))
	for step in range(1, steps):
		points.append(start.lerp(end, float(step) / steps) + Vector2(_rng.randf_range(-11.0, 11.0), 0.0))
	points.append(end)
	return points


func _draw() -> void:
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	if _darkness > 0.0:
		draw_rect(view, Color(0.07, 0.09, 0.22, _darkness))
	if rain > 0.0:
		_draw_rain(view)
	if _bolt_age < BOLT_TIME:
		_draw_bolt()


func _draw_rain(view: Rect2) -> void:
	for drop in _drops:
		var depth := drop.z
		var fall := fposmod(_time * (0.75 + 0.45 * depth) + drop.y, 1.0)
		var spot := view.position + Vector2(drop.x * (view.size.x + 80.0) - 50.0 * fall, fall * (view.size.y + 40.0) - 20.0)
		draw_line(spot, spot + Vector2(-1.6, 16.0) * (0.6 + 0.5 * depth), Color(0.78, 0.86, 1.0, rain * (0.14 + 0.2 * depth)), 1.2, true)
	if not is_instance_valid(pond):
		return
	for index in range(14):
		var life := _time * 0.9 + index * 0.37
		# Each ring moves to a new place every time it starts again.
		var turn := floorf(life) * 1.7 + index * 2.399963
		var center := to_local(pond.global_position) + Vector2.from_angle(turn) * Vector2(135, 36) * sqrt(fposmod(turn * 0.618034, 1.0))
		var grown := fposmod(life, 1.0)
		var ring := PackedVector2Array()
		for step in range(17):
			ring.append(center + Vector2.from_angle(TAU * step / 16.0) * Vector2(13, 4) * grown)
		draw_polyline(ring, Color(0.85, 0.93, 1.0, 0.5 * rain * (1.0 - grown)), 1.0, true)


## Lightning glows and fades slowly in one place. The screen never flashes.
func _draw_bolt() -> void:
	var glow := smoothstep(0.0, 0.2, _bolt_age) * (1.0 - smoothstep(0.4, BOLT_TIME, _bolt_age))
	draw_polyline(_bolt, Color(0.72, 0.66, 1.0, 0.12 * glow), 12.0, true)
	draw_polyline(_bolt, Color(0.8, 0.76, 1.0, 0.3 * glow), 5.0, true)
	draw_polyline(_bolt, Color(1.0, 0.98, 1.0, 0.85 * glow), 1.6, true)
	var size := Vector2(190, 130)
	draw_texture_rect(_mote_texture, Rect2(_bolt[-1] - size * 0.5, size), false, Color(0.85, 0.8, 1.0, 0.5 * glow))
