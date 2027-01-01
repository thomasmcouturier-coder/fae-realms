extends SceneTree
## Model and atlas acceptance. Run with an isolated user directory (see README).

const BANK := Vector2(300, 324)
const PINE := Vector2(118, 100)
const OAK := Vector2(460, 150)
var ground := GardenGround.new(Rect2(0, 0, 950, 600), PackedVector2Array([
	Vector2(40, 350), Vector2(860, 350), Vector2(860, 490), Vector2(40, 490)
]), PackedVector2Array([PINE]))
var traits := TraitVector.new(0, 0, 0, 0)
var failures := 0


func _initialize() -> void:
	_distribution()
	_clouds()
	_layers()
	_gates()
	_distances()
	_components()
	_shore_and_shade()
	_pines()
	_walker_replay()
	_bough()
	_legacy()
	if failures == 0:
		print("10G ecology passed.")
	quit(int(failures != 0))


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + label)


func reopen(garden: GardenModel) -> GardenModel:
	var json := GardenSnapshot.to_json(garden)
	var restored := GardenSnapshot.restore(JSON.parse_string(json), ground)
	check(restored != null and GardenSnapshot.to_json(restored) == json, "exact reopen")
	return restored


func _distribution() -> void:
	var grid := Botany.GroundIndex.new()
	var closed := SpawnContext.new()
	var counts := {}
	var rolls := 30000
	for i in rolls:
		var p := Vector2(i % 300, floori(i / 300.0))
		var kind := grid.weighted(Botany.MEADOW, p, 31337, 0.25, closed)
		counts[kind] = counts.get(kind, 0) + 1
	var ratio: float = float(counts.yarrow) / counts.poppy
	print("Meadow focal draws, fixed seed, ", rolls, " coordinates: ", counts, " common/rare ", ratio)
	check(absf(ratio - 100.0/38) < 0.15 and not counts.has("clover_turf"), "common to rare ratio without turf")
	var units := [140, 140, 130, 130, 110, 150, 150]
	for i in units.size():
		var b := BotanicalBlueprint.lookup(Botany.MATRIX[i])
		check(b.layer == &"matrix" and b.rarity_tier == &"common" and b.spawn_weight == units[i] / 100.0,
			"habitat weights " + Botany.MATRIX[i])
	for zone in Botany.WEIGHTS:
		for kind: String in Botany.WEIGHTS[zone]:
			var b := BotanicalBlueprint.lookup(kind)
			check(b.sprite.atlas == BotanicalAtlas.SHEET and b.spawn_weight == Botany.WEIGHTS[zone][kind] / 100.0
				and Botany.reading(kind).split("\n").size() == 2, "shared Book plate " + kind)
	check(BotanicalBlueprint.lookup("violet_thistle").rarity_tier == &"uncommon"
		and BotanicalBlueprint.lookup("lady_fern").rarity_tier == &"rare", "tiers")
	var a := 0
	for seed in 4000:
		if Botany.draw({"a":130, "b":100}, BANK, seed) == "a":
			a += 1
	check(absf(a/4000.0 - 130.0/230) < 0.03, "cumulative 130:100 pool")


