extends "res://tests/pond_bank_input_test.gd"
## Real renderer required. Capture the grown bank, discovery pages and dense benchmark.

const DIR := "res://playtest/commit10g/"
const ROOT := Vector2(338, 370)


func _run() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var g := bank.model
	var variant := 0
	while not Botany.berry_wins(ROOT, variant):
		variant += 1
	_check(g.add_plant("oak", "broadleaf", traits, 1, variant, ROOT, true), "host")
	for row in [["sol", "red", 561, 276], ["luna", "moonbell", 592, 213], ["east", "red", 756, 320],
			["pine", "red", 240, 225], ["branch", "red", 258, 325],
			["west", "moonbell", 346, 275], ["fork", "red", 400, 303]]:
		_check(g.add_plant(row[0], row[1], traits, 1, 0, Vector2(row[2], row[3])), row[0])
	for id: String in ["sol", "east"]:
		_check(g.add_source("dew-" + id, id, "dew", traits, 0, 0), "real pearl " + id)
	g._plants.oak.vine_light = 0.99
	g._plants.oak.vine_kind = Botany.climber(variant, true)
	g.discover(g._plants.oak.vine_kind)
	g.advance_step()
	g.add_owner("nursery")
	_check(g.plant_by_id("oak").has_berries, "multi-loop host")
	for row in [[Botany.IRIS, 517, 287], [Botany.WATERLILY, 719, 303],
			["nightrider", 269, 419], ["ghost_pipe", 180, 250],
			["wavy_hair_grass", 189, 286], ["soft_rush", 469, 318], ["ribbon_sedge", 617, 274],
			["shade_sedge", 283, 394], ["woodland_millet", 318, 431],
			["clover_turf", 638, 472], ["feather_reed_grass", 695, 462],
			["yarrow", 599, 492], ["violet_thistle", 759, 490]]:
		_weave(g, row[0], Vector2(row[1], row[2]))
	var saved := GardenSnapshot.to_json(g)
	_check(GardenSnapshot.restore(JSON.parse_string(saved), bank.ground) != null, "authenticated scene")
	bank._sync(true)
	_move(Vector2(80, 595))
	for age in [0, 9, 10, 24, 96]:
		for patch in g._undergrowth.values():
			patch.growth_steps = age
		bank._sync(true)
		for id in g.cluster_ids():
			var view := bank.flora.view_for(id) as UndergrowthView
			var patch := g.cluster_by_id(id)
			_check(bank.carpet._patches[id].center == patch.position
				and view.radius == GroundCarpet.radius(age), "one wash at the dry approach " + id)
			if id in Botany.MATRIX:
				_check(patch.matrix_kind == id and patch.kind == Botany.CARPET and not g.knows(id),
					"preserve the saved key without a Book entry " + id)
				_check(view.visible and view.blueprint.layer == &"matrix" and view.roots.size() >= 2
					and view._stamps.size() == view.roots.size()
					and is_equal_approx(view.unfurl, 0.2 + 0.8 * smoothstep(0, 24, age)),
					"upright shoots without extra shadows " + id)
				for stamp in view._stamps:
					_check(stamp.texture != BotanicalAtlas.tile("clover_turf"), "no flat strips")
				continue
			_check(is_equal_approx(view.unfurl, 0.2 + 0.8 * smoothstep(0, 24, age)), "focal unfurl " + id)
			if id == Botany.WATERLILY:
				_check(view.get_parent() == bank.water.pads, "pad above water")
			else:
				var layer := bank.get_node("Undergrowth")
				_check(view.get_parent() == layer and view.use_parent_material and layer.y_sort_enabled
					and view.blueprint.sprite.atlas == BotanicalAtlas.SHEET, "focal wind batch " + id)
				_check(view._stamps.size() == view.roots.size() * 4 and view.roots.size() in [2, 3, 4],
					"every root keeps the blades and shadow " + id)
				for i in view.roots.size():
					var root_y := view.roots[i].y
					var keys := [patch.zone, "shadow", id, patch.zone]
					for j in 4:
						var stamp := view._stamps[i * 4 + j]
						_check(stamp.texture == BotanicalAtlas.tile(keys[j]) and stamp.use_parent_material
							and is_equal_approx(stamp.position.y, root_y + [-2, -1, 0, 2][j]), "root stamp " + id)
		_check(bank.get_node("Undergrowth").get_child_count() == g.cluster_ids().size() - 1,
			"one view per dry weave")
		if age in [10, 96]:
			await _shot("bank-%d" % age)
	if g.cluster_ids().has(Botany.WATERLILY):
		var pad := g.cluster_by_id(Botany.WATERLILY).water_anchor
		_move(pad)
		_check(bank.interaction.hovered == Botany.WATERLILY, "inspect the floating pad")
		await _shot("pad")
	_move(Vector2(80, 595))
	g._weather_tick = 2 * GardenModel.CYCLE_STEPS - GardenModel.DUSK_STEPS - 1
	bank._process(0.25)
	_check(g.nacreous_clouds_active and bank.water._sky.get_shader_parameter(&"u_nacreous_strength") == 1.0,
		"committed cloud uniform")
	await _shot("nacreous")
	var before := GardenSnapshot.to_json(g)
	_click(BOOK)
	for kind in Botany.MYTHICS:
		_check(kind in bank.guide._entries, "Book " + kind)
	_check(GardenModel.CLOUDS in bank.guide._entries, "cloud entry")
	for kind in Botany.MATRIX:
		_check(kind not in bank.guide._entries, "matrix excluded " + kind)
	await _shot("book-1")
	_click(Vector2(1068, 548))
	await _shot("book-2")
	_click(Vector2(1068, 548))
	_check(bank.guide._page == 2 and bank.guide._entries[8] == GardenModel.CLOUDS, "ice-cloud fragment")
	await _shot("book-clouds")
	_check(GardenSnapshot.to_json(g) == before, "passive guide")
	bank.free()
	if DisplayServer.get_name() != "headless":
		await _vine_studies()
		await _wash_probe()
		await _benchmark()
	if failures.is_empty():
		print("10G visual passed.")
	quit(int(not failures.is_empty()))


