class_name Botany
extends RefCounted
## Stable species keys double as discovery IDs.

const MARSH := "marsh"
const SHADE := "shade"
const NEEDLES := "needles"
const MEADOW := "meadow"
const VINES := "vines"
const VINE_STAGES := 4
const AGE_STEPS := 4096  # 17 min 4 s of connected light before flower bonuses.
const RICH_CHARGE := 0.625
const SPECIES_DISTANCE := 96.0
const CARPET := "carpet"  # A material without a botanical identity or a Book entry.
const CARPET_STEPS := 96
const UNFURL_STEPS := 24
const ACCENT_DISTANCE := 110.0
const ACCENT_CHARGE := 0.15625
const COVER := {
	MARSH: ["bank_moss", "sphagnum", "plantain"],
	SHADE: ["wood_moss", "wood_sorrel"],
	NEEDLES: ["lingonberry", "clubmoss"],
	MEADOW: ["flower_grass"],
}
const SPECIES := {
	MARSH: ["sedge", "forget_me_not", "plantain", "cotton_grass", "bank_moss", "sphagnum"],
	SHADE: ["wood_moss", "wood_sorrel", "valley_lily", "astilbe", "hosta", "heuchera", "nightrider",
		"fiddlehead", "unfurling_fern", "emerald_fern", "maidenhair", "bronze_fern", "lady_fern"],
	NEEDLES: ["cyclamen", "lingonberry", "toadstools", "ghost_pipe", "clubmoss", "twinflower"],
	MEADOW: ["flower_grass", "lavender", "poppy", "yarrow"],
	VINES: ["porcelain_vine", "climbing_ivy", "nightshade", "honeysuckle"],
}
const NAMES := {
	"sedge": "Flowering sedge", "forget_me_not": "Water forget-me-not",
	"plantain": "Water plantain", "cotton_grass": "Cotton grass",
	"bank_moss": "Trailing bank moss", "sphagnum": "Copper sphagnum",
	"wood_moss": "Woodland moss", "wood_sorrel": "Wood sorrel", "valley_lily": "Lily of the valley",
	"astilbe": "Pink astilbe", "hosta": "Blue hosta", "heuchera": "Plum heuchera",
	"nightrider": "Lilium ‘Nightrider’", "fiddlehead": "Coiled fiddleheads",
	"unfurling_fern": "Unfurling sage fern", "emerald_fern": "Emerald rosette fern",
	"maidenhair": "Teal maidenhair", "bronze_fern": "Autumn fern", "lady_fern": "Silver lady fern",
	"cyclamen": "Woodland cyclamen", "lingonberry": "Lingonberry",
	"toadstools": "Spotted toadstools", "ghost_pipe": "Ghost pipes and coral fungi",
	"clubmoss": "Staghorn clubmoss", "twinflower": "Twinflower",
	"flower_grass": "Flowering grass", "lavender": "Lavender", "poppy": "Plum poppy",
	"yarrow": "Blush yarrow", "porcelain_vine": "Climbing porcelain berry",
	"climbing_ivy": "Climbing ivy", "nightshade": "Bittersweet nightshade",
	"honeysuckle": "Woodland honeysuckle",
}
const NOTES := {
	MARSH: "Marsh margin · damp soil at the water’s edge",
	SHADE: "Woodland shade · under an awakened broadleaf",
	NEEDLES: "Needle bed · sheltered by a conifer",
	MEADOW: "Sunny meadow · in the open beside flowers",
	VINES: "Climber · woven around an awakened tree",
}


# Append-only, derived from weave order. A 24 px minimum patch spacing bounds
# occupancy per bucket. Even the largest exclusion visits at most 5 × 5 cells.
class Patch:
	var position: Vector2
	var kind: String
	var accent: bool

	func _init(spot: Vector2, species_id: String, focal: bool) -> void:
		position = spot
		kind = species_id
		accent = focal


