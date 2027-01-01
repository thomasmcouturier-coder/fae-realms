class_name FloraRenderer
extends Node2D
## One garden-local index. The copies supplied by PondBank have no live ownership tokens.

const MATERIALS := {
	"red": preload("res://art/materials/red.png"),
	"moonbell": preload("res://art/materials/moonbell.png"),
	"broadleaf": preload("res://art/materials/sapling.png"),
	"dew": preload("res://art/materials/dew.png"),
}
# Keep full-size body widths available for detachment. Picking uses HIT_RADII throughout.
const ATTACHED_SEED_SCALE := 0.60
const WIDTHS := {"red": 22.0, "moonbell": 20.0, "broadleaf": 26.0, "dew": 15.0}
const HIT_RADII := {"red": 15.0, "moonbell": 15.0, "broadleaf": 17.0, "dew": 11.0}
const AttachmentView = preload("res://src/flora/attachment_view.gd")
const StarterRoot = preload("res://src/flora/starter_root_view.gd")

## A detached hit in garden space. An empty owner identifies a plant or the starter root.
class Target:
	var id: String
	var owner_id := ""
	var kind := ""
	var anchor: Vector2
	# Godot sorts whole plants by root Y, then scene order. Slots only break ties locally.
	var depth: Vector3
	var covered := false
	var distance: float
	var direct := false

	func _init(key: String, spot: Vector2, point: Vector2, plant: Node2D, slot := 0) -> void:
		id = key
		anchor = spot
		depth = depth_of(plant, slot)
		# A midpoint computed from two moving Vector2s can differ by a fraction of a pixel.
		distance = snappedf(spot.distance_to(point), 0.001)

	static func depth_of(plant: Node2D, slot := 0) -> Vector3:
		return Vector3(plant.position.y, plant.get_index(), slot)


var _plants: Dictionary[String, Node2D] = {}
var _materials: Dictionary[String, AttachmentView] = {}
var _attached: Dictionary[String, GardenModel.Source] = {}
var _trees: Array[BroadleafView] = []
var _structure: Dictionary = {}
var _starter := StarterRoot.new()
var _anchors: Dictionary[String, Vector2] = {}
var _hovered := ""
var _highlight := ""
var _visual_time := 0.0
var _bounds: Rect2


func _ready() -> void:
	y_sort_enabled = true
	add_child(_starter)


func view_for(id: String) -> Node2D:
	return _materials[id].face if _materials.has(id) else _plants.get(id)


func sync(plants: Array[GardenModel.Plant], sources: Array[GardenModel.Source],
		ground: GardenGround, starter_site: Vector2, snap: bool, bounds := PondBank.BOUNDS,
		contacts: Dictionary[String, Vector2] = {}) -> void:
	_bounds = bounds
	_starter.position = starter_site
	var present := {}
	var structure := {}
	_trees.clear()
	for plant in plants:
		present[plant.id] = true
		var fresh := not _plants.has(plant.id)
		if fresh:
			var node: Node2D = BroadleafView.new() if plant.kind == "broadleaf" else FlowerView.new()
			_plants[plant.id] = node
			add_child(node)
		var view := _plants[plant.id]
		view.position = plant.position
		if view is BroadleafView:
			_trees.append(view)
			view.sync(plant, snap or fresh)
			structure[plant.id] = [plant.position, plant.planting_order, plant.variation_seed]
		elif view is FlowerView:
			view.sync(plant, snap or fresh, contacts.get(plant.id, Vector2.INF))
			view.socket_edge = _edge_offset(view, plant.kind)
	if structure != _structure:
		_structure = structure
		_adapt_trees(plants, ground)

	# An ordinary place stays occupied while a walker carries its seed away.
	# Resolve the actual owner once per source, including independent dew and recovery.
	_attached.clear()
	for source in sources:
		if source.owner_id != GardenModel.STARTER_ROOT and not present.has(source.owner_id):
			continue
		if not MATERIALS.has(source.kind):
			continue
		_attached[source.id] = source
		var parent: Node2D = _starter if source.owner_id == GardenModel.STARTER_ROOT else _plants[source.owner_id]
		if not _materials.has(source.id):
			var width: float = WIDTHS[source.kind]
			if source.kind in ["red", "moonbell"]:
				width *= ATTACHED_SEED_SCALE
			var item := AttachmentView.new(MATERIALS[source.kind], width, source.variation_seed)
			parent.add_child(item)
			_materials[source.id] = item
		elif _materials[source.id].get_parent() != parent:
			_materials[source.id].reparent(parent, false)
	for id in _materials.keys():
		if not _attached.has(id):
			_materials[id].free()
			_materials.erase(id)
			_anchors.erase(id)
	# Transfer or release children before freeing any former owner.
	for id in _plants.keys():
		if not present.has(id):
			_plants[id].free()
			_plants.erase(id)


# Growth and charge never invalidate the layout. Pass only detached garden facts.
func _adapt_trees(plants: Array[GardenModel.Plant], ground: GardenGround) -> void:
	var positions: Dictionary[int, Vector2] = {}
	for plant in plants:
		if plant.kind == "broadleaf":
			positions[plant.planting_order] = plant.position
	for plant in plants:
		if plant.kind != "broadleaf":
			continue
		var shore := ground.nearest_water(plant.position)
		var probe := BroadleafContext.canopy_probe(plant.position, shore)
		var clearance := probe.distance_to(ground.nearest_water(probe))
		var view := _plants[plant.id] as BroadleafView
		view.apply_posture(BroadleafContext.posture(plant.position, plant.planting_order,
			plant.variation_seed, shore, clearance, positions))


