## Lets charge, pond water and the pond's warmth flow from their sources along the threads.
## Contract:
## - Owned by one LightWeb as `_flow`; the web's spread_charge, spread_water, pond_warmth
##   and _pond_influence forward here. Flow settings (charge_carried, pond_carried,
##   leads_per_tree) and `rain` stay exported on the web.
## - spread_charge() feeds the closest flowers in each awake tree's shade, tells each tree's
##   undergrowth which flowers it shades and feeds, and writes `charge` on every grown flower.
##   It owns `charge_leads` (tree-to-flower paths), which LightWebArt draws.
## - spread_water() writes `water` on grown flowers (pond influence or rain) and on growing
##   ones (rain only). pond_influence() is 1 on ring flowers, weakening along the threads.
## - announce_pond_light() emits the web's `pond_light_changed` while a pond ring exists.
class_name LightFlow
extends RefCounted

var web: LightWeb
## Each entry holds a path from a tree to a flower and the tree itself.
var charge_leads: Array[Array] = []


func _init(light_web: LightWeb) -> void:
	web = light_web


## Charge enters at the closest flowers in a tree's shade and flows on along the threads.
func spread_charge() -> void:
	charge_leads.clear()
	var level: Dictionary = {}
	var world := WorldQuery.of(web)
	for tree in world.awake_trees_anywhere():
		var roots: Vector2 = tree.global_position
		var shaded: Array[SacredPlant] = web._flowers.filter(func(flower: SacredPlant) -> bool:
			return world.tree_reaches(tree, flower.global_position))
		shaded.sort_custom(func(x: SacredPlant, y: SacredPlant) -> bool:
			return roots.distance_squared_to(x.global_position) < roots.distance_squared_to(y.global_position))
		var fed := shaded.slice(0, web.leads_per_tree)
		tree.undergrowth.sense(shaded, fed, world.is_water)
		if tree.charge <= 0.0:
			continue
		for flower in fed:
			charge_leads.append([web._open_path(roots, flower.global_position), tree])
			level[flower] = maxf(level.get(flower, 0.0), tree.charge)
	_spread(level, web.charge_carried)
	if web._nexus != null:
		web._nexus.charge = level.get(web._nexus, 0.0)
	for flower in web._flowers:
		flower.charge = maxf(level.get(flower, 0.0), flower.carried_light)


## Every flower connected to the ring colours the sky: 0 is night, 1 is day.
## Flowers in the ring count fully, and others less with every step away from it.
func pond_warmth() -> float:
	var level := pond_influence()
	var sum := 0.0
	var total := 0.0
	for flower in level:
		sum += flower.pond_warmth * level[flower]
		total += level[flower]
	return sum / total if total > 0.0 else 0.0


func pond_influence() -> Dictionary:
	var level: Dictionary = {}
	for loop in web.loops:
		if not loop.is_sigil:
			for flower in loop.members:
				level[flower] = 1.0
	_spread(level, web.pond_carried)
	return level


## Pond water follows connected grown flowers; rain also reaches young and isolated ones.
func spread_water() -> void:
	var level := pond_influence()
	for flower in web._flowers:
		flower.water = maxf(web.rain, level.get(flower, 0.0))
	for flower in web._growing:
		flower.water = web.rain


func announce_pond_light() -> void:
	if web.loops.any(func(loop: LightWeb.LightLoop) -> bool: return not loop.is_sigil):
		web.pond_light_changed.emit(pond_warmth())


## Lets any influence flow from its sources along the threads, weakening at every flower.
func _spread(level: Dictionary, carried: float) -> void:
	var queue := level.keys()
	while not queue.is_empty():
		var current: LightMember = queue.pop_front()
		var passed_on: float = level[current] * carried
		if passed_on < 0.02:
			continue
		for next in web.linked_members(current):
			if passed_on > level.get(next, 0.0) + 0.001:
				level[next] = passed_on
				queue.append(next)
