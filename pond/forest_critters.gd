extends Node2D

enum Antic { NONE, FROG, FISH }

const FROG: Texture2D = preload("res://placeholder_art/forest_frog.svg")
const FISH: Texture2D = preload("res://placeholder_art/forest_glowfish.svg")
const ANTIC_DURATION: float = 2.5

var forest: Node2D
var _pond_life: PondLife
var _rng := RandomNumberGenerator.new()
var _wait: float = 0.0
var _time: float = 0.0
var _antic_time: float = 0.0
var _antic: Antic = Antic.NONE
var _next: Antic = Antic.FROG
var _frog_present: bool = true
var _was_active: bool = false
var _mote: GradientTexture2D


func _ready() -> void:
	_pond_life = forest.pond.get_node("PondLife") as PondLife
	_rng.seed = hash(forest.pond.global_position)
	_wait = _rng.randf_range(20.0, 40.0)
	_mote = LightWeb.make_mote_texture()


func _process(delta: float) -> void:
	var active: bool = _pond_life.is_awake and forest._near_trees.size() >= 2
	if not active:
		if _was_active:
			_antic = Antic.NONE
			_frog_present = true
			_wait = _rng.randf_range(20.0, 40.0)
			queue_redraw()
		_was_active = false
		return
	_was_active = true
	_time += delta
	if _antic == Antic.NONE:
		_wait -= delta
		if _wait <= 0.0:
			_antic = _next
			_next = Antic.FISH if _next == Antic.FROG else Antic.FROG
			_antic_time = 0.0
	else:
		_antic_time += delta
		if _antic_time >= ANTIC_DURATION:
			if _antic == Antic.FROG:
				_frog_present = not _frog_present
			_antic = Antic.NONE
			_wait = _rng.randf_range(20.0, 40.0)
	queue_redraw()


func _draw() -> void:
	if not _was_active:
		return
	var fish_spot := Vector2(sin(_time * 0.32) * 70.0, sin(_time * 0.5) * 12.0)
	# The artwork faces right; mirror it while the idle path heads left.
	var fish_facing := 1.0 if cos(_time * 0.32) >= 0.0 else -1.0
	if _antic == Antic.FISH:
		var phase := clampf(_antic_time / ANTIC_DURATION, 0.0, 1.0)
		fish_spot = Vector2(lerpf(-30.0, 30.0, phase), -18.0 * sin(PI * phase))
		fish_facing = 1.0
	draw_texture_rect(_mote, Rect2(fish_spot - Vector2(25, 16), Vector2(50, 32)), false, Color(0.55, 0.95, 1.0, 0.3))
	draw_set_transform(fish_spot, 0.0, Vector2(fish_facing, 1.0))
	draw_texture_rect(FISH, Rect2(Vector2(-16, -10), Vector2(32, 20)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _frog_present or _antic == Antic.FROG:
		var frog_spot := Vector2(-145, 42)
		var alpha := 1.0
		if _antic == Antic.FROG:
			var phase := clampf(_antic_time / ANTIC_DURATION, 0.0, 1.0)
			var travel := phase if _frog_present else 1.0 - phase
			frog_spot += Vector2(-30.0 * travel, -16.0 * sin(PI * phase))
			alpha = 1.0 - smoothstep(0.7, 1.0, travel)
		draw_texture_rect(FROG, Rect2(frog_spot - Vector2(16, 20), Vector2(32, 24)), false, Color(1, 1, 1, alpha))
