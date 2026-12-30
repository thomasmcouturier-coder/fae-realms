extends Node2D
## Three lanternwings wrapped up in the crown of a tree. Something is looking out.

const WingPattern := preload("res://creatures/wing_pattern.gd")

var tree: SanctuaryTree
## The wing numbers of the three lanternwings inside.
var wings: Array = []
## A storm has begun since it was spun, so lightning can wake it.
var ripe: bool = false
var age: float = 0.0


func _ready() -> void:
	_follow_tree()


func _process(delta: float) -> void:
	age += delta
	_follow_tree()
	queue_redraw()


func _follow_tree() -> void:
	if is_instance_valid(tree):
		global_position = tree.global_position + crown(tree)


## Where a cocoon hangs, also for a tree that shows only its mossy roots.
static func crown(on_tree: SanctuaryTree) -> Vector2:
	return Vector2(0, -34) if on_tree.lake_framed() else Vector2(0, -122)


func _draw() -> void:
	var grown := smoothstep(0.0, 5.0, age)
	var breath := 1.0 + 0.07 * sin(age * (4.0 if ripe else 1.6))
	var twitch := 0.0
	if ripe and fposmod(age, 3.0) < 0.5:
		twitch = sin(age * 45.0) * 0.12
	for index in range(6):
		var angle := TAU * index / 6.0 + 0.4
		draw_line(Vector2.ZERO, Vector2.from_angle(angle) * Vector2(46, 34) * grown, Color(0.94, 0.94, 1.0, 0.45), 1.0, true)
	draw_set_transform(Vector2.ZERO, twitch, Vector2(breath, 1.0 / breath) * grown)
	var shell := PackedVector2Array()
	for step in range(25):
		var angle := TAU * step / 24.0
		shell.append(Vector2(cos(angle) * 17.0, sin(angle) * 25.0))
	draw_colored_polygon(shell.slice(0, 24), Color(0.89, 0.86, 0.93))
	draw_polyline(shell, Color(0.66, 0.6, 0.74), 1.5, true)
	for index in range(7):
		var y := -18.0 + index * 6.0
		var half := 17.0 * sqrt(1.0 - (y * y) / 625.0)
		var tint: Color = WingPattern.color(wings[index % wings.size()])
		draw_line(Vector2(-half, y - 3), Vector2(half, y + 3), tint.lerp(Color.WHITE, 0.45), 2.0, true)
	# Three pairs of eyes take turns peeping out, and blink.
	var turn := int(age / 4.0) % 3
	if age > 5.0 and fposmod(age, 1.9) > 0.18:
		var peep := Vector2(-4 + 4 * turn, -6 + 5 * turn)
		draw_circle(peep + Vector2(0, 0.5), 6.5, Color(0.2, 0.16, 0.26))
		for side in [-2.8, 2.8]:
			draw_circle(peep + Vector2(side, 0), 2.1, Color(1.0, 0.86, 0.5))
			draw_circle(peep + Vector2(side + sin(age * 1.3), 0), 0.9, Color(0.15, 0.1, 0.12))
	draw_set_transform(Vector2.ZERO)
