class_name WalkingSeeds
extends Node
## Routes optional seed deliveries without consuming the pickup until it arrives.

signal delivered(pickup: ResourcePickup)
signal ring_formed(ring: SeedRing)
signal gods_answered(ring: SeedRing)
signal altar_spacing_blocked(flower: SacredPlant)

const SeedRing := preload("res://seeds/seed_ring.gd")
const Walker := preload("res://seeds/walker.gd")
const SeedPaths := preload("res://seeds/seed_paths.gd")
const SPEED: float = 35.0
const RETRY_DELAY: float = 4.0
const ATTRACTION_DISTANCE: float = 110.0
## A flower shining with a tree's lightning calls seeds from much farther.
const CHARGED_REACH: float = 260.0
const MEETING_WAIT: float = 12.0
const GATHERING_DURATION: float = 12.0
const RING_SIZE: int = 3
const RING_CAPACITY: int = 6
const MAX_ALTARS: int = 3
const HIDE_TIME: float = 4.0
const CIRCLE_RADIUS: float = 19.0
const STARTLE_RADIUS: float = 220.0
const ESCAPE_DISTANCE: float = 72.0

var clearing: Node2D:
	set(value):
		clearing = value
		_paths.clearing = value
var store: Node2D
## Each walking pickup and its Walker.
var _walkers := {}
## Each flower with a temporary circle, and the seconds that circle has left.
var _gatherings := {}
var _paths := SeedPaths.new()


func start(pickup: ResourcePickup) -> void:
	if _walkers.has(pickup):
		return
	pickup.walking = true
	_walkers[pickup] = Walker.new()


## Seeds in a ring are devoted: they only run when their own ring is struck.
func startle(strike: Vector2, struck_ring: SeedRing = null, radius: float = STARTLE_RADIUS) -> void:
	for pickup in _walkers:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		var walker: Walker = _walkers[pickup]
		var in_ring: bool = walker.ring != null
		if in_ring:
			if walker.ring != struck_ring:
				continue
		elif pickup.global_position.distance_to(strike) > radius:
			continue
		var direction: Vector2 = pickup.global_position - strike
		if direction.is_zero_approx():
			direction = Vector2.from_angle(walker.angle)
		var destinations: Array[Vector2] = []
		if in_ring:
			destinations = _hideouts(pickup.global_position)
		for offset in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
			destinations.append(pickup.global_position + direction.normalized().rotated(offset) * ESCAPE_DISTANCE)
		var path := PackedVector2Array()
		for destination in destinations:
			path = _paths.route(pickup.global_position, destination)
			if not path.is_empty():
				break
		if not path.is_empty():
			walker.flee(path)
		elif in_ring:
			# A ring seed with nowhere to run cowers where it is.
			walker.target = null
			walker.rest(HIDE_TIME)


## Walking seeds near a spot that do not belong to a ring.
func free_walkers_near(spot: Vector2, radius: float) -> Array:
	return _walkers.keys().filter(func(pickup: Variant) -> bool:
		return is_instance_valid(pickup) and not pickup.is_queued_for_deletion() and _walkers[pickup].ring == null and pickup.global_position.distance_to(spot) <= radius)


func strike_ring(ring: SeedRing, with_gift: bool = false) -> void:
	if not can_strike_ring(ring):
		return
	# With no seed left to come back, the altar answers at once.
	if _ring_members(ring) == 0:
		ring.answer_gifted = with_gift
		_answer_ring(ring)
		return
	ring.answer_gifted = with_gift
	ring.answer_pending = true
	startle(ring.global_position, ring)


func ring_size(ring: SeedRing) -> int:
	return _ring_members(ring)


## Unstruck rings lose patience after a few storms, and their seeds move on.
func storm_passed() -> void:
	for ring in rings():
		if ring.is_lasting():
			continue
		ring.storms_left -= 1
		if ring.storms_left <= 0:
			_end_ring(ring)


func rings() -> Array:
	return get_tree().get_nodes_in_group("seed_rings").filter(func(ring: Node) -> bool: return not ring.is_queued_for_deletion() and clearing.is_ancestor_of(ring))


func has_open_nexus() -> bool:
	return rings().any(func(ring: Node) -> bool: return ring is SeedRing and ring.nexus_open)


func altar_count() -> int:
	return rings().filter(func(ring: Node) -> bool: return ring is SeedRing and ring.is_lasting()).size()


