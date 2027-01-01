class_name SpawnContext
extends RefCounted
## One immutable sample at emergence. No plant, graph or rendering references.

var _facts: Dictionary
var local_charge: float:
	get: return _facts.local_charge
var has_sol_luna_pair: bool:
	get: return _facts.has_sol_luna_pair
var distinct_circuit_count: int:
	get: return _facts.distinct_circuit_count
var tree_age_stage: int:
	get: return _facts.tree_age_stage
var is_night: bool:
	get: return _facts.is_night
var has_reflected_night: bool:
	get: return _facts.has_reflected_night
var is_night_or_reflected: bool:
	get: return is_night or has_reflected_night
var nacreous_clouds_active: bool:
	get: return _facts.nacreous_clouds_active
var has_pine_link: bool:
	get: return _facts.has_pine_link
var has_nearby_dew_pearl: bool:
	get: return _facts.has_nearby_dew_pearl


func _init(charge := 0.0, pair := false, circuits := 0, age := 0, night := false,
		pine := false, pearl := false, reflected := false, nacreous := false) -> void:
	_facts = {
		"local_charge": charge, "has_sol_luna_pair": pair,
		"distinct_circuit_count": circuits, "tree_age_stage": age,
		"is_night": night, "has_reflected_night": reflected, "nacreous_clouds_active": nacreous,
		"has_pine_link": pine, "has_nearby_dew_pearl": pearl,
	}
	_facts.make_read_only()


func capture(revision := Botany.REVISION) -> Dictionary:
	var result := _facts.duplicate()
	if revision == Botany.MIXED_REVISION:
		for key in ["is_night", "has_reflected_night", "nacreous_clouds_active"]:
			result.erase(key)
		result["is_night_or_reflected"] = is_night_or_reflected
	return result
