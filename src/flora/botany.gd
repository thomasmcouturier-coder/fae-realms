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
const ACCENT_DISTANCE := 80.0
const ACCENT_FRACTION := 0.625
const ACCENT_CHARGE := ACCENT_FRACTION * WalkerState.CAPACITY
const OLD_ACCENT_DISTANCE := 110.0
const OLD_RARE_DISTANCE := 160.0
const MATRIX_DISTANCE := 22.0
const RARE_DISTANCE := 130.0
const PEARL_DISTANCE := 96.0
const MIXED_REVISION := 1
const MATRIX_REVISION := 2
const BOOK_REVISION := 3
const FORM_REVISION := 4
const FLORA_REVISION := 5
const SANCTUARY_REVISION := 6
const REVISION := SANCTUARY_REVISION
const FORM_RADIUS := 120.0
const NURSERY_RADIUS := 68.0
const ARROWHEAD := "arrowhead"
const BLUEBERRY := "blueberry"
const CRANBERRY := "cranberry_bush"
const HELLEBORE := "hellebore"
const ROSE := "white_groundcover_rose"
const IVY := "climbing_ivy_variegated"
const IRIS := "bog_lantern_iris"
const WATERLILY := "ghost_waterlily"
const BERRY := "variegated_porcelain_berry"

# Ordered integer hundredths. Changing this order, weights or predicates requires
# a new selection revision. The shallows compete only at a usable marsh edge.
const MATRIX_WEIGHTS := {
	MARSH: {"soft_rush": 140, "ribbon_sedge": 140},
	SHADE: {"woodland_millet": 130, "shade_sedge": 130},
	NEEDLES: {"wavy_hair_grass": 110},
	MEADOW: {"feather_reed_grass": 150, "clover_turf": 150},
}
const WEIGHTS := {
	MARSH: {"sedge": 100, "forget_me_not": 100, "plantain": 100, "cotton_grass": 32,
		"bank_moss": 100, "sphagnum": 60, ARROWHEAD: 100, CRANBERRY: 60, IRIS: 40, WATERLILY: 40},
	SHADE: {"wood_moss": 100, "wood_sorrel": 100, "valley_lily": 38, "astilbe": 60,
		"hosta": 70, "heuchera": 56, "nightrider": 40, "fiddlehead": 100, "unfurling_fern": 100,
		"emerald_fern": 100, "maidenhair": 60, "bronze_fern": 32, "lady_fern": 28, HELLEBORE: 35},
	NEEDLES: {"cyclamen": 60, "lingonberry": 100, "toadstools": 70, "ghost_pipe": 12,
		"clubmoss": 100, "twinflower": 32, CRANBERRY: 60, BLUEBERRY: 55},
	MEADOW: {"flower_grass": 100, "lavender": 68, "poppy": 38, "yarrow": 100, "violet_thistle": 35},
	VINES: {BERRY: 45},
}

# Frozen 10G and 3C.2 intervals. Also retain their hash salt and spacing on restore.
const REVISION_TWO_WEIGHTS := {
	MARSH: {"sedge": 100, "forget_me_not": 100, "plantain": 100, "cotton_grass": 15,
		"bank_moss": 100, "sphagnum": 45, IRIS: 40, WATERLILY: 40},
	SHADE: {"wood_moss": 100, "wood_sorrel": 100, "valley_lily": 15, "astilbe": 35,
		"hosta": 40, "heuchera": 30, "nightrider": 40, "fiddlehead": 100, "unfurling_fern": 100,
		"emerald_fern": 100, "maidenhair": 40, "bronze_fern": 18, "lady_fern": 12},
	NEEDLES: {"cyclamen": 35, "lingonberry": 100, "toadstools": 50, "ghost_pipe": 12,
		"clubmoss": 100, "twinflower": 16},
	MEADOW: {"flower_grass": 100, "lavender": 50, "poppy": 12, "yarrow": 100, "violet_thistle": 35},
	VINES: {BERRY: 45},
}
const MATRIX := ["soft_rush", "ribbon_sedge", "woodland_millet", "shade_sedge",
	"wavy_hair_grass", "feather_reed_grass", "clover_turf"]

