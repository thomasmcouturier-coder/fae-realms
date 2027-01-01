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
var clusters: Dictionary[String, Vector2] = {}
var _reserved := PackedVector2Array()
var _nearby := PackedVector2Array()
var _weaving: Array[String] = []
var _donors: Dictionary[String, int] = {}
var vine_light: Dictionary[String, float] = {}


static func preflight(model: GardenModel, full_light: bool) -> GardenStep:
	var step := GardenStep.new()
	var graph := model._circuit()
	step._propose_circuit(model, graph, full_light)
	if full_light:
		step._propose_growth(model)
		step._propose_vines(model, graph)
	var needed := step.frame.beads.size() + step.offspring.size() + step.offers.size()
	if not step.bud_parent.is_empty():
		needed += 1
	if needed > GardenModel.MAX_COUNTER - model._next_material_id:
		return null
	step._propose_walkers(model, graph)
	if full_light:
		step._propose_settling(model, graph)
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
				var donor := flowers[state.site_id]
				if state.rest_steps > 0 or WalkerState.matches_flower(source.charge, stored[donor]):
					_weaving.append(id)
					continue
				_donors[id] = donor
				mobile[id] = CircuitSolver.Mobile.new(donor, source.charge)
	frame = CircuitSolver.step(graph, stored, full_light, vacant, mobile)


# Count real flower/relay traffic and light paid to local visitors. This is a
# growth measure only. The electrical frame has already budgeted every transfer.
func _propose_vines(model: GardenModel, graph: CircuitGraph) -> void:
	var paid: Dictionary[int, float] = {}
	for id in frame.mobile_receipts:
		var donor := _donors[id]
		paid[donor] = paid.get(donor, 0.0) + frame.mobile_receipts[id]
	var kinds: Dictionary[String, Dictionary] = {}
	for i in graph.links.size():
		var edge := graph.links[i]
		var a := graph.sites[edge.x]
		var b := graph.sites[edge.y]
		if a.relay == b.relay:
			continue
		var tree := a.id if a.relay else b.id
		if model._plants[tree].vine_steps == Botany.VINE_STAGES:
			continue
		var flower := edge.y if a.relay else edge.x
		if not kinds.has(tree):
			kinds[tree] = {}
			vine_light[tree] = 0
		kinds[tree][model._plants[graph.sites[flower].id].kind] = true
		vine_light[tree] += absf(frame.flow[i]) + paid.get(flower, 0.0)
	for tree in vine_light:
		vine_light[tree] *= kinds[tree].size()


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
		if current != null and current.activity == WalkerState.Activity.WEAVING:
			_weaving.append(id)
			continue
		if id in _weaving:
			continue
		# A final receipt earns no rest until the next light step. Keep the visitor
		# here if its new potential already matches the newly committed flower.
		if _donors.has(id) and WalkerState.matches_flower(
				source.charge + frame.mobile_receipts[id], frame.charge[_donors[id]]):
			continue
		if current == null:
			if not model._automatic_departures or not model._departure_refusal(source).is_empty():
				continue
			current = WalkerState.new(owner, model._plants[owner].position)
		if steering == null:
			steering = WalkerSteering.new(graph, frame.charge, model._walker_navigation())
		var next := steering.propose(current)
		if model.is_walker(owner) or next.activity == WalkerState.Activity.WALKING or steering.draws_visitor(owner):
			motion[id] = next


func _propose_settling(model: GardenModel, graph: CircuitGraph) -> void:
	_weaving.sort()
	var nav := model._walker_navigation() if not _weaving.is_empty() else null
	for id in _weaving:
		var source := model._sources[id]
		var state := model._walkers[source.owner_id].copy()
		if state.rest_steps == 0:
			# Remember the qualifying voltage even if the flower gets brighter.
			state.departure_potential = model._plants[state.site_id].charge
		if state.rest_steps < WalkerState.REST_STEPS:
			state.rest_steps += 1
			motion[id] = state
			if state.rest_steps < WalkerState.REST_STEPS:
				continue
		var origin := model._plants[state.site_id].position
		var pull := nav.pull_towards(graph, origin)
		# Filter once per visitor, outside the grid search.
		_nearby.clear()
		for cluster in model._undergrowth.values():
			if origin.distance_to(cluster.position) < WalkerSettling.FRINGE + WalkerSettling.SEPARATION:
				_nearby.append(cluster.position)
		var spot := state.weave_target
		if not spot.is_finite() or not _can_weave(spot, model, state.position):
			spot = WalkerSettling.choose(origin, source.variation_seed, model._ground, graph, frame.charge,
				_can_weave.bind(model, state.position), pull)
		if not spot.is_finite():
			continue  # A closed patch holds its seed, including its full rest.
		_reserved.append(spot)
		var walking := (state.activity == WalkerState.Activity.WEAVING or pull.is_finite()
			or origin.distance_to(spot) > WalkerSettling.REACH)
		if walking and state.position.distance_to(spot) > WalkerSteering.STEP_DISTANCE:
			state.activity = WalkerState.Activity.WEAVING
			state.weave_target = spot
			state.position = state.position.move_toward(spot, WalkerSteering.STEP_DISTANCE)
			motion[id] = state
		else:
			clusters[id] = spot
			motion.erase(id)


func _can_weave(spot: Vector2, model: GardenModel, current: Vector2) -> bool:
	for point in _reserved:
		if spot.distance_to(point) < WalkerSettling.SEPARATION:
			return false
	for point in _nearby:
		if spot.distance_to(point) < WalkerSettling.SEPARATION:
			return false
	return (model._placement_refusal(spot, GardenGround.FLOWER_RADIUS).is_empty()
		and model._walker_navigation().is_clear(current, spot))