func _layers() -> void:
	check(GroundCarpet.radius(0) == 4.0 and GroundCarpet.radius(48) == 46.0
		and GroundCarpet.radius(96) == 88.0 and GroundCarpet.radius(128) == 88.0, "bounded forest-floor spread")
	check(GroundCarpet.TINTS == {Botany.SHADE: Color("38593d"), Botany.NEEDLES: Color("5c4938"),
		Botany.MARSH: Color("3b5e54"), Botany.MEADOW: Color("4c6b42")}, "habitat wash colours")
	var g := _shore_visitor(50)
	for i in 8:
		g.advance_step()
	var patch := g.cluster_by_id("visitor")
	check(patch.matrix_kind == "soft_rush" and patch.kind == Botany.IRIS
		and not g.knows(patch.matrix_kind) and g.knows(patch.kind), "independent matrix key and focal identity")
	var bad := GardenSnapshot.capture(g)
	bad.undergrowth[0].matrix_kind = "ribbon_sedge"
	check(GardenSnapshot.restore(bad, ground) == null, "reject rerolled matrix key")
	var grid := Botany.GroundIndex.new()
	var c := SpawnContext.new()
	for i in 1000:
		var focal := grid.weighted(Botany.NEEDLES, PINE, i, 0.25, c)
		check(focal not in Botany.MATRIX and focal != "ghost_pipe" and focal != Botany.CARPET,
			"closed pine gate never dilutes focal draws")
	check(grid.weighted(Botany.MEADOW, OAK, 2, Botany.ACCENT_CHARGE - 0.00001, c) == Botany.CARPET,
		"below focal threshold")
	for k in ["cotton_grass", "valley_lily", "poppy", "lady_fern"]:
		check(Botany.rarity(k) == &"rare", "updated rarity " + k)
	for k in ["cyclamen", "toadstools", "astilbe", "violet_thistle"]:
		check(Botany.rarity(k) == &"uncommon", "updated rarity " + k)
	# Every integer ticket, including both ends of each interval, must
	# select the expected species without matrix dilution.
	var meadow := Botany.WEIGHTS[Botany.MEADOW] as Dictionary
	var by_ticket := []
	for kind: String in meadow:
		for unit in meadow[kind]:
			by_ticket.append(kind)
	var seen := {}
	for seed in 4096:
		var ticket := posmod(hash([Botany.BOOK_REVISION, seed, int(OAK.x), int(OAK.y)]), by_ticket.size())
		if seen.has(ticket):
			continue
		seen[ticket] = true
		check(grid.weighted(Botany.MEADOW, OAK, seed, 0.25, c) == by_ticket[ticket], "focal interval %d" % ticket)
	check(seen.size() == by_ticket.size(), "all focal interval boundaries covered")
	var low := GardenModel.new(ground)
	low.add_owner("nursery")
	for i in 2:
		var id := "low%d" % i
		low.add_source(id, "nursery", "red", traits, 0.10, i)
		low._weave(low._sources[id], PINE + Vector2.RIGHT * 24 * i)
		var turf := low.cluster_by_id(id)
		check(turf.kind == Botany.CARPET and turf.matrix_kind == "wavy_hair_grass"
			and turf.charge == 0.10 and not turf.accent, "one store under anonymous wash")
	check(reopen(low).discoveries().is_empty(), "no matrix discoveries at 24 px")
	bad = GardenSnapshot.capture(low)
	bad.undergrowth[1].position[0] -= 0.01
	check(GardenSnapshot.restore(bad, ground) == null, "patch spacing below 24 px")


func _clouds() -> void:
	var g := GardenModel.new(ground)
	var hits := 0
	var dusk := 0
	for i in 10000:
		var tick := i * GardenModel.CYCLE_STEPS
		if g.cloud_cycle(tick):
			hits += 1
			if dusk == 0:
				dusk = tick + GardenModel.CYCLE_STEPS - GardenModel.DUSK_STEPS
	print("Nacreous cycles ", hits, " / 10000")
	check(hits >= 900 and hits <= 1100 and dusk > 0, "one deterministic ticket per cycle")
	# A shoreline moonbell drains without providing reflected night.
	g.add_plant("luna", "moonbell", traits, 1, 0, Vector2(365, 325))
	g.add_plant("sol", "red", traits, 1, 0, Vector2(310, 249))
	g.add_source("pearl", "sol", "dew", traits, 0, 0)
	g._weather_tick = dusk - 1
	var copy := reopen(g)
	var before := GardenSnapshot.to_json(g)
	# Only accelerated condensation crosses the bead threshold on this step.
	var blocked := reopen(g)
	blocked._plants.luna.condensation = 1.2
	blocked._next_material_id = GardenModel.MAX_COUNTER
	var frozen := GardenSnapshot.to_json(blocked)
	check(not blocked.advance_step() and GardenSnapshot.to_json(blocked) == frozen
		and not blocked.knows(GardenModel.CLOUDS), "refused bead cannot advance weather or the Book")
	var proposal := GardenStep.preflight(g, true)
	check(proposal.nacreous and not g.nacreous_clouds_active and GardenSnapshot.to_json(g) == before,
		"preflight cannot publish clouds")
	g.advance_step()
	copy.advance_step()
	check(g.nacreous_clouds_active and g.knows(GardenModel.CLOUDS)
		and GardenSnapshot.to_json(copy) == GardenSnapshot.to_json(g), "first ice light and discovery")
	var c := g.spawn_context(BANK)
	check(not c.is_night_or_reflected and c.nacreous_clouds_active and Botany.eligible(Botany.WATERLILY, c)
		and not Botany.eligible("nightrider", c), "ice clouds unlock only the aquatic gate")
	check(g.plant_by_id("luna").condensation == 0.375 and g.plant_by_id("luna").charge == 0.78125,
		"half again as much condensation from actual discharge, no free charge")
	weave(g, BANK, Botany.WATERLILY)
	copy = reopen(g)
	for i in GardenModel.DUSK_STEPS:
		g.advance_step()
		copy.advance_step()
	check(not g.nacreous_clouds_active and g.knows(GardenModel.CLOUDS)
		and GardenSnapshot.to_json(copy) == GardenSnapshot.to_json(g), "clouds recede and the pad persists")
	reopen(g)
	var mist := GardenModel.new(ground)
	mist._weather_tick = dusk - 12
	mist.add_plant("a", "red", traits, 1, 0, Vector2(200, 120))
	mist.add_plant("b", "moonbell", traits, 1, 0, Vector2(500, 120))
	mist.advance_step(true, false, true)
	check(not mist.nacreous_clouds_active, "disconnected misty pair")
	mist.apply(mist.plan_transplant("b", Vector2(280, 120)))
	mist.advance_step(true, false, true)
	check(mist.nacreous_clouds_active and reopen(mist).nacreous_clouds_active, "resonant mist before dusk")
	var bad := GardenSnapshot.capture(g)
	bad.weather.tick = -1
	check(GardenSnapshot.restore(bad, ground) == null, "bad weather clock")