func can_strike_ring(ring: SeedRing) -> bool:
	return not ring.nexus_open and (ring.is_lasting() or altar_count() < MAX_ALTARS)


func ring_at(flower: Variant) -> SeedRing:
	for ring in rings():
		if ring.flower == flower:
			return ring
	return null


func altar_at(spot: Vector2) -> SeedRing:
	var nearest: SeedRing
	for ring in rings():
		if not ring.is_altar_click(spot):
			continue
		if nearest == null or spot.distance_squared_to(ring.global_position) < spot.distance_squared_to(nearest.global_position):
			nearest = ring
	return nearest


func ring_of(pickup: ResourcePickup) -> SeedRing:
	return _walkers[pickup].ring if _walkers.has(pickup) else null


func add_ring(flower: SacredPlant = null, storms_left: int = SeedRing.STORMS_TO_WAIT, strength: int = 0) -> SeedRing:
	var ring := SeedRing.new()
	ring.flower = flower
	ring.storms_left = storms_left
	ring.strength = strength
	ring.answered_strikes = strength
	clearing.add_child(ring)
	if is_instance_valid(flower):
		ring.global_position = flower.global_position
		ring.source_type = flower.seed_type
		ring.remember_links(clearing._web.neighbours_of(flower))
	return ring


func join_ring(pickup: ResourcePickup, ring: SeedRing) -> void:
	var walker: Walker = _walkers[pickup]
	walker.join_ring(ring)


func detach_flower(ring: SeedRing, seed_returned: bool) -> void:
	if not is_instance_valid(ring.flower) or ring.flower.is_queued_for_deletion():
		return
	ring.source_type = ring.flower.seed_type
	ring.remember_links(clearing._web.neighbours_of(ring.flower))
	ring.flower = null
	ring.anchor_detached = true
	ring.source_seed_returned = seed_returned
	ring.queue_redraw()


func dismantle(ring: SeedRing) -> void:
	for pickup in _walkers.keys().duplicate():
		if not is_instance_valid(pickup) or _walkers[pickup].ring != ring:
			continue
		_walkers.erase(pickup)
		pickup.remove_from_group("resource_pickups")
		pickup.queue_free()
		clearing._add_to_inventory(pickup.resource_type)
	ring.queue_free()


func _physics_process(delta: float) -> void:
	_paths.age(delta)
	_advance_gatherings(delta)
	for ring in rings():
		var is_gone: bool = not ring.anchor_detached and (
			not is_instance_valid(ring.flower) or ring.flower.is_queued_for_deletion()
		)
		# An altar stays even when the fairy has collected every seed.
		if is_gone or (not ring.is_lasting() and _ring_members(ring) == 0):
			_end_ring(ring)
	for key in _walkers.keys():
		if not is_instance_valid(key) or key.is_queued_for_deletion():
			_walkers.erase(key)
			continue
		var pickup: ResourcePickup = key
		var walker: Walker = _walkers[pickup]
		match walker.state:
			Walker.State.FLEEING:
				_flee(pickup, walker, delta)
			Walker.State.RESTING:
				_rest(walker, delta)
			Walker.State.GATHERED:
				if walker.ring != null:
					_tend_ring(pickup, walker, delta)
				else:
					_circle(pickup, walker, walker.flower.global_position, delta)
			Walker.State.MEETING:
				if _wait_for_partner(pickup, walker, delta):
					_travel(pickup, walker, delta)
			Walker.State.TRAVELLING:
				_travel(pickup, walker, delta)


func _advance_gatherings(delta: float) -> void:
	for flower in _gatherings.keys():
		if not is_instance_valid(flower) or flower.is_queued_for_deletion() or flower.charge <= 0.05 or _circling(flower).is_empty():
			_end_gathering(flower)
			continue
		_gatherings[flower] -= delta
		if _gatherings[flower] <= 0.0:
			_end_gathering(flower)


func _flee(pickup: ResourcePickup, walker: Walker, delta: float) -> void:
	var next := pickup.global_position.move_toward(walker.path[0], SPEED * 1.8 * delta)
	if not _paths.is_clear(next):
		walker.rest(RETRY_DELAY)
		return
	pickup.global_position = next
	if next.distance_to(walker.path[0]) >= 0.1:
		return
	walker.path.remove_at(0)
	if not walker.path.is_empty():
		return
	if walker.ring != null:
		walker.rest(HIDE_TIME)
	else:
		walker.travel()


