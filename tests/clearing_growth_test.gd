extends "res://tests/pond_bank_input_test.gd"
## The stalled F5 recipe. No fabricated colonies, injected charge or forced draws.
## Run graphically with a disposable --isolated-v2 profile for the four PNGs.

const INLAND_SITE := Vector2(454, 196)
const MINUTE := 240
const CAPTURES := [1, 5, 15, 30]


func _initialize() -> void:
	if preload("res://tests/isolated_profile.gd").ready(self):
		_run.call_deferred()


func _run() -> void:
	var world := preload("res://clearing.tscn").instantiate() as GardenClearing
	root.add_child(world)
	world.set_process(false)
	var g := world.model
	_check(world.load_status == GardenSaveV2.Status.MISSING, "fresh F5")
	_check(g.apply(g.plan_planting("seed", SHORE)).accepted, "plant by the water")
	for step in 54:
		_check(g.advance_step(), "grow the first dew")
	_check(g.apply(g.plan_awakening("grown/2", "tree")).accepted, "wake the broadleaf")
	_check(g.apply(g.plan_transplant("seed", INLAND_SITE)).accepted, "release the shore drain")
	_move(Vector2(70, 635))
	var last := 0
	var longest := 0
	var count := 0
	var checked_trip := false
	for tick in range(1, 30 * MINUTE + 1):
		if not g.advance_step():
			_check(false, "autonomous step %d" % tick)
			break
		if g._undergrowth.size() > count:
			longest = maxi(longest, tick - last)
			last = tick
			count = g._undergrowth.size()
		if not checked_trip:
			for walker: WalkerState in g._walkers.values():
				if walker != null and walker.activity == WalkerState.Activity.WEAVING \
						and walker.position.distance_to(g._plants[walker.site_id].position) > WalkerSettling.FRINGE:
					var saved := GardenSnapshot.to_json(g)
					var copy := GardenSnapshot.restore(JSON.parse_string(saved), world.ground)
					_check(copy != null and GardenSnapshot.to_json(copy) == saved, "restore a long frontier trip")
					checked_trip = true
					break
		if tick % MINUTE == 0 and tick / MINUTE in CAPTURES:
			world._visual_time = tick * GardenModel.STEP_SECONDS
			world._sync(true)
			await _measure(world, tick / MINUTE)
	longest = maxi(longest, 30 * MINUTE - last)
	print("Longest interval between weaves including endpoints ", longest * GardenModel.STEP_SECONDS, " s")
	_check(checked_trip and longest < 2 * MINUTE and last > 29 * MINUTE, "continuous seed activity")
	_check(g._closed_sites.is_empty(), "neither starter root is closed")
	world.free()
	if failures.is_empty():
		print("Clearing growth tests passed.")
	quit(int(not failures.is_empty()))


func _measure(world: GardenClearing, minute: int) -> void:
	var g := world.model
	var forms := {}
	var enriched := 0
	var farthest := 0.0
	var visible := 0
	for id in g.cluster_ids():
		var patch := g.cluster_by_id(id)
		var view := world.flora.view_for(id) as UndergrowthView
		if view.visible and (Botany.is_pad(patch.kind) or not view.roots.is_empty()):
			visible += 1
		if not patch.host_id.is_empty():
			enriched += 1
			var host := g.cluster_by_id(patch.host_id)
			_check(host != null and host.position.distance_to(patch.position) < Botany.NURSERY_RADIUS,
				"offshoot stays near its host")
		if patch.accent:
			var form := Botany.growth_form(patch.kind)
			forms[form] = forms.get(form, 0) + 1
		farthest = maxf(farthest, minf(patch.position.distance_to(PondBank.RED), patch.position.distance_to(INLAND_SITE)))
	print(minute, " min, weaves ", g.cluster_ids().size(), ", visible ", visible,
		", enriched ", enriched, ", beyond nearest donor ", farthest, " px, forms ", forms)
	_check(visible == g.cluster_ids().size(), "no new invisible weaves")
	if minute == 30:
		_check(forms.size() == 4 and enriched > 0 and farthest > 2 * WalkerSettling.FRINGE,
			"multi-form garden with successive generations beyond the first fringe")
	world.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var reloaded := world.saves.read(world.ground)
	_check(reloaded.status == GardenSaveV2.Status.PRIMARY and GardenSnapshot.to_json(reloaded.model) == GardenSnapshot.to_json(g),
		"exact F5 disk recovery at minute %d" % minute)
	if DisplayServer.get_name() != "headless":
		for frame in 5:
			await RenderingServer.frame_post_draw
		var path := "res://playtest/commit10g/clearing-%02d.png" % minute
		_check(root.get_texture().get_image().save_png(path) == OK, "capture " + path)