func _gates() -> void:
	# Each row is the minimal passing tuple. Remove every required fact independently.
	var rules := {
		Botany.IRIS: [0.70, true, 0, 0, false, false, true],
		Botany.WATERLILY: [0.70, false, 0, 0, true, false, true],
		"nightrider": [0.75, true, 0, 0, true, false, false],
		"ghost_pipe": [0.65, false, 0, 0, false, true, false],
		Botany.BERRY: [0.65, false, 2, 3, false, false, false],
	}
	for kind: String in rules:
		var args: Array = rules[kind]
		var b := BotanicalBlueprint.lookup(kind)
		var units := 12 if kind == "ghost_pipe" else (45 if kind == Botany.BERRY else 40)
		check(Botany.eligible(kind, _facts(args)) and b.rarity_tier == &"mythic" and Botany.weight(kind) == units,
			kind + " inclusive threshold")
		for i in args.size():
			if not args[i]:
				continue
			var missing := args.duplicate()
			if i == 0:
				missing[i] -= 0.000001
			elif i in [2, 3]:
				missing[i] -= 1
			else:
				missing[i] = false
			check(not Botany.eligible(kind, _facts(missing)), "%s missing fact %d" % [kind, i])
		print("Gate ", kind, " at ", args)


func _facts(a: Array) -> SpawnContext:
	return SpawnContext.new(a[0], a[1], a[2], a[3], a[4], a[5], a[6])


func _distances() -> void:
	var grid := Botany.GroundIndex.new()
	var spot := Vector2(63, 63)
	grid.add(spot, "cotton_grass", true)
	for rule in [["yarrow", 80], ["lady_fern", 130], ["ghost_pipe", 130]]:
		var limit := spot + Vector2(rule[1], 0)
		var inside := limit - Vector2(0.01, 0)
		check(not grid._fits(rule[0], inside, grid.near(inside, 160)) and
			grid._fits(rule[0], limit, grid.near(limit, 160)), "cross-cell exclusion " + rule[0])
	grid = Botany.GroundIndex.new()
	grid.add(spot, "wood_moss", false)
	for rule in [["flower_grass", 24], ["wood_moss", 96], ["yarrow", 24]]:
		var limit := spot + Vector2(0, rule[1])
		check(not grid._fits(rule[0], limit - Vector2(0, 0.01), grid.near(spot, 160))
			and grid._fits(rule[0], limit, grid.near(spot, 160)), "ground gap " + rule[0])


func _components() -> void:
	var g := GardenModel.new(ground)
	g.add_plant("sol", "red", traits, 1, 0, Vector2(180, 200))
	g.add_plant("luna", "moonbell", traits, 1, 0, Vector2(420, 200))
	var p := Vector2(300, 200)
	check(not g.spawn_context(p).has_sol_luna_pair, "two nearby disconnected flowers")
	g.add_plant("middle", "red", traits, 1, 0, Vector2(300, 230))
	check(g.spawn_context(p).has_sol_luna_pair, "transitive component")
	g.apply(g.plan_transplant("middle", Vector2(700, 200)))
	check(not g.spawn_context(p).has_sol_luna_pair, "dirty topology splits component")
	g.add_source("bud", "sol", "moonbell", traits, 1, 0)
	g.apply(g.plan_planting("bud", Vector2(225, 200)))
	check(not g.spawn_context(p).has_sol_luna_pair, "immature lunar bloom")
	for i in PlantLifecycle.MATURITY_STEPS:
		g.advance_step()
	check(g.spawn_context(p).has_sol_luna_pair and not g.spawn_context(p).is_night_or_reflected
		and g.spawn_context(p, true).is_night_or_reflected, "maturity and night input")
	g.add_source("dew", "sol", "dew", traits, 0, 0)
	check(g.spawn_context(Vector2(276, 200)).has_nearby_dew_pearl and
		not g.spawn_context(Vector2(276.01, 200)).has_nearby_dew_pearl, "physical pearl radius")


