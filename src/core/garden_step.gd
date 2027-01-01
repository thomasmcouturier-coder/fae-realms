class_name GardenStep
extends RefCounted
## One unpublished proposal. Only GardenModel installs it or allocates materials.

const LOCAL_WALKERS := 4
var daylight: bool
var weather_tick: int
var nacreous: bool
var frame: CircuitSolver.Frame
var lifecycle: Dictionary[String, PlantLifecycle] = {}
var offspring: Array[String] = []
var recovery: Dictionary[String, int] = {}
var offers: Array[String] = []
var bud_parent := ""
var motion: Dictionary[String, WalkerState] = {}  # Keyed by physical seed ID.
var clusters: Dictionary[String, Vector2] = {}
var sublimations: Dictionary[String, Vector2] = {}
var _reserved := PackedVector2Array()
var closed_sites: Array[String] = []
var _weaving: Array[String] = []
var _donors: Dictionary[String, int] = {}
var vine_light: Dictionary[String, float] = {}
var berry_hosts: Dictionary[String, int] = {}
var rich_trees: Dictionary[String, bool] = {}


static func preflight(model: GardenModel, full_light: bool, cool_mist := false, night_phase := false) -> GardenStep:
	var step := GardenStep.new()
	var graph := model._circuit()
	if model._ground != null:
		step.weather_tick = (model._weather_tick + 1) % GardenModel.MAX_COUNTER
		step.nacreous = model._clouds_at(step.weather_tick, cool_mist)
	step.daylight = full_light and not night_phase and not GardenModel.at_dusk(step.weather_tick)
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
		step._propose_activity(model)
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
			if state != null and state.activity == WalkerState.Activity.WEAVING:
				_weaving.append(id)
			elif state != null and state.activity == WalkerState.Activity.AT_SITE and flowers.has(state.site_id):
				var donor := flowers[state.site_id]
				if state.rest_steps > 0 or WalkerState.matches_flower(source.charge, stored[donor]):
					_weaving.append(id)
					continue
				_donors[id] = donor
				mobile[id] = CircuitSolver.Mobile.new(donor, source.charge)
	frame = CircuitSolver.step(graph, stored, full_light, vacant, mobile, nacreous)


# One increment per connected, awake tree per light step. Even a burst on a
# high-degree hub can never skip the young tree phase. No charge is spent.
func _propose_vines(model: GardenModel, graph: CircuitGraph) -> void:
	var neighbours: Dictionary[int, Array] = {}
	for edge in graph.links:
		if graph.sites[edge.x].relay:
			neighbours.get_or_add(edge.x, []).append(edge.y)
		if graph.sites[edge.y].relay:
			neighbours.get_or_add(edge.y, []).append(edge.x)
	for i in neighbours:
		var tree := model._plants[graph.sites[i].id]
		if tree.vine_steps == Botany.VINE_STAGES and tree.berry_trial != null:
			continue
		var count := 0
		var kinds := {}
		for j: int in neighbours[i]:
			var other := graph.sites[j]
			if not other.relay:
				count += 1
				kinds[model._plants[other.id].kind] = true
		var rate := 1.0 + 0.125 * clampi(count - 1, 0, 2) + 0.125 * maxi(0, kinds.size() - 1)
		vine_light[tree.id] = minf(1.0, tree.vine_light + rate / Botany.AGE_STEPS)
		var stage := floori(vine_light[tree.id] * Botany.VINE_STAGES)
		# Avoid a full context scan on permanently single-circuit hosts.
		if stage >= 3 and tree.berry_trial == null and graph.circuit_count(i) >= 2:
			berry_hosts[tree.id] = i
		if count >= 2 and frame.charge[i] >= Botany.RICH_CHARGE:
			rich_trees[tree.id] = true


func _propose_growth(model: GardenModel) -> void:
	var seek_bud := not model.has_viable_lineage("moonbell")
	var contacts: Dictionary[String, Vector2] = {}
	if seek_bud:
		contacts = model.shore_contacts()
	for id in model._plants:
		var plant := model._plants[id]
		var life := plant.lifecycle
		# Existing 3C.2 pines can mature. Sapling production waits for storms.
		if life.ordinary_source_id.is_empty() and (plant.kind != "pine" or not life.is_mature()):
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
		if kind == "pine":
			recovery[kind] = model._recovery[kind]
			continue
		var progress := 0 if model.has_viable_lineage(kind) else model._recovery[kind] + 1
		if progress == PlantLifecycle.RECOVERY_STEPS:
			offers.append(kind)
			progress = 0
		recovery[kind] = progress


