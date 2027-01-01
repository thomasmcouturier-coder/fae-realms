extends SceneTree
## Thirty full walking seeds. Each starts on a donor and finds its own root.
const TARGETS := ["hosta", "valley_lily", "poppy", Botany.ARROWHEAD, Botany.CRANBERRY]
const PINE := Vector2(1000, 180)
var ground := GardenGround.new(Rect2(0, 0, 1200, 760), PackedVector2Array([
	Vector2(30, 560), Vector2(1170, 560), Vector2(1170, 680), Vector2(30, 680)
]), PackedVector2Array([PINE]))
var traits := TraitVector.new(0, 0, 0, 0)
var failures := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + message)


func _garden(run: int) -> GardenModel:
	var g := GardenModel.new(ground)
	var sites := PackedVector2Array()
	for center: Vector2 in [Vector2(200, 180), Vector2(600, 180), PINE]:
		if center != PINE:
			_check(g.add_plant(str(center), "broadleaf", traits, 1, 0, center, true), "shade tree")
		for i in 6:
			sites.append(center + (Vector2.from_angle(i * TAU / 6) * 146).round())
	for y in [391, 530]:
		for i in 6:
			sites.append(Vector2(100 + 197*i, y))
	for i in sites.size():
		var id := "bloom%02d" % i
		var seed := "seed%02d" % i
		var visitor := "carrier%02d" % i
		var variation := hash([run, i])
		_check(g.add_plant(id, "red", traits, 1, i, sites[i])
			and g.add_source(seed, id, "red", traits, WalkerState.CAPACITY, variation)
			and g.add_walker(visitor) and g.apply(g.plan_transfer(seed, visitor)).accepted, "release " + seed)
	for tick in 16:
		_check(g.advance_step(), "settle the cohort")
	_check(g.cluster_ids().size() == 30, "30 weaves")
	return g


func _initialize() -> void:
	_catalogue()
	_charge_and_weights()
	_complementary_forms()
	_legacy_wash()
	_revision_four()
	var found := {}
	var complete := 0
	for run in 64:
		var g := _garden(run)
		var hits := 0
		for kind in TARGETS:
			if g.knows(kind):
				found[kind] = found.get(kind, 0) + 1
				hits += 1
		if hits == TARGETS.size():
			complete += 1
			if complete == 1:
				_replay(g)
		if failures:
			break
	print("30-weave gardens out of 64: ", found, ", all five: ", complete)
	for kind in TARGETS:
		_check(found.get(kind, 0) >= 24, "regular discoveries across independent gardens: " + kind)
	_check(complete > 0, "all five species in a single 30-weave garden")
	if failures == 0:
		print("Botanical diversity tests passed.")
	quit(int(failures > 0))


