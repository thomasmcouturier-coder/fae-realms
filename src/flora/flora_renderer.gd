class_name FloraRenderer
extends Node2D
## One garden-local index. The copies supplied by PondBank have no live ownership tokens.

const MATERIALS := {
	"red": preload("res://art/materials/red.png"),
	"moonbell": preload("res://art/materials/moonbell.png"),
	"broadleaf": preload("res://art/materials/sapling.png"),
	"dew": preload("res://art/materials/dew.png"),
}
# Socket and walker poses scale independently. Picking uses HIT_RADII throughout.
const ATTACHED_SEED_SCALE := 0.60
const WIDTHS := {GardenSanctuary.SEED: 34.0, "red": 22.0, "moonbell": 20.0, "broadleaf": 26.0, "dew": 15.0}
const HIT_RADII := {GardenSanctuary.SEED: 16.0, "red": 15.0, "moonbell": 15.0, "broadleaf": 17.0, "dew": 11.0}
const AttachmentView = preload("res://src/flora/attachment_view.gd")
const WalkerView = preload("res://src/flora/walker_view.gd")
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


var _clusters: Dictionary[String, UndergrowthView] = {}
var _unfurling: Array[UndergrowthView] = []
var _colonies := Botany.GroundIndex.new()
var _clusters_dirty := false
var _plants: Dictionary[String, Node2D] = {}
var _materials: Dictionary[String, AttachmentView] = {}
var _sources: Dictionary[String, GardenModel.Source] = {}
var _trees: Array[BroadleafView] = []
var _structure: Dictionary = {}
var _starter := StarterRoot.new()
var _anchors: Dictionary[String, Vector2] = {}
var _visitors: Dictionary[Vector2, int] = {}
var _front: Dictionary[Vector2, WalkerView] = {}
var _hovered := ""
var _visual_time := 0.0
var _bounds: Rect2
var seed_margin := Vector2.INF


func _ready() -> void:
	y_sort_enabled = true
	add_child(_starter)


func clear_garden() -> void:
	# Release attachments before their parent trees and flowers.
	for item in _materials.values():
		item.free()
	for plant in _plants.values():
		plant.free()
	for patch in _clusters.values():
		patch.free()
	_materials.clear()
	_anchors.clear()
	_plants.clear()
	_clusters.clear()
	_colonies = Botany.GroundIndex.new()
	_clusters_dirty = false
	_unfurling.clear()
	_structure.clear()
	_hovered = ""


func has_cluster(id: String) -> bool:
	return _clusters.has(id)


func add_cluster(carpet: GroundCarpet, layer: Node2D, cluster: GardenModel.Cluster, ground: GardenGround) -> void:
	var view := UndergrowthView.new()
	var host: UndergrowthView = _clusters.get(cluster.host_id)
	view.setup(cluster, ground, host)
	if not view.roots.is_empty():
		_colonies.add(view.position, view.kind, view.accent, cluster.id)
		_clusters_dirty = true
	# Even a floating pad shades the dry approach to the water.
	carpet.add_patch(cluster)
	if view.visible and view.unfurl < 1.0:
		_unfurling.append(view)
	layer.add_child(view)
	_clusters[cluster.id] = view


func sync_growth(id: String, steps: int, snap: bool) -> void:
	_clusters[id].sync_growth(steps, snap)


## Inspect exposed patches only after every physical subject has missed.
func cluster_at(point: Vector2) -> String:
	var picked := ""
	var distance := INF
	for id in _clusters:
		var local := point - _clusters[id].position
		var d := local.length_squared()
		if d < distance and _clusters[id].hit_at(local):
			picked = id
			distance = d
	return picked


func view_for(id: String) -> Node2D:
	if _clusters.has(id):
		return _clusters[id]
	return _materials[id].face if _materials.has(id) else _plants.get(id)


