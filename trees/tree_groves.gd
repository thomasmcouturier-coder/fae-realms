class_name TreeGroves
extends RefCounted
## Shared grove membership for one clearing. Mature trees within each other's
## shade radius are linked; every chain of links is one grove, so a single tree
## can join two patches. The map rebuilds only when mature trees change.

## Grove size where trees first frame the gaps between them.
const FIRST_GROVE: int = 3
## Grove size with the deepest woodland look.
const DEEP_WOOD: int = 7

var builds: int = 0
var _signature: int = 0
var _info := {}


static func of(clearing: Node) -> TreeGroves:
	if not clearing.has_meta("tree_groves"):
		clearing.set_meta("tree_groves", TreeGroves.new())
	var groves: TreeGroves = clearing.get_meta("tree_groves")
	groves._refresh(clearing)
	return groves


## 0 for a pair or a lone tree, rising evenly from the first grove to the deep wood.
static func depth_for(size: int) -> float:
	return clampf((size - FIRST_GROVE + 1.0) / (DEEP_WOOD - FIRST_GROVE + 1.0), 0.0, 1.0)


## Neighbour facts for a tree, or an empty dictionary if it is not a mature tree.
func info(tree: SanctuaryTree) -> Dictionary:
	return _info.get(tree.get_instance_id(), {})


func _mature_trees(clearing: Node) -> Array[SanctuaryTree]:
	var trees: Array[SanctuaryTree] = []
	for lifecycle in clearing.get("_lifecycles"):
		var tree := lifecycle.plant as SanctuaryTree
		if is_instance_valid(tree) and not tree.is_queued_for_deletion() and tree.is_mature:
			trees.append(tree)
	return trees


func _refresh(clearing: Node) -> void:
	var trees := _mature_trees(clearing)
	var key := []
	for tree in trees:
		key.append_array([tree.get_instance_id(), tree.global_position, tree.shade_radius])
	var signature := hash(key)
	if signature == _signature and builds > 0:
		return
	_signature = signature
	builds += 1
	_info.clear()
	var links: Array[Array] = []
	for tree in trees:
		links.append([])
	for a in range(trees.size()):
		for b in range(a + 1, trees.size()):
			var reach := minf(trees[a].shade_radius, trees[b].shade_radius)
			if trees[a].global_position.distance_squared_to(trees[b].global_position) <= reach * reach:
				links[a].append(b)
				links[b].append(a)
	var grove_of: Array[int] = []
	grove_of.resize(trees.size())
	grove_of.fill(-1)
	var sizes: Array[int] = []
	for start in range(trees.size()):
		if grove_of[start] >= 0:
			continue
		var grove := sizes.size()
		sizes.append(0)
		var waiting: Array[int] = [start]
		grove_of[start] = grove
		while not waiting.is_empty():
			var current: int = waiting.pop_back()
			sizes[grove] += 1
			for other in links[current]:
				if grove_of[other] < 0:
					grove_of[other] = grove
					waiting.append(other)
	var ranks := {}
	for index in range(trees.size()):
		var tree := trees[index]
		var push := Vector2.ZERO
		var elder: SanctuaryTree = null
		var older_pines := 0
		# Saved plant order is the best available age approximation.
		for other in links[index]:
			push += (tree.global_position - trees[other].global_position).normalized()
			if other < index:
				if elder == null:
					elder = trees[other]
				if trees[other].is_pine:
					older_pines += 1
		var neighbours: int = links[index].size()
		var openness := push.length() / neighbours if neighbours > 0 else 1.0
		var rank: int = ranks.get(grove_of[index], 0)
		ranks[grove_of[index]] = rank + 1
		_info[tree.get_instance_id()] = {
			"grove_size": sizes[grove_of[index]],
			"rank": rank,
			"neighbours": neighbours,
			"push": push,
			"elder": elder,
			"older_pines": older_pines,
			"openness": openness,
			# How enclosed by its own grove the tree is: 0 alone or at an open edge, 1 surrounded.
			"shelter": clampf(neighbours / 3.0, 0.0, 1.0) * (1.0 - 0.7 * openness),
		}