# The first weighted v2 records used one pool and admitted low cover
# below the focal threshold. Keep their intervals and rarity exclusions intact.
const MIXED_WEIGHTS := {
	MARSH: {"soft_rush": 140, "ribbon_sedge": 140, "sedge": 100, "forget_me_not": 100,
		"plantain": 100, "cotton_grass": 40, "bank_moss": 100, "sphagnum": 45,
		IRIS: 40, WATERLILY: 40},
	SHADE: {"woodland_millet": 130, "shade_sedge": 130, "wood_moss": 100, "wood_sorrel": 100,
		"valley_lily": 45, "astilbe": 35, "hosta": 40, "heuchera": 30, "nightrider": 40,
		"fiddlehead": 100, "unfurling_fern": 100, "emerald_fern": 100, "maidenhair": 40,
		"bronze_fern": 18, "lady_fern": 12},
	NEEDLES: {"wavy_hair_grass": 110, "cyclamen": 12, "lingonberry": 100, "toadstools": 50,
		"ghost_pipe": 12, "clubmoss": 100, "twinflower": 16},
	MEADOW: {"feather_reed_grass": 150, "clover_turf": 150, "flower_grass": 100,
		"lavender": 50, "poppy": 40, "yarrow": 100, "violet_thistle": 35},
	VINES: {BERRY: 45},
}
const MIXED_COVER := MATRIX + ["bank_moss", "sphagnum",
	"plantain", "wood_moss", "wood_sorrel", "lingonberry", "clubmoss", "flower_grass"]
const MYTHICS := [IRIS, WATERLILY, "nightrider", "ghost_pipe", BERRY]

# Frozen 10B–10F tables. Old v2 gardens replay their original modulo choices.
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
	BLUEBERRY: "Blueberry bush", HELLEBORE: "Hellebore",
	CRANBERRY: "Cranberry bush", ARROWHEAD: "Arrowhead", ROSE: "White groundcover rose",
	IVY: "Variegated woodland ivy",
	"soft_rush": "Soft Rush", "ribbon_sedge": "Ribbon Sedge", "woodland_millet": "Woodland Millet",
	"shade_sedge": "Shade Sedge", "wavy_hair_grass": "Wavy Hair-Grass",
	"feather_reed_grass": "Feather Reed-Grass", "clover_turf": "Clover Turf",
	"violet_thistle": "Violet Thistle", IRIS: "Bog-Lantern Iris", WATERLILY: "Ghost-Waterlily",
	BERRY: "Variegated Porcelain Berry",
	"sedge": "Flowering sedge", "forget_me_not": "Water forget-me-not",
	"plantain": "Water plantain", "cotton_grass": "Cotton grass",
	"bank_moss": "Trailing bank moss", "sphagnum": "Copper sphagnum",
	"wood_moss": "Woodland moss", "wood_sorrel": "Wood sorrel", "valley_lily": "Lily of the valley",
	"astilbe": "Pink astilbe", "hosta": "Blue hosta", "heuchera": "Plum heuchera",
	"nightrider": "Lilium ‘Nightrider’", "fiddlehead": "Coiled fiddleheads",
	"unfurling_fern": "Unfurling sage fern", "emerald_fern": "Emerald rosette fern",
	"maidenhair": "Teal maidenhair", "bronze_fern": "Autumn fern", "lady_fern": "Silver lady fern",
	"cyclamen": "Woodland cyclamen", "lingonberry": "Lingonberry",
	"toadstools": "Spotted toadstools", "ghost_pipe": "Ghost-Pipes",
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


static func growth_form(kind: String) -> StringName:
	match kind:
		"fiddlehead", "unfurling_fern", "emerald_fern", "maidenhair", "bronze_fern", "lady_fern":
			return &"arching_fern"
		"hosta", "heuchera", "plantain", "wood_sorrel", WATERLILY, ARROWHEAD, IVY, BERRY, BLUEBERRY:
			return &"broad_leaf"
		"wood_moss", "bank_moss", "sphagnum", "clubmoss", "lingonberry", CRANBERRY, "clover_turf", "flower_grass":
			return &"ground"
	return &"upright_bloom"


static func weight(kind: String) -> int:
	for table: Dictionary in (MATRIX_WEIGHTS if kind in MATRIX else WEIGHTS).values():
		if table.has(kind):
			return table[kind]
	return 0


static func rarity(kind: String) -> StringName:
	if kind in MYTHICS or kind == ROSE:
		return &"mythic"
	if kind == "violet_thistle":
		return &"uncommon"
	var units := weight(kind)
	if units == 0:
		return &"special"
	if units >= 100:
		return &"common"
	return &"uncommon" if units >= 55 else &"rare"


static func eligible(kind: String, context: SpawnContext) -> bool:
	match kind:
		IRIS:
			return context.local_charge >= 0.70 and context.has_sol_luna_pair and context.has_nearby_dew_pearl
		WATERLILY:
			return context.local_charge >= 0.70 and context.has_nearby_dew_pearl \
				and (context.is_night_or_reflected or context.nacreous_clouds_active)
		"nightrider":
			return context.local_charge >= 0.75 and context.has_sol_luna_pair and context.is_night_or_reflected
		"ghost_pipe":
			return context.local_charge >= 0.65 and context.has_pine_link
		BERRY:
			return context.tree_age_stage >= 3 and context.distinct_circuit_count >= 2 and context.local_charge >= 0.65
	return true


