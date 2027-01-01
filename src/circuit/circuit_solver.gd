class_name CircuitSolver
extends RefCounted
## One fixed step from previous potentials. No plant records or material allocation.

const CAPACITY := 1.0
const MOBILE_CAPACITY := 0.25
const LIGHT := 1.0 / 32.0
const DEW_THRESHOLD := 1.5

# One physical seed at one stationary site at the beginning of this step.
class Mobile:
	var donor: int
	var stored: float

	func _init(site_index: int, previous_charge: float) -> void:
		donor = site_index
		stored = previous_charge


class Frame:
	var charge := PackedFloat64Array()
	var discharge := PackedFloat64Array()
	# Signed in graph link order, positive from x to y.
	var flow := PackedFloat64Array()
	var light_input := 0.0
	var spill := 0.0
	var condensation: Dictionary[String, float] = {}
	var beads: Array[String] = []
	var mobile_receipts: Dictionary[String, float] = {}


## Only vacant contacts supply progress. A held bead still drains to ground.
static func step(graph: CircuitGraph, stored: PackedFloat64Array, full_light: bool,
		vacant: Dictionary[String, float], mobile: Dictionary[String, Mobile] = {}, nacreous := false) -> Frame:
	var frame := Frame.new()
	var outgoing := PackedFloat64Array()
	var incoming := PackedFloat64Array()
	var count := graph.sites.size()
	outgoing.resize(count)
	incoming.resize(count)
	frame.discharge.resize(count)
	frame.flow.resize(graph.links.size())
	frame.charge.resize(count)

	# Ground and all neighbours compete for the same previous charge.
	for i in count:
		if graph.sites[i].contact.is_finite():
			outgoing[i] = stored[i] * CircuitGraph.DISCHARGE
			frame.discharge[i] = outgoing[i]
	for k in graph.links.size():
		var edge := graph.links[k]
		var request := (stored[edge.x] - stored[edge.y]) * graph.conductivity[k]
		frame.flow[k] = request
		outgoing[edge.x if request > 0 else edge.y] += absf(request)

	# Source order in a save cannot give a walker priority over other loads.
	var seeds := mobile.keys()
	seeds.sort()
	for id in seeds:
		var seed := mobile[id]
		var rise := stored[seed.donor] - seed.stored / MOBILE_CAPACITY
		var request := minf(MOBILE_CAPACITY - seed.stored, maxf(0.0, rise) / 16.0)
		# A saturated donor closes a quarter of the gap each step. Once that
		# increment rounds away, budget the final representable gap in full.
		if stored[seed.donor] == CAPACITY and seed.stored + request == seed.stored:
			request = MOBILE_CAPACITY - seed.stored
		frame.mobile_receipts[id] = request
		outgoing[seed.donor] += request

	# First share each donor's budget, then total the proposed receipts.
	for i in count:
		outgoing[i] = _factor(stored[i], outgoing[i])
		frame.discharge[i] *= outgoing[i]
	for k in graph.links.size():
		var edge := graph.links[k]
		var forward := frame.flow[k] > 0
		frame.flow[k] *= outgoing[edge.x if forward else edge.y]
		incoming[edge.y if forward else edge.x] += absf(frame.flow[k])

	# Receiving capacity also comes from the old state. Rejected flow stays put.
	for i in count:
		incoming[i] = _factor(CAPACITY - stored[i], incoming[i])
		frame.charge[i] = stored[i] - frame.discharge[i]
	for k in graph.links.size():
		var edge := graph.links[k]
		frame.flow[k] *= incoming[edge.y if frame.flow[k] > 0 else edge.x]
		frame.charge[edge.x] -= frame.flow[k]
		frame.charge[edge.y] += frame.flow[k]

	# Each seed has a single donor. Debit only the representable increase,
	# including when the last fraction of capacity rounds back to zero.
	for id in seeds:
		var seed := mobile[id]
		var transfer := frame.mobile_receipts[id] * outgoing[seed.donor]
		var receipt := minf(MOBILE_CAPACITY, seed.stored + transfer) - seed.stored
		frame.mobile_receipts[id] = receipt
		frame.charge[seed.donor] -= receipt

	for i in count:
		var site := graph.sites[i]
		# Proportional division can leave roundoff at zero or capacity.
		var charge := clampf(frame.charge[i], 0.0, CAPACITY)
		if full_light and not site.relay:
			frame.light_input += LIGHT
			charge += LIGHT
			frame.spill += maxf(0.0, charge - CAPACITY)
		frame.charge[i] = minf(CAPACITY, charge)
		if vacant.has(site.id):
			# Ice-cloud light raises condensation yield only. No extra
			# charge enters the solver and a dry contact still earns zero.
			var progress := vacant[site.id] + frame.discharge[i] * (1.5 if nacreous else 1.0)
			if progress >= DEW_THRESHOLD:
				frame.beads.append(site.id)
				progress = 0.0
			frame.condensation[site.id] = progress
	return frame


static func _factor(available: float, requested: float) -> float:
	return available / requested if requested > available else 1.0