func projections() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tree in _trees:
		if tree.mature:
			result.append(tree.projection())
	return result


func present(time: float, fraction: float) -> void:
	_visual_time = time
	for view in _plants.values():
		if view is BroadleafView:
			view.present(time, fraction)
		elif view is FlowerView:
			view.present(time, fraction)
	for id in _attached:
		var source := _attached[id]
		var item := _materials[id]
		var parent := item.get_parent() as Node2D
		# The socket includes its edge correction, even between ordinary seeds.
		var in_socket: bool = parent is FlowerView and parent.in_socket(source.kind)
		var edge := Vector2.INF if in_socket else _edge_offset(parent, source.kind)
		var offset: Vector2 = edge if edge.is_finite() else parent.attachment(source.kind)
		_anchors[id] = parent.position + offset
		item.place(offset, edge.is_finite(), source.kind)


# Decide at rest with room for sway. INF leaves an attachment on its natural shoot.
func _edge_offset(parent: Node2D, kind: String) -> Vector2:
	if parent == _starter:
		return Vector2.INF
	var root := parent.position
	var rest: Vector2 = parent.resting_offset(kind) if parent is FlowerView else parent.attachment(kind)
	var safe := _bounds.grow(-21)
	if safe.has_point(root + rest):
		return Vector2.INF
	var inward := 1 if root.x < _bounds.get_center().x else -1
	var offset := Vector2(inward * 43, -25)
	if kind == "dew":
		offset = Vector2(inward * 8, 14)
	elif kind == "moonbell":
		# A turned husk must clear the opposite dew leaf even at maximum sway.
		offset = Vector2(inward * 46, -25) if parent.is_moonbell else Vector2(inward * 31, 35)
	return (root + offset).clamp(safe.position, safe.end) - root


func source_anchor(id: String) -> Vector2:
	return _anchors.get(id, Vector2.INF)


func visible_kinds() -> Array[String]:
	var kinds: Array[String] = []
	for id in _attached:
		var kind := _attached[id].kind
		if kind not in kinds:
			kinds.append(kind)
	return kinds


func targets_at(point: Vector2, retained_id := "", offering := false) -> Array[Target]:
	var hits: Array[Target] = []
	for id in _attached:
		var source := _attached[id]
		var center := source_anchor(id)
		var radius: float = HIT_RADII[source.kind]
		var reach := radius + (3.0 if id == retained_id else 0.0)
		if center.distance_squared_to(point) <= reach * reach:
			var item := _materials[id]
			var hit := Target.new(id, center, point, item.get_parent(), item.get_index())
			hit.owner_id = source.owner_id
			hit.kind = source.kind
			hit.direct = hit.distance <= radius - 4.0
			hits.append(hit)
	var foreground: Target
	for id in _plants:
		var view := _plants[id]
		var local := point - view.position
		var root_hit: bool = offering and view is BroadleafView and view.root_hit(local)
		if root_hit or view.hit_at(local):
			var hit := Target.new(id, view.position, point, view)
			if not offering or view is BroadleafView:
				hits.append(hit)
			if view is BroadleafView and (foreground == null or hit.depth > foreground.depth):
				foreground = hit
	if _starter.hit_at(point - _starter.position):
		hits.append(Target.new(GardenModel.STARTER_ROOT, _starter.position, point, _starter))
	if foreground != null:
		for hit in hits:
			hit.covered = hit.depth < foreground.depth
	return hits


func has_sleeping_tree() -> bool:
	for tree in _trees:
		if tree.mature and not tree.awake:
			return true
	return false


## Compute hits before lifting. These offsets never feed back into the attachment query.
func focus(hovered: String, selected: String, highlight: String) -> void:
	if _plants.has(_hovered):
		_plants[_hovered].self_modulate = Color.WHITE
	_starter.self_modulate = Color.WHITE
	_hovered = hovered
	_highlight = highlight
	var warmth := Color(1.12, 1.09, 1.01)
	if _plants.has(hovered):
		_plants[hovered].self_modulate = warmth
	if hovered == GardenModel.STARTER_ROOT:
		_starter.self_modulate = warmth
	var focus_id := hovered if _attached.has(hovered) else selected
	var spot := source_anchor(focus_id)
	for tree in _trees:
		tree.offering = _attached.has(selected) and _attached[selected].kind == "dew"
		tree.aimed = tree.offering and _plants.get(hovered) == tree
		# Plant can look through a covering crown. Leave every root in its normal draw order.
		tree.self_modulate.a = 1.0
		if spot.is_finite() and tree.hit_at(spot - tree.position):
			var parent := _materials[focus_id].get_parent() as Node2D
			if Target.depth_of(tree) > Target.depth_of(parent):
				tree.self_modulate.a = 0.30
	for id in _attached:
		var item := _materials[id]
		var kind := _attached[id].kind
		var marked := highlight == kind or (highlight == "*" and GardenGround.radius(kind) > 0)
		item.focus(_visual_time, id == selected or id == hovered, id == selected, marked)
		# Let the wheel expose overlapping faces without lifting a rear plant above a nearer one.
		var overlapping := id != focus_id and spot.distance_squared_to(_anchors[id]) < 14 * 14
		item.modulate.a = 0.24 if overlapping else 1.0
