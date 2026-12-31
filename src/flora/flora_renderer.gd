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
const StarterRoot = preload("res://src/flora/starter_root_view.gd")

## A detached hit in garden space. An empty owner identifies a plant or the starter root.
class Target:
	var id: String
	var owner_id := ""
	var kind := ""
	var anchor: Vector2
	var order: int
	var distance: float
	var direct := false

	func _init(key: String, spot: Vector2, point: Vector2, layer: int) -> void:
		id = key
		anchor = spot
		order = layer
		distance = spot.distance_to(point)


var _plants: Dictionary[String, Node2D] = {}
var _materials: Dictionary[String, Sprite2D] = {}
var _attached: Dictionary[String, GardenModel.Source] = {}
var _trees: Array[BroadleafView] = []
var _structure: Array = []
var _starter := StarterRoot.new()
var _anchors: Dictionary[String, Vector2] = {}
var _marks := Node2D.new()
var _hovered := ""
var _selected := ""
var _highlight := ""
var _visual_time := 0.0
var _bounds: Rect2


func _ready() -> void:
	add_child(_starter)
	_marks.z_index = 2
	add_child(_marks)
	_marks.draw.connect(_draw_marks)


func view_for(id: String) -> Node2D:
	return _plants.get(id, _materials.get(id))


func sync(plants: Array[GardenModel.Plant], sources: Array[GardenModel.Source],
		ground: GardenGround, starter_site: Vector2, snap: bool, bounds := PondBank.BOUNDS) -> void:
	_bounds = bounds
	_starter.position = starter_site
	var present := {}
	var structure := []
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
			structure.append([plant.id, plant.position, plant.variation_seed, plant.lifecycle.is_mature()])
			view.sync(plant, snap or fresh)
		elif view is FlowerView:
			view.sync(plant, snap or fresh)
	for id in _plants.keys():
		if not present.has(id):
			_plants[id].free()
			_plants.erase(id)
	if structure != _structure:
		_structure = structure
		for tree in _trees:
			tree.adapt(ground.nearest_water(tree.position), _trees)

	# An ordinary place stays occupied while a walker carries its seed away.
	# Resolve the actual owner once per source, including independent dew and recovery.
	_attached.clear()
	for source in sources:
		if source.owner_id != GardenModel.STARTER_ROOT and not present.has(source.owner_id):
			continue
		if not MATERIALS.has(source.kind):
			continue
		_attached[source.id] = source
		if not _materials.has(source.id):
			var sprite := Sprite2D.new()
			sprite.texture = MATERIALS[source.kind]
			var width: float = WIDTHS[source.kind]
			if source.kind in ["red", "moonbell"]:
				width *= ATTACHED_SEED_SCALE
			sprite.scale = Vector2.ONE * (width / sprite.texture.get_width())
			sprite.z_index = 3
			add_child(sprite)
			_materials[source.id] = sprite
	for id in _materials.keys():
		if not _attached.has(id):
			_materials[id].free()
			_materials.erase(id)
			_anchors.erase(id)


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
		var spot: Vector2
		if source.owner_id == GardenModel.STARTER_ROOT:
			spot = _starter.position + _starter.attachment(source.kind)
		else:
			var view := _plants[source.owner_id]
			if view is BroadleafView:
				spot = view.position + view.attachment(source.kind)
			elif view is FlowerView:
				spot = view.position + view.attachment(source.kind)
		_anchors[id] = _reachable_anchor(source, spot)
		_materials[id].position = _anchors[id]


# The footprint may fit at an edge while the next ripe material would be off the page.
# Turn the supporting shoot inward. Never change the plant, reflection or contact.
func _reachable_anchor(source: GardenModel.Source, spot: Vector2) -> Vector2:
	if source.owner_id == GardenModel.STARTER_ROOT:
		return spot
	var parent := _plants[source.owner_id]
	var root := parent.position
	# Decide at rest with room for sway, or the stalk can flip each frame at the edge.
	var rest: Vector2 = root + parent.resting_offset(source.kind) if parent is FlowerView else spot
	var safe := _bounds.grow(-21)
	if safe.has_point(rest):
		return spot
	var inward := 1 if root.x < _bounds.get_center().x else -1
	if source.kind == "dew":
		spot = root + Vector2(inward * 8, 14)
	elif source.kind == "moonbell":
		spot = root + Vector2(inward * 31, 35)
	else:
		spot = root + Vector2(inward * 43, -25)
	return spot.clamp(safe.position, safe.end)


func source_anchor(id: String) -> Vector2:
	return _anchors.get(id, Vector2.INF)


func visible_kinds() -> Array[String]:
	var kinds: Array[String] = []
	for id in _attached:
		var kind := _attached[id].kind
		if kind not in kinds:
			kinds.append(kind)
	return kinds


