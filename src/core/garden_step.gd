class_name GardenStep
extends RefCounted
## One unpublished proposal. Only GardenModel installs it or allocates materials.

var frame: CircuitSolver.Frame
var lifecycle: Dictionary[String, PlantLifecycle] = {}
var offspring: Array[String] = []
var recovery: Dictionary[String, int] = {}
var offers: Array[String] = []
var bud_parent := ""
var motion: Dictionary[String, WalkerState] = {}  # Keyed by physical seed ID.
var sprouts: Dictionary[String, Vector2] = {}  # Same IDs, new planting orders.


static func preflight(model: GardenModel, full_light: bool) -> GardenStep:
	var step := GardenStep.new()
	var graph := model._circuit()
	step._propose_circuit(model, graph, full_light)
	if full_light:
		step._propose_growth(model)
	var needed := step.frame.beads.size() + step.offspring.size() + step.offers.size()
	if not step.bud_parent.is_empty():
		needed += 1
	if needed > GardenModel.MAX_COUNTER - model._next_material_id:
		return null
	step._propose_walkers(model, graph)
	if full_light:
		step._propose_settling(model, graph)
		if step.sprouts.size() > GardenModel.MAX_COUNTER - model._next_planting_order:
			return null
	return step


func _propose_circuit(model: GardenModel, graph: CircuitGraph, full_light: bool) -> void:
	var stored := PackedFloat64Array()
	var vacant: Dictionary[String, float] = {}
	var flowers: Dictionary[String, int] = {}
	for site in graph.sites:
		var plant := model._plants[site.id]
		if not site.relay and not model._walkers.is_empty():
			flowers[site.id] = stored.size()
		stored.append(plant.charge)
		if site.contact.is_finite() and not model._holds(site.id, "dew"):
			vacant[site.id] = plant.condensation
	var mobile: Dictionary[String, CircuitSolver.Mobile] = {}
	if not flowers.is_empty():
		# Only previously committed arrivals can draw from this frame.
		for id in model._sources:
			var source := model._sources[id]
			var state: WalkerState = model._walkers.get(source.owner_id)
			if state != null and state.activity == WalkerState.Activity.AT_SITE and flowers.has(state.site_id):
				mobile[id] = CircuitSolver.Mobile.new(flowers[state.site_id], source.charge)
	frame = CircuitSolver.step(graph, stored, full_light, vacant, mobile)


func _propose_growth(model: GardenModel) -> void:
	var seek_bud := not model.has_viable_lineage("moonbell")
	var contacts: Dictionary[String, Vector2] = {}
	if seek_bud:
		contacts = model.shore_contacts()
	for id in model._plants:
		var plant := model._plants[id]
		var life := plant.lifecycle
		if life.ordinary_source_id.is_empty():
			life = life.copy()
			if life.advance_light():
				offspring.append(id)
			lifecycle[id] = life
		# A flower finishing growth can bear a bud before its first circuit frame.
		if seek_bud and plant.kind == "red" and life.is_mature():
			if contacts.has(id) or (not plant.lifecycle.is_mature()
					and CircuitGraph.contact_at(model._ground, plant.position).is_finite()):
				bud_parent = id
				seek_bud = false
	for kind in model._recovery:
		var progress := 0 if model.has_viable_lineage(kind) else model._recovery[kind] + 1
		if progress == PlantLifecycle.RECOVERY_STEPS:
			offers.append(kind)
			progress = 0
		recovery[kind] = progress


# Sample the proposed stationary frame. Newly ripened seeds first participate
# on the following step. No movement or material handoff occurs in preflight.
func _propose_walkers(model: GardenModel, graph: CircuitGraph) -> void:
	if not model._automatic_departures and model._walkers.is_empty():
		return
	var steering: WalkerSteering
	for id in model._sources:
		var source := model._sources[id]
		var owner := source.owner_id
		var current: WalkerState = model._walkers.get(owner)
		if frame.mobile_receipts.has(id) and source.charge + frame.mobile_receipts[id] >= WalkerState.CAPACITY:
			continue  # A full visitor stays at its flower, even if another rise appears.
		if current == null:
			if not model._automatic_departures or not model._departure_refusal(source).is_empty():
				continue
			current = WalkerState.new(owner, model._plants[owner].position)
		if steering == null:
			steering = WalkerSteering.new(graph, frame.charge, model._walker_navigation())
		var next := steering.propose(current)
		if model.is_walker(owner) or next.activity == WalkerState.Activity.WALKING:
			motion[id] = next


func _propose_settling(model: GardenModel, graph: CircuitGraph) -> void:
	# Only visitors already present at step start have a receipt entry. Read
	# their old charge so neither arrival nor the final receipt earns rest.
	var seeds := frame.mobile_receipts.keys()
	seeds.sort()
	for id in seeds:
		var source := model._sources[id]
		if source.charge != WalkerState.CAPACITY:
			continue
		var state := model._walkers[source.owner_id]
		if state.rest_steps < WalkerState.REST_STEPS:
			state = state.copy()
			state.rest_steps += 1
			motion[id] = state
		if state.rest_steps == WalkerState.REST_STEPS:
			var spot := WalkerSettling.choose(state.position, source.variation_seed, model._ground,
				graph, frame.charge, _can_settle_at.bind(model, state.position))
			if spot.is_finite():
				sprouts[id] = spot
				motion.erase(id)


func _can_settle_at(spot: Vector2, model: GardenModel, origin: Vector2) -> bool:
	for id in sprouts:
		if spot.distance_to(sprouts[id]) < 2 * GardenGround.FLOWER_RADIUS:
			return false
	return (model._placement_refusal(spot, GardenGround.FLOWER_RADIUS).is_empty()
		and model._walker_navigation().is_clear(origin, spot))
