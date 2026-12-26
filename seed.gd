extends Area2D

signal fairy_entered_pickup(pickup: Area2D)

func _on_body_entered(body: Node2D) -> void:
	if body is Fairy:
		fairy_entered_pickup.emit(self)
		