func _catalogue() -> void:
	for kind in [Botany.ROSE, Botany.IVY, Botany.CRANBERRY, Botany.ARROWHEAD,
			"heuchera", Botany.BLUEBERRY, Botany.HELLEBORE]:
		var plate := BotanicalBlueprint.lookup(kind)
		_check(plate.sprite != null and plate.sprite.atlas == BotanicalAtlas.SHEET
			and plate.sprite == BotanicalAtlas.tile(kind)
			and plate.sprite.region.end.y <= BotanicalAtlas.SHEET.get_height(), "baked tile " + kind)
	var seed := BotanicalAtlas.tile("white_rose_seed")
	_check(seed != null and seed.atlas == BotanicalAtlas.SHEET and not Botany.NAMES.has("white_rose_seed"),
		"sanctuary seed is an art slot only")
	for row in [[Botany.BLUEBERRY, Botany.NEEDLES, 0.55, &"uncommon", &"broad_leaf"],
			[Botany.HELLEBORE, Botany.SHADE, 0.35, &"rare", &"upright_bloom"]]:
		var plate := BotanicalBlueprint.lookup(row[0])
		_check(plate.spawn_weight == row[2] and plate.rarity_tier == row[3] and plate.growth_form == row[4]
			and Botany.reading(row[0]).contains(Botany.NOTES[row[1]]), "Book and blueprint " + row[0])
		for zone in Botany.WEIGHTS:
			_check(Botany.WEIGHTS[zone].has(row[0]) == (zone == row[1]), "habitat " + row[0])
	var rose := BotanicalBlueprint.lookup(Botany.ROSE)
	_check(rose.flower_count == 1 and rose.spawn_weight == 0.0, "one reserved white bloom")
	for zone in Botany.WEIGHTS:
		for reserved in [Botany.ROSE, Botany.IVY, "white_rose_seed"]:
			_check(not Botany.WEIGHTS[zone].has(reserved), "outside random draws " + reserved)
		for kind: String in Botany.WEIGHTS[zone]:
			var plate := BotanicalBlueprint.lookup(kind)
			if plate.rarity_tier == &"rare":
				_check(plate.spawn_weight >= 0.28 and plate.spawn_weight <= 0.38, "Rare " + kind)
			elif kind == "violet_thistle":
				_check(plate.rarity_tier == &"uncommon" and plate.spawn_weight == 0.35, "sanctuary thistle")
			elif plate.rarity_tier == &"uncommon":
				_check(plate.spawn_weight >= 0.55 and plate.spawn_weight <= 0.70, "Uncommon " + kind)
	for zone in [Botany.MARSH, Botany.NEEDLES]:
		_check(Botany.WEIGHTS[zone][Botany.CRANBERRY] == 60, "cranberry in " + zone)


func _charge_and_weights() -> void:
	_check(Botany.mobile_fraction(-1) == 0 and Botany.mobile_fraction(0.15625) == 0.625
		and Botany.mobile_fraction(0.25) == 1 and Botany.mobile_fraction(1) == 1, "normalized mobile charge")
	var grid := Botany.GroundIndex.new()
	var gate := SpawnContext.new(0.8, false, 0, 0, false, true)
	var spot := Vector2(925, 160)
	var known: Array[String] = ["cyclamen", "twinflower"]
	var legacy := {"cyclamen": 60, "lingonberry": 150, "toadstools": 105, "ghost_pipe": 18,
		"clubmoss": 150, "twinflower": 32, Botany.CRANBERRY: 90}
	var pool := {"cyclamen": 120, "lingonberry": 300, "toadstools": 210, "ghost_pipe": 36,
		"clubmoss": 300, "twinflower": 64, Botany.CRANBERRY: 180, Botany.BLUEBERRY: 165}
	var seen := {}
	_check(grid.weighted(Botany.NEEDLES, spot, 0, 0.156249, gate) == Botany.CARPET, "below cutoff")
	for i in 1024:
		for revision in [Botany.BOOK_REVISION, Botany.FORM_REVISION]:
			_check(grid.weighted(Botany.NEEDLES, spot, i, 0.25, gate, Vector2.INF, revision, known)
				== Botany.draw(legacy, spot, i), "historical pine draws")
		var expected := Botany.draw(pool, spot, i)
		seen[expected] = true
		for charge in [0.15625, 0.25]:
			_check(grid.weighted(Botany.NEEDLES, spot, i, charge, gate, Vector2.INF, Botany.REVISION, known)
				== expected, "exact novelty intervals at both charge limits")
	_check(seen.size() == pool.size(), "entire pool including eligible Mythic")