func targets_at(point: Vector2, retained_id := "") -> Array[Target]:
	var hits: Array[Target] = []
	for id in _attached:
		var source := _attached[id]
		var center := source_anchor(id)
		var radius: float = HIT_RADII[source.kind]
		var reach := radius + (3.0 if id == retained_id else 0.0)
		if center.distance_squared_to(point) <= reach * reach:
			var hit := Target.new(id, center, point, _materials[id].get_index())
			hit.owner_id = source.owner_id
			hit.kind = source.kind
			hit.direct = hit.distance <= radius - 4.0
			hits.append(hit)
	for id in _plants:
		var view := _plants[id]
		var local := point - view.position
		if (view is FlowerView and view.hit_at(local)) or (view is BroadleafView and view.hit_at(local)):
			hits.append(Target.new(id, view.position, point, view.z_index * get_child_count() + view.get_index()))
	if _starter.hit_at(point - _starter.position):
		hits.append(Target.new(GardenModel.STARTER_ROOT, _starter.position, point, _starter.get_index()))
	return hits


## Compute hits before lifting. These offsets never feed back into the attachment query.
func focus(hovered: String, selected: String, highlight: String) -> void:
	if _plants.has(_hovered):
		_plants[_hovered].self_modulate = Color.WHITE
	_starter.self_modulate = Color.WHITE
	_hovered = hovered
	_selected = selected
	_highlight = highlight
	var warmth := Color(1.12, 1.09, 1.01)
	if _plants.has(hovered):
		_plants[hovered].self_modulate = warmth
	if hovered == GardenModel.STARTER_ROOT:
		_starter.self_modulate = warmth
	for id in _attached:
		var sprite := _materials[id]
		var lifted := id == selected or id == hovered
		# Reveal the focused face even beneath another seed. Picking uses the resting order.
		sprite.z_index = 5 if id == hovered else (4 if id == selected else 3)
		sprite.position = _anchors[id] + Vector2.UP * (3 if lifted else 0)
		sprite.self_modulate = warmth if lifted else Color.WHITE
	_marks.queue_redraw()


func _draw_marks() -> void:
	for id in _attached:
		var source := _attached[id]
		var anchor := _anchors[id]
		var owner: Node2D = _starter if source.owner_id == GardenModel.STARTER_ROOT else _plants[source.owner_id]
		var start := owner.position
		if owner is FlowerView or owner is BroadleafView:
			var original: Vector2 = owner.position + owner.attachment(source.kind)
			if original != anchor:
				_marks.draw_line(start, anchor, Color("354431"), 4, true)
				_marks.draw_line(start, anchor, Color("97b462"), 2, true)
		var active := id == _selected or id == _hovered
		var marked := _highlight in ["*", source.kind] and GardenGround.radius(source.kind) > 0
		if not active and not marked:
			continue
		var sprite := _materials[id]
		var radius := sprite.texture.get_width() * sprite.scale.x * 0.5 + 4.0
		if active:
			var foot := anchor + Vector2.DOWN * 8
			var joint := Vector2(start.x, foot.y + 6) if owner is FlowerView else start
			var branch := PackedVector2Array([joint, joint.lerp(foot, 0.5) + Vector2.DOWN * 2, foot])
			_marks.draw_polyline(branch, Color("534632aa"), 2.5, true)
			_marks.draw_polyline(branch, Color("ffe884d0"), 1.3, true)
		_draw_glimmer(sprite.position, radius, source.variation_seed, active)
		if id == _selected:
			for side: int in [-1, 1]:
				var angle := side * PI / 2.0
				_marks.draw_arc(sprite.position, radius + 1, angle - 1.22, angle + 1.22,
					24, Color("ffedac"), 1.3, true)


# Each attachment catches the light at a different time. Only the chosen one gets arcs.
func _draw_glimmer(center: Vector2, radius: float, variation: int, active: bool) -> void:
	var pulse := 0.5 + 0.5 * sin(_visual_time * 2.3 + (variation % 251) * 0.39)
	var light := 1.0 if active else 0.56 + 0.44 * pulse
	for i in 3:
		_marks.draw_circle(center, radius + 3 - i * 2, Color(1, 0.82, 0.32, light * 0.10), true, -1, true)
	var glint := center + Vector2(0.8, -0.74) * radius
	var gold := Color(1.0, 0.93, 0.61, light)
	var size := 2.5 + 1.8 * pulse
	_marks.draw_circle(glint, 3.5, Color(1.0, 0.77, 0.24, light * 0.26), true, -1, true)
	_marks.draw_line(glint - Vector2.UP * size, glint + Vector2.UP * size, gold, 1.4, true)
	_marks.draw_line(glint - Vector2.RIGHT * size * 0.76, glint + Vector2.RIGHT * size * 0.76, gold, 1.3, true)
	_marks.draw_circle(glint, 1.1, Color(1, 1, 0.9, light), true, -1, true)
	_marks.draw_circle(center - Vector2(0.85, -0.55) * radius, 1.3, gold, true, -1, true)
