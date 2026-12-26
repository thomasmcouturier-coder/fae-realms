class_name Fairy
extends CharacterBody2D

var speed: float = 200.0
var seed_count: int = 0

func add_seed() -> void:
	seed_count += 1

func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()
