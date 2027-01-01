class_name GardenSanctuary
extends RefCounted
## One physical shoot per clearing. Patches remain terminal and never supply charge.

const OWNER := "sanctuary/patch"
const SEED := "white_rose_seed"
const MATERIAL := "sanctuary/rose"
const KIARA := &"kiara"
const REACH := 140.0
const WARMTH := 0.50

var tree_id := ""
var stalk_slot := -1
var yarrow_id := ""
var thistle_id := ""
var resident_id: StringName = &""
var ivy_origin := Vector2.INF  # Historical base at planting, even if the tree moves.
var resting: bool:
	get: return resident_id == KIARA and not tree_id.is_empty()


func triangle(garden: GardenModel) -> PackedVector2Array:
	var tree: GardenModel.Plant = garden._plants.get(tree_id)
	var yarrow: GardenModel.Cluster = garden._undergrowth.get(yarrow_id)
	var thistle: GardenModel.Cluster = garden._undergrowth.get(thistle_id)
	if tree == null or stalk_slot not in tree.ivy_slots() \
			or yarrow == null or yarrow.kind != "yarrow" or thistle == null or thistle.kind != "violet_thistle":
		return PackedVector2Array()
	return vertices(tree.position, yarrow.position, thistle.position)


static func vertices(base: Vector2, yarrow: Vector2, thistle: Vector2) -> PackedVector2Array:
	if base.distance_squared_to(yarrow) > REACH * REACH or base.distance_squared_to(thistle) > REACH * REACH:
		return PackedVector2Array()
	return PackedVector2Array([base, yarrow, thistle])


static func inside(points: PackedVector2Array, spot: Vector2) -> bool:
	if points.size() != 3 or not spot.is_finite():
		return false
	var a := (points[1] - points[0]).cross(spot - points[0])
	var b := (points[2] - points[1]).cross(spot - points[1])
	var c := (points[0] - points[2]).cross(spot - points[2])
	return (a > 0 and b > 0 and c > 0) or (a < 0 and b < 0 and c < 0)


func refusal(garden: GardenModel, spot: Vector2) -> StringName:
	if not inside(triangle(garden), spot):
		return &"outside_sanctuary"
	return garden._placement_refusal(spot, GardenGround.FLOWER_RADIUS)


static func _room(garden: GardenModel, points: PackedVector2Array) -> bool:
	var a := points[0]
	var b := points[1]
	var c := points[2]
	if (b - a).cross(c - a) == 0:
		return false
	# Try the centre first. For obstructed wedges check the actual clickable pixels.
	var center := (a + b + c) / 3.0
	if garden._placement_refusal(center, GardenGround.FLOWER_RADIUS).is_empty():
		return true
	var bounds := Rect2(a, Vector2.ZERO).expand(b).expand(c)
	for y in range(ceili(bounds.position.y), ceili(bounds.end.y)):
		for x in range(ceili(bounds.position.x), ceili(bounds.end.x)):
			var p := Vector2(x, y)
			if inside(points, p) and garden._placement_refusal(p, GardenGround.FLOWER_RADIUS).is_empty():
				return true
	return false


func margin(garden: GardenModel) -> Vector2:
	var points := triangle(garden)
	if points.is_empty():
		return Vector2.INF
	var edge := (points[1] + points[2]) * 0.5
	var outward := points[0].direction_to(edge)
	for turn: float in [0.0, PI / 2, -PI / 2, PI]:
		var spot := edge + outward.rotated(turn) * 20
		if garden._ground.refusal(spot, 16).is_empty():
			return spot
	return points[1]


func check_anchors(garden: GardenModel) -> void:
	if tree_id.is_empty():
		return
	if resident_id == KIARA:
		if not garden._plants.has(tree_id):
			tree_id = ""
			stalk_slot = -1
		return
	if triangle(garden).is_empty():
		tree_id = ""
		stalk_slot = -1
		yarrow_id = ""
		thistle_id = ""
		# Invalidate held plans without losing the physical seed.
		garden._sources[MATERIAL] = garden._sources[MATERIAL].with_owner(OWNER)


func offer(garden: GardenModel) -> void:
	if resident_id == KIARA or not tree_id.is_empty() or garden._undergrowth.size() < 2:
		return
	var fallback: GardenSanctuary
	# Plants are kept in planting order, including when restored. Collect from
	# living records, never the Book, the carpet or decorative shoots.
	for tree in garden._plants.values():
		var slots: Array[int] = tree.ivy_slots()
		if tree.charge < WARMTH or slots.is_empty():
			continue
		var yarrows: Array[String] = []
		var thistles: Array[String] = []
		for patch in garden._undergrowth.values():
			if tree.position.distance_squared_to(patch.position) > REACH * REACH:
				continue
			if patch.kind == "yarrow":
				yarrows.append(patch.id)
			elif patch.kind == "violet_thistle":
				thistles.append(patch.id)
		yarrows.sort()
		thistles.sort()
		# The two sprays share a trunk base. Their triangles coincide, so the
		# lowest living slot always wins on this host.
		for yarrow in yarrows:
			for thistle in thistles:
				var candidate := GardenSanctuary.new()
				candidate.tree_id = tree.id
				candidate.stalk_slot = slots[0]
				candidate.yarrow_id = yarrow
				candidate.thistle_id = thistle
				if _room(garden, candidate.triangle(garden)):
					_bind(garden, candidate)
					return
				if fallback == null:
					fallback = candidate
	if fallback != null:
		_bind(garden, fallback)


func _bind(garden: GardenModel, chosen: GardenSanctuary) -> void:
	tree_id = chosen.tree_id
	stalk_slot = chosen.stalk_slot
	yarrow_id = chosen.yarrow_id
	thistle_id = chosen.thistle_id
	if not garden._sources.has(MATERIAL):
		garden._owners[OWNER] = RefCounted.new()
		garden._store_source(GardenModel.Source.new(MATERIAL, SEED, TraitVector.new(0, 0, 0, 0), 0, 0), OWNER)


static func rose_at(spot: Vector2, traits: TraitVector) -> GardenModel.Cluster:
	var rose := GardenModel.Cluster.new(MATERIAL, Botany.ROSE, traits, 0, 0)
	rose.position = spot
	rose.zone = Botany.SHADE
	rose.accent = true
	rose.growth_steps = Botany.CARPET_STEPS
	return rose


func _plant(garden: GardenModel, spot: Vector2) -> Array[String]:
	var seed := garden._sources[MATERIAL]
	var changed := garden._consume_source(seed)
	garden._owners.erase(OWNER)
	garden._record_cluster(rose_at(spot, seed.traits))
	var host := garden._plants[tree_id]
	ivy_origin = host.position
	host.variegated_slot = stalk_slot
	resident_id = KIARA
	if garden.chronicle == null:
		garden.chronicle = GardenChronicle.new()
		garden.chronicle.remember_existing(garden)
	garden.discover(Botany.ROSE, spot)
	garden.discover(Botany.IVY, ivy_origin)
	garden.discover(KIARA, spot)
	garden.chronicle.first(KIARA, spot)
	changed.append(tree_id)
	changed.append(KIARA)
	return changed