# A final receipt earns no rest until the next light step. Keep the visitor
# here if its new potential already matches the newly committed flower.
func _final_receipt(source: GardenModel.Source) -> bool:
	var id := source.id
	return _donors.has(id) and WalkerState.matches_flower(
		source.charge + frame.mobile_receipts[id], frame.charge[_donors[id]])


## Sample the same next-frame voltages as a departure, including other visitors'
## receipts. No growth, weather, material allocation or unrelated trips are needed.
func preview_walk(model: GardenModel, source: GardenModel.Source, walker: WalkerState) -> WalkPreview:
	if walker != null and walker.activity == WalkerState.Activity.TO_POND:
		return WalkPreview.new(walker.position, "Returning to the pond. Click to plant.",
			WalkPreview.Destination.POND, walker.route)
	var graph := model._circuit()
	_propose_circuit(model, graph, true)
	if source.id in _weaving:
		return _preview_settling(model, graph, source.id, walker)
	var current := walker
	if current == null:
		current = WalkerState.new(source.owner_id, model._plants[source.owner_id].position)
	if not _final_receipt(source):
		var steering := WalkerSteering.new(graph, frame.charge, model._walker_navigation(), model._patches, model._weather_tick)
		var next := steering.evaluate(current)
		if next.activity == WalkerState.Activity.WALKING:
			var reason := "Drawn toward a brighter flower."
			if current.activity == WalkerState.Activity.STRANDED:
				reason = "Off the path. Seeking a flower."
			return WalkPreview.new(current.position, reason, WalkPreview.Destination.FLOWER,
				next.route, next.destination_id)
		if walker == null:
			var reason := "Gathering light before weaving." if steering.draws_visitor(source.owner_id) \
				else steering.waiting_reason(next)
			return WalkPreview.new(current.position, reason)
		if next.activity == WalkerState.Activity.STRANDED:
			return WalkPreview.new(current.position, "Off the path. Click to plant this seed.")
	if frame.mobile_receipts.get(source.id, 0.0) > WalkerState.QUIET_RECEIPT:
		return WalkPreview.new(current.position, "Charging at the flower before weaving.")
	if current.dormant_steps > 0:
		return WalkPreview.new(current.position, "Dormant. Waiting for light.")
	return WalkPreview.new(current.position, "Gathering light before weaving.")


func _preview_settling(model: GardenModel, graph: CircuitGraph, id: String, walker: WalkerState) -> WalkPreview:
	if walker.rest_steps + 1 < WalkerState.REST_STEPS:
		return WalkPreview.new(walker.position, "Resting before weaving new ground cover.")
	# Earlier seed IDs reserve their patches first, even during a simultaneous weave.
	_propose_settling(model, graph)
	var spot: Vector2 = clusters.get(id, Vector2.INF)
	if motion.has(id) and motion[id].activity == WalkerState.Activity.WEAVING:
		spot = motion[id].weave_target
	if not spot.is_finite():
		return WalkPreview.new(walker.position, "Waiting for room to weave. Click to plant.")
	var origin := model._plants[walker.site_id].position
	var pull := model._walker_navigation().pull_towards(graph, origin)
	var canopy := pull.is_finite() and CircuitGraph.root_can_link(model._ground, spot, pull)
	var reason := "Seeking open soil to weave."
	if not model._patches.root_at(spot).is_empty():
		reason = "Growing new shoots from a nearby root."
	elif origin.distance_to(spot) > WalkerSettling.FRINGE:
		reason = "Following the undergrowth toward open soil."
	elif canopy:
		reason = "Seeking open soil beneath the Broadleaf."
		if pull == graph.nearest_pine(model._ground, origin):
			reason = "Seeking open soil beneath the pines."
	return WalkPreview.new(walker.position, reason,
		WalkPreview.Destination.CANOPY if canopy else WalkPreview.Destination.PATCH,
		model._walker_navigation().route(walker.position, spot))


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
		if current != null and current.activity == WalkerState.Activity.TO_POND:
			continue
		if id in _weaving or _final_receipt(source):
			continue
		if current == null:
			if not model._automatic_departures or not model._departure_refusal(source).is_empty():
				continue
			current = WalkerState.new(owner, model._plants[owner].position)
		if steering == null:
			steering = WalkerSteering.new(graph, frame.charge, model._walker_navigation(), model._patches, model._weather_tick)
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
		if state.position == origin and model._closed_sites.has(state.site_id):
			continue
		var spot := state.weave_target
		if not spot.is_finite() or not _can_weave(spot, model, state.position, true, true):
			spot = WalkerSettling.choose(origin, source.variation_seed, model._ground, graph, frame.charge,
				_can_weave.bind(model, state.position), pull, model._patches, _reserved,
				_can_weave.bind(model, state.position, true))
		if not spot.is_finite():
			spot = WalkerSettling.share_root(origin, source.variation_seed, model._patches,
				_can_weave.bind(model, state.position, true, true))
		if not spot.is_finite():
			# Never cache a temporary reservation or a failed path from the fringe.
			if _reserved.is_empty() and state.position == origin:
				closed_sites.append(state.site_id)
			continue
		_reserved.append(spot)
		var walking := (state.activity == WalkerState.Activity.WEAVING or pull.is_finite()
			or origin.distance_to(spot) > WalkerSettling.REACH)
		if walking:
			# Recompute from the committed position so previews, edited
			# trunks and mid-trip reloads all use the same dry corners.
			var left := WalkerSteering.STEP_DISTANCE
			for corner in nav.route(state.position, spot):
				var distance := state.position.distance_to(corner)
				state.position = state.position.move_toward(corner, left)
				left -= distance
				if left <= 0:
					break
			if state.position != spot:
				state.activity = WalkerState.Activity.WEAVING
				state.weave_target = spot
				motion[id] = state
				continue
		clusters[id] = spot
		motion.erase(id)