# Hash integer garden coordinates, variation and revision together. The pool is
# ordered by the table above, never by hash bucket, scene or discovery order.
static func draw(pool: Dictionary, spot: Vector2, variation: int, revision := REVISION) -> String:
	if pool.is_empty():
		return CARPET
	var total := 0
	for units: int in pool.values():
		total += units
	# Keep the revision-3 ticket stream when no neighbouring forms compete.
	var salt := mini(revision, BOOK_REVISION)
	var ticket := posmod(hash([salt, variation, floori(spot.x), floori(spot.y)]), total)
	for kind: String in pool:
		ticket -= int(pool[kind])
		if ticket < 0:
			return kind
	return CARPET


# Preserve the revision-2 key for exact replay and low-cover artwork.
static func matrix_kind(zone: String, spot: Vector2, variation: int) -> String:
	return draw(MATRIX_WEIGHTS[zone], spot, hash(["matrix", variation]), MATRIX_REVISION)


static func scarce(kind: String, revision: int) -> bool:
	if revision == MIXED_REVISION:
		return kind in MYTHICS or kind in ["cyclamen", "bronze_fern", "lady_fern", "twinflower"]
	if revision == MATRIX_REVISION:
		return kind in MYTHICS or kind in ["cotton_grass", "valley_lily", "bronze_fern", "lady_fern", "twinflower", "poppy"]
	return rarity(kind) in [&"rare", &"mythic"]


static func is_pad(kind: String) -> bool:
	return kind in [WATERLILY, ARROWHEAD]


static func mobile_fraction(seed_charge: float) -> float:
	return clampf(seed_charge / WalkerState.CAPACITY, 0.0, 1.0)


# Append-only, derived from weave order. A 160 px query visits at most 6 × 6 cells.
class Patch:
	var position: Vector2
	var kind: String
	var accent: bool
	var id: String
	var wash_only: bool

	func _init(spot: Vector2, species_id: String, focal: bool, key: String, wash: bool) -> void:
		id = key
		wash_only = wash
		position = spot
		kind = species_id
		accent = focal


