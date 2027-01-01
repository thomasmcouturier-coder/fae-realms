extends SceneTree
## Supply active seconds explicitly. Count calls even when no plant changes.

class CountingGarden extends GardenModel:
	var steps := 0

	func advance_step(full_light: bool = true, night_phase := false, cool_mist := false) -> bool:
		if not super.advance_step(full_light, night_phase, cool_mist):
			return false
		steps += 1
		return true


var failures: Array[String] = []


func _initialize() -> void:
	_test_boundaries()
	_test_partitions()
	_test_hitch()
	_test_invalid()
	_test_refusal()
	_test_independence()
	if failures.is_empty():
		print("Garden clock tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _near(clock: GardenClock, seconds: float) -> bool:
	return absf(clock.pending_seconds() - seconds) < 1.0e-11


func _test_boundaries() -> void:
	var garden := CountingGarden.new()
	var clock := GardenClock.new(garden)
	_check(clock.advance(0) == GardenClock.Result.OK and garden.steps == 0, "no elapsed time")
	clock.advance(0.10)
	_check(garden.steps == 0 and _near(clock, 0.10), "less than one step")
	clock.advance(0.20)
	_check(garden.steps == 1 and _near(clock, 0.05), "carry across a boundary")
	clock.advance(0.70)
	_check(garden.steps == 4 and _near(clock, 0), "three steps with the carried fraction")
	clock.advance(GardenModel.STEP_SECONDS)
	_check(garden.steps == 5 and _near(clock, 0), "exactly one step")
	clock.advance(GardenModel.STEP_SECONDS - 1.0e-9)
	_check(garden.steps == 5, "one nanosecond early is still early")
	clock.advance(1.0e-9)
	_check(garden.steps == 6, "complete the missing time")
	# Rounding a shortfall to zero on each step would grant a full extra step here.
	for i in 100:
		clock.advance(GardenModel.STEP_SECONDS - 1.0e-11)
	_check(garden.steps == 105 and _near(clock, GardenModel.STEP_SECONDS - 1.0e-9),
		"tiny repeated deficits remain payable")


func _test_partitions() -> void:
	for fps: int in [30, 60, 120]:
		var garden := CountingGarden.new()
		var clock := GardenClock.new(garden)
		var seconds := 3600 if fps == 60 else 60
		for frame in fps * seconds:
			clock.advance(1.0 / fps)
			if (frame + 1) % fps == 0 and garden.steps * GardenModel.STEP_SECONDS != (frame + 1) / float(fps):
				_check(false, "missed a second boundary at %d FPS" % fps)
				break
		_check(garden.steps * GardenModel.STEP_SECONDS == seconds and _near(clock, 0),
			"no drift at %d FPS" % fps)


func _test_hitch() -> void:
	var garden := CountingGarden.new()
	var clock := GardenClock.new(garden)
	for delta in [0.03, 0.12, 5.0]:
		clock.advance(delta)
	_check(garden.steps == 8 and _near(clock, 3.15), "bounded hitch retains all outstanding time")
	_check(clock.committed_steps == 8 and clock.has_backlog()
		and is_equal_approx(clock.step_fraction(), 0.6), "fraction excludes twelve whole pending steps")
	clock.advance(0.10)
	_check(garden.steps == 16 and _near(clock, 1.25), "new time joins the backlog")
	clock.advance(0)
	_check(garden.steps == 21 and _near(clock, 0), "catch up without adding time")
	_check(clock.committed_steps == 5 and not clock.has_backlog() and clock.step_fraction() < 0.00001,
		"draining a batch resets the fraction")


func _test_invalid() -> void:
	var garden := CountingGarden.new()
	var clock := GardenClock.new(garden)
	clock.advance(3.125)
	for delta in [-0.1, NAN, INF, -INF, 1.0e300]:
		_check(clock.advance(delta) == GardenClock.Result.INVALID_DELTA, "reject invalid delta")
		_check(garden.steps == 8 and _near(clock, 1.125), "invalid delta cannot disturb a backlog")
	clock.advance(0.125)
	_check(garden.steps == 13 and _near(clock, 0), "valid updates still work")


func _test_refusal() -> void:
	var empty := GardenModel.new()
	empty.add_starter_root()
	var data := GardenSnapshot.capture(empty)
	data["next_material_id"] = GardenModel.MAX_COUNTER
	data["recovery"]["red"] = PlantLifecycle.RECOVERY_STEPS - 2
	var garden := GardenSnapshot.restore(data)
	var clock := GardenClock.new(garden)
	_check(clock.advance(0.875) == GardenClock.Result.STEP_REFUSED, "stop on exhausted IDs")
	_check(clock.committed_steps == 1 and clock.has_backlog() and clock.step_fraction() == 0.5,
		"refused steps are never presented as committed")
	var saved := GardenSnapshot.capture(garden)
	_check(saved["recovery"]["broadleaf"] == 1 and _near(clock, 0.625), "consume only the first step")
	_check(clock.advance(0) == GardenClock.Result.STEP_REFUSED and GardenSnapshot.capture(garden) == saved
		and _near(clock, 0.625), "a failed retry spends nothing")
	garden.add_owner("visitor")
	garden.add_source("returned", "visitor", "red", TraitVector.new(0, 0, 0, 0), 0, 1)
	_check(clock.advance(0) == GardenClock.Result.OK and _near(clock, 0.125)
		and GardenSnapshot.capture(garden)["recovery"]["broadleaf"] == 3, "retry the blocked steps in order")


func _test_independence() -> void:
	var red := CountingGarden.new()
	var blue := CountingGarden.new()
	var a := GardenClock.new(red)
	var b := GardenClock.new(blue)
	a.advance(0.15)
	b.advance(0.20)
	a.advance(0.10)
	_check(red.steps == 1 and _near(a, 0) and blue.steps == 0 and _near(b, 0.20),
		"clocks never share partial steps")
