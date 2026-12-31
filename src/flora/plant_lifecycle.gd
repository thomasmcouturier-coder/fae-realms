class_name PlantLifecycle
extends RefCounted
## Light exposure for one plant. GardenModel owns the material named by ordinary_source_id.

const MATURITY_STEPS := 32
const RENEWAL_STEPS := 48
const RECOVERY_STEPS := 16

var growth_steps := 0
var renewal_steps := 0
var ordinary_source_id := ""


func copy() -> PlantLifecycle:
	var state := PlantLifecycle.new()
	state.growth_steps = growth_steps
	state.renewal_steps = renewal_steps
	state.ordinary_source_id = ordinary_source_id
	return state


func is_mature() -> bool:
	return growth_steps == MATURITY_STEPS


func is_valid() -> bool:
	if growth_steps < 0 or growth_steps > MATURITY_STEPS:
		return false
	if not is_mature():
		return renewal_steps == 0 and ordinary_source_id.is_empty()
	if not ordinary_source_id.is_empty():
		return renewal_steps == 0
	return renewal_steps >= 0 and renewal_steps < RENEWAL_STEPS


## True only when this light step ripens a new seed. Maturity uses its whole step.
func advance_light() -> bool:
	if not is_mature():
		growth_steps += 1
		return false
	if not ordinary_source_id.is_empty():
		return false
	renewal_steps += 1
	if renewal_steps < RENEWAL_STEPS:
		return false
	renewal_steps = 0
	return true