class GroundIndex:
	const CELL := 64.0
	var _cells: Dictionary[Vector2i, Array] = {}

	func add(spot: Vector2, kind: String, accent: bool) -> void:
		var cell := Vector2i((spot / CELL).floor())
		_cells.get_or_add(cell, []).append(Patch.new(spot, kind, accent))

	func near(spot: Vector2, radius: float) -> Array[Patch]:
		var first := Vector2i(((spot - Vector2.ONE * radius) / CELL).floor())
		var last := Vector2i(((spot + Vector2.ONE * radius) / CELL).floor())
		var result: Array[Patch] = []
		for y in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				var cell := Vector2i(x, y)
				if _cells.has(cell):
					for patch: Patch in _cells[cell]:
						if spot.distance_squared_to(patch.position) < radius * radius:
							result.append(patch)
		return result

	func choose(zone: String, spot: Vector2, variation: int, charge: float,
			spacing := ACCENT_DISTANCE) -> String:
		var nearby := {}
		var room := true
		for patch in near(spot, maxf(SPECIES_DISTANCE, spacing)):
			var square := spot.distance_squared_to(patch.position)
			if square < SPECIES_DISTANCE * SPECIES_DISTANCE:
				nearby[patch.kind] = true
			if patch.accent and square < spacing * spacing:
				room = false
		return Botany.ground_species(zone, variation, charge, room, nearby)


# One visual colony, one owner. The third coordinate is a relative plant scale.
# Jitter a ring within pairwise distance bounds, then fit it to the fixed bank.
static func rhizomes(variation: int, center: Vector2, ground: GardenGround) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = variation
	var count := rng.randi_range(2, 4)
	var radius := rng.randf_range(10, 16) if count == 2 else rng.randf_range(14, 16)
	var start := rng.randf_range(0, TAU)
	var roots := PackedVector3Array()
	for i in count:
		var angle := start + i * TAU / count + rng.randf_range(-0.065, 0.065)
		var offset := Vector2.from_angle(angle) * radius
		roots.append(Vector3(offset.x, offset.y, rng.randf_range(0.65, 1.1)))
	if ground == null:
		return roots
	# The patch center already clears a 12 px footprint. Shift
	# the entire ring inland so that the spacing survives along the shore.
	for attempt in 17:
		var shift := Vector2.ZERO if attempt == 0 else Vector2.from_angle(attempt * TAU / 16) * 9
		var dry := true
		for root in roots:
			if not ground.refusal(center + shift + Vector2(root.x, root.y), 2).is_empty():
				dry = false
				break
		if dry:
			for i in count:
				roots[i] += Vector3(shift.x, shift.y, 0)
			return roots
	# A narrow spit still fits a pair inside the known dry footprint.
	return PackedVector3Array([Vector3(-9, 0, roots[0].z), Vector3(9, 0, roots[1].z)])


static func species(zone: String, variation: int) -> String:
	var choices: Array = SPECIES[zone]
	return choices[variation % choices.size()]


static func ground_species(zone: String, variation: int, charge: float, room: bool, nearby: Dictionary) -> String:
	var options: Array = SPECIES[zone] if room and charge >= ACCENT_CHARGE else COVER[zone]
	for offset in options.size():
		var kind: String = options[(variation + offset) % options.size()]
		if not nearby.has(kind):
			return kind
	return CARPET


static func climber(variation: int, rich: bool) -> String:
	var choices := ["porcelain_vine", "nightshade"] if rich else ["climbing_ivy", "honeysuckle"]
	return choices[(variation >> 1) % 2]


static func habitat(ground: GardenGround, graph: CircuitGraph, spot: Vector2) -> String:
	if CircuitGraph.contact_at(ground, spot).is_finite():
		return MARSH
	for site in graph.sites:
		if site.relay and CircuitGraph.root_can_link(ground, spot, site.position):
			return SHADE
	return NEEDLES if ground.has_needles(spot) else MEADOW


static func reading(kind: String) -> String:
	for zone in SPECIES:
		if kind in SPECIES[zone]:
			return NAMES[kind] + "\n" + NOTES[zone]
	return ""
