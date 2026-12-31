extends SceneTree
## Synthetic graphs exercise both allocation limits independently of garden geometry.

var failures: Array[String] = []


func _initialize() -> void:
	_test_pair()
	_test_budgets()
	_test_order()
	_test_cycles()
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
	frame = _solve(graph, [0.0, 1.0], true)
	_check(frame.discharge[0] == 0.0 and frame.charge[0] == 0.15625, "only prior storage reaches ground")


func _test_budgets() -> void:
	var graph := _star(11)
	var previous := PackedFloat64Array()
	previous.resize(11)
	previous[0] = 1.0
	var frame := _solve(graph, previous)
	for flow in frame.flow:
		_check(_near(flow, 0.1), "ten equal shares from one donor")
	graph.sites[0].contact = Vector2.ZERO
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


func _test_order() -> void:
	# Site 0 exhausts its budget. Site 1 also receives from ten full neighbours.
	var graph := _star(21)
	for i in range(11, 21):
		graph.links.append(Vector2i(i, 1))
	var previous := PackedFloat64Array()
	previous.resize(21)
	previous[0] = 1.0
	for i in range(11, 21):
		previous[i] = 1.0
	graph.sites[0].contact = Vector2.ZERO
	var first := _solve(graph, previous)
	_check(_near(first.flow[0], 0.0625) and _near(first.charge[0], 1.0 / 48),
		"receiver scaling follows donor scaling without redistribution")
	graph.links.reverse()
	var reversed := _solve(graph, previous)
	for i in previous.size():
		_check(_near(first.charge[i], reversed.charge[i]), "no priority by edge order")
	var chain := _star(3)
	var frame := _solve(chain, [0.5, 1.0, 0.0])
	_check(frame.charge == PackedFloat64Array([0.5, 0.9375, 0.0625]), "receive and send from old potentials")


func _test_cycles() -> void:
	var graph := _star(6)
	graph.links = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 0),
		Vector2i(1, 3), Vector2i(3, 2), Vector2i(3, 4)]
	var state := PackedFloat64Array([1.0, 0.125, 0, 0.25, 0.5, 0.75])
	var initial := _total(state)
	for i in 4096:
		state = _solve(graph, state).charge
	_check(_near(_total(state), initial) and state[5] == 0.75, "overlapping loops, branch and isolated node")
	_check(_near(state[0], state[4]), "source-free network settles without amplification")