func sync(plants: Array[GardenModel.Plant], sources: Array[GardenModel.Source],
		ground: GardenGround, starter_site: Vector2, snap: bool, bounds := PondBank.BOUNDS,
		contacts: Dictionary[String, Vector2] = {}, walkers: Dictionary[String, WalkerState] = {}) -> void:
	_bounds = bounds
	_starter.position = starter_site
	var present := {}
	var structure := {}
	_trees.clear()
	for plant in plants:
		present[plant.id] = true
		var fresh := not _plants.has(plant.id)
		if fresh:
			var node: Node2D
			match plant.kind:
				"broadleaf": node = BroadleafView.new()
				"pine": node = PineView.new()
				_: node = FlowerView.new()
			_plants[plant.id] = node
			add_child(node)
		var view := _plants[plant.id]
		view.position = plant.position
		if view is BroadleafView or view is PineView:
			if view is BroadleafView:
				_trees.append(view)
			view.sync(plant, snap or fresh)
			structure[plant.id] = [plant.position, plant.planting_order, plant.variation_seed]
		elif view is FlowerView:
			view.sync(plant, snap or fresh, contacts.get(plant.id, Vector2.INF))
			view.socket_edge = _edge_offset(view, plant.kind)
			view.dew_edge = _edge_offset(view, "dew")
	if structure != _structure:
		_structure = structure
		_adapt_trees(plants, ground)
		_clusters_dirty = true
	if _clusters_dirty:
		var trees := ground.conifers()
		for id in structure:
			trees.append(_plants[id].position)
		for patch in _clusters.values():
			if not patch.roots.is_empty():
				var neighbours := _colonies.near(patch.position, ClusterContext.NEAR)
				patch.adapt(ClusterContext.new(patch.position, bounds, trees, neighbours), ground)
		_clusters_dirty = false

	# An ordinary place stays occupied while a walker carries its seed away.
	# Resolve the actual owner once per source, including independent dew and recovery.
	_sources.clear()
	for source in sources:
		if source.kind == GardenSanctuary.SEED:
			if seed_margin.is_finite():
				_sources[source.id] = source
				_sync_source(source, null, snap)
			continue
		if not MATERIALS.has(source.kind):
			continue
		var owner := source.owner_id
		var motion: WalkerState = walkers.get(owner)
		if motion == null and owner != GardenModel.STARTER_ROOT and not present.has(owner):
			continue
		_sources[source.id] = source
		_sync_source(source, motion, snap)
	for id in _materials.keys():
		if not _sources.has(id):
			_materials[id].free()
			_materials.erase(id)
			_anchors.erase(id)
	# Transfer or release children before freeing any former owner.
	for id in _plants.keys():
		if not present.has(id):
			_plants[id].free()
			_plants.erase(id)


func _sync_source(source: GardenModel.Source, motion: WalkerState, snap: bool) -> void:
	var item: AttachmentView = _materials.get(source.id)
	var mobile := motion != null
	# A handoff replaces the face once. The empty socket stays with its flower.
	if item != null and (item is WalkerView) != mobile:
		item.free()
		item = null
	var parent: Node2D = self
	if not mobile and source.kind != GardenSanctuary.SEED:
		parent = _starter if source.owner_id == GardenModel.STARTER_ROOT else _plants[source.owner_id]
	if item == null:
		var width: float = WIDTHS[source.kind]
		if source.kind == GardenSanctuary.SEED:
			item = AttachmentView.new(BotanicalAtlas.tile(source.kind), width, source.variation_seed)
			item.z_index = 3
		elif mobile:
			item = WalkerView.new(MATERIALS[source.kind], width, source.variation_seed)
		else:
			if source.kind in ["red", "moonbell"]:
				width *= ATTACHED_SEED_SCALE
			item = AttachmentView.new(MATERIALS[source.kind], width, source.variation_seed)
			if source.kind == "dew":
				item.face.material = FlowerView.pearl
				item.face.scale = Vector2.ONE * width / item.face.texture.get_size()
		parent.add_child(item)
		_materials[source.id] = item
	elif item.get_parent() != parent:
		item.reparent(parent, false)
	if item is WalkerView:
		item.sync(motion, source.charge, snap)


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
	_visitors.clear()
	_front.clear()
	# Growth is monotone. Once open, even a swaying plant needs no per-frame CPU work.
	for i in range(_unfurling.size() - 1, -1, -1):
		var patch := _unfurling[i]
		patch.present(fraction)
		if patch.unfurl >= 1.0:
			_unfurling.remove_at(i)
	for view in _plants.values():
		if view is BroadleafView:
			view.present(time, fraction)
		elif view is FlowerView:
			view.present(time, fraction)
		elif view is PineView:
			view.present(fraction)
	for id in _sources:
		var source := _sources[id]
		var item := _materials[id]
		if item is WalkerView:
			item.present(fraction)
			_anchors[id] = item.position
			_visitors[item.position] = _visitors.get(item.position, 0) + 1
			_front[item.position] = item
			continue
		if source.kind == GardenSanctuary.SEED:
			_anchors[id] = seed_margin
			item.place(seed_margin, false, source.kind)
			continue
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
	for id in _sources:
		var kind := _sources[id].kind
		if kind not in kinds:
			kinds.append(kind)
	return kinds


