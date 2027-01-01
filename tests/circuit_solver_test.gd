extends SceneTree
## Synthetic graphs exercise both allocation limits independently of garden geometry.

var failures: Array[String] = []


func _initialize() -> void:
	_test_pair()
	_test_budgets()
	_test_mobile()
	_test_order()
	_test_cycles()
	_test_dense_ring(0.0)
	_test_dense_ring(0.5 - 1.0 / 1024)
	if failures.is_empty():
		print("Circuit solver tests passed.")
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _near(a: float, b: float) -> bool:
	return absf(a - b) < 1.0e-12


func _star(count: int) -> CircuitGraph:
	var graph := CircuitGraph.new()
	for i in count:
		graph.sites.append(CircuitGraph.Site.new(str(i), Vector2.ZERO, false))
		if i > 0:
			graph.links.append(Vector2i(0, i))
	graph.rebuild_conductivity()
	return graph


func _total(values: PackedFloat64Array) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total


func _solve(graph: CircuitGraph, previous: PackedFloat64Array, light := false) -> CircuitSolver.Frame:
	var copy := previous.duplicate()
	var vacant: Dictionary[String, float] = {}
	for site in graph.sites:
		if site.contact.is_finite():
			vacant[site.id] = 0.0
	var frame := CircuitSolver.step(graph, previous, light, vacant)
	_check(previous == copy, "solver cannot edit the previous potentials")
	var sent := frame.discharge.duplicate()
	var received := PackedFloat64Array()
	received.resize(previous.size())
	for k in graph.links.size():
		var edge := graph.links[k]
		var flow := frame.flow[k]
		sent[edge.x if flow > 0 else edge.y] += absf(flow)
		received[edge.y if flow > 0 else edge.x] += absf(flow)
	var input := 0.0
	var spill := 0.0
	for i in previous.size():
		_check(sent[i] <= previous[i] + 1.0e-12, "cannot spend incoming charge")
		_check(received[i] <= 1.0 - previous[i] + 1.0e-12, "cannot refill newly vacated capacity")
		var added := 1.0 / 32 if light and not graph.sites[i].relay else 0.0
		var expected := previous[i] + received[i] - sent[i] + added
		input += added
		spill += maxf(0.0, expected - 1.0)
		_check(frame.charge[i] >= 0 and frame.charge[i] <= 1, "bounded storage")
		_check(_near(frame.charge[i], minf(1.0, expected)), "each endpoint books actual flows")
	_check(_near(input, frame.light_input) and _near(spill, frame.spill), "light and spill accounted separately")
	_check(_near(_total(previous) + input, _total(frame.charge) + _total(frame.discharge) + spill),
		"every step conserves energy")
	return frame


func _test_pair() -> void:
	var graph := _star(2)
	var frame := _solve(graph, [0.5, 0.5])
	_check(frame.flow[0] == 0.0, "equal potentials")
	frame = _solve(graph, [0.0, 1.0])
	_check(frame.flow[0] == -0.125 and frame.charge[0] == 0.125, "reverse transfer")
	graph.sites[1].relay = true
	frame = _solve(graph, [0.0, 0.0], true)
	_check(frame.charge == PackedFloat64Array([0.03125, 0.0]), "fresh light cannot travel until next step")
	frame = _solve(graph, [1.0, 1.0], true)
	_check(frame.spill == 0.03125 and _total(frame.discharge) == 0, "overflow is not discharge")
	graph.sites[0].contact = Vector2.ZERO
	graph.rebuild_conductivity()
	frame = _solve(graph, [0.0, 1.0], true)
	_check(frame.discharge[0] == 0.0 and frame.charge[0] == CircuitGraph.RELAY_TRANSFER + CircuitSolver.LIGHT, "only prior storage reaches ground")