func _weave(g: GardenModel, kind: String, p: Vector2) -> void:
	var zone := Botany.habitat(g._ground, g._circuit(), p)
	var c := g.spawn_context(p, kind == "nightrider")
	var pad := g._ground.shallow_anchor(p)
	for seed in 4096:
		var turf := kind in Botany.MATRIX
		var drawn := Botany.matrix_kind(zone, p, seed) if turf else g._patches.weighted(zone, p, seed, 0.25, c, pad, Botany.REVISION, g.discoveries())
		if drawn == kind:
			_check(g.add_source(kind, "nursery", "red", traits, 0.10 if turf else 0.25, seed), "seed " + kind)
			g._weave(g._sources[kind], p, kind == "nightrider")
			_check(g.knows(kind) != turf, "selected " + kind)
			return
	_check(false, "unreachable %s at %s in %s with %s" % [kind, p, zone, c.capture()])


func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for frame in 4:
		await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(DIR + label + ".png") == OK, "capture " + label)


func _vine_studies() -> void:
	var bank := _bank(Vector2.ZERO, true)
	var g := bank.model
	for i in 4:
		var kind: String = Botany.SPECIES[Botany.VINES][i]
		var site := Vector2(186 + 252*i, 282)
		_check(g.add_plant(kind, "broadleaf", traits, 1, i, site, true), "vine host " + kind)
		g._plants[kind].vine_kind = kind
		g.discover(kind)
	for age in [0.25, 0.375, 0.50, 0.625, 0.75, 0.875, 1.0]:
		for id in g.plant_ids():
			g._plants[id].vine_light = age
		bank._sync(true)
		await _shot("vines-%03d" % roundi(age * 100))
	bank.free()


func _wash_probe() -> void:
	# Sample clean ground and the same pixels under the composited wash.
	var bank := _bank(Vector2.ZERO, true)
	_move(Vector2(80, 595))
	await _shot("wash-base")
	var bare := root.get_texture().get_image()
	var zones := [Botany.SHADE, Botany.NEEDLES, Botany.MARSH, Botany.MEADOW]
	var centers := [Vector2i(258, 178), Vector2i(470, 178), Vector2i(680, 178), Vector2i(890, 178)]
	for i in zones.size():
		_add_wash(bank, str(i), centers[i], zones[i])
	for x in range(360, 781, 24):
		_add_wash(bank, "dense%d" % x, Vector2i(x, 490), Botany.SHADE)
	bank.carpet.flush()
	await _shot("wash")
	var surface := root.get_texture().get_image()
	var mask := bank.carpet.texture.get_image()
	for i in zones.size():
		var p: Vector2i = centers[i]
		var tint: Color = GroundCarpet.TINTS[zones[i]]
		_check(absf(mask.get_pixelv(p).a - 0.9) < 0.01 and mask.get_pixelv(p + Vector2i(89, 0)).a == 0.0,
			"full centre and clear beyond the radius " + zones[i])
		_check(mask.get_pixelv(p + Vector2i(50, 0)).a > 0.10 and mask.get_pixelv(p + Vector2i(50, 0)).a < 0.85,
			"wide feather " + zones[i])
		_check_wash_pixel(bare, surface, p, tint, 0.36)
	for x in range(450, 700):
		_check_wash_pixel(bare, surface, Vector2i(x, 490), GroundCarpet.TINTS[Botany.SHADE], 0.40)
	bank.free()


