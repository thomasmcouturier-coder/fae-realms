extends Node2D

var seed_count: int = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_seed_fairy_entered_pickup(pickup: Area2D) -> void:
	if pickup.is_queued_for_deletion():return 
	seed_count += 1
	print("Shared seeds: ", seed_count)
	pickup.queue_free() # Replace with function body.