func _rest(walker: Walker, delta: float) -> void:
	walker.timer -= delta
	if walker.timer > 0.0:
		return
	if walker.ring != null:
		walker.join_ring(walker.ring)
	else:
		walker.travel()


## True when something better has appeared and the seed sets off again.
func _wait_for_partner(pickup: ResourcePickup, walker: Walker, delta: float) -> bool:
	_choose_attraction(pickup, walker)
	if not _gatherings.has(walker.target) and ring_at(walker.target) == null:
		walker.target = null
	if walker.target != null:
		walker.travel()
		return true
	walker.timer -= delta
	if walker.timer <= 0.0:
		walker.travel()
	return false


func _travel(pickup: ResourcePickup, walker: Walker, delta: float) -> void:
	walker.look -= delta
	if walker.look <= 0.0:
		walker.look = 0.5
		var previous = walker.target
		_choose_attraction(pickup, walker)
		if walker.target != previous:
			walker.path = PackedVector2Array()
	var target = walker.target
	if target != null and (not is_instance_valid(target) or target.is_queued_for_deletion() or (target.charge <= 0.05 and ring_at(target) == null)):
		walker.target = null
		walker.path = PackedVector2Array()
	if walker.path.is_empty():
		_choose_attraction(pickup, walker)
		var destination: Vector2 = store.global_position
		if walker.target != null:
			destination = walker.target.global_position
		walker.path = _paths.route(pickup.global_position, destination)
		if walker.path.is_empty():
			# A blocked destination never consumes the seed; the fairy can collect it.
			if walker.target != null:
				walker.visited.append(walker.target)
			walker.target = null
			walker.rest(RETRY_DELAY)
			return
	var next := pickup.global_position.move_toward(walker.path[0], SPEED * delta)
	if not _paths.is_clear(next):
		# With a flower in mind it tries a new way at once, otherwise it rests first.
		if walker.target == null:
			walker.rest(RETRY_DELAY)
		else:
			walker.path = PackedVector2Array()
		return
	pickup.global_position = next
	if next.distance_to(walker.path[0]) >= 0.1:
		return
	walker.path.remove_at(0)
	if not walker.path.is_empty():
		return
	if walker.target == null:
		_walkers.erase(pickup)
		delivered.emit(pickup)
		return
	var flower: SacredPlant = walker.target
	walker.visited.append(flower)
	walker.target = null
	_arrive_at_flower(pickup, walker, flower)


func _choose_attraction(pickup: ResourcePickup, walker: Walker) -> void:
	var nearest: SacredPlant
	var distance := ATTRACTION_DISTANCE
	var meeting_places := _gatherings.keys()
	for ring in rings():
		if _ring_members(ring) < RING_CAPACITY:
			if is_instance_valid(ring.flower) and not ring.flower.is_queued_for_deletion():
				meeting_places.append(ring.flower)
	for flower in meeting_places:
		if not is_instance_valid(flower) or flower.is_queued_for_deletion() or flower in walker.visited:
			continue
		var candidate: float = pickup.global_position.distance_to(flower.global_position)
		if candidate < distance:
			nearest = flower
			distance = candidate
	if nearest != null:
		walker.target = nearest
		return
	if walker.target != null:
		return
	# A flower where another seed already waits calls first, so that they find each other.
	distance = CHARGED_REACH
	for other: Walker in _walkers.values():
		if other != walker and other.state == Walker.State.MEETING and is_instance_valid(other.flower) and other.flower.charge > 0.05 and not other.flower in walker.visited:
			var candidate: float = pickup.global_position.distance_to(other.flower.global_position)
			if candidate < distance:
				nearest = other.flower
				distance = candidate
	if nearest == null:
		for flower in clearing._web.grown_flowers():
			if flower.charge <= 0.05 or flower in walker.visited:
				continue
			var candidate: float = pickup.global_position.distance_to(flower.global_position)
			if candidate < distance:
				nearest = flower
				distance = candidate
	if nearest != null:
		walker.target = nearest


