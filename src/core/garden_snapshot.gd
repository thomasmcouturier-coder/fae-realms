class_name GardenSnapshot
extends RefCounted
## In-memory save format. GardenSaveV2 owns disk access and backup rotation.

const VERSION := 2
const PATH := "user://garden_v2.json"
const LISTS := ["owners", "walkers", "plants", "sources", "discoveries"]
const FIELDS := LISTS + ["version", "next_planting_order", "next_material_id", "recovery"]
const MATERIAL_FIELDS := ["id", "kind", "traits", "charge", "variation_seed"]
const SOURCE_FIELDS := MATERIAL_FIELDS + ["owner_id"]
const CLUSTER_FIELDS := MATERIAL_FIELDS + ["zone", "position"]
const PLANT_FIELDS := MATERIAL_FIELDS + [
	"position", "planting_order", "growth_steps", "renewal_steps", "ordinary_source_id", "awake", "condensation",
]


static func capture(model: GardenModel) -> Dictionary:
	var owners: Array[String] = []
	var walkers := []
	var cargo: Dictionary[String, String] = {}
	var sources := []
	for id in model.source_ids():
		var source := model.source_by_id(id)
		var entry := _material(source)
		entry["owner_id"] = source.owner_id
		sources.append(entry)
		if model.is_walker(source.owner_id):
			cargo[source.owner_id] = id
	var plants := []
	for id in model.owner_ids():
		if id == GardenModel.STARTER_ROOT:
			continue
		var plant := model.plant_by_id(id)
		if model.is_walker(id):
			walkers.append(WalkerSnapshot.capture(model, id, cargo.get(id, "")))
		elif plant == null:
			owners.append(id)
		else:
			var entry := _material(plant)
			entry["position"] = [plant.position.x, plant.position.y]
			entry["planting_order"] = plant.planting_order
			entry["awake"] = plant.awake
			entry["vine_steps"] = plant.vine_steps
			entry["vine_light"] = plant.vine_light
			entry["vine_kind"] = plant.vine_kind
			if plant.berry_trial != null:
				entry["bough"] = {
					"revision": plant.berry_revision,
					"origin": [plant.berry_origin.x, plant.berry_origin.y],
					"context": plant.berry_trial.capture(plant.berry_revision),
					"berries": plant.has_berries,
				}
			entry["condensation"] = plant.condensation
			entry["growth_steps"] = plant.lifecycle.growth_steps
			entry["renewal_steps"] = plant.lifecycle.renewal_steps
			entry["ordinary_source_id"] = plant.lifecycle.ordinary_source_id
			plants.append(entry)
	var undergrowth := []
	for id in model.cluster_ids():
		var cluster := model.cluster_by_id(id)
		var entry := _material(cluster)
		entry["position"] = [cluster.position.x, cluster.position.y]
		entry["zone"] = cluster.zone
		entry["growth_steps"] = cluster.growth_steps
		entry["colony"] = cluster.accent
		if cluster.spawn != null:
			entry["revision"] = cluster.revision
			entry["context"] = cluster.spawn.capture(cluster.revision)
			if cluster.revision >= Botany.BOOK_REVISION:
				entry["discovery_count"] = cluster.discovery_count
			if cluster.shared_root:
				entry["shared_root"] = cluster.host_id
			if cluster.revision >= Botany.MATRIX_REVISION:
				entry["matrix_kind"] = cluster.matrix_kind
			if cluster.water_anchor.is_finite():
				entry["water_anchor"] = [cluster.water_anchor.x, cluster.water_anchor.y]
		undergrowth.append(entry)
	var data := {
		"version": VERSION,
		"weather": {"seed": model._weather_seed, "tick": model._weather_tick, "nacreous": model.nacreous_clouds_active},
		"undergrowth": undergrowth,
		"owners": owners,
		"walkers": walkers,
		"plants": plants,
		"sources": sources,
		"discoveries": model.discoveries(),
		"next_planting_order": model._next_planting_order,
		"next_material_id": model._next_material_id,
		"recovery": {}.merged(model._recovery),
	}
	var home := model.sanctuary
	if model._sources.has(GardenSanctuary.MATERIAL) or home.resident_id == GardenSanctuary.KIARA:
		var record := {"material_id": GardenSanctuary.MATERIAL, "tree_id": home.tree_id,
			"stalk_slot": home.stalk_slot, "yarrow_id": home.yarrow_id, "thistle_id": home.thistle_id}
		if home.resident_id == GardenSanctuary.KIARA:
			record["resident_id"] = String(home.resident_id)
			record["ivy_origin"] = [home.ivy_origin.x, home.ivy_origin.y]
			record["flower_count"] = 1
			record["is_variegated"] = home.resting
		data["sanctuary"] = record
	if model.chronicle != null:
		data["chronicle"] = model.chronicle.capture()
	return data