func _complementary_forms() -> void:
	var grid := Botany.GroundIndex.new()
	var spot := Vector2(290, 180)
	grid.add(spot + Vector2.LEFT * 100, "emerald_fern", true)
	var rare := Botany.GroundIndex.new()
	rare.add(spot, "lady_fern", true)
	var neighbours := rare.near(spot, 130)
	_check(not rare._fits(Botany.HELLEBORE, spot + Vector2.RIGHT * 120, neighbours)
		and rare._fits(Botany.HELLEBORE, spot + Vector2.RIGHT * 130, neighbours), "rare spacing for hellebore")
	var gate := SpawnContext.new()
	var empty := Botany.GroundIndex.new()
	var baseline_ferns := 0
	var nearby_ferns := 0
	for i in 512:
		var baseline := empty.weighted(Botany.SHADE, spot, i, 0.25, gate)
		var current := grid.weighted(Botany.SHADE, spot, i, 0.25, gate)
		if Botany.growth_form(baseline) == &"arching_fern":
			baseline_ferns += 1
		if Botany.growth_form(current) == &"arching_fern":
			nearby_ferns += 1
		var edge := spot + Vector2.RIGHT * 20
		_check(grid.weighted(Botany.SHADE, edge, i, 0.25, gate)
			== empty.weighted(Botany.SHADE, edge, i, 0.25, gate),
			"form pressure ends at 120 px")
	_check(nearby_ferns * 2 < baseline_ferns and nearby_ferns > 0, "bonus counters six fern plates without banning ferns")


func _revision_four() -> void:
	var g := GardenModel.new(ground)
	g.add_owner("nursery")
	for id in ["host", "shared"]:
		g.add_source(id, "nursery", "red", traits, 0.25, 45)
		g._weave(g._sources[id], Vector2(360, 120))
	var data := GardenSnapshot.capture(g)
	# This fixture predates the sanctuary thistle's 0.35 interval.
	var legacy := {"flower_grass": 100, "lavender": 68, "poppy": 38, "yarrow": 100, "violet_thistle": 60}
	var original := Botany.draw(legacy, Vector2(360, 120), 45, Botany.FORM_REVISION)
	data.undergrowth[0].kind = original
	data.discoveries[0] = original
	for entry in data.undergrowth:
		entry.revision = Botany.FORM_REVISION
	var copy := GardenSnapshot.restore(data, ground)
	_check(copy != null and GardenSnapshot.capture(copy) == data, "revision 4 keeps shared roots")


func _legacy_wash() -> void:
	var g := GardenModel.new(ground)
	var spot := Vector2(360, 120)
	g.add_owner("nursery")
	var seed := 0
	while Botany.matrix_kind(Botany.MEADOW, spot, seed) != "clover_turf":
		seed += 1
	g.add_source("old", "nursery", "red", traits, 0.1, seed)
	g._weave(g._sources.old, spot)
	var data := GardenSnapshot.capture(g)
	data.undergrowth[0].revision = Botany.BOOK_REVISION
	g = GardenSnapshot.restore(data, ground)
	_check(g != null and g.cluster_by_id("old").wash_only and g._patches.near(spot, 24).is_empty()
		and g._patches.near(spot, 24, true).size() == 1, "replay the old wash without a physical blocker")
	g.add_source("new", "nursery", "red", traits, 0.25, 54)
	g._weave(g._sources.new, spot)
	var saved := GardenSnapshot.to_json(g)
	var restored := GardenSnapshot.restore(JSON.parse_string(saved), ground)
	_check(g.cluster_by_id("new").accent and restored != null and GardenSnapshot.to_json(restored) == saved,
		"new colony reuses an old carpet location and reloads exactly")


func _replay(g: GardenModel) -> void:
	var json := GardenSnapshot.to_json(g)
	var copy := GardenSnapshot.restore(JSON.parse_string(json), ground)
	_check(copy != null and GardenSnapshot.to_json(copy) == json, "historical discovery prefixes")
	for id in g.cluster_ids():
		var patch := g.cluster_by_id(id)
		_check(patch.revision == Botany.REVISION and patch.charge == 0.25, "preserve the physical charge")
		if patch.kind == Botany.ARROWHEAD:
			_check(patch.water_anchor.is_finite() and ground.nearest_water(patch.water_anchor) == patch.water_anchor,
				"arrowhead floats in the shallows")
	var bad := GardenSnapshot.capture(g)
	bad.undergrowth[-1].discovery_count = 0
	_check(GardenSnapshot.restore(bad, ground) == null, "reject a backwards Book prefix")
	bad = GardenSnapshot.capture(g)
	bad.undergrowth[0].discovery_count = g.discoveries().size() + 1
	_check(GardenSnapshot.restore(bad, ground) == null, "reject a missing Book prefix")
