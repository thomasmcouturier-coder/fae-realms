class_name CreatureRoster
extends Node2D
## The creature roster: every other module reaches moths, cocoons and storms through it.
## Public contract: moths, cocoons, storms, the signals cocoon_spun and storm_hatched,
## add_moth, add_cocoon, add_storm, cocoon_on, waking_cocoon, storm_started, wake,
## release, removable_at, release_creature and describe_at. Saving reads the three
## arrays (garden_capture.gd, garden_restore.gd). New creatures (the moth deity, its
## breath cloud) are added here so callers never learn a new module.
## Looks after the creatures that start at an altar. A lanternwing follows light and
## carries a little of it to dark flowers. Three of them drawn to the same charged
## tree spin a cocoon, and lightning later wakes a Drizzelknot, a little storm, out of it.

signal cocoon_spun
signal storm_hatched

const Lanternwing := preload("res://creatures/lanternwing.gd")
const Cocoon := preload("res://creatures/cocoon.gd")
const Drizzelknot := preload("res://creatures/drizzelknot.gd")
const DrizzelknotController := preload("res://creatures/drizzelknot_controller.gd")
const FlockRest := preload("res://creatures/flock_rest.gd")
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
var clearing: LegacyGardenClearing
var moths: Array = []
var cocoons: Array = []
var storms: Array = []
var _gathering_tree: SanctuaryTree
var _gathered: float = 0.0
var _flock := FlockRest.new(self)
var _clouds := DrizzelknotController.new(self)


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


## Depth sorting uses the spot beneath the floating Drizzelknot.
## `parents` holds the wing numbers of the three lanternwings it came from.
func add_storm(spot: Vector2, parents: Array) -> Node2D:
	var storm := Drizzelknot.new()
	storm.parents = parents
	clearing.add_child(storm)
	storm.global_position = spot
	storms.append(storm)
	return storm


func cocoon_on(tree: SanctuaryTree) -> Node2D:
	for cocoon in cocoons:
		if cocoon.tree == tree:
			return cocoon
	return null


## The cocoon that the next lightning goes to.
func waking_cocoon() -> Node2D:
	if not storms.is_empty():
		return null
	for cocoon in cocoons:
		if cocoon.ripe and is_instance_valid(cocoon.tree):
			return cocoon
	return null


## A cocoon sleeps until a storm begins after it was spun.
func storm_started() -> void:
	for cocoon in cocoons:
		cocoon.ripe = true


func wake(cocoon: Node2D) -> void:
	if not storms.is_empty() or not cocoons.has(cocoon):
		return
	var tree: SanctuaryTree = cocoon.tree
	var storm := add_storm(tree.global_position + Vector2(0, 40), cocoon.wings)
	storm.hatch(40.0 - Cocoon.crown(tree).y)
	var silk := cocoon.global_position
	var parents: Array = cocoon.wings
	_drop_cocoon(cocoon)
	# The three parents come back to see what they made.
	for index in range(parents.size()):
		add_moth(silk + Vector2((index - 1) * 30, -10), tree.global_position, parents[index])
	storm_hatched.emit()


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


func removable_at(spot: Vector2) -> Node2D:
	var nearest: Node2D = null
	var distance := INF
	for creature in storms + moths:
		var center: Vector2 = creature.body_position() if creature is Drizzelknot else creature.global_position
		var offset := spot.distance_to(center)
		if offset <= (38.0 if creature is Drizzelknot else 18.0) and offset < distance:
			nearest = creature
			distance = offset
	return nearest


func release_creature(creature: Node2D) -> String:
	var cloud := creature is Drizzelknot
	if cloud:
		storms.erase(creature)
	else:
		moths.erase(creature)
		_gathered = 0.0
	creature.queue_free()
	return "The Drizzelknot drifts away." if cloud else "The lanternwing flutters away."


func describe_at(spot: Vector2) -> String:
	for storm in storms:
		if spot.distance_to(storm.body_position()) <= 38.0:
			storm.stretch()
			return "A Drizzelknot, a pocket storm with two round eyes and one sleepy third. It stretches for you, then drifts off to visit flowers and sunbeams."
	for cocoon in cocoons:
		if spot.distance_to(cocoon.global_position) <= 30.0:
			return "The cocoon twitches. The sky is about to wake it." if cocoon.ripe else "Something sleeps in the silk, and peeps out. The next storm will wake it."
	for moth in moths:
		if spot.distance_to(moth.global_position) <= 18.0:
			if moth.carrying:
				return "A lanternwing, full of light, looking for a dark flower to leave it on."
			if not storms.is_empty():
				return "A lanternwing, flitting between flowers and trees, looking for light to share."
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
		_flock.advance(delta)
		for index in range(moths.size()):
			var moth: Node2D = moths[index]
			if not _flock.settle(moth, index, delta):
				moth.resting = false
				_run_errand(moth, delta)
	_flock.update_glow()
	_clouds.advance(delta)


## The brightest tree without a cocoon calls, once there are enough moths for one.
func _choose_gathering_tree() -> SanctuaryTree:
	# Don't gather again until the last cloud has left.
	if moths.size() < COCOON_SIZE or not storms.is_empty() or not cocoons.is_empty():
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
		moth.resting = false
		if not moth in chosen:
			_run_errand(moth, delta)
			continue
		moth.errand = null
		var around := Vector2.from_angle(moth.age * 1.6 + index * TAU / moths.size()) * Vector2(26, 14)
		moth.global_position = moth.global_position.move_toward(center + around, FLY_SPEED * 1.4 * delta)
		if moth.global_position.distance_to(center) <= GATHER_REACH:
			arrived += 1
	if arrived < COCOON_SIZE:
		_gathered = 0.0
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
	_wander(moth, delta)


func _circle(moth: Node2D, center: Vector2, delta: float) -> void:
	var around := Vector2.from_angle(moth.age * 0.9 + moth.get_index() * 2.4) * Vector2(34, 16)
	moth.global_position = moth.global_position.move_toward(center + around, FLY_SPEED * delta)


## Between errands it flits between flowers and awake trees.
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
		return flower.charge <= 0.05 and flower.moth_rest_left <= 0.0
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


func _charged_trees() -> Array:
	return _awake_trees().filter(func(tree: Node) -> bool: return tree.charge > 0.05)


func _awake_trees() -> Array:
	return clearing.query.awake_trees()


func _drop_cocoon(cocoon: Node2D) -> void:
	cocoons.erase(cocoon)
	cocoon.queue_free()
