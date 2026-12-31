class_name CircuitSolver
extends RefCounted
## One fixed step from previous potentials. No plant records or material allocation.

const CAPACITY := 1.0
const LIGHT := 1.0 / 32.0
const TRANSFER := 1.0 / 8.0
const DISCHARGE := 1.0 / 4.0
const DEW_THRESHOLD := 1.5

class Frame:
	var charge := PackedFloat64Array()
	var discharge := PackedFloat64Array()
	# Signed in graph link order, positive from x to y.
	var flow := PackedFloat64Array()
	var light_input := 0.0
	var spill := 0.0
	var condensation: Dictionary[String, float] = {}
	var beads: Array[String] = []


## Only vacant contacts supply progress. A held bead still drains to ground.
static func step(graph: CircuitGraph, stored: PackedFloat64Array, full_light: bool,
		vacant: Dictionary[String, float]) -> Frame:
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
			outgoing[i] = stored[i] * DISCHARGE
			frame.discharge[i] = outgoing[i]
	for k in graph.links.size():
		var edge := graph.links[k]
		var request := (stored[edge.x] - stored[edge.y]) * TRANSFER
		frame.flow[k] = request
		outgoing[edge.x if request > 0 else edge.y] += absf(request)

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
			var progress := vacant[site.id] + frame.discharge[i]
			if progress >= DEW_THRESHOLD:
				frame.beads.append(site.id)
				progress = 0.0
			frame.condensation[site.id] = progress
	return frame


static func _factor(available: float, requested: float) -> float:
	return available / requested if requested > available else 1.0