# A receipt and a weave each have a finite display window. An idle visitor
# retries before ageing, so a newly opened patch wins even on light step 129.
func _propose_activity(model: GardenModel) -> void:
	# Reserve only the excess. Empty owners, weaves and visitors already
	# returning to water cannot send another tucked seed away.
	var excess := -LOCAL_WALKERS - clusters.size()
	for state: WalkerState in model._walkers.values():
		if state != null and state.activity != WalkerState.Activity.TO_POND:
			excess += 1
	var ids := model._sources.keys()
	ids.sort()
	for id in ids:
		if clusters.has(id):
			continue
		var owner := model._sources[id].owner_id
		var current: WalkerState = model._walkers.get(owner)
		if current == null:
			continue
		var next: WalkerState = motion.get(id)
		if next == null:
			next = current.copy()
		if next.activity == WalkerState.Activity.WALKING:
			continue
		if next.activity == WalkerState.Activity.TO_POND:
			_approach_pond(id, next, model)
			continue
		var charging: bool = frame.mobile_receipts.get(id, 0.0) > WalkerState.QUIET_RECEIPT
		var weaving := next.rest_steps > current.rest_steps or next.activity == WalkerState.Activity.WEAVING
		var blocked := next.rest_steps == WalkerState.REST_STEPS and next.position == current.position
		if next.position != current.position and not weaving:
			continue  # Arrival earns no rest, dormancy or charge.
		if (charging or weaving) and not blocked:
			next.dormant_steps = 0
			var start := next.rest_steps == 1 and current.rest_steps == 0
			next.pulse_steps = 1 if start else mini(current.pulse_steps + 1, WalkerState.PULSE_STEPS + 1)
		else:
			# A pause suppresses the light without refilling the pulse budget.
			next.dormant_steps = mini(current.dormant_steps + 1, WalkerState.DORMANT_LIMIT)
			if excess > 0 and current.dormant_steps == WalkerState.DORMANT_LIMIT \
					and next.to_pond(model._walker_navigation()):
				excess -= 1
				_approach_pond(id, next, model)
				continue
		motion[id] = next


func _approach_pond(id: String, state: WalkerState, model: GardenModel) -> void:
	state.advance(WalkerSteering.STEP_DISTANCE)
	if state.route.is_empty():
		sublimations[id] = model._ground.nearest_water(state.position)
		motion.erase(id)
	else:
		motion[id] = state


func _can_weave(spot: Vector2, model: GardenModel, current: Vector2,
		detour := false, share := false) -> bool:
	for point in _reserved:
		if spot.distance_to(point) < WalkerSettling.SEPARATION:
			return false
	if not model._patches.near(spot, WalkerSettling.SEPARATION).is_empty():
		if not share or model._patches.root_at(spot).is_empty():
			return false
	if not model._placement_refusal(spot, GardenGround.FLOWER_RADIUS).is_empty():
		return false
	var nav := model._walker_navigation()
	return not nav.route(current, spot).is_empty() if detour else nav.is_clear(current, spot)