func _test_budgets() -> void:
	var graph := _star(11)
	var previous := PackedFloat64Array()
	previous.resize(11)
	previous[0] = 1.0
	var frame := _solve(graph, previous)
	for flow in frame.flow:
		_check(_near(flow, 0.1), "ten equal shares from one donor")
	graph.sites[0].contact = Vector2.ZERO
	graph.rebuild_conductivity()
	frame = _solve(graph, previous)
	_check(_near(frame.discharge[0], 1.0 / 6) and _near(frame.condensation["0"], 1.0 / 6),
		"only the constrained discharge earns credit")
	for flow in frame.flow:
		_check(_near(flow, 1.0 / 12), "ground shares the same budget")
	previous.fill(1.0)
	previous[0] = 0.75
	frame = _solve(graph, previous)
	_check(_near(frame.charge[0], 0.8125), "receipt limited by previous free capacity despite discharge")
	for i in range(1, 11):
		_check(_near(frame.charge[i], 0.975), "rejected incoming charge stays with each donor")


func _test_mobile() -> void:
	var graph := _star(11)
	graph.sites[0].contact = Vector2.ZERO
	graph.rebuild_conductivity()
	var stored := PackedFloat64Array()
	stored.resize(11)
	stored[0] = 1.0
	var visitors: Dictionary[String, CircuitSolver.Mobile] = {
		"full": CircuitSolver.Mobile.new(0, 0.25),
		"half": CircuitSolver.Mobile.new(0, 0.125),
		"empty": CircuitSolver.Mobile.new(0, 0.0),
	}
	var vacant: Dictionary[String, float] = {"0": 0.0}
	var frame := CircuitSolver.step(graph, stored, true, vacant, visitors)
	# In units of 1/32 the donor owes 40 to links, 8 to ground and 3 to seeds.
	_check(_near(frame.discharge[0], 8.0 / 51) and _near(frame.condensation["0"], 8.0 / 51),
		"seeds and stationary outlets share the same previous storage")
	for flow in frame.flow:
		_check(_near(flow, 4.0 / 51), "all stationary shares use the same donor factor")
	var receipts := frame.mobile_receipts
	_check(_near(receipts["empty"], 2.0 / 51) and _near(receipts["half"], 1.0 / 51)
		and receipts["full"] == 0.0, "use seed potential without drawing for full seeds")
	_check(_near(frame.charge[0], CircuitSolver.LIGHT) and stored[0] == 1 and visitors["half"].stored == 0.125,
		"charge only from previous storage and leave the inputs alone")
	_check(_near(_total(stored) + frame.light_input, _total(frame.charge) + _total(frame.discharge)
		+ receipts["empty"] + receipts["half"] + frame.spill), "account for every receipt")
	var reversed: Dictionary[String, CircuitSolver.Mobile] = {}
	for id in ["empty", "half", "full"]:
		reversed[id] = visitors[id]
	var again := CircuitSolver.step(graph, stored, true, vacant, reversed)
	_check(again.charge == frame.charge and again.mobile_receipts == receipts, "order-independent shares")
	stored.fill(1.0)
	stored[0] = 0.0
	frame = CircuitSolver.step(graph, stored, true, vacant, visitors)
	_check(frame.charge[0] == 1.0 and frame.mobile_receipts == {"empty": 0.0, "half": 0.0, "full": 0.0},
		"incoming links and light cannot fund a mobile request in the same step")
	# The ordinary request for the last two doubles below capacity rounds
	# away. Only a saturated donor may pay the outstanding gap.
	var almost := 0.25 - pow(2.0, -54)
	var last: Dictionary[String, CircuitSolver.Mobile] = {"seed": CircuitSolver.Mobile.new(0, almost)}
	stored[0] = 1.0 - pow(2.0, -53)
	frame = CircuitSolver.step(graph, stored, true, {}, last)
	_check(frame.mobile_receipts["seed"] == 0.0, "a weaker donor cannot round the seed up to full")
	stored[0] = 1.0
	frame = CircuitSolver.step(graph, stored, false, {}, last)
	_check(frame.mobile_receipts["seed"] == 0.25 - almost
		and frame.charge[0] == stored[0] - frame.discharge[0] - frame.mobile_receipts["seed"],
		"the final gap goes through the donor budget")