func weave(g: GardenModel, spot: Vector2, desired: String, night := false) -> void:
	var c := g.spawn_context(spot, night)
	var zone := Botany.habitat(ground, g._circuit(), spot)
	var pad := ground.shallow_anchor(spot)
	var seed := 0
	while seed < 4096 and g._patches.weighted(zone, spot, seed, 0.25, c, pad, Botany.REVISION, g.discoveries()) != desired:
		seed += 1
	check(seed < 4096, "eligible draw " + desired)
	g.add_owner("nursery")
	check(g.add_source("seed", "nursery", "red", traits, 0.25, seed), "physical seed for " + desired)
	g._weave(g._sources.seed, spot, night)
	check(g.cluster_by_id("seed").kind == desired and g.knows(desired), "weave " + desired)
	var bad := GardenSnapshot.capture(g)
	bad.undergrowth[-1].revision = 101
	check(GardenSnapshot.restore(bad, ground) == null, "unknown revision")
	bad = GardenSnapshot.capture(g)
	bad.undergrowth[-1].context.local_charge = 0.0
	check(GardenSnapshot.restore(bad, ground) == null, "forged gate " + desired)


func _shore_and_shade() -> void:
	for kind: String in [Botany.IRIS, Botany.WATERLILY, "nightrider"]:
		var g := GardenModel.new(ground)
		g.add_plant("sol", "red", traits, 0.825, 0, Vector2(350, 320))
		g.add_plant("luna", "moonbell", traits, 0.78, 0, Vector2(340, 230))
		g.add_plant("trunk", "broadleaf", traits, 0.8, 0, Vector2(420, 180), true)
		g.add_source("dew", "sol", "dew", traits, 0, 0)
		var spot := Vector2(388, 226) if kind == "nightrider" else BANK
		weave(g, spot, kind)
		if kind == Botany.WATERLILY:
			var pad := g.cluster_by_id("seed").water_anchor
			check(ground.nearest_water(pad) == pad and ground.refusal(pad, 12) == &"water", "real aquatic anchor")
			var bad := GardenSnapshot.capture(g)
			bad.undergrowth[0].water_anchor = [300, 324]
			check(GardenSnapshot.restore(bad, ground) == null, "dry pad refused")
		g.apply(g.plan_transplant("sol", Vector2(690, 230)))
		check(not g.spawn_context(spot).has_sol_luna_pair, "historical gate closed")
		var copy := reopen(g)
		for i in 32:
			g.advance_step()
			copy._graph = null
			copy.advance_step()
		check(GardenSnapshot.to_json(g) == GardenSnapshot.to_json(copy), "dirty-cache replay " + kind)


func _pines() -> void:
	var g := GardenModel.new(ground)
	g.add_plant("sol", "red", traits, 1, 0, Vector2(160, 130))
	check(ground.has_needles(PINE) and not g.spawn_context(PINE).has_pine_link, "needles alone")
	g.add_plant("link", "red", traits, 1, 0, Vector2(215, 130))
	check(g.spawn_context(PINE).has_pine_link, "sheltering terminal connected")
	weave(g, PINE, "ghost_pipe")
	g.apply(g.plan_transplant("link", Vector2(600, 180)))
	check(not g.spawn_context(PINE).has_pine_link and reopen(g).knows("ghost_pipe"), "pine disconnect")


func _shore_visitor(seed: int) -> GardenModel:
	var g := GardenModel.new(ground)
	g.add_plant("sol", "red", traits, 1, 1, Vector2(300, 300))
	g.add_plant("luna", "moonbell", traits, 1, 2, Vector2(380, 246))
	g.add_plant("contact", "red", traits, 1, 3, Vector2(356, 321))
	g.add_source("pearl", "sol", "dew", traits, 0, 1)
	g.add_source("visitor", "sol", "red", traits, 0.25, seed)
	g.add_walker("carrier")
	g.apply(g.plan_transfer("visitor", "carrier"))
	return g