static func _material(material: GardenModel.PhysicalMaterial) -> Dictionary:
	return {
		"id": material.id,
		"kind": material.kind,
		"traits": material.traits.to_array(),
		"charge": material.charge,
		"variation_seed": material.variation_seed,
	}


## JSON decimal parsing can move a double by one ULP even with full_precision.
## Keep capture() numeric. Encode electrical values exactly only at the text boundary.
static func to_json(model: GardenModel) -> String:
	var data := capture(model)
	for entry in data["plants"]:
		entry["charge"] = _exact(entry["charge"])
		entry["condensation"] = _exact(entry["condensation"])
		entry["vine_light"] = _exact(entry["vine_light"])
		if entry.has("bough"):
			entry.bough.context.local_charge = _exact(entry.bough.context.local_charge)
	for entry in data["sources"] + data["undergrowth"]:
		entry["charge"] = _exact(entry["charge"])
	for entry in data["undergrowth"]:
		if entry.has("context"):
			entry.context.local_charge = _exact(entry.context.local_charge)
	for entry in data["walkers"]:
		if entry.has("departure_potential"):
			entry["departure_potential"] = _exact(entry["departure_potential"])
	return JSON.stringify(data, "", true, true)


static func _exact(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return "f64:" + bytes.hex_encode()


static func _electrical(value: Variant) -> float:
	if _number(value):
		return value
	if not value is String or not value.begins_with("f64:") or value.length() != 20:
		return NAN
	var digits: String = value.substr(4)
	for digit in digits:
		if digit not in "0123456789abcdef":
			return NAN
	return digits.hex_decode().decode_double(0)


## Build a private candidate. Check cross-references before returning it to the caller.
static func restore(data: Variant, ground: GardenGround = null) -> GardenModel:
	# Earlier v2 dictionaries predate both the cluster list and tree counters.
	var fields_root := FIELDS + ["weather"] if data is Dictionary and data.has("weather") else FIELDS
	if data is Dictionary and data.has("chronicle"):
		fields_root = fields_root + ["chronicle"]
	if data is Dictionary and data.has("sanctuary"):
		fields_root = fields_root + ["sanctuary"]
	var legacy := _matches(data, fields_root)
	if not legacy and not _matches(data, fields_root + ["undergrowth"]):
		return null
	if not _number(data["version"]) or data["version"] != VERSION:
		return null
	for key in LISTS:
		if not data[key] is Array:
			return null
	if not _uint(data["next_planting_order"]) or not _uint(data["next_material_id"]):
		return null
	var model := GardenModel.new(ground)
	if data.has("weather"):
		var weather: Variant = data.weather
		if not _matches(weather, ["seed", "tick", "nacreous"]) or not _uint(weather.seed, GardenModel.MAX_VARIATION_SEED) \
				or not _uint(weather.tick, GardenModel.MAX_COUNTER - 1) \
				or not weather.nacreous is bool:
			return null
		model._weather_seed = int(weather.seed)
		model._weather_tick = int(weather.tick)
		model._nacreous = weather.nacreous
		var winning := model.cloud_cycle(model._weather_tick)
		if model._nacreous and (not winning or model._weather_tick == 0 or GardenModel.CLOUDS not in data.discoveries):
			return null
		if winning and GardenModel.at_dusk(model._weather_tick) and not model._nacreous:
			return null
	model._next_material_id = int(data["next_material_id"])
	var recovery: Variant = data["recovery"]
	if not recovery is Dictionary:
		return null
	if not recovery.is_empty():
		model.add_starter_root(recovery.has("pine"))
		if not _matches(recovery, model._recovery.keys()):
			return null
	for id in data["owners"]:
		if id is String and id == GardenSanctuary.OWNER and not model._owners.has(id):
			model._owners[id] = RefCounted.new()
			continue
		if not id is String or not model.add_owner(id):
			return null
	for entry in data["walkers"]:
		var id: Variant = entry.get("id") if entry is Dictionary else entry
		if not id is String or not model.add_walker(id):
			return null
	for entry in data["plants"]:
		var fields := PLANT_FIELDS if legacy else PLANT_FIELDS + ["vine_steps"]
		if not legacy and entry is Dictionary and entry.has("vine_light"):
			fields = fields + ["vine_light"]
			if entry.has("vine_kind"):
				fields = fields + ["vine_kind"]
				if entry.has("bough"):
					fields = fields + ["bough"]
		if not _restore_material(model, entry, fields):
			return null
	if data["next_planting_order"] < model._next_planting_order:
		return null
	model._next_planting_order = int(data["next_planting_order"])
	for entry in data["sources"]:
		if not _restore_material(model, entry, SOURCE_FIELDS):
			return null
	if not _restore_origins(model, data["walkers"]):
		return null
	for kind in model._recovery:
		var steps: Variant = recovery[kind]
		if not _uint(steps, PlantLifecycle.RECOVERY_STEPS - 1):
			return null
		if steps != 0 and model.has_viable_lineage(kind):
			return null
		model._recovery[kind] = int(steps)
	for kind in data["discoveries"]:
		if not kind is String or not model.discover(kind):
			return null
	var clusters: Variant = data.get("undergrowth", [])
	if not clusters is Array:
		return null
	var previous_layout := Botany.GroundIndex.new()
	var min_discoveries := 0
	for entry in clusters:
		if not _restore_material(model, entry, CLUSTER_FIELDS, previous_layout):
			return null
		if int(entry.get("revision", 0)) >= Botany.BOOK_REVISION:
			if entry.discovery_count < min_discoveries:
				return null
			min_discoveries = int(entry.discovery_count)
		if entry.get("colony", false):
			min_discoveries = maxi(min_discoveries, model.discoveries().find(entry.kind) + 1)
	# A long weaving trip must have a chain of earlier land colonies.
	for walker: WalkerState in model._walkers.values():
		if walker == null or walker.activity != WalkerState.Activity.WEAVING:
			continue
		var origin := model._plants[walker.site_id].position
		if maxf(origin.distance_to(walker.weave_target), origin.distance_to(walker.position)) <= WalkerSettling.FRINGE + 0.001:
			continue
		var local := model._patches.near(origin, WalkerSettling.FRINGE + 0.001)
		var supported := false
		for patch in WalkerSettling.connected(origin, ground, model._patches, local):
			if patch.position.distance_to(walker.weave_target) < WalkerSettling.STEP_REACH \
					and not ground.crosses_water(patch.position, walker.weave_target):
				supported = true
				break
		if not supported:
			return null
	for tree in model._plants.values():
		if tree.vine_steps > 0 and not model.knows(tree.vine_kind):
			return null
		if tree.has_berries and not model.knows(Botany.BERRY):
			return null
	# Rebuilding discoveries must never enqueue a historical cue.
	if data.has("chronicle"):
		model.chronicle = GardenChronicle.restore(data.chronicle, model.discoveries())
		if model.chronicle == null:
			return null
	if not _restore_sanctuary(model, data):
		return null
	return model


static func _restore_sanctuary(g: GardenModel, data: Dictionary) -> bool:
	var pending := g._sources.has(GardenSanctuary.MATERIAL)
	var planted := g._undergrowth.has(GardenSanctuary.MATERIAL)
	var seen := g.chronicle != null and "kiara" in g.chronicle.seen
	if pending != g._owners.has(GardenSanctuary.OWNER) or planted != seen or planted != g.knows("kiara"):
		return false
	if not data.has("sanctuary"):
		return not pending and not planted
	var record: Variant = data.sanctuary
	var fields := ["material_id", "tree_id", "stalk_slot", "yarrow_id", "thistle_id"]
	if planted:
		fields += ["resident_id", "ivy_origin", "flower_count", "is_variegated"]
	if pending == planted or not _matches(record, fields) or record.material_id != GardenSanctuary.MATERIAL:
		return false
	if not record.tree_id is String or not record.yarrow_id is String or not record.thistle_id is String:
		return false
	if not _number(record.stalk_slot) or (record.stalk_slot != -1 and not _uint(record.stalk_slot, 1)):
		return false
	var home := g.sanctuary
	home.tree_id = record.tree_id
	home.stalk_slot = int(record.stalk_slot)
	home.yarrow_id = record.yarrow_id
	home.thistle_id = record.thistle_id
	if pending:
		if home.tree_id.is_empty():
			return home.stalk_slot == -1 and home.yarrow_id.is_empty() and home.thistle_id.is_empty()
		return not home.triangle(g).is_empty()
	if record.resident_id != "kiara" or not _uint(record.flower_count, 1) or record.flower_count != 1 \
			or not record.is_variegated is bool or not g.knows(Botany.ROSE) or not g.knows(Botany.IVY):
		return false
	home.resident_id = GardenSanctuary.KIARA
	home.ivy_origin = _point(record.ivy_origin)
	var yarrow := g.cluster_by_id(home.yarrow_id)
	var thistle := g.cluster_by_id(home.thistle_id)
	if yarrow == null or yarrow.kind != "yarrow" or thistle == null or thistle.kind != "violet_thistle" \
			or not g._ground.refusal(home.ivy_origin, GardenGround.radius("broadleaf")).is_empty():
		return false
	var points := GardenSanctuary.vertices(home.ivy_origin, yarrow.position, thistle.position)
	if not GardenSanctuary.inside(points, g._undergrowth[GardenSanctuary.MATERIAL].position):
		return false
	if not home.resting:
		return home.stalk_slot == -1 and not record.is_variegated
	var tree: GardenModel.Plant = g._plants.get(home.tree_id)
	if not record.is_variegated or tree == null or home.stalk_slot not in tree.ivy_slots():
		return false
	tree.variegated_slot = home.stalk_slot
	return true


static func _restore_material(model: GardenModel, entry: Variant, fields: Array,
		previous_layout: Botany.GroundIndex = null) -> bool:
	var patch := fields == CLUSTER_FIELDS
	if patch and entry is Dictionary and entry.has("growth_steps"):
		fields = fields + ["growth_steps"]
		if entry.has("colony"):
			fields = fields + ["colony"]
			if entry.has("revision"):
				fields = fields + ["revision", "context"]
				if not _uint(entry.revision, Botany.REVISION):
					return false
				if entry.revision >= Botany.BOOK_REVISION:
					fields = fields + ["discovery_count"]
				if entry.revision >= Botany.FORM_REVISION and entry.has("shared_root"):
					fields = fields + ["shared_root"]
				if entry.revision >= Botany.MATRIX_REVISION:
					fields = fields + ["matrix_kind"]
				if entry.get("kind") in [Botany.WATERLILY, Botany.ARROWHEAD]:
					fields = fields + ["water_anchor"]
		elif entry.has("accent"):
			fields = fields + ["accent"]
	if not _matches(entry, fields):
		return false
	if not entry["id"] is String or not entry["kind"] is String:
		return false
	if not _uint(entry["variation_seed"], GardenModel.MAX_VARIATION_SEED):
		return false
	var id: String = entry["id"]
	if id.begins_with(GardenModel.GENERATED_PREFIX):
		var suffix := id.trim_prefix(GardenModel.GENERATED_PREFIX)
		if suffix.length() > str(GardenModel.MAX_COUNTER).length() or not suffix.is_valid_int():
			return false
		var serial := suffix.to_int()
		if str(serial) != suffix or serial < 0 or serial >= model._next_material_id:
			return false
	var charge := _electrical(entry["charge"])
	var traits := TraitVector.from_array(entry["traits"])
	var variation := int(entry["variation_seed"])
	if id == GardenSanctuary.MATERIAL:
		# A deliberate rose has no weighted ticket. Restore it in weave order
		# so subsequent spacing checks see the same occupied patch.
		if model._sources.has(id) or model._undergrowth.has(id) or charge != 0 or variation != 0 \
				or traits == null or traits.to_array() != [0.0, 0.0, 0.0, 0.0]:
			return false
		if fields == SOURCE_FIELDS and entry.kind == GardenSanctuary.SEED and entry.owner_id == GardenSanctuary.OWNER:
			model._store_source(GardenModel.Source.new(id, entry.kind, traits, 0, 0), entry.owner_id)
			return true
		if fields != CLUSTER_FIELDS + ["growth_steps", "colony"] or entry.kind != Botany.ROSE \
				or entry.zone != Botany.SHADE or not entry.colony is bool or not entry.colony \
				or not _uint(entry.growth_steps) or entry.growth_steps != Botany.CARPET_STEPS:
			return false
		var root := _point(entry.position)
		if not model._placement_refusal(root, GardenGround.FLOWER_RADIUS).is_empty():
			return false
		model._record_cluster(GardenSanctuary.rose_at(root, traits))
		return true
	if entry.kind in [GardenSanctuary.SEED, Botany.ROSE] or entry.get("owner_id") == GardenSanctuary.OWNER:
		return false
	if not model._valid_material(id, entry["kind"], traits, charge, variation):
		return false
	if patch:
		var zone: Variant = entry["zone"]
		var spot := _point(entry["position"])
		if not zone is String or zone == Botany.VINES or not Botany.SPECIES.has(zone):
			return false
		var age: Variant = entry.get("growth_steps", Botany.CARPET_STEPS)
		if not _uint(age, Botany.CARPET_STEPS) or charge < WalkerState.MIN_CHARGE or charge > WalkerState.CAPACITY:
			return false
		if model._ground == null or not model._ground.refusal(spot, GardenGround.FLOWER_RADIUS).is_empty():
			return false
		var context: SpawnContext
		var pad := Vector2.INF
		var kind: String
		var accent: bool
		var separation := float(WalkerSettling.SEPARATION)
		if entry.has("revision"):
			context = _context(entry)
			if context == null:
				return false
			# Dynamic facts are historical. Only fixed terrain and earlier
			# reservations may be queried again during replay.
			var candidate := model._ground.shallow_anchor(spot) if zone == Botany.MARSH else Vector2.INF
			var revision := int(entry.revision)
			if revision >= Botany.MATRIX_REVISION and entry.matrix_kind != Botany.matrix_kind(zone, spot, variation):
				return false
			# The Book is append-only. Reconstruct the prefix at this draw, including
			# discoveries made outside weaving, without rerolling against today's Book.
			var known: Array[String] = []
			if revision >= Botany.BOOK_REVISION:
				if not _uint(entry.discovery_count, model._discoveries.size()):
					return false
				var count := int(entry.discovery_count)
				var book := model.discoveries()
				known = book.slice(0, count)
				if entry.kind != Botany.CARPET and entry.kind not in known:
					if count == book.size() or book[count] != entry.kind:
						return false
			if entry.has("shared_root"):
				var host := model._patches.root_at(spot)
				if host.is_empty() or entry.shared_root != host:
					return false
				kind = Botany.CARPET
			else:
				kind = model._patches.weighted(zone, spot, variation, charge, context, candidate, revision, known)
			accent = kind != Botany.CARPET and (revision >= Botany.MATRIX_REVISION or kind not in Botany.MIXED_COVER)
			if Botany.is_pad(kind):
				pad = _point(entry.get("water_anchor"))
				if pad != candidate or not pad.is_finite():
					return false
			# Only the first weighted table allowed low patch centres at 22 px.
			if revision == Botany.MIXED_REVISION and (not accent or pad.is_finite()):
				separation = Botany.MATRIX_DISTANCE
		else:
			kind = model._patches.choose(zone, spot, variation, charge)
			accent = kind != Botany.CARPET and kind not in Botany.COVER[zone]
		if entry.has("colony"):
			if entry["kind"] != kind or not entry["colony"] is bool or entry["colony"] != accent:
				return false
			if kind != Botany.CARPET and not model.knows(kind):
				return false
		elif entry.has("accent"):
			# Validate 10D in its original 52 px layout before applying colony spacing.
			var prior := previous_layout.choose(zone, spot, variation, charge, 52.0)
			var focal: bool = prior != Botany.CARPET and prior not in Botany.COVER[zone]
			if entry["kind"] != prior or not entry["accent"] is bool or entry["accent"] != focal:
				return false
			if prior != Botany.CARPET and not model.knows(prior):
				return false
			previous_layout.add(spot, prior, focal)
			if kind != Botany.CARPET and not model.knows(kind):
				model.discover(kind)
		else:
			# Validate the original table before migrating retired scraps and
			# crowded 10B/10C species in their original weave order.
			var old: String = entry["kind"]
			var aliases := {"ivy": "wood_moss", "ampelopsis": "wood_sorrel"}
			var was: String = aliases.get(old, old)
			if not model.knows(old) or old in aliases.values():
				return false
			var low := Botany.ground_species(zone, variation, charge, false, {})
			var full := Botany.ground_species(zone, variation, charge, true, {})
			if was != full and was != low:
				return false
			if kind != Botany.CARPET and not model.knows(kind):
				model.discover(kind)
		# Trees may move after weaving. Only the fixed shoreline is still authoritative.
		if CircuitGraph.contact_at(model._ground, spot).is_finite() != (zone == Botany.MARSH):
			return false
		var historical: bool = entry.get("revision", 0) < Botany.FORM_REVISION
		for patch_near in model._patches.near(spot, WalkerSettling.SEPARATION, historical):
			if entry.get("shared_root") == patch_near.id:
				continue
			if patch_near.accent or spot.distance_to(patch_near.position) < separation:
				return false
		var cluster := GardenModel.Cluster.new(id, kind, traits, charge, variation)
		cluster.position = spot
		cluster.shared_root = entry.has("shared_root")
		cluster.host_id = entry.get("shared_root", "")
		cluster.zone = zone
		cluster.growth_steps = int(age)
		cluster.accent = accent
		cluster.revision = int(entry.get("revision", 0))
		cluster.matrix_kind = entry.get("matrix_kind", "")
		cluster.discovery_count = int(entry.get("discovery_count", 0))
		cluster.spawn = context
		cluster.water_anchor = pad
		model._record_cluster(cluster)
		return true
	if fields != SOURCE_FIELDS:
		var plant := GardenModel.Plant.new(id, entry["kind"], traits, charge, variation)
		return _restore_plant(model, entry, plant)
	if not entry["owner_id"] is String or not model._owners.has(entry["owner_id"]):
		return false
	if not model._valid_source_charge(entry["owner_id"], charge):
		return false
	if entry["kind"] == "dew" and not model._can_hold_dew(entry["owner_id"]):
		return false
	var source := GardenModel.Source.new(id, entry["kind"], traits, charge, variation)
	model._store_source(source, entry["owner_id"])
	return true


static func _context(entry: Dictionary) -> SpawnContext:
	if not _uint(entry.revision, Botany.REVISION) or entry.revision < Botany.MIXED_REVISION:
		return null
	var facts: Variant = entry.context
	var schema := SpawnContext.new().capture(int(entry.revision))
	if not _matches(facts, schema.keys()):
		return null
	var charge := _electrical(facts.local_charge)
	if not is_finite(charge) or charge < 0 or charge > CircuitSolver.CAPACITY:
		return null
	if not _uint(facts.distinct_circuit_count) or not _uint(facts.tree_age_stage, Botany.VINE_STAGES):
		return null
	for key in schema:
		if schema[key] is bool and not facts[key] is bool:
			return null
	return SpawnContext.new(charge, facts.has_sol_luna_pair, int(facts.distinct_circuit_count),
		int(facts.tree_age_stage), facts.get("is_night", facts.get("is_night_or_reflected", false)),
		facts.has_pine_link, facts.has_nearby_dew_pearl,
		facts.get("has_reflected_night", false), facts.get("nacreous_clouds_active", false))


static func _point(xy: Variant) -> Vector2:
	if not xy is Array or xy.size() != 2 or not _number(xy[0]) or not _number(xy[1]):
		return Vector2.INF
	return Vector2(xy[0], xy[1])


static func _restore_plant(model: GardenModel, entry: Dictionary, plant: GardenModel.Plant) -> bool:
	var spot := _point(entry["position"])
	if not _uint(entry["planting_order"], GardenModel.MAX_COUNTER - 1):
		return false
	# Strictly increasing, with gaps allowed. A missing last plant can leave a trailing gap too.
	if entry["planting_order"] < model._next_planting_order:
		return false
	if not _uint(entry["growth_steps"], PlantLifecycle.MATURITY_STEPS):
		return false
	if not _uint(entry["renewal_steps"], PlantLifecycle.RENEWAL_STEPS - 1):
		return false
	if not entry["ordinary_source_id"] is String:
		return false
	plant.lifecycle.growth_steps = int(entry["growth_steps"])
	plant.lifecycle.renewal_steps = int(entry["renewal_steps"])
	plant.lifecycle.ordinary_source_id = entry["ordinary_source_id"]
	if not plant.lifecycle.is_valid() or not model._planting_refusal(plant.kind, plant.charge, spot).is_empty():
		return false
	if not entry["awake"] is bool:
		return false
	plant.awake = entry["awake"]
	var vines: Variant = entry.get("vine_steps", 0)
	if entry.has("vine_light"):
		plant.vine_light = _electrical(entry["vine_light"])
		if not is_finite(plant.vine_light) or plant.vine_light < 0 or plant.vine_light > 1:
			return false
		if not _uint(vines, Botany.VINE_STAGES) or int(vines) != plant.vine_steps:
			return false
	else:
		# Commit 10B recorded six discrete lengths without partial progress.
		if not _uint(vines, 6):
			return false
		plant.vine_light = ceilf(float(vines) * Botany.VINE_STAGES / 6.0) / Botany.VINE_STAGES
	if entry.has("vine_kind"):
		if not entry["vine_kind"] is String:
			return false
		plant.vine_kind = entry["vine_kind"]
		if plant.vine_steps == 0 and not plant.vine_kind.is_empty():
			return false
		# Later moves can change charge and neighbours, but never the seed's two possible vines.
		if plant.vine_steps > 0 and plant.vine_kind != Botany.climber(plant.variation_seed, false) \
				and plant.vine_kind != Botany.climber(plant.variation_seed, true):
			return false
	elif plant.vine_steps > 0:
		plant.vine_kind = Botany.species(Botany.VINES, plant.variation_seed)
	if entry.has("bough"):
		var bough: Variant = entry.bough
		if not _matches(bough, ["revision", "context", "origin", "berries"]) or not bough.berries is bool:
			return false
		plant.berry_trial = _context(bough)
		plant.berry_origin = _point(bough.origin)
		if plant.berry_trial == null or not Botany.eligible(Botany.BERRY, plant.berry_trial) \
				or plant.berry_trial.tree_age_stage > plant.vine_steps or model._ground == null \
				or not model._ground.refusal(plant.berry_origin, GardenGround.radius("broadleaf")).is_empty():
			return false
		plant.berry_revision = int(bough.revision)
		plant.has_berries = Botany.berry_wins(plant.berry_origin, plant.variation_seed)
		if plant.has_berries != bough.berries:
			return false
	if plant.vine_light > 0 and not plant.awake:
		return false
	plant.condensation = _electrical(entry["condensation"])
	if plant.awake and (plant.kind != "broadleaf" or not plant.lifecycle.is_mature()):
		return false
	if not is_finite(plant.condensation) or plant.condensation < 0.0 or plant.condensation >= CircuitSolver.DEW_THRESHOLD:
		return false
	if plant.condensation > 0.0 and (not plant.lifecycle.is_mature() or plant.kind in ["broadleaf", "pine"]
			or not CircuitGraph.contact_at(model._ground, spot, GardenGround.radius(plant.kind)).is_finite()):
		return false
	model._next_planting_order = int(entry["planting_order"])
	model._root(plant, spot)
	return true


static func _restore_origins(model: GardenModel, walkers: Array) -> bool:
	var claimed: Dictionary[String, GardenModel.Plant] = {}
	for id in model._plants:
		var plant := model._plants[id]
		var seed := plant.lifecycle.ordinary_source_id
		if seed.is_empty():
			continue
		var source: GardenModel.Source = model._sources.get(seed)
		if source == null or source.kind != plant.kind or claimed.has(seed):
			return false
		if source.owner_id != id and not model.is_walker(source.owner_id):
			return false
		claimed[seed] = plant

	var occupied: Dictionary[String, String] = {}
	for id in model._sources:
		var source := model._sources[id]
		var owner := source.owner_id
		var parent: GardenModel.Plant = model._plants.get(owner)
		if model.is_walker(owner):
			# A walker can outlive its parent.
			if source.kind != "red" or occupied.has(owner):
				return false
			occupied[owner] = id
		elif owner == GardenModel.STARTER_ROOT:
			if not model._valid_offer(source):
				return false
		elif parent != null and GardenGround.radius(source.kind) > 0.0:
			if not parent.can_bear(source.kind):
				return false
			if parent.kind == source.kind:
				if parent.lifecycle.ordinary_source_id != id:
					return false
			elif occupied.has(owner):
				return false
			else:
				occupied[owner] = id
		elif id.begins_with(GardenModel.GENERATED_PREFIX) and source.kind != "dew":
			return false
	# Only now are both the unique cargo and any living origin known.
	for entry in walkers:
		var owner: String = entry if entry is String else entry["id"]
		var seed: String = occupied.get(owner, "")
		var walker := WalkerSnapshot.decode(model, entry, seed, claimed.get(seed))
		if walker == null:
			return false
		if walker.automatic:
			model._owners[owner] = GardenModel.AutomaticWalker.new()
		model._walkers[owner] = walker.motion
	return true


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


static func _uint(value: Variant, maximum: int = GardenModel.MAX_COUNTER) -> bool:
	return _number(value) and value >= 0 and value <= maximum and value == int(value)


## Reject fields the model would silently discard on the next save.
static func _matches(value: Variant, fields: Array) -> bool:
	return value is Dictionary and value.size() == fields.size() and value.has_all(fields)