func _test_order() -> void:
	# Site 0 exhausts its budget. Site 1 also receives from ten full neighbours.
	var graph := _star(11)
	for i in range(11, 21):
		graph.sites.append(CircuitGraph.Site.new(str(i), Vector2.ZERO, false))
		graph.links.append(Vector2i(i, 1))
	var previous := PackedFloat64Array()
	previous.resize(21)
	previous[0] = 1.0
	for i in range(11, 21):
		previous[i] = 1.0
	graph.sites[0].contact = Vector2.ZERO
	graph.rebuild_conductivity()
	var first := _solve(graph, previous)
	_check(_near(first.flow[0], 0.0625) and _near(first.charge[0], 1.0 / 48),
		"receiver scaling follows donor scaling without redistribution")
	graph.links.reverse()
	graph.rebuild_conductivity()
	var reversed := _solve(graph, previous)
	for i in previous.size():
		_check(_near(first.charge[i], reversed.charge[i]), "no priority by edge order")
	# Add ten zero-gradient links to the full hub. They still affect the degree bound.
	for i in range(11, 21):
		graph.links.append(Vector2i(0, i))
	graph.rebuild_conductivity()
	var dense := _solve(graph, previous)
	# Both hubs see a sum of neighbour degrees of 40. Only site 0 is grounded.
	var rate := 1.5 / (20 + 40.0 / 20)
	var other_rate := 1.75 / (2 + (20 + 11) / 2.0)  # The degree-two donors set the tighter limit.
	var accepted := rate / (rate + 10 * other_rate)
	_check(_near(dense.charge[0], 0.75 - 9 * rate - accepted),
		"dense hub keeps rejected charge after the receiver scales mixed requests")
	graph.links.reverse()
	for i in graph.links.size():
		var edge := graph.links[i]
		graph.links[i] = Vector2i(edge.y, edge.x)
	graph.rebuild_conductivity()
	var reordered := _solve(graph, previous)
	for i in previous.size():
		_check(_near(dense.charge[i], reordered.charge[i]), "mixed coefficients follow links on rebuild")
	var chain := _star(3)
	var frame := _solve(chain, [0.5, 1.0, 0.0])
	_check(frame.charge == PackedFloat64Array([0.5, 0.9375, 0.0625]), "receive and send from old potentials")


func _test_cycles() -> void:
	var graph := _star(6)
	graph.links = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 0),
		Vector2i(1, 3), Vector2i(3, 2), Vector2i(3, 4)]
	graph.rebuild_conductivity()
	var state := PackedFloat64Array([1.0, 0.125, 0, 0.25, 0.5, 0.75])
	var initial := _total(state)
	for i in 4096:
		state = _solve(graph, state).charge
	_check(_near(_total(state), initial) and state[5] == 0.75, "overlapping loops, branch and isolated node")
	_check(_near(state[0], state[4]), "source-free network settles without amplification")


func _test_dense_ring(centre: float) -> void:
	var ground := GardenGround.new(Rect2(0, 0, 640, 480), PackedVector2Array([
		Vector2(400, 300), Vector2(500, 300), Vector2(500, 400), Vector2(400, 400),
	]))
	var graph := CircuitGraph.new()
	var origin := Vector2(200, 160)
	graph.sites.append(CircuitGraph.Site.new("centre", origin, false))
	var state := PackedFloat64Array([centre])
	for i in 16:
		var spot := origin + (Vector2.from_angle(TAU * i / 16) * 100).round()
		graph.sites.append(CircuitGraph.Site.new(str(i), spot, false))
		state.append(0.5)
	graph.rebuild(ground)
	var spokes := 0
	for edge in graph.links:
		if edge.x == 0:
			spokes += 1
	_check(spokes == 16, "all sixteen dry spokes conduct")
	var mean := _total(state) / state.size()
	var deviation := _squared_deviation(state, mean)
	var damped := true
	for i in 128:
		state = _solve(graph, state).charge
		var next := _squared_deviation(state, mean)
		if next > deviation + 1.0e-15:
			damped = false
		deviation = next
	_check(damped, "a dry network cannot amplify a voltage difference from %s" % centre)
	_check(deviation < 1.0e-20, "dense network settles at the conserved mean from %s" % centre)


func _squared_deviation(state: PackedFloat64Array, mean: float) -> float:
	var total := 0.0
	for value in state:
		total += (value - mean) * (value - mean)
	return total