func targets_at(point: Vector2, retained_id := "", offering := false) -> Array[Target]:
	var hits: Array[Target] = []
	for id in _sources:
		var source := _sources[id]
		var center := source_anchor(id)
		var radius: float = HIT_RADII[source.kind]
		var reach := radius + (3.0 if id == retained_id else 0.0)
		if center.distance_squared_to(point) <= reach * reach:
			var item := _materials[id]
			var hit := Target.new(id, center, point, item.depth_root(), item.get_index())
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
			if (view is BroadleafView or view is PineView) and (foreground == null or hit.depth > foreground.depth):
				foreground = hit
	if _starter.hit_at(point - _starter.position):
		hits.append(Target.new(GardenModel.STARTER_ROOT, _starter.position, point, _starter))
	if foreground != null:
		for hit in hits:
			hit.covered = hit.kind != GardenSanctuary.SEED and hit.depth < foreground.depth
	return hits


func has_sleeping_tree() -> bool:
	for tree in _trees:
		if tree.mature and not tree.awake:
			return true
	return false


## Compute hits before lifting. These offsets never feed back into the attachment query.
func focus(hovered: String, selected: String) -> void:
	if _clusters.has(_hovered):
		_clusters[_hovered].modulate = Color.WHITE
	if _clusters.has(hovered):
		_clusters[hovered].modulate = Color(1.32, 1.28, 1.12)
	if _plants.has(_hovered):
		_plants[_hovered].self_modulate = Color.WHITE
	_starter.self_modulate = Color.WHITE
	_hovered = hovered
	var warmth := Color(1.12, 1.09, 1.01)
	if _plants.has(hovered):
		_plants[hovered].self_modulate = warmth
	if hovered == GardenModel.STARTER_ROOT:
		_starter.self_modulate = warmth
	var focus_id := hovered if _sources.has(hovered) else selected
	var spot := source_anchor(focus_id)
	var offering := _sources.has(selected) and _sources[selected].kind == "dew"
	for tree in _trees:
		tree.offering = offering
		tree.aimed = offering and _plants.get(hovered) == tree
	# A walker often passes behind its own bloom. Reveal the focused face
	# through foreground foliage without changing draw order or hit geometry.
	var item_in_focus: AttachmentView = _materials.get(focus_id)
	if item_in_focus is WalkerView:
		_front[spot] = item_in_focus
	var depth := Target.depth_of(item_in_focus.depth_root()) if item_in_focus != null else Vector3.INF
	for id in _plants:
		var plant := _plants[id]
		plant.self_modulate.a = 1.0
		if not spot.is_finite() or not (plant is BroadleafView or plant is PineView or item_in_focus is WalkerView):
			continue
		if Target.depth_of(plant) > depth and plant.hit_at(spot - plant.position):
			plant.self_modulate.a = 0.30
	for id in _sources:
		var item := _materials[id]
		# Share one glow at exactly coincident anchors. Every ID remains hittable.
		if item is WalkerView:
			item.visible = _front[item.position] == item
			if item.visible:
				item.show_count(_visitors[item.position], _bounds)
		item.focus(_visual_time, id == selected or id == hovered, id == selected)
		# Let the wheel expose overlapping faces without lifting a rear plant above a nearer one.
		var overlapping := id != focus_id and spot.distance_squared_to(_anchors[id]) < 14 * 14
		item.modulate.a = 0.24 if overlapping else 1.0
