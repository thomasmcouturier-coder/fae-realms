extends Node2D
## Looks after the creatures that start at an altar. A lanternwing follows light and
## carries a little of it to dark flowers. Three of them drawn to the same charged
## tree spin a cocoon, and lightning later wakes a mothman out of it.

signal cocoon_spun
signal mothman_hatched

const Lanternwing := preload("res://lanternwing.gd")
const Cocoon := preload("res://cocoon.gd")
const Mothman := preload("res://mothman.gd")
const FLY_SPEED: float = 55.0
const SIP_TIME: float = 3.0
const REST_TIME: float = 2.5
## How far an idle lanternwing looks for its next resting place.
const WANDER_REACH: float = 260.0
const SETTLE_TIME: float = 4.0
## How brightly a flower shines with carried light, and for how many seconds.
const CARRIED_LIGHT: float = 0.5
const CARRIED_TIME: float = 40.0
const COCOON_SIZE: int = 3
## Seconds that the moths circle together before they spin.
const GATHER_TIME: float = 6.0
const GATHER_REACH: float = 45.0

var clearing: Node2D
var moths: Array = []
var cocoons: Array = []
var mothmen: Array = []
var _gathering_tree: SanctuaryTree
var _gathered: float = 0.0


func add_moth(spot: Vector2, home: Vector2, wings: Array, carrying: bool = false) -> Node2D:
	var moth := Lanternwing.new()
	moth.wings = wings
	moth.home = home
	moth.carrying = carrying
	moth.age = moths.size() * 1.7
	add_child(moth)
	moth.global_position = spot
	moths.append(moth)
	return moth


func add_cocoon(tree: SanctuaryTree, wings: Array, ripe: bool = false) -> Node2D:
	var cocoon := Cocoon.new()
	cocoon.tree = tree
	cocoon.wings = wings
	cocoon.ripe = ripe
	add_child(cocoon)
	cocoons.append(cocoon)
	return cocoon


## The mothman walks on the ground, so he sorts with the fairy and the plants.
func add_mothman(spot: Vector2, wings: Array) -> Node2D:
	var mothman := Mothman.new()
	mothman.wings = wings
	clearing.add_child(mothman)
	mothman.global_position = spot
	mothmen.append(mothman)
	return mothman


func cocoon_on(tree: SanctuaryTree) -> Node2D:
	for cocoon in cocoons:
		if cocoon.tree == tree:
			return cocoon
	return null


## The cocoon that the next lightning goes to.
func waking_cocoon() -> Node2D:
	for cocoon in cocoons:
		if cocoon.ripe and is_instance_valid(cocoon.tree):
			return cocoon
	return null


## A cocoon sleeps until a storm begins after it was spun.
func storm_started() -> void:
	for cocoon in cocoons:
		cocoon.ripe = true


func wake(cocoon: Node2D) -> void:
	var tree: SanctuaryTree = cocoon.tree
	var wings := []
	# The mothman's wings are a blend of his three parents.
	for index in range(4):
		var sum := 0.0
		for parent in cocoon.wings:
			sum += parent[index]
		wings.append(sum / cocoon.wings.size())
	var mothman := add_mothman(tree.global_position + Vector2(0, 40), wings)
	mothman.hatch(40.0 - Cocoon.crown(tree).y)
	_drop_cocoon(cocoon)
	mothman_hatched.emit()


## Removing a cocooned tree sets the three lanternwings free again.
func release(tree: SanctuaryTree) -> bool:
	var cocoon := cocoon_on(tree)
	if cocoon == null:
		return false
	for index in range(cocoon.wings.size()):
		var spot := cocoon.global_position + Vector2((index - 1) * 24, 0)
		add_moth(spot, tree.global_position, cocoon.wings[index])
	_drop_cocoon(cocoon)
	return true