class GroundIndex:
	const CELL := 64.0
	var _cells: Dictionary[Vector2i, Array] = {}

	func add(spot: Vector2, kind: String, accent: bool, id := "", wash_only := false) -> void:
		var cell := Vector2i((spot / CELL).floor())
		_cells.get_or_add(cell, []).append(Patch.new(spot, kind, accent, id, wash_only))

	func near(spot: Vector2, radius: float, historical := false) -> Array[Patch]:
		var first := Vector2i(((spot - Vector2.ONE * radius) / CELL).floor())
		var last := Vector2i(((spot + Vector2.ONE * radius) / CELL).floor())
		var result: Array[Patch] = []
		for y in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				var cell := Vector2i(x, y)
				if _cells.has(cell):
					for patch: Patch in _cells[cell]:
						if (historical or not patch.wash_only) and spot.distance_squared_to(patch.position) < radius * radius:
							result.append(patch)
		return result

	func root_at(spot: Vector2) -> String:
		for patch in near(spot, 0.001):
			if patch.position == spot and not Botany.is_pad(patch.kind):
				return patch.id
		return ""


	func choose(zone: String, spot: Vector2, variation: int, charge: float,
			spacing := OLD_ACCENT_DISTANCE) -> String:
		var nearby := {}
		var room := true
		for patch in near(spot, maxf(SPECIES_DISTANCE, spacing), true):
			var square := spot.distance_squared_to(patch.position)
			if square < SPECIES_DISTANCE * SPECIES_DISTANCE:
				nearby[patch.kind] = true
			if patch.accent and square < spacing * spacing:
				room = false
		return Botany.ground_species(zone, variation, charge, room, nearby)

	func weighted(zone: String, spot: Vector2, variation: int, charge: float,
			context: SpawnContext, water := Vector2.INF, revision := REVISION,
			discoveries: Array[String] = []) -> String:
		if zone == VINES:
			return CARPET
		var focal := Botany.mobile_fraction(charge) >= ACCENT_FRACTION
		if revision != MIXED_REVISION and not focal:
			return CARPET
		var table: Dictionary = WEIGHTS[zone]
		if revision == MIXED_REVISION:
			table = MIXED_WEIGHTS[zone]
		elif revision == MATRIX_REVISION:
			table = REVISION_TWO_WEIGHTS[zone]
		var radius := RARE_DISTANCE if revision >= BOOK_REVISION else OLD_RARE_DISTANCE
		var neighbours := near(spot, radius, revision < FORM_REVISION)
		var forms := {}
		if revision >= FORM_REVISION:
			for patch in neighbours:
				if patch.accent and spot.distance_squared_to(patch.position) < FORM_RADIUS * FORM_RADIUS:
					var form := Botany.growth_form(patch.kind)
					forms[form] = forms.get(form, 0) + 1
		var pool := {}
		# Half-hundredths keep the 3:2 discovery bonus exact for 55 and 35.
		# Preserve the existing ticket stream for older gardens and unaffected zones.
		var bonus := revision >= BOOK_REVISION and not discoveries.is_empty()
		var half_tickets := (revision >= FLORA_REVISION and zone in [NEEDLES, SHADE]) \
			or (revision >= SANCTUARY_REVISION and zone == MEADOW)
		var scale := 2 if bonus and half_tickets else 1
		for kind: String in table:
			if revision < FLORA_REVISION and kind in [BLUEBERRY, HELLEBORE]:
				continue
			if not Botany.eligible(kind, context) or (not focal and kind not in MIXED_COVER):
				continue
			if Botany.is_pad(kind):
				if not water.is_finite() or not _fits(kind, water, near(water, radius, revision < FORM_REVISION), revision):
					continue
			elif not _fits(kind, spot, neighbours, revision):
				continue
			var units: int = table[kind]
			if kind == "violet_thistle" and BOOK_REVISION <= revision and revision < SANCTUARY_REVISION:
				units = 60
			units *= scale
			if bonus and kind not in discoveries:
				units += units >> 1
			# Six fern species would otherwise dominate one hosta or lily.
			if not forms.is_empty():
				var count: int = forms.get(Botany.growth_form(kind), 0)
				units *= 8 if count == 0 else (2 if count == 1 else 1)
			pool[kind] = units
		return Botany.draw(pool, spot, variation, revision)

	func _fits(kind: String, spot: Vector2, neighbours: Array[Patch], revision := REVISION) -> bool:
		var focal := revision != MIXED_REVISION or kind not in MIXED_COVER
		var scarce_kind := Botany.scarce(kind, revision)
		var spacing := ACCENT_DISTANCE if revision >= BOOK_REVISION else OLD_ACCENT_DISTANCE
		var rare_gap := RARE_DISTANCE if revision >= BOOK_REVISION else OLD_RARE_DISTANCE
		for patch in neighbours:
			var gap := spot.distance_to(patch.position)
			if gap < MATRIX_DISTANCE or (kind == patch.kind and gap < SPECIES_DISTANCE):
				return false
			if (focal or patch.accent) and gap < WalkerSettling.SEPARATION:
				return false
			if focal and patch.accent:
				if gap < spacing:
					return false
				if scarce_kind and Botany.scarce(patch.kind, revision) and gap < rare_gap:
					return false
		return true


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
	var options: Array = SPECIES[zone] if room and mobile_fraction(charge) >= ACCENT_FRACTION else COVER[zone]
	for offset in options.size():
		var kind: String = options[(variation + offset) % options.size()]
		if not nearby.has(kind):
			return kind
	return CARPET


# One extra bough at the first eligible step. The original climber persists.
static func berry_wins(spot: Vector2, variation: int) -> bool:
	return draw({"bare": 100, BERRY: WEIGHTS[VINES][BERRY]}, spot, variation, MIXED_REVISION) == BERRY


static func climber(variation: int, rich: bool) -> String:
	var choices := ["porcelain_vine", "nightshade"] if rich else ["climbing_ivy", "honeysuckle"]
	return choices[(variation >> 1) % 2]


static func habitat(ground: GardenGround, graph: CircuitGraph, spot: Vector2) -> String:
	if CircuitGraph.contact_at(ground, spot).is_finite():
		return MARSH
	for site in graph.sites:
		if site.relay and CircuitGraph.root_can_link(ground, spot, site.position):
			return SHADE
	return NEEDLES if graph.has_needles(ground, spot) else MEADOW


static func reading(kind: String) -> String:
	if kind == CRANBERRY:
		return NAMES[kind] + "\nMarsh margin or needle bed"
	if kind == ROSE or kind == IVY:
		return NAMES[kind] + "\n" + NOTES[SHADE]
	if kind == WATERLILY:
		return NAMES[kind] + "\nPond shallows · Nymphaea ‘Opal-Nocturne’"
	for zone in WEIGHTS:
		if kind in WEIGHTS[zone] or kind in SPECIES[zone] or (zone != VINES and kind in MATRIX_WEIGHTS[zone]):
			return NAMES[kind] + "\n" + NOTES[zone]
	return ""