func _arrive_at_flower(pickup: ResourcePickup, walker: Walker, flower: SacredPlant) -> void:
	var ring := ring_at(flower)
	if ring != null:
		if _ring_members(ring) < RING_CAPACITY:
			join_ring(pickup, ring)
		return
	if _gatherings.has(flower):
		_join_gathering(pickup, walker, flower)
		var circling := _circling(flower)
		if circling.size() < RING_SIZE:
			_gatherings[flower] = GATHERING_DURATION
			return
		_gatherings.erase(flower)
		if not _has_altar_room(flower.global_position):
			_end_gathering(flower)
			altar_spacing_blocked.emit(flower)
			return
		ring = add_ring(flower)
		for member in circling:
			join_ring(member, ring)
		ring_formed.emit(ring)
		return
	walker.state = Walker.State.MEETING
	walker.flower = flower
	walker.timer = MEETING_WAIT
	for other in _walkers:
		if other == pickup or not is_instance_valid(other) or other.is_queued_for_deletion():
			continue
		var partner: Walker = _walkers[other]
		if partner.state == Walker.State.MEETING and partner.flower == flower and partner.timer > 0.0:
			_gatherings[flower] = GATHERING_DURATION
			_join_gathering(other, partner, flower)
			_join_gathering(pickup, walker, flower)
			return


func _join_gathering(pickup: ResourcePickup, walker: Walker, flower: SacredPlant) -> void:
	walker.gather(flower)
	walker.angle = fposmod(pickup.get_instance_id() * 2.399963, TAU)


## The seeds in the temporary circle around a flower.
func _circling(flower: Variant) -> Array:
	return _walkers.keys().filter(func(member: Variant) -> bool: return is_instance_valid(member) and not member.is_queued_for_deletion() and _walkers[member].state == Walker.State.GATHERED and _walkers[member].ring == null and _walkers[member].flower == flower)


## Walk back to the ring if need be, then circle it.
func _tend_ring(pickup: ResourcePickup, walker: Walker, delta: float) -> void:
	var ring: SeedRing = walker.ring
	if pickup.global_position.distance_to(ring.global_position) <= CIRCLE_RADIUS * 2.0:
		walker.path = PackedVector2Array()
		_circle(pickup, walker, ring.global_position, delta)
		if ring.answer_pending:
			_answer_ring(ring)
		return
	if walker.path.is_empty():
		walker.path = _paths.route(pickup.global_position, ring.global_position)
		if walker.path.is_empty():
			walker.rest(RETRY_DELAY)
			return
	var next := pickup.global_position.move_toward(walker.path[0], SPEED * delta)
	if not _paths.is_clear(next):
		walker.rest(RETRY_DELAY)
		return
	pickup.global_position = next
	if next.distance_to(walker.path[0]) < 0.1:
		walker.path.remove_at(0)


## Grown undergrowth within running distance, nearest first.
func _hideouts(from: Vector2) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for tree in clearing.get_children():
		if not tree is SanctuaryTree or tree.is_queued_for_deletion():
			continue
		var growth: Undergrowth = tree.undergrowth
		for sprout in growth.sprouts:
			var spot := growth.to_global(sprout.spot)
			var distance := from.distance_to(spot)
			if sprout.threshold < growth.spread and distance > 40.0 and distance < STARTLE_RADIUS:
				spots.append(spot)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return from.distance_squared_to(a) < from.distance_squared_to(b))
	return spots.slice(0, 5)


func _ring_members(ring: SeedRing) -> int:
	var members := 0
	for member in _walkers:
		if is_instance_valid(member) and not member.is_queued_for_deletion() and _walkers[member].ring == ring:
			members += 1
	return members


func _has_altar_room(spot: Vector2) -> bool:
	for ring in rings():
		if ring.is_lasting() and spot.distance_to(ring.global_position) < SeedRing.MIN_ALTAR_DISTANCE:
			return false
	return true


func _answer_ring(ring: SeedRing) -> void:
	if ring.nexus_open:
		return
	if ring.answer(ring.answer_gifted, not has_open_nexus()):
		gods_answered.emit(ring)


func _end_ring(ring: SeedRing) -> void:
	for walker in _walkers.values():
		if walker.ring == ring:
			walker.leave_ring()
	ring.queue_free()


func _circle(pickup: ResourcePickup, walker: Walker, center: Vector2, delta: float) -> void:
	walker.angle += delta * 0.8
	var destination: Vector2 = center + Vector2.from_angle(walker.angle) * CIRCLE_RADIUS
	var next := pickup.global_position.move_toward(destination, SPEED * delta)
	if _paths.is_clear(next):
		pickup.global_position = next


func _end_gathering(flower: Variant) -> void:
	for member in _circling(flower):
		_walkers[member].travel()
	_gatherings.erase(flower)
