class_name GardenClock
extends RefCounted
## One bank's uncommitted active time. Only GardenModel can commit a step.

enum Result { OK, INVALID_DELTA, STEP_REFUSED }

const MAX_STEPS_PER_FRAME := 8
# Allow sub-nanosecond roundoff at a boundary, keeping any debt in the next sum.
const ROUNDING_SECONDS := 1.0e-10

var _model: GardenModel
var _pending := 0.0
var committed_steps := 0  # Successful steps in the last advance, including a partial batch.


func _init(model: GardenModel) -> void:
	_model = model


## Includes whole steps still due after a hitch or refusal.
func pending_seconds() -> float:
	return maxf(0.0, _pending)


## A fraction is never permission to predict an uncommitted step.
func step_fraction() -> float:
	return fmod(pending_seconds(), GardenModel.STEP_SECONDS) / GardenModel.STEP_SECONDS


func has_backlog() -> bool:
	return _pending >= GardenModel.STEP_SECONDS - ROUNDING_SECONDS


## Even a zero delta can drain previously accumulated time.
func advance(delta: float, night_phase := false, cool_mist := false) -> Result:
	committed_steps = 0
	var total := _pending + delta
	# Above double's exact integer range, subtracting one step can stop making progress.
	if delta < 0.0 or not is_finite(total) or total / GardenModel.STEP_SECONDS >= (1 << 53):
		return Result.INVALID_DELTA
	_pending = total
	for i in MAX_STEPS_PER_FRAME:
		if _pending < GardenModel.STEP_SECONDS - ROUNDING_SECONDS:
			break
		if not _model.advance_step(true, night_phase, cool_mist):
			return Result.STEP_REFUSED
		_pending -= GardenModel.STEP_SECONDS
		committed_steps += 1
	return Result.OK
