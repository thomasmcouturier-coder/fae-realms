## A point on the light web. Only living flowers grow, make sigils and feed moths.
@abstract
class_name LightMember
extends Node2D

@export var light_color: Color = Color(1.0, 0.82, 0.4)
## The sky this member brings to an awake pond, from moonlight to sunlight.
@export_range(0.0, 1.0, 0.05) var pond_warmth: float = 1.0

var charge: float = 0.0:
	set(value):
		if value != charge:
			_charge_changed(charge, value)
			charge = value


func _charge_changed(_before: float, _after: float) -> void:
	pass