func describe_at(spot: Vector2) -> String:
	for mothman in mothmen:
		if spot.distance_to(mothman.global_position + Vector2(0, -20)) <= 26.0:
			return "A small mothman, still learning about feet. He waddles after bright light, and otherwise after you."
	for cocoon in cocoons:
		if spot.distance_to(cocoon.global_position) <= 30.0:
			return "The cocoon twitches. The sky is about to wake it." if cocoon.ripe else "Something sleeps in the silk, and peeps out. The next storm will wake it."
	for moth in moths:
		if spot.distance_to(moth.global_position) <= 18.0:
			if moth.carrying:
				return "A lanternwing, full of light, looking for a dark flower to leave it on."
			if _charged_trees().is_empty():
				return "A lanternwing, flitting about. No tree holds lightning just now. Three of them would spin together in one that does."
			return "A lanternwing. It sips light from flowers that a tree feeds. Three of them together love a charged tree."
	return ""


func _physics_process(delta: float) -> void:
	_fade_carried_light(delta)
	for cocoon in cocoons.duplicate():
		if not is_instance_valid(cocoon.tree) or cocoon.tree.is_queued_for_deletion():
			_drop_cocoon(cocoon)
	var tree := _choose_gathering_tree()
	if tree != _gathering_tree:
		_gathering_tree = tree
		_gathered = 0.0
	if tree != null:
		_gather(tree, delta)
	else:
		for moth in moths:
			_run_errand(moth, delta)
	for mothman in mothmen:
		_walk(mothman, delta)


## The brightest tree without a cocoon calls, once there are enough moths for one.
func _choose_gathering_tree() -> SanctuaryTree:
	if moths.size() < COCOON_SIZE:
		return null
	if is_instance_valid(_gathering_tree) and not _gathering_tree.is_queued_for_deletion() and _gathering_tree.charge > 0.05 and cocoon_on(_gathering_tree) == null:
		return _gathering_tree
	var brightest: SanctuaryTree = null
	for tree in _charged_trees():
		if cocoon_on(tree) == null and (brightest == null or tree.charge > brightest.charge):
			brightest = tree
	return brightest


func _gather(tree: SanctuaryTree, delta: float) -> void:
	var center := tree.global_position + Cocoon.crown(tree)
	var chosen := moths.duplicate()
	chosen.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	chosen.resize(COCOON_SIZE)
	var arrived := 0
	for index in range(moths.size()):
		var moth: Node2D = moths[index]
		moth.errand = null
		var around := Vector2.from_angle(moth.age * 1.6 + index * TAU / moths.size()) * Vector2(26, 14)
		moth.global_position = moth.global_position.move_toward(center + around, FLY_SPEED * 1.4 * delta)
		if moth in chosen and moth.global_position.distance_to(center) <= GATHER_REACH:
			arrived += 1
	if arrived < COCOON_SIZE:
		return
	_gathered += delta
	if _gathered < GATHER_TIME:
		return
	var wings := []
	for moth in chosen:
		wings.append(moth.wings)
		moths.erase(moth)
		moth.queue_free()
	add_cocoon(tree, wings)
	_gathering_tree = null
	cocoon_spun.emit()


func _run_errand(moth: Node2D, delta: float) -> void:
	if moth.pause > 0.0:
		moth.pause -= delta
		return
	var errand = moth.errand
	if errand == null or not is_instance_valid(errand) or errand.is_queued_for_deletion() or not _wants(moth, errand):
		moth.errand = _find_flower(moth)
	if moth.errand != null:
		moth.perch = Vector2.INF
		var flower: SacredPlant = moth.errand
		var spot := flower.global_position + Vector2(0, -34)
		moth.global_position = moth.global_position.move_toward(spot, FLY_SPEED * delta)
		if moth.global_position.distance_to(spot) > 1.0:
			return
		if moth.carrying:
			flower.carried_light = CARRIED_LIGHT
			flower.carried_left = CARRIED_TIME
			moth.pause = SETTLE_TIME
		else:
			moth.pause = SIP_TIME
		moth.carrying = not moth.carrying
		moth.errand = null
		return
	# Nothing to carry or nowhere to take it: circle the brightest tree, or wander.
	var brightest: SanctuaryTree = null
	for tree in _charged_trees():
		if brightest == null or tree.charge > brightest.charge:
			brightest = tree
	if brightest == null:
		_wander(moth, delta)
		return
	_circle(moth, brightest.global_position + Cocoon.crown(brightest), delta)


