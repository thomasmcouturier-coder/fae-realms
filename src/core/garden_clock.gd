class_name GardenClock
extends RefCounted
## One bank's uncommitted active time. Only GardenModel can commit a step.

enum Result { OK, INVALID_DELTA, STEP_REFUSED }

const MAX_STEPS_PER_FRAME := 8
# Allow sub-nanosecond roundoff at a boundary, keeping any debt in the next sum.
const ROUNDING_SECONDS := 1.0e-10

var _model: GardenModel
var _pending := 0.0


func _init(model: GardenModel) -> void:
	_model = model


## Includes whole steps still due after a hitch or refusal.
func pending_seconds() -> float:
	return maxf(0.0, _pending)


## Even a zero delta can drain previously accumulated time.
func advance(delta: float) -> Result:
	var total := _pending + delta
	# Above double's exact integer range, subtracting one step can stop making progress.
	if delta < 0.0 or not is_finite(total) or total / GardenModel.STEP_SECONDS >= (1 << 53):
		return Result.INVALID_DELTA
	_pending = total
	for i in MAX_STEPS_PER_FRAME:
		if _pending < GardenModel.STEP_SECONDS - ROUNDING_SECONDS:
			break
		if not _model.advance_step():
			return Result.STEP_REFUSED
		_pending -= GardenModel.STEP_SECONDS
	return Result.OK
