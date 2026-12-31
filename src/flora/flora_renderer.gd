class_name FloraRenderer
extends Node2D
## One garden-local index. The copies supplied by PondBank have no live ownership tokens.

const MATERIALS := {
	"red": preload("res://art/materials/red.png"),
	"moonbell": preload("res://art/materials/moonbell.png"),
	"broadleaf": preload("res://art/materials/sapling.png"),
	"dew": preload("res://art/materials/dew.png"),
}
const WIDTHS := {"red": 22.0, "moonbell": 20.0, "broadleaf": 26.0, "dew": 15.0}
const StarterRoot = preload("res://src/flora/starter_root_view.gd")

var _plants: Dictionary[String, Node2D] = {}
var _materials: Dictionary[String, Sprite2D] = {}
var _attached: Dictionary[String, GardenModel.Source] = {}
var _trees: Array[BroadleafView] = []
var _structure: Array = []
var _starter := StarterRoot.new()


func _ready() -> void:
	add_child(_starter)


func view_for(id: String) -> Node2D:
	return _plants.get(id, _materials.get(id))


func sync(plants: Array[GardenModel.Plant], sources: Array[GardenModel.Source],
		ground: GardenGround, starter_site: Vector2, snap: bool) -> void:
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
			sprite.scale = Vector2.ONE * (WIDTHS[source.kind] / sprite.texture.get_width())
			sprite.z_index = 3
			add_child(sprite)
			_materials[source.id] = sprite
	for id in _materials.keys():
		if not _attached.has(id):
			_materials[id].free()
			_materials.erase(id)


func projections() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tree in _trees:
		if tree.mature:
			result.append(tree.projection())
	return result


func present(time: float, fraction: float) -> void:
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
		_materials[id].position = spot