func _walker_replay() -> void:
	# Fixed revision-3 vectors pin the hash and selection order across runs.
	var found := {Botany.IRIS: 50, Botany.WATERLILY: 18, Botany.ARROWHEAD: 5}
	for kind: String in found:
		var garden := _shore_visitor(found[kind])
		for i in 7:
			garden.advance_step()
		var at_rest := GardenSnapshot.to_json(garden)
		garden.advance_step()
		var expected := GardenSnapshot.to_json(garden)
		check(garden.cluster_by_id("visitor").kind == kind, "committed walker " + kind)
		for fps in [30, 60, 120, 0]:
			var copy := GardenSnapshot.restore(JSON.parse_string(at_rest), ground)
			var clock := GardenClock.new(copy)
			if fps == 0:
				clock.advance(0.25)
			else:
				var remaining := 0.25
				for i in ceili(fps / 4.0):
					var delta := minf(1.0 / fps, remaining)
					clock.advance(delta)
					remaining -= delta
			check(GardenSnapshot.to_json(copy) == expected and reopen(copy).knows(kind),
				"last rest and emergent %s at %d FPS" % [kind, fps])
		var hitch := _shore_visitor(found[kind])
		var clock := GardenClock.new(hitch)
		clock.advance(4.0)
		check(clock.has_backlog() and GardenSnapshot.to_json(hitch) == expected, "hitch birth")
		clock.advance(0)
		for i in 8:
			garden.advance_step()
		check(GardenSnapshot.to_json(garden) == GardenSnapshot.to_json(hitch), "hitch continuation")


func _bough() -> void:
	for win: bool in [false, true]:
		var seed := 0
		while Botany.berry_wins(OAK, seed) != win:
			seed += 1
		var g := GardenModel.new(ground)
		g.add_plant("oak", "broadleaf", traits, 1, seed, OAK, true)
		g.add_plant("a", "red", traits, 1, 0, OAK + Vector2(-90, 0))
		g.add_plant("b", "red", traits, 1, 0, OAK + Vector2(90, 0))
		check(g._circuit().circuit_count(0) == 0, "two links do not imply loops")
		g.add_plant("c", "moonbell", traits, 1, 0, OAK + Vector2(0, 90))
		check(g._circuit().circuit_count(0) == 2, "two independent loops through host")
		var oak := g._plants.oak as GardenModel.Plant
		oak.vine_light = 0.75 - 1.0 / Botany.AGE_STEPS
		oak.vine_kind = Botany.climber(seed, true)
		g.discover(oak.vine_kind)
		var copy := reopen(g)
		g.advance_step()
		copy.advance_step()
		check(oak.berry_trial != null and oak.berry_trial.has_sol_luna_pair and oak.has_berries == win and g.knows(Botany.BERRY) == win
			and GardenSnapshot.to_json(g) == GardenSnapshot.to_json(copy), "first eligible bough draw")
		g.apply(g.plan_transplant("oak", Vector2(720, 180)))
		check(reopen(g).plant_by_id("oak").has_berries == win, "no reroll on transplant")
		var bad := GardenSnapshot.capture(g)
		bad.plants[0].bough.context.distinct_circuit_count = 1
		check(GardenSnapshot.restore(bad, ground) == null, "invalid bough trial")


func _legacy() -> void:
	var g := GardenModel.new(ground)
	g.add_plant("sol", "red", traits, 1, 0, Vector2(350, 320))
	g.add_plant("oak", "broadleaf", traits, 1, 0, OAK, true)
	g._plants.oak.vine_light = 0.5
	g._plants.oak.vine_kind = "porcelain_vine"
	g.discover("porcelain_vine")
	for row in [["nightrider", 6, Botany.SHADE, OAK], ["ghost_pipe", 3, Botany.NEEDLES, PINE]]:
		var patch := GardenModel.Cluster.new("old-" + row[0], row[0], traits, 0.25, row[1])
		patch.zone = row[2]
		patch.position = row[3]
		patch.accent = true
		g._record_cluster(patch)
		g.discover(patch.kind)
	# Freeze the interim mixed-pool record as well as earlier modulo colonies.
	var mixed := GardenModel.Cluster.new("interim", "carpet", traits, 0.25, 17)
	mixed.position = Vector2(722, 161)
	mixed.zone = Botany.MEADOW
	mixed.revision = Botany.MIXED_REVISION
	mixed.spawn = g.spawn_context(mixed.position)
	mixed.kind = g._patches.weighted(mixed.zone, mixed.position, 17, 0.25, mixed.spawn, Vector2.INF, mixed.revision)
	mixed.accent = mixed.kind not in Botany.MIXED_COVER
	g._record_cluster(mixed)
	g.discover(mixed.kind)
	g = reopen(g)
	g.add_source("dew", "sol", "dew", traits, 0, 0)
	weave(g, BANK, Botany.WATERLILY)
	check(reopen(g).cluster_ids().size() == 4, "mixed selection revisions")
