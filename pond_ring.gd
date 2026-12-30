## Finds and grows the ring of light around the pond.
## Contract:
## - Owned by one LightWeb as `_ring`. It holds no state of its own: the ring is the web's
##   non-sigil LightLoop, and `pond_is_encircled` stays on the web.
## - take_in(flower) runs for every newly grown flower, after its threads exist: it widens
##   the ring when there is one, otherwise it looks for a ring through that flower.
## - after_removal(had_ring) runs once a removed flower's threads and loops are gone. It
##   looks for a new ring among the remaining flowers and emits `pond_ring_removed` if none.
## - A ring is found by walking the web's threads (neighbours_of) while adding up the turn
##   around the pond; growth happens through the web's _add_loop, _mark_loop_threads and
##   grove ground, so groves and signals behave as they always have.
## - Ring members are read only through _spot() and the web's neighbours_of(). A later
##   "ring member" contract (global_position, light_color, charge, pond_warmth; see F5)
##   widens the member type here and in LightLoop.flowers without touching the walk itself.
class_name PondRing
extends RefCounted

## How far a flower may sit from a ring edge and still be taken into the ring.
const TAKE_IN_DISTANCE: float = 70.0

var web: LightWeb


func _init(light_web: LightWeb) -> void:
	web = light_web


func take_in(flower: SacredPlant) -> void:
	if web.pond_is_encircled:
		_include_in_pond_ring(flower)
	else:
		look_for_ring(flower)


func after_removal(had_ring: bool) -> void:
	if not had_ring or web.pond_is_encircled:
		return
	for remaining in web._flowers:
		look_for_ring(remaining)
		if web.pond_is_encircled:
			break
	if not web.pond_is_encircled:
		web.pond_ring_removed.emit()


func look_for_ring(flower: SacredPlant) -> void:
	if web.pond_is_encircled or not is_instance_valid(web.pond):
		return
	# Walk the threads while adding up the turn around the pond. Reaching one flower
	# with two different totals means that the walk has gone all the way round.
	var center := web.pond.global_position
	var turn := {flower: 0.0}
	var parent := {flower: null}
	var queue: Array[SacredPlant] = [flower]
	while not queue.is_empty():
		var current: SacredPlant = queue.pop_front()
		for next in web.neighbours_of(current):
			var step := (_spot(current) - center).angle_to(_spot(next) - center)
			var total: float = turn[current] + step
			if not turn.has(next):
				turn[next] = total
				parent[next] = current
				queue.append(next)
			elif absf(turn[next] - total) > PI:
				var ring := _include_nearby(_ring_between(current, next, parent))
				web._add_loop(ring, false)
				web.pond_is_encircled = true
				web.pond_encircled.emit(ring)
				return


func _include_in_pond_ring(flower: SacredPlant) -> void:
	var neighbours := web.neighbours_of(flower)
	for loop in web.loops:
		if loop.is_sigil or flower in loop.flowers:
			continue
		var best_index := -1
		var best_distance := TAKE_IN_DISTANCE
		for index in range(loop.flowers.size()):
			var a := loop.flowers[index]
			var b := loop.flowers[(index + 1) % loop.flowers.size()]
			if not a in neighbours or not b in neighbours:
				continue
			var nearest := Geometry2D.get_closest_point_to_segment(_spot(flower), _spot(a), _spot(b))
			var distance := nearest.distance_to(_spot(flower))
			if distance > best_distance:
				continue
			var proposed := loop.flowers.duplicate()
			proposed.insert(index + 1, flower)
			var points := PackedVector2Array(proposed.map(func(member: SacredPlant) -> Vector2: return _spot(member)))
			if not Geometry2D.is_point_in_polygon(web.pond.global_position, points):
				continue
			best_index = index
			best_distance = distance
		if best_index < 0:
			continue
		var previous_path := loop.path
		loop.flowers.insert(best_index + 1, flower)
		loop.grove_history.append(loop.flowers.duplicate())
		loop.path = web._closed_path(loop.flowers)
		loop.colors = web._blend_along(loop.path, loop.flowers, true)
		for thread in web.threads:
			thread.in_loop = false
		for existing in web.loops:
			web._mark_loop_threads(existing)
		web._ground.reshape_grove(loop, previous_path, WorldQuery.of(web))
		return


## Far-reaching threads can skip flowers that visibly belong to the ring. Take them in,
## so that every flower counts and light passes through all of them.
func _include_nearby(ring: Array[SacredPlant]) -> Array[SacredPlant]:
	var index := 0
	while index < ring.size():
		var a := ring[index]
		var b := ring[(index + 1) % ring.size()]
		var others := web.neighbours_of(b)
		var found: SacredPlant = null
		for flower in web.neighbours_of(a):
			if flower in others and not flower in ring:
				var nearest := Geometry2D.get_closest_point_to_segment(_spot(flower), _spot(a), _spot(b))
				if nearest.distance_to(_spot(flower)) <= TAKE_IN_DISTANCE:
					found = flower
					break
		if found != null:
			ring.insert(index + 1, found)
		else:
			index += 1
	return ring


func _ring_between(first: SacredPlant, second: SacredPlant, parent: Dictionary) -> Array[SacredPlant]:
	var first_path := _path_to_root(first, parent)
	var second_path := _path_to_root(second, parent)
	while first_path.size() > 1 and second_path.size() > 1 and first_path[-2] == second_path[-2]:
		first_path.pop_back()
		second_path.pop_back()
	second_path.pop_back()
	second_path.reverse()
	first_path.append_array(second_path)
	return first_path


func _path_to_root(flower: SacredPlant, parent: Dictionary) -> Array[SacredPlant]:
	var path: Array[SacredPlant] = []
	while flower != null:
		path.append(flower)
		flower = parent[flower]
	return path


## The one place that reads where a ring member stands.
func _spot(member: SacredPlant) -> Vector2:
	return member.global_position