func _circle(moth: Node2D, center: Vector2, delta: float) -> void:
	var around := Vector2.from_angle(moth.age * 0.9 + moth.get_index() * 2.4) * Vector2(34, 16)
	moth.global_position = moth.global_position.move_toward(center + around, FLY_SPEED * delta)


## With no lightning light about, it flits between flowers and awake trees.
func _wander(moth: Node2D, delta: float) -> void:
	if moth.perch == Vector2.INF:
		var spots: Array = clearing._web.grown_flowers().map(func(flower: SacredPlant) -> Vector2: return flower.global_position + Vector2(0, -34))
		for tree in _awake_trees():
			spots.append(tree.global_position + Cocoon.crown(tree))
		var near := spots.filter(func(spot: Vector2) -> bool:
			var distance: float = moth.global_position.distance_to(spot)
			return distance > 30.0 and distance < WANDER_REACH)
		if near.is_empty():
			_circle(moth, moth.home + Vector2(0, -36), delta)
			return
		moth.perch = near[(moth.visits * 7 + moth.get_index() * 3) % near.size()]
	moth.global_position = moth.global_position.move_toward(moth.perch, FLY_SPEED * 0.7 * delta)
	if moth.global_position.distance_to(moth.perch) <= 1.0:
		moth.perch = Vector2.INF
		moth.visits += 1
		moth.pause = REST_TIME


## A moth sips where a tree's light reaches, and drops it where no light is.
func _wants(moth: Node2D, flower: SacredPlant) -> bool:
	if moth.carrying:
		return flower.charge <= 0.05
	# Only light brighter than a moth can leave is worth a sip, so moths never feed on each other.
	return flower.charge > CARRIED_LIGHT + 0.05


func _find_flower(moth: Node2D) -> SacredPlant:
	var nearest: SacredPlant = null
	for flower in clearing._web.grown_flowers():
		if not _wants(moth, flower) or moths.any(func(other: Node2D) -> bool: return other != moth and other.errand == flower):
			continue
		if nearest == null or moth.global_position.distance_squared_to(flower.global_position) < moth.global_position.distance_squared_to(nearest.global_position):
			nearest = flower
	return nearest


func _fade_carried_light(delta: float) -> void:
	for flower in clearing._web.grown_flowers():
		if flower.carried_left <= 0.0:
			continue
		flower.carried_left -= delta
		if flower.carried_left <= 0.0:
			flower.carried_light = 0.0


## He dances in rings around the brightest tree, and otherwise follows the fairy.
func _walk(mothman: Node2D, delta: float) -> void:
	var goal: Vector2 = clearing.fairy.global_position
	var keep_away := Mothman.KEEP_AWAY
	var brightest := 0.05
	for tree in _charged_trees():
		if tree.charge > brightest:
			brightest = tree.charge
			goal = tree.global_position + Vector2.from_angle(mothman.age * 0.3) * Vector2(80, 45)
			keep_away = 2.0
	var from: Vector2 = mothman.global_position
	mothman.waddle(goal, delta, keep_away)
	# He does not like wet feet.
	if clearing._web._is_water(mothman.global_position):
		mothman.global_position = from


func _charged_trees() -> Array:
	return _awake_trees().filter(func(tree: Node) -> bool: return tree.charge > 0.05)


func _awake_trees() -> Array:
	return get_tree().get_nodes_in_group("awake_trees").filter(func(tree: Node) -> bool: return not tree.is_queued_for_deletion() and clearing.is_ancestor_of(tree))


func _drop_cocoon(cocoon: Node2D) -> void:
	cocoons.erase(cocoon)
	cocoon.queue_free()