func _add_wash(bank: PondBank, id: String, p: Vector2i, zone: String) -> void:
	var patch := GardenModel.Cluster.new(id, Botany.CARPET, traits, 0.10, 0)
	patch.zone = zone
	patch.position = p
	patch.growth_steps = Botany.CARPET_STEPS
	bank.carpet.add_patch(patch)


func _check_wash_pixel(bare: Image, surface: Image, p: Vector2i, tint: Color, alpha: float) -> void:
	var expected := bare.get_pixelv(p).lerp(tint, alpha)
	var actual := surface.get_pixelv(p)
	var diff := Vector3(actual.r - expected.r, actual.g - expected.g, actual.b - expected.b)
	_check(diff.length() < 0.025, "blended colour at %s expected %s got %s" % [p, expected, actual])


func _benchmark() -> void:
	# Same starter bank, grid, camera and warmup as 10E. Synthetic density
	# deliberately bypasses placement to exercise the renderer in isolation.
	var bank := _bank()
	var count := 0
	var species := []
	for zone in [Botany.MARSH, Botany.SHADE, Botany.NEEDLES, Botany.MEADOW]:
		for kind in Botany.WEIGHTS[zone]:
			if not Botany.is_pad(kind):
				species.append([zone, kind])
	for y in range(54, 620, 55):
		for x in range(68, 1100, 66):
			var p := Vector2(x, y)
			if bank.ground.refusal(p, 12) != "" or count >= 116:
				continue
			var pair: Array = species[count % species.size()]
			var patch := GardenModel.Cluster.new("patch%d" % count, pair[1], traits, 0.25, count * 7741)
			patch.position = p
			patch.zone = pair[0]
			patch.accent = true
			patch.matrix_kind = Botany.matrix_kind(patch.zone, p, patch.variation_seed)
			patch.growth_steps = 96
			bank.model._record_cluster(patch)
			count += 1
	bank._sync(true)
	_move(Vector2(80, 630))
	# The measured idle scene must not pick up real desktop pointer motion.
	root.gui_disable_input = true
	print("Patches ", count, " ", RenderingServer.get_video_adapter_name(), " ", root.size)
	_check(count == 116, "benchmark count")
	for i in 80:
		bank._visual_time += 1.0 / 60
		bank._process(0)
		await RenderingServer.frame_post_draw
	await _shot("field")
	var revision := bank.carpet.revisions
	var baseline := 0
	for trial in 5:
		if trial == 3:
			# Same static subjects, switch only the water uniform.
			bank.water._sky.set_shader_parameter(&"u_nacreous_strength", 1.0)
		var calls := PackedInt32Array()
		for i in 240:
			bank._visual_time += 1.0 / 60
			bank._process(0)
			await RenderingServer.frame_post_draw
			calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		calls.sort()
		print("Whole scene trial ", trial, " draws median ", calls[120], " p95 ", calls[228], " max ", calls[-1])
		if trial == 0:
			baseline = calls[120]
		if trial >= 3:
			_check(calls[120] == baseline, "nacreous sky adds zero draws")
		_check(calls[120] > 0 and calls[-1] <= 306, "whole bank draw budget")
	# Same grid, with a bent route crossing the canopy. One closed line
	# plus one particle draw regardless of the number of footprints.
	var feedback := bank._feedback
	feedback.show_walk(WalkPreview.new(Vector2(400, 170), "", WalkPreview.Destination.CANOPY,
		PackedVector2Array([Vector2(485, 160), Vector2(600, 290)])))
	for i in 60:
		bank._visual_time += 1.0 / 60
		bank._process(0)
		await RenderingServer.frame_post_draw
	var active := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("Active route draws ", active)
	_check(active == baseline + 2 and feedback._particles.count >= 30, "one halo and one particle pass")
	await _shot("route")
	feedback._particles.hide()
	for i in 4:
		await RenderingServer.frame_post_draw
	_check(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)) == active - 1,
		"all footsteps and travelling glints cost exactly one draw")
	_check(revision == bank.carpet.revisions, "no steady carpet updates")
	bank.free()
